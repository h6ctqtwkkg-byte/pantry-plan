import Foundation

/// The original shopping list stays available even if a household recipe is later edited.
struct WeekPickup: Codable, Equatable {
    var recipes: [Recipe]
    var received: [String: Int]
    /// Optional for compatibility with pickups written before planned servings were frozen.
    var activeRecipes: [Recipe]?
    /// The same ingredient from different-size packages, in the catalog's units.
    var substituteAmounts: [String: Int]?

    func recipe(_ id: String) -> Recipe? {
        activeRecipes?.first { $0.id == id } ?? recipes.first { $0.id == id }
    }

    func reserving(_ slots: [String], catalog: Catalog) throws -> [Recipe] {
        let available = Dictionary(uniqueKeysWithValues: catalog.recipes.map { ($0.id, $0) })
        return try slots.map { id in
            guard let recipe = recipe(id) ?? available[id] else {
                throw ValidationError("One of this week’s dinners is unavailable.")
            }
            return recipe
        }
    }

    func shoppingMenu(for week: SundayWeek) throws -> SundayMenu {
        let catalog = Catalog(ingredients: SundayPilot.sampleCatalog.ingredients, recipes: recipes)
        return try SundayPilot.quote(slots: recipes.map(\.id), people: week.people, budgetCents: week.budgetCents,
                                     pantry: week.pantry, catalog: catalog)
    }

    func stock(for week: SundayWeek) throws -> [String: Int] {
        let basket = try shoppingMenu(for: week).basket
        var stock = week.pantry
        var ids = Set(received.keys)
        var substitutes = substituteAmounts ?? [:]
        for line in basket.purchaseLines {
            ids.remove(line.id)
            let count = received[line.id] ?? 0
            guard (0...line.packages).contains(count) else { throw ValidationError("Check the packages you received.") }
            let substitute = substitutes.removeValue(forKey: line.id) ?? 0
            try assertWholeNumber(substitute, line.name)
            guard substitute == 0 || count < line.packages else {
                throw ValidationError("Reduce the matching pack count for \(line.name) before adding a different size.")
            }
            let available = stock[line.id, default: 0] + count * line.packageQty + substitute
            try assertWholeNumber(available, line.name)
            stock[line.id] = available
        }
        guard ids.isEmpty, substitutes.isEmpty else { throw ValidationError("Check the groceries in this pickup.") }
        return stock
    }
}

struct AfterShoppingOption: Identifiable {
    let dinner: Recipe
    let otherChange: String?
    let slots: [String]
    var usesFromStock: [String] = []
    var id: String { dinner.id }
}

struct AfterShoppingShortfall: Identifiable {
    let recipe: Recipe
    let groceries: [BasketLine]
    var id: String { recipe.id }
}

extension SundayWeek {
    func recipe(for id: String, catalog: Catalog = SundayPilot.catalog) -> Recipe? {
        pickup?.recipe(id) ?? catalog.recipes.first { $0.id == id }
    }

