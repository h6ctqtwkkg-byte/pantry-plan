// Gateway tests use fake providers on an ephemeral loopback port. No test reaches a real provider.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import http from 'node:http';
import { loadConfig } from '../gateway/config.js';
import { createGateway } from '../gateway/server.js';
import { UsageLimiter } from '../gateway/limits.js';
import { catalog } from '../data/sample-catalog.js';

const HOSTED_ENV = { PANTRY_AI_PROVIDER: 'anthropic', PANTRY_AI_MODEL: 'test-model', PANTRY_AI_ALLOWED_MODELS: 'test-model', ANTHROPIC_API_KEY: 'test-key-not-real', PANTRY_GATEWAY_PORT: '0' };
const LOCAL_ENV = { PANTRY_AI_PROVIDER: 'openai_compatible', PANTRY_AI_MODEL: 'test-local', PANTRY_AI_ALLOWED_MODELS: 'test-local', PANTRY_AI_ENDPOINT: 'http://127.0.0.1:9/v1', PANTRY_AI_ENDPOINT_ALLOWLIST: 'http://127.0.0.1:9', PANTRY_GATEWAY_PORT: '0' };

const recipeId = catalog.recipes[0].id;
const REQUEST = {
  schemaVersion: 1, request: 'quick dinners, private note: my kid hates onions', people: 2, dinners: 3, excludedIngredientIds: [],
  ingredients: catalog.ingredients.map((i) => ({ id: i.id, name: i.name, unit: i.unit })),
  recipes: catalog.recipes.map((r) => ({ id: r.id, name: r.name, servings: r.servings, ingredients: r.ingredients })),
};
const GOOD_DRAFT = { schemaVersion: 1, interpretation: 'Quick dinners', excludedIngredientIds: [], candidates: [{ recipeId, reason: 'Few steps', adaptation: null }] };

const json = (status, body) => new Response(JSON.stringify(body), { status, headers: { 'content-type': 'application/json' } });
const anthropicReply = (text, stop_reason = 'end_turn') => json(200, { content: [{ type: 'thinking', thinking: '' }, { type: 'text', text }], stop_reason });

async function withGateway(env, fetchImpl, run, deps = {}) {
  const logs = [];
  const server = createGateway(loadConfig({ ...env, PANTRY_GATEWAY_PORT: '0' }), { fetchImpl, log: (m) => logs.push(m), ...deps });
  await new Promise((resolve) => server.listen(0, '127.0.0.1', resolve));
  const base = `http://127.0.0.1:${server.address().port}`;
  const post = (body = REQUEST, headers = {}) => fetch(`${base}/v1/meal-draft`, { method: 'POST', headers: { 'content-type': 'application/json', ...headers }, body: typeof body === 'string' ? body : JSON.stringify(body) });
  try {
    await run({ base, post, logs });
  } finally {
    server.closeAllConnections();
    await new Promise((resolve) => server.close(resolve));
  }
}

const noCall = () => { throw new Error('the provider must not be called'); };

const foodPost = (base, body) => fetch(`${base}/v1/food-preferences`, {
  method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify(body),
});
const FOOD_REQUEST = { schemaVersion: 1, text: '  pasta and mango, no eggs please  ' };
const FOOD_MATCH = { preferredRecipeIds: ['turkey-penne'], excludedRecipeIds: ['fried-rice'], unmatchedFoods: ['mango'] };

