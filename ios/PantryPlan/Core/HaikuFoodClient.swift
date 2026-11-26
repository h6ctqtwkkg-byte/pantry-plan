import Foundation
#if canImport(Security) && canImport(CryptoKit)
import Security
import CryptoKit
#endif

struct FoodPreferenceMatch: Codable, Equatable, Sendable {
    let preferredRecipeIds: [String]
    let excludedRecipeIds: [String]
    let unmatchedFoods: [String]
}

enum FoodPreferenceConnectionError: Error, Equatable, LocalizedError {
    case pairingRequired
    case certificateMismatch
    case providerKeyRejected, providerModelUnavailable, providerNotConfigured, providerUnreachable

    var errorDescription: String? {
        switch self {
        case .providerKeyRejected: return "Anthropic rejected the key on the Mac. Start a new Haiku session with a valid Anthropic API key."
        case .providerModelUnavailable: return "This Anthropic account could not access the configured Haiku model."
        case .providerNotConfigured: return "Start Haiku for iPhone on your Mac with an Anthropic API key."
        case .providerUnreachable: return "Your Mac could not reach Anthropic. Check its internet connection and try again."
        case .pairingRequired: return "Check the pairing code for the food preference gateway and try again."
        case .certificateMismatch: return "This gateway’s certificate didn’t match the pairing details. Pair with your Mac again."
        }
    }
}

/// A fresh session binds its assurance to one pairing and refuses every redirect.
final class FoodPreferenceRequestDelegate: NSObject, URLSessionTaskDelegate, @unchecked Sendable {
    private let host: String
    private let port: Int
    private let certificateSHA256: String?
    private let lock = NSLock()
    private var rejected = false

    init(baseURL: URL, certificateSHA256: String?) {
        host = baseURL.host?.lowercased().trimmingCharacters(in: CharacterSet(charactersIn: "[]")) ?? ""
        port = baseURL.port ?? 443
        self.certificateSHA256 = certificateSHA256
    }

    var pinWasRejected: Bool { lock.withLock { rejected } }

    #if canImport(Security) && canImport(CryptoKit)
    func acceptsCertificate(_ der: Data, host: String, port: Int) -> Bool {
        guard self.host == host.lowercased().trimmingCharacters(in: CharacterSet(charactersIn: "[]")), self.port == port, let certificateSHA256 else { return false }
        let fingerprint = SHA256.hash(data: der).map { String(format: "%02x", $0) }.joined()
        return fingerprint == certificateSHA256
    }

    func urlSession(_ session: URLSession, didReceive challenge: URLAuthenticationChallenge,
                    completionHandler: @escaping @Sendable (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) {
        let space = challenge.protectionSpace
        guard certificateSHA256 != nil, space.authenticationMethod == NSURLAuthenticationMethodServerTrust else {
            completionHandler(.performDefaultHandling, nil)
            return
        }
        guard let trust = space.serverTrust,
              let chain = SecTrustCopyCertificateChain(trust) as? [SecCertificate],
              let leaf = chain.first,
              acceptsCertificate(SecCertificateCopyData(leaf) as Data, host: space.host, port: space.port) else {
            lock.withLock { rejected = true }
            completionHandler(.cancelAuthenticationChallenge, nil)
            return
        }
        completionHandler(.useCredential, URLCredential(trust: trust))
    }
    func urlSession(_ session: URLSession, task: URLSessionTask, didReceive challenge: URLAuthenticationChallenge,
                    completionHandler: @escaping @Sendable (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) {
        urlSession(session, didReceive: challenge, completionHandler: completionHandler)
    }
    #endif

    func urlSession(_ session: URLSession, task: URLSessionTask,
                    willPerformHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest,
                    completionHandler: @escaping @Sendable (URLRequest?) -> Void) {
        completionHandler(nil)
    }
}

struct HaikuFoodClient: Sendable {
    static let maxTextLength = 500

    let baseURL: URL
    var pairingToken: String? = nil
    var certificateSHA256: String? = nil
    var configuration: URLSessionConfiguration = .ephemeral
    var timeout: TimeInterval = 30

    static func normalizedText(_ text: String) throws -> String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw ValidationError("Type the foods you want to match.", field: "foods")
        }
        guard trimmed.unicodeScalars.count <= maxTextLength else {
            throw ValidationError("Keep your food note to 500 characters or fewer.", field: "foods")
        }
        return trimmed
    }

