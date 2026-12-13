local ActionCommand = {}
local AC           = require("commands.kwik.actionCommand")
--
function ActionCommand:new()
  local command = {}
  --
  function command:execute(params)
    AC.Page:gotoPage("page03", "", 0, 1000)
  end
  return setmetatable( command, {__index=AC})
end
--
ActionCommand.model = [[
{"actions":[{"command":"page.gotoPage","params":{"delay":0,"duration":1000,"effect":"","pageName":"page03"}}],"name":"toLocked"}
]]
--
return ActionCommand
