#!/bin/bash
# Verify the installed plugin template already carries the fixes this project needs.
#
#   Scripts/patch-plugin.sh [check]   exit 0 when every fix is present, 1 when not
#
# History: this script used to *apply* Scripts/plugin-template.patch (16 hunks)
# because the fixes existed only here. They are upstream now — kwik5-plugin
# fix/catalog-matches-template, commits a060826 and c3a7b66 — so applying them
# again is wrong: it would either fail or, worse, apply on top of a file that
# already has some of them.
#
# A verifier, not a patcher: if `kwik update` ever reinstalls an older plugin,
# this says so instead of silently diverging again. That divergence is exactly
# what broke when Solar2D/lua_modules/kwiksher became a symlink to the repo: the
# patched copy vanished and the unpatched template went live.
set -u
cd "$(dirname "$0")/.." || exit 1
T=Solar2D/lua_modules/kwiksher/resources/template/commands/pageX/actionX.lua
[ -f "$T" ] || { echo "missing $T (run: kwik update)"; exit 3; }

fail=0
need() { grep -qF -- "$1" "$T" || { echo "MISSING: $1"; fail=1; }; }
absent() { grep -qF -- "$1" "$T" && { echo "STILL PRESENT: $1"; fail=1; }; return 0; }

# mustache structure
need '{{#_until}}'
need '{{#setBodyType}}'
need '{{#restartTrackVars}}'
# class methods the template used to call wrongly
need 'AC.Audio:resume(obj)'
need 'AC.Filter:cancel(obj)'
need 'AC.Particle:playParticle(obj)'
need 'AC.Particle:stopParticle(obj)'
need 'AC.Language:setLanguage(UI'
need 'AC.Page:reloadPage({{canvas}})'
need 'AC.Physics:gravity({{xg}}, {{yg}})'
need 'AC.Canvas:brushColor(obj, unpack({{color}}))'
need 'AC.Video:play(obj) -- the class has no resume'
need 'system.openURL("{{url}}")'
# one-token defects that must not come back
absent '""]'
absent '}}, in '
absent 'AC.color('

if [ "$fail" -eq 0 ]; then
  echo "plugin template verified: every fix is present upstream"
  exit 0
fi
echo
echo "the installed plugin template is older than the fixes this project needs."
echo "point Solar2D/lua_modules/kwiksher at kwik5-plugin (fix/catalog-matches-template or later)"
echo "or run: kwik update — then re-run this check."
exit 1
