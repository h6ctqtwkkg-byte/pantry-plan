// Local persistence: schema, strict validation, corrupt-data recovery, saved weeks,
// JSON backup export/import. Pure functions + an injected Storage-like object.
// Nothing here touches the network.
import { computeBasket, indexCatalog, ValidationError } from './engine.js';
import { DINNER_LIMITS, expandSlots } from './meals.js';
import { PRICE_MODES, DEFAULT_STORE_LABEL, validatePriceEntry, isISODate, cleanLabel } from './prices.js';

export const SCHEMA = 'pantry-plan';
export const VERSION = 1;
export const STORAGE_KEY = 'pantry-plan-data-v1';
export const MAX_WEEKS = 100;
const MAX_HISTORY = 50;
const MAX_QTY = 10_000_000;
const MAX_CENTS = 99_999_999;

const isObj = (v) => v !== null && typeof v === 'object' && !Array.isArray(v);
const fail = (path, msg) => { throw new ValidationError(`${path}: ${msg}`, path); };
const int = (v, path, min, max) => {
  if (typeof v !== 'number' || !Number.isInteger(v) || v < min || v > max) fail(path, `must be a whole number from ${min} to ${max}`);
  return v;
};
const str = (v, path, max) => {
  if (typeof v !== 'string' || v.length > max) fail(path, `must be text up to ${max} characters`);
  return v;
};

/** Local calendar date YYYY-MM-DD (observation dates are compared against this by default). */
export function localTodayISO(now = new Date()) {
  return `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, '0')}-${String(now.getDate()).padStart(2, '0')}`;
}

/**
 * Identity of a shopping-list item. Includes price source and package size, so a check
 * never carries over to a different product (demo vs recorded, or a changed package size).
 */
export function checkKey(line, product) {
  const pkg = product.packageKnown ? `${product.packageQty}x${line.packages}` : `unknown-need${line.toBuy}`;
  return `${product.source}|${line.ingredientId}|${pkg}`;
}

/** Fresh data. The pantry starts empty unless a pantry is passed explicitly. */
export function defaultData(catalog, defaultPantry = {}) {
  return {
    schema: SCHEMA,
    version: VERSION,
    settings: {
      priceMode: 'demo', store: DEFAULT_STORE_LABEL, people: 2, dinners: 3, budgetCents: 6000, excludedRecipeIds: [],
    },
    pantry: Object.fromEntries(Object.entries(defaultPantry).filter(([id]) => catalog.ingredients.some((i) => i.id === id))),
    priceBook: {},
    plan: null,
    checks: {},
    weeks: [],
  };
}

function validateChecks(v, path) {
  if (!isObj(v)) fail(path, 'must be an object');
  const out = {};
  for (const [k, val] of Object.entries(v)) {
    str(k, `${path} key`, 120);
    if (typeof val !== 'boolean') fail(`${path}.${k}`, 'must be true or false');
    if (val) out[k] = true;
  }
  return out;
}

function validatePantry(v, path, ingredientIds) {
  if (!isObj(v)) fail(path, 'must be an object');
  const out = {};
  for (const [id, q] of Object.entries(v)) {
    if (!ingredientIds.has(id)) fail(path, `unknown ingredient ${id}`);
    int(q, `${path}.${id}`, 0, MAX_QTY);
    if (q > 0) out[id] = q;
  }
  return out;
}

function validateSlotsList(v, path, recipeIds) {
  if (!Array.isArray(v)) fail(path, 'must be a list');
  int(v.length, `${path} length`, DINNER_LIMITS.minDinners, DINNER_LIMITS.maxDinners);
  for (const id of v) if (!recipeIds.has(id)) fail(path, `unknown recipe ${id}`);
  return v.slice();
}

