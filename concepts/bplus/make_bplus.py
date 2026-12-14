#!/usr/bin/env python3
"""SpaceHopper art-direction concept B+ ("Pixel Survey, vivid").

Reproducible: `python3 concepts/bplus/make_bplus.py` (Python 3, Pillow, numpy).
Everything is drawn procedurally or from character maps in this file (original work).

Rules this generator enforces
  * One 24-colour master palette (PAL). Every pixel of every output is a palette
    colour; check_palette() verifies each file at the end and fails loudly.
  * Pixel art is drawn at native 480x270 and scaled by an integer 4x (nearest).
  * UI text is Lato Bold (OFL) at screen resolution. Its anti-aliasing is snapped
    to palette colours that lie between text and background colour (snap_text).
  * Only gameplay objects (ship, enemies, pickups, hazards) get the 1 px void
    outline; background layers use value and hue instead, so sprites stay readable.
  * Light comes from the upper right (the sun in the Mars sky): rim light on the
    top/right edges, shadows shift toward blue/plum, highlights toward yellow.

Outputs (this folder)
  palette.png / palette.hex        labelled swatches, one hex per line
  ship_sheet.png                   4 frames 48x32, 10 fps, pivot (24,16)
  enemy_sheet.png                  6 frames 32x32, 8 fps, pivot (16,16)
  ship.gif / enemy.gif             4x previews
  tile_mars.png                    32x32 ground fill tile, wraps on both axes
  tile_mars_top.png                32x32 surface tile (extra), wraps horizontally, sits on fill
  button.png                       24x24 9-slice frame, margins 6/6/6/6
  panel.png                        12x12 HUD panel 9-slice, margins 4/4/4/4 (extra)
  pilot_idle/run/jump.png          pilot sheets, 24x32 frames (4 / 6 / 3), pivot (12,31) at the feet
  pilot.gif                        4x preview: idle, run, jump
  mock_mars.png / mock_flight.png  1920x1080 mock screens
  palette_v1.hex / palette_v2.hex  earlier palettes (v1 bright, v2 softer hot colours)
  compare_palette.png              mock_flight in v1 / v2 / v3, one third size
"""
import math
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
FONT_BOLD = "/usr/share/fonts/truetype/lato/Lato-Bold.ttf"
FONT_REG = "/usr/share/fonts/truetype/lato/Lato-Regular.ttf"
W1, H1, S = 480, 270, 4          # native resolution and integer scale
T = 255                           # "transparent" index in index arrays

# ------------------------------------------------------------------ palette
# Ramps run dark -> light. Shadows lean blue/plum, highlights lean yellow.
PAL_V1 = [
    ("void",    "#070a1c", "Void / outline"),
    ("navy",    "#101b45", "Deep space"),
    ("indigo",  "#1f2f80", "Indigo shadow"),
    ("blue",    "#2b62d9", "Blue"),
    ("cyan",    "#1cd0f5", "Electric cyan"),
    ("ice",     "#aaf5ff", "Ice"),
    ("white",   "#fffbea", "Warm white"),
    ("slate",   "#56648f", "Slate"),
    ("steel",   "#9fb1d6", "Steel"),
    ("dusk",    "#2a1446", "Dusk shadow"),
    ("plum",    "#4a1238", "Plum shadow"),
    ("maroon",  "#8c1d2c", "Maroon"),
    ("red",     "#cf331c", "Mars red"),
    ("rorange", "#f45f1a", "Red-orange"),
    ("orange",  "#ff9a2a", "Orange"),
    ("gold",    "#ffcf33", "Hot gold"),
    ("pgold",   "#fff27a", "Pale gold"),
    ("dteal",   "#07424e", "Deep teal"),
    ("teal",    "#0b7d6b", "Teal"),
    ("emerald", "#14b062", "Emerald"),
    ("green",   "#66ee6a", "Bright green"),
    ("purple",  "#5e1c7a", "Nebula purple"),
    ("magenta", "#e8198f", "Hot magenta"),
    ("pink",    "#ff74c8", "Pink"),
]
# v2: the hottest colours lose ~8% saturation and value, mid-brights ~4%,
# darks are untouched. Same hues, so every ramp keeps its role and contrast.
SOFTEN = {"magenta": (0.92, 0.92), "pink": (0.92, 0.92), "cyan": (0.92, 0.92),
          "gold": (0.92, 0.92), "green": (0.92, 0.92), "orange": (0.92, 0.93),
          "rorange": (0.96, 0.96), "emerald": (0.95, 0.96), "ice": (0.94, 0.96),
          "pgold": (0.94, 0.96), "blue": (0.96, 0.97)}


def _soften(key, hexv):
    import colorsys
    if key not in SOFTEN:
        return hexv
    r, g, b = [int(hexv[i:i + 2], 16) / 255 for i in (1, 3, 5)]
    h, s_, v = colorsys.rgb_to_hsv(r, g, b)
    ks, kv = SOFTEN[key]
    r, g, b = colorsys.hsv_to_rgb(h, s_ * ks, v * kv)
    return "#%02x%02x%02x" % tuple(round(c * 255) for c in (r, g, b))


PAL_V2 = [(k, _soften(k, h), name) for k, h, name in PAL_V1]


def _compress(hexv, lift=0.03, k=0.94):
    """v3: about 5% less value contrast. V' = lift + k*V keeps hue and saturation,
    raises the darks slightly and lowers the lights slightly."""
    import colorsys
    r, g, b = [int(hexv[i:i + 2], 16) / 255 for i in (1, 3, 5)]
    h, s_, v = colorsys.rgb_to_hsv(r, g, b)
    r, g, b = colorsys.hsv_to_rgb(h, s_, lift + k * v)
    return "#%02x%02x%02x" % tuple(round(c * 255) for c in (r, g, b))


PAL = [(k, _compress(h), name) for k, h, name in PAL_V2]
I = {k: n for n, (k, _, _) in enumerate(PAL)}
RGB = np.array([[int(h[i:i + 2], 16) for i in (1, 3, 5)] for _, h, _ in PAL], np.int32)
RGB_V1 = np.array([[int(h[i:i + 2], 16) for i in (1, 3, 5)] for _, h, _ in PAL_V1], np.int32)
RGB_V2 = np.array([[int(h[i:i + 2], 16) for i in (1, 3, 5)] for _, h, _ in PAL_V2], np.int32)
RAMPS = [  # rows for palette.png
    ("Space / cyan", ["void", "navy", "indigo", "blue", "cyan", "ice", "white"]),
    ("Metal", ["slate", "steel"]),
    ("Mars", ["dusk", "plum", "maroon", "red", "rorange", "orange", "gold", "pgold"]),
    ("Emerald", ["dteal", "teal", "emerald", "green"]),
    ("Nebula accent", ["purple", "magenta", "pink"]),
]
CH = {  # character-map legend
    ".": None, "k": "void", "n": "navy", "i": "indigo", "b": "blue", "c": "cyan", "I": "ice",
    "w": "white", "l": "slate", "s": "steel", "d": "dusk", "p": "plum", "m": "maroon",
    "r": "red", "R": "rorange", "o": "orange", "g": "gold", "G": "pgold", "D": "dteal",
    "t": "teal", "e": "emerald", "E": "green", "u": "purple", "M": "magenta", "P": "pink",
}
# one step darker / lighter inside the warm ramp (used for shadows and light pools)
DARK = {"red": "maroon", "maroon": "plum", "rorange": "red", "orange": "rorange",
        "gold": "orange", "pgold": "gold", "plum": "dusk", "dusk": "void"}
LIGHT = {"dusk": "plum", "plum": "maroon", "maroon": "red", "red": "rorange",
         "rorange": "orange", "orange": "gold", "gold": "pgold"}

B4 = (np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) + 0.5) / 16


# ------------------------------------------------------------------ helpers
def blank(w, h, fill=T):
    return np.full((h, w), fill, np.uint8)


def bayer(h, w, ox=0, oy=0):
    yy, xx = np.mgrid[0:h, 0:w]
    return B4[(yy + oy) % 4, (xx + ox) % 4]


def chars(rows):
    rows = [r for r in rows.strip("\n").split("\n")]
    a = blank(len(rows[0]), len(rows))
    for y, r in enumerate(rows):
        for x, ch in enumerate(r):
            if CH[ch]:
                a[y, x] = I[CH[ch]]
    return a


def mask_poly(w, h, pts):
    m = Image.new("1", (w, h), 0)
    ImageDraw.Draw(m).polygon(pts, fill=1)
    return np.array(m, bool)


