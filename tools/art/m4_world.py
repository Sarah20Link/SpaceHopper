"""M4 worlds: Kryo + Verdance tilesets (same layout as Mars), parallax layers, planet hazards,
Ion door and galaxy-map planet markers -> assets/generated/."""
import json

import world as W
from common import *  # noqa: F401,F403

N = 16
MAKE = {"top_0": lambda: W.top(0), "top_1": lambda: W.top(1), "top_2": lambda: W.top(2),
        "fill_0": lambda: W.fill(0), "fill_1": lambda: W.fill(1), "fill_2": lambda: W.fill(2),
        "edge_left": lambda: W.left_face(W.fill(0)), "edge_right": lambda: W.right_face(W.fill(0)),
        "outer_corner_tl": lambda: W.outer("tl"), "outer_corner_tr": lambda: W.outer("tr"),
        "inner_corner_tl": lambda: W.inner("tl"), "inner_corner_tr": lambda: W.inner("tr"),
        "oneway_left": lambda: W.oneway("left"), "oneway_mid": lambda: W.oneway("mid"),
        "oneway_right": lambda: W.oneway("right"), "cave_wall_bg": W.cave_wall}

# Mars ramp role -> planet colour. Same shapes and edges as Mars, so maps can swap tilesets freely.
KRYO = {"ground": dict(red="slate", maroon="indigo", plum="navy", rorange="ice", orange="white",
                       gold="cyan", steel="white", dusk="navy"),
        "cave": dict(dusk="navy", plum="indigo"),
        "oneway": dict(orange="white", rorange="ice", red="cyan", maroon="blue", plum="indigo", steel="white")}
VERD = {"ground": dict(red="teal", maroon="dteal", plum="navy", rorange="emerald", orange="green",
                       gold="pink", steel="gold", dusk="navy"),
        "cave": dict(dusk="navy", plum="dteal"),
        "oneway": dict(orange="green", rorange="emerald", red="maroon", maroon="plum", plum="dusk", steel="gold")}


def _recolor(a, table):
    return remap(a, table, a != T)


