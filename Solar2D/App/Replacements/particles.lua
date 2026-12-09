local sceneName = ...
--
local scene = require('controller.scene').new(sceneName, {
    components = {
      layers = { { rect_0={ class={ "particles" } } }, { ellipse_0={} }, { bg={} } },
      audios = { },
      groups = { },
      timers = { },
      variables = { },
      page = { }
    },
    commands = { "play", "stop" },
    onInit = function(scene) print("onInit") end
})
--
return scene
