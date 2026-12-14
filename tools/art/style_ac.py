#!/usr/bin/env python3
"""Style "A+C" taste pack: cut-paper layers + hard paper shadows (C) with one ink outline on key sprites (A).

Writes overrides to assets/style_ac/<same path as under assets/generated/> (same size, frames, pivot),
plus a B+ vs A+C preview to tools/art/out/style_ac_preview.png.
Run: timeout 300 python3 tools/art/style_ac.py
"""
import io, json, math, os, sys

import cairo
import numpy as np
from PIL import Image, ImageDraw, ImageFont

sys.dont_write_bytecode = True
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(ROOT, "concepts"))
from make_concepts import A_PAL, C_PAL, hexc, poly, rrect, shade  # noqa: E402

INK, CREAM, SAND, RUST, OXIDE, TEAL, DTEAL = [hexc(c) for c in A_PAL]
NIGHT, SLATE, PAPER, MUSTARD, DUST, CLAY, OLIVE = [hexc(c) for c in C_PAL]
OUT = os.path.join(ROOT, "assets", "style_ac")
S = 4          # supersample factor
OL = 1.0       # ink outline width in native px (outside the silhouette)
MAN = {e["id"]: e for e in json.load(open(os.path.join(ROOT, "assets", "manifest.json")))["assets"]}
DONE = []


def mix(a, b, t):
    return tuple(a[i] * (1 - t) + b[i] * t for i in range(3)) + (1,)


def dk(c, k=0.55):
    return shade("#%02x%02x%02x" % tuple(int(v * 255) for v in c[:3]), k)


# ------------------------------------------------------------------ core
def render(w, h, n, draw):
    """draw(cr, i) in native px on a 4x canvas; box-downscale each frame; horizontal strip."""
    strip = Image.new("RGBA", (w * n, h))
    for i in range(n):
        surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, w * S, h * S)
        cr = cairo.Context(surf)
        cr.scale(S, S)
        cr.set_line_join(cairo.LINE_JOIN_ROUND)
        draw(cr, i)
        buf = io.BytesIO()
        surf.write_to_png(buf)
        buf.seek(0)
        strip.paste(Image.open(buf).convert("RGBA").resize((w, h), Image.BOX), (i * w, 0))
    return strip


def save(aid, img, opaque=False):
    e = MAN[aid]
    rel = e["file"].replace("assets/generated/", "")
    w, h = e["size"]
    assert img.size == (w * e["frames"], h), (aid, img.size, e["size"], e["frames"])
    assert Image.open(os.path.join(ROOT, e["file"])).size == img.size, aid
    path = os.path.join(OUT, rel)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    (img.convert("RGB") if opaque else img).save(path)
    DONE.append(aid)


def asset(aid, draw, opaque=False):
    e = MAN[aid]
    save(aid, render(*e["size"], e["frames"], draw), opaque)


def _at(cr, d):
    """Shift by d native px in device space (shadow offsets ignore sprite rotation/scale)."""
    m = cr.get_matrix()
    cr.identity_matrix()
    cr.translate(d * S, d * S)
    cr.transform(m)


def paper(cr, pieces, ink=True, tint=0.0):
    """pieces: (path_fn, colour, shadow_px[, outlined]). Ink silhouette pass first, then paper layers."""
    if ink:
        for p in pieces:
            fn, _, o = p[:3]
            if len(p) > 3 and not p[3]:
                continue
            for d in {0, o}:
                cr.save(); _at(cr, d); cr.new_path(); fn(cr); cr.restore()
                cr.save(); cr.identity_matrix(); cr.set_source_rgba(*INK)
                cr.set_line_width(2 * OL * S); cr.fill_preserve(); cr.stroke(); cr.restore()
    for p in pieces:
        fn, c, o = p[:3]
        c = mix(c, PAPER, tint) if tint else c
        if o:
            cr.save(); _at(cr, o); cr.new_path(); fn(cr); cr.set_source_rgba(*dk(c)); cr.fill(); cr.restore()
        cr.new_path(); fn(cr); cr.set_source_rgba(*c); cr.fill()


def circ(x, y, r):
    return lambda c: c.arc(x, y, r, 0, 2 * math.pi)


def P(pts):
    return lambda c: poly(c, pts)


