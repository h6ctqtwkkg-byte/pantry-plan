// Independent Codex QA: deterministic generated scenarios and an iterative
// package-count oracle, separate from Claude's implementation tests.
// Run: node scripts/qa-generated.js
import assert from 'node:assert/strict';
import { computeBasket } from '../src/engine.js';

let seed = 21837;
const rand = (n) => {
  seed = (Math.imul(seed, 1664525) + 1013904223) >>> 0;
  return seed % n;
};

for (let trial = 0; trial < 500; trial++) {
  const ingredients = Array.from({ length: 4 }, (_, i) => ({
    id: `i${i}`, name: `Ingredient ${i}`, unit: 'g',
    product: {
      name: `Pack ${i}`, packageQty: 1 + rand(500),
      priceCents: rand(6) === 0 ? null : rand(1500),
    },
  }));
  const recipes = Array.from({ length: 3 }, (_, i) => ({
    id: `r${i}`, name: `Recipe ${i}`, servings: 1 + rand(6),
    ingredients: ingredients.map((x) => ({ ingredientId: x.id, qty: 1 + rand(900) })),
  }));
  const catalog = { ingredients, recipes };
  const input = {
    adults: 2, mealsPerPerson: 6, budgetCents: rand(10000),
    pantry: Object.fromEntries(ingredients.map((x) => [x.id, rand(3000)])),
    recipeIds: recipes.map((x) => x.id),
  };
  const snapshot = JSON.stringify({ catalog, input });
  const actual = computeBasket(catalog, input);
  let known = 0;
  let missing = 0;

  for (const ing of ingredients) {
    const required = recipes.reduce((n, r) =>
      n + r.ingredients.find((x) => x.ingredientId === ing.id).qty, 0);
    const need = Math.max(0, required - input.pantry[ing.id]);
    let packages = 0;
    let bought = 0;
    // Count packs iteratively rather than reusing the engine's ceiling formula.
    while (bought < need) {
      packages++;
      bought += ing.product.packageQty;
    }
    const line = actual.lines.find((x) => x.ingredientId === ing.id);
    assert.equal(line.packages, packages, `packages, trial ${trial}`);
    assert.equal(line.purchasedLeftover, bought - need);
    assert.equal(line.pantryUsed + line.toBuy, required);
    if (packages && ing.product.priceCents === null) {
      missing++;
      assert.equal(line.lineTotalCents, null);
    } else {
      const total = packages * (ing.product.priceCents ?? 0);
      known += total;
      assert.equal(line.lineTotalCents, total);
      assert.equal(line.purchasedCostUsedCents + line.purchasedValueLeftCents, total);
    }
  }

  assert.equal(actual.totals.knownSubtotalCents, known);
  assert.equal(actual.totals.missingPriceCount, missing);
  const expectedStatus = missing
    ? (known > input.budgetCents ? 'over_at_least' : 'unknown')
    : (known > input.budgetCents ? 'over' : 'within');
  assert.equal(actual.budget.status, expectedStatus);

  const reversed = computeBasket(catalog, { ...input, recipeIds: [...input.recipeIds].reverse() });
  assert.deepEqual(reversed.lines, actual.lines);
  assert.deepEqual(reversed.totals, actual.totals);

  const fullyOwned = Object.fromEntries(ingredients.map((ing) => [ing.id,
    recipes.reduce((n, r) => n + r.ingredients.find((x) => x.ingredientId === ing.id).qty, 0),
  ]));
  const full = computeBasket(catalog, { ...input, pantry: fullyOwned });
  assert.equal(full.purchaseLines.length, 0);
  assert.equal(full.totals.subtotalCents, 0);
  assert.equal(JSON.stringify({ catalog, input }), snapshot);
}

console.log('PASS: 500 seeded independent basket scenarios; package oracle, accounting, missing-price verdicts, recipe-order invariance, pantry coverage and input immutability.');
