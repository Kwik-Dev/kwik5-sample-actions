local sceneName = ...
--
local scene = require('controller.scene').new(sceneName, {
    components = {
      layers = {
      {
        back = {
        }
      },
      {
        painting = {
        }
      },
      {
        butBlue = {
        }
      },
      {
        butWhite = {
        }
      },
      {
        butOrange = {
        }
      },
      {
        butCamera = {
        }
      },
      {
        butLarge = {
        }
      },
      {
        butMedium = {
        }
      },
      {
        bigCandice = {
            }
      },
      {
        twitter = {
        }
      },
      {
        facebook = {
        }
      },
      {
        LogoutBtn = {
        }
      },
      {
        Logout = {
        }
      },
    },





      audios = {
      long={  }, short={   }
    },



      groups = {
    },



      timers = {  },



      variables = {  },



      page = {  },



    },
    commands = { "take" },
    onInit = function(scene) print("onInit") require("selfcheck.runner").runPage(scene, "Interactions", "screenshot") end
})
--
return scene
