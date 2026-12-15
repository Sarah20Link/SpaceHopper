"""Procedural sound effects (stdlib only): 16-bit mono WAV, 22050 Hz -> assets/generated/sfx/.

Soft by design: sine/triangle tones, low-passed noise, short attack and smooth decay, peak 0.5.
"""
import math
import os
import random
import struct
import wave

from common import GEN, LICENSE, MANIFEST, ROOT, _custom

SR = 22050


def tone(dur, f0, f1=None, wave_="sine", vib=0.0):
    """Frequency sweep f0 -> f1 (exponential)."""
    f1 = f1 or f0
    n = int(dur * SR)
    out, ph = [], 0.0
    for i in range(n):
        t = i / n
        f = f0 * (f1 / f0) ** t * (1 + vib * math.sin(2 * math.pi * 7 * i / SR))
        ph += f / SR
        p = ph % 1.0
        if wave_ == "sine":
            v = math.sin(2 * math.pi * p)
        elif wave_ == "tri":
            v = 4 * abs(p - 0.5) - 1
        else:                                   # soft saw: first 4 harmonics only
            v = sum(math.sin(2 * math.pi * p * k) / k for k in range(1, 5)) * 0.6
        out.append(v)
    return out


def noise(dur, cutoff0=0.3, cutoff1=None, seed=1):
    """Low-passed noise; cutoff is the one-pole coefficient (0..1, higher = brighter)."""
    rnd = random.Random(seed)
    cutoff1 = cutoff1 if cutoff1 is not None else cutoff0
    n = int(dur * SR)
    out, y = [], 0.0
    for i in range(n):
        c = cutoff0 + (cutoff1 - cutoff0) * i / n
        y += c * (rnd.uniform(-1, 1) - y)
        out.append(y * 1.8)
    return out


def env(x, attack=0.005, decay_pow=2.0):
    n = len(x)
    a = max(1, int(attack * SR))
    return [v * min(1.0, i / a) * (1 - i / n) ** decay_pow for i, v in enumerate(x)]


def mix(*tracks):
    n = max(len(t) for t in tracks)
    return [sum(t[i] for t in tracks if i < len(t)) for i in range(n)]


def gain(x, g):
    return [v * g for v in x]


def seq(*parts):
    return [v for p in parts for v in p]


def write(name, x, peak=0.5):
    if _custom(f"sfx/{name}.wav"):
        return
    m = max(1e-9, max(abs(v) for v in x))
    x = [v / m * peak for v in x]
    path = os.path.join(GEN, "sfx", name + ".wav")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(b"".join(struct.pack("<h", int(v * 32767)) for v in x))
    MANIFEST.append({"id": "sfx_" + name, "file": f"assets/generated/sfx/{name}.wav", "size": None,
                     "frames": None, "fps": None, "pivot": None, "duration_s": round(len(x) / SR, 3),
                     "sample_rate": SR, "source": os.path.relpath(__file__, ROOT), "license": LICENSE})


def build():
    write("shoot", env(tone(0.09, 1100, 420, "tri"), decay_pow=1.5), 0.45)
    write("enemy_shoot", env(tone(0.13, 520, 230, "tri", vib=0.04), decay_pow=1.5), 0.42)
    write("hit", env(mix(gain(noise(0.07, 0.35, 0.1, 2), 0.8), tone(0.07, 220, 140)), decay_pow=2.5), 0.5)
    write("explode", env(mix(noise(0.6, 0.25, 0.03, 3), gain(tone(0.6, 90, 38), 0.8)), 0.004, 1.6), 0.55)
    write("pickup", seq(env(tone(0.06, 880)), env(tone(0.06, 1320)), env(tone(0.12, 1760), decay_pow=2.5)), 0.4)
    write("jump", env(tone(0.15, 300, 720, "tri"), 0.01, 1.8), 0.4)
    write("dash", env(noise(0.2, 0.05, 0.4, 4), 0.03, 1.5), 0.45)
    write("hurt", env(mix(tone(0.22, 520, 150, "tri"), gain(noise(0.1, 0.3, 0.1, 5), 0.5)), decay_pow=1.4), 0.5)
    write("gate_open", env(mix(gain(noise(0.8, 0.04, 0.08, 6), 0.9), tone(0.8, 110, 230, "tri")), 0.08, 1.2), 0.5)
    write("boss_roar", env(mix(tone(0.85, 95, 70, "saw", vib=0.05), gain(noise(0.85, 0.06, 0.03, 7), 0.6)),
                           0.06, 1.3), 0.55)
    write("ui_tap", env(tone(0.035, 1250), 0.002, 2.0), 0.3)
    write("arrive", seq(*[env(tone(d, f), 0.005, 1.6) for f, d in
                          ((523.25, 0.12), (659.25, 0.12), (783.99, 0.12), (1046.5, 0.35))]), 0.42)


def build_m4():
    write("ice_crack", seq(env(noise(0.04, 0.9, 0.6, 11), 0.001, 2.5), env(noise(0.03, 0.8, 0.5, 12), 0.001, 2.5),
                           env(mix(noise(0.18, 0.7, 0.2, 13), gain(tone(0.18, 1800, 600, "tri"), 0.4)), 0.001, 2.2)), 0.5)
    write("freeze", env(mix(tone(0.5, 700, 2100, "sine", vib=0.03), gain(noise(0.5, 0.5, 0.9, 14), 0.35)), 0.04, 1.4), 0.4)
    write("spore_puff", env(mix(noise(0.3, 0.12, 0.04, 15), gain(tone(0.3, 220, 130, "sine"), 0.5)), 0.02, 1.8), 0.45)
    write("boss_roar_maw", env(mix(tone(1.2, 72, 48, "saw", vib=0.04), gain(noise(1.2, 0.05, 0.02, 16), 0.7),
                                   gain(noise(1.2, 0.6, 0.3, 17), 0.12)), 0.08, 1.2), 0.55)
    write("boss_roar_tyrant", env(mix(tone(1.0, 150, 95, "saw", vib=0.09), gain(tone(1.0, 225, 140, "tri", vib=0.07), 0.4),
                                      gain(noise(1.0, 0.1, 0.05, 18), 0.5)), 0.05, 1.4), 0.55)
