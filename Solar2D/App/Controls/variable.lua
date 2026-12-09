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
        }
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



      variables = {  "myvar1",  },



      page = {  },



    },
    commands = { "editVar", "restartTrackVars" },
    onInit = function(scene) print("onInit") end
})
--
return scene
