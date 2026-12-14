#!/usr/bin/env python3
"""Generate the three art-direction concepts for SpaceHopper.

Reproducible: run `python3 concepts/make_concepts.py` from the repo root.
Outputs (all in concepts/):
  a_mission_patch.svg / .png   - bold-outline flat vector
  b_pixel_survey.png           - 1x pixel source sheets + 4x preview
  c_cut_paper.svg / .png       - layered paper cut-outs, no outlines
  board.png                    - all three side by side for comparison
Each concept shows: ship, enemy, environment tile (tiled), UI button, palette.
Needs only pycairo + Pillow. Fonts: Lato (OFL), DejaVu Sans (free).
"""
import math, os
import cairo
from PIL import Image, ImageDraw, ImageFont

OUT = os.path.dirname(os.path.abspath(__file__))
W, H = 640, 400  # one concept panel


def hexc(h, a=1.0):
    h = h.lstrip("#")
    return (int(h[0:2], 16) / 255, int(h[2:4], 16) / 255, int(h[4:6], 16) / 255, a)


def poly(cr, pts):
    cr.move_to(*pts[0])
    for p in pts[1:]:
        cr.line_to(*p)
    cr.close_path()


def rrect(cr, x, y, w, h, r):
    cr.new_sub_path()
    cr.arc(x + w - r, y + r, r, -math.pi / 2, 0)
    cr.arc(x + w - r, y + h - r, r, 0, math.pi / 2)
    cr.arc(x + r, y + h - r, r, math.pi / 2, math.pi)
    cr.arc(x + r, y + r, r, math.pi, 1.5 * math.pi)
    cr.close_path()


def label(cr, x, y, text, col, size=12, font="Lato", bold=False):
    cr.select_font_face(font, cairo.FONT_SLANT_NORMAL,
                        cairo.FONT_WEIGHT_BOLD if bold else cairo.FONT_WEIGHT_NORMAL)
    cr.set_font_size(size)
    cr.set_source_rgba(*hexc(col))
    cr.move_to(x, y)
    cr.show_text(text)


def swatches(cr, pal, x, y, ink):
    for i, c in enumerate(pal):
        cr.rectangle(x + i * 26, y, 22, 22)
        cr.set_source_rgba(*hexc(c))
        cr.fill_preserve()
        cr.set_source_rgba(*hexc(ink))
        cr.set_line_width(1)
        cr.stroke()


# ---------------------------------------------------------------- A: Mission Patch
A_PAL = ["#1b1f22", "#f3e6cc", "#e8b26a", "#c4532b", "#7a2e1d", "#2f7f7a", "#1f4a4c"]
INK, CREAM, SAND, RUST, OXIDE, TEAL, DTEAL = A_PAL


def a_fill_stroke(cr, fill, lw=3):
    cr.set_source_rgba(*hexc(fill))
    cr.fill_preserve()
    cr.set_source_rgba(*hexc(INK))
    cr.set_line_width(lw)
    cr.set_line_join(cairo.LINE_JOIN_ROUND)
    cr.stroke()


