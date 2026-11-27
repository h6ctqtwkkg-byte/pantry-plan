import SwiftUI

/// "Find a dinner": type an idea, get up to three dinners from Claude Haiku built only from groceries
/// Easy Dinners can price and add to the Walmart cart, review them, then add one to this week.
/// The AI suggests names, groceries, amounts and steps; the app works out packages and prices.
struct DinnerIdeasSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    let week: SundayWeek
    var initialText = ""
    var replacementID: String? = nil
    let save: (SundayWeek) -> Void

    private enum Phase: Equatable {
        case idle, loading, results(DinnerIdeas), failed(String, needsConnection: Bool)
    }
    @State private var text = ""
    @State private var phase: Phase = .idle
    @State private var task: Task<Void, Never>?
    @State private var pairing = false
    @State private var added: Set<String> = []
    @State private var saved: Set<String> = []
    @FocusState private var typing: Bool

    @State private var cache: [String: DinnerIdeas] = [:]
    @State private var loadedInitialText = false
    @State private var submittedText = ""

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("What sounds good?").font(.system(.title2, design: .rounded, weight: .bold)).foregroundStyle(Color.ink)
                            .accessibilityAddTraits(.isHeader)
                        TextField("For example, something with fish, no mushrooms", text: $text, axis: .vertical)
                            .lineLimit(1...4).padding(14).inputField()
                            .focused($typing)
                            .disabled(phase == .loading)
                            .submitLabel(.search)
                            .onSubmit(find)
                        Button(action: find) {
                            Label(phase == .loading ? "Finding dinners…" : "Find dinners", systemImage: "sparkles")
                        }
                        .buttonStyle(KitchenPrimaryStyle())
                        .disabled(phase == .loading || text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        Text("Your words go to Claude Haiku on your Mac. It can only use groceries Easy Dinners can price and add to your Walmart cart, and it never sees prices.")
                            .font(.footnote).foregroundStyle(Color.inkSecondary)
                    }
                    switch phase {
                    case .idle:
                        EmptyView()
                    case .loading:
                        HStack {
                            ProgressView()
                            Text("Finding recipes…")
                            Spacer()
                            Button("Cancel") { task?.cancel(); phase = .idle }
                                .frame(minHeight: 44)
                        }
                    case .failed(let message, let needsConnection):
                        VStack(alignment: .leading, spacing: 8) {
                            WarningText(text: message)
                            if needsConnection {
                                Button("Connect Haiku on your Mac") { pairing = true }.buttonStyle(ChipStyle())
                            }
                        }
                    case .results(let ideas):
                        results(ideas)
                    }
                }
                .padding(18)
            }
            .scrollDismissesKeyboard(.interactively)
            .scrollContentBackground(.hidden)
            .background(Color.canvas.ignoresSafeArea())
            .navigationTitle("Find a dinner").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
            .sheet(isPresented: $pairing) { HaikuPairingView() }
            .onChange(of: text) { _, newText in
                guard newText != submittedText else { return }
                task?.cancel()
                phase = .idle
            }
            .onDisappear { task?.cancel() }
            .task {
                if !loadedInitialText { text = initialText; loadedInitialText = true }
                #if DEBUG
                // Captures only: a fixed sample reply run through the same checks as a real one.
                // Release builds can't show it; with no AI connection the app says "AI not connected".
                if KitchenLaunch.value("ppFakeIdeas") == "1" {
                    submittedText = "Something with fish, no mushrooms"
                    text = submittedText
                    let sample = #"{"schemaVersion":1,"unmatchedFoods":["mushrooms"],"dinners":[{"name":"Garlic butter tilapia rice bowls","servings":2,"items":[{"ingredientId":"tilapia","quarters":2},{"ingredientId":"rice","quarters":1},{"ingredientId":"butter","quarters":1},{"ingredientId":"garlic","quarters":1},{"ingredientId":"green-beans","quarters":2}],"steps":["Cook the rice according to the package.","Bake the tilapia with garlic butter at 400°F until it reaches 145°F.","Cook the green beans and serve everything over rice."]},{"name":"Crispy tuna melts","servings":2,"items":[{"ingredientId":"tuna","quarters":8},{"ingredientId":"hamburger-buns","quarters":2},{"ingredientId":"cheese","quarters":1},{"ingredientId":"mixed-veg","quarters":2}],"steps":["Drain the tuna and mix with a little cheese.","Pile onto bun halves, top with cheese, and broil until melted.","Serve with the mixed vegetables."]}]}"#
                    if let ideas = try? DinnerIdeas.parse(Data(sample.utf8), text: text) { phase = .results(ideas) }
                } else if KitchenLaunch.value("ppFakeIdeas") == "offline" {
                    submittedText = "Pizza"
                    text = submittedText
                    phase = .failed("AI not connected. Connect Haiku on your Mac to find dinners.", needsConnection: true)
                }
                #endif
            }
        }
        .presentedTint()
    }

    @ViewBuilder private func results(_ ideas: DinnerIdeas) -> some View {
        if !ideas.unmatchedFoods.isEmpty {
            WarningText(text: "Not possible with these groceries: " + ideas.unmatchedFoods.joined(separator: ", ") + ".")
        }
        if ideas.dinners.isEmpty {
            Text("No dinners fit that with these groceries. Try different words.")
                .foregroundStyle(Color.inkSecondary)
        }
        ForEach(ideas.dinners) { dinner in ideaCard(dinner) }
    }

    private func ideaCard(_ dinner: HouseholdDinner) -> some View {
        let recipe = dinner.recipe()
        let isAdded = added.contains(dinner.id)
        let isSaved = saved.contains(dinner.id) || isAdded
        let full = replacementID == nil && week.slots.count >= DinnerLimits.maxDinners
        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 12) {
                DinnerPictureTile(recipeID: dinner.id, size: 56)
                VStack(alignment: .leading, spacing: 3) {
                    Text("Suggested by AI · check the steps before cooking").font(.caption.weight(.bold)).foregroundStyle(Color.inkSecondary)
                    Text(dinner.name).font(.system(.headline, design: .rounded, weight: .bold)).foregroundStyle(Color.ink)
                        .fixedSize(horizontal: false, vertical: true)
                    if let recipe {
                        Text(sundayUsesLine(recipe, limit: 5)).font(.subheadline).foregroundStyle(Color.inkSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    if let cost = estimate(dinner) {
                        Text(cost).font(.footnote.weight(.semibold)).foregroundStyle(Color.ink)
                    }
                }
            }
            DisclosureGroup("Steps (\(dinner.steps.count))") {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(Array(dinner.steps.enumerated()), id: \.offset) { i, step in
                        Text("\(i + 1). \(step)").font(.subheadline).foregroundStyle(Color.ink)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(.top, 6)
            }
            .font(.subheadline.weight(.semibold))
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) { cardButtons(dinner, isAdded: isAdded, isSaved: isSaved, full: full) }
                VStack(alignment: .leading, spacing: 8) { cardButtons(dinner, isAdded: isAdded, isSaved: isSaved, full: full) }
            }
            if full && !isAdded {
                Text("This week already has 7 dinners. Save it, then swap it in.").font(.footnote).foregroundStyle(Color.inkSecondary)
            }
        }
        .padding(14)
        .background(Color.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    @ViewBuilder private func cardButtons(_ dinner: HouseholdDinner, isAdded: Bool, isSaved: Bool, full: Bool) -> some View {
        Button { addToWeek(dinner) } label: {
            Label(isAdded ? "Added to this week" : (replacementID == nil ? "Add to this week" : "Swap in"),
                  systemImage: isAdded ? "checkmark" : "plus")
        }
        .buttonStyle(ChipStyle(filled: !isAdded))
        .disabled(isAdded || full)
        Button { keep(dinner) } label: {
            Label(isSaved ? "In Your dinners" : "Save for later", systemImage: isSaved ? "checkmark" : "bookmark")
        }
        .buttonStyle(ChipStyle())
        .disabled(isSaved)
    }

    private func estimate(_ dinner: HouseholdDinner) -> String? {
        guard let recipe = dinner.recipe() else { return nil }
        let current = SundayPilot.catalog
        let catalog = Catalog(ingredients: current.ingredients, recipes: current.recipes + [recipe])
        let slots = replacementID.map { previous in week.slots.map { $0 == previous ? recipe.id : $0 } } ?? week.slots + [recipe.id]
        guard let menu = try? DinnerDiscovery.quote(slots, week: week, catalog: catalog),
              let cents = menu.basket.totals.subtotalCents else { return nil }
        return "\(formatCents(cents)) for the week · example prices"
    }

    private func find() {
        let words = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !words.isEmpty, phase != .loading else { return }
        typing = false
        submittedText = text
        let request = DinnerRequest(words)
        guard request.allowsGeneration else {
            phase = .failed("Use Find a dinner for time, budget, ingredient exclusions and weekly requests.", needsConnection: false)
            return
        }
        let target = replacementID.map(DinnerDiscovery.Target.replace) ?? .add
        if let matches = try? DinnerDiscovery.recommendations(for: request, week: week, target: target), !matches.isEmpty {
            phase = .failed("This request has matches in Find a dinner. Open an existing recipe there.", needsConnection: false)
            return
        }
        if let cached = cache[words] {
            let ideas = cached.removingCatalogDuplicates(SundayPilot.catalog)
            phase = .results(ideas)
            return
        }
        let client: HaikuFoodClient
        if let paired = HaikuPairing.savedClient() {
            client = paired
        } else if let address = try? validateGatewayURL(model.gatewayURLText) {
            client = HaikuFoodClient(baseURL: address)
        } else {
            phase = .failed("AI not connected. Connect Haiku on your Mac to find dinners.", needsConnection: true)
            return
        }
        phase = .loading
        task?.cancel()
        task = Task { @MainActor in
            do {
                let reply = try await client.dinnerIdeas(text: words)
                guard !Task.isCancelled else { return }
                let ideas = reply.removingCatalogDuplicates(SundayPilot.catalog)
                if cache.count >= 8 { cache.removeAll() }
                cache[words] = ideas
                phase = .results(ideas)
            } catch {
                guard !Task.isCancelled else { return }
                let needs = (error as? FoodPreferenceConnectionError).map { [.pairingRequired, .providerNotConfigured].contains($0) } ?? false
                phase = .failed(error.localizedDescription, needsConnection: needs)
            }
        }
    }

    @discardableResult
    private func keep(_ dinner: HouseholdDinner) -> Bool {
        var all = SundayPilot.householdDinners
        if all.contains(where: { $0.id == dinner.id }) { saved.insert(dinner.id); return true }
        guard all.count < HouseholdDinner.maxCount else {
            phase = .failed("You can keep up to \(HouseholdDinner.maxCount) of your own dinners. Delete one in Household first.", needsConnection: false)
            return false
        }
        all.append(dinner)
        HouseholdDinnerStore.save(all)
        saved.insert(dinner.id)
        return true
    }

    private func addToWeek(_ dinner: HouseholdDinner) {
        guard week.pickup == nil, !week.slots.contains(dinner.id) else { return }
        var updated = week
        let slots: [String]
        if let replacementID {
            guard week.slots.contains(replacementID), week.cooked?.contains(replacementID) != true else { return }
            slots = week.slots.map { $0 == replacementID ? dinner.id : $0 }
        } else {
            guard week.slots.count < DinnerLimits.maxDinners else { return }
            slots = week.slots + [dinner.id]
        }
        guard keep(dinner) else { return }
        do { try updated.choose(slots) }
        catch { phase = .failed(error.localizedDescription, needsConnection: false); return }
        save(updated)
        added.insert(dinner.id)
        UIAccessibility.post(notification: .announcement, argument: "\(dinner.name) added to this week.")
    }
}
