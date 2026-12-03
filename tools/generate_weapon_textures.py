#!/usr/bin/env python3
"""Generates the project's own tileable weapon surface textures (no UVs needed: used triplanar).

Deterministic (fixed seed), original, released under the project's licence. Output in assets/textures/weapons/,
512 px, tileable, white-ish albedo so the material colour tints it:
- <finish>_albedo.png     mottling, wear and grime
- <finish>_rough.png      roughness (grey = value)
- <finish>_normal.png     normal map (OpenGL, +Y up)
Finishes: metal (parkerized steel / anodised aluminium with fine scratches), polymer (stippled
injection-moulded plastic), rubber (fine grain).
Run from the repo root:  python3 tools/generate_weapon_textures.py   (numpy + Pillow)
"""
from pathlib import Path

import numpy as np
from PIL import Image

OUT = Path(__file__).resolve().parent.parent / "assets" / "textures" / "weapons"
N = 512
rng = np.random.default_rng(20261204)


def spectral(beta, lo=1.0):
    """Tileable noise with a 1/f^beta spectrum, normalised to [0, 1]."""
    fx = np.fft.fftfreq(N)[None, :]
    fy = np.fft.fftfreq(N)[:, None]
    f = np.sqrt(fx * fx + fy * fy) * N
    amp = np.where(f < lo, 0.0, 1.0 / np.maximum(f, 1.0) ** beta)
    phase = rng.random((N, N)) * 2 * np.pi
    a = np.real(np.fft.ifft2(amp * np.exp(1j * phase)))
    return (a - a.min()) / (a.max() - a.min())


def scratches(count, length, width=1.0, angle_spread=np.pi):
    """Tileable layer of thin straight scratches (wraps at the edges)."""
    out = np.zeros((N, N), np.float32)
    for _ in range(count):
        x, y = rng.random(2) * N
        a = rng.random() * angle_spread
        ln = length * (0.3 + rng.random())
        strength = 0.4 + 0.6 * rng.random()
        for t in np.linspace(0, ln, int(ln * 2)):
            px = int(x + np.cos(a) * t) % N
            py = int(y + np.sin(a) * t) % N
            out[py, px] = max(out[py, px], strength)
            if width > 1.0:
                out[(py + 1) % N, px] = max(out[(py + 1) % N, px], strength * 0.5)
    return out


def normal_from_height(h, strength):
    gx = (np.roll(h, -1, axis=1) - np.roll(h, 1, axis=1)) * strength
    gy = (np.roll(h, -1, axis=0) - np.roll(h, 1, axis=0)) * strength
    n = np.dstack([-gx, gy, np.ones_like(h)])
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    return ((n * 0.5 + 0.5) * 255).astype(np.uint8)


def save_grey(a, name):
    Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8), "L").convert("RGB").save(OUT / name)


def metal():
    mottle = spectral(1.6)
    grain = spectral(0.6, lo=40)
    sc = scratches(260, 60, 1.0, np.pi * 0.25) + scratches(120, 25)
    sc = np.clip(sc, 0, 1)
    albedo = 0.82 + (mottle - 0.5) * 0.22 + (grain - 0.5) * 0.06 + sc * 0.35
    rough = 0.48 + (mottle - 0.5) * 0.25 + (grain - 0.5) * 0.1 - sc * 0.28
    height = grain * 0.3 - sc * 0.8
    save_grey(albedo, "metal_albedo.png")
    save_grey(rough, "metal_rough.png")
    Image.fromarray(normal_from_height(height, 1.6), "RGB").save(OUT / "metal_normal.png")


def polymer():
    # Stipple: dense small bumps, plus faint moulding flow.
    bumps = spectral(0.2, lo=90)
    bumps = np.clip((bumps - 0.45) * 3.0, 0, 1)
    flow = spectral(1.8)
    sc = np.clip(scratches(60, 30), 0, 1)
    albedo = 0.9 + (flow - 0.5) * 0.12 - bumps * 0.06 + sc * 0.2
    rough = 0.7 + bumps * 0.12 - (flow - 0.5) * 0.1 - sc * 0.15
    save_grey(albedo, "polymer_albedo.png")
    save_grey(rough, "polymer_rough.png")
    Image.fromarray(normal_from_height(bumps * 0.9 + flow * 0.2, 2.2), "RGB").save(OUT / "polymer_normal.png")


def rubber():
    grain = spectral(0.4, lo=60)
    dust = spectral(1.5)
    albedo = 0.9 + (dust - 0.5) * 0.25
    rough = 0.88 + (grain - 0.5) * 0.1
    save_grey(albedo, "rubber_albedo.png")
    save_grey(rough, "rubber_rough.png")
    Image.fromarray(normal_from_height(grain, 1.4), "RGB").save(OUT / "rubber_normal.png")


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    metal()
    polymer()
    rubber()
    print("weapon textures ->", OUT)
