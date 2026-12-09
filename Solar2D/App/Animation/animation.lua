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
          class={ "linear" }  }
          -- class={ "linear","linear4center","button", }  }

      },
      {
        ellipse_0 = {
          class={ "linear" }  }
          -- class={ "linear","linear4copy","linear4test", }  }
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
    commands = { "pause", "play", "playRandom", "playSequential", "resume" },
    onInit = function(scene) print("onInit") end
})
--
return scene