def R(x, y, w, h, r=0.0):
    return (lambda c: rrect(c, x, y, w, h, r)) if r else (lambda c: c.rectangle(x, y, w, h))


def xf(fn, tx=0, ty=0, rot=0, sx=1, sy=1):
    """Wrap a path fn in a transform (for limbs)."""
    def f(c):
        c.save(); c.translate(tx, ty); c.rotate(math.radians(rot)); c.scale(sx, sy); fn(c); c.restore()
    return f


def pivot_rot(cr, px, py, deg):
    cr.translate(px, py); cr.rotate(math.radians(deg)); cr.translate(-px, -py)


def star4(x, y, r):
    return P([(x + r * math.cos(a) * (1 if k % 2 == 0 else 0.35), y + r * math.sin(a) * (1 if k % 2 == 0 else 0.35))
              for k, a in enumerate(i * math.pi / 4 - math.pi / 2 for i in range(8))])


# ------------------------------------------------------------------ ship
def ship_pieces(flame=None, legs=False):
    p = []
    if flame:
        p += [(P([(5.5, 13.5), (5.5 - flame, 16), (5.5, 18.5)]), MUSTARD, 0, False),
              (P([(5.5, 14.8), (5.5 - flame * 0.55, 16), (5.5, 17.2)]), CREAM, 0, False)]
    if legs:
        p += [(P([(14, 21), (16, 21), (14, 29.5), (12, 29.5)]), SLATE, 0),
              (P([(32, 21), (34, 21), (36, 29.5), (34, 29.5)]), SLATE, 0),
              (R(10.5, 29, 5, 1.5), SLATE, 0), (R(33.5, 29, 5, 1.5), SLATE, 0)]
    p += [(P([(8, 11), (17, 3), (22, 3), (21, 12)]), CLAY, 1),
          (P([(8, 21), (17, 29), (22, 29), (21, 20)]), CLAY, 1),
          (R(5, 13, 4, 6), SLATE, 0.5),
          (lambda c: (c.move_to(9, 11), c.line_to(33, 10), c.curve_to(45, 11, 45, 21, 33, 22),
                      c.line_to(9, 21), c.close_path()), PAPER, 1),
          (R(12, 15.2, 14, 2), RUST, 0.6),
          (P([(31, 11.4), (37.5, 11.8), (41.5, 15), (31, 15)]), TEAL, 0.6)]
    return p


# ------------------------------------------------------------------ pilot (faces right, feet y=31)
def pilot(cr, bob=0.0, la=0.0, lb=0.0, arm=10.0, lean=0.0, gun=False, flash=False, visor=TEAL, tint=0.0):
    pivot_rot(cr, 12, 31, lean)
    leg = lambda a, hx: [(xf(R(-1.8, 0, 3.6, 8, 1.2), hx, 20 + bob, a), PAPER, 0),
                         (xf(R(-1.8, 7.6, 4.8, 3, 1), hx, 20 + bob, a), RUST, 0)]
    arm_p = [(xf(R(-1.6, -1, 3.2, 7, 1.4), 11.5, 14 + bob, arm), mix(PAPER, DUST, 0.3), 0.5)]
    if gun:
        arm_p.append((xf(R(-2, 5, 4, 5.5, 0.8), 11.5, 14 + bob, arm), SLATE, 0.5))
    pcs = ([(p[0], dk(p[1], 0.8), 0) for p in leg(lb, 10)] +
           [(R(4.5, 12 + bob, 5, 8, 1.2), MUSTARD, 0.6), (R(7.5, 12 + bob, 9, 9.5, 2), PAPER, 0.8)] +
           leg(la, 13) +
           [(R(7.5, 18.5 + bob, 9, 1.6), RUST, 0), (circ(12, 8.3 + bob, 6), PAPER, 0.8),
            (R(12, 5.4 + bob, 6.6, 5, 2), visor, 0.6)] + arm_p)
    if flash:
        pcs.append((P([(22, 14.5 + bob), (24, 13 + bob), (24, 18 + bob), (22, 16.5 + bob)]), MUSTARD, 0, False))
    paper(cr, pcs, tint=tint)


