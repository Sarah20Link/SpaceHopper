#!/usr/bin/env python3
"""Generate only the M4 art + SFX, merge it into assets/manifest.json (by id) and write a contact sheet.

Usage: python3 tools/art/build_m4.py [sheet.png]   (default sheet: tools/art/out/m4_sheet.png)
Leaves every earlier generated file alone; build_all.py also runs these generators.
"""
import json
import os
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import FONT_BOLD, GEN, MANIFEST, ROOT, SKIPPED, Image, ImageDraw, ImageFont, check_palette  # noqa: E402
import m4_sprites  # noqa: E402
import m4_world  # noqa: E402
import sfx  # noqa: E402


def sheet(entries, path):
    g = lambda e: Image.open(os.path.join(ROOT, e["file"])).convert("RGBA")  # noqa: E731
    font = ImageFont.truetype(FONT_BOLD, 16)
    W, S = 1940, 3
    sprites = [e for e in entries if e["file"].endswith(".png") and "/backgrounds/" not in e["file"]]
    x, y, row_h, pos = 10, 10, 0, []
    for e in sprites:
        im = g(e)
        w, h = im.width * S, im.height * S
        cw = max(w, int(font.getlength(e["id"])))
        if x + cw > W - 10:
            x, y, row_h = 10, y + row_h + 30, 0
        pos.append((e, im, x, y))
        x += cw + 24
        row_h = max(row_h, h)
    top_h = y + row_h + 40
    scenes = []
    for p in ("kryo", "verdance"):
        sc = Image.open(os.path.join(GEN, f"backgrounds/{p}_sky.png")).convert("RGBA")
        sc.alpha_composite(Image.open(os.path.join(GEN, f"backgrounds/{p}_far.png")).convert("RGBA"), (0, 270 - 130))
        sc.alpha_composite(Image.open(os.path.join(GEN, f"backgrounds/{p}_near.png")).convert("RGBA"), (0, 270 - 90))
        scenes.append(sc)
    out = Image.new("RGBA", (W, top_h + 560), (16, 27, 69, 255))
    half = top_h // 2
    out.paste(scenes[0].resize((W, W * 270 // 480), Image.NEAREST).crop((0, 0, W, half)), (0, 0))
    out.paste(scenes[1].resize((W, W * 270 // 480), Image.NEAREST).crop((0, 0, W, top_h - half)), (0, half))
    d = ImageDraw.Draw(out)
    for e, im, x, y in pos:
        out.alpha_composite(im.resize((im.width * S, im.height * S), Image.NEAREST), (x, y))
        d.text((x + 1, y + im.height * S + 3), e["id"], font=font, fill=(7, 10, 28))
        d.text((x, y + im.height * S + 2), e["id"], font=font, fill=(255, 251, 234))
    for i, sc in enumerate(scenes):
        out.paste(sc.resize((960, 540), Image.NEAREST), (i * 980, top_h + 10))
    os.makedirs(os.path.dirname(path), exist_ok=True)
    out.convert("RGB").save(path)


def main():
    m4_world.build()
    m4_sprites.build()
    sfx.build_m4()
    for e in MANIFEST:
        if e["file"].endswith(".png"):
            check_palette(os.path.join(ROOT, e["file"]))      # exits on any off-palette pixel
    mpath = os.path.join(ROOT, "assets", "manifest.json")
    with open(mpath) as fh:
        man = json.load(fh)
    new = {e["id"] for e in MANIFEST}
    man["assets"] = [e for e in man["assets"] if e["id"] not in new] + MANIFEST
    with open(mpath, "w") as fh:
        json.dump(man, fh, indent=1)
    path = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), "out", "m4_sheet.png")
    sheet(MANIFEST, path)
    print(f"{len(MANIFEST)} M4 assets merged into manifest; sheet: {path}")
    if SKIPPED:
        print("skipped (custom version exists):", ", ".join(SKIPPED))


if __name__ == "__main__":
    main()
