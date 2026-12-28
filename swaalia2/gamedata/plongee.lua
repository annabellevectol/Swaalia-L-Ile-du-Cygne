-- La plongee, en mer seulement. Repere du fond : 640 x 360. Quatre fonds se suivent en rond (un sur deux est retourne) : la mer n'a pas de bord.
-- S.tr = { j, g } coquillages pris aujourd'hui   S.palo = { j, p } palourdes ouvertes   S.fdb, S.fdk : le tirage du coffre   S.rare = tresors deja trouves
return function(T)
  local G, S, img, OBJ, CARTE = love.graphics, T.S, T.img, T.OBJ, T.CARTE
  local W, H, Z = 640, 360, 2.13
  local CO, PA, PT = { 345, 326 }, { { 258, 346 }, { 112, 350 }, { 287, 296 }, { 376, 351 }, { 577, 352 } }, { 0, 1, 2, 3, 0 }
  local TR = CARTE.fond_marin_tresors
  local d, ri                     -- la plongee en cours ; le rideau de bulles { t, a = 1 descendre, 0 remonter }
  local P = {}
  local temps = T.temps
  local function borne(v, a, b) return math.max(a, math.min(b, v)) end
  local FI = {}; for i, q in ipairs({ { "lune", 22, 115, 94, 85, 4, .085, 0 }, { "papillon", 14, 235, 99, 85, 4, .085, .22 }, { "clown", 12, 345, 88, 85, 4, .085, .44 }, { "zancle", 16, 480, 96, 85, 4, .085, .66 }, { "clown", 11, 95, 136, 75, 4, .125, 1.3 }, { "zancle", 17, 190, 129, 75, 4, .125, 1.52 }, { "chirurgien", 15, 300, 137, 75, 4, .125, 1.74 }, { "papillon", 15, 405, 128, 75, 4, .125, 1.96 }, { "chirurgien", 14, 525, 135, 75, 4, .125, 2.18 }, { "papillon", 13, 125, 170, 85, 4, .1, 2.6 }, { "chirurgien", 16, 235, 165, 85, 4, .1, 2.82 }, { "clown", 12, 335, 172, 85, 4, .1, 3.04 }, { "lune", 19, 455, 167, 85, 4, .1, 3.26 }, { "clown", 11, 550, 171, 85, 4, .1, 3.48 }, { "chirurgien", 15, 205, 268, 65, 4, .14, 4 }, { "papillon", 14, 295, 274, 65, 4, .14, 4.22 }, { "clown", 12, 375, 265, 65, 4, .14, 4.44 }, { "zancle", 15, 470, 272, 65, 4, .14, 4.66 }, { "clown", 12, 70, 236, 26, 5, .3, .5 }, { "papillon", 12, 585, 222, 24, 5, .2, 5 }, { "tortue", 42, 330, 50, 250, 6, .06, 3.6 }, { "raie", 66, 320, 222, 150, 6, .06, 5.2 } }) do
    FI[i] = { n = q[1], w = q[2], x = q[3], y = q[4], rx = q[5], ry = q[6], v = q[7], ph = q[8], ex = 0, ey = 0, ax = 0, ay = 0 } end
  local HIP = { { 160, 290, 9, 0, 1 }, { 182, 298, 7.5, 1.6, 1 }, { 500, 286, 8.5, 3, -1 } }
  local function fond(n) return n % 4 end
  local function decale(x, t) return t * W + ((d.n + t) % 2 == 1 and W - x or x) end
  local function ici(x, m)   -- ou se trouve, vu d'ici, une chose du fond m
    local b; for _, t in ipairs({ 0, -1, 1 }) do if fond(d.n + t) == m then local X = decale(x, t); if not b or math.abs(X - d.x) < math.abs(b - d.x) then b = X end end end
    return b or 1e5
  end
  local function tour()   -- Myah passe d'un fond a l'autre sans rien voir
    if d.x >= 0 and d.x < W then return end
    local k = math.floor(d.x / W); local D = -k * W; d.n, d.x, d.cx = d.n + k, d.x + D, d.cx + D
    if d.va then d.va.x, d.va.tx = d.va.x + D, d.va.tx + D end
  end
  local function jour(k, c) if not S[k] or S[k].j ~= S.jour then S[k] = { j = S.jour, [c] = {} } end return S[k][c] end
  local function coquillages()   -- trois par jour ; le dernier est parfois un grand tresor a poser sur l'ile
    local g, L = jour("tr", "g"), {}; for n, i in ipairs({ 0, 3, 6 }) do local k = (i + S.jour) % 9 + 1; if not g[k] then L[#L + 1] = { i = k, m = 1 + math.floor((k - 1) / 3), rare = n == 3 and P.rare() } end end
    return L
  end
  function P.rare()
    if S.jour % 2 ~= 0 then return end
    S.rare = S.rare or {}; for i = 0, #CARTE.rares - 1 do local k = CARTE.rares[(i + S.jour / 2) % #CARTE.rares + 1]; if not S.rare[k] then return k end end
  end
  local function tirage()   -- un coffre dans 3 plongees sur 10 ; s'il n'est pas ouvert, il attend la suivante
    if S.fdk then return true end
    if not S.fdb or #S.fdb == 0 then S.fdb = { 1, 1, 1, 0, 0, 0, 0, 0, 0, 0 }; for i = 10, 2, -1 do local j = love.math.random(i); S.fdb[i], S.fdb[j] = S.fdb[j], S.fdb[i] end end
    if table.remove(S.fdb) == 1 then S.fdk = true end; return S.fdk or false
  end
  function P.on() return d ~= nil end
  function P.occupe() return d ~= nil or ri ~= nil end
  function P.entre() if not ri and not d then ri = { t = 0, a = 1 } end end
  function P.sors() if d and not ri then ri = { t = 0, a = 0 } end end
  function P.etat() return d end
  local function va(x, y, c, fn) d.va = { t = 0, x = d.x, y = d.y, tx = x, ty = y, c = c, fn = fn, T = borne(math.sqrt((x - d.x) ^ 2 + (y - d.y) ^ 2) / 110, .25, 1.4) }; if math.abs(x - d.x) > 12 then d.c = x < d.x and -1 or 1 end end
  local function cibles(r)
    local L = {}
    local function met(x, y, f) local q = math.sqrt((x - d.x) ^ 2 + (y - d.y) ^ 2); if q < r then L[#L + 1] = { d = q, f = f } end end
    for _, q in ipairs(coquillages()) do local x, y = ici(TR[q.i][1], q.m), TR[q.i][2]; met(x, y, function() local c = d.x > x and -1 or 1; va(x - c * 16, y - 16, c, function() d.pk = { t = 0, q = q } end) end) end
    if d.cof and not d.co then local x = ici(CO[1], d.cm); met(x, CO[2] - 18, function() local c = d.x > x and -1 or 1; va(x - c * 41, CO[2] - 22, c, function() d.co = 0 end) end) end
    for n, q in ipairs(PA) do if not jour("palo", "p")[n] then local x = ici(q[1], PT[n]); met(x, q[2] - 5, function() local c = d.x > x and -1 or 1; va(x - c * 33, q[2] - 15, c, function() d.pa, d.pn = 0, n end) end) end end
    table.sort(L, function(a, b) return a.d < b.d end); return L
  end
  P.cibles = cibles
  local function occupe() return ri or d.va or d.pk or d.co and d.co < 1.8 or d.pa and d.pa < 1.8 end
  function P.appui(b)
    if not d or occupe() then return end
    if b == "b" then P.sors()
    elseif b == "a" then local q = cibles(90)[1]; if q then q.f() else T.dire(#coquillages() > 0 and "Cherche ce qui brille sur le sable !" or "Nage plus loin, ou remonte.") end end
  end
  local function pos(f) local a = temps() * f.v * 2 + f.ph; f.px, f.py = f.x - math.cos(a) * f.rx + f.ex, f.y + math.sin(a * 2 + f.ph) * f.ry + f.ey end
  local function ecart(dt)   -- les poissons s'evitent entre eux, et les petits s'ecartent de Myah
    for _, f in ipairs(FI) do pos(f); f.vx, f.vy = 0, 0 end
    local function pousse(f, i, x, y, r, k)
      local dx, dy = f.px - x, (f.py - y) * 1.5; if math.abs(dx) >= r or math.abs(dy) >= r then return end
      local m = math.max(.01, math.sqrt(dx * dx + dy * dy)); if m >= r then return end
      if math.abs(dy) < 3 then dy = i % 2 == 1 and 3 or -3 end; local q = (r - m) * k / m; f.vx, f.vy = f.vx + dx * q * .5, f.vy + dy * q
    end
    local mx = d.n % 2 == 1 and W - d.x or d.x
    for i, f in ipairs(FI) do
      for j, g in ipairs(FI) do if i ~= j and not (f.w > 40 and g.w < 30) then pousse(f, i, g.px, g.py, (f.w + g.w) * .74, g.w / (f.w + g.w) * 2) end end
      if f.w < 40 then for _, h in ipairs(HIP) do pousse(f, i, h[1], h[2], f.w * .6 + 16, 1.4) end; pousse(f, i, mx, d.y, 48, 1) end
      local u = math.min(1, dt * 5); f.ax, f.ay = f.ax + (f.vx * 4 - f.ax) * u, f.ay + (f.vy * 4 - f.ay) * u
      f.ex, f.ey = borne(f.ex + (f.ax - f.ex * .5) * dt, -70, 70), borne(f.ey + (f.ay - f.ey * .5) * dt, -60, 60)
    end
  end
  function P.pas(dt, x, y)
    if ri then
      ri.t = ri.t + dt
      if not ri.ok and ri.t > .55 then
        ri.ok = true
        if ri.a == 1 then d = { x = 320, y = 160, cx = 320, cy = 160, n = 0, c = 1, t = 0, inc = 0, fix = 0, ph = 0, ouv = { 0, 0, 0, 0, 0 }, fin = 360 + love.math.random() * 120, cm = love.math.random(3), cof = tirage() }; T.sauver(); T.dire(d.cof and "Un coffre au trésor est caché quelque part !" or "Cherche ce qui brille !")
        else d = nil; T.dire("Quelle belle plongée !") end
      end
      if ri.t > 1.15 then ri = nil end
    end
    if not d then return end
    if ri or T.arret() then x, y = 0, 0 end
    local bouge = x ~= 0 or y ~= 0; d.t = d.t + dt; d.ph = d.ph + dt * ((bouge or d.va) and 11 or 5); ecart(dt)
    if d.t > d.fin and not d.pau then d.pau = d.t; T.dire("J'ai bien nagé ! On remonte pour une pause.") end
    if d.pau and d.t > d.pau + 5 and not occupe() then return P.sors() end
    if d.co then local a = d.co; d.co = a + dt; if a < .7 and d.co >= .7 then S.fdk = nil; S.coq = S.coq + 20; S.perles = (S.perles or 0) + 10; T.dire("Quel trésor !  + [coq]20  + [perle]10"); T.sauver() end end
    if d.pa then local a = d.pa; d.pa = a + dt; if a < .8 and d.pa >= .8 then jour("palo", "p")[d.pn] = true; S.perles = (S.perles or 0) + 1; T.dire("Une vraie perle !  + [perle]1"); T.sauver() end end
    if d.pk then
      local k = d.pk; k.t = k.t + dt
      if k.t > .85 and not k.ok then
        k.ok = true; jour("tr", "g")[k.q.i] = true
        if k.q.rare then S.rare[k.q.rare] = true; S.sac[k.q.rare] = (S.sac[k.q.rare] or 0) + 1; T.dire(OBJ[k.q.rare].n .. " ! C'est pour ton île.") else S.coq = S.coq + 1; T.dire("+ [coq]1") end; T.sauver()
      end
      if k.t > 1.8 then d.pk = nil end
    elseif d.va then
      local v = d.va; v.t = v.t + dt; local u = math.min(1, v.t / v.T); local e = u * u * (3 - 2 * u); d.x, d.y, d.inc, d.fix = v.x + (v.tx - v.x) * e, v.y + (v.ty - v.y) * e, 0, 0
      if u >= 1 then d.c = v.c; d.va = nil; v.fn() end
    elseif not occupe() and bouge then
      d.x = d.x + x * 90 * dt; d.y = borne(d.y + y * 80 * dt, 20, H - 38); if math.abs(x) > .15 then d.c = x < 0 and -1 or 1 end; d.fix = 0
      if d.y < 28 and y < -.4 and d.t > 1 then P.sors() end
    else d.fix = d.fix + dt end
    d.inc = d.inc + ((bouge and not occupe() and y * .6 or 0) - d.inc) * math.min(1, dt * 6)
    tour(); d.cx, d.cy = d.cx + (d.x - d.cx) * math.min(1, dt * 6), d.cy + (d.y - d.cy) * math.min(1, dt * 6)
  end

  ---------------------------------------------------------------- dessin
  local quads = {}
  local function bulle(n, x, y, w, a, ph)   -- une vraie bulle : elle tremblote en montant
    if a <= .01 then return end
    local im = img("assets/ile/f/" .. n .. ".png"); if not im then return end
    local an = n == "ba"; local q = math.sin(temps() * 5 + ph) * (an and .03 or .07); local iw, ih = an and 65 or im:getWidth(), im:getHeight(); local s = w / iw
    G.setColor(1, 1, 1, math.min(1, a))
    if an then local i = math.floor(temps() * 9 + ph * 3) % 16; quads[i] = quads[i] or G.newQuad(i * 65, 0, 65, ih, im:getDimensions()); G.draw(im, quads[i], x, y, math.sin(temps() * 1.7 + ph) * .14, s * (1 + q), s * (1 - q), iw / 2, ih / 2)
    else G.draw(im, x, y, math.sin(temps() * 1.7 + ph) * .14, s * (1 + q), s * (1 - q), iw / 2, ih / 2) end
    G.setColor(1, 1, 1)
  end
  local function souffle(x, y, t, D, w) local u = t / D; if u <= 0 or u >= 1 then return end; local a = math.sin(math.min(1, u * 5) * math.pi / 2) * (1 - u * u); bulle("bn", x, y - u * 46, w * (.45 + u * .75), a, 1); bulle("bg", x + 5, y - u * 74, w * .42 * (.6 + u * .5), a * .95, 3) end
  local PQ = {}
  local function algue(n, x, y, w, am, ph)   -- une plante ancree au sol, qui ondule de plus en plus vers le haut
    local im = img("assets/ile/f/" .. n .. ".png"); if not im then return end
    local iw, ih, N = im:getWidth(), im:getHeight(), 20; local s = w / iw; local h = ih * s; PQ[n] = PQ[n] or {}
    for i = 0, N - 1 do PQ[n][i] = PQ[n][i] or G.newQuad(0, i * ih / N, iw, ih / N, iw, ih); local u = 1 - (i + .5) / N; G.draw(im, PQ[n][i], x - w / 2 + math.sin(temps() * 1.3 + ph + u * 2.4) * am * u * u, y - h + i * h / N, 0, s, s * 1.04) end
  end
  local function pose(n, x, y, w, sy) local im = img(n:find("/") and n or "assets/ile/f/" .. n .. ".png"); if im then local s = w / im:getWidth(); G.draw(im, x, y, 0, s, s * (sy or 1), im:getWidth() / 2, im:getHeight()) end end
  local function eclat(x, y, r, a) if a <= 0 or r <= 0 then return end; G.setColor(1, .98, .88, math.min(1, a)); local q = r * .22; G.polygon("fill", x - r, y, x, y - q, x + r, y, x, y + q); G.polygon("fill", x, y - r, x + q, y, x, y + r, x - q, y); G.setColor(1, 1, 1) end
  local function ombre(x, y, r) G.setColor(.27, .24, .2, .22); G.ellipse("fill", x, y, r, r * .16); G.setColor(1, 1, 1) end
  local function poisson(f)
    local t = borne(math.sin(temps() * f.v * 2 + f.ph) * 7, -1, 1); if math.abs(t) < .12 then t = t < 0 and -.12 or .12 end
    local an = f.n ~= "lune" and f.n ~= "tortue" and f.n ~= "raie"; T.nage("ile/p/" .. f.n, an and 15, f.px, f.py, f.w, t, f.w * (f.n == "raie" and .055 or .03), f.ph)
  end
  local function myah()
    local k, c = d.pk, d.c; local b = k and 0 or math.sin(temps() * 2) * 2; local jeu = k and "tr" or d.fix > 2.5 and "tf" or "td"
    local i = k and borne(math.floor(k.t / 1.8 * 15), 0, 14) or math.floor(d.ph) % 15
    if jeu == "tf" then i = math.floor(d.ph) % 15 end
    local im = img("assets/ile/n/" .. jeu .. i .. ".png"); if not im then return end
    local s = .36 * 1.08; G.setColor(.9, .97, 1); G.draw(im, d.x, d.y + b, jeu == "td" and d.inc * c or 0, jeu == "tf" and s or s * c, s, jeu == "td" and 92 or 100, jeu == "td" and 82 or 77); G.setColor(1, 1, 1)
    local hx, hy = d.x + (jeu == "td" and 29 or k and 8 or 0) * c, d.y + b - (jeu == "td" and 15 or 21)
    for j = 0, 6 do local u = (temps() * .42 + j * .143 + j % 3 * .05) % 1; bulle(j % 4 == 3 and "b1" or j % 2 == 1 and "b2" or "ba", hx + math.sin(j * 4 + temps() * 2.2) * (1.5 + u * 6), hy - u * 44, (4.2 + j % 3 * 2.2) * (.55 + u * .75), math.min(1, u * 8) * math.min(1, (1 - u) * 3), j * 2) end
    if k and k.ok then local u = math.min(1, (k.t - .85) / .7); local p = k.q.rare and OBJ[k.q.rare].v[1] or "assets/spr/shell1.png"; local m = img(p); if m then local h = (k.q.rare and 17 or 11) / m:getHeight(); G.draw(m, d.x + c * (15 - u * 3), d.y + 15 - u * 18, 0, h, h, m:getWidth() / 2, m:getHeight() / 2) end end
  end
  local COR, ANE, ROC = { [0] = 396, 300, 180, 480 }, { [0] = 238, 420, 500, 320 }, { [0] = 486, 540, 540, 160 }
  function P.dessin()
    local vh = 480 / Z; local cy = borne(d.cy, vh / 2, H - vh / 2); local x0, x1 = d.cx - 320 / Z, d.cx + 320 / Z
    G.clear(.31, .76, .83); G.push(); G.translate(320, 240); G.scale(Z); G.translate(-d.cx, -cy)
    local function pans(fn)
      for t = math.floor(x0 / W), math.floor(x1 / W) do G.push(); G.translate(t * W, 0); if (d.n + t) % 2 == 1 then G.translate(W, 0); G.scale(-1, 1) end; fn(fond(d.n + t)); G.pop() end
    end
    pans(function()
      local q = temps() * 5 % 28; local i = math.floor(q); local function z(n) n = n % 28; return img("assets/ile/f/m" .. (n < 15 and n or 28 - n) .. ".png") end
      local a, b = z(i), z(i + 1); if a then G.draw(a, 0, 0, 0, W / a:getWidth(), H / a:getHeight()) end; if b then G.setColor(1, 1, 1, q - i); G.draw(b, 0, 0, 0, W / b:getWidth(), H / b:getHeight()); G.setColor(1, 1, 1) end
    end)
    pans(function(m)
      poisson(FI[#FI]); poisson(FI[#FI - 1]); poisson(FI[1])
      local hi = img("assets/ile/p/hippocampe.png"); if hi then for _, q in ipairs(HIP) do local s = q[3] / hi:getWidth(); G.draw(hi, q[1] + math.sin(temps() * .5 + q[4]) * 5, q[2] + math.sin(temps() * .9 + q[4] * 2) * 7, math.sin(temps() * 1.3 + q[4]) * .09, s * q[5], s, hi:getWidth() / 2, hi:getHeight() / 2) end end
      ombre(COR[m], 311, 17); algue("corail", COR[m], 313, 36, 1.6, 1); ombre(ANE[m], 317, 13); algue("anemone", ANE[m], 319, 28, 2, 2.2)
      if d.cof and d.cm == m then
        local x, y, o = CO[1], CO[2], d.co; ombre(x, y - 2, 21)
        if not o or o <= .6 then pose("coffre0", x + (o and math.sin(o * 50) * 1.3 or 0), y, 38) else pose("coffre1", x + 1.5, y, 41, .85 + .15 * borne((o - .6) / .25, 0, 1)) end
        for i = 0, 3 do local u = (temps() * .55 + i * .25) % 1; eclat(x - 14 + i * 10, y - 17 - i * 5 % 13, 3.2 * math.sin(u * math.pi), math.sin(u * math.pi) * .95) end
      end
      for n, q in ipairs(PA) do if PT[n] == m then
        local x, y = q[1], q[2]; local pris = jour("palo", "p")[n]; local o = d.pn == n and d.pa; local pr = not pris and math.abs(d.x - ici(x, m)) < 100 and math.abs(d.y - y) < 100
        d.ouv[n] = d.ouv[n] + (((o and o < 1.7 or pr) and 1 or 0) - d.ouv[n]) * .06; local u = d.ouv[n]; ombre(x, y - .8, 7)
        if u < .5 then pose("palourde0", x, y, 13, 1 - u * .5) else pose("palourde1", x, y, 13.5, .55 + (u - .5) * .9) end
        if not pris then eclat(x + 2, y - 5, 2.8 * (.5 + .5 * math.sin(temps() * 3 + n)), .9) end
      end end
      for _, q in ipairs(coquillages()) do if q.m == m then
        local p = TR[q.i]; local z = q.rare and 18 or 13; ombre(p[1], p[2] + z * .36, z * .5)
        if q.rare then for i = 1, 4 do G.setColor(1, .91, .6, .13); G.circle("fill", p[1], p[2], 6 * i) end; G.setColor(1, 1, 1) end
        local im = img(q.rare and OBJ[q.rare].v[1] or "assets/spr/shell1.png"); if im then local s = z / im:getWidth(); G.draw(im, p[1], p[2], 0, s, s, im:getWidth() / 2, im:getHeight() / 2) end
        local u = .5 + .5 * math.sin(temps() * 3 + q.i); eclat(p[1] + 5, p[2] - 6, 2.4 + 2.2 * u, .4 + .6 * u)
      end end
      for i = 4, #FI - 2 do poisson(FI[i]) end
    end)
    myah()
    if d.pa and d.pa > .5 and d.pa < 1.7 then local u = (d.pa - .5) / 1.2; local x, y = ici(PA[d.pn][1], PT[d.pn]), PA[d.pn][2] - 4; x, y = x + (d.x - x) * u, y + (d.y - y) * u - math.sin(u * math.pi) * 12; G.setColor(.97, .94, .93); G.circle("fill", x, y, 2.4); eclat(x, y, 5, .6) end
    pans(function(m)
      poisson(FI[2]); poisson(FI[3]); ombre(ROC[m], 353, 34); pose("rocher", ROC[m], 360, 54); algue("algue", ROC[m] + 50, 366, 58, 6, .4); algue("algue", 14, 368, 74, 7, 2); algue("algue", 628, 370, 80, 7, 3.4)
      for i = 0, 19 do local u = (temps() * (.06 + i % 4 * .015) + i * .137) % 1; local y = ({ 292, 296, 304, 262, 292 })[i % 5 + 1]; local g = (4.5 + i % 4 * 2.6) * (.6 + u * .6)
        bulle(i % 7 == 6 and "b3" or i % 3 == 2 and "b1" or g < 6 and "b2" or "ba", ({ 60, 180, 424, 520, 238 })[i % 5 + 1] + i * 13 % 17 - 8 + math.sin(temps() * 1.3 + i * 2) * (2 + u * 6), y - u * (y - 14), g, math.min(1, u * 9) * math.min(1, (1 - u) * 12) * .95, i) end
    end)
    if d.co then souffle(ici(CO[1], d.cm), CO[2] - 26, d.co - .55, 2.4, 40) end
    if d.pa then souffle(ici(PA[d.pn][1], PT[d.pn]), PA[d.pn][2] - 8, d.pa - .3, 1.7, 15) end
    G.pop()
    local n = T.nuit(); if n > .01 then G.setBlendMode("multiply", "premultiplied"); G.setColor(1 - .45 * n, 1 - .36 * n, 1 - .14 * n); G.rectangle("fill", 0, 0, 640, 480); G.setBlendMode("alpha"); G.setColor(1, 1, 1) end
  end
  function P.aide() if d and not occupe() then return (cibles(90)[1] and "A : ramasser   " or "") .. "B : remonter" end end
  function P.rideau()   -- un rideau de bulles entre l'ile et le fond
    if not ri then return end
    local u = ri.ok and 1 - borne((ri.t - .55) / .6, 0, 1) or borne(ri.t / .5, 0, 1); G.setColor(.31, .76, .83, u); G.rectangle("fill", 0, 0, 640, 480)
    local B = { "ba", "b1", "b2", "ba", "b3", "bn", "b2", "b1", "bc" }
    for i = 0, 47 do local n = B[i % 9 + 1]; bulle(n, i * 97 % 101 / 101 * 640 + math.sin(temps() * 2 + i) * 9, 550 - ((temps() * (.45 + i % 5 * .1) + i * .37) % 1.35) * 480, (n == "bn" or n == "bc") and 100 + i * 7 % 60 or 16 + i * 17 % 62, u, i) end
    G.setColor(1, 1, 1)
  end
  return P
end
