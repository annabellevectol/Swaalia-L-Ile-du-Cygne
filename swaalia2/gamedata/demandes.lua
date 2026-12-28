-- Ce que les habitants demandent, leurs mercis, et les cadeaux.
-- S.hab[qui] = { renc = rencontre au ponton, bj = salue, q = demande en cours, qj = jour de la prochaine, n = demandes reussies,
--                fin = cadeau de la maison finie recu, of = cadeaux recus de Myah, cj = jour de son dernier cadeau, d = jour ou il a redit sa demande }
-- q = { t = "base" | "meu" | "coul" | "mur" | "sol", n = emplacement, r = piece, p = photo d'avant }
-- S.fleurs, S.poi : fleurs et poissons du sac
return function(T)
  local G, S, OBJ, img, C = love.graphics, T.S, T.OBJ, T.img, T.C
  local D, PRIX = require("donnees.habitants"), require("donnees.prix"); local HAB = D.habitants
  local O = {}
  local RANG = { chat = 0, theiere = 1, coquillage = 2, noix = 3, ananas = 4 }
  local AIME = { chat = "poi", theiere = "fleurs", noix = "noix", coquillage = "coq", ananas = "noix" }
  local UN = setmetatable({ lit2 = "un deuxième lit" }, { __index = D.maison_un })
  local MON = { lit = "mon lit", lit2 = "le deuxième lit", evier = "ma cuisine", lavabo = "mon lavabo", wc = "mes toilettes", chevet = "ma table de chevet", commode = "ma commode", armoire = "mon armoire", canape = "mon canapé", basse = "ma table basse", biblio = "ma bibliothèque", fauteuil = "mon fauteuil", frigo = "mon frigo", bain = "ma salle d'eau" }
  local OU = { "mon salon", "ma cuisine", "ma salle de bain", "ma chambre" }
  local CAD   -- le choix du cadeau { k, i, L }
  function O.etat(k) S.hab = S.hab or {}; S.hab[k] = S.hab[k] or {}; return S.hab[k] end
  local etat = O.etat
  local function meuble(k, s) return S.mz and S.mz[k] and S.mz[k][s] end
  local function base(k) local L = {}; for _, s in ipairs(D.maison_base) do L[#L + 1] = s; if s == "lit" and HAB[k].e then L[2] = "lit2" end end return L end
  local function manque(k) local R = {}; for _, s in ipairs(base(k)) do if not meuble(k, s) then R[#R + 1] = s end end return R end
  local function liste(L) if #L < 2 then return L[1] or "" end return table.concat(L, ", ", 1, #L - 1) .. " et " .. L[#L] end
  local function noms(L)   -- lavabo, toilettes et baignoire ensemble : « une salle de bain »
    local la, R = {}, {}; for _, s in ipairs(L) do la[s] = true end; local sdb = la.lavabo and la.wc and la.bain
    for _, s in ipairs(L) do if not (sdb and (s == "lavabo" or s == "wc" or s == "bain")) then R[#R + 1] = s == "evier" and "une cuisine" or UN[s] end end
    if sdb then R[#R + 1] = "une salle de bain" end; return liste(R)
  end
  local function photo(k, s)   -- la couleur et le motif d'un emplacement, pour voir si Myah a change quelque chose
    local c, m = S.coul and S.coul[k] and S.coul[k][s] or {}, S.sm and S.sm[k] and S.sm[k][s]
    return (c[1] or "-") .. "," .. (c[2] or "-") .. "," .. (c[3] or "-") .. "," .. (m or "-")
  end
  local function place(q) return (q.t == "mur" or q.t == "sol") and q.t .. q.r or q.n end
  local function demande(k)   -- la prochaine demande : surtout des meubles, parfois un mur, un sol ou une couleur
    local s = etat(k); local n, a, q, M = s.n or 0, RANG[k], nil, {}
    for _, m in ipairs(HAB[k].o) do if not meuble(k, m) then M[#M + 1] = m end end
    if #manque(k) > 0 then q = { t = "base" }
    elseif #M > 0 and n % 3 ~= 2 then q = { t = "meu", n = M[1] }
    else
      local P, i = {}, (n + a) % 3
      for _, m in ipairs(HAB[k].o) do local o = meuble(k, m); if o and #C.zones(OBJ[o], OBJ[o].image) > 0 then P[#P + 1] = m end end
      if i == 2 and #P > 0 then q = { t = "coul", n = P[(n * 3 + a) % #P + 1] } else q = { t = i == 1 and "sol" or "mur", r = (n + a * 2) % 4 + 1 } end
    end
    if q.t ~= "base" and q.t ~= "meu" then q.p = photo(k, place(q)) end
    s.q = q; return q
  end
  local function fait(k)
    local q = etat(k).q; if not q then return false end
    if q.t == "base" then return #manque(k) == 0 elseif q.t == "meu" then return meuble(k, q.n) and true or false end
    if q.t == "coul" and not meuble(k, q.n) then return false end
    return photo(k, place(q)) ~= q.p
  end
  local function fini(k) if #manque(k) > 0 then return false end; for _, m in ipairs(HAB[k].o) do if not meuble(k, m) then return false end end return true end
  local function texte(k)
    local q, H = etat(k).q, HAB[k]
    if q.t == "base" then return (H.e and "Pour nous installer, il nous faut encore " or "Pour m'installer, il me faut encore ") .. noms(manque(k)) .. "." end
    if q.t == "meu" then return "J'aimerais " .. UN[q.n] .. ", " .. H.q[q.n] .. ". Tu veux bien " .. (UN[q.n]:find("^une ") and "la" or "le") .. " choisir pour moi ?" end
    if q.t == "coul" then return "J'ai envie de changement ! Tu veux bien repeindre " .. MON[q.n] .. " ? Choisis la couleur que tu veux." end
    return "Tu veux bien changer " .. (q.t == "mur" and "les murs" or "le sol") .. " de " .. OU[q.r] .. " ? Un motif ou une couleur, comme tu veux !"
  end
  local function ou() return T.dedans() and "Choisis ici, avec X : aménager. C'est moi qui paie !" or "Entre chez moi pour choisir. C'est moi qui paie !" end
  function O.attend(k)   -- il a quelque chose a dire : une petite bulle « ! »
    local s = etat(k); if not s.bj then return true end
    if s.q then return fait(k) end
    return not s.fin and fini(k) or S.jour >= (s.qj or 0)
  end
  function O.veut(k)   -- les emplacements demandes, pas encore faits
    local s = HAB[k] and etat(k); if not s or not s.bj or not s.q or fait(k) then return {} end
    return s.q.t == "base" and manque(k) or { place(s.q) }
  end
  function O.finDeco(k)   -- en quittant l'amenagement chez un habitant
    local s = HAB[k] and etat(k); if not s or not s.q or not s.bj then return end
    if fait(k) and T.dort() then return T.dire("C'est fait ! Tu lui diras demain.") end
    if fait(k) then return T.dire("C'est fait ! Va le dire à " .. HAB[k].n .. ".") end
    local L = s.q.t == "base" and manque(k) or {}
    if #L == 1 then T.dire("Il manque encore " .. UN[L[1]] .. ".") elseif #L > 1 then T.dire("Il manque encore " .. #L .. " meubles.") end
  end

  local function don(t)   -- un petit cadeau, lie a ce qu'il vient de faire
    local A = { "fruit", "fleur", "peche", "mer" }; if t ~= "fruit" and t ~= "fleur" and t ~= "peche" and t ~= "mer" then t = A[love.math.random(4)] end
    if t == "fruit" then S.noix = S.noix + 2; return "J'ai fait une belle cueillette.", "Tiens, Myah, c'est pour toi : [noix]2 !"
    elseif t == "fleur" then S.fleurs = (S.fleurs or 0) + 3; return "J'ai cueilli des fleurs, et j'ai pensé à toi.", "Voilà pour toi : [fleur]3 !"
    elseif t == "peche" then S.poi = (S.poi or 0) + 1; return "Ça a bien mordu, aujourd'hui !", "Tiens, Myah, c'est pour toi : [poi]1 !" end
    S.coq = S.coq + 2; return "Regarde ce que j'ai trouvé sur la plage !", "C'est pour toi : [coq]2 !"
  end
  local function collection(k)   -- la maison est toute decoree : sa collection offerte ; vrai si Myah avait deja tout
    S.meu = S.meu or {}; local neuf = false
    for o, d in pairs(OBJ) do if d.kit and o:find("^k_" .. k .. "_") and not S.meu[o] then S.meu[o] = true; neuf = true end end
    if not neuf then S.coq, S.noix = S.coq + 4, S.noix + 2 end
    return not neuf
  end
  function O.parle(k, a)   -- a : celui qui parle (a.der : ce qu'il vient de faire)
    local s, H = etat(k), HAB[k]
    local function dit(L) T.sauver(); T.parler(H.n, L, k, nil, nil, true) end
    if not s.bj then
      local L = {}; if s.renc then L = H.e and { "Bonjour Myah ! La famille Tortoluga est enfin chez elle. Quel bel endroit !" } or { "Bonjour Myah ! Me voilà chez moi. Quel bel endroit tu m'as choisi !" } else for _, t in ipairs(H.bj) do L[#L + 1] = t end end
      s.bj, s.d = 1, S.jour; if not s.q then demande(k) end
      if not fait(k) then L[#L + 1] = texte(k); L[#L + 1] = ou() end
      return dit(L)
    end
    local L = {}
    if s.q and fait(k) then
      s.n, s.q, s.qj = (s.n or 0) + 1, nil, S.jour + 2; S.coq, S.noix = S.coq + 2, S.noix + 1; a.joie = 2.5
      L = { H.me, "Tiens, pour toi : [coq]2 et [noix]1 !" }
      if s.n % 3 == 0 then   -- toutes les 3 demandes, un papier peint ou un sol en plus
        S.meu = S.meu or {}; local P = {}
        for _, t in ipairs({ "mur", "sol" }) do for n = 0, 40 do if PRIX.motifs[t][n] and not S.meu[t .. n] then P[#P + 1] = { t, n } end end end
        if #P > 0 then local m = P[love.math.random(#P)]; S.meu[m[1] .. m[2]] = true; L[#L + 1] = "Et voici " .. (m[1] == "mur" and "un papier peint" or "un sol") .. " pour ta maison : « " .. PRIX.motifs[m[1]][m[2]] .. " » !" end
      end
    end
    if not s.fin and not s.q and fini(k) then
      s.fin = 1; a.joie = 2.5; L[#L + 1] = "Ma maison est toute décorée, grâce à toi !"
      L[#L + 1] = collection(k) and "Voilà [coq]4 et [noix]2. Merci, Myah !" or "Je t'offre toute la collection " .. PRIX.collection_noms[k] .. " pour chez toi !"
    end
    if #L > 0 then return dit(L) end
    if not s.q and S.jour >= (s.qj or 0) then demande(k); s.d = S.jour; return dit({ "Myah ! Tu tombes bien.", texte(k), ou() }) end
    if s.cj ~= S.jour and love.math.random() < .6 then s.cj = S.jour; a.joie = 2.5; return dit({ don(a.der) }) end
    if s.q and s.d ~= S.jour then s.d = S.jour; return dit({ texte(k), ou() }) end   -- il redit sa demande une fois par jour, puis une fois sur trois
    if s.q and love.math.random() < .34 then return dit({ texte(k) }) end
    if H.e and T.enfant(a) then return T.parler(H.e.n, H.e.t[love.math.random(#H.e.t)], H.e.k) end
    dit(H.t[love.math.random(#H.t)])
  end

  ---------------------------------------------------------------- offrir quelque chose du sac
  local FR = { "citron", "goyave", "papaye", "carambole", "pain", "cacao" }
  local function fruit() local b; for _, k in ipairs(FR) do local n = S.fr and S.fr[k] or 0; if n > 0 and (not b or n > S.fr[b]) then b = k end end return b end   -- le fruit que Myah a en plus grand nombre
  local function nb(k) if k ~= "fruit" then return S[k] or 0 end local f = fruit(); return f and S.fr[f] or 0 end
  local SAC = { { "fruit", nil, "Mmm, un fruit de ton jardin ! Il sent si bon." }, { "noix", "coconut", "Mmm, un fruit ! Je vais me régaler." }, { "fleurs", "fleur0", "Une fleur ! Elle sent si bon. Je vais la mettre dans un vase." }, { "poi", "fish", "Oh, le beau poisson ! Merci, Myah." }, { "coq", "shell", "Quel joli coquillage ! Je le garde précieusement." } }
  local function sac() local L = {}; for _, q in ipairs(SAC) do if nb(q[1]) > 0 then L[#L + 1] = q end end return L end
  function O.peutOffrir() return #sac() > 0 end
  function O.offrir(k, a) CAD = { k = k, a = a, i = 1, L = sac() }; if #CAD.L == 0 then CAD = nil end end
  function O.ouvert() return CAD end
  function O.appui(b)
    local n = #CAD.L
    if b == "right" then CAD.i = CAD.i % n + 1 elseif b == "left" then CAD.i = (CAD.i - 2) % n + 1
    elseif b == "b" then CAD = nil
    elseif b == "a" then
      local k, a, q = CAD.k, CAD.a, CAD.L[CAD.i]; CAD = nil; local s, L = etat(k), {}
      if q[1] == "fruit" then local f = fruit(); S.fr[f] = S.fr[f] - 1 else S[q[1]] = S[q[1]] - 1 end; s.of = (s.of or 0) + 1; if a then a.joie = 2.5 end
      if AIME[k] == q[1] or AIME[k] == "noix" and q[1] == "fruit" then L[1] = "Oh, Myah ! C'est exactement ce que je préfère !" end; L[#L + 1] = q[3]
      if s.of % 3 == 0 then L[#L + 1] = "Tu es si généreuse… Moi aussi, j'ai quelque chose pour toi !"; local _, t = don(); L[#L + 1] = t end
      T.sauver(); T.parler(HAB[k].n, L, k)
    end
  end
  function O.dessin(boite, F)   -- une image et le nombre a cote
    local n = #CAD.L; local E = n > 4 and 118 or 130; local w = math.max(420, n * E + 30); local x0 = 320 - w / 2
    boite(x0, 322, w, 146); G.setFont(F.m); G.printf("Offrir à " .. HAB[CAD.k].n, x0, 328, w, "center")
    for i, q in ipairs(CAD.L) do
      local x = 320 + (i - (n + 1) / 2) * E; local t = tostring(nb(q[1]))
      if i == CAD.i then G.setColor(1, .9, .68); G.rectangle("fill", x - E / 2 + 3, 364, E - 6, 66, 12); G.setColor(.79, .64, .35); G.setLineWidth(3); G.rectangle("line", x - E / 2 + 3, 364, E - 6, 66, 12) end
      local g = x - (62 + F.m:getWidth(t)) / 2
      G.setColor(1, 1, 1); local im = img("assets/ui/items/" .. (q[2] or "fr_" .. fruit()) .. ".png"); if im then local z = math.min(54 / im:getWidth(), 50 / im:getHeight()); G.draw(im, g + 27, 397, 0, z, z, im:getWidth() / 2, im:getHeight() / 2) end
      G.setColor(.3, .2, .15); G.print(t, g + 62, 382)
    end
    G.setFont(F.s); G.printf("A : offrir   B : retour", x0, 438, w, "center")
  end
  return O
end
