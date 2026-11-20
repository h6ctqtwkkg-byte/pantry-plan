import SwiftUI

@MainActor private func expandedDinners(_ model: AppModel) -> [Recipe] {
    guard let plan = model.data.plan else { return [] }
    return (try? expandSlots(model.priceCatalog, plan.slots, people: plan.people))?.catalog.recipes ?? []
}

struct DinnerDetailView: View {
    @Environment(AppModel.self) private var model
    let index: Int
    /// Each swap made from this screen. Undo shows only while the plan still ends with the last
    /// of them, so it can never reverse a swap from elsewhere, a restored backup or a new plan.
    @State private var swapsHere: [SwapRecord] = []
    /// Moves VoiceOver to the steps along with the scroll, so the main action is heard to work.
    @AccessibilityFocusState private var stepsHeadingFocused: Bool

    private struct SwapRecord {
        let planCreatedAt: String
        let before: [String]
        let after: [String]
    }

    var body: some View {
        let dinners = expandedDinners(model)
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                if dinners.indices.contains(index) {
                    let recipe = dinners[index]
                    let adapted = recipe.baseRecipeId?.hasPrefix("ai-") == true
                    let guide = StarterCookingGuide.forDinner(recipe)
                    let portions = fractionalCookingAmounts(for: recipe, in: model.priceCatalog)
                    let ingredients = Dictionary(uniqueKeysWithValues: model.sample.ingredients.map { ($0.id, $0) })
                    let basketLines = Dictionary(uniqueKeysWithValues: (model.currentBasket?.lines ?? []).map { ($0.ingredientId, $0) })
                    // The recipe name is this screen's one bold heading; the steps button its one standout action.
                    SummaryField {
                        HStack(alignment: .top, spacing: 12) {
                            FruitMark(fruit: .berry, size: 32)
                            VStack(alignment: .leading, spacing: 6) {
                                Text(recipe.name).font(.rounded(.title)).foregroundStyle(Color.ink)
                                    .fixedSize(horizontal: false, vertical: true)
                                    .accessibilityAddTraits(.isHeader)
                                Text("\(recipe.servings) \(recipe.servings == 1 ? "serving" : "servings")")
                                    .font(.body.weight(.semibold)).foregroundStyle(Color.ink)
                                Badge(text: adapted ? "AI-adapted, unvalidated" : "Sample, unvalidated", tone: .caution)
                            }
                        }
                        if guide != nil {
                            Button {
                                proxy.scrollTo("cooking-steps", anchor: .top)
                                stepsHeadingFocused = true
                            } label: {
                                Label("See cooking steps", systemImage: "list.number")
                            }
                            .buttonStyle(PrimaryButtonStyle())
                        } else {
                            // Said where the steps button would be, instead of after the ingredients.
                            Text("Cooking instructions aren't available for this dinner.")
                                .font(.subheadline).foregroundStyle(Color.inkSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        swapControls(current: recipe.baseRecipeId)
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        SectionTitle("Ingredients")
                        Text("Amounts are for this dinner. The shopping list combines what you need for all dinners.")
                            .font(.footnote).foregroundStyle(Color.inkSecondary)
                        if !portions.isEmpty {
                            Text("The shopping list adds up partial cans, onions and packets across dinners before rounding to whole items.")
                                .font(.footnote).foregroundStyle(Color.inkSecondary)
                        }
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 16)
                    .padding(.top, 24)
                    .padding(.bottom, 10)
                    // Counter-readable: name on the left, this dinner's amount (fractional where cooking
                    // uses part of a can, onion or packet) bold on the right.
                    PaperList {
                        ForEach(Array(recipe.ingredients.enumerated()), id: \.element.ingredientId) { i, item in
                            if let ingredient = ingredients[item.ingredientId] {
                                if i > 0 { PaperDivider() }
                                let status: String? = basketLines[item.ingredientId].flatMap { line in
                                    guard model.pantryErrors.isEmpty else { return nil }
                                    let department = GroceryDepartment.department(for: item.ingredientId).rawValue
                                    return line.toBuy > 0 ? "On the shopping list · \(department)" : "Covered by pantry"
                                }
                                CookingIngredientRow(name: ingredient.name,
                                                     amount: portions[item.ingredientId] ?? qtyText(item.qty, ingredient.unit, ingredientID: ingredient.id),
                                                     status: status)
                            }
                        }
                    }
                    if !model.pantryErrors.isEmpty {
                        Text("Fix the invalid amounts in Pantry to see what needs to be bought.")
                            .font(.footnote).foregroundStyle(Color.caution)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.horizontal, 16)
                            .padding(.top, 8)
                    }
                    if let error = model.swapError {
                        FlatSection { MessageRow(text: error, tone: .danger, symbol: "exclamationmark.triangle") }
                    }
                    if let guide {
                        CookingStepsSection(guide: guide, headingFocus: $stepsHeadingFocused).id("cooking-steps")
                    }
                } else {
                    FlatSection { Text("This dinner is no longer in the plan.").foregroundStyle(Color.inkSecondary) }
                }
                }
            }
        }
        .screenBackground()
        .navigationTitle("Dinner \(index + 1)")
        .navigationBarTitleDisplayMode(.inline)
    }

    /// A visible native Swap menu in the page, with Undo beside it after a swap made here.
    @ViewBuilder private func swapControls(current: String?) -> some View {
        let options = model.sample.recipes.filter { $0.id != current && model.allowedIds.contains($0.id) }
        if !options.isEmpty {
            Menu {
                ForEach(options) { recipe in
                    Button(recipe.name) {
                        guard let plan = model.data.plan else { return }
                        model.swap(dinner: index, to: recipe.id)
                        if model.swapError == nil, let after = model.data.plan?.slots, after != plan.slots {
                            swapsHere.append(SwapRecord(planCreatedAt: plan.createdAt, before: plan.slots, after: after))
                        }
                    }
                }
            } label: {
                Label("Swap this dinner", systemImage: "arrow.triangle.2.circlepath")
                    .font(.subheadline.weight(.semibold))
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .padding(.horizontal, 12)
                    .background(Color.actionSoft, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .foregroundStyle(Color.action)
                    .contentShape(Rectangle())
            }
            .accessibilityHint("Choose a different dinner for dinner \(index + 1)")
        } else {
            Text("No other allowed recipes to swap in. To allow more, go back to Meals and tap Edit.")
                .font(.footnote).foregroundStyle(Color.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        if let last = swapsHere.last, let plan = model.data.plan,
           plan.createdAt == last.planCreatedAt, plan.slots == last.after, plan.past.last == last.before {
            Button {
                model.undo()
                swapsHere.removeLast()
            } label: {
                Label("Undo swap", systemImage: "arrow.uturn.backward")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .contentShape(Rectangle())
            }
        }
    }
}

struct ShoppingIngredientDetailView: View {
    @Environment(AppModel.self) private var model
    let ingredientID: String

    var body: some View {
        ScrollView {
            if let line = model.currentBasket?.lines.first(where: { $0.ingredientId == ingredientID }),
               let product = model.priceCatalog.ingredients.first(where: { $0.id == ingredientID })?.product {
                let packPrice = model.shoppingPackPrice(for: line)
                let usesListPrices = model.data.plan?.packPrices != nil
                let estimatedCost = usesListPrices ? packPrice?.totalCents : line.lineTotalCents
                let uses = dinnerIngredientUses(expandedDinners(model), catalog: model.priceCatalog)[ingredientID] ?? []
                let hasPartialPortions = uses.contains { $0.cookingAmount != nil }
                SummaryField {
                    FruitMark(fruit: .citrus)
                    Text(line.name).font(.rounded(.title2)).foregroundStyle(Color.ink)
                        .accessibilityAddTraits(.isHeader)
                    Text(GroceryDepartment.department(for: ingredientID).rawValue)
                        .font(.subheadline).foregroundStyle(Color.inkSecondary)
                    if line.toBuy > 0, !model.planIsStale, model.pantryErrors.isEmpty,
                       let plan = model.data.plan {
                        NavigationLink {
                            ShoppingPackPriceEditor(line: line, planCreatedAt: plan.createdAt, price: packPrice)
                        } label: {
                            Label(packPrice == nil ? "Add price" : "Change price", systemImage: "tag")
                        }
                        .buttonStyle(SecondaryButtonStyle())
                    }
                }
                if model.planIsStale || !model.pantryErrors.isEmpty {
                    FlatSection {
                        MessageRow(text: "These quantities use your last valid plan and pantry amounts.",
                                   tone: .caution, symbol: "exclamationmark.triangle")
                    }
                }
                FlatSection(spacing: 8) {
                    SectionTitle("For this plan")
                    IngredientAmountRow(name: hasPartialPortions ? "Shopping quantity" : "Recipes need",
                                        amount: qtyText(line.needed, line.unit, ingredientID: ingredientID))
                    IngredientAmountRow(name: hasPartialPortions ? "Whole items from pantry" : "Use from pantry",
                                        amount: qtyText(line.pantryUsed, line.unit, ingredientID: ingredientID))
                    IngredientAmountRow(name: "Still need to buy", amount: qtyText(line.toBuy, line.unit, ingredientID: ingredientID))
                    if hasPartialPortions {
                        Text("Cooking portions are combined across dinners, then rounded up to whole items.")
                            .font(.footnote).foregroundStyle(Color.inkSecondary)
                    }
                    if line.toBuy > 0, !model.planIsStale, model.pantryErrors.isEmpty {
                        Button("I have enough for this plan") { model.markPantryEnoughForPlan(ingredientID) }
                            .buttonStyle(SecondaryButtonStyle())
                    }
                }
                if line.toBuy > 0 {
                    FlatSection(spacing: 8) {
                        SectionTitle("What to buy")
                        if let packPrice {
                            if let size = packPrice.packQty {
                                IngredientAmountRow(name: "Pack size", amount: qtyText(size, line.unit, ingredientID: ingredientID))
                            }
                            IngredientAmountRow(name: "Packs to buy", amount: packCountText(packPrice.packs))
                            IngredientAmountRow(name: "Price per pack", amount: formatCents(packPrice.pricePerPackCents))
                        } else if usesListPrices {
                            Text("Pack count not entered.").foregroundStyle(Color.inkSecondary)
                        } else if product.packageKnown {
                            IngredientAmountRow(name: "Packages", amount: "\(line.packages) × \(product.label)")
                            if line.purchasedLeftover > 0 {
                                IngredientAmountRow(name: hasPartialPortions ? "Extra whole items" : "Left after cooking",
                                                    amount: qtyText(line.purchasedLeftover, line.unit, ingredientID: ingredientID))
                            }
                        } else {
                            Text("Package size not recorded.").foregroundStyle(Color.inkSecondary)
                        }
                        IngredientAmountRow(name: "Estimated cost", amount: estimatedCost.map(formatCents) ?? "No price yet")
                        Text(usesListPrices ? "Your list prices" : priceSourceText(product.source))
                            .font(.footnote).foregroundStyle(Color.inkSecondary)
                        if !usesListPrices, product.source == .recorded, let seen = product.observedOn {
                            Text("Recorded \(dateText(seen)) at \(product.store).")
                                .font(.footnote).foregroundStyle(Color.inkSecondary)
                        }
                        Text("Before tax and fees.").font(.footnote).foregroundStyle(Color.inkSecondary)
                    }
                }
                FlatSection(spacing: 8) {
                    SectionTitle("Dinners that use it")
                    ForEach(uses) { use in
                        IngredientAmountRow(name: "\(use.dinner). \(use.name)",
                                            amount: use.cookingAmount ?? qtyText(use.quantity, line.unit, ingredientID: ingredientID))
                        RowDivider()
                    }
                }
            } else {
                FlatSection { Text("This ingredient is no longer in the plan.").foregroundStyle(Color.inkSecondary) }
            }
        }
        .screenBackground()
        .navigationTitle("Ingredient")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// One ingredient on the cooking sheet: name, then this dinner's amount in bold ink so it can be
/// read from a step back at the counter, with its shopping status underneath.
private struct CookingIngredientRow: View {
    let name: String
    let amount: String
    let status: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            AdaptiveStack(spacing: 4, alignment: .firstTextBaseline) {
                Text(name).font(.body.weight(.semibold)).foregroundStyle(Color.ink)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(amount).font(.body.weight(.bold)).monospacedDigit().foregroundStyle(Color.ink)
            }
            if let status {
                Text(status).font(.footnote).foregroundStyle(Color.inkSecondary)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

private struct IngredientAmountRow: View {
    let name: String
    let amount: String

    var body: some View {
        AdaptiveStack(spacing: 4, alignment: .firstTextBaseline) {
            Text(name).foregroundStyle(Color.ink).frame(maxWidth: .infinity, alignment: .leading)
            Text(amount).monospacedDigit().foregroundStyle(Color.inkSecondary)
        }
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .combine)
    }
}
