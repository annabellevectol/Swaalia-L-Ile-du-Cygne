-- La fete du Cygne : la plage decoree le soir de la fete, l'ile decoree toute la journee (images de Bebelita, memes places que la version web).
return function(DATA, love, T)
local lg = love.graphics
local F = {}
DATA.FETE = F
local R = { 200, 266, 336, 189 }   -- le morceau de carte repeint
F.my = { 392.5, 443 }              -- Myah arrive ici
F.gk = { 482, 393 }                -- Gaikin, invite d'honneur, sous l'arche
F.at = { kahn = { 369, 374 }, maman = { 337.5, 408 }, romi = { 441, 377 }, juliana = { 395, 392.5 }, gardien = { 415, 401 }, maima = { 381, 413 }, poggi = { 270, 392 },
  lila = { 396, 421 }, frere = { 425, 423.5 }, kykah = { 521, 422 }, soigneuse = { 496, 424 }, pecheur = { 357, 433 }, kito = { 464, 433 } }
-- calques : nom, x, y, largeur, hauteur, profondeur
local L = { { "fond", 206.5, 289.9, 154.7, 78.7, 330 }, { "table", 254.9, 326.8, 82.7, 57.9, 372 }, { "arche", 406.7, 325.1, 129.3, 84.7, 372 }, { "torche", 400.5, 342.8, 5.6, 35.1, 377 }, { "tambour", 420.2, 364.7, 27.9, 31.7, 396 }, { "feu", 438.6, 391, 31.8, 26.1, 414 },
  { "pan1", 382.3, 357.4, 18.3, 18.5, 375 }, { "pan2", 310.5, 386.5, 19.3, 17.7, 403 }, { "pan3", 358.5, 387.3, 19.8, 18.9, 405 }, { "lan1", 354.8, 348, 8.1, 13.2, 361 }, { "lan2", 327.6, 377.8, 8.2, 13.6, 391 } }
-- lumieres : x, y, rayon
local LUM = { { 209, 330, 22 }, { 358, 318, 22 }, { 403, 345, 22 }, { 217, 338, 14 }, { 260, 304, 14 }, { 313, 309, 14 }, { 352, 329, 14 }, { 416, 350, 14 }, { 359, 355, 14 }, { 332, 385, 14 }, { 454, 402, 52 } }
-- ce que Myah contourne le soir de la fete : pieds du buffet, de la table et des tambours, puis des ronds { x, y, rx, ry }
local BL = { { { 225, 343 }, { 231, 354 }, { 271, 341 }, { 264, 331 } }, { { 257, 361 }, { 280, 385 }, { 335, 353 }, { 312, 338 } }, { { 420, 386 }, { 421, 397 }, { 434, 398 }, { 448, 391 }, { 448, 383 }, { 434, 383 } } }
local FEU = { 312, 392, 15, 8 }   -- le petit feu du jour
local RO = { { 454, 409, 17, 9 }, { 460, 384, 4, 3 }, { 502, 407, 4, 3 }, { 391, 373, 7, 4 }, { 320, 401, 7, 4 }, { 368, 403, 7, 4 } }
-- places reglees sur la carte de la console
-- decors du jour de fete : nom, x, y du pied, hauteur, suspendu ; p : cache le soir, la plage a les siens
local CY = { { "cy_fanions", 363, 316, 52, p = true }, { "cy_lanterne", 461, 112, 20, true }, { "cy_lanterne", 521, 130, 20, true }, { "cy_lanterne", 432, 184, 17, true }, { "cy_arche", 666, 390, 66 }, { "cy_ballons", 650, 334, 60 },
  { "cy_feu", 312, 396, 24, p = true }, { "cy_couronne", 619, 322, 40 } }
local KOB = { { "kob_fanions", 660, 440, 60 }, { "kob_lanterne", 480, 300, 24, true }, { "kob_lanterne", 640, 290, 22, true }, { "kob_lanterne", 870, 330, 24, true }, { "kob_arche", 560, 470, 74 }, { "kob_table", 470, 610, 50 },
  { "kob_ballons", 800, 480, 62 }, { "kob_feu", 545, 645, 32 }, { "kob_couronne", 405, 605, 46 }, { "kob_stand", 840, 625, 58 } }
