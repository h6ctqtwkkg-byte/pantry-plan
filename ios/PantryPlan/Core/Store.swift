// Local data model, strict validation, saved weeks and backup import/export.
// Port of src/store.js, including the QA-002 rules. The JSON format matches the web app's
// backup format (schema "pantry-plan", version 1), so backups can move between them.
import Foundation

let dataSchema = "pantry-plan"
let dataVersion = 1
let maxWeeks = 100
private let maxHistory = 50

struct AppSettings: Codable, Equatable, Sendable {
    var priceMode: PriceSource = .demo
    var store: String = defaultStoreLabel
    var people: Int = 2
    var dinners: Int = 3
    var budgetCents: Int = 6000
    var excludedRecipeIds: [String] = []
}

struct ShoppingPackPrice: Codable, Equatable, Sendable {
    let amountNeeded: Int
    let packs: Int
    let pricePerPackCents: Int
    /// Size of one pack in the grocery's base unit (g, ml or count), when the shopper gave it.
    /// Left out of stored data when absent, so lists saved before this field read and write unchanged.
    var packQty: Int? = nil
    var totalCents: Int { packs * pricePerPackCents }
}

struct ExtraGrocery: Codable, Equatable, Identifiable, Sendable {
    static let listLimit = 100
    static let checkKeyPrefix = "extra|"

    let id: String
    let name: String
    let packs: Int
    let pricePerPackCents: Int?
    var totalCents: Int? { pricePerPackCents.map { packs * $0 } }
    var checkKey: String { Self.checkKeyPrefix + id }

    static func validatedName(_ input: String) throws -> String {
        let name = try cleanLabel(input, field: "Grocery name", max: 80)
        guard !name.isEmpty else { throw ValidationError("Enter a grocery name.", field: "name") }
        return name
    }
}

struct PlanState: Codable, Equatable, Sendable {
    var slots: [String]
    var people: Int
    var auto: Bool
    var createdAt: String
    var past: [[String]]
    var packPrices: [String: ShoppingPackPrice]? = nil
}

struct SavedWeek: Codable, Equatable, Identifiable, Sendable {
    var id: String
    var name: String
    var savedAt: String
    var priceMode: PriceSource
    var people: Int
    var budgetCents: Int
    var pantry: [String: Int]
    var catalog: Catalog
    var recipeIds: [String]
    var checks: [String: Bool]
    var packPrices: [String: ShoppingPackPrice]? = nil
}

struct AppData: Equatable, Sendable {
    var schema = dataSchema
    var version = dataVersion
    var settings = AppSettings()
    var pantry: [String: Int] = [:]
    var priceBook: [String: PriceEntry] = [:]
    var plan: PlanState? = nil
    var checks: [String: Bool] = [:]
    var weeks: [SavedWeek] = []
    /// AI-adapted recipes the current plan uses. Written only when present, so other data keeps its exact format.
    var aiRecipes: [Recipe] = []
    var extraGroceries: [ExtraGrocery] = []

    mutating func clearDinnerChecks() {
        let extraKeys = Set(extraGroceries.map(\.checkKey))
        checks = checks.filter { extraKeys.contains($0.key) }
    }
}

extension AppData: Codable {
    enum CodingKeys: String, CodingKey { case schema, version, settings, pantry, priceBook, plan, checks, weeks, aiRecipes, extraGroceries }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        schema = try c.decode(String.self, forKey: .schema)
        version = try c.decode(Int.self, forKey: .version)
        settings = try c.decode(AppSettings.self, forKey: .settings)
        pantry = try c.decode([String: Int].self, forKey: .pantry)
        priceBook = try c.decode([String: PriceEntry].self, forKey: .priceBook)
        plan = try c.decodeIfPresent(PlanState.self, forKey: .plan)
        checks = try c.decode([String: Bool].self, forKey: .checks)
        weeks = try c.decode([SavedWeek].self, forKey: .weeks)
        aiRecipes = try c.decodeIfPresent([Recipe].self, forKey: .aiRecipes) ?? []
        extraGroceries = try c.decodeIfPresent([ExtraGrocery].self, forKey: .extraGroceries) ?? []
    }
    func encode(to encoder: Encoder) throws { // "plan": null, like the web app
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(schema, forKey: .schema)
        try c.encode(version, forKey: .version)
        try c.encode(settings, forKey: .settings)
        try c.encode(pantry, forKey: .pantry)
        try c.encode(priceBook, forKey: .priceBook)
        try c.encode(plan, forKey: .plan)
        try c.encode(checks, forKey: .checks)
        try c.encode(weeks, forKey: .weeks)
        if !aiRecipes.isEmpty { try c.encode(aiRecipes, forKey: .aiRecipes) }
        if !extraGroceries.isEmpty { try c.encode(extraGroceries, forKey: .extraGroceries) }
    }
}

