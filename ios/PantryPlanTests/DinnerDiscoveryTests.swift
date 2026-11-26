import XCTest
@testable import PantryPlan

final class DinnerDiscoveryTests: XCTestCase {
    private let catalog = SundayPilot.sampleCatalog

    private func week(_ ids: [String] = ["fajitas", "burrito-bowls", "fried-rice"]) throws -> SundayWeek {
        var result = SundayWeek()
        try result.choose(ids, catalog: catalog)
        return result
    }

    func testFinishedRequestsKeepOnlyMatchingBuiltInDinners() throws {
        let selection = try week()
        let request = DinnerRequest("Something with chicken, no onions")
        XCTAssertNil(request.unsupported)
        let answers = try DinnerDiscovery.recommendations(for: request, week: selection, target: .add, catalog: catalog)
        XCTAssertFalse(answers.isEmpty)
        for answer in answers {
            let ingredients = Set(answer.recipe.ingredients.map(\.ingredientId))
            XCTAssertFalse(ingredients.isDisjoint(with: ["chicken", "chicken-thighs"]))
            XCTAssertTrue(ingredients.isDisjoint(with: ["onion", "green-onions"]))
        }
        let time = DinnerRequest("Something in under 20 minutes")
        XCTAssertEqual(time.maxMinutes, 19)
        let quick = try DinnerDiscovery.recommendations(for: time, week: selection, target: .add, catalog: catalog)
        XCTAssertFalse(quick.isEmpty)
        XCTAssertTrue(quick.allSatisfy { (DinnerDetails.samples[$0.id]?.minutes ?? 100) < 20 })
    }

    func testEverySuggestedDeltaMatchesTheDeterministicBasket() throws {
        var selection = try week()
        selection.pantry = ["cheese": 300, "tortillas": 10]
        let baseline = try DinnerDiscovery.quote(selection.slots, week: selection, catalog: catalog)
        for target in [DinnerDiscovery.Target.add, .replace("fried-rice")] {
            let results = try DinnerDiscovery.recommendations(for: DinnerRequest(), week: selection, target: target, catalog: catalog)
            XCTAssertFalse(results.isEmpty)
            for item in results {
                let quoted = try DinnerDiscovery.quote(item.slots, week: selection, catalog: catalog)
                let subtotal = try XCTUnwrap(quoted.basket.totals.subtotalCents)
                XCTAssertEqual(item.estimate, subtotal)
                XCTAssertEqual(item.difference, subtotal - (try XCTUnwrap(baseline.basket.totals.subtotalCents)))
                XCTAssertEqual(Set(item.slots).count, item.slots.count)
            }
        }
    }

    func testPantryResultsUseFoodBeyondReservedQuantities() throws {
        var selection = try week(["bean-rice-bowls"])
        selection.pantry = ["rice": 100]
        let request = DinnerRequest("Use what I have")
        XCTAssertTrue(try DinnerDiscovery.recommendations(for: request, week: selection, target: .add, catalog: catalog).isEmpty)
        selection.pantry = ["rice": 900]
        let results = try DinnerDiscovery.recommendations(for: request, week: selection, target: .add, catalog: catalog)
        XCTAssertFalse(results.isEmpty)
        XCTAssertTrue(results.allSatisfy { $0.pantryIngredients > 0 })
    }

    func testWeekRequestUsesCurrentCountAndRespectsPreference() throws {
        var selection = try week()
        selection.excluded = ["quesadillas"]
        let fresh = try DinnerDiscovery.suggestedWeek(for: DinnerRequest("Plan an entirely different week"), week: selection, catalog: catalog)
        XCTAssertEqual(fresh.slots.count, 3)
        XCTAssertTrue(Set(fresh.slots).isDisjoint(with: selection.slots + ["quesadillas"]))
        let noChicken = DinnerRequest("No chicken this week")
        let revision = try DinnerDiscovery.suggestedWeek(for: noChicken, week: selection, catalog: catalog)
        XCTAssertTrue(revision.slots.allSatisfy { id in
            catalog.recipes.first { $0.id == id }.map { noChicken.matches($0, people: 2) } == true
        })
        let seven = try DinnerDiscovery.suggestedWeek(for: DinnerRequest("Plan seven dinners"), week: selection, catalog: catalog)
        XCTAssertEqual(seven.slots.count, 7)
    }

    func testCheaperWeekAndFullWeekSwap() throws {
        let selection = try week(["fajitas", "fish-tacos", "burgers-potatoes", "bacon-mac", "bbq-meatball-sliders", "chicken-penne", "teriyaki-chicken"])
        let cheaper = try DinnerDiscovery.suggestedWeek(for: DinnerRequest("Make this week cheaper"), week: selection, catalog: catalog)
        let baseline = try DinnerDiscovery.quote(selection.slots, week: selection, catalog: catalog)
        XCTAssertLessThan(try XCTUnwrap(cheaper.basket.totals.subtotalCents), try XCTUnwrap(baseline.basket.totals.subtotalCents))
        XCTAssertTrue(try DinnerDiscovery.recommendations(for: DinnerRequest(), week: selection, target: .add, catalog: catalog).isEmpty)
        let replacements = try DinnerDiscovery.recommendations(for: DinnerRequest(), week: selection, target: .replace("fish-tacos"), catalog: catalog)
        XCTAssertFalse(replacements.isEmpty)
        XCTAssertTrue(replacements.allSatisfy { $0.slots.count == 7 && $0.slots[1] == $0.id })
    }