-- petites images rangees dans assets/fete/petits.bin : debut, longueur
local IDX = { cy_arche = { 0, 86892 }, cy_ballons = { 86892, 51249 }, cy_couronne = { 138141, 69949 }, cy_fanions = { 208090, 30508 },
  cy_feu = { 238598, 80659 }, cy_lanterne = { 319257, 52198 }, kob_arche = { 371455, 78675 }, kob_ballons = { 450130, 49109 },
  kob_couronne = { 499239, 76878 }, kob_fanions = { 576117, 29841 }, kob_feu = { 605958, 80393 }, kob_lanterne = { 686351, 66382 },
  kob_stand = { 752733, 76576 }, kob_table = { 829309, 83561 }, pl_arche_coucher = { 912870, 165809 }, pl_arche_nuit = { 1078679, 170406 },
  pl_feu_coucher = { 1249085, 27543 }, pl_feu_nuit = { 1276628, 27682 }, pl_fond_coucher = { 1304310, 220546 }, pl_fond_nuit = { 1524856, 219667 },
  pl_lan1_coucher = { 1744523, 5442 }, pl_lan1_nuit = { 1749965, 5409 }, pl_lan2_coucher = { 1755374, 5614 }, pl_lan2_nuit = { 1760988, 5622 },
  pl_pan1_coucher = { 1766610, 15572 }, pl_pan1_nuit = { 1782182, 15693 }, pl_pan2_coucher = { 1797875, 15824 }, pl_pan2_nuit = { 1813699, 15801 },
  pl_pan3_coucher = { 1829500, 17022 }, pl_pan3_nuit = { 1846522, 17089 }, pl_table_coucher = { 1863611, 117531 }, pl_table_nuit = { 1981142, 116827 },
  pl_tambour_coucher = { 2097969, 30553 }, pl_tambour_nuit = { 2128522, 30373 }, pl_torche_coucher = { 2158895, 7667 }, pl_torche_nuit = { 2166562, 7801 } }
local C = {}
local function im1(n)
  if not IDX[n] then return T.img("assets/fete/" .. n .. ".png") end
  if C[n] == nil then
    local ok, r = pcall(function()
      local f = love.filesystem.newFile("assets/fete/petits.bin"); f:open("r"); f:seek(IDX[n][1]); local t = f:read(IDX[n][2]); f:close()
      return lg.newImage(love.filesystem.newFileData(t, n .. ".png"))
    end)
    C[n] = ok and r or false
  end
  return C[n] or nil
end
local function nuit() return math.max(0, math.min(1, (DATA.clock - 470) / 90)), math.max(0, math.min(1, (DATA.clock - 340) / 80)) end
function F.jour() return T.S() and (DATA.party or DATA.feteOn() and DATA.balDay() >= 6) and true or false end   -- toute la journee de la fete
local function pose(n, x, y, w, h)   -- du coucher de soleil a la nuit, en fondu comme la carte
  local a = nuit()
  local function un(k, al) local im = im1("pl_" .. n .. k); if im then lg.setColor(1, 1, 1, al); lg.draw(im, x, y, 0, w / im:getWidth(), h / im:getHeight()) end end
  if a < 1 then un("coucher", 1) end
  if a > 0 then un("nuit", a) end
  lg.setColor(1, 1, 1)
end
local function item(e, clair)   -- un decor pose au sol, ou une lanterne suspendue qui se balance doucement
  local im = im1(e[1]); if not im then return end
  local x, y, h = e[2], e[3], e[4]; local k = h / im:getHeight(); local w = im:getWidth() * k; local t = love.timer.getTime()
  local a2, a1 = nuit(); local wm = a1 * (1 - a2); if clair or e[5] or e[1]:find("feu") then a2, wm = 0, 0 end   -- ce qui eclaire reste clair la nuit
  local r, g, b = 1 - 0.18 * wm - 0.42 * a2, 1 - 0.3 * wm - 0.34 * a2, 1 - 0.42 * wm - 0.08 * a2
  if not e[5] then lg.setColor(r, g, b); lg.draw(im, x - w / 2, y - h, 0, k, k); lg.setColor(1, 1, 1); return end
  lg.push(); lg.translate(x, y - h - 16); lg.rotate(math.sin(t * 1.3 + x) * 0.08)
  lg.setColor(1, 0.91, 0.66, 0.3 + 0.12 * math.sin(t * 2 + x)); lg.circle("fill", 0, 16 + h / 2, h * 0.65)
  lg.setColor(0.42, 0.29, 0.23); lg.setLineWidth(0.8); lg.line(0, 0, 0, 18); lg.setLineWidth(1)
  lg.setColor(1, 1, 1); lg.draw(im, -w / 2, 16, 0, k, k); lg.pop()
