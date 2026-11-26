import Foundation

enum DinnerTaste: String, Codable, CaseIterable, Identifiable {
    case chicken, pasta, riceBowls, beans, cheesy, sausage, beef, fish

    var id: Self { self }
    var title: String {
        switch self {
        case .chicken: return "Chicken"
        case .pasta: return "Pasta"
        case .riceBowls: return "Rice dishes"
        case .beans: return "Beans"
        case .cheesy: return "Cheesy dinners"
        case .sausage: return "Sausage"
        case .beef: return "Beef"
        case .fish: return "Fish"
        }
    }

    func matches(_ recipe: Recipe) -> Bool {
        let ingredients = recipe.ingredients
        switch self {
        case .chicken: return ingredients.contains { ["chicken", "chicken-thighs"].contains($0.ingredientId) }
        case .pasta: return ingredients.contains { ["penne", "spaghetti", "elbows"].contains($0.ingredientId) }
        case .riceBowls: return ingredients.contains { $0.ingredientId == "rice" }
        case .beans: return ingredients.contains { ["black-beans", "kidney-beans"].contains($0.ingredientId) }
        case .cheesy: return SundayPilot.cheesyDinners.contains(recipe.id)
        case .sausage: return ingredients.contains { $0.ingredientId == "sausage" }
        case .beef: return ingredients.contains { $0.ingredientId == "ground-beef" }
        case .fish: return ingredients.contains { ["tilapia", "tuna"].contains($0.ingredientId) }
        }
    }
}

struct SundayMenu: Equatable {
    let slots: [String]
    let basket: Basket
}

struct SundayPackageChange: Equatable {
    let name: String
    let before: Int
    let after: Int
}

struct SundaySwap: Identifiable {
    var id: String { recipe.id }
    let recipe: Recipe
    let menu: SundayMenu
    let deltaCents: Int?
    let changes: [SundayPackageChange]
    /// Short-lived leftovers from the current menu that this swap uses up.
    var usesUp: [String] = []
}

/// The Sunday pilot has its own sample dinners. Every price is invented.
/// The recipes use 46 everyday groceries, each matched to a Walmart item.
/// Package sizes follow the Walmart items in `WalmartCart.matches`, so the list and the cart agree.
/// Quantities use the app's existing grams, milliliters and whole-item basket arithmetic.
enum SundayPilot {
    /// Household dinners the shopper added. Loaded at launch and replaced whenever they change.
    static var householdDinners: [HouseholdDinner] = []

    /// The bundled dinners plus the household’s own, all on the same grocery list.
    static var catalog: Catalog {
        guard !householdDinners.isEmpty else { return sampleCatalog }
        return Catalog(ingredients: sampleCatalog.ingredients,
                       recipes: sampleCatalog.recipes + householdDinners.compactMap { $0.recipe(catalog: sampleCatalog) })
    }

