"""Mars tileset (16x16 atlas + JSON) and parallax backgrounds -> assets/generated/."""
import json

from common import *  # noqa: F401,F403

N = 16
_yy, _xx = np.mgrid[0:N, 0:N]
_CHK = (_xx + _yy) % 2 == 0


# ------------------------------------------------------------------ tiles
def _base_noise():
    rng = np.random.default_rng(8)
    f = 0.5 * pnoise2(N, N, 4, 4, rng) + 0.5 * pnoise2(N, N, 8, 8, rng)
    return (f - f.min()) / (f.max() - f.min())


_F = _base_noise()
# variant details stay inside 3..12 so every variant shares the same edges (seamless mixing)
_DETAIL = [[(5, 8, "peb")], [(4, 6, "crack")], [(4, 10, "peb"), (10, 5, "peb")]]
_RAG = [[0, 0, 1, 0, 0, 0, 1, 1, 0, 0, 0, 0, 1, 0, 0, 0],
        [0, 1, 1, 0, 0, 0, 0, 1, 0, 0, 1, 0, 0, 0, 1, 0],
        [0, 0, 0, 1, 1, 0, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0]]


def fill(v=0):
    a = np.full((N, N), I["red"], np.uint8)
    a[(_F < 0.26) & _CHK] = I["maroon"]
    a[_F < 0.14] = I["maroon"]
    a[(_F > 0.84) & _CHK] = I["rorange"]
    for x, y, kind in _DETAIL[v]:
        if kind == "peb":
            a[y + 1, x - 1:x + 1] = I["plum"]
            a[y, x:x + 2] = I["rorange"]
            a[y, x + 1] = I["orange"]
        else:
            for k in range(7):
                a[y + (k // 3) % 2, x + k] = I["plum"]
    return a


def top(v=0):
    a = fill(v)
    for x in range(N):
        r = _RAG[v][x]
        a[0:r, x] = T
        a[r, x] = I["orange"]
        a[r + 1, x] = I["rorange"]
        a[r + 2, x] = I["rorange"] if (x + r) % 3 else I["orange"]
        a[r + 3, x] = I["red"] if x % 2 else I["rorange"]
        a[r + 4, x] = I["maroon"] if x % 4 == 0 else a[r + 4, x]
    for x in (5, 12):
        a[_RAG[v][x], x] = I["gold"]
    return a


def left_face(a, y0=0):
    a[y0:, 0] = I["plum"]
    a[y0:, 1] = I["maroon"]
    col = a[y0:, 2]
    col[_CHK[y0:, 2]] = I["maroon"]
    return a


def right_face(a, y0=0):
    a[y0:, 15] = I["orange"]
    a[y0:, 14] = I["rorange"]
    col = a[y0:, 13]
    col[_CHK[y0:, 13]] = I["rorange"]
    return a


def outer(side):
    a = top(0)
    if side == "tl":
        left_face(a, 2)
        a[0, 0:2] = T
        a[1, 0] = T
        a[1, 1] = I["orange"]
        a[2, 0] = I["rorange"]
    else:
        right_face(a, 2)
        a[0, 14:16] = T
        a[1, 15] = T
        a[1, 14] = I["orange"]
    return a


def inner(side):
    a = fill(0)
    if side == "tl":
        a[0, 0:3] = I["rorange"]
        a[0:3, 0] = I["plum"]
        a[0, 0] = I["maroon"]
    else:
        a[0, 13:16] = I["rorange"]
        a[0:3, 15] = I["orange"]
        a[0, 15] = I["gold"]
    return a


def oneway(part):
    a = blank(N, N)
    a[0, :] = I["orange"]
    a[1, :] = I["rorange"]
    a[2:4, :] = I["red"]
    a[3][_CHK[3]] = I["maroon"]
    a[4, :] = I["maroon"]
    a[5, :] = I["plum"]
    a[6, :] = I["void"]
    if part == "left":
        a[0:7, 0] = I["void"]
        a[0, 0] = T
        a[6, 0] = T
        a[0, 1] = I["rorange"]
    if part == "right":
        a[0:7, 15] = I["void"]
        a[0, 15] = T
        a[6, 15] = T
    for x in (3, 10):                                  # bolts
        a[2, x] = I["steel"] if part == "mid" else a[2, x]
    return a


def cave_wall():
    rng = np.random.default_rng(4)
    f = 0.6 * pnoise2(N, N, 2, 2, rng) + 0.4 * pnoise2(N, N, 8, 8, rng)
    f = (f - f.min()) / (f.max() - f.min())
    a = np.full((N, N), I["dusk"], np.uint8)
    a[(f > 0.55) & _CHK] = I["plum"]
    a[f > 0.78] = I["plum"]
    a[(f < 0.2) & _CHK] = I["void"]
    return a


TILES = [
    ["top_0", "top_1", "top_2", "fill_0", "fill_1", "fill_2"],
    ["edge_left", "edge_right", "outer_corner_tl", "outer_corner_tr", "inner_corner_tl", "inner_corner_tr"],
    ["oneway_left", "oneway_mid", "oneway_right", "cave_wall_bg", None, None],
]


def tileset():
    make = {"top_0": lambda: top(0), "top_1": lambda: top(1), "top_2": lambda: top(2),
            "fill_0": lambda: fill(0), "fill_1": lambda: fill(1), "fill_2": lambda: fill(2),
            "edge_left": lambda: left_face(fill(0)), "edge_right": lambda: right_face(fill(0)),
            "outer_corner_tl": lambda: outer("tl"), "outer_corner_tr": lambda: outer("tr"),
            "inner_corner_tl": lambda: inner("tl"), "inner_corner_tr": lambda: inner("tr"),
            "oneway_left": lambda: oneway("left"), "oneway_mid": lambda: oneway("mid"),
            "oneway_right": lambda: oneway("right"), "cave_wall_bg": cave_wall}
    atlas = blank(N * 6, N * 3)
    coords = {}
    for r, row in enumerate(TILES):
        for c, name in enumerate(row):
            if name:
                atlas[r * N:(r + 1) * N, c * N:(c + 1) * N] = make[name]()
                coords[name] = [c, r]
    save("tiles/tileset_mars.png", atlas, pivot=None, tile_size=[N, N], atlas_json="assets/generated/tiles/tileset_mars.json")
    with open(os.path.join(GEN, "tiles", "tileset_mars.json"), "w") as fh:
        json.dump({"texture": "tileset_mars.png", "tile_size": [N, N],
                   "coords": coords,
                   "notes": {"top_*/fill_*": "variants share edges, mix freely",
                             "inner_corner_*": "solid tile whose diagonal neighbour is empty",
                             "oneway_*": "collide from above only (one-way collision in Godot)",
                             "cave_wall_bg": "background layer, no collision"}}, fh, indent=2)


# ------------------------------------------------------------------ backgrounds
def _wrap_profile(w, peaks, rough, rng, k):
    xs = np.arange(w)
    h = np.zeros(w)
    for cx, tw, ht, sl in peaks:
        d = np.abs(xs - cx)
        d = np.maximum(0, np.minimum(d, w - d) - tw)
        h = np.maximum(h, ht * k - np.floor(d / 3) * 3 * sl)
    ph = rng.uniform(0, 6.28, 2)
    h += np.round(rough * (0.6 * np.sin(2 * np.pi * xs * 9 / w + ph[0]) + 0.4 * np.sin(2 * np.pi * xs * 23 / w + ph[1])))
    return np.maximum(h, 0).astype(int)


def _slope(h, x, r=2):
    return h[(x - r) % len(h)] - h[(x + r) % len(h)]


def mars_far():
    w, H = W1, 110
    base = H - 1
    peaks = [(30, 22, 34, 1.6), (120, 34, 26, 1.4), (205, 14, 40, 2.0), (300, 40, 22, 1.3),
             (395, 26, 36, 1.8)]
    h = _wrap_profile(w, peaks, 2, np.random.default_rng(1), 2.2)
    a = blank(w, H)
    for x in range(w):
        if h[x] <= 0:
            continue
        t = base - h[x]
        lit = _slope(h, x) > 0
        a[t:, x] = I["plum"] if lit else I["dusk"]
        a[t, x] = I["maroon"] if lit else I["plum"]
    bz = bayer(H, w)
    for y in range(base - 66, base, 6):
        row = a[y]
        row[(row == I["dusk"]) & (bz[y] < 0.5)] = I["plum"]
    return a


def mars_near():
    w, H = W1, 90
    base = H - 1
    peaks = [(40, 10, 30, 2.2), (78, 4, 18, 2.0), (175, 18, 22, 1.6), (262, 6, 44, 3.0),
             (290, 12, 24, 2.0), (360, 26, 16, 1.2), (440, 12, 34, 2.4)]
    h = _wrap_profile(w, peaks, 1, np.random.default_rng(2), 1.6)
    a = blank(w, H)
    for x in range(w):
        if h[x] <= 2:
            continue
        t = base - h[x]
        sl = _slope(h, x)
        a[t:, x] = I["red"] if sl > 0 else (I["plum"] if sl < 0 else I["maroon"])
        a[t, x] = I["rorange"] if sl >= 0 else I["maroon"]
        if sl > 0:
            a[t + 1, x] = I["rorange"]
    bz = bayer(H, w)
    for y in range(base - 70, base - 2, 7):
        row = a[y]
        row[(row == I["maroon"]) & (bz[y] < 0.75)] = I["plum"]
        row[(row == I["red"]) & (bz[y] < 0.75)] = I["maroon"]
    a[base - 1:][a[base - 1:] != T] = I["plum"]
    return a


def _sun_moon(sc):
    sun = ellipse_field(H1, W1, 430, 46, 6, 6)
    sc[sun < 1] = I["pgold"]
    sc[sun < 0.55] = I["white"]
    for k in (8, 9):
        for dx, dy in ((k, 0), (-k, 0), (0, k), (0, -k)):
            sc[46 + dy, 430 + dx] = I["gold"]
    moon = ellipse_field(H1, W1, 84, 52, 9, 7)
    lit = ellipse_field(H1, W1, 87, 50, 8, 6.5)
    sc[moon < 1] = I["indigo"]
    sc[(moon < 1) & (lit < 1)] = I["slate"]
    sc[(moon < 1) & (lit < 0.55)] = I["steel"]


def mars_sky():
    rng = np.random.default_rng(42)
    sc = np.full((H1, W1), I["navy"], np.uint8)
    yy, xx = np.mgrid[0:H1, 0:W1]
    bz = bayer(H1, W1)
    sc[(1 - yy / 60) > bz] = I["void"]
    sc[((yy - 150) / 120 * 0.5 > bz) & (yy > 150)] = I["indigo"]
    band = np.abs(yy - (40 + 18 * np.sin(2 * np.pi * xx / W1) + 6 * np.sin(2 * np.pi * xx * 3 / W1))) / 14
    n = pnoise2(W1, H1, 24, 9, rng)
    fld = np.clip(1 - band, 0, 1) * (0.35 + 0.9 * n)
    nebula(sc, fld, [(0.36, "purple", 0.25), (0.47, "purple", 0.5), (0.55, "magenta", 0.5),
                     (0.68, "magenta", 1.0), (0.82, "pink", 0.5), (0.92, "pink", 1.0)])
    sc[(rng.random((H1, W1)) < 0.06) & (fld > 0.35) & (fld < 0.5)] = I["cyan"]
    starfield(sc, rng, 420, 200, 0.22)
    _sun_moon(sc)
    return sc


def space_far():
    rng = np.random.default_rng(7)
    sc = np.full((H1, W1), I["navy"], np.uint8)
    bz = bayer(H1, W1)
    deep = pnoise2(W1, H1, 8, 5, rng)
    sc[(deep < 0.48) & (bz < (0.48 - deep) * 6)] = I["void"]
    starfield(sc, rng, 420, H1, 0.15)
    return sc


def space_nebula():
    rng = np.random.default_rng(9)
    a = blank(W1, H1)
    f = 0.6 * pnoise2(W1, H1, 4, 3, rng) + 0.4 * pnoise2(W1, H1, 12, 9, rng)
    g = 0.6 * pnoise2(W1, H1, 4, 3, rng) + 0.4 * pnoise2(W1, H1, 12, 9, rng)
    f = (f - f.min()) / (f.max() - f.min())
    g = (g - g.min()) / (g.max() - g.min())
    # thresholds keep coverage near a quarter of the screen so flight objects stay readable
    nebula(a, np.where(g > 0.7, 0, f), [(0.6, "purple", 0.3), (0.65, "purple", 0.6), (0.7, "magenta", 0.45),
                                        (0.74, "magenta", 1.0), (0.81, "pink", 0.5), (0.87, "pink", 1.0),
                                        (0.93, "white", 0.25)])
    nebula(a, np.where(f > 0.7, 0, g), [(0.68, "indigo", 0.35), (0.72, "blue", 0.4), (0.76, "blue", 0.75),
                                        (0.81, "cyan", 0.4), (0.86, "cyan", 0.8), (0.92, "ice", 0.3)])
    return a


def build():
    tileset()
    save_rgb("backgrounds/mars_sky.png", mars_sky(), parallax=0.0, note="static sky, layer 1")
    save("backgrounds/mars_far.png", mars_far(), pivot=[0, 109], parallax=0.2, tiles="horizontal",
         note="bottom-aligned, transparent above the mesas")
    save("backgrounds/mars_near.png", mars_near(), pivot=[0, 89], parallax=0.45, tiles="horizontal",
         note="bottom-aligned, transparent above the rocks")
    save_rgb("backgrounds/space_far.png", space_far(), parallax=0.1, tiles="horizontal+vertical")
    save("backgrounds/space_nebula.png", space_nebula(), pivot=[0, 0], parallax=0.25,
         tiles="horizontal+vertical", note="transparent overlay over space_far")