// MARK: - Helpers

private func fail(_ path: String, _ msg: String) -> ValidationError { ValidationError("\(path): \(msg)", field: path) }

private func checkRange(_ v: Int, _ path: String, _ lo: Int, _ hi: Int) throws {
    if v < lo || v > hi { throw fail(path, "must be a whole number from \(lo) to \(hi)") }
}

private func checkText(_ v: String, _ path: String, _ max: Int) throws {
    if v.count > max { throw fail(path, "must be text up to \(max) characters") }
}

private func isDateTime(_ s: String) -> Bool {
    let f = ISO8601DateFormatter()
    f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
    if f.date(from: s) != nil { return true }
    f.formatOptions = [.withInternetDateTime]
    return f.date(from: s) != nil
}

func isoNow() -> String {
    let f = ISO8601DateFormatter()
    f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
    return f.string(from: Date())
}

/// Fresh data. The pantry starts empty.
func defaultData() -> AppData { AppData() }

/// Identity of a shopping-list item: price source + ingredient + package size, so a check
/// never carries over to a different product (demo vs recorded, or a changed package size).
func checkKey(_ line: BasketLine, _ product: Product) -> String {
    let pkg = product.packageKnown ? "\(product.packageQty)x\(line.packages)" : "unknown-need\(line.toBuy)"
    return "\(product.source.rawValue)|\(line.ingredientId)|\(pkg)"
}

private func validateChecks(_ v: [String: Bool], _ path: String) throws -> [String: Bool] {
    var out: [String: Bool] = [:]
    for (k, val) in v {
        try checkText(k, "\(path) key", 120)
        if val { out[k] = true }
    }
    return out
}

private func validatePackPrices(_ prices: [String: ShoppingPackPrice], _ path: String,
                                ingredientIds: Set<String>) throws {
    for (id, price) in prices {
        let entryPath = "\(path).\(id)"
        if !ingredientIds.contains(id) { throw fail(entryPath, "unknown ingredient \(id)") }
        try checkRange(price.amountNeeded, "\(entryPath).amountNeeded", 1, Limits.maxQty)
        try checkRange(price.packs, "\(entryPath).packs", 1, Limits.maxQty)
        try checkRange(price.pricePerPackCents, "\(entryPath).pricePerPackCents", 0, Limits.maxCents)
        if let size = price.packQty {
            try checkRange(size, "\(entryPath).packQty", 1, Limits.maxQty)
            // A stated pack size is a claim the app can check: the packs must cover the amount needed.
            if price.packs * size < price.amountNeeded {
                throw fail("\(entryPath).packs", "does not cover the amount needed at this pack size")
            }
        }
    }
}

private func validateExtraGroceries(_ groceries: [ExtraGrocery]) throws -> [ExtraGrocery] {
    try checkRange(groceries.count, "extraGroceries length", 0, ExtraGrocery.listLimit)
    var ids = Set<UUID>()
    return try groceries.enumerated().map { index, grocery in
        let path = "extraGroceries[\(index)]"
        guard let id = UUID(uuidString: grocery.id), ids.insert(id).inserted else {
            throw fail("\(path).id", "must be a unique grocery ID")
        }
        let name = try ExtraGrocery.validatedName(grocery.name)
        try checkRange(grocery.packs, "\(path).packs", 1, Limits.maxQty)
        if let cents = grocery.pricePerPackCents {
            try checkRange(cents, "\(path).pricePerPackCents", 0, Limits.maxCents)
        }
        return ExtraGrocery(id: grocery.id, name: name, packs: grocery.packs, pricePerPackCents: grocery.pricePerPackCents)
    }
}

