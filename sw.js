// Easy Dinners service worker: offline app shell only.
// Caches ONLY the static files listed below. User data lives in localStorage and is
// never written to Cache Storage. Other requests pass through untouched.
// Update strategy: bump VERSION when shipped files change. The new worker installs,
// then waits; the page shows "Update ready" and the user chooses when to reload.
const VERSION = 'pantry-plan-v1.0.6';
const ASSETS = [
  './',
  './index.html',
  './styles.css',
  './manifest.webmanifest',
  './src/app.js',
  './src/engine.js',
  './src/plan.js',
  './src/meals.js',
  './src/planner.js',
  './src/prices.js',
  './src/store.js',
  './data/sample-catalog.js',
  './icons/icon.svg',
  './icons/icon-192.png',
  './icons/icon-512.png',
  './icons/icon-maskable-512.png',
  './icons/apple-touch-icon.png',
];
const ASSET_URLS = new Set(ASSETS.map((p) => new URL(p, self.registration.scope).href));
const APP_PATHS = new Set(['./', './index.html'].map((p) => new URL(p, self.registration.scope).pathname));

self.addEventListener('install', (event) => {
  event.waitUntil(caches.open(VERSION).then((c) => c.addAll(ASSETS)));
});

self.addEventListener('activate', (event) => {
  event.waitUntil((async () => {
    const keys = await caches.keys();
    await Promise.all(keys.filter((k) => k.startsWith('pantry-plan-') && k !== VERSION).map((k) => caches.delete(k)));
    await self.clients.claim();
  })());
});

self.addEventListener('message', (event) => {
  if (event.data?.type === 'SKIP_WAITING') self.skipWaiting();
});

self.addEventListener('fetch', (event) => {
  const req = event.request;
  if (req.method !== 'GET') return;
  const url = new URL(req.url);
  if (url.origin !== self.location.origin) return;
  if (req.mode === 'navigate') {
    // The planner uses hash routes. Leave other documents, including the launch page, to the network.
    if (!APP_PATHS.has(url.pathname)) return;
    event.respondWith(caches.match('./index.html', { cacheName: VERSION }).then((hit) => hit || fetch(req)));
    return;
  }
  url.search = '';
  url.hash = '';
  if (!ASSET_URLS.has(url.href)) return; // not an app asset: never cached
  event.respondWith(caches.match(url.href, { cacheName: VERSION }).then((hit) => hit || fetch(req)));
});
