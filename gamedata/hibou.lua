-- Monsieur Trouvetout, le hibou : chaque soir sur la grande plage, avec son
-- stand. On lui parle, et son catalogue ouvre la decoration de la maison.
return function(DATA, love, T)
  local H = { x = 304, y = 399, wp = { { 304, 399 }, { 339, 404 }, { 274, 406 }, { 314, 392 } }, wi = 1, wait = 3, dir = 0, t0 = 0, ph = 0 }
  local TALK = { { "Hou hou ! Bonsoir, Myah !", "La nuit, je fouille les vieilles caisses de l'île. On y trouve des merveilles." },
    { "Hou hou ! Tu savais que je vois très bien dans le noir ?", "C'est pratique pour repérer les jolis objets sur le sable." },
    { "Hou hou ! Ce soir, la mer est calme.", "J'aime écouter les vagues en rangeant mon stand." } }
  local quads
  function DATA.owlHere() return not T.place() and not DATA.party and T.evening() end
  function DATA.owlNear()
    if not DATA.owlHere() then return false end
    local p = T.player(); local function d(x, y) return math.sqrt((p.x - x) ^ 2 + (p.y - y) ^ 2) end
    return d(H.x, H.y) < 34 or d(335, 377) < 38
  end
  function DATA.owlTalk()
    T.openDialog("Monsieur Trouvetout", { "Hou hou ! Que veux-tu faire ?" }, nil, { "Voir son catalogue", "Discuter", "Au revoir" }, function(i)
      if i == 1 then DATA.trouveOpen()
      elseif i == 2 then T.openDialog("Monsieur Trouvetout", TALK[math.random(#TALK)]) end
    end)
  end
  local function step(talking)
    local now = love.timer.getTime(); local dt = math.min(0.1, now - H.t0); H.t0 = now; H.ph = H.ph + dt
    if talking or DATA.owlNear() then H.walk = false; H.dir = 0; return end
    if not H.walk then H.wait = H.wait - dt; if H.wait <= 0 then H.wi = H.wi % #H.wp + 1; H.walk = true end; return end
    local dx, dy = H.wp[H.wi][1] - H.x, H.wp[H.wi][2] - H.y; local d = math.sqrt(dx * dx + dy * dy)
    if d < 1.5 then H.walk, H.wait, H.dir = false, 3 + math.random() * 4, 0; return end
    local s = math.min(d, 9 * dt); H.x, H.y = H.x + dx / d * s, H.y + dy / d * s
    if math.abs(dx) > math.abs(dy) then H.dir, H.fl = 1, dx < 0 else H.dir = dy < 0 and 2 or 0 end
  end
  function DATA.owlDraw(list)
    if not DATA.owlHere() then return end
    -- l'etal est en biais : sa ligne au sol a la hauteur de Myah (coin gauche, coin avant, coin droit)
    local px = math.max(306, math.min(368, T.player().x))
    local sy = px < 329 and 381 + (px - 306) / 23 * 9 or 390 - (px - 329) / 39 * 19
    list[#list + 1] = { y = sy, f = function()
      local im = DATA.useSheet("assets/hibou_stand.png", true); if not im then return end
      local k = 74 / im:getWidth(); love.graphics.setColor(1, 1, 1)
      love.graphics.draw(im, 335, 385, math.rad(-2), -k, k, im:getWidth() / 2, im:getHeight() * 0.93)
    end }
    step(false)
    list[#list + 1] = { y = H.y, f = function()
      local im = DATA.useSheet("assets/hibou_marche.png", true); if not im then return end
      local cw, ch = im:getWidth() / 10, im:getHeight() / 3
      if not quads then quads = {}; for r = 0, 2 do for c = 0, 9 do quads[r * 10 + c] = love.graphics.newQuad(c * cw, r * ch, cw, ch, im:getDimensions()) end end end
      local q = quads[H.dir * 10 + (H.walk and math.floor(H.ph * 5) % 10 or 0)]; local k = 44 / (ch - 4)
      love.graphics.setColor(0, 0, 0, 0.22); love.graphics.ellipse("fill", H.x, H.y, 11, 3.5)
      love.graphics.setColor(1, 1, 1); love.graphics.draw(im, q, H.x, H.y, 0, (H.dir == 1 and H.fl) and -k or k, k, cw / 2, ch - 2)
    end }
  end
end
