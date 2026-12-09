-- propShot.lua — open one command's props panel in the editor and leave it on screen.
--
--   require("selfcheck.propshot").run(scene, "autoPlay")
--
-- Call it from a page's onInit (Scripts/propshot.sh does that, then captures the
-- Simulator window and restores the scene). It uses the same in-process path the
-- plugin's own Test suites use — UI.editor.actionIcon.callBack to open the action
-- editor, then the row's :touch{phase="ended"} to select it — because the kwik CLI
-- has no verb for selecting a *command*: `kwik editor select` only takes a layer.

local M = {}

local function describe(row)
  if type(row) ~= "table" then return "?" end
  local bits = {}
  for _, k in ipairs({ "text", "name", "layer", "class", "action" }) do
    if row[k] ~= nil then bits[#bits + 1] = k .. "=" .. tostring(row[k]) end
  end
  return table.concat(bits, " ")
end

function M.run(UI, wanted)
  -- the editor view attaches after the page scene is shown, so look it up late
  timer.performWithDelay(2500, function()
    local ed = UI.editor or require("editor.index")
    if not ed or not ed.actionIcon then
      print("[propshot] no editor yet (UI.editor nil)")
      return
    end
    local icon = ed.actionIcon
    -- 1. open the action editor exactly like Test/helper.lua selectIcon("action")
    icon.callBack { target = icon }
    print("[propshot] opened the action editor for " .. tostring(wanted))
    timer.performWithDelay(1500, function()
    local actionTable = require("editor.action.actionTable")
    local objs = actionTable and actionTable.objs or {}
    print("[propshot] actionTable rows=" .. tostring(#objs))
    for i = 1, #objs do print("[propshot]   row " .. i .. ": " .. describe(objs[i])) end

    if not wanted then print("[propshot] editor open, no row selected"); return end
    local chosen
    for i = 1, #objs do
      local row = objs[i]
      local label = tostring(row.text or row.name or "")
      if label == wanted or label:find(wanted, 1, true) then chosen = row break end
    end

    if not chosen then
      print("[propshot] no row matched " .. tostring(wanted))
      return
    end

    chosen:touch { phase = "ended" }
    print("[propshot] selected " .. describe(chosen))

    -- 2. the props panel: the editor opens it from its Edit menu for the selected row
    timer.performWithDelay(600, function()
      local keys = {}
      for k, v in pairs(actionTable) do
        if type(v) == "table" and v.tap then keys[#keys + 1] = k end
      end
      print("[propshot] actionTable tappable: " .. table.concat(keys, ", "))
      -- a double tap on the row is the editor's own gesture for its props
      if chosen.tap then chosen.tap { target = chosen } end
      print("[propshot] double-tapped the row")
    end, 1)

    timer.performWithDelay(1800, function()
      local t = ed.viewStore and ed.viewStore.actionCommandPropsTable
      if t then
        local props = t.model and t.model.properties
        print("[propshot] propsTable model.properties=" .. tostring(props and #props))
        if props then
          for i = 1, #props do print("[propshot]   prop " .. i .. ": " .. tostring(props[i].name) .. "=" .. tostring(props[i].value)) end
        end
        print("[propshot] propsTable objs=" .. tostring(t.objs and #t.objs))
        print("[propshot] propsTable x=" .. tostring(t.x) .. " y=" .. tostring(t.y))
      end
      for _, name in ipairs({ "actionCommandTable", "actionCommandPropsTable", "classProps", "actionbox" }) do
        local t = ed[name] or (ed.viewStore and ed.viewStore[name])
        if t then
          print(string.format("[propshot] %s present (rows=%s)", name,
            tostring(t.objs and #t.objs)))
        end
      end
      print("[propshot] ready")
      end, 1)
    end, 1)
  end, 1)
end

return M
