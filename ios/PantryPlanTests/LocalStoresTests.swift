import XCTest
@testable import PantryPlan

final class LocalStoresTests: XCTestCase {
    func testKrogerMatchesStorePackagesToTheAmountLeftAfterPantry() throws {
        let basket = try basketForSlots(SampleData.catalog, slots: ["egg-fried-rice", "egg-fried-rice"],
                                        people: 4, budgetCents: 6000, pantry: ["rice": 100])
        let rice = KrogerProduct(upc: "0001111040101", name: "White rice", size: "1 lb", priceCents: 259, variableWeight: false)
        let match = try XCTUnwrap(rice.match(for: basket.line("rice")))
        XCTAssertEqual(match.packageQty, 454)
        XCTAssertEqual(match.packs, 2)
        XCTAssertEqual(match.totalCents, 518)
    }

    func testKrogerSkipsVariableWeightsAndAmbiguousPackages() throws {
        let basket = try basketForSlots(SampleData.catalog, slots: ["chicken-rice-bowls"], people: 2, budgetCents: 6000, pantry: [:])
        let line = basket.line("chicken-breast")
        for (size, variableWeight) in [("1 lb", true), ("about 1 lb", false), ("2 x 1 lb", false), ("3 ct", false)] {
            let product = KrogerProduct(upc: "0001111040101", name: "Chicken", size: size, priceCents: 499, variableWeight: variableWeight)
            XCTAssertNil(product.match(for: line), size)
        }
    }

    func testKrogerSuggestionRanksByFullPackCostAndSkipsUsedProducts() throws {
        let basket = try basketForSlots(SampleData.catalog, slots: ["egg-fried-rice", "egg-fried-rice"],
                                        people: 4, budgetCents: 6000, pantry: ["rice": 100])
        let line = basket.line("rice")
        let rule = try XCTUnwrap(KrogerSuggestionRule.byIngredient[line.ingredientId])
        let small = KrogerProduct(upc: "0001111040101", name: "Long Grain White Rice", size: "1 lb", priceCents: 259, variableWeight: false)
        let large = KrogerProduct(upc: "0001111040102", name: "Long Grain White Rice", size: "2 lb", priceCents: 449, variableWeight: false)
        let instant = KrogerProduct(upc: "0001111040103", name: "Instant White Rice", size: "2 lb", priceCents: 199, variableWeight: false)
        let vinegar = KrogerProduct(upc: "0001111040104", name: "White Rice Vinegar", size: "16 oz", priceCents: 99, variableWeight: false)
        let products = [small, instant, vinegar, large]

        let suggested = try XCTUnwrap(rule.bestMatch(for: line, products: products, excluding: []))
        XCTAssertEqual(suggested.product, large)
        XCTAssertEqual(suggested.packs, 1)
        XCTAssertEqual(suggested.totalCents, 449)

        let alternate = try XCTUnwrap(rule.bestMatch(for: line, products: products, excluding: [large.upc]))
        XCTAssertEqual(alternate.product, small)
        XCTAssertEqual(alternate.packs, 2)
        XCTAssertNil(rule.bestMatch(for: line, products: products, excluding: [large.upc, small.upc]))
    }

    func testKrogerLeavesAmbiguousCanAndPackCountsForManualReview() throws {
        let basket = try basketForSlots(SampleData.catalog, slots: ["bean-quesadillas", "bean-quesadillas"],
                                        people: 1, budgetCents: 6000, pantry: [:])
        let beans = basket.line("black-beans")
        let beanRule = try XCTUnwrap(KrogerSuggestionRule.byIngredient[beans.ingredientId])
        let dry = KrogerProduct(upc: "0001111040101", name: "Dried Black Beans", size: "16 oz", priceCents: 109, variableWeight: false)
        let canned = KrogerProduct(upc: "0001111040102", name: "Canned Black Beans", size: "15 oz", priceCents: 159, variableWeight: false)
        XCTAssertNil(beanRule.bestMatch(for: beans, products: [dry], excluding: []))
        XCTAssertEqual(beanRule.bestMatch(for: beans, products: [dry, canned], excluding: [])?.packs, 1)

        let tortillas = basket.line("tortillas")
        let tortillaRule = try XCTUnwrap(KrogerSuggestionRule.byIngredient[tortillas.ingredientId])
        let uncounted = KrogerProduct(upc: "0001111040103", name: "Flour Tortillas", size: "1 pack", priceCents: 299, variableWeight: false)
        XCTAssertNil(tortillaRule.bestMatch(for: tortillas, products: [uncounted], excluding: []))
    }
}
