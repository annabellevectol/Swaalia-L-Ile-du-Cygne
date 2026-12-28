-- Les boutiques, version simple : de grandes cases avec le prix, une question
-- « Tu veux acheter ? », et un rayon Recettes qui reunit ce qu'il manque.
return function(G)
local DATA, img, fonts, ICON, ITEM, W, H = G.DATA, G.img, G.fonts, G.ICON, G.ITEM, 640, 480
local lg, inv, tone = love.graphics, G.inv, G.tone
local BQ, g = {}, nil
DATA.BQ = BQ
local PUR, OK, NO = { .29, .16, .48 }, { .15, .5, .22 }, { .75, .22, .22 }
local OU = { mais = "Le maïs pousse dans ton potager.", csucre = "La canne à sucre pousse dans ton potager.", shell = "Cherche des coquillages sur la plage !", flower = "Cueille des fleurs dans les jardins.", perle = "Les perles sont rares, ouvre les coffres !" }
local ICI = { mango = "près du musée", banana = "dans le jardin", plantain = "bananiers verts", fish = "à la canne", crab = "sur le sable", patate = "au potager", taro = "au potager", farine = "chez Kykah", sucre = "chez Kykah", oeuf = "chez Kykah", epices = "chez Kykah", citron = "chez Kykah", riz = "chez Koki", laitcoco = "chez Koki", citronnelle = "chez Koki", mielj = "chez Koki" }

local function pic(p, x, y, s, a)
  local im = p and img(p); if not im then return end
  local k = math.min(s / im:getWidth(), s / im:getHeight()); lg.setColor(1, 1, 1, a or 1); lg.draw(im, x, y, 0, k, k, im:getWidth() / 2, im:getHeight() / 2)
end
local function txt(t, f, c, x, y, w, al) lg.setFont(f); lg.setColor(c); lg.printf(t, x, y, w, al or "center") end
local function fit(t, w) return fonts.b:getWidth(t) <= w and fonts.b or fonts.m:getWidth(t) <= w and fonts.m or fonts.s end
local function box(x, y, w, h, r, c, lw, lc) lg.setColor(c); lg.rectangle("fill", x, y, w, h, r); if lw then lg.setColor(lc); lg.setLineWidth(lw); lg.rectangle("line", x, y, w, h, r); lg.setLineWidth(1) end end
local function panel(x, y, w, h) box(x, y, w, h, 20, { 1, .97, .9 }, 4, { .6, .45, .75 }) end
local function tick(x, y, r) lg.setColor(.25, .65, .3); lg.circle("fill", x, y, r); lg.setColor(1, 1, 1); lg.setLineWidth(4); lg.line(x - r * .5, y, x - r * .12, y + r * .4, x + r * .5, y - r * .4); lg.setLineWidth(1) end
local function arrow(x, y, d) lg.setColor(.62, .48, .78); lg.polygon("fill", x - 9 * d, y - 13, x - 9 * d, y + 13, x + 10 * d, y) end

