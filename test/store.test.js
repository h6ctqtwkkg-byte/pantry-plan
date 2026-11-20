import { test, describe } from 'node:test';
import assert from 'node:assert/strict';
import {
  defaultData, validateData, loadData, saveData, exportJSON, importJSON, makeWeek, weekBasket, addWeek,
  startNewWeek, STORAGE_KEY,
} from '../src/store.js';
import { buildCatalog, validatePriceEntry } from '../src/prices.js';
import { basketForSlots } from '../src/meals.js';
import { catalog as sample, defaultPantry } from '../data/sample-catalog.js';
import { ValidationError } from '../src/engine.js';

class MemStorage {
  constructor(init = {}) { this.m = new Map(Object.entries(init)); }
  getItem(k) { return this.m.has(k) ? this.m.get(k) : null; }
  setItem(k, v) { this.m.set(k, String(v)); }
}

const week = (over = {}) => makeWeek({
  id: 'w1', name: 'Week of Nov 1', savedAt: '2026-11-01T22:00:00.000Z', priceMode: 'demo',
  priceCatalog: buildCatalog(sample, 'demo'), slots: ['lentil-soup', 'turkey-chili', 'lentil-soup'],
  people: 2, budgetCents: 6000, pantry: { ...defaultPantry }, checks: { 'lentils:1': true }, ...over,
});

describe('persistence', () => {
  test('fresh storage returns defaults (demo mode, no plan)', () => {
    const { data, recovered } = loadData(new MemStorage(), sample, defaultPantry);
    assert.equal(recovered, false);
    assert.equal(data.settings.priceMode, 'demo');
    assert.equal(data.plan, null);
    assert.deepEqual(data.pantry, defaultPantry);
  });

  test('round-trips through storage', () => {
    const s = new MemStorage();
    const d = { ...defaultData(sample, defaultPantry), weeks: [week()] };
    d.plan = { slots: ['lentil-soup'], people: 2, auto: true, createdAt: '2026-11-01T00:00:00Z', past: [] };
    assert.equal(saveData(s, d), true);
    const { data } = loadData(s, sample, defaultPantry);
    assert.deepEqual(data, validateData(d, sample));
  });

  test('corrupt JSON recovers to defaults and keeps a copy of the unreadable text', () => {
    const s = new MemStorage({ [STORAGE_KEY]: '{not json' });
    const { data, recovered } = loadData(s, sample, defaultPantry);
    assert.equal(recovered, true);
    assert.equal(data.plan, null);
    assert.equal(s.getItem(`${STORAGE_KEY}.corrupt`), '{not json');
  });

  test('structurally invalid saved data recovers instead of crashing', () => {
    const bad = { ...defaultData(sample, defaultPantry), pantry: { rice: -5 } };
    const s = new MemStorage({ [STORAGE_KEY]: JSON.stringify(bad) });
    assert.equal(loadData(s, sample, defaultPantry).recovered, true);
  });

  test('storage that throws (private mode) still yields usable defaults', () => {
    const s = { getItem() { throw new Error('denied'); }, setItem() { throw new Error('denied'); } };
    const r = loadData(s, sample, defaultPantry);
    assert.equal(r.storageAvailable, false);
    assert.equal(saveData(s, r.data), false);
  });
});

describe('backup import', () => {
  test('export -> import round trip', () => {
    const d = { ...defaultData(sample, defaultPantry), weeks: [week()] };
    const back = importJSON(exportJSON(d), sample);
    assert.deepEqual(back, validateData(d, sample));
  });

  test('rejects invalid backups atomically with a ValidationError', () => {
    const good = defaultData(sample, defaultPantry);
    const cases = [
      'not json',
      JSON.stringify({ ...good, schema: 'other' }),
      JSON.stringify({ ...good, version: 2 }),
      JSON.stringify({ ...good, settings: { ...good.settings, people: 99 } }),
      JSON.stringify({ ...good, settings: { ...good.settings, priceMode: 'live' } }),
      JSON.stringify({ ...good, pantry: { unicorn: 1 } }),
      JSON.stringify({ ...good, priceBook: { rice: { packageQty: 907, priceCents: 199, observedOn: null, store: 'W' } } }),
      JSON.stringify({ ...good, priceBook: { rice: { packageQty: 907, priceCents: 1.5, observedOn: '2026-10-01', store: 'W' } } }),
      JSON.stringify({ ...good, plan: { slots: [], people: 2, auto: true, createdAt: 'x', past: [] } }),
      JSON.stringify({ ...good, weeks: [{ ...week(), catalog: { ...week().catalog, recipes: [] } }] }),
      JSON.stringify({ ...good, weeks: [week(), week()] }),
    ];
    for (const text of cases) assert.throws(() => importJSON(text, sample), ValidationError, text.slice(0, 80));
  });

  test('a script-like week name is kept as plain text (rendering escapes it)', () => {
    const w = week({ name: '<img src=x onerror=alert(1)>' });
    assert.equal(w.name, '<img src=x onerror=alert(1)>');
  });
});

