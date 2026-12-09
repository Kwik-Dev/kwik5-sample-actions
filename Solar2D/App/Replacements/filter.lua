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
          class={ "filter", }  }
      },
      {
        ellipse_0 = {
          class={ "filter", }  }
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
    commands = { "cancel", "pause", "play", "resume" },
    onInit = function(scene) print("onInit") end
})
--
return scene