    static let sampleCatalog: Catalog = {
        func product(_ id: String, _ name: String, _ unit: IngredientUnit, _ label: String,
                     _ quantity: Int, _ cents: Int) -> Ingredient {
            Ingredient(id: id, name: name, unit: unit, product: Product(
                name: name, label: label, packageQty: quantity, priceCents: cents, store: "Sunday sample"))
        }
        func recipe(_ id: String, _ name: String, _ amounts: [(String, Int)]) -> Recipe {
            Recipe(id: id, name: name, servings: 2,
                   ingredients: amounts.map { RecipeItem(ingredientId: $0.0, qty: $0.1) })
        }
        let ingredients = [
            product("chicken", "Frozen chicken breasts", .g, "3 lb bag", 1361, 897),
            product("pepper", "Bell peppers", .count, "1 pepper", 1, 84),
            product("onion", "Yellow onions", .count, "3 lb bag (about 6 onions)", 6, 297),
            product("tortillas", "Flour tortillas", .count, "10 count", 10, 228),
            product("taco-seasoning", "Taco seasoning", .g, "1 oz packet", 28, 68),
            product("salsa", "Salsa", .g, "16 oz jar", 454, 224),
            product("cheese", "Shredded cheese", .g, "8 oz bag", 227, 247),
            product("black-beans", "Black beans", .g, "15 oz can", 425, 84),
            product("corn", "Frozen corn", .g, "12 oz bag", 340, 118),
            product("eggs", "Eggs", .count, "1 dozen", 12, 327),
            product("peas-carrots", "Frozen peas and carrots", .g, "12 oz bag", 340, 118),
            product("soy-sauce", "Soy sauce", .ml, "15 fl oz bottle", 444, 218),
            product("green-onions", "Green onions", .count, "1 bunch (about 6 onions)", 6, 88),
            product("ground-turkey", "Ground turkey", .g, "1 lb pack", 454, 447),
            product("penne", "Penne", .g, "16 oz box", 454, 118),
            product("marinara", "Marinara", .g, "24 oz jar", 680, 188),
            product("sausage", "Smoked sausage", .g, "13 oz pack", 369, 347),
            product("kidney-beans", "Kidney beans", .count, "15.5 oz can", 1, 84),
            product("cajun-seasoning", "Cajun seasoning", .g, "8 oz canister", 227, 147),
            product("rice", "Dry white rice", .g, "2 lb bag", 907, 177),
            product("oil", "Cooking oil", .ml, "48 fl oz bottle", 1419, 218),
            product("ground-beef", "Ground beef", .g, "1 lb roll", 454, 597),
            product("potatoes", "Russet potatoes", .g, "5 lb bag", 2268, 347),
            product("spaghetti", "Spaghetti", .g, "16 oz box", 454, 118),
            product("diced-tomatoes", "Diced tomatoes", .count, "14.5 oz can", 1, 98),
            product("broccoli", "Frozen broccoli", .g, "12 oz bag", 340, 118),
            // Added November 19, 2026 (later): a wider pantry for more dinners and AI suggestions.
            product("bacon", "Bacon", .g, "16 oz pack", 454, 497),
            product("chicken-thighs", "Frozen chicken thighs", .g, "3 lb bag", 1361, 997),
            product("tilapia", "Frozen tilapia fillets", .g, "2 lb bag", 907, 897),
            product("meatballs", "Frozen meatballs", .g, "32 oz bag", 907, 847),
            product("tuna", "Canned tuna", .count, "5 oz can", 1, 98),
            product("garlic", "Garlic", .count, "1 bulb (about 10 cloves)", 10, 72),
            product("butter", "Butter", .g, "16 oz (4 sticks)", 454, 306),
            product("sour-cream", "Sour cream", .g, "16 oz tub", 454, 184),
            product("mozzarella", "Shredded mozzarella", .g, "8 oz bag", 227, 197),
            product("parmesan", "Grated parmesan", .g, "8 oz shaker", 227, 298),
            product("chicken-broth", "Chicken broth", .ml, "32 fl oz carton", 946, 128),
            product("elbows", "Elbow macaroni", .g, "16 oz box", 454, 112),
            product("bbq-sauce", "BBQ sauce", .g, "18 oz bottle", 510, 172),
            product("teriyaki", "Teriyaki sauce", .ml, "12.25 fl oz bottle", 362, 198),
            product("refried-beans", "Refried beans", .count, "16 oz can", 1, 100),
            product("cream-of-chicken", "Cream of chicken soup", .count, "10.5 oz can", 1, 86),
            product("hamburger-buns", "Hamburger buns", .count, "8 buns", 8, 148),
            product("sweet-potatoes", "Sweet potatoes", .g, "3 lb bag", 1361, 288),
            product("mixed-veg", "Frozen mixed vegetables", .g, "12 oz bag", 340, 98),
            product("green-beans", "Frozen green beans", .g, "12 oz bag", 340, 98)
        ]
        let recipes = [
            recipe("fajitas", "Sheet-pan chicken fajitas", [
                ("chicken", 340), ("pepper", 2), ("onion", 1), ("tortillas", 6),
                ("taco-seasoning", 21), ("salsa", 113), ("cheese", 57), ("oil", 15)]),
            recipe("burrito-bowls", "Chicken and black bean burrito bowls", [
                ("chicken", 340), ("rice", 185), ("black-beans", 212), ("corn", 142),
                ("salsa", 113), ("cheese", 57), ("taco-seasoning", 21), ("oil", 15)]),
            recipe("fried-rice", "Egg fried rice", [
                ("rice", 185), ("eggs", 4), ("peas-carrots", 170), ("soy-sauce", 45),
                ("green-onions", 3), ("oil", 30)]),
            recipe("quesadillas", "Black bean and corn quesadillas", [
                ("tortillas", 4), ("black-beans", 212), ("corn", 71), ("cheese", 113), ("salsa", 57)]),
            recipe("turkey-penne", "Turkey marinara penne", [
                ("ground-turkey", 227), ("penne", 227), ("marinara", 340), ("cheese", 28), ("oil", 15)]),
            recipe("sausage-rice", "Red beans and rice with smoked sausage", [
                ("sausage", 369), ("kidney-beans", 1), ("onion", 1), ("pepper", 1),
                ("cajun-seasoning", 5), ("rice", 185), ("oil", 15)]),
            // Added November 19, 2026: a wider range from the same everyday groceries.
            recipe("chicken-quesadillas", "Chicken and cheese quesadillas", [
                ("chicken", 227), ("tortillas", 4), ("cheese", 113), ("pepper", 1), ("onion", 1), ("salsa", 57), ("oil", 15)]),
            recipe("cajun-chicken-rice", "Cajun chicken and rice skillet", [
                ("chicken", 340), ("rice", 185), ("pepper", 1), ("onion", 1), ("cajun-seasoning", 7), ("oil", 15)]),
            recipe("chicken-broccoli", "Chicken and broccoli stir-fry", [
                ("chicken", 340), ("broccoli", 340), ("soy-sauce", 45), ("rice", 185), ("green-onions", 2), ("oil", 15)]),
            recipe("chicken-penne", "Chicken marinara penne", [
                ("chicken", 340), ("penne", 227), ("marinara", 340), ("cheese", 28), ("oil", 15)]),
            recipe("chicken-potatoes", "Sheet-pan chicken, potatoes and peppers", [
                ("chicken", 340), ("potatoes", 454), ("pepper", 1), ("onion", 1), ("cajun-seasoning", 5), ("oil", 30)]),
            recipe("chicken-fried-rice", "Chicken fried rice", [
                ("chicken", 227), ("rice", 185), ("eggs", 2), ("peas-carrots", 170), ("soy-sauce", 45), ("green-onions", 2), ("oil", 30)]),
            recipe("turkey-tacos", "Ground turkey tacos", [
                ("ground-turkey", 227), ("tortillas", 6), ("taco-seasoning", 14), ("cheese", 57), ("salsa", 113), ("onion", 1), ("oil", 15)]),
            recipe("turkey-chili", "Turkey and bean chili", [
                ("ground-turkey", 227), ("kidney-beans", 1), ("black-beans", 212), ("diced-tomatoes", 1), ("onion", 1),
                ("taco-seasoning", 14), ("cheese", 28), ("oil", 15)]),
            recipe("spaghetti-meat-sauce", "Spaghetti with meat sauce", [
                ("ground-beef", 227), ("spaghetti", 227), ("marinara", 340), ("onion", 1), ("oil", 15)]),
            recipe("beef-tacos", "Beef tacos", [
                ("ground-beef", 227), ("tortillas", 6), ("taco-seasoning", 14), ("cheese", 57), ("salsa", 113)]),
            recipe("beef-potato-skillet", "Cheesy beef and potato skillet", [
                ("ground-beef", 227), ("potatoes", 454), ("onion", 1), ("corn", 142), ("taco-seasoning", 14), ("cheese", 57), ("oil", 15)]),
            recipe("beef-broccoli", "Beef and broccoli rice bowls", [
                ("ground-beef", 227), ("broccoli", 340), ("soy-sauce", 60), ("rice", 185), ("green-onions", 2), ("oil", 15)]),
            recipe("bean-rice-bowls", "Black bean and corn rice bowls", [
                ("black-beans", 425), ("corn", 142), ("rice", 185), ("salsa", 113), ("cheese", 57)]),
            recipe("egg-bean-tacos", "Egg and black bean breakfast tacos", [
                ("eggs", 6), ("black-beans", 212), ("tortillas", 6), ("salsa", 113), ("cheese", 57), ("oil", 15)]),
            recipe("loaded-potatoes", "Loaded baked potatoes with black beans", [
                ("potatoes", 680), ("black-beans", 425), ("cheese", 113), ("salsa", 113), ("green-onions", 2)]),
            recipe("potato-egg-hash", "Potato, pepper and egg hash", [
                ("potatoes", 454), ("eggs", 4), ("pepper", 1), ("onion", 1), ("cheese", 57), ("oil", 30)]),
            recipe("sausage-potatoes", "Smoked sausage, peppers and potatoes", [
                ("sausage", 369), ("potatoes", 454), ("pepper", 2), ("onion", 1), ("oil", 15)]),
            recipe("sausage-penne", "Smoked sausage and tomato penne", [
                ("sausage", 369), ("penne", 227), ("diced-tomatoes", 1), ("onion", 1), ("cheese", 28), ("cajun-seasoning", 3), ("oil", 15)]),
            recipe("turkey-spaghetti", "Turkey spaghetti with tomatoes", [
                ("ground-turkey", 227), ("spaghetti", 227), ("marinara", 340), ("diced-tomatoes", 1), ("cheese", 28), ("oil", 15)]),
            // Added November 19, 2026 (later): eighteen more from the wider pantry.
            recipe("bbq-chicken-sweet-potatoes", "BBQ chicken thighs with sweet potatoes", [
                ("chicken-thighs", 454), ("bbq-sauce", 130), ("sweet-potatoes", 454), ("green-beans", 170), ("oil", 15)]),
            recipe("teriyaki-chicken", "Teriyaki chicken and rice", [
                ("chicken-thighs", 454), ("teriyaki", 60), ("rice", 185), ("mixed-veg", 170), ("oil", 15)]),
            recipe("garlic-butter-tilapia", "Garlic butter tilapia with rice and green beans", [
                ("tilapia", 340), ("butter", 28), ("garlic", 2), ("rice", 185), ("green-beans", 170)]),
            recipe("fish-tacos", "Fish tacos", [
                ("tilapia", 340), ("tortillas", 6), ("taco-seasoning", 7), ("salsa", 113), ("sour-cream", 57), ("oil", 15)]),
            recipe("meatball-spaghetti", "Spaghetti and meatballs", [
                ("meatballs", 340), ("spaghetti", 227), ("marinara", 340), ("parmesan", 14)]),
            recipe("bbq-meatball-sliders", "BBQ meatball sliders", [
                ("meatballs", 340), ("bbq-sauce", 130), ("hamburger-buns", 4), ("mozzarella", 57), ("green-beans", 170)]),
            recipe("burgers-potatoes", "Cheeseburgers with oven potatoes", [
                ("ground-beef", 340), ("hamburger-buns", 2), ("cheese", 28), ("potatoes", 454), ("oil", 30)]),
            recipe("bbq-beef-sandwiches", "BBQ beef sandwiches", [
                ("ground-beef", 227), ("bbq-sauce", 130), ("onion", 1), ("hamburger-buns", 2), ("mixed-veg", 170)]),
            recipe("tuna-casserole", "Tuna macaroni casserole", [
                ("tuna", 2), ("elbows", 227), ("cream-of-chicken", 1), ("peas-carrots", 170), ("cheese", 57)]),
            recipe("chicken-broccoli-mac", "Cheesy chicken and broccoli macaroni", [
                ("chicken", 227), ("elbows", 227), ("broccoli", 170), ("cheese", 113), ("butter", 14), ("chicken-broth", 120)]),
            recipe("bean-burritos", "Bean and cheese burritos", [
                ("refried-beans", 1), ("tortillas", 4), ("cheese", 113), ("salsa", 113), ("rice", 93)]),
            recipe("bacon-potato-skillet", "Bacon, egg and potato skillet", [
                ("bacon", 113), ("potatoes", 454), ("eggs", 4), ("onion", 1), ("cheese", 57)]),
            recipe("chicken-vegetable-soup", "Chicken and vegetable soup", [
                ("chicken", 227), ("chicken-broth", 946), ("mixed-veg", 170), ("elbows", 113), ("onion", 1), ("garlic", 2), ("oil", 15)]),
            recipe("garlic-butter-chicken-penne", "Garlic butter chicken penne", [
                ("chicken", 340), ("penne", 227), ("butter", 28), ("garlic", 3), ("parmesan", 28), ("broccoli", 170)]),
            recipe("creamy-chicken-rice", "Creamy chicken and rice bake", [
                ("chicken-thighs", 454), ("rice", 185), ("cream-of-chicken", 1), ("chicken-broth", 240), ("mixed-veg", 170)]),
            recipe("baked-turkey-penne", "Baked turkey penne with mozzarella", [
                ("ground-turkey", 227), ("penne", 227), ("marinara", 340), ("mozzarella", 113), ("parmesan", 14), ("oil", 15)]),
            recipe("bacon-mac", "Bacon mac and cheese", [
                ("bacon", 113), ("elbows", 227), ("cheese", 113), ("butter", 28), ("sour-cream", 57)]),
            recipe("sweet-potato-tacos", "Sweet potato and black bean tacos", [
                ("sweet-potatoes", 454), ("black-beans", 425), ("tortillas", 6), ("salsa", 113), ("sour-cream", 57), ("taco-seasoning", 7), ("oil", 15)])
        ]
        return Catalog(ingredients: ingredients, recipes: recipes + ExtraSampleDinners.recipes)
    }()

