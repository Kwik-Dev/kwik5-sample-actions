#!/bin/bash
# Execute every generated ActionCommand once, inside the Simulator.
#
#   Scripts/selfcheck.sh
#
# Points the project at App/selfcheck/run (a harness page), launches the
# Simulator with its own log, lets Solar2D/selfcheck/runner.lua require and
# execute all 74 commands, then restores Solar2D/main.lua unchanged.
set -u
cd "$(dirname "$0")/.." || exit 1

KWIK="${KWIK:-$HOME/GitHub/kwik5-CLI/kwik}"
LOG=.kwik/verification/selfcheck.log
BOOK=$(grep -m1 '^env\.book' Solar2D/main.lua)
PAGE=$(grep -m1 '^env\.page' Solar2D/main.lua)

restore() { python3 - "$BOOK" "$PAGE" <<'PY'
import sys, pathlib, re
book, page = sys.argv[1], sys.argv[2]
f = pathlib.Path('Solar2D/main.lua'); s = f.read_text()
s = re.sub(r'^env\.book\s*=.*$', book, s, count=1, flags=re.M)
s = re.sub(r'^env\.page\s*=.*$', page, s, count=1, flags=re.M)
f.write_text(s)
PY
}
trap restore EXIT

python3 - <<'PY'
import pathlib, re
f = pathlib.Path('Solar2D/main.lua'); s = f.read_text()
s = re.sub(r'^env\.book\s*=.*$', 'env.book   = "selfcheck"', s, count=1, flags=re.M)
s = re.sub(r'^env\.page\s*=.*$', 'env.page = "run"', s, count=1, flags=re.M)
f.write_text(s)
PY

sleep 1
mkdir -p .kwik/verification
PID=$("$KWIK" run . --log-file "$LOG" 2>&1 | sed -n 's/.*simulator started (pid \([0-9]*\)).*/\1/p' | tail -1)
sleep 45
[ -n "${PID:-}" ] && kill "$PID" 2>/dev/null
sleep 1
tr -d '\000' < "$LOG" | grep -a "\[selfcheck\]"
