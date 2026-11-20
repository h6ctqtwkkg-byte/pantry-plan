// Pantry Plan AI gateway: app -> this gateway -> one server-configured provider.
// Loopback-only today. It refuses any other bind address unless a per-user authenticator is supplied,
// and none exists yet, so there is no public path and no shared secret for the app to carry.
// Drafts are never cached, because they come from a shopper's personal request. Request text and
// credentials are never logged.
import { createServer } from 'node:http';
import { readFileSync } from 'node:fs';
import { validateDraftRequest, validateMealDraft, DraftError } from '../src/mealDraft.js';
import { isLoopbackHost } from './config.js';
import { UsageLimiter } from './limits.js';
import { SYSTEM_PROMPT, buildUserMessage } from './prompt.js';
import { ProviderError } from './providers/common.js';
import { createAnthropicProvider } from './providers/anthropic.js';
import { createOpenAICompatibleProvider } from './providers/openaiCompatible.js';
import { createKrogerRoutes } from './kroger.js';
import { validFoodRequest, foodSystem, foodUserMessage, foodSchema, readFoodResult } from './foodPreferences.js';
import { dinnerSystem, dinnerUserMessage, dinnerSchema, readDinnerIdeas, DinnerIdeaError } from './dinnerIdeas.js';

const SCHEMA = JSON.parse(readFileSync(new URL('../contracts/meal-draft.v1.schema.json', import.meta.url)));
delete SCHEMA.$comment;

const STATUS_BY_CODE = {
  provider_auth_failed: 502, provider_model_unavailable: 502, provider_rejected_request: 502, provider_bad_response: 502,
  provider_response_too_large: 502, invalid_model_output: 502, model_refused: 422, output_truncated: 502,
  provider_rate_limited: 503, provider_unavailable: 503, provider_unreachable: 503, ai_not_configured: 503,
  provider_timeout: 504,
};

class BadRequest extends Error {
  constructor(status, code) { super(code); this.status = status; this.code = code; }
}

function createProvider(config, fetchImpl) {
  if (!config.provider) return null;
  const deps = { limits: config.limits, fetchImpl };
  if (config.provider.kind === 'anthropic') return createAnthropicProvider(config.provider, deps);
  return createOpenAICompatibleProvider(config.provider, deps);
}

async function readBody(req, maxBytes) {
  const declared = Number(req.headers['content-length']);
  if (declared > maxBytes) throw new BadRequest(413, 'body_too_large');
  const chunks = [];
  let total = 0;
  for await (const chunk of req) {
    total += chunk.length;
    if (total > maxBytes) throw new BadRequest(413, 'body_too_large');
    chunks.push(chunk);
  }
  try {
    return JSON.parse(Buffer.concat(chunks).toString('utf8'));
  } catch {
    throw new BadRequest(400, 'invalid_json');
  }
}

function sendJSON(res, status, payload) {
  if (res.destroyed) return;
  const body = JSON.stringify(payload);
  res.writeHead(status, { 'content-type': 'application/json', 'cache-control': 'no-store', 'content-length': Buffer.byteLength(body) });
  res.end(body);
}

const sendError = (res, status, code) => sendJSON(res, status, { error: { code } });

/**
 * deps: fetchImpl and now are injected by tests. authenticate(req) -> boolean is required for any
 * non-loopback bind and does not exist in production yet, so such a bind fails at startup.
 */
