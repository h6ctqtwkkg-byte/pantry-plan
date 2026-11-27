import Foundation

func quantityUnitLabel(_ unit: IngredientUnit, ingredientID: String? = nil, count: Int) -> String {
    guard unit == .count else { return unit.label }
    switch ingredientID {
    case "black-beans", "kidney-beans", "diced-tomatoes", "tuna", "refried-beans", "cream-of-chicken": return count == 1 ? "can" : "cans"
    case "garlic": return count == 1 ? "clove" : "cloves"
    case "hamburger-buns": return count == 1 ? "bun" : "buns"
    case "chili-seasoning": return count == 1 ? "packet" : "packets"
    default: return unit.label
    }
}

/// Amounts in the words a US kitchen uses: cups and spoons for things you scoop or pour,
/// ounces and pounds for meat and packages, cans for canned goods, plain counts for the rest.
/// Quantities are still stored in grams and milliliters; only the words change. Never shows grams.
func qtyText(_ n: Int, _ unit: IngredientUnit, ingredientID: String? = nil) -> String {
    switch unit {
    case .count:
        return "\(n.formatted(.number.locale(Locale(identifier: "en_US")))) \(quantityUnitLabel(unit, ingredientID: ingredientID, count: n))"
    case .g:
        switch ingredientID.flatMap({ KitchenMeasure.byIngredient[$0] }) {
        case .cups(let perCup)?: return KitchenMeasure.cups(Double(n) / perCup)
        case .spoons(let perTbsp)?: return KitchenMeasure.spoons(tablespoons: Double(n) / perTbsp)
        case .cans(let perCan)?: return KitchenMeasure.cans(Double(n) / Double(perCan))
        case nil: return KitchenMeasure.weight(grams: n)
        }
    case .ml:
        return KitchenMeasure.volume(ml: n)
    }
}

/// How each pilot grocery is measured in a home kitchen. Densities are typical values for
/// converting grams to cups or spoons; they describe amounts, they don't change any math.
enum KitchenMeasure {
    case cups(gramsPerCup: Double)
    case spoons(gramsPerTablespoon: Double)
    case cans(gramsPerCan: Int)

    static let byIngredient: [String: KitchenMeasure] = [
        "rice": .cups(gramsPerCup: 185), "cheese": .cups(gramsPerCup: 113), "salsa": .cups(gramsPerCup: 260),
        "marinara": .cups(gramsPerCup: 250), "corn": .cups(gramsPerCup: 145), "peas-carrots": .cups(gramsPerCup: 140),
        "frozen-veg": .cups(gramsPerCup: 140), "lentils": .cups(gramsPerCup: 190), "broccoli": .cups(gramsPerCup: 90),
        "taco-seasoning": .spoons(gramsPerTablespoon: 9), "cajun-seasoning": .spoons(gramsPerTablespoon: 7),
        "black-beans": .cans(gramsPerCan: 425),
        "butter": .spoons(gramsPerTablespoon: 14), "sour-cream": .cups(gramsPerCup: 240), "mozzarella": .cups(gramsPerCup: 113),
        "parmesan": .cups(gramsPerCup: 100), "bbq-sauce": .cups(gramsPerCup: 260), "mixed-veg": .cups(gramsPerCup: 140),
        "green-beans": .cups(gramsPerCup: 125),
    ]

    /// 1, ½, 1¼, ⅓ … rounded to the nearest quarter or third.
    static func fraction(_ value: Double) -> String {
        let whole = Int(value.rounded(.down))
        let rest = value - Double(whole)
        let parts: [(Double, String)] = [(0, ""), (0.25, "¼"), (1.0 / 3, "⅓"), (0.5, "½"), (2.0 / 3, "⅔"), (0.75, "¾"), (1, "")]
        let nearest = parts.min { abs($0.0 - rest) < abs($1.0 - rest) }!
        let w = nearest.0 == 1 ? whole + 1 : whole
        if w == 0 && nearest.1.isEmpty { return "0" }
        return (w == 0 ? "" : "\(w)") + nearest.1
    }

    static func cups(_ value: Double) -> String {
        if value < 0.2 { return spoons(tablespoons: value * 16) }
        let text = fraction(value)
        return "\(text) \(value > 1.1 ? "cups" : "cup")"
    }

