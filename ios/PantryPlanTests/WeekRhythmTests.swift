import XCTest
@testable import PantryPlan

final class WeekRhythmTests: XCTestCase {
    private var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "America/Chicago")!
        return c
    }
    private func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 9) -> Date {
        calendar.date(from: DateComponents(year: y, month: m, day: d, hour: h))!
    }

    func testReadyNextWeekIsPlannedWithFavoritesAndAnEmptyPantry() throws {
        var week = SundayWeek()
        week.people = 3
        week.favorites = ["fried-rice"]
        week.excluded = ["quesadillas"]
        week.pantry = ["rice": 500]
        try week.generate()
        let now = date(2026, 11, 21)
        let next = try week.readyNextWeek(after: try week.currentMenu(), now: now)
        XCTAssertNotEqual(next.id, week.id)
        XCTAssertEqual(next.startedAt, now)
        XCTAssertEqual(next.people, 3)
        XCTAssertEqual(next.slots.count, SundayWeek.defaultDinnerCount)
        XCTAssertTrue(next.slots.contains("fried-rice"))
        XCTAssertFalse(next.slots.contains("quesadillas"))
        XCTAssertEqual(next.pantry, [:], "Leftovers are suggestions until confirmed")
        XCTAssertNil(next.keptRecipeIDs, "Every planned dinner is on the list")
        XCTAssertNil(next.cooked)
        XCTAssertNotNil(try next.groceryMenu())
        XCTAssertEqual(next.favoritesPlanned, 1)
    }

    func testWeekWrapsUpWhenEveryDinnerIsCookedOrAfterSixDays() throws {
        var week = SundayWeek()
        try week.generate()
        let start = date(2026, 11, 21)
        week.startedAt = start
        XCTAssertFalse(week.isWrappingUp(at: date(2026, 11, 26), calendar: calendar))
        XCTAssertTrue(week.isWrappingUp(at: date(2026, 11, 27), calendar: calendar))
        week.cooked = Set(week.slots)
        XCTAssertTrue(week.wrap.allCooked)
        XCTAssertTrue(week.isWrappingUp(at: start, calendar: calendar))
        week.cooked = [week.slots[0]]
        XCTAssertEqual(week.wrap.cooked, 1)
        XCTAssertFalse(week.isWrappingUp(at: start, calendar: calendar))
    }

    func testOlderWeeksWithoutAStartDateOpenAndOnlyWrapWhenCooked() throws {
        var week = SundayWeek()
        try week.generate()
        var json = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(week)) as? [String: Any])
        json.removeValue(forKey: "startedAt")
        let reopened = try JSONDecoder().decode(SundayWeek.self, from: JSONSerialization.data(withJSONObject: json))
        XCTAssertNil(reopened.startedAt)
        XCTAssertEqual(reopened.slots, week.slots)
        XCTAssertFalse(reopened.isWrappingUp(at: date(2030, 1, 1)))
    }

    func testCookedCountIgnoresDinnersNoLongerInTheWeek() throws {
        var week = SundayWeek()
        try week.generate()
        week.cooked = [week.slots[0], "not-in-this-week"]
        XCTAssertEqual(week.wrap, WeekWrap(dinners: week.slots.count, cooked: 1, favorites: 0))
    }

    func testReminderIsTheEveningBeforeShoppingDayAndSkipsASkippedWeek() throws {
        // Saturday Nov 21, 2026, 9 AM. Shopping on Sunday means a Saturday 6 PM reminder.
        let now = date(2026, 11, 21)
        let sameDay = try XCTUnwrap(WeeklyReminderSchedule.nextDate(shoppingDay: .sunday, after: now, skippedUntil: nil, calendar: calendar))
        XCTAssertEqual(sameDay, date(2026, 11, 21, 18))
        let wednesday = try XCTUnwrap(WeeklyReminderSchedule.nextDate(shoppingDay: .wednesday, after: now, skippedUntil: nil, calendar: calendar))
        XCTAssertEqual(wednesday, date(2026, 11, 24, 18))
        let skipped = try XCTUnwrap(WeeklyReminderSchedule.nextDate(shoppingDay: .sunday, after: now,
                                                                    skippedUntil: date(2026, 11, 28), calendar: calendar))
        XCTAssertEqual(skipped, date(2026, 11, 28, 18))
        XCTAssertEqual(WeeklyReminderSchedule.reminderWeekday(for: .sunday), 7)
        XCTAssertEqual(WeeklyReminderSchedule.reminderWeekday(for: .monday), 1)
    }

    func testFreshStartOnlyInTheFirstTwoWeeksOfJanuaryAndSeptember() {
        XCTAssertEqual(FreshStart.landmark(on: date(2027, 1, 3), calendar: calendar)?.key, "2027-new-year")
        XCTAssertEqual(FreshStart.landmark(on: date(2027, 9, 14), calendar: calendar)?.key, "2027-school-year")
        XCTAssertNil(FreshStart.landmark(on: date(2027, 1, 15), calendar: calendar))
        XCTAssertNil(FreshStart.landmark(on: date(2026, 11, 2), calendar: calendar))
    }

    func testRhythmCountOnlyGoesUpAndSkipExpires() {
        var rhythm = KitchenRhythm.decode(Data())
        XCTAssertEqual(rhythm.weeksPlanned, 1)
        rhythm.skippedUntil = date(2026, 11, 28)
        XCTAssertTrue(rhythm.isSkipping(at: date(2026, 11, 22)))
        XCTAssertFalse(rhythm.isSkipping(at: date(2026, 11, 29)))
        rhythm.weeksPlanned += 1
        XCTAssertEqual(KitchenRhythm.decode(rhythm.encoded()), rhythm)
    }
}