    /// Only an explicit caller action should send a note. Household details and grocery data stay local.
    func match(text: String) async throws -> FoodPreferenceMatch {
        let note = try Self.normalizedText(text)
        let body = try JSONSerialization.data(withJSONObject: ["schemaVersion": 1, "text": note])
        let (response, data) = try await post(body)
        if response.statusCode == 401 { throw FoodPreferenceConnectionError.pairingRequired }
        guard response.statusCode == 200 else {
            let payload = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
            let code = (payload?["error"] as? [String: Any])?["code"] as? String
            switch code {
            case "provider_auth_failed": throw FoodPreferenceConnectionError.providerKeyRejected
            case "provider_model_unavailable": throw FoodPreferenceConnectionError.providerModelUnavailable
            case "ai_not_configured": throw FoodPreferenceConnectionError.providerNotConfigured
            case "provider_unreachable": throw FoodPreferenceConnectionError.providerUnreachable
            default: throw gatewayError(status: response.statusCode, body: data)
            }
        }
        return try Self.parseMatch(data, text: note)
    }

    /// Asks Haiku for up to three dinners made only from the pilot groceries. Only an explicit tap sends
    /// the words; the answer is checked here again and shown for review before anything is saved.
    func dinnerIdeas(text: String) async throws -> DinnerIdeas {
        let note = try Self.normalizedText(text)
        let body = try JSONSerialization.data(withJSONObject: ["schemaVersion": 1, "text": note])
        let (response, data) = try await post(body, path: "v1/dinner-ideas")
        if response.statusCode == 401 { throw FoodPreferenceConnectionError.pairingRequired }
        guard response.statusCode == 200 else {
            let payload = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
            let code = (payload?["error"] as? [String: Any])?["code"] as? String
            switch code {
            case "provider_auth_failed": throw FoodPreferenceConnectionError.providerKeyRejected
            case "provider_model_unavailable": throw FoodPreferenceConnectionError.providerModelUnavailable
            case "ai_not_configured": throw FoodPreferenceConnectionError.providerNotConfigured
            case "provider_unreachable": throw FoodPreferenceConnectionError.providerUnreachable
            default: throw gatewayError(status: response.statusCode, body: data)
            }
        }
        return try DinnerIdeas.parse(data, text: note)
    }

    /// Checks the authenticated route. A check contains no food note and cannot trigger inference.
    func checkPairing() async throws {
        guard pairingToken != nil, certificateSHA256 != nil else { throw FoodPreferenceConnectionError.pairingRequired }
        let body = try JSONSerialization.data(withJSONObject: ["schemaVersion": 1, "checkConnection": true] as [String: Any])
        let (response, data) = try await post(body)
        let result = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        if response.statusCode == 200, result?["connected"] as? Bool == true { return }
        // Companions started before this check was added reject the body after verifying pairing.
        if response.statusCode == 400, (result?["error"] as? [String: Any])?["code"] as? String == "invalid_request" { return }
        if response.statusCode == 401 { throw FoodPreferenceConnectionError.pairingRequired }
        throw gatewayError(status: response.statusCode, body: data)
    }

    private func post(_ body: Data, path: String = "v1/food-preferences") async throws -> (HTTPURLResponse, Data) {
        if let pin = certificateSHA256 {
            #if canImport(Security) && canImport(CryptoKit)
            let hex = CharacterSet(charactersIn: "0123456789abcdef")
            guard baseURL.scheme == "https", pin.utf8.count == 64,
                  pin.unicodeScalars.allSatisfy(hex.contains) else { throw FoodPreferenceConnectionError.certificateMismatch }
            #else
            throw FoodPreferenceConnectionError.certificateMismatch
            #endif
        }
        if pairingToken != nil, baseURL.scheme != "https" {
            throw FoodPreferenceConnectionError.pairingRequired
        }
        var request = URLRequest(url: baseURL.appendingPathComponent(path),
                                 cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: timeout)
        request.httpMethod = "POST"
        request.httpShouldHandleCookies = false
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if let token = pairingToken {
            guard !token.isEmpty, token.utf8.allSatisfy({ (33...126).contains($0) }) else {
                throw FoodPreferenceConnectionError.pairingRequired
            }
            request.setValue("Bearer " + token, forHTTPHeaderField: "Authorization")
        }
        request.httpBody = body
        let delegate = FoodPreferenceRequestDelegate(baseURL: baseURL, certificateSHA256: certificateSHA256)
        let session = URLSession(configuration: configuration, delegate: delegate, delegateQueue: nil)
        defer { session.invalidateAndCancel() }
        let response: HTTPURLResponse
        let data: Data
        do {
            (response, data) = try await sendBoundedGatewayRequest(request, session: session, maxResponseBytes: 32 * 1024, delegate: delegate)
        } catch {
            if delegate.pinWasRejected { throw FoodPreferenceConnectionError.certificateMismatch }
            throw error
        }
        return (response, data)
    }

