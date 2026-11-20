import assert from 'node:assert/strict';
import { createHash } from 'node:crypto';
import { request } from 'node:https';
import { once } from 'node:events';
import { test } from 'node:test';
import { selectLanAddress, startPhoneCompanion } from '../scripts/pair-phone-haiku.js';

test('the companion chooses a private interface and an override must be assigned to the Mac', () => {
  const interfaces = {
    utun5: [{ address: '172.16.1.1' }], en1: [{ address: '169.254.6.1' }, { address: '192.168.0.2' }],
    en0: [{ address: '2001:db8::1' }, { address: '10.2.3.4' }], lo0: [{ internal: true, address: '127.0.0.1' }],
  };
  assert.equal(selectLanAddress(interfaces), '10.2.3.4');
  assert.equal(selectLanAddress(interfaces, '192.168.0.2'), '192.168.0.2');
  for (const address of ['0.0.0.0', '127.0.0.1', '169.254.6.1', '10.2.3.5', '1.1.1.1']) {
    assert.throws(() => selectLanAddress(interfaces, address), /assigned/);
  }
  assert.throws(() => selectLanAddress({ en0: [{ address: '172.32.1.1' }] }), /private Wi-Fi/);
});

const matcher = { preferredRecipeIds: ['turkey-penne'], excludedRecipeIds: ['fried-rice'], unmatchedFoods: ['mango'] };
const fixture = JSON.stringify({ schemaVersion: 1, text: 'pasta, no eggs, mango' });

async function pinnedRequest(pairing, { method = 'POST', path = '/v1/food-preferences', headers = {}, body = fixture } = {}) {
  const url = new URL(pairing);
  const [pin, token] = url.hash.slice(1).split('.');
  assert.match(pin, /^[0-9a-f]{64}$/);
  assert.match(token, /^[0-9a-f]{64}$/);
  // The fixture cert is self-signed. As on the phone, verify the out-of-band pin BEFORE sending the bearer.
  const { connect } = await import('node:tls');
  const socket = connect({ host: url.searchParams.get('host'), port: Number(url.searchParams.get('port')), rejectUnauthorized: false });
  try {
    await once(socket, 'secureConnect');
    const peerPin = createHash('sha256').update(socket.getPeerCertificate().raw).digest('hex');
    assert.equal(peerPin, pin, 'phone pairing certificate mismatch');
    return await new Promise((resolve, reject) => {
      const req = request({
        method, host: url.searchParams.get('host'), port: Number(url.searchParams.get('port')), path,
        createConnection: () => socket,
        headers: { authorization: 'Bearer ' + token, 'content-type': 'application/json', ...headers },
      }, res => {
        const chunks = [];
        res.on('data', chunk => chunks.push(chunk));
        res.on('end', () => resolve({ status: res.statusCode, data: JSON.parse(Buffer.concat(chunks).toString()) }));
        res.on('error', reject);
      });
      req.on('error', reject);
      req.end(body);
    });
  } finally { socket.destroy(); }
}

test('a pinned phone can use only the authenticated food endpoint and its session request allowance', async t => {
  let calls = 0;
  const testSession = await startPhoneCompanion({ address: '127.0.0.1', apiKey: 'made-up', requestLimit: 1,
    fetchImpl: async (url, init) => {
      assert.equal(url, 'https://api.anthropic.com/v1/messages');
      assert.equal(init.headers['x-api-key'], 'made-up');
      calls++;
      return Response.json({ content: [{ type: 'text', text: JSON.stringify(matcher) }], stop_reason: 'end_turn' });
    } });
  t.after(testSession.stop);
  for (const [opts, status] of [
    [{ headers: { authorization: 'Bearer ' + '0'.repeat(64) } }, 401],
    [{ headers: { origin: 'http://example.com' } }, 403],
    [{ path: '/v1/meal-draft' }, 404], [{ path: '/v1/food-preferences?q=1' }, 404],
    [{ method: 'PUT' }, 405], [{ headers: { 'content-type': 'text/plain' } }, 415],
    [{ body: 'x'.repeat(8200) }, 413],
  ]) assert.equal((await pinnedRequest(testSession.pairing, opts)).status, status);
  const check = await pinnedRequest(testSession.pairing, { body: JSON.stringify({ schemaVersion: 1, checkConnection: true }) });
  assert.equal(check.status, 200);
  assert.equal(check.data.connected, true);
  assert.equal(calls, 0);
  const res = await pinnedRequest(testSession.pairing);
  assert.equal(res.status, 200);
  assert.deepEqual(res.data, { schemaVersion: 1, ...matcher });
  assert.equal((await pinnedRequest(testSession.pairing)).status, 429);
  assert.equal(calls, 1);
  await testSession.stop();
  await assert.rejects(pinnedRequest(testSession.pairing), { code: 'ECONNREFUSED' });
});

test('expiry closes the listener even without any phone requests', async t => {
  const session = await startPhoneCompanion({ address: '127.0.0.1', apiKey: 'made-up', sessionMs: 1,
    fetchImpl: () => { throw new Error('provider should never be called'); } });
  t.after(session.stop);
  await new Promise(resolve => setTimeout(resolve, 30));
  await assert.rejects(pinnedRequest(session.pairing), { code: 'ECONNREFUSED' });
});

test('missing credentials stop startup', async () => {
  await assert.rejects(startPhoneCompanion({ address: '127.0.0.1', apiKey: '' }), /Set ANTHROPIC_API_KEY/);
});

test('IPv6-only Wi-Fi uses the local /64 and skips transition and tunnel addresses', () => {
  const interfaces = {
    en0: [
      { address: '192.0.0.2', cidr: '192.0.0.2/32', internal: false },
      { address: 'fe80::abcd', cidr: 'fe80::abcd/64', internal: false },
      { address: '2001:db8::9', cidr: '2001:db8::9/64', internal: false },
    ],
    utun9: [{ address: 'fd01::55', cidr: 'fd01::55/64', internal: false }],
  };
  assert.equal(selectLanAddress(interfaces), '2001:db8::9');
  assert.throws(() => selectLanAddress({ utun9: interfaces.utun9 }), /private Wi-Fi/);
});
