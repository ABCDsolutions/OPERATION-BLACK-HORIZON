#!/usr/bin/env python3
"""Generates the project's own combat effect textures (blood, wounds, bullet holes, dust, sparks).

Deterministic (fixed seed), original, released under the project's licence. Output in assets/effects/:
- blood_splat_<n>.png  decal: spatter with a dense core, droplets and streaks (RGBA, 512)
- blood_pool.png       decal: pool with a darker rim (RGBA, 512)
- wound.png            decal: entry wound with bruising (RGBA, 128)
- bullet_hole.png      decal: crater, cracked ring and soot (RGBA, 128); tinted per material in code
- bullet_hole_normal.png  matching normal map (OpenGL, +Y up)
- soft_puff.png        particle: soft noisy puff, white (tinted in code) (RGBA, 128)
- droplet.png          particle: soft round droplet, white (RGBA, 64)
- spark.png            particle: streaked hot spark (RGBA, 64)
- shard.png            particle: angular shard (RGBA, 64)
Run from the repo root:  python3 tools/generate_fx_textures.py   (numpy + Pillow)
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

OUT = Path(__file__).resolve().parent.parent / "assets" / "effects"
rng = np.random.default_rng(20261203)


def grid(n):
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32)
    return (xx + 0.5) / n * 2 - 1, (yy + 0.5) / n * 2 - 1


def value_noise(n, cells):
    """Smooth noise in [0, 1] from an upsampled random grid."""
    small = Image.fromarray((rng.random((cells, cells)) * 255).astype(np.uint8))
    return np.asarray(small.resize((n, n), Image.BICUBIC), dtype=np.float32) / 255.0


def fractal(n, octaves=(4, 8, 16, 32), weights=(0.5, 0.25, 0.15, 0.1)):
    return sum(w * value_noise(n, c) for c, w in zip(octaves, weights))


def blur(a, r):
    img = Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8))
    return np.asarray(img.filter(ImageFilter.GaussianBlur(r)), dtype=np.float32) / 255.0


def save_rgba(name, rgb, alpha):
    rgba = np.dstack([np.clip(rgb, 0, 1), np.clip(alpha, 0, 1)])
    Image.fromarray((rgba * 255).astype(np.uint8), "RGBA").save(OUT / name)


def blood_rgb(thickness, n):
    """Dark arterial red where thick, brighter and browner at thin edges."""
    t = np.clip(thickness, 0, 1)
    var = fractal(n, (8, 32), (0.6, 0.4))
    r = 0.36 - 0.2 * t + 0.05 * var
    g = 0.02 + 0.015 * (1 - t)
    b = 0.025 + 0.01 * (1 - t)
    return np.dstack([r, np.full_like(r, 0) + g, np.full_like(r, 0) + b])


def blood_splat(index, n=512):
    x, y = grid(n)
    r = np.hypot(x, y)
    ang = np.arctan2(y, x)
    # Lobed core
    warp = fractal(n, (3, 6, 12), (0.55, 0.3, 0.15)) - 0.5
    lobes = 1 + 0.12 * np.sin(ang * 3 + rng.random() * 6) + 0.9 * warp
    core = np.clip((0.3 * lobes - r) * 9.0, 0, 1)
    mass = core.copy()
    # Directional streaks (spray direction = +x, rotated randomly in-engine)
    for _ in range(int(rng.integers(10, 18))):
        a = rng.normal(0, 0.55)
        length = rng.uniform(0.4, 0.95)
        width = rng.uniform(0.012, 0.035)
        d = x * np.cos(a) + y * np.sin(a)
        perp = -x * np.sin(a) + y * np.cos(a)
        taper = np.clip(1 - d / length, 0, 1)
        streak = np.clip((width * taper - np.abs(perp)) * 80, 0, 1) * (d > 0) * (d < length)
        mass = np.maximum(mass, streak * 0.9)
        # Droplet at the end of some streaks
        if rng.random() < 0.7:
            cx, cy = length * np.cos(a), length * np.sin(a)
            dr = rng.uniform(0.02, 0.05)
            mass = np.maximum(mass, np.clip((dr - np.hypot(x - cx, y - cy)) * 60, 0, 1))
    # Scattered droplets
    for _ in range(int(rng.integers(40, 70))):
        rad = abs(rng.normal(0.45, 0.22))
        a = rng.normal(0, 0.9)
        cx, cy = rad * np.cos(a), rad * np.sin(a)
        dr = rng.uniform(0.005, 0.03)
        mass = np.maximum(mass, np.clip((dr - np.hypot(x - cx, y - cy)) * 90, 0, 1))
    mass *= np.clip((0.98 - r) * 10, 0, 1)
    edge_noise = fractal(n)
    alpha = np.clip(mass * (0.75 + 0.5 * edge_noise), 0, 1)
    alpha = np.where(alpha > 0.35, np.clip(alpha * 1.15, 0, 0.97), alpha * 0.6)
    thickness = blur(mass, 6) * (0.7 + 0.3 * edge_noise)
    save_rgba(f"blood_splat_{index}.png", blood_rgb(thickness, n), alpha)


def blood_pool(n=512):
    x, y = grid(n)
    r = np.hypot(x, y)
    ang = np.arctan2(y, x)
    shape = 0.72 + 0.12 * np.sin(ang * 3 + 1.3) + 0.07 * np.sin(ang * 7 + 0.4) + 0.12 * (fractal(n, (4, 8), (0.6, 0.4)) - 0.5)
    mass = np.clip((shape - r) * 18, 0, 1)
    rim = np.clip(1 - np.abs(shape - r - 0.03) * 40, 0, 1) * mass
    alpha = np.clip(mass * 0.96, 0, 1)
    thickness = np.clip(0.75 + 0.25 * rim - 0.15 * fractal(n, (16, 32), (0.5, 0.5)), 0, 1)
    save_rgba("blood_pool.png", blood_rgb(thickness, n) * (1 - 0.35 * rim[..., None]), alpha)


def wound(n=128):
    x, y = grid(n)
    r = np.hypot(x, y)
    noise = fractal(n, (4, 8, 16), (0.5, 0.3, 0.2))
    hole = np.clip((0.16 + 0.05 * noise - r) * 25, 0, 1)
    smear = np.clip((0.5 + 0.25 * noise - r) * 3, 0, 1)
    alpha = np.clip(np.maximum(hole, smear * 0.85), 0, 1)
    rgb = np.dstack([0.32 - 0.26 * hole + 0.05 * noise, 0.02 + 0.0 * r, 0.03 + 0.0 * r])
    save_rgba("wound.png", rgb, alpha)


def bullet_hole(n=128):
    x, y = grid(n)
    r = np.hypot(x, y)
    ang = np.arctan2(y, x)
    noise = fractal(n, (4, 8, 16), (0.5, 0.3, 0.2))
    hole = np.clip((0.13 + 0.03 * noise - r) * 40, 0, 1)
    chips = 0.3 + 0.35 * (fractal(n, (5, 10), (0.7, 0.3)) - 0.5)
    crater = np.clip((chips - r) * 14, 0, 1)
    cracks = np.zeros_like(r)
    for _ in range(7):
        a = rng.random() * 2 * np.pi
        perp = np.abs(-x * np.sin(a) + y * np.cos(a))
        along = x * np.cos(a) + y * np.sin(a)
        ln = rng.uniform(0.5, 0.85)
        cracks = np.maximum(cracks, np.clip((0.012 - perp) * 120, 0, 1) * (along > 0) * (along < ln) * (1 - along / ln))
    soot = np.clip((0.75 - r) * 1.6, 0, 1) * (0.6 + 0.4 * noise)
    alpha = np.clip(np.maximum.reduce([hole, crater * 0.85, cracks * 0.8, soot * 0.45]), 0, 1)
    shade = 1 - 0.95 * hole - 0.35 * crater - 0.5 * cracks
    rgb = np.dstack([shade * 0.22, shade * 0.21, shade * 0.2]) + 0.0
    save_rgba("bullet_hole.png", rgb, alpha)
    # Normal map: a bowl for the crater
    height = -hole * 1.0 - crater * 0.45 + cracks * -0.2
    height = blur(height * 0.5 + 0.5, 1.5) * 2 - 1
    gy, gx = np.gradient(height)
    nx, ny = -gx * 6, gy * 6
    nz = np.ones_like(nx)
    ln = np.sqrt(nx * nx + ny * ny + nz * nz)
    nmap = np.dstack([nx / ln, ny / ln, nz / ln]) * 0.5 + 0.5
    Image.fromarray((nmap * 255).astype(np.uint8), "RGB").save(OUT / "bullet_hole_normal.png")


def soft_puff(n=128):
    x, y = grid(n)
    r = np.hypot(x, y)
    noise = fractal(n, (4, 8, 16), (0.5, 0.3, 0.2))
    alpha = np.clip(1 - r / (0.7 + 0.3 * noise), 0, 1) ** 1.6 * (0.55 + 0.45 * noise)
    save_rgba("soft_puff.png", np.ones((n, n, 3), np.float32), alpha)


def droplet(n=64):
    x, y = grid(n)
    r = np.hypot(x, y)
    alpha = np.clip((0.8 - r) * 4, 0, 1)
    save_rgba("droplet.png", np.ones((n, n, 3), np.float32), alpha)


def spark(n=64):
    x, y = grid(n)
    core = np.exp(-(x * x) / 0.02 - (y * y) / 0.4)
    rgb = np.dstack([np.ones_like(x), 0.75 + 0.25 * core, 0.35 + 0.6 * core])
    save_rgba("spark.png", rgb, np.clip(core * 1.4, 0, 1))


def shard(n=64):
    img = Image.new("L", (n, n), 0)
    from PIL import ImageDraw
    pts = [(n * 0.5, n * 0.05), (n * 0.85, n * 0.4), (n * 0.6, n * 0.95), (n * 0.2, n * 0.7), (n * 0.25, n * 0.3)]
    ImageDraw.Draw(img).polygon(pts, fill=255)
    a = np.asarray(img.filter(ImageFilter.GaussianBlur(0.8)), dtype=np.float32) / 255.0
    save_rgba("shard.png", np.ones((n, n, 3), np.float32), a)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for i in range(3):
        blood_splat(i)
    blood_pool()
    wound()
    bullet_hole()
    soft_puff()
    droplet()
    spark()
    shard()
    print("effects written to", OUT)


if __name__ == "__main__":
    main()
