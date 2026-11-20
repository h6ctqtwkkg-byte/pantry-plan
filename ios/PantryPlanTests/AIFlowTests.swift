import XCTest
@testable import PantryPlan

/// Test double only. Nothing here is model output, and none of it ships in the app.
struct FakeDraftProvider: MealDraftProvider {
    enum Behavior: Sendable { case reply(Data), fail(AIError), hang }
    let behavior: Behavior
    func requestDraft(_ body: Data) async throws -> Data {
        switch behavior {
        case .reply(let d): return d
        case .fail(let e): throw e
        case .hang:
            try await Task.sleep(nanoseconds: 30_000_000_000)
            return Data()
        }
    }
}

/// Replies late and ignores cancellation, like a response already on its way when the app moved on.
struct LateDraftProvider: MealDraftProvider {
    let reply: Data
    func requestDraft(_ body: Data) async throws -> Data {
        try? await Task.sleep(nanoseconds: 50_000_000)
        return reply
    }
}

/// A request mentioning "older" replies late with `older`; any other replies at once with `newer`.
/// Chosen from the request, because the two calls can reach the provider in either order.
struct OlderNewerDraftProvider: MealDraftProvider {
    let older: Data, newer: Data
    func requestDraft(_ body: Data) async throws -> Data {
        if String(decoding: body, as: UTF8.self).contains("older") {
            try? await Task.sleep(nanoseconds: 50_000_000)
            return older
        }
        return newer
    }
}

actor BodyCapture {
    var body = Data()
    func store(_ data: Data) { body = data }
}

struct CapturingDraftProvider: MealDraftProvider {
    let capture: BodyCapture
    let reply: Data
    func requestDraft(_ body: Data) async throws -> Data {
        await capture.store(body)
        return reply
    }
}

/// Answers every request with a fixed body, for testing the client's byte limit.
final class StubResponseProtocol: URLProtocol {
    nonisolated(unsafe) static var body = Data()
    nonisolated(unsafe) static var headers: [String: String] = [:]
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func startLoading() {
        let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: Self.headers)!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Self.body)
        client?.urlProtocolDidFinishLoading(self)
    }
    override func stopLoading() {}
}

private func envelope(_ draft: Any) -> Data {
    try! JSONSerialization.data(withJSONObject: ["schemaVersion": 1, "draft": draft, "meta": ["provider": "fake-test", "model": "fake-model", "candidates": 1]])
}

private func selection(_ ids: [String], exclusions: [String] = []) -> [String: Any] {
    ["schemaVersion": 1, "interpretation": "Test interpretation", "excludedIngredientIds": exclusions,
     "candidates": ids.map { ["recipeId": $0, "reason": "Test reason", "adaptation": NSNull()] as [String: Any] }]
}

@MainActor
final class AIFlowTests: XCTestCase {
    private func model(_ behavior: FakeDraftProvider.Behavior, timeout: Double = 5) -> AppModel {
        let m = AppModel(url: nil, aiProvider: FakeDraftProvider(behavior: behavior), aiTimeoutSeconds: timeout)
        m.aiRequestText = "quick dinners"
        return m
    }

    private func run(_ m: AppModel) async {
        m.requestAIDraft()
        await m.aiTask?.value
    }

    private var ids: [String] { SampleData.catalog.recipes.map(\.id) }

    func testNotConnectedIsHonestAndPlannerStillWorks() throws {
        let m = AppModel(url: nil)
        XCTAssertFalse(m.aiConnected)
        m.aiRequestText = "quick dinners"
        m.requestAIDraft()
        XCTAssertEqual(m.aiPhase, .failed(AIError.notConnected.errorDescription!))
        XCTAssertNil(m.aiTask, "no request without a configured gateway")
        XCTAssertNil(m.data.plan, "no canned suggestions")
        let plan = try XCTUnwrap(m.runPlanner())
        XCTAssertEqual(plan.status, .within)
        XCTAssertEqual(plan.slots.count, 3)
        XCTAssertEqual(m.data.plan?.people, 2)
    }

