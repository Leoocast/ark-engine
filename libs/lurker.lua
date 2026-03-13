--
-- lurker
--
-- Copyright (c) 2018 rxi
--
-- This library is free software; you can redistribute it and/or modify it
-- under the terms of the MIT license.
--
-- Simplified version without lume dependency

local lurker = { _version = "1.0.1-simple" }

lurker.path = "."
lurker.preswap = function() end
lurker.postswap = function() end
lurker.interval = 0.5
lurker.protected = false
lurker.quiet = false
lurker.lastscan = 0
lurker.files = {}

local function isdir(path)
  local info = love.filesystem.getInfo(path)
  return info and info.type == "directory"
end

local function lastmodified(path)
  local info = love.filesystem.getInfo(path, "file")
  return info and info.modtime or 0
end

local function listdir(path, recursive)
  path = (path == ".") and "" or path
  local t = {}
  local items = love.filesystem.getDirectoryItems(path)
  for _, f in ipairs(items) do
    local fp = path ~= "" and (path .. "/" .. f) or f
    if recursive and isdir(fp) then
      local sub = listdir(fp, true)
      for _, sf in ipairs(sub) do
        table.insert(t, sf)
      end
    else
      table.insert(t, fp)
    end
  end
  return t
end

function lurker.print(...)
  print("[lurker]", ...)
end

function lurker.update()
  local time = love.timer.getTime()
  local diff = time - lurker.lastscan
  if diff > lurker.interval then
    lurker.lastscan = time
    lurker.scan()
  end
end

function lurker.getchanged()
  local changed = {}
  for _, f in ipairs(listdir(lurker.path, true)) do
    if f:match("%.lua$") then
      local mod = lastmodified(f)
      if lurker.files[f] and lurker.files[f] ~= mod then
        table.insert(changed, f)
      end
      lurker.files[f] = mod
    end
  end
  return changed
end

function lurker.modname(f)
  return f:gsub("%.lua$", ""):gsub("[/\\]", ".")
end

function lurker.hotswapfile(f)
  lurker.print("Hotswapping", f)

  if lurker.preswap() then
    lurker.print("Hotswap aborted by preswap")
    return
  end

  local modname = lurker.modname(f)
  package.loaded[modname] = nil

  local ok, err = pcall(require, modname)
  if ok then
    lurker.print("Swapped", f)
  else
    lurker.print("Failed to swap", f, ":", err)
  end

  lurker.postswap()
end

function lurker.scan()
  local changed = lurker.getchanged()
  for _, f in ipairs(changed) do
    lurker.hotswapfile(f)
  end
  return changed
end

-- Initialize file timestamps
for _, f in ipairs(listdir(lurker.path, true)) do
  if f:match("%.lua$") then
    lurker.files[f] = lastmodified(f)
  end
end

return lurker
