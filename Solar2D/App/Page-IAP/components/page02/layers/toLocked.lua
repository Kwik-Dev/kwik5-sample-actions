-- $weight=
--
local parent,root, M = newModule(...)
local app = require "controller.Application"
--
local layerProps = {
  name     = "toLocked",
  x        = 480,
  y        = 1000,
  width    =  320,
  height    =  40,
  xScale = 1,
  yScale = 1,
  anchorX = 0.5,
  anchorY = 0.5,
  rotation = 0,
  
  color    = { 1, 1, 1, 1 },
  
  text     = "OPEN PAGE 3",
  -- width    = nil, -- 120,
  font     = "native.systemFont",
  fontSize = 22, --
  align    = "center",  -- Alignment parameter
  shapedWith    = "new_text"
}
M.layerProps = layerProps
--
function M:init(UI)
  --local sceneGroup = UI.sceneGroup
end
--
function M:create(UI)
  local layerProps = self.layerProps
  -- Do not write the converted position back into layerProps: this module is cached in
  -- package.loaded, so a page reload (page.reload) would convert the already-converted
  -- coordinates a second time and move the text off the page.
  local props = {}
  for k, v in pairs(layerProps) do props[k] = v end
  props.x, props.y = app.getPosition(layerProps.x, layerProps.y)
  local  obj = display.newText(props)
  obj.name = layerProps.name
  if layerProps.color then
    obj:setFillColor(unpack(layerProps.color))
  end
  obj.anchorX = layerProps.anchorX or 0.5
  obj.anchorY = layerProps.anchorY or 0.5
  obj.rotation = layerProps.rotation or 0
  obj.shapedWith = layerProps.shapedWith
  obj.oldAlpha = 1
  obj.layerIndex = #UI.layers+1
  UI.layers[obj.layerIndex] = obj
  UI.sceneGroup:insert(obj)
  UI.sceneGroup[obj.name] = obj
end
--
function M:didShow(UI)
end
--
function M:didHide(UI)
end
--
function  M:destroy(UI)
end
--
function M:new(props)
  return self:newInstance(props, layerProps)
end
--
return M
