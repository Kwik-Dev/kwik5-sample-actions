# Verification

Four checks. `Scripts/verify.sh` runs the first three and writes
`.kwik/verification/report.md`; `Scripts/verify-nav.sh` runs the fourth (navigation) as its
own Simulator run, because it changes the scene and would invalidate a page's command run;
`Scripts/check_api.py` runs without the Simulator.

## 1. Static — deterministic, no Simulator

Each of the 80 `App/<book>/commands/<page>/<cmd>.lua` must render code (an empty
`execute` body is a no-op) and name only classes the plugin's `actionCommand` proxy
exposes. 74 of them are the catalogue (one per `model.lua` command); the other 6 are the
navigation sample in the `Page` book (`backToPage`, `toggleNav` on `page01`–`page03`).

```
$ python3 Scripts/check_api.py
modules checked: 80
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

Last full run (2026-12-12):

**26/26 pages measured · 80 commands accounted for · 70 ok · 6 error · 4 skipped · 0 API calls missing.**

| book | page | completed | ok | error | skipped |
|---|---|---|---|---|---|
| Animation | animation | yes | 4 | 1 | 0 |
| Audio | audio | yes | 11 | 0 | 0 |
| Image | image | yes | 1 | 0 | 0 |
| Layer | layer | yes | 2 | 0 | 0 |
| Page | page | yes | 4 | 0 | 0 |
| Page | page01 | yes | 2 | 0 | 0 |
| Page | page02 | yes | 2 | 0 | 0 |
| Page | page03 | yes | 2 | 0 | 0 |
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

### The 6 errors — every one is a plugin defect or a book service this project has no PSD for

`Page/page` **showHideNavigation used to be the seventh**; it now passes by execution, not by
a project-side shim. The plugin action layer takes an explicit `mode`, the component exposes
module-level `show`/`hide`, and the panel and the action share one module (see
[Navigation](#4-navigation--one-dedicated-simulator-run) below).

| command | error | cause (file:line) |
|---|---|---|
| `Animation/animation` pause | `attempt to call method 'pause'` | `kwik/commands/kwik/animationAction.lua:3` calls `anim:pause()`, but the object the `linear` class builds answers `play`, `resume`, `playRandom`, `playSequential` and not `pause` — the other four pass |
| `Controls/language` set | `module 'page_reload' not found` | `kwik/commands/kwik/languageAction.lua:11` does `composer.gotoScene("page_reload")`, a bare scene name that does not resolve from `App/<book>` |
| `Controls/variable` editVar | `module 'contoller.…' not found` | a misspelling inside `kwik/commands/kwik/variableAction.lua` |
| `Replacements/countdown` reset | `attempt to index a nil value` | `kwik/commands/kwik/countdownAction.lua:16` builds the module path `"…components…layers,"..target.."_counter"` — a **comma** where a dot belongs |
| `Replacements/particles` play, stop | `attempt to call method 'start'` | `particleAction.lua` calls `obj:start()`, and `kwik/components/kwik/layer_particles.lua` creates the emitter (`display.newEmitter`) and inserts it into the scene group without registering it under any name, so the template's `UI.sceneGroup["<target>"]` can never be the emitter |

All six defects are filed upstream with the reproduction: **Kwik-Dev/kwik5-plugin#44** —
section 2 of that issue (`showHideNavigation`) is fixed and can be closed; the other five
remain. They cannot be fixed from this repository — the project runs the *installed* plugin
release (`Solar2D/lua_modules/kwiksher`), not the plugin source tree; in this checkout it is
a symlink to the `kwik5-plugin` working tree, which is why the navigation fix is exercisable
here before a release.

### The 4 skipped

`Interactions/canvas` brush/erase/redo/undo: `AC.Canvas:*` aborts the Simulator through the C
bridge when the canvas object is absent, and the error escapes `pcall`, so executing them
kills the run. They are reported `SKIPPED` instead.

## 4. Navigation — one dedicated Simulator run

`Scripts/verify-nav.sh` boots the `Page` book on its control page with
`require("selfcheck.navigation").run(scene, "Page", "page")` instrumented into `onInit`, and
prints one `[navcheck]` line per check. It is a separate run from §3 on purpose: `gotoPage`
and `autoPlay` change the scene, which would pull the ground out from under the per-command
execution `runner.lua` performs.

| check | asserts |
|---|---|
| `scenes` | `App/Page/index.lua` is exactly `page`, `page01`, `page02`, `page03`, in that order — a missing `page03` fails |
| `thumbnails` | every scene resolves `App/Page/assets/thumbnails/<scene>.png` — a renamed page is a text label in the strip, not a picture |
| `component` | `custom/components/page_navigation.lua` exists, exposes module-level `show`/`hide`, and the strip built an instance |
| `show` / `hide` | `mode = "show"` / `"hide"` are absolute and the panel's alpha follows (1 / 0) |
| `tap toggle on/off` | a `tap` dispatched on the `navToggle` button layer runs the generated actionCommand and flips the strip, twice |
| `autoPlay` | the app advances to the next scene and keeps advancing — the old timer re-showed one scene forever |
| `tap gotoPage` | a `tap` on `navNext` lands on `page02`; `page03` is then visited explicitly |
| `tap back` | a `tap` on page03's `backBtn` (`gotoPage` PREVIOUS) lands on `page02` |
| `reload` | `AC.Page:reloadPage(false)` completes, including the rebuilt scene (a bare `composer.gotoScene` carries no props) |

Last run (2026-12-12): **12/12 pass**.

```
$ ./Scripts/verify-nav.sh
scenes: 4 [page,page01,page02,page03], want 4 [page,page01,page02,page03] PASS
thumbnails: 4/4 resolved PASS
component: show=function hide=function instance=built PASS
show: visible=true alpha=1 PASS
hide: visible=false alpha=0 PASS
tap toggle on: tapped visible=true alpha=1 PASS
tap toggle off: tapped visible=false alpha=0 PASS
autoPlay: page -> page01 PASS
tap gotoPage: current=page02 PASS
gotoPage page03: current=page03 PASS
tap back: current=page02 PASS
reload: no error PASS
done pass=12 fail=0
RESULT PASS
```

The button checks dispatch a `tap` event **on the layer's own display object**
(`obj:dispatchEvent({name="tap", …, numTaps=1})`), so the button class's listener relays it
to `UI.scene` and the scene runs the generated actionCommand exactly as a finger would —
the check never calls `AC.Page:*` for the tap cases. The layers are
`navToggle`/`navNext`/`navReload`/`navAuto` on `page` and `backBtn` on each target, every one
a `--class button --action onTap=<command>` layer, and the run visits `page03` so the fourth
page and its own trigger are covered.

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
