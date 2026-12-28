-- L'atelier de Myah : le cabanon a outils, la construction d'objets en bois
-- (scier, clouer, peindre avec la palette de la maison), et les cadeaux aux
-- habitants, installes sur l'ile le lendemain.
return function(G)
local DATA, img, fonts = G.DATA, G.img, G.fonts
local lg = love.graphics
local BR = {}
DATA.BR = BR
local W, H = 640, 480
local PUR = { 0.29, 0.16, 0.48 }
local PAL = DATA.decoPAL

-- ---------- la piece ----------
local ID = "cabanon"
DATA.houses[#DATA.houses + 1] = { id = ID, name = "L'atelier de Myah", door = { 712, 387 }, exit = { 698, 396 }, r = 10,
  img = "assets/cabanon.jpg", W = 1296, H = 864, K = 5, charScale = 1,
  floor = { { 592, 545 }, { 612, 496 }, { 712, 504 }, { 730, 532 }, { 820, 534 }, { 834, 562 }, { 912, 562 }, { 940, 552 }, { 1000, 556 }, { 1046, 582 }, { 1070, 598 }, { 650, 780 }, { 262, 612 }, { 362, 634 } },
  sexit = { 1012, 570 }, entry = { 925, 612 } }
G.D2.inside[ID] = { blocks = {} }
G.SPOTS[ID] = {
  { x = 480, y = 612, hx = 440, hy = 470, hr = 26, label = "A : bricoler à l'établi", act = "brico" },
  { x = 660, y = 520, hx = 690, hy = 400, hr = 22, label = "A : regarder l'étagère", act = "bricoShelf" },
}

-- ---------- les objets ----------
-- to : l'habitant ; x, y : emplacement sur l'ile ; h : hauteur ; z : zones a colorier ; n1 : clous
-- g : objets que Myah fabrique quand elle veut, sans demande (home, soin, plage, ile) ; hs : maison ou il est pose
-- fl : etage ; tb : pose sur un meuble ; ex : details peints qui arrivent avec cette zone ; bh : hauteur dans l'atelier
local O = {
  { k = "biblio", g = "home", hs = "home", fl = 1, flip = 1, n = "La bibliothèque cygne", x = 1166, y = 333, h = 82, rx = 26, bh = 280, ex = 1, z = { "Le cygne", "Le bec", "L'intérieur" }, nails = { { .08, .42 }, { .34, .47 }, { .87, .36 } } },
  { k = "poupees", g = "home", hs = "home", fl = 1, flip = 1, n = "La maison de poupées", x = 992, y = 298, h = 92, rx = 33, bh = 270, z = { "Le toit", "Les murs", "Les fenêtres et la porte" }, nails = { { .42, .03 }, { .72, .14 }, { .94, .4 } } },
  { k = "theatre", g = "home", hs = "home", fl = 1, flip = 1, m = true, n = "Le théâtre de marionnettes", x = 1086, y = 326, h = 112, rx = 34, bh = 290, z = { "Le cadre", "Les rideaux", "Les étoiles" }, nails = { { .1, .15 }, { .36, .3 }, { .9, .12 } } },
  { k = "nichoir", n = "La cabane à oiseaux", to = "gardien", who = "Yurii", x = 733, y = 128, h = 38, rx = 5, bh = 300, z = { "Le toit", "Les étoiles", "Le bois" }, nails = { { .62, .16 }, { .16, .42 }, { .86, .43 } },
    merci = { "Une cabane à oiseaux ! Oh, merci Myah, elle est magnifique !", "Je l'installe près de l'observatoire. Passe la voir demain !" } },
  { k = "mangeoire", n = "La mangeoire à oiseaux", to = "maman", who = "Maman", x = 365, y = 292, h = 36, rx = 4, bh = 300, z = { "Le toit", "Les graines", "Le bois" }, nails = { { .62, .16 }, { .16, .42 }, { .86, .43 } },
    merci = { "C'est toi qui as fabriqué cette mangeoire ? Ma chérie, je suis si fière de toi !", "Je la mets près du bassin. Demain, les oiseaux viendront nous dire bonjour !" } },
  { k = "niche", n = "La niche de Sukah", to = "chat", who = "Sukah", x = 667, y = 326, h = 32, rx = 12, bh = 220, z = { "Le toit", "La patte et le coussin", "Le bois" }, nails = { { .62, .24 }, { .12, .72 }, { .9, .71 } },
    merci = { "Sukah renifle la petite niche… Il ronronne très fort ! Elle lui plaît !", "Demain, elle sera installée près du puits." } },
  { k = "transat", n = "La chaise longue", to = "pecheur", who = "Zyno", x = 157, y = 427, h = 33, rx = 11, bh = 235, z = { "La toile", "Le coussin", "Le bois" }, nails = { { .63, .07 }, { .94, .15 }, { .56, .6 } },
    merci = { "Ho ho ! Une chaise longue rien que pour moi !", "Je l'installe au bout du quai, face à la mer. Je vais pêcher comme un roi !" } },
  { k = "cheval", hs = "ukai", fl = 0, m = true, n = "Le cheval à bascule", to = "kito", who = "Kito", ou = "à la maison Ukaï", x = 320, y = 681, h = 72, rx = 28, bh = 215, z = { "La selle", "La crinière", "Le bois" }, nails = { { .26, .14 }, { .45, .54 }, { .84, .72 } },
    merci = { "Dada ! Dada ! Kito tape dans ses mains et rit aux éclats.", "Demain, son petit cheval l'attendra à la maison Ukaï." } },
  { k = "jardiniere", n = "La jardinière fleurie", to = "soigneuse", who = "Lulia", x = 331, y = 253, h = 19, rx = 9, bh = 230, z = { "Le bac", "Les fleurs", "Les petites fleurs" }, nails = { { .09, .45 }, { .4, .58 }, { .92, .38 } },
    merci = { "Quelle jolie jardinière ! Les couleurs sont si gaies, merci Myah !", "Je la mets devant le poste de soin. Demain, elle accueillera tout le monde !" } },
  { k = "barque", hs = "museum", fl = 1, tb = true, n = "La barque fleurie", to = "juliana", who = "Yulia", ou = "au musée", x = 398, y = 318, h = 40, rx = 16, bh = 230, ex = 3, z = { "La coque", "Le bord", "Les fleurs" }, nails = { { .1, .5 }, { .9, .08 }, { .55, .45 } },
    merci = { "Oh, une petite barque pleine de fleurs ! Elle est adorable, merci Myah !", "Je la pose tout en haut, sur la grande caisse en bois. Monte la voir demain !" } },
  { k = "moulin", hs = "hall", fl = 0, tb = true, m = true, n = "Le petit moulin", to = "maima", who = "Maïmaï", ou = "sur le comptoir de Maïmaï", x = 581, y = 714, h = 70, wx = .84, rx = 20, bh = 295, z = { "La tour", "Le toit", "Les ailes" }, nails = { { .42, .1 }, { .14, .33 }, { .72, .34 } },
    merci = { "Un petit moulin avec des ailes qui tournent ! Quelle merveille, ma petite Myah !", "Je le pose sur mon comptoir. Viens le voir tourner demain !" } },
  { k = "porte", g = "soin", hs = "care", fl = 0, m = true, n = "Le portemanteau arbre", ou = "au poste de soin", x = 425, y = 668, h = 178, rx = 30, bh = 300, z = { "L'arbre", "Les feuilles", "Les oiseaux" }, nails = { { .27, .25 }, { .5, .17 }, { .8, .26 } } },
  { k = "banc", g = "plage", m = true, flip = 1, n = "Le banc de plage", ou = "sur la plage", x = 418, y = 420, h = 32, rx = 13, bh = 220, z = { "L'assise et le dossier", "Les pieds", "Le poisson" }, nails = { { .08, .3 }, { .34, .78 }, { .92, .56 } } },
  { k = "cabine", g = "plage", n = "La cabine de plage", ou = "sur la plage", x = 202, y = 362, h = 45, rx = 16, bh = 265, z = { "Les murs", "Le toit", "La porte et l'étoile" }, nails = { { .66, .16 }, { .08, .4 }, { .92, .36 } } },
  { k = "balancelle", g = "ile", n = "La balancelle", x = 285, y = 143, h = 84, hy = 1.5, rx = 18, bh = 260, z = { "Les pieds et le banc", "Le toit", "Le coussin" }, nails = { { .25, .2 }, { .79, .04 }, { .93, .24 } } },
  { k = "hotel", g = "ile", m = true, n = "L'hôtel à insectes", x = 575, y = 331, h = 27, rx = 9, bh = 265, z = { "Le toit", "Le bois", "Le papillon" }, nails = { { .66, .13 }, { .1, .36 }, { .9, .34 } } },
}
local GT = { home = "pour ta chambre", soin = "pour le poste de soin", plage = "pour la plage", ile = "pour l'île" }
local GP = { home = "dans ta chambre", soin = "au poste de soin", plage = "sur la plage", ile = "sur l'île" }
BR.O = O
local BY, FOR = {}, {}
for _, o in ipairs(O) do BY[o.k] = o; if o.to then FOR[o.to] = o end end
-- S.br : fait (a offrir), donne (installe demain), pose (sur l'ile) = { [objet] = { c1, c2, c3 } }
local function st()
  local S = G.S(); if not S then return nil end
  if type(S.br) ~= "table" then S.br = {} end
  S.br.bois = tonumber(S.br.bois) or 0
  for _, n in ipairs({ "fait", "donne", "pose", "cut" }) do if type(S.br[n]) ~= "table" then S.br[n] = {} end end
  local b = S.br   -- le banc etait pour Zyno : son cadeau est maintenant la chaise longue, le banc va sur la plage
  if b.fait.banc then b.donne.banc = b.fait.banc; b.fait.banc = nil end
  if b.ask and b.ask.k == "banc" then b.ask.k = "transat" end
  return b
end
BR.st = st
local function img2(p) local im = img("assets/brico/" .. p .. ".png"); return im end
-- dessine l'objet, pied au centre (x, y), hauteur h ; etape 1, 2 ou 3 ; c = couleurs choisies (0 = d'origine)
local function draw(k, step, c, x, y, h, a)
  local im = img2(k .. "_" .. step); if not im then return end
  local iw, ih = im:getDimensions(); local s = h / ih
  local r, g, b, a0 = lg.getColor()
  lg.setColor(r, g, b, (a or 1) * a0); lg.draw(im, x, y, 0, s, s, iw / 2, ih)
  if step == 3 and c then
    for i = 1, 3 do
      local p = PAL[c[i] or 0]
      if p then
        local z = img2(k .. "_z" .. i)
        if z then
          lg.setColor(r * p.c[1], g * p.c[2], b * p.c[3], (a or 1) * a0); lg.draw(z, x, y, 0, s, s, iw / 2, ih)
          if p.g then lg.setColor(1, 1, 1); DATA.glitterMask("assets/brico/" .. k .. "_z" .. i .. ".png", x - iw * s / 2, y - h, iw * s, h, p.c) end
        end
      end
    end
  end
  lg.setColor(r, g, b, a0)
