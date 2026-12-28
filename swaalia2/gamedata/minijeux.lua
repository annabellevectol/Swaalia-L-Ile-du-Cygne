-- Les neuf mini-jeux de Swaalia classique, dans le coffre a jouets de Myah.
-- Repris tels quels du premier jeu (gamedata/main.lua) : memes regles, memes images. Seuls changent ce qui les relie a l'ile :
-- les coquillages gagnes ([coq], un cadeau par jeu et par jour), le prenom, et le retour au coffre.
-- Leurs images sont dans assets/coffre.dat (ouvert au premier jeu). Tant que le coffre est ouvert, le temps de l'ile s'arrete.
-- S.mj = { mini = records et puzzles reussis, coloring = dessins }   S.mjj = { jeu = jour du dernier cadeau }   profils.lua : les surnoms
return function(T)
local love, math = love, setmetatable({ random = love.math.random }, { __index = math })
local DATA, WAVE, W, H = {}, {}, 640, 480
local PURPLE = { 0.29, 0.16, 0.48 }
local fonts = setmetatable({}, { __index = function(t, k) local f = T.police(({ s = 18, m = 21, b = 26, l = 34 })[k]); rawset(t, k, f); return f end })
local img, scene, jeu = T.img, "toys", nil
local ICON, place = {}, nil
local toast, toastT, gain = nil, 0, nil
local function say(t, d) toast, toastT = t, d or 2.6 end
local S = setmetatable({}, { __index = function(_, k)
  if k == "name" then return T.S.nom end
  T.S.mj = T.S.mj or {}; T.S.mj[k] = T.S.mj[k] or {}; return T.S.mj[k]
end, __newindex = function(_, k, v) T.S.mj = T.S.mj or {}; T.S.mj[k] = v end })
local function give(k, n)   -- un cadeau par jeu et par jour
  T.S.mjj = T.S.mjj or {}; local c = jeu .. "_" .. k; if T.S.mjj[c] == T.S.jour then return end
  T.S.mjj[c] = T.S.jour; n = n or 1
  if k == "perle" then T.S.perles = (T.S.perles or 0) + n; gain = (gain or "") .. "   + [perle]" .. n else T.S.coq = T.S.coq + n; gain = "+ [coq]" .. n .. (gain or "") end
