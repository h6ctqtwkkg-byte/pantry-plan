// Store quote contract v1 (same states as src/storeQuote.js; both run contracts/vectors/store-quote.v1.json).
// One quote for one ingredient at one exact store. Whether a quote is live is decided by QuoteTrust,
// never by what the quote says about itself. This build has no authorized provider and no retailer cart.
import Foundation

enum QuoteState: String, Equatable, CaseIterable, Sendable {
    case confirmed, missing, invalid, untrusted
    case wrongStore = "wrong_store"
    case mismatch
    case unsupportedPackage = "unsupported_package"
    case expired, unavailable
    case unknownAvailability = "unknown_availability"
    case unknownPrice = "unknown_price"
    case exceedsMax = "exceeds_max"

    var explanation: String {
        switch self {
        case .confirmed: return "Price and package confirmed"
        case .missing: return "No store price"
        case .invalid: return "Store data couldn't be read"
        case .untrusted: return "Not from an approved store source"
        case .wrongStore: return "Price is for a different store"
        case .mismatch: return "Product doesn't match this ingredient"
        case .unsupportedPackage: return "Sold by weight, so the package price isn't known"
        case .expired: return "Price is out of date"
        case .unavailable: return "Not available at this store"
        case .unknownAvailability: return "Availability unknown"
        case .unknownPrice: return "Price unknown"
        case .exceedsMax: return "More than this store allows per order"
        }
    }
}

struct StoreContext: Equatable, Sendable {
    let retailer: String
    let storeId: String
    let zip: String
}

/// Which sources may count. Empty in the shipping app, so nothing can claim to be live.
struct QuoteTrust: Equatable, Sendable {
    var allowFixtures = false
    var authorizedProviders: Set<String> = []
    var maxAgeSeconds = 3600
    static let clockSkewSeconds = 60
}

struct StoreQuote: Equatable, Sendable {
    let source: String
    let providerId: String
    let productId: String
    let offerId: String
    let productName: String
    let packageQty: Int
    let packageLabel: String
    let priceCents: Int
    let observedAt: String?
    let fetchedAt: String
    let maxQty: Int?
}