    static func quote(slots: [String], people: Int, budgetCents: Int, pantry: [String: Int],
                      catalog: Catalog = SundayPilot.catalog) throws -> SundayMenu {
        let basket = try basketForSlots(catalog, slots: slots, people: people, budgetCents: budgetCents, pantry: pantry)
        return SundayMenu(slots: slots, basket: basket)
    }

    /// Compare whole packages for one combined list and for separate dinner lists, using
    /// the same groceries and servings and leaving pantry deductions out of both sides.
    static func sharedPackagesSaved(slots: [String], people: Int, catalog: Catalog = SundayPilot.catalog) throws -> Int {
        guard slots.count > 1 else { return 0 }
        let scorer = try FastScorer(catalog: catalog, people: people, pantry: [:])
        guard slots.allSatisfy({ scorer.recipeIndex[$0] != nil }) else { throw ValidationError("Check the selected dinners.") }
        let separate = slots.reduce(0) { $0 + scorer.score(slots: [$1], budgetCents: 0).packages }
        return separate - scorer.score(slots: slots, budgetCents: 0).packages
    }

    /// Dinners counted as cheesy for the "Cheesy dinners" taste.
    static let cheesyDinners: Set<String> = ["quesadillas", "chicken-quesadillas", "loaded-potatoes", "beef-potato-skillet",
                                             "chicken-broccoli-mac", "bacon-mac", "baked-turkey-penne", "bean-burritos", "tuna-casserole"]

