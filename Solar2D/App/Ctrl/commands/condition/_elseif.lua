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
  
    
    

    

    

    

    
      
      if 1  == 1       then
      

      

      

      

      

      
    

    

    

    

    

    

    

    

    

    

    

    

    

    

    

    

    

    

    

    
  
    
    

    

    

    

    
      

      

      

      
      elseif 1  == 1       then
        

      

      
    

    

    

    

    

    

    

    

    

    

    

    

    

    

    

    

    

    

    

    
  
    
    

    

    

    

    
      

      

      

      

      

      
      end
      
    

    

    

    

    

    

    

    

    

    

    

    

    

    

    

    

    

    

    

    
  
    end
    return setmetatable( command, {__index=AC})
end
--
ActionCommand.model = [[
{"actions":[{"command":"condition.__if","params":{"A1_":"1","A2_Operand":"==","A3_":"1","AB_Condition":"","B1_":"","B2_Operand":"","B3_":""}},{"command":"condition._elseif","params":{"A1_":"1","A2_Operand":"==","A3_":"1","AB_Condition":"","B1_":"","B2_Operand":"","B3_":""}},{"command":"condition._end","params":{"always":true}}],"name":"_elseif"}
]]
--
return ActionCommand