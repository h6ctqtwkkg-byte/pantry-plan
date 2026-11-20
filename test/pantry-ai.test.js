import { test } from 'node:test';
import assert from 'node:assert/strict';
import { catalog } from '../data/sample-catalog.js';
import { validateDraftRequest, DraftError } from '../src/mealDraft.js';
import { buildUserMessage, SYSTEM_PROMPT } from '../gateway/prompt.js';

const request = () => ({
  schemaVersion: 1, request: 'Use my pantry', people: 2, dinners: 3, excludedIngredientIds: [],
  ingredients: catalog.ingredients.map(({ id, name, unit }) => ({ id, name, unit })),
  recipes: structuredClone(catalog.recipes),
});

test('legacy unknown pantry and explicitly empty pantry stay distinct in the prompt', () => {
  const legacy = request();
  validateDraftRequest(legacy);
  assert.ok(!Object.hasOwn(JSON.parse(buildUserMessage(legacy)), 'pantry'));
  const empty = { ...legacy, pantry: [] };
  validateDraftRequest(empty);
  assert.deepEqual(JSON.parse(buildUserMessage(empty)).pantry, []);
});

test('quantified pantry is separate from full recipe requirements and respects known units', () => {
  const body = { ...request(), pantry: [{ ingredientId: 'eggs', unit: 'count', qty: 12 }, { ingredientId: 'rice', unit: 'g', qty: 900 }] };
  const before = JSON.stringify(body);
  validateDraftRequest(body);
  const message = JSON.parse(buildUserMessage(body));
  assert.deepEqual(message.pantry, body.pantry);
  assert.deepEqual(message.allowedRecipes, body.recipes);
  assert.equal(JSON.stringify(body), before);
  assert.match(SYSTEM_PROMPT, /Never subtract pantry amounts/);
});

test('bad, duplicate or injected pantry entries fail rather than being repaired', () => {
  const rice = { ingredientId: 'rice', unit: 'g', qty: 900 };
  const bad = [
    null, {}, 'rice', [rice, rice],
    [{ ...rice, qty: -1 }], [{ ...rice, qty: 0 }], [{ ...rice, qty: 1.5 }],
    [{ ...rice, qty: '900' }], [{ ...rice, qty: true }], [{ ...rice, qty: 10_000_001 }],
    [{ ...rice, unit: 'ml' }], [{ ...rice, ingredientId: 'unknown-food' }],
    [{ ...rice, priceCents: 100 }], Array.from({ length: 61 }, () => rice),
  ];
  for (const pantry of bad) {
    assert.throws(() => validateDraftRequest({ ...request(), pantry }), (e) => e instanceof DraftError && e.code === 'invalid_request', JSON.stringify(pantry));
  }
  assert.doesNotThrow(() => validateDraftRequest({ ...request(), pantry: [{ ...rice, qty: 10_000_000 }] }));
});
