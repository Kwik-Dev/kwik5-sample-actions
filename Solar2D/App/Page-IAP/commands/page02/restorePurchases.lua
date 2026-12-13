local ActionCommand = {}
local AC           = require("commands.kwik.actionCommand")
--
-- Restore Product: account-wide, so it takes no product. The catalogue still declares
-- `_target` for `purchase.restore`; nothing passes it here.
function ActionCommand:new()
  local command = {}
  --
  function command:execute(params)
    AC.Purchase:restore()
  end
  return setmetatable( command, {__index=AC})
end
--
ActionCommand.model = [[
{"actions":[{"command":"purchase.restore","params":{"_target":""}}],"name":"restorePurchases"}
]]
--
return ActionCommand
