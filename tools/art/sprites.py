"""Ship, pilot, enemies, boss, hazards, pickups and flight sprites -> assets/generated/."""
from common import *  # noqa: F401,F403
from common import _ik

# ------------------------------------------------------------------ pilot 24x32
PW, PH = 24, 32
SUIT = ["slate", "steel", "white", "white"]
SUIT_BACK = ["indigo", "slate", "steel", "steel"]
VEST = ["indigo", "blue", "blue", "cyan"]
BOOT = ["navy", "indigo", "blue", "blue"]
BOOT_BACK = ["void", "navy", "indigo", "indigo"]

# pose: bob, near ankle, far ankle, near hand, far hand
IDLE = [(0, (15, 29), (10, 29), (15, 21), (9, 21))] * 2 + [(1, (15, 29), (10, 29), (15, 22), (9, 22))] * 2
_RN = [(18, 29), (14, 29), (9, 28), (7, 25), (11, 24), (16, 26)]       # near ankle path
_RH = [(9, 20), (11, 21), (15, 20), (17, 17), (15, 19), (11, 21)]      # near hand path
_RB = [1, 0, -1, 1, 0, -1]
RUN = [(_RB[f], _RN[f], (_RN[(f + 3) % 6][0] - 1, _RN[(f + 3) % 6][1]),
        _RH[f], (_RH[(f + 3) % 6][0] - 1, _RH[(f + 3) % 6][1])) for f in range(6)]
JUMP = [(-1, (16, 25), (9, 29), (17, 10), (7, 20)),     # rise
        (-1, (16, 24), (10, 26), (18, 14), (6, 14)),    # apex
        (0, (16, 29), (10, 28), (16, 10), (8, 10))]     # fall
SHOOT = [(0, (16, 29), (10, 29), (18, 17), (9, 21))] * 2
HURT = (0, (17, 29), (8, 28), (17, 9), (5, 11))


