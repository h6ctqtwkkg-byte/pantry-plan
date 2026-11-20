export class ProviderError extends Error {
  constructor(code, status = null) {
    super(code);
    this.name = 'ProviderError';
    this.code = code;
    this.status = status;
  }
}

/** Reads at most maxBytes of a response body; a larger body is an error, not a truncated answer. */
export async function readBounded(response, maxBytes) {
  const chunks = [];
  let total = 0;
  for await (const chunk of response.body ?? []) {
    total += chunk.length;
    if (total > maxBytes) throw new ProviderError('provider_response_too_large');
    chunks.push(chunk);
  }
  return Buffer.concat(chunks.map((c) => Buffer.from(c))).toString('utf8');
}

export function statusError(status) {
  if (status === 401 || status === 403) return new ProviderError('provider_auth_failed', status);
  if (status === 404) return new ProviderError('provider_model_unavailable', status);
  if (status === 408 || status === 429) return new ProviderError('provider_rate_limited', status);
  if (status >= 500) return new ProviderError('provider_unavailable', status);
  return new ProviderError('provider_rejected_request', status);
}

/** Network failures and aborts become stable codes. Provider error bodies are never passed on. */
export async function callProvider(fetchImpl, url, init) {
  try {
    return await fetchImpl(url, init);
  } catch (e) {
    if (init.signal?.aborted) throw e;
    throw new ProviderError('provider_unreachable');
  }
}