/** Validate and normalize a saved week. The basket must recompute with the engine. */
export function validateWeek(w, path = 'week', { today = localTodayISO() } = {}) {
  if (!isObj(w)) fail(path, 'must be an object');
  const out = {
    id: str(w.id, `${path}.id`, 64),
    name: cleanLabel(str(w.name, `${path}.name`, 200), 'Week name', 80),
    savedAt: str(w.savedAt, `${path}.savedAt`, 40),
    priceMode: w.priceMode,
    people: int(w.people, `${path}.people`, DINNER_LIMITS.minPeople, DINNER_LIMITS.maxPeople),
    budgetCents: int(w.budgetCents, `${path}.budgetCents`, 0, MAX_CENTS),
  };
  if (out.id === '') fail(`${path}.id`, 'is required');
  if (out.name === '') fail(`${path}.name`, 'is required');
  if (Number.isNaN(Date.parse(out.savedAt))) fail(`${path}.savedAt`, 'must be a date-time');
  if (!PRICE_MODES.includes(out.priceMode)) fail(`${path}.priceMode`, 'is invalid');
  const c = w.catalog;
  if (!isObj(c) || !Array.isArray(c.ingredients) || !Array.isArray(c.recipes)) fail(`${path}.catalog`, 'is invalid');
  out.catalog = {
    ingredients: c.ingredients.map((ing, i) => {
      const p = `${path}.catalog.ingredients[${i}]`;
      if (!isObj(ing) || !isObj(ing.product)) fail(p, 'is invalid');
      const pr = ing.product;
      if (typeof pr.packageKnown !== 'boolean') fail(`${p}.packageKnown`, 'must be true or false');
      if (pr.observedOn !== null && !isISODate(pr.observedOn)) fail(`${p}.observedOn`, 'must be a date or null');
      if (!['demo', 'recorded'].includes(pr.source)) fail(`${p}.source`, 'is invalid');
      return {
        id: str(ing.id, `${p}.id`, 64), name: str(ing.name, `${p}.name`, 80), unit: ing.unit,
        product: {
          name: str(pr.name, `${p}.product.name`, 80), label: str(pr.label, `${p}.product.label`, 80),
          packageQty: pr.packageQty, priceCents: pr.priceCents, packageKnown: pr.packageKnown,
          source: pr.source, observedOn: pr.observedOn, store: str(pr.store, `${p}.store`, 80),
        },
      };
    }),
    recipes: c.recipes.map((r, i) => {
      const p = `${path}.catalog.recipes[${i}]`;
      if (!isObj(r) || !Array.isArray(r.ingredients)) fail(p, 'is invalid');
      return {
        id: str(r.id, `${p}.id`, 120), name: str(r.name, `${p}.name`, 120),
        baseRecipeId: str(r.baseRecipeId, `${p}.baseRecipeId`, 64),
        dinner: int(r.dinner, `${p}.dinner`, 1, DINNER_LIMITS.maxDinners),
        servings: r.servings,
        ingredients: r.ingredients.map((x) => ({
          ingredientId: x?.ingredientId, qty: x?.qty,
          ...(x?.partialUnit === undefined ? {} : {
            partialUnit: { numerator: x.partialUnit?.numerator, denominator: x.partialUnit?.denominator },
          }),
        })),
      };
    }),
  };
  const ingIds = new Set(out.catalog.ingredients.map((x) => x.id));
  out.pantry = validatePantry(w.pantry, `${path}.pantry`, ingIds);
  if (!Array.isArray(w.recipeIds)) fail(`${path}.recipeIds`, 'must be a list');
  out.recipeIds = w.recipeIds.slice();
  int(out.recipeIds.length, `${path}.recipeIds length`, DINNER_LIMITS.minDinners, DINNER_LIMITS.maxDinners);
  out.checks = validateChecks(w.checks ?? {}, `${path}.checks`);

  // Price provenance must match the week's mode, and recorded prices must be dated and sized.
  out.catalog.ingredients.forEach((ing, i) => {
    const p = `${path}.catalog.ingredients[${i}].product`;
    const pr = ing.product;
    if (pr.source !== out.priceMode) fail(p, `source "${pr.source}" does not match the week's price mode "${out.priceMode}"`);
    if (pr.source === 'demo') {
      if (!pr.packageKnown) fail(p, 'demo products must have a known package size');
      if (pr.observedOn !== null) fail(p, 'demo prices have no observation date');
    } else {
      if (pr.priceCents !== null) {
        if (!pr.packageKnown) fail(p, 'a recorded price needs a known package size');
        if (pr.observedOn === null) fail(p, 'a recorded price needs the date it was seen');
        if (pr.observedOn > today) fail(p, 'observation date is in the future');
      } else if (pr.observedOn !== null) {
        fail(p, 'an item without a price cannot have an observation date');
      }
      if (!pr.packageKnown && pr.packageQty !== 1) fail(p, 'an unknown package size must be stored as 1 unit');
    }
  });

  // Exactly one expanded recipe per dinner, in order, sized for the household.
  if (out.catalog.recipes.length !== out.recipeIds.length) fail(`${path}.recipeIds`, 'must list exactly one recipe per dinner');
  out.catalog.recipes.forEach((r, i) => {
    const p = `${path}.catalog.recipes[${i}]`;
    if (r.dinner !== i + 1) fail(`${p}.dinner`, `must be ${i + 1}`);
    if (r.servings !== out.people) fail(`${p}.servings`, `must equal people (${out.people})`);
    if (r.id !== `dinner-${i + 1}:${r.baseRecipeId}`) fail(`${p}.id`, 'does not match its dinner number and recipe');
    if (out.recipeIds[i] !== r.id) fail(`${path}.recipeIds[${i}]`, `must be ${r.id}`);
  });

  try {
    indexCatalog(out.catalog);
    computeBasket(out.catalog, {
      adults: out.people, mealsPerPerson: out.recipeIds.length, budgetCents: out.budgetCents,
      pantry: out.pantry, recipeIds: out.recipeIds,
    });
  } catch (e) {
    fail(`${path}.catalog`, `does not recompute (${e.message})`);
  }
  return out;
}

