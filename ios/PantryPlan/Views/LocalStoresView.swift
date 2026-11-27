import SwiftUI

struct LocalStoresView: View {
    @State private var retailer = LocalRetailer.kroger

    var body: some View {
        Form {
            Section("Where do you shop?") {
                Picker("Retailer", selection: $retailer) {
                    ForEach(LocalRetailer.allCases) { retailer in
                        Text(retailer.rawValue).tag(retailer)
                    }
                }
                Link(destination: retailer.storefront) {
                    Label("Open \(retailer.rawValue)", systemImage: "arrow.up.right")
                }
            }
            Section {
                if retailer == .kroger {
                    #if DEBUG
                    NavigationLink("Review a Kroger pickup cart") {
                        KrogerPilotView()
                    }
                    #else
                    Text("Use your checklist while shopping at Kroger.")
                    #endif
                } else {
                    Text("Choose your location on \(retailer.rawValue)’s site. Keep Easy Dinners’s checklist handy while shopping.")
                }
            }
        }
        .screenBackground()
        .navigationTitle("Local stores")
    }
}

#if DEBUG
struct KrogerPilotView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openURL) private var openURL
    @State private var zip = ""
    @State private var locations: [KrogerLocation] = []
    @State private var store: KrogerLocation?
    @State private var matches: [String: KrogerMatch] = [:]
    @State private var suggestions: [String: KrogerMatch] = [:]
    @State private var suggestionRequest: UUID?
    @State private var signIn: KrogerSignIn?
    @State private var busy = false
    @State private var message: String?
    @State private var confirmCart = false
    @State private var cartResult: String?
    private let client = KrogerPilotClient()
    private let cartURL = URL(string: "https://www.kroger.com/shopping/cart")!
    private var blocked: Bool { busy || suggestionRequest != nil }

    private var lines: [BasketLine] {
        guard !model.planIsStale, model.pantryErrors.isEmpty else { return [] }
        return model.currentBasket?.purchaseLines ?? []
    }

    var body: some View {
        let request = suggestionRequest
        Form {
            Section("Kroger pickup pilot") {
                Text("Connect the Easy Dinners gateway on this Mac to look up pickup products. This pilot uses the iPhone simulator.")
                if let cartResult {
                    Text(cartResult)
                    Link("Open Kroger cart", destination: cartURL)
                }
                if let message { Text(message).foregroundStyle(Color.caution) }
                if busy { ProgressView() }
            }
            if cartResult == nil {
                locationSection
                if let store { reviewSection(store) }
            }
        }
        .screenBackground()
        .navigationTitle("Kroger pickup")
        .onChange(of: lines) { _, _ in resetReview() }
        .task(id: request) {
            if !Task.isCancelled, let request, let store { await suggestProducts(at: store, request: request) }
        }
        .confirmationDialog("Add dinner groceries to your Kroger cart?", isPresented: $confirmCart, titleVisibility: .visible) {
            Button("Add groceries to Kroger") { submit() }
        } message: {
            Text("These items will be added to what is already in your Kroger cart. Verify your pickup store and final total there.")
        }
    }

    private var locationSection: some View {
        Section("Pickup location") {
            TextField("ZIP code", text: $zip)
                .keyboardType(.numberPad)
                .textContentType(.postalCode)
            Button("Find Kroger stores") { findStores() }
                .disabled(blocked || zip.utf8.count != 5 || !isAllDigits(zip[...]))
            ForEach(locations) { location in
                Button {
                    if store != location {
                        store = location
                        resetReview()
                        message = nil
                    }
                } label: {
                    VStack(alignment: .leading) {
                        Label(location.name, systemImage: location == store ? "checkmark.circle.fill" : "circle")
                        Text(location.address).font(.footnote).foregroundStyle(Color.inkSecondary)
                    }
                    .frame(minHeight: 44, alignment: .leading)
                }
                .disabled(blocked)
                .accessibilityAddTraits(location == store ? .isSelected : [])
            }
        }
    }

    private func reviewSection(_ store: KrogerLocation) -> some View {
        Section {
            if lines.isEmpty { Text("Make a current dinner plan with groceries to buy to review a cart.") }
            if suggestionRequest != nil {
                ProgressView("Looking up pickup products")
                Button("Stop looking") { suggestionRequest = nil }
            } else if lines.contains(where: needsSuggestion) {
                Button("Suggest products") {
                    message = nil
                    suggestionRequest = UUID()
                }
                .disabled(busy)
            }
            if !suggestions.isEmpty {
                Text("Check the suggested products, sizes and pack counts below. Tap an item to choose something else.")
                    .font(.footnote).foregroundStyle(Color.inkSecondary)
            }
            ForEach(lines) { line in
                NavigationLink {
                    KrogerProductPicker(store: store, line: line, client: client) { match in
                        guard self.store == store, lines.contains(line) else { return false }
                        guard !matches.contains(where: { $0.key != line.ingredientId && $0.value.product.upc == match.product.upc }) else { return false }
                        suggestions = suggestions.filter { $0.key != line.ingredientId && $0.value.product.upc != match.product.upc }
                        matches[line.ingredientId] = match
                        signIn = nil
                        return true
                    }
                } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(line.name)
                        if let match = matches[line.ingredientId] ?? suggestions[line.ingredientId] {
                            if matches[line.ingredientId] == nil {
                                Text("Suggested").font(.caption.weight(.semibold)).foregroundStyle(Color.caution)
                            }
                            Text("\(packCountText(match.packs)) of \(match.product.name) · \(match.product.size) · \(formatCents(match.totalCents))")
                                .font(.footnote).foregroundStyle(Color.inkSecondary)
                        } else {
                            Text("Choose a product · \(qtyText(line.toBuy, line.unit, ingredientID: line.ingredientId)) needed")
                                .font(.footnote).foregroundStyle(Color.inkSecondary)
                        }
                    }
                    .frame(minHeight: 44, alignment: .leading)
                }
                .disabled(blocked)
            }
            if !suggestions.isEmpty {
                Button("Use \(suggestions.count) suggested \(suggestions.count == 1 ? "product" : "products")") { acceptSuggestions() }
                    .disabled(blocked)
            }
            let priced = lines.compactMap { matches[$0.ingredientId] ?? suggestions[$0.ingredientId] }
            if !priced.isEmpty, let basket = model.currentBasket {
                let estimate = priced.reduce(0) { $0 + $1.totalCents }
                let missing = lines.count - priced.count
                let verdict = budgetVerdict(knownSubtotal: estimate, missingPriceCount: missing,
                                            budgetCents: basket.budget.budgetCents)
                LabeledContent(missing == 0 ? "Pickup estimate" : "Partial pickup estimate", value: formatCents(estimate))
                LabeledContent("Dinner budget", value: formatCents(verdict.budgetCents))
                if let over = verdict.overByCents, over > 0 {
                    Text("\(verdict.status == .overAtLeast ? "At least " : "")\(formatCents(over)) over budget.")
                        .foregroundStyle(Color.caution)
                }
            }
            if !lines.isEmpty, lines.allSatisfy({ matches[$0.ingredientId] != nil }) {
                if signIn == nil {
                    Button("Sign in at Kroger") { startSignIn() }.disabled(busy)
                } else {
                    Button("Add reviewed groceries") { confirmCart = true }.disabled(busy)
                    Button("Restart Kroger sign-in") { startSignIn() }.disabled(busy)
                }
            }
        } header: {
            Text("Dinner groceries at \(store.name)")
        } footer: {
            Text("Each dinner grocery needs a reviewed, fixed-size product. Extra groceries stay on your checklist. Prices are pickup estimates before tax and fees. Set \(store.address) as your pickup location in Kroger and verify it before checkout.")
        }
    }

    private func needsSuggestion(_ line: BasketLine) -> Bool {
        matches[line.ingredientId] == nil && suggestions[line.ingredientId] == nil
            && KrogerSuggestionRule.byIngredient[line.ingredientId] != nil
    }

    private func resetReview() {
        suggestionRequest = nil
        suggestions.removeAll()
        matches.removeAll()
        signIn = nil
    }

    private func suggestProducts(at store: KrogerLocation, request: UUID) async {
        let startLines = lines
        let pending = startLines.filter(needsSuggestion)
        let startingCount = suggestions.count
        var usedUPCs = Set((Array(matches.values) + Array(suggestions.values)).map { $0.product.upc })
        defer {
            if suggestionRequest == request { suggestionRequest = nil }
        }
        for line in pending {
            guard !Task.isCancelled, suggestionRequest == request, self.store == store, lines == startLines else { return }
            guard let rule = KrogerSuggestionRule.byIngredient[line.ingredientId] else { continue }
            do {
                let products = try await client.products(store: store, term: rule.query)
                guard !Task.isCancelled, suggestionRequest == request, self.store == store, lines == startLines else { return }
                if let match = rule.bestMatch(for: line, products: products, excluding: usedUPCs) {
                    suggestions[line.ingredientId] = match
                    usedUPCs.insert(match.product.upc)
                }
            } catch {
                guard !Task.isCancelled, suggestionRequest == request else { return }
                message = "Kroger product search stopped. Try again or choose the remaining products individually."
                return
            }
        }
        if suggestions.count == startingCount {
            message = "Kroger didn’t return suitable suggestions for these groceries. Choose products individually."
        }
    }

    private func acceptSuggestions() {
        let cutoff = Date().addingTimeInterval(-300)
        let activeIDs = Set(lines.map(\.ingredientId))
        let fresh = suggestions.filter { activeIDs.contains($0.key) && $0.value.checkedAt >= cutoff }
        message = fresh.count == suggestions.count ? nil : "Some suggestions expired. Look up those products again."
        matches.merge(fresh) { approved, _ in approved }
        suggestions.removeAll()
        signIn = nil
    }

    private func findStores() {
        let searchedZIP = zip
        busy = true
        store = nil
        locations = []
        resetReview()
        message = nil
        Task {
            defer { busy = false }
            do {
                locations = try await client.stores(zip: searchedZIP)
                if locations.isEmpty { message = "No Kroger stores were returned near \(searchedZIP)." }
            } catch {
                message = KrogerPilotError.unavailable.localizedDescription
            }
        }
    }

    private func startSignIn() {
        busy = true
        signIn = nil
        message = nil
        Task {
            defer { busy = false }
            do {
                let attempt = try await client.signIn()
                guard let url = attempt.validatedURL else { throw KrogerPilotError.invalidResponse }
                signIn = attempt
                openURL(url)
            } catch {
                message = KrogerPilotError.unavailable.localizedDescription
            }
        }
    }

    private func submit() {
        guard let signIn else { return }
        let reviewed = lines.compactMap { matches[$0.ingredientId] }
        guard !reviewed.isEmpty, reviewed.count == lines.count, !busy else { return }
        let cutoff = Date().addingTimeInterval(-300)
        guard reviewed.allSatisfy({ $0.checkedAt >= cutoff }) else {
            matches = matches.filter { $0.value.checkedAt >= cutoff }
            self.signIn = nil
            message = "Some prices are more than five minutes old. Choose those products again for fresh prices."
            return
        }
        busy = true
        message = nil
        Task {
            defer { busy = false }
            do {
                try await client.addToCart(reviewed, signIn: signIn)
                cartResult = "Groceries sent to Kroger. Review your cart, pickup location and final total there."
                self.signIn = nil
            } catch KrogerPilotError.signInPending {
                message = KrogerPilotError.signInPending.localizedDescription
            } catch KrogerPilotError.signInRequired {
                self.signIn = nil
                message = KrogerPilotError.signInRequired.localizedDescription
            } catch {
                self.signIn = nil
                cartResult = KrogerPilotError.cartResultUnknown.localizedDescription
            }
        }
    }
}

