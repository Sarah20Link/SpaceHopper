"""UI 9-slices, touch circle, 16x16 icons and fonts -> assets/generated/ui, assets/fonts."""
import shutil

from common import *  # noqa: F401,F403

n = 16
WHITE = ["steel", "white", "white", "white"]
GOLD = ["orange", "gold", "gold", "pgold"]
CYAN = ["blue", "cyan", "cyan", "ice"]
STEEL = ["slate", "steel", "steel", "white"]


def P(pts):
    return mask_poly(n, n, pts)


def B(x, y, w, h):
    return box(n, n, x, y, w, h)


def done(a):
    return outline(a)


def i_rp():
    a = icon(n, P([(8, 1), (10, 6), (14, 8), (10, 10), (8, 14), (6, 10), (2, 8), (6, 6)]), GOLD)
    a[7:9, 7:9] = I["white"]
    return done(a)


def i_iron():
    a = icon(n, P([(3, 6), (6, 2), (11, 3), (13, 7), (12, 12), (7, 13), (3, 11)]), ["navy", "slate", "steel", "white"])
    for x, y, c in [(5, 9, "maroon"), (9, 10, "maroon"), (8, 5, "rorange"), (4, 7, "maroon")]:
        a[y, x] = I[c]
    return done(a)


def i_hull():
    return done(icon(n, B(6, 2, 4, 12) | B(2, 6, 12, 4), ["teal", "emerald", "emerald", "green"]))


def i_shield():
    a = icon(n, P([(2, 2), (13, 2), (13, 8), (8, 13), (7, 13), (2, 8)]), CYAN)
    a[4:7, 7:9] = I["ice"]
    return done(a)


def i_jump():
    return done(icon(n, P([(8, 1), (14, 7), (2, 7)]) | B(6, 7, 4, 7), WHITE))


def i_attack():
    return done(icon(n, P([(9, 1), (3, 9), (7, 9), (5, 14), (12, 6), (8, 6), (11, 1)]), GOLD))


def i_dash():
    m = P([(2, 3), (5, 3), (9, 8), (5, 13), (2, 13), (6, 8)])
    return done(icon(n, m | shift(m, -5, 0), CYAN))


def i_ability():
    a = icon(n, P([(8, 1), (12, 6), (13, 10), (11, 14), (5, 14), (3, 10), (4, 6), (6, 8)]),
             ["rorange", "orange", "orange", "gold"])
    a[10:14, 7:9] = I["pgold"]
    a[12:14, 7] = I["white"]
    return done(a)


def i_back():
    return done(icon(n, P([(1, 8), (7, 2), (7, 14)]) | B(7, 6, 7, 5), WHITE))


def i_pause():
    return done(icon(n, B(3, 2, 3, 12) | B(10, 2, 3, 12), WHITE))  # 4px gap: outlines must not merge


def i_settings():
    d = ellipse_field(n, n, 7.5, 7.5, 1, 1)
    m = (d < 5.2) & (d > 2.2)
    for k in range(8):
        ang = k * math.pi / 4
        cx, cy = 7.5 + 5.6 * math.cos(ang), 7.5 + 5.6 * math.sin(ang)
        m |= ellipse_field(n, n, cx, cy, 1.3, 1.3) < 1
    m &= d > 2.2
    return done(icon(n, m, STEEL))


def i_repair():
    m = np.zeros((n, n), bool)
    for k in range(9):                                     # diagonal handle
        m |= B(2 + k, 12 - k, 3, 2)
    m |= ellipse_field(n, n, 11, 4, 3.6, 3.6) < 1
    m &= ~(B(10, 0, 3, 4))                                  # open jaw
    return done(icon(n, m, STEEL))


def i_build():
    a = blank(n, n)
    shade(a, B(7, 6, 2, 9), ["maroon", "rorange", "orange", "orange"], (1, -1))
    shade(a, P([(2, 2), (12, 2), (14, 4), (12, 6), (2, 6)]), STEEL, (1, -1))
    return done(a)


def i_launch():
    a = blank(n, n)
    shade(a, P([(4, 9), (2, 13), (5, 12)]) | P([(11, 9), (13, 13), (10, 12)]), CYAN, (1, -1))
    shade(a, P([(7, 1), (8, 1), (11, 5), (11, 11), (4, 11), (4, 5)]), WHITE, (1, -1))
    a[5:7, 7:9] = I["cyan"]
    a[12:15, 6:10] = I["orange"]
    a[12:14, 7:9] = I["gold"]
    return done(a)


ICONS = {"rp": i_rp, "iron": i_iron, "hull": i_hull, "shield": i_shield, "jump": i_jump,
         "attack": i_attack, "dash": i_dash, "ability": i_ability, "back": i_back, "pause": i_pause,
         "settings": i_settings, "repair": i_repair, "build": i_build, "launch": i_launch}


def button_pressed():
    src = button_frame()
    a = blank(24, 24)
    a[1:23] = src[0:22]                         # sits 1 px lower, drop shadow gone
    a[a == I["pgold"]] = I["gold"]              # no top highlight while pressed
    return a


def touch_circle():
    s = 40
    a = blank(s, s)
    d = ellipse_field(s, s, 19.5, 19.5, 19.5, 19.5)
    a[(d < 1) & (bayer(s, s) < 0.5)] = I["navy"]          # pseudo-translucent fill
    a[(d < 1) & (d >= 0.93)] = I["void"]
    a[(d < 0.93) & (d >= 0.87)] = I["steel"]
    return a


def fonts():
    dst = os.path.join(ROOT, "assets", "fonts")
    os.makedirs(dst, exist_ok=True)
    for name in ("Lato-Bold.ttf", "Lato-Regular.ttf"):
        shutil.copyfile(os.path.join("/usr/share/fonts/truetype/lato", name), os.path.join(dst, name))
        MANIFEST.append({"id": "font_" + name[:-4].lower().replace("-", "_"), "file": "assets/fonts/" + name,
                         "size": None, "frames": None, "fps": None, "pivot": None,
                         "source": "/usr/share/fonts/truetype/lato (system copy)", "license": "OFL"})
    shutil.copyfile("/usr/share/doc/vectorcraft/OFL-lato.txt", os.path.join(dst, "OFL.txt"))


def build():
    save("ui/panel.png", panel_frame(), nine_slice_ltrb=[4, 4, 4, 4])
    save("ui/button.png", button_frame(), nine_slice_ltrb=[6, 6, 6, 6])
    save("ui/button_pressed.png", button_pressed(), nine_slice_ltrb=[6, 6, 6, 6])
    save("ui/touch_circle.png", touch_circle(), pivot=[20, 20])
    for name, fn in ICONS.items():
        save(f"ui/icon_{name}.png", fn(), pivot=[8, 8])
    fonts()
