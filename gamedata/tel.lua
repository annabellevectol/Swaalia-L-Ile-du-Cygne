-- Le telephone de Myah : une grille de portraits sans texte (croix, A appelle,
-- B ferme). Un habitant au hasard appelle deux fois par semaine de jeu, jamais
-- le soir. Appeler Monsieur Trouvetout ouvre son catalogue. Textes du web.
return function(DATA, love, T)
  local P = {
    { "trouvetout", "Monsieur Trouvetout", { "Bonjour Myah ! Ici Monsieur Trouvetout. Je trouve tout, partout, pour tout le monde !", "Hou hou ! Mes poches débordent de trésors. Regarde mon catalogue !" } },
    { "maman", "Maman", { "Ma puce, c'est Maman ! J'ai fait des crêpes à la mangue, il en reste une pour toi.", "Coucou ma chérie ! N'oublie pas de boire de l'eau quand il fait chaud.", "Allô ? C'est Maman. Ton petit frère a encore caché mes chaussons !" } },
    { "kahn", "Papa", { "Allô ma puce, c'est Papa ! J'ai pêché un poisson si gros qu'il ne tenait pas dans le seau !", "Coucou ! Tu savais que les crabes marchent de côté pour aller plus vite ?", "C'est Papa ! Passe à la poissonnerie, j'ai du poisson tout frais pour tes recettes." } },
    { "frere", "Nijan", { "Myah ! J'ai vu une tortue géante sur la plage ! Enfin... peut-être un gros caillou.", "C'est Nijan ! Tu joues avec moi tout à l'heure ? Dis oui !" } },
    { "soigneuse", "Lulia", { "Bonjour Myah, ici Lulia. Le savais-tu ? La menthe sauvage pousse près de l'eau.", "Myah ! Mes plantes ont fleuri ce matin, viens les voir !" } },
    { "juliana", "Yulia", { "Bonjour Myah, c'est Yulia. Un nouveau trésor t'attend peut-être au musée !", "Ici Yulia ! Si tu trouves un objet ancien, apporte-le au musée." } },
    { "maima", "Maïmaï", { "Ici Maïmaï ! L'île est plus belle grâce à toi, Myah.", "Coucou Myah ! Mon perroquet a appris un nouveau mot : « coquillage » !" } },
    { "kykah", "Kykah", { "C'est Kykah ! J'ai reçu de nouveaux bijoux, ils brillent comme le soleil.", "Allô Myah ? Kito vient de dire « Myah » ! Enfin, presque." } },
    { "lila", "Lila", { "C'est Lila ! J'ai trouvé un coquillage qui chante quand on le met à l'oreille !", "Myah ! On fait la course jusqu'au ponton tout à l'heure ?" } },
    { "romi", "Romi", { "C'est Romi ! J'ai construit une cabane, viens voir !", "Allô ? Tu savais que les mouettes volent jusqu'à l'autre bout de l'île ?" } },
  }
  local BYE = { "À bientôt Myah !", "Passe une bonne journée !", "Bisous, à tout à l'heure !", "Je te laisse, à bientôt !" }
  local sel, ring, at, last = 1, nil, nil, nil
  local function talk(p, inc)
    T.setScene(T.back())
    if p[1] == "trouvetout" then
      T.openDialog(p[2], { p[3][math.random(#p[3])] }, nil, { "Voir son catalogue", "Au revoir" }, function(i) if i == 1 then DATA.trouveOpen() end end)
    elseif T.evening() and not inc then T.openDialog(p[2], { "Il est trop tard, tout le monde dort. Rappelle demain matin !" })
    else
      local L, fin = DATA.BR.telLines(p[1])
      if L then T.openDialog(p[2], L, fin); return end
      T.openDialog(p[2], { p[3][math.random(#p[3])], BYE[math.random(#BYE)] })
    end
  end
  function DATA.telOpen() sel = 1; ring = nil; T.setScene("tel") end
  function DATA.telPress(b)
    local sc = T.scene()
    if sc == "tel" then
      if b == "dpleft" then sel = (sel - 2) % #P + 1; T.tone(1) elseif b == "dpright" then sel = sel % #P + 1; T.tone(1)
      elseif b == "dpup" or b == "dpdown" then sel = (sel + 4) % #P + 1; T.tone(1)
      elseif b == "a" then talk(P[sel]) elseif b == "b" then T.setScene("bag") elseif b == "start" then T.setScene(T.back()) end   -- B : on le range dans le sac
      return true
    end
    if ring and (sc == "world" or sc == "inside") and (b == "a" or b == "b") then
      local p = ring.p; ring = nil; if b == "a" then talk(p, true) end
      return true
    end
  end
  local function near(p)   -- il est juste a cote de Myah : il n'appelle pas
    local pl, me = T.place(), T.player()
    for _, o in ipairs(DATA.npcList()) do
      if o.d.k == p[1] then
        if pl then return o.house == pl.id end
        return not o.house and math.abs(o.x - me.x) + math.abs(o.y - me.y) < 160
      end
    end
  end
  function DATA.telRing(i) ring = { p = P[i], t = 14, n = 0 } end
  function DATA.telRinging() return ring ~= nil end
  -- Bebelita 2026-12-28 : pas d'appel pendant une mission (quete, petit service, defi, mission des koalas) ni pendant la decoration
  function DATA.telOccupee()
    local S = T.S(); if not S then return true end
    local sc = T.scene(); if sc ~= "world" and sc ~= "inside" and sc ~= "dialog" then return true end   -- elle decore, joue ou cuisine
    for _, v in pairs(S.quest or {}) do if v == "active" then return true end end
    if S.chal then return true end
    local d = S.side; if type(d) == "table" then if d.active then return true end; for _, v in pairs(type(d.balActive) == "table" and d.balActive or {}) do if v then return true end end end
    local k = S.kob; if type(k) == "table" and type(k.met) == "table" and next(k.met) and (k.q or 0) > 0 and (k.q or 0) < 3 then return true end
    return false
  end
  function DATA.telTick(dt)
    local S = T.S(); if not S then return end
    if ring then
      ring.t = ring.t - dt; ring.n = ring.n - dt
      if ring.n <= 0 and ring.t > 9 then ring.n = 1.3; T.tone(3) end
      if ring.t <= 0 or T.evening() or not T.dayOk() or DATA.telOccupee() then ring = nil end
      return
    end
    local d = S.telDay or 0; local half = math.floor(d / 7) * 2 + (d % 7 >= 4 and 1 or 0)
    if S.telHalf == half or T.evening() or not T.dayOk() or DATA.telOccupee() then return end
    at = at or 90 + math.random(150)
    if DATA.clock < at then return end
    local i; repeat i = math.random(2, #P) until i ~= last and not near(P[i])
    local who = DATA.BR.telNext(function(k) for _, p in ipairs(P) do if p[1] == k then return not near(p) end end end)
    if who then for n, p in ipairs(P) do if p[1] == who then i = n end end end
    last, at, S.telHalf = i, nil, half; DATA.telRing(i)
  end
  local function face(p, x, y, r, on)
    love.graphics.setColor(1, 0.97, 0.9); love.graphics.circle("fill", x, y, r)
    local im = T.img("assets/tel/" .. p[1] .. ".png")
    if im then love.graphics.setColor(1, 1, 1); local k = 2 * r / im:getWidth(); love.graphics.draw(im, x, y, 0, k, k, im:getWidth() / 2, im:getHeight() / 2) end
    if on then love.graphics.setColor(0.95, 0.6, 0.15); love.graphics.setLineWidth(5) else love.graphics.setColor(0.79, 0.64, 0.35); love.graphics.setLineWidth(3) end
    love.graphics.circle("line", x, y, r + 2); love.graphics.setLineWidth(1)
  end
  function DATA.telIcon(x, y, h)   -- le petit telephone lilas, dessine dans le sac
    local w = h * 0.58; local l, t = x - w / 2, y - h / 2
    love.graphics.setColor(0.54, 0.39, 0.83); love.graphics.rectangle("fill", l, t, w, h, h * 0.13)
    love.graphics.setColor(0.8, 0.7, 0.95); love.graphics.rectangle("fill", l + 3, t + 3, w - 6, h - 6, h * 0.1)
    love.graphics.setColor(1, 0.98, 0.92); love.graphics.rectangle("fill", l + w * 0.13, t + h * 0.12, w * 0.74, h * 0.66, h * 0.05)
    love.graphics.setColor(0.95, 0.5, 0.62); local cx, cy, c = x, t + h * 0.43, h * 0.1
    love.graphics.circle("fill", cx - c * 0.85, cy, c); love.graphics.circle("fill", cx + c * 0.85, cy, c)
    love.graphics.polygon("fill", cx - c * 1.72, cy + c * 0.5, cx + c * 1.72, cy + c * 0.5, cx, cy + c * 2.2)
    love.graphics.setColor(1, 0.98, 0.92); love.graphics.circle("fill", x, t + h * 0.88, h * 0.055)
  end
  function DATA.telDraw()
    love.graphics.setColor(1, 0.97, 0.89, 0.98); love.graphics.rectangle("fill", 20, 60, 600, 350, 24)
    love.graphics.setColor(0.6, 0.45, 0.75); love.graphics.setLineWidth(3); love.graphics.rectangle("line", 20, 60, 600, 350, 24); love.graphics.setLineWidth(1)
    love.graphics.setFont(T.fonts.l); love.graphics.setColor(T.purple); love.graphics.printf("Téléphone", 20, 70, 600, "center")
    for i, p in ipairs(P) do
      local on = i == sel; local x, y = 88 + (i - 1) % 5 * 116, 178 + math.floor((i - 1) / 5) * 124
      face(p, x, y, on and 52 + math.sin(love.timer.getTime() * 5) * 1.5 or 45, on)
    end
    local function pill(x, b, t)
      DATA.btnPill(x, 385, b, 14); love.graphics.setFont(T.fonts.m); love.graphics.setColor(T.purple); love.graphics.print(t, x + 24, 374)
    end
    pill(200, "A", "appeler"); pill(360, "B", "ranger")
  end
  function DATA.telRingDraw(bas)   -- bas : sous le message affiche, jamais par-dessus
    local sc = T.scene(); if not ring or not (sc == "world" or sc == "inside") then return end
    local x, y, w, h = T.W / 2 - 200, math.max(108, bas or 0), 400, 84
    love.graphics.setColor(1, 0.98, 0.92, 0.98); love.graphics.rectangle("fill", x, y, w, h, 42)
    love.graphics.setColor(0.48, 0.78, 0.48); love.graphics.setLineWidth(4); love.graphics.rectangle("line", x, y, w, h, 42); love.graphics.setLineWidth(1)
    face(ring.p, x + 44 + math.sin(love.timer.getTime() * 22) * 2, y + h / 2, 33, false)
    love.graphics.setFont(T.fonts.b); love.graphics.setColor(T.purple); love.graphics.print(ring.p[2] .. " t'appelle !", x + 94, y + 8)
    love.graphics.setFont(T.fonts.m)
    DATA.btnPill(x + 108, y + 58, "A", 13); love.graphics.setColor(T.purple); love.graphics.print("répondre", x + 128, y + 47)
    DATA.btnPill(x + 278, y + 58, "B", 13); love.graphics.setColor(T.purple); love.graphics.print("non", x + 298, y + 47)
  end
end
