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
    function() T.appui("a"); assert(not T.C.ouverte()); T.appui("a"); assert(#S.o == 7, "pas pose"); assert(S.o[7].c[1] == 5 and S.cou.d_parasol[2] == 2, "couleur perdue"); assert(S.noix == 8 and S.coq == 8, "prix"); S.x, S.y = T.pnj.x + 30, T.pnj.y; T.appui("a"); local _, _, d = T.etat(); assert(d, "ne parle pas"); pas(40) end, photo,
    function() T.appui("b"); S.min = 21.5 * 60; S.x, S.y = 640, 505; pas(40) end, photo,
    function() for _, o in ipairs(S.o) do if o.k == "m_chat" then S.x, S.y = o.x + 40, o.y + 12 end end; T.pnj.x = 800; T.appui("a"); assert(T.INT.on, "n'entre pas"); pas(10) end, photo,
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
    function() T.appui("a"); assert(S.sm.cygne.mur3 == nil, "enlever"); T.appui("up"); T.appui("a"); S.noix, S.coq = 60, 60; T.appui("right"); T.appui("y"); T.appui("y"); assert(S.mz.cygne.bain, "tout"); T.appui("b") end, photo,
    function() T.INT.moi.x, T.INT.moi.y, T.INT.moi.haut = 860, 535, true; S.min = 13 * 60; T.appui("a"); assert(T.INT.dort() and not T.INT.dort().nuit, "sieste"); pas(40) end, photo,
    function() T.appui("a"); assert(not T.INT.dort()); S.min = 21 * 60; local j = S.jour; T.appui("a"); assert(T.INT.dort().nuit, "nuit"); pas(220); assert(not T.INT.dort() and S.jour == j + 1 and math.floor(S.min / 60) == 7, "matin") end, photo,
    function() T.INT.moi.x, T.INT.moi.y, T.INT.moi.haut = 1230, 850, false; T.appui("a"); assert(T.INT.lave(), "bain"); pas(30) end, photo,
    function() T.appui("a"); assert(not T.INT.lave()); S.mz.cygne.bain = "k_cygne_dch"; T.appui("a"); pas(30) end, photo,
    function() T.appui("a"); S.mz.cygne.lit2 = "k_chat_lit2"; S.o[#S.o].c = { 23, 5, 21 }; T.INT.entrer("cygne", S.o[#S.o]) end, photo,
    function() T.INT.moi.x, T.INT.moi.y, T.INT.moi.haut = 1130, 535, true; T.appui("a"); assert(T.INT.dort(), "2e lit"); pas(30); T.appui("a"); S.sac.x = nil; T.appui("x") end, photo,
    function() T.appui("b"); T.appui("b"); table.remove(S.o); T.appui("start") end,
    function() local h = 0; for _ = 1, 30 * 240 do up(1 / 30); if not T.libre(T.pnj.x, T.pnj.y) then h = h + 1 end end; print("PNJ hors terrain", h, "absents", ko) end,
    function() local f = love.filesystem.load("ile.lua"); assert(#f().o == 7, "sauvegarde"); print("ESSAI OK"); love.event.quit() end }
  love.errorhandler = function(m) print("ESSAI RATÉ : " .. tostring(m)); print(debug.traceback()); return function() return 1 end end   -- ne reste pas bloque sur l'ecran d'erreur
  love.update = function() t = t + 1; if t % 4 == 0 and E[t / 4] then E[t / 4]() end end
end
