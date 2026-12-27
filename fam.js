// Jeu des familles (île Koala) : Myah joue contre Mako et Kobi.
// Version simple : 7 familles de 4 cartes (Papa, Maman, Grand, Bébé).
(function () {
  const FAM = [
    { k: 'koala', n: 'Koala', c: '#c9b3e0' }, { k: 'kangou', n: 'Kangou', c: '#f5b99a' },
    { k: 'wombat', n: 'Wombat', c: '#dcbf8a' }, { k: 'kooka', n: 'Oiseau', c: '#f1d47a' },
    { k: 'tortue', n: 'Tortue', c: '#a5d8bd' }, { k: 'echid', n: 'Hérisson', c: '#f2b4c4' },
    { k: 'orni', n: 'Ornitho', c: '#a9c9ec' }];
  const MEM = ['Papa', 'Maman', 'Grand', 'Bébé'];
  const BOTS = [{ n: 'Mako', k: 'kev' }, { n: 'Kobi', k: 'tobi' }];
  let PL = [{ n: 'Myah', me: 1, human: 1 }].concat(BOTS), MODE = 0;   // MODE : 0 = avec Mako et Kobi, 1 = un ami + Kobi, 2 = deux amis
  let G = null, ov = null, busy = false, pick = null;

  const img = c => 'assets/fam/' + FAM[c >> 2].k + (c & 3) + '.webp?v=1';
  const fam = c => c >> 2;
  const card = (c, cls) => '<div class="fc' + (cls ? ' ' + cls : '') + '" data-c="' + c + '" style="--fc:' + FAM[fam(c)].c + '"><img src="' + img(c) + '" alt=""></div>';
  const back = () => '<div class="fb"></div>';
  const PIMG = { kev: ['assets/fam/mako.webp?v=1', 33], tobi: ['assets/fam/kobi.webp?v=1', 27] };   // portrait mains vides + hauteur des mains (% depuis le bas)
  const port = k => PIMG[k] ? PIMG[k][0] : '';
  const pile = (f, w) => '<div class="pl" style="width:' + (w + 9) + 'px;height:' + (w * 1.5 + 9) + 'px">' + [0, 1, 2, 3].map(m => '<div class="fc" style="--fc:' + FAM[f].c + ';width:' + w + 'px;left:' + m * 3 + 'px;top:' + m * 3 + 'px;transform:rotate(' + (m * 4 - 6) + 'deg)"><img src="' + img(f * 4 + m) + '" alt=""></div>').join('') + '</div>';
  const fan = n => { let h = ''; for (let i = 0; i < n; i++) { const a = n > 1 ? -24 + 48 * i / (n - 1) : 0; h += '<div class="fb" style="transform:translateX(-50%) rotate(' + a.toFixed(1) + 'deg)"></div>'; } return h; };

  let cssDone = false;
  function css() {
    if (cssDone) return; cssDone = true;
    const st = document.createElement('style');
    st.textContent = '#famOv{position:fixed;inset:0;z-index:60;display:flex;align-items:center;justify-content:center;background:rgba(30,20,50,.55);font-family:Swa,"Trebuchet MS",system-ui,sans-serif;touch-action:manipulation}'
      + '#famOv .fw{position:relative;width:min(460px,96vw);height:min(860px,96vh);display:flex;flex-direction:column;background:#8fb38a url(assets/fam/mat.jpg?v=1) center/cover;border:4px solid #c9a35a;border-radius:24px;box-shadow:inset 0 0 0 4px #e8d29c,0 10px 30px rgba(40,25,70,.4);padding:10px;color:#4a3b2a;overflow:hidden}'
      + '#famOv .fw::before{content:"";position:absolute;inset:7px;border:2px dashed #ecd9a0;border-radius:18px;pointer-events:none}#famOv .x{position:absolute;right:8px;top:8px;width:44px;height:44px;padding:0;border:0;background:none;z-index:3}#famOv .x img{width:100%;height:100%}'
      + '#famOv .opp{display:flex;gap:10px;justify-content:center;margin-top:2px}'
      + '#famOv .op{flex:1;max-width:170px;background:rgba(255,248,234,.85);border:3px solid #e8d29c;border-radius:18px;padding:6px;text-align:center;transition:transform .15s,box-shadow .15s}'
      + '#famOv .op.turn{box-shadow:0 0 0 3px #fff6a8,0 0 14px #ffe36a}#famOv .op.can{cursor:pointer;animation:famP 1s ease-in-out infinite alternate}@keyframes famP{to{transform:scale(1.04)}}'
      + '#famOv .pz{position:relative;height:150px;margin-top:2px}#famOv .pz .pp{position:absolute;left:50%;bottom:0;transform:translateX(-50%);height:150px;width:auto}#famOv .pz .hd{position:absolute;left:50%;bottom:2px;width:0;height:0}#famOv .pz .hd .fb{position:absolute;left:0;bottom:0;width:26px;height:39px;transform-origin:50% 115%}#famOv .op b{display:block;font-size:16px}'
      + '#famOv .bk{display:flex;justify-content:center;height:34px;margin-top:2px}#famOv .bk .fb{width:22px;height:33px;margin-left:-10px}#famOv .bk .fb:first-child{margin-left:0}'
      + '#famOv .fb{border-radius:5px;background:url(assets/fam/back.webp?v=1) center/100% 100%;box-shadow:0 1px 3px rgba(0,0,0,.3)}'
      + '#famOv .pl{position:relative;flex:none}#famOv .pl .fc{position:absolute;border-radius:4px;box-shadow:0 1px 2px rgba(0,0,0,.3)}#famOv .pl .fc::after{border-width:2px;border-radius:4px}#famOv .pl.new{animation:famN .7s ease-out}#famOv .op{position:relative}#famOv .dn{position:absolute;right:4px;bottom:4px;display:flex;gap:2px;flex-wrap:wrap-reverse;justify-content:flex-end;max-width:60%}#famOv .dn i{width:14px;height:14px;border-radius:50%;border:2px solid #fff}'
      + '#famOv .mid{flex:1;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:8px;min-height:0}'
      + '#famOv .pio{display:flex;align-items:center;gap:8px;font-weight:bold;color:#fff;text-shadow:0 1px 2px rgba(0,0,0,.4)}#famOv .pio .fb{width:40px;height:60px}'
      + '#famOv .msg{background:rgba(255,248,234,.92);border-radius:14px;padding:8px 12px;font-size:16px;text-align:center;min-height:22px;max-width:92%}'
      + '#famOv .ask{display:flex;gap:8px;justify-content:center;flex-wrap:wrap}#famOv .ask .fc{width:72px}'
      + '#famOv .fc{position:relative;width:78px;aspect-ratio:2/3;flex:none;border-radius:9px;overflow:hidden;box-shadow:0 2px 5px rgba(0,0,0,.3);transition:transform .15s}'
      + '#famOv .fc img{width:100%;height:100%;display:block;pointer-events:none}#famOv .fc::after{content:"";position:absolute;inset:0;border-radius:9px;border:5px solid var(--fc);pointer-events:none}'
      + '#famOv .fc.sel{transform:translateY(-10px);box-shadow:0 0 0 3px #fff6a8,0 0 14px #ffe36a}#famOv .fc.new{animation:famN .6s ease-out}@keyframes famN{from{transform:scale(1.4) translateY(-30px);opacity:0}}'
      + '#famOv .hand{display:flex;flex-wrap:wrap;justify-content:center;gap:5px;padding:6px 0 2px;max-height:46%;overflow:auto}'
      + '#famOv .mine{display:flex;gap:6px;justify-content:flex-end;padding-right:6px;flex-wrap:wrap;align-items:center;min-height:20px;color:#fff;font-weight:bold;text-shadow:0 1px 2px rgba(0,0,0,.4)}#famOv .mine i{width:16px;height:16px;border-radius:50%;border:2px solid #fff}'
      + '#famOv .go{border:0;border-radius:16px;padding:10px 22px;font-size:18px;font-weight:bold;background:#fff8ea;color:#6b4a2a;box-shadow:0 0 0 3px #c9a35a}'
      + '#famAsk{position:fixed;inset:0;z-index:61;display:flex;align-items:center;justify-content:center;background:rgba(30,20,50,.35)}#famAsk .c{background:linear-gradient(180deg,#f6ecdb,#ecdcc0);border:3px solid #c9a35a;border-radius:20px;padding:16px;text-align:center;width:min(320px,86vw);font-family:Swa,"Trebuchet MS",system-ui,sans-serif;color:#4a3b2a}'
      + '#famAsk .r{display:flex;gap:6px;justify-content:center;margin:10px 0}#famAsk .r .fc{width:54px;position:relative;aspect-ratio:2/3;border-radius:7px;overflow:hidden}#famAsk .r .fc img{width:100%;height:100%}#famAsk .r .fc::after{content:"";position:absolute;inset:0;border-radius:7px;border:4px solid var(--fc)}'
      + '#famAsk button{border:0;border-radius:14px;padding:9px 18px;margin:0 5px;font-size:17px;font-weight:bold;background:#fff8ea;color:#6b4a2a;box-shadow:0 0 0 3px #c9a35a}#famAsk button.no{opacity:.75}';
    st.textContent += '@media (orientation:landscape) and (max-height:560px){#famOv .fw{width:96vw;height:94vh;display:grid;grid-template-columns:40% 60%;grid-template-rows:1fr auto auto;padding:6px}#famOv .opp{grid-column:1;grid-row:1/4;flex-direction:column;align-items:center;justify-content:center;gap:6px}#famOv .op{width:90%;max-width:none;padding:3px}#famOv .pz,#famOv .pz .pp{height:72px}#famOv .mid{grid-column:2;grid-row:1}#famOv .mine{grid-column:2;grid-row:2}#famOv .hand{grid-column:2;grid-row:3;max-height:none}#famOv .fc{width:56px}#famOv .ask .fc{width:50px}#famOv .msg{font-size:14px;padding:5px 8px}}';   // mode paysage
    document.head.appendChild(st);
  }

  function deal() {
    const deck = []; for (let c = 0; c < FAM.length * 4; c++) deck.push(c);
    for (let i = deck.length - 1; i > 0; i--) { const j = Math.floor(Math.random() * (i + 1)); [deck[i], deck[j]] = [deck[j], deck[i]]; }
    PL = [{ n: 'Myah', me: 1, human: 1 }, MODE >= 1 ? { n: 'Joueur 2', human: 1 } : BOTS[0], MODE >= 2 ? { n: 'Joueur 3', human: 1 } : BOTS[1]];
    G = { h: [[], [], []], done: [[], [], []], deck, turn: 0, know: [new Set(), new Set(), new Set()], msg: 'À toi ! Touche une de tes cartes.', fresh: -1, over: false };
    for (let r = 0; r < 5; r++) for (let p = 0; p < 3; p++) G.h[p].push(G.deck.pop());
    for (let p = 0; p < 3; p++) checkFam(p, true);
    sortHand(); pick = null; busy = false;
    const t0 = Math.floor(Math.random() * 3); G.turn = t0; G.msg = t0 === 0 ? 'Tu commences ! Touche une de tes cartes.' : PL[t0].n + ' commence.'; draw();   // celui qui commence est tiré au sort
    if (t0 !== 0) setTimeout(() => turnStart(t0), 2200);
  }
  function rot(k) {   // un ami prend la main : on tourne la table pour que sa main soit en bas
    const r = a => a.slice(k).concat(a.slice(0, k)); G.h = r(G.h); G.done = r(G.done); PL = r(PL);
    G.know = r(G.know).map(s => new Set([...s].map(x => { const [i, f] = x.split(':'); return ((+i - k + 3) % 3) + ':' + f; }))); G.turn = (G.turn - k + 3) % 3;
  }
  function turnStart(t) {   // au tour de t : un bot joue, un ami reçoit le téléphone
    if (!PL[t].human) return bot();
    rot(t); sortHand(); G.msg = 'Passe le téléphone à ' + PL[0].n + ' ! Touche une de tes cartes.'; busy = false; draw();
  }
  const sortHand = () => G.h[0].sort((a, b) => a - b);
  const left = () => FAM.length - G.done.flat().length;

  function checkFam(p, quiet) {
    for (let f = 0; f < FAM.length; f++) {
      if (G.h[p].filter(c => fam(c) === f).length === 4) {
        G.h[p] = G.h[p].filter(c => fam(c) !== f); G.done[p].push(f); G.know.forEach(s => s.delete(p + ':' + f));
        if (!quiet) { G.msg = (p ? PL[p].n + ' pose' : 'Tu poses') + ' la famille ' + FAM[f].n + ' !'; try { sfx.star && sfx.star(); } catch (e) {} }
      }
    }
  }
  function refill(p) { if (!G.h[p].length && G.deck.length) G.h[p].push(G.deck.pop()); }

  // une demande : p demande la carte c au joueur q
  function ask(p, q, c, done) {
    busy = true; pick = null;
    G.know.forEach((s, i) => { if (i !== p) s.add(p + ':' + fam(c)); });   // tout le monde sait que p a cette famille
    const who = p ? PL[p].n : 'Tu', to = q ? PL[q].n : 'toi';
    G.msg = (p ? who + ' demande à ' + to : 'Tu demandes à ' + to) + ' : ' + MEM[c & 3] + ' ' + FAM[fam(c)].n + ' ?'; draw(c);
    setTimeout(() => {
      const i = G.h[q].indexOf(c);
      if (i >= 0) {
        G.h[q].splice(i, 1); G.h[p].push(c); G.fresh = p === 0 ? c : -1;
        G.msg = (q ? PL[q].n + ' te la donne' : 'Tu la donnes') + (p && q ? '' : '') + ' !'; if (p && q) G.msg = PL[q].n + ' la donne à ' + PL[p].n + ' !';
        if (p === 0) G.msg = PL[q].n + ' te la donne ! Tu rejoues.'; else if (q === 0) G.msg = 'Tu donnes la carte à ' + PL[p].n + '.';
        try { blip && blip(660, .08, 'sine', .06); } catch (e) {}
        checkFam(p); refill(q); next(p, true, done);
      } else {
        G.msg = (q ? PL[q].n : 'Toi') + ' : « Pioche ! »';
        draw();
        setTimeout(() => {
          if (G.deck.length) {
            const d = G.deck.pop(); G.h[p].push(d); G.fresh = p === 0 ? d : -1;
            if (d === c) { G.msg = (p ? PL[p].n + ' a pioché la bonne carte !' : 'Bonne pioche ! Tu rejoues.'); checkFam(p); next(p, true, done); return; }
            G.msg = p ? PL[p].n + ' pioche une carte.' : 'Tu pioches une carte.';
            checkFam(p);
          }
          next(p, false, done);
        }, 2400);
      }
    }, 2600);
  }

  function next(p, again, done) {
    if (p === 0) sortHand();
    refill(p);
    if (!left()) return finish();
    let t = again ? p : (p + 1) % 3, guard = 0;
    while (!G.h[t].length && guard++ < 3) { if (G.deck.length) { refill(t); break; } t = (t + 1) % 3; }
    G.turn = t; busy = false; draw();
    if (t !== 0) setTimeout(() => turnStart(t), 2800); else if (!again) setTimeout(() => { if (!G.over && G.turn === 0 && !busy) { G.msg = 'À toi ! Touche une de tes cartes.'; draw(); } }, 1600);
  }

  function bot() {
    if (!ov || ov.style.display === 'none' || G.over) return;
    const p = G.turn, h = G.h[p]; if (!h.length) return next(p, false);
    const fams = [...new Set(h.map(fam))];
    // priorité : une famille dont il sait qui a d'autres cartes
    let f = null, q = null;
    for (const ff of fams.sort(() => Math.random() - .5)) for (const o of [0, 1, 2]) if (o !== p && G.know[p].has(o + ':' + ff) && G.h[o].length) { f = ff; q = o; break; }
    if (f === null) { f = fams[Math.floor(Math.random() * fams.length)]; const os = [0, 1, 2].filter(o => o !== p && G.h[o].length); q = os[Math.floor(Math.random() * os.length)]; }
    if (q === undefined) return next(p, false);
    const miss = [0, 1, 2, 3].map(m => f * 4 + m).filter(c => !h.includes(c));
    ask(p, q, miss[Math.floor(Math.random() * miss.length)]);
  }

  function finish() {
    G.over = true; busy = false;
    const sc = G.done.map(d => d.length), best = Math.max(...sc), win = sc[0] === best;
    const mi = PL.findIndex(x => x.me), mw = sc[mi] === best; G.msg = 'Fin ! ' + PL.map((x, i) => x.n + ' ' + sc[i]).join(', ') + '. ' + PL.filter((x, i) => sc[i] === best).map(x => x.n).join(' et ') + ' gagne !';
    try { const g = mw ? 5 : 2; inv.shell = (inv.shell | 0) + g; save(); renderHud(); sfx.star && sfx.star(); say('Tu gagnes ' + g + ' coquillages !', 3); } catch (e) {}
    draw();
  }

  function askPanel(c) {   // Myah a touché une carte : quelle carte de cette famille demander, et à qui ?
    const f = fam(c), miss = [0, 1, 2, 3].map(m => f * 4 + m).filter(x => !G.h[0].includes(x));
    pick = { f, c: miss.length === 1 ? miss[0] : null }; draw();
  }

  function draw(asked) {
    if (!ov) return;
    const op = i => { const can = G.turn === 0 && !busy && !G.over && pick && pick.c != null && G.h[i].length;
      return '<div class="op' + (G.turn === i ? ' turn' : '') + (can ? ' can' : '') + '" data-p="' + i + '">' + '<b>' + PL[i].n + '</b><div class="pz">' + (port(PL[i].k) ? '<img class="pp" src="' + port(PL[i].k) + '" alt="">' : '') + '<div class="hd" style="bottom:' + ((PIMG[PL[i].k] ? PIMG[PL[i].k][1] : 30) * 1.5 - 16) + 'px">' + fan(G.h[i].length) + '</div></div><div class="dn">' + G.done[i].map(f => pile(f, 22)).join('') + '</div></div>'; };
    let mid = '<div class="pio">' + (G.deck.length ? back() : '') + '<span>' + G.deck.length + '</span></div><div class="msg">' + G.msg + '</div>';
    if (asked != null) mid += '<div class="ask">' + card(asked) + '</div>';
    else if (pick && !G.over) {
      const miss = [0, 1, 2, 3].map(m => pick.f * 4 + m).filter(x => !G.h[0].includes(x));
      mid += '<div class="msg">' + (pick.c == null ? 'Quelle carte veux-tu ?' : 'À qui la demander ? Touche ' + PL[1].n + ' ou ' + PL[2].n + '.') + '</div><div class="ask">' + miss.map(x => card(x, x === pick.c ? 'sel' : '')).join('') + '</div>';
    }
    if (G.over) mid += '<button class="go" data-a="again">Rejouer</button>';
    ov.querySelector('.fw').innerHTML = '<button class="x" data-a="close" aria-label="Fermer"><img src="assets/ui/mm/x.png?v=2" alt=""></button>'
      + '<div class="opp">' + op(1) + op(2) + '</div><div class="mid">' + mid + '</div>'
      + '<div class="mine">' + G.done[0].map(f => pile(f, 38)).join('') + '</div>'
      + '<div class="hand">' + G.h[0].map(c => card(c, (pick && fam(c) === pick.f ? 'sel' : '') + (c === G.fresh ? ' new' : ''))).join('') + '</div>';
    G.fresh = -1;
  }

  function open() {
    try { player.mvx = player.mvy = 0; setAnim('idle'); } catch (e) {}
    if (!ov) {
      css(); ov = document.createElement('div'); ov.id = 'famOv'; ov.innerHTML = '<div class="fw"></div>'; document.body.appendChild(ov);
      ov.addEventListener('pointerdown', e => {
        e.stopPropagation(); const t = e.target;
        if (t.closest('[data-a="close"]')) { ov.style.display = 'none'; return; }
        if (t.closest('[data-a="again"]')) { deal(); return; }
        if (busy || G.over || G.turn !== 0) return;
        const o = t.closest('.op'); if (o && pick && pick.c != null) { const q = +o.dataset.p; if (G.h[q].length) ask(0, q, pick.c); return; }
        const a = t.closest('.ask .fc'); if (a && pick) { pick.c = +a.dataset.c; draw(); return; }
        const h = t.closest('.hand .fc'); if (h) { askPanel(+h.dataset.c); try { sfx.pick && sfx.pick(); } catch (e) {} }
      });
    }
    ov.style.display = 'flex'; deal();
  }

  window._famG = () => G; window._famDraw = () => draw();
  window.famOpen = () => !!ov && ov.style.display === 'flex';
  window.famPropose = function () {   // Mako propose une partie
    css(); const d = document.createElement('div'); d.id = 'famAsk';
    d.innerHTML = '<div class="c"><b>Une partie du jeu des 7 familles avec Kobi et moi ?</b><div class="r">' + [0, 4, 8, 12].map(c => '<div class="fc" style="--fc:' + FAM[fam(c)].c + '"><img src="' + img(c) + '" alt=""></div>').join('') + '</div><button data-i="1" data-m="0">Avec Mako et Kobi</button><button data-i="1" data-m="1">Avec 1 ami</button><button data-i="1" data-m="2">Avec 2 amis</button><br><br><button class="no" data-i="0">Plus tard</button></div>';
    d.addEventListener('pointerdown', e => { e.stopPropagation(); const b = e.target.closest('button'); if (!b) return; e.preventDefault(); d.remove(); if (b.dataset.i === '1') { MODE = +(b.dataset.m || 0); open(); } });
    document.body.appendChild(d);
  };
  window.openFamilles = () => window.famPropose();   // on choisit toujours avec qui jouer
})();
