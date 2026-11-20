import XCTest
@testable import PantryPlan

/// UI-state rules from QA-002, tested on the model with in-memory storage.
@MainActor
final class AppModelTests: XCTestCase {
    func testOptimisationClaimOnlyWhileInputsMatch() throws {
        let m = AppModel(url: nil)
        m.budgetText = "5"; m.commitBudget()
        let r = try XCTUnwrap(m.runPlanner())
        XCTAssertEqual(r.status, .over)
        XCTAssertEqual(m.currentRun?.status, .over)
        let first = m.data.plan!.slots[0]
        let other = m.sample.recipes.first { $0.id != first }!.id
        m.swap(dinner: 0, to: other)
        XCTAssertNil(m.currentRun, "claim must disappear after a swap")
        m.undo()
        XCTAssertEqual(m.currentRun?.status, .over, "undo back to the planned state matches again")
        m.setPantryText("rice", "100")
        XCTAssertNil(m.currentRun, "claim must disappear after a pantry edit")
    }

    func testInvalidPantryBlocksPlanning() throws {
        let m = AppModel(url: nil)
        m.runPlanner()
        let created = m.data.plan?.createdAt
        m.setPantryText("eggs", "1.5")
        XCTAssertNotNil(m.pantryErrors["eggs"])
        XCTAssertNil(m.data.pantry["eggs"], "invalid value is never saved")
        XCTAssertNil(m.runPlanner())
        XCTAssertTrue(m.planNeedsPantryFix)
        XCTAssertEqual(m.planError, "Fix the pantry amount for Eggs before planning.")
        XCTAssertEqual(m.data.plan?.createdAt, created, "existing plan unchanged")
        m.setPantryText("eggs", "2")
        XCTAssertNotNil(m.runPlanner())
        XCTAssertNil(m.planError)
    }

    func testInvalidBudgetIsNotSaved() {
        let m = AppModel(url: nil)
        m.budgetText = "12.345"; m.commitBudget()
        XCTAssertNotNil(m.budgetError)
        XCTAssertEqual(m.data.settings.budgetCents, 6000)
        XCTAssertNil(m.runPlanner())
    }

    func testRecordedPriceSavingRules() throws {
        let m = AppModel(url: nil)
        XCTAssertThrowsError(try m.savePrice("rice", packageText: "", priceText: "2.50", seenOn: Date(), store: "Walmart"))
        XCTAssertThrowsError(try m.savePrice("rice", packageText: "907", priceText: "2.50",
                                             seenOn: Date().addingTimeInterval(3 * 86_400), store: "Walmart"))
        try m.savePrice("rice", packageText: "907", priceText: "2.50", seenOn: Date(), store: "Walmart")
        XCTAssertEqual(m.data.priceBook["rice"]?.priceCents, 250)
        XCTAssertEqual(m.data.priceBook["rice"]?.observedOn, localTodayISO())
    }

    func testPackageWeightConvertsToWholeGrams() throws {
        XCTAssertEqual(try PackageWeightUnit.grams.packageQuantity("907"), 907)
        XCTAssertEqual(try PackageWeightUnit.ounces.packageQuantity(" 16 "), 454)
        XCTAssertEqual(try PackageWeightUnit.ounces.packageQuantity(".5"), 14)
        XCTAssertEqual(try PackageWeightUnit.pounds.packageQuantity("1"), 454)
        XCTAssertEqual(try PackageWeightUnit.pounds.packageQuantity("1.5"), 680)

        for input in ["", "0", "-1", "1e2", "1 oz", "1.2.3", "0.001", "400000"] {
            XCTAssertThrowsError(try PackageWeightUnit.ounces.packageQuantity(input), input)
        }
        XCTAssertThrowsError(try PackageWeightUnit.grams.packageQuantity("1.5"))
    }

    func testRecordedWeightIsStoredInGramsAndUsedByBasket() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("data.json")
        let model = AppModel(url: url)
        let today = Date()

