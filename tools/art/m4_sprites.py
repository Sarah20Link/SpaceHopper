"""M4 sprites: Hauler hull, Kryo + Verdance enemies, bosses, projectiles and pickups -> assets/generated/."""
from PIL import ImageDraw as _D

from common import *  # noqa: F401,F403


def thick(w, h, pts, width):
    """Mask of a polyline with round joints."""
    m = Image.new("1", (w, h), 0)
    _D.Draw(m).line(pts, fill=1, width=width, joint="curve")
    return np.array(m, bool)


def bez(p0, p1, p2, t):
    return ((1 - t) ** 2 * p0[0] + 2 * (1 - t) * t * p1[0] + t * t * p2[0],
            (1 - t) ** 2 * p0[1] + 2 * (1 - t) * t * p1[1] + t * t * p2[1])


def dot(a, x, y, c):
    x, y = int(round(x)), int(round(y))
    if 0 <= y < a.shape[0] and 0 <= x < a.shape[1]:
        a[y, x] = I[c]


def sparks(a, pts):
    for x, y in pts:
        dot(a, x, y, "white")


# ------------------------------------------------------------------ hull 2 "Hauler" 48x32 (faces right)
HULL = ["slate", "steel", "white", "white"]       # light hull, same as the scout, so paint tint reads


def hauler(f, parked=False):
    w, h = 48, 32
    body = mask_poly(w, h, [(12, 9), (33, 8), (39, 9), (43, 12), (45, 16), (44, 19), (39, 22), (12, 22)])
    canopy = mask_poly(w, h, [(32, 9), (34, 6), (39, 6), (42, 9), (43, 12), (35, 11)])
    fin = mask_poly(w, h, [(12, 9), (14, 4), (18, 4), (22, 9)])
    pod = mask_poly(w, h, [(16, 21), (37, 21), (35, 25), (18, 25)])
    nozzles = box(w, h, 8, 9, 5, 5) | box(w, h, 8, 17, 5, 5)
    stripe = mask_poly(w, h, [(12, 15), (40, 14), (44, 15), (41, 16), (12, 16)]) & body
    legs = np.zeros((h, w), bool)
    if parked:
        for x0 in (20, 32):
            legs |= box(w, h, x0, 25, 2, 3)
            legs |= box(w, h, x0 - 3, 27, 8, 2)
    sil = body | canopy | fin | pod | nozzles | legs
    a = blank(w, h)
    layer(a, legs, ["navy", "slate", "slate", "steel"], (0, -1))
    shade(a, body, HULL, (0, -1), (0.12, 0.45, 0.8))
    shade(a, fin, ["indigo", "blue", "blue", "cyan"], (1, -1))
    shade(a, pod, ["indigo", "slate", "steel", "steel"], (0, -1))
    shade(a, nozzles, ["void", "navy", "slate", "steel"], (0, -1))
    a[stripe] = I["rorange"]
    a[stripe & ~shift(stripe, 0, -1)] = I["orange"]
    shade(a, canopy, ["indigo", "blue", "cyan", "ice"], (1, -1))
    rim(a, body & ~canopy, sil, "pgold", 0.35)
    rim(a, fin, sil, "cyan", 0.0)
    for x in (22, 29):                               # cargo bay door seams
        a[17:22, x] = I["slate"]
    a[19, 14:38] = I["slate"]
    for x in range(19, 35, 4):                        # hazard stripes on the pod
        a[23, x:x + 2] = I["gold"]
    a[8, 38] = I["white"]
    a[12:14, 15] = I["slate"]
    a = outline(a)
    hot = ("maroon", "rorange") if parked else ("gold", "pgold")
    for y0 in (10, 18):                               # emissive nozzles, no outline
        a[y0:y0 + 3, 9] = I[hot[0]]
        a[y0 + 1, 9] = I[hot[1]]
    a[4, 15] = I["pgold"] if f in (0, 1) or parked else I["maroon"]
    a[25, 36] = I["cyan"]
    if parked:
        return a
    L = [6, 5, 7, 5][f]
    fx = blank(w, h)
    for cy in (11.5, 19.5):
        for k, half, tip in (("rorange", 2, 0), ("orange", 1.5, 1), ("gold", 1, 2), ("white", 0.5, 4)):
            ln = L - tip
            if ln > 0:
                fx[mask_poly(w, h, [(8, cy - half), (8, cy + half), (8 - ln, cy)])] = I[k]
    for x, y in [[(2, 11), (3, 20)], [(1, 19)], [(0, 12), (2, 18)], [(3, 10), (1, 20)]][f]:
        if fx[y, x] == T:
            fx[y, x] = I["gold"]
    paste(a, fx, 0, 0)
    return a


