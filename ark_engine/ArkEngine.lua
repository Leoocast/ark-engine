--libraries
lurker = require("libs.lurker")
flux = require("libs.flux")
console = require("ark_engine.helpers.Console")

-- Ark Engine
local Ark = {}
Ark.__index = Ark

-- Submódulos
local DisplayManager = require("ark_engine.managers.DisplayManager")
local SceneManager = require("ark_engine.managers.SceneManager")
local SpriteManager = require("ark_engine.managers.SpriteManager")
local TextManager = require("ark_engine.managers.TextManager")
local UIManager = require("ark_engine.managers.UIManager")

--{displayConfig, state}
function Ark.new(props)
  local instance = {}
  setmetatable(instance, Ark)

  -- Inicializar tabla de sprites
  instance.sprites = {}

  -- Instanciar submódulos
  instance.display = DisplayManager.new(instance, props.displayConfig)
  instance.spritesheet = SpriteManager.new(instance)
  instance.scene = SceneManager.new(instance)
  instance.text = TextManager.new(instance)
  instance.ui = UIManager.new(instance)
  instance.state = props.state or nil

  -- Registrar escenas si se pasan en la config
  if props.scenes then
    instance.scene:registerScenes(props.scenes)
  end

  return instance
end

return Ark
