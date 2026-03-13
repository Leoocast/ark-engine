local seq = require("ark_engine.managers.SequenceManager")

local SceneManager = {}
SceneManager.__index = SceneManager

function SceneManager.new(arkInstance)
  local instance = {
    _ark = arkInstance, -- Referencia a Ark
    activeScene = nil,
    globalView = nil, -- View persistente (overlay)
    scenes = {},
  }
  setmetatable(instance, SceneManager)
  return instance
end

-- Registrar escenas
-- Registrar escenas
function SceneManager:register(key, scene)
  scene.id = key
  self.scenes[key] = scene
end

-- Registrar múltiples escenas desde una tabla { KEY = require(...) }
function SceneManager:registerScenes(scenes)
  for key, scene in pairs(scenes) do
    self:register(key, scene)
  end
end

-- Cambiar escena
-- Cambiar escena (acepta string KEY o objeto SCENE con id)
function SceneManager:play(keyOrScene)
  local key = keyOrScene
  if type(keyOrScene) == "table" and keyOrScene.id then
    key = keyOrScene.id
  end

  local nextScene = self.scenes[key]
  assert(nextScene, "Scene '" .. key .. "' not found!")

  -- Limpieza de la escena anterior
  if self.activeScene and self.activeScene.exit then
    self.activeScene:exit()
  end

  self.activeScene = nextScene
  self._currentKey = key -- Guardar key para reset

  self.activeScene.seq = seq.new()
  -- Setup de la nueva escena
  if self.activeScene.enter then
    --DEBUG
    console.clearTrace()
    console.resetWarn()

    self.activeScene:enter()
  end

  -- Setup watchers (if defined)
  if self.activeScene.watchers then
    self.activeScene:watchers()
  end
end

-- Global View
function SceneManager:setGlobalView(view)
  if self.globalView then
    self.globalView:exit()
  end
  self.globalView = view
  if view then
    view:enter()
  end
end

function SceneManager:closeGlobalView()
  if self.globalView then
    self.globalView:exit()
    self.globalView = nil
  end
end

-- Delegación a la escena activa
function SceneManager:update(dt)
  lurker.update()
  flux.update(dt)

  if self.globalView and self.globalView.active then
    self.globalView:update(dt)
    -- NO BLOQUEAR UPDATE GLOBALMENTE
    -- Queremos ver logs en tiempo real
  end

  if self.activeScene and self.activeScene.update then
    self.activeScene:update(dt)

    if self.activeScene.seq and not self.activeScene.seq.done then
      self.activeScene.seq:update(dt)
    end
  end

  --DEBUG
  console.tick()
end

function SceneManager:draw()
  Ark.display:beginDraw()

  if self.activeScene and self.activeScene.draw then
    self.activeScene:draw()
  end

  if self.globalView and self.globalView.visible then
    self.globalView:draw()
  end

  --DEBUG
  console.drawWatchers(3, 15, {
    width = 230, -- opcional fijo
    lineHeight = 10, -- ajusta a tu font
    bgAlpha = 0.5,
    highlightChanges = true, -- true si quieres resaltar cambios
    changedColor = { 0, 255, 0 }, -- verde
    dotColor = { 0, 255, 0 }, -- puntos verdes
  })

  Ark.display:endDraw()
end

function SceneManager:keypressed(key, scancode, isrepeat)
  -- Escape cierra la terminal si está abierta, si no delega a la escena
  if key == "escape" then
    if self.globalView and self.globalView.isOpen then
      self.globalView:toggle()
      return
    end
  end
  ---@diagnostic disable-next-line: param-type-mismatch
  ---@diagnostic disable-next-line: param-type-mismatch
  if key == "r" and (love.keyboard.isDown("lgui") or love.keyboard.isDown("rgui")) then
    -- love.event.quit("restart") -- NO queremos hard reset completo

    if self._currentKey then
      print("[SCENE] Reloading scene: " .. self._currentKey)

      -- Reiniciar escena (llama a exit() y enter())
      -- Esto resetea el estado local de la escena pero mantiene Ark.state
      self:play(self._currentKey)
    end
  end

  -- 🔑 DELEGAR A LA VISTA GLOBAL
  if self.globalView then
    -- Si la vista está activa, recibe todo y bloquea
    if self.globalView.active then
      self.globalView:keypressed(key, scancode, isrepeat)
      return
    end

    -- Si no está activa, PERO es la tecla de toggle, se la pasamos
    -- Esto asume que la vista sabe manejar su toggle incluso inactiva
    if key == "`" or key == "tab" or key == "return" or key == "kpenter" then
      self.globalView:keypressed(key, scancode, isrepeat)
      return
    end
  end

  -- 🔑 DELEGAR A LA ESCENA ACTUAL
  if self.activeScene and self.activeScene.keypressed then
    self.activeScene:keypressed(key, scancode, isrepeat)
  end
end

function SceneManager:textinput(t)
  if self.globalView and self.globalView.active then
    self.globalView:textinput(t)
    return
  end

  if self.activeScene and self.activeScene.textinput then
    self.activeScene:textinput(t)
  end
end

function SceneManager:keyreleased(key)
  -- 🔑 DELEGAR A LA VISTA GLOBAL
  if self.globalView and self.globalView.active then
    self.globalView:keyreleased(key)
    return
  end

  if key == "`" or key == "tab" then
    if self.globalView then
      self.globalView:keyreleased(key)
    end
    return
  end

  -- 🔑 DELEGAR A LA ESCENA ACTUAL
  if self.activeScene and self.activeScene.keyreleased then
    self.activeScene:keyreleased(key)
  end
end

function SceneManager:wheelmoved(x, y)
  if self.globalView and self.globalView.active then
    if self.globalView.wheelmoved then
      self.globalView:wheelmoved(x, y)
    end
    -- No bloqueamos wheelmoved del juego, a menos que sea necesario
    -- Pero para la consola, consumimos el evento si está abierta?
    -- Mejor dejar pasar si no lo usa
    return
  end

  if self.activeScene and self.activeScene.wheelmoved then
    self.activeScene:wheelmoved(x, y)
  end
end

return SceneManager
