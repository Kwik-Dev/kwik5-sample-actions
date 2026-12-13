-- In-page checks for the In-App Purchase sample (Page-IAP book).
--
-- Run from page02's onInit, the same way selfcheck.runner is:
--
--   onInit = function(scene) require("selfcheck.iap").run(scene, "Page-IAP", "page02") end
--
-- Scripts/verify-iap.sh instruments that line, boots the Simulator on the Page-IAP book with
-- env.page = "page02" (the shop), and greps the [iapcheck] lines.
--
-- What it asserts, and why each one is a real regression it catches:
--
--   store        components/store/{model,IAP}.lua resolve from the project, the catalogue has the
--                product the page names, and the Simulator reports the store usable — the
--                "module 'components.store.IAP' not found" failure this sample exists against
--   api          AC.Purchase:buy / AC.Purchase:restore exist, so the editor's Buy Product and
--                Restore Product classes are backed by a runtime
--   buy command  page02's buyPage03 module names AC.Purchase:buy("page03") — the catalogue key
--                the page lock also uses, so the two cannot drift apart
--   locked       the page is locked before it is bought
--   lock rewind  entering page03 un-bought rewinds to page02 (kwik4's behaviour: the page shows
--                for `delay` seconds, then the reader is sent back)
--   grant        the inventory entry a successful purchase writes makes the page unlocked
--   page03 stays entering page03 now keeps it on screen
--   buy hidden   page02's buyBtn button hides itself once the product is owned (buyProductHide)
--   restore      clearing the inventory re-locks the page, and iap_badger's own restore sweep
--                (`fakeRestoreProducts`, what the store's restore callback produces) unlocks it
--
-- The debug purchase/restore alerts iap_badger shows on the Simulator ask a human which fake
-- store response to give; a headless run cannot answer them, so the purchase itself is measured
-- through `IAP:grant` (the same inventory write the purchase listener performs) and the restore
-- through `IAP:simulateRestore`. Clicking through the real alerts is the manual step in
-- Scripts/README.md.
--
-- Output is one line per check, `[iapcheck] <name>: ... PASS|FAIL`, plus a final summary.

local M = {}

local function log(fmt, ...)
  print(string.format("[iapcheck] " .. fmt, ...))
end

local function currentPage(app)
  return app.scene and app.scene.UI and app.scene.UI.page
end

-- Reads the module text, so a command that no longer mentions the API fails here instead of
-- "passing" because nothing runs.
local function moduleText(path)
  local fh = io.open(path, "r")
  if not fh then
    return ""
  end
  local text = fh:read("*a") or ""
  fh:close()
  return text
end

function M.run(UI, book, page)
  local Application = require(kwikGlobal.ROOT .. "controller.Application")
  local AC = require("commands.kwik.actionCommand")
  local app = Application.get()

  local store
  do
    local ok, mod = pcall(require, "components.store.IAP")
    if ok and type(mod) == "table" then
      store = mod
    end
  end
  local model
  do
    local ok, mod = pcall(require, "components.store.model")
    if ok and type(mod) == "table" then
      model = mod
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

  -- t=1000: start from "nothing bought", then check the glue itself.
  later(1000, function()
    local usable = store ~= nil
    local catalogue = model and model.products and model.products.page03
    if store then
      pcall(function() store:init() end)
      -- A previous run leaves an inventory behind; "locked" has to mean locked.
      pcall(function() store:resetInventory() end)
      pcall(function() store:init() end)
    end
    local canBuy = store and (function()
      local ok, value = pcall(function() return store:canMakePurchases() end)
      return ok and value == true
    end)() or false
    check("store", usable and catalogue ~= nil and canBuy,
      string.format("IAP=%s catalogue.page03=%s canMakePurchases=%s",
        usable and "loaded" or "MISSING",
        catalogue and (catalogue.apple or "no apple id") or "MISSING",
        tostring(canBuy)))

    local api = type(AC.Purchase) == "table"
      and type(AC.Purchase.buy) == "function" and type(AC.Purchase.restore) == "function"
    check("api", api, string.format("AC.Purchase.buy=%s restore=%s",
      type(AC.Purchase and AC.Purchase.buy), type(AC.Purchase and AC.Purchase.restore)))

    -- The action panel's categories are the plugin's catalogue (editor/action/index.lua:25 reads
    -- this same module), so this is the editor's list, not a copy of it.
    local menuOk, menu = pcall(require, "kwiksher.resources.template.commands.model")
    local offered = false
    if menuOk and type(menu) == "table" and type(menu.menu) == "table" then
      for _, group in ipairs(menu.menu) do
        if group.name == "Interactions" and type(group.children) == "table" then
          for _, child in ipairs(group.children) do
            if child.name == "Purchase" and child.commandClass == "purchase" then
              offered = true
            end
          end
        end
      end
    end
    local classes = menuOk and type(menu) == "table" and type(menu.commands) == "table"
      and menu.commands.purchase
    check("editor menu",
      offered and classes ~= nil and classes.buy ~= nil and classes.restore ~= nil,
      string.format("Interactions>Purchase=%s buy.product=%s restore.params=%s",
        tostring(offered),
        tostring(classes and classes.buy and classes.buy.product),
        tostring(classes and classes.restore and next(classes.restore) or "none")))

    local root = system.pathForFile("App", system.ResourceDirectory)
    local text = moduleText(root .. "/" .. book .. "/commands/page02/buyPage03.lua")
    local namesApi = text:find('AC%.Purchase:buy%("page03"%)') ~= nil
    check("buy command", namesApi, namesApi and 'AC.Purchase:buy("page03")'
      or "buyPage03.lua no longer names AC.Purchase:buy(\"page03\")")

    check("locked", store ~= nil and not store:isUnlocked("page03"),
      "isUnlocked(page03)=" .. tostring(store and store:isUnlocked("page03")))

    -- The spinner is the one piece of the buy flow a headless run can build: the purchase itself
    -- ends in iap_badger's "which store response?" alert, which needs a human.
    local spinnerOk, spinnerErr = pcall(function()
      local view = require("components.store.view").new()
      view:show("App Store")
      view:remove()
    end)
    check("spinner", spinnerOk, spinnerOk and "shown and removed" or tostring(spinnerErr))
  end)

  -- t=1200: enter the locked page un-bought. The guard rewinds after 0.6s (page03.lua's delay).
  later(1200, function()
    AC.Page:gotoPage("page03", "", 0, 1000)
  end)

  later(2600, function()
    check("lock rewind", currentPage(app) == "page02",
      "current=" .. tostring(currentPage(app)) .. " (want page02)")
  end)

  -- t=2800: what a successful purchase writes.
  later(2800, function()
    local granted = store and store:grant("page03") or false
    check("grant", granted == true and store:isUnlocked("page03") == true,
      "grant(page03)=" .. tostring(granted))
  end)

  -- t=3400: the same page again, now owned.
  later(3400, function()
    AC.Page:gotoPage("page03", "", 0, 1000)
  end)

  later(4600, function()
    check("page03 stays", currentPage(app) == "page03",
      "current=" .. tostring(currentPage(app)) .. " (want page03)")
    AC.Page:gotoPage("page02", "", 0, 1000)
  end)

  -- t=6000: the Buy button on the shop page must have hidden itself.
  later(6000, function()
    local obj = app.scene and app.scene.UI and app.scene.UI.sceneGroup
      and app.scene.UI.sceneGroup["buyBtn"]
    local alpha = obj and obj.alpha
    check("buy hidden", alpha == 0, "buyBtn.alpha=" .. tostring(alpha) .. " (want 0)")
  end)

  -- t=6200: forget the purchase, then restore it the way the store's callback would.
  later(6200, function()
    if store then
      pcall(function() store:resetInventory() end)
      pcall(function() store:init() end)
    end
    local relocked = store and not store:isUnlocked("page03")
    if store then
      pcall(function() store:simulateRestore() end)
    end
    local restored = store and store:isUnlocked("page03")
    check("restore", relocked == true and restored == true,
      string.format("after reset unlocked=%s, after restore unlocked=%s",
        tostring(not relocked), tostring(restored)))
  end)

  later(7200, function()
    log("done pass=%d fail=%d", passed, failed)
    if failed > 0 then
      log("RESULT FAIL")
    else
      log("RESULT PASS")
    end
  end)
end

return M
