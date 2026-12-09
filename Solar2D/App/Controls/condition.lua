local sceneName = ...
--
local scene = require('controller.scene').new(sceneName, {
    components = {
      layers = {
      {
        background = {
        }
      },
      {
        bg = {
        }
      },
      {
        copyright = {
        }
      },
      {
        GroupA = {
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
    commands = { "__if", "__if_", "_else", "_elseif", "_elseif_", "_end" },
    onInit = function(scene) print("onInit") end
})
--
return scene
