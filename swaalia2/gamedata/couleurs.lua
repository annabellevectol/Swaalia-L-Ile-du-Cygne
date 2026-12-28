-- Repeindre : la carte « ..._z.png » dit ou va la peinture (rouge, vert, bleu = 1re, 2e, 3e zone) ; ombres et reflets restent.
-- Une couleur est un numero de PAL : ne jamais changer l'ordre (sauvegardes), ajouter a la fin.
local G = love.graphics
local M = {}
M.PAL = {
  { "Rose poudré", .95, .74, .78 }, { "Menthe", .68, .83, .75 }, { "Bleu doux", .74, .81, .95 }, { "Soleil", .97, .88, .54 },
  { "Lilas", .84, .74, .93 }, { "Pêche", .96, .80, .66 }, { "Crème", .93, .91, .87 }, { "Bleu gris", .62, .75, .83 },
  { "Corail", .91, .63, .63 }, { "Vert tendre", .56, .73, .54 }, { "Sable", .72, .60, .47 }, { "Violet doux", .44, .50, .66 },
  { "Gris clair", .79, .79, .78 }, { "Gris foncé", .29, .30, .31 }, { "Bois clair", .85, .725, .55 }, { "Chocolat", .48, .32, .20 },
  { "Brique", .75, .39, .235 }, { "Sapin", .24, .36, .23 }, { "Bleu nuit", .17, .24, .36 }, { "Prune", .42, .30, .48 },
  { "Rouge", .90, .22, .275 }, { "Orange", 1, .50, .07 }, { "Turquoise", .10, .72, .74 }, { "Violet", .51, .22, .92 },
}
local sh = G.newShader([[
  extern Image zo; extern vec3 c1; extern vec3 c2; extern vec3 c3; extern vec3 moy;   // moy < 0 : zone non peinte
  vec3 peint(vec3 d, vec3 c, float w, float m) {
    if (m < 0.0) return d;
    float l = (d.r + d.g + d.b) / 3.0 / m;
    vec3 p = l < 1.0 ? c * l : c + (vec3(1.0) - c) * min(1.0, (l - 1.0) * 1.1);
    return mix(d, p, w);
  }
  vec4 effect(vec4 color, Image tex, vec2 tc, vec2 sc) {
    vec4 d = Texel(tex, tc); vec4 z = Texel(zo, tc);
    d.rgb = peint(d.rgb, c1, z.r, moy.x); d.rgb = peint(d.rgb, c2, z.g, moy.y); d.rgb = peint(d.rgb, c3, z.b, moy.z);
    return d * color;
  }]])
local existe, moyennes = {}, {}
function M.zone(p)   -- la carte des zones d'une image, ou rien
  local z = p:gsub("%.%w+$", "_z.png"); if existe[z] == nil then existe[z] = love.filesystem.getInfo(z) and true or false end
  return existe[z] and z or nil
end
local function moyenne(p, z)   -- clarte moyenne de chaque zone, mesuree une seule fois
  if moyennes[z] then return moyennes[z] end
  local a, b = love.image.newImageData(p), love.image.newImageData(z)
  local w, h, kx, ky = b:getWidth(), b:getHeight(), a:getWidth() / b:getWidth(), a:getHeight() / b:getHeight()
  local S, N, pas = { 0, 0, 0 }, { 0, 0, 0 }, math.max(1, math.floor(math.sqrt(w * h / 30000)))
  for y = 0, h - 1, pas do for x = 0, w - 1, pas do
    local r, g, v = b:getPixel(x, y)
    if r > .9 or g > .9 or v > .9 then
      local i, j, k = a:getPixel(math.floor(x * kx), math.floor(y * ky)); local l = (i + j + k) / 3
      if r > .9 then S[1], N[1] = S[1] + l, N[1] + 1 end; if g > .9 then S[2], N[2] = S[2] + l, N[2] + 1 end; if v > .9 then S[3], N[3] = S[3] + l, N[3] + 1 end
    end
  end end
  a:release(); b:release()
  local m = {}; for i = 1, 3 do m[i] = N[i] > 0 and math.max(.02, S[i] / N[i]) or -1 end
  moyennes[z] = m; return m
