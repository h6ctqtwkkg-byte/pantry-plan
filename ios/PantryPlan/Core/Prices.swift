// Price sources (port of src/prices.js): fictional Demo prices or the user's recorded prices.
// Recorded mode NEVER falls back to demo values: anything not recorded is unknown.
import Foundation

let defaultStoreLabel = "Walmart"

enum PackageWeightUnit: String, CaseIterable {
    case grams = "g", ounces = "oz", pounds = "lb"

    func packageQuantity(_ input: String) throws -> Int {
        let field = "Package size"
        let gramsPerUnit: Decimal
        switch self {
        case .grams:
            return try parseWholeQuantity(input, field: field, min: 1)
        case .ounces:
            gramsPerUnit = Decimal(28_349_523_125) / Decimal(1_000_000_000)
        case .pounds:
            gramsPerUnit = Decimal(45_359_237) / Decimal(100_000)
        }

        let separator = Locale.current.decimalSeparator ?? "."
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: separator, with: ".")
        let parts = text.split(separator: ".", omittingEmptySubsequences: false)
        let valid = switch parts.count {
        case 1: isAllDigits(parts[0])
        case 2: (parts[0].isEmpty || isAllDigits(parts[0])) && isAllDigits(parts[1])
        default: false
        }
        // Keep the input and the factor within Decimal's exact precision.
        guard valid, parts.reduce(0, { $0 + $1.count }) <= 24,
              let amount = Decimal(string: text, locale: Locale(identifier: "en_US_POSIX")),
              amount > 0 else {
            throw ValidationError("Enter a positive package size like 1 or 1.5.", field: field)
        }

        var grams = amount * gramsPerUnit
        guard grams <= Decimal(Limits.maxQty) else {
            throw ValidationError("Package size must be at most \(Limits.maxQty) g.", field: field)
        }
        var rounded = Decimal()
        NSDecimalRound(&rounded, &grams, 0, .plain)
        guard rounded >= 1 else {
            throw ValidationError("Package size is too small to round to 1 g.", field: field)
        }
        return NSDecimalNumber(decimal: rounded).intValue
    }
}

struct PriceEntry: Equatable, Sendable {
    var packageQty: Int?
    var priceCents: Int?
    var observedOn: String?
    var store: String
}

extension PriceEntry: Codable {
    enum CodingKeys: String, CodingKey { case packageQty, priceCents, observedOn, store }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        packageQty = try c.decodeIfPresent(Int.self, forKey: .packageQty)
        priceCents = try c.decodeIfPresent(Int.self, forKey: .priceCents)
        observedOn = try c.decodeIfPresent(String.self, forKey: .observedOn)
        store = try c.decodeIfPresent(String.self, forKey: .store) ?? defaultStoreLabel
    }
    func encode(to encoder: Encoder) throws { // explicit nulls for web-app compatibility
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(packageQty, forKey: .packageQty)
        try c.encode(priceCents, forKey: .priceCents)
        try c.encode(observedOn, forKey: .observedOn)
        try c.encode(store, forKey: .store)
    }
}

func isISODate(_ s: String?) -> Bool {
    guard let s, s.count == 10 else { return false }
    let parts = s.split(separator: "-")
    guard parts.count == 3, parts[0].count == 4, parts[1].count == 2, parts[2].count == 2,
          parts.allSatisfy({ isAllDigits($0) }),
          let y = Int(parts[0]), let m = Int(parts[1]), let d = Int(parts[2]), y >= 2000 else { return false }
    var cal = Calendar(identifier: .gregorian)
    cal.timeZone = TimeZone(identifier: "UTC")!
    guard let date = cal.date(from: DateComponents(year: y, month: m, day: d)) else { return false }
    let back = cal.dateComponents([.year, .month, .day], from: date)
    return back.year == y && back.month == m && back.day == d
}

/// Local calendar date YYYY-MM-DD.
func localTodayISO(_ now: Date = Date(), calendar: Calendar = .current) -> String {
    let c = calendar.dateComponents([.year, .month, .day], from: now)
    return "\(zeroPad(c.year!, 4))-\(zeroPad(c.month!, 2))-\(zeroPad(c.day!, 2))"
}

func cleanLabel(_ s: String, field: String = "Store", max: Int = 40) throws -> String {
    let t = String(s.unicodeScalars.filter { !($0.value < 0x20 || $0.value == 0x7f) })
        .trimmingCharacters(in: .whitespacesAndNewlines)
    if t.count > max { throw ValidationError("\(field) must be \(max) characters or fewer.", field: field) }
    return t
}

/// A known price requires a known package size and an observation date (not in the future).
func validatePriceEntry(_ e: PriceEntry, today: String? = nil) throws -> PriceEntry {
    if let q = e.packageQty, q < 1 || q > Limits.maxQty {
        throw ValidationError("Package size must be a whole number of at least 1.", field: "packageQty")
    }
    if let p = e.priceCents, p < 0 || p > Limits.maxCents {
        throw ValidationError("Price must be a whole number of cents, 0 or more.", field: "priceCents")
    }
    if let d = e.observedOn, !isISODate(d) { throw ValidationError("Date must be a real date (YYYY-MM-DD).", field: "observedOn") }
    if let d = e.observedOn, let today, d > today { throw ValidationError("Observation date cannot be in the future.", field: "observedOn") }
    if e.priceCents != nil && e.packageQty == nil { throw ValidationError("Record the package size with the price.", field: "packageQty") }
    if e.priceCents != nil && e.observedOn == nil { throw ValidationError("A recorded price needs the date you saw it.", field: "observedOn") }
    let store = try cleanLabel(e.store)
    return PriceEntry(packageQty: e.packageQty, priceCents: e.priceCents, observedOn: e.observedOn, store: store.isEmpty ? defaultStoreLabel : store)
}

private func groupedQty(_ n: Int) -> String {
    let f = NumberFormatter()
    f.numberStyle = .decimal
    f.locale = Locale(identifier: "en_US")
    return f.string(from: NSNumber(value: n)) ?? String(n)
}

/// Engine-ready catalog for the chosen price source.
func buildCatalog(_ sample: Catalog, mode: PriceSource, priceBook: [String: PriceEntry] = [:]) -> Catalog {
    let ingredients = sample.ingredients.map { ing -> Ingredient in
        var out = ing
        switch mode {
        case .demo:
            out.product.packageKnown = true
            out.product.source = .demo
            out.product.observedOn = nil
            out.product.store = SampleData.storeName
        case .recorded:
            let e = priceBook[ing.id]
            let packageKnown = (e?.packageQty ?? 0) >= 1
            let priced = packageKnown && e?.priceCents != nil && isISODate(e?.observedOn)
            out.product = Product(
                name: ing.name,
                label: packageKnown ? "\(groupedQty(e!.packageQty!)) \(ing.unit.label) package" : "package size not recorded",
                packageQty: packageKnown ? e!.packageQty! : 1,
                priceCents: priced ? e!.priceCents : nil,
                packageKnown: packageKnown,
                source: .recorded,
                observedOn: priced ? e!.observedOn : nil,
                store: (e?.store.isEmpty == false ? e!.store : defaultStoreLabel))
        }
        return out
    }
    return Catalog(ingredients: ingredients, recipes: sample.recipes)
}