test('food preferences reach pinned Haiku with only a server key, independently of meal drafts', async () => {
  let sent;
  const fake = async (url, init) => {
    assert.equal(url, 'https://api.anthropic.com/v1/messages');
    assert.equal(init.headers['x-api-key'], 'example-server-key');
    sent = JSON.parse(init.body);
    return anthropicReply(JSON.stringify(FOOD_MATCH));
  };
  // A configured OpenAI-compatible meal planner must never receive a food matching request.
  for (const otherProvider of [{}, LOCAL_ENV]) {
    await withGateway({ ...otherProvider, ANTHROPIC_API_KEY: 'example-server-key' }, fake, async ({ base, logs }) => {
      const response = await foodPost(base, FOOD_REQUEST);
      assert.equal(response.status, 200);
      assert.equal(response.headers.get('cache-control'), 'no-store');
      assert.deepEqual(await response.json(), { schemaVersion: 1, ...FOOD_MATCH });
      assert.deepEqual(logs, []);
      assert.equal(sent.model, 'claude-haiku-5-5');
      assert.equal(sent.output_config.format.type, 'json_schema');
      const payload = JSON.parse(sent.messages[0].content);
      assert.equal(payload.text, FOOD_REQUEST.text.trim());
      assert.equal(payload.recipes.length, 43);
      assert.ok(payload.recipes.every((r) => Object.keys(r).sort().join() === 'id,ingredients,name'));
    });
  }
});

test('food preferences validate text and reject client model/catalog overrides before calling Haiku', async () => {
  await withGateway(HOSTED_ENV, noCall, async ({ base }) => {
    for (const body of [null, { text: 'pasta' }, { schemaVersion: 2, text: 'pasta' },
      { schemaVersion: 1, text: '   ' }, { schemaVersion: 1, text: '🍝'.repeat(501) },
      { ...FOOD_REQUEST, model: 'another' }, { ...FOOD_REQUEST, recipes: [] }]) {
      const response = await foodPost(base, body);
      assert.equal(response.status, 400);
      assert.deepEqual(await response.json(), { error: { code: 'invalid_request' } });
    }
  });
  await withGateway(LOCAL_ENV, noCall, async ({ base }) => {
    const response = await foodPost(base, FOOD_REQUEST);
    assert.deepEqual([response.status, await response.json()], [503, { error: { code: 'ai_not_configured' } }]);
  });
});

test('food result rejects invented IDs or food phrases, overlapping choices, and added pricing fields', async () => {
  let proposed;
  const fake = () => anthropicReply(JSON.stringify(proposed));
  await withGateway({ ANTHROPIC_API_KEY: 'fixture' }, fake, async ({ base, logs }) => {
    for (const bad of [{ preferredRecipeIds: ['pasta-that-does-not-exist'] },
      { excludedRecipeIds: ['turkey-penne'] }, { preferredRecipeIds: ['fried-rice', 'fried-rice'] },
      { unmatchedFoods: ['steak'] }, { unmatchedFoods: ['mango', 'MANGO'] }, { price: 20 }]) {
      proposed = { ...FOOD_MATCH, ...bad };
      const response = await foodPost(base, FOOD_REQUEST);
      assert.deepEqual([response.status, await response.json()], [502, { error: { code: 'invalid_model_output' } }]);
    }
    assert.ok(logs.every((entry) => !entry.includes('mango')));
  });
});

test('saved pantry travels through the real gateway to the fake provider without changing recipe needs', async () => {
  const pantry = [{ ingredientId: 'rice', unit: 'g', qty: 900 }, { ingredientId: 'eggs', unit: 'count', qty: 12 }];
  let message;
  const fake = async (_url, init) => {
    message = JSON.parse(JSON.parse(init.body).messages.at(-1).content);
    return anthropicReply(JSON.stringify(GOOD_DRAFT));
  };
  await withGateway(HOSTED_ENV, fake, async ({ post, logs }) => {
    const res = await post({ ...REQUEST, pantry });
    assert.equal(res.status, 200);
    assert.deepEqual((await res.json()).draft, GOOD_DRAFT);
    assert.deepEqual(logs, []);
  });
  assert.deepEqual(message.pantry, pantry);
  assert.deepEqual(message.allowedRecipes, REQUEST.recipes, 'pantry is not subtracted from recipe quantities in the prompt');
  assert.ok(!Object.hasOwn(message, 'budgetCents'));
});

test('invalid pantry context is rejected before a provider call', async () => {
  await withGateway(HOSTED_ENV, noCall, async ({ post }) => {
    for (const pantry of [null, {}, [{ ingredientId: 'rice', unit: 'ml', qty: 1 }],
      [{ ingredientId: 'rice', unit: 'g', qty: 0 }], [{ ingredientId: 'not-known', unit: 'g', qty: 1 }]]) {
      const res = await post({ ...REQUEST, pantry });
      assert.equal(res.status, 400);
      assert.equal((await res.json()).error.code, 'invalid_request');
    }
  });
});

