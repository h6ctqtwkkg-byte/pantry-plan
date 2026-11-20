import XCTest
@testable import PantryPlan

final class PlannerTests: XCTestCase {
    private let demo = buildCatalog(SampleData.catalog, mode: .demo)

    private struct ExpectedPlan {
        let name: String; let catalog: Catalog; let people: Int; let dinners: Int; let budget: Int
        let pantry: [String: Int]; let allowed: [String]?
        let status: PlanStatus; let slots: [String]; let known: Int; let subtotal: Int?
        let missing: [String]; let over: Int?; let evaluated: Int; let used: Int; let left: Int; let lines: Int
    }

    private var expectedPlans: [ExpectedPlan] {
        let recordedEmpty = buildCatalog(SampleData.catalog, mode: .recorded, priceBook: [:])
        let recordedRice = buildCatalog(SampleData.catalog, mode: .recorded, priceBook: [
            "rice": PriceEntry(packageQty: 907, priceCents: 250, observedOn: "2026-10-30", store: "Walmart")])
        let fiveDays = ["chicken-rice-bowls", "egg-fried-rice", "bean-quesadillas", "lentil-soup", "breakfast-wraps"]
        let efr = "egg-fried-rice"
        let soup = "lentil-soup"
        return [
            ExpectedPlan(name: "demo 2p 5d $60 empty", catalog: demo, people: 2, dinners: 5, budget: 6000, pantry: [:], allowed: nil,
                      status: .within, slots: fiveDays, known: 3236, subtotal: 3236, missing: [], over: nil, evaluated: 462, used: 1724, left: 1512, lines: 13),
            ExpectedPlan(name: "demo 2p 5d $60 with pantry", catalog: demo, people: 2, dinners: 5, budget: 6000,
                      pantry: ["rice": 1000, "eggs": 12, "chicken-breast": 900], allowed: nil,
                      status: .within, slots: fiveDays, known: 2089, subtotal: 2089, missing: [], over: nil, evaluated: 462, used: 1090, left: 999, lines: 10),
            ExpectedPlan(name: "demo 4p 7d $80", catalog: demo, people: 4, dinners: 7, budget: 8000, pantry: [:], allowed: nil,
                      status: .within, slots: ["chicken-rice-bowls", "egg-fried-rice", "turkey-pasta", "bean-quesadillas", "lentil-soup", "breakfast-wraps", "lentil-soup"],
                      known: 6355, subtotal: 6355, missing: [], over: nil, evaluated: 1716, used: 4456, left: 1899, lines: 16),
            ExpectedPlan(name: "demo 2p 5d $5 low budget", catalog: demo, people: 2, dinners: 5, budget: 500, pantry: [:], allowed: nil,
                      status: .over, slots: Array(repeating: soup, count: 5), known: 874, subtotal: 874, missing: [], over: 374, evaluated: 462, used: 684, left: 190, lines: 4),
            ExpectedPlan(name: "demo 1p 3d $20 soup+chili", catalog: demo, people: 1, dinners: 3, budget: 2000, pantry: [:], allowed: [soup, "turkey-chili"],
                      status: .within, slots: [soup, soup, soup], known: 626, subtotal: 626, missing: [], over: nil, evaluated: 4, used: 278, left: 348, lines: 4),
            ExpectedPlan(name: "demo 8p 7d $200", catalog: demo, people: 8, dinners: 7, budget: 20000, pantry: [:], allowed: nil,
                      status: .within, slots: ["chicken-rice-bowls", "egg-fried-rice", "turkey-pasta", "bean-quesadillas", soup, "breakfast-wraps", soup],
                      known: 10508, subtotal: 10508, missing: [], over: nil, evaluated: 1716, used: 8731, left: 1777, lines: 16),
            ExpectedPlan(name: "recorded empty", catalog: recordedEmpty, people: 2, dinners: 3, budget: 10000, pantry: [:], allowed: nil,
                      status: .unknown, slots: [efr, efr, efr], known: 0, subtotal: nil,
                      missing: ["Eggs", "Frozen mixed vegetables", "Soy sauce", "White rice"], over: nil, evaluated: 84, used: 0, left: 0, lines: 4),
            ExpectedPlan(name: "recorded rice only", catalog: recordedRice, people: 2, dinners: 5, budget: 6000, pantry: [:], allowed: nil,
                      status: .unknown, slots: [efr, efr, efr, efr, efr], known: 250, subtotal: nil,
                      missing: ["Eggs", "Frozen mixed vegetables", "Soy sauce"], over: nil, evaluated: 462, used: 207, left: 43, lines: 4),
        ]
    }

