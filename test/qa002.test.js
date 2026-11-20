// Regression tests for QA-002 findings.
import { test, describe } from 'node:test';
import assert from 'node:assert/strict';
import {
  makeWeek, validateWeek, validateData, importJSON, exportJSON, defaultData, loadData, checkKey, localTodayISO,
} from '../src/store.js';
import { buildCatalog } from '../src/prices.js';
import { basketForSlots } from '../src/meals.js';
import { catalog as sample } from '../data/sample-catalog.js';
import { ValidationError } from '../src/engine.js';

const clone = (x) => JSON.parse(JSON.stringify(x));
const book = {
  rice: { packageQty: 907, priceCents: 250, observedOn: '2026-10-30', store: 'Walmart' },
  eggs: { packageQty: 12, priceCents: 300, observedOn: '2026-10-30', store: 'Walmart' },
};
const recordedWeek = () => makeWeek({
  id: 'r1', name: 'Recorded', savedAt: '2026-11-01T00:00:00Z', priceMode: 'recorded',
  priceCatalog: buildCatalog(sample, 'recorded', book), slots: ['egg-fried-rice', 'egg-fried-rice'],
  people: 2, budgetCents: 5000, pantry: {}, checks: {},
});
const demoWeek = () => makeWeek({
  id: 'd1', name: 'Demo', savedAt: '2026-11-01T00:00:00Z', priceMode: 'demo',
  priceCatalog: buildCatalog(sample, 'demo'), slots: ['lentil-soup', 'turkey-pasta'],
  people: 3, budgetCents: 5000, pantry: {}, checks: {},
});
const prod = (w, id) => w.catalog.ingredients.find((i) => i.id === id).product;
const rejects = (w, re) => assert.throws(() => validateWeek(w), (e) => e instanceof ValidationError && (!re || re.test(e.message)));

describe('QA-002 (2): checklist identity', () => {
  const lineFor = (cat, id) => basketForSlots(cat, { slots: ['egg-fried-rice'], people: 2, budgetCents: 9999, pantry: {} })
    .purchaseLines.find((l) => l.ingredientId === id);

  test('changing a recorded package size with packages still 1 changes the key', () => {
    const a = buildCatalog(sample, 'recorded', { rice: { packageQty: 907, priceCents: 250, observedOn: '2026-10-30', store: 'W' } });
    const b = buildCatalog(sample, 'recorded', { rice: { packageQty: 2000, priceCents: 400, observedOn: '2026-10-30', store: 'W' } });
    const la = lineFor(a, 'rice'); const lb = lineFor(b, 'rice');
    assert.equal(la.packages, 1); assert.equal(lb.packages, 1);
    assert.notEqual(checkKey(la, prod({ catalog: a }, 'rice')), checkKey(lb, prod({ catalog: b }, 'rice')));
  });

  test('demo and recorded items never share a key', () => {
    const d = buildCatalog(sample, 'demo');
    const r = buildCatalog(sample, 'recorded', { rice: { packageQty: 907, priceCents: 199, observedOn: '2026-10-30', store: 'W' } });
    assert.notEqual(checkKey(lineFor(d, 'rice'), prod({ catalog: d }, 'rice')), checkKey(lineFor(r, 'rice'), prod({ catalog: r }, 'rice')));
  });

  test('unknown package sizes key on the quantity still needed', () => {
    const r = buildCatalog(sample, 'recorded', {});
    const l = lineFor(r, 'rice');
    assert.equal(checkKey(l, prod({ catalog: r }, 'rice')), `recorded|rice|unknown-need${l.toBuy}`);
  });
});

