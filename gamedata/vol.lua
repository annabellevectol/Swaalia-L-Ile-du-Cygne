-- Myah en vol, seule (mf ms mb) ou sur Gaikin (rf rs rb) : dessins du web v970.
-- La tenue du vestiaire colore la salopette, les chaussures et les cheveux.
return function(DATA, love)
  local V, D = {}, love.filesystem.load("assets/myah/vol/vol.lua")()
  local lg = love.graphics
  local function q(d, im, i, j)   -- j : 0 le dessin, 1 salopette, 2 chaussures, 3 cheveux
    d.q = d.q or {}; local k = i * 4 + j
    if not d.q[k] then
      local x, y, w, h
      if j == 0 then w, h = d.w, d.h; x, y = i % d.c * (w + 2) + 1, math.floor(i / d.c) * (h + 2) + 1
      else local n = i * 3 + j - 1; w, h = d.w2, d.h2; x, y = n % d.c2 * (w + 2) + 1, d.y2 + math.floor(n / d.c2) * (h + 2) + 1 end
      d.q[k] = lg.newQuad(x, y, w, h, im:getDimensions())
    end
    return d.q[k]
  end
  local function feuille(k, soft) return DATA.useSheet("assets/myah/vol/" .. k .. ".png", soft) end
  function V.draw(f, p)
    local t = love.timer.getTime()
    local s = f.solo and { down = "mf", side = "ms", up = "mb" } or { down = "rf", side = "rs", up = "rb" }
    local fd = p.dir == "up" and "up" or p.dir == "down" and "down" or "side"
    if f.solo then fd = (f.land and f.alt < 10) and "down" or (f.fd or "down") end
    local k = s[fd]
    for _, o in pairs(s) do if o ~= k then feuille(o, true) end end   -- les autres directions se chargent sans figer le jeu
    local im = feuille(k, V.k ~= nil and V.solo == f.solo)
    if not im then k = V.k; im = feuille(k); if not im then return end end
    V.k, V.solo = k, f.solo
    local d = D[k]
    local i = math.floor(t / 2.4 % 1 * d.n) % d.n   -- battement d'ailes calme, comme le web
    local flip = (k == "ms" or k == "rs") and f.face < 0 and -1 or 1
    local x, y = p.x, p.y - f.alt - math.sin(t * (f.solo and 2 or 3)) * (f.solo and 2 or 1.5) * math.min(1, f.alt / 8)
    if not f.solo then y = y - 20 * (1 - math.min(1, f.alt / 30)) end   -- pose : les pattes de Gaikin touchent le sol
    lg.setColor(0, 0, 0, .22); lg.ellipse("fill", p.x, p.y + 2, f.solo and 16 or 22, 5)
    lg.setColor(1, 1, 1); lg.draw(im, q(d, im, i, 0), x, y, 0, d.k * flip, d.k, d.ax, d.ay)
    local oc, og = DATA.lookFly()
    for j, c in pairs({ oc, DATA.lookFlyOv("_shoe") or false, DATA.lookFlyOv("_hair") or false }) do
      if c then lg.setColor(c[1], c[2], c[3]); lg.draw(im, q(d, im, i, j), x, y, 0, d.k * flip, d.k, d.bx, d.by) end
    end
    lg.setColor(1, 1, 1)
    if og then DATA.glitterAround(x, y - (f.solo and 18 or 12), 16, 24) end
  end
  return V
end
