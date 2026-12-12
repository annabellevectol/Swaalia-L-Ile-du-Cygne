// barres de défilement toujours visibles (iPhone les cache) : une barre violette à droite de chaque menu qui défile
(function () {
  const R = new Map(), st = document.createElement('style');
  st.textContent = '.sbScroll,.sbScroll *{touch-action:pan-y}.sbR{display:none!important;position:fixed;width:6px;border-radius:6px;background:rgba(239,227,245,.9);pointer-events:none;z-index:9999}.sbR i{position:absolute;left:0;right:0;border-radius:6px;background:#8a5cc4}';
  document.head.appendChild(st);
  const up = (el, r) => { const b = el.getBoundingClientRect(), k = el.clientHeight / el.scrollHeight; r.style.left = (b.right - 8) + 'px'; r.style.top = (b.top + 4) + 'px'; r.style.height = Math.max(0, b.height - 8) + 'px'; const t = r.firstChild; t.style.height = Math.max(10, k * 100) + '%'; t.style.top = (el.scrollTop / el.scrollHeight * 100) + '%'; };
  function scan() {
    const seen = new Set();
    document.querySelectorAll('body div, body ul, body section, body form').forEach(el => {
      if (el.closest('#telOv') || !el.offsetParent || el.scrollHeight <= el.clientHeight + 4 || el.clientHeight < 60) return;
      const oy = getComputedStyle(el).overflowY; if (oy !== 'auto' && oy !== 'scroll') return;
      seen.add(el); el.classList.add('sbScroll'); let r = R.get(el);
      if (!r) { r = document.createElement('div'); r.className = 'sbR'; r.appendChild(document.createElement('i')); document.body.appendChild(r); R.set(el, r); el.addEventListener('scroll', () => up(el, r), { passive: true }); }
      r.style.display = ''; up(el, r);
    });
    R.forEach((r, el) => { if (!seen.has(el)) { r.style.display = 'none'; if (!el.isConnected) { r.remove(); R.delete(el); } } });
  }
  setInterval(scan, 500);
  // iPhone : plus de loupe ni de menu à l'appui long (sauf dans les champs de texte)
  const txt = t => t && t.closest && t.closest('input,textarea,select,[contenteditable]');
  ['selectstart', 'contextmenu', 'gesturestart'].forEach(ev => document.addEventListener(ev, e => { if (!txt(e.target)) e.preventDefault(); }, { passive: false }));
  document.addEventListener('touchstart', e => { if (e.target && e.target.tagName === 'CANVAS') e.preventDefault(); }, { passive: false });
  document.addEventListener('selectionchange', () => { const s = window.getSelection && getSelection(); if (s && s.rangeCount && !txt(document.activeElement)) s.removeAllRanges(); });
})();
