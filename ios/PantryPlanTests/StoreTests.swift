import XCTest
@testable import PantryPlan

final class StoreTests: XCTestCase {
    private let sample = SampleData.catalog
    private let book = [
        "rice": PriceEntry(packageQty: 907, priceCents: 250, observedOn: "2026-10-30", store: "Walmart"),
        "eggs": PriceEntry(packageQty: 12, priceCents: 300, observedOn: "2026-10-30", store: "Walmart")]

    private func recordedWeek() throws -> SavedWeek {
        try makeWeek(id: "r1", name: "Recorded", savedAt: "2026-11-01T00:00:00Z", priceMode: .recorded,
                     priceCatalog: buildCatalog(sample, mode: .recorded, priceBook: book), slots: ["egg-fried-rice", "egg-fried-rice"],
                     people: 2, budgetCents: 5000, pantry: [:], checks: [:])
    }
    private func demoWeek() throws -> SavedWeek {
        try makeWeek(id: "d1", name: "Demo", savedAt: "2026-11-01T00:00:00Z", priceMode: .demo,
                     priceCatalog: buildCatalog(sample, mode: .demo), slots: ["lentil-soup", "turkey-pasta"],
                     people: 3, budgetCents: 5000, pantry: [:], checks: [:])
    }
    private func idx(_ w: SavedWeek, _ id: String) -> Int { w.catalog.ingredients.firstIndex { $0.id == id }! }

    // MARK: Fresh start, recorded mode

    func testFreshDataHasEmptyPantryAndDemoMode() {
        let d = defaultData()
        XCTAssertTrue(d.pantry.isEmpty)
        XCTAssertEqual(d.settings.priceMode, .demo)
        XCTAssertNil(d.plan)
    }

    func testRecordedModeStartsUnknownWithNoDemoFallback() {
        for i in buildCatalog(sample, mode: .recorded, priceBook: [:]).ingredients {
            XCTAssertNil(i.product.priceCents, i.id); XCTAssertFalse(i.product.packageKnown); XCTAssertEqual(i.product.source, .recorded)
        }
        let c = buildCatalog(sample, mode: .recorded, priceBook: [
            "eggs": PriceEntry(packageQty: 12, priceCents: 300, observedOn: nil, store: "Walmart")])
        XCTAssertNil(c.ingredients.first { $0.id == "eggs" }!.product.priceCents, "undated price stays unknown")
    }

    func testPriceEntryRules() {
        XCTAssertThrowsError(try validatePriceEntry(PriceEntry(packageQty: 0, priceCents: nil, observedOn: nil, store: "")))
        XCTAssertThrowsError(try validatePriceEntry(PriceEntry(packageQty: 10, priceCents: 100, observedOn: nil, store: "")))
        XCTAssertThrowsError(try validatePriceEntry(PriceEntry(packageQty: nil, priceCents: 100, observedOn: "2026-10-01", store: "")))
        XCTAssertThrowsError(try validatePriceEntry(PriceEntry(packageQty: 10, priceCents: 100, observedOn: "2026-02-30", store: "")))
        XCTAssertThrowsError(try validatePriceEntry(PriceEntry(packageQty: 10, priceCents: 100, observedOn: "2026-12-01", store: ""), today: "2026-11-01"))
        XCTAssertEqual(try validatePriceEntry(PriceEntry(packageQty: nil, priceCents: nil, observedOn: nil, store: "")).store, "Walmart")
    }

    // MARK: QA-002 (2) checklist identity

