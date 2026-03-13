require("ark_config")

local Terminal = require("ark_engine.core.Terminal")

function love.load()
  local terminal = Terminal:new()
  Ark.scene:setGlobalView(terminal)

  Ark.scene:play(SCENES.EXAMPLE)
end

function love.update(dt)
  Ark.scene:update(dt)
end

function love.draw()
  Ark.scene:draw()
end

function love.keypressed(key, scancode, isrepeat)
  Ark.scene:keypressed(key, scancode, isrepeat)
end

function love.keyreleased(key, scancode)
  Ark.scene:keyreleased(key)
end

function love.textinput(t)
  Ark.scene:textinput(t)
end

function love.wheelmoved(x, y)
  Ark.scene:wheelmoved(x, y)
end
