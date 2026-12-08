local sceneName = ...
--
local scene = require('controller.scene').new(sceneName, {
    components = {
      layers = { { bg={} }, { rect_0={} }, { painting={} } },
      audios = { },
      groups = { },
      timers = { },
      variables = { },
      page = { }
    },
    commands = { "take" },
    onInit = function(scene) print("onInit") end
})
--
return scene
