import { test } from 'node:test';
import assert from 'node:assert/strict';
import { catalog, defaultPantry } from '../data/sample-catalog.js';
import { indexCatalog, computeBasket } from '../src/engine.js';

test('sample catalog is valid and flagged as fictional/unvalidated', () => {
  indexCatalog(catalog);
  assert.equal(catalog.meta.pricesAreFictional, true);
  assert.equal(catalog.meta.recipesAreUnvalidated, true);
  assert.ok(catalog.recipes.length >= 6 && catalog.recipes.length <= 8);
});

test('sample catalog includes an intentional missing price and no nutrition values', () => {
  assert.ok(catalog.ingredients.some((i) => i.product.priceCents === null));
  const json = JSON.stringify(catalog).toLowerCase();
  for (const word of ['protein', 'calorie', 'kcal']) assert.ok(!json.includes(word), word);
});

test('every sample recipe computes, and totals reconcile, with the default pantry', () => {
  for (const r of catalog.recipes) {
    const b = computeBasket(catalog, {
      adults: 2, mealsPerPerson: 3, budgetCents: 8500, pantry: defaultPantry, recipeIds: [r.id],
    });
    const known = b.purchaseLines.filter((l) => l.priceStatus === 'known');
    const sum = known.reduce((a, l) => a + l.lineTotalCents, 0);
    assert.equal(b.totals.knownSubtotalCents, sum);
    assert.equal(b.totals.purchasedCostUsedCents + b.totals.purchasedValueLeftCents, b.totals.knownSubtotalCents);
  }
});
