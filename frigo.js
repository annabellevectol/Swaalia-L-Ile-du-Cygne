// Jeu du frigo : ranger chaque aliment sur la bonne étagère (fruits, légumes, poissons, œufs et lait, boissons)
(function () {
  const A = 'assets/frigo/';
  const CAT = [
    { k: 'fruit', ic: 'c_fruit', it: ['banane', 'mangue', 'coco', 'ananas', 'papaye', 'citron', 'goyave', 'goyave2', 'passion'] },
    { k: 'legume', ic: 'c_legume', it: ['patate', 'manioc', 'tomate', 'piment', 'carotte', 'concombre', 'gombo', 'oignon', 'poivron', 'chou', 'mais'] },
    { k: 'poisson', ic: 'c_poisson', it: ['poisson', 'crevette', 'crabe', 'pince', 'coquillage', 'sardine', 'poulpe', 'moule'] },
    { k: 'laitage', ic: 'c_laitage', it: ['oeuf', 'boite_oeufs', 'lait', 'fromage', 'yaourt', 'beurre'] },
    { k: 'boisson', ic: 'c_boisson', it: ['jus', 'lait_coco', 'limonade', 'eau', 'carafe', 'smoothie', 'the'] },
  ];
  // étagères dans l'image 768×1376 : étiquette (y) et bas de l'étagère (pose des aliments)
  const SH = [[408, 466], [553, 610], [697, 755], [835, 897], [978, 1030]];
  const BW = 768, BH = 1376, TIME = 60;
  let ov, st, items, cur, score, miss, t0, raf, filled;
  function css() {
    const s = document.createElement('style');
    s.textContent = '#frOv{position:fixed;inset:0;z-index:60;display:none;align-items:center;justify-content:center;background:#a9d6df;touch-action:none;user-select:none;-webkit-user-select:none;font-family:Swa,"Trebuchet MS",system-ui,sans-serif}'
      + '#frOv .bd{position:relative;height:100%;max-height:100vh;aspect-ratio:768/1376;background:url(' + A + 'bg.png) center/100% 100%}'
      + '#frOv .ic{position:absolute;width:9%;transform:translate(-50%,-50%)}'
      + '#frOv .fd{position:absolute;width:9%;height:7%;object-fit:contain;object-position:50% 100%;transform:translate(-50%,-100%);pointer-events:none;transition:left .25s,top .25s}'
      + '#frOv .go{position:absolute;width:17%;transform:translate(-50%,-50%);filter:drop-shadow(0 4px 6px rgba(0,0,0,.25));touch-action:none;cursor:grab}'
      + '#frOv .go.sh{animation:frSh .35s}@keyframes frSh{0%,100%{margin-left:0}25%{margin-left:-10px}75%{margin-left:10px}}'
      + '#frOv .hud{position:absolute;top:2%;left:4%;right:4%;display:flex;justify-content:space-between;align-items:center;font-weight:800;font-size:clamp(16px,2.6vh,26px);color:#5a3f6e}'
      + '#frOv .hud span{display:flex;align-items:center;gap:6px;background:#fff8ecd9;border-radius:99px;padding:4px 12px 4px 4px}'
      + '#frOv .hud img{height:2.2em}'
      + '#frOv .x{background:none;border:0;padding:0}#frOv .x img{height:2.6em}'
      + '#frOv .fx{position:absolute;width:8%;transform:translate(-50%,-50%);pointer-events:none;animation:frFx .7s forwards}@keyframes frFx{to{transform:translate(-50%,-160%) scale(1.4);opacity:0}}'
      + '#frOv .end{position:absolute;inset:30% 10% auto;background:#fff8ec;border:3px solid #c9a35a;border-radius:24px;padding:20px;text-align:center;color:#5a3f6e;font-weight:800;font-size:22px;display:none}'
      + '#frOv .end img{height:44px;vertical-align:middle}#frOv .end button{margin-top:14px;border:2px solid #c9a35a;background:#e4d6fa;border-radius:99px;padding:8px 22px;font-size:18px;font-weight:800;color:#4b2a7a}';
    document.head.appendChild(s);
  }
  function P(x, y) { return { left: (x / BW * 100) + '%', top: (y / BH * 100) + '%' }; }
  function put(el, x, y) { const p = P(x, y); el.style.left = p.left; el.style.top = p.top; }
  function img(src, cls) { const i = new Image(); i.src = A + src + '.png'; i.className = cls; i.draggable = false; return i; }
  function next() {
    if (!items.length) return end();
    const n = items.pop(); cur = img(n.it, 'go'); cur.dataset.c = n.c; put(cur, 384, 185); st.appendChild(cur);
  }
  function shelfAt(y) { for (let i = 0; i < SH.length; i++) { const top = i ? SH[i - 1][1] : 330; if (y > top && y < SH[i][1] + 10) return i; } return -1; }
  function drop(x, y) {
    const s = shelfAt(y), el = cur;
    if (s === +el.dataset.c) {
      const n = filled[s]++, fx = [150, 205, 330, 385, 440, 180][n % 6], fy = SH[s][1];
      const f = img(el.src.split('/').pop().replace('.png', ''), 'fd'); put(f, fx, fy); st.appendChild(f); el.remove();
      const e = img('etoile', 'fx'); put(e, fx, fy - 40); st.appendChild(e); setTimeout(() => e.remove(), 700);
      score++; hud(); try { window.blip && blip(660 + score * 12, .08, 'sine', .06); } catch (er) {}
      next();
    } else {
      miss++; el.classList.remove('sh'); void el.offsetWidth; el.classList.add('sh'); put(el, 384, 185);
      const e = img('erreur', 'fx'); put(e, x, y); st.appendChild(e); setTimeout(() => e.remove(), 700);
    }
  }
  function hud() { ov.querySelector('.sc').textContent = score; }
  function tick() {
    const left = Math.max(0, TIME - (performance.now() - t0) / 1000);
    ov.querySelector('.tm').textContent = Math.ceil(left);
    if (left <= 0) return end();
    raf = requestAnimationFrame(tick);
  }
  function end() {
    cancelAnimationFrame(raf); if (cur) cur.remove(); cur = null;
    const e = ov.querySelector('.end'); e.querySelector('b').textContent = score; e.style.display = 'block';
  }
  function start() {
    st.querySelectorAll('.fd,.go').forEach(e => e.remove()); ov.querySelector('.end').style.display = 'none';
    items = []; CAT.forEach((c, i) => c.it.slice().sort(() => Math.random() - .5).slice(0, 6).forEach(it => items.push({ it, c: i })));
    for (let i = items.length - 1; i > 0; i--) { const j = Math.random() * (i + 1) | 0; [items[i], items[j]] = [items[j], items[i]]; }
    score = 0; miss = 0; filled = [0, 0, 0, 0, 0]; hud(); t0 = performance.now(); next(); tick();
  }
  window.openFrigo = function () {
    if (!ov) {
      css(); ov = document.createElement('div'); ov.id = 'frOv';
      ov.innerHTML = '<div class="bd"><div class="hud"><span><img src="' + A + 'chrono.png" alt=""><i class="tm"></i></span><span><img src="' + A + 'etoile.png" alt=""><i class="sc"></i></span><button class="x" aria-label="Fermer"><img src="assets/ui/mm/x.png" alt=""></button></div>'
        + '<div class="end"><img src="' + A + 'etoile.png" alt=""> <b></b><br><button class="re" aria-label="Rejouer">↻</button></div></div>';
      document.body.appendChild(ov); st = ov.querySelector('.bd');
      CAT.forEach((c, i) => { const e = img(c.ic, 'ic'); put(e, 267, SH[i][0]); st.appendChild(e); });
      ov.querySelector('.x').onclick = () => { cancelAnimationFrame(raf); ov.style.display = 'none'; };
      ov.querySelector('.re').onclick = start;
      st.addEventListener('pointerdown', e => {
        if (!cur || e.target !== cur) return; e.preventDefault();
        const r = st.getBoundingClientRect(), k = BW / r.width;
        const mv = ev => put(cur, (ev.clientX - r.left) * k, (ev.clientY - r.top) * k);
        const up = ev => { removeEventListener('pointermove', mv); removeEventListener('pointerup', up); drop((ev.clientX - r.left) * k, (ev.clientY - r.top) * k); };
        addEventListener('pointermove', mv); addEventListener('pointerup', up);
      });
    }
    ov.style.display = 'flex'; start();
  };
  window.frigoOpen = () => !!ov && ov.style.display === 'flex';
})();
