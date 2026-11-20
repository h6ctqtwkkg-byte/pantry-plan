// Fake providers only. No test here reaches Anthropic, and the command-line test runs with an empty environment.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';
import { tmpdir } from 'node:os';
import { runLiveCheck, LIVE_CHECK_MODEL } from '../scripts/check-live-ai.js';
import { catalog } from '../data/sample-catalog.js';

const FAKE_KEY = 'fake-key-for-tests-only';
const env = { ANTHROPIC_API_KEY: FAKE_KEY };
const MODEL_TEXT = 'Model wording that must stay private';
const GOOD = { schemaVersion: 1, interpretation: MODEL_TEXT, excludedIngredientIds: [], candidates: [{ recipeId: catalog.recipes[0].id, reason: MODEL_TEXT, adaptation: null }] };

const reply = (text, stop_reason = 'end_turn') => new Response(JSON.stringify({ content: [{ type: 'text', text }], stop_reason }), { status: 200 });

async function check(fake, options = {}) {
  const lines = [];
  const calls = [];
  const code = await runLiveCheck({
    env, print: (l) => lines.push(l), ...options,
    fetchImpl: (url, init) => { calls.push({ url, init }); return fake(url, init); },
  });
  return { code, calls, text: lines.join('\n') };
}

const assertPrivate = (text) => {
  assert.ok(!text.includes(FAKE_KEY), 'key printed');
  assert.ok(!text.includes(MODEL_TEXT), 'model text printed');
  assert.ok(!text.includes('Simple weeknight'), 'request text printed');
};

test('pass: one bounded call, validated draft, sanitized summary, gateway stopped', async () => {
  let port;
  const { code, calls, text } = await check(async () => reply(JSON.stringify(GOOD)), { onListening: (p) => { port = p; } });
  assert.equal(code, 0);
  assert.equal(calls.length, 1);
  const { url, init } = calls[0];
  const body = JSON.parse(init.body);
  assert.equal(url, 'https://api.anthropic.com/v1/messages');
  assert.equal(init.redirect, 'error');
  assert.equal(init.headers['x-api-key'], FAKE_KEY);
  assert.equal(body.model, LIVE_CHECK_MODEL);
  assert.equal(body.max_tokens, 4096);
  assert.equal(body.output_config.effort, 'low');
  assert.equal(body.output_config.format.type, 'json_schema');
  assert.match(text, /PASS/);
  assert.ok(!/tokens?:/i.test(text), 'no token counts are collected');
  assert.match(text, /Candidates: 1 \(0 adapted\)/);
  assertPrivate(text);
  await assert.rejects(fetch(`http://127.0.0.1:${port}/v1/status`), 'the gateway must be stopped');
});

test('missing or malformed key: nothing is sent', async () => {
  for (const bad of [{}, { ANTHROPIC_API_KEY: '' }, { ANTHROPIC_API_KEY: 'has space' }, { ANTHROPIC_API_KEY: 'line\nbreak' }]) {
    const { code, calls, text } = await check(async () => { throw new Error('must not call'); }, { env: bad });
    assert.equal(code, 2);
    assert.equal(calls.length, 0);
    assert.match(text, /No API call was made/);
    assert.ok(!text.includes('has space') && !text.includes('line'.concat('\nbreak')));
  }
});

test('command line: missing key from another folder exits 2 without a request', () => {
  const script = fileURLToPath(new URL('../scripts/check-live-ai.js', import.meta.url));
  const r = spawnSync(process.execPath, [script], { env: {}, cwd: tmpdir(), encoding: 'utf8', timeout: 15_000 });
  assert.equal(r.status, 2);
  assert.match(r.stdout, /ANTHROPIC_API_KEY is not set/);
  assert.equal(r.stderr, '');
});

test('provider errors are sanitized, with no retry', async () => {
  const secret = 'secret provider detail';
  const cases = [
    [401, 'provider_auth_failed'], [404, 'provider_model_unavailable'], [429, 'provider_rate_limited'],
    [400, 'provider_rejected_request'], [529, 'provider_unavailable'],
  ];
  for (const [status, expected] of cases) {
    const { code, calls, text } = await check(async () => new Response(JSON.stringify({ error: { message: secret } }), { status }));
    assert.equal(code, 1, expected);
    assert.equal(calls.length, 1, expected);
    assert.match(text, new RegExp(`FAIL: ${expected}`));
    assert.ok(!text.includes(secret));
    assertPrivate(text);
  }
  const offline = await check(async () => { throw new TypeError('connect failed at secret host'); });
  assert.match(offline.text, /FAIL: provider_unreachable/);
  assert.ok(!offline.text.includes('secret host'));
});

test('bad model output fails validation without being shown', async () => {
  const cases = [
    ['not json', 'invalid_json'],
    [JSON.stringify({ ...GOOD, totalCents: 100 }), 'forbidden_field'],
    [JSON.stringify({ ...GOOD, candidates: [{ recipeId: 'lobster', reason: 'x', adaptation: null }] }), 'unknown_recipe'],
  ];
  for (const [draft, detail] of cases) {
    const { code, calls, text } = await check(async () => reply(draft));
    assert.equal(code, 1);
    assert.equal(calls.length, 1);
    assert.match(text, new RegExp(`invalid_model_output \\(${detail}\\)`));
    assertPrivate(text);
  }
  for (const [stop, expected] of [['refusal', 'model_refused'], ['max_tokens', 'output_truncated']]) {
    const { code, text } = await check(async () => reply('', stop));
    assert.equal(code, 1);
    assert.match(text, new RegExp(`FAIL: ${expected}`));
  }
});

test('an oversized reply stays bounded: the response is not cloned or read in parallel', async () => {
  const big = new Response('x'.repeat(300_000), { status: 200 });
  let cloned = false;
  const clone = big.clone.bind(big);
  big.clone = () => { cloned = true; return clone(); };
  const { code, text } = await check(async () => big);
  assert.equal(code, 1);
  assert.match(text, /FAIL: provider_response_too_large/);
  assert.equal(cloned, false);
});

test('time limit cancels the provider call and stops the gateway', async () => {
  let signal;
  let port;
  const hang = (url, init) => new Promise((_, reject) => {
    signal = init.signal;
    init.signal.addEventListener('abort', () => reject(new DOMException('aborted', 'AbortError')));
  });
  const { code, calls, text } = await check(hang, { timeoutMs: 1000, onListening: (p) => { port = p; } });
  assert.equal(code, 1);
  assert.equal(calls.length, 1);
  assert.match(text, /FAIL: provider_timeout/);
  assert.equal(signal.aborted, true);
  await assert.rejects(fetch(`http://127.0.0.1:${port}/v1/status`));
});

test('the outer deadline also ends the check', async () => {
  const hang = (url, init) => new Promise((_, reject) => init.signal.addEventListener('abort', () => reject(new DOMException('aborted', 'AbortError'))));
  const { code, text } = await check(hang, { timeoutMs: 5000, deadlineMs: 100 });
  assert.equal(code, 1);
  assert.match(text, /FAIL: deadline_reached/);
});
