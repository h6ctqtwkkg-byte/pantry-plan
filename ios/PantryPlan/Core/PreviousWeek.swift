import Foundation

/// A completed planning record. Grocery prices and recipe names cannot drift when today's catalog changes.
struct PreviousWeek: Codable, Equatable, Identifiable {
    struct Dinner: Codable, Equatable, Identifiable {
        let id: String
        let name: String
        let cooked: Bool
    }

    let id: UUID
    let started: Date?
    let archived: Date
    let people: Int
    let dinners: [Dinner]
    let exampleTotal: Int?

    init(week: SundayWeek, menu: SundayMenu?, at date: Date) {
        id = week.id
        started = week.startedAt
        archived = date
        people = week.people
        dinners = week.slots.map { id in
            Dinner(id: id, name: week.recipe(for: id)?.name ?? "Unavailable dinner", cooked: week.cooked?.contains(id) == true)
        }
        exampleTotal = menu?.basket.totals.subtotalCents
    }
}
