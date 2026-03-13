local DisplayManager = {}
DisplayManager.__index = DisplayManager

local DEFAULT_WIDTH = 384
local DEFAULT_HEIGHT = 216

function DisplayManager.new(arkInstance, config)
  config = config or {}

  local instance = {
    _ark = arkInstance,

    -- Configuración con defaults
    title = config.title or "Love2D Game",
    filter = config.filter or "nearest",
    width = config.width or DEFAULT_WIDTH,
    height = config.height or DEFAULT_HEIGHT,
    center_x = config.width / 2 or DEFAULT_WIDTH / 2,
    center_y = config.height / 2 or DEFAULT_HEIGHT / 2,
    minWidth = config.minWidth or config.width or DEFAULT_WIDTH,
    minHeight = config.minHeight or config.height or DEFAULT_HEIGHT,
    scale = config.scale or 3,
    resizable = config.resizable ~= nil and config.resizable or false,
    vsync = config.vsync ~= nil and config.vsync or true,

    -- Canvas virtual
    canvas = nil,
  }
  setmetatable(instance, DisplayManager)

  -- Inicializar
  instance:init()

  return instance
end

function DisplayManager:init()
  -- Configurar filtrado
  love.graphics.setDefaultFilter(self.filter, self.filter)

  -- Configurar ventana
  love.window.setMode(self.width * self.scale, self.height * self.scale, {
    resizable = self.resizable,
    vsync = self.vsync,
    minwidth = self.minWidth,
    minheight = self.minHeight,
  })
  love.window.setTitle(self.title)

  -- Crear canvas virtual
  self.canvas = love.graphics.newCanvas(self.width, self.height)
end

-- Calcular escala y offset para mantener aspect ratio
function DisplayManager:getScaleAndOffset()
  local windowWidth, windowHeight = love.graphics.getDimensions()
  local aspectRatio = self.width / self.height

  local scale
  local offsetX, offsetY = 0, 0

  if windowWidth / windowHeight > aspectRatio then
    -- Ventana más ancha: letterbox horizontal
    scale = windowHeight / self.height
    offsetX = (windowWidth - (self.width * scale)) / 2
  else
    -- Ventana más alta: letterbox vertical
    scale = windowWidth / self.width
    offsetY = (windowHeight - (self.height * scale)) / 2
  end

  return scale, offsetX, offsetY
end

-- Comenzar a renderizar al canvas virtual
function DisplayManager:beginDraw()
  love.graphics.setCanvas(self.canvas)
  love.graphics.clear()
end

-- Terminar renderizado y dibujar canvas escalado
function DisplayManager:endDraw()
  love.graphics.setCanvas()

  -- Fondo negro para letterboxing
  love.graphics.setBackgroundColor(0, 0, 0)

  -- Dibujar canvas escalado manteniendo aspect ratio
  love.graphics.setColor(1, 1, 1)
  local scale, offsetX, offsetY = self:getScaleAndOffset()
  love.graphics.draw(self.canvas, offsetX, offsetY, 0, scale, scale)
end

function DisplayManager:drawCenterDividerX()
  love.graphics.setColor(0, 255, 0, 1)
  love.graphics.line(self.center_x, 0, self.center_x, self.height)
  love.graphics.setColor(1, 1, 1, 1)
end

function DisplayManager:drawVerticalDivider(x)
  love.graphics.setColor(0, 255, 0, 1)
  love.graphics.line(x, 0, x, self.height)
  love.graphics.setColor(1, 1, 1, 1)
end

function DisplayManager:drawCenterDividerY()
  love.graphics.setColor(0, 255, 0, 1)
  love.graphics.line(0, self.center_y, self.width, self.center_y)
  love.graphics.setColor(1, 1, 1, 1)
end

function DisplayManager:drawHorizontalDivider(y)
  love.graphics.setColor(0, 255, 0, 1)
  love.graphics.line(0, y, self.width, y)
  love.graphics.setColor(1, 1, 1, 1)
end

return DisplayManager