    /// Main protein and style, so a week doesn't repeat itself. Household dinners use their protein.
    static func traits(_ recipe: Recipe) -> (protein: String, style: String) {
        let style: String
        switch recipe.id {
        case "fajitas", "burrito-bowls", "quesadillas", "chicken-quesadillas", "turkey-tacos", "beef-tacos",
             "egg-bean-tacos", "bean-rice-bowls", "turkey-chili", "beef-potato-skillet",
             "fish-tacos", "bean-burritos", "sweet-potato-tacos": style = "tex-mex"
        case "fried-rice", "chicken-broccoli", "chicken-fried-rice", "beef-broccoli", "teriyaki-chicken": style = "stir-fry"
        case "turkey-penne", "chicken-penne", "spaghetti-meat-sauce", "sausage-penne", "turkey-spaghetti",
             "meatball-spaghetti", "garlic-butter-chicken-penne", "baked-turkey-penne": style = "pasta"
        case "chicken-broccoli-mac", "bacon-mac", "tuna-casserole", "creamy-chicken-rice": style = "casserole"
        case "burgers-potatoes", "bbq-beef-sandwiches", "bbq-meatball-sliders": style = "sandwich"
        case "sausage-rice", "cajun-chicken-rice", "chicken-potatoes": style = "cajun"
        case "bbq-chicken-sweet-potatoes", "garlic-butter-tilapia", "chicken-vegetable-soup", "bacon-potato-skillet": style = "home"
        default: style = ExtraSampleDinners.styles[recipe.id] ?? (HouseholdDinner.isHousehold(recipe.id) ? recipe.id : "home")
        }
        let ids = Set(recipe.ingredients.map(\.ingredientId))
        let families: [(String, String)] = [("chicken", "chicken"), ("chicken-thighs", "chicken"), ("ground-turkey", "ground-turkey"),
                                            ("ground-beef", "ground-beef"), ("sausage", "sausage"), ("meatballs", "meatballs"),
                                            ("bacon", "bacon"), ("tilapia", "fish"), ("tuna", "fish")]
        let protein = families.first(where: { ids.contains($0.0) })?.1
            ?? (ids.contains("eggs") && !ids.contains("rice") ? "eggs" : (!ids.isDisjoint(with: ["black-beans", "kidney-beans", "refried-beans"]) ? "beans" : "other"))
        return (protein, style)
    }