    func testCheckKeyIncludesSourceAndPackageSize() throws {
        func riceLine(_ c: Catalog) throws -> (BasketLine, Product) {
            let b = try basketForSlots(c, slots: ["egg-fried-rice"], people: 2, budgetCents: 9999, pantry: [:])
            return (b.line("rice"), c.ingredients.first { $0.id == "rice" }!.product)
        }
        let a = try riceLine(buildCatalog(sample, mode: .recorded, priceBook: ["rice": PriceEntry(packageQty: 907, priceCents: 250, observedOn: "2026-10-30", store: "W")]))
        let b = try riceLine(buildCatalog(sample, mode: .recorded, priceBook: ["rice": PriceEntry(packageQty: 2000, priceCents: 400, observedOn: "2026-10-30", store: "W")]))
        let d = try riceLine(buildCatalog(sample, mode: .demo))
        XCTAssertEqual(a.0.packages, 1); XCTAssertEqual(b.0.packages, 1)
        XCTAssertNotEqual(checkKey(a.0, a.1), checkKey(b.0, b.1))
        XCTAssertNotEqual(checkKey(d.0, d.1), checkKey(a.0, a.1))
        let u = try riceLine(buildCatalog(sample, mode: .recorded, priceBook: [:]))
        XCTAssertEqual(checkKey(u.0, u.1), "recorded|rice|unknown-need\(u.0.toBuy)")
    }

    // MARK: QA-002 (4) saved-week consistency

    func testValidWeeksPassAndReproduceTheirBasket() throws {
        let w = try demoWeek()
        XCTAssertNoThrow(try validateWeek(w))
        XCTAssertNoThrow(try validateWeek(try recordedWeek()))
        let live = try basketForSlots(buildCatalog(sample, mode: .demo), slots: ["lentil-soup", "turkey-pasta"], people: 3, budgetCents: 5000, pantry: [:])
        XCTAssertEqual(try weekBasket(w).totals, live.totals)
    }

    func testRejectsMismatchedPriceProvenance() throws {
        var w = try recordedWeek()
        w.catalog.ingredients[idx(w, "rice")].product = buildCatalog(sample, mode: .demo).ingredients.first { $0.id == "rice" }!.product
        XCTAssertThrowsError(try validateWeek(w))
        var d = try demoWeek()
        d.catalog.ingredients[idx(d, "lentils")].product.source = .recorded
        XCTAssertThrowsError(try validateWeek(d))
        var d2 = try demoWeek()
        d2.catalog.ingredients[idx(d2, "lentils")].product.observedOn = "2026-10-01"
        XCTAssertThrowsError(try validateWeek(d2))
    }

    func testRejectsUndatedUnsizedOrFutureRecordedPrices() throws {
        var a = try recordedWeek(); a.catalog.ingredients[idx(a, "rice")].product.observedOn = nil
        XCTAssertThrowsError(try validateWeek(a))
        var b = try recordedWeek(); b.catalog.ingredients[idx(b, "rice")].product.packageKnown = false
        XCTAssertThrowsError(try validateWeek(b))
        var c = try recordedWeek(); c.catalog.ingredients[idx(c, "rice")].product.observedOn = "2999-01-01"
        XCTAssertThrowsError(try validateWeek(c))
        var e = try recordedWeek(); e.catalog.ingredients[idx(e, "soy-sauce")].product.observedOn = "2026-10-01"
        XCTAssertThrowsError(try validateWeek(e))
        var f = try recordedWeek(); f.catalog.ingredients[idx(f, "soy-sauce")].product.packageQty = 5
        XCTAssertThrowsError(try validateWeek(f))
    }

    func testRejectsBrokenDinnerStructure() throws {
        var a = try demoWeek(); a.catalog.recipes[0].servings = 7
        XCTAssertThrowsError(try validateWeek(a))
        var b = try demoWeek(); b.catalog.recipes[1].dinner = 1
        XCTAssertThrowsError(try validateWeek(b))
        var c = try demoWeek(); c.recipeIds = [c.recipeIds[0]]
        XCTAssertThrowsError(try validateWeek(c))
        var d = try demoWeek(); d.recipeIds.reverse()
        XCTAssertThrowsError(try validateWeek(d))
        var e = try demoWeek(); e.catalog.recipes[0].id = "dinner-1:other"; e.recipeIds[0] = "dinner-1:other"
        XCTAssertThrowsError(try validateWeek(e))
    }

