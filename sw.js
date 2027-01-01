// Swaalia hors ligne : chaque fichier chargé est gardé en cache ; le bouton « Télécharger le jeu » met tout en cache d'un coup.
// v1084 : Safari refuse une réponse redirigée servie par le service worker pour une navigation
// (« Response served by service worker has redirections »). Cloudflare redirige /index.html vers /,
// donc toute réponse redirigée est reconstruite propre avant d'être servie ou mise en cache,
// et l'ancien cache (qui peut contenir la réponse redirigée) est purgé à l'activation.
// Les sauvegardes (localStorage / IndexedDB) ne sont jamais touchées ici.
const C = 'swaalia-v2';
self.addEventListener('install', e => self.skipWaiting());
self.addEventListener('activate', e => e.waitUntil((async () => {
  const noms = await caches.keys();
  await Promise.all(noms.filter(n => n !== C).map(n => caches.delete(n)));
  await self.clients.claim();
})()));
// Reconstruit une réponse redirigée en réponse propre (même contenu, plus de redirection).
async function propre(res) {
  if (!res || !res.redirected) return res;
  const buf = await res.clone().arrayBuffer();
  const h = new Headers(res.headers);
  h.delete('content-encoding'); h.delete('content-length');
  return new Response(buf, { status: 200, statusText: 'OK', headers: h });
}
self.addEventListener('fetch', e => {
  const r = e.request; if (r.method !== 'GET') return; const u = new URL(r.url); if (u.origin !== location.origin) return;
  const page = r.mode === 'navigate' || u.pathname.endsWith('/') || u.pathname.endsWith('.html') || u.pathname.endsWith('offline.json');
  if (page) {   // la page : d'abord le réseau (pour les mises à jour), sinon la copie gardée
    e.respondWith(fetch(r.mode === 'navigate' ? r.url : r, { cache: 'no-cache' }).then(async res => {
      const out = await propre(res);
      if (out.ok) { const cp = out.clone(), cp2 = out.clone(); caches.open(C).then(c => { c.put(r, cp).catch(() => {}); if (u.pathname === '/' || u.pathname.endsWith('/index.html')) c.put('./', cp2).catch(() => {}); }).catch(() => {}); }
      return out;
    }).catch(async () => {
      const m = await caches.match(r, { ignoreSearch: true }) || await caches.match('./') || await caches.match('./index.html');
      return m ? propre(m) : Response.error();
    }));
    return;
  }
  e.respondWith(caches.match(r).then(async m => {
    if (m && !m.redirected) return m;
    try {
      const res = await fetch(r), out = await propre(res);
      if (out.ok) { const cp = out.clone(); caches.open(C).then(c => c.put(r, cp)).catch(() => {}); }
      return out;
    } catch (er) { const m2 = m || await caches.match(r, { ignoreSearch: true }); return m2 ? propre(m2) : Response.error(); }
  }));
});
self.addEventListener('message', e => {
  if (!e.data || e.data.t !== 'dl') return; const port = e.ports[0];
  e.waitUntil((async () => {
    const j = await (await fetch('offline.json', { cache: 'no-store' })).json(), list = Array.isArray(j) ? j : Object.keys(j.files || {}), c = await caches.open(C); let n = 0;
    for (let i = 0; i < list.length; i += 6) {
      await Promise.all(list.slice(i, i + 6).map(async f => { try { const deja = await c.match(f, { ignoreSearch: true }); if (!deja || deja.redirected) { const res = await fetch(f); if (res.ok) await c.put(f, await propre(res)); } } catch (er) {} n++; }));
      port.postMessage({ n, tot: list.length });
    }
    port.postMessage({ done: true, tot: list.length });
  })());
});
