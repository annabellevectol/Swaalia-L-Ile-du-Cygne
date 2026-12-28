-- Les enfants des autres iles (Nijan, Lila, Romi, Kobi, Mako) et le telephone de Myah (Select, puis Y).
-- On les appelle pour la pyjama party, comme Coco, Coraline et Sana quand ils vivent sur l'ile : 3 invites en tout (soiree.lua).
return function(T)
  local G, S, img, F = love.graphics, T.S, T.img, T.F
  local W3 = require("npcwalk")
  local A = {}
  local FI = { bleu = { n = "Nijan", h = .83, s = "frere", oui = "Une pyjama party ? OUIIII ! Je prends mon doudou !", mot = { "On fait quoi maintenant, Myah ?", "Je ne suis même pas fatigué !" }, allo = "Allô ? C'est Nijan ! Tu m'appelles, moi ?" },
    lila = { n = "Lila", h = .9, s = "lila", oui = "Génial ! J'apporte ma lampe et des histoires mystérieuses.", mot = { "Je connais une histoire de trésor. Je la raconterai ce soir.", "Tu as entendu ? Une chouette !" }, allo = "Allô, Myah ? J'étais en train de lire !" },
    romi = { n = "Romi", h = .95, s = "romi", oui = "Trop cool ! Je prends mon pyjama préféré.", mot = { "Elle est trop bien, ta soirée !", "On se couche tard, hein ?" }, allo = "Yo Myah ! Ça va ?" },
    k_tobi = { n = "Kobi", h = .79, k = "tobi", c = 96, oui = "Youpi ! J'arrive en courant, avec mon oreiller !", mot = { "Le premier arrivé à la tente a gagné !", "J'adore les pyjama partys !" }, allo = "Allô ? Salut Myah ! Je cours, attends… voilà !" },
    k_kev = { n = "Mako", h = .81, k = "kev", c = 77, oui = "Papi Okaï est d'accord ! On dessinera les étoiles.", mot = { "Je dessine tout le monde en pyjama.", "Le ciel est violet, ce soir. Regarde !" }, allo = "Bonjour Myah ! Je dessinais, justement." } }
  A.fiches = FI
  local ICI = { { "noix", "noix" }, { "coquillage", "coquillage" }, { "ananas2", "ananas" } }
  local quads, sel = {}, 1
  function A.dessine(k, x, y, h, d, gauche, pas)   -- d : f, p ou d ; pas : avancee de la marche, ou rien s'il est arrete
    local f = FI[k]; h = h * f.h
    if f.k then
      local im = img("assets/koa/" .. f.k .. ".png"); if not im then return end
      local i, r = pas and math.floor(pas * 10) % 10 or 0, d == "f" and 0 or d == "p" and 1 or 2; local c = k .. i .. r
      quads[c] = quads[c] or G.newQuad(i * f.c, r * 126, f.c, 126, im:getDimensions()); local s = h / 124
      return G.draw(im, quads[c], x, y, 0, d == "p" and gauche and -s or s, s, f.c / 2, 125)
    end
    local w, im = W3[f.s], img("assets/npc3/" .. f.s .. "_sheet.png"); if not im then return end
    local e = d == "f" and "d" or d == "p" and "l" or "u"; local L = w[e]; local i = pas and math.floor(pas * #L) % #L + 1 or w.rest[e]; local q = L[i]; local c = k .. e .. i
    quads[c] = quads[c] or G.newQuad(q[1], q[2], q[3], q[4], im:getDimensions()); local s = h / 154 * w.hk[e]
    G.draw(im, quads[c], x, y, 0, e == "l" and not gauche and -s or s, s, q[5], q[6])
  end
  ---------------------------------------------------------------- le telephone
  local function liste()
    local L = { "bleu", "lila", "romi", "k_tobi", "k_kev" }
    for _, q in ipairs(ICI) do for _, o in ipairs(S.o) do if o.k == "m_" .. q[2] and (o.pret or 0) <= S.jour then L[#L + 1] = q[1] end end end
    return L
  end
  A.liste = liste
  local function nom(k) return FI[k] and FI[k].n or k == "ananas2" and T.HAB.ananas.e.n or T.HAB[k].n end
  function A.ouvre() sel = 1 end
  local function appelle(k)
    local FE, h, n = T.fete(), S.min / 60, #(S.pyj and S.pyj.l or {}); local p = FE.propose(k); local L = { FI[k] and FI[k].allo or "Allô ? Coucou Myah !" }
    if FE.invite(k) then L = { "C'est déjà prévu, Myah ! J'ai hâte !" }
    elseif h >= 21 or h < 7 then L[1] = "Il est tard, Myah. Rappelle-moi demain, dans la journée !"
    elseif n >= 3 then L[1] = "Tu as déjà trois invités, la tente est pleine ! La prochaine fois ?" end
    T.parler(nom(k), L, k, nil, nil, nil, p or {})
  end
  function A.appui(b)   -- faux quand on ferme
    local L = liste(); sel = math.min(sel, #L)
    if b == "b" or b == "y" or b == "select" then return false
    elseif b == "a" then T.ferme(); appelle(L[sel])
    else sel = T.bouge(b, sel, #L, 4) end
    return true
  end
  function A.telephone(x, y, h)   -- le dessin du petit telephone lilas
    local w = h * .56; G.setColor(.55, .38, .75); G.rectangle("fill", x - w / 2, y - h / 2, w, h, h * .13); G.setColor(.98, .93, 1); G.rectangle("fill", x - w * .4, y - h * .38, w * .8, h * .7, h * .05)
    G.setColor(.95, .5, .65); local r = h * .1; G.circle("fill", x - r * .85, y - h * .06, r); G.circle("fill", x + r * .85, y - h * .06, r); G.polygon("fill", x - r * 1.78, y - h * .03, x + r * 1.78, y - h * .03, x, y + r * 1.5); G.setColor(.98, .93, 1); G.circle("fill", x, y + h * .42, h * .035); G.setColor(1, 1, 1)
  end
  function A.dessin()
    local L, n = liste(), #(S.pyj and S.pyj.l or {}); sel = math.min(sel, #L)
    G.setColor(.55, .38, .75); G.rectangle("fill", 34, 36, 572, 396, 34); G.setColor(.98, .95, 1); G.rectangle("fill", 50, 52, 540, 364, 22)
    G.setColor(.35, .2, .5); G.setFont(F.m); G.print("Mes amis", 72, 60); G.setFont(F.s); G.printf("Pyjama party : " .. n .. " / 3", 330, 64, 240, "right")
    for i, k in ipairs(L) do local x, y = 62 + (i - 1) % 4 * 129, 98 + math.floor((i - 1) / 4) * 138
      if i == sel then G.setColor(1, .9, .68); G.rectangle("fill", x + 3, y, 123, 134, 16); G.setColor(.79, .64, .35); G.setLineWidth(3); G.rectangle("line", x + 3, y, 123, 134, 16) end
      local im = img("assets/ile/hab/" .. k .. "_t.png"); if im then G.setColor(1, 1, 1); G.draw(im, x + 22, y + 8, 0, 85 / im:getWidth(), 85 / im:getHeight()) end
      if T.fete().invite(k) then G.setColor(.35, .75, .4); G.circle("fill", x + 100, y + 20, 13); G.setColor(1, 1, 1); G.setLineWidth(3.5); G.line(x + 94, y + 20, x + 99, y + 25, x + 107, y + 14) end
      G.setColor(.35, .2, .5); G.setFont(F.m); G.printf(nom(k), x, y + 95, 129, "center")
    end
    G.setFont(F.s); G.printf("A : appeler     B : fermer", 50, 382, 540, "center"); G.setColor(1, 1, 1)
  end
  return A
end
