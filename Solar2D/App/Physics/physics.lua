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
          class={ "body","force", }  }
      },
      {
        ellipse_0 = {
          class={ "body","collision", }  }
      },
    },





      audios = {
    },



      groups = {
      {
        hitGroup = {
        }
      },
    },



      timers = {  },



      variables = {  },



      page = { "physics",  },



    },
    commands = { "applyForce", "gravity", "setBodyType" },
    onInit = function(scene) print("onInit") end
})
--
return scene
