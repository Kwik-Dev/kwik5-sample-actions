local sceneName = ...
--
local scene = require('controller.scene').new(sceneName, {
    components = {
      layers = {
      {
        kwkcover = {
        }
      },
      {
        kwkwitch = {
          class={ "button", }  }
      },
      {
        kwkmask = {
        }
      },
      {
        readMe = {     {
          en = {
            class={ "button", }  }
        },
        {
          ja = {
            class={ "button", }  }
        },
        {
          pt = {
          }
        },
        {
          sp = {
          }
        },

        }
      },
      {
        Candice = {
        }
      },
      {
        langTxt = {
        }
      },
      {
        over = {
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
    commands = { "onOff" },
    onInit = function(scene) print("onInit") end
})
--
return scene
