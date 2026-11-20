// Automatic dinner planner (port of src/planner.js): deterministic exhaustive search
// over recipe multisets. 7 recipes x 7 dinners = C(13,7) = 1716 candidates, each priced
// as a true aggregate whole-package basket after pantry. No AI, no network.
import Foundation

enum PlanStatus: String, Equatable { case within, over, unknown, noRecipes }

struct PlanResult: Equatable {
    let status: PlanStatus
    let slots: [String]
    let basket: Basket?
    let evaluated: Int
    let pricedCandidates: Int
    let overByCents: Int?
}

/// Calls `body` with every non-decreasing index array of length k over 0..<n.
func forEachMultiset(n: Int, k: Int, _ body: ([Int]) throws -> Void) rethrows {
    guard n >= 1, k >= 1 else { return }
    var idx = [Int](repeating: 0, count: k)
    while true {
        try body(idx)
        var p = k - 1
        while p >= 0 && idx[p] == n - 1 { p -= 1 }
        if p < 0 { return }
        idx[p] += 1
        for j in (p + 1)..<k { idx[j] = idx[p] }
    }
}

struct Candidate {
    let idx: [Int]
    let ids: [String]
    let variety: Int
    let cost: Int
    let missing: Int
}

private func lexLess(_ a: [Int], _ b: [Int]) -> Bool {
    for (x, y) in zip(a, b) where x != y { return x < y }
    return a.count < b.count
}

/// Ranking rules: true when a is strictly better than b.
enum Rank {
    /// Fully priced and within budget: most variety, then lowest cost.
    static func within(_ a: Candidate, _ b: Candidate) -> Bool {
        if a.variety != b.variety { return a.variety > b.variety }
        if a.cost != b.cost { return a.cost < b.cost }
        return lexLess(a.idx, b.idx)
    }
    /// Fully priced but over budget: lowest cost (smallest overrun), then variety.
    static func over(_ a: Candidate, _ b: Candidate) -> Bool {
        if a.cost != b.cost { return a.cost < b.cost }
        if a.variety != b.variety { return a.variety > b.variety }
        return lexLess(a.idx, b.idx)
    }
    /// No fully priced plan exists: fewest unpriced items, then variety, then known cost.
    static func unknown(_ a: Candidate, _ b: Candidate) -> Bool {
        if a.missing != b.missing { return a.missing < b.missing }
        if a.variety != b.variety { return a.variety > b.variety }
        if a.cost != b.cost { return a.cost < b.cost }
        return lexLess(a.idx, b.idx)
    }
}

/// Plans from reviewed candidates only, within the bound that keeps the exhaustive search small.
/// Results describe these candidates alone, never recipes that weren't searched.
func planFromShortlist(_ catalog: Catalog, shortlist: [String], people: Int, dinners: Int, budgetCents: Int,
                       pantry: [String: Int] = [:]) throws -> PlanResult {
    if shortlist.count > DraftLimits.maxCandidates {
        throw ValidationError("At most \(DraftLimits.maxCandidates) candidates can be searched.", field: "shortlist")
    }
    return try planDinners(catalog, people: people, dinners: dinners, budgetCents: budgetCents, pantry: pantry, allowedRecipeIds: shortlist)
}

/// Never drops dinners and never treats an unknown price as $0.
func planDinners(_ catalog: Catalog, people: Int, dinners: Int, budgetCents: Int,
                 pantry: [String: Int] = [:], allowedRecipeIds: [String]? = nil) throws -> PlanResult {
    let index = try indexCatalog(catalog)
    func check(_ v: Int, _ f: String, _ lo: Int, _ hi: Int) throws {
        if v < lo || v > hi { throw ValidationError("\(f) must be a whole number from \(lo) to \(hi).", field: f) }
    }
    try check(people, "People", DinnerLimits.minPeople, DinnerLimits.maxPeople)
    try check(dinners, "Dinners", DinnerLimits.minDinners, DinnerLimits.maxDinners)
    try check(budgetCents, "Budget", 0, Limits.maxCents)

    var allowed = catalog.recipes
    if let ids = allowedRecipeIds {
        for id in ids where index.recipes[id] == nil { throw ValidationError("Unknown recipe \(id).", field: "allowed") }
        let set = Set(ids)
        allowed = catalog.recipes.filter { set.contains($0.id) }
    }
    if allowed.isEmpty {
        return PlanResult(status: .noRecipes, slots: [], basket: nil, evaluated: 0, pricedCandidates: 0, overByCents: nil)
    }

    var bestWithin: Candidate?, bestOver: Candidate?, bestUnknown: Candidate?
    var evaluated = 0, priced = 0
    try forEachMultiset(n: allowed.count, k: dinners) { idx in
        let ids = idx.map { allowed[$0].id }
        let (c, recipeIds) = expandSlotsUnchecked(catalog, index.recipes, ids, people: people)
        let b = try computeBasket(c, BasketInput(adults: people, mealsPerPerson: dinners, budgetCents: budgetCents, pantry: pantry, recipeIds: recipeIds))
        evaluated += 1
        let cand = Candidate(idx: idx, ids: ids, variety: Set(ids).count, cost: b.totals.knownSubtotalCents, missing: b.totals.missingPriceCount)
        if cand.missing == 0 {
            priced += 1
            if cand.cost <= budgetCents {
                if bestWithin == nil || Rank.within(cand, bestWithin!) { bestWithin = cand }
            } else if bestOver == nil || Rank.over(cand, bestOver!) {
                bestOver = cand
            }
        } else if bestUnknown == nil || Rank.unknown(cand, bestUnknown!) {
            bestUnknown = cand
        }
    }

    let chosen = (bestWithin ?? bestOver ?? bestUnknown)!
    let status: PlanStatus = bestWithin != nil ? .within : (bestOver != nil ? .over : .unknown)
    let slots = orderSlots(chosen.ids)
    let basket = try basketForSlots(catalog, slots: slots, people: people, budgetCents: budgetCents, pantry: pantry)
    return PlanResult(status: status, slots: slots, basket: basket, evaluated: evaluated, pricedCandidates: priced,
                      overByCents: status == .over ? basket.budget.overByCents : nil)
}
