import XCTest
@testable import PantryPlan

/// Quotes here are fictional fixtures on a fixed clock. They test the rules, not any store.
@MainActor
final class StoreReadinessTests: XCTestCase {
    private let context = StoreContext(retailer: "Example Mart (fictional)", storeId: "EX-100", zip: "00000")
    private let nowText = "2026-11-02T12:00:00Z"
    private var nowSeconds: Int { parseQuoteTime(nowText)! }

    private func quote(_ ing: Ingredient, source: String = "fixture", providerId: String = "fictional-fixture", storeId: String = "EX-100",
                       fetchedAt: String = "2026-11-02T11:45:00Z", availability: String = "available", priceCents: Any = 111,
                       packageQty: Any = 1000, kind: String = "fixed", maxQty: Any = NSNull()) -> [String: Any] {
        ["schemaVersion": 1, "source": source, "providerId": providerId,
         "store": ["retailer": context.retailer, "storeId": storeId, "zip": context.zip],
         "ingredientId": ing.id, "mappingReviewed": true,
         "product": ["productId": "EX-P-\(ing.id)", "offerId": "EX-O-\(ing.id)", "name": "Fictional \(ing.name)"],
         "package": ["kind": kind, "baseUnit": ing.unit.rawValue, "qty": packageQty, "label": "fictional pack"],
         "priceCents": priceCents, "observedAt": NSNull(), "fetchedAt": fetchedAt, "expiresAt": NSNull(),
         "availability": availability, "maxQty": maxQty]
    }

    /// A planned model with a fictional quote for every ingredient; `edit` changes one of them.
    private func model(trust: QuoteTrust = QuoteTrust(allowFixtures: true), edit: ((inout [String: Any], [String: Ingredient]) -> Void)? = nil) -> AppModel {
        let m = AppModel(url: nil, now: { [nowText] in ISO8601DateFormatter().date(from: nowText)! })
        var quotes: [String: Any] = [:]
        for ing in m.sample.ingredients { quotes[ing.id] = quote(ing) }
        edit?(&quotes, Dictionary(uniqueKeysWithValues: m.sample.ingredients.map { ($0.id, $0) }))
        m.storeConnection = StoreConnection(context: context, trust: trust, quotes: quotes)
        m.runPlanner()
        return m
    }

    private func firstPurchased(_ m: AppModel) -> String { m.currentBasket!.purchaseLines[0].ingredientId }

    func testNoConnectionNeverConfirmsAndNeverUsesSampleOrRecordedPrices() throws {
        let m = AppModel(url: nil)
        try m.savePrice("rice", packageText: "907", priceText: "2.50", seenOn: Date(), store: "Walmart")
        m.runPlanner()
        let r = try XCTUnwrap(m.storeReadiness)
        XCTAssertFalse(r.connected)
        XCTAssertEqual(r.sourceLabel, "Not connected")
        XCTAssertFalse(r.budgetConfirmed)
        XCTAssertTrue(r.lines.allSatisfy { $0.state == .missing && $0.quote == nil })
        XCTAssertEqual(r.basket?.totals.knownSubtotalCents, 0, "demo and recorded prices never fall into store mode")
        XCTAssertEqual(r.basket?.budget.status, .unknown)
        XCTAssertFalse(r.checkout.available)
        XCTAssertEqual(m.currentBasket?.budget.status, .within, "the chosen price source's own basket is unaffected")
    }

    func testAllConfirmedPricesFromQuotesButCheckoutStaysUnavailable() throws {
        let m = model()
        let r = try XCTUnwrap(m.storeReadiness)
        XCTAssertTrue(r.budgetConfirmed)
        XCTAssertEqual(r.sourceLabel, "Test fixture (fictional)")
        XCTAssertFalse(r.checkout.available, "no retailer cart exists in this build")
        let basket = try XCTUnwrap(r.basket)
        for line in basket.purchaseLines {
            XCTAssertEqual(line.packageQty, 1000)
            XCTAssertEqual(line.lineTotalCents, line.packages * 111)
        }
        XCTAssertEqual(basket.totals.missingPriceCount, 0)
    }

    func testBlockedQuotesNeverConfirmTheBudget() throws {
        let cases: [(String, QuoteState, (Ingredient) -> Any?)] = [
            ("missing", .missing, { _ in nil }),
            ("wrong store", .wrongStore, { self.quote($0, storeId: "EX-200") }),
            ("stale", .expired, { self.quote($0, fetchedAt: "2026-11-02T09:00:00Z") }),
            ("unavailable", .unavailable, { self.quote($0, availability: "unavailable") }),
            ("availability unknown", .unknownAvailability, { self.quote($0, availability: "unknown") }),
            ("price unknown", .unknownPrice, { self.quote($0, priceCents: NSNull()) }),
            ("variable weight", .unsupportedPackage, { self.quote($0, packageQty: NSNull(), kind: "variable_weight") }),
            ("malformed", .invalid, { self.quote($0, priceCents: 1.99) }),
            ("claims live", .untrusted, { self.quote($0, source: "authorized_api", providerId: "unapproved") }),
        ]
        let target = model().currentBasket!.purchaseLines[0].ingredientId
        for (name, state, make) in cases {
            let m = model { q, ings in q[target] = make(ings[target]!) }
            let r = try XCTUnwrap(m.storeReadiness, name)
            XCTAssertFalse(r.budgetConfirmed, name)
            XCTAssertEqual(r.lines.first { $0.ingredientId == target }?.state, state, name)
            XCTAssertNil(r.basket?.totals.subtotalCents, name)
            XCTAssertNotEqual(r.basket?.budget.status, .within, name)
            XCTAssertEqual(r.blockedLines.map(\.ingredientId), [target], name)
        }
    }

