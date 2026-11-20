import ActivityKit
import Foundation
import UIKit
import WatchConnectivity
import WidgetKit

/// Builds the plain week summary shared with the widget, the Watch and the Lock Screen count.
enum PantrySnapshotBuilder {
    static let shoppingKey = "sundayPilot.shopping.v1"

    static func make(week: SundayWeek?, recordData: Data?) -> PantrySnapshot {
        guard let week, let menu = try? week.groceryMenu() else { return .empty }
        let key = SundayShoppingRecord.key(weekID: week.id, basket: menu.basket)
        let record = recordData.flatMap { try? JSONDecoder().decode(SundayShoppingRecord.self, from: $0) }
        let checked = record?.listKey == key ? record?.checked ?? [] : []
        let lines = menu.basket.purchaseLines.sorted {
            let a = StoreAisle.of($0.id).rawValue, b = StoreAisle.of($1.id).rawValue
            return a == b ? $0.name < $1.name : a < b
        }
        let wrap = week.wrap
        let next = week.slots.firstIndex { week.cooked?.contains($0) != true }
        return PantrySnapshot(
            tonight: next.flatMap { i in SundayPilot.catalog.recipes.first { $0.id == week.slots[i] }?.name },
            tonightNumber: next.map { $0 + 1 },
            cooked: wrap.cooked, dinners: wrap.dinners, listKey: key,
            items: lines.map { .init(id: $0.id, name: $0.name, detail: "\($0.packages)× \($0.packageLabel)", checked: checked.contains($0.id)) },
            updatedAt: Date())
    }

    /// Ticks or unticks one grocery on this exact list. A tick meant for another list is ignored.
    static func setChecked(_ id: String, _ isChecked: Bool, listKey: String, defaults: UserDefaults = .standard) {
        var record = defaults.data(forKey: shoppingKey).flatMap { try? JSONDecoder().decode(SundayShoppingRecord.self, from: $0) }
            ?? SundayShoppingRecord(listKey: listKey)
        if record.listKey != listKey {
            guard currentListKey(defaults) == listKey else { return }
            record = SundayShoppingRecord(listKey: listKey)
        }
        if isChecked { record.checked.insert(id) } else { record.checked.remove(id) }
        if let data = try? JSONEncoder().encode(record) { defaults.set(data, forKey: shoppingKey) }
    }

    /// Replaces every tick on this exact list, used when the household list syncs.
    static func setAllChecked(_ ids: Set<String>, listKey: String, defaults: UserDefaults = .standard) {
        guard currentListKey(defaults) == listKey else { return }
        var record = defaults.data(forKey: shoppingKey).flatMap { try? JSONDecoder().decode(SundayShoppingRecord.self, from: $0) }
            ?? SundayShoppingRecord(listKey: listKey)
        if record.listKey != listKey { record = SundayShoppingRecord(listKey: listKey) }
        guard record.checked != ids else { return }
        record.checked = ids
        if let data = try? JSONEncoder().encode(record) { defaults.set(data, forKey: shoppingKey) }
    }

    static func currentListKey(_ defaults: UserDefaults = .standard) -> String? {
        guard let data = defaults.data(forKey: "sundayPilot.week.v1"),
              let week = try? JSONDecoder().decode(SundayWeek.self, from: data),
              let menu = try? week.groceryMenu() else { return nil }
        return SundayShoppingRecord.key(weekID: week.id, basket: menu.basket)
    }
}

/// Sends each new summary to the widget, the Watch and any running Lock Screen count.
@MainActor
enum DeviceBridge {
    private static var last: PantrySnapshot?

    static func publish(_ snapshot: PantrySnapshot) {
        var compare = snapshot
        compare.updatedAt = last?.updatedAt ?? snapshot.updatedAt
        guard compare != last else { return }
        last = snapshot
        PantryShared.save(snapshot)
        WidgetCenter.shared.reloadAllTimelines()
        WatchBridge.shared.send(snapshot)
        ShoppingLiveActivity.update(snapshot)
        Task { await HouseholdListSync.shared.sync(local: snapshot) }
    }

    /// Picks up ticks made on other phones while the app is open.
    static func pullHouseholdTicks() async {
        guard let last else { return }
        await HouseholdListSync.shared.sync(local: last)
    }
}

/// The Lock Screen and Dynamic Island cart count. Started only by the shopper.
@MainActor
enum ShoppingLiveActivity {
    static var isRunning: Bool { !Activity<ShoppingActivityAttributes>.activities.isEmpty }
    static var isAvailable: Bool { ActivityAuthorizationInfo().areActivitiesEnabled }

    private static func state(_ s: PantrySnapshot) -> ShoppingActivityAttributes.ContentState {
        .init(inCart: s.inCart, total: s.items.count, next: s.items.first { !$0.checked }?.name)
    }

    static func start(_ snapshot: PantrySnapshot) throws {
        guard !isRunning, !snapshot.items.isEmpty else { return }
        _ = try Activity.request(attributes: ShoppingActivityAttributes(title: "Pantry Plan"),
                                 content: .init(state: state(snapshot), staleDate: nil))
    }

    static func update(_ snapshot: PantrySnapshot) {
        let content = ActivityContent(state: state(snapshot), staleDate: nil)
        for activity in Activity<ShoppingActivityAttributes>.activities {
            Task {
                if snapshot.items.isEmpty || snapshot.inCart == snapshot.items.count {
                    // Everything's in the cart: show it briefly, then leave the Lock Screen.
                    await activity.end(content, dismissalPolicy: .after(Date().addingTimeInterval(15 * 60)))
                } else {
                    await activity.update(content)
                }
            }
        }
    }

    static func stop() {
        for activity in Activity<ShoppingActivityAttributes>.activities {
            Task { await activity.end(nil, dismissalPolicy: .immediate) }
        }
    }
}

/// Keeps the Watch checklist in step with the phone. Ticks from the Watch land on the phone's list.
final class WatchBridge: NSObject, WCSessionDelegate {
    static let shared = WatchBridge()

    func activate() {
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    func send(_ snapshot: PantrySnapshot) {
        guard WCSession.isSupported(), WCSession.default.activationState == .activated,
              WCSession.default.isPaired, WCSession.default.isWatchAppInstalled,
              let data = try? JSONEncoder().encode(snapshot) else { return }
        try? WCSession.default.updateApplicationContext(["snapshot": data])
    }

    private func apply(_ message: [String: Any]) {
        guard let id = message["id"] as? String, let checked = message["checked"] as? Bool,
              let key = message["listKey"] as? String else { return }
        DispatchQueue.main.async {
            PantrySnapshotBuilder.setChecked(id, checked, listKey: key)
        }
    }

    func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        guard activationState == .activated else { return }
        DispatchQueue.main.async { WatchBridge.shared.send(PantryShared.load()) }
    }
    func session(_ session: WCSession, didReceiveMessage message: [String: Any]) { apply(message) }
    func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any] = [:]) { apply(userInfo) }
    func sessionDidBecomeInactive(_ session: WCSession) {}
    func sessionDidDeactivate(_ session: WCSession) { WCSession.default.activate() }
}
