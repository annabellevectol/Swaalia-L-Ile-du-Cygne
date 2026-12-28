-- Le carnet de Myah (sac, puis X) : quatre pages a completer, un cadeau par page, et le cygne dore quand tout est fini.
-- S.vu[nom] = combien Myah en a pris (poissons, papillons, luciole, fleurs)   S.rare[tresor] = trouve   S.carn[page] = cadeau deja ouvert
return function(T)
  local G, S, OBJ, img = love.graphics, T.S, T.OBJ, T.img
  local C = {}
  local U = "assets/ui/items/"
  local JOUR, LAC = "Il vole le jour. Prends ton filet.", "Pêche encore : il viendra."
  local PAGES = {
    { id = "poissons", n = "Poissons", col = 4, verbe = "pêché", L = {
      { "Poisson-clown", U .. "fish.png" }, { "Poisson-chirurgien", U .. "fish1.png" }, { "Poisson jaune", U .. "fish2.png" }, { "Poisson-papillon", U .. "fish3.png" },
      { "Poisson rose", U .. "fish4.png" }, { "Poisson turquoise", U .. "fish5.png" }, { "Zancle cornu", "assets/ile/p/zancle.png" }, { "Poisson-lune", "assets/ile/p/lune.png" } }, aide = LAC },
    { id = "papillons", n = "Papillons et lucioles", col = 3, verbe = "attrapé", L = {}, aide = JOUR },
    { id = "fleurs", n = "Fleurs", col = 5, verbe = "cueilli", L = {}, aide = "Plante-la (rubrique Nature), puis cueille-la." },
    { id = "tresors", n = "Trésors de la mer", col = 3, L = {}, aide = "Il se cache au fond de la mer. Plonge !" },
  }
  for i, n in ipairs(T.CARTE.papillons_noms) do PAGES[2].L[i] = { n, "assets/ile/p/pap" .. (i - 1) .. ".png", 30 } end
  PAGES[2].L[5] = { "Luciole", U .. "firefly.png", aide = "Elle brille la nuit. Prends ton filet." }
  C.FLEURS = { "Frangipanier rose", "Frangipanier corail", "Frangipanier jaune", "Hibiscus", "Balisier", "Orchidée bleue", "Passiflore", "Oiseau de paradis", "Passiflore grimpante" }   -- dans l'ordre des modeles de « fleur »
  for i, n in ipairs(C.FLEURS) do PAGES[3].L[i] = { n, OBJ.fleur.v[i] } end
  for i, k in ipairs(T.CARTE.rares) do PAGES[4].L[i] = { OBJ[k].n, OBJ[k].v[1], tresor = k } end
  local p, c, info = 1, 1, nil
  local function nombre(e) if e.tresor then return S.rare and S.rare[e.tresor] and 1 or 0 end return S.vu and S.vu[e[1]] or 0 end
  local function trouves(q) local n = 0; for _, e in ipairs(q.L) do if nombre(e) > 0 then n = n + 1 end end return n end
  local function finie(q) return trouves(q) == #q.L end
  local function cadeau(q) return finie(q) and not (S.carn and S.carn[q.id]) end   -- il reste a ouvrir
  C.pages, C.trouves, C.cadeau = PAGES, trouves, cadeau
  function C.fleur(o) return o.k == "fleur" and C.FLEURS[(o.v or 0) % #C.FLEURS + 1] end
  function C.ouvre() p, c, info = 1, 1, nil; for i, q in ipairs(PAGES) do if cadeau(q) then p = i; break end end end
  function C.appui(b)   -- faux : on ferme
    local q = PAGES[p]
    if b == "b" or b == "select" then return false
    elseif b == "l1" or b == "r1" then p = (p - 1 + (b == "r1" and 1 or -1)) % #PAGES + 1; c, info = 1, nil
    elseif b == "right" then c, info = c % #q.L + 1, nil
    elseif b == "left" then c, info = (c - 2) % #q.L + 1, nil
    elseif b == "down" then if c + q.col <= #q.L then c, info = c + q.col, nil end
    elseif b == "up" then if c > q.col then c, info = c - q.col, nil end
    elseif b == "a" and cadeau(q) then
      S.carn = S.carn or {}; S.carn[q.id] = true; S.coq = S.coq + 10; info = "Bravo, Myah !  + [coq]10"
      local tout = true; for _, r in ipairs(PAGES) do tout = tout and S.carn[r.id] end
      if tout then S.sac.t_trophee = 1; info = "+ [coq]10  Et le cygne doré, dans tes trésors !" end
      T.sauver()
    end
    return true
  end

  local ombre, quads = nil, {}
  local function dessineImage(e, x, y, w, h, cache)   -- cache : seulement son ombre
    local im = img(e[2]); if not im then return end; local iw, ih = im:getDimensions(); local q
    if e[3] then iw = iw / e[3]; quads[e[2]] = quads[e[2]] or G.newQuad(iw, 0, iw, ih, im:getDimensions()); q = quads[e[2]] end
    local s = math.min(w / iw, h / ih); G.setColor(1, 1, 1)
    if cache then ombre = ombre or G.newShader("vec4 effect(vec4 c, Image t, vec2 u, vec2 p) { return vec4(0.87, 0.80, 0.67, Texel(t, u).a); }"); G.setShader(ombre) end
    if q then G.draw(im, q, x, y, 0, s, s, iw / 2, ih / 2) else G.draw(im, x, y, 0, s, s, iw / 2, ih / 2) end
    G.setShader()
  end
  local function cadre(x, y, w, h, r, f, l, e) G.setColor(f); G.rectangle("fill", x, y, w, h, r); G.setColor(l); G.setLineWidth(e); G.rectangle("line", x, y, w, h, r) end
  local OR, CREME, ENCRE = { .79, .64, .35 }, { 1, .97, .9 }, { .3, .2, .15 }
  local ICONES = { PAGES[1].L[1], PAGES[2].L[1], PAGES[3].L[4], PAGES[4].L[2] }
  function C.dessin(F, largeur)
    local q = PAGES[p]
    for i, e in ipairs(ICONES) do
      local x, h = 60 + (i - 1) * 92, i == p and 6 or 14; cadre(x, h, 80, 90, 14, i == p and CREME or { .91, .84, .7 }, OR, 3); dessineImage(e, x + 40, h + (i == p and 25 or 20), 40, 28)
      if cadeau(PAGES[i]) then G.setColor(.88, .3, .3); G.circle("fill", x + 68, h + 13, 7) end
    end
    cadre(14, 52, 612, 418, 20, { .7, .57, .8 }, { .47, .35, .59 }, 3); cadre(26, 60, 588, 402, 14, CREME, OR, 3)
    G.setColor(CREME); G.rectangle("fill", 60 + (p - 1) * 92 + 2, 46, 76, 18)
    G.setColor(ENCRE); G.setFont(F.m); G.print(q.n, 46, 70); G.printf(trouves(q) .. " / " .. #q.L, 394, 70, 200, "right")
    local rang = math.ceil(#q.L / q.col); local W, H = 560 / q.col, 248 / rang
    for i, e in ipairs(q.L) do
      local x, y = 40 + W * ((i - 1) % q.col + .5), 108 + H * (math.floor((i - 1) / q.col) + .5); local w, h = math.min(W - 10, 150), H - 10; local n = nombre(e)
      if i == c then cadre(x - w / 2, y - h / 2, w, h, 12, { 1, .94, .77 }, { .93, .7, .24 }, 4) else cadre(x - w / 2, y - h / 2, w, h, 12, { .98, .925, .82 }, { .89, .8, .62 }, 2) end
      dessineImage(e, x, y - 9, w - 34, h - 40, n == 0); G.setColor(ENCRE); G.setFont(F.m)
      if n > 0 then G.setFont(F.s); G.printf(tostring(n), x - w / 2, y + h / 2 - F.s:getHeight() - 3, w - 12, "right") else G.setColor(.55, .42, .28); G.printf("?", x - w / 2, y - 9 - F.m:getHeight() / 2, w, "center") end
    end
    local e = q.L[c]; local n = nombre(e); G.setColor(ENCRE)
    if info or cadeau(q) then
      cadre(40, 366, 560, 48, 12, { .91, .855, .955 }, { .7, .57, .8 }, 2); G.setColor(ENCRE); G.setFont(F.s); G.printf(info or "Bravo, la page est finie ! Un cadeau t'attend.", 40, 380, 560, "center")
    else
      G.setFont(F.m); G.printf(n > 0 and T.maj(e[1]) or "?", 40, 356, 560, "center"); G.setFont(F.s)
      G.printf(n == 0 and (e.aide or q.aide) or q.verbe and "Tu en as " .. q.verbe .. " " .. n .. "." or "C'est dans ton carnet !", 40, 388, 560, "center")
    end
    G.setFont(F.s); G.printf((cadeau(q) and "A : ouvrir le cadeau   " or "") .. "L1/R1 : page   B : fermer", 40, 428, 560, "center"); G.setColor(1, 1, 1)
  end
  return C
end
