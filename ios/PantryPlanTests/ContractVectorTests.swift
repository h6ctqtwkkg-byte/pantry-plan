import XCTest
@testable import PantryPlan

/// The same vector files as test/contracts.test.js, so native and JS can't drift apart.
final class ContractVectorTests: XCTestCase {
    private func vectors(_ name: String) throws -> [String: Any] {
        let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("contracts/vectors/\(name)")
        return try XCTUnwrap(JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
    }

    func testStoreQuoteVectors() throws {
        let v = try vectors("store-quote.v1.json")
        let ingredient = try XCTUnwrap(v["ingredient"] as? [String: Any])
        let unit = try XCTUnwrap(IngredientUnit(rawValue: ingredient["unit"] as! String))
        let ctx = try XCTUnwrap(v["context"] as? [String: Any])
        let store = try XCTUnwrap(ctx["store"] as? [String: String])
        let context = StoreContext(retailer: store["retailer"]!, storeId: store["storeId"]!, zip: store["zip"]!)
        let now = try XCTUnwrap(parseQuoteTime(ctx["now"]))
        let cases = try XCTUnwrap(v["cases"] as? [[String: Any]])
        XCTAssertGreaterThan(cases.count, 30)
        for c in cases {
            let name = c["name"] as! String
            let over = c["context"] as? [String: Any] ?? [:]
            let trust = QuoteTrust(allowFixtures: over["allowFixtures"] as? Bool ?? (ctx["allowFixtures"] as! Bool),
                                   authorizedProviders: Set(over["authorizedProviders"] as? [String] ?? []),
                                   maxAgeSeconds: jsonInt(ctx["maxAgeSeconds"])!)
            let r = assessStoreQuote(c["quote"], ingredientId: ingredient["id"] as! String, unit: unit, context: context,
                                     trust: trust, nowSeconds: now, packages: jsonInt(c["packages"]))
            XCTAssertEqual(r.state.rawValue, c["expect"] as? String, name)
            XCTAssertEqual(r.quote != nil, r.state == .confirmed, name)
        }
    }

    func testMealDraftVectors() throws {
        let v = try vectors("meal-draft.v1.json")
        let ctx = try XCTUnwrap(v["context"] as? [String: Any])
        let data = try JSONSerialization.data(withJSONObject: ctx["ingredients"]!)
        struct Ing: Decodable { let id, name, unit: String }
        let ingredients = try JSONDecoder().decode([Ing].self, from: data).map {
            Ingredient(id: $0.id, name: $0.name, unit: IngredientUnit(rawValue: $0.unit)!, product: Product(name: $0.name, label: "", packageQty: 1, priceCents: nil))
        }
        let recipes = try JSONDecoder().decode([Recipe].self, from: JSONSerialization.data(withJSONObject: ctx["recipes"]!))
        let cases = try XCTUnwrap(v["cases"] as? [[String: Any]])
        XCTAssertGreaterThan(cases.count, 30)
        for c in cases {
            let name = c["name"] as! String
            let over = c["contextOverride"] as? [String: Any] ?? [:]
            let context = DraftContext(ingredients: ingredients, recipes: recipes, excludedIngredientIds: over["excludedIngredientIds"] as? [String] ?? [])
            let expect = c["expect"] as! String
            do {
                let d = try validateMealDraft(c["draft"]!, context: context)
                XCTAssertEqual(expect, "ok", name)
                let shape = c["shape"] as! [String: Any]
                XCTAssertEqual(d.candidates.count, jsonInt(shape["candidates"]), name)
                XCTAssertEqual(d.candidates.filter(\.adapted).count, jsonInt(shape["adapted"]), name)
            } catch let e as DraftError {
                XCTAssertEqual(e.code, expect, name)
            }
        }
    }
}
