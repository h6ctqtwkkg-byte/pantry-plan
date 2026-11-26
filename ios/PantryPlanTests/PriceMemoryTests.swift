import XCTest
@testable import PantryPlan

final class PriceMemoryTests: XCTestCase {
    private let receipt = [
        "WALMART SUPERCENTER",
        "GV BNLS CHKN BRST 007874237012 F 9.47 N",
        "FRESH GREEN ONION 000000004068 F 0.88 N",
        "YELLOW ONIONS 3LB 003338365020 F 2.97 N",
        "BELL PEPPER 000000004065",
        "2 AT 1 FOR 0.84 1.68 N",
        "GV SALSA MED 007874201110 F 2.24 N",
        "SUBTOTAL 17.24",
        "TAX 1 7.250 % 0.12",
        "TOTAL 17.36",
        "DEBIT TEND 17.36",
    ]

    func testReceiptLinesKeepPricesAndSkipTotalsTaxAndPayment() {
        let lines = ReceiptParser.lines(from: receipt)
        XCTAssertEqual(lines.map(\.cents), [947, 88, 297, 84, 224])
        XCTAssertFalse(lines.contains { $0.text.contains("TOTAL") || $0.text.contains("TAX") })
        XCTAssertTrue(lines[3].text.contains("BELL PEPPER"), "A multi-buy line prices one item under its name line")
    }

    func testSuggestionsMatchGroceriesWithoutConfusingGreenAndYellowOnions() {
        let lines = ReceiptParser.lines(from: receipt)
        XCTAssertEqual(ReceiptParser.suggestion(for: "chicken", in: lines)?.cents, 947)
        XCTAssertEqual(ReceiptParser.suggestion(for: "green-onions", in: lines)?.cents, 88)
        XCTAssertEqual(ReceiptParser.suggestion(for: "onion", in: lines)?.cents, 297)
        XCTAssertEqual(ReceiptParser.suggestion(for: "pepper", in: lines)?.cents, 84)
        XCTAssertEqual(ReceiptParser.suggestion(for: "salsa", in: lines)?.cents, 224)
        XCTAssertNil(ReceiptParser.suggestion(for: "penne", in: lines))
    }

    func testMemoryKeepsDatesAndNoticesOnlyRises() throws {
        var memory = PriceMemory()
        let first = Date(timeIntervalSince1970: 1_790_000_000)
        memory.record(["chicken": 897, "salsa": 224, "rice": 0], at: first, fromReceipt: true)
        XCTAssertNil(memory.prices["rice"], "A zero is not a price")
        memory.record(["chicken": 947, "salsa": 199], at: first.addingTimeInterval(604_800), fromReceipt: false)
        memory.record(["chicken": 947], at: first.addingTimeInterval(700_000), fromReceipt: true)
        XCTAssertEqual(memory.prices["chicken"]?.previousCents, 897, "Recording the same price again keeps the earlier one to compare")
        let menu = try SundayPilot.quote(slots: ["fajitas"], people: 2, budgetCents: 4000, pantry: [:])
        let rises = memory.rises(for: menu.basket.purchaseLines)
        XCTAssertEqual(rises.map(\.name), ["Frozen chicken breasts"])
        XCTAssertEqual(rises.first?.from, 897)
        XCTAssertEqual(PriceMemory.decode(memory.encoded()), memory)
    }

    func testRecordedEstimatesRequireMatchingStoreAndPackageSize() throws {
        let menu = try SundayPilot.quote(slots: ["fajitas"], people: 2, budgetCents: 4000, pantry: [:])
        let lines = menu.basket.purchaseLines
        let line = try XCTUnwrap(lines.first)
        let when = Date(timeIntervalSince1970: 1_790_000_000)
        var memory = PriceMemory()
        memory.record([line.id: 199], at: when, fromReceipt: true)
        XCTAssertNil(memory.estimate(for: lines, storeID: PriceMemory.pilotStoreID))
        memory.record([line.id: 199], at: when, fromReceipt: true,
                      storeID: PriceMemory.pilotStoreID, packageSizes: [line.id: line.packageQty * 2])
        XCTAssertNil(memory.estimate(for: lines, storeID: PriceMemory.pilotStoreID))
        memory.record([line.id: 199], at: when, fromReceipt: true,
                      storeID: PriceMemory.pilotStoreID, packageSizes: [line.id: line.packageQty])
        XCTAssertNil(memory.estimate(for: lines, storeID: "other-store"))
        let partial = try XCTUnwrap(memory.estimate(for: lines, storeID: PriceMemory.pilotStoreID))
        XCTAssertEqual(partial.cents, 199 * line.packages)
        XCTAssertEqual(partial.oldestDate, when)
        XCTAssertFalse(partial.isComplete)
    }
}