end
BR.draw = draw
-- le choix des couleurs : le bois nu, avec seulement les parties deja choisies (-1 = pas choisie, 0 = couleur du modele)
local msh
local function masked(m, z, x, y, h, inv)   -- l'image peinte, seulement dans la zone (ou partout ailleurs : inv = 1)
  msh = msh or lg.newShader("extern Image m; extern float inv; vec4 effect(vec4 c, Image t, vec2 u, vec2 p) { vec4 q = Texel(t, u); return vec4(q.rgb, q.a * abs(inv - Texel(m, u).a)) * c; }")
  msh:send("m", z); msh:send("inv", inv); lg.setShader(msh); lg.setColor(1, 1, 1); local k = h / m:getHeight(); lg.draw(m, x, y, 0, k, k, m:getWidth() / 2, m:getHeight()); lg.setShader()
end
local function preview(k, c, x, y, h)
  draw(k, 2, nil, x, y, h)
  local m = img2(k .. "_3")
  local o = BY[k]
  if o.ex and m and c[o.ex] >= 0 then   -- les details qui n'existent que sur l'objet peint (feuilles, oeil)
    local z = { img2(k .. "_z1"), img2(k .. "_z2"), img2(k .. "_z3") }
    if z[1] and z[2] and z[3] then
      BR.exsh = BR.exsh or lg.newShader("extern Image a; extern Image b; extern Image d; vec4 effect(vec4 c, Image t, vec2 u, vec2 p) { vec4 q = Texel(t, u); return vec4(q.rgb, q.a * (1.0 - Texel(a, u).a) * (1.0 - Texel(b, u).a) * (1.0 - Texel(d, u).a)) * c; }")
      BR.exsh:send("a", z[1]); BR.exsh:send("b", z[2]); BR.exsh:send("d", z[3]); lg.setShader(BR.exsh); lg.setColor(1, 1, 1); local q = h / m:getHeight(); lg.draw(m, x, y, 0, q, q, m:getWidth() / 2, m:getHeight()); lg.setShader()
    end
  end
  if k == "jardiniere" and m and (c[2] >= 0 or c[3] >= 0) then local z = img2(k .. "_z1"); if z then masked(m, z, x, y, h, 1) end end   -- les tiges poussent avec les fleurs
  for i = 1, 3 do
    local z = c[i] >= 0 and img2(k .. "_z" .. i)
    if z and m then
      local iw, ih = z:getDimensions(); local s = h / ih; local p = PAL[c[i]]
      if p then
        lg.setColor(p.c); lg.draw(z, x, y, 0, s, s, iw / 2, ih)
        if p.g then lg.setColor(1, 1, 1); DATA.glitterMask("assets/brico/" .. k .. "_z" .. i .. ".png", x - iw * s / 2, y - h, iw * s, h, p.c) end
      else
        masked(m, z, x, y, h, 0)
      end
    end
  end
  lg.setColor(1, 1, 1)
end

-- ---------- sur l'ile ----------
function BR.left() return 2 - (st().achat or 0) end   -- deux achats par jour au comptoir de Maimai
function BR.newDay()
  local s = st(); if not s then return end
  s.achat = nil
  local n
  for k, c in pairs(s.donne) do s.pose[k] = c; n = BY[k] end
  s.donne = {}
  for i, t in ipairs(G.trees()) do if s.cut["t" .. i] then t.fruits, t.regrow = 5, 0 end end
  s.cut = {}   -- les arbres coupes ont repousse
  if n then BR.newsT = 5.5; BR.news = n end
