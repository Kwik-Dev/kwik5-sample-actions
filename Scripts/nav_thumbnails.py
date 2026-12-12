#!/usr/bin/env python3
"""Write a placeholder *navigation* thumbnail per scene: assets/thumbnails/<scene>.png

The runtime navigation strip (custom/components/page_navigation.lua) looks for

    Solar2D/App/<book>/assets/thumbnails/<scene>.png

where `<scene>` is an entry of `Solar2D/App/<book>/index.lua` — not a page folder and
not the book cover. The production producer is the Photoshop exporter's Publish with
`--thumbnails` (kwik exporter publish --thumbnails): it saves each page PSD as a
full-size PNG under exactly that name, and the runtime scales it down by 4
(`thumbnailWidth/4`). Nothing here is on that path.

This script exists so the navigation sample in the `Page` book can be exercised
without opening Photoshop. Each plate is flat colour with the scene name on it, so
"which thumbnail is which" is answerable from the strip alone. Delete the files and
use `kwik exporter publish --thumbnails` when the book has real PSDs.

    python3 Scripts/nav_thumbnails.py            # every scene of the Page book
    python3 Scripts/nav_thumbnails.py page01     # just these
"""

from __future__ import annotations

import os
import sys

from PIL import Image, ImageDraw, ImageFont

BOOK = "Page"
APP_DIR = os.path.join("Solar2D", "App", BOOK)
# The PSD page frame is 1920x1280 in this catalogue (docs/DESIGN-BOOK.md). A 480x320 plate
# is that frame / 4: large enough to read, and the same aspect the strip expects. The strip
# itself draws at `thumbnailWidth/4` x `thumbnailHeight/4` of its config (with the default
# 1920/10, 1280/10 that is only 48x32), so this size is a legible source, not a screen size.
WIDTH, HEIGHT = 480, 320

# One colour per scene, so a strip of four is readable at a glance.
COLORS = {
    "page": (47, 47, 47),
    "page01": (47, 111, 191),
    "page02": (191, 111, 47),
    "page03": (111, 191, 47),
}


def font(size: int):
    try:
        return ImageFont.load_default(size=size)
    except TypeError:  # Pillow < 10.1 has no sized default font
        return ImageFont.load_default()


def write(scene: str) -> str:
    color = COLORS.get(scene, (90, 90, 90))
    img = Image.new("RGB", (WIDTH, HEIGHT), color)
    draw = ImageDraw.Draw(img)
    draw.rectangle([0, 0, WIDTH - 1, HEIGHT - 1], outline=(255, 255, 255), width=2)
    label = font(72)
    draw.text((WIDTH / 2, HEIGHT / 2 - 20), scene, fill=(255, 255, 255), font=label, anchor="mm")
    draw.text((WIDTH / 2, HEIGHT / 2 + 46), "placeholder", fill=(235, 235, 235), font=font(24), anchor="mm")
    out = os.path.join(APP_DIR, "assets", "thumbnails", scene + ".png")
    os.makedirs(os.path.dirname(out), exist_ok=True)
    img.save(out)
    return out


def scenes() -> list[str]:
    index = os.path.join(APP_DIR, "index.lua")
    with open(index, encoding="utf-8") as fh:
        text = fh.read()
    return [name for name in __import__("re").findall(r'"([^"]+)"', text)]


def main(argv: list[str]) -> int:
    wanted = argv[1:] or scenes()
    for scene in wanted:
        print("ok:", write(scene))
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
