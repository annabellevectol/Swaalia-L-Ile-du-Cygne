-- Swaalia 2 : base de depart. Marcher, parler, cueillir, acheter, poser, ranger, jour et nuit, sauvegarde.
require("touches")   -- pastilles de couleur des touches
local G = love.graphics
local OBJ, CARTE = require("donnees.objets"), require("donnees.carte")
local HAB = require("donnees.habitants").habitants
local NAMES = love.filesystem.load("assets/walk_names.lua")().walk
local W, H, MYAH, MAX = 1376, 774, 60, 80            -- unites du decor ; taille de Myah ; objets au plus
local JOUR = 24 * 60                                  -- une minute du jeu = une seconde
local S = { o = {}, x = 620, y = 500, noix = 6, coq = 6, jour = 1, min = 9 * 60, sac = {}, cue = {} }
local me = { dir = "down", t = 0 }
local cam, Z = { x = 620, y = 500 }, 1.5
local menu, pose, dit, info, infoT = nil, nil, nil, nil, 0
local F = {}
local INT   -- interieur.lua

---------------------------------------------------------------- images : gardees le temps utile, jamais toutes a la fois
local cache, tick = {}, 0
local function img(p)
  tick = tick + 1
  local c = cache[p]
  if not c then
    if not love.filesystem.getInfo(p) then print("image absente", p); cache[p] = { t = tick }; return nil end
    local im = G.newImage(p, { mipmaps = p:sub(-4) == ".png" }); im:setFilter("linear", "linear")
    c = { im = im, px = im:getWidth() * im:getHeight() }; cache[p] = c
    local n = 0; for _, q in pairs(cache) do n = n + (q.px or 0) end
    while n > 24e6 do   -- environ 96 Mo en memoire : on oublie la plus ancienne
      local k, old; for a, q in pairs(cache) do if a ~= p and q.im and (not old or q.t < old) then k, old = a, q.t end end
      if not k then break end
      n = n - cache[k].px; cache[k].im:release(); cache[k] = nil
    end
  end
  c.t = tick; return c.im
end

---------------------------------------------------------------- terrain
local function dans(P, x, y)
  local r, j = false, #P
  for i = 1, #P do
    local a, b = P[i], P[j]
    if (a[2] > y) ~= (b[2] > y) and x < (b[1] - a[1]) * (y - a[2]) / (b[2] - a[2]) + a[1] then r = not r end
    j = i
  end
  return r
end
local function sol(x, y)
  return (dans(CARTE.terre, x, y) or dans(CARTE.ponton, x, y)) and not dans(CARTE.etang, x, y)
end
local function rayon(d) return math.min(d.r or 10, 70) end
local function bloque(x, y, sauf)
  for _, o in ipairs(S.o) do
    local d = OBJ[o.k]
    if o ~= sauf and not d.sol then local r = rayon(d) * .8; local a, b = (x - o.x) / (r + 6), (y - o.y + r * .3) / (r * .4 + 5); if a * a + b * b < 1 then return true end end
  end
end
local function libre(x, y) return sol(x, y) and not bloque(x, y) end

