-- L'heure du dodo (Bebelita 2026-12-28) : 20h30 pour Kito, le plus petit, 21h pour tous les autres.
-- Chacun dort dans son lit, avec les images et les places de la version web. Ceux qui n'ont pas de lit
-- dans les decors sont rentres se coucher. La nuit de la fete du Cygne, personne ne dort.
return function(G)
local DATA, img, lg = G.DATA, G.img, love.graphics
local DO = {}
DATA.DO = DO
DO.PETIT, DO.TOUS = 420 + 1.5 / 12 * 380, 420 + 2 / 12 * 380   -- 20h30 et 21h dans l'horloge du jeu
-- lit : maison, image, x et y du visage, largeur, angle, retourne, couleur, y dans la profondeur
local LIT = {
  maman = { "home", "rose", 554, 150, 124, .04, 1, { "litP", 560, 200 }, 297.1 }, kahn = { "home", "kahn", 497, 176, 130, .04, 1, { "litP", 560, 200 }, 297.2 },
  frere = { "home", "bleu", 835.6, 97.4, 108, .06, 1, { "litE", 885, 120 }, 283 },
  kito = { "ukai", "kito", 932, 237, 59, -.105, 1, nil, 240 }, poggi = { "ukai", "poggi", 560, 150, 122, .04, 1, { .718, .604, .839 }, 241 }, kykah = { "ukai", "kykah", 516, 172, 116, .04, 1, { .718, .604, .839 }, 242 },
  lila = { "ukai", "lila", 818, 172, 104, .05, 1, { .89, .604, .58 }, 243 }, romi = { "ukai", "romi", 521, 418, 108, .08, 1, { .498, .702, .678 }, 470 },
  pecheur = { "cabin", "pecheur", 570, 358, 190, -.05, -1, { .812, .478, .4 }, 440 },
}
local LITK = {   -- l'ile Koala
  okai = { "kmk1", "k_okai", 716, 420, 150, 0, -1, { .72, .36, .26 }, 470 }, kev = { "kmk1", "k_kev", 326, 424, 118, 0, -1, { .55, .68, .6 }, 471 },
  tomba = { "kmk3", "k_tomba", 280, 372, 118, 0, -1, { .55, .68, .6 }, 420 }, nuna = { "kmk2", "k_nuna", 606, 240, 112, 0, -1, { .56, .62, .36 }, 270 },
  maia = { "kdisp", "k_maia", 640, 262, 128, 0, 1, { .86, .52, .32 }, 300 },
}
DO.LIT, DO.LITK = LIT, LITK
DO.FG = { 466, 138 }   -- le devant des lits de la maison Ukai
local function d2(a, b, c, d) return math.sqrt((a - c) ^ 2 + (b - d) ^ 2) end
function DO.heure(k) return DATA.clock >= (k == "kito" and DO.PETIT or DO.TOUS) and not DATA.party end
function DO.dort(k) for _, o in ipairs(G.npcs()) do if o.d.k == k then return o.abed or false end end return false end
function DO.ferme(id) return id == "hall" and DO.heure("maima") and "Maïmaï dort. Reviens demain, dès 07:00 !" or id == "kmk5" and DO.heure("koki") and "Koki dort. Reviens demain, dès 07:00 !" or nil end
local function pose(o, l)
  o.abed, o.house, o.moving, o.row = true, l and l[1] or "_dodo", false, 0
  o.route, o.eveRoute, o.pendingIn, o.clearing, o.ponton, o.going, o.sit, o.ride = nil, nil, nil, nil, nil, nil, nil, nil
end
local function adulte()   -- quelqu'un veille sur Kito a la maison Ukai
  if DATA.adulteUkai() then return true end
  local pl, p = G.place(), G.player()
  for _, o in ipairs(G.npcs()) do if o.d.k == "poggi" and (o.house and o.house ~= (pl and pl.id) or not o.house and (pl or d2(o.x, o.y, p.x, p.y) > 170)) then
    local h = DATA.eveHome.poggi; o.house, o.x, o.y, o.up, o.route, o.eveRoute, o.pendingIn, o.clearing, o.ponton, o.moving = h[1], h[2], h[3], h[4], nil, nil, nil, nil, nil, false; return true end end
  return false
