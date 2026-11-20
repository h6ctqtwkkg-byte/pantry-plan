import Foundation
import XCTest
@testable import PantryPlan

/// An in-process fixture. Returns a match only for the exact outbound request shape.
private final class FoodMatchProtocol: URLProtocol {
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        guard let url = request.url else { return }
        let body = request.httpBody ?? (try? request.httpBodyStream.map(read))
        let object = body.flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] }
        let matchesRequest = request.httpMethod == "POST" && url.path == "/v1/food-preferences"
            && request.value(forHTTPHeaderField: "Content-Type") == "application/json"
            && request.value(forHTTPHeaderField: "Authorization") == "Bearer fixture-pair"
            && object.map { Set($0.keys) == ["schemaVersion", "text"] && jsonInt($0["schemaVersion"]) == 1
                && $0["text"] as? String == "pasta, no sausage, and salmon" } == true
        let status: Int
        let payload: String
        if url.host == "unpaired.local" {
            status = 401
            payload = #"{"error":{"code":"unauthenticated"}}"#
        } else if matchesRequest {
            status = 200
            payload = #"{"schemaVersion":1,"preferredRecipeIds":["turkey-penne"],"excludedRecipeIds":["sausage-rice"],"unmatchedFoods":["salmon"]}"#
        } else {
            status = 400
            payload = #"{"error":{"code":"incorrect_fixture_request"}}"#
        }
        let response = HTTPURLResponse(url: url, statusCode: status, httpVersion: "HTTP/1.1",
                                       headerFields: ["Content-Type": "application/json"])!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Data(payload.utf8))
        client?.urlProtocolDidFinishLoading(self)
    }

    private func read(_ stream: InputStream) throws -> Data {
        stream.open()
        defer { stream.close() }
        var data = Data()
        var buffer = [UInt8](repeating: 0, count: 512)
        while true {
            let count = stream.read(&buffer, maxLength: buffer.count)
            if count < 0 { throw URLError(.cannotDecodeRawData) }
            if count == 0 { return data }
            data.append(contentsOf: buffer.prefix(count))
        }
    }

    override func stopLoading() {}
}

final class HaikuFoodClientTests: XCTestCase {
    func testExplicitMatchSendsOnlyTrimmedNoteAndAcceptsCheckedResponse() async throws {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [FoodMatchProtocol.self]
        let client = HaikuFoodClient(baseURL: URL(string: "https://mac.local:8443")!, pairingToken: "fixture-pair",
                                     configuration: configuration)
        let match = try await client.match(text: "  pasta, no sausage, and salmon\n")
        XCTAssertEqual(match, FoodPreferenceMatch(preferredRecipeIds: ["turkey-penne"],
                                                  excludedRecipeIds: ["sausage-rice"], unmatchedFoods: ["salmon"]))
    }

    func testUnpairedGatewayAndPlaintextCredentialFail() async {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [FoodMatchProtocol.self]
        for raw in ["https://unpaired.local:8443", "http://mac.local:8787"] {
            let client = HaikuFoodClient(baseURL: URL(string: raw)!, pairingToken: "fixture-pair", configuration: configuration)
            do {
                _ = try await client.match(text: "pasta")
                XCTFail("Unpaired route accepted")
            } catch {
                XCTAssertEqual(error as? FoodPreferenceConnectionError, .pairingRequired)
            }
        }
    }

    func testFoodMatchRejectsUnknownConflictingOrUnrequestedOutputs() throws {
        let valid: [String: Any] = ["schemaVersion": 1, "preferredRecipeIds": ["fajitas"],
                                    "excludedRecipeIds": [], "unmatchedFoods": ["Salmon"]]
        let text = "Chicken and salmon"
        let validData = try JSONSerialization.data(withJSONObject: valid)
        XCTAssertEqual(try HaikuFoodClient.parseMatch(validData, text: text).unmatchedFoods, ["Salmon"])
        for change: [String: Any] in [
            ["schemaVersion": true], ["preferredRecipeIds": ["made-up"]], ["excludedRecipeIds": ["fajitas"]],
            ["preferredRecipeIds": ["fajitas", "fajitas"]], ["unmatchedFoods": ["shrimp"]],
            ["unmatchedFoods": ["salmon", "Salmon"]], ["unmatchedFoods": [" "]], ["total": 1999]
        ] {
            let data = try JSONSerialization.data(withJSONObject: valid.merging(change) { _, new in new })
            XCTAssertThrowsError(try HaikuFoodClient.parseMatch(data, text: text))
        }
    }

    func testFoodNoteBoundsUseUnicodeScalars() throws {
        XCTAssertThrowsError(try HaikuFoodClient.normalizedText(" \n "))
        let boundary = String(repeating: "🥑", count: 500)
        XCTAssertEqual(try HaikuFoodClient.normalizedText(boundary), boundary)
        XCTAssertThrowsError(try HaikuFoodClient.normalizedText(boundary + "x"))
    }

    #if canImport(Security) && canImport(CryptoKit)
    func testPairingPinRequiresSameHostPortAndExactDERHash() {
        let url = URL(string: "https://kitchen.local:8443")!
        // SHA-256 of the UTF-8 bytes for "abc".
        let pin = "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"
        let delegate = FoodPreferenceRequestDelegate(baseURL: url, certificateSHA256: pin)
        let certificate = Data("abc".utf8)
        XCTAssertTrue(delegate.acceptsCertificate(certificate, host: "KITCHEN.local", port: 8443))
        XCTAssertFalse(delegate.acceptsCertificate(Data("abd".utf8), host: "kitchen.local", port: 8443))
        XCTAssertFalse(delegate.acceptsCertificate(certificate, host: "other.local", port: 8443))
        XCTAssertFalse(delegate.acceptsCertificate(certificate, host: "kitchen.local", port: 8787))
    }
    #endif

