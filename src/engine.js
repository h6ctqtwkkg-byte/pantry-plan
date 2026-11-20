// Pure basket calculation engine. No DOM, no storage, no network, no AI.
//
// Conventions
// - Money is always integer cents.
// - Quantities are always integer base units: grams (g), millilitres (ml) or items (count).
// - Invalid input throws ValidationError. Nothing is silently truncated or clamped.

export const UNITS = Object.freeze(['g', 'ml', 'count']);

const MAX_QTY = 10_000_000; // generous ceiling to catch typos and overflow
const MAX_CENTS = 99_999_999; // $999,999.99
const SHAREABLE_COUNTS = new Set(['black-beans', 'kidney-beans', 'diced-tomatoes', 'onion', 'chili-seasoning']);

export class ValidationError extends Error {
  constructor(message, field) {
    super(message);
    this.name = 'ValidationError';
    this.field = field;
  }
}

// ---------- primitive validators ----------

function assertWholeNumber(value, field, { min = 0, max = MAX_QTY } = {}) {
  if (typeof value !== 'number' || !Number.isFinite(value)) {
    throw new ValidationError(`${field} must be a finite number.`, field);
  }
  if (!Number.isInteger(value)) {
    throw new ValidationError(`${field} must be a whole number (got ${value}); it is not rounded for you.`, field);
  }
  if (value < min) throw new ValidationError(`${field} must be at least ${min}.`, field);
  if (value > max) throw new ValidationError(`${field} must be at most ${max}.`, field);
  return value;
}

function assertCents(value, field) {
  return assertWholeNumber(value, field, { min: 0, max: MAX_CENTS });
}

// ---------- text parsing (for UI input) ----------

/**
 * Parse a user-typed money string into integer cents.
 * Accepts "85", "85.5", "85.50", "$85.50". Rejects negatives, more than two
 * decimals, exponents, commas and anything else rather than guessing.
 */
export function parseMoneyToCents(input, field = 'Amount') {
  if (typeof input !== 'string') {
    throw new ValidationError(`${field}: enter an amount like 85 or 85.50.`, field);
  }
  const s = input.trim().replace(/^\$/, '');
  if (s === '') throw new ValidationError(`${field} is required.`, field);
  if (!/^\d{1,6}(\.\d{1,2})?$/.test(s)) {
    if (/^\d+\.\d{3,}$/.test(s)) {
      throw new ValidationError(`${field}: use at most two decimal places (cents).`, field);
    }
    throw new ValidationError(`${field}: enter a positive amount like 85 or 85.50 (no commas, signs or letters).`, field);
  }
  const [whole, frac = ''] = s.split('.');
  return Number(whole) * 100 + Number(frac.padEnd(2, '0'));
}

/**
 * Parse a user-typed whole-number quantity. Decimals are rejected, not truncated.
 */
export function parseWholeQuantity(input, field = 'Quantity', { min = 0, max = MAX_QTY } = {}) {
  if (typeof input !== 'string') {
    throw new ValidationError(`${field}: enter a whole number.`, field);
  }
  const s = input.trim();
  if (s === '') throw new ValidationError(`${field} is required.`, field);
  if (/^-/.test(s)) throw new ValidationError(`${field} cannot be negative.`, field);
  if (/^\d+\.\d*$/.test(s) || /^\.\d+$/.test(s)) {
    throw new ValidationError(`${field}: whole numbers only — decimals are not rounded for you.`, field);
  }
  if (!/^\d{1,8}$/.test(s)) throw new ValidationError(`${field}: enter digits only.`, field);
  return assertWholeNumber(Number(s), field, { min, max });
}

export function formatCents(cents) {
  assertWholeNumber(Math.abs(cents), 'cents', { min: 0, max: Number.MAX_SAFE_INTEGER });
  const sign = cents < 0 ? '-' : '';
  const abs = Math.abs(cents);
  return `${sign}$${Math.floor(abs / 100)}.${String(abs % 100).padStart(2, '0')}`;
}

// ---------- catalog ----------

/**
 * Validate a catalog and build lookup maps. Throws on any malformed record.
 * catalog = { ingredients: [{ id, name, unit, product: { name, packageQty, priceCents|null } }],
 *             recipes: [{ id, name, servings, ingredients: [{ ingredientId, qty }] }] }
 */
