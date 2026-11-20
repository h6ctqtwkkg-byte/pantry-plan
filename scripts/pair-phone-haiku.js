// Temporary, phone-pinned HTTPS entrance to the food matcher on a private Mac interface.
import { execFileSync } from 'node:child_process';
import { createHash, randomBytes, timingSafeEqual, X509Certificate } from 'node:crypto';
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { createServer } from 'node:https';
import { BlockList, isIPv4, isIPv6 } from 'node:net';
import { networkInterfaces, tmpdir } from 'node:os';
import { join } from 'node:path';
import { pathToFileURL } from 'node:url';
import { loadConfig } from '../gateway/config.js';
import { createGateway } from '../gateway/server.js';

// Food matching and dinner ideas: both go to Haiku with the same request shape and limits.
const ROUTES = new Set(['/v1/food-preferences', '/v1/dinner-ideas']);
const MAX_BODY = 8 * 1024;
const REQUEST_LIMIT = 12;
const SESSION_MS = 60 * 60 * 1000;

function privateIPv4(address) {
  if (!isIPv4(address)) return false;
  const [first, second] = address.split('.').map(Number);
  return first === 10 || (first === 172 && second >= 16 && second <= 31) || (first === 192 && second === 168);
}

export function selectLanAddress(interfaces, requested) {
  const names = Object.keys(interfaces);
  const order = [...new Set(['en0', 'en1', ...names])];
  const addresses = order.flatMap(name => interfaces[name] ?? [])
    .filter(entry => !entry.internal && privateIPv4(entry.address)).map(entry => entry.address);
  if (requested) {
    if (!addresses.includes(requested)) throw new Error('PANTRY_HAIKU_LAN_IP must be a private IPv4 address assigned to this Mac.');
    return requested;
  }
  if (addresses.length) return addresses[0];
  // An IPv6-only Wi-Fi network can expose a CLAT IPv4 address that other devices cannot use.
  // Choose a Wi-Fi/Ethernet IPv6 address and accept peers on this local prefix only.
  const local = order.filter(name => /^en[0-9]+$/.test(name))
    .flatMap(name => interfaces[name] ?? [])
    .find(entry => !entry.internal && isIPv6(entry.address) && entry.cidr?.endsWith('/64')
      && /^(?:[23][0-9a-f]{3}|f[cd][0-9a-f]{2}):/i.test(entry.address));
  if (local) return local.address;
  throw new Error('Connect this Mac to the same private Wi-Fi network as the iPhone.');
}