/// Strict UTC timestamp (YYYY-MM-DDTHH:MM:SSZ) to epoch seconds, or nil.
func parseQuoteTime(_ value: Any?) -> Int? {
    guard let s = value as? String, s.utf8.count == 20,
          s.range(of: #"^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}Z$"#, options: .regularExpression) != nil else { return nil }
    let f = ISO8601DateFormatter()
    f.formatOptions = [.withInternetDateTime]
    guard let d = f.date(from: s), f.string(from: d) == s else { return nil }
    return Int(d.timeIntervalSince1970)
}

/// A JSON number whose value is exactly a whole number. Booleans and fractions are not.
func jsonInt(_ value: Any?) -> Int? {
    guard let n = value as? NSNumber, CFGetTypeID(n) != CFBooleanGetTypeID() else { return nil }
    let d = n.doubleValue
    guard d == d.rounded(), abs(d) <= 9_007_199_254_740_991 else { return nil }
    return n.intValue
}

private func isText(_ v: Any?, _ max: Int = 120) -> Bool {
    guard let s = v as? String else { return false }
    return !s.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && s.utf16.count <= max
}

private func exactKeys(_ v: Any?, _ keys: [String]) -> [String: Any]? {
    guard let o = v as? [String: Any], o.count == keys.count, keys.allSatisfy({ o[$0] != nil }) else { return nil }
    return o
}

private func structurallyValid(_ raw: Any) -> [String: Any]? {
    guard let q = exactKeys(raw, ["schemaVersion", "source", "providerId", "store", "ingredientId", "mappingReviewed", "product", "package", "priceCents", "observedAt", "fetchedAt", "expiresAt", "availability", "maxQty"]),
          jsonInt(q["schemaVersion"]) == 1,
          let source = q["source"] as? String, source == "fixture" || source == "authorized_api",
          isText(q["providerId"], 64), isText(q["ingredientId"], 64),
          let reviewed = q["mappingReviewed"] as? NSNumber, CFGetTypeID(reviewed) == CFBooleanGetTypeID(),
          let store = exactKeys(q["store"], ["retailer", "storeId", "zip"]),
          isText(store["retailer"], 80), isText(store["storeId"], 40), isText(store["zip"], 10),
          let product = exactKeys(q["product"], ["productId", "offerId", "name"]),
          isText(product["productId"]), isText(product["offerId"]), isText(product["name"]),
          let package = exactKeys(q["package"], ["kind", "baseUnit", "qty", "label"]),
          let unit = package["baseUnit"] as? String, IngredientUnit(rawValue: unit) != nil,
          isText(package["label"], 80),
          let kind = package["kind"] as? String else { return nil }
    if kind == "fixed" {
        guard let qty = jsonInt(package["qty"]), qty >= 1, qty <= Limits.maxQty else { return nil }
    } else if kind != "variable_weight" || !(package["qty"] is NSNull) {
        return nil
    }
    if !(q["priceCents"] is NSNull) {
        guard let p = jsonInt(q["priceCents"]), p >= 0, p <= Limits.maxCents else { return nil }
    }
    guard parseQuoteTime(q["fetchedAt"]) != nil,
          q["observedAt"] is NSNull || parseQuoteTime(q["observedAt"]) != nil,
          q["expiresAt"] is NSNull || parseQuoteTime(q["expiresAt"]) != nil,
          let availability = q["availability"] as? String, ["available", "unavailable", "unknown"].contains(availability) else { return nil }
    if !(q["maxQty"] is NSNull) {
        guard let m = jsonInt(q["maxQty"]), m >= 1 else { return nil }
    }
    return q
}

/// `raw` is parsed JSON; nil or NSNull means no quote. Only `.confirmed` returns a quote.
func assessStoreQuote(_ raw: Any?, ingredientId: String, unit: IngredientUnit, context: StoreContext, trust: QuoteTrust,
                      nowSeconds: Int, packages: Int? = nil) -> (state: QuoteState, quote: StoreQuote?) {
    guard let raw, !(raw is NSNull) else { return (.missing, nil) }
    guard let q = structurallyValid(raw) else { return (.invalid, nil) }
    let source = q["source"] as! String
    let providerId = q["providerId"] as! String
    let trusted = source == "fixture" ? trust.allowFixtures : trust.authorizedProviders.contains(providerId)
    if !trusted { return (.untrusted, nil) }

    let store = q["store"] as! [String: Any]
    if store["retailer"] as? String != context.retailer || store["storeId"] as? String != context.storeId || store["zip"] as? String != context.zip {
        return (.wrongStore, nil)
    }
    let package = q["package"] as! [String: Any]
    if q["ingredientId"] as? String != ingredientId || (q["mappingReviewed"] as? Bool) != true || package["baseUnit"] as? String != unit.rawValue {
        return (.mismatch, nil)
    }
    if package["kind"] as? String != "fixed" { return (.unsupportedPackage, nil) }

    let fetched = parseQuoteTime(q["fetchedAt"])!
    let observed = parseQuoteTime(q["observedAt"]) ?? fetched
    if fetched > nowSeconds + QuoteTrust.clockSkewSeconds || observed > fetched { return (.invalid, nil) }
    if nowSeconds - observed > trust.maxAgeSeconds { return (.expired, nil) }
    if let exp = parseQuoteTime(q["expiresAt"]), exp <= nowSeconds { return (.expired, nil) }

    switch q["availability"] as! String {
    case "unavailable": return (.unavailable, nil)
    case "unknown": return (.unknownAvailability, nil)
    default: break
    }
    guard let price = jsonInt(q["priceCents"]) else { return (.unknownPrice, nil) }
    let maxQty = jsonInt(q["maxQty"])
    if let packages, let maxQty, packages > maxQty { return (.exceedsMax, nil) }

    let product = q["product"] as! [String: Any]
    return (.confirmed, StoreQuote(
        source: source, providerId: providerId, productId: product["productId"] as! String, offerId: product["offerId"] as! String,
        productName: product["name"] as! String, packageQty: jsonInt(package["qty"])!, packageLabel: package["label"] as! String,
        priceCents: price, observedAt: q["observedAt"] as? String, fetchedAt: q["fetchedAt"] as! String, maxQty: maxQty))
}

// MARK: - Basket readiness

/// A store and its quotes. The shipping app never has one: no provider is approved yet.
struct StoreConnection {
    let context: StoreContext
    var trust = QuoteTrust()
    /// Parsed quote JSON by ingredient id.
    var quotes: [String: Any] = [:]
}

struct StoreLineStatus: Equatable, Identifiable {
    var id: String { ingredientId }
    let ingredientId: String
    let name: String
    let state: QuoteState
    let quote: StoreQuote?
}

/// Whether the retailer cart can be used. Unavailable in this build whatever the quotes say.
struct CheckoutStatus: Equatable {
    let available: Bool
    let reason: String
}

struct StoreReadiness: Equatable {
    let connected: Bool
    let sourceLabel: String
    let lines: [StoreLineStatus]
    /// Basket priced from confirmed quotes only; anything else is an unknown price.
    let basket: Basket?
    /// True only when every purchased item has a confirmed quote.
    let budgetConfirmed: Bool
    let checkout: CheckoutStatus

    var blockedLines: [StoreLineStatus] { lines.filter { $0.state != .confirmed } }
}

let notConnectedCheckout = CheckoutStatus(
    available: false,
    reason: "Checkout isn't available. Easy Dinners has no approved store access and can't create a retailer cart.")

/// Prices a plan from store quotes. Sample and recorded values are never used here: a product
/// starts with an unknown price, and only a confirmed quote can give it one.
func assessStoreBasket(sample: Catalog, extraRecipes: [Recipe] = [], slots: [String], people: Int, budgetCents: Int, pantry: [String: Int],
                       connection: StoreConnection?, nowSeconds: Int) throws -> StoreReadiness {
    func build(_ quotes: [String: StoreQuote]) throws -> Basket {
        let ingredients = sample.ingredients.map { ing -> Ingredient in
            var out = ing
            if let q = quotes[ing.id] {
                out.product = Product(name: q.productName, label: q.packageLabel, packageQty: q.packageQty, priceCents: q.priceCents,
                                      packageKnown: true, source: .recorded, observedOn: nil, store: connection?.context.retailer ?? "")
            } else {
                out.product = Product(name: ing.name, label: "no store quote", packageQty: 1, priceCents: nil,
                                      packageKnown: false, source: .recorded, observedOn: nil, store: "")
            }
            return out
        }
        return try basketForSlots(Catalog(ingredients: ingredients, recipes: sample.recipes + extraRecipes), slots: slots, people: people,
                                  budgetCents: budgetCents, pantry: pantry)
    }

    guard let connection else {
        let basket = try build([:])
        let lines = basket.purchaseLines.map { StoreLineStatus(ingredientId: $0.ingredientId, name: $0.name, state: .missing, quote: nil) }
        return StoreReadiness(connected: false, sourceLabel: "Not connected", lines: lines, basket: basket, budgetConfirmed: false, checkout: notConnectedCheckout)
    }

    func assess(_ ing: Ingredient, packages: Int? = nil) -> (state: QuoteState, quote: StoreQuote?) {
        assessStoreQuote(connection.quotes[ing.id], ingredientId: ing.id, unit: ing.unit, context: connection.context,
                         trust: connection.trust, nowSeconds: nowSeconds, packages: packages)
    }
    var confirmed: [String: StoreQuote] = [:]
    for ing in sample.ingredients { if let q = assess(ing).quote { confirmed[ing.id] = q } }
    var basket = try build(confirmed)

    // The order limit depends on the package count, known only once the basket is computed.
    let byId = Dictionary(uniqueKeysWithValues: sample.ingredients.map { ($0.id, $0) })
    var overLimit: Set<String> = []
    for line in basket.purchaseLines where confirmed[line.ingredientId] != nil {
        if assess(byId[line.ingredientId]!, packages: line.packages).state == .exceedsMax { overLimit.insert(line.ingredientId) }
    }
    if !overLimit.isEmpty {
        for id in overLimit { confirmed[id] = nil }
        basket = try build(confirmed)
    }

    let lines = basket.purchaseLines.map { line -> StoreLineStatus in
        if overLimit.contains(line.ingredientId) {
            return StoreLineStatus(ingredientId: line.ingredientId, name: line.name, state: .exceedsMax, quote: nil)
        }
        let r = assess(byId[line.ingredientId]!, packages: line.packages)
        return StoreLineStatus(ingredientId: line.ingredientId, name: line.name, state: r.state, quote: r.quote)
    }
    let allConfirmed = lines.allSatisfy { $0.state == .confirmed }
    let sources = Set(lines.compactMap { $0.quote?.source })
    let label: String
    if sources == ["authorized_api"] && allConfirmed { label = "Approved store data" }
    else if sources.contains("fixture") { label = "Test fixture (fictional)" }
    else { label = "Store data incomplete" }
    return StoreReadiness(connected: true, sourceLabel: label, lines: lines, basket: basket,
                          budgetConfirmed: allConfirmed, checkout: notConnectedCheckout)
}
