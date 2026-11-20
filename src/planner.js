// Automatic dinner planner: deterministic exhaustive search over recipe multisets.
// 7 recipes x 7 dinners = C(13,7) = 1716 candidates, each priced as a true
// aggregate whole-package basket after pantry. No AI, no network.
import { computeBasket, indexCatalog, ValidationError } from './engine.js';
import { DINNER_LIMITS, expandSlotsUnchecked, orderSlots, basketForSlots } from './meals.js';

/** Yields non-decreasing index arrays of length k over 0..n-1 (combinations with repetition). */
export function* multisetIndices(n, k) {
  if (n < 1 || k < 1) return;
  const idx = new Array(k).fill(0);
  for (;;) {
    yield idx.slice();
    let p = k - 1;
    while (p >= 0 && idx[p] === n - 1) p--;
    if (p < 0) return;
    idx[p]++;
    for (let j = p + 1; j < k; j++) idx[j] = idx[p];
  }
}

const lexCompare = (a, b) => {
  for (let i = 0; i < Math.min(a.length, b.length); i++) if (a[i] !== b[i]) return a[i] - b[i];
  return a.length - b.length;
};

// Ranking rules (negative = a is better).
export const rank = {
  // Fully priced and within budget: most variety, then lowest cost.
  within: (a, b) => (b.variety - a.variety) || (a.cost - b.cost) || lexCompare(a.idx, b.idx),
  // Fully priced but over budget: lowest cost (smallest overrun), then variety.
  over: (a, b) => (a.cost - b.cost) || (b.variety - a.variety) || lexCompare(a.idx, b.idx),
  // No fully priced plan exists: fewest unpriced items, then variety, then known cost.
  unknown: (a, b) => (a.missing - b.missing) || (b.variety - a.variety) || (a.cost - b.cost) || lexCompare(a.idx, b.idx),
};

function assertInt(v, field, min, max) {
  if (typeof v !== 'number' || !Number.isInteger(v) || v < min || v > max) {
    throw new ValidationError(`${field} must be a whole number from ${min} to ${max}.`, field);
  }
}

/**
 * Plan dinners automatically. Never drops dinners and never treats an unknown price as $0.
 * opts = { people, dinners, budgetCents, pantry, allowedRecipeIds? }
 * Returns { status: 'within'|'over'|'unknown'|'no_recipes', slots, basket, evaluated, pricedCandidates, overByCents }
 */
export function planDinners(catalog, opts) {
  const { recipes } = indexCatalog(catalog);
  const { people, dinners, budgetCents, pantry = {} } = opts ?? {};
  assertInt(people, 'People', DINNER_LIMITS.minPeople, DINNER_LIMITS.maxPeople);
  assertInt(dinners, 'Dinners', DINNER_LIMITS.minDinners, DINNER_LIMITS.maxDinners);
  assertInt(budgetCents, 'Budget', 0, 99_999_999);

  let allowed = catalog.recipes;
  if (opts.allowedRecipeIds !== undefined) {
    if (!Array.isArray(opts.allowedRecipeIds)) throw new ValidationError('allowedRecipeIds must be a list.', 'allowed');
    for (const id of opts.allowedRecipeIds) if (!recipes.has(id)) throw new ValidationError(`Unknown recipe ${id}.`, 'allowed');
    const set = new Set(opts.allowedRecipeIds);
    allowed = catalog.recipes.filter((r) => set.has(r.id));
  }
  if (allowed.length === 0) {
    return { status: 'no_recipes', slots: [], basket: null, evaluated: 0, pricedCandidates: 0, overByCents: null };
  }

  let bestWithin = null; let bestOver = null; let bestUnknown = null; let evaluated = 0; let priced = 0;
  for (const idx of multisetIndices(allowed.length, dinners)) {
    const ids = idx.map((i) => allowed[i].id);
    const { catalog: c, recipeIds } = expandSlotsUnchecked(catalog, recipes, ids, people);
    const b = computeBasket(c, { adults: people, mealsPerPerson: dinners, budgetCents, pantry, recipeIds });
    evaluated++;
    const cand = {
      idx, ids, variety: new Set(ids).size,
      cost: b.totals.knownSubtotalCents, missing: b.totals.missingPriceCount,
    };
    if (cand.missing === 0) {
      priced++;
      if (cand.cost <= budgetCents) { if (!bestWithin || rank.within(cand, bestWithin) < 0) bestWithin = cand; }
      else if (!bestOver || rank.over(cand, bestOver) < 0) bestOver = cand;
    } else if (!bestUnknown || rank.unknown(cand, bestUnknown) < 0) bestUnknown = cand;
  }

  const chosen = bestWithin ?? bestOver ?? bestUnknown;
  const status = bestWithin ? 'within' : bestOver ? 'over' : 'unknown';
  const slots = orderSlots(chosen.ids);
  const basket = basketForSlots(catalog, { slots, people, budgetCents, pantry });
  return {
    status,
    slots,
    basket,
    evaluated,
    pricedCandidates: priced,
    overByCents: status === 'over' ? basket.budget.overByCents : null,
  };
}
