-- Le debut du jeu : l'accueil avec 4 parties, le prenom, puis la premiere maison de Myah.
-- S.nom = prenom   S.deb = 1 : la maison n'est pas encore posee ; 2 : posee. Le premier habitant vient apres 3 decos (habitants.lua).
-- Rien ne tourne dans le jeu tant que cet ecran est ouvert. Pour changer de partie, le jeu redemarre : tout repart propre.
return function(T)
  local G, S, img, F = love.graphics, T.S, T.img, T.F
  local A, FICH = {}, { "ile", "partie2", "partie3", "partie4" }   -- « ile » : la partie d'avant l'ecran d'accueil
  local ec, sel, L, efface = nil, 1, {}, nil
  local nom, r, c, c0 = {}, 1, 1
  local KB = { "ABCDEFGHIJ", "KLMNOPQRST", "UVWXYZ-'  ", "éèêàçëïô  " }
  local MAJ = { ["é"] = "É", ["è"] = "È", ["ê"] = "Ê", ["à"] = "À", ["ç"] = "Ç", ["ë"] = "Ë", ["ï"] = "Ï", ["ô"] = "Ô" }
  local MAISONS = { { "m_nuage", "Nuage" }, { "m_fleur", "Fleur" }, { "m_cygne", "Cygne" } }
  local function lettres(s) local t = {}; for ch in s:gmatch("[^\128-\191][\128-\191]*") do t[#t + 1] = ch end; return t end
  for i, s in ipairs(KB) do KB[i] = lettres(s) end
  local function lit()
    for i, f in ipairs(FICH) do local t = T.lire(f)
      if t then local n = 0; for _, o in ipairs(t.o or {}) do local k = o.k:match("^m_(%w+)$"); if k and T.HAB[k] and (o.pret or 0) <= (t.jour or 1) then n = n + 1 end end
        L[i] = { nom = t.nom or "Myah", jour = t.jour or 1, noix = t.noix or 0, coq = t.coq or 0, amis = n }
      else L[i] = false end
    end
  end
  function A.ouvert() return ec ~= nil end
  function A.etat() return ec, sel, L end
  function A.titre() lit(); ec, sel = "titre", 1 end
  function A.forme() ec, sel = "forme", 1 end
  local function lance() ec = nil; T.pret(); if S.deb == 1 then A.forme() end end
  local function ecrit()   -- une majuscule, puis des petites lettres (aussi apres un tiret)
    local t = {}; for i, ch in ipairs(nom) do local haut = i == 1 or nom[i - 1] == "-" or nom[i - 1] == "'"; t[i] = haut and (MAJ[ch] or ch) or ch:lower() end
    return table.concat(t)
  end
  local function fini() local s = ecrit():gsub("^[-']+", ""):gsub("[-']+$", ""); S.nom = s ~= "" and s or "Myah"; S.deb = 1; T.sauver(); lance() end

  function A.appui(b)
    if ec == "titre" then
      if efface then if b == "y" then T.effacer(FICH[efface]); lit() end; if b == "y" or b == "b" or b == "a" then efface = nil end return end
      if b == "up" then sel = (sel - 2) % 4 + 1 elseif b == "down" then sel = sel % 4 + 1
      elseif b == "x" and L[sel] then efface = sel
      elseif b == "y" then love.event.quit()
      elseif b == "a" or b == "start" then T.fichier(FICH[sel]); if L[sel] then T.charger(); lance() else nom, r, c, c0 = {}, 1, 1, 1; ec = "nom" end end
    elseif ec == "nom" then
      if b == "up" or b == "down" then if r < 5 then c0 = c end; r = (r - 1 + (b == "down" and 1 or -1)) % 5 + 1; c = r == 5 and 6 or c0 or 1   -- en bas, on arrive sur « C'est parti ! »
        while r < 5 and KB[r][c] == " " do c = c - 1 end
      elseif r == 5 and (b == "left" or b == "right") then c = c <= 5 and 6 or 1
      elseif b == "left" or b == "right" then repeat c = (c - 1 + (b == "right" and 1 or -1)) % 10 + 1 until KB[r][c] ~= " "
      elseif b == "start" then fini()
      elseif b == "b" then if #nom > 0 then nom[#nom] = nil else A.titre() end
      elseif b == "a" and r == 5 then if c <= 5 then nom[#nom] = nil else fini() end
      elseif b == "a" and #nom < 10 then nom[#nom + 1] = KB[r][c] end
    elseif ec == "forme" then
      if b == "left" then sel = (sel - 2) % 3 + 1 elseif b == "right" then sel = sel % 3 + 1
      elseif b == "a" then ec = nil; T.poser(MAISONS[sel][1]) end
    end
  end

  local BLEU = { .05, .36, .40 }
  local function fond() local im = img("assets/ile/midi.jpg"); G.setColor(1, 1, 1); local s = 480 / im:getHeight(); G.draw(im, 320, 0, 0, s, s, im:getWidth() / 2, 0); G.setColor(.04, .35, .45, .4); G.rectangle("fill", 0, 0, 640, 480) end
  local function carte(x, y, w, h, on) G.setColor(1, 1, 1); G.rectangle("fill", x, y, w, h, 16); G.setLineWidth(on and 4 or 2); if on then G.setColor(.78, .27, .48) else G.setColor(.11, .54, .58) end; G.rectangle("line", x, y, w, h, 16) end
  local function bas(s) T.boite(20, 440, 600, 32); G.setFont(F.s); G.printf(s, 20, 446, 600, "center") end
  function A.dessin()
    F.l = F.l or T.police(40); fond()
    if ec == "titre" then
      G.setColor(.42, .84, .82); G.rectangle("fill", 64, 10, 512, 422, 26); G.setColor(1, 1, 1); G.setLineWidth(3); G.rectangle("line", 64, 10, 512, 422, 26)
      local im = img("assets/ui/cygne_royal.png"); if im then local s = 84 / im:getHeight(); G.draw(im, 172, 24 + math.sin(love.timer.getTime() * 1.4) * 2, 0, s, s, im:getWidth() / 2, 0) end
      G.setFont(F.l); G.setColor(.11, .54, .58); G.printf("Swaalia 2", 222, 26, 340, "center"); G.setColor(1, 1, 1); G.printf("Swaalia 2", 220, 23, 340, "center")
      G.setFont(F.m); G.setColor(BLEU); G.printf("L'île secrète de Myah", 220, 80, 340, "center")
      for i = 1, 4 do local y, q = 124 + (i - 1) * 75, L[i]
        carte(90, y, 460, 66, i == sel); if q then G.setColor(1, .48, .66) else G.setColor(.61, .81, .82) end; G.circle("fill", 124, y + 33, 20)
        G.setColor(1, 1, 1); G.setFont(F.m); G.printf(q and tostring(i) or "+", 104, y + 18, 40, "center"); G.setColor(BLEU)
        if not q then G.print("Nouvelle partie", 160, y + 18)
        else G.print(q.nom, 160, y + 4); G.setFont(F.s); G.print(q.amis == 0 and "Jour " .. q.jour or "Jour " .. q.jour .. ",  " .. q.amis .. (q.amis > 1 and " habitants" or " habitant"), 160, y + 36)
          G.printf("[noix]" .. q.noix .. "  [coq]" .. q.coq, 390, y + 20, 145, "right") end
      end
      bas("A : jouer" .. (L[sel] and "     X : effacer" or "") .. "     Y : quitter")
      if efface then G.setColor(.06, .07, .2, .5); G.rectangle("fill", 0, 0, 640, 480); T.boite(100, 160, 440, 150); G.setFont(F.m); G.printf("Effacer la partie de " .. L[efface].nom .. " ?", 110, 176, 420, "center"); G.setFont(F.s); G.printf("Elle sera perdue pour toujours.", 110, 216, 420, "center"); G.printf("B : non, la garder     Y : oui, effacer", 110, 262, 420, "center") end
    elseif ec == "nom" then
      T.boite(60, 14, 520, 414); G.setFont(F.m); G.printf("Comment t'appelles-tu ?", 60, 24, 520, "center")
      carte(150, 62, 340, 58, true); G.setColor(BLEU); G.setFont(F.l); G.printf(ecrit() .. (math.floor(love.timer.getTime() * 2) % 2 == 0 and "_" or " "), 150, 62, 340, "center")
      G.setFont(F.m)
      for i = 1, 4 do for j = 1, 10 do local ch = KB[i][j]; if ch ~= " " then local x, y, on = 91 + (j - 1) * 46, 136 + (i - 1) * 55, r == i and c == j
        if on then G.setColor(.62, .48, .78) else G.setColor(1, 1, 1) end; G.rectangle("fill", x, y, 42, 48, 10); if on then G.setColor(1, 1, 1) else G.setColor(BLEU) end; G.printf(ch, x, y + 7, 42, "center") end end end
      for i = 1, 2 do local on = r == 5 and (i == 1) == (c <= 5); local x = i == 1 and 91 or 326
        if i == 2 then if on then G.setColor(.2, .62, .32) else G.setColor(.78, .92, .76) end elseif on then G.setColor(.62, .48, .78) else G.setColor(1, 1, 1) end; G.rectangle("fill", x, 362, 223, 50, 14); if on then G.setColor(1, 1, 1) else G.setColor(BLEU) end; G.printf(i == 1 and "Effacer" or "C'est parti !", x, 370, 223, "center") end
      bas("A : écrire     B : effacer     START : valider")
    elseif ec == "forme" then
      T.boite(30, 40, 580, 370); G.setFont(F.m); G.printf("Bienvenue sur ton île, " .. (S.nom or "Myah") .. " !", 30, 54, 580, "center"); G.printf("Quelle sera ta maison ?", 30, 88, 580, "center")
      for i, q in ipairs(MAISONS) do local x = 48 + (i - 1) * 184; carte(x, 134, 176, 256, i == sel); G.setColor(1, 1, 1); T.vignette(q[1], x + 88, 240, 156, 186); G.setColor(BLEU); G.setFont(F.m); G.printf(q[2], x, 346, 176, "center") end
      bas("A : choisir, puis la poser où tu veux")
    end
    G.setColor(1, 1, 1)
  end
  return A
end
