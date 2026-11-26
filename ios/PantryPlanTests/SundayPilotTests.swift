import XCTest
@testable import PantryPlan

final class SundayPilotTests: XCTestCase {
    private let confirmed = ["rice": 370, "oil": 60]
    private let starter = ["fajitas", "burrito-bowls", "fried-rice"]

    func testSundayMenuCostsWholePackagesAcrossThreeDinners() throws {
        // The fixed starter week still costs whole packages exactly as before the catalog grew.
        let fixed = try SundayPilot.quote(slots: starter, people: 2, budgetCents: 4000, pantry: confirmed)
        XCTAssertEqual(fixed.basket.totals.subtotalCents, 3150)
        XCTAssertEqual(fixed.basket.budget.remainingCents, 850)
        XCTAssertEqual(fixed.basket.purchaseLines.count, 13)
        XCTAssertEqual(fixed.basket.purchaseLines.reduce(0) { $0 + $1.packages }, 15)
        // With 25 dinners the planner keeps the two familiar ones and picks a third that shares packages.
        let menu = try SundayPilot.plan(people: 2, dinners: 3, budgetCents: 4000, pantry: confirmed)
        XCTAssertEqual(Array(menu.slots.prefix(2)), ["fajitas", "burrito-bowls"])
        XCTAssertEqual(menu.basket.budget.status, .within)
        XCTAssertLessThanOrEqual(menu.basket.purchaseLines.reduce(0) { $0 + $1.packages }, 15)
    }

    func testSwapQuotesPackageAdditionsAndRemovals() throws {
        let menu = try SundayPilot.quote(slots: starter, people: 2, budgetCents: 4000, pantry: confirmed)
        let swaps = try SundayPilot.swaps(for: 2, menu: menu, people: 2, budgetCents: 4000, pantry: confirmed)
        XCTAssertEqual(swaps.count, SundayPilot.catalog.recipes.count - 3, "Every other dinner is offered")
        XCTAssertEqual(swaps.map { $0.deltaCents ?? 0 }, swaps.map { $0.deltaCents ?? 0 }.sorted(), "Cheapest change first")
        let byID = Dictionary(uniqueKeysWithValues: swaps.map { ($0.recipe.id, $0) })
        XCTAssertEqual(swaps.first?.recipe.id, "quesadillas")
        XCTAssertEqual(byID["quesadillas"]?.deltaCents, -751)
        XCTAssertEqual(byID["sausage-rice"]?.deltaCents, -89)
        XCTAssertEqual(byID["turkey-penne"]?.deltaCents, 2)
        let cheaper = try XCTUnwrap(byID["quesadillas"])
        XCTAssertEqual(cheaper.menu.basket.totals.subtotalCents, 2399)
        XCTAssertEqual(cheaper.changes.count, 4)
        XCTAssertTrue(cheaper.changes.allSatisfy { $0.before == 1 && $0.after == 0 })
        XCTAssertTrue(try XCTUnwrap(byID["sausage-rice"]).changes.contains(SundayPackageChange(name: "Bell peppers", before: 2, after: 3)))
    }

    func testOnlyConfirmedAmountsRemovePackages() throws {
        let empty = try SundayPilot.quote(slots: starter, people: 2, budgetCents: 4000, pantry: [:])
        let short = try SundayPilot.quote(slots: starter, people: 2, budgetCents: 4000, pantry: ["rice": 369, "oil": 59])
        XCTAssertEqual(empty.basket.totals.subtotalCents, 3545)
        XCTAssertEqual(short.basket.totals.subtotalCents, empty.basket.totals.subtotalCents)
    }

