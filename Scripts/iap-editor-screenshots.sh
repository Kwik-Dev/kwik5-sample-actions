#!/bin/bash
# Editor screenshots for kwik5-document's In-App Purchase tutorial page.
#
#   ./Scripts/iap-editor-screenshots.sh                 # → ../kwik5-document/content/tutorial/img
#   OUT=/tmp/shots ./Scripts/iap-editor-screenshots.sh  # anywhere else
#
# Boots the *editor* on the Page-IAP shop page and drives it with `kwik editor select` over the
# live interaction endpoint (env.props.httpServer), then captures the Simulator window:
#
#   iap-ed-01-purchase-class.png  Interactions expanded: the tool lists Purchase
#   iap-ed-02-action-props.png    the buyPage03 action command selected: purchase.buy, product=page03
#   iap-ed-03-button-props.png    the buyBtn button interaction: product + buyProductHide
#
# The panels are the point, so this uses `screencapture` on the window (`display.captureScreen`
# returns the stage only, cropped and at the editor's scale — see Scripts/readme.md). Needs the
# Simulator plus Screen Recording and Accessibility permission for the terminal. ~40 seconds.
set -u
cd "$(dirname "$0")/.." || exit 1

KWIK="${KWIK:-$HOME/GitHub/kwik5-CLI/kwik}"
OUT="${OUT:-../kwik5-document/content/tutorial/img}"
BOOK="Page-IAP"
PAGE="page02"
MAIN="Solar2D/main.lua"
RUN=".kwik/editor-shots"
LOG="$RUN/editor.log"

mkdir -p "$RUN" "$OUT"
cp "$MAIN" "$RUN/main.lua.bak"

restore() {
  cp "$RUN/main.lua.bak" "$MAIN"
}
trap restore EXIT

# Development mode with the editor on, and the HTTP server the `kwik editor` live commands need.
set_book() { python3 - "$BOOK" "$PAGE" <<'PY'
import sys, pathlib, re
book, page = sys.argv[1], sys.argv[2]
f = pathlib.Path('Solar2D/main.lua'); s = f.read_text()
s = re.sub(r'^env\.book\s*=.*$', f'env.book   = "{book}"', s, count=1, flags=re.M)
s = re.sub(r'^env\.page\s*=.*$', f'env.page = "{page}"', s, count=1, flags=re.M)
s = re.sub(r'^env\.mode\s*=.*$', 'env.mode  = "development"', s, count=1, flags=re.M)
s = s.replace('httpServer = false', 'httpServer = true')
f.write_text(s)
PY
}

# A stale inventory from an earlier run hides the Buy button the shot is about.
reset_inventory() {
  local d
  for d in "$HOME/Library/Application Support/Corona Simulator"/*/Documents/kwik5-store.txt; do
    [ -f "$d" ] && rm -f "$d" && echo "  cleared $d"
  done
  return 0
}

# capture <name> — the Simulator's window, via Scripts/sim-shot.sh (window-buffer capture, so an
# occluding window cannot end up in the image).
capture() {
  local name="$1"
  if Scripts/sim-shot.sh "$OUT/$name.png"; then
    echo "  captured $name.png"
  else
    echo "  ! capture failed for $name" >&2
    return 1
  fi
}

# pick <args…> — one live editor select (`select` is a bash keyword); its JSON says which route actually ran.
pick() {
  "$KWIK" editor select "$@" --book "$BOOK" --page "$PAGE" --json --timeout 15 \
    > "$RUN/last.json" 2>"$RUN/last.err"
  local rc=$?
  if [ $rc -ne 0 ]; then
    echo "  select $* failed:" >&2
    sed -n '1,3p' "$RUN/last.err" >&2
    return $rc
  fi
  python3 - "$RUN/last.json" <<'PY'
import json, sys
raw = open(sys.argv[1]).read().strip()
try:
    doc = json.loads(raw)
except Exception:
    print("  (no json)")
    raise SystemExit(0)
d = doc.get("data") or {}
print("  route=%s table=%s class=%s command=%s action=%s" % (
    d.get("route"), d.get("table"), d.get("class"), d.get("command"), d.get("action")))
PY
}

set_book
reset_inventory
rm -f "$LOG"
"$KWIK" run . --log-file "$LOG" > "$RUN/run.out" 2>&1 &
RUNPID=$!

# The editor is up when its own server answers; the panel then needs a moment to draw.
for _ in $(seq 1 40); do
  sleep 1
  if "$KWIK" editor state --json --timeout 3 > /dev/null 2>&1; then break; fi
done
sleep 3

# Order matters twice over. The action panel is opened by selecting an action's command row
# (the same click a reader makes), and `commandView` refuses to open before that ("no action to
# open"); the layer table is empty until its component selector tab is opened.

echo "1) action: select buyPage03's purchase.buy command → product=page03 in the props row"
pick --table actionCommandTable --action buyPage03 --index 1 || true
capture iap-ed-02-action-props

echo "2) commandView: Interactions expanded, so the tool lists Purchase"
# No --action here: the CLI refuses it for a command class, and the action opened by step 1
# is already the one the view expands.
pick --table commandView --class Interactions --new || true
capture iap-ed-01-purchase-class

echo "3) layer + interaction props: the buyBtn button's product and buyProductHide"
pick --table componentSelector --tab Layer || true
pick --layer buyBtn --table layerTable --class button || true
capture iap-ed-03-button-props

osascript -e 'tell application "Corona Simulator" to quit' 2>/dev/null || kill "$RUNPID" 2>/dev/null
wait "$RUNPID" 2>/dev/null
sleep 1

count=$(ls -1 "$OUT"/iap-ed-*.png 2>/dev/null | wc -l | tr -d ' ')
ls -1 "$OUT"/iap-ed-*.png 2>/dev/null | sed 's#^#  #'
if [ "$count" -ge 3 ]; then
  echo "editor screenshots: PASS ($OUT)"
  exit 0
fi
echo "editor screenshots: FAIL ($count of 3; see $RUN)" >&2
exit 3
