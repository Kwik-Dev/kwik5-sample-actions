-- Screenshots for kwik5-document's In-App Purchase tutorial page.
--
-- Instrumented into page02's onInit by Scripts/iap-screenshots.sh. This module does not write
-- images: `display.save` aborts the Simulator in this build (`__NSCFConstantString`, measured on
-- 2026.3739 even for a plain full-screen save), so it drives the app state and prints one
-- `SHOT <name>` marker per state, 2.6 s apart, and the shell script captures the Simulator window
-- with `screencapture` when it sees the marker.
--
--   iap-01-shop.png        page02, nothing bought: OPEN PAGE 3 / BUY PAGE 3 / RESTORE
--   iap-02-locked.png      page03, shown for a moment before the lock rewinds it
--   iap-03-shop-bought.png page02 after the purchase: BUY PAGE 3 has hidden itself
--
-- The only liberty taken for the photos: page03's `unlock.delay` is stretched to 3 s so the
-- locked page stays on screen long enough to capture. It is printed below so the shot is not
-- mistaken for the shipped 0.6 s behaviour.

local M = {}

local GAP = 3000
-- Long enough to photograph the locked page before the guard rewinds it.
local PHOTO_DELAY = 4

local function log(fmt, ...)
  print(string.format("[shots] " .. fmt, ...))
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
  if store then
    pcall(function() store:init() end)
    pcall(function() store:resetInventory() end)
    pcall(function() store:init() end)
  end

  local function later(ms, fn)
    timer.performWithDelay(ms, fn, 1)
  end

  later(1200, function()
    log("SHOT iap-01-shop")
  end)

  later(1200 + GAP, function()
    local page03 = package.loaded["App." .. book .. ".page03"]
    if page03 and page03.model and page03.model.unlock then
      page03.model.unlock.delay = PHOTO_DELAY
      log("page03 unlock.delay=%d for the photo (shipped value is 0.6); the capture lands ~1 s after", PHOTO_DELAY)
    end
    AC.Page:gotoPage("page03", "", 0, 200)
  end)

  later(1200 + 2 * GAP, function()
    log("SHOT iap-02-locked")
  end)

  later(1200 + 3 * GAP, function()
    if store then
      pcall(function() store:grant("page03") end)
    end
    AC.Page:gotoPage("page02", "", 0, 200)
  end)

  later(1200 + 4 * GAP, function()
    log("SHOT iap-03-shop-bought")
  end)

  later(1200 + 5 * GAP, function()
    log("SHOTS DONE")
  end)
end

return M