    static func spoons(tablespoons: Double) -> String {
        if tablespoons >= 4 { return cups(tablespoons / 16) }
        if tablespoons < 0.9 {
            let tsp = max(tablespoons * 3, 0.25)
            // Whole and half teaspoons read best; below one, quarters.
            return "\(fraction(tsp >= 1 ? (tsp * 2).rounded() / 2 : tsp)) tsp"
        }
        return "\(fraction(tablespoons)) tbsp"
    }

    static func cans(_ value: Double) -> String {
        let text = fraction(value)
        if text == "0" { return "under ¼ can" }
        return "\(text) \(value > 1.1 ? "cans" : "can")"
    }

    /// Ounces up to a pound, then pounds in quarters.
    static func weight(grams: Int) -> String {
        let ounces = Double(grams) / 28.349523125
        if ounces < 15.5 {
            if ounces < 4 {
                let text = fraction(ounces)
                return text == "0" ? "under ¼ oz" : "\(text) oz"
            }
            return "\(Int(ounces.rounded())) oz"
        }
        let pounds = ounces / 16
        let quarters = (pounds * 4).rounded() / 4
        return "\(fraction(quarters)) lb"
    }

    /// Teaspoons and tablespoons for cooking, cups for more, fluid ounces for whole bottles.
    static func volume(ml: Int) -> String {
        let value = Double(ml)
        if value >= 470 { return "\(Int((value / 29.5735).rounded())) fl oz" }
        if value >= 59 { return cups(value / 240) }
        return spoons(tablespoons: value / 14.787)
    }
}

/// Ounces for a weight typed into a field; grams stay internal.
func ouncesText(grams: Int) -> String {
    let ounces = Double(grams) / 28.349523125
    let rounded = (ounces * 10).rounded() / 10
    return rounded == rounded.rounded() ? "\(Int(rounded))" : String(format: "%.1f", rounded)
}

/// Fluid ounces for a volume typed into a field; milliliters stay internal.
func fluidOuncesText(ml: Int) -> String {
    let ounces = Double(ml) / 29.5735
    let rounded = (ounces * 10).rounded() / 10
    return rounded == rounded.rounded() ? "\(Int(rounded))" : String(format: "%.1f", rounded)
}

/// Converts typed ounces (or fluid ounces) to whole grams (or milliliters). Nil if it isn't a number.
func baseUnits(fromOunces text: String, unit: IngredientUnit) -> Int? {
    let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !trimmed.isEmpty, let value = Double(trimmed), value >= 0, value <= 100_000 else { return nil }
    return Int((value * (unit == .ml ? 29.5735 : 28.349523125)).rounded())
}

/// Cooking can use part of a can, onion or packet. Shopping combines portions before rounding.
/// Derive portions from the original recipe so serialized recipes and pantry quantities keep their units.
func fractionalCookingAmounts(for recipe: Recipe, in catalog: Catalog) -> [String: String] {
    guard let baseID = recipe.baseRecipeId,
          let original = catalog.recipes.first(where: { $0.id == baseID }),
          original.servings > 0, recipe.servings > 0 else { return [:] }
    var amounts: [String: String] = [:]
    for item in recipe.ingredients {
        guard let unit = shareableCountLabels[item.ingredientId],
              catalog.ingredients.contains(where: { $0.id == item.ingredientId && $0.unit == .count }),
              let source = original.ingredients.first(where: { $0.ingredientId == item.ingredientId }) else { continue }
        let numerator = source.qty * recipe.servings
        let denominator = original.servings
        let remainder = numerator % denominator
        guard remainder > 0, item.qty == (numerator + denominator - 1) / denominator else { continue }
        var divisor = remainder
        var other = denominator
        while other != 0 {
            let next = divisor % other
            divisor = other
            other = next
        }
        let whole = numerator / denominator
        let fraction = "\(remainder / divisor)/\(denominator / divisor)"
        let number = whole == 0 ? fraction : "\(whole) \(fraction)"
        amounts[item.ingredientId] = "\(number) \(unit)\(numerator > denominator ? "s" : "")"
    }
    return amounts
}

enum GroceryDepartment: String, CaseIterable, Identifiable {
    case produce = "Produce"
    case meat = "Meat"
    case dairy = "Dairy & eggs"
    case pantry = "Pantry staples"
    case frozen = "Frozen"
    case other = "Other groceries"
    var id: Self { self }

