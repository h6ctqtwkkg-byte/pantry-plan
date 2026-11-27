import AppIntents
import Foundation

/// "What's for dinner tonight?" for Siri, Shortcuts and Spotlight. It only reads this week's saved
/// dinners on the phone; nothing is sent anywhere.
struct TonightsDinnerIntent: AppIntent {
    static var title: LocalizedStringResource = "Tonight’s dinner"
    static var description = IntentDescription("Says the next dinner you haven’t cooked this week.")
    static var openAppWhenRun = false

    func perform() async throws -> some IntentResult & ProvidesDialog {
        .result(dialog: IntentDialog(stringLiteral: TonightsDinnerIntent.answer()))
    }

    static func answer(defaults: UserDefaults = .standard) -> String {
        guard let data = defaults.data(forKey: "sundayPilot.week.v1"),
              let week = try? JSONDecoder().decode(SundayWeek.self, from: data), !week.slots.isEmpty else {
            return "There are no dinners planned yet. Open Easy Dinners to plan your week."
        }
        SundayPilot.householdDinners = HouseholdDinner.decode(defaults.data(forKey: HouseholdDinner.storageKey) ?? Data())
        let wrap = week.wrap
        guard let next = week.slots.first(where: { week.cooked?.contains($0) != true }),
              let name = SundayPilot.catalog.recipes.first(where: { $0.id == next })?.name else {
            return "Every dinner this week is cooked. Open Easy Dinners when you’re ready for next week."
        }
        return "Tonight: \(name). \(wrap.cooked) of \(wrap.dinners) dinners cooked this week."
    }
}

struct PantryPlanShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: TonightsDinnerIntent(),
                    phrases: ["What’s for dinner in \(.applicationName)",
                              "What’s for dinner tonight in \(.applicationName)",
                              "\(.applicationName) tonight"],
                    shortTitle: "Tonight’s dinner",
                    systemImageName: "frying.pan")
    }
}