def pilots():
    asset("pilot_idle", lambda cr, i: pilot(cr, bob=[0, .4, .7, .4][i], arm=8 + 2 * i % 4))
    asset("pilot_run", lambda cr, i: pilot(cr, bob=-abs(math.sin(i / 6 * 2 * math.pi)) * 1.2,
                                           la=32 * math.sin(i / 6 * 2 * math.pi), lb=-32 * math.sin(i / 6 * 2 * math.pi),
                                           arm=-28 * math.sin(i / 6 * 2 * math.pi), lean=6))
    asset("pilot_jump", lambda cr, i: pilot(cr, bob=[-1.5, -2.5, -1][i], la=[25, 40, -12][i], lb=[-35, -15, 18][i],
                                            arm=[-140, -110, -60][i]))
    asset("pilot_shoot", lambda cr, i: (cr.translate(-0.6 * i, 0), pilot(cr, arm=-90, gun=True, flash=i == 1)))
    asset("pilot_hurt", lambda cr, i: pilot(cr, la=15, lb=-20, arm=-150, lean=-12, visor=RUST, tint=0.15))


# ------------------------------------------------------------------ enemies
def crawler(cr, i, hurt=False):
    ph = i / 4 * 2 * math.pi
    bob = -0.6 * abs(math.sin(ph))
    if hurt:
        pivot_rot(cr, 16, 31, 10)
    cr.set_source_rgba(*INK); cr.set_line_width(2.2); cr.set_line_cap(cairo.LINE_CAP_ROUND)
    for k, x in enumerate((8, 16, 24)):
        fx = x - 3 + 2.5 * math.sin(ph + k * math.pi)
        cr.move_to(x, 22 + bob); cr.line_to(x - 1.5, 26.5); cr.line_to(fx, 30.5); cr.stroke()
    eye = circ(9, 16.5 + bob, 3.2)
    paper(cr, [(lambda c: (c.arc(16, 22 + bob, 11, math.pi, 2 * math.pi), c.close_path()), OLIVE, 1),
               (lambda c: (c.arc(18, 22 + bob, 6.5, math.pi * 1.1, math.pi * 1.9), c.close_path()), mix(OLIVE, SAND, .35), 0.6),
               (R(4, 20 + bob, 24, 5, 2), RUST, 1), (eye, CREAM, 0.5)], tint=0.3 if hurt else 0)
    cr.set_source_rgba(*INK)
    if hurt:
        cr.set_line_width(1.2)
        for d in (1, -1):
            cr.move_to(7.5, 16.5 + bob - 1.5 * d); cr.line_to(10.5, 16.5 + bob + 1.5 * d); cr.stroke()
    else:
        circ(8, 16.5 + bob, 1.5)(cr); cr.fill()


def weaver(cr, i):
    ph = i / 6 * 2 * math.pi
    bob = math.sin(ph)

    def dome(c):
        c.move_to(6, 17 + bob); c.curve_to(6, 2 + bob, 26, 2 + bob, 26, 17 + bob)
        for k in range(4):
            c.curve_to(26 - k * 5 - 1.2, 19.5 + bob, 26 - k * 5 - 3.8, 19.5 + bob, 26 - (k + 1) * 5, 17 + bob)
        c.close_path()
    tent = [(P([(x - 1.2, 16 + bob), (x + 1.2, 16 + bob), (x + 2 * math.sin(ph + k) + 0.6, 28.5),
                (x + 2 * math.sin(ph + k) - 0.6, 28.5)]), SAND, 0.6) for k, x in enumerate((9.5, 14, 18, 22.5))]
    paper(cr, tent + [(dome, TEAL, 1), (circ(11, 11 + bob, 1.7), NIGHT, 0.4), (circ(16, 11 + bob, 1.7), NIGHT, 0.4)])


