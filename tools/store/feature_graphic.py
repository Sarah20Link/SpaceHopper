"""Google Play store graphics: feature graphic 1024x500 + listing icon 512x512.

  python3 tools/store/feature_graphic.py

Feature graphic: the scout flying past Mars with a spiral galaxy behind, drawn on a 256x125
pixel grid in the B+ palette and upscaled 4x; the name is set in Lato Bold (the in-game title
font) at full size. Everything important sits inside the middle ~70% (Play crops/overlays edges).
Icon: the app icon art from tools/art/icon.py (same ship, stars, Mars arc), full-bleed square, 8x.
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.join(HERE, "..", "art"))
from icon import centred, ship_up, space  # noqa: E402
from common import (I, RGB, T, Image, ImageDraw, ImageFont, bayer, blank,  # noqa: E402
                    ellipse_field, mask_ellipse, np, paste, ship_frame, sphere_shade, to_rgb, up, vnoise)

ROOT = os.path.dirname(os.path.dirname(HERE))
OUT = os.path.join(ROOT, "store", "android")
W, H, K = 256, 125, 4
FONT = os.path.join(ROOT, "assets", "fonts", "Lato-Bold.ttf")


def galaxy(a, cx, cy, R, rng):
    """Two-arm log spiral, tilted to an ellipse, dithered into a cool ramp with a warm core."""
    yy, xx = np.mgrid[0:H, 0:W]
    dx, dy = (xx - cx) / R, (yy - cy) / (R * 0.45)
    ang = -0.35
    rx, ry = dx * np.cos(ang) - dy * np.sin(ang), dx * np.sin(ang) + dy * np.cos(ang)
    r = np.sqrt(rx ** 2 + ry ** 2) + 1e-6
    th = np.arctan2(ry, rx)
    arms = 0.5 + 0.5 * np.cos(2 * (th - 1.7 * np.log(r)))
    n = vnoise(W, H, 10, rng)
    d = np.exp(-r * 2.0) * (0.12 + 1.0 * arms ** 4) * (0.55 + 0.7 * n) + 0.95 * np.exp(-(r / 0.16) ** 2)
    d -= bayer(H, W) * 0.12
    ramp = [(0.10, "indigo"), (0.18, "blue"), (0.30, "cyan"), (0.48, "ice"), (0.70, "white"), (0.95, "pgold")]
    for cut, col in ramp:
        a[d > cut] = I[col]
    # sparse purple dust along the arms (purple only as accent)
    neb = (arms > 0.8) & (r > 0.35) & (r < 0.95) & (n > 0.62) & (d > 0.06) & (d < 0.18)
    a[neb & (bayer(H, W) > 0.4)] = I["purple"]


def stars(a, rng, n=90):
    for _ in range(n):
        x, y = rng.integers(0, W), rng.integers(0, H)
        if a[y, x] in (I["navy"], I["void"]):
            a[y, x] = I[rng.choice(["steel", "steel", "slate", "white", "ice"])]
    for x, y, c in ((30, 20, "white"), (236, 14, "ice"), (196, 50, "pgold"), (58, 104, "cyan"), (150, 112, "white")):
        a[y, x - 1:x + 2] = I[c]
        a[y - 1:y + 2, x] = I[c]
        a[y, x] = I["white"]


def mars(a, cx, cy, r, rng):
    m = mask_ellipse(W, H, (cx - r, cy - r, cx + r, cy + r))
    p = blank(W, H)
    sphere_shade(p, m, cx, cy, r, r, ["dusk", "plum", "maroon", "red", "rorange", "orange"][1:5],
                 L=(-0.55, -0.6, 0.55), cuts=(0.1, 0.4, 0.72))
    n = vnoise(W, H, 9, rng, octaves=2)
    dark = {I["rorange"]: I["red"], I["red"]: I["maroon"], I["maroon"]: I["plum"]}
    src = p.copy()   # one step darker from the original shade (no cascading)
    for k, v in dark.items():
        p[m & (src == k) & (n > 0.6)] = v
    yy, xx = np.mgrid[0:H, 0:W]
    for ox, oy, cr in ((-18, -22, 5), (-30, -6, 3), (-8, -34, 3), (-40, -26, 2)):   # craters on the lit side
        c = ((xx - cx - ox) ** 2 + (yy - cy - oy) ** 2) <= cr * cr
        p[m & c] = I["maroon"]
        p[m & c & ((xx - cx - ox) + (yy - cy - oy) > cr * 0.3)] = I["orange"]
    rim = m & (ellipse_field(H, W, cx, cy, r, r) > 0.965) & (xx < cx) & (yy < cy + r * 0.3)
    p[rim] = I["gold"]
    paste(a, p, 0, 0)


def speed_lines(a):
    for x0, y, ln, c in ((20, 74, 34, "slate"), (6, 81, 46, "steel"), (26, 88, 26, "slate"),
                         (40, 66, 14, "indigo"), (12, 95, 18, "indigo")):
        a[y, x0:x0 + ln] = I[c]
        a[y, x0 + ln - 4:x0 + ln] = I["ice" if c == "steel" else "steel"]


def feature():
    rng = np.random.default_rng(42)
    a = blank(W, H, I["navy"])
    a[bayer(H, W) < (np.mgrid[0:H, 0:W][0] / H) * 0.6] = I["void"]   # darker toward the bottom
    galaxy(a, 140, 72, 110, rng)
    stars(a, rng)
    mars(a, 232, 122, 64, rng)
    speed_lines(a)
    ship = ship_frame(0)
    paste(a, ship, 60, 62)
    img = Image.fromarray(RGB[up(a, K)].astype(np.uint8), "RGB")
    title(img)
    return img


def title(img):
    """Lato Bold like the in-game title: warm white, void outline, hard drop shadow (no glow)."""
    f = ImageFont.truetype(FONT, 112)
    d = ImageDraw.Draw(img)
    xy = (512, 150)
    white, void = (tuple(int(c) for c in RGB[I[k]]) for k in ("white", "void"))
    d.text((xy[0] + 8, xy[1] + 10), "SpaceHopper", font=f, anchor="mm", fill=void, stroke_width=10, stroke_fill=void)
    d.text(xy, "SpaceHopper", font=f, anchor="mm", fill=white, stroke_width=8, stroke_fill=void)
    box = d.textbbox(xy, "SpaceHopper", font=f, anchor="mm", stroke_width=8)
    assert box[0] >= 154 and box[2] <= 870 and box[1] >= 75, box   # inside the safe middle


def main():
    os.makedirs(OUT, exist_ok=True)
    feature().save(os.path.join(OUT, "feature_graphic_1024x500.png"))
    # Play masks the corners itself, so the listing icon is full-bleed: the app icon's art
    # (tools/art/icon.py) on its square space field instead of the disc, 64-px grid at 8x.
    art = space(64, False)
    s = centred(64, ship_up(), 1)
    art[s != T] = s[s != T]
    to_rgb(up(art, 8)).save(os.path.join(OUT, "icon_512.png"))


if __name__ == "__main__":
    main()
