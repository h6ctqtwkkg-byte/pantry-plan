// Shared contract vectors. ios/PantryPlanTests/ContractVectorTests.swift runs the same files.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { validateMealDraft, validateDraftRequest, DraftError, DRAFT_LIMITS } from '../src/mealDraft.js';
import { assessStoreQuote, parseQuoteTime } from '../src/storeQuote.js';
import { catalog } from '../data/sample-catalog.js';

const load = (name) => JSON.parse(readFileSync(new URL(`../contracts/vectors/${name}`, import.meta.url)));

const quotes = load('store-quote.v1.json');
for (const c of quotes.cases) {
  test(`store quote: ${c.name} -> ${c.expect}`, () => {
    const ctx = { ...quotes.context, ...c.context, nowSeconds: parseQuoteTime(quotes.context.now) };
    const r = assessStoreQuote(c.quote, quotes.ingredient, ctx, c.packages);
    assert.equal(r.state, c.expect);
    assert.equal(r.quote !== null, c.expect === 'confirmed');
  });
}

const drafts = load('meal-draft.v1.json');
for (const c of drafts.cases) {
  test(`meal draft: ${c.name} -> ${c.expect}`, () => {
    const ctx = { ...drafts.context, ...c.contextOverride };
    if (c.expect === 'ok') {
      const d = validateMealDraft(c.draft, ctx);
      assert.equal(d.candidates.length, c.shape.candidates);
      assert.equal(d.candidates.filter((x) => x.adapted).length, c.shape.adapted);
    } else {
      assert.throws(() => validateMealDraft(c.draft, ctx), (e) => e instanceof DraftError && e.code === c.expect);
    }
  });
}

test('the candidate bound keeps the 7-dinner search small', () => {
  const choose = (n, k) => { let r = 1; for (let i = 1; i <= k; i++) r = (r * (n - k + i)) / i; return r; };
  assert.equal(DRAFT_LIMITS.maxCandidates, 8);
  assert.equal(choose(DRAFT_LIMITS.maxCandidates + 7 - 1, 7), 3432);
});

test('the sample catalog fits the gateway request limits', () => {
  const body = {
    schemaVersion: 1, request: 'quick dinners', people: 2, dinners: 5, excludedIngredientIds: [],
    ingredients: catalog.ingredients.map((i) => ({ id: i.id, name: i.name, unit: i.unit })),
    recipes: catalog.recipes.map((r) => ({ id: r.id, name: r.name, servings: r.servings, ingredients: r.ingredients })),
  };
  assert.equal(validateDraftRequest(body), body);
  assert.throws(() => validateDraftRequest({ ...body, model: 'any-expensive-model' }), /Unknown field model/);
  assert.throws(() => validateDraftRequest({ ...body, url: 'http://example.test' }), /Unknown field url/);
  assert.throws(() => validateDraftRequest({ ...body, request: 'x'.repeat(501) }), /request must be/);
});

test('validateMealDraft refuses an ambiguous context with duplicate ids', () => {
  const draft = { schemaVersion: 1, interpretation: 'x', excludedIngredientIds: [], candidates: [{ recipeId: 'a', reason: 'y', adaptation: null }] };
  const ingredients = [{ id: 'i', name: 'I', unit: 'g' }];
  const recipe = { id: 'a', name: 'A', servings: 2, ingredients: [{ ingredientId: 'i', qty: 1 }] };
  const code = (ctx) => { try { validateMealDraft(draft, ctx); return 'ok'; } catch (e) { return e.code; } };
  assert.equal(code({ ingredients, recipes: [recipe] }), 'ok');
  assert.equal(code({ ingredients, recipes: [recipe, recipe] }), 'invalid_context');
  assert.equal(code({ ingredients: [...ingredients, ...ingredients], recipes: [recipe] }), 'invalid_context');
});

