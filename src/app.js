// Easy Dinners UI. All arithmetic lives in engine/meals/planner; this file renders and
// handles input. Every user-provided string is escaped before it reaches innerHTML.
import { parseMoneyToCents, parseWholeQuantity, formatCents, ValidationError } from './engine.js';
import { commit, undo, canUndo } from './plan.js';
import { DINNER_LIMITS, basketForSlots, swapSlot } from './meals.js';
import { planDinners } from './planner.js';
import { buildCatalog, validatePriceEntry, DEFAULT_STORE_LABEL, cleanLabel } from './prices.js';
import {
  loadData, saveData, exportJSON, importJSON, makeWeek, weekBasket, addWeek, startNewWeek, defaultData, STORAGE_KEY, checkKey,
} from './store.js';
import { catalog as sample } from '../data/sample-catalog.js';

// ---------- state ----------
const storage = (() => { try { return window.localStorage; } catch { return null; } })();
const loaded = loadData(storage, sample); // fresh installs start with an empty pantry
let data = loaded.data;
const flags = { recovered: loaded.recovered, storageOk: loaded.storageAvailable && !!storage, saveFailed: false, updateReady: false, offline: !navigator.onLine };
const ui = { lastRun: null, errors: {}, confirmDelete: null, confirmReset: false, importMsg: null, installEvent: null };
const recipeById = new Map(sample.recipes.map((r) => [r.id, r]));
const ingById = new Map(sample.ingredients.map((i) => [i.id, i]));

function persist() {
  const ok = storage ? saveData(storage, data) : false;
  if (ok === flags.saveFailed) { flags.saveFailed = !ok; renderBanners(); }
}

