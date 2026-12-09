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
          class={ "sprite", }  }
      },
      {
        ellipse_0 = {
          class={ "sprite", }  }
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
    commands = { "pause", "play" },
    onInit = function(scene) print("onInit") end
})
--
return scene