    func testSnapshotsAreIsolatedValues() throws {
        var pantry = ["rice": 1000]
        let w = try makeWeek(id: "w", name: "W", savedAt: "2026-11-01T00:00:00Z", priceMode: .demo,
                             priceCatalog: buildCatalog(sample, mode: .demo), slots: ["egg-fried-rice"], people: 2,
                             budgetCents: 5000, pantry: pantry, checks: ["a": true])
        pantry["rice"] = 0
        XCTAssertEqual(w.pantry["rice"], 1000)
        let n = startNewWeek(AppData(pantry: ["rice": 5], plan: PlanState(slots: ["lentil-soup"], people: 2, auto: true, createdAt: "x", past: []), checks: ["k": true], weeks: [w]))
        XCTAssertNil(n.plan); XCTAssertTrue(n.checks.isEmpty); XCTAssertEqual(n.pantry, ["rice": 5]); XCTAssertEqual(n.weeks.count, 1)
    }

    // MARK: Backups

    func testRoundTripAndFutureDatedCurrentPrices() throws {
        var d = defaultData()
        d.weeks = [try demoWeek()]
        d.priceBook = ["rice": PriceEntry(packageQty: 907, priceCents: 250, observedOn: localTodayISO(), store: "Walmart")]
        XCTAssertEqual(try importBackup(encodeData(d), catalog: sample), try validateData(d, catalog: sample))
        d.priceBook["rice"]?.observedOn = "2999-12-31"
        XCTAssertThrowsError(try importBackup(encodeData(d), catalog: sample))
        XCTAssertThrowsError(try validateData(d, catalog: sample, today: "2026-11-01"))
    }

    func testRejectsInvalidBackups() throws {
        XCTAssertThrowsError(try importBackup(Data("not json".utf8), catalog: sample))
        XCTAssertThrowsError(try importBackup(Data(), catalog: sample))
        var bad = defaultData(); bad.schema = "other"
        XCTAssertThrowsError(try importBackup(encodeData(bad), catalog: sample))
        var bad2 = defaultData(); bad2.settings.people = 99
        XCTAssertThrowsError(try importBackup(encodeData(bad2), catalog: sample))
        var bad3 = defaultData(); bad3.pantry = ["unicorn": 1]
        XCTAssertThrowsError(try importBackup(encodeData(bad3), catalog: sample))
        let fractional = String(decoding: try encodeData(defaultData()), as: UTF8.self).replacingOccurrences(of: "\"people\":2", with: "\"people\":2.5")
        XCTAssertThrowsError(try importBackup(Data(fractional.utf8), catalog: sample))
    }

    /// A backup exported by the Pantry Plan web app (generated from src/store.js) imports natively.
    func testImportsWebAppBackup() throws {
        let d = try importBackup(Data(WebFixture.backup.utf8), catalog: sample, today: "2026-11-01")
        XCTAssertEqual(d.settings.priceMode, .recorded)
        XCTAssertEqual(d.settings.dinners, 5)
        XCTAssertEqual(d.priceBook["rice"]?.priceCents, 250)
        XCTAssertEqual(d.pantry, ["eggs": 6])
        XCTAssertEqual(d.plan?.slots, ["egg-fried-rice", "lentil-soup"])
        XCTAssertEqual(d.weeks.count, 1)
        XCTAssertNil(d.weeks[0].packPrices)
        let b = try weekBasket(d.weeks[0])
        XCTAssertEqual(b.totals.knownSubtotalCents, 1932) // same value the web app computes
        XCTAssertEqual(b.purchaseLines.count, 8)
        // Native export keeps explicit nulls, matching the web format.
        let text = String(decoding: try encodeData(d), as: UTF8.self)
        XCTAssertTrue(text.contains("\"observedOn\":null"))
    }

    func testCorruptFileRecoversAndKeepsCopy() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = dir.appendingPathComponent("data.json")
        try Data("{broken".utf8).write(to: url)
        let r = loadData(from: url, catalog: sample)
        XCTAssertTrue(r.recovered)
        XCTAssertNil(r.data.plan)
        XCTAssertEqual(try Data(contentsOf: url.appendingPathExtension("corrupt")), Data("{broken".utf8))
        XCTAssertFalse(loadData(from: dir.appendingPathComponent("missing.json"), catalog: sample).recovered)
    }
}
