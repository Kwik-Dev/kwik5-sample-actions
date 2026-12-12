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
      {
        star = {
          class={ "properties", }  }
      },
      {
        hello = {
        }
      },
    
      
      
      
      
      { navToggle = { class= { "button" } } },
      { navNext = { class= { "button" } } },
      { navReload = { class= { "button" } } },
      { navAuto = { class= { "button" } } },},





      audios = {
    },



      groups = {
    },



      timers = {  },



      variables = {  },



      page = {  },



    },
    commands = { "autoPlay", "gotoPage", "reload", "showHideNavigation" },
    onInit = function(scene) print("onInit") end
})
--
return scene
