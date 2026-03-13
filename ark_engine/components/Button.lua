local Button = {}

function Button:new(props)
  local instance = {
    text = props.text or "BUTTON",
    x = props.x or 0,
    y = props.y or 0,
    w = props.w or 60,
    h = props.h or 20,
    backgroundColor = props.backgroundColor or { 0.1, 0.1, 0.1 },
    selectedColor = props.selectedColor or { 0.3, 0.3, 0.1 },
    borderColor = props.borderColor or { 1, 1, 1 },
    selectedBorderColor = props.selectedBorderColor or { 1, 1, 0.2 },
    selected = props.selected or false,
    alpha = props.alpha or 1,
    onClick = props.onClick or function() end,
  }
  return setmetatable(instance, { __index = self })
end

function Button:draw(parentAlpha)
  local a = self.alpha * (parentAlpha or 1)
  if a <= 0 then
    return
  end

  local x, y = self.x, self.y
  local w, h = self.w, self.h

  -- Sombra/Fondo (bordes redondeados)
  if self.selected then
    love.graphics.setColor(self.selectedColor[1], self.selectedColor[2], self.selectedColor[3], a * 0.9)
  else
    love.graphics.setColor(self.backgroundColor[1], self.backgroundColor[2], self.backgroundColor[3], a * 0.8)
  end
  love.graphics.rectangle("fill", x, y, w, h, 4, 4)

  -- Borde (brilla si está seleccionado)
  if self.selected then
    love.graphics.setColor(self.selectedBorderColor[1], self.selectedBorderColor[2], self.selectedBorderColor[3], a)
    love.graphics.setLineWidth(1.5)
  else
    love.graphics.setColor(self.borderColor[1], self.borderColor[2], self.borderColor[3], a * 0.4)
    love.graphics.setLineWidth(1)
  end
  love.graphics.rectangle("line", x, y, w, h, 4, 4)
  love.graphics.setLineWidth(1)

  -- Texto (centrado matemático real)
  local font = love.graphics.getFont()
  local tw = font:getWidth(self.text)
  local th = font:getHeight()
  local tx = math.floor(x + (w - tw) / 2)
  local ty = math.floor(y + (h - th) / 2) - 1 -- Offset visual para fuentes pixel

  local color = self.selected and self.selectedBorderColor or self.borderColor

  love.graphics.setColor(color[1], color[2], color[3], a)
  love.graphics.print(self.text, tx, ty)
end

function Button:click()
  if self.onClick then
    self.onClick()
  end
end

return Button
