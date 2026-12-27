// Jeu de l'oie de l'île Koala : Myah, Mako et Kobi lancent le dé et avancent sur le chemin en spirale jusqu'au grand eucalyptus.
(function () {
  const GX = [4.64, 15.97, 27.35, 38.61, 49.94, 61.26, 72.65, 83.91, 95.3], GY = [7.28, 21.47, 35.89, 50.15, 64.57, 78.91, 93.25];   // lignes de la grille du plateau (8 × 6), en %
  const CASES = Array.from({ length: 48 }, (_, i) => { const k = Math.floor(i / 8), c = k % 2 ? 7 - i % 8 : i % 8, r = 5 - k; return [(GX[c] + GX[c + 1]) / 2, (GY[r] + GY[r + 1]) / 2]; });   // serpentin : rangée du bas de gauche à droite, puis de droite à gauche…
  const LAST = CASES.length - 1;
  const COL = ['lilas', 'rose', 'bleu', 'menthe', 'peche', 'jaune'];
  // cases spéciales : feuille = jusqu'à la feuille suivante, koala = rejoue, vague = recule de 3, hamac = passe un tour, pont = avance de 3, tourbillon = retour au départ
  const SP = { 5: 'koala', 20: 'koala', 41: 'koala', 17: 'hamac', 34: 'hamac', 11: 'vague', 28: 'vague', 44: 'vague' };   // jamais sous une échelle ou une liane   // (cases comptées à partir de 0)
  const LAD = { 2: 18, 6: 22, 16: 32, 27: 43 };   // échelles : on monte
  const VIN = { 24: 8, 37: 21, 46: 30 };   // lianes : on glisse vers le bas
  const SPTXT = { echelle: 'Une échelle : grimpe !', liane: 'Une liane : tu glisses vers le bas !', feuille: 'Une feuille d\'eucalyptus : file jusqu\'à la feuille suivante !', koala: 'Le koala saute de joie : rejoue !', vague: 'Une vague ! Recule de 3 cases.', hamac: 'Le hamac… petite sieste : passe ton prochain tour.', pont: 'Le pont : avance de 3 cases !', tourbillon: 'Le tourbillon ! Retour au ponton de départ.' };
  let NAMES = ['Myah', 'Mako', 'Kobi'], multi = false;
  let ov, P, turn, busy, over, msg, dieV = 1;

  function css() {
    if (document.getElementById('oieCss')) return;
    const st = document.createElement('style'); st.id = 'oieCss';
    st.textContent = '#oieOv{position:fixed;inset:0;z-index:60;display:flex;align-items:center;justify-content:center;background:rgba(30,20,50,.55);font-family:Swa,"Trebuchet MS",system-ui,sans-serif;touch-action:manipulation}'
      + '#oieOv .dw{position:relative;width:min(470px,97vw);max-height:97vh;overflow:auto;background:#8fb38a url(assets/fam/mat.jpg?v=1) center/cover;border:4px solid #c9a35a;border-radius:24px;box-shadow:inset 0 0 0 4px #e8d29c,0 10px 30px rgba(40,25,70,.4);padding:10px 8px 12px;color:#4a3b2a;text-align:center}'
      + '#oieOv .x{position:absolute;right:8px;top:8px;width:44px;height:44px;padding:0;border:0;background:none;z-index:9}#oieOv .x img{width:100%;height:100%}'
      + '#oieOv h3{margin:4px 50px 6px;color:#fff;text-shadow:0 1px 3px rgba(0,0,0,.45);font-size:19px}'
      + '#oieOv .msg{background:rgba(255,248,234,.93);border-radius:14px;padding:7px 12px;font-size:15px;margin:0 auto 6px;max-width:94%;min-height:38px;display:flex;align-items:center;justify-content:center}'
      + '#oieOv .bd{position:relative;width:100%;aspect-ratio:800/652;background:url(assets/oie/board.png?v=2) center/100% 100% no-repeat}'
      + '#oieOv .nb{position:absolute;font-size:clamp(9px,2.4vw,12px);color:#5b4636;text-shadow:0 0 2px #fff,0 0 2px #fff;pointer-events:none;z-index:2}#oieOv .ic{position:absolute;width:5.8%;max-height:8%;object-fit:contain;filter:drop-shadow(0 1px 1px rgba(255,255,255,.8));transform:translate(-50%,-50%);pointer-events:none;z-index:1}#oieOv .ic.de{width:8.6%;max-height:11.5%;filter:drop-shadow(0 0 4px rgba(255,255,255,.9))}#oieOv .rp{position:absolute;pointer-events:none;z-index:3;object-fit:fill;filter:drop-shadow(0 2px 1px rgba(60,30,10,.3))}'
      + '#oieOv .pw{position:absolute;width:6.5%;transform:translate(-50%,-88%);transition:left .22s ease,top .22s ease;z-index:5;filter:drop-shadow(1.3px 0 0 #4a2f3a) drop-shadow(-1.3px 0 0 #4a2f3a) drop-shadow(0 1.3px 0 #4a2f3a) drop-shadow(0 -1.3px 0 #4a2f3a) drop-shadow(0 2px 2px rgba(40,20,10,.35))}'
      + '#oieOv .pw.me{z-index:6}#oieOv .pw.hop{animation:oieHop .22s ease-out}@keyframes oieHop{50%{margin-top:-10px}}'
      + '#oieOv .end{position:absolute;width:9%;z-index:2;transform:translate(-50%,-50%);pointer-events:none;filter:drop-shadow(0 0 5px #fff3a0);animation:oieG 1.6s ease-in-out infinite alternate}@keyframes oieG{to{filter:drop-shadow(0 0 10px #ffe36a)}}'
      + '#oieOv .bar{display:flex;align-items:center;justify-content:space-between;margin:8px 4px 0;gap:6px}'
      + '#oieOv .who{display:flex;gap:4px;flex-wrap:wrap}#oieOv .who span{display:flex;align-items:center;gap:3px;background:rgba(255,248,234,.8);border-radius:12px;padding:3px 7px;font-size:13px;font-weight:bold;border:2px solid transparent}#oieOv .who span.t{border-color:#e8b93a;background:#fff8ea}#oieOv .who img{height:24px}#oieOv .who img.bu{height:38px;width:38px;object-fit:contain;margin:-8px 0 -4px -4px}'
      + '#oieOv .die{width:74px;height:74px;border:0;padding:0;background:none;flex:none}#oieOv .die img{width:100%;height:100%;object-fit:contain;transition:transform .1s}#oieOv .die.can{animation:oieD 1s ease-in-out infinite alternate}@keyframes oieD{to{transform:scale(1.08) rotate(-4deg)}}#oieOv .die.roll img{transform:rotate(18deg)}'
      + '#oieOv .pick{display:grid;grid-template-columns:repeat(3,1fr);gap:12px;margin:12px 20px}#oieOv .pick button{border:0;background:rgba(255,248,234,.85);border-radius:18px;padding:8px;box-shadow:0 0 0 3px #e8d29c}#oieOv .pick img{height:80px}'
      + '#oieOv .go{border:0;border-radius:16px;padding:10px 22px;font-size:18px;font-weight:bold;background:#fff8ea;color:#6b4a2a;box-shadow:0 0 0 3px #c9a35a;margin-top:10px}';
    document.head.appendChild(st);
  }
  const bust = k => { const s = multi ? P[k].bu : charBust(['myah', 'kev', 'tobi'][k]); return s ? '<img class="bu" src="' + s + '" alt="">' : ''; };
  const human = k => multi || k === 0;
  const pawn = c => 'assets/oie/k_' + COL[c] + '.png?v=1';
  function frame(inner) { ov.querySelector('.dw').innerHTML = '<button class="x" data-a="close" aria-label="Fermer"><img src="assets/ui/mm/x.png?v=2" alt=""></button><h3>Les échelles de l\'île</h3>' + inner; }
  function pickScreen() { P = null; gameSetup(frame, { max: 4, chars: true, img: pawn, bot: 'Mako et Kobi', what: 'ton pion koala' }, (pl, h) => start(pl, h)); }
  let LASTG = null;
  function start(pl, h) { LASTG = [pl, h];
    multi = h > 1;
    if (multi) { P = pl.map(p => ({ c: p.c, pos: 0, skip: 0, bu: p.bu })); NAMES = pl.map(p => p.name); }
    else { const c = pl[0].c, others = [0, 1, 2, 3, 4, 5].filter(k => k !== c).sort(() => Math.random() - .5); P = [{ c, pos: 0, skip: 0 }, { c: others[0], pos: 0, skip: 0 }, { c: others[1], pos: 0, skip: 0 }]; NAMES = ['Myah', 'Mako', 'Kobi']; }
    turn = 0; busy = false; over = false; msg = (multi ? 'À ' + NAMES[0] + ' ! ' : 'À toi ! ') + 'Touche le dé pour le lancer.'; draw();
  }
  function rope(lo, hi, im, w) {   // échelle ou liane posée entre deux cases (haut de l'image = case du haut)
    const W = 800, H = 652, [x1, y1] = CASES[lo], [x2, y2] = CASES[hi], X1 = x1 * W / 100, Y1 = y1 * H / 100, X2 = x2 * W / 100, Y2 = y2 * H / 100;
    const L = Math.hypot(X2 - X1, Y2 - Y1) + 34, a = Math.atan2(Y2 - Y1, X2 - X1) * 180 / Math.PI + 90;
    return '<img class="rp" src="assets/oie/' + im + '.png?v=1" style="left:' + ((x1 + x2) / 2) + '%;top:' + ((y1 + y2) / 2) + '%;width:' + w + '%;height:' + (L / H * 100) + '%;transform:translate(-50%,-50%) rotate(' + a.toFixed(1) + 'deg)" alt="">';
  }
  function caseHtml() {
    let h = '';
    Object.keys(LAD).forEach(a => h += rope(+a, LAD[a], 'echelle', 6.2)); Object.keys(VIN).forEach(a => h += rope(VIN[a], +a, 'liane', 3.6));
    for (let i = 0; i < CASES.length; i++) { const [x, y] = CASES[i], s = SP[i];
      if (i === 0 || i === LAST) { h += '<img class="ic de" src="assets/oie/' + (i ? 'arrivee' : 'depart') + '.png?v=3" style="left:' + x + '%;top:' + y + '%" alt="">'; }
      h += '<b class="nb" style="left:' + (x - 4.9) + '%;top:' + (y - 6.2) + '%">' + (i + 1) + '</b>';
      if (s) h += '<img class="ic" src="assets/oie/s_' + s + '.png?v=2" style="left:' + x + '%;top:' + y + '%" alt="">'; }
    return h;
  }
  let CH = '';
  function pawnPos(k) {   // plusieurs pions sur la même case : on les décale un peu
    const p = P[k].pos, same = P.map((q, i) => q.pos === p ? i : -1).filter(i => i >= 0), j = same.indexOf(k), n = same.length;
    const [x, y] = CASES[p]; const dx = n > 1 ? (j - (n - 1) / 2) * 3.2 : 0; return [x + dx, y];
  }
  function draw() {
    if (!CH) CH = caseHtml();
    let pw = ''; P.forEach((q, k) => { const [x, y] = pawnPos(k); pw += '<img class="pw' + (k === 0 ? ' me' : '') + '" id="oiePw' + k + '" src="' + pawn(q.c) + '" style="left:' + x + '%;top:' + y + '%" alt="">'; });
    const can = human(turn) && !busy && !over;
    frame('<div class="msg">' + msg + '</div><div class="bd">' + CH + pw + '</div>'
      + '<div class="bar"><div class="who">' + P.map((q, k) => '<span class="' + (k === turn && !over ? 't' : '') + '">' + bust(k) + '<img src="' + pawn(q.c) + '" alt="">' + NAMES[k] + '</span>').join('') + '</div>'
      + '<button class="die' + (can ? ' can' : '') + '" data-a="roll" aria-label="Lancer le dé"><img src="assets/oie/d' + dieV + '.png?v=1" alt=""></button></div>'
      + (over ? '<button class="go" data-a="again">Rejouer</button> <button class="go" data-a="other" style="opacity:.8">Autres joueurs</button>' : ''));
  }
  const movePw = k => { const el = document.getElementById('oiePw' + k); if (!el) return; P.forEach((q, i) => { const e2 = document.getElementById('oiePw' + i); if (e2) { const [x, y] = pawnPos(i); e2.style.left = x + '%'; e2.style.top = y + '%'; } }); el.classList.remove('hop'); void el.offsetWidth; el.classList.add('hop'); };
  const setMsg = t => { msg = t; const m = ov.querySelector('.msg'); if (m) m.textContent = t; };
  function walk(k, steps, done) {   // le pion avance (ou recule) case par case
    const dir = steps > 0 ? 1 : -1; let left = Math.abs(steps);
    const step = () => { if (!left || (dir > 0 && P[k].pos >= LAST) || (dir < 0 && P[k].pos <= 0)) return done();
      P[k].pos += dir; left--; movePw(k); try { blip && blip(560 + P[k].pos * 4, .04, 'sine', .04); } catch (e) {} setTimeout(step, 260); };
    step();
  }
  function roll() {
    if (busy || over) return; busy = true; draw();
    const die = ov.querySelector('.die'); die.classList.add('roll'); let n = 0;
    const iv = setInterval(() => { dieV = 1 + Math.floor(Math.random() * 6); const im = die.querySelector('img'); im.src = 'assets/oie/d' + dieV + '.png?v=1'; im.style.transform = 'rotate(' + (n % 2 ? -14 : 14) + 'deg)'; try { blip && blip(300 + n * 20, .03, 'square', .03); } catch (e) {}
      if (++n >= 9) { clearInterval(iv); im.style.transform = ''; die.classList.remove('roll'); const v = dieV;
        setMsg((human(turn) && !multi ? 'Tu fais ' : NAMES[turn] + ' fait ') + v + ' !'); setTimeout(() => walk(turn, v, () => land(turn)), 400); } }, 80);
  }
  function land(k) {
    const q = P[k], who = k ? NAMES[k] : 'Tu';
    if (q.pos >= LAST) { q.pos = LAST; movePw(k); return finish(k); }
    if (LAD[q.pos] !== undefined || VIN[q.pos] !== undefined) { const up = LAD[q.pos] !== undefined; setMsg((multi || k ? NAMES[k] + ' : ' : '') + SPTXT[up ? 'echelle' : 'liane']); try { blip && blip(up ? 700 : 300, .2, 'sine', .06); } catch (e) {}
      return setTimeout(() => { q.pos = up ? LAD[q.pos] : VIN[q.pos]; const el = document.getElementById('oiePw' + k); if (el) el.style.transition = 'left .8s ease,top .8s ease'; movePw(k); setTimeout(() => { if (el) el.style.transition = ''; q.pos >= LAST ? finish(k) : next(false); }, 950); }, 900); }
    const s = SP[q.pos];
    if (!s) return next(false);
    setMsg((multi || k ? NAMES[k] + ' : ' : '') + SPTXT[s]); try { sfx.pick && sfx.pick(); } catch (e) {}
    setTimeout(() => {
      if (s === 'koala') return next(true);
      if (s === 'hamac') { q.skip = 1; return next(false); }
      if (s === 'vague') return walk(k, -3, () => next(false));
      if (s === 'pont') return walk(k, 3, () => q.pos >= LAST ? finish(k) : next(false));
      if (s === 'tourbillon') { q.pos = 0; movePw(k); return setTimeout(() => next(false), 500); }
      if (s === 'feuille') { const nx = Object.keys(SP).map(Number).filter(i => SP[i] === 'feuille' && i > q.pos).sort((a, b) => a - b)[0]; if (nx) return walk(k, nx - q.pos, () => next(false)); return next(false); }
      next(false);
    }, 1300);
  }
  function next(again) {
    if (over) return;
    if (!again) { let t = turn, g = 0; do { t = (t + 1) % P.length; if (P[t].skip) { P[t].skip = 0; setMsg(NAMES[t] + ' fait la sieste et passe son tour.'); continue; } break; } while (++g < 5); turn = t; }
    busy = false;
    setTimeout(() => {
      msg = multi ? (again ? NAMES[turn] + ' rejoue ! Touche le dé.' : 'À ' + NAMES[turn] + ' ! Touche le dé.') : turn === 0 ? (again ? 'Rejoue ! Touche le dé.' : 'À toi ! Touche le dé.') : (again ? NAMES[turn] + ' rejoue…' : 'Au tour de ' + NAMES[turn] + '…');
      draw(); if (!human(turn)) setTimeout(roll, 900);
    }, again ? 300 : 700);
  }
  function finish(k) {
    over = true; busy = false;
    if (multi) { msg = 'Bravo ' + NAMES[k] + ', tu arrives en premier au grand eucalyptus !'; draw(); return; }
    msg = k === 0 ? 'Bravo Myah, tu arrives la première au grand eucalyptus !' : NAMES[k] + ' arrive le premier au grand eucalyptus ! Bien joué quand même.';
    try { const g = k === 0 ? 4 : 1; inv.shell = (inv.shell | 0) + g; save(); renderHud(); if (k === 0 && sfx.star) sfx.star(); say('Tu gagnes ' + g + ' coquillage' + (g > 1 ? 's' : '') + ' !', 3); } catch (e) {}
    draw();
  }
  function open() {
    try { player.mvx = player.mvy = 0; setAnim('idle'); } catch (e) {}
    css();
    if (!ov) {
      ov = document.createElement('div'); ov.id = 'oieOv'; ov.innerHTML = '<div class="dw"></div>'; document.body.appendChild(ov);
      ov.addEventListener('pointerdown', e => {
        e.stopPropagation(); const t = e.target;
        if (t.closest('[data-a="close"]')) { ov.style.display = 'none'; return; }
        if (t.closest('[data-a="again"]')) { if (LASTG) start(LASTG[0], LASTG[1]); else pickScreen(); return; }
        if (t.closest('[data-a="other"]')) { pickScreen(); return; }
        const pk = t.closest('.pick button'); if (pk) { start(+pk.dataset.c); return; }
        if (t.closest('[data-a="roll"]') && P && human(turn)) { e.preventDefault(); roll(); }
      });
    }
    ov.style.display = 'flex'; pickScreen();
  }
  window.openOie = open; window.oieOpen = () => !!ov && ov.style.display === 'flex';
  window._oieP = () => P;
})();
