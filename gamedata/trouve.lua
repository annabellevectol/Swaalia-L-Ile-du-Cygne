-- La boutique de Monsieur Trouvetout : son etal, son grand catalogue a pages
-- (croix, A acheter, L1 / R1 collection, B fermer), et ses colis : commandes
-- le jour meme, recuperes le lendemain matin au comptoir de Maimai.
return function(G)
  local DATA, img, fonts = G.DATA, G.img, G.fonts
  local lg = love.graphics
  local D = "assets/trouve/"
  local PUR, MAU, OR = { .29, .16, .48 }, { .48, .35, .56 }, { .98, .62, .2 }
  local STY = { { nil, "Ce soir" }, { 0, "Bambou" }, { 1, "Bois flotté" }, { 2, "Bois sombre" } }
  local PN = { litd = "Grand lit", lits = "Lit superposé", chev = "Table de nuit", canap = "Canapé", table = "Table", tb = "Table basse", cuis = "Cuisinière", plan = "Évier", range = "Buffet", frigo = "Frigo", lav = "Lavabo", wc = "Toilettes", dch = "Douche", lp = "Petite lampe", lad = "Grande lampe", app = "Applique", sus = "Suspension" }
  local PX = { app = { 1, 1 }, lp = { 1, 2 }, lad = { 2, 2 }, sus = { 2, 3 }, chev = { 2, 2 }, tb = { 2, 3 }, wc = { 2, 4 }, range = { 3, 4 }, table = { 3, 5 }, plan = { 4, 4 }, lav = { 4, 5 }, frigo = { 4, 6 }, cuis = { 5, 6 }, canap = { 5, 7 }, dch = { 6, 7 }, lits = { 6, 8 }, litd = { 7, 9 } }
  local TY = { lp = "lampe", lad = "lampe", app = "lampe", sus = "lampe", litd = "lit", lits = "lit", tb = "table" }
  local v, co, ban
  local function st()   -- commandes et colis, gardes dans la sauvegarde
    local S = G.S(); if not S then return nil end
    if type(S.trouve) ~= "table" then S.trouve = {} end
    local t = S.trouve; t.orders = t.orders or {}; t.parcels = t.parcels or {}
    return t, S
  end
  local function fam(m) return m:match("^(%a-)I%d$") end
  local function wait(m)
    local t = st(); if not t then return false end
    for _, o in ipairs(t.orders) do if o.m == m then return true end end
    for _, o in ipairs(t.parcels) do if o == m then return true end end
    return false
  end
  local function all()
    local seen, L = {}, {}; local own = (DATA.decoState() or { own = {} }).own
    for _, q in ipairs(DATA.decoSLOTS) do for _, m in ipairs(q[8]) do local f = fam(m)
      if f and PX[f] and not seen[m] then seen[m] = true; local s = tonumber(m:sub(-1)); L[#L + 1] = { m = m, f = f, s = s, n = PN[f], co = PX[f][1] + (s == 2 and 1 or 0), sh = PX[f][2], own = own[m], wait = wait(m) } end end end
    return L
  end
  local function build()
    local s, A = STY[v.sty][1], all(); local L = {}; v.nb = 0
    if s then for _, c in ipairs(A) do if c.s == s then L[#L + 1] = c; if c.own then v.nb = v.nb + 1 end end end
    else   -- les trouvailles du soir : au hasard, jamais deux fois le meme type d'objet
      local dn, vu, R = (G.S() or {}).telDay or 0, {}, {}
      local function ty(c) return TY[c.f] or c.f end
      for _, c in ipairs(A) do if c.wait then vu[ty(c)] = true; L[#L + 1] = c
        elseif not c.own then local x = dn * 7919; for i = 1, #c.m do x = (x * 31 + c.m:byte(i)) % 100003 end; c.r = (x * 48271 + 11) % 99991; R[#R + 1] = c end end
      table.sort(R, function(a, b) return a.r < b.r end)
      for _, c in ipairs(R) do if #L < 8 and not vu[ty(c)] then vu[ty(c)] = true; L[#L + 1] = c end end
    end
    v.L = L; v.sel = math.max(1, math.min(v.sel, #L))
  end
  local function pic(p, x, y, w, h, a)
    local im = img(p); if not im then return end
    local s = math.min(w / im:getWidth(), h / im:getHeight()); lg.setColor(1, 1, 1, a or 1)
    lg.draw(im, x + w / 2, y + h / 2, 0, s, s, im:getWidth() / 2, im:getHeight() / 2); lg.setColor(1, 1, 1)
  end
  local function box(x, y, w, h, r) lg.setColor(1, .98, .93, .97); lg.rectangle("fill", x, y, w, h, r or 14); lg.setColor(.79, .64, .35); lg.setLineWidth(2); lg.rectangle("line", x, y, w, h, r or 14); lg.setLineWidth(1) end
  local function price(c, x, y, w)
    local f = fonts.s; lg.setFont(f); local a, b = tostring(c.co), tostring(c.sh); local tw = 22 + f:getWidth(a) + 8 + 22 + f:getWidth(b) + 4; local x0 = x + (w - tw) / 2
    pic(G.ICON.coconut, x0, y, 20, 20); lg.setColor(PUR); lg.print(a, x0 + 22, y); x0 = x0 + 30 + f:getWidth(a)
    pic(G.ICON.shell, x0, y, 20, 20); lg.setColor(PUR); lg.print(b, x0 + 22, y)
  end
  local function fit(t, x, y, w)   -- un nom, jamais plus large que sa case
    lg.setFont(fonts.s); local k = math.min(1, (w - 6) / fonts.s:getWidth(t)); lg.print(t, x + (w - fonts.s:getWidth(t) * k) / 2, y, 0, k, k)
  end

  function DATA.trouveOpen(from) if not DATA.decoState() then return end; v = { stage = from and 1 or 0, sty = 1, sel = 1, from = from }; build(); G.setScene("trouve"); G.tone(2) end
  function DATA.colisN() local t = st(); return t and #t.parcels or 0 end
  function DATA.colisOpen() if DATA.colisN() < 1 then G.back(); return end; co = { t = 0 }; G.setScene("colis"); G.tone(2) end

  function DATA.colisTick(dt)   -- le matin, le bateau depose les colis chez Maimai
    if ban then ban = ban - dt; if ban <= 0 then ban = nil end end
    local t, S = st(); if not t or #t.orders == 0 or DATA.clock >= 420 or DATA.party then return end
    local sc = G.scene(); if sc ~= "world" and sc ~= "inside" then return end
    local L, d, n = {}, S.telDay or 0, 0
    for _, o in ipairs(t.orders) do if o.d ~= d then t.parcels[#t.parcels + 1] = o.m; n = n + 1 else L[#L + 1] = o end end
    if n > 0 then t.orders = L; ban = 9; G.save(); G.tone(4) end
  end
  function DATA.colisBanner()
    local sc = G.scene(); if not ban or DATA.telRinging() or (sc ~= "world" and sc ~= "inside") then return end
    local n = DATA.colisN(); if n < 1 then ban = nil; return end
    box(90, 104, 460, 76, 34); pic(D .. "colis.png", 108, 112, 66, 60)
    lg.setColor(PUR); lg.setFont(fonts.m); lg.print(n > 1 and "Tes " .. n .. " colis sont arrivés !" or "Ton colis est arrivé !", 188, 114)
    lg.setFont(fonts.s); lg.print("Récupère-" .. (n > 1 and "les" or "le") .. " au comptoir de Maïmaï.", 188, 144)
  end

  local function close() local f = v and v.from; v = nil; if f == "deco" then G.setScene("deco") else G.back() end; G.tone(1) end
  local function buy()
    local c = v.L[v.sel]; if not c then return end
    local t, S = st()
    if c.own then v.note = "Tu l'as déjà, il est dans ta déco !"; G.tone(1); return end
    if c.wait then v.note = "Il est déjà commandé !"; G.tone(1); return end
    if t.day ~= (S.telDay or 0) then t.day = S.telDay or 0; t.n = 0 end
    if (t.n or 0) >= 3 then v.note = "Déjà 3 achats aujourd'hui. Reviens demain !"; G.tone(1); return end
    if G.inv("coconut") < c.co or G.inv("shell") < c.sh then v.note = "Il te manque des noix de coco ou des coquillages."; G.tone(1); return end
    if not v.ask then v.ask = love.timer.getTime(); v.note = nil; G.tone(2); return end
    if love.timer.getTime() - v.ask < .35 then return end
    v.ask = nil; S.inv.coconut = G.inv("coconut") - c.co; S.inv.shell = G.inv("shell") - c.sh
    t.n = (t.n or 0) + 1; t.orders[#t.orders + 1] = { m = c.m, d = S.telDay or 0 }; c.wait = true
    v.note = "C'est noté ! À récupérer demain matin chez Maïmaï."; G.save(); G.tone(4)
  end
  function DATA.trouvePress(b)
    if G.scene() == "colis" then
      if not co then G.back(); return end
      local t = st()
      if b == "a" or b == "b" or b == "start" then
        if not co.m then
          if b ~= "a" then co = nil; DATA.JO.etal("livres"); return end
          co.m = table.remove(t.parcels, 1); co.t0 = love.timer.getTime(); if co.m then DATA.decoState().own[co.m] = true end; G.save(); G.tone(4)
        elseif love.timer.getTime() - co.t0 > .5 then if #t.parcels > 0 then co = { t = 0 }; G.tone(2) else co = nil; DATA.JO.etal("livres") end end
      end
      return
    end
    if not v then G.back(); return end
    if v.stage == 0 then if b == "a" then v.stage = 1; G.tone(2) elseif b == "b" or b == "start" then close() end; return end
    if v.ask then if b == "a" then buy() elseif b == "b" then v.ask = nil; G.tone(1) end; return end
    if b == "a" then buy(); return elseif b == "b" or b == "start" then close(); return end
    v.note = nil
    if b == "leftshoulder" or b == "rightshoulder" then v.sty = (v.sty - 1 + (b == "leftshoulder" and -1 or 1)) % #STY + 1; v.sel = 1; build(); G.tone(1); return end
    local n = #v.L; if n == 0 then return end
    local i = v.sel - 1; local col, row, pg = i % 2, math.floor(i / 2) % 2, math.floor(i / 4)
    if b == "dpright" then if col == 0 and i + 1 < n then i = i + 1 elseif (pg + 1) * 4 < n then i = (pg + 1) * 4 + row * 2 end
    elseif b == "dpleft" then if col == 1 then i = i - 1 elseif pg > 0 then i = (pg - 1) * 4 + row * 2 + 1 end
    elseif b == "dpdown" and row == 0 then i = i + 2 elseif b == "dpup" and row == 1 then i = i - 2 end
    v.sel = math.min(n, i + 1); G.tone(1)
  end

  local function card(c, x, y, on)
    lg.setColor(1, .99, .96); lg.rectangle("fill", x, y, 114, 153, 12)
    if on then lg.setColor(OR); lg.setLineWidth(5) else lg.setColor(.9, .82, .7); lg.setLineWidth(1.5) end
    lg.rectangle("line", x, y, 114, 153, 12); lg.setLineWidth(1)
    pic("assets/deco/m/" .. c.m .. ".png", x + 8, y + 7, 98, 94, (c.wait or c.own) and .45 or 1)
    if c.wait then pic(D .. "colis.png", x + 27, y + 28, 60, 54) end
    lg.setColor(MAU); fit(c.n, x, y + 103, 114)
    if c.own then lg.setColor(.25, .58, .32); fit("À toi !", x, y + 127, 114) elseif c.wait then lg.setColor(MAU); fit("demain", x, y + 127, 114) else price(c, x, y + 128, 114) end
  end
  local function book()
    local bg = img(D .. "livre.jpg"); lg.setColor(1, 1, 1); if bg then lg.draw(bg, 0, 0) end
    local pages = 1 + math.ceil(#v.L / 4); local ns = math.ceil(pages / 2); local sp = math.floor((1 + math.floor((v.sel - 1) / 4)) / 2); if #v.L == 0 then sp = 0 end
    for side = 0, 1 do
      local p, x0 = sp * 2 + side, side == 0 and 72 or 334
      if p == 0 then
        lg.setFont(fonts.b); lg.setColor(PUR); lg.printf(STY[v.sty][2], x0, 92, 233, "center")
        local s = STY[v.sty][1]
        if s then pic(D .. "style_" .. s .. ".jpg", x0 + 4, 136, 225, 140); lg.setFont(fonts.s); lg.setColor(MAU); lg.printf(v.nb == #v.L and "Tout est à toi, bravo !" or v.nb .. " sur " .. #v.L .. " à toi", x0, 288, 233, "center")
        else pic("assets/tel/trouvetout.png", x0 + 46, 140, 140, 140); lg.setFont(fonts.s); lg.setColor(MAU); lg.printf(#v.L == 0 and "Tu as déjà tout !" or "Mes trouvailles du jour", x0, 292, 233, "center") end
      else for k = 1, 4 do local i = (p - 1) * 4 + k; local c = v.L[i]; if c then card(c, x0 + ((k - 1) % 2) * 119, 74 + math.floor((k - 1) / 2) * 159, i == v.sel) end end end
    end
    box(8, 4, 624, 36); for _, q in ipairs({ { "L1", 16 }, { "R1", 584 } }) do lg.setColor(.54, .36, .77); lg.rectangle("fill", q[2], 9, 40, 26, 13); lg.setFont(fonts.s); lg.setColor(1, 1, 1); lg.printf(q[1], q[2], 11, 40, "center") end
    lg.setFont(fonts.m); lg.setColor(PUR); lg.printf(STY[v.sty][2] .. "   " .. (sp + 1) .. " / " .. ns, 60, 9, 520, "center")
    box(8, 404, 624, 34); lg.setFont(fonts.s); lg.setColor(PUR); lg.printf(v.note or "3 achats par jour. Tu les recevras demain matin !", 14, 410, 612, "center")
    box(8, 442, 624, 34)
    pic(G.ICON.coconut, 22, 447, 24, 24); pic(G.ICON.shell, 96, 447, 24, 24); lg.setFont(fonts.s); lg.setColor(PUR); lg.print(G.inv("coconut"), 50, 448); lg.print(G.inv("shell"), 124, 448)
    DATA.btnPill(330, 459, "A", 12); lg.setFont(fonts.s); lg.setColor(PUR); lg.print("acheter", 350, 448); DATA.btnPill(490, 459, "B", 12); lg.setFont(fonts.s); lg.setColor(PUR); lg.print("fermer", 510, 448)
    if v.ask then
      local c = v.L[v.sel]; lg.setColor(.15, .1, .2, .6); lg.rectangle("fill", 0, 0, 640, 480); box(150, 50, 340, 376, 22)
      pic("assets/deco/m/" .. c.m .. ".png", 200, 64, 240, 146); lg.setFont(fonts.b); lg.setColor(PUR); lg.printf(c.n, 150, 216, 340, "center"); lg.setFont(fonts.m); lg.printf("Tu veux l'acheter ?", 150, 248, 340, "center"); price(c, 150, 282, 340)
      lg.setColor(.29, .6, .33); lg.rectangle("fill", 172, 312, 296, 46, 23); lg.setColor(.9, .85, .99); lg.rectangle("fill", 172, 366, 296, 46, 23)
      DATA.btnPill(200, 335, "A", 13); DATA.btnPill(200, 389, "B", 13); lg.setFont(fonts.m); lg.setColor(1, 1, 1); lg.printf("Oui, j'achète", 200, 322, 268, "center"); lg.setColor(PUR); lg.printf("Non merci", 200, 376, 268, "center")
    end
  end
  function DATA.trouveDraw()
    if G.scene() == "colis" then
      lg.setColor(.2, .13, .25); lg.rectangle("fill", 0, 0, 640, 480); if not co then return end
      local T = love.timer.getTime(); local n = DATA.colisN()
      if not co.m then
        lg.push(); lg.translate(320, 210); lg.rotate(math.sin(T * 5) * .06); pic(D .. "colis_ferme.png", -150, -115, 300, 230); lg.pop()
        lg.setFont(fonts.b); lg.setColor(1, 1, 1); lg.printf(n > 1 and n .. " colis à ouvrir !" or "Un colis pour toi !", 0, 40, 640, "center"); DATA.btnPill(262, 400, "A", 16); lg.setFont(fonts.m); lg.setColor(1, 1, 1); lg.print("ouvrir", 288, 388)
      else
        local k = math.min(1, (T - co.t0) * 2.5); k = k < 1 and k * (1.6 - .6 * k) or 1
        for i = 1, 14 do local a = i * 2.4 + T * .3; local r = (120 + (i * 37) % 70) * k; lg.setColor(1, .85, .35, .8); lg.circle("fill", 320 + math.cos(a) * r, 200 + math.sin(a) * r * .8, 3 + i % 3) end
        lg.setColor(1, .95, .8, .22); lg.circle("fill", 320, 200, 130 * k); pic("assets/deco/m/" .. co.m .. ".png", 320 - 120 * k, 200 - 110 * k, 240 * k, 220 * k)
        lg.setFont(fonts.b); lg.setColor(1, 1, 1); lg.printf((PN[fam(co.m) or ""] or "Un meuble") .. " !", 0, 326, 640, "center"); lg.setFont(fonts.m); lg.printf("Va le placer dans « Décorer la maison ».", 0, 362, 640, "center")
        DATA.btnPill(270, 424, "A", 16); lg.setFont(fonts.m); lg.setColor(1, 1, 1); lg.print("super !", 296, 412)
      end
      return
    end
    if not v then return end
    if v.stage == 1 then book(); lg.setColor(1, 1, 1); return end
    local bg = img(D .. "etal.jpg"); lg.setColor(1, 1, 1); if bg then lg.draw(bg, 0, 0) end
    pic("assets/tel/trouvetout.png", 494, 330, 96, 96)
    box(100, 8, 440, 40); lg.setFont(fonts.s); lg.setColor(PUR); lg.printf("Hou hou ! Ouvre mon grand catalogue !", 104, 17, 432, "center")
    box(170, 434, 300, 38); DATA.btnPill(204, 453, "A", 13); DATA.btnPill(348, 453, "B", 13); lg.setFont(fonts.s); lg.setColor(PUR); lg.print("ouvrir", 224, 442); lg.print("fermer", 368, 442); lg.setColor(1, 1, 1)
  end
end