def _kryo_detail(name, a):
    if name.startswith("oneway"):                   # icicles under the ice shelf
        for x, ln in ((4, 3), (9, 2), (12, 4)):
            if name == "oneway_left" and x < 2 or name == "oneway_right" and x > 13:
                continue
            a[7:7 + ln, x] = I["cyan"]
            a[7, x] = I["ice"]
            a[7 + ln, x] = I["void"]
            a[7:7 + ln, x - 1][a[7:7 + ln, x - 1] == T] = I["void"]
            a[7:7 + ln, x + 1][a[7:7 + ln, x + 1] == T] = I["void"]
    if name.startswith("fill"):                     # one frozen vein per fill variant, inside 3..12
        y0 = {"fill_0": 11, "fill_1": 3, "fill_2": 7}[name]
        for k in range(5):
            a[y0 + k // 2, 6 + k] = I["blue"]
        a[y0, 6] = I["cyan"]
    return a


def _verd_detail(name, a):
    if name.startswith("top"):                      # grass blades poke into the ragged gap
        v = int(name[-1])
        for x in range(N):
            r = W._RAG[v][x]
            if r >= 1 and (x * 7 + v) % 3 == 0:
                a[r - 1, x] = I["emerald"]
    if name.startswith("fill"):                     # a root thread per variant, inside 3..12
        y0 = {"fill_0": 4, "fill_1": 10, "fill_2": 12}[name]
        for k in range(6):
            a[y0 + (k % 3 == 1), 4 + k] = I["dteal"]
    if name.startswith("oneway"):                   # hanging moss strands under the branch
        for x, ln in ((3, 2), (8, 3), (13, 1)):
            if name == "oneway_left" and x < 2 or name == "oneway_right" and x > 13:
                continue
            a[7:7 + ln, x] = I["teal"]
            a[7 + ln - 1, x] = I["emerald"]
    return a


def tileset(planet, maps, detail):
    atlas = blank(N * 6, N * 3)
    coords = {}
    for r, row in enumerate(W.TILES):
        for c, name in enumerate(row):
            if not name:
                continue
            key = "cave" if name == "cave_wall_bg" else "oneway" if name.startswith("oneway") else "ground"
            a = detail(name, _recolor(MAKE[name](), maps[key]))
            atlas[r * N:(r + 1) * N, c * N:(c + 1) * N] = a
            coords[name] = [c, r]
    rel = f"tiles/tileset_{planet}.png"
    save(rel, atlas, pivot=None, tile_size=[N, N], atlas_json=f"assets/generated/tiles/tileset_{planet}.json",
         note="same layout and coords as tileset_mars")
    with open(os.path.join(GEN, "tiles", f"tileset_{planet}.json"), "w") as fh:
        json.dump({"texture": f"tileset_{planet}.png", "tile_size": [N, N], "coords": coords,
                   "notes": {"layout": "identical to tileset_mars.json",
                             "oneway_*": "collide from above only (one-way collision in Godot)",
                             "cave_wall_bg": "background layer, no collision"}}, fh, indent=2)


# ------------------------------------------------------------------ backgrounds
def _round_profile(w, bumps):
    """Height profile from wrapped circles (cx, r, lift): rounded canopy / snow-drift shapes."""
    xs = np.arange(w)
    h = np.zeros(w)
    for cx, r, lift in bumps:
        d = np.abs(xs - cx)
        d = np.minimum(d, w - d)
        h = np.maximum(h, np.where(d < r, np.sqrt(np.maximum(r * r - d * d, 0)) + lift, 0))
    return np.round(h).astype(int)


def _gas_giant(sc, cx, cy, r):
    yy, xx = np.mgrid[0:H1, 0:W1]
    nx, ny = (xx + 0.5 - cx) / r, (yy + 0.5 - cy) / r
    disk = nx ** 2 + ny ** 2 < 1
    ring = ellipse_field(H1, W1, cx, cy, r * 1.7, r * 0.28)
    band_ring = (ring > 0.9) & (ring < 1.0)
    behind = band_ring & (yy < cy) & disk
    nz = np.sqrt(np.clip(1 - nx ** 2 - ny ** 2, 0, 1))
    d = 0.7 * nx - 0.5 * ny + 0.5 * nz
    lvl = np.digitize(d, (0.0, 0.35, 0.7))
    band = (np.floor((yy - cy + 2.5 * np.sin(xx / 7.0)) / 6) % 3).astype(int)
    ramps = [["navy", "indigo", "blue", "cyan"], ["indigo", "slate", "steel", "ice"], ["navy", "indigo", "slate", "steel"]]
    for b, ramp in enumerate(ramps):
        idx = np.array([I[k] for k in ramp], np.uint8)
        m = disk & (band == b)
        sc[m] = idx[lvl[m]]
    rim_ = disk & ~shift(disk, 1, 0) & (nx > 0.2)
    sc[rim_] = I["ice"]
    front = band_ring & ~behind
    sc[front] = I["steel"]
    sc[front & (ring > 0.96)] = I["slate"]
    sc[front & ~disk & (bayer(H1, W1) < 0.5) & (ring < 0.93)] = I["ice"]


def kryo_sky():
    rng = np.random.default_rng(61)
    sc = np.full((H1, W1), I["navy"], np.uint8)
    yy, xx = np.mgrid[0:H1, 0:W1]
    bz = bayer(H1, W1)
    sc[(1 - yy / 80) > bz] = I["void"]
    sc[((yy - 160) / 110 * 0.5 > bz) & (yy > 160)] = I["indigo"]
    # aurora: a wavy band broken into vertical curtains
    band = np.abs(yy - (66 + 22 * np.sin(2 * np.pi * xx / W1 + 1.0) + 7 * np.sin(2 * np.pi * xx * 3 / W1))) / 40
    streak = pnoise2(W1, H1, 80, 2, rng)
    fld = np.clip(1 - band, 0, 1) * (0.2 + 1.0 * streak) * np.clip((yy - 20) / 40, 0, 1)
    nebula(sc, fld, [(0.3, "dteal", 0.25), (0.4, "dteal", 0.6), (0.48, "teal", 0.5), (0.58, "teal", 1.0),
                     (0.7, "emerald", 0.5), (0.8, "cyan", 0.75)])
    starfield(sc, rng, 460, 210, 0.22)
    _gas_giant(sc, 372, 74, 40)
    return sc


def _peak_profile(w, peaks, rng, rough=2):
    """Sharp wrapped peaks (cx, height, slope) with a little ragged noise: glacier ridges."""
    xs = np.arange(w)
    h = np.zeros(w)
    for cx, ht, sl in peaks:
        d = np.abs(xs - cx)
        d = np.minimum(d, w - d)
        h = np.maximum(h, ht - d * sl)
    h += np.round(rough * np.sin(2 * np.pi * xs * 31 / w + rng.uniform(0, 6.28)))
    return np.maximum(h, 0).astype(int)


def kryo_far():
    w, H = W1, 110
    base = H - 1
    peaks = [(20, 70, 1.3), (70, 50, 1.6), (120, 84, 1.2), (190, 58, 1.5), (250, 76, 1.1), (310, 48, 1.7),
             (360, 88, 1.3), (430, 62, 1.4)]
    h = _peak_profile(w, peaks, np.random.default_rng(11))
    a = blank(w, H)
    for x in range(w):
        if h[x] <= 0:
            continue
        t = base - h[x]
        lit = W._slope(h, x) > 0
        a[t:, x] = I["indigo"] if lit else I["navy"]
        cap = 3 + h[x] // 9                                      # snow caps the peaks
        a[t:t + cap, x] = I["steel"] if lit else I["slate"]
        a[t, x] = I["ice"] if lit else I["steel"]
    bz = bayer(H, w)
    for y in range(base - 66, base, 6):
        row = a[y]
        row[(row == I["navy"]) & (bz[y] < 0.5)] = I["indigo"]
    return a


def kryo_near():
    w, H = W1, 90
    base = H - 1
    peaks = [(30, 34, 0.8), (90, 24, 1.1), (150, 40, 0.7), (215, 22, 1.2), (270, 32, 0.9), (340, 44, 0.6),
             (400, 26, 1.0), (450, 30, 0.9)]
    h = _peak_profile(w, peaks, np.random.default_rng(14), 1)
    a = blank(w, H)
    for x in range(w):
        if h[x] <= 2:
            continue
        t = base - h[x]
        sl = W._slope(h, x)
        a[t:, x] = I["slate"] if sl > 0 else (I["indigo"] if sl < 0 else I["slate"])
        a[t, x] = I["white"] if sl >= 0 else I["steel"]
        a[t + 1, x] = I["ice"] if sl >= 0 else I["slate"]
    for x0 in (60, 182, 300, 377):                               # ice spires sticking out of the drifts
        ht = 18 + (x0 % 13)
        for k in range(ht):
            hw = max(0, 3 - k * 3 // ht)
            y = base - h[x0] - k + 2
            if 0 <= y < H:
                a[y, x0 - hw:x0] = I["cyan"]
                a[y, x0:x0 + hw + 1] = I["blue"]
                a[y, x0 - hw - 1] = I["ice"]
    bz = bayer(H, w)
    for y in range(base - 70, base - 2, 7):
        row = a[y]
        row[(row == I["slate"]) & (bz[y] < 0.75)] = I["indigo"]
    a[base - 1:][a[base - 1:] != T] = I["navy"]
    return a


def verdance_sky():
    rng = np.random.default_rng(71)
    sc = np.full((H1, W1), I["navy"], np.uint8)
    yy, xx = np.mgrid[0:H1, 0:W1]
    bz = bayer(H1, W1)
    sc[(1 - yy / 70) > bz] = I["void"]
    sc[((yy - 120) / 150 * 0.8 > bz) & (yy > 120)] = I["dteal"]
    band = np.abs(yy - (90 - 30 * np.sin(2 * np.pi * xx / W1 + 2.0) + 8 * np.sin(2 * np.pi * xx * 2 / W1))) / 18
    n = pnoise2(W1, H1, 16, 9, rng)
    fld = np.clip(1 - band, 0, 1) * (0.35 + 0.9 * n)
    nebula(sc, fld, [(0.45, "purple", 0.25), (0.58, "purple", 0.5), (0.72, "magenta", 0.25),
                     (0.85, "magenta", 0.5)])
    starfield(sc, rng, 300, 140, 0.2)
    sun = ellipse_field(H1, W1, 70, 62, 13, 13)                  # big pale-gold sun
    sc[sun < 1] = I["gold"]
    sc[sun < 0.8] = I["pgold"]
    sc[(sun < 0.45)] = I["white"]
    sc[(sun >= 1) & (sun < 1.25) & (bz < 0.25)] = I["gold"]
    moon = ellipse_field(H1, W1, 102, 40, 4, 4)
    sc[moon < 1] = I["teal"]
    sc[(moon < 1) & (ellipse_field(H1, W1, 103, 39, 3, 3) < 0.8)] = I["emerald"]
    for _ in range(140):                                          # drifting spores low in the sky
        x, y = int(rng.integers(0, W1)), int(rng.integers(130, H1))
        sc[y, x] = I["pink"] if rng.random() < 0.5 else I["pgold"]
    return sc


def verdance_far():
    w, H = W1, 110
    base = H - 1
    rng = np.random.default_rng(12)
    bumps = [(int(x), int(rng.integers(10, 22)), int(rng.integers(20, 52))) for x in np.arange(0, w, 22)]
    h = _round_profile(w, bumps)
    a = blank(w, H)
    for x in range(w):
        if h[x] <= 0:
            continue
        t = base - h[x]
        lit = W._slope(h, x) > 0
        a[t:, x] = I["dteal"] if lit else I["navy"]
        a[t, x] = I["teal"] if lit else I["dteal"]
    for x0 in (48, 170, 290, 405):                                # tall trunks above the canopy
        top = base - h[x0] - 22
        a[top:base - h[x0] + 2, x0:x0 + 3] = I["navy"]
        crown = mask_ellipse(w, H, (x0 - 10, top - 8, x0 + 13, top + 7))
        a[crown] = I["navy"]
        a[crown & ~shift(crown, 0, -1)] = I["dteal"]
    bz = bayer(H, w)
    for y in range(base - 66, base, 6):
        row = a[y]
        row[(row == I["navy"]) & (bz[y] < 0.5)] = I["dteal"]
    return a


def verdance_near():
    w, H = W1, 90
    base = H - 1
    rng = np.random.default_rng(13)
    bumps = [(int(x), int(rng.integers(8, 16)), int(rng.integers(4, 26))) for x in np.arange(0, w, 16)]
    h = _round_profile(w, bumps)
    a = blank(w, H)
    for x in range(w):
        if h[x] <= 2:
            continue
        t = base - h[x]
        sl = W._slope(h, x)
        a[t:, x] = I["teal"] if sl > 0 else (I["dteal"] if sl < 0 else I["teal"])
        a[t, x] = I["emerald"] if sl >= 0 else I["teal"]
    for x0 in (36, 140, 228, 350, 430):                           # giant buds on stalks
        top = base - h[x0] - 24 - (x0 % 9)
        a[top + 6:base - h[x0] + 1, x0:x0 + 2] = I["dteal"]
        a[top + 6:base - h[x0] + 1, x0 + 1] = I["teal"]
        bud = mask_ellipse(w, H, (x0 - 4, top - 2, x0 + 6, top + 9))
        sphere_shade(a, bud, x0 + 1, top + 4, 5, 6, ["plum", "magenta", "magenta", "pink"])
        a[dilate(bud) & ~bud] = I["void"]
    for x in range(0, w, 3):                                       # pink flowers in the undergrowth
        if (x * 37) % 11 == 0 and h[x] > 4:
            a[base - h[x] + 2, x] = I["pink"]
    bz = bayer(H, w)
    for y in range(base - 70, base - 2, 7):
        row = a[y]
        row[(row == I["teal"]) & (bz[y] < 0.75)] = I["dteal"]
    a[base - 1:][a[base - 1:] != T] = I["navy"]
    return a


# ------------------------------------------------------------------ hazards / props
def thin_ice(f):
    a = blank(N, N)
    a[0, :] = I["white"]
    a[1, :] = I["ice"]
    a[2:5, :] = I["cyan"]
    a[2:5][bayer(3, N) < 0.3] = I["ice"]
    a[5, :] = I["blue"]
    a[6, :] = I["void"]
    for x, y in ((3, 3), (11, 2), (7, 4)):                         # trapped bubbles
        a[y, x] = I["white"]
    cracks = [[], [(8, 0), (7, 1), (7, 2), (8, 3)],
              [(8, 0), (7, 1), (7, 2), (8, 3), (8, 4), (9, 5), (6, 2), (5, 3), (4, 3), (9, 1), (10, 1), (11, 2)],
              []]
    for x, y in cracks[f]:
        a[y, x] = I["navy"]
    if f == 3:                                                    # shattering: chunks drop apart
        out = blank(N, N)
        for x0, x1, dy in ((0, 5, 2), (6, 10, 4), (11, 16, 1)):
            seg = a[0:7, x0:x1].copy()
            seg[:, 0] = I["void"]
            seg[:, -1] = I["void"]
            out[dy:dy + 7, x0:x1] = seg
        for x, y in ((5, 11), (10, 13), (2, 12), (13, 10)):
            out[y, x] = I["ice"]
        a = out
    return a


def water_surface(f):
    a = blank(N, N)
    ph = f * math.pi / 2
    for x in range(N):
        s = 3 + int(round(1.2 * math.sin(2 * math.pi * x / N + ph)))
        a[s:, x] = I["blue"]
        a[s, x] = I["ice"]
        a[s + 1, x] = I["cyan"]
    deep = (bayer(N, N) < np.linspace(0, 0.6, N)[:, None]) & (a == I["blue"])
    a[deep] = I["indigo"]
    for k in range(2):                                            # ice skins drifting on the surface
        x0 = (k * 8 + f * 2) % N
        for dx in range(3):
            x = (x0 + dx) % N
            col = np.where(a[:, x] != T)[0][0]
            a[col, x] = I["white"]
    return a


def water_body(f):
    a = np.full((N, N), I["indigo"], np.uint8)
    bz = bayer(N, N)
    a[bz < 0.25] = I["blue"]
    a[(bz > 0.85)] = I["navy"]
    for x0, y0 in ((3, 0), (11, 8)):                               # frost flecks sinking slowly
        y = (y0 + f * 4) % N
        a[y, x0] = I["ice"]
        a[(y + 1) % N, x0] = I["cyan"]
    return a


def spore_cloud(f):
    n = 32
    a = blank(n, n)
    bz = bayer(n, n)
    th = 2 * math.pi * f / 6
    puffs = [(16 + 4 * math.cos(th), 17 + 2 * math.sin(th), 9 + math.sin(th)),
             (9 + 2 * math.cos(th + 2), 12 + 2 * math.sin(th + 2), 6),
             (23 + 2 * math.cos(th + 4), 13 + 2 * math.sin(th + 4), 6 + math.cos(th)),
             (12 + 2 * math.sin(th), 22, 5), (21, 22 + 1.5 * math.cos(th), 5)]
    fld = np.zeros((n, n))
    for cx, cy, r in puffs:
        fld = np.maximum(fld, 1 - ellipse_field(n, n, cx, cy, r + 2, r + 2))
    a[(fld > 0.0) & (bz < 0.3)] = I["purple"]
    a[(fld > 0.2) & (bz < 0.55)] = I["magenta"]
    a[(fld > 0.45) & (bz < 0.6)] = I["pink"]
    a[(fld > 0.45) & (bz >= 0.6)] = I["magenta"]
    rng = np.random.default_rng(31)
    for _ in range(9):                                            # spores circling, one loop per cycle
        r0, p0 = rng.uniform(4, 12), rng.uniform(0, 6.28)
        x, y = int(16 + r0 * math.cos(p0 + th)), int(16 + 0.8 * r0 * math.sin(p0 + th))
        a[y, x] = I["pgold"]
    return a


def ion_door(f):
    w, h = 16, 48
    a = blank(w, h)
    gap = [0, 0, 9, 18][f]                                        # each panel retracts by gap px
    for y0, y1, sgn in ((5, 24, -1), (24, 43, 1)):
        top, bot = (y0, y1 - gap) if sgn < 0 else (y0 + gap, y1)
        if bot - top <= 0:
            continue
        m = box(w, h, 2, top, 12, bot - top)
        layer(a, m, ["navy", "indigo", "blue", "blue"], (1, 0))
        for y in range(top, bot):
            if (y - (y1 if sgn < 0 else y0)) % 6 == 3:
                a[y, 3:13] = I["indigo"]
        edge = bot - 1 if sgn < 0 else top
        a[edge, 2:14] = I["cyan"]
    if gap < 9:                                                   # the ion lock across the seam
        a[21:27, 5:11] = I["slate"]
        a[22:26, 6:10] = I["navy"]
        lock = I["white"] if f == 1 else I["cyan"]
        a[23:25, 7:9] = lock
        a[22, 7:9] = I["ice"] if f == 1 else I["blue"]
    for y0 in (0, 43):                                            # housings
        a[y0:y0 + 5, :] = I["void"]
        a[y0 + 1:y0 + 4, 1:15] = I["slate"]
        a[y0 + 1, 1:15] = I["steel"]
        a[y0 + 2:y0 + 4, 1:15:3] = I["cyan"]
    a[5:43, 0:2] = I["void"]
    a[5:43, 14:16] = I["void"]
    a[5:43, 1] = I["slate"]
    a[5:43, 14] = I["steel"]
    return a


# ------------------------------------------------------------------ galaxy-map planet markers 24x24
def _planet(ramp, r=9.5, extra=None, seed=0):
    n = 24
    a = blank(n, n)
    disk = mask_ellipse(n, n, (12 - r, 12 - r, 12 + r - 1, 12 + r - 1))
    sphere_shade(a, disk, 12, 12, r, r, ramp)
    if extra:
        extra(a, disk)
    return outline(a)


def _mars(a, disk):
    a[disk & (np.mgrid[0:24, 0:24][0] < 5)] = I["white"]
    for x, y in ((8, 11), (9, 11), (13, 15), (14, 15), (15, 9), (10, 17)):
        a[y, x] = I["maroon"]


def _kryo(a, disk):
    for x, y in ((5, 9), (6, 10), (7, 10), (8, 11), (9, 13), (14, 6), (15, 7), (15, 8), (16, 9), (11, 17), (12, 18)):
        if disk[y, x]:
            a[y, x] = I["white"]


def _verd(a, disk):
    yy, xx = np.mgrid[0:24, 0:24]
    sea = disk & (pnoise2(24, 24, 3, 3, np.random.default_rng(5)) < 0.4)
    a[sea & (a == I["teal"])] = I["dteal"]
    a[sea & (a == I["emerald"])] = I["teal"]
    for y, x0, x1 in ((7, 9, 15), (13, 5, 10), (16, 12, 18)):
        m = disk[y, x0:x1]
        a[y, x0:x1][m] = I["white"]


def phobos():
    n = 24
    a = blank(n, n)
    m = mask_poly(n, n, [(5, 11), (8, 6), (14, 5), (19, 8), (20, 14), (16, 19), (9, 19), (5, 16)])
    sphere_shade(a, m, 13, 12, 8, 7, ["navy", "slate", "steel", "white"])
    for x, y in ((9, 11), (14, 15), (12, 9)):
        a[y, x:x + 2] = I["slate"]
        a[y + 1, x:x + 2] = I["navy"]
    a[2:5, 15] = I["steel"]                                        # relay mast
    a[4, 14:17] = I["slate"]
    a = outline(a)
    a[1, 15] = I["cyan"]
    return a


def build():
    tileset("kryo", KRYO, _kryo_detail)
    tileset("verdance", VERD, _verd_detail)
    for p, sky, far, near in (("kryo", kryo_sky, kryo_far, kryo_near),
                              ("verdance", verdance_sky, verdance_far, verdance_near)):
        save_rgb(f"backgrounds/{p}_sky.png", sky(), parallax=0.0, note="static sky, layer 1")
        save(f"backgrounds/{p}_far.png", far(), pivot=[0, 109], parallax=0.2, tiles="horizontal",
             note="bottom-aligned, transparent above the skyline")
        save(f"backgrounds/{p}_near.png", near(), pivot=[0, 89], parallax=0.45, tiles="horizontal",
             note="bottom-aligned, transparent above the ridge")
    save("hazards/thin_ice.png", [thin_ice(f) for f in range(4)], fps=0, pivot=[8, 8],
         frame_names=["intact", "crack_1", "crack_2", "break"], note="16x16 grid cell; slab is the top 7 px")
    save("hazards/freezing_water_surface.png", [water_surface(f) for f in range(4)], fps=4, pivot=[8, 8],
         tiles="horizontal", note="top row of a pool; animate in sync with freezing_water_body")
    save("hazards/freezing_water_body.png", [water_body(f) for f in range(4)], fps=4, pivot=[8, 8],
         tiles="horizontal+vertical")
    save("hazards/spore_cloud.png", [spore_cloud(f) for f in range(6)], fps=8, pivot=[16, 16], note="loops")
    save("hazards/ion_door.png", [ion_door(f) for f in range(4)], fps=10, pivot=[8, 47],
         frame_names=["closed", "unlock", "opening", "open"], note="play once to open; solid until 'opening'")
    G = dict(pivot=[12, 12], use="galaxy map marker")
    save("ui/galaxy/planet_mars.png", _planet(["maroon", "red", "rorange", "orange"], extra=_mars), **G)
    save("ui/galaxy/planet_phobos.png", phobos(), **G)
    save("ui/galaxy/planet_kryo.png", _planet(["indigo", "blue", "cyan", "ice"], 8.5, _kryo), **G)
    save("ui/galaxy/planet_verdance.png", _planet(["dteal", "teal", "emerald", "green"], 10, _verd), **G)