def pilot(pose, blink=False, gun=0, lean=0, hurt=False):
    bob, n_ank, f_ank, n_hand, f_hand = pose
    w, h = PW, PH
    a = blank(w, h)
    sil = np.zeros((h, w), bool)
    hip_n, hip_f = (13, 21 + bob), (11, 21 + bob)
    sh_n, sh_f = (13, 15 + bob), (10, 15 + bob)
    if gun == 2:                                   # recoil
        n_hand = (n_hand[0] - 1, n_hand[1])

    m, _, hf = limb(w, h, sh_f, f_hand, 7, (-1, 0.6), 2)
    layer(a, m, SUIT_BACK, (0, -1)); sil |= m
    m = box(w, h, hf[0] - 1, hf[1] - 1, 2, 2)
    layer(a, m, BOOT_BACK, (0, -1)); sil |= m
    far_leg, _, af = limb(w, h, hip_f, f_ank, 9, (1, 0), 4)
    layer(a, far_leg, SUIT_BACK, (0, -1)); sil |= far_leg
    m = box(w, h, af[0] - 2, af[1] - 1, 5, 3)
    layer(a, m, BOOT_BACK, (0, -1)); sil |= m
    far_all = sil.copy()
    pack = mask_poly(w, h, [(5, 14 + bob), (8, 14 + bob), (8, 21 + bob), (5, 20 + bob)])
    layer(a, pack, ["navy", "slate", "slate", "steel"]); sil |= pack
    torso = mask_poly(w, h, [(8, 14 + bob), (15, 14 + bob), (15, 21 + bob), (8, 21 + bob)])
    layer(a, torso, VEST); sil |= torso
    near_leg, _, an = limb(w, h, hip_n, n_ank, 9, (1, 0), 4)
    layer(a, near_leg, SUIT, (1, -1)); sil |= near_leg
    a[far_all & ~near_leg & dilate(near_leg)] = I["navy"]          # inner line between legs
    m = box(w, h, an[0] - 2, an[1] - 1, 5, 3)
    layer(a, m, BOOT, (0, -1)); sil |= m
    hx = lean
    helmet = mask_ellipse(w, h, (6 + hx, 3 + bob, 17 + hx, 13 + bob))
    layer(a, helmet, SUIT); sil |= helmet
    arm, _, hn = limb(w, h, sh_n, n_hand, 7, (-1, 0.6), 2)
    hn = (int(round(hn[0])), int(round(hn[1])))
    layer(a, arm, SUIT, (1, -1)); sil |= arm
    a[torso & ~arm & dilate(arm)] = I["indigo"]                      # arm reads over the vest
    m = box(w, h, hn[0] - 1, hn[1] - 1, 2, 2)
    layer(a, m, BOOT, (0, -1)); sil |= m
    if gun:
        g = box(w, h, hn[0], hn[1] - 2, 4, 3)
        a[g] = I["slate"]
        a[hn[1] - 2, hn[0]:hn[0] + 4] = I["steel"]
        sil |= g
    rim(a, helmet, sil, "pgold", 0.45)
    rim(a, torso & ~helmet & ~arm, sil, "ice", 0.6)
    row = 18 + bob
    stripe = torso[row] & ~arm[row]
    a[row][stripe] = I["rorange"]
    visor = mask_ellipse(w, h, (11 + hx, 6 + bob, 18 + hx, 11 + bob)) & helmet
    shade(a, visor, ["navy", "indigo", "slate", "steel"] if hurt else ["indigo", "blue", "cyan", "ice"], (1, -1))
    if not hurt:
        a[7 + bob, 15 + hx] = I["white"]
    a[2 + bob, 8 + hx] = I["slate"]                # antenna stalk
    a = outline(a)
    a[1 + bob, 8 + hx] = I["maroon"] if blink else I["gold"]     # emissive, no outline
    a[16 + bob, 6] = I["cyan"]
    if gun:
        tip = hn[0] + 4
        if tip < w:
            a[hn[1] - 1, tip] = I["cyan"]
        if gun == 2:
            for x, y, c in [(tip, hn[1] - 1, "white"), (tip + 1, hn[1] - 1, "ice"),
                            (tip, hn[1] - 2, "ice"), (tip, hn[1], "ice")]:
                if 0 <= x < w and 0 <= y < h:
                    a[y, x] = I[c]
    if hurt:
        for x, y in [(20, 4), (21, 3), (19, 2), (3, 6)]:
            a[y, x] = I["white"]
    return a


