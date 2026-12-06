// Déco de la maison de Myah : murs, sols, meubles et couleurs, rendus dans l'image du décor (imgIn)
(function () {
  const D = 'assets/deco/', BW = 1376, BH = 768;
  // emplacements : position fixe ; le joueur choisit le modèle (m) et ses couleurs
  const S = [
    { id: 'lampeCuis', opt: 1, cat: 'lampe', x: 447, y: 519, w: 48, f: 1, ms: ['lampe4'] },
    { id: 'evier', def: 1, cat: 'cuisine', x: 325, y: 576, w: 218, h: .99, ms: ['plan1h', 'plan2', 'plan0'] },
    { id: 'litE', def: 1, cat: 'lit', x: 850, y: 299, w: 188, r: -1, h: .98, ms: ['lit4', 'lit5', 'lit3'] },
    { id: 'frigo', def: 1, cat: 'cuisine', x: 515, y: 542, w: 94, r: -.6, k: -3, h: 1.04, ms: ['frigo4', 'frigo5', 'frigo6', 'frigo0'] },
    { id: 'cuisson', def: 1, cat: 'cuisine', x: 170, y: 611, w: 108, ms: ['cuis1', 'cuis0', 'cuis2', 'cuis3'] },
    { id: 'meuble', opt: 1, cat: 'cuisine', x: 617, y: 589, w: 106, k: -9, h: 1.03, ms: ['range1', 'frigo2', 'frigo3'] },
    { id: 'dressing', def: 1, fix: 1, cat: 'lit', x: 702, y: 252, w: 88, k: -22.5, h: .87, ms: ['range0'] },
    { id: 'tbasse', opt: 1, cat: 'table', x: 501, y: 711, w: 124, ms: ['tb1', 'tb0', 'tb2'] },
    { id: 'canapD', opt: 1, cat: 'canape', x: 598, y: 812, w: 204, ms: ['canap2b'] },
    { id: 'douche', def: 1, fix: 1, cat: 'douche', x: 944, y: 591, w: 198, r: -1.4, k: 1.5, h: 1.01, f: 1, ms: ['dch2', 'dch1', 'dch3'] },
    { id: 'canapG', def: 1, cat: 'canape', x: 393, y: 691, w: 212, k: -6, ms: ['canap2f'] },
    { id: 'lavabo', def: 1, cat: 'douche', x: 1109, y: 604, w: 150, k: -7, h: .9, f: 1, ms: ['lav3', 'lav0', 'lav1', 'lav2'] },
    { id: 'wc', def: 1, cat: 'douche', x: 1220, y: 604, w: 86, k: 1.5, ms: ['wc0', 'wc1', 'wc2', 'wc3'] },
    { id: 'table', opt: 1, cat: 'table', x: 862, y: 762, w: 218, h: .91, ms: ['table0', 'table1', 'table2'] },
    { id: 'litP', def: 1, cat: 'lit', x: 518, y: 269, w: 220, ms: ['lit1'] },
    { id: 'coffre', def: 1, fix: 1, cat: 'lit', x: 930, y: 300, w: 86, r: -1.4, k: -4, f: 1, ms: ['tb3'] },
    { id: 'lampeSdb', opt: 1, cat: 'lampe', x: 1112, y: 372, w: 36, ms: ['lampe1'] },
    { id: 'lampeTb', opt: 1, cat: 'lampe', x: 495, y: 650, w: 30, ms: ['lampe3'], opt: 1, on: 'tbasse' },
    { id: 'lampeCom', opt: 1, cat: 'lampe', x: 700, y: 183, w: 30, ms: ['lampe3'] },
    { id: 'appliqueG', opt: 1, cat: 'lampe', x: 599, y: 71, w: 32, f: 1, ms: ['lampe0'] },
    { id: 'appliqueD', opt: 1, cat: 'lampe', x: 781, y: 71, w: 32, ms: ['lampe0'] },
    { id: 'lanterne', opt: 1, cat: 'lampe', x: 256, y: 291, w: 38, f: 1, ms: ['lampe1'] },
    { id: 'lampeArc', opt: 1, cat: 'lampe', x: 678, y: 210, w: 110, ms: ['lampe5'] },
  ];
  const FL = { lit3: 1, frigo0: 1, frigo2: 1, frigo3: 1 };   // modèles dessinés tournés vers l'autre mur
  const ZONED = ['lit1', 'lit3', 'lit4', 'lit5', 'canap2b', 'canap2f', 'table0', 'table1', 'table2', 'plan1h', 'plan2', 'plan0', 'cuis2', 'cuis3', 'frigo4', 'frigo5', 'frigo6', 'frigo0', 'range1', 'frigo2', 'frigo3'];
  const KZ = { plan1h: [4, 1], plan2: [4, 1], plan0: [4, 1, 3], frigo2: [4, 1] };
  const PAL = ['#f2bcc8', '#aed3c0', '#bccff2', '#f8e08a', '#d6bdec', '#f6cba8', '#ece8df', '#9fbfd4', '#e8a0a0', '#8fb98a', '#b89a78', '#6f7fa8'];
  const CATS = ['lit', 'canape', 'table', 'cuisine', 'douche', 'lampe', 'mur', 'sol'];
  const ROOM_IC = { 1: 'lit', 2: 'canape', 3: 'douche' };
  const PRICE = { m: [3, 4], t: [2, 3] };   // [noix de coco, coquillages]
  let st = null, ready = false, busy = false, again = false;
  const IM = {}, ZD = {};
  const load = src => IM[src] || (IM[src] = new Promise(res => { const i = new Image(); i.onload = () => res(i); i.onerror = () => res(null); i.src = src; }));
  const hex = h => [parseInt(h.slice(1, 3), 16), parseInt(h.slice(3, 5), 16), parseInt(h.slice(5, 7), 16)];
  const free = () => typeof level !== 'undefined' && level === 'balade';
  function fresh() {
    const s = { v: 2, slots: {}, rooms: { 1: {}, 2: {}, 3: {} }, own: {} };
    S.forEach(o => { s.slots[o.id] = { m: o.def ? o.ms[0] : null, z: {} }; o.ms.forEach((m, i) => { if (!i) s.own['m:' + m] = 1; }); });
    return s;
  }
  window.decoState = () => st;
  window.decoLoad = o => { st = o && (o.v === 1 || o.v === 2) ? o : fresh(); if (st.v === 1) { st.v = 2; ['lavabo', 'wc'].forEach(k => { if (st.slots[k] && !st.slots[k].m) st.slots[k].m = S.find(q => q.id === k).ms[0]; }); } S.forEach(q => { if (!st.slots[q.id]) st.slots[q.id] = { m: q.def ? q.ms[0] : null, z: {} }; }); render(); };
  window.decoHas = id => !st || !!(st.slots[id] || {}).m;
  window.decoState = () => st;
  const owned = k => free() || (st.own && st.own[k]);

  // ---------- rendu ----------
  let base, ram, rooms, lum, medW = {}, medF = {}, wallR, floorR;
  async function prep() {
    if (base) return true;
    const [b, r, rm] = await Promise.all([load(D + 'maison_vide.webp?v=2'), load(D + 'rambarde.webp'), load(D + 'rooms.png?v=2')]);
    if (!b || !rm) return false;
    const c = document.createElement('canvas'); c.width = BW; c.height = BH; const g = c.getContext('2d', { willReadFrequently: true });
    g.drawImage(b, 0, 0, BW, BH); base = g.getImageData(0, 0, BW, BH);
    g.clearRect(0, 0, BW, BH); g.drawImage(rm, 0, 0, BW, BH); const R = g.getImageData(0, 0, BW, BH).data;
    const n = BW * BH; wallR = new Uint8Array(n); floorR = new Uint8Array(n); lum = new Float32Array(n);
    const hw = { 1: [], 2: [], 3: [] }, hf = { 1: [], 2: [], 3: [] };
    for (let i = 0; i < n; i++) { const p = i * 4, l = (base.data[p] + base.data[p + 1] + base.data[p + 2]) / 3; lum[i] = l; const w = Math.round(R[p] / 80), f = Math.round(R[p + 1] / 80); wallR[i] = w; floorR[i] = f; if (w && !(i % 7)) hw[w].push(l); if (f && !(i % 7)) hf[f].push(l); }
    const med = a => { if (!a.length) return 200; a.sort((x, y) => x - y); return a[a.length >> 1] || 1; };
    [1, 2, 3].forEach(k => { medW[k] = med(hw[k]); medF[k] = med(hf[k]); });
    ram = r; return true;
  }
  async function texData(d, i) { const k = d + i, c = ZD[k]; if (c) return c; const im = await load(D + d + '/' + i + '.jpg'); if (!im) return null; const cv = document.createElement('canvas'); cv.width = im.width; cv.height = im.height; const g = cv.getContext('2d', { willReadFrequently: true }); g.drawImage(im, 0, 0); return (ZD[k] = { w: im.width, h: im.height, d: g.getImageData(0, 0, im.width, im.height).data }); }
  async function patData(n, px) { const k = 'p' + n + '_' + px; if (ZD[k]) return ZD[k]; const im = await load('assets/patterns.jpg'); if (!im) return null; const cv = document.createElement('canvas'); cv.width = cv.height = px; const g = cv.getContext('2d', { willReadFrequently: true }); const s = im.width / 4; g.drawImage(im, (n % 4) * s + 2, Math.floor(n / 4) * s + 2, s - 4, s - 4, 0, 0, px, px); return (ZD[k] = { w: px, h: px, d: g.getImageData(0, 0, px, px).data }); }
  async function surfaces(out) {
    for (const r of [1, 2, 3]) {
      const c = st.rooms[r] || {};
      for (const fl of [0, 1]) {
        const ti = fl ? c.sol : c.mur, ci = fl ? c.sc : c.mc; if (ti == null && ci == null) continue;
        const T = ti != null ? await texData(fl ? 'sol' : 'mur', ti) : null, col = ci != null ? hex(PAL[ci]) : null, map = fl ? floorR : wallR, md = fl ? medF[r] : medW[r], sc = fl ? .45 : .6;
        for (let y = 0; y < BH; y++) for (let x = 0; x < BW; x++) {
          const i = y * BW + x; if (map[i] !== r) continue; const p = i * 4, sh = Math.min(1.2, Math.max(.6, lum[i] / md));
          let R = out[p], G = out[p + 1], B = out[p + 2];
          if (T) { let u, v; if (fl) { u = ((x / 2 + y) / sc) % T.w; v = ((-x / 2 + y) / sc) % T.h; if (v < 0) v += T.h; } else { u = (x / sc) % T.w; v = (y / sc) % T.h; } const q = ((v | 0) * T.w + (u | 0)) * 4; R = T.d[q] * sh; G = T.d[q + 1] * sh; B = T.d[q + 2] * sh; }
          if (col) { const l = (R + G + B) / 3 / 220; R = R * .4 + col[0] * l * .6; G = G * .4 + col[1] * l * .6; B = B * .4 + col[2] * l * .6; }
          out[p] = R; out[p + 1] = G; out[p + 2] = B;
        }
      }
    }
  }
  async function sprite(q, cfg) {   // le meuble avec ses couleurs (tissu, coussins, rideaux, bois)
    const m = cfg.m, im = await load(D + 'm/' + m + '.webp?v=3'); if (!im) return null;
    const cv = document.createElement('canvas'); cv.width = im.width; cv.height = im.height; const g = cv.getContext('2d', { willReadFrequently: true }); g.drawImage(im, 0, 0);
    const z = cfg.z || {}; if (!Object.keys(z).length) return cv;
    let Z = null; if (ZONED.includes(m)) { const zi = await load(D + 'm/' + m + '_z.png?v=3'); if (zi) { const c2 = document.createElement('canvas'); c2.width = im.width; c2.height = im.height; const g2 = c2.getContext('2d', { willReadFrequently: true }); g2.drawImage(zi, 0, 0, im.width, im.height); Z = g2.getImageData(0, 0, im.width, im.height).data; } }
    const d = g.getImageData(0, 0, im.width, im.height), a = d.data, W = im.width, k = W / q.w;
    const P = {}; for (const zk of [1, 2, 3, 4]) { const c = z[zk]; if (!c) continue; if (c.p != null) P[zk] = await patData(c.p, Math.max(6, Math.round((c.s || 22) * k))); if (c.w != null) P[zk] = await texData('bois', c.w); }
    let ref4 = 150; if (Z && z[4] && z[4].w != null) { const v = []; for (let i = 0; i < a.length; i += 28) if (Math.round(Z[i] / 60) === 4) v.push((a[i] + a[i + 1] + a[i + 2]) / 3); v.sort((x, y) => x - y); ref4 = v[v.length >> 1] || 150; }
    for (let i = 0, n = 0; i < a.length; i += 4, n++) {
      if (a[i + 3] < 10) continue; const R = a[i], G = a[i + 1], B = a[i + 2], mx = Math.max(R, G, B), mn = Math.min(R, G, B);
      const zone = Z ? Math.round(Z[i] / 60) : ((R + G + B) / 3 > 75 ? 1 : 0); const c = z[zone]; if (!zone || !c) continue;
      const l = (R + G + B) / 3, x = n % W, y = (n / W) | 0, T = P[zone];
      if (zone === 4 && c.w != null && T) { const q2 = ((y % T.h) * T.w + (x % T.w)) * 4, f = l / ref4; a[i] = T.d[q2] * f; a[i + 1] = T.d[q2 + 1] * f; a[i + 2] = T.d[q2 + 2] * f; }
      else if (c.p != null && T) { const q2 = ((y % T.h) * T.w + (x % T.w)) * 4, f = l / 235; a[i] = T.d[q2] * f; a[i + 1] = T.d[q2 + 1] * f; a[i + 2] = T.d[q2 + 2] * f; }
      else if (c.c != null) { const col = hex(PAL[c.c]); if (Z) { const f = l / 235; a[i] = col[0] * f; a[i + 1] = col[1] * f; a[i + 2] = col[2] * f; } else { const f = Math.min(1.15, l / 190), k = .72; a[i] = R * (1 - k) + col[0] * f * k; a[i + 1] = G * (1 - k) + col[1] * f * k; a[i + 2] = B * (1 - k) + col[2] * f * k; } }
    }
    g.putImageData(d, 0, 0); return cv;
  }
  function place(g, q, cv, m) {
    const w = q.w, h = w * cv.height / cv.width * (q.h || 1), fl = !!q.f !== !!FL[m];
    g.save(); g.translate(q.x, q.y); if (q.r) g.rotate(q.r * Math.PI / 180); if (q.k) g.transform(1, Math.tan(q.k * Math.PI / 180), 0, 1, 0, 0); g.scale(fl ? -1 : 1, 1);
    g.drawImage(cv, -w / 2, -h, w, h); g.restore();
  }
  window.decoSlots = () => S;
  let PLACED = [];
  window.decoFront = (g, x, y, floor) => {   // les meubles devant Myah (leur pied est plus bas qu'elle) repassent par-dessus
    for (const o of PLACED) { const q = o.q; if (o.fl !== floor || q.cat === 'lampe' || q.cat === 'cuisine' || q.cat === 'douche' || q.cat === 'lit') continue;
      if (q.y > y + 3 && Math.abs(x - q.x) < q.w / 2 + 14 && y > q.y - o.h - 10) place(g, q, o.sp, o.m); }
  };
  async function render() {
    if (busy) { again = true; return; } busy = true;
    try {
      if (!(await prep())) { window.__decoErr = 'images de base non chargées'; return; }
      const out = new ImageData(new Uint8ClampedArray(base.data), BW, BH); await surfaces(out.data);
      const cv = document.createElement('canvas'); cv.width = BW; cv.height = BH; const g = cv.getContext('2d'); g.putImageData(out, 0, 0);
      const FR = [];
      for (const q of S) { const c = st.slots[q.id]; if (!c || !c.m) continue; if (q.on && !(st.slots[q.on] || {}).m) continue; const sp = await sprite(q, c); if (sp) { place(g, q, sp, c.m); FR.push({ q, sp, m: c.m, h: q.w * sp.height / sp.width * (q.h || 1), fl: q.y < 400 ? 1 : 0 }); } }
      PLACED = FR; if (window.__decoBlocks) window.__decoBlocks(S.filter(q => (st.slots[q.id] || {}).m).map(q => q.id));
      if (ram) g.drawImage(ram, 0, 0, BW, BH);
      window.DECO_CV = cv; ready = true;
      const im = window.__imgIn; if (im) await new Promise(res => { im.onload = () => res(); im.onerror = () => { window.__decoErr = 'image finale refusée'; res(); }; try { im.src = cv.toDataURL('image/jpeg', .9); } catch (er) { window.__decoErr = 'export : ' + er.message; res(); } });
      if (ui && ui.style.display === 'flex') drawPrev();
    } catch (er) { window.__decoErr = String(er && er.message || er); } finally { busy = false; if (again) { again = false; render(); } }
  }
  window.decoRender = render;
  setTimeout(() => { if (!st || window.__decoSave !== undefined) { const o = window.__decoSave; window.__decoSave = undefined; if (o !== undefined) window.decoLoad(o); else st = st || fresh(); } render(); }, 0);   // la maison est meublée dès le tout début de la partie

  // ---------- menu « Décorer » ----------
  let ui, cat = 'lit', slot = null, room = 1, zone = null, mode = 'c';
  const ic = n => '<img src="assets/ui/deco/' + n + '.png" alt="">';
  const th = m => '<img src="' + D + 'm/t_' + m + '.webp?v=3" alt="">';
  const price = t => '<i class="pr">' + ic('coco') + PRICE[t][0] + ' ' + ic('coquillage') + PRICE[t][1] + '</i>';
  function css() {
    const s = document.createElement('style');
    s.textContent = '#dcOv{position:fixed;inset:0;z-index:61;display:none;padding:env(safe-area-inset-top) env(safe-area-inset-right) env(safe-area-inset-bottom) env(safe-area-inset-left);box-sizing:border-box;flex-direction:column;background:#f6ecdb;font-family:"Trebuchet MS",system-ui,sans-serif;color:#4b2a7a;touch-action:manipulation}'
      + '#dcOv .pv{flex:none;position:relative;background:#1c1a22;height:44vh;display:flex;justify-content:center;align-items:center;overflow:hidden}#dcOv .pv canvas{position:static !important;inset:auto !important;width:auto !important;height:auto !important;max-width:100%;max-height:100%;z-index:auto !important}'
      + '@media (orientation:landscape){#dcOv{flex-direction:row}#dcOv .pv{height:auto;flex:1;min-width:0}#dcOv .body{flex:1;min-width:0}#dcOv .rw button{width:48px;height:48px}#dcOv .rw.big button{width:58px;height:58px}#dcOv .rw.cats button{width:44px;height:44px}#dcOv .rw .sw{width:34px;height:34px}}'
      + '#dcOv .ok{position:absolute;right:8px;top:8px;width:54px;height:54px;border:0;background:none;padding:0}#dcOv .ok img,#dcOv .cl img{width:100%}'
      + '#dcOv .bal{position:absolute;left:8px;top:8px;display:flex;gap:6px;align-items:center;background:#fff8ecdd;border-radius:99px;padding:4px 10px;font-weight:800}#dcOv .bal img{height:26px}'
      + '#dcOv .rw{display:flex;flex-wrap:wrap;gap:6px;padding:6px 10px;flex:none}#dcOv .rw::-webkit-scrollbar{display:none}'
      + '#dcOv .rw button{flex:none;position:relative;border:3px solid transparent;background:#fff8ec;border-radius:16px;padding:3px;width:58px;height:58px;box-sizing:border-box}'
      + '#dcOv .rw button img{width:100%;height:100%;object-fit:contain}#dcOv .rw button.on{border-color:#c9a35a;background:#e4d6fa}'
      + '#dcOv .rw.cats button{width:50px;height:50px;border-radius:50%}#dcOv .rw.big button{width:70px;height:70px}'
      + '#dcOv .rw .sw{width:38px;height:38px;border-radius:50%;border:3px solid #fff}#dcOv .rw .sw.on{border-color:#4b2a7a}'
      + '#dcOv .rw .no{display:flex;align-items:center;justify-content:center;font-size:30px;color:#b07a9a}'
      + '#dcOv .lk{position:absolute;inset:0;background:#f6ecdb66;border-radius:12px;display:flex;flex-direction:column;align-items:center;justify-content:flex-end}#dcOv .rw button .lk>img{position:absolute;top:-4px;right:-4px;width:24px;height:24px}'
      + '#dcOv .pr{font-style:normal;font-size:12px;font-weight:800;display:flex;align-items:center;gap:1px;background:#fff8ecee;border-radius:8px;padding:0 3px;margin-bottom:-2px}#dcOv .rw button .pr img{width:16px;height:16px}'
      + '#dcOv .sz{display:flex;gap:8px;align-items:center;padding:0 10px 10px}#dcOv .sz button{width:46px;height:46px;border:0;border-radius:50%;background:#fff8ec;font-size:24px;font-weight:800;color:#4b2a7a}'
      + '#dcOv .body{flex:1;min-height:0;overflow-y:scroll;-webkit-overflow-scrolling:touch;touch-action:pan-y;overscroll-behavior:contain;background:#f6ecdb;padding-bottom:30px;scrollbar-width:auto;scrollbar-color:#c9a35a #efe3cc}#dcOv .body::-webkit-scrollbar{width:10px;display:block}#dcOv .body::-webkit-scrollbar-thumb{background:#c9a35a;border-radius:8px}#dcOv .body::-webkit-scrollbar-track{background:#efe3cc}';
    document.head.appendChild(s);
  }
  function drawPrev() { const c = ui.querySelector('.pv canvas'); if (!c || !window.DECO_CV) return; c.width = BW / 2; c.height = BH / 2; c.getContext('2d').drawImage(window.DECO_CV, 0, 0, BW / 2, BH / 2); }
  function zonesOf(m) { if (KZ[m]) return KZ[m]; if (/^(cuis|frigo|range)/.test(m)) return ZONED.includes(m) ? [4] : [1]; return ZONED.includes(m) ? (m.startsWith('lit') ? [4, 1, 2].concat(m === 'lit1' ? [3] : []) : m.startsWith('canap') ? [4, 1, 2] : [4, 1]) : [1]; }
  const ZI = { 1: m => m.startsWith('lit') ? 'drap' : m.startsWith('canap') || m.startsWith('table') ? 'coussin' : 'couleur', 2: () => 'coussin', 3: () => 'rideau', 4: () => 'bois' };
  function buy(key, t) {
    if (owned(key)) return true; const p = PRICE[t];
    if ((inv.coconut | 0) < p[0] || (inv.shell | 0) < p[1]) { flash(); return false; }
    inv.coconut -= p[0]; inv.shell -= p[1]; st.own[key] = 1; try { save(); } catch (e) {} return true;
  }
  function flash() { const b = ui.querySelector('.bal'); b.style.background = '#f7c7c7'; setTimeout(() => b.style.background = '', 500); }
  function draw() {
    const B = ui.querySelector('.body'); let h = '';
    ui.querySelector('.bal').innerHTML = free() ? '' : ic('coco') + (inv.coconut | 0) + ' ' + ic('coquillage') + (inv.shell | 0);
    ui.querySelector('.bal').style.display = free() ? 'none' : '';
    h += '<div class="rw cats">' + CATS.map(c => '<button data-cat="' + c + '" class="' + (c === cat ? 'on' : '') + '">' + ic(c === 'cuisine' ? 'cuisine' : c) + '</button>').join('') + '</div>';
    if (cat === 'mur' || cat === 'sol') {
      const R = st.rooms[room] || (st.rooms[room] = {}), tk = cat === 'mur' ? 'mur' : 'sol', ck = cat === 'mur' ? 'mc' : 'sc';
      h += '<div class="rw">' + [1, 2, 3].map(r => '<button data-room="' + r + '" class="' + (r === room ? 'on' : '') + '">' + ic(ROOM_IC[r]) + '</button>').join('') + '</div>';
      h += '<div class="rw big"><button data-tex="-1" class="no' + (R[tk] == null ? ' on' : '') + '">○</button>' + Array.from({ length: 12 }, (_, i) => { const key = tk + ':' + i, lk = i > 0 && !owned(key); return '<button data-tex="' + i + '" class="' + (R[tk] === i ? 'on' : '') + '"><img src="' + D + tk + '/' + i + '_t.jpg" alt="">' + (lk ? '<span class="lk">' + ic('cadenas') + price('t') + '</span>' : '') + '</button>'; }).join('') + '</div>';
      h += '<div class="rw"><button data-tc="-1" class="sw no' + (R[ck] == null ? ' on' : '') + '">○</button>' + PAL.map((c, i) => '<button data-tc="' + i + '" class="sw' + (R[ck] === i ? ' on' : '') + '" style="background:' + c + '"></button>').join('') + '</div>';
    } else {
      const L = S.filter(q => q.cat === cat); if (!slot || slot.cat !== cat) { slot = L[0]; zone = null; }
      const c = st.slots[slot.id];
      if (L.length > 1) h += '<div class="rw">' + L.map(q => { const m = st.slots[q.id].m || q.ms[0]; return '<button data-slot="' + q.id + '" class="' + (q === slot ? 'on' : '') + '">' + th(m) + '</button>'; }).join('') + '</div>';
      if (slot.ms.length > 1 || slot.opt) h += '<div class="rw big">' + (slot.opt ? '<button data-m="" class="no' + (!c.m ? ' on' : '') + '">○</button>' : '') + slot.ms.map((m, i) => { const key = 'm:' + m, lk = i && !owned(key); return '<button data-m="' + m + '" class="' + (c.m === m ? 'on' : '') + '">' + th(m) + (lk ? '<span class="lk">' + ic('cadenas') + price('m') + '</span>' : '') + '</button>'; }).join('') + '</div>';
      if (c.m) {
        const zs = zonesOf(c.m); if (!zs.includes(zone)) zone = zs[0];
        if (zs.length > 1) h += '<div class="rw">' + zs.map(z => '<button data-zone="' + z + '" class="' + (z === zone ? 'on' : '') + '">' + ic(ZI[z](c.m)) + '</button>').join('') + '</div>';
        const zc = (c.z || {})[zone] || {};
        if (zone === 4) { h += '<div class="rw big"><button data-w="-1" class="no' + (zc.w == null && zc.c == null ? ' on' : '') + '">○</button>' + Array.from({ length: 12 }, (_, i) => '<button data-w="' + i + '" class="' + (zc.w === i ? 'on' : '') + '"><img src="' + D + 'bois/' + i + '_t.jpg" alt=""></button>').join('') + '</div>';
          h += '<div class="rw">' + PAL.map((col, i) => '<button data-c="' + i + '" class="sw' + (zc.c === i ? ' on' : '') + '" style="background:' + col + '"></button>').join('') + '</div>'; }
        else {
          h += '<div class="rw"><button data-c="-1" class="sw no' + (zc.c == null && zc.p == null ? ' on' : '') + '">○</button>' + PAL.map((col, i) => '<button data-c="' + i + '" class="sw' + (zc.c === i ? ' on' : '') + '" style="background:' + col + '"></button>').join('') + '</div>';
          if (ZONED.includes(c.m)) { h += '<div class="rw">' + Array.from({ length: 24 }, (_, i) => '<button data-p="' + i + '" class="' + (zc.p === i ? 'on' : '') + '" style="background:url(assets/patterns.jpg) ' + (-(i % 4) * 64) + 'px ' + (-Math.floor(i / 4) * 64) + 'px/256px 384px"></button>').join('') + '</div>';
            if (zc.p != null) h += '<div class="sz"><button data-s="-1">−</button>' + ic('taille') + '<button data-s="1">+</button></div>'; }
        }
      }
    }
    B.innerHTML = h;
  }
  function onTap(e) {
    const b = e.target.closest('button'); if (!b) return; const d = b.dataset;
    if (b.classList.contains('cl')) { close(); return; }
    if (d.cat) { cat = d.cat; slot = null; zone = null; }
    else if (d.room) room = +d.room;
    else if (d.slot) { slot = S.find(q => q.id === d.slot); zone = null; }
    else if (d.zone) zone = +d.zone;
    else {
      if (d.tex != null || d.tc != null) {
        const R = st.rooms[room] || (st.rooms[room] = {}), tk = cat === 'mur' ? 'mur' : 'sol', ck = cat === 'mur' ? 'mc' : 'sc';
        if (d.tex != null) { const v = +d.tex; if (v < 0) delete R[tk]; else { if (v > 0 && !buy(tk + ':' + v, 't')) return draw(); R[tk] = v; } }
        else { const v = +d.tc; if (v < 0) delete R[ck]; else R[ck] = v; }
      } else {
        const c = st.slots[slot.id];
        if (d.m != null) { if (d.m && slot.ms.indexOf(d.m) > 0 && !buy('m:' + d.m, 'm')) return draw(); c.m = d.m || null; c.z = {}; }
        else { const z = c.z || (c.z = {}), zc = z[zone] || (z[zone] = {});
          if (d.w != null) { delete zc.c; if (+d.w < 0) delete zc.w; else zc.w = +d.w; }
          if (d.c != null) { delete zc.p; delete zc.w; if (+d.c < 0) delete zc.c; else zc.c = +d.c; }
          if (d.p != null) { delete zc.c; zc.p = +d.p; zc.s = zc.s || 22; }
          if (d.s != null) zc.s = Math.max(10, Math.min(60, (zc.s || 22) + 6 * +d.s));
          if (!Object.keys(zc).length) delete z[zone]; }
      }
      render(); try { save(); } catch (er) {}
    }
    draw();
  }
  function close() { ui.style.display = 'none'; try { save(); } catch (e) {} }
  window.openDeco = function () {
    if (!st) st = fresh();
    try { player.mvx = player.mvy = 0; } catch (e) {}
    if (!ui) {
      css(); ui = document.createElement('div'); ui.id = 'dcOv';
      ui.innerHTML = '<div class="pv"><canvas></canvas><div class="bal"></div><button class="ok cl" aria-label="Valider">' + ic('ok') + '</button></div><div class="body"></div>';
      document.body.appendChild(ui); ui.addEventListener('click', onTap);
    }
    ui.style.display = 'flex'; draw(); drawPrev(); if (!ready) render();
    if (window.__decoErr) { const e = document.createElement('div'); e.style.cssText = 'font-size:12px;color:#a33;padding:6px'; e.textContent = 'Erreur : ' + window.__decoErr; ui.querySelector('.body').prepend(e); }
  };
  window.decoOpen = () => !!ui && ui.style.display === 'flex';
})();