# ------------------------------------------------------------------ Kryo enemies (32x32, face left)
def ice_beetle(f, hurt=False):
    w = h = 32
    a = blank(w, h)
    paddle = [0, 1, 2, 1][f] if not hurt else 0
    for hx in (14, 22):                                            # far legs
        m = thick(w, h, [(hx, 24), (hx - 2 + paddle, 28)], 2)
        layer(a, m, ["void", "navy", "indigo", "indigo"], (0, -1))
    shell = mask_ellipse(w, h, (6, 12, 30, 27))
    belly = shell & mask_ellipse(w, h, (4, 21, 32, 34))
    plate = box(w, h, 5, 26, 24, 2)                                # flat sled plate it slides on
    head = mask_ellipse(w, h, (1, 17, 11, 26))
    crystals = np.zeros((h, w), bool)
    for x0, ht, lean in ((12, 6, 1), (18, 9, 2), (24, 5, 2)):
        crystals |= mask_poly(w, h, [(x0 - 2, 15), (x0 + 2, 14), (x0 + lean + 1, 14 - ht), (x0 + lean - 1, 14 - ht)])
    layer(a, plate, ["navy", "slate", "steel", "steel"], (0, -1))
    sphere_shade(a, shell & ~belly, 19, 18, 12, 8, ["indigo", "blue", "cyan", "ice"])
    sphere_shade(a, belly, 19, 18, 12, 8, ["navy", "indigo", "indigo", "blue"])
    shade(a, crystals, ["blue", "cyan", "ice", "white"], (1, -1))
    for x in (16, 23):
        col = shell[:, x] & ~belly[:, x]
        a[col, x] = I["indigo"]
    sphere_shade(a, head, 6, 20, 5, 5, ["navy", "indigo", "blue", "blue"])
    for hx in (10, 18, 25):                                        # near legs, short paddles
        m = thick(w, h, [(hx, 23), (hx - 1 - paddle, 27)], 2)
        layer(a, m, ["navy", "indigo", "slate", "slate"], (0, -1))
    sil = a != T
    rim(a, shell & ~belly & ~head, sil, "white", 0.5)
    a = outline(a)
    if hurt:
        a[20, 3:7] = I["void"]
        sparks(a, [(9, 8), (6, 11), (27, 5), (30, 10)])
    else:
        a[18:21, 3:6] = I["white"]
        a[19:21, 3:5] = I["magenta"]
        a[19, 3] = I["void"]
        a[18, 5] = I["ice"]
    a[24, 0:2] = I["steel"]                                        # mandible
    a[[16, 14, 15, 12][f], 22] = I["white"]                         # glint slides along the shell
    for k, (x, y) in enumerate(((29, 27), (30, 26), (31, 28), (28, 29))):   # ice spray behind
        if (k + f) % 3 != 0 and not hurt:
            dot(a, x, y, "ice" if k % 2 else "white")
    return a


def frost_drone(f, hurt=False):
    w = h = 32
    dy = [0, -1, -2, -1][f]
    fin = [0, 1, 2, 1][f]
    a = blank(w, h)
    fins = [[(18, 10), (26, 2), (29, 4), (22, 12)], [(18, 11), (28, 7), (30, 10), (22, 13)],
            [(18, 12), (28, 14), (26, 17), (22, 14)]]
    wing = mask_poly(w, h, [(x, y + dy) for x, y in fins[fin]])
    a[wing] = I["ice"]
    a[wing & ~shift(wing, 0, 1)] = I["cyan"]
    a[wing & ~shift(wing, -1, 0)] = I["cyan"]
    cx, cy = 16, 15 + dy
    core = mask_poly(w, h, [(cx, cy - 11), (cx + 8, cy), (cx, cy + 11), (cx - 8, cy)])
    yy, xx = np.mgrid[0:h, 0:w]
    for (sx, sy), c in (((-1, -1), "cyan"), ((1, -1), "ice"), ((-1, 1), "indigo"), ((1, 1), "blue")):
        m = core & ((xx - cx + 0.5) * sx > 0) & ((yy - cy + 0.5) * sy > 0)
        a[m] = I[c]
    a[cy - 10:cy, cx] = I["white"]
    a[cy, cx - 7:cx + 8][core[cy, cx - 7:cx + 8]] = I["blue"]
    for k in range(2):                                             # orbiting shards
        ang = f * math.pi / 2 + k * math.pi
        sx_, sy_ = int(round(cx + 13 * math.cos(ang))), int(round(cy + 5 * math.sin(ang)))
        if 0 <= sy_ < h - 1 and 0 <= sx_ < w - 1:
            a[sy_:sy_ + 2, sx_:sx_ + 2] = I["ice"]
            a[sy_, sx_] = I["white"]
    a = outline(a)
    eye = mask_ellipse(w, h, (8, cy - 3, 14, cy + 3))
    a[eye] = I["void"]
    inner = mask_ellipse(w, h, (9, cy - 2, 13, cy + 2))
    if hurt:
        a[inner] = I["indigo"]
        a[cy, 9:13] = I["void"]
        for x, y in ((18, cy - 4), (19, cy - 3), (19, cy - 2), (20, cy - 1)):
            a[y, x] = I["navy"]
        sparks(a, [(4, 4), (26, 22), (30, 18), (2, 20)])
    else:
        a[inner] = I["white"]
        a[cy - 1:cy + 1, 9:11] = I["magenta"]
        a[cy - 1, 9] = I["pink"]
        a[cy - 2, 12] = I["ice"]
    for k in range(3):                                             # frost dripping from the tip
        y = cy + 13 + ((k * 3 + f) % 5)
        dot(a, cx + (k - 1), y, ["ice", "cyan", "white"][k])
    return a


