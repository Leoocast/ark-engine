-- Ark engine
Ark = require("ark_engine.ArkEngine").new({
  displayConfig = {
    title = "Ark Engine 0.1",
    filter = "nearest",
    width = 640,
    height = 360,
    scale = 2,
    resizable = true,
    vsync = true,
  },
})

-- Game State
Ark.state = require("src.gamestate").new()

-- Game Scenes
SCENES = {
  EXAMPLE = require("src.scenes.example_scene"),
}

-- Register scenes
Ark.scene:registerScenes(SCENES)
