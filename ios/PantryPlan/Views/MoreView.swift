import SwiftUI

/// The More tab: everything outside the daily dinner and shopping flow, as a plain labeled list.
/// Rows push by value, so saved weeks keep their own String destinations on this stack.
/// Settings stays a self-contained sheet, presented by the root.
struct MoreView: View {
    @Environment(AppModel.self) private var model
    /// Lands on the Meals root after a saved week is reused.
    let openDinners: () -> Void
    let openSettings: () -> Void
    let openGroceries: () -> Void

    private enum Route: Hashable { case pantry, savedWeeks, orders }

    var body: some View {
        List {
            Section {
                Button(action: openGroceries) {
                    MoreRow(title: "Shopping list", detail: "Groceries for this planner", symbol: "basket")
                }
                NavigationLink(value: Route.pantry) {
                    MoreRow(title: "Pantry", detail: pantryDetail, fruit: .apple)
                }
                NavigationLink(value: Route.savedWeeks) {
                    MoreRow(title: "Saved weeks", detail: savedDetail, fruit: .berry)
                }
                NavigationLink(value: Route.orders) {
                    MoreRow(title: "Store order history",
                            detail: model.orderHistory.connected ? "Orders from your store account" : "Not connected yet",
                            fruit: .citrus)
                }
                Button(action: openSettings) {
                    MoreRow(title: "Settings", detail: "Prices, backup and AI", symbol: "gearshape")
                }
                .accessibilityHint("Opens settings")
            }
            .listRowBackground(Color.surface)
        }
        .screenBackground()
        .navigationTitle("Library")
        .navigationDestination(for: Route.self) { route in
            switch route {
            case .pantry: PantryView()
            case .savedWeeks: SavedWeeksView(openPlan: openDinners)
            case .orders: OrderHistoryView()
            }
        }
    }

    private var pantryDetail: String {
        let count = model.data.pantry.count
        return count == 0 ? "What you have at home" : "What you have at home · \(count) \(count == 1 ? "item" : "items")"
    }

    private var savedDetail: String {
        let count = model.data.weeks.count
        return count == 0 ? "None saved yet" : "\(count) saved"
    }
}

private struct MoreRow: View {
    let title: String
    let detail: String
    var fruit: Fruit? = nil
    var symbol: String? = nil

    var body: some View {
        HStack(spacing: 14) {
            Group {
                if let fruit {
                    FruitMark(fruit: fruit)
                } else if let symbol {
                    Image(systemName: symbol).font(.title3).foregroundStyle(Color.action)
                }
            }
            .frame(minWidth: 30)
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.body.weight(.semibold)).foregroundStyle(Color.ink)
                Text(detail).font(.subheadline).foregroundStyle(Color.inkSecondary)
            }
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}
