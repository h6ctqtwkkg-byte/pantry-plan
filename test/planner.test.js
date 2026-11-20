import { test, describe } from 'node:test';
import assert from 'node:assert/strict';
import { planDinners, multisetIndices } from '../src/planner.js';
import { scaleQty, expandSlots, basketForSlots, orderSlots, swapSlot } from '../src/meals.js';
import { buildCatalog } from '../src/prices.js';
import { catalog as sample, defaultPantry } from '../data/sample-catalog.js';
import { ValidationError } from '../src/engine.js';

// ---------- independent oracle (does NOT use the engine, adapter or planner) ----------
function oracleCost(cat, ids, people, pantry) {
  const need = new Map();
  for (const rid of ids) {
    const r = cat.recipes.find((x) => x.id === rid);
    for (const { ingredientId, qty } of r.ingredients) {
      const scaled = Math.ceil((qty * people) / r.servings - 1e-9); // float path, cross-checks integer path
      need.set(ingredientId, (need.get(ingredientId) ?? 0) + scaled);
    }
  }
  let cost = 0; let missing = 0;
  for (const [id, n] of need) {
    const p = cat.ingredients.find((x) => x.id === id).product;
    let toBuy = Math.max(0, n - (pantry[id] ?? 0));
    let packs = 0;
    while (toBuy > 0) { toBuy -= p.packageQty; packs++; } // iterative, not division
    if (packs === 0) continue;
    if (p.priceCents === null) missing++; else cost += packs * p.priceCents;
  }
  return { cost, missing };
}

function oraclePlan(cat, { people, dinners, budgetCents, pantry, allowed }) {
  const recipes = cat.recipes.filter((r) => !allowed || allowed.includes(r.id));
  const seen = new Map();
  const total = recipes.length ** dinners;
  for (let n = 0; n < total; n++) { // every ordered sequence
    const seq = []; let x = n;
    for (let d = 0; d < dinners; d++) { seq.push(x % recipes.length); x = Math.floor(x / recipes.length); }
    const idx = seq.sort((a, b) => a - b);
    const key = idx.join(',');
    if (seen.has(key)) continue;
    const ids = idx.map((i) => recipes[i].id);
    seen.set(key, { idx, ids, variety: new Set(ids).size, ...oracleCost(cat, ids, people, pantry) });
  }
  const all = [...seen.values()];
  const lex = (a, b) => a.idx.join(',') < b.idx.join(',') ? -1 : a.idx.join(',') > b.idx.join(',') ? 1 : 0;
  const priced = all.filter((c) => c.missing === 0);
  const within = priced.filter((c) => c.cost <= budgetCents)
    .sort((a, b) => (b.variety - a.variety) || (a.cost - b.cost) || lex(a, b));
  if (within.length) return { status: 'within', ...within[0] };
  const over = priced.slice().sort((a, b) => (a.cost - b.cost) || (b.variety - a.variety) || lex(a, b));
  if (over.length) return { status: 'over', ...over[0] };
  const unk = all.slice().sort((a, b) => (a.missing - b.missing) || (b.variety - a.variety) || (a.cost - b.cost) || lex(a, b));
  return { status: 'unknown', ...unk[0] };
}

let seed = 90210;
const rand = (n) => { seed = (Math.imul(seed, 1103515245) + 12345) >>> 0; return (seed >>> 8) % n; };

function randomCatalog() {
  const units = ['g', 'ml', 'count'];
  const ingredients = Array.from({ length: 5 }, (_, i) => ({
    id: `i${i}`, name: `Ing ${i}`, unit: units[i % 3],
    product: { name: `P${i}`, packageQty: 1 + rand(600), priceCents: rand(7) === 0 ? null : rand(900) },
  }));
  const recipes = Array.from({ length: 2 + rand(4) }, (_, r) => ({
    id: `r${r}`, name: `Recipe ${r}`, servings: 1 + rand(6),
    ingredients: ingredients.filter(() => rand(2) === 0).map((x) => ({ ingredientId: x.id, qty: 1 + rand(700) })),
  })).filter((r) => r.ingredients.length > 0);
  if (recipes.length === 0) recipes.push({ id: 'r0', name: 'R0', servings: 2, ingredients: [{ ingredientId: 'i0', qty: 100 }] });
  return { ingredients, recipes };
}

