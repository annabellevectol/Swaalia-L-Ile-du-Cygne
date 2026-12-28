-- essai automatique : SWA_TEST=1 love gamedata   (images dans le dossier de sauvegarde)
return function(T)
  local S, t, n, up, ko = T.S, 0, 0, love.update, 0
  local function photo() n = n + 1; love.graphics.captureScreenshot("essai" .. n .. ".png") end
  local function pas(f) for _ = 1, f do up(1 / 30) end end
  local E = {
    function()
      for k in pairs(T.OBJ) do local p = T.image({ k = k }); if p and not love.filesystem.getInfo(p) then ko = ko + 1; print("ABSENT", k, p) end end
      S.o, S.x, S.y, S.min = {}, 620, 420, 600
      for _, q in ipairs({ { "coco", 330, 380 }, { "d_tente", 700, 400 }, { "feu", 610, 480 }, { "m_chat", 480, 380 }, { "d_tikibar", 800, 330 }, { "fleur", 560, 400 } }) do S.o[#S.o + 1] = { k = q[1], x = q[2], y = q[3], v = 0 } end
      pas(60)
    end, photo,
    function() T.appui("x"); assert(T.etat().r == 1) end, photo,
    function() for r in ipairs(T.RUB) do assert(#T.RUB[r].L > 0, "rubrique vide " .. T.RUB[r].n); for _, k in ipairs(T.RUB[r].L) do assert(T.F.s:getWidth(T.aide({ k = k })) < 600, "aide trop large " .. k) end end; T.appui("up"); T.appui("r1"); T.appui("a"); assert(T.etat().i == 1, "rubrique"); T.appui("b"); assert(T.ouvrir("d_parasol"), "parasol") end, photo,
    function() S.noix, S.coq = 9, 9; T.appui("a"); local _, p = T.etat(); assert(p, "pas en main"); p.x, p.y = 560, 600; pas(40); T.appui("r1"); assert(T.C.ouverte(), "palette"); T.appui("r1"); T.appui("down"); T.appui("right"); T.appui("right"); assert(p.c[1] == 5 and p.c[2] == 2, "couleurs") end, photo,
    function() T.appui("a"); assert(not T.C.ouverte()); T.appui("a"); assert(#S.o == 7, "pas pose"); assert(S.o[7].c[1] == 5 and S.cou.d_parasol[2] == 2, "couleur perdue"); assert(S.noix == 8 and S.coq == 8, "prix"); local a = T.GENS.L[1]; S.x, S.y = a.x + 30, a.y; T.appui("a"); local _, _, d = T.etat(); assert(d, "ne parle pas"); pas(40) end, photo,
    function() T.appui("b"); S.min = 21.5 * 60; S.x, S.y = 640, 505; pas(40) end, photo,
    function() for _, o in ipairs(S.o) do if o.k == "m_chat" then S.x, S.y = o.x + 40, o.y + 12 end end; for i = #T.GENS.L, 1, -1 do T.GENS.L[i] = nil end; T.appui("a"); assert(T.INT.on, "n'entre pas"); pas(10) end, photo,
    function() T.appui("x"); assert(T.INT.edition(), "amenager"); T.appui("a"); T.appui("right"); T.appui("right"); T.appui("a") end, photo,
    function() T.appui("y"); T.appui("y"); local n = 0; for _ in pairs(S.mz.chat) do n = n + 1 end; assert(n == 13, "collection " .. n); T.appui("b"); T.INT.moi.x, T.INT.moi.y = 1052, 850 end, photo,
    function() T.appui("a"); assert(T.INT.moi.haut, "echelle") end, photo,
    function() T.appui("a"); assert(not T.INT.moi.haut); T.appui("b"); assert(not T.INT.on, "sortir"); S.o[#S.o + 1] = { k = "m_cygne", x = 900, y = 300, v = 0 }; S.noix, S.coq = 30, 30; T.INT.entrer("cygne"); T.appui("x"); T.appui("down"); local e = T.INT.edition(); local p = T.OBJ[e.L[e.j]].prix; T.appui("a"); assert(p and S.noix == 30 - p[1] and S.coq == 30 - p[2], "prix meuble") end, photo,
    function()   -- couleurs, sols et murs, berceau
      T.appui("x"); assert(T.C.ouverte(), "couleur du lit"); T.appui("down"); T.appui("r1"); T.appui("a"); assert(S.coul.cygne.lit[2] == 5, "draps")
      local e = T.INT.edition; local function va(s) for _ = 1, 40 do if e().i == s then return end; T.appui("right") end; error("place " .. s) end
      local function motif(n) for _ = 1, 40 do if e().L[e().j] == n then return end; T.appui("down") end; error("motif " .. n) end
      va(6); T.appui("a"); assert(S.mz.cygne.berceau, "berceau"); S.noix, S.coq = 30, 30
      va(7); motif(5); T.appui("a"); assert(S.sm.cygne.sol4 == 5 and S.noix == 29 and S.coq == 28, "prix du sol")
      va(8); motif(20); T.appui("a"); va(13); motif(26); T.appui("a"); va(14); motif(19); T.appui("a"); T.appui("r1"); assert(e().i == 15, "piece")
      va(17); motif(22); T.appui("a"); va(18); T.appui("x"); assert(T.C.ouverte(), "couleur du mur"); T.appui("r1"); T.appui("a"); va(22); motif(6); T.appui("a"); va(23); motif(24); T.appui("a")
    end, photo,
    function() T.appui("a"); assert(S.sm.cygne.mur3 == nil, "enlever"); T.appui("up"); T.appui("a"); S.noix, S.coq, S.ach = 60, 60, nil; T.appui("right"); T.appui("y"); T.appui("y"); assert(S.mz.cygne.bain, "tout"); T.appui("b") end, photo,
    function() T.INT.moi.x, T.INT.moi.y, T.INT.moi.haut = 860, 535, true; S.min = 13 * 60; T.appui("a"); assert(T.INT.dort() and not T.INT.dort().nuit, "sieste"); pas(40) end, photo,
    function() T.appui("a"); assert(not T.INT.dort()); S.min = 21 * 60; local j = S.jour; T.appui("a"); assert(T.INT.dort().nuit, "nuit"); pas(220); assert(not T.INT.dort() and S.jour == j + 1 and math.floor(S.min / 60) == 7, "matin") end, photo,
    function() T.INT.moi.x, T.INT.moi.y, T.INT.moi.haut = 1230, 850, false; T.appui("a"); assert(T.INT.lave(), "bain"); pas(30) end, photo,
    function() T.appui("a"); assert(not T.INT.lave()); S.mz.cygne.bain = "k_cygne_dch"; T.appui("a"); pas(30) end, photo,
    function() T.appui("a"); S.mz.cygne.lit2 = "k_chat_lit2"; S.o[#S.o].c = { 23, 5, 21 }; T.INT.entrer("cygne", S.o[#S.o]) end, photo,
    function() T.INT.moi.x, T.INT.moi.y, T.INT.moi.haut = 1130, 535, true; T.appui("a"); assert(T.INT.dort(), "2e lit"); pas(30); T.appui("a"); S.sac.x = nil; T.appui("x") end, photo,
    function() T.appui("b"); T.appui("b"); table.remove(S.o); T.appui("start") end,
    function() local h = 0; for _ = 1, 30 * 240 do up(1 / 30); for _, a in ipairs(T.GENS.L) do if not T.libre(a.x, a.y) then h = h + 1 end end end; print("PNJ hors terrain", h, "absents", ko) end,
    -- le ponton : quelqu'un attend, Myah dit non, puis oui ; il emmenage le lendemain
    function()
      S.o, S.jour, S.min, S.habJ, S.refus = { { k = "m_chat", x = 480, y = 380, v = 0 } }, 9, 9 * 60, nil, nil; S.x, S.y = 1000, 520; pas(200)
      local V = T.GENS.visiteur(); assert(V and V.k == "theiere", "personne au ponton"); S.x, S.y = V.x + 45, V.y; pas(70)
    end, photo,
    function() T.appui("a"); local _, _, d = T.etat(); assert(d and d.choix, "pas de question"); T.appui("a") end, photo,
    function() for _ = 1, 9 do local _, _, d = T.etat(); if d and d.i < #d then T.appui("a") end end end, photo,
    function() T.appui("b"); local _, _, d = T.etat(); assert(d and S.refus == 9, "refus"); T.appui("a"); S.x, S.y = 1000, 520; pas(150); assert(not T.GENS.visiteur(), "parti"); S.jour = 10; pas(20)
      local V = T.GENS.visiteur(); assert(V, "ne revient pas"); S.x, S.y = V.x + 45, V.y; pas(70); for _ = 1, 12 do local _, p = T.etat(); if not p then T.appui("a") end end
      local _, p = T.etat(); assert(p and p.k == "m_theiere", "maison en main"); T.appui("b"); assert(T.GENS.visiteur() and #S.o == 1, "annuler")
      for _ = 1, 12 do local _, q = T.etat(); if not q then T.appui("a") end end; _, p = T.etat(); assert(p); p.x, p.y = 480, 390; T.appui("a"); assert(#S.o == 1, "maison sur une autre"); p.x, p.y = 690, 470; pas(60) end, photo,
    function() T.appui("a"); assert(#S.o == 2 and S.o[2].pret == 11 and S.habJ == 10, "maison posee"); S.x, S.y = 1000, 520; pas(150); assert(not T.GENS.visiteur(), "trop tot"); S.jour = 11; pas(10); assert(T.GENS.chezLui("theiere") or #T.GENS.L > 0, "emmenage"); assert(not T.GENS.visiteur(), "un tous les deux jours")
      for i = 1, 4 do if i > 2 then S.jour = S.jour + 1 end end; S.o[#S.o + 1] = { k = "m_ananas", x = 960, y = 260, v = 0 }; S.o[#S.o + 1] = { k = "m_noix", x = 620, y = 330, v = 0 }; S.o[#S.o + 1] = { k = "m_coquillage", x = 330, y = 410, v = 0 }; S.x, S.y = 100, 100; S.hab = {}; pas(100); assert(#T.GENS.L == 6, "tous la " .. #T.GENS.L)
      S.x, S.y = 700, 560; local a; for _, q in ipairs(T.GENS.L) do if q.k == "theiere" then a = q end end; S.x, S.y = a.x + 34, a.y; pas(60); S.x, S.y = a.x + 34, a.y; T.appui("a"); assert(S.hab.theiere.bj and S.hab.theiere.q.t == "base", "bonjour"); for _ = 1, 20 do local _, _, d = T.etat(); if d and d.i < #d then T.appui("a") end end end, photo,
    function() T.appui("b"); local n, h = 0, 0; for _ = 1, 30 * 200 do up(1 / 30); if S.min > 1100 then S.min = 500; S.jour = S.jour + 1 end; local L = T.GENS.L; for i, a in ipairs(L) do if not T.libre(a.x, a.y) then h = h + 1 end; for j = i + 1, #L do if (a.x - L[j].x) ^ 2 + ((a.y - L[j].y) * 1.5) ^ 2 < 24 ^ 2 then n = n + 1 end end end end; print("habitants hors terrain", h, "l'un sur l'autre", n)
      S.min = 500; S.x, S.y = 100, 100; S.hab.theiere.bj = nil; pas(60); local c; for _, q in ipairs(T.GENS.L) do if q.k == "theiere" then c = q end end; S.x, S.y = c.x + 70, c.y + 20; pas(80); S.hab.theiere.bj = 1 end, photo,
    -- le planning : jamais deux habitants sur la meme activite en meme temps, 4 jours par semaine
    function()
      for j = 1, 60 do for h = 8, 19, .25 do local vu = {}; for _, k in ipairs({ "chat", "theiere", "coquillage", "noix", "ananas" }) do local p = T.GENS.plan(k, j, h); assert(not p or not vu[p], "deux " .. tostring(p)); if p then vu[p] = k end end end end
    end,
    -- une demande reussie, puis un cadeau
    function()
      local o; for _, q in ipairs(S.o) do if q.k == "m_theiere" then o = q end end; for _, k in ipairs({ "chat", "coquillage", "noix", "ananas" }) do S.hab[k] = { bj = 1, qj = 9999, cj = 9999 } end; S.hab.theiere = { bj = 1, d = 27 }; S.mz.theiere = nil; for i = #T.GENS.L, 1, -1 do T.GENS.L[i] = nil end; S.min = 20 * 60; S.noix, S.coq, S.fleurs = 10, 10, 2
      T.INT.entrer("theiere", o); assert(T.INT.hote() == "debout", "hote"); T.INT.moi.x, T.INT.moi.y = 1050, 915; pas(5); T.appui("a"); local _, _, d = T.etat(); assert(d and S.hab.theiere.q, "demande") end, photo,
    function() for _ = 1, 20 do local _, _, d = T.etat(); if d then T.appui("a") end end; T.appui("x"); assert(T.INT.edition().i == 1, "va au lit"); T.appui("a") end, photo,
    function() T.appui("y"); T.appui("y"); T.appui("b"); pas(1) end, photo,
    function() assert(T.INT.hote() == "assis"); local _, x, y = T.INT.hote(); T.INT.moi.x, T.INT.moi.y = x - 60, y + 60; T.appui("a"); assert(S.coq >= 12 and S.hab.theiere.n == 1 and S.hab.theiere.fin and S.meu.k_theiere_lit, "merci"); T.appui("a"); pas(12) end, photo,
    function() for _ = 1, 20 do local _, _, d = T.etat(); if d and d.i < #d then T.appui("a") end end; T.appui("x"); assert(T.DEM.ouvert(), "offrir"); T.appui("right") end, photo,
    function() T.appui("a"); assert(S.fleurs == 1 and S.hab.theiere.of == 1, "fleur offerte"); T.appui("b"); S.hab.theiere.of = 2; local n = S.noix + S.coq + S.fleurs + (S.poi or 0); T.DEM.offrir("theiere"); T.appui("a"); assert(S.noix + S.coq + S.fleurs + (S.poi or 0) >= n, "cadeau rendu"); T.appui("b")
      for j, t in ipairs({ { n = 1 }, { n = 2 }, { n = 4 }, { n = 5 }, { n = 8 } }) do for _, k in ipairs({ "chat", "theiere", "coquillage", "noix", "ananas" }) do
        S.mz[k] = {}; for _, s in ipairs({ "lit", "lit2", "evier", "lavabo", "wc", "bain", "canape", "chevet", "commode", "armoire", "basse", "biblio", "fauteuil", "frigo" }) do if j > 1 or s ~= "frigo" then S.mz[k][s] = "k_chat_" .. (s == "lit2" and "litd2" or s) end end
        S.hab[k] = { bj = 1, n = t.n, fin = 1, d = 0, cj = S.jour }; T.DEM.parle(k, {}); assert(S.hab[k].q, "pas de demande"); assert(not T.DEM.attend(k), "deja fait ?")
        local q = S.hab[k].q; if q.t == "coul" then S.coul[k] = S.coul[k] or {}; S.coul[k][q.n] = { 6 + j } elseif q.t == "meu" then S.mz[k][q.n] = "k_chat_frigo" else S.sm[k] = S.sm[k] or {}; S.sm[k][q.t .. q.r] = 4 + j end
        assert(T.DEM.attend(k), "pas vu : " .. q.t); local _, _, d = T.etat(); if d then T.appui("b") end end end
      S.min = 22 * 60; T.appui("b"); assert(not T.INT.on); S.hab.ananas.q = nil; S.mz.ananas.lit2 = "k_ananas_lit2"; T.INT.entrer("ananas"); T.INT.moi.x, T.INT.moi.y, T.INT.moi.haut = 1000, 540, true end, photo,
    function() T.appui("b"); T.INT.entrer("theiere") end, photo,
    function() T.appui("b"); T.INT.entrer("chat") end, photo,
    function() T.appui("b"); T.INT.entrer("noix") end, photo,
    function() T.appui("b"); S.min = 20 * 60; T.INT.entrer("ananas") end, photo,
    function() T.appui("b"); S.mz.ananas.fauteuil, S.mz.ananas.canape = nil, nil; T.INT.entrer("ananas") end, photo,
    function() T.appui("b"); S.min = 600; for i = #S.o, 6, -1 do S.o[i] = nil end end,
    function() for i, o in ipairs(S.o) do if o.k == "m_noix" then S.x, S.y = o.x + 20, o.y + 40 end end; S.o[7] = nil; T.appui("start") end,
    function() local f = love.filesystem.load("ile.lua"); assert(#f().o == 5, "sauvegarde"); print("ESSAI OK"); love.event.quit() end }
  -- SWA_TEST=boutique : horaires, prix, limites, promos, offres, forme de la maison
  if os.getenv("SWA_TEST") == "boutique" then local BO, arbre, tour = T.BO, nil, 0
    local function fin() for _ = 1, 12 do local _, _, d = T.etat(); if d then T.appui("a") end end end
    local function rub(n) for _ = 1, 20 do if BO.ouvert().L[BO.ouvert().r].n:find(n, 1, true) then return end; T.appui("r1") end; error("rubrique " .. n) end
    local function entre() S.x, S.y = arbre.x + (0.755 - 0.5) * 174, arbre.y + 24; if T.INT.on then T.appui("b") end; T.INT.entrer("arbre", arbre); T.INT.moi.x, T.INT.moi.y = 985, 850; pas(5) end
    E = { function()
      love.math.setRandomSeed(tonumber(os.getenv("SWA_GRAINE")) or os.time())
      for _, o in ipairs(S.o) do if o.k == "m_arbre" then arbre = o end end; assert(arbre, "pas d'arbre"); assert(T.libre(S.x, S.y), "Myah bloquee"); local a = arbre.x .. " " .. arbre.y; print("arbre en", a)
      S.jour, S.min, S.noix, S.coq, S.fleurs = 8, 600, 100, 100, 9; S.pro = { nx = 999 }; S.x, S.y = arbre.x + 50, arbre.y + 70; if not T.libre(S.x, S.y) then S.x = arbre.x end; pas(60) end, photo,
    function() assert(not BO.ferme()); S.min = 539; assert(BO.ferme()); S.min = 1020; assert(BO.ferme()); S.min, S.jour = 600, 14; assert(BO.ferme():find("dimanche")); S.jour = 8; entre() end, photo,
    function() T.appui("a"); local _, _, d = T.etat(); assert(d, "ne parle pas"); pas(5) end, photo,
    function() local n = 0; for _, v in pairs(S.sac) do n = n + v end; assert(n == 1 and S.cadJ == 8, "cadeau"); fin(); assert(BO.ouvert(), "boutique fermee"); assert(BO.remise("chat") == 50) end, photo,
    function() rub("Collection chat"); T.appui("a"); pas(2) end, photo,
    function() local P, Q = BO.prixCollection("chat"); T.appui("y"); T.appui("y"); assert(S.noix == 100 - P and S.coq == 100 - Q and S.meu.k_chat_lit and S.meu.k_chat_bain, "collection"); print("bienvenue", P, Q); assert(BO.reste("m") == 7 and BO.remise("fleur") == 15, "limite"); local c = S.coq; T.appui("a"); assert(S.coq == c, "deja a toi") end, photo,
    function() rub("Papiers peints"); for i = 1, 8 do T.appui("a"); T.appui("right") end; assert(BO.reste("m") == 0, "reste " .. BO.reste("m")); local n = 0; for k in pairs(S.meu) do if k:find("^mur") then n = n + 1 end end; assert(n == 7, "8 par jour"); assert(BO.reste("d") == 8, "dehors a part") end, photo,
    function() rub("Sols"); T.appui("r1"); assert(BO.ouvert().L[BO.ouvert().r].forme); S.o[#S.o + 1] = { k = "m_cygne", x = 330, y = 400, v = 0, c = { 3 } }; S.mz.cygne = { lit = "k_chat_lit" }; S.noix = S.noix; local c = S.coq; BO.ouvert().i = 2; T.appui("a"); assert(S.mue and S.mue.k == "nuage" and S.coq == c - 3 and S.fleurs == 6, "forme") end, photo,
    function() T.appui("b"); T.appui("b"); assert(not BO.ouvert()); S.jour = 9; pas(3); local o; for _, q in ipairs(S.o) do if q.k == "m_nuage" then o = q end end; assert(o and S.mz.nuage.lit == "k_chat_lit" and not S.mz.cygne, "maison changee")
      BO.appui = BO.appui; S.min = 600; T.appui("a"); fin(); rub("Forme"); T.appui("a"); local c = S.coq; T.appui("a"); assert(S.mue and S.mue.k == "cygne" and S.coq == c, "retour gratuit"); T.appui("b"); T.appui("b"); S.mue = nil
      -- promos : prix toujours justes
      S.jour = 20; S.pro = { fin = 22, nx = 30, m = { k_fleur_lit = true, mur24 = true, d_tikibar = true, sol5 = true } }; local a, b = BO.prix("k_fleur_lit"); assert(a == 1 and b == 1, "promo lit"); a, b = BO.prix("d_tikibar"); assert(a + b == 3, "promo bar"); a, b = BO.prix("mur24"); assert(a + b == 1); T.appui("a"); fin(); assert(BO.ouvert().L[1].pro == 50) end, photo,
    function() T.appui("a") end, photo,
    function() local k = BO.ouvert().L[1].L[1]; assert(k == "d_tikibar"); local n = S.sac[k] or 0; T.appui("a"); assert(S.sac[k] == n + 1 and BO.reste("d") == 7 and BO.reste("m") == 8, "objet du dehors"); T.appui("b"); T.appui("b"); S.pro = { fin = 22, nx = 30, m = {}, c = "nuage" }; T.appui("a"); fin(); assert(BO.remise("nuage") == 30) end, photo,
    function() T.appui("b"); assert(T.INT.on and not BO.ouvert()); T.INT.moi.x, T.INT.moi.y = 1200, 930; pas(160) end, photo,
    function() S.min = 1030; T.INT.moi.x, T.INT.moi.y = 985, 850; T.appui("a"); local _, _, d = T.etat(); assert(d and not d.fin, "ferme le soir"); for _ = 1, 5 do if select(3, T.etat()) then T.appui("a") end end; assert(not BO.ouvert()); S.min = 600 end,
    function() T.INT.moi.x, T.INT.moi.y = 1000, 850; for _, m in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do for _ = 1, 60 do T.INT.pas(1 / 30, m[1], m[2]) end end; T.appui("x"); assert(not T.INT.edition(), "on n'amenage pas chez lui"); T.appui("b"); assert(not T.INT.on, "sortie"); pas(30) end, photo,
    function() local x, y = S.x, S.y; assert(T.libre(x, y), "sortie bloquee"); T.appui("a"); assert(T.INT.on and T.INT.k == "arbre", "porte"); T.appui("b"); S.min = 1100; T.appui("a"); assert(not T.INT.on, "porte fermee"); pas(5) end, photo,
    function() S.min = 600; S.noix, S.coq = 0, 0; assert(not BO.payer(1, 0, "m") and BO.payer(0, 0, "m"), "sans rien")
      -- la maison change aussi pendant que Myah y dort
      S.mz.nuage, S.mz.cygne = nil, nil; for i = #S.o, 1, -1 do if S.o[i].k:find("^m_[cnf]") then table.remove(S.o, i) end end
      S.o[#S.o + 1] = { k = "m_cygne", x = 330, y = 400, v = 0 }; S.mz.cygne = { lit = "k_chat_lit" }; S.jour, S.min = 21, 21 * 60; S.mue = { k = "fleur", j = 22 }; T.INT.entrer("cygne", S.o[#S.o]); T.INT.moi.x, T.INT.moi.y, T.INT.moi.haut = 860, 535, true; T.appui("a"); assert(T.INT.dort(), "dort"); pas(230)
      assert(T.INT.k == "fleur" and S.mz.fleur.lit == "k_chat_lit" and not S.mue and S.o[#S.o].k == "m_fleur", "nuit " .. tostring(T.INT.k)) end, photo,
    function() T.appui("b"); assert(not T.INT.on)
      -- un an : les promos arrivent, durent 3 jours, et ne se suivent pas de trop pres
      S.x, S.y = 100, 100; S.pro, S.min = nil, 600; local n, c, de = 0, 0, nil
      for j = 30, 395 do S.jour, S.min = j, 600; for _ = 1, 8 do up(1) end; local p = BO.promo(); if p then n = n + 1; if p.c then c = c + 1 end; for k in pairs(p.m) do local x, y = BO.prix(k); assert(x >= 0 and y >= 0 and x + y > 0, "gratuit " .. k) end; if de and de ~= p then assert(p.fin == j + 2) end; de = p end end
      print("jours de promo sur un an", n, "dont collections", c); assert(n > 90 and n < 250 and c > 10, "promos")
      local f = love.filesystem.load("ile.lua")(); assert(f.tvVu and f.bienv, "sauvegarde"); print("BOUTIQUE OK"); love.event.quit() end } end
  -- SWA_TEST=outils : cueillir, attraper, pecher, couper du bois, planter, plonger
  if os.getenv("SWA_TEST") == "outils" then local O, M = T.OUT, T.MER
    local function outil(n) for _ = 1, 8 do if (S.outil or "rien") == n then return end; T.appui("r1") end; error("outil " .. n) end
    local function va(x, y, c) S.x, S.y, T.me.dir = x, y, c or "right"; T.cam.x, T.cam.y = math.max(214, math.min(1162, x)), math.max(160, math.min(614, y - 20)); pas(2) end
    local arb = {}
    local function mer(s) for _ = 1, s * 30 do up(1 / 30) end end
    local function vers(f) local n = 0; while not f() and n < 900 do M.pas(1 / 30, 1, .25); n = n + 1 end; assert(n < 900, "rien trouve en mer") end
    E = { function()
      love.math.setRandomSeed(tonumber(os.getenv("SWA_GRAINE")) or os.time())
      S.jour, S.min, S.noix, S.coq, S.fleurs, S.pro, S.habJ = 8, 600, 9, 9, 0, { nx = 999 }, 99
      S.o = { { k = "coco", x = 520, y = 420, v = 0 }, { k = "fleur", x = 600, y = 440, v = 0 }, { k = "m_chat", x = 430, y = 330, v = 0 } }
      for i, k in ipairs({ "citron", "goyave", "papaye", "carambole", "pain", "cacao" }) do arb[i] = { k = "f_" .. k, x = 640 + i % 3 * 90, y = 330 + math.floor((i - 1) / 3) * 75, v = 0, pj = 8 - i + 1 }; S.o[#S.o + 1] = arb[i] end
      va(545, 440, "left"); assert(O.cible() == "cueillir", "cocotier") end, photo,
    function() T.appui("a"); assert(O.geste()); pas(18) end, photo,
    function() pas(30); assert(S.noix == 10 and not O.geste(), "noix"); assert(not O.cible()); T.appui("a"); va(585, 450); T.appui("a"); pas(50); assert(S.fleurs == 1, "fleur"); S.cu6.n = 6; S.o[1].cu = 7; va(545, 440); T.appui("a"); assert(not O.geste(), "6 par jour") end,
    function() assert(O.etat(arb[1]) == 0 and O.etat(arb[2]) == 0 and O.etat(arb[3]) == 1 and O.etat(arb[4]) == 2 and O.etat(arb[5]) == 3); S.x, S.y = 700, 560; for i, a in ipairs(arb) do a.ax, a.ay = a.x, a.y; a.x, a.y = 480 + i * 62, 520 - i % 2 * 26 end; T.cam.x, T.cam.y = 700, 470 end, photo,
    function() for _, a in ipairs(arb) do a.x, a.y = a.ax, a.ay end; outil("panier"); va(arb[5].x + 20, arb[5].y + 12); assert(O.cible() == "cueillir", "arbre fruitier"); T.appui("a"); pas(20) end, photo,
    function() pas(30); assert(S.fr.pain == 3 and O.etat(arb[5]) == 1, "fruits"); S.jour = 9; assert(O.etat(arb[5]) == 2); S.jour = 10; assert(O.etat(arb[5]) == 3); S.jour = 8
      outil("filet"); local a; for _ = 1, 3000 do S.x, S.y = 560, 520; pas(1); if O.cible() then a = true; break end end; assert(a, "pas de papillon") end, photo,
    function() T.appui("a"); pas(8) end, photo,
    function() pas(50); assert(S.pap == 1 and next(S.vu), "papillon"); S.min = 22 * 60; local a; for _ = 1, 3000 do S.x, S.y = 690, 420; pas(1); if O.cible() then a = true; break end end; assert(a, "pas de luciole"); T.cam.x, T.cam.y = S.x, S.y - 20 end, photo,
    function() T.appui("a"); pas(50); assert(S.luc == 1, "luciole"); S.min = 600; outil("hache"); va(500, 430); assert(O.cible() == "couper du bois"); T.appui("a"); pas(17) end, photo,
    function() pas(66) end, photo,
    function() pas(60); assert(S.bois == 1 and not O.geste(), "bois"); assert(not O.cible(), "une fois par arbre"); outil("canne"); va(650, 650, "right"); assert(O.cible() == "pêcher", "plage"); T.appui("a"); pas(10) end, photo,
    function() pas(30); assert(O.geste().e == "attend"); T.appui("b"); assert(not O.geste(), "arreter"); T.appui("a"); local n = 0; while not O.mord() and n < 400 do pas(1); n = n + 1 end; assert(O.mord(), "ne mord pas"); pas(8) end, photo,
    function() T.appui("a"); pas(10) end, photo,
    function() pas(30) end, photo,
    function() pas(70); assert(S.poi == 1 and not O.geste(), "poisson"); va(800, 470, "right"); pas(60) end, photo,
    function() local n = 0; for x = 230, 1150, 12 do for y = 230, 680, 12 do if T.libre(x, y) then S.x, S.y = x, y; if O.cible() == "pêcher" then n = n + 1; T.appui("a"); local g = O.geste(); assert(not T.libre(g.x, g.y), "bouchon sur la terre"); T.appui("b"); pas(1); while O.geste() do pas(8); T.appui("b") end end end end end; print("places pour pecher", n); assert(n > 50) end,
    function() outil("tenue"); local e = 0; for x = 230, 1150, 12 do for y = 230, 680, 12 do if T.libre(x, y) then S.x, S.y = x, y; if O.cible() then e = e + 1 end end end end; assert(e > 30, "plonger " .. e)
      va(790, 460); pas(3); local p = O.cible(); T.appui("a"); if not p then assert(not M.occupe(), "etang") end; va(700, 660, "down"); assert(O.cible() == "plonger"); S.fdk = true; S.min = 600; T.appui("a"); pas(13) end, photo,
    function() pas(60); assert(M.on(), "au fond"); T.appui("x"); assert(not T.etat(), "menu sous l'eau") end, photo,
    function() local c = S.coq; local n = 0; for f = 1, 40 do local d = M.etat(); vers(function() d = M.etat(); return not d.va and not d.pk and #M.cibles(90) > 0 end); local n0 = S.coq + (S.perles or 0); T.appui("a"); mer(4.2); assert(S.coq + (S.perles or 0) > n0 or next(S.rare), "rien ramasse"); n = n + 1; if n == 9 then break end end
      print("tresors", n, "coquillages", S.coq - c, "perles", S.perles, "rare", next(S.rare)); assert(S.coq >= c + 22 and S.perles >= 15, "comptes") end,
    function() S.palo, S.tr, S.fdk = nil, nil, true; local d = M.etat(); d.cof, d.co = true, nil; d.n, d.x, d.y = d.cm % 2 == 0 and d.cm or d.cm, 280, 250; d.cx, d.cy = d.x, d.y; mer(1) end, photo,
    function() local d = M.etat(); d.x, d.y = 330, 280; local n = 0; while not d.co and n < 400 do if not d.va then T.appui("a") end; mer(.2); n = n + 1 end; mer(1) end, photo,
    function() local d = M.etat(); mer(4); d.n, d.x, d.y = 0, 230, 300; mer(1) end, photo,
    function() T.appui("a"); mer(1.3) end, photo,
    function() mer(4); S.jour = 10; S.rare = nil; S.tr = nil; local r = M.rare(); assert(r, "rare"); local d = M.etat(); local i = (6 + 10) % 9 + 1; d.n = 1 + math.floor((i - 1) / 3); d.x, d.y = 120, 290; S.min = 600; mer(1) end, photo,
    function() T.appui("a"); mer(1.6); assert(next(S.rare), "grand tresor") end, photo,
    function() S.min = 23 * 60; mer(1) end, photo,
    function() S.min = 600; mer(3); T.appui("b"); mer(2.5); assert(not M.occupe(), "remonter"); assert(T.libre(S.x, S.y)); S.sac.t_conque = 1; T.appui("x"); local L = T.RUB; assert(L[#L].court == "Trésors", "tresors"); T.appui("b"); S.fr.cacao = 2; S.fr.citron = 5; T.appui("select"); assert(O.sac()) end, photo,
    function() T.appui("b"); assert(not O.sac()); T.DEM.offrir("noix"); assert(T.DEM.ouvert().L[1][1] == "fruit") end, photo,
    function() local n = S.fr.citron; T.appui("a"); assert(S.fr.citron == n - 1, "offrir un fruit"); for _ = 1, 9 do if select(3, T.etat()) then T.appui("b") end end
      outil("rien"); assert(T.ouvrir("f_citron")); T.appui("a"); local _, p = T.etat(); assert(p); p.x, p.y = 560, 520; S.x, S.y = 480, 520; T.appui("a"); assert(S.o[#S.o].pj == S.jour and O.etat(S.o[#S.o]) == 0, "planter"); T.appui("start"); local f = love.filesystem.load("ile.lua")(); assert(f.fr.citron and f.vu and f.palo, "sauvegarde"); print("OUTILS OK"); love.event.quit() end } end
  -- SWA_TEST=activites : deux semaines de leur vie, a part car c'est long
  if os.getenv("SWA_TEST") == "activites" then E = { function()
      love.math.setRandomSeed(tonumber(os.getenv("SWA_GRAINE")) or os.time())
      S.o = { { k = "m_chat", x = 480, y = 380, v = 0 }, { k = "m_theiere", x = 690, y = 470, v = 0 }, { k = "m_ananas", x = 960, y = 260, v = 0 }, { k = "m_noix", x = 620, y = 330, v = 0 }, { k = "m_coquillage", x = 330, y = 410, v = 0 } }; S.hab = {}
      S.o[#S.o + 1] = { k = "d_pviolet", x = 700, y = 560, v = 0 }; S.o[#S.o + 1] = { k = "coco", x = 520, y = 500, v = 0 }; S.o[#S.o + 1] = { k = "fleur", x = 600, y = 600, v = 0 }
      for _, k in ipairs({ "chat", "theiere", "coquillage", "noix", "ananas" }) do S.hab[k] = { bj = 1, qj = 9999, cj = 9999 } end
      local vu, hors = {}, 0
      for j = 14, 27 do S.jour, S.min = j, 480; S.x, S.y = 100, 100; for _ = 1, 15 * 660 do up(1 / 15); for _, a in ipairs(T.GENS.L) do if not T.libre(a.x, a.y) then hors = hors + 1 end; if a.ac then vu[a.ac.t] = (vu[a.ac.t] or 0) + 1 end end; if S.min >= 1139 then break end end end
      local l = ""; for k, v in pairs(vu) do l = l .. " " .. k .. " " .. math.floor(v / 15) end; print("activites (secondes) :" .. l, "hors terrain", hors); assert(vu.fruit and vu.fleur and vu.peche and vu.assis and vu.repos and vu.mer, "une activite manque")
      S.min = 19.2 * 60; assert(T.GENS.chezLui("chat") == "la"); S.min = 22 * 60; assert(T.GENS.chezLui("chat") == "dort")
      print("ACTIVITES OK"); love.event.quit()
    end } end
  -- SWA_TEST=soir : chacun rentre chez lui, ou que soit Myah (SWA_GRAINE=n : un autre tirage)
  if os.getenv("SWA_TEST") == "soir" then E = { function()
      love.math.setRandomSeed(tonumber(os.getenv("SWA_GRAINE")) or os.time())
      S.o = { { k = "m_chat", x = 480, y = 380, v = 0 }, { k = "m_theiere", x = 690, y = 470, v = 0 }, { k = "m_ananas", x = 960, y = 260, v = 0 }, { k = "m_noix", x = 620, y = 330, v = 0 }, { k = "m_coquillage", x = 330, y = 410, v = 0 } }; S.hab = {}
      S.o[#S.o + 1] = { k = "d_pviolet", x = 700, y = 560, v = 0 }; S.o[#S.o + 1] = { k = "coco", x = 520, y = 500, v = 0 }; S.o[#S.o + 1] = { k = "fleur", x = 600, y = 600, v = 0 }
      for _, k in ipairs({ "chat", "theiere", "coquillage", "noix", "ananas" }) do S.hab[k] = { bj = 1, qj = 9999, cj = 9999 } end
      -- le soir, meme sous les yeux de Myah, chacun finit par passer sa porte
      local pire, sous = 0, { { 330, 470 }, { 560, 450 }, { 700, 520 }, { 900, 300 }, { 480, 440 }, { 620, 380 }, { 640, 560 }, { 330, 470 }, { 760, 510 }, { 560, 450 } }
      for j, p in ipairs(sous) do
        S.jour, S.min = 27 + j, 15 * 60; S.x, S.y = p[1], p[2]; for _ = 1, 15 * 40 do up(1 / 15) end; S.min = 19 * 60; local n = 0
        while #T.GENS.L > 0 and n < 15 * 200 do S.min = 19 * 60; up(1 / 15); n = n + 1 end; pire = math.max(pire, n / 15); if #T.GENS.L > 0 then local a = T.GENS.L[1]; print("ETAT", a.k, a.x, a.y, "but", a.tx, a.ty, "attend", a.w, "joie", a.joie, "geste", a.ac and a.ac.t, "rentre", a.ren, "libre", T.libre(a.x, a.y)) end; assert(#T.GENS.L == 0, "bloque dehors " .. j .. " " .. (T.GENS.L[1] and T.GENS.L[1].k .. " " .. T.GENS.L[1].x .. " " .. T.GENS.L[1].y or ""))
      end
      print("retour le plus long (secondes)", pire); 
      print("SOIR OK"); love.event.quit()
    end } end
  love.errorhandler = function(m) print("ESSAI RATÉ : " .. tostring(m)); print(debug.traceback()); return function() return 1 end end   -- ne reste pas bloque sur l'ecran d'erreur
  love.update = function() t = t + 1; if t % 4 == 0 and E[t / 4] then E[t / 4]() end end
end
