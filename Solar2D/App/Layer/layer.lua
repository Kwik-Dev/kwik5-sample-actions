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
        rect_0 = {  }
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
    commands = { "frontBack", "showHide" },
    onInit = function(scene) print("onInit") end
})
--
return scene