        XCTAssertThrowsError(try model.savePrice("eggs", packageText: "12", priceText: "3.00",
                                                 seenOn: today, store: "Walmart", packageWeightUnit: .ounces))
        XCTAssertThrowsError(try model.savePrice("soy-sauce", packageText: "10", priceText: "2.00",
                                                 seenOn: today, store: "Walmart", packageWeightUnit: .pounds))
        XCTAssertNil(model.data.priceBook["eggs"])
        XCTAssertNil(model.data.priceBook["soy-sauce"])
        try model.savePrice("eggs", packageText: "12", priceText: "3.00", seenOn: today, store: "Walmart")
        try model.savePrice("soy-sauce", packageText: "296", priceText: "2.00", seenOn: today, store: "Walmart")
        try model.savePrice("rice", packageText: "1", priceText: "3.50",
                            seenOn: today, store: "Walmart", packageWeightUnit: .pounds)
        model.setPriceMode(.recorded)
        model.setPeople(4)
        model.setDinners(2)
        for recipe in model.sample.recipes where recipe.id != "egg-fried-rice" {
            model.setAllowed(recipe.id, false)
        }
        _ = try XCTUnwrap(model.runPlanner())

        let reopened = AppModel(url: url)
        XCTAssertEqual(reopened.data.priceBook["eggs"]?.packageQty, 12)
        XCTAssertEqual(reopened.data.priceBook["soy-sauce"]?.packageQty, 296)
        XCTAssertEqual(reopened.data.priceBook["rice"]?.packageQty, 454)
        let rice = try XCTUnwrap(reopened.currentBasket?.purchaseLines.first { $0.ingredientId == "rice" })
        XCTAssertEqual(rice.toBuy, 600)
        XCTAssertEqual(rice.packages, 2)
        XCTAssertEqual(rice.lineTotalCents, 700)
    }

    func testFailedPriceSaveCannotLeakIntoLaterSave() throws {
        let fileManager = FileManager.default
        let blockedParent = fileManager.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? fileManager.removeItem(at: blockedParent) }
        try fileManager.createDirectory(at: blockedParent, withIntermediateDirectories: true)
        let url = blockedParent.appendingPathComponent("data.json")
        let model = AppModel(url: url)
        try fileManager.removeItem(at: blockedParent)
        try Data().write(to: blockedParent)

        XCTAssertThrowsError(try model.savePrice("rice", packageText: "907", priceText: "2.50", seenOn: Date(), store: "Walmart"))
        XCTAssertTrue(model.saveFailed)
        XCTAssertNil(model.data.priceBook["rice"])

        try fileManager.removeItem(at: blockedParent)
        try model.savePrice("carrots", packageText: "450", priceText: "1.50", seenOn: Date(), store: "Walmart")
        XCTAssertFalse(model.saveFailed)
        let reopened = AppModel(url: url)
        XCTAssertEqual(reopened.data.priceBook["carrots"]?.priceCents, 150)
        XCTAssertNil(reopened.data.priceBook["rice"])
    }

    func testUnavailableStorageCannotOverwriteTripBeforeSuccessfulRetry() throws {
        let fileManager = FileManager.default
        let directory = fileManager.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? fileManager.removeItem(at: directory) }
        let url = directory.appendingPathComponent("data.json")
        try fileManager.createDirectory(at: url, withIntermediateDirectories: true)
        let model = AppModel(url: url)
        XCTAssertTrue(model.storageUnavailable)
        XCTAssertFalse(model.recovered)
        model.retryLoadingSavedData()
        XCTAssertTrue(model.storageUnavailable)

        let trip = AppModel(url: nil)
        let (rice, createdAt) = try planOneFriedRiceDinner(in: trip)
        try trip.saveShoppingPackPrice(for: rice, planCreatedAt: createdAt, packsText: "2", priceText: "3.50")
        try trip.saveExtraGrocery(name: "Milk", packsText: "1", priceText: "2.99")
        trip.setChecked(try XCTUnwrap(trip.data.extraGroceries.first).checkKey, true)
        let bytes = try trip.exportBackup()
        try fileManager.removeItem(at: url)
        try bytes.write(to: url)

        model.setPeople(8)
        model.setChecked("accidental-check", true)
        XCTAssertNil(model.runPlanner())
        XCTAssertThrowsError(try model.saveExtraGrocery(name: "New item", packsText: "1", priceText: ""))
        XCTAssertThrowsError(try model.importBackup(encodeData(defaultData())))
        XCTAssertEqual(try Data(contentsOf: url), bytes)
        XCTAssertTrue(model.storageUnavailable)

        model.retryLoadingSavedData()
        XCTAssertFalse(model.storageUnavailable)
        XCTAssertFalse(model.saveFailed)
        XCTAssertNil(model.planError)
        XCTAssertEqual(model.data, trip.data)
        XCTAssertEqual(model.budgetText, AppModel.centsText(trip.data.settings.budgetCents))
        XCTAssertEqual(try Data(contentsOf: url), bytes)
        model.setPeople(3)
        XCTAssertEqual(AppModel(url: url).data, model.data)
    }

    func testFailedCorruptCopyKeepsOriginalUntilRecoverySucceeds() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("data.json")
        let copy = url.appendingPathExtension("corrupt")
        try FileManager.default.createDirectory(at: copy, withIntermediateDirectories: true)
        let original = Data("{broken".utf8)
        try original.write(to: url)
        let blocked = AppModel(url: url)
        XCTAssertTrue(blocked.storageUnavailable)
        XCTAssertFalse(blocked.recovered)
        blocked.setPeople(2)
        XCTAssertEqual(try Data(contentsOf: url), original)

        try FileManager.default.removeItem(at: copy)
        blocked.retryLoadingSavedData()
        XCTAssertFalse(blocked.storageUnavailable)
        XCTAssertTrue(blocked.recovered)
        XCTAssertEqual(try Data(contentsOf: copy), original)
        blocked.setPeople(3)
        XCTAssertEqual(AppModel(url: url).data.settings.people, 3)
    }

    func testFailedBackupRestoreDoesNotReplaceCurrentTripOrLeakIntoLaterSave() throws {
        let fileManager = FileManager.default
        let directory = fileManager.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? fileManager.removeItem(at: directory) }
        let url = directory.appendingPathComponent("data.json")
        let model = AppModel(url: url)
        try model.saveExtraGrocery(name: "Milk", packsText: "2", priceText: "3.49")
        let before = model.data
        try fileManager.removeItem(at: url)
        try fileManager.createDirectory(at: url, withIntermediateDirectories: true)

        var imported = defaultData()
        imported.settings.people = 7
        XCTAssertThrowsError(try model.importBackup(encodeData(imported)))
        XCTAssertTrue(model.saveFailed)
        XCTAssertEqual(model.data, before)

        try fileManager.removeItem(at: url)
        model.setDinners(1)
        let reopened = AppModel(url: url)
        XCTAssertEqual(reopened.data.settings.people, before.settings.people)
        XCTAssertEqual(reopened.data.extraGroceries, before.extraGroceries)
        XCTAssertFalse(model.saveFailed)
    }

    func testFailedSavedPlanReuseKeepsPricesAndChecks() throws {
        let fileManager = FileManager.default
        let directory = fileManager.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? fileManager.removeItem(at: directory) }
        let url = directory.appendingPathComponent("data.json")
        let model = AppModel(url: url)
        let (rice, createdAt) = try planOneFriedRiceDinner(in: model)
        try model.saveShoppingPackPrice(for: rice, planCreatedAt: createdAt, packsText: "2", priceText: "3.50")
        let key = shoppingCheckKey(rice, model.product("rice"), packPrice: model.shoppingPackPrice(for: rice))
        model.setChecked(key, true)
        let saved = try model.saveWeek(named: "Rice week")
        let reviewed = try model.previewSavedPlan(saved.id)
        let before = model.data
        try fileManager.removeItem(at: url)
        try fileManager.createDirectory(at: url, withIntermediateDirectories: true)

        XCTAssertThrowsError(try model.useSavedPlan(reviewed))
        XCTAssertThrowsError(try model.saveWeek(named: "Another week"))
        XCTAssertTrue(model.saveFailed)
        XCTAssertEqual(model.data, before)
        XCTAssertTrue(model.isChecked(key))

        try fileManager.removeItem(at: url)
        try model.useSavedPlan(reviewed)
        XCTAssertFalse(model.saveFailed)
        XCTAssertNil(model.data.plan?.packPrices)
        XCTAssertFalse(model.isChecked(key))
        XCTAssertEqual(AppModel(url: url).data, model.data)
    }

    func testPackPricePreservesPickupOnlyForTheSamePackCount() throws {
        let model = AppModel(url: nil)
        let (rice, createdAt) = try planOneFriedRiceDinner(in: model)
        let product = model.product("rice")
        let catalogKey = checkKey(rice, product)
        let packs = String(rice.packages)
        model.setChecked(catalogKey, true)

        try model.saveShoppingPackPrice(for: rice, planCreatedAt: createdAt, packsText: packs, priceText: "3.50")
        let originalKey = shoppingCheckKey(rice, product, packPrice: model.shoppingPackPrice(for: rice))
        XCTAssertTrue(model.isChecked(originalKey))
        XCTAssertFalse(model.isChecked(catalogKey))

        try model.saveShoppingPackPrice(for: rice, planCreatedAt: createdAt, packsText: packs, priceText: "4.00")
        XCTAssertTrue(model.isChecked(originalKey))
        try model.clearShoppingPackPrice(for: rice, planCreatedAt: createdAt)
        XCTAssertTrue(model.isChecked(catalogKey))
        XCTAssertFalse(model.isChecked(originalKey))

        let morePacks = String(rice.packages + 1)
        try model.saveShoppingPackPrice(for: rice, planCreatedAt: createdAt, packsText: morePacks, priceText: "4.00")
        let changedKey = shoppingCheckKey(rice, product, packPrice: model.shoppingPackPrice(for: rice))
        XCTAssertFalse(model.isChecked(changedKey))
        model.setChecked(changedKey, true)

        try model.saveShoppingPackPrice(for: rice, planCreatedAt: createdAt, packsText: packs, priceText: "4.00")
        XCTAssertFalse(model.isChecked(originalKey))
        XCTAssertFalse(model.isChecked(changedKey))
        try model.clearShoppingPackPrice(for: rice, planCreatedAt: createdAt)
        XCTAssertFalse(model.isChecked(catalogKey))
    }

    func testSavedWeekKeepsManualPriceAndPickupWithoutReusingEither() throws {
        let model = AppModel(url: nil)
        let (rice, createdAt) = try planOneFriedRiceDinner(in: model)
        try model.saveShoppingPackPrice(for: rice, planCreatedAt: createdAt, packsText: "2", priceText: "3.50")
        let price = try XCTUnwrap(model.shoppingPackPrice(for: rice))
        let key = shoppingCheckKey(rice, model.product("rice"), packPrice: price)
        model.setChecked(key, true)
        model.setPeople(3)
        XCTAssertTrue(model.planIsStale)
        let saved = try model.saveWeek(named: "Manual prices")
        XCTAssertEqual(saved.people, 2)
        XCTAssertEqual(saved.packPrices, ["rice": price])
        XCTAssertTrue(model.isChecked(key, week: saved.id))

        model.startNewWeek()
        let backup = try importBackup(model.exportBackup(), catalog: model.sample)
        XCTAssertEqual(backup.weeks.first, saved)
        var mismatched = backup
        mismatched.weeks[0].packPrices?["rice"] = ShoppingPackPrice(amountNeeded: rice.toBuy + 1, packs: 2, pricePerPackCents: 350)
        XCTAssertThrowsError(try importBackup(encodeData(mismatched), catalog: model.sample))

        let preview = try model.previewSavedPlan(saved.id)
        try model.useSavedPlan(preview)
        XCTAssertNil(model.data.plan?.packPrices)
        XCTAssertFalse(model.isChecked(key))
        XCTAssertTrue(model.isChecked(key, week: saved.id))
    }

    func testPastPackPriceUsesNewestMatchingManualEntryWithoutChangingList() throws {
        let today = try XCTUnwrap(ISO8601DateFormatter().date(from: "2026-01-05T00:00:00Z"))
        let model = AppModel(url: nil, now: { today })
        let (rice, createdAt) = try planOneFriedRiceDinner(in: model)
        var noManualPrice = try model.saveWeek(named: "Catalog prices only")
        noManualPrice.savedAt = "2026-01-03T00:00:00Z"

        try model.saveShoppingPackPrice(for: rice, planCreatedAt: createdAt, packsText: "2", priceText: "3.50")
        var older = try model.saveWeek(named: "Older manual price")
        older.savedAt = "2026-01-02T00:45:00+02:00"
        try model.saveShoppingPackPrice(for: rice, planCreatedAt: createdAt, packsText: "2", priceText: "4.25")
        var newest = try model.saveWeek(named: "Newer manual price")
        newest.savedAt = "2026-01-01T23:00:00.500Z"
        var future = try model.saveWeek(named: "Future-dated entry")
        future.savedAt = "2026-01-06T00:00:00Z"

        var fixture = model.data
        fixture.plan?.packPrices = nil
        fixture.weeks = [older, noManualPrice, newest, future]
        try model.importBackup(encodeData(fixture))
        let before = model.data
        let suggestion = try XCTUnwrap(model.pastPackPrice(for: rice))
        XCTAssertEqual(suggestion.pricePerPackCents, 425)
        XCTAssertEqual(suggestion.weekName, newest.name)
        XCTAssertEqual(suggestion.savedAt, newest.savedAt)
        XCTAssertNil(model.shoppingPackPrice(for: rice))
        XCTAssertEqual(model.data, before)

        model.setPeople(3)
        XCTAssertNil(model.pastPackPrice(for: rice))
        model.setPeople(2)
        model.setPantryText("rice", "25")
        let adjusted = try XCTUnwrap(model.currentBasket?.purchaseLines.first { $0.ingredientId == "rice" })
        XCTAssertNil(model.pastPackPrice(for: rice))
        XCTAssertNil(model.pastPackPrice(for: adjusted))
    }

    func testPackCoverageWorksOutPacksShortfallAndLeftover() throws {
        // 500 g of rice against a 16 oz (454 g) bag and a 2 lb (907 g) bag.
        XCTAssertEqual(try PackageWeightUnit.ounces.packageQuantity("16"), 454)
        let small = packCoverage(amountNeeded: 500, packQty: 454)
        XCTAssertEqual(small, PackCoverage(packs: 2, leftover: 408, onePackShortBy: 46))
        XCTAssertEqual(packCoverageText(small, unit: .g, ingredientID: "rice"),
                       "One pack is ¼ cup short. 2 packs cover it, with 2¼ cups left.")
        XCTAssertEqual(packCoverageText(packCoverage(amountNeeded: 500, packQty: 907), unit: .g),
                       "1 pack covers it, with 14 oz left.")
        XCTAssertEqual(packCoverageText(packCoverage(amountNeeded: 340, packQty: 340), unit: .g), "1 pack covers it.")
        XCTAssertEqual(packCoverageText(packCoverage(amountNeeded: 3, packQty: 1), unit: .count, ingredientID: "black-beans"),
                       "One pack is 2 cans short. 3 packs cover it.")
    }

    func testPackSizeWorksOutThePackCountAndRefusesTooFew() throws {
        let model = AppModel(url: nil)
        let (rice, createdAt) = try planOneFriedRiceDinner(in: model)
        XCTAssertEqual(rice.toBuy, 150)

        // 100 g packs: the count is worked out when it is left blank.
        try model.saveShoppingPackPrice(for: rice, planCreatedAt: createdAt, packsText: "", priceText: "1.39",
                                        packSizeText: "100")
        let sized = try XCTUnwrap(model.shoppingPackPrice(for: rice))
        XCTAssertEqual(sized, ShoppingPackPrice(amountNeeded: 150, packs: 2, pricePerPackCents: 139, packQty: 100))
        XCTAssertEqual(sized.totalCents, 278)

        // A count that falls short is refused and nothing changes. A larger one is the shopper's choice.
        XCTAssertThrowsError(try model.saveShoppingPackPrice(for: rice, planCreatedAt: createdAt, packsText: "1",
                                                             priceText: "1.39", packSizeText: "100")) { error in
            XCTAssertEqual((error as? ValidationError)?.message, "1 pack of this size won't cover ¾ cup. You need 2 packs.")
        }
        XCTAssertEqual(model.shoppingPackPrice(for: rice), sized)
        try model.saveShoppingPackPrice(for: rice, planCreatedAt: createdAt, packsText: "3", priceText: "1.39",
                                        packSizeText: "100")
        XCTAssertEqual(model.shoppingPackPrice(for: rice)?.packs, 3)

        // Ounces and pounds become whole grams: 4 oz is 113 g, so two packs; 1 lb is 454 g, so one.
        try model.saveShoppingPackPrice(for: rice, planCreatedAt: createdAt, packsText: "", priceText: "1.00",
                                        packSizeText: "4", packageWeightUnit: .ounces)
        XCTAssertEqual(model.shoppingPackPrice(for: rice)?.packQty, 113)
        XCTAssertEqual(model.shoppingPackPrice(for: rice)?.packs, 2)
        try model.saveShoppingPackPrice(for: rice, planCreatedAt: createdAt, packsText: "", priceText: "1.29",
                                        packSizeText: "1", packageWeightUnit: .pounds)
        XCTAssertEqual(model.shoppingPackPrice(for: rice)?.packQty, 454)
        XCTAssertEqual(model.shoppingPackPrice(for: rice)?.packs, 1)
        let kept = model.shoppingPackPrice(for: rice)

        // Invalid sizes are refused without changing the saved entry.
        for bad in ["0", "1.5", "abc", "-2"] {
            XCTAssertThrowsError(try model.saveShoppingPackPrice(for: rice, planCreatedAt: createdAt, packsText: "",
                                                                 priceText: "1.00", packSizeText: bad), bad)
        }
        let eggs = try XCTUnwrap(model.currentBasket?.purchaseLines.first { $0.ingredientId == "eggs" })
        XCTAssertThrowsError(try model.saveShoppingPackPrice(for: eggs, planCreatedAt: createdAt, packsText: "",
                                                             priceText: "2.49", packSizeText: "12", packageWeightUnit: .ounces))
        XCTAssertEqual(model.shoppingPackPrice(for: rice), kept)
        XCTAssertNil(model.shoppingPackPrice(for: eggs))
        try model.saveShoppingPackPrice(for: eggs, planCreatedAt: createdAt, packsText: "", priceText: "2.49",
                                        packSizeText: "6")
        XCTAssertEqual(model.shoppingPackPrice(for: eggs)?.packs, 1)

        // Without a size nothing is worked out: the count is still required and taken as typed.
        XCTAssertThrowsError(try model.saveShoppingPackPrice(for: rice, planCreatedAt: createdAt, packsText: "",
                                                             priceText: "1.00"))
        try model.saveShoppingPackPrice(for: rice, planCreatedAt: createdAt, packsText: "1", priceText: "3.50")
        XCTAssertEqual(model.shoppingPackPrice(for: rice),
                       ShoppingPackPrice(amountNeeded: 150, packs: 1, pricePerPackCents: 350))
    }

    func testPackSizeIsOptionalInStoredDataAndChecked() throws {
        let plain = ShoppingPackPrice(amountNeeded: 150, packs: 2, pricePerPackCents: 350)
        XCTAssertFalse(String(decoding: try JSONEncoder().encode(plain), as: UTF8.self).contains("packQty"))
        let legacy = Data(#"{"amountNeeded":150,"packs":2,"pricePerPackCents":350}"#.utf8)
        XCTAssertEqual(try JSONDecoder().decode(ShoppingPackPrice.self, from: legacy), plain)
        let sized = ShoppingPackPrice(amountNeeded: 150, packs: 2, pricePerPackCents: 139, packQty: 100)
        XCTAssertEqual(try JSONDecoder().decode(ShoppingPackPrice.self, from: JSONEncoder().encode(sized)), sized)

        let model = AppModel(url: nil)
        let (rice, _) = try planOneFriedRiceDinner(in: model)
        var data = model.data
        data.plan?.packPrices = ["rice": sized]
        XCTAssertEqual(try validateData(data, catalog: model.sample).plan?.packPrices?["rice"], sized)
        XCTAssertEqual(try importBackup(encodeData(data), catalog: model.sample).plan?.packPrices?["rice"], sized)
        // One 100 g pack does not cover 150 g, and a size of zero is not a size.
        data.plan?.packPrices = ["rice": ShoppingPackPrice(amountNeeded: rice.toBuy, packs: 1, pricePerPackCents: 139, packQty: 100)]
        XCTAssertThrowsError(try validateData(data, catalog: model.sample))
        data.plan?.packPrices = ["rice": ShoppingPackPrice(amountNeeded: rice.toBuy, packs: 2, pricePerPackCents: 139, packQty: 0)]
        XCTAssertThrowsError(try validateData(data, catalog: model.sample))
    }

    func testPastPackPriceWithASizeIsOfferedForADifferentAmount() throws {
        let today = try XCTUnwrap(ISO8601DateFormatter().date(from: "2026-01-05T00:00:00Z"))
        let model = AppModel(url: nil, now: { today })
        let (rice, createdAt) = try planOneFriedRiceDinner(in: model)
        try model.saveShoppingPackPrice(for: rice, planCreatedAt: createdAt, packsText: "", priceText: "1.39",
                                        packSizeText: "100")
        var sized = try model.saveWeek(named: "Sized price")
        sized.savedAt = "2026-01-02T00:00:00Z"
        var fixture = model.data
        fixture.plan?.packPrices = nil
        fixture.weeks = [sized]
        try model.importBackup(encodeData(fixture))

        let same = try XCTUnwrap(model.pastPackPrice(for: rice))
        XCTAssertEqual(same.pricePerPackCents, 139)
        XCTAssertEqual(same.packQty, 100)
        XCTAssertEqual(same.weekName, "Sized price")

        // A different amount this week: still offered, because the size lets the count be worked out again.
        model.setPantryText("rice", "25")
        let adjusted = try XCTUnwrap(model.currentBasket?.purchaseLines.first { $0.ingredientId == "rice" })
        XCTAssertEqual(adjusted.toBuy, 125)
        let before = model.data
        let offered = try XCTUnwrap(model.pastPackPrice(for: adjusted))
        XCTAssertEqual(offered.packQty, 100)
        XCTAssertEqual(model.data, before)

        try model.saveShoppingPackPrice(for: adjusted, planCreatedAt: createdAt, packsText: "", priceText: "1.39",
                                        packSizeText: String(try XCTUnwrap(offered.packQty)))
        XCTAssertEqual(model.shoppingPackPrice(for: adjusted),
                       ShoppingPackPrice(amountNeeded: 125, packs: 2, pricePerPackCents: 139, packQty: 100))
        XCTAssertEqual(model.data.weeks, [sized])
    }

    func testExtrasAndTheirChecksSurvivePlanReplacementUntilNewWeek() throws {
        let model = AppModel(url: nil)
        try model.saveExtraGrocery(name: "  Milk  ", packsText: "2", priceText: "3.49")
        let milk = try XCTUnwrap(model.data.extraGroceries.first)
        XCTAssertEqual(milk.name, "Milk")
        XCTAssertEqual(milk.totalCents, 698)
        XCTAssertNil(model.data.plan)
        model.setChecked(milk.checkKey, true)

        let (rice, _) = try planOneFriedRiceDinner(in: model)
        let riceKey = checkKey(rice, model.product("rice"))
        model.setChecked(riceKey, true)
        XCTAssertTrue(model.isChecked(milk.checkKey))
        model.clearShoppingChecks(includeDinners: false)
        XCTAssertFalse(model.isChecked(milk.checkKey))
        XCTAssertTrue(model.isChecked(riceKey))
        model.setChecked(milk.checkKey, true)
        let week = try model.saveWeek(named: "Rice week")
        XCTAssertEqual(week.checks, [riceKey: true])

        try model.useSavedPlan(model.previewSavedPlan(week.id))
        XCTAssertEqual(model.data.extraGroceries, [milk])
        XCTAssertTrue(model.isChecked(milk.checkKey))
        XCTAssertFalse(model.isChecked(riceKey))
        XCTAssertEqual(try importBackup(model.exportBackup(), catalog: model.sample), model.data)

        model.startNewWeek()
        XCTAssertTrue(model.data.extraGroceries.isEmpty)
        XCTAssertFalse(model.isChecked(milk.checkKey))
        XCTAssertEqual(model.data.weeks.first?.checks, [riceKey: true])
    }

    func testExtraPriceEditsPreservePickupButQuantityChangesResetIt() throws {
        let model = AppModel(url: nil)
        try model.saveExtraGrocery(name: "Apples", packsText: "1", priceText: "")
        let apples = try XCTUnwrap(model.data.extraGroceries.first)
        XCTAssertNil(apples.totalCents)
        model.setChecked(apples.checkKey, true)

        try model.saveExtraGrocery(id: apples.id, name: "Apples", packsText: "1", priceText: "3.25")
        XCTAssertTrue(model.isChecked(apples.checkKey))
        XCTAssertEqual(model.data.extraGroceries.first?.totalCents, 325)
        try model.saveExtraGrocery(id: apples.id, name: "Apples", packsText: "2", priceText: "3.25")
        XCTAssertFalse(model.isChecked(apples.checkKey))
        XCTAssertEqual(model.data.extraGroceries.first?.totalCents, 650)

        model.setChecked(apples.checkKey, true)
        try model.removeExtraGrocery(id: apples.id)
        XCTAssertFalse(model.isChecked(apples.checkKey))
        XCTAssertThrowsError(try model.saveExtraGrocery(id: apples.id, name: "Apples", packsText: "2", priceText: "3.25"))
        XCTAssertThrowsError(try model.removeExtraGrocery(id: apples.id))
        XCTAssertTrue(model.data.extraGroceries.isEmpty)
    }

    func testExtraGroceriesRejectInvalidInputAndDuplicateBackupIDs() throws {
        let model = AppModel(url: nil)
        XCTAssertThrowsError(try model.saveExtraGrocery(name: "   ", packsText: "1", priceText: ""))
        XCTAssertThrowsError(try model.saveExtraGrocery(name: "Apples", packsText: "0", priceText: ""))
        XCTAssertThrowsError(try model.saveExtraGrocery(name: "Apples", packsText: "1", priceText: "-1"))
        XCTAssertTrue(model.data.extraGroceries.isEmpty)
        XCTAssertTrue(try importBackup(Data(WebFixture.backup.utf8), catalog: model.sample, today: "2026-11-01").extraGroceries.isEmpty)

        try model.saveExtraGrocery(name: "Apples", packsText: "1", priceText: "")
        let apples = try XCTUnwrap(model.data.extraGroceries.first)
        var duplicate = model.data
        duplicate.extraGroceries.append(apples)
        XCTAssertThrowsError(try model.importBackup(encodeData(duplicate)))
        XCTAssertEqual(model.data.extraGroceries, [apples])
    }

    private func planOneFriedRiceDinner(in model: AppModel) throws -> (BasketLine, String) {
        model.setDinners(1)
        for recipe in model.sample.recipes where recipe.id != "egg-fried-rice" {
            model.setAllowed(recipe.id, false)
        }
        _ = try XCTUnwrap(model.runPlanner())
        let rice = try XCTUnwrap(model.currentBasket?.purchaseLines.first { $0.ingredientId == "rice" })
        let createdAt = try XCTUnwrap(model.data.plan?.createdAt)
        return (rice, createdAt)
    }

    func testSaveWeekNewWeekAndImportIsAtomic() throws {
        let m = AppModel(url: nil)
        m.setPantryText("rice", "500")
        m.runPlanner()
        let week = try m.saveWeek(named: "<script>Week</script>")
        XCTAssertEqual(week.name, "<script>Week</script>", "kept as plain text")
        m.startNewWeek()
        XCTAssertNil(m.data.plan); XCTAssertEqual(m.data.pantry["rice"], 500); XCTAssertEqual(m.data.weeks.count, 1)
        let before = m.data
        XCTAssertThrowsError(try m.importBackup(Data("{\"schema\":\"pantry-plan\"}".utf8)))
        XCTAssertEqual(m.data, before, "failed restore changes nothing")
        try m.importBackup(Data(WebFixture.backup.utf8))
        XCTAssertEqual(m.data.weeks.first?.name, "Web week")
    }

    func testPersistsToFile() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString).appendingPathComponent("data.json")
        defer { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
        let m = AppModel(url: url)
        m.setPeople(4)
        let (rice, createdAt) = try planOneFriedRiceDinner(in: m)
        try m.saveShoppingPackPrice(for: rice, planCreatedAt: createdAt, packsText: "2", priceText: "3.50")
        m.setChecked(shoppingCheckKey(rice, m.product("rice"), packPrice: m.shoppingPackPrice(for: rice)), true)
        try m.saveExtraGrocery(name: "Milk", packsText: "1", priceText: "2.99")
        m.setChecked(try XCTUnwrap(m.data.extraGroceries.first).checkKey, true)
        try m.saveWeek(named: "Current trip")
        let reopened = AppModel(url: url)
        XCTAssertEqual(reopened.data, m.data)
        XCTAssertFalse(reopened.recovered)
        XCTAssertFalse(reopened.storageUnavailable)
    }
}
