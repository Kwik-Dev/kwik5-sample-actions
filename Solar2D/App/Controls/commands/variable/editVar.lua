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
  
    
    

    

    

    

    

    

    

    

    

    

    

    

    

    

    

    

    

    

    

    

    

    
      
      
        if "" == "function" then
          AC.Var:editVar(UI, "rect_0", function(value) return 0 end)
        elseif "" == "string" then
          AC.Var:editVar(UI, "rect_0", "0")
        else
          AC.Var:editVar(UI, "rect_0", tonumber(0))
        end
      
    

    

    
  
    end
    return setmetatable( command, {__index=AC})
end
--
ActionCommand.model = [[
{"actions":[{"command":"variable.editVar","params":{"_target":"rect_0","target":"rect_0","value":0,"valueType":""}}],"name":"editVar"}
]]
--
return ActionCommand