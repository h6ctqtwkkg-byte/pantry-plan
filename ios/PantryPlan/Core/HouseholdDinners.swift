import Foundation

/// A dinner the household added. It uses only groceries from the pilot list, measured as a share of
/// one store package, so it is planned, priced (example prices), swapped and shopped exactly like
/// the sample dinners. Nothing about it is invented: no photo, nutrition or cooking time.
struct HouseholdDinner: Codable, Equatable, Identifiable {
    struct Item: Codable, Equatable {
        var ingredientId: String
        /// Quarters of one store package: 2 is half a package, 8 is two packages.
        var quarters: Int
    }

    var id: String
    var name: String
    /// How many people the amounts below feed. Amounts scale to the household like the samples.
    var servings: Int
    var items: [Item]
    var steps: [String]
    /// True when the AI dinner finder suggested it and the household saved it after review.
    var suggestedByAI: Bool? = nil

    static let maxCount = 20
    static let maxSteps = 12
    static let idPrefix = "mine-"
    static let storageKey = "kitchen.householdDinners.v1"

    static func newID() -> String { idPrefix + UUID().uuidString.lowercased() }
    static func isHousehold(_ recipeID: String) -> Bool { recipeID.hasPrefix(idPrefix) }

    /// The amount choices offered for one grocery, in quarters of its package.
    static func choices(for ingredient: Ingredient) -> [Int] {
        ingredient.unit == .count && ingredient.product.packageQty < 4 ? [4, 8, 12, 16] : [1, 2, 3, 4, 6, 8, 12]
    }

    /// Checks the dinner and returns a cleaned copy, or explains what to fix.
    func validated(catalog: Catalog = SundayPilot.sampleCatalog) throws -> HouseholdDinner {
        var clean = self
        clean.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.name.isEmpty else { throw ValidationError("Give the dinner a name.", field: "name") }
        guard clean.name.count <= 60 else { throw ValidationError("Keep the name under 60 letters.", field: "name") }
        guard (1...8).contains(servings) else { throw ValidationError("A dinner feeds 1 to 8 people.", field: "servings") }
        clean.items = items.filter { $0.quarters > 0 }
        guard !clean.items.isEmpty else { throw ValidationError("Choose at least one grocery.", field: "items") }
        let known = Dictionary(uniqueKeysWithValues: catalog.ingredients.map { ($0.id, $0) })
        var seen = Set<String>()
        for item in clean.items {
            guard let ingredient = known[item.ingredientId] else {
                throw ValidationError("One grocery is no longer on the list.", field: "items")
            }
            guard seen.insert(item.ingredientId).inserted, HouseholdDinner.choices(for: ingredient).contains(item.quarters) else {
                throw ValidationError("Check the amount of \(ingredient.name.lowercased()).", field: "items")
            }
        }
        clean.steps = steps.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        guard clean.steps.count <= HouseholdDinner.maxSteps else {
            throw ValidationError("Keep it to \(HouseholdDinner.maxSteps) steps.", field: "steps")
        }
        guard clean.steps.allSatisfy({ $0.count <= 400 }) else { throw ValidationError("Shorten the longest step.", field: "steps") }
        return clean
    }

    /// The dinner as a recipe in base units: a share of a package, rounded up to a whole unit.
    func recipe(catalog: Catalog = SundayPilot.sampleCatalog) -> Recipe? {
        let known = Dictionary(uniqueKeysWithValues: catalog.ingredients.map { ($0.id, $0) })
        let ingredients = items.compactMap { item -> RecipeItem? in
            guard item.quarters > 0, let ingredient = known[item.ingredientId] else { return nil }
            return RecipeItem(ingredientId: item.ingredientId, qty: max(1, (item.quarters * ingredient.product.packageQty + 3) / 4))
        }
        guard !ingredients.isEmpty, (1...8).contains(servings) else { return nil }
        return Recipe(id: id, name: name, servings: servings, ingredients: ingredients)
    }

    static func decode(_ data: Data) -> [HouseholdDinner] {
        ((try? JSONDecoder().decode([HouseholdDinner].self, from: data)) ?? [])
            .compactMap { try? $0.validated() }
            .filter { isHousehold($0.id) }
            .prefix(maxCount).map { $0 }
    }

    static func encode(_ dinners: [HouseholdDinner]) -> Data { (try? JSONEncoder().encode(dinners)) ?? Data() }
}

/// A short, plain amount label such as "½ of a 2 lb bag" or "2 peppers".
func householdAmountLabel(_ quarters: Int, ingredient: Ingredient) -> String {
    if ingredient.unit == .count && ingredient.product.packageQty < 4 {
        let n = quarters / 4
        return "\(n) × \(ingredient.product.label)"
    }
    let whole = quarters / 4, part = quarters % 4
    let fraction = ["", "¼", "½", "¾"][part]
    let amount = whole == 0 ? fraction : (part == 0 ? "\(whole)" : "\(whole)\(fraction)")
    if quarters < 4 { return "\(fraction) of a \(ingredient.product.label)" }
    return "\(amount) × \(ingredient.product.label)"
}