def mask_ellipse(w, h, box):
    m = Image.new("1", (w, h), 0)
    ImageDraw.Draw(m).ellipse(box, fill=1)
    return np.array(m, bool)


def shift(m, dx, dy):
    """r[y, x] = m[y+dy, x+dx]; False outside."""
    H, W = m.shape
    r = np.zeros_like(m)
    y0, y1 = max(0, -dy), min(H, H - dy)
    x0, x1 = max(0, -dx), min(W, W - dx)
    if y0 < y1 and x0 < x1:
        r[y0:y1, x0:x1] = m[y0 + dy:y1 + dy, x0 + dx:x1 + dx]
    return r


def run_len(m, dx, dy, n=64):
    cnt = np.zeros(m.shape, np.int32)
    cur = m.copy()
    for k in range(1, n):
        cur &= shift(m, dx * k, dy * k)
        if not cur.any():
            break
        cnt += cur
    return cnt


def shade(dst, mask, ramp, ldir=(0, -1), cuts=(0.22, 0.55, 0.85)):
    """Fill mask with a 4-step ramp; pixels near the edge facing the light are lightest."""
    a = run_len(mask, *ldir)
    b = run_len(mask, -ldir[0], -ldir[1])
    r = a / (a + b + 1e-9)
    lvl = np.select([r < cuts[0], r < cuts[1], r < cuts[2]], [3, 2, 1], 0)
    idx = np.array([I[k] for k in ramp], np.uint8)
    dst[mask] = idx[lvl[mask]]


def rim(dst, region, silhouette, col, xfrac=0.3):
    """Rim light: region pixels whose upper or right neighbour is outside the silhouette."""
    edge = region & (~shift(silhouette, 0, -1) | ~shift(silhouette, 1, 0))
    xs = np.where(region.any(0))[0]
    if len(xs):
        cut = xs[0] + int((xs[-1] - xs[0]) * xfrac)
        edge[:, :cut] = False
    dst[edge] = I[col]


def outline(a, col="void"):
    o = a != T
    n = shift(o, 0, 1) | shift(o, 0, -1) | shift(o, 1, 0) | shift(o, -1, 0)
    r = a.copy()
    r[n & ~o] = I[col]
    return r


def paste(dst, src, x, y):
    h, w = src.shape
    H, W = dst.shape
    x0, y0, x1, y1 = max(x, 0), max(y, 0), min(x + w, W), min(y + h, H)
    if x0 >= x1 or y0 >= y1:
        return
    s = src[y0 - y:y1 - y, x0 - x:x1 - x]
    d = dst[y0:y1, x0:x1]
    m = s != T
    d[m] = s[m]


def remap(a, table, mask):
    out = a.copy()
    for k, v in table.items():
        out[mask & (a == I[k])] = I[v]
    return out


def ellipse_field(h, w, cx, cy, rx, ry):
    yy, xx = np.mgrid[0:h, 0:w]
    return np.sqrt(((xx - cx) / rx) ** 2 + ((yy - cy) / ry) ** 2)


def vnoise(w, h, scale, rng, octaves=3):
    out = np.zeros((h, w), np.float32)
    amp, tot = 1.0, 0.0
    for _ in range(octaves):
        gw, gh = int(w / scale) + 3, int(h / scale) + 3
        g = Image.fromarray(rng.random((gh, gw)).astype(np.float32), "F")
        g = g.resize((int(gw * scale), int(gh * scale)), Image.BICUBIC)
        out += amp * np.array(g)[:h, :w]
        tot += amp
        amp *= 0.5
        scale = max(scale / 2, 1.0)
    return np.clip(out / tot, 0, 1)


def pnoise(N, cells, rng):
    """Periodic value noise: wraps exactly on an N x N tile."""
    g = rng.random((cells, cells)).astype(np.float32)
    g = Image.fromarray(np.tile(g, (3, 3)), "F").resize((3 * N, 3 * N), Image.BICUBIC)
    return np.array(g)[N:2 * N, N:2 * N]


def sphere_shade(dst, mask, cx, cy, rx, ry, ramp, L=(0.6, -0.65, 0.45), cuts=(0.15, 0.45, 0.75)):
    yy, xx = np.mgrid[0:mask.shape[0], 0:mask.shape[1]]
    nx, ny = (xx + 0.5 - cx) / rx, (yy + 0.5 - cy) / ry
    nz = np.sqrt(np.clip(1 - nx ** 2 - ny ** 2, 0, 1))
    Lv = np.array(L) / np.linalg.norm(L)
    d = nx * Lv[0] + ny * Lv[1] + nz * Lv[2]
    lvl = np.digitize(d, cuts)
    idx = np.array([I[k] for k in ramp], np.uint8)
    dst[mask] = idx[lvl[mask]]


def to_rgb(a, bg="navy"):
    a = np.where(a == T, I[bg], a)
    return Image.fromarray(RGB[a].astype(np.uint8), "RGB")


def to_rgba(a):
    rgba = np.zeros(a.shape + (4,), np.uint8)
    m = a != T
    rgba[m, :3] = RGB[a[m]]
    rgba[m, 3] = 255
    return Image.fromarray(rgba, "RGBA")


def up(a, s=S):
    return np.repeat(np.repeat(a, s, 0), s, 1)


def nine_slice(src, w, h, m):
    """m = (left, top, right, bottom); returns a w x h index array at 1x."""
    l, t, r, b = m
    sh, sw = src.shape
    out = blank(w, h)
    cols = [(0, l, 0, l), (l, sw - r, l, w - r), (sw - r, sw, w - r, w)]
    rows = [(0, t, 0, t), (t, sh - b, t, h - b), (sh - b, sh, h - b, h)]
    for sy0, sy1, dy0, dy1 in rows:
        for sx0, sx1, dx0, dx1 in cols:
            piece = src[sy0:sy1, sx0:sx1]
            ys = np.arange(dy1 - dy0) % piece.shape[0]
            xs = np.arange(dx1 - dx0) % piece.shape[1]
            out[dy0:dy1, dx0:dx1] = piece[np.ix_(ys, xs)]
    return out


# ------------------------------------------------------------------ crisp text
_cand_cache = {}


def _candidates(b, f):
    key = (b, f)
    if key not in _cand_cache:
        pb, pf = RGB[b].astype(float), RGB[f].astype(float)
        d = pf - pb
        L2 = float(d @ d) or 1.0
        c = [b, f]
        for n in range(len(PAL)):
            if n in (b, f):
                continue
            v = RGB[n] - pb
            t = float(v @ d) / L2
            perp = np.linalg.norm(v - t * d)
            if 0.18 < t < 0.82 and perp < 0.22 * np.sqrt(L2):
                c.append(n)
        _cand_cache[key] = np.array(c)
    return _cand_cache[key]


def snap_text(screen, xy, text, size, col, font=FONT_BOLD, anchor="la"):
    """Draw anti-aliased text, then snap every blended pixel to the nearest palette
    colour on the line between background and text colour (palette-only AA)."""
    f = ImageFont.truetype(font, size)
    H, W = screen.shape
    m = Image.new("L", (W, H), 0)
    ImageDraw.Draw(m).text(xy, text, font=f, fill=255, anchor=anchor)
    cov = np.array(m).astype(float) / 255.0
    fi = I[col]
    hit = cov > 0.02
    for b in np.unique(screen[hit]):
        sel = hit & (screen == b)
        a = cov[sel][:, None]
        blend = RGB[b] * (1 - a) + RGB[fi] * a
        cand = _candidates(int(b), fi)
        dist = ((blend[:, None, :] - RGB[cand][None, :, :]) ** 2).sum(-1)
        screen[sel] = cand[dist.argmin(1)]
    return ImageDraw.Draw(m).textbbox(xy, text, font=f, anchor=anchor)


# ------------------------------------------------------------------ ship 48x32
SHIP_W, SHIP_H = 48, 32


