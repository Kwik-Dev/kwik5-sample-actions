#!/usr/bin/env python3
"""Wire every catalogue page to its donor page in kwik5-sample-books.

For each page this copies the donor's whole component tree (layers with their class
siblings, plus groups/ page/ timers/ audios/ sprites when present), adopts the donor
scene's layer block and class assignments, keeps this project's `commands` list, and
rewrites the donor's book name in every copied file so the runtime paths resolve.

    python3 Scripts/wire-donor-pages.py [--dry-run]

The donors are the pages listed in README.md ("donor page"). Running it twice is safe.
"""
import pathlib
import re
import shutil
import sys

HOME = pathlib.Path.home()
DONORS = HOME / "GitHub/kwik5-sample-books/Solar2D/App"
APP = pathlib.Path("Solar2D/App")

# our page -> (donor scene relative to the sample App, donor book name)
PAGES = {
    ("Animation", "animation"): ("animation/linear", "animation"),
    ("Audio", "audio"): ("asset/audio", "asset"),
    ("Image", "image"): ("shape/image", "shape"),
    ("Layer", "layer"): ("layer/lang", "layer"),
    ("Page", "page"): ("book/landscape", "book"),
    ("Controls", "action"): ("animation/linear", "animation"),
    ("Controls", "condition"): ("book/landscape", "book"),
    ("Controls", "loop"): ("page/timer", "page"),
    ("Controls", "externalcode"): ("layer/addCode", "layer"),
    ("Controls", "language"): ("layer/lang", "layer"),
    ("Controls", "timer"): ("page/timer", "page"),
    ("Controls", "variable"): ("page/variable", "page"),
    ("Interactions", "button"): ("interaction/button", "interaction"),
    ("Interactions", "canvas"): ("interaction/canvas", "interaction"),
    ("Interactions", "screenshot"): ("interaction/canvas", "interaction"),
    ("Replacements", "countdown"): ("replacement/counter", "replacement"),
    ("Replacements", "filter"): ("animation/filter", "animation"),
    ("Replacements", "multiplier"): ("replacement/multiplier", "replacement"),
    ("Replacements", "particles"): ("replacement/particles", "replacement"),
    ("Replacements", "sprite"): ("replacement/sprite", "replacement"),
    ("Replacements", "video"): ("replacement/video", "replacement"),
    ("Replacements", "web"): ("replacement/web", "replacement"),
    ("Physics", "physics"): ("physics/basic", "physics"),
}

SUBDIRS = ("layers", "groups", "page", "timers", "audios", "sprites", "variables")

# A donor layer whose exporter-written properties dereference something this book does
# not have cannot be copied as-is; the page keeps the rest of the tree.
EXCEPTIONS = {
    ("Controls", "condition"): {"drop_layers": ["star", "hello"]},
    ("Interactions", "screenshot"): {"strip_classes": True},
}


def drop_layer(scene, name):
    """Remove `{ name = { ... } }` from the scene's layers block (braces, comments ignored)."""
    import re as _re
    m = _re.search(r"layers\s*=\s*\{", scene)
    if not m:
        return scene
    i = scene.index("{", m.end() - 1)
    depth, j = 0, i
    while j < len(scene):
        j2 = _skip_comment(scene, j)
        if j2 != j:
            j = j2
            continue
        if scene[j] == "{":
            depth += 1
            if depth == 2:  # first level inside layers
                k, d2 = j, 0
                while k < len(scene):
                    k2 = _skip_comment(scene, k)
                    if k2 != k:
                        k = k2
                        continue
                    if scene[k] == "{":
                        d2 += 1
                    elif scene[k] == "}":
                        d2 -= 1
                        if d2 == 0:
                            block = scene[j:k + 1]
                            if _re.match(r"\{\s*%s\s*=" % name, block):
                                tail = k + 1
                                while tail < len(scene) and scene[tail] in " ,\n\t":
                                    if scene[tail] == ",":
                                        tail += 1
                                        break
                                    tail += 1
                                return scene[:j].rstrip() + "\n      " + scene[tail:]
                            break
                    k += 1
        elif scene[j] == "}":
            depth -= 1
            if depth == 0:
                break
        j += 1
    return scene
BOOK_RENAME = {
    "replacement": "Replacements", "interaction": "Interactions",
    "physics": "Physics", "animation": "Animation", "asset": "Audio",
}


def rewrite(text, donor_book, our_book):
    """Point the copied code at this project's book name."""
    new = BOOK_RENAME.get(donor_book, our_book)
    text = re.sub(r'book\s*=\s*"%s"' % donor_book, 'book = "%s"' % new, text)
    text = text.replace('"App.%s.' % donor_book, '"App.%s.' % new)
    text = text.replace("App.%s." % donor_book, "App.%s." % new)
    text = text.replace('App/"..UI.book.."/assets', 'App/"..UI.book.."/assets')
    return text


def _skip_comment(text, j):
    """If a Lua `--` comment starts at j, return the index of its newline."""
    if text.startswith("--", j):
        nl = text.find("\n", j)
        return len(text) if nl < 0 else nl
    return j


