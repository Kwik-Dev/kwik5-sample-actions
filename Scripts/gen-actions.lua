-- gen-actions.lua — emit the `kwik` commands that build this catalogue.
--
--   lua Scripts/gen-actions.lua                # defaults: plugin model.lua, sample books
--   lua Scripts/gen-actions.lua --force        # rewrite every command module
--   KWIK_TEMPLATE=<path> lua Scripts/gen-actions.lua ...   # render with another template
--
-- Output is a shell script; run it from the project root:
--   lua Scripts/gen-actions.lua --force > /tmp/build.sh && bash -e /tmp/build.sh
--
-- Books/pages come from M.menu (shorthand book names), commands from
-- M.commands[class]. Values come from the *template*, because that is what the
-- renderer substitutes verbatim:
--   * model.lua's `_target` is `{{target}}` in the template  -> emit both
--   * a bare (unquoted) placeholder must be a number or boolean, never ""
--   * a placeholder the template has but model.lua lacks still needs a value
--   * condition/loop commands are code *fragments*; a module needs the closing
--     half, so they are rendered as a two/three-action list

local positional, FORCE = {}, false
for _, a in ipairs(arg or {}) do
  if a == "--force" then FORCE = true else positional[#positional + 1] = a end
end
local modelPath  = positional[1] or (os.getenv("HOME") .. "/GitHub/kwik5-plugin/resources/template/commands/model.lua")
local sampleRoot = positional[2] or (os.getenv("HOME") .. "/GitHub/kwik5-sample-books/Solar2D/App")

local src = assert(io.open(modelPath, "r")):read("*a")
src = src:gsub("goto%s*=", '["goto"] =')            -- `goto` is a keyword from 5.2
local M = assert((loadstring or load)(src, "@" .. modelPath))()

local KWIK = os.getenv("HOME") .. "/GitHub/kwik5-CLI/kwik"
local TEMPLATE = os.getenv("KWIK_TEMPLATE") or
  "Solar2D/lua_modules/kwiksher/resources/template/commands/pageX/actionX.lua"

local books = {
  { book = "Animation",     category = "Animation" },
  { book = "Audio",      category = "Audio" },
  { book = "Image",      category = "Image" },
  { book = "Layer",      category = "Layer" },
  { book = "Page",       category = "Page" },
  { book = "Controls",      category = "Controls" },
  { book = "Interactions", category = "Interactions" },
  { book = "Replacements", category = "Replacements" },
  { book = "Physics",    category = "Physics" },
}

local donors = {
  animation = "animation/linear",  audio = "asset/audio",      image = "shape/image",
  layer = "layer/lang",            page = "book/landscape",    action = "animation/linear",
  condition = "book/landscape",    loop = "page/timer",        externalcode = "layer/addCode",
  language = "layer/lang",         timer = "page/timer",       variable = "page/variable",
  button = "interaction/button",   canvas = "interaction/canvas", screenshot = "interaction/canvas",
  countdown = "replacement/counter", filter = "animation/filter",
  multiplier = "replacement/multiplier", particles = "replacement/particles",
  sprite = "replacement/sprite",   video = "replacement/video", web = "replacement/web",
  physics = "physics/basic",
}

-- the runtime object a page's commands act on, when the class renames it
local TARGET = {
  animation = "rect_0_linear",   -- the linear class registers UI.animations["<layer>_linear"]
  audio = "Crickets",
  timer = "demo",
  button = "kwkwitch",          -- the donor button tree has no rect_0 layer
}

local LAYERS = {
  ["animation/linear"] = { "bg", "rect_0", "ellipse_0" },
  ["asset/audio"] = { "bg", "rect_0", "ellipse_0" },
  ["shape/image"] = { "bg", "rect_0" },
  ["layer/lang"] = { "bg", "rect_0", "ellipse_0" },
  ["book/landscape"] = { "bg", "star", "hello" },
  ["page/timer"] = { "bg", "rect_0", "ellipse_0" },
  ["page/variable"] = { "bg", "rect_0", "ellipse_0" },
  ["layer/addCode"] = { "bg", "rect_0", "ellipse_0" },
  ["interaction/button"] = { "bg", "rect_0", "ellipse_0" },
  ["interaction/canvas"] = { "bg", "rect_0", "painting" },
  ["replacement/counter"] = { "bg", "rect_0", "ellipse_0" },
  ["replacement/multiplier"] = { "bg", "rect_0", "ellipse_0" },
  ["replacement/particles"] = { "bg", "rect_0", "ellipse_0" },
  ["replacement/sprite"] = { "bg", "rect_0", "ellipse_0" },
  ["replacement/video"] = { "bg", "rect_0", "ellipse_0" },
  ["replacement/web"] = { "bg", "rect_0", "ellipse_0" },
  ["physics/basic"] = { "bg", "rect_0", "ellipse_0" },
  ["animation/filter"] = { "bg", "rect_0", "ellipse_0" },
}

-- A fragment cannot be a module on its own: render the smallest list that closes.
local LIST = {
  condition = {
    __if = { "__if", "_end" }, _elseif = { "__if", "_elseif", "_end" },
    __if_ = { "__if_", "_end" }, _elseif_ = { "__if", "_elseif_", "_end" },
    _else = { "__if", "_else", "_end" }, _end = { "__if", "_end" },
  },
  -- model.lua gives `loop` no `_end` of its own (only `condition` has one), so the
  -- closer is written as `condition._end`: same rendered `end`, valid catalog entry.
  loop = {
    _while = { "_while", "condition._end" }, _for_next = { "_for_next", "condition._end" },
    _for_pairs = { "_for_pairs", "condition._end" }, _repeat = { "_repeat", "_until" },
    _until = { "_repeat", "_until" },
  },
}

-- model.lua leaves these "" but the template needs a usable value
local EXPR = {
  ["condition.__if"] = { A1_ = "1", A3_ = "1", AB_Condition = "", B1_ = "", B2_Operand = "", B3_ = "" },
  -- mustache skips a section whose value is an empty table, so a command with no
  -- params (`_repeat`) renders nothing at all: give it one harmless key
  ["loop._repeat"] = { condition = "true" },
  ["condition._elseif"] = { A1_ = "1", A3_ = "1", AB_Condition = "", B1_ = "", B2_Operand = "", B3_ = "" },
  ["condition.__if_"] = { expression = "true" },
  ["condition._elseif_"] = { expression = "true" },
  ["loop._while"] = { condition = "false" },  -- "true" would spin forever
  ["loop._until"] = { condition = "true" },
  ["loop._for_next"] = { i_exp = "i", v_exp = "v", t_exp = "{}" },
  ["loop._for_pairs"] = { k_exp = "k", v_exp = "v", t_exp = "{}" },
  -- the catalogue declares these as bare NIL (an unspecified value); the template
  -- unpacks the colour as four numbers and passes the size straight through
  ["canvas.brush"] = { color = "{1, 1, 1, 1}", size = 4 },
  ["externalcode.code"] = { line = 'print("external code")' },
}

-- bare placeholders the template takes and model.lua does not name the same way
local BOOLEAN = {
  autoPlay = true, autoStart = true, enable = true, toggle = true, playOnce = true,
  shutter = true, front = true, hide = true, reload = true, canvas = true,
}

------------------------------------------------------------------ template
local templateText = assert(io.open(TEMPLATE, "r")):read("*a")

local function section(text, name)
  if not text then return nil end
  local open, close = "{{#" .. name .. "}}", "{{/" .. name .. "}}"
  local s0 = text:find(open, 1, true)
  if not s0 then return nil end
  local e0 = text:find(close, s0, true)
  if not e0 then return nil end
  return text:sub(s0 + #open, e0 - 1)
end

-- placeholders of one command, split by how the template uses them
local placeholdersCache = {}
local function placeholders(class, cmd)
  local key = class .. "." .. cmd
  if placeholdersCache[key] then return placeholdersCache[key] end
  local block = section(section(templateText, class), cmd)
  local quoted, bare = {}, {}
  if block then
    for i, name in block:gmatch("(){{([%w_]+)}}") do
      if block:sub(i - 1, i - 1) == '"' then quoted[name] = true else bare[name] = true end
    end
  end
  placeholdersCache[key] = { quoted = quoted, bare = bare }
  return placeholdersCache[key]
end

-- build one action's params: model.lua's value where names match, otherwise a
-- value that the template can substitute into compilable Lua
local function buildParams(class, cmd, target)
  local model = (M.commands[class] or {})[cmd] or {}
  local ph = placeholders(class, cmd)
  local p = {}
  for k, v in pairs(model) do p[k] = v end
  for k in pairs(ph.quoted) do if p[k] == nil then p[k] = "" end end
  for k in pairs(ph.bare) do
    if p[k] == nil then p[k] = BOOLEAN[k] and false or 0 end
    if p[k] == "" then p[k] = BOOLEAN[k] and false or 0 end
  end
  -- model.lua spells the target `_target`; the template reads `target`
  if target and model._target ~= nil then
    -- only `target`: emitting `_target` as well makes the renderer leave
    -- {{target}} empty, and the sample books' models use `target` too
    p.target = target
  end
  -- timer.create has to create the timer the page declares in `timers`, and the
  -- other timer actions target that same name
  if class == "timer" and cmd == "create" and TARGET[class] then p.name = TARGET[class] end
  local expr = EXPR[class .. "." .. cmd]
  if expr then for k, v in pairs(expr) do p[k] = v end end
  -- mustache skips a section whose value is an empty table, so a command with no
  -- params renders NO code at all: one harmless key keeps the section truthy
  local n = 0
  for _ in pairs(p) do n = n + 1 end
  if n == 0 then p.always = true end
  return p
end

------------------------------------------------------------------ json
local function jsonValue(v)
  local t = type(v)
  if t == "string" then
    return '"' .. v:gsub('[%c"\\]', function(c)
      local map = { ['"'] = '\\"', ["\\"] = "\\\\", ["\n"] = "\\n", ["\t"] = "\\t", ["\r"] = "\\r" }
      return map[c] or string.format("\\u%04x", c:byte())
    end) .. '"'
  elseif t == "number" or t == "boolean" then
    return tostring(v)
  elseif t == "table" then
    local n = 0
    for _ in pairs(v) do n = n + 1 end
    if n == 0 then return "{}" end
    local isArray = true
    for i = 1, n do if v[i] == nil then isArray = false break end end
    local parts = {}
    if isArray then
      for i = 1, n do parts[#parts + 1] = jsonValue(v[i]) end
      return "[" .. table.concat(parts, ",") .. "]"
    end
    local keys = {}
    for k in pairs(v) do keys[#keys + 1] = k end
    table.sort(keys)
    for _, k in ipairs(keys) do parts[#parts + 1] = jsonValue(k) .. ":" .. jsonValue(v[k]) end
    return "{" .. table.concat(parts, ",") .. "}"
  end
  error("cannot encode " .. t)
end

------------------------------------------------------------------ helpers
local function classesOf(category)
  for _, row in ipairs(M.menu) do
    if row.name == category then
      if row.commandClass then return { row.commandClass } end
      local out = {}
      for _, child in ipairs(row.children or {}) do
        if child.commandClass then out[#out + 1] = child.commandClass end
      end
      return out
    end
  end
  error("category not in M.menu: " .. category)
end

local function sortedKeys(t)
  local out = {}
  for k in pairs(t) do out[#out + 1] = k end
  table.sort(out)
  return out
end

local function quote(s) return "'" .. s:gsub("'", "'\\''") .. "'" end

local function layersFor(donor)
  local book, page = donor:match("^([^/]+)/(.+)$")
  local dir = string.format("%s/%s/components/%s/layers", sampleRoot, book, page)
  local out = {}
  for _, name in ipairs(LAYERS[donor] or {}) do
    local path = string.format("%s/%s.lua", dir, name)
    local f = io.open(path, "r")
    if f then f:close(); out[#out + 1] = path end
  end
  assert(#out > 0, "no layers for donor " .. donor)
  return out
end

------------------------------------------------------------------ emit
local pages, commands = 0, 0
local skipped = {}
for _, spec in ipairs(books) do
  for _, class in ipairs(classesOf(spec.category)) do
    if not M.commands[class] then
      skipped[#skipped + 1] = spec.book .. "/" .. class
    else
      local donor = assert(donors[class], "no donor for page " .. class)
      local paths, names = layersFor(donor), {}
      for _, p in ipairs(paths) do names[#names + 1] = p:match("([^/]+)%.lua$") end
      local target = TARGET[class]
      if not target then
        target = names[1]
        for _, n in ipairs(names) do if n == "rect_0" then target = n end end
      end

      local layerArgs = {}
      for _, p in ipairs(paths) do layerArgs[#layerArgs + 1] = "--layer " .. quote(p) end
      layerArgs = table.concat(layerArgs, " ")
      local pageFile = string.format("Solar2D/App/%s/%s.lua", spec.book, class)

      print(string.format("# %s/%s  <- %s", spec.book, class, donor))
      print(string.format(
        "if [ ! -f %s ]; then if [ ! -d Solar2D/App/%s ]; then %s book new %s %s %s; else %s page add %s %s %s; fi; fi",
        pageFile, spec.book, quote(KWIK), quote(spec.book), quote(class), layerArgs,
        quote(KWIK), quote(spec.book), quote(class), layerArgs))
      pages = pages + 1

      for _, cmd in ipairs(sortedKeys(M.commands[class])) do
        local list = LIST[class] and LIST[class][cmd] or { cmd }
        local actions = {}
        for _, entry in ipairs(list) do
          local innerClass, inner = entry:match("^([%w_]+)%.(.+)$")
          if not innerClass then innerClass, inner = class, entry end
          actions[#actions + 1] = {
            command = innerClass .. "." .. inner,
            params = buildParams(innerClass, inner, target),
          }
        end
        local guard = string.format("Solar2D/App/%s/commands/%s/%s.lua", spec.book, class, cmd)
        local cond = FORCE and "true" or ("[ ! -f " .. guard .. " ]")
        print(string.format("if %s; then %s command add %s --book %s --pages %s %s--actions %s; fi",
          cond, quote(KWIK), quote(cmd), quote(spec.book), quote(class),
          FORCE and "--force " or "", quote(jsonValue(actions))))
        commands = commands + 1
      end
    end
  end
end
io.stderr:write(string.format("# pages=%d commands=%d skipped=%s\n",
  pages, commands, #skipped == 0 and "none" or table.concat(skipped, ",")))
