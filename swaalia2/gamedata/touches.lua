-- Les touches ecrites dans un texte (« A : jouer    B : fermer », « L1/R1 : onglet »)
-- deviennent des pastilles aux couleurs de la console : A rouge, B jaune, Y vert, X bleu.
-- La mise en page du texte ne change pas : la pastille prend la place de « B : ».
local G = love.graphics
local C = { A = { .88, .3, .3 }, B = { .95, .8, .25 }, Y = { .35, .75, .4 }, X = { .35, .55, .9 } }
local VIOLET = { .55, .38, .75 }
local print0, printf0 = G.print, G.printf
local LONG = { "L1 / R1", "L1/R1", "START", "SELECT", "L1", "R1", "L2", "R2" }
local function cherche(s, i)   -- la prochaine touche : debut, fin (« : » compris), nom
  local a, b, k
  local p, q, l = s:find("%f[%w]([ABXY]) : ", i)
  while p and p > 1 and not s:sub(p - 1, p - 1):find("[%s(]") do p, q, l = s:find("%f[%w]([ABXY]) : ", q) end
  if p and not s:sub(q + 1):find("^%d") then a, b, k = p, q, l end   -- « A : 0 » : un score, pas une touche
  for _, n in ipairs(LONG) do
    local x, y = s:find(n .. " : ", i, true)
    if x and (x == 1 or s:sub(x - 1, x - 1):find("%s")) and (not a or x < a) then a, b, k = x, y, n end
  end
  return a, b, k
end
local function ligne(s, x, y)
  local f, r, g, b, al = G.getFont(), G.getColor()
  local i, h, base = 1, f:getHeight(), f:getAscent()
  while true do
    local a, z, k = cherche(s, i)
    if not a then break end
    if a > i then print0(s:sub(i, a - 1), x + f:getWidth(s:sub(1, i - 1)), y) end
    local x0, x1 = x + f:getWidth(s:sub(1, a - 1)), x + f:getWidth(s:sub(1, z))
    local c, w, cy = C[k] or VIOLET, f:getWidth(k), y + base - h * .30
    local R = h * .44
    G.setColor(c[1], c[2], c[3], al)
    if C[k] then
      local cx = x1 - R - h * .24; G.circle("fill", cx, cy, R)
      if k == "B" then G.setColor(.35, .25, .05, al) else G.setColor(1, 1, 1, al) end
      print0(k, cx - w / 2, y)
    else
      local m = (x0 + x1) / 2 - h * .1; G.rectangle("fill", m - w / 2 - h * .22, cy - R, w + h * .44, R * 2, R)
      G.setColor(1, 1, 1, al); print0(k, m - w / 2, y)
    end
    G.setColor(r, g, b, al); i = z + 1
  end
  if i <= #s then print0(s:sub(i), x + f:getWidth(s:sub(1, i - 1)), y) end
end
function G.print(t, x, y, r, ...)
  if type(t) ~= "string" or type(x) ~= "number" or r or not t:find(" : ", 1, true) or t:find("\n") or not cherche(t, 1) then return print0(t, x, y, r, ...) end
  ligne(t, x, y or 0)
end
function G.printf(t, x, y, w, al, r, ...)
  if type(t) ~= "string" or type(w) ~= "number" or r or not t:find(" : ", 1, true) or not cherche(t, 1) then return printf0(t, x, y, w, al, r, ...) end
  local f = G.getFont(); local _, L = f:getWrap(t, w)
  for i, s in ipairs(L) do
    s = s:gsub("%s+$", ""); local l = f:getWidth(s)
    ligne(s, al == "center" and x + (w - l) / 2 or al == "right" and x + w - l or x, y + (i - 1) * f:getHeight() * f:getLineHeight())
  end
end

-- Les icones dans un texte : [noix], [coq], [fleur], [poi], suivis du nombre, sans espace (« [noix]12  [coq]4 »).
local ICO = { noix = "coconut", coq = "shell", fleur = "fleur0", poi = "fish", pap = "butterfly", luc = "firefly", perle = "perle", bois = "bois",
  citron = "fr_citron", goyave = "fr_goyave", papaye = "fr_papaye", carambole = "fr_carambole", pain = "fr_pain", cacao = "fr_cacao" }
local images = {}
local print1, printf1 = G.print, G.printf
local function icone(n)
  if not images[n] then images[n] = G.newImage("assets/ui/items/" .. ICO[n] .. ".png", { mipmaps = true }) end
  return images[n]
end
local function aIcone(t) return type(t) == "string" and t:find("%[%a+%]") end
local function trace(s, x, y, dessine)   -- dessine la ligne, ou la mesure seulement ; rend sa largeur
  local f = G.getFont(); local h = f:getHeight(); local c, i, X = h * .92, 1, x
  while true do
    local a, z, n = s:find("%[(%a+)%]", i); while a and not ICO[n] do a, z, n = s:find("%[(%a+)%]", z + 1) end
    local m = s:sub(i, (a or 0) - 1); if m ~= "" then if dessine then print1(m, X, y) end; X = X + f:getWidth(m) end
    if not a then return X - x end
    if dessine then
      local im, r, g, b, al = icone(n), G.getColor(); local w, k = im:getDimensions(); local e = c / math.max(w, k)
      G.setColor(1, 1, 1, al); G.draw(im, X + c / 2, y + f:getAscent() - h * .3, 0, e, e, w / 2, k / 2); G.setColor(r, g, b, al)
    end
    X = X + c + h * .14; i = z + 1
  end
end
function G.print(t, x, y, r, ...)
  if not aIcone(t) or r then return print1(t, x, y, r, ...) end
  local f, i = G.getFont(), 0
  for s in (t .. "\n"):gmatch("(.-)\n") do trace(s, x, y + i * f:getHeight() * f:getLineHeight(), true); i = i + 1 end
end
function G.printf(t, x, y, w, al, ...)   -- une seule ligne
  if not aIcone(t) then return printf1(t, x, y, w, al, ...) end
  local l = trace(t, x, y); trace(t, al == "center" and x + (w - l) / 2 or al == "right" and x + w - l or x, y, true)
end
return { largeur = function(s) return trace(s, 0, 0) end, icone = icone }
