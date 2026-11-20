import XCTest
@testable import PantryPlan

final class LessWasteTests: XCTestCase {
    func testQuesadillasAloneLeaveShortLivedTortillasAndSalsaButNotRice() throws {
        let menu = try SundayPilot.quote(slots: ["quesadillas"], people: 2, budgetCents: 4000, pantry: [:])
        let left = LessWaste.leftovers(menu.basket)
        let ids = Set(left.map(\.ingredientId))
        XCTAssertTrue(ids.contains("tortillas"), "Ten tortillas bought, four used")
        XCTAssertTrue(ids.contains("salsa"))
        XCTAssertFalse(ids.contains("corn"), "Frozen corn keeps")
        XCTAssertEqual(left.first { $0.ingredientId == "tortillas" }?.text, "6 flour tortillas")
        XCTAssertTrue(left.first { $0.ingredientId == "salsa" }?.text.hasPrefix("about ¾ of the 16 oz jar") == true)
    }

    func testSwapThatSharesTheOpenPackagesSaysWhatItUsesUp() throws {
        let menu = try SundayPilot.quote(slots: ["turkey-penne", "quesadillas"], people: 2, budgetCents: 6000, pantry: [:])
        let options = try SundayPilot.swaps(for: 0, menu: menu, people: 2, budgetCents: 6000, pantry: [:])
        let fajitas = try XCTUnwrap(options.first { $0.recipe.id == "fajitas" })
        XCTAssertTrue(fajitas.usesUp.contains("flour tortillas"), "Fajitas use the six tortillas quesadillas leave")
        for option in options {
            for name in option.usesUp {
                XCTAssertTrue(LessWaste.leftovers(menu.basket).map(\.name).contains(name))
            }
        }
    }
}

final class HouseholdListMergeTests: XCTestCase {
    func testTwoPhonesTickingDifferentItemsKeepBoth() {
        // Server already has the partner's tick on salsa; this phone ticked cheese and unticked rice.
        let merged = HouseholdListMerge.merged(server: ["salsa", "rice"], local: ["cheese"], lastSynced: ["rice"])
        XCTAssertEqual(merged, ["salsa", "cheese"])
    }

    func testNoLocalChangesTakesTheServerAsIs() {
        // Nothing changed here since the last sync, so the partner's removal of onion and tick on eggs win.
        XCTAssertEqual(HouseholdListMerge.merged(server: ["eggs"], local: ["onion"], lastSynced: ["onion"]), ["eggs"])
    }

    func testIdsNotOnTheListAreDropped() {
        XCTAssertEqual(HouseholdListMerge.clean(["eggs", "gone"], items: ["eggs", "rice"]), ["eggs"])
    }
}
