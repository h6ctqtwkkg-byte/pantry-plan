import SwiftUI

struct OrderHistoryView: View {
    @Environment(AppModel.self) private var model
    private var orders: OrderHistoryModel { model.orderHistory }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                if orders.isTestData {
                    FlatSection { MessageRow(text: "Test order data. These are not purchases.", tone: .caution) }
                }
                content
            }
            .padding(.bottom, 16)
        }
        .screenBackground()
        .navigationTitle("Store order history")
        .navigationBarTitleDisplayMode(.inline)
        .task { orders.refresh() }
        .onDisappear { orders.cancel() }
        .refreshable {
            orders.refresh()
            await orders.task?.value
        }
    }

    @ViewBuilder private var content: some View {
        switch orders.phase {
        case .notConnected:
            EmptyStateView(fruit: .citrus, title: "Store orders aren't connected",
                           message: "Easy Dinners needs access to your store's order history to show your latest and previous orders here.") {
                retailerLink
            }
            FlatSection {
                Text("Opens your Walmart account in the browser. Signing in there doesn't connect order history to Easy Dinners.")
                    .font(.footnote).foregroundStyle(Color.inkSecondary).fixedSize(horizontal: false, vertical: true)
            }
        case .idle, .loading:
            FlatSection(spacing: 12) {
                Text("Loading store orders…").font(.body.weight(.semibold)).foregroundStyle(Color.ink)
                ForEach(0..<3, id: \.self) { _ in
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Order date and status").font(.body)
                        Text("Order details and total").font(.subheadline)
                    }
                    .redacted(reason: .placeholder)
                    .accessibilityHidden(true)
                    .padding(.vertical, 8)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Loading store orders")
        case .failed(let error):
            FlatSection(spacing: 12) {
                MessageRow(text: error.message, tone: .caution, symbol: "exclamationmark.triangle")
                Button("Try again") { orders.refresh() }.buttonStyle(PrimaryButtonStyle())
                retailerLink
            }
        case .loaded(let page):
            if let latest = page.orders.first {
                SummaryField {
                    SectionTitle("Latest order")
                    NavigationLink { StoreOrderDetailView(orderID: latest.id) } label: {
                        OrderSummaryRow(order: latest, retailer: orders.retailer)
                    }
                    .buttonStyle(.plain)
                }
                if page.orders.count > 1 {
                    FlatSection(spacing: 0) {
                        SectionTitle("Previous orders").padding(.bottom, 8)
                        ForEach(Array(page.orders.dropFirst())) { order in
                            NavigationLink { StoreOrderDetailView(orderID: order.id) } label: {
                                OrderSummaryRow(order: order, retailer: orders.retailer)
                                    .padding(.vertical, 10)
                            }
                            .buttonStyle(.plain)
                            RowDivider()
                        }
                    }
                }
                FlatSection(spacing: 10) {
                    Text("Order details and totals are reported by \(orders.retailer.name).")
                        .font(.footnote).foregroundStyle(Color.inkSecondary).fixedSize(horizontal: false, vertical: true)
                    if page.hasMore {
                        Text("More orders are available in your store account.")
                            .font(.footnote).foregroundStyle(Color.inkSecondary).fixedSize(horizontal: false, vertical: true)
                    }
                    retailerLink
                }
            } else {
                EmptyStateView(fruit: .citrus, title: "No orders returned",
                               message: "Your connected store hasn't returned any orders. You can also check your purchase history at the store.") {
                    retailerLink
                }
            }
        }
    }

    private var retailerLink: some View {
        Link(destination: orders.retailer.purchaseHistoryURL) {
            Label("View orders at \(orders.retailer.name)", systemImage: "arrow.up.right.square")
        }
        .buttonStyle(SecondaryButtonStyle())
    }
}

private struct OrderSummaryRow: View {
    let order: StoreOrder
    let retailer: OrderRetailer

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            VStack(alignment: .leading, spacing: 6) {
                Text(order.placedAt.formatted(date: .abbreviated, time: .omitted))
                    .font(.body.weight(.semibold)).foregroundStyle(Color.ink)
                Text("\(retailer.name) · Order \(order.id)")
                    .font(.footnote).foregroundStyle(Color.inkSecondary)
                Badge(text: order.status.label, tone: order.status == .completed ? .good : .neutral)
                Text(order.totalCents.map { "\(formatCents($0)) USD" } ?? "Total unavailable")
                    .font(.body.weight(.semibold)).monospacedDigit().foregroundStyle(Color.ink)
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Color.inkSecondary)
                .accessibilityHidden(true)
        }
        .multilineTextAlignment(.leading)
        .frame(minHeight: 44)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

struct StoreOrderDetailView: View {
    @Environment(AppModel.self) private var model
    let orderID: String

    var body: some View {
        ScrollView {
            if case .loaded(let page) = model.orderHistory.phase,
               let order = page.orders.first(where: { $0.id == orderID }) {
                VStack(alignment: .leading, spacing: 0) {
                    SummaryField {
                        if model.orderHistory.isTestData { Badge(text: "Test order data", tone: .caution) }
                        Text(model.orderHistory.retailer.name).font(.rounded(.title2)).foregroundStyle(Color.ink)
                        Text("Order \(order.id)").font(.body.weight(.semibold)).foregroundStyle(Color.ink)
                        Text(order.placedAt.formatted(date: .abbreviated, time: .shortened))
                            .font(.subheadline).foregroundStyle(Color.inkSecondary)
                        Badge(text: order.status.label, tone: order.status == .completed ? .good : .neutral)
                        Text(order.totalCents.map { "Store-reported total: \(formatCents($0)) USD" } ?? "Order total unavailable")
                            .font(.body.weight(.semibold)).monospacedDigit().foregroundStyle(Color.ink)
                    }
                    FlatSection(spacing: 0) {
                        SectionTitle("Ordered items").padding(.bottom, 8)
                        if order.items.isEmpty {
                            Text("The store didn't provide item details.")
                                .font(.subheadline).foregroundStyle(Color.inkSecondary).padding(.vertical, 8)
                        }
                        ForEach(order.items) { item in
                            VStack(alignment: .leading, spacing: 4) {
                                Text(item.name).font(.body.weight(.semibold)).foregroundStyle(Color.ink)
                                Text(item.quantityLabel).font(.subheadline).foregroundStyle(Color.inkSecondary)
                                Text(item.lineTotalCents.map { "\(formatCents($0)) USD" } ?? "Item total unavailable")
                                    .font(.subheadline).monospacedDigit().foregroundStyle(Color.ink)
                            }
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.vertical, 10)
                            .accessibilityElement(children: .combine)
                            RowDivider()
                        }
                    }
                    FlatSection {
                        Link(destination: model.orderHistory.retailer.purchaseHistoryURL) {
                            Label("View at \(model.orderHistory.retailer.name)", systemImage: "arrow.up.right.square")
                        }
                        .buttonStyle(SecondaryButtonStyle())
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
            } else {
                EmptyStateView(fruit: .citrus, title: "Order unavailable",
                               message: "Go back to Store order history to refresh, or view your purchase history at the store.") { EmptyView() }
            }
        }
        .screenBackground()
        .navigationTitle("Order details")
        .navigationBarTitleDisplayMode(.inline)
    }
}