    static func parseMatch(_ bytes: Data, text: String) throws -> FoodPreferenceMatch {
        let invalid = AIError.rejectedDraft("invalid_food_preferences")
        let keys: Set<String> = ["schemaVersion", "preferredRecipeIds", "excludedRecipeIds", "unmatchedFoods"]
        guard let response = try? JSONSerialization.jsonObject(with: bytes) as? [String: Any],
              Set(response.keys) == keys, jsonInt(response["schemaVersion"]) == 1,
              let preferred = response["preferredRecipeIds"] as? [String],
              let excluded = response["excludedRecipeIds"] as? [String],
              let unmatched = response["unmatchedFoods"] as? [String] else { throw invalid }

        let known = Set(SundayPilot.catalog.recipes.map(\.id))
        let ids = preferred + excluded
        guard ids.count <= known.count, hasUniqueIds(ids), known.isSuperset(of: ids), unmatched.count <= 24 else {
            throw invalid
        }
        let foldedText = text.lowercased()
        var phrases = Set<String>()
        for phrase in unmatched {
            let folded = phrase.lowercased()
            guard !phrase.isEmpty, phrase == phrase.trimmingCharacters(in: .whitespacesAndNewlines),
                  phrase.unicodeScalars.count <= 100, foldedText.contains(folded),
                  phrases.insert(folded).inserted else { throw invalid }
        }
        return FoodPreferenceMatch(preferredRecipeIds: preferred, excludedRecipeIds: excluded, unmatchedFoods: unmatched)
    }
}


/// Up to three AI-suggested dinners, each checked as a household dinner before it can be shown.
struct DinnerIdeas: Equatable {
    let dinners: [HouseholdDinner]
    let unmatchedFoods: [String]

    static func parse(_ bytes: Data, text: String, catalog: Catalog = SundayPilot.sampleCatalog) throws -> DinnerIdeas {
        let invalid = AIError.rejectedDraft("invalid_dinner_ideas")
        guard let response = try? JSONSerialization.jsonObject(with: bytes) as? [String: Any],
              Set(response.keys) == ["schemaVersion", "dinners", "unmatchedFoods"],
              jsonInt(response["schemaVersion"]) == 1,
              let dinners = response["dinners"] as? [[String: Any]], dinners.count <= 3,
              let unmatched = response["unmatchedFoods"] as? [String], unmatched.count <= 24 else { throw invalid }
        let folded = text.lowercased()
        var seenPhrases = Set<String>()
        guard unmatched.allSatisfy({
            !$0.isEmpty && $0 == $0.trimmingCharacters(in: .whitespacesAndNewlines) && $0.unicodeScalars.count <= 100
                && folded.contains($0.lowercased()) && seenPhrases.insert($0.lowercased()).inserted
        }) else { throw invalid }
        let parsed = try dinners.map { raw -> HouseholdDinner in
            guard Set(raw.keys) == ["name", "servings", "items", "steps"],
                  let name = raw["name"] as? String, let servings = jsonInt(raw["servings"]),
                  let items = raw["items"] as? [[String: Any]], (2...10).contains(items.count),
                  let steps = raw["steps"] as? [String], (1...10).contains(steps.count) else { throw invalid }
            let parts = try items.map { item -> HouseholdDinner.Item in
                guard Set(item.keys) == ["ingredientId", "quarters"], let id = item["ingredientId"] as? String,
                      let quarters = jsonInt(item["quarters"]), quarters > 0 else { throw invalid }
                return .init(ingredientId: id, quarters: quarters)
            }
            guard steps.allSatisfy({ !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) else { throw invalid }
            let dinner = HouseholdDinner(id: HouseholdDinner.newID(), name: name, servings: servings, items: parts, steps: steps,
                                         suggestedByAI: true)
            do { return try dinner.validated(catalog: catalog) } catch { throw invalid }
        }
        return DinnerIdeas(dinners: parsed, unmatchedFoods: unmatched)
    }

    func removingCatalogDuplicates(_ catalog: Catalog) -> DinnerIdeas {
        func nameKey(_ name: String) -> String {
            name.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "en_US"))
                .split { !$0.isLetter && !$0.isNumber }
                .joined(separator: " ")
        }
        func recipeKey(_ recipe: Recipe) -> [String] {
            recipe.ingredients.map { item in
                "\(item.ingredientId):\(item.qty * 840 / recipe.servings)"
            }.sorted()
        }
        var names = Set(catalog.recipes.map { nameKey($0.name) })
        var ingredients = Set(catalog.recipes.map(recipeKey))
        let distinct = dinners.filter { dinner in
            guard let recipe = dinner.recipe(catalog: catalog) else { return false }
            let name = nameKey(dinner.name)
            let key = recipeKey(recipe)
            guard !names.contains(name), !ingredients.contains(key) else { return false }
            names.insert(name)
            ingredients.insert(key)
            return true
        }
        return DinnerIdeas(dinners: distinct, unmatchedFoods: unmatchedFoods)
    }

}
