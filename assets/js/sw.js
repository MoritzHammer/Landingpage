// Service Worker: nur damit die Seite als App installierbar ist.
// Bewusst ohne Cache für die Startseite: welche Dienste sichtbar sind, entscheidet
// der Server je nach Netz, deshalb kommt "/" immer frisch vom Server.
// Offline zeigt die App eine kurze Hinweisseite. Die Cache-Version folgt dem Kit.
const OFFLINE = "/offline.html";
const CACHE = "startseite-{{ .version }}";
const FILES = [OFFLINE, {{ range .files }}"{{ . }}", {{ end }}];
self.addEventListener("install", (e) => {
  e.waitUntil(caches.open(CACHE).then((c) => c.addAll(FILES)));
  self.skipWaiting();
});
self.addEventListener("activate", (e) => {
  e.waitUntil(caches.keys().then((ks) => Promise.all(ks.filter((k) => k !== CACHE).map((k) => caches.delete(k)))).then(() => self.clients.claim()));
});
self.addEventListener("fetch", (e) => {
  if (e.request.mode !== "navigate") return;
  e.respondWith(fetch(e.request).catch(() => caches.match(OFFLINE))); // kit-ok: Service Worker braucht fetch
});
