-- essai automatique : SWA_TEST=1 love gamedata   (images dans le dossier de sauvegarde)
return function(T)
  local S, t, n, up, ko = T.S, 0, 0, love.update, 0
  if os.getenv("SWA_TEST") ~= "deco" then local ap, MAP = T.appui, { left = "up", right = "down", up = "left", down = "right" }   -- les essais d'avant les sections : memes gestes
    T.appui = function(b) if T.INT.edition() and not T.C.ouverte() and not T.arret() and not select(3, T.etat()) then b = MAP[b] or b end; local _, p = T.etat(); ap(b); local m, q = T.etat(); if b == "a" and p and not q and m then ap("x") end end
  end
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
      local e = T.INT.edition; local PL = require("donnees.emplacements"); local function va(s) for _ = 1, 40 do if PL[e().i].s == s then return end; T.appui("right") end; error("place " .. s) end
      local function motif(n) for _ = 1, 40 do if e().L[e().j] == n then return end; T.appui("down") end; error("motif " .. n) end
      va("berceau"); T.appui("a"); assert(S.mz.cygne.berceau, "berceau"); S.noix, S.coq = 30, 30
      va("sol4"); motif(5); T.appui("a"); assert(S.sm.cygne.sol4 == 5 and S.noix == 29 and S.coq == 28, "prix du sol")
      va("mur4"); motif(20); T.appui("a"); va("sol1"); motif(26); T.appui("a"); va("mur1"); motif(19); T.appui("a"); T.appui("r1"); assert(e().i == 1, "piece")
      va("sol2"); motif(22); T.appui("a"); va("mur2"); T.appui("x"); assert(T.C.ouverte(), "couleur du mur"); T.appui("r1"); T.appui("a"); va("sol3"); motif(6); T.appui("a"); va("mur3"); motif(24); T.appui("a")
    end, photo,
    function() T.appui("a"); assert(S.sm.cygne.mur3 == nil, "enlever"); T.appui("up"); T.appui("a"); S.noix, S.coq, S.ach = 60, 60, nil; T.appui("right"); T.appui("y"); T.appui("y"); assert(S.mz.cygne.bain, "tout"); T.appui("b") end, photo,
    function() T.INT.moi.x, T.INT.moi.y, T.INT.moi.haut = 860, 535, true; S.min = 13 * 60; T.appui("a"); assert(T.INT.dort() and not T.INT.dort().nuit, "sieste"); pas(40) end, photo,
    function() T.appui("a"); assert(not T.INT.dort()); S.min = 21 * 60; local j = S.jour; T.appui("a"); assert(T.INT.dort().nuit, "nuit"); pas(220); assert(not T.INT.dort() and S.jour == j + 1 and math.floor(S.min / 60) == 7, "matin") end, photo,
    function() local I = T.INT; I.moi.haut = false; local pres, loin, n = nil, 0, 0
      for _, k in ipairs({ "k_cygne_dch", S.mz.cygne.bain }) do S.mz.cygne.bain = k; pres = nil; for y = 700, 960, 6 do for x = 900, 1330, 6 do if I.libre(x, y) then I.moi.x, I.moi.y = x, y; if I.geste() == "eau" then n = n + 1; pres = { x, y } end end end end; assert(pres, "on n'atteint pas " .. k); print("douche", k, n) end
      I.moi.x, I.moi.y = 1000, 900; assert(I.geste() ~= "eau", "la douche se propose de trop loin"); I.moi.x, I.moi.y = pres[1], pres[2]; T.appui("a"); assert(I.lave(), "bain"); pas(30) end, photo,
    function() T.appui("a"); assert(not T.INT.lave()); S.mz.cygne.bain = "k_cygne_dch"; T.appui("a"); pas(30) end, photo,
    function() T.appui("a"); S.mz.cygne.lit2 = "k_chat_lit2"; S.o[#S.o].c = { 23, 5, 21 }; T.INT.entrer("cygne", S.o[#S.o]) end, photo,
    function() T.INT.moi.x, T.INT.moi.y, T.INT.moi.haut = 1130, 535, true; T.appui("a"); assert(T.INT.dort(), "2e lit"); pas(30); T.appui("a"); S.sac.x = nil; T.appui("x") end, photo,
    function() T.appui("b"); T.appui("b"); table.remove(S.o); T.appui("start"); T.appui("b") end,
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
    function() for i, o in ipairs(S.o) do if o.k == "m_noix" then S.x, S.y = o.x + 20, o.y + 40 end end; S.o[7] = nil; T.appui("start"); T.appui("b") end,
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
      outil("rien"); assert(T.ouvrir("f_citron")); T.appui("a"); local _, p = T.etat(); assert(p); p.x, p.y = 560, 520; S.x, S.y = 480, 520; T.appui("a"); assert(S.o[#S.o].pj == S.jour and O.etat(S.o[#S.o]) == 0, "planter"); T.appui("start"); T.appui("b"); local f = love.filesystem.load("ile.lua")(); assert(f.fr.citron and f.vu and f.palo, "sauvegarde"); print("OUTILS OK"); love.event.quit() end } end
  -- SWA_TEST=jeux : s'asseoir partout, jouer, feu, lampes, petits mots
  local function va2(x, y, c) S.x, S.y, T.me.dir = x, y, c or "down"; T.cam.x, T.cam.y = math.max(214, math.min(1162, x)), math.max(160, math.min(614, y - 20)); pas(2) end
  if os.getenv("SWA_TEST") == "jeux" then local J = T.JEU; local o
    E = { function() S.jour, S.min, S.habJ, S.pro = 8, 600, 99, { nx = 999 }; S.outil = nil end }
    local function essaie(k, t, f, n)
      E[#E + 1] = function() o = { k = k, x = 640, y = 470, v = 0, f = f }; S.o = { o }; va2(640, 480); assert(J.pres() == o, "loin de " .. k); assert(J.mot(o), "pas de mot " .. k); T.appui("a"); assert(J.actif(), "pas assise " .. k); pas(math.floor(t * 30)); assert(J.actif(), "partie " .. k) end
      E[#E + 1] = photo
      E[#E + 1] = function() pas(12); T.appui("a"); pas(90); assert(not J.actif(), "ne se leve pas " .. k); assert(T.libre(S.x, S.y), "coincee " .. k) end
    end
    local part = os.getenv("SWA_PART") or "1"   -- 1 : s'asseoir   2 : jeux   3 : feu, lampes et le reste
    if part == "1" then
      for _, k in ipairs({ "d_transat", "d_serviette", "d_duvet", "d_hamac", "d_souche", "d_banc", "d_bambou", "d_balance", "d_oeuf", "d_pique", "d_bancr", "d_pviolet" }) do essaie(k, 1.6); essaie(k, 1.6, true) end
    elseif part == "2" then
      for _, q in ipairs({ { "d_marelle", 1.4 }, { "d_marelle", 3.9 }, { "d_toboggan", 1 }, { "d_toboggan", 2.9 }, { "d_toboggan", 2.9, true }, { "d_balanc", 2.6 }, { "d_balanc", 3.8, true }, { "d_trampo", .2 }, { "d_trampo", 3.9 }, { "d_chevalr", 1.6 }, { "d_chevalr", 1.6, true }, { "d_tourn", 1 }, { "d_tourn", 2.6 }, { "d_tourn", 4 }, { "d_manege", 3 }, { "d_montgol", 4 }, { "d_montgol", 6 } }) do
        if T.OBJ[q[1]] then essaie(q[1], q[2], q[3]) end end
    else
      E[#E + 1] = function()   -- le soir : feu et lampes
        S.min = 21 * 60; S.o = { { k = "d_camp", x = 560, y = 480, v = 0 }, { k = "feu", x = 720, y = 480, v = 0 }, { k = "d_barbec", x = 480, y = 400, v = 0 } }; local i = 0
        for k, d in pairs(T.OBJ) do if d.ac == "lampe" and i < 6 then S.o[#S.o + 1] = { k = k, x = 540 + i * 50, y = 390, v = 0 }; i = i + 1 end end
        va2(560, 500); T.appui("a"); assert(S.o[1].on, "feu"); va2(720, 500); T.appui("a"); assert(S.o[2].on, "feu 2"); va2(640, 500); pas(60) end
      E[#E + 1] = photo
      E[#E + 1] = function() va2(560, 500); T.appui("a"); assert(not S.o[1].on, "eteindre"); va2(540, 398); T.appui("a"); local n = 0; for _, q in ipairs(S.o) do if q.off then n = n + 1 end end; assert(n == 1, "lampe " .. n); pas(100) end
      E[#E + 1] = photo
      E[#E + 1] = function()   -- tous les autres gestes, un par un
        S.min = 600; local vus = {}
        for k, d in pairs(T.OBJ) do if d.ac and d.ac ~= "surf" and d.ac ~= "tente" and d.ac ~= "cine" and k ~= "d_barbec" and not d.ten and not d.maison then
          o = { k = k, x = 640, y = 470, v = 0 }; S.o = { o }; va2(640, 480); assert(J.pres() == o and J.mot(o), "geste " .. k); vus[d.ac] = (vus[d.ac] or 0) + 1
          assert(J.appui(), "rien " .. k); pas(25); J.leve(); pas(80); for _ = 1, 9 do if select(3, T.etat()) then T.appui("a") end end; assert(not J.actif(), "reste " .. k) end end
        local l = ""; for k, n in pairs(vus) do l = l .. k .. " " .. n .. "  " end; print(l) end
      for _, k in ipairs({ "d_gouter", "scene", "carillon", "lettre" }) do local kk
        E[#E + 1] = function() kk = nil; for q, d in pairs(T.OBJ) do if q == k or d.ac == k then kk = q end end; S.let = nil; if kk then S.o = { { k = kk, x = 640, y = 470, v = 0 } }; va2(640, 485); T.appui("a"); pas(22) end end
        E[#E + 1] = photo
        E[#E + 1] = function() for _ = 1, 9 do if select(3, T.etat()) then T.appui("a") end end; pas(160) end
      end
    end
    if part == "3" then for _, m in ipairs({ "cygne", "noix", "ananas" }) do for _, s in ipairs({ "canape", "fauteuil" }) do   -- s'asseoir dans la maison
      local la; E[#E + 1] = function() S.min = 600; S.mz = S.mz or {}; S.mz[m] = S.mz[m] or {}; S.mz[m][s] = "k_" .. m .. "_" .. s; o = { k = "m_" .. m, x = 640, y = 400, v = 0 }; S.o = { o }; S.hab = S.hab or {}; T.INT.entrer(m, o); la = false
        for x = 620, 1420, 20 do for y = 760, 960, 20 do T.INT.moi.x, T.INT.moi.y = x, y; if not la and T.INT.geste() == "siege" then la = true; T.appui("a"); assert(T.INT.assise(), "assise"); if T.INT.assise().s ~= s then T.appui("a"); la = false end end end end; print(m, s, la); pas(20) end
      E[#E + 1] = photo
      E[#E + 1] = function() if la then T.appui("a"); assert(not T.INT.assise(), "se lever") end; T.appui("b"); assert(not T.INT.on, "sortir de la maison") end
    end end end
    E[#E + 1] = function() print("JEUX OK"); love.event.quit() end
  end
  -- SWA_TEST=soiree : inviter, se retrouver, barbecue, cinema, tente, dodo, merci du matin
  if os.getenv("SWA_TEST") == "soiree" then local F, tipi = T.FE, os.getenv("SWA_PART") == "2"; local A3 = { "noix", "coquillage", "ananas2" }
    local function fin() for _ = 1, 12 do if select(3, T.etat()) then T.appui("a") end end end
    E = { function()
      love.math.setRandomSeed(tonumber(os.getenv("SWA_GRAINE")) or os.time()); S.jour, S.min, S.habJ, S.pro = 8, 16 * 60, 99, { nx = 999 }
      S.o = { { k = "m_noix", x = 430, y = 330, v = 0 }, { k = "m_coquillage", x = 900, y = 330, v = 0 }, { k = "m_ananas", x = 950, y = 520, v = 0 }, { k = "d_barbec", x = 600, y = 440, v = 0 }, { k = "d_ecran", x = 720, y = 400, v = 0 } }
      va2(640, 520); local p = F.propose("noix"); assert(p and p.y, "proposer"); p.y[2](); assert(select(3, T.etat())); assert(not F.invite("noix"), "sans tente") end, photo,
    function() fin(); S.o[#S.o + 1] = { k = tipi and "d_tipi" or "d_tente", x = 520, y = 520, v = 0 }
      for i, k in ipairs(A3) do local p = F.propose(k == "ananas2" and i == 3 and "ananas" or k); assert(p, "proposer " .. k); p.y[2](); fin(); assert(F.invite(k), k) end; assert(not F.propose("noix"), "deja invite"); assert(not F.fete())
      T.parler("Coco", { "Coucou Myah !" }, "noix", nil, nil, "noix"); S.pyj.l[1] = nil; S.pyj.l = {}; T.appui("b"); fin(); T.parler("Coco", { "Coucou Myah !" }, "noix", nil, nil, "noix") end, photo,
    function() T.appui("y"); fin(); assert(F.invite("noix"), "Y : pyjama party"); for i = 2, 3 do F.propose(A3[i]).y[2](); fin() end; S.min = 18 * 60; pas(3); assert(F.fete() and #F.amis() == 3, "arrivee " .. #F.amis()); S.min = 18 * 60; local n = 0
      while n < 60 do pas(30); S.min = 18 * 60 + 5; n = n + 1; local l = 0; for _, a in ipairs(F.amis()) do l = math.max(l, math.sqrt((a.x - S.x) ^ 2 + (a.y - S.y) ^ 2)) end; if l < 80 then break end end; print("rejointe en", n, "s"); assert(n < 60, "ils ne viennent pas"); pas(60) end, photo,
    function() local n = 0; for i = 1, 160 do if T.libre(S.x + 2.4, S.y) then S.x = S.x + 2.4 end; T.me.dir = "right"; pas(1); for _, a in ipairs(F.amis()) do if not T.libre(a.x, a.y) then n = n + 1 end end end; print("pas hors terrain", n) end, photo,
    function() pas(80); local a = F.amis()[1]; S.x, S.y = a.x + 14, a.y; assert(F.parler(), "parler a un ami"); pas(2) end, photo,
    function() T.appui("x"); pas(12); fin(); pas(20); assert(F.actif() and F.actif().t == "bbq", "barbecue"); pas(30) end, photo,
    function() pas(230); assert(F.actif().ph == "assis", "manger"); pas(20); for _, a in ipairs(T.GENS.L) do assert(math.abs(a.x - 600) > 200 or math.abs(a.y - 440) > 150, "quelqu'un passe devant") end end, photo,
    function() T.appui("a"); pas(40); assert(not F.actif(), "fin du barbecue"); assert(T.libre(S.x, S.y)); va2(720, 420); T.appui("a"); pas(40); assert(F.actif() and F.actif().t == "cine", "cinema"); pas(20) end, photo,
    function() pas(6 * 30) end, photo, function() pas(9 * 30) end, photo, function() S.o[5].f = true; pas(8 * 30) end, photo,
    function() T.appui("a"); pas(40); assert(not F.actif() and not S.o[5].on, "fin du film"); S.min = 23 * 60 + 5; pas(20); assert(S.pyj.tard == 1, "tard"); va2(520, 534); T.appui("a"); pas(40); assert(F.tente(), "tente"); pas(60) end, photo,
    function() T.appui("x"); pas(30) end, photo,
    function() T.appui("down"); T.appui("a"); pas(2); T.appui("right"); T.appui("right"); pas(40) end, photo,
    function() T.appui("x"); pas(3) end, photo,
    function() for _ = 1, 4 do if T.C.ouverte() then T.appui("b") end end; T.appui("b"); local t = F.tente(); t.x, t.y = 700, 1080; pas(3); T.appui("a"); pas(12); assert(select(3, T.etat()) or t.do_, "tente a"); fin(); t.x, t.y = 850, 1050; if not t.do_ then T.appui("a") end; pas(12); assert(t.do_ and t.do_.nuit, "dodo"); pas(45) end, photo,
    function() local c = S.coq; pas(30 * 8); assert(S.jour == 9 and S.min < 8 * 60, "matin " .. S.jour); assert(not F.tente().do_); pas(20); assert(not S.pyj and S.coq == c + 6, "merci " .. S.coq - c) end, photo,
    function() T.appui("b"); pas(40); assert(not F.tente() and T.libre(S.x, S.y), "sortir"); assert(#F.amis() == 0); pas(30) end, photo,
    function()   -- la sieste, sans invites
      S.min = 14 * 60; va2(520, 534); T.appui("a"); pas(40); local t = F.tente(); t.x, t.y = 1176, 1060; T.appui("a"); pas(60); assert(t.do_ and not t.do_.nuit) end, photo,
    function() T.appui("a"); pas(3); assert(not F.tente().do_, "se lever"); T.appui("b"); pas(40); T.appui("start"); T.appui("b"); print("SOIREE OK"); love.event.quit() end }
  end
  -- SWA_TEST=carnet : nouveaux noms, ombres, cadeaux, cygne dore
  if os.getenv("SWA_TEST") == "carnet" then local K, O = T.CAR, T.OUT
    local function va3(x, y, c) S.x, S.y, T.me.dir = x, y, c or "right"; pas(2) end
    local function ouvre() T.appui("select"); T.appui("x"); assert(O.sac() == "carnet") end
    E = { function() love.math.setRandomSeed(tonumber(os.getenv("SWA_GRAINE")) or os.time()); S.jour, S.min, S.habJ, S.pro, S.outil = 8, 600, 99, { nx = 999 }, nil; S.vu, S.rare, S.carn, S.fleurs = nil, nil, nil, 0
      S.o = {}; for i = 0, 8 do S.o[#S.o + 1] = { k = "fleur", x = 480 + i * 34, y = 470, v = i } end
      ouvre() end, photo,
    function() T.appui("b"); assert(not O.sac()); for i = 0, 8 do S.jour = 8 + i; va3(480 + i * 34 + 14, 474, "left"); T.appui("a"); pas(20); if i == 3 then T.cam.x, T.cam.y = S.x, S.y - 20 end; pas(20) end
      local n = 0; for _ in pairs(S.vu) do n = n + 1 end; print("fleurs vues", n); assert(n >= 5, "fleurs") end,
    function() -- pecher jusqu'a tout voir
      S.min = 600; S.outil = "canne"; local n = 0
      while K.trouves(K.pages[1]) < 8 and n < 120 do S.min = 600; va3(n % 2 == 0 and 650 or 650, 650, "right"); T.appui("a"); local m = 0; while not O.mord() and m < 400 do pas(1); m = m + 1 end; T.appui("a"); pas(90); n = n + 1 end
      print("poissons en", n, "prises"); assert(n < 120, "poissons"); assert(K.cadeau(K.pages[1])) end,
    function() local c = S.coq; ouvre(); T.appui("down"); T.appui("right") end, photo,
    function() local c = S.coq; T.appui("a"); assert(S.coq == c + 10); T.appui("a"); assert(S.coq == c + 10, "deux fois") end, photo,
    function() S.vu["papillon orange"], S.vu["papillon azur"], S.vu.Luciole = 4, 2, 6; T.appui("r1"); T.appui("right"); T.appui("right") end, photo,
    function() S.vu.Hibiscus = nil; T.appui("r1"); T.appui("right") end, photo,
    function() S.rare = { t_etoile = true, t_conque = true }; T.appui("r1"); T.appui("right") end, photo,
    function() for _, q in ipairs(K.pages) do for _, e in ipairs(q.L) do if e.tresor then S.rare[e.tresor] = true else S.vu[e[1]] = S.vu[e[1]] or 1 end end end
      T.appui("b"); ouvre(); for _ = 1, 3 do T.appui("a"); assert(not S.sac.t_trophee or _ == 3); T.appui("r1") end; assert(S.sac.t_trophee == 1, "cygne dore"); T.appui("l1") end, photo,
    function() T.appui("b"); T.appui("x"); assert(T.RUB[#T.RUB].court == "Trésors"); T.appui("b"); assert(T.ouvrir("t_trophee")); T.appui("a"); local _, q = T.etat(); assert(q, "poser"); q.x, q.y = 600, 400; S.x, S.y = 640, 440; T.cam.x, T.cam.y = 620, 400; T.appui("a"); assert(not S.sac.t_trophee, "sorti du sac"); pas(30) end, photo,
    function() ouvre(); assert(not K.cadeau(K.pages[4])); T.appui("a"); assert(not S.sac.t_trophee, "un seul cygne"); T.appui("b"); T.appui("select") end, photo,
    function() T.appui("b"); S.vu = nil; S.rare = nil; ouvre(); for _ = 1, 4 do for _, b in ipairs({ "down", "down", "right", "up", "left", "left", "a" }) do T.appui(b) end; pas(1); T.appui("r1") end; T.appui("b"); print("CARNET OK"); love.event.quit() end }
  end
  -- SWA_TEST=console : enregistrer, quitter, partie abimee, manette et clavier en meme temps
  if os.getenv("SWA_TEST") == "console" then local fs, q0, quitte = love.filesystem, love.event.quit, 0
    E = { function() S.jour, S.min, S.coq, S.habJ, S.pro = 8, 600, 77, 99, { nx = 999 }; T.appui("start"); assert(T.arret()); local m = S.min; pas(30); assert(S.min == m, "le temps passe") end, photo,
    function() T.appui("a"); assert(not T.arret())
      for _, abime in ipairs({ "return {[\"coq\"]=7", "" }) do fs.write("ile.lua", abime); S.coq = 1; T.charger(); assert(S.coq == 77, "secours " .. S.coq) end
      fs.write("ile_secours.lua", "return {"); S.coq = 77; T.appui("start"); T.appui("a"); fs.write("ile_secours.lua", "return {"); S.coq = 1; T.charger(); assert(S.coq == 77, "partie") end,
    function() love.keypressed("tab"); assert(T.OUT.sac(), "clavier"); love.keypressed("tab"); assert(not T.OUT.sac())
      love.gamepadpressed(nil, "back"); love.keypressed("tab"); assert(T.OUT.sac(), "compte deux fois"); love.gamepadpressed(nil, "back"); assert(not T.OUT.sac()) end,
    function() T.INT.entrer("chat", S.o[1]); assert(T.INT.on); T.appui("start"); assert(T.arret(), "dans la maison") end, photo,
    function() love.event.quit = function() quitte = quitte + 1 end; T.appui("y"); love.event.quit = q0; assert(quitte == 1, "quitter"); print("CONSOLE OK"); love.event.quit() end }
  end
  -- SWA_TEST=debut : accueil, prenom, maison de Myah, trois decos, premier habitant, retour a l'accueil
  if os.getenv("SWA_TEST") == "debut" then local D, fs, A = T.DEB, love.filesystem, function(...) for _, b in ipairs({ ... }) do T.appui(b) end end
    local function pose1(k) assert(T.ouvrir(k), k); A("a"); local _, p = T.etat(); assert(p, "en main " .. k); local ok
      for y = 330, 640, 15 do for x = 330, 1000, 15 do if not ok then p.x, p.y = x, y; ok = T.peutPoser() end end end; assert(ok, "place " .. k); A("a"); assert(not select(2, T.etat()), "pas pose " .. k) end
    E = { function() assert(D.etat() == "titre"); local m = S.min; pas(60); assert(S.min == m, "le jeu tourne") end, photo,
    function() A("down", "a"); assert(D.etat() == "nom"); A("a", "right", "right", "right", "down", "a", "a", "left", "left", "left", "up", "a") end, photo,
    function() A("up", "left", "right"); T.appui("a"); assert(S.nom == "Anna", "prenom " .. tostring(S.nom)); assert(D.etat() == "forme"); assert(fs.getInfo("partie2.lua") and not fs.getInfo("ile.lua"), "fichier") end, photo,
    function() A("right", "a"); local _, p = T.etat(); assert(p and p.k == "m_fleur"); A("b"); assert(D.etat() == "forme", "retour"); A("right", "a"); local m = S.min; pas(90); assert(S.min == m, "heure") end, photo,
    function() local _, p = T.etat(); assert(p.k == "m_fleur" or p.k == "m_nuage" or p.k == "m_cygne"); assert(#S.o == 1 and S.o[1].k == "m_arbre", "hibou"); if not T.peutPoser() then p.x, p.y = 480, 420 end; assert(T.peutPoser(), "place"); A("a"); assert(S.deb == 2 and #S.o == 2, "posee"); assert(select(3, T.etat()), "bienvenue"); pas(5) end, photo,
    function() A("a") end, photo,
    function() A("b"); assert(not select(3, T.etat())); S.x, S.y = 900, 560; pas(600); assert(not T.infos(), "trop tot : " .. tostring(T.infos()))
      S.noix, S.coq = 20, 20; pose1("d_parasol"); pose1("fleur"); pas(300); assert(not (T.infos() or ""):find("ponton"), "deux decos"); pose1("coco"); local n = 0; S.min = 600; while not (T.infos() or ""):find("ponton") and n < 40 do pas(10); n = n + 1 end; assert(n < 40, "personne au ponton") end, photo,
    function() S.x, S.y = 440, 610; T.cam.x, T.cam.y = 440, 560; pas(120); A("a"); assert(select(3, T.etat()), "ne parle pas"); pas(5) end, photo,
    function() local n = 0; while select(3, T.etat()) and n < 9 do A("a"); n = n + 1 end; local _, p = T.etat(); assert(p and p.hab, "choisir la place"); pas(60) end, photo,
    function() local _, p = T.etat(); local ok; for y = 330, 640, 15 do for x = 330, 1000, 15 do if not ok then p.x, p.y = x, y; ok = T.peutPoser() end end end; A("a"); assert(S.habJ == S.jour, "installe"); A("start"); assert(T.arret()) end, photo,
    function() A("a"); assert(not T.arret()); D.titre(); local _, _, L = D.etat(); assert(L[2] and L[2].nom == "Anna" and not L[1] and not L[3], "liste"); A("down") end, photo,
    function() A("x") end, photo,
    function() A("b"); assert(fs.getInfo("partie2.lua")); A("x", "y"); assert(not fs.getInfo("partie2.lua") and not fs.getInfo("partie2_secours.lua"), "effacer")
      A("a"); assert(D.etat() == "nom"); for _ = 1, 14 do A("a") end; A("start"); assert(#S.nom == 10, S.nom); print("DEBUT OK"); fs.remove("partie2.lua"); fs.remove("partie2_secours.lua"); love.event.quit() end }
  end
  -- SWA_TEST=invites : contourner les maisons, le halo, le sac, le telephone, 3 invites des autres iles, la fete, le depart
  if os.getenv("SWA_TEST") == "invites" then local F, A3 = T.FE, tonumber(os.getenv("SWA_PART") or 1) == 1 and { "bleu", "lila", "k_tobi" } or { "romi", "k_kev", "lila" }
    local function fin() local n = 0; while select(3, T.etat()) and n < 20 do T.appui("a"); n = n + 1 end; assert(n < 20) end
    local function appelle(k) T.appui("select"); T.appui("y"); assert(T.OUT.sac() == "tel"); for i, q in ipairs(T.TEL.liste()) do if q == k then T.TEL.ouvre(); for _ = 2, i do T.appui("right") end end end; T.appui("a"); assert(not T.OUT.sac()) end
    local kd = love.keyboard.isDown; local touche; love.keyboard.isDown = function(k) return k == touche end
    E = { function() S.jour, S.min, S.noix, S.coq, S.habJ = 9, 600, 9, 9, 9; S.o = { { k = "m_chat", x = 480, y = 400, v = 0 }, { k = "m_noix", x = 760, y = 420, v = 0 }, { k = "m_arbre", x = 980, y = 430, v = 0 }, { k = "d_barbec", x = 620, y = 560, v = 0 }, { k = "d_ecran", x = 860, y = 560, v = 0 } }
      -- Myah marche partout au hasard : jamais derriere ni dans une maison
      S.x, S.y = 620, 500; for i = 1, 9000 do if i % 25 == 1 then touche = ({ "left", "right", "up", "down" })[love.math.random(4)] end; up(1 / 20); if select(3, T.etat()) then T.appui("b") end; for _, o in ipairs(S.o) do if T.OBJ[o.k].mz then assert(not T.dansMaison(o, S.x, S.y), "dans " .. o.k) end end end
      touche = nil; S.jour, S.min, S.habJ = 9, 600, 9; local x, y = T.porte(S.o[1]); S.x, S.y = x, y + 16; T.me.dir = "up"; for i = #T.GENS.L, 1, -1 do T.GENS.L[i] = nil end; pas(20); T.cam.x, T.cam.y = S.x, S.y - 20; for i = #T.GENS.L, 1, -1 do T.GENS.L[i] = nil end; assert(T.pasDePorte() == S.o[1], "porte") end, photo,
    function() S.x, S.y = 480, 250; pas(60) end, photo,
    function() S.x, S.y = 620, 600; pas(30); T.appui("select"); assert(T.OUT.sac() == true) end, photo,
    function() T.appui("y"); T.appui("right") end, photo,
    function() T.appui("b"); assert(not T.OUT.sac()); appelle(A3[1]); pas(3); local _, _, d = T.etat(); assert(d.plus and d.plus.y, "pyjama") end, photo,
    function() T.appui("y"); assert(not F.invite(A3[1]), "sans tente"); fin(); S.o[#S.o + 1] = { k = "d_tente", x = 700, y = 640, v = 0 }; for _, k in ipairs(A3) do appelle(k); T.appui("y"); assert(F.invite(k), k); pas(2) ; fin() end
      appelle(A3[1] == "bleu" and "romi" or "bleu"); local _, _, d = T.etat(); assert(d.plus and not d.plus.y, "un quatrieme"); fin(); assert(#S.pyj.l == 3); T.appui("select"); T.appui("y") end, photo,
    function() T.appui("b"); S.min = 18 * 60; S.x, S.y = 640, 520; pas(3); assert(#F.amis() == 3, "arrivee " .. #F.amis()); for _, a in ipairs(F.amis()) do assert(math.abs(a.x - T.cam.x) > 200 or math.abs(a.y - T.cam.y) > 150, "apparait a l'ecran " .. a.k) end
      local n = 0; repeat S.min = 18 * 60 + 5; pas(10); n = n + 1; local ok = true; for _, a in ipairs(F.amis()) do ok = ok and (a.x - S.x) ^ 2 + (a.y - S.y) ^ 2 < 90 ^ 2 end until ok or n > 150; assert(n <= 150, "ne rejoint pas"); pas(40) end, photo,
    function() touche = "right"; pas(45) end, photo, function() touche = "left"; pas(45) end, photo, function() touche = "up"; pas(25) end, photo,
    function() touche = nil; F.activite("bbq", S.o[4]); pas(60) end, photo, function() for _ = 1, 12 do pas(30) end end, photo,
    function() T.appui("a"); pas(40); F.activite("cine", S.o[5]); pas(90) end, photo,
    function() T.appui("a"); pas(40); F.entre(S.o[6]); pas(40); assert(F.tente()) end, photo,
    function() local n = 0; S.min = 23 * 60 + 5; F.tente().x, F.tente().y = 1000, 1080; for _, x in ipairs({ 700, 1000, 1300, 850, 1150 }) do if not F.tente().do_ then F.tente().x, F.tente().y = x, 1050; T.appui("a"); if select(3, T.etat()) then T.appui("b") end; pas(40) end end; assert(F.tente().do_, "dormir"); pas(30) end, photo,
    function() pas(200); T.appui("b"); pas(60); assert(not S.pyj and #F.amis() == 0, "matin"); 
      -- la nuit dehors : le matin, ils repartent a pied
      S.jour, S.min = 12, 18 * 60; S.x, S.y = 560, 560; S.pyj = { d = 12, l = { A3[1], A3[2] } }; pas(900); S.jour, S.min = 13, 7 * 60 + 1; pas(5); assert(not S.pyj and #F.amis() == 0); pas(40) end, photo,
    function() pas(200); print("INVITES OK"); love.keyboard.isDown = kd; love.event.quit() end }
  end
  -- SWA_TEST=deco : les sections, dedans et dehors ; poser plusieurs objets a la suite, puis « fini »
  if os.getenv("SWA_TEST") == "deco" then local A = function(...) for _, b in ipairs({ ... }) do T.appui(b) end end
    local E1 = { function() S.jour, S.min, S.noix, S.coq = 9, 600, 60, 60; S.o = { { k = "m_fleur", x = 480, y = 400, v = 0 } }; S.x, S.y = 640, 520; for i = #T.GENS.L, 1, -1 do T.GENS.L[i] = nil end; pas(60) end, photo,
    function() A("x"); assert(T.etat() and not T.etat().i) end, photo, function() assert(T.ouvrir("d_banc")); pas(5) end, photo,
    function() for n = 1, 3 do local m = T.etat(); A("a"); local _, p = T.etat(); assert(p, "en main"); if n == 1 then p.x, p.y = 560, 560 end; assert(T.peutPoser(), "a cote " .. n); A("a"); local m2, p2 = T.etat(); assert(m2 and m2.i and not p2, "retour au choix") end; assert(#S.o == 4, "trois a la suite") end, photo,
    function() A("a") end, photo,
    function() A("b", "x"); assert(not T.etat() or not T.etat().i) ; if T.etat() then A("x") end; pas(20) end, photo,
    function() T.INT.entrer("fleur", S.o[1]); A("x"); pas(3) end, photo,
    function() local n = 0; for _ = 1, 5 do A("right", "a"); n = n + 1; A("down") end; local c = 0; for _ in pairs(S.mz.fleur) do c = c + 1 end; assert(c == 5, "cinq meubles " .. c); assert(T.INT.edition(), "encore ouvert") end, photo }
    for i = 1, 4 do E1[#E1 + 1] = function() A("r1") ; if i % 2 == 0 then A("right", "right", "right", "right", "a") end end; E1[#E1 + 1] = photo end
    E1[#E1 + 1] = function() A("r1"); assert(T.INT.edition().i == 1, "retour a la chambre"); A("x"); assert(T.C.ouverte(), "couleurs"); A("right", "right") end; E1[#E1 + 1] = photo
    E1[#E1 + 1] = function() A("a", "b"); assert(not T.INT.edition(), "fini"); assert(S.coul.fleur.lit[1] == 2, "peint"); print("DECO OK"); love.event.quit() end; E = E1
  end
  -- SWA_TEST=coffre : le coffre a jouets chez Myah, et chaque mini-jeu joue jusqu'au bout (SWA_PART=2 : a deux, a trois, surnoms)
  if os.getenv("SWA_TEST") == "coffre" then local I, J = T.INT, T.JOU; love.math.setRandomSeed(tonumber(os.getenv("SWA_GRAINE")) or os.time())
    local function A(...) for _, b in ipairs({ ... }) do T.appui(b); up(1 / 30) end end
    local function jeu(n) assert(J.scene() == "toys", "pas au coffre : " .. J.scene()); for _ = 1, 9 do if J.sel() ~= n then A("right") end end; assert(J.sel() == n); A("a"); assert(J.scene() ~= "toys", J.jeux[n][2] .. " ne s'ouvre pas") end
    local function fuit() for _ = 1, 6 do if J.scene() ~= "toys" then A("b") end end; assert(J.scene() == "toys", "retour au coffre depuis " .. J.scene()) end
    local D = { "up", "down", "left", "right" }; local function hasard(fini, max) local n = 0; while not fini() and n < (max or 4000) do n = n + 1; A(D[love.math.random(4)]); if n % 2 == 0 then A("a") end; pas(3) end; assert(fini(), "partie sans fin : " .. J.scene()) end
    local function gain(f) local a, b = S.coq, S.perles or 0; f(); pas(2); return S.coq - a, (S.perles or 0) - b end
    local function memoire() local g = J.etat().mem; local n = 0; while g.pairs < g.total and n < 9000 do n = n + 1; pas(1); if g.wait <= 0 and not g.players[g.turn].robot then local but; if #g.open == 0 then for i = 1, #g.cards do if not g.found[i] then but = i; break end end else for i = 1, #g.cards do if i ~= g.open[1] and g.cards[i] == g.cards[g.open[1]] then but = i end end end; g.sel = but; A("a") end end; assert(g.pairs == g.total, "memory") end
    local function puzzle() local g = J.etat().puzzle; g.sel = nil; local N = #g.board; for i = 1, N do if g.board[i] ~= i then local j; for q = 1, N do if g.board[q] == i then j = q end end; g.cursor = i; A("a"); g.cursor = j; A("a") end end; assert(g.done, "puzzle") end
    local function surnom(n) for _ = 1, n do A("a", "right") end; A("start") end
    local MA = { "nuage", "fleur", "cygne" }
    E = { function() S.jour, S.min, S.noix, S.coq, S.nom = 5, 600, 6, 6, (tonumber(os.getenv("SWA_GRAINE")) or 0) > 20 and "Maximilienne" or "Lou"; S.o = { { k = "m_chat", x = 480, y = 380, v = 0 } }; S.mz = {}; S.hab = { chat = { bj = 1, qj = 99, cj = 99 } }; S.x, S.y = 700, 520; pas(20)
      I.entrer("chat"); assert(not I.coffre(), "pas chez le chat"); I.appui("b") end }
    local function plus(f, ph) E[#E + 1] = f; if ph ~= false then E[#E + 1] = photo end end
    for _, h in ipairs(MA) do plus(function() if I.on then I.appui("b") end; S.o[2] = { k = "m_" .. h, x = 800, y = 420, v = 0 }; S.mz[h] = {}; for _, m in ipairs({ "canape", "frigo", "basse", "evier", "biblio" }) do S.mz[h][m] = T.OBJ["k_" .. h .. "_" .. m] and "k_" .. h .. "_" .. m or nil end; I.entrer(h, S.o[2]); assert(I.coffre(), "coffre chez Myah")
      -- Myah y va a pied depuis la porte
      local V, Q, ok = {}, { { 1130, 950 } }, false; while #Q > 0 do local q = table.remove(Q); local c = q[1] .. "," .. q[2]; if not V[c] and (I.libre(q[1], q[2]) or q[1] == 1130 and q[2] == 950) then V[c] = true; I.moi.x, I.moi.y = q[1], q[2]; if I.geste() == "coffre" then ok = q end; for _, d in ipairs({ { 6, 0 }, { -6, 0 }, { 0, 5 }, { 0, -5 } }) do Q[#Q + 1] = { q[1] + d[1], q[2] + d[2] } end end end
      assert(ok, "on n'atteint pas le coffre"); I.moi.x, I.moi.y = ok[1], ok[2]; assert(I.geste() == "coffre") end) end
    plus(function() A("a"); assert(J.ouvert(), "ouvrir"); assert(love.filesystem.getInfo("assets/memory/dos1.jpg") and love.filesystem.getInfo("assets/p4/morpion.png"), "les images des jeux (coffre.dat)"); local m = S.min; pas(90); assert(S.min == m, "le temps s'arrete"); A("b"); assert(not J.ouvert() and I.on, "fermer"); A("a") end)
    if (os.getenv("SWA_PART") or "1") == "1" then
      plus(function() jeu(1) end); plus(function() A("a", "a"); end); plus(function() A("a"); local g = J.etat().mem; assert(g.mode == "play", g.mode); g.sel = 1; A("a") end)
      plus(function() local c = gain(memoire); assert(c == 2, "cadeau memory " .. c) end); plus(function() A("a"); local c = gain(memoire); assert(c == 0, "un seul cadeau par jour"); fuit() end, false)
      plus(function() for l = 1, 3 do for _ = 1, 150 do jeu(1); A("a", "a"); for _ = 2, l do A("right") end; A("a"); local g = J.etat().mem; assert(g.mode == "play" and g.lvl == l, "niveau"); for i, k in ipairs(g.cards) do assert(not (i % g.cols ~= 0 and g.cards[i + 1] == k or g.cards[i + g.cols] == k), "deux cartes pareilles se touchent") end; fuit() end end end, false)
      plus(function() jeu(1); A("left", "a", "a", "a", "a"); local g = J.etat().mem; assert(g.robotLvl and g.mode == "play"); memoire() end); plus(function() fuit() end, false)
      plus(function() jeu(2); pas(40) end); plus(function() local g = J.etat().ryt; local K = { "a", "b", "y", "x" }; local c, p = gain(function() local n = 0; while g.mode ~= "end" and n < 9000 do n = n + 1; pas(1); if g.mode == "play" then A(K[g.seq[g.i + 1]]) end end end); assert(g.win and c == 2 and p == 1, "coquillages chantants " .. c .. " " .. p) end); plus(fuit, false)
      plus(function() jeu(3) end); plus(function() A("a"); local n = 0; for _, p in ipairs({ { 240, 180 }, { 60, 40 }, { 300, 250 }, { 180, 120 } }) do A("r1"); n = n + 1; T.JOU.vise(p[1], p[2]); A("a") end; A("select", "select", "r1"); T.JOU.vise(400, 60); A("a"); local d = 0; for _, f in pairs(S.mj.coloring) do d = d + #f end; assert(d >= 4, "dessin garde " .. d); for i = 1, 40 do up(1 / 30) end end); plus(function() A("b", "a") end); plus(fuit, false)
      plus(function() jeu(4) end); plus(function() A("a"); A("a", "right") end); plus(function() local c = gain(puzzle); assert(c == 1, "cadeau puzzle") end); plus(function() A("x"); A("right", "right", "right", "right") end); plus(function() A("r1", "a"); assert(#J.etat().puzzle.board == 30); puzzle(); assert(S.mj.mini.puzzle_pours_3, "etoile") end); plus(fuit, false)
      plus(function() jeu(5) end); plus(function() A("a") end); plus(function() hasard(function() return J.etat().solit.done end) end); plus(function() A("x"); assert(not J.etat().solit.done, "annuler"); A("y"); fuit() end, false)
      for k, q in ipairs({ { 6, "morp", "over" }, { 7, "p4", "over" }, { 8, "oie", "over" }, { 9, "dam", "over" } }) do
        plus(function() jeu(q[1]) end); plus(function() A("a"); pas(6) end); plus(function() if q[1] == 8 then local n = 0; while not J.etat().oie.over and n < 9000 do n = n + 1; pas(4); if J.etat().oie.phase == "wait" then A("a") end; if n == 60 then photo() end end; assert(J.etat().oie.over) else hasard(function() return J.etat()[q[2]].over end) end end); plus(function() A("a"); assert(not J.etat()[q[2]].over, "rejouer"); fuit() end, false)
      end
    else
      love.filesystem.remove("profils.lua"); J.PROF.list = nil
      plus(function() A("y"); assert(J.scene() == "profiles", "surnoms") end); plus(function() A("a"); assert(J.scene() == "profname"); A("b"); assert(J.scene() == "profiles", "B sans rien ecrire : retour"); A("a", "a", "right", "a", "right", "a", "up") end);   -- une fleche vers le haut : « C'est bon ! »
      plus(function() A("left") end); plus(function() A("right", "a"); assert(J.PROF.list[1] == "ABC", "surnom valide avec les fleches : " .. tostring(J.PROF.list[1])) end);
      plus(function() J.PROF.sel = 2; A("a", "a", "down", "down", "down", "down"); A("a"); assert(#J.PROF.list == 2 or J.scene() == "profiles", "par le bas"); J.PROF.list[2] = nil end, false); plus(function() for i = 2, 6 do local n = #J.PROF.list; J.PROF.sel = n + 1; A("a"); for _ = 1, i do A("right") end; A(i % 2 == 0 and "down" or "right"); surnom(2); assert(#J.PROF.list == i, "surnom " .. i .. " : " .. #J.PROF.list) end end)
      plus(function() J.PROF.sel = 2; A("x"); assert(J.scene() == "confirm") end); plus(function() A("b"); assert(#J.PROF.list == 6); A("x", "a"); assert(#J.PROF.list == 5, "efface"); fuit() end, false)
      for _, n in ipairs({ 6, 7, 9 }) do plus(function() jeu(n); A("right", "a") end); plus(function() A("a", "a"); pas(3) end); plus(function() local k = ({ [6] = "morp", [7] = "p4", [9] = "dam" })[n]; hasard(function() return J.etat()[k].over end) end); plus(fuit, false) end
      plus(function() jeu(8); A("left", "a", "a", "a", "a"); assert(#J.etat().oie.players == 3, "a trois") end); plus(function() local n = 0; while not J.etat().oie.over and n < 9000 do n = n + 1; pas(4); if J.etat().oie.phase == "wait" then A("a") end end; fuit() end, false)
      plus(function() jeu(1); A("right", "right", "a") end); plus(function() A("a", "a", "a", "a", "right", "right", "a"); local g = J.etat().mem; assert(g.mode == "play" and #g.players == 3 and g.total == 12, "a trois"); g.sel = 2; A("a") end); plus(function() memoire() end); plus(fuit, false)
    end
    plus(function() A("b"); assert(not J.ouvert()); A("b"); assert(not I.on); T.charger(); assert(S.mjj, "garde"); print("COFFRE OK"); love.event.quit() end, false)
  end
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
