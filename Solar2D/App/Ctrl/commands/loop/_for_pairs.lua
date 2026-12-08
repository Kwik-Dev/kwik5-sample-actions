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
  
    
    

    

    

    

    

    

    

    

    

    

    

    
      

      

      
      for k, v in pairs( {} ) do
      

      

      

      
    

    

    

    

    

    

    

    

    

    

    

    

    
  
    
    

    

    

    

    
      

      

      

      

      

      
      end
      
    

    

    

    

    

    

    

    

    

    

    

    

    

    

    

    

    

    

    

    
  
    end
    return setmetatable( command, {__index=AC})
end
--
ActionCommand.model = [[
{"actions":[{"command":"loop._for_pairs","params":{"condition":"","k_exp":"k","t_exp":"{}","v_exp":"v"}},{"command":"condition._end","params":{"always":true}}],"name":"_for_pairs"}
]]
--
return ActionCommand