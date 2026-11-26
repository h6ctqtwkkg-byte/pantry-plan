import XCTest
@testable import PantryPlan

final class AfterShoppingTests: XCTestCase {
    func testDifferentSizePackagesAddOnlyConfirmedStockAndKeepTheOriginalList() throws {
        var week = SundayWeek()
        try week.choose(["fajitas", "burrito-bowls"])
        let original = try XCTUnwrap(week.groceryMenu()?.basket)
        let cheese = try XCTUnwrap(original.purchaseLines.first { $0.id == "cheese" })
        let counts = Dictionary(uniqueKeysWithValues: original.purchaseLines.map { ($0.id, $0.id == "cheese" ? 0 : $0.packages) })
        let substitute = cheese.packageQty / 2
        try week.confirmPickup(counts, substituteAmounts: [cheese.id: substitute])
        XCTAssertEqual(try week.pickup?.stock(for: week)[cheese.id], substitute)
        XCTAssertEqual(try week.groceryMenu()?.basket, original)
        let confirmed = week.pickup
        XCTAssertThrowsError(try week.confirmPickup(counts, substituteAmounts: ["unknown": 1]))
        XCTAssertThrowsError(try week.confirmPickup(allPackages(week), substituteAmounts: [cheese.id: substitute]))
        XCTAssertEqual(week.pickup, confirmed)
    }

    private let ids = ["fajitas", "burrito-bowls", "fried-rice"]

    private func starter() throws -> SundayWeek {
        var week = SundayWeek()
        try week.choose(ids)
        week.pantry = ["rice": 370, "oil": 60]
        return week
    }

    private func allPackages(_ week: SundayWeek) throws -> [String: Int] {
        let menu = try XCTUnwrap(week.groceryMenu())
        return Dictionary(uniqueKeysWithValues: menu.basket.purchaseLines.map { ($0.id, $0.packages) })
    }

    func testPickupIsExplicitAndOriginalCartSurvivesRepeatedSwapsAndReload() throws {
        var week = try starter()
        XCTAssertTrue(try week.afterShoppingOptions(replacing: ids[2]).isEmpty)
        let basket = try XCTUnwrap(week.groceryMenu())
        try week.confirmPickup(allPackages(week))
        week.cooked = [ids[0]]
        let options = try week.afterShoppingOptions(replacing: ids[2])
        let swap = try XCTUnwrap(options.first { $0.id == "quesadillas" && $0.otherChange == nil })
        try week.applyAfterShopping(swap, replacing: ids[2])
        week = try JSONDecoder().decode(SundayWeek.self, from: JSONEncoder().encode(week))
        XCTAssertEqual(week.slots, [ids[0], ids[1], "quesadillas"])
        XCTAssertEqual(week.cooked, [ids[0]])
        XCTAssertEqual(try week.groceryMenu(), basket)
        let back = try XCTUnwrap(week.afterShoppingOptions(replacing: "quesadillas").first { $0.id == self.ids[2] })
        try week.applyAfterShopping(back, replacing: "quesadillas")
        XCTAssertEqual(try week.groceryMenu(), basket)
        XCTAssertNil(week.nextWeek(after: basket).pickup)
    }

    func testMissingGroceriesAreNeverCreditedAndInvalidEditsAreAtomic() throws {
        var week = try starter()
        var counts = try allPackages(week)
        counts["cheese"] = 0
        try week.confirmPickup(counts)
        let previous = week
        XCTAssertFalse(try week.afterShoppingOptions(replacing: ids[2]).contains { $0.id == "quesadillas" })
        counts["cheese"] = Int.max
        XCTAssertThrowsError(try week.confirmPickup(counts))
        XCTAssertEqual(week, previous)
        let stale = AfterShoppingOption(dinner: SundayPilot.sampleCatalog.recipes.first { $0.id == "quesadillas" }!,
                                        otherChange: nil, slots: [ids[0], ids[1], "quesadillas"])
        XCTAssertThrowsError(try week.applyAfterShopping(stale, replacing: ids[2]))
        XCTAssertEqual(week, previous)
    }

    func testSecondChangeIsDisclosedAndCannotSpendCookedPortions() throws {
        func eggs(_ id: String, _ count: Int) -> Recipe {
            Recipe(id: id, name: id, servings: 2, ingredients: [.init(ingredientId: "eggs", qty: count)])
        }
        let planned = [eggs("tonight", 3), eggs("later", 5), eggs("made", 4)]
        let catalog = Catalog(ingredients: SundayPilot.sampleCatalog.ingredients, recipes: planned + [eggs("omelet", 6), eggs("toast", 2)])
        var week = SundayWeek()
        week.slots = planned.map(\.id)
        week.cooked = ["made"]
        week.pickup = WeekPickup(recipes: planned, received: ["eggs": 1])
        let options = try week.afterShoppingOptions(replacing: "tonight", catalog: catalog)
        XCTAssertEqual(options.first?.id, "toast")
        let pair = try XCTUnwrap(options.first { $0.id == "omelet" })
        XCTAssertEqual(pair.slots, ["omelet", "toast", "made"])
        XCTAssertTrue(pair.otherChange?.contains("later to toast") == true)
        week.excluded = ["toast"]
        XCTAssertTrue(try week.afterShoppingOptions(replacing: "tonight", catalog: catalog).isEmpty)
        XCTAssertTrue(try week.afterShoppingOptions(replacing: "made", catalog: catalog).isEmpty)
    }
}

extension AfterShoppingTests {
    func testPickupKeepsTheAmountsForCookedHouseholdDinnersAfterAnEdit() throws {
        let original = HouseholdDinner(id: "mine-egg-test", name: "Family eggs", servings: 2,
                                       items: [.init(ingredientId: "eggs", quarters: 4)], steps: ["Scramble until firm."])
        let previous = SundayPilot.householdDinners
        defer { SundayPilot.householdDinners = previous }
        SundayPilot.householdDinners = [original]
        var week = SundayWeek()
        try week.choose([original.id, "egg-cheese-sandwiches"])
        try week.confirmPickup(allPackages(week))
        week.cooked = [original.id]

        var edited = original
        edited.items[0].quarters = 1
        SundayPilot.householdDinners = [edited]
        let reopened = try JSONDecoder().decode(SundayWeek.self, from: JSONEncoder().encode(week))
        XCTAssertEqual(reopened.recipe(for: original.id), original.recipe())
        XCTAssertEqual(try reopened.stockForDinner("egg-cheese-sandwiches")["eggs"], 12)
        XCTAssertFalse(try reopened.afterShoppingOptions(replacing: "egg-cheese-sandwiches").contains { $0.id == original.id })
    }

    func testMissingStockAppearsAsPackagesWithoutChangingTheWeek() throws {
        var week = try starter()
        var counts = try allPackages(week)
        counts["cheese"] = 0
        try week.confirmPickup(counts)
        let before = week
        XCTAssertTrue(try week.missingForDinner("fajitas").contains { $0.id == "cheese" && $0.packages == 1 })
        let suggestions = try week.afterShoppingShortfalls(replacing: "fried-rice")
        XCTAssertFalse(suggestions.isEmpty)
        XCTAssertTrue(suggestions.allSatisfy { !$0.groceries.isEmpty })
        XCTAssertEqual(week, before)
    }
}
