-- L'interieur des maisons, en simple : jamais de meuble a deplacer a la main.
-- Dans la maison, X : « amenager ». L1, R1 : la section. Haut, bas : le meuble. Gauche, droite : le modele, en images, montre tout de suite.
-- A : installer ou ranger, autant qu'on veut. X : couleurs. Y : toute la collection d'un coup. B : fini.
-- Repere du decor : 2000 x 1125, l'image occupe x 380 a 1700.
-- S.mz[maison] = { emplacement = objet }   S.sm[maison] = { emplacement = motif }   S.coul[maison] = { emplacement = { couleurs } }
return function(T)
  local G, S, OBJ, img, C = love.graphics, T.S, T.OBJ, T.img, T.C
  local EMP, M, PRIX = require("donnees.emplacements"), require("donnees.maison"), require("donnees.prix")
  local COL = PRIX.collections
  local MURS = require("murs")(img, C)
  local I, Z = { on = false }, .575
  local moi = { x = 1060, y = 940, haut = false }
  local ED   -- { i emplacement, j modele, L modeles }
  local HOTE   -- l'habitant chez lui : { etat = "dort" ou "la", joie, der }
  local DO, EAU, ASS   -- Myah dort { t, nuit }, se lave { t }
  local PIED, TETE = { 1052, 830 }, { 1005, 468 }   -- l'echelle
  local function tab(n) S[n] = S[n] or {}; S[n][I.k] = S[n][I.k] or {}; return S[n][I.k] end
  local function meubles() return tab("mz") end
  local function motifs() return tab("sm") end
  local function couleurs(s) local t = tab("coul"); t[s] = t[s] or {}; return t[s] end
  local function acquis(k) return T.bo().acquis(k) end
  local function ami() return T.habitant(I.k) end      -- chez un habitant, c'est lui qui paie
  local function prix(k) if ami() or acquis(k) then return 0, 0 end return T.bo().prix(k) end
  local OFFERT = { sol = {}, mur = {} }
  for t, L in pairs(PRIX.motifs_offerts) do for _, n in ipairs(L) do OFFERT[t][n] = true end end
  local function prixMotif(t, n)
    if n < 0 or ami() or OFFERT[t][n] or acquis(t .. n) then return 0, 0 end
    return T.bo().prix(t .. n)
  end
  local function payer(a, b)
    return T.bo().payer(a, b, "m")
  end
  local function modeles(e)
    local L = {}
    if e.t then   -- sols et murs : celui d'origine, les offerts, puis les autres
      L[1] = -1; for _, n in ipairs(PRIX.motifs_offerts[e.t]) do L[#L + 1] = n end
      for n = 0, 40 do if PRIX.motifs[e.t][n] then L[#L + 1] = n end end
      return L
    end
    for _, c in ipairs(COL) do for _, m in ipairs(e.m) do local k = "k_" .. c .. "_" .. m; if OBJ[k] then L[#L + 1] = k end end end
    return L
  end
  local function nom(e, k)
    if not e.t then return OBJ[k].n end
    return e.n .. " : " .. (k < 0 and "d'origine" or PRIX.motifs[e.t][k] or PRIX.motifs_offerts_noms[e.t][k] or ""):lower()
  end
  local function installe(e) if e.t then return motifs()[e.s] or -1 end return meubles()[e.s] end
  local function choisir(i)
    ED = { i = (i - 1) % #EMP + 1 }; local e = EMP[ED.i]; ED.L = modeles(e); ED.j = 1
    local a = installe(e)
    for j, k in ipairs(ED.L) do if a and k == a or not a and k:find("^k_" .. I.k .. "_") then ED.j = j; break end end
  end
  local function piece(p)   -- la premiere place de la piece d'avant ou d'apres
    local i, n = ED.i, EMP[ED.i].piece
    repeat i = (i - 1 + p) % #EMP + 1 until EMP[i].piece ~= n
    if p < 0 then n = EMP[i].piece; while i > 1 and EMP[i - 1].piece == n do i = i - 1 end end
    choisir(i)
  end
  local function vu(e, i) if ED and ED.i == i then return ED.L[ED.j] end return meubles()[e.s] end   -- ce qu'on voit : l'essai en cours, sinon l'installe
  local function deuxLits() return meubles().lit and meubles().lit2 end
  local function enHaut(e) if e.s == "berceau" then return not deuxLits() end return e.haut or false end
  local function cadre(k, s)   -- x, y, largeur, hauteur, retourne ?
    local b = OBJ[k].kit
    if s == "berceau" then
      local X, Y, f = 1112, 503, true
      if deuxLits() then X, Y = 1066, 764 elseif meubles().lit2 then X, Y, f = 812, 508, false end
      return X - b[3] / 2, Y + b[2], b[3], b[4], f
    end
    return b[1] + (s == "commode" and deuxLits() and -105 or 0), b[2] - 2, b[3], b[4], OBJ[k].kf and true or false
  end

  -- le coffre a jouets : installe d'office chez Myah, a gauche du canape, quelle que soit la maison. A : les mini-jeux (minijeux.lua). Il ne se range pas.
  local COF = { x = 812, y = 768, w = 66, h = 52.5 }   -- milieu et pied
  local function coffre() return I.k ~= "arbre" and I.k ~= "hote" and not ami() end
  function I.entrer(k, o)
    I.on, I.k = true, k; ED, DO, EAU = nil, nil, nil; moi.x, moi.y, moi.haut = 1130, 950, false; T.me.dir = "up"
    I.facade = o and o.c; local e = T.gens().chezLui(k); HOTE = e and { etat = e, dedans = true, dort = e == "dort" } or nil
  end
  local function sortir() I.on = false; ED = nil; MURS.libere(); T.sauver() end
  local SALON = { { 962, 826 }, { 1120, 826 }, { 1236, 878 }, { 1228, 955 }, { 1116, 985 }, { 960, 974 } }   -- chez Monsieur Trouvetout, on reste devant son bureau
  local function sol(x, y) if I.k == "arbre" then return T.dans(SALON, x, y) end if moi.haut then return T.dans(M.piece_haut, x, y) end return T.dans(M.piece_bas, x, y) or y < 975 and y > 760 and x > 720 and x < 1330 and T.dans({ { 640, 830 }, { 760, 755 }, { 1300, 755 }, { 1405, 830 }, { 1300, 926 }, { 1060, 978 }, { 840, 962 } }, x, y) end
  local hote
  local PLEIN = { lit = 1, lit2 = 1, evier = 1, frigo = 1, cuisson = 1, armoire = 1, commode = 1, lavabo = 1, wc = 1, biblio = 1 }   -- contre un mur : on ne passe ni dedans ni derriere
  local function gene(x, y)
    if coffre() and not moi.haut then local u, v = (x - COF.x) / (COF.w * .42 + 14), (y - COF.y + COF.w * .15) / (COF.w * .18 + 8); if u * u + v * v < 1 then return true end end
    if HOTE and not moi.haut then local e, a, b = hote(); if e == "debout" and ((x - a) / 48) ^ 2 + ((y - b) / 22) ^ 2 < 1 then return true end end
    for _, e in ipairs(EMP) do local k = not e.t and meubles()[e.s]; if k and enHaut(e) == moi.haut then
      local a, b, w, h = cadre(k, e.s); local r = w * .42; local u, v = (x - a - w / 2) / (r + 14), (y - b - h + r * .35) / (r * .42 + 8); if u * u + v * v < 1 then return true end
      if PLEIN[e.s] and math.abs(x - a - w / 2) < w * .42 and y > b + h * .4 and y < b + h then return true end end end
  end
  local DEB = { 940, 905 }   -- ou il se tient, debout
  function hote()   -- "dort", "assis" ou "debout", et l'endroit ou lui parler
    if not HOTE then return end
    if HOTE.etat == "la" and not HOTE.joie and not T.parle() and T.gens().chezLui(I.k) == "dort" then HOTE.etat, HOTE.dort = "dort", true end   -- c'est l'heure : il va au lit
    local m = meubles()
    if HOTE.etat == "dort" and m.lit then local x, y, w, h = cadre(m.lit, "lit"); return "dort", x + w / 2, y + h - 30, true end
    if m.fauteuil and not HOTE.joie then local x, y, w, h = cadre(m.fauteuil, "fauteuil"); return "assis", x + w / 2, y + h, false end
    return "debout", DEB[1], DEB[2], false
  end
  I.hote = function() return hote() end
  I.peut = function(x, y) return sol(x, y) and not gene(x, y) end   -- pour les essais
  local function hotePres()
    local e, x, y, haut = hote(); if not e or haut ~= moi.haut then return end
    return (moi.x - x) ^ 2 + ((moi.y - y) * 1.3) ^ 2 < (e == "debout" and 130 or 160) ^ 2
  end
  function I.pas(dt, x, y)
    if HOTE and HOTE.joie and not T.parle() then HOTE.joie = HOTE.joie - dt; if HOTE.joie <= 0 then HOTE.joie = nil end end
    if DO then
      DO.t = DO.t + dt
      if DO.nuit and not DO.fait and DO.t > 5 then   -- le matin arrive pendant que l'ecran est noir
        DO.fait = true; if S.min > 12 * 60 then S.jour = S.jour + 1 end; S.min = 7 * 60; T.sauver()
        local f = T.bo().mue(true); if f then I.k = f; I.facade = nil end
      end
      if DO.nuit and DO.t > 6.4 then DO = nil; T.dire("Bonjour Myah ! Bien dormi ?") end
      return
    end
    if EAU then EAU.t = EAU.t + dt; return end
    if ASS then ASS.t = ASS.t + dt; if ASS.t > .4 and (x ~= 0 or y ~= 0) then ASS = nil end return end
    if ED or x == 0 and y == 0 then return end
    local n, m, deja = moi.x + x * 190 * dt, moi.y + y * 130 * dt, gene(moi.x, moi.y)
    if sol(n, moi.y) and (deja or not gene(n, moi.y)) then moi.x = n end
    if sol(moi.x, m) and (deja or not gene(moi.x, m)) then moi.y = m end
  end
  local function pres(p, r) return (moi.x - p[1]) ^ 2 + ((moi.y - p[2]) * 1.5) ^ 2 < r * r end
  local function litPres()
    if not moi.haut or ami() then return end
    local b, m
    for _, s in ipairs({ "lit", "lit2" }) do local k = meubles()[s]; if k then
      local x, y, w, h = cadre(k, s); local d = math.sqrt((moi.x - x - w / 2) ^ 2 + ((moi.y - y - h + 30) * 1.2) ^ 2); if d < 165 and (not m or d < m) then b, m = s, d end end end
    return b
  end
  local function eauPres()
    local k = not moi.haut and not ami() and meubles().bain; if not k or moi.x < 1090 then return end
    local x, y, w, h = cadre(k, "bain"); local r = w * .42; return ((moi.x - x - w / 2) / (r + 40)) ^ 2 + ((moi.y - y - h + r * .35) / (r * .42 + 30)) ^ 2 < 1   -- tout contre la douche ou la baignoire
  end
  local function siegePres()   -- le canape ou le fauteuil, s'il est libre
    if moi.haut then return end
    local b, m; for _, s in ipairs({ "canape", "fauteuil" }) do local k = meubles()[s]
      if k and not (s == "fauteuil" and hote() == "assis") and not (s == "canape" and I.k == "ananas" and HOTE and not T.fete().pris("ananas2")) then
        local x, y, w, h = cadre(k, s); local d = math.sqrt((moi.x - x - w / 2) ^ 2 + ((moi.y - y - h) * 1.3) ^ 2); if d < 105 and (not m or d < m) then b, m = s, d end end end
    return b
  end
  local function geste()   -- ce que fait A ici : un seul geste, le plus proche
    if I.k == "arbre" then if (moi.x - 905) ^ 2 + (moi.y - 800) ^ 2 < 185 ^ 2 then return "boutique", "boutique" end return end
    if pres(moi.haut and TETE or PIED, 70) then return "echelle", "échelle" end
    if coffre() and not moi.haut and pres({ COF.x, COF.y }, 88) then return "coffre", "mini-jeux" end
    if litPres() then return "lit", "dormir" end
    if eauPres() then return "eau", meubles().bain:find("_dch$") and "douche" or "bain" end
    if siegePres() then return "siege", "s'asseoir" end
    if hotePres() then return "ami", HOTE.etat == "dort" and "regarder" or "parler" end
    if pres(moi.haut and TETE or PIED, 90) then return "echelle", "échelle" end
  end
  function I.appui(b)
    if DO then if not DO.nuit and (b == "a" or b == "b") then DO = nil end return end
    if EAU then if b == "a" or b == "b" then EAU = nil; T.dire("Toute propre !") end return end
    if ASS then if b == "a" or b == "b" then ASS = nil end return end
    if ED then
      local e, k = EMP[ED.i], ED.L[ED.j]
      if b == "up" then choisir(ED.i - 1) elseif b == "down" then choisir(ED.i + 1)
      elseif b == "l1" then piece(-1) elseif b == "r1" then piece(1)
      elseif b == "right" then ED.j = ED.j % #ED.L + 1 elseif b == "left" then ED.j = (ED.j - 2) % #ED.L + 1
      elseif b == "a" and e.t then
        if installe(e) == k then if k >= 0 then motifs()[e.s] = nil; choisir(ED.i); T.dire("Comme au début"); T.sauver() end return end
        local p, q = prixMotif(e.t, k)
        if payer(p, q) then if p + q > 0 then T.bo().acquiert(e.t .. k) end; motifs()[e.s] = k >= 0 and k or nil; tab("coul")[e.s] = nil; T.dire("Installé !"); T.sauver() end
      elseif b == "a" then
        if meubles()[e.s] == k then meubles()[e.s] = nil; T.dire("Rangé"); T.sauver(); return end
        local p, q = prix(k); if payer(p, q) then if not ami() then T.bo().acquiert(k) end; meubles()[e.s] = k; tab("coul")[e.s] = nil; T.dire("Installé !"); T.sauver() end
      elseif b == "x" then   -- repeindre ce qui est installe
        if installe(e) ~= k then return T.dire("Installe-le d'abord.") end
        C.ouvrir(e.t and { { 1, e.n } } or C.zones(OBJ[k], OBJ[k].image), couleurs(e.s), T.sauver)
      elseif b == "y" and not e.t then   -- toute la collection montree, 15 % de moins
        local c = k:match("^k_(%w-)_"); local L = {}
        for _, f in ipairs(EMP) do if not f.t and f.s ~= "lit2" and f.s ~= "berceau" then local m = "k_" .. c .. "_" .. f.m[1]; if OBJ[m] then L[f.s] = m end end end
        local P, Q = 0, 0; if not ami() then P, Q = T.bo().prixCollection(c) end
        if ED.tout ~= c then ED.tout = c; T.dire(P + Q == 0 and "Encore Y : tout installer" or "Tout : [noix]" .. P .. "  [coq]" .. Q .. "   Encore Y ?"); return end
        if ami() or T.bo().collection(c) then for s, m in pairs(L) do if meubles()[s] ~= m then tab("coul")[s] = nil end; meubles()[s] = m end; T.dire("Tout est installé !"); T.sauver() end
        ED.tout = nil
      elseif b == "b" then ED = nil; if ami() then T.dem().finDeco(I.k) end; if gene(moi.x, moi.y) then moi.x, moi.y, moi.haut = 1130, 950, false end end
      return
    end
    if b == "x" and I.k == "arbre" then return
    elseif b == "x" then   -- chez un habitant, on commence par ce qu'il attend
      local n, v = 1, ami() and T.dem().veut(I.k)[1]; for i, e in ipairs(EMP) do if e.s == v then n = i end end; choisir(n)
    elseif b == "b" then sortir()
    elseif b == "a" then
      local g = geste()
      if g == "boutique" then T.bo().parle()
      elseif g == "echelle" then if moi.haut then moi.x, moi.y, moi.haut = PIED[1], PIED[2] + 14, false else moi.x, moi.y, moi.haut = TETE[1], TETE[2], true end
      elseif g == "lit" then DO = { t = 0, s = litPres(), nuit = S.min >= 19 * 60 or S.min < 6 * 60 }
      elseif g == "ami" then
        local H = T.HAB[I.k]
        if hote() == "dort" then T.parler("Chut…", { H.dd }, I.k) else T.gens().parlant = HOTE; T.dem().parle(I.k, HOTE) end
      elseif g == "coffre" then T.jouets()
      elseif g == "eau" then EAU = { t = 0 }
      elseif g == "siege" then ASS = { t = 0, s = siegePres() }; T.me.marche = false
      elseif not moi.haut and moi.y > 930 then sortir() end
    end
  end

  ---------------------------------------------------------------- dessin
  local function decoupe(L, f)   -- dessine f seulement dans le contour L
    local p = {}; for _, q in ipairs(L) do p[#p + 1] = q[1]; p[#p + 1] = q[2] end
    local ok, tri = pcall(love.math.triangulate, p); if not ok then return end
    G.stencil(function() for _, t in ipairs(tri) do G.polygon("fill", t) end end, "replace", 1)
    G.setStencilTest("greater", 0); f(); G.setStencilTest()
  end
  -- le bord de la maison : la cuisine passe derriere, jamais par-dessus
  local BORD = { { 1700, 560 }, { 640, 560 }, { 640, 660 }, { 622, 680 }, { 618, 700 }, { 613, 720 }, { 605, 740 }, { 604, 760 }, { 606, 780 }, { 609, 800 }, { 614, 820 }, { 620, 840 }, { 630, 860 }, { 641, 880 }, { 658, 900 }, { 692, 920 }, { 736, 940 }, { 794, 960 }, { 897, 980 }, { 1700, 980 } }
  local function meuble(k, s)
    local im = img(OBJ[k].image); if not im then return end
    local x, y, w, h, f = cadre(k, s); local t = S.coul and S.coul[I.k]
    local c = meubles()[s] == k and t and t[s]   -- la couleur va avec le meuble installe, pas avec un essai
    local function d() C.draw(img, OBJ[k].image, OBJ[k].zones, c, f and x + w or x, y, 0, (f and -1 or 1) * w / im:getWidth(), h / im:getHeight()) end
    if s == "evier" then decoupe(BORD, d) else d() end
    return x, y, w, h, f, c
  end
  local OREILLER = { chat = { .3, .285 }, coquillage = { .3, .31 }, cygne = { .3, .335 }, noix = { .3, .315 }, simple = { .3, .29 }, theiere = { .33, .33 }, nuage = { .31, .29 }, fleur = { .31, .3 }, ananas = { .31, .41 } }
  local function dormeuse(k, s, qui)
    local x, y, w, h, f, c = meuble(k, s); if not x then return end
    local a, b = img("assets/ile/hab/dodo_" .. (qui or "myah") .. ".png"), img("assets/ile/hab/dodo_c1.png"); if not a or not b then return end
    local n, double = k:match("^k_(%w-)_"), k:find("_litd")
    local P = double and (n == "theiere" and { .28, .38 } or n == "ananas" and { .25, .44 } or { .25, .35 }) or OREILLER[n] or OREILLER.simple
    local e = 122 / a:getWidth(); local X, Y = f and x + w - P[1] * w or x + P[1] * w, y + P[2] * h
    local v = e * (1 + .012 * math.sin(DO.t * 1.6))   -- elle respire doucement
    G.draw(a, X, Y, 0, f and -e or e, v, a:getWidth() * .3125, a:getHeight() * .452)
    if c and c[2] then G.setColor(C.rgb(c[2])) else G.setColor(.965, .91, .81) end
    G.draw(b, X, Y, 0, f and -e or e, v, b:getWidth() * .3125, b:getHeight() * .452); G.setColor(1, 1, 1)
  end
  -- le bain et la douche : Myah dans la mousse, le bord de la baignoire ou le rideau repassent devant elle
  local BD, BF = { { .08, .5 }, { .12, .56 }, { .22, .605 }, { .41, .6 }, { .7, .455 }, { .88, .32 } }, { { .88, .22 }, { .76, .165 }, { .5, .25 }, { .2, .36 }, { .08, .44 } }
  local BT, DT = { theiere = { .13, .02, .8, .92 }, cygne = { 0, .1, 1, .9 } }, { noix = .1, chat = .03, cygne = .05, theiere = .05 }
  local douche
  local function baigneuse(k)
    local x, y, w, h = meuble(k, "bain"); local im = img("assets/myah/shower2.png"); if not x or not im then return end
    local n, t = k:match("^k_(%w-)_"), EAU.t
    local suite = { 0, 1, 2, 3, 4, 5, 4, 3, 2, 1 }; local i = suite[math.floor(t / .2) % 10 + 1]
    if k:find("_dch$") then
      local d = DT[n] or 0; local function P(a, b) return { 1201.9 + a * 127.1, 588 + b * 191.9 } end
      douche = douche or {}; douche[i] = douche[i] or G.newQuad(i * 123, 0, 123, 162, im:getDimensions())
      decoupe({ P(.49, .3 + d), P(.89, .165 + d), P(.89, .815), P(.49, .925) }, function()
        G.setColor(.75, .89, .96); G.setLineWidth(1.6)
        for j = 0, 15 do local u = (t * 1.5 + j * .37) % 1; local q = P(.6 + j * 5 % 16 / 16 * .24, .3 + u * .55); G.line(q[1], q[2], q[1] - 1, q[2] + 8) end
        G.setColor(1, 1, 1); local q = P(.68, .87); G.draw(im, douche[i], q[1], q[2], 0, 112 / 162, 112 / 162, 61.5, 162)
      end)
      return
    end
    local q = BT[n] or { 0, 0, 1, 1 }; local function P(p) return { x + (q[1] + p[1] * q[3]) * w, y + (q[2] + p[2] * q[4]) * h } end
    local D, L = {}, {}; for j, p in ipairs(BD) do D[j] = P(p); L[j] = D[j] end; for _, p in ipairs(BF) do L[#L + 1] = P(p) end
    decoupe(L, function()
      G.setColor(.81, .91, .96); G.rectangle("fill", x, y, w, h)
      for j = 0, 15 do local u = j / 15; if j % 2 == 1 then G.setColor(.93, .97, .99) else G.setColor(.87, .94, .97) end
        G.circle("fill", x + (q[1] + (.1 + u * .78) * q[3]) * w, y + (q[2] + (.52 - u * .26 + (j % 3 - 1) * .06) * q[4]) * h + math.sin(t * 1.5 + j) * .7, 8 + j * 5 % 4) end
      G.setColor(1, 1, 1)
    end)
    local cx, cy, e = x + (q[1] + .43 * q[3]) * w, y + (q[2] + .52 * q[4]) * h, 112 / 162
    local haut = {}; for j, p in ipairs(D) do haut[j] = p end
    haut[#haut + 1] = { x + w + 60, D[6][2] }; haut[#haut + 1] = { x + w + 60, y - 160 }; haut[#haut + 1] = { x - 60, y - 160 }; haut[#haut + 1] = { x - 60, D[1][2] }
    douche = douche or {}; douche.b = douche.b or G.newQuad(0, 0, 123, 132, im:getDimensions())
    decoupe(haut, function() G.draw(im, douche.b, cx, cy + math.sin(t * 1.7) * 1.2, 0, e, e, 58, 102) end)
    for j = 0, 5 do local u = (t * .16 + j / 6) % 1; G.setColor(1, 1, 1, math.sin(u * math.pi) * .8); G.setLineWidth(1.4)
      G.circle("line", x + w * (.12 + j * 7 % 6 * .14) + math.sin(t * 1.3 + j * 2) * 5, y + h * .35 - u * 85, 3 + j % 3 * 1.6) end
    G.setColor(1, 1, 1)
  end
  local function endormi(k, s, qui)   -- un habitant dans son lit, sous un drap de la couleur du lit
    if qui ~= "chat" and qui ~= "theiere" then DO = { t = love.timer.getTime() }; dormeuse(k, s, qui); DO = nil; return end
    local x, y, w, h, f, c = meuble(k, s); local a, b = img("assets/ile/hab/" .. qui .. "_s.png"), img("assets/ile/hab/" .. qui .. "_c.png"); if not x or not a or not b then return end
    local n = k:match("^k_(%w-)_"); local P = k:find("_litd") and { .25, .35 } or OREILLER[n] or OREILLER.simple
    local e = (qui == "chat" and 118 or 104) / a:getWidth(); local X, Y, m = f and x + w - P[1] * w or x + P[1] * w, y + P[2] * h, f and -1 or 1; local v = e * (1 + .014 * math.sin(love.timer.getTime() * 1.6))
    G.draw(a, X, Y, .4 * m, m * e, v, a:getWidth() * .19, a:getHeight() * .55)
    if c and c[2] then G.setColor(C.rgb(c[2])) else G.setColor(.965, .91, .81) end
    G.draw(b, X, Y, .4 * m, m * e, v, b:getWidth() * .19, b:getHeight() * .55); G.setColor(1, 1, 1)
  end
  local FES = { chat = .42, noix = .5, coquillage = .42, theiere = .42, ananas = .36, ananas2 = .5 }
  local function assis(k, qui, h, x, y, f)   -- dans son fauteuil
    local im, d = img("assets/ile/hab/" .. qui .. "_a.png"), img("assets/ile/hab/" .. qui .. "_f.png"); if not im or not d then return end
    local z = h * (qui == "ananas2" and T.HAB.ananas.e.h or T.HAB[qui].h) / d:getHeight(); G.draw(im, x, y, 0, f and -z or z, z * (1 + .005 * math.sin(love.timer.getTime() * 2)), im:getWidth() * FES[qui], im:getHeight())
  end
  local function habitants(L, haut)   -- ceux qui sont chez eux
    local e, x, y = hote(); if not e or haut then return end
    local GE = T.gens(); local function bulle(a, b) if not T.parle() and T.dem().attend(I.k) then GE.bulle(a, b, 2) end end
    if e == "assis" then
      L[#L + 1] = { p = 850.5, f = function() local r = I.k == "ananas" and 13 or 34; assis(I.k, I.k, 124, x + 4, y - r, true); bulle(x, y - r - 118) end }
    elseif e == "debout" then
      L[#L + 1] = { p = y, f = function() if HOTE.joie then GE.joyeux(I.k, x, y, 132, HOTE.joie) else GE.debout(I.k, x, y, 132, hotePres() and "p" or "f", moi.x < x); bulle(x, y - 136) end end }
    end
    if I.k == "ananas" and e ~= "dort" and not T.gens().dodo("ananas2") and not T.fete().pris("ananas2") then   -- Sana, sur le canape ou debout a cote de son papa
      local c = meubles().canape
      if c then local a, b, w, h, f = cadre(c, "canape"); L[#L + 1] = { p = 745.5, f = function() assis("ananas", "ananas2", 124, a + w / 2 + 4, b + h - 24, f) end }
      else L[#L + 1] = { p = DEB[2] - 8, f = function() GE.debout("ananas2", DEB[1] - 82, DEB[2] - 8, 132, "f") end } end
    end
  end
  -- le cabinet de Monsieur Trouvetout : ses meubles { x, y, largeur, hauteur, profondeur }, et lui derriere son bureau
  local TV = { lit = { 715.8, 375, 192.5, 135.9, 500 }, chevet = { 901.4, 333.9, 67.5, 98.6, 422 }, armoire = { 966.6, 267.1, 120.3, 159.9, 420 }, lunette = { 1093.9, 336.2, 68.3, 105.6, 437 }, perchoir = { 1198, 335.4, 70.7, 144.4, 474 },
    poele = { 689.4, 604, 88.5, 202.6, 792 }, colis = { 600.2, 728.3, 124.2, 211.2, 925 }, papier = { 775.6, 732.9, 49.7, 89.3, 815 }, chaise = { 813, 602, 116, 106, 640 }, bureau = { 804.3, 628.9, 187.9, 173.9, 795 }, table = { 758.5, 816, 188.7, 161.5, 965 },
    etagere = { 1026.4, 517.9, 158.4, 229.8, 745 }, fauteuil = { 1107.9, 721.3, 115.7, 132.8, 845 }, miroir = { 1201.1, 583.9, 55.9, 83.9, 0 }, lavabo = { 1191.8, 666.1, 99.4, 118.8, 772 }, bain = { 1295.8, 708.1, 126.6, 118, 812 }, tapis = { 1269.4, 787.3, 82.3, 48.9, 700 }, wc = { 1373.4, 798.1, 73, 68.3, 860 } }
  local function hibou(m)   -- m : ses mains, posees sur le bureau. Il ecrit ; quand Myah s'approche, il la regarde
    local t = love.timer.getTime(); local u = t % 11; local lit = not T.parle() and not geste() and u > 3 and u < 9.5
    local i = lit and 2 or (t % 4.3 < .16 or t % 9.7 > 9.54) and 1 or 0; local im = img("assets/ile/tv/" .. (m and "hibm" or "hib") .. i .. ".png"); if not im then return end
    local w, h = 87, (m and 620 or 550) * .145; G.draw(im, 871, 694, 0, -w / im:getWidth(), h / im:getHeight() * (1 + math.sin(t * 2) * .004), im:getWidth() / 2, 520 / (m and 620 or 550) * im:getHeight())
  end
  local COQUE = { bain = 1, wc = 1, colis = 1 }   -- ne depassent pas des murs de l'arbre
  local function cabinet(L, haut)
    for n, q in pairs(TV) do if (q[2] < 400) == haut then L[#L + 1] = { p = q[5], f = function()
      local im = img("assets/ile/tv/" .. n .. ".png"); if not im then return end
      if n == "bureau" then hibou() end
      local function d() G.draw(im, q[1], q[2], 0, q[3] / im:getWidth(), q[4] / im:getHeight()) end
      if COQUE[n] then decoupe({ { 1436, 600 }, { 1436, 715 }, { 1433, 770 }, { 1421, 811 }, { 1400, 857 }, { 1375, 884 }, { 1332, 917 }, { 1000, 1000 }, { 760, 945 }, { 672, 905 }, { 625, 850 }, { 600, 780 }, { 600, 600 } }, d) else d() end
      if n == "bureau" then hibou(true) end
    end } end end
  end
  local function morceau(n, x, y, w, h) local im = img("assets/ile/i/" .. I.k .. n); if im then G.draw(im, x, y, 0, w / im:getWidth(), h / im:getHeight()) end end
  local function etage(haut, de, a)   -- de, a : seulement les profondeurs entre les deux (ce qui est derriere ou devant l'echelle)
    local L = {}
    for i, e in ipairs(EMP) do if not e.t and enHaut(e) == haut then
      local k = vu(e, i)
      if k then
        local nuit = HOTE and (HOTE.etat == "dort" and e.s == "lit" and I.k or e.s == "lit2" and I.k == "ananas" and T.gens().dodo("ananas2") and not T.fete().pris("ananas2") and "ananas2") and function(a, b) endormi(a, b, e.s == "lit" and I.k or "ananas2") end
        local f = nuit or DO and DO.s == e.s and dormeuse or EAU and e.s == "bain" and baigneuse or meuble
        local p = e.p; if e.s == "berceau" and not haut then p = 752 end
        if p >= (de or 0) and p < (a or 9999) then L[#L + 1] = { p = p, f = function() f(k, e.s) end } end
      end
    end end
    if ASS and not haut then local k = meubles()[ASS.s]; local p = ASS.s == "canape" and 745.6 or 850.6; if k and p >= (de or 0) and p < (a or 9999) then L[#L + 1] = { p = p, f = function()
      local x, y, w, h, f = cadre(k, ASS.s); local im = img("assets/ile/p2/r1.png"); if im then local z = .8; G.draw(im, x + w / 2, y + h - (ASS.s == "canape" and 20 or 30), 0, f and z or -z, z * (1 + .005 * math.sin(ASS.t * 2)), 63, 153) end end } end end
    if moi.haut == haut and not ED and not DO and not EAU and not ASS and moi.y >= (de or 0) and moi.y < (a or 9999) then L[#L + 1] = { p = moi.y, f = function() T.myah(moi.x, moi.y, 132) end } end
    if coffre() and not haut and COF.y >= (de or 0) and COF.y < (a or 9999) then L[#L + 1] = { p = COF.y, f = function()
      local im = img("assets/deco/coffre.png"); if im then G.setColor(1, 1, 1); G.draw(im, COF.x - COF.w / 2, COF.y - COF.h, 0, COF.w / im:getWidth(), COF.h / im:getHeight()) end end } end
    local M2 = {}; if I.k == "arbre" then cabinet(M2, haut) end; if HOTE then habitants(M2, haut) end
    if #M2 > 0 then for _, q in ipairs(M2) do if q.p >= (de or 0) and q.p < (a or 9999) then L[#L + 1] = q end end end
    table.sort(L, function(a, b) return a.p < b.p end); for _, q in ipairs(L) do q.f() end
  end
  local function surfaces()   -- sols et murs, avec l'essai en cours
    local R = {}
    for i, e in ipairs(EMP) do if e.t then
      local m = installe(e); local c = S.coul and S.coul[I.k] and S.coul[I.k][e.s]; c = c and c[1]
      if ED and ED.i == i and ED.L[ED.j] ~= m then m, c = ED.L[ED.j], nil end
      if m >= 0 or c then R[e.r * 2 + (e.t == "mur" and 1 or 0)] = { m = m >= 0 and m or nil, c = c } end
    end end
    return R
  end
  local SECT = {}; for i, e in ipairs(EMP) do if not SECT[#SECT] or SECT[#SECT].n ~= e.piece then SECT[#SECT + 1] = { n = e.piece } end end
  local COURT = { ["Salle de bain"] = "Bain", ["Sols et murs"] = "Sols, murs" }
  local function bandeau(e, k)   -- les sections, le meuble, puis ses modeles en images
    local F = T.F; T.boite(14, 318, 612, 158); G.setFont(F.s)
    for i, s in ipairs(SECT) do local x, on = 22 + (i - 1) * 119.6, s.n == e.piece; if on then G.setColor(.62, .48, .78) else G.setColor(.93, .87, .96) end; G.rectangle("fill", x, 324, 116, 27, 12); if on then G.setColor(1, 1, 1) else G.setColor(.35, .2, .5) end; G.printf(COURT[s.n] or s.n, x, 327, 116, "center") end
    G.setColor(.79, .64, .35); G.polygon("fill", 28, 362, 40, 362, 34, 355); G.polygon("fill", 28, 367, 40, 367, 34, 374)   -- haut, bas : un autre meuble
    G.setColor(.3, .2, .15); G.print(e.n, 48, 353)
    local n = #ED.L; local de = math.max(1, math.min(ED.j - 3, n - 6))
    for i = de, math.min(n, de + 6) do local x, q = 38 + (i - de) * 81, ED.L[i]; local on, la = i == ED.j, installe(e) == q
      if on then G.setColor(1, .9, .68) else G.setColor(1, 1, 1) end; G.rectangle("fill", x, 378, 77, 70, 10); G.setLineWidth(on and 3 or 1.5); G.setColor(.79, .64, .35); G.rectangle("line", x, 378, 77, 70, 10)
      G.setColor(1, 1, 1); local im = e.t and (q >= 0 and img("assets/deco/" .. e.t .. "/" .. q .. "_t.jpg")) or not e.t and img(OBJ[q].image)
      if im and e.t then G.setScissor(x + 7, 384, 63, 58); local z = math.max(63 / im:getWidth(), 58 / im:getHeight()); G.draw(im, x + 7, 384, 0, z, z); G.setScissor()
      elseif im then local z = math.min(67 / im:getWidth(), 60 / im:getHeight()); G.draw(im, x + 38.5, 413, 0, OBJ[q].kf and -z or z, z, im:getWidth() / 2, im:getHeight() / 2)
      else G.setColor(.3, .2, .15); G.printf("Début", x, 402, 77, "center") end
      if la then G.setColor(.35, .75, .4); G.circle("fill", x + 66, 389, 9); G.setColor(1, 1, 1); G.setLineWidth(2.5); G.line(x + 62, 389, x + 65, 392, x + 71, 385) end
    end
    G.setColor(.79, .64, .35); if de > 1 then G.polygon("fill", 20, 413, 31, 405, 31, 421) end; if de + 6 < n then G.polygon("fill", 620, 413, 609, 405, 609, 421) end
  end
  local monte = 0   -- quand on parle, la maison monte un peu : la boite de texte ne cache personne
  function I.dessin(parle)
    local but = parle and not moi.haut and 1 or 0; monte = monte + (but - monte) * math.min(1, love.timer.getDelta() * 7)
    MURS.prepare(I.k, I.facade, surfaces())
    G.clear(.04, .06, .13); G.push(); G.translate(320, (ED and 162 or 240) - 128 * monte); G.scale(ED and .4 or Z); G.translate(-1022, -(ED and 600 or 632)); G.setColor(1, 1, 1)
    MURS.dessin()
    etage(false, 0, 815)
    MURS.etage(I.k); morceau("_ech.png", 700, 380, 640, 480)
    etage(false, 815); MURS.etage(I.k)
    etage(true); morceau("_ram.png", 700, 380, 640, 480)
    if ED and not EMP[ED.i].t and not C.ouverte() then local x, y, w, h = cadre(ED.L[ED.j], EMP[ED.i].s); G.setColor(.45, .85, .4); G.setLineWidth(6); G.rectangle("line", x - 8, y - 8, w + 16, h + 16, 18) end
    G.pop()
    local F = T.F
    if DO then   -- la chambre s'assombrit, de petits « z » montent ; la nuit, un voile noir le temps que le matin arrive
      local a = .34 * math.min(1, DO.t / 1.2); G.setColor(.06, .07, .23, a); G.rectangle("fill", 0, 0, 640, 480)
      local x, y, w, h, f = cadre(meubles()[DO.s], DO.s); x, y = 320 + (x + w * (f and .7 or .3) - 1022) * Z, 240 + (y + h * .2 - 632) * Z
      G.setFont(F.m)
      for i = 0, 2 do local u = (DO.t * .32 + i / 3) % 1; G.setColor(1, 1, 1, math.sin(u * math.pi) * .95); G.print("z", x - 8 + u * 22 + i * 6, math.max(2, y - 20 - u * 40)) end
      if DO.nuit then local n = DO.t < 5 and (DO.t - 3.6) / 1.2 or (6.4 - DO.t) / 1.2; if n > 0 then G.setColor(.02, .03, .08, math.min(1, n)); G.rectangle("fill", 0, 0, 640, 480) end
      else T.boite(210, 440, 220, 32); G.setFont(F.s); G.printf("A : se lever", 210, 446, 220, "center") end
      G.setColor(1, 1, 1); return
    end
    G.setColor(1, 1, 1)
    if C.ouverte() then return C.dessin(T.boite, F) end
    if parle then return end
    if ED then
      local e, k = EMP[ED.i], ED.L[ED.j]; local la = installe(e) == k; local p, q; if e.t then p, q = prixMotif(e.t, k) else p, q = prix(k) end
      bandeau(e, k)
      local pr = la and "Déjà installé" or p + q == 0 and (ami() and "C'est ton ami qui paie" or not e.t and acquis(k) and "À toi" or e.t and acquis(e.t .. k) and "À toi" or "Offert") or "[noix]" .. p .. "  [coq]" .. q .. (T.bo().enPromo(e.t and e.t .. k or k) and "  Promo !" or "")
      if ami() then for _, v in ipairs(T.dem().veut(I.k)) do if v == e.s then pr = T.HAB[I.k].n .. " attend ton choix" end end end
      G.setFont(F.s); G.setColor(.3, .2, .15); G.printf(pr, 340, 353, 262, "right")
      local a = not la and "A : installer   " or e.t and (k >= 0 and "A : enlever   " or "") or "A : ranger   "
      G.printf(a .. (la and "X : couleurs   " or "") .. (e.t and "" or "Y : tout   ") .. "B : fini", 30, 450, 580, "center")
    elseif ASS then T.boite(210, 440, 220, 32); G.setFont(F.s); G.printf("A : se lever", 210, 446, 220, "center")
    elseif EAU then T.boite(210, 440, 220, 32); G.setFont(F.s); G.printf("A : sortir", 210, 446, 220, "center")
    else
      local _, g = geste()
      T.boite(110, 440, 420, 32); G.setFont(F.s)
      G.printf((g and "A : " .. g .. "   " or "") .. (I.k == "arbre" and "" or "X : aménager   ") .. "B : sortir", 110, 446, 420, "center")
    end
  end
  I.libre, I.coffre, I.COF = function(x, y) return sol(x, y) and not gene(x, y) end, coffre, COF
  I.geste, I.assise = geste, function() return ASS end
  I.moi, I.edition, I.dort, I.lave = moi, function() return ED end, function() return DO end, function() return EAU end
  return I
end
