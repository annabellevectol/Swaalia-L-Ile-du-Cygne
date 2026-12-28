-- Les habitants dehors : ils se promenent pres de chez eux. Et le ponton : quelqu'un demande a venir vivre sur l'ile.
-- Un habitant vit ici des que sa maison « m_<qui> » est posee et prete (o.pret = jour de l'emmenagement).
-- Leurs demandes et les cadeaux : demandes.lua.
-- Leur journee : dehors de 8 h a 19 h (ou chez eux de temps en temps), couches de 21 h a 7 h ; 4 jours par semaine, une activite.
-- S.habJ = jour du dernier accord   S.refus = jour du dernier « pas maintenant »
return function(T)
  local G, S, OBJ, img, libre = love.graphics, T.S, T.OBJ, T.img, T.libre
  local D = require("donnees.habitants"); local HAB = D.habitants
  local DEM = T.DEM
  local GES, CARTE = require("donnees.gestes"), require("donnees.carte")
  local A = { L = {} }          -- L : ceux qui se promenent
  local V                       -- celui qui attend pres du ponton
  local ORDRE = { "theiere", "coquillage", "noix", "ananas", "chat" }
  local PAS, VIT = 45, 24       -- longueur d'un cycle de marche, vitesse
  local ACCUEIL = { 425, 598 }  -- la plage, juste a cote du ponton
  -- les marches : images, largeur, hauteur, x de la tete, y des pieds, place de la tete debout (tailles du web : le double d'ici)
  local M = {
    chat_f = { 12, 133, 238, 69.8, 230.5, .552 }, chat_p = { 14, 164, 238, 109.9, 234.4, .621 }, chat_d = { 13, 145, 236, 69.5, 228.8, .486 },
    theiere_f = { 13, 150, 239, 75.1, 231.3, .498 }, theiere_p = { 15, 171, 230, 112.4, 225.7, .619 }, theiere_d = { 13, 142, 244, 69.7, 226.8, .499 },
    coquillage_f = { 14, 142, 236, 61.9, 230, .446 }, coquillage_p = { 13, 148, 235, 91.2, 230.4, .647 }, coquillage_d = { 16, 143, 237, 64.4, 230.7, .434 },
    noix_f = { 12, 196, 239, 98.5, 232.8, .501 }, noix_p = { 14, 164, 233, 108.2, 229.2, .581 }, noix_d = { 14, 201, 238, 98.9, 232.8, .495 },
    ananas_f = { 14, 120, 238, 59.3, 234.6, .497 }, ananas_p = { 15, 120, 239, 61.6, 237.1, .585 }, ananas_d = { 15, 119, 238, 58.9, 235.1, .494 },
    ananas2_f = { 14, 164, 241, 81.6, 236, .498 }, ananas2_p = { 16, 126, 241, 60.2, 237.5, .497 }, ananas2_d = { 15, 163, 240, 81.1, 236.7, .498 },
  }
  local CX = { chat = { f = .56, p = .62, d = .43 }, noix = { f = .5, p = .6, d = .5 }, coquillage = { f = .45, p = .69, d = .37 }, theiere = { f = .5, p = .68, d = .5 }, ananas = { f = .5, p = .58, d = .5 }, ananas2 = { f = .5, p = .52, d = .5 } }
  local function fiche(k) return k == "ananas2" and HAB.ananas.e or HAB[k] end
  local etat = DEM.etat
  local function maison(k) for _, o in ipairs(S.o) do if o.k == "m_" .. k then return o end end end
  local function ici(o) return o and (o.pret or 0) <= S.jour end
  function A.chez(k) return HAB[k] end                       -- une maison d'habitant ?
  function A.arrive(k) local o = maison(k); return o and not ici(o) and HAB[k].n or nil end

  local function loin(x, y, r, sauf)   -- personne a moins de r
    for _, b in ipairs(A.L) do if b ~= sauf and (b.x - x) ^ 2 + ((b.y - y) * 1.5) ^ 2 < r * r then return false end end
    return not (V and V ~= sauf and (V.x - x) ^ 2 + ((V.y - y) * 1.5) ^ 2 < r * r)
  end
  local function place(x, y, r)   -- la place libre la plus proche
    for q = 0, 260, 8 do for i = 0, 15 do
      local a, b = x + math.cos(i * .3927) * q, y + math.sin(i * .3927) * q * .6
      if libre(a, b) and loin(a, b, 34) and (S.x - a) ^ 2 + ((S.y - b) * 1.5) ^ 2 > (r or 40) ^ 2 then return a, b end
    end end
  end
  local function entree(o) local x, y = T.porte(o); return x or o.x, (y or o.y) + 12 end
  local function cache(x, y) return T.dedans() or not T.visible(x, y) end   -- la ou Myah ne regarde pas

  ---------------------------------------------------------------- leur journee
  local RANG = { "noix", "coquillage", "chat", "theiere", "ananas" }
  local JOURS = { { [0] = 0, [2] = 1, [4] = 2, [6] = 3 }, { [1] = 0, [3] = 1, [5] = 2, [6] = 3 } }
  local ACT = D.activites
  function A.plan(k, jour, h)   -- son activite a cette heure ; jamais deux habitants sur la meme en meme temps
    local i = 0; for j, q in ipairs(RANG) do if q == k then i = j - 1 end end
    local W, n = math.floor(jour / 7), JOURS[i % 2 + 1][jour % 7]; if not n then return end
    local a = 8 + 2.75 * ((i + W + n) % 4); local b = a + 2 + (i * 7 + jour * 3) % 4 * .25
    if h >= a and h < b then return ACT[(i + 4 * W + n) % 6 + 1] end
  end
  local function dehors(k)
    local h = S.min / 60; if h < 8 or h >= 19 then return false end
    if not etat(k).bj or A.plan(k, S.jour, h) then return true end
    local i = 0; for j, q in ipairs(RANG) do if q == k then i = j end end
    return (i + math.floor((h - 8) / 2.2) + S.jour) % 3 ~= 0
  end
  function A.dodo(k)   -- l'heure du dodo : 20 h 30 pour Sana, la plus petite, 21 h pour les autres ; 23 h le soir d'une pyjama party
    local h = S.min / 60; if h < 7 then return true end
    return h >= (S.pyj and #S.pyj.l > 0 and S.jour == S.pyj.d and 23 or k == "ananas2" and 20.5 or 21)
  end
  function A.chezLui(k)   -- quand Myah entre : est-il la ? « dort », « la » ou rien
    if not HAB[k] or not ici(maison(k)) then return end
    if T.pris(k) then return end
    for _, a in ipairs(A.L) do if a.de == k then return end end
    return A.dodo(k) and "dort" or "la"
  end
  local function suivre()   -- qui est dehors en ce moment
    for i = #A.L, 1, -1 do local a = A.L[i]
      a.ren = not dehors(a.de) and not T.parle()
      if not maison(a.de) and not T.enMain("m_" .. a.de) or a.ren and cache(a.x, a.y) then table.remove(A.L, i) end
    end
    for _, o in ipairs(S.o) do
      local k = o.k:match("^m_(%w+)$")
      if k and HAB[k] and ici(o) and dehors(k) and T.chezQui() ~= k then
        for _, q in ipairs(k == "ananas" and { "ananas", "ananas2" } or { k }) do
          local la = T.pris(q); for _, a in ipairs(A.L) do la = la or a.k == q end
          if not la then
            local x, y = entree(o)
            if not A.pret or cache(x, y) then x, y = place(x, y)
            elseif not (libre(x, y) and loin(x, y, 30) and (S.x - x) ^ 2 + ((S.y - y) * 1.5) ^ 2 > 34 ^ 2) then x = nil end   -- sous les yeux de Myah : il sort par sa porte, quand le pas est libre
            if x then A.L[#A.L + 1] = { k = q, de = k, x = x, y = y, d = "f", w = 1 + love.math.random() * 3, n = 0 } end
          end
        end
      end
    end
    A.pret = true
  end
  local function voie(a, x, y)   -- un chemin tout droit, sans rien au milieu
    local l = math.sqrt((x - a.x) ^ 2 + (y - a.y) ^ 2); local n = math.ceil(l / 4); local coince = not libre(a.x, a.y)
    for i = 1, n do local u, v = a.x + (x - a.x) * i / n, a.y + (y - a.y) * i / n; if not libre(u, v) and not (coince and i * 4 <= 14) then return false end end
    return true
  end
  local function chemin(a, x, y)   -- le chemin jusqu'a (x, y), de case en case ; rend le point le plus loin qu'on atteint tout droit
    local P, cle = 12, function(i, j) return i * 1000 + j end
    local de, file, n, fin = { [0] = 0 }, { { 0, 0 } }, 1, nil
    while n <= #file and n < 1500 and not fin do
      local i, j = file[n][1], file[n][2]; n = n + 1; local u, v = x + i * P, y + j * P
      if (u - a.x) ^ 2 + (v - a.y) ^ 2 < 40 ^ 2 and voie(a, u, v) then fin = { i, j } end
      for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
        local k = cle(i + d[1], j + d[2]); if not de[k] and libre(u + d[1] * P, v + d[2] * P) then de[k] = { i, j }; file[#file + 1] = { i + d[1], j + d[2] } end
      end
    end
    if not fin then return end
    local bu, bv = x + fin[1] * P, y + fin[2] * P
    while type(de[cle(fin[1], fin[2])]) == "table" do fin = de[cle(fin[1], fin[2])]; local u, v = x + fin[1] * P, y + fin[2] * P; if voie(a, u, v) then bu, bv = u, v end end
    return bu, bv
  end
  local function voieDe(u, v, x, y) return voie({ x = u, y = v }, x, y) end
  local function cacheDerriere(x, y, sauf)   -- derriere une maison ou un grand objet : on ne le verrait pas
    for _, o in ipairs(S.o) do local d = OBJ[o.k]; if o ~= sauf and not d.sol and o.y > y and math.abs(x - o.x) < math.max(d.r or 10, (d.h or 0) * .4) + 12 and o.y - (d.h or 0) < y - 6 then return true end end
  end
  local function siege(o) local d = OBJ[o.k]; return d.ac == "sit" and not d.jp and d.st and d.st[3] == "f" end   -- leurs images assises sont de face
  local function melange(f) local L = {}; for _, o in ipairs(S.o) do if f(o) then table.insert(L, love.math.random(#L + 1), o) end end return L end
  local function eau(x, y) return not T.dans(CARTE.contour, x, y) and not T.dans(CARTE.ponton, x, y) end
  local FRUIT = { coco = true, mangue = true, banane = true }
  local function cherche(a, t)   -- un endroit pour l'activite, avec un chemin libre
    local R = love.math.random
    local function va(x, y, o)
      if not libre(x, y) or not loin(x, y, 40, a) or cacheDerriere(x, y, o) or not voie(a, x, y) then return false end
      for _, q in ipairs(S.o) do local u, v = T.porte(q); if u and (u - x) ^ 2 + (v - y) ^ 2 < 40 ^ 2 then return false end end   -- pas devant une porte
      for _, b in ipairs(A.L) do if b ~= a and (b.but or b.ac) and ((b.but or b.ac).x - x) ^ 2 + ((b.but or b.ac).y - y) ^ 2 < 44 ^ 2 then return false end end
      return true
    end
    local function pres(L, P, dy) for i = 1, math.min(6, #L) do local o = L[i]; for _, p in ipairs(P) do if va(o.x + p, o.y + dy, o) then return { t = t, x = o.x + p, y = o.y + dy, g = p > 0, o = o } end end end end
    if t == "fruit" then return pres(melange(function(o) return FRUIT[o.k] end), { -26, 26, -36, 36, -46, 46 }, 4)
    elseif t == "fleur" then
      local r = pres(melange(function(o) return o.k == "fleur" or o.k:find("^fl_") end), { -22, 22, -30, 30 }, 2); if r then return r end
      for _ = 1, 8 do local x, y = a.x + (R() - .5) * 260, a.y + (R() - .5) * 170; if va(x, y) then return { t = t, x = x, y = y, g = R() < .5 } end end
    elseif t == "peche" or t == "mer" then
      for i = 1, 25 do
        local x, y, g = a.x + (R() - .5) * 460, a.y + (R() - .3) * 380, i % 2 == 0 and 1 or -1; local ex, ey = x + g * 52, y + 24
        if eau(ex, ey) and eau(ex - g * 8, ey) and va(x, y) then return { t = t, x = x, y = y, g = g < 0, ex = ex, ey = ey } end
      end
    elseif t == "assis" then
      for _, o in ipairs(melange(siege)) do for _, p in ipairs({ { 0, 14 }, { 0, 22 }, { 26, 12 }, { -26, 12 }, { 36, 6 }, { -36, 6 } }) do
        if va(o.x + p[1], o.y + p[2], o) then return { t = t, x = o.x + p[1], y = o.y + p[2], o = o } end end end
    elseif t == "repos" then
      for _ = 1, 8 do local x, y = a.x + (R() - .5) * 280, a.y + (R() - .5) * 180; if libre(x - 28, y) and libre(x + 28, y) and va(x, y) then return { t = t, x = x, y = y, g = R() < .5 } end end
    end
  end
  local function pose(o) for _, q in ipairs(S.o) do if q == o then return true end end end
  local function finit(a) a.ac, a.but, a.tx = nil, nil, nil; a.d = "f"; a.w = 1.5 + love.math.random() * 3 end
  local function promene(a, dt)
    a.va = false
    if a.joie then if not T.parle() then a.joie = a.joie - dt; if a.joie <= 0 then a.joie = nil end end return end
    local pres = (a.x - S.x) ^ 2 + (a.y - S.y) ^ 2 < 38 ^ 2 and not T.dedans()
    if a.ac then
      local c = a.ac; c.T = c.T + dt
      if c.o and not pose(c.o) or a.ren or not T.parle() and c.T > c.d and not (pres and c.T < c.d + 20) then finit(a) end
      return
    end
    if T.parle() or pres and not a.ren then a.tx, a.but = nil, nil; a.w = 1.5; return end   -- pres de Myah : il attend, sans gener
    if a.tx then
      local dx, dy = a.tx - a.x, a.ty - a.y; local l = math.sqrt(dx * dx + dy * dy)
      if l < 2 then
        a.tx = nil; a.w = 2 + love.math.random() * 4
        if a.ren == true and a.porte then a.parti = true
        elseif a.but then
          local c = a.but; a.but = nil
          if not c.o or pose(c.o) then a.ac, a.der = c, c.t; c.T = 0; c.d = (c.t == "fruit" or c.t == "fleur") and 12 + love.math.random() * 9 or 28 + love.math.random() * 25 end
        end
        return
      end
      local nx, ny = a.x + dx / l * VIT * dt, a.y + dy / l * VIT * dt
      if not libre(nx, ny) and libre(a.x, a.y) or not loin(nx, ny, 30, a) and loin(a.x, a.y, 30, a) then a.tx, a.but = nil, nil; a.w = 1; a.rate = true; return end   -- il a frole un bord : la prochaine fois, un petit detour
      a.x, a.y = nx, ny; a.n = a.n + VIT * dt / PAS; a.va = true
      a.d = math.abs(dx) > math.abs(dy) * .8 and "p" or dy < 0 and "d" or "f"; if a.d == "p" then a.m = dx < 0 end
      return
    end
    a.w = a.w - dt; if a.ren and a.w > .5 then a.w = .5 end
    if a.w >= 0 then return end
    a.porte = nil
    if a.ren then   -- il rentre chez lui
      local o = maison(a.de); local x, y; if o then x, y = entree(o) end
      local rate = a.rate; a.rate = nil
      if x and not rate and voie(a, x, y) then a.tx, a.ty, a.porte = x, y, true; return end
      local cx, cy; if x and not rate then cx, cy = chemin(a, x, y) end; if cx then a.tx, a.ty = cx, cy; return end
      if x then   -- une maison au milieu : il la contourne, par petites etapes
        local bx, by, m; local hasard = rate or love.math.random() < .3
        for _ = 1, 14 do
          local r, l = love.math.random() * 6.28, 50 + love.math.random() * 90; local u, v = a.x + math.cos(r) * l, a.y + math.sin(r) * l * .6
          if libre(u, v) and voie(a, u, v) and loin(u, v, 34, a) then local d = hasard and 0 or (u - x) ^ 2 + (v - y) ^ 2; if voieDe(u, v, x, y) then d = -1 end; if not m or d < m then bx, by, m = u, v, d end end
        end
        if bx then a.tx, a.ty = bx, by else a.w = .3 end; return
      end
    else
      local t = a.k ~= "ananas2" and A.plan(a.de, S.jour, S.min / 60); local c = t and cherche(a, t)
      if c then a.but, a.tx, a.ty = c, c.x, c.y; return end
    end
    local r = love.math.random() * 6.28; local x, y = a.x + math.cos(r) * 90, a.y + math.sin(r) * 50
    if a.k == "ananas2" then for _, b in ipairs(A.L) do if b.k == "ananas" then   -- Sana ne s'eloigne pas de son papa ; quand il est occupe, elle joue a cote
      if (b.x - a.x) ^ 2 + (b.y - a.y) ^ 2 > 80 ^ 2 then x, y = b.x + (a.x < b.x and -46 or 46), b.y + 4
      elseif b.ac and love.math.random() < .5 then a.ac = { t = love.math.random() < .6 and "fleur" or "repos", x = a.x, y = a.y, g = a.m, T = 0, d = 8 + love.math.random() * 8 }; return end
    end end end
    if (libre(x, y) or not libre(a.x, a.y)) and loin(x, y, 40, a) then a.tx, a.ty = x, y else a.w = .3 end
  end

  ---------------------------------------------------------------- pres du ponton
  local function candidat() for _, k in ipairs(ORDRE) do if not maison(k) and not T.enMain("m_" .. k) then return k end end end
  local function decos() local n = 0; for _, o in ipairs(S.o) do if not o.k:find("^m_") and not OBJ[o.k].sol then n = n + 1 end end return n end
  local function ponton()
    local h = S.min / 60
    if V then
      if (V.part or h >= 20 or h < 8 or maison(V.k)) and not T.parle() and not T.enMain("m_" .. V.k) and cache(V.x, V.y) then V = nil end
      return
    end
    if h < 8 or h >= 18 or S.habJ and S.jour < S.habJ + 2 or not S.habJ and (S.deb and (S.deb == 1 or decos() < 3) or not S.deb and S.jour < 2) or S.refus == S.jour or T.occupe() then return end
    local k = candidat(); if not k or not cache(ACCUEIL[1], ACCUEIL[2]) then return end
    local x, y = place(ACCUEIL[1], ACCUEIL[2]); if not x then return end
    V = { k = k, x = x, y = y, d = "f", n = 0 }; T.dire("Quelqu'un t'attend près du ponton !")
  end
  local function rencontre()
    local k, H = V.k, HAB[V.k]; local L = {}; for _, t in ipairs(D.accueil_ponton[k]) do L[#L + 1] = t end
    L[#L + 1] = H.e and "Est-ce qu'on peut s'installer ici ? Tu choisiras la place de notre maison !" or "Est-ce que je peux m'installer ici ? Tu choisiras la place de ma maison !"
    T.parler(H.n, L, k, function(oui)
      if not oui then S.refus = S.jour; V.part = true; T.sauver(); return T.parler(H.n, { "Pas de souci, je comprends ! Je repasserai te voir un autre jour." }, k) end
      if T.plein("m_" .. k) then return T.parler(H.n, { "Oh, il n'y a plus assez de place pour ma maison. Range un ou deux objets, puis reviens me voir !" }, k) end
      T.poserMaison("m_" .. k)
    end, "A : bienvenue !   B : pas maintenant")
  end
  function A.installee(o)   -- la maison d'un nouvel habitant vient d'etre posee
    local k = o.k:sub(3); o.pret = S.jour + 1; S.habJ = S.jour; etat(k).renc = 1; if V and V.k == k then V.part = true end
    T.dire((HAB[k].nf and "La famille Tortoluga arrive" or HAB[k].n .. " s'installera") .. " demain !")
  end

  ---------------------------------------------------------------- parler
  local function bavarde(a)
    if a.k == "ananas2" and etat("ananas").bj and not DEM.attend("ananas") then return T.parler(HAB.ananas.e.n, HAB.ananas.e.t[love.math.random(#HAB.ananas.e.t)], "ananas2") end
    if a.ac and a.ac.t == "repos" then finit(a) end   -- il se releve pour parler
    DEM.parle(a.de, a)
  end
  function A.pres() for _, a in ipairs(A.L) do if (a.x - S.x) ^ 2 + (a.y - S.y) ^ 2 < 60 ^ 2 then return true end end; return V and not V.part and (V.x - S.x) ^ 2 + (V.y - S.y) ^ 2 < 60 ^ 2 end   -- quelqu'un a qui parler
  function A.degage()   -- une maison vient d'etre posee : personne ne reste coince derriere
    local L = {}; for _, a in ipairs(A.L) do L[#L + 1] = a end; if V then L[#L + 1] = V end
    for _, a in ipairs(L) do if not libre(a.x, a.y) and not a.ac then local x, y = place(a.x, a.y); if x then a.x, a.y, a.tx, a.but = x, y, nil, nil end end end
  end
  function A.parler()   -- vrai si quelqu'un est assez pres
    local b, m; for _, a in ipairs(A.L) do local d = (a.x - S.x) ^ 2 + (a.y - S.y) ^ 2; if d < 60 ^ 2 and (not m or d < m) then b, m = a, d end end
    if V and not V.part then local d = (V.x - S.x) ^ 2 + (V.y - S.y) ^ 2; if d < 60 ^ 2 then b = V end end   -- celui qui attend une reponse passe en premier
    if not b then return false end
    if not b.ac then b.tx, b.but, b.va, b.d, b.m = nil, nil, false, "p", S.x < b.x end
    A.parlant = b; if b == V then rencontre() else bavarde(b) end
    return true
  end
  function A.occupe(x, y, r)   -- quelqu'un se tient la ?
    return not loin(x, y, r)
  end

  function A.maj(dt)
    if not T.calme() then suivre(); for _, a in ipairs(A.L) do promene(a, dt) end end   -- pendant le film ou le barbecue, personne ne passe devant
    for i = #A.L, 1, -1 do if A.L[i].parti then table.remove(A.L, i) end end   -- il a passe sa porte
    ponton()
  end
  -- les gestes : 4 images cote a cote, avec un passage en douceur de l'une a l'autre
  local SUITE, TASSE = GES.gestes_suite, 1.35
  local AS = { chat = 1.01, theiere = .99, coquillage = .99, noix = 1.13 }   -- assis : la tete garde sa taille
  local function moment(t, u)   -- la pose, la precedente, l'avancee du passage (0 a 1)
    local L, n = SUITE[t], 0; for _, q in ipairs(L) do n = n + q[2] end
    u = u * TASSE; local debut = u < n; u = u % n
    for i, q in ipairs(L) do
      if u < q[2] then local v = math.min(1, u / math.min(.2, q[2] * .45)); return q[1], (i > 1 or not debut) and L[(i - 2) % #L + 1][1] or q[1], v * v * (3 - 2 * v) end
      u = u - q[2]
    end
    return L[1][1], L[1][1], 1
  end
  local quads = {}
  local function geste(a)   -- vrai si l'activite est dessinee
    local c, H = a.ac, fiche(a.k); local t = c.t; if t == "mer" then return false end
    local ref = GES.gestes_reference[a.k]; local s = T.MYAH * H.h / ref.peche[2] * (t == "assis" and AS[a.k] or 1); local sens = c.g and -1 or 1
    if t == "repos" then
      local im = img("assets/ile/hab/ac_" .. a.k .. "_repos.png"); if not im then return false end
      local q = ref.repos; local z = q[1] * s / im:getWidth(); local r, g, b = G.getColor()
      G.draw(im, a.x, a.y, 0, sens * z, z * (1 + math.sin(c.T * 1.5) * .02), q[3] * s / z, im:getHeight())
      G.setFont(T.F.s)
      for i = 0, 1 do local v = (c.T * .3 + i / 2) % 1; G.setColor(1, 1, 1, math.sin(v * math.pi) * .95); G.print("z", a.x - sens * q[1] * s * .3 + v * 8, a.y - q[2] * s - 14 - v * 13, 0, .4 + v * .3) end
      G.setColor(r, g, b); return true
    end
    local im, q = img("assets/ile/hab/an_" .. a.k .. "_" .. t .. ".png"), GES.gestes_taille[a.k][t]; if not im or not q then return false end
    local w, h = im:getWidth() / 4, im:getHeight(); local z = s * q[4]; local X, Y = a.x, a.y
    if t == "assis" then   -- les fesses sur le siege, en montant doucement
      local o, d = c.o, OBJ[c.o.k]; local si = img(T.image(o)); if not si then return false end
      local e = d.h / si:getHeight(); local u = math.min(1, c.T / .4)
      local sx, sy = o.x + (d.st[1] - (d.cx and d.cx[1] or .5)) * si:getWidth() * e * (o.f and -1 or 1), o.y - (1 - d.st[2]) * d.h + .31 * ref.assis[2] * s
      X, Y = a.x + (sx - a.x) * u, a.y + (sy - a.y) * u - math.sin(u * math.pi) * 5
    end
    local p, av, v = moment(t, c.T); if t == "assis" and (a.x - S.x) ^ 2 + (a.y - S.y) ^ 2 < 62 ^ 2 then c.co = c.co or c.T; if c.T - c.co < 2.3 then p, av, v = 3, 3, 1 end elseif t == "assis" and c.co and c.T - c.co > 6 then c.co = nil end
    local r, g, b, al = G.getColor()
    local function un(i, o)
      if o <= 0 then return end; i = math.floor(i); local n = a.k .. t .. i; quads[n] = quads[n] or G.newQuad(i * w, 0, w, h, im:getDimensions())
      G.setColor(r, g, b, al * math.min(1, o)); G.draw(im, quads[n], X, Y, 0, sens * z * q[1] / w, z * q[2] / h, q[3] * w / q[1], h)
    end
    if v < 1 and av ~= p then un(av, 2 - 2 * v); un(p, 2 * v) else un(p, 1) end
    G.setColor(r, g, b, al)
    if t == "peche" and q[5] then   -- le fil et le bouchon, qui plonge de temps en temps
      local P = q[5]; local bx, by = P[av + 1][1] + (P[p + 1][1] - P[av + 1][1]) * v, P[av + 1][2] + (P[p + 1][2] - P[av + 1][2]) * v
      local px, py = a.x + sens * (bx - q[3]) * z, a.y - (q[2] - by) * z; local u = c.T * TASSE % 9
      local X2, Y2 = c.ex, c.ey + math.sin(c.T * 2.2) * .7 + (u > 5.9 and u < 7 and math.sin((u - 5.9) / 1.1 * math.pi) * 2.6 or 0)
      G.setLineWidth(.7); G.setColor(1, 1, 1, .85); G.line(love.math.newBezierCurve(px, py, (px + X2) / 2, Y2 - 4, X2, Y2 - 2):render(3))
      for i = 0, 1 do local e = (c.T * .5 + i / 2) % 1; G.setColor(1, 1, 1, (1 - e) * .7); G.ellipse("line", X2, Y2, 2 + e * 8, .8 + e * 3) end
      G.setColor(1, 1, 1); G.circle("fill", X2, Y2 - .6, 1.9); G.setColor(.89, .34, .3); G.arc("fill", X2, Y2 - .6, 1.9, math.pi, math.pi * 2); G.setColor(r, g, b, al)
    end
    return true
  end
  local CXJ = { coquillage = .47, theiere = .48 }
  function A.joyeux(k, x, y, h, joie)   -- les bras en l'air, avec de petits sauts
    local im, f = img("assets/ile/hab/" .. k .. "_j.png"), img("assets/ile/hab/" .. k .. "_f.png"); if not im or not f then return end
    local z = h * fiche(k).h / f:getHeight(); G.draw(im, x, y - math.abs(math.sin(joie * 5)) * h * .08, 0, z, z, im:getWidth() * (CXJ[k] or .5), im:getHeight())
  end
  function A.debout(k, x, y, h, d, gauche)
    local im, f = img("assets/ile/hab/" .. k .. "_" .. d .. ".png"), img("assets/ile/hab/" .. k .. "_f.png"); if not im or not f then return end
    local z = h * fiche(k).h / f:getHeight(); G.draw(im, x, y, 0, d == "p" and gauche and -z or z, z, im:getWidth() * CX[k][d], im:getHeight())
  end
  function A.bulle(x, y, e)   -- une petite bulle « ! » qui sautille
    local r, g, b, a = G.getColor(); G.push(); G.translate(x, y - 12 * e - math.abs(math.sin(love.timer.getTime() * 2.5)) * 4 * e); G.scale(e)
    G.setColor(1, .97, .9); G.circle("fill", 0, 0, 8); G.setColor(.79, .64, .35); G.setLineWidth(1.5); G.circle("line", 0, 0, 8)
    G.setColor(.85, .3, .25); G.rectangle("fill", -1.2, -5, 2.4, 6, 1); G.circle("fill", 0, 4, 1.5); G.pop(); G.setColor(r, g, b, a)
  end
  local function dessine(a)
    local H = fiche(a.k); local n = a.k .. "_" .. a.d
    if a.joie and not (a.ac and a.ac.t == "assis") then return A.joyeux(a.k, a.x, a.y, T.MYAH, a.joie) end
    if a.ac and geste(a) then return end
    if a.va then
      local q, im = M[n], img("assets/ile/hab/" .. n .. "m.png"); if not im then return end
      local w = im:getWidth() / q[1]; local i = math.floor(a.n * q[1]) % q[1]
      a.Q = a.Q or {}; a.Q[n .. i] = a.Q[n .. i] or G.newQuad(i * w, 0, w, im:getHeight(), im:getDimensions())
      local s = T.MYAH * H.h / 115; G.draw(im, a.Q[n .. i], a.x, a.y, 0, a.d == "p" and a.m and -s or s, s, q[4] / 2, q[5] / 2)
    elseif a.ac then A.debout(a.k, a.x, a.y, T.MYAH, "p", a.ac.g)   -- il regarde la mer
    else A.debout(a.k, a.x, a.y, T.MYAH, a.d, a.m) end
  end
  function A.dessins(L)   -- ajoute les habitants a la liste a dessiner, du fond vers l'avant
    for _, a in ipairs(A.L) do L[#L + 1] = { y = a.ac and a.ac.t == "assis" and math.max(a.y, a.ac.o.y + .6) or a.y, f = function()
      dessine(a); if a.k ~= "ananas2" and not a.joie and not T.parle() and DEM.attend(a.de) then A.bulle(a.x, a.y - T.MYAH * fiche(a.k).h, 1) end
    end } end
    if V then L[#L + 1] = { y = V.y, f = function() dessine(V); if not V.part and not T.parle() then A.bulle(V.x, V.y - T.MYAH * fiche(V.k).h, 1) end end } end
  end
  function A.visiteur() return V end
  -- pour les jeux et la soiree
  function A.libere(o) for _, a in ipairs(A.L) do if a.ac and a.ac.o == o or a.but and a.but.o == o then finit(a) end end end   -- il laisse sa place
  function A.prend(k) for i, a in ipairs(A.L) do if a.k == k then return table.remove(A.L, i) end end end                       -- il part avec Myah
  function A.rend(a, de) a.de, a.w, a.pl, a.cx = de, 1, nil, nil; A.L[#A.L + 1] = a end                                       -- il rentre chez lui
  function A.depuis(k) local o = maison(k); if o then local x, y = entree(o); return { x = x, y = y, d = "f", n = 0 } end end
  function A.vers(a, x, y) if voie(a, x, y) then return x, y end return chemin(a, x, y) end
  function A.ecarte(x, y) for i = #A.L, 1, -1 do local a = A.L[i]; if math.abs(a.x - x) < 300 and math.abs(a.y - y) < 250 then table.remove(A.L, i) end end end   -- pendant le rideau : ceux d'a cote rentrent
  A.droit, A.dessineUn, A.moment = voie, dessine, moment
  return A
end
