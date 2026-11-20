// Meal draft contract v1 (same rules and codes as src/mealDraft.js; both run contracts/vectors/meal-draft.v1.json).
// A model selects or adapts allowed recipes. It never supplies prices, products or totals. A draft is
// rejected whole, never repaired, and the shopper reviews candidates before the ordinary planner sees them.
import Foundation

enum DraftLimits {
    static let maxCandidates = 8 // C(14,7) = 3432 plans at most for 7 dinners
    static let maxTextChars = 240
    static let maxRequestChars = 500
    static let maxExclusions = 20
    static let maxRecipeIngredients = 20
    static let maxQty = 20_000
    static let servings = 1...12
}

struct DraftError: Error, Equatable, LocalizedError {
    let code: String
    let message: String
    var errorDescription: String? { message }
}

struct DraftContext {
    let ingredients: [Ingredient]
    let recipes: [Recipe]
    var excludedIngredientIds: [String] = []
}

struct DraftCandidate: Equatable, Identifiable {
    var id: String { recipeId }
    let recipeId: String
    let reason: String
    let adapted: Bool
    let servings: Int
    let ingredients: [RecipeItem]
}

struct MealDraft: Equatable {
    let interpretation: String
    let excludedIngredientIds: [String]
    let candidates: [DraftCandidate]
}

private func fail(_ code: String, _ message: String) -> DraftError { DraftError(code: code, message: message) }

private func matches(_ text: String, _ pattern: String) -> Bool {
    text.range(of: pattern, options: [.regularExpression, .caseInsensitive]) != nil
}

private let forbiddenKey = "price|cost|total|cents|dollar|sku|upc|gtin|offer|product|budget|store|retailer|url|link|nutrition|calorie|protein|allergen"
private let moneyText = #"[$€£]\s*\d|\b\d+(\.\d+)?\s*(cents|dollars|usd)\b"#
private let claimText = #"\b(allergen[- ]?free|allergy[- ]?safe|safe for|gluten[- ]?free|nut[- ]?free|dairy[- ]?free|healthy|healthier|nutritious|guaranteed|cheapest|low[- ]?calorie|calories?)\b"#

private func scanForbiddenKeys(_ v: Any, _ path: String) throws {
    if let a = v as? [Any] {
        for (i, x) in a.enumerated() { try scanForbiddenKeys(x, "\(path)[\(i)]") }
    } else if let o = v as? [String: Any] {
        // Sorted so the error doesn't depend on dictionary order.
        for k in o.keys.sorted() {
            if matches(k, forbiddenKey) { throw fail("forbidden_field", "\(path).\(k) is not allowed in a meal draft") }
            try scanForbiddenKeys(o[k]!, "\(path).\(k)")
        }
    }
}

private func onlyKeys(_ o: [String: Any], _ allowed: [String], _ path: String) throws {
    for k in o.keys.sorted() where !allowed.contains(k) { throw fail("invalid_schema", "\(path).\(k) is not part of the contract") }
    for k in allowed where o[k] == nil { throw fail("invalid_schema", "\(path).\(k) is required") }
}

private func checkText(_ v: Any?, _ path: String) throws -> String {
    guard let s = v as? String, !s.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, s.utf16.count <= DraftLimits.maxTextChars else {
        throw fail("invalid_schema", "\(path) must be text up to \(DraftLimits.maxTextChars) characters")
    }
    if s.unicodeScalars.contains(where: { $0.value < 0x20 || $0.value == 0x7f }) { throw fail("invalid_schema", "\(path) has control characters") }
    if matches(s, moneyText) { throw fail("forbidden_field", "\(path) must not state money amounts") }
    if matches(s, claimText) { throw fail("forbidden_claim", "\(path) makes a claim the app can't support") }
    return s.trimmingCharacters(in: .whitespacesAndNewlines)
}

func hasUniqueIds(_ ids: [String]) -> Bool { Set(ids).count == ids.count }

