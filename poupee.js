// La maison de poupées de Myah : on déplace la famille et les meubles d'une pièce à l'autre, avec le doigt.
// window.poupeeOpen({ sfx, blip, load, save, onClose })   (game.js l'ouvre quand on touche la maison de poupées de la chambre)
(function () {
  const A = 'assets/poupee/', V = '?v=1', W = 1450, H = 1905;
  const ROOMS = [[112, 705], [745, 1337]], FLOORS = [[806, 856], [1296, 1350], [1766, 1840]], CEIL = [190, 902, 1394];
  // personnages : [largeur, hauteur] debout puis assis (pixels des images), échelle
  const FIG = { maman: [348, 489, 349, 485, .52], papa: [267, 495, 296, 494, .53], fille: [343, 455, 343, 452, .42], garcon: [234, 420, 253, 416, .41], bebe: [244, 407, 261, 400, .32], mamie: [251, 484, 271, 484, .5], papi: [263, 468, 295, 469, .52], chat: [359, 322, 352, 323, .27] };
  const PRO = { maman: [318, 510], papa: [279, 509], fille: [324, 460], garcon: [268, 417], bebe: [241, 388], mamie: [282, 499], papi: [272, 483], chat: [330, 326] };   // assis de profil (tournés vers la droite, sauf le chat)
  const PRD = { maman: [306, 490], papa: [248, 495], fille: [280, 467], garcon: [227, 424], bebe: [201, 406], mamie: [246, 481], papi: [248, 468], chat: [363, 324] };   // debout de profil
  // meubles : largeur, hauteur, échelle, nombre maximum, places [x, y (bas du personnage), sorte] ; cache = hauteur à partir de laquelle le meuble repasse devant (couette, mousse)
  const FUR = {
    lit: [237, 275, .85, 3, [[.5, .74, 'lit']], .36], grandlit: [354, 290, .85, 1, [[.32, .74, 'lit'], [.68, .74, 'lit']], .345], armoire: [245, 338, .92, 2], chevet: [146, 278, .62, 3],
    bain: [347, 231, .76, 1, [[.45, .86, 'bain']], .33], lavabo: [158, 337, .84, 1], wc: [148, 272, .65, 1, [[.5, .68]]], four: [191, 268, .69, 1], frigo: [162, 307, .92, 1], evier: [287, 283, .68, 1],
    table: [325, 215, .64, 2], chaise: [151, 264, .7, 4, [[.5, .68]]], canape: [365, 211, .86, 2, [[.3, .76], [.7, .76]]], tele: [260, 273, .74, 1], livres: [211, 265, .95, 2], coffre: [261, 188, .62, 2], cheval: [288, 252, .66, 1, [[.56, .74]]], plante: [197, 261, .52, 3] };
  const FK = Object.keys(FIG), MK = Object.keys(FUR);
  const NOM = { maman: 'Maman', papa: 'Papa', fille: 'La grande sœur', garcon: 'Le petit frère', bebe: 'Le bébé', mamie: 'Mamie', papi: 'Papi', chat: 'Le chat', lit: 'Lit', grandlit: 'Grand lit', armoire: 'Armoire', chevet: 'Lampe', bain: 'Baignoire', lavabo: 'Lavabo', wc: 'Toilettes', four: 'Cuisinière', frigo: 'Frigo', evier: 'Évier', table: 'Table', chaise: 'Chaise', canape: 'Canapé', tele: 'Télé', livres: 'Livres', coffre: 'Coffre', cheval: 'Cheval', plante: 'Plante' };
  const START = () => { const L = [
    ['lit', 225, 812], ['chevet', 390, 812], ['lit', 565, 812], ['grandlit', 905, 812], ['armoire', 1212, 810],
    ['bain', 255, 1306], ['lavabo', 480, 1300], ['wc', 630, 1306], ['livres', 860, 1300], ['coffre', 1060, 1306], ['cheval', 1230, 1326],
    ['frigo', 195, 1770], ['four', 355, 1770], ['evier', 565, 1770], ['chaise', 215, 1806], ['chaise', 500, 1806], ['table', 358, 1832],
    ['canape', 915, 1772], ['plante', 1110, 1772], ['tele', 1232, 1774]].map((a, i) => ({ id: i + 1, k: a[0], x: a[1], y: a[2] }));
    const F = [['maman', 1130, 846], ['garcon', 1090, 1344], ['chat', 1090, 1832], ['papa', 0, 0, 18, 0], ['papi', 0, 0, 18, 1], ['mamie', 0, 0, 15, 0], ['fille', 0, 0, 11, 0, 3], ['bebe', 0, 0, 6, 0]];
    F.forEach((a, i) => L.push({ id: 40 + i, k: a[0], x: a[1], y: a[2], p: a[3] || 0, q: a[4] || 0, s: a[5] || 0 })); return L; };
  const IM = {}; const img = n => { let i = IM[n]; if (!i) { i = IM[n] = new Image(); i.src = A + n + '.webp' + V; } return i; }, ok = i => i.complete && i.naturalWidth > 0;
  let G = null;
  window.poupeeIsOpen = () => !!G;
  window.poupeeOpen = function (o) {
    if (G) return; o = o || {}; const blip = o.blip || (() => {}), sfx = n => { try { o.sfx && o.sfx[n] && o.sfx[n](); } catch (e) {} };
    const d = document.createElement('div'); d.id = 'poupee';
    d.innerHTML = '<style>#poupee{position:fixed;inset:0;z-index:74;background:radial-gradient(circle at 50% 35%,#fdf0d5,#e9c99a);font-family:Swa,"Trebuchet MS",system-ui,sans-serif;color:#4b2a7a;touch-action:none;user-select:none;-webkit-user-select:none;-webkit-touch-callout:none;overflow:hidden}'
      + '#poupee canvas{position:absolute!important;inset:0!important;width:100%;height:100%;pointer-events:none;z-index:2}'
      + '#poupee .hd{position:absolute;left:0;right:0;top:0;display:flex;gap:7px;align-items:center;padding:calc(7px + env(safe-area-inset-top)) calc(10px + env(safe-area-inset-right)) 0 calc(10px + env(safe-area-inset-left));z-index:3}'
      + '#poupee .ti{flex:1;min-width:0;text-align:center;font-weight:bold;font-size:17px;background:#fff8e6;border-radius:16px;padding:9px 6px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}'
      + '#poupee button{border:0;font:700 15px Swa,"Trebuchet MS",system-ui,sans-serif;color:#4b2a7a;background:#fff8e6;cursor:pointer;padding:0;touch-action:none}#poupee button *{pointer-events:none}#poupee button.tp{transform:scale(.93);filter:brightness(.93)}'
      + '#poupee .rb{width:42px;height:42px;border-radius:50%;flex:none;display:grid;place-items:center}#poupee .rb svg{width:22px;height:22px;fill:none;stroke:#4b2a7a;stroke-width:2.4;stroke-linecap:round;stroke-linejoin:round}#poupee .rb.on{background:#4b2a7a}#poupee .rb.on svg{stroke:#ffe27a}'
      + '#poupee .tr{position:absolute;left:0;right:0;bottom:0;background:#fff8e6;border-radius:20px 20px 0 0;box-shadow:0 -3px 12px rgba(90,50,20,.25);padding:7px 0 calc(6px + env(safe-area-inset-bottom));z-index:1}'
      + '#poupee .tb{display:flex;gap:8px;justify-content:center;margin-bottom:5px}#poupee .tb button{padding:7px 16px;border-radius:14px;background:#efe2ff}#poupee .tb button.on{background:#7b55b8;color:#fff}'
      + '#poupee .ls{display:flex;gap:8px;overflow:hidden;padding:0 10px;height:78px}#poupee .it{flex:none;width:74px;height:78px;border-radius:14px;background:#f6e6c6!important;display:grid;grid-template-rows:54px 18px;justify-items:center;align-items:center;padding:3px 2px!important}#poupee .it img{max-width:62px;max-height:52px}#poupee .it span{font-size:11px;white-space:nowrap;max-width:72px;overflow:hidden;text-overflow:ellipsis}#poupee .ls p{margin:auto;font-size:14px;text-align:center}'
      + '#poupee.ls2 .tr{left:auto;top:0;width:176px;border-radius:20px 0 0 20px;padding:calc(56px + env(safe-area-inset-top)) env(safe-area-inset-right) 6px 0;display:flex;flex-direction:column}#poupee.ls2 .tb{gap:4px}#poupee.ls2 .tb button{padding:7px 9px;font-size:13px}#poupee.ls2 .ls{flex:1;min-height:0;height:auto;flex-wrap:wrap;align-content:flex-start;justify-content:center;padding:0 4px}'
      + '#poupee .qs{position:absolute;inset:0;z-index:5;background:rgba(40,22,10,.5);display:none;place-items:center}#poupee .qs>div{background:#fff8e6;border-radius:20px;padding:18px;text-align:center;max-width:290px;font-size:17px;font-weight:bold}#poupee .qs button{padding:11px 20px;border-radius:14px;margin:14px 6px 0;background:#efe2ff}#poupee .qs button.y{background:#7b55b8;color:#fff}</style>'
      + '<div class="hd"><button class="rb" data-a="reset" aria-label="Remettre comme au début"><svg viewBox="0 0 24 24"><path d="M4 12a8 8 0 1 0 2.6-5.9M4 4v5h5"/></svg></button><button class="rb" data-a="night" aria-label="Jour ou nuit"><svg viewBox="0 0 24 24"><path d="M20 14.5A8.5 8.5 0 0 1 9.5 4a8.5 8.5 0 1 0 10.5 10.5z"/></svg></button><div class="ti"></div><button class="rb" data-a="all" aria-label="Voir toute la maison"><svg viewBox="0 0 24 24"><path d="M3 11.5 12 4l9 7.5M6 10v10h12V10"/></svg></button><button class="rb" data-a="close" aria-label="Fermer"><svg viewBox="0 0 24 24"><path d="M6 6l12 12M18 6 6 18"/></svg></button></div>'
      + '<div class="tr"><div class="tb"><button data-a="tf">Famille</button><button data-a="tm">Meubles</button></div><div class="ls"></div></div><canvas></canvas>'
      + '<div class="qs"><div>Remettre la maison comme au début ?<br><button class="y" data-a="yes">Oui</button><button data-a="no">Non</button></div></div>';
    document.body.appendChild(d);
    const $ = q => d.querySelector(q), cv = $('canvas'), g = cv.getContext('2d');
    img('maison'); FK.forEach(k => { img(k + '_d'); img(k + '_a'); img(k + '_p'); img(k + '_q'); }); MK.forEach(img);
    const clean = L => { if (!Array.isArray(L)) return null; const ids = {}; L = L.filter(i => i && (FIG[i.k] || FUR[i.k]) && isFinite(i.x) && isFinite(i.y) && i.id > 0 && !ids[i.id] && (ids[i.id] = 1)).map(i => ({ id: +i.id, k: i.k, x: +i.x, y: +i.y, s: [0, 1, 2, 3, 4, 5].includes(i.s) ? i.s : 0, on: i.on ? 1 : 0, p: +i.p || 0, q: +i.q || 0 })); L.forEach(i => { const f = i.p && L.find(j => j.id === i.p); if (i.p && !(f && FUR[f.k] && FUR[f.k][4] && FUR[f.k][4][i.q])) { i.p = 0; if (!i.y) { i.x = 400; i.y = 850; } } }); return L; };
    let sv = null; try { sv = o.load && o.load(); } catch (e) {}
    G = { L: clean(sv && sv.L) || START(), n: sv && sv.n ? 1 : 0, tab: 'f', cam: null, tg: null, room: -1, fx: [], t: 0, last: 0, raf: 0, P: null };
    const save = () => { try { o.save && o.save({ L: G.L.map(i => { const r = { id: i.id, k: i.k, x: Math.round(i.x), y: Math.round(i.y) }; if (i.s) r.s = i.s; if (i.on) r.on = 1; if (i.p) { r.p = i.p; r.q = i.q; } return r; }), n: G.n }); } catch (e) {} };
    const by = id => G.L.find(i => i.id === id), kids = m => G.L.filter(i => i.p === m.id);
    const sit = i => (i.s > 0 && i.s < 4) || (i.p && !SL(i)[2]), SL = i => FUR[by(i.p).k][4][i.q];
    const side = i => (i.s === 2 || i.s === 3) && sit(i) && !(i.p && SL(i)[2]);   // s : 0 debout, 1 assis de face, 2 tourné à droite, 3 tourné à gauche, 4 et 5 debout de profil (droite, gauche)
    const sideD = i => i.s > 3 && !i.p;
    const dim = i => { const f = FIG[i.k]; if (f) return side(i) ? [PRO[i.k][0] * f[4], PRO[i.k][1] * f[4]] : sideD(i) ? [PRD[i.k][0] * f[4], PRD[i.k][1] * f[4]] : sit(i) ? [f[2] * f[4], f[3] * f[4]] : [f[0] * f[4], f[1] * f[4]]; const m = FUR[i.k]; return [m[0] * m[2], m[1] * m[2]]; };
    const pos = i => { if (!i.p) return [i.x, i.y]; const m = by(i.p), D = dim(m), s = SL(i), h = dim(i)[1]; let y = m.y - D[1] * (1 - s[1]); if (s[2] === 'lit') y = m.y - D[1] * (1 - FUR[m.k][5]) + h * .42; if (s[2] === 'bain') y = m.y - D[1] * (1 - FUR[m.k][5]) + h * .38; return [m.x - D[0] / 2 + D[0] * s[0] + (side(i) ? m.k === 'canape' ? (i.q ? 1 : -1) * ((i.s === 2) === !i.q ? 26 : -8) : dim(i)[0] * (i.s === 2 ? .12 : -.12) * (i.k === 'chat' ? 0 : 1) - (m.k === 'cheval' ? 12 : 0) : 0), y]; };
    let vw = 0, vh = 0, q = 1, ST = [0, 0, 1, 1], land = false;
    function size() {
      vw = d.clientWidth; vh = d.clientHeight; q = Math.min(2, devicePixelRatio || 1); cv.width = Math.round(vw * q); cv.height = Math.round(vh * q); land = vw > vh * 1.05; d.classList.toggle('ls2', land);
      const tr = $('.tr').getBoundingClientRect(), b = $('.hd').getBoundingClientRect().bottom + 6; $('.hd').style.right = land ? (vw - tr.left) + 'px' : ''; $('.hd').style.paddingRight = land ? '8px' : '';
      if (land) $('.tr').style.paddingTop = '10px'; else $('.tr').style.paddingTop = '';
      ST = land ? [6, b, tr.left - 12, vh - b - 4] : [4, b, vw - 8, tr.top - b - 4]; G.cam = G.tg = null; view(G.room);
    }
    function view(r) {   // -1 = toute la maison ; 0 à 5 = une pièce en grand
      G.room = r; let b = [0, 0, W, H]; if (r >= 0) { const R = ROOMS[r % 2], f = r >> 1; b = [R[0] - 30, f ? CEIL[f] - 14 : 330, R[1] - R[0] + 60, FLOORS[f][1] + 40 - (f ? CEIL[f] - 14 : 330)]; }
      const s = Math.min(ST[2] / b[2], ST[3] / b[3]); G.tg = [b[0] + b[2] / 2, b[1] + b[3] / 2, s]; if (!G.cam) G.cam = G.tg.slice(); $('[data-a=all]').style.display = r < 0 ? 'none' : '';
      $('.ti').textContent = r < 0 ? 'La maison de poupées' : ['Chambre des enfants', 'Chambre des parents', 'Salle de bain', 'Salle de jeux', 'Cuisine', 'Salon'][r];
    }
    const w2 = (x, y) => { const c = G.cam; return [(x - ST[0] - ST[2] / 2) / c[2] + c[0], (y - ST[1] - ST[3] / 2) / c[2] + c[1]]; };
    const inTray = (x, y) => { const r = $('.tr').getBoundingClientRect(); return x >= r.left && y >= r.top; };
    const roomAt = (x, y) => (y < 880 ? 0 : y < 1372 ? 2 : 4) + (x < 725 ? 0 : 1);
    function tray() {
      d.querySelectorAll('.tb button').forEach(b => b.classList.toggle('on', b.dataset.a === (G.tab === 'f' ? 'tf' : 'tm')));
      const K = G.tab === 'f' ? FK.filter(k => !G.L.some(i => i.k === k)) : MK.filter(k => G.L.filter(i => i.k === k).length < FUR[k][3]);
      const l = $('.ls'), s = [l.scrollLeft, l.scrollTop];
      l.innerHTML = K.map(k => '<button class="it" data-k="' + k + '"><img draggable="false" alt="" src="' + A + k + (FIG[k] ? '_d' : '') + '.webp' + V + '"><span>' + NOM[k] + '</span></button>').join('') || '<p>' + (G.tab === 'f' ? 'Toute la famille est dans la maison !<br>Glisse quelqu\'un ici pour le ranger.' : 'Tous les meubles sont dans la maison !') + '</p>';
      l.scrollLeft = s[0]; l.scrollTop = s[1];
    }
    const pop = (x, y, t, n = 1, c) => { for (let i = 0; i < n; i++) G.fx.push({ x: x + (Math.random() - .5) * (n > 1 ? 90 : 10), y, t: -i * .07, e: t, c, vx: (Math.random() - .5) * 50 }); };
    const order = () => G.L.filter(i => !i.p && i !== (G.P && G.P.i)).sort((a, b) => a.y - b.y || a.id - b.id);
    function hit(x, y) {
      const L = order(), all = []; L.forEach(i => { all.push(i); if (FUR[i.k]) kids(i).forEach(c => { if (c !== (G.P && G.P.i)) all.push(c); }); });
      const pad = Math.min(16, 9 / G.cam[2]); let fu = null, best = null, bd = 1e9;
      for (let n = all.length - 1; n >= 0; n--) { const i = all[n], P = pos(i), D = dim(i), f = FIG[i.k], p = f ? pad : 0; let bot = P[1]; if (i.p && SL(i)[2]) { const m = by(i.p); bot = m.y - dim(m)[1] * (1 - FUR[m.k][5]); }
        if (Math.abs(x - P[0]) > D[0] / 2 + p || y > bot + p || y < P[1] - D[1] - p) continue;
        if (f) { const e = Math.abs(x - P[0]) / D[0] + (all.length - n) * .02; if (e < bd) { bd = e; best = i; } } else if (!fu) fu = i; }
      return best || fu;
    }
    function place(i, anim) {   // on lâche : une place libre toute proche, sinon le sol de la pièce
      const D = dim(i), f = FIG[i.k];
      if (f) { let b = null, bd = 1; G.L.forEach(m => { const M = FUR[m.k]; if (!M || !M[4]) return; M[4].forEach((s, n) => { if (G.L.some(j => j !== i && j.p === m.id && j.q === n)) return; const E = dim(m), sx = m.x - E[0] / 2 + E[0] * s[0], sy = m.y - E[1] * (1 - s[1]), dx = Math.abs(i.x - sx) / (s[2] === 'bain' ? 130 : 78), dy = Math.abs(i.y - 12 - sy) / 105, e = Math.max(dx, dy); if (e < bd) { bd = e; b = [m, n, s]; } }); });
        if (b) { i.p = b[0].id; i.q = b[1]; i.s = b[0].k === 'cheval' ? 3 : i.s > 3 ? i.s - 2 : i.s === 2 || i.s === 3 ? i.s : 0; i.sq = 1; if (b[2][2] === 'bain') { sfx('splash'); pop(i.x, i.y - 90, '', 6, '#ffffffd0'); } else sfx('pick'); return; } }
      const cx = Math.max(60, Math.min(1390, i.x)), r = roomAt(cx, i.y - Math.min(D[1] / 2, 80)), R = ROOMS[r % 2], F = FLOORS[r >> 1], hw = Math.min(D[0] / 2, (R[1] - R[0]) / 2) - 6;
      i.x = Math.max(R[0] + hw, Math.min(R[1] - hw, cx)); const y = i.y < F[0] ? F[0] + (F[1] - F[0]) * (f ? .7 : .12) : Math.min(F[1], i.y); i.fy = anim ? Math.min(0, i.y - y) : 0; i.v = 0; i.y = y; i.sq = 1; if (!i.fy) blip(f ? 420 : 210, .09, 'triangle', .1);
    }
    function tap(i) {
      const P = pos(i), D = dim(i), top = P[1] - D[1]; i.sq = 1;
      if (FIG[i.k]) { if (i.p) { const z = SL(i)[2]; pop(P[0], top, z === 'lit' ? '💤' : z === 'bain' ? '🫧' : '❤️'); if (!z) i.s = i.s === 2 ? 3 : i.s === 3 ? 0 : 2; } else { i.s = [4, 2, 3, 0, 5, 1][i.s || 0]; pop(P[0], top, '❤️'); }
        if (i.k === 'chat') { blip(720, .16, 'sine', .1, 0, 260); blip(900, .22, 'sine', .08, .14, -380); } else sfx('hop'); save(); return; }
      switch (i.k) {
        case 'chevet': case 'tele': case 'four': i.on = i.on ? 0 : 1; blip(i.on ? 740 : 440, .08, 'square', .05); if (i.on && i.k === 'four') pop(P[0], top, '🍲'); if (i.on && i.k === 'tele') [523, 659, 784].forEach((f, n) => blip(f, .12, 'triangle', .07, n * .1)); save(); break;
        case 'bain': pop(P[0], top + 40, '', 9, '#ffffffd0'); sfx('splash'); break;
        case 'lavabo': case 'evier': pop(P[0], top + (i.k === 'evier' ? 40 : 130), '💧', 3); sfx('splash'); break;
        case 'wc': blip(420, .7, 'sawtooth', .05, 0, -330); pop(P[0], top + 70, '💧', 3); break;
        case 'frigo': pop(P[0], top + 40, ['🍎', '🥛', '🧀', '🍓', '🥕'][Math.random() * 5 | 0]); sfx('pick'); break;
        case 'table': pop(P[0], top, ['🍰', '🥞', '🍝', '🫖', '🥗'][Math.random() * 5 | 0]); sfx('pick'); break;
        case 'livres': pop(P[0], top + 30, '📖'); sfx('pick'); break;
        case 'coffre': pop(P[0], top + 20, ['🧸', '🪀', '⚽', '🪁', '🎈'][Math.random() * 5 | 0], 1); pop(P[0], top + 20, '✨', 3); sfx('catchb'); break;
        case 'armoire': pop(P[0], top + 60, ['👗', '👕', '🧦', '👒'][Math.random() * 4 | 0]); sfx('pick'); break;
        case 'plante': pop(P[0], top + 20, '🦋'); sfx('pick'); break;
        case 'cheval': i.rk = 1.6; blip(330, .14, 'triangle', .09); blip(440, .14, 'triangle', .09, .16); blip(330, .14, 'triangle', .09, .32); break;
        default: sfx('hop');
      }
    }
    const act = a => { if (a === 'close') return close(); sfx('talk'); if (a === 'tf' || a === 'tm') { G.tab = a[1]; $('.ls').scrollLeft = $('.ls').scrollTop = 0; tray(); } else if (a === 'all') view(-1); else if (a === 'night') { G.n = G.n ? 0 : 1; $('[data-a=night]').classList.toggle('on', !!G.n); save(); } else if (a === 'reset') $('.qs').style.display = 'grid'; else if (a === 'no') $('.qs').style.display = 'none'; else if (a === 'yes') { $('.qs').style.display = 'none'; G.L = START(); G.fx = []; G.n = 0; $('[data-a=night]').classList.remove('on'); view(-1); tray(); save(); sfx('star'); } };
    function close() { if (!G) return; if (G.P && G.P.i) end(false); save(); cancelAnimationFrame(G.raf); removeEventListener('keydown', key, true); removeEventListener('resize', size); G = null; d.remove(); o.onClose && o.onClose(); }
    const key = e => { if (e.key === 'Escape') { e.preventDefault(); close(); } else if (e.key === 'Enter' || e.key === ' ' || e.key.startsWith('Arrow')) e.preventDefault(); e.stopPropagation(); };
    const lift = (i, x, y) => { const P = pos(i), w = w2(x, y); if (i.p) i.s = 0; i.p = 0; i.x = P[0]; i.y = P[1]; i.fy = 0; G.P.i = i; G.P.o = [P[0] - w[0], P[1] - w[1]]; sfx('pick'); };
    function end(cancel) {
      const P = G.P; if (!P) return; G.P = null; if (P.b) P.b.classList.remove('tp'); const i = P.i;
      if (i) { if (!cancel && inTray(P.x, P.y)) { kids(i).forEach(c => { const p = pos(c); c.p = 0; c.x = p[0]; c.y = i.y; place(c, true); }); G.L = G.L.filter(j => j !== i); G.tab = FIG[i.k] ? 'f' : 'm'; blip(520, .16, 'sine', .08, 0, -240); } else place(i, true); tray(); save(); return; }
      if (cancel || P.mv) return;
      if (P.b && P.b.dataset.a) return act(P.b.dataset.a);
      if (P.k) { const w = G.room >= 0 ? G.room : FIG[P.k] ? 5 : 4, R = ROOMS[w % 2], n = add(P.k); n.x = (R[0] + R[1]) / 2 + (Math.random() - .5) * 260; n.y = FLOORS[w >> 1][1] - 60 - 90; place(n, true); tray(); save(); return; }   // un simple toucher : il arrive dans la pièce
      if (P.h) return tap(P.h);
      if (P.st) { const w = w2(P.x, P.y); if (G.room >= 0) view(-1); else if (w[0] > 90 && w[0] < 1360 && w[1] > 190 && w[1] < 1860) view(roomAt(w[0], w[1])); blip(560, .08, 'sine', .06); }
    }
    const add = k => { const i = { id: G.L.reduce((m, j) => Math.max(m, j.id), 0) + 1, k, x: 0, y: 0, p: 0, q: 0, s: 0, on: 0 }; G.L.push(i); return i; };
    d.addEventListener('pointerdown', e => {
      e.preventDefault(); if (G.P) return; const t = e.target, b = t.closest && t.closest('button'), P = G.P = { id: e.pointerId, x: e.clientX, y: e.clientY, x0: e.clientX, y0: e.clientY, mv: 0 }; try { d.setPointerCapture(e.pointerId); } catch (_) {}
      if ($('.qs').style.display === 'grid') { if (b) { P.b = b; b.classList.add('tp'); } else P.mv = 1; return; }
      if (b) { P.b = b; b.classList.add('tp'); if (b.dataset.k) P.k = b.dataset.k; }
      if (inTray(P.x, P.y)) { P.tr = 1; const l = $('.ls'); P.s = [l.scrollLeft, l.scrollTop]; return; }
      if (b) return; P.st = 1; const w = w2(P.x, P.y); P.h = hit(w[0], w[1]);
    });
    d.addEventListener('pointermove', e => {
      const P = G && G.P; if (!P || e.pointerId !== P.id) return; P.x = e.clientX; P.y = e.clientY; const dx = P.x - P.x0, dy = P.y - P.y0;
      if (P.i) { if (P.tx == null) P.tx = P.x; if (FIG[P.i.k] && Math.abs(P.x - P.tx) > 14) { const R = P.x > P.tx, c = P.i.s; P.i.s = c === 2 || c === 3 || c === 1 ? (R ? 2 : 3) : (R ? 4 : 5); P.tx = P.x; } else if (Math.abs(P.x - P.tx) > 14) P.tx = P.x; return; }   // il se tourne dans le sens où on l'emmène
      if (Math.hypot(dx, dy) < (P.h ? 8 : 13)) return;
      if (P.k && !P.mv && Math.abs(land ? dx : dy) > Math.abs(land ? dy : dx) * .8 && (land ? dx < 0 : dy < 0)) { const n = add(P.k); if (P.b) P.b.classList.remove('tp'); P.i = n; P.o = [0, dim(n)[1] * .55]; sfx('pick'); return; }
      P.mv = 1; if (P.b) P.b.classList.remove('tp');
      if (P.tr && P.s) { const l = $('.ls'); if (land) l.scrollTop = P.s[1] - dy; else l.scrollLeft = P.s[0] - dx; return; }
      if (P.h) lift(P.h, P.x0, P.y0);
    });
    d.addEventListener('pointerup', e => { if (G && G.P && G.P.id === e.pointerId) { G.P.x = e.clientX; G.P.y = e.clientY; follow(0); end(false); } });
    d.addEventListener('pointercancel', e => { if (G && G.P && G.P.id === e.pointerId) end(true); });
    d.addEventListener('contextmenu', e => e.preventDefault()); d.addEventListener('wheel', e => { const l = $('.ls'); if (inTray(e.clientX, e.clientY)) { if (land) l.scrollTop += e.deltaY; else l.scrollLeft += e.deltaY + e.deltaX; } }, { passive: true });
    function follow(dt) {
      const P = G.P; if (!P || !P.i) return;
      if (G.room >= 0 && dt && !inTray(P.x, P.y)) { const m = 34, v = 620 * dt, c = G.tg; if (P.x < ST[0] + m) c[0] -= v; if (P.x > ST[0] + ST[2] - m) c[0] += v; if (P.y < ST[1] + m) c[1] -= v; if (P.y > ST[1] + ST[3] - m) c[1] += v; c[0] = Math.max(300, Math.min(1150, c[0])); c[1] = Math.max(560, Math.min(1640, c[1])); }   // près du bord : la vue glisse vers la pièce d'à côté
      const w = w2(P.x, P.y); P.i.x = w[0] + P.o[0]; P.i.y = w[1] + P.o[1];
    }
    function spr(i, clip) {
      const D = dim(i), P = pos(i), im = img(FIG[i.k] ? i.k + (side(i) ? '_p' : sideD(i) ? '_q' : sit(i) ? '_a' : '_d') : i.k); if (!ok(im)) return;
      const par = i.p ? by(i.p) : null, z = i.sq > 0 ? Math.sin(i.sq * Math.PI * 2) * .07 * i.sq : 0, held = G.P && G.P.i === i;
      let rot = i.rk > 0 ? Math.sin(i.rk * 11) * .1 * Math.min(1, i.rk) : 0, ox = P[0], oy = P[1] + (i.fy || 0); if (par && par.rk > 0) { const a = Math.sin(par.rk * 11) * .1 * Math.min(1, par.rk), h = par.y - P[1]; ox += Math.sin(a) * h; rot = a; } if (par) oy += par.fy || 0; if (held) rot = Math.sin(G.t * 7) * .035;
      g.save(); g.translate(ox, oy); if (rot) g.rotate(rot); g.scale(1 + z, 1 - z);
      if (clip != null) { g.beginPath(); g.rect(-D[0], -D[1] * (1 - clip), D[0] * 2, D[1]); g.clip(); }
      if (held) { g.shadowColor = 'rgba(60,30,10,.4)'; g.shadowBlur = 14 * q; g.shadowOffsetY = 9 * q; }
      const fl = FIG[i.k] && (side(i) || sideD(i)) && (i.s === 3 || i.s === 5) !== (i.k === 'chat'); if (fl) g.scale(-1, 1);
      g.drawImage(im, -D[0] / 2, -D[1], D[0], D[1]);
      if (clip == null && i.on) { const X = f => -D[0] / 2 + D[0] * f, Y = f => -D[1] + D[1] * f;
        if (i.k === 'tele') { const n = Math.floor(G.t / 2.4) % 3; g.save(); g.beginPath(); g.roundRect ? g.roundRect(X(.215), Y(.285), D[0] * .42, D[1] * .3, 10) : g.rect(X(.215), Y(.285), D[0] * .42, D[1] * .3); g.clip(); g.fillStyle = ['#8fd7f5', '#ffe0a0', '#b8e6a8'][n]; g.fillRect(X(.2), Y(.25), D[0] * .5, D[1] * .4); g.font = '34px Swa,sans-serif'; g.textAlign = 'center'; g.textBaseline = 'middle'; g.fillText(['⛵', '🦢', '🐢'][n], X(.24 + (G.t % 2.4) / 2.4 * .36), Y(.44) + Math.sin(G.t * 6) * 3); g.restore(); }
        if (i.k === 'four') { g.fillStyle = 'rgba(255,150,40,' + (.42 + Math.sin(G.t * 7) * .08) + ')'; g.fillRect(X(.15), Y(.52), D[0] * .67, D[1] * .2); } }
      g.restore();
    }
    const obj = i => { if (!FIG[i.k] && !(i.fy < -4) && !(G.P && G.P.i === i)) { const D = dim(i); g.fillStyle = 'rgba(70,35,10,.16)'; g.beginPath(); g.ellipse(i.x, i.y - 3, D[0] * .5, 9, 0, 0, 7); g.fill(); } else if (FIG[i.k] && !i.p && !(G.P && G.P.i === i)) { g.fillStyle = 'rgba(70,35,10,.2)'; g.beginPath(); g.ellipse(i.x, i.y - 3, dim(i)[0] * .36, 8, 0, 0, 7); g.fill(); }
      spr(i); const M = FUR[i.k]; if (!M || !M[4]) return; const K = kids(i).filter(c => c !== (G.P && G.P.i)); K.forEach(c => spr(c)); if (M[5] && K.length) spr(i, M[5]); };
    function frame(ts) {
      if (!G) return; G.raf = requestAnimationFrame(frame); const dt = Math.min(.05, (ts - (G.last || ts)) / 1000); G.last = ts; G.t += dt;
      const c = G.cam, e = 1 - Math.exp(-dt * 9); for (let n = 0; n < 3; n++) c[n] += (G.tg[n] - c[n]) * e; follow(dt);
      G.L.forEach(i => { if (i.fy < 0 && !(G.P && G.P.i === i)) { i.v = (i.v || 0) + 3600 * dt; i.fy += i.v * dt; if (i.fy >= 0) { i.fy = 0; i.v = 0; i.sq = 1; blip(FIG[i.k] ? 420 : 200, .09, 'triangle', .1); } } else if (i.sq > 0) i.sq = Math.max(0, i.sq - dt * 2.6); if (i.rk > 0) i.rk -= dt; });
      g.setTransform(1, 0, 0, 1, 0, 0); g.clearRect(0, 0, cv.width, cv.height); g.save(); g.beginPath(); g.rect(0, ST[1] * q - 4 * q, (land ? ST[0] + ST[2] + 4 : vw) * q, (ST[3] + 8) * q); g.clip();
      const k = c[2] * q; g.setTransform(k, 0, 0, k, (ST[0] + ST[2] / 2) * q - c[0] * k, (ST[1] + ST[3] / 2) * q - c[1] * k); g.imageSmoothingQuality = 'high';
      const m = img('maison'); if (ok(m)) g.drawImage(m, 0, 0, W, H);
      order().forEach(obj);
      if (G.n) { g.save(); g.fillStyle = 'rgba(22,24,84,.4)'; g.beginPath(); [[70, 480], [725, 88], [1380, 480], [1380, 1842], [70, 1842]].forEach((p, n) => n ? g.lineTo(p[0], p[1]) : g.moveTo(p[0], p[1])); g.fill(); g.restore(); }
      G.L.forEach(i => { if ((i.k !== 'chevet' && !(G.n && i.k === 'tele')) || !i.on) return; const D = dim(i), r = i.k === 'tele' ? 210 : 260, y = i.y + (i.fy || 0) - D[1] * (i.k === 'tele' ? .55 : .82), a = G.n ? .62 : .3, R = ROOMS[i.x < 725 ? 0 : 1], f = i.y < 880 ? 0 : i.y < 1372 ? 1 : 2; g.save(); g.beginPath(); g.rect(R[0], CEIL[f], R[1] - R[0], FLOORS[f][1] - CEIL[f]); g.clip(); g.globalCompositeOperation = 'lighter'; const L = g.createRadialGradient(i.x, y, 8, i.x, y, r); L.addColorStop(0, 'rgba(255,214,120,' + a + ')'); L.addColorStop(1, 'rgba(255,190,90,0)'); g.fillStyle = L; g.fillRect(i.x - r, y - r, r * 2, r * 2); g.restore(); });
      G.fx = G.fx.filter(f => { f.t += dt; if (f.t < 0) return true; if (f.t > 1.3) return false; const y = f.y - f.t * 75, x = f.x + f.vx * f.t; g.globalAlpha = Math.min(1, (1.3 - f.t) * 2); if (f.c) { g.fillStyle = f.c; g.strokeStyle = '#7db4d8'; g.lineWidth = 2; g.beginPath(); g.arc(x, y, 8 + (f.x % 7), 0, 7); g.fill(); g.stroke(); } else { g.font = Math.min(62, Math.max(46, 20 / G.cam[2])) + 'px Swa,sans-serif'; g.textAlign = 'center'; g.fillStyle = '#000'; g.fillText(f.e, x, y); } g.globalAlpha = 1; return true; });
      g.restore(); if (G.P && G.P.i) { g.setTransform(k, 0, 0, k, (ST[0] + ST[2] / 2) * q - c[0] * k, (ST[1] + ST[3] / 2) * q - c[1] * k); obj(G.P.i); }   // celui qu'on tient passe par-dessus tout, même le tiroir
    }
    G.api = { hit, pos, dim, scr: (x, y) => [(x - G.cam[0]) * G.cam[2] + ST[0] + ST[2] / 2, (y - G.cam[1]) * G.cam[2] + ST[1] + ST[3] / 2] }; window.__poupee = () => G;
    if (G.n) $('[data-a=night]').classList.add('on');
    addEventListener('keydown', key, true); addEventListener('resize', size); tray(); size(); G.raf = requestAnimationFrame(frame);
  };
})();
