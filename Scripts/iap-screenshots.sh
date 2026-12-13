#!/bin/bash
# Screenshots for kwik5-document's In-App Purchase tutorial page.
#
#   ./Scripts/iap-screenshots.sh                 # writes into ../kwik5-document/content/tutorial/img
#   OUT=/tmp/shots ./Scripts/iap-screenshots.sh  # or anywhere else
#
# Boots the Page-IAP book on its shop page with selfcheck/iap_shots.lua instrumented into
# page02's onInit. That module drives the app state and prints `[shots] SHOT <name>`; this script
# captures the Simulator window with `screencapture` when it sees each marker, then copies nothing
# else and restores Solar2D/main.lua and the page module.
#
# Why not display.save: it aborts the Simulator in this build (`__NSCFConstantString`, measured
# 2026.3739, even for a plain full-screen save), so the capture is done from outside.
#
# Needs the Simulator and Screen Recording permission for the terminal (window bounds are read
# with System Events, so Accessibility too). ~25 seconds.
set -u
cd "$(dirname "$0")/.." || exit 1

KWIK="${KWIK:-$HOME/GitHub/kwik5-CLI/kwik}"
OUT="${OUT:-../kwik5-document/content/tutorial/img}"
BOOK="Page-IAP"
PAGE="page02"
SCENE="Solar2D/App/$BOOK/$PAGE.lua"
MAIN="Solar2D/main.lua"
RUN=".kwik/shots"
LOG="$RUN/shots.log"

mkdir -p "$RUN" "$OUT"
cp "$MAIN" "$RUN/main.lua.bak"
cp "$SCENE" "$RUN/$PAGE.lua.bak"

restore() {
  cp "$RUN/main.lua.bak" "$MAIN"
  cp "$RUN/$PAGE.lua.bak" "$SCENE"
}
trap restore EXIT

# Production mode, not development: development boots the *editor* with the page on its canvas,
# which is what a screenshot of this sample must not show. Production runs the book on its own
# (`editor = false`), so the capture is the page a reader sees. `httpServer` is left off because
# these runs are short-lived and the port belongs to whatever else is open.
set_book() { python3 - "$BOOK" "$PAGE" <<'PY'
import sys, pathlib, re
book, page = sys.argv[1], sys.argv[2]
f = pathlib.Path('Solar2D/main.lua'); s = f.read_text()
s = re.sub(r'^env\.book\s*=.*$', f'env.book   = "{book}"', s, count=1, flags=re.M)
s = re.sub(r'^env\.page\s*=.*$', f'env.page = "{page}"', s, count=1, flags=re.M)
s = re.sub(r'^env\.mode\s*=.*$', 'env.mode  = "production"', s, count=1, flags=re.M)
s = s.replace('httpServer = true', 'httpServer = false')
f.write_text(s)
PY
}

instrument() { python3 - "$BOOK" "$PAGE" "$SCENE" <<'PY'
import sys, pathlib, re
book, page, path = sys.argv[1], sys.argv[2], sys.argv[3]
f = pathlib.Path(path); s = f.read_text()
hook = ('onInit = function(scene) require("selfcheck.iap_shots").run(scene, "%s", "%s") end'
        % (book, page))
new, n = re.subn(r'onInit\s*=\s*function\(scene\)[^\n]*end', hook, s, count=1)
assert n == 1, "onInit not found in " + path
f.write_text(new)
PY
}

# capture <name> — the Simulator's window, via Scripts/sim-shot.sh.
capture() {
  local name="$1"
  if Scripts/sim-shot.sh "$OUT/$name.png"; then
    echo "  captured $name.png"
  else
    echo "  ! capture failed for $name" >&2
    return 1
  fi
}

set_book
instrument
rm -f "$LOG"
: > "$RUN/run.out"
"$KWIK" run . --log-file "$LOG" > "$RUN/run.out" 2>&1 &
RUNPID=$!

last=""
done_marker=0
deadline=$((SECONDS + 60))
while [ $SECONDS -lt $deadline ]; do
  seg=$(if [ -f "$LOG" ]; then tr -d '\000' < "$LOG"; fi)
  marker=$(printf "%s" "$seg" | grep -o '\[shots\] SHOT [a-z0-9-]*' | tail -1 | awk '{print $3}')
  if [ -n "$marker" ] && [ "$marker" != "$last" ]; then
    last="$marker"
    capture "$marker"
  fi
  case "$seg" in
    *"SHOTS DONE"*) done_marker=1; break ;;
  esac
  sleep 0.4
done

osascript -e 'tell application "Corona Simulator" to quit' 2>/dev/null || kill "$RUNPID" 2>/dev/null
wait "$RUNPID" 2>/dev/null
sleep 1

printf "%s" "$(if [ -f "$LOG" ]; then tr -d '\000' < "$LOG"; fi)" | grep "\[shots\]" | sed 's/.*\[shots\] //'
ls -1 "$OUT"/iap-0*.png 2>/dev/null | sed 's#^#  #'

if [ "$done_marker" -eq 1 ] && ls "$OUT"/iap-0*.png >/dev/null 2>&1; then
  echo "screenshots: PASS ($OUT)"
  exit 0
fi
echo "screenshots: FAIL (see $LOG)" >&2
exit 3
