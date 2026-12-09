local parent,root, M = newModule(...)
local layerProps = require(M.layerMod).layerProps or {}
local json = require("json")
local M = {
  name ="ellipse_0",
  class = "sprite", -- spritesheet
  -- sheet = ellipse_0_sheet,
  properties = {
    target = "ellipse_0",
    filename = "sprites/sprites.png",
    sheetInfo = "",
    sheetContentWidth  = 800,
    sheetContentHeight = 200,
    numFrames          = 64,
    width              = 50,
    height             = 50,
    sheetType  = "uniform-sized", -- uniform-sized TexturePacker, Animate
  },
  book = "Replacements",
  layerProps = layerProps
}
M.sequenceData = {
  { name = "default",
  start = 1,
  count = 4,
  time = 1000,
  loopCount = 0,
  loopDirection = "forward",
  },
  { name = "test",
    frames = { 1,5,9,13 },
    time = 1000,
    loopCount = 0,
    loopDirection = "forward",
  },
}
--
local options = nil
if M.properties.sheetType == "TexturePacker" then
  --
  local path = "App."..M.book..".assets."..M.properties.sheetInfo
  path = path:gsub("/", ".")
  path = path:gsub(".lua", "")
  --
  local sheetInfo = require(path)
  options = {frames = sheetInfo.frames}
  --
elseif M.properties.sheetType == "Animate" then
  --
  local function newSheetInfo()
    local sheetInfo = {}
    sheetInfo.frames = {}
    local jsonFile = function(filename )
      local path = system.pathForFile( "App/"..M.book.."/assets/"..filename, system.ResourceDirectory )
      local contents
      local file = io.open( path, "r" )
      if file then
        contents = file:read("*a")
        io.close(file)
        file = nil
      end
      return contents
    end
    --
    local animateJson = json.decode( jsonFile(M.properties.sheetInfo) )
    --print (sheetInfo, #animateJson.frames)
    for i=1, #animateJson.frames do
      local frame = animateJson.frames[i].frame
      local spriteSourceSize = animateJson.frames[i].spriteSourceSize
      sheetInfo.frames[i] = {x=frame.x, y=frame.y, width=frame.w, height= frame.h, sourceX = spriteSourceSize.x, sourceY = spriteSourceSize.y, sourceWidth = spriteSourceSize.w, sourceHeight = spriteSourceSize.h}
    end
    sheetInfo.sheetContentWidth = animateJson.meta.size.w
    sheetInfo.sheetContentHeight = animateJson.meta.size.h
    return sheetInfo
  end
  --
  options = newSheetInfo()
else
  options = {
    width              = M.properties.width,
    height             = M.properties.height,
    numFrames          = M.properties.numFrames,
    sheetContentWidth  = M.properties.sheetContentWidth,
    sheetContentHeight = M.properties.sheetContentHeight
  }
  M.imageWidth = options.width
  M.imageHeight = options.height
end
---
M.sheet = graphics.newImageSheet( "App/"..M.book.."/assets/"..M.properties.filename, system.ResourceDirectory, options )
--
return require("components.kwik.layer_spritesheet").set(M)
