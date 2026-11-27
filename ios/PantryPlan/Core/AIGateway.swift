// The app's only route to a model: an Easy Dinners gateway. Provider keys live on the gateway, never here.
// This build accepts only a loopback gateway. A public one needs per-user sign-in, which doesn't exist yet.
// On iOS 17+, use localhost: App Transport Security blocks plain HTTP to IP addresses by default.
import Foundation

enum AIError: Error, Equatable, LocalizedError {
    case notConnected
    case timedOut
    case limited
    case refused
    case rejectedDraft(String)
    case failed(String)

    var errorDescription: String? {
        switch self {
        case .notConnected: return "AI not connected. The regular planner still works."
        case .timedOut: return "The AI request timed out. The regular planner still works."
        case .limited: return "The AI request limit was reached. Try again later, or use the regular planner."
        case .refused: return "The AI declined this request. Try rewording it, or use the regular planner."
        case .rejectedDraft: return "The AI's draft didn't pass Easy Dinners's checks, so nothing was changed."
        case .failed: return "The AI request failed. The regular planner still works."
        }
    }
}

/// Sends a request body and returns the gateway's response bytes. Tests inject fakes.
protocol MealDraftProvider: Sendable {
    func requestDraft(_ body: Data) async throws -> Data
}

/// Only http://127.0.0.1:PORT or http://localhost:PORT, with nothing else in the URL.
func validateGatewayURL(_ text: String) throws -> URL {
    let refusal = ValidationError("Enter a local gateway such as http://localhost:8787. A public gateway needs per-user sign-in, which isn't available yet.", field: "gateway")
    let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
    guard let c = URLComponents(string: trimmed), c.scheme == "http", let host = c.host,
          host == "127.0.0.1" || host == "localhost", c.port != nil, c.user == nil, c.password == nil,
          c.path.isEmpty, c.query == nil, c.fragment == nil, let url = c.url else { throw refusal }
    return url
}

struct GatewayMealDraftClient: MealDraftProvider {
    let baseURL: URL
    var session: URLSession = .shared
    var timeout: TimeInterval = 60
    /// The gateway limits what it sends, but this client doesn't rely on that.
    var maxResponseBytes = 512 * 1024

    func requestDraft(_ body: Data) async throws -> Data {
        var req = URLRequest(url: baseURL.appendingPathComponent("v1/meal-draft"), timeoutInterval: timeout)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = body
        let (http, bytes) = try await sendBoundedGatewayRequest(req, session: session, maxResponseBytes: maxResponseBytes)
        if http.statusCode == 200 { return bytes }
        throw gatewayError(status: http.statusCode, body: bytes)
    }
}

/// Bounds both declared and streamed response sizes, including gateway error responses.
func sendBoundedGatewayRequest(_ request: URLRequest, session: URLSession, maxResponseBytes: Int,
                               delegate: URLSessionTaskDelegate? = nil) async throws -> (HTTPURLResponse, Data) {
    var bytes = Data()
    do {
        let (stream, received) = try await session.bytes(for: request, delegate: delegate)
        guard let http = received as? HTTPURLResponse else {
            stream.task.cancel()
            throw AIError.failed("bad_response")
        }
        if http.expectedContentLength > Int64(maxResponseBytes) {
            stream.task.cancel()
            throw AIError.failed("response_too_large")
        }
        for try await byte in stream {
            if bytes.count >= maxResponseBytes {
                stream.task.cancel()
                throw AIError.failed("response_too_large")
            }
            bytes.append(byte)
        }
        return (http, bytes)
    } catch let error as URLError {
        switch error.code {
        case .cancelled: throw CancellationError()
        case .timedOut: throw AIError.timedOut
        default: throw AIError.notConnected
        }
    }
}

