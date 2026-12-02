#!/usr/bin/env python3
"""Generates the project's placeholder sound effects procedurally.

All sounds are original (synthesised noise/tones), deterministic (fixed seed)
and released under the project's own licence. Run from the repo root:
    python3 tools/generate_sfx.py
Requires numpy.
"""
import wave
from pathlib import Path

import numpy as np

SR = 44100
OUT = Path(__file__).resolve().parent.parent / "assets" / "audio" / "sfx"
rng = np.random.default_rng(20261202)


def t(dur):
    return np.arange(int(SR * dur)) / SR


def lowpass(x, cutoff):
    a = np.exp(-2 * np.pi * cutoff / SR)
    y = np.empty_like(x)
    acc = 0.0
    for i, v in enumerate(x):
        acc = (1 - a) * v + a * acc
        y[i] = acc
    return y


def highpass(x, cutoff):
    return x - lowpass(x, cutoff)


def env(dur, attack, decay):
    tt = t(dur)
    e = np.minimum(tt / max(attack, 1e-4), 1.0) * np.exp(-tt / decay)
    return e


def norm(x, peak=0.9):
    m = np.max(np.abs(x)) or 1.0
    return x / m * peak


def save(name, x):
    OUT.mkdir(parents=True, exist_ok=True)
    data = (np.clip(x, -1, 1) * 32767).astype(np.int16)
    with wave.open(str(OUT / f"{name}.wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())


def gunshot(name, dur, crack_decay, body_cut, boom_freq, tail_decay):
    n = len(t(dur))
    noise = rng.standard_normal(n)
    crack = highpass(noise, 2500) * env(dur, 0.0005, crack_decay)
    body = lowpass(noise, body_cut) * env(dur, 0.001, crack_decay * 4)
    tt = t(dur)
    boom = np.sin(2 * np.pi * boom_freq * tt * np.exp(-tt * 6)) * env(dur, 0.002, 0.09)
    tail = lowpass(rng.standard_normal(n), 900) * env(dur, 0.02, tail_decay) * 0.35
    save(name, norm(crack * 0.9 + body * 1.2 + boom * 0.8 + tail))


def click(name, freqs, dur=0.08, decay=0.012, noise_amt=0.6):
    tt = t(dur)
    x = sum(np.sin(2 * np.pi * f * tt) for f in freqs) / len(freqs)
    x = x * 0.5 + highpass(rng.standard_normal(len(tt)), 1500) * noise_amt
    save(name, norm(x * env(dur, 0.0003, decay), 0.7))


def footstep(name, cut, decay):
    dur = 0.22
    n = len(t(dur))
    x = lowpass(rng.standard_normal(n), cut) * env(dur, 0.004, decay)
    grit = highpass(rng.standard_normal(n), 3000) * env(dur, 0.002, decay * 0.4) * 0.15
    save(name, norm(x + grit, 0.6))


gunshot("shot_rifle", 1.4, 0.012, 1800, 70, 0.35)
gunshot("shot_carbine", 1.2, 0.010, 2200, 85, 0.28)
gunshot("shot_dmr", 1.8, 0.016, 1400, 55, 0.5)
click("dry_fire", [2400, 3900], 0.06, 0.008)
click("mag_out", [900, 1500], 0.15, 0.03, 0.4)
click("mag_in", [700, 1300, 2100], 0.12, 0.02, 0.5)
click("bolt", [500, 1800, 3100], 0.2, 0.04, 0.7)
click("fire_mode", [3000], 0.05, 0.006, 0.3)
for i in range(4):
    footstep(f"footstep_{i}", 500 + i * 120, 0.035 + i * 0.006)

# Impacts
n = len(t(0.3))
save("impact_hard", norm(highpass(rng.standard_normal(n), 1800) * env(0.3, 0.0005, 0.02), 0.6))
save("impact_flesh", norm(lowpass(rng.standard_normal(n), 400) * env(0.3, 0.002, 0.04), 0.7))

# Door: rising creak + latch
tt = t(1.0)
creak = np.sin(2 * np.pi * (180 + 120 * tt) * tt + 3 * np.sin(2 * np.pi * 23 * tt)) * env(1.0, 0.05, 0.4) * 0.4
latch = np.concatenate([np.zeros(int(SR * 0.02)), highpass(rng.standard_normal(int(SR * 0.05)), 1500) * env(0.05, 0.0005, 0.01)])
latch = np.pad(latch, (0, len(tt) - len(latch)))
save("door", norm(creak + latch * 0.8, 0.7))

# Bandage: fabric rustle
tt = t(1.2)
mod = 0.5 + 0.5 * np.abs(np.sin(2 * np.pi * 3.5 * tt))
save("bandage", norm(highpass(lowpass(rng.standard_normal(len(tt)), 5000), 800) * mod * env(1.2, 0.05, 0.8), 0.5))

# Ammo crate / pickup
click("pickup", [600, 1100], 0.25, 0.06, 0.5)
print("sfx written to", OUT)