    func testValidSelectionGoesThroughReviewToOrdinaryBasket() async throws {
        let picks = Array(ids.prefix(3))
        let m = model(.reply(envelope(selection(picks))))
        m.setDinners(5)
        await run(m)
        guard case .review(let draft) = m.aiPhase else { return XCTFail("\(m.aiPhase)") }
        XCTAssertEqual(draft.providerLabel, "fake-test · fake-model")
        XCTAssertEqual(draft.candidates.map(\.recipeId), picks)
        XCTAssertNil(m.data.plan, "nothing is planned before review")

        m.setCandidateAccepted(picks[2], false)
        let res = try XCTUnwrap(m.applyAIDraft())
        XCTAssertEqual(Set(m.data.plan!.slots).subtracting(picks[0...1]), [])
        XCTAssertEqual(res.evaluated, 6, "2 kept recipes x 5 dinners = C(6,5) plans")
        XCTAssertEqual(m.currentRun?.shortlistCount, 2)
        XCTAssertEqual(m.aiPhase, .idle)

        // The ordinary planner over the same recipes gives the same plan and basket.
        let direct = try planDinners(m.priceCatalog, people: 2, dinners: 5, budgetCents: 6000, allowedRecipeIds: Array(picks[0...1]))
        XCTAssertEqual(res.slots, direct.slots)
        XCTAssertEqual(m.currentBasket, direct.basket)
    }

    func testAdaptationUsesAppMathAndRoundTrips() async throws {
        let base = ids[0]
        let adaptation: [String: Any] = ["servings": 2, "ingredients": [["ingredientId": "rice", "unit": "g", "qty": 500]]]
        let draft: [String: Any] = ["schemaVersion": 1, "interpretation": "Simple rice", "excludedIngredientIds": [],
                                    "candidates": [["recipeId": base, "reason": "Fewer items", "adaptation": adaptation]]]
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString).appendingPathComponent("data.json")
        let m = AppModel(url: url, aiProvider: FakeDraftProvider(behavior: .reply(envelope(draft))))
        m.aiRequestText = "simple"
        m.setDinners(1)
        m.setPantryText("rice", "300")
        await run(m)
        let res = try XCTUnwrap(m.applyAIDraft())
        XCTAssertEqual(res.slots, ["ai-\(base)"])
        XCTAssertTrue(m.recipeName("ai-\(base)").hasSuffix("(AI-adapted)"))
        let basket = try XCTUnwrap(m.currentBasket)
        XCTAssertEqual(basket.line("rice").needed, 500, "the draft still describes the full recipe")
        XCTAssertEqual(basket.line("rice").pantryUsed, 300)
        XCTAssertEqual(basket.line("rice").toBuy, 200, "pantry is subtracted exactly once after AI review")
        // 500 g for 2 people against the fictional 907 g rice bag: one bag at the catalog's price.
        XCTAssertEqual(basket.line("rice").packages, 1)
        XCTAssertEqual(basket.totals.subtotalCents, m.product("rice").priceCents)
        XCTAssertEqual(SampleData.catalog.recipes.first { $0.id == base }, m.sample.recipes.first { $0.id == base }, "the sample is untouched")

        let reopened = AppModel(url: url)
        XCTAssertEqual(reopened.data, m.data)
        XCTAssertFalse(reopened.recovered)
        let copy = AppModel(url: nil)
        try copy.importBackup(try m.exportBackup())
        XCTAssertEqual(copy.data, m.data)

