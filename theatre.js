// Le petit théâtre de marionnettes de Myah : le rideau s'ouvre, le cygne et le pirate dansent, saluent, puis le rideau se referme.
// window.theatreOpen({ sfx, blip, onClose })   (game.js l'ouvre quand on touche le théâtre de la chambre)
(function () {
  const A = 'assets/theatre/', V = '?v=1', W = 640, H = 360, FPS = 6, MID = 317;
  const SEQ = []; for (let p = 0; p < 7; p++) for (let i = 0; i < 11; i++) SEQ.push(p % 2 ? 11 - i : i);   // ils dansent d'avant en arrière…
  SEQ.push(11, 12, 13, 14); const BOW = SEQ.length;   // … puis ils font la révérence
  const T1 = .9, T2 = 3.5, TB = T1 + BOW / FPS, TC = TB + 2.4, TE = TC + 2.6;   // rideau fermé, ouvert ; révérence ; le rideau se referme
  const TUNE = [523, 659, 784, 659, 587, 698, 880, 698, 659, 784, 1046, 784, 698, 587, 494, 587], BASS = [262, 196, 294, 220, 330, 262, 196, 196];
  let G = null; const IM = {}; const img = n => { let i = IM[n]; if (!i) { i = IM[n] = new Image(); i.src = A + n + '.webp' + V; } return i; }, ok = i => i.complete && i.naturalWidth > 0;
  window.theatreIsOpen = () => !!G;
  window.theatreOpen = function (o) {
    if (G) return; o = o || {}; const blip = o.blip || (() => {}), sfx = n => { try { o.sfx && o.sfx[n] && o.sfx[n](); } catch (e) {} };
    const d = document.createElement('div'); d.id = 'theatre';
    d.innerHTML = '<style>#theatre{position:fixed;inset:0;z-index:74;background:radial-gradient(circle at 50% 45%,#2a2140,#0a0a14 75%);touch-action:none;user-select:none;-webkit-user-select:none;-webkit-touch-callout:none;display:flex;align-items:center;justify-content:center}#theatre canvas{position:static!important;inset:auto!important;border-radius:14px;box-shadow:0 0 40px rgba(255,200,110,.28)}'
      + '#theatre button{position:absolute;border:0;background:#fff8e6;color:#4b2a7a;font:700 18px Swa,"Trebuchet MS",system-ui,sans-serif;cursor:pointer}#theatre button *{pointer-events:none}#theatre .x{right:calc(12px + env(safe-area-inset-right));top:calc(10px + env(safe-area-inset-top));width:44px;height:44px;border-radius:50%;padding:0;display:grid;place-items:center;z-index:2}#theatre .x svg{width:22px;height:22px;fill:none;stroke:#4b2a7a;stroke-width:2.4;stroke-linecap:round}'
      + '#theatre .e{left:50%;top:50%;transform:translate(-50%,-50%);padding:14px 26px;border-radius:20px;box-shadow:0 4px 16px rgba(0,0,0,.5);display:none}</style><canvas></canvas><button class="x" data-a="close" aria-label="Fermer"><svg viewBox="0 0 24 24"><path d="M6 6l12 12M18 6 6 18"/></svg></button><button class="e" data-a="again">Encore !</button>';
    document.body.appendChild(d); ['rideau', 'masque', 'scene'].forEach(img);
    const cv = d.querySelector('canvas'), g = cv.getContext('2d'), en = d.querySelector('.e'), of = document.createElement('canvas'), h = of.getContext('2d'); let S = 1;
    G = { t: 0, last: 0, raf: 0, beat: -1, fx: [], P: null, bow: 0 }; window.__theatre = () => G;
    function size() { const w = Math.min(d.clientWidth - 8, (d.clientHeight - 8) * W / H), q = Math.min(2, devicePixelRatio || 1); cv.style.width = w + 'px'; cv.style.height = w * H / W + 'px'; cv.width = of.width = Math.round(w * q); cv.height = of.height = Math.round(w * H / W * q); S = cv.width / W; }
    const close = () => { if (!G) return; cancelAnimationFrame(G.raf); removeEventListener('keydown', key, true); removeEventListener('resize', size); G = null; d.remove(); o.onClose && o.onClose(); };
    const again = () => { G.t = 0; G.beat = -1; G.bow = 0; G.fx = []; en.style.display = 'none'; };
    const key = e => { e.stopPropagation(); e.preventDefault(); if (e.repeat) return; if (e.key === 'Escape') close(); else if ((e.key === 'Enter' || e.key === ' ') && G.t >= TE) again(); };
    const ease = u => u <= 0 ? 0 : u >= 1 ? 1 : u * u * (3 - 2 * u);
    function curtain(u) {   // u : 0 = fermé, 1 = ouvert. Chaque moitié se replie vers son côté, en plis serrés
      if (u >= 1) return; h.setTransform(1, 0, 0, 1, 0, 0); h.globalCompositeOperation = 'source-over'; h.clearRect(0, 0, of.width, of.height); h.setTransform(S, 0, 0, S, 0, 0); const im = img('rideau'), N = 46;
      for (const s of [-1, 1]) { const edge = s < 0 ? 88 : 556, L = Math.abs(MID - edge);
        for (let i = 0; i < N; i++) { const a = i / N, b = (i + 1) / N, k = 1 - u * .97, sw = Math.sin(u * Math.PI), f = v => edge - s * L * (v * k), sl = 26 * sw;   // tranches verticales, le bas traîne un peu
          const x0 = edge - s * L * a, x1 = edge - s * L * b, d0 = f(a), d1 = f(b), sx = Math.min(x0, x1), dx = Math.min(d0, d1), dw = Math.abs(d1 - d0) + .6;
          h.save(); h.transform(1, 0, -s * sl * a / 260, 1, s * sl * a * 80 / 260, 0); h.drawImage(im, sx, 60, Math.abs(x1 - x0), 290, dx, 60, dw, 290); const sh = .32 * u * (.5 + .5 * Math.sin(i * 1.7)); if (sh > .01) { h.fillStyle = 'rgba(40,0,5,' + sh + ')'; h.fillRect(dx, 60, dw, 290); } h.restore(); } }
      h.globalCompositeOperation = 'destination-in'; h.drawImage(img('masque'), 0, 0, W, H); g.drawImage(of, 0, 0, W, H);
    }
    function frame(ts) {
      if (!G) return; G.raf = requestAnimationFrame(frame); const dt = Math.min(.05, (ts - (G.last || ts)) / 1000); G.last = ts; const R = img('rideau'), C = img('scene'), M = img('masque'); if (!ok(R) || !ok(C) || !ok(M)) return;
      const t0 = G.t; G.t += dt; const t = G.t; g.setTransform(S, 0, 0, S, 0, 0); g.imageSmoothingQuality = 'high';
      const p = Math.max(0, t - T1) * FPS, n = Math.min(BOW - 1, Math.floor(p)), cell = i => [i % 3 * 640, (i / 3 | 0) * 360], a = cell(SEQ[n]); g.drawImage(C, a[0], a[1], 640, 360, 0, 0, W, H);
      const e = (p - n - .62) / .38; if (n < BOW - 1 && e > 0) { const b = cell(SEQ[n + 1]); g.globalAlpha = Math.min(1, e); g.drawImage(C, b[0], b[1], 640, 360, 0, 0, W, H); g.globalAlpha = 1; }
      curtain(t < TC ? ease((t - T1) / (T2 - T1)) : 1 - ease((t - TC) / (TE - TC)));
      if (t0 < T1 && t >= T1) blip(180, 1.4, 'sine', .05, 0, 260);
      const B = Math.floor((t - T2 + .6) / .27); if (B > G.beat && B >= 0 && t < TB) { G.beat = B; blip(TUNE[B % 16], .2, 'triangle', .07); if (B % 2 === 0) blip(BASS[(B >> 1) % 8], .24, 'sine', .07); }
      if (!G.bow && t >= TB) { G.bow = 1; sfx('star'); for (let i = 0; i < 46; i++) G.fx.push({ x: 110 + Math.random() * 420, y: 70 - Math.random() * 120, v: 55 + Math.random() * 60, r: Math.random() * 6, c: ['#ffd54a', '#7fd4e8', '#f59ab5', '#9be08a', '#c9a2f2'][i % 5] }); for (let i = 0; i < 26; i++) blip(900 + Math.random() * 900, .035, 'square', .018, .5 + Math.random() * 1.9); }   // confettis et applaudissements
      G.fx = G.fx.filter(f => { f.y += f.v * dt; f.r += dt * 4; if (f.y > 330) return false; if (f.y > 70) { g.save(); g.translate(f.x + Math.sin(f.r) * 6, f.y); g.rotate(f.r); g.fillStyle = f.c; g.fillRect(-3.5, -2, 7, 4); g.restore(); } return true; });
      if (t0 < TE && t >= TE) en.style.display = 'block';
    }
    d.addEventListener('pointerdown', e => { e.preventDefault(); const b = e.target.closest && e.target.closest('button'); G.P = b ? b.dataset.a : null; }); d.addEventListener('pointerup', e => { const a = G && G.P; if (G) G.P = null; if (a === 'close') close(); else if (a === 'again') { sfx('talk'); again(); } });
    d.addEventListener('contextmenu', e => e.preventDefault());
    addEventListener('keydown', key, true); addEventListener('resize', size); size(); G.raf = requestAnimationFrame(frame);
  };
})();
