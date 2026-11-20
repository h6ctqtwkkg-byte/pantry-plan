import SwiftUI

struct ShopView: View {
    @Environment(AppModel.self) private var model
    @Binding var tab: AppTab
    let openPrices: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if let plan = model.data.plan, let basket = model.currentBasket, !basket.purchaseLines.isEmpty {
                    let catalog = model.priceCatalog
                    let productOf: (String) -> Product = { model.product($0, in: catalog) }
                    let keys = basket.purchaseLines.map { checkKey($0, productOf($0.ingredientId)) }
                    Surface {
                        VStack(alignment: .leading, spacing: 2) {
                            if let subtotal = basket.totals.subtotalCents {
                                Text(formatCents(subtotal)).font(.largeTitle.weight(.bold)).monospacedDigit().foregroundStyle(Color.ink)
                                Text(itemCountText(keys.count)).font(.subheadline).foregroundStyle(Color.inkSecondary)
                            } else {
                                Text("Total incomplete").font(.title.weight(.bold)).foregroundStyle(Color.caution)
                                Text("\(formatCents(basket.totals.knownSubtotalCents)) known. \(basket.totals.missingPriceCount) of \(itemCountText(keys.count)) without a price.")
                                    .font(.subheadline).monospacedDigit().foregroundStyle(Color.ink)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                        .accessibilityElement(children: .combine)
                        ChecklistProgress(done: keys.filter { model.isChecked($0) }.count, total: keys.count)
                        Button(action: openPrices) {
                            PriceSourceBadge(mode: model.data.settings.priceMode)
                                .frame(minHeight: 44)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityHint("Opens prices")
                        Text("For \(plan.slots.count) \(plan.slots.count == 1 ? "dinner" : "dinners"), before tax and fees.")
                            .font(.footnote).foregroundStyle(Color.inkSecondary)
                    }
                    ChecklistView(basket: basket, productOf: productOf)
                    if basket.budget.status != .within {
                        BudgetStatusCard(basket: basket, showRecordPrices: openPrices)
                    }
                    StoreStatusCard()
                    Surface(spacing: 0) {
                        InfoDisclosure(title: "Does checking off change my pantry?") {
                            Text("No. Checking items off doesn't change your pantry. Update quantities in Pantry after you shop or cook.")
                        }
                    }
                } else {
                    EmptyStateView(symbol: "cart", title: model.data.plan == nil ? "Nothing to buy yet" : "Nothing to buy",
                                   message: model.data.plan == nil ? "Plan your dinners and your shopping list appears here." : "Your pantry covers this plan.") {
                        Button("Go to Plan") { tab = .plan }.buttonStyle(SecondaryButtonStyle())
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
        }
        .screenBackground()
        .navigationTitle("Shop")
    }
}

struct PantryView: View {
    @Environment(AppModel.self) private var model
    @FocusState private var focused: String?
    @State private var search = ""

    private var visible: [Ingredient] {
        let q = search.trimmingCharacters(in: .whitespacesAndNewlines)
        return q.isEmpty ? model.sample.ingredients : model.sample.ingredients.filter { $0.name.localizedCaseInsensitiveContains(q) }
    }

    private func group(_ unit: IngredientUnit) -> [Ingredient] { visible.filter { $0.unit == unit } }

    /// Same order as on screen, for the keyboard's Next button.
    private var order: [String] { IngredientUnit.allCases.flatMap { group($0) }.map(\.id) }

    var body: some View {
        let basket = model.currentBasket
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("\(model.data.pantry.count) of \(model.sample.ingredients.count) items stocked")
                        .font(.subheadline).foregroundStyle(Color.inkSecondary)
                    Spacer()
                }
                ForEach(IngredientUnit.allCases, id: \.self) { unit in
                    let items = group(unit)
                    if !items.isEmpty {
                        Surface(spacing: 0) {
                            SectionTitle(title(unit)).padding(.bottom, 4)
                            ForEach(Array(items.enumerated()), id: \.element.id) { i, ing in
                                if i > 0 { Divider().overlay(Color.hairline) }
                                row(ing, basket: basket)
                            }
                        }
                    }
                }
                if visible.isEmpty {
                    Text("No items match.").font(.subheadline).foregroundStyle(Color.inkSecondary)
                }
                Surface(spacing: 0) {
                    InfoDisclosure(title: "How the pantry works") {
                        Text("Enter whole numbers. Blank means none. Pantry Plan uses what you have before buying more, and never reduces your pantry automatically. Update it here after you shop or cook.")
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
        }
        .screenBackground()
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle("Pantry")
        .searchable(text: $search, prompt: "Find an ingredient")
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Button("Next") {
                    if let f = focused, let i = order.firstIndex(of: f), i + 1 < order.count { focused = order[i + 1] }
                }
                .disabled(focused == nil || focused == order.last)
                Spacer()
                Button("Done") {
                    focused = nil
                    dismissKeyboard()
                }
            }
        }
    }

    private func title(_ unit: IngredientUnit) -> String {
        switch unit {
        case .g: return "By weight (g)"
        case .ml: return "By volume (ml)"
        case .count: return "By count"
        }
    }

    private func row(_ ing: Ingredient, basket: Basket?) -> some View {
        let need = basket?.lines.first { $0.ingredientId == ing.id }
        return VStack(alignment: .leading, spacing: 4) {
            AdaptiveStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(ing.name).font(.body).foregroundStyle(Color.ink).fixedSize(horizontal: false, vertical: true)
                    if let need {
                        Text("This plan needs \(qtyText(need.needed, need.unit))").font(.footnote).foregroundStyle(Color.inkSecondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                HStack(spacing: 6) {
                    TextField("0", text: Binding(get: { model.pantryText[ing.id] ?? "" },
                                                 set: { model.setPantryText(ing.id, $0) }))
                        .keyboardType(.numberPad)
                        .multilineTextAlignment(.trailing)
                        .monospacedDigit()
                        .focused($focused, equals: ing.id)
                        .padding(.horizontal, 10)
                        .frame(minWidth: 84, maxWidth: 110, minHeight: 44)
                        .inputField(invalid: model.pantryErrors[ing.id] != nil)
                        .accessibilityLabel("\(ing.name) on hand, in \(ing.unit.label)")
                    Text(ing.unit.label).font(.subheadline).foregroundStyle(Color.inkSecondary).accessibilityHidden(true)
                }
            }
            if let e = model.pantryErrors[ing.id] {
                Text(e).font(.footnote).foregroundStyle(Color.danger).fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.vertical, 8)
    }
}
