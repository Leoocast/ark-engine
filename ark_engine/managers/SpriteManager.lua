local sprites_def = require("src.data.SpritesDef")
local helpers = require("ark_engine.helpers.Helpers")

local SpriteManager = {}
SpriteManager.__index = SpriteManager

function SpriteManager.new(arkInstance)
  local instance = {
    _ark = arkInstance,
    _sheets = {},
    _count = 1,
    _sprites = helpers.deepCopy(sprites_def.SPRITE_DEFINITIONS),
  }
  setmetatable(instance, SpriteManager)

  -- Auto-cargar spritesheets
  for _, path in ipairs(sprites_def.SPRITESHEETS) do
    instance:add(path)
  end

  -- Shaders para efectos
  instance.shaders = {}
  instance.shaders.white = love.graphics.newShader([[
      vec4 effect(vec4 color, Image texture, vec2 texture_coords, vec2 screen_coords) {
          vec4 texcolor = Texel(texture, texture_coords);
          return vec4(1.0, 1.0, 1.0, texcolor.a * color.a);
      }
  ]])

  -- Auto-registrar sprites (recursivo)
  instance:registerSprites()

  return instance
end

function SpriteManager:add(path)
  local index = self._count
  self._sheets[index] = love.graphics.newImage(path)
  self._count = self._count + 1
  return index
end

function SpriteManager:get(index)
  local sheet = self._sheets[index]
  if sheet then
    return sheet
  end
end

function SpriteManager:registerSprites()
  -- Función para poner un metatable que avise si no existe algo
  local function setValidationMetatable(t, path)
    setmetatable(t, {
      __index = function(_, key)
        local fullPath = path and (path .. "." .. tostring(key)) or tostring(key)
        error(
          "\n\n[ArkEngine Error] Sprite no encontrado: '"
            .. fullPath
            .. "'\nRevisa si el nombre es correcto en SpritesDef.lua\n",
          2
        )
      end,
    })
  end

  -- Aplicar validación a la tabla principal
  setValidationMetatable(self._ark.sprites, "Ark.sprites")

  -- Función local recursiva para procesar la tabla de sprites
  local function processTable(tbl, targetTable, currentPath)
    for key, value in pairs(tbl) do
      -- Si tiene sheetIndex, es una definición de sprite
      if type(value) == "table" and value.sheetIndex then
        local sheet = self._sheets[value.sheetIndex]
        if sheet then
          value.quad = love.graphics.newQuad(value.x, value.y, value.w, value.h, sheet:getDimensions())
          value.sheet = sheet
          targetTable[key] = value
        end
      -- Si es una tabla sin sheetIndex, asumimos que es una categoría (como 'ui')
      elseif type(value) == "table" then
        if not rawget(targetTable, key) then
          targetTable[key] = {}
        end

        -- Aplicar validación a la sub-tabla (categoría)
        local nextPath = currentPath .. "." .. key
        setValidationMetatable(targetTable[key], nextPath)

        processTable(value, targetTable[key], nextPath)
      end
    end
  end

  processTable(self._sprites, self._ark.sprites, "Ark.sprites")
end

-- Wrapper para dibujar sprites fácilmente
function SpriteManager:draw(sprite, x, y, r, sx, sy, ox, oy, kx, ky)
  if sprite and sprite.sheet and sprite.quad then
    local pivotX = ox or math.floor(sprite.w / 2)
    local pivotY = oy or math.floor(sprite.h)
    love.graphics.draw(sprite.sheet, sprite.quad, x, y, r or 0, sx or 1, sy or 1, pivotX, pivotY, kx or 0, ky or 0)
  end
end

-- Dibujar sprite CON outline blanco (método separado)
function SpriteManager:drawWithOutline(sprite, x, y, r, sx, sy)
  if not (sprite and sprite.sheet and sprite.quad) then
    return
  end

  r = r or 0
  sx = sx or 1
  sy = sy or 1

  local pivotX = math.floor(sprite.w / 2)
  local pivotY = math.floor(sprite.h)

  -- Outline blanco (offset 1)
  love.graphics.setShader(self.shaders.white)
  for ox = -1, 1 do
    for oy = -1, 1 do
      if ox ~= 0 or oy ~= 0 then
        love.graphics.draw(sprite.sheet, sprite.quad, x + ox, y + oy, r, sx, sy, pivotX, pivotY)
      end
    end
  end
  love.graphics.setShader()

  -- Sprite principal
  love.graphics.draw(sprite.sheet, sprite.quad, x, y, r, sx, sy, pivotX, pivotY)
end

return SpriteManager
