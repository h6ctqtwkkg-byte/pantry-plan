#if DEBUG && targetEnvironment(simulator)
import Foundation
import UIKit

/// Isolated simulator examples for the sprint captures. A fixture never replaces the saved week.
enum KitchenSprintFixtures {
    static func week(_ scenario: String) throws -> SundayWeek {
        var week = SundayWeek()
        week.startedAt = Date()
        try week.choose(["fajitas", "burrito-bowls", "fried-rice"])
        week.pantry = ["rice": 370, "oil": 60]

        switch scenario {
        case "seven":
            try week.choose(["fajitas", "fish-tacos", "burgers-potatoes", "bacon-mac",
                             "bbq-meatball-sliders", "chicken-penne", "teriyaki-chicken"])
        case "pickup-full", "pickup-missing":
            if let basket = try week.groceryMenu()?.basket {
                var packages = Dictionary(uniqueKeysWithValues: basket.purchaseLines.map { ($0.id, $0.packages) })
                if scenario == "pickup-missing" { packages["cheese"] = 0 }
                try week.confirmPickup(packages)
                week.cooked = ["fajitas"]
            }
        case "previous":
            week.cooked = ["fajitas", "fried-rice"]
            week = try week.readyNextWeek(after: week.groceryMenu())
        case "recipe-photo":
            let id = "mine-sprint-recipe-photo"
            let example = HouseholdDinner(id: id, name: "Skillet black bean tacos", servings: 2,
                                          items: [.init(ingredientId: "black-beans", quarters: 4),
                                                  .init(ingredientId: "tortillas", quarters: 2),
                                                  .init(ingredientId: "salsa", quarters: 1)],
                                          steps: ["Warm the drained beans, tortillas and salsa.",
                                                  "Fill the tortillas and serve."])
            SundayPilot.householdDinners.removeAll { $0.id == id }
            SundayPilot.householdDinners.append(example)
            try week.choose([id])
            let size = CGSize(width: 720, height: 820)
            let format = UIGraphicsImageRendererFormat()
            format.scale = 1
            let photo = UIGraphicsImageRenderer(size: size, format: format).image { canvas in
                UIColor(red: 1, green: 0.97, blue: 0.86, alpha: 1).setFill()
                canvas.fill(CGRect(origin: .zero, size: size))
                let heading: NSString = "Skillet black bean tacos"
                heading.draw(at: CGPoint(x: 48, y: 70), withAttributes: [.font: UIFont.systemFont(ofSize: 46, weight: .bold)])
                let body: NSString = "Serves two\n\nWarm drained black beans in a skillet.\n\nToast the tortillas.\n\nFill the tortillas and serve with salsa.\n\nEasy Dinners simulator example"
                body.draw(in: CGRect(x: 48, y: 175, width: 625, height: 580),
                          withAttributes: [.font: UIFont.systemFont(ofSize: 33)])
            }
            try DinnerPhotos.save(photo, for: id, kind: .recipe)
        default: break
        }
        return week
    }
}
#endif
