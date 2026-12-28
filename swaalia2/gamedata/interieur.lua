-- L'interieur des maisons, en simple : jamais de meuble a deplacer a la main.
-- Dans la maison, X : « amenager ». Gauche, droite : l'emplacement. Haut, bas : le modele, montre tout de suite a sa place.
-- A : garder. B : fermer. Y : toute la collection d'un coup.
-- Repere du decor : 2000 x 1125, l'image occupe x 380 a 1700. S.mz[maison] = { emplacement = objet }
return function(T)
  local G, S, OBJ, img = love.graphics, T.S, T.OBJ, T.img
  local EMP, M = require("donnees.emplacements"), require("donnees.maison")
  local COL = require("donnees.prix").collections
  local I, Z = { on = false }, .575
  local moi = { x = 1060, y = 940, haut = false }
  local ED   -- { i emplacement, j modele, L modeles }
  local PIED, TETE = { 1052, 830 }, { 1005, 468 }   -- l'echelle
  local function meubles() S.mz = S.mz or {}; S.mz[I.k] = S.mz[I.k] or {}; return S.mz[I.k] end
  local function acquis(k) S.meu = S.meu or {}; return S.meu[k] end
  local function ami() return I.k == "chat" end      -- chez un habitant, c'est lui qui paie
  local function prix(k) local p = OBJ[k].prix or { 0, 0 }; if ami() or acquis(k) then return 0, 0 end return p[1], p[2] end
  local function payer(a, b)
    if S.noix < a or S.coq < b then T.dire("Il te manque des noix ou des coquillages."); return false end
    S.noix, S.coq = S.noix - a, S.coq - b; return true
  end
  local function modeles(e) local L = {}; for _, c in ipairs(COL) do for _, m in ipairs(e.m) do local k = "k_" .. c .. "_" .. m; if OBJ[k] then L[#L + 1] = k end end end return L end
  local function choisir(i)
    ED = { i = (i - 1) % #EMP + 1 }; local e = EMP[ED.i]; ED.L = modeles(e); ED.j = 1
    local a = meubles()[e.s]
    for j, k in ipairs(ED.L) do if a and k == a or not a and k:find("^k_" .. I.k .. "_") then ED.j = j; break end end
  end
  local function cadre(k, s) local b = OBJ[k].kit; local dx = 0; if s == "commode" and meubles().lit2 and meubles().lit then dx = -105 end return b[1] + dx, b[2] - 2, b[3], b[4] end

  function I.entrer(k) I.on, I.k = true, k; moi.x, moi.y, moi.haut = 1130, 950, false; ED = nil; T.me.dir = "up" end
  local function sol(x, y) if moi.haut then return T.dans(M.piece_haut, x, y) end return T.dans(M.piece_bas, x, y) or y < 975 and y > 760 and x > 720 and x < 1330 and T.dans({ { 640, 830 }, { 760, 755 }, { 1300, 755 }, { 1405, 830 }, { 1300, 926 }, { 1060, 978 }, { 840, 962 } }, x, y) end
  local function gene(x, y)
    for _, e in ipairs(EMP) do local k = meubles()[e.s]; if k and (e.haut or false) == moi.haut then
      local a, b, w, h = cadre(k, e.s); local r = w * .42; local u, v = (x - a - w / 2) / (r + 14), (y - b - h + r * .35) / (r * .42 + 8); if u * u + v * v < 1 then return true end end end
  end
  function I.pas(dt, x, y)
    if ED then return end
    if x == 0 and y == 0 then return end
    local n, m, deja = moi.x + x * 190 * dt, moi.y + y * 130 * dt, gene(moi.x, moi.y)
    if sol(n, moi.y) and (deja or not gene(n, moi.y)) then moi.x = n end
    if sol(moi.x, m) and (deja or not gene(moi.x, m)) then moi.y = m end
  end
  local function pres(p, r) return (moi.x - p[1]) ^ 2 + ((moi.y - p[2]) * 1.5) ^ 2 < r * r end
  function I.appui(b)
    if ED then
      local e, k = EMP[ED.i], ED.L[ED.j]
      if b == "left" then choisir(ED.i - 1) elseif b == "right" then choisir(ED.i + 1)
      elseif b == "down" then ED.j = ED.j % #ED.L + 1 elseif b == "up" then ED.j = (ED.j - 2) % #ED.L + 1
      elseif b == "a" then
        if meubles()[e.s] == k then meubles()[e.s] = nil; T.dire("Rangé"); T.sauver(); return end
        local p, q = prix(k); if payer(p, q) then if not ami() then acquis(k); S.meu[k] = true end; meubles()[e.s] = k; T.dire("Installé !"); T.sauver() end
      elseif b == "y" then   -- toute la collection montree, 15 % de moins
        local c = k:match("^k_(%w-)_"); local P, Q, L = 0, 0, {}
        for _, f in ipairs(EMP) do if f.s ~= "lit2" then local m = "k_" .. c .. "_" .. f.m[1]; if OBJ[m] then L[f.s] = m; local p, q = prix(m); P, Q = P + p, Q + q end end end
        P, Q = math.floor(P * .85 + .5), math.floor(Q * .85 + .5)
        if ED.tout ~= c then ED.tout = c; T.dire(P + Q == 0 and "Encore Y : tout installer" or "Tout : " .. P .. " noix, " .. Q .. " coq. Encore Y ?"); return end
        if payer(P, Q) then for s, m in pairs(L) do meubles()[s] = m; if not ami() then acquis(m); S.meu[m] = true end end; T.dire("Tout est installé !"); T.sauver() end
        ED.tout = nil
      elseif b == "b" or b == "x" then ED = nil; if gene(moi.x, moi.y) then moi.x, moi.y, moi.haut = 1130, 950, false end end
      return
    end
    if b == "x" then choisir(1)
    elseif b == "a" and not moi.haut and pres(PIED, 90) then moi.x, moi.y, moi.haut = TETE[1], TETE[2], true
    elseif b == "a" and moi.haut and pres(TETE, 90) then moi.x, moi.y, moi.haut = PIED[1], PIED[2] + 14, false
    elseif b == "b" or b == "a" and not moi.haut and moi.y > 930 then I.on = false; T.sauver() end
  end
  local function morceau(n, x, y, w, h) local im = img("assets/ile/i/" .. I.k .. n); if im then G.draw(im, x, y, 0, w / im:getWidth(), h / im:getHeight()) end end
  local function etage(haut)
    local L = {}
    for i, e in ipairs(EMP) do if (e.haut or false) == haut then
      local k = meubles()[e.s]; if ED and ED.i == i then k = ED.L[ED.j] end
      if k then L[#L + 1] = { p = e.p, f = function() local im = img(OBJ[k].image); local x, y, w, h = cadre(k, e.s); if im then local s = OBJ[k].kf and -1 or 1; G.draw(im, s < 0 and x + w or x, y, 0, s * w / im:getWidth(), h / im:getHeight()) end end } end
    end end
    if moi.haut == haut and not ED then L[#L + 1] = { p = moi.y, f = function() T.myah(moi.x, moi.y, 132) end } end
    table.sort(L, function(a, b) return a.p < b.p end); for _, q in ipairs(L) do q.f() end
  end
  function I.dessin()
    G.clear(.04, .06, .13); G.push(); G.translate(320, ED and 214 or 240); G.scale(ED and .5 or Z); G.translate(-1022, -(ED and 590 or 632)); G.setColor(1, 1, 1)
    morceau(".jpg", 380, 0, 1320, 1125); morceau("_s.png", 736, 556, 656, 416)
    local devant = not moi.haut and moi.y > 815
    if not devant then etage(false) end
    morceau("_etage.png", 600, 380, 820, 260); morceau("_ech.png", 700, 380, 640, 480)
    if devant then etage(false); morceau("_etage.png", 600, 380, 820, 260) end
    etage(true); morceau("_ram.png", 700, 380, 640, 480)
    if ED then local x, y, w, h = cadre(ED.L[ED.j], EMP[ED.i].s); G.setColor(.45, .85, .4); G.setLineWidth(6); G.rectangle("line", x - 8, y - 8, w + 16, h + 16, 18) end
    G.pop(); G.setColor(1, 1, 1)
    local F = T.F
    if ED then
      local e, k = EMP[ED.i], ED.L[ED.j]; local p, q = prix(k)
      T.boite(20, 386, 600, 88); G.setFont(F.m); G.printf(OBJ[k].n, 30, 390, 580, "center"); G.setFont(F.s)
      local pr = meubles()[e.s] == k and "Déjà installé" or p + q == 0 and (ami() and "C'est ton ami qui paie" or acquis(k) and "À toi" or "Offert") or p .. " noix, " .. q .. " coq."
      G.printf(e.piece .. " " .. ED.i .. "/" .. #EMP .. "    " .. pr, 30, 418, 580, "center")
      G.printf("A : " .. (meubles()[e.s] == k and "ranger" or "installer") .. "   Y : tout   B : fini", 30, 443, 580, "center")
    else
      T.boite(110, 440, 420, 32); G.setFont(F.s)
      G.printf((pres(moi.haut and TETE or PIED, 90) and "A : échelle   " or "") .. "X : aménager   B : sortir", 110, 446, 420, "center")
    end
  end
  I.moi, I.edition = moi, function() return ED end
  return I
end
