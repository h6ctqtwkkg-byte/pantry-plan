// Fake Kroger responses exercise the public API wire format and one-time cart authorization.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { loadConfig } from '../gateway/config.js';
import { createGateway } from '../gateway/server.js';

const credentials = { PANTRY_KROGER_CLIENT_ID: 'test-client', PANTRY_KROGER_CLIENT_SECRET: 'test-secret' };

async function withGateway(config, fetchImpl, run) {
  const server = createGateway(config, { fetchImpl });
  await new Promise((resolve) => server.listen(0, '127.0.0.1', resolve));
  const root = `http://127.0.0.1:${server.address().port}/v1/kroger/`;
  const post = (path, body, headers = {}) => fetch(root + path, {
    method: 'POST', body: JSON.stringify(body), headers: { 'content-type': 'application/json', ...headers },
  });
  try {
    await run(root, post);
  } finally {
    server.closeAllConnections();
    await new Promise((resolve) => server.close(resolve));
  }
}

test('Kroger pilot stays off without credentials and refuses a public bind', async () => {
  assert.throws(() => loadConfig({ ...credentials, PANTRY_GATEWAY_HOST: '0.0.0.0' }), /loopback/);
  await withGateway(loadConfig({}), () => assert.fail('Unexpected Kroger request'), async (_, post) => {
    assert.equal((await post('stores', { zip: '45202' })).status, 503);
    assert.equal((await post('stores', { zip: '45202' }, { origin: 'https://example.invalid' })).status, 403);
  });
});

test('Kroger lists exact-store pickup products and adds reviewed UPC quantities once after shopper sign-in', async () => {
  const config = loadConfig(credentials);
  const writes = [];
  const grants = [];
  const listedItem = { size: '2 lb', price: { regular: 4.49, promo: 3.19 },
    fulfillment: { curbside: true }, inventory: { stockLevel: 'HIGH' } };
  const result = (data) => Response.json({ data });
  const fake = async (url, init) => {
    assert.equal(url.origin, 'https://api.kroger.com');
    if (url.pathname.endsWith('/token')) {
      const grant = init.body.get('grant_type');
      grants.push(grant);
      if (grant === 'client_credentials') assert.equal(init.body.get('scope'), 'product.compact');
      else {
        assert.equal(init.body.get('code'), 'fixture-code');
        assert.equal(init.body.get('redirect_uri'), config.kroger.redirectURI);
      }
      return Response.json({ access_token: grant, expires_in: 1800 });
    }
    if (url.pathname.endsWith('/locations')) {
      assert.equal(url.searchParams.get('filter.zipCode.near'), '45202');
      assert.equal(url.searchParams.get('filter.chain'), 'KROGER');
      assert.equal(init.headers.authorization, 'Bearer client_credentials');
      return result([{ locationId: '01400751', name: 'Example Kroger',
        address: { addressLine1: '1 Test Ave', city: 'Cincinnati', state: 'OH' } }]);
    }
    if (url.pathname.endsWith('/products')) {
      assert.equal(url.searchParams.get('filter.locationId'), '01400751');
      assert.equal(url.searchParams.get('filter.term'), 'white rice');
      return result([
        { upc: '0001111040101', description: 'White rice', items: [listedItem] },
        { upc: '0001111040102', description: 'Delivery rice', items: [{ ...listedItem, fulfillment: { delivery: true } }] },
        { upc: '0001111040103', description: 'Sold out rice', items: [{ ...listedItem, inventory: { stockLevel: 'TEMPORARILY_OUT_OF_STOCK' } }] },
      ]);
    }
    assert.equal(url.pathname, '/v1/cart/add');
    assert.equal(init.method, 'PUT');
    assert.equal(init.headers.authorization, 'Bearer authorization_code');
    writes.push(JSON.parse(init.body));
    return new Response(null, { status: 204 });
  };

  await withGateway(config, fake, async (root, post) => {
    assert.equal((await post('stores', { zip: '1234' })).status, 400);
    const { stores } = await (await post('stores', { zip: '45202' })).json();
    assert.equal(stores[0].address, '1 Test Ave, Cincinnati, OH');
    const { products } = await (await post('products', { storeId: stores[0].id, term: 'white rice' })).json();
    assert.deepEqual(products, [{ upc: '0001111040101', name: 'White rice', size: '2 lb', priceCents: 319, variableWeight: false }]);

    const { handle, authorizeURL } = await (await post('sign-in', {})).json();
    const authorize = new URL(authorizeURL);
    const state = authorize.searchParams.get('state');
    assert.equal(authorize.searchParams.get('scope'), 'cart.basic:write');
    assert.notEqual(state, handle);
    const cart = { handle, items: [{ upc: products[0].upc, quantity: 2 }] };
    assert.equal((await post('cart', cart)).status, 401);
    assert.equal((await fetch(root + 'callback?code=fixture-code&state=invalid')).status, 400);
    assert.equal((await fetch(root + 'callback?' + new URLSearchParams({ code: 'fixture-code', state }))).status, 200);
    assert.deepEqual(writes, [], 'OAuth never writes the cart');

    const [first, repeat] = await Promise.all([post('cart', cart), post('cart', cart)]);
    assert.deepEqual([first.status, repeat.status].sort(), [200, 401]);
    assert.deepEqual(writes, [{ items: [{ upc: '0001111040101', quantity: 2, modality: 'PICKUP' }] }]);
    assert.deepEqual(grants, ['client_credentials', 'authorization_code']);
  });
});
