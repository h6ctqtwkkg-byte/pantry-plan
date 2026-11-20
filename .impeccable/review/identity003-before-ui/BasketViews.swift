// Shared basket rendering used by Plan, Shop and saved weeks.
import SwiftUI

func itemCountText(_ n: Int) -> String { "\(n) \(n == 1 ? "item" : "items")" }

/// "$47.66", or says the total is incomplete when some prices are unknown. Unknown prices are never counted as $0.
func basketTotalText(_ basket: Basket) -> String {
    basket.totals.subtotalCents.map(formatCents) ?? "\(formatCents(basket.totals.knownSubtotalCents)) known, total incomplete"
}

struct BudgetStatusCard: View {
    let basket: Basket
    /// The planner's own result, only when it still matches the current inputs.
    var run: AppModel.LastRun? = nil
    var showRecordPrices: (() -> Void)? = nil

    var body: some View {
        let b = basket.budget
        let t = basket.totals
        let missing = t.missingPriceIngredients.joined(separator: ", ")
        Surface(spacing: 8, fill: tone.background) {
            VStack(alignment: .leading, spacing: 8) {
                switch b.status {
                case .within:
                    headline("\(formatCents(b.remainingCents ?? 0)) under budget")
                    meter(t.subtotalCents ?? 0, of: b.budgetCents)
                    detail("Basket \(formatCents(t.subtotalCents ?? 0)) of \(formatCents(b.budgetCents)), before tax and fees.")
                    if let n = run?.shortlistCount {
                        detail("Planned from the \(n) AI \(n == 1 ? "suggestion" : "suggestions") you kept, not from every recipe.")
                    }
                case .over:
                    headline("Over budget by \(formatCents(b.overByCents ?? 0))")
                    meter(t.subtotalCents ?? 0, of: b.budgetCents)
                    detail("Basket \(formatCents(t.subtotalCents ?? 0)) vs \(formatCents(b.budgetCents)) budget.")
                    if run?.status == .over, let n = run?.shortlistCount {
                        detail("No complete plan from the \(n) AI \(n == 1 ? "suggestion" : "suggestions") you kept fits the budget. This is the lowest-cost plan among them, not across all recipes; every dinner is kept.")
                    } else {
                        detail(run?.status == .over
                               ? "No complete plan from these recipes fits the budget. This is the cheapest full plan; every dinner is kept."
                               : "Every dinner is kept. Swap a dinner, add pantry items, or raise the budget.")
                    }
                case .overAtLeast:
                    headline("Over budget by at least \(formatCents(b.overByCents ?? 0))")
                    detail("Known items already total \(formatCents(t.knownSubtotalCents)). No price for: \(missing), so the final total may be higher.")
                case .unknown:
                    headline("Can't confirm the total")
                    detail("Known items \(formatCents(t.knownSubtotalCents)) of \(formatCents(b.budgetCents)). No price for: \(missing). Unknown prices are never counted as $0.")
                    if run?.status == .unknown {
                        detail("No combination of the allowed recipes can be fully priced yet, so the planner picked the one with the fewest unpriced items.")
                    }
                }
            }
            .accessibilityElement(children: .combine)
            if let showRecordPrices, b.status == .unknown || b.status == .overAtLeast {
                Button("Record prices", action: showRecordPrices).buttonStyle(SecondaryButtonStyle()).padding(.top, 4)
            }
        }
    }

    private var tone: Tone {
        switch basket.budget.status {
        case .within: return .brand
        case .over, .overAtLeast: return .danger
        case .unknown: return .caution
        }
    }

