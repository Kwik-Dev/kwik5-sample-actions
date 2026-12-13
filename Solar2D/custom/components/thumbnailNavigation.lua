local M = {}
-- The same module `pageAction.lua` toggles (page.showHideNavigation). `kNavi` was a
-- second, unpatched copy under Solar2D/lua_modules, so the panel and the action were
-- always two different objects and show/hide could never reach the one on screen.
local navigation = require("custom.components.page_navigation")
local shapes     = require("shapes")

local defaults = {
  backColor       = {255, 255, 255},
  thumbnailWidth  = 1920/10,
  thumbnailHeight = 1280/10,
  alpha           = 0, --background
  direction       = "top", -- top, bottom, left, right
  exclude         = {},    -- scene names left out of the strip
}

-- Defaults apply to every book; the per-book table only overrides them or opts out.
-- This catalogue is one book per action category, and those books are single-page command
-- demos — the page *is* the content — so they opt out of the strip. `Page` is the
-- navigation sample and keeps the defaults.
local navigationProps = {
  Animation      = false,
  Audio          = false,
  Controls       = false,
  Image          = false,
  Interactions   = false,
  Layer          = false,
  Physics        = false,
  Replacements   = false,
  -- The In-App Purchase sample: three pages for the shop/lock story, not a page browser, and
  -- its assets/thumbnails/ are deliberately empty (the plates are shapes, not plates from a PSD).
  ["Page-IAP"]   = false,
  -- The navigation sample: strip along the bottom (clear of the editor's layer panel),
  -- opener at the bottom-right so it is visible while the editor UI is up.
  Page = {
    direction = "bottom",
    -- 96x64 thumbnails (the strip divides these by 4): readable at the page frame's
    -- width, and still clear of the button row above it.
    thumbnailWidth = 1920/5,
    thumbnailHeight = 1280/5,
    openButton = { anchor = "bottomRight", margin = 28, size = 22 },
  },
}

-- Resolved once per book: init() stores UI on the returned table and create() then reads it
-- back, so handing out a fresh table per call left `props.UI` nil at create time.
local resolved = {}
local function propsFor(name)
  if resolved[name] ~= nil then
    return resolved[name] or nil
  end
  local perBook = navigationProps[name]
  if perBook == false then
    resolved[name] = false
    return nil
  end
  local props = {}
  for k, v in pairs(defaults) do props[k] = v end
  for k, v in pairs(perBook or {}) do props[k] = v end
  resolved[name] = props
  return props
end
--
local function naviListener(page)
  print("page_navigation", page)
end
--
function M:init(UI)
  local props = propsFor(UI.scene.app.name)
  if props then
    props.UI = UI
  end
end
--
function M:create(UI)
  local sceneGroup = UI.sceneGroup
  -- print("-- create thumbnailNavigation --", UI.scene.app.name)
  local props = propsFor(UI.scene.app.name)
  if props then
    local obj = navigation.new(props, naviListener)
    --
    sceneGroup:insert(obj.group)
    self.kNavi = obj

    -- The opener (the small triangle). Default is the legacy top-left corner; a project
    -- can move it with props.openButton = { anchor = "bottomRight", margin = 28, size = 22 },
    -- which keeps it clear of the editor's layer panel in editor mode.
    local opener = props.openButton or {}
    local size = opener.size or 20
    local margin = opener.margin or 10
    -- Same rectangle the strip uses: the page frame (the editor's green guide) in editor
    -- mode, the safe-area edges when the editor is off.
    -- `stage()` is page_navigation's page-frame/safe-area rect; fall back to the safe area
    -- if a project still carries an older copy of that component.
    local sx, sy, sw, sh
    if type(navigation.stage) == "function" then
      sx, sy, sw, sh = navigation.stage()
    else
      sw = display.safeActualContentWidth or display.actualContentWidth
      sh = display.safeActualContentHeight or display.actualContentHeight
      sx = (display.contentWidth - sw) / 2
      sy = (display.contentHeight - sh) / 2
    end
    local tx, ty = 10, 10
    if opener.anchor == "bottomRight" then
      tx, ty = sx + sw - margin, sy + sh - margin
    elseif opener.anchor == "bottomLeft" then
      tx, ty = sx + margin, sy + sh - margin
    elseif opener.anchor == "topRight" then
      tx, ty = sx + sw - margin, sy + margin
    elseif opener.anchor == "topLeft" then
      tx, ty = sx + margin, sy + margin
    end
    if opener.x then tx = opener.x end
    if opener.y then ty = opener.y end
    self.triangle = shapes.triangle.equi(tx, ty, size)

    self.triangle:rotate(90)
    self.triangle:setFillColor(0,0,1)
    self.triangle.tap = function(event)
      self.kNavi:show()
      return true
    end
    sceneGroup:insert(self.triangle)
  end
end
--
function M:didShow(UI)
  if self.kNavi then
    self.kNavi:hide()
    if self.triangle and self.triangle.addEventListener then
      self.triangle:addEventListener("tap", self.triangle)
    end
  end
end
--
function M:didHide(UI)
  if self.kNavi and self.triangle then
    self.triangle:removeEventListener("tap", self.triangle)
  end
end
--
function M:destroy(UI)
end
--
return M
