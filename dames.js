// Jeu de dames (île Koala) : Myah contre Kobi. Version simple pour enfants :
// plateau 8×8, 12 pions chacun, on avance en diagonale ; on saute un pion adverse pour le prendre (aussi en arrière),
// on peut enchaîner les sauts. Un pion qui arrive au bout devient une reine (koala couronné) : elle avance et recule d'une case.
(function () {
  const COL = [['lilas', '#c9b3e0'], ['rose', '#f2a7b8'], ['bleu', '#a9d2f0'], ['menthe', '#a5dcc0'], ['peche', '#f7bf9f'], ['jaune', '#f5dc8e']];
  const N = 8, GRID = { l: 6.63, t: 6.46, w: 86.5, h: 85.5 };
  let BU = ['', ''], humans = false, NM = ['Myah', 'Kobi'], B, turn, sel, chain, ov, myC = 0, okC = 3, over, busy, msg, last;
  const img = (q, c) => 'assets/dames/' + (q ? 'q_' : 'p_') + COL[c][0] + '.png?v=1';
  const dark = (r, c) => (r + c) % 2 === 1;
  const inB = (r, c) => r >= 0 && r < N && c >= 0 && c < N;
  // une case : null, ou { p: 0 (Myah, en bas) | 1 (Kobi, en haut), q: reine }
  const dirs = (pc) => pc.q ? [[1, 1], [1, -1], [-1, 1], [-1, -1]] : pc.p === 0 ? [[-1, 1], [-1, -1]] : [[1, 1], [1, -1]];
  const ALL = [[1, 1], [1, -1], [-1, 1], [-1, -1]];
  function jumps(r, c) { const pc = B[r][c], out = []; if (!pc) return out; ALL.forEach(([dr, dc]) => { const mr = r + dr, mc = c + dc, tr = r + 2 * dr, tc = c + 2 * dc; if (inB(tr, tc) && !B[tr][tc] && B[mr][mc] && B[mr][mc].p !== pc.p) out.push([tr, tc, mr, mc]); }); return out; }
  function steps(r, c) { const pc = B[r][c], out = []; if (!pc) return out; dirs(pc).forEach(([dr, dc]) => { const tr = r + dr, tc = c + dc; if (inB(tr, tc) && !B[tr][tc]) out.push([tr, tc]); }); return out; }
  const moves = (r, c) => chain ? jumps(r, c) : jumps(r, c).concat(steps(r, c));
  const pieces = p => { const o = []; for (let r = 0; r < N; r++) for (let c = 0; c < N; c++) if (B[r][c] && B[r][c].p === p) o.push([r, c]); return o; };
  const canMove = p => pieces(p).some(([r, c]) => jumps(r, c).length || steps(r, c).length);

  function css() {
    if (document.getElementById('damCss')) return;
    const st = document.createElement('style'); st.id = 'damCss';
    st.textContent = '#damOv{position:fixed;inset:0;z-index:60;display:flex;align-items:center;justify-content:center;background:rgba(30,20,50,.55);font-family:"Trebuchet MS",system-ui,sans-serif;touch-action:manipulation}'
      + '#damOv .dw{position:relative;width:min(460px,96vw);max-height:96vh;overflow:auto;background:#8fb38a url(assets/fam/mat.jpg?v=1) center/cover;border:4px solid #c9a35a;border-radius:24px;box-shadow:inset 0 0 0 4px #e8d29c,0 10px 30px rgba(40,25,70,.4);padding:12px 10px 14px;color:#4a3b2a;text-align:center}'
      + '#damOv .dw::before{content:"";position:absolute;inset:7px;border:2px dashed #ecd9a0;border-radius:18px;pointer-events:none}'
      + '#damOv .x{position:absolute;right:8px;top:8px;width:44px;height:44px;padding:0;border:0;background:none;z-index:3}#damOv .x img{width:100%;height:100%}'
      + '#damOv .hd{display:flex;align-items:center;justify-content:center;gap:10px;margin:2px 50px 6px}#damOv .hd img{height:64px}#damOv .hd b{font-size:18px;color:#fff;text-shadow:0 1px 3px rgba(0,0,0,.45)}'
      + '#damOv .msg{background:rgba(255,248,234,.92);border-radius:14px;padding:7px 12px;font-size:16px;margin:0 auto 8px;max-width:92%;min-height:20px}'
      + '#damOv .bd{position:relative;width:100%;aspect-ratio:800/758;background:url(assets/dames/board.png?v=1) center/100% 100% no-repeat}'
      + '#damOv .sq{position:absolute;width:' + (GRID.w / N) + '%;height:' + (GRID.h / N) + '%;display:flex;align-items:center;justify-content:center}'
      + '#damOv .sq img{width:88%;height:88%;object-fit:contain;pointer-events:none;transition:transform .15s;filter:drop-shadow(0 2px 2px rgba(60,30,10,.35))}'
      + '#damOv .sq.s img{transform:translateY(-4px) scale(1.06);filter:drop-shadow(0 0 6px #fff6a8) drop-shadow(0 3px 2px rgba(60,30,10,.35))}'
      + '#damOv .sq.t::after{content:"";position:absolute;width:42%;height:42%;border-radius:50%;background:rgba(255,246,168,.55);box-shadow:0 0 0 3px #fff6a8,0 0 12px #ffe36a;animation:damP 1s ease-in-out infinite alternate}@keyframes damP{to{transform:scale(1.15)}}'
      + '#damOv .sq.l{box-shadow:inset 0 0 0 3px rgba(255,246,168,.7)}'
      + '#damOv .sc{display:flex;justify-content:space-between;margin:8px 6px 0;color:#fff;font-weight:bold;text-shadow:0 1px 2px rgba(0,0,0,.45);font-size:15px}#damOv .sc span{display:flex;align-items:center;gap:5px}#damOv .sc img{width:24px}#damOv .sc img.bu{width:38px;height:38px;object-fit:contain}'
      + '#damOv .go{border:0;border-radius:16px;padding:10px 22px;font-size:18px;font-weight:bold;background:#fff8ea;color:#6b4a2a;box-shadow:0 0 0 3px #c9a35a;margin-top:10px}'
      + '#damOv .pick{display:grid;grid-template-columns:repeat(3,1fr);gap:12px;margin:10px 20px}#damOv .pick button{border:0;background:rgba(255,248,234,.85);border-radius:18px;padding:8px;box-shadow:0 0 0 3px #e8d29c}#damOv .pick img{width:72px;height:72px;object-fit:contain}';
    document.head.appendChild(st);
  }
  let PORT = null;
  function okaiPortrait(cb) {   // le haut d'Kobi, découpé dans la planche des habitants
    if (PORT) return cb(PORT); const a = new Image(); a.onload = () => { const c = document.createElement('canvas'); c.width = 156; c.height = 150; c.getContext('2d').drawImage(a, 707, 0, 156, 150, 0, 0, 156, 150); PORT = c.toDataURL(); cb(PORT); }; a.src = 'assets/kob_npcs.png?v=46';
  }

  function frame(inner) {
    ov.querySelector('.dw').innerHTML = '<button class="x" data-a="close" aria-label="Fermer"><img src="assets/ui/mm/x.png?v=2" alt=""></button>'
      + '<div class="hd">' + (PORT && !(humans && B) ? '<img src="' + PORT + '" alt="">' : '') + '<b>' + (humans && B ? 'Les dames' : 'Les dames avec Kobi') + '</b></div>' + inner;
  }
  function pickScreen() { B = null; gameSetup(frame, { max: 2, chars: true, img: c => img(0, c), bot: 'Kobi', what: 'la couleur de tes pions' }, (pl, h) => start(pl, h)); }
  let LAST = null;
  function start(pl, h) { LAST = [pl, h];
    humans = h > 1; myC = pl[0].c; okC = humans ? pl[1].c : [3, 2, 4, 1, 2, 0][myC]; NM = humans ? [pl[0].name, pl[1].name] : ['Myah', 'Kobi']; BU = humans ? [pl[0].bu, pl[1].bu] : [charBust('myah'), charBust('tobi')];
    B = []; for (let r = 0; r < N; r++) { B.push([]); for (let k = 0; k < N; k++) B[r].push(dark(r, k) && r < 3 ? { p: 1 } : dark(r, k) && r > 4 ? { p: 0 } : null); }
    turn = 0; sel = null; chain = null; over = false; busy = false; last = null; msg = (humans ? 'À ' + NM[0] + ' ! ' : 'À toi ! ') + 'Touche un de tes pions.'; draw();
  }
  function draw() {
    const tg = sel ? moves(sel[0], sel[1]).map(m => m[0] + ',' + m[1]) : [];
    let h = '';
    for (let r = 0; r < N; r++) for (let c = 0; c < N; c++) {
      if (!dark(r, c)) continue; const pc = B[r][c];
      const cls = (sel && sel[0] === r && sel[1] === c ? ' s' : '') + (tg.includes(r + ',' + c) ? ' t' : '') + (last && last.some(q => q[0] === r && q[1] === c) ? ' l' : '');
      h += '<div class="sq' + cls + '" data-r="' + r + '" data-c="' + c + '" style="left:' + (GRID.l + c * GRID.w / N) + '%;top:' + (GRID.t + r * GRID.h / N) + '%">' + (pc ? '<img src="' + img(pc.q, pc.p ? okC : myC) + '" alt="">' : '') + '</div>';
    }
    const n0 = pieces(0).length, n1 = pieces(1).length;
    frame('<div class="msg">' + msg + '</div><div class="bd">' + h + '</div>'
      + '<div class="sc"><span><img class="bu" src="' + BU[0] + '" alt=""><img src="' + img(0, myC) + '" alt="">' + NM[0] + ' : ' + n0 + '</span><span>' + NM[1] + ' : ' + n1 + '<img src="' + img(0, okC) + '" alt=""><img class="bu" src="' + BU[1] + '" alt=""></span></div>'
      + (over ? '<button class="go" data-a="again">Rejouer</button> <button class="go" data-a="other" style="opacity:.8">Autres joueurs</button>' : ''));
  }
  function doMove(r, c, m) {   // déplace le pion (r,c) selon m = [tr, tc, (mr, mc)] ; renvoie true si le même joueur doit continuer à sauter
    const pc = B[r][c]; B[r][c] = null; B[m[0]][m[1]] = pc; last = [[r, c], [m[0], m[1]]];
    let took = false; if (m.length > 2) { B[m[2]][m[3]] = null; took = true; try { blip && blip(520, .09, 'triangle', .07); } catch (e) {} } else { try { blip && blip(700, .05, 'sine', .05); } catch (e) {} }
    let crowned = false; if (!pc.q && ((pc.p === 0 && m[0] === 0) || (pc.p === 1 && m[0] === N - 1))) { pc.q = 1; crowned = true; try { sfx.star && sfx.star(); } catch (e) {} }
    if (took && !crowned && jumps(m[0], m[1]).length) { chain = [m[0], m[1]]; return { again: true, crowned }; }
    chain = null; return { again: false, crowned, took };
  }
  function endTurn() {
    if (!pieces(1).length || !canMove(1)) return finish(0);
    if (!pieces(0).length || !canMove(0)) return finish(1);
    turn = 1 - turn; sel = null;
    if (humans) { msg = 'À ' + NM[turn] + ' !'; draw(); return; }
    if (turn === 1) { msg = 'Kobi réfléchit…'; draw(); busy = true; setTimeout(bot, 900); }
    else { msg = 'À toi !'; draw(); }
  }
  function finish(w) {
    over = true; busy = false; sel = null;
    if (humans) { msg = 'Bravo ' + NM[w] + ', tu as gagné !'; draw(); return; }
    if (w === 0 && window.kobiWin) kobiWin();
    msg = w === 0 ? 'Bravo Myah, tu as gagné ! Kobi te félicite.' : 'Kobi a gagné cette fois. On rejoue ?';
    try { const g = w === 0 ? 5 : 2; inv.shell = (inv.shell | 0) + g; save(); renderHud(); say('Tu gagnes ' + g + ' coquillages !', 3); } catch (e) {}
    draw();
  }
  // Kobi : prend s'il peut (le plus de pions possible), sinon évite de se faire prendre, sinon avance
  function danger(r, c) { const pc = B[r][c]; return ALL.some(([dr, dc]) => { const ar = r + dr, ac = c + dc, br = r - dr, bc = c - dc; return inB(ar, ac) && inB(br, bc) && B[ar][ac] && B[ar][ac].p !== pc.p && !B[br][bc] && (B[ar][ac].q || (B[ar][ac].p === 0 ? dr === 1 : dr === -1)); }); }
  function bot() {
    if (!ov || ov.style.display === 'none' || over) return;
    const src = chain ? [chain] : pieces(1); let opts = [];
    src.forEach(([r, c]) => (chain ? jumps(r, c) : jumps(r, c).concat(steps(r, c))).forEach(m => opts.push([r, c, m])));
    if (!opts.length) return finish(0);
    const score = ([r, c, m]) => { let s = Math.random(); if (m.length > 2) s += 10; const pc = B[r][c]; const save = B[m[0]][m[1]]; B[r][c] = null; B[m[0]][m[1]] = pc; const cap = m.length > 2 ? B[m[2]][m[3]] : null; if (cap) B[m[2]][m[3]] = null; if (danger(m[0], m[1])) s -= 4; if (!pc.q && m[0] === N - 1) s += 5; if (!pc.q) s += m[0] * .15; B[r][c] = pc; B[m[0]][m[1]] = save; if (cap) B[m[2]][m[3]] = cap; return s; };
    opts.sort((a, b) => score(b) - score(a));
    const [r, c, m] = opts[0]; const res = doMove(r, c, m);
    msg = res.crowned ? 'Kobi a une reine !' : res.took || m.length > 2 ? 'Kobi prend un de tes pions !' : 'À toi !';
    draw();
    if (res.again) { setTimeout(bot, 800); return; }
    busy = false; setTimeout(endTurn, 300);
  }
  function tap(r, c) {
    if (over || busy || (!humans && turn !== 0)) return;
    const pc = B[r][c];
    if (pc && pc.p === turn && !chain) { sel = sel && sel[0] === r && sel[1] === c ? null : [r, c]; msg = sel ? (moves(r, c).length ? 'Touche une case qui brille.' : 'Ce pion ne peut pas bouger.') : 'À toi !'; try { sfx.pick && sfx.pick(); } catch (e) {} draw(); return; }
    if (!sel) return;
    const m = moves(sel[0], sel[1]).find(q => q[0] === r && q[1] === c); if (!m) return;
    const res = doMove(sel[0], sel[1], m);
    if (res.again) { sel = [r, c]; msg = 'Encore un saut ! Continue.'; draw(); return; }
    msg = res.crowned ? 'Ton pion devient une reine !' : m.length > 2 ? 'Bien joué, tu as pris un pion !' : '';
    sel = null; draw(); setTimeout(endTurn, res.crowned || m.length > 2 ? 700 : 200);
  }

  function open() {
    try { player.mvx = player.mvy = 0; setAnim('idle'); } catch (e) {}
    css();
    if (!ov) {
      ov = document.createElement('div'); ov.id = 'damOv'; ov.innerHTML = '<div class="dw"></div>'; document.body.appendChild(ov);
      ov.addEventListener('pointerdown', e => {
        e.stopPropagation(); const t = e.target;
        if (t.closest('[data-a="close"]')) { ov.style.display = 'none'; return; }
        if (t.closest('[data-a="again"]')) { if (LAST) start(LAST[0], LAST[1]); else pickScreen(); return; }
        if (t.closest('[data-a="other"]')) { pickScreen(); return; }
        const pk = t.closest('.pick button'); if (pk) { start(+pk.dataset.c); return; }
        const s = t.closest('.sq'); if (s) { e.preventDefault(); tap(+s.dataset.r, +s.dataset.c); }
      });
    }
    ov.style.display = 'flex'; pickScreen(); okaiPortrait(() => {});
  }
  window.damOpen = () => !!ov && ov.style.display === 'flex';
  window.openDames = open;
  window.damPropose = function () {
    css(); const d = document.createElement('div'); d.id = 'famAsk';
    d.innerHTML = '<div class="c" style="background:linear-gradient(180deg,#f6ecdb,#ecdcc0);border:3px solid #c9a35a;border-radius:20px;padding:16px;text-align:center;width:min(320px,86vw);font-family:Trebuchet MS,system-ui,sans-serif;color:#4a3b2a"><b>Une partie de dames, Myah ?</b><div style="margin:10px 0"><img src="' + img(1, 0) + '" style="width:54px"> <img src="' + img(0, 3) + '" style="width:54px"></div>'
      + '<button data-i="1" style="border:0;border-radius:14px;padding:9px 18px;margin:0 5px;font-size:17px;font-weight:bold;background:#fff8ea;color:#6b4a2a;box-shadow:0 0 0 3px #c9a35a">Jouer</button><button data-i="0" style="border:0;border-radius:14px;padding:9px 18px;margin:0 5px;font-size:17px;font-weight:bold;background:#fff8ea;color:#6b4a2a;box-shadow:0 0 0 3px #c9a35a;opacity:.75">Plus tard</button></div>';
    d.style.cssText = 'position:fixed;inset:0;z-index:61;display:flex;align-items:center;justify-content:center;background:rgba(30,20,50,.35)';
    d.addEventListener('pointerdown', e => { e.stopPropagation(); const b = e.target.closest('button'); if (!b) return; e.preventDefault(); d.remove(); if (b.dataset.i === '1') open(); });
    document.body.appendChild(d);
  };
  window._damB = () => B; window._damDraw = () => draw();
})();
