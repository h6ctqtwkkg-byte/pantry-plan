// Fake providers only. Nothing here reaches Anthropic, and tests use an ephemeral port or a port they hold themselves.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import http from 'node:http';
import { spawnSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';
import { tmpdir } from 'node:os';
import { startTrial, TRIAL } from '../scripts/try-native-ai.js';
import { catalog } from '../data/sample-catalog.js';

const FAKE_KEY = 'fake-key-for-tests-only';
const REQUEST = {
  schemaVersion: 1, request: 'private shopper words', people: 2, dinners: 3, excludedIngredientIds: [],
  ingredients: catalog.ingredients.map((i) => ({ id: i.id, name: i.name, unit: i.unit })),
  recipes: catalog.recipes.map((r) => ({ id: r.id, name: r.name, servings: r.servings, ingredients: r.ingredients })),
};
const DRAFT = { schemaVersion: 1, interpretation: 'x', excludedIngredientIds: [], candidates: [{ recipeId: catalog.recipes[0].id, reason: 'y', adaptation: null }] };
const okReply = async () => new Response(JSON.stringify({ content: [{ type: 'text', text: JSON.stringify(DRAFT) }], stop_reason: 'end_turn' }));
const post = (port, options = {}) => fetch(`http://127.0.0.1:${port}/v1/meal-draft`, { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify(REQUEST), ...options });
const start = (options) => {
  const lines = [];
  return startTrial({ env: { ANTHROPIC_API_KEY: FAKE_KEY }, print: (l) => lines.push(l), port: 0, ...options }).then((t) => ({ t, lines }));
};
const closed = (port) => assert.rejects(fetch(`http://127.0.0.1:${port}/v1/status`));

test('fixed trial settings match what was authorized', () => {
  assert.deepEqual({ ...TRIAL }, {
    host: '127.0.0.1', port: 8787, address: 'http://localhost:8787', model: 'claude-haiku-5-5', effort: 'low', maxConcurrent: 1,
    perMinute: 2, totalCalls: 5, timeoutMs: 55_000, maxOutputTokens: 4096, durationMs: 900_000,
  });
});

test('missing or malformed key: nothing starts', async () => {
  for (const env of [{}, { ANTHROPIC_API_KEY: '' }, { ANTHROPIC_API_KEY: 'has space' }]) {
    const lines = [];
    const t = await startTrial({ env, print: (l) => lines.push(l), fetchImpl: () => { throw new Error('must not call'); }, port: 0 });
    assert.equal(await t.done, 2);
    assert.equal(t.port, undefined);
    assert.match(lines.join('\n'), /Not started/);
    assert.ok(!lines.join('\n').includes('has space'));
  }
});

test('command line: missing key exits 2 from another folder', () => {
  const script = fileURLToPath(new URL('../scripts/try-native-ai.js', import.meta.url));
  const r = spawnSync(process.execPath, [script], { env: {}, cwd: tmpdir(), encoding: 'utf8', timeout: 15_000 });
  assert.equal(r.status, 2);
  assert.match(r.stdout, /ANTHROPIC_API_KEY is not set/);
});

test('environment overrides cannot change host, model or limits, and starting makes no AI call', async () => {
  let calls = 0;
  const { t, lines } = await start({
    env: {
      ANTHROPIC_API_KEY: FAKE_KEY, PANTRY_GATEWAY_HOST: '0.0.0.0', PANTRY_AI_MODEL: 'costly-model', PANTRY_AI_ALLOWED_MODELS: 'costly-model',
      PANTRY_AI_REQUESTS_PER_DAY: '9999', PANTRY_AI_MAX_CONCURRENT: '16', PANTRY_AI_TIMEOUT_MS: '120000', PANTRY_AI_MAX_OUTPUT_TOKENS: '8192', PANTRY_AI_PROVIDER: 'openai_compatible',
    },
    fetchImpl: async () => { calls += 1; throw new Error('no call expected'); },
  });
  const { config } = t;
  assert.equal(config.host, '127.0.0.1');
  assert.equal(config.provider.kind, 'anthropic');
  assert.equal(config.provider.model, 'claude-haiku-5-5');
  assert.equal(config.provider.effort, 'low');
  assert.equal(config.limits.maxConcurrent, 1);
  assert.equal(config.limits.perMinute, 2);
  assert.equal(config.limits.perDay, 5);
  assert.equal(config.limits.timeoutMs, 55_000);
  assert.equal(config.limits.maxOutputTokens, 4096);
  assert.equal(t.server, undefined);
  const status = await (await fetch(`http://127.0.0.1:${t.port}/v1/status`)).json();
  assert.deepEqual(status, { schemaVersion: 1, configured: true, provider: 'anthropic', model: 'claude-haiku-5-5' });
  assert.equal(calls, 0);
  assert.ok(!lines.join('\n').includes(FAKE_KEY));
  assert.equal(await t.stop('test'), 0);
});

test('a port conflict refuses to start and never picks another port', async () => {
  const holder = http.createServer();
  await new Promise((resolve) => holder.listen(0, '127.0.0.1', resolve));
  const { port } = holder.address();
  try {
    const { t, lines } = await start({ port, fetchImpl: () => { throw new Error('must not call'); } });
    assert.equal(await t.done, 3);
    assert.equal(t.port, undefined);
    assert.match(lines.join('\n'), new RegExp(`port ${port} .*already in use`));
  } finally {
    await new Promise((resolve) => holder.close(resolve));
  }
});

test('a request is sent with the fixed bounds, and private text and the key stay out of the output', async () => {
  const seen = [];
  const { t, lines } = await start({ fetchImpl: (url, init) => { seen.push({ url, init, body: JSON.parse(init.body) }); return okReply(); } });
  assert.equal((await post(t.port)).status, 200);
  await t.stop('test');
  assert.equal(seen.length, 1);
  assert.equal(seen[0].url, 'https://api.anthropic.com/v1/messages');
  assert.equal(seen[0].init.redirect, 'error');
  assert.equal(seen[0].body.model, 'claude-haiku-5-5');
  assert.equal(seen[0].body.max_tokens, 4096);
  assert.equal(seen[0].body.output_config.effort, 'low');
  const text = lines.join('\n');
  assert.match(text, /AI request 1 of 5 sent/);
  assert.ok(!text.includes(FAKE_KEY) && !text.includes('private shopper words'));
});

test('five calls in total, per-minute limit, and no reset when the UTC day changes', async () => {
  let clock = 1_800_000_000_000;
  let calls = 0;
  const { t } = await start({ now: () => clock, fetchImpl: () => { calls += 1; return okReply(); } });
  const codes = [];
  const send = async () => { const r = await post(t.port); codes.push(r.status === 200 ? 200 : (await r.json()).error.code); };
  await send(); await send(); await send();
  assert.deepEqual(codes, [200, 200, 'rate_limited']);
  for (let i = 0; i < 3; i += 1) { clock += 61_000; await send(); }
  assert.equal(calls, 5);
  clock += 61_000; await send();
  assert.equal(codes.at(-1), 'daily_cap_reached');
  clock += 86_400_000; await send();
  assert.equal(calls, 5, 'a new UTC day must not allow a sixth call');
  assert.equal(codes.at(-1), 'provider_unreachable');
  await t.stop('test');
});

const hangingFake = (seen) => (url, init) => new Promise((_, reject) => {
  seen.push(init.signal);
  init.signal.addEventListener('abort', () => reject(new DOMException('aborted', 'AbortError')));
});

test('stopping cancels active work, closes the port and ends promptly', async () => {
  const seen = [];
  const { t } = await start({ fetchImpl: hangingFake(seen) });
  const pending = post(t.port).catch(() => null);
  while (seen.length === 0) await new Promise((r) => setTimeout(r, 5));
  const began = Date.now();
  assert.equal(await t.stop('test'), 0);
  assert.ok(Date.now() - began < 1500, 'shutdown should not wait for the grace limit');
  assert.equal(seen[0].aborted, true);
  await pending;
  await closed(t.port);
  assert.equal(await t.stop('again'), 0, 'stopping twice is harmless');
});

test('the time limit stops it by itself, with active work cancelled', async () => {
  const seen = [];
  const { t, lines } = await start({ durationMs: 150, fetchImpl: hangingFake(seen) });
  const pending = post(t.port).catch(() => null);
  assert.equal(await t.done, 0);
  await pending;
  assert.match(lines.join('\n'), /Stopping: 15-minute time limit/);
  if (seen.length) assert.equal(seen[0].aborted, true);
  await closed(t.port);
});

test('signal handlers stop it and are removed afterward', async () => {
  const before = Object.fromEntries(['SIGINT', 'SIGTERM', 'SIGHUP'].map((s) => [s, process.listenerCount(s)]));
  const { t, lines } = await start({ handleSignals: true, fetchImpl: okReply });
  assert.equal(process.listenerCount('SIGHUP'), before.SIGHUP + 1);
  process.emit('SIGHUP');
  assert.equal(await t.done, 0);
  assert.match(lines.join('\n'), /Stopping: SIGHUP/);
  for (const s of Object.keys(before)) assert.equal(process.listenerCount(s), before[s], s);
  await closed(t.port);
});
