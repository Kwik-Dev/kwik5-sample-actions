local sceneName = ...
--
local scene = require('controller.scene').new(sceneName, {
    components = {
      layers = {
      {
        bg = {
        }
      },
      {
        rect_0 = {
          class={ "multiplier", }  }
      },
      {
        ellipse_0 = {
        }
      },
    },





      audios = {
    },



      groups = {
    },



      timers = {  },



      variables = {  },



      page = {  },



    },
    commands = { "play", "stop" },
    onInit = function(scene) print("onInit") end
})
--
return scene
