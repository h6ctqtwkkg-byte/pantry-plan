import XCTest
@testable import PantryPlan

/// The agreed acceptance cases from the web engine (test/engine.test.js), ported.
final class EngineTests: XCTestCase {
    func testCase1_PackagesRoundUp() throws {
        let cat = Catalog(ingredients: [ing("turkey", .g, 454, 499)], recipes: [rec("r", 4, [("turkey", 600)])])
        let l = try computeBasket(cat, input(["r"])).line("turkey")
        XCTAssertEqual(l.packages, 2); XCTAssertEqual(l.lineTotalCents, 998); XCTAssertEqual(l.purchasedLeftover, 308)
    }

    func testCase2_PantrySubtractedBeforeRounding() throws {
        let cat = Catalog(ingredients: [ing("eggs", .count, 12, 249)], recipes: [rec("r", 4, [("eggs", 14)])])
        let l = try computeBasket(cat, input(pantry: ["eggs": 12], ["r"])).line("eggs")
        XCTAssertEqual(l.pantryUsed, 12); XCTAssertEqual(l.toBuy, 2); XCTAssertEqual(l.packages, 1); XCTAssertEqual(l.purchasedLeftover, 10)
    }

    func testCase3_SharedIngredientsAggregateFirst() throws {
        let cat = Catalog(ingredients: [ing("cheese", .g, 454, 429)], recipes: [rec("a", 4, [("cheese", 200)]), rec("b", 4, [("cheese", 200)])])
        let b = try computeBasket(cat, input(["a", "b"]))
        XCTAssertEqual(b.line("cheese").packages, 1); XCTAssertEqual(b.totals.subtotalCents, 429)
    }

    func testCase4_OverBudgetExactOverrunNoMealsDropped() throws {
        let items: [(String, IngredientUnit, Int, Int, Int)] = [
            ("blackbeans", .count, 1, 89, 3), ("kidney", .count, 1, 89, 2), ("tomatoes", .count, 1, 99, 2),
            ("salsa", .g, 454, 249, 340), ("cheese", .g, 454, 429, 284), ("onions", .count, 3, 299, 2),
            ("turkey", .g, 454, 499, 908), ("seasoning", .count, 1, 129, 1), ("veg", .g, 340, 129, 340),
            ("edamame", .g, 340, 249, 340), ("soy", .ml, 296, 199, 90), ("yogurt", .g, 907, 479, 1814)]
        let cat = Catalog(ingredients: items.map { ing($0.0, $0.1, $0.2, $0.3) }, recipes: [
            rec("bowls", 6, items[0..<6].map { ($0.0, $0.4) }), rec("chili", 8, items[6..<9].map { ($0.0, $0.4) }),
            rec("rice", 4, items[9...].map { ($0.0, $0.4) })])
        let b = try computeBasket(cat, input(budget: 4000, ["bowls", "chili", "rice"]))
        XCTAssertEqual(b.totals.subtotalCents, 4282)
        XCTAssertEqual(b.budget.status, .over); XCTAssertEqual(b.budget.overByCents, 282)
        XCTAssertEqual(b.meals.map(\.id), ["bowls", "chili", "rice"]); XCTAssertEqual(b.purchaseLines.count, 12)
        XCTAssertEqual(formatCents(282), "$2.82")
    }

    func testCase5_MissingPriceVerdicts() throws {
        let cat = Catalog(ingredients: [ing("turkey", .g, 454, 499), ing("spice", .count, 1, nil)],
                          recipes: [rec("one", 4, [("turkey", 454), ("spice", 1)]), rec("two", 4, [("turkey", 908), ("spice", 1)])])
        let unknown = try computeBasket(cat, input(budget: 1000, ["one"]))
        XCTAssertEqual(unknown.budget.status, .unknown); XCTAssertNil(unknown.totals.subtotalCents)
        XCTAssertEqual(unknown.totals.knownSubtotalCents, 499); XCTAssertEqual(unknown.totals.missingPriceIngredients, ["spice"])
        XCTAssertNil(unknown.line("spice").lineTotalCents)
        let atLeast = try computeBasket(cat, input(budget: 900, ["two"]))
        XCTAssertEqual(atLeast.budget.status, .overAtLeast); XCTAssertEqual(atLeast.budget.overByCents, 98)
        XCTAssertEqual(try computeBasket(cat, input(budget: 499, ["one"])).budget.status, .unknown)
        let covered = try computeBasket(cat, input(budget: 1000, pantry: ["spice": 1], ["one"]))
        XCTAssertEqual(covered.budget.status, .within); XCTAssertEqual(covered.budget.remainingCents, 501)
    }

