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
          class={ "canvas", }  }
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
    commands = { "brush", "erase", "redo", "undo" },
    onInit = function(scene) print("onInit") end
})
--
return scene
