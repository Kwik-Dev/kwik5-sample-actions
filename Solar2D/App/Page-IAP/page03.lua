local sceneName = ...
--
-- The page that is sold.
--
-- `unlock` is kwik4's "In-App Unlock" page property in its kwik5 form: `product` is a key from
-- Solar2D/components/store/model.lua, `redirect` is where a reader who does not own it is sent,
-- and `delay` is how long the page stays on screen first (kwik4 let the page show for a moment
-- and then rewound it). components/kwik/page_unlock.lua enforces it after the page is on screen.
--
-- Once `page03` is in the inventory the page simply shows; nothing else changes.
local scene = require('controller.scene').new(sceneName, {
    components = {
      layers = {
        { plate = {} },
        { backBtn = { class = { "button" } } },
      },
      audios = { },
      groups = { },
      timers = { },
      variables = { },
      page = { }
    },
    commands = { "backToPage" },
    unlock = { product = "page03", redirect = "page02", delay = 0.6 },
    onInit = function(scene) print("onInit") end
})
--
return scene
