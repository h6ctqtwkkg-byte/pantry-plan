// Reviews a saved week's dinners against today's household, budget, pantry and prices before
// anything changes. The saved week itself is never edited; the app's own math prices the result.
import SwiftUI

struct ReuseSavedPlanView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    let weekId: String
    let onUsed: () -> Void
    @State private var peopleOverride: Int?
    @State private var pantryReview = PantryReview()
    @State private var replacements: [Int: String] = [:]
    @State private var applyError: String?

    private var people: Int { peopleOverride ?? model.data.settings.people }

    private var preview: Result<SavedPlanPreview, Error> {
        Result {
            try model.previewSavedPlan(weekId, people: peopleOverride, replacements: replacements,
                                       pantryReview: pantryReview)
        }
    }

    private var options: [Recipe] { model.sample.recipes.filter { model.allowedIds.contains($0.id) } }

    private func needsReplacement(_ recipe: Recipe) -> Bool { !model.allowedIds.contains(recipe.baseRecipeId ?? "") }

    var body: some View {
        NavigationStack {
            ScrollView {
                if let week = model.data.weeks.first(where: { $0.id == weekId }) {
                    VStack(alignment: .leading, spacing: 0) {
                        summary(week)
                        if case .success(let reviewed) = preview {
                            PlanPantryReview(basket: reviewed.basket, review: $pantryReview)
                        }
                        notices(week)
                        dinners(week)
                        // Large text keeps the action in the scroll instead of pinning a tall block.
                        if typeSize.isAccessibilitySize { applyAction }
                    }
                    .padding(.bottom, 16)
                } else {
                    EmptyStateView(fruit: .berry, title: "Week not found", message: "This saved week is no longer on this device.") { EmptyView() }
                }
            }
            .screenBackground()
            .navigationTitle("Reuse this plan")
            .navigationBarTitleDisplayMode(.inline)
            .safeAreaInset(edge: .bottom) {
                if !typeSize.isAccessibilitySize { applyAction.background(.bar) }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
            }
            .onChange(of: replacements) { _, _ in applyError = nil }
            .onChange(of: peopleOverride) { _, _ in applyError = nil }
            .onChange(of: pantryReview.adjustedPantry(model.data.pantry)) { _, _ in applyError = nil }
        }
    }

    // MARK: Today's inputs and result

    private func summary(_ week: SavedWeek) -> some View {
        let s = model.data.settings
        return SummaryField {
            if case .success(let reviewed) = preview {
                BudgetLines(basket: reviewed.basket, mode: reviewed.mode)
            } else {
                summaryLine(fruit: .citrus, title: "\(formatCents(s.budgetCents)) budget today",
                            detail: "\(priceSourceText(s.priceMode)). The result appears once this plan can be priced.")
            }
            Stepper(value: Binding(get: { people }, set: { peopleOverride = $0 }),
                    in: DinnerLimits.minPeople...DinnerLimits.maxPeople) {
                summaryLine(fruit: .pear, title: "Cooking for \(people) today",
                            detail: "Saved for \(week.people) \(week.people == 1 ? "person" : "people")")
            }
            .frame(minHeight: 44)
            .accessibilityLabel("People eating")
            .accessibilityValue("\(people) \(people == 1 ? "person" : "people")")
        }
    }

    private func summaryLine(fruit: Fruit, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            FruitMark(fruit: fruit)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.body.weight(.bold)).monospacedDigit().foregroundStyle(Color.ink)
                    .fixedSize(horizontal: false, vertical: true)
                Text(detail).font(.subheadline).foregroundStyle(Color.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder private func notices(_ week: SavedWeek) -> some View {
        FlatSection {
            if case .failure(let error) = preview {
                let validation = error as? ValidationError
                // A dinner still waiting for a choice is a next step; anything else is a problem to fix.
                let waiting = validation?.field == "week" && hasUnchosenReplacement(week)
                MessageRow(text: validation?.message ?? "This plan couldn't be priced.", tone: waiting ? .caution : .danger, symbol: "exclamationmark.triangle")
            }
            if options.isEmpty && week.catalog.recipes.contains(where: needsReplacement) {
                MessageRow(text: "No recipes are allowed right now, so there's nothing to choose from. On Meals, tap Edit (or Choose recipes and prices) and allow at least one recipe.", tone: .danger, symbol: "exclamationmark.triangle")
            }
            if let applyError {
                MessageRow(text: applyError, tone: .danger, symbol: "exclamationmark.triangle")
            }
            MessageRow(text: consequenceText(week))
        }
    }

    private func consequenceText(_ week: SavedWeek) -> String {
        var parts = [model.data.plan == nil
                     ? "Using this plan makes it your current plan."
                     : "Using this plan replaces your current dinners and clears their shopping checks."]
        if model.data.plan?.packPrices?.isEmpty == false {
            parts.append("Save your current week first to keep its shopping list prices.")
        }
        if model.data.settings.people != people {
            parts.append("Your household size changes to \(people) \(people == 1 ? "person" : "people").")
        }
        let saved = week.catalog.recipes.count
        if model.data.settings.dinners != saved {
            parts.append("Your week changes from \(model.data.settings.dinners) to \(saved) \(saved == 1 ? "dinner" : "dinners").")
        }
        parts.append("This saved week stays as it is.")
        return parts.joined(separator: " ")
    }

    // MARK: Dinners

    private func hasUnchosenReplacement(_ week: SavedWeek) -> Bool {
        for (i, recipe) in week.catalog.recipes.enumerated() where needsReplacement(recipe) && replacements[i] == nil {
            return true
        }
        return false
    }

    private func dinners(_ week: SavedWeek) -> some View {
        FlatSection(spacing: 0) {
            SectionTitle("Dinners, in the saved order").padding(.vertical, 8)
            ForEach(Array(week.catalog.recipes.enumerated()), id: \.offset) { i, recipe in
                if i > 0 { RowDivider() }
                dinnerRow(index: i, recipe: recipe)
            }
            Text("Sample recipes, unvalidated. Quantities scale to today's household.")
                .font(.footnote).foregroundStyle(Color.inkSecondary).fixedSize(horizontal: false, vertical: true)
                .padding(.top, 10)
        }
    }

    private func dinnerRow(index i: Int, recipe: Recipe) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text("\(i + 1)").font(.subheadline.weight(.bold)).monospacedDigit().foregroundStyle(Color.action)
                    .accessibilityLabel("Dinner \(i + 1)")
                Text(recipe.name).font(.body).foregroundStyle(Color.ink).fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)
            if needsReplacement(recipe) {
                let isAdapted = recipe.baseRecipeId?.hasPrefix("ai-") == true
                Badge(text: isAdapted ? "AI-adapted, can't be reused as saved" : "No longer in your allowed recipes",
                      tone: .caution, symbol: isAdapted ? "sparkles" : "exclamationmark.triangle")
                AdaptiveStack(spacing: 4) {
                    Text("Replace with").font(.subheadline.weight(.semibold)).foregroundStyle(Color.ink)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .accessibilityHidden(true)
                    Picker("Replacement for dinner \(i + 1)", selection: replacementBinding(i)) {
                        Text("Choose a dinner").tag(String?.none)
                        ForEach(options) { option in
                            Text(option.name).tag(Optional(option.id))
                        }
                    }
                    .pickerStyle(.menu)
                    .labelsHidden()
                    .frame(minHeight: 44)
                    .disabled(options.isEmpty)
                }
            }
        }
        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        .padding(.vertical, 8)
    }

    private func replacementBinding(_ i: Int) -> Binding<String?> {
        Binding(get: { replacements[i] }, set: { replacements[i] = $0 })
    }

    // MARK: Apply

    private var applyAction: some View {
        let reviewed = try? preview.get()
        return VStack(spacing: 0) {
            Button(model.data.plan == nil ? "Use this plan" : "Replace current plan") {
                guard let reviewed else { return }
                do {
                    try model.useSavedPlan(reviewed, people: peopleOverride, replacements: replacements,
                                           pantryReview: pantryReview)
                    onUsed()
                    dismiss()
                } catch {
                    applyError = (error as? ValidationError)?.message ?? "This plan couldn't be used. Nothing changed."
                }
            }
            .buttonStyle(PrimaryButtonStyle())
            .disabled(reviewed.map { !pantryReview.isComplete(for: $0.basket, pantry: model.data.pantry) } ?? true)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }
}