func gatewayError(status: Int, body: Data) -> AIError {
    let error = (try? JSONSerialization.jsonObject(with: body) as? [String: Any])?["error"] as? [String: Any]
    let code = error?["code"] as? String ?? "http_\(status)"
    switch code {
    case "ai_not_configured", "provider_auth_failed", "provider_unreachable", "provider_model_unavailable": return .notConnected
    case "provider_timeout": return .timedOut
    case "rate_limited", "daily_cap_reached", "too_many_concurrent", "provider_rate_limited": return .limited
    case "model_refused": return .refused
    case "invalid_model_output": return .rejectedDraft(error?["detail"] as? String ?? code)
    default: return .failed(code)
    }
}

/// The bounded, stateless request: only allowed recipes and known ingredients. Never a model name or URL.
func encodeDraftRequest(text: String, people: Int, dinners: Int, recipes: [Recipe], ingredients: [Ingredient], excludedIngredientIds: [String], pantry: [String: Int] = [:]) throws -> Data {
    let repeatsIngredient = recipes.contains { !hasUniqueIds($0.ingredients.map(\.ingredientId)) }
    if !hasUniqueIds(recipes.map(\.id)) || !hasUniqueIds(ingredients.map(\.id)) || !hasUniqueIds(excludedIngredientIds) || repeatsIngredient {
        throw ValidationError("The allowed recipes or ingredients contain duplicate ids.", field: "request")
    }
    let known = Set(ingredients.map(\.id))
    for (id, qty) in pantry {
        guard known.contains(id), qty >= 0, qty <= Limits.maxQty else {
            throw ValidationError("The pantry has an unknown ingredient or invalid amount.", field: "pantry")
        }
    }
    let used = Set(recipes.flatMap { $0.ingredients.map(\.ingredientId) }).union(pantry.filter { $0.value > 0 }.keys)
    let units = Dictionary(uniqueKeysWithValues: ingredients.map { ($0.id, $0.unit.rawValue) })
    let pantryItems: [[String: Any]] = pantry.keys.sorted().compactMap { id in
        guard let qty = pantry[id], qty > 0 else { return nil }
        return ["ingredientId": id, "unit": units[id]!, "qty": qty]
    }
    let body: [String: Any] = [
        "schemaVersion": 1,
        "request": text,
        "people": people,
        "dinners": dinners,
        "excludedIngredientIds": excludedIngredientIds,
        "pantry": pantryItems,
        "ingredients": ingredients.filter { used.contains($0.id) || excludedIngredientIds.contains($0.id) }
            .map { ["id": $0.id, "name": $0.name, "unit": $0.unit.rawValue] },
        "recipes": recipes.map { r in
            ["id": r.id, "name": r.name, "servings": r.servings,
             "ingredients": r.ingredients.map { ["ingredientId": $0.ingredientId, "qty": $0.qty] }] as [String: Any]
        },
    ]
    return try JSONSerialization.data(withJSONObject: body, options: [.sortedKeys])
}

/// Splits the gateway response. The draft is validated again here; the gateway's check isn't trusted alone.
func parseDraftEnvelope(_ bytes: Data) throws -> (draft: Any, providerLabel: String) {
    guard let o = try? JSONSerialization.jsonObject(with: bytes) as? [String: Any], jsonInt(o["schemaVersion"]) == 1,
          let draft = o["draft"], let meta = o["meta"] as? [String: Any],
          let provider = meta["provider"] as? String, !provider.isEmpty,
          let model = meta["model"] as? String, !model.isEmpty else {
        throw AIError.failed("bad_envelope")
    }
    return (draft, "\(provider) · \(model)")
}

/// Runs `op`, cancelling it when `seconds` pass.
func withDeadline(seconds: Double, _ op: @escaping @Sendable () async throws -> Data) async throws -> Data {
    try await withThrowingTaskGroup(of: Data.self) { group in
        group.addTask { try await op() }
        group.addTask {
            try await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
            throw AIError.timedOut
        }
        defer { group.cancelAll() }
        return try await group.next()!
    }
}
