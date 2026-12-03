"""Procedural nebula background generator for the in-game space backdrop.

Produces assets/images/level-bg/nebula-bg.jpg: a vertically (and horizontally)
tileable deep-space nebula with a winding blue/purple galactic band, dust
lanes, bright wisps and faint baked-in dust stars.

Usage:  python tool/generate_nebula.py [seed]
Requires numpy and Pillow.
"""

import sys
from pathlib import Path

import numpy as np
from PIL import Image

W, H = 720, 1440
SEED = int(sys.argv[1]) if len(sys.argv) > 1 else 7
OUT = Path(__file__).resolve().parent.parent / "assets/images/level-bg/nebula-bg.jpg"


def fractal_noise(beta: float, seed: int) -> np.ndarray:
    """Periodic 1/f^beta noise (FFT filtered), normalised to mean 0, std 1."""
    rng = np.random.default_rng(seed)
    n = rng.standard_normal((H, W))
    spec = np.fft.fft2(n)
    fy = np.fft.fftfreq(H)[:, None]
    fx = np.fft.fftfreq(W)[None, :]
    f = np.sqrt(fx * fx + fy * fy)
    f[0, 0] = 1.0
    spec = spec / (f ** beta)
    # High-pass: drop the few lowest frequencies so clouds spread evenly
    # instead of forming one giant blob.
    spec = spec * (1.0 - np.exp(-((f / 0.0035) ** 2)))
    spec[0, 0] = 0.0
    out = np.real(np.fft.ifft2(spec))
    return (out - out.mean()) / out.std()


def smoothstep(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def main():
    s = SEED * 10
    density = fractal_noise(2.1, s + 1)
    detail = fractal_noise(1.85, s + 2)
    hue = fractal_noise(2.4, s + 3)
    ridge_src = fractal_noise(2.05, s + 4)
    dust = fractal_noise(2.0, s + 5)

    yy, xx = np.mgrid[0:H, 0:W]
    u = xx / W
    v = yy / H
    # Winding galactic band (periodic in v so the image tiles vertically).
    cx = 0.5 + 0.17 * np.sin(2 * np.pi * v) + 0.06 * np.sin(4 * np.pi * v + 1.3)
    dx = np.minimum(np.abs(u - cx), 1.0 - np.abs(u - cx))
    band = np.exp(-((dx / 0.24) ** 2))

    cloud = smoothstep(-0.6, 2.2, density + 0.35 * detail)
    intensity = cloud * (0.18 + 0.95 * band) + 0.10 * band

    ridges = (1.0 - np.abs(ridge_src).clip(0, 1)) ** 3
    wisps = ridges * smoothstep(0.2, 0.9, cloud) * (0.4 + band)

    lanes = smoothstep(0.35, 1.5, dust) * band
    intensity *= 1.0 - 0.6 * lanes
    wisps *= 1.0 - 0.7 * lanes

    base = np.array([3, 6, 20], dtype=np.float64)
    deep_blue = np.array([30, 70, 190], dtype=np.float64)
    purple = np.array([105, 45, 185], dtype=np.float64)
    cyan = np.array([90, 175, 255], dtype=np.float64)
    magenta = np.array([190, 70, 175], dtype=np.float64)

    t = 1.0 / (1.0 + np.exp(-(1.6 * hue - 0.7)))
    col = deep_blue[None, None, :] * (1 - t[..., None]) + purple[None, None, :] * t[..., None]
    mag_mask = smoothstep(1.1, 2.2, hue)[..., None]
    col = col * (1 - 0.5 * mag_mask) + magenta[None, None, :] * 0.5 * mag_mask

    rgb = (
        base[None, None, :]
        + col * intensity[..., None] * 1.05
        + cyan[None, None, :] * (intensity ** 3)[..., None] * 0.4
        + np.array([170, 200, 255])[None, None, :] * wisps[..., None] * 0.3
    )

    # Faint baked dust stars (live stars are drawn on top at runtime).
    rng = np.random.default_rng(s + 9)
    n_stars = 2200
    sy = rng.integers(0, H, n_stars)
    sx = rng.integers(0, W, n_stars)
    br = rng.exponential(40.0, n_stars).clip(0, 200)
    for y, x, b in zip(sy, sx, br):
        rgb[y, x] += b
        if b > 90:
            for oy, ox in ((0, 1), (1, 0), (0, -1), (-1, 0)):
                rgb[(y + oy) % H, (x + ox) % W] += b * 0.35

    # Filmic-ish tone map for soft highlights.
    lin = rgb / 255.0
    mapped = 1.0 - np.exp(-lin * 1.35)
    out = np.clip(mapped * 255.0, 0, 255).astype(np.uint8)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    Image.fromarray(out, "RGB").save(OUT, quality=88, optimize=True)
    print(f"wrote {OUT} ({W}x{H})")


if __name__ == "__main__":
    main()
