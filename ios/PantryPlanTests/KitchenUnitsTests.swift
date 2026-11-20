import XCTest
@testable import PantryPlan

final class KitchenUnitsTests: XCTestCase {
    func testCookingAmountsReadInKitchenUnitsNeverGrams() {
        XCTAssertEqual(qtyText(340, .g, ingredientID: "chicken"), "12 oz")
        XCTAssertEqual(qtyText(680, .g, ingredientID: "chicken"), "1½ lb")
        XCTAssertEqual(qtyText(227, .g, ingredientID: "ground-beef"), "8 oz")
        XCTAssertEqual(qtyText(454, .g, ingredientID: "potatoes"), "1 lb")
        XCTAssertEqual(qtyText(2268, .g, ingredientID: "potatoes"), "5 lb")
        XCTAssertEqual(qtyText(185, .g, ingredientID: "rice"), "1 cup")
        XCTAssertEqual(qtyText(370, .g, ingredientID: "rice"), "2 cups")
        XCTAssertEqual(qtyText(57, .g, ingredientID: "cheese"), "½ cup")
        XCTAssertEqual(qtyText(21, .g, ingredientID: "taco-seasoning"), "2⅓ tbsp")
        XCTAssertEqual(qtyText(5, .g, ingredientID: "cajun-seasoning"), "2 tsp")
        XCTAssertEqual(qtyText(212, .g, ingredientID: "black-beans"), "½ can")
        XCTAssertEqual(qtyText(425, .g, ingredientID: "black-beans"), "1 can")
        XCTAssertEqual(qtyText(15, .ml, ingredientID: "oil"), "1 tbsp")
        XCTAssertEqual(qtyText(45, .ml, ingredientID: "soy-sauce"), "3 tbsp")
        XCTAssertEqual(qtyText(60, .ml, ingredientID: "soy-sauce"), "¼ cup")
        XCTAssertEqual(qtyText(1419, .ml, ingredientID: "oil"), "48 fl oz")
        XCTAssertEqual(qtyText(6, .count, ingredientID: "eggs"), "6 ct")
        for grams in stride(from: 1, through: 5000, by: 37) {
            for id in ["chicken", "rice", "salsa", "taco-seasoning", "black-beans", "unknown"] {
                let text = qtyText(grams, .g, ingredientID: id)
                XCTAssertFalse(text.hasSuffix(" g"), "\(grams) \(id): \(text)")
                XCTAssertFalse(text.hasPrefix("0 "), "\(grams) \(id): \(text)")
            }
        }
    }

    func testTypedOuncesBecomeWholeGrams() {
        XCTAssertEqual(baseUnits(fromOunces: "12", unit: .g), 340)
        XCTAssertEqual(baseUnits(fromOunces: "1.5", unit: .g), 43)
        XCTAssertEqual(baseUnits(fromOunces: "5", unit: .ml), 148)
        XCTAssertNil(baseUnits(fromOunces: "abc", unit: .g))
        XCTAssertEqual(ouncesText(grams: 340), "12")
        XCTAssertEqual(ouncesText(grams: 43), "1.5")
    }
}
