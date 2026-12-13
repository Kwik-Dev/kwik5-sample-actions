local sceneName = ...
--
-- The free page: one button to the shop.
local scene = require('controller.scene').new(sceneName, {
    components = {
      layers = {
        { plate = {} },
        { toShop = { class = { "button" } } },
      },
      audios = { },
      groups = { },
      timers = { },
      variables = { },
      page = { }
    },
    commands = { "toShop" },
    onInit = function(scene) print("onInit") end
})
--
return scene
