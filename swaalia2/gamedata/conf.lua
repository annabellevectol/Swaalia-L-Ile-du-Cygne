-- Swaalia 2 pour la R36S (ecran 640x480)
function love.conf(t)
  t.identity = "swaalia2"   -- sauvegarde a part : ne jamais remettre "swaalia"
  t.window.title = "Swaalia 2 - Mon île"
  t.window.width, t.window.height = 640, 480
  t.modules.physics, t.modules.video = false, false
end
