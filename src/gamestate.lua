local GameState = {}
GameState.__index = GameState

function GameState.new()
  local instance = {
    score = 0,
  }
  return setmetatable(instance, GameState)
end

function GameState:addScore(amount)
  self.score = self.score + (amount or 1)
end

function GameState:resetScore()
  self.score = 0
end

return GameState
