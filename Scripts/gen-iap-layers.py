#!/usr/bin/env python3
"""Emit the Page-IAP sample's layer + interaction modules.

The kwik editor renders these from resources/template/components/pageX/{layer,interaction}/*,
and the Page book already carries the rendered shape. Reproducing it by hand for six more
labels invites drift, so this script takes the rendered `backBtn` pair as the pattern and
substitutes name / position / label / colour / onTap (plus the two In-App Purchase properties).

Run from the repository root:  python3 Scripts/gen-iap-layers.py
"""
import pathlib

APP = pathlib.Path("Solar2D/App/Page-IAP")
PATTERN_LAYER = APP / "components/page03/layers/backBtn.lua"
PATTERN_BUTTON = APP / "components/page03/layers/backBtn_button.lua"

# page, layer name, design x, design y, label, onTap, buyProductHide, product
BUTTONS = [
    ("page01", "toShop", 960, 1000, "SHOP >", "toShop", False, None),
    ("page02", "toLocked", 480, 1000, "OPEN PAGE 3", "toLocked", False, None),
    ("page02", "buyBtn", 1120, 1000, "BUY PAGE 3", "buyPage03", True, "page03"),
    ("page02", "restoreBtn", 1660, 1000, "RESTORE", "restorePurchases", False, None),
]


# A label has to be wide enough for its own text: the donated `backBtn` is 120 design units
# across, which wrapped "OPEN PAGE 3" and let "BUY PAGE 3" collide with "RESTORE".
WIDTH = 320
FONT_SIZE = 22


def layer_module(template: str, name: str, x: int, y: int, label: str) -> str:
    text = template
    text = text.replace('name     = "backBtn"', f'name     = "{name}"')
    text = text.replace("  x        = 1780,", f"  x        = {x},")
    text = text.replace("  y        = 100,", f"  y        = {y},")
    text = text.replace("  width    =  120,", f"  width    =  {WIDTH},")
    text = text.replace("  fontSize = 20, --", f"  fontSize = {FONT_SIZE}, --")
    text = text.replace('text     = "BACK",', f'text     = "{label}",')
    return text


def button_module(template: str, name: str, on_tap: str, hide: bool, product) -> str:
    text = template
    text = text.replace('name ="backBtn_button"', f'name ="{name}_button"')
    text = text.replace('target = "backBtn"', f'target = "{name}"')
    text = text.replace('onTap = "backToPage"', f'onTap = "{on_tap}"')
    lines = []
    if hide:
        lines.append("    buyProductHide = true,")
    if product:
        lines.append(f'    product = "{product}",')
    # The plugin's template emits these two inside `properties` (that is the table the
    # interaction panel lists, so it is where a reader edits them); an old rendered pattern
    # carries them as two commented lines after `mask`. A button that sells nothing gets no
    # line at all, which is what the section renders.
    mask = '    mask = "",'
    replacement = mask if not lines else mask + "\n" + "\n".join(lines)
    for old_mask in ('    mask = "",', '    mask =", "'):
        pass
    text = text.replace('    mask = "",\n', replacement + "\n", 1)
    # The pattern predates the In-App Purchase properties: it carries them as two commented
    # lines after the table. They are now emitted above, so drop the leftovers.
    text = text.replace("  -- buyProductHide =nil\n  -- product       =nil\n", "")
    return text


def main() -> None:
    layer_pattern = PATTERN_LAYER.read_text()
    button_pattern = PATTERN_BUTTON.read_text()
    for page, name, x, y, label, on_tap, hide, product in BUTTONS:
        folder = APP / "components" / page / "layers"
        folder.mkdir(parents=True, exist_ok=True)
        (folder / f"{name}.lua").write_text(layer_module(layer_pattern, name, x, y, label))
        (folder / f"{name}_button.lua").write_text(
            button_module(button_pattern, name, on_tap, hide, product)
        )
        print(f"{page}/layers/{name}.lua")


if __name__ == "__main__":
    main()