private func validatePantry(_ v: [String: Int], _ path: String, _ ids: Set<String>) throws -> [String: Int] {
    var out: [String: Int] = [:]
    for (id, q) in v {
        if !ids.contains(id) { throw fail(path, "unknown ingredient \(id)") }
        try checkRange(q, "\(path).\(id)", 0, Limits.maxQty)
        if q > 0 { out[id] = q }
    }
    return out
}

private func validateSlotsList(_ v: [String], _ path: String, _ ids: Set<String>) throws -> [String] {
    try checkRange(v.count, "\(path) length", DinnerLimits.minDinners, DinnerLimits.maxDinners)
    for id in v where !ids.contains(id) { throw fail(path, "unknown recipe \(id)") }
    return v
}

// MARK: - Weeks

/// Validate a saved week: types, price provenance, dinner structure, and it must recompute.
func validateWeek(_ w: SavedWeek, path: String = "week", today: String = localTodayISO()) throws -> SavedWeek {
    var out = w
    try checkText(w.id, "\(path).id", 64)
    if w.id.isEmpty { throw fail("\(path).id", "is required") }
    try checkText(w.name, "\(path).name", 200)
    out.name = try cleanLabel(w.name, field: "Week name", max: 80)
    if out.name.isEmpty { throw fail("\(path).name", "is required") }
    try checkText(w.savedAt, "\(path).savedAt", 40)
    if !isDateTime(w.savedAt) { throw fail("\(path).savedAt", "must be a date-time") }
    try checkRange(w.people, "\(path).people", DinnerLimits.minPeople, DinnerLimits.maxPeople)
    try checkRange(w.budgetCents, "\(path).budgetCents", 0, Limits.maxCents)

    for (i, ing) in w.catalog.ingredients.enumerated() {
        let p = "\(path).catalog.ingredients[\(i)]"
        try checkText(ing.id, "\(p).id", 64); try checkText(ing.name, "\(p).name", 80)
        try checkText(ing.product.name, "\(p).product.name", 80); try checkText(ing.product.label, "\(p).product.label", 80)
        try checkText(ing.product.store, "\(p).store", 80)
        if let d = ing.product.observedOn, !isISODate(d) { throw fail("\(p).observedOn", "must be a date or null") }
    }
    for (i, r) in w.catalog.recipes.enumerated() {
        let p = "\(path).catalog.recipes[\(i)]"
        try checkText(r.id, "\(p).id", 120); try checkText(r.name, "\(p).name", 120)
        guard let base = r.baseRecipeId else { throw fail("\(p).baseRecipeId", "is required") }
        try checkText(base, "\(p).baseRecipeId", 64)
        guard let dinner = r.dinner else { throw fail("\(p).dinner", "is required") }
        try checkRange(dinner, "\(p).dinner", 1, DinnerLimits.maxDinners)
    }
    let ingIds = Set(w.catalog.ingredients.map(\.id))
    out.pantry = try validatePantry(w.pantry, "\(path).pantry", ingIds)
    try checkRange(w.recipeIds.count, "\(path).recipeIds length", DinnerLimits.minDinners, DinnerLimits.maxDinners)
    out.checks = try validateChecks(w.checks, "\(path).checks")

    // Price provenance must match the week's mode; recorded prices must be dated and sized.
    for (i, ing) in w.catalog.ingredients.enumerated() {
        let p = "\(path).catalog.ingredients[\(i)].product"
        let pr = ing.product
        if pr.source != w.priceMode {
            throw fail(p, "source \"\(pr.source.rawValue)\" does not match the week's price mode \"\(w.priceMode.rawValue)\"")
        }
        switch pr.source {
        case .demo:
            if !pr.packageKnown { throw fail(p, "demo products must have a known package size") }
            if pr.observedOn != nil { throw fail(p, "demo prices have no observation date") }
        case .recorded:
            if pr.priceCents != nil {
                if !pr.packageKnown { throw fail(p, "a recorded price needs a known package size") }
                guard let d = pr.observedOn else { throw fail(p, "a recorded price needs the date it was seen") }
                if d > today { throw fail(p, "observation date is in the future") }
            } else if pr.observedOn != nil {
                throw fail(p, "an item without a price cannot have an observation date")
            }
            if !pr.packageKnown && pr.packageQty != 1 { throw fail(p, "an unknown package size must be stored as 1 unit") }
        }
    }

    // Exactly one expanded recipe per dinner, in order, sized for the household.
    if w.catalog.recipes.count != w.recipeIds.count { throw fail("\(path).recipeIds", "must list exactly one recipe per dinner") }
    for (i, r) in w.catalog.recipes.enumerated() {
        let p = "\(path).catalog.recipes[\(i)]"
        if r.dinner != i + 1 { throw fail("\(p).dinner", "must be \(i + 1)") }
        if r.servings != w.people { throw fail("\(p).servings", "must equal people (\(w.people))") }
        if r.id != "dinner-\(i + 1):\(r.baseRecipeId ?? "")" { throw fail("\(p).id", "does not match its dinner number and recipe") }
        if w.recipeIds[i] != r.id { throw fail("\(path).recipeIds[\(i)]", "must be \(r.id)") }
    }

    let basket: Basket
    do {
        basket = try weekBasket(out)
    } catch let e as ValidationError {
        throw fail("\(path).catalog", "does not recompute (\(e.message))")
    }
    if let packPrices = w.packPrices {
        try validatePackPrices(packPrices, "\(path).packPrices", ingredientIds: ingIds)
        let amounts = Dictionary(uniqueKeysWithValues: basket.purchaseLines.map { ($0.ingredientId, $0.toBuy) })
        for (id, price) in packPrices where amounts[id] != price.amountNeeded {
            throw fail("\(path).packPrices.\(id).amountNeeded", "does not match the saved shopping list")
        }
        out.packPrices = packPrices
    }
    return out
}

