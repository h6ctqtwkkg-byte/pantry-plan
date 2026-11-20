// Gateway configuration, from the environment only. Secrets stay on the server and are never logged.
// Missing or inconsistent settings leave AI "not configured": the gateway answers 503, never canned text.
const LOOPBACK = new Set(['127.0.0.1', '::1', 'localhost']);
export const isLoopbackHost = (h) => LOOPBACK.has(h);

const int = (env, key, fallback, lo, hi) => {
  const raw = env[key];
  if (raw === undefined || raw === '') return fallback;
  const n = Number(raw);
  if (!Number.isInteger(n) || n < lo || n > hi) throw new Error(`${key} must be a whole number from ${lo} to ${hi}.`);
  return n;
};

const list = (raw) => (raw ?? '').split(',').map((s) => s.trim()).filter(Boolean);

function checkEndpoint(endpoint, allowlist) {
  let u;
  try { u = new URL(endpoint); } catch { return 'PANTRY_AI_ENDPOINT is not a valid URL.'; }
  if (u.username || u.password || u.search || u.hash) return 'PANTRY_AI_ENDPOINT must not include credentials or a query.';
  if (!allowlist.includes(u.origin)) return 'PANTRY_AI_ENDPOINT is not in PANTRY_AI_ENDPOINT_ALLOWLIST.';
  if (u.protocol !== 'https:' && !isLoopbackHost(u.hostname.replace(/^\[|\]$/g, ''))) return 'A non-loopback endpoint must use https.';
  return null;
}

/** Returns { host, port, limits, provider, notConfiguredReason }. provider is null until fully configured. */
export function loadConfig(env = process.env) {
  const limits = {
    maxBodyBytes: int(env, 'PANTRY_GATEWAY_MAX_BODY_BYTES', 32_768, 1024, 262_144),
    maxOutputTokens: int(env, 'PANTRY_AI_MAX_OUTPUT_TOKENS', 4096, 256, 8192),
    maxResponseBytes: int(env, 'PANTRY_AI_MAX_RESPONSE_BYTES', 262_144, 4096, 1_048_576),
    timeoutMs: int(env, 'PANTRY_AI_TIMEOUT_MS', 45_000, 1000, 120_000),
    maxConcurrent: int(env, 'PANTRY_AI_MAX_CONCURRENT', 2, 1, 16),
    perMinute: int(env, 'PANTRY_AI_REQUESTS_PER_MINUTE', 10, 1, 600),
    perDay: int(env, 'PANTRY_AI_REQUESTS_PER_DAY', 200, 1, 100_000),
  };
  const base = {
    host: env.PANTRY_GATEWAY_HOST || '127.0.0.1',
    port: int(env, 'PANTRY_GATEWAY_PORT', 8787, 0, 65_535),
    limits,
    // The food-matching route has its own fixed model. Meal-draft provider selection is independent.
    foodProvider: env.ANTHROPIC_API_KEY ? { apiKey: env.ANTHROPIC_API_KEY, model: 'claude-haiku-5-5', effort: 'low' } : null,
  };
  const clientId = env.PANTRY_KROGER_CLIENT_ID;
  const clientSecret = env.PANTRY_KROGER_CLIENT_SECRET;
  if (clientId && clientSecret) {
    if (!isLoopbackHost(base.host) || base.port === 0) throw new Error('Kroger pilot needs a fixed loopback port.');
    base.kroger = { clientId, clientSecret, redirectURI: `http://localhost:${base.port}/v1/kroger/callback` };
  }
  const notConfigured = (reason) => ({ ...base, provider: null, notConfiguredReason: reason });

  const kind = env.PANTRY_AI_PROVIDER;
  if (!kind) return notConfigured('PANTRY_AI_PROVIDER is not set.');
  const model = env.PANTRY_AI_MODEL;
  if (!model) return notConfigured('PANTRY_AI_MODEL is not set.');
  // The server picks the model; clients cannot. The allowlist guards against a mistyped or costlier id.
  if (!list(env.PANTRY_AI_ALLOWED_MODELS).includes(model)) return notConfigured('PANTRY_AI_MODEL is not in PANTRY_AI_ALLOWED_MODELS.');

  if (kind === 'anthropic') {
    if (!env.ANTHROPIC_API_KEY) return notConfigured('ANTHROPIC_API_KEY is not set.');
    return { ...base, notConfiguredReason: null, provider: { kind, model, apiKey: env.ANTHROPIC_API_KEY, effort: env.PANTRY_AI_EFFORT || null } };
  }
  if (kind === 'openai_compatible') {
    const endpoint = (env.PANTRY_AI_ENDPOINT ?? '').replace(/\/+$/, '');
    if (!endpoint) return notConfigured('PANTRY_AI_ENDPOINT is not set.');
    const problem = checkEndpoint(endpoint, list(env.PANTRY_AI_ENDPOINT_ALLOWLIST));
    if (problem) return notConfigured(problem);
    return { ...base, notConfiguredReason: null, provider: { kind, model, endpoint, apiKey: env.PANTRY_AI_ENDPOINT_KEY || null } };
  }
  return notConfigured(`Unknown PANTRY_AI_PROVIDER "${kind}".`);
}