    func testAReallyTightBudgetChoosesCheapestDistinctMenuAndReportsOverrun() throws {
        let menu = try SundayPilot.plan(people: 2, dinners: 3, budgetCents: 100, pantry: confirmed)
        XCTAssertEqual(menu.slots.count, 3)
        XCTAssertEqual(Set(menu.slots).count, 3)
        XCTAssertEqual(menu.basket.budget.status, .over)
        let ids = SundayPilot.catalog.recipes.map(\.id)
        var prices: [Int] = []
        for first in ids.indices {
            for second in ids.indices where second > first {
                for third in ids.indices where third > second {
                    let alternative = try SundayPilot.quote(slots: [ids[first], ids[second], ids[third]], people: 2,
                                                           budgetCents: 100, pantry: confirmed)
                    prices.append(try XCTUnwrap(alternative.basket.totals.subtotalCents))
                }
            }
        }
        XCTAssertEqual(menu.basket.totals.subtotalCents, prices.min())
        XCTAssertEqual(menu.basket.budget.overByCents, prices.min().map { $0 - 100 })
    }

    func testMissingPricesLeaveBudgetAndSwapDeltaOpen() throws {
        var catalog = SundayPilot.catalog
        let seasoning = try XCTUnwrap(catalog.ingredients.firstIndex { $0.id == "taco-seasoning" })
        catalog.ingredients[seasoning].product.priceCents = nil
        let menu = try SundayPilot.quote(slots: starter, people: 2, budgetCents: 4000, pantry: confirmed, catalog: catalog)
        XCTAssertEqual(menu.basket.budget.status, .unknown)
        XCTAssertNil(menu.basket.totals.subtotalCents)
        XCTAssertEqual(menu.basket.totals.missingPriceIngredients, ["Taco seasoning"])
        let swaps = try SundayPilot.swaps(for: 2, menu: menu, people: 2, budgetCents: 4000, pantry: confirmed, catalog: catalog)
        XCTAssertTrue(swaps.allSatisfy { $0.deltaCents == nil })
    }

    func testSkippedDinnersStayOutOfNewMenusAndSwapChoices() throws {
        let excluded: Set<String> = ["fried-rice", "sausage-rice"]
        let menu = try SundayPilot.plan(people: 2, dinners: 3, budgetCents: 4000, pantry: confirmed, excluded: excluded)
        XCTAssertTrue(excluded.isDisjoint(with: menu.slots))
        let swaps = try SundayPilot.swaps(for: 0, menu: menu, people: 2, budgetCents: 4000, pantry: confirmed, excluded: excluded)
        XCTAssertEqual(swaps.count, SundayPilot.catalog.recipes.count - excluded.count - 3)
        XCTAssertTrue(excluded.isDisjoint(with: swaps.map(\.recipe.id)))
        // Skipping all but four dinners makes a five-dinner week impossible.
        let allButFour = Set(SundayPilot.catalog.recipes.map(\.id).dropFirst(4))
        XCTAssertThrowsError(try SundayPilot.plan(people: 2, dinners: 5, budgetCents: 4000, pantry: confirmed, excluded: allButFour))
    }
}

extension SundayPilotTests {
    func testLegacyWeekOpensWithItsMenuAndUnansweredPreferences() throws {
        let data = Data("""
        {
          "id":"F84A7310-058D-4743-BBBD-F5D9E2BC4628",
          "people":2,"dinners":1,"budgetCents":2500,"pantry":{"rice":370},
          "suggestions":{},"excluded":["sausage-rice"],"favorites":["fried-rice"],
          "slots":["fried-rice"]
        }
        """.utf8)
        let week = try JSONDecoder().decode(SundayWeek.self, from: data)
        XCTAssertNil(week.tastes)
        XCTAssertNil(week.shoppingDay)
        XCTAssertEqual(week.favorites, ["fried-rice"])
        XCTAssertEqual(week.excluded, ["sausage-rice"])
        XCTAssertEqual(week.budgetCents, 2500)
        XCTAssertEqual(try week.currentMenu().slots, ["fried-rice"])
    }

