-- SequenceManager.lua
local SequenceManager = {}
SequenceManager.__index = SequenceManager

function SequenceManager.new()
  return setmetatable({
    co = nil,
    waitTime = 0,
    done = true,
  }, SequenceManager)
end

function SequenceManager:reset()
  self.co = nil
  self.waitTime = 0
  self.done = true
end

function SequenceManager:exec(fn)
  -- Esto es peligroso y puede causar bugs, pero por ahora lo dejamos aqui para no crear una nuveva
  -- instancia siempre, despues averiguamos como usar multiple sequence manager
  self:reset()

  self.co = coroutine.create(function()
    fn(self)
  end)
  self.waitTime = 0
  self.done = false
end

function SequenceManager:wait(sec)
  return coroutine.yield(sec or 0)
end

function SequenceManager:update(dt)
  if self.done then
    return
  end

  if self.waitTime > 0 then
    self.waitTime = self.waitTime - dt
    return
  end

  local ok, w = coroutine.resume(self.co)
  if not ok then
    error(w)
  end

  if coroutine.status(self.co) == "dead" then
    self.done = true
  else
    self.waitTime = w or 0
  end
end

return SequenceManager
