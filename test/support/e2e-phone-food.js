// Mac-host XCTest fixture. The HTTPS hop is real. No request is sent to Anthropic.
import { startPhoneCompanion } from '../../scripts/pair-phone-haiku.js';

const companion = await startPhoneCompanion({
  address: '127.0.0.1', apiKey: 'local-fixture', sessionMs: 30_000,
  fetchImpl: async () => Response.json({
    content: [{ type: 'text', text: JSON.stringify({
      preferredRecipeIds: ['turkey-penne'], excludedRecipeIds: ['fajitas', 'burrito-bowls'], unmatchedFoods: [],
    }) }],
    stop_reason: 'end_turn',
  }),
});
process.stdout.write(companion.pairing + '\n');
process.on('SIGTERM', () => { void companion.stop(); });
