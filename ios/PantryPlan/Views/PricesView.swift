import SwiftUI

/// Reusable price settings and catalog.
struct PricesView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        List {
            Section {
                Picker("Price source", selection: Binding(get: { model.data.settings.priceMode },
                                                          set: { model.setPriceMode($0) })) {
                    Text("Demo").tag(PriceSource.demo)
                    Text("My recorded").tag(PriceSource.recorded)
                }
                .pickerStyle(.segmented)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
            } header: {
                HStack(spacing: 8) {
                    FruitMark(fruit: .citrus, size: 24)
                    Text("Where prices come from").font(.rounded(.headline)).foregroundStyle(Color.ink).textCase(nil)
                }
                .padding(.bottom, 6)
            } footer: {
                Text("Automatic store pricing isn't connected.").padding(.top, 6)
            }

            if model.data.settings.priceMode == .demo {
                Section {
                    ForEach(model.sample.ingredients) { i in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(i.name).foregroundStyle(Color.ink)
                                Text(i.product.label).font(.footnote).foregroundStyle(Color.inkSecondary)
                            }
                            Spacer()
                            if let p = i.product.priceCents {
                                Text(formatCents(p)).monospacedDigit().foregroundStyle(Color.ink)
                            } else {
                                Badge(text: "No price", tone: .caution)
                            }
                        }
                        .accessibilityElement(children: .combine)
                    }
                    .listRowBackground(Color.surface)
                } header: {
                    PriceSourceBadge(mode: .demo).textCase(nil)
                } footer: {
                    Text("Made-up prices from a fictional store, for trying the app. They are not real and are never used in My recorded mode.")
                }
            } else {
                let recorded = model.sample.ingredients.filter { model.data.priceBook[$0.id]?.priceCents != nil }.count
                Section {
                    ForEach(model.sample.ingredients) { i in
                        NavigationLink {
                            PriceEditor(ingredient: i)
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(i.name).foregroundStyle(Color.ink)
                                Text(status(i)).font(.footnote).foregroundStyle(Color.inkSecondary)
                            }
                        }
                    }
                    .listRowBackground(Color.surface)
                } header: {
                    Text("\(recorded) of \(model.sample.ingredients.count) priced")
                } footer: {
                    Text("Anything not recorded stays unknown; demo prices are never filled in. A price is what you saw on that date, not a live price. Stored only on this device.")
                }
            }
        }
        .screenBackground()
        .navigationTitle("Prices")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func status(_ i: Ingredient) -> String {
        guard let e = model.data.priceBook[i.id] else { return "Not recorded" }
        if let p = e.priceCents, let q = e.packageQty, let d = e.observedOn {
            return "\(formatCents(p)) for \(qtyText(q, i.unit, ingredientID: i.id)), seen \(dateText(d)) at \(e.store)"
        }
        if let q = e.packageQty { return "Package \(qtyText(q, i.unit, ingredientID: i.id)), price not recorded" }
        return "Not recorded"
    }
}

struct ShoppingPricesView: View {
    @Environment(AppModel.self) private var model
    let planCreatedAt: String
    @State private var priceQueue: [String]?

    var body: some View {
        List {
            if model.data.plan?.createdAt == planCreatedAt,
               !model.planIsStale, model.pantryErrors.isEmpty,
               let basket = model.currentBasket, !basket.purchaseLines.isEmpty {
                let groups = shoppingDepartments(basket.purchaseLines)
                let unpriced = groups.flatMap(\.lines)
                    .filter { model.shoppingPackPrice(for: $0) == nil }
                Section {
                    Text("\(basket.purchaseLines.count - unpriced.count) of \(basket.purchaseLines.count) priced")
                        .font(.body.weight(.semibold)).foregroundStyle(Color.ink)
                    if !unpriced.isEmpty {
                        Button {
                            priceQueue = unpriced.map(\.ingredientId)
                        } label: {
                            Label("Record missing prices", systemImage: "tag")
                                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                        }
                    }
                } footer: {
                    Text("Enter the packs you plan to buy and the price of one pack. Your shopping list uses these prices for its total.")
                }
                .listRowBackground(Color.surface)
                ForEach(groups) { group in
                    Section {
                        ForEach(group.lines) { line in
                            let price = model.shoppingPackPrice(for: line)
                            NavigationLink {
                                ShoppingPackPriceEditor(line: line, planCreatedAt: planCreatedAt, price: price)
                            } label: {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(line.name).foregroundStyle(Color.ink)
                                    Text(price.map { "\(packCountText($0.packs)) at \(formatCents($0.pricePerPackCents)) each" }
                                         ?? "\(qtyText(line.toBuy, line.unit, ingredientID: line.ingredientId)) needed")
                                        .font(.footnote).foregroundStyle(Color.inkSecondary)
                                }
                                .padding(.vertical, 4)
                            }
                        }
                    } header: {
                        Text(group.department.rawValue).textCase(nil)
                    }
                    .listRowBackground(Color.surface)
                }
            } else {
                Text("Go back to price your current shopping list.").foregroundStyle(Color.inkSecondary)
            }
        }
        .screenBackground()
        .navigationTitle("Price this list")
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(item: $priceQueue) { ingredientIDs in
            ShoppingPriceEntry(ingredientIDs: ingredientIDs, planCreatedAt: planCreatedAt)
        }
    }
}

