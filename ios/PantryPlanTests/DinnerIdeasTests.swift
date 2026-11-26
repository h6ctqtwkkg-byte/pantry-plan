import XCTest
@testable import PantryPlan

final class DinnerIdeasTests: XCTestCase {
    private let request = "something with fish, no mushrooms"
    private func reply(_ dinners: [[String: Any]], unmatched: [String] = ["mushrooms"]) -> Data {
        try! JSONSerialization.data(withJSONObject: ["schemaVersion": 1, "dinners": dinners, "unmatchedFoods": unmatched])
    }
    private let good: [String: Any] = [
        "name": "Garlic tilapia bowls", "servings": 2,
        "items": [["ingredientId": "tilapia", "quarters": 2], ["ingredientId": "rice", "quarters": 1],
                  ["ingredientId": "garlic", "quarters": 1], ["ingredientId": "pepper", "quarters": 4]],
        "steps": ["Cook the rice.", "Bake the tilapia until it reaches 145°F.", "Serve over rice."],
    ]

    func testIdeasBecomeCheckedHouseholdDinnersThatPlanAndPriceLikeAnyOther() throws {
        let ideas = try DinnerIdeas.parse(reply([good]), text: request)
        XCTAssertEqual(ideas.unmatchedFoods, ["mushrooms"])
        let dinner = try XCTUnwrap(ideas.dinners.first)
        XCTAssertEqual(dinner.name, "Garlic tilapia bowls")
        XCTAssertEqual(dinner.suggestedByAI, true)
        XCTAssertTrue(HouseholdDinner.isHousehold(dinner.id))
        defer { SundayPilot.householdDinners = [] }
        SundayPilot.householdDinners = [dinner]
        let menu = try SundayPilot.quote(slots: [dinner.id], people: 4, budgetCents: 4000, pantry: [:])
        XCTAssertNotNil(menu.basket.totals.subtotalCents, "The app prices it, not the AI")
        XCTAssertNotNil(WalmartCart.handoff(for: menu.basket), "Every grocery goes in the Walmart cart link")
    }

    func testInventedGroceriesOddAmountsExtraFieldsAndUnaskedPhrasesAreRefused() {
        var invented = good; invented["items"] = [["ingredientId": "saffron", "quarters": 1], ["ingredientId": "rice", "quarters": 1]]
        var halfPepper = good; halfPepper["items"] = [["ingredientId": "pepper", "quarters": 2], ["ingredientId": "rice", "quarters": 1]]
        var priced = good; priced["priceCents"] = 300
        for bad in [reply([invented]), reply([halfPepper]), reply([priced]), reply([good], unmatched: ["caviar"]),
                    reply(Array(repeating: good, count: 4)), Data("{}".utf8)] {
            XCTAssertThrowsError(try DinnerIdeas.parse(bad, text: request))
        }
        XCTAssertEqual(try DinnerIdeas.parse(reply([], unmatched: []), text: request).dinners, [], "No ideas is an honest answer")
    }
}

extension DinnerIdeasTests {
    func testRejectsNonIntegerFieldsAndDuplicateUnmatchedPhrases() {
        var decimal = good
        decimal["servings"] = 2.5
        var boolean = good
        boolean["servings"] = true
        var zero = good
        zero["items"] = [["ingredientId": "tilapia", "quarters": 0], ["ingredientId": "rice", "quarters": 1]]
        for invalid in [reply([decimal]), reply([boolean]), reply([zero]), reply([good], unmatched: ["mushrooms", "MUSHROOMS"])] {
            XCTAssertThrowsError(try DinnerIdeas.parse(invalid, text: request))
        }
    }

    func testDropsRepeatedAndCatalogDuplicateIdeas() throws {
        var namedLikeSample = good
        namedLikeSample["name"] = "FISH TACOS"
        let ideas = try DinnerIdeas.parse(reply([good, good, namedLikeSample]), text: request)
            .removingCatalogDuplicates(SundayPilot.sampleCatalog)
        XCTAssertEqual(ideas.dinners.map(\.name), ["Garlic tilapia bowls"])
        XCTAssertEqual(ideas.unmatchedFoods, ["mushrooms"])
    }
}