    func testOpenToAnythingPersistsAsAnAnswer() throws {
        var week = SundayWeek()
        week.tastes = []
        week.shoppingDay = .wednesday
        try week.generate()
        let data = try JSONEncoder().encode(week)
        let reopened = try JSONDecoder().decode(SundayWeek.self, from: data)
        XCTAssertEqual(try XCTUnwrap(reopened.tastes), [])
        XCTAssertEqual(reopened.shoppingDay, .wednesday)
        XCTAssertEqual(reopened.slots, week.slots)
        let next = reopened.nextWeek(after: try reopened.currentMenu())
        XCTAssertEqual(try XCTUnwrap(next.tastes), [])
        XCTAssertEqual(next.shoppingDay, .wednesday)
    }

    func testNextWeekKeepsTastesAndShoppingDayWhileHouseholdSizeChanges() throws {
        var week = SundayWeek()
        week.tastes = [.pasta]
        week.shoppingDay = .wednesday
        week.dinners = 1
        try week.generate()
        let pasta = Set(SundayPilot.catalog.recipes.filter { r in r.ingredients.contains { ["penne", "spaghetti", "elbows"].contains($0.ingredientId) } }.map(\.id))
        XCTAssertEqual(week.slots.count, 1)
        XCTAssertTrue(pasta.contains(week.slots[0]), "The pasta taste picks a pasta dinner")
        let first = week.slots[0]
        var next = week.nextWeek(after: try week.currentMenu())
        XCTAssertEqual(next.tastes, week.tastes)
        XCTAssertEqual(next.shoppingDay, .wednesday)
        next.people = 4
        next.dinners = 2
        next.shoppingDay = .saturday
        try next.generate()
        let menu = try next.currentMenu()
        XCTAssertEqual(menu.slots.count, 2)
        // Still pasta, but not last week's dinner: next week rotates.
        XCTAssertFalse(menu.slots.contains(first))
        XCTAssertTrue(menu.slots.allSatisfy(pasta.contains))
        XCTAssertEqual(menu.basket.coverage.plannedServings, 8)
        XCTAssertEqual(next.nextWeek(after: menu).shoppingDay, .saturday)
    }

    func testTastesRespectTheCapAndExplicitMealFavorites() throws {
        var week = SundayWeek()
        week.dinners = 1
        week.pantry = confirmed
        week.tastes = [.pasta]
        week.favorites = ["quesadillas"]
        try week.generate()
        XCTAssertEqual(week.slots, ["quesadillas"])
        // Under $9 neither preferred meal fits, so a cheaper dinner that fits wins over them.
        week.budgetCents = 900
        try week.generate()
        XCTAssertNotEqual(week.slots, ["quesadillas"])
        XCTAssertEqual(try week.currentMenu().basket.budget.status, .within)
    }

    func testChangingOnlyShoppingDayPreservesSwapsAndChangingTastesReplans() throws {
        var saved = SundayWeek()
        saved.dinners = 1
        saved.shoppingDay = .sunday
        saved.slots = ["fried-rice"] // The shopper manually swapped the suggested dinner.

        var rescheduled = saved
        rescheduled.shoppingDay = .wednesday
        rescheduled.tastes = [] // Answering "anything" adds no ranking preference.
        try rescheduled.generate(updating: saved)
        XCTAssertEqual(rescheduled.slots, ["fried-rice"])
        XCTAssertEqual(rescheduled.shoppingDay, .wednesday)
        XCTAssertEqual(try XCTUnwrap(rescheduled.tastes), [])

        var changed = rescheduled
        changed.tastes = [.pasta]
        try changed.generate(updating: rescheduled)
        XCTAssertNotEqual(changed.slots, ["fried-rice"], "Changing tastes plans again")
        XCTAssertTrue(try XCTUnwrap(SundayPilot.catalog.recipes.first { $0.id == changed.slots[0] })
            .ingredients.contains { ["penne", "spaghetti", "elbows"].contains($0.ingredientId) })
    }