    func testUnsupportedFoodSafetyOrWeekdayRequestDoesNotSuggestOrGenerate() throws {
        let selection = try week()
        for words in ["No dairy this week", "I’m allergic to garlic", "Plan a week for Tuesday"] {
            let request = DinnerRequest(words)
            XCTAssertNotNil(request.unsupported, words)
            XCTAssertFalse(request.allowsGeneration, words)
            XCTAssertTrue(try DinnerDiscovery.recommendations(for: request, week: selection, target: .add, catalog: catalog).isEmpty)
        }
    }

    func testAdjustDinnerCountKeepsCookedAndSelectedDinners() throws {
        var selection = try week()
        selection.cooked = ["fried-rice"]
        XCTAssertEqual(try DinnerDiscovery.adjustedSlots(count: 1, week: selection, catalog: catalog), ["fried-rice"])
        let expanded = try DinnerDiscovery.adjustedSlots(count: 7, week: selection, catalog: catalog)
        XCTAssertEqual(Array(expanded.prefix(3)), selection.slots)
        XCTAssertEqual(Set(expanded).count, 7)
    }

    func testEditorialMetadataCoversBundledCatalog() {
        XCTAssertEqual(Set(DinnerDetails.samples.keys), Set(catalog.recipes.map(\.id)))
        for details in DinnerDetails.samples.values {
            XCTAssertGreaterThanOrEqual(details.minutes, 10)
            XCTAssertGreaterThan(details.time(for: 8), details.time(for: 2))
            XCTAssertFalse(details.description.isEmpty)
        }
    }
}

extension DinnerDiscoveryTests {
    func testAWeekWithoutChickenAlsoExcludesChickenBrothAndSoup() throws {
        let selection = try week()
        let noChicken = DinnerRequest("No chicken this week")
        let menu = try DinnerDiscovery.suggestedWeek(for: noChicken, week: selection, catalog: catalog)
        XCTAssertTrue(menu.basket.lines.map(\.id).allSatisfy { !["chicken", "chicken-thighs", "chicken-broth", "cream-of-chicken"].contains($0) })
    }

    func testDishNamesAndReplacementLanguage() throws {
        let selection = try week()
        let request = DinnerRequest("Can we have tacos with beef?")
        XCTAssertNil(request.unsupported)
        let results = try DinnerDiscovery.recommendations(for: request, week: selection, target: .add, catalog: catalog)
        XCTAssertEqual(results.map(\.id), ["beef-tacos"])
        XCTAssertTrue(DinnerRequest("What else can I make with these groceries?").wantsReplacement)
        XCTAssertFalse(DinnerRequest("Something without mushrooms").allowsGeneration)
        let tuesday = DinnerRequest("Replace Tuesday’s dinner")
        XCTAssertEqual(tuesday.dayForReplacement, "Tuesday")
        XCTAssertTrue(tuesday.wantsReplacement)
        XCTAssertNil(tuesday.unsupported)
        XCTAssertFalse(tuesday.allowsGeneration)
    }

    func testLowerCostWeekPrefersACompletePrice() throws {
        var catalog = catalog
        let best = try DinnerDiscovery.suggestedWeek(for: DinnerRequest("Cheaper week"), week: week(), catalog: catalog)
        let rendered = try XCTUnwrap(best.basket.purchaseLines.first)
        catalog.ingredients[catalog.ingredients.firstIndex { $0.id == rendered.id }!].product.priceCents = nil
        let revision = try DinnerDiscovery.suggestedWeek(for: DinnerRequest("Cheaper week"), week: week(), catalog: catalog)
        XCTAssertNotNil(revision.basket.totals.subtotalCents)
    }
}

extension DinnerDiscoveryTests {
    func testHouseholdFoodNoteCanMatchNewCatalogDinnersOffline() throws {
        let match = try XCTUnwrap(DinnerRequest("Pasta but no chicken").householdMatch(catalog: catalog))
        XCTAssertTrue(match.preferredRecipeIds.contains("one-pot-parmesan-pasta"))
        XCTAssertTrue(match.excludedRecipeIds.contains("chicken-vegetable-soup"))
        XCTAssertTrue(Set(match.preferredRecipeIds).isDisjoint(with: match.excludedRecipeIds))
        XCTAssertNil(DinnerRequest("Plan my entire week").householdMatch(catalog: catalog))
    }

    func testAnIngredientOrQueryAcceptsEitherProtein() throws {
        let selection = try week()
        let request = DinnerRequest("Something with chicken or beef")
        let results = try DinnerDiscovery.recommendations(for: request, week: selection, target: .add, catalog: catalog)
        XCTAssertTrue(results.contains { $0.id == "beef-tacos" })
        XCTAssertTrue(results.contains { $0.id == "chicken-penne" })
    }
}