/// `raw` is parsed JSON or a JSON string.
func validateMealDraft(_ raw: Any, context ctx: DraftContext) throws -> MealDraft {
    var parsed = raw
    if let s = raw as? String {
        guard let obj = try? JSONSerialization.jsonObject(with: Data(s.utf8), options: [.fragmentsAllowed]) else {
            throw fail("invalid_json", "The draft is not valid JSON")
        }
        parsed = obj
    }
    guard let d = parsed as? [String: Any] else { throw fail("invalid_schema", "The draft must be an object") }
    try scanForbiddenKeys(d, "draft")
    guard let version = d["schemaVersion"] else { throw fail("invalid_schema", "draft.schemaVersion is required") }
    if jsonInt(version) != 1 { throw fail("unsupported_version", "Unsupported draft version") }
    try onlyKeys(d, ["schemaVersion", "interpretation", "excludedIngredientIds", "candidates"], "draft")
    let interpretation = try checkText(d["interpretation"], "draft.interpretation")

    if !hasUniqueIds(ctx.ingredients.map(\.id)) || !hasUniqueIds(ctx.recipes.map(\.id)) {
        throw fail("invalid_context", "The allowed recipes or ingredients contain duplicate ids")
    }
    let units = Dictionary(uniqueKeysWithValues: ctx.ingredients.map { ($0.id, $0.unit) })
    let recipes = Dictionary(uniqueKeysWithValues: ctx.recipes.map { ($0.id, $0) })

    guard let draftExclusions = d["excludedIngredientIds"] as? [Any], draftExclusions.count <= DraftLimits.maxExclusions else {
        throw fail("invalid_schema", "draft.excludedIngredientIds must be a short list")
    }
    var excluded = ctx.excludedIngredientIds
    for x in draftExclusions {
        guard let id = x as? String else { throw fail("invalid_schema", "Excluded ingredient ids must be text") }
        if units[id] == nil { throw fail("unknown_ingredient", "Unknown ingredient \(id)") }
        if !excluded.contains(id) { excluded.append(id) }
    }

    guard let rawCandidates = d["candidates"] as? [Any] else { throw fail("invalid_schema", "draft.candidates must be a list") }
    if rawCandidates.isEmpty { throw fail("no_candidates", "The draft has no candidates") }
    if rawCandidates.count > DraftLimits.maxCandidates { throw fail("too_many_candidates", "At most \(DraftLimits.maxCandidates) candidates") }

    var seen = Set<String>()
    var candidates: [DraftCandidate] = []
    for (i, rawC) in rawCandidates.enumerated() {
        let path = "draft.candidates[\(i)]"
        guard let c = rawC as? [String: Any] else { throw fail("invalid_schema", "\(path) must be an object") }
        try onlyKeys(c, ["recipeId", "reason", "adaptation"], path)
        guard let recipeId = c["recipeId"] as? String else { throw fail("invalid_schema", "\(path).recipeId must be text") }
        guard let base = recipes[recipeId] else { throw fail("unknown_recipe", "Unknown or disallowed recipe \(recipeId)") }
        if !seen.insert(recipeId).inserted { throw fail("duplicate", "Recipe \(recipeId) proposed twice") }
        let reason = try checkText(c["reason"], "\(path).reason")

        var servings = base.servings
        var items = base.ingredients
        var adapted = false
        if !(c["adaptation"] is NSNull) {
            guard let a = c["adaptation"] as? [String: Any] else { throw fail("invalid_schema", "\(path).adaptation must be an object or null") }
            try onlyKeys(a, ["servings", "ingredients"], "\(path).adaptation")
            guard let s = jsonInt(a["servings"]), DraftLimits.servings.contains(s) else {
                throw fail("bad_servings", "\(path): servings must be 1 to 12")
            }
            guard let rawItems = a["ingredients"] as? [Any], !rawItems.isEmpty, rawItems.count <= DraftLimits.maxRecipeIngredients else {
                throw fail("invalid_schema", "\(path): adaptation needs 1 to \(DraftLimits.maxRecipeIngredients) ingredients")
            }
            var used = Set<String>()
            items = []
            for (j, rawItem) in rawItems.enumerated() {
                let p = "\(path).adaptation.ingredients[\(j)]"
                guard let x = rawItem as? [String: Any] else { throw fail("invalid_schema", "\(p) must be an object") }
                try onlyKeys(x, ["ingredientId", "unit", "qty"], p)
                guard let id = x["ingredientId"] as? String else { throw fail("invalid_schema", "\(p).ingredientId must be text") }
                guard let unit = units[id] else { throw fail("unknown_ingredient", "Unknown ingredient \(id)") }
                if !used.insert(id).inserted { throw fail("duplicate", "Ingredient \(id) listed twice") }
                if x["unit"] as? String != unit.rawValue { throw fail("unit_mismatch", "\(id) is measured in \(unit.rawValue)") }
                guard let qty = jsonInt(x["qty"]), qty >= 1, qty <= DraftLimits.maxQty else {
                    throw fail("bad_quantity", "\(p).qty must be a whole number from 1 to \(DraftLimits.maxQty)")
                }
                items.append(RecipeItem(ingredientId: id, qty: qty))
            }
            servings = s
            adapted = true
        }
        for item in items where excluded.contains(item.ingredientId) {
            throw fail("excluded_ingredient", "\(recipeId) uses excluded ingredient \(item.ingredientId)")
        }
        candidates.append(DraftCandidate(recipeId: recipeId, reason: reason, adapted: adapted, servings: servings, ingredients: items))
    }
    return MealDraft(interpretation: interpretation, excludedIngredientIds: excluded, candidates: candidates)
}

