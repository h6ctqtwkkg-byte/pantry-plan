import XCTest
@testable import PantryPlan

private struct FixtureOrderProvider: OrderHistoryProvider {
    enum Behavior: Sendable { case reply, late, hang, fail(OrderHistoryError), privateFailure }
    var retailer: OrderRetailer { .walmart }
    var isTestData: Bool { true }
    let page: StoreOrderPage
    var behavior: Behavior = .reply
    func orders() async throws -> StoreOrderPage {
        switch behavior {
        case .reply: return page
        case .late: try? await Task.sleep(nanoseconds: 50_000_000); return page
        case .hang: try await Task.sleep(nanoseconds: 30_000_000_000); return page
        case .fail(let error): throw error
        case .privateFailure: throw NSError(domain: "PRIVATE_ORDER_DETAILS", code: 1)
        }
    }
}

@MainActor
final class OrderHistoryTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1793750400)
    private func order(id: String = "TEST-ORDER-ONLY", age: TimeInterval = 0, total: Int? = 1500) -> StoreOrder {
        StoreOrder(id: id, placedAt: now.addingTimeInterval(-age), status: .completed, currency: "USD", totalCents: total,
                   items: [StoreOrderItem(id: "TEST-PRODUCT", name: "Fictional test apples", quantityLabel: "2 bags", lineTotalCents: 1000)])
    }
    private func page(_ orders: [StoreOrder]) -> StoreOrderPage { StoreOrderPage(orders: orders, hasMore: false) }

    func testDefaultHasNoOrderProviderOrInventedHistory() {
        let history = OrderHistoryModel()
        XCTAssertFalse(history.connected)
        XCTAssertFalse(history.isTestData)
        history.refresh()
        XCTAssertEqual(history.phase, .notConnected)
        XCTAssertNil(history.task)
        let app = AppModel(url: nil)
        app.runPlanner()
        app.setChecked("any-check", true)
        XCTAssertEqual(app.orderHistory.phase, .notConnected, "planning/checking cannot create retailer orders")
    }

    func testActualProviderRecordsAreSortedAndTotalsAreNeverRecomputed() async throws {
        let input = page([order(id: "TEST-OLDER", age: 86400), order(id: "TEST-NEWER", total: 1700)])
        let history = OrderHistoryModel(provider: FixtureOrderProvider(page: input), now: { self.now })
        XCTAssertTrue(history.isTestData, "the UI must label injected fixtures")
        history.refresh()
        await history.task?.value
        guard case .loaded(let result) = history.phase else { return XCTFail("\(history.phase)") }
        XCTAssertEqual(result.orders.map(\.id), ["TEST-NEWER", "TEST-OLDER"])
        XCTAssertEqual(result.orders[0].totalCents, 1700, "retailer total isn't replaced by the 1000-cent item sum")
    }

    func testAnUnavailableTotalRemainsUnavailableAndAnEmptyPageIsNotDisconnected() async throws {
        let history = OrderHistoryModel(provider: FixtureOrderProvider(page: page([order(total: nil)])), now: { self.now })
        history.refresh()
        await history.task?.value
        guard case .loaded(let result) = history.phase else { return XCTFail() }
        XCTAssertNil(result.orders[0].totalCents)
        history.setProvider(FixtureOrderProvider(page: page([])))
        history.refresh()
        await history.task?.value
        XCTAssertEqual(history.phase, .loaded(page([])))
        XCTAssertTrue(history.connected)
    }

    func testAccountReplacementOrDisconnectClearsDataAndIgnoresLateReplies() async throws {
        let history = OrderHistoryModel(provider: FixtureOrderProvider(page: page([order(id: "TEST-OLD-ACCOUNT")]), behavior: .late), now: { self.now })
        history.refresh()
        let older = history.task
        history.setProvider(FixtureOrderProvider(page: page([order(id: "TEST-NEW-ACCOUNT")])))
        history.refresh()
        await history.task?.value
        await older?.value
        guard case .loaded(let result) = history.phase else { return XCTFail() }
        XCTAssertEqual(result.orders.map(\.id), ["TEST-NEW-ACCOUNT"])
        history.setProvider(nil)
        XCTAssertEqual(history.phase, .notConnected)
        XCTAssertFalse(history.connected)
        XCTAssertNil(history.task)
    }

    func testTimeoutCancelAndSanitizedFailures() async throws {
        let history = OrderHistoryModel(provider: FixtureOrderProvider(page: page([]), behavior: .hang), timeoutSeconds: 0.02, now: { self.now })
        history.refresh()
        await history.task?.value
        XCTAssertEqual(history.phase, .failed(.timedOut))
        history.refresh()
        let pending = history.task
        history.cancel()
        await pending?.value
        XCTAssertEqual(history.phase, .idle)
        history.setProvider(FixtureOrderProvider(page: page([]), behavior: .privateFailure))
        history.refresh()
        await history.task?.value
        XCTAssertEqual(history.phase, .failed(.unavailable))
        history.setProvider(FixtureOrderProvider(page: page([]), behavior: .fail(.signInRequired)))
        history.refresh()
        await history.task?.value
        XCTAssertEqual(history.phase, .failed(.signInRequired))
    }

    func testDuplicateMalformedOversizedAndUnsupportedCurrencyPagesAreRejectedWhole() throws {
        let good = order()
        XCTAssertThrowsError(try validateOrderHistory(page([good, good]), now: now))
        let differentCurrency = StoreOrder(id: good.id, placedAt: good.placedAt, status: good.status, currency: "CAD", totalCents: 1000, items: good.items)
        XCTAssertThrowsError(try validateOrderHistory(page([differentCurrency]), now: now))
        XCTAssertThrowsError(try validateOrderHistory(page([order(total: -1)]), now: now))
        XCTAssertThrowsError(try validateOrderHistory(page([order(age: -86400)]), now: now))
        let badItem = StoreOrderItem(id: "TEST", name: "Bad\nname", quantityLabel: "1 bag", lineTotalCents: nil)
        let invalid = StoreOrder(id: good.id, placedAt: good.placedAt, status: good.status, currency: "USD", totalCents: nil, items: [badItem])
        XCTAssertThrowsError(try validateOrderHistory(page([invalid]), now: now))
        XCTAssertThrowsError(try validateOrderHistory(page((0...100).map { order(id: "TEST-\($0)") }), now: now))
    }

    func testOrdersAreAbsentFromBackupsAndErasingLocalDataDisconnectsThem() async throws {
        let app = AppModel(url: nil)
        app.orderHistory.setProvider(FixtureOrderProvider(page: page([order(id: "NEVER-PERSIST-THIS-ORDER")])) )
        app.orderHistory.refresh()
        await app.orderHistory.task?.value
        guard case .loaded = app.orderHistory.phase else { return XCTFail() }
        let backup = String(decoding: try app.exportBackup(), as: UTF8.self)
        XCTAssertFalse(backup.contains("NEVER-PERSIST"))
        XCTAssertFalse(backup.contains("orderHistory"))
        app.eraseAll()
        XCTAssertEqual(app.orderHistory.phase, .notConnected)
    }
}