# ------------------------------------------------------------------ boss (faces left, feet y=47)
def warden(cr, bob=0.0, legs=(0, 0, 0, 0), eye=TEAL, rot=0.0, rpiv=(32, 47), tint=0.0, stars=None, dust=None):
    pivot_rot(cr, rpiv[0], rpiv[1], rot)
    if dust:
        for x, y, r in dust:
            cr.save(); circ(x + 1, y + 1, r)(cr); cr.set_source_rgba(*dk(DUST)); cr.fill(); cr.restore()
            circ(x, y, r)(cr); cr.set_source_rgba(*DUST); cr.fill()
    b = bob
    pcs = [(R(x, 33 - l, 6, 13, 1.5), dk(SLATE, 0.8) if k % 2 else SLATE, 0.8) for k, (x, l) in
           enumerate(zip((13, 21, 40, 48), legs))]
    pcs += [(R(x - 1, 44 - l, 8, 3, 1), NIGHT if False else mix(SLATE, PAPER, .25), 0) for x, l in zip((13, 21, 40, 48), legs)]
    pcs += [(R(44, 5 + b, 4, 12), SLATE, 0.8), (R(50, 7 + b, 4, 10), SLATE, 0.8),
            (lambda c: (c.move_to(9, 37 + b), c.curve_to(9, 6 + b, 60, 4 + b, 60, 37 + b), c.close_path()), RUST, 1.5),
            (lambda c: (c.move_to(24, 31 + b), c.curve_to(24, 12 + b, 55, 11 + b, 55, 31 + b), c.close_path()), OXIDE, 1),
            (R(8, 31 + b, 52, 5, 2), mix(RUST, SAND, .35), 1)]
    pcs += [(circ(x, 33.5 + b, 1), PAPER, 0) for x in (16, 28, 40, 52)]
    pcs += [(R(2, 18 + b, 17, 15, 3), CREAM, 1.5), (P([(4, 33 + b), (6, 37 + b), (8, 33 + b)]), SAND, 0.5),
            (P([(11, 33 + b), (13, 36 + b), (15, 33 + b)]), SAND, 0.5), (R(4, 22 + b, 9, 2.6, 1), eye, 0.5)]
    for x, y in stars or []:
        pcs.append((star4(x, y, 3), MUSTARD, 0.5))
    paper(cr, pcs, tint=tint)


def wardens():
    asset("rust_warden_idle", lambda cr, i: warden(cr, bob=[0, .5, 1, .5][i]))
    asset("rust_warden_telegraph", lambda cr, i: warden(cr, bob=1, eye=MUSTARD, rot=-3 - 2 * i, rpiv=(52, 47)))
    asset("rust_warden_charge", lambda cr, i: warden(cr, legs=[(2, 0, 0, 2), (0, 2, 2, 0)][i % 2], rot=4, rpiv=(14, 47),
                                                    eye=MUSTARD, dust=[(57 + 2 * i % 4, 44, 2.2), (61, 42 - i % 2, 1.6)]))
    asset("rust_warden_stunned", lambda cr, i: warden(cr, bob=1.5, rot=2, eye=INK,
                                                     stars=[(6, 7), (14, 4)] if i == 0 else [(9, 4), (17, 7)]))
    asset("rust_warden_hurt", lambda cr, i: warden(cr, tint=0.45))


# ------------------------------------------------------------------ pickups + flight
def rock(cx, cy, r, seed, n=9):
    rng = np.random.default_rng(seed)
    return P([(cx + r * (0.78 + 0.22 * rng.random()) * math.cos(a), cy + r * (0.78 + 0.22 * rng.random()) * math.sin(a))
              for a in np.linspace(0, 2 * math.pi, n, endpoint=False) + rng.random() * 0.5])


def asteroid(aid, n):
    def draw(cr, i):
        r = n / 2 - 1.6
        c = n / 2 - 0.5
        rng = np.random.default_rng(10 * n + i)
        crat = [(c + r * 0.45 * math.cos(a), c + r * 0.45 * math.sin(a), r * (0.18 + 0.1 * rng.random()))
                for a in rng.random(2 if n > 16 else 1) * 2 * math.pi]
        paper(cr, [(rock(c, c, r, n + 7 * i), DUST, max(1, n / 16))] +
              [(circ(x, y, cr_), CLAY, 0.6, False) for x, y, cr_ in crat])
    asset(aid, draw)


def hexa(cx, cy, r):
    return P([(cx + r * math.cos(a), cy + r * math.sin(a)) for a in np.arange(6) * math.pi / 3 + math.pi / 6])


