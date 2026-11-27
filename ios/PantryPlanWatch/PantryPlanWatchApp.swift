import SwiftUI
import WatchConnectivity

@main
struct PantryPlanWatchApp: App {
    @StateObject private var model = WatchListModel()

    var body: some Scene {
        WindowGroup {
            WatchListView().environmentObject(model)
        }
    }
}

/// The phone's week, received over WatchConnectivity. Ticks go back to the phone, which owns the list.
@MainActor
final class WatchListModel: NSObject, ObservableObject, WCSessionDelegate {
    @Published var snapshot: PantrySnapshot = .empty
    @Published var waiting = true

    override init() {
        super.init()
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-ppSample") {
            snapshot = PantrySnapshot(tonight: "Sheet-pan chicken fajitas", tonightNumber: 2, cooked: 1, dinners: 5, listKey: "sample",
                                      items: [.init(id: "pepper", name: "Bell peppers", detail: "3× 1 pepper", checked: true),
                                              .init(id: "onion", name: "Yellow onions", detail: "1× 3 lb bag", checked: false),
                                              .init(id: "chicken", name: "Frozen chicken breasts", detail: "1× 3 lb bag", checked: false),
                                              .init(id: "cheese", name: "Shredded cheese", detail: "1× 8 oz bag", checked: false)],
                                      updatedAt: Date())
            waiting = false
            return
        }
        #endif
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    func toggle(_ item: PantrySnapshot.Item) {
        guard let i = snapshot.items.firstIndex(where: { $0.id == item.id }) else { return }
        snapshot.items[i].checked.toggle()
        let message: [String: Any] = ["id": item.id, "checked": snapshot.items[i].checked, "listKey": snapshot.listKey]
        guard WCSession.default.activationState == .activated else { return }
        if WCSession.default.isReachable {
            WCSession.default.sendMessage(message, replyHandler: nil) { _ in WCSession.default.transferUserInfo(message) }
        } else {
            WCSession.default.transferUserInfo(message)
        }
    }

    nonisolated private func receive(_ context: [String: Any]) {
        guard let snapshot = PantryShared.decode(context["snapshot"] as? Data) else { return }
        Task { @MainActor in
            self.snapshot = snapshot
            self.waiting = false
        }
    }

    nonisolated func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        receive(session.receivedApplicationContext)
    }
    nonisolated func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        receive(applicationContext)
    }
}

struct WatchListView: View {
    @EnvironmentObject private var model: WatchListModel

    var body: some View {
        NavigationStack {
            List {
                if model.waiting {
                    Text("Open Easy Dinners on your iPhone to see this week.")
                        .font(.footnote)
                } else {
                    if let tonight = model.snapshot.tonight {
                        Section("Tonight") {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(tonight).font(.headline)
                                Text("\(model.snapshot.cooked) of \(model.snapshot.dinners) cooked").font(.footnote).foregroundStyle(.secondary)
                            }
                        }
                    }
                    Section(model.snapshot.items.isEmpty ? "Nothing to buy"
                            : "\(model.snapshot.inCart) of \(model.snapshot.items.count) in the cart") {
                        ForEach(model.snapshot.items) { item in
                            Button { model.toggle(item) } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: item.checked ? "checkmark.circle.fill" : "circle")
                                        .foregroundStyle(item.checked ? .yellow : .secondary)
                                        .accessibilityHidden(true)
                                    VStack(alignment: .leading, spacing: 1) {
                                        Text(item.name).strikethrough(item.checked)
                                        Text(item.detail).font(.caption2).foregroundStyle(.secondary)
                                    }
                                }
                            }
                            .accessibilityValue(item.checked ? "In cart" : "Not yet")
                        }
                    }
                }
            }
            .navigationTitle("Easy Dinners")
        }
    }
}