def donor_block(donor_scene, key):
    """Return `key = { ... },` from a donor scene, matched by braces, comments ignored."""
    import re as _re
    m = _re.search(r"%s\s*=\s*\{" % key, donor_scene)
    if not m:
        return None
    i = donor_scene.index("{", m.end() - 1)
    depth = 0
    j = i
    while j < len(donor_scene):
        j2 = _skip_comment(donor_scene, j)
        if j2 != j:
            j = j2
            continue
        c = donor_scene[j]
        if c == "{":
            depth += 1
        elif c == "}":
            depth -= 1
            if depth == 0:
                return "%s = %s,\n" % (key, donor_scene[i:j + 1])
        j += 1
    return None


def donor_layers_block(donor_scene):
    """Return the donor's `layers = { ... },` text, matched by braces (the block nests)."""
    m = re.search(r"layers\s*=\s*\{", donor_scene)
    if not m:
        return None
    start = m.start()
    i = donor_scene.index("{", m.end() - 1)
    depth = 0
    j = i
    while j < len(donor_scene):
        j2 = _skip_comment(donor_scene, j)
        if j2 != j:
            j = j2
            continue
        c = donor_scene[j]
        if c == "{":
            depth += 1
        elif c == "}":
            depth -= 1
            if depth == 0:
                end = j + 1
                while end < len(donor_scene) and donor_scene[end] in ", \n\t":
                    if donor_scene[end] == ",":
                        end += 1
                        break
                    end += 1
                return "layers = " + donor_scene[i:j + 1] + ",\n"
        j += 1
    return None


def main():
    dry = "--dry-run" in sys.argv
    for (book, page), (donor, donor_book) in PAGES.items():
        donor_book_dir, donor_page = donor.split("/", 1)
        src = DONORS / donor_book_dir / "components" / donor_page
        if not src.is_dir():
            print(f"skip {book}/{page}: no donor {donor}")
            continue
        scene_path = APP / book / f"{page}.lua"
        if not scene_path.is_file():
            print(f"skip {book}/{page}: no scene")
            continue
        scene = scene_path.read_text()

        # 1. copy the donor's component tree
        copied = 0
        for sub in SUBDIRS:
            d = src / sub
            if not d.is_dir():
                continue
            for f in d.rglob("*.lua"):
                rel = f.relative_to(src)
                dst = APP / book / "components" / page / rel
                if not dry:
                    dst.parent.mkdir(parents=True, exist_ok=True)
                    dst.write_text(rewrite(f.read_text(), donor_book, book))
                copied += 1

        # 2. adopt the donor's layer block (class assignments), keep our commands
        donor_scene_path = DONORS / f"{donor}.lua"
        if not donor_scene_path.is_file():
            print(f"skip {book}/{page}: no donor scene {donor}.lua")
            continue
        donor_scene = donor_scene_path.read_text()
        for key in ("audios", "timers", "variables", "groups", "page"):
            b = donor_block(donor_scene, key)
            if not b:
                continue
            b = rewrite(b, donor_book, book)
            m3 = re.search(r"%s\s*=\s*\{" % key, scene)
            if m3:
                i3 = scene.index("{", m3.end() - 1)
                depth3 = 0
                j3 = i3
                while j3 < len(scene):
                    if scene[j3] == "{":
                        depth3 += 1
                    elif scene[j3] == "}":
                        depth3 -= 1
                        if depth3 == 0:
                            tail = 1 if scene[j3 + 1] == "," else 0
                            scene = scene[:m3.start()] + b + scene[j3 + 1 + tail:]
                            break
                    j3 += 1
        block = donor_layers_block(donor_scene)
        if block:
            block = rewrite(block, donor_book, book)
            m2 = re.search(r"layers\s*=\s*\{", scene)
            if m2:
                i2 = scene.index("{", m2.end() - 1)
                depth2 = 0
                j2 = i2
                while j2 < len(scene):
                    k2 = _skip_comment(scene, j2)
                    if k2 != j2:
                        j2 = k2
                        continue
                    if scene[j2] == "{":
                        depth2 += 1
                    elif scene[j2] == "}":
                        depth2 -= 1
                        if depth2 == 0:
                            scene2 = scene[:m2.start()] + block + scene[j2 + 2:] if scene[j2 + 1] == "," else scene[:m2.start()] + block + scene[j2 + 1:]
                            break
                    j2 += 1
            else:
                scene2 = scene
            if scene2 != scene:
                scene = scene2
        # 3. copy the donor book's assets once (small: pngs and emitter/list files)
        donor_assets = DONORS / donor_book_dir / "assets"
        if donor_assets.is_dir():
            for f in donor_assets.rglob("*"):
                if f.is_file() and f.suffix in {".png", ".lua", ".wav", ".mp3", ".mp4", ".json"}:
                    dst = APP / book / "assets" / f.relative_to(donor_assets)
                    if not dry:
                        dst.parent.mkdir(parents=True, exist_ok=True)
                        shutil.copy(f, dst)
        exc = EXCEPTIONS.get((book, page), {})
        for name in exc.get("drop_layers", []):
            scene = drop_layer(scene, name)
        if exc.get("strip_classes"):
            scene = re.sub(r"class\s*=\s*\{[^}]*\}", "", scene)
        if not dry:
            scene_path.write_text(scene)
        print(f"{book}/{page}: {copied} component file(s) from {donor}")


if __name__ == "__main__":
    main()