describe('QA-002 (4): saved weeks must be semantically consistent', () => {
  test('valid demo and recorded weeks pass', () => {
    validateWeek(clone(demoWeek()));
    validateWeek(clone(recordedWeek()));
  });

  test('recorded week containing demo-sourced products is rejected', () => {
    const w = clone(recordedWeek());
    const demo = buildCatalog(sample, 'demo').ingredients.find((i) => i.id === 'rice').product;
    Object.assign(prod(w, 'rice'), { ...demo });
    rejects(w, /does not match the week's price mode/);
  });

  test('demo week containing recorded products is rejected', () => {
    const w = clone(demoWeek());
    prod(w, 'lentils').source = 'recorded';
    rejects(w, /does not match/);
  });

  test('recorded known price without a date is rejected', () => {
    const w = clone(recordedWeek()); prod(w, 'rice').observedOn = null; rejects(w, /date/);
  });

  test('recorded known price with packageKnown false is rejected', () => {
    const w = clone(recordedWeek()); Object.assign(prod(w, 'rice'), { packageKnown: false }); rejects(w, /package size/);
  });

  test('recorded price dated in the future is rejected', () => {
    const w = clone(recordedWeek()); prod(w, 'rice').observedOn = '2999-01-01'; rejects(w, /future/);
  });

  test('unpriced item with an observation date, or unknown package not stored as 1, is rejected', () => {
    const w = clone(recordedWeek()); prod(w, 'soy-sauce').observedOn = '2026-10-01'; rejects(w, /observation date/);
    const w2 = clone(recordedWeek()); prod(w2, 'soy-sauce').packageQty = 5; rejects(w2, /stored as 1/);
  });

  test('demo product with an observation date is rejected', () => {
    const w = clone(demoWeek()); prod(w, 'lentils').observedOn = '2026-10-01'; rejects(w, /no observation date/);
  });

  test('recipe servings unrelated to the household are rejected', () => {
    const w = clone(demoWeek()); w.catalog.recipes[0].servings = 7; rejects(w, /servings/);
  });

  test('dinner numbers must be sequential and unique', () => {
    const w = clone(demoWeek()); w.catalog.recipes[1].dinner = 1; rejects(w, /dinner/);
  });

  test('recipeIds must match the expanded recipes one-to-one, in order', () => {
    const w = clone(demoWeek()); w.recipeIds = [w.recipeIds[0]]; rejects(w, /one recipe per dinner/);
    const w2 = clone(demoWeek()); w2.recipeIds = w2.recipeIds.slice().reverse(); rejects(w2);
    const w3 = clone(demoWeek()); w3.catalog.recipes[0].id = 'dinner-1:something-else'; w3.recipeIds[0] = 'dinner-1:something-else'; rejects(w3, /does not match its dinner/);
  });

  test('a backup carrying any of these is rejected as a whole', () => {
    const good = { ...defaultData(sample), weeks: [demoWeek()] };
    importJSON(exportJSON(good), sample); // sanity: valid backup passes
    const bad = clone(good); bad.weeks[0].catalog.recipes[0].servings = 99;
    assert.throws(() => importJSON(JSON.stringify(bad), sample), ValidationError);
  });
});

describe('QA-002 (4): future-dated current prices on restore', () => {
  const withBook = (observedOn) => ({ ...defaultData(sample), priceBook: { rice: { packageQty: 907, priceCents: 250, observedOn, store: 'Walmart' } } });

  test('rejected by default using local today', () => {
    assert.throws(() => importJSON(JSON.stringify(withBook('2999-12-31')), sample), /future/);
    assert.throws(() => validateData(withBook('2999-12-31'), sample), ValidationError);
  });

  test('today itself is allowed; an explicit today can be injected', () => {
    validateData(withBook(localTodayISO()), sample);
    assert.throws(() => validateData(withBook('2026-11-02'), sample, { today: '2026-11-01' }), /future/);
    validateData(withBook('2026-11-01'), sample, { today: '2026-11-01' });
  });

  test('localTodayISO uses local calendar fields', () => {
    assert.equal(localTodayISO(new Date(2026, 0, 5, 23, 59)), '2026-01-05');
  });
});

describe('QA-002 (5): fresh start has an empty pantry', () => {
  test('defaultData and a fresh load start with nothing in the pantry', () => {
    assert.deepEqual(defaultData(sample).pantry, {});
    const s = { getItem: () => null, setItem() {} };
    assert.deepEqual(loadData(s, sample).data.pantry, {});
  });
});
