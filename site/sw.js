// Service Worker: nur damit die Seite als App installierbar ist.
// Bewusst ohne Cache für die Startseite: welche Dienste sichtbar sind, entscheidet
// der Server je nach Netz, deshalb kommt "/" immer frisch vom Server.
// Offline zeigt die App eine kurze Hinweisseite.
const OFFLINE = "/offline.html";
const CACHE = "startseite-v3";
self.addEventListener("install", (e) => {
  e.waitUntil(caches.open(CACHE).then((c) => c.addAll([OFFLINE, "/style.css?v=13", "/fonts/big-shoulders-display-latin.woff2", "/fonts/instrument-sans-latin.woff2"])));
  self.skipWaiting();
});
self.addEventListener("activate", (e) => {
  e.waitUntil(caches.keys().then((ks) => Promise.all(ks.filter((k) => k !== CACHE).map((k) => caches.delete(k)))).then(() => self.clients.claim()));
});
self.addEventListener("fetch", (e) => {
  if (e.request.mode !== "navigate") return;
  e.respondWith(fetch(e.request).catch(() => caches.match(OFFLINE)));
});