// ---------- helpers ----------
const esc = (s) => String(s ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
const unitLabel = (u) => (u === 'count' ? 'ct' : u);
const qty = (n, u) => `${n.toLocaleString('en-US')} ${unitLabel(u)}`;
const todayISO = () => { const d = new Date(); return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`; };
const fmtDate = (iso) => { const [y, m, d] = iso.split('-').map(Number); return new Date(y, m - 1, d).toLocaleDateString('en-US', { month: 'short', day: 'numeric', year: 'numeric' }); };
const fmtDateTime = (s) => new Date(s).toLocaleString('en-US', { month: 'short', day: 'numeric', year: 'numeric', hour: 'numeric', minute: '2-digit' });
const centsToInput = (c) => (c === null || c === undefined ? '' : (c / 100).toFixed(2));
const priceCatalog = () => buildCatalog(sample, data.settings.priceMode, data.priceBook);
const allowedIds = () => sample.recipes.map((r) => r.id).filter((id) => !data.settings.excludedRecipeIds.includes(id));
const main = document.getElementById('main');
const live = document.getElementById('live');
function announce(msg) { live.textContent = ''; setTimeout(() => { live.textContent = msg; }, 40); }
const newId = () => (crypto.randomUUID ? crypto.randomUUID() : `w-${Date.now()}-${Math.random().toString(36).slice(2)}`);

function currentBasket() {
  if (!data.plan) return null;
  return basketForSlots(priceCatalog(), { slots: data.plan.slots, people: data.plan.people, budgetCents: data.settings.budgetCents, pantry: data.pantry });
}
function planNeedsUpdate() {
  return data.plan !== null && (data.plan.people !== data.settings.people || data.plan.slots.length !== data.settings.dinners);
}

function invalidPantryNames() {
  return Object.keys(ui.errors).filter((key) => key.startsWith('pantry:'))
    .map((key) => ingById.get(key.slice(7)).name);
}
// Everything the planner's result depends on. Its optimisation claims are only shown
// while this still matches the inputs it ran with (no swaps, pantry, budget, recipe or price edits since).
function planSignature() {
  return JSON.stringify({
    slots: data.plan?.slots ?? null, people: data.plan?.people ?? null, budget: data.settings.budgetCents,
    pantry: data.pantry, allowed: allowedIds(), mode: data.settings.priceMode,
    prices: data.settings.priceMode === 'recorded' ? data.priceBook : null,
  });
}
const currentRun = () => (ui.lastRun && ui.lastRun.sig === planSignature() ? ui.lastRun : null);

// ---------- routing ----------
const TABS = [
  ['plan', 'Plan', '<path d="M4 6h16M4 12h10M4 18h7"/>'],
  ['shop', 'Shop', '<path d="M5 7h14l-1.5 11h-11z"/><path d="M9 7a3 3 0 0 1 6 0"/>'],
  ['pantry', 'Pantry', '<rect x="5" y="4" width="14" height="16" rx="2"/><path d="M5 12h14M10 8h4M10 16h4"/>'],
  ['prices', 'Prices', '<path d="M4 12l8-8h8v8l-8 8z"/><circle cx="15.5" cy="8.5" r="1.5"/>'],
  ['weeks', 'Weeks', '<rect x="4" y="5" width="16" height="15" rx="2"/><path d="M4 10h16M9 3v4M15 3v4"/>'],
];
const VIEWS = ['plan', 'shop', 'pantry', 'prices', 'weeks', 'settings'];
function route() {
  const [view, arg] = (location.hash.replace(/^#/, '') || 'plan').split('/');
  return { view: VIEWS.includes(view) ? view : 'plan', arg: arg ? decodeURIComponent(arg) : null };
}
function renderNav() {
  const { view } = route();
  const cur = (id) => (id === view ? ' aria-current="page"' : '');
  document.querySelector('.tabs-desktop').innerHTML = TABS.map(([id, label]) => `<a href="#${id}"${cur(id)}>${label}</a>`).join('');
  document.querySelector('.tabs-mobile').innerHTML = TABS.map(([id, label, icon]) =>
    `<a href="#${id}"${cur(id)}><svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">${icon}</svg>${label}</a>`).join('');
  const s = document.getElementById('settings-link');
  if (view === 'settings') s.setAttribute('aria-current', 'page'); else s.removeAttribute('aria-current');
}

function renderBanners() {
  const b = [];
  if (flags.offline) b.push('<div class="banner offline" role="status">You\'re offline. Easy Dinners keeps working from this device\'s saved copy.</div>');
  if (flags.updateReady) b.push('<div class="banner offline" role="status"><span>An updated version of Easy Dinners is ready.</span><button type="button" data-action="apply-update">Reload to update</button></div>');
  if (flags.recovered) b.push('<div class="banner warn" role="alert"><span>Saved data on this device couldn\'t be read, so Easy Dinners started fresh. The unreadable copy was kept on this device.</span><button type="button" data-action="dismiss-recovered">Dismiss</button></div>');
  if (!flags.storageOk || flags.saveFailed) b.push('<div class="banner warn" role="alert">This browser isn\'t letting Easy Dinners save. Changes will be lost when you close it. Export a backup in Settings.</div>');
  if (data.settings.priceMode === 'demo') b.push('<div class="banner sample"><span>Demo prices are fictional, not from any store. Recipes are unvalidated samples.</span><a href="#prices">Use my prices</a></div>');
  document.getElementById('banners').innerHTML = b.join('');
}

// ---------- shared rendering ----------
function lineHTML(l, product, mode) {
  const amount = l.priceStatus === 'missing'
    ? `<span class="tag">${mode === 'recorded' ? 'price not recorded' : 'price missing'}</span>`
    : formatCents(l.lineTotalCents);
  const buy = product.packageKnown
    ? `Buying ${qty(l.purchasedQty, l.unit)}: ${l.packages} × ${esc(product.label)}${l.priceStatus === 'known' ? ` @ ${formatCents(l.unitPriceCents)}` : ''}`
    : `Need to buy ${qty(l.toBuy, l.unit)}. Package size not recorded`;
  const need = `Recipes need ${qty(l.needed, l.unit)}${l.pantryUsed ? ` · ${qty(l.pantryUsed, l.unit)} from pantry · ${qty(l.toBuy, l.unit)} from this purchase` : ''}${product.packageKnown && l.purchasedLeftover ? ` · ${qty(l.purchasedLeftover, l.unit)} of purchase left over` : ''}`;
  const seen = product.source === 'recorded' && product.observedOn ? `<div class="detail">Price you recorded ${esc(fmtDate(product.observedOn))} at ${esc(product.store)}</div>` : '';
  return `<div class="line">
    <div class="line-top"><span class="name">${esc(l.name)}</span><span class="amt">${amount}</span></div>
    <div class="detail buy">${buy}</div><div class="detail">${need}</div>${seen}
  </div>`;
}

function statusHTML(basket, { lastRun, inPlan }) {
  const { budget, totals } = basket;
  const missing = totals.missingPriceIngredients.map(esc).join(', ');
  if (budget.status === 'within') {
    return `<div class="status good" role="status"><span class="big">${formatCents(budget.remainingCents)} under budget</span>
      Basket ${formatCents(totals.subtotalCents)} of ${formatCents(budget.budgetCents)}, before tax and fees.</div>`;
  }
  if (budget.status === 'over') {
    const why = inPlan && lastRun?.status === 'over'
      ? '<p>No complete plan from these recipes fits the budget. This is the cheapest full plan; every dinner is kept.</p>'
      : '<p>Every dinner is kept. Swap a dinner, add pantry items, or raise the budget.</p>';
    return `<div class="status bad" role="status"><span class="big">Over budget by ${formatCents(budget.overByCents)}</span>
      Basket ${formatCents(totals.subtotalCents)} vs ${formatCents(budget.budgetCents)} budget.${why}</div>`;
  }
  const action = inPlan ? '<a class="btn" href="#prices">Record prices</a>' : '';
  if (budget.status === 'over_at_least') {
    return `<div class="status bad" role="status"><span class="big">Over budget by at least ${formatCents(budget.overByCents)}</span>
      Known items already total ${formatCents(totals.knownSubtotalCents)}. No price for: ${missing}, so the final total may be higher.${action}</div>`;
  }
  const none = inPlan && lastRun?.status === 'unknown'
    ? '<p>No combination of the allowed recipes can be fully priced yet, so the planner picked the one with the fewest unpriced items.</p>' : '';
  return `<div class="status unknown" role="status"><span class="big">Can't confirm the total</span>
    Known items ${formatCents(totals.knownSubtotalCents)} of ${formatCents(budget.budgetCents)}. No price for: ${missing}. Unknown prices are never counted as $0.${none}${action}</div>`;
}

function figuresHTML(basket, people, dinners) {
  const t = basket.totals;
  return `<dl class="figures">
    <div class="figure"><dt>${t.subtotalCents === null ? 'Known items' : 'Basket'}</dt><dd>${formatCents(t.knownSubtotalCents)}</dd></div>
    <div class="figure"><dt>Budget</dt><dd>${formatCents(basket.budget.budgetCents)}</dd></div>
    <div class="figure"><dt>Dinners</dt><dd>${dinners}</dd></div>
    <div class="figure"><dt>People</dt><dd>${people}</dd></div>
  </dl>
  <p class="reconcile">Purchased food used ${formatCents(t.purchasedCostUsedCents)} + purchased food left over ${formatCents(t.purchasedValueLeftCents)} = ${formatCents(t.knownSubtotalCents)}${t.subtotalCents === null ? ' known items' : ''}. Pantry food is counted by quantity, not cost. Tax, fees and deposits are not included.</p>`;
}

function basketDetailHTML(basket, productOf, mode) {
  const lines = basket.purchaseLines.map((l) => lineHTML(l, productOf(l.ingredientId), mode)).join('');
  const pantry = basket.pantryUsage.length
    ? `<ul class="kv">${basket.pantryUsage.map((p) => `<li><span>${esc(p.name)}</span><span>use ${qty(p.used, p.unit)} · ${qty(p.remaining, p.unit)} left</span></li>`).join('')}</ul>`
    : '<p class="small">No pantry items used.</p>';
  const left = basket.leftovers.filter((x) => productOf(x.ingredientId).packageKnown);
  const leftovers = left.length
    ? `<ul class="kv">${left.map((p) => `<li><span>${esc(p.name)}</span><span>${qty(p.qty, p.unit)}</span></li>`).join('')}</ul>`
    : '<p class="small">None.</p>';
  return `
    <section class="card"><div class="card-head"><h2>Basket</h2><span class="small">${basket.purchaseLines.length} items · whole packages</span></div>${lines || '<p class="small">Nothing to buy. Your pantry covers these dinners.</p>'}</section>
    <div class="rows cols">
      <section class="card"><h3>From your pantry</h3>${pantry}</section>
      <section class="card"><h3>Purchased leftovers</h3>${leftovers}</section>
    </div>`;
}

function checklistHTML(basket, productOf, checks, scope) {
  const items = basket.purchaseLines.map((l) => {
    const p = productOf(l.ingredientId);
    const k = checkKey(l, p);
    const what = p.packageKnown ? `${l.packages} × ${esc(p.label)}` : `${qty(l.toBuy, l.unit)} (package size not recorded)`;
    const price = l.priceStatus === 'missing' ? 'no price' : formatCents(l.lineTotalCents);
    return `<label class="check-row"><input type="checkbox" data-check="${esc(k)}" data-scope="${esc(scope)}" ${checks[k] ? 'checked' : ''}>
      <span>${esc(l.name)}<span class="meta">${what} · ${price}</span></span></label>`;
  }).join('');
  const done = basket.purchaseLines.filter((l) => checks[checkKey(l, productOf(l.ingredientId))]).length;
  const n = basket.purchaseLines.length;
  return `<div class="progress" aria-hidden="true"><div style="width:${n ? Math.round((done / n) * 100) : 0}%"></div></div>
    <p class="small" aria-live="polite">${done} of ${n} picked up · saved on this device</p>${items}
    <button type="button" class="btn-quiet" data-action="clear-checks" data-scope="${esc(scope)}">Clear checks</button>`;
}

// ---------- views ----------
function stepper(id, label, value, min, max) {
  return `<div class="field"><span class="field-label" id="${id}-label">${label}</span>
    <div class="stepper" role="group" aria-labelledby="${id}-label">
      <button type="button" data-step="${id}" data-delta="-1" aria-label="Fewer ${label.toLowerCase()}" ${value <= min ? 'disabled' : ''}>−</button>
      <output id="${id}-value" aria-live="polite">${value}</output>
      <button type="button" data-step="${id}" data-delta="1" aria-label="More ${label.toLowerCase()}" ${value >= max ? 'disabled' : ''}>+</button>
    </div></div>`;
}

function viewPlan() {
  const s = data.settings;
  const excluded = new Set(s.excludedRecipeIds);
  const recipeChecks = sample.recipes.map((r) => `<label class="check-row"><input type="checkbox" data-allow="${esc(r.id)}" ${excluded.has(r.id) ? '' : 'checked'}>
    <span>${esc(r.name)}<span class="meta">Sample recipe, unvalidated</span></span></label>`).join('');
  const inputs = `
    <section class="card sticky">
      <h2>Your week</h2>
      <div class="two-up">${stepper('people', 'People', s.people, DINNER_LIMITS.minPeople, DINNER_LIMITS.maxPeople)}${stepper('dinners', 'Dinners', s.dinners, DINNER_LIMITS.minDinners, DINNER_LIMITS.maxDinners)}</div>
      <div class="field"><label for="budget">Grocery budget for these dinners</label>
        <div class="money"><span aria-hidden="true">$</span><input type="text" id="budget" inputmode="decimal" autocomplete="off" value="${esc(ui.errors.budgetRaw ?? centsToInput(s.budgetCents))}" aria-invalid="${ui.errors.budget ? 'true' : 'false'}" aria-describedby="budget-err"></div></div>
      <details class="recipes"><summary>Recipes the planner may use (${allowedIds().length} of ${sample.recipes.length})</summary>${recipeChecks}</details>
      <p class="small">Prices: <strong>${s.priceMode === 'demo' ? 'Demo (fictional)' : 'My recorded prices'}</strong> · <a href="#prices">change</a></p>
      <button type="button" class="btn-primary" data-action="auto-plan">Plan my dinners</button>
      <p class="error" id="budget-err" aria-live="polite">${esc(ui.errors.budget ?? '')}</p>
      <p class="error" role="alert">${esc(ui.errors.plan ?? '')}${ui.errors.planLink ? ' <a href="#pantry">Go to Pantry</a>' : ''}</p>
    </section>`;

  return `<div class="page-head"><h1 tabindex="-1">Plan this week's dinners</h1>
    <p class="lede">Set your dinner budget and use what you already have. Your list shows how many packages to buy.</p></div>
    <div class="grid-2 plan-layout">${inputs}<div class="plan-results">${planResults(s)}</div></div>`;
}

function planResults(s) {
  let results;
  if (!data.plan) {
    results = '';
  } else {
    let basket = null;
    try { basket = currentBasket(); } catch (e) { if (!(e instanceof ValidationError)) throw e; }
    if (!basket) {
      results = '<section class="card"><p class="error">This plan can\'t be priced with the current settings. Plan again.</p></section>';
    } else {
      const p = data.plan;
      const stale = planNeedsUpdate();
      const allowed = allowedIds();
      const dinners = p.slots.map((rid, i) => {
        const opts = sample.recipes.filter((r) => r.id !== rid && allowed.includes(r.id))
          .map((r) => `<option value="${esc(r.id)}">${esc(r.name)}</option>`).join('');
        return `<li class="dinner"><div class="num">Dinner ${i + 1}</div><div class="title">${esc(recipeById.get(rid).name)}</div>
          <div class="small">Serves ${p.people} · <span class="tag">sample</span></div>
          ${opts ? `<div class="swap"><label class="visually-hidden" for="swap-${i}">Swap dinner ${i + 1} for</label>
            <select id="swap-${i}"><option value="">Swap for…</option>${opts}</select>
            <button type="button" data-swap="${i}">Swap</button></div>` : ''}</li>`;
      }).join('');
      const cat = priceCatalog();
      const productOf = (id) => cat.ingredients.find((x) => x.id === id).product;
      results = `<div class="stack">
        ${stale
          ? `<div class="banner warn" role="status">This plan is for ${p.people} ${p.people === 1 ? 'person' : 'people'} and ${p.slots.length} ${p.slots.length === 1 ? 'dinner' : 'dinners'}. Plan again to update your shopping list.</div>`
          : '<a class="btn btn-primary" href="#shop">Open shopping list</a>'}
        ${statusHTML(basket, { lastRun: currentRun(), inPlan: true })}
        <section class="card">${figuresHTML(basket, p.people, p.slots.length)}</section>
        <section class="card"><div class="card-head"><h2>Dinners</h2>${p.past.length ? '<button type="button" data-action="undo">Undo swap</button>' : ''}</div>
          <ul class="dinners">${dinners}</ul>
          <p class="small">Quantities scale to your household and round up. Recipes are unvalidated samples with no cooking instructions or nutrition claims.</p>
          <p class="error" role="alert">${esc(ui.errors.swap ?? '')}</p></section>
        ${basketDetailHTML(basket, productOf, s.priceMode)}
        <section class="card"><div class="btn-row">
          <a class="btn" href="#weeks">Save this week</a>
          <button type="button" data-action="new-week">Start a new week</button></div></section>
      </div>`;
    }
  }
  return results;
}

function viewShop() {
  const stale = planNeedsUpdate();
  const invalidPantry = invalidPantryNames();
  if (data.plan && (stale || invalidPantry.length)) {
    const message = invalidPantry.length
      ? `Fix the pantry amount for ${invalidPantry.map(esc).join(', ')} to update the shopping list.`
      : 'Plan dinners for your current household size and dinner count to update the shopping list.';
    return `<div class="page-head"><h1 tabindex="-1">Update your shopping list</h1></div>
      <section class="card empty"><p>${message}</p>${invalidPantry.length
        ? '<a class="btn" href="#pantry">Go to Pantry</a>'
        : '<a class="btn" href="#plan">Go to Plan</a>'}</section>`;
  }
  let basket = null;
  try { basket = currentBasket(); } catch { basket = null; }
  if (!basket || basket.purchaseLines.length === 0) {
    return `<div class="page-head"><p class="eyebrow">Shopping list</p><h1 tabindex="-1">Nothing to buy yet</h1></div>
      <section class="card empty"><p>${data.plan ? 'Your pantry covers this plan.' : 'Plan your dinners first.'}</p><a class="btn" href="#plan">Go to plan</a></section>`;
  }
  const cat = priceCatalog();
  const productOf = (id) => cat.ingredients.find((x) => x.id === id).product;
  const total = basket.totals.subtotalCents === null ? `${formatCents(basket.totals.knownSubtotalCents)} known` : formatCents(basket.totals.subtotalCents);
  const { people, slots } = data.plan;
  return `<div class="page-head"><h1 tabindex="-1">Shopping list</h1>
    <p class="lede">${slots.length} ${slots.length === 1 ? 'dinner' : 'dinners'} for ${people} ${people === 1 ? 'person' : 'people'} · ${total}. Check items off as you shop.</p></div>
    <div class="grid-2"><section class="card">${checklistHTML(basket, productOf, data.checks, 'current')}</section>
    <div class="stack">${statusHTML(basket, { inPlan: false })}<section class="card"><p class="small">Checking items off doesn't change your pantry. Update quantities in Pantry after you shop or cook.</p><a class="btn" href="#weeks">Save this week</a></section></div></div>`;
}

function viewPantry() {
  const rows = sample.ingredients.map((ing) => {
    const id = esc(ing.id);
    const err = ui.errors[`pantry:${ing.id}`];
    const val = ui.errors[`pantryRaw:${ing.id}`] ?? (data.pantry[ing.id] ? String(data.pantry[ing.id]) : '');
    return `<div class="pantry-row"><label for="p-${id}">${esc(ing.name)}</label>
      <div class="unit-input"><input type="text" id="p-${id}" data-pantry="${id}" inputmode="numeric" autocomplete="off" value="${esc(val)}" aria-invalid="${err ? 'true' : 'false'}" aria-describedby="pe-${id}"><span>${unitLabel(ing.unit)}</span></div>
      <p class="error" id="pe-${id}">${esc(err ?? '')}</p></div>`;
  }).join('');
  return `<div class="page-head"><p class="eyebrow">Pantry</p><h1 tabindex="-1">What you already have</h1>
    <p class="lede">Whole numbers in grams (g), millilitres (ml) or count (ct). Blank means none. Saved as you go.</p></div>
    <div class="grid-2"><section class="card">${rows}</section>
    <section class="card sticky"><h3>How the pantry is used</h3><p class="small">Easy Dinners uses what you have before buying more and shows what's left. It never reduces your pantry automatically, so update it here after you shop or cook.</p></section></div>`;
}

function viewPrices() {
  const mode = data.settings.priceMode;
  const seg = `<fieldset class="segmented"><legend class="visually-hidden">Price source</legend>
    <label><input type="radio" name="mode" value="demo" ${mode === 'demo' ? 'checked' : ''}>Demo prices</label>
    <label><input type="radio" name="mode" value="recorded" ${mode === 'recorded' ? 'checked' : ''}>My recorded prices</label></fieldset>`;
  let body;
  if (mode === 'demo') {
    body = `<section class="card"><div class="card-head"><h2>Demo prices</h2><span class="tag">fictional</span></div>
      <p class="small">Made-up prices from a fictional store, for trying the app. They are not real and are never used in My recorded prices mode.</p>
      <ul class="kv">${sample.ingredients.map((i) => `<li><span>${esc(i.name)}<span class="small"> · ${esc(i.product.label)}</span></span><span>${i.product.priceCents === null ? 'no price' : formatCents(i.product.priceCents)}</span></li>`).join('')}</ul></section>`;
  } else {
    const recorded = sample.ingredients.filter((i) => data.priceBook[i.id]?.priceCents != null).length;
    const cards = sample.ingredients.map((ing) => {
      const e = data.priceBook[ing.id] ?? { packageQty: null, priceCents: null, observedOn: null, store: data.settings.store };
      const err = ui.errors[`price:${ing.id}`];
      const st = e.priceCents != null
        ? `${formatCents(e.priceCents)} for ${qty(e.packageQty, ing.unit)}, seen ${esc(fmtDate(e.observedOn))} at ${esc(e.store)}`
        : e.packageQty ? `Package ${qty(e.packageQty, ing.unit)}, price not recorded` : 'Not recorded';
      const id = esc(ing.id);
      return `<form class="card flat price-card" data-price-form="${id}" novalidate>
        <div class="card-head"><h3>${esc(ing.name)}</h3><span class="small">unit: ${unitLabel(ing.unit)}</span></div>
        <p class="status-line ${e.priceCents != null ? '' : 'small'}">${st}</p>
        <div class="price-grid">
          <div class="field"><label for="pq-${id}">Package size</label><div class="unit-input"><input type="text" id="pq-${id}" name="packageQty" inputmode="numeric" value="${esc(e.packageQty ?? '')}"><span>${unitLabel(ing.unit)}</span></div></div>
          <div class="field"><label for="pp-${id}">Price</label><div class="money"><span aria-hidden="true">$</span><input type="text" id="pp-${id}" name="price" inputmode="decimal" value="${esc(centsToInput(e.priceCents))}"></div></div>
          <div class="field"><label for="pd-${id}">Date you saw it</label><input type="date" id="pd-${id}" name="observedOn" max="${todayISO()}" value="${esc(e.observedOn ?? '')}"></div>
          <div class="field"><label for="ps-${id}">Store</label><input type="text" id="ps-${id}" name="store" maxlength="40" value="${esc(e.store ?? DEFAULT_STORE_LABEL)}"></div>
        </div>
        <p class="error" role="alert">${esc(err ?? '')}</p>
        <div class="btn-row" style="margin-top:10px"><button type="submit">Save</button>${data.priceBook[ing.id] ? `<button type="button" class="btn-quiet" data-clear-price="${id}">Clear</button>` : ''}</div>
      </form>`;
    }).join('');
    body = `<section class="card"><h2>My recorded prices</h2>
      <p class="small">${recorded} of ${sample.ingredients.length} items priced. Anything not recorded stays unknown; demo prices are never filled in. A price is what you saw on that date, not a live price. Stored only on this device.</p></section>
      <div class="rows cols">${cards}</div>`;
  }
  return `<div class="page-head"><p class="eyebrow">Prices</p><h1 tabindex="-1">Where prices come from</h1>
    <p class="lede">Automatic store pricing isn't connected yet. Use demo prices to explore, or record prices you've seen to plan with real numbers.</p></div>
    <div class="stack">${seg}${body}</div>`;
}

function viewWeeks(arg) {
  if (arg) {
    const w = data.weeks.find((x) => x.id === arg);
    if (!w) return '<div class="page-head"><h1 tabindex="-1">Week not found</h1></div><a class="btn" href="#weeks">All weeks</a>';
    const basket = weekBasket(w);
    const productOf = (id) => w.catalog.ingredients.find((x) => x.id === id).product;
    const del = ui.confirmDelete === w.id
      ? `<button type="button" class="btn-danger" data-delete-week="${esc(w.id)}" data-confirm="1">Tap again to delete</button>`
      : `<button type="button" class="btn-danger" data-delete-week="${esc(w.id)}">Delete week</button>`;
    return `<div class="page-head"><p class="eyebrow"><a href="#weeks">Saved weeks</a></p><h1 tabindex="-1">${esc(w.name)}</h1>
      <p class="lede">Saved ${esc(fmtDateTime(w.savedAt))} · ${w.priceMode === 'demo' ? 'demo prices (fictional)' : 'recorded prices'} · ${w.people} ${w.people === 1 ? 'person' : 'people'} · ${w.recipeIds.length} dinners</p></div>
      <div class="grid-2"><div class="stack sticky">${statusHTML(basket, { inPlan: false })}
        <section class="card"><h3>Dinners</h3><ol class="steps">${w.catalog.recipes.map((r) => `<li>${esc(r.name)}</li>`).join('')}</ol></section>
        <section class="card"><h3>Checklist</h3>${checklistHTML(basket, productOf, w.checks, w.id)}</section>
        <section class="card">${del}</section></div>
      <div class="stack"><section class="card">${figuresHTML(basket, w.people, w.recipeIds.length)}</section>${basketDetailHTML(basket, productOf, w.priceMode)}</div></div>`;
  }
  const defaultName = `Week of ${new Date().toLocaleDateString('en-US', { month: 'short', day: 'numeric' })}`;
  const save = data.plan
    ? `<form class="card" data-form="save-week" novalidate><h2>Save this week</h2>
        <div class="field"><label for="week-name">Name</label><input type="text" id="week-name" name="name" maxlength="80" value="${esc(defaultName)}"></div>
        <p class="small">Saves the dinners, the prices used, your pantry at this moment, the basket and checklist. Later changes won't alter it.</p>
        <p class="error" role="alert">${esc(ui.errors.week ?? '')}</p><button type="submit" class="btn-primary">Save week</button></form>`
    : '<section class="card"><p class="small">Make a plan first to save a week.</p><a class="btn" href="#plan">Go to plan</a></section>';
  const list = data.weeks.length
    ? data.weeks.map((w) => {
      const b = weekBasket(w);
      const total = b.totals.subtotalCents === null ? `${formatCents(b.totals.knownSubtotalCents)} known` : formatCents(b.totals.subtotalCents);
      return `<section class="card week-item"><div><div class="title">${esc(w.name)}</div><div class="small">${esc(fmtDateTime(w.savedAt))} · ${w.recipeIds.length} dinners · ${total}${w.priceMode === 'demo' ? ' · demo' : ''}</div></div>
        <a class="btn" href="#weeks/${encodeURIComponent(w.id)}">Open</a></section>`;
    }).join('')
    : '<section class="card empty"><p>No saved weeks yet.</p></section>';
  return `<div class="page-head"><p class="eyebrow">Weeks</p><h1 tabindex="-1">Saved shopping weeks</h1>
    <p class="lede">Snapshots of past plans, kept on this device. Opening one never changes your current plan.</p></div>
    <div class="grid-2"><div class="sticky">${save}</div><div class="stack">${list}</div></div>`;
}

function isStandalone() {
  return window.matchMedia?.('(display-mode: standalone)').matches || window.navigator.standalone === true;
}

function viewSettings() {
  const install = isStandalone()
    ? '<p>Easy Dinners is open as an installed app.</p>'
    : `${ui.installEvent ? '<button type="button" data-action="install">Install Easy Dinners</button>' : ''}
      <ol class="steps"><li><strong>Chrome or Edge on a computer:</strong> the install icon in the address bar, or menu → Install Easy Dinners.</li>
      <li><strong>iPhone or iPad (Safari):</strong> Share → Add to Home Screen.</li>
      <li><strong>Android (Chrome):</strong> menu → Install app or Add to Home screen.</li></ol>
      <p class="small">This preview runs from this computer only (127.0.0.1), so a phone can't reach it yet. Installing on a phone needs hosting, a later step.</p>`;
  const reset = ui.confirmReset
    ? '<button type="button" class="btn-danger" data-action="reset" data-confirm="1">Tap again to erase everything</button>'
    : '<button type="button" class="btn-danger" data-action="reset">Erase all data on this device</button>';
  return `<div class="page-head"><p class="eyebrow">Settings</p><h1 tabindex="-1">Settings</h1></div>
    <div class="rows cols">
      <form class="card" data-form="store" novalidate><h2>Default store label</h2>
        <p class="small">Used for new recorded prices. It's only a label for your notes, not a connection to or affiliation with that store.</p>
        <div class="field"><label for="store-label">Store</label><input type="text" id="store-label" name="store" maxlength="40" value="${esc(data.settings.store)}"></div>
        <p class="error" role="alert">${esc(ui.errors.store ?? '')}</p><button type="submit">Save</button></form>
      <section class="card"><h2>Backup</h2>
        <p class="small">Everything is stored only in this browser. Export a JSON backup file to keep a copy. Restoring replaces current data only if the whole file is valid.</p>
        <div class="btn-row"><button type="button" data-action="export">Export backup</button>
        <button type="button" data-action="pick-import">Restore from file</button></div>
        <input type="file" id="import-file" accept="application/json,.json" hidden>
        <p class="${ui.importMsg?.ok ? 'small' : 'error'}" role="status">${esc(ui.importMsg?.text ?? '')}</p></section>
      <section class="card"><h2>Install</h2>${install}</section>
      <section class="card"><h2>About this version</h2>
        <p class="small">Local-first: no account, no server, no store connection. Recipes are unvalidated samples with no nutrition or allergy information. Prices are either fictional demo values or prices you recorded. Totals exclude tax, fees and deposits.</p>${reset}</section>
    </div>`;
}

// ---------- render ----------
const TITLES = { plan: 'Plan', shop: 'Shop', pantry: 'Pantry', prices: 'Prices', weeks: 'Weeks', settings: 'Settings' };
function render({ focus = false } = {}) {
  const { view, arg } = route();
  renderNav();
  renderBanners();
  main.innerHTML = { plan: viewPlan, shop: viewShop, pantry: viewPantry, prices: viewPrices, weeks: () => viewWeeks(arg), settings: viewSettings }[view]();
  document.title = `${TITLES[view]} · Easy Dinners`;
  if (focus) { main.querySelector('h1')?.focus(); window.scrollTo(0, 0); }
}
window.addEventListener('hashchange', () => { ui.confirmDelete = null; ui.confirmReset = false; render({ focus: true }); });

// ---------- actions ----------
function runPlanner() {
  const s = data.settings;
  delete ui.errors.plan; delete ui.errors.planLink;
  if (ui.errors.budget) { main.querySelector('#budget')?.focus(); return; }
  // Never plan with the last saved pantry while a typed pantry value is invalid.
  const badPantry = invalidPantryNames();
  if (badPantry.length) {
    ui.errors.plan = `Fix the pantry amount for ${badPantry.join(', ')} before planning.`;
    ui.errors.planLink = true; render(); return;
  }
  const res = planDinners(priceCatalog(), { people: s.people, dinners: s.dinners, budgetCents: s.budgetCents, pantry: data.pantry, allowedRecipeIds: allowedIds() });
  if (res.status === 'no_recipes') { ui.errors.plan = 'Allow at least one recipe to plan dinners.'; render(); return; }
  data.plan = { slots: res.slots, people: s.people, auto: true, createdAt: new Date().toISOString(), past: [] };
  ui.lastRun = { status: res.status, evaluated: res.evaluated, sig: planSignature() };
  data.checks = {};
  delete ui.errors.swap;
  persist();
  render();
  announce(`Planned ${res.slots.length} ${res.slots.length === 1 ? 'dinner' : 'dinners'}.`);
  main.querySelector('.plan-layout a[href="#shop"]')?.focus();
}

document.addEventListener('click', async (e) => {
  const t = e.target.closest('button');
  if (!t) return;
  const a = t.dataset.action;
  if (t.dataset.step) {
    const key = t.dataset.step;
    const lim = key === 'people' ? [DINNER_LIMITS.minPeople, DINNER_LIMITS.maxPeople] : [DINNER_LIMITS.minDinners, DINNER_LIMITS.maxDinners];
    data.settings[key] = Math.min(lim[1], Math.max(lim[0], data.settings[key] + Number(t.dataset.delta)));
    persist(); render();
    (main.querySelector(`[data-step="${key}"][data-delta="${t.dataset.delta}"]:not(:disabled)`)
      ?? main.querySelector(`[data-step="${key}"]:not(:disabled)`))?.focus();
    return;
  }
  if (t.dataset.swap !== undefined) {
    const i = Number(t.dataset.swap);
    const to = main.querySelector(`#swap-${i}`).value;
    if (!to) { ui.errors.swap = 'Choose a recipe to swap in first.'; render(); return; }
    try {
      const h = commit({ past: data.plan.past, present: data.plan.slots }, swapSlot(data.plan.slots, i, to, sample));
      data.plan = { ...data.plan, slots: h.present, past: h.past.slice(-50), auto: false };
      delete ui.errors.swap;
    } catch (err) { ui.errors.swap = err.message; render(); return; }
    persist(); render();
    announce(`Dinner ${i + 1} is now ${recipeById.get(to).name}.`);
    main.querySelector('[data-action="undo"]')?.focus();
    return;
  }
  if (a === 'undo' && data.plan && canUndo({ past: data.plan.past })) {
    const h = undo({ past: data.plan.past, present: data.plan.slots });
    data.plan = { ...data.plan, slots: h.present, past: h.past };
    persist(); render(); announce('Swap undone.');
    (main.querySelector('[data-action="undo"]') ?? main.querySelector('h1')).focus();
    return;
  }
  if (a === 'auto-plan') { runPlanner(); return; }
  if (a === 'new-week') {
    data = startNewWeek(data); ui.lastRun = null; persist(); render({ focus: true });
    announce('New week started. Pantry and prices kept; update your pantry if you used items.');
    return;
  }
  if (a === 'clear-checks') {
    const scope = t.dataset.scope;
    if (scope === 'current') data.checks = {};
    else data.weeks = data.weeks.map((w) => (w.id === scope ? { ...w, checks: {} } : w));
    persist(); render(); announce('Checks cleared.');
    return;
  }
  if (t.dataset.deleteWeek) {
    const id = t.dataset.deleteWeek;
    if (t.dataset.confirm) { data.weeks = data.weeks.filter((w) => w.id !== id); ui.confirmDelete = null; persist(); location.hash = '#weeks'; announce('Week deleted.'); }
    else { ui.confirmDelete = id; render(); main.querySelector('[data-confirm]')?.focus(); }
    return;
  }
  if (t.dataset.clearPrice) {
    const id = t.dataset.clearPrice; const next = { ...data.priceBook }; delete next[id];
    data.priceBook = next; delete ui.errors[`price:${id}`]; persist(); render(); announce('Price cleared.');
    return;
  }
  if (a === 'export') {
    const blob = new Blob([exportJSON(data)], { type: 'application/json' });
    const url = URL.createObjectURL(blob);
    const link = document.createElement('a');
    link.href = url; link.download = `pantry-plan-backup-${todayISO()}.json`;
    document.body.appendChild(link); link.click(); link.remove();
    setTimeout(() => URL.revokeObjectURL(url), 1000);
    ui.importMsg = { ok: true, text: 'Backup file created.' }; render();
    return;
  }
  if (a === 'pick-import') { main.querySelector('#import-file')?.click(); return; }
  if (a === 'reset') {
    if (t.dataset.confirm) { data = defaultData(sample); ui.confirmReset = false; ui.lastRun = null; persist(); location.hash = '#plan'; render({ focus: true }); announce('All data erased.'); }
    else { ui.confirmReset = true; render(); main.querySelector('[data-confirm]')?.focus(); }
    return;
  }
  if (a === 'install' && ui.installEvent) {
    ui.installEvent.prompt(); await ui.installEvent.userChoice.catch(() => null); ui.installEvent = null; render();
    return;
  }
  if (a === 'dismiss-recovered') { flags.recovered = false; renderBanners(); return; }
  if (a === 'apply-update') { navigator.serviceWorker?.getRegistration().then((r) => r?.waiting?.postMessage({ type: 'SKIP_WAITING' })); }
});

document.addEventListener('change', (e) => {
  const t = e.target;
  if (t.id === 'budget') {
    const error = main.querySelector('#budget-err');
    try {
      data.settings.budgetCents = parseMoneyToCents(t.value, 'Budget');
      delete ui.errors.budget;
      delete ui.errors.budgetRaw;
      t.value = centsToInput(data.settings.budgetCents);
      t.setAttribute('aria-invalid', 'false');
      error.textContent = '';
      persist();
      // Keep the setup controls mounted so tapping Plan while leaving this field still works.
      main.querySelector('.plan-results').innerHTML = planResults(data.settings);
    } catch (err) {
      if (!(err instanceof ValidationError)) throw err;
      ui.errors.budget = err.message;
      ui.errors.budgetRaw = t.value;
      t.setAttribute('aria-invalid', 'true');
      error.textContent = err.message;
    }
    return;
  }
  if (t.dataset.allow) {
    const set = new Set(data.settings.excludedRecipeIds);
    if (t.checked) set.delete(t.dataset.allow); else set.add(t.dataset.allow);
    data.settings.excludedRecipeIds = sample.recipes.map((r) => r.id).filter((id) => set.has(id));
    persist();
    const sum = main.querySelector('details.recipes summary');
    if (sum) sum.textContent = `Recipes the planner may use (${allowedIds().length} of ${sample.recipes.length})`;
    return;
  }
  if (t.dataset.pantry) {
    const id = t.dataset.pantry; const raw = t.value.trim(); const ing = ingById.get(id);
    const errEl = main.querySelector(`#pe-${CSS.escape(id)}`);
    try {
      const q = raw === '' ? 0 : parseWholeQuantity(raw, ing.name);
      const next = { ...data.pantry }; if (q > 0) next[id] = q; else delete next[id];
      data.pantry = next; delete ui.errors[`pantry:${id}`]; delete ui.errors[`pantryRaw:${id}`];
      t.setAttribute('aria-invalid', 'false'); errEl.textContent = ''; persist(); announce(`${ing.name} saved.`);
    } catch (err) { ui.errors[`pantry:${id}`] = err.message; ui.errors[`pantryRaw:${id}`] = raw; t.setAttribute('aria-invalid', 'true'); errEl.textContent = err.message; }
    return;
  }
  if (t.name === 'mode') {
    data.settings.priceMode = t.value === 'recorded' ? 'recorded' : 'demo';
    ui.lastRun = null; persist(); render();
    announce(t.value === 'recorded' ? 'Using your recorded prices. Unrecorded items are unknown.' : 'Using fictional demo prices.');
    main.querySelector(`input[name="mode"][value="${data.settings.priceMode}"]`)?.focus();
    return;
  }
  if (t.dataset.check) {
    const scope = t.dataset.scope; const k = t.dataset.check;
    const apply = (checks) => { const c = { ...checks }; if (t.checked) c[k] = true; else delete c[k]; return c; };
    if (scope === 'current') data.checks = apply(data.checks);
    else data.weeks = data.weeks.map((w) => (w.id === scope ? { ...w, checks: apply(w.checks) } : w));
    persist(); render();
    main.querySelector(`input[data-check="${CSS.escape(k)}"][data-scope="${CSS.escape(scope)}"]`)?.focus();
    return;
  }
  if (t.id === 'import-file' && t.files?.[0]) {
    const file = t.files[0];
    if (file.size > 5_000_000) { ui.importMsg = { ok: false, text: 'That file is too large to be an Easy Dinners backup.' }; render(); return; }
    file.text().then((text) => {
      try { data = importJSON(text, sample); ui.lastRun = null; persist(); ui.importMsg = { ok: true, text: 'Backup restored.' }; }
      catch (err) { ui.importMsg = { ok: false, text: `Not restored. Your current data is unchanged. ${err.message}` }; }
      render();
    });
  }
});

document.addEventListener('submit', (e) => {
  const f = e.target;
  e.preventDefault();
  if (f.dataset.priceForm) {
    const id = f.dataset.priceForm; const fd = new FormData(f);
    try {
      const qtyRaw = String(fd.get('packageQty') ?? '').trim(); const priceRaw = String(fd.get('price') ?? '').trim();
      const dateRaw = String(fd.get('observedOn') ?? '').trim();
      const entry = validatePriceEntry({
        packageQty: qtyRaw === '' ? null : parseWholeQuantity(qtyRaw, 'Package size', { min: 1 }),
        priceCents: priceRaw === '' ? null : parseMoneyToCents(priceRaw, 'Price'),
        observedOn: dateRaw === '' ? null : dateRaw,
        store: String(fd.get('store') ?? ''),
      }, { today: todayISO() });
      data.priceBook = { ...data.priceBook, [id]: entry }; delete ui.errors[`price:${id}`]; persist(); render();
      announce(`${ingById.get(id).name} saved.`);
    } catch (err) {
      if (!(err instanceof ValidationError)) throw err;
      ui.errors[`price:${id}`] = err.message;
      f.querySelector('.error').textContent = err.message;
    }
    return;
  }
  if (f.dataset.form === 'save-week') {
    try {
      const name = cleanLabel(String(new FormData(f).get('name') ?? ''), 'Week name', 80);
      if (!name) throw new ValidationError('Give this week a name.', 'name');
      const week = makeWeek({
        id: newId(), name, savedAt: new Date().toISOString(), priceMode: data.settings.priceMode, priceCatalog: priceCatalog(),
        slots: data.plan.slots, people: data.plan.people, budgetCents: data.settings.budgetCents, pantry: data.pantry, checks: data.checks,
      });
      data = addWeek(data, week); delete ui.errors.week; persist();
      location.hash = `#weeks/${encodeURIComponent(week.id)}`; announce('Week saved.');
    } catch (err) { if (!(err instanceof ValidationError)) throw err; ui.errors.week = err.message; render(); }
    return;
  }
  if (f.dataset.form === 'store') {
    try { data.settings.store = cleanLabel(String(new FormData(f).get('store') ?? '')) || DEFAULT_STORE_LABEL; delete ui.errors.store; persist(); render(); announce('Store label saved.'); }
    catch (err) { ui.errors.store = err.message; render(); }
  }
});

// ---------- platform ----------
window.addEventListener('online', () => { flags.offline = false; renderBanners(); });
window.addEventListener('offline', () => { flags.offline = true; renderBanners(); });
window.addEventListener('beforeinstallprompt', (e) => { e.preventDefault(); ui.installEvent = e; if (route().view === 'settings') render(); });
window.addEventListener('appinstalled', () => { ui.installEvent = null; });
window.addEventListener('storage', (e) => { if (e.key === null || e.key === STORAGE_KEY) { data = loadData(storage, sample).data; render(); } });

if ('serviceWorker' in navigator && /^https?:$/.test(location.protocol)) {
  navigator.serviceWorker.register('./sw.js').then((reg) => {
    const watch = (w) => w?.addEventListener('statechange', () => {
      if (w.state === 'installed' && navigator.serviceWorker.controller) { flags.updateReady = true; renderBanners(); }
    });
    if (reg.waiting && navigator.serviceWorker.controller) { flags.updateReady = true; renderBanners(); }
    reg.addEventListener('updatefound', () => watch(reg.installing));
  }).catch(() => { /* offline support unavailable; app still works online */ });
  let reloaded = false;
  navigator.serviceWorker.addEventListener('controllerchange', () => { if (flags.updateReady && !reloaded) { reloaded = true; location.reload(); } });
}

render();