export function indexCatalog(catalog) {
  if (!catalog || !Array.isArray(catalog.ingredients) || !Array.isArray(catalog.recipes)) {
    throw new ValidationError('Catalog must have ingredients and recipes arrays.', 'catalog');
  }
  const ingredients = new Map();
  for (const ing of catalog.ingredients) {
    const f = `ingredient ${ing?.id ?? '?'}`;
    if (typeof ing?.id !== 'string' || ing.id === '') throw new ValidationError(`${f}: missing id.`, f);
    if (ingredients.has(ing.id)) throw new ValidationError(`${f}: duplicate id.`, f);
    if (!UNITS.includes(ing.unit)) throw new ValidationError(`${f}: unit must be one of ${UNITS.join(', ')}.`, f);
    const p = ing.product;
    if (!p || typeof p !== 'object') throw new ValidationError(`${f}: missing product.`, f);
    assertWholeNumber(p.packageQty, `${f} package size`, { min: 1 });
    if (p.priceCents !== null) assertCents(p.priceCents, `${f} price`);
    ingredients.set(ing.id, ing);
  }
  const recipes = new Map();
  for (const r of catalog.recipes) {
    const f = `recipe ${r?.id ?? '?'}`;
    if (typeof r?.id !== 'string' || r.id === '') throw new ValidationError(`${f}: missing id.`, f);
    if (recipes.has(r.id)) throw new ValidationError(`${f}: duplicate id.`, f);
    assertWholeNumber(r.servings, `${f} servings`, { min: 1, max: 100 });
    if (!Array.isArray(r.ingredients) || r.ingredients.length === 0) {
      throw new ValidationError(`${f}: needs at least one ingredient.`, f);
    }
    const seen = new Set();
    for (const ri of r.ingredients) {
      if (!ingredients.has(ri.ingredientId)) {
        throw new ValidationError(`${f}: unknown ingredient ${ri.ingredientId}.`, f);
      }
      if (seen.has(ri.ingredientId)) throw new ValidationError(`${f}: ingredient ${ri.ingredientId} listed twice.`, f);
      seen.add(ri.ingredientId);
      assertWholeNumber(ri.qty, `${f} ${ri.ingredientId} quantity`, { min: 1 });
      if (ri.partialUnit !== undefined) {
        const { numerator, denominator } = ri.partialUnit ?? {};
        if (!Number.isInteger(r.dinner) || ingredients.get(ri.ingredientId).unit !== 'count'
            || !SHAREABLE_COUNTS.has(ri.ingredientId) || !Number.isInteger(denominator) || denominator > 100
            || !Number.isInteger(numerator) || numerator <= 0 || numerator >= denominator) {
          throw new ValidationError(`${f}: invalid partial unit for ${ri.ingredientId}.`, f);
        }
      }
    }
    recipes.set(r.id, r);
  }
  return { ingredients, recipes };
}

// ---------- basket ----------

/** Round-half-up of (a * b / c) for non-negative integers, without floating point. */
function mulDivRoundHalfUp(a, b, c) {
  const num = BigInt(a) * BigInt(b) * 2n + BigInt(c);
  return Number(num / (2n * BigInt(c)));
}

/**
 * Build the basket.
 * input = {
 *   adults: integer >= 1,
 *   mealsPerPerson: integer >= 1   (the user's selected goal, not a nutrition claim),
 *   budgetCents: integer >= 0,
 *   pantry: { [ingredientId]: integer >= 0 } in base units,
 *   recipeIds: string[] (unique)
 * }
 */