function temporaryIdentity(address) {
  const dir = mkdtempSync(join(tmpdir(), 'pantry-haiku-'));
  try {
    // OpenSSL and macOS LibreSSL both accept a configuration file for the IP subjectAltName.
    const config = join(dir, 'identity.cnf'), key = join(dir, 'key.pem'), cert = join(dir, 'cert.pem');
    writeFileSync(config, [
      '[req]', 'prompt=no', 'distinguished_name=dn', 'x509_extensions=ext',
      '[dn]', 'CN=Pantry Plan phone pairing',
      '[ext]', 'basicConstraints=critical,CA:FALSE', 'keyUsage=critical,digitalSignature,keyEncipherment',
      'extendedKeyUsage=serverAuth', 'subjectAltName=IP:' + address,
    ].join('\n') + '\n');
    execFileSync('openssl', ['req', '-x509', '-newkey', 'rsa:2048', '-sha256', '-nodes', '-days', '1',
      '-keyout', key, '-out', cert, '-config', config], { stdio: 'ignore', timeout: 10_000, env: { PATH: process.env.PATH, LANG: 'C' } });
    return { key: readFileSync(key), cert: readFileSync(cert) };
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
}

function hasBearer(request, secret) {
  const header = request.headers.authorization;
  if (typeof header !== 'string' || !/^Bearer [a-f0-9]{64}$/.test(header)) return false;
  return timingSafeEqual(Buffer.from(header.slice(7), 'hex'), secret);
}

function jsonError(res, status, code) {
  if (res.destroyed || res.headersSent) return;
  res.writeHead(status, { 'content-type': 'application/json', 'cache-control': 'no-store', connection: 'close' });
  res.end(JSON.stringify({ error: { code } }));
}

function listen(server, host) {
  return new Promise((resolve, reject) => {
    server.once('error', reject);
    server.listen(0, host, () => { server.off('error', reject); resolve(server.address().port); });
  });
}

function close(server) {
  const done = new Promise(resolve => server.close(resolve));
  server.closeAllConnections();
  return done;
}

// Production calls this only after selectLanAddress. Tests bind solely to loopback with a fake model.
export async function startPhoneCompanion({ address, apiKey, fetchImpl = fetch, sessionMs = SESSION_MS, requestLimit = REQUEST_LIMIT }) {
  if (!apiKey || /\s/.test(apiKey)) throw new Error('Set ANTHROPIC_API_KEY in this Terminal before starting the companion.');
  let localIPv6;
  if (isIPv6(address)) {
    const assigned = Object.entries(networkInterfaces()).filter(([name]) => /^en[0-9]+$/.test(name))
      .flatMap(([, entries]) => entries ?? []).some(entry => entry.address === address && entry.cidr?.endsWith('/64'));
    if (!assigned) throw new Error('The Wi-Fi IPv6 address must belong to this Mac.');
    localIPv6 = new BlockList();
    localIPv6.addSubnet(address, 64, 'ipv6');
  } else if (!(privateIPv4(address) || address === '127.0.0.1')) throw new Error('A private network address is required.');

  const phoneSecret = randomBytes(32), innerSecret = randomBytes(32);
  const identity = temporaryIdentity(address);
  const pin = createHash('sha256').update(new X509Certificate(identity.cert).raw).digest('hex');
  const config = loadConfig({
    ANTHROPIC_API_KEY: apiKey, PANTRY_GATEWAY_HOST: '127.0.0.1', PANTRY_GATEWAY_PORT: '0',
    PANTRY_GATEWAY_MAX_BODY_BYTES: String(MAX_BODY), PANTRY_AI_MAX_CONCURRENT: '1',
    PANTRY_AI_REQUESTS_PER_MINUTE: '4', PANTRY_AI_REQUESTS_PER_DAY: String(REQUEST_LIMIT),
    PANTRY_AI_TIMEOUT_MS: '45000',
  });
  const inner = createGateway(config, { fetchImpl, authenticate: request => hasBearer(request, innerSecret) });
  const innerPort = await listen(inner, '127.0.0.1');
  const shutdown = new AbortController();
  let remaining = requestLimit;

  async function forward(req, res) {
    if (!ROUTES.has(req.url)) return jsonError(res, 404, 'not_found');
    if (req.method !== 'POST') return jsonError(res, 405, 'method_not_allowed');
    if (req.headers.origin !== undefined) return jsonError(res, 403, 'forbidden');
    if (!hasBearer(req, phoneSecret)) return jsonError(res, 401, 'unauthenticated');
    if (req.headers['content-type']?.split(';')[0].trim().toLowerCase() !== 'application/json') return jsonError(res, 415, 'json_required');
    if (Number(req.headers['content-length']) > MAX_BODY) return jsonError(res, 413, 'body_too_large');
    if (remaining === 0) return jsonError(res, 429, 'daily_cap_reached');
    const chunks = [];
    let size = 0;
    for await (const chunk of req.iterator({ destroyOnReturn: false })) {
      size += chunk.length;
      if (size > MAX_BODY) return jsonError(res, 413, 'body_too_large');
      chunks.push(chunk);
    }
    const body = Buffer.concat(chunks);
    let payload;
    try { payload = JSON.parse(body.toString('utf8')); } catch { return jsonError(res, 400, 'invalid_request'); }
    if (payload?.schemaVersion === 1 && payload.checkConnection === true && Object.keys(payload).length === 2) {
      res.writeHead(200, { 'content-type': 'application/json', 'cache-control': 'no-store' });
      res.end(JSON.stringify({ schemaVersion: 1, connected: true }));
      return;
    }
    // Multiple phones/requests can finish uploading in a different order.
    if (remaining === 0) return jsonError(res, 429, 'daily_cap_reached');
    remaining--;
    const canceled = new AbortController();
    const onClose = () => { if (!res.writableEnded) canceled.abort(); };
    res.once('close', onClose);
    try {
      const response = await fetch('http://127.0.0.1:' + innerPort + req.url, {
        method: 'POST', redirect: 'error', signal: AbortSignal.any([shutdown.signal, canceled.signal, AbortSignal.timeout(55_000)]),
        headers: { 'content-type': 'application/json', authorization: 'Bearer ' + innerSecret.toString('hex') },
        body,
      });
      // This is the internal, schema-validated gateway response, never the provider's raw reply.
      const data = Buffer.from(await response.arrayBuffer());
      if (res.destroyed) return;
      res.writeHead(response.status, { 'content-type': 'application/json', 'cache-control': 'no-store', connection: 'close' });
      res.end(data);
    } finally { res.off('close', onClose); }
  }

  const outer = createServer({
    ...identity, minVersion: 'TLSv1.2', handshakeTimeout: 5000, maxHeaderSize: 4096,
    headersTimeout: 5000, requestTimeout: 10_000, connectionsCheckingInterval: 1000,
  }, (req, res) => { forward(req, res).catch(() => jsonError(res, 502, 'provider_unreachable')); });
  if (localIPv6) {
    outer.prependListener('connection', socket => {
      if (!socket.remoteAddress || !localIPv6.check(socket.remoteAddress, 'ipv6')) socket.destroy();
    });
  }
  outer.maxConnections = 12;
  outer.maxRequestsPerSocket = 1;
  let port;
  try { port = await listen(outer, address); }
  catch (err) { await close(inner); throw err; }

  let stopping;
  const stop = () => {
    if (!stopping) {
      clearTimeout(timer);
      shutdown.abort();
      stopping = Promise.all([close(outer), close(inner)]);
    }
    return stopping;
  };
  const timer = setTimeout(stop, sessionMs);
  const pairing = 'pantryplan://pair?host=' + address + '&port=' + port + '#' + pin + '.' + phoneSecret.toString('hex');
  return { pairing, stop };
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  try {
    const address = selectLanAddress(networkInterfaces(), process.env.PANTRY_HAIKU_LAN_IP);
    const { pairing, stop } = await startPhoneCompanion({ address, apiKey: process.env.ANTHROPIC_API_KEY });
    console.log('Paste this private pairing code into Pantry Plan on your iPhone, on the same Wi-Fi:');
    console.log(pairing);
    console.log('Keep this terminal open. The code expires in one hour. Up to 12 food requests or dinner ideas; Ctrl-C ends the session.');
    for (const signal of ['SIGINT', 'SIGTERM', 'SIGHUP']) process.once(signal, stop);
  } catch (err) {
    console.error('Companion could not start. ' + err.message);
    process.exitCode = 1;
  }
}