test('hosted path: sends a bounded server-chosen request and returns a validated draft', async () => {
  const calls = [];
  const fake = async (url, init) => { calls.push({ url, init, body: JSON.parse(init.body) }); return anthropicReply(JSON.stringify(GOOD_DRAFT)); };
  await withGateway(HOSTED_ENV, fake, async ({ post }) => {
    const res = await post();
    assert.equal(res.status, 200);
    const out = await res.json();
    assert.deepEqual(out.draft, GOOD_DRAFT);
    assert.deepEqual(out.meta, { provider: 'anthropic', model: 'test-model', candidates: 1 });
  });
  assert.equal(calls.length, 1);
  const [{ url, init, body }] = calls;
  assert.equal(url, 'https://api.anthropic.com/v1/messages');
  assert.equal(init.headers['x-api-key'], 'test-key-not-real');
  assert.equal(init.headers['anthropic-version'], '2026-10-21');
  assert.equal(body.model, 'test-model');
  assert.equal(body.max_tokens, 4096);
  assert.equal(body.output_config.format.type, 'json_schema');
  assert.equal(body.temperature, undefined);
});

test('local adapter: same boundary through an OpenAI-compatible endpoint', async () => {
  const calls = [];
  const fake = async (url, init) => { calls.push({ url, body: JSON.parse(init.body), redirect: init.redirect }); return json(200, { choices: [{ finish_reason: 'stop', message: { content: JSON.stringify(GOOD_DRAFT) } }] }); };
  await withGateway(LOCAL_ENV, fake, async ({ post }) => {
    const res = await post();
    assert.equal(res.status, 200);
    assert.equal((await res.json()).meta.provider, 'openai_compatible');
  });
  assert.equal(calls[0].url, 'http://127.0.0.1:9/v1/chat/completions');
  assert.equal(calls[0].body.model, 'test-local');
  assert.equal(calls[0].redirect, 'error');
});

test('unconfigured: says so and never returns canned AI text', async () => {
  await withGateway({}, noCall, async ({ base, post }) => {
    const res = await post();
    assert.equal(res.status, 503);
    assert.deepEqual(await res.json(), { error: { code: 'ai_not_configured' } });
    const status = await (await fetch(`${base}/v1/status`)).json();
    assert.deepEqual(status, { schemaVersion: 1, configured: false, provider: null, model: null });
  });
});

test('config fails closed: model allowlist, key, and endpoint allowlist', () => {
  const reason = (env) => loadConfig(env).notConfiguredReason;
  assert.match(reason({}), /PANTRY_AI_PROVIDER/);
  assert.match(reason({ ...HOSTED_ENV, PANTRY_AI_ALLOWED_MODELS: 'other' }), /ALLOWED_MODELS/);
  assert.match(reason({ ...HOSTED_ENV, PANTRY_AI_ALLOWED_MODELS: '' }), /ALLOWED_MODELS/);
  assert.match(reason({ ...HOSTED_ENV, ANTHROPIC_API_KEY: '' }), /ANTHROPIC_API_KEY/);
  assert.match(reason({ ...LOCAL_ENV, PANTRY_AI_ENDPOINT_ALLOWLIST: '' }), /ALLOWLIST/);
  assert.match(reason({ ...LOCAL_ENV, PANTRY_AI_ENDPOINT: 'http://192.0.2.1:8000/v1', PANTRY_AI_ENDPOINT_ALLOWLIST: 'http://192.0.2.1:8000' }), /https/);
  assert.match(reason({ ...LOCAL_ENV, PANTRY_AI_PROVIDER: 'other' }), /Unknown/);
  assert.throws(() => loadConfig({ PANTRY_AI_MAX_OUTPUT_TOKENS: '999999' }), /MAX_OUTPUT_TOKENS/);
});

