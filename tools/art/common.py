"""Shared bits for the production art scripts: palette v3, pixel helpers, save + manifest.

The palette and pixel helpers come from the approved concept generator
(concepts/bplus/make_bplus.py), so production art and concept share one source.
"""
import inspect
import math  # noqa: F401  (re-exported for the generators)
import os
import sys

sys.dont_write_bytecode = True   # keep concepts/ untouched (no __pycache__ there)
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(ROOT, "concepts", "bplus"))
# ponytail: helpers are imported from the concept script; copy them here if concepts/ is ever removed.
from make_bplus import *  # noqa: E402,F401,F403
from make_bplus import _ik  # noqa: E402,F401

GEN = os.path.join(ROOT, "assets", "generated")
MANIFEST = []
SKIPPED = []   # ids that exist in assets/custom/ (hand-made art always wins)


def _custom(rel):
    if os.path.exists(os.path.join(ROOT, "assets", "custom", rel)):
        SKIPPED.append(rel)
        return True
    return False
LICENSE = "original, project-owned"


def _entry(rel, size, frames, fps, pivot, extra):
    src = os.path.relpath(inspect.stack()[2].filename, ROOT)
    e = {"id": os.path.splitext(os.path.basename(rel))[0], "file": "assets/generated/" + rel,
         "size": size, "frames": frames, "fps": fps, "pivot": pivot, "source": src, "license": LICENSE}
    e.update(extra)
    MANIFEST.append(e)


def save(rel, frames, fps=0, pivot=None, **extra):
    """Save index-array frames as a horizontal RGBA strip and register it in the manifest."""
    if _custom(rel):
        return
    if not isinstance(frames, list):
        frames = [frames]
    h, w = frames[0].shape
    assert all(f.shape == (h, w) for f in frames), rel
    path = os.path.join(GEN, rel)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    to_rgba(np.concatenate(frames, 1)).save(path)
    _entry(rel, [w, h], len(frames), fps, pivot, extra)


def save_rgb(rel, a, **extra):
    """Opaque full-screen image (index array, no transparency)."""
    if _custom(rel):
        return
    path = os.path.join(GEN, rel)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    to_rgb(a).save(path)
    _entry(rel, [a.shape[1], a.shape[0]], 1, 0, [0, 0], extra)


def limb(w, h, a, b, L, bend, width):
    """Two-segment limb mask; returns (mask, joint, end)."""
    j, b = _ik(a, b, L, bend)
    m = Image.new("1", (w, h), 0)
    ImageDraw.Draw(m).line([a, j, b], fill=1, width=width, joint="curve")
    return np.array(m, bool), j, b


def box(w, h, x, y, bw, bh):
    m = np.zeros((h, w), bool)
    x, y = int(round(x)), int(round(y))
    m[max(0, y):max(0, y + bh), max(0, x):max(0, x + bw)] = True
    return m


def dilate(m):
    return m | shift(m, 0, 1) | shift(m, 0, -1) | shift(m, 1, 0) | shift(m, -1, 0)


def layer(a, mask, ramp, ldir=(1, -1), cuts=(0.2, 0.5, 0.82)):
    """Shade `mask` with a 4-step ramp and paste it over `a`."""
    t = blank(a.shape[1], a.shape[0])
    shade(t, mask, ramp, ldir, cuts)
    paste(a, t, 0, 0)


def icon(n, mask, ramp, ldir=(1, -1)):
    a = blank(n, n)
    shade(a, mask, ramp, ldir)
    return a


def pnoise2(w, h, cw, ch, rng):
    """Value noise that wraps on both axes (w/cw and h/ch must be integers)."""
    g = rng.random((ch, cw)).astype(np.float32)
    g = Image.fromarray(np.tile(g, (3, 3)), "F").resize((3 * w, 3 * h), Image.BICUBIC)
    return np.clip(np.array(g)[h:2 * h, w:2 * w], 0, 1)
