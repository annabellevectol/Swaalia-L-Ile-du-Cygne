-- Swaalia 2 : base de depart. Marcher, parler, cueillir, acheter, poser, ranger, jour et nuit, sauvegarde.
do   -- un vrai hasard a chaque lancement (l'horloge de la console repart souvent de la meme date : on demande aussi au systeme)
  local n = os.time() % 1e6 * 1000 + math.floor(love.timer.getTime() * 1e6) % 1e6
  local ok, f = pcall(io.open, "/dev/urandom", "rb"); if ok and f then local s = f:read(4); f:close(); if s and #s == 4 then local a, b, c, d = s:byte(1, 4); n = n + a + b * 256 + c * 65536 + d * 16777216 end end
  n = n % 4294967296; math.randomseed(n); love.math.setRandomSeed(n); for _ = 1, 9 do math.random() end
end
local ECRIT = require("touches")   -- pastilles de couleur des touches
local G = love.graphics
local C = require("couleurs")   -- repeindre
local CATA = require("donnees.catalogue")
local OBJ, CARTE = require("donnees.objets"), require("donnees.carte")
local HAB = require("donnees.habitants").habitants
local NAMES = love.filesystem.load("assets/walk_names.lua")()
local W, H, MYAH, MAX = 1376, 774, 60, 80            -- unites du decor ; taille de Myah ; objets au plus
local JOUR = 24 * 60                                  -- une minute du jeu = une seconde
local S = { o = {}, x = 620, y = 500, noix = 6, coq = 6, jour = 1, min = 9 * 60, sac = {}, cue = {} }
local me = { dir = "down", t = 0 }
local cam, Z = { x = 620, y = 500 }, 1.5
local menu, pose, dit, info, infoT = nil, nil, nil, nil, 0
local F = {}
local INT, GENS, DEM, BO, OUT, MER, JEU, FE, CAR, DEB, TEL, JOU   -- interieur.lua, habitants.lua, demandes.lua, boutique.lua, outils.lua, plongee.lua ; JOU : les mini-jeux du coffre

---------------------------------------------------------------- images : gardees le temps utile, jamais toutes a la fois
local cache, tick = {}, 0
local function img(p)
  tick = tick + 1
  local c = cache[p]
  if not c then
    if not love.filesystem.getInfo(p) then print("image absente", p); cache[p] = { t = tick }; return nil end
    local im = G.newImage(p, { mipmaps = p:sub(-4) == ".png" or p:find("^assets/deco/") ~= nil }); im:setFilter("linear", "linear")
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
local gab = {}
local function corps(o)   -- la silhouette d'une maison : milieu, demi-largeur, haut, bas
  local d, v = OBJ[o.k], o.v or 0; local n = o.k .. v
  if not gab[n] then local im = img(d.v[v % #d.v + 1]); local w = d.h * im:getWidth() / im:getHeight(); gab[n] = { (.5 - (d.cx and d.cx[v % #d.cx + 1] or .5)) * w, w * .45 } end
  return o.x + gab[n][1] * (o.f and -1 or 1), gab[n][2], o.y - d.h * .72, o.y + 2
end
local function dansMaison(o, x, y)
  if math.abs(x - o.x) > 170 or y > o.y + 2 or y < o.y - 170 then return false end
  local cx, l, h, b = corps(o); return ((x - cx) / l) ^ 4 + ((y - (h + b) / 2) / ((b - h) / 2)) ^ 4 < 1
end
local function bloque(x, y, sauf)   -- on contourne les maisons ; pour le reste, seulement le pied
  for _, o in ipairs(S.o) do
    local d = OBJ[o.k]
    if o ~= sauf and d.mz then if dansMaison(o, x, y) then return true end end
    if o ~= sauf and not d.sol then local r = rayon(d) * .8; local a, b = (x - o.x) / (r + 6), (y - o.y + r * .3) / (r * .4 + 5); if a * a + b * b < 1 then return true end end
  end
end
local function libre(x, y) return sol(x, y) and not bloque(x, y) end

---------------------------------------------------------------- objets
local function image(o) local d = OBJ[o.k]; if d.ar then return d.v[OUT.etat(o) + 1] end return d.v and d.v[(o.v or 0) % #d.v + 1] or d.im or d.image end
local coupes = {}
local function coupe(k, im, vide)   -- cocotier et manguier : une planche, l'arbre avec ses fruits puis l'arbre cueilli
  local c = OBJ[k].c; if not c then return end
  local i = k .. (vide and "v" or ""); local w, h = c[3] / 2, c[4] / 2
  coupes[i] = coupes[i] or G.newQuad(vide and w or 0, 0, w, h, im:getDimensions()); return coupes[i], w, h
end
local function dessine(o)
  if JEU.objet(o) then return end   -- Myah joue avec
  local d, p = OBJ[o.k], image(o); local im = p and img(p); if not im then return end
  local q, w, h = coupe(o.k, im, o.cu == S.jour)
  local tr = OUT.tremble(o)   -- un coup de hache
  if q then local s = d.h / h; return G.draw(im, q, o.x, o.y, tr, o.f and -s or s, s, w / 2, h) end
  w, h = im:getDimensions(); local s = d.h * (d.ar and OUT.etat(o) == 0 and .36 or 1) / h
  C.draw(img, p, nil, o.c, o.x, o.y, tr, o.f and -s or s, s, w * (d.cx and d.cx[(o.v or 0) % #d.cx + 1] or .5), h)
end
local function vignette(k, x, y, w, h)   -- l'image d'un objet, centree dans une case
  local p = image({ k = k }); local im = p and img(p); if not im then return end
  local q, a, b = coupe(k, im); if not q then a, b = im:getDimensions() end
  local s = math.min(w / a, h / b, 1.2)
  if q then G.draw(im, q, x, y, 0, s, s, a / 2, b / 2) else C.draw(img, p, nil, S.cou and S.cou[k], x, y, 0, s, s, a / 2, b / 2) end
end
local function modeles(k) local d = OBJ[k]; return (d.mz or CATA.modeles[k]) and d.v and #d.v or 1 end
-- le catalogue : RUB = rubriques en images, puis les objets de chacune
local RUB, parRub = {}, {}
for _, q in ipairs(CATA.rubriques) do local u = { n = q[1], ic = q[2], court = q[3] or q[1], L = {} }; RUB[#RUB + 1] = u; parRub[q[1]] = u end
for k, d in pairs(OBJ) do
  local u = parRub[d.rubrique]
  if u and not d.dedans and not CATA.retire[k] and (d.v or d.im) and (d.g or 0) < 17 and (not d.mz or k == "m_nuage" or k == "m_fleur" or k == "m_cygne") then u.L[#u.L + 1] = k end
end
for _, u in ipairs(RUB) do table.sort(u.L, function(a, b) local x, y = OBJ[a].prix, OBJ[b].prix; x, y = x and x[1] + x[2] or 0, y and y[1] + y[2] or 0; if x ~= y then return x < y end; return a < b end) end
local TRESOR = { n = "Trésors de la mer", court = "Trésors", ic = "t_conque", L = {} }   -- ce que Myah a trouve en plongeant : dans le catalogue tant que c'est dans son sac
local function tresors()
  local L = {}; for _, k in ipairs(CARTE.rares) do if S.sac[k] then L[#L + 1] = k end end; if S.sac.t_trophee then table.insert(L, 1, "t_trophee") end; TRESOR.L = L
  if #L > 0 then TRESOR.ic = L[1]; if RUB[#RUB] ~= TRESOR then RUB[#RUB + 1] = TRESOR end elseif RUB[#RUB] == TRESOR then RUB[#RUB] = nil end
end
local function plein(k)   -- 80 objets au plus, sans compter les dalles et la nature
  local n = 0; for _, o in ipairs(S.o) do local d = OBJ[o.k]; if not d.sol and d.g ~= 0 then n = n + 1 end end
  local d = OBJ[k]; return #S.o >= 2 * MAX or n >= MAX and not d.sol and d.g ~= 0
end
local function prenom(t)   -- le prenom choisi a la place de « Myah »
  local n = S.nom; if not n or n == "Myah" then return t end
  local v = n:find("^[AEIOUYH]") or n:find("^[ÉÈÊÀËÏÔ]") and n:byte() > 127 and n:sub(1, 2) ~= "Ç"
  return (t:gsub("([Dd])e Myah", v and "%1'Myah" or "%0"):gsub("Myah", (n:gsub("%%", ""))))
end
local function dire(t) info, infoT = prenom(t), 3 end

---------------------------------------------------------------- sauvegarde
local function ser(v)
  if type(v) == "table" then local t = {}; for k, x in pairs(v) do t[#t + 1] = "[" .. (type(k) == "number" and k or ("%q"):format(k)) .. "]=" .. ser(x) end; return "{" .. table.concat(t, ",") .. "}" end
  return type(v) == "string" and ("%q"):format(v) or tostring(v)
end
local fichier = "ile"   -- la partie ouverte (debut.lua)
local function sauver()   -- ce que Myah deplace est garde a sa place d'avant
  local p = pose and pose.ox and pose; local x, y = p and p.x, p and p.y
  if p then p.x, p.y = p.ox, p.oy; S.o[#S.o + 1] = p end
  local s = "return " .. ser(S); love.filesystem.write(fichier .. "_secours.lua", s); love.filesystem.write(fichier .. ".lua", s)   -- deux fichiers, l'un apres l'autre : si la console s'eteint, il en reste un bon
  if p then S.o[#S.o] = nil; p.x, p.y = x, y end
end
local function lire(f)
  for _, n in ipairs({ f .. ".lua", f .. "_secours.lua" }) do
    if love.filesystem.getInfo(n) then local ok, t = pcall(function() return love.filesystem.load(n)() end); if ok and type(t) == "table" then return t end end
  end
end
local function charger()
  local t = lire(fichier)
  if t then
    for k, v in pairs(t) do S[k] = v end
    for i = #S.o, 1, -1 do if not OBJ[S.o[i].k] then table.remove(S.o, i) end end
  end
end

---------------------------------------------------------------- Myah : planche 8 cases de large, cases de 192
local quads, idx = {}, {}
for _, p in ipairs({ "walk", "walkbask", "walknet", "walkrod", "walkaxe", "stair" }) do idx[p], quads[p] = {}, {}; for i, n in ipairs(NAMES[p].names) do idx[p][n] = i - 1 end end
local function planche(p, n, x, y)   -- une image precise de Myah
  local im, i = img("assets/myah/" .. p .. ".png"), idx[p][n]; if not im or not i then return end
  local c = im:getWidth() / 8; quads[p][i] = quads[p][i] or G.newQuad(i % 8 * c, math.floor(i / 8) * c, c, c, im:getDimensions()); local s = c == 192 and MYAH / 140 or MYAH / 97; G.draw(im, quads[p][i], x, y, 0, s, s, c / 2, c == 192 and 159 or 109)
end
local function dessineMyah(x, y, h)   -- dehors, avec son outil a la main
  local p, n, c; if not INT.on and not FE.tente() then p, n, c = OUT.sprite() end; p = p or "walk"
  local im = img("assets/myah/" .. p .. ".png"); if not im then return end
  n = n or me.dir .. (me.marche and math.floor(me.t * 14) % NAMES[p].nf[me.dir] + 1 or "0"); local i = idx[p][n] or idx[p][me.dir .. "1"]
  quads[p][i] = quads[p][i] or G.newQuad(i % 8 * 192, math.floor(i / 8) * 192, 192, 192, im:getDimensions())
  local s = (h or MYAH) / 140; G.draw(im, quads[p][i], x or S.x, y or S.y, 0, s * (c or 1), s, 96, 159)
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
local function porte(o)   -- le pas de la porte, vue de face
  local d = OBJ[o.k]; if not d.mz or not d.pt or (o.v or 0) ~= 0 then return end
  local im = img(d.v[1]); return o.x + (d.pt[1] - d.cx[1]) * d.h * im:getWidth() / im:getHeight() * (o.f and -1 or 1), o.y + 6
end
local function peutPoser()
  local x, y, d = pose.x, pose.y, OBJ[pose.k]
  if not sol(x, y) or bloque(x, y, pose) or (S.x - x) ^ 2 + ((S.y - y) * 1.6) ^ 2 <= 22 ^ 2 then return false end
  if not d.sol and GENS.occupe(x, y, rayon(d) * .8 + 8) then return false end   -- jamais sur quelqu'un
  if d.mz then   -- une maison tient entierement sur l'ile, et on peut arriver a sa porte
    local r = rayon(d); for _, q in ipairs({ -1, -.5, .5, 1 }) do if not sol(x + q * r, y) or bloque(x + q * r, y, pose) then return false end end
    if dansMaison(pose, S.x, S.y) then return false end
    for _, o in ipairs(S.o) do if OBJ[o.k].mz then local u, v = porte(o); if dansMaison(pose, o.x, o.y - 4) or u and dansMaison(pose, u, v + 8) then return false end end end   -- ni maison ni porte cachee derriere
    local a, b = porte(pose); if a and (not sol(a, b + 10) or bloque(a, b + 10, pose)) then return false end
  end
  return true
end
-- faire parler quelqu'un : textes coupes en pages de deux lignes ; fin(oui) a la fin ; choix : la question « A : ... B : ... »
-- offre : a la fin, « X : offrir » s'il y a quelque chose dans le sac
local function parler(nom, L, k, fin, choix, offre, plus)   -- plus : { x = { mot, action }, y = { mot, action } }
  local p = { plus = plus or (offre or k == "ananas2" and not fin) and FE.propose(k) or nil, i = 1, nom = nom, k = k, fin = fin, choix = choix, offre = offre and DEM.peutOffrir() or nil }
  for _, s in ipairs(L) do local _, W = F.m:getWrap(prenom(s), 440); for i = 1, #W, 2 do p[#p + 1] = (W[i] .. "\n" .. (W[i + 1] or "")):gsub(" +\n", "\n") end end
  dit = p
end
local function fixe(k) return k == "m_arbre" or GENS.chez(k:match("^m_(%w+)$")) end   -- la maison de quelqu'un : on la deplace, on ne la range pas
local function bouge(b, i, n, col)   -- dans une grille
  if b == "right" then return i % n + 1 elseif b == "left" then return (i - 2) % n + 1
  elseif b == "down" then return i + col <= n and i + col or math.ceil(i / col) < math.ceil(n / col) and n or i
  elseif b == "up" then return i > col and i - col or i end
  return i
end
local function bienvenue()   -- la maison de Myah vient d'etre posee
  parler("Monsieur Trouvetout", { "Hou hou, Myah ! Quelle jolie maison !", "Maintenant, décore ton île :\nappuie sur le bouton X !", "Après trois décos, quelqu'un viendra te voir au ponton." }, "trouvetout")
end
local function pasDePorte()   -- la maison dont Myah est devant la porte
  if (S.outil or "rien") == "rien" and GENS.pres() then return end   -- quelqu'un est la : A lui parle
  for _, o in ipairs(S.o) do local x, y = porte(o); if x and (x - S.x) ^ 2 + (y - S.y) ^ 2 < 46 ^ 2 then return o end end
end
local function chezQui(o) local k = o.k:sub(3); local q = HAB[k]; return k == "arbre" and "chez Monsieur Trouvetout" or q and "chez " .. (q.nf or q.n) or "chez toi" end
local function halo(x, y)   -- le meme que dans le premier jeu
  local r, g, b, a = G.getColor(); local u = 1 + .14 * math.sin(love.timer.getTime() * 4); G.setColor(1, .85, .25, .45 + .16 * math.sin(love.timer.getTime() * 4)); G.ellipse("fill", x, y, 13 * u, 6.5 * u)
  G.setColor(1, .78, .1, .95); G.setLineWidth(2); G.ellipse("line", x, y, 13 * u, 6.5 * u); G.setColor(1, .95, .55, .65); G.ellipse("fill", x, y, 6, 3); G.setColor(r, g, b, a)
end
local function largeurDe(k) local im = img(image({ k = k })); if not im then return 44 end; local q, w, h = coupe(k, im); if not q then w, h = im:getDimensions() end; return OBJ[k].h * w / h * 1.02 end
local choix, dernier   -- amenager l'ile : la case choisie, la place du dernier objet pose
local arret = false   -- Start : c'est enregistre ; continuer ou quitter
local function appui(b)
  if DEB.ouvert() then return DEB.appui(b) end
  if JOU.ouvert() then return JOU.appui(b) end
  if arret then if b == "y" then love.event.quit() elseif b == "x" then love.event.quit("restart") elseif b == "a" or b == "b" or b == "start" then arret = false end return end
  if b == "start" then sauver(); arret = true; me.marche = false; return end
  if DEM.ouvert() then return DEM.appui(b) end
  if dit then
    local d = dit
    if d.offre and b == "x" and d.i >= #d then dit = nil; return DEM.offrir(d.k, GENS.parlant) end
    if d.plus and d.plus[b] and d.i >= #d and not d.choix then dit = nil; return d.plus[b][2]() end
    if d.choix and d.i < #d and (b == "a" or b == "b") then d.i = b == "a" and d.i + 1 or #d   -- jamais de reponse avant la question
    elseif b == "b" or b == "a" and d.i >= #d then dit = nil; if d.fin then d.fin(b == "a") end
    elseif b == "a" then d.i = d.i + 1 end
    return
  end
  if BO.ouvert() then return BO.appui(b) end
  if C.ouverte() then return C.appui(b) end
  if INT.on then return INT.appui(b) end
  if MER.occupe() then return MER.appui(b) end
  if FE.appui(b) then return end
  if JEU.actif() then if b == "a" or b == "b" then JEU.leve() end return end
  if OUT.sac() == "carnet" then if not CAR.appui(b) then OUT.sac(false) end return end
  if OUT.sac() == "tel" then if not TEL.appui(b) then OUT.sac(false) end return end
  if OUT.sac() then if b == "y" then TEL.ouvre(); OUT.sac("tel") elseif b == "x" then CAR.ouvre(); OUT.sac("carnet") elseif b == "b" or b == "a" or b == "select" then OUT.sac(false) end return end
  if OUT.geste() then if b == "a" then OUT.tire() elseif b == "b" then OUT.annule() end return end
  if pose then
    if b == "a" then
      if not peutPoser() then return dire("Pas la place ici.") end
      if pose.neuf then S.sac[pose.k] = (S.sac[pose.k] or 1) - 1; if S.sac[pose.k] <= 0 then S.sac[pose.k] = nil end end
      local suite = pose.neuf and choix
      if pose.neuf and OBJ[pose.k].ar then pose.pj = S.jour; dire("C'est planté ! Fruits dans 4 jours.") end   -- un arbre fruitier commence petit
      pose.neuf, pose.ox, pose.oy = nil, nil, nil; local o = pose; pose = nil; S.o[#S.o + 1] = o; if OBJ[o.k].mz then GENS.degage() end
      if o.hab then o.hab = nil; GENS.installee(o) end
      if o.deb then o.deb = nil; S.deb = 2; bienvenue() end; sauver()
      if suite then tresors(); dernier = { o.x, o.y }; if RUB[suite.r] and #RUB[suite.r].L > 0 then menu = { r = suite.r, i = math.min(suite.i, #RUB[suite.r].L) } else menu = { r = 1 } end end   -- on revient au choix, jusqu'a « fini »
    elseif b == "x" then pose.f = not pose.f or nil
    elseif b == "y" then pose.v = ((pose.v or 0) + 1) % modeles(pose.k)
    elseif b == "l1" or b == "r1" then
      pose.c = pose.c or {}; local k, c = pose.k, pose.c
      C.ouvrir(C.zones(OBJ[k], image(pose)), c, function() S.cou = S.cou or {}; S.cou[k] = { c[1], c[2], c[3] } end)   -- la prochaine fois, meme couleur
    elseif b == "b" and pose.deb then pose = nil; DEB.forme()
    elseif b == "b" and pose.hab then pose = nil; dire("Tu choisiras quand tu veux.")
    elseif b == "b" and fixe(pose.k) then   -- la maison d'un habitant ne va pas dans le sac : elle revient a sa place
      pose.x, pose.y, pose.ox, pose.oy = pose.ox, pose.oy, nil, nil; S.o[#S.o + 1] = pose; pose = nil; sauver()
    elseif b == "b" then if not pose.neuf then S.sac[pose.k] = (S.sac[pose.k] or 0) + 1 end; pose = nil; sauver() end
    return
  end
  if menu then
    local L, col = menu.i and RUB[menu.r].L or RUB, menu.i and 5 or 4; local i = menu.i or menu.r; local n = #L
    if b == "x" then menu = nil; return
    elseif b == "b" then if menu.i then menu.i = nil else menu = nil end; return
    elseif b == "l1" or b == "r1" then menu.r = (menu.r - 1 + (b == "r1" and 1 or -1)) % #RUB + 1; if menu.i then menu.i = 1 end; return
    elseif b == "a" and not menu.i then menu.i = 1; return
    elseif b == "a" then
      local k = L[i]
      if plein(k) then return dire("Ton île est bien remplie !") end
      if OBJ[k].mz then for _, o in ipairs(S.o) do if o.k == "m_nuage" or o.k == "m_fleur" or o.k == "m_cygne" then return dire("Myah a déjà sa maison.") end end end
      if not S.sac[k] then
        local p, q = BO.prix(k); if not BO.payer(p, q, "d") then return end
        S.sac[k] = 1
      end
      choix = { r = menu.r, i = i }; local x, y = devant(); if dernier then x, y = math.min(W - 60, dernier[1] + math.max(30, largeurDe(k))), dernier[2] end; local c = S.cou and S.cou[k]; pose = { k = k, x = x, y = y, v = 0, neuf = true, c = c and { c[1], c[2], c[3] } }; menu = nil; sauver(); return
    end
    i = bouge(b, i, n, col); if menu.i then menu.i = i else menu.r = i end
    return
  end
  if b == "x" then tresors(); dernier = nil; menu = { r = 1 }
  elseif b == "l1" or b == "r1" then OUT.change(b == "r1" and 1 or -1)
  elseif b == "select" then OUT.sac(true)
  elseif b == "a" then
    local rien = (S.outil or "rien") == "rien"
    if rien and GENS.parler() then return end
    for _, o in ipairs(S.o) do local x, y = porte(o); if x and (x - S.x) ^ 2 + (y - S.y) ^ 2 < 46 ^ 2 then
      local f = o.k == "m_arbre" and BO.ferme(); if f then return dire(f) end
      INT.entrer(o.k:sub(3), o); local n = GENS.arrive(o.k:sub(3)); if n then dire(n .. " arrive demain !") end; return end end
    if OUT.appui() or not rien and GENS.parler() or JEU.appui() or FE.parler() or OUT.sinon() then return
    elseif dans(CARTE.sable[1], S.x, S.y) then
      if (S.cue[S.jour] or 0) < 5 then S.cue = { [S.jour] = (S.cue[S.jour] or 0) + 1 }; S.coq = S.coq + 1; dire("+ [coq]1"); sauver() else dire("Plus de [coq] aujourd'hui.") end
    else OUT.mot() end
  elseif b == "y" then local i = proche(26); if i then pose = table.remove(S.o, i); pose.ox, pose.oy = pose.x, pose.y end
  end
end
local TOUCHE = { z = "a", space = "a", ["return"] = "start", backspace = "b", tab = "select", x = "x", y = "y", up = "up", down = "down", left = "left", right = "right", q = "l1", e = "r1" }
local BOUTON = { a = "a", b = "b", x = "x", y = "y", start = "start", back = "select", dpup = "up", dpdown = "down", dpleft = "left", dpright = "right", leftshoulder = "l1", rightshoulder = "r1" }
local manette = false   -- certaines consoles envoient aussi des touches de clavier : on les ignore des que la manette a parle
function love.keypressed(k) if TOUCHE[k] and not manette then appui(TOUCHE[k]) end end
function love.gamepadpressed(_, b) manette = true; if BOUTON[b] then appui(BOUTON[b]) end end
local function direction()
  local x, y, K = 0, 0, love.keyboard.isDown
  if manette then K = function() return false end end
  if K("left") then x = x - 1 end; if K("right") then x = x + 1 end; if K("up") then y = y - 1 end; if K("down") then y = y + 1 end
  for _, j in ipairs(love.joystick.getJoysticks()) do if j:isGamepad() then
    if j:isGamepadDown("dpleft") then x = x - 1 end; if j:isGamepadDown("dpright") then x = x + 1 end; if j:isGamepadDown("dpup") then y = y - 1 end; if j:isGamepadDown("dpdown") then y = y + 1 end
    local a, b = j:getGamepadAxis("leftx"), j:getGamepadAxis("lefty"); if math.abs(a) > .3 then x = x + a end; if math.abs(b) > .3 then y = y + b end
  end end
  local l = math.sqrt(x * x + y * y); if l > 1 then x, y = x / l, y / l end
  return x, y
end

---------------------------------------------------------------- boucle
local function arbre()   -- la maison-arbre de Monsieur Trouvetout s'installe toute seule, au plus pres du milieu de l'ile
  for _, o in ipairs(S.o) do if o.k == "m_arbre" then return end end
  local P = {}; for y = 230, 690, 15 do for x = 250, 1160, 18 do P[#P + 1] = { x, y, (x - 900) ^ 2 + (y * 1.4 - 560) ^ 2 } end end
  table.sort(P, function(a, b) return a[3] < b[3] end)
  local garde = pose
  local function large(o)   -- une vraie place devant la porte
    local a, b = porte(o); for _, q in ipairs({ { 0, 20 }, { 0, 45 }, { 0, 70 }, { -35, 40 }, { 35, 40 } }) do if not libre(a + q[1], b + q[2]) then return false end end return true
  end
  for _, p in ipairs(P) do
    pose = { k = "m_arbre", x = p[1], y = p[2], v = 0 }
    if (S.x - p[1]) ^ 2 + (S.y - p[2]) ^ 2 > 110 ^ 2 and (p[1] - 425) ^ 2 + (p[2] - 598) ^ 2 > 130 ^ 2 and peutPoser() and large(pose) then S.o[#S.o + 1] = pose; break end
  end
  pose = garde
end
local police
local function pret() arbre(); cam.x, cam.y = S.x, S.y end
function love.load()
  local function ec(n) local ok, f = pcall(G.newFont, "assets/fonts/swa.ttf", n, "light"); local d = G.newFont(n); if not ok then return d end; f:setFallbacks(d); return f end
  F.s, F.m, police = ec(18), ec(23), ec
  local essai = os.getenv("SWA_TEST"); if essai and essai ~= "debut" then charger(); if #S.o == 0 then S.o[1] = { k = "m_chat", x = 430, y = 400, v = 0 } end; pret() else DEB.titre() end
end
function love.update(dt)
  dt = math.min(dt, .05); infoT = infoT - dt
  if not (pose and pose.deb) then S.min = S.min + dt end; if S.min >= JOUR then S.min = S.min - JOUR; S.jour = S.jour + 1; sauver() end
  GENS.maj(dt); BO.maj(); OUT.maj(dt)
  local x, y = direction(); me.marche = false
  local prise = not MER.occupe() and FE.maj(dt, x, y)
  if INT.on then
    if dit or DEM.ouvert() or BO.ouvert() then x, y = 0, 0 end
    if not INT.edition() and not INT.dort() and not INT.lave() and (x ~= 0 or y ~= 0) then me.marche = true; me.t = me.t + dt; me.dir = math.abs(x) >= math.abs(y) and (x < 0 and "left" or "right") or y < 0 and "up" or "down" end
    return INT.pas(dt, x, y)
  end
  if MER.occupe() then MER.pas(dt, x, y); if MER.occupe() then return end end
  if menu or dit or DEM.ouvert() or C.ouverte() or OUT.sac() or OUT.geste() then x, y = 0, 0 end
  if FE.tente() then return end
  JEU.maj(dt, x, y); if prise or JEU.actif() then x, y = 0, 0 end
  if pose then
    pose.x = math.max(0, math.min(W, pose.x + x * 130 * dt)); pose.y = math.max(0, math.min(H, pose.y + y * 130 * dt))
  elseif x ~= 0 or y ~= 0 then
    me.marche = true; me.t = me.t + dt; me.dir = math.abs(x) >= math.abs(y) and (x < 0 and "left" or "right") or y < 0 and "up" or "down"
    local nx, ny = S.x + x * 95 * dt, S.y + y * 75 * dt; local deja = bloque(S.x, S.y)   -- jamais coincee dans un objet
    local ok = function(a, b) return sol(a, b) and (deja or not bloque(a, b)) end
    if ok(nx, S.y) then S.x = nx end; if ok(S.x, ny) then S.y = ny end
  end
  local ax, ay = FE.centre(); if not ax then ax, ay = JEU.centre() end; local c = pose or ax and { x = ax, y = ay } or S; local vx, vy = 320 / Z, 240 / Z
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
local function aide(o)
  return "A : poser   X : retourner   " .. (modeles(o.k) > 1 and (OBJ[o.k].mz and "Y : côté   " or "Y : modèle   ") or "") .. (#C.zones(OBJ[o.k], image(o)) > 0 and "R1 : couleurs   " or "") .. (o.deb and "B : retour" or fixe(o.k) and "B : annuler" or "B : ranger")
end
-- une grille d'images, la case choisie en jaune ; ob : liste d'objets (5 par ligne) ou de rubriques (4 par ligne)
local function grille(titre, L, i, col, ob, cellule)
  boite(10, 44, 620, 428); G.setFont(F.m); G.printf(titre, 20, 50, 600, "center")
  local cw, ch, lig = 600 / col, ob and 92 or 114, 3
  local l0 = math.max(0, math.min(math.floor((i - 1) / col) - 1, math.ceil(#L / col) - lig))   -- la liste suit le choix
  for n = l0 * col + 1, math.min(#L, (l0 + lig) * col) do
    local x, y = 20 + (n - 1) % col * cw, 84 + (math.floor((n - 1) / col) - l0) * ch
    if n == i then G.setColor(1, .9, .68); G.rectangle("fill", x + 2, y + 1, cw - 4, ch - 3, 12); G.setColor(.79, .64, .35); G.setLineWidth(3); G.rectangle("line", x + 2, y + 1, cw - 4, ch - 3, 12) end
    G.setColor(1, 1, 1); cellule(L[n], x, y, cw, ch)
  end
  G.setColor(.79, .64, .35)   -- petites fleches s'il reste des lignes au-dessus ou au-dessous
  if l0 > 0 then G.polygon("fill", 612, 76, 624, 76, 618, 66) end
  if (l0 + lig) * col < #L then G.polygon("fill", 612, 428, 624, 428, 618, 438) end
  G.setColor(.3, .2, .15); G.setFont(F.s)
end
local function dessineMenu()
  local ob = menu.i; local L, i = ob and RUB[menu.r].L or RUB, ob or menu.r
  grille(ob and RUB[menu.r].n or "Que veux-tu poser ?", L, i, ob and 5 or 4, ob, function(q, x, y, cw, ch)
    vignette(ob and q or q.ic, x + cw / 2, y + (ob and ch / 2 or 45), cw - 22, ob and ch - 16 or 72)
    if not ob then G.setFont(F.s); G.setColor(.3, .2, .15); G.printf(q.court, x, y + 84, cw, "center") end
  end)
  if ob then
    local k = L[i]; local a, b = BO.prix(k); G.setFont(F.m); G.printf(OBJ[k].n, 20, 362, 600, "center"); G.setFont(F.s)
    G.printf(S.sac[k] and "Dans ton sac" or a + b == 0 and "Offert" or "[noix]" .. a .. "   [coq]" .. b .. (BO.enPromo(k) and "   Promo !" or "") .. "      " .. BO.encore("d"), 20, 394, 600, "center")
  end
  G.printf(ob and "A : prendre   L1/R1 : section   B : sections   X : fini" or "A : ouvrir   B : fini", 20, ob and 438 or 440, 600, "center")
end
local function dessineDit()   -- vrai si quelqu'un parle, ou si Myah choisit un cadeau
  if DEM.ouvert() then DEM.dessin(boite, F); return true end
  if not dit then return false end
  boite(30, 350, 580, 112); G.setFont(F.m); G.print(dit.nom, 148, 353); G.print(dit[dit.i], 148, 388)
  local im = dit.k and img(dit.k == "trouvetout" and "assets/ui/carre/trouvetout.png" or "assets/ile/hab/" .. dit.k .. "_t.png"); if im then G.setColor(1, 1, 1); G.draw(im, 42, 360, 0, 92 / im:getWidth(), 92 / im:getHeight()) end
  local c = dit.i == #dit and dit.choix
  if dit.i == #dit and not c and (dit.offre or dit.plus) then local p = dit.plus or {}; local x = dit.offre and (p.y and "cadeau" or "offrir un cadeau") or p.x and p.x[1]
    if x or p.y then c = "A : au revoir" .. (x and "   X : " .. x or "") .. (p.y and "   Y : " .. p.y[1] or "") end end
  if c then G.setFont(F.s); local w = math.max(380, ECRIT.largeur(c) + 36); boite(320 - w / 2, 308, w, 34); G.printf(c, 320 - w / 2, 314, w, "center") end
  return true
end
local function dessineInfo(y) if infoT > 0 and not dit and not DEM.ouvert() and not OUT.sac() then G.setFont(F.s); local w = math.max(380, ECRIT.largeur(info) + 36); boite(320 - w / 2, y, w, 34); G.printf(info, 320 - w / 2, y + 6, w, "center") end end
function love.draw()
  if MER.on() then
    MER.dessin(); G.setFont(F.s); local s = "[coq]" .. S.coq .. "  [perle]" .. (S.perles or 0); boite(8, 8, ECRIT.largeur(s) + 24, 30); G.print(s, 20, 12)
    local a = MER.aide(); if a then local w = ECRIT.largeur(a) + 32; boite(632 - w, 8, w, 32); G.printf(a, 632 - w, 14, w, "center") end
    dessineInfo(50); MER.rideau(); G.setColor(1, 1, 1); return
  end
  if INT.on then
    INT.dessin(dit or DEM.ouvert() or BO.ouvert()); if BO.ouvert() then BO.dessin(F) end; dessineDit()
    dessineInfo(6)
    G.setColor(1, 1, 1); return
  end
  if FE.tente() then FE.dessin(); if not dessineDit() then FE.aide(boite, F, ECRIT.largeur) end; dessineInfo(6); FE.rideau(); G.setColor(1, 1, 1); return end
  G.push(); G.translate(320, 240); G.scale(Z); G.translate(-cam.x, -cam.y)
  decor(); local n = nuit(); local r, g, b = 1 - .38 * n, 1 - .32 * n, 1 - .12 * n; G.setColor(r, g, b)
  OUT.dessinEau(r, g, b)
  local L = JEU.actif() and { { y = JEU.profondeur(), f = JEU.myah } } or FE.actif() and {} or { { y = S.y, f = function() dessineMyah(); OUT.dessinGeste() end } }; GENS.dessins(L); OUT.dessins(L); FE.dessins(L)
  for _, o in ipairs(S.o) do L[#L + 1] = { y = OBJ[o.k].sol and -1 or o.y, f = function() dessine(o); JEU.effets(o) end } end
  if not pose then for _, o in ipairs(S.o) do local x, y = porte(o); if x and (x - S.x) ^ 2 + (y - S.y) ^ 2 < 120 ^ 2 then L[#L + 1] = { y = -.5, f = function() halo(x, y + 5) end } end end end
  table.sort(L, function(a, c) return a.y < c.y end)
  for _, q in ipairs(L) do q.f() end
  JEU.lueurs(); G.setColor(r, g, b)
  if pose then   -- objet bien plein, un anneau vert ou rouge dit si la place est bonne
    local rr = rayon(OBJ[pose.k]) + 5; if peutPoser() then G.setColor(.3, .85, .35) else G.setColor(.95, .3, .25) end
    G.setLineWidth(3); G.ellipse("line", pose.x, pose.y - 3, rr, rr * .4); G.setColor(r, g, b); dessine(pose)
  end
  G.pop()
  G.setFont(F.s); local hud = ("Jour %d  %02d:%02d   [noix]%d  [coq]%d"):format(S.jour, math.floor(S.min / 60), math.floor(S.min % 60), S.noix, S.coq) .. ((S.fleurs or 0) > 0 and "  [fleur]" .. S.fleurs or "") .. ((S.poi or 0) > 0 and "  [poi]" .. S.poi or ""); if OUT.sac() ~= "carnet" then boite(8, 8, ECRIT.largeur(hud) + 24, 30); G.print(hud, 20, 12) end
  if menu then dessineMenu()
  elseif dessineDit() then
  elseif C.ouverte() then C.dessin(boite, F)
  elseif pose then
    local s = aide(pose)
    G.setFont(F.s); local w = F.s:getWidth(s) + 28; boite(320 - w / 2, 436, w, 32); G.printf(s, 320 - w / 2, 442, w, "center")
  elseif OUT.sac() == "carnet" then CAR.dessin(F)
  elseif OUT.sac() == "tel" then TEL.dessin()
  elseif OUT.sac() then OUT.dessinSac(boite, F, ECRIT.icone)
  elseif FE.actif() then FE.aide(boite, F, ECRIT.largeur)
  elseif JEU.actif() then local s = JEU.aide(); G.setFont(F.s); local w = ECRIT.largeur(s) + 32; boite(320 - w / 2, 436, w, 32); G.printf(s, 320 - w / 2, 442, w, "center")
  else
    if not OUT.geste() then local s = proche(26) and { "X : aménager", "Y : déplacer" } or { "X : aménager" }; G.setFont(F.s); boite(492, 8, 140, 4 + #s * 26); for i, q in ipairs(s) do G.printf(q, 492, 12 + (i - 1) * 26, 140, "center") end end
    local o = not OUT.geste() and pasDePorte(); OUT.hud(F, boite, ECRIT.largeur, o)
    if o then G.setFont(F.m); local s = "Veux-tu entrer " .. chezQui(o) .. " ?"; local w = F.m:getWidth(s) + 40; w = math.min(w, 448); boite(328 - w / 2, 396, w, 74); G.printf(s, 328 - w / 2, 402, w, "center"); G.setFont(F.s); G.printf("A : entrer", 328 - w / 2, 438, w, "center") end
  end
  dessineInfo(50); MER.rideau(); FE.rideau()
  G.setColor(1, 1, 1)
end
do local dessin0, maj0 = love.draw, love.update
  love.update = function(dt) if JOU.ouvert() then return JOU.maj(math.min(dt, .05)) end; if not arret and not DEB.ouvert() then maj0(dt) end end   -- le temps s'arrete pendant les mini-jeux
  love.draw = function() if DEB.ouvert() then return DEB.dessin() end; if JOU.ouvert() and JOU.scene() ~= "toys" then return JOU.dessin() end; dessin0(); if JOU.ouvert() then return JOU.dessin() end; if not arret then return end
    G.setColor(.06, .07, .2, .45); G.rectangle("fill", 0, 0, 640, 480); boite(130, 160, 380, 170); G.setFont(F.m); G.printf("C'est enregistré !", 130, 176, 380, "center"); G.setFont(F.s); G.printf("A : continuer", 130, 218, 380, "center"); G.printf("X : mes parties", 130, 250, 380, "center"); G.printf("Y : quitter le jeu", 130, 282, 380, "center"); G.setColor(1, 1, 1)
  end
end
DEB = require("debut")({ S = S, HAB = HAB, F = F, img = img, boite = boite, vignette = vignette, lire = lire, charger = charger, sauver = sauver, pret = pret, police = function(n) return police(n) end, fichier = function(f) fichier = f end,
  effacer = function(f) love.filesystem.remove(f .. ".lua"); love.filesystem.remove(f .. "_secours.lua") end,
  poser = function(k) pose = { k = k, x = 560, y = 430, v = 0, deb = true } end })
CAR = require("carnet")({ S = S, OBJ = OBJ, CARTE = CARTE, img = img, sauver = sauver, maj = function(n) return n:sub(1, 1):upper() .. n:sub(2) end })
TEL = require("amis")({ S = S, HAB = HAB, F = F, img = img, bouge = bouge, parler = parler, fete = function() return FE end, ferme = function() OUT.sac(false) end })
OUT = require("outils")({ telephone = function(x, y, h) return TEL.telephone(x, y, h) end, fleur = CAR.fleur, S = S, OBJ = OBJ, CARTE = CARTE, img = img, me = me, dans = dans, dire = dire, sauver = sauver, nuit = function() return nuit() end, plonge = function() MER.entre() end,
  autre = function() local m = JEU.cible(); return m and "A : " .. m end,
  visible = function(x, y) return math.abs(x - cam.x) < 320 / Z + 70 and math.abs(y - cam.y) < 240 / Z + 60 end })
local function vue(x, y) return math.abs(x - cam.x) < 320 / Z + 45 and y > cam.y - 240 / Z - 8 and y < cam.y + 240 / Z + 90 end
JEU = require("jeux")({ S = S, OBJ = OBJ, HAB = HAB, img = img, C = C, F = F, me = me, temps = OUT.temps, nuit = function() return nuit() end, libre = libre, dire = dire, parler = parler, sauver = sauver, planche = planche,
  gens = function() return GENS end, fete = function() return FE end, visible = function(x, y) return math.abs(x - cam.x) < 320 / Z + 100 and math.abs(y - cam.y) < 240 / Z + 160 end })
FE = require("soiree")({ amis = TEL, S = S, OBJ = OBJ, HAB = HAB, img = img, C = C, F = F, me = me, temps = OUT.temps, nuit = function() return nuit() end, libre = libre, dans = dans, dire = dire, parler = parler, sauver = sauver, MYAH = MYAH, myah = dessineMyah, visible = vue,
  gens = function() return GENS end, jeu = function() return JEU end, matin = function() BO.mue(true) end, dedans = function() return INT.on end, parle = function() return dit or DEM.ouvert() end, occupe = function() return menu or pose or dit or DEM.ouvert() or OUT.geste() or OUT.sac() or C.ouverte() or infoT > 0 end })
MER = require("plongee")({ S = S, OBJ = OBJ, CARTE = CARTE, img = img, dire = dire, sauver = sauver, nuit = function() return nuit() end, nage = OUT.nage, temps = OUT.temps, arret = function() return dit end })
JOU = require("minijeux")({ S = S, F = F, img = img, boite = boite, sauver = sauver, direction = direction, largeur = ECRIT.largeur, police = function(n) return police(n) end })
INT = require("interieur")({ jouets = function() JOU.ouvrir() end, fete = function() return FE end, bo = function() return BO end, parle = function() return dit or DEM.ouvert() end, gens = function() return GENS end, dem = function() return DEM end, parler = parler, HAB = HAB, habitant = function(k) return GENS.chez(k) end, C = C, S = S, OBJ = OBJ, img = img, dans = dans, dire = dire, sauver = sauver, myah = dessineMyah, me = me, boite = boite, F = F })
DEM = require("demandes")({ dort = function() return INT.hote() == "dort" end, S = S, OBJ = OBJ, C = C, img = img, dire = dire, parler = parler, sauver = sauver, dedans = function() return INT.on end, enfant = function(a) return a.dedans and not a.dort and love.math.random() < .5 end })
GENS = require("habitants")({ DEM = DEM, F = F, dans = dans, image = image, chezQui = function() return INT.on and INT.k end, S = S, OBJ = OBJ, img = img, libre = libre, porte = porte, parler = parler, dire = dire, sauver = sauver, MYAH = MYAH,
  pris = function(k) return FE.pris(k) end, calme = function() return FE.actif() end,
  dedans = function() return INT.on or FE.tente() end, parle = function() return dit or DEM.ouvert() end, occupe = function() return JEU.actif() or FE.occupe() or MER.occupe() or OUT.geste() or OUT.sac() or menu or pose or dit or DEM.ouvert() or BO.ouvert() or C.ouverte() or infoT > 0 end,
  plein = plein, enMain = function(k) return pose and pose.k == k end,
  visible = vue,
  poserMaison = function(k) pose = { k = k, x = 520, y = 520, v = 0, hab = true } end })
BO = require("boutique")({ S = S, OBJ = OBJ, img = img, F = F, dire = dire, parler = parler, sauver = sauver, vignette = vignette, grille = grille, bouge = bouge,
  dedans = function() return INT.on and INT.k end, occupe = function() return JEU.actif() or FE.occupe() or MER.occupe() or OUT.geste() or OUT.sac() or menu or pose or dit or DEM.ouvert() or BO.ouvert() or C.ouverte() or infoT > 0 end,
  visible = function(x, y) return math.abs(x - cam.x) < 320 / Z + 90 and y > cam.y - 240 / Z - 8 and y < cam.y + 240 / Z + 220 end })
local function ouvrir(k) for r, u in ipairs(RUB) do for i, q in ipairs(u.L) do if q == k then menu = { r = r, i = i }; return true end end end end
if os.getenv("SWA_TEST") then require("essai")({ S = S, INT = INT, C = C, appui = appui, me = me, OBJ = OBJ, RUB = RUB, img = img, image = image, libre = libre, BO = BO, GENS = GENS, DEM = DEM, cam = cam, OUT = OUT, MER = MER, JEU = JEU, FE = FE, CAR = CAR, DEB = DEB, TEL = TEL, JOU = JOU, dansMaison = dansMaison, pasDePorte = pasDePorte, porte = porte, bloque = bloque, infos = function() return infoT > 0 and info end, peutPoser = peutPoser, arret = function() return arret end, charger = charger, parler = parler, tresors = tresors, etat = function() return menu, pose, dit end, ouvrir = ouvrir, aide = aide, F = F }) end
