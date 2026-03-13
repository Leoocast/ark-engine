local commands = {}
local commands_help = {}

-- Helper to parse numbers
local function tonum(str)
  return tonumber(str) or 0
end

-- Give Score
-- usage: give <amount>
commands.give = function(args)
  local amount = tonum(args[1])
  if amount == 0 then
    print("Usage: give <amount>")
    return
  end

  Ark.state:addScore(amount)
  print("Added " .. amount .. " score. Total: " .. Ark.state.score)
end
commands_help.give = "give <amount> - Adds score."

-- Help
commands.help = function(args)
  local cmdName = args[1]
  if cmdName and commands[cmdName] then
    print(cmdName .. ": " .. (commands_help[cmdName] or "No description available."))
    return
  end

  print("Available commands:")
  local list = {}
  for k, _ in pairs(commands) do
    table.insert(list, k)
  end
  table.sort(list)
  print(table.concat(list, ", "))
  print("Type 'help <command>' for more info.")
end
commands_help.help = "help [cmd] - Lists commands or shows info for a specific one."

-- System
commands.exit = function()
  love.event.quit()
end
commands_help.exit = "exit - Quit the game."

commands.restart = function()
  love.event.quit("restart")
end
commands_help.restart = "restart - Restart the game."

commands.fps = function()
  print("FPS: " .. love.timer.getFPS())
end
commands_help.fps = "fps - Show current FPS."

return commands
