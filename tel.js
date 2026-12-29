// Le téléphone de Myah : commandes chez Monsieur Trouvetout, appels et messages des habitants
(function () {
  const T = 'assets/tel/';
  const ic = (n, c) => '<img src="' + T + n + '.webp' + (n === 'ico_tel' ? '?v=3' : '') + '" alt=""' + (c ? ' class="' + c + '"' : '') + '>';
  const st = () => (window.decoTel && decoTel()) || null;
  const night = () => { try { const h = hr(); return nightAmt() > .3 && !(h >= 12 && h < 21); } catch (e) { return false; } };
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
    try { QUESTS.forEach(q => { if (q.sprite && (OK.includes(q.id) || q.id === 'toto' && window.zyAppel && zyAppel())) L.push({ id: 'q_' + q.id, k: q.id, name: q.id === 'rose' ? 'Maman' : String(q.who).split(',')[0].trim(), ref: q }); }); } catch (e) {}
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
      + '#telOv .ph.call{background-image:url(' + T + 'ecran_appel.webp?v=2)}#telOv .hd{position:absolute;left:0;right:0;top:0;height:17%}#telOv .hd .pp{position:absolute;left:18.26%;top:72.4%;width:11.8%;aspect-ratio:1;transform:translate(-50%,-50%);border-radius:50%;object-fit:cover;background:#fff}#telOv .wn{position:absolute;left:31%;right:37%;top:58%;height:32%;display:flex;flex-direction:column;justify-content:center;align-items:center;text-align:center;background:#fff8ea;box-shadow:0 0 0 3px #c9a35a;border-radius:99px;padding:0 6px;white-space:nowrap;font:800 14px Swa,\"Trebuchet MS\",sans-serif;color:#4b2a7a;line-height:1.05;overflow:hidden}#telOv .hd .ac{position:absolute;right:23%;top:58%;width:34px;height:34px;padding:3px}#telOv .hd .bk{position:absolute;right:9%;top:56%;width:11%;aspect-ratio:1;border:0;background:none;font-size:0}#telOv .snd{position:absolute;left:42.8%;width:14.4%;bottom:7.5%;aspect-ratio:1;border:0;border-radius:50%;background:none}'
      + '#telOv .bd2{position:absolute;left:8%;right:8%;top:18.6%;bottom:17.5%;padding-bottom:14px;-webkit-mask-image:linear-gradient(#000 92%,transparent);mask-image:linear-gradient(#000 92%,transparent);overflow-y:scroll;-webkit-overflow-scrolling:touch;overscroll-behavior:contain;scrollbar-width:thin;scrollbar-color:#4b2a7a #efe3f5;display:flex;flex-direction:column;gap:8px;padding:6px}#telOv .ct{display:flex;align-items:center;gap:10px;border:0;background:#fff8ea;box-shadow:0 0 0 3px #c9a35a;border-radius:16px;margin:4px 16px;padding:4px 8px;font:700 15px Swa,"Trebuchet MS",sans-serif;color:#4b2a7a;text-align:left}#telOv .ct img{width:40px;height:40px;border-radius:50%;object-fit:cover;background:#f3e2c3;box-shadow:0 0 0 2px #c9a35a}#telOv .ct img[src*="portraits/"]{width:46px;height:46px;background:none;box-shadow:none;object-fit:contain}#telOv .cv img[src*="portraits/"]{object-fit:contain}'
      + '#telOv .et{flex:1;min-height:36px;font-size:14px;display:flex;flex-direction:column;justify-content:center;align-items:flex-start;padding:2px 4px;line-height:1.1;text-align:left;font-weight:800}#telOv .et small,#telOv .wn small{display:block;font-size:11px;font-weight:600;opacity:.8}'
      + '#telOv .bd2>*{flex-shrink:0}#telOv .bd2,#telOv .bd2 *{touch-action:pan-y}#telOv .cat .promo{position:absolute;top:2px;left:2px;background:#e8503a;color:#fff;border-radius:8px;font:800 10px Swa,sans-serif;padding:1px 4px}#telOv .sbr{position:absolute;right:4.2%;top:19%;bottom:16%;width:6px;border-radius:6px;background:#efe3f5;pointer-events:none}#telOv .sbr i{position:absolute;left:0;right:0;border-radius:6px;background:#8a5cc4}#telOv .bd2{padding-right:10px}#telOv .bd2::-webkit-scrollbar{width:6px;display:block}#telOv .bd2::-webkit-scrollbar-thumb{background:#4b2a7a;border-radius:6px}'
      + '#telOv .bu{max-width:82%;padding:8px 12px;border-radius:16px;font:15px Swa,"Trebuchet MS",sans-serif;line-height:1.3;color:#3d2a55;background:#fff}#telOv .bu.me{align-self:flex-end;background:#e4d6fa}'
      + '#telOv .ft{position:absolute;left:8%;right:8%;bottom:3.5%;height:8%;display:flex;justify-content:center;align-items:center;gap:14px}#telOv .ft button,#telOv .ac{border:0;background:none;border-radius:50%;width:50px;height:50px;padding:0;box-shadow:none}#telOv .ft img,#telOv .ac img{width:100%;height:100%;object-fit:contain}'
      + '#telOv .cat .su{position:absolute;left:3px;right:3px;bottom:3px;background:#6cc070;color:#fff;border-radius:9px;font:800 12px Swa,"Trebuchet MS",sans-serif;padding:5px 0}#telOv .sty{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:7px}#telOv .sty button{border:0;background:#fffaf2;border-radius:12px;padding:4px}#telOv .sty img{width:100%;border-radius:9px;display:block}#telOv .sty span{display:block;font:800 13px Swa,"Trebuchet MS",sans-serif;color:#7a5a8f;padding:3px 0 1px}#telOv .big{width:100%;border-radius:14px;display:block}'
      + '#telOv .cat{display:grid;grid-template-columns:repeat(3,1fr);gap:6px}#telOv .cat button{position:relative;border:0;background:#fffaf2;border-radius:12px;padding:4px;aspect-ratio:1}#telOv .cat button img.t{width:100%;height:58%;object-fit:contain}#telOv .cat .cn{display:block;font:800 11px Swa,"Trebuchet MS",sans-serif;color:#7a5a8f;line-height:1.1}#telOv .cat .pr{display:flex;justify-content:center;gap:2px;font:800 12px Swa,sans-serif;color:#4b2a7a;align-items:center}#telOv .cat .pr img{width:16px;height:16px}#telOv .cat .wt{position:absolute;inset:0;background:#fffaf2cc;border-radius:12px;display:flex;align-items:center;justify-content:center}#telOv .cat .wt img{width:50%}'
      + '#telOv .stl{position:absolute;inset:0;overflow:hidden;background:linear-gradient(#eba796,#f3c79a 45%,#dcb987)}#telOv .stl:not(.wide) .flou{display:none}#telOv .stl .flou{position:absolute;inset:-5%;width:110%;height:110%;object-fit:cover;filter:blur(14px)}#telOv .stl .etal{position:absolute;left:0;top:0;width:1500px;height:2000px;max-width:none;transform-origin:0 0;-webkit-mask-image:linear-gradient(transparent,#000 6%,#000 99%,transparent);mask-image:linear-gradient(transparent,#000 6%,#000 99%,transparent)}#telOv .stl.wide .etal{-webkit-mask-image:linear-gradient(90deg,transparent,#000 5%,#000 95%,transparent);mask-image:linear-gradient(90deg,transparent,#000 5%,#000 95%,transparent)}#telOv .stl .cl{right:10px;top:calc(10px + env(safe-area-inset-top,0px));width:44px;height:44px}#telOv .stl .livre{position:absolute;border:0;background:none;padding:0;animation:telLv 1.6s ease-in-out infinite}#telOv .stl .livre img{display:block;width:100%;height:100%}@keyframes telLv{50%{filter:brightness(1.09)}}#telOv .stl .hib{position:absolute;border-radius:50%;background:#fff8ea;box-shadow:0 0 0 3px #c9a35a}#telOv .stl .bul{position:absolute;left:14px;right:66px;top:calc(12px + env(safe-area-inset-top,0px));background:#fffaf2;border-radius:16px;padding:10px 14px;font:600 16px/1.25 Swa,"Trebuchet MS",sans-serif;color:#4b2a7a;box-shadow:0 2px 8px #0003}#telOv .stl .pg{position:absolute}#telOv .stl .cat{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));grid-template-rows:repeat(2,minmax(0,1fr));gap:3px;height:100%;padding:0}#telOv .stl .cat button{aspect-ratio:auto;min-width:0;min-height:0;padding:2px 0;background:#fffdf7;border-radius:10px;overflow:hidden}#telOv .stl .cat button img.t{height:54%}#telOv .stl .cat .cn{font-size:clamp(10px,calc(var(--k)*15px),15px)}#telOv .stl .cat .pr{font-size:clamp(11px,calc(var(--k)*16px),16px)}#telOv .stl .tit{height:100%;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:6px;text-align:center;font:600 clamp(12px,calc(var(--k)*18px),18px) Swa,"Trebuchet MS",sans-serif;color:#7a5a8f}#telOv .stl .tit b{font-size:1.45em;color:#4b2a7a}#telOv .stl .tit img{width:96%;border-radius:10px}#telOv .stl .tit img.ow{width:58%;border-radius:50%}#telOv .stl .cote{position:absolute;right:8px;top:8px;bottom:8px;display:flex;flex-direction:column;justify-content:center;gap:8px}#telOv .stl .cote.bas{left:8px;bottom:auto;justify-content:flex-start}#telOv .stl .cote .bul{position:static;margin-right:52px;font-size:13px;padding:7px 10px}#telOv .stl .nav{display:flex;align-items:center;justify-content:center;gap:16px;font:800 16px Swa,sans-serif;color:#4b2a7a}#telOv .stl .nav span{background:#fffaf2;border-radius:14px;padding:5px 12px}#telOv .stl .nav button{width:52px;height:44px;border:0;border-radius:22px;background:#8a5cc4;color:#fff;font:800 28px/1 Swa,sans-serif}#telOv .stl .nav button:disabled{opacity:.3}#telOv .stl .tabs{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:6px;max-width:620px;width:100%;margin:0 auto}#telOv .stl .tabs button{border:0;border-radius:12px;background:#fffaf2;padding:3px;min-width:0}#telOv .stl .tabs button.on{box-shadow:0 0 0 3px #8a5cc4}#telOv .stl .tabs img{display:block;width:100%;aspect-ratio:640/387;object-fit:cover;border-radius:9px}#telOv .stl .tabs img.ow{object-fit:contain}#telOv .stl .tabs span{display:block;font:800 11px/1.1 Swa,"Trebuchet MS",sans-serif;color:#7a5a8f;padding:3px 0 2px}#telOv .stl.wide .tabs span{font-size:9px;letter-spacing:-.3px}#telOv .stl.wide .askb{border-radius:0}#telOv .stl .askb{border-radius:0}#telOv .stl .cat button.sel{background:#e4d6fa;box-shadow:0 0 0 3px #7a4fc0}#telOv .ach{display:inline-flex;align-items:center;justify-content:center;gap:4px;border:0;border-radius:22px;background:#4a9a55;color:#fff;font:800 15px Swa,"Trebuchet MS",sans-serif;padding:8px 14px;min-height:40px;margin:0 auto;z-index:3}#telOv .ach img{width:20px;height:20px;object-fit:contain}#telOv .askb{position:absolute;inset:0;z-index:6;display:flex;align-items:center;justify-content:center;background:rgba(40,25,50,.55);border-radius:24px}#telOv .askc{box-sizing:border-box;width:min(82%,270px);max-height:96%;overflow:auto;background:#fff8ea;border-radius:20px;padding:14px;text-align:center;color:#4b2a7a;font:600 16px Swa,"Trebuchet MS",sans-serif;box-shadow:0 4px 16px #0006}#telOv .askc .t{display:block;margin:0 auto 4px;width:auto;height:min(110px,18vh);max-width:100%;object-fit:contain}#telOv .askc b{font-size:19px}#telOv .askc .pr{display:flex;align-items:center;justify-content:center;gap:5px;margin:6px 0 10px;font:800 18px Swa,sans-serif}#telOv .askc .pr img{width:24px;height:24px;object-fit:contain}#telOv .askc button{display:block;width:100%;min-height:44px;margin:7px 0 0;border:0;border-radius:22px;font:800 16px Swa,"Trebuchet MS",sans-serif}#telOv .askc .y{background:#4a9a55;color:#fff}#telOv .askc .n{background:#e6d9fc;color:#4b2a7a}#telOv .cl{position:absolute;z-index:4;right:-6px;top:-6px;width:46px;height:46px;border:0;border-radius:50%;background:#fff8ea;box-shadow:0 0 0 3px #c9a35a;font:800 22px Swa,sans-serif;color:#4b2a7a;box-shadow:0 2px 6px #0005}'
      + '#telOv .cv{position:absolute;left:31%;width:38%;top:17.1%;aspect-ratio:1;border-radius:50%;overflow:hidden}#telOv .cv img{width:100%;height:100%;object-fit:cover}#telOv .nm{position:absolute;left:18%;right:18%;top:43%;height:7%;overflow:hidden;white-space:nowrap;display:flex;align-items:center;justify-content:center;font:800 15px Swa,"Trebuchet MS",sans-serif;color:#4b2a7a}'
      + '#telOv .yes,#telOv .no{position:absolute;top:56.2%;width:27%;aspect-ratio:1;border:0;border-radius:50%;background:none;z-index:2;touch-action:manipulation}#telOv .yes{left:15.1%}#telOv .no{left:57.9%}#telOv .yes,#telOv .no{padding:0}#telOv .yes img,#telOv .no img{width:100%;height:100%;display:block}#telOv .yes{animation:tlY 1s ease-in-out infinite}@keyframes tlY{50%{transform:scale(1.08)}}'
      + '#telToast{position:fixed;box-sizing:border-box;width:max-content;max-width:min(88vw,460px);left:50%;top:calc(env(safe-area-inset-top) + 14px);transform:translateX(-50%);z-index:63;display:none;align-items:center;gap:10px;background:#fffaf2;border-radius:30px;padding:6px 16px 6px 6px;font:700 15px Swa,"Trebuchet MS",sans-serif;color:#4b2a7a;box-shadow:0 3px 10px #0004}#telToast img{width:44px;height:44px}#telToast.ring{cursor:pointer;box-shadow:0 0 0 3px #7ac77a,0 3px 10px #0004}#telToast.ring img{animation:tlR .5s ease-in-out infinite}@keyframes tlR{0%,100%{transform:rotate(-9deg)}50%{transform:rotate(9deg) scale(1.08)}}@media (max-height:480px){#telOv .wn{font-size:11px}#telOv .bu{font-size:12px;padding:5px 9px}#telOv .ct{margin:3px 6px;padding:3px 6px;gap:6px}#telOv .ct .et{font-size:12px;min-width:0;padding:2px 0}#telOv .ct .et small{font-size:9px}#telOv .ct img,#telOv .ct img[src*="portraits/"]{width:34px;height:34px}#telOv .hd .ac{width:26px;height:26px;right:21%;top:60%}#telOv .wn{left:29%;right:39%}#telOv .wn small{display:none}#telOv .wn{font-size:10px}#telOv .cat{grid-template-columns:repeat(2,minmax(0,1fr))}#telOv .cl{width:36px;height:36px}}';
    document.head.appendChild(s);
  }
  function setup() {
    if (btn) return; css();
    btn = document.createElement('button'); btn.id = 'telBtn'; btn.setAttribute('aria-label', 'Téléphone'); btn.innerHTML = ic('ico_tel') + '<img class="bd" alt="" style="display:none">'; document.body.appendChild(btn);
    btn.addEventListener('click', e => { e.stopPropagation(); window.telOpen(); });
    ov = document.createElement('div'); ov.id = 'telOv'; document.body.appendChild(ov);
    ov.addEventListener('click', onTap);
    ov.addEventListener('pointerdown', e => { sx = view === 'stall' && stage && !ov.querySelector('.askb') ? e.clientX : null; }); ov.addEventListener('pointerup', e => { if (sx == null) return; const dx = e.clientX - sx; sx = null; if (Math.abs(dx) > 50) { const b = ov.querySelector('[data-pg="' + (dx < 0 ? 1 : -1) + '"]'); if (b && !b.disabled) { pg += dx < 0 ? 1 : -1; note = ''; draw(); } } });   // on tourne aussi la page en glissant le doigt ov.addEventListener('pointerdown', e => e.stopPropagation());
    const t = document.createElement('div'); t.id = 'telToast'; document.body.appendChild(t);
    t.addEventListener('click', () => { if (pend) { const p = pend.p; ringEnd(false); window.__telRing(p.id); return; } t.style.display = 'none'; const s = st(); window.telOpen(); });
  }
  function toast(icon, txt) { if (pend && icon !== 'n_appel') ringEnd(true); const t = document.getElementById('telToast'); t.dataset.ic = icon; t.innerHTML = ic(icon) + '<span>' + txt + '</span>'; t.style.display = 'flex'; clearTimeout(t.h); t.h = setTimeout(() => t.style.display = 'none', icon === 'n_colis' ? 9000 : 5000); try { sfx.talk(); } catch (e) {} }
  function badge() { const s = st(); const bag = document.getElementById('bagB'); if (!bag || !s) return; let b = bag.querySelector('.telBd'); if (!b) { b = document.createElement('img'); b.className = 'telBd'; b.alt = ''; b.style.cssText = 'position:absolute;right:-6px;top:-6px;width:28px;height:28px;pointer-events:none'; if (getComputedStyle(bag).position === 'static') bag.style.position = 'relative'; bag.appendChild(b); } const n = s.inbox.length + (s.parcels || []).length; if ((s.parcels || []).length) s.inbox.unshift({ k: 'colis', who: 'x', t: '' }), s.inbox.shift(); b.style.display = n ? '' : 'none'; if (n) b.src = T + ((s.parcels || []).length ? 'n_colis' : s.inbox[0].k === 'appel' ? 'n_appel' : 'n_msg') + '.webp'; }
  const close = () => { ov.style.display = 'none'; ring = null; try { player.state = player.state === 'tel' ? 'free' : player.state; } catch (e) {} };

  // le catalogue de Monsieur Trouvetout : une collection complète par style, avec la maison meublée en photo
  const STY = [[3, 'Coquillage'], [4, 'Hibiscus'], [5, 'Lagon'], [6, 'Nuit étoilée'], [0, 'Bambou'], [1, 'Bois flotté'], [2, 'Bois sombre']];
  const PN = { litd: 'Grand lit', lits: 'Lit superposé', chev: 'Table de nuit', canap: 'Canapé', table: 'Table', tb: 'Table basse', cuis: 'Cuisinière', plan: 'Évier', range: 'Buffet', etag: 'Étagères', buf: 'Buffet', frigo: 'Frigo', lav: 'Lavabo', wc: 'Toilettes', dch: 'Douche', lp: 'Petite lampe', lad: 'Grande lampe', app: 'Applique', sus: 'Suspension', cj: 'Coffre' };
  /* les collections s'ouvrent une par une, dans l'ordre du catalogue ; Bois sombre (les meubles de départ) et celles déjà commencées restent ouvertes */
  const colL = n => (window.decoStyle && decoStyle(n)) || [], colFin = n => { const L = colL(n); return L.length > 0 && L.every(c => c.own || c.wait); };
  const colOuv = n => { const i = STY.findIndex(o => o[0] === n); return n === 2 || i <= 0 || colFin(STY[i - 1][0]) || colL(n).some(c => c.own || c.wait); };
  const colBloc = () => { const F = {}; STY.forEach(o => { if (!colOuv(o[0])) colL(o[0]).forEach(c => { F[c.key] = 1; }); }); return F; };
  window.colFaite = () => STY.some(o => colFin(o[0])); window.colDonne = n => { const d = decoState(); colL(n).forEach(c => { d.own[c.key] = 1; if (d.wait) delete d.wait[c.key]; }); };
  let sty = null, note = '', cart = [];   // cart : les meubles choisis, à confirmer ensemble
  const resteJ = () => { const s = st(), dn = (window.mini && mini.dayNo) | 0; return s.day === dn ? Math.max(0, 3 - (s.bought | 0)) : 3; }, cartL = () => { const F = colBloc(), L = decoCatalog(), q = cart.map(k => L.find(c => c.key === k)).filter(c => c && !c.own && !c.wait && !F[c.key]); cart = q.map(c => c.key); return q; }, somme = L => L.reduce((a, c) => { const p = pz(c); return a.map((v, i) => v + (p[i] | 0)); }, [0, 0, 0, 0]);
  const prix = (P, pt) => [[P[0], 'assets/ui/deco/coco.png', 'noix de coco'], [P[2], 'assets/spr/perle.png', 'perle'], [P[3], 'assets/ui/items/sp/f_hibiscus.webp', 'fleurs'], [P[1], 'assets/ui/deco/coquillage.png', 'coquillages']].filter(q => q[0]).map(q => '<img src="' + q[1] + '" alt="' + q[2] + '"' + (pt && (P[2] || P[3]) ? ' style="width:13px;height:13px"' : '') + '>' + q[0]).join('');   // les fleurs : pour la collection Hibiscus ; les perles : pour les grands meubles des suivantes
  const cell = c => '<button ' + (c.own ? 'data-own="1" style="opacity:.75"' : 'data-buy="' + c.key + '"' + (cart.includes(c.key) ? ' class="sel"' : '')) + '><img class="t" src="' + c.th + '" alt=""><span class="cn">' + (PN[(c.m || '').replace(/I?\d$/, '')] || CATS[c.cat] || 'Meuble') + '</span><div class="pr">' + (c.own ? '<span style="color:#4a9a55">À toi !</span>' : prix(pz(c), 1)) + '</div>' + (!c.own && isPromo(c) ? '<span class="promo">-50%</span>' : '') + (c.wait ? '<span class="wt">' + ic('colis') + '</span>' : '') + '</button>';
  const pname = c => PN[(c.m || '').replace(/I?\d$/, '')] || CATS[c.cat] || 'Meuble';
  function askBuy(L) {   // une vraie fenêtre Oui / Non : rien n'est acheté sans toucher « Oui »
    const e = document.createElement('div'); e.className = 'askb'; e.dataset.t = Date.now();
    e.innerHTML = '<div class="askc"' + (L.length > 1 ? ' style="width:min(92%,360px)"' : '') + '><div style="display:flex;justify-content:center;gap:8px">' + L.map(c => '<div style="flex:1 1 0;min-width:0"><img class="t" src="' + c.th + '" alt=""' + (L.length > 1 ? ' style="height:min(80px,16vh)"' : '') + '><b' + (L.length > 1 ? ' style="font-size:14px"' : '') + '>' + pname(c) + '</b></div>').join('') + '</div><div>' + (L.length > 1 ? 'Tu veux acheter ces ' + L.length + ' meubles' : 'Tu veux l\'acheter') + '&nbsp;?</div><div class="pr">' + prix(somme(L)) + '</div><button class="y" data-ok="1">Oui, j\'achète</button><button class="n" data-a="nobuy">Non merci</button></div>';
    ov.querySelector('.ph,.stl').appendChild(e);
  }
  function askCol(n) {
    const L = colReste(n), e = document.createElement('div'); e.className = 'askb'; e.dataset.t = Date.now();
    e.innerHTML = '<div class="askc"><img class="t" src="' + T + 'style_' + n + '.webp" alt=""><b>Collection ' + STY.find(o => o[0] === n)[1] + '</b><div>Tu veux acheter ' + (colL(n).length === L.length ? 'toute la collection (' + L.length + ' meubles)' : 'les ' + L.length + ' meubles qui te manquent') + '&nbsp;?</div><div class="pr" style="font-size:13px;opacity:.7;text-decoration:line-through">' + prix(somme(L)) + '</div><div class="pr">' + prix(colPrix(n)) + '</div><button class="y" data-okc="1">Oui, j\'achète</button><button class="n" data-a="nobuy">Non merci</button></div>';
    ov.querySelector('.ph,.stl').appendChild(e);
  }
  function tonight() {   // les trouvailles du soir, au hasard : jamais deux fois le même type d'objet
    const F = colBloc(), L0 = ((window.decoCatalog && decoCatalog()) || []).filter(c => c.wait || !F[c.key]), dn = (window.mini && mini.dayNo) | 0, rk = c => { let x = dn * 7919; for (const ch of c.key) x = (x * 31 + ch.charCodeAt(0)) % 100003; return (x * 48271 + 11) % 99991; };
    const TY = { lp: 'lampe', lad: 'lampe', app: 'lampe', sus: 'lampe', litd: 'lit', lits: 'lit', tb: 'table' }, ty = c => { const f = (c.m || c.cat).replace(/I?\d$/, ''); return TY[f] || f; }, wt = L0.filter(c => c.wait), vu = {}; wt.forEach(c => { vu[ty(c)] = 1; });
    const ne = L0.filter(c => !c.wait).sort((a, b) => rk(a) - rk(b)).filter(c => { const k = ty(c); if (vu[k]) return false; return vu[k] = 1; }), tx = c => c.cat === 'mur' || c.cat === 'sol';
    return wt.concat(ne.filter(c => !tx(c)).slice(0, Math.max(0, 7 - wt.length)), ne.filter(tx));
  }
  // l'étal de Monsieur Trouvetout (image de 1500 × 2000) : on touche le grand livre, il s'ouvre, et on tourne les pages
  let pg = 0, stage = 0, anim = false, sx = null;
  const tf = m => 'translate(' + m.x + 'px,' + m.y + 'px) scale(' + m.k + ')';
  function stall() {
    const W = ov.clientWidth || innerWidth, H = ov.clientHeight || innerHeight, wide = W > H * 1.15, side = wide ? Math.max(190, Math.min(300, W * .32)) : 0;
    const k0 = Math.min(W / 1150, H / 1580), A = { k: k0, x: (W - 1500 * k0) / 2, y: Math.max((H - 1600 * k0) / 2 - 290 * k0, H - 2000 * k0) };
    const k1 = wide ? Math.min((W - side - 16) / 590, (H - 12) / 400) : Math.min(W * .98 / 585, (H - 290) / 400, 1.25), cw = wide ? (W - side) / 2 : W / 2, top = wide ? H / 2 : 104 + 200 * k1, B = { k: k1, x: cw - 752 * k1, y: top - 1045 * k1 };
    const M = stage ? B : A;
    let h = '<div class="stl' + (wide ? ' wide' : '') + '"><img class="flou" src="' + T + 'etal.webp" alt=""><img class="etal" src="' + T + 'etal.webp" alt="" style="transform:' + tf(M) + '"><button class="cl" data-a="x" aria-label="Fermer">×</button>';
    if (!stage) h += '<button class="livre" data-a="livre" aria-label="Ouvrir le catalogue" style="left:' + (A.x + 460 * A.k) + 'px;top:' + (A.y + 830 * A.k) + 'px;width:' + 590 * A.k + 'px;height:' + 420 * A.k + 'px"><img src="' + T + 'couv.webp" alt=""></button><img class="hib" src="' + face(TROUVE) + '" alt="" style="left:' + Math.min(W - 210 * A.k - 12, A.x + 1130 * A.k) + 'px;top:' + (A.y + 1440 * A.k) + 'px;width:' + 210 * A.k + 'px"><div class="bul">Hou hou ! Touche mon grand catalogue pour l\'ouvrir !</div>';
    else {
      const L = sty == null ? tonight() : window.decoStyle ? decoStyle(sty) : [], own = L.filter(c => c.own).length, nom = sty == null ? 'Ce soir' : STY.find(o => o[0] === sty)[1];
      const first = '<div class="tit"><b>' + nom + '</b>' + (sty == null ? '<img class="ow" src="' + face(TROUVE) + '" alt=""><span>Mes trouvailles du jour</span>' : '<img src="' + T + 'style_' + sty + '.webp" alt=""><span>' + (own === L.length ? 'Collection complète, bravo !' : own + ' sur ' + L.length + ' à toi') + '</span>') + '</div>';
      const P = [first]; for (let i = 0; i < L.length; i += 4) P.push('<div class="cat">' + L.slice(i, i + 4).map(cell).join('') + '</div>');
      const n = Math.ceil(P.length / 2); pg = Math.max(0, Math.min(n - 1, pg));
      const page = (x, i) => '<div class="pg" style="left:' + (B.x + x * k1) + 'px;top:' + (B.y + 882 * k1) + 'px;width:' + 226 * k1 + 'px;height:' + 302 * k1 + 'px;--k:' + k1 + '">' + (P[i] || '<div class="tit fin"><img class="ow" src="' + face(TROUVE) + '" alt=""><span>Hou hou ! À demain !</span></div>') + '</div>';
      h += page(513, pg * 2) + page(764, pg * 2 + 1);
      const nav = '<div class="nav"><button data-pg="-1" aria-label="Page d\'avant"' + (pg ? '' : ' disabled') + '>‹</button><span>' + (pg + 1) + ' / ' + n + '</span><button data-pg="1" aria-label="Page suivante"' + (pg < n - 1 ? '' : ' disabled') + '>›</button></div>';
      const tabs = '<div class="tabs"><button data-sty="soir"' + (sty == null ? ' class="on"' : '') + '><img class="ow" src="' + face(TROUVE) + '" alt=""><span>Ce soir</span></button>' + STY.map(([q, l]) => '<button data-sty="' + q + '"' + (sty === q ? ' class="on"' : '') + (colOuv(q) ? '' : ' data-cad="1" style="position:relative"') + '>' + (colOuv(q) ? '' : '<i style="position:absolute;left:0;right:0;top:0;bottom:16px;z-index:1;background:url(assets/ui/deco/cadenas.png) center/auto 78% no-repeat"></i>') + '<img src="' + T + 'style_' + q + '.webp" alt=""' + (colOuv(q) ? '' : ' style="filter:grayscale(.7) brightness(.75)"') + '><span>' + l + '</span></button>').join('') + '</div>';
      const CL = cartL(), bul = '<div class="bul">' + (note || 'Choisis jusqu\'à 3 meubles par jour. Tu les recevras demain matin !') + '</div>', ach = (CL.length ? '<button class="ach" data-a="panier">Acheter ' + CL.length + ' meuble' + (CL.length > 1 ? 's' : '') + ' ' + prix(somme(CL)) + '</button>' : sty != null && colReste(sty).length > 1 ? '<button class="ach" data-a="col" style="position:relative;flex-wrap:wrap"><span>' + (colL(sty).length === colReste(sty).length ? 'Toute la collection' : 'Finir la collection') + '</span><span style="display:inline-flex;align-items:center;gap:4px">' + prix(colPrix(sty)) + '</span>' + (colPromo(sty) ? '<i style="position:absolute;top:-9px;right:-4px;background:#e8503a;border-radius:9px;font:800 12px Swa,sans-serif;padding:2px 6px">-30%</i>' : '') + '</button>' : '');
      h += wide ? '<div class="cote" style="width:' + (side - 12) + 'px">' + bul + ach + nav + tabs + '</div>' : bul + '<div class="cote bas" style="top:' + (B.y + 1250 * k1) + 'px">' + ach + nav + tabs + '</div>';
    }
    ov.innerHTML = h + '</div>';
    if (anim) { anim = false; const e = ov.querySelector('.etal'); if (e.animate) { e.animate([{ transform: tf(stage ? A : B) }, { transform: tf(M) }], { duration: 650, easing: 'ease-in-out' }); ov.querySelectorAll('.pg,.cote,.bul,.livre,.hib').forEach(q => q.animate([{ opacity: 0 }, { opacity: 0, offset: .7 }, { opacity: 1 }], { duration: 900 })); } }
  }
  addEventListener('resize', () => { if (ov && ov.style.display === 'flex' && view === 'stall' && !ov.querySelector('.askb')) draw(); });
  function draw() {
    const s = st(); if (!s) return; if (view === 'chat' && who && who.id === 'trouvetout' && loin()) return; if (view === 'chat' && who && who.id === 'trouvetout') { view = 'stall'; stage = pg = 0; sty = null; note = ''; } if (view === 'stall') return stall(); let h = ''; const o2 = ov.querySelector('.bd2'), keep = o2 && ov.dataset.v === view + sty ? o2.scrollTop : 0; ov.dataset.v = view + sty;
    if (view === 'ring') {
      h = '<div class="ph call"><div class="cv"><img src="' + face(ring) + '" alt=""></div><div class="nm">' + ring.name + '</div><button class="yes" data-a="yes" aria-label="Décrocher">' + ic('btn_oui') + '</button><button class="no" data-a="no" aria-label="Raccrocher">' + ic('btn_non') + '</button></div>';
      ov.innerHTML = h; return;
    }
    h = '<div class="ph"><button class="cl" data-a="x">×</button><div class="hd">';
    if (view === 'list') {
      h += ic('ico_tel', 'pp') + '<b class="wn">Contacts</b></div><div class="bd2">';
      { const n = (s.parcels || []).length; if (n) h += '<div class="bu">' + ic('colis').replace('<img', '<img style="width:44px;float:left;margin-right:8px"') + (n > 1 ? 'Tes ' + n + ' colis sont arrivés ! Va les' : 'Ton colis est arrivé ! Va le') + ' récupérer au comptoir de Maïmaï.</div>'; }
      s.inbox.slice().reverse().forEach(m => { h += '<div class="bu">' + ic(m.k === 'colis' ? 'n_colis' : m.k === 'appel' ? 'n_appel' : 'n_msg', 'mi').replace('<img', '<img style="width:24px;vertical-align:middle;margin-right:6px"') + m.t + '</div>'; });
      (window.tvConnu && !tvConnu() ? [] : [TROUVE]).concat(people(), koas()).forEach(p => { h += '<button class="ct" data-who="' + p.id + '"><img src="' + face(p) + '" alt=""><span class="et">' + nm2(p.name) + '</span></button>'; });
      h += '</div>';
    } else {
      h += '<img class="pp" src="' + face(who) + '" alt=""><b class="wn">' + nm2(who.name) + '</b><button class="ac" data-a="call" aria-label="Appeler">' + ic('n_appel') + '</button><button class="bk" data-a="back" aria-label="Retour"></button></div><div class="bd2">';
      (s.log && s.log[who.id] || []).forEach(m => { h += '<div class="bu' + (m.me ? ' me' : '') + '">' + m.t + '</div>'; });
      if (window.ivPeut && ivPeut(who)) { const B = (x, l) => '<button data-a="inv"' + (x == null ? '' : ' data-m="' + x + '"') + ' style="border:2px solid #c9a35a;border-radius:99px;background:#e4d6fa;color:#4b2a7a;font:800 12.5px Swa,&quot;Trebuchet MS&quot;,sans-serif;white-space:nowrap;padding:9px 12px">' + l + '</button>'; h += '<div class="invs" style="align-self:center;display:flex;flex-wrap:wrap;justify-content:center;gap:6px;margin:4px 0 10px">' + (invQ === who.id ? ivChoix(who).map(q => B(q[0], q[1])).join('') : B(null, 'Inviter sur mon île')) + '</div>'; }
      if (who.k === 'rose' && window.petVeut && petVeut()) h += '<div style="align-self:center;margin:4px 0 10px"><button data-a="pet" style="border:2px solid #c9a35a;border-radius:99px;background:#e4d6fa;color:#4b2a7a;font:800 12.5px Swa,&quot;Trebuchet MS&quot;,sans-serif;padding:9px 12px">Maman, je voudrais un animal !</button></div>';
      h += '</div><button class="snd" data-a="msg" aria-label="Envoyer un message"></button>';
    }
    ov.innerHTML = h + '</div>';
    const b2 = ov.querySelector('.bd2'); if (b2 && view === 'chat' && who.id !== 'trouvetout') b2.scrollTop = b2.scrollHeight; else if (b2) b2.scrollTop = keep;
    if (b2) { const ph = ov.querySelector('.ph'), r = document.createElement('div'), th = document.createElement('i'); r.className = 'sbr'; r.appendChild(th); ph.appendChild(r); const up = () => { const k = b2.clientHeight / b2.scrollHeight; r.style.display = k < .99 ? '' : 'none'; th.style.height = Math.max(12, k * 100) + '%'; th.style.top = (b2.scrollTop / b2.scrollHeight * 100) + '%'; }; b2.addEventListener('scroll', up); setTimeout(up, 50); up(); }   // barre de défilement toujours visible (iPhone)
  }
  function log(p, t, me) { const s = st(); s.log = s.log || {}; (s.log[p.id] = s.log[p.id] || []).push({ t, me: !!me }); if (s.log[p.id].length > 60) s.log[p.id].shift(); }
  // les promos : de temps en temps, au hasard, soit quelques meubles à moitié prix, soit toute une collection à -30 % (s.promo = { fin, keys, col }, s.promoN : jour de la prochaine)
  const jourN = () => (window.mini && mini.dayNo) | 0, promo = () => { const p = (st() || {}).promo; return p && p.fin != null && jourN() <= p.fin && p.fin - jourN() < 5 ? p : null; };
  // toute la collection d'un coup : 15 % de moins que pièce par pièce, livrée dans un seul grand colis
  const colReste = n => colOuv(n) ? colL(n).filter(c => !c.own && !c.wait) : [], colPromo = n => { const p = promo(); return !!p && p.col === n; };
  const colPrix = n => { const T = somme(colReste(n)), P = T.map(v => Math.round(v * (colPromo(n) ? .7 : .85))); if (P.every((v, i) => v === T[i])) P[P.indexOf(Math.max(...P))]--; return P; };
  const manque = P => [['noix de coco', P[0] - (inv.coconut | 0)], ['perle', P[2] - (inv.perle | 0)], ['fleur', P[3] - (inv.flower | 0)], ['coquillage', P[1] - (inv.shell | 0)]].filter(q => q[1] > 0).map(q => q[1] + ' ' + q[0] + (q[1] > 1 && q[0] !== 'noix de coco' ? 's' : '')).join(', ').replace(/, ([^,]*)$/, ' et $1');
  const isPromo = c => { const p = promo(); return !!p && p.keys.includes(c.key); }, pz = c => isPromo(c) ? c.price.map(v => Math.ceil(v / 2)) : c.price;
  const koas = () => { try { return ivGens(); } catch (e) { return []; } };   // les habitants de l'île Koala
  let invQ = null; window.ivMerci = (k, pj) => { const p = people().concat(koas()).find(q => q.k === k); if (p) log(p, pj === 2 ? 'Merci pour cette belle journée sur ton île, Myah ! Je reviendrai te faire une surprise.' : pj ? 'Merci pour la pyjama party, Myah ! C\'était trop bien. On recommence quand ?' : 'Merci pour l\'invitation, Myah ! J\'ai passé un très beau séjour sur ton île.'); };
  function find(id) { return id === 'trouvetout' ? TROUVE : people().concat(koas()).find(p => p.id === id); }
  function loin() {   // le catalogue de la maison ne s'ouvre que sur l'île du Cygne
    if (!window.surCygne || surCygne()) return false; close();
    openDialog(TROUVE.name, ['Hou hou ! Pour meubler ta maison de l\'île du Cygne, écris-moi quand tu seras là-bas, ou passe à mon étal, sur la plage.'].concat(window.surMonIle && surMonIle() ? ['Et pour ton île, viens me voir dans ma maison-arbre !'] : []), () => { try { player.state = 'free'; } catch (e) {} }, face(TROUVE)); return true;
  }
  function talk(p, inc) {   // inc : c'est lui qui appelle
      // décrocher ou appeler : une petite conversation
    if (p.id === 'trouvetout' && loin()) return;
    const lines = night() && p.id !== 'trouvetout' ? [NIGHT_TXT] : p.id === 'trouvetout' ? [pick(LINES.trouvetout)] : [lineOf(p), pick(BYE)];
    const dm = !night() && p.k && window.brTel ? brTel.lines(p.k) : null; if (dm) { lines.length = 0; lines.push(...dm.t); } const zy = p.k === 'toto' && !night() && window.zyAppel && zyAppel(); if (zy) { lines.length = 0; lines.push(...zyLignes()); }   // une quête secondaire de l'atelier
    lines.forEach(t => log(p, t)); close();
    try { openDialog(p.name, lines, () => { if (zy) { try { player.state = 'free'; } catch (e) {} zyDit(); return; } if (p.id === 'trouvetout' && !inc) { who = p; view = 'chat'; ov.style.display = 'flex'; draw(); } if (dm) { try { player.state = 'free'; } catch (e) {} dm.end(); } }, face(p)); } catch (e) {}
  }
  function onTap(e) {
    const b = e.target.closest('button'); if (!b) { if (e.target === ov && view !== 'ring') close(); return; }
    const d = b.dataset, s = st();
    if (d.a === 'x') return close();
    if (d.a === 'back') { note = ''; view = 'list'; return draw(); }
    if (d.a === 'livre') { stage = 1; pg = 0; anim = true; try { sfx.talk(); } catch (er) {} return draw(); }
    if (d.pg) { pg += +d.pg; note = ''; return draw(); }
    if (d.cad) { const i = STY.findIndex(o => o[0] === +d.sty); let j = i - 1; while (j > 0 && !colOuv(STY[j][0])) j--; note = 'Hou hou ! Le cadenas s\'ouvrira bientôt. Termine d\'abord la collection ' + STY[j][1] + ' !'; return draw(); }
    if (d.sty) { note = ''; pg = 0; sty = d.sty === 'soir' ? null : +d.sty; return draw(); }
    if (d.who) { invQ = null; who = find(d.who); view = 'chat'; s.inbox = s.inbox.filter(m => m.who !== who.id); badge(); try { save(); } catch (er) {} return draw(); }
    if (d.a === 'yes') { const p = ring; s.inbox = s.inbox.filter(m => m.who !== p.id || m.k !== 'appel'); badge(); return talk(p, true); }
    if (d.a === 'no') { const p = ring; log(p, 'Appel manqué'); close(); return; }
    if (d.a === 'pet') { log(who, 'Maman, je voudrais un animal !', true); if (night()) { log(who, NIGHT_TXT); return draw(); } log(who, 'Avec plaisir, ma chérie ! Choisis-le bien.'); draw(); const p = who, x = ov.querySelector('[data-a="pet"]'); if (x) x.style.display = 'none'; setTimeout(() => { if (ov.style.display !== 'flex' || who !== p) return; close(); try { save(); petChoix(); } catch (er) {} }, 2200); return; }
    if (d.a === 'inv' && d.m == null) { invQ = who.id; return draw(); }
    if (d.a === 'inv') { const p = who, c = ivChoix(p).find(q => String(q[0]) === d.m); if (!c) return draw(); invQ = null; log(p, c[2], true); draw(); const x = ov.querySelector('.invs'); if (x) x.style.display = 'none'; setTimeout(() => { log(p, night() && c[0] !== 'p' ? NIGHT_TXT : ivInvite(p, c[0])); try { save(); sfx.talk(); } catch (er) {} if (ov.style.display === 'flex' && view === 'chat') draw(); }, 1100); return; }
    if (d.a === 'call') { if (night() && who.id !== 'trouvetout') { log(who, NIGHT_TXT); return draw(); } return talk(who); }
    if (d.a === 'msg') {
      if (night() && who.id !== 'trouvetout') { log(who, NIGHT_TXT); return draw(); }
      log(who, 'Coucou !', true); draw();
      setTimeout(() => { log(who, who.id === 'trouvetout' ? 'Hou hou ! Que puis-je te trouver aujourd\'hui ?' : lineOf(who)); if (ov.style.display === 'flex' && view === 'chat') draw(); }, 1500); return;
    }
    if (d.a === 'nobuy') { const a = ov.querySelector('.askb'); if (a) a.remove(); return; }
    const say2 = x => { log(TROUVE, x); note = x; }, PLEIN = 'Hou hou ! 3 achats par jour, c\'est tout ce que mon bateau peut porter. Reviens demain !';
    if (d.buy) {   // on touche un meuble pour le choisir, on le retouche pour l'enlever
      const c = decoCatalog().find(x => x.key === d.buy); if (!c || c.wait || c.own || colBloc()[d.buy]) return; cartL(); note = '';
      if (cart.includes(d.buy)) cart = cart.filter(k => k !== d.buy); else if (!resteJ()) say2(PLEIN); else if (cart.length >= resteJ()) note = resteJ() > 1 ? 'Tu as déjà choisi tes ' + resteJ() + ' meubles du jour. Touche-en un pour l\'enlever !' : 'Tu peux encore acheter un seul meuble aujourd\'hui. Touche celui que tu as choisi pour l\'enlever !'; else { cart.push(d.buy); try { sfx.talk(); } catch (er) {} } return draw();
    }
    if (d.a === 'col' || d.okc) {
      const n = sty, L = n == null ? [] : colReste(n); if (!L.length) return draw(); if (d.okc && Date.now() - ov.querySelector('.askb').dataset.t < 450) return;
      const P = colPrix(n), M = manque(P); if (M) { say2('Pour toute la collection, il te manque ' + M + '. Tu peux aussi l\'acheter petit à petit !'); return draw(); }
      if (!d.okc) return askCol(n);
      inv.coconut -= P[0]; inv.shell -= P[1]; if (P[2]) inv.perle -= P[2]; if (P[3]) inv.flower -= P[3]; decoAttend(L.map(c => c.key));
      s.orders.push({ key: L[0].key, keys: L.map(c => c.key), th: T + 'style_' + n + '.webp', cat: 'col', nom: STY.find(o => o[0] === n)[1], day: jourN() });
      say2('C\'est noté ! Mon bateau t\'apporte toute la collection demain matin, dans un grand colis, au comptoir de Maïmaï.'); try { sfx.star(); renderHud(); save(); } catch (er) {} return draw();
    }
    if (d.a === 'panier' || d.ok) {
      const L = cartL(), dn = (window.mini && mini.dayNo) | 0; if (!L.length) return draw(); if (d.ok && Date.now() - ov.querySelector('.askb').dataset.t < 450) return;   // un double toucher ne valide pas l'achat
      if (s.day !== dn) { s.day = dn; s.bought = 0; } if (L.length > resteJ()) { say2(PLEIN); return draw(); }
      const P = somme(L), M = manque(P);
      if (M) { say2('Il te manque ' + M + '. Reviens quand tu en auras assez, ou enlève un meuble !'); return draw(); }
      if (!d.ok) return askBuy(L);
      let n = 0; L.forEach(c => { if (!decoOrder(c.key, isPromo(c))) return; n++; s.bought = (s.bought | 0) + 1; s.orders.push({ key: c.key, th: c.th, cat: c.cat, day: dn }); }); cart = [];
      say2('C\'est noté ! Tu recevras ' + (n > 1 ? 'tes ' + n + ' colis' : 'ton colis') + ' demain matin, au comptoir de Maïmaï.'); try { renderHud(); save(); } catch (er) {} return draw();
    }
  }

  // ---------- ouverture des colis ----------
  const CATS = { lit: 'Chambre', canape: 'Salon', table: 'Table', cuisine: 'Cuisine', douche: 'Salle de bain', lampe: 'Lampe', mur: 'Mur', sol: 'Sol' };
  const CATN = { lit: 'un nouveau meuble pour la chambre', canape: 'un nouveau canapé', table: 'une nouvelle table', cuisine: 'un nouveau meuble de cuisine', douche: 'un nouveau meuble de salle de bain', lampe: 'une nouvelle lampe', mur: 'un nouveau mur', sol: 'un nouveau sol' };
  function openParcel(end) {   // au comptoir de Maïmaï ; end : ce qu'on fait quand tout est ouvert
    setup(); const s = st(); if (!s || !s.parcels || !s.parcels.length) return end && end(); document.getElementById('telToast').style.display = 'none';
    let pv = document.getElementById('telPar');
    if (!pv) { pv = document.createElement('div'); pv.id = 'telPar'; document.body.appendChild(pv); const c = document.createElement('style');
      c.textContent = '#telPar{position:fixed;inset:0;z-index:64;display:none;flex-direction:column;align-items:center;justify-content:center;gap:14px;background:rgba(30,20,40,.65)}#telPar .st{position:relative;width:min(80vw,360px);aspect-ratio:506/354;display:flex;align-items:center;justify-content:center}#telPar .bx{position:absolute;inset:0;width:100%;height:100%;object-fit:contain;animation:tpW 1s ease-in-out infinite}#telPar .bx.fond{opacity:.35;transition:opacity .6s}#telPar .it{position:relative;width:52%;display:none;animation:tpI .7s ease-out;filter:drop-shadow(0 0 12px #fff8)}#telPar .tx{font:800 18px Swa,"Trebuchet MS",sans-serif;color:#fff;text-align:center;padding:0 20px;text-shadow:0 2px 4px #0008}#telPar .ok{border:0;border-radius:30px;background:#fff;padding:10px 26px;font:800 16px Swa,"Trebuchet MS",sans-serif;color:#4b2a7a;display:none}'
        + '@keyframes tpW{0%,100%{transform:rotate(0)}25%{transform:rotate(-6deg) scale(1.04)}75%{transform:rotate(6deg) scale(1.04)}}@keyframes tpO{to{transform:scale(1.5) rotate(10deg);opacity:0}}@keyframes tpI{from{transform:scale(.2) rotate(-20deg);opacity:0}60%{transform:scale(1.15)}to{transform:scale(1);opacity:1}}';
      document.head.appendChild(c); pv.addEventListener('pointerdown', e => e.stopPropagation()); }
    const p = s.parcels[0], left = s.parcels.length;
    pv.innerHTML = '<div class="st"><img class="bx" src="' + T + 'colis_ferme.webp" alt=""><img class="it" src="' + p.th + '" alt=""></div><div class="tx">' + (left > 1 ? left + ' colis à ouvrir ! ' : '') + 'Touche le colis pour l\'ouvrir</div><button class="ok">Super !</button>';
    pv.style.display = 'flex';
    const bx = pv.querySelector('.bx');
    bx.onclick = () => { bx.onclick = null; bx.style.animation = 'none'; bx.src = T + 'colis_anim.webp?t=' + Date.now(); try { sfx.star(); } catch (e) {} setTimeout(() => { bx.classList.add('fond'); pv.querySelector('.it').style.display = 'block'; pv.querySelector('.tx').textContent = p.keys ? 'Tu as reçu toute la collection ' + p.nom + ', ' + p.keys.length + ' meubles d\'un coup ! Va les placer dans le menu Décorer.' : 'Tu as reçu ' + (CATN[p.cat] || 'un nouveau meuble') + ' ! Va le placer dans le menu Décorer.'; pv.querySelector('.ok').style.display = 'block'; (p.keys || [p.key]).forEach(k => decoGrant(k)); s.parcels.shift(); try { save(); } catch (e) {} badge(); }, 1900); };
    pv.querySelector('.ok').onclick = () => { pv.style.display = 'none'; if (s.parcels.length) setTimeout(() => openParcel(end), 250); else if (end) end(); };
  }
  window.telFace = k => { const p = people().find(q => q.k === k); return p ? face(p) : ''; }; window.telEcrit = (k, t, moi) => { const p = people().find(q => q.k === k); if (p && st()) log(p, t, moi); };
  window.telParcel = openParcel; window.telColis = () => { const s = st(); return s && s.parcels ? s.parcels.length : 0; };
  window.telOpen = id => { setup(); const s = st(); if (!s) return; ov.style.display = 'flex'; try { player.mvx = player.mvy = 0; } catch (e) {} if (id) { who = find(id); view = 'chat'; } else view = 'list'; draw(); };
  window.__telRing = id => { setup(); ring = find(id); view = "ring"; ov.style.display = "flex"; draw(); };
  window.telOn = () => !!ov && ov.style.display === 'flex';

  // ---------- les événements : colis livrés, appels et messages des habitants ----------
  let nextCall = now() + 240, pend = null, hold = 0;   // pend : l'appel qui sonne en ce moment
  const OWL_MSG = 'Hou hou ! Ce soir, mon stand est sur la grande plage. Viens voir mes trouvailles !';
  let achT = -99; const achat = () => { if (window.enAchat && enAchat()) achT = now(); return now() - achT < 10 && now() >= achT; };   // pendant un achat, et dix secondes après : ni appel ni message
  setInterval(() => { if (!(window.enAchat && enAchat())) return; achT = now(); const e = document.getElementById('telToast'); if (pend) { const s = st(); ringEnd(false); if (s) s.callHalf = null; nextCall = now() + 45; } else if (e && e.dataset.ic === 'n_msg') e.style.display = 'none'; }, 200);   // un appel commencé juste avant s'arrête sans être « manqué » : il reviendra plus tard ; le message, lui, reste dans le téléphone
  const calm = () => { try { if (achat() || dlg.open || player.state !== 'free' || (window.decoOpen && decoOpen()) || telOn()) return false; } catch (e) { return false; } const el = document.elementFromPoint(innerWidth / 2, innerHeight / 2); return !!el && el.tagName === 'CANVAS'; };   // jamais pendant un jeu, un dialogue ou un menu
  function ringIn(p) {   // ça sonne : un bandeau avec le portrait, on touche pour répondre (rien ne coupe le jeu)
    pend = { p, end: now() + 14 }; toast('n_appel', (p.k === 'rose' ? 'Maman' : p.k === 'kahn' ? 'Papa' : p.name) + ' t\'appelle ! Touche pour répondre');
    const e = document.getElementById('telToast'), im = e.querySelector('img'), f = face(p); if (f) { im.src = f; im.style.cssText = 'border-radius:50%;object-fit:cover;background:#fff'; } clearTimeout(e.h); e.classList.add('ring');
    [1300, 2600].forEach(d => setTimeout(() => { if (pend) try { sfx.talk(); } catch (er) {} }, d));
  }
  function ringEnd(missed) { const p = pend && pend.p; pend = null; const e = document.getElementById('telToast'); e.classList.remove('ring'); e.style.display = 'none'; if (missed && p) { log(p, 'Appel manqué'); const s = st(); s.inbox = s.inbox.filter(m => !(m.k === 'appel' && m.who === p.id)); s.inbox.push({ k: 'appel', who: p.id, t: p.name + ' a essayé de t\'appeler' }); badge(); try { save(); } catch (er) {} } }
  window.__telCall = id => ringIn(find(id));
  function platPose(s) {   // une fois par semaine : un habitant a déposé un plat sur la table de la maison
    const L = people(), m = platDuJour(Object.fromEntries(L.map(p => [p.k, p.name.replace('Professeur ', '')]))); if (!m) return false; const p = L.find(q => q.k === m.id);
    log(p, 'Coucou Myah ! Je t\'ai cuisiné ' + m.n + '.' + (m.v ? ' J\'ai cueilli un peu ' + (/^[aeiouy]/.test(m.v) ? 'd\'' : 'de ') + m.v + ' dans ta jardinière, merci !' : '') + ' Le plat t\'attend sur la table, à la maison. Bon appétit !');
    s.inbox.push({ k: 'msg', who: p.id, t: m.de + ' t\'a déposé un plat à la maison' }); toast('n_msg', m.de + ' t\'a déposé ' + m.n + ' sur la table, à la maison !'); try { save(); } catch (e) {} return true;
  }
  function tick() {
    setup(); const s = st();
    let playing = false; try { playing = !!started && !cine; } catch (e) {}
    btn.style.display = 'none'; if (!s || !playing) return;
    const t = now(); try { if (window.suiteTick) suiteTick(); } catch (e) {} try { if (window.ivTick && calm()) ivTick(); } catch (e) {}   // les invités repartent le matin
    try { const wk = Math.floor(((window.mini && mini.dayNo) | 0) / 7); if (s.papaWk == null) s.papaWk = wk; if (s.papaWk !== wk && !night()) { s.papaWk = wk; const p = people().find(q => q.k === 'kahn'); if (p) { inv.fish = (inv.fish || 0) + 1; log(p, 'Ma puce, je t\'ai gardé un beau poisson, il est dans ton sac. C\'est cadeau ! Bisous.'); s.inbox.push({ k: 'msg', who: p.id, t: 'Papa t\'a gardé un poisson' }); badge(); toast('n_msg', 'Papa t\'a gardé un poisson !'); try { renderHud(); save(); } catch (e) {} } } } catch (e) {}   // une fois par semaine de jeu : Papa garde un poisson gratuit pour Myah
    const ok = o => o.day != null ? ((window.mini && mini.dayNo) | 0) !== o.day : o.at <= t;   // le colis arrive le jour suivant
    const Q = night() || !calm() ? [] : s.orders.filter(ok);   // le matin, le bateau dépose les colis chez Maïmaï
    if (Q.length) { s.orders = s.orders.filter(o => !ok(o)); Q.forEach(o => (s.parcels || (s.parcels = [])).push(o.keys ? { key: o.key, keys: o.keys, th: o.th, cat: o.cat, nom: o.nom } : { key: o.key, th: o.th, cat: o.cat })); toast('n_colis', (s.parcels.length > 1 ? 'Tes ' + s.parcels.length + ' colis sont arrivés ! Va les' : 'Ton colis est arrivé ! Va le') + ' récupérer au comptoir de Maïmaï.'); hold = t + 10; try { save(); } catch (e) {} }
    if (window.tvImp && tvImp() === 1 && window.surPlage && surPlage() && calm() && t > (s.tvR || 0) && hr() >= 17.3 && hr() < 22) {   // seulement le tout premier soir, un peu avant 18 h, tant que Myah ne l'a pas rencontré ; ensuite il donne rendez-vous lui-même
      s.tvR = t + 90; hold = t + 8; toast('n_msg', 'On dirait que quelque chose se prépare sur la plage…'); try { save(); } catch (e) {}
    }
    if (t < hold) return badge();   // on laisse le temps de lire
    let busy = false; try { busy = dlg.open || player.state !== 'free' || (window.decoOpen && decoOpen()) || telOn() || achat(); } catch (e) {}
    if (!s._clean) { s._clean = 1; s.inbox = s.inbox.filter(m => m.who === 'trouvetout' || m.k === 'colis'); }
    try {   // les promos arrivent au hasard et durent trois jours ; la suivante vient 3 à 6 jours après la fin
      const dn = jourN(), chez = !!(window.surMonIle && surMonIle()); if (s.promoN == null || s.promoN - dn > 12) s.promoN = dn + 1 + (Math.random() * 3 | 0);
      if (!busy && !night() && surCygne() && tvConnu() && dn >= s.promoN) { const F = colBloc(), L = ((window.decoCatalog && decoCatalog()) || []).filter(c => !F[c.key] && !c.wait), C = STY.map(o => o[0]).filter(n => colReste(n).length > 1), fin = dn + 2;
        s.promoN = fin + 3 + (Math.random() * 4 | 0); let m = null;
        if (C.length && Math.random() < .4) { const n = pick(C); s.promo = { fin, keys: [], col: n }; m = 'Toute la collection ' + STY.find(o => o[0] === n)[1] + ' est à -30 % dans mon catalogue'; }
        else if (L.length) { const K = L.map(c => c.key).sort(() => Math.random() - .5).slice(0, 2 + (Math.random() * 4 | 0)); s.promo = { fin, keys: K }; m = K.length > 1 ? K.length + ' articles sont à moitié prix dans mon catalogue' : 'Un article est à moitié prix dans mon catalogue'; }
        if (m) { log(TROUVE, 'Hou hou ! ' + m + ', pendant trois jours seulement. Viens vite voir !'); s.inbox.push({ k: 'msg', who: 'trouvetout', t: 'Une promo de Monsieur Trouvetout' }); toast('n_msg', 'Promo chez Monsieur Trouvetout !'); try { save(); } catch (e) {} } }
      const pi = chez && !busy && !night() && window.tvPromoNv && tvPromoNv(); if (pi) { log(TROUVE, 'Hou hou ! ' + pi + ' dans ma maison-arbre, pendant trois jours seulement. Viens vite voir !'); toast('n_msg', 'Promo chez Monsieur Trouvetout !'); try { save(); } catch (e) {} }
    } catch (e) {}
    // les habitants appellent de temps en temps : deux appels par semaine de jeu (un en début, un en fin de semaine), un habitant au hasard, seulement en journée ; le hibou envoie un petit mot les jours où il vient
    const mai = window.ileLendemain && ileLendemain() && people().find(q => q.k === 'maima');
    if (mai && !pend && !night() && calm()) { ileLendemain(1); hold = t + 10; log(mai, 'Coucou, ma petite Myah ! Alors, ton île te plaît ? Si tu veux retourner sur l\'île du Cygne ou sur l\'île Koala, va voir Monsieur Trouvetout dans sa maison-arbre. L\'île du Cygne, c\'est gratuit. Pour l\'île Koala, achète ton ticket chez lui !'); s.inbox.push({ k: 'msg', who: mai.id, t: 'Maïmaï t\'explique comment voyager depuis ton île' }); toast('n_msg', 'Maïmaï t\'a envoyé un message !'); try { save(); } catch (e) {} }
    else if (window.jaMaman && !pend && !night() && calm() && jaMaman()) { const p = people().find(q => q.k === 'rose'); if (p) { jaMaman(1); hold = t + 10; log(p, 'Coucou ma chérie ! Quelle belle jardinière ! Je t\'envoie un premier sachet de chaque graine de notre potager. Quand tu n\'en auras plus, Kykah en vend à l\'épicerie. Bisous !'); s.inbox.push({ k: 'msg', who: p.id, t: 'Maman t\'a envoyé des sachets de graines' }); toast('n_msg', 'Maman t\'a envoyé un sachet de chaque graine !'); try { renderHud(); save(); } catch (e) {} } }
    else if (pend) { if (t > pend.end || !calm()) ringEnd(true); }
    else if (window.platDuJour && !night() && calm() && platPose(s)) hold = t + 10;
    else if (!night() && calm()) {
      const dn = (window.mini && mini.dayNo) | 0, half = Math.floor(dn / 7) * 2 + (dn % 7 >= 4 ? 1 : 0);   // half : demi-semaine en cours
      const sec = window.ileSecret && ileSecret() ? 3 : 0;
      if (window.rdvRappel && sec && rdvRappel()) { const ic = surCygne(), m = hr() >= 18 ? 'Monsieur Trouvetout t\'attend sur la grande plage' + (ic ? ' !' : ' de l\'île du Cygne. Tu devrais rentrer !') : ic ? 'Tu as bientôt rendez-vous avec Monsieur Trouvetout : 18:00, sur la grande plage !' : 'Tu devrais rentrer ! Tu as bientôt rendez-vous avec Monsieur Trouvetout : 18:00, sur la grande plage de l\'île du Cygne.'; hold = t + 12; log(TROUVE, 'Hou hou ! N\'oublie pas notre rendez-vous : 18:00, sur la grande plage de l\'île du Cygne.'); toast('n_msg', m); try { save(); } catch (e) {} }
      else if (window.zyAppel && zyAppel() && hr() >= 7.5 && hr() < 18 && surCygne()) { if (t > (s.zyT || 0) || s.zyT - t > 200) { const z = people().find(q => q.k === 'toto'); if (z) { s.zyT = t + 75; ringIn(z); } } }
      else if (sec && ((s.secret | 0) < 3 || mini.rdv == null)) { s.secret = 3; s.owlDay = dn; const j = rdvFixe(), hist = window.storyLvl(); log(TROUVE, (hist ? 'Hou hou, Myah ! Zyno m\'a raconté : tu as guéri la famille koala ! ' : 'Hou hou, Myah ! Il paraît que tu visites l\'île Koala. Amuse-toi bien ! ') + 'Retrouve-moi ' + j + ' à 18:00, sur la grande plage de l\'île du Cygne. J\'ai quelque chose de très important à te dire !'); s.inbox.push({ k: 'msg', who: 'trouvetout', t: 'Rendez-vous avec Monsieur Trouvetout ' + j + ' à 18:00' }); toast('n_msg', 'Monsieur Trouvetout : « Retrouve-moi ' + j + ' à 18:00, sur la grande plage de l\'île du Cygne ! »'); hold = t + 10; try { save(); } catch (e) {} }
      else
      if (sec && (s.secret | 0) < sec) { s.secret = sec; s.owlDay = dn; const m = sec > 1 ? ['Hou hou, Myah ! Une collection complète, bravo ! J\'ai un secret à te raconter. Je t\'attends ce soir sur la grande plage !', 'Monsieur Trouvetout a un secret à te raconter'] : ['Hou hou, Myah ! J\'ai une offre très spéciale pour toi. Je t\'attends ce soir sur la grande plage !', 'Monsieur Trouvetout a une offre spéciale pour toi']; log(TROUVE, m[0]); s.inbox.push({ k: 'msg', who: 'trouvetout', t: m[1] }); toast('n_msg', m[1] + ' : il t\'attend ce soir sur la plage !'); try { save(); } catch (e) {} }   // l'offre, puis l'île secrète
      else if (tvConnu() && (dn % 7 === 1 || dn % 7 === 4) && s.owlDay !== dn && surCygne()) { s.owlDay = dn; log(TROUVE, OWL_MSG); s.inbox = s.inbox.filter(m => m.owl !== 1); s.inbox.push({ k: 'msg', owl: 1, who: 'trouvetout', t: 'Monsieur Trouvetout sera sur la plage ce soir' }); toast('n_msg', 'Monsieur Trouvetout sera sur la plage ce soir !'); try { save(); } catch (e) {} }
      else if (t > nextCall && s.callHalf !== half) {
        const L = people().filter(p => p.k !== s.lastC && !nearby(p));
        if (L.length) { const dk = window.brTel && brTel.next(k => people().some(q => q.k === k && !nearby(q))), p = dk ? people().find(q => q.k === dk) : pick(L); s.lastC = p.k; s.callHalf = half; nextCall = t + 240; ringIn(p); }
      }
    }
    badge();
  }
  setInterval(tick, 2000);
})();