def draw_a(cr):
    cr.set_source_rgba(*hexc(DTEAL)); cr.paint()
    # starfield: few, small, no glow
    for sx, sy in [(40, 30), (210, 70), (330, 24), (480, 60), (600, 110), (90, 150), (420, 150)]:
        cr.rectangle(sx, sy, 2, 2); cr.set_source_rgba(*hexc(CREAM, .7)); cr.fill()
    label(cr, 20, 28, "A  Mission Patch", CREAM, 16, bold=True)
    label(cr, 20, 46, "flat vector, one 3px ink line, 7 colours", SAND, 11)

    # ship (faces right) at ~ (70..230, 80..150)
    cr.save(); cr.translate(60, 80)
    poly(cr, [(10, 30), (40, 10), (60, 4), (80, 30), (60, 56), (40, 50)])  # rear fin block
    a_fill_stroke(cr, RUST)
    poly(cr, [(20, 22), (110, 18), (150, 32), (110, 46), (20, 42)])  # fuselage
    a_fill_stroke(cr, CREAM)
    poly(cr, [(96, 22), (122, 24), (134, 32), (96, 32)])  # canopy
    a_fill_stroke(cr, TEAL)
    cr.rectangle(30, 30, 52, 6); a_fill_stroke(cr, RUST, 2)  # stripe
    poly(cr, [(8, 26), (20, 24), (20, 40), (8, 38)])  # nozzle
    a_fill_stroke(cr, INK)
    poly(cr, [(-14, 28), (6, 30), (6, 34), (-14, 36)])  # flame: flat, no glow
    cr.set_source_rgba(*hexc(SAND)); cr.fill()
    cr.restore()
    label(cr, 70, 172, "ship", SAND, 11)

    # enemy: three-legged rust crawler drone
    cr.save(); cr.translate(300, 70)
    for lx, ex in [(18, 0), (40, 40), (62, 80)]:
        cr.move_to(lx, 54); cr.line_to(ex, 92)
        cr.set_source_rgba(*hexc(INK)); cr.set_line_width(5); cr.stroke()
    cr.arc(40, 46, 32, math.pi, 2 * math.pi); cr.close_path(); a_fill_stroke(cr, OXIDE)
    rrect(cr, 4, 44, 72, 16, 6); a_fill_stroke(cr, RUST)
    cr.arc(40, 34, 11, 0, 2 * math.pi); a_fill_stroke(cr, CREAM)
    cr.arc(43, 34, 5, 0, 2 * math.pi); cr.set_source_rgba(*hexc(INK)); cr.fill()
    cr.restore()
    label(cr, 310, 182, "enemy", SAND, 11)

    # environment tile 64x64, shown tiled 3x2
    def tile(cr):
        cr.rectangle(0, 0, 64, 64); cr.set_source_rgba(*hexc(RUST)); cr.fill()
        cr.rectangle(0, 0, 64, 14); cr.set_source_rgba(*hexc(SAND)); cr.fill()
        cr.move_to(0, 14); cr.line_to(64, 14)
        cr.set_source_rgba(*hexc(INK)); cr.set_line_width(3); cr.stroke()
        for y in (30, 46):
            cr.move_to(0, y); cr.curve_to(20, y - 4, 40, y + 4, 64, y)
            cr.set_source_rgba(*hexc(OXIDE)); cr.set_line_width(3); cr.stroke()
        for px, py, r in [(14, 38, 4), (44, 54, 3), (50, 24, 3)]:
            cr.arc(px, py, r, 0, 2 * math.pi); a_fill_stroke(cr, SAND, 2)
    for i in range(3):
        for j in range(2):
            cr.save(); cr.translate(440 + i * 64, 100 + j * 64); tile(cr); cr.restore()
    label(cr, 440, 248, "Mars ground tile (64 px, tiles seamlessly)", SAND, 11)

    # UI button: hard offset shadow, no blur
    rrect(cr, 66, 266, 200, 56, 10); cr.set_source_rgba(*hexc(INK)); cr.fill()
    rrect(cr, 60, 260, 200, 56, 10); a_fill_stroke(cr, CREAM)
    poly(cr, [(84, 276), (104, 288), (84, 300)]); a_fill_stroke(cr, RUST, 2)
    label(cr, 118, 296, "Launch", INK, 22, bold=True)
    label(cr, 60, 340, "button (min. 56 px touch height)", SAND, 11)

    swatches(cr, A_PAL, 440, 300, INK)
    label(cr, 440, 290, "palette", SAND, 11)


# ---------------------------------------------------------------- C: Cut Paper
C_PAL = ["#1e2d33", "#33505a", "#efe3d0", "#d9a441", "#c98a6b", "#9c5a45", "#7d8c5a"]
NIGHT, SLATE, PAPER, MUSTARD, DUST, CLAY, OLIVE = C_PAL


def shade(h, k=0.72):
    r, g, b, _ = hexc(h)
    return (r * k, g * k, b * k, 1)


