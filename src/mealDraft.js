// Meal draft contract v1: what a model may propose, and the rules every proposal must pass.
// Same rules and error codes as ios/PantryPlan/Core/MealDraft.swift; both are checked against
// contracts/vectors/meal-draft.v1.json. A model selects or adapts allowed recipes. It never
// supplies prices, products or totals: ordinary code owns the basket.

export const MEAL_DRAFT_VERSION = 1;
export const DRAFT_LIMITS = Object.freeze({
  maxCandidates: 8, // C(14,7) = 3432 plans at most for 7 dinners
  maxTextChars: 240,
  maxRequestChars: 500,
  maxExclusions: 20,
  maxRecipeIngredients: 20,
  maxCatalogIngredients: 60,
  maxPantryQty: 10_000_000,
  maxQty: 20000,
  minServings: 1,
  maxServings: 12,
});

export class DraftError extends Error {
  constructor(code, message) {
    super(message);
    this.name = 'DraftError';
    this.code = code;
  }
}

const fail = (code, message) => { throw new DraftError(code, message); };
const isObj = (v) => v !== null && typeof v === 'object' && !Array.isArray(v);

const FORBIDDEN_KEY = /price|cost|total|cents|dollar|sku|upc|gtin|offer|product|budget|store|retailer|url|link|nutrition|calorie|protein|allergen/i;
const MONEY_TEXT = /[$€£]\s*\d|\b\d+(\.\d+)?\s*(cents|dollars|usd)\b/i;
const CLAIM_TEXT = /\b(allergen[- ]?free|allergy[- ]?safe|safe for|gluten[- ]?free|nut[- ]?free|dairy[- ]?free|healthy|healthier|nutritious|guaranteed|cheapest|low[- ]?calorie|calories?)\b/i;
const ID = /^[a-z0-9-]{1,64}$/;
const isId = (v) => typeof v === 'string' && ID.test(v);
const hasDuplicates = (ids) => new Set(ids).size !== ids.length;
const hasExactKeys = (o, keys) => isObj(o) && Object.keys(o).length === keys.length && keys.every((k) => Object.hasOwn(o, k));

function scanForbiddenKeys(v, path) {
  if (Array.isArray(v)) { v.forEach((x, i) => scanForbiddenKeys(x, `${path}[${i}]`)); return; }
  if (!isObj(v)) return;
  for (const [k, x] of Object.entries(v)) {
    if (FORBIDDEN_KEY.test(k)) fail('forbidden_field', `${path}.${k} is not allowed in a meal draft`);
    scanForbiddenKeys(x, `${path}.${k}`);
  }
}

function onlyKeys(o, allowed, path) {
  for (const k of Object.keys(o)) if (!allowed.includes(k)) fail('invalid_schema', `${path}.${k} is not part of the contract`);
  for (const k of allowed) if (!(k in o)) fail('invalid_schema', `${path}.${k} is required`);
}

function checkText(v, path, max = DRAFT_LIMITS.maxTextChars) {
  if (typeof v !== 'string' || v.trim() === '' || v.length > max) fail('invalid_schema', `${path} must be text up to ${max} characters`);
  for (let i = 0; i < v.length; i++) {
    const c = v.charCodeAt(i);
    if (c < 0x20 || c === 0x7f) fail('invalid_schema', `${path} has control characters`);
  }
  if (MONEY_TEXT.test(v)) fail('forbidden_field', `${path} must not state money amounts`);
  if (CLAIM_TEXT.test(v)) fail('forbidden_claim', `${path} makes a claim the app can't support`);
  return v.trim();
}

/**
 * ctx = { recipes: [{id, name, servings, ingredients: [{ingredientId, qty}]}],
 *         ingredients: [{id, name, unit}], excludedIngredientIds: [id] }
 * Returns the normalized draft or throws DraftError. Rejects the whole draft: never repairs it.
 */
