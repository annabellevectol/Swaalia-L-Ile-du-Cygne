// La Cygnette : la console portable de Myah (deux ailes de cygne et une couronne) et son jeu « Myah et les perles ».
// On court, on saute, on plane avec les ailes en gardant le doigt appuyé. Personne ne perd : une bulle ramène Myah.
(function () {
  let clamp, audio, clearInput, setAnim, player, mini, save, blip, sfx, myImg, myIdx, MY, GKS;
  const VW = 640, VH = 360, SOL = 292, IMG = {}, TAU = Math.PI * 2;
  const im = (n, u) => IMG[n] || (IMG[n] = Object.assign(new Image(), { src: 'assets/' + u })), pret = i => i && i.complete && i.naturalWidth > 0;
  const D = { rocher: ['ile/f/rocher.webp', 46], hibiscus: ['ile/p/hibiscus.webp', 52], frangi: ['ile/p/frangipanier.webp', 58], corail: ['ile/f/corail.webp', 42], parasol: ['ile/d/parasol0.webp', 96], chateau: ['ile/d/chateau0.webp', 62], champi: ['ile/d/champi0.webp', 108], lanterne: ['ile/d/ltorche0.webp', 74], bambou: ['ile/d/bambou0.webp', 104], jarre: ['ile/d/jarre0.webp', 46], coq: ['ile/m/coquillage1.webp', 168], nuage: ['ile/m/nuage0.webp', 168], cygne: ['ile/m/cygne1.webp', 165], ananas: ['ile/m/ananas0.webp', 165], tente: ['ile/d/tente0.webp', 92] };
  const deco = k => im(k, D[k][0]);
  /* les niveaux : on les pose de gauche à droite. sol(largeur, hauteur, objets) ; trou(largeur, objets). Un objet : [genre, x dans le morceau, hauteur au-dessus du sol, …] */
  const NIV = [
    { nom: 'La plage aux perles', fond: 'ile/voy_midi.jpg', mer: ['#3fb4d6', '#1d7fae'], herbe: ['#8fcf4a', '#5fa336'], terre: ['#f2d79c', '#d9ad68'], loin: '#7fcf9a', voile: null, L: [
      ['s', 520, 0, [['d', 60, 'hibiscus'], ['d', 130, 'chateau'], ['p', 250, 40, 4], ['d', 430, 'parasol'], ['p', 400, 90, 3]]],
      ['s', 420, 0, [['b', 60, 70, 110], ['p', 75, 100, 4], ['e', 130, 92], ['c', 260, 120], ['d', 370, 'rocher']]],
      ['t', 90, [['a', 45, 70, 5]]],
      ['s', 380, 0, [['d', 60, 'frangi'], ['b', 100, 75, 90], ['b', 220, 140, 90], ['p', 240, 170, 3], ['c', 200, 120], ['d', 340, 'corail']]],
      ['s', 300, 50, [['k', 50], ['p', 120, 40, 5], ['d', 240, 'champi']]],
      ['t', 230, [['n', 75, 20, 80], ['p', 82, 50, 3]]],
      ['s', 560, 0, [['r', 90], ['e', 105, 190], ['p', 95, 120, 1], ['c', 300, 140], ['p', 230, 40, 6], ['d', 500, 'hibiscus']]],
      ['t', 100, [['a', 50, 70, 5]]],
      ['s', 300, 30, [['b', 80, 80, 100], ['b', 200, 150, 80], ['e', 240, 185], ['d', 40, 'frangi']]],
      ['s', 460, 0, [['p', 60, 40, 5], ['d', 200, 'coq'], ['f', 320]]]] },
    { nom: 'Les nuages du soir', fond: 'ile/voy_coucher.jpg', mer: ['#a8506e', '#5e2c5c'], herbe: ['#d9a24a', '#a8703a'], terre: ['#f0b98a', '#b8745a'], loin: '#a0597c', voile: 'rgba(255,120,60,.10)', L: [
      ['s', 420, 0, [['d', 60, 'frangi'], ['p', 180, 40, 5], ['d', 350, 'ananas']]],
      ['t', 260, [['n', 85, 30, 80], ['n', 190, 70, 80, 1], ['p', 172, 105, 3]]],
      ['s', 340, 60, [['c', 160, 110], ['b', 90, 80, 90], ['e', 110, 115], ['d', 290, 'jarre']]],
      ['t', 240, [['u', 40, 160], ['a', 120, 90, 6]]],
      ['s', 420, 0, [['k', 50], ['r', 150], ['b', 220, 170, 110], ['p', 240, 200, 4], ['c', 300, 160], ['d', 380, 'bambou']]],
      ['t', 380, [['n', 80, 40, 80], ['n', 190, 90, 80, 1], ['n', 300, 50, 80], ['e', 190, 170], ['p', 285, 80, 3]]],
      ['s', 260, 40, [['c', 120, 100], ['d', 220, 'rocher']]],
      ['s', 300, 100, [['p', 60, 40, 5], ['c', 170, 120], ['d', 260, 'hibiscus']]],
      ['t', 330, [['a', 60, 150, 5], ['u', 130, 150], ['p', 160, 60, 3]]],
      ['s', 520, 0, [['r', 70], ['e', 85, 205], ['d', 240, 'nuage'], ['p', 150, 40, 5], ['f', 370]]]] },
    { nom: 'La nuit des lanternes', fond: 'ile/voy_nuit.jpg', mer: ['#1f4f86', '#0d2350'], herbe: ['#4f8f7a', '#2f6259'], terre: ['#7d7aa8', '#4a4878'], loin: '#1f3f6a', voile: 'rgba(20,24,80,.16)', L: [
      ['s', 420, 0, [['d', 70, 'lanterne'], ['p', 170, 40, 5], ['c', 300, 130], ['d', 390, 'lanterne']]],
      ['t', 110, [['a', 55, 75, 5]]],
      ['s', 380, 0, [['b', 60, 70, 80], ['b', 170, 130, 80], ['b', 280, 190, 80], ['e', 300, 235], ['c', 200, 160], ['d', 350, 'champi']]],
      ['t', 300, [['u', 40, 200], ['n', 150, 90, 80, 1], ['p', 130, 125, 3]]],
      ['s', 330, 40, [['k', 40], ['d', 90, 'lanterne'], ['c', 200, 150], ['p', 130, 40, 5]]],
      ['s', 260, 110, [['c', 130, 120], ['d', 220, 'lanterne'], ['p', 80, 90, 4]]],
      ['t', 420, [['a', 60, 160, 5], ['n', 150, 60, 80], ['n', 260, 110, 80, 1], ['e', 260, 200], ['n', 360, 50, 80]]],
      ['s', 420, 0, [['k', 40], ['r', 130], ['b', 200, 175, 100], ['p', 212, 205, 4], ['c', 290, 170], ['d', 390, 'bambou']]],
      ['t', 260, [['u', 40, 170], ['p', 110, 70, 3]]],
      ['s', 300, 60, [['r', 60], ['e', 75, 150], ['c', 200, 130], ['d', 270, 'lanterne']]],
      ['s', 540, 0, [['p', 60, 40, 6], ['d', 225, 'cygne'], ['d', 345, 'lanterne'], ['f', 395]]]] }];
  function batir(n) {
    const N = NIV[n], W = { n, N, sols: [], eaux: [], pl: [], per: [], et: [], cr: [], dec: [], tr: [], ck: [], fin: 0, w: 0 }; let x = 0;
    for (const [g, w, h, o] of N.L) { const y = SOL - (g === 's' ? h : 0); if (g === 's') { const a = W.sols[W.sols.length - 1]; if (a && a.y === y && a.x + a.w === x) a.w += w; else W.sols.push({ x, w, y }); } else W.eaux.push({ x, w });
      for (const q of (g === 's' ? o : h) || []) { const X = x + q[1]; switch (q[0]) {
        case 'd': W.dec.push({ x: X, y, k: q[2] }); break;
        case 'p': for (let i = 0; i < q[3]; i++) W.per.push({ x: X + i * 26, y: y - q[2] }); break;
        case 'a': for (let i = 0; i < q[3]; i++) { const u = i / (q[3] - 1) * 2 - 1; W.per.push({ x: X + u * 60, y: y - q[2] - 34 * (1 - u * u) }); } break;   // une arche de perles
        case 'e': W.et.push({ x: X, y: y - (q[2] || 60) - 14 }); break;
        case 'b': W.pl.push({ t: 'b', x: X, y: y - q[2], w: q[3] }); break;
        case 'n': W.pl.push({ t: 'n', x: X - q[3] / 2, y: y - q[2], w: q[3], y0: y - q[2], mv: q[4] ? 1 : 0, ph: X }); break;
        case 'u': W.pl.push({ t: 'u', x: X, y: SOL + 6, w: 74, x0: X, d: q[2] - 74, ph: 0 }); break;   // la tortue : elle porte Myah d'un bord à l'autre
        case 'c': W.cr.push({ x: X, y, x0: X - (q[2] || 100) / 2, x1: X + (q[2] || 100) / 2, d: -1, z: 0 }); break;
        case 'r': W.tr.push({ x: X, y, t: 9 }); break;
        case 'k': W.ck.push({ x: X, y, on: 0 }); break;
        case 'f': W.fin = { x: X, y }; } }
      x += w; }
    W.w = x; W.et.length > 3 && (W.et = W.et.slice(0, 3)); return W;
  }
  const sv = () => { const m = mini.cyg || (mini.cyg = { n: 0, st: [0, 0, 0], pe: 0 }); return m; };
  let G = null;
  function ouvrir() {
    if (G || !window.cygKit) return; ({ clamp, audio, clearInput, setAnim, player, mini, save, blip, sfx, myImg, myIdx, MY, GKS } = cygKit()); try { audio(); } catch (e) { } try { clearInput(); setAnim('idle'); player.mvx = player.mvy = 0; } catch (e) { }
    const d = document.createElement('div'); d.id = 'cygOv'; d.innerHTML = '<style>#cygOv{position:fixed;inset:0;z-index:70;background:radial-gradient(circle at 50% 40%,#6b4a9e,#2c1a4c);touch-action:none;user-select:none;-webkit-user-select:none;-webkit-touch-callout:none;font-family:Swa,"Trebuchet MS",sans-serif;overflow:hidden}#cygOv>svg,#cygOv>canvas,#cygOv button{position:absolute}#cygOv>canvas{border-radius:16px;background:#1b1036;box-shadow:inset 0 0 0 2px #000}#cygOv button{padding:0;border:0;background:none;touch-action:none;-webkit-tap-highlight-color:transparent}#cygOv button svg{width:100%;height:100%;display:block;pointer-events:none;filter:drop-shadow(0 3px 2px rgba(70,40,110,.45))}#cygOv button.ap svg{transform:translateY(3px) scale(.95);filter:none}</style>';
    const cv = document.createElement('canvas'); document.body.appendChild(d); G = { d, cv, g: cv.getContext('2d'), ph: 'titre', t: 0, k: {}, sel: Math.min(sv().n, 2), fx: [], raf: 0, lt: performance.now() };
    window.__cyg = true; NIV.forEach(n => im(n.fond, n.fond)); Object.keys(D).forEach(deco); im('n1', 'fete/nuage1.webp'); im('n2', 'fete/nuage2.webp'); im('trampo', 'ile/d/trampo0.webp'); im('arche', 'ile/d/arche0.webp'); im('lcygne', 'ile/d/lcygne0.webp'); im('tortue', 'spr/an_tortue.png'); im('crab0', 'spr/crab0.png'); im('crab1', 'spr/crab1.png'); im('bulle', 'ile/f/b1.webp');
    placer(); addEventListener('resize', placer); addEventListener('keydown', kd, true); addEventListener('keyup', ku, true); addEventListener('blur', lache);
    G.raf = requestAnimationFrame(img);
  }
  function lache() { if (G) { G.k = {}; G.d.querySelectorAll('.ap').forEach(b => b.classList.remove('ap')); if (G.ph === 'jeu') G.ph = 'pause'; } }
  function fermer() { if (!G) return; cancelAnimationFrame(G.raf); removeEventListener('resize', placer); removeEventListener('keydown', kd, true); removeEventListener('keyup', ku, true); removeEventListener('blur', lache); G.d.remove(); G = null; window.__cyg = false; try { clearInput(); save(); } catch (e) { } }
  /* le dessin de la console, à la taille de l'écran */
  function placer() {
    const w = innerWidth, h = innerHeight, P = h > w * 1.05, { d, cv } = G, cs = getComputedStyle(document.documentElement); let sx, sy, sw, sh, S = '', B;
    d.querySelectorAll(':scope>svg,:scope>button').forEach(e => e.remove()); cv.remove();
    const plume = (x, y, a, l, e) => '<g transform="translate(' + x + ' ' + y + ') rotate(' + a + ')"><path d="M0 0C' + l * .2 + ' ' + -e * .9 + ' ' + l * .62 + ' ' + -e * 1.15 + ' ' + l * .88 + ' ' + -e * .72 + 'C' + l * 1.05 + ' ' + -e * .4 + ' ' + l * 1.02 + ' ' + e * .42 + ' ' + l * .82 + ' ' + e * .62 + 'C' + l * .55 + ' ' + e * .8 + ' ' + l * .2 + ' ' + e * .6 + ' 0 0Z" fill="url(#cyP)" stroke="#8a6bb8" stroke-width="2.5" stroke-linejoin="round"/><path d="M' + l * .45 + ' ' + -e * .1 + 'Q' + l * .7 + ' ' + -e * .22 + ' ' + l * .88 + ' ' + -e * .06 + '" fill="none" stroke="#cdb6ec" stroke-width="2.2" stroke-linecap="round"/></g>', rond = (x, y, q) => '<circle cx="' + x + '" cy="' + y + '" r="' + q + '" fill="url(#cyC)" stroke="#8a6bb8" stroke-width="2.5"/>';
    if (!P) {
      const bord = clamp(w * .165, 96, 190); sw = Math.min(w - 2 * bord, (h - 58) * 16 / 9, 1100); sh = sw * 9 / 16; sx = (w - sw) / 2; sy = (h - sh) / 2 + 12; const cy = sy + sh * .52, A = Math.min(sx - 4, 230), R = Math.min(h * .5, A * 1.6);
      for (const m of [-1, 1]) { const X = m < 0 ? sx + 14 : sx + sw - 14; S += '<g transform="translate(' + X + ' ' + (cy + sh * .16) + ') scale(' + m + ' 1)">';   // une aile : de grandes plumes en haut, de plus petites en bas, puis une rangée de duvet
        const lg = (a, f) => { const r = a * Math.PI / 180; return Math.min((A + 8) / Math.max(.2, Math.cos(r)), (a < 0 ? R * 1.22 : R * .74) / Math.max(.25, Math.abs(Math.sin(r))), R * 1.3) * f; };
        for (const a of [58, 40, 22, 4, -14, -31, -47, -62]) S += plume(0, 0, a, lg(a, .97), Math.max(20, R * .15)); for (const a of [50, 27, 4, -19, -41, -60]) S += plume(0, 0, a, lg(a, .7), Math.max(20, R * .16)); S += '</g>'; }
      const u = Math.min(sx * .43, 82), L = sx / 2 - 2, Rr = w - sx / 2 + 2; B = [['g', L - u * 1.05, cy - u / 2, u], ['d', L + u * .05, cy - u / 2, u], ['s', Rr - u * .72, cy - u * .72, u * 1.44], ['x', w - 50, 6, 42], ['p', 8, 6, 42]];
    } else {
      sw = Math.min(w - 36, (h * .5) * 16 / 9); sh = sw * 9 / 16; sx = (w - sw) / 2; sy = Math.max(74, h * .16); const b = Math.min(h - sy - sh * .8 - 14, w * .82), cy = sy + sh + (b - sh * .2) * .44, Q = [];   // debout : les ailes se replient en éventail sous l'écran
      for (const a of [0, 15, 30, 45, 60, 75, 90]) for (const m of a === 90 ? [1] : [1, -1]) { const c = Math.cos(a * Math.PI / 180) / (w * .48), z = Math.sin(a * Math.PI / 180) / b; Q.push(plume(0, 0, m > 0 ? a : 180 - a, .97 / Math.sqrt(c * c + z * z), w * .17)); }
      S += '<g transform="translate(' + w / 2 + ' ' + (sy + sh * .8) + ')">' + Q.join('') + '</g>'; const u = Math.min(w * .19, 84); B = [['g', w * .11, cy - u / 2, u], ['d', w * .11 + u * 1.06, cy - u / 2, u], ['s', w * .89 - u * 1.36, cy - u * .68, u * 1.36], ['x', w - 54, 12, 42], ['p', 12, 12, 42]];
    }
    const cx = sx + sw / 2, m = 13; S += '<rect x="' + (sx - m) + '" y="' + (sy - m) + '" width="' + (sw + 2 * m) + '" height="' + (sh + 2 * m) + '" rx="28" fill="url(#cyC)" stroke="#8a6bb8" stroke-width="2.5"/><rect x="' + (sx - 5) + '" y="' + (sy - 5) + '" width="' + (sw + 10) + '" height="' + (sh + 10) + '" rx="20" fill="#3b2560" stroke="#d9b45a" stroke-width="3"/>'
      + '<g transform="translate(' + cx + ' ' + (sy - m + 3) + ') scale(.86)"><path d="M-34 0L-40 -24L-20 -12L0 -32L20 -12L40 -24L34 0Z" fill="url(#cyO)" stroke="#8a5a1c" stroke-width="2.5" stroke-linejoin="round"/><circle cx="-40" cy="-25" r="4.5" fill="#fff6ff" stroke="#8a5a1c" stroke-width="1.6"/><circle cx="40" cy="-25" r="4.5" fill="#fff6ff" stroke="#8a5a1c" stroke-width="1.6"/><circle cx="0" cy="-33" r="5.5" fill="#f7a6cf" stroke="#8a5a1c" stroke-width="1.6"/><ellipse cx="0" cy="-9" rx="5" ry="6" fill="#b58af0" stroke="#8a5a1c" stroke-width="1.4"/></g>';
    d.insertAdjacentHTML('beforeend', '<svg width="' + w + '" height="' + h + '"><defs><linearGradient id="cyP" x1="0" x2="1"><stop offset="0" stop-color="#dcc8f5"/><stop offset=".6" stop-color="#fbf7ff"/><stop offset="1" stop-color="#ffffff"/></linearGradient><linearGradient id="cyC" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fbf5ff"/><stop offset="1" stop-color="#d9c3f3"/></linearGradient><linearGradient id="cyO" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffe9a0"/><stop offset="1" stop-color="#e2ac3c"/></linearGradient></defs>' + S + '</svg>');
    cv.style.cssText = 'left:' + sx + 'px;top:' + sy + 'px;width:' + sw + 'px;height:' + sh + 'px'; const q = Math.min(2, sw * Math.min(2, devicePixelRatio || 1) / VW); cv.width = Math.round(VW * q); cv.height = Math.round(VH * q); G.q = cv.width / VW; d.appendChild(cv);
    const fl = '<svg viewBox="0 0 60 60"><circle cx="30" cy="30" r="27" fill="#a77fe0" stroke="#6b4a9e" stroke-width="3"/><ellipse cx="30" cy="19" rx="18" ry="9" fill="#fff" opacity=".28"/><path d="', IC = { g: fl + 'M36 16L20 30L36 44Z" fill="#fff" stroke="#fff" stroke-width="4" stroke-linejoin="round"/></svg>', d: fl + 'M24 16L40 30L24 44Z" fill="#fff" stroke="#fff" stroke-width="4" stroke-linejoin="round"/></svg>', s: '<svg viewBox="0 0 80 80">' + [0, 72, 144, 216, 288].map(a => '<ellipse cx="40" cy="20" rx="15" ry="18" fill="#f58bb4" stroke="#b34a78" stroke-width="2.5" transform="rotate(' + a + ' 40 40)"/>').join('') + '<circle cx="40" cy="40" r="17" fill="#fbb6d0"/><path d="M40 27L53 43H45V53H35V43H27Z" fill="#fff" stroke="#b34a78" stroke-width="2" stroke-linejoin="round"/></svg>', x: '<svg viewBox="0 0 60 60"><circle cx="30" cy="30" r="26" fill="#fffaf0" stroke="#d9b45a" stroke-width="4"/><path d="M20 20L40 40M40 20L20 40" stroke="#4b2a7a" stroke-width="6" stroke-linecap="round"/></svg>', p: '<svg viewBox="0 0 60 60"><circle cx="30" cy="30" r="26" fill="#fffaf0" stroke="#d9b45a" stroke-width="4"/><path d="M23 19V41M37 19V41" stroke="#4b2a7a" stroke-width="7" stroke-linecap="round"/></svg>' }, NM = { g: 'Gauche', d: 'Droite', s: 'Sauter', x: 'Éteindre la console', p: 'Pause' };
    for (const [k, x, y, t] of B) { const b = document.createElement('button'); b.dataset.k = k; b.setAttribute('aria-label', NM[k]); b.innerHTML = IC[k]; b.style.cssText = 'left:' + x + 'px;top:' + y + 'px;width:' + t + 'px;height:' + t + 'px'; d.appendChild(b); }
    d.onpointerdown = e => { e.preventDefault(); e.stopPropagation(); try { audio(); } catch (er) { } const b = e.target.closest('button'); if (b) { const k = b.dataset.k; b.classList.add('ap'); G.pt = G.pt || {}; G.pt[e.pointerId] = b; if (b.setPointerCapture) try { b.setPointerCapture(e.pointerId); } catch (er) { } if (k === 'x') return; if (k === 'p') return pause(); touche(k, 1); } else if (e.target === cv) { const r = cv.getBoundingClientRect(); clic((e.clientX - r.left) / r.width * VW, (e.clientY - r.top) / r.height * VH); } };
    d.onpointermove = e => { const b = G.pt && G.pt[e.pointerId]; if (!b || !'gd'.includes(b.dataset.k)) return; const t = [...d.querySelectorAll('button')].find(q => 'gd'.includes(q.dataset.k) && q !== b && (r => e.clientX > r.left && e.clientX < r.right)(q.getBoundingClientRect())); if (t) { b.classList.remove('ap'); touche(b.dataset.k, 0); t.classList.add('ap'); G.pt[e.pointerId] = t; touche(t.dataset.k, 1); } };   // le pouce glisse de gauche à droite sans se lever
    d.onpointerup = d.onpointercancel = e => { const b = G && G.pt && G.pt[e.pointerId]; if (!b) return; delete G.pt[e.pointerId]; b.classList.remove('ap'); if (b.dataset.k === 'x') { if (e.type === 'pointerup') quitter(); } else touche(b.dataset.k, 0); }; d.oncontextmenu = e => e.preventDefault();
    ['click', 'touchstart', 'touchmove', 'touchend', 'mousedown'].forEach(n => { if (!d['_' + n]) { d['_' + n] = 1; d.addEventListener(n, e => { e.stopPropagation(); if (e.cancelable) e.preventDefault(); }, { passive: false }); } });
  }
  const KC = { ArrowLeft: 'g', KeyA: 'g', KeyQ: 'g', ArrowRight: 'd', KeyD: 'd', ArrowUp: 's', Space: 's', KeyW: 's', KeyZ: 's', Enter: 's', KeyE: 's' };
  function kd(e) { e.stopPropagation(); if (e.code === 'Escape') { e.preventDefault(); quitter(); return; } if (e.code === 'KeyP') { pause(); return; } const k = KC[e.code]; if (k) { e.preventDefault(); if (!e.repeat) touche(k, 1); } }
  function ku(e) { const k = KC[e.code]; if (k) { e.stopPropagation(); e.preventDefault(); touche(k, 0); } }
  function quitter() { if (G.ph === 'titre') fermer(); else { G.ph = 'titre'; G.t = 0; G.k = {}; } }
  function pause() { if (G.ph === 'jeu') G.ph = 'pause'; else if (G.ph === 'pause') G.ph = 'jeu'; }
  function touche(k, v) {
    G.k[k] = v; if (!v) return; if (G.ph === 'pause') { G.ph = 'jeu'; return; }
    if (G.ph === 'jeu') { if (k === 's') G.my.tp = .14; return; }
    if (G.ph === 'titre') { if (k === 's') lancer(G.sel); else choisir(clamp(G.sel + (k === 'g' ? -1 : 1), 0, 2)); return; }
    if (G.ph === 'gagne' && G.t > 1.2 && k === 's') { G.ph = 'titre'; G.t = 0; choisir(Math.min(2, G.W.n + 1)); }
  }
  function choisir(i) { if (i > sv().n) { blip(220, .12, 'sine', .06); G.non = .4; return; } if (i !== G.sel) blip(520, .08, 'triangle', .07); G.sel = i; }
  function clic(x, y) { if (G.ph === 'pause') { G.ph = 'jeu'; return; } if (G.ph === 'gagne') { touche('s', 1); G.k.s = 0; return; } if (G.ph === 'titre') { const i = [0, 1, 2].find(i => Math.abs(x - (120 + i * 200)) < 92 && y > 130 && y < 290); if (i != null) { if (i > sv().n) return choisir(i); choisir(i); lancer(i); } else if (y > 295) lancer(G.sel); } }
  function lancer(n) { G.W = batir(n); G.ph = 'jeu'; G.t = 0; G.cx = 0; G.per = 0; G.fx = []; G.k = {}; G.my = { x: 60, y: SOL, vx: 0, vy: 0, f: 1, sol: 1, co: 0, tp: 0, an: 0, inv: 0, bu: 0, cur: 0 }; G.sauf = { x: 60, y: SOL }; G.nEt = 0; try { sfx.catchb(); } catch (e) { } }
  const puff = (x, y, n, c, v) => { for (let i = 0; i < n; i++) { const a = Math.random() * TAU, s = v * (.4 + Math.random() * .6); G.fx.push({ x, y, vx: Math.cos(a) * s, vy: Math.sin(a) * s - 40, t: 0, d: .4 + Math.random() * .4, c, r: 2 + Math.random() * 3 }); } };
  function pas(dt) {
    const W = G.W, p = G.my, k = G.k; p.inv = Math.max(0, p.inv - dt); p.tp -= dt; p.co -= dt;
    for (const q of W.pl) { const ox = q.x, oy = q.y; if (q.t === 'n') q.y = q.y0 + Math.sin(G.t * (q.mv ? 1.1 : 1.6) + q.ph) * (q.mv ? 26 : 4); if (q.t === 'u') { q.x = q.x0 + (1 - Math.cos(G.t * .8)) / 2 * q.d; q.f = Math.sin(G.t * .8) >= 0 ? 1 : -1; } q.dx = q.x - ox; q.dy = q.y - oy; }
    for (const c of W.cr) { if (c.z > 0) { c.z -= dt; continue; } c.x += c.d * 32 * dt; if (c.x < c.x0) { c.x = c.x0; c.d = 1; } if (c.x > c.x1) { c.x = c.x1; c.d = -1; } }
    for (const t of W.tr) t.t += dt;
    if (p.bu) {   // la bulle ramène Myah au dernier endroit sûr
      p.bu += dt; const u = Math.min(1, p.bu / 1.5), e = u * u * (3 - 2 * u), s = G.sauf; p.x = p.bx + (s.x - p.bx) * e; p.y = p.by + (s.y - p.by) * e - Math.sin(u * Math.PI) * 90; if (u >= 1) { p.bu = 0; p.vx = p.vy = 0; p.y = s.y; p.sol = 1; p.inv = 1; puff(p.x, p.y - 26, 12, '#d8f6ff', 90); blip(700, .12, 'sine', .07, 0, 300); } cam(dt); return;
    }
    if (p.cur > 0) p.cur -= dt; const dir = p.cur > 0 ? 0 : (k.d ? 1 : 0) - (k.g ? 1 : 0), vis = dir * 165; p.vx += clamp(vis - p.vx, -900 * dt, 900 * dt); if (dir) p.f = dir; if (p.sur && p.sol) { p.x += p.sur.dx || 0; }
    if (p.tp > 0 && p.co > 0) { p.vy = -500; p.tp = p.co = 0; p.sol = 0; p.sur = null; p.haut = 1; blip(420, .16, 'sine', .07, 0, 260); puff(p.x, p.y, 5, '#fff', 40); }
    if (p.haut && p.vy < -200 && !k.s) { p.vy = -200; } if (p.vy >= 0) p.haut = 0; p.vy += 1250 * dt; p.pl = !p.sol && p.vy > 0 && k.s; if (p.pl) p.vy = Math.min(p.vy, 85); p.vy = Math.min(p.vy, 560);
    const ox = p.x, oy = p.y; p.x = clamp(p.x + p.vx * dt, 14, W.w - 14);
    for (const s of W.sols) if (p.y > s.y + 8 && p.x + 11 > s.x && p.x - 11 < s.x + s.w && p.y - 40 < 420) { if (ox <= s.x + 2) p.x = Math.min(p.x, s.x - 11); else if (ox >= s.x + s.w - 2) p.x = Math.max(p.x, s.x + s.w + 11); p.vx = 0; }   // le bord d'une marche
    p.y += p.vy * dt; if (p.y < 74) { p.y = 74; p.vy = Math.max(0, p.vy); } let b = null; p.sol = 0;
    if (p.vy >= 0) { for (const s of W.sols) if (p.x + 9 > s.x && p.x - 9 < s.x + s.w && oy <= s.y + 9 && p.y >= s.y && (!b || s.y < b.y)) b = { y: s.y, s }; for (const q of W.pl) if (p.x + 9 > q.x && p.x - 9 < q.x + q.w && oy <= q.y + 7 + Math.abs(q.dy || 0) && p.y >= q.y - (p.sur === q ? 6 : 0) && (!b || q.y < b.y)) b = { y: q.y, q }; }
    if (b) { p.y = b.y; if (p.vy > 300) puff(p.x, p.y, 4, '#fff', 34); p.vy = 0; p.sol = 1; p.co = .1; p.sur = b.q || null; if (b.s && p.x > b.s.x + 26 && p.x < b.s.x + b.s.w - 26 && !W.cr.some(c => c.x0 - 30 < p.x && c.x1 + 30 > p.x && Math.abs(c.y - p.y) < 20)) G.sauf = { x: p.x, y: p.y }; } else p.sur = null;
    for (const t of W.tr) if (Math.abs(p.x - t.x) < 34 && p.vy >= 0 && oy <= t.y - 20 && p.y >= t.y - 30 || p.sol && Math.abs(p.x - t.x) < 24 && p.y === t.y) { p.y = t.y - 30; p.vy = -735; p.sol = 0; p.co = 0; p.haut = 0; t.t = 0; blip(300, .3, 'sine', .09, 0, 520); puff(t.x, t.y - 30, 8, '#ffe27a', 90); }
    p.an += Math.abs(p.vx) * dt;
    W.per = W.per.filter(q => { if (Math.abs(q.x - p.x) < 20 && q.y > p.y - 62 && q.y < p.y + 8) { G.per++; puff(q.x, q.y, 6, '#fff6d8', 70); blip(880 + (G.per % 8) * 60, .09, 'triangle', .07); return false; } return true; });
    W.et = W.et.filter(q => { if (Math.hypot(q.x - p.x, q.y - p.y + 28) < 34) { G.nEt++; puff(q.x, q.y, 18, '#ffd84a', 140); try { sfx.star(); } catch (e) { } return false; } return true; });
    for (const c of W.cr) { if (c.z > 0 || Math.abs(c.x - p.x) > 27 || p.y < c.y - 34 || p.y > c.y + 12) continue; if (p.vy > 40 && p.y < c.y - 5) { c.z = 5; p.vy = k.s ? -430 : -300; p.haut = 0; puff(c.x, c.y - 14, 10, '#ffd0a0', 90); blip(260, .14, 'triangle', .1, 0, 200); G.per += 2; } else if (!p.inv) { p.inv = 1.6; p.cur = .35; p.vx = (p.x < c.x ? -1 : 1) * 190; p.vy = -230; p.sol = 0; puff(p.x, p.y - 26, 8, '#fff', 90); blip(330, .18, 'triangle', .09, 0, -120); const n = Math.min(3, G.per); G.per -= n; } }   // pincée : trois perles s'envolent, rien de plus
    for (const q of W.ck) if (!q.on && p.x > q.x - 8) { q.on = 1; puff(q.x, q.y - 60, 16, '#ffe9a0', 110); try { sfx.catchb(); } catch (e) { } }
    if (p.y > VH + 30) { p.bu = .01; p.bx = p.x; p.by = p.y; try { sfx.splash(); } catch (e) { } }
    if (W.fin && p.x > W.fin.x && p.sol) { G.ph = 'gagne'; G.t2 = G.t; G.t = 0; p.vx = 0; const m = sv(); m.n = Math.max(m.n, Math.min(2, W.n + 1)); m.st[W.n] = Math.max(m.st[W.n] || 0, G.nEt); m.pe += G.per; try { save(); sfx.chest(); } catch (e) { } }
    cam(dt);
  }
  function cam(dt) { const p = G.my, c = clamp(p.x - VW * .42 + p.f * 40, 0, G.W.w - VW); G.cx += (c - G.cx) * Math.min(1, dt * 4); }
  /* ---------- les dessins ---------- */
  const poser = (g, i, x, y, h, f, r) => { if (!pret(i)) return; const w = h * i.naturalWidth / i.naturalHeight; g.save(); g.translate(x, y); if (r) g.rotate(r); if (f < 0) g.scale(-1, 1); g.drawImage(i, -w / 2, -h, w, h); g.restore(); };
  const etoile = (g, x, y, r, plein, a) => { g.save(); g.translate(x, y); g.rotate(a || 0); g.beginPath(); for (let i = 0; i < 10; i++) { const q = i % 2 ? r * .5 : r, b = -Math.PI / 2 + i * Math.PI / 5; g.lineTo(Math.cos(b) * q, Math.sin(b) * q); } g.closePath(); g.lineJoin = 'round'; g.fillStyle = plein ? '#ffd23e' : 'rgba(75,42,122,.28)'; g.strokeStyle = plein ? '#a8691a' : 'rgba(75,42,122,.4)'; g.lineWidth = Math.max(2, r * .16); g.stroke(); g.fill(); if (plein) { g.fillStyle = 'rgba(255,255,255,.55)'; g.beginPath(); g.ellipse(-r * .22, -r * .3, r * .2, r * .11, -.6, 0, TAU); g.fill(); } g.restore(); };
  const perle = (g, x, y, r) => { const q = g.createRadialGradient(x - r * .35, y - r * .4, r * .1, x, y, r); q.addColorStop(0, '#fff'); q.addColorStop(.55, '#fdeaf3'); q.addColorStop(1, '#d9aecb'); g.fillStyle = q; g.beginPath(); g.arc(x, y, r, 0, TAU); g.fill(); g.lineWidth = 1.6; g.strokeStyle = '#9a6a8c'; g.stroke(); };
  const mot = (g, t, x, y, px, c, b, f) => { g.font = (f || '700 $px Swa,"Trebuchet MS",sans-serif').replace('$', px); g.textAlign = 'center'; g.textBaseline = 'middle'; g.lineJoin = 'round'; if (b) { g.strokeStyle = b; g.lineWidth = px * .26; g.strokeText(t, x, y); } g.fillStyle = c; g.fillText(t, x, y); };
  function fond(g, N, cx, t) {
    const i = im(N.fond, N.fond); if (pret(i)) { const h = 408, w = h * i.naturalWidth / i.naturalHeight; g.drawImage(i, -Math.min(w - VW, cx * .03), -10, w, h); } else { g.fillStyle = N.mer[0]; g.fillRect(0, 0, VW, VH); }
    for (let j = 0; j < 5; j++) { const X = ((j * 210 - cx * .12 - t * 5) % 1050 + 1050) % 1050 - 130, q = im(j % 2 ? 'n1' : 'n2'); poser(g, q, X, 78 + j * 37 % 60, 44 + j % 3 * 10, 1); }
  }
  const RND = i => { const s = Math.sin(i * 127.1) * 43758.5453; return s - Math.floor(s); };
  function morceau(g, N, x, w, y, id) {   // un bout d'île : herbe bombée, terre et cailloux
    const b = 430, r = 16; g.beginPath(); g.moveTo(x, b); g.lineTo(x, y + r); g.quadraticCurveTo(x, y, x + r, y); g.lineTo(x + w - r, y); g.quadraticCurveTo(x + w, y, x + w, y + r); g.lineTo(x + w, b); g.closePath(); const q = g.createLinearGradient(0, y, 0, y + 150); q.addColorStop(0, N.terre[0]); q.addColorStop(1, N.terre[1]); g.fillStyle = q; g.fill(); g.lineWidth = 3; g.strokeStyle = 'rgba(70,42,24,.75)'; g.stroke();
    for (let i = 0; i < w / 34; i++) { const X = x + 14 + RND(i + id * 9) * (w - 28), Y = y + 34 + RND(i * 3 + id) * 90, R = 3 + RND(i * 7 + id) * 6; g.fillStyle = 'rgba(90,55,30,.16)'; g.beginPath(); g.ellipse(X, Y, R * 1.5, R, 0, 0, TAU); g.fill(); g.fillStyle = 'rgba(255,255,255,.16)'; g.beginPath(); g.ellipse(X - R * .3, Y - R * .3, R * .8, R * .4, 0, 0, TAU); g.fill(); }
    g.beginPath(); g.moveTo(x - 4, y + 9); g.quadraticCurveTo(x - 3, y - 3, x + 10, y - 3); g.lineTo(x + w - 10, y - 3); g.quadraticCurveTo(x + w + 3, y - 3, x + w + 4, y + 9); const n = Math.max(3, Math.round(w / 22)), l = (w + 8) / n; for (let i = 0; i < n; i++) { const X = x + w + 4 - i * l; g.quadraticCurveTo(X - l * .15, y + 17 + RND(i + id) * 8, X - l / 2, y + 17 + RND(i + id) * 5); g.quadraticCurveTo(X - l * .85, y + 16, X - l, y + 9); } g.closePath(); const h = g.createLinearGradient(0, y - 3, 0, y + 22); h.addColorStop(0, N.herbe[0]); h.addColorStop(1, N.herbe[1]); g.fillStyle = h; g.fill(); g.stroke();
    g.strokeStyle = N.herbe[1]; g.lineWidth = 2; g.lineCap = 'round'; for (let i = 0; i < w / 46; i++) { const X = x + 12 + RND(i * 5 + id) * (w - 24); g.beginPath(); for (const a of [-4, 0, 4]) { g.moveTo(X, y - 1); g.quadraticCurveTo(X + a * .4, y - 6, X + a, y - 9 - (a ? 0 : 3)); } g.stroke(); }
  }
  function planche(g, x, y, w) { g.lineWidth = 2.5; g.strokeStyle = '#5a381a'; const n = Math.round(w / 26), l = w / n; for (let i = 0; i < n; i++) { g.fillStyle = i % 2 ? '#c98f52' : '#d9a463'; g.beginPath(); g.roundRect ? g.roundRect(x + i * l, y, l, 15, 4) : g.rect(x + i * l, y, l, 15); g.fill(); g.stroke(); } g.strokeStyle = '#f4e2b8'; g.lineWidth = 3; g.beginPath(); g.moveTo(x + 7, y - 1); g.lineTo(x + 7, y + 16); g.moveTo(x + w - 7, y - 1); g.lineTo(x + w - 7, y + 16); g.stroke(); }
  function myah(g, p, t) {
    let sh = 'walk', nm, r = 0; if (G.ph === 'gagne') { sh = 'pose'; nm = Math.floor(t * 3) % 2 ? 'joy' : 'jump'; } else if (p.bu) { sh = 'pose'; nm = 'surprise'; } else if (!p.sol) { sh = 'pose'; nm = p.pl ? 'joy' : 'run'; r = p.pl ? 0 : clamp(p.vy / 2600, -.16, .16); } else if (Math.abs(p.vx) > 20) nm = 'right' + (1 + Math.floor(p.an / 7.4) % 13); else nm = 'right0';
    let s = null; try { s = myImg(sh); } catch (e) { } const i = myIdx[sh][nm]; if (!s || i === undefined || !(s.naturalWidth || s.width)) return; const c = MY[sh].cols, k = .37;
    g.save(); g.translate(p.x, p.y + 2 - (G.ph === 'gagne' && nm === 'jump' ? 12 : 0)); g.scale(p.f < 0 ? -1 : 1, 1); g.rotate(r); g.drawImage(s, i % c * 256, Math.floor(i / c) * 256, 256, 256, -128 * k, -212 * k, 256 * k, 256 * k); g.restore();
    if (p.bu && pret(im('bulle'))) g.drawImage(im('bulle'), p.x - 44, p.y - 70, 88, 82);
  }
  function monde(g, t) {
    const W = G.W, N = W.N, cx = G.cx, vu = (x, m) => x > cx - m && x < cx + VW + m; fond(g, N, cx, t);
    g.save(); g.translate(-cx * .45, 0); g.fillStyle = N.loin; const M = [['coq', 260], ['champi', 640], ['nuage', 1040], ['cygne', 1420], ['ananas', 1800]]; g.beginPath(); g.moveTo(-50, 330); for (let x = -50; x < W.w * .45 + 760; x += 24) g.lineTo(x, 254 + Math.sin(x / 140) * 17 + Math.sin(x / 53) * 5); g.lineTo(W.w * .45 + 760, 330); g.fill(); g.strokeStyle = 'rgba(60,40,60,.25)'; g.lineWidth = 2; g.stroke(); for (const [k, x] of M) if (x > cx * .45 - 90 && x < cx * .45 + VW + 90) poser(g, deco(k), x, 260 + Math.sin(x / 140) * 17 + Math.sin(x / 53) * 5, 42, 1); g.restore();
    if (N.voile) { g.fillStyle = N.voile; g.fillRect(0, 0, VW, VH); }
    g.save(); g.translate(-cx, 0); const q = g.createLinearGradient(0, SOL + 10, 0, VH); q.addColorStop(0, N.mer[0]); q.addColorStop(1, N.mer[1]); g.fillStyle = q; g.beginPath(); g.moveTo(cx, VH); for (let x = 0; x <= VW + 16; x += 16) g.lineTo(cx + x, SOL + 20 + Math.sin((x + cx) / 26 + t * 1.6) * 3); g.lineTo(cx + VW + 16, VH); g.fill(); g.strokeStyle = 'rgba(255,255,255,.55)'; g.lineWidth = 2.5; g.beginPath(); for (let x = 0; x <= VW + 16; x += 16) g.lineTo(cx + x, SOL + 20 + Math.sin((x + cx) / 26 + t * 1.6) * 3); g.stroke();
    for (const o of W.dec) if (vu(o.x, 120)) { if (o.k === 'lanterne') { const a = g.createRadialGradient(o.x, o.y - 62, 4, o.x, o.y - 62, 74); a.addColorStop(0, 'rgba(255,210,110,.55)'); a.addColorStop(1, 'rgba(255,210,110,0)'); g.fillStyle = a; g.fillRect(o.x - 80, o.y - 142, 160, 160); } poser(g, deco(o.k), o.x, o.y + 3, D[o.k][1], 1); }
    for (const c of W.ck) if (vu(c.x, 80)) { if (c.on) { const a = g.createRadialGradient(c.x + 12, c.y - 52, 3, c.x + 12, c.y - 52, 54); a.addColorStop(0, 'rgba(255,225,120,.8)'); a.addColorStop(1, 'rgba(255,225,120,0)'); g.fillStyle = a; g.fillRect(c.x - 50, c.y - 110, 124, 116); } poser(g, im('lcygne'), c.x, c.y + 2, 92, 1); }
    if (W.fin && vu(W.fin.x, 200)) { poser(g, im('arche'), W.fin.x + 12, W.fin.y + 5, 132, 1); try { const s = GKS[Math.floor(t * .7) % 2 ? 0 : 2]; poser(g, s, W.fin.x + 112, W.fin.y + 3, 84, -1); } catch (e) { } }
    for (const s of W.tr) if (vu(s.x, 80)) { const u = s.t < .35 ? Math.sin(s.t / .35 * Math.PI) : 0, i = im('trampo'); if (pret(i)) { const w = 84, h = w * i.naturalHeight / i.naturalWidth; g.drawImage(i, s.x - w / 2, s.y + 6 - h * (1 - u * .25), w, h * (1 - u * .25)); } }
    W.sols.forEach((s, i) => { if (s.x < cx + VW + 20 && s.x + s.w > cx - 20) morceau(g, N, s.x, s.w, s.y, i + W.n * 20); });
    for (const o of W.pl) if (o.x < cx + VW + 40 && o.x + o.w > cx - 40) { if (o.t === 'b') planche(g, o.x, o.y, o.w); else if (o.t === 'n') { const i = im(o.ph % 2 ? 'n1' : 'n2'); if (pret(i)) g.drawImage(i, o.x - 18, o.y - 17, o.w + 36, 66); } else { const i = im('tortue'); if (pret(i)) { g.save(); g.translate(o.x + o.w / 2, o.y); g.scale(o.f > 0 ? -1 : 1, 1); g.rotate(Math.sin(t * 2) * .03); g.drawImage(i, -52, -13, 104, 68); g.restore(); } } }
    for (const o of W.per) if (vu(o.x, 20)) perle(g, o.x, o.y + Math.sin(t * 3 + o.x / 40) * 2.5, 8); for (const o of W.et) if (vu(o.x, 30)) { const a = g.createRadialGradient(o.x, o.y, 3, o.x, o.y, 32); a.addColorStop(0, 'rgba(255,235,140,.8)'); a.addColorStop(1, 'rgba(255,235,140,0)'); g.fillStyle = a; g.fillRect(o.x - 32, o.y - 32, 64, 64); etoile(g, o.x, o.y + Math.sin(t * 2.4) * 3, 16, 1, Math.sin(t * 1.7) * .16); }
    for (const c of W.cr) if (vu(c.x, 50)) { if (c.z > 0) { g.save(); g.translate(c.x, c.y + 3); g.scale(1, c.z > 4.8 ? .5 : .72); poser(g, im('crab1'), 0, 0, 36, 1); g.restore(); for (let j = 0; j < 3; j++) { const u = (t * .5 + j / 3) % 1; g.globalAlpha = Math.sin(u * Math.PI); mot(g, 'z', c.x + 12 + u * 16, c.y - 30 - u * 26, 12 + j * 3, '#fff', '#5b3a8a'); } g.globalAlpha = 1; } else poser(g, im('crab0'), c.x, c.y + 3 - Math.abs(Math.sin(t * 9)) * 1.6, 33, c.d < 0 ? 1 : -1, Math.sin(t * 9) * .05); }
    myah(g, G.my, t); for (const f of G.fx) { g.globalAlpha = 1 - f.t / f.d; g.fillStyle = f.c; g.beginPath(); g.arc(f.x, f.y, f.r, 0, TAU); g.fill(); } g.globalAlpha = 1; g.restore();
  }
  const pan = (g, x, y, w, h, r) => { g.beginPath(); g.roundRect ? g.roundRect(x, y, w, h, r) : g.rect(x, y, w, h); g.fillStyle = 'rgba(255,250,240,.95)'; g.fill(); g.lineWidth = 3; g.strokeStyle = '#c9a35a'; g.stroke(); };
  function titre(g, t) {
    fond(g, NIV[G.sel], 300 + t * 12, t); g.fillStyle = 'rgba(60,35,100,.22)'; g.fillRect(0, 0, VW, VH); mot(g, 'Myah et les perles', VW / 2, 58, 46, '#fff8e6', '#5b2d91', '400 $px Pacifico,cursive'); const m = sv();
    for (let i = 0; i < 3; i++) { const o = i > m.n, s = i === G.sel, x = 120 + i * 200 + (G.non > 0 && i === m.n + 1 ? Math.sin(G.non * 50) * 4 : 0), y = s ? 126 + Math.sin(t * 3) * 2.5 : 130; pan(g, x - 90, y, 180, 158, 18); if (s) { g.lineWidth = 5; g.strokeStyle = '#8a5ad0'; g.stroke(); }
      g.save(); g.beginPath(); g.roundRect ? g.roundRect(x - 80, y + 10, 160, 80, 12) : g.rect(x - 80, y + 10, 160, 80); g.clip(); const f = im(NIV[i].fond); if (pret(f)) g.drawImage(f, 0, 60, 1376, 600, x - 80, y + 10, 160, 80); poser(g, deco(['coq', 'nuage', 'cygne'][i]), x, y + 94, 66, 1); if (o) { g.fillStyle = 'rgba(50,30,80,.6)'; g.fillRect(x - 80, y + 10, 160, 80); g.strokeStyle = '#fff'; g.lineWidth = 5; g.beginPath(); g.arc(x, y + 44, 10, Math.PI, 0); g.stroke(); g.fillStyle = '#fff'; g.fillRect(x - 15, y + 44, 30, 24); } g.restore();
      mot(g, NIV[i].nom, x, y + 107, 14.5, o ? '#a596bd' : '#4b2a7a'); for (let j = 0; j < 3; j++) etoile(g, x - 32 + j * 32, y + 134, 12, j < (m.st[i] || 0)); }
    mot(g, 'Touche un monde pour jouer', VW / 2, 322, 21, '#fff8e6', '#5b2d91');
  }
  function hud(g, t) {
    pan(g, 12, 10, 92, 34, 17); perle(g, 32, 27, 10); mot(g, G.per, 70, 28, 20, '#4b2a7a'); pan(g, VW - 116, 10, 104, 34, 17); for (let j = 0; j < 3; j++) etoile(g, VW - 92 + j * 28, 27, 10.5, j < G.nEt);
    if (G.W.n === 0 && G.ph === 'jeu') { const p = G.my, tx = p.x < 330 ? 'La fleur rose fait sauter Myah !' : p.x > 1240 && p.x < 1560 ? 'Garde la fleur appuyée pour planer !' : p.x > 1840 && p.x < 2050 ? 'Saute sur le trampoline !' : 0; if (tx) mot(g, tx, VW / 2, 84, 21, '#fff8e6', '#5b2d91'); }
  }
  function img(now) {
    if (!G) return; G.raf = requestAnimationFrame(img); let dt = Math.min(.05, (now - G.lt) / 1000); G.lt = now; const { g } = G; if (document.hidden) return; G.non = Math.max(0, (G.non || 0) - dt);
    if (G.ph !== 'pause') { G.t += dt; if (G.ph === 'jeu') { G.ac = (G.ac || 0) + dt; while (G.ac > 1 / 120 && G.ph === 'jeu') { pas(1 / 120); G.ac -= 1 / 120; } } G.fx = G.fx.filter(p => { p.t += dt; p.x += p.vx * dt; p.y += p.vy * dt; p.vy += 260 * dt; return p.t < p.d; }); }
    g.setTransform(G.q, 0, 0, G.q, 0, 0); const t = G.t; if (G.ph === 'titre') { titre(g, t); return; }
    monde(g, G.ph === 'gagne' ? G.t2 + t : t); hud(g, t);
    if (G.ph === 'pause') { g.fillStyle = 'rgba(40,20,70,.5)'; g.fillRect(0, 0, VW, VH); mot(g, 'Pause', VW / 2, 150, 54, '#fff8e6', '#5b2d91', '400 $px Pacifico,cursive'); mot(g, 'Touche l\'écran pour continuer', VW / 2, 212, 21, '#fff8e6', '#5b2d91'); }
    if (G.ph === 'gagne') { if (Math.random() < .2 && t < 5) puff(G.cx + Math.random() * VW, 40 + Math.random() * 90, 7, ['#ffd84a', '#f7a6cf', '#b58af0', '#9be3ff'][Math.floor(Math.random() * 4)], 90); if (t > .7) { const u = Math.min(1, (t - .7) * 3); g.save(); g.translate(0, (1 - u) * -200); pan(g, 170, 62, 300, 128, 24); mot(g, 'Bravo Myah !', VW / 2, 92, 32, '#5b2d91', 0, '400 $px Pacifico,cursive'); for (let j = 0; j < 3; j++) etoile(g, VW / 2 - 52 + j * 52, 137, 20, j < G.nEt, j < G.nEt ? Math.sin(t * 2 + j) * .12 : 0); perle(g, VW / 2 - 22, 173, 8); mot(g, G.per, VW / 2 + 10, 174, 19, '#4b2a7a'); g.restore(); } if (t > 2) mot(g, 'Touche la fleur pour continuer', VW / 2, 340, 19, '#fff8e6', '#5b2d91'); }
  }
  {   // la petite console dessinée dans le sac
    const pl = a => '<path transform="rotate(' + a + ')" d="M0 0C7 -8 24 -8 31 0C24 8 7 8 0 0Z" fill="#fbf7ff" stroke="#8a6bb8" stroke-width="2"/>', ai = m => '<g transform="translate(' + (50 + m * 20) + ' 32) scale(' + m + ' 1)">' + [-48, 48, -24, 24, 0].map(pl).join('') + '</g>';
    window.cygIco = '<svg viewBox="0 0 100 60">' + ai(-1) + ai(1) + '<rect x="25" y="13" width="50" height="38" rx="9" fill="#e4d3f8" stroke="#8a6bb8" stroke-width="2"/><rect x="31" y="19" width="38" height="25" rx="4" fill="#7fd3ee" stroke="#3b2560" stroke-width="2"/><path d="M32 44V37Q41 31 50 36T68 35V44Z" fill="#8fcf4a"/><circle cx="59" cy="27" r="3.6" fill="#ffe27a"/><circle cx="17" cy="32" r="5" fill="#a77fe0" stroke="#6b4a9e" stroke-width="1.4"/><circle cx="83" cy="32" r="5.5" fill="#f58bb4" stroke="#b34a78" stroke-width="1.4"/><path d="M40 13L38 4L45 8L50 1L55 8L62 4L60 13Z" fill="#f3c64f" stroke="#8a5a1c" stroke-width="1.8" stroke-linejoin="round"/></svg>';
  }
  window.cygOpen = ouvrir; window.__cygT = { get G() { return G; }, NIV, batir, touche, lancer, fermer, pas, img };
})();