end
function M.peinte(c) return c and (c[1] or c[2] or c[3]) and true or false end
local function rgb(i) local q = M.PAL[i or 1] or M.PAL[1]; return { q[2], q[3], q[4] } end
M.rgb = rgb
-- comme G.draw(image, ...) avec les couleurs c ; p : chemin de l'image, z : chemin des zones
function M.draw(img, p, z, c, ...)
  z = z or M.zone(p); local im = img(p); if not im then return end
  local zi = z and M.peinte(c) and img(z)
  if not zi then return G.draw(im, ...) end
  local m = moyenne(p, z); local avant = G.getShader()
  G.setShader(sh); sh:send("zo", zi); sh:send("c1", rgb(c[1])); sh:send("c2", rgb(c[2])); sh:send("c3", rgb(c[3]))
  sh:send("moy", { c[1] and m[1] or -1, c[2] and m[2] or -1, c[3] and m[3] or -1 })
  G.draw(im, ...); G.setShader(avant)
end
-- les zones d'un objet : { { numero, nom }, ... }
function M.zones(d, p)
  local L, N = {}, d.mz and { "Toit", "Murs", "Porte" } or d.zn or d.q and d.q.z
  if not N or not (d.zones or M.zone(p)) then return L end
  for i = 1, 3 do if type(N[i]) == "string" then L[#L + 1] = { i, N[i] } end end
  return L
end

---------------------------------------------------------------- la palette, en bas de l'ecran
local P   -- { Z zones, i zone, c couleurs, fin }
function M.ouvrir(Z, c, fin) if #Z > 0 then P = { Z = Z, i = 1, c = c, fin = fin } end return P end
function M.ouverte() return P end
function M.appui(b)
  local z = P.Z[P.i][1]; local n, v = #M.PAL + 1, P.c[z] or 0
  if b == "up" then P.i = (P.i - 2) % #P.Z + 1 elseif b == "down" then P.i = P.i % #P.Z + 1
  elseif b == "left" then v = (v - 1) % n elseif b == "right" then v = (v + 1) % n
  elseif b == "l1" then v = (v - 5) % n elseif b == "r1" then v = (v + 5) % n
  elseif b == "a" or b == "b" or b == "x" then local f = P.fin; P = nil; if f then f() end; return end
  if b == "left" or b == "right" or b == "l1" or b == "r1" then P.c[z] = v > 0 and v or nil end
end
function M.dessin(boite, F)
  local z = P.Z[P.i]; local v = P.c[z[1]] or 0
  boite(20, 372, 600, 102); G.setFont(F.m)
  G.printf(z[2] .. " : " .. (v > 0 and M.PAL[v][1]:lower() or "d'origine"), 30, 376, 580, "center")
  for i = 0, #M.PAL do
    local x, y = 45 + i * 23, 424
    if i == v then G.setColor(.3, .2, .15); G.circle("fill", x, y, 13); G.setColor(1, .97, .9); G.circle("fill", x, y, 11) end
    if i > 0 then G.setColor(rgb(i)) else G.setColor(1, 1, 1) end
    G.circle("fill", x, y, 9); G.setColor(.55, .42, .3); G.setLineWidth(1); G.circle("line", x, y, 9)
    if i == 0 then G.setColor(.85, .3, .25); G.setLineWidth(2); G.line(x - 5, y + 5, x + 5, y - 5) end
  end
  G.setColor(.3, .2, .15); G.setFont(F.s)
  G.printf((#P.Z > 1 and "Haut, bas : la partie " .. P.i .. "/" .. #P.Z .. "   " or "") .. "A : fini", 30, 442, 580, "center")
end
return M
