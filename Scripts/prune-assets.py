#!/usr/bin/env python3
"""Drop assets no page in a book names.

The catalogue was wired by copying each donor book's whole `assets/` tree
(Scripts/wire-donor-pages.py), which brought hundreds of files these 23 pages never
reference. A file survives only if its name — or its stem, so `@2x`/`@4x` variants
travel with their base image — appears in one of the book's own Lua files (scene,
components, models; `assets/` is not scanned, otherwise model.lua would keep
everything).

    python3 Scripts/prune-assets.py            # dry run: what would go
    python3 Scripts/prune-assets.py --apply    # delete, then run `kwik asset check`

After applying, `kwik asset sync <book> --prune` removes the model.lua entries whose
files are gone; `Scripts/verify.sh` is the check that the pages still load.
"""
import pathlib
import re
import subprocess
import sys

APP = pathlib.Path("Solar2D/App")


def keep_map(book):
    """(path -> keep?) for one book's assets."""
    texts = [f.read_text() for f in book.rglob("*.lua") if "assets" not in f.parts]
    blob = "\n".join(texts)
    out = {}
    for f in (book / "assets").rglob("*"):
        if f.is_file():
            stem = re.sub(r"@\dx$", "", f.stem)
            out[f] = (f.name in blob) or (stem in blob)
    return out


def main():
    apply = "--apply" in sys.argv
    dropped = kept = 0
    freed = 0
    for book in sorted(p for p in APP.iterdir() if p.is_dir()):
        if not (book / "assets").is_dir():
            continue
        for path, keep in keep_map(book).items():
            if keep:
                kept += 1
                continue
            dropped += 1
            freed += path.stat().st_size
            if apply:
                path.unlink()
        if apply:
            subprocess.run(
                ["kwik", "asset", "sync", str(book.name), "--prune"],
                capture_output=True, text=True,
            )
    print(f"{'pruned' if apply else 'would prune'} {dropped} file(s), "
          f"{freed / 1e6:.1f} MB; keep {kept}")
    if not apply:
        print("dry run — pass --apply to delete and sync the models")


if __name__ == "__main__":
    main()