# ------------------------------------------------------------------ Verdance enemies (32x32, face left)
def spitter(state, f=0):
    w = h = 32
    sway, hx, puff, mouth = 0, 0, 0, 0.3
    if state == "idle":
        sway = [0, 1, 0, -1][f]
    elif state == "spit":
        hx, puff, mouth = (2, 1, 0.1) if f == 0 else (-2, 0, 1.0)
    elif state == "hurt":
        hx, mouth = 2, 0.2
    a = blank(w, h)
    for pts in ([(16, 30), (9, 25), (3, 27), (10, 30)], [(16, 30), (24, 24), (30, 26), (22, 30)]):
        m = mask_poly(w, h, pts)
        layer(a, m, ["dteal", "teal", "emerald", "green"], (1, -1))
        mid = thick(w, h, [pts[0], ((pts[1][0] + pts[2][0]) // 2, (pts[1][1] + pts[2][1]) // 2 + 1)], 1) & m
        a[mid] = I["dteal"]
    hc = (13 + sway + hx, 11 + (2 if state == "hurt" else 0))
    stem = thick(w, h, [(16, 31), (17, 24), (hc[0] + 3, hc[1] + 4)], 3)
    layer(a, stem, ["dteal", "teal", "emerald", "emerald"], (1, -1))
    crown = np.zeros((h, w), bool)
    for dx, dy_, tx, ty in ((3, -4, 8, -9), (5, -2, 11, -5), (6, 1, 11, 0)):
        crown |= mask_poly(w, h, [(hc[0] + dx - 1, hc[1] + dy_), (hc[0] + dx + 1, hc[1] + dy_ + 2),
                                  (hc[0] + tx, hc[1] + ty)])
    layer(a, crown, ["dteal", "teal", "emerald", "green"], (1, -1))
    rx, ry = 7 + puff, 6 + puff
    head = mask_ellipse(w, h, (hc[0] - rx, hc[1] - ry, hc[0] + rx, hc[1] + ry))
    sphere_shade(a, head, hc[0] + 1, hc[1], rx, ry, ["plum", "magenta", "magenta", "pink"])
    for x, y in ((3, -3), (1, 3), (4, 2)):                         # gold freckles
        dot(a, hc[0] + x, hc[1] + y, "gold")
    sil = a != T
    rim(a, head, sil, "pink", 0.5)
    lip_rx, lip_ry = 2 + 2 * mouth, 1 + 3 * mouth
    mx = hc[0] - rx + 1
    lip = mask_ellipse(w, h, (mx - lip_rx - 1, hc[1] - lip_ry - 1, mx + lip_rx + 1, hc[1] + lip_ry + 1))
    layer(a, lip, ["maroon", "rorange", "orange", "gold"], (1, -1))
    a = outline(a)
    hole = mask_ellipse(w, h, (mx - lip_rx, hc[1] - lip_ry, mx + lip_rx, hc[1] + lip_ry))
    a[hole] = I["void"]
    if mouth > 0.5:
        a[hc[1], max(0, int(mx - lip_rx) + 1):int(mx)] = I["dusk"]
    ex, ey = hc[0] - 1, hc[1] - 3                                  # single eye above the mouth
    if state == "hurt":
        a[ey, ex - 1:ex + 2] = I["void"]
        sparks(a, [(4, 3), (22, 2), (27, 9), (2, 14)])
    else:
        a[ey - 1:ey + 1, ex - 1:ex + 1] = I["white"]
        a[ey, ex - 1] = I["void"]
    if state == "spit" and f == 1:                                 # spore burst leaving the mouth
        for x, y, c in ((1, hc[1] - 1, "pink"), (0, hc[1] + 1, "pgold"), (2, hc[1] + 2, "magenta")):
            dot(a, x, y, c)
    return a


HOP = [  # body cx, cy, rx, ry, hind foot, knee bend, front foot
    (15, 22, 10, 6, (25, 29), (0.4, -1.0), (7, 29)),   # crouch
    (15, 15, 9, 7, (25, 30), (1, -0.2), (8, 29)),      # launch
    (15, 11, 9, 7, (24, 16), (1, -1.4), (8, 18)),      # air
    (15, 23, 11, 5, (27, 29), (0.5, -1.0), (5, 29)),   # land (squash)
]


def hopper(f, hurt=False):
    w = h = 32
    cx, cy, rx, ry, hfoot, bend, ffoot = HOP[f]
    if hurt:
        cx, cy, rx, ry, hfoot, bend, ffoot = 16, 21, 10, 6, (26, 29), (1, -1.2), (6, 29)
    a = blank(w, h)
    m, _, _ = limb(w, h, (cx + 3, cy + 2), (hfoot[0] - 2, hfoot[1]), 15, bend, 2)  # far hind leg
    layer(a, m, ["void", "dusk", "plum", "plum"], (0, -1))
    shell = mask_ellipse(w, h, (cx - rx, cy - ry, cx + rx, cy + ry))
    belly = shell & mask_ellipse(w, h, (cx - rx - 2, cy + 1, cx + rx + 2, cy + ry + 8))
    head = mask_ellipse(w, h, (cx - rx - 5, cy - 2, cx - rx + 4, cy + 6))
    sphere_shade(a, shell & ~belly, cx + 1, cy - 1, rx, ry, ["maroon", "rorange", "orange", "gold"])
    sphere_shade(a, belly, cx + 1, cy - 1, rx, ry, ["dusk", "plum", "plum", "maroon"])
    for sx, sy in ((-3, -3), (3, -4), (5, 0), (-1, 1)):            # dark spots
        dot(a, cx + sx, cy + sy, "maroon")
        dot(a, cx + sx + 1, cy + sy, "maroon")
    seam = shell & ~belly & (np.abs(np.mgrid[0:h, 0:w][1] - cx - 1) < 0.6)
    a[seam] = I["plum"]
    sphere_shade(a, head, cx - rx, cy + 2, 4.5, 4, ["void", "navy", "indigo", "slate"])
    m = thick(w, h, [(cx - rx + 1, cy + 4), ffoot], 2)              # front leg
    layer(a, m, ["void", "navy", "indigo", "indigo"], (0, -1))
    m, _, ft = limb(w, h, (cx + 5, cy + 1), hfoot, 19, bend, 3)    # near hind leg (the spring)
    layer(a, m, ["void", "navy", "indigo", "slate"], (1, -1))
    a[box(w, h, ft[0] - 2, ft[1] - 1, 4, 2)] = I["indigo"]
    sil = a != T
    rim(a, shell & ~belly, sil, "pgold", 0.4)
    a = outline(a)
    ex, ey = cx - rx - 2, cy + 1
    if hurt:
        a[ey, ex - 1:ex + 2] = I["void"]
        sparks(a, [(6, 6), (26, 4), (29, 12), (3, 12)])
    else:
        a[ey - 1:ey + 2, ex - 1:ex + 2] = I["white"]
        a[ey:ey + 2, ex - 1:ex + 1] = I["magenta"]
        a[ey, ex - 1] = I["void"]
    for k in range(3):                                             # antennae
        dot(a, ex - 1 - k, ey - 3 - k, "navy")
    if f == 3 and not hurt:                                        # landing dust
        for x, y in ((2, 30), (4, 29), (29, 30), (31, 29)):
            dot(a, x, y, "steel")
    return a


# ------------------------------------------------------------------ Glacier Maw 64x64 (faces left)
MW = 64
HIDE = [["navy", "indigo", "slate", "steel"], ["navy", "indigo", "slate", "slate"]]
CRYST = ["blue", "cyan", "ice", "white"]


def maw(state, f):
    w = h = MW
    sink, hx, hy, op, eye = 0, 0, 0, 0.3, "magenta"
    if state == "idle":
        hy, op = [0, 0, 1, 1][f], [0.25, 0.3, 0.35, 0.3][f]
    elif state == "telegraph":
        hx, hy, op, eye = 4, -4 - f, 0.75, ["magenta", "white"][f]
    elif state == "attack":
        hx, hy, op = [-3, -6, -6, -3][f], [2, 4, 4, 2][f], 1.0
    elif state == "hurt":
        hx, hy, op, eye = 3, -2, 0.45, "white"
    elif state == "burrow":
        sink, hx, op = [6, 16, 28, 40][f], 2, 0.1
    a = blank(w, h)
    B, C, H = (44, 74 + sink), (40 + hx * 0.4, 36 + hy * 0.5 + sink), (25 + hx, 23 + hy + sink)
    body = np.zeros((h, w), bool)
    n = 9
    for k in range(n):
        t = k / (n - 1) * 0.86
        px, py = bez(B, C, H, t)
        r = 12 - 1.5 * t
        m = mask_ellipse(w, h, (px - r, py - r, px + r, py + r))
        sphere_shade(a, m, px, py, r, r, HIDE[k % 2])
        a[dilate(m) & ~m & body] = I["navy"]                      # ring seams between segments
        if k in (2, 4, 6):                                        # ice growing out of the back
            ln = [12, 10, 8][k // 2 - 1]
            sh = mask_poly(w, h, [(px + r - 5, py - 3), (px + r - 1, py + 1), (px + r + ln * 0.6, py - ln)])
            a[sh] = T
            shade(a, sh, CRYST, (1, -1))
            m |= sh
        body |= m
    cx, cy = H
    head = mask_ellipse(w, h, (cx - 15, cy - 12, cx + 13, cy + 12))
    sphere_shade(a, head, cx + 2, cy - 2, 15, 13, HIDE[0])
    a[dilate(head) & ~head & body] = I["navy"]
    brow = np.zeros((h, w), bool)
    for bx, ln, lean in ((-6, 8, -1), (0, 11, 1), (6, 7, 3)):
        brow |= mask_poly(w, h, [(cx + bx - 2, cy - 9), (cx + bx + 2, cy - 10), (cx + bx + lean, cy - 10 - ln)])
    shade(a, brow, CRYST, (1, -1))
    mx, my = cx - 11, cy + 3
    rx, ry = 3 + 5 * op, 2 + 7 * op
    lip = mask_ellipse(w, h, (mx - rx - 2, my - ry - 2, mx + rx + 2, my + ry + 2))
    shade(a, lip, ["slate", "steel", "white", "white"], (1, -1))
    mound = mask_ellipse(w, h, (18, 55, 66, 75))
    chunks = mask_poly(w, h, [(20, 60), (25, 55), (29, 59)]) | mask_poly(w, h, [(56, 58), (60, 52), (63, 58)])
    sil = a != T
    rim(a, body & ~head, sil, "ice", 0.55)
    a[mound] = T
    shade(a, mound, ["slate", "steel", "white", "white"], (0, -1), (0.1, 0.3, 0.6))
    shade(a, chunks, CRYST, (1, -1))
    a = outline(a)
    hole = mask_ellipse(w, h, (mx - rx, my - ry, mx + rx, my + ry)) & ~mound
    a[hole] = I["void"]
    throat = mask_ellipse(w, h, (mx - rx * 0.5 + 1, my - ry * 0.5, mx + rx * 0.5 + 1, my + ry * 0.5)) & hole
    a[throat] = I["dusk"]
    for k in range(10):                                           # ring of ice teeth pointing inward
        ang = 2 * math.pi * k / 10
        tx, ty = mx + (rx - 0.5) * math.cos(ang), my + (ry - 0.5) * math.sin(ang)
        if hole[min(h - 1, max(0, int(ty))), min(w - 1, max(0, int(tx)))]:
            dot(a, tx, ty, "white")
            if op > 0.5:
                dot(a, tx - math.cos(ang), ty - math.sin(ang), "ice")
    for ex, ey in ((-5, -5), (-1, -7), (3, -6)):                    # three small eyes
        x, y = int(cx + ex), int(cy + ey)
        if 0 <= y < h and not mound[y, x]:
            a[y, x:x + 2] = I[eye]
            a[y - 1, x:x + 2] = I["void"] if eye != "white" else I["ice"]
    rng = np.random.default_rng(40 + f + {"idle": 0, "telegraph": 10, "attack": 20, "hurt": 30, "burrow": 40}[state])
    if state == "idle":                                           # frosty breath
        for k in range(3):
            dot(a, mx - rx - 3 - k * 2 - f, my - 1 + (k + f) % 3, "ice" if k % 2 else "steel")
    if state in ("telegraph", "attack"):                          # ice shards thrown up for the spike rain
        for _ in range(4 + 3 * f if state == "telegraph" else 6):
            x, y = int(rng.integers(4, 60)), int(rng.integers(0, 14))
            if a[y, x] == T:
                a[y, x] = I["white"]
                dot(a, x, y + 1, "cyan")
    if state == "burrow":                                          # snow thrown out of the hole
        for _ in range(6 + 2 * f):
            x, y = int(rng.integers(14, 62)), int(rng.integers(40, 56))
            if a[y, x] == T:
                a[y, x] = I["white" if rng.random() < 0.5 else "steel"]
    if state == "hurt":
        for x, y in ((cx + 4, cy - 2), (cx + 5, cy - 1), (cx + 5, cy), (cx + 6, cy + 1)):
            dot(a, x, y, "void")
        sparks(a, [(4, 6), (50, 4), (62, 20), (2, 40)])
    return a


def ice_spike(f):
    a = blank(8, 16)
    m = mask_poly(8, 16, [(1, 0), (6, 0), (4, 14), (3, 14)])
    shade(a, m, CRYST, (1, 0))
    a = outline(a)
    a[0, 1:7] = I["ice"]
    a[2 + f * 4:4 + f * 4, 4] = I["white"]
    return a


# ------------------------------------------------------------------ Bloom Tyrant 64x64 (faces left)
PETAL = ["purple", "magenta", "pink", "pink"]
PETAL_BACK = ["dusk", "purple", "magenta", "magenta"]
LEAF = ["dteal", "teal", "emerald", "green"]


def _petals(a, c, L, wid, ang0, ramp, n=6, squash=0.7):
    w, h = a.shape[1], a.shape[0]
    for k in range(n):
        t = ang0 + 2 * math.pi * k / n
        dx, dy = math.cos(t) * squash, math.sin(t)
        px, py = -dy, dx
        tip = (c[0] + dx * L, c[1] + dy * L)
        mid = (c[0] + dx * L * 0.55, c[1] + dy * L * 0.55)
        m = mask_poly(w, h, [c, (mid[0] + px * wid, mid[1] + py * wid), tip, (mid[0] - px * wid, mid[1] - py * wid)])
        a[m] = T
        shade(a, m, ramp, (1, -1))
        a[dilate(m) & ~m & (a != T) & (a != I["void"])] = I["void"]


def tyrant(state, f):
    w = h = MW
    hx, hy, op, vine = 0, 0, 0.85, None
    if state == "idle":
        hx, hy = [0, 1, 0, -1][f], [0, 0, 1, 1][f]
    elif state == "telegraph":
        hx, hy, op = 3, -2, 0.45
    elif state == "volley":
        hx, hy, op = -1, -3, 1.0
    elif state == "sweep":
        hx, hy = -3, 3
        vine = [(56, 18), (22, 6), (2, 44), (0, 60)][f]
    elif state == "hurt":
        hx, hy, op = 2, 5, 0.6
    a = blank(w, h)
    for ex in (14, 24, 46, 56):                                     # roots spreading on the ground
        m = thick(w, h, [(36, 58), ((36 + ex) // 2, 61), (ex, 63)], 3)
        layer(a, m, ["dusk", "plum", "maroon", "maroon"], (0, -1))
    if vine and vine[0] > 30:                                       # vine raised behind the body
        m = thick(w, h, [(36, 52), (46, 40), vine], 4)
        layer(a, m, LEAF, (1, -1))
    c = (22 + hx, 21 + hy)
    stem = thick(w, h, [(36, 56), (41, 40), (c[0] + 8, c[1] + 6)], 6)
    layer(a, stem, LEAF, (1, -1))
    for base, tip, side in (((40, 42), (60, 32), (52, 44)), ((38, 50), (14, 50), (26, 56))):
        m = mask_poly(w, h, [base, side, tip, ((base[0] + tip[0]) // 2, (base[1] + tip[1]) // 2 - 4)])
        layer(a, m, LEAF, (1, -1))
        a[thick(w, h, [base, tip], 1) & m] = I["dteal"]
    bulb = mask_ellipse(w, h, (26, 49, 47, 63))
    sphere_shade(a, bulb, 38, 54, 11, 7, ["dteal", "teal", "teal", "emerald"])
    for x, y in ((31, 55), (36, 52), (42, 56), (39, 59)):
        dot(a, x, y, "pink")
    _petals(a, c, 7 + 12 * op, 3.5, math.pi / 6, PETAL_BACK)
    _petals(a, c, 6 + 10 * op, 3.5, 0, PETAL)
    for tx in (-3, 4):                                              # tendrils hanging under the bloom
        m = thick(w, h, [(c[0] + tx, c[1] + 6), (c[0] + tx - 2, c[1] + 12), (c[0] + tx + 1, c[1] + 16)], 1)
        a[m & (a == T)] = I["teal"]
    if vine and vine[0] <= 30:                                      # vine lashing in front
        m = thick(w, h, [(34, 54), (24 if vine[1] > 30 else 30, 30 if vine[1] > 30 else 14), vine], 4)
        a[m] = T
        layer(a, m, LEAF, (1, -1))
        for k in range(1, 5):
            px, py = bez((34, 54), (24 if vine[1] > 30 else 30, 30 if vine[1] > 30 else 14), vine, k / 5)
            dot(a, px, py - 2, "pink")
    core = mask_ellipse(w, h, (c[0] - 4, c[1] - 6, c[0] + 4, c[1] + 6))
    a[core] = T
    sphere_shade(a, core, c[0] + 1, c[1] - 1, 4.5, 6, ["maroon", "orange", "gold", "pgold"])
    sil = a != T
    rim(a, stem, sil, "green", 0.6)
    a = outline(a)
    pores = ((-2, -3), (1, -2), (-1, 1), (2, 2), (0, 4), (-2, 3))
    hot = state == "telegraph" and f == 1
    for px, py in pores:
        dot(a, c[0] + px, c[1] + py, "white" if hot else "plum")
    if state == "volley":                                           # spores fired up and forward
        for k in range(4):
            r = 10 + f * 5 + k * 3
            ang = math.pi + 0.4 + k * 0.35
            x, y = c[0] + r * math.cos(ang) * 0.9, c[1] + r * math.sin(ang) * 0.6
            dot(a, x, y, "pink")
            dot(a, x + 1, y, "magenta")
            dot(a, x, y - 1, "pgold")
    if state == "hurt":
        sparks(a, [(6, 6), (40, 6), (60, 22), (4, 30)])
    return a


def spore(f):
    a = blank(8, 8)
    m = mask_ellipse(8, 8, (1, 1, 6, 6))
    sphere_shade(a, m, 4, 4, 3, 3, ["purple", "magenta", "pink", "pink"])
    a = outline(a)
    for x, y in (((3, 3), (5, 4)) if f == 0 else ((4, 3), (3, 5))):
        a[y, x] = I["pgold"]
    return a


def vine_sweep(f):
    w, h = 96, 16
    ln = [32, 64, 96, 96][f]
    ph = [0, 0, 0, 1.6][f]
    a = blank(w, h)
    pts = [(w - 1 - k, 9 + 2.5 * math.sin(k / 7 + ph)) for k in range(0, ln, 2)]
    m = thick(w, h, pts, 4)
    layer(a, m, LEAF, (0, -1))
    for k in range(6, ln - 2, 9):                                   # thorns and leaves along the vine
        x = w - 1 - k
        y = int(round(9 + 2.5 * math.sin(k / 7 + ph)))
        if (k // 9) % 2:
            a[y - 4:y - 2, x] = I["pink"]
            a[y - 3, x - 1] = I["magenta"]
        else:
            leaf = mask_poly(w, h, [(x, y + 1), (x - 4, y + 5), (x - 1, y + 4)])
            a[leaf & (a == T)] = I["emerald"]
    a = outline(a)
    tip = w - ln
    if tip < w:
        dot(a, tip + 1, int(round(9 + 2.5 * math.sin((ln - 2) / 7 + ph))), "pink")
    return a


# ------------------------------------------------------------------ pickups and icons
def ore_ice(f):
    n = 12
    a = blank(n, n)
    for pts in ([(5, 1), (7, 1), (8, 3), (8, 10), (4, 10), (4, 3)], [(1, 6), (3, 5), (4, 6), (4, 10), (1, 10)],
                [(8, 5), (10, 4), (11, 6), (10, 10), (8, 10)]):
        m = mask_poly(n, n, pts)
        shade(a, m, CRYST, (1, -1))
    a[3:8, 6] = I["white"]
    a = outline(a)
    if f == 1:
        a[0:3, 9] = I["white"]
        a[1, 8:11] = I["white"]
    return a


def ore_bio(f):
    n = 12
    m = mask_ellipse(n, n, (2, 3, 9, 10))
    a = icon(n, m, LEAF)
    for x, y in ((4, 7), (7, 5), (6, 8)):
        a[y, x] = I["magenta"]
    a[1:4, 6] = I["emerald"]
    a[1, 7] = I["green"]
    a = outline(a)
    if f == 1:
        a[1:4, 2] = I["white"]
        a[2, 1:4] = I["white"]
    return a


def _module(glyph, f):
    n = 16
    case = mask_poly(n, n, [(3, 1), (12, 1), (14, 3), (14, 12), (12, 14), (3, 14), (1, 12), (1, 3)])
    a = icon(n, case, ["slate", "steel", "white", "white"])
    a[3:13, 3:13] = I["navy"]
    glyph(a, f)
    a = outline(a)
    br = "cyan" if f == 0 else "ice"
    for x, y in [(2, 2), (3, 2), (2, 3), (13, 2), (12, 2), (13, 3), (2, 13), (3, 13), (2, 12),
                 (13, 13), (12, 13), (13, 12)]:
        a[y, x] = I[br]
    if f == 1:
        a[0, 15] = I["white"]
    return a


def _key(a, f):
    ring = mask_ellipse(16, 16, (4, 3, 9, 8)) & ~mask_ellipse(16, 16, (6, 5, 7, 6))
    shaft = box(16, 16, 8, 7, 2, 2) | box(16, 16, 9, 8, 2, 4) | box(16, 16, 11, 10, 1, 1) | box(16, 16, 11, 12, 1, 1)
    shade(a, ring | shaft, ["blue", "cyan", "cyan", "ice"], (1, -1))
    a[5:7, 6:8] = I["navy"]
    a[4, 6] = I["white"] if f else I["ice"]


def _filter(a, f):
    disk = mask_ellipse(16, 16, (3, 3, 12, 12))
    shade(a, disk, LEAF, (1, -1))
    for k in (5, 8, 11):
        a[3:13, k][disk[3:13, k]] = I["dteal"]
    a[7:9, 7:9] = I["pink"] if f == 0 else I["pgold"]


def i_ice():
    a = blank(16, 16)
    for pts in ([(7, 1), (9, 1), (10, 4), (10, 14), (6, 14), (6, 4)], [(2, 8), (4, 7), (5, 8), (5, 14), (2, 14)],
                [(11, 6), (13, 5), (14, 7), (13, 14), (11, 14)]):
        shade(a, mask_poly(16, 16, pts), CRYST, (1, -1))
    a[3:11, 8] = I["white"]
    return outline(a)


def i_bio():
    a = icon(16, mask_ellipse(16, 16, (3, 5, 12, 14)), LEAF)
    for x, y in ((5, 10), (9, 8), (8, 12)):
        a[y, x] = I["magenta"]
    a[2:6, 8] = I["emerald"]
    a[2, 9:11] = I["green"]
    return outline(a)


def build():
    save("ship/ship_hauler.png", [hauler(f) for f in range(4)], fps=10, pivot=[24, 16], faces="right",
         note="hull 2; same frame size, pivot and light hull as ship_player (paint tint)")
    save("ship/ship_hauler_parked.png", hauler(0, parked=True), pivot=[24, 29], faces="right",
         note="pivot = bottom of the landing skids; stands on landing_pad")
    E = dict(faces="left")
    G, F = dict(pivot=[16, 31], **E), dict(pivot=[16, 16], **E)
    save("enemies/ice_beetle_walk.png", [ice_beetle(f) for f in range(4)], fps=8, note="slides on its plate", **G)
    save("enemies/ice_beetle_hurt.png", ice_beetle(0, hurt=True), **G)
    save("enemies/frost_drone.png", [frost_drone(f) for f in range(4)], fps=8, **F)
    save("enemies/frost_drone_hurt.png", frost_drone(0, hurt=True), **F)
    save("enemies/spitter_idle.png", [spitter("idle", f) for f in range(4)], fps=6, muzzle=[1, 11], **G)
    save("enemies/spitter_spit.png", [spitter("spit", f) for f in range(2)], fps=6, frame_names=["inhale", "spit"],
         muzzle=[1, 11], **G)
    save("enemies/spitter_hurt.png", spitter("hurt"), **G)
    save("enemies/hopper_hop.png", [hopper(f) for f in range(4)], fps=8,
         frame_names=["crouch", "launch", "air", "land"], **G)
    save("enemies/hopper_hurt.png", hopper(0, hurt=True), **G)
    B = dict(pivot=[32, 63], **E)
    save("boss/glacier_maw_idle.png", [maw("idle", f) for f in range(4)], fps=6, **B)
    save("boss/glacier_maw_telegraph.png", [maw("telegraph", f) for f in range(2)], fps=6, **B)
    save("boss/glacier_maw_attack.png", [maw("attack", f) for f in range(4)], fps=12, **B)
    save("boss/glacier_maw_hurt.png", maw("hurt", 0), **B)
    save("boss/glacier_maw_burrow.png", [maw("burrow", f) for f in range(4)], fps=10,
         note="play forward to sink, backward to emerge", **B)
    save("boss/ice_spike.png", [ice_spike(f) for f in range(2)], fps=6, pivot=[4, 8], note="falls point down")
    save("boss/bloom_tyrant_idle.png", [tyrant("idle", f) for f in range(4)], fps=6, **B)
    save("boss/bloom_tyrant_telegraph.png", [tyrant("telegraph", f) for f in range(2)], fps=6, **B)
    save("boss/bloom_tyrant_volley.png", [tyrant("volley", f) for f in range(4)], fps=10, muzzle=[21, 18], **B)
    save("boss/bloom_tyrant_sweep.png", [tyrant("sweep", f) for f in range(4)], fps=10, **B)
    save("boss/bloom_tyrant_hurt.png", tyrant("hurt", 0), **B)
    save("boss/spore.png", [spore(f) for f in range(2)], fps=6, pivot=[4, 4], note="Bloom Tyrant and spitter shot")
    save("boss/vine_sweep.png", [vine_sweep(f) for f in range(4)], fps=12, pivot=[95, 9],
         frame_names=["grow_1", "grow_2", "full", "full_wave"], note="root at the right end, extends left along the floor")
    save("pickups/ore_ice.png", [ore_ice(f) for f in range(2)], fps=2, pivot=[6, 6])
    save("pickups/ore_bio.png", [ore_bio(f) for f in range(2)], fps=2, pivot=[6, 6])
    save("pickups/module_ion_key.png", [_module(_key, f) for f in range(2)], fps=3, pivot=[8, 8])
    save("pickups/module_spore_filter.png", [_module(_filter, f) for f in range(2)], fps=3, pivot=[8, 8])
    save("ui/icon_ice.png", i_ice(), pivot=[8, 8])
    save("ui/icon_bio.png", i_bio(), pivot=[8, 8])
