// Swaalia hors ligne : chaque fichier chargé est gardé en cache ; le bouton « Télécharger le jeu » met tout en cache d'un coup.
const C = 'swaalia-v1';   // v2 : la page est toujours redemandée au serveur (pas de copie périmée)
const FLAG = '__swaalia_cache_only__';   // marqueur du mode « jouer depuis le cache » (réglages du jeu)
let cacheOnly = null;   // null = pas encore relu depuis le cache
async function isCacheOnly() {
  if (cacheOnly === null) {
    try { cacheOnly = !!(await (await caches.open(C)).match(FLAG)); } catch (er) { cacheOnly = false; }
  }
  return cacheOnly;
}
self.addEventListener('install', e => self.skipWaiting());
self.addEventListener('activate', e => e.waitUntil(self.clients.claim()));
self.addEventListener('fetch', e => {
  const r = e.request; if (r.method !== 'GET') return; const u = new URL(r.url); if (u.origin !== location.origin) return;
  const page = r.mode === 'navigate' || u.pathname.endsWith('/') || u.pathname.endsWith('.html') || u.pathname.endsWith('offline.json');
  e.respondWith((async () => {
    if (await isCacheOnly()) {
      // Mode cache : on sert uniquement la copie téléchargée, aucune requête ne part vers le serveur.
      const m = await caches.match(r, { ignoreSearch: true }) || (page ? await caches.match('./index.html') : null);
      if (m) return m;
      if (!page) return new Response('', { status: 504, statusText: 'Cache only' });
      // Page absente du cache : on laisse passer vers le réseau pour ne pas bloquer le jeu.
    }
    if (page) {   // la page : d'abord le réseau (pour les mises à jour), sinon la copie gardée
      return fetch(r.mode === 'navigate' ? r.url : r, { cache: 'no-cache' }).then(res => { const cp = res.clone(); caches.open(C).then(c => c.put(r, cp)); return res; }).catch(() => caches.match(r, { ignoreSearch: true }).then(m => m || caches.match('./index.html')));
    }
    return caches.match(r).then(m => m || fetch(r).then(res => { if (res.ok) { const cp = res.clone(); caches.open(C).then(c => c.put(r, cp)); } return res; }).catch(() => caches.match(r, { ignoreSearch: true })));
  })());
});
self.addEventListener('message', e => {
  if (!e.data) return;
  if (e.data.t === 'cacheOnly') {
    cacheOnly = !!e.data.v;
    e.waitUntil((async () => {
      const c = await caches.open(C);
      if (cacheOnly) await c.put(FLAG, new Response('1')); else await c.delete(FLAG);
    })());
    return;
  }
  if (e.data.t !== 'dl') return; const port = e.ports[0];
  e.waitUntil((async () => {
    const list = await (await fetch('offline.json', { cache: 'no-store' })).json(), c = await caches.open(C); let n = 0;
    for (let i = 0; i < list.length; i += 2) {
      await Promise.all(list.slice(i, i + 2).map(async f => { try { if (!(await c.match(f, { ignoreSearch: true }))) { const res = await fetch(f); if (res.ok) await c.put(f, res); } } catch (er) {} n++; }));
      port.postMessage({ n, tot: list.length });
    }
    port.postMessage({ done: true, tot: list.length });
  })());
});
