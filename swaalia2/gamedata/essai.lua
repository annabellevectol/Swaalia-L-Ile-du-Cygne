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
    function() T.appui("x"); for i, k in ipairs(T.CAT) do if k == "d_parasol" then T.menu(i) end end end, photo,
    function() S.noix, S.coq = 9, 9; T.appui("a"); local _, p = T.etat(); assert(p, "pas en main"); p.x, p.y = 560, 600; pas(40) end, photo,
    function() T.appui("a"); assert(#S.o == 7, "pas pose"); assert(S.noix == 8 and S.coq == 8, "prix"); S.x, S.y = T.pnj.x + 30, T.pnj.y; T.appui("a"); local _, _, d = T.etat(); assert(d, "ne parle pas"); pas(40) end, photo,
    function() T.appui("b"); S.min = 21.5 * 60; S.x, S.y = 640, 505; pas(40) end, photo,
    function() for _, o in ipairs(S.o) do if o.k == "m_chat" then S.x, S.y = o.x + 40, o.y + 12 end end; T.pnj.x = 800; T.appui("a"); assert(T.INT.on, "n'entre pas"); pas(10) end, photo,
    function() T.appui("x"); assert(T.INT.edition(), "amenager"); T.appui("a"); T.appui("right"); T.appui("right"); T.appui("a") end, photo,
    function() T.appui("y"); T.appui("y"); local n = 0; for _ in pairs(S.mz.chat) do n = n + 1 end; assert(n == 13, "collection " .. n); T.appui("b"); T.INT.moi.x, T.INT.moi.y = 1052, 850 end, photo,
    function() T.appui("a"); assert(T.INT.moi.haut, "echelle") end, photo,
    function() T.appui("a"); assert(not T.INT.moi.haut); T.appui("b"); assert(not T.INT.on, "sortir"); S.o[#S.o + 1] = { k = "m_cygne", x = 900, y = 300, v = 0 }; S.noix, S.coq = 30, 30; T.INT.entrer("cygne"); T.appui("x"); T.appui("down"); local e = T.INT.edition(); local p = T.OBJ[e.L[e.j]].prix; T.appui("a"); assert(p and S.noix == 30 - p[1] and S.coq == 30 - p[2], "prix meuble"); S.sac.x = nil end, photo,
    function() T.appui("b"); T.appui("b"); table.remove(S.o) end,
    function() local h = 0; for _ = 1, 30 * 240 do up(1 / 30); if not T.libre(T.pnj.x, T.pnj.y) then h = h + 1 end end; print("PNJ hors terrain", h, "absents", ko) end,
    function() local f = love.filesystem.load("ile.lua"); assert(#f().o == 7, "sauvegarde"); print("ESSAI OK"); love.event.quit() end }
  love.update = function() t = t + 1; if t % 4 == 0 and E[t / 4] then E[t / 4]() end end
end
