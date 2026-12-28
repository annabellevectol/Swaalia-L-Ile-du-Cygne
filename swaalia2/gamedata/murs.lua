-- Le fond d'une maison, prepare une seule fois puis garde : facade repeinte, cloisons effacees, sols et murs choisis.
-- i/<maison>_z.png : rouge / 25 = piece x 2 (+ 1 pour un mur), vert = ou peindre. i/<maison>_o.png : les ombres.
-- i/murs_z.png : la meme chose (rouge = piece, vert = ombre) pour la place des cloisons.
return function(img, C)
  local G = love.graphics
  local LX, LY, W, H = 1320, 1125, 1056, 900        -- repere de la maison ; taille du fond (celle de _z.png)
  local sh = G.newShader([[
    varying LOVE_HIGHP_OR_MEDIUMP vec2 P;             // position dans la maison, 1320 x 1125
    #ifdef VERTEX
    vec4 position(mat4 tp, vec4 v) { P = VertexTexCoord.xy * vec2(1320.0, 1125.0); return tp * v; }
    #endif
    #ifdef PIXEL
    extern Image zo; extern Image omb; extern Image cz; extern Image motif;
    extern float zone; extern float sol; extern float avec; extern float teinte; extern float moy; extern vec3 coul;
    extern LOVE_HIGHP_OR_MEDIUMP vec2 taille;
    vec4 effect(vec4 color, Image tex, vec2 tc, vec2 sc) {
      vec4 z = Texel(zo, tc); float n = z.r; float a = z.g; float o = Texel(omb, tc).r;
      vec2 u = (P - vec2(356.0, 556.0)) / vec2(656.0, 416.0);
      if (u.x > 0.0 && u.x < 1.0 && u.y > 0.0 && u.y < 1.0) { vec4 q = Texel(cz, u); n = q.r; a = q.r > 0.05 ? 1.0 : 0.0; o = q.g; }
      if (abs(n * 10.2 - zone) > 0.5) discard;
      vec3 d = Texel(tex, tc).rgb;
      if (avec > 0.5) {
        LOVE_HIGHP_OR_MEDIUMP vec2 m = sol > 0.5 ? vec2(P.x / 2.0 + P.y, P.y - P.x / 2.0) / 0.8 : P / 0.96;   // motifs 1,6 fois plus grands que sur le web : lisibles sur 640 x 480
        d = Texel(motif, m / taille).rgb * o * 1.7;
      }
      if (teinte > 0.5) {
        float l = (d.r + d.g + d.b) / 3.0;
        d = avec > 0.5 ? mix(d, coul * l * 1.186, 0.72) : coul * l / moy * 0.97;
      }
      return vec4(d, a);
    }
    #endif]])
  local masque = G.newShader([[
    extern Image m; extern vec4 r;   // r : place du masque dans le fond (x, y, largeur, hauteur, de 0 a 1)
    vec4 effect(vec4 color, Image tex, vec2 tc, vec2 sc) { return vec4(Texel(tex, tc).rgb, Texel(m, (tc - r.xy) / r.zw).a) * color; }]])
  local A, cle, fond, base, cl = {}, nil, nil, nil, {}
  local clair = {}
  local function moyenne(k, zone)   -- clarte d'origine d'un sol ou d'un mur
    if not clair[k] then
      local a, b = love.image.newImageData("assets/ile/i/" .. k .. ".jpg"), love.image.newImageData("assets/ile/i/" .. k .. "_z.png")
      local kx, ky, S, N = a:getWidth() / b:getWidth(), a:getHeight() / b:getHeight(), {}, {}
      for y = 0, b:getHeight() - 1, 5 do for x = 0, b:getWidth() - 1, 5 do
        local r, g = b:getPixel(x, y)
        if g > .9 then local n = math.floor(r * 10.2 + .5); local i, j, l = a:getPixel(math.floor(x * kx), math.floor(y * ky)); S[n], N[n] = (S[n] or 0) + (i + j + l) / 3, (N[n] or 0) + 1 end
      end end
      a:release(); b:release(); for n in pairs(S) do S[n] = math.max(.05, S[n] / N[n]) end; clair[k] = S
    end
    return clair[k][zone] or .6
  end
  local function pose(p, x, y, w, h) local im = img(p); if im then G.draw(im, x * .8, y * .8, 0, w * .8 / im:getWidth(), h * .8 / im:getHeight()) end end
  -- k : maison ; fac : couleurs de la facade ; R[zone] = { m = motif, c = couleur }
  function A.prepare(k, fac, R)
    local t = { k, fac and fac[1] or 0, fac and fac[2] or 0, fac and fac[3] or 0 }
    for z = 2, 9 do local q = R[z]; t[#t + 1] = q and (q.m or "o") .. "." .. (q.c or 0) or "" end
    t = table.concat(t, "|"); if t == cle then return end; cle = t
    fond = fond or G.newCanvas(W, H); base = base or G.newCanvas(W, H)
    local D = "assets/ile/i/" .. k
    G.push("all"); G.origin(); G.setShader(); G.setColor(1, 1, 1); G.setCanvas(base); G.clear(0, 0, 0, 1)
    local im = img(D .. ".jpg"); C.draw(img, D .. ".jpg", D .. "_p.png", fac, 0, 0, 0, W / im:getWidth(), H / im:getHeight())
    if love.filesystem.getInfo(D .. "_s.png") then pose(D .. "_s.png", 356, 556, 656, 416) end
    G.setCanvas(fond); G.clear(0, 0, 0, 1); G.draw(base)
    G.setShader(sh)
    for z = 2, 9 do local q = R[z]; if q and (q.m or q.c) then
      local fl = z % 2 == 0
      sh:send("zo", img(D .. "_z.png")); sh:send("omb", img(D .. "_o.png")); sh:send("cz", img("assets/ile/i/murs_z.png"))
      local mo = q.m and img("assets/deco/" .. (fl and "sol" or "mur") .. "/" .. q.m .. ".jpg") or img(D .. "_o.png")
      if q.m then mo:setWrap("repeat", "repeat") end
      sh:send("motif", mo); sh:send("taille", { mo:getWidth(), mo:getHeight() }); sh:send("avec", q.m and 1 or 0)
      sh:send("zone", z); sh:send("sol", fl and 1 or 0); sh:send("teinte", q.c and 1 or 0); sh:send("coul", C.rgb(q.c)); sh:send("moy", q.c and not q.m and moyenne(k, z) or 1)
      G.draw(base)
    end end
    G.pop()
  end
  function A.dessin() G.draw(fond, 380, 0, 0, 1.25, 1.25) end
  function A.etage(k)   -- l'etage repasse devant ce qui est dessous
    local m = img("assets/ile/i/" .. k .. "_etage.png"); if not m then return end
    cl.q = cl.q or G.newQuad(220 * .8, 380 * .8, 820 * .8, 260 * .8, W, H)
    G.setShader(masque); masque:send("m", m); masque:send("r", { 220 / LX, 380 / LY, 820 / LX, 260 / LY }); G.draw(fond, cl.q, 600, 380, 0, 1.25, 1.25); G.setShader()
  end
  function A.libere() if fond then fond:release(); base:release() end; fond, base, cle = nil, nil, nil end
  return A
end
