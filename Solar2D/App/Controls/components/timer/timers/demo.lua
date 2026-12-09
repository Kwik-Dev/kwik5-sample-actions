-- demo timer for the page's `create` action: the scene lists it in `timers`,
-- and the runtime requires this component by that name
local props = {
  name     = "demo",
  properties = {
    delay      = 1,   -- seconds
    iterations = 1,
  },
  actions = {
  }
}
return require("components.kwik.page_timer").set(props)