# ------------------------------------------------------------------ crawler 32x32 (faces left)
def crawler(f, hurt=False):
    w = h = 32
    bob = -1 if hurt else [0, 1, 0, 1][f]
    a = blank(w, h)
    A_dx, A_lift = [-2, 0, 2, 0][f], [0, 0, 0, 2][f]
    B_dx, B_lift = [2, 0, -2, 0][f], [0, 2, 0, 0][f]
    if hurt:
        A_dx, A_lift, B_dx, B_lift = -3, 0, 3, 0

    def legs(hips, groups, ramp, width):
        for hx, grp in zip(hips, groups):
            dx, lift = (A_dx, A_lift) if grp == "A" else (B_dx, B_lift)
            m, _, _ = limb(w, h, (hx, 19 + bob), (hx - 1 + dx, 29 - lift), 13, (0, -1), width)
            layer(a, m, ramp, (0, -1))

    legs([14, 27], ["B", "A"], ["void", "navy", "dteal", "dteal"], 2)              # far side
    shell = mask_ellipse(w, h, (5, 7 + bob, 29, 22 + bob))
    belly = shell & mask_ellipse(w, h, (4, 16 + bob, 30, 30 + bob))
    head = mask_ellipse(w, h, (1, 12 + bob, 11, 22 + bob))
    spines = np.zeros((h, w), bool)
    for sx in (13, 19, 25):
        spines |= mask_poly(w, h, [(sx - 1, 9 + bob), (sx + 2, 9 + bob), (sx + 1, 5 + bob)])
    sphere_shade(a, spines, 18, 4 + bob, 14, 6, ["dteal", "teal", "teal", "emerald"])
    sphere_shade(a, shell & ~belly, 17, 14 + bob, 12, 8, ["dteal", "teal", "emerald", "green"])
    sphere_shade(a, belly, 17, 14 + bob, 12, 8, ["navy", "dteal", "dteal", "teal"])
    for x in (13, 20):                                           # plate seams
        col = shell[:, x] & ~belly[:, x]
        a[col, x] = I["dteal"]
    sphere_shade(a, head, 6, 16 + bob, 5, 5, ["dteal", "teal", "emerald", "emerald"])
    legs([9, 22], ["A", "B"], ["navy", "dteal", "teal", "teal"], 2)                # near side
    sil = a != T
    rim(a, shell & ~belly & ~head, sil, "pgold", 0.5)
    a = outline(a)
    # eye and mandibles
    if hurt:
        a[16 + bob, 3:7] = I["void"]
    else:
        a[14 + bob:17 + bob, 3:6] = I["white"]
        a[15 + bob:17 + bob, 3:5] = I["magenta"]
        a[15 + bob, 3] = I["void"]
        a[14 + bob, 5] = I["ice"]
    a[21 + bob, 1:3] = I["gold"]
    a[22 + bob, 0] = I["void"]
    a[22 + bob, 1] = I["void"]
    if hurt:
        for x, y in [(8, 6), (6, 9), (27, 4), (30, 8)]:
            a[y, x] = I["white"]
    return a


# ------------------------------------------------------------------ Rust Warden boss 64x48 (faces left)
BW, BH = 64, 48
_RUST = vnoise(BW, BH + 8, 4, np.random.default_rng(3), 2)
ARMOR = ["navy", "indigo", "slate", "steel"]
RAM = ["slate", "steel", "white", "white"]


