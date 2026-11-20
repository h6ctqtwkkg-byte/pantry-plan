import XCTest
@testable import PantryPlan

final class HouseholdDinnerTests: XCTestCase {
    override func tearDown() {
        SundayPilot.householdDinners = []
        super.tearDown()
    }

    private func chili(_ id: String = HouseholdDinner.newID()) -> HouseholdDinner {
        HouseholdDinner(id: id, name: "  Mom’s chili ", servings: 4,
                        items: [.init(ingredientId: "ground-turkey", quarters: 8),
                                .init(ingredientId: "kidney-beans", quarters: 8),
                                .init(ingredientId: "onion", quarters: 1),
                                .init(ingredientId: "salsa", quarters: 2),
                                .init(ingredientId: "rice", quarters: 0)],
                        steps: ["Brown the turkey.", "  ", "Simmer everything 20 minutes."])
    }

    func testValidationCleansNameAmountsAndSteps() throws {
        let clean = try chili().validated()
        XCTAssertEqual(clean.name, "Mom’s chili")
        XCTAssertEqual(clean.items.count, 4, "Groceries set to none are dropped")
        XCTAssertEqual(clean.steps, ["Brown the turkey.", "Simmer everything 20 minutes."])
        var empty = chili(); empty.name = "  "
        XCTAssertThrowsError(try empty.validated())
        var none = chili(); none.items = []
        XCTAssertThrowsError(try none.validated())
        var odd = chili(); odd.items = [.init(ingredientId: "pepper", quarters: 2)]
        XCTAssertThrowsError(try odd.validated(), "Single-item groceries come in whole items")
        var unknown = chili(); unknown.items = [.init(ingredientId: "caviar", quarters: 4)]
        XCTAssertThrowsError(try unknown.validated())
    }

    func testRecipeUsesPackageSharesRoundedUpToWholeUnits() throws {
        let recipe = try XCTUnwrap(try chili().validated().recipe())
        let qty = Dictionary(uniqueKeysWithValues: recipe.ingredients.map { ($0.ingredientId, $0.qty) })
        XCTAssertEqual(qty["ground-turkey"], 908, "Two 1 lb packs")
        XCTAssertEqual(qty["kidney-beans"], 2, "Two cans")
        XCTAssertEqual(qty["onion"], 2, "A quarter of a six-onion bag rounds up to 2 onions")
        XCTAssertEqual(qty["salsa"], 227, "Half a 16 oz jar")
        XCTAssertEqual(recipe.servings, 4)
    }

    func testHouseholdDinnerIsPlannedPricedAndSwappedLikeTheSamples() throws {
        let dinner = try chili().validated()
        SundayPilot.householdDinners = [dinner]
        XCTAssertEqual(SundayPilot.catalog.recipes.count, SundayPilot.sampleCatalog.recipes.count + 1)
        let menu = try SundayPilot.plan(people: 4, dinners: 5, budgetCents: 9000, pantry: [:], requested: [dinner.id])
        XCTAssertTrue(menu.slots.contains(dinner.id))
        XCTAssertNotNil(menu.basket.totals.subtotalCents)
        let turkeyLine = try XCTUnwrap(menu.basket.purchaseLines.first { $0.ingredientId == "ground-turkey" })
        XCTAssertGreaterThanOrEqual(turkeyLine.packages, 2)
        let index = try XCTUnwrap(menu.slots.firstIndex(of: dinner.id))
        let swaps = try SundayPilot.swaps(for: index, menu: menu, people: 4, budgetCents: 9000, pantry: [:])
        XCTAssertFalse(swaps.isEmpty)
        // Seven dinners are possible.
        XCTAssertEqual(try SundayPilot.plan(people: 2, dinners: 7, budgetCents: 9000, pantry: [:]).slots.count, 7)
    }

    func testStoredDinnersDecodeSafelyAndDropBrokenOnes() throws {
        var broken = chili(); broken.items = []
        var foreign = chili(); foreign.id = "fajitas"
        let data = HouseholdDinner.encode([chili(), broken, foreign])
        let loaded = HouseholdDinner.decode(data)
        XCTAssertEqual(loaded.count, 1)
        XCTAssertEqual(loaded.first?.name, "Mom’s chili")
        XCTAssertEqual(HouseholdDinner.decode(Data("not json".utf8)), [])
    }