    /// The most combinations scored for one plan. Past this, the search covers a pool of the
    /// most suitable dinners, so "cheapest" means cheapest among the dinners searched.
    static let searchLimit = 40_000
    private static let familiarStarterDinners: Set<String> = ["fajitas", "burrito-bowls"]

    /// Scores every combination of the searched dinners with the basket's own rules (pantry once,
    /// whole packages, shared cans and onions), then prices the winner in full.
    /// Within budget: requests, favorites, not repeating last week, tastes, variety, then fewer
    /// packages and cost. Otherwise the cheapest complete fully priced menu with its overrun.
    static func plan(people: Int, dinners: Int, budgetCents: Int, pantry: [String: Int], excluded: Set<String> = [],
                     favorites: Set<String> = [], tastes: Set<DinnerTaste> = [], requested: Set<String> = [],
                     recent: Set<String> = [], preferLowerCost: Bool = false,
                     catalog: Catalog = SundayPilot.catalog) throws -> SundayMenu {
        guard (DinnerLimits.minDinners...DinnerLimits.maxDinners).contains(dinners) else {
            throw ValidationError("Choose between one and seven different dinners.", field: "dinners")
        }
        let available = catalog.recipes.filter { !excluded.contains($0.id) }
        guard dinners <= available.count else {
            throw ValidationError("Only \(available.count) dinners are available. Plan fewer nights or change the foods and dinners to skip.", field: "dinners")
        }
        let scorer = try FastScorer(catalog: catalog, people: people, pantry: pantry)
        let recipes = searchPool(available, dinners: dinners, favorites: favorites, tastes: tastes,
                                 requested: requested, recent: recent, scorer: scorer, preferLowerCost: preferLowerCost)
        // Everything the ranking needs is precomputed as small integers, so scoring a combination
        // allocates nothing. That keeps planning quick even in unoptimized (Debug) builds on a phone.
        let tasteList = Array(DinnerTaste.allCases)
        let tasteMask = recipes.map { recipe in
            tasteList.enumerated().reduce(0) { mask, pair in tastes.contains(pair.element) && pair.element.matches(recipe) ? mask | (1 << pair.offset) : mask }
        }
        let recipeTraits = recipes.map(traits)
        var proteinIDs: [String: Int] = [:], styleIDs: [String: Int] = [:]
        let proteinIndex = recipeTraits.map { t in proteinIDs[t.protein] ?? { proteinIDs[t.protein] = proteinIDs.count; return proteinIDs.count - 1 }() }
        let styleIndex = recipeTraits.map { t in styleIDs[t.style] ?? { styleIDs[t.style] = styleIDs.count; return styleIDs.count - 1 }() }
        var proteinCounts = [Int](repeating: 0, count: max(proteinIDs.count, 1))
        var styleCounts = [Int](repeating: 0, count: max(styleIDs.count, 1))
        let isRequested = recipes.map { requested.contains($0.id) }
        let isFavorite = recipes.map { favorites.contains($0.id) }
        let isRecent = recipes.map { recent.contains($0.id) && !favorites.contains($0.id) }
        let isFamiliar = recipes.map { familiarStarterDinners.contains($0.id) }
        let indices = recipes.map { scorer.recipeIndex[$0.id]! }
        let active = scorer.activeIngredients(indices)

        var whole = [Int](repeating: 0, count: scorer.ingredientCount)
        var frac = [Int](repeating: 0, count: scorer.ingredientCount)
        var chosen: [Int] = []
        var best: [Int] = []
        var rank = [Int](repeating: 0, count: 11)
        var bestRank = [Int](repeating: 0, count: 11)

        func leaf() {
            let score = scorer.score(whole: whole, frac: frac, budgetCents: budgetCents, active: active)
            var mask = 0, matched = 0, req = 0, fav = 0, rec = 0, familiar = 0, repeats = 0
            for i in chosen {
                mask |= tasteMask[i]
                if tasteMask[i] != 0 { matched += 1 }
                if isRequested[i] { req += 1 }
                if isFavorite[i] { fav += 1 }
                if isRecent[i] { rec += 1 }
                if isFamiliar[i] { familiar += 1 }
                proteinCounts[proteinIndex[i]] += 1
                if proteinCounts[proteinIndex[i]] > 2 { repeats += 1 }
                styleCounts[styleIndex[i]] += 1
                if styleCounts[styleIndex[i]] > 2 { repeats += 1 }
            }
            for i in chosen { proteinCounts[proteinIndex[i]] = 0; styleCounts[styleIndex[i]] = 0 }
            let variety = mask.nonzeroBitCount
            if preferLowerCost {
                rank[0] = score.missing == 0 ? 0 : 1
                rank[1] = score.missing; rank[2] = score.cost; rank[3] = -req; rank[4] = -fav; rank[5] = rec
                rank[6] = -variety; rank[7] = -matched; rank[8] = repeats; rank[9] = score.packages; rank[10] = score.waste
            } else {
                switch score.status {
                case .within:
                    rank[0] = 0; rank[1] = -req; rank[2] = -fav; rank[3] = rec; rank[4] = -variety; rank[5] = -matched
                    rank[6] = repeats; rank[7] = -familiar; rank[8] = score.packages; rank[9] = score.cost; rank[10] = score.waste
                case .unknown:
                    rank[0] = 1; rank[1] = score.missing; rank[2] = score.cost; rank[3] = -req; rank[4] = -fav; rank[5] = rec
                    rank[6] = -variety; rank[7] = -matched; rank[8] = repeats; rank[9] = 0; rank[10] = 0
                case .over, .overAtLeast:
                    rank[0] = 2; rank[1] = score.cost; rank[2] = score.missing; rank[3] = -req; rank[4] = -fav; rank[5] = rec
                    rank[6] = -variety; rank[7] = -matched; rank[8] = repeats; rank[9] = 0; rank[10] = 0
                }
            }
            var better = best.isEmpty
            if !better {
                for k in 0..<rank.count where rank[k] != bestRank[k] { better = rank[k] < bestRank[k]; break }
            }
            if better {
                best = chosen
                for k in 0..<rank.count { bestRank[k] = rank[k] }
            }
        }

        func visit(from next: Int) {
            guard !Task.isCancelled else { return }
            if chosen.count == dinners { leaf(); return }
            let last = recipes.count - (dinners - chosen.count)
            guard next <= last else { return }
            for i in next...last {
                scorer.add(indices[i], to: &whole, &frac, sign: 1)
                chosen.append(i)
                visit(from: i + 1)
                chosen.removeLast()
                scorer.add(indices[i], to: &whole, &frac, sign: -1)
            }
        }
        visit(from: 0)
        try Task.checkCancellation()
        guard !best.isEmpty else { throw ValidationError("No dinners are available.", field: "dinners") }
        return try quote(slots: best.map { recipes[$0].id }, people: people, budgetCents: budgetCents, pantry: pantry, catalog: catalog)
    }

