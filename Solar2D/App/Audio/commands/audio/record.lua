local ActionCommand = {}
local AC           = require("commands.kwik.actionCommand")
--
-----------------------------
-----------------------------
function ActionCommand:new()
    local command = {}
    --
    function command:execute(params)
        local UI         = params.UI
        local sceneGroup = UI.sceneGroup
        local layers      = UI.layers
    local event      = params.event or {}
    local obj        = event.target
    --
    -- local alert = native.showAlert("Alert", "Hello", { "OK" } )
    -- printKeys(event.target)
    -- local conditions = require("App." .. UI.book..".common.conditions")
    -- local expressions = require("App." .. UI.book.."common.expressions")
    --
  
    
    

    
      
        obj = UI.audios["rect_0"]
        AC.Audio:record(UI, 0, "", 0, 0, 0, "")
      
     
      
      
      
      
      
      
      
      
      
    

    

    

    

    

    

    

    

    

    

    

    

    

    

    

    

    

    

    

    

    

    

    
  
    end
    return setmetatable( command, {__index=AC})
end
--
ActionCommand.model = [[
{"actions":[{"command":"audio.record","params":{"_target":"rect_0","alpha":0,"audiotype":"","autoPlay":0,"duration":0,"filename":"","listener":"","malfa":"","mmFile":"","target":"rect_0","volume":0}}],"name":"record"}
]]
--
return ActionCommand