def paper(cr, path_fn, col, off=4):
    """Layer = a darker copy offset down-right, then the piece. No outline, no blur."""
    cr.save(); cr.translate(off, off); path_fn(cr); cr.set_source_rgba(*shade(col, .55)); cr.fill(); cr.restore()
    path_fn(cr); cr.set_source_rgba(*hexc(col)); cr.fill()


def draw_c(cr):
    cr.set_source_rgba(*hexc(NIGHT)); cr.paint()
    # a big pale planet arc, flat
    cr.arc(600, 420, 220, 0, 2 * math.pi); cr.set_source_rgba(*hexc(SLATE)); cr.fill()
    label(cr, 20, 28, "C  Cut Paper", PAPER, 16, bold=True)
    label(cr, 20, 46, "layered flat shapes, hard paper shadows, no lines", DUST, 11)

    # ship
    cr.save(); cr.translate(60, 84)
    paper(cr, lambda c: poly(c, [(0, 20), (40, 0), (50, 0), (40, 24)]), CLAY)  # top fin
    paper(cr, lambda c: poly(c, [(0, 44), (40, 64), (50, 64), (40, 40)]), CLAY)  # bottom fin
    paper(cr, lambda c: (c.move_to(4, 22), c.line_to(100, 18), c.curve_to(150, 22, 150, 42, 100, 46),
                         c.line_to(4, 42), c.close_path()), PAPER)
    paper(cr, lambda c: (c.arc(104, 32, 10, 0, 2 * math.pi)), MUSTARD, 2)
    paper(cr, lambda c: c.rectangle(-16, 27, 18, 10), MUSTARD, 2)
    cr.restore()
    label(cr, 70, 172, "ship", DUST, 11)

    # enemy: drifting spore-jelly
    cr.save(); cr.translate(300, 70)
    for i, lx in enumerate((14, 30, 46, 62)):
        paper(cr, lambda c, lx=lx, i=i: (c.move_to(lx, 46), c.curve_to(lx - 8, 70, lx + 8, 80, lx - 2 + (i % 2) * 4, 100),
                                         c.line_to(lx + 5, 100), c.curve_to(lx + 12, 80, lx - 2, 70, lx + 8, 46), c.close_path()), OLIVE, 3)
    def dome(c):
        c.move_to(0, 48); c.curve_to(0, -8, 80, -8, 80, 48)
        for k in range(4):
            c.curve_to(80 - k * 20 - 5, 58, 80 - k * 20 - 15, 58, 80 - (k + 1) * 20, 48)
        c.close_path()
    paper(cr, dome, DUST)
    paper(cr, lambda c: c.arc(28, 26, 6, 0, 2 * math.pi), NIGHT, 2)
    paper(cr, lambda c: c.arc(52, 26, 6, 0, 2 * math.pi), NIGHT, 2)
    cr.restore()
    label(cr, 310, 182, "enemy", DUST, 11)

    # tile: stacked strata, each layer casts onto the next
    def tile(cr):
        cr.rectangle(0, 0, 64, 64); cr.set_source_rgba(*hexc(CLAY)); cr.fill()
        cr.rectangle(0, 0, 64, 18); cr.set_source_rgba(*hexc(DUST)); cr.fill()
        cr.rectangle(0, 18, 64, 4); cr.set_source_rgba(*shade(CLAY, .6)); cr.fill()
        cr.move_to(0, 40); cr.curve_to(22, 34, 42, 46, 64, 40); cr.line_to(64, 64); cr.line_to(0, 64); cr.close_path()
        cr.set_source_rgba(*shade(CLAY, .8)); cr.fill()
        for px, py in [(12, 30), (46, 52)]:
            cr.arc(px + 2, py + 2, 4, 0, 2 * math.pi); cr.set_source_rgba(*shade(CLAY, .55)); cr.fill()
            cr.arc(px, py, 4, 0, 2 * math.pi); cr.set_source_rgba(*hexc(PAPER)); cr.fill()
    for i in range(3):
        for j in range(2):
            cr.save(); cr.translate(440 + i * 64, 100 + j * 64); tile(cr); cr.restore()
    label(cr, 440, 248, "Mars ground tile (64 px)", DUST, 11)

    # button: paper tab, slightly rotated
    cr.save(); cr.translate(160, 288); cr.rotate(math.radians(-2))
    paper(cr, lambda c: rrect(c, -100, -28, 200, 56, 4), PAPER, 5)
    paper(cr, lambda c: c.rectangle(-100, -28, 14, 56), MUSTARD, 0)
    label(cr, -62, 9, "Launch", NIGHT, 22, bold=True)
    cr.restore()
    label(cr, 60, 340, "button", DUST, 11)

    swatches(cr, C_PAL, 440, 300, NIGHT)
    label(cr, 440, 290, "palette", DUST, 11)


