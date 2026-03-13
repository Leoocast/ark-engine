local helpers = require("ark_engine.helpers.Helpers")
TEXT_ALIGN = {
  TOP_LEFT = "top_left",
  TOP_CENTER = "top_center",
  TOP_RIGHT = "top_right",
  LEFT = "left",
  CENTER = "center",
  RIGHT = "right",
  BOTTOM_LEFT = "bottom_left",
  BOTTOM_CENTER = "bottom_center",
  BOTTOM_RIGHT = "bottom_right",
}

local TextManager = {}
TextManager.__index = TextManager

function TextManager.new(arkInstance)
  local instance = {
    _ark = arkInstance,
    _fontCache = {},
  }
  setmetatable(instance, TextManager)
  instance:init()
  return instance
end

function TextManager:init()
  -- Establecer fuente por defecto (16px) en todo el juego
  love.graphics.setFont(self:getFont(16))
end

-- Helper para obtener/crear fuentes del cache
function TextManager:getFont(size, isSmall)
  local fontFile = isSmall and "04b_03__.ttf" or "m5x7.ttf"
  -- En assets/fonts/04B_03__.TTF está en mayúsculas según list_dir
  if isSmall then
    fontFile = "04B_03__.TTF"
  end

  local key = fontFile .. "_" .. size
  if not self._fontCache[key] then
    self._fontCache[key] = love.graphics.newFont("ark_engine/fonts/" .. fontFile, size)
    self._fontCache[key]:setFilter("nearest", "nearest")
  end
  return self._fontCache[key]
end

-- Dibujar texto con outline
-- Uso: Ark.text:draw("texto", { x = 10, y = 20, color = {1,1,1}, bold = true, alpha = 1, small = false })
function TextManager:draw(text, props)
  local x = props.x or 0
  local y = props.y or 0
  local color = props.color or { 1, 1, 1 }
  local bold = props.bold ~= false -- Default true
  local alpha = props.alpha or 1
  local small = props.small or false
  local big = props.big or false

  -- Cambiar font según escala
  local size = props.size or (big and 32) or (small and 8) or 16
  local prevFont = love.graphics.getFont()
  love.graphics.setFont(self:getFont(size, small))

  -- Normalizar color (soporta 0-1 y 0-255)
  color = helpers.normalizeColor(color)

  -- Calcular posición base según alineación (Horizontal)
  local font = love.graphics.getFont()
  local textWidth = font:getWidth(text)
  local textHeight = font:getHeight()

  local alignX, alignY = self:getAlignOffsets(props.align, textWidth, textHeight)
  x = x + alignX
  y = y + alignY

  local outlineColor = { 0, 0, 0, alpha }

  if bold then
    -- Outline grueso (8 direcciones)
    love.graphics.setColor(outlineColor)
    for ox = -1, 1 do
      for oy = -1, 1 do
        if ox ~= 0 or oy ~= 0 then
          love.graphics.print(text, x + ox, y + oy)
        end
      end
    end
  else
    -- Outline delgado (4 direcciones)
    love.graphics.setColor(outlineColor)
    love.graphics.print(text, x - 1, y) -- izquierda
    love.graphics.print(text, x + 1, y) -- derecha
    love.graphics.print(text, x, y - 1) -- arriba
    love.graphics.print(text, x, y + 1) -- abajo
  end

  -- Texto principal
  love.graphics.setColor(color[1], color[2], color[3], alpha)
  love.graphics.print(text, x, y)

  -- Restaurar font y color
  love.graphics.setFont(prevFont)
  love.graphics.setColor(1, 1, 1, 1)
end

-- Dibujar texto CON outline blanco extra (método separado)
-- Dibuja: outline blanco (offset 2) -> outline negro (offset 1) -> texto color
function TextManager:drawWithOutline(text, props)
  local x = props.x or 0
  local y = props.y or 0
  local color = props.color or { 1, 1, 1 }
  local alpha = props.alpha or 1
  local small = props.small or false
  local big = props.big or false

  -- Cambiar font según escala
  local size = props.size or (big and 32) or (small and 8) or 16
  local prevFont = love.graphics.getFont()
  love.graphics.setFont(self:getFont(size, small))

  -- Normalizar color (soporta 0-1 y 0-255)
  color = helpers.normalizeColor(color)

  -- Calcular posición base según alineación (Horizontal)
  local font = love.graphics.getFont()
  local textWidth = font:getWidth(text)
  local textHeight = font:getHeight()

  local alignX, alignY = self:getAlignOffsets(props.align, textWidth, textHeight)
  x = x + alignX
  y = y + alignY

  -- Outline blanco (offset 2)
  love.graphics.setColor(1, 1, 1, alpha)
  for ox = -2, 2 do
    for oy = -2, 2 do
      if math.abs(ox) == 2 or math.abs(oy) == 2 then
        love.graphics.print(text, x + ox, y + oy)
      end
    end
  end

  -- Outline negro (offset 1)
  love.graphics.setColor(0, 0, 0, alpha)
  for ox = -1, 1 do
    for oy = -1, 1 do
      if ox ~= 0 or oy ~= 0 then
        love.graphics.print(text, x + ox, y + oy)
      end
    end
  end

  -- Texto principal
  love.graphics.setColor(color[1], color[2], color[3], alpha)
  love.graphics.print(text, x, y)

  -- Restaurar font y color
  love.graphics.setFont(prevFont)
  love.graphics.setColor(1, 1, 1, 1)
end

function TextManager:getAlignOffsets(align, width, height)
  local alignX, alignY = 0, 0
  align = align or TEXT_ALIGN.TOP_LEFT

  -- Horizontal Alignment
  if align == TEXT_ALIGN.TOP_CENTER or align == TEXT_ALIGN.CENTER or align == TEXT_ALIGN.BOTTOM_CENTER then
    alignX = -math.floor(width / 2)
  elseif align == TEXT_ALIGN.TOP_RIGHT or align == TEXT_ALIGN.RIGHT or align == TEXT_ALIGN.BOTTOM_RIGHT then
    alignX = -width
  end

  -- Vertical Alignment
  if align == TEXT_ALIGN.LEFT or align == TEXT_ALIGN.CENTER or align == TEXT_ALIGN.RIGHT then
    alignY = -math.floor(height / 2)
  elseif align == TEXT_ALIGN.BOTTOM_LEFT or align == TEXT_ALIGN.BOTTOM_CENTER or align == TEXT_ALIGN.BOTTOM_RIGHT then
    alignY = -height
  end

  return alignX, alignY
end

return TextManager