    func testFavoritePersistsButNeedsFreshPantryConfirmationNextSunday() throws {
        var week = SundayWeek()
        week.pantry = confirmed
        week.favorites = ["turkey-penne"]
        week.excluded = ["sausage-rice"]
        try week.generate()
        XCTAssertTrue(week.slots.contains("turkey-penne"))
        let encoded = try JSONEncoder().encode(week)
        XCTAssertEqual(try JSONDecoder().decode(SundayWeek.self, from: encoded), week)
        let next = week.nextWeek(after: try week.currentMenu())
        XCTAssertNotEqual(week.id, next.id)
        XCTAssertEqual(next.favorites, week.favorites)
        XCTAssertEqual(next.excluded, week.excluded)
        XCTAssertTrue(next.slots.isEmpty)
        XCTAssertTrue(next.pantry.isEmpty)
        XCTAssertFalse(next.suggestions.isEmpty)
    }

    func testPriceReviewCountsPacksAndRejectsPartialQuotes() throws {
        let basket = try SundayPilot.quote(slots: starter, people: 2, budgetCents: 4000, pantry: confirmed).basket
        let week = UUID()
        let key = SundayShoppingRecord.key(weekID: week, basket: basket)
        var record = SundayShoppingRecord(listKey: key)
        for line in basket.purchaseLines { record.matchedQuoteCents[line.id] = 100 }
        XCTAssertEqual(record.matchedSubtotal(for: basket), 1500)
        record.matchedQuoteCents.removeValue(forKey: "chicken")
        XCTAssertNil(record.matchedSubtotal(for: basket))
        let replacement = try SundayPilot.quote(slots: ["fajitas", "burrito-bowls", "quesadillas"],
                                                people: 2, budgetCents: 4000, pantry: confirmed).basket
        XCTAssertNotEqual(key, SundayShoppingRecord.key(weekID: week, basket: replacement))
        XCTAssertNotEqual(key, SundayShoppingRecord.key(weekID: UUID(), basket: basket))
    }

    func testPreparedWalmartListRequiresCanonicalSharedList() {
        let id = UUID().uuidString.lowercased()
        let path = "/lists/shared/WL/" + id
        XCTAssertEqual(SundayShoppingRecord.sharedListURL("https://walmart.com" + path + "?tracking=x")?.absoluteString,
                       "https://www.walmart.com" + path)
        XCTAssertNil(SundayShoppingRecord.sharedListURL("https://example.com" + path))
        XCTAssertNil(SundayShoppingRecord.sharedListURL("https://www.walmart.com/search?q=eggs"))
    }
}

extension SundayPilotTests {
    func testKeepCombinesOnlySelectedDinnersAndRemovesSharedPackagesOnce() throws {
        var week = SundayWeek()
        week.slots = ["fajitas", "quesadillas", "turkey-penne"]
        week.keptRecipeIDs = []
        XCTAssertNil(try week.groceryMenu())
        week.toggleKeep("fajitas")
        week.toggleKeep("quesadillas")
        let menu = try XCTUnwrap(week.groceryMenu())
        XCTAssertEqual(menu.slots, ["fajitas", "quesadillas"])
        let tortillas = menu.basket.purchaseLines.filter { $0.id == "tortillas" }
        XCTAssertEqual(tortillas.count, 1)
        XCTAssertEqual(tortillas.first?.packages, 1)
        XCTAssertFalse(menu.basket.purchaseLines.contains { $0.id == "penne" })
        week.toggleKeep("fajitas")
        XCTAssertEqual(try week.groceryMenu()?.slots, ["quesadillas"])
        let restored = try JSONDecoder().decode(SundayWeek.self, from: JSONEncoder().encode(week))
        XCTAssertEqual(restored.keptSlots, week.keptSlots)
        XCTAssertEqual(restored.nextWeek(after: try restored.groceryMenu()).keptSlots, [])
    }

    func testExistingWeekKeepsItsGroceriesAndSwapPreservesSelection() throws {
        var week = SundayWeek()
        week.slots = ["fajitas", "quesadillas", "turkey-penne"]
        XCTAssertEqual(try week.groceryMenu(), try week.currentMenu())
        week.toggleKeep("quesadillas")
        week.applySwap(["fried-rice", "quesadillas", "turkey-penne"])
        XCTAssertEqual(week.keptSlots, ["fried-rice", "turkey-penne"])
        week.applySwap(["fried-rice", "sausage-rice", "turkey-penne"])
        XCTAssertEqual(week.keptSlots, ["fried-rice", "turkey-penne"])
    }
}

