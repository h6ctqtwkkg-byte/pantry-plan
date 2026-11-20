// Hosted provider: Anthropic Messages API (POST /v1/messages), https://platform.claude.com/docs/en/api/messages
// Plain fetch because this gateway has no dependencies and installs are out of scope for now; the official
// @anthropic-ai/sdk is the usual choice if the gateway later takes dependencies. No retries: each request
// costs at most one provider call.
import { ProviderError, callProvider, readBounded, statusError } from './common.js';

const URL_MESSAGES = 'https://api.anthropic.com/v1/messages';
const API_VERSION = '2026-10-21';

export function createAnthropicProvider({ apiKey, model, effort }, { limits, fetchImpl = fetch }) {
  return {
    kind: 'anthropic',
    model,
    async complete({ system, user, schema, signal }) {
      const outputConfig = { format: { type: 'json_schema', schema } };
      if (effort) outputConfig.effort = effort;
      const response = await callProvider(fetchImpl, URL_MESSAGES, {
        method: 'POST',
        signal,
        redirect: 'error', // never forward the API key to another host
        headers: { 'content-type': 'application/json', 'x-api-key': apiKey, 'anthropic-version': API_VERSION },
        body: JSON.stringify({
          model,
          max_tokens: limits.maxOutputTokens,
          system,
          messages: [{ role: 'user', content: user }],
          output_config: outputConfig,
        }),
      });
      if (!response.ok) throw statusError(response.status);
      let message;
      try {
        message = JSON.parse(await readBounded(response, limits.maxResponseBytes));
      } catch (e) {
        if (e instanceof ProviderError) throw e;
        throw new ProviderError('provider_bad_response');
      }
      if (message.stop_reason === 'refusal') throw new ProviderError('model_refused');
      if (message.stop_reason === 'max_tokens') throw new ProviderError('output_truncated');
      const text = (message.content ?? []).filter((b) => b.type === 'text').map((b) => b.text).join('');
      if (!text) throw new ProviderError('provider_bad_response');
      return { text };
    },
  };
}