def warden(state, f):
    w, h = BW, BH
    bob, head, rear, visor, sx = 0, 0, 0, "gold", 0
    feet = {18: (16, 45), 42: (40, 45), 26: (24, 45), 50: (48, 45)}
    if state == "idle":
        bob = [0, 0, 1, 1][f]
    elif state == "telegraph":
        # wind-up: rears back, ram lifted, front feet braced forward
        bob, head, rear, visor, sx = 0, -5 - f, 2, ["magenta", "white"][f], 4
        feet = {18: (10, 45), 42: (46, 45), 26: (17, 45), 50: (55, 45)}
    elif state == "charge":
        head, rear, visor, sx = 3, -2, "pgold", -2
        sw = [(-5, 0), (0, 3), (5, 0), (0, 3)]
        for i, hx in enumerate((18, 42, 26, 50)):
            dx, lift = sw[(f + (i % 2) * 2) % 4]
            feet[hx] = (hx - 2 + dx, 45 - lift)
    elif state == "stunned":
        bob, head, rear, visor = 3, 4, 1, "maroon"
        feet = {18: (11, 45), 42: (47, 45), 26: (19, 45), 50: (55, 45)}
    elif state == "hurt":
        bob, head, rear, visor = -1, -2, 1, "white"

    def ty(x, y):
        return y + bob + head + (rear - head) * x / (w - 1)

    def P(pts):
        return [(x + sx, ty(x, y)) for x, y in pts]

    a = blank(w, h)
    sil = np.zeros((h, w), bool)
    for hx, near in ((26, False), (50, False), (18, True), (42, True)):
        if near:
            continue
        m, _, ft = limb(w, h, (hx + sx, ty(hx, 30)), feet[hx], 18, (1, -0.4), 4)
        layer(a, m, ["void", "navy", "indigo", "slate"], (0, -1))
        layer(a, box(w, h, ft[0] - 3, ft[1] - 1, 7, 3), ["void", "navy", "indigo", "indigo"], (0, -1))
    # exhaust stacks behind the shell
    stacks = np.zeros((h, w), bool)
    for kx in (46, 52):
        stacks |= mask_poly(w, h, P([(kx, 3), (kx + 3, 3), (kx + 3, 12), (kx, 12)]))
    layer(a, stacks, ["navy", "slate", "slate", "steel"])
    shell = mask_poly(w, h, P([(13, 31), (15, 19), (21, 11), (31, 7), (44, 7), (54, 11), (60, 19),
                               (61, 31), (56, 35), (18, 35)]))
    layer(a, shell, ARMOR, (1, -1), (0.15, 0.45, 0.8))
    yy, xx = np.mgrid[0:h, 0:w]
    off = np.round(bob + head + (rear - head) * xx / (w - 1)).astype(int)
    rust = _RUST[np.clip(yy - off + 4, 0, BH + 7), np.clip(xx - sx, 0, w - 1)] > 0.7
    a[shell & rust & (a == I["slate"])] = I["maroon"]
    a[shell & rust & (a == I["steel"])] = I["rorange"]
    a[shell & rust & (a == I["indigo"])] = I["plum"]
    for x in (30 + sx, 45 + sx):                                  # plate seams
        col = shell[:, x]
        a[col, x] = I["navy"]
    belt = np.zeros((h, w), bool)
    for x in range(14, 61):
        y = int(round(ty(x - sx, 26)))
        if 0 <= y < h and shell[y, x]:
            belt[y, x] = True
            if x % 4 == 0 and y - 1 >= 0:
                a[y - 1, x] = I["steel"]
    a[belt] = I["navy"]
    sil |= a != T
    ram = mask_poly(w, h, P([(2, 19), (12, 14), (19, 16), (19, 35), (12, 37), (3, 33)]))
    layer(a, ram, RAM, (1, -1)); sil |= ram
    a[ram & rust & (a == I["steel"])] = I["rorange"]
    for x, y in [(4, 33), (8, 35), (12, 36)]:                     # jaw teeth
        yy0 = int(round(ty(x, y)))
        if yy0 + 2 < h:
            a[yy0 + 1:yy0 + 3, x + sx] = I["steel"]
            sil[yy0 + 1:yy0 + 3, x + sx] = True
    for hx in (18, 42):                                           # near legs in front
        m, _, ft = limb(w, h, (hx + sx, ty(hx, 30)), feet[hx], 18, (1, -0.4), 5)
        layer(a, m, ["navy", "slate", "steel", "steel"], (0, -1)); sil |= m
        fm = box(w, h, ft[0] - 3, ft[1] - 1, 8, 3)
        layer(a, fm, ["navy", "slate", "slate", "steel"], (0, -1)); sil |= fm
        knee = _ik((hx + sx, ty(hx, 30)), feet[hx], 18, (1, -0.4))[0]
        kx, ky = int(round(knee[0])), int(round(knee[1]))
        if 0 <= ky < h and 0 <= kx < w:
            a[ky, kx] = I["rorange"]                               # rusty joint
    rim(a, shell & ~ram, sil | (a != T), "pgold", 0.4)
    a = outline(a)
    # visor slit (emissive)
    for x in range(4, 14):                                        # 2 px visor slit
        y = int(round(ty(x, 23)))
        a[y - 1, x + sx] = I["void"]
        a[y:y + 2, x + sx] = I[visor]
        a[y + 2, x + sx] = I["void"]
    vy = int(round(ty(7, 23)))
    if visor not in ("maroon", "white"):
        a[vy, 6 + sx:9 + sx] = I["white"] if visor == "magenta" else I["pgold"]
    # stack embers
    rng = np.random.default_rng(10 + f + {"idle": 0, "telegraph": 20, "charge": 40,
                                          "stunned": 60, "hurt": 80}[state])
    n_emb = {"idle": 4, "telegraph": 2, "charge": 6, "stunned": 1, "hurt": 3}[state]
    for _ in range(n_emb):
        ex = int(rng.choice([47, 48, 53, 54]))
        ey = int(ty(ex, 2) - rng.integers(0, 4))
        if 0 <= ey < h:
            a[ey, ex + sx] = I[str(rng.choice(["gold", "orange", "rorange"]))]
    if state == "telegraph":                                      # steam bursts + foot sparks
        for k in range(2 + f * 2):
            px, py = 47 + sx + (k % 3) * 3, int(ty(48, 1)) - 1 - k
            if 0 <= py < h:
                a[py, px:px + 2] = I["steel" if k % 2 else "white"]
        for x, y in [(8, 44), (6, 42), (11, 42)][: 1 + f * 2]:
            a[y, x] = I["pgold"]
    if state == "charge":                                         # dust kicked up behind
        for k, (dx, dy, r) in enumerate([(58, 42, 3), (61, 38, 2), (55, 39, 2)]):
            if (k + f) % 3 == 2:
                continue
            m = mask_ellipse(w, h, (dx - r, dy - r, dx + r, dy + r)) & (a == T)
            sphere_shade(a, m, dx, dy, r + 0.5, r + 0.5, ["plum", "maroon", "rorange", "orange"])
    if state == "stunned":                                        # dizzy sparks orbit the head
        for k in range(3):
            ang = f * math.pi / 3 + k * 2 * math.pi / 3
            cx, cy = int(10 + 7 * math.cos(ang)), int(ty(10, 9) + 3 * math.sin(ang))
            if 1 <= cy < h - 1:
                a[cy, cx - 1:cx + 2] = I["gold"]
                a[cy - 1:cy + 2, cx] = I["gold"]
                a[cy, cx] = I["pgold"]
    if state == "hurt":
        for x, y in [(34, 12), (35, 13), (35, 14), (36, 15), (37, 16)]:   # armour crack
            yy0 = int(round(ty(x, y)))
            a[yy0, x] = I["void"]
        for x, y in [(1, 14), (22, 4), (40, 2), (63, 20), (0, 30)]:
            a[y, x] = I["white"]
    return a