    func testRedirectsAreDeclinedEvenForHTTPS() async {
        let url = URL(string: "https://kitchen.local:8443")!
        let target = URL(string: "https://other.local:8443")!
        let delegate = FoodPreferenceRequestDelegate(baseURL: url, certificateSHA256: nil)
        let response = HTTPURLResponse(url: url, statusCode: 307, httpVersion: nil, headerFields: ["Location": target.absoluteString])!
        let task = URLSession.shared.dataTask(with: url)
        let accepted: URLRequest? = await withCheckedContinuation { continuation in
            delegate.urlSession(.shared, task: task, willPerformHTTPRedirection: response, newRequest: URLRequest(url: target)) {
                continuation.resume(returning: $0)
            }
        }
        XCTAssertNil(accepted)
    }
}

extension HaikuFoodClientTests {
    func testPhonePairingAcceptsOnlyThePrivateMacFormat() throws {
        let pin = String(repeating: "1", count: 64)
        let token = String(repeating: "a", count: 64)
        let suffix = "&port=50422#\(pin).\(token)"
        let valid = "pantryplan://pair?host=192.168.1.4" + suffix
        let parsed = try HaikuPairing(code: valid)
        XCTAssertEqual(parsed.baseURL.absoluteString, "https://192.168.1.4:50422")
        XCTAssertEqual(parsed.fingerprint, pin)
        XCTAssertEqual(parsed.token, token)
        for host in ["example.com", "8.8.8.8", "127.0.0.1", "10.00.0.1", "192.168.1.4.2"] {
            XCTAssertThrowsError(try HaikuPairing(code: "pantryplan://pair?host=" + host + suffix))
        }
        XCTAssertThrowsError(try HaikuPairing(code: valid.replacingOccurrences(of: "50422", with: "0")))
        XCTAssertThrowsError(try HaikuPairing(code: String(valid.dropLast())))
    }

    func testFoodNoteSurvivesNextWeekAndConstrainsPlansAndSwaps() throws {
        var week = SundayWeek()
        week.dinners = 1
        week.favorites = ["fajitas"]
        week.foodNote = SundayFoodNote(text: "pasta, no chicken", match: FoodPreferenceMatch(
            preferredRecipeIds: ["turkey-penne"], excludedRecipeIds: ["fajitas","burrito-bowls"], unmatchedFoods: []))
        try week.generate()
        XCTAssertEqual(week.slots, ["turkey-penne"])
        let menu = try week.currentMenu()
        let swaps = try SundayPilot.swaps(for: 0, menu: menu, people: week.people, budgetCents: week.budgetCents,
                                          pantry: [:], excluded: week.skippedRecipes)
        XCTAssertTrue(week.skippedRecipes.isDisjoint(with: swaps.map(\.recipe.id)))
        let next = week.nextWeek(after: menu)
        XCTAssertEqual(next.foodNote, week.foodNote)
        XCTAssertEqual(try JSONDecoder().decode(SundayWeek.self, from: JSONEncoder().encode(next)).foodNote, week.foodNote)
        var changed = week
        changed.foodNote = SundayFoodNote(text: "dumplings", match: nil)
        try changed.generate(updating: week)
        XCTAssertTrue(changed.skippedRecipes.isEmpty)
        XCTAssertEqual(changed.slots, ["fajitas"])
    }

    #if os(macOS)
    func testNativeSessionCanUseAPinnedSelfSignedPhoneCompanion() async throws {
        let fixture = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("test/support/e2e-phone-food.js")
        let node = Process()
        node.executableURL = URL(fileURLWithPath: "/usr/bin/env")
        node.arguments = ["node", fixture.path]
        let pipe = Pipe()
        node.standardOutput = pipe
        try node.run()
        defer { if node.isRunning { node.terminate() } }
        let raw = String(data: pipe.fileHandleForReading.availableData, encoding: .utf8) ?? ""
        let pair = try XCTUnwrap(URLComponents(string: raw.trimmingCharacters(in: .whitespacesAndNewlines)))
        let parts = try XCTUnwrap(pair.fragment).components(separatedBy: ".")
        let port = try XCTUnwrap(pair.queryItems?.first(where: { $0.name == "port" })?.value)
        let host = try XCTUnwrap(URL(string: "https://127.0.0.1:" + port))
        XCTAssertEqual(parts.count, 2)
        let client = HaikuFoodClient(baseURL: host, pairingToken: parts[1], certificateSHA256: parts[0])
        try await client.checkPairing()
        let result = try await client.match(text: "pasta, no chicken")
        XCTAssertEqual(result.preferredRecipeIds, ["turkey-penne"])
        var mismatched = client
        mismatched.certificateSHA256 = String(repeating: "0", count: 64)
        do {
            _ = try await mismatched.match(text: "pasta")
            XCTFail("A different certificate was accepted")
        } catch {
            XCTAssertEqual(error as? FoodPreferenceConnectionError, .certificateMismatch)
        }
    }
    #endif
}
