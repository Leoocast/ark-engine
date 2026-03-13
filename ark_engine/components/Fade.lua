local Fade = {}

function Fade:new(props)
  props = props or {}
  local instance = {
    alpha = props.alpha or 0,
    color = props.color or { 0, 0, 0 },
  }
  return setmetatable(instance, { __index = self })
end

function Fade:draw()
  if self.alpha <= 0 then
    return
  end
  love.graphics.setColor(self.color[1], self.color[2], self.color[3], self.alpha)
  love.graphics.rectangle("fill", 0, 0, Ark.display.width, Ark.display.height)
  love.graphics.setColor(1, 1, 1, 1)
end

function Fade:to(targetAlpha, duration, delay)
  return flux.to(self, duration or 0.3, { alpha = targetAlpha }):delay(delay or 0)
end

function Fade:clear()
  self.alpha = 0
end

return Fade