# ---------------------------------------------------------------- B: Pixel Survey
B_PAL = {".": None, "k": "#14161b", "d": "#3b2a26", "r": "#8a3b22", "o": "#d0773a",
         "s": "#f0c27b", "c": "#f6ecd6", "t": "#3d6f6a", "m": "#8fb8a4"}

B_SHIP = """
........................
.......kkk..............
......krrrk.............
.....krrrrkkkkkkk.......
..kkkkccccccccccckk.....
.kddkcccccccccccccckk...
osdddkcccrrrrcccttmckk..
ssdddkcccrrrrccctttcck..
osdddkcccccccccccccckk..
.kddkcccccccccccccckk...
..kkkkccccccccccckk.....
.....krrrrkkkkkkk.......
......krrrk.............
.......kkk..............
........................
........................"""

B_ENEMY = """
................
.....kkkkkk.....
...kkrrrrrrkk...
..krrrrrrrrrrk..
.krrrkccckrrrrk.
.krrrcckkcrrrrk.
.krrrcckkcrrrrk.
.krrrkcccrrrrrk.
.kddddddddddddk.
.kkkkkkkkkkkkkk.
..k..k....k..k..
..k...k..k...k..
.k....k..k....k.
.k.....kk.....k.
kk.....kk.....kk
................"""

B_TILE = """
ssssssssssssssss
sssossssssssosss
oooooooooooooooo
kkkkkkkkkkkkkkkk
rrrrrrrrrrrrrrrr
rrrrsrrrrrrrrrrr
rrrrrrrrrrdrrrrr
rrdrrrrrrrrrrrrr
dddrrrrrrrrrrddd
rrrdddddddddrrrr
rrrrrrrrrrrrrrrr
rrrrrrsrrrrrrrrr
rrrrrrrrrrrrrdrr
rdrrrrrrrrrrrrrr
ddddrrrrrrrrdddd
rrrrdddddddddrrr"""

# tiny 3x5 font for the button label
FONT = {"L": ["x..", "x..", "x..", "x..", "xxx"], "A": [".x.", "x.x", "xxx", "x.x", "x.x"],
        "U": ["x.x", "x.x", "x.x", "x.x", "xxx"], "N": ["x.x", "xxx", "xxx", "x.x", "x.x"],
        "C": [".xx", "x..", "x..", "x..", ".xx"], "H": ["x.x", "x.x", "xxx", "x.x", "x.x"]}


def sprite(rows):
    rows = [r for r in rows.strip("\n").split("\n")]
    im = Image.new("RGBA", (len(rows[0]), len(rows)), (0, 0, 0, 0))
    for y, r in enumerate(rows):
        for x, ch in enumerate(r):
            if B_PAL.get(ch):
                im.putpixel((x, y), tuple(int(B_PAL[ch][i:i + 2], 16) for i in (1, 3, 5)) + (255,))
    return im


