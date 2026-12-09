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



      timers = {  "printAct",  },



      variables = {  },



      page = {  },



    },
    commands = { "_for_next", "_for_pairs", "_repeat", "_until", "_while" },
    onInit = function(scene) print("onInit") end
})
--
return scene
