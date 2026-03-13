local Shaders = require("ark_engine.core.graphics.Shaders")
local Overlay = {}

function Overlay:new(props)
  local instance = {
    visible = (props.visible ~= nil) and props.visible or true,
    intensity = props.intensity or 0.8, -- Bajamos intensidad por defecto
    radius = props.radius or 0.4, -- Aumentamos radio para que el centro sea más grande
    softness = props.softness or 0.45,
    shader = Shaders.vignette,
  }

  return setmetatable(instance, { __index = self })
end

function Overlay:draw()
  if not self.visible then
    return
  end

  if self.shader then
    self.shader:send("screen_res", { Ark.display.width, Ark.display.height })
    self.shader:send("intensity", self.intensity)
    self.shader:send("radius", self.radius)
    self.shader:send("softness", self.softness)

    love.graphics.setShader(self.shader)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.rectangle("fill", 0, 0, Ark.display.width, Ark.display.height)
    love.graphics.setShader()
  end
  love.graphics.setColor(1, 1, 1, 1)
end

return Overlay
