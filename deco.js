// Déco de la maison de Myah : murs, sols, meubles et couleurs, rendus dans l'image du décor (imgIn)
(function () {
  const D = 'assets/deco/', BW = 1376, BH = 768;
  const NS = k => ['I2', 'I0', 'I1', 'I3', 'I4', 'I5', 'I6'].map(i => k + i);   // styles : bois sombre, bambou, bois gris, coquillage, hibiscus, lagon, nuit étoilée
  // emplacements : position fixe ; le joueur choisit le modèle (m) et ses couleurs
  const S = [   // places choisies d'après la maison meublée d'Annabelle ; toutes les images d'un même meuble ont le même cadre
    { id: 'meuble2', opt: 1, buy: 1, cat: 'cuisine', x: 519.5, y: 524, w: 113.5, h: 1.12, ms: NS('buf').concat(NS('range')) },
    { id: 'meuble', opt: 1, buy: 1, cat: 'cuisine', x: 258, y: 425.3, w: 112.9, ms: NS('etag') },
    { id: 'frigo', opt: 1, buy: 1, cat: 'cuisine', x: 363.5, y: 505.5, w: 97.8, h: 1.12, ms: NS('frigo') },
    { id: 'evier', def: 1, cat: 'cuisine', x: 260.3, y: 568.2, w: 181, ms: NS('plan') },
    { id: 'cuisson', def: 1, cat: 'cuisine', x: 156.5, y: 591.8, w: 101.5, h: 1.08, ms: NS('cuis') },
    { id: 'lampeTb', opt: 1, buy: 1, cat: 'lampe', x: 487.7, y: 450.8, w: 34.2, h: 1.06, on: 'meuble2', ms: NS('lp') },
    { id: 'sus0', opt: 1, buy: 1, cat: 'lampe', x: 519.2, y: 383.6, w: 48, h: 1.02, ms: NS('sus') },
    { id: 'appl0', opt: 1, buy: 1, cat: 'lampe', x: 147.2, y: 438.1, w: 34, ms: NS('app') },
    { id: 'appl3', opt: 1, buy: 1, cat: 'lampe', x: 849.2, y: 431.4, w: 31.9, h: 1.1, ms: NS('app') },
    { id: 'douche', def: 1, cat: 'douche', x: 1011.7, y: 590.7, w: 130, ms: NS('dch') },
    { id: 'lavabo', def: 1, cat: 'douche', x: 1160, y: 599, w: 92.4, ms: NS('lav') },
    { id: 'wc', def: 1, cat: 'douche', x: 1227.9, y: 612.6, w: 71, ms: NS('wc') },
    { id: 'table', def: 1, cat: 'table', x: 319.3, y: 657.8, w: 169.8, h: 1.1, ms: NS('table') },
    { id: 'canapD', def: 1, cat: 'canape', x: 545.7, y: 709.8, w: 224.8, h: 1.05, ms: NS('canap') },
    { id: 'lampeArc', opt: 1, buy: 1, cat: 'lampe', x: 452.3, y: 708.4, w: 80, f: 1, ms: NS('lad') },
    { id: 'tbasse', def: 1, cat: 'table', x: 636.3, y: 738.8, w: 140.3, ms: NS('tb') },
    { id: 'sus1', opt: 1, buy: 1, cat: 'lampe', x: 595.1, y: 77.8, w: 29.6, ms: NS('sus') },
    { id: 'appl1', opt: 1, buy: 1, cat: 'lampe', x: 142.2, y: 220.2, w: 34, h: 1.1, ms: NS('app') },
    { id: 'appl4', opt: 1, buy: 1, cat: 'lampe', x: 1232.8, y: 232.2, w: 34, h: 1.1, f: 1, ms: NS('app') },
    { id: 'chev1', opt: 1, buy: 1, cat: 'lit', x: 430, y: 250.3, w: 61.3, h: 1.03, ms: NS('chev') },
    { id: 'chev2', opt: 1, buy: 1, cat: 'lit', x: 593, y: 203.3, w: 61.3, ms: NS('chev') },
    { id: 'lampeCh1', opt: 1, buy: 1, cat: 'lampe', x: 419.7, y: 195.7, w: 33.1, h: 1.05, on: 'chev1', ms: NS('lp') },
    { id: 'lampeCh2', opt: 1, buy: 1, cat: 'lampe', x: 589.7, y: 152.4, w: 31.1, on: 'chev2', ms: NS('lp') },
    { id: 'litP', def: 1, cat: 'lit', x: 559.5, y: 287.1, w: 250.4, h: 0.94, ms: NS('litd') },
    { id: 'lampeLad', opt: 1, buy: 1, cat: 'lampe', x: 758.2, y: 205.3, w: 60.5, ms: NS('lad') },
    { id: 'litE', def: 1, cat: 'lit', x: 901.2, y: 281.7, w: 204.9, h: 0.92, ms: NS('lits') },
    { id: 'coffre', def: 1, cat: 'lit', x: 1095.9, y: 329.2, w: 118.1, h: 0.98, f: 1, ms: ['cj0', 'cj1', 'cj2', 'cj3', 'cj4', 'cj5', 'cj6'] },
  ];
  const FL = {};
  const HM = { rangeI3: .93, rangeI4: .895, rangeI5: .93, rangeI6: .93 };
  const WM = {"rangeI0": 0.952, "rangeI3": 0.99, "rangeI4": 1.038, "rangeI5": 0.99, "rangeI6": 1.006}, OFF = {}; for (let i = 0; i < 7; i++) WM['cjo' + i] = 1.2435;   // les coffres ouverts, calés sur les fermés
  const ZONED = ['cjo0', 'cjo1', 'cjo2', 'cjo3', 'cjo4', 'cjo5', 'cjo6', "appI0", "appI1", "appI2", "appI3", "appI4", "appI5", "appI6", "bufI0", "bufI1", "bufI2", "bufI3", "bufI4", "bufI5", "bufI6", "canapI0", "canapI1", "canapI2", "canapI3", "canapI4", "canapI5", "canapI6", "chevI0", "chevI1", "chevI2", "chevI3", "chevI4", "chevI5", "chevI6", "cj0", "cj1", "cj2", "cj3", "cj4", "cj5", "cj6", "cuisI0", "cuisI1", "cuisI2", "cuisI3", "cuisI4", "cuisI5", "cuisI6", "dchI0", "dchI1", "dchI2", "dchI3", "dchI4", "dchI5", "dchI6", "etagI0", "etagI1", "etagI2", "etagI3", "etagI4", "etagI5", "etagI6", "frigoI0", "frigoI1", "frigoI2", "frigoI3", "frigoI4", "frigoI5", "frigoI6", "ladI0", "ladI1", "ladI2", "ladI3", "ladI4", "ladI5", "ladI6", "lavI0", "lavI1", "lavI2", "lavI3", "lavI4", "lavI5", "lavI6", "litdI0", "litdI1", "litdI2", "litdI3", "litdI4", "litdI5", "litdI6", "litsI0", "litsI1", "litsI2", "litsI3", "litsI4", "litsI5", "litsI6", "lpI0", "lpI1", "lpI2", "lpI3", "lpI4", "lpI5", "lpI6", "planI0", "planI1", "planI2", "planI3", "planI4", "planI5", "planI6", "rangeI0", "rangeI1", "rangeI2", "rangeI3", "rangeI4", "rangeI5", "rangeI6", "susI0", "susI1", "susI2", "susI3", "susI4", "susI5", "susI6", "tableI0", "tableI1", "tableI2", "tableI3", "tableI4", "tableI5", "tableI6", "tbI0", "tbI1", "tbI2", "tbI3", "tbI4", "tbI5", "tbI6", "wcI0", "wcI1", "wcI2", "wcI3", "wcI4", "wcI5", "wcI6"];
  const KZ = {"litdI0": [4, 1, 2, 3], "chevI0": [4], "cj1": [4, 3], "litsI0": [4, 1, 2], "cuisI0": [4, 1, 3], "planI0": [4], "etagI0": [4], "frigoI0": [1], "susI0": [4], "lpI0": [4, 1], "ladI0": [4, 1], "appI0": [4], "tableI0": [4, 1], "dchI0": [4], "lavI0": [4, 1], "wcI0": [4, 1], "canapI0": [4, 1, 2], "tbI0": [4, 3], "litdI1": [4, 1, 2, 3], "chevI1": [4], "cj2": [4, 3], "litsI1": [4, 1, 2, 3], "cuisI1": [4, 1, 3], "planI1": [4, 3], "etagI1": [4], "frigoI1": [1, 3], "susI1": [4], "lpI1": [4, 1], "ladI1": [4, 1], "appI1": [4], "tableI1": [4, 1, 3], "dchI1": [4], "lavI1": [4, 1, 3], "wcI1": [4, 1], "canapI1": [4, 1, 2, 3], "tbI1": [4, 3], "litdI2": [4, 1, 2, 3], "chevI2": [4], "cj0": [4, 3], "litsI2": [4, 1, 2], "cuisI2": [4, 1, 3], "planI2": [4], "etagI2": [4], "frigoI2": [1], "susI2": [4], "lpI2": [4, 1], "ladI2": [4, 1], "appI2": [4], "tableI2": [4, 1], "dchI2": [4], "lavI2": [4, 1], "wcI2": [4, 1], "canapI2": [4, 1, 2], "tbI2": [4, 3], "litdI3": [4, 1, 2, 3], "chevI3": [4], "cj3": [4, 3], "litsI3": [4, 1, 2, 3], "cuisI3": [4, 1, 3], "planI3": [4], "etagI3": [4], "frigoI3": [1], "susI3": [4], "lpI3": [4, 1], "ladI3": [4, 1], "appI3": [4], "tableI3": [4, 1], "dchI3": [4], "lavI3": [4, 1], "wcI3": [4, 1], "canapI3": [4, 1, 2], "tbI3": [4, 3], "litdI4": [4, 1, 2, 3], "chevI4": [4], "cj4": [4, 3], "litsI4": [4, 1, 2, 3], "cuisI4": [4, 1, 3], "planI4": [4, 3], "etagI4": [4], "frigoI4": [1, 3], "susI4": [4], "lpI4": [4, 1], "ladI4": [4, 1], "appI4": [4], "tableI4": [4, 1, 3], "dchI4": [4], "lavI4": [4, 1, 3], "wcI4": [4, 1], "canapI4": [4, 1, 2, 3], "tbI4": [4, 3], "litdI5": [4, 1, 2, 3], "chevI5": [4], "cj5": [4, 3], "litsI5": [4, 1, 2, 3], "cuisI5": [4, 1, 3], "planI5": [4, 3], "etagI5": [4], "frigoI5": [1, 3], "susI5": [4], "lpI5": [4, 1], "ladI5": [4, 1], "appI5": [4], "tableI5": [4, 1, 3], "dchI5": [4], "lavI5": [4, 1, 3], "wcI5": [4, 1], "canapI5": [4, 1, 2, 3], "tbI5": [4, 3], "litdI6": [4, 1, 2, 3], "chevI6": [4], "cj6": [4, 3], "litsI6": [4, 1, 2, 3], "cuisI6": [4, 3], "planI6": [4, 3], "etagI6": [4], "frigoI6": [1, 3], "susI6": [4], "lpI6": [4, 1], "ladI6": [4, 1], "appI6": [4], "tableI6": [4, 1, 3], "dchI6": [4], "lavI6": [4, 1, 3], "wcI6": [4, 1], "canapI6": [4, 1, 2, 3], "tbI6": [4, 3], "bufI0": [4], "bufI1": [4, 3], "bufI2": [4], "bufI3": [4], "bufI4": [4, 3], "bufI5": [4, 3], "bufI6": [4, 3], "rangeI0": [4], "rangeI1": [4, 1], "rangeI2": [4, 1], "rangeI6": [4], "rangeI5": [4], "rangeI4": [4], "rangeI3": [4]};   // zones : 4 bois, 1 couleur ou draps, 2 coussins, 3 motifs
  const PAL = ['#f2bcc8', '#aed3c0', '#bccff2', '#f8e08a', '#d6bdec', '#f6cba8', '#ece8df', '#9fbfd4', '#e8a0a0', '#8fb98a', '#b89a78', '#6f7fa8', '#f4efe6', '#efe4cc', '#e0d3bc', '#d6c29a', '#a89a8a', '#c9c9c6', '#4a4d50', '#2e2b2a', '#d9b98c', '#c08a4e', '#7a5233', '#6b2e22', '#c0643c', '#a0522d', '#d4a23a', '#c08a2e', '#a3b49a', '#7d8450', '#3e5b3a', '#2f6b70', '#5b7fa6', '#2c3e5c', '#d9a9a6', '#6e2335', '#9c7ba6', '#6b4c7a', '#ffd1dc', '#ffb7c5', '#ffdab9', '#ffe5b4', '#fff5ba', '#e2f0cb', '#c1e1c1', '#b5ead7', '#aee6e6', '#bde0fe', '#a2c4f2', '#c7ceea', '#d7c4f0', '#e0bbe4', '#cdb4db', '#f1cbff', '#e63946', '#ff006e', '#ff5d8f', '#ff7f11', '#ffbe0b', '#ffe600', '#8ac926', '#06d6a0', '#00b4d8', '#3a86ff', '#1d3fbb', '#8338ec', '#9b30ff', '#b5179e', '#7209b7', '#d100d1'];
  const PG = { cl: [12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31, 32, 33, 34, 35, 36, 37], pa: [38, 39, 40, 41, 42, 43, 44, 45, 46, 47, 48, 49, 50, 51, 52, 53, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11], vi: [54, 55, 56, 57, 58, 59, 60, 61, 62, 63, 64, 65, 67, 68, 69] }; let pg = 'cl';
  const palRow = (attr, cur, none) => '<div class="rw pgt">' + ['cl', 'pa', 'vi'].map(k => '<button data-pg="' + k + '" class="' + (k === pg ? 'on' : '') + '" style="background:linear-gradient(90deg,' + PAL[PG[k][3]] + ' 33%,' + PAL[PG[k][8]] + ' 33% 66%,' + PAL[PG[k][PG[k].length - 4]] + ' 66%)"></button>').join('') + '</div><div class="rw">' + (none ? '<button data-' + attr + '="-1" class="sw no' + (none === 2 ? ' on' : '') + '">○</button>' : '') + PG[pg].map(i => '<button data-' + attr + '="' + i + '" class="sw' + (cur === i ? ' on' : '') + '" style="background:' + PAL[i] + '"></button>').join('') + '</div>';
  window.decoPal = { PAL, row: palRow, page: k => { pg = k; } };   // la même palette pour l'atelier (game.js)
  const CATS = ['lit', 'canape', 'table', 'cuisine', 'douche', 'lampe', 'mur', 'sol', 'cadre'];
  const FNAME = { cuisson: 'Petit four', frigo: 'Frigo frisquet', meuble: 'Étagères', evier: 'Évier', meuble2: 'Buffet', coffre: 'Coffre aux trésors', douche: 'Douche', lavabo: 'Lavabo', wc: 'Toilettes', chev1: 'Table de nuit', chev2: 'Petite table de nuit', litE: 'Lit perché', litP: 'Lit nuage', table: 'Table à goûter', tbasse: 'Table basse', canapD: 'Canapé doudou', lampeArc: 'Grande lampe', lampeTb: 'Lampe lune', lampeLad: 'Lampe de l\'échelle', lampeCh1: 'Lampe dodo', lampeCh2: 'Lampe câlin', appl0: 'Applique étoile', appl1: 'Applique coquillage', appl3: 'Applique corail', appl4: 'Applique perle', sus0: 'Suspension soleil', sus1: 'Suspension nuage' };   // petits noms des meubles
  const ROOM_IC = { 1: 'lit', 2: 'canape', 3: 'douche' };
  const PRICE = { m: [3, 4], t: [2, 3] }, PRICE_F = { app: [1, 1], lp: [1, 2], lad: [2, 2], sus: [2, 3], chev: [2, 2], tb: [2, 3], wc: [2, 4], cj: [3, 3], range: [3, 4], etag: [2, 3], buf: [3, 4], table: [3, 5], plan: [4, 4], lav: [4, 5], frigo: [4, 6], cuis: [5, 6], canap: [5, 7], dch: [6, 7], lits: [6, 8], litd: [7, 9] }, PRICE_S = { 0: [0, 0], 1: [0, 0], 2: [1, 0], 3: [1, 2], 4: [1, 1], 5: [0, 2], 6: [2, 2] }, priceOf = (m, cat) => { const a = /^([a-z]+?)I?(\d)$/.exec(m), f = a && PRICE_F[a[1]], s = a && PRICE_S[a[2]]; return f && a[2] === '4' ? (PERLE.includes(a[1]) ? [f[0] + s[0], f[1] + s[1] - 2, 0, 3] : [f[0] + s[0], f[1] + s[1] - 1, 0, 1]) : f ? PERLE.includes(a[1]) && a[2] !== '2' && a[2] !== '3' ? [f[0] + s[0], f[1] + s[1] - 2, 1] : [f[0] + s[0], f[1] + s[1]] : PRICE_CAT[cat] || PRICE.m; }, PERLE = ['litd', 'lits', 'canap', 'cuis', 'dch', 'frigo', 'lav'], PRICE_CAT = { lampe: [1, 2], table: [2, 3], cuisine: [3, 4], douche: [3, 4], lit: [4, 5], canape: [4, 6] };   // le prix dépend du meuble   // [noix de coco, coquillages]
  let st = null, ready = false, busy = false, again = false;
  const IM = {}, ZD = {};
  const load = src => IM[src] || (IM[src] = new Promise(res => { const i = new Image(); i.onload = () => res(i); i.onerror = () => res(null); i.src = src; }));
  const hex = h => [parseInt(h.slice(1, 3), 16), parseInt(h.slice(3, 5), 16), parseInt(h.slice(5, 7), 16)];
  const free = () => typeof level !== 'undefined' && level === 'balade';
  function fresh() {
    const s = { v: 2, slots: {}, rooms: { 1: {}, 2: {}, 3: {} }, own: {} };
    S.forEach(o => { s.slots[o.id] = { m: o.def ? o.ms[0] : null, z: {} }; o.ms.forEach((m, i) => { if (!i && !o.buy) s.own['m:' + m] = 1; }); });
    return s;
  }
  function toV4(o) {   // nouvelle collection : les étagères du mur prennent la suite du premier buffet, le grand buffet a sa place à côté de l'échelle
    const own = o.own || (o.own = {}), a = o.slots.meuble, b = o.slots.meuble2;
    Object.keys(own).forEach(k => { if (/^m:rangeI\d$/.test(k)) { own[k.replace('range', 'etag')] = 1; own[k.replace('range', 'buf')] = 1; } });
    if (a && /^range/.test(a.m || '')) { if (b && !b.m) { b.m = a.m; b.z = a.z || {}; } own['m:' + a.m] = 1; o.slots.meuble = { m: a.m.replace('range', 'etag'), z: {} }; own['m:' + o.slots.meuble.m] = 1; }
    if (b && /^range/.test(b.m || '')) { b.m = b.m.replace('range', 'buf'); b.z = {}; own['m:' + b.m] = 1; }
    { const l = o.slots.lampeTb; if (l && l.m && b && !b.m) { b.m = 'bufI' + l.m.slice(-1); b.z = {}; own['m:' + b.m] = 1; } }   // la lampe du salon a besoin de son buffet
    Object.values(o.slots).forEach(c => { if (c && c.m && c.z && !/^range/.test(c.m)) { delete c.z[3]; if (/^frigo/.test(c.m) && c.z[4]) { if (!c.z[1]) c.z[1] = c.z[4]; delete c.z[4]; delete c.z[1].w; } } });
  }
  window.decoState = () => st;
  window.decoLoad = o => { st = o && (o.v === 1 || o.v === 2 || o.v === 3 || o.v === 4) ? o : fresh(); if (st.slots && st.slots.coffre && !/^cj[0-6]$/.test(st.slots.coffre.m)) st.slots.coffre.m = 'cj0'; if (st.v < 4 && st.slots) toV4(st); if (st.v === 1) { st.v = 2; ['lavabo', 'wc'].forEach(k => { if (st.slots[k] && !st.slots[k].m) st.slots[k].m = S.find(q => q.id === k).ms[0]; }); } S.forEach(q => { const c = st.slots[q.id]; if (!c || (c.m && !q.ms.includes(c.m))) st.slots[q.id] = { m: q.def ? q.ms[0] : null, z: {} }; if (!q.buy) st.own['m:' + q.ms[0]] = 1; }); st.v = 4; S.forEach(q => { const m = (st.slots[q.id] || {}).m; if (m) st.own['m:' + m] = 1; }); Object.values(st.rooms || {}).forEach(R => ['mur', 'sol'].forEach(t => { if (R && R[t] > 0) st.own[t + ':' + R[t]] = 1; })); render(); };   // anciennes parties : les anciens meubles laissent la place à la collection par défaut
  window.decoHas = id => !st || !!(st.slots[id] || {}).m;
  window.decoState = () => st;
  const owned = k => !!(st.own && st.own[k]);   // en balade comme en aventure : seulement ce que Myah a

  // ---------- rendu ----------
  let CEN = null, base, ram, ech, rooms, lum, medW = {}, medF = {}, wallR, floorR;
  async function prep() {
    if (base) return true;
    const [b, r, rm, ec] = await Promise.all([load(D + 'maison_vide.webp?v=5'), load(D + 'rambarde.webp?v=2'), load(D + 'rooms.png?v=3'), load(D + 'echelle.webp')]); ech = ec;
    if (!b || !rm) return false;
    const c = document.createElement('canvas'); c.width = BW; c.height = BH; const g = c.getContext('2d', { willReadFrequently: true });
    g.drawImage(b, 0, 0, BW, BH); base = g.getImageData(0, 0, BW, BH);
    g.clearRect(0, 0, BW, BH); g.drawImage(rm, 0, 0, BW, BH); const R = g.getImageData(0, 0, BW, BH).data;
    const n = BW * BH; wallR = new Uint8Array(n); floorR = new Uint8Array(n); lum = new Float32Array(n);
    const hw = { 1: [], 2: [], 3: [] }, hf = { 1: [], 2: [], 3: [] };
    for (let i = 0; i < n; i++) { const p = i * 4, l = (base.data[p] + base.data[p + 1] + base.data[p + 2]) / 3; lum[i] = l; const w = Math.round(R[p] / 80), f = Math.round(R[p + 1] / 80); wallR[i] = w; floorR[i] = f; if (w && !(i % 7)) hw[w].push(l); if (f && !(i % 7)) hf[f].push(l); }
    const med = a => { if (!a.length) return 200; a.sort((x, y) => x - y); return a[a.length >> 1] || 1; };
    [1, 2, 3].forEach(k => { medW[k] = med(hw[k]); medF[k] = med(hf[k]); });
    CEN = { w: {}, f: {} }; for (const [mp, key] of [[wallR, 'w'], [floorR, 'f']]) { const A = {}; for (let i = 0; i < n; i += 5) { const r = mp[i]; if (!r) continue; const o = A[r] || (A[r] = [0, 0, 0]); o[0] += i % BW; o[1] += (i / BW) | 0; o[2]++; } for (const r in A) CEN[key][r] = [A[r][0] / A[r][2], A[r][1] / A[r][2]]; }
    ram = r; return true;
  }
  async function texData(d, i) { const k = d + i, c = ZD[k]; if (c) return c; const im = await load(D + d + '/' + i + '.jpg?v=2'); if (!im) return null; const cv = document.createElement('canvas'); cv.width = im.width; cv.height = im.height; const g = cv.getContext('2d', { willReadFrequently: true }); g.drawImage(im, 0, 0); return (ZD[k] = { w: im.width, h: im.height, d: g.getImageData(0, 0, im.width, im.height).data }); }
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
    const m = cfg.m, im = await load(D + 'm/' + m + '.webp?v=8'); if (!im) return null;
    const cv = document.createElement('canvas'); cv.width = im.width; cv.height = im.height; const g = cv.getContext('2d', { willReadFrequently: true }); g.drawImage(im, 0, 0);
    const z = cfg.z || {}; if (!Object.keys(z).length) return cv;
    let Z = null; if (ZONED.includes(m)) { const zi = await load(D + 'm/' + m + '_z.png?v=7'); if (zi) { const c2 = document.createElement('canvas'); c2.width = im.width; c2.height = im.height; const g2 = c2.getContext('2d', { willReadFrequently: true }); g2.drawImage(zi, 0, 0, im.width, im.height); Z = g2.getImageData(0, 0, im.width, im.height).data; } }
    const d = g.getImageData(0, 0, im.width, im.height), a = d.data, W = im.width, k = W / q.w;
    const P = {}; for (const zk of [1, 2, 3, 4]) { const c = z[zk]; if (!c) continue; if (c.p != null) P[zk] = await patData(c.p, Math.max(6, Math.round((c.s || 22) * k))); if (c.w != null) P[zk] = await texData('bois', c.w); if (c.f != null) P[zk] = await texData('tissu', c.f); }
    let ref4 = 150; if (Z && z[4] && z[4].w != null) { const v = []; for (let i = 0; i < a.length; i += 28) if (Math.round(Z[i] / 60) === 4) v.push((a[i] + a[i + 1] + a[i + 2]) / 3); v.sort((x, y) => x - y); ref4 = v[v.length >> 1] || 150; }
    const RF = {}, VV = {}; if (Z) { for (let i = 0; i < a.length; i += 28) { const zv = Z[i]; if (a[i + 3] > 10 && zv && z[Math.round(zv / 60)]) (VV[zv] || (VV[zv] = [])).push((a[i] + a[i + 1] + a[i + 2]) / 3); } for (const zv in VV) { const v = VV[zv].sort((x, y) => x - y); RF[zv] = Math.max(40, v[Math.floor(v.length * .7)] || 235); } }   // clarté de référence par zone : les coussins sombres prennent aussi la couleur
    for (let i = 0, n = 0; i < a.length; i += 4, n++) {
      if (a[i + 3] < 10) continue; const R = a[i], G = a[i + 1], B = a[i + 2], mx = Math.max(R, G, B), mn = Math.min(R, G, B);
      const zone = Z ? Math.round(Z[i] / 60) : ((R + G + B) / 3 > 75 ? 1 : 0); const c = z[zone]; if (!zone || !c) continue;
      const l = (R + G + B) / 3, x = n % W, y = (n / W) | 0, T = P[zone];
      if ((zone === 4 && c.w != null || c.f != null) && T) { const q2 = ((y % T.h) * T.w + (x % T.w)) * 4, f = zone === 4 ? l / ref4 : Math.min(1.12, l / ((Z && RF[Z[i]]) || 235)); if (c.c != null) { const col = hex(PAL[c.c]), tl = (T.d[q2] + T.d[q2 + 1] + T.d[q2 + 2]) / 600; a[i] = col[0] * tl * f * 1.25; a[i + 1] = col[1] * tl * f * 1.25; a[i + 2] = col[2] * tl * f * 1.25; } else { a[i] = T.d[q2] * f; a[i + 1] = T.d[q2 + 1] * f; a[i + 2] = T.d[q2 + 2] * f; } }
      else if (c.p != null && T) { const q2 = ((y % T.h) * T.w + (x % T.w)) * 4, f = Math.min(1.12, l / ((Z && RF[Z[i]]) || 235)); a[i] = T.d[q2] * f; a[i + 1] = T.d[q2 + 1] * f; a[i + 2] = T.d[q2 + 2] * f; }
      else if (c.c != null) { const col = hex(PAL[c.c]); if (Z) { const f = Math.min(1.12, l / ((Z && RF[Z[i]]) || 235)); a[i] = col[0] * f; a[i + 1] = col[1] * f; a[i + 2] = col[2] * f; } else { const f = Math.min(1.15, l / 190), k = .72; a[i] = R * (1 - k) + col[0] * f * k; a[i + 1] = G * (1 - k) + col[1] * f * k; a[i + 2] = B * (1 - k) + col[2] * f * k; } }
    }
    g.putImageData(d, 0, 0); return cv;
  }
  function place(g, q, cv, m) {
    const w = q.w * (WM[m] || 1), h = w * cv.height / cv.width * (q.h || 1) * (HM[m] || 1), fl = !!q.f !== !!FL[m], o = OFF[m] || [0, 0];
    g.save(); g.translate(q.x + o[0], q.y + o[1]); if (q.r) g.rotate(q.r * Math.PI / 180); if (q.k) g.transform(1, Math.tan(q.k * Math.PI / 180), 0, 1, 0, 0); g.scale(fl ? -1 : 1, 1);
    g.drawImage(cv, -w / 2, -h, w, h); g.restore();
  }
  const DFR = (o => { for (let i = 0; i < 7; i++) o['dchI' + i] = [[[.555, .2], [1, .1], [1, .87], [.555, 1]]]; return o; })({}), DGL = [[.655, .285], [.935, .185], [.935, .79], [.655, .905]];   // devant de la douche : le côté droit ; on entre par la gauche, ouverte
  function frontOf(cv, m) { const P = DFR[m]; if (!P) return null; const c = document.createElement('canvas'); c.width = cv.width; c.height = cv.height; const g = c.getContext('2d'); g.beginPath(); P.forEach(q => q.forEach(([x, y], i) => i ? g.lineTo(x * c.width, y * c.height) : g.moveTo(x * c.width, y * c.height))); g.fill(); g.globalCompositeOperation = 'source-in'; g.drawImage(cv, 0, 0); g.globalCompositeOperation = 'destination-out'; if (m !== 'dchI0') { g.globalAlpha = m === 'dchI1' ? 1 : .62; g.beginPath(); DGL.forEach(([x, y], i) => i ? g.lineTo(x * c.width, y * c.height) : g.moveTo(x * c.width, y * c.height)); g.fill(); } return c; }   // la vitre reste claire : on voit Myah derrière
  window.decoSlots = () => S; window.decoTrunk = () => { const q = S.find(o => o.id === 'coffre'), c = st && st.slots.coffre; return { q, m: (c && c.m) || 'cj0' }; };
  const LVM = {};
  const LVD = [-10, 38];   // décalage du miroir
  function lowMirror(cv, m) {   // l'étage passe au-dessus de la salle de bain : le miroir garde sa taille, un peu plus bas, et l'étage en cache le haut
    const L = LVM[m]; if (!L) return cv;
    const c = document.createElement('canvas'); c.width = cv.width; c.height = cv.height; const g = c.getContext('2d'), way = () => L.p.forEach(([x, y], i) => i ? g.lineTo(x, y) : g.moveTo(x, y));
    g.save(); g.translate(LVD[0], LVD[1]); g.beginPath(); way(); g.closePath(); g.clip(); g.drawImage(cv, 0, 0); g.restore();
    g.save(); g.beginPath(); g.rect(-9, -9, cv.width + 18, cv.height + 18); way(); g.closePath(); g.clip('evenodd'); g.drawImage(cv, 0, 0); g.restore(); return c;
  }
  const LOFT = [[795, 300], [1000, 290], [1290, 290], [1290, 361], [1113, 449], [795, 335]];   // l'étage au-dessus du lavabo, jusqu'au bas de la poutre
  function overFloor(g, bare, P = LOFT) { g.save(); g.beginPath(); P.forEach(([x, y], i) => i ? g.lineTo(x, y) : g.moveTo(x, y)); g.closePath(); g.clip(); g.drawImage(bare, 0, 0); g.restore(); }

  let PLACED = [], TRK = null;
  window.decoTrunkOpen = g => { if (!TRK) return false; g.drawImage(TRK.bg, TRK.x, TRK.y); place(g, TRK.q, TRK.op, TRK.m); return true; };
  const shSol = q => [[q.x - 61.5, q.y - 31], [q.x - 10.5, q.y - 62], [q.x + 61.5, q.y - 31], [q.x + 11.5, q.y]];   // le pied de la cabine : gauche, fond, droite, devant
  window.decoFront = (g, x, y, floor) => {   // les meubles devant Myah (leur pied est plus bas qu'elle) repassent par-dessus
    for (const o of PLACED) { const q = o.q; if (o.fl !== floor || q.cat === 'lampe' || q.cat === 'cuisine' || (q.cat === 'douche' && q.id !== 'douche') || q.cat === 'lit') continue;
      if (q.id === 'douche') { const A = shSol(q), d = Math.abs(x - q.x), bk = x < A[1][0] ? A[0][1] + (A[1][1] - A[0][1]) * Math.max(0, x - A[0][0]) / (A[1][0] - A[0][0]) : A[1][1] + (A[2][1] - A[1][1]) * Math.min(1, (x - A[1][0]) / (A[2][0] - A[1][0]));
        if (d < q.w / 2 + 24 && y < bk && y > q.y - o.h - 10) { g.save(); g.beginPath(); g.rect(0, 0, 1400, 800); LOFT.forEach(([a, b], i) => i ? g.lineTo(a, b) : g.moveTo(a, b)); g.closePath(); g.clip('evenodd'); place(g, q, o.sp, o.m); g.restore(); continue; }   // Myah passe derrière la douche : toute la cabine est devant elle
        if (o.fr && q.y > y && Math.abs(x - q.x) < q.w / 2 && y > q.y - o.h * .55) { g.save(); g.beginPath(); g.rect(0, 0, 1400, 800); LOFT.forEach(([a, b], i) => i ? g.lineTo(a, b) : g.moveTo(a, b)); g.closePath(); g.clip('evenodd'); place(g, q, o.fr, o.m); g.restore(); } continue; }
      if (frontY(o, x) > y + 3 && Math.abs(x - q.x) < q.w / 2 + 14 && y > q.y - o.h - 10) { g.save(); if (q.cat === 'canape' || q.cat === 'table') { g.beginPath(); g.rect(0, y - 58, 4000, 4000); g.clip(); } place(g, q, o.sp, o.m); g.restore(); } }   // canapé, table, chaises : on voit Myah à partir de la taille
  };
  // la chaise de Myah à table : le dossier de la chaise du fond, redressé de face (même modèle et mêmes couleurs que la table)
  const CHP = { I2: [285, 8, 355, 30, 338, 125], I0: [281, 4, 353, 25, 342, 108], I1: [281, 4, 353, 25, 342, 108], I3: [272, 8, 357, 24, 338, 112], I4: [282, 6, 353, 30, 338, 115], I5: [281, 4, 354, 25, 341, 115], I6: [281, 4, 354, 25, 341, 115] }; let CHA = null, CH0 = null;
  window.decoDevant = g => {   // efface de g (calque aux coordonnées de la maison) tout ce que la table et ses chaises cachent
    const o = PLACED.find(o => o.q.id === 'table'), sp = o ? o.sp : CH0 && CH0.complete && CH0.naturalWidth ? CH0 : null, q = o ? o.q : S.find(q => q.id === 'table'); if (!sp || !q) return false; g.globalCompositeOperation = 'destination-out'; place(g, q, sp, o ? o.m : 'tableI2'); g.globalCompositeOperation = 'source-over'; return true;
  };
  window.decoChaise = () => {
    const o = PLACED.find(o => o.q.id === 'table'); if (!o && !CH0) { CH0 = new Image(); CH0.src = D + 'm/tableI2.webp?v=8'; }
    const sp = o ? o.sp : CH0.complete && CH0.naturalWidth ? CH0 : null, P = CHP[o ? String(o.m).slice(-2) : 'I2']; if (!sp || !P) return null; if (CHA && CHA.sp === sp) return CHA.c;
    const [ax, ay, bx, by, cx, cy] = P, k = (sp.naturalWidth || sp.width) / 377, W = 208, H = 224, M = 168, h = 214, z = 20, t = document.createElement('canvas'); t.width = W; t.height = H; const g = t.getContext('2d');
    const a1 = (bx - ax) / M, b1 = (by - ay) / M, c1 = (cx - bx) / h, d1 = (cy - by) / h, dt = a1 * d1 - b1 * c1, A = d1 / dt, B = -b1 / dt, C = -c1 / dt, E = a1 / dt;   // du dessin de biais vers la vue de face
    g.imageSmoothingQuality = 'high'; g.setTransform(A, B, C, E, z - A * ax - C * ay, z + 6 - B * ax - E * ay); g.drawImage(sp, 0, 0, 377, 377 * sp.height / sp.width);
    const c = document.createElement('canvas'); c.width = W; c.height = H; const x = c.getContext('2d'); x.drawImage(t, W / 2, 0, W / 2, H, W / 2, 0, W / 2, H); x.translate(W, 0); x.scale(-1, 1); x.drawImage(t, W / 2, 0, W / 2, H, W / 2, 0, W / 2, H);
    c.coq = P === CHP.I3; CHA = { sp, c }; return c;
  };
  let HOL = null;
  window.decoHoles = (g, holes) => {   // les meubles de l'étage posés devant un hublot repassent par-dessus la vue
    if (!holes.length || !PLACED.length) return;
    if (!HOL || HOL.p !== PLACED) { const c = document.createElement('canvas'); c.width = BW; c.height = BH; const b = c.getContext('2d'); b.beginPath(); holes.forEach(h => { b.moveTo(h[0], h[1]); b.ellipse(h[0], h[1], h[2] + 1, h[3] + 1, h[4] || 0, 0, Math.PI * 2); }); b.clip(); PLACED.forEach(o => { if (o.fl) place(b, o.q, o.sp, o.m); }); HOL = { p: PLACED, c }; }
    g.drawImage(HOL.c, 0, 0);
  };
  async function render() {
    if (busy) { again = true; return; } busy = true;
    try {
      if (!(await prep())) { window.__decoErr = 'images de base non chargées'; return; }
      const out = new ImageData(new Uint8ClampedArray(base.data), BW, BH); await surfaces(out.data);
      const cv = document.createElement('canvas'); cv.width = BW; cv.height = BH; const g = cv.getContext('2d'); g.putImageData(out, 0, 0); const bare = document.createElement('canvas'); bare.width = BW; bare.height = BH; bare.getContext('2d').drawImage(cv, 0, 0);
      const FR = [];
      for (const q of S) { const c = st.slots[q.id]; if (ech && q.id === 'canapD') g.drawImage(ech, 670, 270, 120, 330); /* l'échelle : devant le buffet, derrière le canapé */ if (!c || !c.m) continue; if (q.on && !(st.slots[q.on] || {}).m) continue; let sp = await sprite(q, c); if (sp && q.id === 'lavabo') sp = lowMirror(sp, c.m); if (sp && q.id === 'coffre') {   // le coffre ouvert : ce qu'il y a derrière le coffre fermé, puis le coffre ouvert
          const mo = c.m.replace('cj', 'cjo'), op = await sprite(q, { m: mo, z: c.z }), bg = document.createElement('canvas'), x = Math.floor(q.x - q.w), y = Math.floor(q.y - q.w * 1.6); bg.width = q.w * 2; bg.height = q.w * 1.7; const b = bg.getContext('2d');
          b.translate(-x, -y); for (const [dx, dy] of [[0, 0], [1, 0], [-1, 0], [0, 1], [0, -1]]) { b.save(); b.translate(dx, dy); place(b, q, sp, c.m); b.restore(); } b.setTransform(1, 0, 0, 1, 0, 0); b.globalCompositeOperation = 'source-in'; b.drawImage(cv, -x, -y); TRK = op ? { q, op, m: mo, bg, x, y } : null; }
        if (sp) { place(g, q, sp, c.m); if (q.id === 'lavabo' || q.id === 'douche') overFloor(g, bare); FR.push({ q, sp, m: c.m, h: q.w * sp.height / sp.width * (q.h || 1) * (HM[c.m] || 1), fl: q.y < 400 ? 1 : 0, fr: q.id === 'douche' ? frontOf(sp, c.m) : null }); } }
      PLACED = FR; if (window.__decoBlocks) window.__decoBlocks(FR.filter(o => !o.fl && !o.q.on && o.q.cat !== 'lampe' && o.q.id !== 'douche' && o.q.id !== 'meuble').map(o => footOf(o)));   // le pied de chaque meuble posé bloque le passage
      { const o = FR.find(o => o.q.id === 'douche'), P = o && DFR[o.m]; if (P && window.__decoShower) { const q = o.q, w = q.w * (WM[o.m] || 1), s2 = w / o.sp.width, hk = o.h / o.sp.height, wx = x => q.x + (x * o.sp.width - o.sp.width / 2) * s2, wy = y => q.y - (o.sp.height - y * o.sp.height) * hk; window.__decoShower(P.map(p => { const a = p[3], b = p[2]; return [[wx(a[0]), wy(a[1]) - 9], [wx(b[0]), wy(b[1]) - 9], [wx(b[0]), wy(b[1]) + 3], [wx(a[0]), wy(a[1]) + 3]]; }).concat((A => [[A[0], A[1], [A[1][0], A[1][1] - 6], [A[0][0], A[0][1] - 6]], [A[1], A[2], [A[2][0], A[2][1] - 6], [A[1][0], A[1][1] - 6]]])(shSol(q)))); } }   // les panneaux du devant de la douche bloquent : on entre par l'ouverture
      if (ram) g.drawImage(ram, 0, 0, BW, BH);
      window.DECO_CV = cv; ready = true;
      const im = window.__imgIn; if (im) await new Promise(res => { im.onload = () => res(); im.onerror = () => { window.__decoErr = 'image finale refusée'; res(); }; try { im.src = cv.toDataURL('image/jpeg', .9); } catch (er) { window.__decoErr = 'export : ' + er.message; res(); } });
      if (ui && ui.style.display === 'flex') drawPrev();
    } catch (er) { window.__decoErr = String(er && er.message || er); } finally { busy = false; if (again) { again = false; render(); } }
  }
  const FP = {"plan": [[0.026, 0.855], [0.27, 0.973], [0.969, 0.662], [0.719, 0.533]], "cuis": [[0.021, 0.825], [0.413, 0.981], [0.973, 0.81], [0.591, 0.662]], "frigo": [[0.054, 0.891], [0.476, 0.988], [1.043, 0.859], [0.631, 0.768]], "canap": [[0.04, 0.832], [0.285, 0.984], [0.959, 0.64], [0.718, 0.488]], "table": [[0.016, 0.843], [0.249, 1.001], [0.768, 1.001], [0.992, 0.859], [0.83, 0.57], [0.16, 0.57]], "tb": [[0.046, 0.803], [0.385, 0.977], [0.983, 0.683], [0.644, 0.493]], "lav": [[0.022, 0.915], [0.624, 0.993], [0.979, 0.89], [1.25, 0.6], [0.36, 0.45], [0.022, 0.6]], "wc": [[0.041, 0.773], [0.31, 0.997], [0.971, 0.848], [1.2, 0.3], [-0.15, 0.3], [-0.15, 0.7]], "buf": [[0.01, 0.8], [0.99, 0.8], [0.99, 0.97], [0.01, 0.97]]};   // le contour au sol de chaque meuble (fraction de son image)
  function frontY(o, x) {   // le bord avant du meuble juste à la hauteur de Myah : les meubles sont de biais, leur pied n'est pas une ligne droite
    const F = footOf(o), X = F.map(p => p[0]), u = Math.max(Math.min(...X) + .1, Math.min(Math.max(...X) - .1, x)); let m = -1e9;
    F.forEach((p, i) => { const r = F[(i + 1) % F.length], lo = Math.min(p[0], r[0]), hi = Math.max(p[0], r[0]); if (u >= lo && u <= hi && hi > lo) m = Math.max(m, p[1] + (r[1] - p[1]) * (u - p[0]) / (r[0] - p[0])); });
    return m; }
  function footOf(o) { const q = o.q, w = q.w * (WM[o.m] || 1), P = FP[o.m.replace(/I?\d$/, '')] || FP.buf; return P.map(([u, v]) => [q.x + (q.f ? .5 - u : u - .5) * w, q.y - (1 - v) * o.h]); }
  window.decoRender = render;
  setTimeout(() => { if (!st || window.__decoSave !== undefined) { const o = window.__decoSave; window.__decoSave = undefined; if (o !== undefined) window.decoLoad(o); else st = st || fresh(); } render(); }, 0);   // la maison est meublée dès le tout début de la partie

  // ---------- menu « Décorer » ----------
  let ui, cat = 'lit', slot = null, room = 1, zone = null, mode = 'c';
  const ic = n => '<img src="assets/ui/deco/' + n + '.png" alt="">';
  const th = m => '<img src="' + D + 'm/t_' + m + '.webp?v=6" alt="">';
  const price = t => '<i class="pr">' + ic('coco') + PRICE[t][0] + ' ' + ic('coquillage') + PRICE[t][1] + '</i>';
  function css() {
    const s = document.createElement('style');
    s.textContent = '#dcOv .pv.zm{overflow:auto!important;justify-content:flex-start!important;align-items:flex-start!important}#dcOv .pv.zm canvas{height:auto!important;width:260%!important;max-width:none!important;max-height:none!important;flex:none;transition:width .3s}@media (orientation:portrait){#dcOv .pv.zm canvas{width:auto!important;height:210%!important}}#dcOv .bb{width:40px!important;height:40px!important;margin:-40px 0 0 -20px!important;padding:5px!important}@media (orientation:portrait){#dcOv .pv{overflow-x:auto!important;justify-content:flex-start!important;height:46vh!important}#dcOv .pv canvas{height:100%!important;max-width:none!important;max-height:none!important;flex:none}#dcOv .pv .ok,#dcOv .pv .bal,#dcOv .pv .bt{position:fixed!important}}#dcOv .lct{display:flex;gap:6px;overflow-x:auto;padding:8px;position:sticky;top:0;background:#f6ecdb;z-index:2}#dcOv .lct button{flex:none;display:flex;flex-direction:column;align-items:center;gap:2px;min-width:68px;padding:6px;border:3px solid #e6d3a8;border-radius:16px;background:#fffaf0;color:#4b2a7a;font:800 12px Swa,\"Trebuchet MS\",sans-serif}#dcOv .lct button img{width:34px;height:34px}#dcOv .lct button.on{border-color:#a982d6;background:#efe6fb}#dcOv .lcc{display:grid;grid-template-columns:repeat(auto-fill,minmax(104px,1fr));gap:10px;padding:8px 10px}#dcOv .lcc button{display:flex;flex-direction:column;align-items:center;gap:4px;padding:8px;border:3px solid #e6d3a8;border-radius:18px;background:#fffaf0;color:#4b2a7a;font:800 13px Swa,\"Trebuchet MS\",sans-serif;min-height:110px}#dcOv .lcc button img{width:72px;height:72px;object-fit:contain}#dcOv .rw.big button{min-width:60px!important;min-height:60px!important}#dcOv .rw .sw{width:44px!important;height:44px!important}#dcOv{position:fixed;inset:0;z-index:61;display:none;padding:env(safe-area-inset-top) env(safe-area-inset-right) env(safe-area-inset-bottom) env(safe-area-inset-left);box-sizing:border-box;flex-direction:column;background:#f6ecdb;font-family:Swa,"Trebuchet MS",system-ui,sans-serif;color:#4b2a7a;touch-action:manipulation}'
      + '#dcOv .pv{flex:none;position:relative;background:#1c1a22;height:44vh;display:flex;justify-content:center;align-items:center;overflow:hidden}#dcOv .pv canvas{position:static !important;inset:auto !important;width:auto !important;height:auto !important;max-width:100%;max-height:100%;z-index:auto !important}'
      + '@media (orientation:landscape){#dcOv{flex-direction:row}#dcOv .pv{height:auto;flex:1;min-width:0}#dcOv .body{flex:1;min-width:0}#dcOv .rw button{width:48px;height:48px}#dcOv .rw.big button{width:58px;height:58px}#dcOv .rw.cats button{width:44px;height:44px}#dcOv .rw.pgt button{width:64px!important;height:30px!important;border-radius:15px;border:3px solid #fff}#dcOv .rw.pgt button.on{border-color:#4b2a7a}#dcOv .rw .sw{width:34px;height:34px}}'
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
      + '#dcOv .body{flex:1;min-height:0;overflow-y:scroll;-webkit-overflow-scrolling:touch;touch-action:pan-y;overscroll-behavior:contain;background:#f6ecdb;padding-bottom:30px;scrollbar-width:auto;scrollbar-color:#4b2a7a #e6d8c2}#dcOv .body::-webkit-scrollbar{width:10px;display:block}#dcOv .body::-webkit-scrollbar-thumb{background:#c9a35a;border-radius:8px}#dcOv .body::-webkit-scrollbar-track{background:#efe3cc}';
    s.textContent += '#dcOv .bub{position:absolute;inset:0;pointer-events:none}#dcOv .bb{pointer-events:auto;position:absolute;width:30px;height:30px;margin:-30px 0 0 -15px;border:0;border-radius:50%;background:#ffffffd9;padding:3px;box-shadow:0 2px 5px #0005;animation:dcF 2.4s ease-in-out infinite}#dcOv .bb img{width:100%;height:100%}#dcOv .bb[data-empty]{background:#ffffff70}#dcOv .bb[data-empty] img{opacity:.5}@keyframes dcF{50%{transform:translateY(-4px)}}'
      + '#dcOv .bt{position:absolute;left:8px;bottom:8px;width:46px;height:46px;border:0;border-radius:50%;background:#fff;padding:6px;box-shadow:0 2px 6px #0006}#dcOv .bt img{width:100%}#dcOv .hint{display:flex;justify-content:center;padding:30px}#dcOv .hint img{width:70px;opacity:.5;animation:dcF 2s ease-in-out infinite}#dcOv .tag img{width:44px;height:44px}';
    s.textContent += '#dcOv .tHint{position:absolute;left:50%;top:50%;transform:translate(-50%,-50%);z-index:5;width:min(88vw,380px);background:#fffaf2;border-radius:20px;padding:14px;box-shadow:0 6px 20px #0006;display:none;flex-direction:column;align-items:center;gap:10px;text-align:center;font:15px Swa,"Trebuchet MS",sans-serif;color:#3d2a55}#dcOv .tHint>img{width:90px}#dcOv .tHint span{display:flex;gap:10px}#dcOv .tHint button{border:0;border-radius:20px;padding:8px 16px;font:800 15px Swa,"Trebuchet MS",sans-serif;background:#e4d6fa;color:#4b2a7a;display:flex;align-items:center;gap:6px}#dcOv .tHint button img{width:26px}';
    s.textContent += '#dcOv .hd2{display:flex;align-items:center;gap:10px;padding:8px 10px 4px;color:#4b2a7a;font-size:19px}#dcOv .bt2{width:44px;height:44px;border:0;border-radius:50%;background:#e4d6fa;color:#4b2a7a;font:800 30px/38px Swa,sans-serif;padding:0;flex:none}#dcOv .tb2{display:flex;gap:6px;padding:4px 10px 6px}#dcOv .tb2 button{flex:1;min-width:0;display:flex;flex-direction:column;align-items:center;gap:2px;padding:6px 2px;border:3px solid #e6d3a8;border-radius:16px;background:#fffaf0;color:#4b2a7a;font:800 13px Swa,"Trebuchet MS",sans-serif}#dcOv .tb2 img{height:30px}#dcOv .tb2 .on,#dcOv .lcc button.on{border-color:#a982d6;background:#efe6fb}#dcOv .tl{padding:8px 14px 0;font-weight:800;color:#4b2a7a;font-size:14px}#dcOv .lcc .tx{width:80px;height:64px;object-fit:cover;border-radius:12px}#dcOv .vd{font:400 44px/60px Swa,sans-serif;color:#b07a9a}#dcOv .lcc .tv{background:#f3e9ff;border-style:dashed;border-color:#a982d6}#dcOv .rw.cl2 .sw{width:48px;height:48px}#dcOv .bt{display:none!important}#dcOv .body{scrollbar-width:none}#dcOv .body::-webkit-scrollbar{display:none}';
    document.head.appendChild(s);
  }
  function drawPrev() { const c = ui.querySelector('.pv canvas'); if (!c || !window.DECO_CV) return; c.width = BW / 2; c.height = BH / 2; const g = c.getContext('2d'); g.drawImage(window.DECO_CV, 0, 0, BW / 2, BH / 2);
    if (sel && slot) { const o = PLACED.find(p => p.q === slot); if (o) { g.save(); g.scale(.5, .5); g.shadowColor = '#ffd76a'; g.shadowBlur = 22; for (let k = 0; k < 3; k++) place(g, o.q, o.sp, o.m); g.restore(); } }
    if (sel && !slot && cat && (cat === 'mur' || cat === 'sol') && wallR) { const mp = cat === 'mur' ? wallR : floorR, id = g.getImageData(0, 0, c.width, c.height), a = id.data; for (let y = 0; y < c.height; y++) for (let x = 0; x < c.width; x++) { const i = (y * 2) * BW + x * 2; if (mp[i] === room) { const p = (y * c.width + x) * 4; a[p] = a[p] * .8 + 255 * .2; a[p + 1] = a[p + 1] * .8 + 225 * .2; a[p + 2] = a[p + 2] * .8 + 120 * .2; } } g.putImageData(id, 0, 0); }
    if (ui.querySelector('.bub')) bubbles(); }
  function zonesOf(m) { if (KZ[m]) return KZ[m]; if (/^(cuis|frigo|range)/.test(m)) return ZONED.includes(m) ? [4] : [1]; return ZONED.includes(m) ? (m.startsWith('lit') ? [4, 1, 2].concat(m === 'lit1' ? [3] : []) : m.startsWith('canap') ? [4, 1, 2] : [4, 1]) : [1]; }
  const ZI = { 1: m => m.startsWith('lit') ? 'drap' : m.startsWith('canap') || m.startsWith('table') ? 'coussin' : 'couleur', 2: () => 'coussin', 3: () => 'motif', 4: () => 'bois' };
  const NTX = { mur: 32, sol: 33 }, mine = q => q.ms.filter(m => owned('m:' + m) || (st.slots[q.id] || {}).m === m);
  window.decoCatalog = () => { if (!st) return []; const seen = {}, L = []; S.forEach(q => q.ms.forEach(m => { const k = 'm:' + m; if (seen[k] || q.fix || owned(k)) return; seen[k] = 1; L.push({ key: k, m, cat: q.cat, th: D + 'm/t_' + m + '.webp?v=6', price: priceOf(m, q.cat), wait: st.wait && st.wait[k] }); })); ['mur', 'sol'].forEach(t => { for (let i = 1; i < NTX[t]; i++) { const k = t + ':' + i; if (!owned(k)) L.push({ key: k, cat: t, th: D + t + '/' + i + '_t.jpg?v=2', price: [2 + i % 3, 2 + (i * 7) % 4], wait: st.wait && st.wait[k] }); } }); return L; };   // ce que Monsieur Trouvetout peut livrer
  window.decoStyle = n => { if (!st) return []; const seen = {}, L = []; S.forEach(q => { const m = q.ms.find(m => q.id === 'coffre' ? +m.slice(2) === [1, 2, 0][n] || (n > 2 && +m.slice(2) === n) : +m.slice(-1) === n); if (!m || seen[m]) return; seen[m] = 1; const k = 'm:' + m; L.push({ key: k, m, cat: q.cat, th: D + 'm/t_' + m + '.webp?v=6', price: priceOf(m, q.cat), own: !!owned(k), wait: st.wait && st.wait[k] }); }); return L; };   // toute une collection, pour le catalogue
  window.decoOrder = (key, half) => { const it = window.decoCatalog().find(x => x.key === key), p0 = (it && it.price) || PRICE.m, p = half ? p0.map(v => Math.ceil(v / 2)) : p0; if ((inv.coconut | 0) < p[0] || (inv.shell | 0) < p[1] || (inv.perle | 0) < (p[2] | 0) || (inv.flower | 0) < (p[3] | 0)) return false; inv.coconut -= p[0]; inv.shell -= p[1]; if (p[2]) inv.perle -= p[2]; if (p[3]) inv.flower -= p[3]; (st.wait || (st.wait = {}))[key] = 1; try { save(); } catch (e) {} return true; };
  // pour les maisons de l'île (game.js) : tous les meubles, un par modèle, et leur dessin aux couleurs choisies
  const ZN = { 1: m => m.startsWith('canap') ? 'Tissu' : ZI[1](m).replace(/^./, c => c.toUpperCase()), 2: () => 'Coussins', 3: () => 'Motifs', 4: () => 'Bois' };
  window.decoOwn = k => !!st && owned(k);
  window.decoPieces = () => { const seen = {}, L = []; S.forEach(q => q.ms.forEach(m => { if (seen[m]) return; seen[m] = 1; const zn = (KZ[m] || []).slice(); L.push({ m, id: q.id, cat: q.cat, n: FNAME[q.id] || 'Meuble', w: q.w * (WM[m] || 1), zn, z: zn.map(k => ZN[k](m)) }); })); return L; };
  window.decoPiece = async (m, c) => { const q = S.find(o => o.ms.includes(m)), z = {}; (KZ[m] || []).forEach((k, i) => { if (c && c[i] != null) z[k] = { c: c[i] }; }); const cv = await sprite(q, { m, z }); if (!cv) return null; const o = document.createElement('canvas'); o.width = cv.width; o.height = Math.round(cv.height * (q.h || 1) * (HM[m] || 1)); const g = o.getContext('2d'); if (!!q.f !== !!FL[m]) { g.translate(o.width, 0); g.scale(-1, 1); } g.drawImage(cv, 0, 0, o.width, o.height); return o; };
  window.decoAttend = K => { K.forEach(k => { (st.wait || (st.wait = {}))[k] = 1; }); };   // toute une collection commandée : payée dans tel.js
  window.decoGrant = key => { st.own[key] = 1; if (st.wait) delete st.wait[key]; try { save(); } catch (e) {} if (ui && ui.style.display === 'flex') draw(); };
  window.decoTel = () => st && (st.tel || (st.tel = { orders: [], unread: 0, inbox: [] }));
  function hint(first) {   // bulle d'aide : on commande les meubles chez Monsieur Trouvetout
    let h = ui.querySelector('.tHint'); if (!h) { h = document.createElement('div'); h.className = 'tHint'; ui.appendChild(h); }
    h.innerHTML = '<img src="assets/tel/trouvetout_r.webp?v=2" alt=""><div>' + (first ? '<b>Décore ta maison !</b> Touche un meuble, un mur ou un sol, puis choisis son modèle, sa texture et ses couleurs. ' : '') + 'De nouveaux meubles, murs et sols t\'attendent chez <b>Monsieur Trouvetout</b>. Appelle-le avec le téléphone de ton sac !</div><span><button data-th="call"><img src="assets/tel/n_appel.webp" alt=""> Appeler</button><button data-th="ok">Plus tard</button></span>';
    h.style.display = 'flex';
  }
  function buy(key) { if (owned(key)) return true; hint(); return false; }   // tout se commande chez Monsieur Trouvetout
  function draw() {
    const B = ui.querySelector('.body'); let h = '';
    ui.querySelector('.bal').style.display = 'none';
    bubbles();
    const ask = '<button data-sh="1" class="tv"><img src="assets/tel/trouvetout_r.webp?v=2" alt=""><span>Trouver d\'autres modèles</span></button>';
    if (!sel) {   // liste par catégorie : seulement ce que Myah a déjà
      h = '<div class="lct">' + CATS.map(k => '<button data-lc="' + k + '" class="' + (k === lc ? 'on' : '') + '">' + (k === 'cadre' ? '<img src="assets/cadres/portrait.png" alt="" style="object-fit:contain">' : ic(k)) + '<span>' + NM[k] + '</span></button>').join('') + '</div><div class="lcc">';
      if (lc === 'mur' || lc === 'sol') { for (const r of [1, 2, 3]) if (CEN && (lc === 'mur' ? CEN.w[r] : CEN.f[r])) h += '<button data-ps="' + lc + '" data-pr="' + r + '">' + ic(ROOM_IC[r]) + '<span>' + RNM[r] + '</span></button>'; }
      else if (lc === 'cadre') (window.cadres ? cadres.l : []).forEach(z => { h += '<button data-cd="' + z.id + '"><img src="assets/cadres/' + z.ds + '.png" alt="" style="object-fit:contain"><span>' + z.name + '</span></button>'; });
      else S.filter(q => q.cat === lc && !(q.fix && q.cat !== 'lit') && mine(q).length).forEach(q => { const m = (st.slots[q.id] || {}).m; h += '<button data-pk="' + q.id + '"' + (m ? '' : ' style="opacity:.6"') + '>' + th(m || mine(q)[0]) + '<span>' + (FNAME[q.id] || NM[lc]) + '</span></button>'; });
      B.innerHTML = h + (lc === 'cadre' ? '' : ask) + '</div>'; return; }
    // un meuble, un mur ou un sol : une seule chose à la fois, avec des onglets
    const tabs = [], surf = cat === 'mur' || cat === 'sol', tl = t => '<div class="tl">' + t + '</div>';
    let c = null, zs = []; const R = surf ? st.rooms[room] || (st.rooms[room] = {}) : null, ck = cat === 'mur' ? 'mc' : 'sc';
    if (surf) tabs.push(['m', cat, 'Modèle'], ['c', 'couleur', 'Couleur']);
    else { c = st.slots[slot.id]; if (mine(slot).length + (slot.opt ? 1 : 0) > 1) tabs.push(['m', slot.cat, 'Modèle']); if (c.m) { zs = zonesOf(c.m); zs.forEach(z => { const n = ZI[z](c.m); tabs.push(['z' + z, n, z === 1 && /^canap/.test(c.m) ? 'Tissu' : ZNM[n]]); }); } }
    if (!tabs.some(t => t[0] === tab)) tab = tabs.length ? tabs[0][0] : ''; if (tab[0] === 'z') zone = +tab.slice(1);
    h += '<div class="hd2"><button class="bt2" data-bk="1" aria-label="Retour">‹</button><b>' + (surf ? (cat === 'mur' ? 'Les murs : ' : 'Le sol : ') + RNM[room].toLowerCase() : FNAME[slot.id] || NM[cat]) + '</b></div>';
    if (tabs.length > 1) h += '<div class="tb2">' + tabs.map(t => '<button data-tab="' + t[0] + '" class="' + (t[0] === tab ? 'on' : '') + '">' + ic(t[1]) + '<span>' + t[2] + '</span></button>').join('') + '</div>';
    if (tab === 'm' && surf) h += '<div class="lcc"><button data-tex="-1" class="' + (R[cat] == null ? 'on' : '') + '"><i class="vd">○</i><span>Tout simple</span></button>' + Array.from({ length: NTX[cat] }, (_, i) => i && !owned(cat + ':' + i) ? '' : '<button data-tex="' + i + '" class="' + (R[cat] === i ? 'on' : '') + '"><img class="tx" src="' + D + cat + '/' + i + '_t.jpg?v=2" alt=""></button>').join('') + ask + '</div>';
    else if (tab === 'm') h += '<div class="lcc">' + mine(slot).map(m => '<button data-m="' + m + '" class="' + (c.m === m ? 'on' : '') + '">' + th(m) + '</button>').join('') + (slot.opt ? '<button data-m="" class="' + (!c.m ? 'on' : '') + '"><i class="vd"><svg viewBox="0 0 24 24" width="38" height="38" style="vertical-align:middle" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M3.500 6.500h17M9 6.500V3.500h6v3M5.500 6.500l1.200 14h10.600l1.200-14M10 10.500v6M14 10.500v6"/></svg></i><span>Ranger</span></button>' : '') + ask + '</div>';
    else if (tab === 'c') h += colors('tc', R[ck]);
    else if (tab[0] === 'z') {
      const zc = (c.z || {})[zone] || {};
      if (zone === 4) h += tl('Bois') + '<div class="rw big"><button data-w="-1" class="no' + (zc.w == null && zc.c == null ? ' on' : '') + '">○</button>' + Array.from({ length: 16 }, (_, i) => '<button data-w="' + i + '" class="' + (zc.w === i ? 'on' : '') + '"><img src="' + D + 'bois/' + i + '_t.jpg?v=2" alt=""></button>').join('') + '</div>' + tl('Couleurs') + colors('c', zc.c, 1);
      else {
        h += tl('Couleurs') + colors('c', zc.c, 0, zc.c == null && zc.p == null && zc.f == null);
        if (ZONED.includes(c.m)) { h += tl('Tissus') + '<div class="rw big">' + Array.from({ length: 5 }, (_, i) => '<button data-f="' + i + '" class="' + (zc.f === i ? 'on' : '') + '"><img src="' + D + 'tissu/' + i + '_t.jpg?v=2" alt=""></button>').join('') + '</div>' + tl('Motifs') + '<div class="rw">' + Array.from({ length: 24 }, (_, i) => '<button data-p="' + i + '" class="' + (zc.p === i ? 'on' : '') + '" style="background:url(assets/patterns.jpg) ' + (-(i % 4) * 64) + 'px ' + (-Math.floor(i / 4) * 64) + 'px/256px 384px"></button>').join('') + '</div>';
          if (zc.p != null) h += '<div class="sz"><button data-s="-1">−</button>' + ic('taille') + '<button data-s="1">+</button></div>'; }
      }
    }
    if (!tabs.length) h += '<div class="lcc">' + ask + '</div>';
    B.innerHTML = h;
  }
  const NM = { lit: 'Chambre', canape: 'Salon', table: 'Tables', cuisine: 'Cuisine', douche: 'Salle de bain', lampe: 'Lumières', mur: 'Murs', sol: 'Sols', cadre: 'Cadres' }, RNM = { 1: 'Chambre', 2: 'Salon et cuisine', 3: 'Salle de bain' }, ZNM = { drap: 'Draps', coussin: 'Coussins', couleur: 'Couleur', motif: 'Motifs', bois: 'Bois' };
  const FEW = [12, 38, 0, 5, 3, 10, 1, 45, 7, 2, 4, 21, 22, 18]; let more = false, tab = 'm';   // 14 couleurs d'abord, toutes les autres derrière « + »
  function colors(at, cur, noNone, none) {
    if (more) return palRow(at, cur, noNone ? 0 : (none == null ? cur == null : none) ? 2 : 1);
    const L = cur != null && !FEW.includes(cur) ? [cur].concat(FEW) : FEW;
    return '<div class="rw cl2">' + (noNone ? '' : '<button data-' + at + '="-1" class="sw no' + ((none == null ? cur == null : none) ? ' on' : '') + '">○</button>') + L.map(i => '<button data-' + at + '="' + i + '" class="sw' + (cur === i ? ' on' : '') + '" style="background:' + PAL[i] + '"></button>').join('') + '<button data-more="1" class="sw no">+</button></div>';
  }
  let sel = false, lc = 'lit';
  function pvMap() { const c = ui.querySelector('.pv canvas'), pv = ui.querySelector('.pv'); const r = c.getBoundingClientRect(), p = pv.getBoundingClientRect(); return { k: r.width / BW, ox: r.left - p.left + pv.scrollLeft, oy: r.top - p.top + pv.scrollTop, r }; }
  function bubbles() {}   // plus de bulles : on touche directement le meuble, le mur ou le sol
  function pickAt(ev) {
    const M = pvMap(), x = (ev.clientX - M.r.left) / M.k, y = (ev.clientY - M.r.top) / M.k; if (x < 0 || y < 0 || x >= BW || y >= BH) return false;
    let best = null, ba = 1e9; for (const o of PLACED) { const q = o.q; if (x > q.x - q.w / 2 && x < q.x + q.w / 2 && y > q.y - o.h && y < q.y + 4) { const a = q.w * o.h; if (a < ba) { ba = a; best = q; } } }
    if (best) { choose(best.id); return true; }
    const i = (y | 0) * BW + (x | 0); if (floorR && floorR[i]) { chooseS('sol', floorR[i]); return true; } if (wallR && wallR[i]) { chooseS('mur', wallR[i]); return true; } return false;
  }
  function choose(id) { slot = S.find(q => q.id === id); cat = slot.cat; zone = null; tab = 'm'; more = false; sel = true; zoomTo(slot.x, slot.y - 40); }
  let ZQ = null;   // le zoom choisi (boutons, deux doigts ou molette) ; null : la vue de départ
  const zLim = () => { const pv = ui.querySelector('.pv'), f = Math.min(pv.clientWidth / BW, pv.clientHeight / BH); return [f, f * 6]; };
  function setZ(z, mx, my, dx, dy) {   // le point (mx, my) de la vue reste sous les doigts
    const pv = ui.querySelector('.pv'), c = pv.querySelector('canvas'), p = pv.getBoundingClientRect(), r = c.getBoundingClientRect(), k = r.width / BW, L = zLim(); if (mx == null) { mx = pv.clientWidth / 2; my = pv.clientHeight / 2; }
    const wx = (mx - (dx || 0) + p.left - r.left) / k, wy = (my - (dy || 0) + p.top - r.top) / k; ZQ = Math.max(L[0], Math.min(L[1], z)); pv.classList.remove('zm'); pv.classList.add('zq'); c.style.setProperty('--zw', Math.floor(ZQ * BW) + 'px'); const r2 = c.getBoundingClientRect(), k2 = r2.width / BW; pv.scrollLeft += r2.left + wx * k2 - p.left - mx; pv.scrollTop += r2.top + wy * k2 - p.top - my;
  }
  function zoomB() {
    const g = p => '<svg width="22" height="22" viewBox="0 0 22 22" fill="none" stroke="#4b2a7a" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round"><path d="' + p + '"/></svg>', z = document.createElement('div'), s = document.createElement('style'), pv = ui.querySelector('.pv'), cz = () => pv.querySelector('canvas').getBoundingClientRect().width / BW;
    s.textContent = '#dcOv .zoB{position:fixed;z-index:3;left:max(10px,env(safe-area-inset-left));top:calc(max(10px,env(safe-area-inset-top)) + 4px);display:flex;flex-direction:column;gap:7px}#dcOv .zoB button{width:44px;height:44px;padding:0;display:grid;place-items:center;border-radius:50%;border:2px solid #c9a35a;background:#fffaf0;box-shadow:0 2px 6px rgba(0,0,0,.35)}#dcOv .zoB svg{pointer-events:none;display:block}@media (orientation:landscape){#dcOv .pv.zq .ok,#dcOv .pv.zm .ok{position:fixed!important;top:8px!important;right:calc(50vw + 8px)!important}}#dcOv .pv{touch-action:pan-x pan-y;scrollbar-width:none}#dcOv .pv::-webkit-scrollbar{display:none}#dcOv .pv.zq{overflow:auto!important;justify-content:flex-start!important;align-items:flex-start!important}#dcOv .pv.zq canvas{width:var(--zw)!important;height:auto!important;max-width:none!important;max-height:none!important;flex:none;margin:auto}'; document.head.appendChild(s);
    z.className = 'zoB'; z.innerHTML = '<button data-zo="plus" aria-label="Zoomer">' + g('M11 4v14M4 11h14') + '</button><button data-zo="moins" aria-label="Dézoomer">' + g('M4 11h14') + '</button><button data-zo="tout" aria-label="Voir toute la maison">' + g('M3 8V3h5M14 3h5v5M19 14v5h-5M8 19H3v-5') + '</button>'; ui.appendChild(z);
    z.addEventListener('click', e => { e.stopPropagation(); const b = e.target.closest('button'); if (!b) return; const a = b.dataset.zo; setZ(a === 'tout' ? 0 : cz() * (a === 'plus' ? 1.35 : 1 / 1.35)); if (a === 'plus' && sel && slot) zoomTo(slot.x, slot.y - 40); });
    let P = null; const m = e => { const a = e.touches[0], b = e.touches[1], r = pv.getBoundingClientRect(); return { d: Math.max(20, Math.hypot(a.clientX - b.clientX, a.clientY - b.clientY)), x: (a.clientX + b.clientX) / 2 - r.left, y: (a.clientY + b.clientY) / 2 - r.top }; };
    pv.addEventListener('touchstart', e => { P = e.touches.length === 2 ? m(e) : null; if (P) e.preventDefault(); }, { passive: false }); pv.addEventListener('touchmove', e => { if (!P || e.touches.length < 2) return; e.preventDefault(); const q = m(e); setZ(cz() * q.d / P.d, q.x, q.y, q.x - P.x, q.y - P.y); P = q; }, { passive: false }); pv.addEventListener('touchend', () => { P = null; });
    pv.addEventListener('wheel', e => { e.preventDefault(); const r = pv.getBoundingClientRect(); setZ(cz() * Math.exp(-e.deltaY * .0015), e.clientX - r.left, e.clientY - r.top); }, { passive: false });
  }
  function zoomTo(x, y) { try { const pv = ui.querySelector('.pv'), c = pv.querySelector('canvas'); if (ZQ == null) pv.classList.add('zm'); const k = c.getBoundingClientRect().width / BW; pv.scrollTo({ left: Math.max(0, x * k - pv.clientWidth / 2), top: Math.max(0, y * k - pv.clientHeight / 2), behavior: 'smooth' }); } catch (e) {} }   // zoom sur le meuble choisi
  function unzoom() { try { const pv = ui.querySelector('.pv'); pv.classList.remove('zm'); if (ZQ == null) pv.scrollTo({ top: 0 }); } catch (e) {} }   // la vue se centre sur le meuble choisi
  function chooseS(k, r) { cat = k; room = r; tab = 'm'; more = false; sel = true; slot = null; const p = CEN && (k === 'mur' ? CEN.w[r] : CEN.f[r]); if (p) zoomTo(p[0], p[1]); }
  function onTap(e) {
    if (e.target.closest('.pv') && !e.target.closest('button')) { if (pickAt(e)) { draw(); drawPrev(); } return; }
    { const b0 = e.target.closest('button'); if (b0 && (b0.classList.contains('bt') || b0.dataset.bk)) { sel = false; slot = null; unzoom(); draw(); drawPrev(); return; }
      if (b0 && b0.dataset.pk) { choose(b0.dataset.pk); draw(); drawPrev(); return; } if (b0 && b0.dataset.ps) { chooseS(b0.dataset.ps, +b0.dataset.pr); draw(); drawPrev(); return; } }
    const b = e.target.closest('button'); if (!b) return; const d = b.dataset;
    if (b.classList.contains('cl')) { close(); return; }
    if (d.th) { ui.querySelector('.tHint').style.display = 'none'; if (d.th === 'call') { close(); window.telOpen && window.telOpen('trouvetout'); } return; }
    if (d.lc) { lc = d.lc; return draw(); }
    if (d.cd) { close(); cadres.ouvre(d.cd); return; }
    if (d.sh) return hint();
    if (d.tab) { tab = d.tab; more = false; ui.querySelector('.body').scrollTop = 0; return draw(); }
    if (d.more) { more = true; return draw(); }
    if (d.pg) { pg = d.pg; } else if (d.cat) { cat = d.cat; slot = null; zone = null; }
    else if (d.room) room = +d.room;
    else if (d.slot) { slot = S.find(q => q.id === d.slot); zone = null; }
    else if (d.zone) zone = +d.zone;
    else {
      if (d.tex != null || d.tc != null) {
        const R = st.rooms[room] || (st.rooms[room] = {}), tk = cat === 'mur' ? 'mur' : 'sol', ck = cat === 'mur' ? 'mc' : 'sc';
        if (d.tex != null) { const v = +d.tex; if (v < 0) delete R[tk]; else { if (v > 0 && !buy(tk + ':' + v)) return draw(); R[tk] = v; } }
        else { const v = +d.tc; if (v < 0) delete R[ck]; else R[ck] = v; }
      } else {
        const c = st.slots[slot.id];
        if (d.m != null) { if (d.m && (slot.ms.indexOf(d.m) > 0 || slot.buy) && !buy('m:' + d.m)) return draw(); c.m = d.m || null; c.z = {}; }
        else { const z = c.z || (c.z = {}), zc = z[zone] || (z[zone] = {});
          if (d.w != null) { if (+d.w < 0) { delete zc.w; delete zc.c; } else zc.w = +d.w; }
          if (d.c != null) { delete zc.p; if (+d.c < 0) { delete zc.c; delete zc.f; delete zc.w; } else zc.c = +d.c; }
          if (d.f != null) { delete zc.p; zc.f = +d.f; }
          if (d.p != null) { delete zc.c; delete zc.f; zc.p = +d.p; zc.s = zc.s || 22; }
          if (d.s != null) zc.s = Math.max(10, Math.min(60, (zc.s || 22) + 6 * +d.s));
          if (!Object.keys(zc).length) delete z[zone]; }
      }
      render(); try { save(); } catch (er) {}
    }
    draw();
  }
  function close() { ZQ = null; ui.querySelector('.pv').classList.remove('zq'); unzoom(); ui.style.display = 'none'; try { save(); } catch (e) {} }
  window.openDeco = function () {
    if (!st) st = fresh();
    try { player.mvx = player.mvy = 0; } catch (e) {}
    if (!ui) {
      css(); ui = document.createElement('div'); ui.id = 'dcOv';
      ui.innerHTML = '<div class="pv"><canvas></canvas><div class="bub"></div><button class="bt" aria-label="Bulles">' + ic('decorer') + '</button><div class="bal"></div><button class="ok cl" aria-label="Valider">' + ic('ok') + '</button></div><div class="body"></div>';
      document.body.appendChild(ui); zoomB(); ui.addEventListener('click', onTap); addEventListener('resize', () => { if (ui.style.display === 'flex') bubbles(); });
    }
    sel = false; slot = null; ui.style.display = 'flex'; draw(); if (!st.tuto) { st.tuto = 1; hint(true); try { save(); } catch (e) {} } drawPrev(); if (!ready) render();
    if (window.__decoErr) { const e = document.createElement('div'); e.style.cssText = 'font-size:12px;color:#a33;padding:6px'; e.textContent = 'Erreur : ' + window.__decoErr; ui.querySelector('.body').prepend(e); }
  };
  window.decoOpen = () => !!ui && ui.style.display === 'flex';
})();
