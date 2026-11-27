import Foundation

struct DinnerRequest: Equatable {
    var required: [Set<String>] = []
    var excluded: Set<String> = []
    var maxMinutes: Int?
    var budget = false
    var pantry = false
    var family = false
    var vegetables = false
    var onePan = false
    var fresh = false
    var favorites = false
    var wholeWeek = false
    var wantsReplacement = false
    var dayForReplacement: String?
    var restrictsIngredients = false
    var requiredDishWords: Set<String> = []
    var callsForUnavailableGrocery = false
    var requestedCount: Int?
    var unsupported: String?

    private static let aliases: [String: Set<String>] = [
        "chicken": ["chicken", "chicken-thighs", "chicken-broth", "cream-of-chicken"],
        "chicken thighs": ["chicken-thighs"],
        "beef": ["ground-beef", "meatballs"], "ground beef": ["ground-beef"],
        "turkey": ["ground-turkey"], "ground turkey": ["ground-turkey"],
        "fish": ["tilapia", "tuna"], "seafood": ["tilapia", "tuna"], "tilapia": ["tilapia"], "tuna": ["tuna"],
        "beans": ["black-beans", "kidney-beans", "refried-beans"], "black beans": ["black-beans"],
        "kidney beans": ["kidney-beans"], "refried beans": ["refried-beans"],
        "pasta": ["penne", "spaghetti", "elbows"], "penne": ["penne"], "spaghetti": ["spaghetti"],
        "macaroni": ["elbows"], "rice": ["rice"], "tortillas": ["tortillas"],
        "cheese": ["cheese", "mozzarella", "parmesan"], "eggs": ["eggs"], "egg": ["eggs"],
        "pork": ["sausage", "bacon", "meatballs"], "bacon": ["bacon"], "sausage": ["sausage"],
        "potato": ["potatoes", "sweet-potatoes"], "potatoes": ["potatoes", "sweet-potatoes"], "sweet potato": ["sweet-potatoes"],
        "sweet potatoes": ["sweet-potatoes"], "onion": ["onion", "green-onions"], "onions": ["onion", "green-onions"],
        "garlic": ["garlic"], "peppers": ["pepper"], "pepper": ["pepper"], "broccoli": ["broccoli"],
        "corn": ["corn"], "tomatoes": ["diced-tomatoes", "marinara", "salsa"],
        "tomato": ["diced-tomatoes", "marinara", "salsa"],
        "green beans": ["green-beans"], "meatballs": ["meatballs"], "salsa": ["salsa"], "meat": meat
    ]
    private static let meat: Set<String> = ["chicken", "chicken-thighs", "chicken-broth", "cream-of-chicken",
                                            "ground-beef", "ground-turkey", "bacon", "sausage", "meatballs", "tilapia", "tuna"]
    private static let produce: Set<String> = ["pepper", "broccoli", "green-beans", "peas-carrots", "mixed-veg", "corn",
                                               "sweet-potatoes", "diced-tomatoes"]

    init() {}

