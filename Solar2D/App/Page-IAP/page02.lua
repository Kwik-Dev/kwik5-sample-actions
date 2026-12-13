local sceneName = ...
--
-- The shop. `buyBtn` carries the two In-App Purchase button properties, so it disappears once
-- the product is in the inventory (kwik4's "hide the Buy button after purchase").
local scene = require('controller.scene').new(sceneName, {
    components = {
      layers = {
        { plate = {} },
        { backBtn = { class = { "button" } } },
        { toLocked = { class = { "button" } } },
        { buyBtn = { class = { "button" } } },
        { restoreBtn = { class = { "button" } } },
      },
      audios = { },
      groups = { },
      timers = { },
      variables = { },
      page = { }
    },
    commands = { "backToPage", "toLocked", "buyPage03", "restorePurchases" },
    onInit = function(scene) print("onInit") end
})
--
return scene