    private func headline(_ text: String) -> some View {
        Text(text).font(.title2.weight(.bold)).monospacedDigit().foregroundStyle(tone.foreground)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func detail(_ text: String) -> some View {
        Text(text).font(.subheadline).foregroundStyle(Color.ink).fixedSize(horizontal: false, vertical: true)
    }

    private func meter(_ value: Int, of total: Int) -> some View {
        ProgressView(value: Double(min(value, max(total, 1))), total: Double(max(total, 1)))
            .tint(tone.foreground)
            .accessibilityHidden(true)
    }
}

struct BasketLineRow: View {
    let line: BasketLine
    let product: Product
    var body: some View {
        let l = line
        VStack(alignment: .leading, spacing: 3) {
            HStack(alignment: .firstTextBaseline) {
                Text(l.name).font(.body.weight(.semibold)).foregroundStyle(Color.ink)
                Spacer()
                if l.priceStatus == .missing {
                    Badge(text: product.source == .recorded ? "Price not recorded" : "Price missing", tone: .caution)
                } else {
                    Text(formatCents(l.lineTotalCents ?? 0)).font(.body.weight(.semibold)).monospacedDigit().foregroundStyle(Color.ink)
                }
            }
            Text(product.packageKnown
                 ? "Buying \(qtyText(l.purchasedQty, l.unit)): \(l.packages) × \(product.label)\(l.priceStatus == .known ? " @ \(formatCents(l.unitPriceCents ?? 0))" : "")"
                 : "Need to buy \(qtyText(l.toBuy, l.unit)). Package size not recorded")
                .font(.subheadline).foregroundStyle(Color.ink)
            Text(needText).font(.footnote).foregroundStyle(Color.inkSecondary)
            if product.source == .recorded, let seen = product.observedOn {
                Text("Price you recorded \(dateText(seen)) at \(product.store)").font(.footnote).foregroundStyle(Color.inkSecondary)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(.vertical, 10)
        .accessibilityElement(children: .combine)
    }
    private var needText: String {
        let l = line
        var s = "Recipes need \(qtyText(l.needed, l.unit))"
        if l.pantryUsed > 0 { s += " · \(qtyText(l.pantryUsed, l.unit)) from pantry · \(qtyText(l.toBuy, l.unit)) from this purchase" }
        if product.packageKnown && l.purchasedLeftover > 0 { s += " · \(qtyText(l.purchasedLeftover, l.unit)) of purchase left over" }
        return s
    }
}

/// Everything about a basket: lines, pantry use, leftovers and how the numbers add up.
struct BasketDetailContent: View {
    let basket: Basket
    let people: Int
    let dinners: Int
    let productOf: (String) -> Product

    var body: some View {
        Surface(spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                SectionTitle("Items")
                Spacer()
                Text("\(itemCountText(basket.purchaseLines.count)) · whole packages").font(.footnote).foregroundStyle(Color.inkSecondary)
            }
            .padding(.bottom, 4)
            if basket.purchaseLines.isEmpty {
                Text("Nothing to buy. Your pantry covers these dinners.").font(.subheadline).foregroundStyle(Color.inkSecondary).padding(.vertical, 8)
            }
            ForEach(Array(basket.purchaseLines.enumerated()), id: \.element.id) { i, l in
                if i > 0 { Divider().overlay(Color.hairline) }
                BasketLineRow(line: l, product: productOf(l.ingredientId))
            }
        }
        Surface(spacing: 8) {
            SectionTitle("From your pantry")
            if basket.pantryUsage.isEmpty {
                Text("No pantry items used.").font(.subheadline).foregroundStyle(Color.inkSecondary)
            }
            ForEach(basket.pantryUsage, id: \.ingredientId) { p in
                keyValue(p.name, "use \(qtyText(p.used, p.unit)) · \(qtyText(p.remaining, p.unit)) left")
            }
        }
        Surface(spacing: 8) {
            SectionTitle("Purchased leftovers")
            let left = basket.leftovers.filter { productOf($0.ingredientId).packageKnown }
            if left.isEmpty { Text("None.").font(.subheadline).foregroundStyle(Color.inkSecondary) }
            ForEach(left, id: \.ingredientId) { x in keyValue(x.name, qtyText(x.qty, x.unit)) }
        }
        Surface(padding: 16, spacing: 0) {
            InfoDisclosure(title: "How the numbers add up") {
                let t = basket.totals
                Text("\(people) \(people == 1 ? "person" : "people"), \(dinners) \(dinners == 1 ? "dinner" : "dinners"), \(formatCents(basket.budget.budgetCents)) budget.")
                Text("Purchased food used \(formatCents(t.purchasedCostUsedCents)) + purchased food left over \(formatCents(t.purchasedValueLeftCents)) = \(formatCents(t.knownSubtotalCents))\(t.subtotalCents == nil ? " known items" : "").")
                Text("Pantry food is counted by quantity, not cost. Tax, fees and deposits are not included.")
            }
        }
    }

    private func keyValue(_ k: String, _ v: String) -> some View {
        AdaptiveStack(spacing: 2, alignment: .firstTextBaseline) {
            Text(k).foregroundStyle(Color.ink).frame(maxWidth: .infinity, alignment: .leading)
            Text(v).foregroundStyle(Color.inkSecondary)
        }
        .font(.subheadline)
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .combine)
    }
}

struct BasketDetailScreen: View {
    let basket: Basket
    let people: Int
    let dinners: Int
    let showStoreStatus: Bool
    let productOf: (String) -> Product

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                BasketDetailContent(basket: basket, people: people, dinners: dinners, productOf: productOf)
                if showStoreStatus { StoreStatusCard() }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
        }
        .screenBackground()
        .navigationTitle("Basket")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// Item checklist for the current plan (week == nil) or a saved week.
struct ChecklistView: View {
    @Environment(AppModel.self) private var model
    let basket: Basket
    let productOf: (String) -> Product
    var week: String? = nil

