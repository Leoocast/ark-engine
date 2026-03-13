# CLAUDE.md — ArkEngine Reference

## Quick Start

```bash
# Run the game
love .

# The game uses Love2D (LÖVE) framework
# macOS: /Applications/love.app/Contents/MacOS/love .
```

## Project Structure

```
ark-engine/
├── main.lua              ← Love2D entry point (delegates to Ark)
├── ark_config.lua        ← Game configuration (display, state, scenes)
├── ark_engine/           ← ENGINE (do not put game code here)
│   ├── ArkEngine.lua     ← Main engine class, creates Ark singleton
│   ├── core/
│   │   ├── Scene.lua     ← Base Scene class (lifecycle + view stack)
│   │   ├── View.lua      ← Base View class (modal UI overlays)
│   │   ├── Entity.lua    ← Base Entity class (sprite + position + draw)
│   │   ├── Terminal.lua   ← Debug console (toggle with ` or Tab)
│   │   └── graphics/
│   │       └── Shaders.lua ← GLSL shaders (frozen, burn, poison, weaken, vignette, white)
│   ├── managers/
│   │   ├── SceneManager.lua    ← Scene transitions, input delegation, global view
│   │   ├── SpriteManager.lua   ← Spritesheet loading + quad registration
│   │   ├── DisplayManager.lua  ← Virtual canvas, scaling, letterboxing
│   │   ├── TextManager.lua     ← Font cache, text with outline/bold
│   │   ├── UIManager.lua       ← UI primitives (healthbar)
│   │   └── SequenceManager.lua ← Coroutine-based sequences (cutscenes, animations)
│   ├── components/
│   │   ├── Components.lua ← Barrel file for all components
│   │   ├── Panel.lua      ← Animated panel (slide in/out with flux)
│   │   ├── Overlay.lua    ← Fullscreen overlay rectangle
│   │   ├── Button.lua     ← UI button with hover/select states
│   │   └── Fade.lua       ← Screen fade effect
│   ├── helpers/
│   │   ├── Helpers.lua    ← deepCopy, shallowCopy, normalizeColor, mergeTables
│   │   └── Console.lua    ← Debug console logic (watchers, trace, commands)
│   └── fonts/             ← Engine fonts (m5x7.ttf, 04B_03__.TTF)
├── src/                   ← GAME CODE (user project)
│   ├── gamestate.lua      ← Game state object (score, etc.)
│   ├── data/
│   │   ├── SpritesDef.lua ← Spritesheet paths + sprite rect definitions
│   │   └── commands.lua   ← Debug console commands (give, help, fps, etc.)
│   ├── scenes/            ← Game scenes
│   └── views/             ← Game views (pause_view, etc.)
├── assets/                ← Spritesheets and game resources
└── libs/                  ← Third-party libraries
    ├── flux.lua           ← Tweening library (animations)
    └── lurker.lua         ← Hot-reload on file changes
```

## Architecture Overview

### Global Singleton: `Ark`

Created in `ark_config.lua` and available globally everywhere:

```lua
Ark.display    -- DisplayManager (width, height, center_x, center_y, canvas)
Ark.spritesheet -- SpriteManager (draw sprites, manage sheets)
Ark.scene      -- SceneManager (play scenes, manage views)
Ark.text       -- TextManager (draw text with outlines, font cache)
Ark.ui         -- UIManager (healthbars, etc.)
Ark.sprites    -- Table of registered sprite definitions (auto-populated)
Ark.state      -- Game state object (defined by game, not engine)
```

### Other Globals

```lua
flux          -- Tweening library: flux.to(obj, duration, {prop = value}):ease("type")
lurker        -- Hot-reload: lurker.update() called each frame
console       -- Debug console: console.log(), console.warn(), console.trace()
TEXT_ALIGN    -- Text alignment enum (TOP_LEFT, CENTER, BOTTOM_RIGHT, etc.)

-- EASE: easing constants for flux (defined in libs/flux.lua)
EASE.QUAD_IN / EASE.QUAD_OUT / EASE.QUAD_INOUT
EASE.CUBIC_IN / EASE.CUBIC_OUT / EASE.CUBIC_INOUT
EASE.QUART_IN / EASE.QUART_OUT / EASE.QUART_INOUT
EASE.QUINT_IN / EASE.QUINT_OUT / EASE.QUINT_INOUT
EASE.EXPO_IN  / EASE.EXPO_OUT  / EASE.EXPO_INOUT
EASE.SINE_IN  / EASE.SINE_OUT  / EASE.SINE_INOUT
EASE.CIRC_IN  / EASE.CIRC_OUT  / EASE.CIRC_INOUT
EASE.BACK_IN  / EASE.BACK_OUT  / EASE.BACK_INOUT
EASE.ELASTIC_IN / EASE.ELASTIC_OUT / EASE.ELASTIC_INOUT
-- Prefer EASE.* constants over raw strings (e.g. EASE.QUAD_OUT instead of "quadout")
```

## Core Patterns

### Creating a Scene

```lua
local Scene = require("ark_engine.core.Scene")
local MyScene = Scene:new()
MyScene.__index = MyScene