end
local FOOT = { banc = { .08, .86, .35, .985, .93, .76 }, balancelle = { .07, .85, .4, .98, .93, .79 }, cheval = { .08, .82, .34, .98, .9, .72 }, niche = { .04, .83, .49, .98, .97, .81 }, cabine = { .05, .84, .41, .985, .94, .8 }, barque = { .12, .82, .5, .98, .88, .77 }, hotel = { .1, .87, .42, .985, .89, .82 }, moulin = { .04, .92, .5, .985, .83, .9 }, jardiniere = { .05, .86, .41, .985, .94, .8 }, transat = { .07, .82, .43, .985, .95, .72 }, porte = { .17, .91, .5, .99, .85, .91 }, poupees = { .04, .86, .37, .985, .9, .79 }, theatre = { .09, .88, .4, .985, .94, .83 }, biblio = { .06, .87, .39, .985, .95, .82 }, nichoir = { .38, .97, .5, .99, .62, .97 }, mangeoire = { .38, .97, .5, .99, .62, .97 } }
local function now() return love.timer.getTime() end
local function foot3(o)   -- l'ombre suit les pieds de l'objet, jamais d'objet qui flotte
  local f, im = FOOT[o.k], img2((o.k == "moulin" and "moulinb" or o.k) .. "_3"); if not f or not im then return end
  local w = o.h / (o.hy or 1) * im:getWidth() / im:getHeight() * (o.wx or 1); local sx = o.flip and -1 or 1
  local P = {}
  for _, q in ipairs({ { f[1], f[2] }, { f[3], f[4] }, { f[5], f[6] }, { f[1] + f[5] - f[3], f[2] + f[6] - f[4] } }) do P[#P + 1] = o.x + (q[1] - .5) * w * sx; P[#P + 1] = o.y + (q[2] - 1) * o.h end
  lg.setLineJoin("bevel"); for _, u in ipairs({ .17, .08 }) do lg.setColor(.12, .07, .03, .1); lg.setLineWidth(w * u); lg.polygon("line", P) end
  lg.setLineWidth(1); lg.setColor(.12, .07, .03, .2); lg.polygon("fill", P); lg.setColor(1, 1, 1)
end
-- le moulin : la tour, puis les ailes qui tournent (vues de trois quarts : le cercle est un peu ecrase)
local MT
local function mill(c, x, y, h)
  local a = img2("moulina_3"); if not a then return end
  draw("moulinb", 3, c and { c[1], c[2], 0 }, x, y, h)
  local k = h / 638; local t = now() * .7; local C, S = math.cos(t), math.sin(t); local ux, uy, vx, vy = 135, -196, 148, 133; local D = ux * vy - vx * uy
  local px, py, qx, qy = ux * C + vx * S, uy * C + vy * S, vx * C - ux * S, vy * C - uy * S
  MT = MT or love.math.newTransform()
  lg.push(); lg.translate(x - 429 * k / 2 + 264 * k, y - h + 219 * k); lg.scale(k)
  MT:setMatrix((px * vy - qx * uy) / D, (qx * ux - px * vx) / D, 0, 0, (py * vy - qy * uy) / D, (qy * ux - py * vx) / D, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1); lg.applyTransform(MT)
  draw("moulina", 3, c and { 0, 0, c[3] }, -264 + 214.5, -219 + 638, 638); lg.pop()
end
local function pic(n, x, y, w, h) local im = img2(n); if im then lg.draw(im, x, y, 0, w / im:getWidth(), h / im:getHeight()) end end
-- quelqu'un d'assis ; reperes : les pixels de l'image du siege (web)
local SITP = { banc = { s = .35, a = { 756, 1104 }, p = { 212, 290 }, w = 426, h = 485, W = 1506, H = 1707, im = "duo_banc" }, balancelle = { s = .212, a = { 488, 1115 }, p = { 262, 537 }, w = 425, h = 771, W = 1160, H = 1668, im = "romi_bal" }, cheval = { s = .3, a = { 664, 1262 }, p = { 264, 167 }, w = 444, h = 438, W = 1319, H = 1691, im = "kito_cheval" } }
local function seatImg(o, c, x, y, w, h) lg.push(); lg.translate(x, y); lg.scale(1, o.hy or 1); draw(o.k, 3, c, w / 2, h / (o.hy or 1), h / (o.hy or 1)); lg.pop() end
local function sitDraw(o, c, x, y)
  local q = SITP[o.k]; local k = o.h / q.h; local w, h = q.W * q.s, q.H * q.s; local X, Y = q.p[1] - q.a[1] * q.s, q.p[2] - q.a[2] * q.s; local t = now()
  lg.push(); lg.translate(x - q.w * k / 2, y - o.h); lg.scale(k)
  if o.k == "cheval" then lg.translate(215, 520); lg.rotate(math.sin(t * 3) * .075); lg.translate(-215, -520); pic("kito_jambe", X, Y, w, h) end   -- le cheval se balance
  seatImg(o, c, 0, 0, q.w, q.h); local dx = 0
  if o.k == "balancelle" then   -- le siege bouge doucement, le cadre reste immobile
    dx = math.sin(t * 1.6) * 5
    lg.stencil(function() lg.polygon("fill", 148, 333, 255, 307.5, 330, 225, 322, 393, 205, 663, 176, 600); lg.polygon("fill", 322, 393, 362, 435, 366, 555, 205, 663) end, "replace", 1); lg.setStencilTest("greater", 0)
    seatImg(o, c, dx, dx * .35, q.w, q.h); lg.setStencilTest()
  end
  pic(q.im, X + dx, Y + dx * .35 + (o.k == "banc" and math.sin(t * 1.4) * 1.2 or 0), w, h)
  lg.pop()
end
local function zynoDraw(o, c)   -- Zyno peche assis, au bout du quai
  local k = o.h / 462; local S = .38; local w, h = 1545 * S, 1470 * S; local X, Y = 262 - 830 * S, 296 - 1165 * S; local t = now(); local b = math.sin(t * 1.5) * 1.2; local r, g, bl, a = lg.getColor()
  lg.push(); lg.translate(o.x - 210 * k, o.y - 462 * k); lg.scale(k)
  local tx, ty = X + 6 * S, Y + 232 * S + b; local fx, fy = tx - 120, 500 + math.sin(t * 1.9) * 5
  lg.setColor(1, 1, 1, .55); lg.setLineWidth(3); lg.ellipse("line", fx, fy + 6, 20 + 6 * math.sin(t * 1.9), 7)
  lg.setColor(.98, .98, .96, .85); local L = {}; for i = 0, 10 do local u = i / 10; L[#L + 1] = (1 - u) ^ 2 * tx + 2 * u * (1 - u) * (tx - 95) + u * u * fx; L[#L + 1] = (1 - u) ^ 2 * ty + 2 * u * (1 - u) * (ty + 130) + u * u * (fy - 12) end; lg.line(L)
  lg.setColor(1, 1, 1); lg.arc("fill", fx, fy, 10, 0, math.pi); lg.setColor(.89, .25, .18); lg.arc("fill", fx, fy, 10, math.pi, math.pi * 2); lg.setLineWidth(1); lg.setColor(r, g, bl, a)
  pic("zyno_aile", X, Y + b, w, h); draw("transat", 3, c, 210.5, 462, 462); pic("zyno_assis", X, Y + b, w, h)
  lg.stencil(function() for _, T in ipairs(love.math.triangulate(202, 268, 202, 303, 222, 312, 262, 296, 345, 258, 350, 232, 330, 226)) do lg.polygon("fill", T) end end, "replace", 1); lg.setStencilTest("greater", 0)
  draw("transat", 3, c, 210.5, 462, 462); lg.setStencilTest(); lg.pop()   -- l'accoudoir passe devant lui
end
local PAP = { { { 1, .82, .25 }, 0 }, { { 1, .62, .77 }, 2.1 }, { { .56, .82, 1 }, 4.2 } }
local function paps(x, y, h)   -- l'hotel a insectes attire trois petits papillons, le jour
  if DATA.clock > 400 then return end
  for _, p in ipairs(PAP) do
    local t = now() * .55 + p[2]; local bx, by = x + math.cos(t) * 15 + math.sin(t * 2.3) * 4, y - h * .75 + math.sin(t * 1.7) * 9; local f = .25 + .75 * math.abs(math.sin(now() * 9 + p[2]))
    lg.setColor(p[1]); for d = -1, 1, 2 do lg.ellipse("fill", bx + d * 1.25 * f, by - .6, 1.3 * f, 1.5); lg.ellipse("fill", bx + d * f, by + .9, .9 * f, 1) end; lg.setColor(.29, .18, .11); lg.rectangle("fill", bx - .25, by - 1.5, .5, 3)
  end
end
-- ---------- qui s'assoit : Zyno sur sa chaise longue, Romi sur la balancelle, Lila et Nijan sur le banc ----------
local SEAT = { pecheur = { "transat", 140, 425 }, romi = { "balancelle", 275, 150, { [2] = 1, [3] = 1 } }, lila = { "banc", 410, 428, { [5] = 1, [6] = 1 } }, frere = { "banc", 401, 422, { [5] = 1, [6] = 1 } } }
local function seg() return math.min(6, math.floor(DATA.clock / 70) + 1) end
local function seatOk(o, sg) local q, s = SEAT[o.d.k], st(); if not q or not s or not s.pose[q[1]] or DATA.party or DATA.clock >= 420 then return end; if q[4] and (not q[4][sg] or G.wants(o.d)) then return end; return q end
function BR.seatDest(o, sg) local q = seatOk(o, sg); if q and q[4] then return { "ponton", q[2], q[3] } end end
function BR.seat(o)   -- vrai s'il est assis (il ne bouge plus)
  local q = seatOk(o, seg()); o.sit = nil
  if not q or o.eveRoute or o.pendingIn or (q[4] and not o.ponton) then return false end
  local p = G.player; local d = math.sqrt((o.x - q[2]) ^ 2 + (o.y - q[3]) ^ 2)
  if d < 17 then o.x, o.y, o.sit, o.moving, o.route, o.clearing, o.visitTransit, o.seatN = q[2], q[3], q[1], false, nil, nil, nil, 0; return true end
  if not o.clearing then
    o.seatN = (o.seatN or 0) + 1
    if o.seatN > 3 and (G.place() or math.abs(p.x - o.x) + math.abs(p.y - o.y) > 260 and math.abs(p.x - q[2]) + math.abs(p.y - q[3]) > 260) then o.x, o.y = q[2], q[3]; return true end
    local r = G.routeFind(o.x, o.y, q[2], q[3], true); if r then o.route, o.ri, o.clearing, o.visitTransit = r, 1, true, true end
  end
  return false
end
local function who(k) for _, o in ipairs(DATA.npcList()) do if o.d.k == k then return o end end end
BR.who = who
local function sat(k) local o = who(k); return o and o.sit and not o.house and not o.eveRoute and not DATA.party and DATA.clock < 420 and o or nil end
local function full(k) if k == "banc" then return sat("lila") and sat("frere") elseif k == "balancelle" then return sat("romi") elseif k == "transat" then return sat("pecheur") end end
local function rides() local s, o = st(), who("kito"); return s and s.pose.cheval and o and o.house == "ukai" and (DATA.clock >= 420 or DATA.dimanche()) and not o.abed and DATA.clock < DATA.DO.PETIT and not DATA.party and o or nil end   -- le soir, Kito joue sur son cheval jusqu'au coucher
function BR.hides(o) return o.sit and SEAT[o.d.k] and full(o.sit) and sat(o.d.k) and true or o.d.k == "kito" and rides() == o end
function BR.sync()   -- le cheval et le portemanteau prennent la place : les habitants passent ailleurs
  local s = st(); if not s then return end
  local w, c, e = DATA.inWP.ukai_w, DATA.inWP.care, DATA.eveHome.poggi
  local a = s.pose.cheval and { 440, 715 } or { 350, 680 }; if w[1][1] ~= a[1] or (c[5][1] == 560) ~= (s.pose.porte ~= nil) then DATA.inReset() end   -- trajets a recalculer
  w[1][1], w[1][2] = a[1], a[2]; if s.pose.cheval then e[2], e[3] = 385, 735 else e[2], e[3] = 350, 680 end
  local b = s.pose.porte and { 560, 860 } or { 430, 680 }; c[5][1], c[5][2] = b[1], b[2]
  local k = who("kito")
  if k and k.house == "ukai" then
    if rides() then k.ride = true; k.x, k.y = BY.cheval.x, BY.cheval.y elseif k.ride then k.ride = nil; k.x, k.y = DATA.eveHome.kito[2], DATA.eveHome.kito[3] end
  end
end
local function light() local a1 = math.max(0, math.min(1, (DATA.clock - 340) / 80)); local a2 = math.max(0, math.min(1, (DATA.clock - 470) / 90)); local wm = a1 * (1 - a2); lg.setColor(1 - 0.18 * wm - 0.42 * a2, 1 - 0.3 * wm - 0.34 * a2, 1 - 0.42 * wm - 0.08 * a2) end
local function put(o, c, sitter)   -- l'objet a sa place, avec ou sans quelqu'un dessus
  lg.push(); lg.translate(o.x, o.y); if o.flip then lg.scale(-1, 1) end; if o.wx then lg.scale(o.wx, 1) end
  if o.k == "moulin" then mill(c, 0, 0, o.h) elseif sitter then sitDraw(o, c, 0, 0) else lg.scale(1, o.hy or 1); draw(o.k, 3, c, 0, 0, o.h / (o.hy or 1)) end
  lg.pop()
end
function BR.addWorld(list)
  local s = st(); if not s then return end
  for k, c in pairs(s.pose) do
    local o = BY[k]
    if o and not o.hs then list[#list + 1] = { y = o.y, f = function()
      foot3(o); light()
      if k == "transat" and full(k) then zynoDraw(o, c) else put(o, c, SITP[k] and full(k)) end
      if k == "hotel" then paps(o.x, o.y, o.h) end
      if k == "balancelle" and full(k) then   -- Romi fredonne
        for j = 0, 1 do local u = (now() * .35 + j * .5) % 1; lg.setColor(j == 1 and { .48, .31, .75 } or { .89, .38, .6 }); local r, g, b = lg.getColor(); lg.setColor(r, g, b, math.sin(u * math.pi) * .9)
          local x, y = o.x + 16 + math.sin(u * 6 + j * 2) * 4, o.y - o.h * .72 - u * 18; lg.ellipse("fill", x, y, 1.7, 1.3); lg.setLineWidth(.7); lg.line(x + 1.4, y, x + 1.4, y - 6, x + 3.6, y - 4.6); lg.setLineWidth(1) end
      end
      lg.setColor(1, 1, 1)
    end } end
  end
end
function BR.ground()   -- pres du potager, l'abri dessine sur la carte laisse place a des buissons pour la balancelle
  local s = st(); if not s or not s.pose.balancelle then return end
  local function p(n, a) if a > 0 then lg.setColor(1, 1, 1, a); pic(n, 620 / 2576 * 917, 230 / 1439 * 512, 300 / 2576 * 917, 200 / 1439 * 512) end end
  p("coin_map", 1); p("coin_map_coucher", math.max(0, math.min(1, (DATA.clock - 340) / 80))); p("coin_map_nuit", math.max(0, math.min(1, (DATA.clock - 470) / 90))); lg.setColor(1, 1, 1)
end
function BR.addHouse(list, pl)
  local s = st(); if not s then return end
  for k, c in pairs(s.pose) do local o = BY[k]
    if o and o.hs == pl.id and k ~= "moulin" then list[#list + 1] = { y = o.y, f = function() if not o.tb then foot3(o) end; lg.setColor(1, 1, 1); put(o, c, k == "cheval" and rides()); lg.setColor(1, 1, 1) end } end
  end
end
function BR.onCounter() local s = st(); local c = s and s.pose.moulin; if c then lg.setColor(1, 1, 1); put(BY.moulin, c); lg.setColor(1, 1, 1) end end   -- pose sur le comptoir : dessine avec lui
function BR.blocks(x, y)   -- Myah contourne l'objet, sans jamais rester coincee
  local s = st(); if not s then return false end
  local p, pl = G.player, G.place()
  for k in pairs(s.pose) do
    local o = BY[k]
    if o and not o.tb and o.hs == (pl and pl.id or nil) and (not pl or (o.fl == 1) == (pl.up and true or false)) then
      local function e(px, py)
        if k == "cheval" then return ((px - o.x) / 48) ^ 2 + ((py - o.y + 24) / 42) ^ 2 end   -- personne ne marche sur Kito
        if pl then return ((px - o.x) / (o.rx * 1.05)) ^ 2 + ((py - o.y + o.rx * .3) / (o.rx * .5)) ^ 2 end
        return ((px - o.x) / o.rx) ^ 2 + ((py - o.y + 1) / (o.rx * 0.45)) ^ 2
      end
      if e(x, y) < 1 and e(x, y) < e(p.x, p.y) then return true end
    end
  end
  return false
end
-- les jouets de la chambre : A tout pres pour jouer
for _, q in ipairs({ { "biblio", "A : lire une histoire" }, { "poupees", "A : la maison de poupées" }, { "theatre", "A : voir le spectacle" } }) do
  local o = BY[q[1]]
  table.insert(G.SPOTS.home, { x = o.x, y = o.y + 14, hx = o.x, hy = o.y - 30, hr = 20, up = true, label = q[2], act = q[1], off = function() local s = st(); return not (s and s.pose[q[1]]) end })
end

-- ---------- de temps en temps, un habitant demande un objet (une demande a la fois) ----------
local DEM = {
  nichoir = { "Myah ! Les oiseaux de l'observatoire n'ont pas de maison pour la nuit.", "Tu pourrais leur fabriquer une cabane à oiseaux, dans ton atelier ?" },
  mangeoire = { "Ma chérie, les petits oiseaux tournent autour du bassin : je crois qu'ils ont faim.", "Tu veux bien me fabriquer une mangeoire, dans ton atelier ?" },
  niche = { "Sukah gratte une planche et te regarde avec de grands yeux…", "On dirait qu'il voudrait une petite niche bien à lui !" },
  transat = { "Ho ho, moussaillon ! Mes vieilles jambes fatiguent, à force de pêcher debout au bout du quai.", "Tu me fabriquerais une chaise longue, dans ton atelier ?" },
  barque = { "Myah, la grande caisse en bois, tout en haut du musée, est bien vide.", "Tu me fabriquerais une petite barque fleurie à poser dessus, dans ton atelier ?" },
  moulin = { "Bonjour ma petite Myah ! Il manque quelque chose de gai sur mon comptoir.", "Tu me fabriquerais un petit moulin dont les ailes tournent, dans ton atelier ?" },
  cheval = { "Kito fait « Dada ! Dada ! » en sautant sur place.", "Il aimerait un cheval à bascule ! Tu peux en fabriquer un dans ton atelier." },
  jardiniere = { "Bonjour Myah ! L'entrée du poste de soin est un peu triste.", "Tu me fabriquerais une jardinière fleurie, dans ton atelier ?" },
}
-- la demande arrive pendant un appel ; Zyno, Yurii, Kito et Sukah ne telephonent pas : quelqu'un le fait pour eux
local TEL = {
  nichoir = { "juliana", "Yulia", "Coucou Myah, c'est Yulia ! Yurii s'inquiète : les oiseaux de l'observatoire n'ont pas de maison pour la nuit.", "Tu pourrais lui fabriquer une cabane à oiseaux, dans ton atelier ?" },
  mangeoire = { "maman", "Maman", "Ma chérie, c'est Maman ! Les petits oiseaux tournent autour du bassin : je crois qu'ils ont faim.", "Tu veux bien me fabriquer une mangeoire, dans ton atelier ?" },
  niche = { "maman", "Maman", "Ma puce, c'est Maman ! Sukah s'est encore endormi dans mon panier à linge…", "Si tu lui fabriquais une petite niche bien à lui, dans ton atelier ?" },
  transat = { "maima", "Maïmaï", "Coucou Myah, c'est Maïmaï ! Ce pauvre Zyno a mal aux jambes, à force de pêcher debout au bout du quai.", "Tu pourrais lui fabriquer une chaise longue, dans ton atelier ?" },
  barque = { "juliana", "Yulia", "Coucou Myah, c'est Yulia ! La grande caisse en bois, tout en haut du musée, est bien vide.", "Tu me fabriquerais une petite barque fleurie à poser dessus, dans ton atelier ?" },
  moulin = { "maima", "Maïmaï", "Coucou Myah, c'est Maïmaï ! Il manque quelque chose de gai sur mon comptoir.", "Tu me fabriquerais un petit moulin dont les ailes tournent, dans ton atelier ?" },
  cheval = { "kykah", "Kykah", "Allô Myah, c'est Kykah ! Kito crie « Dada ! Dada ! » toute la journée.", "Tu lui fabriquerais un cheval à bascule, dans ton atelier ?" },
  jardiniere = { "soigneuse", "Lulia", "Bonjour Myah, ici Lulia ! L'entrée du poste de soin est un peu triste.", "Tu me fabriquerais une jardinière fleurie, dans ton atelier ?" },
}
local function low(o) return o.n:sub(1, 1):lower() .. o.n:sub(2) end
local function askDone(o) G.say("Nouvelle quête secondaire : " .. low(o) .. " ! Il te faut 1 bois et ton atelier.", 5) end
function BR.telNext(ok)   -- un habitant va appeler : a-t-il une demande ? renvoie qui appelle
  local s = st(); if not s or s.ask or not BR.openOk() or DATA.party or (s.der and math.random() < 0.35) then return end
  local S = G.S(); if (S.telDay or 0) < (s.nx or 0) then return end
  for _, v in pairs(S.quest or {}) do if v == "active" then return end end
  local L, N = {}, {}
  for _, o in ipairs(O) do if o.to and not s.fait[o.k] and not s.donne[o.k] and o.k ~= s.der and ok(TEL[o.k][1]) then L[#L + 1] = o; if not s.pose[o.k] then N[#N + 1] = o end end end
  if #N > 0 then L = N end
  if #L == 0 then return end
  local o = L[math.random(#L)]; s.ask = { k = o.k }; G.saveGame(); return TEL[o.k][1]
end
function BR.telLines(who)   -- au telephone : sa demande, s'il en a une
  local s = st(); local o = s and s.ask and BY[s.ask.k]
  if not o or s.ask.vu or not BR.openOk() or TEL[o.k][1] ~= who then return end
  s.ask.vu = true; G.saveGame(); local t = TEL[o.k]
  return s.pose[o.k] and { "Allô Myah, c'est " .. t[2] .. " ! Tout le monde adore ton cadeau : " .. low(o) .. ".", "Tu en ferais un" .. (o.m and " autre" or "e autre") .. ", avec de nouvelles couleurs ?" } or { t[3], t[4] }, function() askDone(o) end
end
local function askSay(who)
  local s = st(); local o = s and s.ask and BY[s.ask.k]
  if not o or o.to ~= who or s.ask.vu or not BR.openOk() or DATA.party then return false end
  s.ask.vu = true; G.saveGame()
  G.openDialog(o.who, s.pose[o.k] and { "Tu te souviens de ton cadeau ? Tout le monde l'adore !", "Tu en ferais un" .. (o.m and " autre" or "e autre") .. ", avec de nouvelles couleurs ?" } or DEM[o.k],
    function() askDone(o) end)
  return true
end

-- ---------- offrir ----------
function BR.offer(who, after)   -- vrai si un cadeau est propose
  local o, s = FOR[who], st()
  if not o or not s or not s.fait[o.k] or DATA.party then return askSay(who) end
  G.openDialog(o.who, { "Tu offres " .. o.n:sub(1, 1):lower() .. o.n:sub(2) .. " à " .. o.who .. " ?" }, nil, { "Oui, je l'offre !", "Pas maintenant" }, function(i)
    if i == 1 then
      s.donne[o.k] = s.fait[o.k]; s.fait[o.k] = nil; 
      local dem = s.ask and s.ask.k == o.k
      if dem then
        local S = G.S(); s.ask = nil; s.der = o.k; s.nx = (S.telDay or 0) + 2
        S.inv.coconut = (S.inv.coconut or 0) + 3; S.inv.shell = (S.inv.shell or 0) + 5
      end
      G.saveGame(); G.tone(3)
      G.openDialog(o.who, o.merci, dem and function() G.say("Mission réussie ! Tu reçois 3 noix de coco et 5 coquillages.", 5) end or nil)
    elseif after then after() end
  end)
  return true
end
function BR.notes(rows)
  local s = st(); if not s then return end
  local a = s.ask and BY[s.ask.k]
  if a and BR.openOk() and not s.fait[a.k] then
if not s.ask.vu then rows[#rows + 1] = { title = "Quête secondaire", needs = {}, text = "Rappelle " .. TEL[a.k][2] .. " : elle a quelque chose à te demander." }
    else rows[#rows + 1] = { title = "Quête secondaire", needs = {}, text = a.n .. ", à fabriquer pour " .. a.who .. "." .. (s.bois < 1 and " Il te faut 1 bois." or "") } end
  end
  for _, o in ipairs(O) do if s.fait[o.k] then rows[#rows + 1] = { title = "Un cadeau pour " .. o.who, needs = {}, text = o.n .. (o.m and " est prêt." or " est prête.") .. " Va l'offrir !" } end end
end
function BR.spot(sp)
  if sp.act == "brico" then BR.open(); return true
  elseif sp.act == "biblio" then DATA.JO.livres(); return true
  elseif sp.act == "poupees" then DATA.JO.poupees(); return true
  elseif sp.act == "theatre" then DATA.JO.theatre(); return true
  elseif sp.act == "counter" then
    local mm; for _, o in ipairs(G.npcs()) do if o.d.k == "maima" and o.house == "hall" then mm = o end end
    if not mm then DATA.JO.etal(); return true end
    G.openDialog("Maïmaï", { "Bonjour ma petite ! Que veux-tu faire ?" }, nil, { "Parler avec Maïmaï", "Voir la boutique", "Au revoir" }, function(i)
      if i == 1 then G.talkTo(mm) elseif i == 2 then DATA.JO.etal() end
    end)
    return true
  elseif sp.act == "bricoShelf" then G.openDialog("L'étagère", { "Des pots de peinture de toutes les couleurs, des graines, et une lanterne qui éclaire doucement le cabanon.", "Tout ce qu'il faut pour fabriquer de beaux cadeaux !" }); return true end
end

-- ---------- le bois : couper un arbre fruitier, 3 par jour au plus ----------
local MAXCUT = 3
local TX = { banana = 0.48, plantain = 0.48, coconut = 0.485, mango = 0.51 }
local function idx(t) for i, q in ipairs(G.trees()) do if q == t then return i end end end
-- l'atelier et la hache arrivent apres la quete principale (tout de suite en Balade) ; une partie qui bricolait deja les garde
function BR.openOk()
  local S = G.S(); if not S then return false end
  if G.balade() or S.endingSeen then return true end
  local b = S.br; if type(b) ~= "table" then return false end
  if b.ok then return true end
  local y = (tonumber(b.bois) or 0) > 0 or (b.ask and b.ask.vu)
  for _, n in ipairs({ "fait", "donne", "pose" }) do if type(b[n]) == "table" and next(b[n]) then y = true end end
  if y then b.ok = 1 end
  return y and true or false
end
function BR.axeOk() return not G.place() and BR.openOk() end
function BR.axeTick(dt)
  BR.axT = (BR.axT or 0) - dt; if BR.axT > 0 then return end; BR.axT = 0.5
  if G.tool() == "axe" and not BR.openOk() then G.setTool("hand") end
  if not G.quiet() or DATA.party or DATA.telRinging() or not BR.openOk() then return end
  local s = st(); if not s or s.hache then return end
  s.hache = 1; G.saveGame(); G.tone(3)
  G.say((G.balade() and "Voici ta petite hache !" or "Ton atelier est ouvert, et voici ta petite hache !") .. " L1 / R1 pour la prendre, puis coupe du bois.", 7)
end
local CH = { 0, .08, .16, .25, .36, .43, .55, .63 }
function BR.chopPose()   -- trois coups de hache, l'arbre tombe, puis un saut de joie avec la buche (comme le web)
  local t = BR.fall and BR.fall.t or 9
  if t < 2.1 then local u, k = t % .7, 1; while k < 8 and CH[k + 1] <= u do k = k + 1 end; return "walkaxe", "chop" .. k end
  if t < 3.2 then return "walkaxe", "right0" end
  return "walkaxe", "log" .. (1 + math.min(7, math.floor((t - 3.2) / .2)))
end
function BR.isCut(t) local s = st(); return s and s.cut["t" .. idx(t)] and true or false end
function BR.askCut(t)
  local s = st(); if not s or BR.fall then return true end
  if BR.isCut(t) then G.say("Cet arbre a été coupé. Il aura repoussé demain !", 3); return true end
  local n = 0; for _ in pairs(s.cut) do n = n + 1 end
  if n >= MAXCUT then G.say("Déjà 3 arbres coupés aujourd'hui. On laisse les autres pousser pour préserver l'île !", 5); return true end
  G.openDialog("Couper du bois", { "Couper cet arbre pour bricoler ? (" .. n .. " sur " .. MAXCUT .. " aujourd'hui)" }, nil, { "Oui, je le coupe !", "Non, je le laisse" }, function(i)
    if i ~= 1 then return end
    local p = G.player; local sd, w = p.x < t.x and 1 or -1, nil
    for _, k in ipairs({ sd, -sd }) do if not w and G.walk(t.x - k * 13, t.y + 2) then w = { t.x - k * 13, t.y + 2 }; sd = k end end
    p.moving = false; p.dir = sd > 0 and "right" or "left"; p.act = { kind = "chop", t = 0, dur = 1e9, hitAt = 1e9 }
    BR.fall = { t = 0, tree = t, k = 0, side = sd, fx = {}, a = { p.x, p.y }, w = w }
  end)
  return true
end
function BR.near(r)
  local best, bd = nil, r or 28
  for _, t in ipairs(G.trees()) do local d = math.sqrt((t.x - G.player.x) ^ 2 + (t.y - G.player.y) ^ 2); if d < bd + (t.kind == "plantain" and 8 or 0) then best, bd = t, d end end
  return best
end
function BR.worldUpdate(dt)
  BR.axeTick(dt)
  local f = BR.fall; if not f then return end
  f.t = f.t + dt
  if f.w and f.t < .5 then local u = math.min(1, f.t / .25); G.player.x = f.a[1] + (f.w[1] - f.a[1]) * u; G.player.y = f.a[2] + (f.w[2] - f.a[2]) * u end
  local function chips(n, up) for _ = 1, n do f.fx[#f.fx + 1] = { x = f.tree.x, y = f.tree.y - 7, vx = (math.random() - 0.5) * 50, vy = -math.random() * (up or 30) - 8, t = 0, d = 0.6 + math.random() * 0.4, r = 0.7 + math.random() } end end
  if f.k < 3 and f.t > f.k * 0.7 + 0.44 then f.k = f.k + 1; chips(7); G.tone(1) end
  if f.t > 2.9 and not f.boom then f.boom = true; chips(16, 14); G.tone(2) end
  for i = #f.fx, 1, -1 do local p = f.fx[i]; p.t = p.t + dt; p.x = p.x + p.vx * dt; p.y = p.y + p.vy * dt; p.vy = p.vy + 90 * dt; if p.t > p.d then table.remove(f.fx, i) end end
  if f.t > 5 then
    if G.player.act and G.player.act.kind == "chop" then G.player.act = nil; G.player.dir = "down" end
    local s = st(); s.cut["t" .. idx(f.tree)] = true; s.bois = s.bois + 1; f.tree.fruits = 0; BR.fall = nil; G.tone(3); G.saveGame()
    G.say("Bois +1 ! (" .. s.bois .. " en réserve) L'arbre aura repoussé demain.", 4.5)
  end
end
-- la souche (bas du tronc), et l'arbre qui tombe ; vrai si l'arbre est dessine ici
function BR.drawTree(t, k)
  local f = BR.fall; if f and f.tree ~= t then f = nil end
  if not f and not BR.isCut(t) then return false end
  local im = img("extra/trees/" .. t.kind .. "_bare.png"); if not im then return false end
  local w, h = im:getDimensions(); local cut = math.floor(h * 0.86); local r, g, b, a = lg.getColor()
  BR.tq = BR.tq or {}; local q = BR.tq[t.kind]
  if not q then q = { lg.newQuad(0, cut, w, h - cut, w, h), lg.newQuad(0, 0, w, cut, w, h) }; BR.tq[t.kind] = q end
  local cx, top = t.x + (TX[t.kind] - 0.5) * w * k, t.y + 1 - (h - cut) * k
  lg.draw(im, q[1], t.x, top, 0, k, k, w / 2, 0)
  local down = f and f.t > 2
  if not f or down then
    local rx = w * k * 0.062
    lg.setColor(0.42 * r, 0.27 * g, 0.15 * b, a); lg.ellipse("fill", cx, top, rx + 0.5, rx * 0.5 + 0.4)
    lg.setColor(0.93 * r, 0.78 * g, 0.53 * b, a); lg.ellipse("fill", cx, top, rx - 0.3, rx * 0.5 - 0.2)
    lg.setColor(0.72 * r, 0.52 * g, 0.31 * b, a); lg.setLineWidth(0.35); lg.ellipse("line", cx, top, rx * 0.55, rx * 0.26); lg.setLineWidth(1)
  end
  if f then
    local u = math.max(0, math.min(1, (f.t - 2) / 0.9)); local rot = down and f.side * u * u * 1.45 or (f.k > 0 and f.t < f.k * 0.7 - 0.06) and math.sin(f.t * 40) * 0.014 or 0
    lg.setColor(r, g, b, a * (f.t > 3 and math.max(0, 1 - (f.t - 3) / 0.7) or 1))
    lg.draw(im, q[2], cx, top, rot, k, k, TX[t.kind] * w, cut)
    for _, p in ipairs(f.fx) do lg.setColor(0.93, 0.78, 0.52, 1 - p.t / p.d); lg.circle("fill", p.x, p.y, p.r) end
  end
  lg.setColor(1, 1, 1); return true
end

-- ---------- le mini-jeu ----------
local g
function BR.open() g = { ph = "menu", sel = BR.last or 1, t = 0, fx = {} }; G.setScene("brico"); G.tone(2) end
local function puff(x, y, n, c, up)
  for _ = 1, n do g.fx[#g.fx + 1] = { x = x, y = y, vx = (math.random() - 0.5) * 170, vy = -math.random() * (up or 120) - 20, t = 0, d = 0.5 + math.random() * 0.4, r = 1.5 + math.random() * 2.5, c = c } end
end
local DUST, GOLD = { 0.93, 0.78, 0.52 }, { 1, 0.86, 0.35 }
local HITS, STROKES, BRUSH = 3, 8, 6
local function phase(p) g.ph = p; g.t = 0; g.n = 0; g.a = 0 end
local function uniq() if not BR.uniq then BR.uniq, BR.canon = DATA.uniqueColors(PAL) end return BR.uniq end
local PER = 10
function BR.press(b)
  if not g then G.setScene("inside"); return end
  local o = O[g.sel]
  local A = b == "a"
  if g.ph == "menu" then
    if b == "b" then G.setScene("inside"); g = nil; G.tone(1); return end
    local s0 = g.sel
    if b == "dpright" then g.sel = g.sel % #O + 1 elseif b == "dpleft" then g.sel = (g.sel - 2) % #O + 1
    elseif b == "dpdown" then g.sel = g.sel + 3 <= #O and g.sel + 3 or (g.sel - 1) % 3 + 1
    elseif b == "dpup" then g.sel = g.sel > 3 and g.sel - 3 or #O - (#O - g.sel) % 3
    elseif b == "rightshoulder" then g.sel = (math.floor((g.sel - 1) / 6) + 1) * 6 < #O and (math.floor((g.sel - 1) / 6) + 1) * 6 + 1 or 1
    elseif b == "leftshoulder" then local p = math.floor((g.sel - 1) / 6); g.sel = (p > 0 and p - 1 or math.floor((#O - 1) / 6)) * 6 + 1 end
    if g.sel ~= s0 then G.tone(1) end
    if A and st().bois < 1 then G.tone(1); g.msg = 4; return end
    if A then BR.last = g.sel; g.c = { -1, -1, -1 }; g.last = nil; phase("saw"); G.tone(2) end
    return
  end
  if b == "b" and g.ph ~= "done" then
    if g.ph == "color" then phase("menu") else phase("menu") end
    G.tone(1); return
  end
  if g.wait then return end
  if g.ph == "saw" then
    local d = b == "dpleft" and -1 or b == "dpright" and 1 or A and -(g.last or 1) or nil
    if d and d ~= g.last then
      g.last = d; g.n = g.n + 1; g.a = 1; puff(316, 306, 9, DUST, 70); G.tone(1)
      if g.n >= STROKES then g.wait = 0.9; g.next = "nail"; puff(316, 316, 22, DUST, 190); G.tone(3) end
    end
  elseif g.ph == "nail" and A and (g.a or 0) < 0.35 then
    g.n = g.n + 1; g.a = 1; G.tone(2); g.hit = true
    if g.n >= #o.nails * HITS then g.wait = 1.0; g.next = "color" end
  elseif g.ph == "paint" and A then
    g.n = g.n + 1; g.a = 1; G.tone(1)
    if g.n >= BRUSH then g.wait = 0.8; g.next = "fini"; puff(320, 230, 26, GOLD, 200); G.tone(3) end
  elseif g.ph == "color" then
    local U = uniq(); g.zi = g.zi or 1; g.ci = g.ci or 0
    if b == "leftshoulder" then g.zi = (g.zi - 2) % 3 + 1; G.tone(1)
    elseif b == "rightshoulder" then g.zi = g.zi % 3 + 1; G.tone(1)
    elseif b == "dpright" then g.ci = math.min(#U, g.ci + 1) elseif b == "dpleft" then g.ci = math.max(0, g.ci - 1)
    elseif b == "dpdown" then g.ci = math.min(#U, g.ci + PER) elseif b == "dpup" then g.ci = math.max(0, g.ci - PER)
    elseif A then g.c[g.zi] = g.ci == 0 and 0 or U[g.ci]; puff(185, 260, 8, g.ci == 0 and DUST or PAL[U[g.ci]].c, 120); G.tone(2)
    elseif b == "start" or b == "y" then
      local m; for i = 3, 1, -1 do if g.c[i] < 0 then m = i end end
      if m then g.zi = m; G.tone(1) else phase("paint"); G.tone(2) end   -- toutes les parties choisies : on peint
    end
  elseif g.ph == "done" and (A or b == "b") and g.t > 0.5 then phase("menu"); G.tone(1) end
end
function BR.update(dt)
  if not g then return end
  if g.msg then g.msg = g.msg - dt; if g.msg <= 0 then g.msg = nil end end
  g.t = g.t + dt; g.a = math.max(0, (g.a or 0) - dt * 4.5)
  if g.ph == "nail" and g.hit and g.a < 0.55 then
    g.hit = nil; local o = O[g.sel]; local ni = math.floor((g.n - 1) / HITS) + 1; local q = g.pos and g.pos[ni]; if q then puff(q[1], q[2], 5, GOLD, 70) end
  end
  for i = #g.fx, 1, -1 do local p = g.fx[i]; p.t = p.t + dt; p.x = p.x + p.vx * dt; p.y = p.y + p.vy * dt; p.vy = p.vy + 420 * dt; if p.t > p.d then table.remove(g.fx, i) end end
  if g.wait then g.wait = g.wait - dt; if g.wait <= 0 then g.wait = nil; if g.next == "fini" then
    local s, o = st(), O[g.sel]; s.bois = math.max(0, s.bois - 1); s[not o.g and "fait" or o.g == "home" and "pose" or "donne"][o.k] = { g.c[1], g.c[2], g.c[3] }; G.saveGame(); phase("done"); puff(320, 200, 40, GOLD, 240); G.tone(3)
  else phase(g.next) end
  if g.ph == "color" then g.zi, g.ci = 1, 0 end end end
end
local function tool(name, x, y, h, rot, ox, oy)
  local im = img2(name); if not im then return end
  local s = h / im:getHeight(); lg.setColor(1, 1, 1); lg.draw(im, x, y, rot or 0, s, s, (ox or 0.5) * im:getWidth(), (oy or 0.5) * im:getHeight())
end
local function panel(x, y, w, h, r) lg.setColor(1, 0.97, 0.9, 0.96); lg.rectangle("fill", x, y, w, h, r or 14); lg.setColor(0.6, 0.45, 0.75); lg.setLineWidth(3); lg.rectangle("line", x, y, w, h, r or 14); lg.setLineWidth(1) end
local function title(t) panel(96, 8, 448, 40, 16); lg.setFont(fonts.b); lg.setColor(PUR); lg.printf(t, 90, 14, 460, "center") end
local function foot(t) panel(20, 440, 600, 34, 16); lg.setFont(fonts.m); lg.setColor(PUR); lg.printf(t, 20, 446, 600, "center") end
local function bar(n, m)
  local w = 26; local x = 320 - m * w / 2
  for i = 1, m do lg.setColor(i <= n and { 0.45, 0.75, 0.35 } or { 1, 0.97, 0.9, 0.85 }); lg.circle("fill", x + (i - 0.5) * w, 68, 9); lg.setColor(0.35, 0.22, 0.1); lg.setLineWidth(2); lg.circle("line", x + (i - 0.5) * w, 68, 9); lg.setLineWidth(1) end
end
local function shadow(x, y, w) lg.setColor(0.2, 0.1, 0.05, 0.28); lg.ellipse("fill", x, y - 4, w, w * 0.2); lg.setColor(1, 1, 1) end
function BR.drawUI()
  local bg = img("assets/brico/etabli.jpg")
  lg.setColor(1, 1, 1); if bg then lg.draw(bg, 0, 0, 0, W / bg:getWidth(), H / bg:getHeight()) end
  if not g then return end
  local o, s = O[g.sel], st()
  if g.ph == "menu" then
    lg.setColor(0.15, 0.08, 0.05, 0.35); lg.rectangle("fill", 0, 0, W, H)
    local pg = math.floor((g.sel - 1) / 6); title("L'atelier de Myah   " .. (pg + 1) .. " / " .. math.ceil(#O / 6))
    lg.setColor(1, 0.97, 0.9, 0.96); lg.rectangle("fill", 556, 8, 76, 40, 16); lg.setColor(1, 1, 1)
    local tb = img2("tas_nichoir"); if tb then local k = math.min(30 / tb:getHeight(), 34 / tb:getWidth()); lg.draw(tb, 580, 28, 0, k, k, tb:getWidth() / 2, tb:getHeight() / 2) end   -- le tas tient a gauche, le chiffre a droite
    local nb = tostring(s.bois); local f = fonts.b:getWidth(nb) <= 28 and fonts.b or fonts.s
    lg.setFont(f); lg.setColor(PUR); lg.printf(nb, 598, 28 - f:getHeight() / 2, 31, "center")
    for i = pg * 6 + 1, math.min(#O, pg * 6 + 6) do
      local q = O[i]; local x, y = 18 + ((i - 1) % 3) * 204, 58 + math.floor((i - 1 - pg * 6) / 3) * 190
      lg.setColor(1, 0.97, 0.9, 0.97); lg.rectangle("fill", x, y, 196, 182, 14)
      lg.setColor(i == g.sel and { 0.95, 0.6, 0.15 } or { 0.6, 0.45, 0.75 }); lg.setLineWidth(i == g.sel and 5 or 2); lg.rectangle("line", x, y, 196, 182, 14); lg.setLineWidth(1)
      local c = s.fait[q.k] or s.donne[q.k] or s.pose[q.k]
      lg.setColor(1, 1, 1); draw(q.k, 3, c, x + 98, y + 116, 104)
      lg.setFont(fonts.s); lg.setColor(PUR); lg.printf(({ mangeoire = "La mangeoire", theatre = "Le théâtre", biblio = "La bibliothèque", poupees = "Maison de poupées", porte = "Le portemanteau" })[q.k] or q.n, x + 3, y + 121, 190, "center")
      local txt, col = q.g and GT[q.g] or "pour " .. tostring(q.who), { 0.5, 0.4, 0.6 }
      if s.fait[q.k] then txt, col = "à offrir à " .. q.who .. " !", { 0.85, 0.4, 0.1 }
      elseif s.donne[q.k] then txt, col = q.m and "installé demain" or "installée demain", { 0.25, 0.45, 0.8 }
      elseif s.ask and s.ask.k == q.k then txt, col = q.who .. " l'attend !", { 0.85, 0.4, 0.1 }
      elseif s.pose[q.k] and q.g then txt, col = GP[q.g], { 0.25, 0.6, 0.25 }
      elseif s.pose[q.k] then txt, col = (q.m and "offert à " or "offerte à ") .. q.who, { 0.25, 0.6, 0.25 } end
      lg.setColor(col); lg.printf(txt, x + 3, y + 151, 190, "center")
    end
    foot("A : fabriquer     L1 / R1 : page     B : fermer")
    if g.msg then
      panel(70, 170, 500, 130, 18); lg.setFont(fonts.b); lg.setColor(PUR); lg.printf("Il te faut du bois !", 80, 182, 480, "center")
      lg.setFont(fonts.m); lg.printf("Prends ta hache (L1 / R1), va près d'un arbre fruitier et appuie sur A. 3 arbres par jour, pour préserver l'île.", 86, 216, 468, "center")
    end
    return
  end
  local h = o.bh
  if g.ph == "saw" then
    title("Scie la planche !"); bar(g.n, STROKES)
    local done = g.n >= STROKES
    local gap = done and (1 - (g.wait or 0) / 0.9) * 26 or 0
    local X, Y, k = 140, 250, 360 / 435   -- la planche est couchee en travers, la scie suit le trait de coupe
    local function P(x, y) return X + x * k, Y + y * k end
    local function pl(n, x) local im = img2("planche_" .. n); if im then lg.setColor(1, 1, 1); lg.draw(im, x, Y, 0, 360 / im:getWidth(), 149 / im:getHeight()) end end
    shadow(320, 402, 165)
    if done then pl("g", X - gap); pl("d", X + gap) else pl("e", X) end
    if not done and g.n > 0 then
      local u = g.n / STROKES; local ax, ay = P(262, 6); local bx, by = P(186, 127); local cx, cy = P(213, 159)
      local v, w = math.min(1, u / 0.75), math.max(0, (u - 0.75) * 4)
      lg.setColor(0.25, 0.12, 0.05); lg.setLineWidth(3.5); lg.line(ax, ay, ax + (bx - ax) * v, ay + (by - ay) * v)
      if w > 0 then lg.line(bx, by, bx + (cx - bx) * w, by + (cy - by) * w) end
      lg.setLineWidth(1)
    end
    if not done then local d = (g.last or 1) * (1 - 2 * (g.a or 0)) * 26; local mx, my = P(228, 60); tool("scie", mx + d * 0.54, my - d * 0.84 + g.n * 2, 180, -0.35, 0.46, 0.715) end
    foot("Gauche puis droite (ou A) pour scier    B : retour")
  elseif g.ph == "nail" then
    title("Plante les clous !"); bar(g.n, #o.nails * HITS)
    local im = img2(o.k .. "_1"); local w = im and im:getWidth() * h / im:getHeight() or h
    shadow(320, 420, w * 0.5); lg.setColor(1, 1, 1); draw(o.k, 1, nil, 320, 420, h)
    if g.n >= #o.nails * HITS then lg.setColor(1, 1, 1); draw(o.k, 2, nil, 320, 420, h, 1 - (g.wait or 0)) end
    g.pos = {}
    local cur = math.floor(g.n / HITS) + 1
    if (g.a or 0) > 0.2 then cur = math.floor((g.n - 1) / HITS) + 1 end
    for i, q in ipairs(o.nails) do
      local x, y = 320 - w / 2 + q[1] * w, 420 - h + q[2] * h
      local k = math.max(0, math.min(HITS, g.n - (i - 1) * HITS)) / HITS
      g.pos[i] = { x, y }
      local left = (1 - k) * 34
      if left > 1 then   -- le clou depasse et s'enfonce
        local cx, cy, cw, ch = x - 6, y - left - 8, 64, left + 8
        tool("clou", x, y - left + 34, 46, -0.72, 0, 1)
        lg.setColor(1, 1, 1)
      else lg.setColor(0.62, 0.62, 0.65); lg.ellipse("fill", x, y, 5, 3.4); lg.setColor(0.25, 0.2, 0.2); lg.ellipse("line", x, y, 5, 3.4) end
    end
    local q = g.pos[cur]
    if q and not g.wait then
      local a = g.a or 0; local swing = a > 0.5 and (1 - a) * 2 or a * 2   -- descend puis remonte
      if a == 0 then lg.setColor(1, 0.9, 0.4, 0.5 + 0.4 * math.sin(g.t * 5)); lg.setLineWidth(3); lg.circle("line", q[1], q[2] - 12, 24); lg.setLineWidth(1) end
      tool("marteau", q[1] - 58, q[2] + 40 - (1 - swing) * 14, 118, -0.55 * (1 - swing) + 0.12, 0.05, 0.95)
    end
    foot("A : taper avec le marteau    B : retour")
  elseif g.ph == "paint" then
    title("Passe la peinture !"); bar(g.n, BRUSH)
    local im = img2(o.k .. "_3"); local w = im and im:getWidth() * h / im:getHeight() or h
    shadow(320, 420, w * 0.5); lg.setColor(1, 1, 1); draw(o.k, 2, nil, 320, 420, h)
    local u = math.min(1, (g.n - (g.a or 0)) / BRUSH); local x0 = 320 - w / 2
    if u > 0 then lg.setScissor(math.floor(x0 * BR.scx()), 0, math.max(1, math.floor(w * u * BR.scx())), lg.getHeight()); lg.setColor(1, 1, 1); draw(o.k, 3, g.c, 320, 420, h); lg.setScissor() end
    for i, c in ipairs({ "pot1", "pot2", "pot3" }) do tool(c, 62 + (i - 1) * 6 + (i == 3 and 470 or 0), 300 + (i - 1) * 54 - (i == 3 and 40 or 0), 92) end
    if not g.wait then tool("pinceau", x0 + w * u + 6, 420 - h * (0.45 + 0.28 * math.sin(g.t * 3 + g.n * 2)), 120, 0.1, 0.05, 0.9) end
    foot("A : donner un coup de pinceau    B : retour")
  elseif g.ph == "color" then
    title("Choisis tes couleurs !")
    local hh = h * 0.95
    shadow(178, 412, hh * 0.36); lg.setColor(1, 1, 1); preview(o.k, g.c, 178, 412, hh)
    panel(340, 58, 288, 372)
    lg.setFont(fonts.b); lg.setColor(PUR); lg.printf(o.z[g.zi], 345, 66, 278, "center")
    lg.setFont(fonts.s); lg.setColor(0.5, 0.4, 0.6); lg.printf("L1 / R1 : changer de partie", 345, 98, 278, "center")
    for i = 1, 3 do local p = PAL[g.c[i]]; lg.setColor(p and p.c or g.c[i] == 0 and { 0.8, 0.65, 0.45 } or { 1, 1, 1 }); lg.circle("fill", 484 + (i - 2) * 34, 136, 11); lg.setColor(i == g.zi and { 0.95, 0.6, 0.15 } or { 0.5, 0.4, 0.6 }); lg.setLineWidth(i == g.zi and 4 or 2); lg.circle("line", 484 + (i - 2) * 34, 136, 12); lg.setLineWidth(1) end
    local U = uniq()
    for pos = 0, #U do
      local x, y = 364 + (pos % PER) * 26.6, 172 + math.floor(pos / PER) * 29
      if pos == 0 then lg.setColor(1, 1, 1); lg.circle("fill", x, y, 9); lg.setColor(0.8, 0.3, 0.3); lg.setLineWidth(2); lg.line(x - 6, y + 6, x + 6, y - 6); lg.setColor(0.45, 0.35, 0.6); lg.circle("line", x, y, 9); lg.setLineWidth(1)
      else DATA.ornateSwatch(x, y, 11, PAL[U[pos]].c, PAL[U[pos]].g) end
      if pos == g.ci then lg.setColor(0.95, 0.6, 0.15); lg.setLineWidth(3); lg.circle("line", x, y, 14); lg.setLineWidth(1) end
    end
    lg.setFont(fonts.b); lg.setColor(0.2, 0.55, 0.25); lg.printf((g.c[1] < 0 or g.c[2] < 0 or g.c[3] < 0) and "START : suivant" or "START : peindre !", 345, 392, 278, "center")
    foot("Flèches : couleur    A : choisir    L1/R1 : partie")
  elseif g.ph == "done" then
    title("Bravo Myah !")
    local pop = math.min(1, g.t * 3); pop = 1 + 0.12 * math.sin(pop * math.pi)
    shadow(320, 392, h * 0.4); lg.setColor(1, 1, 1); draw(o.k, 3, g.c, 320, 392, h * 0.95 * pop)
    panel(70, 398, 500, 74); lg.setFont(fonts.m); lg.setColor(PUR); lg.printf(o.n .. (o.m and " est prêt !" or " est prête !") .. "\n" .. (o.g == "home" and "Monte à l'étage pour jouer !" or o.g and "Demain, tu " .. (o.m and "le" or "la") .. " verras " .. GP[o.g] .. "." or "Va l'offrir à " .. o.who .. ".") .. "   A : continuer", 74, 408, 492, "center")
  end
  for _, p in ipairs(g.fx) do lg.setColor(p.c[1], p.c[2], p.c[3], 1 - p.t / p.d); lg.circle("fill", p.x, p.y, p.r) end
  lg.setColor(1, 1, 1)
end
function BR.scx() return lg.getWidth() / W end
BR.g = function() return g end
return BR
end