    var body: some View {
        let keys = basket.purchaseLines.map { checkKey($0, productOf($0.ingredientId)) }
        Surface(spacing: 0) {
            ForEach(Array(basket.purchaseLines.enumerated()), id: \.element.id) { i, l in
                if i > 0 { Divider().overlay(Color.hairline) }
                row(l, key: keys[i])
            }
            Button("Clear checks") { model.clearChecks(week: week) }
                .font(.subheadline.weight(.medium))
                .frame(minHeight: 44)
                .foregroundStyle(Color.brand)
                .padding(.top, 4)
        }
    }

    private func row(_ l: BasketLine, key: String) -> some View {
        let p = productOf(l.ingredientId)
        let on = model.isChecked(key, week: week)
        return Button {
            model.setChecked(key, !on, week: week)
        } label: {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Image(systemName: on ? "checkmark.circle.fill" : "circle")
                    .font(.title2).foregroundStyle(on ? Color.brand : Color.inkSecondary)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    Text(l.name).font(.body.weight(.semibold)).strikethrough(on).foregroundStyle(on ? Color.inkSecondary : Color.ink)
                    Text(p.packageKnown ? "\(l.packages) × \(p.label)" : "\(qtyText(l.toBuy, l.unit)) needed, package size not recorded")
                        .font(.subheadline).foregroundStyle(on ? Color.inkSecondary : Color.ink)
                    Text(sourceText(l, p)).font(.footnote).foregroundStyle(Color.inkSecondary)
                }
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 8)
                if l.priceStatus == .missing {
                    Badge(text: "No price", tone: .caution)
                } else {
                    Text(formatCents(l.lineTotalCents ?? 0)).font(.body.weight(.semibold)).monospacedDigit()
                        .foregroundStyle(on ? Color.inkSecondary : Color.ink)
                }
            }
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityValue(on ? "Picked up" : "Not picked up")
        .accessibilityAddTraits(on ? [.isSelected] : [])
    }

    private func sourceText(_ l: BasketLine, _ p: Product) -> String {
        switch p.source {
        case .demo:
            return l.priceStatus == .missing ? "No demo price for this item" : "Demo price, fictional"
        case .recorded:
            if let seen = p.observedOn { return "You recorded this \(dateText(seen)) at \(p.store)" }
            return "No price recorded"
        }
    }
}

/// Progress heading shared by the current list and saved weeks.
struct ChecklistProgress: View {
    let done: Int
    let total: Int
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("\(done) of \(total) picked up").font(.subheadline.weight(.semibold)).monospacedDigit().foregroundStyle(Color.ink)
            ProgressView(value: Double(done), total: Double(max(total, 1))).tint(Color.brand).accessibilityHidden(true)
        }
        .accessibilityElement(children: .combine)
    }
}

/// Where store data stands. Checkout stays disabled and explained until approved access exists.
struct StoreStatusCard: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        if let r = model.storeReadiness {
            Surface(spacing: 8) {
                HStack {
                    SectionTitle("Store")
                    Spacer()
                    Badge(text: r.sourceLabel, tone: r.budgetConfirmed ? .brand : .neutral)
                }
                if !r.connected {
                    Text("No store is connected, so no item has a confirmed store price. Totals use the price source you chose, not a store's current prices.")
                        .font(.footnote).foregroundStyle(Color.inkSecondary).fixedSize(horizontal: false, vertical: true)
                } else {
                    if r.budgetConfirmed, let basket = r.basket {
                        Text("Estimated \(formatCents(basket.totals.subtotalCents ?? 0)) from store quotes, before tax and fees. The retailer's checkout total is final.")
                            .font(.footnote).foregroundStyle(Color.ink).fixedSize(horizontal: false, vertical: true)
                    } else {
                        Text("Budget not confirmed: \(r.blockedLines.count) of \(r.lines.count) items have no confirmed store price.")
                            .font(.footnote).foregroundStyle(Color.ink).fixedSize(horizontal: false, vertical: true)
                    }
                    ForEach(r.blockedLines) { line in
                        LabeledContent(line.name, value: line.state.explanation).font(.footnote)
                    }
                }
                Button("Send to store") {}
                    .buttonStyle(SecondaryButtonStyle())
                    .disabled(!r.checkout.available)
                Text(r.checkout.reason).font(.footnote).foregroundStyle(Color.inkSecondary).fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
