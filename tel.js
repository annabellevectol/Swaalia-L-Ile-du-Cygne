// Le téléphone de Myah : commandes chez Monsieur Trouvetout, appels et messages des habitants
(function () {
  const T = 'assets/tel/';
  const ic = (n, c) => '<img src="' + T + n + '.webp' + (n === 'ico_tel' ? '?v=3' : '') + '" alt=""' + (c ? ' class="' + c + '"' : '') + '>';
  const st = () => (window.decoTel && decoTel()) || null;
  const night = () => { try { return nightAmt() > .3; } catch (e) { return false; } };
  const now = () => Date.now() / 1000;
  const TROUVE = { id: 'trouvetout', name: 'Monsieur Trouvetout', img: T + 'trouvetout_r.webp?v=2' };
  const LINES = {
    trouvetout: ['Bonjour Myah ! Ici Monsieur Trouvetout. Je trouve tout, partout, pour tout le monde !', 'Hou hou ! Mes poches débordent de trésors. Regarde mon catalogue !', 'Un meuble ? Une lampe ? Je te l\'envoie par le bateau du matin !'],
    any: ['Coucou Myah ! Je pensais à toi. Tu passes me voir bientôt ?', 'Myah ! Tu as vu le ciel aujourd\'hui ? Il est magnifique.', 'Je voulais juste te dire bonjour ! Bonne journée ma grande.', 'Tu as trouvé de jolis coquillages aujourd\'hui ?', 'Allô Myah ? J\'ai entendu dire que ta maison est toute belle !'],
  };
  const NIGHT_TXT = 'Il est trop tard, tout le monde dort. Rappelle demain matin !';
  // les habitants qu'on peut appeler
  const OK = ['rose', 'kahn', 'bleu', 'soleil', 'plume', 'maima', 'kykah', 'lila', 'romi'];   // maman, papa, enfants et habitantes (pas d'hommes, sauf Monsieur Trouvetout)
  function people() {
    const L = [];
    try { QUESTS.forEach(q => { if (q.sprite && OK.includes(q.id)) L.push({ id: 'q_' + q.id, k: q.id, name: q.id === 'rose' ? 'Maman' : String(q.who).split(',')[0].trim(), ref: q }); }); } catch (e) {}
    try { EXTRAS.forEach(e => { if (e.sprite && OK.includes(e.key)) L.push({ id: 'x_' + e.key, k: e.key, name: e.key === 'kahn' ? 'Papa' : String(e.who).split(',')[0].trim(), ref: e }); }); } catch (e) {}
    const seen = {}; return L.filter(p => !seen[p.name] && (seen[p.name] = 1)).sort((a, b) => OK.indexOf(a.k) - OK.indexOf(b.k));
  }
  const CALL = {
    rose: ['Ma puce, c\'est Maman ! J\'ai fait des crêpes à la mangue, il en reste une pour toi.', 'Coucou ma chérie ! N\'oublie pas de boire de l\'eau quand il fait chaud.', 'Allô ? C\'est Maman. Ton petit frère a encore caché mes chaussons !'],
    kahn: ['Allô ma puce, c\'est Papa ! J\'ai pêché un poisson si gros qu\'il ne tenait pas dans le seau !', 'Coucou ! Tu savais que les crabes marchent de côté pour aller plus vite ?', 'C\'est Papa ! Passe à la poissonnerie, j\'ai du poisson tout frais pour tes recettes.'],
    bleu: ['Myah ! J\'ai vu une tortue géante sur la plage ! Enfin... peut-être un gros caillou.', 'C\'est Nijan ! Tu joues avec moi tout à l\'heure ? Dis oui !'],
    soleil: ['Bonjour Myah, ici Lulia. Le saviez-vous ? La menthe sauvage pousse près de l\'eau.', 'Myah ! Mes plantes ont fleuri ce matin, viens les voir à l\'herboristerie.'],
    plume: ['Bonjour Myah, c\'est Yulia. Un nouveau trésor t\'attend peut-être au musée !', 'Ici Yulia ! Si tu trouves un objet ancien, apporte-le au musée.'],
    maima: ['Ici Maïmaï ! L\'île est plus belle grâce à toi, Myah.', 'Coucou Myah ! Mon perroquet a appris un nouveau mot : « coquillage » !'],
    kykah: ['C\'est Kykah ! J\'ai reçu de nouveaux bijoux, ils brillent comme le soleil.', 'Allô Myah ? Kito vient de dire « Myah » ! Enfin, presque.'],
    lila: ['C\'est Lila ! J\'ai trouvé un coquillage qui chante quand on le met à l\'oreille !', 'Myah ! On fait la course jusqu\'au ponton tout à l\'heure ?'],
    romi: ['C\'est Romi ! J\'ai construit une cabane, viens voir !', 'Allô ? Tu savais que les mouettes volent jusqu\'à l\'autre bout de l\'île ?'],
  };
  const BYE = ['À bientôt Myah !', 'Passe une bonne journée !', 'Bisous, à tout à l\'heure !', 'Je te laisse, à bientôt !'];
  const nm2 = n => { const w = n.split(' '); return w.length > 1 ? '<small>' + w[0] + '</small>' + w.slice(1).join(' ') : n; };
  const BUB = ['maman', 'frere', 'maima', 'soigneuse', 'juliana', 'gardien', 'pecheur', 'kykah', 'poggi', 'kahn', 'lila', 'romi', 'kito', 'trouvetout'];   // les portraits en bulle (dessins Gemini)
  const face = p => { const k = p.id === 'trouvetout' ? 'trouvetout' : p.ref && (p.ref.npc || p.ref.key); if (BUB.includes(k)) return 'assets/ui/portraits/' + k + '.webp?v=3'; if (p.ref && p.ref.kob && window.KOB_BUB && KOB_BUB[p.ref.k]) return 'assets/ui/portraits/' + KOB_BUB[p.ref.k] + '.webp?v=2'; if (p.id === 'trouvetout') return TROUVE.img; try { return npcPortrait(p.ref.sprite) || ''; } catch (e) { return ''; } };
  const nearby = p => { try { if (IN.on) return false; return Math.hypot(p.ref.x - player.x, p.ref.y - player.y) < 260; } catch (e) { return false; } };
  const pick = a => a[Math.random() * a.length | 0]; const lineOf = p => pick(CALL[p.k] || LINES.any);

  // ---------- interface ----------
  let ov, btn, view = 'list', who = null, ring = null;
  function css() {
    const s = document.createElement('style');
    s.textContent = '#telBtn{position:fixed;left:calc(env(safe-area-inset-left) + 12px);top:calc(env(safe-area-inset-top) + 140px);z-index:9;width:58px;height:58px;padding:0;border:0;background:none;filter:drop-shadow(0 3px 5px rgba(60,30,80,.35));display:none}#telBtn>img{width:100%;height:100%}#telBtn .bd{position:absolute;right:-4px;top:-4px;width:30px;height:30px}'
      + '#telOv{position:fixed;inset:0;z-index:62;display:none;align-items:center;justify-content:center;background:rgba(30,20,40,.55)}#telOv .ph{position:relative;height:min(92vh,620px);aspect-ratio:501/942;background:url(' + T + 'ecran_msg.webp?v=2) center/100% 100% no-repeat}'
      + '#telOv .ph.call{background-image:url(' + T + 'ecran_appel.webp?v=2)}#telOv .hd{position:absolute;left:0;right:0;top:0;height:17%}#telOv .hd .pp{position:absolute;left:18.26%;top:72.4%;width:11.8%;aspect-ratio:1;transform:translate(-50%,-50%);border-radius:50%;object-fit:cover;background:#fff}#telOv .wn{position:absolute;left:31%;right:37%;top:58%;height:32%;display:flex;flex-direction:column;justify-content:center;align-items:center;text-align:center;background:#fff8ea;box-shadow:0 0 0 3px #c9a35a;border-radius:99px;padding:0 6px;white-space:nowrap;font:800 14px \"Trebuchet MS\",sans-serif;color:#4b2a7a;line-height:1.05;overflow:hidden}#telOv .hd .ac{position:absolute;right:23%;top:58%;width:34px;height:34px;padding:3px}#telOv .hd .bk{position:absolute;right:9%;top:56%;width:11%;aspect-ratio:1;border:0;background:none;font-size:0}#telOv .snd{position:absolute;left:42.8%;width:14.4%;bottom:7.5%;aspect-ratio:1;border:0;border-radius:50%;background:none}'
      + '#telOv .bd2{position:absolute;left:8%;right:8%;top:18.6%;bottom:17.5%;padding-bottom:14px;-webkit-mask-image:linear-gradient(#000 92%,transparent);mask-image:linear-gradient(#000 92%,transparent);overflow-y:scroll;-webkit-overflow-scrolling:touch;overscroll-behavior:contain;scrollbar-width:thin;scrollbar-color:#4b2a7a #efe3f5;display:flex;flex-direction:column;gap:8px;padding:6px}#telOv .ct{display:flex;align-items:center;gap:10px;border:0;background:#fff8ea;box-shadow:0 0 0 3px #c9a35a;border-radius:16px;margin:4px 16px;padding:4px 8px;font:700 15px "Trebuchet MS",sans-serif;color:#4b2a7a;text-align:left}#telOv .ct img{width:40px;height:40px;border-radius:50%;object-fit:cover;background:#f3e2c3;box-shadow:0 0 0 2px #c9a35a}#telOv .ct img[src*="portraits/"]{width:46px;height:46px;background:none;box-shadow:none;object-fit:contain}#telOv .cv img[src*="portraits/"]{object-fit:contain}'
      + '#telOv .et{flex:1;min-height:36px;font-size:14px;display:flex;flex-direction:column;justify-content:center;align-items:flex-start;padding:2px 4px;line-height:1.1;text-align:left;font-weight:800}#telOv .et small,#telOv .wn small{display:block;font-size:11px;font-weight:600;opacity:.8}'
      + '#telOv .bd2>*{flex-shrink:0}#telOv .bd2,#telOv .bd2 *{touch-action:pan-y}#telOv .cat .promo{position:absolute;top:2px;left:2px;background:#e8503a;color:#fff;border-radius:8px;font:800 10px sans-serif;padding:1px 4px}#telOv .sbr{position:absolute;right:4.2%;top:19%;bottom:16%;width:6px;border-radius:6px;background:#efe3f5;pointer-events:none}#telOv .sbr i{position:absolute;left:0;right:0;border-radius:6px;background:#8a5cc4}#telOv .bd2{padding-right:10px}#telOv .bd2::-webkit-scrollbar{width:6px;display:block}#telOv .bd2::-webkit-scrollbar-thumb{background:#4b2a7a;border-radius:6px}'
      + '#telOv .bu{max-width:82%;padding:8px 12px;border-radius:16px;font:15px "Trebuchet MS",sans-serif;line-height:1.3;color:#3d2a55;background:#fff}#telOv .bu.me{align-self:flex-end;background:#e4d6fa}'
      + '#telOv .ft{position:absolute;left:8%;right:8%;bottom:3.5%;height:8%;display:flex;justify-content:center;align-items:center;gap:14px}#telOv .ft button,#telOv .ac{border:0;background:none;border-radius:50%;width:50px;height:50px;padding:0;box-shadow:none}#telOv .ft img,#telOv .ac img{width:100%;height:100%;object-fit:contain}'
      + '#telOv .cat .su{position:absolute;left:3px;right:3px;bottom:3px;background:#6cc070;color:#fff;border-radius:9px;font:800 12px "Trebuchet MS",sans-serif;padding:5px 0}#telOv .sty{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:7px}#telOv .sty button{border:0;background:#fffaf2;border-radius:12px;padding:4px}#telOv .sty img{width:100%;border-radius:9px;display:block}#telOv .sty span{display:block;font:800 13px "Trebuchet MS",sans-serif;color:#7a5a8f;padding:3px 0 1px}#telOv .big{width:100%;border-radius:14px;display:block}'
      + '#telOv .cat{display:grid;grid-template-columns:repeat(3,1fr);gap:6px}#telOv .cat button{position:relative;border:0;background:#fffaf2;border-radius:12px;padding:4px;aspect-ratio:1}#telOv .cat button img.t{width:100%;height:58%;object-fit:contain}#telOv .cat .cn{display:block;font:800 11px "Trebuchet MS",sans-serif;color:#7a5a8f;line-height:1.1}#telOv .cat .pr{display:flex;justify-content:center;gap:2px;font:800 12px sans-serif;color:#4b2a7a;align-items:center}#telOv .cat .pr img{width:16px;height:16px}#telOv .cat .wt{position:absolute;inset:0;background:#fffaf2cc;border-radius:12px;display:flex;align-items:center;justify-content:center}#telOv .cat .wt img{width:50%}'
      + '#telOv .cl{position:absolute;z-index:4;right:-6px;top:-6px;width:46px;height:46px;border:0;border-radius:50%;background:#fff8ea;box-shadow:0 0 0 3px #c9a35a;font:800 22px sans-serif;color:#4b2a7a;box-shadow:0 2px 6px #0005}'
      + '#telOv .cv{position:absolute;left:31%;width:38%;top:17.1%;aspect-ratio:1;border-radius:50%;overflow:hidden}#telOv .cv img{width:100%;height:100%;object-fit:cover}#telOv .nm{position:absolute;left:18%;right:18%;top:43%;height:7%;overflow:hidden;white-space:nowrap;display:flex;align-items:center;justify-content:center;font:800 15px "Trebuchet MS",sans-serif;color:#4b2a7a}'
      + '#telOv .yes,#telOv .no{position:absolute;top:56.2%;width:27%;aspect-ratio:1;border:0;border-radius:50%;background:none;z-index:2;touch-action:manipulation}#telOv .yes{left:15.1%}#telOv .no{left:57.9%}#telOv .yes,#telOv .no{padding:0}#telOv .yes img,#telOv .no img{width:100%;height:100%;display:block}#telOv .yes{animation:tlY 1s ease-in-out infinite}@keyframes tlY{50%{transform:scale(1.08)}}'
      + '#telToast{position:fixed;left:50%;top:calc(env(safe-area-inset-top) + 14px);transform:translateX(-50%);z-index:63;display:none;align-items:center;gap:10px;background:#fffaf2;border-radius:30px;padding:6px 16px 6px 6px;font:700 15px "Trebuchet MS",sans-serif;color:#4b2a7a;box-shadow:0 3px 10px #0004}#telToast img{width:44px;height:44px}#telToast.ring{cursor:pointer;box-shadow:0 0 0 3px #7ac77a,0 3px 10px #0004}#telToast.ring img{animation:tlR .5s ease-in-out infinite}@keyframes tlR{0%,100%{transform:rotate(-9deg)}50%{transform:rotate(9deg) scale(1.08)}}@media (max-height:480px){#telOv .wn{font-size:11px}#telOv .bu{font-size:12px;padding:5px 9px}#telOv .ct{margin:3px 6px;padding:3px 6px;gap:6px}#telOv .ct .et{font-size:12px;min-width:0;padding:2px 0}#telOv .ct .et small{font-size:9px}#telOv .ct img,#telOv .ct img[src*="portraits/"]{width:34px;height:34px}#telOv .hd .ac{width:26px;height:26px;right:21%;top:60%}#telOv .wn{left:29%;right:39%}#telOv .wn small{display:none}#telOv .wn{font-size:10px}#telOv .cat{grid-template-columns:repeat(2,minmax(0,1fr))}#telOv .cl{width:36px;height:36px}}';
    document.head.appendChild(s);
  }
  function setup() {
    if (btn) return; css();
    btn = document.createElement('button'); btn.id = 'telBtn'; btn.setAttribute('aria-label', 'Téléphone'); btn.innerHTML = ic('ico_tel') + '<img class="bd" alt="" style="display:none">'; document.body.appendChild(btn);
    btn.addEventListener('click', e => { e.stopPropagation(); window.telOpen(); });
    ov = document.createElement('div'); ov.id = 'telOv'; document.body.appendChild(ov);
    ov.addEventListener('click', onTap); ov.addEventListener('pointerdown', e => e.stopPropagation());
    const t = document.createElement('div'); t.id = 'telToast'; document.body.appendChild(t);
    t.addEventListener('click', () => { if (pend) { const p = pend.p; ringEnd(false); window.__telRing(p.id); return; } t.style.display = 'none'; const s = st(); if (s && s.parcels && s.parcels.length) openParcel(); else window.telOpen(); });
  }
  function toast(icon, txt) { if (pend && icon !== 'n_appel') ringEnd(true); const t = document.getElementById('telToast'); t.innerHTML = ic(icon) + '<span>' + txt + '</span>'; t.style.display = 'flex'; clearTimeout(t.h); t.h = setTimeout(() => t.style.display = 'none', 5000); try { sfx.talk(); } catch (e) {} }
  function badge() { const s = st(); const bag = document.getElementById('bagB'); if (!bag || !s) return; let b = bag.querySelector('.telBd'); if (!b) { b = document.createElement('img'); b.className = 'telBd'; b.alt = ''; b.style.cssText = 'position:absolute;right:-6px;top:-6px;width:28px;height:28px;pointer-events:none'; if (getComputedStyle(bag).position === 'static') bag.style.position = 'relative'; bag.appendChild(b); } const n = s.inbox.length + (s.parcels || []).length; if ((s.parcels || []).length) s.inbox.unshift({ k: 'colis', who: 'x', t: '' }), s.inbox.shift(); b.style.display = n ? '' : 'none'; if (n) b.src = T + ((s.parcels || []).length ? 'n_colis' : s.inbox[0].k === 'appel' ? 'n_appel' : 'n_msg') + '.webp'; }
  const close = () => { ov.style.display = 'none'; ring = null; try { player.state = player.state === 'tel' ? 'free' : player.state; } catch (e) {} };

  // le catalogue de Monsieur Trouvetout : une collection complète par style, avec la maison meublée en photo
  const STY = [[3, 'Coquillage'], [4, 'Hibiscus'], [5, 'Lagon'], [6, 'Nuit étoilée'], [0, 'Bambou'], [1, 'Bois flotté'], [2, 'Bois sombre']];
  const PN = { litd: 'Grand lit', lits: 'Lit superposé', chev: 'Table de nuit', canap: 'Canapé', table: 'Table', tb: 'Table basse', cuis: 'Cuisinière', plan: 'Évier', range: 'Buffet', frigo: 'Frigo', lav: 'Lavabo', wc: 'Toilettes', dch: 'Douche', lp: 'Petite lampe', lad: 'Grande lampe', app: 'Applique', sus: 'Suspension', cj: 'Coffre' };
  let sty = null, sure = '', note = '';
  const cell = c => '<button ' + (c.own ? 'data-own="1" style="opacity:.75"' : 'data-buy="' + c.key + '"') + '><img class="t" src="' + c.th + '" alt=""><span class="cn">' + (PN[(c.m || '').replace(/I?\d$/, '')] || CATS[c.cat] || 'Meuble') + '</span><div class="pr">' + (c.own ? '<span style="color:#4a9a55">À toi !</span>' : '<img src="assets/ui/deco/coco.png" alt="">' + pz(c)[0] + '<img src="assets/ui/deco/coquillage.png" alt="">' + pz(c)[1]) + '</div>' + (!c.own && isPromo(c) ? '<span class="promo">-50%</span>' : '') + (c.wait ? '<span class="wt">' + ic('colis') + '</span>' : sure === c.key ? '<span class="su">Acheter ?</span>' : '') + '</button>';
  function draw() {
    const s = st(); if (!s) return; let h = ''; const o2 = ov.querySelector('.bd2'), keep = o2 && ov.dataset.v === view + sty ? o2.scrollTop : 0; ov.dataset.v = view + sty;
    if (view === 'ring') {
      h = '<div class="ph call"><div class="cv"><img src="' + face(ring) + '" alt=""></div><div class="nm">' + ring.name + '</div><button class="yes" data-a="yes" aria-label="Décrocher">' + ic('btn_oui') + '</button><button class="no" data-a="no" aria-label="Raccrocher">' + ic('btn_non') + '</button></div>';
      ov.innerHTML = h; return;
    }
    h = '<div class="ph"><button class="cl" data-a="x">×</button><div class="hd">';
    if (view === 'list') {
      h += ic('ico_tel', 'pp') + '<b class="wn">Contacts</b></div><div class="bd2">';
      (s.parcels || []).forEach(() => { h += '<button class="ct" data-a="open">' + ic('colis') + '<span class="et">Ouvrir mon colis</span></button>'; });
      s.inbox.slice().reverse().forEach(m => { h += '<div class="bu">' + ic(m.k === 'colis' ? 'n_colis' : m.k === 'appel' ? 'n_appel' : 'n_msg', 'mi').replace('<img', '<img style="width:24px;vertical-align:middle;margin-right:6px"') + m.t + '</div>'; });
      [TROUVE].concat(people()).forEach(p => { h += '<button class="ct" data-who="' + p.id + '"><img src="' + face(p) + '" alt=""><span class="et">' + nm2(p.name) + '</span></button>'; });
      h += '</div>';
    } else if (view === 'style') {
      const L = window.decoStyle ? decoStyle(sty) : [], n = L.filter(c => c.own).length;
      h += '<img class="pp" src="' + face(TROUVE) + '" alt=""><b class="wn">' + STY.find(o => o[0] === sty)[1] + '</b><button class="bk" data-a="back" aria-label="Retour"></button></div><div class="bd2"><img class="big" src="' + T + 'style_' + sty + '.webp" alt=""><div class="bu"' + (note ? ' style="position:sticky;top:0;z-index:3;box-shadow:0 2px 8px #0003"' : '') + '>' + (note || (n === L.length ? 'Bravo ! Tu as toute la collection !' : 'Tu as ' + n + ' meuble' + (n > 1 ? 's' : '') + ' sur ' + L.length + '. Trois achats par jour, livrés le lendemain !')) + '</div><div class="cat">' + L.map(cell).join('') + '</div></div>';
    } else {
      h += '<img class="pp" src="' + face(who) + '" alt=""><b class="wn">' + nm2(who.name) + '</b><button class="ac" data-a="call" aria-label="Appeler">' + ic('n_appel') + '</button><button class="bk" data-a="back" aria-label="Retour"></button></div><div class="bd2">';
      (s.log && s.log[who.id] || []).forEach(m => { h += '<div class="bu' + (m.me ? ' me' : '') + '">' + m.t + '</div>'; });
      if (who.id === 'trouvetout') {
        const L0 = (window.decoCatalog && decoCatalog()) || [], dn = (window.mini && mini.dayNo) | 0, rk = c => { let x = dn * 7919; for (const ch of c.key) x = (x * 31 + ch.charCodeAt(0)) % 100003; return (x * 48271 + 11) % 99991; };
        const TY = { lp: 'lampe', lad: 'lampe', app: 'lampe', sus: 'lampe', litd: 'lit', lits: 'lit', tb: 'table' }, ty = c => { const f = (c.m || c.cat).replace(/I?\d$/, ''); return TY[f] || f; };   // le type d'objet : lampe, lit, table, douche…
        const wt = L0.filter(c => c.wait), vu = {}; wt.forEach(c => { vu[ty(c)] = 1; });
        const ne = L0.filter(c => !c.wait).sort((a, b) => rk(a) - rk(b)).filter(c => { const t = ty(c); if (vu[t]) return false; return vu[t] = 1; }), tx = c => c.cat === 'mur' || c.cat === 'sol', L = wt.concat(ne.filter(c => !tx(c)).slice(0, Math.max(0, 7 - wt.length)), ne.filter(tx));   // ce soir, au hasard : jamais deux fois le même type d'objet
        if (L.length) h += '<div class="bu">Hou hou ! Voici mes trouvailles de ce soir. Demain, il y en aura d\'autres !</div>';
        if (!L.length) h += '<div class="bu">Tu as déjà tous mes meubles ! Reviens plus tard, hou hou !</div>';
        else h += '<div class="cat">' + L.map(cell).join('') + '</div>';
        h += '<div class="bu">Et voici mes collections. Touche une maison pour voir tous ses meubles !</div><div class="sty">' + STY.map(([n, l]) => '<button data-sty="' + n + '"><img src="' + T + 'style_' + n + '.webp" alt=""><span>' + l + '</span></button>').join('') + '</div>';
      }
      h += '</div><button class="snd" data-a="msg" aria-label="Envoyer un message"></button>';
    }
    ov.innerHTML = h + '</div>';
    const b2 = ov.querySelector('.bd2'); if (b2 && view === 'chat' && who.id !== 'trouvetout') b2.scrollTop = b2.scrollHeight; else if (b2) b2.scrollTop = keep;
    if (b2) { const ph = ov.querySelector('.ph'), r = document.createElement('div'), th = document.createElement('i'); r.className = 'sbr'; r.appendChild(th); ph.appendChild(r); const up = () => { const k = b2.clientHeight / b2.scrollHeight; r.style.display = k < .99 ? '' : 'none'; th.style.height = Math.max(12, k * 100) + '%'; th.style.top = (b2.scrollTop / b2.scrollHeight * 100) + '%'; }; b2.addEventListener('scroll', up); setTimeout(up, 50); up(); }   // barre de défilement toujours visible (iPhone)
  }
  function log(p, t, me) { const s = st(); s.log = s.log || {}; (s.log[p.id] = s.log[p.id] || []).push({ t, me: !!me }); if (s.log[p.id].length > 60) s.log[p.id].shift(); }
  const isPromo = c => { const s = st(); return !!(s && s.promo && s.promo.keys.includes(c.key)); }, pz = c => isPromo(c) ? c.price.map(v => Math.ceil(v / 2)) : c.price;
  function find(id) { return id === 'trouvetout' ? TROUVE : people().find(p => p.id === id); }
  function talk(p, inc) {   // inc : c'est lui qui appelle
      // décrocher ou appeler : une petite conversation
    const lines = night() && p.id !== 'trouvetout' ? [NIGHT_TXT] : p.id === 'trouvetout' ? [pick(LINES.trouvetout)] : [lineOf(p), pick(BYE)];
    const dm = !night() && p.k && window.brTel ? brTel.lines(p.k) : null; if (dm) { lines.length = 0; lines.push(...dm.t); }   // une quête secondaire de l'atelier
    lines.forEach(t => log(p, t)); close();
    try { openDialog(p.name, lines, () => { if (p.id === 'trouvetout' && !inc) { who = p; view = 'chat'; ov.style.display = 'flex'; draw(); } if (dm) { try { player.state = 'free'; } catch (e) {} dm.end(); } }, face(p)); } catch (e) {}
  }
  function onTap(e) {
    const b = e.target.closest('button'); if (!b) { if (e.target === ov && view !== 'ring') close(); return; }
    const d = b.dataset, s = st();
    if (d.a === 'x') return close();
    if (d.a === 'open') { close(); return openParcel(); }
    if (d.a === 'back') { sure = note = ''; view = view === 'style' ? 'chat' : 'list'; return draw(); }
    if (d.sty) { sure = note = ''; sty = +d.sty; view = 'style'; return draw(); }
    if (d.who) { who = find(d.who); view = 'chat'; s.inbox = s.inbox.filter(m => m.who !== who.id); badge(); try { save(); } catch (er) {} return draw(); }
    if (d.a === 'yes') { const p = ring; s.inbox = s.inbox.filter(m => m.who !== p.id || m.k !== 'appel'); badge(); return talk(p, true); }
    if (d.a === 'no') { const p = ring; log(p, 'Appel manqué'); close(); return; }
    if (d.a === 'call') { if (night() && who.id !== 'trouvetout') { log(who, NIGHT_TXT); return draw(); } return talk(who); }
    if (d.a === 'msg') {
      if (night() && who.id !== 'trouvetout') { log(who, NIGHT_TXT); return draw(); }
      log(who, 'Coucou !', true); draw();
      setTimeout(() => { log(who, who.id === 'trouvetout' ? 'Hou hou ! Que puis-je te trouver aujourd\'hui ?' : lineOf(who)); if (ov.style.display === 'flex' && view === 'chat') draw(); }, 1500); return;
    }
    if (d.buy) {
      const L = decoCatalog(), c = L.find(x => x.key === d.buy); if (!c || c.wait) return;
      if (sure !== c.key) { sure = c.key; note = ''; return draw(); } sure = '';   // on confirme avant d'acheter
      const say2 = x => { log(TROUVE, x); note = x; };
      const dn = (window.mini && mini.dayNo) | 0; if (s.day !== dn) { s.day = dn; s.bought = 0; } if ((s.bought | 0) >= 3) { say2('Hou hou ! Trois colis par jour, c\'est tout ce que mon bateau peut porter. Reviens demain !'); return draw(); }
      if (!decoOrder(c.key, isPromo(c))) { say2('Il te manque des noix de coco ou des coquillages. Reviens quand tu en auras assez !'); return draw(); }
      s.bought = (s.bought | 0) + 1; s.orders.push({ key: c.key, th: c.th, cat: c.cat, day: dn }); say2('Commande notée ! Le colis arrivera demain par le bateau.'); try { renderHud(); save(); } catch (er) {} return draw();
    }
  }

  // ---------- ouverture des colis ----------
  const CATS = { lit: 'Chambre', canape: 'Salon', table: 'Table', cuisine: 'Cuisine', douche: 'Salle de bain', lampe: 'Lampe', mur: 'Mur', sol: 'Sol' };
  const CATN = { lit: 'un nouveau meuble pour la chambre', canape: 'un nouveau canapé', table: 'une nouvelle table', cuisine: 'un nouveau meuble de cuisine', douche: 'un nouveau meuble de salle de bain', lampe: 'une nouvelle lampe', mur: 'un nouveau mur', sol: 'un nouveau sol' };
  function openParcel() {
    setup(); const s = st(); if (!s || !s.parcels || !s.parcels.length) return; document.getElementById('telToast').style.display = 'none';
    let pv = document.getElementById('telPar');
    if (!pv) { pv = document.createElement('div'); pv.id = 'telPar'; document.body.appendChild(pv); const c = document.createElement('style');
      c.textContent = '#telPar{position:fixed;inset:0;z-index:64;display:none;flex-direction:column;align-items:center;justify-content:center;gap:14px;background:rgba(30,20,40,.65)}#telPar .st{position:relative;width:min(80vw,360px);aspect-ratio:506/354;display:flex;align-items:center;justify-content:center}#telPar .bx{position:absolute;inset:0;width:100%;height:100%;object-fit:contain;animation:tpW 1s ease-in-out infinite}#telPar .bx.fond{opacity:.35;transition:opacity .6s}#telPar .it{position:relative;width:52%;display:none;animation:tpI .7s ease-out;filter:drop-shadow(0 0 12px #fff8)}#telPar .tx{font:800 18px "Trebuchet MS",sans-serif;color:#fff;text-align:center;padding:0 20px;text-shadow:0 2px 4px #0008}#telPar .ok{border:0;border-radius:30px;background:#fff;padding:10px 26px;font:800 16px "Trebuchet MS",sans-serif;color:#4b2a7a;display:none}'
        + '@keyframes tpW{0%,100%{transform:rotate(0)}25%{transform:rotate(-6deg) scale(1.04)}75%{transform:rotate(6deg) scale(1.04)}}@keyframes tpO{to{transform:scale(1.5) rotate(10deg);opacity:0}}@keyframes tpI{from{transform:scale(.2) rotate(-20deg);opacity:0}60%{transform:scale(1.15)}to{transform:scale(1);opacity:1}}';
      document.head.appendChild(c); pv.addEventListener('pointerdown', e => e.stopPropagation()); }
    const p = s.parcels[0], left = s.parcels.length;
    pv.innerHTML = '<div class="st"><img class="bx" src="' + T + 'colis_ferme.webp" alt=""><img class="it" src="' + p.th + '" alt=""></div><div class="tx">' + (left > 1 ? left + ' colis à ouvrir ! ' : '') + 'Touche le colis pour l\'ouvrir</div><button class="ok">Super !</button>';
    pv.style.display = 'flex';
    const bx = pv.querySelector('.bx');
    bx.onclick = () => { bx.onclick = null; bx.style.animation = 'none'; bx.src = T + 'colis_anim.webp?t=' + Date.now(); try { sfx.star(); } catch (e) {} setTimeout(() => { bx.classList.add('fond'); pv.querySelector('.it').style.display = 'block'; pv.querySelector('.tx').textContent = 'Tu as reçu ' + (CATN[p.cat] || 'un nouveau meuble') + ' ! Va le placer dans le menu Décorer.'; pv.querySelector('.ok').style.display = 'block'; decoGrant(p.key); s.parcels.shift(); try { save(); } catch (e) {} badge(); }, 1900); };
    pv.querySelector('.ok').onclick = () => { pv.style.display = 'none'; if (s.parcels.length) setTimeout(openParcel, 250); };
  }
  window.telParcel = openParcel;
  window.telOpen = id => { setup(); const s = st(); if (!s) return; ov.style.display = 'flex'; try { player.mvx = player.mvy = 0; } catch (e) {} if (id) { who = find(id); view = 'chat'; } else view = 'list'; draw(); };
  window.__telRing = id => { setup(); ring = find(id); view = "ring"; ov.style.display = "flex"; draw(); };
  window.telOn = () => !!ov && ov.style.display === 'flex';

  // ---------- les événements : colis livrés, appels et messages des habitants ----------
  let nextCall = now() + 240, pend = null;   // pend : l'appel qui sonne en ce moment
  const OWL_MSG = 'Hou hou ! Ce soir, mon stand est sur la grande plage. Viens voir mes trouvailles !';
  const calm = () => { try { if (dlg.open || player.state !== 'free' || (window.decoOpen && decoOpen()) || telOn()) return false; } catch (e) { return false; } const el = document.elementFromPoint(innerWidth / 2, innerHeight / 2); return !!el && el.tagName === 'CANVAS'; };   // jamais pendant un jeu, un dialogue ou un menu
  function ringIn(p) {   // ça sonne : un bandeau avec le portrait, on touche pour répondre (rien ne coupe le jeu)
    pend = { p, end: now() + 14 }; toast('n_appel', (p.k === 'rose' ? 'Maman' : p.k === 'kahn' ? 'Papa' : p.name) + ' t\'appelle ! Touche pour répondre');
    const e = document.getElementById('telToast'), im = e.querySelector('img'), f = face(p); if (f) { im.src = f; im.style.cssText = 'border-radius:50%;object-fit:cover;background:#fff'; } clearTimeout(e.h); e.classList.add('ring');
    [1300, 2600].forEach(d => setTimeout(() => { if (pend) try { sfx.talk(); } catch (er) {} }, d));
  }
  function ringEnd(missed) { const p = pend && pend.p; pend = null; const e = document.getElementById('telToast'); e.classList.remove('ring'); e.style.display = 'none'; if (missed && p) { log(p, 'Appel manqué'); const s = st(); s.inbox = s.inbox.filter(m => !(m.k === 'appel' && m.who === p.id)); s.inbox.push({ k: 'appel', who: p.id, t: p.name + ' a essayé de t\'appeler' }); badge(); try { save(); } catch (er) {} } }
  window.__telCall = id => ringIn(find(id));
  function tick() {
    setup(); const s = st();
    let playing = false; try { playing = !!started && !cine; } catch (e) {}
    btn.style.display = 'none'; if (!s || !playing) return;
    const t = now();
    try { const wk = Math.floor(((window.mini && mini.dayNo) | 0) / 7); if (s.papaWk == null) s.papaWk = wk; if (s.papaWk !== wk && !night()) { s.papaWk = wk; const p = people().find(q => q.k === 'kahn'); if (p) { inv.fish = (inv.fish || 0) + 1; log(p, 'Ma puce, je t\'ai gardé un beau poisson, il est dans ton sac. C\'est cadeau ! Bisous.'); s.inbox.push({ k: 'msg', who: p.id, t: 'Papa t\'a gardé un poisson' }); badge(); toast('n_msg', 'Papa t\'a gardé un poisson !'); try { renderHud(); save(); } catch (e) {} } } } catch (e) {}   // une fois par semaine de jeu : Papa garde un poisson gratuit pour Myah
    const ok = o => o.day != null ? ((window.mini && mini.dayNo) | 0) !== o.day : o.at <= t;   // le colis arrive le jour suivant
    s.orders.filter(ok).forEach(o => { (s.parcels || (s.parcels = [])).push({ key: o.key, th: o.th, cat: o.cat }); toast('n_colis', 'Un colis est arrivé ! Touche pour l\'ouvrir'); });
    s.orders = s.orders.filter(o => !ok(o));
    let busy = false; try { busy = dlg.open || player.state !== 'free' || (window.decoOpen && decoOpen()) || telOn(); } catch (e) {}
    if (!s._clean) { s._clean = 1; s.inbox = s.inbox.filter(m => m.who === 'trouvetout' || m.k === 'colis'); }
    try { const wk = Math.floor(((window.mini && mini.dayNo) | 0) / 7); if (!s.promo || s.promo.wk !== wk) { const L = (window.decoCatalog && decoCatalog()) || []; if (L.length && !busy && !night()) { const K = L.map(c => c.key).sort(() => Math.random() - .5).slice(0, 4); s.promo = { wk, keys: K }; log(TROUVE, 'Hou hou ! Les promos de la semaine : 4 meubles à moitié prix dans mon catalogue. Viens vite voir !'); s.inbox.push({ k: 'msg', who: 'trouvetout', t: 'Les promos de la semaine de Monsieur Trouvetout' }); toast('n_msg', 'Promos de la semaine !'); try { save(); } catch (e) {} } } } catch (e) {}   // une fois par semaine de jeu : 4 meubles à moitié prix
    // les habitants appellent de temps en temps : deux appels par semaine de jeu (un en début, un en fin de semaine), un habitant au hasard, seulement en journée ; le hibou envoie un petit mot les jours où il vient
    if (pend) { if (t > pend.end || !calm()) ringEnd(true); }
    else if (!night() && calm()) {
      const dn = (window.mini && mini.dayNo) | 0, half = Math.floor(dn / 7) * 2 + (dn % 7 >= 4 ? 1 : 0);   // half : demi-semaine en cours
      if ((dn % 7 === 1 || dn % 7 === 4) && s.owlDay !== dn) { s.owlDay = dn; log(TROUVE, OWL_MSG); s.inbox = s.inbox.filter(m => m.owl !== 1); s.inbox.push({ k: 'msg', owl: 1, who: 'trouvetout', t: 'Monsieur Trouvetout sera sur la plage ce soir' }); toast('n_msg', 'Monsieur Trouvetout sera sur la plage ce soir !'); try { save(); } catch (e) {} }
      else if (t > nextCall && s.callHalf !== half) {
        const L = people().filter(p => p.k !== s.lastC && !nearby(p));
        if (L.length) { const dk = window.brTel && brTel.next(k => people().some(q => q.k === k && !nearby(q))), p = dk ? people().find(q => q.k === dk) : pick(L); s.lastC = p.k; s.callHalf = half; nextCall = t + 240; ringIn(p); }
      }
    }
    badge();
  }
  setInterval(tick, 2000);
})();