    init(_ text: String) {
        let words = text.lowercased().split { !$0.isLetter && !$0.isNumber }.map(String.init)
        let phrase = " " + words.joined(separator: " ") + " "
        func has(_ terms: String...) -> Bool { terms.contains { phrase.contains(" " + $0 + " ") } }
        if has("allergy", "allergies", "allergic", "celiac", "coeliac", "intolerance", "anaphylaxis",
               "gluten free", "dairy free", "nut free", "soy free", "egg free", "sugar free", "low sodium",
               "halal", "kosher", "vegan", "keto", "diabetic", "no gluten", "no dairy", "no nuts", "no soy") {
            unsupported = "Easy Dinners can’t verify ingredients in packaged foods. Check product labels for this request."
            return
        }
        if has("salmon", "shrimp", "mushroom", "mushrooms", "avocado", "avocados", "tofu", "lentils", "lamb") {
            callsForUnavailableGrocery = true
        }
        let weekdays = ["monday", "tuesday", "wednesday", "thursday", "friday", "saturday", "sunday"]
        wholeWeek = has("week", "weekly")
        wantsReplacement = has("change", "replace", "swap", "what else", "something else", "anymore")
        if let day = weekdays.first(where: { words.contains($0) }) {
            guard wantsReplacement, !wholeWeek else {
                unsupported = "Choose a dinner first. To replace a scheduled dinner, try “Change Tuesday’s dinner”."
                return
            }
            dayForReplacement = day.capitalized
        }
        restrictsIngredients = has("no", "without", "skip", "except", "avoid", "free")
        for dish in ["taco", "tacos", "burrito", "burritos", "soup", "chili", "pizza", "sandwich", "sandwiches", "burger", "burgers", "salad", "quesadilla", "quesadillas", "casserole", "sliders"] where has(dish) {
            if let plurals = ["tacos": "taco", "burritos": "burrito", "sandwiches": "sandwich", "burgers": "burger", "quesadillas": "quesadilla", "sliders": "slider"][dish] {
                requiredDishWords.insert(plurals)
            } else { requiredDishWords.insert(dish) }
        }
        budget = has("cheap", "cheaper", "cheapest", "budget", "affordable", "inexpensive", "low cost")
        pantry = has("pantry", "at home", "already have", "what i have", "what we have", "leftovers", "these groceries")
        family = has("kid", "kids", "kid friendly", "children", "family", "comfort", "picky")
        favorites = has("favorite", "favorites", "favourite", "favourites")
        vegetables = has("healthy", "healthier", "vegetables", "veggies")
        onePan = has("cleanup", "clean up", "one pan", "one pot", "one skillet")
        fresh = has("different", "new", "fresh", "anything", "surprise", "recently", "usual")
        if has("quick", "fast", "easy") { maxMinutes = 30 }
        if has("vegetarian", "meatless", "no meat") { excluded.formUnion(Self.meat) }

        let numbers = ["one": 1, "two": 2, "three": 3, "four": 4, "five": 5, "six": 6, "seven": 7,
                       "ten": 10, "fifteen": 15, "twenty": 20, "thirty": 30]
        let filler = Set("""
        a about all an and anything are around as at be bought can cap change choose clean cleanup comfort cook could dinner dinners different do eat easy entire entirely evening fast favorite favorites favourite favourites find food for fresh friendly from give got have health healthy healthier help home i already in is it kid kids children family last least less little looking make meal meals me minimal min mins minute minutes more much my need new night no not of on one only or our pan pantry pick picky plan please pot prefer quick really recently require requires replace request save show shopping should skillet so some something spend suggest surprise than that the these they this time to tonight too total under up us use swap using usual veggies vegetables want we week weekly what whole will with would you your cheap cheaper cheapest budget friendly affordable inexpensive low cost leftovers meat meatless vegetarian haven t don s feel like cooking anymore else groceries already had come favorite comfort pick recipe recipes
        """.split(separator: " ").map(String.init))
        var index = 0
        var negating = false
        var unknown: [String] = []
        while index < words.count {
            let word = words[index]
            let next = index + 1 < words.count ? words[index + 1] : ""
            if let number = Int(word) ?? numbers[word], ["min", "mins", "minute", "minutes"].contains(next) {
                let prefix = index > 0 ? words[index - 1] : ""
                maxMinutes = min(maxMinutes ?? Int.max, max(0, number - (prefix == "under" || prefix == "than" ? 1 : 0)))
                index += 2
            } else if let number = Int(word) ?? numbers[word], ["dinner", "dinners", "meal", "meals", "nights"].contains(next) {
                if number > 1 || wholeWeek { wholeWeek = true; requestedCount = number }
                index += 2
            } else if ["no", "avoid", "without", "except", "skip"].contains(word) {
                negating = true
                index += 1
            } else if ["with", "using", "include", "have", "but"].contains(word) {
                negating = false
                index += 1
            } else if let ids = Self.aliases[word + " " + next] {
                add(ids, negating: negating, alternative: index > 0 && words[index - 1] == "or")
                index += 2
            } else if let ids = Self.aliases[word] {
                // A solely positive request for chicken should feature chicken, not just use its broth.
                add(word == "chicken" && !negating ? ["chicken", "chicken-thighs"] : ids, negating: negating,
                    alternative: index > 0 && words[index - 1] == "or")
                index += 1
            } else {
                let matchesDish = requiredDishWords.contains { word.hasPrefix($0) }
                if !filler.contains(word), !matchesDish, !weekdays.contains(word), numbers[word] == nil, Int(word) == nil { unknown.append(word) }
                if negating && matchesDish { unknown.append(word) }
                index += 1
            }
        }
        if !unknown.isEmpty { unsupported = "Couldn’t match “\(unknown.joined(separator: " "))” to the dinner catalog." }
    }

