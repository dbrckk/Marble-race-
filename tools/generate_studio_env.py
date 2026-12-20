#!/usr/bin/env python3
"""Generate a tileable 2048x1024 studio equirect used by material/world shaders.
Direction mapping shared with shaders: u = atan(z, x) / 2pi + 0.5, v = acos(y) / pi.
Values are stored linear (sampled without source_color). Deterministic.
Run: PYTHONPATH=/opt/data/.local/lib/python3.14/site-packages python3 tools/generate_studio_env.py
"""
from pathlib import Path
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets/textures/env"
OUT.mkdir(parents=True, exist_ok=True)
W, H = 2048, 1024


def sph_gauss(dirs: np.ndarray, center, sigma: float, power: float = 1.0) -> np.ndarray:
    c = np.asarray(center, np.float64); c /= np.linalg.norm(c)
    cosang = np.clip(dirs @ c, -1.0, 1.0)
    ang = np.arccos(cosang)
    return np.exp(-(ang / sigma) ** 2) * power


def main() -> None:
    u = (np.arange(W) + 0.5) / W
    v = (np.arange(H) + 0.5) / H
    uu, vv = np.meshgrid(u, v)
    theta = (uu - 0.5) * 2.0 * np.pi
    phi = vv * np.pi
    horiz = np.sin(phi)
    dirs = np.stack([np.cos(theta) * horiz, np.cos(phi), np.sin(theta) * horiz], axis=-1)

    # Warm-to-cool vertical base: soot-blue zenith, pale horizon, deep wood bounce.
    zenith = np.array([0.055, 0.065, 0.085])
    horizon = np.array([0.32, 0.35, 0.38])
    nadir = np.array([0.16, 0.11, 0.075])
    t_up = np.clip(dirs[..., 1], 0.0, 1.0)[..., None]
    t_dn = np.clip(-dirs[..., 1], 0.0, 1.0)[..., None]
    col = horizon * (1.0 - t_up) + zenith * t_up
    col = col * (1.0 - t_dn) + nadir * t_dn
    # Warm key softbox (upper-left) with crisp core, cool fill panel (right)
    # with its own crisp core, cyan vertical strip, low warm rim strip, ceiling
    # strip and floor bounce: richer, higher-resolution studio reflections.
    key = sph_gauss(dirs, (-0.62, 0.58, 0.53), 0.20, 1.0)
    key_core = sph_gauss(dirs, (-0.62, 0.58, 0.53), 0.070, 0.9)
    fill = sph_gauss(dirs, (0.80, 0.35, -0.30), 0.26, 0.46)
    fill_core = sph_gauss(dirs, (0.80, 0.35, -0.30), 0.10, 0.32)
    strip_cool = sph_gauss(dirs, (0.15, 0.18, 0.97), 0.085, 0.55)
    strip_warm = sph_gauss(dirs, (-0.25, 0.10, -0.96), 0.10, 0.34)
    ceiling = sph_gauss(dirs, (0.0, 1.0, 0.0), 0.28, 0.16)
    col = (col + key[..., None] * np.array([0.95, 0.86, 0.72]) * 0.95
           + key_core[..., None] * np.array([1.0, 0.95, 0.86]) * 0.90
           + fill[..., None] * np.array([0.55, 0.78, 1.0]) * 0.52
           + fill_core[..., None] * np.array([0.72, 0.88, 1.0]) * 0.46
           + strip_cool[..., None] * np.array([0.55, 0.82, 1.0]) * 0.55
           + strip_warm[..., None] * np.array([1.0, 0.72, 0.46]) * 0.32
           + ceiling[..., None] * np.array([0.25, 0.30, 0.36]) * 0.50)
    col = np.clip(col, 0.0, 1.0)
    Image.fromarray((col * 255.0 + 0.5).astype(np.uint8), "RGB").save(OUT / "studio_env.png", optimize=True)
    print(f"studio_env.png {W}x{H} mean={col.mean():.3f} max={col.max():.3f}")


if __name__ == "__main__":
    main()
