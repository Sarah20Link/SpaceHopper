#!/usr/bin/env python3
"""Regenerate all M2 + M4 art + SFX, check the palette, write assets/manifest.json and a preview sheet.

Usage: python3 tools/art/build_all.py
"""
import glob
import json
import os
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import FONT_BOLD, GEN, MANIFEST, ROOT, SKIPPED, Image, ImageDraw, ImageFont, check_palette  # noqa: E402
import icon  # noqa: E402
import m4_sprites  # noqa: E402
import m4_world  # noqa: E402
import sfx  # noqa: E402
import sprites  # noqa: E402
import ui  # noqa: E402
import world  # noqa: E402

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "out")


def preview():
    """All sprite sheets at 3x over the Mars backdrop, plus both backdrops, in one image."""
    g = lambda p: Image.open(os.path.join(GEN, p)).convert("RGBA")  # noqa: E731
    mars = g("backgrounds/mars_sky.png")
    for p, y in (("backgrounds/mars_far.png", 270 - 110 - 20), ("backgrounds/mars_near.png", 270 - 90)):
        layer = g(p)
        mars.alpha_composite(layer, (0, y))
    space = g("backgrounds/space_far.png")
    space.alpha_composite(g("backgrounds/space_nebula.png"))
    W = 1940
    sheets = [e for e in MANIFEST if e["file"].endswith(".png") and "/backgrounds/" not in e["file"]
              and "/icon/" not in e["file"]]
    font = ImageFont.truetype(FONT_BOLD, 16)
    # layout pass
    x, y, row_h, pos = 10, 10, 0, []
    for e in sheets:
        im = g(e["file"][len("assets/generated/"):])
        w, h = im.width * 3, im.height * 3
        if x + max(w, int(font.getlength(e["id"]))) > W - 10:
            x, y, row_h = 10, y + row_h + 30, 0
        pos.append((e, im, x, y))
        x += max(w, int(font.getlength(e["id"]))) + 24
        row_h = max(row_h, h)
    top_h = y + row_h + 40
    H = top_h + 560
    bg = mars.resize((1440, 810), Image.NEAREST)
    sheet = Image.new("RGBA", (W, H))
    for by in range(0, top_h, 810):
        for bx in range(0, W, 1440):
            sheet.paste(bg, (bx, by))
    d = ImageDraw.Draw(sheet)
    for e, im, x, y in pos:
        sheet.alpha_composite(im.resize((im.width * 3, im.height * 3), Image.NEAREST), (x, y))
        d.text((x + 1, y + im.height * 3 + 3), e["id"], font=font, fill=(7, 10, 28))
        d.text((x, y + im.height * 3 + 2), e["id"], font=font, fill=(255, 251, 234))
    sheet.paste((16, 27, 69, 255), (0, top_h, W, H))
    sheet.paste(mars.resize((960, 540), Image.NEAREST), (0, top_h + 10))
    sheet.paste(space.resize((960, 540), Image.NEAREST), (980, top_h + 10))
    os.makedirs(OUT, exist_ok=True)
    sheet.convert("RGB").save(os.path.join(OUT, "preview.png"))


def main():
    for mod in (sprites, world, ui, icon, sfx, m4_world, m4_sprites):
        mod.build()
    sfx.build_m4()
    pngs = sorted(glob.glob(os.path.join(GEN, "**", "*.png"), recursive=True))
    for p in pngs:
        check_palette(p)                     # exits with an error on any off-palette pixel
    with open(os.path.join(ROOT, "assets", "manifest.json"), "w") as fh:
        json.dump({"palette": "concepts/bplus/palette.hex (B+ v3)", "assets": MANIFEST}, fh, indent=1)
    preview()
    print(f"{len(MANIFEST)} assets, {len(pngs)} PNGs palette-clean, manifest + tools/art/out/preview.png written")
    if SKIPPED:
        print("skipped (custom version exists):", ", ".join(SKIPPED))


if __name__ == "__main__":
    main()
