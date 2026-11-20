// Foreground local gateway for a short native AI trial. A person starts it, and it makes no AI call by itself.
// Each paid request starts only when someone asks for suggestions in the app. It reads ANTHROPIC_API_KEY when
// run and never prints or writes it. Host, port, model and limits are fixed here. See NATIVE-AI-TRIAL.md.
import { realpathSync } from 'node:fs';
import { pathToFileURL } from 'node:url';
import { loadConfig } from '../gateway/config.js';
import { createGateway } from '../gateway/server.js';

export const TRIAL = Object.freeze({
  host: '127.0.0.1',
  port: 8787,
  address: 'http://localhost:8787', // iOS 17+ blocks plain HTTP to IP addresses by default; see NATIVE-AI-TRIAL.md
  model: 'claude-haiku-5-5',
  effort: 'low',
  maxConcurrent: 1,
  perMinute: 2,
  totalCalls: 5,
  timeoutMs: 55_000,
  maxOutputTokens: 4096,
  durationMs: 15 * 60 * 1000,
});
const PROVIDER_URL = 'https://api.anthropic.com/v1/messages';
const STOP_GRACE_MS = 2000;
const SIGNALS = ['SIGINT', 'SIGTERM', 'SIGHUP'];

/**
 * Returns { done } where done resolves to the exit code: 0 stopped, 1 couldn't start, 2 no usable key, 3 port in use.
 * Once running it also has { config, port, stop }. Tests inject fetchImpl, now, port and durationMs.
 */
export async function startTrial({ env, fetchImpl = fetch, print = console.log, now, port = TRIAL.port, durationMs = TRIAL.durationMs, handleSignals = false }) {
  const key = env.ANTHROPIC_API_KEY;
  if (typeof key !== 'string' || key === '' || /\s/.test(key)) {
    print(`Not started: ANTHROPIC_API_KEY is ${key ? 'malformed (it contains spaces or line breaks)' : 'not set'} in this terminal.`);
    print('Export it in this same terminal, then run the command again.');
    return { done: Promise.resolve(2) };
  }

  // Only the fixed values below are used. Other PANTRY_* settings in the environment are ignored.
  const config = loadConfig({
    PANTRY_AI_PROVIDER: 'anthropic',
    PANTRY_AI_MODEL: TRIAL.model,
    PANTRY_AI_ALLOWED_MODELS: TRIAL.model,
    PANTRY_AI_EFFORT: TRIAL.effort,
    ANTHROPIC_API_KEY: key,
    PANTRY_GATEWAY_HOST: TRIAL.host,
    PANTRY_GATEWAY_PORT: String(port),
    PANTRY_AI_MAX_CONCURRENT: String(TRIAL.maxConcurrent),
    PANTRY_AI_REQUESTS_PER_MINUTE: String(TRIAL.perMinute),
    PANTRY_AI_REQUESTS_PER_DAY: String(TRIAL.totalCalls),
    PANTRY_AI_TIMEOUT_MS: String(TRIAL.timeoutMs),
    PANTRY_AI_MAX_OUTPUT_TOKENS: String(TRIAL.maxOutputTokens),
  });

  // The gateway's daily counter would reset at midnight UTC, so this also enforces the total for the whole run.
  const shutdown = new AbortController();
  let calls = 0;
  const trialFetch = async (url, init) => {
    if (calls >= TRIAL.totalCalls || url !== PROVIDER_URL || shutdown.signal.aborted) throw new Error('blocked');
    calls += 1;
    print(`AI request ${calls} of ${TRIAL.totalCalls} sent.`);
    return fetchImpl(url, { ...init, signal: AbortSignal.any([init.signal, shutdown.signal]) });
  };

  const server = createGateway(config, { fetchImpl: trialFetch, now, log: (m) => print(`[gateway] ${m}`) });
  try {
    await new Promise((resolve, reject) => {
      server.once('error', reject);
      server.listen(port, TRIAL.host, () => {
        server.off('error', reject);
        resolve();
      });
    });
  } catch (e) {
    if (e?.code === 'EADDRINUSE') {
      print(`Not started: port ${port} on ${TRIAL.host} is already in use. Stop whatever is using it, then run the command again.`);
      return { done: Promise.resolve(3) };
    }
    print(`Not started: ${typeof e?.code === 'string' ? e.code : 'gateway error'}.`);
    return { done: Promise.resolve(1) };
  }

  let finish;
  const done = new Promise((resolve) => { finish = resolve; });
  let stopping = false;
  let timer;
  const handlers = new Map(SIGNALS.map((s) => [s, () => stop(s === 'SIGINT' ? 'Ctrl-C' : s)]));
  function stop(reason) {
    if (stopping) return done;
    stopping = true;
    clearTimeout(timer);
    if (handleSignals) for (const [s, h] of handlers) process.off(s, h);
    shutdown.abort(); // cancels any active provider call
    print(`Stopping: ${reason}. AI requests sent: ${calls}.`);
    server.close(() => finish(0));
    server.closeAllConnections();
    setTimeout(() => finish(0), STOP_GRACE_MS).unref();
    return done;
  }
  timer = setTimeout(() => stop('15-minute time limit'), durationMs);
  if (handleSignals) for (const [s, h] of handlers) process.on(s, h);

  const bound = server.address().port;
  print(`Pantry Plan AI gateway is running. In the app's Settings, enter ${TRIAL.address}`);
  print(`Model: ${TRIAL.model}. Limits: ${TRIAL.totalCalls} AI requests, ${TRIAL.perMinute} per minute, one at a time. Stops by itself in ${Math.round(durationMs / 60000)} minutes.`);
  print('Press Ctrl-C to stop sooner. Each AI request you make is paid.');
  return { done, stop, config, port: bound };
}

const invokedDirectly = process.argv[1] && import.meta.url === pathToFileURL(realpathSync(process.argv[1])).href;
if (invokedDirectly) {
  const trial = await startTrial({ env: process.env, handleSignals: true });
  process.exitCode = await trial.done;
}