    private mutating func add(_ ids: Set<String>, negating: Bool, alternative: Bool) {
        if negating { excluded.formUnion(ids) }
        else if alternative, let previous = required.popLast() { required.append(previous.union(ids)) }
        else if !required.contains(ids) { required.append(ids) }
    }

    /// Household settings store food preferences. A note with week or dinner actions belongs in discovery.
    func householdMatch(catalog: Catalog = SundayPilot.catalog) -> FoodPreferenceMatch? {
        guard unsupported == nil, !wholeWeek, !wantsReplacement, maxMinutes == nil, !budget && !pantry,
              !family && !fresh && !favorites && !onePan && !vegetables,
              !required.isEmpty || !excluded.isEmpty || !requiredDishWords.isEmpty else { return nil }
        let omitted = catalog.recipes.filter { recipe in
            recipe.ingredients.contains { excluded.contains($0.ingredientId) }
        }.map(\.id)
        let desired = (!required.isEmpty || !requiredDishWords.isEmpty) ? catalog.recipes.filter {
            matches($0, people: 2)
        }.map(\.id) : []
        return FoodPreferenceMatch(preferredRecipeIds: desired, excludedRecipeIds: omitted, unmatchedFoods: [])
    }

    func matches(_ recipe: Recipe, people: Int) -> Bool {
        let ids = Set(recipe.ingredients.map(\.ingredientId))
        let nameWords = recipe.name.lowercased().split { !$0.isLetter }
        guard requiredDishWords.allSatisfy({ term in
            if term == "taco" { return nameWords.contains("tacos") || nameWords.last == "taco" }
            return nameWords.contains { $0.hasPrefix(term) }
        }) else { return false }
        guard ids.isDisjoint(with: excluded), required.allSatisfy({ !ids.isDisjoint(with: $0) }) else { return false }
        let details = DinnerDetails.samples[recipe.id]
        if let maxMinutes, (details?.time(for: people) ?? Int.max) > maxMinutes { return false }
        if onePan && details?.onePan != true { return false }
        if vegetables && ids.isDisjoint(with: Self.produce) { return false }
        return true
    }

    var allowsGeneration: Bool {
        !wholeWeek && dayForReplacement == nil && !restrictsIngredients && !callsForUnavailableGrocery && excluded.isEmpty && maxMinutes == nil && !budget && !pantry && !vegetables && !onePan
            && unsupported?.hasPrefix("Easy Dinners") != true && unsupported?.hasPrefix("Choose a dinner first") != true
    }
}

struct DinnerRecommendation: Identifiable {
    let recipe: Recipe
    let slots: [String]
    let estimate: Int?
    let difference: Int?
    let additionalPackages: Int
    let pantryIngredients: Int
    let sharedIngredients: Int
    var id: String { recipe.id }
}

enum DinnerDiscovery {
    enum Target: Equatable {
        case add, replace(String)
    }

