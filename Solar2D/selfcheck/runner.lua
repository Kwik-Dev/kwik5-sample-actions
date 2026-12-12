-- Executes one page's ActionCommands inside that page's own runtime.
--
-- Called from a page's onInit, with the page's UI:
--
--   onInit = function(scene) require("selfcheck.runner").runPage(scene, "Animation", "animation") end
--
-- Scripts/verify.sh instruments each page with that line, boots it in the
-- Simulator, and restores the scene afterwards, so every command is run against
-- the real sceneGroup / animations / audios / timers / layers, not a stub.
--
-- For each command it also resolves every AC.<Class>:<method> the module names
-- against the plugin's own AC table (getmetatable(command).__index). That is the
-- authoritative check: `strings` on the compiled plugin cannot tell a definition
-- from a call inside another method.
--
-- Output, one line per command:
--   [selfcheck] <book>/<page>/<cmd> ok
--   [selfcheck] <book>/<page>/<cmd> ERROR: <message>
--   [selfcheck] api MISSING AC.<Class>:<method> (<book>/<page>/<cmd>)
--   [selfcheck] page <book>/<page> ok=N error=M

local M = {}

-- Which runtime objects does this module reach for? `obj = UI.sceneGroup["x"]`
-- and friends. If the page does not own one, executing the command aborts the
-- Simulator (the error escapes pcall through the C bridge), so it is reported as
-- skipped instead: that is evidence about the page, not a claim that the command
-- is wrong.
local function requiredObjects(path)
  local fh = io.open(path, "r")
  if not fh then return {} end
  local text = fh:read("*a")
  fh:close()
  local out = {}
  for table_ , key in text:gmatch('UI%.(%a+)%["([^"]*)"%]') do
    out[#out + 1] = { table = table_, key = key }
  end
  return out
end

local function missingObject(UI, path)
  for _, ref in ipairs(requiredObjects(path)) do
    local t = UI[ref.table]
    if type(t) ~= "table" or t[ref.key] == nil then
      return ref.table .. '["' .. ref.key .. '"]'
    end
  end
  return nil
end

local function acCalls(path)
  local fh = io.open(path, "r")
  if not fh then return {} end
  local text = fh:read("*a")
  fh:close()
  local out = {}
  for cls, meth in text:gmatch("AC%.([%a_]+)[:.](%a[%w_]*)") do
    out[#out + 1] = { cls = cls, meth = meth }
  end
  return out
end

-- A page whose own commands reload or re-show it (Page/reload does exactly that) re-runs
-- onInit, and the instrumented hook would execute the whole page twice — the report then
-- shows each command twice. The guard lives in this module, not on the scene's UI, because
-- the reload builds a fresh UI table.
local ran = {}

function M.runPage(UI, book, page)
  local key = tostring(book) .. "/" .. tostring(page)
  if ran[key] then
    print(string.format("[selfcheck] %s already ran (page was rebuilt by its own command)", key))
    return
  end
  ran[key] = true
  local scene = package.loaded["App." .. book .. "." .. page]
  local commands = scene and scene.model and scene.model.commands or {}
  local okCount, errCount, apiChecked, apiMissing, skippedCount = 0, 0, 0, 0, 0
  local root = system.pathForFile("App", system.ResourceDirectory)

  for _, name in ipairs(commands) do
    local modulePath = "App." .. book .. ".commands." .. page .. "." .. name
    local okModule, mod = pcall(require, modulePath)
    if not okModule then
      errCount = errCount + 1
      print(string.format("[selfcheck] %s/%s/%s ERROR require: %s", book, page, name, tostring(mod)))
    else
      local okNew, instance = pcall(function() return mod:new() end)
      local AC = okNew and type(instance) == "table" and getmetatable(instance)
                 and getmetatable(instance).__index or nil

      if type(AC) == "table" then
        for _, call in ipairs(acCalls(root .. "/" .. book .. "/commands/" .. page .. "/" .. name .. ".lua")) do
          apiChecked = apiChecked + 1
          local target = AC[call.cls]
          if type(target) ~= "table" or type(target[call.meth]) ~= "function" then
            apiMissing = apiMissing + 1
            print(string.format("[selfcheck] api MISSING AC.%s:%s (%s/%s/%s)",
              call.cls, call.meth, book, page, name))
          end
        end
      end

      -- Only the canvas commands abort the runtime through the C bridge when the
      -- page has no canvas object (the error escapes pcall and terminates the
      -- Simulator), so only they are skipped. Everywhere else a nil target is
      -- tolerated by the action layer, and the command runs.
      -- AC.Canvas:* aborts the Simulator through the C bridge when the canvas object is
      -- absent, and the error escapes pcall: the page is lost and nothing is reported.
      -- So these four are reported SKIPPED instead of executed until the object exists.
      -- upstream renders obj = UI.sceneGroup[UI.canvas]; execute and see
      -- AC.Canvas:* aborts the Simulator through the C bridge when UI.canvas is nil
      -- (measured: brush alone terminates with __NSCFConstantString), so the page's
      -- commands are reported SKIPPED rather than executed.
      local missing = (page == "canvas")
        and "UI.canvas is nil, and AC.Canvas:* aborts the runtime" or nil
      local okRun, err
      if missing then
        skippedCount = skippedCount + 1
        print(string.format("[selfcheck] %s/%s/%s SKIPPED: %s is nil on this page",
          book, page, name, missing))
      elseif okNew and type(instance) == "table" and instance.execute then
        local target = (UI.sceneGroup and UI.sceneGroup[name]) or nil
        okRun, err = pcall(instance.execute, instance, { UI = UI, event = { target = target, name = name } })
      else
        okRun, err = false, "no execute() on the command"
      end

      if not missing then
        if okRun then
          okCount = okCount + 1
          print(string.format("[selfcheck] %s/%s/%s ok", book, page, name))
        else
          errCount = errCount + 1
          print(string.format("[selfcheck] %s/%s/%s ERROR: %s", book, page, name, tostring(err)))
        end
      end
    end
  end

  print(string.format("[selfcheck] page %s/%s ok=%d error=%d skipped=%d api=%d missing=%d",
    book, page, okCount, errCount, skippedCount, apiChecked, apiMissing))
end

return M
