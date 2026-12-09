-- `languageAction.lua:11` and `pageAction.lua:33` both reload by scene name; this gives
-- the bare "page_reload" that languageAction asks for a scene to land on.
local scene = require('controller.scene').new(..., {
  components = { layers = {  }, audios = { }, groups = { }, timers = { }, variables = { }, page = { } },
  commands = {  },
  onInit = function(scene) end
})
return scene