/// Unpriced list items queued for one exact plan. A replaced or stale plan can't inherit the queue:
/// ShoppingPriceEntry checks the plan's creation time, staleness and pantry before every item.
struct ShoppingPriceQueue: Hashable {
    let ingredientIDs: [String]
    let planCreatedAt: String
}

/// Steps through queued items one editor at a time. Reached from Price this list and from the
/// Shopping List total's Add store prices / Add missing prices.
struct ShoppingPriceEntry: View {
    @Environment(AppModel.self) private var model
    let ingredientIDs: [String]
    let planCreatedAt: String
    @State private var position = 0

    var body: some View {
        let lines = model.currentBasket?.purchaseLines ?? []
        if model.data.plan?.createdAt == planCreatedAt,
           !model.planIsStale, model.pantryErrors.isEmpty,
           let id = ingredientIDs.dropFirst(position).first,
           let line = lines.first(where: { $0.ingredientId == id }) {
            let next = ingredientIDs.indices.dropFirst(position + 1).first { index in
                lines.contains { $0.ingredientId == ingredientIDs[index] && model.shoppingPackPrice(for: $0) == nil }
            }
            ShoppingPackPriceEditor(line: line, planCreatedAt: planCreatedAt, price: model.shoppingPackPrice(for: line),
                                    advance: next.map { index in { position = index } }, inQueue: true)
                .id(id)
        } else {
            EmptyStateView(fruit: .citrus, title: "Shopping list changed",
                           message: "Go back to price the current list.") {}
                .screenBackground()
        }
    }
}