def ship_frame(f, parked=False):
    w, h = SHIP_W, SHIP_H
    hull = mask_poly(w, h, [(14, 11), (28, 10), (36, 10), (42, 12), (46, 15), (46, 16),
                            (43, 19), (35, 21), (14, 21)])
    canopy = mask_poly(w, h, [(31, 12), (33, 8), (38, 7), (41, 9), (44, 13)])
    fin = mask_poly(w, h, [(14, 11), (16, 3), (20, 3), (27, 10)])
    wing = mask_poly(w, h, [(17, 20), (36, 20), (26, 26), (19, 28), (16, 27)])
    engine = mask_poly(w, h, [(9, 12), (15, 12), (15, 21), (9, 21)])
    stripe = mask_poly(w, h, [(15, 16), (39, 15), (43, 16), (40, 17), (15, 17)]) & hull
    sil = hull | canopy | fin | wing | engine

    a = blank(w, h)
    shade(a, hull, ["slate", "steel", "white", "white"], (0, -1), (0.12, 0.45, 0.8))
    shade(a, fin, ["indigo", "blue", "blue", "cyan"], (1, -1))
    shade(a, wing, ["navy", "indigo", "blue", "cyan"], (0, -1), (0.2, 0.5, 0.8))
    shade(a, engine, ["void", "navy", "slate", "steel"], (0, -1))
    a[stripe] = I["rorange"]
    a[stripe & ~shift(stripe, 0, -1)] = I["orange"]
    shade(a, canopy & ~hull | canopy, ["indigo", "blue", "cyan", "ice"], (1, -1))
    rim(a, hull & ~canopy, sil, "pgold", 0.35)
    rim(a, fin, sil, "cyan", 0.0)
    rim(a, canopy, sil, "ice", 0.4)
    # panel lines and details
    a[19, 15:34] = I["slate"]                    # belly seam
    for x in (20, 22, 24):
        a[13:15, x] = I["slate"]                 # vent slats
    a[9, 39] = I["white"]                        # canopy glint
    a[10, 40] = I["ice"]
    a[13:21, 9] = I["void"]                      # nozzle lip
    a = outline(a)

    # emissive engine pixels (no outline)
    a[14:19, 10] = I["gold"]
    a[15:18, 10] = I["pgold"]
    if parked:                                   # engine off: cooled nozzle, no flame
        a[14:19, 10] = I["maroon"]
        a[15:18, 10] = I["rorange"]
        a[4, 17] = I["pgold"] if f in (0, 1) else I["maroon"]
        a[26, 19] = I["cyan"]
        return a
    L = [8, 6, 9, 7][f]
    fx = blank(w, h)
    for layer, (k, half, tip) in enumerate([("rorange", 3, 0), ("orange", 2, 1),
                                            ("gold", 2, 3), ("white", 1, 5)]):
        ln = L - tip
        if ln <= 0:
            continue
        pts = [(8, 16.5 - half), (8, 16.5 + half), (8 - ln, 16.5)]
        m = mask_poly(w, h, pts)
        fx[m] = I[k]
    flick = [[(1, 15), (3, 18)], [(2, 14)], [(0, 17), (1, 16), (4, 13)], [(2, 19), (3, 15)]][f]
    for x, y in flick:
        if fx[y, x] == T and 8 - x <= L + 1:
            fx[y, x] = I["gold"]
    paste(a, fx, 0, 0)
    # nav light on the fin blinks, wing-tip light steady
    a[4, 17] = I["pgold"] if f in (0, 1) else I["maroon"]
    a[26, 19] = I["cyan"]
    return a


# ------------------------------------------------------------------ enemy 32x32
EN_W, EN_H = 32, 32
EN_BOB = [0, -1, -2, -2, -1, 0]
EN_WING = [2, 1, 0, 2, 1, 0]       # 0 up, 1 mid, 2 down
EN_BLINK = 3


def enemy_frame(f):
    w, h = EN_W, EN_H
    dy = EN_BOB[f]
    a = blank(w, h)
    wings = [[(20, 9), (26, 1), (30, 3), (25, 10)],
             [(20, 10), (29, 6), (31, 9), (24, 12)],
             [(20, 11), (29, 13), (28, 16), (23, 13)]]
    wing = mask_poly(w, h, [(x, y + dy) for x, y in wings[EN_WING[f]]])
    shell = mask_ellipse(w, h, (5, 7 + dy, 27, 23 + dy))
    belly = shell & mask_ellipse(w, h, (4, 15 + dy, 28, 31 + dy))
    top = shell & ~belly
    ant = np.zeros((h, w), bool)
    for x0, x1 in ((13, 11), (18, 20)):
        for k in range(4):
            xx = round(x0 + (x1 - x0) * k / 3)
            ant[7 + dy - k, xx] = True
    sil = shell | wing | ant

    a[wing] = I["ice"]
    a[wing & ~shift(wing, 0, 1)] = I["cyan"]
    a[wing & ~shift(wing, -1, 0)] = I["cyan"]
    cy = 15 + dy
    sphere_shade(a, top, 16, cy, 11, 8.5, ["dteal", "teal", "emerald", "green"])
    sphere_shade(a, belly, 16, cy, 11, 8.5, ["navy", "dteal", "dteal", "teal"])
    rim(a, top, sil, "pgold", 0.45)
    a[ant] = I["teal"]
    # shell seam and spots
    seam = belly & ~shift(belly, 0, -1)
    a[seam] = I["dteal"]
    for x, y in [(18, 9), (21, 11), (23, 9), (15, 10)]:
        if top[y + dy, x]:
            a[y + dy, x] = I["green"] if a[y + dy, x] != I["green"] else I["pgold"]
    for x in (12, 17, 22):                                 # belly plates
        if belly[19 + dy, x]:
            a[18 + dy:21 + dy, x] = I["navy"]
    eye = mask_ellipse(w, h, (6, 11 + dy, 13, 18 + dy))
    a = outline(a)
    a[eye] = I["void"]
    inner = mask_ellipse(w, h, (7, 12 + dy, 12, 17 + dy))
    if f == EN_BLINK:
        a[inner] = I["teal"]
        a[14 + dy, 7:13] = I["void"]
        a[15 + dy, 8:12] = I["void"]
    else:
        a[inner] = I["white"]
        a[13 + dy:16 + dy, 7:10] = I["magenta"]
        a[13 + dy, 7] = I["pink"]
        a[14 + dy:16 + dy, 7] = I["void"]
        a[13 + dy, 11] = I["ice"]
    # antenna bulbs (emissive gold)
    for x in (10, 20):
        a[3 + dy:5 + dy, x:x + 2] = I["gold"]
        a[3 + dy, x] = I["pgold"]
    # legs: thin void lines, tips sway
    sway = [0, 0, 1, 1, 0, -1][f]
    for x in (11, 16, 21):
        for k in range(4):
            yy = 23 + dy + k
            xx = x + (sway if k >= 2 else 0)
            if yy < h:
                a[yy, xx] = I["void"]
    return a


# ------------------------------------------------------------------ pilot 24x32
PILOT_W, PILOT_H = 24, 32
SUIT = ["slate", "steel", "white", "white"]
SUIT_BACK = ["indigo", "slate", "steel", "steel"]
BOOT = ["navy", "indigo", "blue", "blue"]
BOOT_BACK = ["void", "navy", "indigo", "indigo"]


def _ik(a, b, L, bend):
    """Two-segment limb a->joint->b of total length L; joint bulges toward `bend`."""
    (ax, ay), (bx, by) = a, b
    dx, dy = bx - ax, by - ay
    d = math.hypot(dx, dy) or 1.0
    if d > L:
        bx, by, d = ax + dx * L / d, ay + dy * L / d, L
    h = math.sqrt(max(0.0, (L / 2) ** 2 - (d / 2) ** 2))
    px, py = -dy / d, dx / d
    if px * bend[0] + py * bend[1] < 0:
        px, py = -px, -py
    return ((ax + bx) / 2 + px * h, (ay + by) / 2 + py * h), (bx, by)


def _limb(a, b, L, bend, width):
    j, b = _ik(a, b, L, bend)
    m = Image.new("1", (PILOT_W, PILOT_H), 0)
    ImageDraw.Draw(m).line([a, j, b], fill=1, width=width, joint="curve")
    return np.array(m, bool), b


def _block(x, y, w, h):
    m = np.zeros((PILOT_H, PILOT_W), bool)
    x, y = int(round(x)), int(round(y))
    m[max(0, y):max(0, y + h), max(0, x):max(0, x + w)] = True
    return m


# pose: bob, near ankle, far ankle, near hand, far hand (absolute 1x coords)
PILOT_IDLE = [(0, (14, 29), (10, 29), (15, 21), (9, 21)),
              (0, (14, 29), (10, 29), (15, 21), (9, 21)),
              (1, (14, 29), (10, 29), (15, 22), (9, 22)),
              (1, (14, 29), (10, 29), (15, 22), (9, 22))]
_RN = [(17, 29), (13, 29), (9, 28), (7, 25), (11, 24), (16, 26)]      # near ankle path
_RH = [(9, 20), (11, 21), (15, 20), (17, 17), (15, 19), (11, 21)]     # near hand path
_RB = [1, 0, -1, 1, 0, -1]
PILOT_RUN = [(_RB[f], _RN[f], (_RN[(f + 3) % 6][0] - 1, _RN[(f + 3) % 6][1]),
              _RH[f], (_RH[(f + 3) % 6][0] - 1, _RH[(f + 3) % 6][1])) for f in range(6)]
