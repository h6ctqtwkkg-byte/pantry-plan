// Basket calculation engine. Swift port of the accepted web engine (src/engine.js).
// Money is integer cents; basket quantities are integer base units (g, ml, count).
// Invalid input throws ValidationError; nothing is silently truncated or clamped.
import Foundation

enum IngredientUnit: String, Codable, CaseIterable, Sendable {
    case g, ml, count
    var label: String { self == .count ? "ct" : rawValue }
}

enum PriceSource: String, Codable, CaseIterable, Sendable {
    case demo, recorded
}

struct ValidationError: Error, Equatable, LocalizedError {
    let message: String
    let field: String
    init(_ message: String, field: String = "") { self.message = message; self.field = field }
    var errorDescription: String? { message }
}

enum Limits {
    static let maxQty = 10_000_000
    static let maxCents = 99_999_999
}

// MARK: - Catalog model

struct Product: Equatable, Hashable, Sendable {
    var name: String
    var label: String
    var packageQty: Int
    var priceCents: Int?
    var packageKnown: Bool = true
    var source: PriceSource = .demo
    var observedOn: String? = nil
    var store: String = ""
}

extension Product: Codable {
    enum CodingKeys: String, CodingKey { case name, label, packageQty, priceCents, packageKnown, source, observedOn, store }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        name = try c.decode(String.self, forKey: .name)
        label = try c.decode(String.self, forKey: .label)
        packageQty = try c.decode(Int.self, forKey: .packageQty)
        priceCents = try c.decodeIfPresent(Int.self, forKey: .priceCents)
        packageKnown = try c.decode(Bool.self, forKey: .packageKnown)
        source = try c.decode(PriceSource.self, forKey: .source)
        observedOn = try c.decodeIfPresent(String.self, forKey: .observedOn)
        store = try c.decode(String.self, forKey: .store)
    }
    // Writes explicit nulls so backups stay compatible with the web app's validator.
    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(name, forKey: .name)
        try c.encode(label, forKey: .label)
        try c.encode(packageQty, forKey: .packageQty)
        try c.encode(priceCents, forKey: .priceCents)
        try c.encode(packageKnown, forKey: .packageKnown)
        try c.encode(source, forKey: .source)
        try c.encode(observedOn, forKey: .observedOn)
        try c.encode(store, forKey: .store)
    }
}

struct Ingredient: Codable, Equatable, Identifiable, Sendable {
    var id: String
    var name: String
    var unit: IngredientUnit
    var product: Product
}

struct RecipeItem: Codable, Equatable, Sendable {
    var ingredientId: String
    var qty: Int
    // For a scaled portion of 1 1/3 cans, qty is 2 and partialUnit is 1/3.
    var partialUnit: PartialUnit? = nil
}

struct PartialUnit: Codable, Equatable, Sendable {
    let numerator: Int
    let denominator: Int

    func adding(_ other: PartialUnit) -> PartialUnit {
        PartialUnit(numerator: numerator * other.denominator + other.numerator * denominator,
                    denominator: denominator * other.denominator)
    }

    var roundedUp: Int { (numerator + denominator - 1) / denominator }
}

let shareableCountLabels = ["black-beans": "can", "kidney-beans": "can", "diced-tomatoes": "can",
                            "onion": "onion", "chili-seasoning": "packet",
                            "tuna": "can", "refried-beans": "can", "cream-of-chicken": "can"]

struct Recipe: Codable, Equatable, Identifiable, Sendable {
    var id: String
    var name: String
    var servings: Int
    var ingredients: [RecipeItem]
    /// Set only on expanded dinner-slot recipes.
    var baseRecipeId: String? = nil
    var dinner: Int? = nil
}

struct Catalog: Codable, Equatable, Sendable {
    var ingredients: [Ingredient]
    var recipes: [Recipe]
}

struct CatalogIndex {
    let ingredients: [String: Ingredient]
    let recipes: [String: Recipe]
}

// MARK: - Validation helpers

@discardableResult
func assertWholeNumber(_ v: Int, _ field: String, min: Int = 0, max: Int = Limits.maxQty) throws -> Int {
    if v < min { throw ValidationError("\(field) must be at least \(min).", field: field) }
    if v > max { throw ValidationError("\(field) must be at most \(max).", field: field) }
    return v
}

/// Left-pads a non-negative integer with zeros.
func zeroPad(_ n: Int, _ width: Int) -> String {
    let d = String(n)
    return String(repeating: "0", count: max(0, width - d.count)) + d
}

func isAllDigits(_ s: Substring) -> Bool { !s.isEmpty && s.allSatisfy { $0 >= "0" && $0 <= "9" } }