def pickups():
    asset("ore_iron", lambda cr, i: (pivot_rot(cr, 6, 6, 8 * i), paper(cr, [
        (P([(2, 6.5), (3.8, 2.6), (8, 2), (10, 5.2), (8.8, 9.6), (4, 10)]), mix(SLATE, PAPER, .35), 0.7),
        (P([(4.5, 4), (7.5, 3.5), (6, 6.5)]), [CREAM, SAND][i], 0)])))
    asset("data_core", lambda cr, i: paper(cr, [(hexa(6, 6, 4.6), MUSTARD, 0.7), (hexa(6, 6, 2.2), [TEAL, CREAM][i], 0.4)]))
    asset("module_thermal", lambda cr, i: paper(cr, [
        (R(2, 2, 11.5, 11.5, 2), PAPER, 1),
        (lambda c: (c.move_to(5, 11.5), c.curve_to(4, 8, 7, 6 - i, 7.5, 3.5 - i), c.curve_to(9, 6 - i, 11, 8, 10, 11.5),
                    c.close_path()), RUST, 0.5),
        (lambda c: (c.move_to(6.5, 11.5), c.curve_to(6.5, 9.5, 7.5, 8.5 - i, 7.8, 7.5 - i), c.curve_to(8.5, 9, 9, 10, 8.6, 11.5),
                    c.close_path()), MUSTARD, 0, False)]))
    asset("landing_pad", lambda cr, i: paper(cr, [
        (P([(8, 5), (11, 5), (11, 15), (8, 15)]), SLATE, 0), (P([(53, 5), (56, 5), (56, 15), (53, 15)]), SLATE, 0),
        (P([(11, 6), (13, 6), (24, 14), (22, 14)]), dk(SLATE, .8), 0), (P([(53, 6), (51, 6), (40, 14), (42, 14)]), dk(SLATE, .8), 0),
        (R(1, 0.5, 62, 5, 1), mix(SLATE, PAPER, .3), 0.8)] +
        [(R(5 + 10 * k, 1.5, 5, 2.4), MUSTARD, 0, False) for k in range(6)]))
    for aid, n in (("asteroid_s", 16), ("asteroid_m", 24), ("asteroid_l", 32)):
        asteroid(aid, n)