/// Keep the review local until a new or reused plan is applied. Items marked used up stay visible
/// so shoppers can undo their choice even after the basket stops using them.
private struct PlanPantryReview: View {
    @Environment(AppModel.self) private var model
    let basket: Basket
    @Binding var review: PantryReview

    var body: some View {
        let used = Set(basket.pantryUsage.map(\.ingredientId))
        let items = model.sample.ingredients.filter { ingredient in
            guard let amount = model.data.pantry[ingredient.id], amount > 0 else { return false }
            return used.contains(ingredient.id) || review.decision(for: ingredient.id, amount: amount) == .usedUp
        }
        if !items.isEmpty {
            FlatSection(spacing: 10) {
                SectionTitle("Still have these?")
                Text("Confirm the pantry amounts this plan uses. Choices save when you apply the plan.")
                    .font(.subheadline).foregroundStyle(Color.inkSecondary)
                ForEach(items) { ingredient in
                    let amount = model.data.pantry[ingredient.id, default: 0]
                    RowDivider()
                    VStack(alignment: .leading, spacing: 6) {
                        Text(ingredient.name).font(.body.weight(.semibold)).foregroundStyle(Color.ink)
                        Text("\(qtyText(amount, ingredient.unit, ingredientID: ingredient.id)) recorded at home")
                            .font(.subheadline).foregroundStyle(Color.inkSecondary)
                        AdaptiveStack(spacing: 8) {
                            choice("Still have it", .stillHave, ingredient: ingredient, amount: amount)
                            choice("Used it up", .usedUp, ingredient: ingredient, amount: amount)
                        }
                    }
                }
            }
        }
    }