/// "85", "85.5", "85.50", "$85.50" -> cents. Rejects negatives, >2 decimals, exponents, commas.
func parseMoneyToCents(_ input: String, field: String = "Amount") throws -> Int {
    var s = Substring(input.trimmingCharacters(in: .whitespacesAndNewlines))
    if s.hasPrefix("$") { s = s.dropFirst() }
    if s.isEmpty { throw ValidationError("\(field) is required.", field: field) }
    let parts = s.split(separator: ".", omittingEmptySubsequences: false)
    let whole = parts[0]
    if parts.count == 2, isAllDigits(whole), isAllDigits(parts[1]), parts[1].count >= 3 {
        throw ValidationError("\(field): use at most two decimal places (cents).", field: field)
    }
    let valid = parts.count <= 2 && isAllDigits(whole) && whole.count <= 6 &&
        (parts.count == 1 || (isAllDigits(parts[1]) && parts[1].count <= 2))
    guard valid else {
        throw ValidationError("\(field): enter a positive amount like 85 or 85.50 (no commas, signs or letters).", field: field)
    }
    let frac = parts.count == 2 ? String(parts[1]).padding(toLength: 2, withPad: "0", startingAt: 0) : "00"
    return Int(whole)! * 100 + Int(frac)!
}

/// Whole-number quantity; decimals are rejected, not truncated.
func parseWholeQuantity(_ input: String, field: String = "Quantity", min: Int = 0, max: Int = Limits.maxQty) throws -> Int {
    let s = Substring(input.trimmingCharacters(in: .whitespacesAndNewlines))
    if s.isEmpty { throw ValidationError("\(field) is required.", field: field) }
    if s.hasPrefix("-") { throw ValidationError("\(field) cannot be negative.", field: field) }
    let parts = s.split(separator: ".", omittingEmptySubsequences: false)
    if parts.count == 2 && (isAllDigits(parts[0]) || parts[0].isEmpty) && (parts[1].isEmpty || isAllDigits(parts[1])) && !(parts[0].isEmpty && parts[1].isEmpty) {
        throw ValidationError("\(field): whole numbers only — decimals are not rounded for you.", field: field)
    }
    guard isAllDigits(s), s.count <= 8, let n = Int(s) else {
        throw ValidationError("\(field): enter digits only.", field: field)
    }
    return try assertWholeNumber(n, field, min: min, max: max)
}

func formatCents(_ cents: Int) -> String {
    let sign = cents < 0 ? "-" : ""
    let a = abs(cents)
    let cents = a % 100
    return "\(sign)$\(a / 100).\(cents < 10 ? "0" : "")\(cents)"
}

// MARK: - Catalog validation

func indexCatalog(_ catalog: Catalog) throws -> CatalogIndex {
    var ingredients: [String: Ingredient] = [:]
    for ing in catalog.ingredients {
        let f = "ingredient \(ing.id)"
        if ing.id.isEmpty { throw ValidationError("\(f): missing id.", field: f) }
        if ingredients[ing.id] != nil { throw ValidationError("\(f): duplicate id.", field: f) }
        try assertWholeNumber(ing.product.packageQty, "\(f) package size", min: 1)
        if let p = ing.product.priceCents { try assertWholeNumber(p, "\(f) price", min: 0, max: Limits.maxCents) }
        ingredients[ing.id] = ing
    }
    var recipes: [String: Recipe] = [:]
    for r in catalog.recipes {
        let f = "recipe \(r.id)"
        if r.id.isEmpty { throw ValidationError("\(f): missing id.", field: f) }
        if recipes[r.id] != nil { throw ValidationError("\(f): duplicate id.", field: f) }
        try assertWholeNumber(r.servings, "\(f) servings", min: 1, max: 100)
        if r.ingredients.isEmpty { throw ValidationError("\(f): needs at least one ingredient.", field: f) }
        var seen = Set<String>()
        for ri in r.ingredients {
            guard let ingredient = ingredients[ri.ingredientId] else {
                throw ValidationError("\(f): unknown ingredient \(ri.ingredientId).", field: f)
            }
            if !seen.insert(ri.ingredientId).inserted { throw ValidationError("\(f): ingredient \(ri.ingredientId) listed twice.", field: f) }
            try assertWholeNumber(ri.qty, "\(f) \(ri.ingredientId) quantity", min: 1)
            if let part = ri.partialUnit {
                guard r.dinner != nil, ingredient.unit == .count, shareableCountLabels[ingredient.id] != nil,
                      part.denominator <= 100, part.numerator > 0, part.numerator < part.denominator else {
                    throw ValidationError("\(f): invalid partial unit for \(ri.ingredientId).", field: f)
                }
            }
        }
        recipes[r.id] = r
    }
    return CatalogIndex(ingredients: ingredients, recipes: recipes)
}

