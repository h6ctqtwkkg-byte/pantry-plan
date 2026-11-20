// Shared basket rendering used by Plan, Shop and saved weeks.
import SwiftUI

func itemCountText(_ n: Int) -> String { "\(n) \(n == 1 ? "item" : "items")" }

/// The amount for the active price source, with progress when some groceries lack prices.
func dinnerPriceSummary(_ basket: Basket, packEstimate: ShoppingPackEstimate? = nil) -> String {
    let known = packEstimate?.knownSubtotalCents ?? basket.totals.knownSubtotalCents
    let missing = packEstimate?.missingPriceCount ?? basket.totals.missingPriceCount
    guard missing > 0 else { return formatCents(known) }
    let count = basket.purchaseLines.count
    let priced = count - missing
    guard priced > 0 else { return "No prices yet" }
    return "\(formatCents(known)) so far · \(priced) of \(count) priced"
}

/// A tappable price source inside a field.
struct PriceSourceLink: View {
    let mode: PriceSource
    let open: () -> Void
    var body: some View {
        Button(action: open) {
            HStack(spacing: 4) {
                Text(priceSourceText(mode))
                Image(systemName: "chevron.right").font(.caption2.weight(.semibold)).accessibilityHidden(true)
            }
            .font(.subheadline)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .accessibilityHint("Opens prices")
    }
}

/// Budget status. Detail screens show it with the citrus money mark; the compact Meals form is plain text.
struct BudgetLines: View {
    let basket: Basket
    /// The planner's own result, only when it still matches the current inputs.
    var run: AppModel.LastRun? = nil
    let mode: PriceSource
    var openPrices: (() -> Void)? = nil
    var compact = false
    var packEstimate: ShoppingPackEstimate? = nil

    var body: some View {
        let known = packEstimate?.knownSubtotalCents ?? basket.totals.knownSubtotalCents
        let missingCount = packEstimate?.missingPriceCount ?? basket.totals.missingPriceCount
        let missing = (packEstimate?.missingPriceIngredients ?? basket.totals.missingPriceIngredients).joined(separator: ", ")
        let b = budgetVerdict(knownSubtotal: known, missingPriceCount: missingCount, budgetCents: basket.budget.budgetCents)
        let run = packEstimate == nil ? self.run : nil
        HStack(alignment: .top, spacing: 10) {
            if !compact { FruitMark(fruit: .citrus) }
            VStack(alignment: .leading, spacing: 4) {
                VStack(alignment: .leading, spacing: 4) {
                    if packEstimate == nil, mode == .demo {
                        Text("Sample estimate").font(.subheadline.weight(.semibold)).foregroundStyle(Color.inkSecondary)
                    }
                    switch b.status {
                    case .within:
                        if compact {
                            headline("\(formatCents(known)) of \(formatCents(b.budgetCents)) budget", .good)
                        } else {
                            headline("\(formatCents(known)) of \(formatCents(b.budgetCents)), \(formatCents(b.remainingCents ?? 0)) left", .good)
                        }
                        if !compact, let n = run?.shortlistCount {
                            detail("Planned from the \(n) AI \(n == 1 ? "suggestion" : "suggestions") you kept, not from every recipe.")
                        }
                    case .over:
                        headline("Over budget by \(formatCents(b.overByCents ?? 0))", .danger)
                        detail("Basket \(formatCents(known)) vs \(formatCents(b.budgetCents)) budget.")
                        if compact {
                            EmptyView()
                        } else if run?.status == .over, let n = run?.shortlistCount {
                            detail("No complete plan from the \(n) AI \(n == 1 ? "suggestion" : "suggestions") you kept fits the budget. This is the lowest-cost plan among them, not across all recipes; every dinner is kept.")
                        } else {
                            detail(run?.status == .over
                                   ? "No complete plan from these recipes fits the budget. This is the cheapest full plan; every dinner is kept."
                                   : "Every dinner is kept. Swap a dinner, add pantry items, or raise the budget.")
                        }
                    case .overAtLeast:
                        headline("Over budget by at least \(formatCents(b.overByCents ?? 0))", .danger)
                        detail(dinnerPriceSummary(basket, packEstimate: packEstimate))
                    case .unknown:
                        headline(dinnerPriceSummary(basket, packEstimate: packEstimate), .neutral)
                        detail("Can't tell yet whether this fits your \(formatCents(b.budgetCents)) dinner budget.")
                    }
                }
                .accessibilityElement(children: .combine)
                if !compact, missingCount > 0 {
                    InfoDisclosure(title: "See \(missingCount == 1 ? "the item" : "the \(missingCount) items") without a price") {
                        Text(missing).foregroundStyle(Color.ink)
                        if b.status == .unknown && run?.status == .unknown {
                            Text("No combination of the allowed recipes can be fully priced yet, so the planner picked the one with the fewest unpriced items.")
                                .foregroundStyle(Color.ink)
                        }
                    }
                }
                if packEstimate != nil {
                    Text("Your list prices · Before tax and fees").font(.subheadline).foregroundStyle(Color.inkSecondary)
                } else if let openPrices {
                    PriceSourceLink(mode: mode, open: openPrices)
                    if !compact && (b.status == .unknown || b.status == .overAtLeast) {
                        Button("Record prices", action: openPrices).buttonStyle(SecondaryButtonStyle()).padding(.top, 4)
                    }
                } else {
                    Text(priceSourceText(mode)).font(.subheadline).foregroundStyle(Color.inkSecondary)
                }
            }
        }
    }

