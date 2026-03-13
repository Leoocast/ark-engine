-- Rutas de spritesheets a cargar
local SPRITESHEETS = {
  "assets/spritesheet.png",
}

-- Definiciones de sprites con sus coordenadas
local SPRITE_DEFINITIONS = {
  player = {
    sheetIndex = 1,
    x = 0,
    y = 0,
    w = 16,
    h = 32,
  },
}

return {
  SPRITESHEETS = SPRITESHEETS,
  SPRITE_DEFINITIONS = SPRITE_DEFINITIONS,
}