extension SundayPilotTests {
    func testWalmartCartLinkCoversEveryStarterGroceryOnce() throws {
        let menu = try SundayPilot.quote(slots: ["fajitas", "burrito-bowls", "fried-rice"], people: 2, budgetCents: 4000, pantry: ["rice": 370, "oil": 60])
        let handoff = try XCTUnwrap(WalmartCart.handoff(for: menu.basket))
        XCTAssertTrue(handoff.unmatched.isEmpty)
        XCTAssertEqual(handoff.items.count, menu.basket.purchaseLines.count)
        XCTAssertEqual(handoff.url.host, "www.walmart.com")
        XCTAssertEqual(handoff.url.path, "/affil/cart/addToCart")
        // 680 g of chicken for two dinners fits one 3 lb Walmart bag.
        XCTAssertEqual(handoff.items.first { $0.ingredientId == "chicken" }?.quantity, 1)
        XCTAssertTrue(handoff.url.absoluteString.contains("10414680%7C1"))
        XCTAssertFalse(handoff.url.absoluteString.contains("10315394"), "Rice at home is not sent")
    }

    func testEveryPilotGroceryHasAWalmartMatchOfTheSameSize() {
        for ingredient in SundayPilot.catalog.ingredients {
            let match = WalmartCart.matches[ingredient.id]
            XCTAssertNotNil(match, ingredient.id)
            // Same size means the list's pack count and the cart's quantity can never disagree.
            XCTAssertEqual(match?.packageQty, ingredient.product.packageQty, ingredient.id)
        }
    }

    func testCartQuantitiesEqualListPacksForEveryMenu() throws {
        let ids = SundayPilot.catalog.recipes.map(\.id)
        for people in [1, 2, 4, 8] {
            for a in ids.indices { for b in a..<ids.count { for c in b..<ids.count {
                let slots = Array(Set([ids[a], ids[b], ids[c]])).sorted()
                let menu = try SundayPilot.quote(slots: slots, people: people, budgetCents: 4000, pantry: ["rice": 220])
                let handoff = try XCTUnwrap(WalmartCart.handoff(for: menu.basket))
                let packs = Dictionary(uniqueKeysWithValues: menu.basket.purchaseLines.map { ($0.ingredientId, $0.packages) })
                for item in handoff.items {
                    XCTAssertEqual(item.quantity, packs[item.ingredientId], "\(slots) for \(people): \(item.ingredientId)")
                }
            } } }
        }
    }