PILOT_JUMP = [(-1, (15, 25), (9, 29), (17, 10), (7, 20)),     # rise
              (-1, (15, 24), (10, 26), (18, 14), (6, 14)),    # apex
              (0, (15, 29), (10, 28), (16, 10), (8, 10))]     # fall


def pilot_frame(pose, blink=False):
    bob, n_ank, f_ank, n_hand, f_hand = pose
    w, h = PILOT_W, PILOT_H
    a = blank(w, h)
    sil = np.zeros((h, w), bool)
    hip_n, hip_f = (13, 21 + bob), (11, 21 + bob)
    sh_n, sh_f = (13, 15 + bob), (10, 15 + bob)
    parts = []
    m, hf = _limb(sh_f, f_hand, 7, (-1, 0.6), 2)
    parts.append((m, SUIT_BACK, (0, -1)))
    parts.append((_block(hf[0] - 1, hf[1] - 1, 2, 2), BOOT_BACK, (0, -1)))
    m, af = _limb(hip_f, f_ank, 9, (1, 0), 3)
    parts.append((m, SUIT_BACK, (0, -1)))
    parts.append((_block(af[0] - 1, af[1] - 1, 4, 2), BOOT_BACK, (0, -1)))
    pack = mask_poly(w, h, [(5, 14 + bob), (8, 14 + bob), (8, 21 + bob), (5, 20 + bob)])
    parts.append((pack, ["navy", "slate", "slate", "steel"], (1, -1)))
    torso = mask_poly(w, h, [(8, 14 + bob), (15, 14 + bob), (15, 21 + bob), (8, 21 + bob)])
    parts.append((torso, ["indigo", "blue", "blue", "cyan"], (1, -1)))   # flight vest
    m, an = _limb(hip_n, n_ank, 9, (1, 0), 3)
    parts.append((m, SUIT, (1, -1)))
    parts.append((_block(an[0] - 1, an[1] - 1, 4, 2), BOOT, (0, -1)))
    helmet = mask_ellipse(w, h, (6, 3 + bob, 17, 13 + bob))
    parts.append((helmet, SUIT, (1, -1)))
    m, hn = _limb(sh_n, n_hand, 7, (-1, 0.6), 2)
    parts.append((m, SUIT, (1, -1)))
    parts.append((_block(hn[0] - 1, hn[1] - 1, 2, 2), BOOT, (0, -1)))
    for m, ramp, ld in parts:
        layer = blank(w, h)
        shade(layer, m, ramp, ld, (0.2, 0.5, 0.82))
        paste(a, layer, 0, 0)
        sil |= m
    rim(a, helmet, sil, "pgold", 0.45)
    rim(a, torso & ~helmet, sil, "ice", 0.6)
    a[18 + bob, 9:15] = np.where(torso[18 + bob, 9:15] & (a[18 + bob, 9:15] != T), I["rorange"], a[18 + bob, 9:15])
    a[21 + bob, 8:16] = np.where(a[21 + bob, 8:16] != T, I["slate"], a[21 + bob, 8:16])
    visor = mask_ellipse(w, h, (11, 6 + bob, 18, 11 + bob)) & helmet
    shade(a, visor, ["indigo", "blue", "cyan", "ice"], (1, -1))
    a[7 + bob, 15] = I["white"]
    a[2 + bob, 8] = I["slate"]                     # antenna
    sil[2 + bob, 8] = True
    a = outline(a)
    a[1 + bob, 8] = I["maroon"] if blink else I["gold"]   # emissive tip, no outline
    a[16 + bob, 6] = I["cyan"]                     # backpack status light
    return a


# ------------------------------------------------------------------ touch overlay icons
def _icon(poly_pts, ramp, n=11, extra=None):
    m = mask_poly(n, n, poly_pts)
    if extra is not None:
        m |= extra
    a = blank(n, n)
    shade(a, m, ramp, (1, -1))
    return outline(a)


def jump_icon():
    stem = np.zeros((13, 13), bool)
    stem[6:11, 5:8] = True
    return _icon([(6, 1), (11, 6), (1, 6)], ["steel", "white", "white", "white"], 13, stem)


def attack_icon():
    return _icon([(7, 1), (2, 7), (5, 7), (4, 11), (10, 5), (7, 5), (8, 1)],
                 ["orange", "gold", "gold", "pgold"], 13)


def ability_icon():
    a = _icon([(6, 1), (9, 5), (10, 8), (8, 11), (4, 11), (2, 8), (3, 5), (5, 6)],
              ["rorange", "orange", "orange", "gold"], 13)
    a[8:11, 5:8] = I["pgold"]
    a[9:11, 6] = I["white"]
    return a


