// Solitaire des perles : plateau triangulaire de 15 trous (version simplifiée).
// Une perle saute par-dessus une voisine pour aller dans un trou vide ; la perle sautée part.
// But : n'en garder qu'une seule.
(function () {
  const N = 5, DIRS = [[0, 1], [0, -1], [1, 0], [-1, 0], [1, 1], [-1, -1]];
  let board, sel, hist, ov, startHole = 0;
  const ok = (r, c) => r >= 0 && r < N && c >= 0 && c <= r;
  const count = () => board.flat().filter(Boolean).length;
  const movesFrom = (r, c) => DIRS.map(([dr, dc]) => [r + dr, c + dc, r + 2 * dr, c + 2 * dc])
    .filter(([mr, mc, tr, tc]) => ok(tr, tc) && board[mr][mc] && !board[tr][tc]);
  const anyMove = () => { for (let r = 0; r < N; r++) for (let c = 0; c <= r; c++) if (board[r][c] && movesFrom(r, c).length) return true; return false; };

  function css() {
    const st = document.createElement('style');
    st.textContent = '#solOv{position:fixed;inset:0;z-index:60;display:flex;align-items:center;justify-content:center;background:rgba(30,20,50,.5);font-family:Swa,"Trebuchet MS",system-ui,sans-serif;touch-action:manipulation}'
      + '#solOv .sc{position:relative;width:min(420px,94vw,calc(96vh * .5586));aspect-ratio:720/1289;background:url(assets/sol/table.jpg?v=1) center/cover;border-radius:22px;box-shadow:0 10px 30px rgba(40,25,70,.45);overflow:hidden;text-align:center;color:#4a3b2a}'
      + '#solOv .tp{position:absolute;left:50%;top:3%;transform:translateX(-50%);background:rgba(255,248,234,.88);border-radius:16px;padding:4px 16px 5px;white-space:nowrap;box-shadow:0 2px 6px rgba(80,50,30,.15)}#solOv h3{margin:0;font-size:20px;color:#6b4a2a}#solOv .ct{font-size:14px}#solOv .bd{position:absolute!important;left:8%;top:37%;width:84%!important}#solOv .end{position:absolute;left:8%;right:8%;top:72%;margin:0!important}#solOv .end:empty{display:none}#solOv .end{background:rgba(255,248,234,.9);border-radius:14px;padding:6px}#solOv .bt{position:absolute;left:0;right:0;bottom:3%;margin:0!important}'
      + '#solOv .x{position:absolute;right:8px;top:8px;width:46px;height:46px;padding:0;border:0;background:none}'
      + '#solOv .bd{position:relative;margin:0 auto;width:100%;aspect-ratio:900/686;background:url(assets/sol/board.png) center/100% 100% no-repeat}'
      + '#solOv .h{position:absolute;width:11.5%;aspect-ratio:1;transform:translate(-50%,-50%);border-radius:50%;display:flex;align-items:center;justify-content:center;transition:box-shadow .15s}'
      + '#solOv .h img{width:96%;height:96%;object-fit:contain;transition:transform .15s;pointer-events:none}'
      + '#solOv .h.s img{transform:translateY(-3px);filter:drop-shadow(0 0 7px #fff3a0) drop-shadow(0 0 3px #fff)}'
      + '#solOv .h.t::after{content:"";position:absolute;left:50%;top:50%;width:76%;height:76%;transform:translate(-50%,-50%);border-radius:50%;box-shadow:0 0 0 3px #fff6a8,0 0 12px 2px #ffe36a;animation:solGl 1.2s ease-in-out infinite alternate}@keyframes solGl{from{opacity:.65}to{opacity:1}}#solOv .fx{position:absolute;width:12%;pointer-events:none;animation:solFx 1.6s ease-out forwards}@keyframes solFx{0%{transform:translate(-50%,-50%) scale(.3);opacity:0}25%{opacity:1}100%{transform:translate(-50%,-180%) scale(1.1);opacity:0}}'
      + '#solOv .bt{display:flex;gap:12px;justify-content:center;margin-top:12px}#solOv .bt button{width:64px;height:64px;padding:0;border:0;background:none}#solOv .bt img,#solOv .x img{width:100%;height:100%;object-fit:contain;pointer-events:none}'
      + '#solOv .end{margin-top:10px;font-size:17px;font-weight:bold;color:#7a4fa0;min-height:22px}';
    document.head.appendChild(st);
  }

  function reset() {
    board = []; for (let r = 0; r < N; r++) board.push(Array.from({ length: r + 1 }, () => 1 + Math.floor(Math.random() * 6)));
    const holes = [[0, 0], [2, 1], [4, 2]]; const [hr, hc] = holes[startHole++ % holes.length]; board[hr][hc] = 0;
    sel = null; hist = []; draw();
  }

  function pos(r, c) { return [50.1 + (c - r / 2) * 15.1, 21.8 + r * 13.5]; }

  function draw() {
    const targets = sel ? movesFrom(sel[0], sel[1]).map(m => m[2] + ',' + m[3]) : [];
    let h = '';
    for (let r = 0; r < N; r++) for (let c = 0; c <= r; c++) {
      const [x, y] = pos(r, c), cls = (sel && sel[0] === r && sel[1] === c ? ' s' : '') + (targets.includes(r + ',' + c) ? ' t' : '');
      h += '<div class="h' + cls + '" data-r="' + r + '" data-c="' + c + '" style="left:' + x + '%;top:' + y + '%">' + (board[r][c] ? '<img src="assets/sol/p' + (board[r][c] - 1) + '.png" alt="">' : '') + '</div>';
    }
    const n = count(), done = !anyMove();
    let end = '';
    if (done) end = n === 1 ? 'Bravo ! Une seule perle !' : n <= 3 ? 'Très bien ! Il reste ' + n + ' perles.' : 'Plus de saut possible. Réessaie !';
    ov.querySelector('.bd').innerHTML = h;
    ov.querySelector('.ct').textContent = 'Perles : ' + n;
    ov.querySelector('.end').textContent = end;
    if (done && !draw.paid && n <= 3) { draw.paid = true; reward(n); }
  }

  function burst() { const bd = ov.querySelector('.bd'); for (let i = 0; i < 10; i++) setTimeout(() => { const f = document.createElement('img'); f.className = 'fx'; f.src = 'assets/sol/fx' + (i % 4) + '.png'; f.style.left = (15 + Math.random() * 70) + '%'; f.style.top = (30 + Math.random() * 55) + '%'; bd.appendChild(f); setTimeout(() => f.remove(), 1700); }, i * 120); }
  function reward(n) {
    burst();
    try { const g = n === 1 ? 5 : 2; inv.shell = (inv.shell | 0) + g; save(); renderHud(); sfx.star && sfx.star(); say('Tu gagnes ' + g + ' coquillages !', 3); } catch (e) {}
  }

  function tap(r, c) {
    if (board[r][c]) { sel = sel && sel[0] === r && sel[1] === c ? null : [r, c]; try { sfx.pick && sfx.pick(); } catch (e) {} draw(); return; }
    if (!sel) return;
    const m = movesFrom(sel[0], sel[1]).find(m => m[2] === r && m[3] === c);
    if (!m) { sel = null; draw(); return; }
    hist.push(board.map(row => row.slice()));
    const col = board[sel[0]][sel[1]]; board[sel[0]][sel[1]] = 0; board[m[0]][m[1]] = 0; board[r][c] = col;
    sel = movesFrom(r, c).length ? [r, c] : null;
    try { blip && blip(520 + (15 - count()) * 30, .08, 'sine', .06); } catch (e) {}
    draw();
  }

  window.openSolitaire = function () {
    try { player.mvx = player.mvy = 0; setAnim('idle'); } catch (e) {}
    const mm = document.getElementById('miniMenu'); if (mm) mm.style.display = 'none';
    if (!ov) {
      css(); ov = document.createElement('div'); ov.id = 'solOv';
      ov.innerHTML = '<div class="sc"><button class="x" aria-label="Fermer"><img src="assets/sol/close.png" alt=""></button><div class="tp"><h3>Solitaire des perles</h3><div class="ct"></div></div><div class="bd"></div><div class="end"></div>'
        + '<div class="bt"><button class="u" aria-label="Annuler"><img src="assets/sol/undo.png" alt=""></button><button class="r" aria-label="Recommencer"><img src="assets/sol/redo.png" alt=""></button></div></div>';
      document.body.appendChild(ov);
      ov.addEventListener('pointerdown', e => {
        e.stopPropagation();
        const h = e.target.closest('.h'); if (h) { e.preventDefault(); tap(+h.dataset.r, +h.dataset.c); return; }
        if (e.target.closest('.x')) { ov.style.display = 'none'; return; }
        if (e.target.closest('.u')) { if (hist.length) { board = hist.pop(); sel = null; draw(); } return; }
        if (e.target.closest('.r')) { draw.paid = false; reset(); }
      });
    }
    ov.style.display = 'flex'; draw.paid = false; reset();
  };
  window.solOpen = () => !!ov && ov.style.display === 'flex';
})();
