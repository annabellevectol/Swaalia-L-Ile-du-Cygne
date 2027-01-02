// Swaalia hors ligne : chaque fichier chargé est gardé en cache ; le bouton « Télécharger le jeu » met tout en cache d'un coup.
//
// CONSIGNE À CHAQUE MISE EN LIGNE DU JEU (chaque changement, sans exception) :
//   1. incrémenter VERSION ci-dessous, au même numéro que game.js?v=… dans index.html ;
//   2. pousser index.html + game.js + sw.js ensemble ;
//   3. offline.json (la liste des fichiers hors ligne, avec empreintes) est régénéré tout seul
//      par le robot .github/workflows/offline.yml à chaque poussée sur main : ne pas l'éditer à la main.
// Au redémarrage suivant, le jeu compare offline.json à ce qui est sur l'appareil et prévient
// l'enfant avec un bandeau « Mise à jour du jeu » ; seuls les fichiers changés ou manquants
// sont retéléchargés. Les sauvegardes (localStorage / IndexedDB) ne sont jamais touchées ici.
//
// Deux caches : le cache de version (page + scripts, purgé à chaque nouvelle version) et le
// cache des images/sons (stable, gardé d'une version à l'autre pour ne pas perdre le hors ligne).
// Safari refuse une réponse redirigée servie par le service worker pour une navigation
// (« Response served by service worker has redirections ») et Cloudflare redirige /index.html
// vers / : toute réponse redirigée est reconstruite propre avant d'être servie ou mise en cache.
const VERSION = '1087';
const C = 'swaalia-v' + VERSION;      // page et scripts de cette version
const CA = 'swaalia-assets';          // images, sons, polices : gardés entre les versions
const estAsset = p => p.startsWith('/assets/') || /\/icon(192|512)\.png$/.test(p);
self.addEventListener('install', e => self.skipWaiting());
self.addEventListener('activate', e => e.waitUntil((async () => {
  // récupérer les images/sons des anciens caches avant de les purger (hors ligne préservé),
  // jamais une réponse redirigée, jamais l'ancienne page ni les anciens scripts
  try {
    const noms = await caches.keys(), cible = await caches.open(CA);
    for (const n of noms) {
      if (n === C || n === CA || !n.startsWith('swaalia-')) continue;
      try {
        const vieux = await caches.open(n);
        for (const req of await vieux.keys()) {
          const u = new URL(req.url);
          if (!estAsset(u.pathname)) continue;
          if (await cible.match(req)) continue;
          const res = await vieux.match(req);
          if (res && !res.redirected) await cible.put(req, res).catch(() => {});
        }
      } catch (er) {}
    }
    await Promise.all(noms.filter(n => n !== C && n !== CA).map(n => caches.delete(n)));
  } catch (er) {}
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
      if (out.ok && !u.pathname.endsWith('offline.json')) { const cp = out.clone(), cp2 = out.clone(); caches.open(C).then(c => { c.put(r, cp).catch(() => {}); if (u.pathname === '/' || u.pathname.endsWith('/index.html')) c.put('./', cp2).catch(() => {}); }).catch(() => {}); }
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
      if (out.ok) { const cp = out.clone(); caches.open(estAsset(u.pathname) ? CA : C).then(c => c.put(r, cp)).catch(() => {}); }
      return out;
    } catch (er) { const m2 = m || await caches.match(r, { ignoreSearch: true }); return m2 ? propre(m2) : Response.error(); }
  }));
});
self.addEventListener('message', e => {
  if (!e.data) return;
  if (e.data.t === 'version') { if (e.ports[0]) e.ports[0].postMessage({ version: VERSION }); return; }
  if (e.data.t !== 'dl') return; const port = e.ports[0];
  e.waitUntil((async () => {
    const j = await (await fetch('offline.json', { cache: 'no-store' })).json(), list = Array.isArray(j) ? j : Object.keys(j.files || {}); let n = 0;
    for (let i = 0; i < list.length; i += 6) {
      await Promise.all(list.slice(i, i + 6).map(async f => { try { const deja = await caches.match(f, { ignoreSearch: true }); if (!deja || deja.redirected) { const res = await fetch(f, { cache: 'no-cache' }); if (res.ok) { const c = await caches.open(estAsset('/' + f) ? CA : C); await c.put(f, await propre(res)); if (f === 'index.html') { const r2 = await fetch('./', { cache: 'no-cache' }); if (r2.ok) await c.put('./', await propre(r2)).catch(() => {}); } } } } catch (er) {} n++; }));
      if (port) port.postMessage({ n, tot: list.length });
    }
    if (port) port.postMessage({ done: true, tot: list.length });
  })());
});
