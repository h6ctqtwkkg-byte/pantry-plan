import { test, describe } from 'node:test';
import assert from 'node:assert/strict';
import {
  computeBasket, parseMoneyToCents, parseWholeQuantity, formatCents, indexCatalog, ValidationError,
} from '../src/engine.js';
import { swapMeal, createHistory, commit, undo, canUndo } from '../src/plan.js';

// Small helpers to build isolated test catalogs (independent of the sample data and UI).
const ing = (id, unit, packageQty, priceCents, name = id) => ({
  id, name, unit, product: { name, packageQty, priceCents },
});
const recipe = (id, servings, items) => ({
  id, name: id, servings, ingredients: Object.entries(items).map(([ingredientId, qty]) => ({ ingredientId, qty })),
});
const baseInput = (over = {}) => ({ adults: 2, mealsPerPerson: 3, budgetCents: 100_00, pantry: {}, recipeIds: [], ...over });
const line = (basket, id) => basket.lines.find((l) => l.ingredientId === id);

describe('agreed acceptance cases', () => {
  test('1. 600 g from 454 g packs at $4.99: buy 2, pay $9.98, retain 308 g', () => {
    const cat = { ingredients: [ing('turkey', 'g', 454, 499)], recipes: [recipe('r', 4, { turkey: 600 })] };
    const b = computeBasket(cat, baseInput({ recipeIds: ['r'] }));
    const l = line(b, 'turkey');
    assert.equal(l.packages, 2);
    assert.equal(l.lineTotalCents, 998);
    assert.equal(l.purchasedLeftover, 308);
    assert.equal(b.totals.subtotalCents, 998);
  });

  test('2. need 14 eggs, own 12, dozen at $2.49: buy 1 pack, retain 10 purchased eggs', () => {
    const cat = { ingredients: [ing('eggs', 'count', 12, 249)], recipes: [recipe('r', 4, { eggs: 14 })] };
    const b = computeBasket(cat, baseInput({ pantry: { eggs: 12 }, recipeIds: ['r'] }));
    const l = line(b, 'eggs');
    assert.equal(l.pantryUsed, 12);
    assert.equal(l.pantryRemaining, 0);
    assert.equal(l.toBuy, 2);
    assert.equal(l.packages, 1);
    assert.equal(l.lineTotalCents, 249);
    assert.equal(l.purchasedLeftover, 10);
  });

  test('3. two recipes each use 200 g cheese, 454 g packs: aggregate first, buy 1 pack', () => {
    const cat = {
      ingredients: [ing('cheese', 'g', 454, 429)],
      recipes: [recipe('a', 4, { cheese: 200 }), recipe('b', 4, { cheese: 200 })],
    };
    const b = computeBasket(cat, baseInput({ recipeIds: ['a', 'b'] }));
    const l = line(b, 'cheese');
    assert.equal(b.lines.length, 1);
    assert.equal(l.needed, 400);
    assert.equal(l.packages, 1);
    assert.equal(l.purchasedLeftover, 54);
    assert.equal(b.totals.subtotalCents, 429);
  });

  test('4. $42.82 basket vs $40.00 budget: $2.82 over, no meals dropped', () => {
    const items = [
      ['blackbeans', 'count', 1, 89, 3], ['kidney', 'count', 1, 89, 2], ['tomatoes', 'count', 1, 99, 2],
      ['salsa', 'g', 454, 249, 340], ['cheese', 'g', 454, 429, 284], ['onions', 'count', 3, 299, 2],
      ['turkey', 'g', 454, 499, 908], ['seasoning', 'count', 1, 129, 1], ['veg', 'g', 340, 129, 340],
      ['edamame', 'g', 340, 249, 340], ['soy', 'ml', 296, 199, 90], ['yogurt', 'g', 907, 479, 1814],
    ];
    const cat = {
      ingredients: items.map(([id, unit, q, p]) => ing(id, unit, q, p)),
      recipes: [
        recipe('bowls', 6, Object.fromEntries(items.slice(0, 6).map(([id, , , , n]) => [id, n]))),
        recipe('chili', 8, Object.fromEntries(items.slice(6, 9).map(([id, , , , n]) => [id, n]))),
        recipe('rice', 4, Object.fromEntries(items.slice(9).map(([id, , , , n]) => [id, n]))),
      ],
    };
    const recipeIds = ['bowls', 'chili', 'rice'];
    const b = computeBasket(cat, baseInput({ budgetCents: 40_00, recipeIds }));
    assert.equal(b.totals.subtotalCents, 4282);
    assert.equal(b.budget.status, 'over');
    assert.equal(b.budget.overByCents, 282);
    assert.equal(b.budget.remainingCents, 0);
    assert.deepEqual(b.meals.map((m) => m.id), recipeIds);
    assert.equal(b.purchaseLines.length, 12);
    assert.equal(formatCents(b.budget.overByCents), '$2.82');
  });

  test('5a. missing price with known subtotal under budget: status unknown, never counted as $0', () => {
    const cat = {
      ingredients: [ing('turkey', 'g', 454, 499), ing('spice', 'count', 1, null)],
      recipes: [recipe('r', 4, { turkey: 454, spice: 1 })],
    };
    const b = computeBasket(cat, baseInput({ budgetCents: 10_00, recipeIds: ['r'] }));
    assert.equal(b.budget.status, 'unknown');
    assert.equal(b.budget.remainingCents, null);
    assert.equal(b.totals.subtotalCents, null);
    assert.equal(b.totals.knownSubtotalCents, 499);
    assert.equal(b.totals.missingPriceCount, 1);
    assert.deepEqual(b.totals.missingPriceIngredients, ['spice']);
    const l = line(b, 'spice');
    assert.equal(l.priceStatus, 'missing');
    assert.equal(l.lineTotalCents, null);
    assert.equal(l.purchasedCostUsedCents, null);
  });

  test('5b. missing price but known subtotal already over budget: over by at least the known amount', () => {
    const cat = {
      ingredients: [ing('turkey', 'g', 454, 499), ing('spice', 'count', 1, null)],
      recipes: [recipe('r', 4, { turkey: 908, spice: 1 })],
    };
    const b = computeBasket(cat, baseInput({ budgetCents: 9_00, recipeIds: ['r'] }));
    assert.equal(b.budget.status, 'over_at_least');
    assert.equal(b.budget.overByCents, 98);
    assert.equal(b.totals.subtotalCents, null);
  });

  test('5c. known subtotal exactly equal to budget with a missing price is still unknown', () => {
    const cat = {
      ingredients: [ing('turkey', 'g', 454, 499), ing('spice', 'count', 1, null)],
      recipes: [recipe('r', 4, { turkey: 454, spice: 1 })],
    };
    const b = computeBasket(cat, baseInput({ budgetCents: 499, recipeIds: ['r'] }));
    assert.equal(b.budget.status, 'unknown');
  });

  test('5d. missing price on an item fully covered by pantry does not block the verdict', () => {
    const cat = {
      ingredients: [ing('turkey', 'g', 454, 499), ing('spice', 'count', 1, null)],
      recipes: [recipe('r', 4, { turkey: 454, spice: 1 })],
    };
    const b = computeBasket(cat, baseInput({ budgetCents: 10_00, pantry: { spice: 1 }, recipeIds: ['r'] }));
    assert.equal(b.budget.status, 'within');
    assert.equal(b.budget.remainingCents, 501);
    assert.equal(line(b, 'spice').priceStatus, 'not_buying');
  });

  test('6. swap then undo restores identical quantities, lines and cents', () => {
    const cat = {
      ingredients: [ing('turkey', 'g', 454, 499), ing('lentils', 'g', 454, 149), ing('cheese', 'g', 454, 429)],
      recipes: [
        recipe('chili', 6, { turkey: 908, cheese: 100 }),
        recipe('soup', 6, { lentils: 454 }),
        recipe('pasta', 4, { turkey: 454, cheese: 100 }),
      ],
    };
    const before = computeBasket(cat, baseInput({ recipeIds: ['chili', 'pasta'] }));
    let h = createHistory(['chili', 'pasta']);
    h = commit(h, swapMeal(h.present, 'chili', 'soup'));
    assert.deepEqual(h.present, ['soup', 'pasta']);
    const swapped = computeBasket(cat, baseInput({ recipeIds: h.present }));
    assert.notDeepEqual(swapped, before);
    assert.equal(swapped.totals.subtotalCents, 149 + 499 + 429);
    assert.ok(canUndo(h));
    h = undo(h);
    assert.deepEqual(h.present, ['chili', 'pasta']);
    const after = computeBasket(cat, baseInput({ recipeIds: h.present }));
    assert.deepStrictEqual(after, before);
    assert.equal(canUndo(h), false);
  });

  test('7. coverage counts against the selected goal only; partial plans are reported as partial', () => {
    const cat = {
      ingredients: [ing('x', 'g', 100, 100)],
      recipes: [recipe('mains', 18, { x: 10 }), recipe('breakfast', 8, { x: 10 })],
    };
    const b = computeBasket(cat, baseInput({ adults: 2, mealsPerPerson: 21, recipeIds: ['mains', 'breakfast'] }));
    assert.deepEqual(b.coverage, { goalServings: 42, plannedServings: 26, shortfallServings: 16, meetsSelectedGoal: false });
    const b2 = computeBasket(cat, baseInput({ adults: 2, mealsPerPerson: 3, recipeIds: ['mains'] }));
    assert.equal(b2.coverage.meetsSelectedGoal, true);
    assert.equal(b2.coverage.shortfallServings, 0);
  });

  test('8. $4.29 pack, 10 of 16 used: $2.68 purchased cost used, $1.61 purchased value left', () => {
    const cat = { ingredients: [ing('cheese', 'g', 16, 429)], recipes: [recipe('r', 4, { cheese: 10 })] };
    const b = computeBasket(cat, baseInput({ recipeIds: ['r'] }));
    const l = line(b, 'cheese');
    assert.equal(l.purchasedCostUsedCents, 268);
    assert.equal(l.purchasedValueLeftCents, 161);
    assert.equal(l.purchasedCostUsedCents + l.purchasedValueLeftCents, l.lineTotalCents);
  });
});

