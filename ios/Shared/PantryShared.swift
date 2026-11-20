import Foundation

/// A small, plain summary of this week that the widget and the Watch can show without the planner.
/// The app writes it whenever the week or the list changes. It holds dinner names and grocery
/// names only: no prices, no budget, nothing personal beyond what's on the list.
struct PantrySnapshot: Codable, Equatable {
    struct Item: Codable, Equatable, Identifiable {
        let id: String
        let name: String
        let detail: String
        var checked: Bool
    }

    var tonight: String?
    var tonightNumber: Int?
    var cooked: Int
    var dinners: Int
    /// Identifies this exact list, so a tick from the Watch can't land on a different week.
    var listKey: String
    var items: [Item]
    var updatedAt: Date

    var inCart: Int { items.filter(\.checked).count }

    static let empty = PantrySnapshot(tonight: nil, tonightNumber: nil, cooked: 0, dinners: 0, listKey: "", items: [], updatedAt: .distantPast)
}

enum PantryShared {
    static let appGroup = "group.local.pantryplan.PantryPlan"
    static let snapshotKey = "pantry.snapshot.v1"
    static let urlScheme = "pantryplan"

    static var defaults: UserDefaults? { UserDefaults(suiteName: appGroup) }

    static func save(_ snapshot: PantrySnapshot) {
        guard let data = try? JSONEncoder().encode(snapshot) else { return }
        defaults?.set(data, forKey: snapshotKey)
    }

    static func load() -> PantrySnapshot {
        guard let data = defaults?.data(forKey: snapshotKey),
              let snapshot = try? JSONDecoder().decode(PantrySnapshot.self, from: data) else { return .empty }
        return snapshot
    }

    static func decode(_ data: Data?) -> PantrySnapshot? {
        data.flatMap { try? JSONDecoder().decode(PantrySnapshot.self, from: $0) }
    }
}