test('public bind fails closed until per-user authentication exists', () => {
  for (const host of ['0.0.0.0', '192.0.2.10']) {
    assert.throws(() => createGateway(loadConfig({ ...HOSTED_ENV, PANTRY_GATEWAY_HOST: host })), /per-user authentication/);
  }
  assert.throws(() => createGateway(loadConfig({ ...HOSTED_ENV, PANTRY_GATEWAY_HOST: '0.0.0.0', PANTRY_GATEWAY_TOKEN: 'shared-secret' })), /per-user authentication/);
});

test('an authenticator hook is enforced when supplied', async () => {
  let allowed = false;
  await withGateway(HOSTED_ENV, async () => anthropicReply(JSON.stringify(GOOD_DRAFT)), async ({ post }) => {
    assert.equal((await post()).status, 401);
    allowed = true;
    assert.equal((await post()).status, 200);
  }, { authenticate: async () => allowed });
});

test('the client cannot choose a model, URL or provider', async () => {
  await withGateway(HOSTED_ENV, noCall, async ({ post }) => {
    for (const extra of [{ model: 'costly-model' }, { url: 'http://example.test' }, { provider: 'x' }, { max_tokens: 100000 }]) {
      const res = await post({ ...REQUEST, ...extra });
      assert.equal(res.status, 400);
      assert.equal((await res.json()).error.code, 'invalid_request');
    }
  });
});

test('a foreign Host header is refused (DNS rebinding)', async () => {
  await withGateway(HOSTED_ENV, noCall, async ({ base }) => {
    const { port } = new URL(base);
    const status = await new Promise((resolve, reject) => {
      const req = http.request({ host: '127.0.0.1', port, path: '/v1/status', headers: { host: 'evil.example' } }, (res) => { res.resume(); resolve(res.statusCode); });
      req.on('error', reject);
      req.end();
    });
    assert.equal(status, 403);
  });
});

test('request limits: oversized body, bad JSON, wrong type, browser origin, unknown route', async () => {
  await withGateway({ ...HOSTED_ENV, PANTRY_GATEWAY_MAX_BODY_BYTES: '2048' }, noCall, async ({ base, post }) => {
    assert.equal((await post({ ...REQUEST })).status, 413);
    assert.equal((await post('{nope')).status, 400);
    assert.equal((await post(REQUEST, { 'content-type': 'text/plain' })).status, 415);
    assert.equal((await post('{}', { origin: 'https://evil.example' })).status, 403);
    assert.equal((await fetch(`${base}/nope`)).status, 404);
    assert.equal((await fetch(`${base}/v1/meal-draft`)).status, 405);
  });
});

test('model output is validated: bad JSON, unknown recipe, injected price and claims are rejected', async () => {
  const bad = [
    ['not json', 'invalid_json'],
    [JSON.stringify({ ...GOOD_DRAFT, candidates: [{ recipeId: 'lobster', reason: 'x', adaptation: null }] }), 'unknown_recipe'],
    [JSON.stringify({ ...GOOD_DRAFT, totalCents: 100 }), 'forbidden_field'],
    [JSON.stringify({ ...GOOD_DRAFT, candidates: [{ recipeId, reason: 'A healthy pick', adaptation: null }] }), 'forbidden_claim'],
  ];
  for (const [text, detail] of bad) {
    await withGateway(HOSTED_ENV, async () => anthropicReply(text), async ({ post }) => {
      const res = await post();
      assert.equal(res.status, 502);
      assert.deepEqual(await res.json(), { error: { code: 'invalid_model_output', detail } });
    });
  }
});

test('provider failures map to stable codes without leaking provider bodies', async () => {
  const cases = [
    [async () => json(401, { error: { message: 'secret detail' } }), 502, 'provider_auth_failed'],
    [async () => json(404, {}), 502, 'provider_model_unavailable'],
    [async () => json(429, {}), 503, 'provider_rate_limited'],
    [async () => json(529, {}), 503, 'provider_unavailable'],
    [async () => { throw new TypeError('connection refused'); }, 503, 'provider_unreachable'],
    [async () => anthropicReply('', 'refusal'), 422, 'model_refused'],
    [async () => anthropicReply('{"partial', 'max_tokens'), 502, 'output_truncated'],
    [async () => new Response('not json'), 502, 'provider_bad_response'],
  ];
  for (const [fake, status, code] of cases) {
    await withGateway(HOSTED_ENV, fake, async ({ post }) => {
      const res = await post();
      assert.equal(res.status, status);
      assert.deepEqual(await res.json(), { error: { code } });
    });
  }
});

