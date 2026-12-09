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
  
    
    

    

    

    
        
        obj = UI.sceneGroup[UI.canvas]
        
         -- canvasAction.lua:15 `M:brushColor(canvas, r, g, b, a)` takes four numbers,
         -- so the colour is a table in the model and is unpacked here. The patch
         -- this replaces dropped the call entirely: the line it removed went
         -- through a colour helper that does not exist anywhere in the tree.
         AC.Canvas:brushColor(obj, unpack({1, 1, 1, 1}))
        
        
        AC.Canvas:brushSize(obj, 4)
        
        
        
            
        
    

    

    

    

    

    

    

    

    

    

    

    

    

    

    

    

    

    

    

    

    
  
    end
    return setmetatable( command, {__index=AC})
end
--
ActionCommand.model = [[
{"actions":[{"command":"canvas.brush","params":{"color":"{1, 1, 1, 1}","size":4}}],"name":"brush"}
]]
--
return ActionCommand