    static func department(for id: String) -> Self {
        switch id {
        case "onion", "carrots": return .produce
        case "chicken-breast", "ground-turkey": return .meat
        case "eggs", "cheese": return .dairy
        case "rice", "pasta", "tortillas", "black-beans", "kidney-beans", "lentils",
             "diced-tomatoes", "marinara", "salsa", "soy-sauce", "chili-seasoning": return .pantry
        case "frozen-veg": return .frozen
        default: return .other
        }
    }
}

struct ShoppingDepartmentGroup: Identifiable {
    let department: GroceryDepartment
    let lines: [BasketLine]
    var id: GroceryDepartment { department }
}

func shoppingDepartments(_ lines: [BasketLine]) -> [ShoppingDepartmentGroup] {
    let grouped = Dictionary(grouping: lines) { GroceryDepartment.department(for: $0.ingredientId) }
    return GroceryDepartment.allCases.compactMap { department in
        grouped[department].map { ShoppingDepartmentGroup(department: department, lines: $0) }
    }
}

struct DinnerIngredientUse: Identifiable, Equatable {
    let dinner: Int
    let name: String
    let quantity: Int
    var cookingAmount: String? = nil
    var id: Int { dinner }
}

/// Use the same expanded recipes as the basket, including repeated dinners and rounded quantities.
func dinnerIngredientUses(_ expanded: [Recipe], catalog: Catalog? = nil) -> [String: [DinnerIngredientUse]] {
    var uses: [String: [DinnerIngredientUse]] = [:]
    for (index, recipe) in expanded.enumerated() {
        let portions = catalog.map { fractionalCookingAmounts(for: recipe, in: $0) } ?? [:]
        for item in recipe.ingredients {
            uses[item.ingredientId, default: []].append(
                DinnerIngredientUse(dinner: recipe.dinner ?? index + 1, name: recipe.name, quantity: item.qty,
                                    cookingAmount: portions[item.ingredientId]))
        }
    }
    return uses
}

struct ShoppingPackEstimate {
    let prices: [String: ShoppingPackPrice]
    let knownSubtotalCents: Int
    let missingPriceIngredients: [String]
    var missingPriceCount: Int { missingPriceIngredients.count }
    var subtotalCents: Int? { missingPriceCount == 0 ? knownSubtotalCents : nil }

    init(lines: [BasketLine], prices: [String: ShoppingPackPrice]) {
        var matched: [String: ShoppingPackPrice] = [:]
        var missing: [String] = []
        for line in lines where line.toBuy > 0 {
            // An entry made for another amount still counts when it can be carried; it is restated for this amount.
            if let price = carriedPackPrice(prices[line.ingredientId], toBuy: line.toBuy) {
                matched[line.ingredientId] = price
            } else {
                missing.append(line.name)
            }
        }
        self.prices = matched
        knownSubtotalCents = matched.values.reduce(0) { $0 + $1.totalCents }
        missingPriceIngredients = missing
    }
}

func shoppingCheckKey(_ line: BasketLine, _ product: Product, packPrice: ShoppingPackPrice?) -> String {
    guard let packPrice, packPrice.amountNeeded == line.toBuy else { return checkKey(line, product) }
    return "list|\(line.ingredientId)|\(packPrice.packs)-packs-for-\(line.toBuy)"
}

func packCountText(_ packs: Int) -> String {
    "\(packs) \(packs == 1 ? "pack" : "packs")"
}

/// What a pack of a known size means for the amount still needed, in whole base units.
struct PackCoverage: Equatable {
    /// Whole packs that cover the amount.
    let packs: Int
    /// What those packs leave over.
    let leftover: Int
    /// How far a single pack falls short; 0 when one pack is enough.
    let onePackShortBy: Int
}

/// Both values must be at least 1.
func packCoverage(amountNeeded: Int, packQty: Int) -> PackCoverage {
    let packs = (amountNeeded + packQty - 1) / packQty
    return PackCoverage(packs: packs, leftover: packs * packQty - amountNeeded,
                        onePackShortBy: max(0, amountNeeded - packQty))
}

/// "One pack is 46 g short. 2 packs cover it, with 408 g left."
func packCoverageText(_ coverage: PackCoverage, unit: IngredientUnit, ingredientID: String? = nil) -> String {
    let left = coverage.leftover > 0 ? ", with \(qtyText(coverage.leftover, unit, ingredientID: ingredientID)) left" : ""
    if coverage.packs == 1 { return "1 pack covers it\(left)." }
    return "One pack is \(qtyText(coverage.onePackShortBy, unit, ingredientID: ingredientID)) short. "
        + "\(coverage.packs) packs cover it\(left)."
}