# ------------------------------------------------------------------ hazards
def heat_vent(f):
    w, h = 16, 32
    a = blank(w, h)
    for lx in (0, 11):                                            # rocky lips
        m = mask_ellipse(w, h, (lx, 24, lx + 5, 30))
        layer(a, m, ["maroon", "red", "rorange", "orange"])
    a[29:32, :] = np.where(a[29:32, :] == T, I["red"], a[29:32, :])
    cleft = mask_poly(w, h, [(3, 25), (12, 25), (10, 31), (5, 31)])
    a[cleft] = I["void"]
    inner = mask_poly(w, h, [(5, 26), (10, 26), (9, 31), (6, 31)])
    a[inner] = I["plum"]
    a[inner & ~shift(inner, 1, 0)] = I["maroon"]
    a[29:32, 7:9] = I["gold"]
    a[30:32, 7] = I["white"]
    rng = np.random.default_rng(5)
    embers = [(rng.uniform(0, 24), rng.uniform(0, 6.28)) for _ in range(16)]
    for base, ph in embers:
        y = 24 - ((base + f * 6) % 24)
        x = 7.5 + math.sin(ph + y / 4) * (1 + (24 - y) / 10)
        yi, xi = int(y), int(round(x))
        if 0 <= yi < 25 and 0 <= xi < w:
            a[yi, xi] = I["pgold" if y > 18 else "gold" if y > 11 else "orange" if y > 5 else "rorange"]
    return a