    static func recommendations(for request: DinnerRequest, week: SundayWeek, target: Target,
                                catalog: Catalog = SundayPilot.catalog) throws -> [DinnerRecommendation] {
        guard week.pickup == nil, request.unsupported == nil else { return [] }
        if case .replace(let id) = target {
            guard week.slots.contains(id), week.cooked?.contains(id) != true else { return [] }
        }
        if target == .add && week.slots.count >= DinnerLimits.maxDinners { return [] }
        let base = week.slots.isEmpty ? nil : try quote(week.slots, week: week, catalog: catalog)
        let baseCost = base == nil ? 0 : base?.basket.totals.subtotalCents
        let baseLines = Dictionary(uniqueKeysWithValues: (base?.basket.lines ?? []).map { ($0.id, $0) })
        let kept: [String]
        switch target {
        case .add: kept = week.slots
        case .replace(let id): kept = week.slots.filter { $0 != id }
        }
        let reserved = kept.isEmpty ? [] : try quote(kept, week: week, catalog: catalog).basket.lines
        let reservedPantry = Dictionary(uniqueKeysWithValues: reserved.map { ($0.id, $0.pantryUsed) })
        let sharedIDs = Set(reserved.map(\.id))
        let already = Set(week.slots)
        let recent = Set(week.recentRecipes ?? [])
        let candidates = try catalog.recipes.compactMap { recipe -> DinnerRecommendation? in
            guard !already.contains(recipe.id), !week.skippedRecipes.contains(recipe.id),
                  request.matches(recipe, people: week.people) else { return nil }
            if request.favorites && !week.favorites.contains(recipe.id) { return nil }
            if request.fresh && recent.contains(recipe.id) { return nil }
            if request.family && DinnerDetails.samples[recipe.id]?.familyDinner != true && !week.favorites.contains(recipe.id) { return nil }
            let slots: [String]
            switch target {
            case .add: slots = week.slots + [recipe.id]
            case .replace(let id): slots = week.slots.map { $0 == id ? recipe.id : $0 }
            }
            let result = try quote(slots, week: week, catalog: catalog)
            let pantryCount = result.basket.lines.filter { line in
                line.pantryUsed > reservedPantry[line.id, default: 0] && recipe.ingredients.contains { $0.ingredientId == line.id }
            }.count
            if request.pantry && pantryCount == 0 { return nil }
            let estimate = result.basket.totals.subtotalCents
            let difference = baseCost.flatMap { baseline in estimate.map { $0 - baseline } }
            let packages = result.basket.purchaseLines.reduce(0) { count, line in
                count + max(0, line.packages - (baseLines[line.id]?.packages ?? 0))
            }
            let shared = recipe.ingredients.filter { $0.ingredientId != "oil" && sharedIDs.contains($0.ingredientId) }.count
            return DinnerRecommendation(recipe: recipe, slots: slots, estimate: estimate, difference: difference,
                                        additionalPackages: packages, pantryIngredients: pantryCount, sharedIngredients: shared)
        }
        func rank(_ item: DinnerRecommendation) -> [Int] {
            let id = item.id
            let estimate = item.estimate ?? Int.max
            let onBudget = item.estimate.map { $0 <= week.budgetCents } == true
            let taste = (week.tastes ?? []).filter { $0.matches(item.recipe) }.count
            let time = DinnerDetails.samples[id]?.time(for: week.people) ?? Int.max
            return [request.budget ? estimate : 0, request.pantry ? -item.pantryIngredients : 0,
                    onBudget ? 0 : 1, week.favorites.contains(id) ? 0 : 1, recent.contains(id) ? 1 : 0,
                    -taste, estimate, item.additionalPackages, -item.sharedIngredients, time]
        }
        return candidates.map { (item: $0, rank: rank($0)) }.sorted { a, b in
            a.rank == b.rank ? a.item.id < b.item.id : a.rank.lexicographicallyPrecedes(b.rank)
        }.map(\.item)
    }

