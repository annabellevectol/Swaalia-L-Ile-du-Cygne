// Début de partie commun aux jeux de société : jouer seule (contre un habitant) ou à plusieurs dans la vraie vie.
// gameSetup(frame, { max, img, n, bot }, done) : frame(html) affiche dans la fenêtre du jeu ; done(players, humans)
// players = [{ c: couleur, name: surnom }] pour chaque joueur humain.
(function () {
  if (!document.getElementById('gsCss')) {
    const st = document.createElement('style'); st.id = 'gsCss';
    st.textContent = '.gsBox{margin:8px 14px 4px}.gsMsg{background:rgba(255,248,234,.93);border-radius:14px;padding:8px 12px;font-size:16px;margin:0 auto 10px;color:#4a3b2a}'
      + '.gsModes{display:flex;flex-direction:column;gap:10px;align-items:center}.gsModes button,.gsOk{border:0;border-radius:16px;padding:11px 18px;font-size:17px;font-weight:bold;background:#fff8ea;color:#6b4a2a;box-shadow:0 0 0 3px #c9a35a;min-width:230px}'
      + '.gsRow{display:flex;gap:8px;justify-content:center}.gsRow button{min-width:0;width:64px;font-size:22px}'
      + '.gsName{width:80%;max-width:260px;font-size:18px;padding:8px 12px;border-radius:12px;border:2px solid #c9a35a;text-align:center;margin-bottom:10px;font-family:inherit;color:#4a3b2a;background:#fffdf6}'
      + '.gsCols{display:grid;grid-template-columns:repeat(3,1fr);gap:10px;margin:0 10px}.gsCols button{border:0;background:rgba(255,248,234,.85);border-radius:16px;padding:6px;box-shadow:0 0 0 3px #e8d29c}.gsCols button:disabled{opacity:.25}.gsCols img{height:64px;max-width:100%;object-fit:contain}';
    document.head.appendChild(st);
  }
  window.gameSetup = function (frame, o, done) {
    const max = o.max || 2, n = o.n || 6, pl = [];
    let humans = 1;
    const box = h => { frame('<div class="gsBox">' + h + '</div>'); return document.querySelector('.gsBox'); };
    function modes() {
      if (max < 2) return pick();
      let h = '<div class="gsMsg">Comment veux-tu jouer ?</div><div class="gsModes"><button data-h="1">Seule, avec ' + (o.bot || 'un ami de l\'île') + '</button>';
      if (max === 2) h += '<button data-h="2">À deux</button>';
      else { h += '<div class="gsMsg" style="margin:6px 0 0">À plusieurs : combien de joueurs ?</div><div class="gsRow">'; for (let k = 2; k <= max; k++) h += '<button data-h="' + k + '">' + k + '</button>'; h += '</div>'; }
      const b = box(h + '</div>');
      b.querySelectorAll('[data-h]').forEach(x => x.addEventListener('click', e => { e.stopPropagation(); humans = +x.dataset.h; pick(); }));
    }
    function pick() {
      const k = pl.length, multi = humans > 1, used = pl.map(p => p.c);
      let h = '<div class="gsMsg">' + (multi ? 'Joueur ' + (k + 1) + ' : écris ton surnom et choisis ' + (o.what || 'ton jeton') : 'Choisis ' + (o.what || 'ton jeton')) + '</div>';
      if (multi) h += '<input class="gsName" maxlength="12" placeholder="Surnom" value="' + (k === 0 ? 'Myah' : '') + '">';
      h += '<div class="gsCols">';
      for (let c = 0; c < n; c++) h += '<button data-c="' + c + '"' + (used.includes(c) ? ' disabled' : '') + '><img src="' + o.img(c) + '" alt=""></button>';
      const b = box(h + '</div>');
      const inp = b.querySelector('.gsName');
      if (inp) { ['keydown', 'keyup', 'keypress', 'pointerdown'].forEach(ev => inp.addEventListener(ev, e => e.stopPropagation())); }
      b.querySelectorAll('[data-c]').forEach(x => x.addEventListener('click', e => {
        e.stopPropagation(); if (x.disabled) return;
        let nm = inp ? inp.value.trim() : 'Myah'; if (!nm) nm = 'Joueur ' + (k + 1);
        pl.push({ c: +x.dataset.c, name: nm });
        if (pl.length < humans) pick(); else done(pl, humans);
      }));
    }
    modes();
  };
})();
