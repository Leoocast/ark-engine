-- Helpers: funciones utilitarias globales
-- Se cargan antes que ArkEngine para evitar problemas de orden

local helpers = {}

-- Copia superficial de una tabla indexada
function helpers.shallowCopy(t)
  local copy = {}
  for i, v in ipairs(t) do
    copy[i] = v
  end
  return copy
end
-- Copia profunda robusta (handles metatables and keys)
-- Copia profunda robusta (handles metatables and circular references)
function helpers.deepCopy(orig, copies)
  local orig_type = type(orig)
  local copy
  if orig_type == "table" then
    if copies and copies[orig] then
      copy = copies[orig]
    else
      copy = {}
      if not copies then
        copies = {}
      end
      copies[orig] = copy
      for orig_key, orig_value in next, orig, nil do
        copy[helpers.deepCopy(orig_key, copies)] = helpers.deepCopy(orig_value, copies)
      end
      setmetatable(copy, helpers.deepCopy(getmetatable(orig), copies))
    end
  else -- number, string, boolean, etc
    copy = orig
  end
  return copy
end

function helpers.removeFromTable(tbl, item)
  for i, v in ipairs(tbl) do
    if v == item then
      table.remove(tbl, i)
      return true
    end
  end
  return false
end

-- Helper para combinar tablas
function helpers.mergeTables(...)
  local result = {}
  for _, tbl in ipairs({ ... }) do
    for _, v in ipairs(tbl) do
      table.insert(result, v)
    end
  end
  return result
end

-- Normaliza colores: si algún valor es > 1, asume formato 0-255 y convierte a 0-1
function helpers.normalizeColor(c)
  if not c then
    return { 1, 1, 1, 1 }
  end
  local r, g, b, a = c[1] or 1, c[2] or 1, c[3] or 1, c[4] or 1

  -- Si R, G o B superan 1, normalizamos
  if r > 1 or g > 1 or b > 1 then
    return { r / 255, g / 255, b / 255, a > 1 and a / 255 or a }
  end

  return { r, g, b, a }
end

return helpers
