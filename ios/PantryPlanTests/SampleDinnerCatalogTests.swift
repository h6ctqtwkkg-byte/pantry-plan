import XCTest
@testable import PantryPlan

final class SampleDinnerCatalogTests: XCTestCase {
    func testEveryBundledDinnerScalesPricesAndMapsToTheSameRetailPackages() throws {
        let catalog = SundayPilot.sampleCatalog
        XCTAssertEqual(Set(catalog.recipes.map(\.id)).count, catalog.recipes.count)
        XCTAssertEqual(Set(catalog.recipes.map(\.name)).count, catalog.recipes.count)
        XCTAssertEqual(Set(DinnerDetails.samples.keys), Set(catalog.recipes.map(\.id)))
        XCTAssertEqual(Set(ExtraSampleDinners.recipes.map(\.id)), Set(ExtraSampleDinners.styles.keys))
        for recipe in catalog.recipes {
            XCTAssertEqual(recipe.servings, 2, recipe.id)
            XCTAssertFalse(recipe.ingredients.isEmpty, recipe.id)
            XCTAssertEqual(Set(recipe.ingredients.map(\.ingredientId)).count, recipe.ingredients.count, recipe.id)
            let steps = sundayCookingSteps(recipe.id)
            XCTAssertGreaterThanOrEqual(steps.count, 3, recipe.id)
            XCTAssertTrue(steps.allSatisfy { !$0.isEmpty && $0.count < 400 }, recipe.id)
            if ["tuna-casserole", "baked-turkey-penne", "turkey-bean-enchiladas"].contains(recipe.id) {
                XCTAssertTrue(steps.last?.contains("165°F") == true, recipe.id)
            }
            let instructions = steps.joined()
            let ingredients = Set(recipe.ingredients.map(\.ingredientId))
            if !ingredients.isDisjoint(with: ["chicken", "chicken-thighs", "ground-turkey", "meatballs"]) {
                XCTAssertTrue(instructions.contains("165°F"), recipe.id)
            }
            if ingredients.contains("ground-beef") { XCTAssertTrue(instructions.contains("160°F"), recipe.id) }
            if ingredients.contains("tilapia") { XCTAssertTrue(instructions.contains("145°F"), recipe.id) }
            for people in 1...8 {
                let result = try SundayPilot.quote(slots: [recipe.id], people: people, budgetCents: 4_000, pantry: [:], catalog: catalog)
                let basket = result.basket
                XCTAssertEqual(basket.meals.first?.servings, people, recipe.id)
                XCTAssertNotNil(basket.totals.subtotalCents, recipe.id)
                let handoff = try XCTUnwrap(WalmartCart.handoff(for: basket))
                XCTAssertTrue(handoff.unmatched.isEmpty, recipe.id)
                for line in basket.lines {
                    let item = try XCTUnwrap(handoff.items.first { $0.ingredientId == line.id })
                    XCTAssertGreaterThan(line.needed, 0, recipe.id)
                    XCTAssertEqual(line.packages, item.quantity, recipe.id)
                    XCTAssertGreaterThanOrEqual(line.packages * line.packageQty, line.needed, recipe.id)
                }
            }
        }
    }
}

extension SampleDinnerCatalogTests {
    func testCombinedPackagesCompareTheSameDinnersAndServings() throws {
        let slots = ["fajitas", "burrito-bowls", "fried-rice"]
        let catalog = SundayPilot.sampleCatalog
        for people in [1, 2, 5, 8] {
            let standalone = try slots.map {
                try SundayPilot.quote(slots: [$0], people: people, budgetCents: 4_000, pantry: [:], catalog: catalog)
                    .basket.purchaseLines.reduce(0) { $0 + $1.packages }
            }.reduce(0, +)
            let combined = try SundayPilot.quote(slots: slots, people: people, budgetCents: 4_000, pantry: [:], catalog: catalog)
                .basket.purchaseLines.reduce(0) { $0 + $1.packages }
            XCTAssertEqual(try SundayPilot.sharedPackagesSaved(slots: slots, people: people, catalog: catalog), standalone - combined)
        }
        XCTAssertGreaterThan(try SundayPilot.sharedPackagesSaved(slots: slots, people: 2, catalog: catalog), 0)
    }
}
