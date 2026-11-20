// Price sources: fictional Demo prices or the user's own recorded prices.
// Recorded mode NEVER falls back to demo values: anything not recorded is unknown.
import { ValidationError } from './engine.js';

export const PRICE_MODES = Object.freeze(['demo', 'recorded']);
export const DEFAULT_STORE_LABEL = 'Walmart';
const MAX_CENTS = 99_999_999;
const MAX_QTY = 10_000_000;

export function isISODate(s) {
  if (typeof s !== 'string' || !/^\d{4}-\d{2}-\d{2}$/.test(s)) return false;
  const [y, m, d] = s.split('-').map(Number);
  const dt = new Date(Date.UTC(y, m - 1, d));
  return dt.getUTCFullYear() === y && dt.getUTCMonth() === m - 1 && dt.getUTCDate() === d && y >= 2000;
}

export function cleanLabel(s, field = 'Store', max = 40) {
  if (typeof s !== 'string') throw new ValidationError(`${field} must be text.`, field);
  const t = s.replace(/[\u0000-\u001f\u007f]/g, '').trim();
  if (t.length > max) throw new ValidationError(`${field} must be ${max} characters or fewer.`, field);
  return t;
}

/**
 * Validate one recorded price entry. Returns a normalized copy.
 * entry = { packageQty: int>=1|null, priceCents: int>=0|null, observedOn: 'YYYY-MM-DD'|null, store: string }
 * A known price requires a known package size and an observation date.
 */
export function validatePriceEntry(entry, { today } = {}) {
  if (!entry || typeof entry !== 'object' || Array.isArray(entry)) throw new ValidationError('Price entry must be an object.', 'price');
  const { packageQty = null, priceCents = null, observedOn = null } = entry;
  if (packageQty !== null && (!Number.isInteger(packageQty) || packageQty < 1 || packageQty > MAX_QTY)) {
    throw new ValidationError('Package size must be a whole number of at least 1.', 'packageQty');
  }
  if (priceCents !== null && (!Number.isInteger(priceCents) || priceCents < 0 || priceCents > MAX_CENTS)) {
    throw new ValidationError('Price must be a whole number of cents, 0 or more.', 'priceCents');
  }
  if (observedOn !== null && !isISODate(observedOn)) throw new ValidationError('Date must be a real date (YYYY-MM-DD).', 'observedOn');
  if (observedOn !== null && today && observedOn > today) throw new ValidationError('Observation date cannot be in the future.', 'observedOn');
  if (priceCents !== null && packageQty === null) throw new ValidationError('Record the package size with the price.', 'packageQty');
  if (priceCents !== null && observedOn === null) throw new ValidationError('A recorded price needs the date you saw it.', 'observedOn');
  const store = cleanLabel(entry.store ?? DEFAULT_STORE_LABEL) || DEFAULT_STORE_LABEL;
  return { packageQty, priceCents, observedOn, store };
}

/**
 * Build an engine-ready catalog for the chosen price source.
 * Each product gets: packageKnown, source, observedOn, store.
 * Recorded ingredients with no package size use packageQty 1 internally and
 * packageKnown:false so the UI shows "need X" instead of a fake package count.
 */
export function buildCatalog(sample, mode, priceBook = {}) {
  if (!PRICE_MODES.includes(mode)) throw new ValidationError('Unknown price mode.', 'priceMode');
  const ingredients = sample.ingredients.map((ing) => {
    if (mode === 'demo') {
      return {
        ...ing,
        product: {
          ...ing.product, packageKnown: true, source: 'demo', observedOn: null,
          store: sample.meta?.store ?? 'Example Mart (fictional)',
        },
      };
    }
    const e = priceBook[ing.id];
    const packageKnown = Number.isInteger(e?.packageQty) && e.packageQty >= 1;
    const priced = packageKnown && Number.isInteger(e?.priceCents) && isISODate(e?.observedOn);
    return {
      ...ing,
      product: {
        name: ing.name,
        label: packageKnown ? `${e.packageQty.toLocaleString('en-US')} ${ing.unit === 'count' ? 'ct' : ing.unit} package` : 'package size not recorded',
        packageQty: packageKnown ? e.packageQty : 1,
        priceCents: priced ? e.priceCents : null,
        packageKnown,
        source: 'recorded',
        observedOn: priced ? e.observedOn : null,
        store: e?.store || DEFAULT_STORE_LABEL,
      },
    };
  });
  return { meta: { ...sample.meta, priceMode: mode }, ingredients, recipes: sample.recipes };
}
