// Test harness only: the real gateway in front of a FAKE upstream, for the Swift client's end-to-end test.
// The upstream is a stub that picks the first allowed recipe. It is not a model and must never be shown as AI.
// Prints the gateway URL, then exits by itself after 60 seconds.
import { createServer } from 'node:http';
import { loadConfig } from '../../gateway/config.js';
import { createGateway } from '../../gateway/server.js';

const upstream = createServer((req, res) => {
  const chunks = [];
  req.on('data', (c) => chunks.push(c));
  req.on('end', () => {
    const body = JSON.parse(Buffer.concat(chunks).toString());
    const message = JSON.parse(body.messages.at(-1).content);
    const draft = { schemaVersion: 1, interpretation: 'Stub reply', excludedIngredientIds: [], candidates: [{ recipeId: message.allowedRecipes[0].id, reason: 'Stub reason', adaptation: null }] };
    res.writeHead(200, { 'content-type': 'application/json' });
    res.end(JSON.stringify({ choices: [{ finish_reason: 'stop', message: { content: JSON.stringify(draft) } }] }));
  });
});

upstream.listen(0, '127.0.0.1', () => {
  const origin = `http://127.0.0.1:${upstream.address().port}`;
  const config = loadConfig({
    PANTRY_AI_PROVIDER: 'openai_compatible', PANTRY_AI_MODEL: 'fake-upstream-not-a-model', PANTRY_AI_ALLOWED_MODELS: 'fake-upstream-not-a-model',
    PANTRY_AI_ENDPOINT: `${origin}/v1`, PANTRY_AI_ENDPOINT_ALLOWLIST: origin, PANTRY_GATEWAY_PORT: '0',
  });
  const gateway = createGateway(config);
  gateway.listen(0, '127.0.0.1', () => console.log(`http://127.0.0.1:${gateway.address().port}`));
});
setTimeout(() => process.exit(0), 60_000);