export function computeBasket(catalog, input) {
  const { ingredients, recipes } = indexCatalog(catalog);
  if (!input || typeof input !== 'object') throw new ValidationError('Input is required.', 'input');

  const adults = assertWholeNumber(input.adults, 'Adults', { min: 1, max: 20 });
  const mealsPerPerson = assertWholeNumber(input.mealsPerPerson, 'Meals per person', { min: 1, max: 42 });
  const budgetCents = assertCents(input.budgetCents, 'Budget');

  const pantry = input.pantry ?? {};
  if (typeof pantry !== 'object' || Array.isArray(pantry)) throw new ValidationError('Pantry must be an object.', 'pantry');
  for (const [id, qty] of Object.entries(pantry)) {
    if (!ingredients.has(id)) throw new ValidationError(`Pantry: unknown ingredient ${id}.`, 'pantry');
    assertWholeNumber(qty, `Pantry ${ingredients.get(id).name}`);
  }

  if (!Array.isArray(input.recipeIds)) throw new ValidationError('recipeIds must be an array.', 'recipeIds');
  const seenRecipes = new Set();
  for (const id of input.recipeIds) {
    if (!recipes.has(id)) throw new ValidationError(`Unknown recipe ${id}.`, 'recipeIds');
    if (seenRecipes.has(id)) throw new ValidationError(`Recipe ${id} selected twice.`, 'recipeIds');
    seenRecipes.add(id);
  }

  // 1. Aggregate needs across ALL selected recipes first (shared ingredients combined).
  const needs = new Map();
  const partials = new Map();
  for (const id of input.recipeIds) {
    for (const { ingredientId, qty, partialUnit } of recipes.get(id).ingredients) {
      needs.set(ingredientId, (needs.get(ingredientId) ?? 0) + qty);
      if (partialUnit) {
        // Native snapshots carry at most seven partials with denominators up to 100.
        if (input.recipeIds.length > 7) {
          throw new ValidationError('Partial units require a dinner plan of up to seven dinners.', 'recipeIds');
        }
        const sum = partials.get(ingredientId) ?? { numerator: 0, denominator: 1 };
        needs.set(ingredientId, needs.get(ingredientId) - 1);
        partials.set(ingredientId, {
          numerator: sum.numerator * partialUnit.denominator + partialUnit.numerator * sum.denominator,
          denominator: sum.denominator * partialUnit.denominator,
        });
      }
    }
  }
  for (const [id, { numerator, denominator }] of partials) {
    const remainder = numerator % denominator;
    const rounded = (numerator - remainder) / denominator + Number(remainder > 0);
    needs.set(id, needs.get(id) + rounded);
  }

  // 2. Subtract pantry once per ingredient, then 3. round up to whole packages.
  const lines = [];
  for (const [ingredientId, needed] of needs) {
    const ing = ingredients.get(ingredientId);
    const { packageQty, priceCents } = ing.product;
    const pantryAvailable = pantry[ingredientId] ?? 0;
    const pantryUsed = Math.min(pantryAvailable, needed);
    const toBuy = needed - pantryUsed;
    const packages = toBuy === 0 ? 0 : Math.ceil(toBuy / packageQty);
    const purchasedQty = packages * packageQty;
    const purchasedLeftover = purchasedQty - toBuy;

    let priceStatus;
    let lineTotalCents = null;
    let purchasedCostUsedCents = null;
    let purchasedValueLeftCents = null;
    if (packages === 0) {
      priceStatus = 'not_buying';
      lineTotalCents = 0;
      purchasedCostUsedCents = 0;
      purchasedValueLeftCents = 0;
    } else if (priceCents === null) {
      priceStatus = 'missing';
    } else {
      priceStatus = 'known';
      lineTotalCents = packages * priceCents;
      // Only NEW purchases are valued. Pantry stock has unknown historical cost.
      purchasedCostUsedCents = mulDivRoundHalfUp(lineTotalCents, toBuy, purchasedQty);
      purchasedValueLeftCents = lineTotalCents - purchasedCostUsedCents; // sums exactly to line total
    }

    lines.push({
      ingredientId,
      name: ing.name,
      unit: ing.unit,
      productName: ing.product.name,
      packageLabel: ing.product.label ?? `${packageQty} ${ing.unit}`,
      needed,
      pantryAvailable,
      pantryUsed,
      pantryRemaining: pantryAvailable - pantryUsed,
      toBuy,
      packageQty,
      packages,
      purchasedQty,
      purchasedLeftover,
      unitPriceCents: priceCents,
      priceStatus,
      lineTotalCents,
      purchasedCostUsedCents,
      purchasedValueLeftCents,
    });
  }
  lines.sort((a, b) => a.name.localeCompare(b.name) || a.ingredientId.localeCompare(b.ingredientId));

  const purchaseLines = lines.filter((l) => l.packages > 0);
  const knownLines = purchaseLines.filter((l) => l.priceStatus === 'known');
  const missingLines = purchaseLines.filter((l) => l.priceStatus === 'missing');
  const sum = (arr, key) => arr.reduce((acc, l) => acc + l[key], 0);

  const knownSubtotalCents = sum(knownLines, 'lineTotalCents');
  const totals = {
    knownSubtotalCents,
    missingPriceCount: missingLines.length,
    missingPriceIngredients: missingLines.map((l) => l.name),
    subtotalCents: missingLines.length === 0 ? knownSubtotalCents : null,
    purchasedCostUsedCents: sum(knownLines, 'purchasedCostUsedCents'),
    purchasedValueLeftCents: sum(knownLines, 'purchasedValueLeftCents'),
  };

  // Budget verdict. A missing price can never be treated as $0.
  let budget;
  if (missingLines.length === 0) {
    budget = knownSubtotalCents <= budgetCents
      ? { status: 'within', budgetCents, remainingCents: budgetCents - knownSubtotalCents, overByCents: 0 }
      : { status: 'over', budgetCents, remainingCents: 0, overByCents: knownSubtotalCents - budgetCents };
  } else if (knownSubtotalCents > budgetCents) {
    budget = { status: 'over_at_least', budgetCents, remainingCents: 0, overByCents: knownSubtotalCents - budgetCents };
  } else {
    budget = { status: 'unknown', budgetCents, remainingCents: null, overByCents: null };
  }

  // Coverage against the user's own selected goal. Serving counts only.
  const goalServings = adults * mealsPerPerson;
  const plannedServings = input.recipeIds.reduce((acc, id) => acc + recipes.get(id).servings, 0);
  const coverage = {
    goalServings,
    plannedServings,
    shortfallServings: Math.max(0, goalServings - plannedServings),
    meetsSelectedGoal: plannedServings >= goalServings,
  };

  return {
    meals: input.recipeIds.map((id) => ({ id, name: recipes.get(id).name, servings: recipes.get(id).servings })),
    lines,
    purchaseLines,
    pantryUsage: lines.filter((l) => l.pantryUsed > 0).map((l) => ({
      ingredientId: l.ingredientId, name: l.name, unit: l.unit, used: l.pantryUsed, remaining: l.pantryRemaining,
    })),
    leftovers: purchaseLines.filter((l) => l.purchasedLeftover > 0).map((l) => ({
      ingredientId: l.ingredientId, name: l.name, unit: l.unit, qty: l.purchasedLeftover,
    })),
    totals,
    budget,
    coverage,
  };
}