struct ShoppingPackPriceEditor: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    let advance: (() -> Void)?
    /// The last queued item can also be skipped, returning to where the queue started; saved items stay saved.
    let inQueue: Bool
    // Keep the original quantity while the form is open so a changed list can't inherit a draft.
    @State private var target: (line: BasketLine, planCreatedAt: String)
    @State private var packsText: String
    @State private var priceText: String
    /// Optional. With a size, the form works out the pack count; without one it behaves as before.
    @State private var sizeText: String
    @State private var weightUnit: PackageWeightUnit = .ounces
    /// A size carried over from a saved entry is in grams; it is cleared if the shopper switches unit.
    @State private var gramsFill: String?
    /// The pack count the form filled in from the size. It keeps following the size until the shopper types their own.
    @State private var autoPacks: String?
    @State private var error: String?
    @FocusState private var focus: Field?
    private enum Field: Hashable { case size, packs, price }

    init(line: BasketLine, planCreatedAt: String, price: ShoppingPackPrice?, advance: (() -> Void)? = nil,
         inQueue: Bool = false) {
        self.advance = advance
        self.inQueue = inQueue
        _target = State(initialValue: (line, planCreatedAt))
        _packsText = State(initialValue: price.map { String($0.packs) } ?? "")
        _priceText = State(initialValue: price.map { AppModel.centsText($0.pricePerPackCents) } ?? "")
        let size = price?.packQty
        // Saved sizes are whole grams; weights are shown and typed in ounces.
        let shown = size.map { line.unit == .g ? ouncesText(grams: $0) : String($0) }
        _sizeText = State(initialValue: shown ?? "")
        _gramsFill = State(initialValue: shown)
        // Keep following the size only if the saved count was the one the size works out to.
        let worksOutTo = size.map { line.toBuy > 0 ? packCoverage(amountNeeded: line.toBuy, packQty: $0).packs : 0 }
        _autoPacks = State(initialValue: price.flatMap { $0.packs == worksOutTo ? String($0.packs) : nil })
    }

    /// The typed size in the grocery's base unit; nil while the field is blank or not yet valid.
    private var packQty: Int? { try? model.packSize(sizeText, unit: weightUnit, for: target.line) }

    private var coverage: PackCoverage? {
        guard target.line.toBuy > 0, let packQty else { return nil }
        return packCoverage(amountNeeded: target.line.toBuy, packQty: packQty)
    }

    /// "g", "oz" or "lb" for groceries sold by weight; otherwise the grocery's own unit.
    private var sizeUnitName: String {
        target.line.unit == .g ? weightUnit.rawValue
            : quantityUnitLabel(target.line.unit, ingredientID: target.line.ingredientId, count: 2)
    }

    private var sizeNote: String? {
        guard let packQty, let coverage else { return nil }
        let about = weightUnit == .grams ? "" : "About \(qtyText(packQty, .g, ingredientID: target.line.ingredientId)). "
        return about + packCoverageText(coverage, unit: target.line.unit, ingredientID: target.line.ingredientId)
    }

    /// Fills in the pack count the size works out to, unless the shopper has typed a count of their own.
    private func followSize() {
        guard let coverage else { return }
        if packsText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || packsText == autoPacks {
            packsText = String(coverage.packs)
            autoPacks = packsText
        }
    }

    var body: some View {
        Form {
            Section {
                LabeledContent("Still need", value: qtyText(target.line.toBuy, target.line.unit,
                                                          ingredientID: target.line.ingredientId))
                if let search = walmartSearchURL(for: target.line.name) {
                    Link(destination: search) {
                        Label("Find at Walmart", systemImage: "magnifyingglass")
                            .frame(minHeight: 44)
                    }
                    .accessibilityHint("Opens Walmart search results")
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text("Pack size (optional)").font(.subheadline.weight(.semibold)).accessibilityHidden(true)
                    HStack {
                        TextField("Pack size, optional", text: $sizeText, prompt: fieldPrompt("Size of one pack"))
                            .keyboardType(weightUnit == .grams ? .numberPad : .decimalPad)
                            .focused($focus, equals: .size)
                            .accessibilityLabel("Pack size in \(sizeUnitName), optional")
                        if target.line.unit == .g {
                            Picker("Pack weight unit", selection: $weightUnit) {
                                Text("oz").accessibilityLabel("Ounces").tag(PackageWeightUnit.ounces)
                                Text("lb").accessibilityLabel("Pounds").tag(PackageWeightUnit.pounds)
                            }
                            .pickerStyle(.menu)
                            .labelsHidden()
                        } else {
                            Text(sizeUnitName).foregroundStyle(Color.inkSecondary).accessibilityHidden(true)
                        }
                    }
                    if let sizeNote {
                        Text(sizeNote).font(.footnote).foregroundStyle(Color.inkSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .onChange(of: sizeText) { _, _ in followSize() }
                .onChange(of: weightUnit) { previous, _ in
                    focus = nil
                    // A carried-over size is in grams, so ask for the label weight in the new unit.
                    if previous == .grams, sizeText == gramsFill { sizeText = "" }
                    followSize()
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text("Number of packs").font(.subheadline.weight(.semibold)).accessibilityHidden(true)
                    TextField("Number of packs", text: $packsText, prompt: fieldPrompt("e.g. 2"))
                        .keyboardType(.numberPad).focused($focus, equals: .packs)
                    if let coverage, let typed = try? parseWholeQuantity(packsText, min: 1), typed < coverage.packs {
                        Text("\(packCountText(typed)) of this size won't cover it.")
                            .font(.footnote).foregroundStyle(Color.caution)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text("Price per pack").font(.subheadline.weight(.semibold)).accessibilityHidden(true)
                    HStack(spacing: 5) {
                        Text("$").foregroundStyle(Color.inkSecondary).accessibilityHidden(true)
                        TextField("Price per pack in dollars", text: $priceText, prompt: fieldPrompt("e.g. 3.49"))
                            .keyboardType(.decimalPad).focused($focus, equals: .price)
                    }
                }
                if let packs = try? parseWholeQuantity(packsText, min: 1),
                   let cents = try? parseMoneyToCents(priceText) {
                    LabeledContent("Item total", value: formatCents(packs * cents)).monospacedDigit()
                }
            } footer: {
                Text("Check the pack size and price at the store you plan to shop.")
            }
            .listRowBackground(Color.surface)
            if priceText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
               model.data.plan?.createdAt == target.planCreatedAt,
               let past = model.pastPackPrice(for: target.line) {
                Section {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(past.packQty.map {
                            "\(formatCents(past.pricePerPackCents)) per pack of \(qtyText($0, target.line.unit, ingredientID: target.line.ingredientId))"
                        } ?? "\(formatCents(past.pricePerPackCents)) per pack")
                            .font(.subheadline.weight(.semibold)).foregroundStyle(Color.ink)
                        Text("From \(past.weekName), saved \(dateTimeText(past.savedAt)). Check the pack size and shelf price before using it.")
                            .font(.footnote).foregroundStyle(Color.inkSecondary)
                    }
                    Button("Fill in previous price") {
                        priceText = AppModel.centsText(past.pricePerPackCents)
                        if let size = past.packQty {
                            // Saved sizes are in the grocery's base unit, so show them that way.
                            weightUnit = .ounces
                            sizeText = target.line.unit == .g ? ouncesText(grams: size) : String(size)
                            gramsFill = sizeText
                        }
                    }
                    .frame(minHeight: 44)
                } header: {
                    Text("Previous price")
                }
                .listRowBackground(Color.surface)
            }
            if let error {
                Section { Text(error).foregroundStyle(Color.danger) }.listRowBackground(Color.surface)
            }
            Section {
                if let plan = model.data.plan, plan.createdAt == target.planCreatedAt, plan.packPrices?.isEmpty != false {
                    Text("Once you save, this list adds up the prices you enter. Groceries you haven't priced will say ‘No price yet’.")
                        .font(.subheadline).foregroundStyle(Color.inkSecondary)
                }
                Button(advance != nil ? "Save and continue" : (inQueue ? "Save and finish" : "Save")) {
                    do {
                        try model.saveShoppingPackPrice(for: target.line, planCreatedAt: target.planCreatedAt,
                                                        packsText: packsText, priceText: priceText,
                                                        packSizeText: sizeText, packageWeightUnit: weightUnit)
                        focus = nil
                        if let advance { advance() } else { dismiss() }
                    } catch {
                        self.error = error.localizedDescription
                    }
                }
                .fontWeight(.semibold)
                if let advance {
                    Button("Skip without saving") {
                        focus = nil
                        advance()
                    }
                } else if inQueue {
                    Button("Skip and finish") {
                        focus = nil
                        dismiss()
                    }
                }
                if model.shoppingPackPrice(for: target.line) != nil {
                    Button("Clear price", role: .destructive) {
                        do {
                            try model.clearShoppingPackPrice(for: target.line, planCreatedAt: target.planCreatedAt)
                            dismiss()
                        } catch {
                            self.error = error.localizedDescription
                        }
                    }
                }
            }
            .listRowBackground(Color.surface)
        }
        .screenBackground()
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle(target.line.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                if focus == .size {
                    Button("Next") { focus = .packs }
                } else if focus == .packs {
                    Button("Next") { focus = .price }
                } else {
                    Button("Done") { focus = nil }
                }
            }
        }
    }
}

struct PriceEditor: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    let ingredient: Ingredient
    @State private var packageText = ""
    @State private var packageWeightUnit: PackageWeightUnit = .ounces
    @State private var priceText = ""
    @State private var seenOn = Date()
    @State private var store = defaultStoreLabel
    @State private var error: String?
    @State private var loaded = false
    private enum Field: Hashable { case package, price, store }
    @FocusState private var focusedField: Field?

    var body: some View {
        let packageUnit = ingredient.unit == .g ? packageWeightUnit.rawValue
            : quantityUnitLabel(ingredient.unit, ingredientID: ingredient.id, count: 2)
        Form {
            Section {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Package size").font(.subheadline.weight(.semibold)).accessibilityHidden(true)
                    HStack {
                        TextField("Package size", text: $packageText, prompt: fieldPrompt("Enter size"))
                            .keyboardType(packageWeightUnit == .grams ? .numberPad : .decimalPad)
                            .focused($focusedField, equals: .package)
                            .accessibilityLabel("Package size in \(packageUnit)")
                        if ingredient.unit == .g {
                            Picker("Package weight unit", selection: $packageWeightUnit) {
                                Text("oz").accessibilityLabel("Ounces").tag(PackageWeightUnit.ounces)
                                Text("lb").accessibilityLabel("Pounds").tag(PackageWeightUnit.pounds)
                            }
                            .pickerStyle(.menu)
                            .labelsHidden()
                            .onChange(of: packageWeightUnit) { previous, _ in
                                focusedField = nil
                                // A prefilled quantity represents grams, so ask for the new label weight.
                                if previous == .grams, let saved = model.data.priceBook[ingredient.id]?.packageQty,
                                   packageText == String(saved) {
                                    packageText = ""
                                }
                            }
                        } else {
                            Text(packageUnit).foregroundStyle(Color.inkSecondary).accessibilityHidden(true)
                        }
                    }
                    if packageWeightUnit != .grams, let grams = try? packageWeightUnit.packageQuantity(packageText) {
                        Text("About \(qtyText(grams, .g, ingredientID: ingredient.id))")
                            .font(.footnote).foregroundStyle(Color.inkSecondary)
                    }
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text("Price per package").font(.subheadline.weight(.semibold)).accessibilityHidden(true)
                    HStack(spacing: 5) {
                        Text("$").foregroundStyle(Color.inkSecondary).accessibilityHidden(true)
                        TextField("Price per package in dollars", text: $priceText, prompt: fieldPrompt("Enter price"))
                            .keyboardType(.decimalPad)
                            .focused($focusedField, equals: .price)
                    }
                }
                DatePicker("Date you saw it", selection: $seenOn, in: ...Date(), displayedComponents: .date)
                TextField("Store", text: $store, prompt: fieldPrompt("Store")).focused($focusedField, equals: .store)
            } footer: {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Enter the size and shelf price of one whole package. You can leave the price blank if you only know the size.")
                    if model.data.settings.priceMode == .demo {
                        Text("Switch to My recorded in Prices to use this entry in your total.")
                    }
                }
            }
            .listRowBackground(Color.surface)
            if let error {
                Section { Text(error).foregroundStyle(Color.danger) }.listRowBackground(Color.surface)
            }
            Section {
                Button("Save") {
                    do {
                        try model.savePrice(ingredient.id, packageText: packageText, priceText: priceText,
                                            seenOn: seenOn, store: store, packageWeightUnit: packageWeightUnit)
                        focusedField = nil
                        dismiss()
                    } catch {
                        self.error = (error as? ValidationError)?.message ?? "Couldn't save."
                    }
                }
                .fontWeight(.semibold)
                if model.data.priceBook[ingredient.id] != nil {
                    Button("Clear recorded price", role: .destructive) { model.clearPrice(ingredient.id); dismiss() }
                }
            }
            .listRowBackground(Color.surface)
        }
        .screenBackground()
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle(ingredient.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                if focusedField == .package {
                    Button("Next") { focusedField = .price }
                } else {
                    Button("Done") { focusedField = nil }
                }
            }
        }
        .onAppear {
            guard !loaded else { return }
            loaded = true
            let e = model.data.priceBook[ingredient.id]
            packageText = e?.packageQty.map { ingredient.unit == .g ? ouncesText(grams: $0) : String($0) } ?? ""
            priceText = e?.priceCents.map { AppModel.centsText($0) } ?? ""
            store = e?.store ?? model.data.settings.store
            if let d = e?.observedOn {
                let p = d.split(separator: "-").compactMap { Int($0) }
                if p.count == 3, let date = Calendar.current.date(from: DateComponents(year: p[0], month: p[1], day: p[2])) { seenOn = date }
            }
        }
    }
}

/// https://www.walmart.com/search?q=<ingredient name>, built with URLComponents so the name is
/// encoded correctly. A search link only: no request is made and nothing is read back.
func walmartSearchURL(for ingredientName: String) -> URL? {
    var components = URLComponents()
    components.scheme = "https"
    components.host = "www.walmart.com"
    components.path = "/search"
    components.queryItems = [URLQueryItem(name: "q", value: ingredientName)]
    return components.url
}
