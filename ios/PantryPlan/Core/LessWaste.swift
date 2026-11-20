import Foundation

/// What whole packages leave behind. Only groceries that spoil soon once opened or bought count:
/// rice, oil, seasonings and frozen bags keep, so leftovers of those are not waste.
struct ShortLivedLeftover: Equatable {
    let ingredientId: String
    let name: String
    let text: String
}

enum LessWaste {
    static let shortLived: Set<String> = ["pepper", "green-onions", "tortillas", "salsa", "cheese", "eggs",
                                          "ground-turkey", "sausage", "marinara", "black-beans", "ground-beef",
                                          "bacon", "sour-cream", "mozzarella", "hamburger-buns", "chicken-broth"]

    /// Short-lived groceries this week's packages will leave over, in plain words.
    static func leftovers(_ basket: Basket) -> [ShortLivedLeftover] {
        basket.purchaseLines.compactMap { line in
            guard shortLived.contains(line.ingredientId), line.packages > 0, line.purchasedLeftover > 0 else { return nil }
            return ShortLivedLeftover(ingredientId: line.ingredientId, name: line.name.lowercased(), text: describe(line))
        }
    }

    /// Short-lived leftovers in `before` that a different menu uses up without buying more of them.
    static func usesUp(before: Basket, after: Basket) -> [String] {
        let next = Dictionary(uniqueKeysWithValues: after.purchaseLines.map { ($0.ingredientId, $0) })
        return leftovers(before).compactMap { left in
            guard let line = next[left.ingredientId], line.purchasedLeftover == 0,
                  let old = before.purchaseLines.first(where: { $0.ingredientId == left.ingredientId }),
                  line.packages <= old.packages else { return nil }
            return left.name
        }
    }

    /// Counts short-lived groceries left over; used only to break ties between equal menus.
    static func wasteCount(_ basket: Basket) -> Int { leftovers(basket).count }

    private static func describe(_ line: BasketLine) -> String {
        if line.unit == .count {
            return "\(line.purchasedLeftover) \(line.name.lowercased())"
        }
        let quarters = (line.purchasedLeftover * 4) / max(line.packageQty, 1)
        let share: String
        switch quarters {
        case 0: share = "a little"
        case 1: share = "about ¼"
        case 2: share = "about ½"
        default: share = "about ¾"
        }
        return "\(share) of the \(line.packageLabel) of \(line.name.lowercased())"
    }
}
