// La Cygnette : la console portable (deux ailes de cygne et une couronne) et son jeu « La chasse aux perles », avec Sahel le fennec et Fleur la fille faon.
// On court, on saute, on plane en gardant le doigt appuyé. Personne ne perd : une bulle ramène le héros.
(function () {
  let clamp, audio, clearInput, setAnim, player, mini, save, blip, sfx;
  const VW = 640, VH = 360, SOL = 292, IMG = {}, TAU = Math.PI * 2;
  const im = (n, u) => IMG[n] || (IMG[n] = Object.assign(new Image(), { src: 'assets/' + u })), pret = i => i && i.complete && i.naturalWidth > 0;
  const D = { rocher: ['ile/f/rocher.webp', 46], hibiscus: ['ile/p/hibiscus.webp', 52], frangi: ['ile/p/frangipanier.webp', 58], corail: ['ile/f/corail.webp', 42], parasol: ['ile/d/parasol0.webp', 96], chateau: ['ile/d/chateau0.webp', 62], champi: ['ile/d/champi0.webp', 108], lanterne: ['ile/d/ltorche0.webp', 74], bambou: ['ile/d/bambou0.webp', 104], jarre: ['ile/d/jarre0.webp', 46], coq: ['ile/m/coquillage1.webp', 168], nuage: ['ile/m/nuage0.webp', 168], cygne: ['ile/m/cygne1.webp', 165], ananas: ['ile/m/ananas0.webp', 165], tente: ['ile/d/tente0.webp', 92],
    palmier: ['ile/cyg/z_palmier.webp', 165], cabane: ['ile/cyg/z_cabane.webp', 128], barque: ['ile/cyg/z_barque.webp', 60], phare: ['ile/cyg/z_phare.webp', 185], coquillages: ['ile/cyg/z_coquillages.webp', 46], panneau: ['ile/cyg/z_panneau.webp', 76], seau: ['ile/cyg/z_seau.webp', 50], fanions: ['ile/cyg/z_fanions.webp', 84], montgol: ['ile/cyg/z_montgol.webp', 120], chatnuage: ['ile/cyg/z_chatnuage.webp', 150], moulin: ['ile/cyg/z_moulin.webp', 165], arcciel: ['ile/cyg/z_arcciel.webp', 92], barbe: ['ile/cyg/z_barbe.webp', 135], cerfvolant: ['ile/cyg/z_cerfvolant.webp', 84], cloche: ['ile/cyg/z_cloche.webp', 92], escalier: ['ile/cyg/z_escalier.webp', 70], lampions: ['ile/cyg/z_lampions.webp', 100], arbrev: ['ile/cyg/z_arbrev.webp', 160], champil: ['ile/cyg/z_champil.webp', 84], tour: ['ile/cyg/z_tour.webp', 180], lune: ['ile/cyg/z_lune.webp', 104], pont: ['ile/cyg/z_pont.webp', 66], cristaux: ['ile/cyg/z_cristaux.webp', 76], bocal: ['ile/cyg/z_bocal.webp', 56] };   // la 2e ligne : les décors d'Annabelle
  const CY = ['sol0', 'sol1', 'sol2', 'planche', 'perle', 'etoile', 'etoile0', 'crabe', 'dodo', 'tortue', 'nuage', 'trampo', 'lampe', 'arche', 'cygne', 'sahel', 'fleur'], cy = n => im('cy_' + n, 'ile/cyg/' + n + '.webp');
  const HR = [{ nom: 'Sahel', f: 'sahel', co: [1, 2, 3, 6] }, { nom: 'Fleur', f: 'fleur', co: [4, 2, 3, 2] }], HC = 320;   // les deux héros : 12 dessins chacun (debout, 6 de course, élan, saut, vol plané, surprise, joie)
  // les allures : le héros court tout seul, plus ou moins vite ; la dernière laisse les flèches
  const VT = [{ nom: 'Doucement', i: 'tortue', v: .45, h: 74 }, { nom: 'Moyen', i: 'crabe', v: .75, h: 88 }, { nom: 'Rapide', i: 'cygne', v: 1.15, h: 96 }, { nom: 'Avec les flèches', i: 'bd', v: 1, h: 80 }], auto = () => G.v < 3;
  const deco = k => im(k, D[k][0]);
  /* les niveaux : on les pose de gauche à droite. sol(largeur, hauteur, objets) ; trou(largeur, objets). Un objet : [genre, x dans le morceau, hauteur au-dessus du sol, …] */
  const NIV = [
    { nom: 'La plage aux perles', fond: 'ile/cyg/midi.webp', mer: ['#3fb4d6', '#1d7fae'], L: [
      ['s', 520, 0, [['d', 60, 'hibiscus'], ['d', 330, 'palmier'], ['d', 190, 'panneau'], ['d', 130, 'seau'], ['p', 250, 40, 4], ['d', 430, 'parasol'], ['p', 400, 90, 3]]],
      ['s', 420, 0, [['b', 60, 70, 110], ['p', 75, 100, 4], ['e', 130, 92], ['c', 260, 120], ['d', 290, 'cabane'], ['d', 385, 'coquillages']]],
      ['t', 90, [['a', 45, 70, 5]]],
      ['s', 380, 0, [['d', 60, 'frangi'], ['b', 100, 75, 90], ['b', 220, 140, 90], ['p', 240, 170, 3], ['c', 200, 120], ['d', 325, 'barque']]],
      ['s', 300, 50, [['k', 50], ['p', 120, 40, 5], ['d', 240, 'champi']]],
      ['t', 230, [['n', 75, 20, 80], ['p', 82, 50, 3]]],
      ['s', 560, 0, [['d', 240, 'fanions'], ['d', 400, 'phare'], ['r', 90], ['e', 105, 190], ['p', 95, 120, 1], ['c', 300, 140], ['p', 230, 40, 6], ['d', 500, 'hibiscus']]],
      ['t', 100, [['a', 50, 70, 5]]],
      ['s', 300, 30, [['b', 80, 80, 100], ['b', 200, 150, 80], ['e', 240, 185], ['d', 60, 'palmier'], ['d', 262, 'chateau']]],
      ['s', 540, 0, [['p', 60, 40, 5], ['d', 200, 'coq'], ['f', 320]]]] },
    { nom: 'Les nuages du soir', fond: 'ile/cyg/soir.webp', mer: ['#a8506e', '#5e2c5c'], L: [
      ['s', 420, 0, [['d', 70, 'barbe'], ['d', 215, 'montgol', 90], ['p', 180, 40, 5], ['d', 345, 'ananas']]],
      ['t', 260, [['n', 85, 30, 80], ['n', 190, 70, 80, 1], ['p', 172, 105, 3]]],
      ['s', 340, 60, [['d', 255, 'moulin'], ['c', 160, 110], ['b', 90, 80, 90], ['e', 110, 115], ['d', 50, 'jarre']]],
      ['t', 240, [['u', 40, 160], ['a', 120, 90, 6]]],
      ['s', 420, 0, [['d', 340, 'barbe'], ['d', 95, 'cerfvolant', 175], ['k', 50], ['r', 150], ['b', 220, 170, 110], ['p', 240, 200, 4], ['c', 300, 160]]],
      ['t', 380, [['n', 80, 40, 80], ['n', 190, 90, 80, 1], ['n', 300, 50, 80], ['e', 190, 170], ['p', 285, 80, 3]]],
      ['s', 260, 40, [['d', 120, 'arcciel', 95], ['c', 120, 100], ['d', 215, 'cloche']]],
      ['s', 300, 100, [['d', 60, 'hibiscus'], ['p', 60, 40, 5], ['c', 170, 120], ['d', 235, 'barbe']]],
      ['t', 330, [['a', 60, 150, 5], ['u', 130, 150], ['p', 160, 60, 3]]],
      ['s', 590, 0, [['d', 175, 'escalier', 128], ['d', 290, 'chatnuage', 120], ['r', 70], ['e', 85, 205], ['d', 240, 'cloche'], ['p', 150, 40, 5], ['f', 370]]]] },
    { nom: 'La nuit des lanternes', fond: 'ile/cyg/nuit.webp', mer: ['#1f4f86', '#0d2350'], L: [
      ['s', 420, 0, [['d', 210, 'arbrev'], ['d', 51, 'lampions', 112], ['d', 95, 'lanterne'], ['d', 300, 'champil'], ['p', 170, 40, 5], ['c', 300, 130], ['d', 390, 'lanterne']]],
      ['t', 110, [['a', 55, 75, 5]]],
      ['s', 380, 0, [['b', 60, 70, 80], ['b', 170, 130, 80], ['b', 280, 190, 80], ['e', 300, 235], ['c', 200, 160], ['d', 335, 'cristaux']]],
      ['t', 300, [['u', 40, 200], ['n', 150, 90, 80, 1], ['p', 130, 125, 3]]],
      ['s', 330, 40, [['d', 270, 'tour'], ['k', 40], ['d', 110, 'bocal'], ['c', 200, 150], ['p', 130, 40, 5]]],
      ['s', 260, 110, [['d', 70, 'lune'], ['c', 130, 120], ['d', 220, 'lanterne'], ['p', 80, 90, 4]]],
      ['t', 420, [['a', 60, 160, 5], ['n', 150, 60, 80], ['n', 260, 110, 80, 1], ['e', 260, 200], ['n', 360, 50, 80]]],
      ['s', 420, 0, [['k', 40], ['r', 130], ['b', 200, 175, 100], ['p', 212, 205, 4], ['c', 290, 170], ['d', 255, 'pont'], ['d', 375, 'champil']]],
      ['t', 260, [['u', 40, 170], ['p', 110, 70, 3]]],
      ['s', 300, 60, [['d', 165, 'cristaux'], ['r', 60], ['e', 75, 150], ['c', 200, 130], ['d', 270, 'lanterne']]],
      ['s', 615, 0, [['d', 95, 'arbrev'], ['p', 60, 40, 6], ['d', 225, 'cygne'], ['d', 345, 'lanterne'], ['f', 395]]]] }];
  function batir(n) {
    const N = NIV[n], W = { n, N, sols: [], eaux: [], pl: [], per: [], et: [], cr: [], dec: [], tr: [], ck: [], fin: 0, w: 0 }; let x = 0;
    for (const [g, w, h, o] of N.L) { const y = SOL - (g === 's' ? h : 0); if (g === 's') { const a = W.sols[W.sols.length - 1]; if (a && a.y === y && a.x + a.w === x) a.w += w; else W.sols.push({ x, w, y }); } else W.eaux.push({ x, w });
      for (const q of (g === 's' ? o : h) || []) { const X = x + q[1]; switch (q[0]) {
        case 'd': W.dec.push({ x: X, y: y - (q[3] || 0), k: q[2], v: q[3] ? 1 : 0 }); break;   // un 4e nombre : il flotte, à cette hauteur
        case 'p': for (let i = 0; i < q[3]; i++) W.per.push({ x: X + i * 26, y: y - q[2] }); break;
        case 'a': for (let i = 0; i < q[3]; i++) { const u = i / (q[3] - 1) * 2 - 1; W.per.push({ x: X + u * 60, y: y - q[2] - 34 * (1 - u * u) }); } break;   // une arche de perles
        case 'e': W.et.push({ x: X, y: y - (q[2] || 60) - 14 }); break;
        case 'b': W.pl.push({ t: 'b', x: X, y: y - q[2], w: q[3] }); break;
        case 'n': W.pl.push({ t: 'n', x: X - q[3] / 2, y: y - q[2], w: q[3], y0: y - q[2], mv: q[4] ? 1 : 0, ph: X }); break;
        case 'u': W.pl.push({ t: 'u', x: X, y: SOL + 6, w: 74, x0: X, d: q[2] - 74, ph: 0 }); break;   // la tortue : elle porte le héros d'un bord à l'autre
        case 'c': W.cr.push({ x: X, y, x0: X - (q[2] || 100) / 2, x1: X + (q[2] || 100) / 2, d: -1, z: 0 }); break;
        case 'r': W.tr.push({ x: X, y, t: 9 }); break;
        case 'k': W.ck.push({ x: X, y, on: 0 }); break;
        case 'f': W.fin = { x: X, y }; } }
      x += w; }
    W.w = x; W.et.length > 3 && (W.et = W.et.slice(0, 3)); return W;
  }
  const sv = () => { const m = mini.cyg || (mini.cyg = { n: 0, st: [0, 0, 0], pe: 0, h: null, v: null }); return m; };
  let G = null;
  function ouvrir() {
    if (G || !window.cygKit) return; ({ clamp, audio, clearInput, setAnim, player, mini, save, blip, sfx } = cygKit()); try { audio(); } catch (e) { } try { clearInput(); setAnim('idle'); player.mvx = player.mvy = 0; } catch (e) { }
    const d = document.createElement('div'); d.id = 'cygOv'; d.innerHTML = '<style>#cygOv{position:fixed;inset:0;z-index:70;background:radial-gradient(circle at 50% 40%,#6b4a9e,#2c1a4c);touch-action:none;user-select:none;-webkit-user-select:none;-webkit-touch-callout:none;font-family:Swa,"Trebuchet MS",sans-serif;overflow:hidden}#cygOv>.cyI,#cygOv>canvas,#cygOv button{position:absolute}#cygOv>.cyI{pointer-events:none;max-width:none}#cygOv>canvas{border-radius:5px;background:#1b1036;box-shadow:inset 0 0 0 2px #000}#cygOv button{padding:0;border:0;background:none;touch-action:none;-webkit-tap-highlight-color:transparent}#cygOv button svg,#cygOv button img{width:100%;height:100%;display:block;pointer-events:none;filter:drop-shadow(0 3px 2px rgba(70,40,110,.45))}#cygOv .cyG,#cygOv .cyN,#cygOv.cyA .cyF,#cygOv.cyM .cyF,#cygOv.cyM [data-k=s]{display:none}#cygOv.cyA .cyG,#cygOv.cyM .cyN{display:block}#cygOv button::before{content:"";position:absolute;inset:-26px 0}#cygOv button[data-k=g]::before{left:-24px}#cygOv button[data-k=d]::before{right:-16px}#cygOv button[data-k=s]::before{inset:-20px}#cygOv button[data-k=x]::before,#cygOv button[data-k=p]::before{inset:-4px}#cygOv button.ap svg,#cygOv button.ap img{transform:translateY(3px) scale(.95);filter:none}</style>';
    const cv = document.createElement('canvas'); document.body.appendChild(d); G = { d, cv, g: cv.getContext('2d'), v: sv().v == null ? 0 : sv().v, ph: sv().h == null ? 'heros' : sv().v == null ? 'allure' : 'titre', t: 0, k: {}, he: sv().h || 0, sel: Math.min(sv().n, 2), fx: [], raf: 0, lt: performance.now() };
    window.__cyg = true; NIV.forEach(n => im(n.fond, n.fond)); Object.keys(D).forEach(deco); CY.forEach(cy); im('bulle', 'ile/f/b1.webp');
    placer(); addEventListener('resize', placer); addEventListener('keydown', kd, true); addEventListener('keyup', ku, true); addEventListener('blur', lache);
    G.raf = requestAnimationFrame(img);
  }
  function lache() { if (G) { G.k = {}; G.d.querySelectorAll('.ap').forEach(b => b.classList.remove('ap')); if (G.ph === 'jeu') G.ph = 'pause'; } }
  function fermer() { if (!G) return; cancelAnimationFrame(G.raf); removeEventListener('resize', placer); removeEventListener('keydown', kd, true); removeEventListener('keyup', ku, true); removeEventListener('blur', lache); G.d.remove(); G = null; window.__cyg = false; try { clearInput(); save(); } catch (e) { } }
  /* le dessin de la console, à la taille de l'écran */
  function placer() {
    const { d, cv } = G, R = G.R = innerHeight > innerWidth * 1.05 && (navigator.maxTouchPoints > 0 || matchMedia('(pointer:coarse)').matches);   // téléphone tenu debout : on couche la console, il n'y a plus qu'à tourner le téléphone
    const w = R ? innerHeight : innerWidth, h = R ? innerWidth : innerHeight, P = h > w * 1.05; d.style.cssText = R ? 'inset:auto;left:0;top:0;width:' + w + 'px;height:' + h + 'px;transform-origin:0 0;transform:translate(' + h + 'px,0) rotate(90deg)' : '';
    const m0 = document.createElement('i'); m0.style.cssText = 'position:absolute;visibility:hidden;padding-top:max(env(safe-area-inset-' + (R ? 'top' : 'left') + ',0px),env(safe-area-inset-' + (R ? 'bottom' : 'right') + ',0px))'; d.appendChild(m0); const enc = P ? 0 : parseFloat(getComputedStyle(m0).paddingTop) || 0; m0.remove();   // l'encoche
    let sx, sy, sw, sh, S = '', B;
    d.querySelectorAll(':scope>.cyI,:scope>button').forEach(e => e.remove()); cv.remove(); const pic = (n, x, y, l, a) => { S += '<img class="cyI" alt="" draggable="false" src="assets/ile/cyg/' + n + '.webp" style="left:' + x + 'px;top:' + y + 'px;width:' + l + 'px;height:' + a + 'px">'; };
    const CW = P ? 1354 : 1698, EX = P ? 126 : 298, CH = 798, EY = 76, EW = 1102, EH = 622;   // le corps dessiné et la place de l'écran dedans
    if (!P) {
      const k = Math.min((h - 10) / (CH + 96), (w - 100) / CW, 1.1), bw = CW * k, bh = CH * k, bx = (w - bw) / 2, by = (h - bh - 96 * k) / 2 + 96 * k, al = Math.min((bx + 46 * k) * 1.12, bh * .92), ah = al * 580 / 471, ay = by + bh * .47 - ah * .5;
      pic('aileg', bx + 6 * k - al, ay, al + 1, ah); pic('ailed', bx + bw - 6 * k - 1, ay, al + 1, ah); pic('corps', bx, by, bw, bh); pic('couronne', w / 2 - 98 * k, by - 96 * k, 196 * k, 120 * k); sx = bx + EX * k; sy = by + EY * k; sw = EW * k; sh = EH * k;
      const z = 262 * k, m = bx + 144 * k, u = Math.min(z * .425, 100), cy = by + bh * .37, v = Math.min(z * .74, 150); B = [['g', m - u * 1.01, cy - u / 2, u], ['d', m + u * .01, cy - u / 2, u], ['s', w - m - v / 2, cy - v / 2, v], ['x', w - 50 - enc, 6, 42], ['p', 8 + enc, 6, 42]];
    } else {
      const k = Math.min((w - 8) / CW, h * .46 / CH), bw = CW * k, bh = CH * k, bx = (w - bw) / 2, by = Math.max(74, h * .11) + 96 * k, y0 = by + bh - 14 * k, al = Math.min(w - 6, (h - y0 - 8) * 1045 / 904), ah = al * 904 / 1045;
      pic('ailes', (w - al) / 2, y0, al, ah); pic('corpsp', bx, by, bw, bh); pic('couronne', w / 2 - 98 * k, by - 96 * k, 196 * k, 120 * k); sx = bx + EX * k; sy = by + EY * k; sw = EW * k; sh = EH * k;
      const u = Math.min(w * .21, 92), v = u * 1.3, cy = y0 + ah * .36; B = [['g', w * .07, cy - u / 2, u], ['d', w * .07 + u * 1.08, cy - u / 2, u], ['s', w * .92 - v, cy - v / 2, v], ['x', w - 54, 12, 42], ['p', 12, 12, 42]];
    }
    d.insertAdjacentHTML('beforeend', S);
    cv.style.cssText = 'left:' + sx + 'px;top:' + sy + 'px;width:' + sw + 'px;height:' + sh + 'px'; const q = Math.min(2, sw * Math.min(2, devicePixelRatio || 1) / VW); cv.width = Math.round(VW * q); cv.height = Math.round(VH * q); G.q = cv.width / VW; d.appendChild(cv);
    const bi = n => '<img alt="" draggable="false" src="assets/ile/cyg/' + n + '.webp">', IC = { g: bi('bg'), d: bi('bd'), s: bi('bs'), x: bi('bx'), p: bi('bp') }, NM = { g: 'Gauche', d: 'Droite', s: 'Sauter', x: 'Éteindre la console', p: 'Pause' };
    { const g = B[0], q = B[1], v = B[2][3], c = (g[1] + q[1] + q[3]) / 2; B.unshift(['s', c - v / 2, g[2] + g[3] / 2 - v / 2, v]); B.s2 = 'cyG'; const e = v * .9, f = B[3], o = (v - e) / 2; B.push(['g', c - e / 2, B[0][2] + o, e, 1], ['d', f[1] + o, f[2] + o, e, 1]); }   // la même fleur sous l'autre pouce ; dans les menus, une grande flèche de chaque côté
    for (const [k, x, y, t, menu] of B) { const b = document.createElement('button'); b.dataset.k = k; b.setAttribute('aria-label', NM[k]); b.innerHTML = IC[k]; b.style.cssText = 'left:' + x + 'px;top:' + y + 'px;width:' + t + 'px;height:' + t + 'px'; if (/^[gd]$/.test(k)) b.classList.add(menu ? 'cyN' : 'cyF'); if (B.s2 && k === 's') { b.classList.add(B.s2); B.s2 = 0; } d.appendChild(b); }
    d.onpointerdown = e => { e.preventDefault(); e.stopPropagation(); try { audio(); } catch (er) { } const b = e.target.closest('button'); if (b) { const k = b.dataset.k; b.classList.add('ap'); G.pt = G.pt || {}; G.pt[e.pointerId] = b; if (b.setPointerCapture) try { b.setPointerCapture(e.pointerId); } catch (er) { } if (k === 'x') return; if (k === 'p') return pause(); touche(k, 1); } else if (e.target === cv && G.ph === 'jeu') { if (auto()) { const b = d.querySelector('[data-k=s]:not(.cyG)'); G.pt = G.pt || {}; G.pt[e.pointerId] = b; b.classList.add('ap'); touche('s', 1); } } else if (e.target === cv) { const r = cv.getBoundingClientRect(); G.R ? clic((e.clientY - r.top) / r.height * VW, (r.right - e.clientX) / r.width * VH) : clic((e.clientX - r.left) / r.width * VW, (e.clientY - r.top) / r.height * VH); } };
    d.onpointermove = e => { const b = G.pt && G.pt[e.pointerId]; if (!b || !'gd'.includes(b.dataset.k)) return; const t = [...d.querySelectorAll('button')].find(q => 'gd'.includes(q.dataset.k) && q !== b && (r => G.R ? e.clientY > r.top && e.clientY < r.bottom : e.clientX > r.left && e.clientX < r.right)(q.getBoundingClientRect())); if (t) { b.classList.remove('ap'); touche(b.dataset.k, 0); t.classList.add('ap'); G.pt[e.pointerId] = t; touche(t.dataset.k, 1); } };   // le pouce glisse de gauche à droite sans se lever
    d.onpointerup = d.onpointercancel = e => { const b = G && G.pt && G.pt[e.pointerId]; if (!b) return; delete G.pt[e.pointerId]; b.classList.remove('ap'); if (b.dataset.k === 'x') { if (e.type === 'pointerup') quitter(); } else touche(b.dataset.k, 0); }; d.oncontextmenu = e => e.preventDefault();
    ['click', 'touchstart', 'touchmove', 'touchend', 'mousedown'].forEach(n => { if (!d['_' + n]) { d['_' + n] = 1; d.addEventListener(n, e => { e.stopPropagation(); if (e.cancelable) e.preventDefault(); }, { passive: false }); } });
  }
  const KC = { ArrowLeft: 'g', KeyA: 'g', KeyQ: 'g', ArrowRight: 'd', KeyD: 'd', ArrowUp: 's', Space: 's', KeyW: 's', KeyZ: 's', Enter: 's', KeyE: 's' };
  function kd(e) { e.stopPropagation(); if (e.code === 'Escape') { e.preventDefault(); quitter(); return; } if (e.code === 'KeyP') { pause(); return; } const k = KC[e.code]; if (k) { e.preventDefault(); if (!e.repeat) touche(k, 1); } }
  function ku(e) { const k = KC[e.code]; if (k) { e.stopPropagation(); e.preventDefault(); touche(k, 0); } }
  function quitter() { if (G.ph === 'titre' || G.ph === 'heros' || sv().v == null) fermer(); else { G.ph = 'titre'; G.t = 0; G.k = {}; } }
  function pause() { if (G.ph === 'jeu') G.ph = 'pause'; else if (G.ph === 'pause') G.ph = 'jeu'; }
  function touche(k, v) {
    G.k[k] = v; if (!v) return; if (G.ph === 'pause') { G.ph = 'jeu'; return; }
    if (G.ph === 'jeu') { if (k === 's') G.my.tp = .14; return; }
    if (G.ph === 'allure') { if (k === 's') allure(G.v); else { const n = clamp(G.v + (k === 'd' ? 1 : -1), 0, 3); if (n !== G.v) { G.v = n; blip(520, .08, 'triangle', .07); } } return; }
    if (G.ph === 'heros') { if (k === 's') prendre(G.he); else if (G.he !== (k === 'd' ? 1 : 0)) { G.he = k === 'd' ? 1 : 0; blip(520, .08, 'triangle', .07); } return; }
    if (G.ph === 'titre') { if (k === 's') lancer(G.sel); else choisir(clamp(G.sel + (k === 'g' ? -1 : 1), 0, 2)); return; }
    if (G.ph === 'gagne' && G.t > 1.2 && k === 's') { G.ph = 'titre'; G.t = 0; choisir(Math.min(2, G.W.n + 1)); }
  }
  function choisir(i) { if (i > sv().n) { blip(220, .12, 'sine', .06); G.non = .4; return; } if (i !== G.sel) blip(520, .08, 'triangle', .07); G.sel = i; }
  function prendre(i) { G.he = i; sv().h = i; G.ph = sv().v == null ? 'allure' : 'titre'; G.t = 0; try { sfx.star(); save(); } catch (e) { } }
  function allure(i) { G.v = i; sv().v = i; G.ph = 'titre'; G.t = 0; try { sfx.star(); save(); } catch (e) { } }
  function clic(x, y) { if (G.ph === 'allure') { const i = [0, 1, 2, 3].find(i => Math.abs(x - 92 - i * 152) < 74 && y > 84 && y < 320); if (i != null) allure(i); return; } if (G.ph === 'titre' && x > VW - 104 && y < 104) { G.ph = 'allure'; G.t = 0; return; } if (G.ph === 'heros') { if (y > 84 && y < 320 && Math.abs(x - VW / 2) < 250) prendre(x > VW / 2 ? 1 : 0); return; } if (G.ph === 'titre' && x < 104 && y < 104) { G.ph = 'heros'; G.t = 0; return; } if (G.ph === 'pause') { G.ph = 'jeu'; return; } if (G.ph === 'gagne') { touche('s', 1); G.k.s = 0; return; } if (G.ph === 'titre') { const i = [0, 1, 2].find(i => Math.abs(x - (120 + i * 200)) < 92 && y > 130 && y < 290); if (i != null) { if (i > sv().n) return choisir(i); choisir(i); lancer(i); } else if (y > 295) lancer(G.sel); } }
  function lancer(n) { G.W = batir(n); G.ph = 'jeu'; G.t = 0; G.cx = 0; G.per = 0; G.fx = []; G.k = {}; G.my = { x: 60, y: SOL, vx: 0, vy: 0, f: 1, sol: 1, co: 0, tp: 0, an: 0, inv: 0, bu: 0, cur: 0 }; G.sauf = { x: 60, y: SOL }; G.nEt = 0; G.rate = G.ratx = 0; try { sfx.catchb(); } catch (e) { } }
  const puff = (x, y, n, c, v) => { for (let i = 0; i < n; i++) { const a = Math.random() * TAU, s = v * (.4 + Math.random() * .6); G.fx.push({ x, y, vx: Math.cos(a) * s, vy: Math.sin(a) * s - 40, t: 0, d: .4 + Math.random() * .4, c, r: 2 + Math.random() * 3 }); } };
  function pas(dt) {
    const W = G.W, p = G.my, k = G.k; p.inv = Math.max(0, p.inv - dt); p.tp -= dt; p.co -= dt;
    for (const q of W.pl) { const ox = q.x, oy = q.y; if (q.t === 'n') q.y = q.y0 + Math.sin(G.t * (q.mv ? 1.1 : 1.6) + q.ph) * (q.mv ? 26 : 4); if (q.t === 'u') { if (auto()) { const m = p.sur === q; if (m) q.x = Math.min(q.x0 + q.d, q.x + 95 * dt); else if (p.x < q.x0 - 30) q.x = q.x0; q.f = 1; } else { q.x = q.x0 + (1 - Math.cos(G.t * .8)) / 2 * q.d; q.f = Math.sin(G.t * .8) >= 0 ? 1 : -1; } } /* en course, la tortue attend le héros et le fait traverser */ q.dx = q.x - ox; q.dy = q.y - oy; }
    for (const c of W.cr) { if (c.z > 0) { c.z -= dt; continue; } c.x += c.d * 32 * dt; if (c.x < c.x0) { c.x = c.x0; c.d = 1; } if (c.x > c.x1) { c.x = c.x1; c.d = -1; } }
    for (const t of W.tr) t.t += dt;
    if (p.bu) {   // la bulle ramène le héros au dernier endroit sûr
      p.bu += dt; const u = Math.min(1, p.bu / 1.5), e = u * u * (3 - 2 * u), s = G.sauf; p.x = p.bx + (s.x - p.bx) * e; p.y = p.by + (s.y - p.by) * e - Math.sin(u * Math.PI) * 90; if (u >= 1) { p.bu = 0; p.vx = p.vy = 0; p.y = s.y; p.sol = 1; p.inv = 1; puff(p.x, p.y - 26, 12, '#d8f6ff', 90); blip(700, .12, 'sine', .07, 0, 300); } cam(dt); return;
    }
    if (p.cur > 0) p.cur -= dt; const dir = p.cur > 0 ? 0 : auto() ? (p.sur && p.sur.t === 'u' && p.sur.x < p.sur.x0 + p.sur.d - 1 ? 0 : 1) : (k.d ? 1 : 0) - (k.g ? 1 : 0), vis = dir * 165; p.vx += clamp(vis - p.vx, -900 * dt, 900 * dt); if (dir) p.f = dir; if (p.sur && p.sol) { p.x += p.sur.dx || 0; }
    if (p.tp > 0 && p.co > 0) { p.vy = -500; p.tp = p.co = 0; p.sol = 0; p.sur = null; p.haut = 1; blip(420, .16, 'sine', .07, 0, 260); puff(p.x, p.y, 5, '#fff', 40); }
    if (p.haut && p.vy < -200 && !k.s) { p.vy = -200; } if (p.vy >= 0) p.haut = 0; p.vy += 1250 * dt; p.pl = !p.sol && p.vy > 0 && k.s; if (p.pl) p.vy = Math.min(p.vy, 85); p.vy = Math.min(p.vy, 560);
    const ox = p.x, oy = p.y; p.x = clamp(p.x + p.vx * dt, 14, W.w - 14);
    for (const s of W.sols) if (p.y > s.y + 8 && p.x + 11 > s.x && p.x - 11 < s.x + s.w && p.y - 40 < 420) { if (ox <= s.x + 2) p.x = Math.min(p.x, s.x - 11); else if (ox >= s.x + s.w - 2) p.x = Math.max(p.x, s.x + s.w + 11); p.vx = 0; if (G.v === 0 && p.sol) { p.vy = -500; p.sol = 0; p.sur = null; p.haut = 0; blip(420, .16, 'sine', .07, 0, 260); } }   // le bord d'une marche ; en « Doucement » il la monte tout seul
    p.y += p.vy * dt; if (p.y < 74) { p.y = 74; p.vy = Math.max(0, p.vy); } let b = null; p.sol = 0;
    if (p.vy >= 0) { for (const s of W.sols) if (p.x + 9 > s.x && p.x - 9 < s.x + s.w && oy <= s.y + 9 && p.y >= s.y && (!b || s.y < b.y)) b = { y: s.y, s }; for (const q of W.pl) if (p.x + 9 > q.x && p.x - 9 < q.x + q.w && oy <= q.y + 7 + Math.abs(q.dy || 0) && p.y >= q.y - (p.sur === q ? 6 : 0) && (!b || q.y < b.y)) b = { y: q.y, q }; }
    if (b) { p.y = b.y; if (p.vy > 300) puff(p.x, p.y, 4, '#fff', 34); p.vy = 0; p.sol = 1; p.co = .1; p.sur = b.q || null; if (b.s && p.x > b.s.x + 26 && p.x < b.s.x + b.s.w - 26 && !W.cr.some(c => c.x0 - 30 < p.x && c.x1 + 30 > p.x && Math.abs(c.y - p.y) < 20)) G.sauf = { x: p.x, y: p.y }; } else p.sur = null;
    for (const t of W.tr) if (Math.abs(p.x - t.x) < 34 && p.vy >= 0 && oy <= t.y - 20 && p.y >= t.y - 30 || p.sol && Math.abs(p.x - t.x) < 24 && p.y === t.y) { p.y = t.y - 30; p.vy = -735; p.sol = 0; p.co = 0; p.haut = 0; t.t = 0; blip(300, .3, 'sine', .09, 0, 520); puff(t.x, t.y - 30, 8, '#ffe27a', 90); }
    p.an += Math.abs(p.vx) * dt;
    W.per = W.per.filter(q => { if (Math.abs(q.x - p.x) < 20 && q.y > p.y - 62 && q.y < p.y + 8) { G.per++; puff(q.x, q.y, 6, '#fff6d8', 70); blip(880 + (G.per % 8) * 60, .09, 'triangle', .07); return false; } return true; });
    W.et = W.et.filter(q => { if (Math.hypot(q.x - p.x, q.y - p.y + 28) < 34) { G.nEt++; puff(q.x, q.y, 18, '#ffd84a', 140); try { sfx.star(); } catch (e) { } return false; } return true; });
    for (const c of W.cr) { if (c.z > 0 || Math.abs(c.x - p.x) > 27 || p.y < c.y - 34 || p.y > c.y + 12) continue; if (p.vy > 40 && p.y < c.y - 5) { c.z = 5; p.vy = k.s ? -430 : -300; p.haut = 0; puff(c.x, c.y - 14, 10, '#ffd0a0', 90); blip(260, .14, 'triangle', .1, 0, 200); G.per += 2; } else if (!p.inv) { p.inv = 1.6; p.cur = .35; p.vx = (p.x < c.x ? -1 : 1) * 190; p.vy = -230; p.sol = 0; puff(p.x, p.y - 26, 8, '#fff', 90); blip(330, .18, 'triangle', .09, 0, -120); const n = G.v === 0 ? 0 : Math.min(3, G.per); G.per -= n; } }   // pincée : trois perles s'envolent, rien de plus
    for (const q of W.ck) if (!q.on && p.x > q.x - 8) { q.on = 1; puff(q.x, q.y - 60, 16, '#ffe9a0', 110); try { sfx.catchb(); } catch (e) { } }
    if (p.y > VH + 30) { p.bu = .01; p.bx = p.x; p.by = p.y; if (auto()) { const n = W.sols.find(o => o.x > p.x - 12); if (n) { G.rate = G.ratx === n.x ? G.rate + 1 : 1; G.ratx = n.x; if (G.rate > G.v) G.sauf = { x: n.x + 34, y: n.y }; } } /* la bulle passe le trou à sa place : tout de suite en « Doucement », puis après 1 ou 2 essais */ try { sfx.splash(); } catch (e) { } }
    if (W.fin && p.x > W.fin.x && p.sol) { G.ph = 'gagne'; G.t2 = G.t; G.t = 0; p.vx = 0; const m = sv(); m.n = Math.max(m.n, Math.min(2, W.n + 1)); m.st[W.n] = Math.max(m.st[W.n] || 0, G.nEt); m.pe += G.per; try { save(); sfx.chest(); } catch (e) { } }
    cam(dt);
  }
  function cam(dt) { const p = G.my, c = clamp(auto() ? p.x - VW * .3 : p.x - VW * .42 + p.f * 40, 0, G.W.w - VW); G.cx += (c - G.cx) * Math.min(1, dt * 4); }
  /* ---------- les dessins ---------- */
  const poser = (g, i, x, y, h, f, r) => { if (!pret(i)) return; const w = h * i.naturalWidth / i.naturalHeight; g.save(); g.translate(x, y); if (r) g.rotate(r); if (f < 0) g.scale(-1, 1); g.drawImage(i, -w / 2, -h, w, h); g.restore(); };
  const etoile = (g, x, y, r, plein, a) => { const i = cy(plein ? 'etoile' : 'etoile0'); if (!pret(i)) return; g.save(); g.translate(x, y); if (a) g.rotate(a); g.drawImage(i, -r * 1.12, -r * 1.12, r * 2.24, r * 2.17); g.restore(); };
  const perle = (g, x, y, r) => { const i = cy('perle'); if (pret(i)) g.drawImage(i, x - r, y - r, r * 2, r * 2); };
  const mot = (g, t, x, y, px, c, b, f) => { g.font = (f || '700 $px Swa,"Trebuchet MS",sans-serif').replace('$', px); g.textAlign = 'center'; g.textBaseline = 'middle'; g.lineJoin = 'round'; if (b) { g.strokeStyle = b; g.lineWidth = px * .26; g.strokeText(t, x, y); } g.fillStyle = c; g.fillText(t, x, y); };
  function fond(g, N, cx, t) {
    const i = im(N.fond, N.fond); if (pret(i)) { const h = 392, w = h * i.naturalWidth / i.naturalHeight; g.drawImage(i, -Math.min(w - VW, cx * .07), -6, w, h); } else { g.fillStyle = N.mer[0]; g.fillRect(0, 0, VW, VH); }
  }
  /* un bout d'île : le bloc dessiné, dont le milieu se répète ; gardé en image toute prête */
  const SOLG = [[461, 305, 226], [461, 305, 226], [462, 305, 226]], SK = .45;
  function morceau(g, n, s, sols) {
    const i = cy('sol' + n), q = G.q; if (!pret(i)) return; const av = sols.find(o => o.x + o.w === s.x), ap = sols.find(o => o.x === s.x + s.w), x0 = s.x - 9 - (av && av.y < s.y ? 24 : 0), x1 = s.x + s.w + 9 + (ap && ap.y < s.y ? 24 : 0);
    if (!s.im || s.q !== q) {
      const c = document.createElement('canvas'), k = SK * q, H = i.naturalHeight, [W0, a, l] = SOLG[n]; c.width = Math.ceil((x1 - x0) * q); c.height = Math.ceil(H * k); const f = c.getContext('2d'), fin = W0 - a, L = c.width, d = Math.round(a * k), e = Math.round(fin * k); if (L <= d + e) f.drawImage(i, 0, 0, W0, H, 0, 0, L, c.height); else { f.drawImage(i, 0, 0, a, H, 0, 0, d, c.height); const N = Math.max(1, Math.round((L - d - e) / (l * k))), p = (L - d - e) / N; for (let j = 0; j < N; j++) { const u = Math.round(d + j * p), v = Math.round(d + (j + 1) * p); f.drawImage(i, W0 + 4, 0, l, H, u, 0, v - u, c.height); } f.drawImage(i, a, 0, fin, H, L - e, 0, e, c.height); }
      s.im = c; s.q = q;
    }
    g.drawImage(s.im, x0, s.y - 56, s.im.width / q, s.im.height / q);
  }
  function planche(g, x, y, w) { const i = cy('planche'); if (pret(i)) { const l = w + 12, k = l / 555; g.drawImage(i, x - 6, y - 92 * k, l, 170 * k); } }
  function dessin(g, he, n, x, y, k, f, r) { const i = cy(HR[he].f); if (!pret(i)) return; g.save(); g.translate(x, y); if (r) g.rotate(r); if (f < 0) g.scale(-1, 1); g.drawImage(i, n % 4 * HC, (n >> 2) * HC, HC, HC, -HC / 2 * k, -304 * k, HC * k, HC * k); g.restore(); }
  function heros(g, p, t) {
    let n = 0, r = 0, dy = 0; if (G.ph === 'gagne') { n = 11; dy = -Math.abs(Math.sin(t * 5)) * 13; } else if (p.bu || p.cur > 0) n = 10; else if (!p.sol) { n = p.pl ? 9 : 8; r = p.pl ? Math.sin(t * 5) * .05 : clamp(p.vy / 2600, -.12, .16) * p.f; if (p.pl) dy = -10; } else if (Math.abs(p.vx) > 20) { const c = HR[G.he].co, a = p.an / 17; n = c[Math.floor(a) % c.length]; dy = -Math.abs(Math.sin(a * Math.PI / 2)) * 1.5; }
    dessin(g, G.he, n, p.x, p.y + 3 + dy, .27, p.f, r); if (p.bu && pret(im('bulle'))) g.drawImage(im('bulle'), p.x - 50, p.y - 86, 100, 96);
  }
  function monde(g, t) {
    const W = G.W, N = W.N, cx = G.cx, vu = (x, m) => x > cx - m && x < cx + VW + m; fond(g, N, cx, t);
    g.save(); g.translate(-cx, 0); const q = g.createLinearGradient(0, SOL + 10, 0, VH); q.addColorStop(0, N.mer[0]); q.addColorStop(1, N.mer[1]); g.fillStyle = q; g.beginPath(); g.moveTo(cx, VH); for (let x = 0; x <= VW + 16; x += 16) g.lineTo(cx + x, SOL + 20 + Math.sin((x + cx) / 26 + t * 1.6) * 3); g.lineTo(cx + VW + 16, VH); g.fill(); g.strokeStyle = 'rgba(255,255,255,.55)'; g.lineWidth = 2.5; g.beginPath(); for (let x = 0; x <= VW + 16; x += 16) g.lineTo(cx + x, SOL + 20 + Math.sin((x + cx) / 26 + t * 1.6) * 3); g.stroke();
    for (const s of W.ordre || (W.ordre = [...W.sols].sort((a, b) => b.y - a.y))) if (s.x < cx + VW + 40 && s.x + s.w > cx - 40) morceau(g, W.n, s, W.sols);   // les plus bas d'abord
    for (const o of W.dec) if (vu(o.x, 120)) { if (o.k === 'lanterne') { const a = g.createRadialGradient(o.x, o.y - 62, 4, o.x, o.y - 62, 74); a.addColorStop(0, 'rgba(255,210,110,.55)'); a.addColorStop(1, 'rgba(255,210,110,0)'); g.fillStyle = a; g.fillRect(o.x - 80, o.y - 142, 160, 160); } poser(g, deco(o.k), o.x, o.y + 3 + (o.v && o.k !== 'lampions' ? Math.sin(t * .9 + o.x) * 3 : 0), D[o.k][1], 1); }
    for (const c of W.ck) if (vu(c.x, 80)) { if (c.on) { const a = g.createRadialGradient(c.x + 14, c.y - 64, 3, c.x + 14, c.y - 64, 50); a.addColorStop(0, 'rgba(255,225,120,.8)'); a.addColorStop(1, 'rgba(255,225,120,0)'); g.fillStyle = a; g.fillRect(c.x - 40, c.y - 116, 110, 106); } poser(g, cy('lampe'), c.x, c.y + 4, 106, 1); }
    if (W.fin && vu(W.fin.x, 200)) { poser(g, cy('arche'), W.fin.x + 12, W.fin.y + 6, 134, 1); poser(g, cy('cygne'), W.fin.x + 124, W.fin.y + 7 + Math.sin(t * 2) * .8, 72, -1); }
    for (const s of W.tr) if (vu(s.x, 80)) { const u = s.t < .35 ? Math.sin(s.t / .35 * Math.PI) : 0, i = cy('trampo'); if (pret(i)) { const w = 86, h = w * i.naturalHeight / i.naturalWidth; g.drawImage(i, s.x - w / 2, s.y + 8 - h * (1 - u * .25), w, h * (1 - u * .25)); } }
    
    for (const o of W.pl) if (o.x < cx + VW + 40 && o.x + o.w > cx - 40) { if (o.t === 'b') planche(g, o.x, o.y, o.w); else if (o.t === 'n') { const i = cy('nuage'); if (pret(i)) g.drawImage(i, o.x - 18, o.y - 9, o.w + 36, (o.w + 36) * .497); } else { const i = cy('tortue'); if (pret(i)) { g.save(); g.translate(o.x + o.w / 2, o.y); g.scale(o.f > 0 ? 1 : -1, 1); g.rotate(Math.sin(t * 2) * .02); g.drawImage(i, -78, -5, 172, 93); g.restore(); } } }
    for (const o of W.per) if (vu(o.x, 20)) perle(g, o.x, o.y + Math.sin(t * 3 + o.x / 40) * 2.5, 8); for (const o of W.et) if (vu(o.x, 30)) { const a = g.createRadialGradient(o.x, o.y, 3, o.x, o.y, 32); a.addColorStop(0, 'rgba(255,235,140,.8)'); a.addColorStop(1, 'rgba(255,235,140,0)'); g.fillStyle = a; g.fillRect(o.x - 32, o.y - 32, 64, 64); etoile(g, o.x, o.y + Math.sin(t * 2.4) * 3, 16, 1, Math.sin(t * 1.7) * .16); }
    for (const c of W.cr) if (vu(c.x, 50)) { if (c.z > 0) { g.save(); g.translate(c.x, c.y + 3); g.scale(1, c.z > 4.8 ? .6 : 1); poser(g, cy('dodo'), 0, 0, 40, 1); g.restore(); for (let j = 0; j < 3; j++) { const u = (t * .5 + j / 3) % 1; g.globalAlpha = Math.sin(u * Math.PI); mot(g, 'z', c.x + 12 + u * 16, c.y - 30 - u * 26, 12 + j * 3, '#fff', '#5b3a8a'); } g.globalAlpha = 1; } else poser(g, cy('crabe'), c.x, c.y + 4 - Math.abs(Math.sin(t * 9)) * 1.6, 44, c.d < 0 ? -1 : 1, Math.sin(t * 9) * .05); }
    heros(g, G.my, t); for (const f of G.fx) { g.globalAlpha = 1 - f.t / f.d; g.fillStyle = f.c; g.beginPath(); g.arc(f.x, f.y, f.r, 0, TAU); g.fill(); } g.globalAlpha = 1; g.restore();
  }
  const pan = (g, x, y, w, h, r) => { g.beginPath(); g.roundRect ? g.roundRect(x, y, w, h, r) : g.rect(x, y, w, h); g.fillStyle = 'rgba(255,250,240,.95)'; g.fill(); g.lineWidth = 3; g.strokeStyle = '#c9a35a'; g.stroke(); };
  function choix(g, t) {
    fond(g, NIV[0], 300 + t * 12, t); g.fillStyle = 'rgba(60,35,100,.22)'; g.fillRect(0, 0, VW, VH); mot(g, 'Choisis ton héros', VW / 2, 48, 42, '#fff8e6', '#5b2d91', '400 $px Pacifico,cursive');
    for (let i = 0; i < 2; i++) { const s = i === G.he, x = 200 + i * 240; pan(g, x - 104, 90, 208, 222, 20); if (s) { g.lineWidth = 5; g.strokeStyle = '#8a5ad0'; g.stroke(); } dessin(g, i, s ? 11 : 0, x + 6, 268 - (s ? Math.abs(Math.sin(t * 4)) * 8 : 0), .56, 1); mot(g, HR[i].nom, x, 291, 25, '#4b2a7a'); }
    mot(g, 'Touche ton préféré', VW / 2, 336, 20, '#fff8e6', '#5b2d91');
  }
  function vitesses(g, t) {
    fond(g, NIV[0], 300 + t * 12, t); g.fillStyle = 'rgba(60,35,100,.22)'; g.fillRect(0, 0, VW, VH); mot(g, 'Choisis ta vitesse', VW / 2, 48, 42, '#fff8e6', '#5b2d91', '400 $px Pacifico,cursive');
    for (let i = 0; i < 4; i++) { const q = VT[i], s = i === G.v, x = 92 + i * 152, I = cy(q.i); pan(g, x - 70, 96, 140, 196, 18); if (s) { g.lineWidth = 5; g.strokeStyle = '#8a5ad0'; g.stroke(); } if (pret(I)) { const h = Math.min(q.h, 124 * I.naturalHeight / I.naturalWidth); poser(g, I, x, 222 - (92 - h) / 2 - (s ? Math.abs(Math.sin(t * [1.6, 3, 5, 3][i])) * 7 : 0), h, 1); } mot(g, q.nom, x, 258, i > 2 ? 15.5 : 20, '#4b2a7a'); }
    mot(g, G.v < 3 ? 'Il court tout seul : touche la fleur pour sauter' : 'Tu avances et tu recules avec les flèches', VW / 2, 326, 19, '#fff8e6', '#5b2d91');
  }
  function titre(g, t) {
    fond(g, NIV[G.sel], 300 + t * 12, t); g.fillStyle = 'rgba(60,35,100,.22)'; g.fillRect(0, 0, VW, VH); g.save(); g.beginPath(); g.arc(54, 54, 40, 0, TAU); g.fillStyle = '#fffaf0'; g.fill(); g.lineWidth = 4; g.strokeStyle = '#c9a35a'; g.stroke(); g.clip(); dessin(g, G.he, 0, 52, 134, .44, 1); g.restore(); { g.beginPath(); g.arc(VW - 54, 54, 40, 0, TAU); g.fillStyle = '#fffaf0'; g.fill(); g.lineWidth = 4; g.strokeStyle = '#c9a35a'; g.stroke(); const I = cy(VT[G.v].i); if (pret(I)) { const h = Math.min(50, 60 * I.naturalHeight / I.naturalWidth); poser(g, I, VW - 54, 54 + h / 2, h, 1); } } mot(g, 'La chasse aux perles', VW / 2, 56, 41, '#fff8e6', '#5b2d91', '400 $px Pacifico,cursive'); const m = sv();
    for (let i = 0; i < 3; i++) { const o = i > m.n, s = i === G.sel, x = 120 + i * 200 + (G.non > 0 && i === m.n + 1 ? Math.sin(G.non * 50) * 4 : 0), y = s ? 126 + Math.sin(t * 3) * 2.5 : 130; pan(g, x - 90, y, 180, 158, 18); if (s) { g.lineWidth = 5; g.strokeStyle = '#8a5ad0'; g.stroke(); }
      g.save(); g.beginPath(); g.roundRect ? g.roundRect(x - 80, y + 10, 160, 80, 12) : g.rect(x - 80, y + 10, 160, 80); g.clip(); const f = im(NIV[i].fond); if (pret(f)) g.drawImage(f, 120, 60, 1000, 500, x - 80, y + 10, 160, 80); poser(g, deco(['coq', 'nuage', 'cygne'][i]), x, y + 94, 66, 1); if (o) { g.fillStyle = 'rgba(50,30,80,.6)'; g.fillRect(x - 80, y + 10, 160, 80); g.strokeStyle = '#fff'; g.lineWidth = 5; g.beginPath(); g.arc(x, y + 44, 10, Math.PI, 0); g.stroke(); g.fillStyle = '#fff'; g.fillRect(x - 15, y + 44, 30, 24); } g.restore();
      mot(g, NIV[i].nom, x, y + 107, 14.5, o ? '#a596bd' : '#4b2a7a'); for (let j = 0; j < 3; j++) etoile(g, x - 32 + j * 32, y + 134, 12, j < (m.st[i] || 0)); }
    mot(g, 'Touche un monde pour jouer', VW / 2, 322, 21, '#fff8e6', '#5b2d91');
  }
  function hud(g, t) {
    pan(g, 12, 10, 92, 34, 17); perle(g, 32, 27, 10); mot(g, G.per, 70, 28, 20, '#4b2a7a'); pan(g, VW - 116, 10, 104, 34, 17); for (let j = 0; j < 3; j++) etoile(g, VW - 92 + j * 28, 27, 10.5, j < G.nEt);
    if (G.W.n === 0 && G.ph === 'jeu') { const p = G.my, tx = p.x < 330 ? 'La fleur rose te fait sauter !' : p.x > 1240 && p.x < 1560 ? 'Garde la fleur appuyée pour planer !' : p.x > 1840 && p.x < 2050 ? 'Saute sur le trampoline !' : 0; if (tx) mot(g, tx, VW / 2, 84, 21, '#fff8e6', '#5b2d91'); }
  }
  function img(now) {
    if (!G) return; G.raf = requestAnimationFrame(img); let dt = Math.min(.05, (now - G.lt) / 1000); G.lt = now; const { g } = G; if (document.hidden) return; G.non = Math.max(0, (G.non || 0) - dt);
    G.d.classList.toggle('cyM', G.ph === 'heros' || G.ph === 'allure' || G.ph === 'titre'); G.d.classList.toggle('cyA', auto() && (G.ph === 'jeu' || G.ph === 'pause' || G.ph === 'gagne')); if (G.ph !== 'pause') { const rt = dt; if (G.ph === 'jeu') dt *= VT[G.v].v; G.t += dt; if (G.ph === 'jeu') { G.ac = (G.ac || 0) + dt; while (G.ac > 1 / 120 && G.ph === 'jeu') { pas(1 / 120); G.ac -= 1 / 120; } } dt = rt; G.fx = G.fx.filter(p => { p.t += dt; p.x += p.vx * dt; p.y += p.vy * dt; p.vy += 260 * dt; return p.t < p.d; }); }
    g.setTransform(G.q, 0, 0, G.q, 0, 0); const t = G.t; if (G.ph === 'heros') { choix(g, t); return; } if (G.ph === 'allure') { vitesses(g, t); return; } if (G.ph === 'titre') { titre(g, t); return; }
    monde(g, G.ph === 'gagne' ? G.t2 + t : t); hud(g, t);
    if (G.ph === 'pause') { g.fillStyle = 'rgba(40,20,70,.5)'; g.fillRect(0, 0, VW, VH); mot(g, 'Pause', VW / 2, 150, 54, '#fff8e6', '#5b2d91', '400 $px Pacifico,cursive'); mot(g, 'Touche l\'écran pour continuer', VW / 2, 212, 21, '#fff8e6', '#5b2d91'); }
    if (G.ph === 'gagne') { if (Math.random() < .2 && t < 5) puff(G.cx + Math.random() * VW, 40 + Math.random() * 90, 7, ['#ffd84a', '#f7a6cf', '#b58af0', '#9be3ff'][Math.floor(Math.random() * 4)], 90); if (t > .7) { const u = Math.min(1, (t - .7) * 3); g.save(); g.translate(0, (1 - u) * -200); pan(g, 170, 62, 300, 128, 24); mot(g, 'Bravo ' + HR[G.he].nom + ' !', VW / 2, 92, 32, '#5b2d91', 0, '400 $px Pacifico,cursive'); for (let j = 0; j < 3; j++) etoile(g, VW / 2 - 52 + j * 52, 137, 20, j < G.nEt, j < G.nEt ? Math.sin(t * 2 + j) * .12 : 0); perle(g, VW / 2 - 22, 173, 8); mot(g, G.per, VW / 2 + 10, 174, 19, '#4b2a7a'); g.restore(); } if (t > 2) mot(g, 'Touche la fleur pour continuer', VW / 2, 340, 19, '#fff8e6', '#5b2d91'); }
  }
  window.cygIco = '<img alt="" draggable="false" src="assets/ile/cyg/icone.webp" style="width:100%;height:100%;object-fit:contain;display:block;pointer-events:none">';   // la petite console dans le sac
  window.cygOpen = ouvrir; window.__cygT = { get G() { return G; }, NIV, batir, touche, lancer, fermer, pas, img };
})();
