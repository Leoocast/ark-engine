<p align="center">
  <img src="ark_engine/assets/logo.png" alt="ArkEngine Logo" width="350">
</p>

Base project for 2D games with **LÖVE 11.5** and **Ark Engine**.

> 📖 [Documentación en Español](README_ES.md)

## Requirements

- [LÖVE 11.5+](https://love2d.org/)

## Getting Started

```bash
love .
```

## Project Structure

```
├── ark_config.lua        ← Engine config (resolution, title, scenes)
├── main.lua              ← LÖVE entry point
├── ark_engine/           ← Engine (avoid modifying unless necessary)
│   ├── core/             ← Scene, View, Entity, Terminal
│   ├── managers/         ← Display, Scene, Sprite, Text, UI
│   ├── components/       ← Panel, Button, Overlay, Fade
│   ├── helpers/          ← Console, Helpers
│   └── fonts/            ← Engine fonts
├── libs/                 ← flux (tweens), lurker (hot-reload)
├── assets/               ← Spritesheets and game resources
└── src/
    ├── gamestate.lua     ← Global game state
    ├── data/
    │   ├── SpritesDef.lua  ← Sprite definitions
    │   └── commands.lua    ← Debug terminal commands
    ├── scenes/           ← Game scenes (extend Scene)
    └── views/            ← Views/modals (extend View)
```

## Controls (Template)

| Key                       | Action                 |
| ------------------------- | ---------------------- |
| `Space`                   | Add score              |
| `Esc`                     | Pause / Close terminal |
| `` ` `` / `Tab` / `Enter` | Open debug terminal    |
| `Q` (in pause)            | Quit game              |
| `Cmd+R`                   | Reload current scene   |

## Debug Terminal

Open with `` ` `` and type commands:

- `give <n>` — Add points to score
- `help` — List available commands
- `fps` — Show current FPS
- `exit` / `restart` — Quit or restart

## Adding a Scene

1. Create `src/scenes/my_scene.lua`:

```lua
local Scene = require("ark_engine.core.Scene")
local MyScene = Scene:new()

function MyScene:onEnter()
  -- setup
end

function MyScene:onDraw()
  -- render
end

function MyScene:onKeyPressed(key)
  -- input
end

return MyScene
```

2. Register it in `ark_config.lua`:

```lua
SCENES = {
  MY_SCENE = require("src.scenes.my_scene"),
}
```

3. Navigate to it: `Ark.scene:play(SCENES.MY_SCENE)`

## Adding Sprites

1. Add the image to `assets/`
2. Register in `src/data/SpritesDef.lua`:

```lua
local SPRITESHEETS = {
  "assets/my_spritesheet.png",  -- sheetIndex = 1
}

local SPRITE_DEFINITIONS = {
  my_sprite = { sheetIndex = 0, x = 0, y = 0, w = 16, h = 16 },
}
```

3. Draw it: `Ark.spritesheet:draw(Ark.sprites.my_sprite, x, y)`

> Default pivot is **bottom-center** `(w/2, h)`.

## Views (Modals / Overlays)

Views block input from the scene below. Ideal for pauses, menus, popups.

```lua
local View = require("ark_engine.core.View")

local MyView = setmetatable({}, { __index = View })
MyView.__index = MyView

function MyView:new(scene)
  local instance = View.new(self, scene)
  instance.active = false
  instance.visible = false
  return instance
end

function MyView:onEnter()
  self.active = true
  self.visible = true
end

function MyView:onExit()
  self.active = false
  self.visible = false
end

function MyView:onDraw()
  love.graphics.setColor(0, 0, 0, 0.5)
  love.graphics.rectangle("fill", 0, 0, Ark.display.width, Ark.display.height)
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.print("My Modal", 100, 100)
end

function MyView:onKeyPressed(key)
  if key == "escape" then self:close() end
end

return MyView
```

From a scene:

```lua
self:openView(myView)   -- Opens and blocks input
self:closeView(myView)  -- Closes manually
-- Or from the view: self:close()
```

## Entity

Base class for objects with sprite, position, scale and outline.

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

-- In onDraw:
npc:draw()                        -- Normal
npc:draw({ outline = 1 })        -- Thin outline (4 dirs)
npc:draw({ outline = 2 })        -- Thick outline (8 dirs)
```

Animatable properties with flux: `x`, `y`, `alpha`, `scaleX`, `scaleY`, `rotation`.

## Ark.text — Text with Outline

```lua
-- Simple text with black outline
Ark.text:draw("Hello!", {
  x = 100, y = 50,
  color = { 1, 1, 1 },
})

-- Centered text
Ark.text:draw("Game Over", {
  x = Ark.display.center_x,
  y = Ark.display.center_y,
  align = TEXT_ALIGN.CENTER,
  big = true,       -- 32px
})

-- Small text
Ark.text:draw("v1.0", {
  x = 4, y = 4,
  small = true,     -- 8px, uses 04B_03 font
  bold = false,     -- Thin outline
})

-- Text with extra white outline
Ark.text:drawWithOutline("SCORE", {
  x = 50, y = 10,
  color = { 255, 200, 0 },
})
```

**Available alignments:** `TEXT_ALIGN.TOP_LEFT`, `TOP_CENTER`, `TOP_RIGHT`, `LEFT`, `CENTER`, `RIGHT`, `BOTTOM_LEFT`, `BOTTOM_CENTER`, `BOTTOM_RIGHT`.

## Flux — Tweens & Animations

Flux updates automatically in the engine. Just create tweens:

```lua
-- Move an entity
flux.to(entity, 0.5, { x = 200, y = 100 })

-- With easing
flux.to(entity, 0.3, { alpha = 0 }):ease("quadout")

-- Chain tweens
flux.to(entity, 0.2, { y = entity.y - 10 })
  :ease("quadout")
  :oncomplete(function()
    flux.to(entity, 0.2, { y = entity.y + 10 }):ease("quadin")
  end)

-- Delay before executing
flux.to(entity, 0.5, { x = 300 }):delay(1.0)
```

**Easing constants available** via `EASE`: `EASE.QUAD_OUT`, `EASE.BACK_OUT`, `EASE.ELASTIC_OUT`, etc.

**Common easings:** `"linear"`, `"quadin"`, `"quadout"`, `"quadinout"`, `"cubicin"`, `"cubicout"`, `"backin"`, `"backout"`, `"elasticout"`.

## Sequences — Event Chains

Each scene has an automatic `self.seq` for temporal coroutines:

```lua
function MyScene:onEnter()
  self.seq:exec(function(seq)
    print("Starting!")
    seq:wait(1.0)          -- Wait 1 second

    print("Moving...")
    flux.to(entity, 0.5, { x = 200 })
    seq:wait(0.5)          -- Wait for the tween to finish

    print("Done!")
  end)
end
```

> `seq:wait(n)` pauses the coroutine for N seconds. Ideal for cutscenes, tutorials, multi-phase animations.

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
    -- Draw content relative to the panel
    love.graphics.setColor(1, 1, 1, alpha)
    love.graphics.print("Content here", 10, 30)
  end,
})

panel:fadeIn(0.3)    -- Fade in
panel:fadeOut(0.3)   -- Fade out
panel:draw()         -- In scene's onDraw
```

### Overlay

```lua
local Overlay = require("ark_engine.components.Overlay")
-- Semi-transparent dark background, typical behind modals
```

### Fade

```lua
local Fade = require("ark_engine.components.Fade")
-- Full-screen transitions (fade in/out)
```

## Adding Terminal Commands

In `src/data/commands.lua`:

```lua
commands.my_command = function(args)
  local value = tonumber(args[1]) or 0
  print("Received: " .. value)
end
commands_help.my_command = "my_command <value> - Description."
```

Usage in terminal: `my_command 42`

## Display — Useful Values

```lua
Ark.display.width       -- Canvas width (320)
Ark.display.height      -- Canvas height (240)
Ark.display.center_x    -- Center X (160)
Ark.display.center_y    -- Center Y (120)
```

## Hot-Reload

**Lurker** automatically reloads `.lua` files on save. No need to restart the game to see code changes. Just save and watch ✨
