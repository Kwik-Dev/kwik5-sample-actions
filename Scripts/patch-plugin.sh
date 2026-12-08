#!/bin/bash
# Apply (or check) the fixes this project needs in the installed plugin template.
#
#   Scripts/patch-plugin.sh          apply, unless already applied
#   Scripts/patch-plugin.sh check    exit 0 when already applied, 1 when not
#
# `kwik update` reinstalls the plugin and reverts these; run this afterwards.
# Scripts/plugin-template.patch is a diff against kwik5-plugin's
# resources/template/commands/pageX/actionX.lua: a {{#_untl}} typo, an obj
# assignment outside its section, two doubled quotes, two stray for-loop commas,
# two calls to methods the class does not have, a section name that did not
# match its command, a command whose body was a bare comment, and the
# loop/variable page fixes.
set -u
cd "$(dirname "$0")/.." || exit 1
T=Solar2D/lua_modules/kwiksher/resources/template/commands/pageX/actionX.lua
P=Scripts/plugin-template.patch
[ -f "$T" ] || { echo "missing $T (run: kwik update)"; exit 3; }

if grep -qF '{{#_until}}' "$T"; then
  echo "already patched"
  [ "${1:-apply}" = "check" ] && exit 0
  exit 0
fi

if [ "${1:-apply}" = "check" ]; then echo "not patched"; exit 1; fi
patch --batch --forward -s -p1 "$T" < "$P" && echo "patched $T"