// MARK: - Carrying list prices and check marks across a changed list

/// A list price entered for one amount, applied to the amount needed now. The stored entry is not
/// rewritten, so undoing a swap brings back exactly what the shopper entered.
/// - Same amount: as entered.
/// - Pack size known: the pack count is worked out again.
/// - No pack size: kept with the same count when less is needed, and not applied when more is
///   needed, because the app cannot tell how many packs that takes.
func carriedPackPrice(_ stored: ShoppingPackPrice?, toBuy: Int) -> ShoppingPackPrice? {
    guard let stored, toBuy > 0 else { return nil }
    if stored.amountNeeded == toBuy { return stored }
    if let size = stored.packQty, size > 0 {
        return ShoppingPackPrice(amountNeeded: toBuy, packs: packCoverage(amountNeeded: toBuy, packQty: size).packs,
                                 pricePerPackCents: stored.pricePerPackCents, packQty: size)
    }
    guard toBuy < stored.amountNeeded else { return nil }
    return ShoppingPackPrice(amountNeeded: toBuy, packs: stored.packs, pricePerPackCents: stored.pricePerPackCents)
}

/// A check mark means "this many packs of this grocery are in my cart". This is how many are in
/// the cart against how many the list asks for now.
struct ShoppingPickup: Equatable {
    /// Packs in the cart of the product the list describes now.
    let inCart: Int
    let needed: Int
    /// Packs marked while the list described a different product for this grocery: another price
    /// source or package size, or a list price that no longer applies. They are in the cart, but
    /// the app cannot tell whether they are enough.
    var unconfirmed: Int = 0

    var isPickedUp: Bool { inCart >= needed }
    var isPartial: Bool { !isPickedUp && (inCart > 0 || unconfirmed > 0) }

    /// What the row says beyond its check mark; nil when nothing or exactly enough is in the cart.
    var note: String? {
        if isPickedUp { return inCart > needed ? "\(inCart) in your cart, \(needed) needed now" : nil }
        if inCart > 0 { return "\(inCart) of \(needed) in your cart" }
        if unconfirmed > 0 { return "\(unconfirmed) in your cart. Check you have enough." }
        return nil
    }
}

/// Every check mark for one grocery, whatever product it was made under, with the pack count it recorded.
func cartMarks(_ ingredientId: String, in checks: [String: Bool]) -> [String: Int] {
    var marks: [String: Int] = [:]
    for (key, on) in checks where on {
        let parts = key.split(separator: "|", omittingEmptySubsequences: false)
        guard parts.count == 3, String(parts[1]) == ingredientId else { continue }
        let detail = parts[2]
        switch parts[0] {
        case "list":
            if let end = detail.range(of: "-packs-for-")?.lowerBound, let count = Int(detail[..<end]), count > 0 {
                marks[key] = count
            }
        case "demo", "recorded":
            if detail.hasPrefix("unknown-need") {
                marks[key] = 1
            } else if let x = detail.lastIndex(of: "x"), let count = Int(detail[detail.index(after: x)...]), count > 0 {
                marks[key] = count
            }
        default:
            break
        }
    }
    return marks
}

/// The marks that describe the same product as this line: the same price source and package size,
/// or the shopper's own list price. A changed package size or price source is a different product.
func checkFamily(_ line: BasketLine, _ product: Product, packPrice: ShoppingPackPrice?,
                 in checks: [String: Bool]) -> [String: Int] {
    let prefix: String
    if packPrice != nil {
        prefix = "list|\(line.ingredientId)|"
    } else if product.packageKnown {
        prefix = "\(product.source.rawValue)|\(line.ingredientId)|\(product.packageQty)x"
    } else {
        // No pack count to compare, so only a mark made for exactly this amount is this product.
        let key = checkKey(line, product)
        return checks[key] == true ? [key: 1] : [:]
    }
    return cartMarks(line.ingredientId, in: checks).filter { $0.key.hasPrefix(prefix) }
}

func shoppingPickup(_ line: BasketLine, _ product: Product, packPrice: ShoppingPackPrice?,
                    checks: [String: Bool]) -> ShoppingPickup {
    let needed = max(1, packPrice?.packs ?? (product.packageKnown ? line.packages : 1))
    let family = checkFamily(line, product, packPrice: packPrice, in: checks)
    let others = cartMarks(line.ingredientId, in: checks).filter { family[$0.key] == nil }
    return ShoppingPickup(inCart: family.values.max() ?? 0, needed: needed, unconfirmed: others.values.max() ?? 0)
}

