import Foundation

enum LocalRetailer: String, CaseIterable, Identifiable {
    case kroger = "Kroger", walmart = "Walmart", samsClub = "Sam’s Club", harps = "Harps"
    var id: Self { self }

    var storefront: URL {
        switch self {
        case .kroger: return URL(string: "https://www.kroger.com/stores/search")!
        case .walmart: return URL(string: "https://www.walmart.com/store/finder")!
        case .samsClub: return URL(string: "https://www.samsclub.com/club-finder")!
        case .harps: return URL(string: "https://shop.harpsfood.com/store/harps-food-store/storefront")!
        }
    }
}

struct KrogerLocation: Decodable, Equatable, Identifiable {
    let id: String
    let name: String
    let address: String
}

struct KrogerProduct: Decodable, Equatable, Identifiable {
    var id: String { upc }
    let upc: String
    let name: String
    let size: String
    let priceCents: Int
    let variableWeight: Bool

    private static let sizePattern = #/^([0-9]+(?:\.[0-9]+)?)\s*(ct|count|each|pk|pack|oz|lb|g|ml|fl oz)$/#

    /// Supports single fixed-size packages. Ambiguous multipacks and variable weights stay unmatched.
    func match(for line: BasketLine) -> KrogerMatch? {
        let label = size.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        guard !variableWeight, (1...Limits.maxCents).contains(priceCents), line.toBuy > 0,
              let parsed = label.wholeMatch(of: Self.sizePattern) else { return nil }
        let amount = String(parsed.1)
        let unit = String(parsed.2)
        let packageQty: Int?
        switch (line.unit, unit) {
        case (.g, "g"), (.g, "oz"), (.g, "lb"):
            packageQty = PackageWeightUnit(rawValue: unit).flatMap { try? $0.packageQuantity(amount) }
        case (.ml, "ml"), (.count, "ct"), (.count, "count"), (.count, "each"), (.count, "pk"), (.count, "pack"):
            packageQty = Int(amount)
        case (.ml, "fl oz"):
            packageQty = Double(amount).flatMap { ounces in
                let ml = (ounces * 29.5735295625).rounded()
                return (1...Double(Limits.maxQty)).contains(ml) ? Int(ml) : nil
            }
        case (.count, "oz") where ["black-beans", "kidney-beans", "diced-tomatoes", "chili-seasoning"].contains(line.ingredientId):
            packageQty = 1 // Shopper confirms the single can or packet when selecting this result.
        default:
            packageQty = nil
        }
        guard let packageQty, (1...Limits.maxQty).contains(packageQty) else { return nil }
        let packs = (line.toBuy + packageQty - 1) / packageQty
        guard packs <= 99 else { return nil }
        return KrogerMatch(product: self, packs: packs, packageQty: packageQty, checkedAt: Date())
    }
}

struct KrogerMatch: Equatable {
    let product: KrogerProduct
    let packs: Int
    let packageQty: Int
    let checkedAt: Date
    var totalCents: Int { packs * product.priceCents }
}

/// The pilot suggests only the known starter ingredients. Product names are a screen for
/// plausible matches, and the shopper still reviews the actual product and package.
struct KrogerSuggestionRule {
    let query: String
    let requiredWords: String
    let excludedWords: String

    static let byIngredient: [String: KrogerSuggestionRule] = [
        "chicken-breast": .init(query: "boneless skinless chicken breast", requiredWords: "boneless skinless chicken breast",
                               excludedWords: "breaded cooked grilled fried smoked rotisserie seasoned marinated strips stuffed deli"),
        "ground-turkey": .init(query: "ground turkey", requiredWords: "ground turkey",
                               excludedWords: "cooked seasoned sausage patties burger burgers"),
        "eggs": .init(query: "large eggs", requiredWords: "large eggs",
                      excludedWords: "extra liquid boiled cooked pickled powdered substitute chocolate candy duck"),
        "rice": .init(query: "long grain white rice", requiredWords: "white rice",
                      excludedWords: "instant ready cooked microwave seasoned blend minute frozen vinegar flour cereal cakes crackers pudding noodles"),
        "pasta": .init(query: "penne pasta", requiredWords: "penne",
                       excludedWords: "cooked sauce frozen ready fresh meal salad"),
        "tortillas": .init(query: "flour tortillas", requiredWords: "flour tortillas",
                           excludedWords: "corn chips shells almond coconut"),
        "black-beans": .init(query: "canned black beans", requiredWords: "black beans can",
                             excludedWords: "dry dried soup refried seasoned sauce"),
        "kidney-beans": .init(query: "canned kidney beans", requiredWords: "kidney beans can",
                              excludedWords: "dry dried soup seasoned sauce"),
        "lentils": .init(query: "dry brown lentils", requiredWords: "brown lentils",
                         excludedWords: "cooked canned can ready soup pouch seasoned frozen steamed red green"),
        "diced-tomatoes": .init(query: "canned diced tomatoes", requiredWords: "diced tomatoes can",
                                excludedWords: "salsa sauce chilies chiles seasoned garlic basil"),
        "marinara": .init(query: "marinara sauce", requiredWords: "marinara sauce",
                         excludedWords: "dinner meal mix pizza frozen"),
        "salsa": .init(query: "medium salsa", requiredWords: "medium salsa",
                      excludedWords: "verde seasoning mix chips dip"),
        "cheese": .init(query: "shredded cheddar cheese", requiredWords: "shredded cheddar cheese",
                       excludedWords: "blend vegan alternative parmesan imitation"),
        "onion": .init(query: "yellow onion", requiredWords: "yellow onion",
                      excludedWords: "powder minced diced dried frozen pickled"),
        "carrots": .init(query: "fresh carrots", requiredWords: "carrots",
                        excludedWords: "frozen canned can cooked juice shredded glaze dried"),
        "frozen-veg": .init(query: "frozen mixed vegetables", requiredWords: "frozen mixed vegetables",
                            excludedWords: "sauce seasoned soup meal stirfry"),
        "soy-sauce": .init(query: "soy sauce", requiredWords: "soy sauce",
                          excludedWords: "substitute marinade teriyaki glaze"),
        "chili-seasoning": .init(query: "chili seasoning packet", requiredWords: "chili seasoning packet",
                                excludedWords: "taco soup kit"),
    ]