end
function DO.tick()
  local pl, p = G.place(), G.player()
  for _, o in ipairs(G.npcs()) do
    if o.d.k == "kito" and not o.abed and DO.heure("kito") then   -- Kito n'est jamais seul : il ne va au lit que si papa ou maman est la
      if adulte() then
        if pl and pl.id == o.house and o.house ~= "ukai" and G.dire then G.dire("C'est l'heure du dodo : Kito rentre se coucher.") end
        pose(o, LIT.kito)
      end
    elseif not o.abed and DO.heure(o.d.k) then
      local l = LIT[o.d.k]
      if l and o.house == l[1] then pose(o, l)   -- deja chez lui : au lit
      elseif o.house and not (pl and pl.id == o.house) then pose(o, l)
      elseif not o.house and (pl or d2(o.x, o.y, p.x, p.y) > 170) then pose(o, l) end   -- encore en chemin, hors de la vue de Myah
    end
  end
  for _, o in ipairs(DATA.KO.NL) do
    if not o.ko then
      if DO.heure(o.k) then
        if not o.abed and (o.house ~= (pl and pl.id) or LITK[o.k] and LITK[o.k][1] == o.house or o.house == "kobhak" and d2(o.x, o.y, p.x, p.y) > 330) then
          o.jour = { o.house, o.x, o.y }; o.abed, o.house, o.ac, o.moving, o.row = true, LITK[o.k] and LITK[o.k][1] or "_dodo", nil, false, 0
        end
      elseif o.abed then o.house, o.x, o.y = o.jour[1], o.jour[2], o.jour[3]; o.abed, o.jour = nil, nil end
    end
  end
end
local function couche()   -- ceux qui dorment dans ce lieu
  local pl, L = G.place(), {}; if not pl then return L end
  for _, o in ipairs(G.npcs()) do if o.abed and o.house == pl.id and LIT[o.d.k] then L[#L + 1] = { o.d.k, LIT[o.d.k], o.d.who } end end
  for _, o in ipairs(DATA.KO.NL) do if o.abed and o.house == pl.id and LITK[o.k] then L[#L + 1] = { o.k, LITK[o.k], o.d.who } end end
  return L
end
function DO.pres()   -- Myah est tout pres d'un lit : le nom de celui qui dort
  local pl, p = G.place(), G.player(); if not pl then return end
  local b, m
  for _, q in ipairs(couche()) do local l = q[2]
    local haut = l[4] < 330 and pl.id ~= "cabin"
    if (haut or q[1] == "tomba" or l[1] == "kmk1") == (pl.up or false) or pl.id == "kmk2" and pl.up then
      local d = d2(l[3], l[4] + 60, p.x, p.y); if d < 105 and (not m or d < m) then b, m = q[3], d end
    end
  end
  return b and (b:match("^[^,]+") or b)
end
local function un(k, l)
  local t = love.timer.getTime(); local im = img("assets/dodo/" .. l[2] .. ".png"); if not im then return end
  lg.push(); lg.translate(l[3], l[4]); lg.rotate(l[6]); lg.scale(l[7], 1 + .012 * math.sin(t * 1.6 + l[3])); lg.setColor(.94, .94, .94)
  if k == "kito" then local s = 61.2 / (im:getWidth() / 1.1); lg.draw(im, 0, 0, 0, s, s, im:getWidth() / 2, im:getHeight() / 2)
  else
    local w = l[5]; local s = w / im:getWidth(); lg.draw(im, -w * .3125, -w * 416 / 576 * .452, 0, s, s)
    local c = l[8]; if type(c[1]) == "string" then c = DATA.litCouleur(c[1], c[2], c[3]) end
    local dr = img("assets/dodo/" .. (l[2]:sub(1, 2) == "k_" and "c2" or "c1") .. ".png")
    if dr then lg.setColor(c[1] * .94, c[2] * .94, c[3] * .94); lg.draw(dr, -w * .3125, -w * 416 / 576 * .452, 0, w / dr:getWidth(), w / dr:getWidth()) end
  end
  lg.pop(); lg.setColor(1, 1, 1)
end
local function zz(l)   -- petits Z qui montent
  local t = love.timer.getTime(); lg.setFont(G.fonts().b)
  for i = 0, 2 do local u = (t * .28 + i / 3 + l[3] * .01) % 1; lg.setColor(1, 1, 1, math.sin(u * math.pi) * .9); lg.print("z", l[3] - 8 + u * 14 + i * 4, l[4] - 34 - u * 40, 0, .5 + i * .16, .5 + i * .16) end
  lg.setColor(1, 1, 1)
end
local function devant(n, x, y) local im = img("assets/dodo/" .. n .. ".png"); if im then lg.setColor(1, 1, 1); lg.draw(im, x, y) end end
function DO.addDraw(list)
  local C, pl = couche(), G.place(); if #C == 0 then return end
  local a = DATA.lieAct
  for _, q in ipairs(C) do local k, l = q[1], q[2]
    list[#list + 1] = { y = k == "frere" and a and a.bunk and 441.5 or l[9], f = function() un(k, l); if k == "frere" then DATA.litEchelle() end end }
    list[#list + 1] = { y = 9000, f = function() zz(l) end }
  end
  if pl.id == "ukai" then
    list[#list + 1] = { y = 240.5, f = function() devant("ukai_lits", DO.FG[1], DO.FG[2]) end }
    list[#list + 1] = { y = 243.5, f = function() devant("ukai_mont", 581, 110) end }
    list[#list + 1] = { y = 470.5, f = function() devant("ukai_mont", 581, 110) end }
  end
end
return DO
end