/// A grocery checked off earlier in the trip that the list no longer asks for.
struct CartLeftover: Equatable, Identifiable {
    /// The ingredient id.
    let id: String
    let name: String
    let keys: [String]
}

func cartLeftovers(checks: [String: Bool], purchaseLines: [BasketLine], ingredients: [Ingredient]) -> [CartLeftover] {
    let onList = Set(purchaseLines.map(\.ingredientId))
    var names: [String: String] = [:]
    for ingredient in ingredients { names[ingredient.id] = ingredient.name }
    var keysByID: [String: [String]] = [:]
    for (key, on) in checks where on {
        let parts = key.split(separator: "|", omittingEmptySubsequences: false)
        guard parts.count == 3, ["demo", "recorded", "list"].contains(String(parts[0])) else { continue }
        let id = String(parts[1])
        if !onList.contains(id), names[id] != nil { keysByID[id, default: []].append(key) }
    }
    return keysByID.map { CartLeftover(id: $0.key, name: names[$0.key] ?? $0.key, keys: $0.value.sorted()) }
        .sorted { $0.name.localizedCompare($1.name) == .orderedAscending }
}

/// One grocery on the list, as far as the change notice needs to know.
struct ShoppingRowState: Equatable {
    let ingredientId: String
    let name: String
    let toBuy: Int
    let pickup: ShoppingPickup
    let listPrice: ShoppingPackPrice?
}

/// Short sentences naming what a swap, undo or pantry edit did to a list that is already being
/// shopped or priced. Empty when nothing the shopper acted on has changed. `leftInCart` holds the
/// ingredient ids that are marked as in the cart now but are no longer on the list.
func shoppingListChanges(before: [ShoppingRowState], after: [ShoppingRowState], leftInCart: Set<String>) -> [String] {
    var was: [String: ShoppingRowState] = [:]
    for row in before { was[row.ingredientId] = row }
    let stillListed = Set(after.map(\.ingredientId))
    let inCart: (ShoppingRowState) -> Bool = { $0.pickup.inCart > 0 || $0.pickup.unconfirmed > 0 }
    let tripStarted = !leftInCart.isEmpty || before.contains(where: inCart) || after.contains(where: inCart)
    var changes: [String] = []
    for row in after {
        guard let old = was[row.ingredientId] else {
            if tripStarted { changes.append("New: \(row.name).") }
            continue
        }
        // What is in the cart is judged as it stands now, so a pickup made between two changes counts.
        if row.pickup.inCart > 0, row.pickup.needed != old.pickup.needed, row.pickup.inCart != row.pickup.needed {
            changes.append("\(row.name): now \(packCountText(row.pickup.needed)). You have \(row.pickup.inCart) in your cart.")
        }
        if let price = old.listPrice {
            if row.listPrice == nil {
                let cart = row.pickup.unconfirmed > 0 ? " You have \(row.pickup.unconfirmed) in your cart." : ""
                changes.append("\(row.name): you need more now, so enter the pack count again.\(cart)")
            } else if price.packQty == nil, price.packs > 1, row.toBuy < old.toBuy {
                changes.append("\(row.name): you need less now. Check the pack count.")
            }
        }
    }
    for row in before where !stillListed.contains(row.ingredientId) && leftInCart.contains(row.ingredientId) {
        changes.append("\(row.name): no longer needed. It's still in your cart.")
    }
    return changes
}

struct ExtraGroceryTotals {
    let knownSubtotalCents: Int
    let missingPriceCount: Int
    var subtotalCents: Int? { missingPriceCount == 0 ? knownSubtotalCents : nil }

    init(_ extras: [ExtraGrocery]) {
        let totals = extras.compactMap(\.totalCents)
        knownSubtotalCents = totals.reduce(0, +)
        missingPriceCount = extras.count - totals.count
    }
}