    /// When every combination would be too many, keep the dinners most likely to win, in catalog order.
    private static func searchPool(_ recipes: [Recipe], dinners: Int, favorites: Set<String>, tastes: Set<DinnerTaste>,
                                   requested: Set<String>, recent: Set<String>, scorer: FastScorer,
                                   preferLowerCost: Bool) -> [Recipe] {
        var size = recipes.count
        while size > dinners && combinations(size, dinners) > Double(searchLimit) { size -= 1 }
        guard size < recipes.count else { return recipes }
        let scoredRecipes: [(offset: Int, rank: [Int])] = recipes.enumerated().map { entry in
            let recipe = entry.element
            let taste = tastes.filter { $0.matches(recipe) }.count
            let scored = scorer.score(slots: [recipe.id], budgetCents: 0)
            let preference: [Int] = [
                requested.contains(recipe.id) ? 0 : 1, favorites.contains(recipe.id) ? 0 : 1,
                recent.contains(recipe.id) ? 1 : 0, -taste
            ]
            if preferLowerCost {
                return (entry.offset, [scored.missing, scored.cost] + preference)
            }
            let familiarity = familiarStarterDinners.contains(recipe.id) ? 0 : 1
            return (entry.offset, preference + [familiarity, scored.cost])
        }
        let ranked = scoredRecipes.sorted { a, b in
            a.rank == b.rank ? a.offset < b.offset : a.rank.lexicographicallyPrecedes(b.rank)
        }
        let keep = Set(ranked.prefix(size).map(\.offset))
        return recipes.enumerated().filter { keep.contains($0.offset) }.map(\.element)
    }