// MARK: - Review and adapted recipes

/// A validated candidate the shopper can keep or drop before planning.
struct ReviewedCandidate: Equatable, Identifiable {
    var id: String { recipeId }
    let recipeId: String
    let name: String
    let reason: String
    let adapted: Bool
    let servings: Int
    let ingredients: [RecipeItem]
    var accepted = true

    /// The id it plans under. Adapted recipes never overwrite the sample they came from.
    var planningId: String { adapted ? "ai-\(recipeId)" : recipeId }
}

struct ReviewedDraft: Equatable {
    let interpretation: String
    let excludedIngredientNames: [String]
    let providerLabel: String
    var candidates: [ReviewedCandidate]

    var accepted: [ReviewedCandidate] { candidates.filter(\.accepted) }
}

func reviewedDraft(_ draft: MealDraft, context: DraftContext, providerLabel: String) -> ReviewedDraft {
    ReviewedDraft(
        interpretation: draft.interpretation,
        excludedIngredientNames: draft.excludedIngredientIds.map { id in context.ingredients.first { $0.id == id }?.name ?? id },
        providerLabel: providerLabel,
        candidates: draft.candidates.map { c in
            let name = context.recipes.first { $0.id == c.recipeId }?.name ?? c.recipeId
            return ReviewedCandidate(recipeId: c.recipeId, name: c.adapted ? "\(name) (AI-adapted)" : name, reason: c.reason,
                                     adapted: c.adapted, servings: c.servings, ingredients: c.ingredients)
        })
}

extension ReviewedCandidate {
    var asRecipe: Recipe { Recipe(id: planningId, name: name, servings: servings, ingredients: ingredients) }
}

/// One ingredient compared across the original recipe and the AI adaptation. Nil means absent on that side.
struct AdaptationRow: Equatable, Identifiable {
    var id: String { ingredientId }
    let ingredientId: String
    let name: String
    let unit: IngredientUnit
    let originalQty: Int?
    let adaptedQty: Int?
}

/// Original ingredients in their order, then any the adaptation added. Unknown ids are left out.
func adaptationRows(original: Recipe, adapted: [RecipeItem], ingredients: [Ingredient]) -> [AdaptationRow] {
    var order = original.ingredients.map(\.ingredientId)
    for item in adapted where !order.contains(item.ingredientId) { order.append(item.ingredientId) }
    return order.compactMap { id in
        guard let ing = ingredients.first(where: { $0.id == id }) else { return nil }
        return AdaptationRow(ingredientId: id, name: ing.name, unit: ing.unit,
                             originalQty: original.ingredients.first { $0.ingredientId == id }?.qty,
                             adaptedQty: adapted.first { $0.ingredientId == id }?.qty)
    }
}
