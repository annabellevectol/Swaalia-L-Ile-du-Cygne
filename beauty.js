// Salle de beauté de Myah : coiffure, maquillage à frotter, bijoux, hauts et manucure (rien n'est gardé en jeu)
(function () {
  const A = 'assets/beauty/', W = 780, H = 766, V = '?v=38';
  // images chargées seulement quand on s'en sert (sinon trop de mémoire sur iPhone : le jeu se fermait)
  const IM = {}, lazy = (k, n) => { let i = null; Object.defineProperty(IM, k, { configurable: true, enumerable: true, get() { if (!i) { i = new Image(); i.onload = () => { if (ov && ov.style.display === 'flex') render(); }; i.src = A + n + V; } return i; } }); };
  const load = n => n;   // (nom seulement : lazy() fait le reste)
  [['wet', 'wet.png'], ['foam', 'foam.png'], ['face', 'face.png'], ['glitter', 'glitter.png'], ['tank', 'skin_tank.png'], ['hands', 'hands.jpg'], ['feet', 'feet.jpg'], ['toes', 'toes.png'], ['nails', 'nails.png'], ['brush', 'brush.png']].forEach(([k, n]) => lazy(k, n));
  const N = { hair: 12, ear: 6, neck: 6, glass: 8, top: 6, clip: 8, stk: 24 };
  const HAIR_LIFT = { 4: -24 }, hairLift = i => HAIR_LIFT[i] || 0;
  // Myah en pied : tenues (t = reste, tc = partie recolorable), chaussures (s_b = jambes dessous, s = chaussure), cheveux longs (h)
  const FW = 624, FH = 936, FK = 76.8 / 155, FX = 311.7 - 390 * FK, FY = 211.35 - 470 * FK, NT = 11, NS = 8, HAS2 = [2, 5, 6, 7, 8, 9, 10], TREF2 = [255.0, 255.0, 253.0, 255.0, 255.0, 253.8, 254.7, 254.2, 249.8, 251.4, 254.8], T2 = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10], TREF = [253.8, 70.7, 88.6, 205.9, 163.5, 46.2, 201.0, 101.1, 78.0, 200.4, 87.9];
  const FI = {}; const fl = n => FI[n] || (FI[n] = (() => {
    const i = new Image(); i.decoding = 'async';
    i.onload = () => {
      if (!ov || ov.style.display !== 'flex') return;
      if (n[0] === 't' || n[0] === 's') {
        if (tab !== 'fb' || !B) return;
        const active = ['t' + B.tenue, 't' + B.tenue + 'c', ...(HAS2.includes(B.tenue) ? ['t' + B.tenue + 'd'] : []), 's' + B.shoe, 's' + B.shoe + '_b'];
        if (!active.includes(n)) return;
      }
      render();
    };
    i.src = A + 'fb/' + n + '.png' + V; return i;
  })());
  const preloadTenue = i => ['t' + i, 't' + i + 'c', ...(HAS2.includes(i) ? ['t' + i + 'd'] : [])].forEach(fl);
  lazy('head', 'z_head.png');
  for (const k in N) for (let i = 0; i < N[k]; i++) lazy(k + i, k + i + '.png');
  const WT = ['shampoo', 'shower', 'dryer', 'comb'];   /* ni pichet ni serviette */ WT.forEach(t => lazy('ico_' + t, 'ico_' + t + '.png'));
  const WTL = { shampoo: 'Shampoing', shower: 'Douchette', pitcher: 'Pichet', towel: 'Serviette', dryer: 'Sèche-cheveux', comb: 'Coiffer' };
  let wtool = 'shampoo', foamC, wetC; const DROPS = []; let dropT = 0;
  function dropTick() {   // les gouttes tombent tant qu'il en reste
    const now = performance.now(), dt = Math.min(.05, (now - (dropTick.l || now)) / 1000); dropTick.l = now;
    if (down && ptr && tab === 'hair' && B.wash && (wtool === 'shower' || wtool === 'pitcher')) for (let i = 0; i < (wtool === 'pitcher' ? 2 : 3); i++) DROPS.push({ x: ptr[0] + (Math.random() - .5) * 110, y: ptr[1] + Math.random() * 30, vx: (Math.random() - .5) * 40, vy: 120 + Math.random() * 100, r: 6 + Math.random() * 6, life: .35 + Math.random() * .3 });
    for (let i = DROPS.length - 1; i >= 0; i--) { const d = DROPS[i]; d.vy += 900 * dt; d.x += d.vx * dt; d.y += d.vy * dt; d.life -= dt; if (d.life <= 0 || d.y > H + 20) DROPS.splice(i, 1); }
    render(); if (DROPS.length || down) requestAnimationFrame(dropTick); else dropTick.l = 0;
  }
  const IC = k => '<img src="' + A + 'mi_' + k + '.png' + V + '" alt="">';
  const ZI = { fard: IC('brush'), joues: IC('blush'), gloss: IC('gloss'), liner: IC('liner'), cils: IC('mascara'), _c: '<svg viewBox="0 0 40 26" width="34" height="22"><path d="M4 20 Q20 6 36 20" stroke="#5a2d55" stroke-width="3" fill="none"/><path d="M8 15 L4 8 M14 12 L12 4 M20 11 V3 M26 12 L28 4 M32 15 L36 8" stroke="#5a2d55" stroke-width="2.5" stroke-linecap="round"/></svg>', yeux: IC('eyes') };
  const ZONES = ['fard', 'joues', 'gloss', 'liner', 'cils', 'yeux'];
  ZONES.forEach(z => lazy('z_' + z, 'z_' + z + '.png'));
  const PAL2 = ['#ffffff', '#fce4ec', '#f8bbd0', '#e1bee7', '#d1c4e9', '#c5cae9', '#bbdefb', '#b2ebf2', '#c8e6c9', '#f0f4c3', '#fff9c4', '#ffe0b2', '#e53935', '#d81b60', '#8e24aa', '#3949ab', '#1e88e5', '#3f6fb5', '#1a237e', '#00897b', '#43a047', '#fdd835', '#fb8c00', '#6d4c41', '#9e9e9e', '#212121'];
  const PAL = ['#ff8a00', '#1e63d6', '#19d3e6', '#e53935', '#f6a5c0', '#f48fb1', '#e57373', '#ffb38a', '#ffd27f', '#fff08a', '#c5e1a5', '#80cbc4', '#81d4fa', '#90a4f8', '#b39ddb', '#ce93d8', '#ffffff', '#bdbdbd', '#8d6e63', '#3e2723', '#212121'];
  const ZA = { fard: .9, joues: .38, gloss: .5, liner: .95, cils: .95, yeux: .85 };
  const ZL = { fard: 'Paupières', joues: 'Joues', gloss: 'Gloss', liner: 'Eye-liner', cils: 'Cils', yeux: 'Yeux' };
  const cv = (w, h) => { const c = document.createElement('canvas'); c.width = w; c.height = h; return c; };
  let fsub = 't', tpart = 1, hand = 0, gpaint = {}, B, paint = {}, ov, main, ctx, tab = 'hair', zone = 'fard', col = PAL[0], glit = false, erase = false, nailTool = 'polish', stkSel = 0, clipSel = 0, down = null, ptr = null, outfitObserver = null;
  const clr = c => { if (!c) return cv(W, H); c.getContext('2d').clearRect(0, 0, W, H); return c; };   /* on vide les toiles au lieu d'en recréer (mémoire iPhone) */
  const reset = () => { B = { tenue: 0, tenueCol: null, tenueCol2: null, wax: false, shoe: 0, shoeCol: null, shoeGl: false, hair: -1, hairCol: null, ear: -1, earCol: null, neck: -1, neckCol: null, glass: -1, glassCol: null, top: -1, topCol: null, clips: [], mk: {}, nails: Array.from({ length: 10 }, () => ({ col: null, gl: false, stk: [] })), toes: Array.from({ length: 10 }, () => ({ col: null, gl: false, stk: [] })) }; pedi = false; NL = null; nailMasks = []; ZONES.forEach(z => { paint[z] = clr(paint[z]); gpaint[z] = clr(gpaint[z]); }); foamC = clr(foamC); wetC = clr(wetC); B.wash = true; B.hair = 5; wtool = 'shampoo'; tintCache.clear(); };
  // ---------- teinture des objets ----------
  const tintCache = new Map();
  const hex = h => [parseInt(h.slice(1, 3), 16), parseInt(h.slice(3, 5), 16), parseInt(h.slice(5, 7), 16)];
  function tinted(img, c, mode) {
    if (!c || !img.naturalWidth) return img; const key = img.src + c + mode; if (tintCache.has(key)) return tintCache.get(key); if (tintCache.size > 10) tintCache.delete(tintCache.keys().next().value);   /* limite la mémoire (le jeu se fermait sur iPhone) */
    const t = cv(img.naturalWidth, img.naturalHeight), g = t.getContext('2d'); g.drawImage(img, 0, 0);
    const d = g.getImageData(0, 0, t.width, t.height), p = d.data, [cr, cg, cb] = hex(c);
    for (let i = 0; i < p.length; i += 4) {
      if (p[i + 3] < 8) continue; const r = p[i], gg = p[i + 1], b = p[i + 2], mx = Math.max(r, gg, b), mn = Math.min(r, gg, b), s = mx ? (mx - mn) / mx : 0;
      if (mode === 'white') { if (s > .2 || mx < 140) continue; const k = mx / 255; p[i] = cr * k; p[i + 1] = cg * k; p[i + 2] = cb * k; }
      else if (mode && mode[0] === 'c') { const k = Math.min(1.6, (.299 * r + .587 * gg + .114 * b) / +mode.slice(1)); p[i] = Math.min(255, cr * k); p[i + 1] = Math.min(255, cg * k); p[i + 2] = Math.min(255, cb * k); }   // tissu : on garde les plis
      else if (mode === 'jewel') { if (!((s > .12 || mx > 220) && mx > 115)) continue; const l = (mx + mn) / 510, k = Math.min(1.25, l / .72); p[i] = Math.min(255, cr * k); p[i + 1] = Math.min(255, cg * k); p[i + 2] = Math.min(255, cb * k); }
      else { if (mx < 28) continue; const l = (mx + mn) / 510, k = .35 + l * 1.4; p[i] = Math.min(255, cr * k); p[i + 1] = Math.min(255, cg * k); p[i + 2] = Math.min(255, cb * k); }   // cheveux : on garde le relief des mèches
    }
    g.putImageData(d, 0, 0); tintCache.set(key, t); return t;
  }
  const glitCv = {}; function glitterTile(c) { if (glitCv[c]) return glitCv[c]; if (!IM.glitter.naturalWidth) return cv(8, 8); /* pas encore chargée */ const t = cv(256, 256), g = t.getContext('2d'); g.drawImage(IM.glitter, 0, 0, 256, 256); g.globalCompositeOperation = 'source-in'; g.fillStyle = c; g.fillRect(0, 0, 256, 256); g.globalCompositeOperation = 'lighter'; g.globalAlpha = .45; g.drawImage(IM.glitter, 0, 0); return (glitCv[c] = t); }
  const light = c => { const [r, g, b] = hex(c); return '#' + [r, g, b].map(v => Math.round(v + (255 - v) * .55).toString(16).padStart(2, '0')).join(''); };
  // ---------- dessin du visage ----------
  const tmp = cv(W, H), tg = tmp.getContext('2d');
  function drawMakeup(g) {
    for (const z of ZONES) { const m = B.mk[z]; if (!m || !(m.col || m.gcol)) continue;
      if (m.col) { tg.globalCompositeOperation = 'source-over'; tg.globalAlpha = 1; tg.clearRect(0, 0, W, H); tg.fillStyle = m.col; tg.fillRect(0, 0, W, H);
      tg.globalCompositeOperation = 'destination-in'; if (z !== 'yeux') tg.drawImage(paint[z], 0, 0); tg.drawImage(IM['z_' + z], 0, 0, W, H);
      g.save(); g.globalAlpha = ZA[z]; if (z === 'yeux') g.globalCompositeOperation = 'color'; g.drawImage(tmp, 0, 0); g.restore(); }
      if (m.gcol && z !== 'yeux') { tg.globalCompositeOperation = 'source-over'; tg.globalAlpha = 1; tg.clearRect(0, 0, W, H); tg.fillStyle = tg.createPattern(glitterTile(m.gcol), 'repeat'); tg.fillRect(0, 0, W, H); tg.fillRect(0, 0, W, H);   /* couleur des paillettes bien marquée */
        { const tw = performance.now() / 260, pt = tg.createPattern(glitterTile('#ffffff'), 'repeat'); pt.setTransform && pt.setTransform(new DOMMatrix([1, 0, 0, 1, (Math.floor(tw) % 7) * 37, (Math.floor(tw) % 5) * 53])); tg.fillStyle = pt; tg.globalAlpha = .2 + .3 * Math.abs(Math.sin(tw)); tg.globalCompositeOperation = 'lighter'; tg.fillRect(0, 0, W, H); tg.globalAlpha = 1; }
        tg.globalCompositeOperation = 'destination-in'; tg.drawImage(gpaint[z], 0, 0); tg.drawImage(IM['z_' + z], 0, 0, W, H); g.drawImage(tmp, 0, 0); }   // paillettes : leur propre couche et leur propre couleur
      if (z === 'yeux') { g.save(); g.globalAlpha = .35; g.drawImage(tmp, 0, 0); g.restore(); } }
  }
  function drawFace(g) {
    g.clearRect(0, 0, W, H); const bg = g.createLinearGradient(0, 0, 0, H); bg.addColorStop(0, '#fde7f3'); bg.addColorStop(1, '#e6dcfb'); g.fillStyle = bg; g.fillRect(0, 0, W, H);
    if (IM.face.naturalWidth) g.drawImage(IM.face, 0, 0, W, H);
    if (B.tenue >= 0) {   // la tenue choisie en pied, aussi sur le portrait (épaules)
      if (IM.tank.naturalWidth) g.drawImage(IM.tank, 0, 0, W, H);
      const c = clothes(); g.save(); g.beginPath(); g.rect(0, 640, W, H); g.clip(); g.setTransform(1 / FK, 0, 0, 1 / FK, -FX / FK, -FY / FK); g.drawImage(c, 0, 0); g.restore(); }
    if (B.neck >= 0) g.drawImage(tinted(IM['neck' + B.neck], B.neckCol, 'jewel'), 0, 0, W, H);
    drawMakeup(g);
    if (B.ear >= 0) g.drawImage(tinted(IM['ear' + B.ear], B.earCol, 'jewel'), 0, 0, W, H);
    if (B.wash) {   // routine shampoing : afro sec → mousse → rinçage (cheveux mouillés) → serviette
      const lay = (img, mask, inv) => { tg.globalCompositeOperation = 'source-over'; tg.globalAlpha = 1; tg.clearRect(0, 0, W, H); tg.drawImage(img, 0, 0, W, H); tg.globalCompositeOperation = inv ? 'destination-out' : 'destination-in'; tg.drawImage(mask, 0, 0); g.drawImage(tmp, 0, 0); };
      lay(tinted(IM.hair5, B.hairCol, 'hair'), wetC, true); lay(IM.wet, wetC, false); lay(IM.foam, foamC, false);
      if (DROPS.length) { g.save(); for (const d of DROPS) { const a = Math.min(1, d.life * 2); g.globalAlpha = .75 * a;   // gouttes d'eau dessinées
          g.fillStyle = '#bfe6ff'; g.strokeStyle = 'rgba(70,140,200,.8)'; g.lineWidth = 1.5; g.beginPath(); g.moveTo(d.x, d.y - d.r * 2.2); g.quadraticCurveTo(d.x + d.r * 1.1, d.y - d.r * .2, d.x, d.y + d.r); g.quadraticCurveTo(d.x - d.r * 1.1, d.y - d.r * .2, d.x, d.y - d.r * 2.2); g.fill(); g.stroke();
          g.globalAlpha = .9 * a; g.fillStyle = '#fff'; g.beginPath(); g.arc(d.x - d.r * .3, d.y - d.r * .5, d.r * .28, 0, 7); g.fill(); }
        g.restore(); }
      if (down && ptr && tab === 'hair' && wtool !== 'comb' && IM['ico_' + wtool].naturalWidth) { const ic = IM['ico_' + wtool], ih = wtool === 'shampoo' ? 290 : 310, iw = ih * ic.width / ic.height; const SP = { shower: [.73, .45], dryer: [.87, .24] }[wtool]; if (SP) g.drawImage(ic, ptr[0] - iw * SP[0], ptr[1] - ih * SP[1], iw, ih); else g.drawImage(ic, ptr[0] - iw * .15, ptr[1] - ih * .95, iw, ih); }   /* l'eau / l'air du dessin sortent là où on frotte */   // outils à la même hauteur
    } else if (B.hair >= 0) g.drawImage(tinted(IM['hair' + B.hair], B.hairCol, 'hair'), 0, hairLift(B.hair), W, H);
    for (const c of B.clips) { const im = tinted(IM['clip' + c.i], c.col, 'jewel'), w = 70 * c.s, h = w * (im.height / im.width); g.drawImage(im, c.x - w / 2, c.y - h / 2, w, h); }
    if (B.glass >= 0) g.drawImage(tinted(IM['glass' + B.glass], B.glassCol, 'white'), 0, 0, W, H);
  }
  // ---------- Myah en pied ----------
  let FAB = null; function fabric() { if (FAB) return FAB; const t = cv(48, 48), q = t.getContext('2d'), d = q.createImageData(48, 48), p = d.data;   // petite trame de tissu (fils croisés + grain)
    for (let y = 0; y < 48; y++) for (let x = 0; x < 48; x++) { const i = (y * 48 + x) * 4, w = ((x + y) % 4 < 2 ? 1 : -1) * 9 + ((x - y + 96) % 6 < 1 ? -10 : 0), n = (Math.random() - .5) * 22, v = w + n;
      p[i] = p[i + 1] = p[i + 2] = v > 0 ? 255 : 0; p[i + 3] = Math.min(255, Math.abs(v) * 2.2); }
    q.putImageData(d, 0, 0); return (FAB = t); }
  const clothC = cv(FW, FH), headC = cv(W, H), shoeC = cv(FW, FH), LN = new Map();
  function lines(img) { if (LN.has(img.src)) return LN.get(img.src); const t = cv(img.naturalWidth, img.naturalHeight), q = t.getContext('2d'); q.drawImage(img, 0, 0); const d = q.getImageData(0, 0, t.width, t.height), p = d.data;
    for (let i = 0; i < p.length; i += 4) if (Math.max(p[i], p[i + 1], p[i + 2]) > 110) p[i + 3] = 0; q.putImageData(d, 0, 0); if (LN.size > 3) LN.delete(LN.keys().next().value); LN.set(img.src, t); return t; }
  function clothes() { const ok = i => i.complete && i.naturalWidth;
    const q = clothC.getContext('2d'); q.globalCompositeOperation = 'source-over'; q.globalAlpha = 1; q.clearRect(0, 0, FW, FH);   // tissu : couleur + texture
      const tc = fl('t' + B.tenue + 'c'); if (ok(tc)) q.drawImage(tinted(tc, B.tenueCol, 'c' + TREF[B.tenue]), 0, 0);
      if (HAS2.includes(B.tenue)) { const td = fl('t' + B.tenue + 'd'); if (ok(td)) q.drawImage(tinted(td, B.tenueCol2, 'c' + TREF2[B.tenue]), 0, 0); }
      if (B.wax) {   // ciré : couleur plus profonde + reflets brillants
        q.globalCompositeOperation = 'multiply'; q.globalAlpha = .35; q.drawImage(clothC, 0, 0); q.globalAlpha = 1;
        q.globalCompositeOperation = 'source-atop'; const sx = q.createLinearGradient(200, 0, 424, 0);   // reflets verticaux qui suivent les jambes et le buste
        [[0, 0], [.18, 0], [.26, .38], [.34, 0], [.44, 0], [.5, .16], [.56, 0], [.68, 0], [.76, .38], [.84, 0], [1, 0]].forEach(([o, a]) => sx.addColorStop(o, 'rgba(255,255,255,' + a + ')'));
        q.fillStyle = sx; q.fillRect(0, 0, FW, FH);
        q.globalCompositeOperation = 'screen'; q.globalAlpha = .25; q.drawImage(clothC, 0, 0); q.globalAlpha = 1; q.globalCompositeOperation = 'source-atop';
        const sv = q.createLinearGradient(0, 230, 0, 900); sv.addColorStop(0, 'rgba(255,255,255,.22)'); sv.addColorStop(.5, 'rgba(255,255,255,0)'); sv.addColorStop(1, 'rgba(20,0,30,.18)'); q.fillStyle = sv; q.fillRect(0, 0, FW, FH);
      } else { q.globalCompositeOperation = 'source-atop'; q.globalAlpha = .45; q.fillStyle = q.createPattern(fabric(), 'repeat'); q.fillRect(0, 0, FW, FH); }
      q.globalAlpha = 1; const gr = q.createLinearGradient(0, 230, 0, 900); gr.addColorStop(0, 'rgba(255,255,255,.10)'); gr.addColorStop(1, 'rgba(30,10,40,.10)'); q.fillStyle = gr; q.fillRect(0, 0, FW, FH);
      return clothC; }
  function drawBody(g) {
    g.setTransform(1, 0, 0, 1, 0, 0); g.clearRect(0, 0, FW, FH); const bg = g.createLinearGradient(0, 0, 0, FH); bg.addColorStop(0, '#fde7f3'); bg.addColorStop(1, '#e6dcfb'); g.fillStyle = bg; g.fillRect(0, 0, FW, FH);
    const ok = i => i.complete && i.naturalWidth, L = [fl('s' + B.shoe + '_b'), fl('t' + B.tenue)];
    L.forEach(i => ok(i) && g.drawImage(i, 0, 0));
    g.drawImage(clothes(), 0, 0);
    const sh = fl('s' + B.shoe); if (B.shoe && ok(sh)) {   // chaussure : relief (lumière en haut, ombre en bas) et paillettes au choix
      const q = shoeC.getContext('2d'); q.globalCompositeOperation = 'source-over'; q.globalAlpha = 1; q.clearRect(0, 0, FW, FH); q.drawImage(tinted(sh, B.shoeCol, 'white'), 0, 0);
      q.globalCompositeOperation = 'source-atop'; const gr = q.createLinearGradient(0, 760, 0, 930); gr.addColorStop(0, 'rgba(255,255,255,.35)'); gr.addColorStop(.45, 'rgba(255,255,255,0)'); gr.addColorStop(1, 'rgba(40,20,50,.28)'); q.fillStyle = gr; q.fillRect(0, 700, FW, 236);
      for (const x of [262, 362]) { const rg = q.createRadialGradient(x, 880, 2, x, 880, 34); rg.addColorStop(0, 'rgba(255,255,255,.55)'); rg.addColorStop(1, 'rgba(255,255,255,0)'); q.fillStyle = rg; q.fillRect(x - 40, 840, 80, 80); }
      if (B.shoeGl) { const c = B.shoeCol || '#ffffff'; q.globalAlpha = .7; q.fillStyle = q.createPattern(glitterTile(light(c)), 'repeat'); q.fillRect(0, 700, FW, 236);
        const tw = performance.now() / 260, pt = q.createPattern(glitterTile('#ffffff'), 'repeat'); pt.setTransform && pt.setTransform(new DOMMatrix([1, 0, 0, 1, (Math.floor(tw) % 7) * 37, (Math.floor(tw) % 5) * 53])); q.fillStyle = pt; q.globalAlpha = .3 + .4 * Math.abs(Math.sin(tw)); q.globalCompositeOperation = 'lighter'; q.fillRect(0, 700, FW, 236);
        q.globalAlpha = 1; q.globalCompositeOperation = 'destination-in'; q.drawImage(sh, 0, 0); q.globalCompositeOperation = 'source-over'; q.drawImage(lines(sh), 0, 0); }   /* les traits du dessin restent visibles */
      g.drawImage(shoeC, 0, 0); }
    // la tête maquillée de la salle de beauté, posée sur le corps
    const h = headC.getContext('2d'); h.globalCompositeOperation = 'source-over'; h.clearRect(0, 0, W, H);
    if (IM.face.naturalWidth) h.drawImage(IM.face, 0, 0, W, H); drawMakeup(h);
    if (B.ear >= 0) h.drawImage(tinted(IM['ear' + B.ear], B.earCol, 'jewel'), 0, 0, W, H);
    h.globalCompositeOperation = 'destination-in'; if (IM.head.naturalWidth) h.drawImage(IM.head, 0, 0, W, H); h.globalCompositeOperation = 'source-over';
    if (B.ear >= 0) { h.save(); h.globalCompositeOperation = 'destination-over'; h.drawImage(tinted(IM['ear' + B.ear], B.earCol, 'jewel'), 0, 0, W, H); h.restore(); }
    if (B.glass >= 0) h.drawImage(tinted(IM['glass' + B.glass], B.glassCol, 'white'), 0, 0, W, H);
    g.save(); g.setTransform(FK, 0, 0, FK, FX, FY);
    if (B.neck >= 0) g.drawImage(tinted(IM['neck' + B.neck], B.neckCol, 'jewel'), 0, 0, W, H);
    g.drawImage(headC, 0, 0); g.restore();
    const hi = B.wash ? 5 : B.hair; if (hi >= 0) { const hh = fl('h' + hi); if (ok(hh)) g.drawImage(tinted(hh, B.hairCol, 'hair'), 0, hairLift(hi)); }
    g.save(); g.setTransform(FK, 0, 0, FK, FX, FY); for (const c of B.clips) { const im = tinted(IM['clip' + c.i], c.col, 'jewel'), w = 70 * c.s, hh = w * (im.height / im.width); g.drawImage(im, c.x - w / 2, c.y - hh / 2, w, hh); } g.restore();
  }
  // ---------- manucure ----------
  let pedi = false, NL = null, nailMasks = [], HW = 988, HH = 474;
  function prepNails() { if (NL || !IM[pedi ? 'toes' : 'nails'].naturalWidth) return; HW = IM[pedi ? 'toes' : 'nails'].naturalWidth; HH = IM[pedi ? 'toes' : 'nails'].naturalHeight; const t = cv(HW, HH), g = t.getContext('2d'); g.drawImage(IM[pedi ? 'toes' : 'nails'], 0, 0); const d = g.getImageData(0, 0, HW, HH).data; NL = new Uint8Array(HW * HH);
    for (let i = 0; i < NL.length; i++) if (d[i * 4 + 3] > 100) NL[i] = Math.round(d[i * 4] / 20);
    for (let n = 1; n <= 10; n++) { const m = cv(HW, HH), mg = m.getContext('2d'), md = mg.createImageData(HW, HH); let x0 = HW, y0 = HH, x1 = 0, y1 = 0; for (let i = 0; i < NL.length; i++) if (NL[i] === n) { md.data[i * 4 + 3] = 255; const x = i % HW, y = (i / HW) | 0; if (x < x0) x0 = x; if (x > x1) x1 = x; if (y < y0) y0 = y; if (y > y1) y1 = y; } mg.putImageData(md, 0, 0); nailMasks[n - 1] = { c: m, b: [x0, y0, x1, y1] }; } }
  function drawHands(g) {
    prepNails(); g.setTransform(1, 0, 0, 1, 0, 0); g.clearRect(0, 0, main.width, main.height); if (!IM[pedi ? 'feet' : 'hands'].naturalWidth) return; g.translate(-hand * HW / 2, 0); g.drawImage(IM[pedi ? 'feet' : 'hands'], 0, 0, HW, HH);
    if (!drawHands.t || drawHands.t.width !== HW) { drawHands.t = cv(HW, HH); drawHands.t2 = cv(HW, HH); }   /* toiles réutilisées (sinon trop de mémoire sur iPhone) */
    B.nails.forEach((nl, i) => { const M = nailMasks[i]; if (!M) return; const t = drawHands.t, q = t.getContext('2d'); q.globalCompositeOperation = 'source-over'; q.globalAlpha = 1; q.clearRect(0, 0, HW, HH);
      if (nl.col) { q.fillStyle = nl.col; q.fillRect(0, 0, HW, HH); if (nl.gl) { q.fillStyle = q.createPattern(glitterTile(light(nl.col)), 'repeat'); q.fillRect(0, 0, HW, HH); const tw = performance.now() / 260, pt = q.createPattern(glitterTile('#ffffff'), 'repeat'); pt.setTransform && pt.setTransform(new DOMMatrix([1, 0, 0, 1, (Math.floor(tw) % 7) * 37, (Math.floor(tw) % 5) * 53])); q.fillStyle = pt; q.globalAlpha = .55 + .45 * Math.abs(Math.sin(tw)); q.globalCompositeOperation = 'lighter'; q.fillRect(0, 0, HW, HH); q.globalCompositeOperation = 'source-over'; q.globalAlpha = 1; } }
      for (const s of nl.stk) { const im = IM['stk' + s.i], bw = M.b[2] - M.b[0], w = Math.max(14, bw * .5), h = w * im.height / im.width; q.drawImage(im, s.x - w / 2, s.y - h / 2, w, h); }
      q.globalCompositeOperation = 'destination-in'; q.drawImage(M.c, 0, 0); g.save(); if (nl.col) { g.globalCompositeOperation = 'source-over'; g.globalAlpha = .95; } g.drawImage(t, 0, 0); g.restore();
      if (nl.col) { g.save(); g.globalCompositeOperation = 'soft-light'; g.globalAlpha = .5; const t2 = drawHands.t2, q2 = t2.getContext('2d'); q2.globalCompositeOperation = 'source-over'; q2.clearRect(0, 0, HW, HH); q2.drawImage(IM[pedi ? 'feet' : 'hands'], 0, 0, HW, HH); q2.globalCompositeOperation = 'destination-in'; q2.drawImage(M.c, 0, 0); g.drawImage(t2, 0, 0); g.restore(); } });
    if (ptr && nailTool === 'polish' && IM.brush.naturalWidth) { g.drawImage(IM.brush, ptr[0] - 8, ptr[1] - IM.brush.height + 18, IM.brush.width, IM.brush.height); }
    g.setTransform(1, 0, 0, 1, 0, 0);
  }
  // ---------- interface ----------
  const css = `#btOv{position:fixed;inset:0;z-index:9000;background:rgba(40,20,60,.55);display:none;align-items:center;justify-content:center;font-family:inherit;touch-action:pan-y}
#btBox{overflow-y:auto;background:#fff7fb;border-radius:22px;border:3px solid #e8b4d4;width:min(96vw,520px);max-height:96vh;display:flex;flex-direction:column;overflow-x:hidden;-webkit-overflow-scrolling:touch;touch-action:pan-y;box-shadow:0 10px 40px rgba(0,0,0,.35)}
#btTop{display:flex;align-items:center;gap:6px;padding:8px 10px;background:#fde3f1}#btTop b{flex:1;text-align:center;color:#8a3a78;font-size:19px}
#btTop button,#btBot button{border:0;border-radius:14px;background:#fff;padding:7px 10px;font-size:15px;box-shadow:0 2px 0 #d9a7c8;color:#6b2f63}
#btCv{position:relative!important;left:auto!important;top:auto!important;transform:none!important;z-index:auto!important;height:44vh;width:100%;object-fit:contain;margin:0 auto;touch-action:none;background:#f3e8fb;display:block;border-radius:12px}
#btTabs{display:flex;gap:4px;padding:6px;overflow-x:auto}#btTabs button{flex:1;border:0;border-radius:12px;padding:7px 4px;background:#fff;font-size:13px;color:#6b2f63;white-space:nowrap;box-shadow:0 2px 0 #e0c2d8}#btTabs button.on{background:#f8bbd9;font-weight:700}
#btOpts,#btOpts *{touch-action:pan-y}#btOpts{display:flex;flex-wrap:wrap;gap:6px;justify-content:center;padding:4px 8px;max-height:27vh;overflow-y:auto;-webkit-overflow-scrolling:touch;overscroll-behavior:contain}#btOpts .it{width:52px;height:52px;border-radius:12px;background:#f1e4f7 center/contain no-repeat;border:2px solid #f0d3e6}#btOpts .it.on{border-color:#d0407a;box-shadow:0 0 0 2px #f8bbd9}
#btOpts .it.big{width:68px;height:68px;background-size:88%}#btOpts .tx{border:0;border-radius:12px;padding:7px 9px;background:#fff;color:#6b2f63;box-shadow:0 2px 0 #e0c2d8;font-size:13px}#btOpts .tx.on{background:#f8bbd9;font-weight:700}
#btOW{display:flex;align-items:stretch;touch-action:pan-y}#btOW #btOpts{flex:1}#btSB{width:20px;margin:4px 6px 4px 0;border:2px solid #d98cc0;border-radius:10px;background:#f8e6f1;position:relative;touch-action:none;display:none;cursor:grab}#btSB i{position:absolute;left:2px;right:2px;border-radius:6px;background:#a83275;min-height:24px;box-shadow:0 1px 3px rgba(70,20,50,.35)}
#btPal{display:flex;flex-wrap:wrap;gap:5px;justify-content:center;padding:4px 8px}#btPal i{width:26px;height:26px;border-radius:50%;border:2px solid #fff;box-shadow:0 0 0 1px #d6b3cc}#btPal i.on{box-shadow:0 0 0 3px #d0407a}
#btOpts .tx{font-size:24px;min-width:48px;min-height:46px;padding:4px 8px}#btOpts .tx img,#btTabs button img{height:34px;vertical-align:middle}#btTabs button{font-size:24px}#btBot button{font-size:26px;padding:6px 18px}#btTop button img{height:22px;width:22px;object-fit:contain;vertical-align:middle;display:block}#btTop button{min-width:38px;min-height:34px;display:flex;align-items:center;justify-content:center}#btBot{display:flex;gap:6px;justify-content:center;padding:6px 8px 10px;flex-wrap:wrap}
@media (orientation:portrait),(min-height:561px){#btBox{height:96vh;overflow:hidden}#btTop,#btTabs,#btPal{flex-shrink:0}#btOW{flex-shrink:0;max-height:24vh;min-height:0}#btOW #btOpts{max-height:24vh}#btCv{flex:1 1 0;min-height:0;height:auto!important;width:100%!important;max-width:none;margin:0}#btOpts{max-height:19vh}#btOpts .it{width:44px;height:44px}#btOpts .it.big{width:56px;height:56px}#btOpts .tx{min-width:42px;min-height:40px;padding:2px 6px}#btOpts .tx img{height:28px}#btTabs{padding:4px}#btTabs button{padding:4px 2px}#btTabs button img{height:28px}#btPal i{width:22px;height:22px}#btPal{gap:4px;padding:3px 8px 6px}}
@media (orientation:landscape) and (max-height:560px){#btCv{max-width:62vw}#btBox{width:min(98vw,980px);height:96vh;max-height:96vh;display:grid;grid-template-columns:auto 1fr;grid-template-rows:auto auto 1fr auto;overflow:hidden}
#btTop{grid-column:1/3;grid-row:1;padding:4px 10px}#btCv{grid-column:1;grid-row:2/5;height:calc(96vh - 54px);width:auto!important;max-width:62vw;margin:0 4px 6px 8px}
#btTabs{grid-column:2;grid-row:2;min-height:58px;flex-shrink:0}#btTabs button{min-height:48px}#btOW{grid-column:2;grid-row:3;min-height:0}#btOW #btOpts{max-height:none;height:100%;align-content:flex-start;align-items:flex-start}#btPal{grid-column:2;grid-row:4;padding-bottom:8px}}`;
  function build() {
    const st = document.createElement('style'); st.textContent = css; document.head.appendChild(st);
    ov = document.createElement('div'); ov.id = 'btOv'; ov.innerHTML = `<div id="btBox"><div id="btTop"><button id="btX">✕</button><b>💄 Salle de beauté</b><button id="btDl" aria-label="Télécharger">${IC('save')}</button><button id="btFr" aria-label="Encadrer">${IC('frame')}</button><button id="btR" title="Tout effacer">↺</button></div>
<canvas id="btCv" width="${W}" height="${H}"></canvas><div id="btTabs"></div><div id="btOW"><div id="btOpts"></div><div id="btSB"><i></i></div></div><div id="btPal"></div></div>`;
    document.body.appendChild(ov); main = ov.querySelector('#btCv'); ctx = main.getContext('2d');
    const T = [['hair', IC('hairbrush')], ['mk', IC('palette')], ['bij', IC('bijoux')], ['fb', IC('dress')], ['nail', IC('polish')]];
    const tabs = ov.querySelector('#btTabs'); T.forEach(([k, l]) => { const b = document.createElement('button'); b.innerHTML = l; b.dataset.t = k; b.onclick = () => { tab = k; ui(); }; tabs.appendChild(b); });
    ov.querySelector('#btX').onclick = close; ov.querySelector('#btR').onclick = () => { reset(); ui(); };
    sbInit(); ov.querySelector('#btDl').onclick = download; ov.querySelector('#btFr').onclick = frame;
    main.addEventListener('pointerdown', e => { e.preventDefault(); main.setPointerCapture(e.pointerId); down = pos(e); ptr = down; act(down, true); if (tab === 'hair' && (wtool === 'shower' || wtool === 'pitcher')) requestAnimationFrame(dropTick); });
    main.addEventListener('pointermove', e => { const p = pos(e); ptr = tab === 'nail' ? [p[0] + hand * HW / 2, p[1]] : p; if (down) act(p, false); else if (tab === 'nail') render(); });
    const up = () => { down = null; lastP = null; ptr = null; render(); };
    main.addEventListener('pointerleave', () => { if (tab === 'nail' && !down) { ptr = null; render(); } }); main.addEventListener('pointerup', up); main.addEventListener('pointercancel', up);
  }
  const pos = e => { const r = main.getBoundingClientRect(), s = Math.min(r.width / main.width, r.height / main.height), ox = (r.width - main.width * s) / 2, oy = (r.height - main.height * s) / 2; return [(e.clientX - r.left - ox) / s, (e.clientY - r.top - oy) / s]; };
  let lastP = null;
  function act(p, first) {
    if (tab === 'hair' && B.wash && wtool !== 'comb') {
      const brush = (c, mode, r) => { const g = c.getContext('2d'); g.globalCompositeOperation = mode; g.fillStyle = g.strokeStyle = '#fff'; g.lineCap = 'round'; g.lineWidth = r * 2; g.beginPath(); if (first || !lastP) { g.arc(p[0], p[1], r, 0, 7); g.fill(); } else { g.moveTo(lastP[0], lastP[1]); g.lineTo(p[0], p[1]); g.stroke(); } };
      if (wtool === 'shampoo') brush(foamC, 'source-over', 48);
      else if (wtool === 'shower' || wtool === 'pitcher') { brush(foamC, 'destination-out', 52); brush(wetC, 'source-over', 52); }
      else { brush(wetC, 'destination-out', 46); }
      lastP = p; render(); return; }
    if (tab === 'mk') { if (zone === 'yeux') { if (first) { B.mk.yeux = erase ? null : { col, gl: false }; render(); } return; }
      const m = B.mk[zone] = B.mk[zone] || {}; if (!erase) { if (glit) m.gcol = col; else m.col = col; }   // ✨ actif : on pose des paillettes (sur la couleur ou seules)
      const layers = erase ? [paint[zone], gpaint[zone]] : [glit ? gpaint[zone] : paint[zone]];
      for (const L of layers) { const g = L.getContext('2d'); g.globalCompositeOperation = erase ? 'destination-out' : 'source-over'; g.strokeStyle = g.fillStyle = '#fff'; g.lineCap = 'round'; g.lineWidth = zone === 'liner' ? 32 : 34;   /* eye-liner : pinceau large (la forme reste guidée par la zone), plus facile au doigt */
      g.beginPath(); if (first || !lastP) { g.arc(p[0], p[1], g.lineWidth / 2, 0, 7); g.fill(); } else { g.moveTo(lastP[0], lastP[1]); g.lineTo(p[0], p[1]); g.stroke(); } }
      lastP = p; if (first) lastP = p; render(); return; }
    if (tab === 'bij' && first) { const hit = B.clips.findIndex(c => Math.hypot(c.x - p[0], c.y - p[1]) < 32 * c.s); if (hit >= 0) { B.clips.splice(hit, 1); } else if (B.clips.length < 8) B.clips.push({ i: clipSel, x: p[0], y: p[1], s: 1, col: null }); render(); return; }
    if (tab === 'nail') { p = [p[0] + hand * HW / 2, p[1]]; ptr = p; const x = Math.round(p[0]), y = Math.round(p[1]); if (!NL) return; const xc = Math.max(0, Math.min(HW - 1, x)), yc = Math.max(0, Math.min(HH - 1, y)); let n = NL[yc * HW + xc] || 0; if (!n) { let bd = 1e9; nailMasks.forEach((M, i) => { if (!M) return; const cx = (M.b[0] + M.b[2]) / 2, cy = (M.b[1] + M.b[3]) / 2, d = Math.hypot(cx - x, cy - y); if (d < bd) { bd = d; n = i + 1; } }); if (bd > 170) n = 0; } if (!n) return render();   // on touche près d'un ongle : c'est le plus proche qui est verni
      const nl = B.nails[n - 1];
      if (nailTool === 'polish') { nl.col = erase ? null : col; nl.gl = glit; if (erase) nl.stk = []; }
      else if (first) { const hit = nl.stk.findIndex(s => Math.hypot(s.x - x, s.y - y) < 10); if (hit >= 0) nl.stk.splice(hit, 1); else { nl.stk.push({ i: stkSel, x, y }); if (nl.stk.length > 3) nl.stk.shift(); } }
      render(); }
  }
  function render() { if (tab === 'fb') { if (main.width !== FW) { main.width = FW; main.height = FH; } drawBody(ctx); } else if (tab === 'nail') { if (main.width !== HW / 2) { main.width = HW / 2; main.height = HH; } drawHands(ctx); } else { if (main.width !== W) { main.width = W; main.height = H; } drawFace(ctx); } }
  function opt(cls, html, on, fn, img) { const b = document.createElement(img ? 'div' : 'button'); b.className = cls + (on ? ' on' : ''); if (img) b.style.backgroundImage = 'url(' + A + img + V + ')'; else b.innerHTML = html; b.onclick = fn; return b; }
  function ui() {
    ov.querySelectorAll('#btTabs button').forEach(b => b.classList.toggle('on', b.dataset.t === tab));
    if (outfitObserver) { outfitObserver.disconnect(); outfitObserver = null; }
    const O = ov.querySelector('#btOpts'), P = ov.querySelector('#btPal'); O.innerHTML = ''; P.innerHTML = '';
    let target = null;   // ce que la palette colore
    if (tab === 'hair') { WT.forEach(t => O.appendChild(opt('it', '', B.wash ? wtool === t : t === 'comb', () => { if (t !== 'comb') { if (!B.wash) { B.wash = true; B.hair = 5; foamC.getContext('2d').clearRect(0, 0, W, H); wetC.getContext('2d').clearRect(0, 0, W, H); } } wtool = t; ui(); }, 'ico_' + t + '.png')));
      O.appendChild(document.createElement('br')).style.cssText = 'flex-basis:100%';
      if (!(B.wash && wtool === 'comb') && B.wash) { }
      else { O.appendChild(opt('tx', IC('none'), !B.wash && B.hair < 0, () => { B.wash = false; B.hair = -1; ui(); })); for (let i = 0; i < N.hair; i++) O.appendChild(opt('it', '', !B.wash && B.hair === i, () => { B.wash = false; B.hair = i; ui(); }, 'hair' + i + '.png')); }
      target = c => B.hairCol = c; }
    if (tab === 'top') { O.appendChild(opt('tx', IC('none'), B.top < 0, () => { B.top = -1; ui(); })); for (let i = 0; i < N.top; i++) O.appendChild(opt('it big', '', B.top === i, () => { B.top = i; ui(); }, 'th_top' + i + '.png')); target = c => B.topCol = c; }
    if (tab === 'mk') { ZONES.forEach(z => O.appendChild(opt('tx', ZI[z], zone === z && !erase, () => { zone = z; erase = false; ui(); })));
      O.appendChild(opt('tx', IC('glitter'), glit, () => { glit = !glit; erase = false; ui(); })); O.appendChild(opt('tx', IC('sponge'), erase, () => { erase = !erase; ui(); }));
      target = c => { erase = false; if (zone === 'yeux') { B.mk.yeux = { col: c, gl: false }; return; }   /* yeux : la pastille colore tout de suite, sans devoir d'abord toucher le visage */
        const m = B.mk[zone]; if (m) { if (glit) m.gcol = c; else m.col = c; } }; }
    if (tab === 'bij') { const sub = ov.dataset.bij || 'ear';
      [['ear', IC('ear')], ['neck', IC('neck')], ['glass', IC('glass')], ['clip', '<img src="' + A + 'clip0.png' + V + '">']].forEach(([k, l]) => O.appendChild(opt('tx', l, sub === k, () => { ov.dataset.bij = k; ui(); })));
      O.appendChild(document.createElement('br')).style.cssText = 'flex-basis:100%';
      if (sub === 'clip') { for (let i = 0; i < N.clip; i++) O.appendChild(opt('it big', '', clipSel === i, () => { clipSel = i; ui(); }, 'clip' + i + '.png')); target = c => { if (B.clips.length) B.clips[B.clips.length - 1].col = c; }; }
      else { O.appendChild(opt('tx', IC('none'), B[sub] < 0, () => { B[sub] = -1; ui(); })); for (let i = 0; i < N[sub]; i++) O.appendChild(opt('it big', '', B[sub] === i, () => { B[sub] = i; ui(); }, 'th_' + sub + i + '.png')); target = c => B[sub + 'Col'] = c; } }
    if (tab === 'fb') { O.appendChild(opt('tx', IC('dress'), fsub === 't', () => { fsub = 't'; ui(); })); O.appendChild(opt('tx', IC('shoes'), fsub === 's', () => { fsub = 's'; ui(); }));
      O.appendChild(document.createElement('br')).style.cssText = 'flex-basis:100%';
      if (fsub === 't') { if (HAS2.includes(B.tenue)) { if (tpart === 2 && !HAS2.includes(B.tenue)) tpart = 1;   // deux parties : on choisit laquelle colorier
          const dot = (n, c) => IC('part' + n) + '<span style="display:inline-block;width:26px;height:26px;border-radius:50%;border:3px solid #6b2f63;vertical-align:middle;margin-left:2px;background:' + (c || '#fff') + '"></span>';
          O.appendChild(opt('tx', dot(1, B.tenueCol), tpart === 1, () => { tpart = 1; ui(); })); O.appendChild(opt('tx', dot(2, B.tenueCol2), tpart === 2, () => { tpart = 2; ui(); })); O.appendChild(document.createElement('br')).style.cssText = 'flex-basis:100%'; } else tpart = 1;
        O.appendChild(opt('tx', IC('fabric'), !B.wax, () => { B.wax = false; ui(); })); O.appendChild(opt('tx', IC('shiny'), B.wax, () => { B.wax = true; ui(); })); O.appendChild(document.createElement('br')).style.cssText = 'flex-basis:100%';   // tissu ou ciré
        const outfits = [];
        for (let i = 0; i < NT; i++) {
          const item = opt('it big', '', B.tenue === i, () => {
            const rebuild = HAS2.includes(B.tenue) !== HAS2.includes(i);
            B.tenue = i;
            if (rebuild) return ui();
            O.querySelectorAll('[data-tenue]').forEach(b => b.classList.toggle('on', +b.dataset.tenue === i));
            render();
          }, 'fb/th_t' + i + '.png');
          item.dataset.tenue = i; item.onpointerenter = item.onpointerdown = () => preloadTenue(i);
          O.appendChild(item); outfits.push(item);
        }
        if ('IntersectionObserver' in window) {
          let warmed = 0;
          const observer = new IntersectionObserver(entries => {
            for (const entry of entries) if (entry.isIntersecting && warmed < 3) {
              observer.unobserve(entry.target); warmed++; preloadTenue(+entry.target.dataset.tenue);
            }
          }, { root: O, rootMargin: '32px' });
          outfitObserver = observer; outfits.forEach(item => observer.observe(item));
        }
        target = c => { if (tpart === 2) B.tenueCol2 = c; else B.tenueCol = c; }; }
      else { O.appendChild(opt('tx', IC('barefoot'), B.shoe === 0, () => { B.shoe = 0; ui(); })); O.appendChild(opt('tx', IC('glitter'), B.shoeGl, () => { B.shoeGl = !B.shoeGl; ui(); })); for (let i = 1; i < NS; i++) O.appendChild(opt('it big', '', B.shoe === i, () => { B.shoe = i; ui(); }, 'fb/th_s' + i + '.png')); target = c => B.shoeCol = c; } }
    if (tab === 'nail') { O.appendChild(opt('tx', IC('barefoot'), pedi, () => { pedi = !pedi; [B.nails, B.toes] = [B.toes, B.nails]; NL = null; nailMasks = []; hand = 0; ui(); })); O.appendChild(opt('tx', IC('swap'), false, () => { hand = 1 - hand; ui(); })); O.appendChild(opt('tx', IC('polish'), nailTool === 'polish' && !erase, () => { nailTool = 'polish'; erase = false; ui(); })); O.appendChild(opt('tx', IC('glitpol'), glit, () => { glit = !glit; ui(); })); O.appendChild(opt('tx', IC('sponge'), erase, () => { nailTool = 'polish'; erase = !erase; ui(); })); O.appendChild(opt('tx', IC('stickers'), nailTool === 'stk', () => { nailTool = 'stk'; ui(); }));
      if (nailTool === 'stk') { O.appendChild(document.createElement('br')).style.cssText = 'flex-basis:100%'; for (let i = 0; i < N.stk; i++) O.appendChild(opt('it', '', stkSel === i, () => { stkSel = i; ui(); }, 'stk' + i + '.png')); } }
    (tab === 'fb' || tab === 'top' ? PAL2 : PAL).forEach(c => { const i = document.createElement('i'); i.style.background = c; if (c === col) i.className = 'on'; i.onclick = () => { col = c; if (target) target(c); ui(); }; P.appendChild(i); });
    P.style.display = tab === 'nail' && nailTool === 'stk' ? 'none' : ''; O.scrollTop = 0; requestAnimationFrame(sbar);
    render();
  }
  function sbar() { const O = ov.querySelector('#btOpts'), S = ov.querySelector('#btSB'), t = S.firstChild, sh = O.scrollHeight, ch = O.clientHeight;   // barre de défilement visible (iPhone cache la sienne)
    if (sh <= ch + 4) { S.style.display = 'none'; return; } S.style.display = 'block'; const H2 = S.clientHeight, th = Math.max(24, H2 * ch / sh); t.style.height = th + 'px'; t.style.top = ((H2 - th) * O.scrollTop / (sh - ch)) + 'px'; }
  function sbInit() { const O = ov.querySelector('#btOpts'), S = ov.querySelector('#btSB'); O.addEventListener('scroll', sbar);
    const go = e => { const r = S.getBoundingClientRect(), f = Math.max(0, Math.min(1, (e.clientY - r.top) / r.height)); O.scrollTop = f * (O.scrollHeight - O.clientHeight); };
    S.addEventListener('pointerdown', e => { e.preventDefault(); S.setPointerCapture(e.pointerId); S.dr = 1; go(e); }); S.addEventListener('pointermove', e => S.dr && go(e)); S.addEventListener('pointerup', () => S.dr = 0); S.addEventListener('pointercancel', () => S.dr = 0); window.addEventListener('resize', () => ov && sbar()); }
  function snapshot(w, h) {   // l'image finale (visage) sur un fond doux
    const t = cv(w, h), g = t.getContext('2d'), f = cv(W, H); drawFace(f.getContext('2d'));
    const bg = g.createLinearGradient(0, 0, w, h); bg.addColorStop(0, '#fde7f3'); bg.addColorStop(1, '#e6dcfb'); g.fillStyle = bg; g.fillRect(0, 0, w, h);
    const s = Math.min(w / W, h / H); g.drawImage(f, (w - W * s) / 2, (h - H * s) / 2, W * s, H * s); return t;
  }
  function download() { const t = tab === 'nail' || tab === 'fb' ? main : snapshot(W, H); t.toBlob(b => { const a = document.createElement('a'); a.href = URL.createObjectURL(b); a.download = 'myah-beaute.png'; document.body.appendChild(a); a.click(); setTimeout(() => { URL.revokeObjectURL(a.href); a.remove(); }, 2000); }, 'image/png'); }
  function frame() { const t = snapshot(540, 405); if (window.beautyToFrame) window.beautyToFrame(t.toDataURL('image/jpeg', .88)); const b = ov.querySelector('#btFr'); const h = b.innerHTML; b.textContent = '✔'; setTimeout(() => b.innerHTML = h, 2200); }
  setInterval(() => { if (!ov || ov.style.display !== 'flex' || down) return; const g = Object.values(B.mk || {}).some(m => m && m.gcol) || (B.nails || []).some(n => n.gl && n.col) || (tab === 'fb' && B.shoeGl && B.shoe > 0); if (g) render(); }, 130);   // les paillettes scintillent
  function open() { if (!ov) { build(); reset(); } ov.style.display = 'flex'; tab = 'hair'; ui();  }
  function close() { ov.style.display = 'none'; reset(); if (window.beautyClosed) window.beautyClosed(); }
  window.openBeauty = open; window.beautyOpen = () => ov && ov.style.display === 'flex';
})();