    private func choice(_ title: String, _ decision: PantryReview.Decision, ingredient: Ingredient, amount: Int) -> some View {
        let selected = review.decision(for: ingredient.id, amount: amount) == decision
        return Button {
            review.choose(decision, for: ingredient.id, amount: amount)
        } label: {
            if selected { Label(title, systemImage: "checkmark") } else { Text(title) }
        }
        .buttonStyle(SecondaryButtonStyle())
        .accessibilityLabel("\(ingredient.name): \(title)")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

struct NewPlanPantryReview: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var result: PlanResult?
    @State private var review = PantryReview()
    @State private var applyError: String?

    init(initialPlan: PlanResult) {
        _result = State(initialValue: initialPlan)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    if let result, let basket = result.basket {
                        SummaryField {
                            BudgetLines(basket: basket, mode: model.data.settings.priceMode)
                        }
                        PlanPantryReview(basket: basket, review: $review)
                        FlatSection {
                            SectionTitle("Dinners")
                            ForEach(Array(result.slots.enumerated()), id: \.offset) { _, id in
                                Text(model.recipeName(id)).foregroundStyle(Color.ink)
                            }
                        }
                    }
                    if let error = applyError ?? model.planError {
                        FlatSection { MessageRow(text: error, tone: .danger, symbol: "exclamationmark.triangle") }
                    }
                    FlatSection {
                        Button("Use this plan", action: apply)
                            .buttonStyle(PrimaryButtonStyle())
                            .disabled(result?.basket.map { !review.isComplete(for: $0, pantry: model.data.pantry) } ?? true)
                    }
                }
                .padding(.bottom, 16)
            }
            .screenBackground()
            .navigationTitle("Check your pantry")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
            }
            .onChange(of: review.adjustedPantry(model.data.pantry)) { _, _ in
                result = model.previewNewPlan(pantryReview: review)
                applyError = nil
            }
        }
    }

    private func apply() {
        guard let result else { return }
        if model.runPlanner(pantryReview: review, reviewed: result)?.basket != nil {
            dismiss()
        } else {
            applyError = model.planError
            self.result = model.previewNewPlan(pantryReview: review)
        }
    }
}
