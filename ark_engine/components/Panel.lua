local helpers = require("ark_engine.helpers.Helpers")
local Panel = {}

function Panel:new(props)
  local instance = {
    title = props.title or "REWARDS",
    x = props.x or 40,
    y = props.y or 40,
    w = props.w or 400,
    h = props.h or 190,
    visible = props.visible or false,
    alpha = props.alpha or 0,
    bgColor = helpers.normalizeColor(props.bgColor or { 0, 0, 0 }),
    borderColor = helpers.normalizeColor(props.borderColor or { 255, 255, 0 }),
    render = props.render, -- Slot para children
    options = {},
    selection = 1,
  }
  return setmetatable(instance, { __index = self })
end

function Panel:draw()
  if not self.visible or self.alpha <= 0 then
    return
  end

  -- Fondo dinámico con alpha (bordes redondeados)
  love.graphics.setColor(self.bgColor[1], self.bgColor[2], self.bgColor[3], self.bgColor[4] * self.alpha)
  love.graphics.rectangle("fill", self.x, self.y, self.w, self.h, 10, 10)

  -- Borde dinámico con alpha (bordes redondeados)
  love.graphics.setColor(
    self.borderColor[1],
    self.borderColor[2],
    self.borderColor[3],
    self.borderColor[4] * self.alpha
  )
  love.graphics.rectangle("line", self.x, self.y, self.w, self.h, 10, 10)

  -- Título dinámico con alpha
  love.graphics.setColor(1, 1, 1, self.alpha)
  if type(self.title) == "function" then
    love.graphics.push()
    love.graphics.translate(self.x, self.y)
    self.title(self.alpha, self.w, self.h)
    love.graphics.pop()
  else
    love.graphics.printf(self.title, self.x, self.y + 10, self.w, "center")
  end

  -- Renderizar children relativo al panel
  if self.render then
    love.graphics.push()
    love.graphics.translate(self.x, self.y)
    self.render(self.alpha, self.w, self.h)
    love.graphics.pop()
  end
end

function Panel:fadeIn(duration)
  self.visible = true
  flux.to(self, duration or 0.5, { alpha = 1 }):ease(EASE.QUAD_OUT)
end

function Panel:fadeOut(duration)
  flux.to(self, duration or 0.5, { alpha = 0 }):ease(EASE.QUAD_OUT):oncomplete(function()
    self.visible = false
  end)
end

return Panel
