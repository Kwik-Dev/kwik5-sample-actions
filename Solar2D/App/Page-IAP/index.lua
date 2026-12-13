-- Page-IAP: a small book that sells one of its pages.
--
--   page01  free home page
--   page02  the shop: OPEN PAGE 3, BUY PAGE 3, RESTORE
--   page03  the locked page: visible for a moment, then rewound to the shop until bought
--
-- The lock is one field in page03.lua's model (`unlock = {...}`) and the store is the project's
-- own glue in Solar2D/components/store/. The plugin parts are the Purchase action class
-- (Buy Product / Restore Product in the editor) and components/kwik/page_unlock.lua.
local scenes = {
  "page01",
  "page02",
  "page03",
}
return scenes
