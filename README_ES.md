<p align="center">
  <img src="ark_engine/assets/logo.png" alt="ArkEngine Logo" width="350">
</p>

Proyecto base para juegos 2D con **LÖVE 11.5** y **Ark Engine**.

> 📖 [English Documentation](README.md)

## Requisitos

- [LÖVE 11.5+](https://love2d.org/)

## Cómo correr

```bash
love .
```

## Estructura

```
├── ark_config.lua        ← Config del engine (resolución, título, escenas)
├── main.lua              ← Entry point LÖVE
├── ark_engine/           ← Engine (no tocar a menos que sea necesario)
│   ├── core/             ← Scene, View, Entity, Terminal
│   ├── managers/         ← Display, Scene, Sprite, Text, UI
│   ├── components/       ← Panel, Button, Overlay, Fade
│   ├── helpers/          ← Console, Helpers
│   └── fonts/            ← Fuentes del engine
├── libs/                 ← flux (tweens), lurker (hot-reload)
├── assets/               ← Spritesheets y recursos del juego
└── src/
    ├── gamestate.lua     ← Estado global del juego
    ├── data/
    │   ├── SpritesDef.lua  ← Definiciones de sprites
    │   └── commands.lua    ← Comandos de la terminal de debug
    ├── scenes/           ← Escenas del juego (heredan de Scene)
    └── views/            ← Views/modales (heredan de View)
```

## Controles (Template)

| Tecla                     | Acción                  |
| ------------------------- | ----------------------- |
| `Space`                   | Suma score              |
| `Esc`                     | Pausa / Cerrar terminal |
| `` ` `` / `Tab` / `Enter` | Abrir terminal de debug |
| `Q` (en pausa)            | Salir del juego         |
| `Cmd+R`                   | Recargar escena actual  |

## Terminal de Debug

Abre con `` ` `` y escribe comandos:

- `give <n>` — Suma puntos al score
- `help` — Lista comandos disponibles
- `fps` — Muestra FPS actual
- `exit` / `restart` — Cerrar o reiniciar

## Cómo agregar una escena

1. Crear `src/scenes/mi_escena.lua`:

```lua
local Scene = require("ark_engine.core.Scene")
local MiEscena = Scene:new()

function MiEscena:onEnter()
  -- setup
end

function MiEscena:onDraw()
  -- render
end

function MiEscena:onKeyPressed(key)
  -- input
end

return MiEscena
```

2. Registrarla en `ark_config.lua`:

```lua
SCENES = {
  MI_ESCENA = require("src.scenes.mi_escena"),
}
```

3. Navegar a ella: `Ark.scene:play(SCENES.MI_ESCENA)`

## Cómo agregar sprites

1. Agregar la imagen a `assets/`
2. Registrar en `src/data/SpritesDef.lua`:

```lua
local SPRITESHEETS = {
  "assets/mi_spritesheet.png",  -- sheetIndex = 1
}

local SPRITE_DEFINITIONS = {
  mi_sprite = { sheetIndex = 0, x = 0, y = 0, w = 16, h = 16 },
}
```

3. Dibujar: `Ark.spritesheet:draw(Ark.sprites.mi_sprite, x, y)`

> El pivote por defecto es **bottom-center** `(w/2, h)`.

## Views (Modales / Overlays)

Las Views bloquean el input de la escena debajo. Ideales para pausas, menús, popups.

```lua
local View = require("ark_engine.core.View")

local MiView = setmetatable({}, { __index = View })
MiView.__index = MiView

function MiView:new(scene)
  local instance = View.new(self, scene)
  instance.active = false
  instance.visible = false
  return instance
end

function MiView:onEnter()
  self.active = true
  self.visible = true
end

function MiView:onExit()
  self.active = false
  self.visible = false
end

function MiView:onDraw()
  love.graphics.setColor(0, 0, 0, 0.5)
  love.graphics.rectangle("fill", 0, 0, Ark.display.width, Ark.display.height)
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.print("Mi Modal", 100, 100)
end

function MiView:onKeyPressed(key)
  if key == "escape" then self:close() end
end

return MiView
```

Desde una escena:

```lua
self:openView(miView)   -- Abre y bloquea input
self:closeView(miView)  -- Cierra manualmente
-- O desde la view: self:close()
```

## Entity

Clase base para objetos con sprite, posición, escala y outline.

```lua
local Entity = require("ark_engine.core.Entity")

local npc = Entity:new({
  id = "npc_01",
  sprite = Ark.sprites.player,
  x = 100,
  y = 150,
  scaleX = 1,
  scaleY = 1,
})

-- En onDraw:
npc:draw()                        -- Normal
npc:draw({ outline = 1 })        -- Outline fino (4 dirs)
npc:draw({ outline = 2 })        -- Outline grueso (8 dirs)
```

Propiedades animables con flux: `x`, `y`, `alpha`, `scaleX`, `scaleY`, `rotation`.

## Ark.text — Texto con Outline

```lua
-- Texto simple con outline negro
Ark.text:draw("Hola!", {
  x = 100, y = 50,
  color = { 1, 1, 1 },
})

-- Texto centrado
Ark.text:draw("Game Over", {
  x = Ark.display.center_x,
  y = Ark.display.center_y,
  align = TEXT_ALIGN.CENTER,
  big = true,       -- 32px
})

-- Texto pequeño
Ark.text:draw("v1.0", {
  x = 4, y = 4,
  small = true,     -- 8px, usa font 04B_03
  bold = false,     -- Outline delgado
})

-- Texto con outline blanco extra
Ark.text:drawWithOutline("SCORE", {
  x = 50, y = 10,
  color = { 255, 200, 0 },
})
```

**Alineaciones disponibles:** `TEXT_ALIGN.TOP_LEFT`, `TOP_CENTER`, `TOP_RIGHT`, `LEFT`, `CENTER`, `RIGHT`, `BOTTOM_LEFT`, `BOTTOM_CENTER`, `BOTTOM_RIGHT`.

## Flux — Tweens y Animaciones

Flux se actualiza automáticamente en el engine. Solo crea tweens:

```lua
-- Mover un entity
flux.to(entity, 0.5, { x = 200, y = 100 })

-- Con easing
flux.to(entity, 0.3, { alpha = 0 }):ease("quadout")

-- Encadenar
flux.to(entity, 0.2, { y = entity.y - 10 })
  :ease("quadout")
  :oncomplete(function()
    flux.to(entity, 0.2, { y = entity.y + 10 }):ease("quadin")
  end)

-- Delay antes de ejecutar
flux.to(entity, 0.5, { x = 300 }):delay(1.0)
```

**Easings comunes:** `"linear"`, `"quadin"`, `"quadout"`, `"quadinout"`, `"cubicin"`, `"cubicout"`, `"backin"`, `"backout"`, `"elasticout"`.

## Sequences — Cadenas de Eventos

Cada escena tiene un `self.seq` automático para coroutines temporales:

```lua
function MiEscena:onEnter()
  self.seq:exec(function(seq)
    print("Empieza!")
    seq:wait(1.0)          -- Espera 1 segundo

    print("Moviendo...")
    flux.to(entity, 0.5, { x = 200 })
    seq:wait(0.5)          -- Espera a que termine el tween

    print("¡Listo!")
  end)
end
```

> `seq:wait(n)` pausa la coroutine N segundos. Ideal para cutscenes, tutoriales, animaciones multi-fase.

## Components

### Panel

```lua
local Panel = require("ark_engine.components.Panel")

local panel = Panel:new({
  title = "REWARDS",
  x = 40, y = 40,
  w = 240, h = 160,
  bgColor = { 0, 0, 0 },
  borderColor = { 255, 255, 0 },
  render = function(alpha, w, h)
    -- Dibujar contenido relativo al panel
    love.graphics.setColor(1, 1, 1, alpha)
    love.graphics.print("Contenido aquí", 10, 30)
  end,
})

panel:fadeIn(0.3)    -- Aparece con fade
panel:fadeOut(0.3)   -- Desaparece con fade
panel:draw()         -- En onDraw de la escena
```

### Overlay

```lua
local Overlay = require("ark_engine.components.Overlay")
-- Fondo oscuro semi-transparente, típico detrás de modales
```

### Fade

```lua
local Fade = require("ark_engine.components.Fade")
-- Transiciones de pantalla completa (fade in/out)
```

## Agregar comandos de Terminal

En `src/data/commands.lua`:

```lua
commands.mi_comando = function(args)
  local valor = tonumber(args[1]) or 0
  print("Recibido: " .. valor)
end
commands_help.mi_comando = "mi_comando <valor> - Descripción."
```

Uso en terminal: `mi_comando 42`

## Display — Valores Útiles

```lua
Ark.display.width       -- Ancho del canvas (320)
Ark.display.height      -- Alto del canvas (240)
Ark.display.center_x    -- Centro X (160)
Ark.display.center_y    -- Centro Y (120)
```

## Hot-Reload

**Lurker** recarga archivos `.lua` automáticamente al guardar. No necesitas reiniciar el juego para ver cambios en código. Solo guarda y observa ✨
