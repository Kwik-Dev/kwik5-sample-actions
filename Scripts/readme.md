## urlScheme

syntax: solar2d://open?url=file://<absolute-path-to-main.lua>&skin=<skin-name>

```
solar2d://open?url=file://<PATH_TO_HOME>/Documents/GitHub/kwik5-project-template/Solar2D/main.lua&skin=KwikEditorLandscape
```

### Windows

- solar2d.reg will set the url schema with startSolar2D.bat
- startSolar2D.bat is installed with update_kwik.bat

### Mac

 urlShceme is supported in the original Solar2D Simulator


 ref: https://docs.coronalabs.com/tutorial/events/urlScheme/index.html

---
## Create Book

The create_book scripts are used to create new book projects with the specified structure.

### Windows (create_book.bat)

```bat
create_book.bat [destination] [book_name] [pages]
```

### macOS (create_book.command)

```bash
./create_book.command [destination] [book_name] [pages]
```

### Parameters

1. **destination**: The target directory where your project will be created (required)
2. **book_name**: The name of your book project (required)
3. **pages**: One or more page names separated by spaces (optional, defaults to "page1")

### Examples

Create a book named "MyStory" in the Solar2D directory with default page:

```
create_book.bat Solar2D MyStory
```

Or on macOS:

```
./create_book.command Solar2D MyStory
```

Create a book with multiple pages:

```
create_book.bat Solar2D MyStory "page1 page2 page3"
```

Or on macOS:

```
./create_book.command Solar2D MyStory "page1 page2 page3"
```

### Directory Structure

The script will create the following structure:

```
Solar2D/
└── App/
    └── MyStory/
        ├── assets/
        │   ├── images/
        │   │   └── page1/
        │   └── model.lua
        ├── commands/
        │   └── page1/
        ├── components/
        │   └── page1/
        │       ├── audios/
        │       ├── groups/
        │       ├── layers/
        │       ├── page/
        │       ├── timers/
        │       ├── variables/
        │       ├── joints/
        │       └── index.lua
        ├── models/
        │   └── page1/
        └── index.lua
```

### Notes

- On macOS, make sure the command script has execute permissions:
  ```bash
  chmod +x create_book.command
  ```

---
## Checks (Simulator)

Three scripts boot the Simulator and grep a `[...check]` log. They all restore
`Solar2D/main.lua` and the instrumented page module on exit, and each needs the Corona
Simulator (and `KWIK`, default `~/GitHub/kwik5-CLI/kwik`).

| Script | What it measures |
| --- | --- |
| `verify.sh` | runs every action command of a page in place, against the page's own runtime |
| `verify-nav.sh` | the navigation sample: show/hide, taps, autoPlay, gotoPage, reload |
| `verify-iap.sh` | the In-App Purchase sample: page lock, inventory, hiding Buy button, restore |

```
./Scripts/verify-iap.sh
```

`verify-iap.sh` boots the `Page-IAP` book on its shop page. It cannot click iap_badger's
debug alerts (they ask a human which store response to fake), so the purchase and the
restore are measured through `IAP:grant` / `IAP:simulateRestore` — the same inventory
writes the store's own callbacks perform. To watch the real thing by hand:

1. `kwik run .` with `env.book = "Page-IAP"` and `env.page = "page02"`.
2. Tap **BUY PAGE 3** → *Successful*. The spinner appears, the alert confirms, and
   **BUY PAGE 3** disappears.
3. Tap **OPEN PAGE 3** → `page03` stays.
4. Delete `kwik5-store.txt` from *Files → Show Project Sandbox* (or tap RESTORE after a
   reset) → **OPEN PAGE 3** again rewinds to the shop; **RESTORE** → *Restore products*
   brings the page back.

---
## Screenshots

Two scripts regenerate the images on kwik5-document's "In-App Purchase (page lock)" tutorial page.
Both capture the **Simulator's window** through `Scripts/sim-shot.sh`, and both restore
`Solar2D/main.lua` (plus the instrumented page module) on exit.

| Script | Images | What the app does |
| --- | --- | --- |
| `iap-screenshots.sh` | `iap-01-shop.png`, `iap-02-locked.png`, `iap-03-shop-bought.png` | boots the book in **production** mode and drives it with `Solar2D/selfcheck/iap_shots.lua` |
| `iap-editor-screenshots.sh` | `iap-ed-01-purchase-class.png`, `iap-ed-02-action-props.png`, `iap-ed-03-button-props.png` | boots the **editor** and drives its panels with `kwik editor select` over the live endpoint |

```
./Scripts/iap-screenshots.sh                  # → ../kwik5-document/content/tutorial/img
OUT=/tmp/shots ./Scripts/iap-screenshots.sh   # anywhere else
./Scripts/iap-editor-screenshots.sh
```

### `sim-shot.sh <out.png>`

`screencapture -l <CGWindowID>` on the Simulator's window (the id comes from
`Scripts/sim-shot.swift`, compiled once into `.kwik/shots/`). The window-buffer capture is the point:
region capture (`screencapture -R`) photographs whatever is on the screen at those coordinates, and
one run's "editor screenshot" turned out to be a news site because a full-screen browser was in
front. Falls back to a region capture (with a frontmost guard) when `swiftc` is unavailable. Needs
Screen Recording permission either way.

### Why not `display.save`

`display.save`/`display.captureScreen` inside the app abort the Simulator in this build —
`__NSCFConstantString`, measured on 2026.3739, even for a plain full-screen save. `kwik screenshot`
(`GET /api/screenshot`, the same call) does answer — but with the stage only, 590x370 in one
measurement: cropped, at the editor's scale, and without the panels, so it is not a substitute for a
window capture of the editor either.

### Two things the shots depend on

- **Production mode for the page shots.** Development mode boots the editor with the page on its
  canvas, so a "what the reader sees" shot has to run `env.mode = "production"` (`editor = false`).
- **A stretched lock for the photo only.** `page03`'s `unlock.delay` is set to 4 s so the locked
  page is still on screen when the capture lands; the module prints that, and the shipped value
  stays 0.6.

The editor shots also need `env.props.httpServer = true` (that is what `kwik editor select`
talks to), and they reset `kwik5-store.txt` first — an inventory left from an earlier run hides the
Buy button the picture is about.