/// Self-contained snapshot of the current plan, with the exact prices/packages used.
func makeWeek(id: String, name: String, savedAt: String, priceMode: PriceSource, priceCatalog: Catalog,
              slots: [String], people: Int, budgetCents: Int, pantry: [String: Int], checks: [String: Bool],
              packPrices: [String: ShoppingPackPrice]? = nil) throws -> SavedWeek {
    let (expanded, recipeIds) = try expandSlots(priceCatalog, slots, people: people)
    let used = Set(expanded.recipes.flatMap { $0.ingredients.map(\.ingredientId) })
    let week = SavedWeek(
        id: id, name: name, savedAt: savedAt, priceMode: priceMode, people: people, budgetCents: budgetCents,
        pantry: pantry.filter { used.contains($0.key) },
        catalog: Catalog(ingredients: expanded.ingredients.filter { used.contains($0.id) }, recipes: expanded.recipes),
        recipeIds: recipeIds, checks: checks, packPrices: packPrices)
    return try validateWeek(week)
}

func weekBasket(_ w: SavedWeek) throws -> Basket {
    try computeBasket(w.catalog, BasketInput(adults: w.people, mealsPerPerson: w.recipeIds.count,
                                             budgetCents: w.budgetCents, pantry: w.pantry, recipeIds: w.recipeIds))
}

func addWeek(_ data: AppData, _ week: SavedWeek) throws -> AppData {
    if data.weeks.count >= maxWeeks {
        throw ValidationError("You can keep up to \(maxWeeks) saved weeks. Delete an old one first.", field: "weeks")
    }
    var d = data
    d.weeks.insert(week, at: 0)
    return d
}

/// New week: keep pantry, reusable prices, settings and saved weeks. Clear the current shopping trip.
func startNewWeek(_ data: AppData) -> AppData {
    var d = data
    d.plan = nil
    d.checks = [:]
    d.aiRecipes = []
    d.extraGroceries = []
    return d
}

// MARK: - Whole-data validation