func shoppingListText(_ basket: Basket, mode: PriceSource, productOf: (String) -> Product,
                      packEstimate: ShoppingPackEstimate? = nil, extras: [ExtraGrocery] = [],
                      checked: (String) -> Bool) -> String {
    var output = ["Easy Dinners shopping list", "\(basket.meals.count) dinners"]
    let subtotal: Int?
    if let packEstimate {
        output.append("Your list prices.")
        subtotal = packEstimate.subtotalCents
    } else {
        output.append(mode == .demo ? "Demo prices are fictional." : "Prices are previously recorded, not live.")
        subtotal = basket.totals.subtotalCents
    }
    if let subtotal {
        let label = extras.isEmpty ? "Estimated items subtotal" : "Estimated dinner subtotal"
        output.append("\(label): \(formatCents(subtotal)), before tax and fees.")
    } else {
        let known = packEstimate?.knownSubtotalCents ?? basket.totals.knownSubtotalCents
        let missing = packEstimate?.missingPriceCount ?? basket.totals.missingPriceCount
        let label = extras.isEmpty ? "Total incomplete" : "Dinner total incomplete"
        output.append("\(label): \(formatCents(known)) known; \(missing) without prices. Before tax and fees.")
    }
    for group in shoppingDepartments(basket.purchaseLines) {
        output += ["", group.department.rawValue]
        for line in group.lines {
            let product = productOf(line.ingredientId)
            let packPrice = packEstimate?.prices[line.ingredientId]
            let mark = checked(shoppingCheckKey(line, product, packPrice: packPrice)) ? "[x]" : "[ ]"
            let amount: String
            let price: String
            if let packPrice {
                amount = "\(packCountText(packPrice.packs)) at \(formatCents(packPrice.pricePerPackCents)) each"
                price = formatCents(packPrice.totalCents)
            } else if packEstimate != nil {
                amount = "\(qtyText(line.toBuy, line.unit, ingredientID: line.ingredientId)) needed"
                price = "Price unknown"
            } else {
                amount = product.packageKnown
                    ? "\(line.packages) × \(product.label)"
                    : "\(line.toBuy) \(line.unit.label) needed; package size unknown"
                price = line.lineTotalCents.map(formatCents) ?? "Price unknown"
            }
            output.append("\(mark) \(line.name) — \(amount) — \(price)")
        }
    }
    if !extras.isEmpty {
        output += [""] + extraShoppingListLines(extras, checked: checked)
    }
    return output.joined(separator: "\n")
}

func extraShoppingListText(_ extras: [ExtraGrocery], checked: (String) -> Bool) -> String {
    (["Easy Dinners shopping list", ""] + extraShoppingListLines(extras, checked: checked)).joined(separator: "\n")
}

private func extraShoppingListLines(_ extras: [ExtraGrocery], checked: (String) -> Bool) -> [String] {
    let totals = ExtraGroceryTotals(extras)
    var output = ["Extra groceries"]
    if let subtotal = totals.subtotalCents {
        output.append("Extras subtotal \(formatCents(subtotal)), before tax and fees.")
    } else {
        output.append("Extras total incomplete. \(formatCents(totals.knownSubtotalCents)) known, \(totals.missingPriceCount) without prices. Before tax and fees.")
    }
    for item in extras {
        let mark = checked(item.checkKey) ? "[x]" : "[ ]"
        let packs = packCountText(item.packs)
        if let rate = item.pricePerPackCents, let total = item.totalCents {
            output.append("\(mark) \(item.name) — \(packs) at \(formatCents(rate)) each — \(formatCents(total))")
        } else {
            output.append("\(mark) \(item.name) — \(packs) — Price unknown")
        }
    }
    return output
}

/// Pantry choices are local to a review and apply only to the amount the shopper saw.
struct PantryReview {
    enum Decision: Equatable { case stillHave, usedUp }

    private struct Choice {
        let amount: Int
        let decision: Decision
    }

    private var choices: [String: Choice] = [:]

    func decision(for id: String, amount: Int) -> Decision? {
        guard let choice = choices[id], choice.amount == amount else { return nil }
        return choice.decision
    }

    mutating func choose(_ decision: Decision, for id: String, amount: Int) {
        choices[id] = Choice(amount: amount, decision: decision)
    }

    func adjustedPantry(_ pantry: [String: Int]) -> [String: Int] {
        pantry.filter { decision(for: $0.key, amount: $0.value) != .usedUp }
    }

    func isComplete(for basket: Basket, pantry: [String: Int]) -> Bool {
        basket.pantryUsage.allSatisfy { item in
            decision(for: item.ingredientId, amount: pantry[item.ingredientId, default: 0]) == .stillHave
        }
    }
}

struct SavedPlanPreview: Equatable {
    let weekID: String
    let slots: [String]
    let people: Int
    let mode: PriceSource
    let basket: Basket
}