        let week = try m.saveWeek(named: "AI week")
        XCTAssertEqual(try weekBasket(week).totals.subtotalCents, basket.totals.subtotalCents)
        m.startNewWeek()
        XCTAssertEqual(m.data.aiRecipes, [])
        XCTAssertEqual(m.data.weeks.first?.id, week.id, "the saved week keeps its own copy")
        XCTAssertEqual(try weekBasket(m.data.weeks[0]).totals.subtotalCents, basket.totals.subtotalCents)
    }

    func testRunningThePlannerAgainClearsAdaptedRecipes() async throws {
        let adaptation: [String: Any] = ["servings": 2, "ingredients": [["ingredientId": "rice", "unit": "g", "qty": 500]]]
        let draft: [String: Any] = ["schemaVersion": 1, "interpretation": "x", "excludedIngredientIds": [],
                                    "candidates": [["recipeId": ids[0], "reason": "y", "adaptation": adaptation]]]
        let m = model(.reply(envelope(draft)))
        m.setDinners(5)
        await run(m)
        m.applyAIDraft()
        let res = try XCTUnwrap(m.runPlanner())
        XCTAssertEqual(m.data.aiRecipes, [])
        XCTAssertEqual(res.evaluated, 462, "back to all 7 samples: C(11,5) plans for 5 dinners")
        XCTAssertNil(m.currentRun?.shortlistCount)
    }

    func testBadDraftsChangeNothing() async throws {
        let id = ids[0]
        func adapted(_ item: [String: Any]) -> [String: Any] {
            ["schemaVersion": 1, "interpretation": "x", "excludedIngredientIds": [],
             "candidates": [["recipeId": id, "reason": "y", "adaptation": ["servings": 2, "ingredients": [item]]]]]
        }
        var withPrice = selection([id]); withPrice["totalCents"] = 100
        let usedIngredient = SampleData.catalog.recipes[0].ingredients[0].ingredientId
        let bad: [Any] = [
            "{not json",
            withPrice,
            selection(["lobster"]),
            selection([id], exclusions: [usedIngredient]),
            adapted(["ingredientId": "saffron", "unit": "g", "qty": 1]),
            adapted(["ingredientId": "rice", "unit": "ml", "qty": 1]),
            adapted(["ingredientId": "rice", "unit": "g", "qty": 1.5]),
            adapted(["ingredientId": "rice", "unit": "g", "qty": 1, "priceCents": 5]),
        ]
        for draft in bad {
            let m = model(.reply(envelope(draft)))
            m.runPlanner()
            let before = m.data
            await run(m)
            XCTAssertEqual(m.aiPhase, .failed(AIError.rejectedDraft("").errorDescription!), "\(draft)")
            XCTAssertNil(m.applyAIDraft())
            XCTAssertEqual(m.data, before)
        }
    }

    func testProviderFailuresAreShownNotHidden() async {
        for e in [AIError.notConnected, .limited, .refused, .failed("x")] {
            let m = model(.fail(e))
            await run(m)
            XCTAssertEqual(m.aiPhase, .failed(e.errorDescription!))
        }
        let bare = model(.reply(Data("{}".utf8)))
        await run(bare)
        XCTAssertEqual(bare.aiPhase, .failed(AIError.failed("").errorDescription!), "an envelope must name its provider")
    }

    func testTimeoutCancelsAndReports() async {
        let m = model(.hang, timeout: 0.05)
        await run(m)
        XCTAssertEqual(m.aiPhase, .failed(AIError.timedOut.errorDescription!))
    }

    func testCancelStopsTheRequest() async {
        let m = model(.hang)
        m.requestAIDraft()
        XCTAssertEqual(m.aiPhase, .running)
        m.cancelAIDraft()
        XCTAssertEqual(m.aiPhase, .cancelled)
        await m.aiTask?.value
        XCTAssertEqual(m.aiPhase, .cancelled)
    }

    func testRequestTextIsBounded() {
        let m = model(.hang)
        m.aiRequestText = "   "
        m.requestAIDraft()
        XCTAssertNil(m.aiTask)
        m.aiRequestText = String(repeating: "x", count: DraftLimits.maxRequestChars + 1)
        m.requestAIDraft()
        XCTAssertNil(m.aiTask)
    }

    func testAppliedDraftRespectsInvalidPantry() async throws {
        let m = model(.reply(envelope(selection([ids[0]]))))
        await run(m)
        m.setPantryText("eggs", "1.5")
        XCTAssertNil(m.applyAIDraft())
        XCTAssertTrue(m.planNeedsPantryFix)
        XCTAssertNil(m.data.plan)
    }

    func testShortlistBoundAndScopedSearch() throws {
        let catalog = SampleData.catalog
        let r = try planFromShortlist(catalog, shortlist: Array(ids.prefix(2)), people: 2, dinners: 7, budgetCents: 0)
        XCTAssertEqual(r.evaluated, 8)
        XCTAssertTrue(r.slots.allSatisfy { ids.prefix(2).contains($0) })
        XCTAssertThrowsError(try planFromShortlist(catalog, shortlist: (0...DraftLimits.maxCandidates).map { "r\($0)" }, people: 2, dinners: 7, budgetCents: 0))
    }

    func testRequestBodyCarriesNoModelOrPrices() throws {
        let body = try encodeDraftRequest(text: "x", people: 2, dinners: 5, recipes: SampleData.catalog.recipes,
                                          ingredients: SampleData.catalog.ingredients, excludedIngredientIds: [])
        let o = try XCTUnwrap(JSONSerialization.jsonObject(with: body) as? [String: Any])
        XCTAssertEqual(Set(o.keys), ["schemaVersion", "request", "people", "dinners", "excludedIngredientIds", "ingredients", "recipes", "pantry"])
        XCTAssertEqual((o["pantry"] as? [Any])?.count, 0)
        let text = String(decoding: body, as: UTF8.self)
        XCTAssertFalse(text.contains("priceCents"))
        XCTAssertFalse(text.contains("packageQty"))
    }

    func testGatewayURLIsLoopbackOnly() throws {
        for good in ["http://127.0.0.1:8787", "http://localhost:8787", " http://127.0.0.1:1234 "] {
            XCTAssertNoThrow(try validateGatewayURL(good), good)
        }
        for bad in ["", "https://example.test", "https://127.0.0.1:8787", "http://192.0.2.1:8787", "http://example.test:8787",
                    "http://127.0.0.1", "http://127.0.0.1:8787/v1", "http://u:p@127.0.0.1:8787", "http://127.0.0.1:8787?x=1"] {
            XCTAssertThrowsError(try validateGatewayURL(bad), bad)
        }
        let m = AppModel(url: nil)
        XCTAssertThrowsError(try m.setGatewayURL("https://example.test"))
        XCTAssertFalse(m.aiConnected)
        try m.setGatewayURL("http://127.0.0.1:8787")
        XCTAssertTrue(m.aiConnected)
        try m.setGatewayURL("")
        XCTAssertFalse(m.aiConnected)
    }

    func testGatewayErrorMapping() {
        func map(_ status: Int, _ code: String, detail: String? = nil) -> AIError {
            var e: [String: Any] = ["code": code]
            if let detail { e["detail"] = detail }
            return gatewayError(status: status, body: try! JSONSerialization.data(withJSONObject: ["error": e]))
        }
        XCTAssertEqual(map(503, "ai_not_configured"), .notConnected)
        XCTAssertEqual(map(502, "provider_auth_failed"), .notConnected)
        XCTAssertEqual(map(504, "provider_timeout"), .timedOut)
        XCTAssertEqual(map(429, "daily_cap_reached"), .limited)
        XCTAssertEqual(map(422, "model_refused"), .refused)
        XCTAssertEqual(map(502, "invalid_model_output", detail: "unknown_recipe"), .rejectedDraft("unknown_recipe"))
        XCTAssertEqual(map(500, "internal_error"), .failed("internal_error"))
        XCTAssertEqual(gatewayError(status: 500, body: Data()), .failed("http_500"))
    }

    /// Real client -> real gateway -> fake upstream. Runs only under test/support/e2e-gateway.js.
    func testClientThroughRealGatewayWithFakeUpstream() async throws {
        guard let raw = ProcessInfo.processInfo.environment["PANTRY_E2E_GATEWAY"] else { throw XCTSkip("needs test/support/e2e-gateway.js") }
        let client = GatewayMealDraftClient(baseURL: try validateGatewayURL(raw), timeout: 10)
        let m = AppModel(url: nil, aiProvider: client, aiTimeoutSeconds: 10)
        m.aiRequestText = "quick dinners"
        m.setPantryText("rice", "200")
        m.requestAIDraft()
        await m.aiTask?.value
        guard case .review(let draft) = m.aiPhase else { return XCTFail("\(m.aiPhase)") }
        XCTAssertEqual(draft.providerLabel, "openai_compatible · fake-upstream-not-a-model")
        let res = try XCTUnwrap(m.applyAIDraft())
        XCTAssertEqual(Set(res.slots), [SampleData.catalog.recipes[0].id])
        XCTAssertEqual(m.currentBasket?.line("rice").pantryUsed, 200)
        XCTAssertEqual(m.currentRun?.shortlistCount, 1)
    }

    func testRefusedConnectionReadsAsNotConnected() async throws {
        // Port 9 (discard) has no listener here, so this never reaches anything.
        let client = GatewayMealDraftClient(baseURL: try validateGatewayURL("http://127.0.0.1:9"), timeout: 5)
        let m = AppModel(url: nil, aiProvider: client, aiTimeoutSeconds: 5)
        m.aiRequestText = "quick dinners"
        m.requestAIDraft()
        await m.aiTask?.value
        XCTAssertEqual(m.aiPhase, .failed(AIError.notConnected.errorDescription!))
        XCTAssertNil(m.data.plan)
    }

    // MARK: QA-003: stale drafts

    private let staleMessage = "Your request, pantry, people, dinners or allowed recipes changed, so those suggestions were cleared. Ask again."

    func testExclusionDuringRequestDiscardsTheLateResponse() async throws {
        let id = ids[0]
        let m = AppModel(url: nil, aiProvider: LateDraftProvider(reply: envelope(selection([id]))))
        m.aiRequestText = "quick"
        m.requestAIDraft()
        let task = m.aiTask
        m.setAllowed(id, false)
        XCTAssertEqual(m.aiPhase, .failed(staleMessage))
        await task?.value
        XCTAssertEqual(m.aiPhase, .failed(staleMessage), "the late response must not become a review")
        XCTAssertNil(m.applyAIDraft())
        XCTAssertNil(m.data.plan)
    }

    func testExclusionAfterReviewCannotPlanDisallowedRecipeAndKeepsExistingPlan() async throws {
        let id = ids[0]
        let m = model(.reply(envelope(selection([id, ids[1]]))))
        m.setAllowed(ids[2], false)
        let existing = try XCTUnwrap(m.runPlanner()).slots
        await run(m)
        guard case .review = m.aiPhase else { return XCTFail("\(m.aiPhase)") }
        m.setAllowed(id, false)
        XCTAssertEqual(m.aiPhase, .failed(staleMessage))
        XCTAssertNil(m.applyAIDraft())
        XCTAssertEqual(m.data.plan?.slots, existing, "the existing plan is unchanged")
        XCTAssertEqual(m.data.aiRecipes, [])
    }

    func testEditingRequestWhilePendingDiscardsTheLateResponse() async throws {
        let m = AppModel(url: nil, aiProvider: LateDraftProvider(reply: envelope(selection([ids[0]]))))
        m.setAllowed(ids[2], false)
        let existing = try XCTUnwrap(m.runPlanner()).slots
        m.aiRequestText = "quick dinners"
        m.requestAIDraft()
        let task = m.aiTask
        m.aiRequestText = "no eggs"
        XCTAssertEqual(m.aiPhase, .failed(staleMessage))
        await task?.value
        XCTAssertEqual(m.aiPhase, .failed(staleMessage), "the late response must not sit beside the new text")
        XCTAssertNil(m.applyAIDraft())
        XCTAssertEqual(m.data.plan?.slots, existing, "the existing plan is unchanged")
    }

    func testEditingRequestDuringReviewClearsItAndKeepsThePlan() async throws {
        let m = model(.reply(envelope(selection([ids[0]]))))
        m.setAllowed(ids[2], false)
        let existing = try XCTUnwrap(m.runPlanner()).slots
        await run(m)
        guard case .review = m.aiPhase else { return XCTFail("\(m.aiPhase)") }
        m.aiRequestText = "no eggs"
        XCTAssertEqual(m.aiPhase, .failed(staleMessage))
        XCTAssertNil(m.applyAIDraft())
        XCTAssertEqual(m.data.plan?.slots, existing)
        m.aiRequestText = "quick dinners" // restoring the old text doesn't bring the draft back
        XCTAssertEqual(m.aiPhase, .failed(staleMessage))
        XCTAssertNil(m.applyAIDraft())
    }

    func testSpacingOnlyEditsKeepTheReviewAndRequestIsSentNormalized() async throws {
        let m = model(.reply(envelope(selection([ids[0]]))))
        await run(m)
        m.aiRequestText = "  quick \n  dinners "
        guard case .review = m.aiPhase else { return XCTFail("the same request keeps its review") }
        XCTAssertNotNil(m.applyAIDraft())

        let capture = BodyCapture()
        let c = AppModel(url: nil, aiProvider: CapturingDraftProvider(capture: capture, reply: envelope(selection([ids[0]]))))
        c.aiRequestText = "  quick \n  dinners "
        await run(c)
        let bytes = await capture.body
        let sent = try XCTUnwrap(JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        XCTAssertEqual(sent["request"] as? String, "quick dinners")
    }

    func testPeopleOrDinnersChangeClearsReviewAndNoOpEditsDoNot() async throws {
        let m = model(.reply(envelope(selection([ids[0]]))))
        m.setPantryText("rice", "100")
        await run(m)
        m.setAllowed(ids[0], true) // already allowed
        m.setPeople(m.data.settings.people)
        m.setPantryText("rice", "0100") // formatting alone doesn't change the saved quantity
        guard case .review = m.aiPhase else { return XCTFail("unrelated edits keep the review") }
        m.setDinners(m.data.settings.dinners + 1)
        XCTAssertEqual(m.aiPhase, .failed(staleMessage))

        let again = model(.reply(envelope(selection([ids[0]]))))
        await run(again)
        again.setPeople(again.data.settings.people + 1)
        XCTAssertEqual(again.aiPhase, .failed(staleMessage))
    }

    func testRequestSharesValidatedPantryQuantitiesWithoutProductOrPriceData() async throws {
        let capture = BodyCapture()
        let m = AppModel(url: nil, aiProvider: CapturingDraftProvider(capture: capture, reply: envelope(selection([ids[0]]))))
        m.aiRequestText = "Use my pantry"
        m.setPantryText("rice", "900")
        m.setPantryText("eggs", "12")
        m.setPantryText("onion", "0")
        await run(m)
        let capturedBody = await capture.body
        let sent = try XCTUnwrap(JSONSerialization.jsonObject(with: capturedBody) as? [String: Any])
        let pantry = try XCTUnwrap(sent["pantry"] as? [[String: Any]])
        XCTAssertEqual(pantry.map { $0["ingredientId"] as? String }, ["eggs", "rice"])
        XCTAssertEqual(pantry.map { $0["unit"] as? String }, ["count", "g"])
        XCTAssertEqual(pantry.map { $0["qty"] as? Int }, [12, 900])
        XCTAssertNil(sent["priceBook"])
        XCTAssertNil(sent["budgetCents"])
        XCTAssertNil(sent["shoppingTrips"])
    }

    func testPantryEditDuringRequestDiscardsTheLateReplyAndKeepsThePlan() async throws {
        let m = AppModel(url: nil, aiProvider: LateDraftProvider(reply: envelope(selection([ids[0]]))))
        m.aiRequestText = "Use my pantry"
        m.setPantryText("rice", "100")
        let existing = try XCTUnwrap(m.runPlanner()).slots
        m.requestAIDraft()
        let old = m.aiTask
        m.setPantryText("rice", "200")
        XCTAssertEqual(m.aiPhase, .failed(staleMessage))
        await old?.value
        XCTAssertEqual(m.aiPhase, .failed(staleMessage))
        XCTAssertNil(m.applyAIDraft())
        XCTAssertEqual(m.data.plan?.slots, existing)
    }

    func testPantryRemovalAndInvalidTypingClearReviewButChecksDoNot() async throws {
        let m = model(.reply(envelope(selection([ids[0]]))))
        m.setPantryText("rice", "100")
        await run(m)
        m.setChecked("test-check", true)
        guard case .review = m.aiPhase else { return XCTFail("checklist edits are unrelated") }
        m.setPantryText("rice", "")
        XCTAssertEqual(m.aiPhase, .failed(staleMessage))
        await run(m)
        m.setPantryText("rice", "1.5")
        XCTAssertEqual(m.aiPhase, .failed(staleMessage))
        XCTAssertNil(m.applyAIDraft())
        XCTAssertTrue(m.planNeedsPantryFix)
    }

    func testInvalidPantryPreventsAnAIRequestAndEncoderRejectsBadPantry() async throws {
        let capture = BodyCapture()
        let m = AppModel(url: nil, aiProvider: CapturingDraftProvider(capture: capture, reply: envelope(selection([ids[0]]))))
        m.aiRequestText = "Use my pantry"
        m.setPantryText("rice", "1.5")
        m.requestAIDraft()
        XCTAssertNil(m.aiTask)
        let captured = await capture.body
        XCTAssertTrue(captured.isEmpty)
        for pantry in [["rice": -1], ["rice": Limits.maxQty + 1], ["unknown-food": 1]] {
            XCTAssertThrowsError(try encodeDraftRequest(text: "x", people: 2, dinners: 1, recipes: SampleData.catalog.recipes,
                                                       ingredients: SampleData.catalog.ingredients, excludedIngredientIds: [], pantry: pantry))
        }
        let c = SampleData.catalog
        let soup = try XCTUnwrap(c.recipes.first { $0.id == "lentil-soup" })
        let bytes = try encodeDraftRequest(text: "x", people: 2, dinners: 1, recipes: [soup], ingredients: c.ingredients,
                                          excludedIngredientIds: [], pantry: ["eggs": 6])
        let sent = try XCTUnwrap(JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        XCTAssertTrue((sent["ingredients"] as? [[String: Any]])?.contains { $0["id"] as? String == "eggs" } == true,
                      "known pantry items remain available for adaptations even outside a base recipe")
    }

    func testRestoreOrEraseClearsAnOpenReview() async throws {
        let m = model(.reply(envelope(selection([ids[0]]))))
        m.setPeople(4) // defaults differ from this draft's context after the erase
        await run(m)
        m.eraseAll()
        XCTAssertEqual(m.aiPhase, .failed(staleMessage))
        XCTAssertNil(m.applyAIDraft())
        XCTAssertNil(m.data.plan)
    }

    func testGatewayChangeOrDisconnectStopsOldResponses() async throws {
        let late = envelope(selection([ids[0]]))
        for next in ["http://127.0.0.1:8787", ""] {
            let m = AppModel(url: nil, aiProvider: LateDraftProvider(reply: late))
            m.aiRequestText = "quick"
            m.requestAIDraft()
            let task = m.aiTask
            try m.setGatewayURL(next)
            await task?.value
            XCTAssertEqual(m.aiPhase, .idle, next)
            XCTAssertEqual(m.aiConnected, !next.isEmpty)
        }
        // An open review from the old gateway is cleared too; an invalid address changes nothing.
        let m = model(.reply(late))
        await run(m)
        XCTAssertThrowsError(try m.setGatewayURL("https://example.test"))
        guard case .review = m.aiPhase else { return XCTFail("invalid input keeps the review") }
        try m.setGatewayURL("http://127.0.0.1:8787")
        XCTAssertEqual(m.aiPhase, .idle)
        XCTAssertNil(m.applyAIDraft())
    }

    func testOlderResponseCannotReplaceNewerReview() async throws {
        let m = AppModel(url: nil, aiProvider: OlderNewerDraftProvider(older: envelope(selection([ids[0]])), newer: envelope(selection([ids[1]]))))
        m.aiRequestText = "older request"
        m.requestAIDraft()
        let older = m.aiTask
        m.aiRequestText = "newer request"
        m.requestAIDraft()
        let newer = m.aiTask
        await newer?.value
        await older?.value
        guard case .review(let draft) = m.aiPhase else { return XCTFail("\(m.aiPhase)") }
        XCTAssertEqual(draft.candidates.map(\.recipeId), [ids[1]])
    }

    // MARK: QA-003: adaptation details

    func testAdaptationRowsCompareOriginalAndAdapted() {
        let catalog = SampleData.catalog
        let original = Recipe(id: "r", name: "R", servings: 4, ingredients: [RecipeItem(ingredientId: "rice", qty: 300), RecipeItem(ingredientId: "eggs", qty: 4)])
        let rows = adaptationRows(original: original, adapted: [RecipeItem(ingredientId: "rice", qty: 150), RecipeItem(ingredientId: "soy-sauce", qty: 20)], ingredients: catalog.ingredients)
        XCTAssertEqual(rows.map(\.ingredientId), ["rice", "eggs", "soy-sauce"])
        XCTAssertEqual(rows[0].unit, .g)
        XCTAssertEqual(rows[0].originalQty, 300); XCTAssertEqual(rows[0].adaptedQty, 150)
        XCTAssertEqual(rows[1].originalQty, 4); XCTAssertNil(rows[1].adaptedQty, "removed")
        XCTAssertNil(rows[2].originalQty, "added"); XCTAssertEqual(rows[2].adaptedQty, 20)
        XCTAssertEqual(rows[2].unit, .ml)
    }

    // MARK: QA-003: duplicate ids

    func testDuplicateContextsAreRefused() throws {
        let c = SampleData.catalog
        let r = c.recipes[0]
        let draft = selection([r.id])
        XCTAssertThrowsError(try validateMealDraft(draft, context: DraftContext(ingredients: c.ingredients, recipes: [r, r]))) {
            XCTAssertEqual(($0 as? DraftError)?.code, "invalid_context")
        }
        XCTAssertThrowsError(try validateMealDraft(draft, context: DraftContext(ingredients: c.ingredients + [c.ingredients[0]], recipes: [r]))) {
            XCTAssertEqual(($0 as? DraftError)?.code, "invalid_context")
        }
        func encode(_ recipes: [Recipe], _ ingredients: [Ingredient]) throws {
            _ = try encodeDraftRequest(text: "x", people: 2, dinners: 1, recipes: recipes, ingredients: ingredients, excludedIngredientIds: [])
        }
        XCTAssertNoThrow(try encode([r], c.ingredients))
        XCTAssertThrowsError(try encode([r, r], c.ingredients))
        XCTAssertThrowsError(try encode([r], c.ingredients + [c.ingredients[0]]))
        var repeated = r
        repeated.ingredients.append(r.ingredients[0])
        XCTAssertThrowsError(try encode([repeated], c.ingredients))
    }

    // MARK: QA-003: client byte limit

    private func stubClient(body: Data, headers: [String: String] = [:], cap: Int) throws -> GatewayMealDraftClient {
        StubResponseProtocol.body = body
        StubResponseProtocol.headers = headers
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [StubResponseProtocol.self]
        return GatewayMealDraftClient(baseURL: try validateGatewayURL("http://127.0.0.1:8787"), session: URLSession(configuration: config), timeout: 5, maxResponseBytes: cap)
    }

    func testClientEnforcesItsOwnResponseLimit() async throws {
        let body = Data(repeating: 0x20, count: 2000)
        let ok = try stubClient(body: body, cap: 2000)
        let fits = try await ok.requestDraft(Data())
        XCTAssertEqual(fits.count, 2000, "exactly at the limit is fine")
        for headers in [[:], ["Content-Length": "2000"]] {
            let client = try stubClient(body: body, headers: headers, cap: 1999)
            do {
                _ = try await client.requestDraft(Data())
                XCTFail("oversized response accepted, headers \(headers)")
            } catch {
                XCTAssertEqual(error as? AIError, .failed("response_too_large"), "headers \(headers)")
            }
        }
    }
}
