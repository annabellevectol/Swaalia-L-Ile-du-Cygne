-- Les habitants s'occupent dehors, comme sur le web : cueillir un fruit, une fleur, pecher au ponton.
-- Trois a la fois au plus, une seule petite planche chacun, rendue ensuite a la memoire.
return function(G)
local DATA, NM, lg = G.DATA, G.NM, love.graphics
local T = require("animdata")
local AN = { V = 1.35, list = T }
DATA.AN = AN
local R = {   -- la suite des poses et leur duree, comme le web
  fruit = { { 0, 1.3 }, { 1, .85 }, { 2, .65 }, { 3, 2 }, { 2, .55 } },
  fleur = { { 0, 1.6 }, { 1, 1.1 }, { 2, 1.1 }, { 3, 2.5 } },
  peche = { { 0, 3 }, { 1, 3.1 }, { 2, 1.1 }, { 3, 1.8 } } }
local PIER = { { 134, 427 }, { 198, 377 }, { 187, 361 }, { 333, 434 }, { 349, 442 } }   -- bout du ponton et bord de plage, loin des acces ; la mer est a gauche
local function dist(a, b, c, d) return math.sqrt((a - c) ^ 2 + (b - d) ^ 2) end
local function pose(t, u)   -- pose du moment, la precedente, passage en douceur
  local L, S = R[t], 0; for _, q in ipairs(L) do S = S + q[2] end
  u = u * AN.V; local first = u < S; u = u % S
  for i, q in ipairs(L) do
    if u < q[2] then
      local v = math.min(1, u / math.min(.2, q[2] * .45))
      return q[1], (i > 1 or not first) and L[i > 1 and i - 1 or #L][1] or q[1], v * v * (3 - 2 * v)
    end
    u = u - q[2]
  end
  return 0, 0, 1
end
local function size(o) local n = o.d; return (n.feet - n.head) * n.sc * (n.k == "lila" and 1.18 or 1) end
local function path(o, t) return "assets/anim/" .. o.d.k .. "_" .. t .. ".png" end
local function free(o, x, y, r)
  if not NM.outOk(x, y) or NM.accessOut(x, y) then return false end
  for _, q in ipairs(G.npcs()) do if q ~= o and not q.house and (dist(x, y, q.x, q.y) < 22 or q.ac and dist(x, y, q.ac.x, q.ac.y) < 22) then return false end end
  local p = G.player; return dist(x, y, p.x, p.y) > (r or 30)
end
local function taken(g) for _, q in ipairs(G.npcs()) do if q.ac and q.ac.g == g then return true end end end
local function water(x, y)   -- de quel cote est l'eau, et ou tombe le bouchon
  for _, f in ipairs({ -1, 1 }) do for _, d in ipairs({ 34, 28, 40 }) do for _, e in ipairs({ 8, 14, 2 }) do
    if G.water(x + f * d, y + e) and G.water(x + f * (d + 6), y + e) and G.water(x + f * (d - 6), y + e) then return f, x + f * d, y + e end
  end end end
end
AN.water = water
function AN.spots(o)   -- tout ce qu'il peut faire autour de sa place
  local L, k, s = {}, o.d.k, size(o)
  local far = ({ frere = 420, lila = 190, romi = 130 })[k] or 110
  if o.ponton or k == "pecheur" or k == "frere" then
    for _, p in ipairs(PIER) do
      local f, ex, ey = water(p[1], p[2])
      if f and (o.ponton or dist(p[1], p[2], o.hx, o.hy) < far) then L[#L + 1] = { t = "peche", x = p[1], y = p[2], f = f, ex = ex, ey = ey } end
    end
    if o.ponton then return L end
  end
  for _, t in ipairs(G.trees()) do
    if dist(t.x, t.y, o.hx, o.hy) < far and t.fruits > 0 and not DATA.BR.isCut(t) then
      for _, f in ipairs({ 1, -1 }) do L[#L + 1] = { t = "fruit", g = t, x = t.x - f * 15, y = t.y + 4, f = f } end
    end
  end
  local N = T[k].fleur; local reach = (N[1] - N[3]) * N[4] * s
  for _, w in ipairs(G.flowers()) do
    local ok = w.on and dist(w.x, w.y, o.hx, o.hy) < far
    if ok then for _, t in ipairs(G.trees()) do if math.abs(t.x - w.x) < 24 and t.y > w.y - 6 and t.y < w.y + 40 then ok = false end end end   -- jamais cache derriere un arbre
    if ok then
      for _, f in ipairs({ 1, -1 }) do L[#L + 1] = { t = "fleur", g = w, x = w.x - f * (reach + 1), y = w.y - 1, f = f } end
    end
  end
  return L
end
local function start(o)
  local n = 0; for _, q in ipairs(G.npcs()) do if q.ac then n = n + 1 end end
  if n >= 3 then return end
  local L = AN.spots(o); local kinds, by = {}, {}
  for _, c in ipairs(L) do   -- d'abord le geste au hasard, puis l'endroit
    if (c.t ~= o.acLast or o.ponton) and dist(o.x, o.y, c.x, c.y) < 125 and free(o, c.x, c.y) and not (c.g and taken(c.g)) then if not by[c.t] then by[c.t] = {}; kinds[#kinds + 1] = c.t end; table.insert(by[c.t], c) end
  end
  if #kinds == 0 then o.acLast = nil; return end
  local B = by[kinds[math.random(#kinds)]]
  for _ = 1, math.min(3, #B) do
    local c = table.remove(B, math.random(#B))
    local r = NM.routeFind(o.x, o.y, c.x, c.y)
    if r then o.ac, o.route, o.ri = c, r, 1; break end
  end
  if o.ac then o.acLast = o.ac.t; o.ac.len = 24 + math.random() * 14; DATA.preload(path(o, o.ac.t)) end
end
function AN.stop(o) if o.ac then if not o.ac.on then o.route = nil end; o.ac = nil; o.acW = 14 + math.random() * 20; o.wait = 4 + math.random() * 4 end end
function AN.update(o, dt)   -- vrai s'il est occupe (pas de balade en meme temps)
  if not T[o.d.k] then return false end
  local c, p = o.ac, G.player
  if not c then
    o.acW = (o.acW or 3 + math.random() * 9) - dt
    if o.acW > 0 or o.route or o.moving or DATA.clock > 385 or G.wants(o.d) then return false end   -- pas s'il attend Myah pour sa mission
    if not NM.routeFree() then return false end
    o.acW = 12 + math.random() * 10; start(o); return o.ac ~= nil
  end
  if DATA.clock > 415 or c.g and (c.t == "fleur" and not c.g.on or c.t == "fruit" and DATA.BR.isCut(c.g)) then AN.stop(o); return false end
  if not c.on then
    if not o.route then AN.stop(o); return false end
    if dist(o.x, o.y, p.x, p.y) < 26 then o.moving = false; return true end   -- Myah passe : il l'attend
    if NM.followRoute(o, 5, dt) then
      if dist(o.x, o.y, c.x, c.y) > 3 then local n = (o.acN or 0) + 1; AN.stop(o); o.acN = n; o.acW = n < 4 and 2 or 25; if n > 3 then o.acN = 0 end; return false end   -- chemin bloque : il choisit autre chose
      o.acN = 0; c.on, c.T = true, 0; o.moving = false; o.row = 0
    end
    return true
  end
  if dist(o.x, o.y, c.x, c.y) > 4 then AN.stop(o); return false end
  c.T = c.T + dt; o.moving = false
  if c.T > c.len then AN.stop(o) end
  return true
end
function AN.draw(o, k)   -- vrai si le geste est dessine a la place de l'habitant
  local c = o.ac; if not c or not c.on or o.house or o.moving or o.clearing or o.eveRoute then return false end
  return AN.paint(o.d.k, c, o.x, o.y, size(o), k)
end
AN.path = path
function AN.paint(who, c, X, Y, H, k)   -- H : sa taille debout ; k : l'echelle du decor
  local N = T[who][c.t]; local im = DATA.useSheet("assets/anim/" .. who .. "_" .. c.t .. ".png", true); if not im then return false end
  local s = H * N[4]; local w, h = math.floor((N[1] + 1) / 2), math.floor((N[2] + 1) / 2); local z = s * 2
  AN.q = AN.q or {}
  lg.setColor(0, 0, 0, .2); lg.ellipse("fill", X, Y, c.t == "fleur" and 10 * k or 8 * k, 3 * k)
  local i, av, v = pose(c.t, c.T)
  local function put(p, a)
    if a <= 0 then return end
    local key = who .. c.t .. p; if not AN.q[key] then AN.q[key] = lg.newQuad(p * (w + 2), 0, w, h, im:getDimensions()) end
    lg.setColor(1, 1, 1, math.min(1, a)); lg.draw(im, AN.q[key], X, Y, 0, z * c.f, z, N[3] / 2, h)
  end
  if v < 1 and av ~= i then put(av, 2 - 2 * v); put(i, 2 * v) else put(i, 1) end
  if c.t == "peche" then   -- le fil et le bouchon, qui plonge de temps en temps
    local P = N[5]; local A, B = P[av + 1], P[i + 1]
    local rx, ry = A[1] + (B[1] - A[1]) * v, A[2] + (B[2] - A[2]) * v
    local px, py = X + c.f * (rx - N[3]) * s, Y - (N[2] - ry) * s
    local q = c.T * AN.V % 9; local dip = q > 5.9 and q < 7 and math.sin((q - 5.9) / 1.1 * math.pi) * 1.6 or 0
    local bx, by = c.ex, c.ey + math.sin(c.T * 2.2) * .4 + dip
    local cv = {}
    for n = 0, 12 do local t = n / 12; local a, b, d = (1 - t) ^ 2, 2 * t * (1 - t), t * t; cv[#cv + 1] = a * px + b * (px + bx) / 2 + d * bx; cv[#cv + 1] = a * py + b * (by - 3) + d * (by - 1) end
    lg.setLineWidth(.45 * k); lg.setColor(1, 1, 1, .85); lg.line(cv)
    for n = 0, 1 do local t = (c.T * .5 + n / 2) % 1; lg.setColor(1, 1, 1, (1 - t) * .7); lg.ellipse("line", bx, by, (1.4 + t * 5) * k, (.6 + t * 2) * k) end
    lg.setLineWidth(1); lg.setColor(1, 1, 1); lg.circle("fill", bx, by - .4 * k, 1.15 * k); lg.setColor(.886, .34, .3); lg.arc("fill", "pie", bx, by - .4 * k, 1.15 * k, math.pi, 2 * math.pi)
  end
  lg.setColor(1, 1, 1); return true
end
end
