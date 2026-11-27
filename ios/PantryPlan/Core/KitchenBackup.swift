import Foundation

/// Everything the kitchen keeps on this phone, in one file the household can save to Files and
/// restore later: this week, their own dinners, prices they recorded and the weekly counts.
/// A restore is checked in full before anything on the phone is replaced.
struct KitchenBackup: Codable, Equatable {
    static let format = "pantryplan-kitchen"
    static let currentVersion = 1

    var format = KitchenBackup.format
    var version = KitchenBackup.currentVersion
    var exportedAt: Date
    var week: SundayWeek
    var householdDinners: [HouseholdDinner]
    var priceMemory: PriceMemory
    var rhythm: KitchenRhythm
    var checkedGroceries: Set<String>?

    func encoded() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return try encoder.encode(self)
    }

    /// Reads and checks a backup. Throws a plain explanation if anything is wrong; nothing is changed.
    static func read(_ data: Data) throws -> KitchenBackup {
        guard data.count <= 2_000_000 else { throw ValidationError("That file is too large to be an Easy Dinners backup.", field: "backup") }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        guard let backup = try? decoder.decode(KitchenBackup.self, from: data), backup.format == format else {
            throw ValidationError("That file isn’t an Easy Dinners kitchen backup.", field: "backup")
        }
        guard backup.version == currentVersion else {
            throw ValidationError("This backup is from a different version of Easy Dinners.", field: "backup")
        }
        guard backup.householdDinners.count <= HouseholdDinner.maxCount,
              Set(backup.householdDinners.map(\.id)).count == backup.householdDinners.count,
              backup.householdDinners.allSatisfy({ HouseholdDinner.isHousehold($0.id) && (try? $0.validated()) != nil }) else {
            throw ValidationError("The backup’s own dinners couldn’t be read.", field: "backup")
        }
        // The week must open with exactly these dinners available.
        let saved = SundayPilot.householdDinners
        SundayPilot.householdDinners = backup.householdDinners
        defer { SundayPilot.householdDinners = saved }
        guard (backup.week.slots.isEmpty || (try? backup.week.currentMenu()) != nil),
              (backup.week.extras?.count ?? 0) <= SundayWeek.ExtraItem.maxCount else {
            throw ValidationError("The backup’s week couldn’t be opened.", field: "backup")
        }
        if let schedule = backup.week.dinnerDays {
            guard Set(schedule.keys).isSubset(of: Set(backup.week.slots)), Set(schedule.values).count == schedule.count else {
                throw ValidationError("The backup’s dinner days couldn’t be read.", field: "backup")
            }
        }
        if let checked = backup.checkedGroceries {
            let lines = try backup.week.groceryMenu()?.basket.purchaseLines ?? []
            guard checked.isSubset(of: Set(lines.map(\.id))) else {
                throw ValidationError("The backup’s grocery checks couldn’t be read.", field: "backup")
            }
        }
        if let pickup = backup.week.pickup { _ = try pickup.stock(for: backup.week) }
        guard backup.priceMemory.prices.values.allSatisfy({ $0.cents > 0 && $0.cents <= Limits.maxCents }) else {
            throw ValidationError("The backup’s recorded prices couldn’t be read.", field: "backup")
        }
        return backup
    }
}