def touch_button(sc, cx, cy, r, icon):
    d = ellipse_field(*sc.shape, cx, cy, r, r)
    inside = d < 1
    chk = bayer(*sc.shape) < 0.5
    sc[inside & chk] = I["navy"]                      # pseudo-translucent fill
    sc[(d < 1) & (d >= 1 - 1.2 / r)] = I["steel"]
    sc[(d >= 1) & (d < 1 + 1.2 / r)] = I["void"]
    paste(sc, icon, int(cx - icon.shape[1] // 2), int(cy - icon.shape[0] // 2))


def move_zone(sc, cx, cy, r):
    yy, xx = np.mgrid[0:sc.shape[0], 0:sc.shape[1]]
    d = ellipse_field(*sc.shape, cx, cy, r, r)
    dots = (xx + yy) % 2 == 0
    sc[(d < 1) & (d >= 1 - 1.2 / r) & dots] = I["steel"]
    k = ellipse_field(*sc.shape, cx, cy, 8, 8)
    sc[(k < 1) & (bayer(*sc.shape) < 0.25)] = I["steel"]
    sc[(k < 1) & (k >= 0.8) & dots] = I["ice"]
    for sgn in (-1, 1):                                # left / right chevrons
        tip = cx + sgn * (r - 6)
        for i in range(4):
            for yv in (cy - i, cy + i):
                x = tip - sgn * i
                sc[yv, x] = I["ice"] if (x + yv) % 2 == 0 else sc[yv, x]
                sc[yv, x - sgn] = I["steel"]


# ------------------------------------------------------------------ small sprites
def crystal(hgt=11, ramp=("indigo", "blue", "cyan", "ice")):
    w = hgt - 1
    a = blank(w, hgt)
    cx = w // 2
    big = mask_poly(w, hgt, [(cx, 1), (cx + 2, 3), (cx + 2, hgt - 2), (cx - 2, hgt - 2), (cx - 2, 3)])
    small = mask_poly(w, hgt, [(cx + 3, hgt // 2), (w - 2, hgt // 2 + 1), (w - 2, hgt - 2), (cx + 3, hgt - 2)])
    left = mask_poly(w, hgt, [(1, hgt // 2 + 1), (cx - 3, hgt // 2), (cx - 3, hgt - 2), (1, hgt - 2)])
    for m in (left, big, small):
        xs = np.where(m.any(0))[0]
        mid = (xs[0] + xs[-1]) / 2
        yy, xx = np.nonzero(m)
        for y, x in zip(yy, xx):
            a[y, x] = I[ramp[2] if x < mid else ramp[3]]
        bot = m & ~shift(m, 0, 1)
        a[bot] = I[ramp[1]]
    a[2:hgt - 3, cx] = I["white"]
    return outline(a)


def star_icon():
    m = np.zeros((9, 9), bool)
    m[1:8, 4] = True
    m[4, 1:8] = True
    m[3:6, 3:6] = True
    a = blank(9, 9)
    shade(a, m, ["orange", "gold", "gold", "pgold"], (1, -1))
    a[4, 4] = I["white"]
    return outline(a)


def cross_icon():
    m = np.zeros((9, 9), bool)
    m[1:8, 3:6] = True
    m[3:6, 1:8] = True
    a = blank(9, 9)
    shade(a, m, ["teal", "emerald", "emerald", "green"], (1, -1))
    return outline(a)


SHIELD = """
.kkkkkkk.
kIIIcccbk
kIcccccbk
kIcccccbk
kccccccbk
.kccccbk.
.kcccbbk.
..kcbbk..
...kkk...
"""


def gem_icon(ramp):
    m = mask_poly(9, 9, [(4, 1), (7, 4), (4, 7), (1, 4)])
    a = blank(9, 9)
    shade(a, m, ramp, (1, -1))
    a[3:6, 4] = I["white"] if ramp[3] in ("ice", "green") else a[3:6, 4]
    return outline(a)


# ------------------------------------------------------------------ 9-slice frames
def button_frame():
    n = 24
    a = blank(n, n)
    a[0:22, 0:24] = I["void"]
    a[1:21, 1:23] = I["gold"]
    a[1, 1:23] = I["pgold"]
    a[1:19, 1] = I["pgold"]
    a[2:19, 22] = I["orange"]
    a[19:21, 1:23] = I["orange"]
    a[20, 1:23] = I["rorange"]
    a[22, 1:23] = I["void"]                       # hard drop shadow
    for y, x in [(0, 0), (0, 23), (21, 0), (21, 23), (0, 1), (1, 0), (0, 22), (1, 23),
                 (20, 0), (21, 1), (20, 23), (21, 22)]:
        a[y, x] = T
    for y, x in [(1, 1), (1, 22), (20, 1), (20, 22)]:
        a[y, x] = I["void"]
    for x, y in [(3, 3), (4, 3), (3, 4)]:          # corner ticks (stay in the margins)
        a[y, x] = I["white"]
        a[y, n - 1 - x] = I["white"]
    return a


def panel_frame():
    n = 12
    a = blank(n, n)
    a[:, :] = I["void"]
    a[1:11, 1:11] = I["indigo"]
    a[2:10, 2:10] = I["navy"]
    a[1, 1:11] = I["slate"]
    a[1:11, 1] = I["slate"]
    a[2, 2] = I["steel"]
    for y, x in [(0, 0), (0, 11), (11, 0), (11, 11)]:
        a[y, x] = T
    return a


# ------------------------------------------------------------------ ground tile 32x32
def mars_tile(seed=5):
    N = 32
    rng = np.random.default_rng(seed)
    yy, xx = np.mgrid[0:N, 0:N]
    f = 0.5 * pnoise(N, 4, rng) + 0.5 * pnoise(N, 16, rng)
    f = (f - f.min()) / (f.max() - f.min())
    chk = (xx + yy) % 2 == 0
    a = np.full((N, N), I["red"], np.uint8)
    a[(f < 0.24) & chk] = I["maroon"]          # sparse, low-contrast texture only:
    a[f < 0.14] = I["maroon"]                  # the ground must stay quieter than sprites
    a[(f > 0.86) & chk] = I["rorange"]
    # one hairline crack (wraps)
    x, y = 4, 9
    for _ in range(10):
        a[y % N, x % N] = I["plum"]
        x += 1
        y += int(rng.choice([-1, 0, 0, 1]))
    # pebbles: lit top-right pixel, plum shadow below-left
    for px, py, pw in [(9, 20, 3), (25, 5, 2), (18, 28, 2), (28, 16, 2), (3, 2, 2)]:
        for k in range(pw):
            a[(py + 1) % N, (px + k - 1) % N] = I["plum"]
            a[py % N, (px + k) % N] = I["orange"] if k == pw - 1 else I["rorange"]
    return a


def mars_top_tile(fill):
    """Side-view ground surface: lit crust on top of the fill texture.
    Wraps horizontally; its bottom row continues into tile_mars.png below."""
    a = fill.copy()
    N = a.shape[1]
    rag = [0, 0, 1, 0, 0, 0, 1, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 1, 1, 1, 0, 0, 0, 0, 0, 1, 0, 0]
    for x in range(N):
        r = rag[x]
        a[0:r, x] = T
        a[r, x] = I["orange"]
        a[r + 1, x] = I["rorange"]
        a[r + 2, x] = I["rorange"] if (x + r) % 3 else I["orange"]
        a[r + 3, x] = I["red"] if x % 2 else I["rorange"]
        a[r + 4, x] = I["maroon"] if x % 4 == 0 else I["red"]
    for x in (5, 17, 26):
        a[rag[x], x] = I["gold"]
    return a


# ------------------------------------------------------------------ scene layers
def starfield(a, rng, n, region_h, bright=0.2):
    for _ in range(n):
        x, y = int(rng.integers(0, a.shape[1])), int(rng.integers(0, region_h))
        if a[y, x] not in (I["navy"], I["void"], I["indigo"]):
            continue
        r = rng.random()
        if r < bright * 0.25 and 2 <= x < a.shape[1] - 2 and 2 <= y < region_h - 2:
            c = I["white"] if rng.random() < 0.6 else I["pgold"]
            a[y, x - 1:x + 2] = I["ice"] if c == I["white"] else I["gold"]
            a[y - 1:y + 2, x] = I["ice"] if c == I["white"] else I["gold"]
            a[y, x] = c
        elif r < bright:
            a[y, x] = rng.choice([I["white"], I["ice"], I["pgold"]])
        else:
            a[y, x] = rng.choice([I["slate"], I["steel"], I["indigo"]], p=[0.45, 0.3, 0.25])


def nebula(a, field, levels, rng_mask=None):
    """field 0..1; levels = [(threshold, colour, dither_density)] low->high."""
    h, w = field.shape
    bz = bayer(h, w)
    for th, col, dens in levels:
        m = field > th
        if dens < 1:
            m &= bz < dens
        if rng_mask is not None:
            m &= rng_mask
        a[m] = I[col]


def profile_layer(base, peaks, w, rng, rough):
    h = np.zeros(w)
    xs = np.arange(w)
    for cx, tw, ht, slope in peaks:
        d = np.maximum(0, np.abs(xs - cx) - tw)
        step = np.floor(d / 3) * 3          # terraced sides
        h = np.maximum(h, ht - step * slope)
    h += np.round(vnoise(w, 1, 6, rng, 2)[0] * rough)
    return np.maximum(h, 0).astype(int)


def slope(h, x, r=2):
    return h[max(0, x - r)] - h[min(len(h) - 1, x + r)]


def mesas_layer(w, base, rng, k=1.0):
    peaks = [(30, 22, 34, 1.6), (120, 34, 26, 1.4), (205, 14, 40, 2.0), (300, 40, 22, 1.3),
             (395, 26, 36, 1.8), (470, 20, 28, 1.5)]
    peaks = [(c, t, hh * k, sl) for c, t, hh, sl in peaks]
    h = profile_layer(base, peaks, w, rng, 2)
    a = blank(w, base + 1)
    for x in range(w):
        if h[x] <= 0:
            continue
        top = base - h[x]
        a[top:base + 1, x] = I["dusk"]
        lit = slope(h, x) > 0                          # right-facing slope faces the sun
        if lit:
            a[top:base + 1, x] = I["plum"]
        a[top, x] = I["plum"] if not lit else I["maroon"]
    # faint strata on the bodies
    bz = bayer(*a.shape)
    for y in range(base - int(30 * k), base, 6):
        row = a[y]
        sel = (row == I["dusk"]) & (bz[y] < 0.5)
        row[sel] = I["plum"]
    return a


def rocks_layer(w, base, rng, k=1.0):
    peaks = [(40, 10, 30, 2.2), (78, 4, 18, 2.0), (175, 18, 22, 1.6), (262, 6, 44, 3.0),
             (290, 12, 24, 2.0), (360, 26, 16, 1.2), (448, 12, 34, 2.4)]
    peaks = [(c, t, hh * k, sl) for c, t, hh, sl in peaks]
    h = profile_layer(base, peaks, w, rng, 1)
    a = blank(w, base + 1)
    for x in range(w):
        if h[x] <= 2:
            continue
        top = base - h[x]
        sl = slope(h, x)
        rightlit, leftshade = sl > 0, sl < 0
        body = I["red"] if rightlit else (I["plum"] if leftshade else I["maroon"])
        a[top:base + 1, x] = body
        a[top, x] = I["rorange"] if (rightlit or not leftshade) else I["maroon"]
        if rightlit:
            a[top + 1, x] = I["rorange"]
    bz = bayer(*a.shape)
    for y in range(base - int(44 * k), base - 2, 7):         # strata
        row = a[y]
        row[(row == I["maroon"]) & (bz[y] < 0.75)] = I["plum"]
        row[(row == I["red"]) & (bz[y] < 0.75)] = I["maroon"]
    a[base - 1:base + 1][a[base - 1:base + 1] != T] = I["plum"]   # contact shadow
    return a


def drop_shadow(scene, cx, cy, rx, ry, dens=0.5):
    m = ellipse_field(*scene.shape, cx, cy, rx, ry) < 1
    m &= bayer(*scene.shape) < dens
    scene[:] = remap(scene, DARK, m)


def light_pool(scene, cx, cy, rx, ry, power=1.0):
    d = ellipse_field(*scene.shape, cx, cy, rx, ry)
    bz = bayer(*scene.shape)
    v = np.clip(1 - d, 0, 1) * power
    scene[:] = remap(scene, LIGHT, v > bz)
    scene[:] = remap(scene, LIGHT, (v - 0.6) * 2.2 > bz)


# ------------------------------------------------------------------ HUD (1x layer)
ICONS = {}


def hud(scene, rng):
    """Draws the 1x part of the HUD; returns text jobs for screen resolution."""
    panel = panel_frame()
    jobs = []
    # hull / shield
    paste(scene, nine_slice(panel, 100, 26, (4, 4, 4, 4)), 4, 4)
    for row, (icon, fill, hi, val) in enumerate([(ICONS["hull"], "emerald", "green", 0.8),
                                                (ICONS["shield"], "cyan", "ice", 0.55)]):
        y = 8 + row * 10
        paste(scene, icon, 8, y)
        bx, bw = 20, 56
        scene[y + 1:y + 8, bx:bx + bw] = I["void"]
        scene[y + 2:y + 7, bx + 1:bx + bw - 1] = I["dusk"]
        fw = int((bw - 2) * val)
        scene[y + 2:y + 7, bx + 1:bx + 1 + fw] = I[fill]
        scene[y + 2, bx + 1:bx + 1 + fw] = I[hi]
        scene[y + 6, bx + 1:bx + 1 + fw] = I["teal" if fill == "emerald" else "blue"]
        for tx in range(bx + 7, bx + bw - 1, 7):   # segment ticks
            scene[y + 2:y + 7, tx] = I["void"] if tx < bx + 1 + fw else I["navy"]
        jobs.append(((bx + bw + 4) * S, (y + 4.5) * S, f"{int(val * 100)}", 26, "white", FONT_BOLD, "lm"))
    # counters
    x0, wpan = 300, 176
    paste(scene, nine_slice(panel, wpan, 17, (4, 4, 4, 4)), x0, 4)
    for k, (icon, txt) in enumerate([(ICONS["rp"], "1,240"), (ICONS["ice"], "18"), (ICONS["gem"], "3")]):
        ix = x0 + 6 + k * 60 if k < 1 else x0 + 66 + (k - 1) * 54
        paste(scene, icon, ix, 8)
        jobs.append(((ix + 12) * S, 12.5 * S, txt, 34, "white", FONT_BOLD, "lm"))
    return jobs


def render(scene, jobs, path):
    screen = up(scene)
    for x, y, txt, size, col, font, anchor in jobs:
        snap_text(screen, (x, y), txt, size, col, font, anchor)
    to_rgb(screen).save(path)
    return screen


# ------------------------------------------------------------------ mock: Mars
def mock_mars(ship, enemy, tile, top, pilot):
    """Side-view planet screen (Metroidvania): sky, mesas, mid rocks, ground tiles."""
    rng = np.random.default_rng(42)
    sc = np.full((H1, W1), I["navy"], np.uint8)
    yy, xx = np.mgrid[0:H1, 0:W1]
    bz = bayer(H1, W1)
    sc[(1 - yy / 60) > bz] = I["void"]                         # dark zenith (2-colour dither)
    sc[((yy - 120) / 90 * 0.5 > bz) & (yy > 120)] = I["indigo"]  # thin blue horizon haze
    # layer 1: sky with a nebula band (magenta accent, purple only at the fringe)
    band = np.abs(yy - (16 + xx * 0.13 + 7 * np.sin(xx / 41))) / 14
    n = vnoise(W1, H1, 18, rng, 3)
    fld = np.clip(1 - band, 0, 1) * (0.35 + 0.9 * n)
    nebula(sc, fld, [(0.36, "purple", 0.25), (0.47, "purple", 0.5), (0.55, "magenta", 0.5),
                     (0.68, "magenta", 1.0), (0.82, "pink", 0.5), (0.92, "pink", 1.0)])
    cy_m = rng.random((H1, W1)) < 0.06
    sc[cy_m & (fld > 0.35) & (fld < 0.5)] = I["cyan"]
    starfield(sc, rng, 380, 170, 0.22)
    # sun (light source, upper right) and a small moon; no glow
    sux, suy = 430, 46
    sun = ellipse_field(H1, W1, sux, suy, 6, 6)
    sc[sun < 1] = I["pgold"]
    sc[sun < 0.55] = I["white"]
    for k in (8, 9):
        for dx, dy in ((k, 0), (-k, 0), (0, k), (0, -k)):
            sc[suy + dy, sux + dx] = I["gold"]
    moon = ellipse_field(H1, W1, 84, 52, 9, 7)
    lit = ellipse_field(H1, W1, 87, 50, 8, 6.5)
    sc[moon < 1] = I["indigo"]
    sc[(moon < 1) & (lit < 1)] = I["slate"]
    sc[(moon < 1) & (lit < 0.55)] = I["steel"]
    for x, y in [(82, 53), (86, 49), (89, 54)]:
        sc[y, x] = I["slate"] if sc[y, x] == I["steel"] else I["indigo"]
    # layer 2: distant mesas, layer 3: mid rocks
    paste(sc, mesas_layer(W1, 218, rng, 2.2), 0, 0)
    paste(sc, rocks_layer(W1, 224, rng, 1.6), 0, 0)
    # layer 4: ground tiles (surface row + fill), plus a raised cliff on the right
    GY, CX, CY = 214, 384, 166
    for tx in range(0, W1, 32):
        paste(sc, top, tx, GY)
        for ty in range(GY + 32, H1, 32):
            paste(sc, tile, tx, ty)
    for tx in range(CX, W1, 32):
        paste(sc, top, tx, CY)
        for ty in range(CY + 32, H1, 32):
            sc[ty:ty + 32, tx:tx + 32] = tile[:min(32, H1 - ty), :]
    sc[CY + 6:H1, CX] = I["plum"]                              # cliff face in shadow
    sc[CY + 6:H1, CX + 1] = I["maroon"]
    sc[CY + 6:GY + 2, CX - 1] = I["dusk"]
    for y in range(CY + 9, H1, 7):                             # ledges on the face
        sc[y, CX:CX + 3] = I["rorange"]
    # macro dust patches so the tile repeat does not show
    macro = vnoise(W1, H1, 70, rng, 2)
    sc[:] = remap(sc, {"maroon": "red"}, (yy >= GY + 6) & (macro > 0.62) & (bz < 0.5))

    # hazard: heat vent cleft with a dithered light pool and an ember column
    vx = 236
    light_pool(sc, vx, GY + 4, 40, 12, 1.2)
    for lx, d in ((vx - 13, 1), (vx + 7, -1)):                 # rocky lips (vent mound)
        sc[GY - 3, lx + 2:lx + 5] = I["orange"]
        sc[GY - 2, lx + 1:lx + 6] = I["rorange"]
        sc[GY - 1, lx:lx + 7] = I["rorange"]
        sc[GY - 3:GY, lx + (6 if d > 0 else 0)] = I["maroon"]
    cleft = mask_poly(W1, H1, [(vx - 7, GY - 1), (vx + 7, GY - 1), (vx + 2, GY + 15), (vx - 2, GY + 15)])
    sc[cleft] = I["void"]
    inner = mask_poly(W1, H1, [(vx - 5, GY), (vx + 5, GY), (vx + 1, GY + 13), (vx - 1, GY + 13)])
    sc[inner] = I["plum"]
    sc[inner & ~shift(inner, 1, 0)] = I["maroon"]               # right wall catches the heat
    sc[GY + 9:GY + 14, vx - 1:vx + 2] = I["gold"]
    sc[GY + 11:GY + 14, vx] = I["white"]
    sc[GY + 6:GY + 9, vx] = I["orange"]
    for _ in range(170):                                       # heat plume: rising embers
        t = rng.random() ** 1.3
        py = int(GY + 4 - t * 88)
        px = int(vx + rng.normal(0, 1.5 + t * 7))
        if rng.random() > t * 0.75:
            c = I["pgold"] if t < 0.15 else I["gold"] if t < 0.4 else (
                I["orange"] if t < 0.7 else I["rorange"])
            sc[py, px] = c
            if t < 0.5 and rng.random() < 0.5:
                sc[py - 1, px] = c

    # boulders resting on the surface
    for bx, by, bw in [(22, GY - 4, 11), (322, GY - 3, 7), (462, CY - 3, 9)]:
        b = blank(bw + 2, bw // 2 + 4)
        m = mask_ellipse(bw + 2, bw // 2 + 4, (1, 1, bw, bw // 2 + 2))
        shade(b, m, ["maroon", "red", "rorange", "orange"], (1, -1))
        b[m & ~shift(m, 0, 1)] = I["plum"]
        paste(sc, b, bx, by)
    # pickups (ice crystals) standing on the ground / cliff
    for px, ground, hgt in [(150, GY, 15), (170, GY, 11), (394, CY, 15), (104, GY, 11)]:
        paste(sc, crystal(hgt), px, ground - hgt + 3)
    sc[GY - 18:GY - 13, 158] = I["ice"]                        # sparkle
    sc[GY - 16, 156:161] = I["ice"]
    sc[GY - 16, 158] = I["white"]

    # landing pad with the parked ship (left)
    px0, px1, pt = 6, 82, GY - 6
    sc[pt:GY + 1, px0:px1] = I["void"]
    sc[pt + 1, px0 + 1:px1 - 1] = I["steel"]
    sc[pt + 2:GY, px0 + 1:px1 - 1] = I["slate"]
    sc[pt + 4, px0 + 1:px1 - 1] = I["indigo"]
    for x in range(px0 + 6, px1 - 4, 8):                       # hazard ticks on the deck edge
        sc[pt + 2:pt + 4, x:x + 3] = I["gold"]
    for bx_, col in ((px0 + 2, "cyan"), (px1 - 4, "gold")):     # beacon posts
        sc[pt - 6:pt, bx_ - 1:bx_ + 2] = I["void"]
        sc[pt - 5:pt, bx_] = I["slate"]
        sc[pt - 7:pt - 5, bx_ - 1:bx_ + 2] = I["void"]
        sc[pt - 6, bx_] = I[col]
    sx, sy = 26, pt - 32
    for lx in (sx + 13, sx + 40):                              # landing struts
        top_y = sy + (22 if lx == sx + 13 else 20)
        sc[top_y:pt, lx - 1:lx + 2] = I["void"]
        sc[top_y:pt, lx] = I["slate"]
        sc[pt - 1, lx - 2:lx + 3] = I["void"]
    paste(sc, ship[0], sx, sy)

    # enemies, and the pilot mid-jump toward the heat vent
    paste(sc, enemy[1], 282, 150)
    paste(sc, enemy[4], 424, CY - 38)
    paste(sc, pilot, 194, GY - 70)

    jobs = hud(sc, rng)
    # contextual touch controls (side view): faint move zone left, action buttons right
    move_zone(sc, 132, 236, 26)
    touch_button(sc, 446, 234, 15, jump_icon())
    touch_button(sc, 408, 250, 11, attack_icon())
    touch_button(sc, 414, 208, 11, ability_icon())
    render(sc, jobs, os.path.join(HERE, "mock_mars.png"))


# ------------------------------------------------------------------ mock: flight
def asteroid(r, seed):
    rng = np.random.default_rng(seed)
    n = 2 * r + 4
    yy, xx = np.mgrid[0:n, 0:n]
    ang = np.arctan2(yy - n / 2, xx - n / 2)
    rad = r * (1 + 0.16 * np.sin(3 * ang + rng.uniform(0, 6)) + 0.08 * np.sin(5 * ang + rng.uniform(0, 6)))
    m = np.hypot(xx - n / 2, yy - n / 2) < rad
    a = blank(n, n)
    shade(a, m, ["dusk", "plum", "maroon", "red"], (1, -1), (0.18, 0.45, 0.75))
    rim(a, m, m, "orange", 0.4)
    for _ in range(max(1, r // 4)):                       # craters
        cx, cy = rng.integers(n // 4, 3 * n // 4, 2)
        if m[cy, cx]:
            a[cy, cx] = I["plum"]
            if m[cy - 1, cx + 1]:
                a[cy - 1, cx + 1] = I["dusk"]
            if m[cy + 1, cx]:
                a[cy + 1, cx] = I["red"] if a[cy + 1, cx] != I["dusk"] else I["plum"]
    return outline(a)


def mock_flight(ship, enemy):
    rng = np.random.default_rng(7)
    sc = np.full((H1, W1), I["navy"], np.uint8)
    yy, xx = np.mgrid[0:H1, 0:W1]
    bz = bayer(H1, W1)
    deep = vnoise(W1, H1, 60, rng, 2)
    sc[(deep < 0.48) & (bz < (0.48 - deep) * 6)] = I["void"]
    starfield(sc, rng, 380, H1, 0.15)
    # nebula: magenta body, pink core, blue/cyan filament, purple fringe
    e = ellipse_field(H1, W1, 320, 92, 190, 80)
    n = vnoise(W1, H1, 28, rng, 4)
    fld = np.clip(1.05 - e, 0, 1) * (0.25 + 1.0 * n)
    nebula(sc, fld, [(0.22, "indigo", 0.3), (0.30, "purple", 0.35), (0.38, "purple", 0.6),
                     (0.46, "magenta", 0.45), (0.54, "magenta", 1.0), (0.66, "pink", 0.5),
                     (0.76, "pink", 1.0), (0.88, "white", 0.25)])
    lane = np.abs(yy - (60 + xx * 0.28 + 10 * np.sin(xx / 30))) < 5 + 4 * n  # dark dust lane
    sc[lane & (fld > 0.3) & (bz < 0.7)] = I["navy"]
    sc[lane & (fld > 0.5) & (bz < 0.35)] = I["purple"]
    # teal/cyan oxygen cloud offset to the upper right, as in emission-nebula photos
    e2 = ellipse_field(H1, W1, 410, 60, 90, 50)
    n2 = vnoise(W1, H1, 22, rng, 3)
    f2 = np.clip(1.0 - e2, 0, 1) * (0.3 + 0.9 * n2)
    nebula(sc, f2, [(0.28, "indigo", 0.4), (0.38, "blue", 0.35), (0.48, "blue", 0.7),
                    (0.58, "cyan", 0.4), (0.7, "cyan", 0.8), (0.82, "ice", 0.3)])
    starfield(sc, rng, 60, H1, 0.6)
    # Mars from orbit, sphere-lit from the upper right, ordered-dither terminator
    cx, cy, R = 60, 360, 170
    nx, ny = (xx - cx) / R, (yy - cy) / R
    inside = nx ** 2 + ny ** 2 < 1
    nz = np.sqrt(np.clip(1 - nx ** 2 - ny ** 2, 0, 1))
    L = np.array([0.8, -0.2, 0.45])
    L /= np.linalg.norm(L)
    d = nx * L[0] + ny * L[1] + nz * L[2]
    alb = vnoise(W1, H1, 14, rng, 3)
    v = d * 0.95 + (alb - 0.5) * 0.55 + (bz - 0.5) * 0.08
    ramp = ["void", "dusk", "plum", "maroon", "red", "rorange", "orange"]
    cuts = [-0.05, 0.08, 0.22, 0.42, 0.7, 0.9]
    lvl = np.digitize(v, cuts)
    planet = np.array([I[k] for k in ramp], np.uint8)[lvl]
    sc[inside] = planet[inside]
    cap = ellipse_field(H1, W1, 96, 194, 14, 4) < 1
    sc[cap & inside & (d > 0.3)] = I["white"]
    sc[cap & inside & (d <= 0.3)] = I["steel"]
    limb = (nx ** 2 + ny ** 2 >= 1) & (nx ** 2 + ny ** 2 < (1 + 1.6 / R) ** 2) & (d > 0.05)
    sc[limb] = I["cyan"]
    # speed streaks (near dust layer)
    for _ in range(26):
        x, y, ln = int(rng.integers(0, W1)), int(rng.integers(30, H1)), int(rng.integers(5, 18))
        row = sc[y, x:x + ln]
        row[(row == I["navy"]) | (row == I["void"])] = I["indigo"]
    # asteroids
    for ax, ay, r, sd in [(214, 176, 12, 1), (300, 214, 7, 2), (412, 58, 9, 3), (160, 62, 5, 4),
                          (446, 206, 14, 5)]:
        paste(sc, asteroid(r, sd), ax, ay)
    # ship firing, bolts, impact, enemy
    sx, sy = 70, 112
    paste(sc, ship[2], sx, sy)
    by_ = sy + 16
    for bx in (sx + 60, sx + 104, sx + 150):
        sc[by_ - 1:by_ + 2, bx:bx + 10] = I["cyan"]
        sc[by_, bx + 2:bx + 10] = I["ice"]
        sc[by_, bx + 7:bx + 10] = I["white"]
    mx = sx + 49
    sc[by_ - 2:by_ + 3, mx + 1] = I["ice"]
    sc[by_, mx - 1:mx + 4] = I["ice"]
    sc[by_, mx + 1] = I["white"]
    paste(sc, enemy[2], 352, 112)
    hx, hy = 356, 128                                   # hit spark on the enemy
    for dx, dy in [(0, 0), (-2, 0), (2, 0), (0, -2), (0, 2), (-3, -3), (3, 3), (3, -3), (-3, 3)]:
        sc[hy + dy, hx + dx] = I["white"] if (dx, dy) == (0, 0) else I["pgold"] if abs(dx) < 3 else I["gold"]
    sc[hy, hx - 1:hx + 2] = I["white"]
    sc[hy - 1:hy + 2, hx] = I["white"]

    jobs = hud(sc, rng)
    # route progress (1x): start dot, ship marker, destination planet
    px0, px1, py = 150, 288, 10
    sc[py:py + 4, px0:px1] = I["void"]
    sc[py + 1:py + 3, px0 + 1:px1 - 1] = I["indigo"]
    prog = px0 + int((px1 - px0) * 0.42)
    sc[py + 1:py + 3, px0 + 1:prog] = I["cyan"]
    sc[py + 1, px0 + 1:prog] = I["ice"]
    mk = np.array([[T, I["void"], T], [I["void"], I["white"], I["void"]], [T, I["void"], T]], np.uint8)
    paste(sc, up(mk, 2), prog - 3, py - 1)
    dest = blank(9, 9)
    shade(dest, mask_ellipse(9, 9, (1, 1, 7, 7)), ["maroon", "red", "rorange", "orange"], (1, -1))
    paste(sc, outline(dest), px1 + 2, py - 2)
    jobs.append((px0 * S - 12, (py + 1.5) * S, "1:42", 26, "white", FONT_BOLD, "rm"))
    return render(sc, jobs, os.path.join(HERE, "mock_flight.png"))


# ------------------------------------------------------------------ palette sheet
def palette_sheet():
    sw, gap, lab = 112, 24, 62
    rows = len(RAMPS)
    Wp = 60 + 8 * (sw + gap) + 40
    Hp = 150 + rows * (sw + lab + 40)
    a = np.full((Hp, Wp), I["navy"], np.uint8)
    jobs = [(60, 40, "SpaceHopper B+ master palette (24 colours)", 34, "white", FONT_BOLD, "la")]
    y = 150
    for name, keys in RAMPS:
        jobs.append((60, y - 6, name, 22, "steel", FONT_BOLD, "ls"))
        for k, key in enumerate(keys):
            x = 60 + k * (sw + gap)
            a[y:y + sw, x:x + sw] = I["void"]
            a[y + 4:y + sw - 4, x + 4:x + sw - 4] = I[key]
            hexv = dict((p[0], p[1]) for p in PAL)[key]
            label = dict((p[0], p[2]) for p in PAL)[key]
            jobs.append((x, y + sw + 26, label, 18, "white", FONT_BOLD, "ls"))
            jobs.append((x, y + sw + 50, hexv, 18, "steel", FONT_REG, "ls"))
        y += sw + lab + 40
    for x, yv, t, s_, c, f, anc in jobs:
        snap_text(a, (x, yv), t, s_, c, f, anc)
    to_rgb(a).save(os.path.join(HERE, "palette.png"))
    with open(os.path.join(HERE, "palette.hex"), "w") as fh:
        fh.write("\n".join(h.lstrip("#") for _, h, _ in PAL) + "\n")


# ------------------------------------------------------------------ outputs
def save_sheet(frames, path):
    to_rgba(np.concatenate(frames, 1)).save(path)


def compare_sheet(screen):
    """v1 / v2 / v3 palettes on the same flight mock, each at one third size."""
    third = screen[::3, ::3]
    hh, hw = third.shape
    band, gap = 70, 16
    W = hw * 3 + gap * 2
    lab = np.full((band, W), I["navy"], np.uint8)
    for n, t in enumerate(["v1: original", "v2: hot colours softer", "v3: v2 with 5% less contrast"]):
        snap_text(lab, (n * (hw + gap) + 16, band // 2), t, 28, "white", FONT_BOLD, "lm")
    out = np.zeros((band + hh, W, 3), np.uint8)
    out[:] = RGB[I["navy"]]
    out[:band] = RGB[lab]
    for n, tab in enumerate((RGB_V1, RGB_V2, RGB)):
        out[band:, n * (hw + gap):n * (hw + gap) + hw] = tab[third]
    Image.fromarray(out, "RGB").save(os.path.join(HERE, "compare_palette.png"))


def save_gif(frames, path, ms, pad=6):
    pimgs = []
    pal = RGB.astype(np.uint8).flatten().tolist()
    pal += [0] * (768 - len(pal))
    for fr in frames:
        h, w = fr.shape
        a = np.full((h + 2 * pad, w + 2 * pad), I["navy"], np.uint8)
        paste(a, fr, pad, pad)
        p = Image.fromarray(up(a), "P")
        p.putpalette(pal)
        pimgs.append(p)
    pimgs[0].save(path, save_all=True, append_images=pimgs[1:], duration=ms, loop=0,
                  optimize=False, disposal=1)


def check_palette(path, extra=None):
    allowed = {tuple(c) for c in RGB.tolist()}
    if extra is not None:
        allowed |= {tuple(c) for c in extra.tolist()}
    im = Image.open(path)
    frames = []
    try:
        while True:
            frames.append(im.convert("RGBA"))
            im.seek(im.tell() + 1)
    except EOFError:
        pass
    for fr in frames:
        a = np.array(fr).reshape(-1, 4)
        cols = {tuple(c[:3]) for c in np.unique(a[a[:, 3] > 0], axis=0)}
        bad = cols - allowed
        if bad:
            raise SystemExit(f"{path}: {len(bad)} off-palette colours, e.g. {list(bad)[:3]}")
        if np.any((a[:, 3] > 0) & (a[:, 3] < 255)):
            raise SystemExit(f"{path}: semi-transparent pixels")
    return len(frames)


def main():
    global ICONS
    ICONS = {"hull": cross_icon(), "shield": chars(SHIELD), "rp": star_icon(),
             "ice": gem_icon(["blue", "cyan", "cyan", "ice"]),
             "gem": gem_icon(["teal", "emerald", "emerald", "green"])}
    ship = [ship_frame(f) for f in range(4)]
    enemy = [enemy_frame(f) for f in range(6)]
    tile = mars_tile()
    top = mars_top_tile(tile)
    save_sheet(ship, os.path.join(HERE, "ship_sheet.png"))
    save_sheet(enemy, os.path.join(HERE, "enemy_sheet.png"))
    save_gif(ship, os.path.join(HERE, "ship.gif"), 100)
    save_gif(enemy, os.path.join(HERE, "enemy.gif"), 125)
    idle = [pilot_frame(p, blink=i >= 2) for i, p in enumerate(PILOT_IDLE)]
    run = [pilot_frame(p) for p in PILOT_RUN]
    jump = [pilot_frame(p) for p in PILOT_JUMP]
    for name, fr in (("idle", idle), ("run", run), ("jump", jump)):
        save_sheet(fr, os.path.join(HERE, f"pilot_{name}.png"))
    save_gif(idle * 2 + run * 3 + jump + [jump[2]] * 2,
             os.path.join(HERE, "pilot.gif"),
             [180] * 8 + [90] * 18 + [140, 200, 140, 140, 140])
    to_rgba(tile).save(os.path.join(HERE, "tile_mars.png"))
    to_rgba(top).save(os.path.join(HERE, "tile_mars_top.png"))
    to_rgba(button_frame()).save(os.path.join(HERE, "button.png"))
    to_rgba(panel_frame()).save(os.path.join(HERE, "panel.png"))
    palette_sheet()
    for name, pal in (("palette_v1.hex", PAL_V1), ("palette_v2.hex", PAL_V2)):
        with open(os.path.join(HERE, name), "w") as fh:
            fh.write("\n".join(h.lstrip("#") for _, h, _ in pal) + "\n")
    parked = ship_frame(0, parked=True)
    mock_mars([parked], enemy, tile, top, jump[0])
    compare_sheet(mock_flight(ship, enemy))
    for f in sorted(os.listdir(HERE)):
        if f.endswith((".png", ".gif")):
            n = check_palette(os.path.join(HERE, f), np.concatenate([RGB_V1, RGB_V2]) if f == "compare_palette.png" else None)
            im = Image.open(os.path.join(HERE, f))
            print(f"ok  {f:18s} {im.size[0]}x{im.size[1]}  frames={n}")


if __name__ == "__main__":
    main()
