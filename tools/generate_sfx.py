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
# Replaced by CC0 recordings (tools/prepare_cc0_assets.py, M11b): still
# synthesised, so the random sequence of the others does not change, but not saved.
CC0 = {"shot_rifle", "shot_carbine", "shot_dmr", "shot_distant", "amb_wind", "amb_birds",
       "amb_crickets", "amb_rain"} | {f"footstep_{i}" for i in range(4)}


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
    if name in CC0:
        return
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
# --- M11: ambience loops, distant gunfire, radio --------------------------------
# Separate generator so the sounds above stay byte-identical.
amb = np.random.default_rng(20261204)
ASR = 22050  # ambience at half rate: it has no content above 10 kHz


def save_rate(name, x, rate):
    if name in CC0:
        return
    OUT.mkdir(parents=True, exist_ok=True)
    data = (np.clip(x, -1, 1) * 32767).astype(np.int16)
    with wave.open(str(OUT / f"{name}.wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(rate)
        w.writeframes(data.tobytes())


def lp(x, cutoff, rate):
    """One-pole low-pass, vectorised enough for long loops (block IIR)."""
    a = np.exp(-2 * np.pi * cutoff / rate)
    y = np.empty_like(x)
    acc = 0.0
    for i in range(len(x)):
        acc = (1 - a) * x[i] + a * acc
        y[i] = acc
    return y


def loop(x, fade_s, rate):
    """Seamless loop: the tail is cross-faded into the head."""
    f = int(fade_s * rate)
    ramp = np.linspace(0, 1, f)
    head = x[:f] * ramp + x[-f:] * (1 - ramp)
    return np.concatenate([head, x[f:-f]])


def ta(dur):
    return np.arange(int(ASR * dur)) / ASR


# Wind: low-passed noise with slow gusts.
dur = 10.0
tt = ta(dur + 1.0)
gust = 0.55 + 0.45 * np.sin(2 * np.pi * 0.11 * tt + 1.3) * np.sin(2 * np.pi * 0.047 * tt)
wind = lp(amb.standard_normal(len(tt)), 380, ASR) * gust
save_rate("amb_wind", norm(loop(wind, 1.0, ASR), 0.5), ASR)

# Day birds: sparse chirps (fast falling sine sweeps) over silence.
x = np.zeros(len(tt))
for _ in range(26):
    start = amb.uniform(0, dur - 0.4)
    f0 = amb.uniform(2600, 4800)
    notes = amb.integers(2, 6)
    for k in range(notes):
        s0 = int((start + k * 0.09) * ASR)
        nt = np.arange(int(0.07 * ASR)) / ASR
        sweep = np.sin(2 * np.pi * (f0 * nt - 9000 * nt * nt))
        x[s0:s0 + len(nt)] += sweep * np.exp(-nt / 0.03) * amb.uniform(0.2, 0.6)
save_rate("amb_birds", norm(loop(x, 0.4, ASR), 0.35), ASR)

# Night crickets: pulsed narrow tone around 4.5 kHz.
pulse = (np.sin(2 * np.pi * 28 * tt) > 0.2).astype(float) * (np.sin(2 * np.pi * 0.7 * tt) > -0.3)
cr = np.sin(2 * np.pi * 4500 * tt) * lp(pulse, 120, ASR)
cr2 = np.sin(2 * np.pi * 4150 * tt) * lp((np.sin(2 * np.pi * 23 * tt + 1) > 0.4).astype(float), 120, ASR) * 0.6
save_rate("amb_crickets", norm(loop(cr + cr2, 0.5, ASR), 0.25), ASR)

# Rain: dense high noise plus random drops.
rain = lp(amb.standard_normal(len(tt)), 3500, ASR) - lp(amb.standard_normal(len(tt)), 300, ASR) * 0.3
drops = (amb.random(len(tt)) > 0.9985).astype(float) * amb.uniform(0.5, 1.0, len(tt))
rain += lp(drops, 2000, ASR) * 4.0
save_rate("amb_rain", norm(loop(rain, 1.0, ASR), 0.55), ASR)

# Distant gunshot: muffled thump with a long rolling echo.
dt = t(2.5)
n = len(dt)
thump = lowpass(amb.standard_normal(n), 300) * env(2.5, 0.004, 0.08)
roll = lowpass(amb.standard_normal(n), 180) * env(2.5, 0.15, 0.7) * 0.6
echo = np.roll(thump, int(0.45 * SR)) * 0.35
save("shot_distant", norm(thump + roll + echo, 0.8))

# Radio squelch: short noise burst with a band-passed click.
rt = t(0.18)
burst = highpass(lowpass(amb.standard_normal(len(rt)), 3500), 600) * env(0.18, 0.002, 0.06)
save("radio", norm(burst, 0.45))
print("sfx written to", OUT)