    func testPlannerResultsAcrossHouseholdSizesAndPriceModes() throws {
        for w in expectedPlans {
            let r = try planDinners(w.catalog, people: w.people, dinners: w.dinners, budgetCents: w.budget, pantry: w.pantry, allowedRecipeIds: w.allowed)
            let b = try XCTUnwrap(r.basket, w.name)
            XCTAssertEqual(r.status, w.status, w.name)
            XCTAssertEqual(r.slots, w.slots, w.name)
            XCTAssertEqual(b.totals.knownSubtotalCents, w.known, w.name)
            XCTAssertEqual(b.totals.subtotalCents, w.subtotal, w.name)
            XCTAssertEqual(b.totals.missingPriceIngredients, w.missing, w.name)
            XCTAssertEqual(r.overByCents, w.over, w.name)
            XCTAssertEqual(r.evaluated, w.evaluated, w.name)
            XCTAssertEqual(b.totals.purchasedCostUsedCents, w.used, w.name)
            XCTAssertEqual(b.totals.purchasedValueLeftCents, w.left, w.name)
            XCTAssertEqual(b.purchaseLines.count, w.lines, w.name)
            XCTAssertEqual(r.slots.count, w.dinners, "\(w.name): never drops dinners")
        }
    }

    func testLowBudgetKeepsEveryDinnerAndReportsExactOverrun() throws {
        let r = try planDinners(demo, people: 2, dinners: 5, budgetCents: 0)
        XCTAssertEqual(r.status, .over)
        XCTAssertEqual(r.slots.count, 5)
        XCTAssertEqual(r.overByCents, r.basket!.totals.subtotalCents!)
    }

    func testUnknownPriceNeverCountsAsZero() throws {
        let cat = Catalog(ingredients: [ing("a", .g, 100, 900), ing("b", .g, 100, nil)],
                          recipes: [rec("priced", 2, [("a", 100)]), rec("unpriced", 2, [("b", 100)])])
        let r = try planDinners(cat, people: 2, dinners: 2, budgetCents: 100)
        XCTAssertEqual(r.status, .over)
        XCTAssertEqual(r.slots, ["priced", "priced"])
    }

    func testVarietyFirstThenCostAndRepeatsWhenNeeded() throws {
        let cat = Catalog(ingredients: [ing("a", .g, 100, 100), ing("b", .g, 100, 300)],
                          recipes: [rec("cheap", 2, [("a", 100)]), rec("pricey", 2, [("b", 100)])])
        XCTAssertEqual(try planDinners(cat, people: 2, dinners: 2, budgetCents: 1000).slots.sorted(), ["cheap", "pricey"])
        XCTAssertEqual(try planDinners(cat, people: 2, dinners: 2, budgetCents: 250).slots, ["cheap", "cheap"])
    }

    func testExclusionsAndEmptyAllowedSet() throws {
        let r = try planDinners(demo, people: 2, dinners: 3, budgetCents: 10_000, allowedRecipeIds: ["lentil-soup"])
        XCTAssertEqual(r.slots, ["lentil-soup", "lentil-soup", "lentil-soup"])
        XCTAssertEqual(try planDinners(demo, people: 2, dinners: 3, budgetCents: 10_000, allowedRecipeIds: []).status, .noRecipes)
        XCTAssertThrowsError(try planDinners(demo, people: 9, dinners: 3, budgetCents: 100))
        XCTAssertThrowsError(try planDinners(demo, people: 2, dinners: 8, budgetCents: 100))
    }

    func testScalingRoundsUpInIntegers() throws {
        XCTAssertEqual(try scaleQty(1, people: 1, servings: 4), 1)
        XCTAssertEqual(try scaleQty(45, people: 1, servings: 4), 12)
        XCTAssertEqual(try scaleQty(908, people: 8, servings: 6), 1211)
        XCTAssertEqual(orderSlots(["a", "a", "a", "b"]), ["a", "b", "a", "a"])
        XCTAssertEqual(try swapSlot(["a", "b"], index: 1, recipeId: "a"), ["a", "a"])
        XCTAssertThrowsError(try swapSlot(["a", "b"], index: 1, recipeId: "b"))
    }

    // MARK: Independent brute-force oracle (no engine/adapter/planner code)

