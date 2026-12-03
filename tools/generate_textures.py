#!/usr/bin/env python3
"""Generates the project's own tileable surface textures (M11).

Deterministic (fixed seed), original, released under the project's licence.
Each material gets an albedo (sRGB) and a normal map (OpenGL convention,
+Y up) at 512x512. Noise is built in the frequency domain, so every texture
tiles seamlessly. Run from the repo root:
    python3 tools/generate_textures.py
Requires numpy and Pillow.
"""
from pathlib import Path

import numpy as np
from PIL import Image

N = 512
OUT = Path(__file__).resolve().parent.parent / "assets" / "textures"
rng = np.random.default_rng(20261203)
# Replaced by CC0 textures in assets/textures/cc0 (tools/prepare_cc0_assets.py,
# M11b): still computed, so the random sequence does not change, but not saved.
CC0 = {"ground", "plaster", "stone", "concrete", "wood", "bark"}


def noise(scale, power=2.0):
    """Tileable fractal noise in [0, 1]: white noise shaped by 1/f^power."""
    f = np.fft.fftfreq(N)
    fx, fy = np.meshgrid(f, f)
    r = np.sqrt(fx ** 2 + fy ** 2)
    r[0, 0] = 1.0
    spectrum = (rng.standard_normal((N, N)) + 1j * rng.standard_normal((N, N))) / (r * scale) ** power
    spectrum[0, 0] = 0
    x = np.real(np.fft.ifft2(spectrum))
    return (x - x.min()) / (x.max() - x.min())


def stones(count, mortar_px=5.0):
    """Tileable Voronoi stones: (height with mortar joints, per-stone tone)."""
    pts = rng.random((count, 2)) * N
    tones = rng.random(count)
    yy, xx = np.mgrid[0:N, 0:N]
    f1 = np.full((N, N), 1e9)
    f2 = np.full((N, N), 1e9)
    tone = np.zeros((N, N))
    for (px, py), tn in zip(pts, tones):
        dx = np.abs(xx - px)
        dy = np.abs(yy - py)
        dx = np.minimum(dx, N - dx)
        dy = np.minimum(dy, N - dy)
        d = np.sqrt(dx * dx + dy * dy)
        closer = d < f1
        f2 = np.where(closer, f1, np.minimum(f2, d))
        tone = np.where(closer, tn, tone)
        f1 = np.where(closer, d, f1)
    joint = np.clip((f2 - f1) / mortar_px, 0, 1)
    return np.sqrt(joint), tone


def colorize(h, dark, light):
    dark = np.array(dark, dtype=float)
    light = np.array(light, dtype=float)
    return dark[None, None, :] * (1 - h[..., None]) + light[None, None, :] * h[..., None]


def normal_map(h, strength):
    gx = (np.roll(h, -1, axis=1) - np.roll(h, 1, axis=1)) * strength
    gy = (np.roll(h, -1, axis=0) - np.roll(h, 1, axis=0)) * strength
    n = np.dstack([-gx, gy, np.ones_like(h)])
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    return (n * 0.5 + 0.5)


def save(name, albedo, height, strength):
    if name in CC0:
        return
    OUT.mkdir(parents=True, exist_ok=True)
    a = np.clip(albedo * 255, 0, 255).astype(np.uint8)
    Image.fromarray(a, "RGB").save(OUT / f"{name}_albedo.png", optimize=True)
    nm = np.clip(normal_map(height, strength) * 255, 0, 255).astype(np.uint8)
    Image.fromarray(nm, "RGB").save(OUT / f"{name}_normal.png", optimize=True)
    print(name)


# Dry grass and earth (ground): blotches of dry and green grass over soil.
h = noise(0.02, 1.6) * 0.6 + noise(0.004, 1.2) * 0.4
blades = noise(0.002, 0.6)
mix = noise(0.05, 2.2)
grass = colorize(blades, (0.22, 0.24, 0.12), (0.46, 0.45, 0.26))
soil = colorize(h, (0.24, 0.2, 0.14), (0.42, 0.36, 0.26))
m = np.clip((mix - 0.35) * 3.0, 0, 1)[..., None]
save("ground", grass * m + soil * (1 - m), h * 0.5 + blades * 0.5, 6.0)

# Lime plaster over stone (village walls).
patches = noise(0.03, 2.0)
grain = noise(0.003, 0.8)
h = patches * 0.4 + grain * 0.6
save("plaster", colorize(h, (0.55, 0.5, 0.42), (0.78, 0.73, 0.62)), h, 3.0)

# Rough stone (field walls, foundations).
joint, tone = stones(70)
g = noise(0.004, 1.0)
h = joint * (0.75 + 0.25 * g)
shade = np.clip(0.35 + 0.45 * tone + 0.2 * g, 0, 1) * joint
save("stone", colorize(shade, (0.2, 0.19, 0.17), (0.62, 0.6, 0.55)), h, 9.0)

# Concrete (checkpoint, platforms).
h = noise(0.01, 1.5) * 0.5 + noise(0.0025, 0.7) * 0.5
save("concrete", colorize(h, (0.42, 0.42, 0.4), (0.62, 0.61, 0.58)), h, 2.5)

# Weathered planks (barns, doors): stretched noise along X, plank seams every 64 px.
w = noise(0.004, 1.0)
w = (w + np.roll(w, 1, axis=1) + np.roll(w, 2, axis=1) + np.roll(w, 3, axis=1)) / 4
seams = (np.arange(N) % 64 < 2).astype(float)[:, None] * np.ones((1, N))
h = np.clip(w * 0.8 + 0.2 - seams * 0.6, 0, 1)
save("wood", colorize(h, (0.25, 0.18, 0.11), (0.52, 0.4, 0.27)), h, 5.0)

# Bark (tree trunks): vertical furrows.
f = noise(0.003, 1.2)
f = (f + np.roll(f, 2, axis=0) + np.roll(f, 4, axis=0) + np.roll(f, 6, axis=0) + np.roll(f, 8, axis=0)) / 5
save("bark", colorize(f, (0.16, 0.12, 0.09), (0.38, 0.31, 0.24)), f, 10.0)

# Leaves (canopies, bushes).
l = noise(0.0035, 0.9) * 0.7 + noise(0.03, 2.0) * 0.3
save("leaves", colorize(l, (0.12, 0.17, 0.08), (0.34, 0.4, 0.18)), l, 4.0)
