local sceneName = ...
--
local scene = require('controller.scene').new(sceneName, {
    components = {
      layers = {  { plate={} }, { backBtn = { class= { "button" } } }},
      audios = { },
      groups = { },
      timers = { },
      variables = { },
      page = { }
    },
    commands = { "backToPage", "toggleNav" },
    onInit = function(scene) print("onInit") end
})
--
return scene