/// Stored AI-adapted recipes must be well formed and use only known ingredients.
private func validateAIRecipes(_ recipes: [Recipe], catalog: Catalog) throws -> [Recipe] {
    if recipes.count > DraftLimits.maxCandidates { throw fail("aiRecipes", "at most \(DraftLimits.maxCandidates) recipes") }
    let known = Set(catalog.ingredients.map(\.id))
    var seen = Set<String>()
    for (i, r) in recipes.enumerated() {
        let p = "aiRecipes[\(i)]"
        try checkText(r.id, "\(p).id", 64); try checkText(r.name, "\(p).name", 140)
        if !r.id.hasPrefix("ai-") || !seen.insert(r.id).inserted { throw fail("\(p).id", "is invalid") }
        if !DraftLimits.servings.contains(r.servings) { throw fail("\(p).servings", "is out of range") }
        if r.ingredients.isEmpty || r.ingredients.count > DraftLimits.maxRecipeIngredients { throw fail("\(p).ingredients", "is out of range") }
        var used = Set<String>()
        for item in r.ingredients {
            if !known.contains(item.ingredientId) { throw fail(p, "unknown ingredient \(item.ingredientId)") }
            if !used.insert(item.ingredientId).inserted { throw fail(p, "ingredient \(item.ingredientId) listed twice") }
            try checkRange(item.qty, "\(p).\(item.ingredientId)", 1, DraftLimits.maxQty)
            if item.partialUnit != nil { throw fail(p, "partial units are only stored on scaled dinners") }
        }
    }
    return recipes
}

func validateData(_ d: AppData, catalog: Catalog, today: String = localTodayISO()) throws -> AppData {
    if d.schema != dataSchema { throw fail("schema", "must be \"\(dataSchema)\"") }
    if d.version != dataVersion { throw fail("version", "must be \(dataVersion)") }
    let ingredientIds = Set(catalog.ingredients.map(\.id))
    var recipeIds = Set(catalog.recipes.map(\.id))

    var out = AppData()
    out.aiRecipes = try validateAIRecipes(d.aiRecipes, catalog: catalog)
    let settingsRecipeIds = recipeIds
    recipeIds.formUnion(out.aiRecipes.map(\.id))
    let s = d.settings
    for id in s.excludedRecipeIds where !settingsRecipeIds.contains(id) { throw fail("settings.excludedRecipeIds", "unknown recipe \(id)") }
    try checkText(s.store, "settings.store", 200)
    try checkRange(s.people, "settings.people", DinnerLimits.minPeople, DinnerLimits.maxPeople)
    try checkRange(s.dinners, "settings.dinners", DinnerLimits.minDinners, DinnerLimits.maxDinners)
    try checkRange(s.budgetCents, "settings.budgetCents", 0, Limits.maxCents)
    let store = try cleanLabel(s.store)
    var seen = Set<String>()
    out.settings = AppSettings(priceMode: s.priceMode, store: store.isEmpty ? defaultStoreLabel : store, people: s.people,
                            dinners: s.dinners, budgetCents: s.budgetCents,
                            excludedRecipeIds: s.excludedRecipeIds.filter { seen.insert($0).inserted })

    out.pantry = try validatePantry(d.pantry, "pantry", ingredientIds)

    for (id, e) in d.priceBook {
        if !ingredientIds.contains(id) { throw fail("priceBook", "unknown ingredient \(id)") }
        do { out.priceBook[id] = try validatePriceEntry(e, today: today) } catch let err as ValidationError {
            throw fail("priceBook.\(id)", err.message)
        }
    }

    if let p = d.plan {
        if p.past.count > maxHistory { throw fail("plan.past", "is invalid") }
        try checkText(p.createdAt, "plan.createdAt", 40)
        try checkRange(p.people, "plan.people", DinnerLimits.minPeople, DinnerLimits.maxPeople)
        let slots = try validateSlotsList(p.slots, "plan.slots", recipeIds)
        var past: [[String]] = []
        for (i, x) in p.past.enumerated() { past.append(try validateSlotsList(x, "plan.past[\(i)]", recipeIds)) }
        if let packPrices = p.packPrices {
            try validatePackPrices(packPrices, "plan.packPrices", ingredientIds: ingredientIds)
        }
        out.plan = PlanState(slots: slots, people: p.people, auto: p.auto, createdAt: p.createdAt, past: past,
                             packPrices: p.packPrices?.isEmpty == false ? p.packPrices : nil)
    }

    out.extraGroceries = try validateExtraGroceries(d.extraGroceries)
    let extraKeys = Set(out.extraGroceries.map(\.checkKey))
    out.checks = try validateChecks(d.checks, "checks").filter {
        !$0.key.hasPrefix(ExtraGrocery.checkKeyPrefix) || extraKeys.contains($0.key)
    }
    if d.weeks.count > maxWeeks { throw fail("weeks", "at most \(maxWeeks) saved weeks") }
    for (i, w) in d.weeks.enumerated() { out.weeks.append(try validateWeek(w, path: "weeks[\(i)]", today: today)) }
    if Set(out.weeks.map(\.id)).count != out.weeks.count { throw fail("weeks", "duplicate week id") }
    return out
}

