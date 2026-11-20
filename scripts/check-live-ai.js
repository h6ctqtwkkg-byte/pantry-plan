// One bounded, paid wiring check of the hosted AI path. It runs only when a person starts it.
// Flow: this script -> the real gateway on an ephemeral loopback port -> Anthropic -> validators.
// It reads ANTHROPIC_API_KEY when run and never prints or writes it. No retries and no fallback.
// A pass shows the wiring works. It says nothing about meal quality. See LIVE-AI-CHECK.md.
import { realpathSync } from 'node:fs';
import { pathToFileURL } from 'node:url';
import { catalog } from '../data/sample-catalog.js';
import { loadConfig } from '../gateway/config.js';
import { createGateway } from '../gateway/server.js';
import { validateMealDraft } from '../src/mealDraft.js';

export const LIVE_CHECK_MODEL = 'claude-haiku-5-5';
const PROVIDER_URL = 'https://api.anthropic.com/v1/messages';
const DEADLINE_MS = 60_000;
const GATEWAY_TIMEOUT_MS = 55_000;

const buildRequest = () => ({
  schemaVersion: 1,
  request: 'Simple weeknight dinners.',
  people: 2,
  dinners: 3,
  excludedIngredientIds: [],
  ingredients: catalog.ingredients.map((i) => ({ id: i.id, name: i.name, unit: i.unit })),
  recipes: catalog.recipes.map((r) => ({ id: r.id, name: r.name, servings: r.servings, ingredients: r.ingredients })),
});

const HINTS = {
  provider_auth_failed: 'Anthropic rejected the key. Check the key and its workspace.',
  provider_model_unavailable: `This key can't use ${LIVE_CHECK_MODEL}.`,
  provider_rate_limited: 'Anthropic reported a rate or spend limit. Check the Console.',
  provider_unavailable: 'Anthropic was unavailable. Try again later.',
  provider_unreachable: "Couldn't reach Anthropic. Check the network.",
  provider_rejected_request: 'Anthropic rejected the request format. Report this code to the coordinator.',
  provider_timeout: 'The request reached the time limit.',
  model_refused: 'The model declined the request.',
  output_truncated: 'The output hit the token limit.',
  invalid_model_output: "The model's draft failed Pantry Plan's validators.",
};

const safeCode = (v) => (typeof v === 'string' && /^[a-z0-9_]{1,64}$/.test(v) ? v : 'unknown');

/** Returns the process exit code: 0 pass, 1 failed check, 2 nothing was sent. Output never includes key, request or response text. */
export async function runLiveCheck({ env, fetchImpl = fetch, print = console.log, timeoutMs = GATEWAY_TIMEOUT_MS, deadlineMs = DEADLINE_MS, onListening = () => {} }) {
  const key = env.ANTHROPIC_API_KEY;
  if (typeof key !== 'string' || key === '' || /\s/.test(key)) {
    print(`FAIL: ANTHROPIC_API_KEY is ${key ? 'malformed (it contains spaces or line breaks)' : 'not set'} in this terminal.`);
    print('No API call was made. Export it in this same terminal, then run the command again.');
    return 2;
  }

  const config = loadConfig({
    PANTRY_AI_PROVIDER: 'anthropic',
    PANTRY_AI_MODEL: LIVE_CHECK_MODEL,
    PANTRY_AI_ALLOWED_MODELS: LIVE_CHECK_MODEL,
    PANTRY_AI_EFFORT: 'low',
    ANTHROPIC_API_KEY: key,
    PANTRY_GATEWAY_HOST: '127.0.0.1',
    PANTRY_GATEWAY_PORT: '0',
    PANTRY_AI_MAX_CONCURRENT: '1',
    PANTRY_AI_REQUESTS_PER_MINUTE: '1',
    PANTRY_AI_REQUESTS_PER_DAY: '1',
    PANTRY_AI_TIMEOUT_MS: String(timeoutMs),
  });

  // A second call or another host is refused. The provider's reply goes untouched to the adapter's bounded read.
  let calls = 0;
  const oneCallFetch = async (url, init) => {
    calls += 1;
    if (calls > 1 || url !== PROVIDER_URL) throw new Error('blocked');
    return fetchImpl(url, init);
  };

  const server = createGateway(config, { fetchImpl: oneCallFetch });
  const started = Date.now();
  try {
    await new Promise((resolve, reject) => {
      server.once('error', reject);
      server.listen(0, '127.0.0.1', resolve);
    });
    const { port } = server.address();
    onListening(port);
    print(`Sending one paid request to Anthropic (${LIVE_CHECK_MODEL})...`);

    const body = buildRequest();
    const res = await fetch(`http://127.0.0.1:${port}/v1/meal-draft`, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify(body),
      signal: AbortSignal.timeout(deadlineMs),
    });
    const out = await res.json().catch(() => null);
    const seconds = ((Date.now() - started) / 1000).toFixed(1);

    if (res.status !== 200) {
      const code = safeCode(out?.error?.code);
      print(`FAIL: ${code}${out?.error?.detail ? ` (${safeCode(out.error.detail)})` : ''}, HTTP ${res.status}, ${seconds} s.`);
      print(HINTS[code] ?? 'See LIVE-AI-CHECK.md.');
      print(`Provider calls: ${calls}. Nothing was retried. The Console shows any charge.`);
      return 1;
    }

    // The gateway has validated the draft; this validates it again, as the app does.
    const draft = validateMealDraft(out.draft, { recipes: body.recipes, ingredients: body.ingredients, excludedIngredientIds: [] });
    print(`PASS: the live draft passed validation in ${seconds} s.`);
    print(`Provider: anthropic. Model: ${LIVE_CHECK_MODEL}. Provider calls: ${calls}.`);
    print(`Candidates: ${draft.candidates.length} (${draft.candidates.filter((c) => c.adapted).length} adapted): ${draft.candidates.map((c) => c.recipeId).join(', ')}.`);
    print('This confirms the wiring only, not meal quality. The app was not changed.');
    return 0;
  } catch (e) {
    const code = e?.code && /^[a-z_]+$/.test(e.code) ? e.code : e?.name === 'TimeoutError' ? 'deadline_reached' : 'check_error';
    print(`FAIL: ${code}. Provider calls: ${calls}. Nothing was retried.`);
    return 1;
  } finally {
    server.closeAllConnections();
    await new Promise((resolve) => server.close(() => resolve()));
  }
}

const invokedDirectly = process.argv[1] && import.meta.url === pathToFileURL(realpathSync(process.argv[1])).href;
if (invokedDirectly) {
  process.exitCode = await runLiveCheck({ env: process.env });
}
