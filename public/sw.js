// The app opens with no network. The network is first, so a new version shows at
// once; the last answer of each file stays for the train.
const name = "morse";

self.addEventListener("install", () => self.skipWaiting());
self.addEventListener("activate", event => event.waitUntil(self.clients.claim()));
self.addEventListener("fetch", event => {
  const { request } = event;
  const url = new URL(request.url);
  const base = new URL(self.registration.scope);
  if (request.method !== "GET" || url.origin !== base.origin || !url.pathname.startsWith(base.pathname)) return;
  const path = url.pathname.slice(base.pathname.length);
  if (path.startsWith("radif")) return;
  const page = request.mode === "navigate";
  const key = page ? base.href : request.url;
  // `Vary` names the headers of the request: a module and its copy differ there.
  const kept = () => caches.match(key, { ignoreVary: true });
  event.respondWith(
    fetch(request)
      .then(async response => {
        // The server behind the proxy is down.
        if (response.status >= 500) return (await kept()) ?? response;
        if (response.ok && !response.redirected) {
          const copy = response.clone();
          event.waitUntil(caches.open(name).then(cache => cache.put(key, copy)));
        }
        return response;
      })
      .catch(async () => (await kept()) ?? Response.error()),
  );
});
