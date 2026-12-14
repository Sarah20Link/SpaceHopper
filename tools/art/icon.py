"""App icon: the player scout angled up-right over a navy space disc with stars and a Mars arc.

Drawn on a small pixel grid (64 for the square icon, 72 for Android adaptive layers)
and nearest-upscaled by an integer factor. Writes a 48/192 px preview to tools/art/out/.
"""
import os

from common import (GEN, I, T, Image, blank, ellipse_field, mask_ellipse, np, outline,
                    save, save_rgb, shift, ship_frame, sphere_shade, up)

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "out")
ANGLE = 35   # degrees, nose up-right


def ship_up():
    """ship_player frame 1 (short flame), rotated with an 8x nearest pre-scale (RotSprite-lite)."""
    a = np.pad(ship_frame(1), 1, constant_values=T)
    t = a == T
    outer = (a == I["void"]) & (shift(t, 0, 1) | shift(t, 0, -1) | shift(t, 1, 0) | shift(t, -1, 0))
    a[outer] = T                                  # drop the outline, re-draw it after rotating
    k = 8
    im = Image.fromarray(up(a, k)).rotate(ANGLE, Image.NEAREST, expand=True, fillcolor=T)
    r = np.array(im)[k // 2::k, k // 2::k]
    ys, xs = np.where(r != T)
    return outline(np.pad(r[ys.min():ys.max() + 1, xs.min():xs.max() + 1], 1, constant_values=T))


def centred(n, s, dy=0):
    a = blank(n, n)
    h, w = s.shape
    y, x = (n - h) // 2 + dy, (n - w) // 2
    m = s != T
    a[y:y + h, x:x + w][m] = s[m]
    return a


def space(n, disc):
    """Navy field (a disc with an indigo rim if `disc`), a few stars, a lit Mars arc bottom-right."""
    a = blank(n, n, I["navy"])
    c = (n - 1) / 2
    inside = ellipse_field(n, n, c, c, n / 2 - 0.5, n / 2 - 0.5) <= 1 if disc else np.ones((n, n), bool)
    mx, my, mr = n * 0.98, n * 1.06, n * 0.42
    mars = mask_ellipse(n, n, (mx - mr, my - mr, mx + mr, my + mr)) & inside
    sphere_shade(a, mars, mx, my, mr, mr, ["plum", "maroon", "red", "rorange"], L=(0.3, -0.9, 0.3))
    s = n / 64
    for x, y, col in ((12, 14, "white"), (50, 9, "ice"), (8, 40, "steel"), (40, 22, "steel"),
                      (55, 30, "white"), (22, 54, "steel"), (30, 6, "steel")):
        a[int(y * s), int(x * s)] = I[col]
    x, y = int(51 * s), int(39 * s)              # one plus-shaped star
    a[y, x - 1:x + 2] = I["cyan"]
    a[y - 1:y + 2, x] = I["cyan"]
    a[y, x] = I["white"]
    if disc:
        edge = inside & ~(shift(inside, 0, 1) & shift(inside, 0, -1) & shift(inside, 1, 0) & shift(inside, -1, 0))
        a[edge] = I["indigo"]
        a[~inside] = T
    return a


def build():
    ship = ship_up()
    art = space(64, True)
    s = centred(64, ship, 1)
    art[s != T] = s[s != T]
    save_rgb("icon/icon.png", up(np.where(art == T, I["void"], art), 16), use="iOS / project icon")
    save("icon/icon_192.png", up(art, 3), pivot=[96, 96], use="Android main_192x192")
    fg = centred(72, ship)
    save("icon/icon_fg_432.png", up(fg, 6), pivot=[216, 216], use="Android adaptive foreground")
    save("icon/icon_bg_432.png", up(space(72, False), 6), pivot=[216, 216], use="Android adaptive background")
    cut = np.isin(fg, [T] + [I[k] for k in ("void", "rorange", "orange", "gold", "pgold")])
    mono = np.where(cut, T, I["white"]).astype(np.uint8)       # body without outline, stripe as a gap
    save("icon/icon_mono_432.png", up(mono, 6), pivot=[216, 216], use="Android adaptive monochrome")
    preview()


def preview():
    g = lambda p: Image.open(os.path.join(GEN, "icon", p)).convert("RGBA")  # noqa: E731
    adaptive = g("icon_bg_432.png")
    adaptive.alpha_composite(g("icon_fg_432.png"))
    mask = Image.new("L", (432, 432), 0)
    mask.paste(255, (0, 0, 432, 432), Image.fromarray(
        (ellipse_field(432, 432, 215.5, 215.5, 216, 216) <= 1).astype(np.uint8) * 255))
    adaptive.putalpha(mask)
    sheet = Image.new("RGBA", (40 + 3 * 212 + 120, 2 * 232), (120, 124, 132, 255))
    sheet.paste((24, 26, 30, 255), (0, 232, sheet.width, sheet.height))   # light and dark home screen
    for row in range(2):
        x, y = 20, 20 + row * 232
        for im in (g("icon.png"), g("icon_192.png"), adaptive):
            sheet.alpha_composite(im.resize((192, 192), Image.LANCZOS), (x, y))
            x += 212
        for im in (g("icon.png"), adaptive):
            sheet.alpha_composite(im.resize((48, 48), Image.LANCZOS), (x, y))
            y += 68
    os.makedirs(OUT, exist_ok=True)
    sheet.convert("RGB").save(os.path.join(OUT, "icon_preview.png"))