# ------------------------------------------------------------------ tiles (16 px; drawn in C's 64-px tile coords)
def tiles():
    G = 64
    rng = np.random.default_rng(3)
    peb = [[(20, 30)], [(18, 26), (44, 44)], [(40, 22)]]
    rag = [rng.uniform(0, 3.5, 9) for _ in range(3)]
    for r_ in rag:
        r_[0] = r_[-1] = 1.5            # same edge height on every variant -> seamless mixing

    def fill(c, v):
        c.rectangle(0, 0, G, G); c.set_source_rgba(*CLAY); c.fill()
        c.move_to(0, 40); c.curve_to(22, 34, 42, 46, G, 40); c.line_to(G, G); c.line_to(0, G); c.close_path()
        c.set_source_rgba(*shade(C_PAL[5], .85)); c.fill()
        for px, py in peb[v]:
            circ(px + 2, py + 2, 4)(c); c.set_source_rgba(*shade(C_PAL[5], .55)); c.fill()
            circ(px, py, 4)(c); c.set_source_rgba(*DUST); c.fill()

    def top(c, v):
        fill(c, v)
        c.save(); c.set_operator(cairo.OPERATOR_CLEAR); c.rectangle(0, 0, G, 6); c.fill(); c.restore()
        c.move_to(0, 22); c.line_to(G, 22); c.line_to(G, rag[v][-1])
        for k in range(8, -1, -1):
            c.line_to(k * 8, rag[v][k])
        c.close_path(); c.set_source_rgba(*DUST); c.fill()
        c.rectangle(0, 17, G, 5); c.set_source_rgba(*mix(DUST, SAND, .4)); c.fill()
        c.rectangle(0, 22, G, 5); c.set_source_rgba(*shade(C_PAL[5], .55)); c.fill()

    def lface(c):
        c.rectangle(0, 0, 7, G); c.set_source_rgba(*DUST); c.fill()
        c.rectangle(7, 0, 4, G); c.set_source_rgba(*shade(C_PAL[5], .7)); c.fill()

    def rface(c):
        c.rectangle(G - 7, 0, 7, G); c.set_source_rgba(*shade(C_PAL[5], .55)); c.fill()

    def corner(c, left):
        top(c, 0)
        (lface if left else rface)(c)
        c.save(); c.set_operator(cairo.OPERATOR_CLEAR)
        c.move_to(0 if left else G, 0); c.line_to(10 if left else G - 10, 0); c.line_to(0 if left else G, 10); c.close_path()
        c.fill(); c.restore()
        c.rectangle(0 if left else G - 7, 22, 7, 5); c.set_source_rgba(*(DUST if left else shade(C_PAL[5], .55))); c.fill()

    def inner(c, left):
        fill(c, 0)
        x = 0 if left else G - 12
        c.rectangle(x, 0, 12, 5); c.set_source_rgba(*DUST); c.fill()

    def oneway(c, part):
        x0, x1 = (4 if part == "left" else 0), (G - 4 if part == "right" else G)
        c.rectangle(x0 + 3, 7, x1 - x0, 21); c.set_source_rgba(*shade(C_PAL[5], .5)); c.fill()
        c.rectangle(x0, 0, x1 - x0, 24); c.set_source_rgba(*CLAY); c.fill()
        c.rectangle(x0, 0, x1 - x0, 8); c.set_source_rgba(*DUST); c.fill()
        if part == "mid":
            for x in (14, 42):
                circ(x, 15, 3)(c); c.set_source_rgba(*PAPER); c.fill()

    def cave(c):
        c.rectangle(0, 0, G, G); c.set_source_rgba(*mix(NIGHT, SLATE, .35)); c.fill()
        for dx in (-G, 0, G):
            for dy in (-G, 0, G):
                for x, y, r in ((14, 18, 14), (46, 50, 16), (52, 10, 8)):
                    circ(x + dx + 3, y + dy + 3, r)(c); c.set_source_rgba(*shade(C_PAL[0], .8)); c.fill()
                    circ(x + dx, y + dy, r)(c); c.set_source_rgba(*mix(NIGHT, SLATE, .6)); c.fill()

    make = {"top_0": lambda c: top(c, 0), "top_1": lambda c: top(c, 1), "top_2": lambda c: top(c, 2),
            "fill_0": lambda c: fill(c, 0), "fill_1": lambda c: fill(c, 1), "fill_2": lambda c: fill(c, 2),
            "edge_left": lambda c: (fill(c, 0), lface(c)), "edge_right": lambda c: (fill(c, 0), rface(c)),
            "outer_corner_tl": lambda c: corner(c, True), "outer_corner_tr": lambda c: corner(c, False),
            "inner_corner_tl": lambda c: inner(c, True), "inner_corner_tr": lambda c: inner(c, False),
            "oneway_left": lambda c: oneway(c, "left"), "oneway_mid": lambda c: oneway(c, "mid"),
            "oneway_right": lambda c: oneway(c, "right"), "cave_wall_bg": cave}
    coords = json.load(open(os.path.join(ROOT, "assets", "generated", "tiles", "tileset_mars.json")))["coords"]
    assert set(coords) == set(make), set(coords) ^ set(make)

    def draw(cr, _):
        cr.scale(0.25, 0.25)
        for name, (cx, cy) in coords.items():
            cr.save(); cr.translate(cx * G, cy * G); cr.rectangle(0, 0, G, G); cr.clip(); make[name](cr); cr.restore()
    asset("tileset_mars", draw)


# ------------------------------------------------------------------ backgrounds (no outlines, wrap horizontally)
def profile(w, base, mesas, seed, jit=0.7):
    xs = np.arange(-8, w + 8.01, 0.5)
    h = np.full_like(xs, float(base))
    for c, hw, ht in mesas:
        d = np.abs((xs - c + w / 2) % w - w / 2) / hw
        h -= ht * np.clip((1.25 - d) / 0.25, 0, 1)
    noise = np.random.default_rng(seed).uniform(-jit, jit, int(w * 2))
    h += np.interp(xs % w, np.arange(0, w, 0.5), noise, period=w)
    return list(zip(xs, h))


def layer(cr, pts, bottom, col, off=2.0):
    for d, c in ((off, dk(col, .6)), (0, col)):
        cr.move_to(pts[0][0] + d, bottom + 10)
        for x, y in pts:
            cr.line_to(x + d, y + d)
        cr.line_to(pts[-1][0] + d, bottom + 10); cr.close_path(); cr.set_source_rgba(*c); cr.fill()


