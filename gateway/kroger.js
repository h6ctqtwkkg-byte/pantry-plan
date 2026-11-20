// Single-shopper loopback pilot. Kroger credentials and shopper tokens stay in this process.
import { randomBytes } from 'node:crypto';
import { UsageLimiter } from './limits.js';
import { readBounded } from './providers/common.js';

const api = 'https://api.kroger.com/v1/';
const prefix = '/v1/kroger/';
const ticketLifetime = 5 * 60_000;
const id = (v) => typeof v === 'string' && /^[0-9]{1,20}$/.test(v);
const upc = (v) => typeof v === 'string' && /^[0-9]{8,14}$/.test(v);
const boundedText = (v, max) => typeof v === 'string' && v.trim().length > 0 && v.length <= max;
const secret = () => randomBytes(32).toString('base64url');

class KrogerError extends Error {
  constructor(status, code) { super(code); this.status = status; }
}

function cents(value) {
  if (!Number.isFinite(value) || value <= 0) return null;
  const rounded = Math.round(value * 100);
  return rounded <= 99_999_999 && Math.abs(value * 100 - rounded) < 0.000001 ? rounded : null;
}

export function createKrogerRoutes(config, { fetchImpl, now, readBody, sendJSON, sendError }) {
  const tickets = new Map();
  const limiter = new UsageLimiter({ maxConcurrent: 4, perMinute: 60, perDay: 500 }, now);
  let productToken;

  async function upstream(path, init) {
    const res = await fetchImpl(new URL(path, api), {
      ...init, redirect: 'error', signal: AbortSignal.timeout(12_000),
    });
    if (!res.ok) {
      await res.body?.cancel();
      throw new KrogerError(res.status === 429 ? 429 : 502, 'kroger_unavailable');
    }
    if (res.status === 204) return null;
    return JSON.parse(await readBounded(res, 512 * 1024));
  }

  async function token(parameters) {
    const basic = Buffer.from(`${config.clientId}:${config.clientSecret}`).toString('base64');
    const result = await upstream('connect/oauth2/token', {
      method: 'POST',
      headers: { authorization: `Basic ${basic}`, 'content-type': 'application/x-www-form-urlencoded' },
      body: new URLSearchParams(parameters),
    });
    if (!boundedText(result?.access_token, 8192) || !Number.isFinite(result.expires_in) || result.expires_in <= 0) {
      throw new KrogerError(502, 'kroger_unavailable');
    }
    return { value: result.access_token, expiresAt: now() + result.expires_in * 1000 };
  }

  async function lookup(path, query) {
    if (!productToken || productToken.expiresAt <= now() + 5_000) {
      productToken = await token({ grant_type: 'client_credentials', scope: 'product.compact' });
    }
    const result = await upstream(`${path}?${new URLSearchParams(query)}`, {
      headers: { authorization: `Bearer ${productToken.value}` },
    });
    if (!Array.isArray(result?.data)) throw new KrogerError(502, 'kroger_unavailable');
    return result.data;
  }

  function finishSignIn(res, success) {
    res.writeHead(success ? 200 : 400, {
      'content-type': 'text/plain; charset=utf-8', 'cache-control': 'no-store', 'referrer-policy': 'no-referrer',
    });
    res.end(success ? 'Signed in to Kroger. Return to Pantry Plan to review and add your groceries.'
      : 'Kroger sign-in did not finish. Return to Pantry Plan to start sign-in again.');
  }

  return async (req, res, url) => {
    const route = url.pathname.slice(prefix.length);
    if (!config) return sendError(res, 503, 'kroger_not_configured');
    for (const [key, ticket] of tickets) if (ticket.expiresAt <= now()) tickets.delete(key);

    if (route === 'callback' && req.method === 'GET') {
      const state = url.searchParams.get('state');
      const ticket = [...tickets.values()].find((attempt) => attempt.state === state);
      if (!ticket || !ticket.state) return finishSignIn(res, false);
      ticket.state = null; // Consume state before exchanging the code, including on an error.
      const code = url.searchParams.get('code');
      if (url.searchParams.has('error') || !boundedText(code, 4096)) return finishSignIn(res, false);
      try {
        ticket.token = await token({ grant_type: 'authorization_code', code, redirect_uri: config.redirectURI });
        return finishSignIn(res, ticket.expiresAt > now());
      } catch {
        return finishSignIn(res, false);
      }
    }

    if (!['stores', 'products', 'sign-in', 'cart'].includes(route)) return sendError(res, 404, 'not_found');
    if (req.method !== 'POST') return sendError(res, 405, 'method_not_allowed');
    if (!(req.headers['content-type'] ?? '').startsWith('application/json')) return sendError(res, 415, 'json_required');
    const body = await readBody(req, 8192);
    if (!body || typeof body !== 'object' || Array.isArray(body)) return sendError(res, 400, 'invalid_request');
    const slot = limiter.acquire();
    if (slot.limited) return sendError(res, 429, slot.limited);

    try {
      switch (route) {
        case 'stores': {
          if (typeof body.zip !== 'string' || !/^\d{5}$/.test(body.zip)) return sendError(res, 400, 'invalid_request');
          const locations = await lookup('locations', { 'filter.zipCode.near': body.zip, 'filter.chain': 'KROGER', 'filter.limit': '12' });
          const stores = locations.flatMap((store) => {
            const a = store?.address;
            if (!id(store?.locationId) || !boundedText(store.name, 120) || !boundedText(a?.addressLine1, 120)
                || !boundedText(a.city, 80) || !boundedText(a.state, 20)) return [];
            return [{ id: store.locationId, name: store.name, address: `${a.addressLine1}, ${a.city}, ${a.state}` }];
          });
          return sendJSON(res, 200, { stores });
        }
        case 'products': {
          if (!id(body.storeId) || !boundedText(body.term, 80)) return sendError(res, 400, 'invalid_request');
          const matches = await lookup('products', {
            'filter.locationId': body.storeId, 'filter.term': body.term.trim(), 'filter.fulfillment': 'csp', 'filter.limit': '12',
          });
          const seen = new Set();
          const products = matches.flatMap((product) => {
            const item = product?.items?.[0];
            if (!upc(product?.upc) || seen.has(product.upc) || !boundedText(product.description, 180)
                || !boundedText(item?.size, 80) || item.fulfillment?.curbside !== true
                || ['TEMPORARILY_OUT_OF_STOCK', 'OUT_OF_STOCK'].includes(item.inventory?.stockLevel)) return [];
            const priceCents = cents(item.price?.promo) ?? cents(item.price?.regular);
            if (priceCents == null) return [];
            seen.add(product.upc);
            return [{ upc: product.upc, name: product.description, size: item.size, priceCents,
              variableWeight: item.soldBy === 'WEIGHT' || product.soldBy === 'WEIGHT' }];
          });
          return sendJSON(res, 200, { products });
        }
        case 'sign-in': {
          if (tickets.size >= 12) return sendError(res, 429, 'rate_limited');
          const handle = secret();
          const state = secret();
          tickets.set(handle, { state, expiresAt: now() + ticketLifetime, token: null });
          const authorize = new URL('connect/oauth2/authorize', api);
          authorize.search = new URLSearchParams({
            client_id: config.clientId, redirect_uri: config.redirectURI, response_type: 'code',
            scope: 'cart.basic:write', state,
          });
          return sendJSON(res, 200, { handle, authorizeURL: authorize.href });
        }
        case 'cart': {
          const ticket = tickets.get(body.handle);
          const items = body.items;
          if (!Array.isArray(items) || items.length === 0 || items.length > 30
              || !items.every((item) => upc(item?.upc) && Number.isInteger(item.quantity) && item.quantity >= 1 && item.quantity <= 99)
              || new Set(items.map((item) => item.upc)).size !== items.length) return sendError(res, 400, 'invalid_request');
          if (!ticket) return sendError(res, 401, 'sign_in_required');
          if (!ticket.token) return sendError(res, 401, 'sign_in_pending');
          tickets.delete(body.handle); // One attempt per authorization. Never auto-retry a cart write.
          if (ticket.token.expiresAt <= now()) return sendError(res, 401, 'sign_in_required');
          try {
            await upstream('cart/add', {
              method: 'PUT',
              headers: { authorization: `Bearer ${ticket.token.value}`, 'content-type': 'application/json' },
              body: JSON.stringify({ items: items.map(({ upc, quantity }) => ({ upc, quantity, modality: 'PICKUP' })) }),
            });
            return sendJSON(res, 200, { added: true });
          } catch {
            return sendError(res, 502, 'cart_result_unknown');
          }
        }
      }
    } catch (error) {
      return sendError(res, error instanceof KrogerError ? error.status : 502, 'kroger_unavailable');
    } finally {
      slot.release();
    }
  };
}
