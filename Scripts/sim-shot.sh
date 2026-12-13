#!/bin/bash
# sim-shot.sh <out.png> — capture the Simulator's window, whatever is in front of it.
#
#   ./Scripts/sim-shot.sh /tmp/shot.png
#
# `screencapture -l <CGWindowID>` copies the window's own buffer, which is what makes this safe on
# a machine somebody is using: region capture (`-R`) photographs whatever is on screen at those
# coordinates, and a full-screen browser is how one run's "editor screenshot" turned out to be a
# news site. The window id comes from Scripts/sim-shot.swift, compiled once into .kwik/shots/.
#
# Falls back to a region capture when swiftc is unavailable; that path keeps the frontmost guard
# and needs Screen Recording permission either way.
set -u
cd "$(dirname "$0")/.." || exit 1

OUT="${1:-}"
if [ -z "$OUT" ]; then
  echo "usage: sim-shot.sh <out.png>" >&2
  exit 1
fi

RUN=".kwik/shots"
HELPER="$RUN/winid"
mkdir -p "$RUN" "$(dirname "$OUT")"

# window_id() — the project window's id, never the launcher's.
#
# The Simulator keeps a *launcher* window ("Projects", "New Project", "Open Project", "Recent
# Projects") beside the project window, and it is the larger of the two — picking "biggest Corona
# window" once photographed the launcher instead of the editor. Preference order: a window whose
# title names the editor skin, then any window that is not the launcher, then the largest.
window_id() {
  if [ ! -x "$HELPER" ]; then
    if ! command -v swiftc >/dev/null 2>&1; then
      return 1
    fi
    swiftc -O -o "$HELPER" Scripts/sim-shot.swift >/dev/null 2>&1 || return 1
  fi
  "$HELPER" 2>/dev/null | awk -F '\t' '
    $2 ~ /Editor/ && $2 !~ /Console/ { print $1; found = 1; exit }
    { rows[NR] = $1; titles[NR] = $2 }
    END {
      if (found) exit
      for (i = 1; i <= NR; i++) {
        if (titles[i] !~ /Projects|New Project|Open Project|Recent|Console|Welcome/) { print rows[i]; exit }
      }
      if (NR > 0) print rows[1]
    }'
}

# The window has to exist; `kwik run` and a page transition both take a moment.
id=""
for _ in $(seq 1 20); do
  id=$(window_id) || true
  [ -n "$id" ] && break
  sleep 0.25
done

if [ -n "$id" ]; then
  if screencapture -x -o -l "$id" "$OUT" 2>/dev/null && [ -s "$OUT" ]; then
    exit 0
  fi
fi

# Fallback: the window's frame, with the Simulator raised first.
osascript -e 'tell application "Corona Simulator" to activate' >/dev/null 2>&1
front=0
for _ in $(seq 1 20); do
  if [ "$(osascript -e 'tell application "System Events" to get frontmost of process "Corona Simulator"' 2>/dev/null)" = "true" ]; then
    front=1
    break
  fi
  sleep 0.25
done
if [ "$front" -ne 1 ]; then
  echo "sim-shot: the Simulator never came to the front" >&2
  exit 3
fi
sleep 0.3
bounds=$(osascript -e 'tell application "System Events" to tell process "Corona Simulator" to get {position, size} of window 1' 2>/dev/null)
x=$(echo "$bounds" | cut -d, -f1 | tr -d ' ')
y=$(echo "$bounds" | cut -d, -f2 | tr -d ' ')
w=$(echo "$bounds" | cut -d, -f3 | tr -d ' ')
h=$(echo "$bounds" | cut -d, -f4 | tr -d ' ')
if [ -z "${w:-}" ] || [ -z "${h:-}" ]; then
  echo "sim-shot: no window bounds ($bounds)" >&2
  exit 3
fi
screencapture -x -R"$x,$y,$w,$h" "$OUT" || exit 3