function MyScene:onEnter()    end  -- Called when scene starts
function MyScene:onExit()     end  -- Called when scene ends
function MyScene:onUpdate(dt) end  -- Called each frame (skipped if a view is active)
function MyScene:onDraw()     end  -- Called each frame for rendering
function MyScene:onPostDraw() end  -- Called after all views are drawn (debug overlays, HUD on top)
function MyScene:onKeyPressed(key)   end
function MyScene:onKeyReleased(key)  end
function MyScene:onTextInput(t)      end
function MyScene:wheelmoved(x, y)    end  -- Mouse wheel input
function MyScene:watchers()          end  -- Called on scene enter; register console.watch() calls here

return MyScene
```

> **Input blocking**: When a view is active (`view.active = true`), `onUpdate` and `onKeyPressed` on the scene are NOT called — the active view captures all input and updates.

Register in `ark_config.lua`:
```lua
SCENES = {
  MY_SCENE = require("src.scenes.my_scene"),
}
Ark.scene:registerScenes(SCENES)
```

Change scene: `Ark.scene:play(SCENES.MY_SCENE)` or `Ark.scene:play("MY_SCENE")`

### Creating a View (Modal UI Overlay)

Views stack on top of scenes. When a view is active, it captures input.

```lua
local View = require("ark_engine.core.View")
local MyView = setmetatable({}, { __index = View })
MyView.__index = MyView

function MyView:new(scene)
  local instance = View.new(self, scene)  -- View.new gives: active=true, visible=true, seq=SequenceManager
  instance.active = false
  instance.visible = false
  return instance
end

function MyView:onEnter()    self.active = true; self.visible = true end
function MyView:onExit()     self.active = false; self.visible = false end
function MyView:onUpdate(dt) end  -- Only called when view.active = true
function MyView:onDraw()     end
function MyView:onKeyPressed(key)
  if key == "escape" then self:close() end
end
function MyView:onKeyReleased(key) end
function MyView:onTextInput(t)     end

return MyView
```

Open from scene: `self:openView(self.myView)`
Close from view: `self:close()`

> Views have their own `self.seq` (SequenceManager) for coroutine sequences, just like scenes.

### Global View (Persistent Overlay)

A global view persists across scene changes (used by the Terminal):

```lua
-- Set a persistent overlay (survives scene changes):
Ark.scene:setGlobalView(myView)

-- Remove it:
Ark.scene:closeGlobalView()
```

**Global view input priority:**
1. If `globalView.active` → receives ALL input, blocks scene
2. If closed, toggle keys (`` ` ``, `Tab`, `Return`, `KPEnter`) still route to globalView
3. Otherwise → scene receives input

**Global view does NOT block scene update** — scene still updates while globalView is active (by design, to see live logs).

### Creating an Entity

```lua
local Entity = require("ark_engine.core.Entity")

local player = Entity:new({
  id = "player",
  sprite = Ark.sprites.player,  -- or a string key
  x = 100, y = 100,
  scale = 1,
})

-- In draw:
player:draw()                          -- Normal draw
player:draw({ outline = 1 })          -- With outline (tier 1-3)
player:draw({ shader = Shaders.frozen }) -- With shader
```

### Sprites (1-based indexing!)

Define in `src/data/SpritesDef.lua`:
```lua
local SPRITESHEETS = {
  "assets/spritesheet.png",     -- sheetIndex = 1
  "assets/other_sheet.png",     -- sheetIndex = 2
}

local SPRITE_DEFINITIONS = {
  player = { sheetIndex = 1, x = 0, y = 0, w = 16, h = 32 },
  -- Supports nested categories:
  ui = {
    heart = { sheetIndex = 1, x = 16, y = 0, w = 8, h = 8 },
  },
}
```

Access: `Ark.sprites.player`, `Ark.sprites.ui.heart`
Draw: `Ark.spritesheet:draw(Ark.sprites.player, x, y, rotation, scaleX, scaleY)`
Draw with outline: `Ark.spritesheet:drawWithOutline(sprite, x, y, r, sx, sy)`