describe('planner vs independent brute-force oracle', () => {
  test('300 seeded random scenarios agree on status, multiset, cost and variety', () => {
    for (let t = 0; t < 300; t++) {
      const cat = randomCatalog();
      const people = 1 + rand(8);
      const dinners = 1 + rand(4); // oracle enumerates R^D ordered sequences, keep small
      const pantry = Object.fromEntries(cat.ingredients.filter(() => rand(3) === 0).map((x) => [x.id, rand(1500)]));
      const budgetCents = rand(8000);
      const useAllowed = rand(4) === 0;
      const allowed = useAllowed ? cat.recipes.filter(() => rand(2) === 0).map((r) => r.id) : undefined;
      if (allowed && allowed.length === 0) continue;
      const got = planDinners(cat, { people, dinners, budgetCents, pantry, allowedRecipeIds: allowed });
      const want = oraclePlan(cat, { people, dinners, budgetCents, pantry, allowed });
      const msg = `trial ${t}`;
      assert.equal(got.status, want.status, msg);
      assert.deepEqual(got.slots.slice().sort(), want.ids.slice().sort(), msg);
      assert.equal(got.basket.totals.knownSubtotalCents, want.cost, msg);
      assert.equal(got.basket.totals.missingPriceCount, want.missing, msg);
      assert.equal(got.slots.length, dinners, `${msg}: never drops dinners`);
      if (got.status === 'over') assert.equal(got.overByCents, want.cost - budgetCents, msg);
    }
  });

  test('evaluates every multiset: 7 recipes x 7 dinners = 1716', () => {
    const r = planDinners(sample, { people: 2, dinners: 7, budgetCents: 10000, pantry: {} });
    assert.equal(r.evaluated, 1716);
    assert.equal([...multisetIndices(7, 7)].length, 1716);
  });
});

describe('planner rules', () => {
  const ing = (id, q, p) => ({ id, name: id, unit: 'g', product: { name: id, packageQty: q, priceCents: p } });
  const rec = (id, items, servings = 2) => ({ id, name: id, servings, ingredients: Object.entries(items).map(([ingredientId, qty]) => ({ ingredientId, qty })) });

  test('within budget prefers variety over a cheaper repeated plan', () => {
    const cat = { ingredients: [ing('a', 100, 100), ing('b', 100, 300)], recipes: [rec('cheap', { a: 100 }), rec('pricey', { b: 100 })] };
    const r = planDinners(cat, { people: 2, dinners: 2, budgetCents: 1000, pantry: {} });
    assert.equal(r.status, 'within');
    assert.deepEqual(r.slots.slice().sort(), ['cheap', 'pricey']);
    assert.equal(r.basket.totals.subtotalCents, 400);
  });

  test('repeats are used when they are the only way to fit the budget', () => {
    const cat = { ingredients: [ing('a', 100, 100), ing('b', 100, 300)], recipes: [rec('cheap', { a: 100 }), rec('pricey', { b: 100 })] };
    const r = planDinners(cat, { people: 2, dinners: 2, budgetCents: 250, pantry: {} });
    assert.equal(r.status, 'within');
    assert.deepEqual(r.slots, ['cheap', 'cheap']);
    assert.equal(r.basket.totals.subtotalCents, 200);
  });

  test('shared packages across repeats are aggregated (one pack covers two dinners)', () => {
    const cat = { ingredients: [ing('a', 500, 400)], recipes: [rec('x', { a: 200 })] };
    const r = planDinners(cat, { people: 2, dinners: 2, budgetCents: 1000, pantry: {} });
    assert.equal(r.basket.totals.subtotalCents, 400); // 400 g from one 500 g pack
  });

  test('nothing affordable: cheapest complete plan with exact overrun, no dinners dropped', () => {
    const cat = { ingredients: [ing('a', 100, 500), ing('b', 100, 900)], recipes: [rec('x', { a: 100 }), rec('y', { b: 100 })] };
    const r = planDinners(cat, { people: 2, dinners: 3, budgetCents: 100, pantry: {} });
    assert.equal(r.status, 'over');
    assert.deepEqual(r.slots, ['x', 'x', 'x']);
    assert.equal(r.slots.length, 3);
    assert.equal(r.overByCents, 1500 - 100);
  });

  test('unknown prices are never treated as $0: a priced plan beats a "free-looking" unpriced one', () => {
    const cat = { ingredients: [ing('a', 100, 900), ing('b', 100, null)], recipes: [rec('priced', { a: 100 }), rec('unpriced', { b: 100 })] };
    const r = planDinners(cat, { people: 2, dinners: 2, budgetCents: 100, pantry: {} });
    assert.equal(r.status, 'over');
    assert.deepEqual(r.slots, ['priced', 'priced']);
  });

  test('no fully priced plan: status unknown with the missing items named', () => {
    const cat = { ingredients: [ing('a', 100, null), ing('b', 100, 200)], recipes: [rec('x', { a: 100, b: 100 })] };
    const r = planDinners(cat, { people: 2, dinners: 2, budgetCents: 10000, pantry: {} });
    assert.equal(r.status, 'unknown');
    assert.deepEqual(r.basket.totals.missingPriceIngredients, ['a']);
    assert.equal(r.basket.totals.subtotalCents, null);
    assert.equal(r.slots.length, 2);
  });

  test('pantry can make an unpriced item irrelevant', () => {
    const cat = { ingredients: [ing('a', 100, null), ing('b', 100, 200)], recipes: [rec('x', { a: 100, b: 100 })] };
    const r = planDinners(cat, { people: 2, dinners: 2, budgetCents: 10000, pantry: { a: 200 } });
    assert.equal(r.status, 'within');
    assert.equal(r.basket.totals.subtotalCents, 400);
  });

  test('excluded recipes are never chosen; empty allowed set reports no_recipes', () => {
    const r = planDinners(sample, { people: 2, dinners: 3, budgetCents: 10000, pantry: {}, allowedRecipeIds: ['lentil-soup'] });
    assert.deepEqual(r.slots, ['lentil-soup', 'lentil-soup', 'lentil-soup']);
    const none = planDinners(sample, { people: 2, dinners: 3, budgetCents: 10000, pantry: {}, allowedRecipeIds: [] });
    assert.equal(none.status, 'no_recipes');
    assert.throws(() => planDinners(sample, { people: 2, dinners: 3, budgetCents: 1, pantry: {}, allowedRecipeIds: ['nope'] }), ValidationError);
  });

  test('rejects out-of-range inputs', () => {
    for (const bad of [{ people: 0 }, { people: 9 }, { dinners: 0 }, { dinners: 8 }, { people: 1.5 }, { budgetCents: -1 }]) {
      assert.throws(() => planDinners(sample, { people: 2, dinners: 3, budgetCents: 100, pantry: {}, ...bad }), ValidationError, JSON.stringify(bad));
    }
  });

  test('deterministic: same inputs give the same plan', () => {
    const o = { people: 3, dinners: 5, budgetCents: 4500, pantry: defaultPantry };
    assert.deepStrictEqual(planDinners(sample, o), planDinners(sample, o));
  });
});

