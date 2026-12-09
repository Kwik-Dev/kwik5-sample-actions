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
Results are cached, so a run that the Simulator truncates can be completed by re-running;
each page gets up to five launch attempts. `--force` re-runs everything.

Last full run (2026-12-09):

**23/23 pages measured · 74/74 commands accounted for · 56 ok · 14 error · 4 skipped · 0 API calls missing.**

| book | page | measured | ok | error | skipped |
|---|---|---|---|---|---|
| Animation | animation | yes | 4 | 1 | 0 |
| Audio | audio | yes | 11 | 0 | 0 |
| Image | image | yes | 1 | 0 | 0 |
| Layer | layer | yes | 2 | 0 | 0 |
| Page | page | yes | 2 | 2 | 0 |
| Controls | action | yes | 3 | 0 | 0 |
| Controls | condition | yes | 6 | 0 | 0 |
| Controls | loop | yes | 5 | 0 | 0 |
| Controls | externalcode | yes | 1 | 0 | 0 |
| Controls | language | yes | 0 | 1 | 0 |
| Controls | timer | yes | 1 | 3 | 0 |
| Controls | variable | yes | 1 | 1 | 0 |
| Interactions | button | yes | 1 | 0 | 0 |
| Interactions | canvas | yes | 0 | 0 | 4 |
| Interactions | screenshot | yes | 1 | 0 | 0 |
| Replacements | countdown | yes | 2 | 1 | 0 |
| Replacements | filter | yes | 4 | 0 | 0 |
| Replacements | multiplier | yes | 2 | 0 | 0 |
| Replacements | particles | yes | 0 | 2 | 0 |
| Replacements | sprite | yes | 0 | 2 | 0 |
| Replacements | video | yes | 6 | 0 | 0 |
| Replacements | web | yes | 1 | 0 | 0 |
| Physics | physics | yes | 2 | 1 | 0 |

### The 16 errors, and what each needs

| command(s) | error | needs |
|---|---|---|
| `Animation/animation` pause | `attempt to call method 'pause' (a nil value)` | nothing on the page side: the animation object the `linear` class builds answers `play`, `resume`, `playRandom` and `playSequential` (all four pass) but has no `pause`. |
| `Page/page` reload | `attempt to index global 'app'` | the `page_reload` module the exporter emits for a book with navigation |
| `Page/page` showHideNavigation | `attempt to call field 'show'` | the book's nav bar object |
| `Controls/language` set | `module … not found` in `composer` | language files for the book |
| `Controls/timer` pause, resume, cancel | `timer.pause(): invalid timerId` | `create` runs first and passes, but the plugin's `Timer:create` does not register `UI.timers["demo"]`; the page now ships `components/timer/timers/demo.lua` so the scene can load, which is not enough to make the registry entry |
| `Controls/variable` editVar | `module 'contoller.…' not found` | nothing on the page side: a typo inside the plugin's `variableAction` |
| `Replacements/countdown` reset | `attempt to index a nil value` | the counter timer the `counter` class creates |
| `Replacements/particles` play, stop | `start`/`stop` nil | the emitter the `particles` class registers (copying the class file alone was tried: page loads, emitter still absent) |
| `Replacements/sprite` play, pause | `attempt to index a nil value` | the `rect_0_sprite` sheet object the `spritesheet` class builds |
| `Physics/physics` applyForce | `applyForce` nil | the body the `body` class builds before a force can be applied |

### The 4 skipped

`Interactions/canvas` brush/erase/redo/undo are reported `SKIPPED` rather than executed:
without the canvas object the canvas class builds, `AC.Canvas:*` aborts the Simulator
through the C bridge, so the error escapes `pcall` and takes the page with it. Skipping is
the only way to keep the run honest; the page itself loads and is listed in the report.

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