final class WeekStepTests: XCTestCase {
    func testTheStepFollowsWhatTheHouseholdHasDone() throws {
        var week = SundayWeek()
        try week.generate()
        XCTAssertEqual(week.currentStep(shopped: false), .plan)
        week.dinnersConfirmed = true
        XCTAssertEqual(week.currentStep(shopped: false), .shop)
        XCTAssertEqual(week.currentStep(shopped: true), .cook)
        week.cooked = [week.slots[0]]
        XCTAssertEqual(week.currentStep(shopped: false), .cook, "Cooking without ticking the list still moves on")
        week.cooked = Set(week.slots)
        XCTAssertEqual(week.currentStep(shopped: true), .done)
        var fresh = SundayWeek()
        try fresh.generate()
        XCTAssertEqual(fresh.currentStep(shopped: true), .cook, "Shopping first skips the review step")
    }
}

final class ChooseDinnersTests: XCTestCase {
    func testChoosingSetsTheWeekInOrderAndKeepsCookedMarks() throws {
        var week = SundayWeek()
        try week.generate()
        week.cooked = [week.slots[0], week.slots[1]]
        let kept = week.slots[0]
        try week.choose(["fish-tacos", kept, "bacon-mac"])
        XCTAssertEqual(week.slots, ["fish-tacos", kept, "bacon-mac"])
        XCTAssertEqual(week.dinners, 3)
        XCTAssertEqual(week.cooked, [kept])
        XCTAssertEqual(week.dinnersConfirmed, true)
        XCTAssertNotNil(try week.groceryMenu())
        XCTAssertEqual(week.currentStep(shopped: false), .cook, "Something is already cooked")
    }

    func testChoosingRefusesTooManyRepeatsAndUnknownDinners() throws {
        var week = SundayWeek()
        try week.generate()
        let before = week
        XCTAssertThrowsError(try week.choose([]))
        XCTAssertThrowsError(try week.choose(Array(SundayPilot.catalog.recipes.prefix(8).map(\.id))))
        XCTAssertThrowsError(try week.choose(["fajitas", "fajitas"]))
        XCTAssertThrowsError(try week.choose(["fajitas", "lobster-thermidor"]))
        XCTAssertEqual(week, before, "A refused choice changes nothing")
    }
}

