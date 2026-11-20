// Optional development adapter for an OpenAI-compatible server (for example a local Qwen host).
// POST {endpoint}/chat/completions. The endpoint comes only from allowlisted server configuration.
// Compatibility varies between servers and none has been tested against this adapter yet.
import { ProviderError, callProvider, readBounded, statusError } from './common.js';

export function createOpenAICompatibleProvider({ endpoint, model, apiKey }, { limits, fetchImpl = fetch }) {
  return {
    kind: 'openai_compatible',
    model,
    async complete({ system, user, signal }) {
      const headers = { 'content-type': 'application/json' };
      if (apiKey) headers.authorization = `Bearer ${apiKey}`;
      const response = await callProvider(fetchImpl, `${endpoint}/chat/completions`, {
        method: 'POST',
        signal,
        redirect: 'error',
        headers,
        body: JSON.stringify({
          model,
          max_tokens: limits.maxOutputTokens,
          stream: false,
          response_format: { type: 'json_object' },
          messages: [{ role: 'system', content: system }, { role: 'user', content: user }],
        }),
      });
      if (!response.ok) throw statusError(response.status);
      let body;
      try {
        body = JSON.parse(await readBounded(response, limits.maxResponseBytes));
      } catch (e) {
        if (e instanceof ProviderError) throw e;
        throw new ProviderError('provider_bad_response');
      }
      const choice = body.choices?.[0];
      if (choice?.finish_reason === 'length') throw new ProviderError('output_truncated');
      const text = choice?.message?.content;
      if (typeof text !== 'string' || !text) throw new ProviderError('provider_bad_response');
      return { text };
    },
  };
}