    func testSecondSendOffersOnlyWhatIsNewAndFlagsSwappedOutGroceries() throws {
        let week = UUID()
        let first = try XCTUnwrap(WalmartCart.handoff(for: try SundayPilot.quote(
            slots: ["fajitas", "burrito-bowls", "fried-rice"], people: 2, budgetCents: 4000, pantry: ["rice": 370, "oil": 60]).basket))
        let log = WalmartSendLog.recording(first, weekID: week, at: Date(timeIntervalSince1970: 0), previous: nil)
        XCTAssertNil(WalmartCart.remaining(first, after: log), "Nothing new to send for the same list")
        XCTAssertFalse(WalmartCart.hasExtras(first, after: log))

        // Quesadillas reuse the tortillas, beans, corn, cheese and salsa already sent, so nothing is new,
        // while the fried rice groceries (eggs, peas and carrots, soy sauce, green onions) are now extra.
        let quesadillas = try XCTUnwrap(WalmartCart.handoff(for: try SundayPilot.quote(
            slots: ["fajitas", "burrito-bowls", "quesadillas"], people: 2, budgetCents: 4000, pantry: ["rice": 370, "oil": 60]).basket))
        XCTAssertNil(WalmartCart.remaining(quesadillas, after: log))
        XCTAssertTrue(WalmartCart.hasExtras(quesadillas, after: log))

        // Turkey penne needs turkey, penne and sauce that weren't sent; the shared cheese was.
        let swapped = try XCTUnwrap(WalmartCart.handoff(for: try SundayPilot.quote(
            slots: ["fajitas", "burrito-bowls", "turkey-penne"], people: 2, budgetCents: 4000, pantry: ["rice": 370, "oil": 60]).basket))
        let new = try XCTUnwrap(WalmartCart.remaining(swapped, after: log))
        XCTAssertEqual(Set(new.items.map(\.ingredientId)), ["ground-turkey", "penne", "marinara"])
        XCTAssertTrue(new.items.allSatisfy { $0.quantity == 1 })
        XCTAssertTrue(WalmartCart.hasExtras(swapped, after: log), "Fried rice groceries are still in the cart")

        // Sending the new items adds up in the log, so a third tap finds nothing new.
        let after = WalmartSendLog.recording(new, weekID: week, at: Date(timeIntervalSince1970: 60), previous: log)
        XCTAssertNil(WalmartCart.remaining(swapped, after: after))
        XCTAssertEqual(after.lastSentAt, Date(timeIntervalSince1970: 60))

        // A different week starts over.
        let otherWeek = WalmartSendLog.recording(first, weekID: UUID(), at: Date(timeIntervalSince1970: 120), previous: after)
        XCTAssertEqual(otherWeek.sentQuantities, log.sentQuantities)
    }

    func testWalmartQuantitiesRoundUpToWalmartPackagesAndReportUnmatched() throws {
        let menu = try SundayPilot.quote(slots: ["fajitas", "burrito-bowls", "fried-rice"], people: 2, budgetCents: 4000, pantry: ["rice": 370, "oil": 60])
        var matches = WalmartCart.matches
        matches["chicken"] = WalmartItemMatch(itemID: "1", name: "Small bag", packageQty: 300)
        matches["salsa"] = nil
        let handoff = try XCTUnwrap(WalmartCart.handoff(for: menu.basket, matches: matches))
        XCTAssertEqual(handoff.items.first { $0.ingredientId == "chicken" }?.quantity, 3)
        XCTAssertEqual(handoff.unmatched.map(\.ingredientId), ["salsa"])
        XCTAssertNil(WalmartCart.handoff(for: menu.basket, matches: [:]))
    }
}

extension SundayPilotTests {
    func testRevisedShoppingListCarriesOnlyChecksForIdenticalPackages() throws {
        let week = UUID()
        let initial = try SundayPilot.quote(slots: starter, people: 2, budgetCents: 4_000, pantry: confirmed).basket
        let revised = try SundayPilot.quote(slots: starter, people: 8, budgetCents: 4_000, pantry: confirmed).basket
        let oldKey = SundayShoppingRecord.key(weekID: week, basket: initial)
        let newKey = SundayShoppingRecord.key(weekID: week, basket: revised)
        let record = SundayShoppingRecord(listKey: oldKey, checked: Set(initial.purchaseLines.map(\.id)),
                                          preparedLink: "a link for the prior list", cartSubtotalCents: 3_499,
                                          matchedQuoteCents: ["chicken": 900])
        let kept = record.matched(to: newKey)
        XCTAssertFalse(kept.checked.isEmpty)
        XCTAssertFalse(kept.checked.contains("chicken"))
        XCTAssertTrue(kept.checked.allSatisfy { id in
            guard let before = initial.purchaseLines.first(where: { $0.id == id }),
                  let after = revised.purchaseLines.first(where: { $0.id == id }) else { return false }
            return before.packages == after.packages && before.packageQty == after.packageQty
        })
        XCTAssertTrue(kept.preparedLink.isEmpty)
        XCTAssertNil(kept.cartSubtotalCents)
        XCTAssertTrue(kept.matchedQuoteCents.isEmpty)
        XCTAssertEqual(record.matched(to: oldKey), record)
        XCTAssertTrue(record.matched(to: SundayShoppingRecord.key(weekID: UUID(), basket: revised)).checked.isEmpty)
    }
}
