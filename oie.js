// Jeu de l'oie de l'île Koala : Myah, Mako et Kobi lancent le dé et avancent sur le chemin en spirale jusqu'au grand eucalyptus.
(function () {
  const CASES = [[18.01,44.28],[18.93,38.33],[20.67,32.59],[23.15,27.19],[26.62,22.48],[30.82,18.53],[35.58,15.44],[40.79,13.36],[46.24,12.21],[51.79,11.95],[57.31,12.58],[62.66,14.17],[67.71,16.68],[72.39,19.92],[76.62,23.84],[80.26,28.41],[83.15,33.56],[85.21,39.17],[86.36,45.08],[86.66,51.11],[84.83,56.06],[79.44,57.46],[75.3,59.96],[72.51,65.18],[68.45,69.29],[63.68,72.35],[58.46,74.4],[52.95,75.1],[47.42,74.57],[42.12,72.8],[37.23,69.97],[33.23,65.79],[30.15,60.78],[28.56,55.01],[27.98,49.02],[28.76,43.04],[30.49,37.34],[33.57,32.33],[37.52,28.11],[42.39,25.22],[47.77,23.79],[53.31,23.66],[58.71,25.01],[63.48,28.05],[67.31,32.41],[69.83,37.76],[70.73,43.7],[69.91,49.67],[67.45,55.02],[63.53,59.29],[58.78,62.36],[53.29,63.2],[47.83,62.25],[42.92,59.47],[39.9,54.47],[37.66,48.97],[39.6,43.61]];   // centre de chaque case, en % du plateau (0 = ponton de départ, dernière = arrivée au pied de l'arbre)
  const LAST = CASES.length - 1;
  const COL = ['lilas', 'rose', 'bleu', 'menthe', 'peche', 'jaune'];
  // cases spéciales : feuille = jusqu'à la feuille suivante, koala = rejoue, vague = recule de 3, hamac = passe un tour, pont = avance de 3, tourbillon = retour au départ
  const SP = { 6: 'feuille', 15: 'feuille', 26: 'feuille', 37: 'feuille', 10: 'koala', 22: 'koala', 33: 'koala', 44: 'koala', 13: 'vague', 30: 'vague', 41: 'vague', 19: 'hamac', 50: 'hamac', 8: 'pont', 35: 'pont', 53: 'tourbillon' };
  const SPTXT = { feuille: 'Une feuille d\'eucalyptus : file jusqu\'à la feuille suivante !', koala: 'Le koala saute de joie : rejoue !', vague: 'Une vague ! Recule de 3 cases.', hamac: 'Le hamac… petite sieste : passe ton prochain tour.', pont: 'Le pont : avance de 3 cases !', tourbillon: 'Le tourbillon ! Retour au ponton de départ.' };
  const NAMES = ['Myah', 'Mako', 'Kobi'];
  let ov, P, turn, busy, over, msg, dieV = 1;

  function css() {
    if (document.getElementById('oieCss')) return;
    const st = document.createElement('style'); st.id = 'oieCss';
    st.textContent = '#oieOv{position:fixed;inset:0;z-index:60;display:flex;align-items:center;justify-content:center;background:rgba(30,20,50,.55);font-family:"Trebuchet MS",system-ui,sans-serif;touch-action:manipulation}'
      + '#oieOv .dw{position:relative;width:min(470px,97vw);max-height:97vh;overflow:auto;background:#8fb38a url(assets/fam/mat.jpg?v=1) center/cover;border:4px solid #c9a35a;border-radius:24px;box-shadow:inset 0 0 0 4px #e8d29c,0 10px 30px rgba(40,25,70,.4);padding:10px 8px 12px;color:#4a3b2a;text-align:center}'
      + '#oieOv .x{position:absolute;right:8px;top:8px;width:44px;height:44px;padding:0;border:0;background:none;z-index:9}#oieOv .x img{width:100%;height:100%}'
      + '#oieOv h3{margin:4px 50px 6px;color:#fff;text-shadow:0 1px 3px rgba(0,0,0,.45);font-size:19px}'
      + '#oieOv .msg{background:rgba(255,248,234,.93);border-radius:14px;padding:7px 12px;font-size:15px;margin:0 auto 6px;max-width:94%;min-height:38px;display:flex;align-items:center;justify-content:center}'
      + '#oieOv .bd{position:relative;width:100%;aspect-ratio:800/735;background:url(assets/oie/board.png?v=1) center/100% 100% no-repeat}'
      + '#oieOv .cs{position:absolute;width:5.7%;aspect-ratio:1;transform:translate(-50%,-50%);display:flex;align-items:center;justify-content:center}'
      + '#oieOv .cs img{position:absolute;inset:0;width:100%;height:100%}#oieOv .cs b{position:relative;font-size:clamp(8px,2.3vw,11px);color:#5b4636;text-shadow:0 0 2px #fff}'
      + '#oieOv .cs.sp{width:6.6%}'
      + '#oieOv .pw{position:absolute;width:7.5%;transform:translate(-50%,-88%);transition:left .22s ease,top .22s ease;z-index:5;filter:drop-shadow(0 2px 1px rgba(40,20,10,.35))}'
      + '#oieOv .pw.me{z-index:6}#oieOv .pw.hop{animation:oieHop .22s ease-out}@keyframes oieHop{50%{margin-top:-10px}}'
      + '#oieOv .end{position:absolute;width:12%;aspect-ratio:1;transform:translate(-50%,-50%);border-radius:50%;box-shadow:0 0 0 3px #fff6a8,0 0 18px 6px #ffe36a;animation:oieG 1.4s ease-in-out infinite alternate;pointer-events:none}@keyframes oieG{to{box-shadow:0 0 0 4px #fff6a8,0 0 26px 10px #ffe36a}}'
      + '#oieOv .bar{display:flex;align-items:center;justify-content:space-between;margin:8px 4px 0;gap:6px}'
      + '#oieOv .who{display:flex;gap:6px}#oieOv .who span{display:flex;align-items:center;gap:3px;background:rgba(255,248,234,.8);border-radius:12px;padding:3px 7px;font-size:13px;font-weight:bold;border:2px solid transparent}#oieOv .who span.t{border-color:#e8b93a;background:#fff8ea}#oieOv .who img{height:24px}'
      + '#oieOv .die{width:74px;height:74px;border:0;padding:0;background:none;flex:none}#oieOv .die img{width:100%;height:100%;object-fit:contain;transition:transform .1s}#oieOv .die.can{animation:oieD 1s ease-in-out infinite alternate}@keyframes oieD{to{transform:scale(1.08) rotate(-4deg)}}#oieOv .die.roll img{transform:rotate(18deg)}'
      + '#oieOv .pick{display:grid;grid-template-columns:repeat(3,1fr);gap:12px;margin:12px 20px}#oieOv .pick button{border:0;background:rgba(255,248,234,.85);border-radius:18px;padding:8px;box-shadow:0 0 0 3px #e8d29c}#oieOv .pick img{height:80px}'
      + '#oieOv .go{border:0;border-radius:16px;padding:10px 22px;font-size:18px;font-weight:bold;background:#fff8ea;color:#6b4a2a;box-shadow:0 0 0 3px #c9a35a;margin-top:10px}';
    document.head.appendChild(st);
  }
  const pawn = c => 'assets/oie/k_' + COL[c] + '.png?v=1';
  function frame(inner) { ov.querySelector('.dw').innerHTML = '<button class="x" data-a="close" aria-label="Fermer"><img src="assets/ui/mm/x.png?v=2" alt=""></button><h3>Le parcours de l\'île</h3>' + inner; }
  function pickScreen() { P = null; frame('<div class="msg">Choisis ton pion koala</div><div class="pick">' + COL.map((c, i) => '<button data-c="' + i + '"><img src="' + pawn(i) + '" alt=""></button>').join('') + '</div>'); }
  function start(c) {
    const others = [0, 1, 2, 3, 4, 5].filter(k => k !== c).sort(() => Math.random() - .5);
    P = [{ c, pos: 0, skip: 0 }, { c: others[0], pos: 0, skip: 0 }, { c: others[1], pos: 0, skip: 0 }];
    turn = 0; busy = false; over = false; msg = 'À toi ! Touche le dé pour le lancer.'; draw();
  }
  function caseHtml() {
    let h = '';
    for (let i = 1; i < LAST; i++) { const [x, y] = CASES[i], s = SP[i];
      h += '<div class="cs' + (s ? ' sp' : '') + '" style="left:' + x + '%;top:' + y + '%"><img src="assets/oie/' + (s ? 's_' + s : 'c_' + COL[i % 6]) + '.png?v=1" alt="">' + (s ? '' : '<b>' + i + '</b>') + '</div>'; }
    const e = CASES[LAST]; h += '<div class="end" style="left:' + e[0] + '%;top:' + e[1] + '%"></div>';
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
    const can = turn === 0 && !busy && !over;
    frame('<div class="msg">' + msg + '</div><div class="bd">' + CH + pw + '</div>'
      + '<div class="bar"><div class="who">' + P.map((q, k) => '<span class="' + (k === turn && !over ? 't' : '') + '"><img src="' + pawn(q.c) + '" alt="">' + NAMES[k] + '</span>').join('') + '</div>'
      + '<button class="die' + (can ? ' can' : '') + '" data-a="roll" aria-label="Lancer le dé"><img src="assets/oie/d' + dieV + '.png?v=1" alt=""></button></div>'
      + (over ? '<button class="go" data-a="again">Rejouer</button>' : ''));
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
        setMsg((turn ? NAMES[turn] + ' fait ' : 'Tu fais ') + v + ' !'); setTimeout(() => walk(turn, v, () => land(turn)), 400); } }, 80);
  }
  function land(k) {
    const q = P[k], who = k ? NAMES[k] : 'Tu';
    if (q.pos >= LAST) { q.pos = LAST; movePw(k); return finish(k); }
    const s = SP[q.pos];
    if (!s) return next(false);
    setMsg((k ? NAMES[k] + ' : ' : '') + SPTXT[s]); try { sfx.pick && sfx.pick(); } catch (e) {}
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
    if (!again) { let t = turn, g = 0; do { t = (t + 1) % 3; if (P[t].skip) { P[t].skip = 0; setMsg(NAMES[t] + ' fait la sieste et passe son tour.'); continue; } break; } while (++g < 4); turn = t; }
    busy = false;
    setTimeout(() => {
      msg = turn === 0 ? (again ? 'Rejoue ! Touche le dé.' : 'À toi ! Touche le dé.') : (again ? NAMES[turn] + ' rejoue…' : 'Au tour de ' + NAMES[turn] + '…');
      draw(); if (turn !== 0) setTimeout(roll, 900);
    }, again ? 300 : 700);
  }
  function finish(k) {
    over = true; busy = false;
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
        if (t.closest('[data-a="again"]')) { pickScreen(); return; }
        const pk = t.closest('.pick button'); if (pk) { start(+pk.dataset.c); return; }
        if (t.closest('[data-a="roll"]') && P && turn === 0) { e.preventDefault(); roll(); }
      });
    }
    ov.style.display = 'flex'; pickScreen();
  }
  window.openOie = open; window.oieOpen = () => !!ov && ov.style.display === 'flex';
  window._oieP = () => P;
})();
