import Foundation
@testable import PantryPlan

func ing(_ id: String, _ unit: IngredientUnit = .g, _ packageQty: Int, _ price: Int?) -> Ingredient {
    Ingredient(id: id, name: id, unit: unit, product: Product(name: id, label: "\(packageQty) \(unit.label)", packageQty: packageQty, priceCents: price))
}

func rec(_ id: String, _ servings: Int, _ items: [(String, Int)]) -> Recipe {
    Recipe(id: id, name: id, servings: servings, ingredients: items.map { RecipeItem(ingredientId: $0.0, qty: $0.1) })
}

func input(adults: Int = 2, meals: Int = 3, budget: Int = 10_000, pantry: [String: Int] = [:], _ ids: [String]) -> BasketInput {
    BasketInput(adults: adults, mealsPerPerson: meals, budgetCents: budget, pantry: pantry, recipeIds: ids)
}

extension Basket {
    func line(_ id: String) -> BasketLine { lines.first { $0.ingredientId == id }! }
}

/// Deterministic LCG for reproducible generated scenarios.
struct SeededRandom {
    var state: UInt32
    mutating func next(_ n: Int) -> Int {
        state = state &* 1_103_515_245 &+ 12_345
        return Int((state >> 8) % UInt32(n))
    }
}