export function validateMealDraft(raw, ctx) {
  let d = raw;
  if (typeof raw === 'string') {
    try { d = JSON.parse(raw); } catch { fail('invalid_json', 'The draft is not valid JSON'); }
  }
  if (!isObj(d)) fail('invalid_schema', 'The draft must be an object');
  scanForbiddenKeys(d, 'draft');
  if (!('schemaVersion' in d)) fail('invalid_schema', 'draft.schemaVersion is required');
  if (d.schemaVersion !== MEAL_DRAFT_VERSION) fail('unsupported_version', `Unsupported draft version ${d.schemaVersion}`);
  onlyKeys(d, ['schemaVersion', 'interpretation', 'excludedIngredientIds', 'candidates'], 'draft');
  const interpretation = checkText(d.interpretation, 'draft.interpretation');

  if (hasDuplicates(ctx.ingredients.map((i) => i.id)) || hasDuplicates(ctx.recipes.map((r) => r.id))) {
    fail('invalid_context', 'The allowed recipes or ingredients contain duplicate ids');
  }
  const units = new Map(ctx.ingredients.map((i) => [i.id, i.unit]));
  const recipes = new Map(ctx.recipes.map((r) => [r.id, r]));

  if (!Array.isArray(d.excludedIngredientIds) || d.excludedIngredientIds.length > DRAFT_LIMITS.maxExclusions) {
    fail('invalid_schema', 'draft.excludedIngredientIds must be a short list');
  }
  for (const id of d.excludedIngredientIds) {
    if (typeof id !== 'string') fail('invalid_schema', 'Excluded ingredient ids must be text');
    if (!units.has(id)) fail('unknown_ingredient', `Unknown ingredient ${id}`);
  }
  const excluded = new Set([...(ctx.excludedIngredientIds ?? []), ...d.excludedIngredientIds]);

  if (!Array.isArray(d.candidates)) fail('invalid_schema', 'draft.candidates must be a list');
  if (d.candidates.length === 0) fail('no_candidates', 'The draft has no candidates');
  if (d.candidates.length > DRAFT_LIMITS.maxCandidates) fail('too_many_candidates', `At most ${DRAFT_LIMITS.maxCandidates} candidates`);

  const seen = new Set();
  const candidates = d.candidates.map((c, i) => {
    const path = `draft.candidates[${i}]`;
    if (!isObj(c)) fail('invalid_schema', `${path} must be an object`);
    onlyKeys(c, ['recipeId', 'reason', 'adaptation'], path);
    if (typeof c.recipeId !== 'string') fail('invalid_schema', `${path}.recipeId must be text`);
    const base = recipes.get(c.recipeId);
    if (!base) fail('unknown_recipe', `Unknown or disallowed recipe ${c.recipeId}`);
    if (seen.has(c.recipeId)) fail('duplicate', `Recipe ${c.recipeId} proposed twice`);
    seen.add(c.recipeId);
    const reason = checkText(c.reason, `${path}.reason`);

    let servings = base.servings;
    let ingredients = base.ingredients.map((x) => ({ ingredientId: x.ingredientId, qty: x.qty }));
    let adapted = false;
    if (c.adaptation !== null) {
      const a = c.adaptation;
      if (!isObj(a)) fail('invalid_schema', `${path}.adaptation must be an object or null`);
      onlyKeys(a, ['servings', 'ingredients'], `${path}.adaptation`);
      if (!Number.isInteger(a.servings) || a.servings < DRAFT_LIMITS.minServings || a.servings > DRAFT_LIMITS.maxServings) {
        fail('bad_servings', `${path}: servings must be ${DRAFT_LIMITS.minServings} to ${DRAFT_LIMITS.maxServings}`);
      }
      if (!Array.isArray(a.ingredients) || a.ingredients.length === 0 || a.ingredients.length > DRAFT_LIMITS.maxRecipeIngredients) {
        fail('invalid_schema', `${path}: adaptation needs 1 to ${DRAFT_LIMITS.maxRecipeIngredients} ingredients`);
      }
      const used = new Set();
      ingredients = a.ingredients.map((x, j) => {
        const p = `${path}.adaptation.ingredients[${j}]`;
        if (!isObj(x)) fail('invalid_schema', `${p} must be an object`);
        onlyKeys(x, ['ingredientId', 'unit', 'qty'], p);
        if (typeof x.ingredientId !== 'string') fail('invalid_schema', `${p}.ingredientId must be text`);
        if (!units.has(x.ingredientId)) fail('unknown_ingredient', `Unknown ingredient ${x.ingredientId}`);
        if (used.has(x.ingredientId)) fail('duplicate', `Ingredient ${x.ingredientId} listed twice`);
        used.add(x.ingredientId);
        if (x.unit !== units.get(x.ingredientId)) fail('unit_mismatch', `${x.ingredientId} is measured in ${units.get(x.ingredientId)}`);
        if (!Number.isInteger(x.qty) || x.qty < 1 || x.qty > DRAFT_LIMITS.maxQty) fail('bad_quantity', `${p}.qty must be a whole number from 1 to ${DRAFT_LIMITS.maxQty}`);
        return { ingredientId: x.ingredientId, qty: x.qty };
      });
      servings = a.servings;
      adapted = true;
    }
    for (const x of ingredients) {
      if (excluded.has(x.ingredientId)) fail('excluded_ingredient', `${c.recipeId} uses excluded ingredient ${x.ingredientId}`);
    }
    return { recipeId: c.recipeId, reason, adapted, servings, ingredients };
  });

  return { schemaVersion: MEAL_DRAFT_VERSION, interpretation, excludedIngredientIds: [...excluded], candidates };
}

