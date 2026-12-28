-- Les jouets de la chambre de Myah (fabriques a l'atelier, a l'etage) :
-- la bibliotheque (contes a lire, achetes au comptoir de Maimai), la maison
-- de poupees et le theatre de marionnettes. Portes de la version web.
return function(G)
local DATA, img, fonts = G.DATA, G.img, G.fonts
local lg = love.graphics
local JO = {}
DATA.JO = JO
local W, H = 640, 480
local PUR, CREAM = { 0.29, 0.16, 0.48 }, { 1, 0.97, 0.9 }
local g
local function sin(x) return math.sin(x) end
local function clamp(v, a, b) return math.max(a, math.min(b, v)) end
local function finish() g = nil; G.setScene("inside") end
local function panel(x, y, w, h, r) lg.setColor(1, 0.97, 0.9, 0.97); lg.rectangle("fill", x, y, w, h, r or 14); lg.setColor(0.6, 0.45, 0.75); lg.setLineWidth(3); lg.rectangle("line", x, y, w, h, r or 14); lg.setLineWidth(1) end
local function foot(t) panel(14, 443, 612, 32, 14); lg.setFont(fonts.s); lg.setColor(PUR); lg.printf(t, 14, 449, 612, "center") end
local function title(t) panel(96, 6, 448, 36, 14); lg.setFont(fonts.m); lg.setColor(PUR); lg.printf(t, 96, 12, 448, "center") end
-- une note douce : frequence, duree, volume
local notes = {}
local function blip(f, d, v)
  local k = f .. "_" .. d
  if notes[k] == nil then
    local n = math.floor(22050 * d); local ok, sd = pcall(love.sound.newSoundData, n, 22050, 16, 1)
    if not ok then notes[k] = false; return end
    for i = 0, n - 1 do local t = i / 22050; local e = math.min(1, t * 80) * (1 - i / n); sd:setSample(i, (math.sin(t * f * 2 * math.pi) + 0.25 * math.sin(t * f * 4 * math.pi)) * 0.3 * e) end
    notes[k] = love.audio.newSource(sd, "static")
  end
  if notes[k] then notes[k]:stop(); notes[k]:setVolume(v or 0.6); notes[k]:play() end
end

-- ==================== les livres ====================
local LIV = require("contes")
local PX = { boucle = 2, cochons = 3, canard = 4, tortue = 5, navet = 6 }   -- le prix de chaque livre, en coquillages
local ft = {}
local function delius(s) if not ft[s] then local ok, f = pcall(lg.newFont, "assets/livres/delius.ttf", s); ft[s] = ok and f or fonts.m end return ft[s] end
local function owned() local s = DATA.BR.st(); if type(s.liv) ~= "table" then s.liv = {} end; s.liv[LIV[1].k] = true; return s.liv end   -- la premiere histoire est offerte avec la bibliotheque
function JO.livres(shop) g = { m = "livres", shop = shop, sel = 1, n = 0, t = 0 }; if shop then for i, b in ipairs(LIV) do if not owned()[b.k] then g.sel = i; break end end end; G.setScene("jouet"); G.tone(2) end
function JO.livresLeft() for _, b in ipairs(LIV) do if not owned()[b.k] then return true end end return false end
local function shells() return (G.S().inv.shell or 0) end
local function livPress(b)
  if g.b then
    local B = g.b
    if b == "b" then g.b = nil; G.tone(1)
    elseif (b == "a" or b == "dpright" or b == "rightshoulder") then
      if g.n < #B.p then g.old, g.n, g.tt, g.dir = g.n, g.n + 1, 0, 1; blip(340, 0.12, 0.4) elseif b == "a" then g.b = nil; G.tone(3) end
    elseif (b == "dpleft" or b == "leftshoulder") and g.n > 1 then g.old, g.n, g.tt, g.dir = g.n, g.n - 1, 0, -1; blip(300, 0.12, 0.4) end
    return
  end
  if g.ask and b ~= "a" then if b == "b" then g.ask = nil; G.tone(1) end return end
  if b == "b" then if g.shop then JO.etal("livres") else finish(); G.tone(1) end return end
  local s0 = g.sel
  if b == "dpright" then g.sel = g.sel % #LIV + 1 elseif b == "dpleft" then g.sel = (g.sel - 2) % #LIV + 1
  elseif b == "dpdown" or b == "dpup" then g.sel = (g.sel + 2) % #LIV + 1 end
  if g.sel ~= s0 then g.msg = nil; G.tone(1); return end
  if b ~= "a" then return end
  local B = LIV[g.sel]
  if owned()[B.k] then
    if g.shop then g.msg = "Tu as déjà ce livre, il est dans ta bibliothèque."; G.tone(1)
    else g.b, g.n, g.tt = B, 1, nil; G.tone(2) end
  elseif not g.shop then g.msg = "Achète ce livre au comptoir de Maïmaï : " .. PX[B.k] .. " coquillages."; G.tone(1)
  elseif DATA.BR.left() < 1 then g.msg = "Déjà 2 achats aujourd'hui. Reviens demain !"; G.tone(1)
  elseif shells() < PX[B.k] then g.msg = "Il te faut " .. PX[B.k] .. " coquillages. Cherche sur la plage !"; G.tone(1)
  elseif not g.ask then g.ask, g.msg = true, nil; G.tone(2)   -- confirmer l'achat
  else
    g.ask = nil; G.S().inv.shell = shells() - PX[B.k]; owned()[B.k] = true; DATA.BR.st().achat = (DATA.BR.st().achat or 0) + 1; G.saveGame(); G.tone(3)
    g.msg = DATA.BR.st().pose.biblio and "Merci ! Le livre t'attend dans ta bibliothèque." or "Merci ! Fabrique la bibliothèque pour le lire."
  end
