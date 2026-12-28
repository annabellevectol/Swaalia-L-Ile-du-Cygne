-- Chargement en arriere-plan : un fil decode les images, le jeu ne se fige pas.
return function(DATA, love, IMG)
  local todo, done, wait, th
  local CODE = [[
    require("love.image"); require("love.filesystem")
    local a, b = love.thread.getChannel("sw_todo"), love.thread.getChannel("sw_done")
    while true do local p = a:demand(); if p == "" then return end
      local ok, d = pcall(love.image.newImageData, p); b:push({ p, ok and d or false }) end ]]
  wait = {}
  local function start()
    if th == nil then
      local ok, t = pcall(love.thread.newThread, CODE); th = ok and t or false
      if th then todo, done = love.thread.getChannel("sw_todo"), love.thread.getChannel("sw_done"); th:start() end
    end
    return th and th:isRunning()
  end
  -- demande une image ; vrai si elle est deja prete (ou si le fil manque : chargement direct)
  function DATA.preload(p)
    if IMG[p] ~= nil then return true end
    if wait[p] then return false end
    if not start() then return true end
    wait[p] = true; todo:push(p); return false
  end
  function DATA.loadTick()   -- une seule image envoyee a l'ecran par passage
    if not th then return end
    local r = done:pop(); if not r then return end
    wait[r[1]] = nil
    if IMG[r[1]] == nil then
      if r[2] then local ok, im = pcall(DATA.newImg or love.graphics.newImage, r[2], r[1]); IMG[r[1]] = ok and im or nil else IMG[r[1]] = false end
      if DATA.sheetUse[r[1]] == nil and r[1]:find("_sheet") then DATA.sheetUse[r[1]] = love.timer.getTime() end
    end
    if r[2] then r[2]:release() end
  end
  local q = love.quit
  function love.quit(...) if th then todo:clear(); todo:push("") end; if q then return q(...) end end   -- le fil s'arrete avec le jeu
end