> **IMPORTANT**: `sheetIndex` is 1-based (Lua convention). First spritesheet = 1.

### Drawing Text

```lua
-- Simple text with black outline
Ark.text:draw("Hello", { x = 10, y = 20 })

-- Full options
Ark.text:draw("Score", {
  x = 100, y = 50,
  color = {1, 0.8, 0.2},   -- Supports 0-1 or 0-255 auto-detected
  bold = true,              -- 8-direction outline (default true)
  alpha = 1,
  small = false,            -- Uses 04B_03 font at 8px
  big = false,              -- Uses m5x7 font at 32px
  size = 16,                -- Custom size (overrides small/big)
  align = TEXT_ALIGN.CENTER, -- Alignment pivot
})

-- Text with white outer outline
Ark.text:drawWithOutline("Critical!", { x = 100, y = 50, color = {1, 0, 0} })
```

### Sequences (Coroutine-based)

Every Scene and View has a `self.seq` (SequenceManager).

```lua
self.seq:exec(function(s)
  -- Do something
  flux.to(obj, 0.5, { x = 100 })
  s:wait(0.5)
  -- Do something else
  s:wait(1.0)
  -- Final step
end)
```

### Tweening with Flux

```lua
flux.to(object, duration, { property = target })
  :ease("quadinout")
  :oncomplete(function() end)
  :delay(0.5)
```

Common eases: `EASE.QUAD_OUT`, `EASE.QUAD_INOUT`, `EASE.BACK_OUT`, `EASE.ELASTIC_OUT` (or raw strings like `"quadout"`)

### Display / Canvas

The engine uses a virtual canvas for pixel-perfect rendering:
- `Ark.display.width` / `Ark.display.height` — virtual resolution (e.g., 640×360)
- `Ark.display.center_x` / `Ark.display.center_y` — center coordinates
- All drawing happens between `beginDraw()` and `endDraw()` (handled by SceneManager)
- Automatic letterboxing for window resize

Debug helpers (draw green lines for layout alignment):
```lua
Ark.display:drawCenterDividerX()      -- Vertical line at center_x
Ark.display:drawCenterDividerY()      -- Horizontal line at center_y
Ark.display:drawVerticalDivider(x)    -- Vertical line at custom x
Ark.display:drawHorizontalDivider(y)  -- Horizontal line at custom y
```

### Panel Component

```lua
local Panel = require("ark_engine.components.Panel")

local panel = Panel:new({
  title = "TITULO",           -- String or function(alpha, w, h) for custom title
  x = 40, y = 40,
  w = 200, h = 100,
  bgColor = {0, 0, 0},        -- Background color (0-1 or 0-255)
  borderColor = {255, 255, 0}, -- Border color
  render = function(alpha, w, h)
    -- Draw children in panel-local coordinates (0,0 = panel top-left)
    Ark.text:draw("content", { x = 10, y = 30, alpha = alpha })
  end,
})

panel:fadeIn(0.5)   -- Animate alpha 0→1, set visible=true
panel:fadeOut(0.5)  -- Animate alpha 1→0, set visible=false at end
panel:draw()        -- Call in onDraw
```

> The `render` function receives `(alpha, w, h)` and draws in panel-local coordinates (translated to panel origin).

### Debug Console

Toggle: `` ` `` (backtick), `Tab`, or `Enter`

#### Terminal shortcuts
- `` ` `` / `Tab` — toggle open/close
- `Ctrl/Cmd+L` — clear console
- `Up`/`Down` — command history
- `Tab` — autocomplete
- `Home`/`End` — jump to line start/end
- `Ctrl/Cmd+C/V/X` — copy/paste/cut

#### Lua execution (prefix with `!`)
```
Ark > ! Ark.state.score = 999
Ark > ! print(Ark.display.width)
```

#### Aliases
```
Ark > alias s give 10    -- define alias
Ark > alias              -- list all aliases
Ark > unalias s          -- remove alias
```

#### `console` API

