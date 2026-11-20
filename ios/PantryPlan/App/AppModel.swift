// App state and every user action. All arithmetic stays in Core; this class only
// coordinates input, persistence (a local JSON file) and UI state.
import Foundation
import Observation

@MainActor
@Observable
final class AppModel {
    struct LastRun: Equatable {
        let status: PlanStatus
        let evaluated: Int
        let signature: String
        /// Set when the search covered only reviewed AI candidates: how many were searched.
        var shortlistCount: Int? = nil
    }

    enum AIPhase: Equatable {
        case idle
        case running
        case cancelled
        case failed(String)
        case review(ReviewedDraft)
    }

    let sample = SampleData.catalog
    private(set) var data: AppData
    private(set) var storageUnavailable: Bool
    var recovered: Bool
    var saveFailed = false

    // Transient UI state
    private(set) var lastRun: LastRun?
    var budgetText: String
    var budgetError: String?
    private(set) var pantryText: [String: String] = [:]
    private(set) var pantryErrors: [String: String] = [:]
    var planError: String?
    var planNeedsPantryFix = false
    var swapError: String?
    var lastMessage: String?
    /// Actual retailer orders only; unconnected by default, never derived from shopping checks.
    let orderHistory = OrderHistoryModel()

    // AI drafts: nil provider means "AI not connected". There is no built-in or canned fallback.
    private(set) var aiProvider: MealDraftProvider?
    private(set) var aiPhase: AIPhase = .idle
    private(set) var aiTask: Task<Void, Never>?
    private var aiRunId: UUID?
    /// What the current request or review was based on. A change makes that draft stale.
    private var aiDraftContextKey: String?
    private let aiTimeoutSeconds: Double
    var aiRequestText = "" {
        didSet { clearDraftIfContextChanged() }
    }
    private(set) var gatewayURLText: String

    /// Store quotes. Nil in the shipping app: no store access has been approved.
    var storeConnection: StoreConnection?
    private let now: () -> Date
    private let gatewayDefaults: UserDefaults?
    private static let gatewayKey = "aiGatewayURL"

    private let url: URL?

