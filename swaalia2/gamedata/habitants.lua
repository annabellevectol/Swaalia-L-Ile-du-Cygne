-- Les habitants dehors : ils se promenent pres de chez eux. Et le ponton : quelqu'un demande a venir vivre sur l'ile.
-- Un habitant vit ici des que sa maison « m_<qui> » est posee et prete (o.pret = jour de l'emmenagement).
-- S.hab[qui] = { bj = salue, base = a dit merci pour le necessaire, d = jour de la derniere demande }
-- S.habJ = jour du dernier accord   S.refus = jour du dernier « pas maintenant »
return function(T)
  local G, S, OBJ, img, libre = love.graphics, T.S, T.OBJ, T.img, T.libre
  local D = require("donnees.habitants"); local HAB = D.habitants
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
  local function etat(k) S.hab = S.hab or {}; S.hab[k] = S.hab[k] or {}; return S.hab[k] end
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

  local function suivre()   -- qui habite ici aujourd'hui
    for i = #A.L, 1, -1 do local a = A.L[i]; if not maison(a.de) and not T.enMain("m_" .. a.de) then table.remove(A.L, i) end end
    for _, o in ipairs(S.o) do
      local k = o.k:match("^m_(%w+)$")
      if k and HAB[k] and ici(o) then
        for _, q in ipairs(k == "ananas" and { "ananas", "ananas2" } or { k }) do
          local la = false; for _, a in ipairs(A.L) do la = la or a.k == q end
          local x, y = entree(o)
          if not la and (not A.pret or cache(x, y)) then x, y = place(x, y); if x then A.L[#A.L + 1] = { k = q, de = k, x = x, y = y, d = "f", w = 1 + love.math.random() * 3, n = 0 } end end
        end
      end
    end
    A.pret = true
  end
  local function promene(a, dt)
    a.va = false
    if T.parle() or (a.x - S.x) ^ 2 + (a.y - S.y) ^ 2 < 38 ^ 2 then a.tx = nil; a.w = 1.5; return end   -- pres de Myah : il attend, sans gener
    if a.tx then
      local dx, dy = a.tx - a.x, a.ty - a.y; local l = math.sqrt(dx * dx + dy * dy)
      if l < 2 then a.tx = nil; a.w = 2 + love.math.random() * 4; return end
      local nx, ny = a.x + dx / l * VIT * dt, a.y + dy / l * VIT * dt
      if not libre(nx, ny) and libre(a.x, a.y) or not loin(nx, ny, 30, a) and loin(a.x, a.y, 30, a) then a.tx = nil; a.w = 1; return end
      a.x, a.y = nx, ny; a.n = a.n + VIT * dt / PAS; a.va = true
      a.d = math.abs(dx) > math.abs(dy) * .8 and "p" or dy < 0 and "d" or "f"; if a.d == "p" then a.m = dx < 0 end
    else
      a.w = a.w - dt
      if a.w < 0 then
        local r = love.math.random() * 6.28; local x, y = a.x + math.cos(r) * 90, a.y + math.sin(r) * 50
        if a.k == "ananas2" then for _, b in ipairs(A.L) do if b.k == "ananas" and (b.x - a.x) ^ 2 + (b.y - a.y) ^ 2 > 80 ^ 2 then x, y = b.x + (a.x < b.x and -42 or 42), b.y + 4 end end end   -- Sana ne s'eloigne pas de son papa
        if (libre(x, y) or not libre(a.x, a.y)) and loin(x, y, 40, a) then a.tx, a.ty = x, y else a.w = .3 end
      end
    end
  end

  ---------------------------------------------------------------- pres du ponton
  local function candidat() for _, k in ipairs(ORDRE) do if not maison(k) and not T.enMain("m_" .. k) then return k end end end
  local function ponton()
    local h = S.min / 60
    if V then
      if (V.part or h >= 20 or h < 8 or maison(V.k)) and not T.parle() and not T.enMain("m_" .. V.k) and cache(V.x, V.y) then V = nil end
      return
    end
    if h < 8 or h >= 18 or S.jour < (S.habJ or 0) + 2 or S.refus == S.jour or T.occupe() then return end
    local k = candidat(); if not k or not cache(ACCUEIL[1], ACCUEIL[2]) then return end
    local x, y = place(ACCUEIL[1], ACCUEIL[2]); if not x then return end
    V = { k = k, x = x, y = y, d = "f", n = 0 }; T.dire("Quelqu'un t'attend près du ponton !")
  end
  local function rencontre()
    local k, H = V.k, HAB[V.k]; local L = {}; for _, t in ipairs(D.accueil_ponton[k]) do L[#L + 1] = t end
    L[#L + 1] = H.e and "Est-ce qu'on peut s'installer ici ? Tu choisiras la place de notre maison !" or "Est-ce que je peux m'installer ici ? Tu choisiras la place de ma maison !"
    T.parler(H.n, L, k, function(oui)
      if not oui then S.refus = S.jour; V.part = true; T.sauver(); return T.parler(H.n, { "Pas de souci, je comprends ! Je repasserai te voir un autre jour." }, k) end
      if #S.o >= T.MAX then return T.parler(H.n, { "Oh, il n'y a plus assez de place pour ma maison. Range un ou deux objets, puis reviens me voir !" }, k) end
      T.poserMaison("m_" .. k)
    end, "A : bienvenue !   B : pas maintenant")
  end
  function A.installee(o)   -- la maison d'un nouvel habitant vient d'etre posee
    local k = o.k:sub(3); o.pret = S.jour + 1; S.habJ = S.jour; if V and V.k == k then V.part = true end
    T.dire((HAB[k].nf and "La famille Tortoluga arrive" or HAB[k].n .. " s'installera") .. " demain !")
  end

  ---------------------------------------------------------------- parler
  local function liste(L) if #L < 2 then return L[1] or "" end return table.concat(L, ", ", 1, #L - 1) .. " et " .. L[#L] end
  function A.manque(k) local R, m = {}, S.mz and S.mz[k] or {}; for _, s in ipairs(D.maison_base) do if not m[s] then R[#R + 1] = D.maison_un[s] end end return R end
  local function bavarde(a)
    local H, s = fiche(a.k), etat(a.de)
    if a.k == "ananas2" then return T.parler(H.n, H.t[love.math.random(#H.t)], a.k) end
    if not s.bj then s.bj = 1; T.sauver(); return T.parler(H.n, H.bj, a.k) end
    local m = A.manque(a.k)
    if #m == 0 and not s.base then s.base = 1; T.sauver(); return T.parler(H.n, { H.me }, a.k) end
    if #m > 0 and s.d ~= S.jour then   -- une fois par jour, pas plus
      s.d = S.jour; return T.parler(H.n, { (H.e and "Pour nous installer, il nous faut encore " or "Pour m'installer, il me faut encore ") .. liste(m) .. "." }, a.k)
    end
    T.parler(H.n, H.t[love.math.random(#H.t)], a.k)
  end
  function A.parler()   -- vrai si quelqu'un est assez pres
    local b, m; for _, a in ipairs(A.L) do local d = (a.x - S.x) ^ 2 + (a.y - S.y) ^ 2; if d < 60 ^ 2 and (not m or d < m) then b, m = a, d end end
    if V and not V.part then local d = (V.x - S.x) ^ 2 + (V.y - S.y) ^ 2; if d < 60 ^ 2 and (not m or d < m) then b, m = V, d end end
    if not b then return false end
    b.tx, b.va, b.d, b.m = nil, false, "p", S.x < b.x
    if b == V then rencontre() else bavarde(b) end
    return true
  end
  function A.occupe(x, y, r)   -- quelqu'un se tient la ?
    return not loin(x, y, r)
  end

  function A.maj(dt)
    suivre(); for _, a in ipairs(A.L) do promene(a, dt) end; ponton()
  end
  local function dessine(a)
    local H = fiche(a.k); local n = a.k .. "_" .. a.d; local f = img("assets/ile/hab/" .. a.k .. "_f.png"); if not f then return end
    local z, sens = T.MYAH * H.h / f:getHeight(), (a.d == "p" and a.m) and -1 or 1; local q = M[n]
    if a.va then
      local im = img("assets/ile/hab/" .. n .. "m.png"); if not im then return end
      local w = im:getWidth() / q[1]; local i = math.floor(a.n * q[1]) % q[1]
      a.Q = a.Q or {}; a.Q[n .. i] = a.Q[n .. i] or G.newQuad(i * w, 0, w, im:getHeight(), im:getDimensions())
      local s = T.MYAH * H.h / 115
      G.draw(im, a.Q[n .. i], a.x, a.y, 0, sens * s, s, q[4] / 2, q[5] / 2)
    else
      local im = img("assets/ile/hab/" .. n .. ".png"); if not im then return end
      G.draw(im, a.x, a.y, 0, sens * z, z, im:getWidth() * CX[a.k][a.d], im:getHeight())
    end
  end
  function A.dessins(L)   -- ajoute les habitants a la liste a dessiner, du fond vers l'avant
    for _, a in ipairs(A.L) do L[#L + 1] = { y = a.y, f = function() dessine(a) end } end
    if V then L[#L + 1] = { y = V.y, f = function()
      dessine(V)
      if not V.part and not T.parle() then   -- une petite bulle « ! » qui sautille
        local r, g, b = G.getColor(); local y = V.y - T.MYAH * fiche(V.k).h - 12 - math.abs(math.sin(love.timer.getTime() * 2.5)) * 4
        G.setColor(1, .97, .9); G.circle("fill", V.x, y, 8); G.setColor(.79, .64, .35); G.setLineWidth(1.5); G.circle("line", V.x, y, 8)
        G.setColor(.85, .3, .25); G.rectangle("fill", V.x - 1.2, y - 5, 2.4, 6, 1); G.circle("fill", V.x, y + 4, 1.5); G.setColor(r, g, b)
      end
    end } end
  end
  function A.visiteur() return V end
  return A
end
