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
  
    
    

    

    

    

    
      

      
      if true then
      

      

      

      

      
    

    

    

    

    

    

    

    

    

    

    

    

    

    

    

    

    

    

    

    
  
    
    

    

    

    

    
      

      

      

      

      

      
      end
      
    

    

    

    

    

    

    

    

    

    

    

    

    

    

    

    

    

    

    

    
  
    end
    return setmetatable( command, {__index=AC})
end
--
ActionCommand.model = [[
{"actions":[{"command":"condition.__if_","params":{"expression":"true"}},{"command":"condition._end","params":{"always":true}}],"name":"__if_"}
]]
--
return ActionCommand