// Puissance 4 des Feuilles et Morpion : Myah contre Kobi. Mêmes jetons (6 couleurs pastel) pour les deux jeux.
(function () {
  const COL = ['lilas', 'rose', 'bleu', 'menthe', 'peche', 'jaune'], OPP = [3, 2, 4, 1, 2, 0];
  const tok = c => 'assets/p4/t_' + COL[c] + '.png?v=1';
  const P4 = { cols: [13.6, 25.69, 37.78, 49.87, 61.87, 74.02, 86.23], rows: [10.3, 24.88, 39.29, 53.95, 68.46, 82.98], d: 8.6 };
  const MO = { cols: [20.1, 49.9, 79.8], rows: [19.6, 47.7, 76], w: 22, h: 21 };
  let BU = ['', ''], ov, game, myC = 0, okC = 3, G, busy, over, msg, win, humans = false, NM = ['Myah', 'Kobi'], cur = 0;

  function css() {
    if (document.getElementById('jxCss')) return;
    const st = document.createElement('style'); st.id = 'jxCss';
    st.textContent = '#jxOv{position:fixed;inset:0;z-index:60;display:flex;align-items:center;justify-content:center;background:rgba(30,20,50,.55);font-family:"Trebuchet MS",system-ui,sans-serif;touch-action:manipulation}'
      + '#jxOv .dw{position:relative;width:min(460px,96vw);max-height:96vh;overflow:auto;background:#8fb38a url(assets/fam/mat.jpg?v=1) center/cover;border:4px solid #c9a35a;border-radius:24px;box-shadow:inset 0 0 0 4px #e8d29c,0 10px 30px rgba(40,25,70,.4);padding:12px 10px 14px;color:#4a3b2a;text-align:center}'
      + '#jxOv .dw::before{content:"";position:absolute;inset:7px;border:2px dashed #ecd9a0;border-radius:18px;pointer-events:none}'
      + '#jxOv .x{position:absolute;right:8px;top:8px;width:44px;height:44px;padding:0;border:0;background:none;z-index:3}#jxOv .x img{width:100%;height:100%}'
      + '#jxOv .hd{display:flex;align-items:center;justify-content:center;gap:10px;margin:2px 50px 6px}#jxOv .hd img{height:70px}#jxOv .hd b{font-size:18px;color:#fff;text-shadow:0 1px 3px rgba(0,0,0,.45)}'
      + '#jxOv .msg{background:rgba(255,248,234,.92);border-radius:14px;padding:7px 12px;font-size:16px;margin:0 auto 8px;max-width:92%;min-height:20px}'
      + '#jxOv .pick{display:grid;grid-template-columns:repeat(3,1fr);gap:12px;margin:10px 20px}#jxOv .pick button{border:0;background:rgba(255,248,234,.85);border-radius:18px;padding:8px;box-shadow:0 0 0 3px #e8d29c}#jxOv .pick img{width:70px;height:70px;object-fit:contain}'
      + '#jxOv .bd{position:relative;width:100%}#jxOv .bd>img.b{position:relative;width:100%;display:block;z-index:2;pointer-events:none}'
      + '#jxOv .tk{position:absolute;transform:translate(-50%,-50%);pointer-events:none}#jxOv .p4 .tk{z-index:1;width:' + P4.d + '%;aspect-ratio:1}#jxOv .mo .tk{z-index:3;width:17%;aspect-ratio:1}'
      + '#jxOv .tk.new{animation:jxDrop .45s cubic-bezier(.3,1.4,.6,1)}@keyframes jxDrop{from{transform:translate(-50%,-260%)}}#jxOv .mo .tk.new{animation:jxPop .35s ease-out}@keyframes jxPop{from{transform:translate(-50%,-50%) scale(.2)}}'
      + '#jxOv .tk.w{filter:drop-shadow(0 0 6px #fff6a8) drop-shadow(0 0 3px #ffe36a)}'
      + '#jxOv .hit{position:absolute;z-index:4}#jxOv .p4 .hit{top:0;bottom:0}'
      + '#jxOv .sc{display:flex;justify-content:space-between;margin:8px 6px 0;color:#fff;font-weight:bold;text-shadow:0 1px 2px rgba(0,0,0,.45);font-size:15px}#jxOv .sc span{display:flex;align-items:center;gap:5px}#jxOv .sc img{width:24px}#jxOv .sc img.bu{width:38px;height:38px;object-fit:contain}'
      + '#jxOv .go{border:0;border-radius:16px;padding:10px 22px;font-size:18px;font-weight:bold;background:#fff8ea;color:#6b4a2a;box-shadow:0 0 0 3px #c9a35a;margin-top:10px}';
    document.head.appendChild(st);
  }
  const title = () => (game === 'p4' ? 'Puissance 4' : 'Morpion') + (humans && G ? '' : ' avec Kobi');
  function frame(inner) {
    ov.querySelector('.dw').innerHTML = '<button class="x" data-a="close" aria-label="Fermer"><img src="assets/ui/mm/x.png?v=2" alt=""></button>'
      + '<div class="hd">' + (humans && G ? '' : '<img src="assets/fam/kobi.webp?v=1" alt="">') + '<b>' + title() + '</b></div>' + inner;
  }
  function pickScreen() { G = null; gameSetup(frame, { max: 2, chars: true, img: tok, bot: 'Kobi', what: 'tes jetons' }, (pl, h) => start(pl, h)); }
  let LAST = null;
  function start(pl, h) { LAST = [pl, h];
    humans = h > 1; myC = pl[0].c; okC = humans ? pl[1].c : OPP[myC]; NM = humans ? [pl[0].name, pl[1].name] : ['Myah', 'Kobi']; BU = humans ? [pl[0].bu, pl[1].bu] : [charBust('myah'), charBust('tobi')]; cur = 0;
    over = false; busy = false; win = null;
    G = game === 'p4' ? Array.from({ length: 6 }, () => Array(7).fill(null)) : Array(9).fill(null);
    msg = (humans ? 'À ' + NM[0] + ' ! ' : 'À toi ! ') + (game === 'p4' ? 'Touche une colonne pour lâcher ton jeton.' : 'Touche une case.'); draw();
  }
  // ---------- Puissance 4 ----------
  const p4Drop = (g, c, p) => { for (let r = 5; r >= 0; r--) if (g[r][c] === null) { g[r][c] = p; return r; } return -1; };
  function p4Win(g, p) {
    const D = [[0, 1], [1, 0], [1, 1], [1, -1]];
    for (let r = 0; r < 6; r++) for (let c = 0; c < 7; c++) if (g[r][c] === p) for (const [dr, dc] of D) {
      const L = [[r, c]]; for (let k = 1; k < 4; k++) { const rr = r + dr * k, cc = c + dc * k; if (rr < 0 || rr > 5 || cc < 0 || cc > 6 || g[rr][cc] !== p) break; L.push([rr, cc]); }
      if (L.length === 4) return L;
    }
    return null;
  }
  const p4Full = g => g[0].every(x => x !== null);
  function p4Bot() {
    const free = [0, 1, 2, 3, 4, 5, 6].filter(c => G[0][c] === null), copy = () => G.map(r => r.slice());
    for (const c of free) { const g = copy(); p4Drop(g, c, 1); if (p4Win(g, 1)) return c; }   // gagner
    if (Math.random() < .85) for (const c of free) { const g = copy(); p4Drop(g, c, 0); if (p4Win(g, 0)) return c; }   // bloquer (pas toujours : Kobi est un enfant)
    const safe = free.filter(c => { const g = copy(); p4Drop(g, c, 1); return !free.some(c2 => { if (g[0][c2] !== null) return false; const h = g.map(r => r.slice()); p4Drop(h, c2, 0); return p4Win(h, 0); }); });
    const pool = safe.length ? safe : free; pool.sort((a, b) => Math.abs(a - 3) - Math.abs(b - 3) + (Math.random() - .5) * 2.5); return pool[0];
  }
  // ---------- Morpion ----------
  const LINES = [[0, 1, 2], [3, 4, 5], [6, 7, 8], [0, 3, 6], [1, 4, 7], [2, 5, 8], [0, 4, 8], [2, 4, 6]];
  const moWin = (g, p) => LINES.find(l => l.every(i => g[i] === p)) || null;
  function moBot() {
    const free = G.map((v, i) => v === null ? i : -1).filter(i => i >= 0);
    for (const i of free) { const g = G.slice(); g[i] = 1; if (moWin(g, 1)) return i; }
    if (Math.random() < .8) for (const i of free) { const g = G.slice(); g[i] = 0; if (moWin(g, 0)) return i; }
    if (G[4] === null && Math.random() < .7) return 4;
    return free[Math.floor(Math.random() * free.length)];
  }

  let fresh = null;
  function draw() {
    let h = '';
    if (game === 'p4') {
      for (let r = 0; r < 6; r++) for (let c = 0; c < 7; c++) if (G[r][c] !== null) {
        const w = win && win.some(q => q[0] === r && q[1] === c);
        h += '<img class="tk' + (fresh && fresh[0] === r && fresh[1] === c ? ' new' : '') + (w ? ' w' : '') + '" src="' + tok(G[r][c] ? okC : myC) + '" style="left:' + P4.cols[c] + '%;top:' + P4.rows[r] + '%" alt="">';
      }
      P4.cols.forEach((x, c) => { h += '<div class="hit" data-c="' + c + '" style="left:' + (x - 6) + '%;width:12%"></div>'; });
      h = '<div class="bd p4">' + h + '<img class="b" src="assets/p4/board.png?v=1" alt=""></div>';
    } else {
      for (let i = 0; i < 9; i++) {
        const x = MO.cols[i % 3], y = MO.rows[Math.floor(i / 3)];
        if (G[i] !== null) h += '<img class="tk' + (fresh === i ? ' new' : '') + (win && win.includes(i) ? ' w' : '') + '" src="' + tok(G[i] ? okC : myC) + '" style="left:' + x + '%;top:' + y + '%" alt="">';
        h += '<div class="hit" data-i="' + i + '" style="left:' + (x - MO.w / 2) + '%;top:' + (y - MO.h / 2) + '%;width:' + MO.w + '%;height:' + MO.h + '%"></div>';
      }
      h = '<div class="bd mo"><img class="b" src="assets/p4/morpion.png?v=1" alt="" style="z-index:1">' + h + '</div>';
    }
    frame('<div class="msg">' + msg + '</div>' + h
      + '<div class="sc"><span><img class="bu" src="' + BU[0] + '" alt=""><img src="' + tok(myC) + '" alt="">' + NM[0] + '</span><span>' + NM[1] + '<img src="' + tok(okC) + '" alt=""><img class="bu" src="' + BU[1] + '" alt=""></span></div>'
      + (over ? '<button class="go" data-a="again">Rejouer</button> <button class="go" data-a="other" style="opacity:.8">Autres joueurs</button>' : ''));
    fresh = null;
  }
  function finish(w) {
    over = true; busy = false;
    msg = w < 0 ? 'Égalité ! Personne n\'a gagné.' : humans ? 'Bravo ' + NM[w] + ', tu as gagné !' : w === 0 ? 'Bravo Myah, tu as gagné !' : 'Kobi a gagné ! On rejoue ?';
    if (humans) { draw(); return; }
    try { const g = w === 0 ? 3 : 1; inv.shell = (inv.shell | 0) + g; save(); renderHud(); if (w === 0 && sfx.star) sfx.star(); say('Tu gagnes ' + g + ' coquillage' + (g > 1 ? 's' : '') + ' !', 3); } catch (e) {}
    if (w === 0) kobiWin();
    draw();
  }
  window.kobiWin = function () { try {   // toutes les 3 victoires contre Kobi : un objet de la boutique koala de Koki
      kobD.kw = (kobD.kw | 0) + 1; save();
      if (kobD.kw % 3 === 0 && typeof KOALA_SHOP !== 'undefined') { const L = KOALA_SHOP.filter(x => !inv[x.k]), x = (L.length ? L : KOALA_SHOP)[Math.floor(Math.random() * (L.length || KOALA_SHOP.length))];
        inv[x.k] = (inv[x.k] || 0) + 1; save(); renderHud(); setTimeout(() => { try { sfx.chest && sfx.chest(); } catch (e) {} say('Kobi : « Tu m\'as encore battu ! Tiens, c\'est pour toi. » ' + x.nm, 5); }, 3200); }
    } catch (e) {}
  };
  function play(p, m) {   // joue le coup m (colonne ou case) pour le joueur p
    if (game === 'p4') { const r = p4Drop(G, m, p); if (r < 0) return false; fresh = [r, m]; win = p4Win(G, p); try { blip && blip(p ? 480 : 620, .07, 'sine', .06); } catch (e) {}
      if (win) { finish(p); return true; } if (p4Full(G)) { finish(-1); return true; } }
    else { if (G[m] !== null) return false; G[m] = p; fresh = m; win = moWin(G, p); try { blip && blip(p ? 480 : 620, .07, 'sine', .06); } catch (e) {}
      if (win) { finish(p); return true; } if (G.every(v => v !== null)) { finish(-1); return true; } }
    if (humans) { cur = 1 - p; busy = false; msg = 'À ' + NM[cur] + ' !'; draw(); return true; }
    if (p === 0) { msg = 'Kobi réfléchit…'; busy = true; draw(); setTimeout(() => { if (!ov || ov.style.display === 'none' || over) return; play(1, game === 'p4' ? p4Bot() : moBot()); }, 800); }
    else { busy = false; msg = 'À toi !'; draw(); }
    return true;
  }

  function open(kind) {
    game = kind; try { player.mvx = player.mvy = 0; setAnim('idle'); } catch (e) {}
    const mm = document.getElementById('miniMenu'); if (mm) mm.style.display = 'none';
    css();
    if (!ov) {
      ov = document.createElement('div'); ov.id = 'jxOv'; ov.innerHTML = '<div class="dw"></div>'; document.body.appendChild(ov);
      ov.addEventListener('pointerdown', e => {
        e.stopPropagation(); const t = e.target;
        if (t.closest('[data-a="close"]')) { ov.style.display = 'none'; return; }
        if (t.closest('[data-a="again"]')) { if (LAST) start(LAST[0], LAST[1]); else pickScreen(); return; }
        if (t.closest('[data-a="other"]')) { pickScreen(); return; }
        const pk = t.closest('.pick button'); if (pk) { start(+pk.dataset.c); return; }
        const hc = t.closest('.hit'); if (hc && G && !over && !busy) { e.preventDefault(); if (game === 'p4') play(cur, +hc.dataset.c); else play(cur, +hc.dataset.i); }
      });
    }
    ov.style.display = 'flex'; pickScreen();
  }
  window.jxPropose = function () {   // Kobi propose un jeu
    css(); const d = document.createElement('div'); d.style.cssText = 'position:fixed;inset:0;z-index:61;display:flex;align-items:center;justify-content:center;background:rgba(30,20,50,.35)';
    const bs = 'border:0;border-radius:16px;padding:6px;margin:6px;background:#fff8ea;box-shadow:0 0 0 3px #c9a35a';
    d.innerHTML = '<div style="background:linear-gradient(180deg,#f6ecdb,#ecdcc0);border:3px solid #c9a35a;border-radius:20px;padding:16px;text-align:center;width:min(360px,92vw);font-family:Trebuchet MS,system-ui,sans-serif;color:#4a3b2a"><b>On fait un jeu, Myah ?</b><div style="margin-top:8px">'
      + '<button data-g="p4" style="' + bs + '"><img src="assets/ui/mm/p4.png?v=1" style="height:70px;display:block"><span style="font-weight:bold;color:#6b4a2a">Puissance 4</span></button>'
      + '<button data-g="mo" style="' + bs + '"><img src="assets/ui/mm/morp.png?v=1" style="height:70px;display:block"><span style="font-weight:bold;color:#6b4a2a">Morpion</span></button></div>'
      + '<button data-g="" style="border:0;border-radius:14px;padding:8px 18px;margin-top:8px;font-size:16px;font-weight:bold;background:#fff8ea;color:#6b4a2a;box-shadow:0 0 0 3px #c9a35a;opacity:.75">Plus tard</button></div>';
    d.addEventListener('pointerdown', e => { e.stopPropagation(); const b = e.target.closest('button'); if (!b) return; e.preventDefault(); d.remove(); if (b.dataset.g) open(b.dataset.g); });
    document.body.appendChild(d);
  };
  window.jeuxCoffre = function (home) {   // le coffre à jeux de société de la maison de pierre (île Koala)
    css(); try { player.mvx = player.mvy = 0; setAnim('idle'); } catch (e) {}
    const G5 = [['fam', 'assets/fam/koala0.webp?v=1', 'Les 7 familles', () => window.openFamilles && openFamilles()], ['dam', 'assets/dames/q_lilas.png?v=1', 'Les dames', () => window.openDames && openDames()],
      ['p4', 'assets/ui/mm/p4.png?v=1', 'Puissance 4', () => open('p4')], ['mo', 'assets/ui/mm/morp.png?v=1', 'Morpion', () => open('mo')], ['oie', 'assets/ui/mm/oie.png?v=2', 'Les échelles', () => window.openOie && openOie()], ['sol', 'assets/ui/mm/sol.png?v=1', 'Le solitaire', () => window.openSolitaire && openSolitaire()]].concat(home ? [] : [['mem', 'assets/ui/mm/mem.png?v=1', 'Le memory koala', () => window.mgMemory && mgMemory()]]).filter(g => !(home && g[0] === 'p4'));   // à la maison : pas de Puissance 4 (il reste sur l'île koala)
    const d = document.createElement('div'); d.style.cssText = 'position:fixed;inset:0;z-index:61;display:flex;align-items:center;justify-content:center;background:rgba(30,20,50,.45)';
    d.innerHTML = '<div style="position:relative;background:#8fb38a url(assets/fam/mat.jpg?v=1) center/cover;border:4px solid #c9a35a;border-radius:24px;box-shadow:inset 0 0 0 4px #e8d29c;padding:14px 12px 16px;text-align:center;width:min(380px,92vw);font-family:Trebuchet MS,system-ui,sans-serif">'
      + '<button data-g="x" style="position:absolute;right:8px;top:8px;width:42px;height:42px;padding:0;border:0;background:none"><img src="assets/ui/mm/x.png?v=2" style="width:100%;height:100%"></button>'
      + (home ? '' : '<button data-g="c" data-kch="1" style="position:absolute;left:8px;top:8px;height:42px;border:0;border-radius:12px;background:#fff8ea;box-shadow:0 0 0 2px #c9a35a;padding:2px 6px;display:flex;gap:3px;align-items:center"><img src="assets/kob5/kchf' + (1 - (window.kobChest ? kobChest.get() : 0)) + '.webp" style="height:34px"><span style="font-weight:700;color:#7a5a2a;font-size:12px">' + (window.kobChest && kobChest.owned() ? 'Changer' : '4<img src="assets/ui/items/coconut.webp" style="height:16px;vertical-align:-3px"> 5<img src="assets/ui/items/shell.webp" style="height:16px;vertical-align:-3px">') + '</span></button>')+ '<b style="display:block;color:#fff;font-size:' + (home ? 20 : 17) + 'px;white-space:nowrap;text-shadow:0 1px 3px rgba(0,0,0,.45);margin:' + (home ? '4px 40px 12px' : '7px 44px 15px 104px') + '">Le coffre à jeux</b><div style="display:grid;grid-template-columns:repeat(2,1fr);gap:10px">'
      + G5.map((g, i) => '<button data-g="' + i + '" style="border:0;border-radius:16px;padding:8px 4px;background:#fff8ea;box-shadow:0 0 0 3px #c9a35a' + '' + '"><img src="' + g[1] + '" style="height:62px;max-width:90%;object-fit:contain;display:block;margin:0 auto"><span style="font-weight:bold;color:#6b4a2a;font-size:15px">' + g[2] + '</span></button>').join('') + '</div></div>';
    d.addEventListener('pointerdown', e => { e.stopPropagation(); const b = e.target.closest('button'); if (!b) return; e.preventDefault(); d.remove(); if (b.dataset.g === 'c') { if (window.kobChest) { if (kobChest.owned()) kobChest.toggle(); else if (!kobChest.buy()) return; } window.jeuxCoffre(home); return; } if (b.dataset.g !== 'x') G5[+b.dataset.g][3](); });
    document.body.appendChild(d);
  };
  window.openP4 = () => open('p4'); window.openMorpion = () => open('mo');
  window.jxOpen = () => !!ov && ov.style.display === 'flex';
})();