    /// Glanceable ideas span cooking styles when the household hasn't asked for a particular dish.
    static func variedPreview(_ options: [DinnerRecommendation], limit: Int) -> [DinnerRecommendation] {
        var used: Set<String> = []
        let distinct = options.filter { item in
            let style = SundayPilot.traits(item.recipe).style
            let key = ["stir-fry", "rice"].contains(style) ? "rice" : style
            return used.insert(key).inserted
        }.prefix(limit)
        let selected = Set(distinct.map(\.id))
        return Array((Array(distinct) + options.filter { !selected.contains($0.id) }).prefix(limit))
    }

    static func adjustedSlots(count: Int, week: SundayWeek, catalog: Catalog = SundayPilot.catalog) throws -> [String] {
        guard week.pickup == nil, (DinnerLimits.minDinners...DinnerLimits.maxDinners).contains(count) else {
            throw ValidationError("Choose between one and seven dinners before shopping.")
        }
        let cooked = (week.cooked ?? []).intersection(week.slots)
        guard count >= cooked.count else { throw ValidationError("Keep the dinners you’ve already cooked.") }
        if count <= week.slots.count {
            let remaining = week.slots.filter { !cooked.contains($0) }.prefix(count - cooked.count)
            let retained = cooked.union(remaining)
            return week.slots.filter(retained.contains)
        }
        var working = week
        while working.slots.count < count {
            guard let option = try recommendations(for: DinnerRequest(), week: working, target: .add, catalog: catalog).first else {
                throw ValidationError("There aren’t enough additional dinners. Try a smaller week.")
            }
            working.slots = option.slots
        }
        return working.slots
    }

    static func suggestedWeek(for request: DinnerRequest, week: SundayWeek,
                              catalog: Catalog = SundayPilot.catalog) throws -> SundayMenu {
        guard week.pickup == nil, (week.cooked ?? []).isEmpty, request.unsupported == nil else {
            throw ValidationError("Start a new week to plan different dinners.")
        }
        let count = request.requestedCount ?? (week.slots.isEmpty ? week.dinners : week.slots.count)
        guard (DinnerLimits.minDinners...DinnerLimits.maxDinners).contains(count) else {
            throw ValidationError("Plan between one and seven dinners.")
        }
        var available = catalog.recipes.filter { recipe in
            !week.skippedRecipes.contains(recipe.id) && request.matches(recipe, people: week.people)
                && (!request.favorites || week.favorites.contains(recipe.id))
                && (!request.family || DinnerDetails.samples[recipe.id]?.familyDinner == true || week.favorites.contains(recipe.id))
        }
        if request.fresh {
            let recent = Set(week.slots + (week.recentRecipes ?? []))
            let different = available.filter { !recent.contains($0.id) }
            guard different.count >= count else {
                throw ValidationError("Only \(different.count) different dinners match. Try fewer dinners or a broader request.")
            }
            available = different
        }
        guard available.count >= count else {
            throw ValidationError("Only \(available.count) dinners match. Try fewer dinners or a broader request.")
        }

        let subset = Catalog(ingredients: catalog.ingredients, recipes: available)
        let desired = request.pantry ? Set(available.filter { recipe in
            recipe.ingredients.contains { $0.ingredientId != "oil" && week.pantry[$0.ingredientId, default: 0] > 0 }
        }.map(\.id)) : []
        let previous = Set(week.recentRecipes ?? [])
        let planned = try SundayPilot.plan(people: week.people, dinners: count,
                                           budgetCents: week.budgetCents, pantry: week.pantry,
                                           favorites: week.favorites, tastes: week.tastes ?? [], requested: desired,
                                           recent: previous, preferLowerCost: request.budget, catalog: subset)
        return try quote(planned.slots, week: week, catalog: catalog)
    }

    static func quote(_ slots: [String], week: SundayWeek, catalog: Catalog = SundayPilot.catalog) throws -> SundayMenu {
        try SundayPilot.quote(slots: slots, people: week.people, budgetCents: week.budgetCents, pantry: week.pantry, catalog: catalog)
    }
}
