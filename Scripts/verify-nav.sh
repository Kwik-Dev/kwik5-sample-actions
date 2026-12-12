#!/bin/bash
# Navigation check: boots the Page book on its control page and asserts the runtime
# behaviour of page.showHideNavigation / gotoPage / autoPlay / reload.
#
#   ./Scripts/verify-nav.sh            # run it, print the [navcheck] lines
#
# It is separate from Scripts/verify.sh on purpose: verify.sh executes every command of a
# page in place, and gotoPage/autoPlay here *change the scene*, which would invalidate the
# rest of that page's run.
#
# Requires the Simulator, ~25 seconds. Restores Solar2D/main.lua and the page scene.
set -u
cd "$(dirname "$0")/.." || exit 1

KWIK="${KWIK:-$HOME/GitHub/kwik5-CLI/kwik}"
BOOK="Page"
PAGE="page"
OUT=".kwik/nav"
SCENE="Solar2D/App/$BOOK/$PAGE.lua"
MAIN="Solar2D/main.lua"
LOG="$OUT/nav.log"

mkdir -p "$OUT"
cp "$MAIN" "$OUT/main.lua.bak"
cp "$SCENE" "$OUT/$PAGE.lua.bak"

restore() {
  cp "$OUT/main.lua.bak" "$MAIN"
  cp "$OUT/$PAGE.lua.bak" "$SCENE"
}
trap restore EXIT

set_book() { python3 - "$BOOK" "$PAGE" <<'PY'
import sys, pathlib, re
book, page = sys.argv[1], sys.argv[2]
f = pathlib.Path('Solar2D/main.lua'); s = f.read_text()
s = re.sub(r'^env\.book\s*=.*$', f'env.book   = "{book}"', s, count=1, flags=re.M)
s = re.sub(r'^env\.page\s*=.*$', f'env.page = "{page}"', s, count=1, flags=re.M)
f.write_text(s)
PY
}

instrument() { python3 - "$BOOK" "$PAGE" "$SCENE" <<'PY'
import sys, pathlib, re
book, page, path = sys.argv[1], sys.argv[2], sys.argv[3]
f = pathlib.Path(path); s = f.read_text()
hook = ('onInit = function(scene) print("onInit") '
        'require("selfcheck.navigation").run(scene, "%s", "%s") end' % (book, page))
new, n = re.subn(r'onInit\s*=\s*function\(scene\)[^\n]*end', hook, s, count=1)
assert n == 1, "onInit not found in " + path
f.write_text(new)
PY
}

set_book
instrument
rm -f "$LOG"
: > "$OUT/run.out"
"$KWIK" run . --log-file "$LOG" > "$OUT/run.out" 2>&1 &
RUNPID=$!

# Wait for the summary line, then quit the Simulator (never SIGKILL: macOS reopens windows
# and stalls the next launch).
for _ in $(seq 1 60); do
  sleep 1
  [ -f "$LOG" ] || continue
  if tr -d '\000' < "$LOG" | grep -q "navcheck\] RESULT"; then break; fi
done
osascript -e 'tell application "Corona Simulator" to quit' 2>/dev/null || kill "$RUNPID" 2>/dev/null
wait "$RUNPID" 2>/dev/null
sleep 2

seg=$(if [ -f "$LOG" ]; then tr -d '\000' < "$LOG"; fi)
echo "$seg" | grep "\[navcheck\]" | sed 's/.*\[navcheck\] //'
if echo "$seg" | grep -q "\[navcheck\] RESULT PASS"; then
  echo "navigation: PASS"
  exit 0
fi
echo "navigation: FAIL (see $LOG)"
exit 3
