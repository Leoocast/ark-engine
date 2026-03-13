local Scene = require("ark_engine.core.Scene")
local PauseView = require("src.views.pause_view")

local ExampleScene = Scene:new()
ExampleScene.__index = ExampleScene

function ExampleScene:onEnter()
  self.pauseView = PauseView:new(self)
  self.playerX = Ark.display.width / 2
  self.playerY = Ark.display.height / 2 + 16
  self.speed = 150
end

function ExampleScene:onUpdate(dt)
  if love.keyboard.isDown("left") then
    self.playerX = self.playerX - self.speed * dt
  end
  if love.keyboard.isDown("right") then
    self.playerX = self.playerX + self.speed * dt
  end
  if love.keyboard.isDown("up") then
    self.playerY = self.playerY - self.speed * dt
  end
  if love.keyboard.isDown("down") then
    self.playerY = self.playerY + self.speed * dt
  end
end

function ExampleScene:onDraw()
  local w = Ark.display.width
  local h = Ark.display.height

  -- Background
  love.graphics.setColor(0.1, 0.1, 0.15, 1)
  love.graphics.rectangle("fill", 0, 0, w, h)

  -- Text
  love.graphics.setColor(1, 1, 1, 1)
  local text = "Hello from ArkEngine!"
  local font = love.graphics.getFont()
  local tw = font:getWidth(text)
  love.graphics.print(text, math.floor(w / 2 - tw / 2), math.floor(h / 2 + 24))

  -- Player sprite
  love.graphics.setColor(1, 1, 1, 1)
  Ark.spritesheet:draw(Ark.sprites.player, math.floor(self.playerX), math.floor(self.playerY))

  -- Score
  love.graphics.setColor(0.8, 0.8, 0.2, 1)
  love.graphics.print("Score: " .. Ark.state.score, 4, 4)

  -- Hint
  love.graphics.setColor(0.5, 0.5, 0.5, 1)
  love.graphics.print("[Arrows] Move  [Space] +Score  [Esc] Pause", 4, h - 14)

  love.graphics.setColor(1, 1, 1, 1)
end

function ExampleScene:onKeyPressed(key)
  if key == "space" then
    Ark.state:addScore(1)
    print("[GAME] Score: " .. Ark.state.score)
  end

  if key == "escape" then
    self:openView(self.pauseView)
  end
end

return ExampleScene
