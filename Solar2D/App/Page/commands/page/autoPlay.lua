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
  
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
      
    -- `effect` is a transition name, so it is quoted here: unquoted, the only
    -- value that rendered was a number, and pageAction.lua:7 compares it to "".
    AC.Page:autoPlay("", 3, 1000)
      
      
      
      
      
    
    
    
    
    
    
    
    
    
    
    
  
  end
  return setmetatable( command, {__index=AC})
end
--
ActionCommand.model = [[
{"actions":[{"command":"page.autoPlay","params":{"delay":3,"duration":1000,"effect":""}}],"name":"autoPlay"}
]]
--
return ActionCommand
