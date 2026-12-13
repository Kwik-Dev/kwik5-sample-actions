local ActionCommand = {}
local AC           = require("commands.kwik.actionCommand")
--
-- Buy Product: `product` is the catalogue key from Solar2D/components/store/model.lua.
function ActionCommand:new()
  local command = {}
  --
  function command:execute(params)
    AC.Purchase:buy("page03")
  end
  return setmetatable( command, {__index=AC})
end
--
ActionCommand.model = [[
{"actions":[{"command":"purchase.buy","params":{"product":"page03"}}],"name":"buyPage03"}
]]
--
return ActionCommand