describe('pantry and purchased-cost accounting', () => {
  test('pantry stock is not double-used across recipes sharing an ingredient', () => {
    const cat = {
      ingredients: [ing('eggs', 'count', 12, 249)],
      recipes: [recipe('a', 4, { eggs: 8 }), recipe('b', 2, { eggs: 8 })],
    };
    const b = computeBasket(cat, baseInput({ pantry: { eggs: 12 }, recipeIds: ['a', 'b'] }));
    const l = line(b, 'eggs');
    assert.equal(l.needed, 16);
    assert.equal(l.pantryUsed, 12);
    assert.equal(l.toBuy, 4);
    assert.equal(l.packages, 1);
    assert.equal(l.purchasedLeftover, 8);
  });

  test('pantry usage is quantities only and never valued in purchased cost used', () => {
    const cat = {
      ingredients: [ing('rice', 'g', 907, 199), ing('chicken', 'g', 680, 699)],
      recipes: [recipe('r', 4, { rice: 300, chicken: 700 })],
    };
    const b = computeBasket(cat, baseInput({ pantry: { rice: 1000, chicken: 600 }, recipeIds: ['r'] }));
    assert.equal(line(b, 'rice').packages, 0);
    assert.equal(line(b, 'rice').purchasedCostUsedCents, 0);
    assert.deepEqual(b.pantryUsage.find((p) => p.ingredientId === 'rice'), {
      ingredientId: 'rice', name: 'rice', unit: 'g', used: 300, remaining: 700,
    });
    // chicken: 100 g to buy from a 680 g tray at $6.99 -> used share round(699*100/680)=103
    const c = line(b, 'chicken');
    assert.equal(c.toBuy, 100);
    assert.equal(c.purchasedCostUsedCents, 103);
    assert.equal(b.totals.purchasedCostUsedCents, 103);
  });

  test('purchased cost used + purchased value left always equals the checkout subtotal', () => {
    const cat = {
      ingredients: [
        ing('a', 'g', 454, 333), ing('b', 'g', 907, 199), ing('c', 'count', 12, 249), ing('d', 'ml', 296, 199),
      ],
      recipes: [recipe('r1', 4, { a: 455, b: 1, c: 13, d: 7 }), recipe('r2', 4, { a: 1, b: 906, c: 11 })],
    };
    for (const pantry of [{}, { a: 100 }, { c: 24, b: 50 }, { a: 1000, b: 1000, c: 100, d: 1000 }]) {
      const b = computeBasket(cat, baseInput({ pantry, recipeIds: ['r1', 'r2'] }));
      assert.equal(b.totals.purchasedCostUsedCents + b.totals.purchasedValueLeftCents, b.totals.subtotalCents);
    }
  });

  test('half-cent rounding rounds half up and stays exact', () => {
    // 1 cent over 2 units, 1 used -> 0.5 cents -> rounds to 1, leftover 0
    const cat = { ingredients: [ing('x', 'g', 2, 1)], recipes: [recipe('r', 1, { x: 1 })] };
    const l = line(computeBasket(cat, baseInput({ recipeIds: ['r'] })), 'x');
    assert.equal(l.purchasedCostUsedCents, 1);
    assert.equal(l.purchasedValueLeftCents, 0);
  });

  test('exact package fill leaves no purchased leftover', () => {
    const cat = { ingredients: [ing('x', 'g', 454, 499)], recipes: [recipe('r', 1, { x: 908 })] };
    const l = line(computeBasket(cat, baseInput({ recipeIds: ['r'] })), 'x');
    assert.equal(l.packages, 2);
    assert.equal(l.purchasedLeftover, 0);
    assert.equal(l.purchasedValueLeftCents, 0);
  });

  test('empty selection yields an empty, within-budget basket', () => {
    const cat = { ingredients: [ing('x', 'g', 454, 499)], recipes: [recipe('r', 1, { x: 1 })] };
    const b = computeBasket(cat, baseInput({ recipeIds: [] }));
    assert.equal(b.lines.length, 0);
    assert.equal(b.totals.subtotalCents, 0);
    assert.equal(b.budget.status, 'within');
    assert.equal(b.coverage.plannedServings, 0);
  });
});

