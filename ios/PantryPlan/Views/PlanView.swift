import SwiftUI

/// The Meals tab. Review the dinners and their budget before opening the shopping list.
struct PlanView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dynamicTypeSize) private var typeSize
    let openShoppingList: () -> Void
    let openPrices: () -> Void
    let openSettings: () -> Void
    @State private var showEdit = false
    @State private var showAI = false
    @State private var showSaveWeek = false
    @State private var showBasket = false
    @State private var showFullPantry = false
    @State private var pantryAfterAI = false
    @State private var confirmNewWeek = false
    @State private var confirmReplan = false
    @State private var pendingPantryPlan: PendingPantryPlan?
    @FocusState private var setupBudgetFocused: Bool
    /// First visit keeps the three setup fields folded away until asked for (or until the budget needs fixing).
    @State private var showSetup = false

    private struct PendingPantryPlan: Identifiable {
        let id = UUID()
        let result: PlanResult
    }

    var body: some View {
        let plan = model.data.plan
        let basket = model.currentBasket
        let canShop = plan != nil && basket != nil && !model.planIsStale && model.pantryErrors.isEmpty
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                if let plan { householdSummary(plan) } else { firstVisit }
                notices
                aiStatus
                if let plan { dinners(plan) }
                if canShop, let basket {
                    groceryBudget(basket)
                    if typeSize.isAccessibilitySize { shoppingAction }
                }
                weekOptions
            }
            .padding(.bottom, 24)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if canShop && !typeSize.isAccessibilitySize {
                shoppingAction.background(.bar)
            }
        }
        .screenBackground()
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle("Meals")
        .toolbar {
            ToolbarItem(placement: .topBarLeading) { titleMark }
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") {
                    setupBudgetFocused = false
                    model.commitBudget()
                }
            }
        }
        .sheet(isPresented: $showEdit) { EditWeekSheet().presentedTint() }
        .sheet(item: $pendingPantryPlan) { pending in
            NewPlanPantryReview(initialPlan: pending.result).presentedTint()
        }
        .sheet(isPresented: $showAI, onDismiss: {
            // Push the pantry only once the AI sheet has gone, so it lands on this stack.
            if pantryAfterAI {
                pantryAfterAI = false
                showFullPantry = true
            }
        }) {
            AIComposerSheet(goToPantry: { pantryAfterAI = true }).presentedTint()
        }
        .sheet(isPresented: $showSaveWeek) { SaveWeekSheet().presentedTint() }
        // The whole pantry, for fixing an invalid amount that may not be in this plan.
        .navigationDestination(isPresented: $showFullPantry) { PantryView() }
        .navigationDestination(isPresented: $showBasket) {
            if let plan = model.data.plan, let basket = model.currentBasket {
                let catalog = model.priceCatalog
                BasketDetailScreen(basket: basket, people: plan.people, dinners: plan.slots.count, showStoreStatus: true,
                                   productOf: { model.product($0, in: catalog) },
                                   budgetMode: model.data.settings.priceMode, run: model.currentRun,
                                   packEstimate: model.shoppingPackEstimate(for: basket))
            }
        }
        .confirmationDialog("Start a new week?", isPresented: $confirmNewWeek, titleVisibility: .visible) {
            Button("Start a new week", role: .destructive) { model.startNewWeek() }
        } message: {
            Text("Starts a fresh shopping list and clears the current dinners, list prices, checks, and extra groceries. Your pantry, reusable prices, and saved weeks stay.")
        }
        .confirmationDialog("Replace this plan?", isPresented: $confirmReplan, titleVisibility: .visible) {
            Button("Replace plan", role: .destructive, action: runPlanner)
        } message: {
            Text("Planning again replaces these dinners, including any AI-adapted ones, and clears their swaps, list prices and checkmarks. Save this week first to keep a copy.")
        }
    }

    /// The system has no slot beside a large title, so the pair sits in the bar just above it.
    @ViewBuilder private var titleMark: some View {
        FruitPair(size: 26)
    }

    // MARK: Money and household

    /// First visit: the saved defaults read as one short summary, one action plans with them, and a
    /// labeled control reveals the three fields. An invalid budget keeps them open beside its error.
    private var firstVisit: some View {
        let s = model.data.settings
        let fieldsOpen = showSetup || model.budgetError != nil
        return VStack(alignment: .leading, spacing: 12) {
            if fieldsOpen {
                VStack(alignment: .leading, spacing: 12) {
                    DinnerSetupFields(budgetFocused: $setupBudgetFocused, separated: true)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 6)
                .background(Color.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                if let error = model.budgetError {
                    Text(error).font(.footnote).foregroundStyle(Color.danger)
                        .fixedSize(horizontal: false, vertical: true)
                }
            } else {
                VStack(alignment: .leading, spacing: 4) {
                    Text("\(s.dinners) \(s.dinners == 1 ? "dinner" : "dinners") for \(s.people == 1 ? "1 person" : "\(s.people) people")")
                        .font(.title3.weight(.semibold)).foregroundStyle(Color.ink)
                    Text("\(formatCents(s.budgetCents)) budget, before tax and fees")
                        .font(.body).monospacedDigit().foregroundStyle(Color.inkSecondary)
                }
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityElement(children: .combine)
            }
            planButton()
            AdaptiveStack(spacing: 4) {
                Button {
                    if fieldsOpen {
                        setupBudgetFocused = false
                        model.commitBudget()
                        showSetup = model.budgetError != nil
                    } else {
                        showSetup = true
                    }
                } label: {
                    Label(fieldsOpen ? "Done changing setup" : "Change setup", systemImage: "slider.horizontal.3")
                        .font(.subheadline.weight(.semibold))
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
                .accessibilityHint(fieldsOpen ? "Saves people, dinners and budget" : "People, dinners and budget")
                .frame(maxWidth: .infinity, alignment: .leading)
                PriceSourceLink(mode: s.priceMode, open: openPrices)
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .onChange(of: setupBudgetFocused) { _, focused in
            if !focused { model.commitBudget() }
        }
    }

    private func householdSummary(_ plan: PlanState) -> some View {
        AdaptiveStack(spacing: 8) {
            Text("\(plan.slots.count) \(plan.slots.count == 1 ? "dinner" : "dinners") for \(plan.people) \(plan.people == 1 ? "person" : "people")")
                .font(.body).foregroundStyle(Color.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button { showEdit = true } label: {
                Text("Change setup").font(.subheadline.weight(.semibold))
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityInputLabels(["Change setup", "Edit", "Edit week"])
            .accessibilityHint("People, dinners, budget, prices or recipes")
        }
        .padding(.horizontal, 16)
    }

    private func groceryBudget(_ basket: Basket) -> some View {
        FlatSection {
            ShelfLabel("Dinner grocery budget")
            BudgetLines(basket: basket, mode: model.data.settings.priceMode, openPrices: openPrices, compact: true,
                        packEstimate: model.shoppingPackEstimate(for: basket))
        }
        .padding(.top, 16)
    }

    private var shoppingAction: some View {
        Button(action: openShoppingList) { Label("Shopping list", systemImage: "cart") }
            .buttonStyle(PrimaryButtonStyle())
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
    }

    @ViewBuilder private var notices: some View {
        let unpriced = model.data.plan != nil && model.currentBasket == nil
        let pantryNeedsFix = model.data.plan != nil && !model.pantryErrors.isEmpty
        if model.planError != nil || model.planIsStale || unpriced || pantryNeedsFix {
            FlatSection {
                if let e = model.planError {
                    MessageRow(text: e, tone: .danger, symbol: "exclamationmark.triangle")
                    if !model.planNeedsPantryFix, model.budgetError == nil, model.allowedIds.isEmpty {
                        // Recipe choices live only in Edit week; give the fix a visible way in.
                        Button("Choose recipes") { showEdit = true }.buttonStyle(SecondaryButtonStyle())
                    }
                }
                if pantryNeedsFix && !model.planNeedsPantryFix {
                    MessageRow(text: "Fix your pantry amounts to update the shopping list.",
                               tone: .caution, symbol: "exclamationmark.triangle")
                }
                if pantryNeedsFix || model.planNeedsPantryFix {
                    Button("Go to Pantry") { showFullPantry = true }.buttonStyle(SecondaryButtonStyle())
                }
                if model.planIsStale {
                    if model.canKeepDinnersForNewHousehold {
                        let people = model.data.settings.people
                        MessageRow(text: "Update portions and the shopping list for \(people) \(people == 1 ? "person" : "people").",
                                   tone: .caution, symbol: "exclamationmark.triangle")
                        Button("Keep these dinners for \(people)", action: model.keepDinnersForNewHousehold)
                            .buttonStyle(PrimaryButtonStyle())
                        Button("Plan new dinners", action: requestPlan)
                            .buttonStyle(SecondaryButtonStyle())
                    } else {
                        MessageRow(text: "You changed the number of dinners. Update the plan to match.",
                                   tone: .caution, symbol: "exclamationmark.triangle")
                        planButton("Update plan")
                    }
                }
                if unpriced && !pantryNeedsFix {
                    MessageRow(text: "This plan can't be priced with the current settings.", tone: .danger, symbol: "exclamationmark.triangle")
                    if !model.planIsStale { planButton("Plan again") }
                }
            }
        }
    }

    /// An AI request in progress, ready for review or failed. Shown near the top so it isn't lost below the dinners.
    @ViewBuilder private var aiStatus: some View {
        if model.aiConnected {
            switch model.aiPhase {
            case .running, .review, .failed:
                AIAction(open: { showAI = true })
            case .idle, .cancelled:
                EmptyView()
            }
        }
    }

    // MARK: Dinners

    /// Swap lives on the dinner's own screen, Undo here.
    @ViewBuilder private func dinners(_ plan: PlanState) -> some View {
        HStack(alignment: .center) {
            ShelfLabel("This week")
            Spacer(minLength: 8)
            if model.canUndo {
                Button { model.undo() } label: {
                    Label("Undo swap", systemImage: "arrow.uturn.backward")
                        .font(.subheadline.weight(.semibold))
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
            }
        }
        .frame(minHeight: 44)
        .padding(.horizontal, 16)
        .padding(.top, 8)
        PaperList {
            ForEach(Array(plan.slots.enumerated()), id: \.offset) { i, rid in
                if i > 0 { PaperDivider(inset: 44) }
                dinnerRow(index: i, recipeId: rid)
            }
        }
        if let e = model.swapError {
            MessageRow(text: e, tone: .danger, symbol: "exclamationmark.triangle")
                .padding(.horizontal, 16).padding(.top, 8)
        }
    }

    private func dinnerRow(index i: Int, recipeId rid: String) -> some View {
        let adapted = rid.hasPrefix("ai-")
        return NavigationLink {
            DinnerDetailView(index: i)
        } label: {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                // The number matches the dinner screen's title ("Dinner 3"), in quiet text, not a badge.
                Text("\(i + 1)").font(.body).monospacedDigit().foregroundStyle(Color.inkSecondary)
                    .frame(minWidth: 18, alignment: .leading)
                    .accessibilityLabel("Dinner \(i + 1)")
                VStack(alignment: .leading, spacing: 4) {
                    Text(model.recipeName(rid)).font(.body).foregroundStyle(Color.ink)
                        .fixedSize(horizontal: false, vertical: true)
                    if adapted { Badge(text: "AI-adapted, unvalidated", tone: .caution, symbol: "sparkles") }
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 8)
                Image(systemName: "chevron.right").font(.footnote.weight(.semibold))
                    .foregroundStyle(Color.inkSecondary).accessibilityHidden(true)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 14)
            .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
            .contentShape(Rectangle())
            .accessibilityElement(children: .combine)
        }
        .buttonStyle(.plain)
        .accessibilityHint(adapted
                           ? "Opens this dinner's ingredients and swap. Cooking steps aren't available for AI-adapted dinners."
                           : "Opens this dinner to see cooking steps or swap it")
    }

    // MARK: Week options

    /// Keep pantry, AI, and week management one tap away without competing with planning.
    @ViewBuilder private var weekOptions: some View {
        let hasPlan = model.data.plan != nil
        DisclosureGroup {
            weekOptionRows(hasPlan: hasPlan)
                .padding(.top, 8)
        } label: {
            Text(hasPlan ? "Week options" : "More options")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.ink)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
        }
        .padding(.horizontal, 16)
        .padding(.top, 16)
    }

    private func weekOptionRows(hasPlan: Bool) -> some View {
        PaperList {
            pantryRoute
            if hasPlan {
                optionRow("Save this week", symbol: "bookmark") { showSaveWeek = true }
            } else {
                optionRow("Choose recipes and prices", symbol: "slider.horizontal.3") { showEdit = true }
            }
            if model.aiConnected {
                optionRow("Get dinner ideas from AI", symbol: "sparkles") { showAI = true }
            } else {
                optionRow("Set up AI (optional)", symbol: "sparkles", action: openSettings)
            }
            if hasPlan, model.currentBasket != nil {
                PaperDivider(inset: 54)
                Button { showBasket = true } label: {
                    PaperRowLabel(title: "Basket details", symbol: "list.bullet", chevron: true)
                }
                .buttonStyle(.plain)
                if !model.planIsStale {
                    optionRow("Plan again", symbol: "arrow.clockwise", action: requestPlan)
                }
            }
            if hasPlan || !model.data.extraGroceries.isEmpty {
                optionRow("Start a new week", symbol: "plus", destructive: true) { confirmNewWeek = true }
            }
        }
    }

    /// With a plan, only that plan's ingredients; before planning, the whole pantry. Both push here, with Back.
    @ViewBuilder private var pantryRoute: some View {
        let count = model.data.pantry.count
        let used = model.currentBasket?.pantryUsage.count ?? 0
        if model.data.plan != nil {
            NavigationLink { PantryView(planOnly: true) } label: {
                PaperRowLabel(title: "Check your pantry",
                              detail: used > 0 ? "This plan uses \(used) of your \(used == 1 ? "item" : "items")"
                                               : "See what this plan needs from home",
                              fruit: .apple, chevron: true)
            }
            .buttonStyle(.plain)
        } else {
            NavigationLink { PantryView() } label: {
                PaperRowLabel(title: count == 0 ? "Add what you have at home" : "\(count) \(count == 1 ? "item" : "items") at home",
                              detail: "Plans use your pantry first.", fruit: .apple, chevron: true)
            }
            .buttonStyle(.plain)
        }
    }

    private func optionRow(_ title: String, symbol: String, destructive: Bool = false,
                           action: @escaping () -> Void) -> some View {
        VStack(spacing: 0) {
            PaperDivider(inset: 54)
            Button(action: action) {
                // Every row that leads somewhere gets the same quiet chevron, so all read as tappable.
                PaperRowLabel(title: title, symbol: symbol, chevron: !destructive, destructive: destructive)
            }
            .buttonStyle(.plain)
        }
    }

    private func planButton(_ title: String = "Plan dinners") -> some View {
        Button(title, action: requestPlan).buttonStyle(PrimaryButtonStyle())
    }

    private func requestPlan() {
        if planHasWorkToLose {
            confirmReplan = true
        } else {
            runPlanner()
        }
    }

    /// Planning again resets swaps, AI dinners, list prices and dinner checkmarks; ask first when any exist.
    private var planHasWorkToLose: Bool {
        let d = model.data
        guard let plan = d.plan else { return false }
        let extraKeys = Set(d.extraGroceries.map(\.checkKey))
        return plan.packPrices?.isEmpty == false || !plan.past.isEmpty || !d.aiRecipes.isEmpty
            || d.checks.contains { $0.value && !extraKeys.contains($0.key) }
    }

    private func runPlanner() {
        setupBudgetFocused = false
        model.commitBudget()
        let review = PantryReview()
        if model.data.pantry.isEmpty {
            model.runPlanner(pantryReview: review)
            return
        }
        guard let result = model.previewNewPlan(), let basket = result.basket else { return }
        if basket.pantryUsage.isEmpty {
            model.runPlanner(pantryReview: review, reviewed: result)
        } else {
            pendingPantryPlan = PendingPantryPlan(result: result)
        }
    }
}

/// People, dinners and budget as three plain rows, shown only when someone asks to change setup
/// (or the budget needs fixing). Separated by hairlines there; inside a Form the rows separate themselves.
private struct DinnerSetupFields: View {
    @Environment(AppModel.self) private var model
    var budgetFocused: FocusState<Bool>.Binding
    var separated = false
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        @Bindable var model = model
        let people = model.data.settings.people
        let dinners = model.data.settings.dinners
        Stepper(value: Binding(get: { model.data.settings.people }, set: { model.setPeople($0) }),
                in: DinnerLimits.minPeople...DinnerLimits.maxPeople) {
            choice("People", value: people == 1 ? "Just me" : "\(people)")
        }
        .frame(minHeight: 52)
        .accessibilityLabel("People")
        .accessibilityValue(people == 1 ? "Just me" : "\(people) people")
        if separated { RowDivider() }
        Stepper(value: Binding(get: { model.data.settings.dinners }, set: { model.setDinners($0) }),
                in: DinnerLimits.minDinners...DinnerLimits.maxDinners) {
            choice("Dinners", value: "\(dinners)")
        }
        .frame(minHeight: 52)
        .accessibilityLabel("Dinners")
        .accessibilityValue("\(dinners) \(dinners == 1 ? "dinner" : "dinners")")
        if separated { RowDivider() }
        AdaptiveStack(spacing: 8) {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Dinner budget").font(.body.weight(.semibold))
                    Text("Before tax and fees").font(.footnote).foregroundStyle(Color.inkSecondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
            HStack(spacing: 6) {
                Text("$").font(.rounded(.title3, weight: .semibold)).foregroundStyle(Color.inkSecondary).accessibilityHidden(true)
                TextField("Dinner budget", text: $model.budgetText, prompt: fieldPrompt("60.00"))
                    .font(.rounded(.title3, weight: .bold)).monospacedDigit()
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                    .focused(budgetFocused)
                    .onSubmit { model.commitBudget() }
                    .accessibilityLabel("Dinner budget in dollars")
                    .accessibilityHint("For dinner ingredients, before tax and fees")
            }
            .padding(.horizontal, 10)
            // Stacked at accessibility sizes, the field takes the full width so the larger amount isn't clipped.
            .frame(minWidth: 120, maxWidth: typeSize.isAccessibilitySize ? .infinity : 160, minHeight: 48)
            .inputField(invalid: model.budgetError != nil)
        }
        .frame(minHeight: 52)
    }

    /// A named choice with its fruit and current value beside the stepper, so each row says what it sets.
    /// At accessibility sizes the value moves under the title, so neither collides with the stepper.
    @ViewBuilder private func choice(_ title: String, value: String) -> some View {
        if typeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.body.weight(.semibold))
                Text(value).font(.rounded(.title3, weight: .bold)).monospacedDigit().foregroundStyle(Color.ink)
            }
            .fixedSize(horizontal: false, vertical: true)
        } else {
            HStack(alignment: .center, spacing: 10) {
                Text(title).font(.body.weight(.semibold))
                Spacer(minLength: 8)
                Text(value).font(.rounded(.title3, weight: .bold)).monospacedDigit().foregroundStyle(Color.ink)
            }
        }
    }
}

/// Household, budget, recipes and price source. People runs from one person to a full household.
struct EditWeekSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @FocusState private var budgetFocused: Bool

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    DinnerSetupFields(budgetFocused: $budgetFocused)
                } header: {
                    Text("Anyone from 1 to 8 people")
                } footer: {
                    if let e = model.budgetError {
                        Text(e).foregroundStyle(Color.danger)
                    }
                }
                .listRowBackground(Color.surface)

                Section {
                    NavigationLink {
                        PricesView()
                    } label: {
                        HStack {
                            Text("Prices")
                            Spacer()
                            PriceSourceBadge(mode: model.data.settings.priceMode)
                        }
                    }
                }
                .listRowBackground(Color.surface)

                Section {
                    ForEach(model.sample.recipes) { r in
                        Toggle(r.name, isOn: Binding(get: { !model.data.settings.excludedRecipeIds.contains(r.id) },
                                                     set: { model.setAllowed(r.id, $0) }))
                            .tint(Color.toggleOn)
                    }
                } header: {
                    Text("Recipes the planner may use (\(model.allowedIds.count) of \(model.sample.recipes.count))")
                } footer: {
                    Text("These are unvalidated sample recipes.")
                }
                .listRowBackground(Color.surface)
            }
            .screenBackground()
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("Edit week")
            .navigationBarTitleDisplayMode(.inline)
            .onChange(of: budgetFocused) { _, focused in if !focused { model.commitBudget() } }
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        budgetFocused = false
                        model.commitBudget()
                        if model.budgetError == nil { dismiss() }
                    }
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { budgetFocused = false }
                }
            }
        }
    }
}

struct SaveWeekSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var name = "Week of \(Date().formatted(.dateTime.month(.abbreviated).day()))"
    @State private var error: String?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Name", text: $name, prompt: fieldPrompt("Name"))
                } footer: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(model.planIsStale || !model.pantryErrors.isEmpty
                             ? "Saves your existing dinners and their list based on your last valid pantry amounts."
                             : "Keeps a copy of your dinners, pantry amounts, dinner prices, and dinner checks.")
                        if !model.data.extraGroceries.isEmpty {
                            Text("Extra groceries stay on your shopping list for this trip.")
                        }
                    }
                }
                .listRowBackground(Color.surface)
                if let error { Section { Text(error).foregroundStyle(Color.danger) }.listRowBackground(Color.surface) }
            }
            .screenBackground()
            .navigationTitle("Save this week")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        do { try model.saveWeek(named: name); dismiss() } catch { self.error = (error as? ValidationError)?.message ?? "Couldn't save." }
                    }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