extension WeekRhythmTests {
    func testDinnerDaysFollowSwapsAndKeepCookedDaysAssigned() throws {
        var week = SundayWeek()
        try week.choose(["fajitas", "fish-tacos", "fried-rice"])
        try week.setDinnerDay(.tuesday, for: "fajitas")
        try week.setDinnerDay(.thursday, for: "fish-tacos")
        try week.setDinnerDay(.tuesday, for: "fish-tacos")
        XCTAssertEqual(week.dinnerScheduled(on: .thursday), "fajitas")
        week.cooked = ["fish-tacos"]
        XCTAssertThrowsError(try week.setDinnerDay(.tuesday, for: "fried-rice"))
        try week.choose(["quesadillas", "fish-tacos", "fried-rice"])
        XCTAssertEqual(week.dinnerScheduled(onEnglishWeekday: "Thursday"), "quesadillas")
        XCTAssertEqual(week.dinnerScheduled(onEnglishWeekday: "Tuesday"), "fish-tacos")
        XCTAssertEqual(try JSONDecoder().decode(SundayWeek.self, from: JSONEncoder().encode(week)), week)
    }

    func testRepeatingSelectedMealsFillsTheWeekWithoutCarryingCookedMarks() throws {
        var week = SundayWeek()
        try week.choose(["fajitas", "fish-tacos", "fried-rice"])
        week.cooked = ["fajitas", "fish-tacos"]
        week.excluded = ["fish-tacos"]
        let next = try week.readyNextWeek(after: try week.groceryMenu(), keeping: ["fajitas", "fish-tacos", "fried-rice"])
        XCTAssertEqual(next.slots.first, "fajitas")
        XCTAssertEqual(next.slots.count, 3)
        XCTAssertFalse(next.slots.contains("fish-tacos"))
        XCTAssertNil(next.cooked)
        XCTAssertFalse(next.dinnersConfirmed == true)
    }

    func testPilotReportDeduplicatesWeeksAndOnlySharesCounts() {
        var progress = PilotProgress()
        let first = date(2026, 11, 28)
        let week = UUID()
        progress.observe(weekID: week, accepted: true, usedList: false, cooked: false, now: first)
        progress.observe(weekID: week, accepted: false, usedList: true, cooked: true, now: first)
        progress.observe(weekID: UUID(), accepted: true, usedList: false, cooked: false, now: date(2026, 12, 5))
        XCTAssertEqual(progress.weeks.count, 2)
        XCTAssertTrue(progress.report.contains("Weeks accepted — 2"))
        XCTAssertTrue(progress.report.contains("Weeks with grocery list use — 1"))
        XCTAssertTrue(progress.report.contains("Accepted another week at least five days later — Yes"))
        XCTAssertFalse(progress.report.contains(week.uuidString))
        XCTAssertEqual(PilotProgress.decode(progress.encoded()), progress)
    }

    func testStartingNextWeekPreservesReadablePreviousDinnersThroughReload() throws {
        var previous = SundayWeek()
        previous.startedAt = date(2026, 11, 28)
        try previous.choose(["fajitas", "fish-tacos", "fried-rice"])
        previous.cooked = ["fish-tacos"]
        let basket = try previous.groceryMenu()
        let next = try previous.readyNextWeek(after: basket, now: date(2026, 12, 5))
        let decoded = try JSONDecoder().decode(SundayWeek.self, from: JSONEncoder().encode(next))
        let archive = try XCTUnwrap(decoded.previousWeeks?.first)
        XCTAssertEqual(archive.id, previous.id)
        XCTAssertEqual(archive.dinners.map(\.id), previous.slots)
        XCTAssertEqual(archive.dinners.filter(\.cooked).map(\.name), ["Fish tacos"])
        XCTAssertEqual(archive.exampleTotal, basket?.basket.totals.subtotalCents)
        XCTAssertEqual(try next.readyNextWeek(after: next.groceryMenu()).previousWeeks?.count, 2)
    }
}