describe('input validation', () => {
  const cat = { ingredients: [ing('x', 'g', 454, 499)], recipes: [recipe('r', 1, { x: 1 })] };
  const bad = (over) => assert.throws(() => computeBasket(cat, baseInput({ recipeIds: ['r'], ...over })), ValidationError);

  test('rejects negative, fractional and non-finite pantry quantities', () => {
    bad({ pantry: { x: -1 } });
    bad({ pantry: { x: 1.5 } });
    bad({ pantry: { x: NaN } });
    bad({ pantry: { x: Infinity } });
    bad({ pantry: { x: '5' } });
    bad({ pantry: { nope: 5 } });
  });

  test('rejects invalid household, goal and budget values', () => {
    bad({ adults: 0 });
    bad({ adults: 2.5 });
    bad({ mealsPerPerson: 0 });
    bad({ budgetCents: -1 });
    bad({ budgetCents: 10.5 });
    bad({ budgetCents: Infinity });
  });

  test('rejects unknown and duplicate recipes', () => {
    bad({ recipeIds: ['missing'] });
    bad({ recipeIds: ['r', 'r'] });
  });

  test('rejects malformed catalogs: zero/fractional/negative package sizes, bad prices, bad units', () => {
    const mk = (product, unit = 'g') => ({ ingredients: [{ id: 'x', name: 'x', unit, product }], recipes: [] });
    for (const packageQty of [0, -454, 1.5, NaN, Infinity]) {
      assert.throws(() => indexCatalog(mk({ name: 'x', packageQty, priceCents: 100 })), ValidationError, `packageQty ${packageQty}`);
    }
    for (const priceCents of [-1, 1.5, NaN, undefined, '100']) {
      assert.throws(() => indexCatalog(mk({ name: 'x', packageQty: 1, priceCents })), ValidationError, `price ${priceCents}`);
    }
    assert.throws(() => indexCatalog(mk({ name: 'x', packageQty: 1, priceCents: 1 }, 'lb')), ValidationError);
    assert.throws(() => indexCatalog({
      ingredients: [ing('x', 'g', 1, 1)], recipes: [recipe('r', 1, { x: 0 })],
    }), ValidationError);
  });

  test('parseMoneyToCents is exact and strict', () => {
    assert.equal(parseMoneyToCents('85'), 8500);
    assert.equal(parseMoneyToCents('85.5'), 8550);
    assert.equal(parseMoneyToCents(' $85.50 '), 8550);
    assert.equal(parseMoneyToCents('0.01'), 1);
    assert.equal(parseMoneyToCents('0.29'), 29); // classic float trap: 0.29*100 = 28.999...
    for (const s of ['', '-5', '12.345', 'abc', '1e3', '1,000', '.5', '5.', 'NaN', 'Infinity']) {
      assert.throws(() => parseMoneyToCents(s), ValidationError, s);
    }
  });

  test('parseWholeQuantity rejects decimals instead of truncating', () => {
    assert.equal(parseWholeQuantity('1000'), 1000);
    assert.equal(parseWholeQuantity(' 0 '), 0);
    for (const s of ['1.5', '1.', '.5', '-3', 'abc', '', '1e3', '12 g']) {
      assert.throws(() => parseWholeQuantity(s), ValidationError, s);
    }
  });

  test('formatCents', () => {
    assert.equal(formatCents(0), '$0.00');
    assert.equal(formatCents(4282), '$42.82');
    assert.equal(formatCents(-282), '-$2.82');
    assert.equal(formatCents(5), '$0.05');
  });

  test('swapMeal rejects invalid swaps', () => {
    assert.throws(() => swapMeal(['a', 'b'], 'z', 'c'), ValidationError);
    assert.throws(() => swapMeal(['a', 'b'], 'a', 'b'), ValidationError);
    assert.throws(() => swapMeal(['a', 'b'], 'a', 'a'), ValidationError);
    assert.deepEqual(swapMeal(['a', 'b'], 'a', 'c'), ['c', 'b']);
  });
});