    private func pickupCatalog(_ base: Catalog) -> Catalog {
        guard let pickup else { return base }
        let snapshots = (pickup.activeRecipes ?? []) + pickup.recipes
        let frozen = Dictionary(snapshots.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let existing = Set(base.recipes.map(\.id))
        let extra = frozen.keys.sorted().filter { !existing.contains($0) }.compactMap { frozen[$0] }
        return Catalog(ingredients: base.ingredients, recipes: base.recipes.map { frozen[$0.id] ?? $0 } + extra)
    }

    /// Counts refer to packages at pickup, before any of this week's dinners were cooked.
    mutating func confirmPickup(_ counts: [String: Int], substituteAmounts: [String: Int] = [:]) throws {
        let catalog = SundayPilot.catalog
        let active: [Recipe]
        if let pickup { active = try pickup.reserving(slots, catalog: catalog) }
        else {
            active = try slots.map { id in
                guard let recipe = recipe(for: id, catalog: catalog) else { throw ValidationError("This dinner is no longer available.") }
                return recipe
            }
        }
        let original = pickup?.recipes ?? active.filter { keptSlots.contains($0.id) }
        let updated = WeekPickup(recipes: original, received: counts, activeRecipes: active,
                                 substituteAmounts: substituteAmounts.isEmpty ? nil : substituteAmounts)
        _ = try updated.stock(for: self)
        pickup = updated
    }

    func afterShoppingOptions(replacing target: String, catalog base: Catalog = SundayPilot.catalog) throws -> [AfterShoppingOption] {
        guard let pickup, let targetIndex = slots.firstIndex(of: target), cooked?.contains(target) != true else { return [] }
        let stock = try pickup.stock(for: self)
        let catalog = pickupCatalog(base)
        let scorer = try SundayPilot.FastScorer(catalog: catalog, people: people, pantry: stock)
        guard slots.allSatisfy({ scorer.recipeIndex[$0] != nil }) else { throw ValidationError("Check this week’s dinners.") }
        func fits(_ ids: [String]) -> Bool { scorer.score(slots: ids, budgetCents: 0).packages == 0 }
        let reserved = slots.filter { cooked?.contains($0) == true }
        let choices = catalog.recipes.filter { !slots.contains($0.id) && !skippedRecipes.contains($0.id) }
            .sorted { a, b in
                if favorites.contains(a.id) != favorites.contains(b.id) { return favorites.contains(a.id) }
                return a.name.localizedCaseInsensitiveCompare(b.name) == .orderedAscending
            }
        let originalDinner = catalog.recipes.first { $0.id == target && !skippedRecipes.contains(target) }
        let alternatives = choices + [originalDinner].compactMap { $0 }
        var direct: [AfterShoppingOption] = []
        var paired: [AfterShoppingOption] = []
        for dinner in choices where fits(reserved + [dinner.id]) {
            var revised = slots
            revised[targetIndex] = dinner.id
            if fits(revised) {
                let uses = dinner.ingredients.compactMap { item -> String? in
                    guard LessWaste.shortLived.contains(item.ingredientId) else { return nil }
                    return catalog.ingredients.first { $0.id == item.ingredientId }?.name.lowercased()
                }
                direct.append(.init(dinner: dinner, otherChange: nil, slots: revised, usesFromStock: uses))
                continue
            }
            // Prefer changing just one other uncooked meal. Keep cooked portions in every stock check.
            otherDinners: for index in slots.indices where index != targetIndex && cooked?.contains(slots[index]) != true {
                let original = slots[index]
                var pair = revised
                for replacement in alternatives where replacement.id != dinner.id {
                    pair[index] = replacement.id
                    guard fits(pair) else { continue }
                    let name = catalog.recipes.first { $0.id == original }?.name ?? original
                    let detail = "Also change dinner \(index + 1) from \(name) to \(replacement.name)."
                    paired.append(.init(dinner: dinner, otherChange: detail, slots: pair))
                    break otherDinners
                }
            }
        }
        return direct + paired
    }

    /// What is still free after holding enough for every other dinner, including cooked portions.
    func stockForDinner(_ target: String, catalog base: Catalog = SundayPilot.catalog) throws -> [String: Int] {
        guard let pickup, slots.contains(target), cooked?.contains(target) != true else { return [:] }
        var stock = try pickup.stock(for: self)
        let reserved = slots.filter { $0 != target }
        guard !reserved.isEmpty else { return stock.filter { $0.value > 0 } }
        let basket = try SundayPilot.quote(slots: reserved, people: people, budgetCents: budgetCents,
                                           pantry: stock, catalog: pickupCatalog(base)).basket
        for item in basket.lines { stock[item.id] = item.pantryRemaining }
        return stock.filter { $0.value > 0 }
    }

    /// A separate display of ingredients that block the current dinner while all others stay reserved.
    func missingForDinner(_ target: String, catalog base: Catalog = SundayPilot.catalog) throws -> [BasketLine] {
        guard pickup != nil, let recipe = recipe(for: target, catalog: base), cooked?.contains(target) != true else { return [] }
        let available = try stockForDinner(target, catalog: base)
        return try SundayPilot.quote(slots: [recipe.id], people: people, budgetCents: budgetCents,
                                     pantry: available, catalog: pickupCatalog(base)).basket.purchaseLines
    }

    /// These are informational. A shortage never turns into an automatic change to the current week.
    func afterShoppingShortfalls(replacing target: String, catalog base: Catalog = SundayPilot.catalog) throws -> [AfterShoppingShortfall] {
        guard let pickup, let index = slots.firstIndex(of: target), cooked?.contains(target) != true else { return [] }
        let catalog = pickupCatalog(base)
        let stock = try pickup.stock(for: self)
        return try catalog.recipes.filter { !slots.contains($0.id) && !skippedRecipes.contains($0.id) }.compactMap { recipe in
            var revised = slots
            revised[index] = recipe.id
            let basket = try SundayPilot.quote(slots: revised, people: people, budgetCents: budgetCents,
                                               pantry: stock, catalog: catalog).basket
            return basket.purchaseLines.isEmpty ? nil : AfterShoppingShortfall(recipe: recipe, groceries: basket.purchaseLines)
        }.sorted { a, b in
            if a.groceries.count != b.groceries.count { return a.groceries.count < b.groceries.count }
            return a.recipe.name < b.recipe.name
        }
    }

    mutating func applyAfterShopping(_ option: AfterShoppingOption, replacing target: String) throws {
        guard var pickup, let index = slots.firstIndex(of: target), cooked?.contains(target) != true,
              option.slots.count == slots.count, option.slots[index] == option.dinner.id,
              Set(option.slots).count == slots.count else { throw ValidationError("This week changed. Choose a dinner again.") }
        let changes = zip(slots, option.slots).filter { $0 != $1 }
        guard (1...2).contains(changes.count),
              changes.allSatisfy({ cooked?.contains($0.0) != true && !skippedRecipes.contains($0.1) }) else {
            throw ValidationError("This week changed. Choose a dinner again.")
        }
        let catalog = pickupCatalog(SundayPilot.catalog)
        let stock = try pickup.stock(for: self)
        let result = try SundayPilot.quote(slots: option.slots, people: people, budgetCents: budgetCents,
                                           pantry: stock, catalog: catalog)
        guard result.basket.purchaseLines.isEmpty else { throw ValidationError("These dinners need more food than you confirmed.") }
        pickup.activeRecipes = try pickup.reserving(option.slots, catalog: catalog)
        applySwap(option.slots)
        self.pickup = pickup
        dinnersConfirmed = true
    }
}