end
local function wrapH(f, txt, w) local h = 0; for l in (txt .. "\n"):gmatch("(.-)\n") do local _, L = f:getWrap(l, w); h = h + #L * f:getHeight() * 1.04 + 6 end return h end
local function livPage(B, n, x)
  lg.push(); lg.translate(x, 0)
  lg.setColor(0, 0, 0, 0.3); lg.rectangle("fill", 14, 54, 616, 386, 14)
  lg.setColor(1, 0.98, 0.94); lg.rectangle("fill", 10, 50, 620, 386, 14); lg.setColor(0.93, 0.86, 0.7); lg.rectangle("fill", 10, 50, 10, 386, 6)
  local im = img("assets/livres/" .. B.k .. "_" .. n .. ".jpg")
  if im then local s = 312 / im:getWidth(); lg.setColor(1, 1, 1); lg.draw(im, 28, 243 - im:getHeight() * s / 2, 0, s, s) end
  local txt = B.p[n]; local size, f = 23, nil; local wv, hv = 266, n == #B.p and 336 or 372
  repeat f = delius(size); size = size - 1 until wrapH(f, txt, wv) <= hv or size < 14
  local th = wrapH(f, txt, wv) + (n == #B.p and 36 or 0); local y = 243 - th / 2
  lg.setFont(f); lg.setColor(0.29, 0.18, 0.11); f:setLineHeight(1.04)
  for l in (txt .. "\n"):gmatch("(.-)\n") do lg.printf(l, 352, y, wv, "left"); local _, L = f:getWrap(l, wv); y = y + #L * f:getHeight() * 1.04 + 6 end
  if n == #B.p then lg.setFont(delius(28)); lg.setColor(0.48, 0.33, 0.72); lg.printf("Fin", 352, y, wv, "center") end
  lg.pop()
end
function JO.confirm(p, name, q, n)   -- la question avant d'acheter : A oui, B non
  lg.setColor(.04, .12, .16, .6); lg.rectangle("fill", 0, 0, W, H); panel(130, 50, 380, 372, 22)
  local im = img(p); if im then local s = math.min(230 / im:getWidth(), 160 / im:getHeight()); lg.setColor(1, 1, 1); lg.draw(im, 320, 146, 0, s, s, im:getWidth() / 2, im:getHeight() / 2) end
  lg.setFont(fonts.m); lg.setColor(PUR); lg.printf(name, 140, 236, 360, "center"); lg.printf(q, 140, 266, 360, "center")
  lg.setFont(fonts.l); lg.printf(n, 250, 300, 62, "right"); local ic = img(G.ICON.shell); if ic then local s = 40 / math.max(ic:getWidth(), ic:getHeight()); lg.setColor(1, 1, 1); lg.draw(ic, 342, 322, 0, s, s, ic:getWidth() / 2, ic:getHeight() / 2) end
  DATA.btnBadge(190, 385, "A", 17); lg.setFont(fonts.m); lg.setColor(PUR); lg.print("acheter", 214, 373); DATA.btnBadge(348, 385, "B", 17); lg.setFont(fonts.m); lg.setColor(PUR); lg.print("non merci", 372, 373)
end
local function livDraw()
  lg.setColor(0.09, 0.3, 0.36); lg.rectangle("fill", 0, 0, W, H)
  if g.b then
    title(g.b.t)
    local u = g.tt and math.min(1, g.tt / 0.35) or 1; u = u * u * (3 - 2 * u)
    if u < 1 then if g.dir > 0 then livPage(g.b, g.n, 0); livPage(g.b, g.old, -660 * u) else livPage(g.b, g.old, 0); livPage(g.b, g.n, -660 * (1 - u)) end
    else livPage(g.b, g.n, 0) end
    foot((g.n > 1 and "Gauche : avant    " or "") .. (g.n < #g.b.p and "A : page suivante" or "A : fermer le livre") .. "    " .. g.n .. " / " .. #g.b.p .. "    B : retour")
    return
  end
  title(g.shop and "Les livres de Maïmaï" or "La bibliothèque de Myah")
  if g.shop then panel(552, 6, 82, 36, 14); local ic = img(G.ICON.shell); if ic then local s = 26 / math.max(ic:getWidth(), ic:getHeight()); lg.setColor(1, 1, 1); lg.draw(ic, 574, 24, 0, s, s, ic:getWidth() / 2, ic:getHeight() / 2) end; lg.setFont(fonts.b); lg.setColor(PUR); lg.printf(tostring(shells()), 590, 9, 40, "center") end
  for i, b in ipairs(LIV) do
    local x, y = 62 + ((i - 1) % 3) * 180, 50 + math.floor((i - 1) / 3) * 178; local ok = owned()[b.k]
    lg.setColor(0, 0, 0, 0.35); lg.rectangle("fill", x + 4, y + 5, 156, 170, 8)
    lg.setColor(b.r); lg.rectangle("fill", x, y, 156, 170, 8); lg.setColor(0, 0, 0, 0.22); lg.rectangle("fill", x, y, 10, 170, 6)
    local im = img("assets/livres/" .. b.k .. "_" .. b.cv .. ".jpg")
    if im then local s = 122 / im:getWidth(); lg.setColor(0.95, 0.83, 0.54); lg.rectangle("fill", x + 19, y + 9, 128, im:getHeight() * s + 6, 5); lg.setColor(1, 1, 1, 1); lg.draw(im, x + 22, y + 12, 0, s, s) end
    lg.setFont(delius(17)); lg.setColor(CREAM); local _, L = delius(17):getWrap(b.t, 140); lg.printf(b.t, x + 12, y + 142 - #L * 10, 142, "center")
    if not ok then
      lg.setColor(0.05, 0.12, 0.18, g.shop and 0 or 0.5); lg.rectangle("fill", x, y, 156, 170, 8)
      lg.setColor(1, 0.97, 0.9); lg.rectangle("fill", x + 94, y + 4, 58, 32, 12); lg.setFont(fonts.b); lg.setColor(PUR); lg.print(tostring(PX[b.k]), x + 102, y + 4)
      local ic = img(G.ICON.shell); if ic then local s = 24 / math.max(ic:getWidth(), ic:getHeight()); lg.setColor(1, 1, 1); lg.draw(ic, x + 134, y + 20, 0, s, s, ic:getWidth() / 2, ic:getHeight() / 2) end
    elseif g.shop then lg.setColor(0.25, 0.6, 0.25); lg.rectangle("fill", x + 88, y + 4, 64, 28, 12); lg.setFont(fonts.s); lg.setColor(1, 1, 1); lg.printf("à toi", x + 88, y + 7, 64, "center") end
    if i == g.sel then lg.setColor(1, 0.75, 0.2); lg.setLineWidth(5); lg.rectangle("line", x - 3, y - 3, 162, 176, 10); lg.setLineWidth(1) end
  end
  if g.msg then panel(14, 403, 612, 36, 14); lg.setFont(fonts.m); lg.setColor(PUR); lg.printf(g.msg, 14, 409, 612, "center") end
  if g.ask then local B = LIV[g.sel]; JO.confirm("assets/livres/" .. B.k .. "_" .. B.cv .. ".jpg", B.t, "Tu veux acheter ce livre ?", PX[B.k]); return end
  foot(g.shop and "Flèches : choisir    A : acheter    B : fermer" or "Flèches : choisir    A : lire    B : fermer")
end
for _, b in ipairs(LIV) do b.r = { tonumber(b.c:sub(2, 3), 16) / 255, tonumber(b.c:sub(4, 5), 16) / 255, tonumber(b.c:sub(6, 7), 16) / 255 } end

-- ==================== le theatre ====================
local SEQ = {}
for p = 0, 6 do for i = 0, 10 do SEQ[#SEQ + 1] = p % 2 == 1 and 11 - i or i end end
for i = 11, 14 do SEQ[#SEQ + 1] = i end
local FPS, T1, T2 = 6, 0.9, 3.5
local TB = T1 + #SEQ / FPS; local TC = TB + 2.4; local TE = TC + 2.6
local TUNE, BASS = { 523, 659, 784, 659, 587, 698, 880, 698, 659, 784, 1046, 784, 698, 587, 494, 587 }, { 262, 196, 294, 220, 330, 262, 196, 196 }
local CONF = { { 1, .84, .29 }, { .5, .83, .91 }, { .96, .6, .71 }, { .61, .88, .54 }, { .79, .64, .95 } }
function JO.theatre() g = { m = "theatre", t = 0, beat = -1, fx = {} }; G.setScene("jouet"); G.tone(2) end
local function ease(u) u = clamp(u, 0, 1); return u * u * (3 - 2 * u) end
local function thUpdate(dt)
  local t0 = g.t; g.t = g.t + dt; local t = g.t
  local B = math.floor((t - T2 + 0.6) / 0.27)
  if B > g.beat and B >= 0 and t < TB then g.beat = B; blip(TUNE[B % 16 + 1], 0.2, 0.5); if B % 2 == 0 then blip(BASS[math.floor(B / 2) % 8 + 1], 0.24, 0.5) end end
  if not g.bow and t >= TB then g.bow = true; G.tone(3); for i = 1, 46 do g.fx[i] = { x = 110 + math.random() * 420, y = 70 - math.random() * 120, v = 55 + math.random() * 60, r = math.random() * 6, c = CONF[i % 5 + 1] } end end
  for i = #g.fx, 1, -1 do local f = g.fx[i]; f.y = f.y + f.v * dt; f.r = f.r + dt * 4; if f.y > 330 then table.remove(g.fx, i) end end
end
local cq, rq, msh = {}, {}, nil
local function curtain(u)
  if u >= 1 then return end
  local im, mk = img("assets/theatre/rideau.png"), img("assets/theatre/masque.png"); if not im or not mk then return end
  msh = msh or lg.newShader("vec4 effect(vec4 c, Image t, vec2 u, vec2 p) { if (Texel(t, u).a < 0.5) discard; return vec4(1.0); }")
  lg.stencil(function() lg.setShader(msh); lg.setColor(1, 1, 1); lg.draw(mk, 0, 0); lg.setShader() end, "replace", 1); lg.setStencilTest("greater", 0)
  local N, k, sw = 46, 1 - u * 0.97, sin(u * math.pi)
  for s = -1, 1, 2 do
    local edge = s < 0 and 88 or 556; local L = math.abs(317 - edge); local sl = 26 * sw
    for i = 0, N - 1 do
      local a, b = i / N, (i + 1) / N
      local x0, x1 = edge - s * L * a, edge - s * L * b; local d0, d1 = edge - s * L * a * k, edge - s * L * b * k
      local sx, dx, dw = math.min(x0, x1), math.min(d0, d1), math.abs(d1 - d0) + 0.6
      local key = s * 100 + i; rq[key] = rq[key] or lg.newQuad(sx, 60, math.abs(x1 - x0), 290, 640, 360)
      local sh = 0.32 * u * (0.5 + 0.5 * sin(i * 1.7)); lg.setColor(1 - sh, 1 - sh, 1 - sh)
      local kx = -s * sl * a / 260
      lg.draw(im, rq[key], dx, 60, 0, dw / math.abs(x1 - x0), 1, 0, 0, kx, 0)
    end
  end
  lg.setStencilTest()
end
local function thDraw()
  lg.setColor(0.08, 0.06, 0.14); lg.rectangle("fill", 0, 0, W, H)
  title("Le théâtre de marionnettes")
  local im = img("assets/theatre/scene.jpg")
  lg.push(); lg.translate(0, 62)
  if im then
    local t = g.t; local p = math.max(0, t - T1) * FPS; local n = math.min(#SEQ - 1, math.floor(p))
    local function cell(i, a) cq[i] = cq[i] or lg.newQuad(i % 3 * 640, math.floor(i / 3) * 360, 640, 360, im:getDimensions()); lg.setColor(1, 1, 1, a); lg.draw(im, cq[i], 0, 0) end
    cell(SEQ[n + 1], 1); local e = (p - n - 0.62) / 0.38; if n < #SEQ - 1 and e > 0 then cell(SEQ[n + 2], math.min(1, e)) end
    curtain(t < TC and ease((t - T1) / (T2 - T1)) or 1 - ease((t - TC) / (TE - TC)))
  end
  for _, f in ipairs(g.fx) do if f.y > 70 then lg.push(); lg.translate(f.x + sin(f.r) * 6, f.y); lg.rotate(f.r); lg.setColor(f.c); lg.rectangle("fill", -3.5, -2, 7, 4); lg.pop() end end
  lg.pop()
  foot(g.t >= TE and "A : encore !    B : fermer" or "B : fermer")
end

-- ==================== la maison de poupees ====================
local MW, MH = 1450, 1905
local ROOMS, FLOORS, CEIL = { { 112, 705 }, { 745, 1337 } }, { { 806, 856 }, { 1296, 1350 }, { 1766, 1840 } }, { 190, 902, 1394 }
local FIG = { maman = { 348, 489, 349, 485, .52 }, papa = { 267, 495, 296, 494, .53 }, fille = { 343, 455, 343, 452, .42 }, garcon = { 234, 420, 253, 416, .41 }, bebe = { 244, 407, 261, 400, .32 }, mamie = { 251, 484, 271, 484, .5 }, papi = { 263, 468, 295, 469, .52 }, chat = { 359, 322, 352, 323, .27 } }
local PRO = { maman = { 318, 510 }, papa = { 279, 509 }, fille = { 324, 460 }, garcon = { 268, 417 }, bebe = { 241, 388 }, mamie = { 282, 499 }, papi = { 272, 483 }, chat = { 330, 326 } }
local PRD = { maman = { 306, 490 }, papa = { 248, 495 }, fille = { 280, 467 }, garcon = { 227, 424 }, bebe = { 201, 406 }, mamie = { 246, 481 }, papi = { 248, 468 }, chat = { 363, 324 } }
-- largeur, hauteur, echelle, nombre maximum, places, hauteur a partir de laquelle le meuble repasse devant
local FUR = {
  lit = { 237, 275, .85, 3, { { .5, .74, "lit" } }, .36 }, grandlit = { 354, 290, .85, 1, { { .32, .74, "lit" }, { .68, .74, "lit" } }, .345 }, armoire = { 245, 338, .92, 2 }, chevet = { 146, 278, .62, 3 },
  bain = { 347, 231, .76, 1, { { .45, .86, "bain" } }, .33 }, lavabo = { 158, 337, .84, 1 }, wc = { 148, 272, .65, 1, { { .5, .68 } } }, four = { 191, 268, .69, 1 }, frigo = { 162, 307, .92, 1 }, evier = { 287, 283, .68, 1 },
  table = { 325, 215, .64, 2 }, chaise = { 151, 264, .7, 4, { { .5, .68 } } }, canape = { 365, 211, .86, 2, { { .3, .76 }, { .7, .76 } } }, tele = { 260, 273, .74, 1 }, livres = { 211, 265, .95, 2 }, coffre = { 261, 188, .62, 2 }, cheval = { 288, 252, .66, 1, { { .56, .74 } } }, plante = { 197, 261, .52, 3 } }
local FK = { "maman", "papa", "fille", "garcon", "bebe", "mamie", "papi", "chat" }
local MK = { "lit", "grandlit", "armoire", "chevet", "bain", "lavabo", "wc", "four", "frigo", "evier", "table", "chaise", "canape", "tele", "livres", "coffre", "cheval", "plante" }
local NOM = { maman = "Maman", papa = "Papa", fille = "La grande sœur", garcon = "Le petit frère", bebe = "Le bébé", mamie = "Mamie", papi = "Papi", chat = "Le chat", lit = "Le lit", grandlit = "Le grand lit", armoire = "L'armoire", chevet = "La lampe", bain = "La baignoire", lavabo = "Le lavabo", wc = "Les toilettes", four = "La cuisinière", frigo = "Le frigo", evier = "L'évier", table = "La table", chaise = "La chaise", canape = "Le canapé", tele = "La télé", livres = "Les livres", coffre = "Le coffre", cheval = "Le cheval", plante = "La plante" }
local RN = { "Chambre des enfants", "Chambre des parents", "Salle de bain", "Salle de jeux", "Cuisine", "Salon" }
local function START()
  local L = {}
  for i, a in ipairs({ { "lit", 225, 812 }, { "chevet", 390, 812 }, { "lit", 565, 812 }, { "grandlit", 905, 812 }, { "armoire", 1212, 810 },
    { "bain", 255, 1306 }, { "lavabo", 480, 1300 }, { "wc", 630, 1306 }, { "livres", 860, 1300 }, { "coffre", 1060, 1306 }, { "cheval", 1230, 1326 },
    { "frigo", 195, 1770 }, { "four", 355, 1770 }, { "evier", 565, 1770 }, { "chaise", 215, 1806 }, { "chaise", 500, 1806 }, { "table", 358, 1832 },
    { "canape", 915, 1772 }, { "plante", 1110, 1772 }, { "tele", 1232, 1774 } }) do L[i] = { id = i, k = a[1], x = a[2], y = a[3], p = 0, q = 0, s = 0 } end
  for i, a in ipairs({ { "maman", 1130, 846, 0, 0, 0 }, { "garcon", 1090, 1344, 0, 0, 0 }, { "chat", 1090, 1832, 0, 0, 0 }, { "papa", 0, 0, 18, 1, 0 }, { "papi", 0, 0, 18, 2, 0 }, { "mamie", 0, 0, 15, 1, 0 }, { "fille", 0, 0, 11, 1, 3 }, { "bebe", 0, 0, 6, 1, 0 } }) do
    L[#L + 1] = { id = 39 + i, k = a[1], x = a[2], y = a[3], p = a[4], q = a[5], s = a[6] } end
  return L
end
local function by(id) for _, i in ipairs(g.L) do if i.id == id then return i end end end
local function SL(i) return FUR[by(i.p).k][5][i.q] end
local function sit(i) return (i.s > 0 and i.s < 4) or (i.p > 0 and not SL(i)[3]) end
local function side(i) return (i.s == 2 or i.s == 3) and sit(i) and not (i.p > 0 and SL(i)[3]) end
local function sideD(i) return i.s > 3 and i.p == 0 end
local function dim(i)
  local f = FIG[i.k]
  if f then
    if side(i) then return PRO[i.k][1] * f[5], PRO[i.k][2] * f[5] elseif sideD(i) then return PRD[i.k][1] * f[5], PRD[i.k][2] * f[5]
    elseif sit(i) then return f[3] * f[5], f[4] * f[5] end
    return f[1] * f[5], f[2] * f[5]
  end
  local m = FUR[i.k]; return m[1] * m[3], m[2] * m[3]
end
local function pos(i)
  if i.p == 0 then return i.x, i.y end
  local m = by(i.p); local mw, mh = dim(m); local s = SL(i); local w, h = dim(i); local y = m.y - mh * (1 - s[2])
  if s[3] == "lit" then y = m.y - mh * (1 - FUR[m.k][6]) + h * .42 elseif s[3] == "bain" then y = m.y - mh * (1 - FUR[m.k][6]) + h * .38 end
  local dx = 0
  if side(i) then
    if m.k == "canape" then dx = (i.q == 2 and 1 or -1) * (((i.s == 2) == (i.q == 1)) and 26 or -8)
    else dx = w * (i.s == 2 and .12 or -.12) * (i.k == "chat" and 0 or 1) - (m.k == "cheval" and 12 or 0) end
  end
  return m.x - mw / 2 + mw * s[1] + dx, y
end
local function save()
  local L = {}; for n, i in ipairs(g.L) do if i ~= g.h then L[#L + 1] = { id = i.id, k = i.k, x = math.floor(i.x), y = math.floor(i.y), p = i.p, q = i.q, s = i.s, on = i.on } end end
  DATA.BR.st().pou = { L = L, n = g.n and 1 or 0 }; G.saveGame()
end
function JO.poupees()
  g = { m = "poupees", t = 0, cx = 420, cy = 700, fx = {}, v = 0 }
  local sv = DATA.BR.st().pou
  if type(sv) == "table" and type(sv.L) == "table" and #sv.L > 0 then
    g.L = {}; g.n = sv.n == 1
    for _, i in ipairs(sv.L) do if FIG[i.k] or FUR[i.k] then g.L[#g.L + 1] = { id = i.id, k = i.k, x = i.x, y = i.y, p = i.p or 0, q = i.q or 0, s = i.s or 0, on = i.on } end end
    for _, i in ipairs(g.L) do local m = i.p > 0 and by(i.p); if i.p > 0 and not (m and FUR[m.k] and FUR[m.k][5] and FUR[m.k][5][i.q]) then i.p = 0; if i.y == 0 then i.x, i.y = 400, 850 end end end
  else g.L = START() end
  G.setScene("jouet"); G.tone(2)
end
local function roomAt(x, y) return (y < 880 and 0 or y < 1372 and 2 or 4) + (x < 725 and 1 or 2) end
local function pop(x, y, kind, n) for i = 1, n or 1 do g.fx[#g.fx + 1] = { x = x + (math.random() - .5) * ((n or 1) > 1 and 90 or 10), y = y, t = -(i - 1) * .07, k = kind, vx = (math.random() - .5) * 50, r = 7 + math.random() * 7 } end end
local function ordered() local L = {}; for _, i in ipairs(g.L) do if i.p == 0 and i ~= g.h then L[#L + 1] = i end end; table.sort(L, function(a, b) if a.y ~= b.y then return a.y < b.y end return a.id < b.id end); return L end
local function kids(m) local L = {}; for _, i in ipairs(g.L) do if i.p == m.id and i ~= g.h then L[#L + 1] = i end end return L end
local function hit(x, y)
  local all = {}; for _, i in ipairs(ordered()) do all[#all + 1] = i; if FUR[i.k] then for _, c in ipairs(kids(i)) do all[#all + 1] = c end end end
  local fu, best, bd = nil, nil, 1e9
  for n = #all, 1, -1 do
    local i = all[n]; local px, py = pos(i); local w, h = dim(i); local f = FIG[i.k]; local p = f and 14 or 0; local bot = py
    if i.p > 0 and SL(i)[3] then local m = by(i.p); local _, mh = dim(m); bot = m.y - mh * (1 - FUR[m.k][6]) end
    if math.abs(x - px) <= w / 2 + p and y <= bot + p and y >= py - h - p then
      if f then local e = math.abs(x - px) / w + (#all - n) * .02; if e < bd then bd, best = e, i end elseif not fu then fu = i end
    end
  end
  return best or fu
end
local function place(i)
  local w, h = dim(i); local f = FIG[i.k]
  if f then
    local b, bd = nil, 1
    for _, m in ipairs(g.L) do local M = FUR[m.k]
      if M and M[5] then for n, s in ipairs(M[5]) do
        local free = true; for _, j in ipairs(g.L) do if j ~= i and j.p == m.id and j.q == n then free = false end end
        if free then local mw, mh = dim(m); local sx, sy = m.x - mw / 2 + mw * s[1], m.y - mh * (1 - s[2]); local e = math.max(math.abs(i.x - sx) / (s[3] == "bain" and 130 or 78), math.abs(i.y - 12 - sy) / 105); if e < bd then bd, b = e, { m, n, s } end end
      end end
    end
    if b then
      i.p, i.q = b[1].id, b[2]; if b[1].k == "cheval" then i.s = 3 elseif i.s > 3 then i.s = i.s - 2 elseif i.s ~= 2 and i.s ~= 3 then i.s = 0 end
      i.sq = 1; if b[3][3] == "bain" then pop(i.x, i.y - 90, "bulle", 6) end; G.tone(2); return
    end
  end
  local cx = clamp(i.x, 60, 1390); local r = roomAt(cx, i.y - math.min(h / 2, 80)) - 1; local R, F = ROOMS[r % 2 + 1], FLOORS[math.floor(r / 2) + 1]
  local hw = math.min(w / 2, (R[2] - R[1]) / 2) - 6; i.x = clamp(cx, R[1] + hw, R[2] - hw)
  local y = i.y < F[1] and F[1] + (F[2] - F[1]) * (f and .7 or .12) or math.min(F[2], i.y); i.fy = math.min(0, i.y - y); i.v = 0; i.y = y; i.sq = 1
end
local function lift(i)
  local x, y = pos(i); if i.p > 0 then i.s = 0 end; i.p = 0; i.x, i.y, i.fy = x, y, 0; g.h = i; g.ox, g.oy = clamp(x - g.cx, -90, 90), clamp(y - g.cy, 0, 170); g.tx = g.cx; G.tone(2)
end
local TOY = { lavabo = "eau", evier = "eau", wc = "eau", frigo = "fruit", table = "fruit", livres = "etoile", coffre = "etoile", armoire = "etoile", plante = "papillon", bain = "bulle" }
local function tap(i)
  local x, y = pos(i); local w, h = dim(i); local top = y - h; i.sq = 1
  if FIG[i.k] then
    if i.p > 0 then local z = SL(i)[3]; pop(x, top, z == "lit" and "zzz" or z == "bain" and "bulle" or "coeur"); if not z then i.s = i.s == 2 and 3 or i.s == 3 and 0 or 2 end
    else i.s = ({ [0] = 4, 2, 3, 0, 5, 1 })[i.s]; pop(x, top, "coeur") end
    if i.k == "chat" then blip(720, .16); else G.tone(3) end; return
  end
  if i.k == "chevet" or i.k == "tele" or i.k == "four" then i.on = not i.on or nil; blip(i.on and 740 or 440, .1)
  elseif i.k == "cheval" then i.rk = 1.6; blip(440, .14)
  else pop(x, top + 40, TOY[i.k] or "etoile", (TOY[i.k] == "eau" or TOY[i.k] == "bulle" or TOY[i.k] == "etoile") and 4 or 1); G.tone(2) end
end
local function trayList(tab)
  local K = {}
  for _, k in ipairs(tab == "f" and FK or MK) do local n = 0; for _, i in ipairs(g.L) do if i.k == k then n = n + 1 end end; if n < (tab == "f" and 1 or FUR[k][4]) then K[#K + 1] = k end end
  K[#K + 1] = "reset"; return K
end
local function pouPress(b)
  if g.ask then
    if b == "a" then g.ask = nil; g.L = START(); g.n = false; g.fx = {}; g.tray = nil; save(); G.tone(3) elseif b == "b" then g.ask = nil; G.tone(1) end; return
  end
  if g.tray then
    local K = trayList(g.tray)
    if b == "b" then g.tray = nil; G.tone(1) elseif b == "leftshoulder" or b == "rightshoulder" then g.tray = g.tray == "f" and "m" or "f"; g.ts = 1; G.tone(1)
    elseif b == "dpleft" then g.ts = (g.ts - 2) % #K + 1; G.tone(1) elseif b == "dpright" then g.ts = g.ts % #K + 1; G.tone(1)
    elseif b == "a" then
      local k = K[g.ts]; if k == "reset" then g.ask = true; return end
      local id = 0; for _, i in ipairs(g.L) do id = math.max(id, i.id) end
      local i = { id = id + 1, k = k, x = g.cx, y = g.cy, p = 0, q = 0, s = 0 }; g.L[#g.L + 1] = i; g.tray = nil; g.h = i; local _, h = dim(i); g.ox, g.oy = 0, h * .55; g.tx = g.cx; G.tone(2)
    end
    return
  end
  if g.h then
    local i = g.h
    if b == "a" or b == "b" then g.h = nil; place(i); save()
    elseif b == "y" then   -- range dans le tiroir
      g.h = nil; for _, c in ipairs(kids(i)) do local x = pos(c); c.p = 0; c.x, c.y = x, i.y; place(c) end
      for n, j in ipairs(g.L) do if j == i then table.remove(g.L, n); break end end; save(); G.tone(1)
    end
    return
  end
  if b == "b" then save(); finish(); G.tone(1); return end
  if b == "a" then local i = hit(g.cx, g.cy); if i then lift(i) else G.tone(1) end
  elseif b == "x" then local i = hit(g.cx, g.cy); if i then tap(i); save() end
  elseif b == "y" then g.n = not g.n; save(); G.tone(1)
  elseif b == "leftshoulder" or b == "rightshoulder" then g.tray = b == "leftshoulder" and "f" or "m"; g.ts = 1; G.tone(1)
  elseif b == "start" then g.all = not g.all; G.tone(1) end
end
local function pouUpdate(dt)
  g.t = g.t + dt
  if not g.tray and not g.ask then
    local dx, dy = G.moveInput(); local l = math.sqrt(dx * dx + dy * dy)
    if l > .1 then g.v = math.min(900, math.max(260, g.v + 900 * dt)); g.cx = clamp(g.cx + dx / math.max(1, l) * g.v * dt, 70, 1380); g.cy = clamp(g.cy + dy / math.max(1, l) * g.v * dt, 230, 1850) else g.v = 0 end
    if g.h then
      g.h.x, g.h.y = g.cx + g.ox, g.cy + g.oy
      if math.abs(g.cx - g.tx) > 40 then if FIG[g.h.k] then g.h.s = g.cx > g.tx and 4 or 5 end; g.tx = g.cx end
    end
  end
  for _, i in ipairs(g.L) do
    if i ~= g.h and (i.fy or 0) < 0 then i.v = (i.v or 0) + 3600 * dt; i.fy = i.fy + i.v * dt; if i.fy >= 0 then i.fy, i.v, i.sq = 0, 0, 1; blip(FIG[i.k] and 420 or 200, .09) end
    elseif (i.sq or 0) > 0 then i.sq = math.max(0, i.sq - dt * 2.6) end
    if (i.rk or 0) > 0 then i.rk = i.rk - dt end
  end
  for n = #g.fx, 1, -1 do local f = g.fx[n]; f.t = f.t + dt; if f.t > 1.3 then table.remove(g.fx, n) end end
end
local function spr(i, clip)
  local w, h = dim(i); local x, y = pos(i); local f = FIG[i.k]
  local im = img("assets/poupee/" .. i.k .. (f and (side(i) and "_p" or sideD(i) and "_q" or sit(i) and "_a" or "_d") or "") .. ".png"); if not im then return end
  local sq = i.sq or 0; local z = sq > 0 and sin(sq * math.pi * 2) * .07 * sq or 0; local rot = (i.rk or 0) > 0 and sin(i.rk * 11) * .1 * math.min(1, i.rk) or 0
  local par = i.p > 0 and by(i.p); y = y + (i.fy or 0)
  if par then if (par.rk or 0) > 0 then local a = sin(par.rk * 11) * .1 * math.min(1, par.rk); x = x + sin(a) * (par.y - y); rot = a end; y = y + (par.fy or 0) end
  if g.h == i then rot = sin(g.t * 7) * .035 end
  local fl = f and (side(i) or sideD(i)) and ((i.s == 3 or i.s == 5) ~= (i.k == "chat"))
  lg.push(); lg.translate(x, y); lg.rotate(rot); lg.scale(1 + z, 1 - z)
  local iw, ih = im:getDimensions(); lg.setColor(1, 1, 1)
  if clip then local c = math.floor(ih * clip); i.cq = i.cq or lg.newQuad(0, c, iw, ih - c, iw, ih); lg.draw(im, i.cq, -w / 2, -h * (1 - c / ih), 0, w / iw, h / ih)
  else lg.draw(im, 0, 0, 0, (fl and -1 or 1) * w / iw, h / ih, iw / 2, ih) end
  if not clip and i.on then
    if i.k == "tele" then local n = math.floor(g.t / 2.4) % 3 + 1; local X, Y, TW, TH = -w / 2 + w * .215, -h + h * .285, w * .42, h * .3; lg.setColor(({ { .56, .84, .96 }, { 1, .88, .63 }, { .72, .9, .66 } })[n]); lg.rectangle("fill", X, Y, TW, TH, 10); lg.setColor(1, 1, 1); lg.circle("fill", X + 12 + (g.t % 2.4) / 2.4 * (TW - 24), Y + TH / 2 + sin(g.t * 6) * 4, 10); lg.setColor(.96, .6, .2); lg.circle("fill", X + 22 + (g.t % 2.4) / 2.4 * (TW - 34), Y + TH / 2 + sin(g.t * 6) * 4 - 3, 4) end
    if i.k == "four" then lg.setColor(1, .59, .16, .42 + sin(g.t * 7) * .08); lg.rectangle("fill", -w * .35, -h * .48, w * .67, h * .2) end
  end
  lg.pop()
end
local function obj(i)
  local w = dim(i); if i ~= g.h then lg.setColor(.27, .14, .04, .18); lg.ellipse("fill", i.x, i.y - 3, w * (FIG[i.k] and .36 or .5), 9) end
  spr(i); local M = FUR[i.k]; if not M or not M[5] then return end
  local K = kids(i); for _, c in ipairs(K) do spr(c) end; if M[6] and #K > 0 then spr(i, M[6]) end
end
local function fxDraw(f)
  if f.t < 0 then return end
  local x, y, a = f.x + f.vx * f.t, f.y - f.t * 75, math.min(1, (1.3 - f.t) * 2)
  if f.k == "coeur" then lg.setColor(.92, .25, .4, a); lg.circle("fill", x - 9, y - 6, 11); lg.circle("fill", x + 9, y - 6, 11); lg.polygon("fill", x - 19, y - 1, x + 19, y - 1, x, y + 21)
  elseif f.k == "zzz" then lg.setFont(fonts.xl); lg.setColor(.35, .3, .75, a); lg.print("Zzz", x - 30, y - 40)
  elseif f.k == "bulle" then lg.setColor(1, 1, 1, .8 * a); lg.circle("fill", x, y, f.r); lg.setColor(.49, .7, .85, a); lg.setLineWidth(2); lg.circle("line", x, y, f.r)
  elseif f.k == "eau" then lg.setColor(.3, .65, .95, a); lg.circle("fill", x, y, 8); lg.polygon("fill", x - 7, y - 3, x + 7, y - 3, x, y - 18)
  elseif f.k == "fruit" then lg.setColor(.9, .25, .22, a); lg.circle("fill", x, y, 17); lg.setColor(.4, .25, .1, a); lg.setLineWidth(4); lg.line(x, y - 15, x + 4, y - 25); lg.setColor(.35, .7, .3, a); lg.ellipse("fill", x + 12, y - 22, 9, 5)
  elseif f.k == "papillon" then local u = 6 + 10 * math.abs(sin(g.t * 9)); lg.setColor(.4, .7, .98, a); lg.ellipse("fill", x - u, y - 5, u, 14); lg.ellipse("fill", x + u, y - 5, u, 14); lg.setColor(.3, .2, .1, a); lg.rectangle("fill", x - 2, y - 14, 4, 24)
  else lg.setColor(1, .8, .2, a); local P = {}; for i = 0, 9 do local r = i % 2 == 0 and 17 or 7; local q = i * math.pi / 5 - math.pi / 2; P[#P + 1] = x + math.cos(q) * r; P[#P + 1] = y + sin(q) * r end; for i = 1, 5 do local j = i * 4 - 3; lg.polygon("fill", x, y, P[(j - 3) % 20 + 1], P[(j - 2) % 20 + 1], P[j], P[j + 1], P[(j + 1) % 20 + 1], P[(j + 2) % 20 + 1]) end end
  lg.setLineWidth(1)
end
local function pouDraw()
  lg.setColor(.953, .871, .706); lg.rectangle("fill", 0, 0, W, H)
  local bot = g.tray and 340 or 440; local vh = bot - 46
  local z = g.all and vh / MH or .62
  local x, y = g.cx, g.cy
  if g.all then x, y = MW / 2, MH / 2 else x = clamp(x, W / 2 / z, MW - W / 2 / z); y = clamp(y, vh / 2 / z, MH - vh / 2 / z) end
  g.camx = g.camx and g.camx + (x - g.camx) * .18 or x; g.camy = g.camy and g.camy + (y - g.camy) * .18 or y; g.z = g.z and g.z + (z - g.z) * .18 or z; z = g.z
  lg.push(); lg.translate(W / 2 - g.camx * z, 46 + vh / 2 - g.camy * z); lg.scale(z)
  local m = img("assets/poupee/maison.jpg"); if m then lg.setColor(1, 1, 1); lg.draw(m, 0, 0, 0, MW / m:getWidth(), MH / m:getHeight()) end
  for _, i in ipairs(ordered()) do obj(i) end
  if g.n then lg.setColor(.086, .094, .33, .42); lg.polygon("fill", 70, 480, 725, 88, 1380, 480, 1380, 1842, 70, 1842) end
  for _, i in ipairs(g.L) do if i.on and i ~= g.h and (i.k == "chevet" or g.n and i.k == "tele") then local _, h = dim(i); local yy = i.y - h * (i.k == "tele" and .55 or .82); for r = 1, 5 do lg.setColor(1, .84, .47, g.n and .11 or .05); lg.circle("fill", i.x, yy, r * 34) end end end
  for _, f in ipairs(g.fx) do fxDraw(f) end
  if g.h then obj(g.h) end
  local u = 1 / z
  if not g.tray then   -- la main
    local i = not g.h and hit(g.cx, g.cy); g.over = i
    lg.setColor(1, .75, .2, .9); lg.setLineWidth(3 * u); lg.circle("line", g.cx, g.cy, (i and 20 or 14) * u); lg.setColor(1, 1, 1, .9); lg.circle("fill", g.cx, g.cy, 6 * u); lg.setColor(PUR); lg.setLineWidth(1.5 * u); lg.circle("line", g.cx, g.cy, 6 * u); lg.setLineWidth(1)
  end
  lg.pop()
  local nm = g.h or (not g.tray and g.over)
  title(nm and NOM[nm.k] or g.all and "La maison de poupées" or RN[roomAt(g.cx, g.cy)])
  if g.tray then
    local K = trayList(g.tray); panel(8, 338, 624, 102)
    lg.setFont(fonts.s); lg.setColor(PUR); lg.printf(g.tray == "f" and "La famille à ajouter" or "Les meubles à ajouter", 8, 342, 624, "center")
    local n0 = math.max(0, math.min(#K - 7, g.ts - 4))
    for n = 1, math.min(7, #K) do local k = K[n + n0]; if k then
      local X = 18 + (n - 1) * 87; lg.setColor(n + n0 == g.ts and { 1, .82, .4 } or { .96, .9, .78 }); lg.rectangle("fill", X, 364, 82, 70, 12)
      if k == "reset" then lg.setColor(PUR); lg.setFont(fonts.s); lg.printf("Tout remettre", X, 376, 82, "center")
      else local im = img("assets/poupee/" .. k .. (FIG[k] and "_d" or "") .. ".png"); if im then local s = math.min(72 / im:getWidth(), 64 / im:getHeight()); lg.setColor(1, 1, 1); lg.draw(im, X + 41, 399, 0, s, s, im:getWidth() / 2, im:getHeight() / 2) end end end end
    foot("A : prendre    L1/R1 : famille ou meubles    B : fermer")
  elseif g.h then foot("Flèches : déplacer    A : poser    Y : ranger dans le tiroir")
  else foot("A : prendre  X : jouer  L1/R1 : tiroirs  Y : jour/nuit  B : fermer") end
  if g.ask then panel(110, 180, 420, 110, 18); lg.setFont(fonts.m); lg.setColor(PUR); lg.printf("Remettre la maison comme au début ?\n\nA : oui      B : non", 120, 194, 400, "center") end
end

-- ==================== l'etal de Maimai ====================
function JO.etal(sel)   -- on choisit sur les panneaux du comptoir : tickets, livres, puzzles
  local mm = DATA.BR.who("maima"); local tk = mm and DATA.kobOpen() and not DATA.party
  g = { m = "etal", mm = mm, P = tk and { "ticket", "livres", "puzzles" } or { "livres", "puzzles" }, sel = 1 }
  for i, k in ipairs(g.P) do if k == sel then g.sel = i end end
  g.co = DATA.colisN(); if g.co > 0 and not sel then g.sel = #g.P + 1 end
  G.setScene("jouet"); G.tone(2)
end
local function pic(p, x, y, w, h)   -- pose au bas de sa place
  local im = img(p); if not im then return end
  local s = math.min(w / im:getWidth(), h / im:getHeight()); lg.setColor(1, 1, 1); lg.draw(im, x + w / 2, y + h, 0, s, s, im:getWidth() / 2, im:getHeight())
end
local function cover(p, x, y, w, h)
  local im = img(p); if not im then return end
  local iw, ih = im:getDimensions(); local s = math.max(w / iw, h / ih)
  g.q = g.q or {}; local q = g.q[p] or lg.newQuad((iw - w / s) / 2, (ih - h / s) / 2, w / s, h / s, iw, ih); g.q[p] = q
  lg.setColor(1, 1, 1); lg.draw(im, q, x, y, 0, s, s)
end
local function tick(x, y) lg.setColor(.25, .62, .3); lg.circle("fill", x, y, 9); lg.setColor(1, 1, 1); lg.setLineWidth(3); lg.line(x - 4, y, x - 1, y + 4, x + 5, y - 4); lg.setLineWidth(1) end
local function etalDraw()
  local C, AC = "assets/comptoir/", G.ICON
  lg.setColor(1, 1, 1); local bg = img(C .. "etal.jpg"); if bg then lg.draw(bg, 0, 0) end
  for i, b in ipairs(LIV) do
    local x = 153 + (i - 1) * 57.5
    lg.setColor(.29, .15, .08); lg.rectangle("fill", x, 107, 44, 54, 3); do local h = tonumber(b.c:sub(2), 16); lg.setColor(math.floor(h / 65536) / 255, math.floor(h / 256) % 256 / 255, h % 256 / 255) end; lg.rectangle("fill", x + 1.5, 108.5, 41, 51, 3); lg.setColor(0, 0, 0, .25); lg.rectangle("fill", x + 1.5, 108.5, 4, 51)
    cover("assets/livres/" .. b.k .. "_" .. b.cv .. ".jpg", x + 8, 114, 32, 34)
    if owned()[b.k] then tick(x + 42, 110) end
  end
  for i, p in ipairs(DATA.puzzleList()) do
    local x = 148 + (i - 1) * 58.5
    lg.setColor(.29, .15, .08); lg.rectangle("fill", x, 187, 54, 52, 3); lg.setColor(.9, .81, .62); lg.rectangle("fill", x + 1.5, 188.5, 51, 49, 2); lg.setColor(.79, .64, .39); lg.rectangle("fill", x + 1.5, 230, 51, 7.5)
    cover(p.img, x + 4, 191, 46, 37)
    if p.own then tick(x + 51, 190) end
  end
  pic(C .. "panneau.png", 246, -16, 148, 106); lg.setFont(fonts.b); lg.setColor(.25, .1, .03, .8); lg.printf("Chez\nMaïmaï", 251, 27, 140, "center"); lg.setColor(1, .95, .84); lg.printf("Chez\nMaïmaï", 250, 25, 140, "center")
  if #g.P == 3 then pic(C .. "tickets.png", 104, 232, 76, 68) end
  pic(C .. "bocal.png", 284, 236, 52, 64); pic(C .. "caisse.png", 456, 220, 82, 80)
  panel(330, 272, 48, 28, 12); lg.setFont(fonts.m); lg.setColor(PUR); lg.printf(DATA.shells(), 330, 274, 48, "center")
  local X = #g.P == 3 and { { 90, 140 }, { 246, 148 }, { 410, 140 } } or { { 90, 140 }, { 410, 140 } }
  for i, k in ipairs(g.P) do
    local x, w = X[i][1], X[i][2]; local on = i == g.sel
    local y0 = g.co > 0 and -12 or 0; lg.push(); lg.translate(0, y0)
    lg.setColor(on and { 1, .97, .86 } or { .93, .84, .68 }); lg.rectangle("fill", x, 328, w, 92, 14); lg.setColor(on and { .98, .62, .2 } or { .42, .23, .11 }); lg.setLineWidth(on and 6 or 3); lg.rectangle("line", x, 328, w, 92, 14); lg.setLineWidth(1)
    pic(C .. (k == "ticket" and "tickets" or k == "puzzles" and "puzzle" or k) .. ".png", x + 8, 338, 62, 70)
    lg.setFont(fonts.b); lg.setColor(PUR)
    if k == "ticket" then lg.print("2", x + 78, 340); pic(AC.flower, x + 98, 340, 30, 30); lg.setFont(fonts.b); lg.setColor(PUR); lg.print("2", x + 78, 376); pic(AC.coconut, x + 98, 376, 30, 30)
    else lg.setFont(fonts.m); lg.printf(k == "livres" and "2 à 6" or "3 à 8", x + 68, 342, w - 72, "center"); pic(AC.shell, x + 68 + (w - 72) / 2 - 18, 370, 36, 36) end
    lg.pop()
  end
  if g.co > 0 then   -- les colis de Trouvetout attendent ici
    local on = g.sel == #g.P + 1
    lg.setColor(1, .88, .54); lg.rectangle("fill", 130, 415, 380, 40, 14); lg.setColor(on and { .98, .62, .2 } or { .42, .23, .11 }); lg.setLineWidth(on and 6 or 3); lg.rectangle("line", 130, 415, 380, 40, 14); lg.setLineWidth(1)
    lg.setFont(fonts.b); lg.setColor(PUR); local t = "Récupérer " .. (g.co > 1 and "mes " .. g.co or "mon"); local tw = fonts.b:getWidth(t); lg.print(t, 320 - (tw + 52) / 2, 419); pic("assets/trouve/colis.png", 320 + (tw + 52) / 2 - 44, 415, 44, 38)
    return
  end
  panel(170, 432, 300, 40, 14); DATA.btnBadge(206, 452, "A", 14); lg.setFont(fonts.m); lg.setColor(PUR); lg.print("choisir", 226, 440); DATA.btnBadge(346, 452, "B", 14); lg.setFont(fonts.m); lg.setColor(PUR); lg.print("fermer", 366, 440)
end
local function etalPress(b)
  if b == "b" or b == "start" then finish(); G.tone(1)
  elseif g.co > 0 and b == "dpdown" then g.sel = #g.P + 1; G.tone(1)
  elseif g.co > 0 and b == "dpup" and g.sel > #g.P then g.sel = math.ceil(#g.P / 2); G.tone(1)
  elseif b == "a" and g.sel > #g.P then g = nil; DATA.colisOpen()
  elseif g.sel > #g.P then return
  elseif b == "dpleft" then g.sel = (g.sel - 2) % #g.P + 1; G.tone(1) elseif b == "dpright" then g.sel = g.sel % #g.P + 1; G.tone(1)
  elseif b == "a" then local k, mm = g.P[g.sel], g.mm
    if k == "livres" then JO.livres(true) elseif k == "puzzles" then g = nil; DATA.puzzleShop() else finish(); DATA.kobBuyTicket(mm) end end
end

function JO.press(b) if not g then G.setScene("inside"); return end
  if g.m == "etal" then etalPress(b) elseif g.m == "livres" then livPress(b) elseif g.m == "theatre" then if b == "b" then finish(); G.tone(1) elseif b == "a" and g.t >= TE then JO.theatre() end else pouPress(b) end end
function JO.update(dt) if not g then return end
  if g.m == "etal" then return elseif g.m == "livres" then if g.tt then g.tt = g.tt + dt end elseif g.m == "theatre" then thUpdate(math.min(dt, .05)) else pouUpdate(math.min(dt, .05)) end end
function JO.drawUI() if not g then return end; if g.m == "etal" then etalDraw() elseif g.m == "livres" then livDraw() elseif g.m == "theatre" then thDraw() else pouDraw() end; lg.setColor(1, 1, 1) end
JO.g = function() return g end
return JO
end