end
local function saveGame() T.sauver() end
local function backScene() return "toys" end
local waveBack = backScene
local function axis(n) for _, j in ipairs(love.joystick.getJoysticks()) do if j:isGamepad() then local v = j:getGamepadAxis(n); if v > .2 or v < -.2 then return v end end end return 0 end
local function moveInput() return T.direction() end
local confirm
local function askConfirm(t, oui) confirm = { t = t, oui = oui }; scene = "confirm" end
local KB = { "ABCDEFGHIJ", "KLMNOPQRST", "UVWXYZ-'  ", "éèêàçëïô  " }
local function utf8chars(s) local t = {}; for ch in s:gmatch("[^\128-\191][\128-\191]*") do t[#t + 1] = ch end; return t end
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
  local k = math.min(1, w / math.max(1, f:getWidth(t)) * 0.99); if k > .985 then love.graphics.printf(t, x, y, w, al or "left"); return end   -- ecrit normal : les touches deviennent des pastilles
  love.graphics.printf(t, x, y + f:getHeight() * (1 - k) / 2, w / k, al or "left", 0, k, k)
end
function DATA.btnPill(x, y, letter, r)
  r = r or 15
  local c = DATA.BTN[letter] or PURPLE
  love.graphics.setColor(c[1], c[2], c[3]); love.graphics.circle("fill", x, y, r)
  love.graphics.setColor(1, 1, 1, 0.9); love.graphics.setLineWidth(2); love.graphics.circle("line", x, y, r); love.graphics.setLineWidth(1)
  love.graphics.setFont(fonts.b); love.graphics.setColor(letter == "B" and { 0.35, 0.25, 0.05 } or { 1, 1, 1 })
  love.graphics.printf(letter, x - r, y - 15, r * 2, "center")
end
function DATA.glitterDots(x, y, r)
  local t = love.timer.getTime(); love.graphics.setBlendMode("add")
  for i = 1, 9 do local a, d = i * 2.4, r * (0.2 + 0.13 * (i % 4)); love.graphics.setColor(1, 1, 1, 0.6 * (0.4 + 0.6 * math.abs(math.sin(t * 2.6 + i * 1.9)))); love.graphics.circle("fill", x + math.cos(a) * d, y + math.sin(a) * d, 1) end
  love.graphics.setBlendMode("alpha"); love.graphics.setColor(1, 1, 1)
end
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
local function panel(x, y, w, h)
  love.graphics.setColor(1, 0.97, 0.9, 0.96); love.graphics.rectangle("fill", x, y, w, h, 14)
  love.graphics.setColor(0.6, 0.45, 0.75); love.graphics.setLineWidth(3); love.graphics.rectangle("line", x, y, w, h, 14); love.graphics.setLineWidth(1)
end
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

-- ======================= Memory =======================
local startMemory, startRythme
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
-- ======================= dessins a colorier =======================
do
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
local function startColoring()
  colG = { mode = "choose", sel = 1, color = 1, tool = 1, cx = 240, cy = 180 }
  scene = "coloring"
end
local function colPress(b)
  local g = colG; if not g then scene = "toys"; return end
  if g.mode == "choose" then
    if b == "dpleft" then g.sel = (g.sel - 2) % #COL_PAGES + 1
    elseif b == "dpright" then g.sel = g.sel % #COL_PAGES + 1
    elseif b == "dpup" then if g.sel > 3 then g.sel = g.sel - 3 end
    elseif b == "dpdown" then if g.sel + 3 <= #COL_PAGES then g.sel = g.sel + 3 else g.sel = #COL_PAGES end
    elseif b == "a" then colLoad(g.sel); tone(2)
    elseif b == "b" or b == "start" then scene = "toys" end
    return
  end
  if b == "b" then g.mode = "choose"; return end
  if b == "start" then scene = "toys"; return end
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
      if g.image then g.image:release() end; g.image = love.graphics.newImage(g.data); tone(3)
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
WAVE.colPress, WAVE.colUpdate, WAVE.drawColoring, WAVE.startColoring = colPress, colUpdate, drawColoring, startColoring
function WAVE.vise(x, y) colG.cx, colG.cy = x, y end
end
do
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
function PUZZLES.has() return true end   -- ici, tous les puzzles sont deja dans le coffre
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
PUZZLES.LV = { { 4, 3 }, { 5, 4 }, { 6, 5 } }   -- trois niveaux : 12, 20 ou 30 pieces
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
    elseif b == "a" then g.mode = "play"; local p = PUZZLES[g.sel]; g.img = p
      if p.shop then local l = PUZZLES.LV[PUZZLES.lv or 2]; g.img = { k = p.k, n = p.n, img = p.img, cols = l[1], rows = l[2], shop = true, qk = p.k .. l[1], st = "puzzle_" .. p.k .. "_" .. (PUZZLES.lv or 2) } end
      puzzleShuffle(g); tone(2)
    elseif b == "b" or b == "start" then scene = waveBack() end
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
          say("Bravo ! Puzzle terminé !", 4)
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
          say(left == 1 and "Bravo ! Une seule perle !" or ("Très bien ! Il reste " .. left .. " perles."), 4.5)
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
    if it.tag then love.graphics.setFont(fonts.m); love.graphics.setColor(0.78, 0.27, 0.48); DATA.fitLine(it.tag, 372, y + 8, 132, "right", fonts.s) end
  end
end
function PROF.profItems()
  local items = {}
  for _, n in ipairs(PROF.list) do items[#items + 1] = { t = n, tag = (PROF.me == n) and "(mon surnom)" or nil } end
  if #PROF.list < 6 then items[#items + 1] = { t = "+ Nouveau surnom", plus = true } end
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
        say(n and ("Surnom « " .. n .. " » gardé !") or "Il y a déjà 6 surnoms.", 3)
      end)
    end
  elseif b == "x" and PROF.sel <= #PROF.list then
    local name = PROF.list[PROF.sel]
    askConfirm("Effacer le surnom « " .. name .. " » ?", function()
      table.remove(PROF.list, PROF.sel)
      if PROF.me == name then PROF.me = nil end
      PROF.sel = math.max(1, math.min(PROF.sel, #PROF.profItems())); PROF.save(); tone(2)
      say("Surnom « " .. name .. " » effacé.", 3)
    end, "A : Oui, effacer", "B : Non")
  end
end
function PROF.drawProfiles()
  PROF.ensure()
  love.graphics.clear(0.86, 0.82, 0.95)
  waveTitle("Les surnoms")
  love.graphics.setFont(fonts.m); love.graphics.setColor(PURPLE)
  love.graphics.printf("Jusqu'à 6 surnoms, gardés pour jouer à deux ou trois.", 0, 58, W, "center")
  PROF.rows(PROF.profItems(), PROF.sel, 96)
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
      { t = PROF.ROBOT_T[vs.game], d = vs.game == "oie" and "Ils jouent avec toi." or PROF.ROBOT_T[vs.game]:gsub("Avec ", "") .. " joue avec toi.", img = PROF.VS_IMG[vs.game][1] },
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
  love.graphics.setFont(fonts.m); love.graphics.setColor(PURPLE); DATA.fitLine(g.fin or g.msg, 74, 56, 492, "center", fonts.m)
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
  love.graphics.printf(g.over and "" or (g.players[g.turn].robot and "…" or "A : lancer le dé"), 432, 368, 194, "center")
  love.graphics.setColor(1, 0.98, 0.92, 0.95); love.graphics.rectangle("fill", 150, H - 42, 340, 34, 17)
  love.graphics.setFont(fonts.m); love.graphics.setColor(PURPLE)
  love.graphics.printf(g.over and "A : rejouer    B : quitter" or "A : lancer le dé    B : quitter", 150, H - 36, 340, "center")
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
  g.msg = g.robot and w == 1 and "Okaï a gagné. Revanche ?" or "Bravo " .. g.names[w + 1] .. ", tu as gagné !"; g.fin = g.msg
  tone(4)
  if g.robot then
    local n = w == 0 and 5 or 2; give("shell", n); saveGame()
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
  love.graphics.setFont(fonts.m); love.graphics.setColor(PURPLE); DATA.fitLine(g.fin or g.msg, 74, 56, 492, "center", fonts.m)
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
  love.graphics.printf(g.over and "A : rejouer    B : quitter" or "A : choisir / poser    B : quitter", 150, H - 36, 340, "center")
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
WAVE.puzzlePress, WAVE.drawPuzzle, WAVE.startPuzzle = puzzlePress, drawPuzzle, startPuzzle
WAVE.solitPress, WAVE.drawSolitaire, WAVE.startSolitaire = solitPress, drawSolitaire, startSolitaire
WAVE.morpPress, WAVE.drawMorpion = morpPress, drawMorpion
WAVE.p4Press, WAVE.drawP4 = p4Press, drawP4
WAVE.PROF, WAVE.waveUpdate = PROF, waveUpdate
WAVE.etat = function() return { puzzle = puzzleG, solit = solitG, morp = morpG, p4 = p4G } end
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
  local msg = g.mode == "show" and "Écoute bien…" or g.mode == "play" and "À toi ! Répète avec A B Y X" or (g.win and "Bravo, tu as tout retenu !" or "Oups ! Tu as retenu " .. (#g.seq - 1) .. " notes")
  panel(120, 20, 400, 40); love.graphics.setFont(fonts.m); love.graphics.setColor(PURPLE); love.graphics.printf(msg, 120, 31, 400, "center")
  local P = { { W / 2, 150 }, { W / 2 + 120, 250 }, { W / 2 - 120, 250 }, { W / 2, 350 } }
  local L = { "A", "B", "Y", "X" }
  for i = 1, 4 do
    local lit = g.lit == i and g.litT > 0
    local sh = img("assets/spr/shell" .. (i - 1) .. ".png")
    love.graphics.setColor(RYT_COL[i][1], RYT_COL[i][2], RYT_COL[i][3], lit and 1 or 0.55); love.graphics.circle("fill", P[i][1], P[i][2], lit and 52 or 44)
    if sh then local k = 60 / sh:getWidth(); love.graphics.setColor(1, 1, 1); love.graphics.draw(sh, P[i][1], P[i][2], 0, k, k, sh:getWidth() / 2, sh:getHeight() / 2) end
    DATA.btnPill(P[i][1], P[i][2] + 42, L[i], 15)
  end
  love.graphics.setColor(1, 0.98, 0.92, 0.94); love.graphics.rectangle("fill", W / 2 - 150, H - 44, 300, 36, 18); love.graphics.setFont(fonts.m); love.graphics.setColor(PURPLE); love.graphics.printf("Série : " .. #g.seq .. " / 8   " .. (g.mode == "end" and "B : quitter" or "START : quitter"), W / 2 - 150, H - 37, 300, "center")
end

-- ======================= le coffre =======================
local P = WAVE.PROF
local L = {
  { "mem", "Memory", function() startMemory() end }, { "ryt", "Coquillages chantants", function() startRythme() end }, { "paint", "Dessins à colorier", function() WAVE.startColoring() end },
  { "puz", "Puzzle", function() WAVE.startPuzzle() end }, { "sol", "Solitaire des perles", function() WAVE.startSolitaire() end }, { "morp", "Morpion", function() P.openVersus("morpion") end },
  { "p4", "Puissance 4", function() P.openVersus("p4") end }, { "oie", "Échelles de l'île", function() P.openVersus("oie") end }, { "dam", "Les dames", function() P.openVersus("dames") end } }
local K, sel, on = {}, 1, false
local pret = false
local function ouvre()   -- les images des jeux
  if pret then return end; pret = true
  local d = love.filesystem.newFileData("assets/coffre.dat"); if not d then return end
  local ok, r = pcall(love.filesystem.mount, d, "coffre_images.zip", "", true)
  if not (ok and r) then love.filesystem.write("coffre_images.zip", d); love.filesystem.mount("coffre_images.zip", "", true) end   -- vieux LOVE : par le dossier de sauvegarde
end
function K.ouvrir() ouvre(); on, sel, scene, toastT, gain = true, sel or 1, "toys", 0, nil end
function K.ouvert() return on end
function K.scene() return scene end
local NOM = { up = "dpup", down = "dpdown", left = "dpleft", right = "dpright", l1 = "leftshoulder", r1 = "rightshoulder", select = "back" }
local function presse(b)
  if scene == "puzzle" then WAVE.puzzlePress(b); return end
  if scene == "solitaire" then WAVE.solitPress(b); return end
  if scene == "profiles" then P.profPress(b); return end
  if scene == "versus" then P.vsPress(b); return end
  if scene == "profname" then P.kbPress(b); return end
  if scene == "oie" then P.oiePress(b); return end
  if scene == "dames" then P.damPress(b); return end
  if scene == "morpion" then WAVE.morpPress(b); return end
  if scene == "p4" then WAVE.p4Press(b); return end
  if scene == "coloring" then WAVE.colPress(b); return end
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
    if b == "start" or b == "b" and g.mode == "end" then scene = backScene(); return end   -- B est aussi un coquillage : on quitte avec START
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
end
function K.appui(b)
  if scene == "confirm" then if b == "a" then scene = "profiles"; confirm.oui() elseif b == "b" then scene = "profiles" end return end
  if scene == "puzzle" and b == "x" then toastT = 0 end
  if scene ~= "toys" then return presse(NOM[b] or b) end
  if b == "b" or b == "start" then on = false
  elseif b == "a" then jeu = L[sel][1]; toastT = 0; L[sel][3]()
  elseif b == "y" then P.openProfiles()
  elseif b == "left" then sel = (sel - 2) % 9 + 1 elseif b == "right" then sel = sel % 9 + 1
  elseif b == "up" then sel = (sel - 4) % 9 + 1 elseif b == "down" then sel = (sel + 2) % 9 + 1 end
end
function K.maj(dt)
  toastT = toastT - dt
  if gain then toast, toastT, gain = (toastT > 0 and toast or "Bravo !") .. "   " .. gain, math.max(toastT, 4), nil end
  if scene == "toys" then return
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
  else WAVE.waveUpdate(dt) end
end
local DESSIN = { puzzle = WAVE.drawPuzzle, solitaire = WAVE.drawSolitaire, morpion = WAVE.drawMorpion, p4 = WAVE.drawP4, coloring = WAVE.drawColoring, memory = drawMemory, rythme = drawRythme,
  profiles = P.drawProfiles, versus = P.drawVersus, profname = P.drawKb, oie = P.drawOie, dames = P.drawDames, confirm = P.drawProfiles }
local function menu()
  local G, F = love.graphics, T.F
  T.boite(36, 8, 568, 464); G.setColor(.35, .2, .5); G.setFont(F.m); G.printf("Coffre à jouets", 36, 16, 568, "center")
  for i, g in ipairs(L) do local x, y, la = 58 + (i - 1) % 3 * 176, 54 + math.floor((i - 1) / 3) * 116, i == sel
    if la then G.setColor(1, .9, .68) else G.setColor(1, 1, 1) end; G.rectangle("fill", x, y, 170, 110, 16)
    G.setLineWidth(la and 4 or 2); if la then G.setColor(.95, .6, .15) else G.setColor(.79, .64, .35) end; G.rectangle("line", x, y, 170, 110, 16)
    local im = img("assets/ui/mm/" .. g[1] .. ".png"); if im then local z = math.min(140 / im:getWidth(), 92 / im:getHeight()) * (la and 1 + .03 * math.sin(love.timer.getTime() * 4) or .92); G.setColor(1, 1, 1); G.draw(im, x + 85, y + 55, 0, z, z, im:getWidth() / 2, im:getHeight() / 2) end
  end
  G.setFont(F.m); G.setColor(.35, .2, .5); G.printf(L[sel][2], 36, 402, 568, "center")
  G.setFont(F.s); G.setColor(.3, .2, .15); G.printf("A : jouer   Y : surnoms   B : fermer", 36, 438, 568, "center")
end
local PLACE = { morpion = { 542, 354 }, p4 = { 542, 356 }, rythme = { 320, 66 }, oie = { 528, 374 }, dames = { 528, 286 }, confirm = { 320, 388 }, profiles = { 320, 388 }, versus = { 320, 388 }, memory = { 320, 412 }, solitaire = { 320, 74 }, puzzle = { 320, 364 } }
function K.dessin()
  local G, F = love.graphics, T.F; G.setColor(1, 1, 1); G.setLineWidth(1)
  if scene == "toys" then menu() elseif DESSIN[scene] then DESSIN[scene]() end
  if scene == "confirm" then T.boite(90, 170, 460, 130); G.setFont(F.s); G.printf(confirm.t, 106, 190, 428, "center"); G.printf("A : oui, effacer   B : non", 106, 258, 428, "center") end
  if toastT > 0 and toast and scene ~= "toys" then G.setFont(F.s); local w = math.min(620, T.largeur(toast) + 36); local q = PLACE[scene] or { 320, 46 }; local x = math.min(q[1] - w / 2, 632 - w); T.boite(x, q[2], w, 34); G.printf(toast, x, q[2] + 6, w, "center") end
  G.setColor(1, 1, 1); G.setLineWidth(1)
end
K.vise, K.sel = WAVE.vise, function() return sel end   -- pour les essais
K.jeux, K.etat, K.PROF = L, function() local e = WAVE.etat(); e.mem, e.ryt, e.oie, e.dam = memG, rytG, P.oie, P.dam; return e end, P
return K
end
