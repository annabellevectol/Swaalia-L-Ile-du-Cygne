-- La boutique de Monsieur Trouvetout, dans sa maison-arbre : prix, promos, limites par jour, offres, forme de la maison.
-- Tous les prix du jeu passent par ici : le catalogue du dehors et l'amenagement des maisons aussi.
-- S.ach = { j = jour, m = achats pour la maison, d = achats pour le dehors }   S.pro = { fin, nx = jour de la prochaine, m = { article = true }, c = collection }
-- S.bienv = offre de bienvenue utilisee   S.cadJ = jour du dernier cadeau   S.mue = { k = nouvelle forme, j = jour }   S.forme = formes deja payees
-- Un article : un objet (« k_chat_lit », « d_banc ») ou un motif (« mur19 », « sol5 »).
return function(T)
  local G, S, OBJ, img = love.graphics, T.S, T.OBJ, T.img
  local PRIX, CATA, EMP = require("donnees.prix"), require("donnees.catalogue"), require("donnees.emplacements")
  local B, JM = {}, 8            -- JM : achats par jour, pour la maison et pour le dehors
  local FORMES = { "cygne", "nuage", "fleur" }
  local M                        -- la boutique ouverte { r = rubrique, i = article }
  local NOM = "Monsieur Trouvetout"
  local function hasard(L) return L[love.math.random(#L)] end
  local function motif(k) local t, n = k:match("^(%a%a%a)(%d+)$"); if t == "mur" or t == "sol" then return t, tonumber(n) end end
  function B.acquis(k) return S.meu and S.meu[k] or false end
  function B.acquiert(k) S.meu = S.meu or {}; S.meu[k] = true end

  ---------------------------------------------------------------- horaires : 9 h a 17 h, ferme le dimanche (le 7e jour)
  function B.dimanche() return S.jour % 7 == 0 end
  function B.ferme()   -- rien si c'est ouvert, sinon le petit mot de la porte
    if B.dimanche() then return "Fermé le dimanche. À demain !" end
    if S.min < 9 * 60 or S.min >= 17 * 60 then return "Fermé. Ouvert de 9 h à 17 h." end
  end

  ---------------------------------------------------------------- prix et promos
  function B.promo() local p = S.pro; return p and p.m and S.jour <= p.fin and p or nil end
  function B.enPromo(k) local p = B.promo(); return p and p.m[k] or false end
  local function plein(k) local t = motif(k); local p = t and PRIX.prix_type[t] or OBJ[k] and OBJ[k].prix or { 0, 0 }; return p[1], p[2] end
  function B.prix(k)   -- noix, coquillages ; moitie prix en promo
    local a, b = plein(k); if not B.enPromo(k) or a + b < 2 then return a, b end
    local t = math.ceil((a + b) / 2); local c = math.min(b, t - math.floor(a / 2)); return t - c, c
  end
  function B.pieces(c)   -- les meubles d'une collection : un par emplacement
    local L = {}; for _, e in ipairs(EMP) do if not e.t and e.s ~= "lit2" and e.s ~= "berceau" then local k = "k_" .. c .. "_" .. e.m[1]; if OBJ[k] then L[#L + 1] = k end end end
    return L
  end
  function B.remise(c) local p = B.promo(); return not S.bienv and 50 or p and p.c == c and 30 or 15 end   -- la toute premiere collection : moitie prix
  function B.prixCollection(c)   -- ce qui manque encore, d'un coup ; toujours au moins 1 de moins
    local P, Q, n = 0, 0, 0; for _, k in ipairs(B.pieces(c)) do if not B.acquis(k) then local a, b = B.prix(k); P, Q, n = P + a, Q + b, n + 1 end end
    local f = 1 - B.remise(c) / 100; local a, b = math.floor(P * f + .5), math.floor(Q * f + .5)
    if n > 0 and a == P and b == Q then if b > 0 then b = b - 1 elseif a > 0 then a = a - 1 end end
    return a, b, n
  end
  function B.reste(t)   -- achats encore possibles aujourd'hui ; t : "m" maison, "d" dehors
    return JM - (S.ach and S.ach.j == S.jour and S.ach[t] or 0)
  end
  function B.encore(t) local n = B.reste(t); return n <= 0 and "Plus d'achats aujourd'hui" or "Encore " .. n .. (n > 1 and " achats" or " achat") .. " aujourd'hui" end
  function B.payer(a, b, t)   -- vrai si c'est paye ; ce qui est offert ne compte pas dans les achats du jour
    if a + b == 0 then return true end
    if B.reste(t) <= 0 then T.dire(JM .. " achats par jour. À demain !"); return false end
    if S.noix < a or S.coq < b then T.dire("Il te manque des [noix] ou des [coq]."); return false end
    S.noix, S.coq = S.noix - a, S.coq - b
    if not S.ach or S.ach.j ~= S.jour then S.ach = { j = S.jour } end; S.ach[t] = (S.ach[t] or 0) + 1
    return true
  end
  function B.collection(c)   -- acheter tout ce qui manque ; un seul achat ; vrai si c'est fait
    local a, b, n = B.prixCollection(c); if n == 0 then return true end
    if not B.payer(a, b, "m") then return false end
    for _, k in ipairs(B.pieces(c)) do B.acquiert(k) end; S.bienv = true; T.sauver(); return true
  end
  local function dehors(k) local d = OBJ[k]; return d.rubrique and not d.dedans and not d.mz and not CATA.retire[k] and (d.v or d.im) and (d.g or 0) < 17 end
  local function nouvellePromo()   -- de temps en temps, 3 jours : quelques articles a moitie prix, ou une collection a -30 %
    local p = S.pro; if not p then S.pro = { nx = S.jour + love.math.random(1, 3) }; return end
    if S.jour < p.nx or B.ferme() then return end
    local fin = S.jour + 2; p = { fin = fin, nx = fin + 3 + love.math.random(0, 3), m = {} }; S.pro = p
    local C = {}; for _, c in ipairs(PRIX.collections) do local _, _, n = B.prixCollection(c); if n > 2 then C[#C + 1] = c end end
    if #C > 0 and love.math.random() < .4 then p.c = hasard(C)
    else
      local L = {}
      for k, d in pairs(OBJ) do local a, b = plein(k); if a + b > 1 and (d.kit and k:find("^k_") and not k:find("2$") and not B.acquis(k) and not k:find("^k_hote") or not d.kit and dehors(k)) then L[#L + 1] = k end end
      for _, t in ipairs({ "mur", "sol" }) do for n in pairs(PRIX.motifs[t]) do if not B.acquis(t .. n) then L[#L + 1] = t .. n end end end
      table.sort(L); for _ = 1, love.math.random(4, 6) do if #L > 0 then p.m[table.remove(L, love.math.random(#L))] = true end end
    end
    T.sauver(); return true
  end

  ---------------------------------------------------------------- la maison de Myah change de forme
  local function maMaison() for _, o in ipairs(S.o) do for _, f in ipairs(FORMES) do if o.k == "m_" .. f then return o, f end end end end
  function B.mue(nuit)   -- le matin venu ; nuit : Myah vient de dormir chez elle. Toute la deco reste en place
    local m = S.mue; if not m or S.jour < m.j then return end
    local o, de = maMaison(); if not o then return end
    if not nuit and (T.dedans() == de or not T.dedans() and T.visible(o.x, o.y)) then return end   -- jamais sous les yeux de Myah
    for _, n in ipairs({ "mz", "sm", "coul" }) do if S[n] then S[n][de], S[n][m.k] = S[n][m.k], S[n][de] end end
    o.k, o.v, o.c, S.mue = "m_" .. m.k, 0, nil, nil; T.sauver(); T.dire("Ta maison a changé de forme !"); return m.k
  end
  function B.maj()
    B.mue()
    if not T.occupe() and nouvellePromo() then T.dire("Promo chez " .. NOM .. " !") end
  end

  ---------------------------------------------------------------- lui parler
  local function cadeau()   -- un objet de deco offert tous les 2 jours
    if S.jour < (S.cadJ or -9) + 2 then return end
    local L = {}; for k in pairs(OBJ) do if k:find("^d_") and dehors(k) and not S.sac[k] then local a, b = plein(k); if a + b > 0 and a + b < 5 then L[#L + 1] = k end end end
    if #L == 0 then return end; table.sort(L); local k = hasard(L); S.sac[k] = (S.sac[k] or 0) + 1; S.cadJ = S.jour; return k
  end
  local function ouvre() M = { r = 1, L = B.rubriques() } end
  function B.parle()
    if B.ferme() then return T.parler(NOM, { "Hou hou ! Je ferme mon cabinet. Reviens me voir de 9 h à 17 h !" }, "trouvetout") end
    local L = {}
    if not S.tvVu then
      S.tvVu = true; L = { "Hou hou ! Bienvenue dans mon cabinet, Myah !", "Choisis tes meubles à mon bureau : huit achats par jour ! Et ta première collection est à moitié prix." }
    end
    local c = cadeau(); if c then L[#L + 1] = "Hou hou ! J'ai un cadeau pour ton île : " .. OBJ[c].n .. " ! Il est dans ton sac, au catalogue." end
    if #L == 0 then return ouvre() end
    T.sauver(); T.parler(NOM, L, "trouvetout", ouvre)
  end

  ---------------------------------------------------------------- la boutique
  function B.rubriques()
    local R, p = {}, B.promo()
    if p then
      local L = {}; for k in pairs(p.m) do if motif(k) and not B.acquis(k) or OBJ[k] and not B.acquis(k) then L[#L + 1] = k end end; table.sort(L)
      if p.c then local _, _, n = B.prixCollection(p.c); if n > 0 then R[1] = { n = "Promo : collection " .. PRIX.collection_noms[p.c], court = "Promo !", c = p.c, L = B.pieces(p.c), ic = "k_" .. p.c .. "_canape", pro = 30 } end
      elseif #L > 0 then R[1] = { n = "Promos : moitié prix", court = "Promos !", L = L, ic = L[1], pro = 50 } end
    end
    for _, c in ipairs(PRIX.collections) do local n = PRIX.collection_noms[c]; R[#R + 1] = { n = "Collection " .. n, court = n:sub(1, 1):upper() .. n:sub(2), c = c, L = B.pieces(c), ic = "k_" .. c .. "_lit" } end
    for _, t in ipairs({ "mur", "sol" }) do
      local L = {}; for n = 0, 40 do if PRIX.motifs[t][n] then L[#L + 1] = t .. n end end
      R[#R + 1] = { n = t == "mur" and "Papiers peints" or "Sols", court = t == "mur" and "Murs" or "Sols", L = L, ic = t == "mur" and "mur24" or "sol27" }
    end
    R[#R + 1] = { n = "Forme de ta maison", court = "Maison", L = { "m_cygne", "m_nuage", "m_fleur" }, ic = "m_nuage", forme = true }
    return R
  end
  function B.ouvert() return M end
  function B.ferme_menu() M = nil end
  local function acheter(k)
    if B.acquis(k) then return T.dire("C'est déjà à toi !") end
    local a, b = B.prix(k); local dh = OBJ[k] and not OBJ[k].kit
    if not B.payer(a, b, dh and "d" or "m") then return end
    if dh then S.sac[k] = (S.sac[k] or 0) + 1; local p = B.promo(); if p then p.m[k] = nil end; T.dire("Dans ton sac !") else B.acquiert(k); T.dire("C'est à toi !") end
    T.sauver()
  end
  local function changer(k)   -- 3 coquillages et 3 fleurs la premiere fois, puis gratuit ; prete le lendemain
    local f = k:sub(3); local o, de = maMaison()
    if not o then return T.dire("Pose d'abord ta maison sur l'île.") end
    if f == de then if S.mue then S.mue = nil; T.sauver(); return T.dire("Tu gardes ta maison.") end return T.dire("C'est déjà ta maison !") end
    if S.mue and S.mue.k == f then return T.dire("Elle sera prête demain matin.") end
    S.forme = S.forme or {}
    if not S.forme[f] then
      local p = PRIX.prix_maison; if S.coq < p[1] or (S.fleurs or 0) < p[2] then return T.dire("Il te faut [coq]" .. p[1] .. " et [fleur]" .. p[2] .. ".") end
      S.coq, S.fleurs, S.forme[f] = S.coq - p[1], S.fleurs - p[2], true
    end
    S.forme[de] = true; S.mue = { k = f, j = S.jour + 1 }; T.sauver(); T.dire("Ce sera prêt demain matin !")
  end
  function B.appui(b)
    local L, col = M.i and M.L[M.r].L or M.L, M.i and 5 or 4; local i, n = M.i or M.r, #L
    if b ~= "y" then M.tout = nil end
    if b == "x" then M = nil; return
    elseif b == "b" then if M.i then M.i = nil; local c = M.L[M.r].n; M.L = B.rubriques(); M.r = math.min(M.r, #M.L); for j, r in ipairs(M.L) do if r.n == c then M.r = j end end else M = nil end; return
    elseif b == "l1" or b == "r1" then M.r = (M.r - 1 + (b == "r1" and 1 or -1)) % #M.L + 1; if M.i then M.i = 1 end; return
    elseif b == "a" then
      if not M.i then M.i = 1; return end
      if M.L[M.r].forme then changer(L[i]) else acheter(L[i]) end; return
    elseif b == "y" then
      local c = M.i and M.L[M.r].c; if not c then return end
      local p, q, m = B.prixCollection(c); if m == 0 then return T.dire("Elle est déjà toute à toi !") end
      if not M.tout then M.tout = true; return T.dire("Tout : [noix]" .. p .. "  [coq]" .. q .. "   Encore Y ?") end
      M.tout = nil; if B.collection(c) then T.dire("Toute la collection est à toi !") end; return
    end
    i = T.bouge(b, i, n, col); if M.i then M.i = i else M.r = i end
  end
  local function image(k, x, y, w, h)
    local t, n = motif(k); if not t then
      if OBJ[k].kit then local im = img(OBJ[k].image); if im then local a, b = im:getDimensions(); local s = math.min(w / a, h / b, 1.2); G.draw(im, x, y, 0, s, s, a / 2, b / 2) end else T.vignette(k, x, y, w, h) end
      return
    end
    local im = img("assets/deco/" .. t .. "/" .. n .. "_t.jpg") ; if not im then return end
    local a, b = im:getDimensions(); local s = math.min(w / a, h / b); G.draw(im, x, y, 0, s, s, a / 2, b / 2); G.setColor(.79, .64, .35); G.setLineWidth(2); G.rectangle("line", x - a * s / 2, y - b * s / 2, a * s, b * s, 4); G.setColor(1, 1, 1)
  end
  local function pastille(x, y, t, c)   -- « -50 % », « à toi »
    local w = T.F.s:getWidth(t) + 14; G.setColor(c[1], c[2], c[3]); G.rectangle("fill", x - w, y, w, 22, 11); G.setColor(1, 1, 1); G.print(t, x - w + 7, y - 1)
  end
  function B.dessin(F)
    local R = M.L[M.r]; local ob = M.i; local de = select(2, maMaison())
    T.grille(ob and R.n or "Que cherches-tu ?", ob and R.L or M.L, ob or M.r, ob and 5 or 4, ob, function(q, x, y, cw, ch)
      image(ob and q or q.ic, x + cw / 2, y + (ob and ch / 2 or 45), cw - 26, ob and ch - 18 or 66)
      G.setFont(F.s)
      if not ob then
        G.setColor(.3, .2, .15); G.printf(q.court, x, y + 84, cw, "center"); if q.pro then pastille(x + cw - 6, y + 5, "-" .. q.pro .. " %", { .85, .3, .25 }) end
      elseif R.forme and q == "m_" .. (de or "") or not R.forme and B.acquis(q) then pastille(x + cw - 4, y + 4, "À toi", { .36, .62, .36 })
      elseif B.enPromo(q) then pastille(x + cw - 4, y + 4, "-50 %", { .85, .3, .25 }) end
    end)
    G.setFont(F.s); G.setColor(.3, .2, .15)
    if not ob then return G.printf("A : ouvrir   B : fermer", 20, 440, 600, "center") end
    local k = R.L[ob]; local t, n = motif(k); local a, b = B.prix(k)
    G.setFont(F.m); G.printf(t and PRIX.motifs[t][n] or OBJ[k].n, 20, 362, 600, "center"); G.setFont(F.s)
    local s = "[noix]" .. a .. "   [coq]" .. b
    if R.forme then s = k == "m_" .. (de or "") and "C'est ta maison" or S.mue and S.mue.k == k:sub(3) and "Prête demain matin" or S.forme and S.forme[k:sub(3)] and "Gratuit" or "[coq]" .. PRIX.prix_maison[1] .. "   [fleur]" .. PRIX.prix_maison[2]
    else s = (B.acquis(k) and "À toi" or s) .. "      " .. B.encore(OBJ[k] and not OBJ[k].kit and "d" or "m") end
    G.printf(s, 20, 394, 600, "center")
    local c, m = R.c; if c then _, _, m = B.prixCollection(c) end
    G.printf((R.forme and "A : choisir   " or B.acquis(k) and "" or "A : acheter   ") .. (c and m > 0 and "Y : tout (-" .. B.remise(c) .. " %)   " or "") .. "L1/R1 : rubrique   B : retour", 20, 438, 600, "center")
  end
  return B
end
