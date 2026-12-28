require("touches")   -- pastilles de couleur des touches dans tous les textes
-- Swaalia - L'Île du Cygne : version LÖVE2D pour la console R36S (écran 640x480)
--
-- Touches de la R36S :
--   A (rouge) = parler / agir / valider      B (jaune) = courir (garder appuyé) / retour
--   Y (vert)  = sac à dos                    X (bleu)  = carte de l'île
--   L1 / R1   = outil précédent / suivant    L2 = sac    R2 = bloc-notes (missions)
--   START = menu    SELECT = aide des touches
--   flèches et joystick gauche = marcher     joystick droit = regarder autour
-- Au clavier (PC) : flèches, Espace=A, Maj=B, Y, X, Entrée=START, Tab=SELECT, Q/E=L1/R1

do   -- un vrai hasard a chaque lancement (l'horloge de la console repart souvent de la meme date : on demande aussi au systeme)
  local n = os.time() % 1e6 * 1000 + math.floor(love.timer.getTime() * 1e6) % 1e6
  local ok, f = pcall(io.open, "/dev/urandom", "rb"); if ok and f then local s = f:read(4); f:close(); if s and #s == 4 then local a, b, c, d = s:byte(1, 4); n = n + a + b * 256 + c * 65536 + d * 16777216 end end
  n = n % 4294967296; math.randomseed(n); love.math.setRandomSeed(n); for _ = 1, 9 do math.random() end
end
local DATA = require("data")
local D2 = require("data2")
local CHAT = require("chat")
DATA.webzones = require("webzones")   -- vraies zones du web (Bebelita 2026-12-17)
DATA.traces = require("traces")       -- chemins de Myah traces par Bebelita (2026-12-17)
local W, H = 640, 480
local WORLD_W, WORLD_H, CELL, GW, GH = 917, 512, 4, 229, 128
local MS = 0.198                     -- taille de Myah dans le monde : 0.26 x FIX web (0.69 x 1.106), plus petite que les adultes

-- ======================= ressources =======================
local IMG, walkMask, seaMask, wideMask, names = {}, nil, nil, nil, nil
local frameIndex = {}
local fonts = {}
local IMGT = { now = 0 }
-- les habitants sont dessines bien plus petits que leur image : avec des copies
-- reduites (mipmaps), leurs yeux restent ronds et reguliers au lieu de se casser
function DATA.newImg(src, path)
  if path:find("^assets/npc3/") or path:find("^assets/koa/%l+%.png$") or path:find("^assets/anim/") or path == "assets/myah/sleep2.png" then
    local ok, im = pcall(love.graphics.newImage, src, { mipmaps = true })
    if ok and im then pcall(im.setMipmapFilter, im, "linear", 0.5); return im end
  end
  return love.graphics.newImage(src)
end
local function img(path)
  IMGT[path] = IMGT.now
  if IMG[path] == nil then
    local ok, im = pcall(DATA.newImg or love.graphics.newImage, path, path)
    IMG[path] = ok and im or false
  end
  return IMG[path] or nil
end
local tones = {}
local function tone(i)   -- petites notes pour les mini-jeux
  if not tones[i] then
    local ok, sd = pcall(love.sound.newSoundData, 9000, 22050, 16, 1)
    if not ok then return end
    local f = ({ 523, 659, 784, 988, 392, 330 })[i] or 440
    for n = 0, 8999 do local t = n / 22050; sd:setSample(n, math.sin(t * f * 2 * math.pi) * 0.35 * math.exp(-t * 6)) end
    tones[i] = love.audio.newSource(sd, "static")
  end
  tones[i]:stop(); tones[i]:play()
end

-- ======================= état du jeu =======================
local S
local function newSave()
  return { x = 0, y = 0, house = "home", inv = {}, quest = {}, opened = {}, plumes = 0, talk = {}, met = {}, mini = {}, outfit = 1, coloring = {}, mode = "histoire", nature = {}, tutoSeen = false, introSeen = false, balDay = 1 }
end
local scene = "title"
local place = nil                    -- la maison où l'on est (nil = dehors)
local player = { x = 0, y = 0, dir = "down", moving = false, t = 0 }
local WORLD_ZOOM = 2.8  -- Bebelita : encore un peu plus pres, Myah ~22 % de la hauteur d'ecran dehors, proportions inchangees
-- Bebelita (2026-12-17) : au Poste de Soin, les PNJ paraissaient minuscules
-- face au lit, au bureau et aux etageres, et le decor trop zoome. On agrandit
-- donc les personnages par rapport au decor (charScale, par lieu) et on
-- dezoome la camera interieure : Myah reste lisible (environ 23-29 % de la
-- hauteur d'ecran selon le lieu), les meubles respirent, et ni les zones de
-- marche, ni les vitesses, ni les invites ne changent (K de gameplay intact).
local function insideCharK(h) return h.K * (h.charScale or 1) end
local function insideZoom(h) if h.zoomFixed then return h.zoomFixed end return math.max(W / h.W, H / h.H, 2.85 / insideCharK(h), h.camZoom or 0) end
local cam = { x = 0, y = 0, zoom = WORLD_ZOOM, lookX = 0, lookY = 0 }
local function centerCamInside(h, z)   -- comme follow() : centre l'image si elle est plus petite que l'ecran
  local x, y = player.x - W / (2 * z), player.y - 20 - H / (2 * z)
  if h.W * z > W then x = math.max(0, math.min(h.W - W / z, x)) else x = -(W / z - h.W) / 2 end
  local bottom = h.camBottom or h.H   -- lieux en portrait : ne pas montrer le grand vide sous la piece
  if bottom * z > H then y = math.max(0, math.min(bottom - H / z, y)) else y = -(H / z - bottom) / 2 end
  cam.x, cam.y = x, y
end
local toast, toastT = nil, 0
local TOOLS = { { k = "hand", n = "Main libre" }, { k = "basket", n = "Panier", poss = "ton panier" }, { k = "net", n = "Filet", poss = "ton filet" }, { k = "rod", n = "Canne", poss = "ta canne" }, { k = "scope", n = "Longue-vue", poss = "ta longue-vue" }, { k = "axe", n = "Hache", poss = "ta hache" } }
local tool = 1
local pad
local dlg = nil
local menuSel, titleSel = 1, 1
local MODE = { sel = 1, pending = "histoire" }   -- choix Histoire/Balade
local ITEM = { coconut = "Noix de coco", banana = "Bananes", mango = "Mangues", flower = "Fleurs", butterfly = "Papillons", fish = "Poissons", crab = "Crabes", shell = "Coquillages", perle = "Perles", mais = "Maïs", csucre = "Canne à sucre", farine = "Farine de maïs", sucre = "Sucre de canne", oeuf = "Œufs", epices = "Épices", citron = "Citrons verts", plantain = "Bananes plantain", patate = "Patates douces", taro = "Ignames", gingembre = "Gingembre", arachide = "Cacahuètes", camomille = "Camomille", menthe = "Menthe", citronnelle = "Citronnelle", sd_patate = "Graines de patate douce", sd_gingembre = "Graines de gingembre", sd_arachide = "Graines de cacahuètes", sd_taro = "Graines d'igname", sd_mais = "Graines de maïs", sd_csucre = "Graines de canne à sucre", gmangue = "Maïmaïa", gbanane = "Maïbuï", tipaiki = "Tipa Iki", soupe = "Uja-Jiji", n_corail = "Collier coquillages et corail", n_fleur = "Collier de fleurs de frangipanier", n_perle = "Collier de perles et plume blanche", n_or = "Collier de perles nacrées et plume d'or", n_cygne = "Collier du Cygne légendaire", br_jonc = "Jonc", br_coq = "Jonc coquillage", br_cygne = "Jonc cygne", ticket = "Ticket pour l'île Koala", laitcoco = "Lait de coco", riz = "Riz blanc", mielj = "Pot de miel", aloe = "Aloe vera", sd_citronnelle = "Graines de citronnelle", sd_aloe = "Graines d'aloe vera", gmiel = "Gâteau doré au miel", barra = "Barra-Grill", papi = "Papillote des récifs" }
local ICON = { coconut = "assets/items/coconut.png", banana = "assets/items/banana.png", mango = "assets/items/mango.png", flower = "assets/items/flower.png", butterfly = "assets/items/butterfly.png", fish = "assets/items/fish.png", crab = "assets/items/crab.png", shell = "assets/items/shell.png", perle = "assets/items/perle.png", mais = "assets/items/mais.png", csucre = "assets/items/csucre.png", farine = "assets/items/farine.png", sucre = "assets/items/sucre.png", oeuf = "assets/items/oeuf.png", epices = "assets/items/epices.png", citron = "assets/items/citron.png", plantain = "assets/items/plantain.png", patate = "assets/items/patate.png", taro = "assets/items/taro.png", gingembre = "assets/items/gingembre.png", arachide = "assets/items/arachide.png", camomille = "assets/items/camomille.png", menthe = "assets/items/menthe.png", citronnelle = "assets/items/citronnelle.png", sd_patate = "assets/items/sd_patate.png", sd_gingembre = "assets/items/sd_gingembre.png", sd_arachide = "assets/items/sd_arachide.png", sd_taro = "assets/items/sd_taro.png", sd_mais = "assets/items/sd_mais.png", sd_csucre = "assets/items/sd_csucre.png", gmangue = "assets/items/gmangue.png", gbanane = "assets/items/gbanane.png", tipaiki = "assets/items/tipaiki.png", soupe = "assets/items/soupe.png", n_corail = "assets/items/n_corail.png", n_fleur = "assets/items/n_fleur.png", n_perle = "assets/items/n_perle.png", n_or = "assets/items/n_or.png", n_cygne = "assets/items/n_cygne.png", br_jonc = "assets/items/br_jonc.png", br_coq = "assets/items/br_coq.png", br_cygne = "assets/items/br_cygne.png" }
for _, k in ipairs({ "laitcoco", "riz", "mielj", "aloe", "gmiel", "barra", "papi" }) do ICON[k] = "assets/items/" .. k .. ".png" end
ICON.sd_citronnelle, ICON.sd_aloe = "assets/garden/gr_citronnelle.png", "assets/garden/gr_aloe.png"
local PURPLE = { 0.29, 0.16, 0.48 }
DATA.BTN = { A = { 0.88, 0.3, 0.3 }, B = { 0.95, 0.8, 0.25 }, Y = { 0.35, 0.75, 0.4 }, X = { 0.35, 0.55, 0.9 } }   -- console de Bebelita : A rouge, B jaune, Y vert, X bleu
-- Pastille touche (Bebelita) : fond blanc, contour rond noir, lettre a la
-- couleur de la touche console (A rouge, B jaune, Y vert, X bleu).
function DATA.btnBadge(cx, cy, letter, r)
  r = r or 17
  DATA.btnPill(cx, cy, letter, r)   -- la meme pastille pleine partout
end
-- « suite i/n » + pastille A, en bas a droite DANS le cadre, sans debordement
function DATA.fitLine(t, x, y, w, al, f)   -- une seule ligne : l'ecriture retrecit si le prenom est long
  f = f or fonts.b; love.graphics.setFont(f)
  local k = math.min(1, w / math.max(1, f:getWidth(t)) * 0.99)
  love.graphics.printf(t, x, y + f:getHeight() * (1 - k) / 2, w / k, al or "left", 0, k, k)
end
function DATA.suiteBadge(right, bottom, i, n)
  love.graphics.setFont(fonts.m); love.graphics.setColor(0.5, 0.4, 0.6)
  love.graphics.printf("suite " .. i .. "/" .. n, right - 248, bottom - 38, 200, "right")
  DATA.btnBadge(right - 26, bottom - 26, "A", 17)
end
function DATA.btnPill(x, y, letter, r)
  r = r or 15
  local c = DATA.BTN[letter] or PURPLE
  love.graphics.setColor(c[1], c[2], c[3]); love.graphics.circle("fill", x, y, r)
  love.graphics.setColor(1, 1, 1, 0.9); love.graphics.setLineWidth(2); love.graphics.circle("line", x, y, r); love.graphics.setLineWidth(1)
  love.graphics.setFont(fonts.b); love.graphics.setColor(letter == "B" and { 0.35, 0.25, 0.05 } or { 1, 1, 1 })
  love.graphics.printf(letter, x - r, y - 15, r * 2, "center")
end
-- Bebelita : la police du jeu ne connait ni fleches ni symboles (rectangles
-- vides a l'ecran) : on dessine les triangles de defilement et les coches
-- avec des formes, et les aides de touches sont en texte clair.
function DATA.scrollArrows(cx, cy)
  love.graphics.setColor(0.35, 0.22, 0.1)
  love.graphics.polygon("fill", cx - 24, cy + 6, cx - 12, cy - 6, cx, cy + 6)
  love.graphics.polygon("fill", cx, cy - 6, cx + 12, cy + 6, cx + 24, cy - 6)
end
function DATA.checkMark(cx, cy, s)
  love.graphics.setLineWidth(4)
  love.graphics.line(cx - s, cy, cx - s * 0.3, cy + s * 0.7, cx + s, cy - s * 0.8)
  love.graphics.setLineWidth(1)
end
-- Etoile filante doree de Bebelita (son image, detouree sans fond vert) :
-- toute petite et discrete, seulement dans la longue-vue de Myah.
-- Animation douce : la trainee fine grandit en courbe (u de 0 a 1).
function DATA.drawShootingStar(x, y, w, alpha, u)
  local im = img("assets/etoile_filante.png"); if not im then return end
  if not DATA.starQuads then
    DATA.starQuads = {}
    for i = 0, 14 do DATA.starQuads[i + 1] = love.graphics.newQuad((i % 5) * 120, math.floor(i / 5) * 150, 120, 150, im:getWidth(), im:getHeight()) end
  end
  local fr = math.max(1, math.min(15, math.floor((u or 0) * 15) + 1))
  local sc = w / 120
  love.graphics.setBlendMode("add")
  love.graphics.setColor(1, 1, 1, (alpha or 1) * 0.10)
  love.graphics.draw(im, DATA.starQuads[fr], x, y, 0, sc, sc, 85, 42)
  love.graphics.setBlendMode("alpha")
  love.graphics.setColor(1, 1, 1, alpha or 1)
  love.graphics.draw(im, DATA.starQuads[fr], x, y, 0, sc, sc, 85, 42)
  love.graphics.setColor(1, 1, 1)
end
DATA.FIL = {{0,0,59,60,52,40},{61,0,62,64,58,39},{125,0,67,62,69,43},{194,0,71,61,75,46},{267,0,90,66,77,47},{359,0,100,72,81,47},{461,0,117,60,82,63},{580,0,147,68,75,65},{729,0,166,74,73,65},{0,76,193,90,73,63},{195,76,212,95,73,62},{409,76,230,103,73,61},{641,76,254,119,73,60},{0,197,274,130,72,59},{276,197,305,150,69,56},{583,197,324,160,67,56},{0,359,346,172,62,54},{348,359,372,188,63,50},{0,549,386,203,63,48},{388,549,396,222,77,45},{0,773,394,237,96,42},{396,773,397,244,111,44},{0,1019,407,231,93,51},{409,1019,408,221,93,62},{0,1252,409,210,93,74},{411,1252,411,211,93,74}}
function DATA.drawFilante(cx, cy, R, u)
  local im = img("assets/filante.png"); if not im then return end
  local side0 = 360 * 0.72; local side = side0 / DATA.scopeZoom
  local sx = (640 - side0) * DATA.scopePan + (side0 - side) / 2
  local sy = (360 - side0) * DATA.scopePy + (side0 - side) / 2
  local k = 2 * R * 1.08 / side
  local n = #DATA.FIL; local f = math.max(0, math.min(1, u)) * n; local i = math.floor(f)
  if not DATA.filQ then DATA.filQ = {}; for j, q in ipairs(DATA.FIL) do DATA.filQ[j] = love.graphics.newQuad(q[1], q[2], q[3], q[4], im:getDimensions()) end end
  love.graphics.setBlendMode("add")
  local function one(j, a)
    local q = DATA.FIL[j]; if not q or a <= 0 then return end
    love.graphics.setColor(1, 1, 1, a)
    love.graphics.draw(im, DATA.filQ[j], cx - R * 1.04 + (q[5] - sx) * k, cy - R * 1.04 + (q[6] - sy) * k, 0, k, k)
  end
  one(i, 1 - (f - i)); one(i + 1, f - i)   -- fondu d'une image a l'autre
  love.graphics.setBlendMode("alpha"); love.graphics.setColor(1, 1, 1)
end
function DATA.openMyahScope(shootSoon)
  DATA.scopeSky = true; DATA.scopePan = 0.5; DATA.scopePy = 0.5; DATA.scopeZoom = 1
  DATA.scopeShoot = nil; DATA.scopeShootT = shootSoon and 0.3 or 1.5; scene = "scope"
end

local function say(t, d) toast, toastT = t, d or 2.6 end
-- Bebelita : mains pas vides devant un lieu = petit message doux, on n'entre
-- pas tant que l'objet n'est pas range (L1/R1 : main libre). La sortie, elle,
-- reste toujours libre : jamais coincée dedans.
DATA.rangeTool = function(suffix)
  if tool == 1 then return false end
  say("Range " .. TOOLS[tool].poss .. " " .. suffix, 3.5)
  return true
end
local function dist(a, b, c, d) return math.sqrt((a - c) ^ 2 + (b - d) ^ 2) end
local function inv(k) return S.inv[k] or 0 end
function isBalade() return S and S.mode == "balade" end   -- Balade : libre, sans histoire ni obligation (comme le web)
local function give(k, n) S.inv[k] = inv(k) + (n or 1) end
-- Bebelita : quand on recolte/ramasse/achete, juste le logo de l'objet avec
-- "+1" (ou le nombre gagne), sans dire combien on en a : le sac est la pour ca.
-- File d'attente si plusieurs objets d'un coup (tout cueillir au potager).
DATA.got = function(k, n)
  DATA.pickups = DATA.pickups or {}
  DATA.pickups[#DATA.pickups + 1] = { k = k, n = n or 1, t = 2.4 }
  toast, toastT = nil, 0
end
local function houseById(id) for _, h in ipairs(DATA.houses) do if h.id == id then return h end end end
-- La cale/cabine du bateau, comme sur le web : un vrai lieu sous le pont, accessible par l'ecoutille.
-- Coordonnees reprises de SC_CABIN (web/mobile) ; sub=true : pas une porte depuis l'ile.
if not houseById("cabin") then
  local boat = houseById("boat")
  DATA.houses[#DATA.houses + 1] = { id = "cabin", name = "La cale du bateau", sub = true,
    door = boat and boat.door or { 182, 424 }, exit = boat and boat.exit or { 164, 422 }, r = 8,
    img = "assets/cabine2.jpg", W = 1375, H = 773, K = 3.6,
    floor = { {420,560},{640,440},{700,395},{740,385},{812,420},{812,545},{930,545},{900,585},{800,632},{690,660},{560,636},{470,600} },
    sexit = { 678, 598 } }
  D2.inside.cabin = { blocks = {
    { {737,392},{806,392},{806,480},{737,480} },
    { {436,438},{438,511},{640,438},{640,353},{436,410} },
    { {852,466},{951,531},{1012,361},{915,323},{804,458} },
  }, f1 = { {0,0},{1,0},{1,1} } }
  -- Les boutiques de la version web : epicerie-bijouterie de Kykah et poissonnerie de Kahn.
  -- Images, sols, meubles et sorties repris de SC_EPI / SC_POI (web/mobile).
  DATA.houses[#DATA.houses + 1] = { id = "epicerie", name = "La boutique de Kykah",
    door = { 468, 417 }, exit = { 468, 445 }, r = 14,
    img = "assets/epicerie.jpg", W = 1296, H = 829, K = 5,
    floor = { {150,625},{440,525},{620,440},{700,405},{860,420},{1190,600},{1000,690},{900,760},{780,829},{600,800},{600,760},{430,700},{300,690},{200,670} },
    sexit = { 880, 760 } }
  D2.inside.epicerie = { blocks = {
    { {205,600},{420,640},{600,740},{600,800},{500,800},{200,660} },
    { {480,545},{640,482},{745,492},{745,620},{580,705},{480,670} },
    { {735,560},{770,560},{770,615},{735,615} },
    { {865,460},{960,430},{1120,500},{1120,600},{1060,665},{870,590} },
    { {250,629},{629,430},{618,190},{204,366},{254,603} },
    { {850,437},{730,398},{760,205},{876,207},{906,422},{893,433} },
  }, f1 = { {0,0},{1,0},{1,1} } }
  DATA.houses[#DATA.houses + 1] = { id = "poissonnerie", name = "La poissonnerie de Kahn",
    door = { 322, 376 }, exit = { 322, 398 }, r = 14,
    img = "assets/poissonnerie.jpg", W = 1296, H = 830, K = 5,
    floor = { {130,590},{300,520},{420,470},{640,405},{810,420},{940,430},{1190,595},{1000,690},{800,780},{640,830},{560,800},{300,690} },
    -- la porte est en haut a droite de l'image : sortie au seuil, arrivee juste
    -- a l'interieur au sud de la porte, pour avancer vers le comptoir sans
    -- traverser la zone de sortie (retour Bebelita 2026-12-16)
    sexit = { 880, 445 }, entry = { 880, 515 } }
  D2.inside.poissonnerie = { blocks = {
    { {935,405},{1180,470},{1180,600},{1040,665},{960,630},{935,530} },
    { {680,740},{770,730},{775,815},{690,820} },
    { {439,527},{635,396},{818,493},{616,639},{443,553} },
    { {237,571},{583,394},{611,250},{237,387},{252,551} },
    { {674,379},{799,398},{790,273},{801,237},{663,228},{670,347} },
  }, f1 = { {0,0},{1,0},{1,1} } }
  -- Ile Kobhak (ile Koala), premiere boucle console 2026-12-19 : carte midi
  -- marchable, sol et blocs repris tels quels du web (SC_KOBHAK, 1375x768).
  -- sub=true : aucun acces depuis la carte de l'ile du Cygne, seulement par
  -- le bateau avec un ticket remis a Zyno. K web 1.4 : Myah garde sa vraie
  -- proportion par rapport aux batiments du web. Pas de zoomFixed : la
  -- camera suit la regle console des autres lieux, 2.85 / K = 2.04, plan
  -- rapproche (vue 314x236), Myah a la meme taille a l'ecran que dehors et
  -- dans les interieurs (~106 px, 22 % de la hauteur), jamais toute l'ile
  -- minuscule derriere elle (retour Bebelita 2026-12-19 : "la map est bien
  -- trop petite par rapport a Myah", ancien zoom 1.25).
  DATA.houses[#DATA.houses + 1] = { id = "kobhak", name = "Le Ponton", sub = true,
    door = { 275, 612 }, exit = { 222, 640 }, r = 8,
    img = "assets/kobhak/kobhak_midi.jpg", W = 1375, H = 768, K = 1.4,
    floor = { {208,634},{262,596},{272,545},{274,480},{270,440},{262,426},{238,414},{200,418},{160,410},{145,388},{165,372},{200,375},{215,385},{190,350},{120,325},{100,300},{140,275},{240,275},{322,284},{342,262},{350,238},{330,232},{306,224},{298,202},{316,182},{346,180},{364,200},{385,203},{410,198},{428,204},{422,222},{396,228},{374,240},{368,262},{362,288},{330,290},{345,330},{395,335},{410,380},{440,400},{470,385},{500,335},{570,335},{640,305},{700,295},{790,285},{830,305},{860,370},{1000,385},{950,340},{975,250},{1030,195},{1030,178},{950,178},{912,172},{900,158},{925,148},{1000,146},{1045,140},{1060,150},{1100,138},{1200,138},{1215,170},{1120,188},{1095,235},{1110,262},{1130,330},{1130,380},{1150,420},{1175,470},{1190,520},{1160,560},{1100,580},{1000,600},{900,615},{860,640},{760,660},{640,670},{520,665},{420,640},{360,608},{245,656},{205,640} },
    sexit = { 222, 640 }, entry = { 275, 612 } }
  D2.inside.kobhak = { blocks = {
    { {288,492},{438,488},{440,500},{425,552},{300,552} },       -- boutique souvenir, bas seulement : on passe derriere
    { {425,300},{565,280},{568,365},{430,382} },                  -- dispensaire
    { {643,366},{677,353},{720,368},{690,386} },                  -- potager, bac du fond
    { {592,396},{630,379},{672,394},{633,416} },                  -- potager, bac de gauche
    { {708,389},{747,373},{785,384},{752,411} },                  -- potager, bac de droite
    { {655,421},{693,404},{738,414},{700,446} },                  -- potager, bac de devant
    { {905,385},{950,385},{952,440},{908,440} },                  -- pied du grand eucalyptus
    { {1020,512},{1150,505},{1150,570},{1022,570} },              -- maison bas droite, murs seulement
    { {190,272},{315,272},{315,300},{190,300} },                  -- maison de la falaise
    { {615,552},{700,552},{700,598},{615,598} },                  -- gros rochers
    { {450,472},{520,472},{520,508},{450,508} },
    { {1090,238},{1270,238},{1270,305},{1090,305} },              -- mare aux nenuphars
  }, f1 = { {0,0},{1,0},{1,1} } }
  -- le fauteuil de l'observatoire et le bureau du musée sont du mobilier :
  -- ni Myah ni les habitants ne marchent dessus (zones du web)
  if D2.inside.obs then D2.inside.obs.blocks[#D2.inside.obs.blocks + 1] = { {405,690},{600,690},{605,865},{415,875} } end
  -- Maison Ukai : sol de la version mobile (famille_v3), meubles recalés
  -- avec de vrais passages larges (retour Bebelita 2026-12-16 : "je peux pas
  -- marcher chez eux"). L'ancien découpage enfermait l'entrée entre la table,
  -- le banc et les murs de la salle de bain. Entrée, salon, cuisine, table,
  -- échelle, salle de bain et mezzanine sont tous reliés, vérifié par BFS.
  local uk = houseById("ukai")
  if uk then
    uk.floor = { {110,610},{250,590},{450,520},{600,555},{700,560},{760,540},{1000,600},{1270,600},{1270,640},{1000,740},{800,767},{400,767},{110,640} }
    uk.sexit, uk.entry = { 860, 745 }, { 860, 700 }
    D2.inside.ukai = {
      blocks = {
        { {120,610},{260,585},{420,540},{430,600},{360,650},{180,680},{120,650} },        -- cuisine et poêle, passage au sud
        { {430,540},{560,555},{580,620},{500,650},{430,620} },                            -- alcôve lit et plante
        { {705,500},{735,500},{735,575},{705,575} },                                      -- échelle, pied libre au sud
        { {745,505},{825,535},{825,595},{760,605},{745,560} },                            -- grande plante, passage à l'est
        { {570,635},{690,610},{780,645},{740,705},{630,730},{550,685} },                  -- grande table et chaises, couloirs sud et est
        { {850,560},{950,575},{950,640},{860,635} },                                      -- lavabo et chariot
        { {960,575},{1140,600},{1140,660},{980,665} },                                    -- baignoire
        { {1150,600},{1260,605},{1250,665},{1160,665} },                                  -- toilettes
      },
      walls = { { {850,574},{1075,575},{1140,602},{1225,590},{1262,598},{1250,626},{1235,602},{1090,632},{965,598},{900,575} } },
      f1 = { {370,255},{450,200},{700,190},{800,210},{1000,215},{1010,280},{860,330},{700,300},{380,265} },
      blocks1 = {
        { {749,195},{749,115},{997,178},{997,258},{996,266},{993,269},{881,317},{820,293},{752,227},{750,225} },
        { {391,205},{391,155},{464,110},{467,109},{513,95},{525,92},{535,90},{540,90},{548,91},{548,141},{463,227},{461,229},{449,240},{418,251},{413,251},{410,250},{400,246},{398,245},{395,243},{393,241},{392,232} },
        { {770,339},{770,283},{784,339},{784,395},{783,459},{782,485},{780,487},{775,482},{773,478},{771,462} },
      },
      ladder = { {722,592},{722,292} },
    }
  end
  -- Maison de Myah : sortie au centre bas de la piece, la ou Bebelita l'a
  -- marquee (2026-12-17), au bord avant du sol, pas a droite du canape.
  local hm = houseById("home")
  if hm then hm.sexit = { 688, 735 }; hm.entry = { 660, 585 } end   -- arrivee au sol derriere le canape, jamais sur l'assise
  -- Maison de Myah (retour Bebelita 2026-12-17 : Miraai marchait sur la
  -- table). Les anciens blocs commencaient au pied des meubles : un
  -- personnage place juste au nord avait les pieds sur le plateau ou
  -- l'assise dessines. On ajoute les dessus visibles des meubles aux
  -- zones interdites, pour Myah comme pour les habitants, sans fermer
  -- les passages : ouest et sud de la table, couloir derriere le canape
  -- vers l'echelle, sud du canape vers la sortie, devant la cuisiniere,
  -- devant la douche, le lavabo et les toilettes, sud des lits.
  local hi = D2.inside.home
  if hi and not hi.meublesNord then
    hi.meublesNord = true
    -- Sol reel de la piece composee (base + meubles) : le devant du salon
    -- va jusqu'au bas de l'image, on peut passer au sud de la table.
    -- Retour Bebelita 2026-12-17 : les chemins vers la cuisiniere etaient
    -- inaccessibles. Verification BFS : depuis l'entree, la cuisine, le
    -- pied d'echelle, la sortie et le lavabo etaient deconnectes, les
    -- blocs meubles se recouvraient et fermaient tous les couloirs.
    -- On recale donc sol et blocs sur les vrais meubles dessines, avec
    -- des couloirs larges et relies : devant la cuisiniere, ouest/sud/est
    -- de la table, derriere et devant le canape, pied d'echelle, sortie
    -- centre bas, douche/lavabo/toilettes/miroir. Jamais sur un meuble.
    hm.floor = { {90,610},{300,490},{700,460},{850,470},{1240,560},{1270,620},{1100,730},{700,768},{350,768},{140,700} }
    hi.blocks = {
      { {600,440},{800,440},{800,560},{600,560} },        -- mezzanine au-dessus, pied d'echelle libre au sud
      { {110,495},{292,495},{292,605},{110,605} },        -- cuisiniere, devant libre au sud (260,620)
      { {368,462},{545,462},{545,578},{368,578} },        -- ilot evier, couloirs ouest et est libres
      -- table et 4 chaises en forme reelle : passages ouest, sud et est
      { {322,545},{500,545},{500,620},{512,620},{512,660},{478,660},{478,698},{438,698},{438,668},{382,668},{382,700},{330,700},{330,640},{322,640} },
      { {565,590},{800,625},{800,702},{565,668} },        -- canape en diagonale reelle, devant et derriere libres
      { {498,730},{638,730},{638,768},{498,768} },        -- table basse au bord bas, passage au nord
      { {828,470},{1028,470},{1028,600},{940,612},{828,600} }, -- cabine douche, entree sud libre (930,640)
      { {1032,500},{1188,500},{1188,602},{1032,602} },    -- lavabo, devant libre au sud (1103,640)
      { {1188,540},{1258,540},{1258,608},{1188,608} },    -- toilettes, devant libre au sud (1215,640)
    }
    for _, b in ipairs({
      { {400,240},{625,240},{625,290},{400,290} },        -- bord sud grand lit, passage sud libre
      { {785,240},{950,240},{950,290},{785,290} },        -- bord sud lit superpose, passage sud libre
      { {665,195},{735,195},{735,245},{665,245} },        -- coffre a jouets, devant libre au sud
    }) do hi.blocks1[#hi.blocks1 + 1] = b end
  end

  -- Donnees web de Bebelita (2026-12-17) : source de verite circulation.
  -- floors/blocks/walls/exit/ladder/pnj repris tels quels, coordonnees deja
  -- a la taille des images console (aucune division). Remplace les recalages
  -- manuels maison/Ukai/poissonnerie et le bloc ajoute a l'observatoire.
  -- Seule exception documentee : chez Ukai, les polygones web ferment l'ouest
  -- (echelle et grande table inaccessibles depuis l'entree) ; un couloir
  -- d'acces etroit au pied de l'echelle rouvre le passage (webzones.lua, bloc Ukai recoupe).
  for _, h in ipairs(DATA.houses) do
    if DATA.webzones[h.id] then
      h.W, h.H = DATA.webzones[h.id].W, DATA.webzones[h.id].H
      h.floor, h.sexit = DATA.webzones[h.id].floor, DATA.webzones[h.id].exit
      D2.inside[h.id] = D2.inside[h.id] or {}
      D2.inside[h.id].blocks, D2.inside[h.id].walls = DATA.webzones[h.id].blocks, DATA.webzones[h.id].walls
      if DATA.webzones[h.id].f1 then D2.inside[h.id].f1 = DATA.webzones[h.id].f1 end
      if DATA.webzones[h.id].ladder then D2.inside[h.id].ladder = DATA.webzones[h.id].ladder end
      if h.id == "home" then   -- la sortie est tout en bas, au bord du plancher : le sol descend jusque la, entre le canape et la salle de bain
        h.entry, h.sexit = nil, { 860, 758 }
        local F, bi = h.floor; for i, q in ipairs(F) do local n = F[i % #F + 1]; if math.max(q[1], n[1]) >= 935 and math.min(q[1], n[1]) <= 790 and math.min(q[2], n[2]) > 650 then bi = i end end
        if bi then local a, b, L = F[bi], F[bi % #F + 1], {}; local function y(x) return a[2] + (b[2] - a[2]) * (x - a[1]) / (b[1] - a[1]) end
          local N = a[1] > b[1] and { { 930, y(930) }, { 930, 765 }, { 795, 765 }, { 795, y(795) } } or { { 795, y(795) }, { 795, 765 }, { 930, 765 }, { 930, y(930) } }
          for i, q in ipairs(F) do L[#L + 1] = q; if i == bi then for _, n in ipairs(N) do L[#L + 1] = n end end end; h.floor = L end
      end
      if h.id == "ukai" then h.entry = { 880, 710 } end
      if h.id == "obs" then h.sexit = { 450, 1000 } end   -- sortie web (450,1030) hors du sol web
    end
  end
  -- Echelle visuelle des personnages par rapport au decor, lieu par lieu
  -- (retours Bebelita 2026-12-17). Maison : photo du 17/12, Miraai pres de
  -- la table paraissait plus basse que la table, et petite a cote de
  -- l'adulte en visite au premier plan. Personnages maison +15 % (camera
  -- inchangee) : la tete de Miraai passe nettement au-dessus de la table
  -- et de l'ilot, Myah reste plus petite qu'elle. Ukaï, meme decor et meme
  -- mobilier, +10 %. Les autres lieux gardent leur correction observee
  -- un par un : Poste de Soin et Observatoire, musee/boutiques un peu
  -- moins pres, bateau un peu plus pres pour moins de vide.
  -- Myah reste plus petite que Miraai et les adultes partout.
  local CHAR_SCALE = { home = 1.15, care = 1.39, hall = 1.3, museum = 1.22,
    boat = 1.12, cabin = 1.31, obs = 1.28, ukai = 1.1, epicerie = 1.1, poissonnerie = 1.2, kobhak = 1 }
  for _, h in ipairs(DATA.houses) do h.charScale = CHAR_SCALE[h.id] or 1 end
  -- Observatoire : camera bornee au bas reel de la piece, sans vide bleu.
  -- Meme borne douce pour les autres lieux en portrait.
  local CAM_BOTTOM = { care = 1080, hall = 1080, museum = 1010, obs = 1085 }
  for _, h in ipairs(DATA.houses) do h.camBottom = CAM_BOTTOM[h.id] end
  local CAM_ZOOM = { home = 3.0 / 3.5, boat = 0.62, obs = 0.75, ukai = 3.0 / 3.5 }
  for _, h in ipairs(DATA.houses) do h.camZoom = CAM_ZOOM[h.id] end
  -- Musee : zones du web seulement (pied des vitrines + chaise du bureau).
  -- Le grand bloc bureau ajoute sur console serrait le passage vers
  -- l'echelle du coffre de Nijan (retour Bebelita 2026-12-16) : retire.
end

-- ======================= fondu entre deux lieux =======================
local fade = { a = 0, dir = 0, fn = nil }
local function goTo(fn) if fade.dir == 0 then fade.dir, fade.fn = 1, fn end end

-- ======================= sauvegarde (4 emplacements) =======================
local function ser(v)
  local t = type(v)
  if t == "number" or t == "boolean" then return tostring(v) end
  if t == "string" then return string.format("%q", v) end
  if t == "table" then
    local o = {}
    for k, x in pairs(v) do o[#o + 1] = "[" .. ser(k) .. "]=" .. ser(x) end
    return "{" .. table.concat(o, ",") .. "}"
  end
  return "nil"
end
local slot = 1
local function saveGame()
  S.x, S.y = player.x, player.y; S.house = place and place.id or nil; S.up = place and place.up or nil
  if DATA.hrS == S then S.clock = math.floor(DATA.clock or 0) end   -- l'heure du jeu
  S.savedAt = os.time()   -- date/heure de sauvegarde, selon l'horloge de la console
  local f = "partie" .. slot
  pcall(function()   -- toutes les 2 minutes, la sauvegarde d'avant (si elle est bonne) est gardee en secours
    local k, now = f, love.timer.getTime(); DATA.bakAt = DATA.bakAt or {}
    if DATA.bakAt[k] and now - DATA.bakAt[k] < 120 then return end
    local old = love.filesystem.getInfo(f .. ".lua") and love.filesystem.read(f .. ".lua")
    if old and #old > 20 and loadstring(old) then love.filesystem.write(f .. "_secours.lua", old); DATA.bakAt[k] = now end
  end)
  love.filesystem.write(f .. ".lua", "return " .. ser(S))
end
local function readSlot(i, sec)
  local f = "partie" .. i .. (sec and "_secours" or "") .. ".lua"
  if not love.filesystem.getInfo(f) then return nil end
  local ok, fn = pcall(love.filesystem.load, f)
  local ok2, t
  if ok and fn then ok2, t = pcall(fn) end
  if ok2 and type(t) == "table" then return t end
  if not sec then return readSlot(i, true) end   -- fichier abime par un plantage : on prend le secours
  return nil
end
-- Musique du générique, vraie musique du web (assets/audio/musique.mp3),
-- en boucle dès l'écran titre comme la V web, désactivable dans le menu
-- START, réglage sauvegardé (S.music).
do
  local src, fade = nil, 0
  function DATA.musicStart()
    if S and S.music == false then return end
    if not src then
      local ok, s2 = pcall(love.audio.newSource, "assets/audio/musique.mp3", "stream")
      if not ok then return end
      src = s2; src:setLooping(true); src:setVolume(0); fade = 0
    end
    if not src:isPlaying() then src:play() end
  end
  function DATA.musicToggle()
    S.music = not (S and S.music ~= false)
    if S.music then DATA.musicStart(); say("Musique du générique : oui !", 2.5)
    elseif src then src:stop(); say("Musique du générique : non.", 2.5) end
    saveGame()
  end
  function DATA.musicApply()
    if S and S.music == false then if src then src:stop() end
    else DATA.musicStart() end
  end
  function DATA.musicUpdate(dt)
    if src and src:isPlaying() and fade < 0.45 then
      fade = math.min(0.45, fade + dt * 0.3); src:setVolume(fade)
    end
  end
end
local slots, slotTimes = {}, {}
local function refreshSlots()
  for i = 1, 4 do
    slots[i] = readSlot(i)
    local info = love.filesystem.getInfo("partie" .. i .. ".lua")
    slotTimes[i] = info and info.modtime or nil   -- anciennes sauvegardes sans savedAt
  end
end
-- carnet nature : ce que Myah a deja vu/attrape, garde dans la sauvegarde
function ensureNature()
  if not S then return end
  if type(S.nature) ~= "table" then
    S.nature = {}
    -- anciennes sauvegardes : on part de ce que le sac sait deja
    local seed = { fish = { "fishA0", inv("fish") }, bfly = { "bfly0", inv("butterfly") },
      shell = { "shell0", inv("shell") }, flower = { "flower0", inv("flower") } }
    for cat, sd in pairs(seed) do if sd[2] > 0 then S.nature[cat] = { [sd[1]] = sd[2] } end end
    local tr = {}
    if inv("crab") > 0 then tr.crab = inv("crab") end
    if inv("perle") > 0 then tr.perle = inv("perle") end
    for _, k in ipairs({ "coconut", "banana", "mango" }) do if inv(k) > 0 then tr[k] = inv(k) end end
    if next(tr) then S.nature.tresor = tr end
  end
  for _, cat in ipairs({ "fish", "bfly", "shell", "flower", "tresor" }) do
    if type(S.nature[cat]) ~= "table" then S.nature[cat] = {} end
  end
end
function recordNature(cat, key)
  ensureNature()
  if cat == "crab" or cat == "fruit" then cat = "tresor" end
  S.nature[cat][key] = (S.nature[cat][key] or 0) + 1
  saveGame()
end
local nameG
local KB = { "ABCDEFGHIJ", "KLMNOPQRST", "UVWXYZ-'  ", "éèêàçëïô  " }
local function utf8chars(s) local t = {}; for ch in s:gmatch("[^\128-\191][\128-\191]*") do t[#t + 1] = ch end; return t end

-- ======================= géométrie =======================
local function cellOf(mask, x, y)
  local cx, cy = math.floor(x / CELL), math.floor(y / CELL)
  if cx < 0 or cy < 0 or cx >= GW or cy >= GH then return 0 end
  return mask:byte(cy * GW + cx + 1)
end
local function isWater(x, y) return cellOf(seaMask, x, y) == 1 end
local function insidePoly(P, x, y)
  local c = false
  local j = #P
  for i = 1, #P do
    local xi, yi, xj, yj = P[i][1], P[i][2], P[j][1], P[j][2]
    if ((yi > y) ~= (yj > y)) and (x < (xj - xi) * (y - yi) / (yj - yi) + xi) then c = not c end
    j = i
  end
  return c
end

-- ======================= le monde =======================
local trees, flowers, butterflies, crabs, shells, animals, fishes, garden = {}, {}, {}, {}, {}, {}, {}, {}
local TREE_K = { coconut = 0.266, mango = 0.238, banana = 0.214, plantain = 0.194 } -- tailles web (71/64/58/53 unites)
local npcs = {}
local function blockedByNpc(x, y, k)   -- Myah ne traverse pas les habitants
  if DATA.KO and DATA.KO.blocks(x, y, k or 1) then return true end
  if DATA.BR and DATA.BR.blocks(x, y) then return true end
  if DATA.FETE.bloque(x, y) then return true end
  for _, o in ipairs(npcs) do
    if not o.abed and o.house == (place and place.id or nil) and dist(o.x, o.y, x, y) < 8 * (k or 1) and dist(o.x, o.y, player.x, player.y) >= 8 * (k or 1) - 0.5 then return true end
  end
  return false
end
local function walkable(x, y) return cellOf(walkMask, x, y) == 1 end
-- Meme regle pour Myah, les habitants et les animaux : uniquement la ou Myah peut marcher.
function DATA.dansDouche(x, y) return place and place.id == "home" and not place.up and x > 908 and x < 966 and y > 560 and y < 618 end
function insideWalk(h, up, x, y)
  if h.id == "home" and not up and x > 908 and x < 966 and y > 560 and y < 655 then return true end   -- Myah peut entrer dans la douche
  local I = D2.inside[h.id] or {}
  local P = (up and I.f1) or h.floor
  if not P or not insidePoly(P, x, y) then return false end
  local bl = up and (I.blocks1 or {}) or (I.blocks or {})
  for _, b in ipairs(bl) do if insidePoly(b, x, y) then return false end end
  if not up and I.walls and not DATA.sdbOn then for _, b in ipairs(I.walls) do if insidePoly(b, x, y) then return false end end end
  return true
end
function unstickWorld(x, y)   -- case marchable la plus proche (sauvegarde coincee, sortie de lieu)
  if walkable(x, y) then return x, y end
  local cx, cy = math.floor(x / CELL), math.floor(y / CELL)
  for r = 1, 60 do for dy = -r, r do for dx = -r, r do
    if math.max(math.abs(dx), math.abs(dy)) == r then
      local X, Y = (cx + dx) * CELL + 2, (cy + dy) * CELL + 2
      if walkable(X, Y) then return X, Y end
    end
  end end end
  return DATA.start[1], DATA.start[2]
end
-- Filet de securite : si Myah est dans un coin sans chemin de retour vers la
-- sortie (salle de bain, derriere un meuble), on la replace sur la case
-- libre reliee a la sortie la plus proche, comme la bouee du web.
function rescueInside(h, up, force)
  local I = D2.inside[h.id] or {}
  local P = (up and I.f1) or h.floor
  if not P then return false end
  local bl = up and (I.blocks1 or {}) or (I.blocks or {})
  local function ok(x, y)
    if not insidePoly(P, x, y) then return false end
    for _, b in ipairs(bl) do if insidePoly(b, x, y) then return false end end
    if not up and I.walls and not DATA.sdbOn then
      for _, b in ipairs(I.walls) do if insidePoly(b, x, y) then return false end end
    end
    return true
  end
  local tx, ty
  if up and I.ladder then tx, ty = I.ladder[2][1], I.ladder[2][2] + 16
  else tx, ty = h.sexit[1], h.sexit[2] - 40 end
  local step = 8   -- couloirs etroits entre meubles : grille fine, sinon sauvetage a tort
  local key = h.id .. (up and "1" or "0") .. (DATA.sdbOn and "o" or "f")
  if DATA.reachKey ~= key then
    local seen, queue = {}, {}
    local function push(x, y)
      local k = math.floor(x / step) .. "," .. math.floor(y / step)
      if not seen[k] and ok(x, y) then seen[k] = { x, y }; queue[#queue + 1] = { x, y } end
    end
    push(tx, ty)
    if #queue == 0 then -- sortie elle-meme bloquee : chercher autour
      for r = step, step * 6, step do for a = 0, 7 do push(tx + math.cos(a * math.pi / 4) * r, ty + math.sin(a * math.pi / 4) * r) end end
    end
    local qi = 1
    while qi <= #queue do
      local c = queue[qi]; qi = qi + 1
      push(c[1] + step, c[2]); push(c[1] - step, c[2]); push(c[1], c[2] + step); push(c[1], c[2] - step)
    end
    DATA.reachKey, DATA.reachSet = key, seen
  end
  local seen = DATA.reachSet
  local function near(x, y)
    for dy = -1, 1 do for dx = -1, 1 do
      if seen[math.floor(x / step) + dx .. "," .. (math.floor(y / step) + dy)] then return true end
    end end
    return false
  end
  if not force and ok(player.x, player.y) and near(player.x, player.y) then return false end
  local best, bd
  for _, c in pairs(seen) do
    -- Sauvetage demande par la joueuse : point sur relié à la sortie/échelle,
    -- même si Myah est sur une case marchable mais coincée dans le décor.
    local d = force and dist(tx, ty, c[1], c[2]) or dist(player.x, player.y, c[1], c[2])
    if not bd or d < bd then best, bd = c, d end
  end
  if best then player.x, player.y = best[1], best[2]; say("Myah est remise sur un chemin libre", 2.8); return true end
  return false
end
function unstickInside(h, up, x, y)
  if insideWalk(h, up, x, y) then return x, y end
  for r = 8, 480, 8 do
    for a = 0, 15 do
      local X, Y = x + math.cos(a * math.pi / 8) * r, y + math.sin(a * math.pi / 8) * r
      if insideWalk(h, up, X, Y) then return X, Y end
    end
  end
  return x, y
end
local function setupWorld()
  trees = {}
  for _, t in ipairs(DATA.trees) do trees[#trees + 1] = { x = t.x, y = t.y, kind = t.kind, front = t.front, fruits = 5, regrow = 0 } end
  flowers = {}   -- comme le web : 12 fleurs tirees au hasard parmi les places placees par Bebelita
  local spots = {}
  for i, f in ipairs(D2.flowers) do spots[i] = f end
  for i = #spots, 2, -1 do local j = math.random(i); spots[i], spots[j] = spots[j], spots[i] end
  for i = 1, math.min(12, #spots) do local f = spots[i]; flowers[#flowers + 1] = { x = f[1], y = f[2], c = math.random(0, 9), regrow = 0, on = true } end
  butterflies = {}
  for i = 1, 6 do   -- 4 papillons comme le web (6 pendant le defi des papillons), nes pres des fleurs
    local f = flowers[(i * 2) % #flowers + 1]
    butterflies[i] = { x = f.x, y = f.y - 12, hx = f.x, hy = f.y, t = i * 1.3, on = i <= 4, regrow = 0, sp = (i - 1) % 5 }
  end
  animals = {}
  for _, a in ipairs(D2.animals) do animals[#animals + 1] = { id = a[1], x = a[2], y = a[3], hx = a[2], hy = a[3], h = a[4], t = math.random() * 5, face = 1, on = true, regrow = 0, tx = a[2], ty = a[3], wait = 2 + math.random() * 4, moving = false } end
  for _, a in ipairs(animals) do a.x, a.y = unstickWorld(a.x, a.y); a.hx, a.hy, a.tx, a.ty = a.x, a.y, a.x, a.y end
  crabs = {}   -- comme le web : un seul crabe, celui des animaux, sur ses deux coins de sable
  shells = {}   -- places de sable placees par Bebelita sur le web (SH_SPOTS)
  for i, p in ipairs(D2.shells or {}) do shells[#shells + 1] = { x = p[1], y = p[2], k = (i - 1) % 5, on = true, regrow = 0 } end
  garden = { { x = 241, y = 156 } }   -- la jardiniere de Maman (web GX=241, GY=142) : menu du potager
  fishes = {}   -- les poissons au bord de la plage, comme dans le jeu en ligne
  local kinds = { "fishA0", "fishA2", "fishB0", "fishB2", "fishA3", "fish4", "fishB3" }
  for i, p in ipairs(D2.seaFish) do fishes[#fishes + 1] = { x = p[1], y = p[2], hx = p[1], hy = p[2], k = kinds[(i - 1) % #kinds + 1], t = i * 2.1, face = 1, size = 0.38 + (i % 5) * 0.03 } end   -- taille web : 0.38 a 0.5
end
-- Crabe comme le web/mobile : au panier, prioritaire sur les coquillages et
-- les habitants autour, rayon tolerant de 36 mesure comme la version web
-- (centre du crabe / milieu de Myah). Premier A : le marqueur avance ;
-- deuxieme A dans le vert : attrape. Sans panier, pas d'invite trompeuse.
function DATA.crabNear()
  if place then return nil end
  for _, a in ipairs(animals) do
    if a.id == "crabe" and a.on and not a.hidden and not a.choice and not a.rel and dist(a.x, a.y - (a.h or 11) / 2, player.x, player.y - 12) < 36 then return a end
  end
end
function DATA.crabAction()
  local a = DATA.crabNear()
  if not a or TOOLS[tool].k ~= "basket" then return false end
  player.moving = false
  player.dir = a.x >= player.x and "right" or "left"
  if not a.catch then
    a.catch, a.moving, a.going = { t = 0, T = 2.4 }, false, false   -- duree mobile/web tactile
    tone(2); say("Doucement… Appuie sur A quand le marqueur est dans le vert !", 2.6)
    return true
  end
  local u = a.catch.t / a.catch.T
  a.catch = nil
  if u > 0.28 and u < 0.9 then   -- zone verte mobile/web
    a.hidden, a.flash, a.moving, a.going = true, { p = 4, t = 1.1 }, false, false
    -- Pendant la quete de Zyno il revient vite pour le deuxieme crabe ;
    -- sinon rythme web apres capture (60 a 90 s).
    a.cyc = (S and ((S.quest and S.quest.toto == "active") or (S.chal and S.chal.k == "crab" and not S.chal.done))) and (8 + math.random() * 8) or (60 + math.random() * 30)
    recordNature("crab", "crab"); tone(4)   -- comme le web : decouvert dans le carnet, meme si on le relache
    a.choice = true
    -- Choix web apres l'attrapage : garder dans le sac ou le relacher.
    -- A rouge = garder (la quete compte), B jaune = relacher (pas dans le sac).
    DATA.askConfirm("Crabe rouge\nTu as attrapé un crabe. Que veux-tu faire ?", function()
      a.choice = nil
      give("crab"); DATA.got("crab"); tone(4); say("Crabe gardé dans ton sac", 2.8); saveGame()
      player.act = { kind = "pick", t = 0, dur = 0.7, hitAt = 0.35 }
    end, "A : Garder dans mon sac", "B : Le relâcher", nil, function()
      a.choice = nil
      local dir = a.x >= player.x and 1 or -1
      local tx, ty = a.x + dir * 30, a.y + 3
      if not walkable(tx, ty) then tx = a.x - dir * 30 end
      if not walkable(tx, ty) then tx, ty = a.hx, a.hy end
      a.hidden, a.flash, a.moving, a.going = false, { p = 4, t = 1.2 }, false, false
      a.tx, a.ty, a.wait, a.cyc = tx, ty, 2.4, 30
      a.rel = { t = 2.4, x = tx, y = ty }   -- il repart content sur le sable, sans compter pour Zyno
      tone(2); say("Le crabe repart content sur le sable !", 3); saveGame()
      player.act = { kind = "pick", t = 0, dur = 0.7, hitAt = 0.35 }
    end)
  else
    a.hidden, a.flash, a.moving, a.going = true, { p = 3, t = 0.8 }, false, false
    a.cyc = 10 + math.random() * 6
    tone(5); say("Aïe ! Il t'a pincé le doigt ! Il se cache…", 3)
  end
  return true
end

-- ======================= habitants =======================
-- places comme la version web le jour : Miraaï se promene dans le salon, Kito sur le canape,
-- Yulia derriere son bureau au musee, Lulia au poste de soin, Maimaï au comptoir.
-- Lila, Romi et Nijan sont dehors (le web les fait visiter des lieux selon l'heure ;
-- la console n'a pas de cycle jour/nuit, ils restent a leur place de plage).
local HOME_POS = { maman = { "home", 300, 640 }, kito = { "home", 682, 714 }, juliana = { "museum", 392, 668 }, soigneuse = { "care", 420, 820 }, maima = { "hall", 610, 690 }, kykah = { "epicerie", 610, 468 }, kahn = { "poissonnerie", 925, 672 }, gardien = { "obs", 292, 862 } }   -- Yurii passe ses journees a l'observatoire, en interieur (V mobile), jamais devant la porte
-- Bebelita 2026-12-28 : le dimanche, Kito est chez lui, a la maison Ukai, avec sa maman Kykah ; l'epicerie est fermee
DATA.DIM = { kito = { "ukai", 545, 463 }, kykah = { "ukai", 520, 730 } }
function DATA.dimanche() return S and (S.telDay or 0) % 7 == 6 or false end
function DATA.placeDuJour(k) return DATA.dimanche() and DATA.DIM[k] or HOME_POS[k] end
local function setupNpcs()
  npcs = {}
  for _, n in ipairs(DATA.npcs) do
    local o = { d = n, x = n.x, y = n.y, house = nil, hx = n.x, hy = n.y, wait = 1 + math.random() * 5, tx = n.x, ty = n.y, moving = false, row = 0, walkT = 0 }
    if n.k == "poggi" then o.x, o.y, o.hx, o.hy = 458, 185, 458, 185 end   -- sa place web (haut3), pas pres d'Ukaï
    if n.k == "pecheur" then o.x, o.y, o.hx, o.hy = 132, 428, 132, 428 end   -- Zyno au bout du ponton (web) : il ne bloque plus l'acces au bateau
    local hp = DATA.placeDuJour(n.k)
    if hp then o.house, o.x, o.y = hp[1], hp[2], hp[3]; o.hx, o.hy = hp[2], hp[3] end
    if n.k == "maman" then o.wp, o.wi, o.wait = { { 300, 640 }, { 400, 600 }, { 540, 625 }, { 620, 600 }, { 780, 650 }, { 960, 700 } }, 1, 5 end   -- trajet web de Miraai, 2 derniers points web dans les meubles ecartes
    if not o.house then o.x, o.y = unstickWorld(o.x, o.y); o.hx, o.hy, o.tx, o.ty = o.x, o.y, o.x, o.y end
    if o.x > 0 then npcs[#npcs + 1] = o end
  end
end
local function questsDone()
  local n = 0
  for _, q in ipairs(DATA.npcs) do if q.id and S.quest[q.id] == "done" then n = n + 1 end end
  return n
end
local function needText(need)
  local o = {}
  for k, n in pairs(need) do o[#o + 1] = n .. " " .. (ITEM[k] or k) .. " (tu en as " .. inv(k) .. ")" end
  return table.concat(o, ", ")
end
local function hasNeed(need)
  for k, n in pairs(need) do if inv(k) < n then return false end end
  return true
end
local QUEST_ORDER = { "rose", "bleu", "soleil", "toto", "plume" }
local function questNpc(id) for _, q in ipairs(DATA.npcs) do if q.id == id then return q end end end
local function currentQuest()
  for _, id in ipairs(QUEST_ORDER) do if S.quest[id] ~= "done" then return id end end
  return nil
end
local function wantsBubble(n)
  if DATA.party then return false end   -- fete : aucune quete proposee, aucun point d'exclamation
  if isBalade() then return false end   -- Balade : aucun « ! », jamais d'obligation (comme le web)
  if not n.id or S.quest[n.id] == "done" then return false end
  return n.id == currentQuest()
end
-- Balade : on peut aider qui on veut, dans l'ordre qu'on veut, avec moins d'objets (quantites du web)
local BALADE = { need = { rose = { coconut = 3, gmangue = 1 }, bleu = { butterfly = 2 }, soleil = { flower = 3 },
  toto = { fish = 2, crab = 2 }, plume = { mango = 3, banana = 4 } }, texts = {
  rose = { start = { "Bonjour ma chérie !", "Je prépare un goûter pour la famille.", "Tu veux bien m'apporter 3 noix de coco ?", "Et cuisiner un Maïmaïa, le gâteau à la mangue ?", "Seulement si tu veux, rien ne presse !" },
           remind = { "Pour le goûter : 3 noix de coco et un Maïmaïa.", "Quand tu veux, ma chérie." },
           done = { "Oh merci ma puce !", "Le goûter va être délicieux.", "Un petit coffre scintille devant la maison, à gauche de la porte." } },
  bleu = { start = { "Myah ! Myah !", "Je voudrais regarder des papillons de près.", "Tu peux m'en attraper 2 avec ton filet ?", "Seulement si tu veux !" },
           remind = { "Il me faut 2 papillons, quand tu veux.", "Avance doucement, ils sont sur les fleurs." },
           done = { "Waaaah, ils sont trop beaux ! Merci Myah !", "Mon petit coffre est à l'étage du musée, en haut de l'échelle." } },
  soleil = { start = { "Bonjour Myah !", "J'aimerais décorer le poste de soin avec des fleurs.", "Tu peux m'en cueillir 3 avec ton panier ?", "Seulement si tu veux !" },
           remind = { "3 jolies fleurs, quand tu veux.", "Elles poussent dans les petits jardins." },
           done = { "Quel beau bouquet ! Merci Myah !", "Un petit coffre scintille devant le poste de soin." } },
  toto = { start = { "Ho ho, Myah !", "Je prépare un repas de la plage.", "Tu peux pêcher 2 poissons et attraper 2 crabes ?", "Seulement si tu veux !" },
           remind = { "2 poissons et 2 crabes, quand tu veux.", "Les poissons près de l'eau, les crabes sur le sable !" },
           done = { "Quelle belle pêche ! Bravo Myah !", "Mon petit coffre est dans la cale de mon bateau." } },
  plume = { start = { "Myah ! Je prépare un goûter au musée.", "Tu peux apporter 3 mangues et 4 bananes ?", "Seulement si tu veux !" },
           remind = { "3 mangues et 4 bananes, quand tu veux.", "Les arbres près du musée en sont pleins !" },
           done = { "Hourra ! Le goûter sera délicieux !", "Un petit coffre t'attend dans l'observatoire, derrière les plantes." } },
} }
function needOf(n) return (isBalade() and n.id and BALADE.need[n.id]) or n.need or {} end-- phrases courtes, lisibles a 7 ans
local QUEST_SHORT = {
  rose = { start = { "Bonjour ma chérie !", "Bientôt, c'est la fête du Cygne.", "Rapporte-moi 4 noix de coco.", "Et cuisine un Maïmaïa, le gâteau à la mangue.", "2 mangues près du musée.", "Chez Kykah : farine, sucre, œufs, épices.", "Puis direction la cuisine de la maison !" },
           remind = { "Il me faut 4 noix de coco.", "Et un Maïmaïa, cuisiné à la maison." } },
  bleu = { start = { "Myah ! Myah !", "Il y a moins de papillons…", "Attrape-m'en 3 avec ton filet.", "Avance doucement, près des fleurs." },
           remind = { "Il me faut 3 papillons.", "Approche-toi doucement !" } },
  soleil = { start = { "Bonjour Myah !", "Les fleurs fanent trop vite.", "Cueille-moi 5 fleurs.", "Prends ton panier." },
             remind = { "Il me faut 5 fleurs.", "Elles poussent dans les jardins." } },
  toto = { start = { "Ho ho, Myah !", "Pour la fête, il me faut du poisson.", "Pêche 3 poissons avec ta canne.", "Et attrape 2 crabes rouges.", "Les crabes sont sur le sable, avec ton panier." },
           remind = { "Il me faut 3 poissons et 2 crabes.", "Les poissons sont près de l'eau." } },
  plume = { start = { "Myah ! On prépare la fête !", "Il me faut 5 mangues.", "Et 6 bananes.", "Les mangues sont près du musée.", "Les bananes sont dans le jardin." },
            remind = { "Il me faut 5 mangues et 6 bananes." } },
}

-- ======================= dialogues =======================
local function paginate(lines)
  -- Bebelita : texte plus grand, peu de texte par cadre, A pour la suite
  -- petites pages : ~65 caracteres max (2-3 lignes en tres gros texte)
  local pages = {}
  for _, line in ipairs(lines) do
    local rest = tostring(line)
    while #rest > 72 do
      local cut = rest:sub(1, 72):match("^.*[.!?…] ") or rest:sub(1, 72):match("^.*[,;:] ") or rest:sub(1, 72):match("^.* ")
      if not cut or #cut < 24 then cut = rest:sub(1, 72):match("^.* ") or rest:sub(1, 72) end   -- jamais un mot coupe en deux
      pages[#pages + 1] = cut:gsub("%s+$", "")
      rest = rest:sub(#cut + 1):gsub("^%s+", "")
    end
    if rest ~= "" then pages[#pages + 1] = rest end
  end
  if #pages == 0 then pages = { "" } end
  return pages
end
local function openDialog(who, lines, after, choices, onChoice)
  if not lines or #lines == 0 then return end
  dlg = { who = who, lines = paginate(lines), i = 1, after = after, back = (scene == "dialog" and dlg and dlg.back) or scene, choices = choices, onChoice = onChoice, sel = 1 }
  scene = "dialog"
end
local function closeDialog()
  local d = dlg; scene = d.back; dlg = nil
  if d.choices then if d.onChoice then d.onChoice(d.sel) end elseif d.after then d.after() end
end

-- ======================= quetes secondaires (demandes du jour du web) =======================
-- Comme le web apres la fin (POST_REQ) : les habitants ont de petits services
-- a demander. Adapte console (Bebelita) : 2 demandes par jour, UNE a la fois,
-- bulle bleue, suivi bloc-notes/journal. Cadeau toutes les 2 demandes
-- reussies, comme le web (postReward) : un sticker pour la tenue
-- (Tortue, Coquillage, Meduse) et parfois un tresor rare a collectionner.
-- Collection consultable dans le carnet nature (pages Stickers / Tresors).
-- Histoire : apres les 5 plumes. Balade : libre, quand on veut (comme le web).
-- Textes et quantites EXACTS du web (POST_REQ, game.js) : ne pas reformuler.
DATA.SIDE_REQ = {
  { k = "maman", who = "Miraaï", need = { coconut = 3 }, txt = "Ma chérie, je refais la boisson de coco de la fête : tu me rapportes 3 noix de coco ?" },
  { k = "maman", who = "Miraaï", need = { gmangue = 1 }, txt = "Tout le monde me réclame ton gâteau ! Tu nous refais un Maïmaïa ?" },
  { k = "pecheur", who = "Zyno", need = { fish = 3 }, txt = "Ho ho ! Avec l'eau claire, les poissons sont revenus. Tu m'en pêches 3 pour mon étal ?" },
  { k = "soigneuse", who = "Lulia", need = { flower = 4 }, txt = "Je voudrais un bouquet pour le poste de soin. Tu me cueilles 4 fleurs ?" },
  { k = "frere", who = "Nijan", need = { butterfly = 2 }, txt = "Myah ! Tu m'attrapes 2 papillons ? Je veux les dessiner, et après on les relâche !" },
  { k = "kykah", who = "Kykah", need = { shell = 3 }, txt = "J'ai plein de commandes de colliers ! Tu me trouves 3 coquillages sur la plage ?" },
  { k = "poggi", who = "Poggi", need = { banana = 4 }, txt = "Les bananiers croulent sous les fruits ! Tu m'aides à en récolter 4 ?" },
  { k = "kahn", who = "Kahn", need = { mango = 3 }, txt = "Ma grande, il me faudrait 3 mangues pour le marché de demain." },
  { k = "lila", who = "Lila", need = { crab = 2 }, txt = "Pour mon carnet de sciences, tu m'attrapes 2 crabes ? Je les observe à la loupe et je les relâche !" },
  { k = "romi", who = "Romi", need = { fish = 2 }, txt = "Yo Myah ! Tu me pêches 2 poissons ? On fait un barbecue sur la plage ce soir." },
}
function DATA.sideState()
  if type(S.side) ~= "table" then S.side = { i = 1, nd = 0, today = 0, active = false } end
  if type(S.side.balActive) ~= "table" then S.side.balActive = {} end
  if type(S.side.balDone) ~= "table" then S.side.balDone = {} end
  -- Ancienne sauvegarde Balade : la demande deja acceptee reste acceptee,
  -- mais la file imposee et sa bulle disparaissent (libre arbitre).
  if isBalade() and S.side.active and type(S.side.queue) == "table" then
    local idx = S.side.queue[(S.side.today or 0) + 1]
    if idx and DATA.SIDE_REQ[idx] then S.side.balActive[idx] = true end
    S.side.active = false
  end
  return S.side
end
function DATA.sideOn() return S and (isBalade() or (S.plumes or 0) >= 5) end
function DATA.sideEligible(r)
  for _, n in ipairs(DATA.npcs) do
    if n.k == r.k then return (not n.id) or S.quest[n.id] == "done" end
  end
  return true
end
-- Comme le web (postNewDay) : chaque jour, 2 habitants tires au hasard,
-- chacun avec une de ses demandes au hasard. Console : une a la fois.
function DATA.sidePickDay()
  local st = DATA.sideState()
  if type(st.queue) == "table" and #st.queue > 0 then return end
  local who, seen = {}, {}
  for i, r in ipairs(DATA.SIDE_REQ) do
    if DATA.sideEligible(r) and not seen[r.k] then seen[r.k] = true; who[#who + 1] = r.k end
  end
  if #who == 0 then return end
  for i = #who, 2, -1 do local j = math.random(i); who[i], who[j] = who[j], who[i] end
  st.queue = {}
  for n = 1, math.min(2, #who) do
    local opts = {}
    for i, r in ipairs(DATA.SIDE_REQ) do if r.k == who[n] then opts[#opts + 1] = i end end
    st.queue[#st.queue + 1] = opts[math.random(#opts)]
  end
end
function DATA.sideCur()
  -- Balade : aucune demande preselectionnee, aucun ordre, aucun rappel.
  -- Les petits services se proposent seulement en discutant (sideBaladeTalk).
  if isBalade() then return nil end
  if not DATA.sideOn() then return nil end
  local st = DATA.sideState()
  if (st.today or 0) >= 2 then return nil end
  DATA.sidePickDay()
  local idx = st.queue and st.queue[(st.today or 0) + 1]
  return idx and DATA.SIDE_REQ[idx] or nil
end
function DATA.sideBubble(n)
  if DATA.party then return nil end   -- fete : aucune demande proposee
  if isBalade() then return nil end   -- Balade : jamais de « ! », pour ne pas stresser
  local r = DATA.sideCur()
  if not r or r.k ~= n.k then return nil end
  if not DATA.sideState().active then return "!", { 0.1, 0.45, 0.85 } end
  if hasNeed(r.need) then return "v", { 0.15, 0.55, 0.2 } end
  return "?", { 0.1, 0.45, 0.85 }
end
function DATA.sideNewDay()
  if not S then return end
  local st = DATA.sideState(); st.today = 0; st.active = false; st.queue = nil
  st.balDone = {}   -- Balade : demain, chacun peut reproposer ; les services acceptes restent, sans pression
end
-- Balade libre (Bebelita) : les petits services sont disponibles des qu'on
-- discute, dans n'importe quel ordre, sans bulle ni obligation. Refuser ou
-- ignorer ne change rien et ne declenche aucun rappel. Un service rendu
-- chez un habitant n'est pas repropose le meme jour, pour garder la surprise
-- des cadeaux ; tous les autres habitants restent disponibles.
function DATA.sideBaladeList()
  local st, out = DATA.sideState(), {}
  for idx in pairs(st.balActive) do
    if DATA.SIDE_REQ[idx] then out[#out + 1] = idx end
  end
  table.sort(out)
  return out
end
function DATA.sideFor(k)
  if not isBalade() then return nil end
  local st = DATA.sideState()
  for _, idx in ipairs(DATA.sideBaladeList()) do
    if DATA.SIDE_REQ[idx].k == k then return idx, DATA.SIDE_REQ[idx], true end
  end
  if st.balDone[k] then return nil end
  for idx, r in ipairs(DATA.SIDE_REQ) do
    if r.k == k then return idx, r, false end
  end
  return nil
end
DATA.STK_REWARDS = {   -- stickers des demandes, comme le web (STK_SW)
  { id = "sw_an_tortue", n = "Tortue", img = "assets/spr/an_tortue.png" },
  { id = "sw_shell0", n = "Coquillage", img = "assets/spr/shell0.png" },
  { id = "sw_nuit_meduse", n = "Méduse", img = "assets/spr/nuit_meduse.png" },
}
DATA.TREASURES = {   -- tresors rares du web (COLL, cat tresors), images allegees
  { id = "t0", n = "Orchidée Nakara", img = "assets/spr/tre0.png" },
  { id = "t1", n = "Champignon Lumiki", img = "assets/spr/tre1.png" },
  { id = "t2", n = "Corail Koralia", img = "assets/spr/tre2.png" },
  { id = "t3", n = "Bambou Solaï", img = "assets/spr/tre3.png" },
  { id = "t4", n = "Pitaya Saphir", img = "assets/spr/tre4.png" },
  { id = "t5", n = "Éventail Plumaï", img = "assets/spr/tre5.png" },
  { id = "t6", n = "Œuf du Dodo", img = "assets/spr/tre6.png" },
  { id = "t7", n = "Coco Jadéa", img = "assets/spr/tre7.png" },
  { id = "t8", n = "Tiaré Opali", img = "assets/spr/tre8.png" },
  { id = "t9", n = "Pierre Lunaï", img = "assets/spr/tre9.png" },
  { id = "t10", n = "Palme Étoilée", img = "assets/spr/tre10.png" },
  { id = "t11", n = "Épingles Moana", img = "assets/spr/tre11.png" },
}
function DATA.collState()
  if type(S.coll) ~= "table" then S.coll = {} end
  if type(S.coll.stk) ~= "table" then S.coll.stk = {} end
  if type(S.coll.tre) ~= "table" then S.coll.tre = {} end
  return S.coll
end
function DATA.collCount(list, owned)
  local n = 0
  for _, d in ipairs(list) do if owned[d.id] then n = n + 1 end end
  return n
end
-- Recompense comme le web : sticker suivant, et tresor rare une fois sur deux.
-- Stickers finis : un tresor a chaque cadeau. Tout collectionne : coquillages/graines.
function DATA.sideReward(who, nd)
  local c = DATA.collState()
  local stk
  for _, d in ipairs(DATA.STK_REWARDS) do if not c.stk[d.id] then stk = d break end end
  local nStk = DATA.collCount(DATA.STK_REWARDS, c.stk)
  local tre
  if not stk or (nd + nStk) % 2 == 0 then
    for _, d in ipairs(DATA.TREASURES) do if not c.tre[d.id] then tre = d break end end
  end
  if stk then c.stk[stk.id] = true end
  if tre then c.tre[tre.id] = true end
  if not stk and not tre then return "Tu gagnes une étoile !" end   -- comme le web quand tout est collectionne
  local parts = {}
  if stk then parts[#parts + 1] = "le sticker « " .. stk.n .. " » pour ta tenue (vestiaire)" end
  if tre then parts[#parts + 1] = "un trésor rare : " .. tre.n .. " (à accrocher au mur)" end
  return who .. " t'offre " .. table.concat(parts, " et ") .. " !"
end
local chatterOf   -- declare plus bas, utilise par les defis
-- Balade : proposition en discutant seulement. Oui, non, plus tard ou
-- laisser tomber : tout est permis, sans consequence ni rappel pressant.
function DATA.sideBaladeTalk(o, shopFn, backFn)
  local idx, r, active = DATA.sideFor(o.d.k)
  if not idx then return false end
  local st = DATA.sideState()
  local function finish()
    for k, c in pairs(r.need) do S.inv[k] = inv(k) - c end
    st.balActive[idx] = nil; st.balDone[r.k] = true; st.nd = (st.nd or 0) + 1
    local nd = st.nd
    openDialog(o.d.who, { "Merci, Myah ! Tu es la meilleure !" }, function()
      if nd % 2 == 0 then say(DATA.sideReward(r.who, nd), 6)
      else say("Petit service réussi, merci !", 4) end
      saveGame()
    end)
    saveGame()
  end
  local function decline()
    if backFn then backFn() else say("D'accord, quand tu veux !", 3) end
  end
  if active and hasNeed(r.need) then
    local ch = { "Donner", "Pas maintenant" }
    if shopFn then ch = { "Donner", "Faire des achats", "Pas maintenant" } end
    openDialog(o.d.who, { r.txt, "Tu as déjà tout ! (" .. needText(r.need) .. ")", "Seulement si tu veux." }, nil, ch, function(i)
      if ch[i] == "Donner" then finish()
      elseif ch[i] == "Faire des achats" then shopFn()
      else decline() end
    end)
  elseif active then
    local ch = { "C'est noté", "Laisser tomber" }
    if shopFn then ch = { "C'est noté", "Faire des achats", "Laisser tomber" } end
    openDialog(o.d.who, { r.txt, "Quand tu veux, rien ne presse. (" .. needText(r.need) .. ")" }, nil, ch, function(i)
      if ch[i] == "Laisser tomber" then
        st.balActive[idx] = nil; saveGame(); say("D'accord, aucun souci !", 3)
      elseif ch[i] == "Faire des achats" then shopFn()
      elseif backFn then backFn() end
    end)
  else
    local ch = { "Oui, je t'aide !", "Pas maintenant" }
    if shopFn then ch = { "Oui, je t'aide !", "Faire des achats", "Pas maintenant" } end
    openDialog(o.d.who, { r.txt, "Seulement si tu veux, rien ne presse !" }, nil, ch, function(i)
      if ch[i] == "Oui, je t'aide !" then
        st.balActive[idx] = true; saveGame()
        say("C'est noté dans ton bloc-notes (R2). Quand tu veux !", 4)
      elseif ch[i] == "Faire des achats" then shopFn()
      else decline() end
    end)
  end
  return true
end
function DATA.sideTalk(o, shopFn, backFn)
  if isBalade() then return DATA.sideBaladeTalk(o, shopFn, backFn) end
  local r = DATA.sideCur()
  if not r or r.k ~= o.d.k then return false end
  local st = DATA.sideState()
  if hasNeed(r.need) then   -- comme le web : on donne tout de suite, pas d'acceptation inventee
    for k, c in pairs(r.need) do S.inv[k] = inv(k) - c end
    st.active = false; st.nd = (st.nd or 0) + 1; st.today = (st.today or 0) + 1; st.i = (st.i or 1) + 1
    local nd = st.nd
    openDialog(o.d.who, { "Merci, Myah ! Tu es la meilleure !" }, function()
      if nd % 2 == 0 then say(DATA.sideReward(r.who, nd), 6)
      else say("Mission du jour réussie ! Encore une, et tu gagnes un cadeau.", 4) end
      saveGame()
    end)
    saveGame()
    return true
  end
  st.active = true; saveGame()   -- suivi bloc-notes/journal console, texte web inchange
  local lines = { r.txt, "Reviens me voir quand tu as tout ! (" .. needText(r.need) .. ")" }
  if shopFn then
    openDialog(o.d.who, lines, nil, { "Faire des achats", "Au revoir" }, function(i) if i == 1 then shopFn() end end)
  else
    openDialog(o.d.who, lines)
  end
  return true
end

-- ======================= defis de Lila, Romi et Kahn (web) =======================
-- Catalogue, textes, quantites et delais EXACTS du web (CHAL_CATALOG,
-- kidTalk0, chalTick) : un objet rare a gagner. Balade = mode calme du web
-- (sans chrono) ; Histoire = chrono web (3 minutes, 1 minute pour Romi).
DATA.CHAL_CATALOG = {
  lila = { { k = "butterfly", n = 5, nm = "papillons", ask = "Attrape 5 papillons avec ton filet" }, { k = "flower", n = 6, nm = "fleurs", ask = "Cueille 6 fleurs avec ton panier" }, { k = "shell", n = 4, nm = "coquillages", ask = "Ramasse 4 coquillages sur la plage" } },
  kahn = { { k = "fish", n = 4, nm = "poissons", ask = "Pêche 4 poissons avec ta canne" }, { k = "crab", n = 3, nm = "crabes", ask = "Attrape 3 crabes avec ton panier" }, { k = "fish", n = 6, nm = "poissons", ask = "Pêche 6 poissons avec ta canne" } },
  romi = { { k = "fish", n = 2, nm = "poissons", ask = "Pêche 2 poissons avec ta canne" }, { k = "crab", n = 2, nm = "crabes", ask = "Attrape 2 crabes avec ton panier" }, { k = "coconut", n = 4, nm = "noix de coco", ask = "Ramasse 4 noix de coco" } },
}
DATA.CHAL_NAME = { lila = "Lila", romi = "Romi", kahn = "Kahn" }
DATA.chalCd = {}
function DATA.chalFmt(t)
  t = math.max(0, math.ceil(t)); return math.floor(t / 60) .. ":" .. string.format("%02d", t % 60)
end
function DATA.chalCalm() return isBalade() end
function DATA.chalTick(dt)
  if DATA.party then return end   -- fete : defi en pause, aucune pression
  local c = S and S.chal
  if not c or scene == "dialog" then return end
  local cur = inv(c.k)
  if cur > (c.last or 0) then c.got = (c.got or 0) + cur - c.last end
  c.last = cur
  if not DATA.chalCalm() and not c.done then c.t = (c.t or 0) - dt end
  if (c.got or 0) >= c.n then
    if not c.done then
      c.done = true; c.t = 0; tone(4)
      say(isBalade() and ("Défi réussi ! Va voir " .. DATA.CHAL_NAME[c.who] .. " quand tu veux.") or ("Défi terminé ! Rapporte-le à " .. DATA.CHAL_NAME[c.who]), 5); saveGame()
    end
  elseif not DATA.chalCalm() and (c.t or 0) <= 0 then
    say("Temps écoulé ! Réessaie plus tard", 4.5)
    DATA.chalCd[c.who] = love.timer.getTime() + 60; S.chal = nil; saveGame()
  end
end
function DATA.chalTalk(o)
  local k = o.d.k
  if not DATA.CHAL_CATALOG[k] then return false end
  local c = S.chal
  if c and c.done and c.who == k then
    local coll = DATA.collState(); local tre
    for _, d in ipairs(DATA.TREASURES) do if not coll.tre[d.id] then tre = d break end end
    openDialog(o.d.who, { "Bravo, tu as réussi la mission !",
      tre and ("Tu remportes : " .. tre.n .. " ! (voir la collection)") or "Tu as déjà tous mes trésors ! Tiens, trois beaux coquillages." },
      function()
        if tre then coll.tre[tre.id] = true else give("shell", 3); DATA.got("shell", 3) end
        if not isBalade() then DATA.chalCd[k] = love.timer.getTime() + 100 end
        S.chal = nil; saveGame()
        if tre then say("Un objet rare pour ta collection !", 4) end
      end)
    return true
  end
  if c and c.who == k then
    local left = c.n - (c.got or 0)
    if isBalade() then
      openDialog(o.d.who, { "Ton petit défi : " .. c.ask .. ".", "Il te reste " .. left .. " " .. c.nm .. ", quand tu veux, sans chrono." },
        nil, { "C'est noté", "Laisser tomber" }, function(i)
          if i == 2 then S.chal = nil; saveGame(); say("D'accord, aucun souci !", 3) end
        end)
    else
      openDialog(o.d.who, { "Courage ! Il te reste " .. left .. " " .. c.nm .. " et " .. DATA.chalFmt(c.t or 0) .. "." })
    end
    return true
  end
  if c and isBalade() then
    -- Libre arbitre : on peut laisser tomber le defi en cours, sans
    -- consequence, puis ecouter celui-ci. Rien n'est impose.
    openDialog(o.d.who, { "Tu as déjà un petit défi avec " .. DATA.CHAL_NAME[c.who] .. ".",
      "Tu peux le garder, ou le laisser tomber pour écouter le mien." },
      nil, { "Garder l'autre", "Laisser tomber l'autre" }, function(i)
        if i == 2 then S.chal = nil; saveGame(); DATA.chalTalk(o) end
      end)
    return true
  end
  if c then return false end   -- Histoire : un seul defi a la fois, comme le web
  if not isBalade() and (DATA.clock or 0) >= 420 then return false end   -- Histoire : pas de defi la nuit tombee (web)
  if not isBalade() and love.timer.getTime() < (DATA.chalCd[k] or 0) then return false end
  S.chalLast = S.chalLast or {}
  local opts = {}
  for i, d in ipairs(DATA.CHAL_CATALOG[k]) do if i ~= S.chalLast[k] then opts[#opts + 1] = i end end
  local ci = opts[math.random(#opts)]; local d = DATA.CHAL_CATALOG[k][ci]
  local lines = {}
  for _, l in ipairs(chatterOf(k)) do lines[#lines + 1] = l end
  lines[#lines + 1] = DATA.CHAL_NAME[k] .. " te lance un défi : " .. d.ask .. (DATA.chalCalm() and ", sans chrono, quand tu veux" or " en 3 minutes") .. ". Récompense : un objet rare ! Tu relèves le défi ?"
  openDialog(o.d.who, lines, nil, { "Oui", "Non" }, function(i)
    if i == 1 then
      S.chalLast[k] = ci
      S.chal = { who = k, k = d.k, n = d.n, nm = d.nm, ask = d.ask, got = 0, last = inv(d.k), t = k == "romi" and 60 or 180, done = false }
      saveGame(); say(isBalade() and "C'est noté, quand tu veux !" or "Défi lancé !", 2.4)
    elseif isBalade() then
      say("D'accord, quand tu veux !", 3)   -- refuser ne bloque rien, aucun delai
    else
      DATA.chalCd[k] = love.timer.getTime() + 20
    end
  end)
  return true
end

-- ======================= plats offerts : parfois un objet rare =======================
-- Idee Bebelita 2026-12-16 : hors quete, offrir un plat cuisine a un
-- habitant peut rapporter, parfois seulement pour garder la surprise, un
-- objet rare / tresor rare en reconnaissance (collection du carnet nature).
-- Pas a chaque fois : environ 1 chance sur 3, et au plus tard au 3e plat
-- offert depuis le dernier tresor, pour ne jamais frustrer. Les quetes,
-- demandes du jour et defis passent toujours avant (voir talkTo).
DATA.DISHES = { "gmangue", "gbanane", "tipaiki", "soupe", "gmiel", "barra", "papi" }
function DATA.dishOwned()
  local out = {}
  for _, k in ipairs(DATA.DISHES) do if inv(k) > 0 then out[#out + 1] = k end end
  return out
end
function DATA.dishOffer(o, backFn)
  local owned = DATA.dishOwned()
  if #owned == 0 then return false end
  local choices = {}
  for _, k in ipairs(owned) do choices[#choices + 1] = "Offrir " .. ITEM[k] .. " (x" .. inv(k) .. ")" end
  choices[#choices + 1] = "Pas maintenant"
  openDialog(o.d.who, { "Tu veux m'offrir un plat ?" }, nil, choices, function(i)
    local k = owned[i]
    if not k then if backFn then backFn() end return end
    if inv(k) <= 0 then return end
    S.inv[k] = inv(k) - 1
    local coll = DATA.collState(); local tre
    for _, d in ipairs(DATA.TREASURES) do if not coll.tre[d.id] then tre = d break end end
    local since = S.dishGift or 0
    local rare = tre and (since >= 2 or math.random() < 0.35)
    if rare then
      S.dishGift = 0
      openDialog(o.d.who, { "Oh, merci Myah !", "Tiens, pour te remercier : " .. tre.n .. " !" }, function()
        coll.tre[tre.id] = true; tone(4); saveGame()
        say("Un objet rare pour ta collection !", 4.5)
      end)
    elseif not tre and (since >= 2 or math.random() < 0.35) then
      S.dishGift = 0
      openDialog(o.d.who, { "Oh, merci Myah !", "Tu as déjà tous les trésors ! Tiens, trois beaux coquillages." }, function()
        give("shell", 3); DATA.got("shell", 3); tone(4); saveGame()
      end)
    else
      S.dishGift = since + 1
      openDialog(o.d.who, { "Oh, merci Myah !", "Ton " .. ITEM[k] .. " sent si bon !" })
      saveGame()
    end
  end)
  return true
end
-- Menu doux quand Myah a un plat dans le sac : discuter ou offrir.
-- Sans plat (ou pour Kito, le bebe), rien ne change.
function DATA.dishTalk(o, chatFn)
  if o.d.k == "kito" or #DATA.dishOwned() == 0 then return false end
  openDialog(o.d.who, { "Bonjour Myah !" }, nil, { "Discuter", "Offrir un plat", "Au revoir" }, function(i)
    if i == 1 then chatFn()
    elseif i == 2 then DATA.dishOffer(o, function() DATA.dishTalk(o, chatFn) end) end
  end)
  return true
end

-- ======================= coffres =======================
local CHESTS = {
  rose = { house = nil, x = 142, y = 222, img = "c0" }, soleil = { house = nil, x = 294, y = 250, img = "c0" },
  bleu = { house = "museum", up = true, x = 405, y = 398, img = "c0" },   -- bord avant mezzanine, visible depuis le rez-de-chaussee, pas cache derriere le bureau
  plume = { house = "obs", x = 560, y = 740, img = "h1" },   -- place web : derriere les plantes, pas sur la longue-vue
  toto = { house = "cabin", x = 505, y = 548, img = "h0" },
}
local function chestReady(id) return S.quest[id] == "done" and not S.opened[id] end
-- Bebelita 2026-12-16 : coffres accessibles, halo tolerant, A pres du coffre
-- meme pas parfaitement dessus (75 dedans comme le web, 34 dehors).
-- Le coffre de Nijan (bleu) se voit des le debut, ferme a clef, comme le web.
DATA.chestNear = function()
  for id, c in pairs(CHESTS) do
    local here = (c.house == (place and place.id or nil)) and (not c.up or (place and place.up))
    if here and not S.opened[id] and (chestReady(id) or id == "bleu")
      and dist(player.x, player.y, c.x, c.y) < (place and 75 or 34) then return id, chestReady(id) end
  end
end
local endingShown = false
local function openChest(id)
  S.opened[id] = true; S.plumes = S.plumes + 1; saveGame()
  DATA.chestGoneAt = DATA.chestGoneAt or {}; DATA.chestGoneAt[id] = love.timer.getTime() + 2.4   -- comme le web : le coffre disparait apres la plume
  player.act = { kind = "chest", t = 0, dur = 0.8, hitAt = 9 }
  if isBalade() then openDialog("Le petit coffre", { "Un petit trésor de l'île ! (" .. S.plumes .. "/5)" })
  else openDialog("Le coffre", { "Une plume de Gaïkin ! (" .. S.plumes .. "/5)" }, function() if S.plumes >= 5 then DATA.startFinale() end end) end
end

-- ======================= mini-jeux (déclarés plus bas) =======================
local startMemory, startPiano, startRythme, startFight
-- Bebelita : les jeux sont uniquement dans le coffre a jouets, aucun habitant
-- ne propose de mini-jeu (ni Kykah, ni Lila, Romi ou Poggi).
chatterOf = function(k)
  local src = (not isBalade() and S.plumes >= 5 and CHAT.CHAT_END[k]) or CHAT.CHAT[k]
  if isBalade() and src then   -- comme le web : pas de phrases sur les plumes en Balade
    local f = {}
    for _, lines in ipairs(src) do
      local bad = false
      for _, l in ipairs(lines) do if l:find("[Pp]lume") then bad = true end end
      if not bad then f[#f + 1] = lines end
    end
    if #f > 0 then src = f end
  end
  if not src or #src == 0 then return { "Belle journée sur l'île, n'est-ce pas ?" } end
  S.talk[k] = ((S.talk[k] or 0) % #src) + 1
  return src[S.talk[k]]
end

local shopSel = 1
-- Boutique classee par categories comme la vraie boutique web/mobile
-- (onglets L1/R1, demande Bebelita 2026-12-16) : plus jamais 14 lignes
-- ecrasees. Kykah vend aussi des bijoux : colliers et joncs du web, prix
-- en coquillages (et perles/fleurs pour certains), un seul exemplaire.
local SHOP_CATS = {
  { nm = "Épicerie", items = {
    { k = "farine", nm = "Farine de maïs", pay = "mais", n = 2, get = 1 },
    { k = "sucre", nm = "Sucre de canne", pay = "csucre", n = 1, get = 1 },
    { k = "oeuf", nm = "Œufs (boîte de 6)", pay = "shell", n = 3, get = 6 },
    { k = "epices", nm = "Épices", pay = "shell", n = 2, get = 2 },
    { k = "citron", nm = "Citrons verts", pay = "shell", n = 2, get = 2 },
    { k = "plantain", nm = "Bananes plantain", pay = "shell", n = 2, get = 2 },
    { k = "patate", nm = "Patates douces", pay = "shell", n = 2, get = 2 },
    { k = "taro", nm = "Ignames", pay = "shell", n = 2, get = 2 },
  } },
  { nm = "Graines", items = {
    { k = "sd_patate", nm = "Graines patate x5", pay = "shell", n = 2, get = 5 },
    { k = "sd_gingembre", nm = "Graines gingembre x5", pay = "shell", n = 2, get = 5 },
    { k = "sd_arachide", nm = "Graines cacahuètes x5", pay = "shell", n = 2, get = 5 },
    { k = "sd_taro", nm = "Graines igname x5", pay = "shell", n = 2, get = 5 },
    { k = "sd_mais", nm = "Graines maïs x5", pay = "shell", n = 2, get = 5 },
    { k = "sd_csucre", nm = "Graines canne x5", pay = "shell", n = 2, get = 5 },
  } },
  { nm = "Bijoux", items = {
    { k = "n_corail", nm = "Collier corail", pay = "shell", n = 8, get = 1, unique = true },
    { k = "n_fleur", nm = "Collier frangipanier", pay = "shell", n = 10, get = 1, unique = true },
    { k = "n_perle", nm = "Collier perles et plume", pay = "shell", n = 6, pay2 = "perle", n2 = 2, get = 1, unique = true },
    { k = "n_or", nm = "Collier plume d'or", pay = "shell", n = 40, pay2 = "perle", n2 = 4, get = 1, unique = true },
    { k = "n_cygne", nm = "Collier du Cygne", pay = "shell", n = 60, get = 1, unique = true },
    { k = "br_jonc", nm = "Jonc", pay = "shell", n = 6, get = 1, unique = true },
    { k = "br_coq", nm = "Jonc coquillage", pay = "shell", n = 6, get = 1, unique = true },
    { k = "br_cygne", nm = "Jonc cygne", pay = "shell", n = 3, pay2 = "flower", n2 = 12, get = 1, unique = true },
  } },
}
DATA.fishShop = {
  { k = "fish", nm = "Poisson frais du jour", pay = "shell", n = 2, get = 1 },
  { k = "crab", nm = "Crabe", pay = "shell", n = 2, get = 1 },
}
DATA.shopCats, DATA.shopTab = SHOP_CATS, 1
DATA.shopList, DATA.shopTitle = SHOP_CATS[1].items, "Boutique de Kykah"
DATA.shopEpi = SHOP_CATS[1].items
DATA.openShop = function(cats, title, rec) DATA.BQ.open(cats, title, rec) end   -- boutique.lua
DATA.openKykahShop = function(rec) DATA.openShop(SHOP_CATS, "Boutique de Kykah", rec) end
DATA.openKahnShop = function() DATA.openShop({ { nm = "Poissons", items = DATA.fishShop } }, "Poissonnerie de Kahn") end
-- Marchands (demande Bebelita 2026-12-16) : a la premiere visite, le PNJ
-- explique comment ca fonctionne, puis les choix s'affichent. Les fois
-- suivantes, juste un menu direct : Discuter / Faire des achats / Au revoir
-- (les jeux sont uniquement dans le coffre a jouets, demande Bebelita). Premiere visite memorisee dans S.met (sauvegarde).
local function talkKykah(o)
  S.met = S.met or {}
  if not S.met.kykah then
    S.met.kykah = true; saveGame()
    openDialog(o.d.who, { "Bonjour Myah ! Bienvenue dans ma boutique !",
      "Farine, sucre, œufs, épices et graines : tout s'échange.",
      "Tu paies avec du maïs, de la canne ou des coquillages.",
      "Que veux-tu faire ?" }, nil,
      isBalade() and { "Faire des achats", "Un petit service ?", "Au revoir" } or { "Faire des achats", "Au revoir" }, function(i)
        if i == 1 then DATA.openKykahShop()
        elseif i == 2 and isBalade() then DATA.sideBaladeTalk(o, function() DATA.openKykahShop() end, function() talkKykah(o) end) end
      end)
  else
    local ch, w = { "Discuter", "Faire des achats" }, DATA.BQ.kykahWant()
    if w then table.insert(ch, 1, "Voir les ingrédients") end   -- une recette en cours : elle propose ce qu'il manque
    if isBalade() and DATA.sideFor("kykah") then ch[#ch + 1] = "Un petit service ?" end
    if #DATA.dishOwned() > 0 then ch[#ch + 1] = "Offrir un plat" end
    ch[#ch + 1] = "Au revoir"
    openDialog(o.d.who, { w and "Tu prépares un " .. w.nm .. " ? J'ai ce qu'il te faut !" or "Bonjour Myah ! Que veux-tu faire ?" }, nil, ch, function(i)
      if ch[i] == "Voir les ingrédients" then DATA.openKykahShop(true)
      elseif ch[i] == "Discuter" then openDialog(o.d.who, chatterOf("kykah"), function() talkKykah(o) end)
      elseif ch[i] == "Faire des achats" then DATA.openKykahShop()
      elseif ch[i] == "Un petit service ?" then DATA.sideBaladeTalk(o, function() DATA.openKykahShop() end, function() talkKykah(o) end)
      elseif ch[i] == "Offrir un plat" then DATA.dishOffer(o, function() talkKykah(o) end) end
    end)
  end
end
DATA.talkKahn = function(o)
  S.met = S.met or {}
  if not S.met.kahn then
    S.met.kahn = true; saveGame()
    openDialog(o.d.who, { "Ma puce ! Bienvenue à la poissonnerie !",
      "Poisson frais et crabes : tout s'échange contre des coquillages.",
      "Ou alors, pêche-les toi-même sur la plage !",
      "Que veux-tu faire ?" }, nil,
      isBalade() and { "Faire des achats", "Un petit service ?", "Au revoir" } or { "Faire des achats", "Au revoir" }, function(i)
        if i == 1 then DATA.openKahnShop()
        elseif i == 2 and isBalade() then DATA.sideBaladeTalk(o, function() DATA.openKahnShop() end, function() DATA.talkKahn(o) end) end
      end)
  else
    local ch = { "Discuter", "Faire des achats" }
    if isBalade() and DATA.sideFor("kahn") then ch[#ch + 1] = "Un petit service ?" end
    if #DATA.dishOwned() > 0 then ch[#ch + 1] = "Offrir un plat" end
    ch[#ch + 1] = "Au revoir"
    openDialog(o.d.who, { "Ma puce ! Que veux-tu faire ?" }, nil, ch, function(i)
      if ch[i] == "Discuter" then if not DATA.chalTalk(o) then openDialog(o.d.who, chatterOf("kahn"), function() DATA.talkKahn(o) end) end
      elseif ch[i] == "Faire des achats" then DATA.openKahnShop()
      elseif ch[i] == "Un petit service ?" then DATA.sideBaladeTalk(o, function() DATA.openKahnShop() end, function() DATA.talkKahn(o) end)
      elseif ch[i] == "Offrir un plat" then DATA.dishOffer(o, function() DATA.talkKahn(o) end) end
    end)
  end
end
-- ======================= ile Kobhak : billet, capitaine, traversee =======================
-- Regles web + Bebelita : ticket achete au Comptoir de Maimaï pour
-- 2 fleurs et 2 noix de coco, remis a Zyno le capitaine au ponton.
-- Aucun depart sans ticket. Ile ouverte en Balade et apres la fin Histoire.
function DATA.kobOpen() return isBalade() or S.endingSeen or S.kobhak end
DATA.KOB_ZONES = {
  { "Le Ponton", 190, 540, 440, 720 }, { "La Boutique de Koki", 270, 410, 450, 540 },
  { "Le Dispensaire d'Okaï", 410, 255, 590, 390 }, { "Le Potager", 585, 330, 790, 450 },
  { "La Maison dans l'Arbre", 800, 20, 1000, 200 }, { "Le Phare", 1040, 40, 1230, 190 },
  { "La Mare aux Nénuphars", 1080, 215, 1290, 320 }, { "Les Marches du Phare", 1000, 190, 1140, 410 },
  { "Le Grand Eucalyptus", 780, 200, 1000, 520 }, { "Chez Tomba, le jardinier", 1000, 410, 1230, 600 },
  { "La Falaise Fleurie", 70, 150, 370, 330 }, { "L'Escalier de la Falaise", 190, 300, 420, 440 },
  { "La Forêt d'Eucalyptus", 350, 90, 830, 330 }, { "La Plage des Galets", 330, 500, 900, 700 },
}
function DATA.kobZoneName(x, y)
  for _, z in ipairs(DATA.KOB_ZONES) do
    if x >= z[2] and x <= z[4] and y >= z[3] and y <= z[5] then return z[1] end
  end
  return "L'Île aux Koalas"
end
function DATA.kobStartVoyage(dest)
  if DATA.voyage then return end
  S.kobVoyage = dest; saveGame()   -- quitter pendant la traversee ne perd ni ticket ni voyage
  goTo(function() DATA.voyage = { t = 0, dest = dest }; scene = "voyage"; player.moving = false end)
end
function DATA.kobArrive(dest)
  DATA.voyage = nil; S.kobVoyage = nil
  if dest == "kobhak" then
    local h = houseById("kobhak"); place = h; place.up = false; exitLock = true
    player.x, player.y = 275, 612; player.dir = "up"; scene = "inside"
    h.name = DATA.kobZoneName(player.x, player.y)
    local z = insideZoom(h); cam.zoom = z; centerCamInside(h, z)
    S.kobhakSeen = true; saveGame()
    say("Terre en vue ! Bienvenue sur l'île Kobhak, l'île du koala !", 4.5)
  else
    local h = houseById("boat"); place = h; place.up = false; exitLock = true
    player.x, player.y = unstickInside(h, false, 690, 580); player.dir = "up"; scene = "inside"
    local z = insideZoom(h); cam.zoom = z; centerCamInside(h, z)
    saveGame(); say("Nous voilà rentrés à l'île du Cygne !", 3.5)
  end
end
function DATA.kobUpdateVoyage(dt)
  local v = DATA.voyage; if not v then return end
  v.t = v.t + dt
  if v.t >= 6 then goTo(function() DATA.kobArrive(v.dest) end); DATA.voyage = { t = -99, dest = v.dest } end
end
function DATA.kobBuyTicket(o)
  if inv("ticket") > 0 then
    openDialog(o.d.who, { "Tu as déjà un ticket, ma petite.", "Donne-le à Zyno, le vieux pêcheur, au ponton." })
    return
  end
  DATA.askConfirm("Tu veux un ticket pour l'île Koala ?", function()
    if inv("flower") >= 2 and inv("coconut") >= 2 then
      S.inv.flower = inv("flower") - 2; S.inv.coconut = inv("coconut") - 2
      give("ticket"); saveGame(); tone(4); DATA.got("ticket")
      openDialog("Ticket pour l'île Koala", { "Donne-le à Zyno, le vieux pêcheur, au ponton." })
    else
      openDialog(o.d.who, { "Il te faut 2 fleurs et 2 noix de coco pour un ticket, ma petite.", "Reviens quand tu les as cueillies !" })
    end
  end, "A : Acheter un ticket", "B : Pas maintenant",
  { pays = { { k = "flower", n = 2, have = inv("flower") }, { k = "coconut", n = 2, have = inv("coconut") } } })
end
function DATA.talkMaima(o)
  local ch = { "Voir la boutique", "Discuter" }
  if isBalade() and DATA.sideFor("maima") then ch[#ch + 1] = "Un petit service ?" end
  if #DATA.dishOwned() > 0 then ch[#ch + 1] = "Offrir un plat" end
  ch[#ch + 1] = "Au revoir"
  openDialog(o.d.who, { "Tu veux un ticket pour l'île Koala ? Il coûte 2 fleurs et 2 noix de coco." }, nil, ch, function(i)
    if ch[i] == "Voir la boutique" then DATA.JO.etal()
    elseif ch[i] == "Discuter" then openDialog(o.d.who, chatterOf("maima"), function() DATA.talkMaima(o) end)
    elseif ch[i] == "Un petit service ?" then DATA.sideBaladeTalk(o, nil, function() DATA.talkMaima(o) end)
    elseif ch[i] == "Offrir un plat" then DATA.dishOffer(o, function() DATA.talkMaima(o) end) end
  end)
end
function DATA.kobVoyGo(o)
  if DATA.clock >= 420 + 1 / 12 * 380 then   -- Bebelita 2026-12-28 : plus de depart apres 20h, le billet reste dans le sac
    openDialog(o.d.who, { inv("ticket") > 0 and "Il est tard, Myah. Reviens demain matin ! Garde bien ton billet." or "Il est tard, Myah. Reviens demain matin !" }); return
  end
  if inv("ticket") > 0 then
    S.inv.ticket = inv("ticket") - 1; saveGame(); tone(4)
    openDialog(o.d.who, { "Zyno prend ton ticket. En route pour l'île Koala !" },
      function() DATA.kobStartVoyage("kobhak") end)
  else
    openDialog(o.d.who, { "Tu n'as pas de ticket, Myah.",
      "Tu peux en acheter un au Comptoir de Maïmaï : il coûte 2 fleurs et 2 noix de coco." })
  end
end
function DATA.talkZyno(o, quete)   -- quete : il a encore quelque chose a raconter (mode Histoire)
  local ch = {}
  if not place then ch[1] = "Monter sur le bateau" end
  if DATA.kobOpen() then ch[#ch + 1] = "Voyager" end
  ch[#ch + 1] = "Discuter"
  if quete then
    ch[#ch + 1] = "Au revoir"
    openDialog(o.d.who, { "Bonjour Myah ! Que veux-tu faire ?" }, nil, ch, function(i)
      if ch[i] == "Monter sur le bateau" then DATA.monterBateau() elseif ch[i] == "Voyager" then DATA.kobVoyGo(o) elseif ch[i] == "Discuter" then quete() end
    end)
    return
  end
  if isBalade() and DATA.sideFor("pecheur") then ch[#ch + 1] = "Un petit service ?" end
  if #DATA.dishOwned() > 0 then ch[#ch + 1] = "Offrir un plat" end
  ch[#ch + 1] = "Au revoir"
  openDialog(o.d.who, { "Bonjour Myah ! Que veux-tu faire ?" }, nil, ch, function(i)
    if ch[i] == "Monter sur le bateau" then DATA.monterBateau()
    elseif ch[i] == "Voyager" then DATA.kobVoyGo(o)
    elseif ch[i] == "Discuter" then openDialog(o.d.who, chatterOf("pecheur"), function() DATA.talkZyno(o) end)
    elseif ch[i] == "Un petit service ?" then DATA.sideBaladeTalk(o, nil, function() DATA.talkZyno(o) end)
    elseif ch[i] == "Offrir un plat" then DATA.dishOffer(o, function() DATA.talkZyno(o) end) end
  end)
end
local talkTo
function talkTo(o, noAloe, noBr, noZy)
  local n = o.d
  if o.wp and n.k:sub(1, 4) == "kob_" then DATA.KO.talk(o); return end
  if not noAloe and not DATA.party and DATA.KO.aloe(o, function() talkTo(o, true) end) then return end
  local function chat()
    local lines
    if CHAT.CHAT[n.k] then lines = chatterOf(n.k)
    elseif n.lines then S.talk[n.k] = ((S.talk[n.k] or 0) % #n.lines) + 1; lines = { n.lines[S.talk[n.k]] }
    else lines = { "Bonjour Myah !" } end
    openDialog(n.who, lines)
  end
  if not noBr and DATA.BR.offer(n.k, function() talkTo(o, true, true) end) then return end
  if DATA.party then chat(); return end   -- fete : on discute, aucune quete/demande/defi propose
  if n.k == "maima" and DATA.kobOpen() then DATA.talkMaima(o); return end
  if n.k == "pecheur" and not noZy then
    if DATA.kobOpen() and (isBalade() or S.quest.toto == "done") then DATA.talkZyno(o) else DATA.talkZyno(o, function() talkTo(o, true, true, true) end) end
    return
  end
  -- Balade : marchands en menu libre, le petit service est un choix parmi
  -- d'autres, jamais impose avant la boutique. Histoire inchangee.
  if n.k == "kykah" then if not isBalade() and DATA.sideTalk(o, function() talkKykah(o) end) then return end; talkKykah(o); return end
  if n.k == "kahn" then if not isBalade() and DATA.sideTalk(o, function() DATA.talkKahn(o) end) then return end; DATA.talkKahn(o); return end
  if isBalade() and not n.id then
    -- Habitants sans coup de main principal : discuter, petit service,
    -- defi (Lila/Romi) ou plat, au choix, sans ordre ni obligation.
    local ch = { "Discuter" }
    if DATA.sideFor(n.k) then ch[#ch + 1] = "Un petit service ?" end
    if DATA.CHAL_CATALOG[n.k] then ch[#ch + 1] = "Un défi ?" end
    if n.k ~= "kito" and #DATA.dishOwned() > 0 then ch[#ch + 1] = "Offrir un plat" end
    if #ch > 1 then
      ch[#ch + 1] = "Au revoir"
      openDialog(n.who, { "Bonjour Myah ! Que veux-tu faire ?" }, nil, ch, function(i)
        if ch[i] == "Discuter" then chat()
        elseif ch[i] == "Un petit service ?" then DATA.sideBaladeTalk(o, nil, function() talkTo(o) end)
        elseif ch[i] == "Un défi ?" then if not DATA.chalTalk(o) then chat() end
        elseif ch[i] == "Offrir un plat" then DATA.dishOffer(o, function() talkTo(o) end) end
      end)
      return
    end
  end
  if not isBalade() and (not n.id or S.quest[n.id] == "done") and DATA.sideTalk(o) then return end
  if not isBalade() and DATA.chalTalk(o) then return end   -- Histoire : defis de Lila et Romi, comme le web
  player.dir = (math.abs(o.x - player.x) > math.abs(o.y - player.y)) and (o.x > player.x and "right" or "left") or (o.y > player.y and "down" or "up")
  if n.id and isBalade() then   -- Balade : aide facultative, dans n'importe quel ordre, jamais imposee
    local st, q = S.quest[n.id], BALADE.texts[n.id]
    local hasSide = DATA.sideFor(n.k) ~= nil
    if st == "done" then
      if not S.opened[n.id] then
        if hasSide then
          openDialog(n.who, { "Un petit coffre scintille pour toi, Myah ! Cherche-le !" }, nil,
            { "D'accord", "Un autre petit service ?" }, function(i)
              if i == 2 then DATA.sideBaladeTalk(o, nil, function() talkTo(o) end) end
            end)
        else openDialog(n.who, { "Un petit coffre scintille pour toi, Myah ! Cherche-le !" }) end
        return
      end
      local ch = { "Discuter" }
      if hasSide then ch[#ch + 1] = "Un petit service ?" end
      if #DATA.dishOwned() > 0 then ch[#ch + 1] = "Offrir un plat" end
      if #ch > 1 then
        ch[#ch + 1] = "Au revoir"
        openDialog(n.who, { "Bonjour Myah ! Que veux-tu faire ?" }, nil, ch, function(i)
          if ch[i] == "Discuter" then chat()
          elseif ch[i] == "Un petit service ?" then DATA.sideBaladeTalk(o, nil, function() talkTo(o) end)
          elseif ch[i] == "Offrir un plat" then DATA.dishOffer(o, function() talkTo(o) end) end
        end)
        return
      end
      chat(); return
    end
    if not st then
      local ch = { "Oui, je t'aide !" }
      if hasSide then ch[#ch + 1] = "Un autre petit service ?" end
      ch[#ch + 1] = "Pas maintenant"
      openDialog(n.who, q.start, nil, ch, function(i)
        if ch[i] == "Oui, je t'aide !" then S.quest[n.id] = "active"; saveGame(); say("C'est noté dans ton bloc-notes (R2). Quand tu veux !", 4)
        elseif ch[i] == "Un autre petit service ?" then DATA.sideBaladeTalk(o, nil, function() talkTo(o) end)
        else say("D'accord, reviens quand tu veux !", 3) end
      end)
    elseif hasNeed(needOf(n)) then
      -- Myah a tout : elle choisit de donner, ou pas. Aucune obligation.
      openDialog(n.who, { "Tu as déjà tout ! (" .. needText(needOf(n)) .. ")", "Seulement si tu veux." }, nil,
        { "Donner", "Pas maintenant" }, function(i)
          if i == 1 then
            for k, c in pairs(needOf(n)) do S.inv[k] = inv(k) - c end
            S.quest[n.id] = "done"; saveGame()
            openDialog(n.who, q.done, function() say("Va chercher le petit coffre qui scintille !", 4) end)
          else say("D'accord, quand tu veux !", 3) end
        end)
    else
      local l = {}
      for _, x in ipairs(q.remind) do l[#l + 1] = x end
      l[#l + 1] = "Quand tu veux, rien ne presse. Il me faut : " .. needText(needOf(n))
      local ch = { "C'est noté" }
      if hasSide then ch[#ch + 1] = "Un autre petit service ?" end
      ch[#ch + 1] = "Laisser tomber"
      openDialog(n.who, l, nil, ch, function(i)
        if ch[i] == "Un autre petit service ?" then DATA.sideBaladeTalk(o, nil, function() talkTo(o) end)
        elseif ch[i] == "Laisser tomber" then S.quest[n.id] = nil; saveGame(); say("D'accord, aucun souci !", 3) end
      end)
    end
  elseif n.id then
    local st = S.quest[n.id]
    if st == "done" then
      if not S.opened[n.id] then openDialog(n.who, { "Ta plume t'attend dans le coffre, Myah ! Cherche ce qui scintille." }); return end
      if DATA.dishTalk(o, function() openDialog(n.who, chatterOf(n.k)) end) then return end
      openDialog(n.who, chatterOf(n.k)); return
    end
    if n.id ~= currentQuest() then
      openDialog(n.who, { "Je t'attends plus tard, Myah.", "Finis d'abord ta mission en cours." }); return
    end
    if not st then
      S.quest[n.id] = "active"
      local q = QUEST_SHORT[n.id]
      openDialog(n.who, (q and q.start) or n.start, function() say("Nouvelle mission ! R2 : bloc-notes", 4) end)
    elseif hasNeed(n.need or {}) then
      for k, c in pairs(n.need or {}) do S.inv[k] = inv(k) - c end
      S.quest[n.id] = "done"
      openDialog(n.who, n.done, function() saveGame(); say("Va chercher la plume dans le coffre !", 4) end)
    else
      local l = {}
      local q = QUEST_SHORT[n.id]
      for _, x in ipairs((q and q.remind) or n.remind or {}) do l[#l + 1] = x end
      l[#l + 1] = "Il me faut : " .. needText(n.need or {})
      openDialog(n.who, l)
    end
  else
    if not DATA.dishTalk(o, chat) then chat() end
  end
end

-- ======================= entrées =======================
local function axis(name)
  if not pad or not pad:isGamepad() then return 0 end
  local v = pad:getGamepadAxis(name); if math.abs(v) < 0.2 then return 0 end; return v
end
local padUsed = false
local function down(btn, key)
  if pad and pad:isGamepad() and pad:isGamepadDown(btn) then return true end
  if padUsed then return false end
  return key and love.keyboard.isDown(key) or false
end
local function moveInput()
  local dx, dy = axis("leftx"), axis("lefty")
  if down("dpleft", "left") then dx = -1 end; if down("dpright", "right") then dx = 1 end
  if down("dpup", "up") then dy = -1 end; if down("dpdown", "down") then dy = 1 end
  return dx, dy
end
local function holdA() return down("a", "space") end

-- ======================= pêche et crabe (comme en ligne : on tient A quand il se fatigue, on lâche quand il tire) =======================
local fishG
local FISH_KINDS = { "fishA0", "fishA1", "fishA2", "fishA3", "fish4", "fish5", "fish6", "fishrb" }
DATA.isWater = isWater
local function nearWater(x, y)
  local best, bd = nil, 46
  for dy = -40, 40, 4 do for dx = -40, 40, 4 do
    if isWater(x + dx, y + dy) then local d = dist(0, 0, dx, dy); if d < bd then bd, best = d, { x + dx, y + dy } end end
  end end
  return best
end
local function startFishing(w)
  -- comme le web : l'appât part un peu plus loin dans l'eau
  local dx, dy = w[1] - player.x, w[2] - player.y
  local d = math.max(1, math.sqrt(dx * dx + dy * dy))
  local bx, by = w[1], w[2]
  if isWater(bx + dx / d * 14, by + dy / d * 14) then bx, by = bx + dx / d * 14, by + dy / d * 14 end
  fishG = { kind = "fish", phase = "cast", t = 0, bx = bx, by = by, k = FISH_KINDS[math.random(#FISH_KINDS)], wait = 6 }
  -- le poisson le plus proche de l'appât vient vers nous (web : rayon 190)
  local best, bd = nil, 190
  for _, f in ipairs(fishes) do local fd = dist(f.x, f.y, bx, by); if fd < bd then bd, best = fd, f end end
  if best then fishG.fx, fishG.fy, fishG.k = best.x, best.y, best.k
  else
    -- sinon un poisson arrive de plus loin dans l'eau, bien visible
    fishG.fx, fishG.fy = bx + dx / d * 72, by + dy / d * 72
    for a = 0, 15 do
      local X, Y = bx + math.cos(a * math.pi / 8) * 72, by + math.sin(a * math.pi / 8) * 72
      if isWater(X, Y) then fishG.fx, fishG.fy = X, Y; break end
    end
  end
  player.dir = (math.abs(bx - player.x) > math.abs(by - player.y)) and (bx > player.x and "right" or "left") or (by > player.y and "down" or "up")
end
startFight = function(kind, target)
  fishG = fishG or { kind = kind }
  fishG.kind = kind; fishG.target = target; fishG.phase = "fight"
  fishG.F = { T = 0.1, mode = "rest", mt = 1.1, prog = isBalade() and 0.45 or 0.30 }  -- mêmes réglages que le menu mobile (Balade/Histoire)
end
local function endFishing() fishG = nil; if scene == "fight" then scene = place and "inside" or "world" end end

-- ======================= Memory (cartes tropicales de Bebelita) =======================
local memG
-- 12 faces en un exemplaire sur sa planche, dupliquees en paires dans le jeu.
local MEM_IMG = { "coco", "ananas", "ukulele", "surf", "chapeau", "masque",
  "panier", "lunettes", "coquillage", "djembe", "flamant", "eventail" }
-- 3 niveaux : paires croissantes, un dos motif choisi par niveau
-- (facile monstera, moyen ananas, difficile losanges etoiles).
DATA.MEM_DECK = {
  { n = "La plage", d = "assets/memory/dos1.jpg" },
  { n = "La jungle", d = "assets/memory/dos_jungle.jpg", f = "assets/memory/jungle" },
  { n = "La forêt", d = "assets/memory/dos_foret.jpg", f = "assets/memory/foret" },
}
local MEM_LVL = {
  { n = "Facile", pairs = 6, cols = 4, dos = "dos1" },
  { n = "Moyen", pairs = 8, cols = 4, dos = "dos2" },
  { n = "Difficile", pairs = 12, cols = 6, dos = "dos3" },
}
-- Couleurs des joueuses (pastille + tour), robot doux : Lila, memoire imparfaite.
local MEM_COL = { { 0.62, 0.45, 0.85 }, { 0.95, 0.45, 0.6 }, { 0.3, 0.7, 0.75 } }
local MEM_ROB = {
  { n = "Elle débute", d = "Elle oublie souvent.", memo = 0.15, oublie = 0.45, utilise = 0.30 },
  { n = "Elle s'entraîne", d = "Elle se souvient parfois.", memo = 0.35, oublie = 0.25, utilise = 0.55 },
  { n = "Concentrée", d = "Bonne mémoire, jamais parfaite.", memo = 0.65, oublie = 0.10, utilise = 0.80 },
}
local function memEntries(g)
  local P = WAVE.PROF; P.ensure(); local items = {}
  for _, n in ipairs(P.list) do
    local pris = false
    for _, m in ipairs(g.names or {}) do if m == n then pris = true end end
    if not pris then items[#items + 1] = { t = n, tag = (P.me == n) and "(mon surnom)" or nil } end
  end
  if #P.list < 6 then items[#items + 1] = { t = "+ Nouveau surnom", plus = true } end
  if #items == 0 then items[1] = { t = "Joueuse " .. (#(g.names or {}) + 1) } end
  return items
end
local function memPickName(g, name)
  g.names[#g.names + 1] = name
  if #g.names < g.np then g.mode, g.sel = "pick", 1 else g.mode, g.sel = "deck", g.deck or 1 end
end
local function memFlip(g, i)
  -- Jamais plus de 2 cartes retournees, jamais pendant l'attente de
  -- retournement : une paire n'est validee que si les 2 faces sont
  -- strictement identiques (meme numero de face, positions differentes).
  if g.wait > 0 or #g.open >= 2 then return end
  if g.found[i] or g.open[1] == i or g.open[2] == i then return end
  g.sel = i; g.open[#g.open + 1] = i; tone(1)
  if g.robotLvl and math.random() < MEM_ROB[g.robotLvl].memo then g.seen[i] = g.cards[i] end
  if #g.open < 2 then return end
  g.moves = g.moves + 1
  if g.cards[g.open[1]] == g.cards[g.open[2]] then
    g.found[g.open[1]], g.found[g.open[2]] = true, true
    g.seen[g.open[1]], g.seen[g.open[2]] = nil, nil
    g.open = {}; g.pairs = g.pairs + 1
    g.players[g.turn].score = g.players[g.turn].score + 1; tone(3)
    g.streak = (g.streak or 0) + 1
    if g.pairs == g.total then
      give("shell", 2); saveGame()
    elseif g.players[g.turn].robot and g.streak >= 2 then
      g.wait, g.pendingNext = 0.9, true   -- Lila laisse la main, en douceur
    elseif g.players[g.turn].robot then g.robotT = 0.9 end
  else
    g.streak = 0
    g.wait, g.pendingNext = 1.0, true
  end
end
local function memRobotFlip(g)
  local R = MEM_ROB[g.robotLvl]
  if #g.open == 0 then
    for i in pairs(g.seen) do if math.random() < R.oublie then g.seen[i] = nil end end
  end
  local function hasard()
    local libres, inconnues = {}, {}
    for i = 1, #g.cards do
      if not g.found[i] and g.open[1] ~= i then
        libres[#libres + 1] = i
        if not g.seen[i] then inconnues[#inconnues + 1] = i end
      end
    end
    local t = (#inconnues > 0 and math.random() < 0.85) and inconnues or libres
    return t[math.random(#t)]
  end
  if #g.open == 1 then
    local mate
    for i, c in pairs(g.seen) do if i ~= g.open[1] and not g.found[i] and c == g.cards[g.open[1]] then mate = i end end
    if mate and math.random() < R.utilise then memFlip(g, mate) else memFlip(g, hasard()) end
    return
  end
  local paires, parCarte = {}, {}
  for i, c in pairs(g.seen) do
    if not g.found[i] then
      if parCarte[c] then paires[#paires + 1] = parCarte[c] else parCarte[c] = i end
    end
  end
  if #paires > 0 and math.random() < R.utilise then memFlip(g, paires[math.random(#paires)])
  else memFlip(g, hasard()) end
end
startMemory = function(lvl)
  if not lvl then
    memG = { mode = "who", sel = 1, pairs = 0, total = 0, cards = {}, open = {}, found = {}, wait = 0, moves = 0, names = {} }
    scene = "memory"; return
  end
  local old = memG or {}
  local L = MEM_LVL[lvl]
  local pick = {}
  for i = 1, 12 do pick[i] = i end
  for i = 12, 2, -1 do local j = math.random(i); pick[i], pick[j] = pick[j], pick[i] end
  local cards = {}
  for i = 1, L.pairs do cards[#cards + 1] = pick[i]; cards[#cards + 1] = pick[i] end
  for _ = 1, 400 do   -- on remelange tant que deux cartes pareilles se touchent (cote a cote ou l'une sous l'autre)
    for i = #cards, 2, -1 do local j = math.random(i); cards[i], cards[j] = cards[j], cards[i] end
    local colle = false
    for i = 1, #cards do if i % L.cols ~= 0 and cards[i] == cards[i + 1] or cards[i + L.cols] == cards[i] then colle = true; break end end
    if not colle then break end
  end
  local names = old.names and #old.names > 0 and old.names or { "Myah" }
  local players = {}
  for i, n in ipairs(names) do
    players[i] = { name = n, score = 0, col = MEM_COL[i], robot = old.robotLvl ~= nil and i == 2 }
  end
  memG = { mode = "play", lvl = lvl, cols = L.cols, total = L.pairs, dos = L.dos,
    cards = cards, open = {}, found = {}, sel = 1, wait = 0, pairs = 0, moves = 0,
    names = names, deck = old.deck or 1, np = old.np, robotLvl = old.robotLvl, players = players, turn = 1,
    seen = {}, robotT = 0.9 }
  scene = "memory"
end

-- ======================= les coquillages chantants (Kykah joue, tu répètes) =======================
local rytG
local RYT_COL = { { .88, .3, .3 }, { .95, .8, .25 }, { .35, .75, .4 }, { .35, .55, .9 } }   -- A rouge B jaune Y vert X bleu
local RYT_KEY = { a = 1, b = 2, y = 3, x = 4 }
startRythme = function()
  rytG = { seq = { math.random(4) }, i = 0, mode = "show", t = -0.8, lit = 0, litT = 0 }
  scene = "rythme"
end

-- ======================= Piano des koalas =======================
local pianoG
local SONGS = { { f = "berceuse", n = "Berceuse de l'eucalyptus" }, { f = "danse", n = "La danse des koalas" }, { f = "lucioles", n = "Fête sous les lucioles" } }
local LANE_KEY = { a = 1, b = 2, y = 3, x = 4 }
local LANE_COL = { { .88, .3, .3 }, { .95, .8, .25 }, { .35, .75, .4 }, { .35, .55, .9 } }
local function loadChart(f)
  local ok, txt = pcall(love.filesystem.read, "assets/music/" .. f .. ".json")
  local notes = {}
  if not ok or not txt then return notes end
  for body in txt:gmatch("%[([%d%.,%-]+)%]") do
    local t, l, d = body:match("^([%d%.]+),(%d+),?([%d%.]*)$")
    if t then notes[#notes + 1] = { t = tonumber(t), l = tonumber(l) + 1, d = tonumber(d) or 0, hit = false, miss = false, hold = false } end
  end
  return notes
end
startPiano = function(i)
  local s = SONGS[i]
  local ok, src = pcall(love.audio.newSource, "assets/music/" .. s.f .. ".mp3", "stream")
  pianoG = { song = s, notes = loadChart(s.f), src = ok and src or nil, t = -2, score = 0, combo = 0, fx = {}, flash = { 0, 0, 0, 0 }, held = {}, done = false }
  pianoG.total = #pianoG.notes
  scene = "piano"
end
local function pianoHit(lane)
  local g = pianoG; if not g or g.done then return end
  g.flash[lane] = 0.15
  local best, bd = nil, 0.25
  for _, n in ipairs(g.notes) do
    if n.l == lane and not n.hit and not n.miss then
      local d = math.abs(n.t - g.t)
      if d < bd then best, bd = n, d end
    end
  end
  if best then
    best.hit = true
    local p = bd < 0.09
    g.score = g.score + (p and 100 or 50); g.combo = g.combo + 1
    if best.d > 0 then best.hold = true; g.held[lane] = best end
    g.fx[#g.fx + 1] = { l = lane, a = 1, txt = p and "Parfait !" or "Bien !" }
  end
end

-- ======================= entrer / sortir des maisons =======================
local doorLock = nil
local exitLock = false
local confirm = nil
local function askConfirm(title, yesFn, yesLabel, noLabel, pay, noFn)
  confirm = { title = title, yes = yesFn, no = noFn, back = scene, yesLabel = yesLabel, noLabel = noLabel, pay = pay }
  scene = "confirm"
end
DATA.askConfirm = askConfirm
local function snapInside(h, x, y)
  for k = 0, 400, 5 do if insidePoly(h.floor, x, y - k) then return x, y - k end end
  return x, y
end
DATA.keeperIn = function(id)
  local w = ({ epicerie = { "kykah", 610, 468 }, poissonnerie = { "kahn", 925, 672 }, museum = { "juliana", 392, 668 }, hall = { "maima", 610, 690 }, care = { "soigneuse", 420, 820 } })[id]
  if not w or DATA.party then return end
  for _, o in ipairs(DATA.npcList()) do
    if o.d.k == w[1] and o.house ~= id then
      o.house, o.x, o.y, o.up, o.ponton, o.pendingIn, o.eveRoute, o.route, o.clearing, o.moving, o.row = id, w[2], w[3], nil, nil, nil, nil, nil, nil, false, 0
      o.inSet, o.wait = nil, 5
    end
  end
end
local function enterHouse(h)
  goTo(function()
    DATA.keeperIn(h.id)
    place = h; place.up = false; exitLock = true   -- jamais de sortie proposee des l'arrivee
    if h.entry then player.x, player.y = unstickInside(h, false, h.entry[1], h.entry[2]); player.dir = "down"
    else player.x, player.y = snapInside(h, h.sexit[1], h.sexit[2] - 50); player.x, player.y = unstickInside(h, false, player.x, player.y); player.dir = "up" end
    scene = "inside"
    local z = insideZoom(h); cam.zoom = z
    centerCamInside(h, z)
  end)
end
local function leaveHouse()
  local h = place
  if h.kob then DATA.KO.leave(h); return end
  goTo(function()
    doorLock = h.id; player.x, player.y = unstickWorld(h.exit[1], h.exit[2] + 4); player.dir = "down"
    place.up = nil; place = nil; scene = "world"; cam.zoom = WORLD_ZOOM
    cam.x, cam.y = math.max(0, math.min(WORLD_W - W / WORLD_ZOOM, player.x - W / (2 * WORLD_ZOOM))), math.max(0, math.min(WORLD_H - H / WORLD_ZOOM, player.y - 20 - H / (2 * WORLD_ZOOM)))
  end)
end
DATA.enterCabin = function()   -- par l'ecoutille du pont, arrivee web (590,520), pres de l'echelle de la cale
  local h = houseById("cabin"); if not h then return end
  goTo(function()
    place = h; place.up = false; exitLock = true
    player.x, player.y = unstickInside(h, false, 590, 520); player.dir = "down"; scene = "inside"
    local z = insideZoom(h); cam.zoom = z; centerCamInside(h, z)
  end)
end
DATA.leaveCabin = function()   -- retour sur le pont, point web (790,520), sans repasser par l'ile
  local h = houseById("boat"); if not h then leaveHouse(); return end
  goTo(function()
    place = h; place.up = false; exitLock = true
    player.x, player.y = unstickInside(h, false, 790, 520); player.dir = "up"; scene = "inside"
    local z = insideZoom(h); cam.zoom = z; centerCamInside(h, z)
  end)
end

-- Bebelita : bouton « Sauvetage » du menu START, comme la bouée du web.
-- Dedans comme dehors, Myah est remise sur un chemin libre proche, sans perte.
DATA.rescue = function()
  player.act, player.moving = nil, nil, false
  if place then
    rescueInside(place, place.up, true)
    exitLock = true   -- pas de proposition de sortie immédiate après le sauvetage
  else
    local ox, oy, found = player.x, player.y, false
    local r0 = walkable(ox, oy) and 24 or 0
    for pass = 1, 3 do
      for r = r0, 360, 8 do
        for a = 0, 15 do
          local X = ox + math.cos(a * math.pi / 8) * r
          local Y = oy + math.sin(a * math.pi / 8) * r
          local clear = walkable(X, Y)
          if clear and pass == 1 then
            clear = walkable(X - 10, Y) and walkable(X + 10, Y) and walkable(X, Y - 10) and walkable(X, Y + 10)
          end
          if clear and pass < 3 then
            -- jamais déposer Myah devant une porte ou la jardinière :
            -- sinon le jeu proposerait d'entrer juste après le sauvetage
            if dist(X, Y, 241, 156) < 30 then clear = false end
            for _, h in ipairs(DATA.houses) do
              if not h.sub and (dist(X, Y, h.door[1], h.door[2]) < 30 or dist(X, Y, h.exit[1], h.exit[2]) < 30) then clear = false; break end
            end
          end
          if clear then
            for _, o in ipairs(npcs) do if not o.house and dist(o.x, o.y, X, Y) < 14 then clear = false; break end end
          end
          if clear then player.x, player.y, found = X, Y, true; break end
        end
        if found then break end
      end
      if found then break end
    end
    if not found then player.x, player.y = unstickWorld(ox, oy) end
  end
  player.dir = "down"
  if S then saveGame() end
  say("Sauvetage ! Myah est remise sur un chemin libre.", 3.5)
  return true
end

-- ======================= action (bouton A) =======================
local function nearestNpc(maxd)
  local best, bd = nil, maxd
  for _, o in ipairs(npcs) do
    if not o.abed and o.house == (place and place.id or nil) and not (place and place.up) then
      local d = dist(o.x, o.y, player.x, player.y)
      if d < bd then best, bd = o, d end
    end
  end
  local ko = DATA.KO.near(bd)   -- habitants de l'ile Koala
  return ko or best
end
local function startAct(kind, dur, onHit, hitAt)
  player.act = { kind = kind, t = 0, dur = dur, onHit = onHit, hitAt = hitAt or dur * 0.5 }
end

-- Bloc isolé (limite Lua : 200 variables locales dans le chunk principal).
WAVE = { naturePage = 1, natureBack = "world", journalPage = 1 }
do
-- tenues au miroir de la salle de bain, comme la version web
local OUTFITS = {
  { n = "Salopette lilas", sn = "Lilas", c = nil, dc = { 0.78, 0.66, 0.95 } },
  { n = "Salopette rose", sn = "Rose", c = { 0.98, 0.62, 0.78 } },
  { n = "Salopette bleu ciel", sn = "Bleu ciel", c = { 0.55, 0.78, 0.98 } },
  { n = "Salopette menthe", sn = "Menthe", c = { 0.55, 0.92, 0.72 } },
  { n = "Salopette soleil", sn = "Soleil", c = { 0.99, 0.85, 0.4 } },
  { n = "Salopette corail", sn = "Corail", c = { 0.99, 0.58, 0.45 } },
  -- Bebelita : plus de choix, pastels et vives (palettes des jeux pour
  -- enfants du web) et salopettes a paillettes (g = true).
  { n = "Salopette", c = { 0.973, 0.733, 0.816 } },
  { n = "Salopette", c = { 0.733, 0.871, 0.984 } },
  { n = "Salopette", c = { 0.784, 0.902, 0.788 } },
  { n = "Salopette", c = { 1.000, 0.976, 0.769 } },
  { n = "Salopette", c = { 0.882, 0.745, 0.906 } },
  { n = "Salopette", c = { 1.000, 0.878, 0.698 } },
  { n = "Salopette", c = { 0.898, 0.224, 0.208 } },
  { n = "Salopette", c = { 0.118, 0.533, 0.898 } },
  { n = "Salopette", c = { 0.263, 0.627, 0.278 } },
  { n = "Salopette", c = { 0.992, 0.847, 0.208 } },
  { n = "Salopette", c = { 0.557, 0.141, 0.667 } },
  { n = "Salopette", c = { 1.000, 0.000, 0.431 } },
  { n = "Salopette", c = { 0.831, 0.635, 0.227 }, g = true },
  { n = "Salopette", c = { 1.000, 0.365, 0.561 }, g = true },
  { n = "Salopette", c = { 0.000, 0.706, 0.847 }, g = true },
  { n = "Salopette", c = { 0.514, 0.220, 0.925 }, g = true },
}
-- ======================= miroir : jeu beauté et vestiaire, séparés =======================
-- Bebelita : le mini-jeu beauté est sur le miroir (coiffures et tout, comme
-- le web beauty.js) ; la salopette, c'est le vestiaire, avec accessoires et
-- bottes. Vraies images du web uniquement, aucune invention.
local BCOLS = {
  { n = "Rose", c = { 0.98, 0.62, 0.78 } }, { n = "Rouge", c = { 0.92, 0.35, 0.35 } },
  { n = "Orange", c = { 0.98, 0.62, 0.3 } }, { n = "Soleil", c = { 0.99, 0.85, 0.4 } },
  { n = "Menthe", c = { 0.55, 0.92, 0.72 } }, { n = "Vert", c = { 0.4, 0.75, 0.45 } },
  { n = "Ciel", c = { 0.55, 0.78, 0.98 } }, { n = "Lilas", c = { 0.78, 0.66, 0.95 } },
  { n = "Marron", c = { 0.62, 0.45, 0.32 } }, { n = "Noir", c = { 0.15, 0.13, 0.15 } },
  { n = "Blanc", c = { 1, 1, 1 } }, { n = "Doré", c = { 0.85, 0.65, 0.25 } },
  -- Bebelita : plus de choix de couleurs. Palettes du jeu web
  -- (beauty.js PAL pastels/vives et PAL2 vestiaire), puis les
  -- paillettes du web (g = true, texture glitter.png).
  { n = "", c = { 1.000, 0.541, 0.000 } },   { n = "", c = { 0.118, 0.388, 0.839 } },
  { n = "", c = { 0.098, 0.827, 0.902 } },   { n = "", c = { 0.965, 0.647, 0.753 } },
  { n = "", c = { 0.957, 0.561, 0.694 } },   { n = "", c = { 0.898, 0.451, 0.451 } },
  { n = "", c = { 1.000, 0.702, 0.541 } },   { n = "", c = { 1.000, 0.824, 0.498 } },
  { n = "", c = { 1.000, 0.941, 0.541 } },   { n = "", c = { 0.773, 0.882, 0.647 } },
  { n = "", c = { 0.502, 0.796, 0.769 } },   { n = "", c = { 0.506, 0.831, 0.980 } },
  { n = "", c = { 0.565, 0.643, 0.973 } },   { n = "", c = { 0.702, 0.616, 0.859 } },
  { n = "", c = { 0.808, 0.576, 0.847 } },   { n = "", c = { 0.741, 0.741, 0.741 } },
  { n = "", c = { 0.553, 0.431, 0.388 } },   { n = "", c = { 0.243, 0.153, 0.137 } },
  { n = "", c = { 0.129, 0.129, 0.129 } },
  { n = "", c = { 0.988, 0.894, 0.925 } },   { n = "", c = { 0.973, 0.733, 0.816 } },
  { n = "", c = { 0.882, 0.745, 0.906 } },   { n = "", c = { 0.820, 0.769, 0.914 } },
  { n = "", c = { 0.773, 0.792, 0.914 } },   { n = "", c = { 0.733, 0.871, 0.984 } },
  { n = "", c = { 0.698, 0.922, 0.949 } },   { n = "", c = { 0.784, 0.902, 0.788 } },
  { n = "", c = { 0.941, 0.957, 0.765 } },   { n = "", c = { 1.000, 0.976, 0.769 } },
  { n = "", c = { 1.000, 0.878, 0.698 } },   { n = "", c = { 0.847, 0.106, 0.376 } },
  { n = "", c = { 0.557, 0.141, 0.667 } },   { n = "", c = { 0.224, 0.286, 0.671 } },
  { n = "", c = { 0.118, 0.533, 0.898 } },   { n = "", c = { 0.247, 0.435, 0.710 } },
  { n = "", c = { 0.102, 0.137, 0.494 } },   { n = "", c = { 0.000, 0.537, 0.482 } },
  { n = "", c = { 0.263, 0.627, 0.278 } },   { n = "", c = { 0.992, 0.847, 0.208 } },
  { n = "", c = { 0.984, 0.549, 0.000 } },   { n = "", c = { 0.427, 0.298, 0.255 } },
  { n = "", c = { 0.620, 0.620, 0.620 } },
  { n = "", c = { 1.000, 0.000, 0.431 } },   { n = "", c = { 0.024, 0.839, 0.627 } },
  { n = "", c = { 0.000, 0.706, 0.847 } },   { n = "", c = { 0.514, 0.220, 0.925 } },
  { n = "", c = { 0.541, 0.788, 0.149 } },   { n = "", c = { 1.000, 0.745, 0.043 } },
  { n = "", c = { 0.831, 0.635, 0.227 }, g = true },   { n = "", c = { 1.000, 0.365, 0.561 }, g = true },
  { n = "", c = { 0.710, 0.090, 0.620 }, g = true },   { n = "", c = { 0.098, 0.827, 0.902 }, g = true },
  { n = "", c = { 0.788, 0.788, 0.776 }, g = true },   { n = "", c = { 0.902, 0.224, 0.275 }, g = true },
}
local function vestState()
  if type(S.vestiaire) ~= "table" then S.vestiaire = { tenue = 0, col = 0, motif = 0, shoe = 0, acc = 0, accIdx = 0 } end
  return S.vestiaire
end
local function beautyState()
  if type(S.beauty) ~= "table" then S.beauty = { hair = 5, hairCol = 0, fard = 0, joues = 0, gloss = 0, glass = -1, clip = -1, neck = -1, ear = -1 } end
  return S.beauty
end
DATA.vestState, DATA.beautyState = vestState, beautyState

-- Paillettes du jeu web (assets/beauty/glitter.png, texture exacte du
-- web, 256 px) : comme beauty.js, une fine texture repetee (glitterTile)
-- teintee dans la couleur choisie, plus une couche blanche qui scintille
-- en douceur, le tout decoupe dans la zone teintee. Bebelita trouvait les
-- gros eclats bizarres : fini les tampons de texture entiere et les gros
-- ronds blancs, on rend le grain fin du web.
DATA._glitPts = {}
local function glitterImg()
  local gim = img("assets/beauty/glitter.png")
  if gim and gim.setWrap then gim:setWrap("repeat", "repeat") end
  return gim
end
-- tuile de paillettes repetee sur (x, y, w, h), grain fin comme le web :
-- la tuile fait environ 2/3 de la largeur de la zone (256 sur le canevas
-- web de 390), bornee pour rester fine sur les grandes surfaces.
local function glitterTile(x, y, w, h, col, alpha, ox, oy)
  local gim = glitterImg(); if not gim then return end
  local tile = math.max(56, math.min(150, w * 0.66))
  local qw, qh = (w + tile) / tile * 256, (h + tile) / tile * 256
  DATA._glitQuad = DATA._glitQuad or {}
  local key = math.floor(qw / 16) .. "x" .. math.floor(qh / 16)
  local quad = DATA._glitQuad[key]
  if not quad then
    local ok, q = pcall(love.graphics.newQuad, 0, 0, qw, qh, 256, 256)
    if not ok then return end
    quad = q; DATA._glitQuad[key] = quad
  end
  if quad.setViewport then quad:setViewport(ox or 0, oy or 0, qw, qh) end
  love.graphics.setBlendMode("add")
  if col then love.graphics.setColor(math.min(1, col[1] + 0.35), math.min(1, col[2] + 0.35), math.min(1, col[3] + 0.35), alpha)
  else love.graphics.setColor(1, 1, 1, alpha) end
  love.graphics.draw(gim, quad, x - tile / 2, y - tile / 2, 0, tile / 256, tile / 256)
  love.graphics.setBlendMode("alpha"); love.graphics.setColor(1, 1, 1)
end
-- scintillement doux du web : couche blanche decalee par pas, alpha qui respire
local function glitterTwinkle(x, y, w, h, col)
  local t = love.timer and love.timer.getTime() or 0
  local tw = t / 0.26
  glitterTile(x, y, w, h, col, 0.38)
  glitterTile(x, y, w, h, nil, 0.16 + 0.20 * math.abs(math.sin(tw)),
    (math.floor(tw) % 7) * 37, (math.floor(tw) % 5) * 53)
end
function DATA.glitterMask(path, x, y, w, h, col)
  local mask = img(path)
  if mask and love.graphics.stencil and love.graphics.setStencilTest then
    if DATA._glitShader == nil then
      local ok, sh = pcall(love.graphics.newShader,
        "vec4 effect(vec4 c, Image tex, vec2 tc, vec2 sc) { if (Texel(tex, tc).a < 0.08) discard; return vec4(1.0); }")
      DATA._glitShader = ok and sh or false
    end
    if DATA._glitShader then
      love.graphics.stencil(function()
        love.graphics.setShader(DATA._glitShader)
        love.graphics.setColor(1, 1, 1)
        love.graphics.draw(mask, x, y, 0, w / mask:getWidth(), h / mask:getHeight())
        love.graphics.setShader()
      end, "replace", 1)
      love.graphics.setStencilTest("greater", 0)
      glitterTwinkle(x, y, w, h, col)
      love.graphics.setStencilTest()
      love.graphics.setColor(1, 1, 1)
      return
    end
  end
  -- repli sans stencil : minuscules eclats seulement sur la zone teintee
  local pts = DATA._glitPts[path]
  if pts == nil then
    pts = {}
    if love.image and love.image.newImageData then
      local ok, data = pcall(love.image.newImageData, path)
      if ok and data and data.getDimensions then
        local iw, ih = data:getDimensions()
        local step = math.max(2, math.floor(math.max(iw, ih) / 160))
        local all = {}
        for py = 0, ih - 1, step do
          for px = 0, iw - 1, step do
            local _, _, _, a = data:getPixel(px, py)
            if a and a > 0.35 then all[#all + 1] = { px / iw, py / ih } end
          end
        end
        local stride = math.max(1, math.floor(#all / 220))
        for i = 1, #all, stride do
          pts[#pts + 1] = all[i]
          if #pts >= 220 then break end
        end
      end
    end
    DATA._glitPts[path] = pts
  end
  local t = love.timer and love.timer.getTime() or 0
  love.graphics.setBlendMode("add")
  for i, pt in ipairs(pts) do
    local tw = 0.35 + 0.65 * math.abs(math.sin(t * 2.4 + i * 1.7))
    love.graphics.setColor(1, 1, 1, 0.45 * tw)
    love.graphics.circle("fill", x + pt[1] * w, y + pt[2] * h, 1.1)
  end
  love.graphics.setBlendMode("alpha"); love.graphics.setColor(1, 1, 1)
end
-- pastille de couleur pailletee : la vraie texture, decoupee dans le rond
function DATA.glitterDots(x, y, r, col)
  if love.graphics.stencil and love.graphics.setStencilTest then
    love.graphics.stencil(function() love.graphics.circle("fill", x, y, r) end, "replace", 1)
    love.graphics.setStencilTest("greater", 0)
    glitterTwinkle(x - r, y - r, r * 2, r * 2, col)
    love.graphics.setStencilTest()
    love.graphics.setColor(1, 1, 1)
    return
  end
  local t = love.timer and love.timer.getTime() or 0
  love.graphics.setBlendMode("add")
  for i = 1, 9 do
    local a = i * 2.4; local d = r * (0.2 + 0.13 * (i % 4))
    local tw = 0.4 + 0.6 * math.abs(math.sin(t * 2.6 + i * 1.9))
    love.graphics.setColor(1, 1, 1, 0.6 * tw)
    love.graphics.circle("fill", x + math.cos(a) * d, y + math.sin(a) * d, 1)
  end
  love.graphics.setBlendMode("alpha"); love.graphics.setColor(1, 1, 1)
end
-- Pastilles ornees de Bebelita (assets/pastilles-or.png : ses 2 planches
-- pastels et vives detourees, fond vert retire, 16 pastilles dorees).
-- Chaque couleur choisit la pastille la plus proche ; un voile de la
-- couleur exacte au centre garde les nuances des grandes palettes, et
-- les paillettes restent la vraie texture du jeu web.
local ORN_COLS = {
  { 0.953, 0.878, 0.780 }, { 0.824, 0.663, 0.533 }, { 0.973, 0.776, 0.788 }, { 0.988, 0.831, 0.714 },
  { 0.988, 0.929, 0.655 }, { 0.796, 0.914, 0.776 }, { 0.753, 0.871, 0.925 }, { 0.890, 0.816, 0.902 },
  { 0.427, 0.243, 0.161 }, { 0.675, 0.337, 0.188 }, { 0.937, 0.369, 0.541 }, { 0.965, 0.557, 0.137 },
  { 0.969, 0.824, 0.286 }, { 0.161, 0.580, 0.353 }, { 0.353, 0.706, 0.882 }, { 0.541, 0.369, 0.694 },
}
-- Pastilles paillettes ornees de Bebelita (assets/pastilles-paillettes.png :
-- sa planche detouree, fond vert retire, 8 pastilles pailletees doree,
-- argentee, rose, lilas, turquoise, menthe, corail, bleue). Elles servent
-- aux couleurs a paillettes ; par-dessus, la vraie texture du jeu web
-- continue de scintiller en douceur (DATA.glitterDots).
local GLIT_COLS = {
  { 0.922, 0.816, 0.553 }, { 0.851, 0.851, 0.847 }, { 0.969, 0.847, 0.839 }, { 0.871, 0.800, 0.894 },
  { 0.737, 0.914, 0.882 }, { 0.820, 0.929, 0.827 }, { 0.976, 0.792, 0.718 }, { 0.784, 0.863, 0.918 },
}
function DATA.ornateSwatch(x, y, r, col, glitter)
  local im = glitter and img("assets/pastilles-paillettes.png") or img("assets/pastilles-or.png")
  if not im or not col then
    if col then love.graphics.setColor(col[1], col[2], col[3]) else love.graphics.setColor(1, 1, 1) end
    love.graphics.circle("fill", x, y, r)
    if glitter and col then DATA.glitterDots(x, y, r, col) end
    return
  end
  local cols = glitter and GLIT_COLS or ORN_COLS
  local best, bd = 1, 1e9
  for i, c in ipairs(cols) do
    local d = (col[1] - c[1]) ^ 2 * 0.30 + (col[2] - c[2]) ^ 2 * 0.59 + (col[3] - c[3]) ^ 2 * 0.11
    if d < bd then best, bd = i, d end
  end
  local cache = glitter and "_glitSwQuads" or "_ornQuads"
  DATA[cache] = DATA[cache] or {}
  local q = DATA[cache][best]
  if not q then
    q = love.graphics.newQuad(((best - 1) % 4) * 96, math.floor((best - 1) / 4) * 96, 96, 96, im:getWidth(), im:getHeight())
    DATA[cache][best] = q
  end
  local size = r * 2.46   -- le disque orne remplit la pastille, etoiles autour
  love.graphics.setColor(1, 1, 1)
  love.graphics.draw(im, q, x, y, 0, size / 96, size / 96, 48, 48)
  -- voile de la couleur exacte, pour distinguer les nuances proches ;
  -- plus leger sur les paillettes pour laisser voir la pastille de Bebelita
  love.graphics.setColor(col[1], col[2], col[3], glitter and 0.22 or 0.34)
  love.graphics.circle("fill", x, y, r * 0.66)
  love.graphics.setColor(1, 1, 1)
  if glitter then DATA.glitterDots(x, y, r * 0.78, col) end
end
-- Planches d'outils de Bebelita detourees (fond vert retire) :
-- assets/outils-coloriage.png et assets/outils-makeup.png, atlas 4x2.
function DATA.toolIcon(path, i, x, y, size)
  local im = img(path); if not im then return end
  DATA._toolQuads = DATA._toolQuads or {}
  DATA._toolQuads[path] = DATA._toolQuads[path] or {}
  local q = DATA._toolQuads[path][i]
  if not q then
    q = love.graphics.newQuad(((i - 1) % 4) * 128, math.floor((i - 1) / 4) * 128,
      128, 128, im:getWidth(), im:getHeight())
    DATA._toolQuads[path][i] = q
  end
  love.graphics.setColor(1, 1, 1)
  love.graphics.draw(im, q, x, y, 0, size / 128, size / 128, 64, 64)
end
-- Bebelita voyait des doublons dans les palettes : les palettes fusionnees
-- du web contenaient des couleurs identiques ou presque (meme teinte en
-- uni et en paillettes, nuances indiscernables en petite pastille).
-- On retire ces doublons de l'affichage et du defilement seulement : les
-- tableaux et les indices sauvegardes ne changent pas, donc une ancienne
-- partie garde exactement ses couleurs, meme si elle avait choisi un
-- doublon (il s'affiche toujours, le defilement repart de sa jumelle).
-- A teinte identique, on garde la version paillettes.
function DATA.uniqueColors(entries, outfit)
  DATA._uniqueCols = DATA._uniqueCols or {}
  local hit = DATA._uniqueCols[entries]
  if hit then return hit.list, hit.canon end
  local function colOf(e) return outfit and (e.dc or e.c) or e.c end
  local glitExact = {}
  for _, e in ipairs(entries) do
    local c = colOf(e)
    if e.g and c then glitExact[string.format("%.3f,%.3f,%.3f", c[1], c[2], c[3])] = true end
  end
  local list, canon = {}, {}
  for i, e in ipairs(entries) do
    local c = colOf(e)
    if c and not e.g and glitExact[string.format("%.3f,%.3f,%.3f", c[1], c[2], c[3])] then
      -- jumelle paillettes plus loin dans la palette : on la retrouvera
      for j, e2 in ipairs(entries) do
        local c2 = colOf(e2)
        if e2.g and c2 and c2[1] == c[1] and c2[2] == c[2] and c2[3] == c[3] then canon[i] = j break end
      end
    else
      local dupOf = nil
      if c then
        for _, j in ipairs(list) do
          local e2, c2 = entries[j], colOf(entries[j])
          if c2 and not not e.g == not not e2.g then
            local d = math.sqrt((c[1] - c2[1]) ^ 2 * 0.30 + (c[2] - c2[2]) ^ 2 * 0.59 + (c[3] - c2[3]) ^ 2 * 0.11)
            if d < 0.04 then dupOf = j break end
          end
        end
      end
      if dupOf then canon[i] = dupOf else list[#list + 1] = i; canon[i] = i end
    end
  end
  DATA._uniqueCols[entries] = { list = list, canon = canon }
  return list, canon
end
-- avance de dir choix dans les couleurs affichees (dir peut sauter
-- plusieurs pastilles, Y / L1 / R1) ; hasNone ajoute le choix 0 (aucune /
-- couleur d'origine) en tete, comme avant.
function DATA.nextColor(entries, cur, dir, hasNone, outfit)
  local list, canon = DATA.uniqueColors(entries, outfit)
  local seq = {}
  if hasNone then seq[1] = 0 end
  for _, i in ipairs(list) do seq[#seq + 1] = i end
  local pos = 1
  local target = (cur and cur >= 1 and canon[cur]) or cur or seq[1]
  for i, v in ipairs(seq) do if v == target then pos = i break end end
  return seq[(pos - 1 + dir) % #seq + 1]
end
-- salopette a paillettes en jeu : fine texture douce autour de Myah,
-- plus aucun tampon de texture entiere
function DATA.glitterAround(x, y, w, h)
  if love.graphics.stencil and love.graphics.setStencilTest then
    love.graphics.stencil(function() love.graphics.ellipse("fill", x, y, w / 2, h / 2) end, "replace", 1)
    love.graphics.setStencilTest("greater", 0)
    local t = love.timer and love.timer.getTime() or 0
    glitterTile(x - w / 2, y - h / 2, w, h, nil, 0.20 + 0.14 * math.abs(math.sin(t / 0.26)))
    love.graphics.setStencilTest()
    love.graphics.setColor(1, 1, 1)
    return
  end
end
-- ======================= salle de beauté, comme le web =======================
-- Meme decor que le jeu web (beauty.js) : carte rose, memes onglets, memes
-- icones, meme palette. A la croix on se deplace d'une case a l'autre dans
-- tout le panneau, A met ce qui est choisi, L1 / R1 changent d'onglet, B finit.
local MIR = { tab = 1, sub = { 1, 1, 1, 1, 1 }, ncol = 1, nstk = 0, nmode = "c", wash = 0, drops = 0, cx = 0, cy = 0, w = {} }
local MIR_TABS = {
  { ic = "mi_hairbrush", n = "Coiffure", subs = {
    { k = "shampoo", ic = "ico_shampoo", n = "Shampoing" }, { k = "shower", ic = "ico_shower", n = "Douchette" },
    { k = "dryer", ic = "ico_dryer", n = "Sèche-cheveux" }, { k = "hair", ic = "ico_comb", n = "Coiffures" } } },
  { ic = "mi_palette", n = "Maquillage", subs = {
    { k = "fard", ic = "mi_brush", n = "Paupières" }, { k = "joues", ic = "mi_blush", n = "Joues" },
    { k = "gloss", ic = "mi_gloss", n = "Gloss" }, { k = "liner", ic = "mi_liner", n = "Eye-liner" },
    { k = "cils", ic = "mi_mascara", n = "Cils" }, { k = "yeux", ic = "mi_eyes", n = "Yeux" } } },
  { ic = "mi_bijoux", n = "Bijoux", subs = {
    { k = "ear", ic = "mi_ear", n = "Boucles", nb = 6 }, { k = "neck", ic = "mi_neck", n = "Colliers", nb = 6 },
    { k = "glass", ic = "mi_glass", n = "Lunettes", nb = 8 }, { k = "clip", ic = "th_clip0", n = "Barrettes", nb = 8 } } },
  { ic = "mi_dress", n = "Robes", subs = {
    { k = "tenue", ic = "mi_dress", n = "Tenues" }, { k = "motif", ic = "mi_fabric", n = "Motifs" },
    { k = "shoe", ic = "mi_shoes", n = "Chaussures" },
    { k = "top", ic = "mi_top", n = "Hauts" },
    { k = "col2", ic = "mi_part2", n = "2e couleur" } } },
  { ic = "mi_polish", n = "Ongles", subs = {
    { k = "h1", ic = "ong_h1", n = "Main gauche" }, { k = "h2", ic = "ong_h2", n = "Main droite" },
    { k = "f1", ic = "ong_f1", n = "Pied gauche" }, { k = "f2", ic = "ong_f2", n = "Pied droit" } } },
}
-- les ongles du web (nails.png / toes.png) : place de chacun dans l'image
local MIR_ONG = { h1 = { { 0.1138, 0.6477, 0.0737, 0.1023 }, { 0.3103, 0.7795, 0.0915, 0.1227 }, { 0.471, 0.8182, 0.1004, 0.1295 }, { 0.6786, 0.7273, 0.0982, 0.1273 }, { 0.8638, 0.275, 0.1049, 0.1136 } },
  h2 = { { 0.0402, 0.2773, 0.1027, 0.1136 }, { 0.2321, 0.7273, 0.0982, 0.1273 }, { 0.4353, 0.8182, 0.0982, 0.1273 }, { 0.6049, 0.7795, 0.0915, 0.1205 }, { 0.8147, 0.6477, 0.0737, 0.1023 } },
  f1 = { { 0.1038, 0.6892, 0.0893, 0.0909 }, { 0.2192, 0.7715, 0.1071, 0.1068 }, { 0.3577, 0.8224, 0.1161, 0.1091 }, { 0.5154, 0.8615, 0.1228, 0.1091 }, { 0.7115, 0.7989, 0.1763, 0.1455 } },
  f2 = { { 0.1385, 0.7989, 0.1763, 0.1455 }, { 0.3923, 0.8615, 0.1183, 0.1091 }, { 0.5577, 0.8224, 0.1161, 0.1091 }, { 0.7, 0.7715, 0.1071, 0.1068 }, { 0.8346, 0.6892, 0.0893, 0.0909 } } }
local MIR_JC = { ear = "earCol", neck = "neckCol", glass = "glassCol", clip = "clipCol" }   -- couleur de chaque bijou
local MIR_TOPREF = { [0] = 241, 221, 219, 216, 213, 239 }
local function mirNails(b, k)   -- 5 ongles par main / pied : { c = couleur, s = sticker }
  b.ong = type(b.ong) == "table" and b.ong or {}
  if type(b.ong[k]) ~= "table" then b.ong[k] = {} end
  for i = 1, 5 do if type(b.ong[k][i]) ~= "table" then b.ong[k][i] = { c = 0, s = 0 } end end
  return b.ong[k]
end
local MIR_A = { fard = 0.9, joues = 0.38, gloss = 0.5, liner = 0.95, cils = 0.95, yeux = 0.6 }
-- couleurs du web (PAL), puis quelques paillettes
local MIR_HEX = { "ff8a00", "1e63d6", "19d3e6", "e53935", "f6a5c0", "f48fb1", "e57373", "ffb38a", "ffd27f", "fff08a", "c5e1a5",
  "80cbc4", "81d4fa", "90a4f8", "b39ddb", "ce93d8", "ffffff", "bdbdbd", "8d6e63", "3e2723", "212121" }
local function mirColors()
  if MIR.cols then return MIR.cols end
  local l, seen = {}, {}
  for _, h in ipairs(MIR_HEX) do
    local r, g, b = tonumber(h:sub(1, 2), 16) / 255, tonumber(h:sub(3, 4), 16) / 255, tonumber(h:sub(5, 6), 16) / 255
    local best, bd = nil, 9
    for i, e in ipairs(BCOLS) do
      if not e.g then
        local d = (e.c[1] - r) ^ 2 + (e.c[2] - g) ^ 2 + (e.c[3] - b) ^ 2
        if d < bd then best, bd = i, d end
      end
    end
    if best and not seen[best] then seen[best] = true; l[#l + 1] = best end
  end
  for i, e in ipairs(BCOLS) do if e.g then l[#l + 1] = i end end
  MIR.cols = l
  return l
end
-- tenues en deux parties (comme le web) : la 2e a sa propre couleur
local MIR_HAS2 = { [2] = true, [5] = true, [6] = true, [7] = true, [8] = true, [9] = true, [10] = true }
local MIR_TREF = { [0] = 253.8, 70.7, 88.6, 205.9, 163.5, 46.2, 201.0, 101.1, 78.0, 200.4, 87.9 }
local MIR_TREF2 = { [0] = 255.0, 255.0, 253.0, 255.0, 255.0, 253.8, 254.7, 254.2, 249.8, 251.4, 254.8 }
local function mirSub() return MIR_TABS[MIR.tab].subs[MIR.sub[MIR.tab]] end
-- toutes les cases du panneau : { x, y (centre), s (taille), t, ... }
local function mirBuild()
  local w, t = {}, MIR_TABS[MIR.tab]
  local sub = mirSub(); local k = sub.k
  local X0, PW = 362, 264
  local n = #t.subs
  if MIR.tab == 4 and not MIR_HAS2[vestState().tenue] then n = n - 1 end
  local step = math.min(54, PW / n)
  for i = 1, n do
    local s = t.subs[i]
    w[#w + 1] = { x = X0 + PW / 2 + (i - (n + 1) / 2) * step, y = 130, s = math.min(48, step - 4), t = "sub", i = i, ic = s.ic, n = s.n, on = i == MIR.sub[MIR.tab] }
  end
  local b, v = beautyState(), vestState()
  local function grid(list, per, size)
    for i, e in ipairs(list) do
      e.x = X0 + size / 2 + 1 + ((i - 1) % per) * (PW / per); e.y = 161 + size / 2 + math.floor((i - 1) / per) * (size + 5); e.s = size
      w[#w + 1] = e
    end
  end
  local function palette(list, cur, none, y0, per, r)
    local all = {}
    if none then all[1] = 0 end
    for _, i in ipairs(list) do all[#all + 1] = i end
    local st = PW / per
    for i, c in ipairs(all) do
      w[#w + 1] = { x = X0 + st / 2 + ((i - 1) % per) * st, y = y0 + math.floor((i - 1) / per) * (st + 0.5), s = r * 2, t = "col", c = c, k = k, on = c == cur, n = c == 0 and "Sans couleur" or "Couleur" }
    end
  end
  local L = {}
  if MIR.tab == 1 then
    if k == "hair" then
      for i = 0, 11 do L[#L + 1] = { t = "set", k = "hair", v = i, ic = "th_hair" .. i, on = MIR.wash == 0 and b.hair == i, n = "Coiffure " .. (i + 1) } end
      grid(L, 5, 48)
    end
    palette(mirColors(), b.hairCol, true, 336, 10, 11)
  elseif MIR.tab == 2 then
    palette(mirColors(), b[k] or 0, true, 184, 6, 18)
  elseif MIR.tab == 3 then
    L[1] = { t = "set", k = k, v = -1, ic = "mi_none", on = b[k] < 0, n = "Rien" }
    for i = 0, sub.nb - 1 do L[#L + 1] = { t = "set", k = k, v = i, ic = "th_" .. k .. i, on = b[k] == i, n = sub.n .. " " .. (i + 1) } end
    grid(L, 5, 48)
    palette(mirColors(), b[MIR_JC[k]] or 0, true, 336, 10, 11)
  elseif MIR.tab == 5 then
    L[1] = { t = "stk", v = 0, ic = "mi_none", on = MIR.nmode == "s" and MIR.nstk == 0, n = "Sans sticker" }
    for i = 1, 24 do L[#L + 1] = { t = "stk", v = i, ic = "stk" .. (i - 1), on = MIR.nmode == "s" and MIR.nstk == i, n = "Sticker " .. i } end
    grid(L, 7, 35)
    palette(mirColors(), MIR.nmode == "c" and MIR.ncol or -1, true, 336, 10, 11)
    local Q = MIR_ONG[k]
    for i, q in ipairs(Q) do   -- les ongles eux-memes, dans l'image
      w[#w + 1] = { x = 14 + (q[1] + q[3] / 2) * 336, y = 54 + (q[2] + q[4] / 2) * 330, s = math.max(q[3], q[4]) * 336, t = "nail", i = i, n = "Ongle " .. i }
    end
  elseif k == "top" then
    L[1] = { t = "top", v = -1, ic = "th_t" .. v.tenue, on = (b.top or -1) < 0, n = "Comme ma tenue" }
    for i = 0, 5 do L[#L + 1] = { t = "top", v = i, ic = "th_top" .. i, on = b.top == i, n = "Haut " .. (i + 1) } end
    grid(L, 4, 60)
    palette(mirColors(), b.topCol or 0, true, 336, 10, 11)
  elseif k == "salopette" then
    palette((DATA.uniqueColors(OUTFITS, true)), S.outfit or 1, false, 178, 8, 14)
  elseif k == "col2" then
    palette(mirColors(), v.col2 or 0, true, 184, 6, 18)
  elseif k == "shoe" then
    L[1] = { t = "vest", k = k, v = 0, ic = "mi_barefoot", on = v.shoe == 0, n = "Pieds nus" }
    for i = 1, 7 do L[#L + 1] = { t = "vest", k = k, v = i, ic = "th_s" .. i, on = v.shoe == i, n = "Chaussures " .. i } end
    grid(L, 5, 48)
    palette(mirColors(), v.shoeCol or 0, true, 336, 10, 11)
  elseif k == "motif" then
    L[1] = { t = "vest", k = k, v = 0, ic = "mi_none", on = v.motif == 0, n = "Tissu uni" }
    for i = 1, 6 do L[#L + 1] = { t = "vest", k = k, v = i, motif = i, on = v.motif == i, n = "Motif " .. i } end
    grid(L, 4, 60)
    palette(mirColors(), v.col, true, 336, 10, 11)
  else
    for i = 0, 10 do L[#L + 1] = { t = "vest", k = k, v = i, ic = "th_t" .. i, on = v.tenue == i, n = "Tenue " .. (i + 1) } end
    grid(L, 5, 48)
    palette(mirColors(), v.col, true, 336, 10, 11)
  end
  MIR.w = w
  return w
end
-- la case la plus proche du curseur (positions gardees quand le panneau change)
local function mirCur()
  local best, bd = nil, 1e9
  for _, e in ipairs(MIR.w) do
    local d = (e.x - MIR.cx) ^ 2 + (e.y - MIR.cy) ^ 2
    if d < bd then best, bd = e, d end
  end
  return best
end
local function mirGoto(e) if e then MIR.cx, MIR.cy = e.x, e.y end end
local function mirHome()   -- curseur sur l'outil ouvert de l'onglet
  mirBuild()
  for _, e in ipairs(MIR.w) do if e.t == "sub" and e.on then mirGoto(e) end end
end
local function mirMove(dx, dy)
  local c = mirCur(); if not c then return end
  local best, bd = nil, 1e9
  for _, e in ipairs(MIR.w) do
    local ex, ey = e.x - c.x, e.y - c.y
    local d
    if dx ~= 0 then
      if ex * dx > 3 and math.abs(ey) < 6 and (c.t ~= "nail" or e.t ~= "nail") then d = math.abs(ex) end
      if not d and MIR.tab == 5 and ex * dx > 3 and (c.t == "nail" or e.t == "nail") then
        d = math.abs(ex) + math.abs(ey) * (c.t == e.t and 0.3 or 1) + (c.t == e.t and 0 or 400)
      end
    elseif ey * dy > 6 then d = math.abs(ey) * 4 + math.abs(ex) end
    if d and d < bd then best, bd = e, d end
  end
  if not best and dx ~= 0 then   -- bout de ligne : on repart de l'autre cote
    for _, e in ipairs(MIR.w) do
      if math.abs(e.y - c.y) < 6 and e ~= c then
        local d = (e.x - c.x) * dx
        if d < bd then best, bd = e, d end
      end
    end
  end
  if best then mirGoto(best); tone(1) end
end
local function startMirror(vest)
  local v, b = vestState(), beautyState()
  if (v.acc or 0) > 0 then   -- anciens accessoires du vestiaire : ce sont les memes bijoux
    local k = ({ "glass", "clip", "neck", "ear" })[v.acc]
    if k and (b[k] or -1) < 0 then b[k] = v.accIdx or 0 end
    v.acc, v.accIdx = 0, 0
  end
  MIR.tab, MIR.wash = 1, 0; MIR.sub = { 4, 1, 1, 1, 1 }; MIR.nmode, MIR.ncol = "c", 1; scene = "mirror"
  if vest then MIR.tab = 4 end
  mirHome()
end
local function mirPress(b)
  mirBuild()
  if b == "b" or b == "start" then
    MIR.wash = 0; saveGame(); scene = place and "inside" or "world"; say("Myah est toute belle !", 2.5)
  elseif b == "leftshoulder" or b == "rightshoulder" then
    MIR.tab = (MIR.tab - 1 + (b == "rightshoulder" and 1 or -1)) % #MIR_TABS + 1; mirHome(); tone(2)
  elseif b == "dpup" then mirMove(0, -1)
  elseif b == "dpdown" then mirMove(0, 1)
  elseif b == "dpleft" then mirMove(-1, 0)
  elseif b == "dpright" then mirMove(1, 0)
  elseif b == "a" then
    local e = mirCur(); if not e then return end
    local bs, v = beautyState(), vestState()
    if e.t == "sub" then
      MIR.sub[MIR.tab] = e.i
      local k = mirSub().k
      if k == "shampoo" then MIR.wash = 1; bs.hair = 5
      elseif k == "shower" then MIR.wash = 2; bs.hair = 5; MIR.drops = love.timer.getTime()
      elseif k == "dryer" or k == "hair" then MIR.wash = 0 end
    elseif e.t == "set" then bs[e.k] = e.v; MIR.wash = 0
    elseif e.t == "vest" then v[e.k] = e.v
    elseif e.t == "top" then bs.top = e.v
    elseif e.t == "stk" then   -- choisir un sticker le pose sur les 5 ongles
      MIR.nmode, MIR.nstk = "s", e.v
      for _, q in ipairs(mirNails(bs, mirSub().k)) do q.s = e.v end
    elseif e.t == "nail" then   -- un seul ongle : la couleur ou le sticker en main
      local q = mirNails(bs, mirSub().k)[e.i]
      if MIR.nmode == "s" then q.s = q.s == MIR.nstk and 0 or MIR.nstk else q.c = q.c == MIR.ncol and 0 or MIR.ncol end
    elseif e.t == "col" then
      if MIR.tab == 1 then bs.hairCol = e.c
      elseif MIR.tab == 2 then bs[e.k] = e.c
      elseif MIR.tab == 3 then bs[MIR_JC[e.k]] = e.c
      elseif MIR.tab == 5 then   -- choisir un vernis le pose sur les 5 ongles
        MIR.nmode, MIR.ncol = "c", e.c
        for _, q in ipairs(mirNails(bs, e.k)) do q.c = e.c end
      elseif e.k == "top" then bs.topCol = e.c
      elseif e.k == "shoe" then v.shoeCol = e.c
      elseif e.k == "salopette" then S.outfit = e.c
      elseif e.k == "col2" then v.col2 = e.c
      else v.col = e.c end
    end
    saveGame(); tone(2); mirBuild()
  end
end
-- teinture des cheveux du web : la couleur choisie garde le relief des meches
-- (l'ancienne teinte rendait les cheveux a moitie transparents)
local function drawHair(path, x, y, w, h, entry)
  local im = img(path); if not im then return end
  if DATA._hairShader == nil then
    local ok, sh = pcall(love.graphics.newShader, [[
      vec4 effect(vec4 c, Image tex, vec2 tc, vec2 sc) {
        vec4 p = Texel(tex, tc);
        float mx = max(p.r, max(p.g, p.b)); float mn = min(p.r, min(p.g, p.b));
        if (mx < 0.11) return p;
        return vec4(min(c.rgb * (0.35 + (mx + mn) * 0.7), vec3(1.0)), p.a);
      }]])
    DATA._hairShader = ok and sh or false
  end
  love.graphics.setColor(1, 1, 1)
  if entry then
    love.graphics.setColor(entry.c[1], entry.c[2], entry.c[3])
    if DATA._hairShader then love.graphics.setShader(DATA._hairShader) end
  end
  love.graphics.draw(im, x, y, 0, w / im:getWidth(), h / im:getHeight())
  love.graphics.setShader(); love.graphics.setColor(1, 1, 1)
  if entry and entry.g then DATA.glitterMask(path, x, y, w, h, entry.c) end
end
-- tissu du web : la couleur choisie garde les plis (lumiere / reference du tissu)
local function drawCloth(path, x, y, w, h, entry, ref)
  local im = img(path); if not im then return end
  if DATA._clothShader == nil then
    local ok, sh = pcall(love.graphics.newShader, [[
      extern number ref;
      vec4 effect(vec4 c, Image tex, vec2 tc, vec2 sc) {
        vec4 p = Texel(tex, tc);
        float k = min(1.6, dot(p.rgb, vec3(0.299, 0.587, 0.114)) / ref);
        return vec4(min(c.rgb * k, vec3(1.0)), p.a);
      }]])
    DATA._clothShader = ok and sh or false
  end
  love.graphics.setColor(1, 1, 1)
  if entry then
    love.graphics.setColor(entry.c[1], entry.c[2], entry.c[3])
    if DATA._clothShader then DATA._clothShader:send("ref", ref / 255); love.graphics.setShader(DATA._clothShader) end
  end
  love.graphics.draw(im, x, y, 0, w / im:getWidth(), h / im:getHeight())
  love.graphics.setShader(); love.graphics.setColor(1, 1, 1)
  if entry and entry.g then DATA.glitterMask(path, x, y, w, h, entry.c) end
end
-- bijoux, lunettes et chaussures du web (« jewel » / « white ») : seule la
-- partie doree, coloree ou blanche prend la couleur, le trait reste
local function tintBegin(entry, mode)
  if not entry then love.graphics.setColor(1, 1, 1); return end
  if DATA._jewShader == nil then
    local ok, sh = pcall(love.graphics.newShader, [[
      extern number blanc;
      vec4 effect(vec4 c, Image tex, vec2 tc, vec2 sc) {
        vec4 p = Texel(tex, tc);
        float mx = max(p.r, max(p.g, p.b)); float mn = min(p.r, min(p.g, p.b));
        float s = mx > 0.0 ? (mx - mn) / mx : 0.0;
        if (blanc > 0.5) {
          if (s > 0.2 || mx < 0.549) return p;
          return vec4(c.rgb * mx, p.a);
        }
        if (mx <= 0.451 || (s <= 0.12 && mx <= 0.863)) return p;
        return vec4(min(c.rgb * min(1.25, (mx + mn) * 0.6944), vec3(1.0)), p.a);
      }]])
    DATA._jewShader = ok and sh or false
  end
  love.graphics.setColor(entry.c[1], entry.c[2], entry.c[3])
  if DATA._jewShader then DATA._jewShader:send("blanc", mode == "white" and 1 or 0); love.graphics.setShader(DATA._jewShader) end
end
local function tintEnd() love.graphics.setShader(); love.graphics.setColor(1, 1, 1) end
local function jewCol(b, k) local c = b[MIR_JC[k]] or 0; return c >= 1 and BCOLS[c] or nil end
-- visage du jeu beaute (maquillage, bijoux) : sert au portrait et a la tete en pied
local function drawFace(x, y, w, h, b, habit)
  local function layer(name, entry, alpha, jew)
    local path = "assets/beauty/" .. name .. ".png"
    local im = img(path); if not im then return end
    if jew then
      tintBegin(entry, jew); love.graphics.draw(im, x, y, 0, w / im:getWidth(), h / im:getHeight()); tintEnd()
      if entry and entry.g then DATA.glitterMask(path, x, y, w, h, entry.c) end
      return
    end
    if entry then love.graphics.setColor(entry.c[1], entry.c[2], entry.c[3], alpha) else love.graphics.setColor(1, 1, 1) end
    love.graphics.draw(im, x, y, 0, w / im:getWidth(), h / im:getHeight())
    love.graphics.setColor(1, 1, 1)
    if entry and entry.g then DATA.glitterMask(path, x, y, w, h, entry.c) end
  end
  layer("face")
  if habit then habit(layer) end
  if b.neck >= 0 then layer("neck" .. b.neck, jewCol(b, "neck"), 1, "jewel") end
  for _, z in ipairs({ "fard", "joues", "gloss", "liner", "cils", "yeux" }) do
    local c = b[z] or 0
    if c >= 1 and BCOLS[c] then
      layer("z_" .. z, BCOLS[c], MIR_A[z])
    end
  end
  if b.ear >= 0 then layer("ear" .. b.ear, jewCol(b, "ear"), 1, "jewel") end
  return layer
end
-- Myah en pied du vestiaire, images du web (fb), à l'échelle hgt
local function drawHabits(x, y, w, hgt, v)   -- le tissu seul, avec ses couleurs et son motif
  drawCloth("assets/beauty/t" .. v.tenue .. "c.png", x, y, w, hgt, v.col >= 1 and BCOLS[v.col] or nil, MIR_TREF[v.tenue] or 200)
  if v.motif >= 1 then
    local im = img("assets/beauty/t" .. v.tenue .. "_motif" .. (v.motif - 1) .. ".png")
    if im then love.graphics.setColor(1, 1, 1); love.graphics.draw(im, x, y, 0, w / im:getWidth(), hgt / im:getHeight()) end
  end
  if MIR_HAS2[v.tenue] then
    drawCloth("assets/beauty/t" .. v.tenue .. "d.png", x, y, w, hgt, (v.col2 or 0) >= 1 and BCOLS[v.col2] or nil, MIR_TREF2[v.tenue] or 254)
  end
end
DATA.CLIPXY = { [0] = { 246, 146 }, { 241, 134 }, { 247, 132 }, { 241, 130 }, { 249, 132 }, { 249, 104 }, { 249, 106 }, { 249, 124 }, { 245, 128 }, { 249, 126 }, { 249, 104 }, { 249, 124 } }   -- barrette posee dans les cheveux, par coiffure (portrait 390 x 383)
function DATA.drawClip(im, b, x, y, w)
  local p = DATA.CLIPXY[b.hair] or DATA.CLIPXY[0]; local u = w / 390; local k = 72 * u / im:getWidth()
  love.graphics.draw(im, x + p[1] * u, y + p[2] * u, 0.4, k, k, im:getWidth() / 2, im:getHeight() / 2)
end
function DATA.drawVestiaire(x, y, hgt)
  local v, b = vestState(), beautyState()
  local sc = hgt / 468; local w = 312 * sc
  local function layer(name)
    local im = img("assets/beauty/" .. name .. ".png")
    if im then love.graphics.setColor(1, 1, 1); love.graphics.draw(im, x, y, 0, w / im:getWidth(), hgt / im:getHeight()) end
  end
  layer("s" .. v.shoe .. "_b"); layer("t" .. v.tenue)
  drawHabits(x, y, w, hgt, v)
  if v.shoe >= 1 then
    local e = (v.shoeCol or 0) >= 1 and BCOLS[v.shoeCol] or nil
    local path = "assets/beauty/s" .. v.shoe .. ".png"; local im = img(path)
    if im then
      tintBegin(e, "white"); love.graphics.draw(im, x, y, 0, w / im:getWidth(), hgt / im:getHeight()); tintEnd()
      if e and e.g then DATA.glitterMask(path, x, y, w, hgt, e.c) end
    end
  end
  -- tête du jeu beauté posée sur le corps, comme le web
  local FK = 76.8 / 155; local hw, hh = 390 * FK * sc, 383 * FK * sc
  local hx, hy = x + (311.7 - 390 * FK) / 2 * sc, y + (211.35 - 470 * FK) / 2 * sc
  local face = drawFace(hx, hy, hw, hh, b)
  drawHair("assets/beauty/h" .. b.hair .. ".png", x, y, w, hgt, b.hairCol >= 1 and BCOLS[b.hairCol] or nil)
  if b.glass >= 0 then face("glass" .. b.glass, jewCol(b, "glass"), 1, "white") end
  if b.clip >= 0 then
    local im = img("assets/beauty/clip" .. b.clip .. ".png")
    if im then
      tintBegin(jewCol(b, "clip"), "jewel")
      DATA.drawClip(im, b, hx, hy, hw)
      tintEnd()
    end
  end
end
-- fond degrade du web, du rose au lilas
local function beautyGrad(x, y, w, h)
  DATA._bgrad = DATA._bgrad or love.graphics.newMesh({ { 0, 0, 0, 0, 0.992, 0.906, 0.953, 1 }, { 1, 0, 1, 0, 0.992, 0.906, 0.953, 1 },
    { 1, 1, 1, 1, 0.902, 0.863, 0.984, 1 }, { 0, 1, 0, 1, 0.902, 0.863, 0.984, 1 } }, "fan", "static")
  love.graphics.setColor(1, 1, 1); love.graphics.draw(DATA._bgrad, x, y, 0, w, h)
end
-- Portrait du jeu beauté, images du web
function DATA.drawBeauty(x, y, w)
  local b = beautyState(); local h = w * 383 / 390
  beautyGrad(x, y, w, h)
  -- les epaules portent la tenue choisie (comme le web), ou un des hauts
  local face = drawFace(x, y, w, h, b, function(layer)
    layer("skin_tank")
    if (b.top or -1) >= 0 then
      drawCloth("assets/beauty/top" .. b.top .. ".png", x, y, w, h, (b.topCol or 0) >= 1 and BCOLS[b.topCol] or nil, MIR_TOPREF[b.top])
    else
      local FK = 76.8 / 155; local u = w / 390 / FK
      local a, q, c, d = love.graphics.getScissor()
      local sx, sy = love.graphics.transformPoint(x, y + h * 640 / 766); local ex, ey = love.graphics.transformPoint(x + w, y + h)
      love.graphics.intersectScissor(sx, sy, math.max(0, ex - sx), math.max(0, ey - sy))
      drawHabits(x - (311.7 - 390 * FK) / 2 * u, y - (211.35 - 470 * FK) / 2 * u, 312 * u, 468 * u, vestState())
      love.graphics.setScissor(a, q, c, d)
    end
  end)
  local wash = scene == "mirror" and MIR.wash or 0
  if wash == 2 then face("wet")
  else
    drawHair("assets/beauty/hair" .. b.hair .. ".png", x, y - (b.hair == 4 and h * 24 / 766 or 0), w, h, b.hairCol >= 1 and BCOLS[b.hairCol] or nil)
    if wash == 1 then face("foam") end
  end
  if b.clip >= 0 and wash == 0 then
    local im = img("assets/beauty/clip" .. b.clip .. ".png")
    if im then
      tintBegin(jewCol(b, "clip"), "jewel")
      DATA.drawClip(im, b, x, y, w)
      tintEnd()
    end
  end
  if b.glass >= 0 then face("glass" .. b.glass, jewCol(b, "glass"), 1, "white") end
end
local function drawMirror()
  local lg = love.graphics
  local PLUM, PINK = { 0.42, 0.18, 0.39 }, { 0.80, 0.18, 0.50 }
  local w = mirBuild(); local cur = mirCur()
  lg.clear(0.29, 0.20, 0.36)
  lg.setColor(1, 0.969, 0.984); lg.rectangle("fill", 4, 4, 632, 472, 18)
  lg.setColor(0.992, 0.890, 0.945); lg.rectangle("fill", 4, 4, 632, 42, 18); lg.rectangle("fill", 4, 26, 632, 20)
  lg.setColor(0.910, 0.706, 0.831); lg.setLineWidth(3); lg.rectangle("line", 4, 4, 632, 472, 18); lg.setLineWidth(1)
  lg.setFont(fonts.b); lg.setColor(0.541, 0.227, 0.471); lg.printf((MIR.tab == 4 and "Les robes" or "Salle de beauté"), 4, 9, 632, "center")
  -- portrait, ou Myah en entier pour le vestiaire
  local PX, PY, PWI = 14, 54, 336; local PH = PWI * 383 / 390
  if MIR.tab == 5 then   -- une main ou un pied, en grand
    local k = mirSub().k; local im = img("assets/beauty/" .. k .. ".jpg")
    lg.setColor(1, 1, 1); if im then lg.draw(im, PX, PY, 0, PWI / im:getWidth(), PH / im:getHeight()) end
    for i, q in ipairs(mirNails(beautyState(), k)) do
      local r = MIR_ONG[k][i]; local nx, ny, nw, nh = PX + r[1] * PWI, PY + r[2] * PH, r[3] * PWI, r[4] * PH
      local path = "assets/beauty/on_" .. k .. "_" .. i .. ".png"; local m = img(path)
      local e = q.c >= 1 and BCOLS[q.c] or nil
      if m and e then
        lg.setColor(e.c[1], e.c[2], e.c[3]); lg.draw(m, nx, ny, 0, nw / m:getWidth(), nh / m:getHeight()); lg.setColor(1, 1, 1)
        if e.g then DATA.glitterMask(path, nx, ny, nw, nh, e.c) end
      end
      local s = q.s >= 1 and img("assets/beauty/ui/stk" .. (q.s - 1) .. ".png")
      if s then local z = math.min(nw, nh) * 0.52 / math.max(s:getWidth(), s:getHeight()); lg.setColor(1, 1, 1); lg.draw(s, nx + nw / 2, ny + nh / 2, 0, z, z, s:getWidth() / 2, s:getHeight() / 2) end
    end
  elseif MIR.tab == 4 and mirSub().k ~= "top" then
    beautyGrad(PX, PY, PWI, PH)
    if mirSub().k == "salopette" then
      -- la salopette que Myah porte dans l'ile : son vrai personnage
      local d, m, tw = player.dir, player.moving, DATA.towelT
      player.dir, player.moving, DATA.towelT = "down", false, 0
      lg.setScissor(PX, PY, PWI, PH)
      if DATA.drawMyahAt then DATA.drawMyahAt(PX + PWI / 2, PY + PH - 26, 1.3) end
      lg.setScissor()
      player.dir, player.moving, DATA.towelT = d, m, tw
    else DATA.drawVestiaire(PX + (PWI - (PH - 8) * 312 / 468) / 2, PY + 4, PH - 8) end
  else DATA.drawBeauty(PX, PY, PWI) end
  -- gouttes de la douchette
  local dt = love.timer.getTime() - MIR.drops
  if MIR.tab == 1 and MIR.wash == 2 and dt < 1.6 then
    for i = 1, 34 do
      local p = (dt * 1.5 + i * 0.137) % 1
      local gx, gy = PX + 70 + (i * 47) % 200, PY + 10 + p * 240
      lg.setColor(0.65, 0.85, 1, 0.85 * (1 - p * 0.6)); lg.circle("fill", gx, gy, 3.2)
      lg.polygon("fill", gx - 2.6, gy - 1.5, gx + 2.6, gy - 1.5, gx, gy - 9)
    end
  end
  lg.setColor(0.910, 0.706, 0.831); lg.setLineWidth(2); lg.rectangle("line", PX, PY, PWI, PH, 8); lg.setLineWidth(1)
  local function icon(name, x, y, size)
    local im = name and img("assets/beauty/ui/" .. name .. ".png"); if not im then return end
    local s = size / math.max(im:getWidth(), im:getHeight())
    lg.setColor(1, 1, 1); lg.draw(im, x, y, 0, s, s, im:getWidth() / 2, im:getHeight() / 2)
  end
  -- onglets (L1 / R1)
  for i, t in ipairs(MIR_TABS) do
    local x = 362 + (i - 1) * 53
    lg.setColor(0.878, 0.761, 0.847); lg.rectangle("fill", x, 56, 50, 44, 12)
    if i == MIR.tab then lg.setColor(0.973, 0.733, 0.851) else lg.setColor(1, 1, 1) end
    lg.rectangle("fill", x, 54, 50, 44, 12)
    icon(t.ic, x + 25, 76, 36)
  end
  -- cases
  for _, e in ipairs(w) do
    local h = e.s / 2
    if e.t == "nail" then   -- l'ongle est deja dessine dans l'image
    elseif e.t == "col" then
      local ent = e.k == "salopette" and OUTFITS[e.c] or BCOLS[e.c]
      if e.c == 0 then icon("mi_none", e.x, e.y, e.s)
      else
        local c = ent.dc or ent.c
        lg.setColor(1, 1, 1); lg.circle("fill", e.x, e.y, h + 1)
        lg.setColor(c[1], c[2], c[3]); lg.circle("fill", e.x, e.y, h - 0.5)
        if ent.g then DATA.glitterDots(e.x, e.y, h - 0.5, c) end
        lg.setColor(0.85, 0.72, 0.82); lg.circle("line", e.x, e.y, h + 1)
      end
      if e.on then lg.setColor(PINK); lg.setLineWidth(2.5); lg.circle("line", e.x, e.y, h + 2); lg.setLineWidth(1) end
    else
      if e.on then lg.setColor(0.973, 0.850, 0.918) else lg.setColor(0.953, 0.910, 0.984) end
      lg.rectangle("fill", e.x - h, e.y - h, e.s, e.s, 10)
      if e.on then lg.setColor(PINK); lg.setLineWidth(2.5) else lg.setColor(0.910, 0.800, 0.890); lg.setLineWidth(1.5) end
      lg.rectangle("line", e.x - h, e.y - h, e.s, e.s, 10); lg.setLineWidth(1)
      if e.motif then icon("mot" .. e.motif, e.x, e.y, e.s - 8)
      else icon(e.ic, e.x, e.y, e.s - 8) end
    end
  end
  -- curseur : gros cadre violet qui respire
  if cur then
    local p = 3 + math.abs(math.sin(love.timer.getTime() * 4)) * 1.5; local h = cur.s / 2 + p
    lg.setLineWidth(4); lg.setColor(0.45, 0.20, 0.75)
    if cur.t == "col" then lg.circle("line", cur.x, cur.y, h) else lg.rectangle("line", cur.x - h, cur.y - h, h * 2, h * 2, 12) end
    lg.setLineWidth(1)
  end
  -- nom de la case sous le portrait
  lg.setFont(fonts.m); lg.setColor(PLUM)
  local name = MIR_TABS[MIR.tab].n .. " : " .. (cur and cur.n or "")
  if fonts.m:getWidth(name) > PWI then lg.setFont(fonts.s) end
  lg.printf(name, PX, PY + PH + 5, PWI, "center")
  -- touches
  lg.setColor(0.992, 0.890, 0.945); lg.rectangle("fill", 14, 427, 612, 40, 12)
  lg.setFont(fonts.s)
  local items = { { "L1 R1", "onglet" }, { "+", "bouger" }, { "A", "mettre" }, { "B", "fini" } }
  local tw = 0
  for _, i in ipairs(items) do i.w = math.max(28, fonts.s:getWidth(i[1]) + 14); tw = tw + i.w + 8 + fonts.s:getWidth(i[2]) end
  local gap = (590 - tw) / #items; local x = 25 + gap / 2
  for _, i in ipairs(items) do
    if i[1] == "A" then lg.setColor(0.88, 0.25, 0.28) elseif i[1] == "B" then lg.setColor(0.93, 0.68, 0.10) else lg.setColor(0.55, 0.36, 0.72) end
    lg.rectangle("fill", x, 433, i.w, 28, 14); lg.setColor(1, 1, 1)
    if i[1] == "+" then lg.rectangle("fill", x + i.w / 2 - 3, 438, 6, 18, 1); lg.rectangle("fill", x + i.w / 2 - 9, 444, 18, 6, 1)
    else lg.printf(i[1], x, 436, i.w, "center") end
    lg.setColor(PLUM); lg.print(i[2], x + i.w + 7, 436); x = x + i.w + 8 + fonts.s:getWidth(i[2]) + gap
  end
  lg.setColor(1, 1, 1)
end
-- ======================= dessins à colorier (pages de la version web) =======================
local COL_PAGES = {
  { k = "cygne", n = "Le cygne" }, { k = "tortue", n = "La tortue" },
  { k = "chat", n = "Sukah le chat" }, { k = "papillon", n = "Le papillon" },
  { k = "poisson", n = "Le poisson" }, { k = "renard", n = "Le renard" }, { k = "hibou", n = "Le hibou" }, { k = "theiere", n = "La théière" },
  { k = "livres", n = "Les livres" }, { k = "ecureuil", n = "L'écureuil" }, { k = "nichoir", n = "Le nichoir" },
  { k = "maisonchampi", n = "La maison" }, { k = "rose", n = "La rose" }, { k = "succulente", n = "La plante" },
  { k = "bougie", n = "La bougie" }, { k = "tasse", n = "La tasse" }, { k = "bonnet", n = "Le bonnet" }, { k = "outils", n = "Les outils" },
}
local COL_COLORS = {
  { n = "Rose", c = { 0.98, 0.62, 0.78 } }, { n = "Rouge", c = { 0.92, 0.35, 0.35 } },
  { n = "Orange", c = { 0.98, 0.62, 0.3 } }, { n = "Soleil", c = { 0.99, 0.85, 0.4 } },
  { n = "Menthe", c = { 0.55, 0.92, 0.72 } }, { n = "Vert", c = { 0.4, 0.75, 0.45 } },
  { n = "Ciel", c = { 0.55, 0.78, 0.98 } }, { n = "Lilas", c = { 0.78, 0.66, 0.95 } },
  { n = "Marron", c = { 0.62, 0.45, 0.32 } }, { n = "Gomme", c = { 1, 1, 1 } },
  -- Bebelita : plus de choix, pastels et vives des jeux pour enfants
  -- (palettes du web) et couleurs a paillettes (g = true).
  { n = "", c = { 1.000, 0.820, 0.863 } },   { n = "", c = { 1.000, 0.898, 0.706 } },
  { n = "", c = { 1.000, 0.961, 0.729 } },   { n = "", c = { 0.886, 0.941, 0.796 } },
  { n = "", c = { 0.710, 0.918, 0.843 } },   { n = "", c = { 0.741, 0.878, 0.996 } },
  { n = "", c = { 0.780, 0.808, 0.918 } },   { n = "", c = { 0.878, 0.733, 0.894 } },
  { n = "", c = { 0.902, 0.224, 0.275 } },   { n = "", c = { 1.000, 0.000, 0.431 } },
  { n = "", c = { 1.000, 0.498, 0.067 } },   { n = "", c = { 1.000, 0.902, 0.000 } },
  { n = "", c = { 0.541, 0.788, 0.149 } },   { n = "", c = { 0.024, 0.839, 0.627 } },
  { n = "", c = { 0.000, 0.706, 0.847 } },   { n = "", c = { 0.514, 0.220, 0.925 } },
  { n = "", c = { 0.553, 0.431, 0.388 } },   { n = "", c = { 0.741, 0.741, 0.741 } },
  { n = "", c = { 0.129, 0.129, 0.129 } },
  { n = "", c = { 0.831, 0.635, 0.227 }, g = true },   { n = "", c = { 1.000, 0.365, 0.561 }, g = true },
  { n = "", c = { 0.710, 0.090, 0.620 }, g = true },   { n = "", c = { 0.098, 0.827, 0.902 }, g = true },
  { n = "", c = { 0.788, 0.788, 0.776 }, g = true },   { n = "", c = { 0.902, 0.224, 0.275 }, g = true },
}
local COL_GOMME = 10
-- Outils de coloriage de Bebelita (planche detouree, fond vert retire) :
-- chaque outil a son rendu dans la zone remplie.
local COL_TOOLS = { "Crayon", "Feutre", "Cire", "Pinceau fin",
  "Pinceau épais", "Craie", "Stylo pailleté", "Gomme" }
local COL_GLIT = nil   -- texture glitter du web, chargee au premier remplissage paillete   -- la gomme garde son indice (anciennes sauvegardes)
local colG
local function colDark(data, x, y)
  local r, g, b = data:getPixel(x, y)
  return (r + g + b) / 3 < 0.62
end
local function colHash(x, y)
  return ((x * 374761393 + y * 668265263) % 1000) / 1000
end
-- Rendu d'un pixel selon l'outil : crayon hachure clair, feutre uni,
-- cire granuleuse, pinceaux en lavis, craie poudreuse, stylo paillete
-- (vraie texture glitter du web), gomme blanche.
function DATA.colToolPixel(entry, tool, x, y)
  local col = entry.c or entry
  tool = tool or 2
  if tool == 8 then return 1, 1, 1 end
  local r, g, b = col[1], col[2], col[3]
  local function lite(k) return r + (1 - r) * k, g + (1 - g) * k, b + (1 - b) * k end
  if tool == 1 then
    local k = ((x + y) % 7 < 2) and 0.04 or 0.44
    k = k + (colHash(x, y) - 0.5) * 0.08
    r, g, b = lite(k)
  elseif tool == 3 then
    local h = colHash(math.floor(x / 2), math.floor(y / 2))
    r, g, b = lite(h > 0.9 and 0.45 or (h - 0.5) * 0.16)
  elseif tool == 4 then
    r, g, b = lite(0.42 + 0.10 * math.sin(x / 17) * math.sin(y / 13))
  elseif tool == 5 then
    local k = 0.16 + 0.14 * math.sin(x / 23 + 1.7) * math.sin(y / 19)
    if colHash(math.floor(x / 9), math.floor(y / 9)) > 0.82 then k = k - 0.12 end
    r, g, b = lite(k)
  elseif tool == 6 then
    local h = colHash(x, y)
    r, g, b = lite(h > 0.84 and 0.86 or 0.40 + (h - 0.5) * 0.22)
  end
  if entry.g or tool == 7 then
    if COL_GLIT == nil then
      COL_GLIT = false
      local ok, gd = pcall(love.image.newImageData, "assets/beauty/glitter.png")
      if ok and gd and gd.getDimensions then
        local gw, gh = gd:getDimensions()
        if gw == 256 and gh == 256 then COL_GLIT = gd end
      end
    end
    local a = 0
    if COL_GLIT then local _, _, _, ga = COL_GLIT:getPixel(x % 256, y % 256); a = ga or 0
    else local hh = colHash(x, y); a = hh > 0.93 and 0.9 or hh > 0.85 and 0.4 or 0 end
    local k = math.min(1, a * (tool == 7 and 1.35 or 1.15))
    r, g, b = r + (1 - r) * k, g + (1 - g) * k, b + (1 - b) * k
  end
  return r, g, b
end
local function colFlood(data, sx, sy, entry, tool, line)
  local w, h = data:getDimensions(); line = line or data:clone()
  sx = math.max(0, math.min(w - 1, math.floor(sx))); sy = math.max(0, math.min(h - 1, math.floor(sy)))
  if colDark(line, sx, sy) then   -- sur un trait : la zone la plus proche
    local bx, by, bd
    for dy = -12, 12 do for dx = -12, 12 do
      local x, y, d = sx + dx, sy + dy, dx * dx + dy * dy
      if x >= 0 and x < w and y >= 0 and y < h and d <= 144 and (not bd or d < bd) and not colDark(line, x, y) then bx, by, bd = x, y, d end
    end end
    if not bx then return 0, sx, sy end
    sx, sy = bx, by
  end
  local seen, stack, top, n = { [sy * w + sx] = true }, { sy * w + sx }, 1, 0
  local edge = {}
  while top > 0 do
    local p = stack[top]; top = top - 1
    local x, y = p % w, math.floor(p / w)
    local r, g, b = DATA.colToolPixel(entry, tool, x, y); local L = line:getPixel(x, y)
    data:setPixel(x, y, r * L, g * L, b * L, 1); n = n + 1
    for i = 1, 4 do
      local nx, ny = x + (i == 1 and 1 or i == 2 and -1 or 0), y + (i == 3 and 1 or i == 4 and -1 or 0)
      if nx >= 0 and nx < w and ny >= 0 and ny < h then
        local q = ny * w + nx
        if not seen[q] then
          seen[q] = true
          if colDark(line, nx, ny) then edge[#edge + 1] = q else top = top + 1; stack[top] = q end
        end
      end
    end
  end
  for _, p in ipairs(edge) do   -- la couleur passe sous le bord du trait : plus de lisere blanc
    local x, y = p % w, math.floor(p / w); local r, g, b = DATA.colToolPixel(entry, tool, x, y); local L = line:getPixel(x, y)
    data:setPixel(x, y, r * L, g * L, b * L, 1)
  end
  return n, sx, sy
end
DATA.colFlood = colFlood
local function colLoad(i)
  local pg = COL_PAGES[i]
  local ok, data = pcall(love.image.newImageData, "assets/color/" .. pg.k .. ".png")
  if not ok then say("Ce dessin ne veut pas s'ouvrir…", 3); return end
  colG.page, colG.data, colG.mode = i, data, "draw"
  colG.line = data:clone()
  colG.cx, colG.cy = 240, 180
  S.coloring = S.coloring or {}
  for _, f in ipairs(S.coloring[pg.k] or {}) do
    if COL_COLORS[f.c] then colFlood(data, f.x, f.y, COL_COLORS[f.c], f.t or 2, colG.line) end
  end
  colG.image = love.graphics.newImage(data)
end
function startColoring()
  colG = { mode = "choose", sel = 1, color = 1, tool = 1, cx = 240, cy = 180 }
  scene = "coloring"
end
local function colPress(b)
  local g = colG; if not g then scene = place and "inside" or "world"; return end
  if g.mode == "choose" then
    if b == "dpleft" then g.sel = (g.sel - 2) % #COL_PAGES + 1
    elseif b == "dpright" then g.sel = g.sel % #COL_PAGES + 1
    elseif b == "dpup" then if g.sel > 3 then g.sel = g.sel - 3 end
    elseif b == "dpdown" then if g.sel + 3 <= #COL_PAGES then g.sel = g.sel + 3 else g.sel = #COL_PAGES end
    elseif b == "a" then colLoad(g.sel); tone(2)
    elseif b == "b" or b == "start" then scene = place and "inside" or "world" end
    return
  end
  if b == "b" then g.mode = "choose"; return end
  if b == "start" then scene = place and "inside" or "world"; return end
  local function setTool(t)
    if t == 8 and g.tool ~= 8 then g.keepTool, g.keepColor = g.tool, g.color end
    g.tool = t
    if t == 8 then g.color = COL_GOMME
    elseif g.color == COL_GOMME then g.color = g.keepColor or 1 end
    tone(1)
  end
  if b == "back" or b == "righttrigger" then setTool(g.tool % #COL_TOOLS + 1); return end
  if b == "lefttrigger" then setTool((g.tool - 2) % #COL_TOOLS + 1); return end
  if b == "x" then setTool(8); return end   -- X bleu : la gomme, comme avant
  if b == "leftshoulder" or b == "rightshoulder" or b == "y" then
    if g.tool == 8 then g.tool = g.keepTool or 2 end
    local dir = b == "leftshoulder" and -1 or b == "y" and 8 or 1
    g.color = DATA.nextColor(COL_COLORS, g.color, dir); tone(1); return
  end
  if b == "a" then
    if math.abs(axis("leftx")) > .5 or math.abs(axis("lefty")) > .5 then say("Arrête-toi, puis appuie sur A.", 2); return end   -- le joystick vise, il ne colorie jamais
    local n, fx, fy = colFlood(g.data, g.cx, g.cy, COL_COLORS[g.color], g.tool, g.line)
    if n > 0 then
      g.image = love.graphics.newImage(g.data); tone(3)
      local key = COL_PAGES[g.page].k
      S.coloring[key] = S.coloring[key] or {}
      local fills = S.coloring[key]
      fills[#fills + 1] = { x = fx, y = fy, c = g.color, t = g.tool }
      if #fills > 60 then table.remove(fills, 1) end
      saveGame()
      if #fills == 6 then say("Bravo ! Ton dessin devient très joli !", 4) end
    else say("Vise une zone blanche du dessin.", 2.2) end
  end
end
local function colUpdate(dt)
  local g = colG; if not g or g.mode ~= "draw" then return end
  local dx, dy = moveInput()
  g.cx = math.max(2, math.min(477, g.cx + dx * 200 * dt))
  g.cy = math.max(2, math.min(357, g.cy + dy * 200 * dt))
end
local function drawColoring()
  love.graphics.clear(0.9, 0.85, 0.97)
  local g = colG; if not g then return end
  love.graphics.setFont(fonts.l); love.graphics.setColor(0.78, 0.27, 0.48)
  love.graphics.printf("Dessins à colorier", 0, 12, W, "center")
  if g.mode == "choose" then
    local p0 = math.floor((g.sel - 1) / 6) * 6
    for i = 1, math.min(6, #COL_PAGES - p0) do
      local pg = COL_PAGES[p0 + i]
      local x, y = 70 + (i - 1) % 3 * 175, 84 + math.floor((i - 1) / 3) * 168
      local im = img("assets/color/" .. pg.k .. ".png")
      love.graphics.setColor(1, 1, 1); love.graphics.rectangle("fill", x, y, 160, 140, 12)
      if im then love.graphics.draw(im, x + 8, y + 6, 0, 144 / im:getWidth(), 108 / im:getHeight()) end
      love.graphics.setFont(fonts.m); love.graphics.setColor(PURPLE)
      love.graphics.printf(pg.n, x, y + 114, 160, "center")
      if p0 + i == g.sel then love.graphics.setColor(0.25, 0.7, 0.3); love.graphics.setLineWidth(5); love.graphics.rectangle("line", x - 3, y - 3, 166, 146, 12); love.graphics.setLineWidth(1) end
    end
    love.graphics.setFont(fonts.m); love.graphics.setColor(PURPLE)
    love.graphics.printf("Flèches : choisir    A : colorier    B : quitter", 0, H - 34, W, "center")
    return
  end
  -- page à colorier + palette
  love.graphics.setColor(1, 1, 1); love.graphics.rectangle("fill", 14, 62, 444, 338, 10)
  if g.image then love.graphics.draw(g.image, 16, 64, 0, 440 / 480, 334 / 360) end
  local px, py = 16 + g.cx * 440 / 480, 64 + g.cy * 334 / 360
  for k = 1, 2 do   -- un viseur vide au milieu : aucune couleur ne se pose avant A
    if k == 1 then love.graphics.setColor(1, 1, 1); love.graphics.setLineWidth(6) else love.graphics.setColor(0.2, 0.15, 0.3); love.graphics.setLineWidth(2) end
    love.graphics.circle("line", px, py, 8); love.graphics.line(px - 17, py, px - 8, py); love.graphics.line(px + 8, py, px + 17, py); love.graphics.line(px, py - 17, px, py - 8); love.graphics.line(px, py + 8, px, py + 17)
  end
  love.graphics.setLineWidth(1)
  DATA.toolIcon("assets/outils-coloriage.png", g.tool, px + 24, py - 24, 40)
  love.graphics.setFont(fonts.m); love.graphics.setColor(PURPLE)
  love.graphics.printf(COL_PAGES[g.page].n, 470, 60, 156, "center")
  local order = {}
  for _, i in ipairs(DATA.uniqueColors(COL_COLORS)) do if i ~= COL_GOMME then order[#order + 1] = i end end
  order[#order + 1] = COL_GOMME
  for pos, i in ipairs(order) do
    local cc = COL_COLORS[i]
    -- Bebelita : palette descendue un peu, aucun débordement en haut
    local x, y = 488 + (pos - 1) % 5 * 31, 102 + math.floor((pos - 1) / 5) * 27
    if i == COL_GOMME then
      -- la gomme de Bebelita en icone seule, sans texte
      DATA.toolIcon("assets/outils-coloriage.png", 8, x, y, 30)
    else DATA.ornateSwatch(x, y, 12.5, cc.c, cc.g) end
    local _, colCanon = DATA.uniqueColors(COL_COLORS)
    if i == (colCanon[g.color] or g.color) then love.graphics.setColor(0.25, 0.7, 0.3); love.graphics.setLineWidth(4); love.graphics.circle("line", x, y, 16.5); love.graphics.setLineWidth(1) end
  end
  -- outils de Bebelita : grille 4x2, outil choisi entoure en vert,
  -- son nom en gros dessous, pastilles ornees conservees au-dessus
  for i = 1, #COL_TOOLS do
    local x, y = 490 + (i - 1) % 4 * 40, 308 + math.floor((i - 1) / 4) * 38
    if i == g.tool then
      love.graphics.setColor(1, 1, 1); love.graphics.circle("fill", x, y, 19)
      love.graphics.setColor(0.25, 0.7, 0.3); love.graphics.setLineWidth(4)
      love.graphics.circle("line", x, y, 19); love.graphics.setLineWidth(1)
    end
    DATA.toolIcon("assets/outils-coloriage.png", i, x, y, i == g.tool and 38 or 32)
  end
  -- outils en icones seules, sans nom dessous (Bebelita) : l'outil
  -- choisi est entoure en vert et suit la visee sur le dessin
  love.graphics.setFont(fonts.m); love.graphics.setColor(PURPLE)
  love.graphics.printf("SELECT : outil", 462, 374, 172, "center")
  love.graphics.printf("L1/R1 : couleur", 462, 400, 172, "center")
  love.graphics.printf("X : gomme", 462, 426, 172, "center")
  love.graphics.printf("Croix : viser    A : remplir    B : dessins", 14, 424, 444, "center")
end
WAVE.OUTFITS, WAVE.colPress, WAVE.colUpdate, WAVE.drawColoring = OUTFITS, colPress, colUpdate, drawColoring
WAVE.startMirror, WAVE.mirPress, WAVE.drawMirror = startMirror, mirPress, drawMirror
end

do
-- ======================= décoration de la maison (web deco.js) =======================
-- Bebelita : « changer les coloris des meubles et des murs / sol et poser
-- des objets ». Emplacements, modèles (3 collections) et palette pastel du
-- web ; menu simple aux touches, aperçu en direct, choix sauvegardés.
local PAL = {
  { n = "Rose poudré", c = { 0.95, 0.74, 0.78 } }, { n = "Menthe", c = { 0.68, 0.83, 0.75 } },
  { n = "Bleu doux", c = { 0.74, 0.81, 0.95 } }, { n = "Soleil", c = { 0.97, 0.88, 0.54 } },
  { n = "Lilas", c = { 0.84, 0.74, 0.93 } }, { n = "Pêche", c = { 0.96, 0.80, 0.66 } },
  { n = "Crème", c = { 0.93, 0.91, 0.87 } }, { n = "Bleu gris", c = { 0.62, 0.75, 0.83 } },
  { n = "Corail", c = { 0.91, 0.63, 0.63 } }, { n = "Vert tendre", c = { 0.56, 0.73, 0.54 } },
  { n = "Sable", c = { 0.72, 0.60, 0.47 } }, { n = "Violet doux", c = { 0.44, 0.50, 0.66 } },
  -- Bebelita : plus de choix. Suite exacte de la palette deco du web
  -- (neutres, bois, pastels, vives des jeux pour enfants), puis les
  -- paillettes du web (g = true).
  { n = "", c = { 0.957, 0.937, 0.902 } },   { n = "", c = { 0.937, 0.894, 0.800 } },
  { n = "", c = { 0.878, 0.827, 0.737 } },   { n = "", c = { 0.839, 0.761, 0.604 } },
  { n = "", c = { 0.659, 0.604, 0.541 } },   { n = "", c = { 0.788, 0.788, 0.776 } },
  { n = "", c = { 0.290, 0.302, 0.314 } },   { n = "", c = { 0.180, 0.169, 0.165 } },
  { n = "", c = { 0.851, 0.725, 0.549 } },   { n = "", c = { 0.753, 0.541, 0.306 } },
  { n = "", c = { 0.478, 0.322, 0.200 } },   { n = "", c = { 0.420, 0.180, 0.133 } },
  { n = "", c = { 0.753, 0.392, 0.235 } },   { n = "", c = { 0.627, 0.322, 0.176 } },
  { n = "", c = { 0.831, 0.635, 0.227 } },   { n = "", c = { 0.753, 0.541, 0.180 } },
  { n = "", c = { 0.639, 0.706, 0.604 } },   { n = "", c = { 0.490, 0.518, 0.314 } },
  { n = "", c = { 0.243, 0.357, 0.227 } },   { n = "", c = { 0.184, 0.420, 0.439 } },
  { n = "", c = { 0.357, 0.498, 0.651 } },   { n = "", c = { 0.173, 0.243, 0.361 } },
  { n = "", c = { 0.851, 0.663, 0.651 } },   { n = "", c = { 0.431, 0.137, 0.208 } },
  { n = "", c = { 0.612, 0.482, 0.651 } },   { n = "", c = { 0.420, 0.298, 0.478 } },
  { n = "", c = { 1.000, 0.820, 0.863 } },   { n = "", c = { 1.000, 0.718, 0.773 } },
  { n = "", c = { 1.000, 0.855, 0.725 } },   { n = "", c = { 1.000, 0.898, 0.706 } },
  { n = "", c = { 1.000, 0.961, 0.729 } },   { n = "", c = { 0.886, 0.941, 0.796 } },
  { n = "", c = { 0.757, 0.882, 0.757 } },   { n = "", c = { 0.710, 0.918, 0.843 } },
  { n = "", c = { 0.682, 0.902, 0.902 } },   { n = "", c = { 0.741, 0.878, 0.996 } },
  { n = "", c = { 0.635, 0.769, 0.949 } },   { n = "", c = { 0.780, 0.808, 0.918 } },
  { n = "", c = { 0.843, 0.769, 0.941 } },   { n = "", c = { 0.878, 0.733, 0.894 } },
  { n = "", c = { 0.804, 0.706, 0.859 } },   { n = "", c = { 0.945, 0.796, 1.000 } },
  { n = "", c = { 0.902, 0.224, 0.275 } },   { n = "", c = { 1.000, 0.000, 0.431 } },
  { n = "", c = { 1.000, 0.365, 0.561 } },   { n = "", c = { 1.000, 0.498, 0.067 } },
  { n = "", c = { 1.000, 0.745, 0.043 } },   { n = "", c = { 1.000, 0.902, 0.000 } },
  { n = "", c = { 0.541, 0.788, 0.149 } },   { n = "", c = { 0.024, 0.839, 0.627 } },
  { n = "", c = { 0.000, 0.706, 0.847 } },   { n = "", c = { 0.227, 0.525, 1.000 } },
  { n = "", c = { 0.114, 0.247, 0.733 } },   { n = "", c = { 0.514, 0.220, 0.925 } },
  { n = "", c = { 0.608, 0.188, 1.000 } },   { n = "", c = { 0.710, 0.090, 0.620 } },
  { n = "", c = { 0.447, 0.035, 0.718 } },   { n = "", c = { 0.820, 0.000, 0.820 } },
  { n = "", c = { 0.831, 0.635, 0.227 }, g = true },   { n = "", c = { 1.000, 0.365, 0.561 }, g = true },
  { n = "", c = { 0.710, 0.090, 0.620 }, g = true },   { n = "", c = { 0.098, 0.827, 0.902 }, g = true },
  { n = "", c = { 0.788, 0.788, 0.776 }, g = true },   { n = "", c = { 0.902, 0.224, 0.275 }, g = true },
}
DATA.decoPAL = PAL
-- id, x, y (pied), largeur, inclinaison, hauteur relative, retourné, modèles, posé par défaut, retirable, nom
local SLOTS = {
  { "cuisson", 203, 605, 188, 1.5, 0.783, 0, { "cuisI2", "cuisI0", "cuisI1" }, 1, 0, "Cuisinière" },
  { "frigo", 331, 553, 96, 0, 1, 0, { "frigoI2", "frigoI0", "frigoI1" }, 0, 1, "Frigo" },
  { "meuble", 509, 559, 151, 1, 0.92, 1, { "rangeI2", "rangeI0", "rangeI1" }, 0, 1, "Meuble cuisine" },
  { "evier", 466, 584, 181, -2.5, 1.04, 1, { "planI2", "planI0", "planI1" }, 1, 0, "Évier cuisine" },
  { "meuble2", 669, 561, 151, 1, 0.91, 0, { "rangeI2", "rangeI0", "rangeI1" }, 0, 1, "Meuble cuisine 2" },
  { "lampeArc", 595, 564, 48, 0, 1, 1, { "ladI2", "ladI0", "ladI1" }, 0, 1, "Lampe arc" },
  { "coffre", 699, 231, 63, 0, 1.15, 0, { "tb3" }, 1, 0, "Coffre à jouets" },
  { "douche", 937, 590, 206, -5, 1.05, 0, { "dchI2", "dchI0", "dchI1" }, 1, 0, "Douche" },
  { "chev1", 771, 230, 56, -4, 1.071, 1, { "chevI2", "chevI0", "chevI1" }, 0, 1, "Table de nuit" },
  { "litE", 863, 283, 157, -1, 0.916, 1, { "litsI2", "litsI0", "litsI1" }, 1, 0, "Lit superposé" },
  { "table", 414, 712, 194, 1.5, 0.96, 0, { "tableI2", "tableI0", "tableI1" }, 1, 0, "Table à manger" },
  { "canapD", 667, 761, 206, 0, 1, 1, { "canapI2", "canapI0", "canapI1" }, 1, 0, "Canapé" },
  { "tbasse", 573, 819, 165, -0.5, 0.88, 0, { "tbI2", "tbI0", "tbI1" }, 1, 0, "Table basse" },
  { "lavabo", 1108, 600, 154, -8, 1.0, 1, { "lavI2", "lavI0", "lavI1" }, 1, 0, "Lavabo" },   -- aligne au mur, pieds au sol (retour Bebelita 2026-12-17)
  { "lampeTb", 547, 722, 29, 0, 1.03, 0, { "lpI2", "lpI0", "lpI1" }, 0, 1, "Lampe table" },
  { "wc", 1216, 613, 74, -3.5, 1, 0, { "wcI2", "wcI0", "wcI1" }, 1, 0, "Toilettes" },
  { "litP", 509, 297, 220, -4, 1, 1, { "litdI2", "litdI0", "litdI1" }, 1, 0, "Grand lit" },
  { "chev2", 629, 267, 54, -1.5, 1.082, 1, { "chevI2", "chevI0", "chevI1" }, 0, 1, "Table de nuit 2" },
  { "lampeLad", 947, 271, 40, 0, 1.03, 0, { "ladI2", "ladI0", "ladI1" }, 0, 1, "Lampe mezzanine" },
  { "lampeCh1", 770, 170, 28, 0, 1, 0, { "lpI2", "lpI0", "lpI1" }, 0, 1, "Lampe chevet" },
  { "lampeCh2", 625, 213, 28, 0, 1, 0, { "lpI2", "lpI0", "lpI1" }, 0, 1, "Lampe chevet 2" },
  { "appl0", 246, 385, 40, 5, 1.03, 0, { "appI2", "appI0", "appI1" }, 0, 1, "Applique cuisine" },
  { "appl1", 154, 417, 42, 5, 1.03, 0, { "appI2", "appI0", "appI1" }, 0, 1, "Applique mur" },
  { "appl3", 845, 428, 38, 5, 1.03, 0, { "appI2", "appI0", "appI1" }, 0, 1, "Applique salon" },
  { "appl4", 1240, 452, 38, 5, 1.03, 1, { "appI2", "appI0", "appI1" }, 0, 1, "Applique bain" },
  { "sus0", 326, 54, 62, 0, 1, 1, { "susI2", "susI0", "susI1" }, 0, 1, "Suspension chambre" },
  { "sus1", 1034, 53, 62, 0, 1, 0, { "susI2", "susI0", "susI1" }, 0, 1, "Suspension bain" },
}
DATA.decoSLOTS = SLOTS
local ROOMS = { "Chambre", "Salon", "Salle de bain" }
local function decoState()
  if not S then return nil end
  if type(S.deco) ~= "table" then S.deco = { slots = {}, rooms = {} } end
  S.deco.slots = S.deco.slots or {}; S.deco.rooms = S.deco.rooms or {}
  for _, q in ipairs(SLOTS) do
    if type(S.deco.slots[q[1]]) ~= "table" then S.deco.slots[q[1]] = { m = q[9], c = 0 } end
  end
  for r = 1, 3 do
    if type(S.deco.rooms[r]) ~= "table" then S.deco.rooms[r] = { mur = 0, sol = 0 } end
  end
  if type(S.deco.frames) ~= "table" then S.deco.frames = {} end
  if type(S.deco.own) ~= "table" then   -- les meubles a Myah : ceux du debut et tous ceux deja poses ; les autres s'achetent chez Trouvetout
    local own = {}
    for _, q in ipairs(SLOTS) do own[q[8][1]] = true; local m = S.deco.slots[q[1]].m or 0; if q[8][m] then own[q[8][m]] = true end end
    S.deco.own = own
  end
  return S.deco
end
DATA.decoState = decoState

-- Cadres aux murs (web HANG_SLOTS) : pas d'import d'image de l'appareil
-- (Bebelita), on y met les coloriages du jeu ou les tenues de Myah.
local FRAMES = {
  { id = "lit", n = "Cadre grand lit", shape = "portrait", cx = 485, cy = 95, w = 50 },
  { id = "m1", n = "Cadre salon fond", shape = "ovale", cx = 418, cy = 330, w = 42 },
  { id = "m2", n = "Cadre salon cuisine", shape = "coeur", cx = 340, cy = 333, w = 52 },
}
local FRAME_PAGES = { { "cygne", "Coloriage cygne" }, { "tortue", "Coloriage tortue" }, { "chat", "Coloriage Sukah" }, { "papillon", "Coloriage papillon" }, { "poisson", "Coloriage poisson" } }
local FRAME_COLS = {
  { c = { 0.98, 0.62, 0.78 } }, { c = { 0.92, 0.35, 0.35 } }, { c = { 0.98, 0.62, 0.3 } }, { c = { 0.99, 0.85, 0.4 } },
  { c = { 0.55, 0.92, 0.72 } }, { c = { 0.4, 0.75, 0.45 } }, { c = { 0.55, 0.78, 0.98 } }, { c = { 0.78, 0.66, 0.95 } },
  { c = { 0.62, 0.45, 0.32 } }, { c = { 1, 1, 1 } },
  { c = { 1.000, 0.820, 0.863 } },
  { c = { 1.000, 0.898, 0.706 } },
  { c = { 1.000, 0.961, 0.729 } },
  { c = { 0.886, 0.941, 0.796 } },
  { c = { 0.710, 0.918, 0.843 } },
  { c = { 0.741, 0.878, 0.996 } },
  { c = { 0.780, 0.808, 0.918 } },
  { c = { 0.878, 0.733, 0.894 } },
  { c = { 0.902, 0.224, 0.275 } },
  { c = { 1.000, 0.000, 0.431 } },
  { c = { 1.000, 0.498, 0.067 } },
  { c = { 1.000, 0.902, 0.000 } },
  { c = { 0.541, 0.788, 0.149 } },
  { c = { 0.024, 0.839, 0.627 } },
  { c = { 0.000, 0.706, 0.847 } },
  { c = { 0.514, 0.220, 0.925 } },
  { c = { 0.553, 0.431, 0.388 } },
  { c = { 0.741, 0.741, 0.741 } },
  { c = { 0.129, 0.129, 0.129 } },
  { c = { 0.831, 0.635, 0.227 }, g = true },
  { c = { 1.000, 0.365, 0.561 }, g = true },
  { c = { 0.710, 0.090, 0.620 }, g = true },
  { c = { 0.098, 0.827, 0.902 }, g = true },
  { c = { 0.788, 0.788, 0.776 }, g = true },
  { c = { 0.902, 0.224, 0.275 }, g = true },
}
local frameCache = {}
local function frameContentName(v)
  if not v or v < 1 then return "cadre vide" end
  if v <= #FRAME_PAGES then return FRAME_PAGES[v][2] end
  if v == #FRAME_PAGES + 1 then return "Myah, tenue du vestiaire" end
  if v == #FRAME_PAGES + 2 then return "Myah, portrait du jeu beauté" end
  return "cadre vide"
end
local function coloredPage(k)
  local fills = (S and S.coloring and S.coloring[k]) or {}
  local last = fills[#fills]
  local key = k .. ":" .. #fills .. ":" .. (last and (last.c .. "/" .. (last.t or 2) .. "/" .. last.x .. "/" .. last.y) or "-")
  if frameCache[key] ~= nil then return frameCache[key] end
  local result = false
  if love.image and love.image.newImageData then
    local ok, data = pcall(love.image.newImageData, "assets/color/" .. k .. ".png")
    if ok and data then
      local w, h = data:getDimensions()
      local line = data:clone()
      for _, f in ipairs(fills) do
        local entry = FRAME_COLS[f.c]
        if entry and entry.c then DATA.colFlood(data, f.x, f.y, entry, f.t or 2, line) end
      end
      local ok2, im = pcall(love.graphics.newImage, data)
      if ok2 then result = im end
    end
  end
  frameCache[key] = result
  return result
end
local function drawFrame(fr, ox, oy, sc)
  local st = decoState(); if not st then return end
  local v = st.frames[fr.id] or 0
  local fim = img("assets/cadres/" .. fr.shape .. ".png"); if not fim then return end
  local w = fr.w * sc; local h = w * fim:getHeight() / fim:getWidth()
  local cx, cy = ox + fr.cx * sc, oy + fr.cy * sc
  if v >= 1 then
    love.graphics.stencil(function()
      if fr.shape == "portrait" then love.graphics.rectangle("fill", cx - w * 0.30, cy - h * 0.32, w * 0.60, h * 0.62)
      else love.graphics.ellipse("fill", cx, cy, w * 0.32, h * 0.34) end
    end, "replace", 1)
    love.graphics.setStencilTest("greater", 0)
    love.graphics.setColor(1, 0.99, 0.95); love.graphics.rectangle("fill", cx - w / 2, cy - h / 2, w, h)
    if v <= #FRAME_PAGES then
      local im = coloredPage(FRAME_PAGES[v][1]) or img("assets/color/" .. FRAME_PAGES[v][1] .. ".png")
      if im then
        local s2 = math.max(w / im:getWidth(), h / im:getHeight())
        love.graphics.setColor(1, 1, 1)
        love.graphics.draw(im, cx, cy, 0, s2, s2, im:getWidth() / 2, im:getHeight() / 2)
      end
    elseif v == #FRAME_PAGES + 1 then
      -- tenue du vestiaire dans le cadre (pas d'import d'image de l'appareil)
      love.graphics.setColor(0.99, 0.91, 0.95); love.graphics.rectangle("fill", cx - w / 2, cy - h / 2, w, h)
      local hh = h * 0.96
      DATA.drawVestiaire(cx - hh * 312 / 468 / 2, cy - hh / 2, hh)
    elseif v == #FRAME_PAGES + 2 then
      -- portrait du jeu beauté dans le cadre
      local ww = w * 0.92
      DATA.drawBeauty(cx - ww / 2, cy - ww * 383 / 390 / 2, ww)
    end
    love.graphics.setStencilTest()
  end
  love.graphics.setColor(1, 1, 1)
  love.graphics.draw(fim, cx - w / 2, cy - h / 2, 0, w / fim:getWidth(), h / fim:getHeight())
end
local function drawSlot(q, ox, oy, sc, av)   -- av : seulement ce qui est devant (lit superpose : montants, echelle, lit du haut)
  local st = decoState(); if not st then return end
  local cfg = st.slots[q[1]]; if not cfg or not cfg.m or cfg.m < 1 then return end
  local model = q[8][math.min(cfg.m, #q[8])]
  local im = img("assets/deco/m/" .. model .. ".png"); if not im then return end
  local tex = av and model .. "_f" or model
  if av then im = img("assets/deco/m/" .. tex .. ".png"); if not im then return end end
  local w = q[4] * sc * ((DATA.WM or {})[model] or 1)
  local h = w * im:getHeight() / im:getWidth() * q[6] * ((DATA.HM or {})[model] or 1)
  local sous = q[1] == "douche" and not DATA.vitre
  if sous then love.graphics.stencil(function() DATA.loftPoly(ox, oy, sc) end, "replace", 1); love.graphics.setStencilTest("equal", 0) end
  love.graphics.push()
  local dx, dy = model == "cuisI0" and 20 or 0, model == "cuisI0" and 14 or 0
  love.graphics.translate(ox + (q[2] + dx) * sc, oy + (q[3] + dy) * sc)
  if q[5] ~= 0 then love.graphics.shear(0, math.tan(math.rad(q[5]))) end
  love.graphics.scale(q[7] == 1 and -1 or 1, 1)
  love.graphics.setColor(1, 1, 1)
  love.graphics.draw(im, -w / 2, -h, 0, w / im:getWidth(), h / im:getHeight())
  if cfg.c and cfg.c >= 1 and PAL[cfg.c] then
    local ov = img("assets/deco/m/" .. tex .. "_c.png")
    if ov then
      local c = PAL[cfg.c].c
      love.graphics.setColor(c[1], c[2], c[3])
      love.graphics.draw(ov, -w / 2, -h, 0, w / ov:getWidth(), h / ov:getHeight())
      if PAL[cfg.c].g then DATA.glitterMask("assets/deco/m/" .. tex .. "_c.png", -w / 2, -h, w, h, PAL[cfg.c].c) end
    end
  end
  love.graphics.pop()
  if sous then love.graphics.setStencilTest() end
end
-- Myah dort dans le lit du bas : le devant du lit superpose repasse par-dessus elle
function DATA.bunkFront()
  if not place or place.id ~= "home" then return end
  for _, q in ipairs(DATA.decoSLOTS) do if q[1] == "litE" then drawSlot(q, 0, 0, place.W / 1376, true) end end
end
-- la couleur des draps du lit choisi (pour la couverture des dormeurs)
function DATA.litCouleur(key, x, y)
  local st = decoState(); local c = st and st.slots[key]; local id = key .. y .. "_" .. tostring(c and c.m) .. "_" .. tostring(c and c.c)
  DATA.litCol = DATA.litCol or {}
  if not DATA.litCol[id] then
    local col = { .86, .78, .92 }
    pcall(function()
      local cv = love.graphics.newCanvas(9, 9); local old = love.graphics.getCanvas()
      love.graphics.push("all"); love.graphics.reset(); love.graphics.setCanvas(cv); love.graphics.clear(0, 0, 0, 0)
      for _, q in ipairs(DATA.decoSLOTS) do if q[1] == key then drawSlot(q, 4 - x, 4 - y, 1) end end
      love.graphics.pop(); love.graphics.setCanvas(old)
      local d, r, g, b, n = cv:newImageData(), 0, 0, 0, 0
      for i = 0, 8 do for j = 0, 8 do local R, V, B, A = d:getPixel(i, j); if A > .8 then r, g, b, n = r + R, g + V, b + B, n + 1 end end end
      if n > 20 then col = { math.min(1, r / n * 1.12), math.min(1, g / n * 1.12), math.min(1, b / n * 1.12) } end
      cv:release(); d:release()
    end)
    DATA.litCol[id] = col
  end
  return DATA.litCol[id]
end
function DATA.litEchelle()   -- l'echelle et le montant du lit superpose passent devant le dormeur du haut
  local P = { { 896, 137, 902.3, 137, 902.3, 170, 896, 170 }, { 898.5, 166, 904.8, 166, 901.6, 190, 896, 240, 888, 268, 889.3, 250, 895.5, 190 } }
  love.graphics.stencil(function() for _, p in ipairs(P) do love.graphics.polygon("fill", p) end end, "replace", 1); love.graphics.setStencilTest("greater", 0)
  for _, q in ipairs(DATA.decoSLOTS) do if q[1] == "litE" then drawSlot(q, 0, 0, place.W / 1376) end end
  love.graphics.setStencilTest()
end
function DATA.bunkModel() local st = decoState(); local c = st and st.slots.litE; return c and c.m or 1 end
function DATA.loftPoly(ox, oy, sc) for _, P in ipairs(DATA.LOFT) do local t = {}; for i = 1, #P, 2 do t[i] = ox + P[i] * sc; t[i + 1] = oy + P[i + 1] * sc end; love.graphics.polygon("fill", t) end end
-- Profondeur chez Myah : ces meubles bas sont tries avec les personnages
-- (pied du personnage contre base du meuble), comme sur le web. Les autres
-- (frigo, lampes, douche, lits, coffre) restent au fond : jamais de tete
-- coupee, jamais Myah cachee sous la douche ou dans son lit.
DATA.HM = { dchI0 = 0.886, dchI1 = 0.886 }
DATA.WM = { cuisI0 = 0.867, planI0 = 0.549, frigoI0 = 0.881, rangeI0 = 0.952 }   -- collection bambou : largeurs du web
DATA.LOFT = { { 795, 300, 1000, 290, 1000, 408, 795, 335 }, { 1000, 290, 1290, 290, 1290, 361, 1113, 449, 1000, 408 } }
DATA.FG_SLOTS = { cuisson = true, evier = true, meuble = true, meuble2 = true,
  table = true, canapD = true, tbasse = true, lavabo = true, lampeArc = true, lampeTb = true }
-- Fermeture de la salle de bain : 1 = murs visibles, 0 = ouverte. Fondu doux.
function DATA.sdbShut()
  local want = (place and not place.up and DATA.sdbOn) and 0 or 1
  local now = love.timer.getTime()
  local last = DATA.sdbT or 0
  DATA.sdbT = now
  if not DATA.sdbV or now - last > 0.5 then DATA.sdbV = want
  else DATA.sdbV = DATA.sdbV + (want - DATA.sdbV) * math.min(1, (now - last) * 5) end
  return DATA.sdbV
end
-- La maison composée : murs et sols teintés, meubles posés, rambarde.
-- Coordonnées du web (1376x768), dessinée à l'échelle sc depuis (ox, oy).
-- skipFront : en jeu, les meubles de premier plan et la rambarde sont
-- dessines dans la liste triee par profondeur, pas ici.
function DATA.echelle(ox, oy, sc)
  local e = img("assets/deco/echelle.png")
  if e then love.graphics.setColor(1, 1, 1); love.graphics.draw(e, ox + 670 * sc, oy + 270 * sc, 0, 120 * sc / e:getWidth(), 330 * sc / e:getHeight()) end
end
function DATA.decoDrawHouse(ox, oy, sc, skipFront)
  local st = decoState()
  local base = img("assets/deco/base.jpg")
  if base then
    love.graphics.setColor(1, 1, 1)
    love.graphics.draw(base, ox, oy, 0, 1376 * sc / base:getWidth(), 768 * sc / base:getHeight())
  end
  if st then
    for r = 1, 3 do
      local room = st.rooms[r]
      for _, kind in ipairs({ "mur", "sol" }) do
        local ci = room[kind]
        if ci and ci >= 1 and PAL[ci] then
          local mask = img("assets/deco/" .. kind .. r .. ".png")
          if mask then
            local c = PAL[ci].c
            love.graphics.setColor(c[1], c[2], c[3])
            love.graphics.draw(mask, ox, oy, 0, 1376 * sc / mask:getWidth(), 768 * sc / mask:getHeight())
            if PAL[ci].g then DATA.glitterMask("assets/deco/" .. kind .. r .. ".png", ox, oy, 1376 * sc, 768 * sc, PAL[ci].c) end
          end
        end
      end
    end
  end
  for _, fr in ipairs(FRAMES) do drawFrame(fr, ox, oy, sc) end
  -- meubles du fond vers l'avant, comme le web (ordre des emplacements)
  for _, q in ipairs(SLOTS) do
    if q[3] < 400 and not (skipFront and DATA.FG_SLOTS[q[1]]) then drawSlot(q, ox, oy, sc) end
  end
  local ram = img("assets/deco/rambarde.png")
  if ram and not skipFront then
    love.graphics.setColor(1, 1, 1)
    love.graphics.draw(ram, ox, oy, 0, 1376 * sc / ram:getWidth(), 768 * sc / ram:getHeight())
  end
  for _, q in ipairs(SLOTS) do
    if q[3] >= 400 and not (skipFront and DATA.FG_SLOTS[q[1]] and not (q[1] == "lavabo" and DATA.sdbShut() > 0.01)) then drawSlot(q, ox, oy, sc) end
    if q[1] == "meuble2" then DATA.echelle(ox, oy, sc) end   -- l'echelle passe devant le buffet
  end
  if skipFront and DATA.sdbShut() > 0.01 then   -- salle de bain fermee : ses murs s'effacent quand Myah s'approche, comme le web
    local wall = img("assets/deco/sdb.png")
    if wall then love.graphics.setColor(1, 1, 1, DATA.sdbShut()); love.graphics.draw(wall, ox, oy, 0, 1376 * sc / wall:getWidth(), 768 * sc / wall:getHeight()) end
  end
  love.graphics.setColor(1, 1, 1)
end
-- Meubles de premier plan de la maison, tries par leur base (q[3]) avec
-- Myah et les habitants : derriere le canape ou la table, le meuble passe
-- par-dessus le bas du personnage ; devant, le personnage reste entier.
DATA.DFR = { dchI2 = { { 0, .12, .31, .3, .31, .8, 0, .66 }, { .51, .36, 1, .09, 1, .73, .51, .9 } }, dchI0 = { { 0, .2, .27, .3, .27, .87, 0, .76 }, { .74, .3, 1, .22, 1, .76, .74, .87 } }, dchI1 = { { 0, .18, .13, .22, .13, .82, 0, .76 }, { .57, .3, .9, .26, .9, .84, .57, .88 } } }
DATA.PIEDS = require("pieds")
function DATA.piedsDe(q)   -- la vraie ligne au sol du meuble, en biais comme son dessin : Myah passe devant ou derriere, jamais au travers
  local st = decoState(); local cfg = st and st.slots[q[1]]; if not cfg or not cfg.m or cfg.m < 1 then return nil end
  local model = q[8][math.min(cfg.m, #q[8])]; local P = DATA.PIEDS[model]; if not P then return nil end
  DATA.piedsC = DATA.piedsC or {}; local k = q[1] .. model; if DATA.piedsC[k] then return DATA.piedsC[k] end
  local im = img("assets/deco/m/" .. model .. ".png"); if not im then return nil end
  local sc = place.W / 1376; local w = q[4] * sc * ((DATA.WM or {})[model] or 1); local h = w * im:getHeight() / im:getWidth() * q[6] * ((DATA.HM or {})[model] or 1)
  local x0, y0 = (q[2] + (model == "cuisI0" and 20 or 0)) * sc, (q[3] + (model == "cuisI0" and 14 or 0)) * sc
  local L, t = {}, math.tan(math.rad(q[5]))
  for i = 1, #P, 2 do local x = (P[i] - 0.5) * w * (q[7] == 1 and -1 or 1); L[#L + 1] = { x0 + x, y0 - h + P[i + 1] * h + t * x } end
  table.sort(L, function(a, b) return a[1] < b[1] end)
  local l = {}; for _, p in ipairs(L) do l[#l + 1] = p[1]; l[#l + 1] = p[2] end
  local e = { false, l[1], y0 - h, l[#l - 1] - l[1], h, q[3], l }; DATA.piedsC[k] = e; return e
end
function DATA.fgAddHome(list)
  for _, q in ipairs(SLOTS) do
    if DATA.FG_SLOTS[q[1]] and not (q[1] == "lavabo" and DATA.sdbShut() > 0.01) then
      -- lavabo contre le mur : personne ne passe derriere, on est toujours devant
      list[#list + 1] = { y = q[1] == "lavabo" and 500 or q[1] == "lampeTb" and 819.5 or q[3], fg = DATA.piedsDe(q), f = function() drawSlot(q, 0, 0, place.W / 1376); if q[1] == "meuble2" then DATA.echelle(0, 0, place.W / 1376) end end }
    end
  end
  for _, q in ipairs(SLOTS) do
    if q[1] == "douche" and DATA.sdbShut() < 0.5 and player.y < q[3] and player.y > q[3] - 125 and math.abs(player.x - q[2]) < q[4] / 2 then
      local cfg = (decoState() or { slots = {} }).slots.douche
      local F = cfg and cfg.m and cfg.m >= 1 and DATA.DFR[q[8][math.min(cfg.m, #q[8])]]
      if F then list[#list + 1] = { y = q[3], f = function()   -- les vitres et panneaux de devant repassent sur Myah, comme le web
        local sc = place.W / 1376; local im = img("assets/deco/m/" .. q[8][math.min(cfg.m, #q[8])] .. ".png"); if not im then return end
        local w = q[4] * sc; local h = w * im:getHeight() / im:getWidth() * q[6] * (DATA.HM[q[8][math.min(cfg.m, #q[8])]] or 1); local x0, y0 = q[2] * sc - w / 2, q[3] * sc - h
        love.graphics.stencil(function() for _, P in ipairs(F) do local t = {}; for i = 1, #P, 2 do t[#t + 1] = x0 + P[i] * w; t[#t + 1] = y0 + P[i + 1] * h + math.tan(math.rad(q[5])) * (P[i] - 0.5) * w end; love.graphics.polygon("fill", t) end end, "replace", 1)
        if DATA.vitreSh == nil then local ok, s = pcall(love.graphics.newShader, "vec4 effect(vec4 c, Image t, vec2 tc, vec2 sc) { vec4 p = Texel(t, tc); if (p.a < 0.9) p.a *= 0.4; return p * c; }"); DATA.vitreSh = ok and s or false end
        love.graphics.stencil(function() DATA.loftPoly(0, 0, sc) end, "replace", 0, true); DATA.vitre = true; love.graphics.setStencilTest("greater", 0); if DATA.vitreSh then love.graphics.setShader(DATA.vitreSh) end; drawSlot(q, 0, 0, sc); DATA.vitre = nil; love.graphics.setShader(); love.graphics.setStencilTest(); love.graphics.setColor(1, 1, 1)
      end } end
    end
  end
  list[#list + 1] = { y = 440, f = function()   -- toute la rambarde, au-dessus de la salle de bain comprise
    local ram = img("assets/deco/rambarde.png")
    if ram then love.graphics.setColor(1, 1, 1); love.graphics.draw(ram, 0, 0, 0, 1376 * (place.W / 1376) / ram:getWidth(), 768 * (place.W / 1376) / ram:getHeight()) end
  end }
end
-- ---------- menu Décorer : le même écran que la Salle de beauté ----------
-- A la croix on va d'une case a l'autre, A met ce qui est choisi,
-- L1 / R1 changent de piece, B finit. L'image s'approche du meuble choisi.
local DM = { tab = 1, sel = { 1, 3, 3, 3, 1 }, cx = 0, cy = 0, w = {} }
local DTABS = {
  { n = "Cuisine", ic = "cuisI2", f = { 90, 330, 640, 380 }, o = { "cuisson", "evier", "frigo", "meuble", "meuble2", "appl1", "appl0" } },
  { n = "Salon", ic = "canapI2", f = { 60, 330, 760, 438 }, o = { "mur2", "sol2", "canapD", "table", "tbasse", "lampeArc", "lampeTb", "appl3" } },
  { n = "Chambre", ic = "litdI2", f = { 330, 0, 760, 330 }, o = { "mur1", "sol1", "litP", "litE", "chev2", "chev1", "coffre", "lampeCh2", "lampeCh1", "lampeLad", "sus0" } },
  { n = "Salle de bain", ic = "dchI2", f = { 790, 340, 560, 330 }, o = { "mur3", "sol3", "douche", "lavabo", "wc", "appl4", "sus1" } },
  { n = "Cadres", ic = "cadre", f = { 300, 30, 300, 360 }, o = { "lit", "m1", "m2" } },
}
local function decoObj(key)
  local kind, r = key:match("^(%a%a%a)(%d)$")
  if kind == "mur" or kind == "sol" then return { kind = kind, room = tonumber(r), n = (kind == "mur" and "Les murs" or "Le sol") } end
  for _, q in ipairs(SLOTS) do if q[1] == key then return { kind = "slot", q = q, n = q[11] } end end
  for _, fr in ipairs(FRAMES) do if fr.id == key then return { kind = "frame", fr = fr, n = fr.n } end end
end
for _, t in ipairs(DTABS) do for i, k in ipairs(t.o) do t.o[i] = decoObj(k) end end
local function decoCurObj() local t = DTABS[DM.tab]; return t.o[DM.sel[DM.tab]] or t.o[1] end
local function decoColorOf(it)
  local st = decoState(); if not st or it.kind == "frame" then return 0 end
  if it.kind == "slot" then return st.slots[it.q[1]].c or 0 end
  return st.rooms[it.room][it.kind] or 0
end
local function decoBuild()
  local st, w = decoState(), {}
  local X0, PW = 362, 264
  local it = decoCurObj()
  for i, o in ipairs(DTABS[DM.tab].o) do
    w[#w + 1] = { x = X0 + 22 + ((i - 1) % 6) * 44, y = 126 + math.floor((i - 1) / 6) * 44, s = 40, t = "obj", i = i, o = o, n = o.n, on = i == DM.sel[DM.tab] }
  end
  local two = #DTABS[DM.tab].o > 6
  local y0 = two and 224 or 190
  if it.kind == "slot" then
    local q, m = it.q, st.slots[it.q[1]].m or 0
    local l = {}
    if q[10] == 1 then l[1] = { v = 0, n = "Enlever" } end
    if #q[8] > 1 or q[10] == 1 then local reste
      for j = 1, #q[8] do if st.own[q[8][j]] then l[#l + 1] = { v = j, n = "Modèle " .. j } else reste = true end end
      if reste then l[#l + 1] = { v = -1, n = "Trouvetout" } end end
    for i, e in ipairs(l) do e.x, e.y, e.s, e.t, e.on = X0 + 33 + (i - 1) * 66, y0, 58, "mod", e.v == m; w[#w + 1] = e end
  elseif it.kind == "frame" then
    local v = st.frames[it.fr.id] or 0
    for j = 0, #FRAME_PAGES + 2 do
      w[#w + 1] = { x = X0 + 33 + (j % 4) * 66, y = y0 + 10 + math.floor(j / 4) * 68, s = 60, t = "page", v = j, on = j == v, n = j == 0 and "Rien" or frameContentName(j) }
    end
    DM.w = w; return w
  end
  local list = DATA.uniqueColors(PAL)
  local _, canon = DATA.uniqueColors(PAL)
  local cc = decoColorOf(it); cc = canon and canon[cc] or cc
  if not (it.kind == "slot" and (st.slots[it.q[1]].m or 0) < 1) then
    local sans = it.kind ~= "slot"
    local py, per = (it.kind == "slot" and not (#it.q[8] < 2)) and y0 + 48 or y0 - 14, 12
    if sans then py = y0 - 8 end
    local big = sans and 10 or per; local step = PW / big
    for i = 0, #list do
      local c = i == 0 and 0 or list[i]
      w[#w + 1] = { x = X0 + step / 2 + (i % big) * step, y = py + math.floor(i / big) * math.min(step, 24), s = sans and 21 or 18, t = "col", c = c, on = c == cc, n = c == 0 and "Sans couleur" or "Couleur" }
    end
  end
  DM.w = w
  return w
end
local function decoCur()
  local best, bd = nil, 1e9
  for _, e in ipairs(DM.w) do local d = (e.x - DM.cx) ^ 2 + (e.y - DM.cy) ^ 2; if d < bd then best, bd = e, d end end
  return best
end
local function decoGoto(e) if e then DM.cx, DM.cy = e.x, e.y end end
local function decoHome() for _, e in ipairs(decoBuild()) do if e.t == "obj" and e.on then decoGoto(e) end end end
local function decoMove(dx, dy)
  local c = decoCur(); if not c then return end
  local best, bd = nil, 1e9
  for _, e in ipairs(DM.w) do
    local ex, ey, d = e.x - c.x, e.y - c.y, nil
    if dx ~= 0 then if ex * dx > 3 and math.abs(ey) < 6 then d = math.abs(ex) end
    elseif ey * dy > 6 then d = math.abs(ey) * 4 + math.abs(ex) end
    if d and d < bd then best, bd = e, d end
  end
  if not best and dx ~= 0 then   -- bout de ligne : on repart de l'autre cote
    for _, e in ipairs(DM.w) do if math.abs(e.y - c.y) < 6 and e ~= c then local d = (e.x - c.x) * dx; if d < bd then best, bd = e, d end end end
  end
  if best then decoGoto(best); tone(1) end
end
function WAVE.startDeco() DM.tab = 1; DM.v = nil; scene = "deco"; decoHome() end
function WAVE.decoPress(b)
  decoBuild()
  if b == "b" or b == "start" then saveGame(); scene = place and "inside" or "world"; say("Ta maison est jolie !", 2.5)
  elseif b == "leftshoulder" or b == "rightshoulder" then
    DM.tab = (DM.tab - 1 + (b == "rightshoulder" and 1 or -1)) % #DTABS + 1; decoHome(); tone(1)
  elseif b == "dpup" then decoMove(0, -1)
  elseif b == "dpdown" then decoMove(0, 1)
  elseif b == "dpleft" then decoMove(-1, 0)
  elseif b == "dpright" then decoMove(1, 0)
  elseif b == "a" then
    local e, st, it = decoCur(), decoState(), decoCurObj(); if not e or not st then return end
    if e.t == "obj" then DM.sel[DM.tab] = e.i; tone(1); decoBuild(); return end
    if e.t == "mod" and e.v == -1 then saveGame(); DATA.trouveOpen("deco"); return end
    if e.t == "mod" then st.slots[it.q[1]].m = e.v
    elseif e.t == "page" then st.frames[it.fr.id] = e.v
    elseif it.kind == "slot" then st.slots[it.q[1]].c = e.c
    else st.rooms[it.room][it.kind] = e.c end
    saveGame(); tone(3); decoBuild()
  end
end
local function decoFocus(it)   -- la partie de la maison montree a gauche : x, y, largeur
  local bw, bh = 336, 330
  local cx, cy, vw
  if it.kind == "slot" then
    local q = it.q; local im = img("assets/deco/m/" .. q[8][math.max(1, math.min((decoState().slots[q[1]] or {}).m or 1, #q[8]))] .. ".png")
    local h = im and q[4] * im:getHeight() / im:getWidth() * q[6] or q[4]
    cx, cy, vw = q[2], q[3] - h / 2, math.max(300, q[4] * 1.9, h * 1.9)
  elseif it.kind == "frame" then cx, cy, vw = it.fr.cx, it.fr.cy, 240
  else local f = DTABS[DM.tab].f; cx, cy, vw = f[1] + f[3] / 2, f[2] + f[4] / 2, math.max(f[3], f[4] * bw / bh) end
  vw = math.min(vw, 768 * bw / bh); local vh = vw * bh / bw
  return math.max(0, math.min(1376 - vw, cx - vw / 2)), math.max(0, math.min(768 - vh, cy - vh / 2)), vw
end
-- le contour jaune de l'objet choisi : sa silhouette jaune tout autour, puis l'objet par-dessus
function DATA.decoOutline(it, ox, oy, sc)
  if DATA.jauneSh == nil then
    local ok, sh = pcall(love.graphics.newShader, "vec4 effect(vec4 c, Image t, vec2 tc, vec2 sc) { return vec4(1.0, 0.84, 0.05, step(0.35, Texel(t, tc).a)); }")
    DATA.jauneSh = ok and sh or false
  end
  if not DATA.jauneSh then return false end
  local st = decoState(); local cfg, keep, draw
  if it.kind == "slot" then
    cfg = st.slots[it.q[1]]; if not cfg or (cfg.m or 0) < 1 then return false end
    draw = function(dx, dy) drawSlot(it.q, ox + dx, oy + dy, sc) end
  else
    draw = function(dx, dy, plain)
      if plain then drawFrame(it.fr, ox, oy, sc); return end
      local im = img("assets/cadres/" .. it.fr.shape .. ".png"); if not im then return end
      local w = it.fr.w * sc; local h = w * im:getHeight() / im:getWidth()
      love.graphics.draw(im, ox + it.fr.cx * sc - w / 2 + dx, oy + it.fr.cy * sc - h / 2 + dy, 0, w / im:getWidth(), h / im:getHeight())
    end
  end
  local r = 3 + math.abs(math.sin(love.timer.getTime() * 3)) * 1.5
  if cfg then keep = cfg.c; cfg.c = 0 end
  love.graphics.setColor(1, 1, 1); love.graphics.setShader(DATA.jauneSh)
  for i = 0, 15 do draw(math.cos(i * math.pi / 8) * r, math.sin(i * math.pi / 8) * r) end
  love.graphics.setShader()
  if cfg then cfg.c = keep end
  love.graphics.setColor(1, 1, 1); draw(0, 0, true)
  love.graphics.setColor(1, 1, 1)
  return true
end
function WAVE.drawDeco()
  local lg = love.graphics
  local PLUM, PINK = { 0.42, 0.18, 0.39 }, { 0.80, 0.18, 0.50 }
  local w = decoBuild(); local cur, it, st = decoCur(), decoCurObj(), decoState()
  lg.clear(0.29, 0.20, 0.36)
  lg.setColor(1, 0.969, 0.984); lg.rectangle("fill", 4, 4, 632, 472, 18)
  lg.setColor(0.992, 0.890, 0.945); lg.rectangle("fill", 4, 4, 632, 42, 18); lg.rectangle("fill", 4, 26, 632, 20)
  lg.setColor(0.910, 0.706, 0.831); lg.setLineWidth(3); lg.rectangle("line", 4, 4, 632, 472, 18); lg.setLineWidth(1)
  lg.setFont(fonts.b); lg.setColor(0.541, 0.227, 0.471); lg.printf("Ma maison", 4, 9, 632, "center")
  -- la maison, de pres, en glissant doucement vers le meuble choisi
  local PX, PY, PWI, PH = 14, 54, 336, 330
  local x, y, vw = decoFocus(it)
  if DM.v then local k = 0.16; DM.v = { DM.v[1] + (x - DM.v[1]) * k, DM.v[2] + (y - DM.v[2]) * k, DM.v[3] + (vw - DM.v[3]) * k } else DM.v = { x, y, vw } end
  local sc = PWI / DM.v[3]; local ox, oy = PX - DM.v[1] * sc, PY - DM.v[2] * sc
  lg.setScissor(PX, PY, PWI, PH)
  lg.setColor(0.1, 0.12, 0.16); lg.rectangle("fill", PX, PY, PWI, PH)
  DATA.decoDrawHouse(ox, oy, sc)
  if it.kind == "slot" or it.kind == "frame" then   -- une petite fleche au-dessus du meuble choisi
    local tx, ty
    if it.kind == "frame" then tx, ty = it.fr.cx, it.fr.cy - it.fr.w * 0.75
    else local q = it.q; local im = img("assets/deco/m/" .. q[8][math.max(1, math.min(st.slots[q[1]].m or 1, #q[8]))] .. ".png")
      tx, ty = q[2], q[3] - (im and q[4] * im:getHeight() / im:getWidth() * q[6] or q[4]) end
    tx, ty = ox + tx * sc, math.max(PY + 26, oy + ty * sc - 4 - math.abs(math.sin(love.timer.getTime() * 3)) * 6)
    if not DATA.decoOutline(it, ox, oy, sc) then
    lg.setColor(1, 1, 1); lg.polygon("fill", tx - 13, ty - 17, tx + 13, ty - 17, tx, ty + 2)
    lg.setColor(PINK); lg.polygon("fill", tx - 9, ty - 15, tx + 9, ty - 15, tx, ty - 2)
    end
  end
  lg.setScissor()
  lg.setColor(0.910, 0.706, 0.831); lg.setLineWidth(2); lg.rectangle("line", PX, PY, PWI, PH, 8); lg.setLineWidth(1)
  local function pic(path, x0, y0, size)
    local im = img(path); if not im then return end
    local s = size / math.max(im:getWidth(), im:getHeight())
    lg.setColor(1, 1, 1); lg.draw(im, x0, y0, 0, s, s, im:getWidth() / 2, im:getHeight() / 2)
  end
  for i, t in ipairs(DTABS) do
    local x1 = 362 + (i - 1) * 53
    lg.setColor(0.878, 0.761, 0.847); lg.rectangle("fill", x1, 56, 50, 44, 12)
    if i == DM.tab then lg.setColor(0.973, 0.733, 0.851) else lg.setColor(1, 1, 1) end
    lg.rectangle("fill", x1, 54, 50, 44, 12)
    pic(t.ic == "cadre" and "assets/cadres/coeur.png" or "assets/deco/m/" .. t.ic .. ".png", x1 + 25, 76, 38)
  end
  for _, e in ipairs(w) do
    local h = e.s / 2
    if e.t == "col" then
      if e.c == 0 then pic("assets/beauty/ui/mi_none.png", e.x, e.y, e.s)
      else
        local ent = PAL[e.c]; local c = ent.c
        lg.setColor(1, 1, 1); lg.circle("fill", e.x, e.y, h + 1)
        lg.setColor(c[1], c[2], c[3]); lg.circle("fill", e.x, e.y, h - 0.5)
        if ent.g then DATA.glitterDots(e.x, e.y, h - 0.5, c) end
        lg.setColor(0.85, 0.72, 0.82); lg.circle("line", e.x, e.y, h + 1)
      end
      if e.on then lg.setColor(PINK); lg.setLineWidth(2.5); lg.circle("line", e.x, e.y, h + 2); lg.setLineWidth(1) end
    else
      if e.on then lg.setColor(0.973, 0.850, 0.918) else lg.setColor(0.953, 0.910, 0.984) end
      lg.rectangle("fill", e.x - h, e.y - h, e.s, e.s, 10)
      if e.on then lg.setColor(PINK); lg.setLineWidth(2.5) else lg.setColor(0.910, 0.800, 0.890); lg.setLineWidth(1.5) end
      lg.rectangle("line", e.x - h, e.y - h, e.s, e.s, 10); lg.setLineWidth(1)
      local o = e.o
      if e.t == "mod" and e.v == 0 or e.t == "page" and e.v == 0 then pic("assets/beauty/ui/mi_none.png", e.x, e.y, e.s * 0.6)
      elseif e.t == "mod" and e.v == -1 then pic("assets/tel/trouvetout.png", e.x, e.y, e.s - 8)
      elseif e.t == "mod" then pic("assets/deco/m/" .. it.q[8][e.v] .. ".png", e.x, e.y, e.s - 8)
      elseif e.t == "page" then
        if e.v <= #FRAME_PAGES then pic("assets/color/" .. FRAME_PAGES[e.v][1] .. ".png", e.x, e.y, e.s - 10)
        else pic("assets/beauty/ui/" .. (e.v == #FRAME_PAGES + 1 and "mi_dress" or "mi_palette") .. ".png", e.x, e.y, e.s - 10) end
      elseif o.kind == "slot" then
        local m = st.slots[o.q[1]].m or 0
        pic("assets/deco/m/" .. o.q[8][math.max(1, math.min(m, #o.q[8]))] .. ".png", e.x, e.y, e.s - 6)
      elseif o.kind == "frame" then pic("assets/cadres/" .. o.fr.shape .. ".png", e.x, e.y, e.s - 6)
      else   -- mur : lambris debout ; sol : planches couchees, a la couleur choisie
        local ci = st.rooms[o.room][o.kind] or 0; local c = PAL[ci] and PAL[ci].c or (o.kind == "mur" and { 0.86, 0.78, 0.62 } or { 0.66, 0.52, 0.36 })
        lg.setColor(c[1], c[2], c[3])
        if o.kind == "mur" then
          lg.rectangle("fill", e.x - 14, e.y - 14, 28, 28, 3); lg.setColor(0.35, 0.25, 0.2, 0.55)
          for j = -1, 1 do lg.line(e.x + j * 7, e.y - 14, e.x + j * 7, e.y + 14) end
        else
          lg.polygon("fill", e.x - 16, e.y + 1, e.x, e.y - 10, e.x + 16, e.y + 1, e.x, e.y + 12); lg.setColor(0.3, 0.2, 0.15, 0.6)
          for j = 1, 3 do lg.line(e.x - 16 + j * 4, e.y + 1 - j * 2.75, e.x + j * 4, e.y + 12 - j * 2.75) end
        end
      end
    end
  end
  if cur then
    local p = 3 + math.abs(math.sin(love.timer.getTime() * 4)) * 1.5; local h = cur.s / 2 + p
    lg.setLineWidth(4); lg.setColor(0.45, 0.20, 0.75)
    if cur.t == "col" then lg.circle("line", cur.x, cur.y, h) else lg.rectangle("line", cur.x - h, cur.y - h, h * 2, h * 2, 12) end
    lg.setLineWidth(1)
  end
  lg.setFont(fonts.m); lg.setColor(PLUM)
  local name = cur and cur.t == "obj" and DTABS[DM.tab].n .. " : " .. cur.n or it.n .. " : " .. (cur and cur.n or "")
  if fonts.m:getWidth(name) > PWI then lg.setFont(fonts.s) end
  lg.printf(name, PX, PY + PH + 6, PWI, "center")
  lg.setColor(0.992, 0.890, 0.945); lg.rectangle("fill", 14, 427, 612, 40, 12)
  lg.setFont(fonts.s)
  local items = { { "L1 R1", "pièce" }, { "+", "bouger" }, { "A", "mettre" }, { "B", "fini" } }
  local tw = 0
  for _, i in ipairs(items) do i.w = math.max(28, fonts.s:getWidth(i[1]) + 14); tw = tw + i.w + 8 + fonts.s:getWidth(i[2]) end
  local gap = (590 - tw) / #items; local bx = 25 + gap / 2
  for _, i in ipairs(items) do
    if i[1] == "A" then lg.setColor(0.88, 0.25, 0.28) elseif i[1] == "B" then lg.setColor(0.93, 0.68, 0.10) else lg.setColor(0.55, 0.36, 0.72) end
    lg.rectangle("fill", bx, 433, i.w, 28, 14); lg.setColor(1, 1, 1)
    if i[1] == "+" then lg.rectangle("fill", bx + i.w / 2 - 3, 438, 6, 18, 1); lg.rectangle("fill", bx + i.w / 2 - 9, 444, 18, 6, 1)
    else lg.printf(i[1], bx, 436, i.w, "center") end
    lg.setColor(PLUM); lg.print(i[2], bx + i.w + 7, 436); bx = bx + i.w + 8 + fonts.s:getWidth(i[2]) + gap
  end
  lg.setColor(1, 1, 1)
end
WAVE.decoSel = function() return DM.sel[DM.tab] end
end

do

-- ======================= vague sûre : carte, carnet, journal, nouveaux jeux du coffre =======================
-- Écrans isolés, comme le coloriage : ils ne touchent ni au monde, ni aux quêtes.
local function waveBack() return place and "inside" or "world" end
local function wavePanel(x, y, w, h)
  love.graphics.setColor(1, 0.97, 0.9, 0.97); love.graphics.rectangle("fill", x, y, w, h, 14)
  love.graphics.setColor(0.6, 0.45, 0.75); love.graphics.setLineWidth(3); love.graphics.rectangle("line", x, y, w, h, 14); love.graphics.setLineWidth(1)
end
local function waveTitle(t)
  love.graphics.setFont(fonts.l); love.graphics.setColor(0.78, 0.27, 0.48)
  love.graphics.printf(t, 0, 6, W, "center")
end
local function waveFooter(t)
  love.graphics.setFont(fonts.m); love.graphics.setColor(0.36, 0.26, 0.5)
  love.graphics.printf(t, 0, H - 38, W, "center")
end
local function drawIconFit(path, x, y, w, h, alpha)
  local im = path and img(path)
  if not im then -- image absente : cadre visible, jamais un vide silencieux
    love.graphics.setColor(1, 0.97, 0.9, 0.9); love.graphics.rectangle("fill", x, y, w, h, 8)
    love.graphics.setColor(0.6, 0.45, 0.75); love.graphics.setLineWidth(2); love.graphics.rectangle("line", x, y, w, h, 8); love.graphics.setLineWidth(1)
    love.graphics.setFont(fonts.b); love.graphics.setColor(PURPLE); love.graphics.printf("?", x, y + h / 2 - 14, w, "center")
    return
  end
  local sc = math.min(w / im:getWidth(), h / im:getHeight())
  love.graphics.setColor(1, 1, 1, alpha or 1)
  love.graphics.draw(im, x + w / 2, y + h / 2, 0, sc, sc, im:getWidth() / 2, im:getHeight() / 2)
end

-- ---------- carte de l'île ----------
local MAP_LABELS = {
  home = { "Maison de Myah", -94, 14 }, care = { "Poste de soin", -58, 14 },
  hall = { "Comptoir", -40, -36 }, museum = { "Musée", -88, -28 },
  boat = { "Bateau", -36, 12 }, obs = { "Observatoire", -66, -50 }, ukai = { "Maison Ukaï", -52, 14 },
}
local function drawMap()
  love.graphics.clear(0.62, 0.82, 0.94)
  local kob = place and (place.id == "kobhak" or place.kob)
  waveTitle(kob and "Carte de l'île Kobhak" or "Carte de l'île du Cygne")
  local mx, my, mw, mh = 40, 66, 560, 313
  local im = img(kob and "assets/kobhak/kobhak_midi.jpg" or "assets/map.jpg")
  love.graphics.setColor(1, 1, 1); love.graphics.rectangle("fill", mx - 6, my - 6, mw + 12, mh + 12, 12)
  if im then love.graphics.setColor(1, 1, 1); love.graphics.draw(im, mx, my, 0, mw / im:getWidth(), mh / im:getHeight()) end
  local function toMap(x, y)
    if kob then return mx + x / 1375 * mw, my + y / 768 * mh end
    return mx + x / WORLD_W * mw, my + y / WORLD_H * mh
  end
  if kob then DATA.KO.map(toMap) end
  love.graphics.setFont(fonts.m)
  if kob then
    for _, lab in ipairs({ { "Le Ponton", 275, 612, -52, 10 }, { "Boutique", 365, 500, -40, 12 },
      { "Dispensaire", 495, 340, 8, -26 }, { "Potager", 690, 390, -42, 14 },
      { "Chez Okaï", 262, 312, -84, -42 }, { "Chez Tomba", 1038, 578, -30, 8 }, { "Phare", 1140, 152, -10, 8 }, { "Chez Nuna", 908, 165, -122, -16 } }) do
      local x, y = toMap(lab[2], lab[3])
      love.graphics.setColor(0.78, 0.27, 0.48); love.graphics.circle("fill", x, y, 5)
      love.graphics.setColor(1, 1, 1); love.graphics.circle("line", x, y, 5)
      local tw = fonts.m:getWidth(lab[1]) + 18
      love.graphics.setColor(1, 0.97, 0.9, 0.92); love.graphics.rectangle("fill", x + lab[4], y + lab[5], tw, 30, 15)
      love.graphics.setColor(PURPLE); love.graphics.printf(lab[1], x + lab[4], y + lab[5] + 5, tw, "center")
    end
  end
  for _, h in ipairs(DATA.houses) do if not kob and not h.sub then
    local x, y = toMap(h.door[1], h.door[2])
    local lab = MAP_LABELS[h.id]
    love.graphics.setColor(0.78, 0.27, 0.48); love.graphics.circle("fill", x, y, 5)
    love.graphics.setColor(1, 1, 1); love.graphics.circle("line", x, y, 5)
    if lab then
      local tw = fonts.m:getWidth(lab[1]) + 18
      love.graphics.setColor(1, 0.97, 0.9, 0.92); love.graphics.rectangle("fill", x + lab[2], y + lab[3], tw, 30, 15)
      love.graphics.setColor(PURPLE); love.graphics.printf(lab[1], x + lab[2], y + lab[3] + 5, tw, "center")
    end
  end end
  local px, py
  if kob and place.kob then px, py = toMap(place.door[1], place.door[2])
  elseif kob then px, py = toMap(player.x, player.y)
  elseif place then px, py = toMap(place.door[1], place.door[2]) else px, py = toMap(player.x, player.y) end
  local pulse = 11 + math.sin(love.timer.getTime() * 5) * 3
  love.graphics.setColor(0.98, 0.62, 0.78, 0.45); love.graphics.circle("fill", px, py, pulse + 7)
  love.graphics.setColor(0.92, 0.3, 0.5); love.graphics.circle("fill", px, py, 8)
  love.graphics.setColor(1, 1, 1); love.graphics.setLineWidth(3); love.graphics.circle("line", px, py, 8); love.graphics.setLineWidth(1)
  love.graphics.setFont(fonts.b); love.graphics.setColor(0.78, 0.27, 0.48)
  love.graphics.printf(place and ("Myah est dans : " .. place.name) or "Le point rose, c'est Myah !", 0, 392, W, "center")
  waveFooter("B : fermer la carte")
end

-- ---------- carnet nature ----------
WAVE.naturePage, WAVE.natureBack = 1, "world"
local function natureCats()
  local fish = {}
  for i, k in ipairs(FISH_KINDS) do fish[i] = { k = k, n = "Poisson " .. i, img = "assets/spr/" .. k .. ".png" } end
  local bflyNames = { "Papillon brun", "Papillon doré", "Papillon bleu", "Papillon lilas", "Papillon rose" }
  local bfly = {}
  for i = 0, 4 do bfly[#bfly + 1] = { k = "bfly" .. i, n = bflyNames[i + 1], img = "assets/spr/bfly" .. i .. ".png" } end
  local shells = {}
  for i = 0, 4 do shells[#shells + 1] = { k = "shell" .. i, n = "Coquillage " .. (i + 1), img = "assets/spr/shell" .. i .. ".png" } end
  local flowers = {}
  for i = 0, 9 do flowers[#flowers + 1] = { k = "flower" .. i, n = "Fleur " .. (i + 1), img = "assets/spr/flower" .. i .. ".png" } end
  return {
    { id = "fish", n = "Les poissons", hint = "Pêche au bord de l'eau, avec ta canne.", items = fish },
    { id = "bfly", n = "Les papillons", hint = "Attrape-les doucement avec ton filet, près des fleurs.", items = bfly },
    { id = "shell", n = "Les coquillages", hint = "Ramasse-les sur la plage, avec ton panier.", items = shells },
    { id = "flower", n = "Les fleurs", hint = "Cueille-les dans les jardins, avec ton panier.", items = flowers },
    { id = "tresor", n = "Crabes et trésors", hint = "Les crabes sont sur le sable. Les fruits, dans les arbres !", items = {
      { k = "crab", n = "Crabe", img = ICON.crab }, { k = "perle", n = "Perle", img = ICON.perle },
      { k = "coconut", n = "Noix de coco", img = ICON.coconut }, { k = "banana", n = "Bananes", img = ICON.banana },
      { k = "mango", n = "Mangues", img = ICON.mango } } },
    { id = "stk", n = "Mes stickers", coll = "stk", hint = "Toutes les 2 demandes, un sticker !", items = DATA.STK_REWARDS },
    { id = "tre", n = "Trésors rares", coll = "tre", hint = "Offerts parfois par les habitants.", items = DATA.TREASURES },
    { id = "kbt", n = "Trésors koalas", coll = "tre", hint = "Cuisine pour les habitants de l'île Koala !", items = DATA.KBT },
  }
end
local function natureCount(cat, key)
  ensureNature()
  return (S.nature[cat] and S.nature[cat][key]) or 0
end
local function collOwned(cat, id)
  local c = DATA.collState()
  return (cat == "stk" and c.stk[id]) or (cat == "tre" and c.tre[id]) or false
end
local function drawNature()
  love.graphics.clear(0.9, 0.94, 0.82)
  wavePanel(30, 3, W - 60, H - 6)
  local cats = natureCats()
  local cat = cats[WAVE.naturePage]
  local found = 0
  for _, it in ipairs(cat.items) do
    if cat.coll then if collOwned(cat.coll, it.id) then found = found + 1 end
    elseif natureCount(cat.id, it.k) > 0 then found = found + 1 end
  end
  waveTitle("Carnet nature")
  love.graphics.setFont(fonts.b); love.graphics.setColor(PURPLE)
  love.graphics.printf(cat.n .. "   " .. found .. " / " .. #cat.items, 30, 62, W - 60, "center")
  local cols = #cat.items > 10 and 4 or (#cat.items > 8 and 5 or math.max(1, math.min(4, #cat.items)))
  local rows = math.ceil(#cat.items / cols)
  local cw, ch = 112, rows > 2 and 94 or 112
  if #cat.items <= 4 then cw, ch = 140, 150 end   -- page stickers : grandes cases
  local x0 = (W - cols * cw) / 2
  for i, it in ipairs(cat.items) do
    local c, r = (i - 1) % cols, math.floor((i - 1) / cols)
    local x, y = x0 + c * cw, 104 + r * ch
    local n = cat.coll and (collOwned(cat.coll, it.id) and 1 or 0) or natureCount(cat.id, it.k)
    love.graphics.setColor(1, 1, 1, n > 0 and 0.95 or 0.55); love.graphics.rectangle("fill", x + 5, y, cw - 10, ch - 10, 12)
    drawIconFit(it.img, x + 12, y + 2, cw - 24, ch - 64, n > 0 and 1 or 0.22)
    love.graphics.setFont(cat.coll and fonts.s or fonts.m); love.graphics.setColor(n > 0 and PURPLE or { 0.45, 0.4, 0.52 })
    love.graphics.printf(n > 0 and it.n or (cat.coll and "À gagner" or "Pas vu"), x + 2, y + ch - 60, cw - 4, "center")
    if n > 0 and not cat.coll then
      love.graphics.setColor(0.2, 0.6, 0.3); love.graphics.setFont(fonts.b)
      love.graphics.printf("x " .. n, x + 14, y + ch - 32, cw - 14, "center"); DATA.checkMark(x + cw / 2 - 24, y + ch - 19, 9)
    elseif n > 0 then
      DATA.checkMark(x + cw - 24, y + 8, 9)
    end
  end
  love.graphics.setFont(fonts.m); love.graphics.setColor(PURPLE)
  love.graphics.printf(cat.hint, 30, H - 78, W - 60, "center")
  waveFooter("L1/R1 : onglet nature " .. WAVE.naturePage .. "/" .. #cats .. "    B : fermer")
end

-- ---------- journal de Myah ----------
WAVE.journalPage = 1
local function journalEntries()
  local e = {}
  e[#e + 1] = { t = "Bienvenue sur l'île !", d = isBalade() and "Myah se promène librement, à son rythme." or "Myah aide les habitants et cherche les 5 plumes de Gaïkin." }
  if DATA.feteOn and DATA.feteOn() and DATA.balFeteText then e[#e + 1] = { t = "Fête du Cygne", d = DATA.balFeteText() } end
  local texts = {
    rose = { "Miraaï, ma maman", "Le goûter de la fête, avec les noix de coco et le Maïmaïa." },
    bleu = { "Nijan, mon petit frère", "Les papillons pour son carnet." },
    soleil = { "Professeur Lulia", "Les fleurs pour le poste de soin." },
    toto = { "Zyno, le vieux pêcheur", "Les poissons et les crabes de la plage." },
    plume = { "Yulia, du musée", "Les mangues et les bananes du goûter." },
  }
  for _, id in ipairs(QUEST_ORDER) do
    local st = S.quest[id]
    local tt = texts[id]
    if st == "done" then
      e[#e + 1] = { t = "Fait : " .. tt[1], d = tt[2] .. (S.opened[id] and (isBalade() and " Petit coffre ouvert !" or " Plume retrouvée !") or " Un petit coffre scintille encore…") }
    elseif st == "active" then
      e[#e + 1] = { t = "En cours : " .. tt[1], d = "C'est en cours. Regarde ton bloc-notes avec R2." }
    elseif not isBalade() then
      e[#e + 1] = { t = "Plus tard : " .. tt[1], d = "Ce sera pour plus tard." }
    end
  end
  if S.chal then
    local c = S.chal
    e[#e + 1] = { t = "Défi de " .. DATA.CHAL_NAME[c.who], d = c.ask .. " (" .. math.min(c.got or 0, c.n) .. "/" .. c.n .. ")" .. (c.done and (isBalade() and " Réussi, quand tu veux !" or " Réussi : va le voir !") or (isBalade() and " Quand tu veux." or "")) }
  end
  if isBalade() then
    -- Balade : le journal ne parle que des services acceptes, en douceur.
    for _, idx in ipairs(DATA.sideBaladeList()) do
      local r = DATA.SIDE_REQ[idx]
      e[#e + 1] = { t = "Petit service accepté : " .. r.who, d = "Quand tu veux, rien ne presse. Regarde ton bloc-notes avec R2." }
    end
    if #DATA.sideBaladeList() == 0 and (DATA.sideState().nd or 0) > 0 then
      e[#e + 1] = { t = "Petits services", d = "Déjà " .. DATA.sideState().nd .. " petit(s) service(s) rendu(s) aux habitants !" }
    end
  else
    local sr3 = DATA.sideCur()
    if sr3 then
      e[#e + 1] = { t = "Petite demande du jour", d = sr3.who .. " a un petit service à te demander. Regarde ton bloc-notes avec R2." }
    elseif DATA.sideOn() and (DATA.sideState().nd or 0) > 0 then
      e[#e + 1] = { t = "Petites demandes", d = "Déjà " .. DATA.sideState().nd .. " petit(s) service(s) rendu(s) aux habitants !" }
    end
  end
  local total = 0
  ensureNature()
  for _, cat in pairs(S.nature) do for _, n in pairs(cat) do total = total + n end end
  e[#e + 1] = { t = "Mon carnet nature", d = total > 0 and ("Déjà " .. total .. " trésors de la nature collectionnés !") or "Pêche, cueille, ramasse… ton carnet va se remplir." }
  local cc = DATA.collState()
  local nStk = DATA.collCount(DATA.STK_REWARDS, cc.stk)
  local nTre = DATA.collCount(DATA.TREASURES, cc.tre)
  if nStk + nTre > 0 then
    e[#e + 1] = { t = "Stickers et trésors rares", d = nStk .. " sticker(s) sur " .. #DATA.STK_REWARDS .. ", " .. nTre .. " trésor(s) rare(s) sur " .. #DATA.TREASURES .. ". Regarde ton carnet nature !" }
  end
  e[#e + 1] = { t = "Les plumes de Gaïkin", d = S.plumes .. " plume" .. (S.plumes > 1 and "s" or "") .. " sur 5 retrouvée" .. (S.plumes > 1 and "s" or "") .. "." }
  return e
end
local function drawJournal()
  love.graphics.clear(0.94, 0.88, 0.98)
  wavePanel(50, 3, W - 100, H - 6)
  waveTitle("Journal de Myah")
  local e = journalEntries()
  -- chaque texte prend la place qu'il lui faut, et ce qui ne tient pas passe a la page suivante
  local P, y = { {} }, 0
  for _, q in ipairs(e) do
    local _, l = fonts.m:getWrap(q.d, W - 168); local h = 32 + #l * 26 + 16
    if y + h > 380 and #P[#P] > 0 then P[#P + 1] = {}; y = 0 end
    P[#P][#P[#P] + 1] = { q = q, y = 58 + y }; y = y + h
  end
  local pages = #P
  WAVE.journalPage = math.max(1, math.min(pages, WAVE.journalPage))
  for i, o in ipairs(P[WAVE.journalPage]) do
    if i > 1 then love.graphics.setColor(0.98, 0.9, 0.75, 0.9); love.graphics.rectangle("fill", 84, o.y - 6, W - 168, 2) end
    love.graphics.setFont(fonts.b); love.graphics.setColor(0.78, 0.27, 0.48)
    love.graphics.printf(o.q.t, 84, o.y, W - 168)
    love.graphics.setFont(fonts.m); love.graphics.setColor(PURPLE)
    love.graphics.printf(o.q.d, 84, o.y + 32, W - 168)
  end
  waveFooter("L1/R1 : page journal " .. WAVE.journalPage .. "/" .. pages .. "    B : fermer")
end

-- ---------- puzzle : les vrais puzzles du web, en pieces carrees ----------
-- Bebelita : les puzzles du jeu web (carte 12 pieces, cygne et colibri 24 pieces),
-- Bebelita : pieces carrees plates (pas de cubes 3D) : on prend une piece, on l'echange.
local PUZZLES = {
  { k = "carte", n = "La carte", img = "assets/puzzle/carte.jpg", cols = 4, rows = 3 },
  { k = "cygne", n = "Le cygne", img = "assets/puzzle/cygne.jpg", cols = 6, rows = 4 },
  { k = "colibri", n = "Le colibri", img = "assets/puzzle/colibri.jpg", cols = 6, rows = 4 },
  -- les puzzles du comptoir de Maimai (3 a 8 coquillages), dessins des livres
  { k = "pcygnes", px = 3, n = "Les cygnes", img = "assets/livres/canard_6.jpg", cols = 5, rows = 4, shop = true },
  { k = "pours", px = 4, n = "Les ours", img = "assets/livres/boucle_6.jpg", cols = 5, rows = 4, shop = true },
  { k = "pcochons", px = 5, n = "Les cochons", img = "assets/livres/cochons_3.jpg", cols = 5, rows = 4, shop = true },
  { k = "ptortue", px = 6, n = "La tortue", img = "assets/livres/tortue_6.jpg", cols = 5, rows = 4, shop = true },
  { k = "pnavet", px = 7, n = "Le navet", img = "assets/livres/navet_5.jpg", cols = 5, rows = 4, shop = true },
  { k = "pfleurs", px = 8, n = "Les fleurs", img = "assets/livres/chaperon_3.jpg", cols = 5, rows = 4, shop = true },
}
function PUZZLES.has(p) if not p.shop then return true end; local s = DATA.BR.st(); return s and s.puz and s.puz[p.k] and true or false end
local puzzleG, puzzleQuads = nil, {}
local function puzzleShuffle(g)
  local n = g.img.cols * g.img.rows
  repeat
    g.board = {}
    for i = 1, n do g.board[i] = i end
    for i = n, 2, -1 do local j = math.random(i); g.board[i], g.board[j] = g.board[j], g.board[i] end
    local displaced = 0
    for i = 1, n do if g.board[i] ~= i then displaced = displaced + 1 end end
    g.done = displaced == 0
  until displaced >= math.floor(n * 2 / 3)
  g.sel, g.cursor, g.moves = nil, 1, 0
end
local function startPuzzle()
  puzzleG = { mode = "choose", sel = 1 }
  scene = "puzzle"
end
function DATA.puzzleOpen() startPuzzle() end
function DATA.shells() return inv("shell") end
function DATA.puzzleList() local t = {}; for i = 4, #PUZZLES do t[#t + 1] = { img = PUZZLES[i].img, own = PUZZLES.has(PUZZLES[i]) } end return t end
PUZZLES.LV = { { 4, 3 }, { 5, 4 }, { 6, 5 } }   -- trois niveaux : 12, 20 ou 30 pieces
function DATA.puzzleShop()   -- acheter un puzzle au comptoir
  puzzleG = { mode = "choose", sel = 4, shop = true }
  for i = 4, #PUZZLES do if not PUZZLES.has(PUZZLES[i]) then puzzleG.sel = i; break end end
  scene = "puzzle"
end
local function puzzlePress(b)
  local g = puzzleG; if not g then scene = waveBack(); return end
  if g.mode == "choose" then
    g.sel = g.sel or 1
    if g.ask and b ~= "a" then if b == "b" then g.ask = nil; tone(1) end return end
    local lo = g.shop and 4 or 1; local n = #PUZZLES - lo + 1
    if b ~= "a" then g.msg = nil end
    if not g.shop and PUZZLES[g.sel].shop and (b == "leftshoulder" or b == "rightshoulder") then PUZZLES.lv = math.max(1, math.min(3, (PUZZLES.lv or 2) + (b == "leftshoulder" and -1 or 1))); tone(1); return end
    if b == "dpleft" or b == "dpup" then g.sel = (g.sel - lo - 1) % n + lo
    elseif b == "dpright" or b == "dpdown" then g.sel = (g.sel - lo + 1) % n + lo
    elseif b == "a" and g.shop then
      local p = PUZZLES[g.sel]
      if PUZZLES.has(p) then g.msg = "Tu as déjà ce puzzle, il est dans ton coffre à jouets."; tone(1)
      elseif DATA.BR.left() < 1 then g.msg = "Déjà 2 achats aujourd'hui. Reviens demain !"; tone(1)
      elseif inv("shell") < p.px then g.msg = "Il te faut " .. p.px .. " coquillages. Cherche sur la plage !"; tone(1)
      elseif not g.ask then g.ask, g.msg = true, nil; tone(2)   -- confirmer l'achat
      else
        g.ask = nil; S.inv.shell = inv("shell") - p.px; local s = DATA.BR.st(); s.achat = (s.achat or 0) + 1; s.puz = s.puz or {}; s.puz[p.k] = true
        saveGame(); tone(4); g.msg = "Merci ! Le puzzle t'attend dans ton coffre à jouets."
      end
    elseif b == "a" and not PUZZLES.has(PUZZLES[g.sel]) then g.msg = "Ce puzzle s'achète au comptoir de Maïmaï."; tone(1)
    elseif b == "a" then g.mode = "play"; local p = PUZZLES[g.sel]; g.img = p
      if p.shop then local l = PUZZLES.LV[PUZZLES.lv or 2]; g.img = { k = p.k, n = p.n, img = p.img, cols = l[1], rows = l[2], shop = true, qk = p.k .. l[1], st = "puzzle_" .. p.k .. "_" .. (PUZZLES.lv or 2) } end
      puzzleShuffle(g); tone(2)
    elseif b == "b" or b == "start" then if g.shop then DATA.JO.etal("puzzles") else scene = waveBack() end end
    return
  end
  if b == "b" or b == "start" then scene = waveBack(); return end
  if b == "x" then g.mode = "choose"; g.sel = 1; for i, p in ipairs(PUZZLES) do if p.k == g.img.k then g.sel = i end end; g.done = false; return end
  if g.done then if b == "a" then puzzleShuffle(g) end; return end
  local cols, rows = g.img.cols, g.img.rows
  local c, r = (g.cursor - 1) % cols, math.floor((g.cursor - 1) / cols)
  if b == "dpleft" then c = (c + cols - 1) % cols elseif b == "dpright" then c = (c + 1) % cols
  elseif b == "dpup" then r = (r + rows - 1) % rows elseif b == "dpdown" then r = (r + 1) % rows end
  g.cursor = r * cols + c + 1
  if b == "a" then
    if not g.sel then g.sel = g.cursor; tone(1)
    elseif g.sel == g.cursor then g.sel = nil
    else
      g.board[g.sel], g.board[g.cursor] = g.board[g.cursor], g.board[g.sel]
      g.sel = nil; g.moves = g.moves + 1; tone(2)
      local ok = true
      for i = 1, cols * rows do if g.board[i] ~= i then ok = false end end
      if ok then
        g.done = true; tone(4); if g.img.st then S.mini[g.img.st] = true end
        local best = S.mini["puzzle_best_" .. g.img.k]
        if not best or g.moves < best then S.mini["puzzle_best_" .. g.img.k] = g.moves end
        if not S.mini["puzzle_" .. g.img.k] then
          S.mini["puzzle_" .. g.img.k] = true; give("shell", 1); saveGame()
          say("Bravo ! Puzzle terminé ! +1 coquillage", 4)
        else saveGame(); say("Bravo ! Puzzle terminé en " .. g.moves .. " échanges !", 4) end
      end
    end
  end
end
function PUZZLES.Tick(x, y, r)   -- « a toi »
  love.graphics.setColor(0.25, 0.65, 0.3); love.graphics.circle("fill", x, y, r)
  love.graphics.setColor(1, 1, 1); love.graphics.setLineWidth(5); love.graphics.line(x - r * .5, y, x - r * .12, y + r * .4, x + r * .5, y - r * .4); love.graphics.setLineWidth(1)
end
function PUZZLES.Star(x, y, r, on)   -- doree = deja reussi
  local v = {}
  for i = 0, 9 do local a, q = -math.pi / 2 + i * math.pi / 5, i % 2 == 0 and r or r * .48; v[#v + 1] = x + math.cos(a) * q; v[#v + 1] = y + math.sin(a) * q end
  if on then love.graphics.setColor(1, 0.78, 0.2) else love.graphics.setColor(0.86, 0.83, 0.9) end
  for _, t in ipairs(love.math.triangulate(v)) do love.graphics.polygon("fill", t) end
  love.graphics.setColor(0.45, 0.3, 0.65, on and 1 or 0.5); love.graphics.setLineWidth(2); love.graphics.polygon("line", v); love.graphics.setLineWidth(1)
end
function PUZZLES.Pad(x, y)   -- la croix de direction
  love.graphics.setColor(0.36, 0.26, 0.5); love.graphics.rectangle("fill", x - 18, y - 6, 36, 12, 3); love.graphics.rectangle("fill", x - 6, y - 18, 12, 36, 3)
end
function PUZZLES.Cross(x, y, r)
  love.graphics.setColor(0.36, 0.26, 0.5); love.graphics.setLineWidth(5); love.graphics.line(x - r, y - r, x + r, y + r); love.graphics.line(x - r, y + r, x + r, y - r); love.graphics.setLineWidth(1)
end
function PUZZLES.Swap(x, y)   -- deux fleches : echanger
  love.graphics.setColor(0.36, 0.26, 0.5); love.graphics.setLineWidth(4)
  love.graphics.line(x - 14, y - 7, x + 8, y - 7); love.graphics.line(x - 8, y + 7, x + 14, y + 7); love.graphics.setLineWidth(1)
  love.graphics.polygon("fill", x + 16, y - 7, x + 6, y - 14, x + 6, y); love.graphics.polygon("fill", x - 16, y + 7, x - 6, y, x - 6, y + 14)
end
local function drawPuzzle()
  love.graphics.clear(0.9, 0.86, 0.97)
  local g = puzzleG; if not g then return end
  waveTitle(g.shop and "Les puzzles de Maïmaï" or g.mode == "choose" and "Les puzzles" or g.img.n)
  if g.mode == "choose" then
    love.graphics.setFont(fonts.m); love.graphics.setColor(PURPLE)
    local pg, np = math.floor((g.sel - 1) / 3), math.ceil(#PUZZLES / 3)
    local p0 = g.shop and 1 or 0
    if g.msg then love.graphics.printf(g.msg, 0, 58, W, "center")
    else for i = p0, np - 1 do   -- un point par page
      love.graphics.setColor(0.45, 0.3, 0.65, i == pg and 1 or 0.3); love.graphics.circle("fill", W / 2 + (i - (p0 + np - 1) / 2) * 30, 74, i == pg and 9 or 7)
    end end
    if g.shop then   -- ses coquillages, en haut a droite
      wavePanel(W - 108, 6, 98, 44); drawIconFit(ICON.shell, W - 100, 12, 32, 32)
      love.graphics.setFont(fonts.b); love.graphics.setColor(PURPLE); love.graphics.printf(inv("shell"), W - 64, 14, 46, "center")
    end
    for i = pg * 3 + 1, math.min(#PUZZLES, pg * 3 + 3) do
      local p = PUZZLES[i]
      local x, y, has = 24 + (i - 1 - pg * 3) * 204, 104, PUZZLES.has(p)
      love.graphics.setColor(1, 1, 1); love.graphics.rectangle("fill", x, y, 188, 238, 14)
      drawIconFit(p.img, x + 8, y + 10, 172, 130, (has or g.shop) and 1 or 0.4)
      love.graphics.setFont(fonts.b:getWidth(p.n) <= 176 and fonts.b or fonts.m); love.graphics.setColor(PURPLE)
      love.graphics.printf(p.n, x + 4, y + 146, 180, "center")
      if not has then   -- le prix
        drawIconFit(ICON.shell, x + 86, y + 188, 40, 40)
        love.graphics.setFont(fonts.l); love.graphics.setColor(PURPLE); love.graphics.printf(p.px, x + 44, y + 186, 40, "right")
      elseif g.shop then PUZZLES.Tick(x + 94, y + 208, 18)
      else
        local ok = S.mini["puzzle_" .. p.k]
        if p.shop then for q = 1, 3 do PUZZLES.Star(x + 54 + (q - 1) * 40, y + 208, 10 + q * 3, S.mini["puzzle_" .. p.k .. "_" .. q]) end
        else PUZZLES.Star(x + 94, y + 208, 19, ok) end
      end
      if i == g.sel then love.graphics.setColor(0.25, 0.7, 0.3); love.graphics.setLineWidth(5); love.graphics.rectangle("line", x - 3, y - 3, 194, 244, 14); love.graphics.setLineWidth(1) end
    end
    if not g.shop and PUZZLES[g.sel].shop then   -- le niveau : L1 / R1
      love.graphics.setFont(fonts.m); love.graphics.setColor(0.36, 0.26, 0.5); love.graphics.print("L1", 150, 370); love.graphics.print("R1", 462, 370)
      for q = 1, 3 do local on, x = q == (PUZZLES.lv or 2), 196 + (q - 1) * 86
        love.graphics.setColor(1, 1, 1, on and 1 or 0.5); love.graphics.rectangle("fill", x, 362, 76, 42, 21); love.graphics.setColor(0.25, 0.7, 0.3); if on then love.graphics.setLineWidth(4); love.graphics.rectangle("line", x, 362, 76, 42, 21); love.graphics.setLineWidth(1) end
        drawIconFit("assets/ui/mm/puz.png", x + 7, 368, 28, 28, on and 1 or 0.5)
        love.graphics.setFont(fonts.m); love.graphics.setColor(0.29, 0.16, 0.48, on and 1 or 0.6); love.graphics.print(PUZZLES.LV[q][1] * PUZZLES.LV[q][2], x + 40, 370) end
    end
    if g.ask then local p = PUZZLES[g.sel]; DATA.JO.confirm(p.img, p.n, "Tu veux acheter ce puzzle ?", p.px); return end
    PUZZLES.Pad(150, H - 34)
    DATA.btnBadge(270, H - 34, "A", 17)
    if g.shop then drawIconFit(ICON.shell, 294, H - 52, 36, 36) else drawIconFit("assets/ui/mm/puz.png", 292, H - 54, 40, 40) end
    DATA.btnBadge(420, H - 34, "B", 17); PUZZLES.Cross(456, H - 34, 10)
    return
  end
  local cols, rows = g.img.cols, g.img.rows
  local im = img(g.img.img)
  -- pieces carrees plates : cellule carree, plateau centre
  local cell = math.min(404 / cols, 252 / rows)
  local bw, bh = cell * cols, cell * rows
  local bx, by = 18 + (404 - bw) / 2, 86 + (252 - bh) / 2
  local cw, ch = cell, cell
  if im and not puzzleQuads[g.img.qk or g.img.k] then
    local qs, iw, ih = {}, im:getWidth(), im:getHeight()
    for i = 1, cols * rows do
      local c, r = (i - 1) % cols, math.floor((i - 1) / cols)
      qs[i] = love.graphics.newQuad(c * iw / cols, r * ih / rows, iw / cols, ih / rows, iw, ih)
    end
    puzzleQuads[g.img.qk or g.img.k] = qs
  end
  love.graphics.setColor(1, 1, 1); love.graphics.rectangle("fill", bx - 6, by - 6, bw + 12, bh + 12, 12)
  for i = 1, cols * rows do
    local c, r = (i - 1) % cols, math.floor((i - 1) / cols)
    local x, y = bx + c * cw, by + r * ch
    -- piece carree plate : image a plat, fin liseré, aucun effet cube
    if im and puzzleQuads[g.img.qk or g.img.k] then
      love.graphics.setColor(1, 1, 1)
      love.graphics.draw(im, puzzleQuads[g.img.qk or g.img.k][g.board[i]], x + 1, y + 1, 0, (cw - 2) / (im:getWidth() / cols), (ch - 2) / (im:getHeight() / rows))
    end
    love.graphics.setColor(0.45, 0.35, 0.6, 0.45); love.graphics.setLineWidth(1)
    love.graphics.rectangle("line", x + 1, y + 1, cw - 2, ch - 2)
    if g.board[i] == i and not g.done then love.graphics.setColor(0.25, 0.7, 0.3, 0.75); love.graphics.setLineWidth(3); love.graphics.rectangle("line", x + 3, y + 3, cw - 7, ch - 7, 6); love.graphics.setLineWidth(1) end
  end
  -- vert : bien placee ; violet : la ou on est ; orange : la piece prise. Par-dessus les autres pieces.
  local function cadre(i, r1, v1, b1, d)
    local x, y = bx + (i - 1) % cols * cw, by + math.floor((i - 1) / cols) * ch
    love.graphics.setColor(1, 1, 1); love.graphics.setLineWidth(9); love.graphics.rectangle("line", x + d, y + d, cw - 2 * d, ch - 2 * d, 7)
    love.graphics.setColor(r1, v1, b1); love.graphics.setLineWidth(5); love.graphics.rectangle("line", x + d, y + d, cw - 2 * d, ch - 2 * d, 7); love.graphics.setLineWidth(1)
  end
  if g.sel and not g.done then cadre(g.sel, 0.98, 0.55, 0.1, g.sel == g.cursor and 8 or 2) end
  if not g.done then cadre(g.cursor, 0.5, 0.2, 0.85, 1) end
  drawIconFit(g.img.img, 442, 90, 176, 124)   -- le modele
  local placed = 0
  for i = 1, cols * rows do if g.board[i] == i then placed = placed + 1 end end
  drawIconFit("assets/ui/mm/puz.png", 452, 232, 40, 40); PUZZLES.Swap(472, 300)
  love.graphics.setFont(fonts.b); love.graphics.setColor(PURPLE)
  love.graphics.print(placed .. " / " .. (cols * rows), 506, 238); love.graphics.print(g.moves, 506, 285)
  if g.done then
    PUZZLES.Star(530, 348, 26, true)
    DATA.btnBadge(130, H - 34, "A", 17); drawIconFit("assets/ui/mm/puz.png", 154, H - 54, 40, 40)
    DATA.btnBadge(290, H - 34, "X", 17)
    for q = 0, 2 do love.graphics.setColor(0.36, 0.26, 0.5); love.graphics.rectangle("fill", 316 + q * 17, H - 42, 13, 17, 3) end
    DATA.btnBadge(450, H - 34, "B", 17); PUZZLES.Cross(486, H - 34, 10)
  else
    PUZZLES.Pad(150, H - 34)
    DATA.btnBadge(270, H - 34, "A", 17)
    if g.sel then PUZZLES.Swap(312, H - 34) else drawIconFit("assets/ui/mm/puz.png", 292, H - 54, 40, 40) end
    DATA.btnBadge(420, H - 34, "B", 17); PUZZLES.Cross(456, H - 34, 10)
  end
end

-- ---------- solitaire des perles (version web : triangle de 15 trous, vraies images) ----------
local solitG
local SOLIT_DIRS = { { 0, 1 }, { 0, -1 }, { 1, 0 }, { -1, 0 }, { 1, 1 }, { -1, -1 } }
local function solitOk(r, c) return r >= 1 and r <= 5 and c >= 1 and c <= r end
local function solitReset(g)
  g.board, g.hist, g.sel, g.cursor, g.done, g.paid = {}, {}, nil, { 3, 2 }, false, false
  for r = 1, 5 do g.board[r] = {}; for c = 1, r do g.board[r][c] = math.random(1, 6) end end
  local holes = { { 1, 1 }, { 3, 2 }, { 5, 3 } }
  g.hole = g.hole and g.hole % 3 + 1 or math.random(3)   -- le trou de depart change aussi d'une partie a l'autre
  local h = holes[g.hole]; g.board[h[1]][h[2]] = 0
  g.cursor = { h[1], h[2] }
end
local function solitLeft(g)
  local n = 0; for r = 1, 5 do for c = 1, r do if g.board[r][c] > 0 then n = n + 1 end end end; return n
end
local function solitMovesFrom(g, r, c)
  local out = {}
  for _, d in ipairs(SOLIT_DIRS) do
    local mr, mc, tr, tc = r + d[1], c + d[2], r + 2 * d[1], c + 2 * d[2]
    if solitOk(tr, tc) and solitOk(mr, mc) and g.board[mr][mc] > 0 and g.board[tr][tc] == 0 then
      out[#out + 1] = { mr, mc, tr, tc }
    end
  end
  return out
end
local function solitAny(g)
  for r = 1, 5 do for c = 1, r do if g.board[r][c] > 0 and #solitMovesFrom(g, r, c) > 0 then return true end end end
  return false
end
-- Bebelita : comme aux dames, seules les perles deplacables sont
-- selectionnables, puis seules leurs zones d'arrivee valides.
local function solitPlayable(g)
  local out = {}
  if g.done then return out end
  if g.sel then
    for _, m in ipairs(solitMovesFrom(g, g.sel[1], g.sel[2])) do out[#out + 1] = { m[3], m[4] } end
  else
    for r = 1, 5 do for c = 1, r do
      if g.board[r][c] > 0 and #solitMovesFrom(g, r, c) > 0 then out[#out + 1] = { r, c } end
    end end
  end
  return out
end
local function solitSnap(g)
  local list = solitPlayable(g)
  if #list == 0 then return end
  for _, cell in ipairs(list) do if cell[1] == g.cursor[1] and cell[2] == g.cursor[2] then return end end
  g.cursor = { list[1][1], list[1][2] }
end
local function startSolitaire()
  solitG = {}; solitReset(solitG); solitSnap(solitG); scene = "solitaire"
end
local function solitPress(b)
  local g = solitG; if not g then scene = waveBack(); return end
  if b == "start" then scene = waveBack(); return end
  if b == "b" then
    if g.sel and not g.done then g.sel = nil; solitSnap(g); tone(1)
    else scene = waveBack() end
    return
  end
  if b == "y" then solitReset(g); solitSnap(g); tone(1); return end
  if b == "x" then
    local h = table.remove(g.hist)
    if h then g.board = h; g.sel, g.done = nil, false; solitSnap(g); tone(1) end
    return
  end
  if g.done then return end
  solitSnap(g)
  local dirs = { dpup = { 0, -1 }, dpdown = { 0, 1 }, dpleft = { -1, 0 }, dpright = { 1, 0 } }
  if dirs[b] then
    -- le curseur ne va que sur les options valides, dans la direction
    -- demandee (coordonnees ecran du triangle), avec retour de l'autre
    -- cote quand il n'y a plus d'option dans ce sens.
    local d, best, bs, wrap, ws = dirs[b], nil, 1e9, nil, 1e9
    local cx, cy = g.cursor[2] - (g.cursor[1] + 1) / 2, (g.cursor[1] - 1) * 0.89
    for _, cell in ipairs(solitPlayable(g)) do
      if cell[1] ~= g.cursor[1] or cell[2] ~= g.cursor[2] then
        local dx = (cell[2] - (cell[1] + 1) / 2) - cx
        local dy = (cell[1] - 1) * 0.89 - cy
        local along = dx * d[1] + dy * d[2]
        local score = math.abs(along) * 10 + math.abs(dx * d[2] - dy * d[1])
        if along > 0.01 and score < bs then bs, best = score, cell end
        if along < -0.01 and score < ws then ws, wrap = score, cell end
      end
    end
    best = best or wrap
    if best then g.cursor = { best[1], best[2] }; tone(1) end
    return
  end
  if b ~= "a" then return end
  local r, c = g.cursor[1], g.cursor[2]
  if not g.sel then
    -- le curseur est forcement sur une perle deplacable
    g.sel = { r, c }; solitSnap(g); tone(1); return
  end
  for _, m in ipairs(solitMovesFrom(g, g.sel[1], g.sel[2])) do
    if m[3] == r and m[4] == c then
      local copy = {}
      for rr = 1, 5 do copy[rr] = {}; for cc = 1, rr do copy[rr][cc] = g.board[rr][cc] end end
      g.hist[#g.hist + 1] = copy
      local col = g.board[g.sel[1]][g.sel[2]]
      g.board[g.sel[1]][g.sel[2]] = 0; g.board[m[1]][m[2]] = 0; g.board[r][c] = col
      g.sel = #solitMovesFrom(g, r, c) > 0 and { r, c } or nil
      tone(3)
      if not solitAny(g) then
        g.done, g.sel = true, nil
        local left = solitLeft(g)
        if left <= 3 and not g.paid then
          g.paid = true; give("shell", left == 1 and 5 or 2); saveGame()
          say(left == 1 and "Bravo ! Une seule perle ! +5 coquillages" or ("Très bien ! Il reste " .. left .. " perles. +2 coquillages"), 4.5)
        else say("Plus de saut possible. Réessaie !", 3.5) end
      else solitSnap(g) end   -- curseur sur la prochaine option valide
      return
    end
  end
  -- impossible en jeu guide : le curseur n'est que sur une arrivee valide
  solitSnap(g)
end
-- joystick : memes options valides que les fleches, avec repetition douce
local function solitUpdate(dt)
  local g = solitG; if not g or g.done then return end
  g.joyT = math.max(0, (g.joyT or 0) - dt)
  local jx, jy = axis("leftx"), axis("lefty")
  if math.abs(jx) < 0.55 and math.abs(jy) < 0.55 then g.joyT = 0; return end
  if g.joyT > 0 then return end
  g.joyT = 0.24
  if math.abs(jx) >= math.abs(jy) then solitPress(jx < 0 and "dpleft" or "dpright")
  else solitPress(jy < 0 and "dpup" or "dpdown") end
end
local function drawSolitaire()
  local g = solitG; if not g then return end
  local bg = img("assets/sol/table.jpg"); love.graphics.clear(0.93, 0.85, 0.80)
  if bg then love.graphics.setColor(1, 1, 1); love.graphics.draw(bg, 186, 0, 0, 268 / bg:getWidth(), 480 / bg:getHeight()) else love.graphics.clear(0.86, 0.9, 0.96) end
  love.graphics.setColor(1, 0.97, 0.92, 0.92); love.graphics.rectangle("fill", 170, 10, 300, 62, 16)
  love.graphics.setFont(fonts.b); love.graphics.setColor(0.42, 0.29, 0.16)
  love.graphics.printf("Solitaire des perles", 170, 14, 300, "center")
  love.graphics.setFont(fonts.m); love.graphics.printf("Perles : " .. solitLeft(g), 170, 44, 300, "center")
  local bx, by, bw, bh = 92, 84, 456, 322
  local board = img("assets/sol/board.png")
  if board then love.graphics.setColor(1, 1, 1); love.graphics.draw(board, bx, by, 0, bw / board:getWidth(), bh / board:getHeight()) end
  local targets, movable = {}, {}
  if g.sel then for _, m in ipairs(solitMovesFrom(g, g.sel[1], g.sel[2])) do targets[m[3] * 10 + m[4]] = true end
  elseif not g.done then for _, cell in ipairs(solitPlayable(g)) do movable[cell[1] * 10 + cell[2]] = true end end
  for r = 1, 5 do for c = 1, r do
    local x = bx + bw * (0.501 + (c - (r + 1) / 2) * 0.151)
    local y = by + bh * (0.218 + (r - 1) * 0.135)
    if targets[r * 10 + c] then   -- seules les arrivees valides brillent
      love.graphics.setColor(1, 0.95, 0.55, 0.55 + 0.3 * math.sin(love.timer.getTime() * 5))
      love.graphics.circle("fill", x, y, 14)
      love.graphics.setLineWidth(4); love.graphics.circle("line", x, y, 24); love.graphics.setLineWidth(1)
    end
    if g.board[r][c] > 0 then
      local im = img("assets/sol/p" .. (g.board[r][c] - 1) .. ".png")
      if im then
        local chosen = g.sel and g.sel[1] == r and g.sel[2] == c
        local lift = chosen and -5 or 0
        love.graphics.setColor(1, 1, 1)   -- toutes les perles bien pleines : on ne les confond plus avec un trou
        love.graphics.draw(im, x, y + lift, 0, 50 / im:getWidth(), 50 / im:getHeight(), im:getWidth() / 2, im:getHeight() / 2)
        if movable[r * 10 + c] then   -- seules les perles deplacables brillent
          love.graphics.setColor(1, 0.85 + 0.1 * math.sin(love.timer.getTime() * 5), 0.2)
          love.graphics.setLineWidth(4); love.graphics.circle("line", x, y, 27); love.graphics.setLineWidth(1)
        elseif chosen then
          love.graphics.setColor(0.55, 0.35, 0.85); love.graphics.setLineWidth(4)
          love.graphics.circle("line", x, y + lift, 28); love.graphics.setLineWidth(1)
        end
      end
    end
    if not g.done and g.cursor[1] == r and g.cursor[2] == c then
      love.graphics.setColor(0.25, 0.7, 0.3); love.graphics.setLineWidth(4)
      love.graphics.circle("line", x, y, 31); love.graphics.setLineWidth(1)
    end
  end end
  local t = g.done and "Y : rejouer    X : annuler    B : quitter" or g.sel and "A : poser    X : annuler    B : autre perle" or "A : choisir    X : annuler    Y : recommencer    B : quitter"
  love.graphics.setFont(fonts.m); local w = fonts.m:getWidth(t) + 40   -- une seule ligne, dans un seul cadre
  love.graphics.setColor(1, 0.98, 0.92); love.graphics.rectangle("fill", W / 2 - w / 2, 430, w, 38, 16)
  love.graphics.setColor(PURPLE); love.graphics.printf(t, W / 2 - w / 2, 435, w, "center")
end

-- ---------- morpion contre Nijan ----------
local morpG
local MORP_LINES = { { 1, 2, 3 }, { 4, 5, 6 }, { 7, 8, 9 }, { 1, 4, 7 }, { 2, 5, 8 }, { 3, 6, 9 }, { 1, 5, 9 }, { 3, 5, 7 } }
local function morpWinner(bd)
  for _, l in ipairs(MORP_LINES) do
    if bd[l[1]] and bd[l[1]] == bd[l[2]] and bd[l[2]] == bd[l[3]] then return bd[l[1]], l end
  end
  return nil
end
local function morpReset(g) g.board, g.cursor, g.turn, g.over, g.line, g.t = {}, 5, "myah", nil, nil, 0 end
local function startMorpion(names, robot, back)
  morpG = { score = { myah = 0, nijan = 0, nul = 0 }, names = names or { myah = "Myah", nijan = "Nijan" }, robot = robot ~= false, back = back }
  morpReset(morpG); scene = "morpion"
end
local function morpEnd(g)
  local w, line = morpWinner(g.board)
  if w then
    g.over, g.line = w, line; g.score[w] = g.score[w] + 1; tone(w == "myah" and 4 or 2)
    if w == "myah" and not S.mini.morpion then S.mini.morpion = true; give("shell", 1); saveGame() end
    return true
  end
  for i = 1, 9 do if not g.board[i] then return false end end
  g.over = "nul"; g.score.nul = g.score.nul + 1; return true
end
local function morpAi(g)
  local empty = {}
  for i = 1, 9 do if not g.board[i] then empty[#empty + 1] = i end end
  if #empty == 0 then return end
  local function tryFor(who)
    for _, i in ipairs(empty) do
      g.board[i] = who
      local w = morpWinner(g.board)
      g.board[i] = nil
      if w == who then return i end
    end
  end
  local move = tryFor("nijan") or tryFor("myah")
  if not move or math.random() < 0.35 then   -- Nijan est gentil : parfois il joue au hasard
    move = empty[math.random(#empty)]
  elseif not g.board[5] then move = 5
  else
    local pref = {}
    for _, i in ipairs({ 1, 3, 7, 9, 2, 4, 6, 8 }) do if not g.board[i] then pref[#pref + 1] = i end end
    move = pref[1] or empty[1]
  end
  g.board[move] = "nijan"; tone(2)
  if not morpEnd(g) then g.turn = "myah" end
end
local function morpPress(b)
  local g = morpG; if not g then scene = waveBack(); return end
  if b == "b" or b == "start" then scene = g.back or waveBack(); return end
  if g.over then if b == "a" then morpReset(g) end; return end
  if g.robot and g.turn ~= "myah" then return end
  local c, r = (g.cursor - 1) % 3, math.floor((g.cursor - 1) / 3)
  if b == "dpleft" then c = (c + 2) % 3 elseif b == "dpright" then c = (c + 1) % 3
  elseif b == "dpup" then r = (r + 2) % 3 elseif b == "dpdown" then r = (r + 1) % 3 end
  g.cursor = r * 3 + c + 1
  if b == "a" then
    if g.board[g.cursor] then say("Cette case est déjà prise.", 2); return end
    g.board[g.cursor] = g.turn; tone(3)
    if not morpEnd(g) then g.turn, g.t = (g.turn == "myah" and "nijan" or "myah"), 0.55 end
  end
end
local function drawMorpion()
  love.graphics.clear(0.94, 0.9, 0.84)
  local g = morpG; if not g then return end
  waveTitle(g.robot and "Morpion avec Nijan" or "Morpion à deux")
  if g.robot then drawIconFit("assets/npc3/frere.png", 492, 76, 110, 150)
  else
    love.graphics.setColor(0.92, 0.3, 0.5); love.graphics.setLineWidth(11)
    love.graphics.line(512, 92, 552, 132); love.graphics.line(552, 92, 512, 132)
    love.graphics.setColor(0.3, 0.55, 0.9); love.graphics.circle("line", 584, 112, 22); love.graphics.setLineWidth(1)
  end
  love.graphics.setFont(fonts.m); love.graphics.setColor(PURPLE)
  if g.robot then love.graphics.printf("Nijan", 480, 230, 134, "center") end
  DATA.fitLine(g.names.myah .. " : " .. g.score.myah, 458, 262, 168, "center", fonts.m)
  DATA.fitLine(g.names.nijan .. " : " .. g.score.nijan, 458, 292, 168, "center", fonts.m)
  love.graphics.printf("Nuls : " .. g.score.nul, 458, 322, 168, "center")
  local bx, by, bw, bh, cell = 92, 58, 318, 326, 80
  local boardIm = img("assets/p4/morpion.png") -- vrai plateau du jeu web
  if boardIm then love.graphics.setColor(1, 1, 1); love.graphics.draw(boardIm, bx, by, 0, bw / boardIm:getWidth(), bh / boardIm:getHeight())
  else wavePanel(bx, by, bw, bh) end
  for i = 1, 9 do
    local c, r = (i - 1) % 3, math.floor((i - 1) / 3)
    local x, y = bx + bw * (0.075 + c * 0.2989), by + bh * (0.074 + r * 0.2822)
    if not boardIm then love.graphics.setColor(0.6, 0.45, 0.75); love.graphics.setLineWidth(3); love.graphics.rectangle("line", x, y, cell, cell); love.graphics.setLineWidth(1) end
    if g.board[i] == "myah" then
      love.graphics.setColor(0.92, 0.3, 0.5); love.graphics.setLineWidth(11)
      love.graphics.line(x + 22, y + 22, x + cell - 18, y + cell - 18); love.graphics.line(x + cell - 18, y + 22, x + 22, y + cell - 18); love.graphics.setLineWidth(1)
    elseif g.board[i] == "nijan" then
      love.graphics.setColor(0.3, 0.55, 0.9); love.graphics.setLineWidth(10); love.graphics.circle("line", x + cell / 2 + 2, y + cell / 2 + 2, 24); love.graphics.setLineWidth(1)
    end
    if g.cursor == i and not g.over and (not g.robot or g.turn == "myah") then
      love.graphics.setColor(0.25, 0.7, 0.3); love.graphics.setLineWidth(5); love.graphics.rectangle("line", x, y, cell, cell, 8); love.graphics.setLineWidth(1)
    end
  end
  if g.line then   -- les trois alignes : un trait par-dessus, comme sur le papier
    local function mil(i) return bx + bw * (0.075 + (i - 1) % 3 * 0.2989) + cell / 2 + 2, by + bh * (0.074 + math.floor((i - 1) / 3) * 0.2822) + cell / 2 + 2 end
    local x1, y1 = mil(g.line[1]); local x2, y2 = mil(g.line[3]); local d = math.sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2); local ux, uy = (x2 - x1) / d * 34, (y2 - y1) / d * 34
    x1, y1, x2, y2 = x1 - ux, y1 - uy, x2 + ux, y2 + uy
    for _, q in ipairs({ { 14, 1, 1, 1 }, { 9, 0.36, 0.2, 0.55 } }) do
      love.graphics.setColor(q[2], q[3], q[4]); love.graphics.setLineWidth(q[1]); love.graphics.line(x1, y1, x2, y2); love.graphics.circle("fill", x1, y1, q[1] / 2); love.graphics.circle("fill", x2, y2, q[1] / 2)
    end
    love.graphics.setLineWidth(1)
  end
  love.graphics.setFont(fonts.b); love.graphics.setColor(PURPLE)
  local msg = g.over == "myah" and ("Bravo " .. g.names.myah .. ", tu as gagné !")
    or g.over == "nijan" and (g.robot and "Nijan a gagné. Revanche ?" or ("Bravo " .. g.names.nijan .. ", tu as gagné !"))
    or g.over == "nul" and "Match nul, bien joué !"
    or (g.robot and g.turn == "nijan") and "À Nijan de jouer…"
    or ("À toi, " .. g.names[g.turn] .. " !")
  DATA.fitLine(msg, 20, 396, 600, "center")
  waveFooter(g.over and "A : rejouer    B : quitter" or "Flèches : viser    A : poser    B : quitter")
end

-- ---------- Puissance 4 contre Lila ----------
local p4G
local function p4DropRow(bd, c)
  for r = 6, 1, -1 do if not bd[r * 7 + c] then return r end end
  return nil
end
local function p4Winner(bd)
  for r = 1, 6 do for c = 1, 7 do
    local v = bd[r * 7 + c]
    if v then
      for _, d in ipairs({ { 1, 0 }, { 0, 1 }, { 1, 1 }, { 1, -1 } }) do
        local ok = true
        for k = 1, 3 do
          local cc, rr = c + d[1] * k, r + d[2] * k
          if cc < 1 or cc > 7 or rr < 1 or rr > 6 or bd[rr * 7 + cc] ~= v then ok = false end
        end
        if ok then return v end
      end
    end
  end end
  return nil
end
local function p4Reset(g) g.board, g.col, g.turn, g.over, g.t, g.last = {}, 4, "myah", nil, 0, nil end
local function startP4(names, robot, back)
  p4G = { score = { myah = 0, lila = 0, nul = 0 }, names = names or { myah = "Myah", lila = "Lila" }, robot = robot ~= false, back = back }
  p4Reset(p4G); scene = "p4"
end
local function p4End(g)
  local w = p4Winner(g.board)
  if w then
    g.over = w; g.score[w] = g.score[w] + 1; tone(w == "myah" and 4 or 2)
    if w == "myah" and not S.mini.p4 then S.mini.p4 = true; give("shell", 1); saveGame() end
    return true
  end
  for c = 1, 7 do if p4DropRow(g.board, c) then return false end end
  g.over = "nul"; g.score.nul = g.score.nul + 1; return true
end
local function p4Ai(g)
  local cols = {}
  for c = 1, 7 do if p4DropRow(g.board, c) then cols[#cols + 1] = c end end
  if #cols == 0 then return end
  local function tryFor(who)
    for _, c in ipairs(cols) do
      local r = p4DropRow(g.board, c)
      g.board[r * 7 + c] = who
      local w = p4Winner(g.board)
      g.board[r * 7 + c] = nil
      if w == who then return c end
    end
  end
  local col = tryFor("lila") or tryFor("myah")
  if not col or math.random() < 0.3 then col = cols[math.random(#cols)] end   -- Lila est gentille aussi
  local r = p4DropRow(g.board, col)
  g.board[r * 7 + col] = "lila"; g.last = r * 7 + col; tone(2)
  if not p4End(g) then g.turn = "myah" end
end
local function p4Press(b)
  local g = p4G; if not g then scene = waveBack(); return end
  if b == "b" or b == "start" then scene = g.back or waveBack(); return end
  if g.over then if b == "a" then p4Reset(g) end; return end
  if g.robot and g.turn ~= "myah" then return end
  if b == "dpleft" then g.col = math.max(1, g.col - 1) elseif b == "dpright" then g.col = math.min(7, g.col + 1) end
  if b == "a" then
    local r = p4DropRow(g.board, g.col)
    if not r then say("Cette colonne est pleine.", 2); return end
    g.board[r * 7 + g.col] = g.turn; g.last = r * 7 + g.col; tone(3)
    if not p4End(g) then g.turn, g.t = (g.turn == "myah" and "lila" or "myah"), 0.55 end
  end
end
local function drawP4()
  love.graphics.clear(0.88, 0.92, 0.98)
  local g = p4G; if not g then return end
  waveTitle(g.robot and "Puissance 4 avec Lila" or "Puissance 4 à deux")
  if g.robot then drawIconFit("assets/npc3/lila.png", 508, 76, 100, 150)
  else
    drawIconFit("assets/p4/t_rose.png", 500, 92, 48, 48)
    drawIconFit("assets/p4/t_jaune.png", 566, 92, 48, 48)
  end
  love.graphics.setFont(fonts.m); love.graphics.setColor(PURPLE)
  if g.robot then love.graphics.printf("Lila", 492, 230, 134, "center") end
  DATA.fitLine(g.names.myah .. " : " .. g.score.myah, 466, 262, 164, "center", fonts.m)
  DATA.fitLine(g.names.lila .. " : " .. g.score.lila, 466, 292, 164, "center", fonts.m)
  love.graphics.printf("Nuls : " .. g.score.nul, 466, 322, 164, "center")
  local bx, by, bw, bh = 50, 80, 397, 308 -- centres des trous mesures sur le vrai plateau web
  if not g.over and (not g.robot or g.turn == "myah") then
    love.graphics.setColor(g.turn == "myah" and { 0.92, 0.3, 0.5 } or { 0.95, 0.75, 0.2 })
    local cx = bx + bw * (0.136 + (g.col - 1) * 0.121)
    love.graphics.polygon("fill", cx - 14, 56, cx + 14, 56, cx, 78)
  end
  local boardIm = img("assets/p4/board.png") -- vrai plateau du jeu web
  if boardIm then love.graphics.setColor(1, 1, 1); love.graphics.draw(boardIm, bx, by, 0, bw / boardIm:getWidth(), bh / boardIm:getHeight())
  else love.graphics.setColor(0.35, 0.5, 0.85); love.graphics.rectangle("fill", bx, by, bw, bh, 14) end
  for r = 1, 6 do for c = 1, 7 do
    local x, y = bx + bw * (0.136 + (c - 1) * 0.121), by + bh * (0.115 + (r - 1) * 0.141)
    local v = g.board[r * 7 + c]
    if v then
      local tok = img(v == "myah" and "assets/p4/t_rose.png" or "assets/p4/t_jaune.png") -- vrais jetons du web
      if tok then love.graphics.setColor(1, 1, 1); love.graphics.draw(tok, x, y, 0, 33 / tok:getWidth(), 33 / tok:getHeight(), tok:getWidth() / 2, tok:getHeight() / 2)
      else love.graphics.setColor(v == "myah" and { 0.98, 0.62, 0.78 } or { 0.99, 0.85, 0.4 }); love.graphics.circle("fill", x, y, 16) end
    elseif not boardIm then love.graphics.setColor(0.94, 0.95, 0.98); love.graphics.circle("fill", x, y, 16) end
    if g.last == r * 7 + c then love.graphics.setColor(0.25, 0.7, 0.3); love.graphics.setLineWidth(4); love.graphics.circle("line", x, y, 19); love.graphics.setLineWidth(1) end
  end end
  love.graphics.setFont(fonts.b); love.graphics.setColor(PURPLE)
  local msg = g.over == "myah" and ("Bravo " .. g.names.myah .. ", 4 à la suite !")
    or g.over == "lila" and (g.robot and "Lila a gagné. Revanche ?" or ("Bravo " .. g.names.lila .. ", 4 à la suite !"))
    or g.over == "nul" and "Match nul, bien joué !"
    or (g.robot and g.turn == "lila") and "À Lila de jouer…"
    or ("À toi, " .. g.names[g.turn] .. " !")
  DATA.fitLine(msg, 20, 396, 600, "center")
  waveFooter(g.over and "A : rejouer    B : quitter" or "Flèches : colonne    A : laisser tomber    B : quitter")
end

-- ---------- profils de jeu, jeux à deux, oie et dames ----------
-- Jusqu'à 6 surnoms gardés dans profils.lua (à côté des sauvegardes) :
-- la fille choisit son surnom (à la place de Myah dans les jeux à plusieurs,
-- jamais dans l'histoire), et on retrouve les joueurs déjà venus jouer.
local PROF = { list = nil, me = nil, sel = 1, back = "toys", vs = nil, kb = nil, oie = nil, dam = nil }
function PROF.ensure()
  if PROF.list then return end
  PROF.list, PROF.me = {}, nil
  if love.filesystem.getInfo("profils.lua") then
    local ok, fn = pcall(love.filesystem.load, "profils.lua")
    if ok and fn then
      local ok2, t = pcall(fn)
      if ok2 and type(t) == "table" and type(t.list) == "table" then
        for _, n in ipairs(t.list) do if type(n) == "string" and n ~= "" and #PROF.list < 6 then PROF.list[#PROF.list + 1] = n end end
        if type(t.me) == "string" then PROF.me = t.me end
      end
    end
  end
end
function PROF.save() love.filesystem.write("profils.lua", "return " .. ser({ list = PROF.list, me = PROF.me })) end
function PROF.meName()
  PROF.ensure()
  if PROF.me then return PROF.me end
  if S and S.name and S.name ~= "" and S.name ~= "Myah" then return S.name end
  return "Myah"
end
function PROF.add(name)
  PROF.ensure()
  name = name:gsub("^%s+", ""):gsub("%s+$", "")
  if name == "" then return nil end
  for _, n in ipairs(PROF.list) do if n:lower() == name:lower() then return n end end
  if #PROF.list >= 6 then return nil end
  PROF.list[#PROF.list + 1] = name; PROF.save(); return name
end
function PROF.openProfiles() PROF.ensure(); PROF.back = scene; PROF.sel = 1; scene = "profiles" end
function PROF.openKb(title, after) PROF.kb = { txt = "", r = 1, c = 1, title = title, after = after, de = scene }; scene = "profname" end
function DATA.kbMove(g, b)   -- clavier des prenoms : en bas, on arrive sur « C'est bon ! », et une seule fleche passe d'un bouton a l'autre
  if b == "dpup" or b == "dpdown" then
    if g.r < 5 then g.c0 = g.c end
    g.r = (g.r - 1 + (b == "dpdown" and 1 or -1)) % 5 + 1; g.c = g.r == 5 and 6 or g.c0 or 1
  elseif b == "dpleft" or b == "dpright" then
    if g.r == 5 then g.c = g.c <= 5 and 6 or 1; return end
    g.c = (g.c - 1 + (b == "dpright" and 1 or -1)) % 10 + 1
  else return end
  local L = g.r < 5 and utf8chars(KB[g.r])
  while L and (L[g.c] or " ") == " " do g.c = b == "dpright" and 1 or g.c - 1 end   -- jamais sur une case vide
end
function PROF.kbPress(b)
  local g = PROF.kb; if not g then scene = "profiles"; return end
  DATA.kbMove(g, b)
  local function finish()
    local name = g.txt:gsub("^%s+", ""):gsub("%s+$", "")
    if name == "" then say("Écris un surnom d'abord.", 2.5); return end
    local after = g.after; PROF.kb = nil; after(name)
  end
  if b == "a" then
    if g.r == 5 then if g.c <= 5 then local c = utf8chars(g.txt); c[#c] = nil; g.txt = table.concat(c) else finish() end
    else local ch = utf8chars(KB[g.r])[g.c] or " "; if #utf8chars(g.txt) < 10 then g.txt = g.txt .. ch end end
  elseif b == "b" then if g.txt == "" then PROF.kb = nil; scene = g.de; return end; local c = utf8chars(g.txt); c[#c] = nil; g.txt = table.concat(c)   -- rien d'ecrit : retour
  elseif b == "start" then finish() end
end
function PROF.drawKb()
  love.graphics.clear(0.86, 0.82, 0.95); local g = PROF.kb; if not g then return end
  love.graphics.setFont(fonts.b); love.graphics.setColor(PURPLE); love.graphics.printf(g.title, 0, 26, W, "center")
  wavePanel(140, 62, 360, 48); love.graphics.setFont(fonts.l); love.graphics.setColor(PURPLE)
  love.graphics.printf(g.txt .. (math.floor(love.timer.getTime() * 2) % 2 == 0 and "_" or " "), 140, 68, 360, "center")
  love.graphics.setFont(fonts.m)
  for r = 1, 4 do
    local chars = utf8chars(KB[r])
    for c = 1, 10 do
      local x, y = 95 + (c - 1) * 46, 136 + (r - 1) * 50
      local sel = g.r == r and g.c == c
      love.graphics.setColor(sel and { 0.62, 0.48, 0.78 } or { 1, 0.97, 0.9 }); love.graphics.rectangle("fill", x, y, 40, 40, 10)
      love.graphics.setColor(sel and { 1, 1, 1 } or PURPLE); love.graphics.printf(chars[c] or "", x, y + 6, 40, "center")
    end
  end
  for c = 1, 2 do
    local sel = g.r == 5 and ((c == 1 and g.c <= 5) or (c == 2 and g.c > 5))
    local x = c == 1 and 95 or 325
    love.graphics.setColor(c == 2 and (sel and { 0.2, 0.62, 0.32 } or { 0.78, 0.92, 0.76 }) or sel and { 0.62, 0.48, 0.78 } or { 1, 0.97, 0.9 }); love.graphics.rectangle("fill", x, 342, 220, 42, 12)
    love.graphics.setColor(sel and { 1, 1, 1 } or PURPLE); love.graphics.printf(c == 1 and "Effacer" or "C'est bon !", x, 349, 220, "center")
  end
  love.graphics.setFont(fonts.m); love.graphics.setColor(PURPLE)
  love.graphics.printf("Flèches : choisir    A : écrire    B : effacer    START : valider", 0, H - 32, W, "center")
end
function PROF.rows(items, sel, y0)
  for i, it in ipairs(items) do
    local y = y0 + (i - 1) * 48
    love.graphics.setColor(1, 0.97, 0.9, i == sel and 0.98 or 0.72); love.graphics.rectangle("fill", 120, y, 400, 42, 14)
    if i == sel then love.graphics.setColor(0.6, 0.45, 0.75); love.graphics.setLineWidth(3); love.graphics.rectangle("line", 120, y, 400, 42, 14); love.graphics.setLineWidth(1) end
    love.graphics.setFont(fonts.b); love.graphics.setColor(it.plus and { 0.78, 0.27, 0.48 } or PURPLE)
    love.graphics.printf(it.t, 140, y + 3, 360, it.plus and "center" or "left")
    if it.tag then love.graphics.setFont(fonts.m); love.graphics.setColor(0.78, 0.27, 0.48); love.graphics.printf(it.tag, 352, y + 8, 152, "right") end
  end
end
function PROF.profItems()
  local items = {}
  for _, n in ipairs(PROF.list) do items[#items + 1] = { t = n, tag = (PROF.me == n) and "(mon surnom)" or nil } end
  if #PROF.list < 6 then items[#items + 1] = { t = "+ Nouveau profil", plus = true } end
  return items
end
function PROF.profPress(b)
  PROF.ensure(); local items = PROF.profItems()
  if b == "dpup" then PROF.sel = (PROF.sel - 2) % #items + 1 elseif b == "dpdown" then PROF.sel = PROF.sel % #items + 1 end
  if b == "b" or b == "start" then scene = PROF.back; return end
  if b == "a" then
    if PROF.sel <= #PROF.list then
      PROF.me = PROF.list[PROF.sel]; PROF.save(); tone(3)
      say("Ton surnom pour les jeux à deux : " .. PROF.me .. " !", 3)
    else
      PROF.openKb("Nouveau profil : ton surnom ?", function(name)
        local n = PROF.add(name)
        if n and not PROF.me then PROF.me = n; PROF.save() end
        PROF.sel = #PROF.list; scene = "profiles"; tone(3)
        say(n and ("Profil « " .. n .. " » gardé !") or "Il y a déjà 6 profils.", 3)
      end)
    end
  elseif b == "x" and PROF.sel <= #PROF.list then
    local name = PROF.list[PROF.sel]
    askConfirm("Effacer le profil « " .. name .. " » ?", function()
      table.remove(PROF.list, PROF.sel)
      if PROF.me == name then PROF.me = nil end
      PROF.sel = math.max(1, math.min(PROF.sel, #PROF.profItems())); PROF.save(); tone(2)
      say("Profil « " .. name .. " » effacé.", 3)
    end, "A : Oui, effacer", "B : Non")
  end
end
function PROF.toast()
  if toastT > 0 and toast then
    local _, wrapped = fonts.m:getWrap(toast, 428)
    local hh = math.max(36, #wrapped * 25 + 14)
    love.graphics.setColor(1, 0.98, 0.92, 0.97); love.graphics.rectangle("fill", 90, 432 - hh, 460, hh, 18)
    love.graphics.setFont(fonts.m); love.graphics.setColor(PURPLE); love.graphics.printf(toast, 106, 439 - hh, 428, "center")
  end
end
function PROF.drawProfiles()
  PROF.ensure()
  love.graphics.clear(0.86, 0.82, 0.95)
  waveTitle("Profils de jeu")
  love.graphics.setFont(fonts.m); love.graphics.setColor(PURPLE)
  love.graphics.printf("Jusqu'à 6 surnoms, gardés pour jouer à deux ou trois.", 0, 58, W, "center")
  PROF.rows(PROF.profItems(), PROF.sel, 96)
  PROF.toast()
  waveFooter("A : c'est mon surnom    X : effacer    B : retour")
end
-- choix robot / deux personnes, puis les surnoms des joueurs
PROF.GAME_T = { morpion = "Morpion", p4 = "Puissance 4", oie = "Les échelles de l'île", dames = "Les dames" }
PROF.ROBOT_T = { morpion = "Avec Nijan", p4 = "Avec Lila", oie = "Avec Mako et Kobi", dames = "Avec Okaï" }
PROF.VS_IMG = {
  morpion = { "assets/npc3/frere.png", "assets/p4/morpion.png" },
  p4 = { "assets/npc3/lila.png", "assets/p4/board.png" },
  oie = { "assets/oie/s_koala.png", "assets/oie/board.jpg" },
  dames = { "assets/oie/s_koala.png", "assets/dames/board.jpg" },
}
function PROF.openVersus(game)
  PROF.ensure(); PROF.vs = { game = game, step = "mode", sel = 1, back = scene, p1 = nil }; scene = "versus"
end
function PROF.vsEntries()
  local vs, items = PROF.vs, {}
  for _, n in ipairs(PROF.list) do if n ~= vs.p1 and n ~= vs.p2 then items[#items + 1] = { t = n, tag = (PROF.me == n) and "(mon surnom)" or nil } end end
  if #PROF.list < 6 then items[#items + 1] = { t = "+ Nouveau surnom", plus = true } end
  return items
end
function PROF.vsLaunch(p1, p2, robot, p3)
  local vs = PROF.vs; PROF.vs = nil
  if vs.game == "morpion" then startMorpion({ myah = p1, nijan = p2 }, robot, vs.back)
  elseif vs.game == "p4" then startP4({ myah = p1, lila = p2 }, robot, vs.back)
  elseif vs.game == "oie" then PROF.startOie(p1, p2, robot, vs.back, p3)
  else PROF.startDames(p1, p2, robot, vs.back) end
end
function PROF.vsPick(name)
  local vs = PROF.vs
  if vs.step == "p1" then
    vs.p1, vs.step, vs.sel = name, "p2", 1; scene = "versus"
  elseif vs.step == "p2" and (vs.np or 2) >= 3 then
    vs.p2, vs.step, vs.sel = name, "p3", 1; scene = "versus"
  elseif vs.step == "p3" then PROF.vsLaunch(vs.p1, vs.p2, false, name)
  else PROF.vsLaunch(vs.p1, name, false) end
end
function PROF.vsPress(b)
  local vs = PROF.vs; if not vs then scene = "toys"; return end
  if b == "b" then
    if vs.step == "p3" then vs.step, vs.p2, vs.sel = "p2", nil, 1
    elseif vs.step == "p2" then vs.step, vs.p1, vs.sel = "p1", nil, 1
    elseif vs.step == "p1" then vs.step, vs.sel = "mode", 2
    else scene = vs.back end
    return
  end
  local n = vs.step == "mode" and (vs.game == "oie" and 3 or 2) or #PROF.vsEntries()
  if b == "dpup" or b == "dpleft" then vs.sel = (vs.sel - 2) % n + 1
  elseif b == "dpdown" or b == "dpright" then vs.sel = vs.sel % n + 1 end
  if b ~= "a" then return end
  tone(3)
  if vs.step == "mode" then
    if vs.sel == 1 then
      local bot = vs.game == "morpion" and "Nijan" or vs.game == "p4" and "Lila" or vs.game == "dames" and "Okaï" or nil
      PROF.vsLaunch(PROF.meName(), bot, true)
    else
      vs.np = vs.game == "oie" and vs.sel or 2   -- echelles : 2 ou 3 joueurs humains, comme le mobile
      vs.step = "p1"; vs.sel = 1
      for i, it in ipairs(PROF.vsEntries()) do if it.t == PROF.meName() then vs.sel = i end end
    end
  else
    local items = PROF.vsEntries(); local it = items[vs.sel]
    if it and not it.plus then PROF.vsPick(it.t)
    else PROF.openKb("Surnom du joueur " .. vs.step:sub(2) .. " ?", function(name)
      local n2 = PROF.add(name); PROF.vsPick(n2 or name)
    end) end
  end
end
function PROF.drawVersus()
  local vs = PROF.vs; if not vs then return end
  love.graphics.clear(0.86, 0.82, 0.95)
  waveTitle(PROF.GAME_T[vs.game])
  if vs.step == "mode" then
    love.graphics.setFont(fonts.b); love.graphics.setColor(PURPLE)
    love.graphics.printf("Avec qui veux-tu jouer ?", 0, 62, W, "center")
    local cards = {
      { t = PROF.ROBOT_T[vs.game], d = "Ils jouent avec toi.", img = PROF.VS_IMG[vs.game][1] },
      { t = "À deux", d = "Chacune son tour !", img = PROF.VS_IMG[vs.game][2] },
    }
    if vs.game == "oie" then cards[3] = { t = "À trois", d = "Trois joueuses.", img = "assets/oie/k_rose.png" } end
    local cw = #cards == 3 and 184 or 248
    for i, c in ipairs(cards) do
      local x = #cards == 3 and (36 + (i - 1) * 200) or (i == 1 and 52 or 340)
      love.graphics.setColor(1, 0.97, 0.9, i == vs.sel and 0.98 or 0.7)
      love.graphics.rectangle("fill", x, 104, cw, 292, 22)
      if i == vs.sel then
        love.graphics.setColor(0.25, 0.7, 0.3); love.graphics.setLineWidth(6)
        love.graphics.rectangle("line", x, 104, cw, 292, 22); love.graphics.setLineWidth(1)
      end
      drawIconFit(c.img, x + cw / 2 - 70, 118, 140, 140)
      love.graphics.setColor(0.78, 0.27, 0.48); love.graphics.setFont(fonts.b)
      love.graphics.printf(c.t, x + 6, 272, cw - 12, "center")
      love.graphics.setColor(PURPLE); love.graphics.setFont(fonts.m)
      love.graphics.printf(c.d, x + 12, 330, cw - 24, "center")
    end
    waveFooter("Flèches : choisir    A : c'est parti !    B : retour")
  else
    love.graphics.setFont(fonts.b); love.graphics.setColor(PURPLE)
    love.graphics.printf(vs.step == "p1" and "Qui joue en premier ?" or vs.step == "p2" and "Qui joue en deuxième ?" or "Qui joue en troisième ?", 0, 62, W, "center")
    if vs.p1 then love.graphics.setFont(fonts.m); love.graphics.printf("Joueur 1 : " .. vs.p1 .. (vs.p2 and ("    Joueur 2 : " .. vs.p2) or ""), 0, 96, W, "center") end
    PROF.rows(PROF.vsEntries(), vs.sel, vs.p1 and 130 or 112)
    waveFooter("Flèches : choisir    A : valider    B : retour")
  end
end
-- ---------- jeu de l'oie / échelles de l'île (règles et images du web) ----------
PROF.OIE_COL = { "lilas", "rose", "bleu", "menthe", "peche", "jaune" }
PROF.OIE_SP = { [5] = "koala", [20] = "koala", [41] = "koala", [17] = "hamac", [34] = "hamac", [11] = "vague", [28] = "vague", [44] = "vague" }
PROF.OIE_LAD = { [2] = 18, [6] = 22, [16] = 32, [27] = 43 }
PROF.OIE_VIN = { [24] = 8, [37] = 21, [46] = 30 }
PROF.OIE_TXT = { echelle = "Une échelle : grimpe !", liane = "Une liane : tu glisses vers le bas !", koala = "Le koala saute de joie : rejoue !", vague = "Une vague ! Recule de 3 cases.", hamac = "Le hamac… petite sieste : passe ton prochain tour." }
function PROF.oieCases()
  if PROF.oieXY then return PROF.oieXY end
  local GX = { 4.64, 15.97, 27.35, 38.61, 49.94, 61.26, 72.65, 83.91, 95.3 }
  local GY = { 7.28, 21.47, 35.89, 50.15, 64.57, 78.91, 93.25 }
  local t = {}
  for i = 0, 47 do
    local k = math.floor(i / 8); local c = (k % 2 == 1) and (7 - i % 8) or (i % 8); local r = 5 - k
    t[i] = { (GX[c + 1] + GX[c + 2]) / 2, (GY[r + 1] + GY[r + 2]) / 2 }
  end
  PROF.oieXY = t; return t
end
function PROF.startOie(p1, p2, robot, back, p3)
  local players
  if robot then
    players = { { name = p1, pos = 0, skip = 0, col = 1 },
      { name = "Mako", pos = 0, skip = 0, col = 2, robot = true },
      { name = "Kobi", pos = 0, skip = 0, col = 3, robot = true } }
  else
    players = { { name = p1, pos = 0, skip = 0, col = 1 }, { name = p2, pos = 0, skip = 0, col = 4 } }
    if p3 then players[3] = { name = p3, pos = 0, skip = 0, col = 2 } end
  end
  PROF.oie = { players = players, turn = 1, die = 1, phase = "wait", t = 0, robot = robot, back = back,
    msg = "À " .. p1 .. " ! Appuie sur A pour lancer le dé." }
  scene = "oie"
end
function PROF.oieNext(g, again)
  if not again then
    local t = g.turn
    for _ = 1, 6 do
      t = t % #g.players + 1
      if g.players[t].skip > 0 then g.players[t].skip = 0 else break end
    end
    g.turn = t
  end
  g.phase, g.t, g.again = "next", 0.7, again
end
function PROF.oieFinish(g)
  local w = g.players[g.turn]; g.phase, g.over = "over", true
  g.msg = "Bravo " .. w.name .. ", tu arrives en premier au grand eucalyptus !"
  tone(4)
  if g.robot then
    local n = g.turn == 1 and 4 or 1; give("shell", n); saveGame()
    say("Tu gagnes " .. n .. " coquillage" .. (n > 1 and "s" or "") .. " !", 3.5)
  end
end
function PROF.oieLand(g)
  local q = g.players[g.turn]
  if q.pos >= 47 then q.pos = 47; PROF.oieFinish(g); return end
  local lad, vin = PROF.OIE_LAD[q.pos], PROF.OIE_VIN[q.pos]
  if lad or vin then
    g.msg = q.name .. " : " .. PROF.OIE_TXT[lad and "echelle" or "liane"]
    g.phase, g.t, g.target = "slide", 1.0, lad or vin; tone(lad and 4 or 2); return
  end
  local s = PROF.OIE_SP[q.pos]
  if not s then PROF.oieNext(g, false); return end
  g.msg = q.name .. " : " .. PROF.OIE_TXT[s]
  g.phase, g.t, g.special = "special", 1.3, s; tone(3)
end
function PROF.oieUpdate(dt)
  local g = PROF.oie; if not g or g.over then return end
  local q = g.players[g.turn]
  if g.phase == "wait" and q.robot then g.phase, g.t = "autoroll", 0.9 end
  if g.phase ~= "roll" and g.phase ~= "walk" then
    g.t = g.t - dt
    if g.t > 0 then return end
  end
  if g.phase == "autoroll" then g.phase, g.t, g.n = "roll", 0, 0
  elseif g.phase == "roll" then
    g.t = g.t + dt
    if g.t >= 0.08 then
      g.t, g.n, g.die = 0, g.n + 1, math.random(6); tone(1)
      if g.n >= 9 then
        g.msg = q.name .. " fait " .. g.die .. " !"
        g.phase, g.t, g.steps, g.dir, g.after = "prewalk", 0.4, g.die, 1, "land"
      end
    end
  elseif g.phase == "prewalk" then g.phase, g.t = "walk", 0
  elseif g.phase == "walk" then
    g.t = g.t + dt
    if g.t >= 0.26 then
      g.t = 0; q.pos = math.max(0, math.min(47, q.pos + g.dir)); g.steps = g.steps - 1; tone(2)
      if g.steps <= 0 or q.pos >= 47 or q.pos <= 0 then
        if g.after == "land" then PROF.oieLand(g) else PROF.oieNext(g, false) end
      end
    end
  elseif g.phase == "slide" then
    q.pos = g.target
    if q.pos >= 47 then PROF.oieFinish(g) else PROF.oieNext(g, false) end
  elseif g.phase == "special" then
    local s = g.special
    if s == "koala" then PROF.oieNext(g, true)
    elseif s == "hamac" then q.skip = 1; PROF.oieNext(g, false)
    elseif s == "vague" then g.phase, g.t, g.steps, g.dir, g.after = "walk", 0, 3, -1, "next" end
  elseif g.phase == "next" then
    local cur = g.players[g.turn]
    g.msg = g.again and (cur.name .. " rejoue ! " .. (cur.robot and "" or "Appuie sur A."))
      or ("À " .. cur.name .. " !" .. (cur.robot and "" or " Appuie sur A pour lancer le dé."))
    g.phase = "wait"
  end
end
function PROF.oiePress(b)
  local g = PROF.oie; if not g then scene = "toys"; return end
  if b == "b" or b == "start" then scene = g.back; return end
  if b ~= "a" then return end
  if g.over then
    local names = {}
    for i, p in ipairs(g.players) do names[i] = p.name end
    if g.robot then PROF.startOie(names[1], nil, true, g.back) else PROF.startOie(names[1], names[2], false, g.back, names[3]) end
  elseif g.phase == "wait" and not g.players[g.turn].robot then
    g.phase, g.t, g.n = "roll", 0, 0
  end
end
function PROF.drawOie()
  local g = PROF.oie; if not g then return end
  local bg = img("assets/oie/mat.jpg")
  love.graphics.setColor(1, 1, 1)
  if bg then love.graphics.draw(bg, 0, 0, 0, W / bg:getWidth(), H / bg:getHeight()) else love.graphics.clear(0.56, 0.7, 0.54) end
  waveTitle("Les échelles de l'île")
  wavePanel(60, 48, 520, 40)
  love.graphics.setFont(fonts.m); love.graphics.setColor(PURPLE); love.graphics.printf(g.msg, 70, 54, 500, "center")
  local bx, by, bw, bh = 14, 96, 406, 331
  local board = img("assets/oie/board.jpg")
  if board then love.graphics.setColor(1, 1, 1); love.graphics.draw(board, bx, by, 0, bw / board:getWidth(), bh / board:getHeight()) end
  local cases = PROF.oieCases()
  local function XY(i) local c = cases[i]; return bx + c[1] / 100 * bw, by + c[2] / 100 * bh end
  local function rope(lo, hi, im, wpx)
    local x1, y1 = XY(lo); local x2, y2 = XY(hi)
    local im2 = img("assets/oie/" .. im .. ".png"); if not im2 then return end
    local len = math.sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2) + 18
    love.graphics.setColor(1, 1, 1)
    love.graphics.draw(im2, (x1 + x2) / 2, (y1 + y2) / 2, math.atan2(y2 - y1, x2 - x1) + math.pi / 2,
      wpx / im2:getWidth(), len / im2:getHeight(), im2:getWidth() / 2, im2:getHeight() / 2)
  end
  for a, hi in pairs(PROF.OIE_LAD) do rope(a, hi, "echelle", 26) end
  for a, lo in pairs(PROF.OIE_VIN) do rope(lo, a, "liane", 15) end
  for i = 0, 47 do
    local x, y = XY(i)
    if i == 0 or i == 47 then drawIconFit("assets/oie/" .. (i == 0 and "depart" or "arrivee") .. ".png", x - 17, y - 17, 34, 34) end
    local s = PROF.OIE_SP[i]
    if s then drawIconFit("assets/oie/s_" .. s .. ".png", x - 15, y - 15, 30, 30) end
    love.graphics.setFont(fonts.s); love.graphics.setColor(0.36, 0.27, 0.21)
    love.graphics.print(i + 1, x - 23, y - 26)
  end
  for k, p in ipairs(g.players) do
    local same, j = 0, 0
    for i2, p2 in ipairs(g.players) do if p2.pos == p.pos then same = same + 1; if i2 == k then j = same end end end
    local x, y = XY(p.pos); x = x + (same > 1 and (j - (same + 1) / 2) * 15 or 0)
    drawIconFit("assets/oie/k_" .. PROF.OIE_COL[p.col] .. ".png", x - 15, y - 34, 30, 42)
  end
  wavePanel(432, 96, 194, 331)
  for k, p in ipairs(g.players) do
    local y = 110 + (k - 1) * 52
    if k == g.turn and not g.over then love.graphics.setColor(0.98, 0.9, 0.6, 0.9); love.graphics.rectangle("fill", 440, y - 4, 178, 46, 12) end
    drawIconFit("assets/oie/k_" .. PROF.OIE_COL[p.col] .. ".png", 444, y, 28, 38)
    love.graphics.setFont(fonts.b); love.graphics.setColor(PURPLE); DATA.fitLine(p.name, 476, y + 6, 138)
  end
  drawIconFit("assets/oie/d" .. g.die .. ".png", 487, 276, 84, 84)
  love.graphics.setFont(fonts.m); love.graphics.setColor(PURPLE)
  love.graphics.printf(g.over and "A : rejouer" or (g.players[g.turn].robot and "…" or "A : lancer le dé"), 432, 368, 194, "center")
  love.graphics.setColor(1, 0.98, 0.92, 0.95); love.graphics.rectangle("fill", 150, H - 42, 340, 34, 17)
  love.graphics.setFont(fonts.m); love.graphics.setColor(PURPLE)
  love.graphics.printf("A : lancer le dé    B : quitter", 150, H - 36, 340, "center")
end
-- ---------- les dames (règles et images du web) ----------
function PROF.startDames(p1, p2, robot, back)
  local board = {}
  for r = 0, 7 do for c = 0, 7 do
    if (r + c) % 2 == 1 and r < 3 then board[r * 8 + c] = { p = 1 }
    elseif (r + c) % 2 == 1 and r > 4 then board[r * 8 + c] = { p = 0 } end
  end end
  PROF.dam = { board = board, names = { p1, p2 }, robot = robot, back = back, turn = 0,
    cur = { 5, 0 }, sel = nil, chain = nil, over = false, t = 0, last = nil,
    msg = "À " .. p1 .. " ! Choisis un pion qui brille." }
  scene = "dames"
end
function PROF.damJumps(g, r, c)
  local pc, out = g.board[r * 8 + c], {}
  if not pc then return out end
  for _, d in ipairs({ { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } }) do
    local mr, mc, tr, tc = r + d[1], c + d[2], r + 2 * d[1], c + 2 * d[2]
    if tr >= 0 and tr < 8 and tc >= 0 and tc < 8 and not g.board[tr * 8 + tc] then
      local mid = g.board[mr * 8 + mc]
      if mid and mid.p ~= pc.p then out[#out + 1] = { tr, tc, mr, mc } end
    end
  end
  return out
end
function PROF.damSteps(g, r, c)
  local pc, out = g.board[r * 8 + c], {}
  if not pc then return out end
  local dirs = pc.q and { { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } }
    or pc.p == 0 and { { -1, 1 }, { -1, -1 } } or { { 1, 1 }, { 1, -1 } }
  for _, d in ipairs(dirs) do
    local tr, tc = r + d[1], c + d[2]
    if tr >= 0 and tr < 8 and tc >= 0 and tc < 8 and not g.board[tr * 8 + tc] then out[#out + 1] = { tr, tc } end
  end
  return out
end
function PROF.damMoves(g, r, c)
  if g.chain then return PROF.damJumps(g, r, c) end
  local out = PROF.damJumps(g, r, c)
  for _, m in ipairs(PROF.damSteps(g, r, c)) do out[#out + 1] = m end
  return out
end
function PROF.damCount(g, p)
  local n, can = 0, false
  for r = 0, 7 do for c = 0, 7 do
    local pc = g.board[r * 8 + c]
    if pc and pc.p == p then
      n = n + 1
      if #PROF.damJumps(g, r, c) > 0 or #PROF.damSteps(g, r, c) > 0 then can = true end
    end
  end end
  return n, can
end
function PROF.damDo(g, r, c, m)
  local pc = g.board[r * 8 + c]
  g.board[r * 8 + c] = nil; g.board[m[1] * 8 + m[2]] = pc; g.last = { r * 8 + c, m[1] * 8 + m[2] }
  local took = false
  if m[3] then g.board[m[3] * 8 + m[4]] = nil; took = true end
  local crowned = false
  if not pc.q and ((pc.p == 0 and m[1] == 0) or (pc.p == 1 and m[1] == 7)) then pc.q = true; crowned = true end
  tone(took and 3 or 1)
  if took and not crowned and #PROF.damJumps(g, m[1], m[2]) > 0 then
    g.chain = { m[1], m[2] }; return true, crowned, took
  end
  g.chain = nil; return false, crowned, took
end
function PROF.damFinish(g, w)
  g.over, g.sel = true, nil
  g.msg = "Bravo " .. g.names[w + 1] .. ", tu as gagné !"
  tone(4)
  if g.robot then
    local n = w == 0 and 5 or 2; give("shell", n); saveGame()
    say("Tu gagnes " .. n .. " coquillages !", 3.5)
  end
end
function PROF.damEndTurn(g)
  local n1, can1 = PROF.damCount(g, 1); local n0, can0 = PROF.damCount(g, 0)
  if n1 == 0 or not can1 then PROF.damFinish(g, 0); return end
  if n0 == 0 or not can0 then PROF.damFinish(g, 1); return end
  g.turn, g.sel = 1 - g.turn, nil
  PROF.damSnap(g)
  g.msg = "À " .. g.names[g.turn + 1] .. " !" .. (g.robot and g.turn == 1 and " Okaï réfléchit…" or "")
  if g.robot and g.turn == 1 then g.t = 0.9 end
end
function PROF.damBot(g)
  local opts = {}
  local src = g.chain and { g.chain } or nil
  if src then
    for _, m in ipairs(PROF.damJumps(g, src[1][1], src[1][2])) do opts[#opts + 1] = { src[1][1], src[1][2], m } end
  else
    for r = 0, 7 do for c = 0, 7 do
      local pc = g.board[r * 8 + c]
      if pc and pc.p == 1 then for _, m in ipairs(PROF.damMoves(g, r, c)) do opts[#opts + 1] = { r, c, m } end end
    end end
  end
  if #opts == 0 then PROF.damFinish(g, 0); return end
  local best, bs = opts[1], -99
  for _, o in ipairs(opts) do
    local r, c, m = o[1], o[2], o[3]; local s = math.random()
    if m[3] then s = s + 10 end
    local pc = g.board[r * 8 + c]
    if not pc.q and m[1] == 7 then s = s + 5 end
    if not pc.q then s = s + m[1] * 0.15 end
    -- danger : un pion adverse pourra-t-il sauter par-dessus la case d'arrivée ?
    local save, cap = g.board[m[1] * 8 + m[2]], m[3] and g.board[m[3] * 8 + m[4]] or nil
    g.board[r * 8 + c] = nil; g.board[m[1] * 8 + m[2]] = pc
    if m[3] then g.board[m[3] * 8 + m[4]] = nil end
    for _, d in ipairs({ { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } }) do
      local ar, ac, br, bc = m[1] + d[1], m[2] + d[2], m[1] - d[1], m[2] - d[2]
      if ar >= 0 and ar < 8 and ac >= 0 and ac < 8 and br >= 0 and br < 8 and bc >= 0 and bc < 8 then
        local adv = g.board[ar * 8 + ac]
        if adv and adv.p == 0 and not g.board[br * 8 + bc] and (adv.q or d[1] == 1) then s = s - 4 end
      end
    end
    g.board[r * 8 + c] = pc; g.board[m[1] * 8 + m[2]] = save
    if m[3] then g.board[m[3] * 8 + m[4]] = cap end
    if s > bs then bs, best = s, o end
  end
  local again, crowned, took = PROF.damDo(g, best[1], best[2], best[3])
  g.cur = { best[3][1], best[3][2] }
  if again then g.msg = "Okaï enchaîne les sauts !"; g.t = 0.8; return end
  g.msg = crowned and "Okaï a une reine !" or took and "Okaï prend un de tes pions !" or g.msg
  PROF.damEndTurn(g)
  if crowned or took then g.msg = (crowned and "Okaï a une reine ! " or "Okaï prend un de tes pions ! ") .. "À " .. g.names[1] .. " !" end
end
function PROF.damUpdate(dt)
  local g = PROF.dam; if not g or g.over then return end
  if g.robot and g.turn == 1 then
    g.t = g.t - dt
    if g.t <= 0 then PROF.damBot(g) end
  end
end
function PROF.damPlayable(g)
  -- Bebelita : ne proposer que les cases jouables, simple pour 7 ans
  local out = {}
  if g.over or (g.robot and g.turn == 1) then return out end
  if g.sel then
    for _, m in ipairs(PROF.damMoves(g, g.sel[1], g.sel[2])) do out[#out + 1] = { m[1], m[2] } end
  else
    for r = 0, 7 do for c = 0, 7 do
      local pc = g.board[r * 8 + c]
      if pc and pc.p == g.turn and #PROF.damMoves(g, r, c) > 0 then out[#out + 1] = { r, c } end
    end end
  end
  return out
end
function PROF.damSnap(g)
  local list = PROF.damPlayable(g)
  if #list == 0 then return end
  for _, cell in ipairs(list) do if cell[1] == g.cur[1] and cell[2] == g.cur[2] then return end end
  g.cur = { list[1][1], list[1][2] }
end
function PROF.damPress(b)
  local g = PROF.dam; if not g then scene = "toys"; return end
  if b == "start" then scene = g.back; return end
  if b == "b" then
    if g.sel and not g.chain and not g.over then g.sel = nil; g.msg = "À " .. g.names[g.turn + 1] .. " ! Choisis un pion qui brille."; PROF.damSnap(g)
    else scene = g.back end
    return
  end
  if g.over then if b == "a" then PROF.startDames(g.names[1], g.names[2], g.robot, g.back) end; return end
  if g.robot and g.turn == 1 then return end
  PROF.damSnap(g)
  local dirs = { dpup = { -1, 0 }, dpdown = { 1, 0 }, dpleft = { 0, -1 }, dpright = { 0, 1 } }
  if dirs[b] then
    -- le curseur ne va que sur les cases jouables, dans la direction demandee
    local d, best, bs = dirs[b], nil, 1e9
    for _, cell in ipairs(PROF.damPlayable(g)) do
      local dr, dc = cell[1] - g.cur[1], cell[2] - g.cur[2]
      local along = dr * d[1] + dc * d[2]
      if along > 0 then
        local score = along * 10 + math.abs(dr * d[2] - dc * d[1])
        if score < bs then bs, best = score, cell end
      end
    end
    if best then g.cur = { best[1], best[2] }; tone(1) end
    return
  end
  if b ~= "a" then return end
  local r, c = g.cur[1], g.cur[2]
  local pc = g.board[r * 8 + c]
  if pc and pc.p == g.turn and not g.chain then
    if g.sel and g.sel[1] == r and g.sel[2] == c then g.sel = nil; g.msg = "À " .. g.names[g.turn + 1] .. " !"
    else
      g.sel = { r, c }
      g.msg = "Choisis une case qui brille."
      PROF.damSnap(g)   -- curseur directement sur la premiere arrivee valide
    end
    tone(1); return
  end
  if not g.sel then return end
  for _, m in ipairs(PROF.damMoves(g, g.sel[1], g.sel[2])) do
    if m[1] == r and m[2] == c then
      local again, crowned, took = PROF.damDo(g, g.sel[1], g.sel[2], m)
      if again then g.sel = { r, c }; g.msg = "Encore un saut ! Continue, " .. g.names[g.turn + 1] .. "."; PROF.damSnap(g); return end
      local who = g.names[g.turn + 1]
      PROF.damEndTurn(g)
      if not g.over and (crowned or took) then
        g.msg = (crowned and "Le pion de " .. who .. " devient une reine ! " or "Bien joué, " .. who .. " prend un pion ! ") .. g.msg
      end
      return
    end
  end
end
function PROF.drawDames()
  local g = PROF.dam; if not g then return end
  local bg = img("assets/oie/mat.jpg")
  love.graphics.setColor(1, 1, 1)
  if bg then love.graphics.draw(bg, 0, 0, 0, W / bg:getWidth(), H / bg:getHeight()) else love.graphics.clear(0.56, 0.7, 0.54) end
  waveTitle(g.robot and "Les dames avec Okaï" or "Les dames à deux")
  wavePanel(60, 48, 520, 40)
  love.graphics.setFont(fonts.m); love.graphics.setColor(PURPLE); love.graphics.printf(g.msg, 70, 54, 500, "center")
  local bx, by, bw, bh = 66, 94, 356, 337
  local board = img("assets/dames/board.jpg")
  if board then love.graphics.setColor(1, 1, 1); love.graphics.draw(board, bx, by, 0, bw / board:getWidth(), bh / board:getHeight()) end
  local function cellXY(r, c)
    return bx + (6.63 + c * 86.5 / 8) / 100 * bw, by + (6.46 + r * 85.5 / 8) / 100 * bh, 86.5 / 8 / 100 * bw, 85.5 / 8 / 100 * bh
  end
  local targets = {}
  if g.sel then for _, m in ipairs(PROF.damMoves(g, g.sel[1], g.sel[2])) do targets[m[1] * 8 + m[2]] = true end end
  local playable = {}
  if not g.sel then for _, cell in ipairs(PROF.damPlayable(g)) do playable[cell[1] * 8 + cell[2]] = true end end
  for r = 0, 7 do for c = 0, 7 do
    local x, y, cw, ch = cellXY(r, c)
    if g.last and (g.last[1] == r * 8 + c or g.last[2] == r * 8 + c) then
      love.graphics.setColor(1, 0.96, 0.65, 0.45); love.graphics.rectangle("fill", x, y, cw, ch, 6)
    end
    if targets[r * 8 + c] then
      love.graphics.setColor(1, 0.96, 0.65, 0.8); love.graphics.circle("fill", x + cw / 2, y + ch / 2, 10)
      love.graphics.setColor(1, 1, 1); love.graphics.setLineWidth(2); love.graphics.circle("line", x + cw / 2, y + ch / 2, 10); love.graphics.setLineWidth(1)
    end
    local pc = g.board[r * 8 + c]
    if pc then
      local col = pc.p == 0 and "lilas" or "menthe"
      drawIconFit("assets/dames/" .. (pc.q and "q_" or "p_") .. col .. ".png", x + cw * 0.06, y + ch * 0.06, cw * 0.88, ch * 0.88)
    end
    if playable[r * 8 + c] then   -- pions jouables seulement, en surbrillance (bloc remis a sa place : il avait atterri dans le solitaire et le faisait planter)
      love.graphics.setColor(1, 0.9, 0.3, 0.75 + 0.25 * math.sin(love.timer.getTime() * 5))
      love.graphics.setLineWidth(3); love.graphics.circle("line", x + cw / 2, y + ch / 2, cw * 0.42); love.graphics.setLineWidth(1)
    end
    if g.sel and g.sel[1] == r and g.sel[2] == c then
      love.graphics.setColor(1, 0.9, 0.3); love.graphics.setLineWidth(4); love.graphics.rectangle("line", x + 2, y + 2, cw - 4, ch - 4, 8); love.graphics.setLineWidth(1)
    end
    if g.cur[1] == r and g.cur[2] == c and not g.over then
      love.graphics.setColor(0.25, 0.7, 0.3); love.graphics.setLineWidth(4); love.graphics.rectangle("line", x, y, cw, ch, 8); love.graphics.setLineWidth(1)
    end
  end end
  wavePanel(438, 94, 188, 337)
  for p = 0, 1 do
    local y = 116 + p * 92
    if g.turn == p and not g.over then love.graphics.setColor(0.98, 0.9, 0.6, 0.9); love.graphics.rectangle("fill", 446, y - 6, 172, 80, 12) end
    drawIconFit("assets/dames/p_" .. (p == 0 and "lilas" or "menthe") .. ".png", 452, y, 40, 40)
    love.graphics.setFont(fonts.b); love.graphics.setColor(PURPLE); DATA.fitLine(g.names[p + 1], 498, y + 6, 116)
    local n = PROF.damCount(g, p)
    love.graphics.setFont(fonts.m); love.graphics.printf(n .. " pion" .. (n > 1 and "s" or ""), 452, y + 46, 160, "left")
  end
  love.graphics.setFont(fonts.m); love.graphics.setColor(PURPLE)
  love.graphics.printf(g.over and "A : rejouer" or "Flèches : viser\nA : choisir,\npuis poser", 438, 330, 188, "center")
  love.graphics.setColor(1, 0.98, 0.92, 0.95); love.graphics.rectangle("fill", 150, H - 42, 340, 34, 17)
  love.graphics.setFont(fonts.m); love.graphics.setColor(PURPLE)
  love.graphics.printf("A : choisir / poser    B : quitter", 150, H - 36, 340, "center")
end

local function waveUpdate(dt)
  if scene == "solitaire" then solitUpdate(dt)
  elseif scene == "oie" then PROF.oieUpdate(dt)
  elseif scene == "dames" then PROF.damUpdate(dt)
  elseif scene == "morpion" and morpG and morpG.robot and morpG.turn == "nijan" and not morpG.over then
    morpG.t = morpG.t - dt
    if morpG.t <= 0 then morpAi(morpG) end
  elseif scene == "p4" and p4G and p4G.robot and p4G.turn == "lila" and not p4G.over then
    p4G.t = p4G.t - dt
    if p4G.t <= 0 then p4Ai(p4G) end
  end
end

-- liste unique des jeux du coffre a jouets
local GAMES = {
  { n = "Memory", start = function() startMemory() end },
  { n = "Coquillages chantants", start = function() startRythme() end },
  { n = "Dessins à colorier", start = function() startColoring() end },
  { n = "Puzzle", start = function() startPuzzle() end },
  { n = "Solitaire des perles", start = function() startSolitaire() end },
  { n = "Morpion", start = function() PROF.openVersus("morpion") end },
  { n = "Puissance 4", start = function() PROF.openVersus("p4") end },
  { n = "Échelles de l'île (oie)", start = function() PROF.openVersus("oie") end },
  { n = "Les dames", start = function() PROF.openVersus("dames") end },
  { n = "Profils de jeu", start = function() PROF.openProfiles() end },
}
local function gameNames()
  local t = {}
  for i, g in ipairs(GAMES) do t[i] = g.n end
  return t
end



WAVE.drawMap, WAVE.drawNature, WAVE.natureCats = drawMap, drawNature, natureCats
WAVE.drawJournal, WAVE.journalEntries = drawJournal, journalEntries
WAVE.puzzlePress, WAVE.drawPuzzle = puzzlePress, drawPuzzle
WAVE.solitPress, WAVE.drawSolitaire = solitPress, drawSolitaire
WAVE.morpPress, WAVE.drawMorpion = morpPress, drawMorpion
WAVE.p4Press, WAVE.drawP4 = p4Press, drawP4
WAVE.profPress, WAVE.drawProfiles = PROF.profPress, PROF.drawProfiles
WAVE.vsPress, WAVE.drawVersus, WAVE.openVersus = PROF.vsPress, PROF.drawVersus, PROF.openVersus
WAVE.kbPress, WAVE.drawKb = PROF.kbPress, PROF.drawKb
WAVE.oiePress, WAVE.drawOie = PROF.oiePress, PROF.drawOie
WAVE.damPress, WAVE.drawDames = PROF.damPress, PROF.drawDames
WAVE.PROF = PROF
WAVE.waveUpdate, WAVE.GAMES, WAVE.gameNames = waveUpdate, GAMES, gameNames
WAVE.puzzle = function() return puzzleG end
WAVE.solit = function() return solitG end
WAVE.morp = function() return morpG end
WAVE.p4 = function() return p4G end
WAVE.waveBack, WAVE.wavePanel, WAVE.waveTitle, WAVE.waveFooter, WAVE.drawIconFit = waveBack, wavePanel, waveTitle, waveFooter, drawIconFit
end
do
local waveBack, wavePanel, waveTitle, waveFooter, drawIconFit = WAVE.waveBack, WAVE.wavePanel, WAVE.waveTitle, WAVE.waveFooter, WAVE.drawIconFit
-- ---------- histoire du début illustrée (mode Histoire, comme le web) ----------
local INTRO_PAGES = {
  { img = "lac", text = "Il y a très longtemps vivait Gaïkin, un grand cygne blanc." },
  { img = "lac", text = "Ses plumes nourrissaient le lac et les plantes." },
  { img = "lac", text = "L'eau était pure, et les poissons et les fleurs étaient partout !" },
  { img = "pirates", text = "Un jour, des pirates sont arrivés sur de grands bateaux." },
  { img = "pirates", text = "Ils voulaient capturer Gaïkin et prendre ses précieuses plumes." },
  { img = "depart", text = "Gaïkin a eu très peur…" },
  { img = "depart", text = "Il s'est envolé loin, très loin de l'île, pour être en sécurité." },
  { img = "promesse", text = "Quelques jours plus tard, Gaïkin est revenu en secret." },
  { img = "promesse", text = "Il a confié ses plus belles plumes à des habitants de confiance." },
  { img = "promesse", text = "« Le jour où quelqu'un de confiance les réunira, je reviendrai. »" },
  { img = "trouble", text = "Depuis, les années ont passé." },
  { img = "trouble", text = "Sans Gaïkin, le lac et toute l'île se sont affaiblis." },
  { img = "fete_prep", text = "Aujourd'hui, la grande fête de l'île approche !" },
  { img = "fete_prep", text = "Myah va aider tout le village à la préparer." },
  { img = "fete_prep", text = "Et si, le soir de la fête, Gaïkin faisait son grand retour ?" },
  { img = "fete_prep", text = "Ta mission : aide les habitants et gagne leur confiance." },
  { img = "fete_prep", text = "Ils te confieront leurs plumes, une à une." },
  { img = "fete_prep", text = "Quand tu les auras toutes réunies, Gaïkin reviendra !" },
  { img = "fete_prep", text = "Pour commencer, descends l'échelle : ta maman Miraaï t'attend !" },
}
do   -- histoire du debut : memes illustrations, texte decoupe en petites pages
  local out = {}
  for _, pg in ipairs(INTRO_PAGES) do for _, t in ipairs(paginate({ pg.text })) do out[#out + 1] = { img = pg.img, text = t } end end
  INTRO_PAGES = out
end
local storyG, tutoG
local function startStory(after)
  storyG = { i = 1, after = after }
  scene = "story"
end
local function storyPress(b)
  local g = storyG; if not g then scene = waveBack(); return end
  if b == "b" or b == "start" then
    local after = g.after; storyG = nil; scene = waveBack()
    if after then after() end
  elseif b == "a" then
    g.i = g.i + 1; tone(1)
    if g.i > #INTRO_PAGES then
      local after = g.after; storyG = nil; scene = waveBack()
      if after then after() end
    end
  end
end
local function drawStory()
  love.graphics.clear(0.07, 0.06, 0.16)
  local g = storyG; if not g then return end
  local page = INTRO_PAGES[g.i]
  drawIconFit("assets/story/" .. page.img .. ".jpg", 60, 14, 520, 252)
  wavePanel(36, 278, W - 72, 148)
  love.graphics.setFont(fonts.dlg); love.graphics.setColor(PURPLE)
  love.graphics.printf(page.text, 58, 298, W - 116, "center")
  DATA.btnBadge(66, 400, "B", 17)
  love.graphics.setFont(fonts.m); love.graphics.setColor(0.5, 0.4, 0.6)
  love.graphics.printf("passer", 90, 388, 90, "left")
  DATA.suiteBadge(W - 36, 426, g.i, #INTRO_PAGES)
end

-- ---------- petit tutoriel des touches ----------
local function tutoPages()
  local pages = {
    { btn = "+", col = { 0.45, 0.4, 0.6 }, t = "Marcher", d = "La croix ou le stick de gauche pour marcher. Le stick de droite pour regarder autour." },
    { btn = "A", col = { 0.88, 0.3, 0.3 }, t = "Bouton A, le rouge", d = "Parler aux habitants, agir, ramasser, valider. C'est le bouton le plus important !" },
    { btn = "B", col = { 0.95, 0.8, 0.25 }, t = "Bouton B, le jaune", d = "Garde B appuyé pour courir. B sert aussi à revenir en arrière." },
    { btn = "Y", col = { 0.35, 0.75, 0.4 }, t = "Bouton Y, le vert", d = "Y ouvre ton sac à dos. Ton téléphone est dedans : appuie sur X. Le soir, L1/R1 pour ta longue-vue." },
    { btn = "L1 R1", col = { 0.4, 0.65, 0.85 }, t = "Changer d'outil", d = "L1 et R1 changent d'outil : main libre, panier, filet, canne à pêche, longue-vue le soir." },
    { btn = "L2 R2", col = { 0.55, 0.45, 0.8 }, t = "Sac et bloc-notes", d = "L2 ouvre ton sac. R2 ouvre ton bloc-notes, avec tes missions et leurs cases à cocher." },
    { btn = "X", col = { 0.35, 0.55, 0.9 }, t = "Bouton X, le bleu", d = "X montre la carte de l'île. START ouvre le menu. SELECT montre l'aide des touches." },
    { btn = "START", col = { 0.45, 0.4, 0.6 }, t = "Coincée ? Sauvetage", d = "Coincée dans le décor ? START, puis Sauvetage : Myah revient sur un chemin libre." },
  }
  if isBalade() then
    pages[#pages + 1] = { btn = "Go", col = { 0.4, 0.78, 0.45 }, t = "Mode Balade", d = "Promène-toi librement. En discutant, les habitants peuvent proposer un coup de main : sans ordre, sans obligation." }
  else
    pages[#pages + 1] = { btn = "!", col = { 0.98, 0.62, 0.2 }, t = "Mode Histoire", d = "Suis le point d'exclamation au-dessus des habitants. Ton bloc-notes, avec R2, te dit quoi rapporter." }
  end
  return pages
end
local function startTuto(after)
  tutoG = { i = 1, pages = tutoPages(), after = after }
  scene = "tuto"
end
local function tutoPress(b)
  local g = tutoG; if not g then scene = waveBack(); return end
  if b == "b" or b == "start" then
    local after = g.after; tutoG = nil; scene = waveBack()
    if after then after() end
  elseif b == "a" then
    g.i = g.i + 1; tone(1)
    if g.i > #g.pages then
      local after = g.after; tutoG = nil; scene = waveBack()
      if after then after() end
    end
  end
end
local function drawTuto()
  love.graphics.clear(0.9, 0.86, 0.97)
  local g = tutoG; if not g then return end
  local page = g.pages[g.i]
  waveTitle("Les touches de la console")
  wavePanel(55, 74, W - 110, 336)
  love.graphics.setColor(page.col[1], page.col[2], page.col[3])
  love.graphics.circle("fill", W / 2, 168, 46)
  love.graphics.setColor(1, 1, 1); love.graphics.setFont(#page.btn > 3 and fonts.b or fonts.l)
  love.graphics.printf(page.btn, W / 2 - 60, #page.btn > 3 and 155 or 150, 120, "center")
  love.graphics.setFont(fonts.b); love.graphics.setColor(0.78, 0.27, 0.48)
  love.graphics.printf(page.t, 90, 232, W - 180, "center")
  love.graphics.setFont(fonts.dlg); love.graphics.setColor(PURPLE)
  love.graphics.printf(page.d, 85, 272, W - 170, "center")
  DATA.btnBadge(85, 384, "B", 17)
  love.graphics.setFont(fonts.m); love.graphics.setColor(0.5, 0.4, 0.6)
  love.graphics.printf("passer", 109, 372, 90, "left")
  DATA.suiteBadge(W - 55, 410, g.i, #g.pages)
end

-- démarrage d'une nouvelle partie : histoire (mode Histoire), puis tuto, puis Miraaï
local function beginNewGame()
  local function mirai()
    if isBalade() then openDialog("Miraaï, ta maman", { "Bonjour ma chérie !", "Descends l'échelle, je t'attends en bas.", "Promène-toi librement sur l'île, à ton rythme !" })
    else openDialog("Miraaï, ta maman", { "Bonjour ma chérie !", "Descends l'échelle, je t'attends en bas.", "J'ai besoin de toi pour la fête du Cygne." }) end
  end
  local function tuto()
    if not S.tutoSeen then S.tutoSeen = true; saveGame(); startTuto(mirai) else mirai() end
  end
  if isBalade() then tuto()
  elseif not S.introSeen then S.introSeen = true; saveGame(); startStory(tuto)
  else tuto() end
end

WAVE.storyPress, WAVE.drawStory = storyPress, drawStory
WAVE.tutoPress, WAVE.drawTuto, WAVE.startTuto = tutoPress, drawTuto, startTuto
WAVE.beginNewGame = beginNewGame
WAVE.story = function() return storyG end
WAVE.tuto = function() return tutoG end

-- ======================= le potager / la jardinière (comme la V mobile) =======================
-- Menu avec la jardinière : 9 cases, on pose les graines, on arrose, ça pousse
-- (8 s terre arrosée, 37 s pousse, 45 s légume qui sort = 90 s, comme le web), on cueille.
local VEG = { { k = "patate", n = "Patate douce" }, { k = "gingembre", n = "Gingembre" },
  { k = "arachide", n = "Cacahuètes" }, { k = "taro", n = "Igname" }, { k = "mais", n = "Maïs" },
  { k = "csucre", n = "Canne à sucre" }, { k = "camomille", n = "Camomille" },
  { k = "menthe", n = "Menthe" }, { k = "citronnelle", n = "Citronnelle" }, { k = "aloe", n = "Aloe vera" } }
local GPTS = { { 49.5, 21.7 }, { 33.9, 33.6 }, { 64.8, 33.6 }, { 20.1, 45.0 }, { 49.5, 45.0 },
  { 78.9, 45.0 }, { 33.9, 56.7 }, { 64.6, 56.7 }, { 49.5, 68.9 } }   -- centres des cases, % de l'image (web)
-- jardiniere de l'ile Koala : patate, citronnelle et aloe vera (web GPTS_K)
local GPTS_H = GPTS
local GPTS_K = { { 51.0, 39.9 }, { 59.4, 44.7 }, { 67.9, 49.5 }, { 41.9, 44.6 }, { 50.4, 49.4 }, { 58.9, 54.3 }, { 32.9, 49.3 }, { 41.4, 54.2 }, { 49.9, 59.0 } }
local SEEDS_H, SEEDS_K = { 1, 2, 3, 4, 5, 6, 7, 8, 9 }, { 1, 9, 10 }
local gKob = false
local function gBed() return gKob and S.gardenK or S.garden end
local gardenG = { sel = 5, pick = false, seed = 5, msg = "" }
local function gardenEnsure()
  if not S then return end
  if type(S.garden) ~= "table" then
    S.garden = {}
    for i = 1, 9 do S.garden[i] = { c = -1, w = 0, e = 0 } end
    -- le premier sachet offert par Maman, comme le web (SD_GIFT)
    for k, n in pairs({ mais = 2, csucre = 1, patate = 2, taro = 1, arachide = 2 }) do give("sd_" .. k, n) end
  end
  if type(S.gardenK) ~= "table" then S.gardenK = {} end
  for i = 1, 9 do if type(S.gardenK[i]) ~= "table" then S.gardenK[i] = { c = -1, w = 0, e = 0 } end end
  for i = 1, 9 do if type(S.garden[i]) ~= "table" then S.garden[i] = { c = -1, w = 0, e = 0 } end end
end
local function gStage(p)
  if not p or (p.c or -1) < 0 then return -1 end
  if not p.w or p.w == 0 then return 0 end
  local e = p.e or 0
  return e < 8 and 1 or e < 45 and 2 or e < 90 and 3 or 4
end
local function gardenUpdate(dt)
  if not S then return end
  for _, bed in ipairs({ S.garden or {}, S.gardenK or {} }) do
    for _, p in ipairs(bed) do
      if (p.c or -1) >= 0 and p.w and p.w ~= 0 and (p.e or 0) < 90 then p.e = (p.e or 0) + dt end
    end
  end
end
local function gardenOpen(kob)
  gKob = kob == true; GPTS = gKob and GPTS_K or GPTS_H
  gardenEnsure(); gardenG.pick = false; gardenG.seed = gKob and 1 or 5
  gardenG.msg = "A : planter, arroser ou cueillir."
  scene = "garden"; tone(2)
end
local function gardenPress(b)
  gardenEnsure()
  local g = gardenG
  local seeds = gKob and SEEDS_K or SEEDS_H
  if g.pick then
    if b == "b" then g.pick = false; g.msg = "Flèches : choisir une case. A : planter, arroser ou cueillir."
    elseif b == "dpup" then g.seed = (g.seed - 2) % #seeds + 1; tone(1)
    elseif b == "dpdown" then g.seed = g.seed % #seeds + 1; tone(1)
    elseif b == "a" then
      local v = VEG[seeds[g.seed]]
      if inv("sd_" .. v.k) > 0 then
        S.inv["sd_" .. v.k] = inv("sd_" .. v.k) - 1
        gBed()[g.sel] = { c = seeds[g.seed], w = 0, e = 0 }
        g.pick = false; saveGame(); tone(3)
        g.msg = v.n .. " planté ! A sur la case pour arroser."
      else g.msg = "Plus de graines de " .. v.n .. (gKob and ". Tomba en donne, va lui parler." or ". Kykah en vend à l'épicerie."); tone(5) end
    end
    return
  end
  if b == "b" or b == "start" then scene = place and "inside" or "world"; saveGame(); return end
  if b == "dpleft" or b == "dpright" or b == "dpup" or b == "dpdown" then
    local cx, cy = GPTS[g.sel][1], GPTS[g.sel][2]
    local best, bd = g.sel, 1e9
    for i, pt in ipairs(GPTS) do
      local dx, dy = pt[1] - cx, pt[2] - cy
      local ok = (b == "dpleft" and dx < -4) or (b == "dpright" and dx > 4) or (b == "dpup" and dy < -4) or (b == "dpdown" and dy > 4)
      if ok then local d = dx * dx + dy * dy; if d < bd then bd, best = d, i end end
    end
    g.sel = best; tone(1); return
  end
  if b == "x" then   -- tout arroser, comme le bouton du web
    local n = 0
    for _, p in ipairs(gBed()) do if gStage(p) == 0 then p.w, p.e, n = 1, 0, n + 1 end end
    g.msg = n > 0 and "Tout est arrosé ! Ça va pousser." or "Rien à arroser pour le moment."
    if n > 0 then saveGame(); tone(4) end
    return
  end
  if b == "y" then   -- tout cueillir
    local n, got = 0, {}
    for i, p in ipairs(gBed()) do
      if gStage(p) == 4 then give(VEG[p.c].k); got[VEG[p.c].k] = (got[VEG[p.c].k] or 0) + 1; gBed()[i] = { c = -1, w = 0, e = 0 }; n = n + 1 end
    end
    for k, c in pairs(got) do DATA.got(k, c) end
    g.msg = n > 0 and "Quelle belle récolte !" or "Rien n'est encore prêt à cueillir."
    if n > 0 then saveGame(); tone(3) end
    return
  end
  if b ~= "a" then return end
  local p, st = gBed()[g.sel], gStage(gBed()[g.sel])
  if st == -1 then g.pick = true; g.msg = "Quel légume veux-tu planter ?"
  elseif st == 0 then p.w, p.e = 1, 0; saveGame(); tone(4); g.msg = "Terre arrosée ! Patience, une pousse va sortir."
  elseif st == 4 then
    local v = VEG[p.c]; give(v.k); gBed()[g.sel] = { c = -1, w = 0, e = 0 }; saveGame(); tone(3)
    DATA.got(v.k); g.msg = "Cueilli !"
  else
    local left = math.max(1, math.ceil(90 - (p.e or 0)))
    g.msg = (st == 1 and "La terre est bien arrosée. " or st == 2 and "Une petite pousse ! " or "Le légume sort de terre ! ")
      .. "Encore " .. left .. " s de patience…"
  end
end
local function drawGarden()
  gardenEnsure()
  love.graphics.clear(0.84, 0.92, 0.78)
  waveTitle(gKob and "La jardinière de Tomba" or "Le potager")
  local bx, by, bw, bh = 24, 62, 384, 340
  local bed = img(gKob and "assets/garden/bed_kob.jpg" or "assets/garden/bed.jpg")
  love.graphics.setColor(1, 1, 1); love.graphics.rectangle("fill", bx - 5, by - 5, bw + 10, bh + 10, 14)
  if bed then love.graphics.setColor(1, 1, 1); love.graphics.draw(bed, bx, by, 0, bw / bed:getWidth(), bh / bed:getHeight())
  else -- image absente de la carte : terre et 9 cases dessinees, jamais un grand blanc
    love.graphics.setColor(0.45, 0.32, 0.2); love.graphics.rectangle("fill", bx, by, bw, bh, 10)
    love.graphics.setColor(0.36, 0.24, 0.14)
    for _, pt in ipairs(GPTS) do love.graphics.ellipse("fill", bx + pt[1] / 100 * bw, by + pt[2] / 100 * bh, 52, 30) end
    love.graphics.setColor(1, 0.98, 0.92, 0.96); love.graphics.rectangle("fill", bx + 32, by + bh - 74, bw - 64, 62, 14)
    love.graphics.setFont(fonts.m); love.graphics.setColor(PURPLE)
    love.graphics.printf("Image du potager manquante.\nRecopie le nouveau paquet, ta partie est en sécurité.", bx + 40, by + bh - 68, bw - 80, "center")
  end
  for i, pt in ipairs(GPTS) do
    local x, y = bx + pt[1] / 100 * bw, by + pt[2] / 100 * bh
    local p, st = gBed()[i], gStage(gBed()[i])
    if st >= 1 then love.graphics.setColor(0.16, 0.08, 0.03, 0.55); love.graphics.ellipse("fill", x, y + (gKob and 2 or 8), gKob and 15 or 30, gKob and 7 or 13) end
    if st == 0 then
      love.graphics.setColor(0.54, 0.35, 0.2); love.graphics.ellipse("fill", x, y + (gKob and 1 or 6), gKob and 11 or 17, gKob and 5 or 8)
      love.graphics.setColor(0.35, 0.2, 0.1); love.graphics.ellipse("fill", x, y + (gKob and -1 or 3), gKob and 6 or 10, gKob and 3 or 5)
    elseif st >= 2 then
      local pre = st == 2 and "p1_" or st == 3 and "p2_" or "pl_"
      local sz = (st == 2 and 52 or st == 3 and 78 or 98) * (gKob and 0.62 or 1)
      drawIconFit("assets/garden/" .. pre .. VEG[p.c].k .. ".png", x - sz / 2, y - sz + (gKob and 7 or 14), sz, sz)
      if st == 4 then
        love.graphics.setColor(0.18, 0.62, 0.28); local cy = gKob and 26 or 52; local cx = gKob and 14 or 24; love.graphics.circle("fill", x + cx, y - cy, gKob and 10 or 13)
        love.graphics.setColor(1, 1, 1); love.graphics.setFont(fonts.b); DATA.checkMark(x + cx, y - cy, gKob and 6 or 8)
      end
    end
    if i == gardenG.sel then
      local pu = 3 + math.sin(love.timer.getTime() * 5) * 1.5
      love.graphics.setColor(1, 0.94, 0.55, 0.9); love.graphics.setLineWidth(4)
      if gKob then love.graphics.ellipse("line", x, y, 16 + pu, 9 + pu / 2) else love.graphics.ellipse("line", x, y + 8, 34 + pu, 16 + pu / 2) end; love.graphics.setLineWidth(1)
    end
  end
  wavePanel(424, 62, 192, 340)
  love.graphics.setFont(fonts.b); love.graphics.setColor(0.78, 0.27, 0.48)
  love.graphics.printf(gardenG.pick and "Les graines" or "La jardinière", 424, 74, 192, "center")
  if gardenG.pick then
    for j, vi in ipairs(gKob and SEEDS_K or SEEDS_H) do
      local v = VEG[vi]
      local y = 104 + (j - 1) * 31
      if j == gardenG.seed then love.graphics.setColor(0.91, 0.86, 0.98); love.graphics.rectangle("fill", 432, y - 3, 176, 29, 10) end
      drawIconFit("assets/garden/gr_" .. v.k .. ".png", 436, y - 2, 28, 28)
      love.graphics.setFont(fonts.s); love.graphics.setColor(PURPLE)
      love.graphics.print(v.n:gsub("Canne à sucre", "Canne sucre"), 468, y + 4)
      love.graphics.setColor(inv("sd_" .. v.k) > 0 and { 0.15, 0.5, 0.22 } or { 0.75, 0.22, 0.22 })
      love.graphics.printf("x" .. inv("sd_" .. v.k), 572, y + 4, 36, "right")
    end
  else
    local p, st = gBed()[gardenG.sel], gStage(gBed()[gardenG.sel])
    love.graphics.setFont(fonts.m); love.graphics.setColor(PURPLE)
    local txt = st == -1 and "Case vide.\n\nA : choisir\ndes graines\net les poser."
      or st == 0 and (VEG[p.c].n .. "\nplanté.\n\nA : arroser\nla terre.")
      or st == 4 and (VEG[p.c].n .. "\nest prêt !\n\nA : cueillir.")
      or (VEG[p.c].n .. "\npousse…\n\nEncore " .. math.max(1, math.ceil(90 - (p.e or 0))) .. " s.\nPatience !")
    love.graphics.printf(txt, 438, 118, 164, "left")
    if st >= 2 then drawIconFit("assets/garden/" .. (st == 2 and "p1_" or st == 3 and "p2_" or "pl_") .. VEG[p.c].k .. ".png", 478, 242, 84, 84) end
    love.graphics.setFont(fonts.m); love.graphics.setColor(0.36, 0.26, 0.5)
    love.graphics.printf("X : tout arroser\nY : tout cueillir", 438, 340, 164, "left")
  end
  love.graphics.setFont(fonts.m); love.graphics.setColor(1, 1, 1)
  love.graphics.printf(gardenG.msg, 24, 410, W - 48, "center")
  waveFooter(gardenG.pick and "Flèches : graine    A : poser    B : retour" or "Flèches : case    A : agir    B : fermer")
end
WAVE.gardenOpen, WAVE.gardenPress, WAVE.drawGarden, WAVE.gardenUpdate = gardenOpen, gardenPress, drawGarden, gardenUpdate
WAVE.garden = function() return gardenG end
end

local startKitchen, cookPress, cookG  -- déclarés plus bas, avec l'écran de cuisine
-- interactions d'interieur, comme la version web (invites courtes)
local SPOTS = {
  obs = { { x = 300, y = 760, hx = 300, hy = 715, hr = 22, label = "A : regarder dans la longue-vue", act = "scope" } },   -- Bebelita : seule la longue-vue de gauche, celle de droite supprimee comme sur le web
  home = { { x = 699, y = 240, hx = 695, hy = 218, hr = 20, up = true, label = "A : ouvrir le coffre à jouets", act = "toys" }, -- halo sur le coffre lui-meme
           { x = 260, y = 620, hx = 330, hy = 560, hr = 22, label = "A : la cuisine", act = "kitchen" },
           { x = 845, y = 295, hx = 850, hy = 208, hr = 20, up = true, label = "A : dormir un peu", act = "sleep" },   -- halo sur le lit superposé lui-même, invite tolérante au sol devant
           { x = 655, y = 285, hx = 518, hy = 192, hr = 22, up = true, label = "A : dormir un peu", act = "sleep" },   -- halo sur le grand lit lui-même
           { x = 937, y = 590, hx = 937, hy = 512, hr = 18, label = "A : prendre une douche", act = "shower" }, -- halo sur la cabine de douche elle-meme
           { x = 1103, y = 655, hx = 1098, hy = 545, hr = 20, label = "A : se laver les mains", act = "sink" },
           { x = 1150, y = 630, hx = 1205, hy = 582, hr = 16, label = "A : les toilettes", act = "toilet" },
           { x = 1103, y = 618, hx = 1143, hy = 446, hr = 16, label = "A : le miroir", act = "mirror" },
           { x = 520, y = 700, hx = 520, hy = 682, hr = 14, label = "A : décorer la maison", act = "deco" },
           { x = 722, y = 598, hx = 722, hy = 556, hr = 18, label = "A : monter à l'étage", act = "ladderUp" },   -- halo sur l'echelle, transition directe
           { x = 722, y = 300, hx = 722, hy = 318, hr = 18, up = true, label = "A : descendre", act = "ladderDown" } },
  care = { { x = 620, y = 840, hx = 620, hy = 800, hr = 22, label = "A : le lit de soin", act = "carebed" } },
  hall = { { x = 610, y = 860, hx = 610, hy = 820, hr = 22, label = "A : Maïmaï et sa boutique", act = "counter" } },
  museum = { { x = 384, y = 785, hx = 384, hy = 680, hr = 22, label = "A : regarder la vitrine", act = "vitrine" },
             { x = 397, y = 600, hx = 397, hy = 556, hr = 18, label = "A : monter à la mezzanine", act = "ladderUp" },
             { x = 397, y = 422, hx = 397, hy = 440, hr = 18, up = true, label = "A : descendre", act = "ladderDown" } },
  boat = { { x = 800, y = 492, hx = 800, hy = 470, hr = 22, label = "A : descendre dans la cale", act = "cabin" } },
  cabin = { { x = 560, y = 520, hx = 560, hy = 485, hr = 22, label = "A : le lit de Zyno", act = "cabinbed" },
            { x = 678, y = 598, hx = 678, hy = 560, hr = 22, label = "A : remonter sur le pont", act = "cabinup" } },
  ukai = { { x = 600, y = 720, hx = 600, hy = 685, hr = 22, label = "A : la grande table", act = "table" },
           { x = 900, y = 690, hx = 900, hy = 625, hr = 20, label = "A : se laver les mains", act = "sink" },
           { x = 1050, y = 685, hx = 1050, hy = 650, hr = 22, label = "A : prendre un bain", act = "bath" },
           { x = 722, y = 560, hx = 722, hy = 556, hr = 18, label = "A : monter à l'étage", act = "ladderUp" },
           { x = 722, y = 300, hx = 722, hy = 318, hr = 18, up = true, label = "A : descendre", act = "ladderDown" } },   -- toilettes Ukai : comme le web, pas chez elle, aucune invite
  epicerie = { { x = 640, y = 690, hx = 640, hy = 585, hr = 22, label = "A : voir la boutique", act = "shopEpi" } },
  poissonnerie = { { x = 620, y = 730, hx = 620, hy = 605, hr = 22, label = "A : voir la poissonnerie", act = "shopPoi" } },
  kobhak = { { x = 275, y = 612, hx = 252, hy = 628, hr = 24, label = "A : rentrer en bateau", act = "kobReturn" } },   -- halo petit sur le ponton, A tolerant pres du bateau
}
-- Chemins de Myah traces par Bebelita (2026-12-17) : couloirs prioritaires,
-- toujours croises avec les sols/blocs web et le masque de marche : jamais
-- sur le mobilier, jamais sur le lac, l'eau ou le vide, et dehors elle suit
-- les chemins dessines quand il y en a. Disques d'acces autour des portes,
-- sorties, echelles, interactions, coffres et recoltes pour tout relier.
-- Ancienne sauvegarde hors couloir : elle ne peut qu'y revenir en douceur.
DATA.traceBuckets = {}
DATA.traceSegDist = function(x, y, s, i)
  local x0, y0, x1, y1 = s[i], s[i + 1], s[i + 2], s[i + 3]
  local dx, dy = x1 - x0, y1 - y0
  local l2 = dx * dx + dy * dy
  local t = l2 > 0 and math.max(0, math.min(1, ((x - x0) * dx + (y - y0) * dy) / l2)) or 0
  return dist(x, y, x0 + t * dx, y0 + t * dy)
end
DATA.traceBucket = function(id)
  if DATA.traceBuckets[id] then return DATA.traceBuckets[id] end
  local T, b = DATA.traces[id], {}
  if T then
    for i = 1, #T.segs, 4 do
      for bx = math.floor((math.min(T.segs[i], T.segs[i + 2]) - T.r) / 64), math.floor((math.max(T.segs[i], T.segs[i + 2]) + T.r) / 64) do
        for by = math.floor((math.min(T.segs[i + 1], T.segs[i + 3]) - T.r) / 64), math.floor((math.max(T.segs[i + 1], T.segs[i + 3]) + T.r) / 64) do
          local k = bx + by * 1000; b[k] = b[k] or {}; b[k][#b[k] + 1] = i
        end
      end
    end
  end
  DATA.traceBuckets[id] = b
  return b
end
DATA.traceOk = function(id, x, y)
  local T = DATA.traces[id]
  if not T then return true end
  if T.red then for i = 1, #T.red, 4 do if DATA.traceSegDist(x, y, T.red, i) <= 20 then return false end end end
  local bucket = DATA.traceBucket(id)[math.floor(x / 64) + math.floor(y / 64) * 1000]
  if not bucket then return false end
  for _, i in ipairs(bucket) do if DATA.traceSegDist(x, y, T.segs, i) <= T.r then return true end end
  return false
end
DATA.traceNear = function(id, x, y)   -- distance au couloir le plus proche (retour doux)
  local T = DATA.traces[id]
  if not T then return 0 end
  local best = 1e9
  for i = 1, #T.segs, 4 do
    if math.abs(T.segs[i] - x) < 300 and math.abs(T.segs[i + 1] - y) < 300 then
      local d = DATA.traceSegDist(x, y, T.segs, i)
      if d < best then best = d end
    end
  end
  return best
end
DATA.treeFirst = function()   -- panier en main, au pied d'un arbre : on cueille, avant le potager, les portes et les animaux
  if not place and TOOLS[tool].k == "axe" then local t = DATA.BR.near(); return t and not DATA.BR.isCut(t) and dist(t.x, t.y, player.x, player.y) < dist(241, 156, player.x, player.y) or false end
  if place or TOOLS[tool].k ~= "basket" then return false end
  for _, t in ipairs(trees) do local d = dist(t.x, t.y, player.x, player.y); if t.fruits > 0 and not DATA.BR.isCut(t) and d < (t.kind == "plantain" and 36 or 28) and d < dist(241, 156, player.x, player.y) then return true end end
  return false
end
DATA.APLAT = { { 349, 419, 361, 430 }, { 361, 413, 384, 431 }, { 293, 401, 310, 414 }, { 450, 413, 463, 428 } }
DATA.traceAccessOut = function(x, y)
  for _, h in ipairs(DATA.houses) do
    if not h.sub and (dist(x, y, h.door[1], h.door[2]) <= 45 or dist(x, y, h.exit[1], h.exit[2]) <= 45) then return true end
  end
  if dist(x, y, 241, 156) <= 45 or dist(x, y, DATA.start[1], DATA.start[2]) <= 45 then return true end
  for _, z in ipairs(DATA.APLAT) do if x >= z[1] and x <= z[3] + 4 and y >= z[2] and y <= z[4] + 4 then return true end end   -- posé à plat sur le sable
  for _, t in ipairs(trees) do if dist(x, y, t.x, t.y) <= 45 then return true end end
  for _, f in ipairs(flowers) do if dist(x, y, f.x, f.y) <= 45 then return true end end
  for _, c in ipairs(shells) do if dist(x, y, c.x, c.y) <= 45 then return true end end
  for _, c in pairs(CHESTS) do if not c.house and dist(x, y, c.x, c.y) <= 45 then return true end end
  for _, o in ipairs(npcs) do if not o.house and dist(x, y, o.x, o.y) <= 34 then return true end end
  for _, c in ipairs(crabs) do if dist(x, y, c.x, c.y) <= 34 then return true end end
  return false
end
DATA.traceAccessIn = function(h, up, x, y)
  if dist(x, y, h.sexit[1], h.sexit[2]) <= 110 then return true end
  if h.entry and dist(x, y, h.entry[1], h.entry[2]) <= 110 then return true end
  local I = D2.inside[h.id] or {}
  if I.ladder then
    local L = up and I.ladder[2] or I.ladder[1]
    if L and dist(x, y, L[1], L[2]) <= 110 then return true end
  end
  for _, sp in ipairs(SPOTS[h.id] or {}) do
    if (not sp.up or up) and (sp.up or not up) and dist(x, y, sp.x, sp.y) <= 110 then return true end
  end
  for _, c in pairs(CHESTS) do
    if c.house == h.id and (not c.up or up) and dist(x, y, c.x, c.y) <= 110 then return true end
  end
  for _, o in ipairs(npcs) do if o.house == h.id and dist(x, y, o.x, o.y) <= 60 then return true end end
  return false
end
DATA.traceGate = function(id, x, y, accessFn)   -- couloir ou acces, sinon retour doux seulement
  if id == "home" and x > 830 and y < 425 then return true end   -- nouvelle partie de l'etage (plus recente que les traces)
  if DATA.traceOk(id, x, y) or accessFn(x, y) then return true end
  if DATA.traceOk(id, player.x, player.y) or accessFn(player.x, player.y) then return false end
  return DATA.traceNear(id, x, y) < DATA.traceNear(id, player.x, player.y) + 0.5
end
-- Bebelita : rentrer en appuyant sur A pres du halo, meme pas parfaitement
-- dessus. Zone A genereuse (ellipse 42x32) mais seulement sur appui :
-- marcher sur un chemin ou un pont ne declenche jamais l'entree tout seul.
-- Bebelita 2026-12-28 : plus de halo au bateau, c'est Zyno qui fait monter a bord. S'il n'est pas sur le ponton (le soir, ou deja a bord), la porte du bateau reste ouverte.
function DATA.zynoLa() if DATA.party then return true end; for _, o in ipairs(npcs) do if o.d.k == "pecheur" then return not o.house end end return false end
DATA.nearDoor = function()
  if place then return nil end
  local best, bs = nil, 1
  for _, h in ipairs(DATA.houses) do
    if h.floor and not h.sub and not (h.id == "boat" and DATA.zynoLa()) then
      local dx, dy = (player.x - h.door[1]) / 22, (player.y - (h.door[2] - 3)) / 17
      local s = dx * dx + dy * dy
      if s < bs then best, bs = h, s end
    end
  end
  return best
end
function DATA.monterBateau() if not DATA.rangeTool("avant d'entrer.") then enterHouse(houseById("boat")) end end
DATA.tryDoor = function(h)
  if not h then return false end
  if h.id == "cabanon" and not DATA.BR.openOk() then say("L'atelier est fermé à clé. Il s'ouvrira quand tu auras sauvé l'île !", 4.5); return true end
  if DATA.party and h.id ~= "home" then
    say("Ce soir, tout le monde fait la fête sur la plage !", 4)
    return true
  end
  if DATA.rangeTool("avant d'entrer.") then return true end
  if DATA.DO.ferme(h.id) then say(DATA.DO.ferme(h.id), 4); return true end
  if DATA.clock >= 420 and (h.id == "epicerie" or h.id == "poissonnerie") or h.id == "epicerie" and DATA.dimanche() then
    say(h.id == "epicerie" and DATA.clock < 420 and "C'est dimanche : l'épicerie est fermée. Kykah est à la maison avec Kito !" or h.id == "epicerie" and "La boutique est fermée : Kykah est rentrée chez elle. Reviens demain, dès 07:00 !" or "La poissonnerie est fermée pour la nuit. Reviens demain, dès 07:00 !", 4)
  else askConfirm("Entrer dans " .. h.name .. " ?", function() enterHouse(h) end) end
  return true
end
local function nearestSpot()
  if not place then return nil end
  local best, bd = nil, 78 * (place.K / 3.5)   -- invite proche tolerante, sans declencher de loin
  for _, sp in ipairs(SPOTS[place.id] or {}) do
    if (not sp.up or place.up) and (sp.up or not place.up) and not DATA.climb and not (sp.off and sp.off()) then
      local d = dist(sp.x, sp.y, player.x, player.y)
      if sp.act == "shower" then d = DATA.dansDouche(player.x, player.y) and 0 or 1e9 end   -- la douche : seulement quand on est dedans
      if d < bd then best, bd = sp, d end
    end
  end
  if best and TOOLS[tool].k == "hand" and DATA.KO.near(math.min(bd, 34 * place.K)) then return nil end   -- un habitant plus proche : on lui parle
  return best
end
-- Douche, toilettes, lavabo, bain : images speciales de la version web
-- (shower2, serviette, bath_wash, nuage de pudeur), aucun texte inutile.
function DATA.startBath(sp)
  local pos = { shower = { 937, 552 }, bath = { 1050, 692 }, toilet = { 1203, 599 } }
  local p = pos[sp.act]
  DATA.bathAct = { kind = sp.act, t = 0, rx = player.x, ry = player.y }
  if p then player.x, player.y = p[1], p[2] end
  if sp.act == "sink" then if place.id == "home" then player.x, player.y = 1076, 628 else player.x, player.y = 916, 587 end end
  player.dir = sp.act == "sink" and "up" or "down"; player.moving = false
  toast, toastT = nil, 0
  tone(2)
end
function DATA.endBath()
  local a = DATA.bathAct; if not a then return end
  DATA.bathAct = nil
  player.x, player.y = a.rx, a.ry; player.moving = false
  if a.kind == "shower" and place and place.id == "home" then DATA.towelT = 7 end   -- serviette quelques secondes, comme le web
end
DATA.BUNKW = 150
function DATA.startLie(sp)
  -- Bebelita : Myah se couche comme dans le jeu web, vraie pose endormie
  -- (assets/myah/sleep2.png, SLP web : w 150, dx 14, dy -22, rot 0.24),
  -- pas juste du texte. Lits superposes : tete web (802, 186) couchette bas.
  local bunk = (sp.hx or sp.x) > 700 or DATA.DO.dort("maman") or DATA.DO.dort("kahn")   -- ses parents dorment dans le grand lit : elle va dans le sien
  DATA.lieAct = { t = 0, hx = bunk and 810 or 590, hy = bunk and 209 or 160, bunk = bunk }
  player.moving = false; toast, toastT = nil, 0; tone(2)
end
function DATA.endLie()
  if not DATA.lieAct then return end
  DATA.lieAct = nil
  if DATA.party and DATA.party.balade then DATA.finishBalFete("sleep")
  elseif DATA.party and DATA.finishParty then DATA.finishParty("sleep")
  else
    if DATA.newDay then DATA.newDay() end
    saveGame(); say("Bonjour Myah ! Nous sommes " .. DATA.jourTxt():lower() .. ". Partie sauvegardée.", 3.5)
  end
end
local function doSpot(sp)
  if DATA.party and place and place.id ~= "home" and sp.act ~= "cabinup" then
    say("Ce soir, tout le monde fait la fête sur la plage !", 4); return
  end
  if DATA.KO.spot(sp) then return end
  if DATA.BR.spot(sp) then return end
  if sp.act == "scope" then
    DATA.scopePan = sp.x < 500 and 0 or 0.5; DATA.scopePy = 0.5; DATA.scopeZoom = 1; DATA.scopeBirds = nil; DATA.scopeSky = false
    scene = "scope"
  elseif sp.act == "toys" then scene = "toys"; menuSel = 1
  elseif sp.act == "mirror" then
    openDialog("Le miroir", { "Que veux-tu faire ?" }, nil, { "Les tenues de Myah", "Jeu de beauté", "Fermer" }, function(i) if i == 1 then DATA.tenueOpen() elseif i == 2 then WAVE.startMirror(false) end end)
  elseif sp.act == "deco" then WAVE.startDeco()
  elseif sp.act == "kitchen" then startKitchen()
  elseif sp.act == "sleep" then DATA.startLie(sp)   -- pose endormie web, puis nouveau jour (fete comprise)
  elseif sp.act == "carebed" then openDialog("Le poste de soin", { "Un lit tout propre pour se reposer. Lulia s'occupe bien de tout le monde." })
  elseif sp.act == "counter" then openDialog("Le comptoir de Maïmaï", { "C'est ici que Maïmaï, la cheffe de l'île, reçoit les habitants." })
  elseif sp.act == "vitrine" then openDialog("La vitrine du musée", { "Des coquillages, des cartes et des trésors de l'île, bien rangés." })
  elseif sp.act == "cabin" then if not DATA.rangeTool("avant d'entrer.") then askConfirm("Descendre dans la cale ?", function() DATA.enterCabin() end) end
  elseif sp.act == "cabinup" then askConfirm("Remonter sur le pont ?", function() DATA.leaveCabin() end)
  elseif sp.act == "cabinbed" then openDialog("La cale du bateau", { "Le petit lit de Zyno, bien au chaud.", "Ici, ça sent le bois et la mer." })
  elseif sp.act == "shower" or sp.act == "bath" or sp.act == "sink" or sp.act == "toilet" then DATA.startBath(sp)   -- pose web, aucun texte
  elseif sp.act == "table" then openDialog("La grande table", { "Toute la famille Ukaï se retrouve autour de cette table." })
  elseif sp.act == "shopEpi" then DATA.openKykahShop()
  elseif sp.act == "shopPoi" then DATA.openKahnShop()
  elseif sp.act == "kobReturn" then askConfirm("Rentrer à l'île du Cygne ?", function() DATA.kobStartVoyage("cygne") end)
  elseif sp.act == "ladderUp" or sp.act == "ladderDown" then
    -- montee animee sur les barreaux, comme le web (redemandee pour la console)
    local h, up = place, sp.act == "ladderUp"
    local L = D2.inside[h.id] and D2.inside[h.id].ladder
    if L then DATA.KO.climb(h, L, up) end
  end
end
local function actionA()
  if DATA.finFly then return end
  if DATA.fly and DATA.fly.on then DATA.flyLand(); return end
  if player.act or DATA.climb then return end
  if not place and DATA.flyOk() and (S.plumes or 0) >= 5 and not DATA.party and dist(player.x, player.y, DATA.perch[1], DATA.perch[2]) < 46 then
    openDialog("Gaïkin, le grand Cygne", { "Veux-tu voler avec Gaïkin ?" }, nil, { "Oui, voler !", "Pas maintenant" },
      function(i) if i == 1 then DATA.flyToggle() end end)
    return
  end
  if (DATA.starPrompt or 0) > 0 and not place then   -- premiere fois, comme le web : A pour prendre sa longue-vue
    DATA.starPrompt = 0; tool = 5; DATA.toolT = 5.5
    if S then S.scopeSeen = true; saveGame() end
    DATA.openMyahScope(true); return
  end
  if DATA.crabAction() then return end   -- web : le crabe au panier passe avant tout ce qui est autour
  local K = place and place.K or 1
  if place then local spL = nearestSpot()   -- echelle musee : le coffre tout proche ne vole pas la descente
    if spL and (spL.act == "ladderUp" or spL.act == "ladderDown") and dist(spL.x, spL.y, player.x, player.y) < 64 * (K / 3.5) then doSpot(spL); return end end
  local cid, cready = DATA.chestNear()
  if cid and cready then openChest(cid); return end
  if cid then say("Le coffre est fermé à clef. Aide d'abord Nijan !", 3.6); return end
  if not place and not DATA.treeFirst() and not (TOOLS[tool].k == "hand" and nearestNpc(20)) and DATA.tryDoor(DATA.nearDoor()) then return end   -- A pres du halo = entrer, sauf dialogue tout proche
  if place then local sp0 = nearestSpot()
    if sp0 and sp0.act ~= "counter" and sp0.act ~= "vitrine" and dist(sp0.x, sp0.y, player.x, player.y) < 64 * (K / 3.5) then doSpot(sp0); return end end
  if place and not place.up and dist(player.x, player.y, place.sexit[1], place.sexit[2]) < (place.id == "home" and 42 or 70) then
    if place.id == "cabin" then askConfirm("Remonter sur le pont ?", function() DATA.leaveCabin() end)
    elseif place.id == "kobhak" then askConfirm("Rentrer à l'île du Cygne ?", function() DATA.kobStartVoyage("cygne") end)
    else askConfirm("Sortir de " .. place.name .. " ?", function() leaveHouse() end) end
    return
  end
  local tk = TOOLS[tool].k
  if place and tk == "scope" and not nearestSpot() then say("Sors dehors pour regarder les étoiles avec ta longue-vue !", 3.5); return end
  if place then   -- un point d'interaction proche passe avant le dialogue : Miraai ne bloque jamais la cuisiniere
    local sp = nearestSpot()
    if sp and sp.act ~= "counter" and sp.act ~= "vitrine" and dist(sp.x, sp.y, player.x, player.y) < 64 * (K / 3.5) then doSpot(sp); return end
  end
  if DATA.owlNear() and not nearestNpc(20) then DATA.owlTalk(); return end
  local o = tk == "hand" and nearestNpc((place and 34 or 28) * K) or nil  -- objet en main : A sert a l'objet, pas au dialogue
  if o then
    if tk ~= "hand" then say("Range " .. TOOLS[tool].poss .. " pour parler. L1 / R1 : main libre", 3.5); return end
    talkTo(o); return
  end
  if place then
    local sp = nearestSpot()
    if sp then doSpot(sp) elseif DATA.DO.pres() then say("Chut… " .. DATA.DO.pres() .. " dort.", 3) end
    return
  end
  for _, a in ipairs(animals) do
    if a.id ~= "crabe" and not DATA.treeFirst() and dist(a.x, a.y, player.x, player.y) < 26 then
      if tk ~= "hand" then say("Range " .. TOOLS[tool].poss .. " pour lui dire bonjour.", 3); return end
      -- Bebelita : la gamelle de Sukah (et la banane de Jukii) ne sort que
      -- quand on interagit pour le nourrir, jamais en se deplacant.
      if a.id == "chat" and DATA.BR.offer("chat") then return end
      if a.id == "chat" or a.id == "singe" then a.feedT, a.moving, a.going = 2.6, false, false end
      say(({ chat = "Sukah mange dans sa gamelle. Il ronronne…", tortue = "La tortue sourit doucement.", singe = "Jukii mange sa banane !" })[a.id] or "Coucou !"); return
    end
  end
  if not DATA.treeFirst() and dist(241, 156, player.x, player.y) < 52 then WAVE.gardenOpen(); return end   -- le menu de la jardinière, comme la V mobile
  if tk == "basket" then
    local near, nd, nk = nil, 1e9, nil
    local function cand(o, kind, r)
      local d = dist(o.x, o.y, player.x, player.y)
      if d < r and d < nd then near, nd, nk = o, d, kind end
    end
    for _, t in ipairs(trees) do cand(t, "tree", (t.kind == "plantain" or t.x == 639) and 36 or 28) end   -- ce manguier est derriere les rochers
    for _, f in ipairs(flowers) do if f.on then cand(f, "flower", 28) end end
    for _, c in ipairs(shells) do if c.on then cand(c, "shell", 28) end end
    if nk == "tree" then
      if DATA.BR.isCut(near) then say("Cet arbre a été coupé. Il aura repoussé demain !", 3)
      elseif near.fruits > 0 then startAct("pick", 0.7, function() near.fruits = near.fruits - 1; give(near.kind); recordNature("fruit", near.kind); DATA.got(near.kind) end)
      else say("Il n'y a plus de fruits ici. Ils vont repousser !", 3) end
      return
    elseif nk == "flower" then
      startAct("pick", 0.7, function() near.on = false; near.regrow = 12; give("flower"); recordNature("flower", "flower" .. near.c); DATA.got("flower") end); return
    elseif nk == "shell" then
      startAct("pick", 0.7, function() near.on = false; near.regrow = 60; give("shell"); recordNature("shell", "shell" .. near.k); DATA.got("shell") end); return
    end
    say("Rien à ramasser ici. Approche-toi d'un arbre, d'une fleur ou d'un crabe.")
  elseif tk == "net" then
    startAct("net", 1.2, function()
      for _, b in ipairs(butterflies) do
        if b.on and dist(b.x, b.y, player.x, player.y - 12) < 26 then b.on = false; b.regrow = 25; give("butterfly"); recordNature("bfly", "bfly" .. b.sp); DATA.got("butterfly"); player.act.got = true; return end
      end
    end, 0.45)
  elseif tk == "rod" then
    local w = nearWater(player.x, player.y)
    if w then startFishing(w) else say("Approche-toi de l'eau pour pêcher.") end
  elseif tk == "scope" then   -- la longue-vue de Myah, objet du soir comme la canne
    if DATA.clock >= 420 then DATA.openMyahScope(false)
    else say("Ta longue-vue, c'est pour regarder les étoiles le soir.", 3.5) end
  elseif tk == "axe" then
    if DATA.BR.near() then DATA.BR.askCut(DATA.BR.near()) else say("Approche-toi d'un arbre fruitier pour couper du bois.", 3.5) end
  elseif DATA.BR.near() then say(DATA.BR.axeOk() and "Prends ton panier pour cueillir, ou ta hache pour couper du bois : L1 / R1." or "Pour cueillir, prends ton panier : L1 / R1.", 4)
  else
    say("Choisis un outil avec L1 ou R1.")
  end
end


-- ======================= fin de l'histoire, fete et vol avec Gaikin =======================
-- Suivi des scripts du web (game.js) : retour de Gaikin au lac, fete du
-- village sur la plage (table des desserts, tous les habitants), images de
-- fin (ENDING_SLIDES), phrase « Souhaites-tu continuer a rever ? », puis
-- vol sur le dos de Gaikin (summon) et acces annonce a l'ile Kobhak.
-- Console : 5 plumes (le web en compte 4), textes sinon mot pour mot.
require("fete")(DATA, love, { S = function() return S end, img = img, player = player, place = function() return place end, poly = function(P, x, y) return insidePoly(P, x, y) end, say = function(t, d) say(t, d) end })
DATA.PARTY_AT = DATA.FETE.at
DATA.FIN_PAGES = {
  { img = "retour", text = "Myah a rendu ses cinq plumes à Gaïkin. Grâce aux nutriments naturels des plumes, l'eau du lac redevient claire et propre. Le grand cygne est enfin de retour pour soigner la nature de l'île !" },
  { img = "envol", text = "Ses plumes bien en place, Gaïkin déploie ses ailes aux mille couleurs. Porté par la douce lumière du soleil couchant, il s'envole au-dessus du lac : le grand gardien est de retour." },
  { img = "fete", text = "Toute l'île fête son retour sous les étoiles. La nature est sauvée, tout le monde est heureux. Bravo et merci, Myah !" },
  { img = "vol", text = "Pour la remercier, Gaïkin lui offre une magnifique paire d'ailes. Désormais, Myah pourra voler au-dessus de l'île ! Puis il l'emmène faire un grand tour sur son dos, tout en haut du ciel." },
  { img = "dort", text = "Mais très loin de l'île, dans une petite chambre bien calme, une petite fille dort paisiblement avec un grand sourire. Elle s'appelle Jaël." },
  { img = "reve", text = "Dans son rêve, elle vole très haut sur le dos d'un grand cygne, parmi les étoiles." },
  { img = "reve", text = "Myah, c'était elle. Tout ce voyage, c'était son beau rêve. Celui d'une petite fille curieuse, courageuse, pleine d'imagination et d'aventures." },
  { heart = true, dedicace = true, text = "Ma Jajou, j'espère que cette aventure t'aura plu, en tout cas j'y ai mis tout mon cœur." },   -- Bebelita : son texte exact, orthographe adoucie
  { heart = true, text = "Continuons de rêver… toujours !" },   -- Bebelita : juste cette phrase
  { heart = true, choice = true, text = "Souhaites-tu continuer à rêver ?" },
}
do   -- illustrations de fin : texte decoupe en petites pages, A pour la suite
  local out = {}
  for _, pg in ipairs(DATA.FIN_PAGES) do
    if pg.choice or pg.dedicace then out[#out + 1] = pg   -- dedicace : une page entiere, texte + signature dans le cadre
    else for _, t in ipairs(paginate({ pg.text })) do out[#out + 1] = { img = pg.img, heart = pg.heart, dedicace = pg.dedicace, text = t } end end
  end
  DATA.FIN_PAGES = out
end
function DATA.flyOk() return S and (S.flyOk or isBalade()) end   -- web : monture apres la fin, libre en Balade
function DATA.startFinale()
  DATA.finaleArm = true
  if isBalade() then
    S.flyOk = true; saveGame()
    openDialog("Gaïkin, le grand Cygne", { "Merci, Myah ! Grâce à toi, mes plumes brillent de nouveau et le lac est redevenu clair.",
      "Appelle-moi quand tu veux : nous pourrons voler ensemble au-dessus de l'île." },
      function() say("START, puis Voler !", 5) end)
    return
  end
  if S.endingSeen then return end
  S.flyOk = true; saveGame()
  openDialog("Gaïkin, le grand Cygne", { "Mes plumes brillent de nouveau ! Merci, Myah !",
    "Regarde : l'eau du lac redevient claire ! Tu as sauvé l'île, et je ne partirai plus.",
    "Et ce n'est pas tout… voici de nouvelles ailes pour toi, des ailes de rêve pleines d'étoiles !" },
    function() DATA.startParty() end)
end
function DATA.placePartyNpcs()
  for _, o in ipairs(npcs) do
    local q = DATA.PARTY_AT[o.d.k]
    if q then
      if not o._partySave then o._partySave = { x = o.x, y = o.y, house = o.house, hx = o.hx, hy = o.hy } end
      o.x, o.y, o.house, o.moving, o.going, o.wait, o.route, o.eveRoute = q[1], q[2], nil, false, false, 99, nil, nil
    end
  end
end
function DATA.restoreParty()
  if not S or not S.partyNight or S.endingSeen or DATA.party then return false end
  DATA.finaleArm = true
  DATA.clock = math.max(DATA.clock or 0, 430)
  DATA.party = { t = 0, conf = {} }
  DATA.placePartyNpcs()
  if not place then player.x, player.y = DATA.FETE.my[1], DATA.FETE.my[2] end   -- reprise propre, jamais en plein vol
  return true
end
-- Fete du Cygne (idee Bebelita) : tous les 6 jours de jeu, le soir du
-- 6e jour, en Balade et en Histoire apres la fin. Habitants et table des
-- desserts du web sur la plage, toute la nuit jusqu'a l'aube ou jusqu'a ce
-- que Myah se couche. On ne peut pas la rater : S.balDay (jour du cycle,
-- 1 a 6) est dans la sauvegarde, le jour de jeu n'avance pas tout seul
-- hors partie, et a la reprise on reste sur le meme jour. Couchee avant le
-- soir du 6e jour : la fete attend le lendemain soir, jamais manquee.
function DATA.feteOn() return S and (isBalade() or S.endingSeen) end
function DATA.balDay()
  if not S then return 1 end
  local d = math.floor(tonumber(S.balDay) or 1)
  if d < 1 then d = 1 elseif d > 6 then d = 6 end
  S.balDay = d
  return d
end
function DATA.balFeteText()
  if DATA.party and DATA.party.balade then return "C'est ce soir sur la plage ! Viens quand tu veux, rien ne presse." end
  local d = DATA.balDay()
  if d >= 6 then return "C'est ce soir sur la plage, quand le soleil se couche. Viens quand tu veux !" end
  local x = 6 - d
  return "Prochaine fête dans " .. x .. " jour" .. (x > 1 and "s" or "") .. ", le soir sur la plage. Rien ne presse !"
end
function DATA.balFeteShort()
  if DATA.party and DATA.party.balade then return "Ce soir, sur la plage !" end
  local d = DATA.balDay()
  if d >= 6 then return "Ce soir, au coucher du soleil !" end
  local x = 6 - d
  return "Dans " .. x .. " jour" .. (x > 1 and "s" or "") .. ", le soir."
end
function DATA.startBalFete()
  if not DATA.feteOn() or DATA.party or DATA.finG then return false end
  if place and place.id ~= "home" then place = nil; scene = "world"; player.x, player.y = DATA.FETE.my[1], DATA.FETE.my[2] end
  DATA.party = { t = 0, conf = {}, balade = true }
  DATA.placePartyNpcs()
  DATA.FETE.gare()
  S.balFeteNight = true; saveGame()   -- si on quitte pendant la fete, elle reprend au retour
  DATA.confetti(392, 400)
  say("Ce soir, c'est la fête du Cygne sur la plage ! Viens quand tu veux.", 6)
  return true
end
function DATA.restoreBalFete()
  if not DATA.feteOn() or not S.balFeteNight or DATA.party then return false end
  DATA.clock = math.max(DATA.clock or 0, 430)
  DATA.party = { t = 0, conf = {}, balade = true }
  DATA.placePartyNpcs()
  DATA.FETE.gare()
  if place and place.id ~= "home" then place = nil; scene = "world"; player.x, player.y = DATA.FETE.my[1], DATA.FETE.my[2] end
  return true
end
function DATA.finishBalFete(reason)
  if not DATA.party or not DATA.party.balade then return false end
  DATA.endParty()
  S.balFeteNight = nil; S.balDay = 1   -- le cycle de 6 jours recommence
  DATA.balFeteJustEnded = true
  if DATA.newDay then DATA.newDay() end
  saveGame()
  say(reason == "sleep" and "La fête était belle ! Un nouveau jour commence. Partie sauvegardée."
    or "Le soleil se lève… La fête du Cygne était belle !", 5)
  return true
end
function DATA.startParty()
  place = nil; scene = "world"; tool = 1
  DATA.clock = math.max(DATA.clock or 0, 430)   -- la fete a lieu le soir, comme le web
  DATA.party = { t = 0, conf = {} }
  DATA.placePartyNpcs()
  player.x, player.y, player.dir, player.moving = DATA.FETE.my[1], DATA.FETE.my[2], "down", false
  cam.x, cam.y = player.x - W / (2 * cam.zoom), player.y - 20 - H / (2 * cam.zoom)
  S.partyNight = true; saveGame()   -- si on quitte pendant la fete, elle reprend au retour
  DATA.confetti(392, 400)
  openDialog("Maïmaï, la cheffe de l'île", { "Ce soir, toute l'île est réunie sur la plage pour fêter le retour de Gaïkin !",
    "Merci, Myah : grâce à toi, le lac est clair et notre grand cygne est revenu." }, function()
    openDialog("Miraaï, ta maman", { "Regarde la table, ma chérie : la boisson de coco et ton gâteau sont là !",
      "Je suis tellement fière de toi." }, function()
      openDialog("Gaïkin, le grand Cygne", { "Merci à vous tous d'avoir gardé mes plumes en secret. Je veillerai sur l'île pour toujours.",
        "Myah, pour te remercier, monte sur mon dos : je t'emmène voler au-dessus de l'île !" }, nil,
        { "Oui, voler avec Gaïkin !", "Rester à la fête" }, function(i)
        DATA.confetti(392, 400)
        if i == 1 then DATA.startFinFly()
        else say("La fête dure jusqu'au lever du jour, ou jusqu'à ton coucher.", 6) end
      end)
    end)
  end)
end
function DATA.sparkles(n, ambient)
  -- Paillettes legeres de Bebelita (image Gemini detouree, assets/paillettes.png :
  -- 12 etoiles dorees + 12 paillettes rose/lilas/turquoise). Chute douce,
  -- balancement et scintillement, a la place des anciens confettis en papier.
  DATA.party = DATA.party or { t = 0, conf = {} }
  for _ = 1, n do
    local star = math.random() < 0.42
    DATA.party.conf[#DATA.party.conf + 1] = {
      x = ambient and (245 + math.random() * 190) or (player.x + math.random() * 84 - 42),
      y = ambient and (328 + math.random() * 52) or (player.y - 56 - math.random() * 24),
      vx = ambient and (math.random() * 14 - 7) or (math.random() * 84 - 42),
      vy = ambient and (4 + math.random() * 9) or -(26 + math.random() * 56),
      t = 0, life = 3 + math.random() * 2.3,
      r = star and (2.6 + math.random() * 1.7) or (1.5 + math.random() * 1.1),
      spr = star and math.random(12) or (12 + math.random(12)),
      ph = math.random() * 6.283, rot = math.random() * 6.283, vr = math.random() * 1.6 - 0.8,
      c = ({ { 1, 0.85, 0.55 }, { 1, 0.65, 0.8 }, { 0.78, 0.68, 1 }, { 0.55, 0.92, 0.9 } })[math.random(4)] }
  end
end
function DATA.confetti(x, y)
  DATA.sparkles(90, false)   -- gerbe de paillettes depuis Myah, comme avant
end
function DATA.endParty()
  for _, o in ipairs(npcs) do
    if o._partySave then o.x, o.y, o.house, o.hx, o.hy = o._partySave.x, o._partySave.y, o._partySave.house, o._partySave.hx, o._partySave.hy; o._partySave = nil; o.wait = 2 + math.random() * 3 end
  end
  DATA.party = nil
  if not place then player.x, player.y = unstickWorld(player.x, player.y) end
end
function DATA.startFinSlides()
  DATA.finFly, DATA.fly = nil, nil
  DATA.endParty()
  DATA.finG = { i = 1, sel = 1 }
  scene = "fin"
end
function DATA.finishParty(reason)
  if not DATA.party or DATA.finG then return false end
  DATA.partyEndReason = reason   -- "dawn" : lever du jour, "sleep" : Myah va se coucher
  DATA.startFinSlides()
  return true
end
function DATA.finPress(b)
  local g = DATA.finG; if not g then scene = place and "inside" or "world"; return end
  local page = DATA.FIN_PAGES[g.i]
  if page.choice then
    if b == "dpup" or b == "dpdown" or b == "dpleft" or b == "dpright" then g.sel = 3 - g.sel; tone(1)
    elseif b == "a" then
      local wasParty = S.partyNight
      DATA.finG = nil; S.endingSeen = true; S.flyOk = true; S.partyNight = nil
      if wasParty and DATA.newDay then DATA.newDay() end   -- apres la fete, le nouveau jour commence
      DATA.partyEndReason = nil
      if g.sel == 1 then
        S.kobhak = true; saveGame(); scene = place and "inside" or "world"
        say("Gaïkin et l'île t'attendent. Et au gouvernail du bateau, une nouvelle île t'appelle : Kobhak !", 6)
      else
        saveGame(); scene = "title"; refreshSlots()
      end
    end
    return
  end
  if b == "a" then
    g.i = g.i + 1; tone(1)
    if g.i > #DATA.FIN_PAGES then DATA.finG = nil; scene = place and "inside" or "world" end
  end
end
function DATA.drawFin()
  local g = DATA.finG; if not g then love.graphics.clear(0.04, 0.04, 0.1); return end
  local page = DATA.FIN_PAGES[g.i]
  if page.heart then love.graphics.clear(0.93, 0.91, 0.97) else love.graphics.clear(0.04, 0.04, 0.1) end   -- fond doux du jeu sous le coeur detoure
  if page.img then
    local im = img("assets/story/" .. page.img .. ".jpg")
    if im then
      local sc = math.min(520 / im:getWidth(), 196 / im:getHeight())
      love.graphics.setColor(1, 1, 1)
      love.graphics.draw(im, W / 2, 110, 0, sc, sc, im:getWidth() / 2, im:getHeight() / 2)
    end
  elseif page.heart then
    local im = img("assets/coeur.png")   -- coeur final de Bebelita (Gemini), detoure : juste le coeur et ses etoiles proches
    if im then
      local pulse = 1 + 0.03 * math.sin(love.timer.getTime() * 2.6)
      local sc = pulse * math.min(520 / im:getWidth(), 204 / im:getHeight())
      love.graphics.setColor(1, 1, 1)
      love.graphics.draw(im, W / 2, 108, 0, sc, sc, im:getWidth() / 2, im:getHeight() / 2)
    end
  end
  love.graphics.setColor(1, 0.98, 0.92); love.graphics.rectangle("fill", 36, 222, W - 72, 188, 18)
  love.graphics.setColor(0.6, 0.45, 0.75); love.graphics.setLineWidth(3); love.graphics.rectangle("line", 36, 222, W - 72, 188, 18); love.graphics.setLineWidth(1)
  love.graphics.setFont(fonts.dlg); love.graphics.setColor(PURPLE)
  love.graphics.printf(page.text, 58, page.dedicace and 234 or 242, W - 116, "center")
  if page.dedicace then   -- signature en ecriture attachee, dans le cadre, sans debordement
    local sig = img("assets/signature.png")
    if sig then
      local sc = math.min(360 / sig:getWidth(), 48 / sig:getHeight())
      love.graphics.setColor(1, 1, 1)
      love.graphics.draw(sig, 300, 356, 0, sc, sc, sig:getWidth() / 2, sig:getHeight() / 2)
    end
  end
  if page.choice then
    local labels = { "Oui, continuer à rêver", "Peut-être plus tard" }
    for i, lab in ipairs(labels) do
      local y = 418 + (i - 1) * 0 + (i - 1) * 0
      local x = i == 1 and 40 or 350
      love.graphics.setColor(i == g.sel and { 0.62, 0.48, 0.78 } or { 0.93, 0.88, 0.98 })
      local lg = i == 1 and 296 or 250; love.graphics.rectangle("fill", x, 424, lg, 42, 21)
      love.graphics.setFont(fonts.m); love.graphics.setColor(i == g.sel and { 1, 1, 1 } or PURPLE)
      love.graphics.printf(lab, x, 434, lg, "center")
    end
  else
    DATA.suiteBadge(W - 36, 410, g.i, #DATA.FIN_PAGES)
  end
end
-- Transition de fin (demande Bebelita) : apres le discours de Maimaï,
-- Gaikin propose de monter, Myah vole une quinzaine de secondes au-dessus
-- de l'ile, se repose a la fete, puis la nuit de fete continue jusqu'a
-- l'aube ou au coucher, et seulement ensuite les illustrations de fin.
function DATA.startFinFly()
  tool = 1
  DATA.finFly = { t = 0, dur = 15, x0 = player.x, y0 = player.y }
  DATA.fly = { on = true, alt = 0, altT = 42, face = 1, land = false, cine = true }
  player.moving = false; tone(4)
  say("Tiens-toi bien, Myah !", 3.5)
end
function DATA.finFlyUpdate(dt)
  local g, f = DATA.finFly, DATA.fly
  if not g or not f then return false end
  g.t = g.t + dt
  local u = math.min(1, g.t / g.dur)
  -- grand tour doux au-dessus de l'ile, depart et retour a la plage de la fete
  local a = -1.25 + u * 6.283 * 1.08
  local ease = u < 0.12 and (u / 0.12) or (u > 0.88 and math.max(0, (1 - u) / 0.12) or 1)
  local cx, cy, rx, ry = 455, 262, 300 * ease, 148 * ease
  local nx = (1 - ease) * g.x0 + ease * (cx + math.cos(a) * rx)
  local ny = (1 - ease) * g.y0 + ease * (cy + math.sin(a) * ry)
  if nx > player.x + 0.2 then f.face = 1 elseif nx < player.x - 0.2 then f.face = -1 end
  player.dir = math.abs(nx - player.x) > math.abs(ny - player.y) and (nx > player.x and "right" or "left") or (ny > player.y and "down" or "up")
  player.x, player.y = nx, ny
  f.alt = 42 * math.sin(math.min(1, u * 1.15) * 3.1416)
  if DATA.follow then DATA.follow(dt, player.x, player.y, WORLD_W, WORLD_H, cam.zoom) end
  if u >= 1 then
    DATA.finFly, DATA.fly = nil, nil
    player.x, player.y, player.moving = DATA.FETE.my[1], DATA.FETE.my[2], false
    DATA.confetti(392, 400)
    say("La fête dure jusqu'au lever du jour, ou jusqu'à ton coucher.", 6)
  end
  return true
end
-- Vol sur le dos de Gaikin (web : summon / dismount). Joystick ou croix,
-- en douceur ; A pour se poser sur la terre ferme, jamais dans l'eau.
function DATA.flyToggle()
  if DATA.finFly then return end
  if DATA.fly and DATA.fly.on then DATA.flyLand(); return end
  if not DATA.flyOk() then say("Gaïkin t'attendra à la fin de l'histoire.", 3.5); return end
  if place then say("Sors dehors pour appeler Gaïkin !", 3.5); return end
  tool = 1
  DATA.fly = { on = true, alt = 0, altT = 34, face = 1, land = false }
  player.moving = false; tone(4)
  say("Gaïkin arrive ! Tiens-toi bien, Myah ! A : se poser", 4)
end
-- Vol de Myah seule, ailes de reve (web wingsToggle) : debloque apres la
-- fin de la quete principale (ou en Balade, comme le web), garde en
-- sauvegarde (S.flyOk / S.endingSeen) pour continuer ou revenir plus tard.
function DATA.wingsToggle()
  if DATA.finFly then return end
  if DATA.fly and DATA.fly.on then
    if DATA.fly.solo then DATA.flyLand() else say("Pose-toi d'abord avec Gaïkin !", 3) end
    return
  end
  if not DATA.flyOk() then say("Tes ailes de rêve t'attendront à la fin de l'histoire.", 3.5); return end
  if place then say("Sors dehors pour t'envoler !", 3.5); return end
  if DATA.party then say("Ce soir, tout le monde fait la fête sur la plage !", 3.5); return end
  tool = 1
  DATA.fly = { on = true, solo = true, alt = 0, altT = 34, face = 1, fd = "down", land = false, t = 0 }
  player.moving = false; tone(4)
  say("Myah s'envole avec ses ailes de rêve ! A : se poser", 4)
end
function DATA.flyLand()
  local f = DATA.fly; if not f or not f.on then return end
  if not walkable(player.x, player.y) then say("Pose-toi sur la terre ferme !", 3); return end
  f.land = true; f.altT = 0
end
function DATA.flyUpdate(dt)
  if DATA.finFly then return DATA.finFlyUpdate(dt) end
  local f = DATA.fly; if not f or not f.on then return false end
  f.t = (f.t or 0) + dt
  f.alt = f.alt + (f.altT - f.alt) * math.min(1, dt * 1.8)
  if f.land and f.alt < 1.5 then
    local solo = f.solo
    DATA.fly = nil; player.moving = false
    say(solo and "Myah se pose en douceur." or "Merci, Gaïkin !", 3)
    return true
  end
  if not f.land then
    local dx, dy = moveInput()
    local len = math.sqrt(dx * dx + dy * dy)
    player.moving = len > 0.1
    if player.moving then
      local sp = 92 * dt / math.max(1, len)
      player.x = math.max(24, math.min(WORLD_W - 24, player.x + dx * sp))
      player.y = math.max(36, math.min(WORLD_H - 16, player.y + dy * sp))
      if dx > 0.2 then f.face = 1 elseif dx < -0.2 then f.face = -1 end
      player.dir = math.abs(dx) > math.abs(dy) and (dx > 0 and "right" or "left") or (dy > 0 and "down" or "up")
      f.fd = player.dir == "up" and "up" or (player.dir == "down" and "down" or "side")
      player.t = player.t + dt
    end
  end
  if DATA.follow then DATA.follow(dt, player.x, player.y, WORLD_W, WORLD_H, cam.zoom) end
  return true
end
function DATA.drawFly()
  local f = DATA.fly; if not f or not f.on then return end
  if f.solo then   -- vraies images web fly3, battement va-et-vient 11 img/s
    local bob = math.sin(love.timer.getTime() * 2) * 2
    love.graphics.setColor(0, 0, 0, 0.22); love.graphics.ellipse("fill", player.x, player.y + 2, 16, 5)
    local fd = (f.land and f.alt < 10) and "down" or (f.fd or "down")
    local n = math.floor(love.timer.getTime() * 11) % 28
    if n >= 15 then n = 28 - n end
    local base = "assets/myah/fly3/" .. fd .. n
    local im = img(base .. ".png")
    if im then
      local h = fd == "up" and 38.7 or fd == "side" and 39.5 or 37.4   -- FLY_H du web
      local w = h * im:getWidth() / im:getHeight() * (fd == "side" and 1.12 or 1)
      local flip = fd == "side" and f.face < 0
      local gy = player.y - f.alt + bob
      love.graphics.setColor(1, 1, 1)
      love.graphics.draw(im, player.x, gy, 0, w / im:getWidth() * (flip and -1 or 1), h / im:getHeight(), im:getWidth() / 2, im:getHeight())
      -- salopette choisie au miroir, comme le web (flyTint) : surcouche _ov teintee
      local oc, og = DATA.lookFly()
      local ov = img(base .. "_ov.png")
      if ov then love.graphics.setColor(oc[1], oc[2], oc[3]); love.graphics.draw(ov, player.x, gy, 0, w / ov:getWidth() * (flip and -1 or 1), h / ov:getHeight(), ov:getWidth() / 2, ov:getHeight()) end
      for _, e in ipairs({ "_shoe", "_hair" }) do local c, m = DATA.lookFlyOv(e), img(base .. e .. ".png")   -- chaussures et cheveux choisis
        if c and m then love.graphics.setColor(c[1], c[2], c[3]); love.graphics.draw(m, player.x, gy, 0, w / m:getWidth() * (flip and -1 or 1), h / m:getHeight(), m:getWidth() / 2, m:getHeight()) end end
      if og then DATA.glitterAround(player.x, gy - h * 0.45, w * 0.5, h * 0.6) end
    end
    if (f.t or 9) < 0.7 then   -- petit nuage de transformation du web
      local cl = img("assets/myah/fly3/cloud.png")
      if cl then local k = (f.t or 0) / 0.7; local h = 46 + k * 18; local w = h * cl:getWidth() / cl:getHeight()
        love.graphics.setColor(1, 1, 1, 0.85 * (1 - k * k)); love.graphics.draw(cl, player.x, player.y - f.alt * 0.5, 0, w / cl:getWidth(), h / cl:getHeight(), cl:getWidth() / 2, cl:getHeight() * 0.9) end
    end
    return
  end
  -- vraie planche web « Myah assise sur le cygne » (assets/myah/ride,
  -- fd face / fu dos / fs profil, 30 images, va-et-vient 7 img/s comme le web)
  local dir = player.dir or "down"
  local k = dir == "up" and "fu" or dir == "down" and "fd" or "fs"
  local n = math.floor(love.timer.getTime() * 7) % 58
  if n >= 30 then n = 58 - n end
  local base = "assets/myah/ride/" .. k .. n
  local im = img(base .. ".png")
  if im then
    local w = im:getWidth() * 0.44   -- RIDE2_S du web (.22 sur l'image pleine taille), Gaikin pas geant
    local h = im:getHeight() * 0.44
    local flip = k ~= "fd" and f.face < 0
    local gy = player.y - f.alt
    love.graphics.setColor(0, 0, 0, 0.22); love.graphics.ellipse("fill", player.x, player.y + 3, w * 0.22, w * 0.055)
    love.graphics.setColor(1, 1, 1)
    love.graphics.draw(im, player.x, gy + math.sin(love.timer.getTime() * 3) * 2, 0, w / im:getWidth() * (flip and -1 or 1), h / im:getHeight(), im:getWidth() / 2, im:getHeight() * 0.62)
    -- salopette choisie au miroir, comme le web (flyTint) : surcouche _ov teintee
    local oc, og = DATA.lookFly()
    local ov = img(base .. "_ov.png")
    if ov then love.graphics.setColor(oc[1], oc[2], oc[3]); love.graphics.draw(ov, player.x, gy + math.sin(love.timer.getTime() * 3) * 2, 0, w / ov:getWidth() * (flip and -1 or 1), h / ov:getHeight(), ov:getWidth() / 2, ov:getHeight() * 0.62) end
    for _, e in ipairs({ "_shoe", "_hair" }) do local c, m = DATA.lookFlyOv(e), img(base .. e .. ".png")   -- chaussures et cheveux choisis
      if c and m then love.graphics.setColor(c[1], c[2], c[3]); love.graphics.draw(m, player.x, gy + math.sin(love.timer.getTime() * 3) * 2, 0, w / m:getWidth() * (flip and -1 or 1), h / m:getHeight(), m:getWidth() / 2, m:getHeight() * 0.62) end end
    if og then DATA.glitterAround(player.x, gy - h * 0.42, w * 0.3, h * 0.35) end
  end
end

-- ======================= boutons =======================
local function backScene() return place and "inside" or "world" end
function DATA.menuRows()
  local function sub(k) return function() DATA.menuFrom = menuSel; DATA.menuTab = k; menuSel = 1 end end
  if DATA.menuTab == "carnets" then return {
    { "Carte de l'île", function() scene = "map" end },
    { isBalade() and "Bloc-notes" or "Missions", function() scene = "missions" end },
    { "Carnet nature", function() WAVE.natureBack = backScene(); scene = "nature" end },
    { "Journal de Myah", function() WAVE.journalPage = 1; scene = "journal" end } }
  elseif DATA.menuTab == "voler" then
    local f = DATA.fly and DATA.fly.on and DATA.fly
    return { { (f and not f.solo) and "Se poser avec Gaïkin" or "Avec Gaïkin", function() scene = backScene(); DATA.flyToggle() end },
      { (f and f.solo) and "Se poser" or "Avec mes ailes de rêve", function() scene = backScene(); DATA.wingsToggle() end } }
  elseif DATA.menuTab == "reglages" then return {
    { "Mode : " .. (isBalade() and "Balade" or "Histoire"), function()   -- changer de mode sans perdre la partie
      S.mode = isBalade() and "histoire" or "balade"; saveGame()
      say(isBalade() and "Mode Balade : promène-toi librement, rien d'obligatoire !" or "Mode Histoire : l'histoire des plumes de Gaïkin !", 4); scene = backScene() end },
    { "Musique du générique : " .. (S.music == false and "non" or "oui"), function() DATA.musicToggle() end },
    { "Sauvegarder", function() saveGame(); say("Partie sauvegardée !"); scene = backScene() end } } end
  local L = { { "Reprendre", function() scene = backScene() end }, { "Carte et carnets", sub("carnets"), true } }   -- Bebelita 2026-12-28 : les mini-jeux sont dans le coffre a jouets, le telephone dans le sac
  if DATA.flyOk() then L[#L + 1] = { "Voler", sub("voler"), true } end
  L[#L + 1] = { "Coincée ? Sauvetage", function() DATA.rescue(); scene = backScene() end }
  L[#L + 1] = { "Réglages", sub("reglages"), true }
  L[#L + 1] = { "Sauvegarder et quitter", function() saveGame(); love.event.quit() end }
  return L
end
require("tel")(DATA, love, { player = function() return player end, place = function() return place end, evening = function() return DATA.clock >= 420 end, S = function() return S end,
  scene = function() return scene end, setScene = function(s) scene = s end, back = backScene, openDialog = openDialog, startDeco = function() WAVE.startDeco() end, img = img, fonts = fonts, tone = tone, W = W, H = H, purple = PURPLE, saveGame = saveGame,
  dayOk = function() return not DATA.party and not DATA.voyage and not (DATA.fly and DATA.fly.on) and not DATA.climb and not player.act and not fishG end })
local function press(b)
  if fade.dir ~= 0 or DATA.climb then return end
  if DATA.telPress(b) then return end
  if scene == "title" then
    if b == "dpup" then titleSel = (titleSel - 2) % 4 + 1 elseif b == "dpdown" then titleSel = titleSel % 4 + 1 end
    if b == "a" or b == "start" then
      slot = titleSel
      if slots[slot] then
        S = slots[slot]; DATA.musicApply(); S.opened = S.opened or {}; S.mini = S.mini or {}; S.talk = S.talk or {}; S.met = S.met or {}
        S.inv = S.inv or {}; S.quest = S.quest or {}; S.plumes = S.plumes or 0; S.outfit = S.outfit or 1; S.coloring = S.coloring or {}; S.mode = (S.mode == "balade") and "balade" or "histoire"; if S.endingSeen then S.flyOk = true end; ensureNature()
        if S.tutoSeen == nil then S.tutoSeen = true end   -- anciennes sauvegardes : on n'impose ni tuto ni histoire
        if S.introSeen == nil then S.introSeen = true end
        goTo(function()
          local h = S.house and houseById(S.house)
          if h then place = h; place.up = S.up; scene = "inside" else place = nil; scene = "world" end
          player.x, player.y = S.x, S.y
          if place then player.x, player.y = unstickInside(place, place.up, player.x, player.y) else player.x, player.y = unstickWorld(player.x, player.y) end
          if S.kobVoyage then DATA.voyage = { t = 0, dest = S.kobVoyage }; scene = "voyage"
          elseif DATA.restoreParty and DATA.restoreParty() then say("Bon retour, " .. (S.name or "Myah") .. " ! La fête continue sur la plage.", 5)
          elseif DATA.restoreBalFete and DATA.restoreBalFete() then say("Bon retour, " .. (S.name or "Myah") .. " ! La fête du Cygne continue sur la plage.", 5)
          else say("Bon retour, " .. (S.name or "Myah") .. " !") end
        end)
      else MODE.sel = 1; scene = "mode" end
    end
    return
  end
  if scene == "mode" then   -- nouvelle partie : Histoire ou Balade, comme sur le web
    if b == "dpup" or b == "dpdown" or b == "dpleft" or b == "dpright" then MODE.sel = MODE.sel % 2 + 1 end
    if b == "a" or b == "start" then MODE.pending = MODE.sel == 1 and "histoire" or "balade"; nameG = { txt = "", r = 1, c = 1 }; scene = "name"
    elseif b == "b" or b == "back" then scene = "title" end
    return
  end
  if scene == "name" then
    local g = nameG
    DATA.kbMove(g, b)
    local function finish()
      S = newSave(); S.mode = MODE.pending; S.name = (g.txt:gsub("^%s+", ""):gsub("%s+$", "")); if S.name == "" then S.name = "Myah" end
      goTo(function()   -- Myah commence sur la mezzanine, pres des lits superposes
        local h = houseById("home"); place = h; place.up = true
        player.x, player.y = 722, 264; player.dir = "down"; scene = "inside"
        local z = insideZoom(h); cam.zoom = z
        centerCamInside(h, z)
        saveGame(); refreshSlots()
        WAVE.beginNewGame()
      end)
    end
    if b == "a" then
      if g.r == 5 then if g.c <= 5 then local c = utf8chars(g.txt); c[#c] = nil; g.txt = table.concat(c) else finish() end
      else local ch = utf8chars(KB[g.r])[g.c] or " "; if #utf8chars(g.txt) < 14 then g.txt = g.txt .. ch end end
    elseif b == "b" then local c = utf8chars(g.txt); c[#c] = nil; g.txt = table.concat(c)
    elseif b == "start" then finish()
    elseif b == "back" then scene = "title" end
    return
  end
  if scene == "voyage" then return end
  if scene == "confirm" then
    local c = confirm
    if c.no and b ~= "a" and b ~= "b" then return end   -- choix garder/relacher : A ou B seulement
    confirm = nil; scene = c.back
    if b == "a" then c.yes() elseif b == "b" and c.no then c.no() end
    return
  end
  if scene == "shop" then DATA.BQ.press(b); return end
  if scene == "missions" then
    local tabs = { "c", "q", "r" }
    DATA.nbTab = DATA.nbTab or "q"; DATA.nbScroll = DATA.nbScroll or 0
    local ti = DATA.nbTab == "c" and 1 or DATA.nbTab == "r" and 3 or 2
    if b == "b" or b == "start" or b == "righttrigger" then scene = backScene()
    elseif b == "leftshoulder" then DATA.nbTab = tabs[(ti - 2) % 3 + 1]; DATA.nbScroll = 0; tone(1)
    elseif b == "rightshoulder" then DATA.nbTab = tabs[ti % 3 + 1]; DATA.nbScroll = 0; tone(1)
    elseif DATA.nbTab == "r" and (b == "dpleft" or b == "dpup") then DATA.nbRecipe = ((DATA.nbRecipe or 1) - 2) % DATA.nRec + 1; tone(1)
    elseif DATA.nbTab == "r" and (b == "dpright" or b == "dpdown") then DATA.nbRecipe = (DATA.nbRecipe or 1) % DATA.nRec + 1; tone(1)
    elseif b == "dpup" then DATA.nbScroll = math.max(0, DATA.nbScroll - 1); tone(1)
    elseif b == "dpdown" then DATA.nbScroll = DATA.nbScroll + 1; tone(1)
    elseif b == "x" then WAVE.natureBack = "missions"; scene = "nature" end
    return
  end
  if scene == "dialog" then
    local d = dlg
    if d.choices and d.i == #d.lines and (b == "dpleft" or b == "dpright" or b == "dpup" or b == "dpdown") then
      if b == "dpup" or b == "dpleft" then d.sel = (d.sel - 2) % #d.choices + 1 else d.sel = d.sel % #d.choices + 1 end
      return
    end
    if b == "a" then
      d.i = d.i + 1
      if d.i > #d.lines then closeDialog() end
    elseif b == "b" then
      if d.choices then d.sel = #d.choices end
      d.i = #d.lines + 1; closeDialog()
    end
    return
  end
  if scene == "scope" then
    if b == "b" or b == "start" then scene = backScene()
    elseif b == "leftshoulder" then DATA.scopeZoom = math.max(1, (DATA.scopeZoom or 1) / 1.5); tone(1)
    elseif b == "rightshoulder" then DATA.scopeZoom = math.min(2.5, (DATA.scopeZoom or 1) * 1.5); tone(1) end
    return
  end
  if scene == "fin" then DATA.finPress(b); return end
  if scene == "ending" then if b == "a" or b == "start" then scene = backScene() end; return end
  if scene == "fight" then if b == "b" then endFishing(); say("Tu as lâché prise.") end; return end
  if scene == "map" then if b == "b" or b == "start" or b == "x" then scene = backScene() end; return end
  if scene == "nature" then
    local cats = WAVE.natureCats()
    if b == "b" or b == "start" then scene = WAVE.natureBack
    elseif b == "dpleft" or b == "leftshoulder" then WAVE.naturePage = (WAVE.naturePage - 2) % #cats + 1; tone(1)
    elseif b == "dpright" or b == "rightshoulder" then WAVE.naturePage = WAVE.naturePage % #cats + 1; tone(1) end
    return
  end
  if scene == "journal" then
    local pages = math.max(1, math.ceil(#WAVE.journalEntries() / 4))
    if b == "b" or b == "start" then scene = backScene()
    elseif b == "dpleft" or b == "leftshoulder" then WAVE.journalPage = math.max(1, WAVE.journalPage - 1)
    elseif b == "dpright" or b == "rightshoulder" then WAVE.journalPage = math.min(pages, WAVE.journalPage + 1) end
    return
  end
  if scene == "story" then WAVE.storyPress(b); return end
  if scene == "tuto" then WAVE.tutoPress(b); return end
  if scene == "puzzle" then WAVE.puzzlePress(b); return end
  if scene == "solitaire" then WAVE.solitPress(b); return end
  if scene == "profiles" then WAVE.profPress(b); return end
  if scene == "versus" then WAVE.vsPress(b); return end
  if scene == "profname" then WAVE.kbPress(b); return end
  if scene == "oie" then WAVE.oiePress(b); return end
  if scene == "dames" then WAVE.damPress(b); return end
  if scene == "morpion" then WAVE.morpPress(b); return end
  if scene == "p4" then WAVE.p4Press(b); return end
  if scene == "coloring" then WAVE.colPress(b); return end
  if scene == "kitchen" then cookPress(b); return end
  if scene == "mirror" then WAVE.mirPress(b); return end
  if scene == "tenue" then DATA.tenuePress(b); return end
  if scene == "trouve" or scene == "colis" then DATA.trouvePress(b); return end
  if scene == "deco" then WAVE.decoPress(b); return end
  if scene == "garden" then WAVE.gardenPress(b); return end
  if scene == "brico" then DATA.BR.press(b); return end
  if scene == "jouet" then DATA.JO.press(b); return end
  if scene == "memory" then
    local g = memG
    if g.mode == "who" then
      if b == "b" or b == "start" then scene = backScene(); return end
      if b == "dpleft" or b == "dpup" then g.sel = (g.sel + 2) % 4 + 1; tone(1)
      elseif b == "dpright" or b == "dpdown" then g.sel = g.sel % 4 + 1; tone(1)
      elseif b == "a" then
        tone(3)
        if g.sel == 1 then g.names, g.np, g.robotLvl, g.mode, g.sel = { WAVE.PROF.meName() }, 1, nil, "deck", g.deck or 1
        elseif g.sel == 4 then g.names, g.np, g.mode, g.sel = { WAVE.PROF.meName(), "Lila" }, 2, "robotlvl", 1
        else g.names, g.np, g.robotLvl, g.mode, g.sel = {}, g.sel, nil, "pick", 1 end
      end
      return
    end
    if g.mode == "pick" then
      local items = memEntries(g)
      if b == "b" then
        if #g.names > 0 then table.remove(g.names); g.sel = 1 else g.mode, g.sel = "who", g.np end
        return
      end
      if b == "dpup" or b == "dpleft" then g.sel = (g.sel - 2) % #items + 1; tone(1)
      elseif b == "dpdown" or b == "dpright" then g.sel = g.sel % #items + 1; tone(1)
      elseif b == "a" then
        tone(3); local it = items[g.sel]
        if it and not it.plus then memPickName(g, it.t)
        else WAVE.PROF.openKb("Surnom de la joueuse " .. (#g.names + 1) .. " ?", function(name)
          local n2 = WAVE.PROF.add(name); scene = "memory"; memPickName(memG, n2 or name)
        end) end
      end
      return
    end
    if g.mode == "robotlvl" or g.mode == "level" or g.mode == "deck" then
      if b == "b" then
        if g.mode == "level" then g.mode, g.sel = "deck", g.deck or 1
        elseif g.mode == "deck" and g.robotLvl then g.mode, g.sel = "robotlvl", g.robotLvl
        elseif g.mode == "deck" and (g.np or 1) > 1 then table.remove(g.names); g.mode, g.sel = "pick", 1
        else g.mode, g.sel = "who", g.robotLvl and 4 or (g.np or 1) end
        return
      end
      if b == "dpleft" or b == "dpup" then g.sel = (g.sel + 1) % 3 + 1; tone(1)
      elseif b == "dpright" or b == "dpdown" then g.sel = g.sel % 3 + 1; tone(1)
      elseif b == "a" then
        tone(3)
        if g.mode == "robotlvl" then g.robotLvl, g.mode, g.sel = g.sel, "deck", g.deck or 1
        elseif g.mode == "deck" then g.deck, g.mode, g.sel = g.sel, "level", 1
        else startMemory(g.sel) end
      end
      return
    end
    if b == "b" or b == "start" then scene = backScene(); return end
    if g.pairs == g.total then if b == "a" then startMemory(g.lvl) end; return end
    if g.wait > 0 or g.players[g.turn].robot then return end
    local cols, rows = g.cols, math.ceil(#g.cards / g.cols)
    local c, r = (g.sel - 1) % cols, math.floor((g.sel - 1) / cols)
    if b == "dpleft" then c = (c + cols - 1) % cols elseif b == "dpright" then c = (c + 1) % cols
    elseif b == "dpup" then r = (r + rows - 1) % rows elseif b == "dpdown" then r = (r + 1) % rows end
    g.sel = math.min(#g.cards, r * cols + c + 1)
    if b == "a" then memFlip(g, g.sel) end
    return
  end
  if scene == "rythme" then
    local g = rytG
    if b == "b" or b == "start" then scene = backScene(); return end
    if g.mode == "end" then if b == "a" then scene = backScene() end; return end
    if g.mode == "play" and RYT_KEY[b] then
      local k = RYT_KEY[b]; g.lit, g.litT = k, 0.25; tone(k)
      g.i = g.i + 1
      if g.seq[g.i] ~= k then g.mode = "end"; g.win = false
      elseif g.i == #g.seq then
        if #g.seq >= 8 then g.mode = "end"; g.win = true; give("shell", 2); give("perle", 1); saveGame()
        else g.seq[#g.seq + 1] = math.random(4); g.mode = "show"; g.i = 0; g.t = -0.9 end
      end
    end
    return
  end
  if scene == "piano" then
    if b == "start" or b == "back" then if pianoG.src then pianoG.src:stop() end; scene = backScene(); return end
    if pianoG.done then if b == "a" then scene = backScene() end; return end
    if LANE_KEY[b] then pianoHit(LANE_KEY[b]) end
    return
  end
  if scene == "bag" then
    DATA.bagSec = DATA.bagSec or 1; DATA.bagSel = DATA.bagSel or 1
    if b == "y" or b == "b" or b == "lefttrigger" then scene = backScene()
    elseif b == "x" then tone(1); DATA.telOpen()   -- le telephone est dans le sac
    elseif b == "leftshoulder" then DATA.bagSec = (DATA.bagSec - 2) % 9 + 1; DATA.bagSel = 1; tone(1)
    elseif b == "rightshoulder" then DATA.bagSec = DATA.bagSec % 9 + 1; DATA.bagSel = 1; tone(1)
    elseif b == "dpleft" then DATA.bagSel = math.max(1, DATA.bagSel - 1); tone(1)
    elseif b == "dpright" then DATA.bagSel = DATA.bagSel + 1; tone(1)
    elseif b == "dpup" then DATA.bagSel = math.max(1, DATA.bagSel - 3); tone(1)
    elseif b == "dpdown" then DATA.bagSel = DATA.bagSel + 3; tone(1) end
    return
  end
  if scene == "help" then
    if b == "a" then WAVE.startTuto(function() scene = "help" end)
    elseif b == "b" or b == "back" or b == "start" then scene = backScene() end
    return
  end
  if scene == "menu" then
    local L = DATA.menuRows(); local n = #L
    if b == "dpup" then menuSel = (menuSel - 2) % n + 1 elseif b == "dpdown" then menuSel = menuSel % n + 1 end
    if b == "start" then scene = backScene()
    elseif b == "b" then
      if DATA.menuTab then menuSel = DATA.menuFrom or 1; DATA.menuTab = nil else scene = backScene() end
    elseif b == "a" and L[menuSel] then L[menuSel][2]() end
    return
  end
  if scene == "toys" then
    local n = #WAVE.GAMES
    if b == "dpleft" then menuSel = (menuSel - 2) % n + 1 elseif b == "dpright" then menuSel = menuSel % n + 1
    elseif b == "dpup" and menuSel > 3 then menuSel = menuSel - 3 elseif b == "dpdown" then if menuSel + 3 <= n then menuSel = menuSel + 3 elseif math.ceil(menuSel / 3) < math.ceil(n / 3) then menuSel = n end end
    if b == "b" or b == "start" then
      scene = backScene()
    elseif b == "a" then WAVE.GAMES[menuSel].start() end
    return
  end
  if scene == "songs" then
    if b == "dpup" then menuSel = (menuSel - 2) % 3 + 1 elseif b == "dpdown" then menuSel = menuSel % 3 + 1 end
    if b == "b" or b == "start" then scene = backScene() end
    if b == "a" then startPiano(menuSel) end
    return
  end
  -- dehors ou dans une maison
  if DATA.finFly then
    if b == "b" then DATA.finFly.t = DATA.finFly.dur end   -- B : passer la transition
    return
  end
  if fishG and (fishG.kind == "fish" or fishG.phase == "fight") then   -- pendant la pêche
    if b == "a" and fishG.phase == "bite" then startFight("fish")
    elseif b == "a" and fishG.phase == "wait" then say("Patience… attends que le poisson morde.", 1.6)
    elseif b == "b" then fishG = nil end
    return
  end
  if DATA.bathAct and (b == "a" or b == "b") then if DATA.bathAct.t > 0.5 then DATA.endBath() end; return end
  if DATA.lieAct then return end   -- Myah dort : aucun bouton ne la reveille en sursaut
  if b == "start" then scene = "menu"; menuSel = 1; DATA.menuTab = nil
  elseif b == "back" then scene = "help"
  elseif b == "y" or b == "lefttrigger" then scene = "bag"
  elseif b == "righttrigger" then scene = "missions"
  elseif b == "x" then scene = "map"
  elseif b == "a" then actionA()
  elseif b == "rightshoulder" or b == "leftshoulder" then
    -- Bebelita : la longue-vue n'est dans les objets que le soir, pas le jour
    local dir = b == "rightshoulder" and 1 or -1
    repeat tool = (tool - 1 + dir) % #TOOLS + 1
    until (TOOLS[tool].k ~= "scope" or (DATA.clock or 0) >= 420) and (TOOLS[tool].k ~= "axe" or DATA.BR.axeOk())
    DATA.toolT = 5.5
  end
end
local function release(b)
  if scene == "piano" and pianoG and LANE_KEY[b] then pianoG.held[LANE_KEY[b]] = nil end
end
local lastIn = ""
-- L2/R2 sur R36S/ArkOS : selon le mapping SDL, ce sont des axes analogiques
-- (triggerleft/triggerright), des boutons gamepad, ou des boutons bruts.
-- On ecoute les trois voies, avec anti-rebond pour ne pas ouvrir+fermer d'un coup.
TRIG = { state = { left = false, right = false }, last = { left = -9, right = -9 } }
function TRIG.press(side, source)
  local now = love.timer.getTime()
  if now - TRIG.last[side] < 0.3 then return end
  TRIG.last[side] = now
  padUsed = true; lastIn = (side == "left" and "L2" or "R2") .. " (" .. source .. ")"
  press(side == "left" and "lefttrigger" or "righttrigger")
end
function TRIG.axis(side, v, source)
  if v > 0.45 and not TRIG.state[side] then TRIG.state[side] = true; TRIG.press(side, source)
  elseif v < 0.25 then TRIG.state[side] = false end
end
function TRIG.poll()
  if not pad or not pad:isGamepad() then return end
  local okL, vl = pcall(pad.getGamepadAxis, pad, "triggerleft")
  local okR, vr = pcall(pad.getGamepadAxis, pad, "triggerright")
  if okL and vl then TRIG.axis("left", vl, "axe") end
  if okR and vr then TRIG.axis("right", vr, "axe") end
end
function love.gamepadpressed(j, b)
  if b == "lefttrigger" then TRIG.press("left", "bouton"); return end
  if b == "righttrigger" then TRIG.press("right", "bouton"); return end
  padUsed = true; lastIn = "manette " .. b; press(b)
end
function love.gamepadreleased(j, b) release(b) end
function love.gamepadaxis(j, axis, v)
  if axis == "triggerleft" then TRIG.axis("left", v, "axe")
  elseif axis == "triggerright" then TRIG.axis("right", v, "axe") end
end
-- au clavier (PC). Si la console envoie aussi des touches, on les ignore dès que la manette a parlé (sinon tout se fait deux fois)
local KEYS = { ["return"] = "start", space = "a", z = "a", lshift = "b", lctrl = "b", y = "y", x = "x", tab = "back", backspace = "b", q = "leftshoulder", e = "rightshoulder", f = "lefttrigger", g = "righttrigger", up = "dpup", down = "dpdown", left = "dpleft", right = "dpright" }
function love.keypressed(k) lastIn = "touche " .. k; if padUsed then return end; if KEYS[k] then press(KEYS[k]) end end
function love.keyreleased(k) if padUsed then return end; if KEYS[k] then release(KEYS[k]) end end
function love.joystickpressed(j, n)
  -- boutons bruts 7/8 = L2/R2 sur le mapping ArkOS type ogs (SDL b6/b7, numerotes a partir de 1)
  if n == 7 then TRIG.press("left", "bouton brut")
  elseif n == 8 then TRIG.press("right", "bouton brut")
  elseif not j:isGamepad() then lastIn = "bouton " .. n end
end
function love.joystickadded(j) pad = j end

-- ======================= démarrage =======================
function love.load()
  love.graphics.setDefaultFilter("linear", "linear")
  DATA.musicStart()   -- générique dès l'écran titre, comme la V web
  walkMask = love.filesystem.read("assets/walk.bin")
  wideMask = love.filesystem.read("assets/wide.bin")   -- zones larges du web (D.wide) : les habitants evitent bords, falaise et passages etroits
  -- Retour Bebelita 2026-12-16 : devant la poissonnerie de Kahn, le masque
  -- fermait un coin de sable libre entre l'etal et la plage, passage un peu
  -- bloque. On degage ce couloir de sable (x 308-359, y 380-415, sauf le
  -- petit pot au milieu) pour Myah et les habitants, sans ouvrir l'etal,
  -- les caisses ni les tables au nord.
  do
    local cells = {}
    for cy = 95, 103 do for cx = 77, 89 do
      if not ((cx == 84 or cx == 85) and (cy == 98 or cy == 99)) then cells[#cells + 1] = cy * GW + cx + 1 end
    end end
    local function patched(mask)
      if not mask then return mask end
      local b = {}
      for i = 1, #mask do b[i] = mask:sub(i, i) end
      for _, i in ipairs(cells) do b[i] = "\1" end
      for _, z in ipairs({ { 266, 358, 290, 374 }, { 293, 360, 311, 375 } }) do   -- les paniers de poissons devant l'etal : on ne marche pas dessus
        for cy = math.floor(z[2] / CELL), math.floor(z[4] / CELL) do for cx = math.floor(z[1] / CELL), math.floor(z[3] / CELL) do b[cy * GW + cx + 1] = "\0" end end
      end
      return table.concat(b)
    end
    -- Bebelita 2026-12-28 : sur la plage, ce qui est pose a plat (livre, coussins, coquillage) n'arrete plus Myah
    for _, z in ipairs(DATA.APLAT) do
      for cy = math.floor(z[2] / CELL), math.floor(z[4] / CELL) do for cx = math.floor(z[1] / CELL), math.floor(z[3] / CELL) do cells[#cells + 1] = cy * GW + cx + 1 end end
    end
    walkMask, wideMask = patched(walkMask), patched(wideMask)
  end
  -- Retour Bebelita 2026-12-16 : pres du musee Kaikiti, Myah marchait a cote
  -- du ponton, dans le vide. On ne garde, autour du musee, que le vrai
  -- ponton : terrasse ronde, passerelle vers l'observatoire, ponton en
  -- diagonale et escalier ouest. Le vide au sud de la terrasse et autour
  -- des passerelles est ferme, pour Myah comme pour les habitants.
  do
    local polys = {
      { {596,116},{642,120},{674,136},{660,148},{610,134},{594,128} },   -- ponton en diagonale
      { {556,96},{580,88},{628,88},{652,98},{650,112},{628,122},{590,124},{562,116} },  -- terrasse ronde
      { {532,92},{560,86},{576,96},{566,112},{540,112} },                 -- terrasse ouest
      { {640,86},{706,82},{706,102},{642,106} },                          -- passerelle observatoire
      { {544,108},{566,108},{556,186},{534,186} },                        -- escalier ouest
    }
    local function keep(x, y)
      for _, P in ipairs(polys) do if insidePoly(P, x, y) then return true end end
      return false
    end
    local function cleared(mask)
      if not mask then return mask end
      local b = {}
      for i = 1, #mask do b[i] = mask:sub(i, i) end
      for cy = 0, GH - 1 do for cx = 0, GW - 1 do
        local x, y = cx * CELL + 2, cy * CELL + 2
        if x >= 530 and x <= 710 and y >= 78 and y <= 150 and not (x > 674 and y > 104) and not keep(x, y) then
          b[cy * GW + cx + 1] = "\0"
        end
      end end
      return table.concat(b)
    end
    walkMask, wideMask = cleared(walkMask), cleared(wideMask)
  end
  -- Retour Bebelita 2026-12-17 : Myah ne pouvait plus monter a l'echelle
  -- vers le musee au niveau des manguiers/cocotiers. Le nettoyage ci-dessus
  -- avait isole le troncon d'echelle (x 560, y 116-136) du ponton en bas
  -- et de la terrasse en haut. On rouvre le vrai couloir de l'echelle
  -- dessinee, du ponton du bassin a la terrasse du musee, assez large
  -- pour Myah, sans ouvrir le vide ni la falaise a cote. Meme principe
  -- pour le porche du Poste de Soin (porte 350,243 fermee dans le masque).
  do
    local polys = {
      { {542,96},{580,96},{572,196},{536,196} },   -- echelle musee, manguiers/cocotiers
      { {338,232},{364,232},{364,256},{338,256} }, -- porche Poste de Soin
    }
    local function opened(mask)
      if not mask then return mask end
      local b = {}
      for i = 1, #mask do b[i] = mask:sub(i, i) end
      for cy = 0, GH - 1 do for cx = 0, GW - 1 do
        local x, y = cx * CELL + 2, cy * CELL + 2
        for _, P in ipairs(polys) do if insidePoly(P, x, y) then b[cy * GW + cx + 1] = "\1" end end
      end end
      return table.concat(b)
    end
    walkMask = opened(walkMask)   -- acces de Myah ; les habitants gardent wideMask, ils ne grimpent pas l'echelle
  end
  seaMask = love.filesystem.read("assets/sea.bin") or string.rep("\0", GW * GH)
  names = love.filesystem.load("assets/walk_names.lua")()
  for sh, d in pairs(names) do frameIndex[sh] = {}; for i, n in ipairs(d.names) do frameIndex[sh][n] = i - 1 end end
  do   -- l'ecriture du jeu web (Borel) ; si le fichier manque, l'ecriture de LOVE
    local function ec(n) local ok, f = pcall(love.graphics.newFont, "assets/fonts/swa.ttf", n, "light"); local d = love.graphics.newFont(n); if not ok then return d end; f:setFallbacks(d); return f end
    fonts.s, fonts.m, fonts.l, fonts.b, fonts.dlg, fonts.xl = ec(18), ec(21), ec(34), ec(26), ec(27), ec(46)
  end
  local js = love.joystick.getJoysticks(); pad = js[1]
  S = newSave(); refreshSlots()
  setupWorld(); setupNpcs()
  img("assets/map.jpg"); DATA.useSheet("assets/myah/walk.png")
  require("charge")(DATA, love, IMG)
end

-- ======================= deplacements des habitants (comme la version web) =======================
-- Regle d'or du web : l'animation de marche ne tourne que si le personnage bouge vraiment ;
-- a l'arret, pose fixe de face (ou tournee vers Myah). Longues pauses entre deux petits trajets.
local NM = {}
function NM.pathOk(x0, y0, x1, y1)   -- ligne droite libre, comme npcPathOk du web
  local d = dist(x0, y0, x1, y1); local n = math.max(1, math.ceil(d / 4))
  for i = 1, n do if not walkable(x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n) then return false end end
  return true
end
function NM.wideOk(x, y) return wideMask and cellOf(wideMask, x, y) == 1 end
function NM.segWide(x0, y0, x1, y1)   -- segment au milieu des chemins, pas sur les bords/le vide (sauf pres des extremites : portes, escalier)
  local d = dist(x0, y0, x1, y1); local n = math.max(1, math.ceil(d / 4))
  for i = 1, n - 1 do
    local u = i / n
    if u * d > 20 and (1 - u) * d > 20 and not NM.wideOk(x0 + (x1 - x0) * u, y0 + (y1 - y0) * u) then return false end
  end
  return true
end
function NM.accessOut(x, y)   -- acces a ne jamais gener dehors : portes, porches, jardiniere, coffres
  for _, h in ipairs(DATA.houses) do
    local r = h.id == "poissonnerie" and 18 or 26   -- poissonnerie : couloir de sable devant l'etal utilisable, halo degage
    if not h.sub and (dist(x, y, h.door[1], h.door[2]) < r or dist(x, y, h.exit[1], h.exit[2]) < r) then return true end
  end
  if dist(x, y, 241, 156) < 26 then return true end   -- la jardiniere de Maman
  for _, c in pairs(CHESTS) do if not c.house and dist(x, y, c.x, c.y) < 26 then return true end end
  return false
end
function NM.accessIn(h, up, x, y)   -- acces a ne jamais gener dedans : sortie, echelle, points d'interaction, coffres
  if not up and dist(x, y, h.sexit[1], h.sexit[2]) < 60 then return true end
  local I = D2.inside[h.id] or {}
  if I.ladder then
    local L = up and I.ladder[2] or I.ladder[1]
    if L and dist(x, y, L[1], L[2]) < 55 then return true end
  end
  for _, sp in ipairs(SPOTS[h.id] or {}) do
    if (not sp.up or up) and (sp.up or not up) and dist(x, y, sp.x, sp.y) < 50 then return true end
  end
  for _, c in pairs(CHESTS) do
    if c.house == h.id and (not c.up or up) and dist(x, y, c.x, c.y) < 55 then return true end
  end
  return false
end
function NM.segAccess(x0, y0, x1, y1)   -- le segment traverse-t-il une zone d'acces ?
  local d = dist(x0, y0, x1, y1); local n = math.max(1, math.ceil(d / 4))
  for i = 1, n - 1 do if NM.accessOut(x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n) then return true end end
  return false
end
-- Exterieur, traces de Bebelita (2026-12-17) : 37 traits turquoise sur la
-- carte, simplifies en segments (coordonnees du monde 917x512). Dehors, un
-- habitant ne marche que dans ces couloirs, sur une case marchable de Myah
-- (jamais vide, eau, maison, etal ou decor), ponton du musee sur le ponton.
-- Deux petits raccords de routine, sur de vrais pontons : ponton du bateau
-- (Zyno, Kahn, porte du bateau) et passerelle vers la porte de
-- l'observatoire. La plage sud-ouest, entouree par ses traits, est une zone.
NM.outSegs = {
  398,322,383,349,28, 383,349,350,382,28, 350,382,336,408,28, 336,408,421,418,28, 421,418,400,417,28, 400,417,364,402,28,
  364,402,361,401,28, 361,401,366,407,28, 366,407,392,421,28, 392,421,444,435,28, 444,435,411,424,28, 411,424,380,407,28,
  380,407,398,417,28, 398,417,412,434,28, 412,434,375,430,28, 375,430,325,399,28, 325,399,314,394,28, 314,394,336,410,28,
  336,410,309,389,28, 309,389,295,385,28, 295,385,311,396,28, 311,396,301,396,28, 301,396,261,384,28, 261,384,219,360,28,
  219,360,207,339,28, 207,339,222,342,28, 222,342,261,366,28, 261,366,332,393,28, 332,393,360,427,28, 360,427,312,388,28,
  312,388,272,370,28, 272,370,252,365,28, 252,365,324,415,28, 324,415,331,423,28, 331,423,329,426,28, 329,426,312,426,28,
  312,426,297,411,28, 297,411,316,410,28, 316,410,331,401,28, 331,401,398,339,28, 398,339,382,339,28, 382,339,371,343,28,
  371,343,327,372,28, 327,372,336,370,28, 336,370,368,342,28, 368,342,337,365,28, 337,365,328,379,28, 328,379,327,392,28,
  327,392,338,393,28, 338,393,365,364,28, 365,364,339,393,28, 339,393,338,419,28, 349,394,375,430,28, 375,430,398,443,28,
  398,443,417,447,28, 417,447,431,447,28, 431,447,443,439,28, 443,439,458,435,28, 458,435,510,435,28, 510,435,533,425,28,
  533,425,534,419,28, 534,419,528,418,28, 528,418,469,419,28, 469,419,443,424,28, 443,424,437,428,28, 437,428,439,441,28,
  439,441,499,444,28, 499,444,530,438,28, 530,438,550,426,28, 550,426,557,414,28, 557,414,517,423,28, 517,423,519,427,28,
  519,427,546,427,28, 546,427,565,407,28, 507,326,554,369,28, 554,369,473,335,28, 473,335,510,359,28, 510,359,540,363,28,
  540,363,537,355,28, 537,355,505,337,28, 505,337,469,330,28, 469,330,466,326,28, 466,326,483,326,28, 483,326,546,359,28,
  546,359,533,356,28, 533,356,482,316,28, 482,316,480,313,28, 480,313,517,315,28, 517,315,536,320,28, 536,320,573,338,28,
  573,338,499,330,28, 499,330,565,340,28, 565,340,595,354,28, 595,354,623,360,28, 623,360,580,360,28, 580,360,554,368,28,
  554,368,649,368,28, 649,368,564,371,28, 564,371,636,379,28, 636,379,653,379,28, 653,379,657,376,28, 657,376,631,375,28,
  631,375,591,366,28, 591,366,580,360,28, 580,360,578,356,28, 578,356,667,354,28, 667,354,670,341,28, 670,341,656,335,28,
  656,335,642,335,28, 642,335,609,352,28, 609,352,672,337,28, 672,337,692,337,28, 634,367,647,376,28, 647,376,676,376,28,
  676,376,681,377,28, 681,377,678,380,28, 678,380,664,372,28, 664,372,696,373,28, 671,360,703,348,28, 703,348,734,313,28,
  734,313,738,300,28, 738,300,726,303,28, 726,303,703,334,28, 703,334,674,362,28, 674,362,686,344,28, 686,344,723,309,28,
  723,309,746,266,28, 746,266,731,277,28, 731,277,687,335,28, 687,335,692,336,28, 692,336,698,331,28, 698,331,720,301,28,
  720,301,734,265,28, 734,265,735,246,28, 735,246,742,264,28, 742,264,713,217,28, 713,217,719,218,28, 719,218,720,223,28,
  720,223,715,222,28, 715,222,694,203,28, 694,203,673,170,28, 673,170,674,147,28, 674,147,704,112,28, 704,112,695,129,28,
  695,129,691,170,28, 691,170,684,172,28, 684,172,681,169,28, 681,169,682,139,28, 682,139,690,124,28, 690,124,709,110,28,
  707,131,700,138,28, 700,138,696,179,28, 696,179,727,250,28, 727,250,728,288,28, 728,288,735,273,28, 735,273,732,237,28,
  732,237,722,218,28, 722,218,682,169,28, 682,169,685,140,28, 685,140,704,117,28, 693,340,674,343,28, 674,343,628,371,28,
  628,371,619,386,28, 693,348,646,377,28, 646,377,638,388,28, 625,348,637,360,28, 637,360,685,361,28, 515,324,540,324,28,
  540,324,570,334,28, 570,334,619,337,28, 534,340,541,349,28, 541,349,581,356,28, 581,356,607,356,28, 607,356,639,346,28,
  627,116,662,144,28, 662,144,631,120,28, 631,120,675,150,28, 617,114,635,113,28, 635,113,639,109,28, 639,109,632,109,28,
  632,109,614,120,28, 614,120,630,111,28, 630,111,639,99,28, 639,99,687,95,28, 682,90,706,87,28, 706,87,689,103,28,
  689,103,690,111,28, 690,111,696,113,28, 696,113,699,99,28, 611,113,564,111,28, 564,111,557,105,28, 573,108,564,97,28,
  564,97,559,96,28, 567,96,547,95,28, 568,103,564,110,28, 564,110,564,123,28, 564,123,546,178,28, 546,178,563,149,28,
  563,149,570,117,28, 570,117,570,138,28, 570,138,556,168,28, 556,168,543,182,28, 539,179,513,170,28, 513,170,488,171,28,
  488,171,448,207,28, 448,207,449,199,28, 449,199,464,182,28, 464,182,498,178,28, 549,184,557,191,28, 557,191,593,201,28,
  593,201,610,234,28, 610,234,610,245,28, 558,178,484,224,28, 484,224,511,214,28, 511,214,553,185,28, 553,185,479,223,28,
  479,223,508,202,28, 508,202,482,219,28, 482,219,460,221,28, 460,221,448,211,28, 448,211,448,214,28, 456,196,454,212,28,
  454,212,465,226,28, 440,206,391,242,28, 391,242,404,239,28, 404,239,448,209,28, 448,209,409,235,28, 409,235,391,253,28,
  443,211,448,218,28, 448,218,462,224,28, 405,239,445,272,28, 445,272,463,301,28, 463,301,424,258,28, 424,258,405,251,28,
  405,251,447,288,28, 447,288,452,300,28, 459,298,462,311,28, 462,311,477,321,28, 477,321,502,322,28, 502,322,504,313,28,
  504,313,471,302,28, 471,302,507,309,28, 448,310,443,305,28, 443,305,438,305,28, 438,305,407,317,28, 407,317,390,327,28,
  390,327,397,328,28, 397,328,455,310,28, 455,310,431,316,28, 431,316,394,336,28, 394,336,424,321,28, 397,319,395,313,28,
  395,313,377,305,28, 377,305,332,293,28, 332,293,276,271,28, 276,271,253,269,28, 253,269,245,272,28, 245,272,280,272,28,
  280,272,341,280,28, 341,280,258,280,28, 258,280,259,275,28, 259,275,271,272,28, 271,272,308,272,28, 308,272,391,326,28,
  328,263,342,254,28, 342,254,375,242,28, 375,242,397,228,28, 397,228,346,257,28, 346,257,329,275,28, 329,275,382,233,28,
  382,233,401,223,28, 401,223,331,273,28, 331,273,328,276,28, 328,276,332,277,28, 332,277,412,226,28, 412,226,446,216,28,
  446,216,433,218,28, 433,218,409,230,28, 409,230,340,283,28, 197,297,214,314,28, 214,314,190,294,28, 190,294,204,307,28,
  204,307,212,317,28, 212,317,210,319,28, 210,319,198,284,28, 198,284,222,310,28, 222,310,216,313,28, 216,313,209,308,28,
  209,308,199,286,28, 199,286,136,277,28, 136,277,139,258,28, 139,258,170,225,28, 170,225,150,242,28, 150,242,139,260,28,
  139,260,147,262,28, 147,262,174,236,28, 174,236,150,271,28, 150,271,162,252,28, 162,252,144,259,28, 144,259,149,242,28,
  149,242,182,220,28, 182,220,166,226,28, 166,226,180,221,28, 180,221,117,224,28, 117,224,135,224,28, 135,224,152,216,28,
  152,216,139,218,28, 160,220,194,218,28, 194,218,216,212,28, 216,212,226,202,28, 226,202,174,211,28, 174,211,194,210,28,
  194,210,213,202,28, 213,202,228,191,28, 228,191,219,190,28, 219,190,172,215,28, 172,215,177,219,28, 177,219,203,217,28,
  203,217,224,202,28, 224,202,234,184,28, 234,184,195,211,28, 189,197,179,192,28, 223,212,233,217,28, 233,217,266,250,28,
  266,250,239,234,28, 239,234,225,217,28, 225,217,261,255,28, 261,255,263,259,28, 263,259,256,257,28, 256,257,222,227,28,
  222,227,221,219,28, 234,230,238,253,28, 238,253,257,275,28, 257,275,233,253,28, 233,253,231,245,28, 259,253,306,272,28,
  236,184,260,149,28, 260,149,270,142,28, 270,142,222,208,28, 222,208,222,201,28, 222,201,238,174,28, 238,174,255,152,28,
  255,152,225,186,28, 225,186,240,163,28, 240,163,264,143,28, 264,143,275,138,28, 219,314,213,342,28, 226,388,182,424,16,
  182,424,132,428,16, 700,95,760,82,16,
  573,108,565,101,28, 565,101,563,97,28, 563,97,559,96,28, 567,96,557,95,28, 557,95,552,95,28, 552,95,547,95,28, 547,95,547,95,28, -- 2 traits habitants pres du musee (Bebelita 2026-12-17)
}
NM.outBeach = { { 195, 385 }, { 360, 400 }, { 380, 455 }, { 250, 465 }, { 200, 440 } }
function NM.outOk(x, y)
  if not walkable(x, y) then return false end
  if insidePoly(NM.outBeach, x, y) then return true end
  if not NM.outBuckets then   -- index par cases de 64 px, construit une fois
    NM.outBuckets = {}
    for i = 1, #NM.outSegs, 5 do
      local x0, y0, x1, y1, r = NM.outSegs[i], NM.outSegs[i + 1], NM.outSegs[i + 2], NM.outSegs[i + 3], NM.outSegs[i + 4]
      for bx = math.floor((math.min(x0, x1) - r) / 64), math.floor((math.max(x0, x1) + r) / 64) do
        for by = math.floor((math.min(y0, y1) - r) / 64), math.floor((math.max(y0, y1) + r) / 64) do
          local k = bx + by * 100
          NM.outBuckets[k] = NM.outBuckets[k] or {}
          NM.outBuckets[k][#NM.outBuckets[k] + 1] = i
        end
      end
    end
  end
  local bucket = NM.outBuckets[math.floor(x / 64) + math.floor(y / 64) * 100]
  if not bucket then return false end
  for _, i in ipairs(bucket) do
    local x0, y0, x1, y1, r = NM.outSegs[i], NM.outSegs[i + 1], NM.outSegs[i + 2], NM.outSegs[i + 3], NM.outSegs[i + 4]
    local dx, dy = x1 - x0, y1 - y0
    local l2 = dx * dx + dy * dy
    local t = l2 > 0 and math.max(0, math.min(1, ((x - x0) * dx + (y - y0) * dy) / l2)) or 0
    if dist(x, y, x0 + t * dx, y0 + t * dy) <= r then return true end
  end
  return false
end
function NM.segOut(x0, y0, x1, y1)   -- tout le segment reste dans les couloirs traces ?
  local d = dist(x0, y0, x1, y1); local n = math.max(1, math.ceil(d / 2))
  for i = 1, n - 1 do if not NM.outOk(x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n) then return false end end
  return true
end
NM.cellMem = {}
function NM.cellInfo(X, Y)   -- 0 bloquee, 1 large, 2 etroite ; +4 devant un acces (gardee en memoire)
  local k = Y * GW + X; local v = NM.cellMem[k]
  if v then return v end
  local x, y = X * CELL + 2, Y * CELL + 2
  v = (not walkable(x, y) or not NM.outOk(x, y)) and 0 or (NM.wideOk(x, y) and 1 or 2) + (NM.accessOut(x, y) and 4 or 0)
  NM.cellMem[k] = v; return v
end
function NM.routeFree()   -- un seul trajet long a la fois : jamais dix calculs dans la meme image
  local t = love.timer.getTime(); if t < (NM.routeAt or 0) then return false end
  NM.routeAt = t + 0.35; return true
end
-- Les trajets se calculent par petits bouts, sur plusieurs images : le jeu ne se fige plus. L'habitant reflechit sur place, Myah continue.
NM.thinks, NM.thinkPool, NM.thinkEnd = {}, {}, 0
function NM.breathe()   -- appele dans les calculs longs : temps ecoule, la suite a l'image d'apres
  if NM.thinking and love.timer.getTime() > NM.thinkEnd then coroutine.yield(false) end
end
function NM.thinkRun(q, ...)
  NM.thinking = q; local ok, fini = coroutine.resume(q.co, ...); NM.thinking = nil
  if not ok then error(debug.traceback(q.co, tostring(fini))) end
  if fini then NM.thinkPool[#NM.thinkPool + 1] = q.co; return true end
  local o = q.o; o.moving = false
  q.S, q.party, q.x, q.y, q.house, q.eve, q.route = S, DATA.party, o.x, o.y, o.house, o.eveRoute, o.route
end
function NM.think(o, fn, a)   -- fait fn(o, a) ; s'il faut du temps, NM.thinkTick finira
  if NM.thinking then return fn(o, a) end
  for _, q in ipairs(NM.thinks) do if q.o == o then return end end
  local co = table.remove(NM.thinkPool) or coroutine.create(function(f, x, y) while true do f(x, y); f, x, y = coroutine.yield(true) end end)
  local q = { o = o, co = co }
  if not NM.thinkRun(q, fn, o, a) then NM.thinks[#NM.thinks + 1] = q end
end
function NM.thinkTick()   -- une fois par image : 4 ms de calcul au plus
  NM.thinkEnd = love.timer.getTime() + 0.004
  for i = 1, #NM.thinks do local q = table.remove(NM.thinks, 1); local o = q.o
    if q.S == S and q.party == DATA.party and q.x == o.x and q.y == o.y and q.house == o.house and q.eve == o.eveRoute and q.route == o.route then   -- sinon, il a ete deplace entre-temps : on oublie ce calcul
      if not NM.thinkRun(q) then NM.thinks[#NM.thinks + 1] = q end
    end
  end
end
function NM.routeFind(x0, y0, x1, y1, allowAccess)   -- plus court chemin sur les cases marchables (Nijan, Kahn) ; evite les acces sauf trajet du soir/degagement
  local function nearCell(x, y)
    local cx, cy = math.floor(x / CELL), math.floor(y / CELL)
    for r = 0, 14 do for dy = -r, r do for dx = -r, r do
      if math.max(math.abs(dx), math.abs(dy)) == r then
        local X, Y = cx + dx, cy + dy
        if X >= 0 and Y >= 0 and X < GW and Y < GH and walkable(X * CELL + 2, Y * CELL + 2) then return X, Y end
      end
    end end end
  end
  local ax, ay = nearCell(x0, y0); local bx, by = nearCell(x1, y1)
  if not ax or not bx then return nil end
  -- Dijkstra : cout fort hors des zones larges du web, les habitants restent
  -- au milieu des chemins, jamais sur les bords, la falaise ou dans le vide
  -- (l'escalier du musee reste possible, bien centre, quand il n'y a pas d'autre passage)
  local from, cost, heap = {}, {}, { { 0, ay * GW + ax } }
  from[ay * GW + ax] = -1; cost[ay * GW + ax] = 0
  local function hpush(c, i)
    heap[#heap + 1] = { c, i }; local j = #heap
    while j > 1 do local par = math.floor(j / 2); if heap[par][1] <= heap[j][1] then break end; heap[par], heap[j] = heap[j], heap[par]; j = par end
  end
  local function hpop()
    local top = heap[1]; heap[1] = heap[#heap]; heap[#heap] = nil; local j = 1
    while true do
      local l, r, m = j * 2, j * 2 + 1, j
      if heap[l] and heap[l][1] < heap[m][1] then m = l end
      if heap[r] and heap[r][1] < heap[m][1] then m = r end
      if m == j then break end; heap[m], heap[j] = heap[j], heap[m]; j = m
    end
    return top
  end
  while #heap > 0 do
    NM.breathe(); local top = hpop(); local c0, i = top[1], top[2]
    if c0 <= (cost[i] or 1e9) then
      local cx, cy = i % GW, math.floor(i / GW)
      if cx == bx and cy == by then break end
      for n = 1, 4 do
        local X, Y = cx + (n == 1 and 1 or n == 2 and -1 or 0), cy + (n == 3 and 1 or n == 4 and -1 or 0)
        local v = 0
        if X >= 0 and Y >= 0 and X < GW and Y < GH then
          if X == bx and Y == by then v = walkable(X * CELL + 2, Y * CELL + 2) and (NM.wideOk(X * CELL + 2, Y * CELL + 2) and 1 or 2) or 0
          else v = NM.cellInfo(X, Y); if v >= 4 then v = allowAccess and v - 4 or 0 end end
        end
        if v > 0 then
          local nc = c0 + 1 + (v == 1 and 0 or 9)
          if nc < (cost[Y * GW + X] or 1e9) then cost[Y * GW + X] = nc; from[Y * GW + X] = i; hpush(nc, Y * GW + X) end
        end
      end
    end
  end
  if not from[by * GW + bx] then return nil end
  local pts, i = {}, by * GW + bx
  while i ~= -1 do pts[#pts + 1] = { (i % GW) * CELL + 2, math.floor(i / GW) * CELL + 2 }; i = from[i] end
  local out = {}
  for j = #pts, 1, -1 do
    local pt = pts[j]
    if #out < 2 then out[#out + 1] = pt
    else
      local a, b = out[#out - 1], out[#out]
      if (b[1] - a[1]) * (pt[2] - b[2]) == (b[2] - a[2]) * (pt[1] - b[1]) then out[#out] = pt else out[#out + 1] = pt end
    end
  end
  out[#out + 1] = { x1, y1 }
  local sm, i = { out[1] }, 1   -- lissage : moins d'escaliers, marche douce sans zigzags
  while i < #out do
    local j = #out
    while j > i + 1 and not NM.breathe() and not (NM.pathOk(out[i][1], out[i][2], out[j][1], out[j][2]) and NM.segWide(out[i][1], out[i][2], out[j][1], out[j][2])
      and NM.segOut(out[i][1], out[i][2], out[j][1], out[j][2])
      and (allowAccess or not NM.segAccess(out[i][1], out[i][2], out[j][1], out[j][2]))) do j = j - 1 end
    sm[#sm + 1] = out[j]; i = j
  end
  return sm
end
function NM.npcFace(o, dx, dy)
  -- planches web : 0 = face (bas), 1 = gauche, 2 = droite, 3 = dos (haut).
  -- Toujours l'axe dominant du deplacement REEL : jamais de marche a reculons,
  -- meme en diagonale (avant, la diagonale gardait l'ancienne vue, parfois opposee).
  local ax, ay = math.abs(dx), math.abs(dy)
  if o.row == 1 or o.row == 2 then if ay > ax * 1.35 then o.row = dy > 0 and 0 or 3 else o.row = dx >= 0 and 2 or 1 end
  elseif o.row == 0 or o.row == 3 then if ax > ay * 1.35 then o.row = dx >= 0 and 2 or 1 else o.row = dy > 0 and 0 or 3 end
  elseif ax >= ay then o.row = dx >= 0 and 2 or 1 else o.row = dy > 0 and 0 or 3 end
end
NM.PAS = 0.8   -- allure des habitants : 20 % plus calme (le pas suit la distance, les jambes ralentissent aussi)
function NM.npcStep(o, tx, ty, speed, dt)   -- avance vers (tx,ty) ; rend "arrive", "bloque" ou nil
  local dx, dy = tx - o.x, ty - o.y
  local d = math.sqrt(dx * dx + dy * dy)
  if d < 1.5 then o.moving = false; return "arrive" end
  local st = math.min(d, speed * NM.PAS * dt)
  local nx, ny = o.x + dx / d * st, o.y + dy / d * st
  -- jamais a travers maisons/eau/meubles : meme zone marchable que Myah, sans exception
  if not NM.outOk(nx, ny) then   -- glissement le long de l'obstacle, dans le couloir trace seulement
    if NM.outOk(nx, o.y) then ny = o.y elseif NM.outOk(o.x, ny) then nx = o.x
    elseif NM.outOk(o.x, o.y) then o.moving = false; return "bloque" end
    -- sinon il est deja hors couloir (arrivee, routine) : on le laisse en sortir
  end
  if not o.eveRoute and not o.clearing and NM.accessOut(nx, ny) and not NM.accessOut(o.x, o.y) then o.moving = false; return "bloque" end   -- jamais devant une porte, un porche, la jardiniere
  if dist(nx, ny, o.x, o.y) < st * 0.3 then o.moving = false; return "bloque" end   -- avance quasi nulle : coin coince, on abandonne ce trajet
  for _, q in ipairs(npcs) do
    if q ~= o and not q.house and dist(nx, ny, q.x, q.y) < 14 and dist(nx, ny, q.x, q.y) < dist(o.x, o.y, q.x, q.y) then o.moving = false; return "bloque" end
  end
  local adx, ady = nx - o.x, ny - o.y; o.x, o.y = nx, ny; o.moving = true; o.walkT = o.walkT + st / 10; NM.npcFace(o, adx, ady)   -- vue sur le deplacement reel (glissement compris), pas sur la cible
  return nil
end
function NM.followRoute(o, speed, dt)   -- suit o.route ; rend true quand le trajet est fini ou bloque
  if not o.route then return true end
  local q = o.route[o.ri or 1]
  if not q then o.route = nil; o.moving = false; return true end
  local r = NM.npcStep(o, q[1], q[2], speed, dt)
  if r == "arrive" then
    o.ri = (o.ri or 1) + 1
    if o.ri > #o.route then o.route = nil; o.moving = false; return true end
  elseif r == "bloque" then
    o.blk = (o.blk or 0) + dt
    if o.blk > 2 then o.route = nil; o.moving = false; o.blk = 0; return true end
  else o.blk = 0 end
  return false
end
function NM.updateOutdoorNpc(o, dt)
  if DATA.party then o.moving = false; return end   -- fete : tout le monde reste autour de la table web
  if not walkable(o.x, o.y) then o.x, o.y = unstickWorld(o.x, o.y); o.route, o.moving = nil, false end   -- jamais dans le vide, l'eau ou le decor
  if DATA.BR.seat(o) then return end   -- assis sur un objet fabrique par Myah
  if o.eveRoute then return end   -- le soir, eveUpdate le ramene chez lui : pas de balade en meme temps
  local k, dp = o.d.k, dist(o.x, o.y, player.x, player.y)
  if o.clearing then   -- il degage l'acces ou il se trouvait, puis reprend sa routine
    if NM.followRoute(o, o.visitTransit and 10 or 5.5, dt) then
      o.clearing, o.visitTransit = false, nil; o.wait = 3 + math.random() * 4
      if o.pendingIn and not (place and place.id == o.pendingIn[1]) then   -- arrive a la porte : il entre tout de suite
        local d = o.pendingIn; o.pendingIn = nil
        o.house, o.x, o.y, o.up, o.ponton, o.route, o.moving, o.row = d[1], d[2], d[3], d[4], nil, nil, false, 0
        o.inSet, o.wait = nil, 3 + math.random() * 4
      end
    end
    return
  end
  if not o.eveRoute and NM.accessOut(o.x, o.y) then   -- jamais devant un acces : il s'ecarte gentiment vers une case libre
    for r = 30, 70, 8 do
      local done = false
      for a = 0, 15 do
        local tx, ty = o.x + math.cos(a * math.pi / 8) * r, o.y + math.sin(a * math.pi / 8) * r
        if NM.outOk(tx, ty) and not NM.accessOut(tx, ty) then
          local route = NM.routeFind(o.x, o.y, tx, ty, true)
          if route then o.route, o.ri, o.clearing, done = route, 1, true, true; break end
        end
      end
      if done then break end
    end
    if o.clearing then return end
  end
  -- regle absolue dehors aussi : Myah approche d'une porte, d'un coffre,
  -- de la jardiniere ou du ponton du bateau, l'habitant pres s'ecarte
  if not place and not o.clearing and not o.eveRoute then
    local accesses = { { 241, 156 } }
    for _, h in ipairs(DATA.houses) do if not h.sub then accesses[#accesses + 1] = h.door; accesses[#accesses + 1] = h.exit end end
    for _, c in pairs(CHESTS) do if not c.house then accesses[#accesses + 1] = { c.x, c.y } end end
    for _, a in ipairs(accesses) do
      if dist(player.x, player.y, a[1], a[2]) < 55 and dist(o.x, o.y, a[1], a[2]) < 58 then
        local bestRoute, bestScore = nil, -1
        for r = 48, 84, 8 do
          for i = 0, 15 do
            local tx, ty = a[1] + math.cos(i * math.pi / 8) * r, a[2] + math.sin(i * math.pi / 8) * r
            if NM.outOk(tx, ty) and not NM.accessOut(tx, ty) and dist(tx, ty, player.x, player.y) > 34 then
              local crowded = false
              for _, q in ipairs(npcs) do if q ~= o and not q.house and dist(tx, ty, q.x, q.y) < 24 then crowded = true; break end end
              if not crowded then
                local route = NM.routeFind(o.x, o.y, tx, ty, true)
                local score = dist(tx, ty, player.x, player.y) - r * 0.3
                if route and score > bestScore then bestRoute, bestScore = route, score end
              end
            end
          end
        end
        if bestRoute then o.route, o.ri, o.clearing = bestRoute, 1, true end
        if o.clearing then return end
        break
      end
    end
  end
  if DATA.AN.update(o, dt) then return end   -- il cueille ou il peche
  if k == "kahn" and not o.ponton then   -- allers-retours etalon <-> ponton, comme le web (sans la caisse)
    if dp < 34 then o.moving = false; return end
    if o.route then if NM.followRoute(o, 4.5, dt) then o.wait = o.atPier and (2 + math.random() * 1.5) or (14 + math.random() * 12) end; return end
    o.moving = false; o.wait = o.wait - dt
    if o.wait <= 0 then
      local tgt = o.atPier and { o.hx, o.hy } or { 226, 388 }
      o.route = NM.routeFind(o.x, o.y, tgt[1], tgt[2]); o.ri = 1; o.atPier = not o.atPier
      if not o.route then o.wait = 10; o.atPier = not o.atPier end
    end
    return
  end
  if k == "frere" and not o.ponton then   -- Nijan : grandes balades plage/arbres, longues pauses, comme le web
    if dp < 40 then o.moving = false; return end
    if o.route then if NM.followRoute(o, 5, dt) then o.wait = 8 + math.random() * 10 end; return end
    o.moving = false; o.wait = o.wait - dt
    if o.wait <= 0 then
      local targets = { { o.hx, o.hy }, { 230, 402 }, { 300, 426 }, { 340, 442 }, { 320, 430 }, { 620, 390 }, { 640, 398 }, { 572, 408 } }   -- plage sur le sable, dans les traces (anciens points dans l'eau)
      local t = targets[math.random(#targets)]
      if NM.accessOut(t[1], t[2]) then o.wait = 3; return end
      o.route = NM.routeFind(o.x, o.y, t[1], t[2]); o.ri = 1
      if not o.route then o.wait = 5 + math.random() * 5 end
    end
    return
  end
  -- les autres : petits trajets autour de leur place, longues pauses (rythme du web)
  local isLila = k == "lila"
  if dp < (isLila and 30 or 52) then o.moving = false; return end   -- s'arrete quand Myah approche
  if o.route then
    if NM.followRoute(o, 4.7, dt) then o.going = false; o.wait = isLila and (2 + math.random() * 3) or (7 + math.random() * 9) end
  else
    o.wait = o.wait - dt
    if o.wait > 0 then return end
    o.wait = isLila and (2 + math.random() * 3) or (7 + math.random() * 8)
    if math.random() < (isLila and 0.1 or 0.5) then return end   -- parfois, il reste simplement sur place
    for _ = 1, 10 do
      local a = math.random() * math.pi * 2
      local r = 10 + math.random() * ((isLila and 36 or 26) - 10)
      local tx, ty = o.hx + math.cos(a) * r, o.hy + math.sin(a) * r * 0.7
      local bad = not NM.outOk(tx, ty) or not NM.wideOk(tx, ty) or NM.accessOut(tx, ty)   -- couloirs traces, jamais passage etroit (web)
      if not bad then for _, c in pairs(CHESTS) do if not c.house and dist(tx, ty, c.x, c.y) < 26 then bad = true end end end
      if not bad then for _, h in ipairs(DATA.houses) do if dist(tx, ty, h.door[1], h.door[2]) < 24 then bad = true end end end
      if not bad then for _, g in ipairs(garden) do if dist(tx, ty, g.x, g.y) < 24 then bad = true end end end
      if not bad then for _, q in ipairs(npcs) do if q ~= o and not q.house and dist(tx, ty, q.x, q.y) < 24 then bad = true end end end
      if not bad and dist(tx, ty, player.x, player.y) >= 24 then
        local route = NM.routeFind(o.x, o.y, tx, ty)   -- chemin valide sur les cases de Myah, jamais en ligne droite a travers un obstacle
        if route then o.tx, o.ty, o.going, o.route, o.ri = tx, ty, true, route, 1; break end
      end
    end
  end
end
-- Maison de Myah, traces de Bebelita (2026-12-17, "plus ou moins ca") :
-- turquoise = couloirs au sol ou Miraai peut marcher (ouest et sud de la
-- table, devant la cuisine, derriere le canape, salon devant la salle de
-- bain) ; rouge = jamais (table et chaises, echelle, salle de bain).
-- Ces zones ne concernent que Miraai : Myah garde tous ses acces, et Kito
-- reste exactement ou il est, assis sur le canape (HOME_POS inchange).
NM.mamanZones = {
  { { 160, 575 }, { 560, 575 }, { 560, 768 }, { 220, 768 }, { 160, 680 } },              -- cuisine devant, ouest et sud de la table
  { { 530, 560 }, { 855, 560 }, { 855, 635 }, { 530, 635 } },                            -- derriere le canape, au sud du pied de l'echelle
  { { 530, 555 }, { 700, 555 }, { 700, 600 }, { 530, 635 } },                            -- coude derriere le dossier du canape, au sol
  { { 790, 590 }, { 900, 625 }, { 1000, 665 }, { 1094, 694 }, { 1020, 735 }, { 850, 750 }, { 790, 720 } }, -- salon, devant la salle de bain
  { { 520, 630 }, { 870, 630 }, { 870, 768 }, { 520, 768 } }, -- devant le canape : relie cuisine et salon sans traverser le canape
}
NM.mamanRed = {
  { { 380, 495 }, { 552, 495 }, { 552, 588 }, { 380, 588 } }, -- table web (trajet Miraai au sud, 400,600)
  { { 685, 440 }, { 760, 440 }, { 760, 600 }, { 685, 600 } },                            -- echelle
  { { 800, 380 }, { 1290, 380 }, { 1290, 640 }, { 1240, 610 }, { 1100, 665 }, { 1000, 620 }, { 900, 580 }, { 800, 540 } }, -- douche, lavabo, miroir, toilettes
}
-- acces a ne pas gener : un trajet de Miraai ne passe pas dessus
NM.mamanAccess = { { 260, 620, 34 }, { 722, 592, 20 }, { 660, 585, 24 }, { 688, 735, 26 },
  { 930, 605, 42 }, { 1103, 640, 42 }, { 1215, 640, 42 }, { 1103, 578, 42 } }
function NM.mamanOk(x, y, route)
  if x < 150 or x > 1100 or y < 570 or y > 765 then return false end
  local h = houseById("home")
  if not h then return false end
  local ok = false
  for _, z in ipairs(NM.mamanZones) do if insidePoly(z, x, y) then ok = true; break end end
  if not ok then return false end
  for _, z in ipairs(NM.mamanRed) do if insidePoly(z, x, y) then return false end end
  -- sol et meubles comme Myah, avec boites englobantes pour aller vite
  local walk = insidePoly(h.floor, x, y)
  if walk then
    if not NM.mamanBlockBox then
      NM.mamanBlockBox = {}
      for _, b in ipairs((D2.inside.home or {}).blocks or {}) do
        local x0, y0, x1, y1 = 1e9, 1e9, -1e9, -1e9
        for _, q in ipairs(b) do x0, y0 = math.min(x0, q[1]), math.min(y0, q[2]); x1, y1 = math.max(x1, q[1]), math.max(y1, q[2]) end
        NM.mamanBlockBox[#NM.mamanBlockBox + 1] = { b, x0, y0, x1, y1 }
      end
    end
    for _, b in ipairs(NM.mamanBlockBox) do
      if x >= b[2] and x <= b[4] and y >= b[3] and y <= b[5] and insidePoly(b[1], x, y) then walk = false; break end
    end
    if walk and not DATA.sdbOn then
      for _, b in ipairs((D2.inside.home or {}).walls or {}) do if insidePoly(b, x, y) then walk = false; break end end
    end
  end
  if not walk then return false end   -- blocs recales 2026-12-17 : aucune exception, jamais sur le canape ni un meuble
  if route then
    for _, a in ipairs(NM.mamanAccess) do if dist(x, y, a[1], a[2]) < a[3] then return false end end
  end
  return true
end
function NM.routeInside(h, up, x0, y0, x1, y1)   -- trajet de Miraai dans ses traces (grille 5 px, BFS)
  local step = 5
  local function key(gx, gy) return gy * 1000 + gx end
  local ax, ay = math.floor(x0 / step), math.floor(y0 / step)
  local bx, by = math.floor(x1 / step), math.floor(y1 / step)
  if not NM.mamanOk(x1, y1, true) then return nil end
  -- Marge de securite autour des meubles : le chemin d'un habitant ne
  -- rase jamais un plateau, une assise ou un lit. Seuls le depart et
  -- l'arrivee, deja verifies au sol, peuvent etre plus pres.
  local safeMemo, safeRaw = {}, nil
  local function safe(x, y)
    local mk = math.floor(x / 2.5) * 10000 + math.floor(y / 2.5)
    if safeMemo[mk] ~= nil then return safeMemo[mk] end
    local r = safeRaw(x, y); safeMemo[mk] = r; return r
  end
  safeRaw = function(x, y)
    if NM.mamanOk(x, y, true) and NM.mamanOk(x - 7, y) and NM.mamanOk(x + 7, y)
      and NM.mamanOk(x, y - 7) and NM.mamanOk(x, y + 7) then return true end
    -- seul passage etroit des traces : entre la chaise est et la table
    -- basse, au sud de la table, marge reduite mais toujours au sol
    if x > 470 and x < 545 and y > 695 and y < 725 and NM.mamanOk(x, y, true)
      and NM.mamanOk(x, y - 2) and NM.mamanOk(x, y + 2) then return true end
    -- coude derriere le dossier du canape : meme marge reduite, au sol
    return x > 530 and x < 680 and y > 555 and y < 625 and NM.mamanOk(x, y, true)
      and NM.mamanOk(x - 2, y) and NM.mamanOk(x + 2, y)
      and NM.mamanOk(x, y - 2) and NM.mamanOk(x, y + 2)
  end
  local from, q, head = {}, { { ax, ay } }, 1
  from[key(ax, ay)] = false
  while head <= #q do
    NM.breathe(); local c = q[head]; head = head + 1
    if c[1] == bx and c[2] == by then break end
    for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }, { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } }) do
      local gx, gy = c[1] + d[1], c[2] + d[2]
      local X, Y = gx * step + step / 2, gy * step + step / 2
      if not from[key(gx, gy)] and from[key(gx, gy)] ~= false
        and ((gx == bx and gy == by) or safe(X, Y)) then
        -- pas de diagonale qui coupe le coin d'un meuble
        if d[1] == 0 or d[2] == 0 or (NM.mamanOk((c[1] + d[1]) * step + step / 2, c[2] * step + step / 2) and NM.mamanOk(c[1] * step + step / 2, (c[2] + d[2]) * step + step / 2)) then
          from[key(gx, gy)] = c; q[#q + 1] = { gx, gy }
        end
      end
    end
  end
  if not from[key(bx, by)] then return nil end
  local pts, c = {}, { bx, by }
  while c do pts[#pts + 1] = { c[1] * step + step / 2, c[2] * step + step / 2 }; c = from[key(c[1], c[2])] end
  local out = {}
  for j = #pts, 1, -1 do out[#out + 1] = pts[j] end
  out[#out + 1] = { x1, y1 }
  local sm, i = { out[1] }, 1   -- lissage : moins d'escaliers, marche douce sans sauts de direction
  while i < #out do
    local j = #out
    while j > i + 1 and dist(out[i][1], out[i][2], out[j][1], out[j][2]) > 140 do j = j - 1 end
    while j > i + 1 do
      NM.breathe(); local a, b = out[i], out[j]
      local d = dist(a[1], a[2], b[1], b[2]); local n = math.max(1, math.ceil(d / 2)); local ok = true
      for t = 1, n - 1 do
        local X, Y = a[1] + (b[1] - a[1]) * t / n, a[2] + (b[2] - a[2]) * t / n
        if not safe(X, Y) then ok = false; break end
      end
      if ok then break end
      j = j - 1
    end
    sm[#sm + 1] = out[j]; i = j
  end
  return sm
end
function NM.updateMaman(dt)   -- son trajet aussi se calcule par petits bouts
  for _, o in ipairs(npcs) do if o.d.k == "maman" and o.house == "home" and not o.abed then NM.think(o, NM.mamanOne, dt) end end
end
function NM.mamanOne(o, dt)   -- Miraai se promene dans les traces turquoise de Bebelita, jamais sur table, echelle ni salle de bain
  if DATA.party then return end   -- pendant la fete, Miraai reste sur la plage avec tout le monde
  do
    do
      local h = houseById("home")
      if o.clearIn and not o.route then o.clearIn = nil end
      if not NM.mamanOk(o.x, o.y) then
        -- filet de securite : revenue a pied, sans saut, vers son point le
        -- plus proche si elle se retrouvait hors de ses traces
        local bp, bd = o.wp[1], 1e9
        for i, pt in ipairs(o.wp) do local d = dist(o.x, o.y, pt[1], pt[2]); if d < bd then bp, bd, o.wi = pt, d, i end end
        local dx, dy = bp[1] - o.x, bp[2] - o.y
        local st = math.min(bd, 20 * dt)
        if bd > 0.01 then NM.npcFace(o, dx, dy); o.x, o.y = o.x + dx / bd * st, o.y + dy / bd * st end
        o.route, o.moving, o.wait = nil, true, 2
        return
      end
      -- si Myah vient a un acces (cuisine, echelle, sortie, douche, lavabo,
      -- toilettes, miroir) et que Miraai est pres, elle s'ecarte gentiment
      -- vers un de ses points loin de cet acces ; en trajet, elle continue.
      if place and place.id == "home" and not place.up and not o.clearIn then
        for _, a in ipairs(NM.mamanAccess) do
          if dist(player.x, player.y, a[1], a[2]) < 95 and dist(o.x, o.y, a[1], a[2]) < 120 then
            local best, bi, bd = nil, nil, 1e9
            for i, pt in ipairs(o.wp) do
              if dist(pt[1], pt[2], a[1], a[2]) > 180 and dist(o.x, o.y, pt[1], pt[2]) < bd then
                local route = NM.routeInside(h, false, o.x, o.y, pt[1], pt[2])
                if route then best, bi, bd = route, i, dist(o.x, o.y, pt[1], pt[2]) end
              end
            end
            if best then o.route, o.ri, o.wi, o.clearIn = best, 1, bi, true end
            break
          end
        end
      end
      if place and place.id == "home" and not place.up and not o.route and dist(o.x, o.y, player.x, player.y) < 45 then o.moving, o.row = false, 0; return end
      if o.route then
        local budget = 21 * NM.PAS * dt   -- avance continue, vitesse reguliere assortie au cycle de marche : jamais de saut d'image ni de recalage sur un point
        o.moving = false
        while budget > 0 and o.route do
          local q = o.route[o.ri or 1]
          if not q then o.route = nil; o.clearIn = nil; o.moving, o.row = false, 0; o.wait = 7 + math.random() * 9; break end
          local dx, dy = q[1] - o.x, q[2] - o.y
          local d = math.sqrt(dx * dx + dy * dy)
          if d < 0.01 then o.ri = (o.ri or 1) + 1
          else
            local st = math.min(d, budget)
            local nx, ny = o.x + dx / d * st, o.y + dy / d * st
            if not NM.mamanOk(nx, ny) then
              -- jamais coincee au bord : glissement doux le long du couloir,
              -- sinon demi-tour propre et nouveau trajet tout de suite
              if NM.mamanOk(nx, o.y) then ny = o.y
              elseif NM.mamanOk(o.x, ny) then nx = o.x
              else
                local bp, bd = 1, 1e9
                for i, pt in ipairs(o.wp) do local dd = dist(o.x, o.y, pt[1], pt[2]); if dd < bd then bp, bd = i, dd end end
                o.route, o.clearIn, o.wi = nil, nil, bp; o.moving, o.row = false, 0; o.wait = 0.4; break
              end
            end
            NM.npcFace(o, nx - o.x, ny - o.y); o.x, o.y = nx, ny
            o.moving = true; o.walkT = o.walkT + st / 28   -- cadence douce, reguliere, liee a la distance
            budget = budget - st
            if st >= d then o.ri = (o.ri or 1) + 1 end
          end
          if o.route and (o.ri or 1) > #o.route then o.route = nil; o.clearIn = nil; o.moving, o.row = false, 0; o.wait = 7 + math.random() * 9 end
        end
      else
        o.moving, o.row = false, 0; o.wait = o.wait - dt
        if o.wait <= 0 then
          -- un seul trajet calcule par promenade (point tire au hasard),
          -- garde en memoire ensuite : pas de gel sur la console
          NM.mamanRoutes = NM.mamanRoutes or {}
          local cand = {}
          for i in ipairs(o.wp) do if i ~= o.wi then cand[#cand + 1] = i end end
          for i = #cand, 2, -1 do local j = math.random(i); cand[i], cand[j] = cand[j], cand[i] end
          local done = false
          for _, i in ipairs(cand) do
            local pt = o.wp[i]
            local nearAccess = false
            if place and place.id == "home" and not place.up then
              for _, a in ipairs(NM.mamanAccess) do
                if dist(player.x, player.y, a[1], a[2]) < 95 and dist(pt[1], pt[2], a[1], a[2]) < 125 then nearAccess = true; break end
              end
            end
            if not nearAccess and NM.mamanOk(pt[1], pt[2], true) then
              local atWp = o.wp[o.wi] and dist(o.x, o.y, o.wp[o.wi][1], o.wp[o.wi][2]) < 2
              local key = atWp and (o.wi .. "-" .. i) or nil
              local route = key and NM.mamanRoutes[key] or NM.routeInside(h, false, o.x, o.y, pt[1], pt[2])
              if key and route then NM.mamanRoutes[key] = route end
              if route then o.route, o.ri, o.wi, done = route, 1, i, true; break end
            end
          end
          if not done then o.wait = 2 end
        end
      end
    end
  end
end

-- Interieurs, traces turquoise de Bebelita (2026-12-17, fichier complet) :
-- Poste de Soin, Comptoir, Musee, Bateau, Cale, Observatoire, Ukaï,
-- Epicerie, Poissonnerie. Segments simplifies de ses traits (coordonnees
-- du lieu). Un habitant dedans ne marche que dans ces couloirs au sol,
-- sur le sol marchable de Myah (jamais meuble, comptoir, bureau, etagere,
-- etal, lit, vitrine, longue-vue), et ses trajets evitent portes,
-- echelles, interactions, coffres et passages etroits (NM.inAccess).
-- Poses web gardees : Yulia assise a son bureau, Maïmaï derriere son
-- comptoir, Kito exactement sur le canape de la maison (aucun des trois
-- n'est deplace par ce systeme). Myah garde tous ses acces : ses zones
-- de marche ne changent pas.
NM.inSegs = {
  care = {
    784, 816, 752, 816, 27, 752, 816, 560, 965, 27, 560, 965, 782, 815, 27, 782, 815, 744, 820, 27, 744, 820, 541, 951, 27, 541, 951, 774, 781, 27, 774, 781, 603, 933, 27, 603, 933, 769, 831, 27, 769, 831, 555, 989, 27, 555, 989, 774, 850, 27,
    774, 850, 587, 992, 27, 587, 992, 851, 808, 27, 851, 808, 576, 981, 27, 576, 981, 786, 823, 27, 786, 823, 522, 962, 27, 522, 962, 421, 936, 27, 421, 936, 411, 898, 27, 411, 898, 592, 831, 27, 592, 831, 445, 901, 27, 445, 901, 406, 904, 27,
    406, 904, 413, 888, 27, 413, 888, 576, 840, 27, 576, 840, 525, 887, 27, 525, 887, 459, 909, 27, 459, 909, 411, 904, 27, 411, 904, 405, 863, 27, 405, 863, 512, 824, 27, 512, 824, 414, 868, 27, 414, 868, 330, 858, 27, 330, 858, 362, 826, 27,
    362, 826, 451, 837, 27, 451, 837, 341, 842, 27, 341, 842, 325, 821, 27, 325, 821, 474, 781, 27, 474, 781, 451, 829, 27, 451, 829, 387, 864, 27, 387, 864, 298, 864, 27, 298, 864, 160, 794, 27, 160, 794, 82, 824, 27, 82, 824, 160, 789, 27,
    160, 789, 69, 842, 27, 69, 842, 162, 797, 27, 162, 797, 235, 791, 27, 235, 791, 325, 810, 27, 325, 810, 381, 871, 27, 381, 871, 400, 767, 27, 400, 767, 435, 711, 27, 435, 711, 389, 797, 27, 389, 797, 427, 650, 27, 427, 650, 514, 652, 27,
    514, 652, 432, 636, 27, 432, 636, 437, 655, 27, 437, 655, 467, 657, 27, 467, 657, 526, 631, 27, 526, 631, 458, 628, 27, 458, 628, 445, 682, 27, 445, 682, 461, 617, 27, 461, 617, 429, 628, 27, 429, 628, 450, 714, 27, 450, 714, 355, 848, 27,
    355, 848, 274, 855, 27, 274, 855, 166, 821, 27, 166, 821, 334, 831, 27, 334, 831, 442, 860, 27, 442, 860, 496, 898, 27, 496, 898, 509, 874, 27, 509, 874, 440, 832, 27, 440, 832, 507, 941, 27, 507, 941, 352, 861, 27, 352, 861, 333, 869, 27,
    333, 869, 354, 919, 27, 354, 919, 480, 978, 27, 480, 978, 469, 941, 27, 469, 941, 397, 885, 27, 397, 885, 419, 884, 27, 419, 884, 555, 954, 27, 555, 954, 480, 850, 27, 480, 850, 624, 909, 27, 624, 909, 494, 780, 27, 494, 780, 552, 852, 27,
    552, 852, 565, 903, 27, 565, 903, 226, 794, 27, 226, 794, 51, 812, 27, 514, 860, 533, 892, 27, 533, 892, 581, 898, 27, 581, 898, 725, 884, 27,
  },
  hall = {
    576, 856, 651, 928, 27, 651, 928, 587, 869, 27, 587, 869, 664, 912, 27, 664, 912, 546, 858, 27, 546, 858, 653, 901, 27, 653, 901, 542, 858, 27, 542, 858, 675, 908, 27, 675, 908, 755, 848, 27, 755, 848, 571, 968, 27, 571, 968, 742, 852, 27,
    742, 852, 629, 874, 27, 629, 874, 757, 832, 27, 757, 832, 666, 860, 27, 666, 860, 523, 957, 27, 523, 957, 696, 861, 27, 696, 861, 542, 984, 27, 542, 984, 754, 860, 27, 754, 860, 570, 989, 27, 570, 989, 809, 855, 27, 809, 855, 659, 952, 27,
    659, 952, 736, 861, 27, 736, 861, 702, 844, 27, 702, 844, 670, 716, 27, 670, 716, 594, 676, 27, 594, 676, 715, 698, 27, 715, 698, 715, 714, 27, 715, 714, 677, 712, 27, 677, 712, 608, 669, 27, 608, 669, 718, 738, 27, 718, 738, 592, 665, 27,
    720, 711, 709, 802, 27, 709, 802, 683, 831, 27, 683, 831, 686, 775, 27, 686, 775, 672, 863, 27, 672, 863, 672, 805, 27, 672, 805, 701, 780, 27, 701, 780, 685, 848, 27, 266, 706, 230, 722, 27, 230, 722, 232, 760, 27, 232, 760, 278, 760, 27,
    278, 760, 360, 706, 27, 360, 706, 291, 700, 27, 291, 700, 240, 759, 27, 240, 759, 237, 783, 27, 237, 783, 267, 784, 27, 267, 784, 326, 703, 27, 326, 703, 246, 714, 27, 246, 714, 202, 788, 27, 202, 788, 304, 757, 27, 304, 757, 334, 720, 27,
    334, 720, 322, 696, 27, 322, 696, 282, 696, 27, 282, 696, 240, 760, 27, 240, 760, 240, 791, 27, 240, 791, 298, 786, 27, 298, 786, 323, 746, 27, 323, 746, 312, 714, 27, 312, 714, 258, 716, 27, 258, 716, 227, 756, 27, 227, 756, 248, 775, 27,
    248, 775, 318, 773, 27, 318, 773, 341, 732, 27, 341, 732, 282, 733, 27, 282, 733, 272, 799, 27, 272, 799, 294, 799, 27, 294, 799, 334, 748, 27, 334, 748, 341, 696, 27, 341, 696, 306, 698, 27, 306, 698, 302, 730, 27, 302, 730, 392, 760, 27,
    392, 760, 301, 748, 27, 301, 748, 286, 792, 27, 286, 792, 366, 796, 27, 366, 796, 382, 752, 27, 382, 752, 347, 732, 27, 347, 732, 299, 732, 27, 299, 732, 299, 778, 27, 299, 778, 362, 808, 27, 362, 808, 360, 762, 27, 360, 762, 323, 740, 27,
    323, 740, 251, 740, 27, 251, 740, 203, 764, 27, 389, 741, 371, 752, 27, 371, 752, 474, 815, 27, 474, 815, 394, 781, 27, 394, 781, 510, 853, 27, 469, 839, 565, 864, 27, 390, 786, 493, 858, 27, 493, 858, 568, 882, 27,
  },
  museum = {
    262, 774, 237, 685, 25, 237, 685, 326, 611, 25, 326, 611, 250, 705, 25, 250, 705, 247, 789, 25, 247, 789, 233, 667, 25, 233, 667, 309, 631, 25, 309, 631, 210, 686, 25, 210, 686, 209, 783, 25, 209, 783, 280, 626, 25, 280, 626, 321, 611, 25,
    321, 611, 195, 659, 25, 195, 659, 191, 753, 25, 191, 753, 218, 780, 25, 218, 780, 250, 768, 25, 250, 768, 203, 674, 25, 203, 674, 298, 659, 25, 298, 659, 183, 712, 25, 183, 712, 180, 759, 25, 180, 759, 246, 783, 25, 246, 783, 202, 685, 25,
    202, 685, 251, 669, 25, 251, 669, 176, 663, 25, 176, 663, 174, 737, 25, 174, 737, 257, 771, 25, 257, 771, 172, 702, 25, 172, 702, 185, 749, 25, 185, 749, 226, 761, 25, 226, 761, 333, 613, 25, 333, 613, 287, 615, 25, 287, 615, 235, 689, 25,
    235, 689, 229, 785, 25, 229, 785, 273, 794, 25, 273, 794, 210, 723, 25, 210, 723, 252, 782, 25, 501, 611, 570, 634, 25, 570, 634, 596, 719, 25, 596, 719, 509, 771, 25, 509, 771, 551, 712, 25, 551, 712, 511, 617, 25, 511, 617, 532, 689, 25,
    532, 689, 479, 750, 25, 479, 750, 518, 719, 25, 518, 719, 529, 647, 25, 529, 647, 564, 708, 25, 564, 708, 503, 743, 25, 503, 743, 503, 711, 25, 503, 711, 557, 634, 25, 557, 634, 564, 737, 25, 564, 737, 510, 757, 25, 510, 757, 539, 722, 25,
    539, 722, 550, 637, 25, 550, 637, 583, 665, 25, 583, 665, 579, 737, 25, 579, 737, 527, 768, 25, 527, 768, 550, 626, 25, 550, 626, 602, 742, 25, 602, 742, 481, 778, 25, 481, 778, 543, 746, 25, 543, 746, 580, 652, 25, 580, 652, 620, 685, 25,
    620, 685, 618, 728, 25, 618, 728, 529, 776, 25, 529, 776, 565, 748, 25, 565, 748, 583, 664, 25, 583, 664, 587, 757, 25, 587, 757, 550, 770, 25, 509, 616, 453, 621, 25, 453, 621, 521, 630, 25, 521, 630, 479, 619, 25, 517, 749, 561, 770, 25,
    561, 770, 636, 723, 25, 636, 723, 543, 801, 25, 543, 801, 601, 748, 25, 601, 748, 607, 702, 25, 607, 702, 532, 615, 25, 532, 615, 583, 682, 25, 215, 711, 229, 761, 25, 229, 761, 263, 780, 25, 263, 780, 248, 745, 25, 248, 745, 272, 786, 25,
    243, 719, 285, 772, 25,
  },
  boat = {
    876, 425, 656, 603, 30, 656, 603, 880, 416, 30, 880, 416, 649, 637, 30, 649, 637, 892, 434, 30, 892, 434, 703, 599, 30, 703, 599, 875, 465, 30, 875, 465, 847, 463, 30, 847, 463, 595, 625, 30, 595, 625, 518, 650, 30, 518, 650, 362, 651, 30,
    362, 651, 628, 451, 30, 628, 451, 586, 448, 30, 586, 448, 510, 484, 30, 510, 484, 383, 587, 30, 383, 587, 457, 481, 30, 457, 481, 424, 483, 30, 424, 483, 339, 563, 30, 339, 563, 318, 611, 30, 318, 611, 426, 531, 30, 426, 531, 530, 415, 30,
    530, 415, 536, 397, 30, 536, 397, 518, 397, 30, 518, 397, 468, 423, 30, 468, 423, 360, 502, 30, 360, 502, 318, 580, 30, 318, 580, 424, 547, 30, 424, 547, 570, 425, 30, 570, 425, 403, 540, 30, 403, 540, 351, 615, 30, 351, 615, 379, 618, 30,
    379, 618, 529, 489, 30, 529, 489, 430, 547, 30, 430, 547, 363, 637, 30, 363, 637, 403, 632, 30, 403, 632, 600, 474, 30, 600, 474, 466, 563, 30, 466, 563, 405, 663, 30, 405, 663, 459, 663, 30, 459, 663, 494, 637, 30, 494, 637, 643, 479, 30,
    643, 479, 513, 601, 30, 513, 601, 450, 710, 30, 450, 710, 612, 519, 30, 612, 519, 536, 594, 30, 536, 594, 503, 663, 30, 503, 663, 562, 653, 30, 562, 653, 684, 538, 30, 684, 538, 638, 536, 30, 638, 536, 523, 606, 30, 523, 606, 473, 665, 30,
    473, 665, 468, 703, 30, 468, 703, 487, 703, 30, 487, 703, 666, 556, 30, 666, 556, 555, 651, 30, 555, 651, 536, 689, 30, 536, 689, 591, 662, 30, 591, 662, 638, 611, 30, 638, 611, 617, 597, 30, 617, 597, 473, 723, 30, 473, 723, 437, 613, 30,
    437, 613, 410, 569, 30, 410, 569, 379, 561, 30, 379, 561, 383, 594, 30, 383, 594, 428, 634, 30, 428, 634, 529, 650, 30, 529, 650, 544, 564, 30, 544, 564, 510, 467, 30, 510, 467, 595, 392, 30, 595, 392, 461, 519, 30, 461, 519, 605, 383, 30,
    605, 383, 449, 563, 30, 449, 563, 450, 611, 30, 450, 611, 541, 599, 30, 541, 599, 640, 531, 30, 640, 531, 666, 479, 30, 666, 479, 570, 500, 30, 570, 500, 489, 569, 30, 489, 569, 454, 634, 30, 454, 634, 457, 696, 30, 457, 696, 492, 702, 30,
    492, 702, 537, 674, 30, 537, 674, 567, 545, 30, 567, 545, 527, 514, 30, 527, 514, 471, 524, 30, 471, 524, 447, 571, 30, 447, 571, 445, 644, 30, 445, 644, 489, 650, 30, 489, 650, 513, 571, 30, 513, 571, 464, 549, 30, 464, 549, 370, 573, 30,
    370, 573, 357, 644, 30, 357, 644, 437, 656, 30, 437, 656, 470, 639, 30, 470, 639, 468, 596, 30, 468, 596, 400, 587, 30, 400, 587, 384, 627, 30, 384, 627, 470, 634, 30, 470, 634, 595, 568, 30, 595, 568, 636, 516, 30, 636, 516, 636, 578, 30,
    636, 578, 680, 575, 30, 680, 575, 685, 535, 30,
  },
  cabin = {
    496, 535, 644, 452, 30, 644, 452, 497, 553, 30, 497, 553, 531, 555, 30, 531, 555, 620, 502, 30, 620, 502, 470, 598, 30, 470, 598, 604, 509, 30, 604, 509, 464, 573, 30, 464, 573, 558, 504, 30, 558, 504, 436, 535, 30, 436, 535, 598, 474, 30,
    598, 474, 568, 491, 30, 568, 491, 595, 491, 30, 595, 491, 697, 432, 30, 697, 432, 614, 480, 30, 614, 480, 664, 477, 30, 664, 477, 690, 451, 30, 690, 451, 623, 465, 30, 623, 465, 691, 400, 30, 691, 400, 661, 463, 30, 661, 463, 700, 390, 30,
    700, 390, 673, 455, 30, 673, 455, 669, 425, 30, 669, 425, 720, 385, 30, 720, 385, 673, 457, 30, 673, 457, 732, 401, 30, 732, 401, 683, 480, 30, 683, 480, 752, 495, 30, 683, 462, 810, 534, 30, 810, 534, 716, 500, 30, 716, 500, 857, 557, 30,
    857, 557, 745, 510, 30, 745, 510, 821, 532, 30, 821, 532, 857, 589, 30, 857, 589, 771, 616, 30, 771, 616, 845, 556, 30, 845, 556, 724, 622, 30, 724, 622, 878, 555, 30, 878, 555, 729, 650, 30, 729, 650, 773, 650, 30, 773, 650, 898, 579, 30,
    898, 579, 903, 565, 30, 903, 565, 866, 568, 30, 866, 568, 794, 601, 30, 794, 601, 888, 573, 30, 888, 573, 777, 618, 30, 777, 618, 900, 564, 30, 900, 564, 807, 589, 30,
  },
  obs = {
    316, 942, 415, 989, 27, 415, 989, 488, 992, 27, 488, 992, 374, 964, 27, 374, 964, 483, 974, 27, 483, 974, 390, 942, 27, 390, 942, 518, 969, 27, 353, 891, 325, 874, 27, 325, 874, 324, 772, 27, 324, 772, 370, 704, 27, 370, 704, 366, 894, 27,
    366, 894, 343, 828, 27, 343, 828, 353, 707, 27, 353, 707, 324, 948, 27, 324, 948, 309, 725, 27, 309, 725, 316, 934, 27, 316, 934, 264, 788, 27, 264, 788, 290, 797, 27, 290, 797, 313, 855, 27, 313, 855, 324, 751, 27, 324, 751, 349, 730, 27,
    349, 730, 333, 876, 27, 333, 876, 335, 786, 27, 335, 786, 374, 699, 27, 374, 699, 362, 836, 27, 362, 836, 319, 900, 27, 319, 900, 313, 772, 27, 313, 772, 343, 709, 27, 343, 709, 359, 833, 27, 359, 833, 404, 937, 27, 404, 937, 356, 841, 27,
    356, 841, 348, 765, 27, 348, 765, 411, 799, 27, 411, 799, 436, 891, 27, 436, 891, 402, 905, 27, 402, 905, 359, 873, 27, 359, 873, 351, 834, 27, 351, 834, 382, 842, 27, 382, 842, 465, 952, 27, 465, 952, 393, 908, 27, 393, 908, 570, 982, 27,
    570, 982, 459, 924, 27, 459, 924, 668, 963, 27, 668, 963, 562, 940, 27, 562, 940, 754, 945, 27, 754, 945, 521, 918, 27, 521, 918, 713, 911, 27, 713, 911, 696, 899, 27, 696, 899, 594, 897, 27, 594, 897, 552, 918, 27, 552, 918, 719, 936, 27,
    719, 936, 536, 944, 27, 536, 944, 730, 950, 27, 730, 950, 762, 939, 27, 762, 939, 749, 926, 27, 749, 926, 566, 937, 27, 566, 937, 576, 964, 27, 576, 964, 692, 971, 27, 692, 971, 741, 944, 27, 741, 944, 753, 911, 27, 753, 911, 623, 908, 27,
    623, 908, 557, 929, 27, 557, 929, 533, 966, 27, 533, 966, 704, 969, 27, 704, 969, 777, 932, 27, 777, 932, 714, 939, 27, 714, 939, 769, 931, 27, 769, 931, 801, 902, 27, 316, 788, 300, 738, 27, 300, 738, 399, 670, 27, 399, 670, 364, 662, 27,
    364, 662, 313, 735, 27, 313, 735, 385, 640, 27, 385, 640, 343, 688, 27, 343, 688, 335, 762, 27, 335, 762, 370, 688, 27, 370, 688, 305, 749, 27, 305, 749, 261, 754, 27, 261, 754, 309, 756, 27, 309, 756, 280, 744, 27,
  },
  ukai = {
    402, 561, 367, 611, 28, 367, 611, 439, 559, 28, 439, 559, 333, 628, 28, 333, 628, 475, 540, 28, 475, 540, 305, 620, 28, 305, 620, 282, 645, 28, 282, 645, 305, 648, 28, 305, 648, 403, 592, 28, 403, 592, 434, 548, 28, 434, 548, 402, 550, 28,
    402, 550, 305, 612, 28, 305, 612, 430, 575, 28, 430, 575, 316, 635, 28, 316, 635, 540, 550, 28, 540, 550, 330, 707, 28, 330, 707, 392, 694, 28, 392, 694, 509, 611, 28, 509, 611, 392, 660, 28, 392, 660, 267, 633, 28, 267, 633, 377, 656, 28,
    377, 656, 375, 603, 28, 375, 603, 462, 582, 28, 462, 582, 343, 641, 28, 343, 641, 388, 647, 28, 388, 647, 485, 584, 28, 379, 637, 515, 753, 28, 515, 753, 390, 677, 28, 390, 677, 483, 720, 28, 483, 720, 526, 754, 28, 526, 754, 506, 756, 28,
    506, 756, 426, 715, 28, 426, 715, 561, 745, 28, 561, 745, 494, 707, 28, 494, 707, 470, 641, 28, 470, 641, 515, 652, 28, 515, 652, 563, 722, 28, 563, 722, 474, 673, 28, 474, 673, 455, 650, 28, 455, 650, 487, 652, 28, 487, 652, 551, 720, 28,
    551, 720, 447, 700, 28, 447, 700, 485, 692, 28, 485, 692, 585, 734, 28, 809, 726, 867, 739, 28, 867, 739, 962, 686, 28, 962, 686, 807, 758, 28, 807, 758, 856, 758, 28, 856, 758, 941, 700, 28, 941, 700, 858, 701, 28, 858, 701, 822, 730, 28,
    822, 730, 816, 751, 28, 816, 751, 885, 753, 28, 885, 753, 987, 719, 28, 987, 719, 881, 756, 28, 881, 756, 866, 767, 28, 866, 767, 905, 766, 28, 905, 766, 1027, 692, 28, 1027, 692, 1030, 658, 28, 1030, 658, 903, 656, 28, 903, 656, 960, 677, 28,
    960, 677, 943, 682, 28, 943, 682, 900, 641, 28, 900, 641, 964, 686, 28, 964, 686, 937, 686, 28, 937, 686, 881, 628, 28, 881, 628, 956, 658, 28, 956, 658, 915, 647, 28, 915, 647, 881, 612, 28, 881, 612, 896, 605, 28, 958, 597, 1066, 677, 28,
    1066, 677, 1000, 605, 28, 1000, 605, 1057, 611, 28, 1057, 611, 1104, 652, 28, 1104, 652, 1036, 609, 28, 1036, 609, 1010, 567, 28, 1010, 567, 1027, 569, 28, 1027, 569, 1114, 652, 28, 1114, 652, 1019, 597, 28, 1019, 597, 1087, 645, 28, 1087, 645, 960, 647, 28,
    553, 722, 655, 767, 28, 621, 302, 691, 285, 28, 691, 285, 718, 270, 28, 718, 270, 657, 272, 28, 657, 272, 754, 239, 28, 706, 207, 818, 311, 28, 818, 311, 737, 264, 28, 737, 264, 826, 321, 28, 742, 258, 614, 277, 28, 724, 247, 837, 309, 28,
  },
  epicerie = {
    443, 531, 526, 500, 30, 526, 500, 590, 444, 30, 590, 444, 426, 587, 30, 426, 587, 601, 454, 30, 601, 454, 448, 579, 30, 448, 579, 648, 467, 30, 648, 467, 445, 570, 30, 445, 570, 475, 546, 30, 475, 546, 368, 589, 30, 368, 589, 509, 523, 30,
    509, 523, 543, 497, 30, 543, 497, 522, 497, 30, 522, 497, 366, 579, 30, 366, 579, 353, 594, 30, 353, 594, 395, 595, 30, 395, 595, 487, 543, 30, 487, 543, 396, 603, 30, 396, 603, 433, 608, 30, 433, 608, 647, 422, 30, 647, 422, 537, 489, 30,
    537, 489, 533, 508, 30, 533, 508, 661, 427, 30, 661, 427, 556, 494, 30, 556, 494, 630, 463, 30, 802, 494, 814, 607, 30, 814, 607, 782, 468, 30, 782, 468, 793, 584, 30, 793, 584, 770, 561, 30, 770, 561, 763, 501, 30, 763, 501, 806, 488, 30,
    806, 488, 826, 570, 30, 826, 570, 808, 460, 30, 808, 460, 830, 447, 30, 830, 447, 850, 568, 30, 850, 568, 810, 540, 30, 810, 540, 809, 456, 30, 809, 456, 832, 456, 30, 832, 456, 837, 538, 30, 837, 538, 812, 542, 30, 812, 542, 802, 498, 30,
    802, 498, 829, 566, 30, 677, 672, 815, 579, 30, 815, 579, 703, 672, 30, 703, 672, 824, 595, 30, 824, 595, 699, 702, 30, 699, 702, 854, 601, 30, 854, 601, 826, 595, 30, 826, 595, 899, 647, 30, 899, 647, 833, 622, 30, 833, 622, 932, 680, 30,
    932, 680, 825, 662, 30, 825, 662, 956, 678, 30, 956, 678, 884, 636, 30, 884, 636, 860, 610, 30, 860, 610, 877, 608, 30, 877, 608, 961, 663, 30, 961, 663, 828, 636, 30, 828, 636, 759, 670, 30, 759, 670, 908, 684, 30, 908, 684, 747, 672, 30,
    747, 672, 793, 574, 30, 793, 574, 824, 580, 30, 824, 580, 919, 670, 30, 919, 670, 867, 616, 30, 867, 616, 977, 642, 30,
  },
  poissonnerie = {
    311, 522, 387, 507, 30, 387, 507, 563, 416, 30, 563, 416, 304, 577, 30, 304, 577, 419, 490, 30, 419, 490, 589, 417, 30, 589, 417, 302, 565, 30, 302, 565, 593, 403, 30, 593, 403, 271, 574, 30, 271, 574, 277, 596, 30, 277, 596, 370, 574, 30,
    370, 574, 320, 583, 30, 320, 583, 315, 616, 30, 315, 616, 339, 624, 30, 339, 624, 289, 591, 30, 289, 591, 344, 631, 30, 344, 631, 292, 619, 30, 292, 619, 366, 655, 30, 366, 655, 291, 623, 30, 291, 623, 346, 660, 30, 346, 660, 308, 612, 30,
    308, 612, 352, 611, 30, 352, 611, 393, 638, 30, 393, 638, 331, 578, 30, 331, 578, 390, 661, 30, 390, 661, 347, 600, 30, 503, 434, 651, 371, 30, 651, 371, 589, 400, 30, 589, 400, 742, 418, 30, 742, 418, 680, 388, 30, 680, 388, 763, 433, 30,
    763, 433, 670, 377, 30, 670, 377, 775, 432, 30, 871, 611, 761, 687, 30, 761, 687, 915, 608, 30, 915, 608, 809, 670, 30, 809, 670, 912, 641, 30, 912, 641, 838, 685, 30, 838, 685, 915, 683, 30, 915, 683, 937, 665, 30, 937, 665, 908, 659, 30,
    908, 659, 869, 659, 30, 869, 659, 867, 677, 30, 867, 677, 927, 685, 30, 927, 685, 898, 655, 30, 898, 655, 959, 688, 30, 959, 688, 905, 637, 30, 905, 637, 988, 680, 30, 988, 680, 917, 627, 30, 740, 418, 871, 501, 30, 871, 501, 840, 447, 30,
    840, 447, 913, 567, 30, 913, 567, 871, 474, 30, 871, 474, 901, 616, 30, 901, 616, 905, 532, 30, 905, 532, 903, 600, 30, 903, 600, 883, 614, 30, 883, 614, 870, 513, 30, 870, 513, 908, 494, 30, 908, 494, 922, 516, 30, 922, 516, 915, 596, 30,
    915, 596, 879, 609, 30, 879, 609, 867, 522, 30, 867, 522, 924, 538, 30, 924, 538, 814, 441, 30, 814, 441, 882, 469, 30, 882, 469, 854, 448, 30,
  },
}
-- dessus de meubles que les blocs de Myah ne ferment pas entierement :
-- interdits aux habitants seulement, Myah garde ses acces
NM.inRed = {
  boat = { { { 790, 530 }, { 890, 530 }, { 890, 630 }, { 790, 630 } },
           { { 230, 380 }, { 440, 380 }, { 440, 580 }, { 230, 580 } } },
  cabin = { { { 640, 300 }, { 900, 300 }, { 900, 440 }, { 640, 440 } } },
  obs = { { { 130, 600 }, { 255, 600 }, { 255, 830 }, { 130, 830 } } },
  poissonnerie = { { { 120, 450 }, { 300, 450 }, { 300, 610 }, { 120, 610 } } },
  hall = { { { 460, 560 }, { 720, 560 }, { 720, 660 }, { 460, 660 } } },
}
-- acces a ne jamais gener dedans : sortie, entree, echelle, interaction,
-- comptoir, etal, coffre, longue-vue (x, y, rayon)
NM.inAccess = {
  care = { { 712, 955, 50 }, { 620, 840, 38 } },
  hall = { { 712, 925, 50 }, { 610, 860, 35 } },
  museum = { { 400, 945, 50 }, { 397, 594, 45 }, { 384, 720, 40 } },
  boat = { { 470, 748, 45 }, { 800, 492, 45 } },
  cabin = { { 678, 598, 40 }, { 560, 520, 32 }, { 505, 548, 30 } },
  obs = { { 450, 1000, 40 }, { 300, 760, 35 }, { 560, 740, 50 } },
  ukai = { { 860, 745, 45 }, { 860, 700, 30 }, { 722, 592, 40 }, { 600, 720, 35 }, { 900, 660, 30 }, { 1050, 685, 30 } },
  ukai_up = { { 722, 292, 40 } },
  epicerie = { { 880, 760, 50 }, { 640, 620, 38 } },
  poissonnerie = { { 880, 445, 45 }, { 880, 515, 38 }, { 620, 640, 38 } },
}
-- points de promenade dans les traces, loin des acces, par zone reliee
-- (musee ouest/est, epicerie derriere/devant le comptoir, poissonnerie
-- ouest/est et Ukaï ouest/est sont separes par les meubles : chacun
-- reste dans sa zone, sans traverser)
NM.inWP = {
  care = { { 300, 860 }, { 420, 820 }, { 560, 900 }, { 700, 860 }, { 430, 680 } },
  hall = { { 300, 760 }, { 380, 800 }, { 500, 860 }, { 640, 900 }, { 740, 850 }, { 720, 760 } },
  museum_w = { { 240, 700 }, { 260, 780 } },
  museum_e = { { 540, 700 }, { 560, 780 }, { 500, 760 } },
  boat = { { 420, 600 }, { 520, 560 }, { 620, 600 }, { 760, 520 }, { 480, 680 }, { 660, 500 } },
  cabin = { { 620, 500 }, { 700, 650 }, { 550, 565 } },
  obs = { { 292, 862 }, { 360, 760 }, { 360, 680 }, { 420, 920 }, { 600, 950 }, { 720, 930 } },
  ukai_w = { { 350, 680 }, { 420, 720 }, { 520, 730 } },
  ukai_e = { { 960, 710 }, { 1000, 710 }, { 985, 685 } },
  ukai_up = { { 620, 285 }, { 680, 285 }, { 780, 300 }, { 800, 285 }, { 660, 260 } },
  epicerie_b = { { 430, 560 }, { 520, 520 }, { 610, 480 } },
  epicerie_p = { { 800, 650 }, { 700, 700 }, { 820, 560 } },
  poissonnerie_w = { { 340, 560 }, { 380, 620 } },
  poissonnerie_e = { { 925, 672 }, { 760, 660 }, { 865, 600 }, { 840, 540 } },
}
function NM.wpSetFor(o)   -- zone de promenade selon l'habitant et le lieu
  local k, h = o.d.k, o.house
  if h == "home" then return "home", nil end
  if h == "museum" then return (k == "frere" or k == "maman") and "museum_e" or "museum_w", nil end
  if h == "epicerie" then return k == "kykah" and "epicerie_b" or "epicerie_p", nil end
  if h == "poissonnerie" then return k == "maman" and "poissonnerie_w" or "poissonnerie_e", nil end
  if h == "ukai" then
    if o.up then return "ukai_up", true end
    return (k == "romi") and "ukai_e" or "ukai_w", nil
  end
  return h, o.up
end
function NM.inOk(h, up, x, y, route)
  if h.id == "home" then return NM.mamanOk(x, y, route) end
  local segs = NM.inSegs[h.id]
  if not segs then return false end
  if not NM.inBuckets then NM.inBuckets = {} end
  if not NM.inBuckets[h.id] then
    local b = {}
    for i = 1, #segs, 5 do
      local x0, y0, x1, y1, r = segs[i], segs[i + 1], segs[i + 2], segs[i + 3], segs[i + 4] + 3
      for bx = math.floor((math.min(x0, x1) - r) / 64), math.floor((math.max(x0, x1) + r) / 64) do
        for by = math.floor((math.min(y0, y1) - r) / 64), math.floor((math.max(y0, y1) + r) / 64) do
          local key = bx + by * 100
          b[key] = b[key] or {}; b[key][#b[key] + 1] = i
        end
      end
    end
    NM.inBuckets[h.id] = b
  end
  local bucket = NM.inBuckets[h.id][math.floor(x / 64) + math.floor(y / 64) * 100]
  if not bucket then return false end
  local near = false
  for _, i in ipairs(bucket) do
    local x0, y0, x1, y1, r = segs[i], segs[i + 1], segs[i + 2], segs[i + 3], segs[i + 4] + 3
    local dx, dy = x1 - x0, y1 - y0
    local l2 = dx * dx + dy * dy
    local t = l2 > 0 and math.max(0, math.min(1, ((x - x0) * dx + (y - y0) * dy) / l2)) or 0
    if dist(x, y, x0 + t * dx, y0 + t * dy) <= r then near = true; break end
  end
  if not near then return false end
  -- sol et meubles comme Myah (boites englobantes pour aller vite)
  local I = D2.inside[h.id] or {}
  local P = (up and I.f1) or h.floor
  if not P or not insidePoly(P, x, y) then return false end
  local bkey = h.id .. (up and "1" or "0")
  if not NM.inBlockBox then NM.inBlockBox = {} end
  if not NM.inBlockBox[bkey] then
    local boxes = {}
    local bl = up and (I.blocks1 or {}) or (I.blocks or {})
    for _, b in ipairs(bl) do
      local x0, y0, x1, y1 = 1e9, 1e9, -1e9, -1e9
      for _, q in ipairs(b) do x0, y0 = math.min(x0, q[1]), math.min(y0, q[2]); x1, y1 = math.max(x1, q[1]), math.max(y1, q[2]) end
      boxes[#boxes + 1] = { b, x0, y0, x1, y1 }
    end
    if not up and I.walls then
      for _, b in ipairs(I.walls) do
        local x0, y0, x1, y1 = 1e9, 1e9, -1e9, -1e9
        for _, q in ipairs(b) do x0, y0 = math.min(x0, q[1]), math.min(y0, q[2]); x1, y1 = math.max(x1, q[1]), math.max(y1, q[2]) end
        boxes[#boxes + 1] = { b, x0, y0, x1, y1 }
      end
    end
    NM.inBlockBox[bkey] = boxes
  end
  for _, b in ipairs(NM.inBlockBox[bkey]) do
    if x >= b[2] and x <= b[4] and y >= b[3] and y <= b[5] and insidePoly(b[1], x, y) then return false end
  end
  for _, b in ipairs(NM.inRed[h.id] or {}) do if insidePoly(b, x, y) then return false end end
  if route then
    for _, a in ipairs(NM.inAccess[h.id .. (up and "_up" or "")] or NM.inAccess[h.id] or {}) do
      if dist(x, y, a[1], a[2]) < a[3] then return false end
    end
  end
  return true
end
function NM.routeIn(h, up, x0, y0, x1, y1)   -- trajet dans les traces (grille 6 px, A*)
  if not NM.inOk(h, up, x1, y1, true) then return nil end
  local step = 6
  local safeMemo = {}
  local function safe(x, y)
    local mk = math.floor(x) * 10000 + math.floor(y)
    if safeMemo[mk] ~= nil then return safeMemo[mk] end
    local r = NM.inOk(h, up, x, y, true) and NM.inOk(h, up, x - 6, y)
      and NM.inOk(h, up, x + 6, y) and NM.inOk(h, up, x, y - 6) and NM.inOk(h, up, x, y + 6)
    safeMemo[mk] = r; return r
  end
  local function key(gx, gy) return gy * 1000 + gx end
  local ax, ay = math.floor(x0 / step), math.floor(y0 / step)
  local bx, by = math.floor(x1 / step), math.floor(y1 / step)
  local from, cost = {}, {}
  local heap = { { math.abs(bx - ax) + math.abs(by - ay), ax, ay } }
  from[key(ax, ay)] = false; cost[key(ax, ay)] = 0
  local function hpush(f, gx, gy)
    heap[#heap + 1] = { f, gx, gy }; local j = #heap
    while j > 1 do local par = math.floor(j / 2); if heap[par][1] <= heap[j][1] then break end; heap[par], heap[j] = heap[j], heap[par]; j = par end
  end
  local function hpop()
    local top = heap[1]; heap[1] = heap[#heap]; heap[#heap] = nil; local j = 1
    while true do
      local l, r, m = j * 2, j * 2 + 1, j
      if heap[l] and heap[l][1] < heap[m][1] then m = l end
      if heap[r] and heap[r][1] < heap[m][1] then m = r end
      if m == j then break end; heap[m], heap[j] = heap[j], heap[m]; j = m
    end
    return top
  end
  while #heap > 0 do
    NM.breathe(); local top = hpop(); local c = { top[2], top[3] }
    if c[1] == bx and c[2] == by then break end
    local c0 = cost[key(c[1], c[2])] or 1e9
    for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }, { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } }) do
      local gx, gy = c[1] + d[1], c[2] + d[2]
      local X, Y = gx * step + step / 2, gy * step + step / 2
      local nc = c0 + ((d[1] ~= 0 and d[2] ~= 0) and 1.414 or 1)
      if nc < (cost[key(gx, gy)] or 1e9) and ((gx == bx and gy == by) or safe(X, Y)) then
        local segOk = true
        for t = 1, 7 do
          if not NM.inOk(h, up, c[1] * step + step / 2 + d[1] * step * t / 8, c[2] * step + step / 2 + d[2] * step * t / 8) then segOk = false; break end
        end
        if segOk and (d[1] == 0 or d[2] == 0 or (NM.inOk(h, up, (c[1] + d[1]) * step + step / 2, c[2] * step + step / 2)
          and NM.inOk(h, up, c[1] * step + step / 2, (c[2] + d[2]) * step + step / 2))) then
          from[key(gx, gy)] = c; cost[key(gx, gy)] = nc
          hpush(nc + math.abs(bx - gx) + math.abs(by - gy), gx, gy)
        end
      end
    end
  end
  if not from[key(bx, by)] then return nil end
  local pts, c = {}, { bx, by }
  while c do pts[#pts + 1] = { c[1] * step + step / 2, c[2] * step + step / 2 }; c = from[key(c[1], c[2])] end
  local out = { { x0, y0 } }
  for j = #pts, 1, -1 do out[#out + 1] = pts[j] end
  out[#out + 1] = { x1, y1 }
  local sm, i = { out[1] }, 1
  while i < #out do
    local j = #out
    while j > i + 1 and dist(out[i][1], out[i][2], out[j][1], out[j][2]) > 220 do j = j - 1 end
    while j > i + 1 do
      NM.breathe(); local a, b = out[i], out[j]
      local d = dist(a[1], a[2], b[1], b[2]); local n = math.max(1, math.ceil(d / 0.75)); local ok = true
      for t = 1, n - 1 do
        local X, Y = a[1] + (b[1] - a[1]) * t / n, a[2] + (b[2] - a[2]) * t / n
        if not NM.inOk(h, up, X, Y, true) then ok = false; break end
        if t % 8 == 0 and t * 0.75 > 8 and (n - t) * 0.75 > 8 and not safe(X, Y) then ok = false; break end
      end
      if ok then break end
      j = j - 1
    end
    sm[#sm + 1] = out[j]; i = j
  end
  return sm
end
function NM.updateInsideNpc(o, dt)
  local h = houseById(o.house)
  if not h then return end
  local setName, up = NM.wpSetFor(o)
  local wps = setName == "home" and o.wp or NM.inWP[setName]
  if not wps then return end
  if o.inSet ~= setName then o.inSet, o.route, o.wi, o.wait = setName, nil, nil, math.min(o.wait or 2, 2) end
  if o.clearIn and not o.route then o.clearIn = nil end
  local function okAt(x, y, route) return NM.inOk(h, up, x, y, route) end
  if not okAt(o.x, o.y) then
    -- filet de securite : retour a pied vers le point le plus proche
    local bp, bd = wps[1], 1e9
    for i, pt in ipairs(wps) do local d = dist(o.x, o.y, pt[1], pt[2]); if d < bd then bp, bd, o.wi = pt, d, i end end
    local dx, dy = bp[1] - o.x, bp[2] - o.y
    local st = math.min(bd, 24 * dt)
    if bd > 0.01 then NM.npcFace(o, dx, dy); o.x, o.y = o.x + dx / bd * st, o.y + dy / bd * st end
    o.route, o.moving, o.wait = nil, true, 2
    return
  end
  local access = h.id == "home" and NM.mamanAccess or (NM.inAccess[h.id .. (up and "_up" or "")] or NM.inAccess[h.id] or {})
  -- regle absolue : Myah approche d'un acces (porte, interaction, echelle,
  -- comptoir, etal, coffre, longue-vue, cuisiniere...) et l'habitant est
  -- pres : il s'ecarte gentiment vers un point loin de cet acces
  if place and place.id == h.id and not o.clearIn then
    for _, a in ipairs(access) do
      local ar = a[3] or 40
      if dist(player.x, player.y, a[1], a[2]) < 110 * (h.K / 3.5) and dist(o.x, o.y, a[1], a[2]) < ar + 80 then
        local best, bi, bd = nil, nil, 1e9
        local far, fi, fd = nil, nil, dist(o.x, o.y, a[1], a[2]) + 20
        for i, pt in ipairs(wps) do
          local da = dist(pt[1], pt[2], a[1], a[2])
          if da > ar + 110 and dist(o.x, o.y, pt[1], pt[2]) < bd then
            local route = NM.routeIn(h, up, o.x, o.y, pt[1], pt[2])
            if route then best, bi, bd = route, i, dist(o.x, o.y, pt[1], pt[2]) end
          elseif da > fd then   -- petite zone (salle de bain Ukaï) : le plus loin possible
            local route = NM.routeIn(h, up, o.x, o.y, pt[1], pt[2])
            if route then far, fi, fd = route, i, da end
          end
        end
        if not best then best, bi = far, fi end
        if best then o.route, o.ri, o.wi, o.clearIn = best, 1, bi, true end
        break
      end
    end
  end
  if place and place.id == h.id and not o.route and dist(o.x, o.y, player.x, player.y) < 20 * h.K then
    o.moving, o.row = false, 0; return   -- Myah est la : il s'arrete, parlable
  end
  if o.route then
    local kid = o.d.k == "lila" or o.d.k == "romi" or o.d.k == "frere"
    local budget = (kid and 7 or 6) * NM.PAS * h.K * dt
    o.moving = false
    while budget > 0 and o.route do
      local q = o.route[o.ri or 1]
      if not q then o.route = nil; o.clearIn = nil; o.moving, o.row = false, 0; o.wait = 10 + math.random() * 10; break end
      local dx, dy = q[1] - o.x, q[2] - o.y
      local d = math.sqrt(dx * dx + dy * dy)
      if d < 0.01 then o.ri = (o.ri or 1) + 1
      else
        local st = math.min(d, budget)
        local nx, ny = o.x + dx / d * st, o.y + dy / d * st
        if not okAt(nx, ny) then o.route = nil; o.clearIn = nil; o.moving, o.row = false, 0; o.wait = 2; break end
        local blocked = false
        for _, q2 in ipairs(npcs) do
          if q2 ~= o and q2.house == o.house and q2.up == o.up and dist(nx, ny, q2.x, q2.y) < 20 then blocked = true; break end
        end
        if blocked then
          o.moving, o.row = false, 0; o.blkT = (o.blkT or 0) + dt
          if o.blkT > 2 then o.route, o.clearIn, o.blkT, o.wait = nil, nil, 0, 3 + math.random() * 5 end
          break
        end
        o.blkT = 0
        NM.npcFace(o, nx - o.x, ny - o.y); o.x, o.y = nx, ny
        o.moving = true; o.walkT = o.walkT + st / 28
        budget = budget - st
        if st >= d then o.ri = (o.ri or 1) + 1 end
      end
      if o.route and (o.ri or 1) > #o.route then o.route = nil; o.clearIn = nil; o.moving, o.row = false, 0; o.wait = 10 + math.random() * 10 end
    end
  else
    o.moving, o.row = false, 0; o.wait = (o.wait or 2) - dt
    if o.wait <= 0 then
      NM.inRoutes = NM.inRoutes or {}
      local cand = {}
      for i in ipairs(wps) do if i ~= o.wi then cand[#cand + 1] = i end end
      for i = #cand, 2, -1 do local j = math.random(i); cand[i], cand[j] = cand[j], cand[i] end
      local done = false
      for _, i in ipairs(cand) do
        local pt = wps[i]
        local occupied = false
        if place and place.id == h.id then   -- Myah pres d'un acces : on ne revient pas le gener
          for _, a in ipairs(access) do
            if dist(player.x, player.y, a[1], a[2]) < 110 * (h.K / 3.5) and dist(pt[1], pt[2], a[1], a[2]) < (a[3] or 40) + 45 then occupied = true; break end
          end
        end
        for _, q2 in ipairs(npcs) do
          if q2 ~= o and q2.house == o.house and dist(pt[1], pt[2], q2.x, q2.y) < 35 then occupied = true; break end
        end
        if not occupied and okAt(pt[1], pt[2], true) then
          local atWp = o.wi and wps[o.wi] and dist(o.x, o.y, wps[o.wi][1], wps[o.wi][2]) < 3
          local key = atWp and (setName .. ":" .. o.wi .. "-" .. i) or nil
          local route = key and NM.inRoutes[key] or NM.routeIn(h, up, o.x, o.y, pt[1], pt[2])
          if key and route then NM.inRoutes[key] = route end
          if route then o.route, o.ri, o.wi, done = route, 1, i, true; break end
        end
      end
      if not done then o.wait = 2 end
    end
  end
end
function NM.updateInsideAll(dt)   -- habitants dedans, dans leurs traces
  if DATA.party then return end
  for _, o in ipairs(npcs) do
    local k = o.d.k
    if o.house and not o.abed and not (k == "maman" and o.house == "home") and k ~= "kito" and k ~= "juliana" and k ~= "maima" then
      if o.house == "home" and not o.wp then
        o.wp = { { 300, 675 }, { 255, 690 }, { 420, 740 }, { 600, 582 }, { 850, 695 }, { 930, 710 } }
      end
      NM.think(o, NM.updateInsideNpc, dt)
    end
  end
end

-- Le soir, quand le soleil commence a se coucher, les habitants rentrent chez eux,
-- comme sur la version web : Kykah et Poggi a la maison Ukai avec les enfants,
-- Kahn et Nijan a la maison, Zyno dans sa cale, Yurii a l'observatoire.
-- Journee de jeu douce : coucher de soleil apres environ 7 minutes de promenade.
DATA.clock = 0
DATA.eveHome = { kykah = { "ukai", 520, 730 }, poggi = { "ukai", 350, 680 }, lila = { "ukai", 780, 300, true },
  romi = { "ukai", 1000, 710 }, kito = { "ukai", 545, 463 }, kahn = { "home", 850, 695 },
  frere = { "home", 255, 690 }, pecheur = { "cabin", 550, 565 }, gardien = { "obs", 292, 862 },
  maman = { "home", 300, 640 } }   -- places du soir dans les traces (Kito reste dans son lit)
function NM.evening() return DATA.clock >= 420 end
-- L'heure et le jour, comme sur le web : le jour va de 07:00 a 19:00, la nuit de 19:00 a 07:00.
DATA.JOURS = { "Lundi", "Mardi", "Mercredi", "Jeudi", "Vendredi", "Samedi", "Dimanche" }
function DATA.heure() local c = DATA.clock or 0; return c < 420 and 7 + c / 35 or (19 + (c - 420) / 380 * 12) % 24 end
function DATA.heureTxt() local m = math.floor(DATA.heure() * 60 + 0.001) % 1440; return string.format("%02d:%02d", math.floor(m / 60), m % 60) end
function DATA.jourTxt() local h = DATA.heure(); return DATA.JOURS[((S and S.telDay or 0) + (h < 7 and 1 or 0)) % 7 + 1] end   -- apres minuit, c'est deja le lendemain
require("dodo")({ DATA = DATA, img = img, npcs = function() return npcs end, place = function() return place end, player = function() return player end, fonts = function() return fonts end, dire = function(t) say(t, 4) end })
require("hibou")(DATA, love, { player = function() return player end, place = function() return place end, evening = NM.evening, openDialog = openDialog, startDeco = function() WAVE.startDeco() end })
-- Visites occasionnelles du jour (demandes de Bebelita) : Lila chez sa
-- maman a l'epicerie, Nijan et son papa Kahn sur le ponton du bateau,
-- Miraai toujours a la maison avec Kito, Zyno parfois sur le pont, plus
-- les visites enfants du web (musee, observatoire, soin, comptoir, Ukaï).
-- 6 moments dans la journee douce ; le soir, tout le monde rentre (eveHome).
-- Dedans, chacun se promene dans les traces du lieu (NM.inWP) ; dehors,
-- dans les couloirs traces de l'ile. Jamais de volatilisation sous les
-- yeux de Myah : si elle est dans le lieu de depart ou d'arrivee, la
-- visite attend ; entre dehors et dedans, on passe par la porte a pied.
DATA.visitPat = {
  lila = { { "epicerie", 800, 650 }, { "museum", 240, 700 }, { "obs", 420, 920 }, nil, { "hall", 300, 760 }, nil },   -- midi dehors : elle cueille
  romi = { { "museum", 260, 780 }, nil, { "care", 560, 900 }, { "hall", 740, 850 }, nil, { "museum", 260, 780 } },
  frere = { nil, { "obs", 600, 950 }, { "ponton", 205, 405 }, { "museum", 540, 700 }, { "care", 700, 860 }, { "ponton", 205, 405 } },
  maman = { { "home", 300, 675 }, { "home", 300, 675 }, { "home", 300, 675 }, { "home", 300, 675 }, { "home", 300, 675 }, { "home", 300, 675 } },   -- Bebelita 2026-12-28 : maman reste a la maison, jamais Kito tout seul
  kahn = { { "poissonnerie", 925, 672 }, { "poissonnerie", 925, 672 }, { "ponton", 226, 388 }, { "poissonnerie", 925, 672 }, { "poissonnerie", 925, 672 }, { "ponton", 226, 388 } },
  pecheur = { nil, nil, nil, { "boat", 620, 600 }, nil, nil },
}
DATA.kidPat = DATA.visitPat
DATA.npcList = function() return npcs end
require("anim")({ DATA = DATA, NM = NM, player = player, npcs = function() return npcs end, trees = function() return trees end, flowers = function() return flowers end, wants = function(d) return wantsBubble(d) end, water = DATA.isWater })
function DATA.dimancheSync(force)   -- partie reprise en cours de journee : Kito et Kykah sont au bon endroit, sans disparaitre sous les yeux de Myah
  for _, o in ipairs(npcs) do
    if DATA.DIM[o.d.k] then
      local q = DATA.placeDuJour(o.d.k)
      if o.house ~= q[1] and (force or not (place and (place.id == o.house or place.id == q[1]))) then
        o.house, o.x, o.y, o.hx, o.hy, o.up, o.route, o.eveRoute, o.pendingIn, o.inSet, o.moving, o.row, o.wait = q[1], q[2], q[3], q[2], q[3], nil, nil, nil, nil, nil, false, 0, 3
      end
    end
  end
end
function NM.visitRoutine()
  if scene == "dialog" then return end   -- jamais pendant une conversation
  local seg = math.min(6, math.floor(DATA.clock / 70) + 1)
  DATA.dimancheSync()
  for _, o in ipairs(npcs) do NM.think(o, NM.visitOne, seg) end
end
function NM.visitOne(o, seg)
  do
    local pat = DATA.visitPat[o.d.k]
    if pat then
      local dest = DATA.BR.seatDest(o, seg) or pat[seg]
      if dest and dest[1] == "epicerie" and DATA.dimanche() then dest = DATA.eveHome[o.d.k] end   -- dimanche : Lila est a la maison avec sa maman
      local want = dest and dest[1] or nil
      local cur = o.house or (o.ponton and "ponton") or nil
      if o.pendingIn then
        if not o.clearing and not o.route then   -- arrive a la porte : il entre
          local d = o.pendingIn; o.pendingIn = nil
          if not (place and place.id == d[1]) then
            o.house, o.x, o.y, o.up, o.ponton, o.route, o.moving, o.row = d[1], d[2], d[3], d[4], nil, nil, false, 0
            o.inSet, o.wait = nil, 3 + math.random() * 4
          end
        end
      elseif cur ~= want then
        local myahInCur = o.house and place and place.id == o.house
        local myahInDest = want and want ~= "ponton" and place and place.id == want
        if not myahInCur and not myahInDest and (o.house and want and want ~= "ponton" or NM.routeFree()) then
          if want and want ~= "ponton" and o.house then
            -- dedans -> dedans, Myah dans aucun des deux : changement discret
            o.house, o.x, o.y, o.up, o.route, o.moving, o.row = want, dest[2], dest[3], dest[4], nil, false, 0
            o.inSet, o.wait = nil, 3 + math.random() * 4
          elseif want and want ~= "ponton" then
            -- dehors -> dedans : a pied jusqu'a la porte, puis il entre
            local h = houseById(want == "cabin" and "boat" or want)
            local route = h and NM.routeFind(o.x, o.y, h.door[1], h.door[2], true)
            if route then o.route, o.ri, o.clearing, o.pendingIn, o.visitTransit = route, 1, true, dest, true
            else o.house, o.x, o.y, o.up, o.ponton, o.route, o.moving, o.row = want, dest[2], dest[3], dest[4], nil, nil, false, 0; o.inSet = nil end
          else
            -- dedans/dehors -> dehors (place de plage ou ponton), a pied
            local tx, ty = dest and dest[2] or o.hx, dest and dest[3] or o.hy
            if o.d.k == "kahn" and want == "ponton" then o.hx, o.hy = tx, ty end
            if o.house then
              local h = houseById(o.house)
              o.house, o.up, o.moving, o.row = nil, nil, false, 0
              if h and not h.sub then o.x, o.y = h.exit[1], h.exit[2] end
            end
            o.ponton = want == "ponton" or nil
            o.route, o.ri, o.clearing, o.visitTransit = NM.routeFind(o.x, o.y, tx, ty, true), 1, true, true
            if not o.route then o.x, o.y, o.clearing = tx, ty, false end
          end
        end
      end
    end
  end
end
NM.kidRoutine = NM.visitRoutine
function NM.eveUpdate(dt)
  DATA.telTick(dt); DATA.colisTick(dt); DATA.BR.sync(); DATA.FETE.tick(scene == "world" and toastT <= 0 and fade.dir == 0)
  DATA.KO.sort(place)
  if DATA.clock > 300 then DATA.preload("assets/map_coucher.jpg"); DATA.preload("assets/map_nuit.jpg") end
  if NM.evening() or DATA.clock > 400 then DATA.preload("assets/hibou_marche.png"); DATA.preload("assets/hibou_stand.png") end
  if scene ~= "world" and scene ~= "inside" then return end
  NM.thinkTick()
  if S and DATA.hrS ~= S then DATA.hrS = S; DATA.clock = tonumber(S.clock) or (DATA.party and DATA.clock) or 0; if not DATA.party and DATA.clock < 420 then DATA.dimancheSync(true) end end   -- une partie reprend a l'heure ou on l'a laissee
  local was = NM.evening()
  DATA.clock = DATA.clock + dt
  if DATA.feteOn and DATA.feteOn() and not DATA.party and DATA.balDay and DATA.balDay() >= 6 and NM.evening() then DATA.startBalFete() end   -- soir du 6e jour : fete du Cygne, Balade et Histoire apres la fin
  if NM.evening() and not was and not DATA.party then say("Le soleil se couche…\nLes habitants rentrent chez eux.", 4.5) end
  if (DATA.starPrompt or 0) > 0 then DATA.starPrompt = DATA.starPrompt - dt end
  if NM.evening() and scene == "world" and S and not S.scopeSeen and not DATA.starPrompt and not DATA.party then
    DATA.starPrompt = 8; say("Oh, une étoile filante ! Prends ta longue-vue !", 5)
  end
  if DATA.clock >= 800 then
    if DATA.party and DATA.party.balade then DATA.finishBalFete("dawn")   -- fete Balade jusqu'au lever du jour
    elseif DATA.party and DATA.finishParty then DATA.finishParty("dawn")   -- la fete dure jusqu'au lever du jour
    else NM.newDay(); say("Le soleil se lève…\nBon " .. DATA.jourTxt():lower() .. " sur l'île !", 4.5) end
    return
  end
  if DATA.party then return end   -- nuit de fete : personne ne rentre, table et habitants web restent sur la plage
  if not NM.evening() then DATA.DO.tick(); NM.kidRoutine(); return end
  DATA.DO.tick()
  for _, o in ipairs(npcs) do if not o.abed then NM.think(o, NM.eveOne, dt) end end
end
function DATA.adulteUkai() for _, o in ipairs(npcs) do if (o.d.k == "kykah" or o.d.k == "poggi") and o.house == "ukai" then return true end end return false end
function NM.eveOne(o, dt)
  do
    local dest = DATA.eveHome[o.d.k]
    if o.d.k == "kito" and o.house ~= "ukai" and not DATA.adulteUkai() then return end   -- Kito n'est jamais seul : il attend sa maman ou son papa
    if dest and o.house ~= dest[1] then
      if o.house then
        -- vendeur dans sa boutique : il part quand Myah n'est plus dedans
        if not (place and place.id == o.house) then o.house, o.x, o.y, o.up, o.ponton, o.pendingIn, o.route, o.moving = dest[1], dest[2], dest[3], dest[4], nil, nil, nil, false; o.inSet = nil end
      elseif o.eveRoute then
        o.route = o.eveRoute   -- followRoute suit o.route : on lui donne le trajet du soir
        if NM.followRoute(o, 7, dt) then o.house, o.x, o.y, o.up, o.ponton, o.pendingIn, o.eveRoute, o.route, o.moving = dest[1], dest[2], dest[3], dest[4], nil, nil, nil, nil, false; o.inSet = nil end
      elseif NM.routeFree() then
        local h = houseById(dest[1] == "cabin" and "boat" or dest[1])
        o.eveRoute = h and NM.routeFind(o.x, o.y, h.door[1], h.door[2], true); o.ri = 1   -- le soir, il rentre jusqu'a sa porte
        if not o.eveRoute then o.house, o.x, o.y, o.up, o.ponton, o.pendingIn, o.moving = dest[1], dest[2], dest[3], dest[4], nil, nil, false; o.inSet = nil end
      end
    end
  end
end
function NM.newDay()
  DATA.clock = 0; DATA.starPrompt = nil
  if S then S.telDay = (S.telDay or 0) + 1 end
  DATA.BR.newDay()
  if DATA.balFeteJustEnded then DATA.balFeteJustEnded = nil   -- lendemain de fete : jour 1 du cycle, deja pose
  elseif S and DATA.feteOn and DATA.feteOn() and DATA.balDay then
    local d = DATA.balDay()
    if d < 6 then S.balDay = d + 1 end   -- jour 6 couchee avant le soir : la fete attend demain soir, jamais manquee
  end
  if DATA.sideNewDay then DATA.sideNewDay() end
  if TOOLS[tool].k == "scope" then tool = 1 end   -- le jour, pas de longue-vue en main
  setupNpcs()
end
DATA.newDay = NM.newDay

-- ======================= mise à jour =======================
local autosave = 0
local function moveMyah(dt, canWalk, speed)
  if player.act or fishG or DATA.bathAct or DATA.lieAct or DATA.climb then player.moving = false; return end
  local dx, dy = moveInput()
  local len = math.sqrt(dx * dx + dy * dy)
  player.moving = len > 0.1
  if not player.moving then return end
  dx, dy = dx / math.max(1, len), dy / math.max(1, len)
  local run = down("b", "lshift")
  local sp = speed * (run and 1.7 or 1) * dt
  local nx, ny = player.x + dx * sp, player.y + dy * sp
  if canWalk(nx, ny) then player.x, player.y = nx, ny
  elseif math.abs(dx) > 0.3 and canWalk(nx, player.y) then player.x = nx
  elseif math.abs(dy) > 0.3 and canWalk(player.x, ny) then player.y = ny
  else   -- Bebelita 2026-12-28 : contre un bord, Myah glisse le long au lieu de rester accrochee
    local s1 = DATA.glisse or 1
    for i = 1, 8 do
      local a = (i % 2 == 1 and s1 or -s1) * math.ceil(i / 2) * 0.35
      local c, s = math.cos(a), math.sin(a); local ux, uy = dx * c - dy * s, dx * s + dy * c
      if canWalk(player.x + ux * sp, player.y + uy * sp) and canWalk(player.x + ux * sp * 3, player.y + uy * sp * 3) then
        player.x, player.y = player.x + ux * sp, player.y + uy * sp; DATA.glisse = a > 0 and 1 or -1; break
      end
    end
  end
  if math.abs(dx) > 0.35 and math.abs(dy) > 0.35 and dy > 0 then player.dir = dx > 0 and "dr" or "dl"
  elseif math.abs(dx) > math.abs(dy) then player.dir = dx > 0 and "right" or "left"
  else player.dir = dy > 0 and "down" or "up" end
  player.t = player.t + dt * (run and 1.7 or 1)
end
local function follow(dt, tx, ty, ww, wh, z)
  cam.lookX = cam.lookX + (axis("rightx") * 90 - cam.lookX) * math.min(1, dt * 6)
  cam.lookY = cam.lookY + (axis("righty") * 70 - cam.lookY) * math.min(1, dt * 6)
  local x = tx + cam.lookX / z - W / (2 * z)
  local y = ty - 20 + cam.lookY / z - H / (2 * z)
  if ww * z > W then x = math.max(0, math.min(ww - W / z, x)) else x = -(W / z - ww) / 2 end
  if wh * z > H then y = math.max(0, math.min(wh - H / z, y)) else y = -(H / z - wh) / 2 end
  cam.x = cam.x + (x - cam.x) * math.min(1, dt * 8); cam.y = cam.y + (y - cam.y) * math.min(1, dt * 8)
end

DATA.follow = follow
local function updateFight(dt)
  local F = fishG.F
  F.mt = F.mt - dt
  if F.mt <= 0 then
    if F.mode == "rest" then F.mode = "pull"; F.mt = 0.9 + math.random() * 0.7 else F.mode = "rest"; F.mt = 1.6 + math.random() * 1.1 end
  end
  local held = holdA()
  if held then F.T = F.T + (F.mode == "pull" and 0.8 or 0.15) * dt
  else F.T = F.T + ((F.mode == "pull" and 0.3 or 0.1) - F.T) * math.min(1, 2.2 * dt) end
  F.T = math.max(0, F.T)
  F.prog = F.prog + ((held and F.mode == "rest") and 0.28 or (held and 0.04 or -0.06)) * dt
  F.prog = math.max(0, math.min(1, F.prog))
  if fishG.kind == "fish" and fishG.fx then
    local tx, ty = fishG.bx + (player.x - fishG.bx) * F.prog * 0.55, fishG.by + (player.y - fishG.by) * F.prog * 0.55
    fishG.fx = fishG.fx + (tx - fishG.fx) * math.min(1, dt * 3)
    fishG.fy = fishG.fy + (ty - fishG.fy) * math.min(1, dt * 3)
  end
  if F.T >= 1 then F.T = 0.35; F.prog = math.max(0, F.prog - 0.12); F.mode = "rest"; F.mt = 1.6; say(fishG.kind == "fish" and "Aïe, la ligne a failli casser ! Lâche quand il tire." or "Il pince ! Lâche quand il s'agite.", 2.2) end
  if F.prog >= 1 then
    if fishG.kind == "fish" then
      fishG.phase = "caught"; fishG.t = 0; scene = backScene()
      fishG.got = math.random() < 0.06 and "perle" or "fish"
    else
      local c = fishG.target; c.on = false; c.regrow = 35; give("crab"); recordNature("crab", "crab"); DATA.got("crab")
      fishG = nil; scene = backScene(); startAct("pick", 0.7)
    end
  end
end

function love.update(dt)
  DATA.musicUpdate(dt)
  dt = math.min(dt, 0.05)
  if DATA.loadTick then DATA.loadTick() end
  TRIG.poll()
  WAVE.waveUpdate(dt)
  if toastT > 0 then toastT = toastT - dt end
  if DATA.pickups and DATA.pickups[1] and scene ~= "shop" and scene ~= "menu" and scene ~= "bag" and scene ~= "missions" and scene ~= "scope" and scene ~= "map" then
    DATA.pickups[1].t = DATA.pickups[1].t - dt
    if DATA.pickups[1].t <= 0 then table.remove(DATA.pickups, 1) end
  end
  if (DATA.toolT or 0) > 0 then DATA.toolT = DATA.toolT - dt end
  WAVE.gardenUpdate(dt)   -- la pousse continue, jour et nuit, comme le web
  if cookG then cookG.t = cookG.t + dt; DATA.cookTick(dt) end
  if fade.dir ~= 0 then
    fade.a = fade.a + fade.dir * dt / 0.35
    if fade.dir > 0 and fade.a >= 1 then fade.a = 1; if fade.fn then fade.fn() end; fade.fn = nil; fade.dir = -1
    elseif fade.dir < 0 and fade.a <= 0 then fade.a = 0; fade.dir = 0 end
  end
  if scene == "voyage" then DATA.kobUpdateVoyage(dt); return end
  if scene == "brico" then DATA.BR.update(dt); return end
  if scene == "jouet" then DATA.JO.update(dt); return end
  if scene == "world" and DATA.BR.newsT then DATA.BR.newsT = nil; say(DATA.BR.news.n .. (DATA.BR.news.m and " est installé" or " est installée") .. " " .. (DATA.BR.news.ou or "sur l'île") .. " !", 5) end
  if scene == "title" or scene == "name" or scene == "mode" then return end
  NM.eveUpdate(dt)
  DATA.chalTick(dt)   -- defis Lila/Romi/Kahn : compte et chrono comme le web
  DATA.BR.worldUpdate(dt)
  for _, t in ipairs(trees) do if t.fruits <= 0 and not DATA.BR.isCut(t) then t.regrow = t.regrow + dt; if t.regrow >= 30 then t.regrow = 0; t.fruits = 5 end end end -- web : arbre vide, repousse pleine apres 30 s
  for _, f in ipairs(flowers) do if not f.on then f.regrow = f.regrow - dt; if f.regrow <= 0 then f.on = true end end end
  for bi, b in ipairs(butterflies) do
    if bi > 4 then b.on = S and S.chal and S.chal.k == "butterfly" and not S.chal.done or false end
    b.t = b.t + dt
    if not b.on then b.regrow = b.regrow - dt; if b.regrow <= 0 then b.on = true end end
    b.x = b.hx + math.sin(b.t * 0.45) * 30 + math.sin(b.t * 1.7) * 6; b.y = b.hy - 14 + math.cos(b.t * 0.8) * 12
  end
  for _, a in ipairs(animals) do
    a.t = a.t + dt
    if (a.feedT or 0) > 0 then a.feedT = a.feedT - dt; a.moving, a.going = false, false end
    if not a.on then a.regrow = a.regrow - dt; if a.regrow <= 0 then a.on = true end end
    if a.id == "crabe" and a.on then   -- le crabe sort, se promene sur le sable, puis se cache (comme le web)
      local questCrab = S and ((S.quest and S.quest.toto == "active") or (S.chal and S.chal.k == "crab" and not S.chal.done))
      if a.flash then a.flash.t = a.flash.t - dt; if a.flash.t <= 0 then a.flash = nil end end
      if a.cyc == nil then a.cyc, a.hidden = 6 + math.random() * 10, true end
      -- Quete de Zyno : comme le defi web, il sort presque tout de suite et
      -- reste longtemps visible, pour que les 2 crabes soient faisables.
      if questCrab and a.hidden and not a.flash and not a.choice and a.cyc > 1.2 then a.cyc = 1.2 end
      if questCrab and not a.hidden and not a.catch and a.cyc < 6 then a.cyc = 25 end
      if a.catch then
        a.tx, a.ty, a.moving, a.going = a.x, a.y, false, false
        a.catch.t = a.catch.t + dt
        if a.hidden or dist(a.x, a.y, player.x, player.y) > 60 then a.catch = nil
        elseif a.catch.t > a.catch.T then
          a.catch, a.hidden, a.cyc = nil, true, questCrab and (8 + math.random() * 8) or (12 + math.random() * 8)
          say("Le crabe s'est échappé ! Il reviendra sur le sable.", 2.6)
        end
      end
      if a.choice then a.flash = { p = 4, t = 1 } end   -- content pendant le choix garder/relacher, le cycle attend
      if a.rel then   -- relache : il repart sur le sable, meme si Myah est tout pres
        a.rel.t = a.rel.t - dt
        local dx, dy = a.rel.x - a.x, a.rel.y - a.y
        local d = math.sqrt(dx * dx + dy * dy)
        if d > 1.5 then
          local sp = math.min(d, 14 * dt)
          if dx > 0.01 then a.face = 1 elseif dx < -0.01 then a.face = -1 end
          a.x, a.y = a.x + dx / d * sp, a.y + dy / d * sp; a.walkT = (a.walkT or 0) + dt
        end
        a.moving, a.going = false, false
        if a.rel.t <= 0 or d <= 1.5 then a.rel = nil; a.tx, a.ty, a.wait = a.x, a.y, 2 end
      end
      if not a.choice then a.cyc = a.cyc - dt end
      if a.cyc <= 0 and not a.catch and not a.choice then
        a.hidden = not a.hidden
        a.cyc = a.hidden and (questCrab and (8 + math.random() * 8) or (25 + math.random() * 35)) or (30 + math.random() * 40)
        if not a.hidden then
          local zone = ({ { 412, 436 }, { 524, 436 } })[math.random(2)]
          a.hx, a.hy = zone[1], zone[2]; a.x, a.y, a.tx, a.ty = zone[1], zone[2], zone[1], zone[2]
        end
      end
    end
    if a.id ~= "tortue" and a.on and not a.hidden and not a.catch and (a.feedT or 0) <= 0 and not (NM.evening() and (a.id == "chat" or a.id == "singe")) then   -- le soir, Sukah et Jukii dorment ; en mangeant, ils restent sur place
      if dist(a.x, a.y, player.x, player.y) < 26 and not place then a.moving = false
      elseif a.moving or a.going then
        local dx, dy = a.tx - a.x, a.ty - a.y
        local d = math.sqrt(dx * dx + dy * dy)
        if d < 1.5 then a.moving, a.going = false, false
        else
          local sp = (a.id == "crabe" and 14 or 12) * dt
          local nx, ny = a.x + dx / d * sp, a.y + dy / d * sp
          if walkable(nx, ny) then if dx > 0.01 then a.face = 1 elseif dx < -0.01 then a.face = -1 end; a.x, a.y = nx, ny; a.moving = true; a.walkT = (a.walkT or 0) + dt
          else a.moving, a.going = false, false end
        end
      else
        a.wait = a.wait - dt
        if a.wait <= 0 then
          local pet = a.id == "chat" or a.id == "singe"
          a.wait = pet and (2.5 + math.random() * 4) or (3 + math.random() * 6)
          if math.random() < (pet and 0.85 or 0.6) then
            for _ = 1, 10 do
              local tx, ty
              if a.id == "crabe" then tx, ty = a.hx + (math.random() - 0.5) * 32, a.hy + (math.random() - 0.5) * 8
              else tx, ty = a.hx + (math.random() - 0.5) * 60, a.hy + (math.random() - 0.5) * 36 end
              if walkable(tx, ty) and dist(a.x, a.y, tx, ty) > 10 and NM.pathOk(a.x, a.y, tx, ty) then a.tx, a.ty, a.going = tx, ty, true; break end
            end
          end
        end
      end
    end
  end
  for _, c in ipairs(crabs) do
    c.t = c.t + dt
    if not c.on then c.regrow = c.regrow - dt; if c.regrow <= 0 then c.on = true end end
    local nx = c.x + math.sin(c.t * 0.7) * 12 * dt
    if walkable(nx, c.y) then if nx > c.x + 0.01 then c.face = 1 elseif nx < c.x - 0.01 then c.face = -1 end; c.x = nx end
  end
  for _, c in ipairs(shells) do if not c.on then c.regrow = c.regrow - dt; if c.regrow <= 0 then c.on = true end end end
  for _, f in ipairs(fishes) do
    f.t = f.t + dt
    local nx, ny = f.hx + math.sin(f.t * 0.3) * 22, f.hy + math.sin(f.t * 0.21) * 5
    if isWater(nx, ny) then if nx > f.x + 0.01 then f.face = 1 elseif nx < f.x - 0.01 then f.face = -1 end; f.x, f.y = nx, ny end
  end
  autosave = autosave + dt
  if autosave > 30 and not DATA.climb and (scene == "world" or scene == "inside") then autosave = 0; saveGame() end

  if player.act then
    local a = player.act; local before = a.t
    a.t = a.t + dt
    if a.onHit and before < a.hitAt and a.t >= a.hitAt then a.onHit() end
    if player.act == a and a.t >= a.dur then player.act = nil end
  end
  if fishG and fishG.kind == "fish" and scene ~= "fight" then
    local g = fishG; g.t = g.t + dt
    if g.phase == "cast" and g.t > 0.7 then g.phase, g.t = "wait", 0
    elseif g.phase == "wait" then
      -- le poisson avance vers l'appât/nous, vite de loin, doucement près (web)
      local dx, dy = g.bx - g.fx, g.by - g.fy
      local d = math.sqrt(dx * dx + dy * dy)
      if d < 6 or g.t > 6 then g.phase, g.t = "bite", 0; tone(4)
      else
        local sp = math.min(isBalade() and 70 or 42, math.max(9, d * 2.4))
        g.fx, g.fy = g.fx + dx / d * sp * dt, g.fy + dy / d * sp * dt
      end
    elseif g.phase == "bite" and g.t > 3 then
      g.phase, g.t = "flee", 0; say("Trop tard ! Appuie sur A dès que tu vois le « ! »", 2)
    elseif g.phase == "flee" then
      local dx, dy = g.fx - g.bx, g.fy - g.by
      local d = math.max(1, math.sqrt(dx * dx + dy * dy))
      g.fx, g.fy = g.fx + dx / d * 55 * dt, g.fy + dy / d * 55 * dt
      if g.t > 1.4 then local w = nearWater(player.x, player.y); if w then startFishing(w); fishG.phase, fishG.t = "wait", 0 else fishG = nil end end
    elseif g.phase == "caught" and g.t > 1.8 then
      give(g.got); recordNature(g.got == "perle" and "tresor" or "fish", g.got == "perle" and "perle" or g.k); DATA.got(g.got); fishG = nil
    end
  end
  if fishG and fishG.phase == "fight" then updateFight(dt) end

  if DATA.lieAct then
    DATA.lieAct.t = DATA.lieAct.t + dt
    if DATA.lieAct.t > 3.4 then DATA.endLie() end   -- le temps de la voir dormir, puis le matin
  end
  if DATA.bathAct then
    DATA.bathAct.t = DATA.bathAct.t + dt
    if DATA.bathAct.t > 0.5 then local mx, my = moveInput(); if math.abs(mx) > 0.3 or math.abs(my) > 0.3 then DATA.endBath() end end
  end
  if (DATA.towelT or 0) > 0 then DATA.towelT = DATA.towelT - dt end
  if DATA.party then
    DATA.party.t = DATA.party.t + dt
    for i = #DATA.party.conf, 1, -1 do local c = DATA.party.conf[i]; c.t = c.t + dt
      c.x = c.x + (c.vx + math.sin((c.t + (c.ph or 0)) * 2.2) * 7) * dt; c.y = c.y + c.vy * dt
      c.vy = math.min(21, c.vy + 33 * dt); c.rot = (c.rot or 0) + (c.vr or 0) * dt   -- chute lente de paillette
      if c.t > (c.life or 3) then table.remove(DATA.party.conf, i) end end
    DATA.party.spawn = (DATA.party.spawn or 0.2) - dt   -- pluie douce continue pendant toute la fete
    while DATA.party.spawn <= 0 do
      if #DATA.party.conf < 190 then DATA.sparkles(5, true) end
      DATA.party.spawn = DATA.party.spawn + 0.38
    end
  end
  if scene == "world" and DATA.fly and DATA.fly.on then
    DATA.flyUpdate(dt)
  elseif scene == "world" then
    if S and not isBalade() and (S.plumes or 0) >= 5 and not S.endingSeen and not S.partyNight and not DATA.finaleArm and fade.dir == 0 then
      DATA.finaleArm = true; DATA.startFinale()
    end
    -- habitants dehors : balades, pauses et arrets comme la version web, jamais de marche sur place
    for _, o in ipairs(npcs) do if not o.house then NM.think(o, NM.updateOutdoorNpc, dt) end end
    NM.updateMaman(dt); NM.updateInsideAll(dt)
    moveMyah(dt, function(x, y) return walkable(x, y) and not blockedByNpc(x, y) and DATA.traceGate("out", x, y, DATA.traceAccessOut) end, 55)
    follow(dt, player.x, player.y, WORLD_W, WORLD_H, cam.zoom)
    if doorLock then local h = houseById(doorLock); if not h or dist(player.x, player.y, h.door[1], h.door[2]) > 26 then doorLock = nil end end
    for _, h in ipairs(DATA.houses) do
      -- zone d'entree resserree sur le seuil (ellipse au pied de la porte, comme
      -- le halo web door-4) : traverser le pont devant le poste de soin, un
      -- chemin ou la plage ne propose plus d'entrer (retour Bebelita)
      local hr = math.min(h.r or 11, 16)
      local hdx, hdy = (player.x - h.door[1]) / hr, (player.y - (h.door[2] - 3)) / (hr * 0.8)
      if h.floor and not h.sub and not (h.id == "boat" and DATA.zynoLa()) and h.id ~= doorLock and fade.dir == 0 and hdx * hdx + hdy * hdy < 1 then
        doorLock = h.id
        if DATA.party and h.id ~= "home" then
          say("Ce soir, tout le monde fait la fête sur la plage !", 4)
        elseif DATA.rangeTool("avant d'entrer.") then doorLock = nil   -- des qu'elle range, la porte se propose
        elseif DATA.DO.ferme(h.id) then say(DATA.DO.ferme(h.id), 4)
        elseif NM.evening() and (h.id == "epicerie" or h.id == "poissonnerie") or h.id == "epicerie" and DATA.dimanche() then
          say(h.id == "epicerie" and DATA.clock < 420 and "C'est dimanche : l'épicerie est fermée. Kykah est à la maison avec Kito !" or h.id == "epicerie" and "La boutique est fermée : Kykah est rentrée chez elle. Reviens demain, dès 07:00 !" or "La poissonnerie est fermée pour la nuit. Reviens demain, dès 07:00 !", 4)
        else askConfirm("Entrer dans " .. h.name .. " ?", function() enterHouse(h) end) end
        break
      end
    end
  elseif scene == "inside" and not place then scene = "world"
  elseif scene == "inside" then
    if place.id == "kobhak" then place.name = DATA.kobZoneName(player.x, player.y) end
    NM.updateMaman(dt); NM.updateInsideAll(dt); DATA.KO.update(dt); DATA.KO.climbUpdate(dt)
    local I = D2.inside[place.id] or {}
    local K = place.K
    do
      local P = (place.up and I.f1) or place.floor
      -- zones de marche comme la version web : sol, meubles (blocks/blocks1),
      -- murs de salle de bain (walls) qui s'ouvrent quand Myah s'approche
      local bl = place.up and (I.blocks1 or {}) or (I.blocks or {})
      if not place.up and I.walls then
        -- comme le web : bloquee seulement porte fermee. Elle s'ouvre quand
        -- Myah s'approche du passage, reste ouverte tant qu'elle est dedans
        -- (coin lavabo/toilettes compris) et 20 s apres la sortie.
        local trig = place.id == "home" and { 890, 603, 75 } or { 915, 600, 50 }
        local gate = place.id == "home" and { 735, 870, 548, 612 } or { 830, 975, 560, 650 }
        local nearP = dist(player.x, player.y, trig[1], trig[2]) < trig[3]
        local inGate = player.x > gate[1] and player.x < gate[2] and player.y > gate[3] and player.y < gate[4]
        local inBath, inCorner
        if place.id == "home" then
          local line = player.x <= 1094 and 557 + (player.x - 772) * 0.375 or 678 - (player.x - 1094) * 0.497
          inBath = player.x >= 782 and player.x < 1290 and player.y < line + 4
          inCorner = player.x > 1040 and player.x < 1290 and player.y > line - 90 and player.y < line + 90
        else
          inBath = (I.walls[1] and insidePoly(I.walls[1], player.x, player.y))
            or (player.x > 845 and player.x < 1290 and player.y > 380 and player.y < 640)
          inCorner = false
        end
        local want = nearP or inGate or inCorner or (DATA.sdbOn and inBath)
        local now = love.timer.getTime()
        if want then DATA.sdbOn, DATA.sdbOff = true, nil
        elseif DATA.sdbOn then
          if not DATA.sdbOff then DATA.sdbOff = now + 20 end
          if now >= DATA.sdbOff then DATA.sdbOn, DATA.sdbOff = false, nil end
        end
        if not DATA.sdbOn then
          local merged = {}
          for _, b in ipairs(bl) do merged[#merged + 1] = b end
          for _, b in ipairs(I.walls) do merged[#merged + 1] = b end
          bl = merged
        end
      end
      moveMyah(dt, function(x, y)
        if not insidePoly(P, x, y) then return false end
        local stuck = false   -- déjà dans un meuble (arrivée, sauvegarde) : on la laisse en sortir
        for _, b in ipairs(bl) do if insidePoly(b, player.x, player.y) then stuck = true end end
        if not stuck then for _, b in ipairs(bl) do if insidePoly(b, x, y) then return false end end end
        if not DATA.traceGate(place.id, x, y, function(X, Y) return DATA.traceAccessIn(place, place.up, X, Y) end) then return false end
        return not DATA.BR.blocks(x, y) and (place.up or not blockedByNpc(x, y, K))
      end, 55 * K)
      -- echelle : plus de montee animee (Bebelita 2026-12-17), halo au pied
      -- de l'echelle et A pour la transition directe, voir SPOTS/doSpot.
    end
    if not DATA.bathAct and not DATA.lieAct and not DATA.climb and fade.dir == 0 then
      DATA.rescueT = (DATA.rescueT or 0) + dt
      if DATA.rescueT > 1.5 then DATA.rescueT = 0; if not DATA.dansDouche(player.x, player.y - 37) and not DATA.dansDouche(player.x, player.y) then rescueInside(place, place.up) end end
    end
    local z = insideZoom(place)
    cam.zoom = z
    follow(dt, player.x, player.y, place.W, place.camBottom or place.H, z)
    local ex, ey = place.sexit[1], place.sexit[2]
    local ed = dist(player.x, player.y, ex, ey)
    if ed > 60 then exitLock = false end
    -- sortir seulement a la porte, en marchant vers elle : avancer dans la
    -- piece (meme en passant pres de la porte) ne propose jamais de sortir
    local idx, idy = moveInput()
    local il = math.sqrt(idx * idx + idy * idy)
    local toward = il > 0.3 and ed > 1 and ((ex - player.x) * idx + (ey - player.y) * idy) / (ed * il) > 0.25
    if not place.up and not exitLock and fade.dir == 0 and ed < 38 and toward then
      exitLock = true
      if place.id == "cabin" then askConfirm("Remonter sur le pont ?", function() DATA.leaveCabin() end)
      elseif place.id == "kobhak" then askConfirm("Rentrer à l'île du Cygne ?", function() DATA.kobStartVoyage("cygne") end)
      else askConfirm("Sortir de " .. place.name .. " ?", function() leaveHouse() end) end
    end
  elseif scene == "coloring" then WAVE.colUpdate(dt)
  elseif scene == "memory" then
    local g = memG
    if g.wait > 0 then
      g.wait = g.wait - dt
      if g.wait <= 0 then
        g.open = {}
        if g.pendingNext then
          g.pendingNext = false; g.streak = 0
          g.turn = g.turn % #g.players + 1
          if g.players[g.turn].robot then g.robotT = 0.9 end
        end
      end
    elseif g.mode == "play" and g.pairs < g.total and g.players[g.turn].robot then
      g.robotT = g.robotT - dt
      if g.robotT <= 0 then memRobotFlip(g); g.robotT = 0.85 end
    end
  elseif scene == "rythme" then
    local g = rytG
    g.litT = g.litT - dt
    if g.mode == "show" then
      g.t = g.t + dt
      local step = math.floor(g.t / 0.7) + 1
      if g.t >= 0 and step <= #g.seq and step ~= g.shown then g.shown = step; g.lit, g.litT = g.seq[step], 0.45; tone(g.seq[step]) end
      if g.t >= 0 and step > #g.seq then g.mode = "play"; g.i = 0; g.shown = nil end
    end
  elseif scene == "piano" then
    local g = pianoG
    if g.t < 0 then g.t = g.t + dt; if g.t >= 0 and g.src then g.src:play() end
    elseif g.src and g.src:isPlaying() then g.t = g.src:tell()
    else g.t = g.t + dt end
    for _, n in ipairs(g.notes) do
      if not n.hit and not n.miss and g.t - n.t > 0.25 then n.miss = true; g.combo = 0; g.fx[#g.fx + 1] = { l = n.l, a = 1, txt = "Raté" } end
      if n.hold and g.held[n.l] ~= n and g.t < n.t + n.d then n.hold = false end
      if n.hold and g.t >= n.t + n.d then n.hold = false; g.held[n.l] = nil; g.score = g.score + 50 end
      if n.hold then g.score = g.score + 1 end
    end
    for i = 1, 4 do g.flash[i] = math.max(0, g.flash[i] - dt) end
    for i = #g.fx, 1, -1 do g.fx[i].a = g.fx[i].a - dt * 1.4; if g.fx[i].a <= 0 then table.remove(g.fx, i) end end
    local last = g.notes[#g.notes]
    if not g.done and last and g.t > last.t + last.d + 2 then
      g.done = true; if g.src then g.src:stop() end
      local r = g.total > 0 and (g.score / (g.total * 100)) or 0
      g.stars = r > 0.85 and 3 or r > 0.6 and 2 or 1
      S.mini["piano_" .. g.song.f] = math.max(S.mini["piano_" .. g.song.f] or 0, g.stars)
      if g.stars == 3 and not S.mini["cadeau_" .. g.song.f] then S.mini["cadeau_" .. g.song.f] = true; give("flower", 3); give("shell", 2) end
      saveGame()
    end
  end
end

-- ======================= dessin =======================
-- Bloc affichage isolé (limite Lua : 200 variables locales dans le chunk principal).
do
local SHEET = { basket = "walkbask", net = "walknet", rod = "walkrod", axe = "walkaxe", hand = "walk" }
local quads = {}
local function frameOf()
  if DATA.climb and DATA.climb.t > DATA.climb.g then return DATA.KO.climbFrame() end
  local a = player.act
  if a then
    if a.kind == "net" then return "walknet", a.t < 0.3 and "ready" or a.t < 0.65 and "swing" or (a.got and "victory" or "idle") end
    if a.kind == "pick" then return "walkbask", a.t < 0.45 and "crouch" or "crouchidle" end
    if a.kind == "chop" then return DATA.BR.chopPose() end
    if a.kind == "chest" then return "walk", player.dir .. "1" end
  end
  if fishG and fishG.kind == "fish" then
    local g = fishG
    if g.phase == "cast" then return "walkrod", "cast" .. math.min(3, math.floor(g.t / 0.24) + 1) end
    if g.phase == "fight" then return "walkrod", "reel" .. (math.floor(love.timer.getTime() * 6) % 3 + 1) end
    if g.phase == "caught" then return "walkrod", "caught" .. math.min(3, math.floor(g.t / 0.25) + 1) end
    return "walkrod", "cast3"
  end
  local sh = SHEET[TOOLS[tool].k] or "walk"
  local d = player.dir; if sh == "walkaxe" then d = d == "dr" and "right" or d == "dl" and "left" or d end
  local nf = (names[sh] and names[sh].nf and names[sh].nf[d]) or 8
  if not player.moving then return sh, d .. "0" end
  return sh, d .. (math.floor(player.t * 11) % nf + 1)
end
local function drawMyahAt(x, y, s)
  if DATA.lieAct and place then   -- Myah endormie sur le lit, illustration web
    local a = DATA.lieAct
    local im = img("assets/myah/sleep2.png")
    if im then
      local bk = a.bunk
      local wdt = (bk and DATA.BUNKW or 195) * place.K / 3.5   -- meme taille de tete que debout
      local hgt = wdt * im:getHeight() / im:getWidth()
      local br = 1 + 0.012 * math.sin(a.t * 1.6)   -- respiration douce, comme le web
      love.graphics.setColor(1, 1, 1)
      if not bk then DATA.drawSleep(im, a.hx, a.hy, -0.42, -wdt / im:getWidth(), hgt * br / im:getHeight(), im:getWidth() * 0.16, im:getHeight() * 0.5)   -- la tete sur les oreillers, les pieds vers le bout du lit
      else DATA.drawSleep(im, a.hx + 14 * place.K / 3.5, a.hy - 18 * place.K / 3.5 + (bk and DATA.bunkModel() == 3 and -5 or 0), bk and 0.3 or 0.24, wdt / im:getWidth(), hgt * br / im:getHeight(), im:getWidth() * 0.16, im:getHeight() * 0.5) end
      if bk then DATA.bunkFront() end
      for i = 0, 2 do   -- petits Z qui montent, comme le web
        local u = (a.t * 0.32 + i / 3) % 1
        love.graphics.setFont(fonts.b); love.graphics.setColor(1, 1, 1, math.sin(u * math.pi) * 0.9)
        love.graphics.print("z", a.hx - 18 + u * 14 + i * 4, a.hy - 52 - u * 46, 0, 0.55 + i * 0.18, 0.55 + i * 0.18)
      end
      love.graphics.setColor(1, 1, 1)
      return
    end
  end
  if DATA.bathAct and place then   -- vraies poses web, aucun texte
    local a, K = DATA.bathAct, insideCharK(place)
    if a.kind ~= "sink" then love.graphics.setColor(0, 0, 0, 0.18); love.graphics.ellipse("fill", x, y + 16 * K / 3.5, 34 * K / 3.5, 8 * K / 3.5) end
    if a.kind == "shower" or a.kind == "bath" then
      local im = img("assets/myah/shower2.png")   -- Myah sous la douche, 6 images en aller-retour comme le web
      if im then
        local seq = { 0, 1, 2, 3, 4, 5, 4, 3, 2, 1 }
        local fr = seq[math.floor(a.t / 0.16) % 10 + 1]
        local key = "shower" .. fr
        if not quads[key] then quads[key] = love.graphics.newQuad(fr * 123, 0, 123, 162, im:getDimensions()) end
        local h = 138 * K / 3.5; local sc = h / 162   -- Bebelita : pose douche a la taille de Myah en jeu, pas plus grande
        love.graphics.setColor(1, 1, 1)
        love.graphics.draw(im, quads[key], x, y + 14 * K / 3.5, 0, sc, sc, 61.5, 162)
        return
      end
    elseif a.kind == "sink" and DATA.useSheet("assets/myah/lavabo.png") then   -- de profil sur son marchepied, elle se frotte les mains
      local im, u, n = DATA.useSheet("assets/myah/lavabo.png"), place.id == "home" and place.W / 1376 or 1, math.floor(a.t * 9) % 22
      local i = n < 12 and n or 22 - n; local key = "lav" .. i
      if not quads[key] then quads[key] = love.graphics.newQuad((i % 8) * 192, math.floor(i / 8) * 192, 192, 192, im:getDimensions()) end
      local fl, X, Y = place.id ~= "home", (place.id == "home" and 1088 or 908) * u, (place.id == "home" and 570 or 540) * u
      local x0 = X + (fl and 128 * s or -128 * s)
      love.graphics.setColor(1, 1, 1); local tb = DATA.useSheet("assets/myah/tabouret.png"); if tb then love.graphics.draw(tb, X - 128 * s, Y - 52 * s, 0, s / 2, s / 2) end
      DATA.drawLook(im, "lavabo", quads[key], i, "side", x0, Y - 212 * s, s * 4 / 3 * (fl and -1 or 1), s * 4 / 3)
      return
    elseif a.kind == "sinkOld" then
      local im = img("assets/myah/bath_wash.png")   -- pose web : Myah se lave les mains
      if im then
        local h = 132 * K / 3.5; local sc = h / im:getHeight()   -- lavabo : meme taille que Myah en jeu
        love.graphics.setColor(1, 1, 1)
        love.graphics.draw(im, x - 6 * K / 3.5, y + 22 * K / 3.5, 0, sc, sc, im:getWidth() / 2, im:getHeight())
        return
      end
    end
    -- toilettes : Myah assise de face, le nuage de pudeur est dessine apres elle
  end
  if (DATA.towelT or 0) > 0 and place and place.id == "home" then   -- apres la douche, en serviette, comme le web
    local nm = player.dir == "up" and "towel_back" or (player.dir == "left" or player.dir == "right") and "towel_backl" or "towel_front"
    local im = img("assets/myah/" .. nm .. ".png")
    if im then
      local h = 132 * insideCharK(place) / 3.5; local sc = h / im:getHeight()   -- serviette : meme taille que Myah en jeu
      love.graphics.setColor(0, 0, 0, 0.2); love.graphics.ellipse("fill", x, y + 14 * insideCharK(place) / 3.5, 34 * insideCharK(place) / 3.5, 8 * insideCharK(place) / 3.5)
      love.graphics.setColor(1, 1, 1)
      love.graphics.draw(im, x, y + 16 * insideCharK(place) / 3.5, 0, sc * (player.dir == "right" and -1 or 1), sc, im:getWidth() / 2, im:getHeight())
      return
    end
  end
  if TOOLS[tool].k == "scope" and not player.moving and not player.act and not fishG and (DATA.clock or 0) >= 420 then
    -- vraie pose longue-vue du web/mobile (assets/myah/scope.png), meme taille que Myah
    local im = img("assets/myah/scope.png")
    if im then
      local flip = player.dir == "left"
      love.graphics.setColor(0, 0, 0, 0.2); love.graphics.ellipse("fill", x, y, 44 * s, 12 * s)
      love.graphics.setColor(1, 1, 1)
      DATA.drawLook(im, "scope", nil, 0, "side", x + (flip and 128 * s or -128 * s), y - 212 * s, s * 4 / 3 * (flip and -1 or 1), s * 4 / 3)
      return
    end
  end
  local sh, n = frameOf()
  if sh ~= "walk" and sh ~= "lad" and names[sh] then
    local a = DATA.preload("assets/myah/" .. sh .. ".png"); local m = DATA.lookMask(sh)
    local b = not m or DATA.preload(m)
    if not (a and b) then sh = "walk"; n = (player.act and player.act.kind == "chop" and "right" or player.dir) .. (player.moving and (math.floor(player.t * 11) % 8 + 1) or "0") end
  end
  local WK = "assets/myah/walk.png"   -- sa planche sans outil revient en arriere-plan : l'outil d'avant reste a l'ecran un court instant, le jeu ne se fige pas
  if sh ~= "walk" then DATA.lastSh = sh
  elseif not IMG[WK] and DATA.lastSh and IMG["assets/myah/" .. DATA.lastSh .. ".png"] and frameIndex[DATA.lastSh] and frameIndex[DATA.lastSh][n] and not DATA.preload(WK) then sh = DATA.lastSh end
  local im = DATA.useSheet("assets/myah/" .. sh .. ".png"); if not im then sh = "walk"; im = DATA.useSheet("assets/myah/walk.png"); n = player.dir .. "1" end
  if not im then return end
  local fi = frameIndex[sh] or frameIndex.walk
  local i = fi[n] or fi[player.dir .. "1"] or fi["down1"] or fi["idle"] or 0
  local cols = (names[sh] and names[sh].cols) or 8
  local key = sh .. i
  if not quads[key] then quads[key] = love.graphics.newQuad((i % cols) * 192, math.floor(i / cols) * 192, 192, 192, im:getDimensions()) end
  local flip = (player.act or fishG) and player.dir == "left"
  love.graphics.setColor(0, 0, 0, 0.2); love.graphics.ellipse("fill", x, y, 44 * s, 12 * s)
  love.graphics.setColor(1, 1, 1); DATA.drawLook(im, sh, quads[key], i, n, x + (flip and 128 * s or -128 * s), y - 212 * s, s * 4 / 3 * (flip and -1 or 1), s * 4 / 3)
  if S and DATA.lookGlit() then DATA.glitterAround(x, y - 90 * s, 70 * s, 110 * s) end
end
DATA.drawMyahAt = drawMyahAt
local function bubble(x, y, r, txt, col)   -- rond jaune avec « ! » rouge bien centré
  if scene ~= "world" and scene ~= "inside" then return end -- jamais par-dessus un dialogue ou un ecran plein
  love.graphics.setColor(0.45, 0.3, 0.1, 0.5); love.graphics.circle("fill", x, y + r * 0.12, r)
  love.graphics.setColor(1, 0.86, 0.25); love.graphics.circle("fill", x, y, r)
  love.graphics.setColor(0.6, 0.38, 0.05); love.graphics.setLineWidth(math.max(0.5, r * 0.12)); love.graphics.circle("line", x, y, r); love.graphics.setLineWidth(1)
  local f = fonts.b; love.graphics.setFont(f); love.graphics.setColor(col or { 0.85, 0.12, 0.12 })
  local k = (r * 1.5) / f:getHeight()
  love.graphics.print(txt, x - f:getWidth(txt) * k / 2, y - f:getHeight() * k / 2, 0, k, k)
end
local npcQuads = {}
DATA.JUL_DY = 11   -- de combien Yulia s'avance sur son bureau
local NPC_WALK = require("npcwalk")   -- memes images et memes echelles que le web
for _, n in ipairs(DATA.npcs) do   -- faces du web : memes silhouettes que les profils
  local w = NPC_WALK[n.k]
  if w then for q, v in pairs(w.face) do n[q] = v end end
end
local NPC_ROW = { [0] = "d", [1] = "l", [2] = "r", [3] = "u" }
-- grandes planches : on rend la memoire de celles qui ne servent plus
DATA.sheetUse = {}
function DATA.useSheet(path, soft)
  local now = love.timer.getTime()
  if not DATA.sheetUse[path] then
    for p, at in pairs(DATA.sheetUse) do
      if now - at > 90 then if IMG[p] then IMG[p]:release() end; IMG[p] = nil; DATA.sheetUse[p] = nil end
    end
  end
  if soft and not DATA.preload(path) then return nil end
  local im = img(path)
  if im then DATA.sheetUse[path] = now end
  if path:match("myah/walk%l+") then   -- une seule planche d'outil a la fois en memoire
    for p, at in pairs(DATA.sheetUse) do
      if now - at > 4 and p:match("myah/walk%l+") then if IMG[p] then IMG[p]:release() end; IMG[p] = nil; DATA.sheetUse[p] = nil end
    end
  end
  return im
end
local function drawNpc(o, k)
  local n = o.d; k = k or 1
  if DATA.BR.hides(o) then   -- dessine avec son siege
    local hy = o.y - (n.feet - n.head) * n.sc * k - 6 * k + math.sin(love.timer.getTime() * 3) * k
    if wantsBubble(n) then local q = S.quest[n.id] == "active"; bubble(o.x, hy, 7 * k, q and (hasNeed(n.need or {}) and "v" or "?") or "!")
    else local sb, sc2 = DATA.sideBubble(n); if sb then bubble(o.x, hy, 7 * k, sb, sc2) end end
    return
  end
  if n.k == "juliana" and o.house == "museum" then   -- toujours assise à son bureau sur console, jamais debout dessus
    local sheet = img("assets/npc3/juliana_desk.png")   -- pose web : assise à son bureau
    if sheet then
      local fw, fh = sheet:getWidth() / 6, sheet:getHeight() / 5
      local fr = math.floor(love.timer.getTime() * 5) % 30   -- les 30 images du web, deux fois plus lentement : ecriture calme (boucle de 6 s)
      local fx, fy = fr % 6 * fw, math.floor(fr / 6) * fh
      local key = "juldesk" .. fr
      if not npcQuads[key] then npcQuads[key] = love.graphics.newQuad(fx, fy, fw, fh, sheet:getDimensions()) end
      local sc = 100 * (k / 3.2) / fh   -- pose web h=100 a l'ancienne echelle, suit la nouvelle echelle personnages du musee
      love.graphics.setColor(1, 1, 1); love.graphics.draw(sheet, npcQuads[key], o.x, o.y + DATA.JUL_DY, 0, sc, sc, fw / 2, fh)   -- avancee contre son bureau
      -- ses avant-bras, redessines apres le bureau : poses sur le plateau, comme le web
      local ah, aw = (DATA.JUL_DY + 4) / sc, fw * 0.225
      local ka = "julbras" .. fr
      if not npcQuads[ka] then npcQuads[ka] = love.graphics.newQuad(fx + fw / 2 - aw, fy + fh - ah, aw * 2, ah, sheet:getDimensions()) end
      DATA.julArms = function() love.graphics.setColor(1, 1, 1); love.graphics.draw(sheet, npcQuads[ka], o.x, o.y + DATA.JUL_DY, 0, sc, sc, aw, ah) end
      if wantsBubble(n) then bubble(o.x, o.y - 108 * (k / 3.2), 18 * (k / 3.2), S.quest[n.id] == "active" and "?" or "!")
      else local sb, sc2 = DATA.sideBubble(n); if sb then bubble(o.x, o.y - 108 * (k / 3.2), 18 * (k / 3.2), sb, sc2) end end
      return
    end
  end
  local s = n.sc * k * (n.k == "lila" and 1.18 or n.k == "gardien" and 0.91 or 1)  -- proportions web : NPC_K deja dans sc, facteurs d'age du web
  local hgt = (n.feet - n.head) * s
  love.graphics.setColor(0, 0, 0, 0.2); love.graphics.ellipse("fill", o.x, o.y, math.min(n.mw, 250) * s * 0.22, 3 * k)
  if n.k == "kito" and o.house == "home" then
    -- Poses canape eveillees seulement (s0 assis, s1 il applaudit) :
    -- la pose s2 somnolente aux yeux mi-clos revenait 10 s sur 30 et
    -- Bebelita trouvait ses yeux bizarres (2026-12-17). Kito reste
    -- exactement a sa place sur le canape, yeux ronds et propres.
    local m = ({ 0, 0, 1, 0, 0, 1 })[math.floor(love.timer.getTime() / 5) % 6 + 1]
    local im = img("assets/npc3/kito_s" .. m .. ".png")
    if im then
      local sc = hgt / im:getHeight()
      love.graphics.setColor(1, 1, 1)
      love.graphics.draw(im, o.x, o.y, 0, sc, sc, im:getWidth() / 2, im:getHeight())
      return
    end
  end
  local W3 = NPC_WALK[n.k]
  if not (scene == "dialog" and dist(o.x, o.y, player.x, player.y) < 70 * k) and DATA.AN.draw(o, k) then   -- geste en cours
  elseif not o.moving and n.k ~= "kito" and not (scene == "dialog" and dist(o.x, o.y, player.x, player.y) < 70 * k) then
    -- A l'arret de face, la vraie image web de chacun (comme Maïmaï) :
    -- les planches normalisees ecrasent le corps entre les ailes de face
    -- et le regonflent de profil, d'ou des poses bizarres et des sauts de
    -- taille a l'arret (retour Bebelita 2026-12-17). L'originale garde la
    -- silhouette et la hauteur exactes, pieds au sol.
    local im = img(n.src)
    if im then love.graphics.setColor(1, 1, 1); local sx = W3 and W3.w.face or 1; love.graphics.draw(im, o.x - n.cx * s * sx, o.y - n.feet * s, 0, s * sx, s) end
  elseif W3 then
    local row = o.row or 0
    if not o.moving then row = 0 end   -- a l'arret, de face
    if scene == "dialog" and dist(o.x, o.y, player.x, player.y) < 70 * k then
      row = (math.abs(player.x - o.x) > math.abs(player.y - o.y)) and (player.x > o.x and 2 or 1) or (player.y > o.y and 0 or 3)
    end
    local d = NPC_ROW[row]
    local sx = (o.moving or n.k == "kito") and W3.w[d] or row == 0 and W3.w.face or W3.w["s" .. d]   -- largeurs corrigees du web
    love.graphics.setColor(1, 1, 1)
    -- arrete de cote ou de dos : l'image de marche aux pieds joints (les anciens dessins avaient une plus grosse tete)
    local rd = d == "r" and "l" or d
    local rest = not o.moving and row ~= 0 and W3.rest and W3.rest[rd]
    if rest then sx = W3.w[d] end
    if o.moving or n.k == "kito" or rest then
      local fl = W3[rd]
      -- cadence du web : une foulee complete pour une distance fixe
      local cyc = (o.walkT or 0) / (o.house and 7 * k / 28 or 1)
      local i = o.moving and math.floor(cyc % 1 * #fl) + 1 or rest or 1
      local f = fl[i] or fl[1]
      local im = DATA.useSheet("assets/npc3/" .. n.k .. "_sheet.png", true)
      if not im then   -- sa planche arrive : une image fixe en attendant
        im = img(n.src); if im then local fx = W3.w.face or 1; love.graphics.draw(im, o.x, o.y, 0, s * fx, s, n.cx, n.feet) end; return
      end
      local key = n.k .. "w" .. (d == "r" and "l" or d) .. i
      if not npcQuads[key] then npcQuads[key] = love.graphics.newQuad(f[1], f[2], f[3], f[4], im:getDimensions()) end
      local sc = s / W3.f * (W3.hk and W3.hk[rd] or 1)   -- meme hauteur que de face
      love.graphics.draw(im, npcQuads[key], o.x, o.y, 0, sc * sx * (d == "r" and -1 or 1), sc, f[5], f[6])
    elseif row == 0 then
      local im = img(n.src)
      if im then love.graphics.draw(im, o.x, o.y, 0, s * sx, s, n.cx, n.feet) end
    else   -- arrete, tourne vers Myah pour lui parler : ailes repliees
      local im, m = img("assets/npc3/" .. n.k .. "_" .. d .. ".png"), W3.still[d]
      if im then love.graphics.draw(im, o.x, o.y, 0, s * m[3] * sx, s * m[3], m[1], m[2]) end
    end
  else
    local im = img(n.src); if not im then return end
    love.graphics.setColor(1, 1, 1); love.graphics.draw(im, o.x - n.cx * s, o.y - n.feet * s, 0, s, s)
  end
  if wantsBubble(n) then
    local hy = o.y - (n.feet - n.head) * s - 9 * k + math.sin(love.timer.getTime() * 3) * k
    local st = S.quest[n.id]
    local ready = st == "active" and hasNeed(n.need or {})
    bubble(o.x, hy, 7 * k, st == "active" and (ready and "v" or "?") or "!", ready and { .15, .55, .2 } or nil)
  else
    local sb, sc2 = DATA.sideBubble(n)
    if sb then bubble(o.x, o.y - (n.feet - n.head) * s - 9 * k + math.sin(love.timer.getTime() * 3) * k, 7 * k, sb, sc2) end
  end
end
local function sprite(name, x, y, k)
  local d = D2.sprites[name]; local im = img("assets/spr/" .. name .. ".png"); if not d or not im then return end
  k = k or 1
  local kx, ky = d[1] / im:getWidth() * k, d[2] / im:getHeight() * k
  love.graphics.setColor(1, 1, 1); love.graphics.draw(im, x, y, 0, kx, ky, d[3] * k / kx, d[4] * k / ky)
end
local function drawImgH(path, x, y, h, flip)
  local im = img(path); if not im then return end
  local k = h / im:getHeight()
  love.graphics.setColor(0, 0, 0, 0.18); love.graphics.ellipse("fill", x, y, im:getWidth() * k * 0.35, h * 0.2)
  love.graphics.setColor(1, 1, 1); love.graphics.draw(im, x, y, 0, k * (flip and -1 or 1), k, im:getWidth() / 2, im:getHeight())
end
local function drawChests(houseId)
  for id, c in pairs(CHESTS) do
    local goneAt = DATA.chestGoneAt and DATA.chestGoneAt[id]
    local fade = S.opened[id] and (goneAt and math.max(0, math.min(1, (goneAt - love.timer.getTime()) / 0.6)) or 0) or 1
    if c.house == houseId and (S.quest[id] == "done" or id == "bleu") and fade > 0 then   -- coffre musee visible aussi depuis le bas, halo sur le coffre
      local name = S.opened[id] and "c2" or (chestReady(id) and not c.house and "c1" or c.img)
      local im = img("assets/chin/" .. name .. ".png")
      if im then
        local hgt = c.house and (place and place.K or 3.5) * 15.6 or 17   -- Bebelita : coffres un peu plus grands
        local s = hgt / im:getHeight()
        if chestReady(id) then   -- halo jaune au pied du coffre, comme les portes (un peu plus petit, demande Bebelita)
          local hr = math.max(6, (c.house and (place and place.K or 3.5) * 13.2 or 14.4) * 0.26) * (1 + 0.14 * math.sin(love.timer.getTime() * 4))   -- halo coffre petit et doux, comme les portes
          love.graphics.setColor(1, 0.85, 0.25, 0.38 + 0.16 * math.sin(love.timer.getTime() * 4)); love.graphics.ellipse("fill", c.x, c.y - hgt * 0.32, hr, hr * 0.55)
          love.graphics.setColor(1, 0.78, 0.1, 0.95); love.graphics.setLineWidth(math.max(1.2, hr * 0.14)); love.graphics.ellipse("line", c.x, c.y - hgt * 0.32, hr, hr * 0.55); love.graphics.setLineWidth(1)
        end
        love.graphics.setColor(1, 1, 1, fade); love.graphics.draw(im, c.x, c.y, 0, s, s, im:getWidth() / 2, im:getHeight())
      end
    end
  end
end
local function drawTree(t)
  local function coupe() local a1 = math.max(0, math.min(1, (DATA.clock - 340) / 80)); local a2 = math.max(0, math.min(1, (DATA.clock - 470) / 90)); local wm = a1 * (1 - a2); love.graphics.setColor(1 - 0.18 * wm - 0.42 * a2, 1 - 0.3 * wm - 0.34 * a2, 1 - 0.42 * wm - 0.08 * a2, 1); return DATA.BR.drawTree(t, TREE_K[t.kind] or 0.2) end
  if coupe() then return end
  local im = img("extra/trees/" .. t.kind .. "_" .. (t.fruits > 0 and "full" or "bare") .. ".png"); if not im then return end
  local k = TREE_K[t.kind] or 0.2
  love.graphics.setColor(0.06, 0.18, 0.06, 0.28); love.graphics.ellipse("fill", t.x, t.y, 20, 6)
  local a1 = math.max(0, math.min(1, (DATA.clock - 340) / 80))
  local a2 = math.max(0, math.min(1, (DATA.clock - 470) / 90))
  -- l'arbre suit la lumiere du moment (chaud au coucher, doux la nuit)
  local wm = a1 * (1 - a2)   -- le ton chaud du coucher s'efface quand la nuit bleue arrive
  love.graphics.setColor(1 - 0.18 * wm - 0.42 * a2, 1 - 0.3 * wm - 0.34 * a2, 1 - 0.42 * wm - 0.08 * a2, 0.92)
  love.graphics.draw(im, t.x, t.y + 1, 0, k, k, im:getWidth() / 2, im:getHeight())
  local frontSafe = t.front and #t.front > 2
  if frontSafe then   -- jamais de camouflage par-dessus un personnage : aucun sprite tranche
    local x0, x1, y0, y1 = 1e9, -1e9, 1e9, -1e9
    for _, p in ipairs(t.front) do x0 = math.min(x0, p[1]); x1 = math.max(x1, p[1]); y0 = math.min(y0, p[2]); y1 = math.max(y1, p[2]) end
    if player.x > x0 - 16 and player.x < x1 + 16 and player.y > y0 - 4 and player.y - 42 < y1 then frontSafe = false end
    for _, o in ipairs(npcs) do
      if not o.house and o.x > x0 - 16 and o.x < x1 + 16 and o.y > y0 - 4 and o.y - 46 < y1 then frontSafe = false end
    end
  end
  if frontSafe then   -- decoupe de camouflage : le decor repasse devant l'arbre,
    local pts = {}                    -- avec la carte DU MOMENT (jour/coucher/nuit), jamais le patch jaune du jour le soir
    for _, p in ipairs(t.front) do pts[#pts + 1] = p[1]; pts[#pts + 1] = p[2] end
    love.graphics.stencil(function() love.graphics.polygon("fill", pts) end, "replace", 1)
    love.graphics.setStencilTest("greater", 0)
    local map = img("assets/map.jpg")
    if map then love.graphics.setColor(1, 1, 1); love.graphics.draw(map, 0, 0, 0, WORLD_W / map:getWidth(), WORLD_H / map:getHeight()) end
    if a1 > 0 then local ev = img("assets/map_coucher.jpg")
      if ev then love.graphics.setColor(1, 1, 1, a1); love.graphics.draw(ev, 0, 0, 0, WORLD_W / ev:getWidth(), WORLD_H / ev:getHeight()) end end
    if a2 > 0 then local ni = img("assets/map_nuit.jpg")
      if ni then love.graphics.setColor(1, 1, 1, a2); love.graphics.draw(ni, 0, 0, 0, WORLD_W / ni:getWidth(), WORLD_H / ni:getHeight()) end end
    love.graphics.setStencilTest()
  end
end
local function drawButterfly(b)
  local flap = 0.55 + 0.45 * math.abs(math.sin(b.t * 9))
  local d = D2.sprites["bfly" .. b.sp]; local im = img("assets/spr/bfly" .. b.sp .. ".png"); if not im or not d then return end
  love.graphics.setColor(1, 1, 1); love.graphics.draw(im, b.x, b.y, 0, d[1] / im:getWidth() * flap * 0.75, d[2] / im:getHeight() * 0.75, im:getWidth() / 2, im:getHeight() / 2)
end
local function panel(x, y, w, h)
  love.graphics.setColor(1, 0.97, 0.9, 0.96); love.graphics.rectangle("fill", x, y, w, h, 14)
  love.graphics.setColor(0.6, 0.45, 0.75); love.graphics.setLineWidth(3); love.graphics.rectangle("line", x, y, w, h, 14); love.graphics.setLineWidth(1)
end
local function glow(x, y, r)
  r = r * 0.32   -- Bebelita : halos bien plus petits, doux comme mobile, tolerance d'appui sur A inchangee
  -- halo jaune comme la version mobile : disque jaune pulse + anneau bien visible
  local pu = 1 + 0.14 * math.sin(love.timer.getTime() * 4)
  love.graphics.setColor(1, 0.85, 0.25, 0.38 + 0.16 * math.sin(love.timer.getTime() * 4))
  love.graphics.ellipse("fill", x, y, r * pu, r * 0.55 * pu)
  love.graphics.setColor(1, 0.78, 0.1, 0.95); love.graphics.setLineWidth(math.max(1.2, r * 0.14))
  love.graphics.ellipse("line", x, y, r * pu, r * 0.55 * pu); love.graphics.setLineWidth(1)
  love.graphics.setColor(1, 0.95, 0.55, 0.65); love.graphics.ellipse("fill", x, y, r * 0.45, r * 0.25)
end
local function houseHasBubble(id)
  for _, o in ipairs(npcs) do if o.house == id and (wantsBubble(o.d) or DATA.sideBubble(o.d)) then return true end end
  return false
end
local function drawFishingWorld()
  local g = fishG; if not g or g.kind ~= "fish" then return end
  local hx, hy = player.x + (player.dir == "left" and -10 or 10), player.y - 22
  local bx, by = g.bx, g.by
  if g.phase == "cast" then local u = math.min(1, g.t / 0.7); bx, by = hx + (g.bx - hx) * u, hy + (g.by - hy) * u - math.sin(u * math.pi) * 18 end
  local bob = (g.phase == "bite") and math.sin(love.timer.getTime() * 20) * 1.2 or math.sin(love.timer.getTime() * 3) * 0.6
  -- le poisson qui avance vers nous, bien visible, même image que le jeu
  if g.fx and g.phase ~= "caught" and g.phase ~= "cast" then
    local fi = img("assets/spr/" .. g.k .. ".png")
    if fi then
      local k = ((D2.sprites[g.k] and D2.sprites[g.k][1] or 26) * 0.48) / fi:getWidth()   -- taille web, espece par espece
      local flip = (g.bx - g.fx) < 0 and -1 or 1
      if g.phase == "flee" then flip = -flip end
      love.graphics.setColor(1, 1, 1, 0.92)
      love.graphics.draw(fi, g.fx, g.fy + math.sin(love.timer.getTime() * 4) * 1.2, 0, k * flip, k, fi:getWidth() / 2, fi:getHeight() / 2)
    end
    love.graphics.setColor(1, 1, 1, 0.35)
    love.graphics.ellipse("line", g.fx, g.fy + 3, 9 + 2 * math.sin(love.timer.getTime() * 3), 3.5)
  end
  -- ligne courbe + ondulation + bouchon rouge/blanc, comme le mobile
  love.graphics.setColor(0.25, 0.2, 0.15, 0.8)
  local pts = {}
  for i = 0, 12 do local u = i / 12; pts[#pts + 1] = hx + (bx - hx) * u; pts[#pts + 1] = hy + (by + bob - hy) * u + math.sin(u * math.pi) * 5 end
  love.graphics.line(pts)
  love.graphics.setColor(1, 1, 1, 0.45)
  love.graphics.ellipse("line", bx, by + bob + 1, 5 + 2 * math.sin(love.timer.getTime() * 3), 2.2)
  love.graphics.setColor(0.95, 0.25, 0.25); love.graphics.circle("fill", bx, by + bob, 2.2)
  love.graphics.setColor(1, 1, 1); love.graphics.circle("fill", bx, by + bob - 1.4, 1.2)
  if g.phase == "bite" then bubble(player.x, player.y - 42, 7, "!") end
  if g.phase == "caught" then
    local fi = g.got == "perle" and img("assets/spr/perle.png") or img("assets/spr/" .. g.k .. ".png")
    if fi then local k = 16 / fi:getWidth(); love.graphics.setColor(1, 1, 1); love.graphics.draw(fi, player.x, player.y - 46 - math.min(1, g.t) * 6, math.sin(g.t * 8) * 0.2, k, k, fi:getWidth() / 2, fi:getHeight() / 2) end
  end
end

local function drawWorld()
  love.graphics.push(); love.graphics.scale(cam.zoom); love.graphics.translate(-cam.x, -cam.y)
  local map = img("assets/map.jpg")
  love.graphics.setColor(1, 1, 1); if map then love.graphics.draw(map, 0, 0, 0, WORLD_W / map:getWidth(), WORLD_H / map:getHeight()) end
  if DATA.clock > 340 then   -- cartes coucher/nuit du web, en fondu doux
    local eve = img("assets/map_coucher.jpg"); local night = img("assets/map_nuit.jpg")
    local a1 = math.min(1, (DATA.clock - 340) / 80); local a2 = math.max(0, math.min(1, (DATA.clock - 470) / 90))
    if eve then love.graphics.setColor(1, 1, 1, a1); love.graphics.draw(eve, 0, 0, 0, WORLD_W / eve:getWidth(), WORLD_H / eve:getHeight()) end
    if night and a2 > 0 then love.graphics.setColor(1, 1, 1, a2); love.graphics.draw(night, 0, 0, 0, WORLD_W / night:getWidth(), WORLD_H / night:getHeight()) end
    love.graphics.setColor(1, 1, 1)
  end
  DATA.FETE.sol()
  DATA.BR.ground()
  for _, f in ipairs(fishes) do
    local d = D2.sprites[f.k]; local im = img("assets/spr/" .. f.k .. ".png")
    if d and im then love.graphics.setColor(1, 1, 1, 0.6); love.graphics.draw(im, f.x, f.y, 0, d[1] / im:getWidth() * (f.size or 0.44) * f.face, d[2] / im:getHeight() * (f.size or 0.44), im:getWidth() / 2, im:getHeight() / 2) end
  end
  for _, c in ipairs(shells) do if c.on then drawImgH("assets/spr/shell" .. c.k .. ".png", c.x, c.y, 5.3) end end
  for _, f in ipairs(flowers) do if f.on then sprite("flower" .. f.c, f.x, f.y + 1, 0.42) end end -- taille web
  drawChests(nil)
  for _, h in ipairs(DATA.houses) do
    if h.floor and not h.sub and not (h.id == "boat" and DATA.zynoLa()) and dist(player.x, player.y, h.door[1], h.door[2]) < 60 then glow(h.door[1], h.door[2] - 4, 16) end   -- halo genereux, A pres du halo pour entrer
  end
  if dist(241, 156, player.x, player.y) < 66 then glow(241, 158, 16) end -- jardiniere : meme halo jaune
  local list = {}
  for _, t in ipairs(trees) do list[#list + 1] = { y = t.y, f = function() drawTree(t) end } end
  DATA.BR.addWorld(list)
  for _, o in ipairs(npcs) do if not o.house and o.x >= 0 and o.x <= WORLD_W and o.y >= 0 and o.y <= WORLD_H then list[#list + 1] = { y = o.y, f = function() drawNpc(o) end } end end   -- coordonnees d'interieur jamais dessinees dehors
  for _, a in ipairs(animals) do if a.on and (not a.hidden or a.flash) then list[#list + 1] = { y = a.y, f = function()
    if a.id == "crabe" then   -- vraies poses web : marche, pinces levees, pince, content
      local u = a.catch and a.catch.t / a.catch.T or 0
      local k = a.flash and a.flash.p or a.catch and (u > 0.86 and 3 or 1) or (a.moving and 0 or 2)
      local hh = ({ [0] = 11.8, [1] = 16.9, [2] = 12.2, [3] = 15.1, [4] = 14.7 })[k] or 12
      local lift = a.flash and a.flash.p == 4 and math.sin(math.min(1, (1.1 - a.flash.t) * 2) * math.pi) * 6 or 0
      drawImgH("assets/spr/crab" .. k .. ".png", a.x, a.y - lift, hh, (k == 0 or k == 3) and a.face < 0)
      if a.catch then   -- barre de timing web, zone verte mobile 0.28 a 0.90
        local bw, bx, by = 40, a.x - 20, a.y - hh - 10
        love.graphics.setColor(0.16, 0.12, 0.08, 0.85); love.graphics.rectangle("fill", bx - 1, by - 1, bw + 2, 6)
        love.graphics.setColor(0.49, 0.86, 0.42); love.graphics.rectangle("fill", bx + bw * 0.28, by, bw * 0.62, 4)
        love.graphics.setColor(1, 1, 1); love.graphics.rectangle("fill", bx + bw * u - 1.5, by - 2, 3.4, 8)
      end
      return
    end
    local eating = (a.feedT or 0) > 0 and (a.id == "chat" or a.id == "singe")
    local sheet = (a.moving or eating) and (a.id == "chat" or a.id == "singe") and DATA.preload("assets/spr/" .. a.id .. "_sheet.png") and img("assets/spr/" .. a.id .. "_sheet.png")
    if sheet then
      -- planche web : ligne 0 = manger (gamelle / banane), ligne 1 = marcher.
      -- La marche utilise toujours la ligne 1, retournee selon le sens ;
      -- la gamelle n'apparait que pendant l'interaction nourrir.
      local row = eating and 0 or 1
      local cnt = (a.id == "singe" and row == 0) and 6 or 8
      local fr = math.floor((eating and (2.6 - a.feedT) * 4 or (a.walkT or 0) * 7)) % cnt
      local key = a.id .. row .. fr
      if not npcQuads[key] then npcQuads[key] = love.graphics.newQuad(fr * 96, row * 96, 96, 96, sheet:getDimensions()) end
      local sc = a.h / 88
      -- sens natif de la ligne marche : Sukah regarde a droite, Jukii a gauche
      local flip = 1
      if not eating and ((a.id == "chat" and a.face < 0) or (a.id == "singe" and a.face > 0)) then flip = -1 end
      love.graphics.setColor(0, 0, 0, 0.18); love.graphics.ellipse("fill", a.x, a.y, a.h * 0.35, a.h * 0.18)
      love.graphics.setColor(1, 1, 1); love.graphics.draw(sheet, npcQuads[key], a.x, a.y, 0, sc * flip, sc, 48, 94)
    else drawImgH("assets/spr/an_" .. a.id .. ".png", a.x, a.y, a.h, a.face < 0) end
    if NM.evening() and (a.id == "chat" or a.id == "singe") then
      love.graphics.setFont(fonts.s); love.graphics.setColor(1, 1, 1, 0.65 + 0.35 * math.sin(love.timer.getTime() * 2))
      love.graphics.print("Z", a.x + 6, a.y - a.h - 6, 0, 0.6, 0.6)
    end
  end } end end
  DATA.owlDraw(list)
  for _, c in ipairs(crabs) do if c.on then list[#list + 1] = { y = c.y, f = function() drawImgH("assets/spr/an_crabe.png", c.x, c.y, 8.3, (c.face or 1) < 0) end } end end
  if (S.plumes >= 5 or DATA.party) and not (DATA.fly and DATA.fly.on) then
    local gx, gy = DATA.party and DATA.FETE.gk[1] or DATA.perch[1], DATA.party and DATA.FETE.gk[2] or DATA.perch[2]
    list[#list + 1] = { y = gy, f = function() local gk = img("assets/gaikin_perch.png"); if gk then love.graphics.setColor(1, 1, 1); love.graphics.draw(gk, gx - 31, gy - 32, 0, 50 / gk:getWidth(), 50 / gk:getWidth()) end end }   -- Gaikin taille web GK_W=50, pas de geant : Myah fait 37 de haut
  end
  DATA.FETE.add(list)
  if DATA.fly and DATA.fly.on then list[#list + 1] = { y = player.y + 1000, f = function() DATA.drawFly() end }
  else list[#list + 1] = { y = player.y, f = function() drawMyahAt(player.x, player.y, MS) end } end
  table.sort(list, function(a, b) return a.y < b.y end)
  for _, it in ipairs(list) do it.f() end
  -- profondeur dehors : arbres, habitants, animaux et Myah sont tries par y.
  -- Ne jamais redessiner un rectangle de carte par-dessus les personnages :
  -- retour Bebelita 2026-12-16, video pres de la poissonnerie, Myah et Nijan
  -- disparaissaient entierement derriere un faux « porche » de 124x104.
  -- Les batiments sont peints dans la carte et les zones de marche empechent
  -- de passer derriere leurs toits ; aucun occluseur exterieur n'est sur.
  for _, b in ipairs(butterflies) do if b.on then drawButterfly(b) end end
  for _, h in ipairs(DATA.houses) do   -- le « ! » au-dessus de la porte si quelqu'un attend dedans
    if not h.sub and houseHasBubble(h.id) then bubble(h.door[1], h.door[2] - 34 + math.sin(love.timer.getTime() * 3), 7, "!") end
  end
  drawFishingWorld()
  DATA.FETE.lumieres()
  if DATA.party then
    local pim = img("assets/paillettes.png")
    if pim and not DATA.pailQuads then
      DATA.pailQuads = {}
      for i = 0, 23 do DATA.pailQuads[i + 1] = love.graphics.newQuad((i % 6) * 40, math.floor(i / 6) * 40, 40, 40, pim:getWidth(), pim:getHeight()) end
    end
    love.graphics.setBlendMode("add")   -- les paillettes scintillent dans le soir
    for _, c in ipairs(DATA.party.conf) do
      local fade = math.max(0, math.min(1, c.t / 0.35, ((c.life or 3) - c.t) / 0.8))
      local tw = 0.62 + 0.38 * math.sin(love.timer.getTime() * 5 + (c.ph or 0))
      if pim and DATA.pailQuads[c.spr or 1] then
        love.graphics.setColor(1, 1, 1, fade * tw)
        love.graphics.draw(pim, DATA.pailQuads[c.spr or 1], c.x, c.y, c.rot or 0, (c.r or 2) * 2 / 40, (c.r or 2) * 2 / 40, 20, 20)
      else
        love.graphics.setColor(c.c[1], c.c[2], c.c[3], fade * tw)
        love.graphics.circle("fill", c.x, c.y, c.r or 2)
      end
    end
    love.graphics.setBlendMode("alpha"); love.graphics.setColor(1, 1, 1)
  end
  love.graphics.pop()
end

function DATA.skyMix()   -- couleurs du ciel du web (OBS_SKY) selon l'heure du jeu
  local a1 = math.max(0, math.min(1, (DATA.clock - 340) / 80))
  local a2 = math.max(0, math.min(1, (DATA.clock - 470) / 90))
  local day = { { 96, 196, 245 }, { 205, 238, 251 } }
  local sun = { { 90, 74, 154 }, { 255, 150, 90 } }
  local night = { { 4, 14, 46 }, { 26, 48, 110 } }
  local out = {}
  for i = 1, 2 do
    out[i] = {}
    for k = 1, 3 do
      local v = day[i][k] + (sun[i][k] - day[i][k]) * a1
      out[i][k] = (v + (night[i][k] - v) * a2) / 255
    end
  end
  return out, a1, a2
end
function DATA.drawSkyShape(pts, x0, y0, x1, y1)   -- ciel du moment dans une fenetre (polygone)
  local sky, a1, a2 = DATA.skyMix()
  love.graphics.stencil(function() love.graphics.polygon("fill", pts) end, "replace", 1)
  love.graphics.setStencilTest("greater", 0)
  for i = 0, 7 do
    local u = i / 7
    love.graphics.setColor(sky[1][1] + (sky[2][1] - sky[1][1]) * u,
      sky[1][2] + (sky[2][2] - sky[1][2]) * u, sky[1][3] + (sky[2][3] - sky[1][3]) * u, 0.96)
    love.graphics.rectangle("fill", x0, y0 + (y1 - y0) * i / 8, x1 - x0, (y1 - y0) / 8 + 1)
  end
  local st = a2 + a1 * 0.12
  if st > 0.02 then
    for i = 1, 24 do
      love.graphics.setColor(1, 1, 0.9, st * (0.35 + 0.65 * math.abs(math.sin(love.timer.getTime() * 1.6 + i))))
      love.graphics.circle("fill", x0 + (i * 73) % math.max(1, x1 - x0), y0 + (i * 41) % math.max(1, y1 - y0), 1.6)
    end
  end
  love.graphics.setStencilTest()
end
-- ======================= profondeur interieure =======================
-- Retour Bebelita 2026-12-17, musee : Myah derriere le panneau/portique
-- d'entree etait dessinee par-dessus, pieds sur le panneau. Le panneau
-- doit passer par-dessus quand elle est derriere, et Myah entiere devant
-- quand elle est devant, comme sur le web/mobile.
-- Chaque element de premier plan ci-dessous est un masque decoupe
-- proprement, au pixel, dans la vraie image du decor (assets/fg/) :
-- seulement l'element concerne, jamais un rectangle de decor. Il est
-- trie dans la meme liste que les personnages, par la base de l'element
-- (dernier nombre) contre le pied du personnage : pied au nord de la
-- base = element par-dessus le bas du corps, tete toujours visible ;
-- pied au sud = personnage entier devant. C'est l'inverse du redessin
-- de decor du 16/12 qui coupait les tetes : aucun masque ne monte
-- jusqu'a la tete d'un personnage place derriere son element.
-- Elements volontairement laisses sans masque, trop risques : poteau de
-- l'epicerie et mat du bateau (ils couperaient le visage en deux),
-- paniers/plantes au premier plan (silhouette trop decoupee), rambardes
-- de mezzanine du musee, coque du bateau, echelles, etages et murs du
-- fond (on ne passe pas derriere), exterieur (arbres deja tries par y,
-- batiments peints dans la carte, aucun occluseur sur).
-- { image, x, y, largeur, hauteur, base } en coordonnees du lieu.
DATA.FG = {
  museum = {
    { "assets/fg/museum_portique.png", 292.0, 775.0, 207.0, 218.0, 958 },
    { "assets/fg/museum_bureau.png", 280.0, 627.0, 219.0, 148.0, 765, { 284,728, 340,766, 392,774, 445,764, 493,728 } },
    { "assets/fg/museum_vitrine_ouest.png", 132.0, 779.0, 149.0, 137.0, 905, { 135,870, 245,915, 277,896 } },
    { "assets/fg/museum_vitrine_est.png", 505.0, 779.0, 152.0, 135.0, 902, { 509,897, 548,914, 653,865 } },
  },
  epicerie = {
    { "assets/fg/epicerie_poteau.png", 735, 199, 31, 419, 616 },
    { "assets/fg/epicerie_poteau2.png", 669, 247, 40, 230, 530 },
    { "assets/fg/epicerie_paniers.png", 206, 549, 392, 281, 800, { 210,652, 320,712, 450,785, 597,829 } },
    { "assets/fg/epicerie_comptoir.png", 488.9, 432.8, 258.4, 287.7, 681, { 497,682, 561,719, 740,622 } },
    { "assets/fg/epicerie_vitrine.png", 870.8, 423.9, 262.3, 244.4, 648, { 873,583, 1052,667, 1131,630 } },
  },
  poissonnerie = {
    { "assets/fg/poissonnerie_etal.png", 393.4, 404.8, 472.3, 347.5, 727, { 400,648, 598,751, 856,618 } },
    { "assets/fg/poissonnerie_decoupe.png", 939.5, 395.9, 258.4, 281.3, 655, { 945,541, 962,636, 1048,676, 1190,598 } },
    { "assets/fg/poissonnerie_poubelle.png", 673.5, 632.7, 146.4, 194.8, 812, { 684,805, 730,826, 777,803 } },
  },
  hall = {
    { "assets/fg/hall_comptoir.png", 465.0, 609.0, 223.0, 249.0, 855, { 468,765, 630,856, 686,822 } },
    { "assets/fg/hall_canape.png", 167.0, 810.0, 332.0, 245.0, 1042, { 168,895, 200,917, 221,943, 410,1053, 494,1006 } },
    { "assets/fg/hall_pouf1.png", 364.0, 821.0, 81.0, 75.0, 893 },
    { "assets/fg/hall_pouf2.png", 479.0, 873.0, 82.0, 75.0, 945 },
    { "assets/fg/hall_tabouret.png", 462.0, 753.0, 73.0, 108.0, 858 },
  },
  care = {
    { "assets/fg/care_lit.png", 483.0, 562.0, 315.0, 278.0, 818, { 484,762, 620,838, 705,795, 796,750 } },
    { "assets/fg/care_table.png", 141.0, 587.0, 245.0, 216.0, 800, { 147,754, 225,795, 328,800, 384,775 } },
    { "assets/fg/care_jardiniere.png", 48.0, 854.0, 336.0, 217.0, 1065, { 49,925, 60,932, 290,1069, 382,1015 } },
  },
  obs = {
    { "assets/fg/obs_bureau_est.png", 442.0, 541.0, 383.0, 336.0, 875, { 447,735, 720,875, 820,826 } },
    { "assets/fg/obs_fauteuil.png", 404.0, 659.0, 221.0, 230.0, 885, { 420,843, 520,886, 610,844 } },
    { "assets/fg/obs_telescope.png", 119.0, 567.0, 133.0, 245.0, 800, { 132,775, 193,810, 250,778 } },
  },
  boat = {
    { "assets/fg/boat_caisses.png", 603.0, 482.0, 350.0, 298.0, 765, { 604,778, 756,703, 951,545 } },
  },
  cabin = {
    { "assets/fg/cabin_table.png", 735.0, 346.0, 116.0, 149.0, 500, { 736,445, 778,493, 813,480 } },
    { "assets/fg/cabin_mur.png", 810.0, 377.0, 76.0, 148.0, 520, { 811,498, 825,504, 878,522 } },
    { "assets/fg/cabin_cloison.png", 924.0, 382.0, 265.0, 208.0, 575, { 930,546, 966,560, 975,640 } },
  },
  ukai = {
    { "assets/fg/ukai_chaise_nord.png", 605.0, 544.0, 56.0, 78.0, 640 },
    { "assets/fg/ukai_chaise_ouest.png", 533.0, 567.0, 65.0, 117.0, 681 },
    { "assets/fg/ukai_chaise_haute.png", 751.0, 561.0, 85.0, 101.0, 662 },
    { "assets/fg/ukai_table.png", 559.0, 579.0, 238.0, 172.0, 738, { 571,712, 654,748, 790,680 } },
    { "assets/fg/ukai_chaise_sud.png", 679.0, 658.0, 80.0, 109.0, 762, { 682,750, 715,765, 751,750 } },
    { "assets/fg/ukai_chaise_est.png", 754.0, 628.0, 80.0, 110.0, 738, { 757,720, 791,736, 826,720 } },
    { "assets/fg/ukai_bain.png", 846.0, 447.0, 331.0, 148.0, 600, { 847,574, 911,574, 915,540, 984,545, 1112,593, 1175,560 } },
    { "assets/fg/ukai_wc.png", 1152.0, 498.0, 75.0, 111.0, 605 },
  },
}
-- 7e valeur : bas du meuble { x,y, x,y, ... } de gauche a droite. Un meuble
-- pose en biais n'a pas la meme base a gauche et a droite : on prend celle
-- qui se trouve au niveau de Myah.
-- dessine du fond vers l'avant. Entre un personnage et un meuble en biais,
-- c'est la base du meuble juste a l'endroit du personnage qui decide.
function DATA.drawDepth(list, m)
  local n = #list
  local function before(a, b)   -- vrai si a doit etre dessine avant b
    if a.fg and b.x and b.x > a.fg[2] - m and b.x < a.fg[2] + a.fg[4] + m then return DATA.fgBase(a.fg, b.x) - (b.me and DATA.fgSlack(a.fg, b.x) or 0) <= b.y end
    if b.fg and a.x and a.x > b.fg[2] - m and a.x < b.fg[2] + b.fg[4] + m then return DATA.fgBase(b.fg, a.x) - (a.me and DATA.fgSlack(b.fg, a.x) or 0) > a.y end
    return nil
  end
  local done = {}
  for _ = 1, n do
    local pick
    for i = 1, n do
      if not done[i] then
        pick = pick or i
        local ok = true
        for j = 1, n do
          if j ~= i and not done[j] then
            local a, b = list[i], list[j]
            if before(b, a) then ok = false break end
            if a.x and b.x and b.y < a.y and math.abs(a.x - b.x) < m * 2 then ok = false break end   -- deux personnages cote a cote
          end
        end
        if ok then pick = i break end
      end
    end
    done[pick] = true; list[pick].f()
  end
end
-- Collee contre le devant d'un meuble, Myah peut avancer de quelques pixels
-- au-dela de sa ligne au sol : tant qu'elle vient de devant, elle reste devant.
function DATA.fgSlack(e, px)
  if not place or place.up then return 0 end
  local x = math.floor(px); e.sl = e.sl or {}; if e.sl[x] then return e.sl[x] end
  local b = DATA.fgBase(e, x); local y, n = b + 14, 0
  while n < 16 and not insideWalk(place, false, x, y) do y = y + 4; n = n + 1 end
  local r = 0
  if n < 16 then
    while y > b - 40 and insideWalk(place, false, x, y) do y = y - 1 end
    local d = b - y; r = (d > 0 and d < 38) and d + 1 or 0
  end
  e.sl[x] = r; return r
end
function DATA.fgBase(e, px)
  local l = e[7]; if not l then return e[6] end
  local x, n = px or player.x, #l
  if x <= l[1] then return l[2] end
  for i = 3, n, 2 do
    if x <= l[i] then return l[i - 1] + (l[i + 1] - l[i - 1]) * (x - l[i - 2]) / (l[i] - l[i - 2]) end
  end
  return l[n]
end
function DATA.fgAdd(list, placeId, a1, a2)
  for _, e in ipairs(DATA.FG[placeId] or {}) do
    list[#list + 1] = { y = e[6], fg = e, f = function()
      local im = img(e[1])
      if im then love.graphics.setColor(1, 1, 1); love.graphics.draw(im, e[2], e[3], 0, e[4] / im:getWidth(), e[5] / im:getHeight()) end
      if e[1] == "assets/fg/museum_bureau.png" and DATA.julArms then DATA.julArms(); DATA.julArms = nil end
      if e[1] == "assets/fg/hall_comptoir.png" then DATA.BR.onCounter() end
      if placeId == "obs" then   -- meme fondu jour/coucher/nuit que le fond
        local couch = img((e[1]:gsub("%.png$", "_coucher.png")))
        if couch and a1 > 0 then love.graphics.setColor(1, 1, 1, a1); love.graphics.draw(couch, e[2], e[3], 0, e[4] / couch:getWidth(), e[5] / couch:getHeight()) end
        local nuit = img((e[1]:gsub("%.png$", "_nuit.png")))
        if nuit and a2 > 0 then love.graphics.setColor(1, 1, 1, a2); love.graphics.draw(nuit, e[2], e[3], 0, e[4] / nuit:getWidth(), e[5] / nuit:getHeight()) end
        love.graphics.setColor(1, 1, 1)
      end
    end }
  end
end
-- Profondeur Kobhak : silhouettes decoupees en polygones dans la vraie carte
-- midi, triees par leur base contre le pied de Myah. Derriere un batiment,
-- le toit et les murs repassent devant le bas du corps, tete visible ;
-- devant, Myah entiere. Jamais de rectangle de decor.
DATA.FG_POLY = {
  kobhak = {
    { base = 552, pts = { 288,492, 300,430, 350,405, 430,420, 440,488, 425,552, 300,552 } },       -- boutique de Koki
    { base = 382, pts = { 425,330, 455,285, 540,278, 568,320, 568,365, 430,382 } },               -- dispensaire
    { base = 570, pts = { 1020,512, 1040,440, 1090,405, 1150,450, 1150,570, 1022,570 } },         -- maison bas droite
    { base = 300, pts = { 190,272, 205,205, 260,180, 315,220, 315,300, 190,300 } },               -- maison de la falaise
    { base = 446, pts = { 592,396, 630,379, 672,394, 633,416, 655,421, 693,404, 738,414, 700,446, 643,430, 600,420 } }, -- potager devant
    { base = 440, pts = { 820,300, 860,210, 960,180, 1040,250, 1010,360, 952,440, 908,440, 880,380, 830,360 } },       -- grand eucalyptus
    { base = 305, pts = { 1090,250, 1140,232, 1240,235, 1270,270, 1270,305, 1090,305 } },         -- mare
  },
}
function DATA.fgPolyAdd(list, placeId)
  for _, e in ipairs(DATA.FG_POLY[placeId] or {}) do
    list[#list + 1] = { y = e.base, f = function()
      local im = img(place.img); if not im then return end
      love.graphics.stencil(function() love.graphics.polygon("fill", e.pts) end, "replace", 1)
      love.graphics.setStencilTest("greater", 0)
      -- le decor ne recouvre que sous la poitrine : derriere la boutique ou
      -- une maison, la tete et les ailes de Myah restent visibles, elle ne
      -- disparait jamais entierement (verification zoom 2026-12-19)
      local sy = math.max(0, (player.y - 26 - cam.y) * cam.zoom)
      love.graphics.setScissor(0, sy, W, math.max(0, H - sy))
      love.graphics.setColor(1, 1, 1)
      love.graphics.draw(im, 0, 0, 0, place.W / im:getWidth(), place.H / im:getHeight())
      love.graphics.setScissor()
      love.graphics.setStencilTest()
    end }
  end
end
local function drawVoyage()
  local v = DATA.voyage or { t = 0, dest = "kobhak" }
  local im = img(v.dest == "kobhak" and "assets/kobhak/traversee_midi.jpg" or "assets/kobhak/retour_midi.jpg")
  love.graphics.clear(0.18, 0.7, 0.77)
  if im then
    -- comme le web : la vraie image de traversee defile doucement, 6 s
    local sc = math.max(W / im:getWidth(), H / im:getHeight()) * 1.12
    local iw, ih = im:getWidth() * sc, im:getHeight() * sc
    local u = math.max(0, math.min(1, v.t / 6)); u = u * u * (3 - 2 * u)
    love.graphics.setColor(1, 1, 1)
    love.graphics.draw(im, -(iw - W) * u, (H - ih) / 2, 0, sc, sc)
  end
  local txt = v.dest == "kobhak" and "En route vers l'île Kobhak…" or "On rentre à l'île du Cygne…"
  love.graphics.setFont(fonts.l)
  local tw = fonts.l:getWidth(txt) + 56
  panel(W / 2 - tw / 2, H - 92, tw, 58)
  love.graphics.setColor(PURPLE); love.graphics.printf(txt, W / 2 - tw / 2, H - 78, tw, "center")
end
function DATA.bathFx()
  if DATA.bathAct and DATA.bathAct.kind == "sink" and place then   -- filet d'eau et bulles au robinet
    local T, sc = love.timer.getTime(), place.id == "home" and place.W / 1376 or 1
    local m = place.id == "home" and ((DATA.decoState() or { slots = {} }).slots.lavabo or {}).m or 0
    local q = m == 2 and { 1114, 472, 491 } or m == 3 and { 1111, 477, 486 } or m == 1 and { 1116, 484, 492 } or { 883, 457, 478 }
    local X, Y, Z = q[1] * sc, q[2] * sc, q[3] * sc
    love.graphics.setColor(0.72, 0.9, 1, 0.85); love.graphics.setLineWidth(3); love.graphics.line(X, Y, X + math.sin(T * 20) * 0.4, Z); love.graphics.setColor(1, 1, 1, 0.8); love.graphics.setLineWidth(1); love.graphics.line(X, Y, X, Z)
    for i = 0, 2 do local u = (T * 1.4 + i / 3) % 1; love.graphics.setColor(1, 1, 1, 0.7 * (1 - u)); love.graphics.ellipse("line", X, Z, 3 + u * 11, 1.2 + u * 4) end
    for i = 0, 7 do local u = (T * 0.5 + i * 0.37) % 1; love.graphics.setColor(1, 1, 1, 0.85 * math.sin(u * math.pi)); love.graphics.circle("line", X - 12 + (i * 13) % 30 + math.sin(T * 2 + i) * 2, Z - u * 34, 1.6 + i % 3) end
    love.graphics.setColor(1, 1, 1)
  end
  if DATA.bathAct and DATA.bathAct.kind == "toilet" then   -- nuage de pudeur du web, devant Myah assise
    local a, K, T = DATA.bathAct, place.K / 3.5, love.timer.getTime()
    local fade = math.min(1, a.t / 0.6)
    for i = 0, 10 do
      local ph = i / 11 * math.pi * 2
      local cx = player.x + math.cos(ph) * (25 + 4 * math.sin(T * 0.9 + i)) * K
      local cy = player.y - 26 * K + math.sin(ph) * 13 * K + math.sin(T * 1.2 + i * 1.7) * 4 * K
      local r = (17 + 4 * math.sin(T * 1.1 + i * 1.3)) * K
      love.graphics.setColor(0.99, 1, 1, 0.88 * fade); love.graphics.circle("fill", cx, cy, r)
      love.graphics.setColor(0.93, 0.97, 0.99, 0.55 * fade); love.graphics.circle("fill", cx, cy, r * 1.35)
    end
    love.graphics.setColor(1, 1, 1)
  end
end
local function drawInside()
  local bg = img(place.img)
  local sky, a1, a2 = DATA.skyMix()
  if place.id == "boat" then   -- la mer suit aussi l'heure, comme le web
    love.graphics.clear(0.35 + (0.03 - 0.35) * a2, 0.62 + (0.13 - 0.62) * a2, 0.78 + (0.34 - 0.78) * a2)
  elseif place.id == "obs" then love.graphics.clear(sky[1][1], sky[1][2], sky[1][3])
  elseif bg then love.graphics.clear(sky[1][1] * 0.55 + 0.08, sky[1][2] * 0.55 + 0.05, sky[1][3] * 0.55 + 0.1)
  else love.graphics.clear(0.96, 0.9, 0.78) end
  love.graphics.push(); love.graphics.scale(cam.zoom); love.graphics.translate(-cam.x, -cam.y)
  love.graphics.setColor(1, 1, 1)
  if place.id == "obs" then   -- fond de l'observatoire selon le moment : jour, coucher, nuit (fondus doux)
    local jour = img("assets/observatoire_jour.jpg") or bg
    local couch = img("assets/observatoire_coucher.jpg")
    if jour then love.graphics.draw(jour, 0, 0, 0, place.W / jour:getWidth(), place.H / jour:getHeight()) end
    if couch and a1 > 0 then love.graphics.setColor(1, 1, 1, a1); love.graphics.draw(couch, 0, 0, 0, place.W / couch:getWidth(), place.H / couch:getHeight()) end
    if bg and a2 > 0 then love.graphics.setColor(1, 1, 1, a2); love.graphics.draw(bg, 0, 0, 0, place.W / bg:getWidth(), place.H / bg:getHeight()) end
    love.graphics.setColor(1, 1, 1)
  elseif place.id == "home" and DATA.decoDrawHouse then DATA.decoDrawHouse(0, 0, place.W / 1376, true)
  elseif bg then love.graphics.draw(bg, 0, 0, 0, place.W / bg:getWidth(), place.H / bg:getHeight())
  else -- image de decor absente de la carte : sol propre, jamais un vide violet
    love.graphics.setColor(0.85, 0.68, 0.45); love.graphics.rectangle("fill", 0, 0, place.W, place.H)
    love.graphics.setColor(0.75, 0.56, 0.34)
    for i = 0, place.H, 90 do love.graphics.rectangle("fill", 0, i, place.W, 6) end
  end
  -- fenetres/vues des autres lieux : le ciel du moment, comme le web
  if place.id == "museum" then DATA.drawSkyShape({ 323, 128, 350, 106, 394, 103, 438, 106, 465, 128, 438, 150, 394, 153, 350, 150 }, 323, 103, 465, 153)
  elseif place.id == "hall" then DATA.drawSkyShape({ 245.6, 206.4, 273.6, 220, 273, 250, 246, 235 }, 245, 206, 274, 250)
  elseif place.id == "home" then
    for _, h in ipairs({ { 686, 90, 32, 31 }, { 259, 155, 25, 33 }, { 1109, 171, 25, 33 } }) do
      local pts = {}
      for i = 0, 11 do local a = i / 12 * math.pi * 2; pts[#pts + 1] = h[1] + math.cos(a) * h[3]; pts[#pts + 1] = h[2] + math.sin(a) * h[4] end
      DATA.drawSkyShape(pts, h[1] - h[3], h[2] - h[4], h[1] + h[3], h[2] + h[4])
    end
  elseif place.id == "ukai" then
    DATA.drawSkyShape({ 274, 119, 287, 134, 289, 159, 285, 171, 279, 180, 265, 193, 244, 187, 233, 168, 233, 151, 238, 137, 244, 129, 250, 124, 261, 119 }, 233, 119, 289, 193)
    DATA.drawSkyShape({ 701, 58, 710, 63, 715, 68, 721, 79, 722, 99, 718, 110, 713, 116, 698, 124, 694, 125, 675, 124, 661, 118, 654, 109, 651, 99, 651, 84, 656, 71, 662, 64, 668, 60, 676, 57, 694, 56 }, 651, 56, 722, 125)
    DATA.drawSkyShape({ 965, 117, 970, 117, 976, 121, 981, 130, 983, 138, 983, 160, 981, 167, 977, 172, 972, 172, 968, 170, 961, 159, 959, 136, 960, 130 }, 959, 117, 983, 172)
    DATA.drawSkyShape({ 1091, 138, 1102, 136, 1114, 138, 1125, 145, 1134, 159, 1138, 175, 1136, 193, 1127, 205, 1118, 210, 1114, 210, 1097, 203, 1089, 195, 1085, 188, 1081, 173, 1080, 147, 1087, 140 }, 1080, 136, 1138, 210)
  end
  if not place.up then glow(place.sexit[1], place.sexit[2] - 8, 16) end   -- petit halo jaune sur la sortie, A pres du halo pour sortir
  local spHalo = nearestSpot()
  if spHalo and not DATA.lieAct then glow(spHalo.hx or spHalo.x, spHalo.hy or (spHalo.y - 18), spHalo.hr or 22) end -- meme halo jaune ; dormir : sur le lit lui-meme (hx, hy)
  drawChests(place.id)
  local list = {}
  for _, o in ipairs(npcs) do if o.house == place.id and not o.abed then
    -- Kito bebe reste sur le canape : trie juste apres lui, position inchangee
    local oy = (o.d.k == "kito" and place.id == "home") and 763 or o.y
    list[#list + 1] = { y = oy, x = o.x, f = function() drawNpc(o, insideCharK(place)) end }
  end end   -- visibles quel que soit l'etage de Myah : personne ne se volatilise a l'echelle
  -- Myah endormie : triee apres la rambarde, jamais barree par elle
  DATA.KO.addDraw(list); DATA.DO.addDraw(list)
  if place.id == "kobhak" then DATA.FETE.addKob(list) end
  list[#list + 1] = { y = DATA.climb and 1e5 or DATA.lieAct and 441 or player.y, x = player.x, me = true, f = function() drawMyahAt(player.x, player.y, MS * insideCharK(place)) end }
  DATA.BR.addHouse(list, place)
  if place.id == "home" then DATA.fgAddHome(list) else DATA.fgAdd(list, place.id, a1, a2); DATA.fgPolyAdd(list, place.id) end
  table.sort(list, function(a, b) return a.y < b.y end)
  DATA.drawDepth(list, 42 * insideCharK(place) / 3)
  DATA.bathFx()
  -- Profondeur (retour Bebelita 2026-12-17, panneau du musee) : les
  -- elements de premier plan de DATA.FG / DATA.FG_SLOTS sont dans la
  -- liste triee ci-dessus, par leur base contre le pied du personnage.
  -- Masques decoupees au pixel dans les vraies images, jamais un
  -- rectangle de decor redessine : pas de tete coupee, pas de silhouette,
  -- proportions et chemins inchanges.
  if a1 > 0 then   -- lumiere du soir douce dans tous les interieurs, jamais un noir brutal
    love.graphics.setColor(1, 0.55, 0.3, 0.1 * a1 * (1 - a2)); love.graphics.rectangle("fill", 0, 0, place.W, place.H)
    love.graphics.setColor(0.1, 0.16, 0.42, 0.24 * a2); love.graphics.rectangle("fill", 0, 0, place.W, place.H)
    love.graphics.setColor(1, 1, 1)
  end
  love.graphics.pop()
  if not bg then   -- message clair, en gros texte, avec le nom de l'image a recopier
    panel(40, H - 118, W - 80, 76)
    love.graphics.setFont(fonts.m); love.graphics.setColor(PURPLE)
    love.graphics.printf("Il manque une image du décor : " .. place.img .. "\nRecopie le paquet de rattrapage, ta partie est en sécurité.", 56, H - 106, W - 112, "center")
  end
end

local function drawScope()
  -- Deux longues-vues, comme le web :
  --  * observatoire : l'horizon de l'ile, oiseaux le jour, chouette/chauves-souris/
  --    roussettes/lucioles le soir. AUCUN poisson en l'air, AUCUNE etoile filante.
  --  * Myah (menu, dehors) : le ciel etoile, et c'est la seulement qu'il y a
  --    des etoiles filantes.
  local t = love.timer.getTime()
  local dt = math.min(0.05, love.timer.getDelta() or 0.016)
  local eve = NM.evening()
  DATA.scopePan = DATA.scopePan or 0.5; DATA.scopePy = DATA.scopePy or 0.5; DATA.scopeZoom = DATA.scopeZoom or 1
  if down("dpleft", "left") then DATA.scopePan = math.max(0, DATA.scopePan - 0.004) end
  if down("dpright", "right") then DATA.scopePan = math.min(1, DATA.scopePan + 0.004) end
  if down("dpup", "up") then DATA.scopePy = math.max(0, DATA.scopePy - 0.01) end
  if down("dpdown", "down") then DATA.scopePy = math.min(1, DATA.scopePy + 0.01) end
  -- Bebelita : joystick fluide et proportionnel, en plus des fleches (deux sticks)
  local jx = axis("leftx") + axis("rightx"); local jy = axis("lefty") + axis("righty")
  if jx ~= 0 then DATA.scopePan = math.max(0, math.min(1, DATA.scopePan + jx * dt * 0.35)) end
  if jy ~= 0 then DATA.scopePy = math.max(0, math.min(1, DATA.scopePy + jy * dt * 0.8)) end
  love.graphics.clear(0.04, 0.05, 0.14)
  local cx, cy, R = W / 2, 222, 168
  love.graphics.stencil(function() love.graphics.circle("fill", cx, cy, R) end, "replace", 1)
  love.graphics.setStencilTest("greater", 0)
  if DATA.scopeSky then
    -- longue-vue de Myah : ciel etoile du web (sky_night), etoiles filantes ici seulement
    love.graphics.setColor(0.04, 0.06, 0.19); love.graphics.rectangle("fill", cx - R, cy - R, 2 * R, 2 * R)
    local im = img("assets/sky_night.jpg")
    if im then
      local side0 = im:getHeight() * 0.72
      local side = side0 / DATA.scopeZoom
      local sx = (im:getWidth() - side0) * DATA.scopePan + (side0 - side) / 2
      local sy = (im:getHeight() - side0) * DATA.scopePy + (side0 - side) / 2
      local key = "scope_sky"
      if not npcQuads[key] then npcQuads[key] = love.graphics.newQuad(0, 0, 10, 10, im:getDimensions()) end
      npcQuads[key]:setViewport(sx, sy, side, side)
      love.graphics.setColor(1, 1, 1)
      love.graphics.draw(im, npcQuads[key], cx - R * 1.04, cy - R * 1.04, 0, 2 * R * 1.08 / side, 2 * R * 1.08 / side)
    end
    for i = 1, 26 do
      local x = cx - R + (i * 211 + DATA.scopePan * 300) % (2 * R)
      local y = cy - R + (i * 137) % (2 * R)
      love.graphics.setColor(1, 1, 1, 0.15 + 0.6 * math.max(0, math.sin(t * 1.9 + i * 1.7)))
      love.graphics.circle("fill", x, y, 1.6)
    end
    DATA.scopeShootT = (DATA.scopeShootT or 1.5) - dt
    if not DATA.scopeShoot and DATA.scopeShootT <= 0 then
      DATA.scopeShoot = { u = 0 }
      DATA.scopeShootT = 5 + math.random() * 6
    end
    if DATA.scopeShoot then
      local sh = DATA.scopeShoot; sh.u = sh.u + dt / 2.9
      DATA.drawFilante(cx, cy, R, sh.u)
      if sh.u >= 1 then DATA.scopeShoot = nil end
    end
  else
    local crop = 300 / DATA.scopeZoom
    local mx = DATA.scopePan * 640 + (300 - crop) / 2   -- bord droit <= 940 : jamais l'observatoire ni son escalier, on regarde vers l'exterieur
    local my = math.max(0, math.min(768 - crop, 18 + (DATA.scopePy - 0.5) * 150 + (300 - crop) / 2))
    local function drawMap(path, alpha)
      local im = img(path); if not im then return end
      local k = im:getWidth() / 1375
      local key = "scope_" .. path
      if not npcQuads[key] then npcQuads[key] = love.graphics.newQuad(0, 0, 10, 10, im:getDimensions()) end
      npcQuads[key]:setViewport(mx * k, my * k, crop * k, crop * k)
      love.graphics.setColor(1, 1, 1, alpha)
      love.graphics.draw(im, npcQuads[key], cx - R, cy - R, 0, (2 * R) / (crop * k), (2 * R) / (crop * k))
    end
    drawMap("assets/map.jpg", 1)
    if DATA.clock > 340 then drawMap("assets/map_coucher.jpg", math.min(1, (DATA.clock - 340) / 80)) end
    if DATA.clock > 470 then drawMap("assets/map_nuit.jpg", math.min(1, (DATA.clock - 470) / 90)) end
    if eve then   -- etoiles fixes seulement : pas d'etoile filante a l'observatoire
      for i = 1, 40 do
        local x, y = cx - R + (i * 211) % (2 * R), cy - R + (i * 97) % (R * 0.8)
        love.graphics.setColor(1, 1, 1, 0.3 + 0.7 * math.abs(math.sin(t * 1.7 + i)))
        love.graphics.circle("fill", x, y, 1.6)
      end
    end
    love.graphics.setColor(eve and { 0.47, 0.55, 0.75, 0.22 } or { 1, 1, 1, 0.16 })
    for i = 1, 3 do
      local x = cx - R - 80 + ((t * (5 + i * 3) + i * 170) % (2 * R + 160))
      love.graphics.ellipse("fill", x, cy - R + 34 + i * 30, 62 + i * 12, 12)
    end
    -- Animaux de la longue-vue, cales sur le web (scopeGroup / SCB_W / SCB_FPS) :
    -- ils vivent dans tout le paysage (0..1375), entrent par les bords du paysage,
    -- jamais en apparaissant au milieu de la lentille. Especes volantes seulement :
    -- aucun poisson, aucun animal aquatique. Tailles par espece, comme le web.
    local SW = { bat = 105, owl = 150, par = 175, blue = 58, tou = 185, hum = 80, sun = 92, ara = 150, fla = 190, mor = 70, per = 92, rou = 110, luc = 52 }
    -- Cadence web SCB_FPS divisee par 5 : le web anime 30 images par cycle,
    -- les planches console en gardent 6. A cadence egale, les ailes battaient
    -- 5 fois trop vite (retour Bebelita) ; divisee par 5, le cycle complet a
    -- la meme duree douce et naturelle que sur le web.
    local SF = { bat = 2.8, owl = 1.8, par = 2.2, blue = 2.8, tou = 1.8, hum = 3.2, sun = 2.4, ara = 4.8, fla = 3.2, mor = 4.4, per = 6, rou = 4, luc = 2.8 }
    local function scopeGroup(seed)
      local kinds
      if eve then kinds = { "owl", "bat", "bat", "rou", "rou", "luc", "luc" }
      else
        kinds = { "par", "blue", "tou", "hum", "sun", "blue", "par", "sun" }
        if DATA.clock < 176 then kinds[#kinds + 1] = "ara"; kinds[#kinds + 1] = "ara" end
        if DATA.clock > 151 and DATA.clock < 277 then kinds[#kinds + 1] = "fla"; kinds[#kinds + 1] = "mor"; kinds[#kinds + 1] = "mor" end
        if DATA.clock > 231 then kinds[#kinds + 1] = "per"; kinds[#kinds + 1] = "per" end
      end
      local pick = kinds[math.random(#kinds)]
      local cnt = ({ par = 1, blue = 2 + math.random(3) - 1, tou = 1, hum = 1 + (math.random() < 0.4 and 1 or 0),
        sun = 1 + (math.random() < 0.5 and 1 or 0), bat = 1 + math.random(3) - 1, owl = 1,
        ara = 1 + (math.random() < 0.3 and 1 or 0), fla = 2 + math.random(2) - 1, mor = 1,
        per = 2 + math.random(3) - 1, rou = 1, luc = 3 + math.random(3) - 1 })[pick]
      local spd = ({ par = 70, blue = 82, tou = 58, hum = 72, sun = 76, bat = 84, owl = 50, ara = 66, fla = 55, mor = 34, per = 80, rou = 68, luc = 24 })[pick]
      local dir = math.random() < 0.5 and 1 or -1
      local y = 0.14 + math.random() * 0.42
      local x0 = seed and math.random() * 940 or (dir > 0 and -60 or 1000)
      for i = 0, cnt - 1 do
        DATA.scopeBirds[#DATA.scopeBirds + 1] = { k = pick, dir = dir,
          wx = x0 - dir * (i * 22 + math.random() * 10), fy = y + i * 0.045 + (math.random() - 0.5) * 0.05,
          kk = 0.85 + math.random() * 0.3, v = spd * (0.9 + math.random() * 0.2),
          ph = math.random(), fade = seed and 0 or 1 }
      end
    end
    if not DATA.scopeBirds then   -- a l'ouverture : groupes deja en vol dans le paysage, en fondu doux
      DATA.scopeBirds = {}
      for _ = 1, (eve and 4 or 6) do scopeGroup(true) end
      DATA.scopeNext = 2.5
    end
    DATA.scopeNext = (DATA.scopeNext or 2.5) - dt
    if DATA.scopeNext <= 0 then
      DATA.scopeNext = 2.5 + math.random() * 3
      local groups = {}
      for _, b in ipairs(DATA.scopeBirds) do groups[b.k .. "|" .. b.dir .. "|" .. math.floor(b.fy * 4)] = true end
      local ng = 0; for _ in pairs(groups) do ng = ng + 1 end
      if ng < (eve and 4 or 6) then scopeGroup(false) end
    end
    for i = #DATA.scopeBirds, 1, -1 do
      local b = DATA.scopeBirds[i]
      b.wx = b.wx + b.dir * b.v * dt
      b.fade = math.min(1, (b.fade or 1) + dt * 0.8)
      if (b.dir > 0 and b.wx > 1020) or (b.dir < 0 and b.wx < -80) then table.remove(DATA.scopeBirds, i)
      else
        local sx = cx - R + (b.wx - mx) / crop * 2 * R
        local sy = cy - R + b.fy * 2 * R
        if sx > cx - R - 150 and sx < cx + R + 150 then
          local sheet = img("assets/scope/" .. b.k .. ".png")
          if sheet then
            local fw, fh = sheet:getWidth() / 6, sheet:getHeight()
            local fr = math.floor(t * (SF[b.k] or 12) + b.ph * 6) % 6
            local key = "scope" .. b.k .. fr
            if not npcQuads[key] then npcQuads[key] = love.graphics.newQuad(fr * fw, 0, fw, fh, sheet:getDimensions()) end
            -- taille mobile : SCB_W * (lentille mobile ~268 / 500) * k * zoom ;
            -- avec le diametre console (336) certains oiseaux etaient geants (Bebelita)
            local wdt = (SW[b.k] or 92) * (268 / 500) * (b.kk or 1) * DATA.scopeZoom
            local sc = wdt / fw
            local edge = math.max(0, math.min(1, (R - math.abs(sx - cx)) / 55 + 0.35))
            local alpha = b.fade * edge
            if b.k == "luc" then
              love.graphics.setColor(1, 0.9, 0.45, alpha * (0.35 + 0.3 * math.sin(t * 3 + b.ph * 9)))
              love.graphics.circle("fill", sx, sy + wdt * 0.15, wdt * 0.9)
            end
            love.graphics.setColor(1, 1, 1, alpha)
            love.graphics.draw(sheet, npcQuads[key], sx, sy + math.sin(t * 2.5 + b.ph * 6) * 4 * (b.kk or 1), 0, sc * b.dir, sc, fw / 2, fh / 2)
          end
        end
      end
    end
  end
  love.graphics.setStencilTest()
  local frame = img("assets/cadre_longuevue.png")
  if frame then love.graphics.setColor(1, 1, 1); love.graphics.draw(frame, cx, cy, 0, 480 / frame:getWidth(), 480 / frame:getHeight(), frame:getWidth() / 2, frame:getHeight() / 2) end
  love.graphics.setColor(1, 0.98, 0.92, 0.96); love.graphics.rectangle("fill", 24, H - 42, W - 48, 36, 18)
  love.graphics.setFont(fonts.m); love.graphics.setColor(PURPLE)
  love.graphics.printf("Joystick : regarder   L1/R1 : zoom   B : quitter", 24, H - 34, W - 48, "center")
end

function DATA.plumeHud(x, y, n)   -- Bebelita : image de la plume puis le nombre sur 5, sans le mot
  panel(x, y, 104, 42)
  local im = img("assets/spr/plume.png")
  if im then local k = 34 / im:getHeight(); love.graphics.setColor(1, 1, 1); love.graphics.draw(im, x + 12, y + 4, 0, k, k) end
  love.graphics.setFont(fonts.b); love.graphics.setColor(PURPLE)
  love.graphics.print(n .. "/5", x + 52, y + 8)
end
function DATA.heureHud()   -- en haut a droite, en face des plumes
  local w = 104; panel(W - 8 - w, 8, w, 46)
  love.graphics.setColor(PURPLE); love.graphics.setFont(fonts.s); love.graphics.printf(DATA.jourTxt(), W - 8 - w, 9, w, "center")
  love.graphics.setFont(fonts.m); love.graphics.printf(DATA.heureTxt(), W - 8 - w, 27, w, "center")
end
local function drawHud()
  local hudTop = 54
  local plein = scene == "tenue" or scene == "brico" or scene == "jouet" or scene == "shop" or scene == "mirror" or scene == "kitchen" or scene == "garden" or scene == "missions" or scene == "bag" or scene == "help" or scene == "scope" or scene == "fin" or scene == "menu" or scene == "dialog" or scene == "confirm" or scene == "games" or scene == "toys" or scene == "tel" or scene == "trouve" or scene == "colis"
  love.graphics.setFont(fonts.b)
  if not plein then DATA.plumeHud(8, 8, S.plumes) end
  if scene == "world" or scene == "inside" then DATA.heureHud() end
  if scene == "world" or scene == "inside" then
    -- nom du lieu, comme sur mobile (« La maison Ukaï », « Le ponton du Lac »…)
    local lieu = place and place.name or nil
    if not lieu then
      local bd = 75
      for _, h in ipairs(DATA.houses) do if not h.sub then local d = dist(player.x, player.y, h.door[1], h.door[2]); if d < bd then bd, lieu = d, h.name end end end
    end
    if lieu then
      hudTop = 58
      love.graphics.setFont(fonts.b)
      local tw = math.min(W - 72, fonts.b:getWidth(lieu))
      local _, lw = fonts.b:getWrap(lieu, tw)
      panel(W / 2 - tw / 2 - 18, 8, tw + 36, math.max(42, #lw * 30 + 14))
      love.graphics.setColor(PURPLE); love.graphics.printf(lieu, W / 2 - tw / 2, 15, tw, "center")
    end
    if S.chal and not isBalade() and not DATA.party then   -- Histoire : bandeau du defi, comme le web. Balade : aucun rappel a l'ecran.
      local c = S.chal
      local t = c.done and ("Défi réussi : va voir " .. DATA.CHAL_NAME[c.who] .. " !")
        or ("Défi de " .. DATA.CHAL_NAME[c.who] .. " : " .. c.nm .. " " .. math.min(c.got or 0, c.n) .. "/" .. c.n .. (DATA.chalCalm() and "" or " - " .. DATA.chalFmt(c.t or 0)))
      love.graphics.setFont(fonts.b)
      local tw = math.min(W - 72, fonts.b:getWidth(t))
      local _, cw = fonts.b:getWrap(t, tw)
      hudTop = 56 + math.max(42, #cw * 30 + 14) + 6
      panel(W / 2 - tw / 2 - 18, 56, tw + 36, math.max(42, #cw * 30 + 14))
      love.graphics.setColor(PURPLE); love.graphics.printf(t, W / 2 - tw / 2, 63, tw, "center")
    end
    -- Invite d'interaction : gros texte ecran, jamais ecrase par le zoom du monde.
    local prompt = nil
    if DATA.fly and DATA.fly.on then prompt = nil   -- en vol, aucune invite au sol
    elseif (DATA.starPrompt or 0) > 0 and not place then prompt = "A : prendre ta longue-vue !"
    elseif not place and TOOLS[tool].k == "scope" then prompt = NM.evening() and (DATA.toolT or 0) > 0 and "A : regarder les étoiles" or nil   -- quelques secondes apres avoir pris la longue-vue, puis le message s'en va
    elseif place then
      local sp = nearestSpot()   -- interaction proche d'abord : le lavabo d'Ukai n'est pas vole par la sortie
      if DATA.lieAct then prompt = nil
      elseif DATA.bathAct then prompt = DATA.bathAct.kind == "toilet" and "A : se lever" or "A : fermer l'eau"
      elseif sp and dist(sp.x, sp.y, player.x, player.y) < 64 * (place.K / 3.5) then prompt = sp.label
      elseif not place.up and dist(player.x, player.y, place.sexit[1], place.sexit[2]) < (place.id == "home" and 42 or 62) then
        prompt = place.id == "cabin" and "A : remonter sur le pont" or place.id == "kobhak" and "A : rentrer en bateau" or "A : sortir"
      elseif sp then prompt = sp.label end
    elseif fishG and fishG.kind == "fish" and (fishG.phase == "wait" or fishG.phase == "bite") then
      prompt = fishG.phase == "bite" and "Ça mord ! Appuie sur A !" or "Patience…"
    elseif DATA.crabNear() then
      local cr = DATA.crabNear()
      prompt = cr.catch and "A : dans le vert !" or TOOLS[tool].k == "basket" and "A : attraper le crabe" or "L1 / R1 : prends ton panier"
    elseif DATA.nearDoor() and not (TOOLS[tool].k == "hand" and nearestNpc(20)) then
      prompt = (DATA.party and DATA.nearDoor().id ~= "home") and "Fête sur la plage !" or (DATA.nearDoor().id == "cabanon" and not DATA.BR.openOk()) and "Atelier fermé" or ("A : entrer dans\n" .. DATA.nearDoor().name)
    elseif DATA.owlNear() and not nearestNpc(20) then prompt = "A : parler au hibou"
    elseif TOOLS[tool].k == "axe" and not DATA.BR.fall and DATA.BR.near() and not DATA.BR.isCut(DATA.BR.near()) then prompt = "A : couper du bois"
    elseif dist(241, 156, player.x, player.y) < 52 then
      prompt = "A : le potager"
    end
    local cid2, cready2 = DATA.chestNear()
    local spL2 = place and nearestSpot() or nil
    if cid2 and not (spL2 and (spL2.act == "ladderUp" or spL2.act == "ladderDown") and dist(spL2.x, spL2.y, player.x, player.y) < 64 * (place.K / 3.5)) then prompt = cready2 and "A : ouvrir le coffre" or "A : le coffre fermé" end
    if not prompt and TOOLS[tool].k == "hand" then
      local o = nearestNpc((place and 34 or 28) * (place and place.K or 1))
      if o then prompt = "A : parler à " .. (o.d.who:match("^[^,]+") or o.d.who) end
    end
    if DATA.climb or DATA.telRinging() or DATA.BR.fall then prompt = nil end
    if prompt and not (DATA.pickups and DATA.pickups[1]) then
      love.graphics.setFont(fonts.b)
      local btn = prompt:match("^([ABXY]) : ")
      local txt = btn and prompt:sub(5) or prompt
      local lines, maxw = {}, 0
      for part in (txt .. "\n"):gmatch("(.-)\n") do
        local _, pw = fonts.b:getWrap(part, 500)
        for _, ln in ipairs(pw) do lines[#lines + 1] = ln; maxw = math.max(maxw, fonts.b:getWidth(ln)) end
      end
      local tw = math.min(W - 24, maxw + (btn and 112 or 56))
      local ph = math.max(46, #lines * 30 + 16)
      local px, py = math.max(8, W / 2 - tw / 2), H - 58 - ph
      -- Myah en bas de l'ecran : l'invite passe en haut, jamais sur elle
      local sx, sy = (player.x - cam.x) * cam.zoom, (player.y - cam.y) * cam.zoom
      DATA.promptUp = math.abs(sx - W / 2) < tw / 2 + 40 and sy > py + (DATA.promptUp and -18 or 6)
      if DATA.promptUp then py = 64; if toastT > 0 and toast then local _, tl = fonts.dlg:getWrap(toast, W - 116); py = hudTop + math.max(48, #tl * 30 + 18) + 8 end end   -- sous le message, jamais dessous
      love.graphics.setColor(1, 0.98, 0.92, 0.96); love.graphics.rectangle("fill", px, py, tw, ph, 22)
      love.graphics.setColor(0.6, 0.45, 0.75); love.graphics.setLineWidth(3); love.graphics.rectangle("line", px, py, tw, ph, 22); love.graphics.setLineWidth(1)
      if btn then DATA.btnPill(px + 28, py + ph / 2, btn, 16) end
      love.graphics.setColor(PURPLE)
      for i, ln in ipairs(lines) do
        love.graphics.printf(ln, px + (btn and 56 or 18), py + 8 + (i - 1) * 30, tw - (btn and 74 or 36), "center")
      end
    end
    -- outil en main : écrit en bas seulement 5-6 s après L1/R1, puis il disparaît
    if (DATA.toolT or 0) > 0 then
      local a = math.min(1, DATA.toolT)
      local lb = TOOLS[tool].n
      love.graphics.setFont(fonts.b)
      local tw = math.min(W - 24, fonts.b:getWidth(lb) + 36)
      love.graphics.setColor(1, 0.98, 0.92, 0.92 * a); love.graphics.rectangle("fill", W / 2 - tw / 2, H - 44, tw, 34, 17)
      love.graphics.setColor(PURPLE[1], PURPLE[2], PURPLE[3], a); love.graphics.printf(lb, W / 2 - tw / 2, H - 38, tw, "center")
    end
  end
  if toastT > 0 and toast and not plein then
    -- Cadre calcule sur les vraies lignes du texte : jamais de debordement,
    -- meme pour les phrases longues de la fete (retour Bebelita).
    local _, tw2 = fonts.dlg:getWrap(toast, W - 116)
    local th = math.max(48, #tw2 * 30 + 18)
    DATA.toastBas = hudTop + th + 8   -- l'appel du telephone se met dessous
    love.graphics.setFont(fonts.dlg); panel(36, hudTop, W - 72, th); love.graphics.setColor(PURPLE); love.graphics.printf(toast, 58, hudTop + 9, W - 116, "center")
  elseif toastT > 0 and toast and (scene == "kitchen" or scene == "shop") and not (DATA.pickups and DATA.pickups[1]) then
    local _, tw3 = fonts.m:getWrap(toast, W - 164)
    local th = math.max(42, #tw3 * 25 + 16)
    love.graphics.setFont(fonts.m); panel(70, H - 66 - th, W - 140, th); love.graphics.setColor(PURPLE); love.graphics.printf(toast, 82, H - 58 - th, W - 164, "center")
  end
end

local function drawDialog()
  local d = dlg
  local showChoices = d.choices and d.i == #d.lines
  -- Boite calculee de haut en bas (retour Bebelita 2026-12-16) : nom, texte
  -- du PNJ sur ses vraies lignes, un vrai espace, puis les boutons empiles.
  -- Le texte et les boutons ne peuvent jamais se recouvrir, rien n'est coupe.
  local bw, btnH, gap = 260, 42, 8
  if showChoices then
    for _, c in ipairs(d.choices) do bw = math.max(bw, fonts.b:getWidth(c) + 56) end
    bw = math.min(bw, W - 80)
    if #d.choices > 4 then btnH, gap = 36, 6 end   -- miroir : 7 tenues, tout tient
    for _, c in ipairs(d.choices) do
      local _, cw2 = fonts.m:getWrap(c, bw - 32)
      if #cw2 > 1 then btnH = math.max(btnH, #cw2 * 25 + 16) end
    end
  end
  local _, wrapped = fonts.dlg:getWrap(d.lines[d.i] or "", W - 64)
  local textH = #wrapped * 34
  local bh = 16 + 34 + textH + 14
  if showChoices then bh = bh + 12 + #d.choices * btnH + (#d.choices - 1) * gap
  else bh = math.max(bh + 26, 168) end
  local top = H - bh - 10
  panel(14, top, W - 28, bh)
  love.graphics.setColor(0.78, 0.27, 0.48); love.graphics.setFont(fonts.b); love.graphics.print(d.who or "", 32, top + 12)
  love.graphics.setColor(PURPLE); love.graphics.setFont(fonts.dlg); love.graphics.printf(d.lines[d.i] or "", 32, top + 48, W - 64)
  if showChoices then
    local by = top + 48 + textH + 12
    for i, c in ipairs(d.choices) do
      local x, y = (W - bw) / 2, by + (i - 1) * (btnH + gap)
      love.graphics.setColor(i == d.sel and { 0.62, 0.48, 0.78 } or { 0.93, 0.88, 0.98 }); love.graphics.rectangle("fill", x, y, bw, btnH, btnH / 2)
      local cf = fonts.b:getWidth(c) <= bw - 32 and fonts.b or fonts.m
      local _, cw3 = cf:getWrap(c, bw - 32)
      love.graphics.setFont(cf)
      love.graphics.setColor(i == d.sel and { 1, 1, 1 } or PURPLE); love.graphics.printf(c, x + 16, y + (btnH - #cw3 * (cf == fonts.b and 30 or 25)) / 2, bw - 32, "center")
    end
  else
    DATA.suiteBadge(W - 14, H - 10, d.i, #d.lines)
  end
end
local function drawConfirm()
  local c = confirm; if not c then return end
  if c.no then   -- choix garder/relacher : deux gros boutons empiles, aucun texte serre
    panel(70, 92, W - 140, 264)
    love.graphics.setFont(fonts.b); love.graphics.setColor(PURPLE); love.graphics.printf(c.title, 90, 108, W - 180, "center")
    love.graphics.setColor(DATA.BTN.A); love.graphics.rectangle("fill", 110, 210, 420, 54, 27)
    love.graphics.setFont(fonts.b); love.graphics.setColor(1, 1, 1); love.graphics.printf(c.yesLabel or "A : Oui", 110, 223, 420, "center")
    love.graphics.setColor(DATA.BTN.B); love.graphics.rectangle("fill", 110, 276, 420, 54, 27)
    love.graphics.setColor(0.35, 0.25, 0.05); love.graphics.printf(c.noLabel or "B : Non", 110, 289, 420, "center")
    return
  end
  panel(50, 112, W - 100, 232)
  local _, ctw = fonts.b:getWrap(c.title, W - 140)
  love.graphics.setFont(#ctw > 2 and fonts.m or fonts.b); love.graphics.setColor(PURPLE); love.graphics.printf(c.title, 70, 130, W - 140, "center")
  if c.pay then   -- prix en image de l'objet d'echange + nombre, comme demande
    local pays = c.pay.pays or { c.pay }
    local pw = #pays > 1 and math.min(215, 530 / #pays) or 180; local totalW = #pays * pw
    for j, p in ipairs(pays) do
      local x = W / 2 - totalW / 2 + (j - 1) * pw
      local ic = img(ICON[p.k])
      if ic then local sc = math.min(38 / ic:getWidth(), 38 / ic:getHeight()); love.graphics.setColor(1, 1, 1); love.graphics.draw(ic, x + 24, 228, 0, sc, sc, ic:getWidth() / 2, ic:getHeight() / 2) end
      love.graphics.setFont(fonts.b); love.graphics.setColor(PURPLE); love.graphics.print("x" .. p.n, x + 50, 216)
      love.graphics.setFont(fonts.m); love.graphics.setColor(0.36, 0.26, 0.5); love.graphics.print("(tu as x" .. p.have .. ")", x + 88, 220)
    end
  end
  local yesLabel, noLabel = c.yesLabel or "A : Oui", c.noLabel or "B : Non"
  love.graphics.setColor(DATA.BTN.A); love.graphics.rectangle("fill", 65, 272, 250, 50, 25)
  love.graphics.setFont(fonts.b:getWidth(yesLabel) <= 234 and fonts.b or fonts.m); love.graphics.setColor(1, 1, 1); love.graphics.printf(yesLabel, 65, 284, 250, "center")
  love.graphics.setColor(DATA.BTN.B); love.graphics.rectangle("fill", 325, 272, 250, 50, 25)
  love.graphics.setFont(fonts.b:getWidth(noLabel) <= 234 and fonts.b or fonts.m); love.graphics.setColor(0.35, 0.25, 0.05); love.graphics.printf(noLabel, 325, 284, 250, "center")
end
local function checkBox(x, y, sz, done)
  love.graphics.setColor(1, 1, 1); love.graphics.rectangle("fill", x, y, sz, sz, 4)
  love.graphics.setColor(0.6, 0.45, 0.75); love.graphics.setLineWidth(2.5); love.graphics.rectangle("line", x, y, sz, sz, 4); love.graphics.setLineWidth(1)
  if done then
    love.graphics.setColor(0.2, 0.65, 0.3); love.graphics.setLineWidth(4)
    love.graphics.line(x + sz * 0.18, y + sz * 0.55, x + sz * 0.42, y + sz * 0.8, x + sz * 0.85, y + sz * 0.2)
    love.graphics.setLineWidth(1)
  end
end
-- ======================= cuisine interactive (recettes de la version web) =======================
local RECIPES = {
  { k = "gmangue", nm = "Maïmaïa", sub = "Gâteau à la mangue", img = "assets/cook/d_mm.jpg",
    need = { { "mango", 2, "Mangues : près du musée, au panier." }, { "farine", 1, "Farine : chez Kykah, contre 2 maïs du potager." }, { "sucre", 1, "Sucre : chez Kykah, contre 1 canne du potager." }, { "oeuf", 3, "Œufs : chez Kykah, contre des coquillages." }, { "epices", 1, "Épices : chez Kykah, contre des coquillages." } },
    steps = { { "Épluche la mangue", "mm1", 15, 5 }, { "Coupe la mangue en cubes", "mm2", 15, 5 }, { "Verse la farine", "mm3", 15, 5 }, { "Ajoute le sucre", "mm4", 15, 5 }, { "Ajoute les épices", "mm5", 15, 5 }, { "Casse les œufs", "mm6", 15, 5 }, { "Ajoute les morceaux de mangue", "mm7", 15, 5 }, { "Mélange la pâte", "mm8", 15, 5 }, { "Verse la pâte dans le moule", "mm9", 15, 5 }, { "Au four, ça cuit !", "mm10", 15, 5 }, { "Étale le glaçage", "mmgl", 15, 5 } } },
  { k = "gbanane", nm = "Maïbuï", sub = "Gâteau à la banane", img = "assets/cook/d_banane.jpg",
    need = { { "banana", 3, "Bananes : dans le jardin, au panier." }, { "farine", 1, "Farine : chez Kykah, contre 2 maïs du potager." }, { "sucre", 1, "Sucre : chez Kykah, contre 1 canne du potager." }, { "oeuf", 3, "Œufs : chez Kykah, contre des coquillages." }, { "epices", 1, "Épices : chez Kykah, contre des coquillages." } },
    steps = { { "Épluche la banane", "peel_b", 5 }, { "Coupe la banane en rondelles", "cut_b", 5 }, { "Verse la farine et le sucre", { "cup_f", "cup_s" }, 5 }, { "Ajoute les œufs et les épices", "bowl", 6 }, { "Mélange la pâte", "mix_b", 4 }, { "Verse la pâte dans le plat", "pour", 6 }, { "Au four, ça cuit !", "oven", 6 }, { "Étale le glaçage", "gz", 2 } } },
  { k = "tipaiki", nm = "Tipa Iki", sub = "Plantain et poisson", img = "assets/cook/d_tipa.jpg",
    need = { { "plantain", 2, "Plantain : cueille-la dans les bananiers verts, près du Poste de Soin." }, { "fish", 1, "Poisson : à la canne, depuis la plage." }, { "citron", 1, "Citron vert : chez Kykah, contre des coquillages." } },
    steps = { { "Épluche la banane plantain", "peel_p", 5 }, { "Coupe-la en rondelles", "cut_p", 5 }, { "Fais dorer les rondelles", "pan_p", 6 }, { "Fais griller le poisson", "grill_f", 6 } } },
  { k = "soupe", nm = "Uja-Jiji", sub = "Soupe de crabe", img = "assets/cook/d_soupe.jpg",
    need = { { "crab", 2, "Crabes : sur le sable, avec ton panier." }, { "patate", 1, "Patate douce : chez Kykah, contre des coquillages." }, { "taro", 1, "Igname : chez Kykah, contre des coquillages." } },
    steps = { { "Épluche et coupe les légumes", "peel_s", 5 }, { "Décortique les crabes", "crab_s", 6 }, { "Tout dans la marmite", "add_s", 6 }, { "Ça mijote doucement", "pot_s", 6 } } },
  -- les trois recettes de Nuna (ile Koala), etapes du web
  { k = "gmiel", nuna = true, nm = "Gâteau doré", sub = "Gâteau de maïs au miel", img = "assets/cook/d_gmiel.jpg",
    need = { { "mielj", 1, "" }, { "farine", 1, "" }, { "oeuf", 3, "" }, { "epices", 1, "" } },
    steps = { { "Verse le miel sur la farine", "gm_honey", 2 }, { "Casse les œufs", "gm_egg", 2 }, { "Mélange la pâte", "gm_mix", 3 }, { "Verse la pâte dans le moule", "gm_pour", 2 }, { "Cuis le gâteau", "gm_oven", 6 } } },
  { k = "barra", nuna = true, nm = "Barra-Grill", sub = "Poisson et purée violette", img = "assets/cook/d_barra.jpg",
    need = { { "fish", 1, "" }, { "patate", 1, "" }, { "laitcoco", 1, "" }, { "citronnelle", 1, "" } },
    steps = { { "Farcis le poisson à la citronnelle", "br_stuff", 2 }, { "Fais griller le barramundi", "br_pan", 6 }, { "Épluche la patate douce violette", "pv_peel", 2 }, { "Coupe-la en cubes", "pv_cut", 2 }, { "Fais cuire les cubes dans l'eau", "pv_boil", 6 }, { "Écrase la patate douce", "br_mash", 2 }, { "Ajoute le lait de coco", "pv_coco", 2 } } },
  { k = "papi", nuna = true, nm = "Papillote", sub = "Poisson, coco et riz", img = "assets/cook/d_papi.jpg",
    need = { { "fish", 1, "" }, { "citron", 1, "" }, { "laitcoco", 1, "" }, { "citronnelle", 1, "" }, { "riz", 1, "" } },
    steps = { { "Fais cuire le riz", "pp_rice", 6 }, { "Pose le poisson sur la feuille", "pp_fish", 2 }, { "Ajoute le citron et la citronnelle", "pp_lime", 2 }, { "Verse le lait de coco", "pp_coco", 2 }, { "Ferme la papillote", "pp_fold", 2 }, { "Fais griller sur les braises", "pp_grill", 6 }, { "Ouvre la papillote", "pp_open", 2 } } },
}
DATA.nRec = #RECIPES
function DATA.cookList(nuna)
  local l = {}
  for _, r in ipairs(RECIPES) do if (r.nuna or false) == (nuna or false) then l[#l + 1] = r end end
  return l
end
function DATA.cookFrames(st) return (st[3] or 1) * (type(st[2]) == "table" and #st[2] or 1) end
-- l'image avance en douceur jusqu'au geste suivant, et la derniere reste visible
function DATA.cookTick(dt)
  local g = cookG; if not g or g.phase ~= "steps" then return end
  local st = g.list[g.sel].steps[g.step]; local n = DATA.cookFrames(st)
  local goal = g.taps / 3 * (n - 1)
  g.fr = math.min(goal, (g.fr or 0) + dt * math.max(4, n * 0.9))
  if g.taps >= 3 and g.fr >= goal then
    g.hold = (g.hold or 0.7) - dt
    if g.hold <= 0 then g.hold, g.fr, g.taps, g.step = nil, 0, 0, g.step + 1; g.cookNext(g) end
  end
end
cookG = nil
local function recipeReady(r)
  for _, nd in ipairs(r.need) do if inv(nd[1]) < nd[2] then return false, nd end end
  return true
end
startKitchen = function(who)
  cookG = { sel = 1, phase = "choose", step = 1, taps = 0, t = 0, fr = 0, nuna = who == "nuna", list = DATA.cookList(who == "nuna") }
  cookG.cookNext = function(g)
    local r = g.list[g.sel]
    if g.step > #r.steps then
      for _, nd in ipairs(r.need) do S.inv[nd[1]] = inv(nd[1]) - nd[2] end
      give(r.k); DATA.got(r.k); if DATA.cookWant == r.k then DATA.cookWant = nil end; saveGame(); g.phase = "done"; g.t = 0; tone(4)
    end
  end
  scene = "kitchen"
end
cookPress = function(b)
  local g = cookG; if not g then scene = backScene(); return end
  if b == "b" or b == "start" then
    if g.phase == "steps" then g.phase = "choose"; say("On reprendra la recette plus tard.", 2.5)
    elseif g.phase == "missing" then g.phase = "choose"
    else cookG = nil; scene = backScene() end
    return
  end
  if g.phase == "missing" then
    -- Bebelita : simplement le message, et on encourage a regarder la liste
    -- de courses du bloc-notes (R2 l'ouvre directement, onglet Courses).
    if b == "righttrigger" then DATA.nbTab = "c"; DATA.nbScroll = 0; cookG = nil; scene = "missions"
    elseif b == "a" then g.phase = "choose" end
    return
  end
  if g.phase == "choose" then
    if b == "dpleft" then g.sel = (g.sel - 2) % #g.list + 1; tone(1)
    elseif b == "dpright" then g.sel = g.sel % #g.list + 1; tone(1)
    elseif b == "dpup" or b == "dpdown" then g.sel = (g.sel + 1) % #g.list + 1; tone(1)
    elseif b == "a" then
      local r = g.list[g.sel]
      if recipeReady(r) then g.phase = "steps"; g.step = 1; g.taps = 0; g.t = 0; g.fr, g.hold = 0, nil; tone(2)
      else DATA.cookWant = r.k; g.phase = "missing"; tone(5) end
    end
  elseif g.phase == "steps" and b == "a" then
    local r = g.list[g.sel]
    if g.taps < 3 then g.taps = g.taps + 1; tone(1 + g.taps) end   -- la suite vient toute seule (DATA.cookTick)
  elseif g.phase == "done" and b == "a" then g.phase = "choose" end
end
local function drawKitchen()
  local g = cookG; if not g then return end
  local r = g.list[g.sel]
  panel(36, 22, W - 72, H - 44)
  love.graphics.setFont(fonts.l); love.graphics.setColor(0.78, 0.27, 0.48)
  love.graphics.printf(g.nuna and "La cuisine de Nuna" or "La cuisine", 36, 30, W - 72, "center")
  if g.phase == "choose" then
    -- Bebelita : simplifie, 4 grandes cartes lisibles, aucun detail qui
    -- chevauche. Le detail des ingredients vit dans le bloc-notes.
    for i, rec in ipairs(g.list) do
      local cx = 52 + ((i - 1) % 2) * 276
      local cy = 92 + math.floor((i - 1) / 2) * 152
      love.graphics.setColor(i == g.sel and { 0.91, 0.86, 0.98 } or { 1, 0.99, 0.95 })
      love.graphics.rectangle("fill", cx, cy, 260, 140, 16)
      love.graphics.setColor(i == g.sel and { 0.62, 0.48, 0.78 } or { 0.85, 0.8, 0.9 })
      love.graphics.setLineWidth(i == g.sel and 4 or 2)
      love.graphics.rectangle("line", cx, cy, 260, 140, 16); love.graphics.setLineWidth(1)
      local ic = img(rec.img)
      if ic then
        local sc = math.min(72 / ic:getWidth(), 72 / ic:getHeight())
        love.graphics.setColor(1, 1, 1)
        love.graphics.draw(ic, cx + 48, cy + 52, 0, sc, sc, ic:getWidth() / 2, ic:getHeight() / 2)
      end
      love.graphics.setFont(fonts.b:getWidth(rec.nm) <= 156 and fonts.b or fonts.m); love.graphics.setColor(PURPLE)
      love.graphics.printf(rec.nm, cx + 92, cy + 14, 158, "left")
      love.graphics.setFont(fonts.m); love.graphics.setColor(0.36, 0.26, 0.5)
      love.graphics.printf(rec.sub, cx + 92, cy + 46, 158, "left")
      local ready = recipeReady(rec)
      love.graphics.setColor(ready and { 0.82, 0.95, 0.84 } or { 0.95, 0.9, 0.98 })
      love.graphics.rectangle("fill", cx + 16, cy + 100, 228, 30, 15)
      love.graphics.setFont(fonts.m)
      love.graphics.setColor(ready and { 0.15, 0.5, 0.22 } or { 0.45, 0.32, 0.6 })
      love.graphics.printf(ready and "Prêt à cuisiner !" or "Pas encore prêt", cx + 16, cy + 104, 228, "center")
    end
    love.graphics.setFont(fonts.m); love.graphics.setColor(0.5, 0.4, 0.6)
    love.graphics.printf("Flèches : recette    A : cuisiner    B : sortir", 36, H - 56, W - 72, "center")
  elseif g.phase == "missing" then
    local im = img(r.img)
    if im then
      local sc = math.min(170 / im:getWidth(), 150 / im:getHeight())
      love.graphics.setColor(1, 1, 1)
      love.graphics.draw(im, W / 2, 168, 0, sc, sc, im:getWidth() / 2, im:getHeight() / 2)
    end
    love.graphics.setFont(fonts.l); love.graphics.setColor(PURPLE)
    love.graphics.printf("Il manque des ingrédients", 36, 258, W - 72, "center")
    love.graphics.setFont(fonts.b); love.graphics.setColor(0.36, 0.26, 0.5)
    love.graphics.printf("Regarde ta liste de courses\ndans le bloc-notes,\npuis reviens cuisiner !", 36, 310, W - 72, "center")
    love.graphics.setFont(fonts.m); love.graphics.setColor(0.5, 0.4, 0.6)
    love.graphics.printf("R2 : liste de courses    A : autre recette", 36, H - 56, W - 72, "center")
  elseif g.phase == "steps" then
    -- l'etape en plein ecran, avec sa vraie image du web qui avance a chaque appui
    local st = r.steps[g.step]
    local n = st[3] or 1
    local fr = math.min(DATA.cookFrames(st) - 1, math.floor((g.fr or 0) + 0.02))
    local name = type(st[2]) == "table" and st[2][math.floor(fr / n) + 1] or st[2]
    fr = fr % n
    local im = img("assets/cook/" .. name .. ".jpg")
    love.graphics.setFont(fonts.m); love.graphics.setColor(0.5, 0.4, 0.6)
    love.graphics.printf(r.nm .. "  —  Étape " .. g.step .. "/" .. #r.steps, 36, 74, W - 72, "center")
    if im then
      local cols = st[4] or n   -- bande, ou grille (Maïmaïa animee)
      local fw, fh = im:getWidth() / cols, im:getHeight() / math.ceil(n / cols)
      DATA.cookQ = DATA.cookQ or love.graphics.newQuad(0, 0, 1, 1, 1, 1)
      DATA.cookQ:setViewport((fr % cols) * fw, math.floor(fr / cols) * fh, fw, fh, im:getDimensions())
      local sc = math.min(420 / fw, 240 / fh)
      love.graphics.setColor(1, 1, 1)
      love.graphics.draw(im, DATA.cookQ, W / 2, 228, 0, sc, sc, fw / 2, fh / 2)
      local mix = (g.fr or 0) - math.floor(g.fr or 0)
      if n <= 3 and mix > 0.03 and fr < n - 1 then   -- peu d'images : fondu doux de l'une a l'autre
        DATA.cookQ:setViewport(((fr + 1) % cols) * fw, math.floor((fr + 1) / cols) * fh, fw, fh, im:getDimensions())
        love.graphics.setColor(1, 1, 1, mix)
        love.graphics.draw(im, DATA.cookQ, W / 2, 228, 0, sc, sc, fw / 2, fh / 2)
        love.graphics.setColor(1, 1, 1)
      end
    end
    love.graphics.setFont(fonts.l); love.graphics.setColor(PURPLE)
    love.graphics.printf(st[1], 56, 356, W - 112, "center")
    for i = 1, 3 do
      love.graphics.setColor(i <= g.taps and { 0.4, 0.78, 0.45 } or { 0.88, 0.85, 0.92 })
      love.graphics.circle("fill", W / 2 - 34 + (i - 1) * 34, 410, 11)
    end
    love.graphics.setFont(fonts.m); love.graphics.setColor(0.5, 0.4, 0.6)
    love.graphics.printf("Appuie 3 fois sur A !    B : arrêter la recette", 36, H - 56, W - 72, "center")
  else
    local im = img(r.img)
    if im then
      local bob = math.sin(g.t * 6) * 3
      local sc = math.min(220 / im:getWidth(), 200 / im:getHeight())
      love.graphics.setColor(1, 1, 1)
      love.graphics.draw(im, W / 2, 210 + bob, 0, sc, sc, im:getWidth() / 2, im:getHeight() / 2)
      love.graphics.setColor(1, 1, 1, 0.75)
      for i = 1, 3 do love.graphics.circle("fill", W / 2 - 40 + i * 32 + math.sin(g.t * 3 + i) * 4, 96 - ((g.t * 22 + i * 9) % 26), 6) end
    end
    love.graphics.setFont(fonts.l); love.graphics.setColor(0.2, 0.6, 0.3)
    love.graphics.printf("Bravo, c'est prêt !", 56, 330, W - 112, "center")
    love.graphics.setFont(fonts.b); love.graphics.setColor(PURPLE)
    love.graphics.printf(r.nm .. " est dans ton sac.", 56, 376, W - 112, "center")
    love.graphics.setFont(fonts.m); love.graphics.setColor(0.5, 0.4, 0.6)
    love.graphics.printf("A : autre recette    B : sortir", 36, H - 56, W - 72, "center")
  end
end
DATA.RECIPES = RECIPES
function DATA.dishNeeds()   -- ce que demandent les missions en cours
  local agg = {}
  local function ad(t) for k, n in pairs(t or {}) do agg[k] = math.max(agg[k] or 0, n) end end
  for _, id in ipairs(QUEST_ORDER) do if S.quest[id] == "active" or (not isBalade() and id == currentQuest()) then ad(needOf(questNpc(id))) end end
  if isBalade() then for _, x in ipairs(DATA.sideBaladeList()) do ad(DATA.SIDE_REQ[x].need) end
  else local q = DATA.sideCur(); if q and DATA.sideState().active then ad(q.need) end end
  return agg
end
local function drawMissions()
  -- bloc-notes mobile : carnet dessiné, intercalaires Courses/Quêtes/Recettes à droite
  DATA.nbTab = DATA.nbTab or "q"; DATA.nbScroll = DATA.nbScroll or 0
  love.graphics.setColor(0.16, 0.12, 0.24, 0.55); love.graphics.rectangle("fill", 0, 0, W, H)
  local bg = img("assets/ui/bloc/carnet3_" .. DATA.nbTab .. ".png")
  if bg then love.graphics.setColor(1, 1, 1); love.graphics.draw(bg, 138, 0, 0, 365 / bg:getWidth(), 480 / bg:getHeight()) end
  local tabY = { c = 54, q = 150, r = 243 }
  -- onglet actif : bout creme qui depasse a droite, aucun contour violet
  -- (Bebelita : pareil que le sac, pas de cadre de selection)
  love.graphics.setColor(0.35, 0.22, 0.1, 0.25)
  love.graphics.rectangle("fill", 498, tabY[DATA.nbTab] + 3, 20, 76, 8)
  love.graphics.setColor(1, 0.98, 0.92, 0.97)
  love.graphics.rectangle("fill", 496, tabY[DATA.nbTab], 20, 76, 8)
  local x0, w0 = 196, 262
  local rows = {}
  if DATA.nbTab == "q" then
    love.graphics.setFont(fonts.l); love.graphics.setColor(0.35, 0.22, 0.1)
    love.graphics.printf(isBalade() and "Coups de main" or "Mes quêtes", x0, 62, w0, "center")
    if isBalade() then
      love.graphics.setFont(fonts.m); love.graphics.printf("Rien d'obligatoire !", x0, 100, w0, "center")
    end
    local cur = currentQuest()
    if DATA.feteOn and DATA.feteOn() and DATA.balFeteShort then rows[#rows + 1] = { done = false, cur = false, title = "Fête du Cygne", needs = {}, text = DATA.balFeteShort() } end
    for _, id in ipairs(QUEST_ORDER) do
      local n = questNpc(id)
      if not isBalade() or S.quest[id] then
        local done = S.quest[id] == "done"
        local who = (n.who:match("^[^,]+") or n.who)
        local st = done and "terminé !" or (id == cur and not isBalade()) and "à faire" or isBalade() and "coup de main" or "plus tard"
        local needs = {}
        for k, need in pairs(needOf(n)) do needs[#needs + 1] = { k, math.min(inv(k), need), need } end
        table.sort(needs, function(a, b) return a[1] < b[1] end)
        rows[#rows + 1] = { done = done, cur = id == cur and not isBalade(), title = who .. " : " .. st, needs = needs }
      end
    end
    if S.chal then
      local c = S.chal
      rows[#rows + 1] = { done = c.done, cur = not c.done and not isBalade(), title = "Défi de " .. DATA.CHAL_NAME[c.who], needs = { { c.k, math.min(c.got or 0, c.n), c.n } } }
    end
    if isBalade() then
      -- Seulement les services acceptes, aucun surlignage pressant.
      for _, idx in ipairs(DATA.sideBaladeList()) do
        local sr = DATA.SIDE_REQ[idx]
        local needs = {}
        for k, need in pairs(sr.need) do needs[#needs + 1] = { k, math.min(inv(k), need), need } end
        rows[#rows + 1] = { done = false, cur = false, title = "Petit service : " .. sr.who, needs = needs }
      end
    else
      local sr = DATA.sideCur()
      if sr then
        local needs = {}
        for k, need in pairs(sr.need) do needs[#needs + 1] = { k, math.min(inv(k), need), need } end
        rows[#rows + 1] = { done = false, cur = DATA.sideState().active, title = "Petite demande : " .. sr.who, needs = needs }
      elseif DATA.sideOn() and (DATA.sideState().today or 0) >= 2 then
        rows[#rows + 1] = { done = true, title = "Demandes du jour : fait !", needs = {}, text = "Reviens demain, un habitant aura un petit service à te demander." }
      end
    end
    DATA.KO.notes(rows); DATA.BR.notes(rows)
    if #rows == 0 then rows[1] = { title = "Promène-toi librement !", needs = {}, text = "Si un habitant te demande un coup de main, tu pourras dire oui ou non." } end
  elseif DATA.nbTab == "c" then
    love.graphics.setFont(fonts.l); love.graphics.setColor(0.35, 0.22, 0.1)
    love.graphics.printf("Mes courses", x0, 62, w0, "center")
    local agg = {}
    for _, id in ipairs(QUEST_ORDER) do
      local n = questNpc(id)
      if S.quest[id] == "active" or (not isBalade() and id == currentQuest()) then
        for k, need in pairs(needOf(n)) do agg[k] = math.max(agg[k] or 0, need) end
      end
    end
    if isBalade() then
      for _, idx in ipairs(DATA.sideBaladeList()) do
        for k, need in pairs(DATA.SIDE_REQ[idx].need) do agg[k] = math.max(agg[k] or 0, need) end
      end
    else
      local sr2 = DATA.sideCur()
      if sr2 and DATA.sideState().active then
        for k, need in pairs(sr2.need) do agg[k] = math.max(agg[k] or 0, need) end
      end
    end
    if DATA.cookWant then
      for _, rec in ipairs(RECIPES) do
        if rec.k == DATA.cookWant then
          for _, nd in ipairs(rec.need) do agg[nd[1]] = math.max(agg[nd[1]] or 0, nd[2]) end
        end
      end
    end
    if agg.gmangue and inv("gmangue") < agg.gmangue then
      agg.gmangue = nil
      for _, nd in ipairs({ { "mango", 2 }, { "farine", 1 }, { "sucre", 1 }, { "oeuf", 3 }, { "epices", 1 } }) do agg[nd[1]] = math.max(agg[nd[1]] or 0, nd[2]) end
    end
    local keys = {}
    for k in pairs(agg) do keys[#keys + 1] = k end
    table.sort(keys)
    for _, k in ipairs(keys) do rows[#rows + 1] = { done = inv(k) >= agg[k], title = ITEM[k], needs = { { k, math.min(inv(k), agg[k]), agg[k] } } } end
    if #rows == 0 then rows[1] = { title = "Rien à acheter !", needs = {}, text = "Ta liste de courses est vide. Va te promener !" } end
  else
    -- Bebelita (2026-12-17) : une seule recette a la fois, tres lisible.
    -- Grande image du plat, tres grosses icones espacees, nom court et
    -- compte en gros caracteres, coche verte quand c'est complet.
    love.graphics.setFont(fonts.l); love.graphics.setColor(0.35, 0.22, 0.1)
    love.graphics.printf("Mes recettes", x0, 50, w0, "center")
    DATA.nbRecipe = math.max(1, math.min(#RECIPES, DATA.nbRecipe or 1))
    local rec = RECIPES[DATA.nbRecipe]
    local dish = img(rec.img)
    if dish then
      local sc = math.min(66 / dish:getWidth(), 66 / dish:getHeight())
      love.graphics.setColor(1, 1, 1)
      love.graphics.draw(dish, x0 + 34, 122, 0, sc, sc, dish:getWidth() / 2, dish:getHeight() / 2)
    end
    love.graphics.setFont(fonts.l); love.graphics.setColor(0.62, 0.24, 0.42)
    love.graphics.printf(rec.nm, x0 + 70, 92, w0 - 70, "center")
    love.graphics.setFont(fonts.m:getWidth(rec.sub) <= w0 - 72 and fonts.m or fonts.s); love.graphics.setColor(0.35, 0.22, 0.1)
    love.graphics.printf(rec.sub, x0 + 70, 132, w0 - 70, "center")
    -- fleches de page dessinees (aucun glyphe incertain) et numero 1/4
    love.graphics.setColor(0.62, 0.48, 0.78)
    love.graphics.polygon("fill", x0 + 4, 166, x0 + 22, 154, x0 + 22, 178)
    love.graphics.polygon("fill", x0 + w0 - 4, 166, x0 + w0 - 22, 154, x0 + w0 - 22, 178)
    love.graphics.setFont(fonts.b); love.graphics.setColor(0.35, 0.22, 0.1)
    love.graphics.printf(DATA.nbRecipe .. " / " .. #RECIPES, x0, 152, w0, "center")
    local short = { mango = "Mangue", farine = "Farine", sucre = "Sucre", oeuf = "Œufs",
      epices = "Épices", banana = "Banane", plantain = "Plantain", fish = "Poisson",
      citron = "Citron", crab = "Crabe", patate = "Patate", taro = "Igname",
      laitcoco = "Lait coco", mielj = "Miel", riz = "Riz", citronnelle = "Citronnelle" }
    local rowH = #rec.need <= 3 and 62 or 46
    local y = #rec.need <= 3 and 190 or 182
    local ready = true
    for _, nd in ipairs(rec.need) do
      local got = math.min(inv(nd[1]), nd[2])
      local done = got >= nd[2]
      if not done then ready = false end
      local ic = img(ICON[nd[1]])
      if ic then
        local sz = rowH - 8
        local sc = math.min(sz / ic:getWidth(), sz / ic:getHeight())
        love.graphics.setColor(1, 1, 1)
        love.graphics.draw(ic, x0 + 30, y + rowH / 2, 0, sc, sc, ic:getWidth() / 2, ic:getHeight() / 2)
      end
      local nm = short[nd[1]] or ITEM[nd[1]]
      love.graphics.setFont(fonts.b:getWidth(nm) <= 92 and fonts.b or fonts.m)
      love.graphics.setColor(0.29, 0.17, 0.07)
      love.graphics.print(nm, x0 + 58, y + rowH / 2 - 15)
      love.graphics.setFont(fonts.b)
      love.graphics.setColor(done and { 0.15, 0.55, 0.22 } or { 0.62, 0.24, 0.42 })
      love.graphics.printf(got .. " / " .. nd[2], x0 + w0 - 98, y + rowH / 2 - 15, 64, "right")
      if done then
        love.graphics.setColor(0.2, 0.65, 0.28); love.graphics.setLineWidth(5)
        love.graphics.line(x0 + w0 - 28, y + rowH / 2, x0 + w0 - 20, y + rowH / 2 + 8, x0 + w0 - 6, y + rowH / 2 - 10)
        love.graphics.setLineWidth(1)
      end
      love.graphics.setColor(0.85, 0.72, 0.55, 0.55)
      love.graphics.line(x0 + 8, y + rowH - 2, x0 + w0 - 8, y + rowH - 2)
      y = y + rowH
    end
    love.graphics.setFont(fonts.m)
    love.graphics.setColor(ready and { 0.15, 0.55, 0.22 } or { 0.5, 0.4, 0.6 })
    love.graphics.printf(ready and "Prêt à cuisiner !" or "Flèches : autre recette", x0, 414, w0, "center")
    love.graphics.setColor(1, 0.98, 0.92, 0.96); love.graphics.rectangle("fill", 24, H - 42, W - 48, 36, 18)
    love.graphics.setFont(fonts.m); love.graphics.setColor(PURPLE)
    love.graphics.printf("L1/R1 : onglet   Flèches : recette   B : fermer", 24, H - 34, W - 48, "center")
    return
  end
  local per = DATA.nbTab == "c" and 5 or 4
  DATA.nbScroll = math.max(0, math.min(math.max(0, #rows - per), DATA.nbScroll))
  local y = isBalade() and DATA.nbTab == "q" and 134 or 112
  for ri = DATA.nbScroll + 1, math.min(#rows, DATA.nbScroll + per) do
    local row = rows[ri]
    if row.cur then love.graphics.setColor(0.91, 0.86, 0.98, 0.85); love.graphics.rectangle("fill", x0 - 6, y - 4, w0 + 12, 62, 12) end
    local case = img(row.done and "assets/ui/bloc/case_ok.png" or "assets/ui/bloc/case.png")
    if case then love.graphics.setColor(1, 1, 1); love.graphics.draw(case, x0, y, 0, 28 / case:getWidth(), 28 / case:getHeight()) end
    -- titre entier dans la page, jamais de debordement (ex. Professeur Lulia)
    local tf = fonts.b
    if tf:getWidth(row.title) > w0 - 36 then tf = fonts.m end
    if tf:getWidth(row.title) > w0 - 36 then tf = fonts.s end
    love.graphics.setFont(tf); love.graphics.setColor(row.done and { 0.45, 0.45, 0.5 } or { 0.29, 0.17, 0.07 })
    love.graphics.print(row.title, x0 + 36, y, 0, math.min(1, (w0 - 36) / math.max(1, tf:getWidth(row.title))), 1)
    if row.text then
      love.graphics.setFont(fonts.m); love.graphics.setColor(0.35, 0.22, 0.1)
      love.graphics.printf(row.text, x0 + 36, y + 30, w0 - 36)
    else
      local nx = x0 + 36
      love.graphics.setFont(fonts.m)
      for _, nd in ipairs(row.needs) do
        local ic = img(ICON[nd[1]])
        if ic then local sc = math.min(18 / ic:getWidth(), 18 / ic:getHeight()); love.graphics.setColor(1, 1, 1); love.graphics.draw(ic, nx + 9, y + 44, 0, sc, sc, ic:getWidth() / 2, ic:getHeight() / 2) end
        love.graphics.setColor(nd[2] >= nd[3] and { 0.2, 0.6, 0.3 } or { 0.35, 0.22, 0.1 })
        love.graphics.print(nd[2] .. "/" .. nd[3], nx + 19, y + 32)
        nx = nx + 44
      end
    end
    y = y + 66
  end
  if #rows > per then
    love.graphics.setFont(fonts.b); love.graphics.setColor(0.35, 0.22, 0.1)
    DATA.scrollArrows(x0 + w0 / 2, 404)
  end
  love.graphics.setColor(1, 0.98, 0.92, 0.96); love.graphics.rectangle("fill", 24, H - 42, W - 48, 36, 18)
  love.graphics.setFont(fonts.m); love.graphics.setColor(PURPLE)
  love.graphics.printf("L1/R1 : onglet   Flèches : lire   B : fermer", 24, H - 34, W - 48, "center")
end


local function drawBag()
  -- nouveau sac mobile : fond dessiné par section, intercalaires à droite,
  -- poches cousues, badge xN ; L1/R1 change d'onglet, flèches choisissent
  local secs = {
    { id = "fruits", items = { "banana", "mango", "coconut", "patate", "gingembre", "arachide", "taro", "mais", "plantain", "csucre" } },
    { id = "poissons", items = { "fish" } },
    { id = "coquillages", items = { "shell", "crab", "perle", "n_corail", "n_fleur", "n_perle", "n_or", "n_cygne", "br_jonc", "br_coq", "br_cygne" } },
    { id = "plantes", items = { "flower", "camomille", "menthe", "citronnelle", "sd_patate", "sd_gingembre", "sd_arachide", "sd_taro", "sd_mais", "sd_csucre", "aloe", "sd_citronnelle", "sd_aloe" } },
    { id = "insectes", items = { "butterfly" } },
    { id = "bocaux", items = {} },
    { id = "friand", items = {} },
    { id = "epicerie", items = { "farine", "sucre", "oeuf", "epices", "citron", "ticket", "laitcoco", "riz", "mielj" } },
    { id = "plats", items = { "gmangue", "gbanane", "tipaiki", "soupe", "gmiel", "barra", "papi" } },
  }
  DATA.bagSec = math.max(1, math.min(9, DATA.bagSec or 1))
  local sec = secs[DATA.bagSec]
  DATA.bagSel = math.max(1, math.min(math.max(1, #sec.items), DATA.bagSel or 1))
  love.graphics.setColor(0.16, 0.12, 0.24, 0.55); love.graphics.rectangle("fill", 0, 0, W, H)
  local bg = img("assets/ui/sac2/sac_" .. sec.id .. ".png")
  if bg then love.graphics.setColor(1, 1, 1); love.graphics.draw(bg, 158, 0, 0, 324 / bg:getWidth(), 480 / bg:getHeight()) end
  -- onglets bien lisibles : pas de compteur dessus ; celui qui est ouvert sort du sac, en plus grand
  local tabY = { 22.2, 28.97, 35.94, 42.8, 49.58, 56.54, 63.31, 70.18, 77.05 }
  if bg then
    local kx, ky = bg:getWidth() / 324, bg:getHeight() / 480
    local ty = tabY[DATA.bagSec] * 4.8
    DATA.bagQ = DATA.bagQ or {}
    local q = DATA.bagQ[DATA.bagSec] or love.graphics.newQuad(289 * kx, ty * ky, 27 * kx, 27 * ky, bg:getWidth(), bg:getHeight()); DATA.bagQ[DATA.bagSec] = q
    love.graphics.setColor(1, 0.98, 0.92); love.graphics.rectangle("fill", 442, ty - 7, 50, 43, 10)
    love.graphics.setColor(1, 1, 1); love.graphics.draw(bg, q, 447, ty - 5, 0, 1.45 / kx, 1.45 / ky)
    love.graphics.setColor(0.54, 0.39, 0.83); love.graphics.setLineWidth(3); love.graphics.rectangle("line", 442, ty - 7, 50, 43, 10); love.graphics.setLineWidth(1)
  end
  local tit = img("assets/ui/sac2/poche_" .. sec.id .. "_titre.png")
  if tit then love.graphics.setColor(1, 1, 1); love.graphics.draw(tit, 205, 100, 0, 193 / tit:getWidth(), 40 / tit:getHeight()) end
  if #sec.items == 0 then
    love.graphics.setFont(fonts.b); love.graphics.setColor(0.35, 0.22, 0.1)
    love.graphics.printf("Rien ici pour\nle moment.", 205, 190, 193, "center")
  end
  local row0 = math.max(0, math.floor((DATA.bagSel - 1) / 3) - 1)
  for vi = 1, 6 do
    local i = row0 * 3 + vi
    local k = sec.items[i]
    if k then
      local c, r = (vi - 1) % 3, math.floor((vi - 1) / 3)
      local x, y = 205 + c * 66, 146 + r * 68
      local poche = img(inv(k) > 0 and ("assets/ui/sac2/poche_" .. sec.id .. ".png") or "assets/ui/sac2/poche_vide.png")
      if poche then love.graphics.setColor(1, 1, 1); love.graphics.draw(poche, x, y, 0, 62 / poche:getWidth(), 63 / poche:getHeight()) end
      local ic = img(ICON[k])
      if ic then
        local sc = math.min(50 / ic:getWidth(), 50 / ic:getHeight())
        love.graphics.setColor(1, 1, 1, inv(k) > 0 and 1 or 0.38)
        love.graphics.draw(ic, x + 31, y + 27, 0, sc, sc, ic:getWidth() / 2, ic:getHeight() / 2)
      end
      love.graphics.setColor(1, 0.98, 0.92, inv(k) > 0 and 0.97 or 0.75)
      love.graphics.circle("fill", x + 50, y + 50, 11)
      love.graphics.setColor(0.48, 0.29, 0.14, inv(k) > 0 and 1 or 0.55); love.graphics.setLineWidth(2)
      love.graphics.circle("line", x + 50, y + 50, 11); love.graphics.setLineWidth(1)
      love.graphics.setFont(fonts.s); love.graphics.setColor(0.35, 0.22, 0.1, inv(k) > 0 and 1 or 0.6)
      love.graphics.printf(inv(k), x + 35, y + 42, 30, "center")
      if i == DATA.bagSel then
        love.graphics.setColor(0.54, 0.39, 0.83); love.graphics.setLineWidth(4)
        love.graphics.rectangle("line", x - 2, y - 2, 66, 67, 10); love.graphics.setLineWidth(1)
      end
    end
  end
  if #sec.items > 6 then
    love.graphics.setFont(fonts.b); love.graphics.setColor(0.35, 0.22, 0.1)
    DATA.scrollArrows(301, 294)
  end
  local sel = sec.items[DATA.bagSel]
  if sel then
    love.graphics.setFont(fonts.b); love.graphics.setColor(0.29, 0.17, 0.07)
    love.graphics.printf(ITEM[sel] .. "  x" .. inv(sel), 190, 309, 223, "center")
  end
DATA.plumeHud(8, 10, S.plumes)
  DATA.telIcon(82, 215, 96)
  love.graphics.setColor(1, 0.98, 0.92); love.graphics.rectangle("fill", 10, 276, 144, 34, 17)
  love.graphics.setColor(0.54, 0.39, 0.83); love.graphics.setLineWidth(2); love.graphics.rectangle("line", 10, 276, 144, 34, 17); love.graphics.setLineWidth(1)
  DATA.btnPill(29, 293, "X", 12)
  love.graphics.setFont(fonts.m); love.graphics.setColor(PURPLE); love.graphics.printf("téléphone", 44, 293 - fonts.m:getHeight() / 2, 104, "center")
  love.graphics.setColor(1, 0.98, 0.92, 0.96); love.graphics.rectangle("fill", 24, H - 42, W - 48, 36, 18)
  love.graphics.setFont(fonts.m); love.graphics.setColor(PURPLE)
  love.graphics.printf("L1/R1 : onglet   Flèches : choisir   B : fermer", 24, H - 34, W - 48, "center")
end

local function drawMenu(title, items)
  local step = #items > 9 and 30 or #items > 6 and 36 or 42
  local top = #items > 9 and 18 or #items > 6 and 34 or 80
  panel(150, top, 340, 76 + #items * step)
  love.graphics.setFont(fonts.l); love.graphics.setColor(PURPLE); love.graphics.printf(title, 150, top + 10, 340, "center")
  love.graphics.setFont(fonts.m)
  for i, it in ipairs(items) do
    local y = top + 66 + (i - 1) * step
    if i == menuSel then love.graphics.setColor(0.91, 0.86, 0.98); love.graphics.rectangle("fill", 175, y - 5, 290, step - 6, 14) end
    love.graphics.setColor(PURPLE); love.graphics.printf(it, 150, y, 340, "center")
  end
end

function DATA.toyMenu(title, sel)
  local IC = { "mem", "ryt", "paint", "puz", "sol", "morp", "p4", "oie", "dam", "prof" }
  local G = WAVE.GAMES; local cw, ch, x0, y0, vh = 178, 124, 53, 72, 326
  panel(36, 10, 568, 460)
  love.graphics.setFont(fonts.l); love.graphics.setColor(PURPLE); love.graphics.printf(title, 36, 18, 568, "center")
  local row = math.floor((sel - 1) / 3); local maxs = math.max(0, math.ceil(#G / 3) * ch - vh)
  local want = math.max(0, math.min(maxs, row * ch - (vh - ch) / 2))
  local now = love.timer.getTime(); local dt = math.min(0.05, now - (DATA.toyT or now)); if now - (DATA.toyT or 0) > 0.5 then DATA.toyS = want end
  DATA.toyT = now; DATA.toyS = (DATA.toyS or want) + (want - (DATA.toyS or want)) * math.min(1, dt * 12)
  local k = love.graphics.getWidth() / W
  love.graphics.setScissor(40 * k, y0 * k, 560 * k, vh * k)
  for i, g in ipairs(G) do
    local x, y = x0 + (i - 1) % 3 * cw, y0 + 4 + math.floor((i - 1) / 3) * ch - DATA.toyS
    local on = i == sel; local s = on and 1 + 0.03 * math.sin(now * 5) or 0.9
    love.graphics.setColor(on and { 0.91, 0.86, 0.98 } or { 1, 1, 1, 0.75 }); love.graphics.rectangle("fill", x + 4, y, cw - 8, ch - 8, 16)
    if on then love.graphics.setColor(0.95, 0.6, 0.15); love.graphics.setLineWidth(4); love.graphics.rectangle("line", x + 4, y, cw - 8, ch - 8, 16); love.graphics.setLineWidth(1) end
    love.graphics.setColor(1, 1, 1)
    if IC[i] == "prof" then
      local im = img("assets/npc3/maman.png"); local cx, cy = x + cw / 2, y + ch / 2 - 4
      for j, c in ipairs({ { 0.98, 0.72, 0.8 }, { 0.66, 0.82, 0.98 } }) do local px = cx + (j == 1 and -22 or 22); love.graphics.setColor(c[1], c[2], c[3]); love.graphics.circle("fill", px, cy - 16, 15 * s); love.graphics.arc("fill", px, cy + 32, 27 * s, math.pi, 2 * math.pi) end
    else
      local im = img("assets/ui/mm/" .. IC[i] .. ".png")
      if im then local q = math.min(140 / im:getWidth(), 98 / im:getHeight()) * s; love.graphics.draw(im, x + cw / 2, y + ch / 2 - 4, 0, q, q, im:getWidth() / 2, im:getHeight() / 2) end
    end
  end
  love.graphics.setScissor()
  love.graphics.setFont(fonts.b); love.graphics.setColor(PURPLE); love.graphics.printf(G[sel] and G[sel].n or "", 36, 404, 568, "center")
  love.graphics.setFont(fonts.s); love.graphics.setColor(0.5, 0.4, 0.6); love.graphics.printf("Flèches : choisir    A : jouer    B : fermer", 36, 440, 568, "center")
end

local function drawHelp()
  panel(56, 16, 528, 448)
  love.graphics.setFont(fonts.b); love.graphics.setColor(PURPLE); love.graphics.printf("Les touches", 56, 30, 528, "center")
  local rows = { { { .88, .3, .3 }, "A", "Parler, agir, valider" }, { { .95, .8, .25 }, "B", "Courir (garder appuyé), retour" }, { { .35, .75, .4 }, "Y", "Sac à dos et téléphone" }, { { .35, .55, .9 }, "X", "Carte de l'île" } }
  for i, r in ipairs(rows) do
    local y = 76 + (i - 1) * 34
    love.graphics.setColor(r[1]); love.graphics.circle("fill", 104, y + 11, 13)
    love.graphics.setColor(r[2] == "B" and { 0.35, 0.25, 0.05 } or { 1, 1, 1 }); love.graphics.printf(r[2], 91, y, 26, "center")
    love.graphics.setColor(PURPLE); love.graphics.print(r[3], 132, y)
  end
  love.graphics.setFont(fonts.m); love.graphics.setColor(PURPLE)
  love.graphics.print("L1 / R1 : changer d'outil", 92, 218)
  love.graphics.print("Main libre, panier, filet, canne, hache", 92, 244)
  love.graphics.print("L2 : sac       R2 : bloc-notes", 92, 274)
  love.graphics.print("START : menu, puis Sauvetage si coincée", 92, 302)
  love.graphics.print("SELECT : aide des touches", 92, 328)
  love.graphics.print("Panier : fruits, fleurs, crabes", 92, 358)
  love.graphics.print("Filet : papillons   Canne : pêche   Hache : bois", 92, 384)
  DATA.btnPill(104, 427, "A", 13)
  love.graphics.setFont(fonts.m); love.graphics.setColor(0.36, 0.26, 0.5)
  love.graphics.print("revoir le tuto des touches", 132, 416)
end

local function drawFight()
  local g = fishG; if not g then return end
  -- gros bouton rond jaune/orange en bas à droite, comme le mobile
  local held = holdA()
  love.graphics.setColor(0, 0, 0, 0.25); love.graphics.circle("fill", W - 62, H - 104, 44)
  love.graphics.setColor(held and { 0.72, 0.2, 0.2 } or DATA.BTN.A); love.graphics.circle("fill", W - 62, H - 108, 42)   -- A rouge, comme sa console
  love.graphics.setColor(1, 1, 1); love.graphics.setLineWidth(4); love.graphics.circle("line", W - 62, H - 108, 42); love.graphics.setLineWidth(1)
  love.graphics.setFont(fonts.l); love.graphics.printf("A", W - 92, H - 126, 60, "center")
  love.graphics.setColor(1, 0.98, 0.92, 0.96); love.graphics.rectangle("fill", W - 152, H - 58, 140, 36, 18)
  love.graphics.setColor(0.6, 0.45, 0.75); love.graphics.setLineWidth(3); love.graphics.rectangle("line", W - 152, H - 58, 140, 36, 18); love.graphics.setLineWidth(1)
  love.graphics.setColor(0.29, 0.17, 0.07); love.graphics.setFont(fonts.m)
  love.graphics.printf(g.phase == "bite" and "Ça mord !" or "Garde appuyé", W - 152, H - 51, 140, "center")   -- pastille entiere dans l'ecran, texte jamais coupe
  if g.phase ~= "fight" then return end
  local F = g.F
  -- tube vertical à droite : zone verte 70% en bas, rouge en haut (mobile)
  local tx, ty, tw, th = W - 128, 84, 46, 220
  if F.mode == "pull" then tx = tx + math.sin(love.timer.getTime() * 40) * 2 end
  love.graphics.setColor(0.86, 0.24, 0.27, 0.85); love.graphics.rectangle("fill", tx, ty, tw, th * 0.3, 18)
  love.graphics.setColor(0.04, 0.27, 0.39, 0.75); love.graphics.rectangle("fill", tx, ty + th * 0.3, tw, th * 0.7, 18)
  love.graphics.setColor(0.43, 0.88, 0.51, F.T <= 0.7 and 0.95 or 0.55)
  love.graphics.rectangle("fill", tx + 3, ty + th * 0.3 + 3, tw - 6, th * 0.7 - 6, 15)
  local fi = img(g.kind == "fish" and ("assets/spr/" .. (g.k or "fishA0") .. ".png") or ICON.crab)
  if fi then local k = math.min(34 / fi:getWidth(), 34 / fi:getHeight()); love.graphics.setColor(1, 1, 1); love.graphics.draw(fi, tx + tw / 2, ty + th * 0.65, 0, k, k, fi:getWidth() / 2, fi:getHeight() / 2) end
  love.graphics.setColor(1, 1, 1, 0.9); love.graphics.setLineWidth(3); love.graphics.rectangle("line", tx, ty, tw, th, 18); love.graphics.setLineWidth(1)
  -- marqueur de tension blanc bordé rose
  local my = ty + th - math.min(1, F.T) * th
  love.graphics.setColor(1, 1, 1); love.graphics.rectangle("fill", tx - 3, my - 5, tw + 6, 10, 5)
  love.graphics.setColor(0.91, 0.37, 0.59); love.graphics.setLineWidth(2); love.graphics.rectangle("line", tx - 3, my - 5, tw + 6, 10, 5); love.graphics.setLineWidth(1)
  -- tube fin de progression orange/jaune
  love.graphics.setColor(0.04, 0.27, 0.39, 0.75); love.graphics.rectangle("fill", tx + tw + 8, ty, 14, th, 7)
  love.graphics.setColor(1, 0.7, 0.28); love.graphics.rectangle("fill", tx + tw + 10, ty + th - F.prog * (th - 4) - 2, 10, F.prog * (th - 4), 5)
  love.graphics.setColor(1, 1, 1, 0.9); love.graphics.setLineWidth(3); love.graphics.rectangle("line", tx + tw + 8, ty, 14, th, 7); love.graphics.setLineWidth(1)
  -- étiquette crème à gauche, gros texte
  local lbl = F.mode == "pull" and (g.kind == "fish" and "Il tire fort !\nLâche A !" or "Il pince !\nLâche A !") or "Il est fatigué !\nGarde A appuyé"
  love.graphics.setColor(F.mode == "pull" and { 1, 0.88, 0.86, 0.97 } or { 1, 0.99, 0.96, 0.97 })
  love.graphics.rectangle("fill", tx - 244, ty + 74, 232, 72, 14)
  love.graphics.setColor(F.mode == "pull" and { 0.78, 0.27, 0.48 } or { 0.48, 0.29, 0.14 }); love.graphics.setLineWidth(3)
  love.graphics.rectangle("line", tx - 244, ty + 74, 232, 72, 14); love.graphics.setLineWidth(1)
  love.graphics.setColor(0.29, 0.17, 0.07); love.graphics.setFont(fonts.b)
  love.graphics.printf(lbl, tx - 236, ty + 82, 216, "center")
end

local function drawMemory()
  love.graphics.clear(0.55, 0.68, 0.45)
  local g = memG
  if g.mode == "who" then
    love.graphics.setFont(fonts.l); love.graphics.setColor(1, 1, 1)
    love.graphics.printf("Memory", 0, 22, W, "center")
    love.graphics.setFont(fonts.b)
    love.graphics.printf("Avec qui veux-tu jouer ?", 0, 66, W, "center")
    local cards = {
      { t = "Solo", d = "Tranquille, à ton rythme", img = "assets/memory/dos1.jpg" },
      { t = "À deux", d = "Chacune son tour", img = "assets/memory/face_coco.jpg" },
      { t = "À trois", d = "Trois joueuses ensemble", img = "assets/memory/face_flamant.jpg" },
      { t = "Avec Lila", d = "Elle joue avec toi, en douceur", img = "assets/npc3/lila.png" },
    }
    for i, c in ipairs(cards) do
      local x, y, cw, ch = 22 + (i - 1) * 152, 112, 140, 252
      love.graphics.setColor(1, 0.98, 0.92, i == g.sel and 0.98 or 0.75)
      love.graphics.rectangle("fill", x, y, cw, ch, 18)
      if i == g.sel then love.graphics.setColor(0.98, 0.75, 0.2); love.graphics.setLineWidth(5)
        love.graphics.rectangle("line", x, y, cw, ch, 18); love.graphics.setLineWidth(1) end
      local im = img(c.img)
      if im then
        local k = math.min(104 / im:getWidth(), 118 / im:getHeight())
        love.graphics.setColor(1, 1, 1)
        love.graphics.draw(im, x + cw / 2, y + 72, 0, k, k, im:getWidth() / 2, im:getHeight() / 2)
      end
      love.graphics.setColor(0.42, 0.25, 0.55); love.graphics.setFont(fonts.m)
      love.graphics.printf(c.t, x + 4, y + 142, cw - 8, "center")
      love.graphics.setFont(fonts.s)
      love.graphics.printf(c.d, x + 10, y + 178, cw - 20, "center")
    end
    love.graphics.setFont(fonts.m); love.graphics.setColor(1, 1, 1)
    love.graphics.printf("Flèches : choisir   A : c'est parti !   B : quitter", 0, H - 34, W, "center")
    return
  end
  if g.mode == "pick" then
    love.graphics.setFont(fonts.l); love.graphics.setColor(1, 1, 1)
    love.graphics.printf("Memory", 0, 22, W, "center")
    love.graphics.setFont(fonts.b)
    love.graphics.printf(#g.names == 0 and "Qui joue en premier ?" or #g.names == 1 and "Qui joue en deuxième ?" or "Qui joue en troisième ?", 0, 68, W, "center")
    if #g.names > 0 then
      love.graphics.setFont(fonts.m)
      love.graphics.printf(table.concat(g.names, "   •   "), 0, 104, W, "center")
    end
    local items = memEntries(g)
    for i, it in ipairs(items) do
      local y = 138 + (i - 1) * 46
      if y > H - 86 then break end
      love.graphics.setColor(1, 0.98, 0.92, i == g.sel and 0.98 or 0.72)
      love.graphics.rectangle("fill", 130, y, 380, 40, 14)
      if i == g.sel then
        local col = MEM_COL[#g.names + 1]
        love.graphics.setColor(col[1], col[2], col[3]); love.graphics.setLineWidth(4)
        love.graphics.rectangle("line", 130, y, 380, 40, 14); love.graphics.setLineWidth(1)
        love.graphics.circle("fill", 156, y + 20, 10)
      end
      love.graphics.setFont(fonts.b); love.graphics.setColor(it.plus and { 0.78, 0.27, 0.48 } or { 0.42, 0.25, 0.55 })
      love.graphics.printf(it.t, 176, y + 7, 300, it.plus and "center" or "left")
      if it.tag then love.graphics.setFont(fonts.s); love.graphics.setColor(0.78, 0.27, 0.48)
        love.graphics.printf(it.tag, 356, y + 11, 142, "right") end
    end
    love.graphics.setFont(fonts.m); love.graphics.setColor(1, 1, 1)
    love.graphics.printf("Flèches : choisir   A : valider   B : retour", 0, H - 34, W, "center")
    return
  end
  if g.mode == "robotlvl" then
    love.graphics.setFont(fonts.l); love.graphics.setColor(1, 1, 1)
    love.graphics.printf("Memory avec Lila", 0, 22, W, "center")
    love.graphics.setFont(fonts.b)
    love.graphics.printf("Comment Lila se souvient-elle ?", 0, 68, W, "center")
    local im = img("assets/npc3/lila.png")
    if im then
      local k = 120 / im:getHeight()
      love.graphics.setColor(1, 1, 1)
      love.graphics.draw(im, W / 2, 168, 0, k, k, im:getWidth() / 2, im:getHeight() / 2)
    end
    for i, R in ipairs(MEM_ROB) do
      local x, y, cw, ch = 42 + (i - 1) * 192, 238, 172, 128
      love.graphics.setColor(1, 0.98, 0.92, i == g.sel and 0.98 or 0.72)
      love.graphics.rectangle("fill", x, y, cw, ch, 18)
      if i == g.sel then love.graphics.setColor(0.95, 0.45, 0.6); love.graphics.setLineWidth(5)
        love.graphics.rectangle("line", x, y, cw, ch, 18); love.graphics.setLineWidth(1) end
      love.graphics.setColor(0.42, 0.25, 0.55); love.graphics.setFont(fonts.m)
      love.graphics.printf(R.n, x + 6, y + 18, cw - 12, "center")
      love.graphics.setFont(fonts.s)
      love.graphics.printf(R.d, x + 12, y + 72, cw - 24, "center")
    end
    love.graphics.setFont(fonts.m); love.graphics.setColor(1, 1, 1)
    love.graphics.printf("Flèches : choisir   A : valider   B : retour", 0, H - 34, W, "center")
    return
  end
  if g.mode == "deck" then
    love.graphics.setFont(fonts.l); love.graphics.setColor(1, 1, 1)
    love.graphics.printf("Memory", 0, 26, W, "center")
    love.graphics.setFont(fonts.m); love.graphics.printf("Choisis tes cartes", 0, 72, W, "center")
    for i, D in ipairs(DATA.MEM_DECK) do
      local x, y, cw, ch = 62 + (i - 1) * 188, 128, 148, 156
      local im = img(D.d)
      love.graphics.setColor(1, 1, 1)
      if im then love.graphics.draw(im, x, y, 0, cw / im:getWidth(), ch / im:getHeight()) end
      if i == g.sel then love.graphics.setColor(0.98, 0.75, 0.2); love.graphics.setLineWidth(5)
        love.graphics.rectangle("line", x - 4, y - 4, cw + 8, ch + 8, 12); love.graphics.setLineWidth(1) end
      local mini = img(D.f and D.f .. "0.jpg" or "assets/memory/face_coco.jpg")
      love.graphics.setColor(1, 1, 1)
      if mini then love.graphics.draw(mini, x + 92, y + 98, 0, 66 / mini:getWidth(), 70 / mini:getHeight()) end
      love.graphics.setFont(fonts.b); love.graphics.printf(D.n, x - 20, y + ch + 22, cw + 40, "center")
    end
    love.graphics.setFont(fonts.m)
    love.graphics.printf("Flèches : choisir   A : valider   B : retour", 0, H - 34, W, "center")
    return
  end
  if g.mode == "level" then
    love.graphics.setFont(fonts.l); love.graphics.setColor(1, 1, 1)
    love.graphics.printf("Memory", 0, 26, W, "center")
    love.graphics.setFont(fonts.m)
    love.graphics.printf(g.robotLvl and "Choisis le nombre de cartes" or "Choisis ton niveau", 0, 72, W, "center")
    for i, L in ipairs(MEM_LVL) do
      local x, y, cw, ch = 62 + (i - 1) * 188, 118, 148, 156
      local im = img((g.deck or 1) > 1 and DATA.MEM_DECK[g.deck].d or "assets/memory/" .. L.dos .. ".jpg")
      love.graphics.setColor(1, 1, 1)
      if im then love.graphics.draw(im, x, y, 0, cw / im:getWidth(), ch / im:getHeight()) end
      if i == g.sel then love.graphics.setColor(0.98, 0.75, 0.2); love.graphics.setLineWidth(5)
        love.graphics.rectangle("line", x - 4, y - 4, cw + 8, ch + 8, 12); love.graphics.setLineWidth(1) end
      love.graphics.setColor(1, 1, 1); love.graphics.setFont(fonts.b)
      love.graphics.printf(L.n, x - 20, y + ch + 14, cw + 40, "center")
      love.graphics.setFont(fonts.m)
      love.graphics.printf(L.pairs .. " paires", x - 20, y + ch + 48, cw + 40, "center")
    end
    love.graphics.setFont(fonts.m); love.graphics.setColor(1, 1, 1)
    love.graphics.printf("Flèches : choisir   A : jouer   B : retour", 0, H - 34, W, "center")
    return
  end
  local n = #g.players
  local chipW = n == 1 and 300 or n == 2 and 240 or 196
  local x0c = (W - (n * chipW + (n - 1) * 12)) / 2
  for i, pl in ipairs(g.players) do
    local x = x0c + (i - 1) * (chipW + 12)
    love.graphics.setColor(1, 0.98, 0.92, i == g.turn and g.pairs < g.total and 0.98 or 0.68)
    love.graphics.rectangle("fill", x, 6, chipW, 40, 20)
    if i == g.turn and g.pairs < g.total then
      love.graphics.setColor(pl.col[1], pl.col[2], pl.col[3]); love.graphics.setLineWidth(4)
      love.graphics.rectangle("line", x, 6, chipW, 40, 20); love.graphics.setLineWidth(1)
    end
    love.graphics.setColor(pl.col[1], pl.col[2], pl.col[3])
    love.graphics.circle("fill", x + 24, 26, 11)
    love.graphics.setColor(0.42, 0.25, 0.55); love.graphics.setFont(fonts.b)
    DATA.fitLine(pl.name .. " : " .. pl.score, x + 42, 13, chipW - 54)
  end
  local rows = math.ceil(#g.cards / g.cols)
  local cw = g.cols == 6 and 80 or (rows == 3 and 104 or 84)
  local ch = cw * 1.05
  local gap = 8
  local x0 = (W - (g.cols * cw + (g.cols - 1) * gap)) / 2
  local y0 = 54 + (356 - (rows * ch + (rows - 1) * gap)) / 2
  for i = 1, #g.cards do
    local c, r = (i - 1) % g.cols, math.floor((i - 1) / g.cols)
    local x, y = x0 + c * (cw + gap), y0 + r * (ch + gap)
    local shown = g.found[i] or g.open[1] == i or g.open[2] == i
    local D = DATA.MEM_DECK[g.deck or 1]
    local im = img(D.f and (shown and D.f .. (g.cards[i] - 1) .. ".jpg" or D.d) or "assets/memory/" .. (shown and ("face_" .. MEM_IMG[g.cards[i]]) or g.dos) .. ".jpg")
    love.graphics.setColor(1, 1, 1, g.found[i] and 0.8 or 1)
    if im then love.graphics.draw(im, x, y, 0, cw / im:getWidth(), ch / im:getHeight()) else love.graphics.rectangle("fill", x, y, cw, ch, 10) end
    if i == g.sel and g.pairs < g.total then
      local col = g.players[g.turn].col
      love.graphics.setColor(col[1], col[2], col[3]); love.graphics.setLineWidth(4)
      love.graphics.rectangle("line", x - 2, y - 2, cw + 4, ch + 4, 8); love.graphics.setLineWidth(1)
    end
  end
  love.graphics.setFont(fonts.m); love.graphics.setColor(1, 1, 1)
  if g.pairs == g.total then
    local best, winners = -1, {}
    for _, pl in ipairs(g.players) do if pl.score > best then best = pl.score end end
    for _, pl in ipairs(g.players) do if pl.score == best then winners[#winners + 1] = pl.name end end
    local msg = n == 1 and ("Bravo ! Toutes les paires en " .. g.moves .. " coups !")
      or #winners > 1 and ("Égalité, bravo à toutes : " .. table.concat(winners, " et ") .. " !")
      or ("Bravo " .. winners[1] .. " ! Et bravo à toutes !")
    local _, ln = fonts.b:getWrap(msg, 460)
    local lh = fonts.b:getHeight(); local bh = #ln * lh + 62; local by = 242 - bh / 2   -- le cadre grandit avec le texte
    love.graphics.setColor(1, 0.98, 0.92, 0.96); love.graphics.rectangle("fill", 70, by, 500, bh, 22)
    love.graphics.setColor(0.98, 0.75, 0.2); love.graphics.setLineWidth(4)
    love.graphics.rectangle("line", 70, by, 500, bh, 22); love.graphics.setLineWidth(1)
    love.graphics.setColor(0.42, 0.25, 0.55); love.graphics.setFont(fonts.b)
    love.graphics.printf(msg, 90, by + 14, 460, "center")
    love.graphics.setFont(fonts.m)
    love.graphics.printf("A : rejouer   B : quitter", 86, by + bh - 38, 468, "center")
  else
    local cur = g.players[g.turn]
    DATA.fitLine(cur.robot and "À Lila… elle réfléchit doucement" or ("À toi, " .. cur.name .. " !   A : retourner   B : quitter"), 10, H - 28, W - 20, "center", fonts.m)
  end
end

local function drawRythme()
  local bg = img("assets/piano/bg.jpg")
  love.graphics.setColor(1, 1, 1); if bg then love.graphics.draw(bg, 0, 0, 0, W / bg:getWidth(), H / bg:getHeight()) else love.graphics.clear(0.8, 0.78, 0.95) end
  local g = rytG
  local msg = g.mode == "show" and "Écoute Kykah…" or g.mode == "play" and "À toi ! Répète avec A B Y X" or (g.win and "Bravo ! +2 coquillages et 1 perle" or "Oups ! Tu as retenu " .. (#g.seq - 1) .. " notes")
  panel(120, 20, 400, 40); love.graphics.setFont(fonts.m); love.graphics.setColor(PURPLE); love.graphics.printf(msg, 120, 31, 400, "center")
  local P = { { W / 2, 150 }, { W / 2 + 120, 250 }, { W / 2 - 120, 250 }, { W / 2, 350 } }
  local L = { "A", "B", "Y", "X" }
  for i = 1, 4 do
    local lit = g.lit == i and g.litT > 0
    local sh = img("assets/spr/shell" .. (i - 1) .. ".png")
    love.graphics.setColor(RYT_COL[i][1], RYT_COL[i][2], RYT_COL[i][3], lit and 1 or 0.55); love.graphics.circle("fill", P[i][1], P[i][2], lit and 52 or 44)
    if sh then local k = 60 / sh:getWidth(); love.graphics.setColor(1, 1, 1); love.graphics.draw(sh, P[i][1], P[i][2], 0, k, k, sh:getWidth() / 2, sh:getHeight() / 2) end
    love.graphics.setColor(1, 1, 1); love.graphics.setFont(fonts.b); love.graphics.printf(L[i], P[i][1] - 20, P[i][2] + 26, 40, "center")
  end
  love.graphics.setColor(1, 0.98, 0.92, 0.94); love.graphics.rectangle("fill", W / 2 - 150, H - 44, 300, 36, 18); love.graphics.setFont(fonts.m); love.graphics.setColor(PURPLE); love.graphics.printf("Série : " .. #g.seq .. " / 8      B : quitter", W / 2 - 150, H - 37, 300, "center")
end

local function drawPiano()
  local g = pianoG
  local bg = img("assets/piano/bg.jpg")
  love.graphics.setColor(1, 1, 1)
  if bg then love.graphics.draw(bg, 0, 0, 0, W / bg:getWidth(), H / bg:getHeight()) else love.graphics.clear(0.8, 0.78, 0.95) end
  local LX = { 220, 293, 366, 439 }
  local HY, SP = 380, 260
  for i = 1, 4 do love.graphics.setColor(1, 1, 1, 0.22); love.graphics.rectangle("fill", LX[i] - 30, 0, 60, HY) end
  local lia = img("assets/piano/ligne.png"); love.graphics.setColor(1, 1, 1)
  if lia then love.graphics.draw(lia, 180, HY - 8, 0, 300 / lia:getWidth(), 16 / lia:getHeight()) end
  for _, n in ipairs(g.notes) do
    local y = HY - (n.t - g.t) * SP
    if n.d > 0 and not n.miss then
      local yE = HY - (n.t + n.d - g.t) * SP
      if g.t <= n.t + n.d then
        local yh = math.min(y, HY)
        love.graphics.setColor(LANE_COL[n.l][1], LANE_COL[n.l][2], LANE_COL[n.l][3], n.hold and 1 or 0.8)
        love.graphics.rectangle("fill", LX[n.l] - 9, yE, 18, math.max(0, yh - yE), 8)
        if not n.hit or n.hold then local leaf = img("assets/piano/n" .. (n.l - 1) .. ".png"); if leaf then love.graphics.setColor(1, 1, 1); love.graphics.draw(leaf, LX[n.l] - 22, yh - 24, 0, 44 / leaf:getWidth(), 48 / leaf:getHeight()) end end
      end
    elseif not n.hit and not n.miss and y > -40 and y < HY + 30 then
      local leaf = img("assets/piano/n" .. (n.l - 1) .. ".png")
      love.graphics.setColor(1, 1, 1); if leaf then love.graphics.draw(leaf, LX[n.l] - 22, y - 24, 0, 44 / leaf:getWidth(), 48 / leaf:getHeight()) end
    end
  end
  local pi = img("assets/piano/piano.png")
  love.graphics.setColor(1, 1, 1); if pi then love.graphics.draw(pi, 170, H - 104, 0, 300 / pi:getWidth(), 100 / pi:getHeight()) end
  local BL = { "A", "B", "Y", "X" }
  for i = 1, 4 do
    if g.flash[i] > 0 or g.held[i] then love.graphics.setColor(1, 1, 1, 0.55); love.graphics.rectangle("fill", LX[i] - 30, H - 84, 60, 60, 12) end
    love.graphics.setColor(PURPLE); love.graphics.setFont(fonts.m); love.graphics.printf(BL[i], LX[i] - 20, H - 26, 40, "center")
  end
  love.graphics.setFont(fonts.m)
  for _, e in ipairs(g.fx) do love.graphics.setColor(0.8, 0.55, 0.1, e.a); love.graphics.printf(e.txt, LX[e.l] - 50, HY - 50 - (1 - e.a) * 30, 100, "center") end
  love.graphics.setColor(PURPLE); love.graphics.printf(g.song.n .. "    Score " .. g.score .. "   combo " .. g.combo, 0, 10, W, "center")
  local ko = img("assets/piano/ko_danse.png")
  if ko then love.graphics.setColor(1, 1, 1); love.graphics.draw(ko, 520, 60 + math.sin(love.timer.getTime() * 5) * 4, 0, 100 / ko:getHeight(), 100 / ko:getHeight()) end
  if g.t < 0 then love.graphics.setFont(fonts.l); love.graphics.printf("Prête ?", 0, 200, W, "center") end
  if g.done then
    panel(170, 150, 300, 170); love.graphics.setFont(fonts.l); love.graphics.setColor(PURPLE); love.graphics.printf("Bravo !", 170, 166, 300, "center")
    local on, off = img("assets/piano/st_on.png"), img("assets/piano/st_off.png")
    for i = 1, 3 do local s = i <= g.stars and on or off; if s then love.graphics.setColor(1, 1, 1); love.graphics.draw(s, 215 + (i - 1) * 75, 210, 0, 56 / s:getWidth(), 56 / s:getWidth()) end end
    love.graphics.setFont(fonts.m); love.graphics.printf("Score " .. g.score .. "     A : continuer", 170, 288, 300, "center")
  end
end

local function drawTitle()
  -- Menu visuel de la V web (Bebelita) : carte turquoise sur la carte de
  -- l'ile, cygne royal, « Mes parties » en cartes blanches. Histoire :
  -- dessin de la plume + nombre. Balade : juste date et heure de
  -- sauvegarde (horloge de la console). Aucun texte qui deborde.
  local bg = img("assets/map.jpg")
  love.graphics.setColor(1, 1, 1); if bg then love.graphics.draw(bg, 0, 0, 0, W / bg:getWidth(), H / bg:getHeight()) else love.graphics.clear(0.05, 0.45, 0.55) end
  love.graphics.setColor(0.04, 0.35, 0.45, 0.45); love.graphics.rectangle("fill", 0, 0, W, H)
  love.graphics.setColor(0.42, 0.84, 0.82, 0.90); love.graphics.rectangle("fill", 64, 14, 512, 452, 26)
  love.graphics.setColor(1, 1, 1, 0.55); love.graphics.setLineWidth(3); love.graphics.rectangle("line", 64, 14, 512, 452, 26); love.graphics.setLineWidth(1)
  local sw = img("assets/load/swan_royal.png")
  if sw then local h = 74; love.graphics.setColor(1, 1, 1, 0.92); love.graphics.draw(sw, W / 2, 24 + math.sin(love.timer.getTime() * 1.4) * 3, 0, h / sw:getHeight(), h / sw:getHeight(), sw:getWidth() / 2, 0) end
  love.graphics.setFont(fonts.xl)
  love.graphics.setColor(0.11, 0.54, 0.58); love.graphics.printf("Swaalia", 2, 94, W, "center")
  love.graphics.setColor(1, 1, 1); love.graphics.printf("Swaalia", 0, 90, W, "center")
  love.graphics.setFont(fonts.m); love.graphics.setColor(0.05, 0.36, 0.40); love.graphics.printf("L'Île du Cygne", 0, 142, W, "center")
  love.graphics.setFont(fonts.m); love.graphics.printf("Mes parties", 100, 170, 440, "left")
  local plume = img("assets/spr/plume.png")
  for i = 1, 4 do
    local s0 = slots[i]
    local y = 198 + (i - 1) * 56
    love.graphics.setColor(1, 1, 1, s0 and (i == titleSel and 0.97 or 0.72) or 0.42)
    love.graphics.rectangle("fill", 100, y, 440, 50, 16)
    if i == titleSel then love.graphics.setColor(0.78, 0.27, 0.48); love.graphics.setLineWidth(4)
    else love.graphics.setColor(0.11, 0.54, 0.58, s0 and 0.9 or 0.55); love.graphics.setLineWidth(2.5) end
    love.graphics.rectangle("line", 100, y, 440, 50, 16); love.graphics.setLineWidth(1)
    if s0 then love.graphics.setColor(1, 0.48, 0.66) else love.graphics.setColor(0.61, 0.81, 0.82) end
    love.graphics.circle("fill", 128, y + 25, 17)
    love.graphics.setColor(1, 1, 1); love.graphics.setFont(fonts.m)
    love.graphics.printf(s0 and tostring(i) or "+", 111, y + 14, 34, "center")
    if not s0 then
      love.graphics.setColor(0.05, 0.36, 0.40); love.graphics.setFont(fonts.m)
      love.graphics.printf("Nouvelle partie", 156, y + 14, 360, "left")
    else
      local name = s0.name or "Myah"
      love.graphics.setFont(fonts.m)
      while #name > 1 and fonts.m:getWidth(name) > 190 do name = name:sub(1, -2) end
      love.graphics.setColor(0.05, 0.36, 0.40); love.graphics.printf(name, 156, y + 4, 200, "left")
      love.graphics.setFont(fonts.s); love.graphics.setColor(0.08, 0.40, 0.43)
      love.graphics.printf(s0.mode == "balade" and "Balade" or "Histoire", 156, y + 28, 160, "left")
      if s0.mode == "balade" then
        -- juste la date et l'heure de sauvegarde (horloge console)
        local ts = s0.savedAt or slotTimes[i]
        love.graphics.setFont(fonts.s); love.graphics.setColor(0.05, 0.36, 0.40)
        if ts and ts > 0 then
          love.graphics.printf(os.date("%d/%m/%Y", ts), 376, y + 4, 150, "right")
          love.graphics.printf(os.date("%H:%M", ts), 376, y + 26, 150, "right")
        else
          love.graphics.printf("—", 376, y + 14, 150, "right")
        end
      else
        -- dessin de la plume du jeu, nombre a cote, rien d'autre
        if plume then local h = 44; love.graphics.setColor(1, 1, 1); love.graphics.draw(plume, 440, y + 3, 0, h / plume:getHeight(), h / plume:getHeight()) end
        love.graphics.setFont(fonts.b); love.graphics.setColor(0.05, 0.36, 0.40)
        love.graphics.printf((s0.plumes or 0) .. "/5", 470, y + 11, 60, "left")
      end
    end
  end
  DATA.btnBadge(238, 440, "A", 14)
  love.graphics.setFont(fonts.s); love.graphics.setColor(0.05, 0.36, 0.40)
  love.graphics.printf("choisir", 258, 430, 160, "left")
end

local function drawMode()
  local bg = img("assets/load/bg.jpg")
  love.graphics.setColor(1, 1, 1); if bg then love.graphics.draw(bg, 0, 0, 0, W / bg:getWidth(), H / bg:getHeight()) else love.graphics.clear(0.75, 0.7, 0.92) end
  love.graphics.setFont(fonts.l); love.graphics.setColor(PURPLE); love.graphics.printf("Comment veux-tu jouer ?", 0, 46, W, "center")
  local cards = {
    { t = "Histoire", d = { "L'histoire de Gaïkin,", "des missions,", "5 plumes à retrouver." } },
    { t = "Balade", d = { "Promenade libre :", "cueillir, pêcher,", "cuisiner, sans obligation." } },
  }
  for i, c in ipairs(cards) do
    local x = i == 1 and 52 or 340
    love.graphics.setColor(1, 0.97, 0.9, i == MODE.sel and 0.97 or 0.65)
    love.graphics.rectangle("fill", x, 130, 248, 220, 22)
    if i == MODE.sel then love.graphics.setColor(0.6, 0.45, 0.75); love.graphics.setLineWidth(4); love.graphics.rectangle("line", x, 130, 248, 220, 22); love.graphics.setLineWidth(1) end
    love.graphics.setColor(0.78, 0.27, 0.48); love.graphics.setFont(fonts.l); love.graphics.printf(c.t, x, 152, 248, "center")
    love.graphics.setColor(PURPLE); love.graphics.setFont(fonts.m)
    for j, l in ipairs(c.d) do love.graphics.printf(l, x + 10, 212 + (j - 1) * 34, 228, "center") end
  end
  love.graphics.setFont(fonts.m); love.graphics.setColor(PURPLE)
  love.graphics.printf("Flèches : choisir    A : c'est parti !    B : retour", 0, H - 56, W, "center")
  love.graphics.setFont(fonts.m)
  love.graphics.printf("Tu pourras changer de mode dans le menu START.", 0, H - 30, W, "center")
end
local function drawName()
  love.graphics.clear(0.86, 0.82, 0.95); local g = nameG
  love.graphics.setFont(fonts.m); love.graphics.setColor(PURPLE); love.graphics.printf("Comment t'appelles-tu ?", 0, 30, W, "center")
  panel(140, 66, 360, 44); love.graphics.setFont(fonts.l); love.graphics.setColor(PURPLE); love.graphics.printf(g.txt .. (math.floor(love.timer.getTime() * 2) % 2 == 0 and "_" or " "), 140, 70, 360, "center")
  love.graphics.setFont(fonts.m)
  for r = 1, 4 do
    local chars = utf8chars(KB[r])
    for c = 1, 10 do
      local x, y = 95 + (c - 1) * 46, 140 + (r - 1) * 50
      local sel = g.r == r and g.c == c
      love.graphics.setColor(sel and { 0.62, 0.48, 0.78 } or { 1, 0.97, 0.9 }); love.graphics.rectangle("fill", x, y, 40, 40, 10)
      love.graphics.setColor(sel and { 1, 1, 1 } or PURPLE); love.graphics.printf(chars[c] or "", x, y + 6, 40, "center")
    end
  end
  for c = 1, 2 do
    local sel = g.r == 5 and ((c == 1 and g.c <= 5) or (c == 2 and g.c > 5))
    local x = c == 1 and 95 or 325
    love.graphics.setColor(c == 2 and (sel and { 0.2, 0.62, 0.32 } or { 0.78, 0.92, 0.76 }) or sel and { 0.62, 0.48, 0.78 } or { 1, 0.97, 0.9 }); love.graphics.rectangle("fill", x, 345, 220, 42, 12)
    love.graphics.setColor(sel and { 1, 1, 1 } or PURPLE); love.graphics.printf(c == 1 and "Effacer" or "C'est parti !", x, 352, 220, "center")
  end
  love.graphics.setFont(fonts.m); love.graphics.setColor(PURPLE); love.graphics.printf("Flèches : choisir    A : écrire    B : effacer    START : valider", 0, H - 32, W, "center")
end

function love.draw()
  love.graphics.setFont(fonts.m)
  if scene == "title" then drawTitle(); if DATA.boxLast then DATA.boxDraw() end
  elseif scene == "mode" then drawMode()
  elseif scene == "name" then drawName()
  elseif scene == "coloring" then WAVE.drawColoring()
  elseif scene == "mirror" then WAVE.drawMirror()
  elseif scene == "map" then WAVE.drawMap()
  elseif scene == "nature" then WAVE.drawNature()
  elseif scene == "journal" then WAVE.drawJournal()
  elseif scene == "story" then WAVE.drawStory()
  elseif scene == "tuto" then WAVE.drawTuto()
  elseif scene == "puzzle" then WAVE.drawPuzzle()
  elseif scene == "solitaire" then WAVE.drawSolitaire()
  elseif scene == "morpion" then WAVE.drawMorpion()
  elseif scene == "p4" then WAVE.drawP4()
  elseif scene == "profiles" then WAVE.drawProfiles()
  elseif scene == "versus" then WAVE.drawVersus()
  elseif scene == "profname" then WAVE.drawKb()
  elseif scene == "oie" then WAVE.drawOie()
  elseif scene == "dames" then WAVE.drawDames()
  elseif scene == "fin" then DATA.drawFin()
  elseif scene == "voyage" then drawVoyage()
  elseif scene == "memory" then drawMemory()
  elseif scene == "piano" then drawPiano()
  elseif scene == "rythme" then drawRythme()
  else
    if place then drawInside() else drawWorld() end
    if DATA.clock > 360 then   -- lumiere du soir, douce et progressive
      local a = math.min(1, (DATA.clock - 360) / 120)
      love.graphics.setColor(0.25, 0.12, 0.35, 0.28 * a); love.graphics.rectangle("fill", 0, 0, W, H)
      love.graphics.setColor(1, 0.55, 0.25, 0.10 * a); love.graphics.rectangle("fill", 0, 0, W, H)
    end
    -- Bebelita : aucune etoile filante dehors dans le ciel de l'ile.
    -- Elle ne parait que dans la longue-vue de Myah, toute petite.
    drawHud(); DATA.telRingDraw(toastT > 0 and toast and DATA.toastBas or nil); DATA.colisBanner()
    if scene == "scope" then drawScope()
    elseif scene == "dialog" then drawDialog()
    elseif scene == "confirm" then drawConfirm()
    elseif scene == "shop" then DATA.BQ.draw()
    elseif scene == "kitchen" then drawKitchen()
    elseif scene == "garden" then WAVE.drawGarden()
    elseif scene == "brico" then DATA.BR.drawUI()
    elseif scene == "jouet" then DATA.JO.drawUI()
    elseif scene == "deco" then WAVE.drawDeco()
    elseif scene == "tenue" then DATA.tenueDraw()
    elseif scene == "trouve" or scene == "colis" then DATA.trouveDraw()
    elseif scene == "tel" then DATA.telDraw()
    elseif scene == "missions" then drawMissions()
    elseif scene == "bag" then drawBag()
    elseif scene == "help" then drawHelp()
    elseif fishG and (fishG.phase == "fight" or fishG.phase == "bite") then drawFight()
    elseif scene == "menu" then
      local mi = {}
      for i, e in ipairs(DATA.menuRows()) do mi[i] = e[1] .. (e[3] and "  >" or "") end
      drawMenu(({ carnets = "Carte et carnets", voler = "Voler", reglages = "Réglages" })[DATA.menuTab] or "Menu", mi)
    elseif scene == "toys" then DATA.toyMenu("Coffre à jouets", menuSel)
    elseif scene == "songs" then drawMenu("Quel morceau ?", { "Berceuse (facile)", "Danse des koalas", "Fête des lucioles" })
    elseif scene == "ending" then
      panel(80, 120, W - 160, 220); love.graphics.setFont(fonts.l); love.graphics.setColor(PURPLE); love.graphics.printf("Les 5 plumes !", 80, 140, W - 160, "center")
      love.graphics.setFont(fonts.m); love.graphics.printf("Gaïkin revient sur l'île du Cygne. L'eau du lac redevient claire, les papillons dansent et toute l'île fait la fête. Merci, Myah !", 100, 190, W - 200, "center")
      love.graphics.setFont(fonts.m); love.graphics.printf("A pour continuer à te promener", 80, 308, W - 160, "center")
    end
  end
  -- pastille recolte : logo de l'objet + nombre gagne, elle disparait seule.
  -- Jamais par-dessus un ecran plein (boutique...) : elle attend la sortie, sans chevauchement.
  if DATA.pickups and DATA.pickups[1] and scene ~= "shop" and scene ~= "menu" and scene ~= "bag" and scene ~= "missions" and scene ~= "scope" and scene ~= "map" then
    local pk = DATA.pickups[1]
    local a = math.min(1, pk.t / 0.4)
    local pw, ph, px, py = 132, 58, W / 2 - 66, H - 128
    love.graphics.setColor(1, 0.98, 0.92, 0.97 * a); love.graphics.rectangle("fill", px, py, pw, ph, 29)
    love.graphics.setColor(0.6, 0.45, 0.75, a); love.graphics.setLineWidth(3)
    love.graphics.rectangle("line", px, py, pw, ph, 29); love.graphics.setLineWidth(1)
    local ic = ICON[pk.k] and img(ICON[pk.k])
    if ic then
      local sc = math.min(44 / ic:getWidth(), 44 / ic:getHeight())
      love.graphics.setColor(1, 1, 1, a)
      love.graphics.draw(ic, px + 36, py + ph / 2, 0, sc, sc, ic:getWidth() / 2, ic:getHeight() / 2)
    end
    love.graphics.setFont(fonts.l); love.graphics.setColor(PURPLE[1], PURPLE[2], PURPLE[3], a)
    love.graphics.printf("+" .. pk.n, px + 62, py + 10, pw - 66, "center")
  end
  if fade.a > 0 then love.graphics.setColor(0, 0, 0, fade.a); love.graphics.rectangle("fill", 0, 0, W, H) end
end
end


DATA.inWP = NM.inWP; DATA.inReset = function() NM.inRoutes = nil end
require("brico")({ DATA = DATA, ICON = ICON, moveInput = moveInput, routeFind = NM.routeFind, wants = wantsBubble, D2 = D2, img = img, fonts = fonts, SPOTS = SPOTS, player = player, walk = function(x, y) return walkable(x, y) end, setTool = function(k) for i, t in ipairs(TOOLS) do if t.k == k then tool = i; DATA.toolT = 5.5 end end end, tool = function() return TOOLS[tool].k end, balade = function() return isBalade() end, quiet = function() return scene == "world" and not place and not player.act and toastT <= 0 and not DATA.voyage and not DATA.climb and not fishG end,
  S = function() return S end, place = function() return place end, setScene = function(s) scene = s end,
  tone = tone, saveGame = saveGame, openDialog = openDialog, say = say, trees = function() return trees end, npcs = function() return npcs end, talkTo = function(o) talkTo(o) end })
do local b = D2.inside.hall and D2.inside.hall.blocks; if b then b[#b + 1] = { { 590, 790 }, { 640, 780 }, { 684, 800 }, { 684, 812 }, { 632, 836 }, { 600, 822 } } end end   -- le coin du comptoir de Maimai est bien ferme
require("tenue")({ DATA = DATA, img = img, fonts = fonts, player = player, tone = tone, save = saveGame, S = function() return S end, setScene = function(x) scene = x end, back = function() scene = backScene() end, OUTFITS = WAVE.OUTFITS, frames = function(k) return frameIndex[k], names[k].nf end })
DATA.tenueSay = function(t) say(t, 3) end
require("trouve")({ DATA = DATA, img = img, fonts = fonts, ICON = ICON, inv = inv, tone = tone, save = saveGame, S = function() return S end, scene = function() return scene end, setScene = function(x) scene = x end, back = function() scene = backScene() end, place = function() return place end })
require("boutique")({ DATA = DATA, img = img, fonts = fonts, ICON = ICON, ITEM = ITEM, inv = inv, tone = tone, give = give, save = saveGame, S = function() return S end, setScene = function(x) scene = x end, back = function() scene = backScene() end })
require("jouets")({ DATA = DATA, ICON = ICON, img = img, fonts = fonts, moveInput = moveInput, S = function() return S end, setScene = function(s) scene = s end, tone = tone, saveGame = saveGame })
-- l'ile Koala (koala.lua)
require("koala")({ DATA = DATA, talking = function(o) return scene == "dialog" and dist(o.x, o.y, player.x, player.y) < 90 end, D2 = D2, img = img, fonts = fonts, ITEM = ITEM, SPOTS = SPOTS, WAVE = WAVE, player = player,
  S = function() return S end, place = function() return place end, setPlace = function(h) place = h end,
  give = give, say = say, tone = tone, saveGame = saveGame, goTo = goTo, houseById = houseById,
  openDialog = openDialog, askConfirm = askConfirm, startKitchen = function(w) startKitchen(w) end,
  unstickInside = unstickInside,
  showInside = function(h) exitLock = true; scene = "inside"; local z = insideZoom(h); cam.zoom = z; centerCamInside(h, z) end })
-- Bebelita 2026-12-28 : Myah ne monte plus sur ces objets (tonneau, grand lit d'Ukai, lanterne, tabouret, bacs de fleurs) ni sur les trappes ouvertes
do
  local function bloc(id, up, P) local I = D2.inside[id]; if not I then I = {}; D2.inside[id] = I end; local k = up and "blocks1" or "blocks"; local L = {}; for _, b in ipairs(I[k] or {}) do L[#L + 1] = b end; L[#L + 1] = P; I[k] = L end
  bloc("boat", false, { { 885, 478 }, { 940, 478 }, { 940, 524 }, { 885, 524 } })
  bloc("ukai", true, { { 452, 214 }, { 555, 145 }, { 690, 180 }, { 690, 214 }, { 592, 284 }, { 560, 284 }, { 455, 240 } })
  bloc("care", false, { { 442, 560 }, { 502, 560 }, { 502, 640 }, { 442, 640 } })
  bloc("hall", false, { { 466, 812 }, { 536, 812 }, { 536, 862 }, { 466, 862 } })
  bloc("kmk2", false, { { 340, 610 }, { 440, 580 }, { 542, 635 }, { 542, 692 }, { 455, 716 }, { 340, 655 } })
  bloc("kmk2", true, { { 780, 373 }, { 800, 356 }, { 837, 349 }, { 874, 356 }, { 894, 373 }, { 874, 390 }, { 837, 396 }, { 800, 390 } })
  -- ile Koala : derriere la maison de Tomba, la boutique et dans les grands arbres
  bloc("kobhak", false, { { 1003, 488 }, { 1045, 425 }, { 1108, 410 }, { 1152, 470 }, { 1150, 500 }, { 1068, 520 }, { 1003, 530 } })
  bloc("kobhak", false, { { 286, 485 }, { 318, 428 }, { 405, 425 }, { 436, 470 }, { 420, 500 }, { 300, 505 } })
  bloc("kobhak", false, { { 356, 200 }, { 430, 200 }, { 430, 300 }, { 385, 290 }, { 360, 262 } })
  bloc("kobhak", false, { { 950, 225 }, { 1030, 190 }, { 1040, 250 }, { 1022, 330 }, { 1000, 380 }, { 985, 425 }, { 945, 425 }, { 915, 385 }, { 950, 370 } })
  bloc("kobhak", false, { { 795, 300 }, { 870, 300 }, { 870, 385 }, { 800, 380 } })
  bloc("cabin", false, { { 628, 572 }, { 722, 510 }, { 788, 558 }, { 674, 628 } })
end
-- les erreurs : on les montre (et on les écrit dans erreur.txt) au lieu de fermer le jeu
local errMsg
function DATA.memTick(force)
  local now = love.timer.getTime(); IMGT.now = now
  if not force and now - (DATA.memT or 0) < 1 then return end
  DATA.memT = now
  -- boite noire : si le jeu se ferme tout seul, le prochain demarrage dit ou il en etait
  if now - (DATA.boxT or 0) > 5 then DATA.boxT = now; pcall(DATA.box) end
  -- on vient de changer de lieu : les images de l'ancien lieu partent tout de suite
  local here = place and place.id or "ile"
  if here ~= DATA.memHere then DATA.memHere = here; DATA.memMove = now end
  local moved = DATA.memMove and now - DATA.memMove > 1.5; if moved then DATA.memMove = nil end
  local lim = DATA.memMax or moved and 65e6 or 85e6
  local mem = love.graphics.getStats().texturememory
  if mem <= lim and not force then return end
  local idle = (moved or mem > 110e6) and 1.2 or 4   -- pas vue depuis tant de secondes
  local l = {}
  for p, im in pairs(IMG) do
    if im and p ~= "now" then
      local t = IMGT[p]; if not t then IMGT[p] = now; t = now end
      if now - t > idle then l[#l + 1] = { p, t, im:getWidth() * im:getHeight() * 4 } end
    end
  end
  table.sort(l, function(a, b) return a[2] < b[2] end)
  local n = 0
  for _, e in ipairs(l) do
    if mem <= lim * 0.7 then break end
    IMG[e[1]] = nil; IMGT[e[1]] = nil; DATA.sheetUse[e[1]] = nil; mem = mem - e[3]; n = n + 1
  end
  if n > 0 then collectgarbage("collect"); collectgarbage("collect") end
end
function DATA.box(fin)
  local free = "?"
  local f = io.open("/proc/meminfo", "r"); if f then free = (f:read("*a") or ""):match("MemAvailable:%s+(%d+)"); f:close(); free = free and math.floor(free / 1024) or "?" end
  love.filesystem.write("boite.txt", fin and "ok" or string.format("v43 %s/%s libre %s img %d lua %d jit %s o%s %s", scene, place and place.id or "ile", free, love.graphics.getStats().texturememory / 1e6, collectgarbage("count") / 1024, tostring(jit and jit.status()), tostring(tool), tostring(S and S.br and S.br.ask and S.br.ask.k)))
end
function DATA.boxDraw()   -- petite ligne en bas du menu, pour la photo
  love.graphics.setFont(fonts.s); love.graphics.setColor(0, 0, 0, .6); love.graphics.rectangle("fill", 0, H - 44, W, 44)
  love.graphics.setColor(1, 1, 1); love.graphics.printf("Si le jeu vient de planter, prends cette ligne en photo :\n" .. DATA.boxLast, 4, H - 43, W - 8, "center")
end
do   -- la partie d'avant s'est-elle fermee toute seule ?
  local b = love.filesystem.getInfo("boite.txt") and love.filesystem.read("boite.txt"); if type(b) == "string" and b:match("^v%d") then DATA.boxLast = b:gsub("[^\32-\126]", ""):sub(1, 160) end
  local q = love.quit; function love.quit(...) pcall(DATA.box, true); if q then return q(...) end end
end
function love.lowmemory() pcall(DATA.memTick, true) end
for _, k in ipairs({ "gamepadpressed", "gamepadreleased", "gamepadaxis", "keypressed", "keyreleased", "joystickpressed", "joystickreleased", "joystickaxis", "joystickhat" }) do
  local f = love[k]
  if f then love[k] = function(...)   -- un souci sur un bouton ne ferme plus le jeu
    local a, n = { ... }, select("#", ...)
    local ok, e = xpcall(function() f(unpack(a, 1, n)) end, debug.traceback)
    if not ok then pcall(love.filesystem.write, "erreur.txt", e); print(e); pcall(say, "Oups, petit souci ! Réessaie.", 3) end
  end end
end
local up0, dr0 = love.update, love.draw
love.update = function(dt) if errMsg then return end local ok, e = xpcall(function() DATA.memTick(); up0(dt) end, debug.traceback); if not ok then errMsg = e; pcall(love.filesystem.write, "erreur.txt", e) end end
love.draw = function() if errMsg then love.graphics.clear(.2, .1, .3); love.graphics.setColor(1, 1, 1); love.graphics.printf("Oups ! Prends cet écran en photo :\n\n" .. errMsg, 10, 10, W - 20); return end local ok, e = xpcall(function() dr0() end, debug.traceback); if not ok then errMsg = e; pcall(love.filesystem.write, "erreur.txt", e) end end
_G.__T = function() return { scene = scene, place = place, player = player, S = S, fishG = fishG, npcs = npcs, animals = animals, walkable = walkable, insideWalk = insideWalk, unstickWorld = unstickWorld, unstickInside = unstickInside, zoom = WORLD_ZOOM, wantsBubble = wantsBubble, talkTo = talkTo, setPlace = function(p) place = p end, setScene = function(s) scene = s end, setFight = function() end, DATA = DATA, cook = function() return cookG end, D2 = D2, startKitchen = startKitchen, startMirror = WAVE.startMirror, openVersus = WAVE.openVersus, rescueInside = rescueInside, press = press, pressTrigger = TRIG.press,
  setPad = function(p) pad = p end, accessOut = NM.accessOut, accessIn = NM.accessIn, mamanOk = NM.mamanOk, routeInside = NM.routeInside, inOk = NM.inOk, routeIn = NM.routeIn, inWP = NM.inWP, inAccess = NM.inAccess, wpSetFor = NM.wpSetFor, visitPat = DATA.visitPat, outOk = NM.outOk, routeFind = NM.routeFind, houseById = houseById, natureCats = WAVE.natureCats, trees = trees, flowers = flowers, shells = shells, butterflies = butterflies, insideZoom = insideZoom, cam = cam,
  puzzle = WAVE.puzzle, solit = WAVE.solit, decoSel = WAVE.decoSel, startDeco = WAVE.startDeco,
  morp = WAVE.morp, p4 = WAVE.p4, PROF = WAVE.PROF, story = WAVE.story, tuto = WAVE.tuto, games = WAVE.GAMES,
  mem = function() return memG end, tool = function() return tool end, setTool = function(i) tool = i end, toast = function() return toast end, shopSel = function() return shopSel end } end   -- pour les tests