    func bestMatch(for line: BasketLine, products: [KrogerProduct], excluding usedUPCs: Set<String>) -> KrogerMatch? {
        let required = Set(requiredWords.split(separator: " ").map(String.init))
        let excluded = Set(excludedWords.split(separator: " ").map(String.init))
        return products.compactMap { product -> KrogerMatch? in
            guard !usedUPCs.contains(product.upc) else { return nil }
            let words = Set(product.name.lowercased().split(whereSeparator: { !$0.isLetter && !$0.isNumber }).map { word in
                switch word {
                case "breasts": return "breast"
                case "onions": return "onion"
                case "canned": return "can"
                default: return String(word)
                }
            })
            guard required.isSubset(of: words), excluded.isDisjoint(with: words) else { return nil }
            if line.unit == .count,
               ["1 pk", "1 pack"].contains(product.size.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)) {
                return nil // The number of pieces inside a single pack is unknown.
            }
            return product.match(for: line)
        }.min { first, second in
            let firstKey = (first.totalCents, first.packs * first.packageQty, first.product.upc)
            let secondKey = (second.totalCents, second.packs * second.packageQty, second.product.upc)
            return firstKey < secondKey
        }
    }
}

struct KrogerSignIn: Decodable {
    let handle: String
    let authorizeURL: URL

    var validatedURL: URL? {
        guard authorizeURL.scheme == "https", authorizeURL.host == "api.kroger.com",
              authorizeURL.port == nil, authorizeURL.user == nil, authorizeURL.password == nil,
              authorizeURL.path == "/v1/connect/oauth2/authorize" else { return nil }
        return authorizeURL
    }
}

enum KrogerPilotError: LocalizedError {
    case unavailable, signInRequired, signInPending, cartResultUnknown, invalidResponse

    var errorDescription: String? {
        switch self {
        case .unavailable: return "The local Kroger gateway is unavailable. You can still use your checklist and open the store."
        case .signInRequired: return "Start Kroger sign-in again to add these groceries."
        case .signInPending: return "Finish signing in on Kroger’s page, then return here."
        case .cartResultUnknown: return "Easy Dinners couldn’t confirm what was added. Check your Kroger cart before trying again."
        case .invalidResponse: return "Easy Dinners couldn’t read the store response. Try again."
        }
    }
}

struct KrogerPilotClient {
    private struct StoreResponse: Decodable { let stores: [KrogerLocation] }
    private struct ProductResponse: Decodable { let products: [KrogerProduct] }
    private struct CartItem: Encodable { let upc: String; let quantity: Int }
    private struct CartRequest: Encodable { let handle: String; let items: [CartItem] }
    private struct CartResponse: Decodable { let added: Bool }
    private struct Failure: Decodable {
        struct Detail: Decodable { let code: String }
        let error: Detail
    }

    var baseURL = URL(string: "http://localhost:8787")!
    var session: URLSession = .shared

    func stores(zip: String) async throws -> [KrogerLocation] {
        let response: StoreResponse = try await request("stores", ["zip": zip])
        return response.stores
    }

    func products(store: KrogerLocation, term: String) async throws -> [KrogerProduct] {
        let response: ProductResponse = try await request("products", ["storeId": store.id, "term": term])
        return response.products
    }

    func signIn() async throws -> KrogerSignIn {
        try await request("sign-in", [String: String]())
    }

    func addToCart(_ matches: [KrogerMatch], signIn: KrogerSignIn) async throws {
        do {
            let body = CartRequest(handle: signIn.handle, items: matches.map { CartItem(upc: $0.product.upc, quantity: $0.packs) })
            let result: CartResponse = try await request("cart", body)
            guard result.added else { throw KrogerPilotError.cartResultUnknown }
        } catch KrogerPilotError.signInRequired {
            throw KrogerPilotError.signInRequired
        } catch KrogerPilotError.signInPending {
            throw KrogerPilotError.signInPending
        } catch {
            throw KrogerPilotError.cartResultUnknown
        }
    }

    private func request<Body: Encodable, Response: Decodable>(_ path: String, _ body: Body) async throws -> Response {
        var req = URLRequest(url: baseURL.appendingPathComponent("v1/kroger/\(path)"),
                             cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 25)
        req.httpMethod = "POST"
        req.httpBody = try JSONEncoder().encode(body)
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let (bytes, response) = try await session.bytes(for: req)
        var data = Data()
        for try await byte in bytes {
            guard data.count < 128 * 1024 else {
                bytes.task.cancel()
                throw KrogerPilotError.invalidResponse
            }
            data.append(byte)
        }
        guard let http = response as? HTTPURLResponse else { throw KrogerPilotError.invalidResponse }
        if http.statusCode == 200 { return try JSONDecoder().decode(Response.self, from: data) }
        switch (try? JSONDecoder().decode(Failure.self, from: data))?.error.code {
        case "sign_in_required": throw KrogerPilotError.signInRequired
        case "sign_in_pending": throw KrogerPilotError.signInPending
        case "cart_result_unknown": throw KrogerPilotError.cartResultUnknown
        default: throw KrogerPilotError.unavailable
        }
    }
}