def wrapped(cr, w, h, fn):
    for dx in (-w, 0, w):
        for dy in (-h, 0, h):
            cr.save(); cr.translate(dx, dy); fn(cr); cr.restore()


def backgrounds():
    def sky(cr, _):
        bands = [(0, NIGHT), (55, mix(NIGHT, SLATE, .5)), (95, SLATE), (125, mix(SLATE, DUST, .3)), (152, mix(NIGHT, CLAY, .25)),
                 (175, mix(NIGHT, CLAY, .12))]
        for k, (y, c) in enumerate(bands):
            if k == 0:
                cr.set_source_rgba(*c); cr.paint(); continue
            layer(cr, profile(480, y, [], 20 + k, 1.2), 280, c, 1.5)
        for x, y, r in ((40, 22, 1.6), (130, 48, 1.2), (215, 14, 1.4), (300, 40, 1.1), (395, 18, 1.7), (450, 55, 1.2), (85, 75, 1)):
            cr.save(); star4(x, y, r * 1.6)(cr); cr.set_source_rgba(*PAPER); cr.fill(); cr.restore()
        circ(371, 89, 17)(cr); cr.set_source_rgba(*dk(mix(SLATE, PAPER, .5), .7)); cr.fill()
        circ(369, 87, 17)(cr); cr.set_source_rgba(*mix(SLATE, PAPER, .5)); cr.fill()
    asset("mars_sky", sky, opaque=True)

    asset("mars_far", lambda cr, _: (
        layer(cr, profile(480, 62, [(70, 34, 30), (230, 52, 22), (390, 28, 38)], 5), 110, mix(CLAY, SLATE, .55), 2.5),
        layer(cr, profile(480, 92, [(150, 40, 26), (310, 30, 18), (450, 46, 30)], 6), 110, mix(CLAY, NIGHT, .4), 2.5)))
    asset("mars_near", lambda cr, _: (
        layer(cr, profile(480, 60, [(40, 18, 34), (200, 60, 20), (330, 14, 44), (420, 36, 16)], 7, 1.0), 90,
              mix(CLAY, NIGHT, .58), 3),
        layer(cr, profile(480, 80, [(110, 50, 14), (270, 40, 10)], 8, 1.0), 90, mix(CLAY, NIGHT, .7), 3)))

    rng = np.random.default_rng(11)
    stars = [(rng.uniform(0, 480), rng.uniform(0, 270), rng.uniform(1.2, 2.6), rng.random() < .25) for _ in range(34)]

    def space(cr, _):
        cr.set_source_rgba(*shade(C_PAL[0], .75)); cr.paint()

        def items(c):
            for x, y, r, gold in stars:
                star4(x, y, r)(c); c.set_source_rgba(*(MUSTARD if gold else PAPER)); c.fill()
            for x, y, r, col, band in ((350, 120, 26, DUST, CLAY), (90, 200, 9, TEAL, None)):
                circ(x + 2, y + 2, r)(c); c.set_source_rgba(*dk(col)); c.fill()
                circ(x, y, r)(c); c.set_source_rgba(*col); c.fill()
                if band:
                    c.save(); circ(x, y, r)(c); c.clip(); c.rectangle(x - r, y - 4, 2 * r, 7); c.set_source_rgba(*band); c.fill()
                    circ(x + r * .55, y + r * .5, r * .9)(c); c.set_source_rgba(*dk(col, .75)); c.fill(); c.restore()
        wrapped(cr, 480, 270, items)
    asset("space_far", space, opaque=True)

    def nebula(cr, _):
        def items(c):
            for y0, th, seed in ((60, 14, 31), (195, 20, 32)):
                top_ = profile(480, y0, [(60, 50, 22), (200, 30, 12), (360, 70, 26)], seed, 1.5)
                bot = profile(480, y0 + th, [(140, 60, -14), (300, 40, -8), (430, 30, -18)], seed + 9, 1.5)
                for d, col in ((2.5, dk(mix(NIGHT, SLATE, .55), .6)), (0, mix(NIGHT, SLATE, .55))):
                    c.move_to(top_[0][0] + d, top_[0][1] + d)
                    for x, y in top_[1:]:
                        c.line_to(x + d, y + d)
                    for x, y in reversed(bot):
                        c.line_to(x + d, y + d)
                    c.close_path(); c.set_source_rgba(*col); c.fill()
        wrapped(cr, 480, 270, items)
    asset("space_nebula", nebula)