-- le prix d'un article (ou d'une liste) : { {k, n}, ... }
local function add(t, k, n) for _, c in ipairs(t) do if c[1] == k then c[2] = c[2] + n; return end end; t[#t + 1] = { k, n } end
local function cost(it, q, t) t = t or {}; add(t, it.pay, it.n * q); if it.pay2 then add(t, it.pay2, it.n2 * q) end; return t end
local function manque(t) for _, c in ipairs(t) do if inv(c[1]) < c[2] then return c[1], c[2] - inv(c[1]) end end end
local function prix(t, x, y, s)   -- centre en x
  local f = s > 30 and fonts.b or fonts.m; local w = 0
  for _, c in ipairs(t) do w = w + s + 4 + f:getWidth(c[2]) + 10 end; x = x - (w - 10) / 2
  for _, c in ipairs(t) do
    txt(c[2], f, inv(c[1]) >= c[2] and OK or NO, x, y - f:getHeight() / 2, 90, "left"); x = x + f:getWidth(c[2]) + 4
    pic(ICON[c[1]], x + s / 2, y, s); x = x + s + 10
  end
end
local function dire(k, n) return "Il te manque " .. n .. " " .. (ITEM[k] or k):lower() .. ". " .. (OU[k] or "") end

-- ---------- les recettes ----------
local function vendu(k) for _, c in ipairs(g.cats) do for _, it in ipairs(c.items or {}) do if it.k == k then return it end end end end
local function plan(r)   -- ce qu'on peut acheter ici pour cette recette
  local L, all, pay, ach = {}, true, {}, {}
  for _, nd in ipairs(r.need) do
    local have, it = inv(nd[1]), vendu(nd[1]); local miss = math.max(0, nd[2] - have)
    if miss > 0 then all = false; if it then local q = math.ceil(miss / it.get); ach[#ach + 1] = { it, q }; cost(it, q, pay) end end
    L[#L + 1] = { k = nd[1], n = nd[2], have = have, miss = miss, it = it }
  end
  return L, all, pay, ach
end
function BQ.want(nuna)   -- la recette demandee par une mission, ou choisie en cuisine
  local need = DATA.dishNeeds()
  for _, r in ipairs(DATA.RECIPES) do if (r.nuna or false) == (nuna or false) and (need[r.k] or DATA.cookWant == r.k) and inv(r.k) < (need[r.k] or 1) then return r end end
end
function BQ.kykahWant()   -- Kykah a-t-elle ce qu'il manque ?
  local r = BQ.want(false); if not r then return end
  for _, nd in ipairs(r.need) do if inv(nd[1]) < nd[2] then for _, it in ipairs(DATA.shopEpi) do if it.k == nd[1] then return r end end end end
end

function BQ.open(cats, title, rec)
  g = { title = title, cats = {}, tab = 1, sel = 1 }
  local nuna, kahn = title:find("Koki") and true or false, title:find("Kahn")   -- Kahn : toutes les recettes de poisson et de crabe
  for i, c in ipairs(cats) do g.cats[i] = c end
  local L = {}
  for _, r in ipairs(DATA.RECIPES) do
    if kahn or (r.nuna or false) == nuna then local s; for _, nd in ipairs(r.need) do s = s or vendu(nd[1]) end; if s then L[#L + 1] = r end end
  end
  local w = BQ.want(nuna) or kahn and BQ.want(true)
  if w and kahn then local ok; for _, r in ipairs(L) do ok = ok or r == w end; if not ok then w = BQ.want(true); ok = false; for _, r in ipairs(L) do ok = ok or r == w end; if not ok then w = nil end end end
  if #L > 0 then
    table.insert(g.cats, 1, { nm = "Recettes", rec = L }); g.want = w; g.r = 1
    for i, r in ipairs(L) do if r == w then g.r = i end end
    if not w and not rec then g.tab = math.min(2, #g.cats) end
  end
  DATA.shopTitle = title; G.setScene("shop")
end

local function buy(it, q) for _, c in ipairs(cost(it, q)) do G.S().inv[c[1]] = inv(c[1]) - c[2] end; G.give(it.k, it.get * q); DATA.got(it.k, it.get * q) end
function BQ.press(b)
  if not g then G.back(); return end
  local C = g.cats[g.tab]
  if g.ask then
    local a = g.ask
    if b == "b" or b == "start" then g.ask = nil; tone(1)
    elseif a.it and not a.it.unique and (b == "dpright" or b == "dpup") then if manque(cost(a.it, a.q + 1)) or a.q >= 9 then tone(5) else a.q = a.q + 1; tone(1) end
    elseif a.it and (b == "dpleft" or b == "dpdown") then a.q = math.max(1, a.q - 1); tone(1)
    elseif b == "a" then
      g.ask = nil
      if a.it then buy(a.it, a.q); g.msg = "Merci Myah !"
      else
        local rest; g.msg = nil
        for _, e in ipairs(a.ach) do local k, n = manque(cost(e[1], e[2])); if k then rest = rest or dire(k, n) else buy(e[1], e[2]) end end
        local _, all = plan(a.r); g.msg = rest or all and "Merci Myah ! Tu as tout, va vite cuisiner." or "Merci Myah ! C'est dans ton sac."
      end
      G.save(); tone(3)
    end
    return
  end
  if b == "b" or b == "start" then g = nil; G.back(); return end
  if b == "leftshoulder" or b == "rightshoulder" then g.tab = (g.tab - 1 + (b == "rightshoulder" and 1 or -1)) % #g.cats + 1; g.sel, g.msg = 1, nil; tone(1); return end
  if C.rec then
    if b == "dpleft" or b == "dpup" then g.r = (g.r - 2) % #C.rec + 1; g.msg = nil; tone(1)
    elseif b == "dpright" or b == "dpdown" then g.r = g.r % #C.rec + 1; g.msg = nil; tone(1)
    elseif b == "a" then
      local _, all, pay, ach = plan(C.rec[g.r])
      if #ach == 0 then g.msg = all and "Tu as tout ! Va vite cuisiner." or "Le reste se trouve sur l'île."; tone(1); return end
      local any; for _, e in ipairs(ach) do if not manque(cost(e[1], e[2])) then any = true end end
      if any then g.ask = { ach = ach, pay = pay, r = C.rec[g.r] }; g.msg = nil; tone(2) else g.msg = dire(manque(cost(ach[1][1], ach[1][2]))); tone(5) end
    end
    return
  end
  local n = #C.items; local s = g.sel
  if b == "dpright" then s = s % n + 1 elseif b == "dpleft" then s = (s - 2) % n + 1
  elseif b == "dpdown" then s = s + 4 <= n and s + 4 or (s - 1) % 4 + 1 elseif b == "dpup" then s = s > 4 and s - 4 or math.min(n, s + 4) end
  if s ~= g.sel then g.sel = s; g.msg = nil; tone(1); return end
  if b == "a" then
    local it = C.items[g.sel]
    if it.unique and inv(it.k) > 0 then g.msg = "Tu l'as déjà !"; tone(5); return end
    local k, m = manque(cost(it, 1))
    if k then g.msg = dire(k, m); tone(5) else g.ask = { it = it, q = 1 }; g.msg = nil; tone(2) end
  end
end

function BQ.draw()
  if not g then return end
  panel(16, 14, W - 32, H - 28)
  local C = g.cats[g.tab]
  local n = #g.cats; local tw = math.min(180, (576 - (n - 1) * 8) / n)
  if n == 1 then txt(g.title, fonts.l, { .78, .27, .48 }, 30, 24, 580)
  else
    local x = (W - tw * n - 8 * (n - 1)) / 2
    for i, c in ipairs(g.cats) do
      box(x, 26, tw, 40, 20, i == g.tab and { .62, .48, .78 } or { .93, .88, .98 })
      txt(c.nm, fit(c.nm, tw - 12), i == g.tab and { 1, 1, 1 } or PUR, x, 46 - fit(c.nm, tw - 12):getHeight() / 2, tw)
      if c.rec and g.want then lg.setColor(.95, .3, .35); lg.circle("fill", x + tw - 8, 30, 9); txt("!", fonts.s, { 1, 1, 1 }, x + tw - 18, 20, 20) end
      x = x + tw + 8
    end
  end
  if C.rec then
    local r = C.rec[g.r]; local L, all = plan(r)
    arrow(44, 240, -1); arrow(W - 44, 240, 1)
    box(66, 82, 190, 318, 18, { 1, 1, 1 }); pic(r.img, 161, 178, 168)
    txt(r.nm, fit(r.nm, 180), PUR, 68, 274, 186); txt(r.sub, fonts.s, { .5, .4, .6 }, 72, 308, 178)
    if r == g.want then box(86, 358, 150, 32, 16, { .95, .3, .35 }); txt("Ta mission", fonts.m, { 1, 1, 1 }, 86, 362, 150) end
    local h = math.min(62, 318 / #L)
    for i, e in ipairs(L) do
      local y = 82 + (i - 1) * h; box(266, y, 308, h - 6, 12, e.miss == 0 and { .88, .96, .86 } or { 1, 1, 1 })
      pic(ICON[e.k], 294, y + h / 2 - 3, h - 16)
      txt(math.min(e.have, e.n) .. " / " .. e.n, fonts.b, e.miss == 0 and OK or PUR, 324, y + h / 2 - 3 - fonts.b:getHeight() / 2, 90, "left")
      if e.miss == 0 then tick(546, y + h / 2 - 3, 14)
      elseif e.it then prix(cost(e.it, math.ceil(e.miss / e.it.get)), 496, y + h / 2 - 3, 32)
      else txt(ICI[e.k] or "sur l'île", fonts.s, { .5, .4, .6 }, 406, y + h / 2 - 3 - fonts.s:getHeight() / 2, 162) end
    end
  else
    local top = math.floor((g.sel - 1) / 8) * 8
    for v = 1, 8 do
      local it = C.items[top + v]
      if it then
        local x, y = 32 + (v - 1) % 4 * 145, 78 + math.floor((v - 1) / 4) * 164; local on = top + v == g.sel
        box(x, y, 138, 156, 16, { 1, 1, 1 }, on and 5 or 2, on and { .25, .7, .3 } or { .82, .75, .92 })
        pic(ICON[it.k], x + 69, y + 42, 64)
        local nm = (it.nm:gsub(" %(boîte de 6%)", ""):gsub(" x%d$", ""):gsub("^Graines ", "Graines\n"))
        if not nm:find("\n") and it.get > 1 then nm = nm .. " x" .. it.get elseif it.get > 1 then nm = nm .. " x" .. it.get end
        local _, l = fonts.s:getWrap(nm, 128); txt(nm, fonts.s, PUR, x + 5, y + 98 - #l * fonts.s:getHeight() / 2, 128)
        if it.unique and inv(it.k) > 0 then tick(x + 69, y + 136, 14)
        else prix(cost(it, 1), x + 69, y + 136, it.pay2 and 24 or 32) end
        if not it.unique and inv(it.k) > 0 then box(x + 92, y + 6, 40, 24, 12, { .88, .96, .86 }); txt(inv(it.k), fonts.s, OK, x + 92, y + 18 - fonts.s:getHeight() / 2, 40) end
      end
    end
  end
  if g.msg then box(30, 410, 580, 48, 14, { 1, .95, .8 }, 2, { .85, .68, .35 }); local f = fonts.m:getWidth(g.msg) <= 560 and fonts.m or fonts.s; local _, l = f:getWrap(g.msg, 560); txt(g.msg, f, PUR, 40, 434 - #l * f:getHeight() / 2, 560)
  else
    local y = 434
    if n > 1 then txt("L1  R1", fonts.m, PUR, 50, y - 14, 90, "left"); txt("rayon", fonts.s, { .5, .4, .6 }, 128, y - 11, 80, "left") end
    DATA.btnBadge(222, y, "A", 16); txt(C.rec and "tout acheter" or "acheter", fonts.m, PUR, 246, y - 14, 160, "left")
    DATA.btnBadge(410, y, "B", 16); txt("sortir", fonts.m, PUR, 434, y - 14, 80, "left")
    box(520, y - 18, 90, 36, 14, { 1, 1, 1 }, 2, { .82, .75, .92 }); pic(ICON.shell, 540, y, 28); txt(inv("shell"), fonts.m, PUR, 556, y - fonts.m:getHeight() / 2, 50)
  end
  local a = g.ask; if not a then return end
  lg.setColor(.1, .05, .2, .55); lg.rectangle("fill", 0, 0, W, H); panel(120, 60, 400, 352)
  local pay = a.it and cost(a.it, a.q) or a.pay
  if a.it then
    pic(ICON[a.it.k], 320, 134, 110); local nm = a.it.nm; txt(nm, fit(nm, 370), PUR, 130, 200, 380)
    if not a.it.unique then arrow(262, 252, -1); arrow(378, 252, 1); txt(a.q, fonts.l, PUR, 280, 252 - fonts.l:getHeight() / 2, 80) else txt("Tu veux l'acheter ?", fonts.m, PUR, 130, 238, 380) end
  else
    pic(a.r.img, 320, 134, 120); txt("Pour ton " .. a.r.nm, fit("Pour ton " .. a.r.nm, 370), PUR, 130, 202, 380)
    local x = 320 - (#a.ach - 1) * 35; for _, e in ipairs(a.ach) do pic(ICON[e[1].k], x, 256, 52); x = x + 70 end
  end
  prix(pay, 320, 316, 36)
  DATA.btnBadge(184, 376, "A", 17); txt("acheter", fonts.m, PUR, 208, 362, 120, "left"); DATA.btnBadge(346, 376, "B", 17); txt("non merci", fonts.m, PUR, 370, 362, 140, "left")
end
BQ.g = function() return g end
return BQ
end
