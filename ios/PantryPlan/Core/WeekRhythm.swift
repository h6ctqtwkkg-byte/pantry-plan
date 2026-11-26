import Foundation

/// The household's rhythm across weeks, kept apart from the week itself: a count of weeks that
/// never resets, a skipped week, the one weekly reminder, and fresh-start offers already shown.
/// There are no streaks: a skipped or missed week costs nothing.
struct KitchenRhythm: Codable, Equatable {
    /// Weeks planned since this count began. It only goes up.
    var weeksPlanned = 1
    /// While set and in the future, this week is skipped: no shopping and no reminder.
    var skippedUntil: Date?
    /// A week the app planned that the household hasn't looked at yet.
    var readyWeekID: UUID?
    var freshStartsSeen: Set<String> = []
    /// Weeks shopped from the list (every item checked, or sent to the Walmart cart). Stays on the phone.
    var shoppedWeeks: Set<UUID>? = nil

    var shoppedCount: Int { shoppedWeeks?.count ?? 0 }

    mutating func markShopped(_ weekID: UUID) {
        var weeks = shoppedWeeks ?? []
        weeks.insert(weekID)
        shoppedWeeks = weeks
    }

    func isSkipping(at now: Date) -> Bool { (skippedUntil ?? .distantPast) > now }

    static func decode(_ data: Data) -> KitchenRhythm {
        (try? JSONDecoder().decode(KitchenRhythm.self, from: data)) ?? KitchenRhythm()
    }

    func encoded() -> Data { (try? JSONEncoder().encode(self)) ?? Data() }
}

/// How this week went, in plain counts. Nothing here is a price or a saving.
struct WeekWrap: Equatable {
    let dinners: Int
    let cooked: Int
    let favorites: Int
    var allCooked: Bool { dinners > 0 && cooked >= dinners }
}

extension SundayWeek {
    var wrap: WeekWrap {
        WeekWrap(dinners: slots.count,
                 cooked: slots.filter { cooked?.contains($0) == true }.count,
                 favorites: slots.filter(favorites.contains).count)
    }

    /// Favorites planned this week, which is how the household's own choices show up.
    var favoritesPlanned: Int { slots.filter(favorites.contains).count }

    /// The week has run its course: every dinner is cooked, or it started at least six days ago.
    func isWrappingUp(at now: Date, calendar: Calendar = .current) -> Bool {
        if wrap.allCooked { return true }
        guard let startedAt, let days = calendar.dateComponents([.day], from: startedAt, to: now).day else { return false }
        return days >= 6
    }

    /// Next week, already planned from the same household, favorites and dinners to skip.
    /// Food at home starts empty: last week's leftovers are only suggestions to confirm.
    func readyNextWeek(after menu: SundayMenu?, keeping requested: Set<String> = [], now: Date = Date()) throws -> SundayWeek {
        var next = nextWeek(after: menu)
        next.startedAt = now
        var history = previousWeeks ?? []
        if !slots.isEmpty && !history.contains(where: { $0.id == id }) {
            history.insert(PreviousWeek(week: self, menu: menu, at: now), at: 0)
        }
        next.previousWeeks = history
        let keep = repeatableDinners.filter(requested.contains).prefix(next.dinners)
        if keep.isEmpty {
            try next.generate()
        } else {
            next.slots = Array(keep)
            next.slots = try DinnerDiscovery.adjustedSlots(count: next.dinners, week: next)
        }
        next.keptRecipeIDs = nil
        return next
    }

    var repeatableDinners: [String] {
        slots.filter { cooked?.contains($0) == true && !skippedRecipes.contains($0) && recipe(for: $0) != nil }
    }
}

/// Fresh-start landmarks (Dai, Milkman and Riis 2014): the first two weeks of a new year and of
/// a new school year. Each is offered once.
enum FreshStart {
    static func landmark(on date: Date, calendar: Calendar = .current) -> (key: String, title: String)? {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        guard let year = parts.year, let month = parts.month, let day = parts.day, day <= 14 else { return nil }
        switch month {
        case 1: return ("\(year)-new-year", "A new year")
        case 9: return ("\(year)-school-year", "A new school year")
        default: return nil
        }
    }
}

/// The one weekly reminder: 6 PM the evening before shopping day. Only the next one is ever
/// scheduled, and only when the app is opened, so an ignored reminder is never followed by another.
enum WeeklyReminderSchedule {
    static let hour = 18

    static func reminderWeekday(for shoppingDay: ShopWeekday) -> Int {
        shoppingDay.rawValue == 1 ? 7 : shoppingDay.rawValue - 1
    }

    static func nextDate(shoppingDay: ShopWeekday, after now: Date, skippedUntil: Date?, calendar: Calendar = .current) -> Date? {
        let start = max(now, skippedUntil ?? now)
        return calendar.nextDate(after: start,
                                 matching: DateComponents(hour: hour, minute: 0, weekday: reminderWeekday(for: shoppingDay)),
                                 matchingPolicy: .nextTime)
    }
}


/// The week's three steps, named like the mode bar: Plan, Shop, Cook. The current step is the
/// first one not done, so the app can always say where you are and what to do next.
enum WeekStep: Int, CaseIterable, Comparable {
    case plan = 1, shop, cook, done

    static func < (a: WeekStep, b: WeekStep) -> Bool { a.rawValue < b.rawValue }

    var title: String {
        switch self {
        case .plan: return "Plan"
        case .shop: return "Shop"
        case .cook, .done: return "Cook"
        }
    }
}

extension SundayWeek {
    /// `shopped` means every item went in the cart, the list went to Walmart, or there's nothing to buy.
    /// Starting to cook counts as having shopped, so nobody is sent back to a step they skipped.
    func currentStep(shopped: Bool) -> WeekStep {
        let started = (cooked?.isEmpty == false)
        if !started && !shopped && dinnersConfirmed != true { return .plan }
        if !started && !shopped { return .shop }
        return wrap.allCooked ? .done : .cook
    }
}

extension SundayWeek {
    /// The household picked these dinners themselves, in this order. Picking is looking them over,
    /// so step 1 is done. Cooked marks stay for dinners still in the week.
    mutating func choose(_ ids: [String], catalog: Catalog = SundayPilot.catalog) throws {
        guard (DinnerLimits.minDinners...DinnerLimits.maxDinners).contains(ids.count) else {
            throw ValidationError("Choose between one and seven dinners.", field: "dinners")
        }
        guard Set(ids).count == ids.count else { throw ValidationError("Each dinner can be chosen once.", field: "dinners") }
        let known = Set(catalog.recipes.map(\.id))
        guard ids.allSatisfy(known.contains) else { throw ValidationError("One of those dinners isn’t available anymore.", field: "dinners") }
        slots = ids
        dinners = ids.count
        keptRecipeIDs = nil
        let stillCooked = (cooked ?? []).intersection(ids)
        cooked = stillCooked.isEmpty ? nil : stillCooked
        dinnersConfirmed = true
    }
}