describe('saved weeks', () => {
  test('imports combined partial cans in a native saved week and preserves older totals', () => {
    const older = week({ slots: ['bean-quesadillas', 'bean-quesadillas'], people: 1, pantry: {} });
    const native = structuredClone(older);
    for (const recipe of native.catalog.recipes) {
      const beans = recipe.ingredients.find((item) => item.ingredientId === 'black-beans');
      beans.partialUnit = { numerator: 1, denominator: 4 };
    }
    const restore = (snapshot) => importJSON(exportJSON({ ...defaultData(sample), weeks: [snapshot] }), sample).weeks[0];
    const beanPackages = (snapshot) => weekBasket(restore(snapshot)).purchaseLines.find((line) => line.ingredientId === 'black-beans').packages;
    assert.equal(beanPackages(older), 2);
    assert.equal(beanPackages(native), 1);

    native.catalog.recipes[0].ingredients.find((item) => item.ingredientId === 'black-beans').partialUnit.denominator = 0;
    assert.throws(() => restore(native), ValidationError);
  });

  test('a saved week reproduces the basket it was saved from', () => {
    const w = week();
    const live = basketForSlots(buildCatalog(sample, 'demo'), {
      slots: ['lentil-soup', 'turkey-chili', 'lentil-soup'], people: 2, budgetCents: 6000, pantry: defaultPantry,
    });
    const b = weekBasket(w);
    assert.equal(b.totals.knownSubtotalCents, live.totals.knownSubtotalCents);
    assert.deepEqual(b.purchaseLines.map((l) => [l.ingredientId, l.packages]), live.purchaseLines.map((l) => [l.ingredientId, l.packages]));
  });

  test('snapshots are isolated from later price, pantry and check changes', () => {
    const pantry = { ...defaultPantry };
    const checks = { a: true };
    const book = { rice: { packageQty: 907, priceCents: 250, observedOn: '2026-10-30', store: 'Walmart' } };
    const w = makeWeek({
      id: 'w2', name: 'Recorded', savedAt: '2026-11-01T00:00:00Z', priceMode: 'recorded',
      priceCatalog: buildCatalog(sample, 'recorded', book), slots: ['egg-fried-rice'], people: 2, budgetCents: 5000, pantry, checks,
    });
    const before = JSON.stringify(w);
    pantry.rice = 0; checks.b = true; book.rice.priceCents = 999;
    assert.equal(JSON.stringify(w), before);
    const rice = w.catalog.ingredients.find((i) => i.id === 'rice');
    if (rice) assert.equal(rice.product.priceCents, 250);
  });

  test('startNewWeek clears plan and checks but keeps pantry, prices and weeks', () => {
    const d = { ...defaultData(sample, defaultPantry), weeks: [week()], checks: { x: true },
      priceBook: { rice: validatePriceEntry({ packageQty: 907, priceCents: 250, observedOn: '2026-10-30', store: 'Walmart' }) },
      plan: { slots: ['lentil-soup'], people: 2, auto: true, createdAt: 'now', past: [] } };
    const n = startNewWeek(d);
    assert.equal(n.plan, null);
    assert.deepEqual(n.checks, {});
    assert.deepEqual(n.pantry, d.pantry); // pantry is not consumed
    assert.deepEqual(n.priceBook, d.priceBook);
    assert.equal(n.weeks.length, 1);
  });

  test('addWeek prepends and enforces a cap', () => {
    let d = defaultData(sample, defaultPantry);
    d = addWeek(d, week());
    assert.equal(d.weeks[0].id, 'w1');
    d.weeks = Array.from({ length: 100 }, (_, i) => ({ ...week(), id: `w${i}` }));
    assert.throws(() => addWeek(d, week({ id: 'new' })), ValidationError);
  });
});

describe('price entries', () => {
  test('validatePriceEntry rules', () => {
    assert.deepEqual(validatePriceEntry({ packageQty: null, priceCents: null, observedOn: null, store: '' }),
      { packageQty: null, priceCents: null, observedOn: null, store: 'Walmart' });
    assert.throws(() => validatePriceEntry({ packageQty: 0, priceCents: null, observedOn: null }), ValidationError);
    assert.throws(() => validatePriceEntry({ packageQty: 10, priceCents: 100, observedOn: null }), ValidationError);
    assert.throws(() => validatePriceEntry({ packageQty: null, priceCents: 100, observedOn: '2026-10-01' }), ValidationError);
    assert.throws(() => validatePriceEntry({ packageQty: 10, priceCents: 100, observedOn: '2026-02-30' }), ValidationError);
    assert.throws(() => validatePriceEntry({ packageQty: 10, priceCents: 100, observedOn: '2026-12-01' }, { today: '2026-11-01' }), ValidationError);
    assert.throws(() => validatePriceEntry({ packageQty: 10, priceCents: 100, observedOn: '2026-10-01', store: 'x'.repeat(41) }), ValidationError);
  });
});
