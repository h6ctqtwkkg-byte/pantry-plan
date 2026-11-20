// SAMPLE DATA ONLY — mirrors data/sample-catalog.js.
// Prices are FICTIONAL (not from any store). Recipes are UNVALIDATED demo quantities.
// The iPhone cooking guides live in StarterCookingGuide.swift. One price is intentionally missing.
import Foundation

enum SampleData {
    static let storeName = "Example Mart (fictional)"
    static let notice = "Demo prices are fictional, not from any store. Recipes are unvalidated samples."

    private static func ing(_ id: String, _ name: String, _ unit: IngredientUnit, _ productName: String, _ label: String, _ qty: Int, _ price: Int?) -> Ingredient {
        Ingredient(id: id, name: name, unit: unit,
                   product: Product(name: productName, label: label, packageQty: qty, priceCents: price,
                                    packageKnown: true, source: .demo, observedOn: nil, store: storeName))
    }
    private static func rec(_ id: String, _ name: String, _ servings: Int, _ items: [(String, Int)]) -> Recipe {
        Recipe(id: id, name: name, servings: servings, ingredients: items.map { RecipeItem(ingredientId: $0.0, qty: $0.1) })
    }

    static let catalog = Catalog(
        ingredients: [
            ing("chicken-breast", "Chicken breast", .g, "Chicken breast, boneless", "680 g tray", 680, 699),
            ing("ground-turkey", "Ground turkey", .g, "Ground turkey 93/7", "454 g pack", 454, 499),
            ing("eggs", "Eggs", .count, "Large eggs", "dozen (12)", 12, 249),
            ing("rice", "White rice", .g, "Long-grain white rice", "907 g bag", 907, 199),
            ing("pasta", "Pasta", .g, "Penne pasta", "454 g box", 454, 129),
            ing("tortillas", "Flour tortillas", .count, "Flour tortillas", "10-pack", 10, 279),
            ing("black-beans", "Black beans", .count, "Black beans, canned", "1 can (439 g)", 1, 89),
            ing("kidney-beans", "Kidney beans", .count, "Kidney beans, canned", "1 can (439 g)", 1, 89),
            ing("lentils", "Dry lentils", .g, "Brown lentils, dry", "454 g bag", 454, 149),
            ing("diced-tomatoes", "Diced tomatoes", .count, "Diced tomatoes, canned", "1 can (411 g)", 1, 99),
            ing("marinara", "Marinara sauce", .g, "Marinara sauce", "680 g jar", 680, 249),
            ing("salsa", "Salsa", .g, "Medium salsa", "454 g jar", 454, 249),
            ing("cheese", "Shredded cheese", .g, "Shredded cheddar", "454 g bag", 454, 429),
            ing("onion", "Yellow onion", .count, "Yellow onions", "bag of 3", 3, 249),
            ing("carrots", "Carrots", .g, "Carrots", "907 g bag", 907, 129),
            ing("frozen-veg", "Frozen mixed vegetables", .g, "Frozen mixed vegetables", "340 g bag", 340, 129),
            ing("soy-sauce", "Soy sauce", .ml, "Soy sauce", "296 ml bottle", 296, 199),
            ing("chili-seasoning", "Chili seasoning", .count, "Chili seasoning packet", "1 packet", 1, nil),
        ],
        recipes: [
            rec("chicken-rice-bowls", "Chicken & black bean rice bowls", 4,
                [("chicken-breast", 700), ("rice", 300), ("black-beans", 2), ("salsa", 250), ("cheese", 100)]),
            rec("turkey-chili", "Turkey & kidney bean chili", 6,
                [("ground-turkey", 908), ("kidney-beans", 2), ("diced-tomatoes", 2), ("onion", 1), ("chili-seasoning", 1)]),
            rec("egg-fried-rice", "Egg fried rice with vegetables", 4,
                [("eggs", 8), ("rice", 300), ("frozen-veg", 340), ("soy-sauce", 45)]),
            rec("turkey-pasta", "Turkey marinara pasta", 4,
                [("ground-turkey", 454), ("pasta", 454), ("marinara", 680), ("cheese", 100)]),
            rec("bean-quesadillas", "Black bean & cheese quesadillas", 4,
                [("tortillas", 8), ("black-beans", 1), ("cheese", 200), ("salsa", 150)]),
            rec("lentil-soup", "Lentil, carrot & tomato soup", 6,
                [("lentils", 454), ("carrots", 300), ("onion", 1), ("diced-tomatoes", 1)]),
            rec("breakfast-wraps", "Egg & salsa breakfast wraps", 2,
                [("eggs", 6), ("tortillas", 4), ("cheese", 60), ("salsa", 100)]),
        ])
}
