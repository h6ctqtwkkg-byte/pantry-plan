// Store quote contract v1: one quote for one ingredient at one exact store.
// Same states as ios/PantryPlan/Core/StoreQuotes.swift; both are checked against
// contracts/vectors/store-quote.v1.json. Whether a quote counts as live is decided by the
// caller's trust settings, never by what the quote says about itself.

export const STORE_QUOTE_VERSION = 1;
export const QUOTE_DEFAULTS = Object.freeze({ maxAgeSeconds: 3600, clockSkewSeconds: 60, maxCents: 99_999_999, maxQty: 10_000_000 });

const isObj = (v) => v !== null && typeof v === 'object' && !Array.isArray(v);
const isText = (v, max = 120) => typeof v === 'string' && v.trim() !== '' && v.length <= max;
const exactKeys = (o, keys) => isObj(o) && Object.keys(o).length === keys.length && keys.every((k) => k in o);
const UNITS = ['g', 'ml', 'count'];

/** Strict UTC timestamp (YYYY-MM-DDTHH:MM:SSZ) to epoch seconds, or null. */
export function parseQuoteTime(s) {
  if (typeof s !== 'string') return null;
  const m = /^(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2}):(\d{2})Z$/.exec(s);
  if (!m) return null;
  const [y, mo, d, h, mi, se] = m.slice(1).map(Number);
  const ms = Date.UTC(y, mo - 1, d, h, mi, se);
  const b = new Date(ms);
  if (b.getUTCFullYear() !== y || b.getUTCMonth() !== mo - 1 || b.getUTCDate() !== d || b.getUTCHours() !== h || b.getUTCMinutes() !== mi || b.getUTCSeconds() !== se) return null;
  return ms / 1000;
}

function structurallyValid(q) {
  if (!exactKeys(q, ['schemaVersion', 'source', 'providerId', 'store', 'ingredientId', 'mappingReviewed', 'product', 'package', 'priceCents', 'observedAt', 'fetchedAt', 'expiresAt', 'availability', 'maxQty'])) return false;
  if (q.schemaVersion !== STORE_QUOTE_VERSION) return false;
  if (!['fixture', 'authorized_api'].includes(q.source) || !isText(q.providerId, 64) || !isText(q.ingredientId, 64) || typeof q.mappingReviewed !== 'boolean') return false;
  if (!exactKeys(q.store, ['retailer', 'storeId', 'zip']) || !isText(q.store.retailer, 80) || !isText(q.store.storeId, 40) || !isText(q.store.zip, 10)) return false;
  if (!exactKeys(q.product, ['productId', 'offerId', 'name']) || !isText(q.product.productId) || !isText(q.product.offerId) || !isText(q.product.name)) return false;
  const p = q.package;
  if (!exactKeys(p, ['kind', 'baseUnit', 'qty', 'label']) || !UNITS.includes(p.baseUnit) || !isText(p.label, 80)) return false;
  if (p.kind === 'fixed') {
    if (!Number.isInteger(p.qty) || p.qty < 1 || p.qty > QUOTE_DEFAULTS.maxQty) return false;
  } else if (p.kind !== 'variable_weight' || p.qty !== null) return false;
  if (q.priceCents !== null && (!Number.isInteger(q.priceCents) || q.priceCents < 0 || q.priceCents > QUOTE_DEFAULTS.maxCents)) return false;
  if (parseQuoteTime(q.fetchedAt) === null) return false;
  if (q.observedAt !== null && parseQuoteTime(q.observedAt) === null) return false;
  if (q.expiresAt !== null && parseQuoteTime(q.expiresAt) === null) return false;
  if (!['available', 'unavailable', 'unknown'].includes(q.availability)) return false;
  if (q.maxQty !== null && (!Number.isInteger(q.maxQty) || q.maxQty < 1)) return false;
  return true;
}

/**
 * ctx = { store: {retailer, storeId, zip}, nowSeconds, maxAgeSeconds?, allowFixtures?, authorizedProviders? }
 * packages = whole packages the basket needs, when known.
 * Returns { state, quote } where state is one of: confirmed, missing, invalid, untrusted,
 * wrong_store, mismatch, unsupported_package, expired, unavailable, unknown_availability,
 * unknown_price, exceeds_max. Only "confirmed" may count toward a confirmed budget.
 */
export function assessStoreQuote(raw, ingredient, ctx, packages = null) {
  const out = (state) => ({ state, quote: state === 'confirmed' ? raw : null });
  if (raw === null || raw === undefined) return out('missing');
  if (!structurallyValid(raw)) return out('invalid');

  const trusted = raw.source === 'fixture'
    ? ctx.allowFixtures === true
    : (ctx.authorizedProviders ?? []).includes(raw.providerId);
  if (!trusted) return out('untrusted');

  if (raw.store.retailer !== ctx.store.retailer || raw.store.storeId !== ctx.store.storeId || raw.store.zip !== ctx.store.zip) return out('wrong_store');
  if (raw.ingredientId !== ingredient.id || !raw.mappingReviewed || raw.package.baseUnit !== ingredient.unit) return out('mismatch');
  if (raw.package.kind !== 'fixed') return out('unsupported_package');

  const fetched = parseQuoteTime(raw.fetchedAt);
  const observed = raw.observedAt === null ? fetched : parseQuoteTime(raw.observedAt);
  if (fetched > ctx.nowSeconds + QUOTE_DEFAULTS.clockSkewSeconds || observed > fetched) return out('invalid');
  const maxAge = ctx.maxAgeSeconds ?? QUOTE_DEFAULTS.maxAgeSeconds;
  if (ctx.nowSeconds - observed > maxAge) return out('expired');
  if (raw.expiresAt !== null && parseQuoteTime(raw.expiresAt) <= ctx.nowSeconds) return out('expired');

  if (raw.availability === 'unavailable') return out('unavailable');
  if (raw.availability === 'unknown') return out('unknown_availability');
  if (raw.priceCents === null) return out('unknown_price');
  if (packages !== null && raw.maxQty !== null && packages > raw.maxQty) return out('exceeds_max');
  return out('confirmed');
}
