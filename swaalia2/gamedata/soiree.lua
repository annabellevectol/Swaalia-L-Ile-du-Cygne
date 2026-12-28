-- La pyjama party, le barbecue, le cinema en plein air et l'interieur de la tente (ou du tipi).
-- S.pyj = { d = jour, l = { "noix", "coquillage", "ananas2" } } les invites. De 18 h a 7 h, ils suivent Myah partout.
-- S.ten[tente ou tipi][place] = objet choisi (false : rien)   S.tenc[...][place] = ses couleurs
return function(T)
  local G, S, OBJ, img, C = love.graphics, T.S, T.OBJ, T.img, T.C
  local GES = require("donnees.gestes"); local temps = T.temps
  local F = {}
  local AMIS, AC, TE, RI = {}, nil, nil, nil    -- ceux qui suivent ; l'activite ; la tente ; le rideau ; les pas de Myah
  local ENF = { noix = "noix", coquillage = "coquillage", ananas = "ananas2", ananas2 = "ananas2" }
  local OUI = { noix = "Une pyjama party ? Super ! Je prends ma guitare !", coquillage = "Oh oui ! J'apporte mes plus beaux coquillages.", ananas2 = "Papa a dit oui ! Je prends ma petite couverture." }
  local MOT = { noix = { "Je peux jouer une berceuse, si tu veux.", "La la la… C'est la chanson de la pyjama party !" }, coquillage = { "D'habitude, je m'endors en écoutant les vagues.", "On est bien, tous ensemble." }, ananas2 = { "C'est ma première pyjama party !", "Je peux dormir à côté de toi ?" } }
  local AM = T.amis; local IV = AM.fiches   -- les enfants des autres iles, invites par telephone
  local PARTANTS = {}                      -- le matin, ils repartent vers le ponton
  for k, f in pairs(IV) do ENF[k], OUI[k], MOT[k] = k, f.oui, f.mot end
  local function borne(v, a, b) return math.max(a, math.min(b, v)) end
  local function heure() return S.min / 60 end
  local function fiche(k) return IV[k] or k == "ananas2" and T.HAB.ananas.e or T.HAB[k] end
  local function maison(k) return k == "ananas2" and "ananas" or k end
  local function invites() return S.pyj and S.pyj.l or {} end
  local function invite(k) for _, q in ipairs(invites()) do if q == k then return true end end return false end
  local function fete() local h = heure(); return #invites() > 0 and (h >= 18 and S.jour == S.pyj.d or h < 7 and S.jour == S.pyj.d + 1) end
  function F.pris(k) return invite(k) and fete() end        -- il est avec Myah : ni dehors tout seul, ni chez lui
  local function tentes() local L = {}; for _, o in ipairs(S.o) do if OBJ[o.k].ac == "tente" then L[#L + 1] = o end end return L end
  local function objet(k) local b, m; for _, o in ipairs(S.o) do if o.k == k then local d = (o.x - S.x) ^ 2 + (o.y - S.y) ^ 2; if not m or d < m then b, m = o, d end end end return b end
  local function rideau(fn) if not RI then RI = { t = 0, fn = fn } end end

  ---------------------------------------------------------------- inviter
  function F.propose(k)   -- a la fin d'une discussion : « Y : pyjama party »
    k = ENF[k]; if not k or invite(k) or #invites() >= 3 or heure() >= 21 or heure() < 7 then return end
    return { y = { "pyjama party", function()
      local n = fiche(k).n
      if #tentes() == 0 then return T.parler(n, { "Oh oui ! Mais il nous faut une tente ou un tipi pour dormir. Pose-en un sur ton île, puis redemande-moi !" }, k) end
      if not S.pyj then S.pyj = { d = S.jour, l = {} } end; S.pyj.l[#S.pyj.l + 1] = k; T.sauver()
      T.parler(n, { OUI[k], heure() < 18 and "On se retrouve à 18 heures !" or IV[k] and "J'arrive tout de suite !" or "Je te suis partout !" }, k)
    end } }
  end
  local function parleA(k)
    local L, p = MOT[k], {}; local h = heure()
    if not TE and h >= 18 and h < 23 then
      local b, e = objet("d_barbec"), objet("d_ecran")
      if b then p.x = { "barbecue", function() F.activite("bbq", b) end } end; if e then p.y = { "cinéma", function() F.activite("cine", e) end } end
    end
    T.parler(fiche(k).n, { TE and "Choisis ton lit, Myah, et on dort tous ensemble !" or L[love.math.random(#L)] }, k, nil, nil, nil, p)
  end
  function F.parler()   -- vrai si un ami est tout pres
    local b, m; for _, a in ipairs(AMIS) do local d = (a.x - S.x) ^ 2 + (a.y - S.y) ^ 2; if d < 60 ^ 2 and (not m or d < m) then b, m = a, d end end
    if not b then return false end; b.va, b.d, b.m = false, "p", S.x < b.x; parleA(b.k); return true
  end

  ---------------------------------------------------------------- ils suivent Myah, dans ses pas
  local PAS, imm = {}, 0
  local AUTOUR = { { -32, 5 }, { 32, 5 }, { -26, 20 }, { 26, 20 }, { -50, -4 }, { 50, -4 }, { -44, 26 }, { 44, 26 } }
  local function d2(a, x, y) return math.sqrt((a.x - x) ^ 2 + (a.y - y) ^ 2) end
  local function trace(dt)
    if PAS[1] and d2(S, PAS[1][1], PAS[1][2]) > 60 then PAS = {} end
    if not PAS[1] or d2(S, PAS[1][1], PAS[1][2]) > 4 then table.insert(PAS, 1, { S.x, S.y }); PAS[61] = nil; imm = 0; for _, a in ipairs(AMIS) do a.pl = nil end else imm = imm + dt end
  end
  local function avance(a, x, y, v) local dx, dy = x - a.x, y - a.y; local l = math.sqrt(dx * dx + dy * dy); if l < .5 then return end
    v = math.min(l, v); a.x, a.y = a.x + dx / l * v, a.y + dy / l * v; a.n = a.n + v / 45; a.va = true
    a.d = math.abs(dx) > math.abs(dy) * .8 and "p" or dy < 0 and "d" or "f"; if a.d == "p" then a.m = dx < 0 end end
  local function regarde(a) a.va = false; local q = S.x - a.x; if math.abs(q) > 14 then a.d, a.m = "p", q < 0 else a.d = "f" end end
  local function suit(a, i, dt)
    local l = d2(a, S.x, S.y); local tx, ty
    if l > 150 then   -- encore loin : il vient par un chemin libre
      a.w = (a.w or 0) - dt
      if not a.cx and a.w <= 0 then a.w = 1.5; a.cx, a.cy = T.gens().vers(a, S.x, S.y); a.but = { S.x, S.y }
        if not a.cx and not T.visible(a.x, a.y) then   -- pas de chemin : il arrive par le bord de l'ecran
          for j = 0, 15 do local x, y = S.x + math.cos(j * .3927) * 290, S.y + math.sin(j * .3927) * 260; if T.libre(x, y) and not T.visible(x, y) and T.gens().droit({ x = x, y = y }, S.x, S.y) then a.x, a.y = x, y; break end end
        end
      end
      if a.cx then if d2(a, a.cx, a.cy) < 3 then a.cx = nil; a.w = 0 else return avance(a, a.cx, a.cy, 95 * dt) end end
      a.va = false; return
    end
    a.cx = nil
    if imm > .45 then
      if not a.pl then for _, q in ipairs(AUTOUR) do local x, y = S.x + q[1], S.y + q[2]; local ok = T.libre(x, y)
        for _, b in ipairs(AMIS) do if b ~= a and b.pl and (b.pl[1] - x) ^ 2 + (b.pl[2] - y) ^ 2 < 24 ^ 2 then ok = false end end; if ok then a.pl = { x, y }; break end end end
      if a.pl then tx, ty = a.pl[1], a.pl[2] end
    end
    if not tx then local d, w = 0, 26 + (i - 1) * 22
      for j = 2, #PAS do d = d + math.sqrt((PAS[j][1] - PAS[j - 1][1]) ^ 2 + (PAS[j][2] - PAS[j - 1][2]) ^ 2); if d >= w then tx, ty = PAS[j][1], PAS[j][2]; break end end
      if not tx then if l < w + 6 then return regarde(a) end; local p = PAS[#PAS]; tx, ty = p[1], p[2] end
    end
    local q = d2(a, tx, ty); if q < (a.va and 1 or 4) then return regarde(a) end
    avance(a, tx, ty, math.min(130, 24 + q * 1.6) * dt)
  end
  local function debarque()   -- un invite arrive en bateau, la ou Myah ne regarde pas
    for i = 0, 40 do local x, y = 425, 598
      if i > 0 then local r = i * .3927; if i <= 16 then x, y = 425 + math.cos(r) * 40, 598 + math.sin(r) * 24 else x, y = S.x + math.cos(r) * (290 + i * 3), S.y + math.sin(r) * (260 + i * 3) end end
      if T.libre(x, y) and (T.dedans() or TE or not T.visible(x, y)) then return { x = x, y = y, d = "f", n = 0 } end
    end
  end
  local function dessineUn(a) if IV[a.k] then return AM.dessine(a.k, a.x, a.y, T.MYAH, a.d, a.m, a.va and a.n) end return T.gens().dessineUn(a) end
  local function debout(k, x, y, h, d, g) if IV[k] then return AM.dessine(k, x, y, h, d, g) end return T.gens().debout(k, x, y, h, d, g) end
  local function commence()   -- 18 h : ils arrivent, de la ou ils sont
    for _, k in ipairs(invites()) do local la = false; for _, a in ipairs(AMIS) do la = la or a.k == k end
      if not la then
        local a; if IV[k] then a = debarque() else a = T.gens().prend(k) or T.gens().depuis(maison(k)) end; if a then a.k, a.va, a.n, a.d = k, false, a.n or 0, a.d or "f"; a.ac, a.but, a.tx, a.joie = nil, nil, nil, nil; AMIS[#AMIS + 1] = a end
      end end
  end
  local function finit()   -- le lendemain matin, chacun rentre chez soi
    local L, n = {}, #invites(); for _, k in ipairs(invites()) do L[#L + 1] = fiche(k).n end
    if not TE and not T.dedans() then for _, a in ipairs(AMIS) do if T.visible(a.x, a.y) then if IV[a.k] then a.w, a.cx, a.pl = 0, nil, nil; PARTANTS[#PARTANTS + 1] = a else T.gens().rend(a, maison(a.k)) end end end end
    AMIS, PAS, S.pyj = {}, {}, nil; S.coq = S.coq + n * 2; T.sauver()
    T.dire((n > 1 and table.concat(L, ", ", 1, n - 1) .. " et " .. L[n] .. " ont" or L[1] .. " a") .. " adoré !  + [coq]" .. n * 2)
  end

  ---------------------------------------------------------------- barbecue et cinema : tout le monde a sa place autour
  local PA = { my = { { 296, 297, 121 }, { 330, 354, 113 }, { 333, 330, 166 } }, noix = { { 259, 311, 109 }, { 310, 352, 100 }, { 286, 329, 152 } }, bleu = { { 295, 277, 156 }, { 347, 329, 164 }, { 330, 289, 165 } }, lila = { { 294, 276, 134 }, { 379, 344, 173 }, { 432, 298, 216 } }, romi = { { 423, 275, 199 }, { 383, 345, 175 }, { 179, 291, 94 } },
    k_tobi = { { 227, 271, 89 }, { 295, 329, 76 }, { 214, 286, 108 } }, k_kev = { { 227, 276, 89 }, { 294, 339, 76 }, { 219, 295, 108 } }, coquillage = { { 278, 290, 140 }, { 337, 330, 128 }, { 233, 302, 97 } }, ananas2 = { { 244, 287, 88 }, { 315, 345, 69 }, { 229, 311, 115 } } }
  local function ech(k, assis) return T.MYAH * (k == "my" and 1 or fiche(k).h) / (PA[k][2][2] - 6) * (assis and (({ lila = .78, romi = .82, k_kev = .82 })[k] or .86) or 1) end
  local function cale(P, o)   -- une place prise, cachee ou dans l'eau : la plus proche qui convient
    local ok = {}
    local function bonne(x, y) if not T.libre(x, y) then return false end
      for _, z in ipairs(ok) do if (z.x - x) ^ 2 + ((z.y - y) * 1.5) ^ 2 < 54 ^ 2 then return false end end
      for _, q in ipairs(S.o) do local d = OBJ[q.k]; if q ~= o and not d.sol and d.h > 45 and q.y > y and q.y - d.h < y + 4 and math.abs(q.x - x) < math.max(d.r or 10, d.h * .4) + 8 then return false end end
      return true end
    for _, q in ipairs(P) do
      if not q.gril and not bonne(q.x, q.y) then local b, m
        for r = 8, 170, 8 do for i = 0, 15 do local x, y = q.x + math.cos(i * .3927) * r, q.y + math.sin(i * .3927) * r * .7; local c = r + (y < o.y + 24 and 60 or 0) + math.abs(x - o.x) * .8; if (not m or c < m) and bonne(x, y) then b, m = { x, y }, c end end end
        if b then q.x, q.y = b[1], b[2] end
      end
      ok[#ok + 1] = q
    end
  end
  local function places()
    local o, L, n = AC.o, AC.L, #AC.L; local P = {}
    local function rang(i) if n == 1 then return 0, 34 elseif n == 2 then return i == 1 and -32 or 32, 34 end; if i <= 2 then return (i == 1 and -1 or 1) * (n == 3 and 62 or 92), 34 end; return n == 3 and 0 or (i == 3 and -31 or 31), 50 end
    for i, k in ipairs(L) do
      local p = { k = k, f = 1 }
      if AC.t == "bbq" then
        if AC.ph == "gril" and i <= 2 then local g = i == 1 and -1 or 1; local q = PA[k][2]; p.gril = true; p.x, p.y, p.f = o.x + g * ((q[1] - q[3]) * ech(k) - 12), o.y + 1, -g
        else local x, y = rang(i); p.x, p.y = o.x + x, o.y + y end
      else local d = o.f and -1 or 1; p.x, p.y, p.f = o.x + d * (36 + (i - 1) * 40), o.y + 80 - (i - 1) * 18 + (i - 1) % 2 * 5, -d end
      P[i] = p
    end
    cale(P, o); AC.P = P
  end
  function F.activite(t, o)
    rideau(function()
      local L = { "my" }; for _, a in ipairs(AMIS) do L[#L + 1] = a.k end
      AC = { t = t, o = o, L = L, T = 0, ph = t == "bbq" and "gril" or "film", x = S.x, y = S.y }; places(); T.me.marche = false; T.gens().ecarte(o.x, o.y)
      if t == "cine" then o.on = true; T.jeu().debutFilm(); T.dire("Chut… le film commence !") else T.dire("Ça grille ! Quelle bonne odeur.") end
    end)
  end
  local function arrete()
    local A = AC; rideau(function()
      if A.o.on and A.t == "cine" then A.o.on = nil end
      local m = A.P[1]; if T.libre(m.x, m.y) then S.x, S.y = m.x, m.y else S.x, S.y = A.x, A.y end; T.me.dir = "down"
      for i, a in ipairs(AMIS) do local p = A.P[i + 1]; if p then a.x, a.y, a.d, a.pl, a.va = p.x, p.y, "f", nil, false end end; PAS = {}; AC = nil
    end)
  end
  local function bande(k, t, x, y, f)   -- une pose animee : 4 images, avec un passage en douceur
    local im, q = img("assets/ile/hab/an_" .. k .. "_" .. t .. ".png"), GES.gestes_taille[k][t]; if not im then return end
    local w, h = im:getWidth() / 4, im:getHeight(); local z = ech(k, t ~= "gril") * q[4]; local p, av, v = T.gens().moment(t, AC.T + #k * .37); local r, g, b, al = G.getColor()
    local function un(i, o) if o > 0 then G.setColor(r, g, b, al * math.min(1, o)); G.draw(im, G.newQuad(math.floor(i) * w, 0, w, h, im:getDimensions()), x, y, 0, f * z * q[1] / w, z * q[2] / h, q[3] * w / q[1], h) end end
    if v < 1 and av ~= p then un(av, 2 - 2 * v); un(p, 2 * v) else un(p, 1) end; G.setColor(r, g, b, al)
  end
  local function pose(p)
    if AC.t == "bbq" then return bande(p.k, p.gril and "gril" or "mange", p.x, p.y, p.f) end
    local im = img("assets/ile/hab/pj_" .. (p.k == "my" and "myah" or p.k) .. "_1.png"); if not im then return end
    local q = PA[p.k][1]; local z = ech(p.k, true); G.draw(im, p.x, p.y, 0, p.f * z * q[1] / im:getWidth(), z * q[2] / im:getHeight() * (1 + .006 * math.sin(AC.T * 2 + #p.k)), q[3] * im:getWidth() / q[1], im:getHeight())
  end
  function F.actif() return AC end
  function F.centre() if AC then return AC.o.x, AC.o.y - (AC.t == "cine" and 30 or 10) end end
  function F.dessins(L)
    if AC then for _, p in ipairs(AC.P) do L[#L + 1] = { y = p.y, f = function() pose(p) end } end
    else for _, a in ipairs(AMIS) do L[#L + 1] = { y = a.y, f = function() dessineUn(a) end } end end
    for _, a in ipairs(PARTANTS) do L[#L + 1] = { y = a.y, f = function() dessineUn(a) end } end
  end

  ---------------------------------------------------------------- la tente : repere de 2000 x 1124
  local DEB = {
    tente = { { "g_fan", 1002, 578 }, { "g_fan2", 415, 553 }, { "g_fan2", 1585, 553, 1 }, { "b1", 526, 1026 }, { "b2", 824, 1030 }, { "b3", 1176, 1031 }, { "b4", 1476, 1024 }, { "d_ours", 602, 846 }, { "d_lapin", 849, 849 }, { "d_cygne", 1174, 846 }, { "d_mouton", 1413, 842 }, { "c_etoile", 354, 924 }, { "c_pouf", 1577, 877 }, { "l_bois", 629, 1069 }, { "p_livres", 1674, 1072 } },
    tipi = { { "g_coq", 532, 729 }, { "g_coq", 1468, 729, 1 }, { "b5", 564, 1071 }, { "b6", 852, 998 }, { "b7", 1146, 981 }, { "b8", 1445, 1066 }, { "d_ours", 505, 917 }, { "d_lapin", 808, 864 }, { "d_cygne", 1175, 849 }, { "d_etoile", 1510, 905 }, { "c_beige", 321, 1002 }, { "c_natte", 1668, 1007 }, { "l_or", 648, 878 }, { "p_cubes", 1378, 885 } } }
  local SOL = { tente = { { 545, 800 }, { 1455, 800 }, { 1850, 1045 }, { 1850, 1100 }, { 150, 1100 }, { 150, 1045 } }, tipi = { { 610, 835 }, { 1390, 835 }, { 1700, 1085 }, { 1700, 1108 }, { 300, 1108 }, { 300, 1085 } } }
  local GR = { [20] = "Lits", [21] = "Coussins", [22] = "Doudous", [23] = "Lumières", [24] = "Meubles" }
  local ZT, HM = 480 / 1124, 159
  local MOD = {}; for k, d in pairs(OBJ) do if d.ten then local c = d.g .. (d.mur and "m" or ""); MOD[c] = MOD[c] or {}; table.insert(MOD[c], k) end end
  for _, L in pairs(MOD) do table.sort(L, function(a, b) local x, y = tonumber(a:match("%d+$")), tonumber(b:match("%d+$")); if x and y and x ~= y then return x < y end return a < b end) end
  local ED   -- amenager { i = place, j = modele }
  local function choix() S.ten = S.ten or {}; S.ten[TE.k] = S.ten[TE.k] or {}; return S.ten[TE.k] end
  local function teintes() S.tenc = S.tenc or {}; S.tenc[TE.k] = S.tenc[TE.k] or {}; return S.tenc[TE.k] end
  local function mis(i) local v = choix()[i]; if v == nil then return "te_" .. DEB[TE.k][i][1] end return v end
  local function modeles(i) local d = OBJ["te_" .. DEB[TE.k][i][1]]; return MOD[d.g .. (d.mur and "m" or "")] end
  local function vu(i) if ED and ED.i == i then return modeles(i)[ED.j] end return mis(i) end
  local function forme(i)   -- l'objet montre a cette place : chemin, x, y, retourne, taille, fiche
    local k = vu(i); if not k then return end; local q, d = DEB[TE.k][i], OBJ[k]; if d.vm and math.abs(q[2] - 1000) < 330 then d = d.vm end
    local f = q[4] == 1; if d.lit then f = (d.lit[1] > .5) == (q[2] > 1000) end
    local im = img(d.v[1]); if not im then return end; return d.v[1], q[2], q[3], f, d.h / im:getHeight(), d, im
  end
  local function lits() local L = {}; for i, q in ipairs(DEB[TE.k]) do if q[1]:find("^b%d") then L[#L + 1] = i end end return L end
  local function sol(x, y) return T.dans(SOL[TE.k], x, y) end
  local function gene(x, y) for _, i in ipairs(lits()) do local q = DEB[TE.k][i]; if ((x - q[2]) / 170) ^ 2 + ((y - q[3] + 106) / 88) ^ 2 < 1 then return true end end return false end
  local PLACES = { { 790, 1082 }, { 1210, 1082 }, { 610, 1082 } }
  local function litPres()
    local b, m; for _, i in ipairs(lits()) do local q = DEB[TE.k][i]; local d = math.sqrt(math.max(0, math.abs(TE.x - q[2]) - 130) ^ 2 + math.max(0, math.abs(TE.y - q[3] + 88) - 88) ^ 2) + math.abs(TE.x - q[2]) * .2; if d < 190 and (not m or d < m) then b, m = i, d end end
    return b
  end
  local function amiPres() if TE.k and fete() then for i, k in ipairs(invites()) do local p = PLACES[i]; if (TE.x - p[1]) ^ 2 + (TE.y - p[2]) ^ 2 < 90 ^ 2 then return k end end end end
  function F.tente() return TE end
  function F.entre(o) rideau(function() TE = { k = o.k == "d_tipi" and "tipi" or "tente", o = o, x = 1000, y = 1080, cx = 1000 }; T.me.dir = "up"; if not S.tenVu then S.tenVu = 1; T.dire("Approche-toi d'un lit pour dormir !") end end) end
  local function sort()
    rideau(function()
      local o = TE.o; TE, ED = nil, nil; T.me.dir = "down"; for _, q in ipairs({ { 0, 14 }, { 0, 24 }, { -30, 14 }, { 30, 14 }, { 0, 40 }, { -50, 10 }, { 50, 10 } }) do if T.libre(o.x + q[1], o.y + q[2]) then S.x, S.y = o.x + q[1], o.y + q[2]; break end end
      PAS = {}; for i, a in ipairs(AMIS) do for j = 0, #AUTOUR - 1 do local q = AUTOUR[(i + j - 1) % #AUTOUR + 1]; local x, y = S.x + q[1], S.y + q[2]; if T.libre(x, y) then a.x, a.y, a.va, a.d, a.pl = x, y, false, "f", nil; break end end end
    end)
  end
  local function dort(i)
    local L = {}; for _, j in ipairs(lits()) do if j ~= i then L[#L + 1] = j end end; table.sort(L, function(a, b) return math.abs(a - i) < math.abs(b - i) end)
    rideau(function()
      TE.do_ = { t = 0, nuit = S.min >= 19 * 60 or S.min < 6 * 60, q = { [i] = "myah" } }
      if fete() then for j, k in ipairs(invites()) do TE.do_.q[L[j]] = k end; T.dire("Bonne nuit, tout le monde !") end
    end)
  end
  function F.appui(b)   -- rend vrai quand la soiree prend le bouton
    if RI then return true end
    if AC then if (b == "a" or b == "b") and AC.T > .6 then arrete() end return true end
    if not TE then return false end
    if TE.do_ then if not TE.do_.nuit and (b == "a" or b == "b") then TE.do_ = nil end return true end
    if ED then
      local n, M = #DEB[TE.k], modeles(ED.i)
      local function va(i) ED.i = (i - 1) % n + 1; ED.j = 1; for j, k in ipairs(modeles(ED.i)) do if k == (mis(ED.i) or "te_" .. DEB[TE.k][ED.i][1]) then ED.j = j end end end
      if b == "right" then va(ED.i + 1) elseif b == "left" then va(ED.i - 1)
      elseif b == "down" then ED.j = ED.j % #M + 1 elseif b == "up" then ED.j = (ED.j - 2) % #M + 1
      elseif b == "a" then
        if mis(ED.i) == M[ED.j] then if OBJ[M[ED.j]].lit then return true end; choix()[ED.i] = false; T.dire("Rangé") else choix()[ED.i] = M[ED.j]; teintes()[ED.i] = nil; T.dire("Installé !") end; T.sauver()
      elseif b == "x" then
        if mis(ED.i) ~= M[ED.j] then T.dire("Installe-le d'abord.") else local c = teintes(); c[ED.i] = c[ED.i] or {}; local p = forme(ED.i); C.ouvrir(C.zones(OBJ[M[ED.j]], p), c[ED.i], T.sauver) end
      elseif b == "b" then ED = nil end
      return true
    end
    if b == "x" then ED = { i = lits()[1], j = 1 }; for j, k in ipairs(modeles(ED.i)) do if k == mis(ED.i) then ED.j = j end end
    elseif b == "b" then sort()
    elseif b == "a" then local k = amiPres(); if k and not (litPres() and TE.y < 1070) then parleA(k) elseif litPres() then dort(litPres()) end end
    return true
  end

  function F.occupe() return RI or AC or TE end
  function F.maj(dt, x, y)   -- vrai quand la soiree s'occupe de Myah
    if RI then
      RI.t = RI.t + dt; if RI.t > .35 and RI.fn then local f = RI.fn; RI.fn = nil; f() end; if RI.t > .8 then RI = nil end
    end
    if S.pyj and not fete() and (S.jour > S.pyj.d) and not T.parle() and not (TE and TE.do_) and not RI and not AC then finit() end
    if fete() then commence() end
    for i = #PARTANTS, 1, -1 do local a = PARTANTS[i]; a.w = a.w - dt; a.va = false
      if T.dedans() or TE or not T.visible(a.x, a.y) or a.w < -40 or d2(a, 425, 598) < 5 then table.remove(PARTANTS, i)
      elseif not T.parle() then if not a.cx and a.w <= 0 then a.cx, a.cy = T.gens().vers(a, 425, 598); if not a.cx then a.w = 1 end end
        if a.cx then if d2(a, a.cx, a.cy) < 3 then a.cx = nil else avance(a, a.cx, a.cy, 45 * dt) end end end
    end
    if T.dedans() then return false end
    if AC then
      AC.T = AC.T + dt; if AC.t == "bbq" and AC.ph == "gril" and AC.T > 8 and not RI then rideau(function() if AC then AC.ph = "assis"; places(); T.dire("Miam, c'est délicieux !") end end) end
      if (x ~= 0 or y ~= 0) and AC.T > .6 and not RI and not T.parle() then arrete() end
      return true
    end
    if TE then
      local D = TE.do_
      if D then
        D.t = D.t + dt
        if D.nuit and not D.fait and D.t > 5 then D.fait = true; if S.min > 12 * 60 then S.jour = S.jour + 1 end; S.min = 7 * 60; T.matin(); T.sauver() end
        if D.nuit and D.t > 6.4 then TE.do_ = nil; if not S.pyj then T.dire("Bonjour Myah ! Bien dormi ?") end end
        return true
      end
      if RI or ED or T.parle() then x, y = 0, 0 end
      if x ~= 0 or y ~= 0 then
        T.me.marche = true; T.me.t = T.me.t + dt; T.me.dir = math.abs(x) >= math.abs(y) and (x < 0 and "left" or "right") or y < 0 and "up" or "down"
        local nx, ny = TE.x + x * 260 * dt, TE.y + y * 170 * dt; local deja = gene(TE.x, TE.y)
        if sol(nx, TE.y) and (deja or not gene(nx, TE.y)) then TE.x = nx end; if sol(TE.x, ny) and (deja or not gene(TE.x, ny)) then TE.y = ny end
      end
      return true
    end
    trace(dt); for i, a in ipairs(AMIS) do if T.parle() then a.va = false else suit(a, i, dt) end end
    if fete() and heure() >= 23 and S.pyj.tard ~= 1 and not T.occupe() then S.pyj.tard = 1; T.dire("Il est tard ! Tout le monde à la tente ?") end
    return RI ~= nil
  end

  ---------------------------------------------------------------- dessin
  local DRAP = {}
  local function drap(p) if not DRAP[p] then local ok, D = pcall(love.image.newImageData, p); if ok then local w, h = D:getDimensions(); local r, g, b = D:getPixel(math.floor(w * .45), math.floor(h * .62)); DRAP[p] = { r, g, b } else DRAP[p] = { .96, .91, .81 } end end return DRAP[p] end
  local function dormeur(k, p, x, y, f, d, w, h)
    local a, b = img("assets/ile/hab/dodo_" .. k .. ".png"), img("assets/ile/hab/dodo_c1.png"); if not a or not b then return end
    local X, Y = x + (d.lit[1] - .5) * w * (f and -1 or 1), y - (1 - d.lit[2]) * h; local g = (d.lit[1] > .5) ~= f; local e = 235 / a:getWidth(); local v = e * (1 + .012 * math.sin(temps() * 1.6 + #k)); local m = g and -1 or 1
    G.setColor(1, 1, 1); local q = .6 * m; G.draw(a, X, Y, q, m * e, v, a:getWidth() * .3125, a:getHeight() * .452); G.setColor(drap(p)); G.draw(b, X, Y, q, m * e, v, b:getWidth() * .3125, b:getHeight() * .452); G.setColor(1, 1, 1)
    G.setFont(T.F.m); for i = 0, 1 do local u = (temps() * .3 + i / 2 + #k * .13) % 1; G.setColor(1, 1, 1, math.sin(u * math.pi) * .95); G.print("z", X + 20 + u * 40, Y - 70 - u * 80, 0, 2 + u, 2 + u) end; G.setColor(1, 1, 1)
  end
  function F.dessin()
    local D = TE.do_; local but = D and 1000 or ED and DEB[TE.k][ED.i][2] or TE.x; TE.cx = TE.cx + (borne(but, 320 / ZT, 2000 - 320 / ZT) - TE.cx) * math.min(1, love.timer.getDelta() * 5)
    local n = T.nuit(); for i = 0, 23 do local u = i / 23; local function c(a, b) return a + (b - a) * n end; G.setColor(c(.5 + u * .3, .08 + u * .1), c(.78 + u * .12, .09 + u * .1), c(.95, .26 + u * .2)); G.rectangle("fill", 0, i * 12, 640, 13) end
    if n > .1 then for i = 0, 39 do G.setColor(1, 1, .9, n * (.4 + .6 * math.abs(math.sin(temps() * .8 + i)))); G.circle("fill", 60 + i * 137 % 520, i * 53 % 210, 1 + i % 3 * .4) end end
    G.push(); G.translate(320, 0); G.scale(ZT); G.translate(-TE.cx, 0); G.setColor(1, 1, 1)
    local fond = img("assets/ile/t/" .. TE.k .. "_i0.png"); if fond then G.draw(fond, 0, 0, 0, 2000 / fond:getWidth(), 1124 / fond:getHeight()) end
    local L = {}
    for i in ipairs(DEB[TE.k]) do local p, x, y, f, s, d, im = forme(i)
      if p then
        local w, h = im:getWidth() * s, d.h; local prof = d.mur and -1 or y; local bx, by = x, y
        if d.g == 22 or d.g == 21 then for _, j in ipairs(lits()) do local q = DEB[TE.k][j]; if math.abs(x - q[2]) < 200 and y > q[3] - 294 and y < q[3] - 18 then prof = q[3] + .1; if D and D.q[j] then bx, by = x + (q[2] < 1000 and -150 or 150), y + 60 end end end end
        L[#L + 1] = { y = prof, f = function()
          C.draw(img, p, nil, S.tenc and S.tenc[TE.k] and S.tenc[TE.k][i], bx, by, 0, f and -s or s, s, im:getWidth() / 2, im:getHeight())
          if D and D.q[i] then dormeur(D.q[i], p, x, y, f, d, w, h) end
          if ED and ED.i == i and not C.ouverte() then G.setColor(.45, .85, .4); G.setLineWidth(6); G.rectangle("line", x - w / 2 - 8, y - h - 8, w + 16, h + 16, 18); G.setColor(1, 1, 1) end
        end }
      end
    end
    if not D then
      if not ED then L[#L + 1] = { y = TE.y, f = function() T.myah(TE.x, TE.y, HM) end } end
      if fete() and not ED then for i, k in ipairs(invites()) do local p = PLACES[i]; local pr = amiPres() == k; L[#L + 1] = { y = p[2], f = function() debout(k, p[1], p[2], HM, pr and math.abs(TE.x - p[1]) > 30 and "p" or "f", TE.x < p[1]) end } end end
    end
    table.sort(L, function(a, b) return a.y < b.y end); for _, q in ipairs(L) do q.f() end
    G.pop()
    if D then
      G.setColor(.06, .07, .23, .3 * math.min(1, D.t / 1.2)); G.rectangle("fill", 0, 0, 640, 480)
      if D.nuit then local v = D.t < 5 and (D.t - 3.6) / 1.2 or (6.4 - D.t) / 1.2; if v > 0 then G.setColor(.02, .03, .08, math.min(1, v)); G.rectangle("fill", 0, 0, 640, 480) end end
      G.setColor(1, 1, 1)
    end
  end
  function F.aide(boite, F2, largeur)   -- les boutons, en bas
    if RI or T.parle() then return end; local s
    if AC then s = "A : se lever"
    elseif TE and TE.do_ then s = not TE.do_.nuit and "A : se lever" or nil
    elseif TE and ED then
      if C.ouverte() then G.push(); G.translate(0, -328); C.dessin(boite, F2); G.pop(); return end   -- en haut : les lits restent visibles
      local M = modeles(ED.i); local k = M[ED.j]; local la = mis(ED.i) == k; boite(40, 44, 560, 84); G.setFont(F2.m); G.printf(OBJ[k].n, 50, 48, 540, "center"); G.setFont(F2.s)
      G.printf(GR[OBJ[k].g] .. "   " .. ED.j .. "/" .. #M .. "   " .. (la and "Déjà installé" or "Offert"), 50, 74, 540, "center")
      G.printf((la and (OBJ[k].lit and "" or "A : ranger   ") .. "X : couleurs   " or "A : installer   ") .. "B : fini", 50, 98, 540, "center"); return
    elseif TE then local k = amiPres(); local p = k and not (litPres() and TE.y < 1070); s = (p and "A : parler   " or litPres() and "A : dormir   " or "") .. "X : aménager   B : sortir" end
    if s then G.setFont(F2.s); local w = largeur(s) + 32; local y = TE and 44 or 436; boite(320 - w / 2, y, w, 32); G.printf(s, 320 - w / 2, y + 6, w, "center") end
  end
  function F.rideau() if RI then local u = RI.fn and RI.t / .35 or 1 - (RI.t - .35) / .45; G.setColor(.1, .07, .2, borne(u, 0, 1)); G.rectangle("fill", 0, 0, 640, 480); G.setColor(1, 1, 1) end end
  function F.amis() return AMIS end
  F.fete, F.invite = fete, invite
  return F
end