end
function F.sol() if DATA.party then pose("", R[1], R[2], R[3], R[4]) end end
function F.add(list)
  if not F.jour() then return end
  for _, e in ipairs(CY) do if not (DATA.party and e.p) then list[#list + 1] = { y = e[5] and e[3] + 60 or e[3], f = function() item(e) end } end end
  if DATA.party then for _, l in ipairs(L) do list[#list + 1] = { y = l[6], f = function() pose(l[1] .. "_", l[2], l[3], l[4], l[5]) end } end end
end
function F.addKob(list) if F.jour() then for _, e in ipairs(KOB) do list[#list + 1] = { y = e[5] and e[3] + 60 or e[3], f = function() item(e, true) end } end end end
local halo
function F.lumieres()
  if not DATA.party then return end
  if not halo then
    local d = love.image.newImageData(64, 64)
    d:mapPixel(function(x, y) local q = math.min(1, math.sqrt((x - 31.5) ^ 2 + (y - 31.5) ^ 2) / 31.5); return 1, 0.68 - 0.14 * q, 0.32 - 0.14 * q, q < 0.4 and 1 - 1.5 * q or 0.4 * (1 - (q - 0.4) / 0.6) end)
    halo = lg.newImage(d)
  end
  local t, a = love.timer.getTime(), nuit()
  lg.setBlendMode("add")
  for i, l in ipairs(LUM) do lg.setColor(1, 1, 1, (0.30 + 0.20 * a) * (0.85 + 0.15 * math.sin(t * (l[3] > 40 and 9 or 3.4) + i * 1.7))); lg.draw(halo, l[1] - l[3], l[2] - l[3], 0, l[3] / 32, l[3] / 32) end
  for i = 0, 6 do local u = (t * 0.45 + i / 7) % 1; lg.setColor(1, 0.67, 0.27, 0.8 * (1 - u)); lg.circle("fill", 454 + math.sin(i * 2.4 + t) * (3 + 5 * u), 398 - 26 * u, 0.7) end   -- etincelles du feu
  lg.setBlendMode("alpha"); lg.setColor(1, 1, 1)
end
local function dans(x, y)
  if not DATA.party then return ((x - FEU[1]) / FEU[3]) ^ 2 + ((y - FEU[2]) / FEU[4]) ^ 2 < 1 end
  for _, p in ipairs(BL) do if T.poly(p, x, y) then return true end end
  for _, c in ipairs(RO) do if ((x - c[1]) / c[3]) ^ 2 + ((y - c[2]) / c[4]) ^ 2 < 1 then return true end end
  return false
end
function F.bloque(x, y) return F.jour() and not T.place() and dans(x, y) and not dans(T.player.x, T.player.y) or false end
function F.gare()   -- la fete commence : Myah n'est jamais dans la table ou le feu
  if not T.place() and dans(T.player.x, T.player.y) then T.player.x, T.player.y = F.my[1], F.my[2] end
end
function F.tick(calme)
  if not F.jour() then if next(C) then C = {} end; F.pret = nil; return end   -- fete finie : la memoire est rendue
  if DATA.clock > 330 or DATA.party then for n in pairs(IDX) do if n:sub(1, 3) == "pl_" and C[n] == nil then im1(n); break end end end   -- une image a la fois, jamais de gel
  if DATA.clock > 330 and not F.pret then F.pret = true; for _, k in ipairs({ "coucher", "nuit" }) do DATA.preload("assets/fete/pl_" .. k .. ".png") end end
  if calme and not DATA.party and DATA.clock < 420 and F.dit ~= (T.S().telDay or 0) then F.dit = T.S().telDay or 0; T.say("C'est la fête du Cygne aujourd'hui ! L'île est toute décorée.", 5) end
end
end