describe('scaling and slot adapter', () => {
  test('scaleQty rounds base units and counts up, exact integer math', () => {
    assert.equal(scaleQty(700, 2, 4), 350);
    assert.equal(scaleQty(700, 3, 4), 525);
    assert.equal(scaleQty(1, 1, 4), 1); // 0.25 onion -> 1
    assert.equal(scaleQty(8, 3, 4), 6);
    assert.equal(scaleQty(45, 1, 4), 12); // 11.25 ml -> 12
    assert.equal(scaleQty(908, 8, 6), 1211); // 1210.67 -> 1211
  });

  test('repeated recipes become unique slot records and aggregate', () => {
    const { catalog: c, recipeIds } = expandSlots(sample, ['lentil-soup', 'lentil-soup'], 3);
    assert.deepEqual(recipeIds, ['dinner-1:lentil-soup', 'dinner-2:lentil-soup']);
    assert.equal(c.recipes[0].servings, 3);
    const b = basketForSlots(sample, { slots: ['lentil-soup', 'lentil-soup'], people: 3, budgetCents: 10000, pantry: {} });
    const lentils = b.lines.find((l) => l.ingredientId === 'lentils');
    assert.equal(lentils.needed, 2 * scaleQty(454, 3, 6)); // 227 x 2
    assert.equal(lentils.packages, 1);
    assert.deepEqual(b.coverage, { goalServings: 6, plannedServings: 6, shortfallServings: 0, meetsSelectedGoal: true });
  });

  test('orderSlots spreads repeats; swapSlot allows repeats and rejects no-ops', () => {
    assert.deepEqual(orderSlots(['a', 'a', 'a', 'b']), ['a', 'b', 'a', 'a']);
    assert.deepEqual(swapSlot(['a', 'b'], 1, 'a'), ['a', 'a']);
    assert.throws(() => swapSlot(['a', 'b'], 1, 'b'), ValidationError);
    assert.throws(() => swapSlot(['a', 'b'], 5, 'c'), ValidationError);
    assert.throws(() => swapSlot(['a'], 0, 'zzz', sample), ValidationError);
  });
});

describe('price modes', () => {
  test('recorded mode starts fully unknown and never falls back to demo prices', () => {
    const c = buildCatalog(sample, 'recorded', {});
    for (const i of c.ingredients) {
      assert.equal(i.product.priceCents, null, i.id);
      assert.equal(i.product.packageKnown, false, i.id);
      assert.equal(i.product.source, 'recorded');
    }
    const r = planDinners(c, { people: 2, dinners: 3, budgetCents: 100000, pantry: {} });
    assert.equal(r.status, 'unknown');
    assert.equal(r.basket.totals.knownSubtotalCents, 0);
  });

  test('a recorded price needs package size and date; otherwise it stays unknown', () => {
    const c = buildCatalog(sample, 'recorded', {
      rice: { packageQty: 907, priceCents: 250, observedOn: '2026-10-30', store: 'Walmart' },
      eggs: { packageQty: 12, priceCents: 300, observedOn: null, store: 'Walmart' },
      pasta: { packageQty: null, priceCents: null, observedOn: null, store: 'Walmart' },
    });
    const by = Object.fromEntries(c.ingredients.map((i) => [i.id, i.product]));
    assert.equal(by.rice.priceCents, 250);
    assert.equal(by.rice.observedOn, '2026-10-30');
    assert.equal(by.eggs.priceCents, null); // no date -> unknown
    assert.equal(by.eggs.packageKnown, true);
    assert.equal(by.pasta.packageKnown, false);
  });

  test('demo mode keeps fictional sample prices', () => {
    const c = buildCatalog(sample, 'demo', { rice: { packageQty: 1, priceCents: 1, observedOn: '2026-10-30', store: 'X' } });
    assert.equal(c.ingredients.find((i) => i.id === 'rice').product.priceCents, 199);
  });
});