    /// The compact form leads Meals, so its budget line is the band's one large figure.
    private func headline(_ text: String, _ tone: Tone) -> some View {
        Text(text).font(compact ? .rounded(.title3) : .body.weight(.bold)).monospacedDigit().foregroundStyle(tone.foreground)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func detail(_ text: String) -> some View {
        Text(text).font(.subheadline).foregroundStyle(Color.ink).fixedSize(horizontal: false, vertical: true)
    }
}

struct BasketLineRow: View {
    let line: BasketLine
    let product: Product
    var packEstimate: ShoppingPackEstimate? = nil
    var body: some View {
        let l = line
        let packPrice = packEstimate?.prices[l.ingredientId]
        let cents = packEstimate == nil ? l.lineTotalCents : packPrice?.totalCents
        VStack(alignment: .leading, spacing: 3) {
            AdaptiveStack(spacing: 4, alignment: .firstTextBaseline) {
                Text(l.name).font(.body.weight(.semibold)).foregroundStyle(Color.ink)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if let cents {
                    Text(formatCents(cents)).font(.body.weight(.semibold)).monospacedDigit().foregroundStyle(Color.ink)
                        .fixedSize()
                } else {
                    Badge(text: "No price yet", tone: .caution)
                }
            }
            Text(purchaseText(packPrice))
                .font(.subheadline).foregroundStyle(Color.ink)
            Text(needText).font(.footnote).foregroundStyle(Color.inkSecondary)
            if packEstimate == nil, product.source == .recorded, let seen = product.observedOn {
                Text("Price you recorded \(dateText(seen)) at \(product.store)").font(.footnote).foregroundStyle(Color.inkSecondary)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(.vertical, 10)
        .accessibilityElement(children: .combine)
    }
    private func purchaseText(_ price: ShoppingPackPrice?) -> String {
        if let price { return "\(packCountText(price.packs)) at \(formatCents(price.pricePerPackCents)) each" }
        let needed = qtyText(line.toBuy, line.unit, ingredientID: line.ingredientId)
        if packEstimate != nil { return "\(needed) needed" }
        guard product.packageKnown else { return "Need to buy \(needed). Package size not recorded" }
        let rate = line.unitPriceCents.map { " at \(formatCents($0)) each" } ?? ""
        return "Buying \(qtyText(line.purchasedQty, line.unit)): \(line.packages) × \(product.label)\(rate)"
    }

    private var needText: String {
        let l = line
        var s = "Shopping quantity \(qtyText(l.needed, l.unit, ingredientID: l.ingredientId))"
        if l.pantryUsed > 0 { s += " · \(qtyText(l.pantryUsed, l.unit)) from pantry · \(qtyText(l.toBuy, l.unit)) from this purchase" }
        if packEstimate == nil && product.packageKnown && l.purchasedLeftover > 0 {
            s += " · \(qtyText(l.purchasedLeftover, l.unit, ingredientID: l.ingredientId)) extra beyond the list"
        }
        return s
    }
}

/// Everything about a basket: lines, pantry use, leftovers and how the numbers add up.
struct BasketDetailContent: View {
    let basket: Basket
    let people: Int
    let dinners: Int
    let productOf: (String) -> Product
    var packEstimate: ShoppingPackEstimate? = nil

    var body: some View {
        FlatSection(spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                SectionTitle("Items")
                Spacer()
                Text(itemCountText(basket.purchaseLines.count)).font(.footnote).foregroundStyle(Color.inkSecondary)
            }
            .padding(.bottom, 4)
            if basket.purchaseLines.isEmpty {
                Text("Nothing to buy. Your pantry covers these dinners.").font(.subheadline).foregroundStyle(Color.inkSecondary).padding(.vertical, 8)
            }
            ForEach(Array(basket.purchaseLines.enumerated()), id: \.element.id) { i, l in
                if i > 0 { RowDivider() }
                BasketLineRow(line: l, product: productOf(l.ingredientId), packEstimate: packEstimate)
            }
        }
        FlatSection {
            HStack(spacing: 8) {
                FruitMark(fruit: .apple, size: 24)
                SectionTitle("From your pantry")
            }
            if basket.pantryUsage.isEmpty {
                Text("No pantry items used.").font(.subheadline).foregroundStyle(Color.inkSecondary)
            }
            ForEach(basket.pantryUsage, id: \.ingredientId) { p in
                keyValue(p.name, "use \(qtyText(p.used, p.unit)) · \(qtyText(p.remaining, p.unit)) left")
            }
        }
        if packEstimate == nil {
            FlatSection {
                SectionTitle("Purchased leftovers")
                let left = basket.leftovers.filter { productOf($0.ingredientId).packageKnown }
                if left.isEmpty { Text("None.").font(.subheadline).foregroundStyle(Color.inkSecondary) }
                ForEach(left, id: \.ingredientId) { x in keyValue(x.name, qtyText(x.qty, x.unit)) }
            }
            FlatSection {
                InfoDisclosure(title: "How the numbers add up") {
                    let t = basket.totals
                    Text("\(people) \(people == 1 ? "person" : "people"), \(dinners) \(dinners == 1 ? "dinner" : "dinners"), \(formatCents(basket.budget.budgetCents)) budget.")
                    Text("Purchases counted toward dinners \(formatCents(t.purchasedCostUsedCents)) + extra purchased quantity \(formatCents(t.purchasedValueLeftCents)) = \(formatCents(t.knownSubtotalCents))\(t.subtotalCents == nil ? " known items" : "").")
                    Text("Pantry food is counted by quantity, not cost. Tax, fees and deposits are not included.")
                }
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
    var budgetMode: PriceSource? = nil
    var run: AppModel.LastRun? = nil
    var packEstimate: ShoppingPackEstimate? = nil

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                if let budgetMode {
                    SummaryField { BudgetLines(basket: basket, run: run, mode: budgetMode, packEstimate: packEstimate) }
                }
                BasketDetailContent(basket: basket, people: people, dinners: dinners, productOf: productOf, packEstimate: packEstimate)
                if showStoreStatus { StoreStatusSection() }
            }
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
    var showsDetails = false
    var showsDemoPriceSource = true
    var packEstimate: ShoppingPackEstimate? = nil
    var hidePickedUp = false
    var canChangeChecks = true
    var showsClearChecks = true

    /// One paper sheet for the whole list, with aisle labels inside it, so the checklist reads as
    /// a single grocery list rather than a stack of separate boxes.
    var body: some View {
        let visible = hidePickedUp ? basket.purchaseLines.filter { !isPickedUp($0) } : basket.purchaseLines
        let groups = shoppingDepartments(visible)
        VStack(alignment: .leading, spacing: 0) {
            if hidePickedUp && visible.isEmpty {
                Text(showsDetails ? "All dinner groceries picked up." : "All items picked up.")
                    .foregroundStyle(Color.inkSecondary)
                    .padding(16)
            }
            if !groups.isEmpty {
                PaperList {
                    ForEach(Array(groups.enumerated()), id: \.element.id) { gi, group in
                        if gi > 0 { RowDivider() }
                        // Aisle names lead with the checkboxes: bold ink, the list's only headings.
                        Text(group.department.rawValue)
                            .font(.rounded(.headline, weight: .bold)).foregroundStyle(Color.ink)
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityAddTraits(.isHeader)
                            .padding(.horizontal, 14)
                            .padding(.top, gi == 0 ? 14 : 18)
                            .padding(.bottom, 2)
                        ForEach(Array(group.lines.enumerated()), id: \.element.id) { li, line in
                            if li > 0 { PaperDivider(inset: 58) }
                            HStack(spacing: 0) {
                                row(line)
                                if showsDetails {
                                    NavigationLink {
                                        ShoppingIngredientDetailView(ingredientID: line.ingredientId)
                                    } label: {
                                        Image(systemName: "info.circle")
                                            .font(.title3)
                                            .frame(minWidth: 44, minHeight: 44)
                                            .contentShape(Rectangle())
                                    }
                                    .accessibilityLabel("Details for \(line.name)")
                                    .accessibilityHint("Shows quantities and pack prices")
                                    .padding(.trailing, 6)
                                }
                            }
                        }
                    }
                }
            }
            if showsClearChecks && canChangeChecks && basket.purchaseLines.contains(where: isPickedUp) {
                Button("Clear checks") { model.clearChecks(week: week) }
                    .font(.subheadline.weight(.medium))
                    .frame(minHeight: 44)
                    .padding(.horizontal, 16)
                    .padding(.top, 4)
            }
        }
    }

    private func isPickedUp(_ line: BasketLine) -> Bool {
        // The current list counts packs in the cart, so a mark made before a swap still counts.
        // A saved week is a fixed snapshot and keeps its exact marks.
        if week == nil { return model.pickup(for: line, product: productOf(line.ingredientId)).isPickedUp }
        let key = shoppingCheckKey(line, productOf(line.ingredientId), packPrice: packEstimate?.prices[line.ingredientId])
        return model.isChecked(key, week: week)
    }

    private func row(_ l: BasketLine) -> some View {
        let p = productOf(l.ingredientId)
        let packPrice = packEstimate?.prices[l.ingredientId]
        let key = shoppingCheckKey(l, p, packPrice: packPrice)
        let cents = packEstimate == nil ? l.lineTotalCents : packPrice?.totalCents
        let quantity: String
        if let packPrice {
            quantity = "\(packCountText(packPrice.packs)) at \(formatCents(packPrice.pricePerPackCents)) each"
        } else if packEstimate != nil {
            quantity = "\(qtyText(l.toBuy, l.unit, ingredientID: l.ingredientId)) needed"
        } else if p.packageKnown {
            quantity = "\(l.packages) × \(p.label)"
        } else {
            quantity = "\(qtyText(l.toBuy, l.unit)) needed, package size not recorded"
        }
        let pickup = week == nil ? model.pickup(for: l, product: p) : nil
        let on = pickup?.isPickedUp ?? model.isChecked(key, week: week)
        let showSource = packEstimate == nil && (showsDemoPriceSource || p.source != .demo || l.priceStatus == .missing)
        return ShoppingCheckRow(name: l.name, quantity: quantity, cents: cents, on: on,
                                source: showSource ? sourceText(l, p) : nil, hasAccessory: showsDetails,
                                cartNote: pickup?.note, partlyInCart: pickup?.isPartial ?? false) {
            if week == nil {
                model.setPickedUp(l, !on, product: p)
            } else {
                model.setChecked(key, !on, week: week)
            }
        }
        .disabled(!canChangeChecks)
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

struct ShoppingCheckRow: View {
    let name: String
    let quantity: String
    let cents: Int?
    let on: Bool
    var source: String? = nil
    var hasAccessory = false
    /// Set when the packs in the cart differ from what the list now asks for, e.g. "1 of 2 in your cart".
    var cartNote: String? = nil
    /// Some packs are in the cart, but not all the list now asks for.
    var partlyInCart = false
    let toggle: () -> Void
    @Environment(\.dynamicTypeSize) private var typeSize
    /// A large checkoff that grows with the text, for tapping in the aisle.
    @ScaledMetric(relativeTo: .title2) private var checkSide: CGFloat = 30

    var body: some View {
        Button(action: toggle) {
            HStack(alignment: .center, spacing: 14) {
                Image(systemName: on ? "checkmark.circle.fill" : (partlyInCart ? "circle.lefthalf.filled" : "circle"))
                    .font(.system(size: checkSide))
                    .foregroundStyle(on ? Color.action : (partlyInCart ? Color.caution : Color.inkSecondary))
                    .frame(width: checkSide, height: checkSide)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    Text(name).font(.body.weight(.semibold)).strikethrough(on).foregroundStyle(on ? Color.inkSecondary : Color.ink)
                    // Packs at full body size: what to pick off the shelf.
                    Text(quantity)
                        .font(.body).monospacedDigit().foregroundStyle(on ? Color.inkSecondary : Color.ink)
                    if let cartNote {
                        Text(cartNote).font(.footnote.weight(.semibold))
                            .foregroundStyle(partlyInCart ? Color.caution : Color.inkSecondary)
                    }
                    if let source {
                        Text(source).font(.footnote).foregroundStyle(Color.inkSecondary)
                    }
                    if typeSize.isAccessibilitySize { amount(cents, on: on) }
                }
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                if !typeSize.isAccessibilitySize {
                    Spacer(minLength: 8)
                    amount(cents, on: on)
                }
            }
            .padding(.vertical, 12)
            .padding(.leading, 14)
            .padding(.trailing, hasAccessory ? 4 : 14)
            .frame(maxWidth: .infinity, minHeight: 60, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        // The cart note is already read as part of the row, so the value stays a plain state.
        .accessibilityValue(on ? "Picked up" : (partlyInCart ? "Partly picked up" : "Not picked up"))
        .accessibilityAddTraits(on ? [.isSelected] : [])
    }

    @ViewBuilder private func amount(_ cents: Int?, on: Bool) -> some View {
        if let cents {
            Text(formatCents(cents)).font(.body.weight(.semibold)).monospacedDigit()
                .foregroundStyle(on ? Color.inkSecondary : Color.ink)
                .fixedSize()
        } else {
            Badge(text: "No price yet", tone: .caution)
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
            ProgressView(value: Double(done), total: Double(max(total, 1))).tint(Color.action).accessibilityHidden(true)
        }
        .accessibilityElement(children: .combine)
    }
}

/// Price source for this basket and a route to the separate local store review.
struct StoreStatusSection: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        if let r = model.storeReadiness {
            FlatSection {
                HStack {
                    SectionTitle("Store")
                    Spacer()
                    Badge(text: r.sourceLabel, tone: r.budgetConfirmed ? .good : .neutral)
                }
                if !r.connected {
                    Text("This dinner estimate uses the price source you chose. Store estimates are reviewed separately.")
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
                NavigationLink("Shop a local store") { LocalStoresView() }
                    .buttonStyle(SecondaryButtonStyle())
            }
        }
    }
}
