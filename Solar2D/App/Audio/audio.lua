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
          class={ "button", }  }
      },
      {
        ellipse_0 = {
        }
      },
    },





      audios = {
      long={  }, short={ "Crickets",   }
    },



      groups = {
    },



      timers = {  },



      variables = {  },



      page = {  },



    },
    commands = { "fade", "fadeOut", "muteUnmute", "pause", "play", "record", "resume", "rewind", "setMasterVolume", "setVolume", "stop" },
    onInit = function(scene) print("onInit") end
})
--
return scene
