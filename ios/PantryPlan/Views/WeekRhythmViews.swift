import SwiftUI
import UIKit
import UserNotifications

/// "Now", with a debug override (ppToday=2027-01-03) so landmark and wrap-up states can be captured.
enum KitchenClock {
    static var now: Date {
        #if DEBUG
        if let raw = KitchenLaunch.value("ppToday") {
            let f = DateFormatter()
            f.calendar = Calendar(identifier: .gregorian)
            f.dateFormat = "yyyy-MM-dd"
            if let day = f.date(from: raw) { return day.addingTimeInterval(10 * 3600) }
        }
        #endif
        return Date()
    }
}

/// The one weekly reminder. Only the next one is ever pending, and it is rescheduled only when the
/// app opens, so a reminder the household ignores is never followed by another.
enum WeeklyReminder {
    static let id = "pantryplan.weekly"

    static func requestPermission() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }

    static func refresh(enabled: Bool, shoppingDay: ShopWeekday?, skippedUntil: Date?) async {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [id])
        guard enabled, let shoppingDay,
              await center.notificationSettings().authorizationStatus == .authorized,
              let when = WeeklyReminderSchedule.nextDate(shoppingDay: shoppingDay, after: Date(), skippedUntil: skippedUntil) else { return }
        let content = UNMutableNotificationContent()
        content.title = "Shopping tomorrow?"
        content.body = "Your dinners and grocery list are ready to check."
        let parts = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: when)
        let request = UNNotificationRequest(identifier: id, content: content,
                                            trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: false))
        try? await center.add(request)
    }
}

/// A plain card for the week's rhythm moments. At most one shows at a time.
private struct RhythmCard<Content: View>: View {
    let content: Content
    init(@ViewBuilder content: () -> Content) { self.content = content() }
    var body: some View {
        VStack(alignment: .leading, spacing: 12) { content }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.surface, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
            .accessibilityElement(children: .contain)
    }
}

private func plural(_ n: Int, _ one: String, _ many: String) -> String { "\(n) \(n == 1 ? one : many)" }

/// The end of a week: how it went in plain counts, and next week already planned, one tap away.
/// No savings, no streak. Peak-end: the week closes on something good and clear.
struct WeekWrapCard: View {
    let week: SundayWeek
    let rhythm: KitchenRhythm
    let startNextWeek: () -> Void
    let repeatDinners: () -> Void
    let skipNextWeek: () -> Void
    /// Next week's preview, planned once per change rather than on every redraw.
    @State private var preview: NextWeekPreview?

    private struct NextWeekPreview: Equatable {
        let dinners: Int
        let cents: Int?
        let favorites: Int
    }

    var body: some View {
        let wrap = week.wrap
        RhythmCard {
            Kicker(rhythm.weeksPlanned > 1 ? "Week \(rhythm.weeksPlanned) with Easy Dinners" : "How this week went")
            Text(wrap.allCooked ? "Every dinner cooked" : "\(wrap.cooked) of \(plural(wrap.dinners, "dinner", "dinners")) cooked")
                .font(.system(.title2, design: .rounded, weight: .heavy)).foregroundStyle(Color.ink)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            if wrap.favorites > 0 {
                Label("\(plural(wrap.favorites, "was a favorite", "were favorites"))", systemImage: "heart.fill")
                    .font(.subheadline.weight(.semibold)).foregroundStyle(Color.ink)
            }
            if let next = preview {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Next week is ready: \(plural(next.dinners, "dinner", "dinners")), "
                         + (next.cents.map { "about \(formatCents($0))" } ?? "cost incomplete")
                         + " (example prices)")
                        .font(.body.weight(.semibold)).foregroundStyle(Color.ink)
                        .fixedSize(horizontal: false, vertical: true)
                    if next.favorites > 0 {
                        Text("Planned around your \(plural(next.favorites, "favorite", "favorites")).")
                            .font(.subheadline).foregroundStyle(Color.inkSecondary)
                    }
                }
                Button(action: startNextWeek) { Label("Start next week", systemImage: "calendar.badge.plus") }
                    .buttonStyle(KitchenPrimaryStyle())
                    .accessibilityHint("Saves this week and opens next week's dinners. You can swap any of them.")
            }
            if !week.repeatableDinners.isEmpty {
                Button("Pick dinners to repeat", systemImage: "arrow.clockwise", action: repeatDinners)
                    .buttonStyle(ChipStyle())
            }
            Button(action: skipNextWeek) { Label("Skip a week", systemImage: "pause.circle") }
                .buttonStyle(ChipStyle())
                .accessibilityHint("No shopping and no reminder for a week. Nothing is lost.")
        }
        .task(id: week) {
            guard let next = try? week.readyNextWeek(after: try? week.groceryMenu()),
                  let menu = try? next.currentMenu() else { preview = nil; return }
            preview = NextWeekPreview(dinners: next.slots.count, cents: menu.basket.totals.subtotalCents, favorites: next.favoritesPlanned)
        }
    }
}

