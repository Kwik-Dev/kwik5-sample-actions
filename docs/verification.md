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

`Scripts/verify.sh` instruments one page's `onInit` (via
`require("selfcheck.runner").runPage(scene, book, page)`) to run that page's own commands in
that page's runtime (real `sceneGroup`, `animations`, `audios`, `timers`, `layers`),
boots it in the Simulator, restores the scene, and records the result. Last complete run
(2026-12-08, 23 pages):

| book | page | booted | commands ok | commands error |
|---|---|---|---|---|
| Animation | animation | yes | 4 | 1 |
| Audio | audio | yes | 3 | 8 |
| Img | image | yes | 1 | 0 |
| Layer | layer | yes | 2 | 0 |
| Page | page | yes | 2 | 2 |
| Controls | action | yes | 3 | 0 |
| Controls | condition | yes | 6 | 0 |
| Controls | loop | yes | 5 | 0 |
| Controls | externalcode | yes | 1 | 0 |
| Controls | language | yes | 0 | 1 |
| Controls | timer | yes | 1 | 3 |
| Controls | variable | yes | 1 | 1 |
| Interactions | button | yes | 1 | 0 |
| Interactions | canvas | yes | 0 | 0 |
| Interactions | screenshot | yes | 1 | 0 |
| Replacements | countdown | yes | 2 | 1 |
| Replacements | filter | yes | 4 | 0 |
| Replacements | multiplier | yes | 2 | 0 |
| Replacements | particles | yes | 0 | 2 |
| Replacements | sprite | yes | 0 | 2 |
| Replacements | video | yes | 6 | 0 |
| Replacements | web | yes | 1 | 0 |
| Physics | physics | yes | 2 | 1 |

**48 ok, 22 error, 70 executed.** All 23 pages booted (`onInit` reached).

## What the 22 errors are

They are runtime-object gaps, not rendering defects — the module calls the right API with
the right shape, and the page does not own the object that API needs:

| command(s) | error | what the page needs |
|---|---|---|
| `Audio/audio` (8) | `attempt to index a nil value` inside `audioAction` | an entry in the page's `audios` table. A name in the model is not enough: the entry must be a component `audios/short/<Name>.lua`, which the Photoshop export writes (`kwik5-sample-books`' `asset` book has them). |
| `Controls/timer` cancel/pause/resume (3) | `timer.pause(): invalid timerId` | the timer `create` makes: `_target` has to name it, and `create` runs first (it does pass: 1 ok). |
| `Replacements/sprite` (2) | `attempt to index a nil value` | a sprite sheet asset plus the `spritesheet` class on the layer. |
| `Replacements/particles` (2) | `start`/`stop` nil | a particle emitter (`.lua` + png) and the `particles` class on the layer. |
| `Page/page` reload, showHideNavigation (2) | `app` nil, `show` nil | the running app's nav bar and `page_reload` module, which only exist in a book with navigation. |
| `Physics/physics` applyForce (1) | `applyForce` nil | the physics `body` class must build the body first (the page has `class={ "body" }` on `rect_0`, but force needs the body object the class creates at runtime). |
| `Replacements/countdown` reset (1) | `attempt to index a nil value` | the counter timer the `counter` class creates. |
| `Controls/language` set (1) | `attempt to index a nil value` | language files for the book. |
| `Controls/variable` editVar (1) | `module 'contoller.…' not found` | a misspelling inside the plugin's `variableAction`, not the generated code. |
| `Animation/animation` pause (1) | `attempt to index a nil value` | the `linear` class is attached to `rect_0`; one of the five animation actions still runs before the class has built the animation table. |

`Interactions/canvas` shows `0 / 0`: its four commands are listed but the page's canvas
class is not attached, so the runner had nothing to execute against.

## Simulator availability

The last complete run above is 2026-12-08 18:33. After it, the Simulator began aborting
(SIGABRT) on project load for **every** project, including `kwik5-sample-books` at the same
commit that had been running all session, while the bare app still starts — so the remaining
runs in this session could not be reproduced. `Scripts/verify.sh` is unchanged and reruns the
same three checks when the Simulator loads a project again.
