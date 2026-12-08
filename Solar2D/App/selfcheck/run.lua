local sceneName = ...
--
local model = {
  components = {
    layers = {  },
    audios = {}, groups = {}, timers = {}, variables = {}, joints = {}, page = {}
  },
  commands = {  },
  onInit = function(scene)
    timer.performWithDelay(1200, function()
      require("selfcheck.runner").run()
    end, 1)
  end
}
local scene = require('controller.scene').new(sceneName, model)
--
return scene