struct RepeatDinnersSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var selected: Set<String>
    let week: SundayWeek
    let start: (Set<String>) -> Void

    init(week: SundayWeek, start: @escaping (Set<String>) -> Void) {
        self.week = week
        self.start = start
        _selected = State(initialValue: Set(week.repeatableDinners).intersection(week.favorites))
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    ForEach(week.repeatableDinners, id: \.self) { id in
                        if let recipe = week.recipe(for: id) {
                            Toggle(recipe.name, isOn: Binding(get: { selected.contains(id) }, set: { enabled in
                                if enabled { selected.insert(id) } else { selected.remove(id) }
                            }))
                        }
                    }
                } footer: {
                    Text("Easy Dinners fills the remaining dinner slots. Check leftovers before the new grocery list counts them.")
                }
            }
            .screenBackground()
            .navigationTitle("Dinners to repeat")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
            .safeAreaInset(edge: .bottom) {
                Button("Start next week") { start(selected); dismiss() }
                    .buttonStyle(KitchenPrimaryStyle())
                    .padding(12)
                    .background(Color.canvas)
            }
        }
        .presentedTint()
    }
}

/// Shown once on a week the app planned: one tap to accept, or swap any dinner below.
struct ReadyWeekBanner: View {
    let week: SundayWeek
    let accept: () -> Void
    let checkLeftovers: () -> Void

    var body: some View {
        RhythmCard {
            Kicker("Your week is ready", color: .ink)
            Text(week.favoritesPlanned > 0
                 ? "Planned around your \(plural(week.favoritesPlanned, "favorite", "favorites")). Swap any dinner below."
                 : "Swap any dinner below, or keep them all.")
                .font(.body).foregroundStyle(Color.ink).fixedSize(horizontal: false, vertical: true)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) { buttons }
                VStack(alignment: .leading, spacing: 8) { buttons }
            }
        }
    }

    @ViewBuilder private var buttons: some View {
        Button(action: accept) { Label("Looks good", systemImage: "checkmark") }
            .buttonStyle(ChipStyle(filled: true))
        if !week.suggestions.isEmpty && week.pantry.isEmpty {
            Button(action: checkLeftovers) { Label("Leftovers from last week?", systemImage: "cabinet") }
                .buttonStyle(ChipStyle())
        }
    }
}

/// A skipped week is a normal week, not a failure.
struct SkippingBanner: View {
    let until: Date
    let planNow: () -> Void

    var body: some View {
        RhythmCard {
            Kicker("Skipping a week", color: .ink)
            Text("Nothing to shop for until \(until.formatted(.dateTime.weekday(.wide).month().day())). Your next week will be ready when you’re back.")
                .font(.body).foregroundStyle(Color.ink).fixedSize(horizontal: false, vertical: true)
            Button(action: planNow) { Label("Plan a week now", systemImage: "calendar.badge.plus") }
                .buttonStyle(ChipStyle())
        }
    }
}

/// A one-time invitation at a new year or school year to revisit the household, budget and tastes.
struct FreshStartCard: View {
    let title: String
    let update: () -> Void
    let dismiss: () -> Void

    var body: some View {
        RhythmCard {
            Kicker(title, color: .ink)
            Text("Want to change who’s eating, your budget or the foods you like?")
                .font(.body).foregroundStyle(Color.ink).fixedSize(horizontal: false, vertical: true)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) { buttons }
                VStack(alignment: .leading, spacing: 8) { buttons }
            }
        }
    }

    @ViewBuilder private var buttons: some View {
        Button(action: update) { Label("Update household", systemImage: "person.2") }.buttonStyle(ChipStyle())
        Button("Not now", action: dismiss).buttonStyle(ChipStyle())
    }
}

/// The week as plain text for a partner: dinners, then the packages to buy.
func weekShareText(_ week: SundayWeek) -> String {
    let names = week.slots.enumerated().compactMap { index, id in
        week.recipe(for: id).map { "\(week.dinnerDays?[id]?.title ?? String(index + 1)). \($0.name)" }
    }
    var text = "This week’s dinners for \(week.people)\n" + names.joined(separator: "\n")
    if let menu = try? week.groceryMenu(), !menu.basket.purchaseLines.isEmpty {
        text += (week.pickup == nil ? "\n\nTo buy\n" : "\n\nOriginal shopping list\n") + menu.basket.purchaseLines.map { "• \($0.packages)× \($0.name) (\($0.packageLabel))" }.joined(separator: "\n")
        if let day = week.shoppingDay { text += "\n\nShopping on \(day.title)" }
    }
    if let extras = week.extras?.filter({ !$0.checked }), !extras.isEmpty {
        text += "\n\nAlso buy\n" + extras.map { "• \($0.name)" }.joined(separator: "\n")
    }
    return text + "\n\nFrom Easy Dinners. Costs are estimates; the store sets real prices."
}