    static func combinations(_ n: Int, _ k: Int) -> Double {
        guard k >= 0, k <= n else { return 0 }
        var result = 1.0
        for i in 0..<min(k, n - k) { result = result * Double(n - i) / Double(i + 1) }
        return result
    }

    /// Exact, allocation-light basket arithmetic for planning. Mirrors `computeBasket`:
    /// needs are summed per grocery, shared count items add up their fractions before rounding,
    /// food at home is subtracted once, and groceries are bought in whole packages.
    struct FastScorer {
        struct Score: Equatable {
            let cost: Int
            let missing: Int
            let packages: Int
            let waste: Int
            let status: BudgetStatus
        }

        static let fractionBase = 840 // divisible by every household size from 1 to 8
        let ingredientCount: Int
        let recipeIndex: [String: Int]
        private let packageQty: [Int]
        private let price: [Int?]
        private let pantry: [Int]
        private let shortLived: [Bool]
        private let recipeWhole: [[Int]]
        private let recipeFrac: [[Int]]
        /// The grocery positions each recipe touches.
        private let recipeUses: [[Int]]

        init(catalog: Catalog, people: Int, pantry pantryAmounts: [String: Int]) throws {
            let index = try indexCatalog(catalog)
            let ingredients = catalog.ingredients
            let position = Dictionary(uniqueKeysWithValues: ingredients.enumerated().map { ($0.element.id, $0.offset) })
            for id in pantryAmounts.keys where position[id] == nil {
                throw ValidationError("Pantry: unknown ingredient \(id).", field: "pantry")
            }
            ingredientCount = ingredients.count
            packageQty = ingredients.map(\.product.packageQty)
            price = ingredients.map(\.product.priceCents)
            pantry = ingredients.map { pantryAmounts[$0.id] ?? 0 }
            shortLived = ingredients.map { LessWaste.shortLived.contains($0.id) }
            let shareable = Set(ingredients.filter { $0.unit == .count && shareableCountLabels[$0.id] != nil }.map(\.id))
            var wholes: [[Int]] = [], fracs: [[Int]] = [], lookup: [String: Int] = [:]
            for (n, recipe) in catalog.recipes.enumerated() {
                var w = [Int](repeating: 0, count: ingredients.count), f = w
                for item in recipe.ingredients {
                    _ = try scaleQty(item.qty, people: people, servings: recipe.servings)
                    let i = position[item.ingredientId]!
                    let scaled = item.qty * people
                    let rounded = (scaled + recipe.servings - 1) / recipe.servings
                    let remainder = scaled % recipe.servings
                    if remainder > 0 && shareable.contains(item.ingredientId) {
                        w[i] += rounded - 1
                        f[i] += remainder * (FastScorer.fractionBase / recipe.servings)
                    } else {
                        w[i] += rounded
                    }
                }
                wholes.append(w); fracs.append(f); lookup[recipe.id] = n
            }
            _ = index
            recipeWhole = wholes
            recipeFrac = fracs
            recipeUses = zip(wholes, fracs).map { w, f in (0..<w.count).filter { w[$0] != 0 || f[$0] != 0 } }
            recipeIndex = lookup
        }