---------------------------------------------------------------- objets
local function image(o) local d = OBJ[o.k]; return d.v and d.v[(o.v or 0) % #d.v + 1] or d.im or d.image end
local function dessine(o)
  local d, p = OBJ[o.k], image(o); local im = p and img(p); if not im then return end
  local s, w = d.h / im:getHeight(), im:getWidth()
  G.draw(im, o.x, o.y, 0, o.f and -s or s, s, w * (d.cx and d.cx[(o.v or 0) % #d.cx + 1] or .5), im:getHeight())
end
local CAT = {}
for k, d in pairs(OBJ) do if not d.dedans and (d.v or d.im) and (d.g or 0) < 18 and (not d.mz or k == "m_nuage" or k == "m_fleur" or k == "m_cygne") then CAT[#CAT + 1] = k end end
table.sort(CAT, function(a, b) local x, y = OBJ[a], OBJ[b]; if (x.g or 0) ~= (y.g or 0) then return (x.g or 0) < (y.g or 0) end; return a < b end)
local function dire(t) info, infoT = t, 3 end

---------------------------------------------------------------- sauvegarde
local function ser(v)
  if type(v) == "table" then local t = {}; for k, x in pairs(v) do t[#t + 1] = "[" .. (type(k) == "number" and k or ("%q"):format(k)) .. "]=" .. ser(x) end; return "{" .. table.concat(t, ",") .. "}" end
  return type(v) == "string" and ("%q"):format(v) or tostring(v)
end
local function sauver() love.filesystem.write("ile.lua", "return " .. ser(S)) end
local function charger()
  local f = love.filesystem.getInfo("ile.lua") and love.filesystem.load("ile.lua"); local ok, t = pcall(f or error)
  if ok and type(t) == "table" then
    for k, v in pairs(t) do S[k] = v end
    for i = #S.o, 1, -1 do if not OBJ[S.o[i].k] then table.remove(S.o, i) end end
  else S.o[1] = { k = "m_chat", x = 430, y = 400, v = 0 } end   -- debut : la maison de Mistigri
end

---------------------------------------------------------------- habitants : un seul pour commencer (Mistigri)
local PNJ = { k = "chat", x = 470, y = 420, d = "f", w = 2, n = 0 }
local function majPnj(dt)
  local a = PNJ
  if dit or (a.x - S.x) ^ 2 + (a.y - S.y) ^ 2 < 38 ^ 2 then a.tx = nil; a.w = 1.5; return end   -- pres de Myah : il attend, sans gener
  if a.tx then
    local dx, dy = a.tx - a.x, a.ty - a.y; local l = math.sqrt(dx * dx + dy * dy)
    if l < 2 then a.tx = nil; a.w = 2 + love.math.random() * 4; return end
    local nx, ny = a.x + dx / l * 24 * dt, a.y + dy / l * 24 * dt
    if not libre(nx, ny) then a.tx = nil; a.w = 1; return end
    a.x, a.y = nx, ny; a.n = a.n + dt; a.d = math.abs(dx) > math.abs(dy) and "p" or dy < 0 and "d" or "f"; if a.d == "p" then a.m = dx < 0 end
  else
    a.w = a.w - dt
    if a.w < 0 then local r = love.math.random() * 6.28; local x, y = a.x + math.cos(r) * 90, a.y + math.sin(r) * 50; if libre(x, y) then a.tx, a.ty = x, y else a.w = .3 end end
  end
end
local function dessinePnj()
  local a = PNJ; local pas = a.tx and math.floor(a.n * 5) % 2 == 1
  local im = img("assets/ile/hab/" .. a.k .. "_" .. a.d .. (pas and "m" or "") .. ".png"); if not im then return end
  local s = MYAH * HAB[a.k].h / im:getHeight()
  G.draw(im, a.x, a.y, 0, (a.d == "p" and a.m) and -s or s, s, im:getWidth() / 2, im:getHeight())
end

---------------------------------------------------------------- Myah : planche 8 cases de large, cases de 192
local quads, idx = {}, {}
for i, n in ipairs(NAMES.names) do idx[n] = i - 1 end
local function dessineMyah(x, y, h)
  local im = img("assets/myah/walk.png"); if not im then return end
  local n = me.dir .. (me.marche and math.floor(me.t * 14) % NAMES.nf[me.dir] + 1 or "0"); local i = idx[n] or idx[me.dir .. "1"]
  quads[i] = quads[i] or G.newQuad(i % 8 * 192, math.floor(i / 8) * 192, 192, 192, im:getDimensions())
  local s = (h or MYAH) / 140; G.draw(im, quads[i], x or S.x, y or S.y, 0, s, s, 96, 159)
end

---------------------------------------------------------------- boutons
local function devant()
  local dx, dy = me.dir == "right" and 1 or me.dir == "left" and -1 or 0, me.dir == "down" and 1 or me.dir == "up" and -1 or 0
  return S.x + dx * 44, S.y + dy * 34
end
local function proche(r)
  local b, m; for i, o in ipairs(S.o) do local d = math.sqrt((o.x - S.x) ^ 2 + (o.y - S.y) ^ 2) - rayon(OBJ[o.k]); if d < r and (not m or d < m) then b, m = i, d end end
  return b
end
local function peutPoser() return sol(pose.x, pose.y) and not bloque(pose.x, pose.y, pose) and (S.x - pose.x) ^ 2 + ((S.y - pose.y) * 1.6) ^ 2 > 22 ^ 2 end
local function porte(o)   -- le pas de la porte, vue de face
  local d = OBJ[o.k]; if not d.mz or not d.pt or (o.v or 0) ~= 0 then return end
  local im = img(d.v[1]); return o.x + (d.pt[1] - d.cx[1]) * d.h * im:getWidth() / im:getHeight() * (o.f and -1 or 1), o.y + 6
end
local FRUIT = { coco = true, mangue = true, banane = true }
local function appui(b)
  if dit then if b == "a" then dit.i = dit.i + 1; if dit.i > #dit then dit = nil end elseif b == "b" then dit = nil end; return end
  if INT.on then return INT.appui(b) end
  if pose then
    if b == "a" then
      if not peutPoser() then return dire("Pas la place ici.") end
      if pose.neuf then S.sac[pose.k] = (S.sac[pose.k] or 1) - 1; if S.sac[pose.k] <= 0 then S.sac[pose.k] = nil end end
      pose.neuf = nil; S.o[#S.o + 1] = pose; pose = nil; sauver()
    elseif b == "x" then pose.f = not pose.f or nil
    elseif b == "y" then pose.v = ((pose.v or 0) + 1) % (OBJ[pose.k].v and #OBJ[pose.k].v or 1)
    elseif b == "b" then if not pose.neuf then S.sac[pose.k] = (S.sac[pose.k] or 0) + 1 end; pose = nil; sauver() end
    return
  end
  if menu then
    if b == "b" or b == "x" then menu = nil
    elseif b == "right" then menu = menu % #CAT + 1 elseif b == "left" then menu = (menu - 2) % #CAT + 1
    elseif b == "down" then menu = math.min(#CAT, menu + 5) elseif b == "up" then menu = math.max(1, menu - 5)
    elseif b == "r1" or b == "l1" then
      local g, p = OBJ[CAT[menu]].g, b == "r1" and 1 or -1; repeat menu = (menu - 1 + p) % #CAT + 1 until OBJ[CAT[menu]].g ~= g
      if p < 0 then g = OBJ[CAT[menu]].g; while menu > 1 and OBJ[CAT[menu - 1]].g == g do menu = menu - 1 end end
    elseif b == "a" then
      local k = CAT[menu]; local p = OBJ[k].prix or { 0, 0 }
      if #S.o >= MAX then return dire("Ton île est bien remplie !") end
      if OBJ[k].mz then for _, o in ipairs(S.o) do if o.k == "m_nuage" or o.k == "m_fleur" or o.k == "m_cygne" then return dire("Myah a déjà sa maison.") end end end
      if not S.sac[k] then
        if S.noix < p[1] or S.coq < p[2] then return dire("Il te manque des noix ou des coquillages.") end
        S.noix, S.coq, S.sac[k] = S.noix - p[1], S.coq - p[2], 1
      end
      local x, y = devant(); pose = { k = k, x = x, y = y, v = 0, neuf = true }; menu = nil; sauver()
    end
    return
  end
  if b == "x" then menu = 1
  elseif b == "a" then
    if (PNJ.x - S.x) ^ 2 + (PNJ.y - S.y) ^ 2 < 60 ^ 2 then
      local L = HAB[PNJ.k].t; dit = { i = 1, nom = HAB[PNJ.k].n, unpack(L[love.math.random(#L)]) }; PNJ.d, PNJ.m = "p", S.x < PNJ.x; return
    end
    for _, o in ipairs(S.o) do local x, y = porte(o); if x and (x - S.x) ^ 2 + (y - S.y) ^ 2 < 46 ^ 2 then INT.entrer(o.k:sub(3)); return end end
    local i = proche(26); local o = i and S.o[i]
    if o and FRUIT[o.k] then
      if o.cu == S.jour then dire("Déjà cueilli. Reviens demain !") else o.cu = S.jour; S.noix = S.noix + 1; dire("+1 noix de coco"); sauver() end
    elseif dans(CARTE.sable[1], S.x, S.y) then
      if (S.cue[S.jour] or 0) < 5 then S.cue = { [S.jour] = (S.cue[S.jour] or 0) + 1 }; S.coq = S.coq + 1; dire("+1 coquillage"); sauver() else dire("Plus de coquillages aujourd'hui.") end
    end
  elseif b == "y" then local i = proche(26); if i then pose = table.remove(S.o, i) end
  elseif b == "start" then sauver(); dire("Partie enregistrée") end
end
local TOUCHE = { z = "a", space = "a", ["return"] = "start", backspace = "b", x = "x", y = "y", up = "up", down = "down", left = "left", right = "right", q = "l1", e = "r1" }
local BOUTON = { a = "a", b = "b", x = "x", y = "y", start = "start", dpup = "up", dpdown = "down", dpleft = "left", dpright = "right", leftshoulder = "l1", rightshoulder = "r1" }
function love.keypressed(k) if TOUCHE[k] then appui(TOUCHE[k]) end end
function love.gamepadpressed(_, b) if BOUTON[b] then appui(BOUTON[b]) end end
local function direction()
  local x, y, K = 0, 0, love.keyboard.isDown
  if K("left") then x = x - 1 end; if K("right") then x = x + 1 end; if K("up") then y = y - 1 end; if K("down") then y = y + 1 end
  for _, j in ipairs(love.joystick.getJoysticks()) do if j:isGamepad() then
    if j:isGamepadDown("dpleft") then x = x - 1 end; if j:isGamepadDown("dpright") then x = x + 1 end; if j:isGamepadDown("dpup") then y = y - 1 end; if j:isGamepadDown("dpdown") then y = y + 1 end
    local a, b = j:getGamepadAxis("leftx"), j:getGamepadAxis("lefty"); if math.abs(a) > .3 then x = x + a end; if math.abs(b) > .3 then y = y + b end
  end end
  local l = math.sqrt(x * x + y * y); if l > 1 then x, y = x / l, y / l end
  return x, y
end

---------------------------------------------------------------- boucle
function love.load()
  local function ec(n) local ok, f = pcall(G.newFont, "assets/fonts/swa.ttf", n, "light"); local d = G.newFont(n); if not ok then return d end; f:setFallbacks(d); return f end
  F.s, F.m = ec(18), ec(23); charger(); cam.x, cam.y = S.x, S.y
end
function love.update(dt)
  dt = math.min(dt, .05); infoT = infoT - dt
  S.min = S.min + dt; if S.min >= JOUR then S.min = S.min - JOUR; S.jour = S.jour + 1; sauver() end
  majPnj(dt)
  local x, y = direction(); me.marche = false
  if INT.on then
    if not INT.edition() and (x ~= 0 or y ~= 0) then me.marche = true; me.t = me.t + dt; me.dir = math.abs(x) >= math.abs(y) and (x < 0 and "left" or "right") or y < 0 and "up" or "down" end
    return INT.pas(dt, x, y)
  end
  if menu or dit then x, y = 0, 0 end
  if pose then
    pose.x = math.max(0, math.min(W, pose.x + x * 130 * dt)); pose.y = math.max(0, math.min(H, pose.y + y * 130 * dt))
  elseif x ~= 0 or y ~= 0 then
    me.marche = true; me.t = me.t + dt; me.dir = math.abs(x) >= math.abs(y) and (x < 0 and "left" or "right") or y < 0 and "up" or "down"
    local nx, ny = S.x + x * 95 * dt, S.y + y * 75 * dt; local deja = bloque(S.x, S.y)   -- jamais coincee dans un objet
    local ok = function(a, b) return sol(a, b) and (deja or not bloque(a, b)) end
    if ok(nx, S.y) then S.x = nx end; if ok(S.x, ny) then S.y = ny end
  end
  local c = pose or S; local vx, vy = 320 / Z, 240 / Z
  local tx, ty = math.max(vx, math.min(W - vx, c.x)), math.max(vy, math.min(H - vy, c.y - 20)); local k = math.min(1, dt * 6)
  cam.x, cam.y = cam.x + (tx - cam.x) * k, cam.y + (ty - cam.y) * k
end
local CIEL = { { 0, "nuit" }, { 5.5, "nuit" }, { 6.5, "lever" }, { 7.5, "lever" }, { 8.5, "midi" }, { 14, "midi" }, { 15.5, "apm" }, { 17.5, "apm" }, { 18.5, "coucher" }, { 19.5, "coucher" }, { 20.5, "nuit" }, { 24, "nuit" } }
local function decor()
  local h = S.min / 60; local function un(n, a) local im = img("assets/ile/" .. n .. ".jpg"); G.setColor(1, 1, 1, a); G.draw(im, 0, 0, 0, W / im:getWidth(), H / im:getHeight()) end
  for i = 1, #CIEL - 1 do local a, b = CIEL[i], CIEL[i + 1]; if h >= a[1] and h <= b[1] then un(a[2], 1); if a[2] ~= b[2] then un(b[2], (h - a[1]) / (b[1] - a[1])) end; break end end
  G.setColor(1, 1, 1)
end
local function nuit() local h = S.min / 60; return h < 5.5 and 1 or h < 7.5 and (7.5 - h) / 2 or h > 20.5 and 1 or h > 18.5 and (h - 18.5) / 2 or 0 end
local function boite(x, y, w, h) G.setColor(1, .97, .9); G.rectangle("fill", x, y, w, h, 14); G.setColor(.79, .64, .35); G.setLineWidth(3); G.rectangle("line", x, y, w, h, 14); G.setColor(.3, .2, .15) end
function love.draw()
  if INT.on then
    INT.dessin(); if infoT > 0 then boite(130, 12, 380, 34); G.setFont(F.s); G.printf(info, 130, 18, 380, "center") end
    G.setColor(1, 1, 1); return
  end
  G.push(); G.translate(320, 240); G.scale(Z); G.translate(-cam.x, -cam.y)
  decor(); local n = nuit(); local r, g, b = 1 - .38 * n, 1 - .32 * n, 1 - .12 * n; G.setColor(r, g, b)
  local L = { { y = S.y, f = function() dessineMyah() end }, { y = PNJ.y, f = dessinePnj } }
  for _, o in ipairs(S.o) do L[#L + 1] = { y = OBJ[o.k].sol and -1 or o.y, f = function() dessine(o) end } end
  table.sort(L, function(a, c) return a.y < c.y end)
  for _, q in ipairs(L) do q.f() end
  if pose then   -- objet bien plein, un anneau vert ou rouge dit si la place est bonne
    local rr = rayon(OBJ[pose.k]) + 5; if peutPoser() then G.setColor(.3, .85, .35) else G.setColor(.95, .3, .25) end
    G.setLineWidth(3); G.ellipse("line", pose.x, pose.y - 3, rr, rr * .4); G.setColor(r, g, b); dessine(pose)
  end
  G.pop()
  G.setFont(F.s); local hud = ("Jour %d  %02d:%02d   Noix %d  Coq. %d"):format(S.jour, math.floor(S.min / 60), math.floor(S.min % 60), S.noix, S.coq); boite(8, 8, F.s:getWidth(hud) + 24, 30); G.print(hud, 20, 12)
  if menu then
    local k = CAT[menu]; local d = OBJ[k]; boite(60, 70, 520, 340); G.setFont(F.m); G.printf(d.rubrique .. " : " .. d.n, 70, 84, 500, "center")
    local im = img(image({ k = k })); if im then local s = math.min(240 / im:getWidth(), 190 / im:getHeight()); G.setColor(1, 1, 1); G.draw(im, 320, 220, 0, s, s, im:getWidth() / 2, im:getHeight() / 2) end
    G.setColor(.3, .2, .15); local p = d.prix
    G.printf(S.sac[k] and "Dans ton sac" or p and (p[1] .. " noix de coco et " .. p[2] .. (p[2] > 1 and " coquillages" or " coquillage")) or "Offert", 70, 330, 500, "center")
    G.setFont(F.s); G.printf("A : prendre   L1/R1 : rubrique   B : fermer", 66, 374, 508, "center")
  elseif dit then boite(30, 350, 580, 112); G.setFont(F.m); G.print(dit.nom, 50, 360); G.printf(dit[dit.i], 50, 390, 540)
  elseif pose then boite(60, 436, 520, 32); G.setFont(F.s); G.printf("A : poser   X : retourner   Y : autre modèle   B : ranger", 60, 442, 520, "center") end
  if infoT > 0 then boite(130, 50, 380, 34); G.setFont(F.s); G.printf(info, 130, 57, 380, "center") end
  G.setColor(1, 1, 1)
end
INT = require("interieur")({ S = S, OBJ = OBJ, img = img, dans = dans, dire = dire, sauver = sauver, myah = dessineMyah, me = me, boite = boite, F = F })
if os.getenv("SWA_TEST") then require("essai")({ S = S, INT = INT, appui = appui, me = me, OBJ = OBJ, CAT = CAT, img = img, image = image, libre = libre, pnj = PNJ, etat = function() return menu, pose, dit end, menu = function(i) menu = i end }) end