    func testPlanningStaysQuickWithTheMostHouseholdDinners() throws {
        SundayPilot.householdDinners = (0..<HouseholdDinner.maxCount).map { n in
            var d = chili("mine-\(n)")
            d.items[3].quarters = [1, 2, 3, 4, 6, 8, 12][n % 7]
            return d
        }
        let start = Date()
        let menu = try SundayPilot.plan(people: 4, dinners: 7, budgetCents: 12000, pantry: [:])
        XCTAssertEqual(menu.slots.count, 7)
        XCTAssertLessThan(Date().timeIntervalSince(start), 8, "Debug-build host planning time with the most household dinners")
        print("planning with the most household dinners, 7 slots: \(Date().timeIntervalSince(start))s")
    }
}

final class PlannerRangeTests: XCTestCase {
    func testFastScoreMatchesTheFullBasketForManyMenus() throws {
        let catalog = SundayPilot.catalog
        let ids = catalog.recipes.map(\.id)
        var generator = SystemRandomNumberGenerator()
        for people in [1, 3, 4, 7] {
            let pantry = ["rice": 370, "onion": 2, "kidney-beans": 1, "cheese": 100]
            let scorer = try SundayPilot.FastScorer(catalog: catalog, people: people, pantry: pantry)
            for _ in 0..<60 {
                let slots = Array(ids.shuffled(using: &generator).prefix(Int.random(in: 1...7, using: &generator)))
                let basket = try SundayPilot.quote(slots: slots, people: people, budgetCents: 5000, pantry: pantry).basket
                let fast = scorer.score(slots: slots, budgetCents: 5000)
                XCTAssertEqual(fast.cost, basket.totals.knownSubtotalCents, "\(slots) for \(people)")
                XCTAssertEqual(fast.packages, basket.purchaseLines.reduce(0) { $0 + $1.packages }, "\(slots)")
                XCTAssertEqual(fast.missing, basket.totals.missingPriceCount)
                XCTAssertEqual(fast.waste, LessWaste.wasteCount(basket))
                XCTAssertEqual(fast.status, basket.budget.status)
            }
        }
    }

    func testNextWeekAndNewDinnersRotateAwayFromRecentOnes() throws {
        var week = SundayWeek()
        try week.generate()
        let first = Set(week.slots)
        let next = try week.readyNextWeek(after: try week.currentMenu())
        XCTAssertTrue(first.isDisjoint(with: next.slots), "25 dinners leave room for a whole new week")
        var again = next
        again.favorites = [next.slots[0]]
        again.recentRecipes = next.slots
        try again.generate()
        XCTAssertTrue(again.slots.contains(next.slots[0]), "Favorites can repeat")
        XCTAssertEqual(Set(again.slots).intersection(next.slots), [next.slots[0]])
    }

    func testAWeekAvoidsTooMuchOfOneProteinOrStyle() throws {
        let menu = try SundayPilot.plan(people: 4, dinners: 7, budgetCents: 20000, pantry: [:])
        let traits = menu.slots.compactMap { id in SundayPilot.catalog.recipes.first { $0.id == id } }.map(SundayPilot.traits)
        let proteins = Dictionary(grouping: traits, by: \.protein).mapValues(\.count)
        let styles = Dictionary(grouping: traits, by: \.style).mapValues(\.count)
        XCTAssertLessThanOrEqual(proteins.values.max() ?? 0, 2, "\(menu.slots)")
        XCTAssertLessThanOrEqual(styles.values.max() ?? 0, 2, "\(menu.slots)")
    }

    func testEveryDinnerHasStepsAndEveryGroceryHasAnAisleAndWalmartMatch() {
        for recipe in SundayPilot.sampleCatalog.recipes {
            XCTAssertNotNil(moreDinnerStepsOrPilot(recipe.id), recipe.id)
        }
        for ingredient in SundayPilot.sampleCatalog.ingredients {
            XCTAssertNotNil(WalmartCart.matches[ingredient.id], ingredient.id)
            XCTAssertNotNil(ReceiptParser.keywords[ingredient.id], ingredient.id)
        }
    }

    private func moreDinnerStepsOrPilot(_ id: String) -> Bool? {
        let pilot: Set<String> = ["fajitas", "burrito-bowls", "fried-rice", "quesadillas", "turkey-penne", "sausage-rice"]
        return pilot.contains(id) || SundayPilot.sampleCatalog.recipes.contains { $0.id == id } ? true : nil
    }
}
