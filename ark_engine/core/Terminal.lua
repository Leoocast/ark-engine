---@diagnostic disable: duplicate-set-field, param-type-mismatch
local View = require("ark_engine.core.View")
local utf8 = require("utf8")
local Terminal = setmetatable({}, { __index = View })
Terminal.__index = Terminal

function Terminal:new()
  local instance = View.new(self)
  instance.name = "Terminal"

  -- Config
  instance.heightRatio = 0.5
  instance.bgColor = { 0, 0, 0, 0.9 }
  instance.prompt = "Ark > "
  instance.font = love.graphics.getFont() -- default font

  -- State
  instance.active = false
  instance.isOpen = false
  -- Start hidden (bottom)
  instance.y = Ark.display.height
  instance.targetY = instance.y

  -- Input
  instance.inputBuffer = ""
  instance.cursorPos = 0 -- 0-based index from end
  instance.cursorTimer = 0
  instance.showCursor = true

  -- Key Repeat
  instance.heldKey = nil
  instance.repeatTimer = 0
  instance.initialRepeatDelay = 0.4
  instance.repeatInterval = 0.05

  -- History
  instance.history = {} -- Log output
  instance.maxHistory = 50
  instance.commandHistory = {} -- Input history
  instance.historyIndex = 0

  -- Scroll
  instance.scrollOffset = 0
  instance.lineHeight = 14

  -- Commands registry
  instance.commands = require("src.data.commands")
  instance.aliases = {}

  -- Capture initial print to route to terminal history
  local oldPrint = print
  print = function(...)
    local str = ""
    local n = select("#", ...)
    for i = 1, n do
      local v = tostring(select(i, ...))
      str = str .. (i > 1 and "\t" or "") .. v
    end
    -- Heuristic coloring
    local color = { 1, 1, 1, 0.8 } -- Default white
    if str:find("Error:") or str:find("stack traceback:") then
      color = { 1, 0.4, 0.4, 1 } -- Red
    elseif str:sub(1, #instance.prompt) == instance.prompt then
      color = { 1, 1, 0, 1 } -- Yellow (Command echo)
    elseif str:find("Added") or str:find("Healed") or str:find("Switching") then
      color = { 0.4, 1, 0.4, 1 } -- Green (Success msg)
    end

    instance:log(str, color)
    oldPrint(...)
  end

  instance:loadAliases()
  console.loadWatchers()

  return instance
end

function Terminal:getNeededHeight()
  local padding = 5
  local h = (#self.history + 1) * self.lineHeight + padding * 2
  return math.min(h, Ark.display.height * self.heightRatio)
end

function Terminal:saveAliases()
  local data = ""
  for k, v in pairs(self.aliases) do
    data = data .. k .. "=" .. v .. "\n"
  end
  love.filesystem.write("aliases.txt", data)
end

function Terminal:loadAliases()
  if not love.filesystem.getInfo("aliases.txt") then
    return
  end

  local content, size = love.filesystem.read("aliases.txt")
  if not content then
    return
  end

  for line in content:gmatch("[^\r\n]+") do
    local name, target = line:match("([^=]+)=(.*)")
    if name and target then
      self.aliases[name] = target
    end
  end
end

function Terminal:log(text, color)
  -- Default color: White
  local entry = { text = tostring(text), color = color or { 1, 1, 1, 0.8 } }
  table.insert(self.history, entry)

  if #self.history > self.maxHistory then
    table.remove(self.history, 1)
  end
  -- Auto-scroll to bottom on new log
  self.scrollOffset = 0
end

function Terminal:wheelmoved(x, y)
  if not self.isOpen then
    return
  end
  if y > 0 then
    -- Scroll UP (Historia vieja)
    self.scrollOffset = math.min(self.scrollOffset + 1, math.max(0, #self.history - 2))
  elseif y < 0 then
    -- Scroll DOWN (Historia nueva)
    self.scrollOffset = math.max(0, self.scrollOffset - 1)
  end
end

function Terminal:clear()
  self.history = {}
end

function Terminal:autocomplete()
  local buffer = self.inputBuffer
  -- Si el buffer está vacío, no hacemos nada (o podríamos listar todo, pero mejor no spam)
  if buffer == "" then
    return
  end

  -- Buscar coincidencias
  local matches = {}
  for cmd, _ in pairs(self.commands) do
    if cmd:find("^" .. buffer) then
      table.insert(matches, cmd)
    end
  end

  if #matches == 1 then
    -- Completar
    -- Completar
    self.inputBuffer = matches[1] .. " "
    self.cursorPos = 0
  elseif #matches > 1 then
    -- Listar opciones
    self:log("Possible commands:", { 0.5, 0.5, 0.5, 1 })
    table.sort(matches)
    for _, match in ipairs(matches) do
      self:log("  " .. match, { 1, 1, 1, 1 })
    end
  end
end

function Terminal:toggle()
  self.isOpen = not self.isOpen

  if self.isOpen then
    self.active = true
    self.visible = true

    -- Reset input state
    self.inputBuffer = ""
    self.cursorPos = 0
    self.heldKey = nil
    self.historyIndex = #self.commandHistory + 1

    -- targetY will be handled by update() lerp
  else
    -- Target: Below screen with flux for slide out
    flux.to(self, 0.3, { y = Ark.display.height }):ease("quadout"):oncomplete(function()
      if not self.isOpen then
        -- Deactivate only after animation finishes
        self.active = false
      end
    end)
  end
end

function Terminal:update(dt)
  View.update(self, dt)

  -- Dynamic Height / Slide Up
  if self.isOpen then
    local targetY = Ark.display.height - self:getNeededHeight()
    self.y = self.y + (targetY - self.y) * 15 * dt
    -- Snap if very close
    if math.abs(self.y - targetY) < 0.1 then
      self.y = targetY
    end
  end

  -- Cursor blink
  self.cursorTimer = self.cursorTimer + dt
  if self.cursorTimer >= 0.5 then
    self.cursorTimer = self.cursorTimer - 0.5
    self.showCursor = not self.showCursor
  end

  -- Key Repeat
  if self.heldKey then
    self.repeatTimer = self.repeatTimer - dt
    if self.repeatTimer <= 0 then
      self:handleKey(self.heldKey)
      self.repeatTimer = self.repeatInterval
    end
  end
end

function Terminal:backspace()
  require("utf8")
  local len = utf8.len(self.inputBuffer)
  local pos = len - self.cursorPos
  if pos > 0 then
    local byteoffset_start = utf8.offset(self.inputBuffer, pos)
    local byteoffset_end = utf8.offset(self.inputBuffer, pos + 1) or (#self.inputBuffer + 1)
    self.inputBuffer = string.sub(self.inputBuffer, 1, byteoffset_start - 1)
      .. string.sub(self.inputBuffer, byteoffset_end)
  end
end

function Terminal:draw()
  local w = Ark.display.width
  local y = self.y
  local h = math.max(0, Ark.display.height - y) -- Height is dynamic based on slide position

  -- Background
  love.graphics.setColor(self.bgColor)
  love.graphics.rectangle("fill", 0, y, w, h)

  -- Separator line (now at the top border)
  love.graphics.setColor(1, 1, 1, 0.3)
  love.graphics.line(0, y, w, y)

  -- Content clipping
  love.graphics.setScissor(0, y, w, h)

  local lineHeight = self.lineHeight
  local padding = 5
  local inputY = y + h - lineHeight - padding

  -- Input Line
  self:drawInputLine(padding, inputY)

  -- History (bottom-up with scroll)
  local historyY = inputY - lineHeight
  local startIndex = #self.history - self.scrollOffset

  for i = startIndex, 1, -1 do
    local entry = self.history[i]
    if entry then
      love.graphics.setColor(entry.color)
      love.graphics.print(entry.text, padding, historyY)
      historyY = historyY - lineHeight
      if historyY < y then
        break
      end
    end
  end

  -- Scrollbar
  if #self.history > 0 then
    local totalHistoryHeight = #self.history * self.lineHeight
    local visibleHeight = h - lineHeight - padding * 2

    if totalHistoryHeight > visibleHeight then
      local trackHeight = inputY - y - padding
      local thumbHeight = math.max(20, trackHeight * (visibleHeight / totalHistoryHeight))
      local maxOffset = math.max(1, #self.history)
      local scrollProgress = self.scrollOffset / maxOffset

      -- Thumb Y (0 at bottom)
      local thumbYbase = inputY - thumbHeight
      local thumbY = thumbYbase - (trackHeight - thumbHeight) * scrollProgress

      love.graphics.setColor(1, 1, 1, 0.3)
      love.graphics.rectangle("fill", w - 10, thumbY, 6, thumbHeight, 3)
    end
  end

  love.graphics.setScissor()
  love.graphics.setColor(1, 1, 1)
end

function Terminal:keypressed(key)
  -- Toggle key (handled here because global view consumes input)
  if key == "`" then
    self:toggle()
    return
  end

  if key == "tab" then
    if not self.isOpen then
      self:toggle()
    else
      self:autocomplete()
    end
    return
  end

  if (key == "return" or key == "kpenter") and not self.isOpen then
    self:toggle()
    return
  end

  -- Shortcuts (Ctrl or Cmd)
  local isCtrl = love.keyboard.isDown("lctrl") or love.keyboard.isDown("rctrl")
  local isCmd = love.keyboard.isDown("lgui") or love.keyboard.isDown("rgui")

  if isCtrl or isCmd then
    if key == "l" then
      self:clear()
      return
    elseif key == "v" then
      -- Paste from clipboard
      local text = love.system.getClipboardText()
      if text and text ~= "" then
        self:textinput(text)
      end
      return
    elseif key == "c" then
      -- Copy to clipboard
      if self.inputBuffer ~= "" then
        love.system.setClipboardText(self.inputBuffer)
      end
      return
    elseif key == "x" then
      -- Cut to clipboard
      if self.inputBuffer ~= "" then
        love.system.setClipboardText(self.inputBuffer)
        self.inputBuffer = ""
        self.cursorPos = 0
        self.showCursor = true
        self.cursorTimer = 0
      end
      return
    end
  end

  if not self.isOpen then
    return
  end

  if key == "return" or key == "kpenter" then
    self:execute()
  elseif key == "backspace" or key == "delete" or key == "left" or key == "right" or key == "up" or key == "down" then
    self:handleKey(key)
    self.heldKey = key
    self.repeatTimer = self.initialRepeatDelay or 0.4
  elseif key == "home" then
    self.cursorPos = utf8.len(self.inputBuffer)
  elseif key == "end" then
    self.cursorPos = 0
  end
end

function Terminal:keyreleased(key)
  if key == self.heldKey then
    self.heldKey = nil
  end
end

function Terminal:handleKey(key)
  require("utf8") -- Ensure utf8 is loaded for this function
  if key == "backspace" then
    self:backspace()
  elseif key == "delete" then
    -- Forward delete
    -- Logic: remove char at (len - cursorPos)
    local len = utf8.len(self.inputBuffer)
    local pos = len - self.cursorPos
    -- If pos < len, there is a char to the right
    if pos < len then
      local byteoffset = utf8.offset(self.inputBuffer, pos + 1)
      local next_byteoffset = utf8.offset(self.inputBuffer, pos + 2) or (#self.inputBuffer + 1)
      self.inputBuffer = string.sub(self.inputBuffer, 1, byteoffset - 1)
        .. string.sub(self.inputBuffer, next_byteoffset)
      -- Cursor stays at same visual position (but index changes relative to string?)
      -- Actually, cursorPos is from END. So if string shrinks, cursorPos might need adjustment?
      -- No, cursorPos is distance from end. String shrank by 1 char.
      -- If we delete char to right, distance from end decreases by 1.
      self.cursorPos = math.max(0, self.cursorPos - 1)
    end
  elseif key == "left" then
    local len = utf8.len(self.inputBuffer)
    if self.cursorPos < len then
      self.cursorPos = self.cursorPos + 1
      self.showCursor = true
      self.cursorTimer = 0
    end
  elseif key == "right" then
    if self.cursorPos > 0 then
      self.cursorPos = self.cursorPos - 1
      self.showCursor = true
      self.cursorTimer = 0
    end
  elseif key == "up" then
    if self.historyIndex > 1 then
      self.historyIndex = self.historyIndex - 1
      self.inputBuffer = self.commandHistory[self.historyIndex] or ""
      self.cursorPos = 0
    end
  elseif key == "down" then
    if self.historyIndex <= #self.commandHistory then
      self.historyIndex = self.historyIndex + 1
      if self.historyIndex > #self.commandHistory then
        self.inputBuffer = ""
        self.cursorPos = 0
      else
        self.inputBuffer = self.commandHistory[self.historyIndex] or ""
        self.cursorPos = 0
      end
    end
  end
end

function Terminal:textinput(t)
  if not self.isOpen then
    return
  end
  if t ~= "`" then -- Ignore toggle key character
    local len = utf8.len(self.inputBuffer)
    local pos = len - self.cursorPos
    local byteoffset = utf8.offset(self.inputBuffer, pos + 1) or (#self.inputBuffer + 1)

    self.inputBuffer = string.sub(self.inputBuffer, 1, byteoffset - 1) .. t .. string.sub(self.inputBuffer, byteoffset)

    -- Keep cursor visible while typing
    self.showCursor = true
    self.cursorTimer = 0
  end
end

function Terminal:drawInputLine(x, y)
  local font = love.graphics.getFont()

  -- 1. Draw Prompt
  love.graphics.setColor(1, 1, 1) -- White prompt
  love.graphics.print(self.prompt, x, y)
  local currentX = x + font:getWidth(self.prompt)

  -- 2. Handle Logic (Lua vs Command)
  if self.inputBuffer:sub(1, 1) == "!" then
    -- LUA SYNTAX HIGHLIGHTING
    local luaContent = self.inputBuffer

    -- Precise tokenization for Lua
    local i = 1
    while i <= #luaContent do
      local char = luaContent:sub(i, i)
      local color = { 1, 1, 1 }
      local matchStr = char

      -- ! and symbols (Red)
      if char:match("[!%.,=%+%-%*%/%^%%#%&%|%<%>%~%{%}%[%]%(%)]") then
        color = { 1, 0.4, 0.4 } -- Red
      -- Numbers (Green)
      elseif char:match("%d") then
        matchStr = luaContent:match("^%d+%.?%d*", i)
        color = { 0.4, 1, 0.4 } -- Green
      -- Strings (Green)
      elseif char == '"' or char == "'" then
        local quote = char
        matchStr = luaContent:match("^" .. quote .. ".-" .. quote, i) or luaContent:match("^" .. quote .. ".*", i)
        color = { 0.4, 1, 0.4 } -- Green
      -- Identifiers (Blue)
      elseif char:match("[%a%_]") then
        matchStr = luaContent:match("^[%w%_]+", i)
        color = { 0.4, 0.6, 1 } -- Blue
      end

      love.graphics.setColor(color)
      love.graphics.print(matchStr, currentX, y)
      currentX = currentX + font:getWidth(matchStr)
      i = i + #matchStr
    end
  else
    -- NORMAL COMMAND HIGHLIGHTING
    local tokens = {}
    local currentToken = ""
    for i = 1, #self.inputBuffer do
      local char = self.inputBuffer:sub(i, i)
      if char == " " then
        table.insert(tokens, currentToken)
        table.insert(tokens, " ")
        currentToken = ""
      else
        currentToken = currentToken .. char
      end
    end
    table.insert(tokens, currentToken)

    local isCmd = true
    local cmdValid = false
    local currentCmd = nil
    for _, token in ipairs(tokens) do
      if token == " " then
        currentX = currentX + font:getWidth(" ")
      elseif token ~= "" then
        if isCmd then
          currentCmd = token
          if self.commands[token] then
            love.graphics.setColor(0, 1, 0) -- Green
            cmdValid = true
          else
            love.graphics.setColor(1, 1, 1)
            cmdValid = false
          end
          isCmd = false
        else
          if cmdValid then
            if currentCmd == "state" and token == "to" then
              love.graphics.setColor(1, 0.4, 0.4) -- Red for 'to'
            elseif currentCmd == "state" and tokens[_ - 2] == "to" then
              love.graphics.setColor(0.4, 1, 0.4) -- Green for value after 'to'
            else
              love.graphics.setColor(0.4, 0.6, 1) -- Blueish
            end
          else
            love.graphics.setColor(1, 1, 1)
          end
        end
        love.graphics.print(token, currentX, y)
        currentX = currentX + font:getWidth(token)
      end
    end

    -- GHOST HINTS
    if self.inputBuffer ~= "" and self.cursorPos == 0 then
      local hint = nil
      -- Sort command names to get more predictable results (first alphabetical)
      local cmdNames = {}
      for name, _ in pairs(self.commands) do
        table.insert(cmdNames, name)
      end
      table.sort(cmdNames)

      for _, cmd in ipairs(cmdNames) do
        if cmd:find("^" .. self.inputBuffer) and cmd ~= self.inputBuffer then
          hint = cmd:sub(#self.inputBuffer + 1)
          break
        end
      end
      if hint then
        love.graphics.setColor(1, 1, 1, 0.3)
        love.graphics.print(hint, currentX, y)
      end
    end
  end

  -- 4. Draw Cursor
  if self.showCursor then
    love.graphics.setColor(0, 1, 0) -- Green cursor

    local preCursorStr = ""
    local len = utf8.len(self.inputBuffer)
    local pos = len - self.cursorPos

    if pos > 0 then
      local byteoffset = utf8.offset(self.inputBuffer, pos + 1)
      if not byteoffset then
        byteoffset = #self.inputBuffer + 1
      end
      preCursorStr = string.sub(self.inputBuffer, 1, byteoffset - 1)
    end

    local cursorVisualX = x + font:getWidth(self.prompt .. preCursorStr)
    love.graphics.print("_", cursorVisualX, y)
  end
end

function Terminal:execute()
  local cmdStr = self.inputBuffer
  if cmdStr == "" then
    return
  end

  self:log(self.prompt .. cmdStr, { 1, 1, 0, 1 }) -- Log command (Yellow)

  -- Prevent duplicates in history
  local lastCmd = self.commandHistory[#self.commandHistory]
  if lastCmd ~= cmdStr then
    table.insert(self.commandHistory, cmdStr)
  end
  self.historyIndex = #self.commandHistory + 1
  self.inputBuffer = ""
  self.cursorPos = 0

  -- Handle Direct Lua Execution (!)
  if cmdStr:sub(1, 1) == "!" then
    local luaCode = cmdStr:sub(2):match("^%s*(.-)%s*$")
    if luaCode == "" then
      return
    end

    -- Try as expression first (return ...)
    local fn, err = load("return " .. luaCode)
    if not fn then
      -- Try as statement
      fn, err = load(luaCode)
    end

    if fn then
      local function handleResults(status, ...)
        if not status then
          print("Lua Error: " .. tostring(...))
        elseif select("#", ...) > 0 then
          print(...)
        end
      end
      handleResults(pcall(fn))
    else
      print("Lua Syntax Error: " .. tostring(err))
    end
    return
  end

  -- Parse command
  local args = {}
  for word in cmdStr:gmatch("%S+") do
    table.insert(args, word)
  end

  if #args == 0 then
    return
  end

  -- 1. Handle Alias Commands
  local primary = args[1]
  if primary == "alias" then
    local name = args[2]
    local target = table.concat(args, " ", 3)

    if not name then
      -- List all
      print("Current Aliases:")
      local found = false
      for k, v in pairs(self.aliases) do
        print("  " .. k .. " -> " .. v)
        found = true
      end
      if not found then
        print("  (No aliases set)")
      end
      return
    end

    if name == "clear" then
      self.aliases = {}
      self:saveAliases()
      print("All aliases cleared.")
      return
    end

    if target == "" then
      print("Usage: alias <name> <cmd...>")
      print("Use 'unalias <name>' to remove a specific one.")
    else
      self.aliases[name] = target
      self:saveAliases()
      print("Alias set: " .. name .. " -> " .. target)
    end
    return
  end

  if primary == "unalias" then
    local name = args[2]
    if not name then
      print("Usage: unalias <name>")
      return
    end
    if self.aliases[name] then
      self.aliases[name] = nil
      self:saveAliases()
      print("Alias removed: " .. name)
    else
      print("Alias not found: " .. name)
    end
    return
  end

  -- 2. Resolve Alias
  local cmdName = args[1]
  if self.aliases[cmdName] then
    -- Expand alias: replace first word with target
    local expansion = self.aliases[cmdName]
    local remaining = cmdStr:sub(#cmdName + 1)
    cmdStr = expansion .. remaining

    -- Re-parse expanded command
    args = {}
    for word in cmdStr:gmatch("%S+") do
      table.insert(args, word)
    end
    cmdName = table.remove(args, 1)
  else
    cmdName = table.remove(args, 1)
  end

  if self.commands[cmdName] then
    local status, err = pcall(self.commands[cmdName], args)
    if not status then
      print("Command Error: " .. tostring(err))
    end
  else
    self:log("Unknown command: " .. tostring(cmdName), { 1, 0.4, 0.4, 1 })
  end
end

return Terminal