    /// Pure path computation; nonisolated so it can be used as a default argument.
    nonisolated static var defaultURL: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("PantryPlan", isDirectory: true)
            .appendingPathComponent("data.json")
    }

    /// `url: nil` keeps everything in memory (used by tests and previews).
    init(url: URL? = AppModel.defaultURL, aiProvider: MealDraftProvider? = nil, aiTimeoutSeconds: Double = 60,
         gatewayDefaults: UserDefaults? = nil, now: @escaping () -> Date = Date.init) {
        self.url = url
        self.aiTimeoutSeconds = aiTimeoutSeconds
        self.gatewayDefaults = gatewayDefaults
        self.now = now
        let savedGateway = gatewayDefaults?.string(forKey: AppModel.gatewayKey) ?? ""
        gatewayURLText = savedGateway
        if let aiProvider {
            self.aiProvider = aiProvider
        } else if let gateway = try? validateGatewayURL(savedGateway) {
            self.aiProvider = GatewayMealDraftClient(baseURL: gateway)
        }
        let initial: AppData
        let wasRecovered: Bool
        let wasUnavailable: Bool
        if let url {
            let r = loadData(from: url, catalog: SampleData.catalog)
            initial = r.data
            wasRecovered = r.recovered
            wasUnavailable = r.unavailable
        } else {
            initial = defaultData()
            wasRecovered = false
            wasUnavailable = false
        }
        data = initial
        recovered = wasRecovered
        storageUnavailable = wasUnavailable
        budgetText = AppModel.centsText(initial.settings.budgetCents)
        resetPantryText()
    }

    // MARK: Derived values

    var priceCatalog: Catalog {
        var c = buildCatalog(sample, mode: data.settings.priceMode, priceBook: data.priceBook)
        c.recipes += data.aiRecipes
        return c
    }

    var aiConnected: Bool { aiProvider != nil }

    /// Readiness of the current plan against store quotes. Never reads demo or recorded prices.
    var storeReadiness: StoreReadiness? {
        guard let p = data.plan else { return nil }
        return try? assessStoreBasket(sample: sample, extraRecipes: data.aiRecipes, slots: p.slots, people: p.people,
                                      budgetCents: data.settings.budgetCents, pantry: data.pantry,
                                      connection: storeConnection, nowSeconds: Int(now().timeIntervalSince1970))
    }

    var allowedIds: [String] { sample.recipes.map(\.id).filter { !data.settings.excludedRecipeIds.contains($0) } }

    func recipeName(_ id: String) -> String {
        (sample.recipes + data.aiRecipes).first { $0.id == id }?.name ?? id
    }

    var currentBasket: Basket? {
        guard let p = data.plan else { return nil }
        return try? basketForSlots(priceCatalog, slots: p.slots, people: p.people,
                                   budgetCents: data.settings.budgetCents, pantry: data.pantry)
    }

    func product(_ ingredientId: String, in catalog: Catalog? = nil) -> Product {
        (catalog ?? priceCatalog).ingredients.first { $0.id == ingredientId }!.product
    }

    var planIsStale: Bool {
        guard let p = data.plan else { return false }
        return p.people != data.settings.people || p.slots.count != data.settings.dinners
    }

    var canKeepDinnersForNewHousehold: Bool {
        guard let plan = data.plan else { return false }
        return plan.people != data.settings.people && plan.slots.count == data.settings.dinners
    }

    var canUndo: Bool { !(data.plan?.past.isEmpty ?? true) }

    /// Everything the planner's result depends on. Optimisation claims are only shown while
    /// this still matches the run (no swaps, pantry, budget, recipe or price edits since).
    func planSignature() -> String {
        struct Sig: Encodable {
            let slots: [String]?; let people: Int?; let budget: Int; let pantry: [String: Int]
            let allowed: [String]; let mode: PriceSource; let ai: [Recipe]; let prices: [String: PriceEntry]?
        }
        let s = Sig(slots: data.plan?.slots, people: data.plan?.people, budget: data.settings.budgetCents,
                    pantry: data.pantry, allowed: allowedIds, mode: data.settings.priceMode, ai: data.aiRecipes,
                    prices: data.settings.priceMode == .recorded ? data.priceBook : nil)
        let enc = JSONEncoder()
        enc.outputFormatting = .sortedKeys
        return (try? String(decoding: enc.encode(s), as: UTF8.self)) ?? ""
    }

    var currentRun: LastRun? { lastRun?.signature == planSignature() ? lastRun : nil }

    // MARK: Persistence

    private static let storageUnavailableMessage = "Saved data isn't available. Try loading it again before making changes."

    private func persist() {
        guard !storageUnavailable, let url else { return }
        saveFailed = !saveData(data, to: url)
    }

    private func mutate(_ change: (inout AppData) -> Void) {
        guard !storageUnavailable else { return }
        change(&data)
        persist()
        clearDraftIfContextChanged()
    }

    private func commitPersistedChange(_ updated: AppData) throws {
        guard !storageUnavailable else { throw ValidationError(AppModel.storageUnavailableMessage) }
        if let url {
            saveFailed = !saveData(updated, to: url)
            if saveFailed {
                throw ValidationError("Couldn't save to this device. Try again.")
            }
        }
        data = updated
        clearDraftIfContextChanged()
    }

    func retryLoadingSavedData() {
        guard storageUnavailable, let url else { return }
        let result = loadData(from: url, catalog: sample)
        guard !result.unavailable else { return }
        data = result.data
        recovered = result.recovered
        storageUnavailable = false
        saveFailed = false
        endAIDraft(as: .idle)
        afterReplace()
    }

    /// The request as sent: spacing differences don't change what was asked.
    private var normalizedAIRequest: String {
        aiRequestText.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    private var currentDraftContextKey: String {
        struct Context: Encodable {
            let people: Int; let dinners: Int; let allowed: [String]; let request: String
            let pantry: [String: Int]; let invalidPantry: [String]
        }
        let context = Context(people: data.settings.people, dinners: data.settings.dinners,
                              allowed: allowedIds, request: normalizedAIRequest, pantry: data.pantry,
                              invalidPantry: pantryErrors.keys.sorted())
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        return (try? String(decoding: encoder.encode(context), as: UTF8.self)) ?? ""
    }

    private static let staleDraftMessage = "Your request, pantry, people, dinners or allowed recipes changed, so those suggestions were cleared. Ask again."

    /// Ends the running request or open review when the choices behind it have changed.
    private func clearDraftIfContextChanged() {
        guard let key = aiDraftContextKey, key != currentDraftContextKey else { return }
        endAIDraft(as: .failed(AppModel.staleDraftMessage))
    }

    private func endAIDraft(as phase: AIPhase) {
        aiRunId = nil
        aiTask?.cancel()
        aiDraftContextKey = nil
        aiPhase = phase
    }

    nonisolated static func centsText(_ c: Int) -> String { "\(c / 100).\(zeroPad(c % 100, 2))" }

    private func resetPantryText() {
        pantryText = Dictionary(uniqueKeysWithValues: sample.ingredients.map { ($0.id, data.pantry[$0.id].map(String.init) ?? "") })
        pantryErrors = [:]
    }

    // MARK: Household inputs

    func setPeople(_ n: Int) { mutate { $0.settings.people = min(DinnerLimits.maxPeople, max(DinnerLimits.minPeople, n)) } }
    func setDinners(_ n: Int) { mutate { $0.settings.dinners = min(DinnerLimits.maxDinners, max(DinnerLimits.minDinners, n)) } }

    /// Validates the typed budget; leaves the saved budget unchanged if it's invalid.
    func commitBudget() {
        do {
            let c = try parseMoneyToCents(budgetText, field: "Budget")
            budgetError = nil
            mutate { $0.settings.budgetCents = c }
            budgetText = AppModel.centsText(c)
        } catch {
            budgetError = (error as? ValidationError)?.message ?? "Invalid budget."
        }
    }

    func setAllowed(_ recipeId: String, _ allowed: Bool) {
        mutate { d in
            var set = Set(d.settings.excludedRecipeIds)
            if allowed { set.remove(recipeId) } else { set.insert(recipeId) }
            d.settings.excludedRecipeIds = sample.recipes.map(\.id).filter { set.contains($0) }
        }
    }

    // MARK: Pantry

    /// Saves valid values immediately; invalid typed values are kept as errors and never saved.
    func setPantryText(_ id: String, _ text: String) {
        pantryText[id] = text
        let name = sample.ingredients.first { $0.id == id }?.name ?? id
        let raw = text.trimmingCharacters(in: .whitespaces)
        do {
            var q = 0
            if !raw.isEmpty { q = try parseWholeQuantity(raw, field: name) }
            pantryErrors[id] = nil
            notingListChanges {
                mutate { if q > 0 { $0.pantry[id] = q } else { $0.pantry.removeValue(forKey: id) } }
            }
        } catch {
            pantryErrors[id] = (error as? ValidationError)?.message ?? "Invalid amount."
            clearDraftIfContextChanged()
        }
    }

    func markPantryEnoughForPlan(_ id: String) {
        guard !planIsStale,
              let line = currentBasket?.lines.first(where: { $0.ingredientId == id }),
              line.toBuy > 0 || pantryErrors[id] != nil else { return }
        // Repair an invalid draft without reducing a larger amount already saved.
        setPantryText(id, String(max(line.needed, data.pantry[id, default: 0])))
    }

    // MARK: Planning

    /// False (with the reason set) when typed inputs are invalid.
    private func inputsAllowPlanning() -> Bool {
        planError = nil
        planNeedsPantryFix = false
        if storageUnavailable { planError = AppModel.storageUnavailableMessage; return false }
        if budgetError != nil { planError = "Fix the budget first."; return false }
        let bad = sample.ingredients.filter { pantryErrors[$0.id] != nil }.map(\.name)
        if !bad.isEmpty {
            // Never plan with the last saved pantry while a typed pantry value is invalid.
            planError = "Fix the pantry amount for \(bad.joined(separator: ", ")) before planning."
            planNeedsPantryFix = true
            return false
        }
        return true
    }

    func previewNewPlan(pantryReview: PantryReview = PantryReview()) -> PlanResult? {
        guard inputsAllowPlanning() else { return nil }
        let s = data.settings
        do {
            let res = try planDinners(priceCatalog, people: s.people, dinners: s.dinners, budgetCents: s.budgetCents,
                                      pantry: pantryReview.adjustedPantry(data.pantry), allowedRecipeIds: allowedIds)
            if res.status == .noRecipes { planError = "Allow at least one recipe to plan dinners." }
            return res
        } catch {
            planError = (error as? ValidationError)?.message ?? "Couldn't plan."
            return nil
        }
    }

    @discardableResult
    func runPlanner(pantryReview: PantryReview? = nil, reviewed: PlanResult? = nil) -> PlanResult? {
        let review = pantryReview ?? PantryReview()
        guard let result = previewNewPlan(pantryReview: review) else { return nil }
        guard let basket = result.basket else { return result }
        if let reviewed, result != reviewed {
            planError = "Your inputs changed. Review the updated plan before using it."
            return nil
        }
        do {
            var updated = data
            if let pantryReview {
                updated.pantry = try pantryAfterReview(pantryReview, for: basket)
            }
            updated.plan = PlanState(slots: result.slots, people: updated.settings.people, auto: true, createdAt: isoNow(), past: [])
            updated.clearDinnerChecks()
            updated.aiRecipes = []
            let pantryChanged = updated.pantry != data.pantry
            try commitPersistedChange(updated)
            if pantryChanged { resetPantryText() }
            swapError = nil
            lastRun = LastRun(status: result.status, evaluated: result.evaluated, signature: planSignature())
            dismissListNotice()
            return result
        } catch {
            planError = (error as? ValidationError)?.message ?? "Couldn't plan."
            return nil
        }
    }

    private func pantryAfterReview(_ review: PantryReview, for basket: Basket) throws -> [String: Int] {
        guard review.isComplete(for: basket, pantry: data.pantry) else {
            throw ValidationError("Confirm the pantry amounts this plan uses.", field: "pantry")
        }
        return review.adjustedPantry(data.pantry)
    }

    func keepDinnersForNewHousehold() {
        guard canKeepDinnersForNewHousehold, var plan = data.plan, inputsAllowPlanning() else { return }
        plan.people = data.settings.people
        plan.auto = false
        do {
            _ = try basketForSlots(priceCatalog, slots: plan.slots, people: plan.people,
                                   budgetCents: data.settings.budgetCents, pantry: data.pantry)
            var updated = data
            updated.plan = plan
            try notingListChanges(includingStalePlan: true) { try commitPersistedChange(updated) }
            lastRun = nil
            swapError = nil
        } catch {
            planError = (error as? ValidationError)?.message ?? "Couldn't update the portions. Try again."
        }
    }

    // MARK: AI drafts

    /// Asks the connected model for candidates. Nothing reaches the plan until the shopper applies them.
    func requestAIDraft() {
        guard let provider = aiProvider else {
            endAIDraft(as: .failed(AIError.notConnected.errorDescription!))
            return
        }
        guard inputsAllowPlanning() else {
            endAIDraft(as: .failed(planError ?? "Fix the pantry amounts before asking AI."))
            return
        }
        let text = normalizedAIRequest
        if text.isEmpty || text.utf16.count > DraftLimits.maxRequestChars {
            endAIDraft(as: .failed("Describe what you'd like in up to \(DraftLimits.maxRequestChars) characters."))
            return
        }
        // The candidate bound also limits what the model may choose from.
        let allowed = Array(sample.recipes.filter { allowedIds.contains($0.id) }.prefix(DraftLimits.maxCandidates))
        if allowed.isEmpty {
            endAIDraft(as: .failed("Allow at least one recipe to plan dinners."))
            return
        }
        let context = DraftContext(ingredients: sample.ingredients, recipes: allowed)
        let body: Data
        do {
            body = try encodeDraftRequest(text: text, people: data.settings.people, dinners: data.settings.dinners, recipes: allowed,
                                          ingredients: sample.ingredients, excludedIngredientIds: [], pantry: data.pantry)
        } catch {
            endAIDraft(as: .failed(AIError.failed("encode").errorDescription!))
            return
        }
        aiTask?.cancel()
        let runId = UUID()
        aiRunId = runId
        aiDraftContextKey = currentDraftContextKey
        aiPhase = .running
        let timeout = aiTimeoutSeconds
        aiTask = Task { [weak self] in
            let outcome: Result<Data, Error>
            do {
                outcome = .success(try await withDeadline(seconds: timeout) { try await provider.requestDraft(body) })
            } catch {
                outcome = .failure(error)
            }
            self?.finishAIDraft(outcome, runId: runId, context: context)
        }
    }

    private func finishAIDraft(_ outcome: Result<Data, Error>, runId: UUID, context: DraftContext) {
        guard aiRunId == runId else { return } // cancelled, replaced or stale
        aiRunId = nil
        do {
            let (raw, label) = try parseDraftEnvelope(try outcome.get())
            let draft = try validateMealDraft(raw, context: context)
            aiPhase = .review(reviewedDraft(draft, context: context, providerLabel: label))
            return // the context key stays with the open review
        } catch is CancellationError {
            aiPhase = .cancelled
        } catch let e as AIError {
            aiPhase = .failed(e.errorDescription!)
        } catch is DraftError {
            aiPhase = .failed(AIError.rejectedDraft("").errorDescription!)
        } catch {
            aiPhase = .failed(AIError.failed("unknown").errorDescription!)
        }
        aiDraftContextKey = nil
    }

    func cancelAIDraft() {
        guard aiPhase == .running else { return }
        endAIDraft(as: .cancelled)
    }

    func setCandidateAccepted(_ recipeId: String, _ accepted: Bool) {
        guard case .review(var draft) = aiPhase, let i = draft.candidates.firstIndex(where: { $0.recipeId == recipeId }) else { return }
        draft.candidates[i].accepted = accepted
        aiPhase = .review(draft)
    }

    func dismissAIDraft() {
        if aiPhase != .running {
            aiDraftContextKey = nil
            aiPhase = .idle
        }
    }

    /// Plans from the candidates the shopper kept, using the ordinary planner and package math.
    @discardableResult
    func applyAIDraft() -> PlanResult? {
        guard inputsAllowPlanning() else { return nil }
        guard case .review(let draft) = aiPhase else { return nil }
        // Every data change clears a stale draft; this re-check guards the plan itself.
        let allowed = Set(allowedIds)
        guard aiDraftContextKey == currentDraftContextKey, draft.candidates.allSatisfy({ allowed.contains($0.recipeId) }) else {
            endAIDraft(as: .failed(AppModel.staleDraftMessage))
            return nil
        }
        let accepted = draft.accepted
        if accepted.isEmpty {
            planError = "Keep at least one suggestion, or close this and use Plan dinners."
            return nil
        }
        let s = data.settings
        let adapted = accepted.filter(\.adapted).map(\.asRecipe)
        var catalog = buildCatalog(sample, mode: s.priceMode, priceBook: data.priceBook)
        catalog.recipes += adapted
        do {
            let res = try planFromShortlist(catalog, shortlist: accepted.map(\.planningId), people: s.people, dinners: s.dinners,
                                            budgetCents: s.budgetCents, pantry: data.pantry)
            mutate {
                $0.plan = PlanState(slots: res.slots, people: s.people, auto: true, createdAt: isoNow(), past: [])
                $0.clearDinnerChecks()
                $0.aiRecipes = adapted
            }
            swapError = nil
            lastRun = LastRun(status: res.status, evaluated: res.evaluated, signature: planSignature(), shortlistCount: accepted.count)
            dismissListNotice()
            aiDraftContextKey = nil
            aiPhase = .idle
            return res
        } catch {
            planError = (error as? ValidationError)?.message ?? "Couldn't plan."
            return nil
        }
    }

    /// Saves the local gateway address, or clears it when empty. No request is made here.
    func setGatewayURL(_ text: String) throws {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            gatewayDefaults?.removeObject(forKey: AppModel.gatewayKey)
            gatewayURLText = ""
            aiProvider = nil
            clearDraftFromPreviousGateway()
            return
        }
        let url = try validateGatewayURL(trimmed)
        if trimmed == gatewayURLText && aiProvider != nil { return } // same gateway, nothing to clear
        clearDraftFromPreviousGateway()
        gatewayDefaults?.set(trimmed, forKey: AppModel.gatewayKey)
        gatewayURLText = trimmed
        aiProvider = GatewayMealDraftClient(baseURL: url)
    }

    /// A response or review from the old gateway must not survive a change of gateway.
    private func clearDraftFromPreviousGateway() {
        switch aiPhase {
        case .running, .review: endAIDraft(as: .idle)
        default: break
        }
    }

    func swap(dinner index: Int, to recipeId: String) {
        guard let p = data.plan else { return }
        do {
            let next = try swapSlot(p.slots, index: index, recipeId: recipeId, catalog: sample)
            notingListChanges {
                mutate {
                    $0.plan?.past = Array((p.past + [p.slots]).suffix(50))
                    $0.plan?.slots = next
                    $0.plan?.auto = false
                }
            }
            swapError = nil
        } catch {
            swapError = (error as? ValidationError)?.message
        }
    }

    func undo() {
        guard var p = data.plan, let prev = p.past.popLast() else { return }
        p.slots = prev
        notingListChanges { mutate { $0.plan = p } }
    }

    func startNewWeek() {
        mutate { $0 = PantryPlan.startNewWeek($0) }
        lastRun = nil
        dismissListNotice()
    }

    // MARK: A list that changes mid-trip

    /// What a dinner, household or pantry change did to a list that is already being shopped or priced.
    /// Kept in memory only: it clears when the shopper dismisses it, when the list returns to how
    /// it was, when the plan is replaced, and when the app closes.
    private(set) var listNotice: [String] = []
    /// The list as it stood before the first of a run of changes.
    private var listBaseline: [ShoppingRowState]?

    func dismissListNotice() {
        listNotice = []
        listBaseline = nil
    }

    /// The current list's rows. A household rescale can compare against the old portions even
    /// though the list is paused until those portions match the new setup.
    private func listRows(includingStalePlan: Bool = false) -> [ShoppingRowState]? {
        guard let plan = data.plan, includingStalePlan || !planIsStale,
              pantryErrors.isEmpty, let basket = currentBasket else { return nil }
        let catalog = priceCatalog
        return basket.purchaseLines.map { line in
            let price = carriedPackPrice(plan.packPrices?[line.ingredientId], toBuy: line.toBuy)
            let pickup = shoppingPickup(line, product(line.ingredientId, in: catalog), packPrice: price, checks: data.checks)
            return ShoppingRowState(ingredientId: line.ingredientId, name: line.name, toBuy: line.toBuy,
                                    pickup: pickup, listPrice: price)
        }
    }

    /// Wraps a change to the dinners or pantry and says where the list now stands against how it
    /// was before the first such change. Check marks and list prices are not rewritten here.
    private func notingListChanges(includingStalePlan: Bool = false, _ change: () throws -> Void) rethrows {
        let baseline = listBaseline ?? listRows(includingStalePlan: includingStalePlan)
        try change()
        listBaseline = baseline
        guard let baseline, let now = listRows() else { return }
        listNotice = shoppingListChanges(before: baseline, after: now, leftInCart: Set(cartLeftovers.map(\.id)))
        if listNotice.isEmpty { listBaseline = nil }
    }

    /// Packs of this grocery already in the cart against packs the current list asks for.
    func pickup(for line: BasketLine, product: Product? = nil) -> ShoppingPickup {
        shoppingPickup(line, product ?? self.product(line.ingredientId), packPrice: shoppingPackPrice(for: line),
                       checks: data.checks)
    }

    /// Checking records the packs the list asks for now. Unchecking means none are in the cart, so
    /// every earlier mark for this grocery goes too.
    func setPickedUp(_ line: BasketLine, _ on: Bool, product: Product? = nil) {
        let product = product ?? self.product(line.ingredientId)
        let key = shoppingCheckKey(line, product, packPrice: shoppingPackPrice(for: line))
        let earlier = Array(cartMarks(line.ingredientId, in: data.checks).keys)
        mutate { d in
            if on {
                d.checks[key] = true
            } else {
                d.checks.removeValue(forKey: key)
                for mark in earlier { d.checks.removeValue(forKey: mark) }
            }
        }
    }

    /// Groceries checked off earlier in this trip that the current list no longer asks for.
    var cartLeftovers: [CartLeftover] {
        guard data.plan != nil, !planIsStale, pantryErrors.isEmpty, let basket = currentBasket else { return [] }
        return PantryPlan.cartLeftovers(checks: data.checks, purchaseLines: basket.purchaseLines, ingredients: sample.ingredients)
    }

    func removeCartLeftover(_ leftover: CartLeftover) {
        mutate { d in for key in leftover.keys { d.checks.removeValue(forKey: key) } }
    }

    // MARK: Checklists (current plan or a saved week)

    func isChecked(_ key: String, week: String? = nil) -> Bool {
        if let week { return data.weeks.first { $0.id == week }?.checks[key] == true }
        return data.checks[key] == true
    }

    func setChecked(_ key: String, _ on: Bool, week: String? = nil) {
        mutate { d in
            if let week, let i = d.weeks.firstIndex(where: { $0.id == week }) {
                if on { d.weeks[i].checks[key] = true } else { d.weeks[i].checks.removeValue(forKey: key) }
            } else if week == nil {
                if on { d.checks[key] = true } else { d.checks.removeValue(forKey: key) }
            }
        }
    }

    func clearChecks(week: String? = nil) {
        mutate { d in
            if let week, let i = d.weeks.firstIndex(where: { $0.id == week }) { d.weeks[i].checks = [:] } else if week == nil { d.checks = [:] }
        }
    }

    func clearShoppingChecks(includeDinners: Bool) {
        if includeDinners {
            clearChecks()
        } else {
            mutate { d in
                d.checks = d.checks.filter { !$0.key.hasPrefix(ExtraGrocery.checkKeyPrefix) }
            }
        }
    }

    // MARK: Extra groceries

    func saveExtraGrocery(id: String? = nil, name: String, packsText: String, priceText: String) throws {
        let cleanName = try ExtraGrocery.validatedName(name)
        let packs = try parseWholeQuantity(packsText, field: "Packs to buy", min: 1)
        let price = priceText.trimmingCharacters(in: .whitespacesAndNewlines)
        let cents: Int? = price.isEmpty ? nil : try parseMoneyToCents(price, field: "Price per pack")
        var updated = data

        if let id {
            guard let index = updated.extraGroceries.firstIndex(where: { $0.id == id }) else {
                throw ValidationError("This grocery is no longer on your list.")
            }
            let previous = updated.extraGroceries[index]
            if previous.packs != packs || previous.name != cleanName {
                updated.checks.removeValue(forKey: previous.checkKey)
            }
            updated.extraGroceries[index] = ExtraGrocery(id: id, name: cleanName, packs: packs, pricePerPackCents: cents)
        } else {
            guard updated.extraGroceries.count < ExtraGrocery.listLimit else {
                throw ValidationError("You can add up to \(ExtraGrocery.listLimit) extra groceries.")
            }
            updated.extraGroceries.append(ExtraGrocery(id: UUID().uuidString, name: cleanName, packs: packs, pricePerPackCents: cents))
        }
        try commitPersistedChange(updated)
    }

    func removeExtraGrocery(id: String) throws {
        var updated = data
        guard let index = updated.extraGroceries.firstIndex(where: { $0.id == id }) else {
            throw ValidationError("This grocery is no longer on your list.")
        }
        let removed = updated.extraGroceries.remove(at: index)
        updated.checks.removeValue(forKey: removed.checkKey)
        try commitPersistedChange(updated)
    }

    // MARK: Prices

    func setPriceMode(_ mode: PriceSource) { mutate { $0.settings.priceMode = mode } }

    /// Package and price as typed; `seenOn` is the observation date (required when a price is given).
    func savePrice(_ id: String, packageText: String, priceText: String, seenOn: Date?, store: String,
                   packageWeightUnit: PackageWeightUnit = .grams) throws {
        if packageWeightUnit != .grams, sample.ingredients.first(where: { $0.id == id })?.unit != .g {
            throw ValidationError("Ounces and pounds are only for groceries measured by weight.", field: "Package size")
        }
        let pkg = packageText.trimmingCharacters(in: .whitespaces)
        let price = priceText.trimmingCharacters(in: .whitespaces)
        var packageQty: Int? = nil
        if !pkg.isEmpty { packageQty = try packageWeightUnit.packageQuantity(pkg) }
        var priceCents: Int? = nil
        if !price.isEmpty { priceCents = try parseMoneyToCents(price, field: "Price") }
        let observedOn: String? = priceCents == nil ? nil : seenOn.map { localTodayISO($0) }
        let entry = try validatePriceEntry(
            PriceEntry(packageQty: packageQty, priceCents: priceCents, observedOn: observedOn, store: store),
            today: localTodayISO())
        var updated = data
        updated.priceBook[id] = entry
        try commitPersistedChange(updated)
    }

    func clearPrice(_ id: String) { mutate { $0.priceBook.removeValue(forKey: id) } }

    func shoppingPackEstimate(for basket: Basket) -> ShoppingPackEstimate? {
        guard let prices = data.plan?.packPrices, !prices.isEmpty else { return nil }
        return ShoppingPackEstimate(lines: basket.purchaseLines,
                                    prices: !planIsStale && pantryErrors.isEmpty ? prices : [:])
    }

    /// The list price that applies to this line now. An entry made for a different amount still
    /// applies when its pack count can be kept or worked out again (`carriedPackPrice`); the stored
    /// entry itself is untouched, so undoing a swap brings it back as entered.
    func shoppingPackPrice(for line: BasketLine) -> ShoppingPackPrice? {
        guard !planIsStale, pantryErrors.isEmpty else { return nil }
        return carriedPackPrice(data.plan?.packPrices?[line.ingredientId], toBuy: line.toBuy)
    }

    /// A previous manual entry can inform a price draft without changing the current list. An entry
    /// with a pack size applies whatever amount is needed now, because the pack count can be worked
    /// out again; one without a size applies only to the same amount.
    func pastPackPrice(for line: BasketLine) -> (pricePerPackCents: Int, weekName: String, savedAt: String, packQty: Int?)? {
        guard line.toBuy > 0, let plan = data.plan,
              (try? shoppingPlanForPackPrice(line, createdAt: plan.createdAt)) != nil else { return nil }

        let standardDate = ISO8601DateFormatter()
        let fractionalDate = ISO8601DateFormatter()
        fractionalDate.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let currentDate = now()
        let newest = data.weeks.lazy.compactMap { week -> (week: SavedWeek, price: ShoppingPackPrice, date: Date)? in
            guard let price = week.packPrices?[line.ingredientId],
                  price.amountNeeded == line.toBuy || price.packQty != nil,
                  week.catalog.ingredients.contains(where: { $0.id == line.ingredientId && $0.unit == line.unit }),
                  let date = fractionalDate.date(from: week.savedAt) ?? standardDate.date(from: week.savedAt),
                  date <= currentDate else {
                return nil
            }
            return (week, price, date)
        }.max { $0.date < $1.date }
        return newest.map { ($0.price.pricePerPackCents, $0.week.name, $0.week.savedAt, $0.price.packQty) }
    }

    /// The pack size is optional. Given one, the app works out how many packs cover the amount
    /// needed, uses that when the pack count is left blank, and refuses a count that falls short.
    /// Without one, the pack count is required and taken as typed, as before.
    func saveShoppingPackPrice(for line: BasketLine, planCreatedAt: String, packsText: String, priceText: String,
                               packSizeText: String = "", packageWeightUnit: PackageWeightUnit = .grams) throws {
        let (plan, currentLine) = try shoppingPlanForPackPrice(line, createdAt: planCreatedAt)
        let amountNeeded = try assertWholeNumber(currentLine.toBuy, "Amount needed", min: 1)
        let packQty = try packSize(packSizeText, unit: packageWeightUnit, for: currentLine)
        let packs: Int
        if let packQty, packsText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            packs = packCoverage(amountNeeded: amountNeeded, packQty: packQty).packs
        } else {
            packs = try parseWholeQuantity(packsText, field: "Packs to buy", min: 1)
            if let packQty {
                let needed = packCoverage(amountNeeded: amountNeeded, packQty: packQty).packs
                if packs < needed {
                    let need = qtyText(amountNeeded, currentLine.unit, ingredientID: currentLine.ingredientId)
                    throw ValidationError("\(packCountText(packs)) of this size won't cover \(need). You need \(packCountText(needed)).",
                                          field: "Packs to buy")
                }
            }
        }
        let cents = try parseMoneyToCents(priceText, field: "Price per pack")
        let price = ShoppingPackPrice(amountNeeded: amountNeeded, packs: packs, pricePerPackCents: cents, packQty: packQty)
        try updateShoppingPackPrice(price, for: currentLine, in: plan)
    }

    /// The typed pack size in the grocery's base unit, or nil when the field is blank.
    /// Ounces and pounds are converted to whole grams and are only for groceries sold by weight.
    func packSize(_ text: String, unit: PackageWeightUnit, for line: BasketLine) throws -> Int? {
        let size = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if size.isEmpty { return nil }
        if unit != .grams, line.unit != .g {
            throw ValidationError("Ounces and pounds are only for groceries measured by weight.", field: "Pack size")
        }
        do {
            return try unit.packageQuantity(size)
        } catch let error as ValidationError {
            throw ValidationError(error.message.replacingOccurrences(of: "Package size", with: "Pack size"), field: "Pack size")
        }
    }

    func clearShoppingPackPrice(for line: BasketLine, planCreatedAt: String) throws {
        let (plan, currentLine) = try shoppingPlanForPackPrice(line, createdAt: planCreatedAt)
        guard shoppingPackPrice(for: currentLine) != nil else { return }
        try updateShoppingPackPrice(nil, for: currentLine, in: plan)
    }

    private func updateShoppingPackPrice(_ price: ShoppingPackPrice?, for line: BasketLine, in original: PlanState) throws {
        var plan = original
        var estimates = plan.packPrices ?? [:]
        estimates[line.ingredientId] = price
        plan.packPrices = estimates.isEmpty ? nil : estimates

        let product = product(line.ingredientId)
        let previous = shoppingPackPrice(for: line)
        let oldKey = shoppingCheckKey(line, product, packPrice: previous)
        let newKey = shoppingCheckKey(line, product, packPrice: price)
        var updated = data
        updated.plan = plan
        if oldKey != newKey {
            // A different price entry describes a different purchase. Earlier marks for the old one go,
            // and the grocery stays picked up only when the pack count is the same.
            let wasPickedUp = shoppingPickup(line, product, packPrice: previous, checks: data.checks).isPickedUp
            updated.checks.removeValue(forKey: oldKey)
            for earlier in checkFamily(line, product, packPrice: previous, in: data.checks).keys {
                updated.checks.removeValue(forKey: earlier)
            }
            let catalogPacks = product.packageKnown ? line.packages : nil
            let oldPacks = previous?.packs ?? catalogPacks
            let newPacks = price?.packs ?? catalogPacks
            updated.checks[newKey] = wasPickedUp && oldPacks == newPacks ? true : nil
        }
        try commitPersistedChange(updated)
    }

    private func shoppingPlanForPackPrice(_ line: BasketLine, createdAt: String) throws -> (PlanState, BasketLine) {
        guard let plan = data.plan, plan.createdAt == createdAt, !planIsStale, pantryErrors.isEmpty,
              let currentLine = currentBasket?.purchaseLines.first(where: {
                  $0.ingredientId == line.ingredientId && $0.unit == line.unit && $0.toBuy == line.toBuy
              }) else {
            throw ValidationError("Your shopping list changed. Reopen this item from the current list.")
        }
        return (plan, currentLine)
    }

    func setStoreLabel(_ text: String) throws {
        let s = try cleanLabel(text)
        mutate { $0.settings.store = s.isEmpty ? defaultStoreLabel : s }
    }

    // MARK: Weeks

    @discardableResult
    func saveWeek(named name: String) throws -> SavedWeek {
        guard let p = data.plan else { throw ValidationError("Make a plan first.", field: "week") }
        let clean = try cleanLabel(name, field: "Week name", max: 80)
        if clean.isEmpty { throw ValidationError("Give this week a name.", field: "name") }
        let packPrices = p.packPrices.flatMap { prices in
            currentBasket.map { ShoppingPackEstimate(lines: $0.purchaseLines, prices: prices).prices }
        }
        // A saved week is a snapshot of the list as it stands, so it records each picked-up grocery
        // under the mark for its current packs, not marks left from before a swap.
        var dinnerChecks = data.checks.filter { !$0.key.hasPrefix(ExtraGrocery.checkKeyPrefix) }
        if let basket = currentBasket {
            let catalog = priceCatalog
            dinnerChecks = [:]
            for line in basket.purchaseLines {
                let product = product(line.ingredientId, in: catalog)
                let price = packPrices?[line.ingredientId]
                if shoppingPickup(line, product, packPrice: price, checks: data.checks).isPickedUp {
                    dinnerChecks[shoppingCheckKey(line, product, packPrice: price)] = true
                }
            }
        }
        let week = try makeWeek(id: UUID().uuidString, name: clean, savedAt: isoNow(), priceMode: data.settings.priceMode,
                                priceCatalog: priceCatalog, slots: p.slots, people: p.people,
                                budgetCents: data.settings.budgetCents, pantry: data.pantry, checks: dinnerChecks,
                                packPrices: packPrices)
        let next = try addWeek(data, week)
        try commitPersistedChange(next)
        return week
    }

    func deleteWeek(_ id: String) { mutate { $0.weeks.removeAll { $0.id == id } } }

    /// A saved week contains scaled snapshots, so only current base recipes can be reused directly.
    /// A missing, excluded or AI-adapted dinner needs an explicit replacement.
    func previewSavedPlan(_ weekID: String, people: Int? = nil, replacements: [Int: String] = [:],
                          pantryReview: PantryReview = PantryReview()) throws -> SavedPlanPreview {
        guard let week = data.weeks.first(where: { $0.id == weekID }) else {
            throw ValidationError("This saved week is no longer available.", field: "week")
        }
        guard pantryErrors.isEmpty else {
            throw ValidationError("Fix the invalid amounts in Pantry before reusing this plan.", field: "pantry")
        }
        let budget = try parseMoneyToCents(budgetText, field: "Dinner budget")
        let slots = try week.catalog.recipes.enumerated().map { index, recipe -> String in
            let id = replacements[index] ?? recipe.baseRecipeId ?? ""
            guard allowedIds.contains(id) else {
                throw ValidationError("Choose a replacement for dinner \(index + 1).", field: "week")
            }
            return id
        }
        let household = people ?? data.settings.people
        let basket = try basketForSlots(priceCatalog, slots: slots, people: household, budgetCents: budget,
                                        pantry: pantryReview.adjustedPantry(data.pantry))
        return SavedPlanPreview(weekID: weekID, slots: slots, people: household, mode: data.settings.priceMode, basket: basket)
    }

    func useSavedPlan(_ reviewed: SavedPlanPreview, people: Int? = nil, replacements: [Int: String] = [:],
                      pantryReview: PantryReview? = nil) throws {
        let latest = try previewSavedPlan(reviewed.weekID, people: people, replacements: replacements,
                                          pantryReview: pantryReview ?? PantryReview())
        guard latest == reviewed else {
            throw ValidationError("Your inputs changed. Review the updated plan before using it.", field: "week")
        }
        var updated = data
        if let pantryReview {
            updated.pantry = try pantryAfterReview(pantryReview, for: latest.basket)
        }
        updated.settings.people = latest.people
        updated.settings.dinners = latest.slots.count
        updated.settings.budgetCents = latest.basket.budget.budgetCents
        updated.plan = PlanState(slots: latest.slots, people: latest.people, auto: false, createdAt: isoNow(), past: [])
        updated.clearDinnerChecks()
        updated.aiRecipes = []
        let pantryChanged = updated.pantry != data.pantry
        try commitPersistedChange(updated)
        if pantryChanged { resetPantryText() }
        endAIDraft(as: .idle)
        dismissListNotice()
        budgetText = AppModel.centsText(data.settings.budgetCents)
        budgetError = nil
        planError = nil
        planNeedsPantryFix = false
        swapError = nil
        lastRun = nil
    }

    // MARK: Backup

    func exportBackup() throws -> Data { try encodeData(data, pretty: true) }

    /// Replaces data only if the whole backup is valid.
    func importBackup(_ bytes: Data) throws {
        let next = try PantryPlan.importBackup(bytes, catalog: sample)
        try commitPersistedChange(next)
        afterReplace()
    }

    func eraseAll() {
        orderHistory.setProvider(nil)
        mutate { $0 = defaultData() }
        afterReplace()
    }

    private func afterReplace() {
        lastRun = nil
        dismissListNotice()
        budgetText = AppModel.centsText(data.settings.budgetCents)
        budgetError = nil
        planError = nil
        planNeedsPantryFix = false
        swapError = nil
        resetPantryText()
    }
}
