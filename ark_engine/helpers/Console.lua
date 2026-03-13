-- console.lua
-- Uso:
--   local console = require("console")
--   console.log("hola", 123, { a = 1 })
--   console.logm(player) -- incluye metatable
--   console.watch("phase", function() return battle.phase end)
--   console.tick()
--   console.time("draw"); ...; console.timeEnd("draw")
--   console.trace("event", "x", 1)
--   console.drawTrace(5, 60, 12)
--   console.warn_once("hand_nil", "deck.hand nil", arrow.pos)
--   console.assert(battle.selectedCard ~= nil, "selectedCard nil", battle.phase)
--
-- Overlay watchers:
--   console.drawWatchers(3, 15, { highlightChanges = true, changedColor = {0,255,0}, dotColor = {0,255,0} })

local console = {}

-- ---------- internals (pretty printer) ----------

local function _type_rank(v)
  local t = type(v)
  return (t == "number" and 1)
    or (t == "string" and 2)
    or (t == "boolean" and 3)
    or (t == "table" and 4)
    or (t == "function" and 5)
    or (t == "userdata" and 6)
    or (t == "thread" and 7)
    or 8
end

local function _is_identifier(s)
  return type(s) == "string" and s:match("^[_%a][_%w]*$") ~= nil
end

local function _trim(s)
  return s:match("^%s*(.-)%s*$")
end

local function _quote(s)
  return string.format("%q", s)
end

local function _is_array(t)
  if type(t) ~= "table" then
    return false
  end
  local n = #t
  for k in pairs(t) do
    if type(k) ~= "number" or k < 1 or k % 1 ~= 0 or k > n then
      return false
    end
  end
  return true
end

local function _merge(dst, src)
  if not src then
    return dst
  end
  for k, v in pairs(src) do
    dst[k] = v
  end
  return dst
end

