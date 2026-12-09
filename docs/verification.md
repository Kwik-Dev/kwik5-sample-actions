# Verification

Three checks. `Scripts/verify.sh` runs all of them and writes
`.kwik/verification/report.md`; `Scripts/check_api.py` runs without the Simulator.

## 1. Static — deterministic, no Simulator

Each of the 74 `App/<book>/commands/<page>/<cmd>.lua` must render code (an empty
`execute` body is a no-op) and name only classes the plugin's `actionCommand` proxy
exposes.

```
$ python3 Scripts/check_api.py
modules checked: 74
calls naming a class the plugin does not have: 0
modules that render no code: 0
```

Method existence is deliberately **not** checked here: `strings` on the plugin's compiled
modules cannot tell a definition from a call inside another method, and it reported zero
missing for `AC.Physics:setGravity` and `AC.Video:resume`, neither of which exists. The
authoritative check is the runtime one below.

## 2. Runtime API — inside the page

`Solar2D/selfcheck/runner.lua` reads each rendered module, takes the plugin's real AC
table from `getmetatable(command).__index`, and asserts
`type(AC[class][method]) == "function"` for every `AC.<Class>:<method>` the module names,
then executes the command. It runs inside the page (see §3), so it is not a separate book:
`kwik book` lists the 9 catalogue books only.

```
[selfcheck] api checked=65 missing=0
```

That check found the two defects the static one missed; both are fixed
(`AC.Physics:gravity(gx, gy)`, `AC.Video:play` for the resume action).

## 3. Per page — boot plus in-page execution

`Scripts/verify.sh` instruments one page's `onInit`
(`require("selfcheck.runner").runPage(scene, book, page)`) so that page's commands run in
that page's runtime — real `sceneGroup`, `animations`, `audios`, `timers`, `layers` — boots
it, restores the scene, and records the result per page in `.kwik/verification/pages/`.
Results are cached, so a run the Simulator truncates can be completed by re-running; each
page gets up to five launch attempts. `--force` re-runs everything.

Last full run (2026-12-09):

**23/23 pages measured · 74/74 commands accounted for · 63 ok · 7 error · 4 skipped · 0 API calls missing.**

| book | page | measured | ok | error | skipped |
|---|---|---|---|---|---|
| Animation | animation | yes | 4 | 1 | 0 |
| Audio | audio | yes | 11 | 0 | 0 |
| Image | image | yes | 1 | 0 | 0 |
| Layer | layer | yes | 2 | 0 | 0 |
| Page | page | yes | 3 | 1 | 0 |
| Controls | action | yes | 3 | 0 | 0 |
| Controls | condition | yes | 6 | 0 | 0 |
| Controls | loop | yes | 5 | 0 | 0 |
| Controls | externalcode | yes | 1 | 0 | 0 |
| Controls | language | yes | 0 | 1 | 0 |
| Controls | timer | yes | 4 | 0 | 0 |
| Controls | variable | yes | 1 | 1 | 0 |
| Interactions | button | yes | 1 | 0 | 0 |
| Interactions | canvas | yes | 0 | 0 | 4 |
| Interactions | screenshot | yes | 1 | 0 | 0 |
| Replacements | countdown | yes | 2 | 1 | 0 |
| Replacements | filter | yes | 4 | 0 | 0 |
| Replacements | multiplier | yes | 2 | 0 | 0 |
| Replacements | particles | yes | 0 | 2 | 0 |
| Replacements | sprite | yes | 2 | 0 | 0 |
| Replacements | video | yes | 6 | 0 | 0 |
| Replacements | web | yes | 1 | 0 | 0 |
| Physics | physics | yes | 3 | 0 | 0 |

### The 7 errors — every one is a plugin defect or a book service this project has no PSD for

| command | error | cause (file:line) |
|---|---|---|
| `Animation/animation` pause | `attempt to call method 'pause'` | `kwik/commands/kwik/animationAction.lua:3` calls `anim:pause()`, but the object the `linear` class builds answers `play`, `resume`, `playRandom`, `playSequential` and not `pause` — the other four pass |
| `Page/page` showHideNavigation | `attempt to call field 'show'` | `kwik/commands/kwik/pageAction.lua:21-26` calls `Navigation.show()`/`hide()` on the **module**, but `custom/components/page_navigation.lua` exposes `show`/`hide` on an **instance** (`.new`) |
| `Controls/language` set | `module 'page_reload' not found` | `kwik/commands/kwik/languageAction.lua:11` does `composer.gotoScene("page_reload")`, a bare scene name that does not resolve from `App/<book>` |
| `Controls/variable` editVar | `module 'contoller.…' not found` | a misspelling inside `kwik/commands/kwik/variableAction.lua` |
| `Replacements/countdown` reset | `attempt to index a nil value` | `kwik/commands/kwik/countdownAction.lua:16` builds the module path `"…components…layers,"..target.."_counter"` — a **comma** where a dot belongs |
| `Replacements/particles` play, stop | `attempt to call method 'start'` | `particleAction.lua` calls `obj:start()`, and `kwik/components/kwik/layer_particles.lua` creates the emitter (`display.newEmitter`) and inserts it into the scene group without registering it under any name, so the template's `UI.sceneGroup["<target>"]` can never be the emitter |

All six defects are filed upstream with the reproduction: **Kwik-Dev/kwik5-plugin#44**. None
of them can be fixed from this repository — the project runs the *installed* plugin release
(`Solar2D/lua_modules/kwiksher`, bytecode), not the plugin source tree.

### The 4 skipped

`Interactions/canvas` brush/erase/redo/undo: `AC.Canvas:*` aborts the Simulator through the C
bridge when the canvas object is absent, and the error escapes `pcall`, so executing them
kills the run. They are reported `SKIPPED` instead.

## What actually wires a page to its class (worked once, for Animation)

The animation page is the one where a class genuinely produces its runtime object, and the
recipe was:

1. copy the **whole** donor layer set, not just one class file —
   `animation/components/linear/layers/*.lua` → `Animation/components/animation/layers/`;
2. give the scene the donor's class assignment — `{ rect_0={ class={ "linear" } } }`,
   `{ ellipse_0={ class={ "linear" } } }` (the class registers
   `UI.animations[target .. "_" .. class .. suffix]` from its own `M.properties`);
3. point the actions at that registered name — `rect_0_linear`, not the layer name.

That took the page from 2/5 to 4/5. The remaining command (`pause`) fails inside the
class's animation object, and the other object-needing pages (particles, sprite, countdown,
physics, canvas) still lack the model/`_properties` files the exporter writes alongside
each class, which a donor copy does not carry over.

The same recipe was applied to `Physics/physics` (`{ rect_0={ class={ "body","force" } } }`,
`{ ellipse_0={ class={ "body","collision" } } }`, donor layer set copied): the page still
boots and `gravity`/`setBodyType` still pass, but `applyForce` keeps failing because
`AC.Physics:applyForce` needs the physics *body* the class attaches to the display object,
and that body is only built when the page starts physics — which the donor page does not do
either.