        func add(_ recipe: Int, to whole: inout [Int], _ frac: inout [Int], sign: Int) {
            for i in recipeUses[recipe] {
                whole[i] += sign * recipeWhole[recipe][i]
                frac[i] += sign * recipeFrac[recipe][i]
            }
        }

        /// Groceries used by any of these recipes; the rest can't change a score.
        func activeIngredients(_ recipes: [Int]) -> [Int] {
            (0..<ingredientCount).filter { i in recipes.contains { recipeWhole[$0][i] != 0 || recipeFrac[$0][i] != 0 } }
        }

        func score(whole: [Int], frac: [Int], budgetCents: Int, active: [Int]? = nil) -> Score {
            var cost = 0, missing = 0, packages = 0, waste = 0
            for i in active ?? Array(0..<ingredientCount) {
                let needed = whole[i] + (frac[i] + FastScorer.fractionBase - 1) / FastScorer.fractionBase
                guard needed > 0 else { continue }
                let toBuy = needed - min(pantry[i], needed)
                guard toBuy > 0 else { continue }
                let count = (toBuy + packageQty[i] - 1) / packageQty[i]
                packages += count
                if let p = price[i] { cost += count * p } else { missing += 1 }
                if shortLived[i] && count * packageQty[i] > toBuy { waste += 1 }
            }
            return Score(cost: cost, missing: missing, packages: packages, waste: waste,
                         status: budgetVerdict(knownSubtotal: cost, missingPriceCount: missing, budgetCents: budgetCents).status)
        }

        func score(slots: [String], budgetCents: Int) -> Score {
            var whole = [Int](repeating: 0, count: ingredientCount), frac = whole
            for id in slots { add(recipeIndex[id]!, to: &whole, &frac, sign: 1) }
            return score(whole: whole, frac: frac, budgetCents: budgetCents)
        }

    }

    static func swaps(for index: Int, menu: SundayMenu, people: Int, budgetCents: Int,
                      pantry: [String: Int], excluded: Set<String> = [],
                      catalog: Catalog = SundayPilot.catalog) throws -> [SundaySwap] {
        guard menu.slots.indices.contains(index) else {
            throw ValidationError("That dinner does not exist.", field: "swap")
        }
        // Requote the current menu against the same prices and pantry used for each alternative.
        let before = try quote(slots: menu.slots, people: people, budgetCents: budgetCents, pantry: pantry, catalog: catalog).basket
        let oldCounts = Dictionary(uniqueKeysWithValues: before.purchaseLines.map { ($0.ingredientId, $0.packages) })
        var options: [SundaySwap] = []
        for recipe in catalog.recipes where !menu.slots.contains(recipe.id) && !excluded.contains(recipe.id) {
            let slots = try swapSlot(menu.slots, index: index, recipeId: recipe.id, catalog: catalog)
            let updated = try quote(slots: slots, people: people, budgetCents: budgetCents, pantry: pantry, catalog: catalog)
            let counts = Dictionary(uniqueKeysWithValues: updated.basket.purchaseLines.map { ($0.ingredientId, $0.packages) })
            let changes: [SundayPackageChange] = catalog.ingredients.compactMap { ingredient in
                let previous = oldCounts[ingredient.id, default: 0]
                let next = counts[ingredient.id, default: 0]
                return previous == next ? nil : SundayPackageChange(name: ingredient.name, before: previous, after: next)
            }
            let delta = before.totals.subtotalCents.flatMap { old in updated.basket.totals.subtotalCents.map { $0 - old } }
            options.append(SundaySwap(recipe: recipe, menu: updated, deltaCents: delta, changes: changes,
                                      usesUp: LessWaste.usesUp(before: before, after: updated.basket)))
        }
        return options.sorted { lhs, rhs in
            let a = lhs.menu.basket.totals.subtotalCents ?? Int.max
            let b = rhs.menu.basket.totals.subtotalCents ?? Int.max
            return a == b ? lhs.recipe.id < rhs.recipe.id : a < b
        }
    }
}