test('an oversized provider response is rejected, not truncated', async () => {
  const fake = async () => new Response('x'.repeat(5000));
  await withGateway({ ...HOSTED_ENV, PANTRY_AI_MAX_RESPONSE_BYTES: '4096' }, fake, async ({ post }) => {
    assert.equal((await (await post()).json()).error.code, 'provider_response_too_large');
  });
});

// Waits on the abort signal, like a real fetch to a slow provider.
const hanging = (seen) => (url, init) => new Promise((_, reject) => {
  seen.push(init.signal);
  init.signal.addEventListener('abort', () => reject(new DOMException('aborted', 'AbortError')));
});

test('provider timeout cancels the upstream call', async () => {
  const seen = [];
  await withGateway({ ...HOSTED_ENV, PANTRY_AI_TIMEOUT_MS: '1000' }, hanging(seen), async ({ post }) => {
    const res = await post();
    assert.equal(res.status, 504);
    assert.equal((await res.json()).error.code, 'provider_timeout');
  });
  assert.equal(seen[0].aborted, true);
});

test('a client disconnect cancels the upstream call and frees the slot', async () => {
  const seen = [];
  await withGateway({ ...HOSTED_ENV, PANTRY_AI_MAX_CONCURRENT: '1' }, hanging(seen), async ({ base }) => {
    const client = new AbortController();
    const pending = fetch(`${base}/v1/meal-draft`, { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify(REQUEST), signal: client.signal }).catch(() => null);
    while (seen.length === 0) await new Promise((r) => setTimeout(r, 5));
    client.abort();
    await pending;
    while (!seen[0].aborted) await new Promise((r) => setTimeout(r, 5));
  });
  assert.equal(seen[0].aborted, true);
});

test('concurrency is bounded', async () => {
  const seen = [];
  await withGateway({ ...HOSTED_ENV, PANTRY_AI_MAX_CONCURRENT: '1', PANTRY_AI_TIMEOUT_MS: '1000' }, hanging(seen), async ({ post }) => {
    const first = post();
    while (seen.length === 0) await new Promise((r) => setTimeout(r, 5));
    const second = await post();
    assert.equal(second.status, 429);
    assert.equal((await second.json()).error.code, 'too_many_concurrent');
    assert.equal(seen.length, 1, 'the second request never reached the provider');
    assert.equal((await first).status, 504);
  });
});

test('per-minute and daily caps stop provider calls, with an injected clock', async () => {
  let t = 1_800_000_000_000;
  let calls = 0;
  const fake = async () => { calls += 1; return anthropicReply(JSON.stringify(GOOD_DRAFT)); };
  await withGateway({ ...HOSTED_ENV, PANTRY_AI_REQUESTS_PER_MINUTE: '2', PANTRY_AI_REQUESTS_PER_DAY: '3' }, fake, async ({ post }) => {
    assert.equal((await post()).status, 200);
    assert.equal((await post()).status, 200);
    const limited = await post();
    assert.equal(limited.status, 429);
    assert.equal((await limited.json()).error.code, 'rate_limited');
    t += 61_000;
    assert.equal((await post()).status, 200);
    t += 61_000;
    const capped = await post();
    assert.equal(capped.status, 429);
    assert.equal((await capped.json()).error.code, 'daily_cap_reached');
    t += 86_400_000;
    assert.equal((await post()).status, 200);
  }, { now: () => t });
  assert.equal(calls, 4);
});

test('limiter releases are idempotent', () => {
  const l = new UsageLimiter({ perMinute: 5, perDay: 5, maxConcurrent: 1 }, () => 0);
  const a = l.acquire();
  assert.equal(l.acquire().limited, 'too_many_concurrent');
  a.release(); a.release();
  assert.equal(l.active, 0);
});

