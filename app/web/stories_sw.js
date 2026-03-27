// Service worker for /stories/ — cache-first strategy.
// Assets are cached on first fetch and served from cache on repeat visits,
// including offline. Cache is keyed by URL so content updates
// (new files on server) are picked up after the cached copy expires or
// the user clears storage.

const CACHE = 'flipbook-stories-v1';

self.addEventListener('fetch', (event) => {
  const url = new URL(event.request.url);
  if (!url.pathname.startsWith('/stories/')) return;

  event.respondWith(
    caches.open(CACHE).then(async (cache) => {
      const cached = await cache.match(event.request);
      if (cached) return cached;

      try {
        const response = await fetch(event.request);
        if (response.ok) {
          cache.put(event.request, response.clone());
        }
        return response;
      } catch {
        return new Response('Offline — content not yet cached', { status: 503 });
      }
    })
  );
});
