-- L'ile Koala comme sur le web : maisons, habitants, plantes et tisane,
-- plats demandes contre un tresor, boutique de Koki, cuisine de Nuna,
-- jardiniere de Tomba (aloe vera), et la montee animee des echelles.
return function(G)
local DATA, D2, img, fonts = G.DATA, G.D2, G.img, G.fonts
local lg = love.graphics
local KO = {}
DATA.KO = KO
local Z = require("koazones")
local PUR = { 0.29, 0.16, 0.48 }
local function dist(a, b, c, d) return math.sqrt((a - c) ^ 2 + (b - d) ^ 2) end
local function inv(k) return G.S().inv[k] or 0 end
local function st()   -- etat garde dans la sauvegarde
  local S = G.S()
  if type(S.kob) ~= "table" then S.kob = {} end
  local k = S.kob
  k.q = k.q or 0
  for _, n in ipairs({ "pl", "koa", "met", "req" }) do if type(k[n]) ~= "table" then k[n] = {} end end
  return k
end
KO.st = st

-- ---------- maisons ----------
local PL = {
  { id = "kdisp", name = "Le Dispensaire", lab = "A : entrer dans\nle dispensaire", img = "disp", W = 1375, H = 768, K = 3.6, exit = { 1012, 712 }, spot = { 495, 392 }, hl = { 527, 342 }, inP = { 1000, 678 }, out = { 495, 412 } },
  { id = "kmk1", name = "La Maison d'Okaï", lab = "A : entrer dans\nla maison d'Okaï", img = "mk1", W = 896, H = 1200, K = 3.6, exit = { 610, 760 }, spot = { 262, 312 }, hl = { 285, 266 }, inP = { 610, 782 }, out = { 262, 326 } },
  { id = "kmk3", name = "Chez Tomba, le jardinier", lab = "A : entrer chez Tomba", img = "mk3", W = 765, H = 1024, K = 3.4, exit = { 400, 928 }, spot = { 1038, 578 }, hl = { 1046, 534 }, inP = { 432, 902 }, out = { 1028, 592 } },
  { id = "kmk4", name = "Le Phare", lab = "A : aller au phare", img = "phare", W = 925, H = 1024, K = 3.4, exit = { 120, 738 }, spot = { 1140, 152 }, hl = { 1140, 118 }, inP = { 190, 745 }, out = { 1092, 162 } },
  { id = "kmk5", name = "La Boutique de Koki", lab = "A : entrer dans\nla boutique de Koki", img = "boutique", W = 1296, H = 829, K = 5, exit = { 905, 462 }, spot = { 440, 514 }, hl = { 415, 470 }, inP = { 880, 520 }, out = { 395, 590 } },
  { id = "kmk2", name = "La Maison dans l'Arbre", lab = "A : monter chez Nuna", img = "mk2", W = 1375, H = 768, K = 3.6, exit = { 1050, 700 }, spot = { 908, 165 }, hl = { 900, 132 }, inP = { 1040, 695 }, out = { 930, 166 } },
}
KO.PL = PL
for _, p in ipairs(PL) do
  local z = Z[p.id]
  DATA.houses[#DATA.houses + 1] = { id = p.id, name = p.name, sub = true, kob = p, r = 8, charScale = p.id == "kmk5" and 1.2 or 1,
    door = p.spot, exit = p.out, img = "assets/koa/" .. p.img .. ".jpg", W = p.W, H = p.H, K = p.K,
    floor = z.floor, sexit = p.exit, entry = p.inP }
  D2.inside[p.id] = { blocks = z.blocks, blocks1 = z.blocks1, f1 = z.f1, ladder = z.ladder }
  local sp = {}
  if z.ladder then
    local a, b = z.ladder[1], z.ladder[2]
    sp[1] = { x = a[1], y = a[2] + 6, hx = a[1], hy = a[2] - 30, hr = 18, label = "A : monter à l'étage", act = "ladderUp" }
    sp[2] = { x = b[1], y = b[2] + 8, hx = b[1], hy = b[2] + 18, hr = 18, up = true, label = "A : descendre", act = "ladderDown" }
  end
  if p.id == "kmk2" then sp[#sp + 1] = { x = 975, y = 632, hx = 1050, hy = 560, hr = 22, label = "A : cuisiner chez Nuna", act = "kobCook" } end
  if p.id == "kmk4" then sp[#sp + 1] = { x = 480, y = 755, hx = 478, hy = 640, hr = 24, label = "A : regarder au loin", act = "kobPhare" } end
  G.SPOTS[p.id] = sp
  local L = G.SPOTS.kobhak
  L[#L + 1] = { x = p.spot[1], y = p.spot[2], hx = p.hl[1], hy = p.hl[2], hr = 11, label = p.lab, act = "kobIn", p = p }
end
do local L = G.SPOTS.kobhak
  L[#L + 1] = { x = 655, y = 455, hx = 690, hy = 418, hr = 14, label = "A : la jardinière de Tomba", act = "kobGarden" }
end
local function setPlaceAt(h, x, y, up, dir)
  h.up = up or false
  G.setPlace(h)
  local p = G.player
  p.x, p.y = G.unstickInside(h, h.up, x, y); p.dir = dir or "down"; p.moving = false
  if h.id == "kobhak" then h.name = DATA.kobZoneName(p.x, p.y) end
  G.showInside(h)
end
function KO.enter(p)
  G.goTo(function() setPlaceAt(G.houseById(p.id), p.inP[1], p.inP[2], false, p.id == "kmk5" and "down" or "up"); G.saveGame() end)
end
function KO.leave(h)
  local p = h.kob
  G.goTo(function() setPlaceAt(G.houseById("kobhak"), p.out[1], p.out[2], false, "down"); G.saveGame() end)
end

-- ---------- plantes de la tisane ----------
local PLT = {
  { k = "euca", n = "Eucalyptus argenté", x = 693, y = 326, d = "Ses feuilles argentées font du bien quand on tousse." },
  { k = "baies", n = "Baies roses", x = 188, y = 346, d = "Petites et sucrées, pleines de vitamines pour reprendre des forces." },
  { k = "miel", n = "Fleur de miel", x = 545, y = 452, d = "Elle adoucit la gorge, comme un bonbon." },
  { k = "mousse", n = "Mousse douce", x = 824, y = 455, d = "Douce comme un nuage, elle apaise le nez qui coule." },
  { k = "racine", n = "Racine tendre", x = 205, y = 303, d = "Elle réchauffe le ventre des petits koalas." },
  { k = "coq", n = "Coquillage rose", x = 500, y = 590, d = "Un trésor de la plage : il rend la tisane toute rose." },
}
KO.PLT = PLT
for i, p in ipairs(PLT) do
  p.i = i - 1
  local L = G.SPOTS.kobhak
  L[#L + 1] = { x = p.x, y = p.y + 6, hx = p.x, hy = p.y - 8, hr = 10, act = "kobPlant", p = p,
    label = "A : " .. p.n, off = function() return st().pl[p.k] end }
end
local function nPl() local n = 0; for _, p in ipairs(PLT) do if st().pl[p.k] then n = n + 1 end end return n end
local function missing()
  local t = {}
  for _, p in ipairs(PLT) do if not st().pl[p.k] then t[#t + 1] = p.n:sub(1, 1):lower() .. p.n:sub(2) end end
  return table.concat(t, ", ")
end

-- ---------- habitants ----------
local HGT = { okai = 63, bimba = 58, tobi = 41, maia = 58, tomba = 60, koki = 63, nuna = 58, kev = 42, zuki = 30, lumi = 28, mini = 19 }
local CW = { okai = 89, bimba = 75, tobi = 96, maia = 72, tomba = 95, koki = 72, nuna = 95, kev = 77, zuki = 58, lumi = 72, mini = 72 }
local NL = {
  { k = "bimba", house = "kobhak", wp = { { 880, 478 } } },
  { k = "tobi", house = "kobhak", wp = { { 630, 605 }, { 648, 614 }, { 614, 600 }, { 640, 622 } } },
  { k = "okai", house = "kobhak", wp = { { 556, 424 }, { 566, 430 }, { 548, 430 } } },
  { k = "zuki", house = "kobhak", ko = true, wp = { { 862, 494 } } },
  { k = "lumi", house = "kobhak", ko = true, wp = { { 918, 492 } } },
  { k = "mini", house = "kobhak", ko = true, wp = { { 891, 512 } } },
  { k = "maia", house = "kdisp", wp = { { 735, 565 }, { 770, 585 }, { 700, 560 }, { 745, 590 } } },
  { k = "kev", house = "kmk1", wp = { { 300, 900 }, { 345, 925 }, { 275, 885 }, { 330, 880 } } },
  { k = "tomba", house = "kmk3", wp = { { 350, 700 }, { 385, 722 }, { 322, 690 } } },
  { k = "koki", house = "kmk5", wp = { { 900, 590 }, { 860, 560 }, { 930, 600 } } },
  { k = "nuna", house = "kmk2", wp = { { 700, 678 }, { 640, 688 }, { 760, 684 } } },
}
KO.NL = NL
local WHO = { maia = "Docteur Tarah", okai = "Okaï", bimba = "Bimba", tobi = "Kobi", tomba = "Tomba", koki = "Koki",
  nuna = "Nuna", kev = "Mako", zuki = "Zuki", lumi = "Lumi", mini = "Mini" }
for i, o in ipairs(NL) do
  o.x, o.y = o.wp[1][1], o.wp[1][2]; o.wi, o.wait, o.t, o.ph = 1, 2 + i * 0.7, 0, i * 0.37
  o.row, o.flip = 0, false
  o.d = { k = "kob_" .. o.k, who = WHO[o.k] }
end
local TALK = {
  maia = { { "Bonjour ! Tu es Myah, la petite fille de l'île du Cygne ? Zyno nous avait prévenus !", "Je suis le docteur Tarah. Les koalas de l'île ont attrapé un gros rhume : ils éternuent, ils ont sommeil et n'ont plus très faim.", "Pas d'inquiétude, on sait les soigner. Mais il nous manque des plantes pour préparer les remèdes.", "Tu veux bien nous aider à les chercher ? Va voir Okaï, il connaît toutes les plantes de l'île !" },
    { "Merci, Myah. Grâce à toi, les koalas vont très bien !" } },
  okai = { { "Ho ho ! Une visiteuse ! Je suis Okaï, le gardien de l'île.", "Pour guérir les koalas, il faut de l'eucalyptus argenté, de la fleur de miel, de la mousse douce, des baies roses, une racine tendre et un coquillage rose sur la plage.", "Tu en trouveras un peu partout sur l'île. Ouvre l'œil !" },
    { "Tu as l'œil, petite. Tu connais maintenant toutes les plantes de l'île !" } },
  bimba = { { "Chut... Mini, le bébé koala, vient de s'endormir dans mes bras.", "Il tousse un peu, le pauvre. Mais je m'occupe bien de lui !" }, { "Mini a bien dormi. Il va déjà un peu mieux." } },
  tobi = { { "Salut ! Moi, c'est Kobi. J'aide à ramasser les feuilles.", "Les koalas adorent l'eucalyptus. Moi, je préfère courir après les papillons !" }, { "Si tu vois un papillon, ne le dis pas à Okaï !" } },
  kev = { { "Oh ! Bonjour ! Je suis Mako, le petit-fils d'Okaï.", "Papi Okaï m'apprend le nom de toutes les plantes de l'île. Je les dessine dans mon cahier !", "Quand les koalas iront mieux, on ira tous pique-niquer sur la plage." }, { "Papi dit que tu es très courageuse." }, { "Tu veux voir mon dessin d'eucalyptus ? Il est un peu tordu, hihi." } },
  tomba = { { "Bonjour, petite ! Moi, c'est Tomba, le jardinier de l'île.", "Ici, je range mes outils et mes graines. Le jardin à côté du dispensaire, c'est moi qui m'en occupe.", "Les koalas adorent l'eucalyptus. Moi, j'adore les regarder grandir !" }, { "Attention à ma brouette, hein ? Ha ha !" }, { "Si tu trouves de la mousse douce, cueille-la tout doucement." } },
  koki = { { "Bienvenue à la boutique Koala Isle ! Je suis Koki.", "Regarde mes koalas en peluche. Celui-ci est timide, il dort dans mes bras." }, { "Prends ton temps, regarde bien partout !" }, { "J'adore les coquillages roses. Si tu en trouves, pense à moi." } },
  nuna = { { "Chut... doucement. Je suis Nuna. Je veille sur l'île quand le soleil se couche.", "Regarde par la fenêtre : on voit toute la mer d'ici.", "Ma cuisinière est à toi : j'ai trois recettes de l'île à t'apprendre !" }, { "Tu as de bons yeux pour une petite aventurière !" }, { "La lune sera belle ce soir." } },
  zuki = { { "Atchoum ! Oh, pardon... Bonjour, petite.", "Je suis Zuki. Nous avons tous un gros rhume, ici.", "Une tisane bien chaude nous ferait du bien. Les soigneurs savent quoi faire." }, { "Atchoum ! Merci d'être venue nous voir." }, { "Rien de tel qu'un peu de compagnie pour se sentir mieux." } },
  lumi = { { "Chuuut... Mini vient de s'endormir.", "Moi, c'est Lumi. Tu es la visiteuse dont tout le monde parle ?", "Tu veux bien nous aider ? Merci, c'est gentil." }, { "Atchoum ! Doucement, mon petit rhume est têtu." }, { "Les feuilles d'eucalyptus sentent bon, mais ça ne suffit pas." } },
  mini = { { "Atchoum ! Hihi...", "Je suis Mini. J'ai le nez tout rouge, regarde !", "Tu me fais un câlin ? Doucement, hein." }, { "Mon nez coule... mais je suis content." }, { "Tu reviens vite avec la tisane ?" } },
}
local WELL = { zuki = "Plus d'atchoum ! Merci, Myah, tu es une vraie vétérinaire !",
  lumi = "Je respire enfin ! Merci pour la bonne tisane.", mini = "Hihi ! Mon nez n'est plus rouge ! Merci !" }
local REQ = { okai = "soupe", koki = "gmangue", maia = "gmiel", bimba = "gbanane", tobi = "barra", tomba = "papi", nuna = "tipaiki", kev = "gbanane" }
DATA.KBT = {   -- tresors des habitants de l'ile Koala
  { id = "kbt_okai", n = "Boussole d'Okaï", img = "assets/koa/kbt_okai.png" },
  { id = "kbt_koki", n = "Feuille dorée", img = "assets/koa/kbt_koki.png" },
  { id = "kbt_tomba", n = "Graine géante", img = "assets/koa/kbt_tomba.png" },
  { id = "kbt_maia", n = "Stétho doré", img = "assets/koa/kbt_maia.png" },
  { id = "kbt_bimba", n = "Petit koala", img = "assets/koa/kbt_bimba.png" },
  { id = "kbt_tobi", n = "Papillon bleu", img = "assets/koa/kbt_tobi.png" },
  { id = "kbt_nuna", n = "Lanterne étoilée", img = "assets/koa/kbt_nuna.png" },
  { id = "kbt_kev", n = "Herbier de Mako", img = "assets/koa/kbt_kev.png" },
}
local UN = { soupe = "une Uja-Jiji", gmangue = "un Maïmaïa", gbanane = "un Maïbuï", tipaiki = "un Tipa Iki", gmiel = "un gâteau doré au miel", barra = "un Barra-Grill", papi = "une papillote des récifs" }
local function kbt(k) for _, t in ipairs(DATA.KBT) do if t.id == "kbt_" .. k then return t end end end
local function healed() local k = st().koa; return k.zuki and k.lumi and k.mini end
local function lines(k)   -- premiere rencontre, puis petites phrases a tour de role
  local s, T = st(), TALK[k]
  if not s.met[k] then s.met[k] = 1; return T[1] end
  s.met[k] = s.met[k] + 1
  return T[2 + (s.met[k] % (#T - 1))]
end
local function join(a, b) local t = {}; for _, x in ipairs(a) do t[#t + 1] = x end for _, x in ipairs(b) do t[#t + 1] = x end return t end

local function koalaTalk(o)
  local s, k = st(), o.k
  if s.koa[k] then G.openDialog(o.d.who, { WELL[k] }); return end
  if s.q == 2 then
    G.openDialog(o.d.who, { "Atchoum ! Oh, une tisane bien chaude ? Pour moi ?" }, function()
      s.koa[k] = true; G.tone(4)
      if healed() then
        s.q = 3; G.give("shell", 5); G.saveGame()
        G.openDialog(o.d.who, { WELL[k], "Toute la famille est guérie ! Tiens, cinq beaux coquillages pour te remercier." }, function() DATA.got("shell", 5) end)
      else G.saveGame(); G.openDialog(o.d.who, { WELL[k] }) end
    end)
    return
  end
  G.openDialog(o.d.who, lines(k)); G.saveGame()
end
-- plat demande par chaque habitant, une fois les koalas gueris (web)
local function dishTalk(o, after)
  local s, k = st(), o.k
  local dish, t, C = REQ[k], kbt(k), DATA.collState()
  if s.q < 3 or not dish or C.tre[t.id] then return false end
  if inv(dish) > 0 then
    G.openDialog(o.d.who, { "Oh ! Tu m'apportes " .. UN[dish] .. " ? Merci, Myah, ça sent si bon !" }, nil, { "Donner " .. G.ITEM[dish], "Pas maintenant" }, function(i)
      if i == 1 and inv(dish) > 0 then
        G.S().inv[dish] = inv(dish) - 1; C.tre[t.id] = true; s.req[k] = nil; G.saveGame(); G.tone(4)
        G.openDialog(o.d.who, { "Tiens, en échange : " .. t.n .. " ! Il est dans ton carnet nature, avec les trésors koalas." })
      elseif after then after() end
    end)
    return true
  end
  if not s.req[k] then
    s.req[k] = 1; G.saveGame()
    G.openDialog(o.d.who, { "Dis, Myah… J'ai très envie d'" .. UN[dish] .. ". Si tu m'en cuisines, je te donnerai un trésor !" }, after)
    return true
  end
  return false
end
local KOKI = { { nm = "Île Koala", items = {
  { k = "riz", nm = "Sac de riz blanc", pay = "shell", n = 1, get = 1 },
  { k = "laitcoco", nm = "Lait de coco", pay = "shell", n = 1, get = 1 },
  { k = "citron", nm = "Citron vert", pay = "shell", n = 1, get = 1 },
  { k = "citronnelle", nm = "Citronnelle x2", pay = "shell", n = 1, get = 2 },
  { k = "mielj", nm = "Pot de miel", pay = "shell", n = 2, get = 1 },
} } }
function KO.shop() DATA.openShop(KOKI, "Boutique de Koki") end
local function menu(o, hello, opts)
  local ch = {}
  for _, e in ipairs(opts) do ch[#ch + 1] = e[1] end
  ch[#ch + 1] = "Au revoir"
  G.openDialog(o.d.who, { hello }, nil, ch, function(i) if opts[i] then opts[i][2]() end end)
end
function KO.talk(o)
  local p = G.player
  p.dir = (math.abs(o.x - p.x) > math.abs(o.y - p.y)) and (o.x > p.x and "right" or "left") or (o.y > p.y and "down" or "up")
  if o.ko then koalaTalk(o); return end
  local s, k = st(), o.k
  local function chat() G.openDialog(o.d.who, lines(k)); G.saveGame() end
  if k == "maia" and s.q < 3 then
    if s.q == 0 then
      s.q = 1; s.met.maia = 1; G.saveGame()
      G.openDialog(o.d.who, nPl() < 6 and TALK.maia[1] or join({ TALK.maia[1][1], TALK.maia[1][2] }, { "Oh, tu as déjà trouvé toutes les plantes ? Reviens me parler, je prépare la tisane !" })); return
    end
    if s.q == 1 and nPl() < 6 then
      G.openDialog(o.d.who, { "Merci d'être là, Myah. Avec ton aide, les koalas vont vite guérir !", "Il nous manque encore : " .. missing() .. "." }); return
    end
    if s.q == 1 then
      s.q = 2; G.saveGame(); G.tone(4)
      G.openDialog(o.d.who, { "Tu as trouvé toutes les plantes ! Bravo, Myah !", "Et voilà : une bonne tisane bien chaude pour chacun.", "Va vite la donner à Zuki, Lumi et Mini. Ils sont près du grand eucalyptus." }); return
    end
    G.openDialog(o.d.who, { "La tisane est prête ! Zuki, Lumi et Mini t'attendent près du grand eucalyptus." }); return
  end
  if k == "okai" and s.met.okai and s.q < 2 and nPl() < 6 then
    G.openDialog(o.d.who, { "Il te reste à trouver : " .. missing() .. ".", "Regarde la carte de l'île dans le menu : les plantes y sont dessinées !" }); return
  end
  if not s.met[k] and k ~= "tomba" then chat(); return end
  if k == "koki" then
    if dishTalk(o, KO.shop) then return end
    menu(o, "Bienvenue ! Que veux-tu faire ?", { { "Faire des achats", KO.shop }, { "Discuter", chat } }); return
  end
  if k == "tomba" then
    if not s.seeds or (inv("sd_patate") == 0 and inv("sd_citronnelle") == 0) then
      local L = s.met.tomba and {} or TALK.tomba[1]
      s.met.tomba = s.met.tomba or 1; s.seeds = true
      G.openDialog(o.d.who, join(L, { "Tiens, voici des graines de l'île pour ma jardinière : patate violette et citronnelle. Cinq de chaque !" }), function()
        G.give("sd_patate", 5); G.give("sd_citronnelle", 5); DATA.got("sd_patate", 5); DATA.got("sd_citronnelle", 5); G.saveGame()
      end); return
    end
    if dishTalk(o) then return end
    if inv("citronnelle") >= 2 then
      menu(o, "Oh, de la citronnelle ! Contre deux, je te donne un sachet de graines d'aloe vera.", {
        { "Échanger 2 citronnelles", function()
          G.S().inv.citronnelle = inv("citronnelle") - 2; G.give("sd_aloe", 5); s.aloe = true; G.saveGame(); G.tone(4); DATA.got("sd_aloe", 5)
        end }, { "Discuter", chat } }); return
    end
    chat(); return
  end
  if k == "nuna" then
    if dishTalk(o) then return end
    menu(o, "Tu veux cuisiner avec moi ?", { { "Cuisiner", function() G.startKitchen("nuna") end }, { "Discuter", chat } }); return
  end
  if dishTalk(o) then return end
  if k == "bimba" and healed() then G.openDialog(o.d.who, { "Mini dort sans tousser, maintenant. Merci, Myah !" }); return end
  chat()
end
-- l'aloe vera soulage les coups de soleil : Lulia en a besoin (web)
function KO.aloe(o, again)
  if o.d.k ~= "soigneuse" or inv("aloe") < 1 then return false end
  G.openDialog(o.d.who, { "Oh, une feuille d'aloe vera ! Son gel frais soulage les coups de soleil.", "Tu m'en donnes une pour le poste de soin ?" }, nil, { "Oui, tiens !", "Pas maintenant" }, function(i)
    if i == 1 then
      G.S().inv.aloe = inv("aloe") - 1; G.give("shell", 2); G.saveGame(); G.tone(4)
      G.openDialog(o.d.who, { "Merci, Myah ! Voilà deux coquillages pour toi." }, function() DATA.got("shell", 2) end)
    else again() end
  end)
  return true
end

function KO.near(maxd)
  local place, p = G.place(), G.player
  if not place or place.up then return nil, maxd end
  local best, bd
  for _, o in ipairs(NL) do
    if o.house == place.id and not o.abed then
      local d = dist(o.x, o.y, p.x, p.y)
      if d < maxd then best, bd, maxd = o, d, d end
    end
  end
  return best, bd or maxd
end
function KO.blocks(x, y, k)
  local place, p = G.place(), G.player
  if not place or place.up then return false end
  local r = 8 * k
  for _, o in ipairs(NL) do
    if not o.abed and o.house == place.id and dist(o.x, o.y, x, y) < r and dist(o.x, o.y, p.x, p.y) >= r - 0.5 then return true end
  end
  return false
end
-- Dehors, dans la journee : Okai et Bimba cueillent, Kobi et Mako pechent.
-- { geste, x, y, cote, bouchon } : endroits choisis sur le decor, en ligne droite depuis leur coin.
local GEST = {
  okai = { { "fleur", 606, 452, -1 }, { "fleur", 584, 424, 1 } },
  bimba = { { "fleur", 838, 454, -1 }, { "fleur", 908, 534, 1 } },
  tobi = { { "peche", 466, 632, -1, 420, 652 }, { "fleur", 578, 534, 1 } },
  kev = { { "peche", 800, 636, 1, 850, 660 }, { "peche", 520, 656, -1, 470, 684 } },
}
KO.GEST = GEST
local function gestStop(o) o.ac = nil; o.acW = 12 + (o.t * 11 % 14); o.wait = 2 end
local function gest(o, dt, near)   -- vrai tant qu'il est occupe
  local L, c = GEST[o.k], o.ac
  if not L or o.house ~= "kobhak" then o.ac = nil; return false end
  if not c then
    o.acW = (o.acW or 3 + o.ph * 5) - dt
    if o.acW > 0 or near or DATA.clock > 385 or o.moving then return false end
    o.acI = (o.acI or 0) % #L + 1; local g = L[o.acI]
    o.ac = { t = g[1], x = g[2], y = g[3], f = g[4], ex = g[5], ey = g[6], len = 20 + (o.t * 7 % 12) }
    DATA.preload("assets/anim/k_" .. o.k .. "_" .. g[1] .. ".png"); return true
  end
  if DATA.clock > 415 then gestStop(o); return false end
  if c.on then c.T = c.T + dt; o.row = 0; if c.T > c.len then gestStop(o) end; return true end
  if near then o.row = 0; return true end
  local dx, dy = c.x - o.x, c.y - o.y; local d = math.sqrt(dx * dx + dy * dy)
  if d < 1.5 then c.on, c.T = true, 0; return true end
  local v = math.min(d, 8 * 1.4 * dt)
  o.x, o.y, o.moving = o.x + dx / d * v, o.y + dy / d * v, true
  if math.abs(dx) > math.abs(dy) * 0.7 then o.row = 1; o.flip = (dx < 0) ~= (o.k == "tobi") else o.row, o.flip = dy > 0 and 0 or 2, false end
  return true
end
function KO.sort(place)   -- Mako rejoint la plage en journee ; il change de lieu seulement quand Myah n'est ni ici ni la
  for _, o in ipairs(NL) do
    if o.k == "kev" and not o.abed then
      local want = DATA.clock > 60 and DATA.clock < 400 and "kobhak" or "kmk1"
      if o.house ~= want and not (place and (place.id == "kobhak" or place.id == "kmk1")) then
        o.house, o.ac = want, nil
        o.wp = want == "kmk1" and { { 300, 900 }, { 345, 925 }, { 275, 885 }, { 330, 880 } } or { { 720, 618 }, { 742, 626 }, { 700, 626 } }
        o.wi, o.x, o.y, o.wait = 1, o.wp[1][1], o.wp[1][2], 2
      end
    end
  end
end
function KO.update(dt)
  local place, p = G.place(), G.player
  if not place then return end
  for _, o in ipairs(NL) do
    if o.house == place.id and not o.abed then
      o.t = o.t + dt
      local near = dist(o.x, o.y, p.x, p.y) < 26 * place.K
      o.moving = false
      if gest(o, dt, near) then
      elseif near then
        o.row = 0; o.wait = math.max(o.wait, 1.5)
      elseif #o.wp > 1 or GEST[o.k] and place.id == "kobhak" then
        if o.wait > 0 then o.wait = o.wait - dt; o.row = 0
        else
          local w = o.wp[o.wi]; local dx, dy = w[1] - o.x, w[2] - o.y; local d = math.sqrt(dx * dx + dy * dy)
          if d < 2 then o.wi = o.wi % #o.wp + 1; o.wait = 3 + (o.t * 7 % 4)
          else
            local v = math.min(d, 8 * place.K * dt)
            o.x, o.y, o.moving = o.x + dx / d * v, o.y + dy / d * v, true
            if math.abs(dx) > math.abs(dy) * 0.7 then o.row = 1; o.flip = (dx < 0) ~= (o.k == "tobi")
            else o.row, o.flip = dy > 0 and 0 or 2, false end
          end
        end
      end
    end
  end
end
local quads = {}
local function quad(im, key, x, y, w, h)
  if not quads[key] then quads[key] = lg.newQuad(x, y, w, h, im:getDimensions()) end
  return quads[key]
end
local function drawOne(o, K)
  local im = img("assets/koa/" .. o.k .. ".png"); if not im then return end
  local hgt = HGT[o.k] * K / 1.4 * (o.house == "kmk5" and 1.2 or 1)
  if o.ac and o.ac.on and not G.talking(o) and DATA.AN.paint("k_" .. o.k, o.ac, o.x, o.y, hgt, 1.6) then return end
  local cw, ch, row, fr, body
  if o.ko then
    cw, ch, body = CW[o.k], 74, 72
    row, fr = st().koa[o.k] and 1 or 0, math.floor(love.timer.getTime() * 5 + o.ph * 10) % 10
  else
    cw, ch, body = CW[o.k], 126, 124
    row, fr = o.row, o.moving and math.floor(o.t * 7) % 10 or 0
  end
  lg.setColor(0, 0, 0, 0.2); lg.ellipse("fill", o.x, o.y, hgt * 0.24, hgt * 0.055); lg.setColor(1, 1, 1)
  local sc = hgt / body
  local q = quad(im, o.k .. row .. "_" .. fr, fr * cw, row * ch, cw, ch)
  lg.draw(im, q, o.x, o.y + 2 * sc, 0, sc * ((row == 1 and not o.ko and o.flip) and -1 or 1), sc, cw / 2, ch)
end
local meshes = {}
local function occMesh(place, e, im)   -- meuble redecoupe dans le decor, sans stencil
  if not e.tris then e.tris = love.math.triangulate(e.pts) end
  if not meshes[e] then
    local v = {}
    for _, t in ipairs(e.tris) do
      for i = 1, 5, 2 do v[#v + 1] = { t[i], t[i + 1], t[i] / place.W, t[i + 1] / place.H } end
    end
    meshes[e] = lg.newMesh(v, "triangles", "static")
    meshes[e]:setTexture(im)
  end
  return meshes[e]
end
function KO.addDraw(list)
  local place = G.place()
  for _, o in ipairs(NL) do
    if o.house == place.id and not o.abed then list[#list + 1] = { y = o.y, f = function() drawOne(o, place.K) end } end
  end
  if place.id == "kobhak" then
    local im, s = img("assets/koa/plantes.png"), st()
    if im then
      for _, p in ipairs(PLT) do
        if not s.pl[p.k] then
          list[#list + 1] = { y = p.y, f = function()
            local h = p.k == "mousse" and 22 or 28
            lg.setColor(1, 1, 1); lg.draw(im, quad(im, "pl" .. p.i, p.i * 64, 0, 64, 64), p.x, p.y, 0, h / 64, h / 64, 32, 60)
          end }
        end
      end
    end
  elseif place.kob then
    local bg = img(place.img)
    if bg then
      for _, e in ipairs(Z[place.id].occ) do
        if e.up == (place.up or false) then
          list[#list + 1] = { y = e.base, f = function() lg.setColor(1, 1, 1); lg.draw(occMesh(place, e, bg)) end }
        end
      end
    end
  end
end

-- ---------- interactions ----------
function KO.spot(sp)
  if sp.act == "kobIn" then
    if DATA.DO.ferme(sp.p.id) then G.say(DATA.DO.ferme(sp.p.id), 4)
    elseif not DATA.rangeTool("avant d'entrer.") then G.askConfirm("Entrer : " .. sp.p.name .. " ?", function() KO.enter(sp.p) end) end
  elseif sp.act == "kobPlant" then
    local s, p = st(), sp.p
    s.pl[p.k] = true; G.saveGame(); G.tone(3)
    local n = nPl()
    G.openDialog(p.n, { p.d, n < 6 and ("Plantes pour la tisane : " .. n .. " sur 6.") or "Tu as les six plantes ! Apporte-les au docteur Tarah, au dispensaire." })
  elseif sp.act == "kobGarden" then G.WAVE.gardenOpen(true)
  elseif sp.act == "kobCook" then G.startKitchen("nuna")
  elseif sp.act == "kobPhare" then G.openDialog("Le phare", { "D'ici, on voit toute l'île Koala et la mer, à perte de vue.", "La nuit, sa lumière guide les bateaux jusqu'au ponton." })
  else return false end
  return true
end

-- ---------- carte et bloc-notes ----------
function KO.map(toMap)
  local s, im = st(), img("assets/koa/plantes.png")
  if im and s.q < 2 then
    for _, p in ipairs(PLT) do
      if not s.pl[p.k] then
        local x, y = toMap(p.x, p.y)
        lg.setColor(1, 1, 1, 0.85); lg.circle("fill", x, y - 6, 14); lg.setColor(1, 1, 1); lg.draw(im, quad(im, "pl" .. p.i, p.i * 64, 0, 64, 64), x, y, 0, 0.42, 0.42, 32, 44)
      end
    end
  end
end
function KO.notes(rows)   -- jamais obligatoire : seulement si Myah a commence
  local s = st()
  if s.q == 1 then rows[#rows + 1] = { title = "Les koalas enrhumés", needs = {}, text = "Plantes : " .. nPl() .. " sur 6." .. (nPl() == 6 and " Va voir Tarah !" or "") }
  elseif s.q == 2 then rows[#rows + 1] = { title = "La tisane des koalas", needs = {}, text = "Pour Zuki, Lumi et Mini." } end
  for _, o in ipairs(NL) do
    if s.req[o.k] then local d = REQ[o.k]; rows[#rows + 1] = { title = WHO[o.k] .. " : " .. G.ITEM[d], needs = { { d, math.min(1, inv(d)), 1 } } } end
  end
end

-- ---------- echelles : Myah grimpe pour de vrai, comme sur le web ----------
function KO.climb(h, L, up)
  local p = G.player
  local a, b = { L[1][1], L[1][2] + 6 }, { L[2][1], L[2][2] + 8 }
  if not up then a, b = b, a end
  p.moving = false
  DATA.climb = { h = h, up = up, sx = p.x, sy = p.y, a = a, b = b, t = 0, g = 0.25,
    dur = math.max(0.9, math.abs(a[2] - b[2]) / (150 * h.K / 3.5)) }
end
function KO.climbUpdate(dt)
  local c, p = DATA.climb, G.player
  if not c then return end
  c.t = c.t + dt
  if G.place() ~= c.h then DATA.climb = nil; return end
  if c.t < c.g then
    local u = c.t / c.g; p.x, p.y = c.sx + (c.a[1] - c.sx) * u, c.sy + (c.a[2] - c.sy) * u; p.dir = "up"; return
  end
  local u = math.min(1, (c.t - c.g) / c.dur)
  p.x, p.y = c.a[1] + (c.b[1] - c.a[1]) * u, c.a[2] + (c.b[2] - c.a[2]) * u
  if u > 0.5 then c.h.up = c.up end
  if u >= 1 then
    DATA.climb = nil; p.dir = c.up and "up" or "down"; p.moving = false
    p.x, p.y = G.unstickInside(c.h, c.up, p.x, p.y); G.saveGame()
  end
end
function KO.climbFrame()
  local c = DATA.climb
  local i = math.floor(math.max(0, c.t - c.g) * 9) % 12
  return "climb", "up" .. (c.up and i + 1 or 12 - i)
end
return KO
end