# ------------------------------------------------------------------ sprites
def sprites():
    asset("ship_player", lambda cr, i: paper(cr, ship_pieces(flame=[4.5, 5.5, 3.8, 5][i])))
    asset("ship_parked", lambda cr, i: paper(cr, ship_pieces(legs=True)))
    pilots()
    asset("crawler_walk", lambda cr, i: crawler(cr, i))
    asset("crawler_hurt", lambda cr, i: crawler(cr, 0, hurt=True))
    asset("weaver", weaver)
    wardens()
    pickups()


# ------------------------------------------------------------------ preview
def preview():
    def get(root, aid, frame=0):
        e = MAN[aid]
        w, h = e["size"]
        return Image.open(os.path.join(ROOT, e["file"].replace("assets/generated", root))).convert("RGBA").crop(
            (frame * w, 0, (frame + 1) * w, h))

    def put(img, root, aid, x, y):      # place by pivot
        im = get(root, aid)
        px, py = MAN[aid]["pivot"]
        img.alpha_composite(im, (int(x - px), int(y - py)))

    def mars(root):
        img = get(root, "mars_sky").resize((480, 270))
        for aid, y0 in (("mars_far", 156), ("mars_near", 164)):
            im = get(root, aid)
            for k in range(2):
                img.alpha_composite(im, (k * 480 - 60, y0 - im.height))
        ts = Image.open(os.path.join(ROOT, MAN["tileset_mars"]["file"].replace("assets/generated", root))).convert("RGBA")
        t = lambda c, r: ts.crop((c * 16, r * 16, c * 16 + 16, r * 16 + 16))
        for x in range(0, 480, 16):
            img.alpha_composite(t(x // 16 % 3, 0), (x, 206))
            for y in range(222, 270, 16):
                img.alpha_composite(t(3 + x // 16 % 3, 0), (x, y))
        for k, c in enumerate((0, 1, 1, 2)):
            img.alpha_composite(t(c, 2), (40 + k * 16, 160))
        put(img, root, "pilot_idle", 120, 206)
        put(img, root, "crawler_walk", 200, 206)
        put(img, root, "rust_warden_idle", 330, 206)
        put(img, root, "landing_pad", 430, 206)
        put(img, root, "ship_parked", 430, 191)
        put(img, root, "data_core", 70, 150)
        put(img, root, "ore_iron", 160, 196)
        put(img, root, "module_thermal", 250, 190)
        put(img, root, "weaver", 230, 120)
        return img

    def space(root):
        img = get(root, "space_far").convert("RGBA")
        img.alpha_composite(get(root, "space_nebula"))
        put(img, root, "ship_player", 120, 135)
        for aid, x, y in (("asteroid_l", 300, 80), ("asteroid_m", 380, 170), ("asteroid_s", 250, 200), ("asteroid_s", 420, 60)):
            put(img, root, aid, x, y)
        return img

    sc = 2
    board = Image.new("RGB", (480 * sc * 2 + 30, 270 * sc * 2 + 90), (16, 16, 16))
    d = ImageDraw.Draw(board)
    f = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 22)
    for col, (name, root) in enumerate((("B+ (current)", "assets/generated"), ("A+C taste", "assets/style_ac"))):
        x = 10 + col * (480 * sc + 10)
        d.text((x, 10), name, fill=(240, 230, 210), font=f)
        for row, img in enumerate((mars(root), space(root))):
            board.paste(img.convert("RGB").resize((480 * sc, 270 * sc), Image.NEAREST), (x, 45 + row * (270 * sc + 35)))
    os.makedirs(os.path.join(ROOT, "tools", "art", "out"), exist_ok=True)
    board.save(os.path.join(ROOT, "tools", "art", "out", "style_ac_preview.png"))


if __name__ == "__main__":
    sprites()
    tiles()
    backgrounds()
    preview()
    print("style_ac overrides:", len(DONE), ", ".join(DONE))