def heat_curtain(f):
    w, h = 16, 48
    a = blank(w, h)
    yy, xx = np.mgrid[0:h, 0:w]
    bz = bayer(h, w)
    body = (yy >= 5) & (yy < 43)
    a[body & (xx >= 1) & (xx <= 14) & (bz < 0.55)] = I["rorange"]
    for cx, ph in ((4, 0.0), (8, 2.1), (12, 4.2)):
        wav = cx + 1.4 * np.sin(yy / 4 + ph + f * math.pi / 2)
        col = body & (np.abs(xx - wav) < 1.3)
        a[col] = I["orange"]
        a[body & (np.abs(xx - wav) < 0.55)] = I["gold"]
    for k in range(5):                                            # bright streaks rising
        y0 = 40 - ((k * 8 + f * 2) % 38)
        x0 = 3 + (k * 5) % 10
        a[y0:y0 + 3, x0] = I["pgold"]
        a[y0, x0] = I["white"]
    for y0 in (0, 43):                                            # emitter bars, hazard stripes
        a[y0:y0 + 5, :] = I["void"]
        a[y0 + 1:y0 + 4, 1:15] = I["slate"]
        a[y0 + 1, 1:15] = I["steel"]
        for x in range(1, 15):
            if (x + (0 if y0 == 0 else 1)) % 4 < 2:
                a[y0 + 2:y0 + 4, x] = I["gold"]
        slot = y0 + 4 if y0 == 0 else y0
        a[slot, 2:14:3] = I["pgold"]
    return a


# ------------------------------------------------------------------ pickups
def ore(f):
    n = 12
    m = mask_poly(n, n, [(2, 5), (4, 2), (8, 2), (10, 5), (10, 9), (7, 10), (3, 10), (1, 8)])
    a = icon(n, m, ["navy", "slate", "steel", "white"])
    for x, y, c in [(4, 7, "maroon"), (7, 8, "maroon"), (6, 4, "rorange"), (3, 5, "maroon")]:
        a[y, x] = I[c]
    a = outline(a)
    if f == 1:
        a[2:5, 8] = I["white"]
        a[3, 7:10] = I["white"]
        a[3, 8] = I["white"]
        a[1, 8] = I["ice"]
        a[3, 10] = I["ice"]
    return a


def data_core(f):
    n = 12
    m = mask_poly(n, n, [(6, 1), (10, 3), (10, 8), (6, 10), (2, 8), (2, 3)])
    a = icon(n, m, ["orange", "gold", "gold", "pgold"])
    a[4:8, 4:8] = I["navy"]
    for x, y in ([(4, 4), (6, 6), (5, 7)] if f == 0 else [(6, 4), (4, 6), (7, 5)]):
        a[y, x] = I["cyan"]
    a[5, 5] = I["ice"] if f else I["blue"]
    return outline(a)


def module_thermal(f):
    n = 16
    case = mask_poly(n, n, [(3, 1), (12, 1), (14, 3), (14, 12), (12, 14), (3, 14), (1, 12), (1, 3)])
    a = icon(n, case, ["slate", "steel", "white", "white"])
    a[3:13, 3:13] = I["navy"]
    flame = mask_poly(n, n, [(8, 4), (11, 8), (11, 10), (9, 12), (6, 12), (4, 10), (5, 7), (7, 8)])
    shade(a, flame, ["rorange", "orange", "orange", "gold"], (1, -1))
    a[9:12, 7:9] = I["pgold"] if f == 0 else I["white"]
    a = outline(a)
    br = "cyan" if f == 0 else "ice"
    for x, y in [(2, 2), (3, 2), (2, 3), (13, 2), (12, 2), (13, 3), (2, 13), (3, 13), (2, 12),
                 (13, 13), (12, 13), (13, 12)]:
        a[y, x] = I[br]
    if f == 1:
        a[0, 15] = I["white"]
    return a