```lua
-- Logging
console.log(...)                    -- Pretty-print values
console.logm(obj)                   -- Print with metatable info
console.warn_once(key, ...)         -- Warn only once per key
console.resetWarn([key])            -- Reset warn_once (all if no key)
console.assert(cond, ...)           -- Error if condition is false

-- Performance timing
console.time("label")               -- Start timer
console.timeEnd("label")            -- Stop and print elapsed ms

-- Trace ring buffer (shown on screen)
console.trace(...)                  -- Append to trace buffer
console.clearTrace()                -- Clear trace buffer
console.drawTrace(x, y, maxLines)   -- Render trace on screen
console.setTraceMax(n)              -- Set max buffer size (default 80)

-- Live value watchers (rendered each frame at top-left)
console.watch("label", function() return value end)
console.unwatch("label")
console.clearWatches()
console.saveWatchers()              -- Persist to watchers.txt
console.loadWatchers()              -- Load from watchers.txt
console.drawWatchers(x, y, opts)    -- Called by SceneManager automatically
-- opts: { width, lineHeight, bgAlpha, highlightChanges, changedColor, dotColor }
```

> `console.tick()` and `console.drawWatchers()` are called automatically by SceneManager each frame.

- Built-in commands: `help`, `exit`, `restart`, `fps`
- Game commands: add to `src/data/commands.lua`
- `Cmd+R` reloads the current scene (soft restart)

## Love2D Quick Reference

### Lifecycle (handled by main.lua → SceneManager)
```
love.load()        → Ark.scene:play(initialScene)
love.update(dt)    → Ark.scene:update(dt)    → Scene:onUpdate(dt)
love.draw()        → Ark.scene:draw()        → Scene:onDraw() → views → Scene:onPostDraw()
love.keypressed    → Ark.scene:keypressed     → Scene:onKeyPressed
love.keyreleased   → Ark.scene:keyreleased   → Scene:onKeyReleased
love.textinput     → Ark.scene:textinput     → Scene:onTextInput
love.wheelmoved    → Ark.scene:wheelmoved     → Scene:wheelmoved
```

### Common Love2D APIs Used
```lua
-- Graphics
love.graphics.setColor(r, g, b, a)        -- Set draw color (0-1 range)
love.graphics.rectangle("fill"/"line", x, y, w, h, rx, ry)
love.graphics.circle("fill"/"line", x, y, radius)
love.graphics.line(x1, y1, x2, y2)
love.graphics.print(text, x, y)
love.graphics.draw(image, quad, x, y, r, sx, sy, ox, oy)
love.graphics.setShader(shader) / love.graphics.setShader()
love.graphics.setCanvas(canvas) / love.graphics.setCanvas()
love.graphics.newImage(path)
love.graphics.newQuad(x, y, w, h, sheetW, sheetH)
love.graphics.newCanvas(w, h)
love.graphics.newFont(path, size)
love.graphics.setFont(font)
love.graphics.getFont()
love.graphics.getDimensions()
love.graphics.setDefaultFilter("nearest"/"linear", ...)

-- Window
love.window.setMode(w, h, {resizable, vsync, ...})
love.window.setTitle(title)

-- Input
love.keyboard.isDown(key)
-- Keys: "escape", "space", "return", "tab", "up", "down", "left", "right",
--        "a"-"z", "0"-"9", "lgui", "rgui", "lshift", etc.

-- System
love.event.quit()
love.event.quit("restart")
love.timer.getFPS()
love.timer.getDelta()
```

## Conventions

- **Language**: Code comments and variable names in Spanish; API names in English
- **OOP**: Prototype-based using metatables (`Class.__index = Class`)
- **Indexing**: All arrays/indices are **1-based** (Lua convention)
- **Colors**: Can use 0-1 or 0-255 (auto-normalized by `helpers.normalizeColor`)
- **Sprite pivot**: Bottom-center by default (`pivotX = w/2`, `pivotY = h`)
- **Coordinates**: Top-left origin, Y increases downward
- **Filter**: `"nearest"` for pixel art (no anti-aliasing)
- **Hot reload**: `lurker` watches for file changes and reloads automatically
- **Scene reload**: `Cmd+R` reloads the current scene without full restart

## Lint Warnings

The project uses Love2D but the editor has a PICO-8 linter active. Warnings about `undefined variable: love`, `require`, `math`, `table`, etc. are **false positives** — ignore them.

## Adding New Features Checklist

1. **New Scene**: Create in `src/scenes/`, register in `ark_config.lua`
2. **New View**: Create in `src/views/`, instantiate in scene's `onEnter`
3. **New Sprites**: Add sheet path to `SPRITESHEETS` array, define rects in `SPRITE_DEFINITIONS` (sheetIndex starts at 1)
4. **New Console Command**: Add to `src/data/commands.lua`
5. **New Component**: Create in `ark_engine/components/`, register in `Components.lua`
6. **New Entity type**: Extend `Entity` class with custom draw/update logic