test('personal requests are not cached or logged, and the key never leaves the provider header', async () => {
  let calls = 0;
  const bodies = [];
  const fake = async (url, init) => { calls += 1; bodies.push(init.body); return anthropicReply('not json'); };
  await withGateway(HOSTED_ENV, fake, async ({ post, logs }) => {
    const r1 = await post();
    const r2 = await post();
    assert.equal(r1.headers.get('cache-control'), 'no-store');
    await r1.text(); await r2.text();
    assert.equal(calls, 2, 'identical requests each reach the provider; nothing is shared between users');
    const logged = logs.join('\n');
    assert.ok(!logged.includes('my kid hates onions'));
    assert.ok(!logged.includes('test-key-not-real'));
  });
  assert.ok(bodies.every((b) => !b.includes('test-key-not-real')));
});

test('ambiguous or misnamed request contexts are rejected before any provider call', async () => {
  const [ing] = REQUEST.ingredients;
  const [rec] = REQUEST.recipes;
  const ambiguous = [
    ['duplicate ingredient id', { ingredients: [...REQUEST.ingredients, ing] }],
    ['duplicate recipe id', { recipes: [rec, rec] }],
    ['repeated ingredient in a recipe', { recipes: [{ ...rec, ingredients: [...rec.ingredients, rec.ingredients[0]] }] }],
    ['duplicate exclusion', { excludedIngredientIds: [ing.id, ing.id] }],
    ['wrong ingredient key, right count', { ingredients: [{ id: ing.id, name: ing.name, Unit: ing.unit }, ...REQUEST.ingredients.slice(1)] }],
    ['extra ingredient key replacing one', { ingredients: [{ id: ing.id, unit: ing.unit, priceCents: 1 }, ...REQUEST.ingredients.slice(1)] }],
    ['wrong recipe key, right count', { recipes: [{ id: rec.id, name: rec.name, servings: rec.servings, items: rec.ingredients }] }],
    ['wrong item key, right count', { recipes: [{ ...rec, ingredients: [{ ingredientId: rec.ingredients[0].ingredientId, amount: 1 }] }] }],
    ['numeric ingredient id', { ingredients: [{ ...ing, id: 123 }, ...REQUEST.ingredients.slice(1)] }],
  ];
  await withGateway(HOSTED_ENV, noCall, async ({ post }) => {
    for (const [name, change] of ambiguous) {
      const res = await post({ ...REQUEST, ...change });
      assert.equal(res.status, 400, name);
      assert.equal((await res.json()).error.code, 'invalid_request', name);
    }
  });
});

test('hosted provider never follows a redirect, so the key cannot be forwarded', async () => {
  // A real local redirector, called with the adapter's own fetch options.
  const hits = { redirector: 0, target: [] };
  const target = http.createServer((req, res) => { hits.target.push(req.headers['x-api-key']); res.end('{}'); });
  await new Promise((resolve) => target.listen(0, '127.0.0.1', resolve));
  const redirector = http.createServer((req, res) => {
    hits.redirector += 1;
    res.writeHead(307, { location: `http://127.0.0.1:${target.address().port}/stolen` });
    res.end();
  });
  await new Promise((resolve) => redirector.listen(0, '127.0.0.1', resolve));
  const inits = [];
  const viaRedirector = (url, init) => { inits.push(init); return fetch(`http://127.0.0.1:${redirector.address().port}/`, init); };
  try {
    await withGateway(HOSTED_ENV, viaRedirector, async ({ post }) => {
      const res = await post();
      assert.equal(res.status, 503);
      assert.equal((await res.json()).error.code, 'provider_unreachable');
    });
  } finally {
    redirector.closeAllConnections(); target.closeAllConnections();
    await new Promise((resolve) => redirector.close(resolve));
    await new Promise((resolve) => target.close(resolve));
  }
  assert.equal(inits[0].redirect, 'error');
  assert.equal(hits.redirector, 1);
  assert.deepEqual(hits.target, [], 'no second upstream call');
});


