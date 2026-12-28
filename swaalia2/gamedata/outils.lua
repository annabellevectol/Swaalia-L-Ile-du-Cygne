-- Les outils de Myah (L1, R1) : panier, filet, canne, hache, tenue de plongee. Les arbres fruitiers. Son sac (Select).
-- S.outil   S.cu6 = { j, n } cueillettes du jour   S.bo = { j, n } arbres coupes aujourd'hui   S.fr = { citron = 3 ... } fruits
-- S.pap, S.luc, S.perles, S.bois : papillons, lucioles, perles, bois   S.vu = { ["Poisson-clown"] = 2 ... } ce que Myah a deja attrape
-- Un arbre fruitier : o.pj = jour ou il est plante, o.cj = jour de la derniere cueillette.
return function(T)
  local G, S, OBJ, img, CARTE = love.graphics, T.S, T.OBJ, T.img, T.CARTE
  local O, CUE, BOIS = {}, 6, 3
  local LISTE = { "rien", "panier", "filet", "canne", "hache", "tenue" }
  local NOM = { rien = "Les mains libres", panier = "Le panier", filet = "Le filet", canne = "La canne à pêche", hache = "La hache", tenue = "La tenue de plongée" }
  local IC = { panier = "act/basket", filet = "act/net", canne = "act/fish", hache = "act/axe", tenue = "n/tenue" }
  local PLANCHE = { panier = "walkbask", filet = "walknet", canne = "walkrod", hache = "walkaxe" }
  local FR = require("donnees.maison").fruits
  local ge, sac                      -- le geste en cours { t = temps, q = quoi ... } ; le sac ouvert
  local hor = 0; local function temps() return hor end   -- l'horloge des animations
  O.temps = temps
  local function jour(k) if not S[k] or S[k].j ~= S.jour then S[k] = { j = S.jour, n = 0 } end return S[k] end
  local function plus(k, n) S[k] = (S[k] or 0) + n end
  local function vu(n) S.vu = S.vu or {}; S.vu[n] = (S.vu[n] or 0) + 1; return S.vu[n] == 1 and "  Nouveau !" or "" end   -- pour le carnet

  ---------------------------------------------------------------- arbres fruitiers
  function O.etat(o)   -- 0 pousse, 1 feuilles, 2 fleurs, 3 fruits
    if not o.pj then return 3 end
    if o.cj then local n = S.jour - o.cj; return n < 1 and 1 or n < 2 and 2 or 3 end
    local n = S.jour - o.pj; return n < 2 and 0 or n < 3 and 1 or n < 4 and 2 or 3
  end
  local function attente(o)   -- le petit mot de l'arbre
    local e = O.etat(o); local j = o.cj and 2 - (S.jour - o.cj) or 4 - (S.jour - o.pj)
    return (e == 0 and "Une petite pousse !" or e == 1 and "Il fait ses feuilles." or "Il est en fleurs !") .. " Fruits " .. (j < 2 and "demain." or "dans " .. j .. " jours.")
  end

  ---------------------------------------------------------------- papillons le jour, lucioles la nuit
  local PAP = {}; for i, p in ipairs(CARTE.papillons) do PAP[i] = { i = p.i, x = p.x, y = p.y, rx = p.rx, ry = p.ry, ph = p.ph, sp = p.sp, dir = 1, la = 1 } end
  local function papPos(a) local t = temps() * a.sp + a.ph; return a.x + math.cos(t) * a.rx + math.sin(t * 2.3) * 9, a.y + math.sin(t * 1.3) * a.ry, 24 + 7 * math.sin(temps() * 1.4 + a.ph * 2) end
  local function noir() return T.nuit() > .3 end
  local function papPres(r)
    local b, m; for _, a in ipairs(PAP) do if not a.loin then local x, y, z = papPos(a); local d = (x - S.x) ^ 2 + (y - z - S.y + 22) ^ 2; if d < r * r and (not m or d < m) then b, m = a, d end end end
    return b
  end

  ---------------------------------------------------------------- l'eau et ses poissons
  local function etang(x, y) return T.dans(CARTE.etang, x, y) end
  local function eau(x, y) return x > -60 and x < 1436 and y > 150 and y < 830 and not T.dans(CARTE.ponton, x, y) and (not T.dans(CARTE.contour, x, y) or etang(x, y)) end
  O.etang = etang
  local ESP = {   -- nom, image, largeur, images de nage
    [0] = { "Poisson-clown", "ui/items/fish", 12 }, { "Poisson-chirurgien", "ui/items/fish1", 13 }, { "Poisson jaune", "ui/items/fish2", 13 }, { "Poisson-papillon", "ui/items/fish3", 13 }, { "Poisson rose", "ui/items/fish4", 12 }, { "Poisson turquoise", "ui/items/fish5", 14 },
    clown = { "Poisson-clown", "ile/p/clown", 12, 15 }, chirurgien = { "Poisson-chirurgien", "ile/p/chirurgien", 14, 15 }, zancle = { "Zancle cornu", "ile/p/zancle", 14, 15 }, papillon = { "Poisson-papillon", "ile/p/papillon", 13, 15 }, lune = { "Poisson-lune", "ile/p/lune", 15 } }
  local TOUS = { ESP[0], ESP[1], ESP[2], ESP[3], ESP[4], ESP[5], ESP.zancle, ESP.lune }   -- un de chaque nom
  local POI = {}; for _, f in ipairs(CARTE.poissons) do POI[#POI + 1] = { e = ESP[f.n or f.k], x = f.x, y = f.y, ph = f.ph, la = 1, face = f.n and 1 or -1, eau = etang(f.x, f.y) } end
  local GROS = { { "raie", 58, 560, 786, 250, 12, .045, 0 }, { "tortue", 40, 1200, 712, 95, 16, .06, 0 }, { "raie", 34, 420, 125, 190, 8, .05, 2 } }
  local quads = {}
  local function bande(im, k, i, n) local w, h = im:getWidth() / n, im:getHeight(); local c = k .. i .. "/" .. n; quads[c] = quads[c] or G.newQuad(i * w, 0, w, h, im:getDimensions()); return quads[c], w, h end
  -- un animal de la mer : images de nage, ou son corps qui ondule de la tete vers la queue. face : 1 si l'image regarde a droite
  function O.nage(p, n, x, y, w, dir, am, ph)
    local im = img("assets/" .. p .. (n and "_n" or "") .. ".png"); if not im then return end
    if n then
      local k = math.floor(temps() * 11 + ph * 9) % 28; local q, a, b = bande(im, p, k < 15 and k or 28 - k, n); local s = w / a
      return G.draw(im, q, x, y, 0, s * dir, s, a / 2, b / 2)
    end
    local N, s = 14, w / im:getWidth()
    for i = 0, N - 1 do local q, a, b = bande(im, p, i, N); local u = 1 - i / (N - 1); G.draw(im, q, x + (-w / 2 + i * w / N) * dir, y + math.sin(-temps() * 5 + ph + u * 2.6) * am * (.15 + u * u), 0, s * dir * 1.02, s, 0, b / 2) end
  end
  local function poiPos(f) local a = temps() * .5 + f.ph; return f.x - math.cos(a) * 20, f.y + math.sin(a * 2) * 4 + math.sin(temps() * 1.6 + f.ph) * 1.2, math.sin(a) < 0 and -1 or 1 end
  function O.dessinEau(r, g, b)   -- dessines juste apres le decor : ils sont sous l'eau
    for _, q in ipairs(GROS) do local a = temps() * q[7] * 2 + q[8]; if T.visible(q[3] - math.cos(a) * q[5], q[4]) then G.setColor(r, g, b, .62); O.nage("ile/p/" .. q[1], nil, q[3] - math.cos(a) * q[5], q[4] + math.sin(a * 2) * q[6], q[2], math.sin(a) < 0 and -1 or 1, q[2] * .04, 0) end end
    for _, f in ipairs(POI) do if f.la > 0 then local x, y, d = poiPos(f); if T.visible(x, y) then G.setColor(r, g, b, .62 * f.la)
      if f.face == 1 then O.nage(f.e[2], f.e[4], x, y, f.e[3], d, f.e[3] * .05, f.ph) else O.nage(f.e[2], nil, x, y, f.e[3], -d, f.e[3] * .05, f.ph) end end end end
    G.setColor(r, g, b)
  end
  local function lancer()   -- ou tombe le bouchon : du cote ou Myah regarde d'abord
    local s = T.me.dir == "left" and -1 or 1
    for _, q in ipairs({ { 62, 6 }, { 54, 30 }, { 50, -18 }, { 40, 48 }, { 66, 56 }, { 40, -42 } }) do for _, c in ipairs({ s, -s }) do
      local x, y = S.x + q[1] * c, S.y + q[2]; if eau(x, y) and eau(x + 7, y) and eau(x - 7, y) and eau(x, y + 4) then return x, y, c end end end
  end

  ---------------------------------------------------------------- ce que l'outil peut faire ici : { texte, action }
  local function plante(f) local b, m; for _, o in ipairs(S.o) do if f(o) then local d = (o.x - S.x) ^ 2 + (o.y - S.y) ^ 2; if d < 42 ^ 2 and (not m or d < m) then b, m = o, d end end end return b end
  local FRUIT = { coco = 1, mangue = 1, banane = 1 }
  local function fleur(o) return o.k == "fleur" or o.k:find("^fl_") end
  local function vegetal(o) return FRUIT[o.k] or fleur(o) or OBJ[o.k].ar end
  local function mur(o) if OBJ[o.k].ar then return O.etat(o) == 3 end return o.cu ~= S.jour and jour("cu6").n < CUE end
  local function arbre(o) return OBJ[o.k].t == "a" or OBJ[o.k].ar and O.etat(o) > 0 end
  local function regarde(x) if math.abs(x - S.x) > 3 then T.me.dir = x < S.x and "left" or "right" end return x < S.x and -1 or 1 end
  local function cueillir(o) ge = { t = 0, q = "cueille", o = o, c = regarde(o.x) } end
  function O.cible()
    local u = S.outil or "rien"
    if u == "filet" then local a = papPres(62); if a then return "attraper", function() local x = papPos(a); ge = { t = 0, q = "filet", a = a, c = regarde(x) } end end
    elseif u == "canne" then local x, y, c = lancer(); if x then return "pêcher", function() T.me.dir = c < 0 and "left" or "right"; ge = { t = 0, q = "peche", e = "lance", x = x, y = y, c = c } end end
    elseif u == "hache" then
      local o = plante(arbre); if o and o.bo ~= S.jour and jour("bo").n < BOIS then return "couper du bois", function() ge = { t = 0, q = "bois", o = o, c = regarde(o.x), k = 0 } end end
    elseif u == "tenue" then local x, y = lancer(); if x and not etang(x, y) then return "plonger", function() T.plonge() end end
    else local o = plante(function(o) return vegetal(o) and mur(o) end); if o then return "cueillir", function() cueillir(o) end end end
  end
  local AIDE = { filet = "Approche-toi d'un papillon.", canne = "Approche-toi de l'eau.", hache = "Approche-toi d'un arbre.", tenue = "Va au bord de la mer !" }
  function O.appui()   -- vrai si l'outil sert
    local _, f = O.cible(); if f then f(); return true end
  end
  function O.sinon()   -- rien d'autre a faire ici : un petit mot
    local u = S.outil or "rien"
    if u == "tenue" then local x, y = lancer(); if x and etang(x, y) then T.dire("Pas dans l'étang. Va dans la mer !"); return true end end
    if u == "hache" then local o = plante(arbre); if o then T.dire(o.bo == S.jour and "Cet arbre se repose. Reviens demain !" or "Assez de bois pour aujourd'hui !"); return true end end
    if u == "rien" or u == "panier" then
      local o = plante(vegetal); if o then T.dire(OBJ[o.k].ar and attente(o) or o.cu == S.jour and "Déjà cueilli. Reviens demain !" or "Ton panier est plein. À demain !"); return true end
    end
  end
  function O.mot() local u = S.outil or "rien"; if AIDE[u] then T.dire(u == "filet" and noir() and "Approche-toi d'une luciole." or AIDE[u]) end end
  local nomT = 0
  function O.change(d)
    local n = 1; for i, k in ipairs(LISTE) do if k == (S.outil or "rien") then n = i end end
    S.outil = LISTE[(n - 1 + d) % #LISTE + 1]; nomT = 1.8
  end

  ---------------------------------------------------------------- les gestes
  function O.geste() return ge end
  function O.annule() if ge and ge.q == "peche" and (ge.e == "attend" or ge.e == "mord") then ge = nil end end
  local function prise(f) T.dire(f); T.sauver() end
  function O.mord() return ge and ge.e == "mord" end
  function O.tire()   -- A pendant la peche
    if not ge or ge.q ~= "peche" then return end
    if ge.e == "mord" then ge.e, ge.t = "ramene", 0
    elseif ge.e == "attend" then ge = nil; T.dire("Attends que le bouchon plonge !") end
  end
  function O.maj(dt)
    hor = hor + dt; nomT = nomT - dt
    for _, L in ipairs({ PAP, POI }) do for _, a in ipairs(L) do if a.loin then a.la = 0; a.loin = a.loin - dt; if a.loin <= 0 then a.loin = nil end elseif a.la < 1 then a.la = math.min(1, a.la + dt * .7) end end end
    if not ge then return end
    ge.t = ge.t + dt; local t, q = ge.t, ge.q
    if q == "cueille" then
      if t > .5 and not ge.ok then
        ge.ok = true; local o = ge.o; local a = OBJ[o.k].ar
        if a then o.cj = S.jour; S.fr = S.fr or {}; S.fr[a] = (S.fr[a] or 0) + 3; prise("+ [" .. a .. "]3")
        else
          o.cu = S.jour; local c = jour("cu6"); c.n = c.n + 1
          if FRUIT[o.k] then S.noix = S.noix + 1; prise("+ [noix]1") else plus("fleurs", 1); local n = T.fleur(o); prise("+ [fleur]1" .. (n and "  " .. n .. vu(n) or "")) end
        end
      end
      if t > 1 then ge = nil end
    elseif q == "filet" then
      if t > .42 and not ge.ok then
        ge.ok = true; local a = ge.a; a.loin = 40
        if noir() then plus("luc", 1); prise("+ [luc]1" .. vu("Luciole")) else plus("pap", 1); local n = CARTE.papillons_noms[a.i % 4 + 1]; prise("+ [pap]1  " .. n:sub(1, 1):upper() .. n:sub(2) .. vu(n)) end
      end
      if t > 1.3 then ge = nil end
    elseif q == "bois" then
      if ge.k < 3 and t > ge.k * .7 + .44 then ge.k = ge.k + 1; ge.tr = t end
      if t > 2.2 and not ge.ok then ge.ok = true; ge.o.bo = S.jour; local c = jour("bo"); c.n = c.n + 1; plus("bois", 1); prise("+ [bois]1") end
      if t > 3.8 then ge = nil; T.me.dir = "down" end
    elseif q == "peche" then
      if ge.e == "lance" and t > .7 then ge.e, ge.t, ge.att = "attend", 0, 2 + love.math.random() * 3
      elseif ge.e == "attend" and t > ge.att then ge.e, ge.t = "mord", 0
      elseif ge.e == "mord" and t > 3 then ge.e, ge.t, ge.att = "attend", 0, 2 + love.math.random() * 2   -- trop tard : il reviendra
      elseif ge.e == "ramene" and t > .7 then
        ge.e, ge.t = "pris", 0; local b, m
        for _, f in ipairs(POI) do if not f.loin and f.eau == etang(ge.x, ge.y) then local d = (f.x - ge.x) ^ 2 + (f.y - ge.y) ^ 2; if not m or d < m then b, m = f, d end end end
        ge.f = b and b.e or ESP[love.math.random(0, 5)]; ge.face = b and b.face or -1; if b then b.loin = 40 end
        if love.math.random() < .35 then local L = {}; for _, e in ipairs(TOUS) do if not (S.vu and S.vu[e[1]]) then L[#L + 1] = e end end   -- une chance d'avoir un poisson encore jamais vu
          if #L > 0 then ge.f = L[love.math.random(#L)]; ge.face = ge.f[2]:find("ile/p") and 1 or -1 end end
        plus("poi", 1); prise("+ [poi]1  " .. ge.f[1] .. vu(ge.f[1]))
      elseif ge.e == "pris" and t > 1.9 then ge = nil end
    end
  end
  function O.tremble(o) return ge and ge.o == o and ge.tr and ge.t - ge.tr < .5 and math.sin((ge.t - ge.tr) * 40) * .03 * (1 - (ge.t - ge.tr) * 2) or 0 end
  function O.sprite()   -- la planche, l'image, et -1 si elle est retournee
    if not ge then local p = PLANCHE[S.outil]; return p end
    local t = ge.t
    if ge.q == "cueille" then return "walkbask", t < .18 and "crouch" or t < .75 and "crouchidle" or t < .9 and "crouch" or "idle", ge.c
    elseif ge.q == "filet" then return "walknet", t < .3 and "ready" or t < .55 and "swing" or "victory", ge.c
    elseif ge.q == "bois" then
      if t < 2.2 then return "walkaxe", "chop" .. math.floor(t % .7 / .7 * 8) + 1, ge.c end
      return "walkaxe", "log" .. math.min(8, math.floor((t - 2.2) * 6) + 1), 1
    end
    local e = ge.e
    return "walkrod", e == "lance" and (t < .35 and "cast3" or "cast2") or e == "attend" and "cast1" or e == "mord" and "reel1" or e == "ramene" and (t % .3 < .15 and "reel2" or "reel3") or (t < .2 and "caught2" or "caught3"), ge.c
  end
  local BOUT = { cast1 = { 67, -80 }, cast2 = { 63, -89 }, cast3 = { 76, -110 }, reel1 = { 65, -121 }, reel2 = { 96, -68 }, reel3 = { 94, -56 } }   -- le bout de la canne, dans la planche
  function O.dessinGeste()   -- le fil, le bouchon et le poisson : juste apres Myah
    if not ge or ge.q ~= "peche" then return end
    local r, g, b = G.getColor(); local k, t = 60 / 140, ge.t; local _, n = O.sprite(); local p = BOUT[n]
    if p then
      local x0, y0, x, y = S.x + p[1] * k * ge.c, S.y + p[2] * k, ge.x, ge.y
      if ge.e == "lance" then local u = math.min(1, math.max(0, t - .2) / .45); x, y = x0 + (x - x0) * u, y0 + (y - y0) * u - math.sin(u * math.pi) * 26
      elseif ge.e == "ramene" then local u = math.min(1, t / .7); x, y = x + (S.x + 30 * ge.c - x) * u * .6, y + math.sin(t * 30) * 1.5 end
      local pl = ge.e == "mord" and 3.5 + math.sin(t * 16) * 1.5 or ge.e == "attend" and math.sin(t * 2.4) * .8 or 0
      G.setColor(.95, .97, 1, .85); G.setLineWidth(.8); local c = love.math.newBezierCurve(x0, y0, (x0 + x) / 2, math.max(y0, (y0 + y) / 2 + 10), x, y - 4 + pl); G.line(c:render(3)); c:release()
      if ge.e ~= "lance" then for i = 0, 1 do local u = (t * (ge.e == "attend" and .5 or 1.3) + i / 2) % 1; G.setColor(1, 1, 1, (1 - u) * .7); G.setLineWidth(1); G.ellipse("line", x, y + 1, 4 + u * 12, 1.6 + u * 4.5) end end
      if ge.e ~= "ramene" then G.setColor(1, 1, 1); G.circle("fill", x, y - 1 + pl * .7, 3.2); G.setColor(.88, .25, .22); G.arc("fill", x, y - 1 + pl * .7, 3.2, math.pi, 2 * math.pi) end
      if ge.e == "mord" then local h = math.abs(math.sin(t * 6)) * 4; G.setColor(1, 1, 1); G.circle("fill", x, y - 24 - h, 9); G.setColor(.88, .25, .22); G.setLineWidth(3); G.line(x, y - 29 - h, x, y - 23 - h); G.circle("fill", x, y - 19 - h, 1.6) end
    elseif ge.e == "pris" and ge.f then
      local h = math.min(1, t / .3); G.setColor(1, 1, 1); O.nage(ge.f[2], nil, S.x, S.y - 58 - h * 18, 26, ge.face, 1, 0)
    end
    G.setColor(r, g, b)
  end
  function O.dessins(L)   -- papillons et lucioles, dans l'ordre des objets
    local n = T.nuit(); local j = 1 - math.min(1, n * 1.6)
    for _, a in ipairs(PAP) do if a.la > 0 then
      local x, y, z = papPos(a); if ge and ge.a == a then local u = math.min(1, ge.t / .42); x, y, z = x + (S.x + 42 * ge.c - x) * u, y + (S.y - y) * u, z + (22 - z) * u end
      if T.visible(x, y) then L[#L + 1] = { y = y + 12, f = function()
        local r, g, b = G.getColor(); local t = temps() * a.sp + a.ph; local vx = -math.sin(t) * a.rx + math.cos(t * 2.3) * 20.7; if math.abs(vx) > 14 then a.dir = vx < 0 and -1 or 1 end
        if j > .05 then
          local p = "assets/ile/p/pap" .. a.i % 4 .. ".png"; local im = img(p); if im then
            local k = math.floor(temps() * 16 + a.ph * 7) % 58; local q, w, h = bande(im, p, k < 30 and k or 58 - k, 30); G.setColor(0, 0, 0, .14 * j * a.la); G.ellipse("fill", x, y, 3.6, 1.4)
            G.setColor(r, g, b, j * a.la); G.draw(im, q, x, y - z, 0, 13 / h * a.dir, 13 / h, w / 2, h / 2) end
        end
        if n > .05 then local q = math.min(1, n * (.55 + .45 * math.max(0, math.sin(temps() * 2.6 + a.ph * 3)))) * a.la; for i = 1, 4 do G.setColor(1, .95, .55, q * (i == 4 and .95 or .16)); G.circle("fill", x, y - z, i == 4 and 1.8 or 11 - i * 2.6) end end
        G.setColor(r, g, b)
      end } end end end
  end

  ---------------------------------------------------------------- l'outil en main, en bas a droite
  function O.hud(F, boite, largeur, sansMot)
    local u = S.outil or "rien"; G.setColor(1, 1, 1); local r = img("assets/ile/act/rond.png"); if r then G.draw(r, 560, 376, 0, .68, .68) end
    local im = IC[u] and img("assets/ile/" .. IC[u] .. ".png"); if im then local s = 46 / im:getWidth(); G.draw(im, 594, 410, 0, s, s, im:getWidth() / 2, im:getHeight() / 2) end
    boite(560, 444, 68, 26); G.setFont(F.s); G.printf("L1/R1", 554, 447, 80, "center")
    local sa = img("assets/ui/sac.png"); if sa then G.setColor(1, 1, 1); local s = 50 / sa:getHeight(); G.draw(sa, 53, 392, 0, s, s, sa:getWidth() / 2, 0) end; boite(12, 444, 82, 26); G.printf("SELECT", 12, 447, 82, "center")
    local s = nomT > 0 and NOM[u] or nil
    if ge and ge.q == "peche" then s = ge.e == "mord" and "A : tirer !" or ge.e == "attend" and "B : arrêter" or nil
    elseif ge then s = nil
    elseif T.autre and s == nil then local c = O.cible(); s = c and "A : " .. c or T.autre() end
    if sansMot then s = nil end
    if s then local w = largeur(s) + 32; boite(320 - w / 2, 436, w, 32); G.setFont(F.s); G.printf(s, 320 - w / 2, 442, w, "center") end
  end

  ---------------------------------------------------------------- le sac de Myah
  local SAC = { { "noix", "noix" }, { "coq", "coq" }, { "fleurs", "fleur" }, { "poi", "poi" }, { "pap", "pap" }, { "luc", "luc" }, { "perles", "perle" }, { "bois", "bois" } }
  function O.sac(v) if v ~= nil then sac = v or nil end return sac end
  function O.dessinSac(boite, F, icone)
    local L = {}; for _, q in ipairs(SAC) do if (S[q[1]] or 0) > 0 then L[#L + 1] = { q[2], S[q[1]] } end end
    for _, k in ipairs({ "citron", "goyave", "papaye", "carambole", "pain", "cacao" }) do local n = S.fr and S.fr[k] or 0; if n > 0 then L[#L + 1] = { k, n } end end
    boite(60, 60, 520, 370); G.setFont(F.m); G.printf("Ton sac", 60, 70, 520, "center")
    if #L == 0 then G.printf("Il est vide pour l'instant.", 60, 190, 520, "center") end
    for i, q in ipairs(L) do local x, y = 112 + (i - 1) % 5 * 102, 140 + math.floor((i - 1) / 5) * 62
      local im = icone(q[1]); G.setColor(1, 1, 1); local s = 48 / math.max(im:getDimensions()); G.draw(im, x - 16, y, 0, s, s, im:getWidth() / 2, im:getHeight() / 2); G.setColor(.3, .2, .15); G.print(tostring(q[2]), x + 18, y - 18) end
    G.setFont(F.s)
    for i = 0, 1 do local x = 90 + i * 240; G.setColor(1, 1, 1); G.rectangle("fill", x, 304, 220, 82, 16); G.setColor(.79, .64, .35); G.setLineWidth(2); G.rectangle("line", x, 304, 220, 82, 16) end
    T.telephone(372, 345, 62); G.setColor(.85, .55, .45); G.rectangle("fill", 112, 318, 44, 56, 6); G.setColor(1, .97, .9); G.rectangle("fill", 120, 328, 30, 14, 3); G.setColor(.6, .35, .3); G.rectangle("fill", 112, 318, 6, 56, 3)
    G.setColor(.3, .2, .15); G.print("X : carnet", 172, 334); G.print("Y : téléphone", 400, 334); G.printf("B : fermer", 60, 398, 520, "center")
  end
  return O
end
