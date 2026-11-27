// Normalized retailer order history. No shipping provider is configured yet.
// Nothing is synthesized from plans/checklists, persisted, logged or included in backups.
import Foundation
import Observation

enum OrderRetailer: String, Sendable {
    case walmart
    var name: String { "Walmart" }
    // Purchase History link verified from Walmart's official Reorder help article, Nov 4, 2026.
    var purchaseHistoryURL: URL { URL(string: "https://www.walmart.com/orders")! }
}

enum StoreOrderStatus: String, Sendable {
    case placed, preparing, readyForPickup, onTheWay, completed, cancelled, unknown
    var label: String {
        switch self {
        case .placed: return "Placed"
        case .preparing: return "Preparing"
        case .readyForPickup: return "Ready for pickup"
        case .onTheWay: return "On the way"
        case .completed: return "Completed"
        case .cancelled: return "Cancelled"
        case .unknown: return "Status unavailable"
        }
    }
}

struct StoreOrderItem: Equatable, Identifiable, Sendable {
    let id: String
    let name: String
    /// Retailer's quantity description, including weight when applicable. Never inferred from recipe needs.
    let quantityLabel: String
    let lineTotalCents: Int?
}

struct StoreOrder: Equatable, Identifiable, Sendable {
    let id: String
    let placedAt: Date
    let status: StoreOrderStatus
    let currency: String
    /// Retailer-reported order total. Nil remains unavailable; never replaced by an app estimate.
    let totalCents: Int?
    let items: [StoreOrderItem]
}

struct StoreOrderPage: Equatable, Sendable {
    var orders: [StoreOrder]
    let hasMore: Bool
}

enum OrderHistoryError: Error, Equatable {
    case unavailable, signInRequired, invalidData, timedOut
    var message: String {
        switch self {
        case .unavailable: return "Couldn't load your store orders. Try again, or view them at the store."
        case .signInRequired: return "Your store connection needs you to sign in again. You can view your orders at the store."
        case .invalidData: return "The store returned order details Easy Dinners couldn't read. View your orders at the store."
        case .timedOut: return "Loading orders took too long. Try again, or view them at the store."
        }
    }
}

/// An approved, shopper-authorized adapter must implement this before real orders can load.
/// There is deliberately no guessed Walmart endpoint, account login or demo fallback.
protocol OrderHistoryProvider: Sendable {
    var retailer: OrderRetailer { get }
    /// Fakes must identify themselves; the UI labels all of their data as test data.
    var isTestData: Bool { get }
    func orders() async throws -> StoreOrderPage
}

func validateOrderHistory(_ page: StoreOrderPage, now: Date) throws -> StoreOrderPage {
    func validText(_ text: String, max: Int) -> Bool {
        !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && text.utf16.count <= max &&
        !text.unicodeScalars.contains { $0.value < 0x20 || $0.value == 0x7f }
    }
    func validAmount(_ amount: Int?) -> Bool { amount == nil || (0...Limits.maxCents).contains(amount!) }
    guard page.orders.count <= 100, Set(page.orders.map(\.id)).count == page.orders.count else { throw OrderHistoryError.invalidData }
    for order in page.orders {
        guard validText(order.id, max: 120), order.placedAt.timeIntervalSince1970.isFinite,
              order.placedAt >= Date(timeIntervalSince1970: 946684800), order.placedAt <= now.addingTimeInterval(300),
              order.currency == "USD", validAmount(order.totalCents), order.items.count <= 500,
              Set(order.items.map(\.id)).count == order.items.count else { throw OrderHistoryError.invalidData }
        for item in order.items {
            guard validText(item.id, max: 120), validText(item.name, max: 240), validText(item.quantityLabel, max: 80),
                  validAmount(item.lineTotalCents) else { throw OrderHistoryError.invalidData }
        }
    }
    var result = page
    result.orders.sort { $0.placedAt == $1.placedAt ? $0.id < $1.id : $0.placedAt > $1.placedAt }
    return result
}

@MainActor
@Observable
final class OrderHistoryModel {
    enum Phase: Equatable {
        case notConnected, idle, loading
        case loaded(StoreOrderPage)
        case failed(OrderHistoryError)
    }
    private(set) var phase: Phase
    private(set) var task: Task<Void, Never>?
    private var provider: (any OrderHistoryProvider)?
    private var runID: UUID?
    private let timeoutSeconds: Double
    private let now: () -> Date
    var retailer: OrderRetailer { provider?.retailer ?? .walmart }
    var isTestData: Bool { provider?.isTestData ?? false }
    var connected: Bool { provider != nil }

    init(provider: (any OrderHistoryProvider)? = nil, timeoutSeconds: Double = 20, now: @escaping () -> Date = Date.init) {
        self.provider = provider
        self.timeoutSeconds = timeoutSeconds
        self.now = now
        phase = provider == nil ? .notConnected : .idle
    }

    /// Replacing/disconnecting an account clears its private in-memory data and ignores late replies.
    func setProvider(_ provider: (any OrderHistoryProvider)?) {
        runID = nil
        task?.cancel()
        task = nil
        self.provider = provider
        phase = provider == nil ? .notConnected : .idle
    }

    func refresh() {
        guard let provider else { phase = .notConnected; return }
        task?.cancel()
        let id = UUID()
        runID = id
        phase = .loading
        let timeout = timeoutSeconds
        task = Task { [weak self] in
            let result: Result<StoreOrderPage, Error>
            do {
                let page = try await withThrowingTaskGroup(of: StoreOrderPage.self) { group in
                    group.addTask { try await provider.orders() }
                    group.addTask {
                        try await Task.sleep(nanoseconds: UInt64(timeout * 1_000_000_000))
                        throw OrderHistoryError.timedOut
                    }
                    defer { group.cancelAll() }
                    return try await group.next()!
                }
                result = .success(page)
            } catch { result = .failure(error) }
            guard let self, self.runID == id else { return }
            self.runID = nil
            self.task = nil
            do { self.phase = .loaded(try validateOrderHistory(result.get(), now: self.now())) }
            catch is CancellationError { self.phase = .idle }
            catch let error as OrderHistoryError { self.phase = .failed(error) }
            catch { self.phase = .failed(.unavailable) }
        }
    }

    func cancel() {
        guard phase == .loading else { return }
        runID = nil
        task?.cancel()
        task = nil
        phase = provider == nil ? .notConnected : .idle
    }
}