def beacon(on):
    w, h = 16, 32
    a = blank(w, h)
    layer(a, box(w, h, 7, 10, 2, 18), ["navy", "slate", "slate", "steel"], (1, 0))
    layer(a, mask_poly(w, h, [(4, 27), (11, 27), (13, 31), (2, 31)]), ["navy", "slate", "steel", "steel"])
    layer(a, mask_poly(w, h, [(4, 3), (11, 3), (12, 10), (3, 10)]), ["slate", "steel", "white", "white"])
    glass = mask_ellipse(w, h, (5, 4, 10, 9))
    shade(a, glass, ["indigo", "blue", "cyan", "ice"] if on else ["void", "navy", "navy", "indigo"], (1, -1))
    a[29, 4:12] = I["gold"] if on else I["slate"]
    a[2, 7] = I["slate"]
    a = outline(a)
    if on:
        a[6, 7:9] = I["white"]
        a[1, 7] = I["cyan"]
    return a


def landing_pad():
    w, h = 64, 16
    a = blank(w, h)
    for lx in (5, 27, 35, 56):
        layer(a, box(w, h, lx, 5, 3, 10), ["navy", "slate", "slate", "steel"], (1, 0))
    brace = np.zeros((h, w), bool)
    for x0, x1 in ((8, 27), (38, 56)):
        for k in range(x1 - x0):
            brace[6 + (k * 8) // (x1 - x0), x0 + k] = True
    a[brace] = I["indigo"]
    a[0:5, 0:64] = I["slate"]
    a[0, :] = I["steel"]
    a[3, :] = I["indigo"]
    for x in range(4, 60, 8):
        a[1:3, x:x + 3] = I["gold"]
    a[4, :] = I["void"]
    a[0:5, 0] = I["void"]
    a[0:5, 63] = I["void"]
    a[1, 1] = I["cyan"]
    a[1, 62] = I["gold"]
    a = outline(a)
    return a


# ------------------------------------------------------------------ flight
def bullet_player():
    a = blank(8, 3)
    a[1, 0] = I["blue"]
    a[1, 1:5] = I["cyan"]
    a[1, 5:7] = I["ice"]
    a[1, 7] = I["white"]
    a[0, 3:7] = I["cyan"]
    a[2, 3:7] = I["cyan"]
    return a


def bullet_enemy():
    a = blank(6, 6)
    a[1:5, 0:6] = I["void"]
    a[0:6, 1:5] = I["void"]
    a[1:5, 1:5] = I["magenta"]
    a[1, 2:4] = I["pink"]
    a[2:4, 1] = I["magenta"]
    a[2:4, 2:4] = I["pink"]
    a[2, 3] = I["white"]
    return a


def explosion(f):
    n = 24
    a = blank(n, n)
    c = 11.5
    rng = np.random.default_rng(20 + f)

    def puff(x, y, r, ramp):
        m = mask_ellipse(n, n, (x - r, y - r, x + r, y + r))
        sphere_shade(a, m, x + 0.5, y + 0.5, r + 0.5, r + 0.5, ramp)

    if f == 0:
        puff(c, c, 5, ["orange", "gold", "pgold", "pgold"])
        puff(c, c, 2.5, ["pgold", "white", "white", "white"])
    else:
        ring = [4, 6, 8, 10][f - 1]
        rad = [(4.5, 5.5), (4.5, 6), (3.5, 5), (2, 3)][f - 1]
        ramp = [["rorange", "orange", "gold", "pgold"], ["maroon", "rorange", "orange", "gold"],
                ["dusk", "plum", "maroon", "rorange"], ["dusk", "plum", "plum", "maroon"]][f - 1]
        for k in range(6):
            ang = k * math.pi / 3 + f * 0.4
            puff(c + ring * math.cos(ang) * 0.8, c + ring * math.sin(ang) * 0.8,
                 rng.uniform(*rad), ramp)
        if f == 1:
            puff(c, c, 3, ["gold", "pgold", "white", "white"])
        if f == 4:
            a[(bayer(n, n) < 0.5) & (a != T)] = T
    for _ in range([4, 6, 6, 4, 2][f]):                           # flying sparks
        ang = rng.uniform(0, 6.28)
        r = [7, 9, 10, 11, 11][f]
        x, y = int(c + r * math.cos(ang)), int(c + r * math.sin(ang))
        if 0 <= x < n and 0 <= y < n:
            a[y, x] = I["pgold" if f < 2 else "gold" if f < 4 else "orange"]
    return a


def rock(n, seed):
    """Concept asteroid sized so its lumps (up to 1.24 r) and outline fit an n x n frame."""
    r = int((n - 4) / 2.5)
    src = asteroid(r, seed)
    a = blank(n, n)
    o = (n - src.shape[0]) // 2
    paste(a, src, o, o)
    return a


def build():
    save("ship/ship_player.png", [ship_frame(f) for f in range(4)], fps=10, pivot=[24, 16], faces="right")
    save("ship/ship_parked.png", ship_frame(0, parked=True), pivot=[24, 29], faces="right",
         note="pivot = bottom of the wing; stands on landing_pad")
    P = dict(pivot=[12, 31], faces="right")
    save("pilot/pilot_idle.png", [pilot(p, blink=i >= 2) for i, p in enumerate(IDLE)], fps=6, **P)
    save("pilot/pilot_run.png", [pilot(p) for p in RUN], fps=12, **P)
    save("pilot/pilot_jump.png", [pilot(p) for p in JUMP], fps=0, frame_names=["rise", "apex", "fall"], **P)
    save("pilot/pilot_shoot.png", [pilot(SHOOT[0], gun=1), pilot(SHOOT[1], gun=2)], fps=12,
         muzzle=[22, 16], **P)
    save("pilot/pilot_hurt.png", pilot(HURT, lean=-1, hurt=True), **P)
    E = dict(faces="left")
    save("enemies/crawler_walk.png", [crawler(f) for f in range(4)], fps=8, pivot=[16, 31], **E)
    save("enemies/crawler_hurt.png", crawler(0, hurt=True), pivot=[16, 31], **E)
    save("enemies/weaver.png", [enemy_frame(f) for f in range(6)], fps=8, pivot=[16, 16], **E)
    B = dict(pivot=[32, 47], **E)
    save("boss/rust_warden_idle.png", [warden("idle", f) for f in range(4)], fps=6, **B)
    save("boss/rust_warden_telegraph.png", [warden("telegraph", f) for f in range(2)], fps=6, **B)
    save("boss/rust_warden_charge.png", [warden("charge", f) for f in range(4)], fps=12, **B)
    save("boss/rust_warden_stunned.png", [warden("stunned", f) for f in range(2)], fps=4, **B)
    save("boss/rust_warden_hurt.png", warden("hurt", 0), **B)
    save("hazards/heat_vent.png", [heat_vent(f) for f in range(4)], fps=8, pivot=[8, 31])
    save("hazards/heat_curtain.png", [heat_curtain(f) for f in range(4)], fps=10, pivot=[8, 47])
    save("pickups/ore_iron.png", [ore(f) for f in range(2)], fps=2, pivot=[6, 6])
    save("pickups/data_core.png", [data_core(f) for f in range(2)], fps=3, pivot=[6, 6])
    save("pickups/module_thermal.png", [module_thermal(f) for f in range(2)], fps=3, pivot=[8, 8])
    save("pickups/beacon.png", [beacon(False), beacon(True)], fps=0, pivot=[8, 31],
         frame_names=["off", "on"])
    save("pickups/landing_pad.png", landing_pad(), pivot=[32, 15], ship_rest=[32, 0])
    for name, n in (("s", 16), ("m", 24), ("l", 32)):
        save(f"flight/asteroid_{name}.png", [rock(n, 1 + n), rock(n, 2 + n * 3)], fps=0,
             pivot=[n // 2, n // 2], frame_names=["variant_a", "variant_b"])
    save("flight/bullet_player.png", bullet_player(), pivot=[4, 1])
    save("flight/bullet_enemy.png", bullet_enemy(), pivot=[3, 3])
    save("flight/explosion.png", [explosion(f) for f in range(5)], fps=14, pivot=[12, 12])
