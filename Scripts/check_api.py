#!/usr/bin/env python3
"""Every generated ActionCommand must call an API the plugin actually has.

For each App/<book>/commands/<page>/<cmd>.lua:
  * it must render something (a module with an empty execute body is a no-op),
  * every AC.<Class>:<method> must name a class the plugin's actionCommand
    proxy exposes and a method that exists in that class' compiled module.

Exit 0 only when both hold.  Compares against lua_modules/kwiksher, so it also
catches a plugin version that renames something.
"""
import pathlib, re, subprocess, sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
AC = ROOT / "Solar2D/lua_modules/kwiksher/kwik/commands/kwik"
APP = ROOT / "Solar2D/App"

# AC proxy name -> module file stem (from the plugin's actionCommand.lua)
CLASSES = {
    "Animation": "animation", "Audio": "audio", "Action": "action", "Button": "button",
    "Canvas": "canvas", "Countdown": "countdown", "Filter": "filter", "Image": "image",
    "Language": "language", "Layer": "layer", "Multiplier": "multiplier", "Page": "page",
    "Particle": "particle", "Physics": "physics", "Purchase": "purchase", "Random": "random",
    "Screenshot": "screenshot", "Sprite": "sprite", "SyncAudioText": "syncAudioText",
    "Timer": "timer", "Var": "variable", "Video": "video",
}
CODE = re.compile(r"^\s+(?:if |while |for |repeat|until|else|elseif|end|print\(|system\.|-- )", re.M)


def methods(stem):
    path = AC / f"{stem}Action.lua"
    if not path.exists():
        return set()
    return set(subprocess.run(["strings", "-a", str(path)], capture_output=True, text=True).stdout.split())


def main():
    known = {name: methods(stem) for name, stem in CLASSES.items()}
    modules = sorted(APP.glob("*/commands/*/*.lua"))
    bad, empty = [], []

    for f in modules:
        text = f.read_text()
        body = text.split("ActionCommand.model")[0]
        calls = re.findall(r"AC\.([A-Za-z]+)[:.](\w+)", body)
        for cls, meth in calls:
            if cls not in known:
                bad.append((f, f"AC.{cls} does not exist in the plugin"))
            elif meth not in known[cls]:
                bad.append((f, f"AC.{cls}:{meth} is not a method of {cls}{'Action'}"))
        if not calls and not CODE.search(body):
            empty.append(f)

    print(f"modules checked: {len(modules)}")
    print(f"calls naming a missing class/method: {len(bad)}")
    for f, why in bad:
        print(f"  {f.relative_to(APP)}: {why}")
    print(f"modules that render no code: {len(empty)}")
    for f in empty:
        print(f"  {f.relative_to(APP)}")
    return 1 if (bad or empty) else 0


if __name__ == "__main__":
    sys.exit(main())
