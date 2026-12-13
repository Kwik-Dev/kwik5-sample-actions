#!/bin/bash
# In-App Purchase check: boots the Page-IAP book on its shop page and asserts the runtime
# behaviour of the page lock, the store glue, buyButton hiding and restore.
#
#   ./Scripts/verify-iap.sh            # run it, print the [iapcheck] lines
#
# What it can and cannot automate: iap_badger in debug mode (always on in the Simulator) asks a
# human which store response to fake, so the purchase and restore are measured through
# `IAP:grant` / `IAP:simulateRestore` — the same inventory writes the real callbacks perform.
# Clicking "Successful" / "Restore products" by hand is the manual step in Scripts/readme.md.
#
# Requires the Simulator, ~30 seconds. Restores Solar2D/main.lua and the page scene afterwards.
set -u
cd "$(dirname "$0")/.." || exit 1

KWIK="${KWIK:-$HOME/GitHub/kwik5-CLI/kwik}"
BOOK="Page-IAP"
PAGE="page02"
OUT=".kwik/iap"
SCENE="Solar2D/App/$BOOK/$PAGE.lua"
MAIN="Solar2D/main.lua"
LOG="$OUT/iap.log"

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
        'require("selfcheck.iap").run(scene, "%s", "%s") end' % (book, page))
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
for _ in $(seq 1 75); do
  sleep 1
  [ -f "$LOG" ] || continue
  if tr -d '\000' < "$LOG" | grep -q "iapcheck\] RESULT"; then break; fi
done
osascript -e 'tell application "Corona Simulator" to quit' 2>/dev/null || kill "$RUNPID" 2>/dev/null
wait "$RUNPID" 2>/dev/null
sleep 2

seg=$(if [ -f "$LOG" ]; then tr -d '\000' < "$LOG"; fi)
echo "$seg" | grep "\[iapcheck\]" | sed 's/.*\[iapcheck\] //'
if echo "$seg" | grep -q "\[iapcheck\] RESULT PASS"; then
  echo "in-app purchase: PASS"
  exit 0
fi
echo "in-app purchase: FAIL (see $LOG)"
exit 3
