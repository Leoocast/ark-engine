local UIManager = {}
UIManager.__index = UIManager

function UIManager.new(arkInstance)
  local instance = {
    _ark = arkInstance,
  }
  setmetatable(instance, UIManager)
  return instance
end

function UIManager:drawHealthbar(x, y, width, height, hp, maxHp, showText, color, outline)
  local rx, ry = 2, 2 -- radio de esquinas
  local fillWidth = (hp / maxHp) * (width - 2)

  -- Outline blanco de la barra (si se pide)
  if outline then
    love.graphics.setColor(1, 1, 1)
    for ox = -1, 1 do
      for oy = -1, 1 do
        if ox ~= 0 or oy ~= 0 then
          love.graphics.rectangle("fill", x + ox, y + oy, width, height, rx, ry)
        end
      end
    end
  end

  -- Fondo (negro)
  love.graphics.setColor(0, 0, 0)
  love.graphics.rectangle("fill", x, y, width, height, rx, ry)

  -- Barra de vida (rojo)
  color = color or { 214 / 255, 57 / 255, 42 / 255 }
  love.graphics.setColor(color)
  love.graphics.rectangle("fill", x + 1, y + 1, fillWidth, height - 2, rx - 1, ry - 1)

  -- Texto centrado opcional
  if showText then
    local text = hp .. "/" .. maxHp
    local font = Ark.text:getFont(8, true)
    local textWidth = font:getWidth(text)
    local textX = x + (width - textWidth) / 2
    local textY = y + height + 1

    if outline then
      Ark.text:drawWithOutline(text, { x = textX, y = textY, small = true })
    else
      Ark.text:draw(text, { x = textX, y = textY, small = true })
    end
  end

  love.graphics.setColor(1, 1, 1)
end

return UIManager