// MARK: - Basket

struct BasketInput {
    var adults: Int
    var mealsPerPerson: Int
    var budgetCents: Int
    var pantry: [String: Int]
    var recipeIds: [String]
}

enum PriceStatus: String, Equatable { case known, missing, notBuying }

struct BasketLine: Equatable, Identifiable {
    var id: String { ingredientId }
    let ingredientId: String
    let name: String
    let unit: IngredientUnit
    let productName: String
    let packageLabel: String
    let needed: Int
    let pantryAvailable: Int
    let pantryUsed: Int
    let pantryRemaining: Int
    let toBuy: Int
    let packageQty: Int
    let packages: Int
    let purchasedQty: Int
    let purchasedLeftover: Int
    let unitPriceCents: Int?
    let priceStatus: PriceStatus
    let lineTotalCents: Int?
    let purchasedCostUsedCents: Int?
    let purchasedValueLeftCents: Int?
}

struct Totals: Equatable {
    let knownSubtotalCents: Int
    let missingPriceCount: Int
    let missingPriceIngredients: [String]
    let subtotalCents: Int?
    let purchasedCostUsedCents: Int
    let purchasedValueLeftCents: Int
}

enum BudgetStatus: String, Equatable { case within, over, overAtLeast, unknown }

struct BudgetVerdict: Equatable {
    let status: BudgetStatus
    let budgetCents: Int
    let remainingCents: Int?
    let overByCents: Int?
}

func budgetVerdict(knownSubtotal: Int, missingPriceCount: Int, budgetCents: Int) -> BudgetVerdict {
    if knownSubtotal > budgetCents {
        return BudgetVerdict(status: missingPriceCount == 0 ? .over : .overAtLeast,
                             budgetCents: budgetCents, remainingCents: 0, overByCents: knownSubtotal - budgetCents)
    }
    if missingPriceCount > 0 {
        return BudgetVerdict(status: .unknown, budgetCents: budgetCents, remainingCents: nil, overByCents: nil)
    }
    return BudgetVerdict(status: .within, budgetCents: budgetCents, remainingCents: budgetCents - knownSubtotal, overByCents: 0)
}

struct Coverage: Equatable {
    let goalServings: Int
    let plannedServings: Int
    let shortfallServings: Int
    let meetsSelectedGoal: Bool
}

struct BasketMeal: Equatable { let id: String; let name: String; let servings: Int }
struct PantryUse: Equatable { let ingredientId: String; let name: String; let unit: IngredientUnit; let used: Int; let remaining: Int }
struct Leftover: Equatable { let ingredientId: String; let name: String; let unit: IngredientUnit; let qty: Int }

struct Basket: Equatable {
    let meals: [BasketMeal]
    let lines: [BasketLine]
    let purchaseLines: [BasketLine]
    let pantryUsage: [PantryUse]
    let leftovers: [Leftover]
    let totals: Totals
    let budget: BudgetVerdict
    let coverage: Coverage
}

/// Round-half-up of a*b/c for non-negative integers, exact (128-bit intermediate).
func mulDivRoundHalfUp(_ a: Int, _ b: Int, _ c: Int) -> Int {
    let (hi, lo) = (2 * a).multipliedFullWidth(by: b)
    let (sumLo, carry) = lo.addingReportingOverflow(UInt(c))
    return (2 * c).dividingFullWidth((high: hi + (carry ? 1 : 0), low: sumLo)).quotient
}