/** Validate full app data against the current catalog. Returns a normalized deep copy; throws on any problem. */
export function validateData(d, catalog, { today = localTodayISO() } = {}) {
  if (!isObj(d)) fail('data', 'must be an object');
  if (d.schema !== SCHEMA) fail('schema', `must be "${SCHEMA}"`);
  if (d.version !== VERSION) fail('version', `must be ${VERSION}`);
  const ingredientIds = new Set(catalog.ingredients.map((i) => i.id));
  const recipeIds = new Set(catalog.recipes.map((r) => r.id));

  const s = d.settings;
  if (!isObj(s)) fail('settings', 'must be an object');
  if (!PRICE_MODES.includes(s.priceMode)) fail('settings.priceMode', 'is invalid');
  if (!Array.isArray(s.excludedRecipeIds)) fail('settings.excludedRecipeIds', 'must be a list');
  for (const id of s.excludedRecipeIds) if (!recipeIds.has(id)) fail('settings.excludedRecipeIds', `unknown recipe ${id}`);
  const settings = {
    priceMode: s.priceMode,
    store: cleanLabel(str(s.store, 'settings.store', 200)) || DEFAULT_STORE_LABEL,
    people: int(s.people, 'settings.people', DINNER_LIMITS.minPeople, DINNER_LIMITS.maxPeople),
    dinners: int(s.dinners, 'settings.dinners', DINNER_LIMITS.minDinners, DINNER_LIMITS.maxDinners),
    budgetCents: int(s.budgetCents, 'settings.budgetCents', 0, MAX_CENTS),
    excludedRecipeIds: [...new Set(s.excludedRecipeIds)],
  };

  const pantry = validatePantry(d.pantry, 'pantry', ingredientIds);

  if (!isObj(d.priceBook)) fail('priceBook', 'must be an object');
  const priceBook = {};
  for (const [id, e] of Object.entries(d.priceBook)) {
    if (!ingredientIds.has(id)) fail('priceBook', `unknown ingredient ${id}`);
    try { priceBook[id] = validatePriceEntry(e, { today }); } catch (err) { fail(`priceBook.${id}`, err.message); }
  }

  let plan = null;
  if (d.plan !== null) {
    if (!isObj(d.plan)) fail('plan', 'must be an object or null');
    const p = d.plan;
    const past = p.past ?? [];
    if (!Array.isArray(past) || past.length > MAX_HISTORY) fail('plan.past', 'is invalid');
    plan = {
      slots: validateSlotsList(p.slots, 'plan.slots', recipeIds),
      people: int(p.people, 'plan.people', DINNER_LIMITS.minPeople, DINNER_LIMITS.maxPeople),
      auto: typeof p.auto === 'boolean' ? p.auto : fail('plan.auto', 'must be true or false'),
      createdAt: str(p.createdAt, 'plan.createdAt', 40),
      past: past.map((x, i) => validateSlotsList(x, `plan.past[${i}]`, recipeIds)),
    };
  }

  const checks = validateChecks(d.checks, 'checks');
  if (!Array.isArray(d.weeks)) fail('weeks', 'must be a list');
  if (d.weeks.length > MAX_WEEKS) fail('weeks', `at most ${MAX_WEEKS} saved weeks`);
  const weeks = d.weeks.map((w, i) => validateWeek(w, `weeks[${i}]`, { today }));
  if (new Set(weeks.map((w) => w.id)).size !== weeks.length) fail('weeks', 'duplicate week id');

  return { schema: SCHEMA, version: VERSION, settings, pantry, priceBook, plan, checks, weeks };
}

