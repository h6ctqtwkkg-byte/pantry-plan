import XCTest
@testable import PantryPlan

final class KitchenBackupTests: XCTestCase {
    override func tearDown() { SundayPilot.householdDinners = []; super.tearDown() }

    private func sample() throws -> KitchenBackup {
        let chili = try HouseholdDinner(id: "mine-chili", name: "Chili", servings: 4,
                                        items: [.init(ingredientId: "ground-beef", quarters: 4)], steps: []).validated()
        SundayPilot.householdDinners = [chili]
        var week = SundayWeek()
        week.requestedForTest(chili.id)
        try week.generate()
        week.addExtra("Milk")
        var memory = PriceMemory()
        memory.record(["rice": 199], at: Date(timeIntervalSince1970: 1_790_000_000), fromReceipt: true)
        SundayPilot.householdDinners = []
        return KitchenBackup(exportedAt: Date(timeIntervalSince1970: 1_790_000_000), week: week,
                             householdDinners: [chili], priceMemory: memory, rhythm: KitchenRhythm())
    }

    func testABackupRoundTripsWithItsOwnDinners() throws {
        let backup = try sample()
        let restored = try KitchenBackup.read(try backup.encoded())
        XCTAssertEqual(restored, backup)
        XCTAssertTrue(restored.week.slots.contains("mine-chili"))
        XCTAssertEqual(restored.week.extras?.map(\.name), ["Milk"])
        XCTAssertEqual(SundayPilot.householdDinners, [], "Checking a backup changes nothing")
    }

    func testBrokenOrForeignFilesAreRefusedWithAPlainReason() throws {
        XCTAssertThrowsError(try KitchenBackup.read(Data("{}".utf8)))
        var backup = try sample()
        backup.householdDinners = [] // the week names a dinner the backup no longer has
        XCTAssertThrowsError(try KitchenBackup.read(try backup.encoded())) { error in
            XCTAssertEqual((error as? ValidationError)?.message, "The backup’s week couldn’t be opened.")
        }
        var future = try sample()
        future.version = 2
        XCTAssertThrowsError(try KitchenBackup.read(try future.encoded()))
    }

    func testShoppingChecksRoundTripAndUnknownGroceriesAreRejected() throws {
        var backup = try sample()
        SundayPilot.householdDinners = backup.householdDinners
        let basket = try XCTUnwrap(backup.week.groceryMenu()?.basket)
        let id = try XCTUnwrap(basket.purchaseLines.first?.id)
        backup.checkedGroceries = [id]
        XCTAssertEqual(try KitchenBackup.read(backup.encoded()).checkedGroceries, [id])
        backup.checkedGroceries = ["unknown-grocery"]
        XCTAssertThrowsError(try KitchenBackup.read(backup.encoded()))
    }

    func testExtrasIgnoreBlanksAndDuplicatesAndCarryOverWhenNotBought() throws {
        var week = SundayWeek()
        try week.generate()
        XCTAssertTrue(week.addExtra("Milk"))
        XCTAssertFalse(week.addExtra("  milk "))
        XCTAssertFalse(week.addExtra("   "))
        XCTAssertTrue(week.addExtra("Bread"))
        week.extras?[0].checked = true
        let next = week.nextWeek(after: try week.currentMenu())
        XCTAssertEqual(next.extras?.map(\.name), ["Bread"])
        XCTAssertEqual(next.extras?.first?.checked, false)
    }
}

private extension SundayWeek {
    mutating func requestedForTest(_ id: String) {
        foodNote = SundayFoodNote(text: "chili", match: FoodPreferenceMatch(preferredRecipeIds: [id], excludedRecipeIds: [], unmatchedFoods: []))
    }
}
