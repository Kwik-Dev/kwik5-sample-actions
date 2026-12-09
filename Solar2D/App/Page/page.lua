local sceneName = ...
--
local scene = require('controller.scene').new(sceneName, {
    components = {
      layers = { { bg={} }, { star={} }, { hello={} } },
      audios = { },
      groups = { },
      timers = { },
      variables = { },
      page = { }
    },
    commands = { "autoPlay", "gotoPage", "reload", "showHideNavigation" },
    onInit = function(scene) print("onInit") require("propshot").run(scene, "autoPlay") end
})
--
return scene
