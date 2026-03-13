-- Base View Class
-- Represents a modular UI overlay or sub-state
local SequenceManager = require("ark_engine.managers.SequenceManager")
local View = {}
View.__index = View

-- Create a new View instance
function View:new(scene)
  local instance = {
    scene = scene,
    active = true,
    visible = true,
    seq = SequenceManager.new(),
  }
  return setmetatable(instance, self)
end

-- Lifecycle hooks (Internal)

function View:enter()
  if self.onEnter then
    self:onEnter()
  end
end

function View:exit()
  if self.onExit then
    self:onExit()
  end
end

function View:update(dt)
  if self.onUpdate then
    self:onUpdate(dt)
    self.seq:update(dt)
  end
end

function View:draw()
  if self.onDraw then
    self:onDraw()
  end
end

function View:keyreleased(key)
  if self.onKeyReleased then
    self:onKeyReleased(key)
  end
end

function View:keypressed(key)
  if self.onKeyPressed then
    self:onKeyPressed(key)
  end
end

function View:textinput(t)
  if self.onTextInput then
    self:onTextInput(t)
  end
end

---Override these in your subclass
-- function View:onEnter() end
-- function View:onExit() end
-- function View:onUpdate(dt) end
-- function View:onDraw() end
-- function View:onKeyPressed(key) end
-- function View:onKeyReleased(key) end
-- function View:onTextInput(t) end

---Closes this view, removing it from its parent scene.

function View:close()
  if self.scene then
    self.scene:closeView(self)
  end
end

return View
