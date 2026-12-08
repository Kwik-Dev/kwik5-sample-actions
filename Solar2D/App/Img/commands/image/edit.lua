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
  
    
    

    

    

    

    

    

    

    

    
      
      -- Image: edit
      obj = UI.sceneGroup["rect_0"]
      AC.Image:edit(obj, 0, 0, 0, 0, 0, 0, 0)
      
    

    

    

    

    

    

    

    

    

    

    

    

    

    

    

    
  
    end
    return setmetatable( command, {__index=AC})
end
--
ActionCommand.model = [[
{"actions":[{"command":"image.edit","params":{"_target":"rect_0","height":0,"rotation":0,"target":"rect_0","width":0,"x":0,"xScale":0,"y":0,"yScale":0}}],"name":"edit"}
]]
--
return ActionCommand