// MARK: - JSON

func encodeData(_ data: AppData, pretty: Bool = false) throws -> Data {
    let enc = JSONEncoder()
    enc.outputFormatting = pretty ? [.prettyPrinted, .sortedKeys] : [.sortedKeys]
    return try enc.encode(data)
}

/// Parse + validate a backup. Throws ValidationError; callers keep existing data on failure.
func importBackup(_ bytes: Data, catalog: Catalog, today: String = localTodayISO()) throws -> AppData {
    if bytes.isEmpty || bytes.count > 5_000_000 { throw ValidationError("Backup file is empty or too large.", field: "import") }
    let decoded: AppData
    do {
        decoded = try JSONDecoder().decode(AppData.self, from: bytes)
    } catch {
        throw ValidationError("That file isn't a valid Easy Dinners backup (\(describe(error))).", field: "import")
    }
    return try validateData(decoded, catalog: catalog, today: today)
}

private func describe(_ error: Error) -> String {
    guard let e = error as? DecodingError else { return "unreadable" }
    switch e {
    case .typeMismatch(_, let c), .valueNotFound(_, let c), .dataCorrupted(let c):
        let path = c.codingPath.map { $0.intValue.map { "[\($0)]" } ?? $0.stringValue }.joined(separator: ".")
        return path.isEmpty ? "not JSON" : "problem at \(path)"
    case .keyNotFound(let k, let c):
        let path = (c.codingPath + [k]).map { $0.intValue.map { "[\($0)]" } ?? $0.stringValue }.joined(separator: ".")
        return "missing \(path)"
    @unknown default:
        return "unreadable"
    }
}

/// New data may be used only when storage is missing or corrupt bytes were preserved.
/// Other failures keep storage unavailable until a later load succeeds.
struct LoadResult {
    let data: AppData
    let recovered: Bool
    let error: String?
    var unavailable = false
}

func loadData(from url: URL, catalog: Catalog) -> LoadResult {
    let bytes: Data
    do {
        bytes = try Data(contentsOf: url)
    } catch let error as CocoaError where error.code == .fileReadNoSuchFile {
        return LoadResult(data: defaultData(), recovered: false, error: nil)
    } catch {
        return LoadResult(data: defaultData(), recovered: false, error: error.localizedDescription, unavailable: true)
    }
    do {
        let d = try JSONDecoder().decode(AppData.self, from: bytes)
        let valid = try validateData(d, catalog: catalog)
        return LoadResult(data: valid, recovered: false, error: nil)
    } catch {
        do {
            try bytes.write(to: url.appendingPathExtension("corrupt"), options: .atomic)
        } catch {
            return LoadResult(data: defaultData(), recovered: false, error: error.localizedDescription, unavailable: true)
        }
        return LoadResult(data: defaultData(), recovered: true, error: (error as? ValidationError)?.message ?? "\(error)")
    }
}

func saveData(_ data: AppData, to url: URL) -> Bool {
    do {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        #if os(iOS)
        let options: Data.WritingOptions = [.atomic, .completeFileProtection]
        #else
        let options: Data.WritingOptions = [.atomic] // host-only test harness (Package.swift)
        #endif
        try encodeData(data).write(to: url, options: options)
        return true
    } catch {
        return false
    }
}
