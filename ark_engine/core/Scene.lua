-- Base Scene Class
-- Manages a stack of views and lifecycle events
local Scene = {}
Scene.__index = Scene

-- Create a new Scene instance
function Scene:new()
  local instance = {
    views = {},
  }
  return setmetatable(instance, self)
end

--- Lifecycle hooks (Internal)
function Scene:enter()
  if self.onEnter then
    self:onEnter()
  end
end
function Scene:exit()
  if self.onExit then
    self:onExit()
  end
end

---Override these in your subclass
-- function Scene:onEnter() end
-- function Scene:onExit() end
-- function Scene:onUpdate(dt) end
-- function Scene:onDraw() end
-- function Scene:onKeyPressed(key) end
-- function Scene:onKeyReleased(key) end
-- function Scene:onTextInput(t) end

function Scene:update(dt)
  -- Update views from top to bottom (or bottom to top if needed)
  -- Usually we only update the top view if it's modal/blocking
  local activeView = self.views[#self.views]
  if activeView and activeView.active then
    activeView:update(dt)
    -- If view is modal/blocking, we might want to skip scene update
    -- enhancing this logic:
    return
  end

  if self.onUpdate then
    self:onUpdate(dt)
  end
end

function Scene:draw()
  -- Draw Scene itself (overridden by child via onDraw)
  if self.onDraw then
    self:onDraw()
  end

  -- Draw views on top
  for _, view in ipairs(self.views) do
    if view.visible then
      view:draw()
    end
  end

  if self.onPostDraw then
    self:onPostDraw()
  end
end

function Scene:keypressed(key)
  local activeView = self.views[#self.views]
  if activeView and activeView.active then
    activeView:keypressed(key)
    return true -- Consume input
  end

  -- If no view consumed input, allow scene to handle it
  if self.onKeyPressed then
    self:onKeyPressed(key)
    return true
  end

  return false
end

function Scene:textinput(t)
  local activeView = self.views[#self.views]
  if activeView and activeView.active then
    activeView:textinput(t)
    return true
  end

  if self.onTextInput then
    self:onTextInput(t)
    return true
  end

  return false
end

function Scene:keyreleased(key)
  local activeView = self.views[#self.views]
  if activeView and activeView.active then
    activeView:keyreleased(key)
    return true
  end

  if self.onKeyReleased then
    self:onKeyReleased(key)
    return true
  end

  return false
end

-- View Management
function Scene:openView(view)
  table.insert(self.views, view)
  view:enter()
end

function Scene:closeView(view)
  for i, v in ipairs(self.views) do
    if v == view then
      v:exit()
      table.remove(self.views, i)
      return
    end
  end
end

function Scene:hasActiveView()
  return #self.views > 0
end

function Scene:closeActiveView()
  local activeView = self.views[#self.views]
  if activeView then
    self:closeView(activeView)
  end
end

return Scene