export function createGateway(config, { fetchImpl = fetch, now = () => Date.now(), log = () => {}, authenticate = null } = {}) {
  if (!isLoopbackHost(config.host) && !authenticate) {
    throw new Error(`Refusing to bind ${config.host}: non-loopback use requires per-user authentication, which is not configured.`);
  }
  const provider = createProvider(config, fetchImpl);
  const haiku = config.foodProvider ? createAnthropicProvider(config.foodProvider, {
    limits: { ...config.limits, maxOutputTokens: Math.min(config.limits.maxOutputTokens, 2048) }, fetchImpl,
  }) : null;
  const limiter = new UsageLimiter(config.limits, now);
  const kroger = createKrogerRoutes(config.kroger, { fetchImpl, now, readBody, sendJSON, sendError });

  const handle = async (req, res) => {
    const url = new URL(req.url, 'http://gateway.invalid');
    const { pathname } = url;
    // A browser page must not reach a loopback gateway (DNS rebinding, cross-site requests).
    const hostname = (req.headers.host ?? '').replace(/:\d+$/, '').replace(/^\[|\]$/g, '');
    if (!authenticate && (!isLoopbackHost(hostname) || req.headers.origin)) return sendError(res, 403, 'forbidden');
    if (authenticate && !(await authenticate(req))) return sendError(res, 401, 'unauthenticated');

    if (pathname.startsWith('/v1/kroger/')) {
      if (!isLoopbackHost(config.host) || !isLoopbackHost(hostname) || req.headers.origin) {
        return sendError(res, 403, 'forbidden');
      }
      return kroger(req, res, url);
    }
    if (req.method === 'GET' && pathname === '/v1/status') {
      return sendJSON(res, 200, { schemaVersion: 1, configured: provider !== null, provider: provider?.kind ?? null, model: provider?.model ?? null });
    }
    const foodMatch = pathname === '/v1/food-preferences';
    // Dinner ideas use the same Haiku, request shape and limits as food matching.
    const dinnerIdeas = pathname === '/v1/dinner-ideas';
    const haikuRoute = foodMatch || dinnerIdeas;
    if (!haikuRoute && pathname !== '/v1/meal-draft') return sendError(res, 404, 'not_found');
    if (req.method !== 'POST') return sendError(res, 405, 'method_not_allowed');
    if (!(req.headers['content-type'] ?? '').startsWith('application/json')) return sendError(res, 415, 'json_required');

    const body = await readBody(req, config.limits.maxBodyBytes);
    if (haikuRoute) {
      if (!validFoodRequest(body)) return sendError(res, 400, 'invalid_request');
    } else {
      try {
        validateDraftRequest(body);
      } catch (e) {
        if (e instanceof DraftError) return sendError(res, 400, 'invalid_request');
        throw e;
      }
    }
    const selectedProvider = haikuRoute ? haiku : provider;
    if (!selectedProvider) return sendError(res, 503, 'ai_not_configured');

    const slot = limiter.acquire();
    if (slot.limited) return sendError(res, 429, slot.limited);

    const abort = new AbortController();
    let timedOut = false;
    const timer = setTimeout(() => { timedOut = true; abort.abort(); }, config.limits.timeoutMs);
    const onClose = () => { if (!res.writableEnded) abort.abort(); };
    res.on('close', onClose);
    try {
      const prompt = foodMatch
        ? { system: foodSystem, user: foodUserMessage(body.text), schema: foodSchema }
        : dinnerIdeas
          ? { system: dinnerSystem, user: dinnerUserMessage(body.text), schema: dinnerSchema }
          : { system: SYSTEM_PROMPT, user: buildUserMessage(body), schema: SCHEMA };
      const { text } = await selectedProvider.complete({ ...prompt, signal: abort.signal });
      if (foodMatch) return sendJSON(res, 200, readFoodResult(text, body.text));
      if (dinnerIdeas) {
        try {
          return sendJSON(res, 200, readDinnerIdeas(text, body.text));
        } catch (e) {
          if (!(e instanceof DinnerIdeaError)) throw e;
          log(`dinner ideas rejected: ${e.code}`);
          return sendJSON(res, 502, { error: { code: 'invalid_model_output', detail: e.code } });
        }
      }
      let draft;
      try {
        draft = validateMealDraft(text, { recipes: body.recipes, ingredients: body.ingredients, excludedIngredientIds: body.excludedIngredientIds });
      } catch (e) {
        if (!(e instanceof DraftError)) throw e;
        log(`draft rejected: ${e.code}`);
        return sendJSON(res, 502, { error: { code: 'invalid_model_output', detail: e.code } });
      }
      // The client gets the model's raw draft back and validates it again itself.
      return sendJSON(res, 200, { schemaVersion: 1, draft: JSON.parse(text), meta: { provider: provider.kind, model: provider.model, candidates: draft.candidates.length } });
    } catch (e) {
      if (abort.signal.aborted) {
        if (timedOut) return sendError(res, 504, 'provider_timeout');
        return undefined; // the client went away; the upstream request was cancelled
      }
      if (e instanceof ProviderError) {
        log(`provider error: ${e.code}${e.status ? ` (${e.status})` : ''}`);
        return sendError(res, STATUS_BY_CODE[e.code] ?? 502, e.code);
      }
      throw e;
    } finally {
      clearTimeout(timer);
      res.off('close', onClose);
      slot.release();
    }
  };

  const server = createServer((req, res) => {
    handle(req, res).catch((e) => {
      if (e instanceof BadRequest) return sendError(res, e.status, e.code);
      log('unexpected gateway error');
      return sendError(res, 500, 'internal_error');
    });
  });
  server.requestTimeout = config.limits.timeoutMs + 5000;
  server.headersTimeout = 10_000;
  server.maxRequestsPerSocket = 100;
  return server;
}
