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
    st.textContent = '#solOv{position:fixed;inset:0;z-index:60;display:flex;align-items:center;justify-content:center;background:rgba(30,20,50,.5);font-family:"Trebuchet MS",system-ui,sans-serif;touch-action:manipulation}'
      + '#solOv .sc{position:relative;width:min(420px,94vw);max-height:96vh;overflow:auto;background:linear-gradient(180deg,#f6ecdb,#ecdcc0);border:3px solid #c9a35a;border-radius:24px;box-shadow:inset 0 0 0 5px #f6ecdb,inset 0 0 0 7px #dcbf80,0 10px 30px rgba(40,25,70,.4);padding:16px 14px 14px;text-align:center;color:#4a3b2a}'
      + '#solOv h3{margin:2px 0 4px;font-size:22px;color:#6b4a2a}#solOv .ct{font-size:15px;margin-bottom:8px}'
      + '#solOv .x{position:absolute;right:10px;top:10px;width:40px;height:40px;border-radius:50%;border:2px solid #c9a35a;background:#fff8ea;font-size:20px;color:#6b4a2a}'
      + '#solOv .bd{position:relative;margin:0 auto;width:100%;aspect-ratio:1/0.9;background:radial-gradient(ellipse at 50% 40%,#e9c48c,#c8945a);border-radius:18px;box-shadow:inset 0 3px 10px rgba(80,40,10,.35)}'
      + '#solOv .h{position:absolute;width:15%;aspect-ratio:1;transform:translate(-50%,-50%);border-radius:50%;background:radial-gradient(circle at 50% 35%,#7a4c24,#a8743f);box-shadow:inset 0 3px 5px rgba(0,0,0,.45);display:flex;align-items:center;justify-content:center;transition:box-shadow .15s}'
      + '#solOv .h img{width:96%;height:96%;object-fit:contain;transition:transform .15s;pointer-events:none}'
      + '#solOv .h.s img{transform:scale(1.18) translateY(-4px);filter:drop-shadow(0 0 6px #fff6a8)}'
      + '#solOv .h.t{box-shadow:inset 0 3px 5px rgba(0,0,0,.45),0 0 0 4px #fff6a8,0 0 14px #ffe36a}'
      + '#solOv .bt{display:flex;gap:12px;justify-content:center;margin-top:12px}#solOv .bt button{min-width:64px;height:52px;border-radius:16px;border:2px solid #c9a35a;background:#fff8ea;font-size:28px;color:#6b4a2a}'
      + '#solOv .end{margin-top:10px;font-size:17px;font-weight:bold;color:#7a4fa0;min-height:22px}';
    document.head.appendChild(st);
  }

  function reset() {
    board = []; for (let r = 0; r < N; r++) board.push(Array(r + 1).fill(true));
    const holes = [[0, 0], [2, 1], [4, 2]]; const [hr, hc] = holes[startHole++ % holes.length]; board[hr][hc] = false;
    sel = null; hist = []; draw();
  }

  function pos(r, c) { return [50 + (c - r / 2) * 18, 11 + r * 19.5]; }

  function draw() {
    const targets = sel ? movesFrom(sel[0], sel[1]).map(m => m[2] + ',' + m[3]) : [];
    let h = '';
    for (let r = 0; r < N; r++) for (let c = 0; c <= r; c++) {
      const [x, y] = pos(r, c), cls = (sel && sel[0] === r && sel[1] === c ? ' s' : '') + (targets.includes(r + ',' + c) ? ' t' : '');
      h += '<div class="h' + cls + '" data-r="' + r + '" data-c="' + c + '" style="left:' + x + '%;top:' + y + '%">' + (board[r][c] ? '<img src="assets/spr/perle.png" alt="">' : '') + '</div>';
    }
    const n = count(), done = !anyMove();
    let end = '';
    if (done) end = n === 1 ? 'Bravo ! Une seule perle !' : n <= 3 ? 'Très bien ! Il reste ' + n + ' perles.' : 'Plus de saut possible. Réessaie !';
    ov.querySelector('.bd').innerHTML = h;
    ov.querySelector('.ct').textContent = 'Perles : ' + n;
    ov.querySelector('.end').textContent = end;
    if (done && !draw.paid && n <= 3) { draw.paid = true; reward(n); }
  }

  function reward(n) {
    try { const g = n === 1 ? 5 : 2; inv.shell = (inv.shell | 0) + g; save(); renderHud(); sfx.star && sfx.star(); say('Tu gagnes ' + g + ' coquillages !', 3); } catch (e) {}
  }

  function tap(r, c) {
    if (board[r][c]) { sel = sel && sel[0] === r && sel[1] === c ? null : [r, c]; try { sfx.pick && sfx.pick(); } catch (e) {} draw(); return; }
    if (!sel) return;
    const m = movesFrom(sel[0], sel[1]).find(m => m[2] === r && m[3] === c);
    if (!m) { sel = null; draw(); return; }
    hist.push(board.map(row => row.slice()));
    board[sel[0]][sel[1]] = false; board[m[0]][m[1]] = false; board[r][c] = true;
    sel = movesFrom(r, c).length ? [r, c] : null;
    try { blip && blip(520 + (15 - count()) * 30, .08, 'sine', .06); } catch (e) {}
    draw();
  }

  window.openSolitaire = function () {
    try { player.mvx = player.mvy = 0; setAnim('idle'); } catch (e) {}
    const mm = document.getElementById('miniMenu'); if (mm) mm.style.display = 'none';
    if (!ov) {
      css(); ov = document.createElement('div'); ov.id = 'solOv';
      ov.innerHTML = '<div class="sc"><button class="x" aria-label="Fermer">✕</button><h3>Solitaire des perles</h3><div class="ct"></div><div class="bd"></div><div class="end"></div>'
        + '<div class="bt"><button class="u" aria-label="Annuler">↶</button><button class="r" aria-label="Recommencer">↻</button></div></div>';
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
