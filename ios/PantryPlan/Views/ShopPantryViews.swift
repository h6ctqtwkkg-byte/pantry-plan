import SwiftUI

/// The Shopping List tab: a checklist first. A compact total and price source sit on top, Add a
/// grocery right above the items, and pricing the whole list or clearing checkmarks are named
/// controls after the items. Pack prices for one item live in that item's details.
struct ShopView: View {
    @Environment(AppModel.self) private var model
    let openDinners: () -> Void
    let openPrices: () -> Void
    @State private var hidePickedUp = false
    @State private var confirmClear = false
    /// Not a conditional link: fixing the last invalid amount removes the notice, and the
    /// pushed Pantry must stay open until the shopper goes Back.
    @State private var showPantry = false
    /// Started from the total: the existing one-at-a-time pack price queue, bound to this exact plan.
    @State private var priceQueue: ShoppingPriceQueue?
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let basket = model.currentBasket
        let mode = model.data.settings.priceMode
        let catalog = model.priceCatalog
        let productOf: (String) -> Product = { model.product($0, in: catalog) }
        let listIsCurrent = !model.planIsStale && model.pantryErrors.isEmpty
        let packEstimate = basket.flatMap { model.shoppingPackEstimate(for: $0) }
        let extras = model.data.extraGroceries
        let dinnerLines = basket?.purchaseLines ?? []
        let activeDinners = listIsCurrent ? dinnerLines : []
        let shareBasket = activeDinners.isEmpty ? nil : basket
        let itemCount = activeDinners.count + extras.count
        // A grocery counts as picked up when the packs in the cart cover what the list asks for now,
        // so a mark made before a swap still counts and a short one shows as "1 of 2 in your cart".
        let pickedLines = activeDinners.filter { model.pickup(for: $0, product: productOf($0.ingredientId)).isPickedUp }
        let pickedUp = pickedLines.count + extras.filter { model.isChecked($0.checkKey) }.count
        let pickedKeys = Set(pickedLines.map {
            shoppingCheckKey($0, productOf($0.ingredientId), packPrice: packEstimate?.prices[$0.ingredientId])
        })
        let leftovers = listIsCurrent ? model.cartLeftovers : []
        let pantryCoversDinners = listIsCurrent && basket != nil && dinnerLines.isEmpty
        // A plan the pantry covers can go straight to cooking, even if extras are left to buy.
        let readyToCook = model.data.plan != nil && listIsCurrent && basket != nil
            && (pantryCoversDinners || pickedUp == itemCount)

        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                if let plan = model.data.plan {
                    let dinners = plan.slots.count
                    Text("\(dinners) \(dinners == 1 ? "dinner" : "dinners") · \(plan.people) \(plan.people == 1 ? "person" : "people")")
                        .font(.subheadline).foregroundStyle(Color.inkSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, 16)
                        .padding(.top, 8)
                }
                if let basket, !dinnerLines.isEmpty {
                    summary(basket, mode: mode, listIsCurrent: listIsCurrent,
                            packEstimate: packEstimate, hasExtras: !extras.isEmpty)
                    if !listIsCurrent {
                        FlatSection {
                            MessageRow(text: model.planIsStale
                                       ? "These dinner groceries are for your previous setup. Update the plan on Meals to refresh them."
                                       : "These dinner groceries use your last valid pantry amounts. Fix the amounts in Pantry to update them.",
                                       tone: .caution, symbol: "exclamationmark.triangle")
                            if model.planIsStale {
                                Button("Go to Meals", action: openDinners).buttonStyle(SecondaryButtonStyle())
                            } else {
                                Button("Go to Pantry") { showPantry = true }.buttonStyle(SecondaryButtonStyle())
                            }
                        }
                    }
                } else if extras.isEmpty || !listIsCurrent {
                    // With nothing to check off yet, the way forward is the one main action.
                    EmptyStateView(fruit: .citrus, title: emptyTitle, message: emptyMessage) {
                        if model.data.plan != nil && !model.pantryErrors.isEmpty {
                            Button("Go to Pantry") { showPantry = true }.buttonStyle(PrimaryButtonStyle())
                        } else if !readyToCook {
                            Button("Go to Meals", action: openDinners).buttonStyle(PrimaryButtonStyle())
                        }
                    }
                }
                if listIsCurrent, !model.listNotice.isEmpty {
                    // What a swap, undo or pantry edit did to a list already being shopped or priced.
                    FlatSection {
                        MessageRow(text: "Your list changed. " + model.listNotice.joined(separator: " "),
                                   tone: .caution, symbol: "arrow.triangle.2.circlepath")
                        Button("Got it") { model.dismissListNotice() }.buttonStyle(SecondaryButtonStyle())
                    }
                }
                FlatSection(spacing: 10) {
                    if itemCount > 0 {
                        progress(pickedUp: pickedUp, itemCount: itemCount)
                    }
                    // Large text keeps the handoff in the scroll instead of pinning a tall bar.
                    if readyToCook && typeSize.isAccessibilitySize {
                        cookAction(pantryCoversDinners: pantryCoversDinners)
                    }
                    if !listIsCurrent && !extras.isEmpty {
                        Text("Sharing currently includes extra groceries only.")
                            .font(.footnote).foregroundStyle(Color.inkSecondary)
                    }
                }
                if let basket, !dinnerLines.isEmpty {
                    ChecklistView(basket: basket, productOf: productOf, showsDetails: true,
                                  showsDemoPriceSource: mode != .demo, packEstimate: packEstimate,
                                  hidePickedUp: listIsCurrent && hidePickedUp, canChangeChecks: listIsCurrent,
                                  showsClearChecks: false)
                }
                if !leftovers.isEmpty {
                    CartLeftoversView(leftovers: leftovers)
                }
                if !extras.isEmpty {
                    ExtraGroceriesView(groceries: extras, hidePickedUp: hidePickedUp)
                }
                // Quiet text, after the items: the checklist leads, adding is always one tap away.
                NavigationLink {
                    ExtraGroceryEditor()
                } label: {
                    Label("Add a grocery", systemImage: "plus")
                        .font(.subheadline.weight(.semibold))
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
                .accessibilityHint("Adds something that isn't for these dinners")
                .padding(.horizontal, 16)
                .padding(.top, 12)
                listTools(listIsCurrent: listIsCurrent, hasDinnerLines: !dinnerLines.isEmpty,
                          hasExtras: !extras.isEmpty, pickedUp: pickedUp)
            }
            .padding(.bottom, 24)
        }
        .screenBackground()
        .navigationTitle("Shopping List")
        // Keep the cooking handoff visible once the pantry covers the dinners or the list is complete.
        .safeAreaInset(edge: .bottom) {
            if readyToCook && !typeSize.isAccessibilitySize {
                cookAction(pantryCoversDinners: pantryCoversDinners).background(.bar)
            }
        }
        .onChange(of: readyToCook) { _, ready in
            if ready {
                AccessibilityNotification.Announcement(pantryCoversDinners
                    ? "Your pantry covers these dinners. Cook a dinner is ready."
                    : "Everything is picked up. Cook a dinner is ready.").post()
            }
        }
        // The whole pantry, pushed here with Back, for fixing an invalid amount.
        .navigationDestination(isPresented: $showPantry) { PantryView() }
        .navigationDestination(item: $priceQueue) { queue in
            ShoppingPriceEntry(ingredientIDs: queue.ingredientIDs, planCreatedAt: queue.planCreatedAt)
        }
        .toolbar {
            // Stale or pantry-blocked dinner lines are never shared; extras alone still can be.
            if shareBasket != nil || !extras.isEmpty {
                ToolbarItem(placement: .topBarTrailing) {
                    let list = shareBasket.map { basket in
                        shoppingListText(basket, mode: mode, productOf: productOf, packEstimate: packEstimate,
                                         extras: extras) { key in
                            key.hasPrefix(ExtraGrocery.checkKeyPrefix) ? model.isChecked(key) : pickedKeys.contains(key)
                        }
                    } ?? extraShoppingListText(extras) { model.isChecked($0) }
                    ShareLink(item: list) {
                        Image(systemName: "square.and.arrow.up")
                            .frame(minWidth: 44, minHeight: 44)
                    }
                    .accessibilityLabel(shareBasket == nil ? "Share extra groceries" : "Share shopping list")
                    .accessibilityHint("Includes which items you’ve picked up")
                }
            }
        }
        .confirmationDialog(listIsCurrent ? "Clear all checkmarks?" : "Clear extra grocery checkmarks?",
                            isPresented: $confirmClear, titleVisibility: .visible) {
            Button(listIsCurrent ? "Clear checkmarks" : "Clear extra grocery checkmarks", role: .destructive) {
                model.clearShoppingChecks(includeDinners: listIsCurrent)
            }
        } message: {
            Text(listIsCurrent ? "Every item on the list goes back to not picked up." : "Extra groceries go back to not picked up.")
        }
    }

    private func summary(_ basket: Basket, mode: PriceSource, listIsCurrent: Bool,
                         packEstimate: ShoppingPackEstimate?, hasExtras: Bool) -> some View {
        let known = packEstimate?.knownSubtotalCents ?? basket.totals.knownSubtotalCents
        let missing = packEstimate?.missingPriceCount ?? basket.totals.missingPriceCount
        let overBy = known - basket.budget.budgetCents
        let source = packEstimate == nil ? priceSourceText(mode) : "Your list prices"
        let isSample = packEstimate == nil && mode == .demo
        return VStack(alignment: .leading, spacing: 4) {
            VStack(alignment: .leading, spacing: 4) {
                if hasExtras {
                    Text("Dinner groceries").font(.subheadline.weight(.semibold)).foregroundStyle(Color.ink)
                }
                if isSample {
                    Text("Sample estimate").font(.subheadline.weight(.semibold)).foregroundStyle(Color.inkSecondary)
                }
                Text(dinnerPriceSummary(basket, packEstimate: packEstimate))
                    .font(missing == 0 ? .rounded(.title2) : .headline)
                    .monospacedDigit().foregroundStyle(Color.ink)
                    .fixedSize(horizontal: false, vertical: true)
                if overBy > 0 {
                    let qualifier = missing > 0 ? "At least " : ""
                    Text("\(qualifier)\(formatCents(overBy)) over your \(formatCents(basket.budget.budgetCents)) budget")
                        .font(.subheadline.weight(.semibold)).foregroundStyle(Color.danger)
                } else if missing > 0 {
                    Text("Can't tell yet whether this fits your \(formatCents(basket.budget.budgetCents)) dinner budget.")
                        .font(.subheadline).foregroundStyle(Color.inkSecondary)
                }
            }
            .accessibilityElement(children: .combine)
            if listIsCurrent || packEstimate != nil {
                Text("\(source) · Before tax and fees")
                    .font(.footnote).foregroundStyle(Color.inkSecondary)
            } else {
                Text("Before tax and fees").font(.footnote).foregroundStyle(Color.inkSecondary)
                PriceSourceLink(mode: mode, open: openPrices)
            }
            storePricesPath(basket, listIsCurrent: listIsCurrent)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }

    /// One quiet path from the total to the items still without a list price, in aisle order, so the
    /// shopper doesn't scroll to List tools first. Only for a current, valid plan; once every item has a
    /// price it disappears, and single items stay editable from their details or Price this list.
    @ViewBuilder private func storePricesPath(_ basket: Basket, listIsCurrent: Bool) -> some View {
        if listIsCurrent, let plan = model.data.plan {
            let lines = shoppingDepartments(basket.purchaseLines).flatMap(\.lines)
            let unpriced = lines.filter { model.shoppingPackPrice(for: $0) == nil }
            if !unpriced.isEmpty {
                Button {
                    priceQueue = ShoppingPriceQueue(ingredientIDs: unpriced.map(\.ingredientId), planCreatedAt: plan.createdAt)
                } label: {
                    Label(unpriced.count == lines.count ? "Add store prices" : "Add missing prices", systemImage: "tag")
                        .font(.subheadline.weight(.semibold))
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
                .accessibilityHint("Enter the packs and the price of one pack for \(itemCountText(unpriced.count)) without a list price, one at a time")
            }
        }
    }

    /// Returns through the Meals root route, where each dinner opens its cooking steps.
    private func cookAction(pantryCoversDinners: Bool) -> some View {
        VStack(spacing: 6) {
            Text(pantryCoversDinners ? "Your pantry covers these dinners." : "Everything is picked up.")
                .font(.subheadline.weight(.semibold)).foregroundStyle(Color.ink)
            Button(action: openDinners) { Label("Cook a dinner", systemImage: "fork.knife") }
                .buttonStyle(PrimaryButtonStyle())
                .accessibilityHint("Goes to Meals. Tap a dinner there to see its cooking steps.")
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    private func progress(pickedUp: Int, itemCount: Int) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            AdaptiveStack(spacing: 8, alignment: .center) {
                Text(pickedUp == 0 ? "Tap a grocery to check it off." : "\(pickedUp) of \(itemCount) picked up")
                    .font(.body.weight(.semibold)).monospacedDigit().foregroundStyle(Color.ink)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if pickedUp > 0 || hidePickedUp {
                    Button(hidePickedUp ? "Show picked up" : "Hide picked up") { hidePickedUp.toggle() }
                        .font(.subheadline.weight(.semibold))
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
            }
            if pickedUp > 0 {
                ProgressView(value: Double(pickedUp), total: Double(max(itemCount, 1)))
                    .tint(Color.action)
                    .accessibilityHidden(true)
            }
        }
    }

    /// Named secondary controls after the items: price the whole list, clear checkmarks, reminders.
    @ViewBuilder private func listTools(listIsCurrent: Bool, hasDinnerLines: Bool, hasExtras: Bool,
                                        pickedUp: Int) -> some View {
        let plan = model.data.plan
        let canPrice = listIsCurrent && hasDinnerLines && plan != nil
        let reminders = listIsCurrent && model.currentBasket != nil
            ? plan.map { StarterCookingGuide.pantryReminders(for: $0.slots, in: model.sample.recipes) } ?? []
            : []
        let hasTools = listIsCurrent || pickedUp > 0
        if hasTools || hasDinnerLines {
            VStack(alignment: .leading, spacing: 0) {
                if hasTools {
                    ShelfLabel("List tools")
                        .padding(.horizontal, 16)
                        .padding(.top, 28)
                        .padding(.bottom, 8)
                    PaperList {
                        if canPrice, let plan {
                            NavigationLink {
                                ShoppingPricesView(planCreatedAt: plan.createdAt)
                            } label: {
                                PaperRowLabel(title: hasExtras ? "Price dinner groceries" : "Price this list",
                                              detail: "Packs and pack prices for several items",
                                              symbol: "tag", chevron: true)
                            }
                            .buttonStyle(.plain)
                            .accessibilityHint("Enter packs and pack prices for each item")
                        }
                        if pickedUp > 0 {
                            if canPrice { PaperDivider(inset: 54) }
                            Button { confirmClear = true } label: {
                                PaperRowLabel(title: listIsCurrent ? "Clear checkmarks" : "Clear extra grocery checkmarks",
                                              symbol: "arrow.counterclockwise")
                            }
                            .buttonStyle(.plain)
                        }
                        if !reminders.isEmpty {
                            if canPrice || pickedUp > 0 { PaperDivider(inset: 14) }
                            InfoDisclosure(title: "Before you shop") {
                                ForEach(reminders) { reminder in
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(reminder.dinner).fontWeight(.semibold).foregroundStyle(Color.ink)
                                        Text(reminder.note)
                                    }
                                    .accessibilityElement(children: .combine)
                                }
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 4)
                        }
                        if listIsCurrent {
                            if canPrice || pickedUp > 0 || !reminders.isEmpty { PaperDivider(inset: 54) }
                            NavigationLink {
                                LocalStoresView()
                            } label: {
                                PaperRowLabel(title: "Retailer websites", symbol: "storefront", chevron: true)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                if hasDinnerLines {
                    Text("After you shop or cook, update your pantry in More.")
                        .font(.footnote).foregroundStyle(Color.inkSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, 16)
                        .padding(.top, 12)
                }
            }
        }
    }

    private var emptyTitle: String {
        if model.data.plan == nil { return "Nothing to buy yet" }
        if model.planIsStale || !model.pantryErrors.isEmpty || model.currentBasket == nil { return "Review your plan" }
        return "Nothing to buy"
    }

    private var emptyMessage: String {
        if model.data.plan == nil { return "Plan dinners to start your list, or add a grocery." }
        if !model.pantryErrors.isEmpty { return "Fix the invalid amounts in Pantry to update what you need." }
        if model.planIsStale || model.currentBasket == nil { return "Plan again on Meals to get a shopping list for your current setup." }
        return "You already have the dinner groceries you need."
    }

}


/// Groceries the shopper checked off before a swap or pantry change took them off the list. They
/// are not in the estimate. The shopper puts them back or keeps them, then clears the row.
struct CartLeftoversView: View {
    @Environment(AppModel.self) private var model
    let leftovers: [CartLeftover]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 4) {
                ShelfLabel("In your cart, no longer needed")
                Text("Your plan changed after you picked these up. Put them back or keep them. They aren't in the estimate.")
                    .font(.footnote).foregroundStyle(Color.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 16)
            .padding(.top, 24)
            .padding(.bottom, 8)
            PaperList {
                ForEach(Array(leftovers.enumerated()), id: \.element.id) { index, item in
                    if index > 0 { PaperDivider() }
                    HStack(spacing: 12) {
                        Text(item.name).font(.body.weight(.semibold)).foregroundStyle(Color.ink)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Button("Clear") { model.removeCartLeftover(item) }
                            .font(.subheadline.weight(.semibold))
                            .frame(minWidth: 44, minHeight: 44)
                            .contentShape(Rectangle())
                            .accessibilityLabel("Clear \(item.name) from this section")
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 4)
                    .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
                }
            }
        }
    }
}

struct PantryView: View {
    @Environment(AppModel.self) private var model
    @FocusState private var focused: String?
    @State private var search = ""
    var planOnly = false

    init(planOnly: Bool = false) { self.planOnly = planOnly }

    private var visible: [Ingredient] {
        let q = search.trimmingCharacters(in: .whitespacesAndNewlines)
        let ids = planOnly ? Set(model.currentBasket?.lines.map(\.ingredientId) ?? []) : nil
        return model.sample.ingredients.filter { ingredient in
            (ids?.contains(ingredient.id) ?? true) && (q.isEmpty || ingredient.name.localizedCaseInsensitiveContains(q))
        }
    }

    private func group(_ unit: IngredientUnit) -> [Ingredient] { visible.filter { $0.unit == unit } }

    /// Same order as on screen, for the keyboard's Next button.
    private var order: [String] { IngredientUnit.allCases.flatMap { group($0) }.map(\.id) }

    var body: some View {
        let basket = model.currentBasket
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                SummaryField {
                    HStack(alignment: .top, spacing: 10) {
                        FruitMark(fruit: .apple)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(planOnly ? "Check what you have" : "\(model.data.pantry.count) of \(model.sample.ingredients.count) items stocked")
                                .font(.body.weight(.bold)).monospacedDigit().foregroundStyle(Color.ink)
                            Text("Plans use what you have before buying more.")
                                .font(.subheadline).foregroundStyle(Color.inkSecondary).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                ForEach(IngredientUnit.allCases, id: \.self) { unit in
                    let items = group(unit)
                    if !items.isEmpty {
                        SectionTitle(title(unit))
                            .padding(.horizontal, 16)
                            .padding(.top, 16)
                            .padding(.bottom, 4)
                        ForEach(items) { ing in
                            row(ing, basket: basket)
                            RowDivider().padding(.leading, 16)
                        }
                    }
                }
                if visible.isEmpty {
                    Text(search.isEmpty && planOnly ? "No ingredients to review for this plan." : "No items match.")
                        .font(.subheadline).foregroundStyle(Color.inkSecondary).padding(16)
                }
                FlatSection {
                    InfoDisclosure(title: "How the pantry works") {
                        Text("Enter whole numbers. Blank means none. Easy Dinners uses what you have before buying more, and never reduces your pantry automatically. Update it here after you shop or cook.")
                    }
                }
            }
            .padding(.bottom, 16)
        }
        .screenBackground()
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle(planOnly ? "Pantry for this plan" : "Pantry")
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
        case .g: return "By weight (oz)"
        case .ml: return "By volume (fl oz)"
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
                        if planOnly && model.pantryErrors[ing.id] == nil {
                            Text(need.toBuy > 0 ? "\(qtyText(need.toBuy, need.unit)) to buy" : "Covered by your pantry")
                                .font(.footnote).foregroundStyle(Color.inkSecondary)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                HStack(spacing: 6) {
                    if ing.unit == .count {
                        TextField(ing.name, text: Binding(get: { model.pantryText[ing.id] ?? "" },
                                                          set: { model.setPantryText(ing.id, $0) }), prompt: fieldPrompt("0"))
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                            .monospacedDigit()
                            .focused($focused, equals: ing.id)
                            .padding(.horizontal, 10)
                            .frame(minWidth: 84, maxWidth: 110, minHeight: 44)
                            .inputField(invalid: model.pantryErrors[ing.id] != nil)
                            .accessibilityLabel("\(ing.name) on hand, how many")
                    } else {
                        OuncesPantryField(ingredient: ing, focused: $focused)
                    }
                    Text(ing.unit == .g ? "oz" : ing.unit == .ml ? "fl oz" : "")
                        .font(.subheadline).foregroundStyle(Color.inkSecondary).accessibilityHidden(true)
                }
            }
            if let e = model.pantryErrors[ing.id] {
                Text(e).font(.footnote).foregroundStyle(Color.danger).fixedSize(horizontal: false, vertical: true)
            }
            if let need, !model.planIsStale, need.toBuy > 0 || model.pantryErrors[ing.id] != nil {
                Button {
                    dismissKeyboard()
                    model.markPantryEnoughForPlan(ing.id)
                } label: {
                    Text("I have enough for this plan")
                        .font(.subheadline.weight(.semibold))
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel("I have enough \(ing.name) for this plan")
            }
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 16)
    }
}


/// Pantry amounts by weight or volume, typed in ounces or fluid ounces. The planner keeps whole grams
/// and milliliters; this field converts as the shopper types and never shows grams.
private struct OuncesPantryField: View {
    @Environment(AppModel.self) private var model
    let ingredient: Ingredient
    var focused: FocusState<String?>.Binding
    @State private var text = ""

    private func display(_ stored: String?) -> String {
        guard let stored, let base = Int(stored) else { return stored ?? "" }
        return ingredient.unit == .ml ? fluidOuncesText(ml: base) : ouncesText(grams: base)
    }

    var body: some View {
        TextField(ingredient.name, text: $text, prompt: fieldPrompt("0"))
            .keyboardType(.decimalPad)
            .multilineTextAlignment(.trailing)
            .monospacedDigit()
            .focused(focused, equals: ingredient.id)
            .padding(.horizontal, 10)
            .frame(minWidth: 84, maxWidth: 110, minHeight: 44)
            .inputField(invalid: model.pantryErrors[ingredient.id] != nil)
            .accessibilityLabel("\(ingredient.name) on hand, in \(ingredient.unit == .ml ? "fluid ounces" : "ounces")")
            .onAppear { text = display(model.pantryText[ingredient.id]) }
            .onChange(of: text) { _, typed in
                let trimmed = typed.trimmingCharacters(in: .whitespaces)
                if trimmed.isEmpty { model.setPantryText(ingredient.id, ""); return }
                if let base = baseUnits(fromOunces: trimmed, unit: ingredient.unit) {
                    model.setPantryText(ingredient.id, String(base))
                } else {
                    model.setPantryText(ingredient.id, trimmed) // shows the model's "not a number" message
                }
            }
            .onChange(of: model.pantryText[ingredient.id]) { _, stored in
                // Follow changes made elsewhere, such as "I have enough for this plan".
                guard let stored, let base = Int(stored), baseUnits(fromOunces: text, unit: ingredient.unit) != base else { return }
                text = display(stored)
            }
    }
}
