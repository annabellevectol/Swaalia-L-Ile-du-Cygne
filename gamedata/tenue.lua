-- Le vestiaire de Myah : les vraies tenues, celles qu'on voit dans tout le jeu
-- (salopette, t-shirt, chaussures, cheveux, lunettes, motifs, colliers,
-- bracelets, stickers), comme le vestiaire du web.
return function(G)
  local DATA, img, fonts, player = G.DATA, G.img, G.fonts, G.player
  local lg = love.graphics
  local POS = require("tenuepos")
  local D = "assets/tenue/"
  local PUR, MAU, OR, ROSE = { .29, .16, .48 }, { .48, .35, .56 }, { .98, .62, .2 }, { .80, .18, .50 }
  -- couleurs du web : teinte, intensite, clarte ; g = paillettes
  local COL = { { 350, .7, .8 }, { 335, .8, .84 }, { 20, .85, .8 }, { 35, .9, .78 }, { 50, .9, .8 }, { 80, .6, .78 }, { 150, .5, .78 }, { 175, .6, .78 }, { 200, .8, .8 }, { 215, .7, .8 }, { 250, .6, .82 }, { 280, .55, .82 }, { 310, .5, .82 }, { 40, .4, .92 }, { 0, 0, .8 }, { 25, .25, .68 },
    { 352, .85, .55 }, { 330, .75, .62 }, { 20, .9, .55 }, { 48, .95, .55 }, { 95, .55, .48 }, { 165, .65, .42 }, { 195, .85, .55 }, { 225, .65, .5 }, { 275, .55, .6 }, { 0, 0, .95 }, { 0, 0, .15 },
    { 43, .57, .53, g = true }, { 341, .9, .68, g = true }, { 190, .9, .5, g = true }, { 265, .84, .53, g = true } }
  local TABS = { { "ov", "overall", "La salopette" }, { "sh", "shirt", "Le t-shirt" }, { "shoe", "shoes", "Les chaussures" }, { "hair", "hair", "Les cheveux" },
    { "glass", "glasses", "Les lunettes" }, { "neck", "neck", "Le collier" }, { "br", "br_jonc", "Le bracelet" }, { "stk", "stickers", "Le sticker" } }
  local BIJ = { neck = { { "n_corail", "Collier corail" }, { "n_fleur", "Collier frangipanier" }, { "n_perle", "Collier perles et plume" }, { "n_or", "Collier plume d'or" }, { "n_cygne", "Collier du Cygne" } },
    br = { { "br_jonc", "Jonc" }, { "br_coq", "Jonc coquillage" }, { "br_cygne", "Jonc cygne" } } }
  local STK = { { "swan0", "Cygne", D .. "s_swan0.png" }, { "flower4", "Hibiscus", D .. "s_flower4.png" }, { "bfly2", "Papillon bleu", D .. "s_bfly2.png" } }
  local FREE = #STK
  for _, d in ipairs(DATA.STK_REWARDS) do STK[#STK + 1] = { d.id, d.n, d.img, gagne = true } end

  local function hue(h, s, l)
    local a = s * math.min(l, 1 - l)
    local function f(n) local k = (n + h / 30) % 12; return l - a * math.max(-1, math.min(k - 3, 9 - k, 1)) end
    return { f(0), f(8), f(4) }
  end
  local function hslOf(c)
    local r, g, b = c[1], c[2], c[3]; local mx, mn = math.max(r, g, b), math.min(r, g, b); local l, d = (mx + mn) / 2, mx - mn
    if d < .001 then return { 0, 0, l } end
    local h = mx == r and ((g - b) / d) % 6 or mx == g and (b - r) / d + 2 or (r - g) / d + 4
    return { h * 60, d / (1 - math.abs(2 * l - 1)), l }
  end

  -- la tenue, dans la sauvegarde : S.look[piece] = { c = { h, s, l }, g = paillettes, p = motif }
  local function look()
    local S = G.S(); if not S then return nil end
    if type(S.look) ~= "table" then
      S.look = {}
      local o = G.OUTFITS[S.outfit or 1]   -- l'ancienne couleur de salopette est gardee
      if o and o.c then S.look.ov = { c = hslOf(o.c), g = o.g } end
    end
    S.outfit = 1
    return S.look
  end
  DATA.look = look

  local SRC = [[
    #ifdef GL_ES
      #if defined(VERTEX) || defined(GL_FRAGMENT_PRECISION_HIGH)
        #define FIN highp
      #else
        #define FIN mediump
      #endif
    #else
      #define FIN
    #endif
    varying FIN vec2 hc;
    #ifdef VERTEX
    extern vec2 grid;
    vec4 position(mat4 tp, vec4 vp) { hc = VertexTexCoord.xy * grid; return tp * vp; }
    #endif
    #ifdef PIXEL
    extern Image mk; extern Image pat;
    extern vec4 C[5]; extern vec2 M[5]; extern vec3 hairAdd;
    float lum(vec3 c) { return dot(c, vec3(0.3, 0.59, 0.11)); }
    vec3 setlum(vec3 c, float l) {
      c += vec3(l - lum(c));
      float n = min(c.r, min(c.g, c.b)), x = max(c.r, max(c.g, c.b));
      if (n < 0.0) c = vec3(l) + (c - vec3(l)) * l / max(l - n, 0.001);
      if (x > 1.0) c = vec3(l) + (c - vec3(l)) * (1.0 - l) / max(x - l, 0.001);
      return c;
    }
    vec3 clair(vec3 c, float l) { return l < 0.5 ? mix(c, vec3(0.0), (0.5 - l) * 1.7) : mix(c, vec3(1.0), (l - 0.5) * 1.5); }
    vec3 motif(vec3 p, float n, FIN vec2 cell, float add) {
      vec2 q = (vec2(mod(n, 4.0), floor(n / 4.0 + 0.01)) + fract(cell * 8.5) * 0.94 + vec2(0.03)) / vec2(4.0, 6.0);
      return min(vec3(lum(p) + add), vec3(1.0)) * Texel(pat, q).rgb;
    }
    vec4 effect(vec4 c, Image tex, vec2 tc, vec2 sc) {
      vec4 s = Texel(tex, tc), m = Texel(mk, tc); FIN vec2 cell = fract(hc);
      vec3 p = s.rgb, o = p;
      if (M[0].x > 1.5) o = mix(o, motif(p, M[0].y, cell, 0.26), m.r); else if (M[0].x > 0.5) o = mix(o, clair(setlum(C[0].rgb, lum(p)), C[0].a), m.r);
      if (M[1].x > 1.5) o = mix(o, motif(p, M[1].y, cell, 0.0), m.g); else if (M[1].x > 0.5) o = mix(o, p * C[1].rgb, m.g);
      if (cell.y > 0.47) {
        if (M[2].x > 1.5) o = mix(o, motif(p, M[2].y, cell, 0.43), m.b); else if (M[2].x > 0.5) o = mix(o, clair(setlum(C[2].rgb, lum(p)), C[2].a), m.b);
      } else if (M[4].x > 0.5) {
        float mx = max(p.r, max(p.g, p.b)), mn = min(p.r, min(p.g, p.b)), L = (mx + mn) * 0.5;
        if (p.r > p.g + 0.055 && mx - mn > 0.12 * mx && L > 0.19 && L < 0.79)
          o = mix(o, clair(setlum(C[4].rgb, lum(p)), C[4].a), m.b * clamp((p.b - p.g + 0.047) / 0.047, 0.0, 1.0));
      }
      if (M[3].x > 0.5) { vec3 h = min(setlum(C[3].rgb, lum(p)) + hairAdd, vec3(1.0)); o = mix(o, mix(h, h * p, 0.35), m.a); }
      return vec4(o, s.a) * c;
    }
    #endif
  ]]
  DATA.SRCT = SRC
  local sh, sent
  local KEYS = { "ov", "sh", "shoe", "hair", "glass" }
  local function shader()
    if sh == nil then local ok, x = pcall(lg.newShader, SRC); sh = ok and x or false; DATA.tenueErr = not ok and tostring(x) or nil end
    return sh
  end
  local function dyed(L) for _, k in ipairs(KEYS) do local e = L[k]; if e and (e.c or e.p) then return true end end return false end
  local function setup(L)   -- les couleurs ne sont renvoyees que quand elles changent
    local C, M, H, id = {}, {}, { 0, 0, 0 }, {}
    for i, k in ipairs(KEYS) do
      local e = L[k] or {}; local c = e.c or { 0, 0, .5 }
      local r = k == "sh" and hue(c[1], c[2], math.max(.5, c[3]) + (c[3] > .5 and 0 or .06)) or hue(c[1], c[2], .5)
      C[i] = { r[1], r[2], r[3], c[3] }; M[i] = { e.p and 2 or e.c and 1 or 0, (e.p or 1) - 1 }
      if k == "hair" then H = hue(c[1], c[2] * .85, c[3] * .5) end
      id[i] = table.concat(C[i], ",") .. ";" .. table.concat(M[i], ",")
    end
    local key = table.concat(id, "|")
    if key ~= sent then
      sh:send("C", unpack(C)); sh:send("M", unpack(M)); sh:send("hairAdd", H)
      local p = img(D .. "motifs.png"); if p then sh:send("pat", p) end
      sent = key
    end
  end
  function DATA.lookMask(name)   -- le masque de cette planche est-il utile ?
    local L = look(); return L and dyed(L) and "assets/myah/" .. name .. "_m.png" or nil
  end
  local bijImg = function(k) return img(D .. k .. ".png") end
  local NB = { { 9, 3, 182, 189 }, { 25, 3, 167, 189 }, { 10, 3, 182, 189 }, { 83, 3, 108, 188 } }
  local nq = {}
  local function view(name)
    local m = name:match("^(%a+)%d*$"); if not m then return nil end
    if m == "right" or m == "left" then return m elseif m == "up" then return "back" elseif m == "dr" then return "34" elseif m == "dl" then return "34m" elseif m == "down" then return "front" end
    if name:match("^cast") or name:match("^reel") or name:match("^caught") or name:match("^crouch") then return nil end
    return "front"
  end
  local function neck(k, v, b)
    local im = v and bijImg(k); if not im then return end
    local x0, y0, bw, hh = b[1], b[2], b[3] - b[1], b[4] - b[2]
    local id = (v == "left" or v == "right") and 4 or v == "back" and 3 or 1; local n = NB[id]
    local sy = id == 4 and n[2] or n[2] + (n[4] - n[2]) * .3; local sw, shh = n[3] - n[1], n[4] - sy
    local dir = (v == "left" or v == "34m") and -1 or 1
    local w = id == 4 and bw * .15 or bw * ((v == "34" or v == "34m") and .54 or .6); local h = math.min(w * shh / sw, hh * .32)
    local cx = (x0 + b[3]) / 2 + (id == 4 and dir * bw * .1 or v:sub(1, 2) == "34" and dir * bw * .01 or 0)
    nq[id] = nq[id] or lg.newQuad((id - 1) * 192 + n[1], sy, sw, shh, 768, 192)
    lg.draw(im, nq[id], cx, y0 + hh * .02, 0, w / sw * dir, h / shh, sw / 2, 0)
  end
  local function brace(k, x, y, w, prof)
    local rw, rh = w / 2, math.max(1.6, w * (prof and .12 or .2)); local t = {}
    for i = 0, 8 do local a = math.pi * i / 8; t[#t + 1] = x + math.cos(a) * rw; t[#t + 1] = y + math.sin(a) * rh end
    local lw = lg.getLineWidth()
    lg.setColor(.23, .12, .08); lg.setLineWidth(3.4); lg.line(t); lg.setColor(.925, .5, .43); lg.setLineWidth(2); lg.line(t); lg.setLineWidth(lw); lg.setColor(1, 1, 1)
    local ch = k ~= "br_jonc" and img(D .. "ch_" .. k:sub(4) .. ".png")
    if ch then local cw = w * (prof and .42 or .62); local s = cw / ch:getWidth(); lg.draw(ch, x - cw / 2, y + rh - ch:getHeight() * s * .35, 0, s, s) end
  end
  -- Myah avec sa tenue. name : planche ; i : numero de l'image ; nom : nom de l'image ; x, y, sx, sy comme love.graphics.draw
  function DATA.drawLook(im, name, quad, i, nom, x, y, sx, sy)
    local L = look()
    local m = L and dyed(L) and shader() and DATA.useSheet("assets/myah/" .. name .. "_m.png")
    if m then
      local ok = pcall(function()
        setup(L); sh:send("mk", m); sh:send("grid", { im:getWidth() / 192, im:getHeight() / 192 }); lg.setShader(sh)
      end)
      if not ok then lg.setShader(); sent = nil end
    end
    if quad then lg.draw(im, quad, x, y, 0, sx, sy) else lg.draw(im, x, y, 0, sx, sy) end
    if m then lg.setShader() end
    if not L then return end
    local b = POS.B[name] and POS.B[name][i + 1]
    if not (L.neck or L.br or L.stk) then return end
    lg.push(); lg.translate(x, y); lg.scale(sx * .75, sy * .75); lg.setColor(1, 1, 1)
    local v = view(nom)
    if b and L.stk and v and v ~= "back" then
      for _, s in ipairs(STK) do if s[1] == L.stk then local si = img(s[3])
        if si then local bw = b[3] - b[1]; local w = math.min(17, bw * .42); local k = w / math.max(si:getWidth(), si:getHeight())
          lg.draw(si, (b[1] + b[3]) / 2 + ((v == "right" or v == "34") and 2 or (v == "left" or v == "34m") and -2 or 0), b[2] + (b[4] - b[2]) * .3, 0, k, k, si:getWidth() / 2, si:getHeight() / 2) end end end
    end
    if b and L.neck then neck(L.neck, v, b) end
    local P = L.br and POS.P[name] and POS.P[name][i]
    if P then if P.p then brace(L.br, P.p[1], P.p[2], P.p[3], true) elseif P.r then brace(L.br, P.r[1], P.r[2], P.r[3]) elseif P.l then brace(L.br, P.l[1], P.l[2], P.l[3]) end end
    lg.pop(); lg.setColor(1, 1, 1)
  end
  function DATA.drawSleep(im, ...)   -- endormie : ses cheveux gardent leur couleur
    local L = look(); local m = L and L.hair and L.hair.c and shader() and img("assets/myah/sleep2_m.png")
    if m and pcall(function() setup(L); sh:send("mk", m); sh:send("grid", { 1, 1 }); lg.setShader(sh) end) then lg.draw(im, ...); lg.setShader()
    else lg.setShader(); lg.draw(im, ...) end
  end
  local function flat(e, def)   -- en vol : une seule couleur par vetement
    if e and e.p then local a = POS.MOY[e.p]; return a end
    if e and e.c then return hue(e.c[1], e.c[2], math.max(.35, e.c[3])) end
    return def
  end
  function DATA.lookFly() local L = look() or {}; return flat(L.ov, { .78, .66, .95 }), L.ov and L.ov.g end
  function DATA.lookFlyOv(e)
    local L = look() or {}
    if e == "_shoe" then return flat(L.shoe, { .5, .34, .2 }) end
    return L.hair and L.hair.c and flat(L.hair) or nil
  end
  function DATA.lookGlit() local L = look(); return L and L.ov and L.ov.g and not L.ov.p end

  -- ---------- l'ecran ----------
  local v
  local GX, GY, CW, CH, NC = 236, 112, 48, 43, 8
  local function cells()
    local k, L = TABS[v.tab][1], {}
    local S, lk = G.S(), look(); local e = lk[k]
    if BIJ[k] then
      L[1] = { none = true, on = not e }
      for _, b in ipairs(BIJ[k]) do L[#L + 1] = { bij = b[1], n = b[2], own = ((S.inv or {})[b[1]] or 0) > 0, on = e == b[1] } end
    elseif k == "stk" then
      L[1] = { none = true, on = not e }
      local own = DATA.collState().stk
      for i, s in ipairs(STK) do L[#L + 1] = { stk = s[1], n = s[2], im = s[3], own = i <= FREE or own[s[1]], on = e == s[1] } end
    else
      L[1] = { none = true, on = not e }
      for i, c in ipairs(COL) do if not c.g or k == "ov" then L[#L + 1] = { c = c, on = e and e.c and not e.p and math.abs(e.c[1] - c[1]) + math.abs(e.c[2] - c[2]) + math.abs(e.c[3] - c[3]) < .01 and (e.g or false) == (c.g or false) } end end
      if k ~= "hair" and k ~= "glass" then while #L < 32 do L[#L + 1] = { vide = true } end; for p = 1, 24 do L[#L + 1] = { p = p, on = e and e.p == p } end end
    end
    v.L = L; v.big = BIJ[k] or k == "stk"
    if v.sel > #L or L[v.sel].vide then v.sel = 1 end
  end
  local function enter() v.sel = 1; cells(); for i, c in ipairs(v.L) do if c.on then v.sel = i end end end
  function DATA.tenueOpen() v = { tab = 1, sel = 1, t0 = love.timer.getTime() }; enter(); G.setScene("tenue") end
  local function step(dx, dy)
    local nc = v.big and 3 or NC; local n = #v.L; local r, c = math.floor((v.sel - 1) / nc), (v.sel - 1) % nc; local rows = math.ceil(n / nc)
    for _ = 1, 12 do
      if dx ~= 0 then c = (c + dx) % nc else r = (r + dy) % rows end
      local i = r * nc + c + 1
      if v.L[i] and not v.L[i].vide then v.sel = i; G.tone(1); return end
    end
  end
  function DATA.tenuePress(b)
    if not v then G.back(); return end
    if b == "b" or b == "start" then G.save(); v = nil; G.back(); DATA.tenueSay("Myah est toute belle !")
    elseif b == "leftshoulder" or b == "rightshoulder" then v.tab = (v.tab - 1 + (b == "rightshoulder" and 1 or -1)) % #TABS + 1; enter(); G.tone(2)
    elseif b == "dpleft" then step(-1, 0) elseif b == "dpright" then step(1, 0) elseif b == "dpup" then step(0, -1) elseif b == "dpdown" then step(0, 1)
    elseif b == "a" then
      local c, k, L = v.L[v.sel], TABS[v.tab][1], look()
      if c.none then L[k] = nil
      elseif c.bij or c.stk then if not c.own then G.tone(5); return end; L[k] = c.bij or c.stk
      elseif c.c then L[k] = { c = { c.c[1], c.c[2], c.c[3] }, g = c.c.g }
      elseif c.p then L[k] = { p = c.p } end
      G.save(); G.tone(2); cells()
    end
  end
  local quads = {}
  local function mquad(p) quads[p] = quads[p] or lg.newQuad((p - 1) % 4 * 32, math.floor((p - 1) / 4) * 32, 32, 32, 128, 192); return quads[p] end
  local function pic(p, x, y, w, h, a)
    local im = img(p); if not im then return end
    local s = math.min(w / im:getWidth(), h / im:getHeight()); lg.setColor(1, 1, 1, a or 1); lg.draw(im, x + w / 2, y + h / 2, 0, s, s, im:getWidth() / 2, im:getHeight() / 2); lg.setColor(1, 1, 1)
  end
  local function fantome(p, x, y, w, h)   -- pas encore a elle : seulement la silhouette, le vrai bijou apparait une fois achete
    local im = img(p); if not im then return end
    local k = math.min(w / im:getWidth(), h / im:getHeight()); lg.setColor(0, 0, 0, .3); lg.draw(im, x + w / 2, y + h / 2, 0, k, k, im:getWidth() / 2, im:getHeight() / 2); lg.setColor(1, 1, 1)
  end
  local pq = {}
  function DATA.tenueDraw()
    if not v then return end
    lg.clear(.93, .86, .96)
    lg.setColor(1, .97, .92); lg.rectangle("fill", 10, 52, 620, 386, 18)
    lg.setFont(fonts.b); lg.setColor(PUR); lg.printf(TABS[v.tab][3], 226, 74, 404, "center")
    -- les pieces, en images
    for i, t in ipairs(TABS) do
      local x, on = 44 + (i - 1) * 70, i == v.tab
      lg.setColor(1, 1, 1, on and 1 or .55); lg.rectangle("fill", x, 6, 62, 56, 14)
      lg.setColor(on and OR or MAU); lg.setLineWidth(on and 4 or 1.5); lg.rectangle("line", x, 6, 62, 56, 14)
      pic(D .. "i_" .. t[2] .. ".png", x + 8, 10, 46, 46)
    end
    lg.setFont(fonts.s); lg.setColor(PUR); lg.printf("L1", 6, 24, 36, "center"); lg.printf("R1", 600, 24, 40, "center")
    -- Myah : de face, puis elle fait un petit tour pour montrer sa tenue
    lg.setColor(.99, .91, .95); lg.rectangle("fill", 20, 74, 202, 354, 16); lg.setColor(.9, .75, .86); lg.setLineWidth(2); lg.rectangle("line", 20, 74, 202, 354, 16)
    local im = DATA.useSheet("assets/myah/walk.png")
    if im then
      local fi, nf = G.frames("walk"); local t = (love.timer.getTime() - v.t0) % 11; local nom = "down1"
      if t > 5 and TABS[v.tab][1] ~= "stk" and TABS[v.tab][1] ~= "glass" then
        local d = t < 6.5 and "right" or t < 8 and "up" or t < 9.5 and "left" or "down"; nom = d .. (math.floor(t * 9) % (nf[d] or 8) + 1) end
      local i = fi[nom] or 0
      pq[i] = pq[i] or lg.newQuad(i % 8 * 192, math.floor(i / 8) * 192, 192, 192, im:getDimensions())
      local z = 2.02
      lg.setColor(0, 0, 0, .14); lg.ellipse("fill", 121, 396, 66, 13)
      lg.setScissor(22, 76, 198, 350); lg.setColor(1, 1, 1); DATA.drawLook(im, "walk", pq[i], i, nom, 121 - 96 * z, 396 - 159 * z, z, z); lg.setScissor()
      if DATA.lookGlit() then DATA.glitterAround(121, 290, 60, 110) end
    end
    local sel = v.L[v.sel]
    if v.big then
      for i, c in ipairs(v.L) do
        local x, y = GX + (i - 1) % 3 * 130, GY + math.floor((i - 1) / 3) * 106
        local pris = c.none or c.own; if pris then lg.setColor(1, 1, 1) else lg.setColor(.9, .88, .92) end; lg.rectangle("fill", x, y, 122, 98, 14)
        if c.none then pic("assets/beauty/ui/mi_none.png", x + 36, y + 22, 50, 50)
        elseif c.bij then (pris and pic or fantome)("assets/bijoux/" .. c.bij .. ".png", x + 14, y + 8, 94, 82)
        else (pris and pic or fantome)(c.im, x + 20, y + 12, 82, 74) end
        if c.on then lg.setColor(.35, .7, .4); lg.circle("fill", x + 108, y + 14, 9); lg.setColor(1, 1, 1); lg.setLineWidth(2.5); lg.line(x + 104, y + 14, x + 107, y + 18, x + 113, y + 10) end
        lg.setColor(i == v.sel and OR or { .85, .78, .88 }); lg.setLineWidth(i == v.sel and 5 or 1.5); lg.rectangle("line", x, y, 122, 98, 14)
      end
    else
      for i, c in ipairs(v.L) do if not c.vide then
        local r = math.floor((i - 1) / NC); local x, y = GX + (i - 1) % NC * CW + CW / 2, GY + r * CH + CH / 2 + (r > 3 and 8 or 0)
        if i == v.sel then lg.setColor(OR); lg.rectangle("fill", x - 23, y - 21, 46, 42, 12); lg.setColor(1, 1, 1); lg.rectangle("fill", x - 19.5, y - 18, 39, 36, 10) end
        if c.none then pic("assets/beauty/ui/mi_none.png", x - 15, y - 15, 30, 30)
        elseif c.p then local mi = img(D .. "motifs.png"); if mi then lg.setColor(1, 1, 1); lg.draw(mi, mquad(c.p), x - 16, y - 16) end; lg.setColor(.6, .5, .65); lg.setLineWidth(1.2); lg.rectangle("line", x - 16, y - 16, 32, 32, 4)
        else local q = hue(c.c[1], c.c[2], c.c[3]); lg.setColor(q); lg.circle("fill", x, y, 15); lg.setColor(q[1] * .7, q[2] * .7, q[3] * .7); lg.setLineWidth(1.5); lg.circle("line", x, y, 15)
          if c.c.g then lg.setColor(1, 1, 1, .95); for a = 0, 5 do lg.circle("fill", x + math.cos(a * 2.4) * (3 + a * 1.7), y + math.sin(a * 2.4) * (3 + a * 1.7), 1.6) end end end
        if c.on then lg.setColor(.35, .7, .4); lg.circle("fill", x + 12, y - 12, 7); lg.setColor(1, 1, 1); lg.setLineWidth(2); lg.line(x + 9, y - 12, x + 11, y - 9, x + 15, y - 15) end
      end end
    end
    local t = "A : mettre     L1 / R1 : autre vêtement     B : terminer"
    if sel and sel.n then t = sel.own and sel.n .. "     A : mettre     B : terminer" or sel.stk and sel.n .. " : à gagner en aidant les habitants" or sel.n .. " : à acheter chez Kykah" end
    lg.setFont(fonts.s); lg.setColor(1, 1, 1); lg.rectangle("fill", 24, 444, 592, 30, 15); lg.setColor(PUR); lg.printf(t, 24, 449, 592, "center")
    lg.setColor(1, 1, 1); lg.setLineWidth(1)
  end
end