func computeBasket(_ catalog: Catalog, _ input: BasketInput) throws -> Basket {
    let index = try indexCatalog(catalog)
    let adults = try assertWholeNumber(input.adults, "Adults", min: 1, max: 20)
    let mealsPerPerson = try assertWholeNumber(input.mealsPerPerson, "Meals per person", min: 1, max: 42)
    let budgetCents = try assertWholeNumber(input.budgetCents, "Budget", min: 0, max: Limits.maxCents)

    for (id, qty) in input.pantry {
        guard let ing = index.ingredients[id] else { throw ValidationError("Pantry: unknown ingredient \(id).", field: "pantry") }
        try assertWholeNumber(qty, "Pantry \(ing.name)")
    }
    var seenRecipes = Set<String>()
    for id in input.recipeIds {
        if index.recipes[id] == nil { throw ValidationError("Unknown recipe \(id).", field: "recipeIds") }
        if !seenRecipes.insert(id).inserted { throw ValidationError("Recipe \(id) selected twice.", field: "recipeIds") }
    }

    // 1. Aggregate needs across all selected recipes (insertion order kept for determinism).
    var needs: [String: Int] = [:]
    var order: [String] = []
    var partials: [String: PartialUnit] = [:]
    for id in input.recipeIds {
        for item in index.recipes[id]!.ingredients {
            if needs[item.ingredientId] == nil { order.append(item.ingredientId) }
            needs[item.ingredientId, default: 0] += item.qty
            if let part = item.partialUnit {
                // At most seven dinner portions with denominators up to 100 fit in exact integer arithmetic.
                guard input.recipeIds.count <= DinnerLimits.maxDinners else {
                    throw ValidationError("Partial units require a dinner plan of up to seven dinners.", field: "recipeIds")
                }
                needs[item.ingredientId]! -= 1
                partials[item.ingredientId] =
                    (partials[item.ingredientId] ?? PartialUnit(numerator: 0, denominator: 1)).adding(part)
            }
        }
    }
    for (id, part) in partials { needs[id]! += part.roundedUp }

    // 2. Subtract pantry once per ingredient, 3. round up to whole packages.
    var lines: [BasketLine] = []
    for ingredientId in order {
        let needed = needs[ingredientId]!
        let ing = index.ingredients[ingredientId]!
        let packageQty = ing.product.packageQty
        let priceCents = ing.product.priceCents
        let pantryAvailable = input.pantry[ingredientId] ?? 0
        let pantryUsed = min(pantryAvailable, needed)
        let toBuy = needed - pantryUsed
        let packages = toBuy == 0 ? 0 : (toBuy + packageQty - 1) / packageQty
        let purchasedQty = packages * packageQty

        var status: PriceStatus
        var lineTotal: Int?
        var used: Int?
        var left: Int?
        if packages == 0 {
            status = .notBuying; lineTotal = 0; used = 0; left = 0
        } else if let price = priceCents {
            status = .known
            let total = packages * price
            let u = mulDivRoundHalfUp(total, toBuy, purchasedQty) // only new purchases are valued
            lineTotal = total; used = u; left = total - u
        } else {
            status = .missing
        }
        lines.append(BasketLine(
            ingredientId: ingredientId, name: ing.name, unit: ing.unit, productName: ing.product.name,
            packageLabel: ing.product.label, needed: needed, pantryAvailable: pantryAvailable, pantryUsed: pantryUsed,
            pantryRemaining: pantryAvailable - pantryUsed, toBuy: toBuy, packageQty: packageQty, packages: packages,
            purchasedQty: purchasedQty, purchasedLeftover: purchasedQty - toBuy, unitPriceCents: priceCents,
            priceStatus: status, lineTotalCents: lineTotal, purchasedCostUsedCents: used, purchasedValueLeftCents: left))
    }
    lines.sort { a, b in
        let c = a.name.localizedCompare(b.name)
        return c == .orderedSame ? a.ingredientId < b.ingredientId : c == .orderedAscending
    }

    let purchase = lines.filter { $0.packages > 0 }
    let known = purchase.filter { $0.priceStatus == .known }
    let missing = purchase.filter { $0.priceStatus == .missing }
    let knownSubtotal = known.reduce(0) { $0 + ($1.lineTotalCents ?? 0) }
    let totals = Totals(
        knownSubtotalCents: knownSubtotal,
        missingPriceCount: missing.count,
        missingPriceIngredients: missing.map(\.name),
        subtotalCents: missing.isEmpty ? knownSubtotal : nil,
        purchasedCostUsedCents: known.reduce(0) { $0 + ($1.purchasedCostUsedCents ?? 0) },
        purchasedValueLeftCents: known.reduce(0) { $0 + ($1.purchasedValueLeftCents ?? 0) })

    let budget = budgetVerdict(knownSubtotal: knownSubtotal, missingPriceCount: missing.count, budgetCents: budgetCents)

    let goal = adults * mealsPerPerson
    let planned = input.recipeIds.reduce(0) { $0 + index.recipes[$1]!.servings }
    return Basket(
        meals: input.recipeIds.map { BasketMeal(id: $0, name: index.recipes[$0]!.name, servings: index.recipes[$0]!.servings) },
        lines: lines,
        purchaseLines: purchase,
        pantryUsage: lines.filter { $0.pantryUsed > 0 }.map {
            PantryUse(ingredientId: $0.ingredientId, name: $0.name, unit: $0.unit, used: $0.pantryUsed, remaining: $0.pantryRemaining)
        },
        leftovers: purchase.filter { $0.purchasedLeftover > 0 }.map {
            Leftover(ingredientId: $0.ingredientId, name: $0.name, unit: $0.unit, qty: $0.purchasedLeftover)
        },
        totals: totals,
        budget: budget,
        coverage: Coverage(goalServings: goal, plannedServings: planned,
                           shortfallServings: max(0, goal - planned), meetsSelectedGoal: planned >= goal))
}
