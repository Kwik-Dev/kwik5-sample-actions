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
          class={ "video", }  }
      },
      {
        ellipse_0 = {
          class={ "video", }  }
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
    commands = { "muteUnmute", "pause", "play", "resume", "rewind", "seek" },
    onInit = function(scene) print("onInit") end
})
--
return scene