private struct KrogerProductPicker: View {
    @Environment(\.dismiss) private var dismiss
    let store: KrogerLocation
    let line: BasketLine
    let client: KrogerPilotClient
    let select: (KrogerMatch) -> Bool
    @State private var term = ""
    @State private var matches: [KrogerMatch] = []
    @State private var busy = false
    @State private var message: String?

    var body: some View {
        Form {
            Section("Search this store") {
                TextField("Product name", text: $term)
                    .submitLabel(.search)
                    .onSubmit(search)
                Button("Search") { search() }.disabled(busy || term.trimmingCharacters(in: .whitespaces).isEmpty)
                if busy { ProgressView() }
                if let message { Text(message).foregroundStyle(Color.caution) }
            }
            Section("Choose a matching product") {
                ForEach(matches, id: \.product.upc) { match in
                    Button {
                        if select(match) {
                            dismiss()
                        } else {
                            message = "This product is already on your list or your dinner plan changed."
                        }
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(match.product.name)
                            Text("\(match.product.size) · \(packCountText(match.packs)) at \(formatCents(match.product.priceCents)) each")
                                .font(.footnote).foregroundStyle(Color.inkSecondary)
                        }
                        .frame(minHeight: 44, alignment: .leading)
                    }
                }
            }
        }
        .screenBackground()
        .navigationTitle(line.name)
        .task {
            if term.isEmpty {
                term = line.name
                search()
            }
        }
    }

    private func search() {
        let query = term.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !busy, !query.isEmpty else { return }
        busy = true
        matches = []
        message = nil
        Task {
            defer { busy = false }
            do {
                matches = try await client.products(store: store, term: query).compactMap { $0.match(for: line) }
                if matches.isEmpty { message = "No priced pickup products with a supported package size. Try a different search." }
            } catch {
                message = KrogerPilotError.unavailable.localizedDescription
            }
        }
    }
}
#endif
