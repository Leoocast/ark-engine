local View = require("ark_engine.core.View")

local PauseView = setmetatable({}, { __index = View })
PauseView.__index = PauseView

function PauseView:new(scene)
  local instance = View.new(self, scene)
  instance.active = false
  instance.visible = false
  return instance
end

function PauseView:onEnter()
  self.active = true
  self.visible = true
end

function PauseView:onExit()
  self.active = false
  self.visible = false
end

function PauseView:onDraw()
  local w = Ark.display.width
  local h = Ark.display.height

  -- Dim overlay
  love.graphics.setColor(0, 0, 0, 0.6)
  love.graphics.rectangle("fill", 0, 0, w, h)

  -- Pause text
  love.graphics.setColor(1, 1, 1, 1)
  local text = "GAME PAUSED"
  local font = love.graphics.getFont()
  local tw = font:getWidth(text)
  local th = font:getHeight()
  love.graphics.print(text, math.floor(w / 2 - tw / 2), math.floor(h / 2 - th / 2))

  -- Hint
  love.graphics.setColor(0.6, 0.6, 0.6, 1)
  local hint = "[Esc] Resume   [Q] Quit"
  local hw = font:getWidth(hint)
  love.graphics.print(hint, math.floor(w / 2 - hw / 2), math.floor(h / 2 + th + 4))

  love.graphics.setColor(1, 1, 1, 1)
end

function PauseView:onKeyPressed(key)
  if key == "escape" then
    self:close()
  end

  if key == "q" then
    love.event.quit()
  end
end

return PauseView