local function _pretty(v, opts, depth, seen)
  opts = opts or {}
  depth = depth or 0
  seen = seen or {}

  local tv = type(v)

  if tv == "string" then
    return _quote(v)
  end

  if tv ~= "table" then
    return tostring(v)
  end

  if seen[v] then
    return "<cycle>"
  end
  seen[v] = true

  local maxDepth = opts.maxDepth or 6
  if depth >= maxDepth then
    seen[v] = nil
    return "{…}"
  end

  local indentStr = string.rep(" ", opts.indent or 2)
  local pad = string.rep(indentStr, depth + 1)
  local pad0 = string.rep(indentStr, depth)

  -- Arrays como [ a, b, c ]
  if (opts.arrayStyle ~= "Table") and _is_array(v) then
    if #v == 0 then
      seen[v] = nil
      return "[]"
    end

    local maxItems = opts.maxItems or math.huge
    local parts = {}
    local limit = math.min(#v, maxItems)

    for i = 1, limit do
      parts[#parts + 1] = _pretty(v[i], opts, depth + 1, seen)
    end
    if #v > maxItems then
      parts[#parts + 1] = "…"
    end

    local out = "[ " .. table.concat(parts, ", ") .. " ]"
    seen[v] = nil
    return out
  end

  -- Tabla general (keys ordenadas)
  local keys = {}
  for k in pairs(v) do
    keys[#keys + 1] = k
  end

  table.sort(keys, function(a, b)
    local ra, rb = _type_rank(a), _type_rank(b)
    if ra ~= rb then
      return ra < rb
    end
    if type(a) == "number" and type(b) == "number" then
      return a < b
    end
    if type(a) == "string" and type(b) == "string" then
      return a < b
    end
    return tostring(a) < tostring(b)
  end)

  local mt = opts.showMetatable and getmetatable(v) or nil

  if #keys == 0 and not mt then
    seen[v] = nil
    return "{}"
  end

  local out = { "{\n" }
  local maxItems = opts.maxItems or math.huge
  local count = 0

  for _, k in ipairs(keys) do
    count = count + 1
    if count > maxItems then
      out[#out + 1] = pad .. "…\n"
      break
    end

    local keyStr
    if _is_identifier(k) then
      keyStr = k
    else
      keyStr = "[" .. _pretty(k, opts, depth + 1, seen) .. "]"
    end

    local valStr = _pretty(v[k], opts, depth + 1, seen)
    out[#out + 1] = pad .. keyStr .. " = " .. valStr .. ",\n"
  end

  if mt ~= nil then
    out[#out + 1] = pad .. "<metatable> = " .. _pretty(mt, opts, depth + 1, seen) .. ",\n"
  end

  out[#out + 1] = pad0 .. "}"
  seen[v] = nil
  return table.concat(out)
end

local function _make_logger(optsOverride)
  local base = {
    indent = 2,
    maxDepth = 6,
    maxItems = 80,
    arrayStyle = "Bracket", -- arrays como [ ... ]
    showMetatable = false,
  }
  _merge(base, optsOverride)

  return function(...)
    local n = select("#", ...)
    if n == 0 then
      print()
      return
    end

    local parts = {}
    for i = 1, n do
      parts[i] = _pretty(select(i, ...), base, 0, {})
    end
    print(table.concat(parts, " "))
  end
end

local function _now()
  if love and love.timer and love.timer.getTime then
    return love.timer.getTime()
  end
  return os.clock()
end

local function _to_line(...)
  local n = select("#", ...)
  if n == 0 then
    return ""
  end

  local opts = {
    indent = 2,
    maxDepth = 4,
    maxItems = 40,
    arrayStyle = "Bracket",
    showMetatable = false,
  }

  local parts = {}
  for i = 1, n do
    parts[i] = _pretty(select(i, ...), opts, 0, {})
  end
  return table.concat(parts, " ")
end

-- Watchers overlay: display sin comillas para strings
local function _watchDisplay(v)
  local tv = type(v)
  if tv == "string" then
    return v -- sin comillas
  end
  if v == nil or tv == "number" or tv == "boolean" then
    return tostring(v)
  end
  return _to_line(v) -- tables / userdata / etc
end

-- ---------- public API: log ----------

console.log = _make_logger({ showMetatable = false })
console.logm = _make_logger({ showMetatable = true }) -- m = metatable

-- ---------- warn_once ----------

local _warned = {}

function console.warn_once(key, ...)
  if _warned[key] then
    return
  end
  _warned[key] = true
  console.log("[WARN_ONCE]", key, ...)
end

function console.resetWarn(key)
  if key == nil then
    _warned = {}
  else
    _warned[key] = nil
  end
end

-- ---------- assert ----------

function console.assert(cond, ...)
  if cond then
    return
  end
  local msg = _to_line(...)
  if msg == "" then
    msg = "Assertion failed"
  end
  console.log("[ASSERT]", msg)
  error(msg, 2)
end

-- ---------- time / timeEnd ----------

local _timers = {}

function console.time(label)
  _timers[label] = _now()
end

function console.timeEnd(label)
  local t0 = _timers[label]
  if not t0 then
    console.log("[TIME]", label, "no tiene start (llama console.time primero)")
    return
  end
  local dt = (_now() - t0) * 1000
  _timers[label] = nil
  console.log(string.format("[TIME] %s: %.3fms", tostring(label), dt))
end

-- ---------- trace (ring buffer) ----------

local _trace = {}
local _traceMax = 80

function console.setTraceMax(n)
  _traceMax = math.max(1, tonumber(n) or _traceMax)
end

function console.trace(...)
  local line = _to_line(...)
  _trace[#_trace + 1] = line
  if #_trace > _traceMax then
    table.remove(_trace, 1)
  end
end

function console.clearTrace()
  _trace = {}
end

function console.drawTrace(x, y, maxLines)
  if not (love and love.graphics and love.graphics.print) then
    return
  end

  x = x or 5
  y = y or 60
  maxLines = maxLines or 12

  local start = math.max(1, #_trace - maxLines + 1)
  local yy = y

  for i = start, #_trace do
    love.graphics.print(_trace[i], x, yy)
    yy = yy + 12
  end
end

-- ---------- watch / tick ----------

local _watches = {}
local _watchOrder = {} -- Mantiene el orden de inserción

console._watchHighlightDuration = 0.1
function console.setWatchHighlightDuration(sec)
  console._watchHighlightDuration = tonumber(sec) or 0.1
end

function console.watch(label, getter, opts)
  opts = opts or {}

  -- Si ya existe, solo actualizar el getter (mantener orden)
  if _watches[label] then
    _watches[label].get = getter
    _watches[label].expr = opts.expr or _watches[label].expr
    return
  end

  -- Nuevo watcher: agregar al orden
  _watchOrder[#_watchOrder + 1] = label

  _watches[label] = {
    get = getter,
    expr = opts.expr, -- Store for persistence (from opts)
    last = nil,
    inited = false,

    display = "nil", -- string listo para pintar
    changedUntil = 0, -- tiempo hasta el que se resalta

    showFirst = opts.showFirst == true,
    once = opts.once == true,
  }
end

function console.saveWatchers()
  local data = ""
  for _, label in ipairs(_watchOrder) do
    local w = _watches[label]
    if w and w.expr and not w.once then
      data = data .. label .. "=" .. w.expr .. "\n"
    end
  end
  love.filesystem.write("watchers.txt", data)
end

function console._getWatcher(label)
  return _watches[label]
end

function console.loadWatchers()
  if not love.filesystem.getInfo("watchers.txt") then
    return
  end

  local content, size = love.filesystem.read("watchers.txt")
  if not content then
    return
  end

  for line in content:gmatch("[^\r\n]+") do
    local label, expr = line:match("([^=]+)=(.*)")
    if label and expr then
      label = _trim(label)
      expr = _trim(expr)
      local fn, err = load("return " .. expr)
      if fn then
        console.watch(label, fn, { expr = expr })
      end
    end
  end
end

function console.unwatch(label)
  _watches[label] = nil
  -- Remover del orden
  for i, l in ipairs(_watchOrder) do
    if l == label then
      table.remove(_watchOrder, i)
      break
    end
  end
end

function console.clearWatches()
  _watches = {}
  _watchOrder = {}
end

function console.getWatchLines()
  local lines = {}
  -- Usar _watchOrder para mantener el orden de inserción
  for _, label in ipairs(_watchOrder) do
    local w = _watches[label]
    if w then
      lines[#lines + 1] = { label = label, value = w.display }
    end
  end
  return lines
end

function console.tick()
  for label, w in pairs(_watches) do
    local ok, v = pcall(w.get)
    if not ok then
      v = "<error: " .. tostring(v) .. ">"
    end

    local newDisplay = _watchDisplay(v)

    if not w.inited then
      w.inited = true
      w.last = v
      w.display = newDisplay

      if w.showFirst then
        console.log("[WATCH]", label, "=", v)
        if w.once then
          _watches[label] = nil
        end
      end
    else
      if v ~= w.last then
        w.last = v
        w.display = newDisplay
        w.changedUntil = _now() + (console._watchHighlightDuration or 0.1)

        if w.once then
          _watches[label] = nil
        end
      end
    end
  end
end

-- Helper para dibujar labels con puntos de color (por default verdes)
local function _drawLabelWithColoredDots(label, x, y, normalColor, dotColor)
  local font = love.graphics.getFont()
  local cx = x
  local i = 1

  while i <= #label do
    local ch = label:sub(i, i)

    if ch == "." then
      Ark.text:draw(".", { x = cx, y = y, color = dotColor })
      cx = cx + font:getWidth(".")
      i = i + 1
    else
      local j = i
      while j <= #label and label:sub(j, j) ~= "." do
        j = j + 1
      end
      local run = label:sub(i, j - 1)
      Ark.text:draw(run, { x = cx, y = y, color = normalColor })
      cx = cx + font:getWidth(run)
      i = j
    end
  end

  return cx
end

function console.drawWatchers(x, y, opts)
  if not (love and love.graphics) then
    return
  end

  x = x or 3
  y = y or 15
  opts = opts or {}

  local lines = console.getWatchLines()
  if #lines == 0 then
    return
  end

  local padding = opts.padding or 4
  local lineH = opts.lineHeight or 10
  local bgAlpha = opts.bgAlpha or 0.5
  local width = opts.width

  local labelColor = opts.labelColor or { 224, 215, 32 } -- amarillo
  local dotColor = opts.dotColor or { 0, 255, 0 } -- verde
  local valueColor = opts.valueColor -- nil => default blanco en Ark.text
  local changedColor = opts.changedColor or { 0, 255, 0 } -- verde por defecto
  local highlightChanges = opts.highlightChanges == true

  -- Calcular ancho si no lo das (con font actual)
  if not width and love.graphics.getFont then
    local font = love.graphics.getFont()
    local maxW = 0
    for _, item in ipairs(lines) do
      local s = item.label .. ": " .. tostring(item.value)
      local w = font:getWidth(s)
      if w > maxW then
        maxW = w
      end
    end
    width = maxW + padding * 2 + 2
  end
  width = width or 220

  local height = (#lines * lineH) + padding * 2

  -- Fondo negro
  love.graphics.setColor(0, 0, 0, bgAlpha)
  love.graphics.rectangle("fill", x - 3, y + 1, Ark.display.width, height)
  love.graphics.setColor(1, 1, 1)

  local now = _now()
  local yy = (y - 2) + padding

  for _, item in ipairs(lines) do
    local w = _watches[item.label]
    local isHot = w and w.changedUntil and (w.changedUntil > now) or false

    local lx = x + padding
    local labelText = item.label .. ": "
    local valueText = tostring(item.value)

    if Ark and Ark.text and Ark.text.draw then
      -- Si está hot, resalta también el label (se nota mucho más)
      local labelCol = (highlightChanges and isHot) and changedColor or labelColor

      local endX = _drawLabelWithColoredDots(labelText, lx, yy, labelCol, dotColor)

      local valCol = valueColor
      if highlightChanges and isHot then
        valCol = changedColor
      end

      if valCol then
        Ark.text:draw(valueText, { x = endX, y = yy, color = valCol })
      else
        Ark.text:draw(valueText, { x = endX, y = yy })
      end
    else
      -- fallback simple
      love.graphics.print(labelText .. valueText, lx, yy)
    end

    yy = yy + lineH
  end
end

return console