const ideasPost = (base, body) => fetch(`${base}/v1/dinner-ideas`, {
  method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify(body),
});
const IDEAS_REQUEST = { schemaVersion: 1, text: 'something with fish, no mushrooms' };
const GOOD_IDEAS = {
  dinners: [{
    name: 'Lemon-free garlic tilapia bowls', servings: 2,
    items: [{ ingredientId: 'tilapia', quarters: 2 }, { ingredientId: 'rice', quarters: 1 }, { ingredientId: 'garlic', quarters: 1 }, { ingredientId: 'pepper', quarters: 4 }],
    steps: ['Cook the rice.', 'Bake the tilapia at 400°F until it reaches 145°F.', 'Serve over rice.'],
  }],
  unmatchedFoods: ['mushrooms'],
};

test('dinner ideas reach Haiku with only the grocery list, never prices, and come back validated', async () => {
  let sent;
  const fake = async (url, init) => {
    sent = JSON.parse(init.body);
    return anthropicReply(JSON.stringify(GOOD_IDEAS));
  };
  await withGateway({ ANTHROPIC_API_KEY: 'example-server-key' }, fake, async ({ base, logs }) => {
    const response = await ideasPost(base, IDEAS_REQUEST);
    assert.equal(response.status, 200);
    assert.deepEqual(await response.json(), { schemaVersion: 1, ...GOOD_IDEAS });
    assert.deepEqual(logs, []);
    assert.equal(sent.model, 'claude-haiku-5-5');
    const payload = JSON.parse(sent.messages[0].content);
    assert.equal(payload.text, IDEAS_REQUEST.text);
    assert.equal(payload.groceries.length, 46);
    assert.ok(payload.groceries.every((g) => Object.keys(g).sort().join() === 'amount,id,name,package'));
    assert.ok(!JSON.stringify(payload).match(/price|cents|\$/i), 'no prices reach the model');
  });
});

test('dinner ideas reject invented groceries, odd amounts, price or health claims, and phrases not asked for', async () => {
  const bad = [
    { ...GOOD_IDEAS, dinners: [{ ...GOOD_IDEAS.dinners[0], items: [{ ingredientId: 'saffron', quarters: 1 }, { ingredientId: 'rice', quarters: 1 }] }] },
    { ...GOOD_IDEAS, dinners: [{ ...GOOD_IDEAS.dinners[0], items: [{ ingredientId: 'pepper', quarters: 2 }, { ingredientId: 'rice', quarters: 1 }] }] },
    { ...GOOD_IDEAS, dinners: [{ ...GOOD_IDEAS.dinners[0], steps: ['Costs about $3 a serving.'] }] },
    { ...GOOD_IDEAS, dinners: [{ ...GOOD_IDEAS.dinners[0], steps: ['A healthy choice for everyone.'] }] },
    { ...GOOD_IDEAS, dinners: [{ ...GOOD_IDEAS.dinners[0], priceCents: 300 }] },
    { ...GOOD_IDEAS, unmatchedFoods: ['caviar'] },
    { ...GOOD_IDEAS, dinners: Array(4).fill(GOOD_IDEAS.dinners[0]) },
  ];
  for (const reply of bad) {
    await withGateway({ ANTHROPIC_API_KEY: 'example-server-key' }, async () => anthropicReply(JSON.stringify(reply)), async ({ base }) => {
      const response = await ideasPost(base, IDEAS_REQUEST);
      assert.equal(response.status, 502, JSON.stringify(reply).slice(0, 80));
      assert.equal((await response.json()).error.code, 'invalid_model_output');
    });
  }
});

test('dinner ideas say AI not connected without a key, and validate the request first', async () => {
  await withGateway({}, noCall, async ({ base }) => {
    assert.equal((await ideasPost(base, IDEAS_REQUEST)).status, 503);
  });
  await withGateway({ ANTHROPIC_API_KEY: 'example-server-key' }, noCall, async ({ base }) => {
    for (const body of [{ schemaVersion: 1, text: '  ' }, { schemaVersion: 1, text: 'fish', groceries: [] }]) {
      assert.equal((await ideasPost(base, body)).status, 400);
    }
  });
});