/**
 * Load from a Storage-like object. Never throws: corrupt or invalid data falls back
 * to defaults and the unreadable text is kept under `${key}.corrupt` for recovery.
 */
export function loadData(storage, catalog, defaultPantry = {}, key = STORAGE_KEY) {
  let raw = null;
  try { raw = storage?.getItem(key) ?? null; } catch { return { data: defaultData(catalog, defaultPantry), recovered: false, storageAvailable: false }; }
  if (raw === null) return { data: defaultData(catalog, defaultPantry), recovered: false, storageAvailable: true };
  try {
    return { data: validateData(JSON.parse(raw), catalog), recovered: false, storageAvailable: true };
  } catch (e) {
    try { storage.setItem(`${key}.corrupt`, raw); } catch { /* best effort */ }
    return { data: defaultData(catalog, defaultPantry), recovered: true, error: e.message, storageAvailable: true };
  }
}

export function saveData(storage, data, key = STORAGE_KEY) {
  try { storage.setItem(key, JSON.stringify(data)); return true; } catch { return false; }
}

export function exportJSON(data) {
  return JSON.stringify({ ...data, exportedAt: new Date().toISOString() }, null, 2);
}

/** Parse + validate a backup. Throws ValidationError; caller keeps existing data unchanged on failure. */
export function importJSON(text, catalog, opts = {}) {
  if (typeof text !== 'string' || text.length > 5_000_000) throw new ValidationError('Backup file is empty or too large.', 'import');
  let parsed;
  try { parsed = JSON.parse(text); } catch { throw new ValidationError('That file is not valid JSON.', 'import'); }
  return validateData(parsed, catalog, opts);
}

/** Build a self-contained saved week from the current plan. Deep copies everything. */
export function makeWeek({ id, name, savedAt, priceMode, priceCatalog, slots, people, budgetCents, pantry, checks }) {
  const { catalog: expanded, recipeIds } = expandSlots(priceCatalog, slots, people);
  const used = new Set(expanded.recipes.flatMap((r) => r.ingredients.map((x) => x.ingredientId)));
  const week = {
    id, name, savedAt, priceMode, people, budgetCents,
    pantry: Object.fromEntries(Object.entries(pantry).filter(([k]) => used.has(k))),
    catalog: {
      ingredients: expanded.ingredients.filter((i) => used.has(i.id)).map((i) => ({
        id: i.id, name: i.name, unit: i.unit,
        product: {
          name: i.product.name, label: i.product.label, packageQty: i.product.packageQty, priceCents: i.product.priceCents,
          packageKnown: i.product.packageKnown, source: i.product.source, observedOn: i.product.observedOn, store: i.product.store,
        },
      })),
      recipes: expanded.recipes.map((r) => ({ ...r, ingredients: r.ingredients.map((x) => ({ ...x })) })),
    },
    recipeIds,
    checks: { ...checks },
  };
  return validateWeek(JSON.parse(JSON.stringify(week)));
}

export function weekBasket(week) {
  return computeBasket(week.catalog, {
    adults: week.people, mealsPerPerson: week.recipeIds.length, budgetCents: week.budgetCents,
    pantry: week.pantry, recipeIds: week.recipeIds,
  });
}

export function addWeek(data, week) {
  if (data.weeks.length >= MAX_WEEKS) throw new ValidationError(`You can keep up to ${MAX_WEEKS} saved weeks. Delete an old one first.`, 'weeks');
  return { ...data, weeks: [week, ...data.weeks] };
}

/** New week: keep pantry, prices and settings; clear the plan and checks. Pantry is NOT reduced. */
export function startNewWeek(data) {
  return { ...data, plan: null, checks: {} };
}
