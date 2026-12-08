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
`require("selfcheck.runner").runPage(scene, book, page)`) so that page's own commands run
in that page's runtime — real `sceneGroup`, `animations`, `audios`, `timers`, `layers` —
boots it, restores the scene, and records the result. Each page gets up to three launch
attempts: the Simulator sometimes refuses to open a project right after another instance
was killed, and a `booted=NO` row is that, not a page defect.

Last full run (2026-12-08): **23/23 pages booted, 46 ok / 24 error / 70 executed, 0 API
calls missing**.

| book | page | booted | commands ok | commands error |
|---|---|---|---|---|
| Animation | animation | yes | 2 | 3 |
| Audio | audio | yes | 3 | 8 |
| Img | image | yes | 1 | 0 |
| Layer | layer | yes | 2 | 0 |
| Page | page | yes | 2 | 2 |
| Controls | action | yes | 3 | 0 |
| Controls | condition | yes | 6 | 0 |
| Controls | loop | yes | 5 | 0 |
| Controls | externalcode | yes | 1 | 0 |
| Controls | language | yes | 0 | 1 |
| Controls | timer | yes | 1 | 3 (4/0 after the order fix below) |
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

### Fixed while measuring

- `Controls/timer` lists `create` **first** in its scene's `commands`: the actions run in
  that order, and `pause`/`resume`/`cancel` need the timer `create` registers. This page
  went 1/3 → 4/0. `kwik command add` re-sorts the list, so any regeneration must be
  followed by restoring that order.
- `Audio` owns one audio asset: `assets/audios/short/Crickets.wav` plus the component
  `components/audio/audios/short/Crickets.lua` and `audios = { short = { "Crickets" } }`
  in the page model. The page still fails the eight actions that read
  `UI.audios[...]`, because the runtime fills that table from the exporter's page-audio
  module, not from the model alone.

### What the 24 errors mean

They are runtime-object gaps, not rendering defects: the module calls an API that
resolves, with the shape the template defines, and the page does not own the object that
API needs. Three kinds:

1. **Export-generated classes** — `Animation` (animation objects), `Replacements/particles`
   (emitter registry), `Replacements/sprite` (sheet + `rect_0_sprite` object),
   `Replacements/countdown` (counter timer), `Physics` (body built by the `body` class).
   Hand-copying a class file from `kwik5-sample-books` is not enough: the class registers
   its runtime object from `_properties`/`_model` files the Photoshop exporter writes, and
   a copy without them registers nothing (tried for `particles`: the page booted, the two
   actions still saw no emitter).
2. **Book-level services** — `Page` (`reload` needs the `page_reload` module, `showHideNavigation`
   needs the nav bar), `Controls/language` (language files for the book).
3. **Plugin bug** — `Controls/variable` `editVar` raises `module 'contoller.…' not found`
   inside the plugin's `variableAction`, independent of this project.