/** The gateway's bounded request. Unknown keys are rejected, so a client cannot choose a model or URL. */
export function validateDraftRequest(body) {
  if (!isObj(body)) fail('invalid_request', 'The request must be an object');
  const req = (cond, msg) => { if (!cond) fail('invalid_request', msg); };
  for (const k of Object.keys(body)) {
    req(['schemaVersion', 'request', 'people', 'dinners', 'excludedIngredientIds', 'ingredients', 'recipes', 'pantry'].includes(k), `Unknown field ${k}`);
  }
  req(body.schemaVersion === MEAL_DRAFT_VERSION, 'Unsupported request version');
  req(typeof body.request === 'string' && body.request.trim() !== '' && body.request.length <= DRAFT_LIMITS.maxRequestChars, `request must be 1 to ${DRAFT_LIMITS.maxRequestChars} characters`);
  req(Number.isInteger(body.people) && body.people >= 1 && body.people <= 8, 'people must be 1 to 8');
  req(Number.isInteger(body.dinners) && body.dinners >= 1 && body.dinners <= 7, 'dinners must be 1 to 7');
  req(Array.isArray(body.excludedIngredientIds) && body.excludedIngredientIds.length <= DRAFT_LIMITS.maxExclusions, 'excludedIngredientIds is too long');
  req(Array.isArray(body.ingredients) && body.ingredients.length >= 1 && body.ingredients.length <= DRAFT_LIMITS.maxCatalogIngredients, 'ingredients is out of range');
  req(Array.isArray(body.recipes) && body.recipes.length >= 1 && body.recipes.length <= DRAFT_LIMITS.maxCandidates, `recipes must be 1 to ${DRAFT_LIMITS.maxCandidates}`);
  const ids = new Set();
  for (const i of body.ingredients) {
    req(hasExactKeys(i, ['id', 'name', 'unit']) && isId(i.id) && typeof i.name === 'string' && i.name.length <= 80 && ['g', 'ml', 'count'].includes(i.unit), 'Invalid ingredient');
    req(!ids.has(i.id), `Duplicate ingredient ${i.id}`);
    ids.add(i.id);
  }
  req(!hasDuplicates(body.excludedIngredientIds), 'Duplicate excluded ingredient');
  for (const id of body.excludedIngredientIds) req(ids.has(id), 'Excluded ingredient is not in the list');
  // Optional v1 request extension. Absent means unknown; [] explicitly means an empty pantry.
  if (Object.hasOwn(body, 'pantry')) {
    req(Array.isArray(body.pantry) && body.pantry.length <= DRAFT_LIMITS.maxCatalogIngredients, 'Invalid pantry');
    const units = new Map(body.ingredients.map((i) => [i.id, i.unit]));
    const seenPantry = new Set();
    for (const item of body.pantry) {
      req(hasExactKeys(item, ['ingredientId', 'unit', 'qty']) && ids.has(item.ingredientId), 'Invalid pantry ingredient');
      req(!seenPantry.has(item.ingredientId), 'Duplicate pantry ingredient');
      seenPantry.add(item.ingredientId);
      req(item.unit === units.get(item.ingredientId), 'Invalid pantry unit');
      req(Number.isInteger(item.qty) && item.qty >= 1 && item.qty <= DRAFT_LIMITS.maxPantryQty, 'Invalid pantry quantity');
    }
  }
  const recipeIds = new Set();
  for (const r of body.recipes) {
    req(hasExactKeys(r, ['id', 'name', 'servings', 'ingredients']) && isId(r.id) && typeof r.name === 'string' && r.name.length <= 120, 'Invalid recipe');
    req(!recipeIds.has(r.id), `Duplicate recipe ${r.id}`);
    recipeIds.add(r.id);
    req(Number.isInteger(r.servings) && r.servings >= 1 && r.servings <= 100, 'Invalid recipe servings');
    req(Array.isArray(r.ingredients) && r.ingredients.length >= 1 && r.ingredients.length <= DRAFT_LIMITS.maxRecipeIngredients, 'Invalid recipe ingredients');
    const used = new Set();
    for (const x of r.ingredients) {
      req(hasExactKeys(x, ['ingredientId', 'qty']) && ids.has(x.ingredientId) && Number.isInteger(x.qty) && x.qty >= 1 && x.qty <= DRAFT_LIMITS.maxQty, 'Invalid recipe ingredient');
      req(!used.has(x.ingredientId), `Recipe ${r.id} repeats ingredient ${x.ingredientId}`);
      used.add(x.ingredientId);
    }
  }
  return body;
}
