import Foundation

/// Opt-in device-local milestones. The shared report omits week IDs, dates, and household details.
struct PilotProgress: Codable, Equatable {
    static let enabledKey = "kitchen.pilotProgress.enabled"
    static let storageKey = "kitchen.pilotProgress.v1"

    struct Milestones: Codable, Equatable {
        let id: UUID
        let firstObserved: Date
        var accepted = false
        var usedList = false
        var cooked = false
    }

    private(set) var weeks: [Milestones] = []

    mutating func observe(weekID: UUID, accepted: Bool, usedList: Bool, cooked: Bool, now: Date) {
        guard accepted || usedList || cooked else { return }
        if let index = weeks.firstIndex(where: { $0.id == weekID }) {
            weeks[index].accepted = weeks[index].accepted || accepted
            weeks[index].usedList = weeks[index].usedList || usedList
            weeks[index].cooked = weeks[index].cooked || cooked
        } else if weeks.count < 20 {
            weeks.append(Milestones(id: weekID, firstObserved: now, accepted: accepted, usedList: usedList, cooked: cooked))
        }
    }

    var report: String {
        let returned = weeks.first.map { first in
            weeks.dropFirst().contains { $0.accepted && $0.firstObserved.timeIntervalSince(first.firstObserved) >= 5 * 86_400 }
        } ?? false
        return ["Easy Dinners pilot summary",
                "Weeks accepted — \(weeks.filter(\.accepted).count)",
                "Weeks with grocery list use — \(weeks.filter(\.usedList).count)",
                "Weeks with a cooked dinner — \(weeks.filter(\.cooked).count)",
                "Accepted another week at least five days later — \(returned ? "Yes" : "No")"].joined(separator: "\n")
    }

    static func decode(_ data: Data) -> Self {
        (try? JSONDecoder().decode(Self.self, from: data)) ?? Self()
    }

    func encoded() -> Data { (try? JSONEncoder().encode(self)) ?? Data() }
}
