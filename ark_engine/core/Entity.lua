local Entity = {}

Entity.__index = Entity

function Entity:new(props)
  local instance = setmetatable({}, self)
  props = props or {}

  instance.id = props.id or "Entity does not have ID"
  instance.sprite = props.sprite or nil
  instance.x = props.x or 0
  instance.y = props.y or 0
  instance.rotation = props.rotation or 0
  instance.alpha = props.alpha or 1
  instance.scaleX = props.scaleX or 1
  instance.scaleY = props.scaleY or 1

  for k, v in pairs(props) do
    if instance[k] == nil then
      instance[k] = v
    end
  end
  return instance
end

function Entity:draw(options)
  options = options or {}
  if self.sprite then
    local spriteObj = self.sprite
    -- Si es string, buscar en Ark.sprites
    if type(self.sprite) == "string" then
      spriteObj = Ark.sprites[self.sprite]
    end

    if spriteObj then
      -- Dibujar Outline si se solicita (acepta booleano o número)
      if options.outline then
        local thickness = type(options.outline) == "number" and options.outline or 1
        self:drawOutline(spriteObj, thickness)
      end

      -- Aplicar shader si se proporciona
      if options.shader then
        options.shader:send("intensity", 0.8)
        love.graphics.setShader(options.shader)
      end

      -- Dibujar Sprite original
      Ark.spritesheet:draw(spriteObj, self.x, self.y, nil, self.scale or 1, self.scale or 1)

      -- Resetear shader si se usó
      if options.shader then
        love.graphics.setShader()
      end
    end
  end
end

-- Dibuja un contorno sólido de N píxeles alrededor del sprite
function Entity:drawOutline(spriteObj, tier)
  love.graphics.setShader(Ark.spritesheet.shaders.white)

  if tier == 1 then
    -- Tier 1: 4 direcciones (Cruz)
    Ark.spritesheet:draw(spriteObj, self.x - 1, self.y, nil, self.scale or 1, self.scale or 1)
    Ark.spritesheet:draw(spriteObj, self.x + 1, self.y, nil, self.scale or 1, self.scale or 1)
    Ark.spritesheet:draw(spriteObj, self.x, self.y - 1, nil, self.scale or 1, self.scale or 1)
    Ark.spritesheet:draw(spriteObj, self.x, self.y + 1, nil, self.scale or 1, self.scale or 1)
  elseif tier == 2 then
    -- Tier 2: 8 direcciones (Caja 3x3)
    for ox = -1, 1 do
      for oy = -1, 1 do
        if ox ~= 0 or oy ~= 0 then
          Ark.spritesheet:draw(spriteObj, self.x + ox, self.y + oy, nil, self.scale or 1, self.scale or 1)
        end
      end
    end
  else
    -- Tier 3+: Super Bold (Caja 5x5)
    -- Esto dibuja en 24 direcciones para un contorno masivo
    local offset = tier - 1 -- Tier 3 usa offset 2
    for ox = -offset, offset do
      for oy = -offset, offset do
        if ox ~= 0 or oy ~= 0 then
          Ark.spritesheet:draw(spriteObj, self.x + ox, self.y + oy)
        end
      end
    end
  end

  love.graphics.setShader() -- Resetear shader
end

return Entity
