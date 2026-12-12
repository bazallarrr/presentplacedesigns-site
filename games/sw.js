// Offline cache for the arcade. After the first visit, everything plays with no internet.
importScripts("list.js");

const CACHE = "arcade-v" + self.ARCADE_VERSION;
const FILES = [
  "./",
  "index.html",
  "list.js",
  "manifest.webmanifest",
  "icon-192.png",
  "icon-512.png",
  ...self.ARCADE_GAMES.filter(g => !g.appOnly).map(g => "play/" + g.file)
];

self.addEventListener("install", e => {
  e.waitUntil(caches.open(CACHE).then(c => c.addAll(FILES)).then(() => self.skipWaiting()));
});

self.addEventListener("activate", e => {
  e.waitUntil(
    caches.keys()
      .then(keys => Promise.all(keys.filter(k => k.startsWith("arcade-") && k !== CACHE).map(k => caches.delete(k))))
      .then(() => self.clients.claim())
  );
});

// Network first (so new games show up when online), cache when offline.
self.addEventListener("fetch", e => {
  if (e.request.method !== "GET") return;
  e.respondWith(
    fetch(e.request)
      .then(res => {
        if (res.ok && new URL(e.request.url).origin === location.origin) {
          const copy = res.clone();
          caches.open(CACHE).then(c => c.put(e.request, copy));
        }
        return res;
      })
      .catch(() => caches.match(e.request, { ignoreSearch: true }))
  );
});
