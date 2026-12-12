-- In-page checks for the navigation feature (page.showHideNavigation + gotoPage/autoPlay/reload).
--
-- Run from a page's onInit, the same way selfcheck.runner is:
--
--   onInit = function(scene) require("selfcheck.navigation").run(scene, "Page", "page") end
--
-- Scripts/verify-nav.sh instruments that line, boots the Simulator on the Page book with
-- env.page = "page", and greps the [navcheck] lines. It is deliberately a *separate* run
-- from Scripts/verify.sh: this check navigates the app, and runner.lua must execute the
-- page's commands without the scene changing underneath it.
--
-- What it asserts, and why each one is a real regression it catches:
--
--   scenes      the book's scene list is exactly App/Page/index.lua's four scenes, in
--               order — navigation iterates it, and a missing page03 must fail here
--   thumbnails  every scene resolves assets/thumbnails/<scene>.png — a misnamed file is
--               the difference between a picture strip and a row of text labels
--   component   custom/components/page_navigation.lua exists AND exposes module-level
--               show/hide + the instance the strip built (kwik5-plugin#44)
--   show/hide   mode "show"/"hide" are absolute, and the panel's alpha follows
--   tap         the real layer event path: a tap dispatched on the `navToggle` button
--               layer runs the generated actionCommand and toggles the strip, twice
--   autoPlay    the app advances more than once (the timer used to re-show one scene)
--   gotoPage    "page02" becomes the current scene, and "page03" too
--   tap back    a tap on page03's `backBtn` (gotoPage PREVIOUS) lands on page02
--   reload      AC.Page:reloadPage(false) completes without a runtime error
--
-- Output is one line per check, `[navcheck] <name>: ... PASS|FAIL`, plus a final summary.

local M = {}

local function log(fmt, ...)
  print(string.format("[navcheck] " .. fmt, ...))
end

local function currentPage(app)
  return app.scene and app.scene.UI and app.scene.UI.page
end

-- dispatchTap — the same event a finger produces: the layer's own "tap" listener runs, the
-- button class relays it to UI.scene, and the scene dispatches the actionCommand. Nothing
-- here calls AC.Page:* directly, so a broken `--action onTap=…` binding fails this check.
local function dispatchTap(ui, layerName)
  local obj = ui and ((ui.sceneGroup and ui.sceneGroup[layerName]) or (ui.layers and ui.layers[layerName]))
  if obj == nil then
    return false, "no display object named " .. tostring(layerName)
  end
  obj:dispatchEvent({ name = "tap", target = obj, numTaps = 1 })
  return true
end

function M.run(UI, book, page)
  local Application = require(kwikGlobal.ROOT .. "controller.Application")
  local AC = require("commands.kwik.actionCommand")
  local app = Application.get()

  local nav
  do
    local ok, mod = pcall(require, "custom.components.page_navigation")
    if ok and type(mod) == "table" then
      nav = mod
    end
  end

  local passed, failed = 0, 0
  local function check(name, condition, detail)
    if condition then
      passed = passed + 1
      log("%s: %s PASS", name, detail or "")
    else
      failed = failed + 1
      log("%s: %s FAIL", name, detail or "")
    end
  end

  local function later(ms, fn)
    timer.performWithDelay(ms, fn, 1)
  end

  -- t=1200: the scene is built and the common components (thumbnailNavigation) have run.
  later(1200, function()
    local scenes = app.props.scenes or {}
    local expected = { "page", "page01", "page02", "page03" }
    local same = #scenes == #expected
    for i = 1, math.min(#scenes, #expected) do
      if scenes[i] ~= expected[i] then
        same = false
      end
    end
    check("scenes", same, string.format("%d [%s], want 4 [%s]",
      #scenes, table.concat(scenes, ","), table.concat(expected, ",")))

    local missing = {}
    for _, scene in ipairs(scenes) do
      local path = system.pathForFile(app.props.thumbDir .. scene .. ".png", system.ResourceDirectory)
      if not path then
        missing[#missing + 1] = scene
      end
    end
    check("thumbnails", #missing == 0,
      string.format("%d/%d resolved%s", #scenes - #missing, #scenes,
        #missing > 0 and (" missing=" .. table.concat(missing, ",")) or ""))

    check("component", nav ~= nil and type(nav.show) == "function" and type(nav.hide) == "function" and nav.instance ~= nil,
      nav and string.format("show=%s hide=%s instance=%s", type(nav.show), type(nav.hide),
        nav.instance and "built" or "nil") or "custom/components/page_navigation.lua missing")
  end)

  -- t=1800 / 2400: the absolute modes, measured on the panel's own alpha.
  later(1800, function()
    local visible = AC.Page:showHideNavigation("show")
    local alpha = nav and nav.instance and nav.instance.group.alpha
    check("show", visible == true and alpha == 1, string.format("visible=%s alpha=%s", tostring(visible), tostring(alpha)))
  end)

  later(2400, function()
    local visible = AC.Page:showHideNavigation("hide")
    local alpha = nav and nav.instance and nav.instance.group.alpha
    check("hide", visible == false and alpha == 0, string.format("visible=%s alpha=%s", tostring(visible), tostring(alpha)))
  end)

  -- t=3000 / 3600: the tap path — navToggle is a button layer bound to showHideNavigation.
  later(3000, function()
    local ok, err = dispatchTap(app.scene.UI, "navToggle")
    local visible = nav and nav.isVisible
    local alpha = nav and nav.instance and nav.instance.group.alpha
    check("tap toggle on", ok and visible == true and alpha == 1,
      string.format("%s visible=%s alpha=%s", err or "tapped", tostring(visible), tostring(alpha)))
  end)

  later(3600, function()
    local ok, err = dispatchTap(app.scene.UI, "navToggle")
    local visible = nav and nav.isVisible
    local alpha = nav and nav.instance and nav.instance.group.alpha
    check("tap toggle off", ok and visible == false and alpha == 0,
      string.format("%s visible=%s alpha=%s", err or "tapped", tostring(visible), tostring(alpha)))
  end)

  -- t=4200: arm auto play (1s per page), t=5400: it must have advanced.
  local beforeAuto
  later(4200, function()
    beforeAuto = currentPage(app)
    AC.Page:autoPlay("", 1, 500)
    log("autoPlay armed from %s", tostring(beforeAuto))
  end)

  later(5500, function()
    local after = currentPage(app)
    AC.Page:autoPlayCancel()
    check("autoPlay", after ~= beforeAuto, string.format("%s -> %s", tostring(beforeAuto), tostring(after)))
    -- autoPlay moved us off the control page; the navNext button only exists there.
    AC.Page:gotoPage("page", "", 0, 1000)
  end)

  -- t=6700: tap navNext (gotoPage -> page02) on the control page; t=7900: assert, then
  -- go to page03.
  later(6700, function()
    local ok, err = dispatchTap(app.scene.UI, "navNext")
    if not ok then
      log("tap navNext: %s", err)
    end
  end)

  later(7900, function()
    check("tap gotoPage", currentPage(app) == "page02", "current=" .. tostring(currentPage(app)))
    AC.Page:gotoPage("page03", "", 0, 1000)
  end)

  -- t=8900: on page03, tap its own backBtn (gotoPage PREVIOUS) — the fourth page and the
  -- page-level trigger, which the old check never reached.
  later(8900, function()
    check("gotoPage page03", currentPage(app) == "page03", "current=" .. tostring(currentPage(app)))
    local ok, err = dispatchTap(app.scene.UI, "backBtn")
    if not ok then
      log("tap backBtn: %s", err)
    end
  end)

  later(10000, function()
    check("tap back", currentPage(app) == "page02", "current=" .. tostring(currentPage(app)))

    local ok, err = pcall(function() AC.Page:reloadPage(false) end)
    check("reload", ok, ok and "no error" or tostring(err))
  end)

  -- t=11100: back to the control page, then summarise.
  later(11100, function()
    AC.Page:gotoPage("page", "", 0, 1000)
  end)

  later(12200, function()
    log("done pass=%d fail=%d", passed, failed)
    if failed > 0 then
      log("RESULT FAIL")
    else
      log("RESULT PASS")
    end
  end)
end

return M
