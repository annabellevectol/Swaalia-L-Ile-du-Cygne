-- Dehors, avec les objets poses : s'asseoir, s'allonger, jouer (marelle, toboggan, balancoire...), feu, lampes, film, petits mots.
-- o.on = feu allume ou film en cours   o.off = lampe eteinte   S.let = jour de la derniere lettre
-- Les dessins de l'aire de jeux sont reperes comme sur le web (BOX) ; ici les images de Myah (assets/ile/p2) sont a moitie.
return function(T)
  local G, S, OBJ, img, C = love.graphics, T.S, T.OBJ, T.img, T.C
  local J, a = {}, nil              -- a : Myah joue ou se repose { o = objet, t = temps }
  local temps, sin, cos, pi = T.temps, math.sin, math.cos, math.pi
  local function borne(v, x, y) return math.max(x, math.min(y, v)) end
  local fx                          -- petits coeurs ou confettis { o, t, q }
  local COUCHE = { d_transat = { .07, -.08 }, d_serviette = { .07, -.08 }, d_duvet = { .1, -.12 }, d_hamac = { -.01, -.07 } }   -- la tete sur le coussin
  local MOTS = { marelle = "sauter", toboggan = "glisser", balanc = "se balancer", trampo = "rebondir", chevalr = "galoper", tourn = "tourner", manege = "monter", montgol = "s'envoler" }
  local BOX = { marelle = { 0, 0, 615, 420 }, toboggan = { 736, 74.5, 577.6, 559.8 }, balanc = { 1396, 80.7, 495.3, 552.8 }, trampo = { 153.7, 710.4, 462, 332.3 }, chevalr = { 837, 666.1, 326.9, 380.4 }, tourn = { 1427.8, 708.1, 416.9, 340.1 } }
  local K = .37                     -- taille de Myah dans ces images
  local function taille(o) local d = OBJ[o.k]; local im = img(d.v and d.v[1] or d.im or d.image); if not im then return 1, d.h end return d.h * im:getWidth() / im:getHeight(), d.h end
  local function pt(o, p)           -- un point de l'image (0 a 1), dans le monde
    local d = OBJ[o.k]; local w, h = taille(o); return o.x + (p[1] - (d.cx and d.cx[1] or .5)) * w * (o.f and -1 or 1), o.y - (1 - p[2]) * h
  end
  local function jpt(o, x, y) local b = BOX[OBJ[o.k].jp]; return pt(o, { (x - b[1]) / b[3], (y - b[2]) / b[4] }) end
  local function decoupe(P, f, dehors)   -- P : contour dans le monde ; dehors : dessine tout sauf l'interieur
    local L = {}; for _, q in ipairs(P) do L[#L + 1] = q[1]; L[#L + 1] = q[2] end
    local ok, tri = pcall(love.math.triangulate, L); if not ok then return f() end
    G.stencil(function() for _, t in ipairs(tri) do G.polygon("fill", t) end end, "replace", 1)
    G.setStencilTest(dehors and "equal" or "greater", 0); f(); G.setStencilTest()
  end
  local function peint(o, p) local im = img(p); if not im then return end   -- l'objet, avec une autre de ses images
    local d = OBJ[o.k]; local s = d.h / im:getHeight(); C.draw(img, p, nil, o.c, o.x, o.y, 0, o.f and -s or s, s, im:getWidth() * (d.cx and d.cx[1] or .5), im:getHeight()) end
  local function repeint(o, L)      -- le devant de l'objet repasse devant Myah
    local P = {}; for i, q in ipairs(L) do local x, y = jpt(o, q[1], q[2]); P[i] = { x, y } end
    decoupe(P, function() peint(o, OBJ[o.k].jp == "balanc" and OBJ[o.k].v[2] or OBJ[o.k].v[1]) end)
  end
  local function perso(k, i, x, y, ax, ay, f, r, z)   -- ax, ay : le point de l'image (taille du web) pose en x, y
    local im = img("assets/ile/p2/" .. k .. i .. ".png"); if im then z = z or K; G.draw(im, x, y, f and -(r or 0) or r or 0, f and -z or z, z, ax / 2, ay / 2) end
  end
  local function ombre(x, y, w, al) local r, g, b, q = G.getColor(); G.setColor(.14, .1, .08, al); G.ellipse("fill", x, y, w, w * .36); G.setColor(r, g, b, q) end

  ---------------------------------------------------------------- ce qu'on peut faire ici
  function J.pres(r)
    local b, m; for _, o in ipairs(S.o) do local d = OBJ[o.k]; if d.ac and d.ac ~= "surf" then
      local w, h = taille(o); local e = math.max(16, w * .46); local cy = d.sol and o.y - h / 2 or o.y - e * .36
      local q = math.sqrt((S.x - o.x) ^ 2 + ((S.y - cy) * 1.2) ^ 2) - e; if q < (r or 26) and (not m or q < m) then b, m = o, q end end end
    return b
  end
  function J.mot(o)
    local d = OBJ[o.k]; local c = d.ac
    if c == "sit" then return d.jp and MOTS[d.jp] or COUCHE[o.k] and "s'allonger" or "s'asseoir" end
    if c == "feu" then return o.on and "éteindre" or "allumer" elseif c == "lampe" then return o.off and "allumer" or "éteindre" end
    if o.k == "d_barbec" then return "faire griller" end
    return ({ miam = "goûter", mot = "regarder", cine = "voir un film", scene = "faire un spectacle", carillon = "faire sonner", piano = "jouer", panneau = "lire", lettre = "ouvrir", tente = "entrer" })[c]
  end
  function J.cible() local o = J.pres(); return o and J.mot(o) end
  local LETTRES = { "Coucou Myah ! Ton île est la plus jolie que je connaisse.", "J'ai vu un poisson-papillon ce matin. J'ai pensé à toi !", "Merci d'être une si bonne amie. Je te fais un gros câlin.", "Ce soir, on regarde les étoiles ensemble ?", "Tes fleurs sentent bon jusque chez moi !", "Un petit mot pour te dire : tu es formidable.", "Il paraît qu'un coffre se cache sous la mer. Tu l'as trouvé ?", "Bonne journée, Myah ! N'oublie pas de rire." }
  local nm = 0
  function J.appui()                -- vrai s'il y a quelque chose a faire ici
    local o = J.pres(); if not o then return false end
    local d, c = OBJ[o.k], OBJ[o.k].ac
    if c == "sit" then T.gens().libere(o); a = { o = o, t = 0, n = 0 }; T.me.marche = false
    elseif c == "feu" then o.on = not o.on or nil; T.dire(o.on and "Le feu crépite. Qu'on est bien !" or "Le feu est éteint."); T.sauver()
    elseif c == "lampe" then o.off = not o.off or nil; T.dire(o.off and "La lumière est éteinte." or T.nuit() > .05 and "Que c'est joli, tout illuminé !" or "La lumière s'allumera ce soir."); T.sauver()
    elseif o.k == "d_barbec" then T.fete().activite("bbq", o)
    elseif c == "cine" then
      local e, m; for _, q in ipairs(S.o) do if q.k == "d_ecran" then local l = (q.x - o.x) ^ 2 + (q.y - o.y) ^ 2; if not m or l < m then e, m = q, l end end end
      if e then T.fete().activite("cine", e) else T.dire("Il manque un écran de cinéma !") end
    elseif c == "tente" then T.fete().entre(o)
    elseif c == "miam" then fx = { o = o, t = 0, q = "coeur" }; T.dire(type(d.mi) == "table" and d.mi[1] or d.mi or "Miam !")
    elseif c == "mot" then local L = d.mn and T.nuit() > .3 and d.mn or d.mi; nm = nm % #L + 1; T.dire(L[nm])
    elseif c == "scene" then fx = { o = o, t = 0, q = "fete" }; T.dire("Bravo, Myah ! Quel beau spectacle !")
    elseif c == "carillon" then fx = { o = o, t = 0, q = "note" }; T.dire("Ding, dilin, ding…")
    elseif c == "piano" then fx = { o = o, t = 0, q = "note" }; T.dire("Quelle jolie mélodie !")
    elseif c == "panneau" then T.dire("Bienvenue sur l'île de Myah !")
    elseif c == "lettre" then
      if S.let == S.jour then T.dire("Pas d'autre lettre. Reviens demain !")
      else local L, R = {}, love.math.random; for k in pairs(T.HAB) do L[#L + 1] = k end; table.sort(L); S.let = S.jour; local k = L[R(#L)]
        T.parler("Une lettre de " .. T.HAB[k].n, { LETTRES[R(#LETTRES)] }, k, function() S.coq = S.coq + 1; T.dire("+ [coq]1"); T.sauver() end) end
    end
    return true
  end

  ---------------------------------------------------------------- Myah joue
  function J.actif() return a end
  local function haut() local e = function(u) u = borne(u, 0, 1); return u * u * (3 - 2 * u) end; return 85 * e((a.t - .6) / 4) * (a.fin and 1 - e((a.t - a.fin) / 2) or 1) end
  function J.centre() if a and OBJ[a.o.k].jp == "montgol" then return a.o.x, a.o.y - haut() - 40 * math.min(1, a.t) end end   -- la vue monte avec la montgolfiere
  function J.leve()
    if not a or a.t < .4 then return end
    if OBJ[a.o.k].jp == "montgol" and haut() > 3 then a.fin = a.fin or a.t else a = nil; T.me.dir = "down" end
  end
  function J.aide() if a then local d = OBJ[a.o.k]; return a.fin and "On redescend…" or "A : " .. (d.jp == "montgol" and "redescendre" or d.jp and "arrêter" or "se lever") end end
  function J.maj(dt, x, y)
    if fx then fx.t = fx.t + dt; if fx.t > 5 then fx = nil end end
    if a then
      a.t = a.t + dt; local la = false; for _, o in ipairs(S.o) do la = la or o == a.o end; if not la then a = nil; return end
      local jp = OBJ[a.o.k].jp
      if jp == "montgol" and a.fin and a.t - a.fin > 2 then a = nil; T.me.dir = "down"; return end
      if jp == "toboggan" and a.t > 3.85 then local u, v = jpt(a.o, 1285, 650); if T.libre(u, v + 4) then S.x, S.y = u, v + 4 end; a = nil; T.me.dir = "down"; return end
      if x ~= 0 or y ~= 0 then J.leve() end
    end
    J.film(dt)
  end
  local function angle() return sin(a.t * 2.5) * .5 * math.min(1, a.t / 2) end        -- la balancoire
  local function galop() return sin(a.t * 5) * .15 * math.min(1, a.t / .8) end        -- le cheval
  local function depart(L) local q = angle(); local k = L * sin(q) * .9; return -k, k * .5 - L * (1 - cos(q)) * .8 end
  local function berce() return OBJ[a.o.k].ba and sin(a.t * 1.9) * .055 * math.min(1, a.t / 1.5) * (a.o.f and -1 or 1) or 0 end
  local MAR = { { 104, 81, 1 }, { 144, 102, 1 }, { 203, 140, 0 }, { 264, 179, 1 }, { 325, 218, 0 }, { 385, 256, 0 }, { 446, 295, 0 }, { 508, 334, 1 } }
  local GL = { { 985, 285 }, { 1040, 305 }, { 1085, 360 }, { 1125, 435 }, { 1165, 500 }, { 1205, 545 }, { 1250, 565 } }
  local PT = { { 141, 339 }, { 141, 339 }, { 141, 339 }, { 141, 340 }, { 140, 339 }, { 140, 331 }, { 139, 322 }, { 140, 320 }, { 139, 320 }, { 140, 324 }, { 140, 332 }, { 141, 340 } }
  local PM = { { 130, 306 }, { 118, 297 }, { 141, 303 }, { 141, 303 }, { 124, 287 }, { 120, 289 }, { 128, 308 }, { 144, 304 }, { 144, 302 } }

  -- le tourniquet qui tourne : plateau, quatre bancs et volant dessines en relief, avec Myah assise
  local RM = { { 51, 172 }, { 51, 171 }, { 51, 170 }, { 49, 168 }, { 50, 165 }, { 50, 161 }, { 51, 158 }, { 52, 154 }, { 52, 154 }, { 50, 159 }, { 47, 164 }, { 45, 169 }, { 43, 173 }, { 42, 175 }, { 42, 175 } }
  local function tourniquet(o)
    local w, h = taille(o); local u = h / BOX.tourn[4]; local ox, oy = jpt(o, 1636, 893)
    local A = (45 + math.max(0, a.t - .3) * (a.t < 2 and .5 + a.t * .25 or 1) * 75) * pi / 180
    local nr, ng, nb = G.getColor(); local c = o.c or {}
    local function co(i, d) if c[i] then return { C.rgb(c[i]) } end return d end
    local V, U, B, D = co(1, { .765, .627, .863 }), co(2, { .525, .8, .804 }), co(3, { .863, .682, .502 }), { .365, .251, .216 }
    local function col(q, k) k = k or 1; local r = {}; for i = 1, 3 do r[i] = k < 1 and q[i] * k or q[i] + (1 - q[i]) * (k - 1) end; G.setColor(r[1] * nr, r[2] * ng, r[3] * nb) end
    local function P(r, t, z) return r * cos(t), r * sin(t) * .5 - z end
    local function el(r, z, q, k, l) if q then col(q, k); G.ellipse("fill", 0, -z, r, r * .5) end; if l then col(D); G.setLineWidth(l); G.ellipse("line", 0, -z, r, r * .5) end end
    local function cyl(r, z0, z1, q, q2)
      col(q, .85); G.rectangle("fill", -r, -z1, 2 * r, z1 - z0); G.arc("fill", "open", 0, 0, 0, 0, 0, 3); G.ellipse("fill", 0, -z0, r, r * .5); col(q, 1.1); G.rectangle("fill", -r * .55, -z1, r * .5, z1 - z0 + r * .4)
      col(D); G.setLineWidth(3); G.line(-r, -z1, -r, -z0); G.line(r, -z1, r, -z0); local L = {}; for i = 0, 16 do local t = i / 16 * pi; L[#L + 1] = r * cos(t); L[#L + 1] = r * .5 * sin(t) - z0 end; G.line(L)
      el(r, z1, q2 or q, 1, 3)
    end
    local function pol(L, q, k, l) if #L < 6 then return end; col(q, k); local ok, tri = pcall(love.math.triangulate, L); if ok then for _, t in ipairs(tri) do G.polygon("fill", t) end end; if l ~= 0 then col(D); G.setLineWidth(l or 2.6); G.polygon("line", L) end end
    local function tube(L, e, q) for _, m in ipairs({ { e + 5, D, 1 }, { e, q, 1 }, { e * .3, q, 1.45 } }) do col(m[2], m[3]); G.setLineWidth(m[1]); G.line(L); G.circle("fill", L[1], L[2], m[1] / 2); G.circle("fill", L[#L - 1], L[#L], m[1] / 2) end end
    local function arc(L, r, t, e, z, n, inv) for i = 0, n do local x, y = P(r, t + (inv and -1 or 1) * e * (i / n * 2 - 1), z); L[#L + 1] = x; L[#L + 1] = y end return L end
    local function banc(k)
      local t = A + k * pi / 2; local q, devant = k % 2 == 1 and U or V, sin(t) > 0
      local function dos()
        local L = arc({}, 187, t, .32, 62, 8); for i = 0, 12 do local e = .32 - i / 12 * .64; local x, y = P(187, t + e, 88 + 20 * cos(e / .32 * 1.45)); L[#L + 1] = x; L[#L + 1] = y end
        pol(L, B, 1.28); local M = {}; local x, y = P(192, t - .5, 2); M[1], M[2] = x, y; for i = 0, 14 do local e = -.5 + i / 14; x, y = P(192, t + e, 118 - 16 * (math.abs(e) * 2) ^ 6); M[#M + 1] = x; M[#M + 1] = y end; x, y = P(192, t + .5, 2); M[#M + 1] = x; M[#M + 1] = y; tube(M, 9, B)
      end
      local function siege()
        for _, q2 in ipairs({ -.36, .36 }) do local x, y = P(125, t + q2, 2); local x2, y2 = P(125, t + q2, 44); tube({ x, y, x2, y2 }, 6, U) end
        local H = arc(arc({}, 118, t, .46, 50, 8), 178, t, .46, 50, 8, true); local B2 = {}; for i = 1, #H, 2 do B2[i], B2[i + 1] = H[i], H[i + 1] + 9 end; pol(B2, q, .72); pol(H, q, 1.06)
      end
      if devant then siege(); dos() else dos(); siege() end
    end
    local function centre()
      cyl(42, 0, 10, U); cyl(27, 10, 24, U); cyl(13, 24, 96, V)
      for i = 0, 4 do local x, y = P(72, A + i * 2 * pi / 5, 100); tube({ 0, -100, x, y }, 6, U) end
      local L = {}; for i = 0, 40 do local x, y = P(76, i / 40 * 2 * pi, 100); L[#L + 1] = x; L[#L + 1] = y end; tube(L, 9, U); el(15, 104, V, 1.1, 2.6)
    end
    local function elle()   -- de face au fond, de cote, puis de dos devant
      local co2, s = cos(A), sin(A); local an = math.asin(s) * 180 / pi; local z, sx = 2 * .2124 * .9 / u * 1.02, co2 < 0 and -1 or 1
      local function rd(v) return math.floor(v + .5) end
      local i = s < .15 and borne(rd((an + 90) / 98 * 7), 0, 7) or s < .86 and 8 + borne(rd((an - 9) / 50 * 6), 0, 6) or math.abs(co2) > .27 and 16 or 17
      local mi = i < 8 and 116 + i * 2 or i < 15 and 131 or i < 17 and 125 or 120; local im = img("assets/ile/p2/r" .. i .. ".png"); if not im then return end; G.setColor(nr, ng, nb)
      if i > 14 then local x, y = P(122, A, 0); G.draw(im, x, y, 0, sx * z, z, mi / 2, 149)
      else local hx, hy = RM[i + 1][1], RM[i + 1][2]; local bx = P(148, A, 0); local x = borne(bx - sx * (mi - hx) * z / 2, -75, 75); local y = math.sqrt(77 * 77 - x * x) * .5 * (s < 0 and -1 or 1) * math.min(1, math.abs(s) * 3); G.draw(im, x, y - 100, 0, sx * z, z, hx / 2, hy / 2) end
    end
    G.push(); G.translate(ox, oy); G.scale(o.f and -u or u, u)
    cyl(142, -76, -44, B); cyl(204, -22, 0, U, B); el(190, 0, B, 1.1); col(B, .8); G.setLineWidth(2); for _, r in ipairs({ 188, 128, 72 }) do G.ellipse("line", 0, 0, r, r * .5) end
    for i = 0, 11 do local x, y = P(44, A + i * pi / 6, 0); local x2, y2 = P(188, A + i * pi / 6, 0); G.line(x, y, x2, y2) end
    local L = { { 0, centre }, { sin(A) * .5 + (sin(A) < 0 and -.001 or .001), elle } }; for k = 0, 3 do L[#L + 1] = { sin(A + k * pi / 2), function() banc(k) end } end
    table.sort(L, function(p, q) return p[1] < q[1] end); for _, q in ipairs(L) do q[2]() end
    G.pop(); G.setLineWidth(1); G.setColor(nr, ng, nb)
  end

  function J.objet(o)   -- vrai si l'objet est dessine ici, parce que Myah joue avec
    if not a or a.o ~= o then return false end
    local d = OBJ[o.k]; local jp = d.jp; local w, h = taille(o); local f = o.f and -1 or 1
    if jp == "tourn" then return true end
    if jp == "manege" or jp == "montgol" then
      local M = jp == "manege"; local i; if M then i = math.floor((1 - cos(a.t * pi / 5)) / 2 * 15 + .5) + 1 else i = math.floor(a.t * 7) % 30; i = (i < 16 and i or 30 - i) + 1 end
      local p = d.v[i + 1]; local im, ov = img(p), img("assets/ile/d/" .. jp .. i .. "_ov.png"); if not im then return false end
      local s = h * (M and 1 or 1.094) / im:getHeight(); local x, y = o.x, o.y; if not M then local z = haut(); ombre(o.x, o.y - 6, 17 - z * .06, .22); x, y = x + sin(a.t * .7) * z * .09, y - z end
      C.draw(img, p, nil, o.c, x, y, 0, s * f, s, im:getWidth() / 2, im:getHeight())
      if ov then local r, g, b, al = G.getColor(); G.setColor(r * .79, g * .706, b * .91, al); G.draw(ov, x, y, 0, s * f, s, ov:getWidth() / 2, ov:getHeight()); G.setColor(r, g, b, al) end
      return true
    end
    if jp == "balanc" then   -- le cadre reste, le siege part
      peint(o, d.v[2]); local b = BOX.balanc; local k = h / b[4]; local L = 195 * k; local X, Y = depart(L); X = X * f
      local x1, y1 = jpt(o, 1592, 212); local m = .44 * f; G.push(); G.translate(x1, y1)
      G.applyTransform(love.math.newTransform():setMatrix("row", 1 - m * X / L, X / L, 0, 0, -m * Y / L, 1 + Y / L, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1)); G.translate(-x1, -y1); peint(o, d.v[3]); G.pop(); return true
    end
    if jp == "chevalr" then
      local q = galop(); local i = ({ 0, 1, 2, 3, 2, 1 })[math.floor(a.t * 4) % 6 + 1]; local x, y = jpt(o, 1040, 802); local dx = -sin(q) * h * .75 * .6 ^ 1.25 * f
      perso("i", i, x + dx, y, ({ 133, 134, 128, 122 })[i + 1], 214, not o.f, -q * .9)
      G.push(); G.translate(o.x, o.y); G.shear(sin(q) * .7 * f, 0); G.translate(-o.x, -o.y); peint(o, d.v[1]); G.pop(); return true
    end
    if d.ba and not jp then
      local P = {}; for i, q in ipairs(d.ba[1]) do local x, y = pt(o, q); P[i] = { x, y } end; local x, y = pt(o, d.ba[2])
      decoupe(P, function() peint(o, d.v[1]) end, true); G.push(); G.translate(x, y); G.rotate(berce()); G.translate(-x, -y); decoupe(P, function() peint(o, d.v[1]) end); G.pop(); return true
    end
    return false
  end
  function J.profondeur() local o = a.o; if OBJ[o.k].sol then return o.y end return o.y + .01 end
  function J.myah()   -- Myah, juste apres son objet
    local o, t = a.o, a.t; local d = OBJ[o.k]; local jp, f = d.jp, o.f; local w, h = taille(o)
    if jp == "manege" or jp == "montgol" then return end
    if jp == "tourn" then return tourniquet(o) end
    if jp == "trampo" then
      local q = t % 1.15 / 1.15; local g = .3; local air = q > g; local v = (q - g) / (1 - g); local n = math.min(1, .45 + t * .2)
      local i = air and math.min(10, 4 + math.floor(v * 7)) or ({ 11, 3, 3, 4 })[math.min(4, math.floor(q / g * 4) + 1)]
      local x, y = jpt(o, 385, 855); ombre(x, y, 13 - (air and sin(v * pi) * 4 or 0), .28 - (air and sin(v * pi) * .14 or 0))
      return perso("t", i, x, y + 1 - (air and sin(v * pi) * 50 * n or -sin(q / g * pi) * 3), PT[i + 1][1], PT[i + 1][2], f)
    end
    if jp == "marelle" then
      local D, N = .52, #MAR; local HH = (N - 1) * D + .9; local n = math.floor(t / HH); local T2 = n * (HH - .9) + math.max(.2 * D, t - n * HH - .9)
      local c = math.floor(T2 / D); local v = T2 / D - c; local function ca(z) z = (z + N - 1) % (2 * N - 2); return z < N and z or 2 * N - 2 - z end
      local i, j = ca(c), ca(c + 1); local A, B = MAR[i + 1], MAR[j + 1]; local e = borne((v - .28) / .72, 0, 1); local x1, y1 = jpt(o, A[1], A[2]); local x2, y2 = jpt(o, B[1], B[2])
      local air = e > 0; local m = air and (e > .85 and (B[3] == 1 and 6 or 3) or B[3] == 1 and 1 or e < .5 and 5 or 4) or A[3] == 1 and (v < .16 and 6 or 0) or v < .16 and 3 or 2
      local x, y, z = x1 + (x2 - x1) * e, y1 + (y2 - y1) * e, sin(e * pi) * 14; ombre(x, y, 10 - z * .2, .24)
      if j < i then return T.planche("walk", "up" .. (air and 3 or A[3] == 1 and 1 or 5), x, y - z + 1) end
      return perso("m", m, x, y - z + 1, PM[m + 1][1], PM[m + 1][2], false)
    end
    if jp == "balanc" then
      local X, Y = depart(195 * h / BOX.balanc[4]); local x, y = jpt(o, 1637, 432); local q = angle(); local i = borne(math.floor((1 - sin(q) / .5 / math.min(1, t / 2 + .01)) * 2.4 + .5), 0, 5)
      perso("b", i, x + X * (f and -1 or 1), y + Y, 135, 226, not f, -q * .35); return repeint(o, { { 1735, 180 }, { 1800, 180 }, { 1900, 640 }, { 1650, 640 } })
    end
    if jp == "chevalr" then
      local q = galop(); local i = ({ 0, 1, 2, 3, 2, 1 })[math.floor(t * 4) % 6 + 1]; local x, y = jpt(o, 1040, 802)
      return perso("h", i, x - sin(q) * h * .75 * .6 ^ 1.25 * (f and -1 or 1), y, ({ 133, 134, 128, 122 })[i + 1], 214, not f, q * .9)
    end
    if jp == "toboggan" then
      if t < 1.9 then
        local v = t / 1.9; local m, e = borne(v / .85, 0, 1), borne((v - .85) / .15, 0, 1); local x1, y1 = jpt(o, 812 + 88 * m, 540 - 235 * m); local x2, y2 = jpt(o, 965, 275)
        T.planche("stair", (f and "left" or "right") .. math.floor(t * 9) % 8 + 1, x1 + (x2 - x1) * e, y1 + (y2 - y1) * e)
        return repeint(o, { { 822, 575 }, { 838, 480 }, { 905, 262 }, { 925, 250 }, { 925, 175 }, { 960, 175 }, { 960, 330 }, { 965, 540 }, { 915, 540 }, { 918, 345 }, { 868, 570 } })
      end
      local v = borne((t - 2.35) / 1.25, 0, 1); local g = v * v * (3 - 2 * v) * .35 + v * v * .65; local q = g * (#GL - 1); local i = math.min(#GL - 2, math.floor(q)); local e = q - i; local A, B = GL[i + 1], GL[i + 2]
      local x, y = jpt(o, A[1] + (B[1] - A[1]) * e, A[2] + (B[2] - A[2]) * e); perso("g", math.floor(t * 7) % 8, x, y, 118, 206, f, v > .05 and v < .8 and .28 or 0)
      return repeint(o, { { 945, 330 }, { 975, 325 }, { 1010, 345 }, { 1090, 465 }, { 1160, 540 }, { 1222, 562 }, { 1222, 640 }, { 1150, 640 }, { 1020, 480 } })
    end
    -- assise ou allongee
    local cc = COUCHE[o.k] or { 0, 0 }; local x, y = pt(o, { d.st[1] + cc[1], d.st[2] + cc[2] }); local r = berce(); if d.ba then local cx, cy = pt(o, d.ba[2]); local X, Y = x - cx, y - cy; x, y = cx + X * cos(r) - Y * sin(r), cy + X * sin(r) + Y * cos(r) end
    y = y - 5 * (1 - math.min(1, t / .3)); local g = (d.st[4] == 1) ~= (o.f and true or false)
    if COUCHE[o.k] then
      local im = img("assets/ile/hab/dodo_myah.png"); if not im then return end
      local z = 72 / im:getWidth(); local dr = o.k == "d_hamac" and .05 or -.12; if g then dr = -dr end
      G.draw(im, x, y, r + dr, g and -z or z, z * (1 + .012 * sin(t * 1.6)), im:getWidth() * .49, im:getHeight() * .55)
      if d.avs then for _, P in ipairs(d.avs) do local L = {}; for i, q in ipairs(P) do local u, v = pt(o, q); L[i] = { u, v } end; decoupe(L, function() if not J.objet(o) then peint(o, d.v[1]) end end) end end
      return
    end
    local im = img("assets/ile/p2/r0.png"); if im then G.draw(im, x, y, r, g and K or -K, K * (1 + .006 * sin(t * 2)), 63, 108) end
  end

  ---------------------------------------------------------------- le petit dessin anime du cygne
  local CV, tf, FW, FH = nil, 0, 324, 246
  for _, o in ipairs(S.o) do if OBJ[o.k] and OBJ[o.k].q then o.on = nil end end   -- le film ne tourne pas tout seul au demarrage
  function J.debutFilm() tf = 0 end
  function J.film(dt)
    local o; for _, q in ipairs(S.o) do if q.k == "d_ecran" and q.on then o = q end end; if not o then return end
    tf = tf + dt; if not T.visible(o.x, o.y) then return end
    CV = CV or G.newCanvas(FW, FH); local U = tf % 27; local W, H = FW, FH
    local function ciel(c, d) for i = 0, 23 do local u = i / 23; G.setColor(c[1] + (d[1] - c[1]) * u, c[2] + (d[2] - c[2]) * u, c[3] + (d[3] - c[3]) * u); G.rectangle("fill", 0, i * H / 24, W, H / 24 + 1) end end
    local function im(p, x, y, w, r, s) local m = img("assets/spr/" .. p .. ".png"); if m then local z = w / m:getWidth(); G.setColor(1, 1, 1); G.draw(m, x, y, r or 0, z * (s or 1), z, m:getWidth() / 2, m:getHeight() / 2) end end
    G.push("all"); G.origin(); G.setCanvas(CV); G.clear(1, 1, 1); G.setShader(); G.setScissor()
    if U < 3 then
      G.setColor(.94, .89, .78); G.rectangle("fill", 0, 0, W, H); G.setColor(.47, .33, .2, .22); G.arc("fill", W / 2, H / 2, 200, -pi / 2, -pi / 2 + U % 1 * 2 * pi); G.setColor(.54, .42, .28); G.setLineWidth(3); G.line(0, H / 2, W, H / 2); G.line(W / 2, 0, W / 2, H); G.setLineWidth(5); G.circle("line", W / 2, H / 2, 72)
      G.setColor(.35, .24, .15); G.setFont(T.F.m); local s = tostring(3 - math.floor(U)); G.print(s, W / 2, H / 2, 0, 3.4, 3.4, T.F.m:getWidth(s) / 2, T.F.m:getHeight() / 2)
    elseif U < 12 then
      local u = (U - 3) / 9; ciel({ .43, .73, .93 }, { .98, .89, .75 }); G.setColor(1, .91, .63); G.circle("fill", 258, 54, 24)
      for i = 0, 3 do local x, y, s = (i * 120 - U * (16 + i * 5)) % 440 - 50, 46 + i * 34, .8 + i % 2 * .4; G.setColor(1, 1, 1, .9); for _, q in ipairs({ { -22, 4, 14 }, { 0, -4, 20 }, { 22, 4, 15 }, { 0, 8, 16 } }) do G.circle("fill", x + q[1] * s, y + q[2] * s, q[3] * s) end end
      G.setColor(.37, .68, .55); for x = 0, W, 6 do local y = 214 + sin((x + U * 40) / 38) * 12; G.rectangle("fill", x, y, 6, H - y) end
      im("swfly" .. ({ 0, 1, 2, 3, 4, 3, 2, 1 })[math.floor(U * 9) % 8 + 1], -70 + u * 460, 122 + sin(U * 1.7) * 20, 120, sin(U * 1.7 + 1) * .1, T.volGauche and -1 or 1)
    elseif U < 23 then
      local q = U - 12; ciel({ .97, .66, .63 }, { 1, .89, .69 }); G.setColor(1, .95, .77); G.circle("fill", 80, 112, 30); G.setColor(.49, .6, .42); G.ellipse("fill", 70, 146, 130, 26); G.ellipse("fill", 280, 146, 110, 34); G.setColor(.37, .72, .77); G.rectangle("fill", 0, 142, W, H)
      G.setColor(1, 1, 1, .5); G.setLineWidth(2); for i = 0, 6 do local x = (i * 67 + U * 9) % 360 - 20; G.line(x, 156 + i * 13, x + 26, 156 + i * 13) end
      im("swsit" .. math.floor(U * 5) % 5, 264 - math.min(1, q / 6) * 112, 150 + sin(U * 1.5) * 2, 120)
      if q > 5 then for i = 0, 3 do local v = ((q - 5) * .4 + i * .25) % 1; J.coeur(118 + sin(v * 7 + i * 2) * 14 + i * 9, 92 - v * 62, 6 + i % 2 * 2, sin(v * pi)) end end
    else
      ciel({ .29, .16, .48 }, { .54, .39, .77 }); for i = 0, 25 do G.setColor(1, .95, .78, .4 + .6 * math.abs(sin(U * 2 + i))); G.circle("fill", i * 71 % W, i * 47 % H, 1.6) end
      G.setColor(1, .91, .72); G.setFont(T.F.m); G.print("Fin", W / 2, H / 2, 0, 3, 3, T.F.m:getWidth("Fin") / 2, T.F.m:getHeight() / 2)
    end
    G.pop()
  end
  function J.coeur(x, y, s, al) G.setColor(.95, .47, .62, al); G.circle("fill", x - s * .5, y - s * .3, s * .58); G.circle("fill", x + s * .5, y - s * .3, s * .58); G.polygon("fill", x - s * 1.02, y - s * .08, x + s * 1.02, y - s * .08, x, y + s) end

  ---------------------------------------------------------------- ce qui bouge par-dessus un objet
  local FL = {}
  local function flamme(x, y, w, t, al)   -- en tranches qui ondulent, de plus en plus vers la pointe
    local im = img("assets/ile/d/flamme.png"); if not im then return end
    local n, W, H = 16, im:getDimensions(); local h = w * H / W * (1 + .07 * sin(t * 1.3)); G.setColor(1, 1, 1, al or 1)
    for i = 0, n - 1 do FL[i] = FL[i] or G.newQuad(0, H * (n - 1 - i) / n, W, H / n, W, H); local u = i / n; local b = w * (1 + .04 * sin(t * 1.7 + u * 6)); G.draw(im, FL[i], x - b / 2 + sin(t - u * 4.5) * w * .075 * u, y - h * (u + 1 / n), 0, b / W, h / H * 1.06) end
  end
  function J.effets(o)
    local d = OBJ[o.k]; local film = d.q and o.on and CV; if not (film or d.feu and o.on or d.fum or d.tor or fx and fx.o == o) then return end
    local r, g, b, al = G.getColor(); local w, h = taille(o)
    if film then
      local ax, ay = pt(o, d.q[1]); local bx, by = pt(o, d.q[2]); local cx, cy = pt(o, d.q[3]); local vx, vy = cx - ax, cy - ay; if o.f then ax, ay, bx, by = bx, by, ax, ay end
      G.push(); G.applyTransform(love.math.newTransform():setMatrix("row", (bx - ax) / FW, vx / FH, 0, ax, (by - ay) / FW, vy / FH, 0, ay, 0, 0, 1, 0, 0, 0, 0, 1)); G.setColor(1, 1, 1); G.draw(CV, 5, 5, 0, (FW - 10) / FW, (FH - 10) / FH); G.pop()
    end
    if d.feu and o.on then
      local y = o.y - h * (d.dq and .44 or .4); flamme(o.x, y, w * (d.dq and .3 or .36), temps() * 5 + o.x)
      for i = 0, 5 do local u = (temps() * .45 + i / 6) % 1; G.setColor(1, .6 + i * .045, .24, 1 - u); G.circle("fill", o.x + sin(i * 9 + u * 6) * w * .13, y - w * .16 - u * w * .5, 1.2 * (1 - u * .5)) end
    end
    if d.tor and not o.off and T.nuit() > .05 then local x, y = pt(o, d.tor); flamme(x, y, w * .5, temps() * 6 + o.x, math.min(1, T.nuit() * 2.5)) end
    if d.fum then for i = 0, 3 do local u = (temps() * .22 + i / 4) % 1; G.setColor(.94, .93, .92, .34 * sin(u * pi)); G.circle("fill", o.x + w * .1 * (o.f and -1 or 1) + sin(u * 5 + i) * 4, o.y - h - 1 - u * 30, 3 + u * 7) end end
    if fx and fx.o == o then
      local t = fx.t
      if fx.q == "coeur" then for i = 0, 4 do local u = borne(t / 1.4 - i * .06, 0, 1); if u < 1 then J.coeur(o.x + (i - 2) * 9, o.y - h * .55 - u * 34, 4, 1 - u) end end
      elseif fx.q == "note" then for i = 0, 5 do local u = borne(t / 1.6 - i * .22, 0, 1); if u > 0 and u < 1 then local x, y = o.x + (i - 2.5) * 10 + sin(u * 5 + i) * 4, o.y - h * .7 - u * 40; G.setColor(.48, .31, .75, sin(u * pi)); G.ellipse("fill", x, y, 3.4, 2.6); G.setLineWidth(1.4); G.line(x + 3, y, x + 3, y - 11, x + 8, y - 8) end end
      else local CO = { { 1, .44, .65 }, { 1, .85, .3 }, { .44, .82, .44 }, { .44, .77, 1 }, { .72, .55, 1 } }; for i = 0, 39 do local u = (t * .42 + i * .137) % 1; local c = CO[i % 5 + 1]; G.setColor(c[1], c[2], c[3], math.min(1, 5 - t) * (1 - u * .6)); G.push(); G.translate(o.x + (i * .618 % 1 - .5) * w * .8 + sin(t * 3 + i) * 4, o.y - h * .95 + u * h * .75); G.rotate(t * 4 + i); G.rectangle("fill", -1.6, -1, 3.2, 2); G.pop() end end
    end
    G.setColor(r, g, b, al)
  end
  local LU
  function J.lueurs()   -- la nuit : le feu, les lampes et l'ecran eclairent autour d'eux
    local n = T.nuit(); if n < .05 then return end
    if not LU then local D = love.image.newImageData(64, 64); D:mapPixel(function(x, y) local q = math.max(0, 1 - math.sqrt((x - 31.5) ^ 2 + (y - 31.5) ^ 2) / 32); return 1, 1, 1, q * q end); LU = G.newImage(D) end
    G.setBlendMode("add")
    local function un(x, y, r, c, al) G.setColor(c[1], c[2], c[3], al * n); G.draw(LU, x, y, 0, r / 32, r / 32, 32, 32) end
    for _, o in ipairs(S.o) do local d = OBJ[o.k]; if (d.lum or d.lums) and T.visible(o.x, o.y) and not o.off then
      if d.feu then if o.on then un(o.x, o.y - 10, 105 * (1 + .05 * sin(temps() * 9 + o.x)), { 1, .6, .25 }, .5) end
      elseif d.q then if o.on then un(o.x, o.y - d.h * .55, 95, { .8, .85, 1 }, .28) end
      elseif d.lums then for i, l in ipairs(d.lums) do local x, y = pt(o, l); un(x, y, (l[3] or 50) * (1 + .03 * sin(temps() * 2 + i)), { 1, .7, .33 }, .45); un(x, y, 11, { 1, .89, .6 }, .6) end
      else local x, y = pt(o, d.lum); un(x, y, d.ac == "tente" and 80 or 66, { 1, .72, .36 }, .42) end
    end end
    G.setBlendMode("alpha"); G.setColor(1, 1, 1)
  end
  return J
end
