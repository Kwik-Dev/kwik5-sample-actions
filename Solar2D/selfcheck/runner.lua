-- Executes every generated ActionCommand once, inside the Simulator.
--
-- For each App/<book>/<page>/commands/<cmd>.lua it requires the module, builds a
-- command, and calls command:execute{UI = stub, event = {target = rect}} inside
-- pcall. The stub resolves any layer/audio/timer/animation name to a real
-- display object, so the AC calls get valid arguments; a command that still
-- fails is a genuine defect (or one that needs a real asset).
--
-- Run it with Scripts/selfcheck.sh. Results go to the console as
--   [selfcheck] <book>/<page>/<cmd> ok|ERROR: <message>

local lfs = require("lfs")

local M = {}

-- A permissive stand-in for every object the AC layer touches: any field
-- yields another stand-in, and any call returns true. An error therefore means
-- the command itself is wrong, not that a prop is missing.
local bh = setmetatable({}, {
  __index = function() return bh end,
  __call = function() return true end,
  __newindex = function() end,
})

local timers = setmetatable({}, {
  __index = function(t, name)
    local handle = timer.performWithDelay(600000, function() end, 1)
    rawset(t, name, handle)
    return handle
  end,
})

local function stub()
  local UI = {
    getCommands = function() return {} end,
    page = "run",
    book = "selfcheck",
    editor = { currentClass = "" },
  }
  UI.timers = timers
  return setmetatable(UI, { __index = function() return bh end })
end

-- the AC modules reach for these globals; outside a running page they are nil
local function provideGlobals()
  if rawget(_G, "app") == nil then rawset(_G, "app", bh) end
end

-- Runs one page's commands inside that page's own runtime, so the AC layer sees
-- the real UI: sceneGroup, animations, audios, timers, layers.
-- Called from a scene's onInit (see Scripts/verify.sh).
function M.runPage(UI, book, page)
  local scene = package.loaded["App." .. book .. "." .. page]
  local commands = scene and scene.model and scene.model.commands or {}
  local okCount, errCount = 0, 0
  for _, name in ipairs(commands) do
    local okModule, mod = pcall(require, "App." .. book .. ".commands." .. page .. "." .. name)
    if not okModule then
      errCount = errCount + 1
      print(string.format("[selfcheck] %s/%s/%s ERROR require: %s", book, page, name, tostring(mod)))
    else
      local okNew, instance = pcall(function() return mod:new() end)
      local okRun, err
      if okNew and type(instance) == "table" and instance.execute then
        local target = (UI.sceneGroup and UI.sceneGroup[name]) or nil
        okRun, err = pcall(instance.execute, instance, { UI = UI, event = { target = target, name = name } })
      else
        okRun, err = false, "no execute() on the command"
      end
      if okRun then
        okCount = okCount + 1
        print(string.format("[selfcheck] %s/%s/%s ok", book, page, name))
      else
        errCount = errCount + 1
        print(string.format("[selfcheck] %s/%s/%s ERROR: %s", book, page, name, tostring(err)))
      end
    end
  end
  print(string.format("[selfcheck] page %s/%s ok=%d error=%d", book, page, okCount, errCount))
end

function M.run()
  provideGlobals()
  local root = system.pathForFile("App", system.ResourceDirectory)
  local books = {}
  for entry in lfs.dir(root) do
    if entry:sub(1, 1) ~= "." and entry ~= "selfcheck" and entry ~= "bookstore.lua" then
      local path = root .. "/" .. entry
      local attr = lfs.attributes(path)
      if attr and attr.mode == "directory" then books[#books + 1] = entry end
    end
  end
  table.sort(books)

  local okCount, errCount, total = 0, 0, 0
  local apiChecked, apiMissing = 0, 0
  local failures = {}

  for _, book in ipairs(books) do
    local okIndex, scenes = pcall(require, "App." .. book .. ".index")
    if okIndex and type(scenes) == "table" then
      for _, page in ipairs(scenes) do
        print("[selfcheck] >>> " .. book .. "/" .. page)
        local okScene, scene = pcall(require, "App." .. book .. "." .. page)
        local commands = okScene and scene.model and scene.model.commands or {}
        for _, name in ipairs(commands) do
          total = total + 1
          local UI = stub()
          local okModule, mod = pcall(require, "App." .. book .. ".commands." .. page .. "." .. name)
          if not okModule then
            errCount = errCount + 1
            failures[#failures + 1] = string.format("%s/%s/%s ERROR require: %s", book, page, name, tostring(mod))
          else
            local okNew, instance = pcall(function() return mod:new() end)
            -- the rendered module names AC.<Class>:<method>; the plugin's own AC
            -- table is the authority on whether that method exists (strings on
            -- bytecode cannot tell a definition from a mention)
            if okNew and type(instance) == "table" then
              local mt = getmetatable(instance)
              local AC = type(mt) == "table" and mt.__index or nil
              if type(AC) == "table" then
                local path = root .. "/" .. book .. "/commands/" .. page .. "/" .. name .. ".lua"
                local fh = io.open(path, "r")
                local text = fh and fh:read("*a") or ""
                if fh then fh:close() end
                for cls, meth in text:gmatch("AC%.([%a_]+)[:.](%a[%w_]*)") do
                  apiChecked = apiChecked + 1
                  local target = AC[cls]
                  if type(target) ~= "table" or type(target[meth]) ~= "function" then
                    apiMissing = apiMissing + 1
                    print(string.format("[selfcheck] api MISSING AC.%s:%s (%s/%s/%s)", cls, meth, book, page, name))
                  end
                end
              end
            end
            local okRun, err
            if okNew and type(instance) == "table" and instance.execute then
              local target = bh
              okRun, err = pcall(instance.execute, instance, { UI = UI, event = { target = target } })
            else
              okRun, err = false, "no execute() on the command"
            end
            if okRun then
              okCount = okCount + 1
              print(string.format("[selfcheck] %s/%s/%s ok", book, page, name))
            else
              errCount = errCount + 1
              local line = string.format("%s/%s/%s ERROR: %s", book, page, name, tostring(err))
              failures[#failures + 1] = line
              print("[selfcheck] " .. line)
            end
          end
        end
      end
    end
  end

  print(string.format("[selfcheck] summary ok=%d error=%d total=%d", okCount, errCount, total))
  print(string.format("[selfcheck] api checked=%d missing=%d", apiChecked, apiMissing))
  for _, line in ipairs(failures) do print("[selfcheck] FAIL " .. line) end
  print("[selfcheck] done")
end

return M