    private func oracleCost(_ cat: Catalog, _ ids: [String], people: Int, pantry: [String: Int]) -> (cost: Int, missing: Int) {
        var need: [String: Double] = [:]
        for rid in ids {
            let r = cat.recipes.first { $0.id == rid }!
            for item in r.ingredients {
                let exact = Double(item.qty * people) / Double(r.servings)
                let shared = item.ingredientId == "black-beans"
                need[item.ingredientId, default: 0] += shared ? exact : (exact - 1e-9).rounded(.up)
            }
        }
        var cost = 0
        var missing = 0
        for (id, n) in need {
            let p = cat.ingredients.first { $0.id == id }!.product
            var toBuy = max(0, Int((n - 1e-9).rounded(.up)) - (pantry[id] ?? 0))
            var packs = 0
            while toBuy > 0 { toBuy -= p.packageQty; packs += 1 }
            if packs == 0 { continue }
            if let price = p.priceCents { cost += packs * price } else { missing += 1 }
        }
        return (cost, missing)
    }

    func testAgreesWithBruteForceOracleOnGeneratedScenarios() throws {
        var rng = SeededRandom(state: 90210)
        for trial in 0..<150 {
            let units: [IngredientUnit] = [.g, .ml, .count]
            let ings = (0..<5).map { i in
                ing(i == 2 ? "black-beans" : "i\(i)", units[i % 3], 1 + rng.next(600), rng.next(7) == 0 ? nil : rng.next(900))
            }
            var recipes: [Recipe] = []
            for r in 0..<(2 + rng.next(3)) {
                let items = ings.filter { _ in rng.next(2) == 0 }.map { ($0.id, 1 + rng.next(700)) }
                if !items.isEmpty { recipes.append(rec("r\(r)", 1 + rng.next(6), items)) }
            }
            if recipes.isEmpty { recipes = [rec("r0", 2, [("i0", 100)])] }
            let cat = Catalog(ingredients: ings, recipes: recipes)
            let people = 1 + rng.next(8), dinners = 1 + rng.next(4), budget = rng.next(8000)
            var pantry: [String: Int] = [:]
            for i in ings where rng.next(3) == 0 { pantry[i.id] = rng.next(1500) }

            // Oracle: every ordered sequence, canonicalised to a sorted multiset.
            var seen: [String: OracleCandidate] = [:]
            let n = recipes.count
            var total = 1
            for _ in 0..<dinners { total *= n }
            for code in 0..<total {
                var x = code
                var seq: [Int] = []
                for _ in 0..<dinners { seq.append(x % n); x /= n }
                seq.sort()
                let key = seq.map(String.init).joined(separator: ",")
                if seen[key] != nil { continue }
                let ids = seq.map { recipes[$0].id }
                let c = oracleCost(cat, ids, people: people, pantry: pantry)
                seen[key] = OracleCandidate(idx: seq, ids: ids, variety: Set(ids).count, cost: c.cost, missing: c.missing)
            }
            let all = Array(seen.values)
            let within = all.filter { $0.missing == 0 && $0.cost <= budget }.sorted(by: OracleCandidate.betterWithin)
            let over = all.filter { $0.missing == 0 }.sorted(by: OracleCandidate.betterOver)
            let unknown = all.sorted(by: OracleCandidate.betterUnknown)
            let wantStatus: PlanStatus
            let want: OracleCandidate
            if let w = within.first { wantStatus = .within; want = w }
            else if let o = over.first { wantStatus = .over; want = o }
            else { wantStatus = .unknown; want = unknown[0] }

            let got = try planDinners(cat, people: people, dinners: dinners, budgetCents: budget, pantry: pantry)
            XCTAssertEqual(got.status, wantStatus, "trial \(trial)")
            XCTAssertEqual(got.slots.sorted(), want.ids.sorted(), "trial \(trial)")
            XCTAssertEqual(got.basket?.totals.knownSubtotalCents, want.cost, "trial \(trial)")
            XCTAssertEqual(got.basket?.totals.missingPriceCount, want.missing, "trial \(trial)")
        }
    }

    struct OracleCandidate {
        let idx: [Int]
        let ids: [String]
        let variety: Int
        let cost: Int
        let missing: Int

        static func betterWithin(_ a: OracleCandidate, _ b: OracleCandidate) -> Bool {
            if a.variety != b.variety { return a.variety > b.variety }
            if a.cost != b.cost { return a.cost < b.cost }
            return a.idx.lexicographicallyPrecedes(b.idx)
        }
        static func betterOver(_ a: OracleCandidate, _ b: OracleCandidate) -> Bool {
            if a.cost != b.cost { return a.cost < b.cost }
            if a.variety != b.variety { return a.variety > b.variety }
            return a.idx.lexicographicallyPrecedes(b.idx)
        }
        static func betterUnknown(_ a: OracleCandidate, _ b: OracleCandidate) -> Bool {
            if a.missing != b.missing { return a.missing < b.missing }
            if a.variety != b.variety { return a.variety > b.variety }
            if a.cost != b.cost { return a.cost < b.cost }
            return a.idx.lexicographicallyPrecedes(b.idx)
        }
    }
}