    func testCase7_CoverageAgainstSelectedGoal() throws {
        let cat = Catalog(ingredients: [ing("x", .g, 100, 100)], recipes: [rec("mains", 18, [("x", 10)]), rec("bk", 8, [("x", 10)])])
        let b = try computeBasket(cat, input(adults: 2, meals: 21, ["mains", "bk"]))
        XCTAssertEqual(b.coverage, Coverage(goalServings: 42, plannedServings: 26, shortfallServings: 16, meetsSelectedGoal: false))
    }

    func testCase8_PurchasedCostSplitIsExact() throws {
        let cat = Catalog(ingredients: [ing("cheese", .g, 16, 429)], recipes: [rec("r", 4, [("cheese", 10)])])
        let l = try computeBasket(cat, input(["r"])).line("cheese")
        XCTAssertEqual(l.purchasedCostUsedCents, 268); XCTAssertEqual(l.purchasedValueLeftCents, 161)
    }

    func testPantryNotDoubleUsedAndNeverValued() throws {
        let cat = Catalog(ingredients: [ing("eggs", .count, 12, 249), ing("rice", .g, 907, 199)],
                          recipes: [rec("a", 4, [("eggs", 8), ("rice", 300)]), rec("b", 2, [("eggs", 8)])])
        let b = try computeBasket(cat, input(pantry: ["eggs": 12, "rice": 1000], ["a", "b"]))
        XCTAssertEqual(b.line("eggs").toBuy, 4); XCTAssertEqual(b.line("eggs").packages, 1)
        XCTAssertEqual(b.line("rice").purchasedCostUsedCents, 0)
        XCTAssertEqual(b.totals.purchasedCostUsedCents + b.totals.purchasedValueLeftCents, b.totals.subtotalCents)
    }

    func testHalfCentRoundsUp() throws {
        let cat = Catalog(ingredients: [ing("x", .g, 2, 1)], recipes: [rec("r", 1, [("x", 1)])])
        XCTAssertEqual(try computeBasket(cat, input(["r"])).line("x").purchasedCostUsedCents, 1)
    }

    func testRejectsInvalidInput() {
        let cat = Catalog(ingredients: [ing("x", .g, 454, 499)], recipes: [rec("r", 1, [("x", 1)])])
        XCTAssertThrowsError(try computeBasket(cat, input(pantry: ["x": -1], ["r"])))
        XCTAssertThrowsError(try computeBasket(cat, input(pantry: ["nope": 1], ["r"])))
        XCTAssertThrowsError(try computeBasket(cat, input(adults: 0, ["r"])))
        XCTAssertThrowsError(try computeBasket(cat, input(budget: -1, ["r"])))
        XCTAssertThrowsError(try computeBasket(cat, input(["r", "r"])))
        XCTAssertThrowsError(try computeBasket(cat, input(["missing"])))
        XCTAssertThrowsError(try indexCatalog(Catalog(ingredients: [ing("x", .g, 0, 1)], recipes: [])))
        XCTAssertThrowsError(try indexCatalog(Catalog(ingredients: [ing("x", .g, 1, -1)], recipes: [])))
    }

    func testParsingIsStrict() throws {
        XCTAssertEqual(try parseMoneyToCents("85"), 8500)
        XCTAssertEqual(try parseMoneyToCents(" $85.5 "), 8550)
        XCTAssertEqual(try parseMoneyToCents("0.29"), 29)
        for s in ["", "-5", "12.345", "abc", "1e3", "1,000", ".5", "5."] {
            XCTAssertThrowsError(try parseMoneyToCents(s), s)
        }
        XCTAssertEqual(try parseWholeQuantity("1000"), 1000)
        for s in ["1.5", "1.", ".5", "-3", "abc", "", "1e3", "12 g"] {
            XCTAssertThrowsError(try parseWholeQuantity(s), s)
        }
        XCTAssertEqual(formatCents(-282), "-$2.82")
        XCTAssertEqual(formatCents(5), "$0.05")
    }
}