def b_button():
    im = Image.new("RGBA", (48, 16), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    rgb = lambda k: tuple(int(B_PAL[k][i:i + 2], 16) for i in (1, 3, 5))
    d.rectangle([1, 2, 47, 15], fill=rgb("k"))            # hard shadow
    d.rectangle([0, 0, 46, 13], fill=rgb("k"))
    d.rectangle([1, 1, 45, 12], fill=rgb("c"))
    d.line([1, 12, 45, 12], fill=rgb("s"))                 # bottom bevel, 1 px
    x = 9
    for ch in "LAUNCH":
        for yy, row in enumerate(FONT[ch]):
            for xx, p in enumerate(row):
                if p == "x":
                    im.putpixel((x + xx, 4 + yy), rgb("k") + (255,))
        x += 5
    return im


def draw_b():
    S = 4  # preview scale (nearest neighbour; game uses integer scaling too)
    bg = tuple(int(B_PAL["t"][i:i + 2], 16) for i in (1, 3, 5))
    im = Image.new("RGB", (W, H), (20, 38, 40)); d = ImageDraw.Draw(im)
    for sx, sy in [(40, 30), (210, 70), (330, 24), (480, 60), (600, 110), (90, 150), (420, 150)]:
        d.rectangle([sx, sy, sx + 3, sy + 3], fill=(246, 236, 214))
    f = lambda s, b=False: ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans%s.ttf" % ("-Bold" if b else ""), s)
    d.text((20, 12), "B  Pixel Survey", fill=(246, 236, 214), font=f(16, True))
    d.text((20, 34), "16-32 px pixel art, 8-colour palette, integer scaling", fill=(240, 194, 123), font=f(11))
    parts = {"ship": sprite(B_SHIP), "enemy": sprite(B_ENEMY), "tile": sprite(B_TILE), "button": b_button()}
    for name, p in parts.items():
        p.save(os.path.join(OUT, f"b_{name}_1x.png"))
    up = lambda p: p.resize((p.width * S, p.height * S), Image.NEAREST)
    im.paste(up(parts["ship"]), (60, 84), up(parts["ship"]))
    d.text((70, 160), "ship 24x16", fill=(240, 194, 123), font=f(11))
    im.paste(up(parts["enemy"]), (300, 64), up(parts["enemy"]))
    d.text((310, 170), "enemy 16x16", fill=(240, 194, 123), font=f(11))
    t = up(parts["tile"])
    for i in range(3):
        for j in range(2):
            im.paste(t, (440 + i * 64, 100 + j * 64))
    d.text((440, 236), "Mars ground tile 16x16 (x4)", fill=(240, 194, 123), font=f(11))
    bt = up(parts["button"])
    im.paste(bt, (60, 260), bt)
    d.text((60, 330), "button 48x16 (x4)", fill=(240, 194, 123), font=f(11))
    d.text((440, 278), "palette", fill=(240, 194, 123), font=f(11))
    for i, k in enumerate("kdrosctm"):
        c = tuple(int(B_PAL[k][n:n + 2], 16) for n in (1, 3, 5))
        d.rectangle([440 + i * 24, 300, 460 + i * 24, 320], fill=c, outline=(20, 22, 27))
    im.save(os.path.join(OUT, "b_pixel_survey.png"))
    return im


def vector(name, fn):
    svg = cairo.SVGSurface(os.path.join(OUT, name + ".svg"), W, H)
    fn(cairo.Context(svg)); svg.finish()
    png = cairo.ImageSurface(cairo.FORMAT_ARGB32, W, H)
    fn(cairo.Context(png)); png.write_to_png(os.path.join(OUT, name + ".png"))
    return Image.open(os.path.join(OUT, name + ".png")).convert("RGB")


if __name__ == "__main__":
    a = vector("a_mission_patch", draw_a)
    b = draw_b()
    c = vector("c_cut_paper", draw_c)
    board = Image.new("RGB", (W, H * 3 + 20), (12, 12, 12))
    for i, p in enumerate((a, b, c)):
        board.paste(p, (0, i * (H + 10)))
    board.save(os.path.join(OUT, "board.png"))
    print("wrote concepts to", OUT)