    func testOrderLimitBlocksOnlyWhenPackagesExceedIt() throws {
        let line = model().currentBasket!.purchaseLines.max { $0.toBuy < $1.toBuy }!
        XCTAssertGreaterThanOrEqual(line.toBuy, 2)
        // A 1-unit package makes the package count equal the amount to buy.
        func run(maxQty: Int) throws -> StoreReadiness {
            let m = model { q, ings in q[line.ingredientId] = self.quote(ings[line.ingredientId]!, packageQty: 1, maxQty: maxQty) }
            return try XCTUnwrap(m.storeReadiness)
        }
        let over = try run(maxQty: line.toBuy - 1)
        XCTAssertEqual(over.lines.first { $0.ingredientId == line.ingredientId }?.state, .exceedsMax)
        XCTAssertFalse(over.budgetConfirmed)
        XCTAssertNil(over.basket?.totals.subtotalCents, "an over-limit item has no confirmed price")
        let fits = try run(maxQty: line.toBuy)
        XCTAssertEqual(fits.lines.first { $0.ingredientId == line.ingredientId }?.state, .confirmed)
        XCTAssertTrue(fits.budgetConfirmed)
    }

    func testOnlyAuthorizedProvidersCountAsApprovedData() throws {
        let trust = QuoteTrust(authorizedProviders: ["approved-test-provider"])
        let m = model(trust: trust) { q, ings in
            for (id, ing) in ings { q[id] = self.quote(ing, source: "authorized_api", providerId: "approved-test-provider") }
        }
        let r = try XCTUnwrap(m.storeReadiness)
        XCTAssertTrue(r.budgetConfirmed)
        XCTAssertEqual(r.sourceLabel, "Approved store data")
        XCTAssertFalse(r.checkout.available)
        XCTAssertFalse(try XCTUnwrap(model(trust: QuoteTrust()).storeReadiness).budgetConfirmed, "fixtures aren't trusted by default")
    }

    func testShippingDefaultsTrustNothing() {
        let t = QuoteTrust()
        XCTAssertFalse(t.allowFixtures)
        XCTAssertTrue(t.authorizedProviders.isEmpty)
        XCTAssertNil(AppModel(url: nil).storeConnection)
    }

    func testLegacyAndWebDataStayCompatible() throws {
        let web = try importBackup(Data(WebFixture.backup.utf8), catalog: SampleData.catalog)
        XCTAssertEqual(web.aiRecipes, [])
        let exported = try encodeData(web)
        XCTAssertFalse(String(decoding: exported, as: UTF8.self).contains("aiRecipes"), "unchanged format without AI recipes")
        XCTAssertEqual(try importBackup(exported, catalog: SampleData.catalog), web)
        XCTAssertEqual(try weekBasket(web.weeks[0]).totals.subtotalCents, 1932)
    }

    func testStoredAIRecipesAreValidated() throws {
        var d = defaultData()
        let good = Recipe(id: "ai-x", name: "X (AI-adapted)", servings: 2, ingredients: [RecipeItem(ingredientId: "rice", qty: 100)])
        d.aiRecipes = [good]
        XCTAssertEqual(try validateData(d, catalog: SampleData.catalog).aiRecipes, [good])
        for bad in [Recipe(id: "x", name: "X", servings: 2, ingredients: good.ingredients),
                    Recipe(id: "ai-x", name: "X", servings: 0, ingredients: good.ingredients),
                    Recipe(id: "ai-x", name: "X", servings: 2, ingredients: [RecipeItem(ingredientId: "saffron", qty: 1)]),
                    Recipe(id: "ai-x", name: "X", servings: 2, ingredients: [RecipeItem(ingredientId: "rice", qty: 20_001)])] {
            d.aiRecipes = [bad]
            XCTAssertThrowsError(try validateData(d, catalog: SampleData.catalog))
        }
        d.aiRecipes = []
        d.plan = PlanState(slots: ["ai-x"], people: 2, auto: true, createdAt: "2026-11-02T00:00:00Z", past: [])
        XCTAssertThrowsError(try validateData(d, catalog: SampleData.catalog), "a plan can't name a recipe that isn't stored")
    }
}
