// Dinner-slot adapter (port of src/meals.js): dinner slots (recipe ids, repeats allowed),
// scaled to the household, become unique recipe records for the basket engine.
import Foundation

enum DinnerLimits {
    static let minDinners = 1, maxDinners = 7
    static let minPeople = 1, maxPeople = 8
}

private func assertRange(_ v: Int, _ field: String, _ lo: Int, _ hi: Int) throws {
    if v < lo || v > hi { throw ValidationError("\(field) must be a whole number from \(lo) to \(hi).", field: field) }
}

/// Conservative scaling: ceil(qty * people / servings) in exact integer math.
func scaleQty(_ qty: Int, people: Int, servings: Int) throws -> Int {
    try assertRange(qty, "Quantity", 1, Limits.maxQty)
    try assertRange(people, "People", 1, 1000)
    try assertRange(servings, "Servings", 1, 1000)
    return (qty * people + servings - 1) / servings
}

func slotRecipeId(_ index: Int, _ recipeId: String) -> String { "dinner-\(index + 1):\(recipeId)" }

/// Internal: assumes the catalog was already validated.
func expandSlotsUnchecked(_ catalog: Catalog, _ recipes: [String: Recipe], _ slots: [String], people: Int) -> (catalog: Catalog, recipeIds: [String]) {
    let shareable = Set(catalog.ingredients.filter { $0.unit == .count && shareableCountLabels[$0.id] != nil }.map(\.id))
    let expanded: [Recipe] = slots.enumerated().map { i, rid in
        let r = recipes[rid]!
        return Recipe(
            id: slotRecipeId(i, rid), name: r.name, servings: people,
            ingredients: r.ingredients.map { item in
                let scaled = item.qty * people
                let remainder = scaled % r.servings
                var result = RecipeItem(ingredientId: item.ingredientId, qty: (scaled + r.servings - 1) / r.servings)
                if remainder > 0, shareable.contains(item.ingredientId) {
                    result.partialUnit = PartialUnit(numerator: remainder, denominator: r.servings)
                }
                return result
            },
            baseRecipeId: rid, dinner: i + 1)
    }
    return (Catalog(ingredients: catalog.ingredients, recipes: expanded), expanded.map(\.id))
}

func expandSlots(_ catalog: Catalog, _ slots: [String], people: Int) throws -> (catalog: Catalog, recipeIds: [String]) {
    let index = try indexCatalog(catalog)
    try assertRange(people, "People", DinnerLimits.minPeople, DinnerLimits.maxPeople)
    try assertRange(slots.count, "Dinners", DinnerLimits.minDinners, DinnerLimits.maxDinners)
    for id in slots where index.recipes[id] == nil { throw ValidationError("Unknown recipe \(id).", field: "slots") }
    for r in catalog.recipes { for item in r.ingredients { _ = try scaleQty(item.qty, people: people, servings: r.servings) } }
    return expandSlotsUnchecked(catalog, index.recipes, slots, people: people)
}

/// Basket for dinner slots. Coverage goal = people x dinners (dinners only).
func basketForSlots(_ catalog: Catalog, slots: [String], people: Int, budgetCents: Int, pantry: [String: Int]) throws -> Basket {
    let (c, ids) = try expandSlots(catalog, slots, people: people)
    return try computeBasket(c, BasketInput(adults: people, mealsPerPerson: slots.count, budgetCents: budgetCents, pantry: pantry, recipeIds: ids))
}

/// Spread repeats out: [A,A,A,B] -> [A,B,A,A]. Deterministic.
func orderSlots(_ ids: [String]) -> [String] {
    var order: [String] = []
    var counts: [String: Int] = [:]
    for id in ids {
        if counts[id] == nil { order.append(id) }
        counts[id, default: 0] += 1
    }
    var out: [String] = []
    while out.count < ids.count {
        for id in order where counts[id]! > 0 {
            out.append(id)
            counts[id]! -= 1
        }
    }
    return out
}

/// Replace the recipe in one dinner slot. Repeats are allowed.
func swapSlot(_ slots: [String], index: Int, recipeId: String, catalog: Catalog? = nil) throws -> [String] {
    guard slots.indices.contains(index) else { throw ValidationError("That dinner does not exist.", field: "swap") }
    if let catalog, !catalog.recipes.contains(where: { $0.id == recipeId }) {
        throw ValidationError("Unknown recipe \(recipeId).", field: "swap")
    }
    if slots[index] == recipeId { throw ValidationError("Pick a different recipe to swap in.", field: "swap") }
    var next = slots
    next[index] = recipeId
    return next
}
