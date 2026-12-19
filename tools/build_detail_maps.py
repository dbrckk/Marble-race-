#!/usr/bin/env python3
"""Generate tileable micro-normal and wood detail data maps.

Run with:
  PYTHONPATH=/opt/data/.local/lib/python3.14/site-packages python3 tools/build_detail_maps.py
Writes:
  assets/textures/materials/micro_normal.png  RGB OpenGL normal map (tileable)
  assets/textures/materials/wood_detail.png   R fibres, G pores, B wear patches
Both are linear data maps: never bind these samplers with source_color.
"""
from pathlib import Path
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets/textures/materials"
SIZE = 512


def tile_fbm(seed, octaves):
    rng = np.random.default_rng(seed)
    total = np.zeros((SIZE, SIZE), np.float32)
    for cells, amp in octaves:
        lattice = rng.random((cells, cells), dtype=np.float32)
        t = np.arange(SIZE, dtype=np.float32) * (cells / SIZE)
        i0 = np.floor(t).astype(int) % cells
        i1 = (i0 + 1) % cells
        f = t - np.floor(t)
        u = f * f * (3.0 - 2.0 * f)
        px = u[None, :]
        py = u[:, None]
        v00 = lattice[np.ix_(i0, i0)]
        v01 = lattice[np.ix_(i0, i1)]
        v10 = lattice[np.ix_(i1, i0)]
        v11 = lattice[np.ix_(i1, i1)]
        total += amp * ((v00 * (1.0 - px) + v01 * px) * (1.0 - py)
                        + (v10 * (1.0 - px) + v11 * px) * py)
    return total


def standardize(v, spread):
    return np.clip(0.5 + (v - v.mean()) / max(float(v.std()), 1e-5) * spread, 0.0, 1.0)


def wrap_seam(img):
    return float(max(np.abs(img[:, 0] - img[:, -1]).mean(),
                     np.abs(img[0, :] - img[-1, :]).mean()))


def save_rgb(img, name):
    out = (np.clip(img, 0.0, 1.0) * 255.0 + 0.5).astype(np.uint8)
    Image.fromarray(out, "RGB").save(OUT / name, optimize=True)


def build_micro_normal():
    height = standardize(tile_fbm(9101, ((8, 0.22), (16, 0.22), (32, 0.22), (64, 0.20), (128, 0.14))), 0.30)
    dx = (np.roll(height, -1, axis=1) - np.roll(height, 1, axis=1)) * 0.5
    dy = (np.roll(height, -1, axis=0) - np.roll(height, 1, axis=0)) * 0.5
    slope = np.sqrt(dx * dx + dy * dy)
    scale = 0.22 / max(float(slope.std()), 1e-5)
    nx = -dx * scale
    ny = dy * scale  # OpenGL normal map (+Y up) from image rows going down
    nz = np.ones_like(nx)
    inv = 1.0 / np.sqrt(nx * nx + ny * ny + nz * nz)
    normal = np.stack([nx * inv * 0.5 + 0.5, ny * inv * 0.5 + 0.5, nz * inv * 0.5 + 0.5], axis=2)
    save_rgb(normal, "micro_normal.png")
    print(f"micro_normal: 512px slope_std={float(slope.std() * scale):.3f} "
          f"blue_mean={float(normal[:, :, 2].mean()):.3f} seam={wrap_seam(normal[:, :, 0]):.3f}")


def build_wood_detail():
    rng = np.random.default_rng(9303)
    raw = rng.normal(0.0, 1.0, (SIZE, SIZE)).astype(np.float32)
    fy = np.fft.fftfreq(SIZE)[:, None]
    fx = np.fft.rfftfreq(SIZE)[None, :]
    # sigma_x = 0.55 px, sigma_y = 22 px: long fibres along V (track axis).
    kernel = np.exp(-2.0 * np.pi ** 2 * ((fx * 0.55) ** 2 + (fy * 22.0) ** 2))
    streak = np.fft.irfft2(np.fft.rfft2(raw) * kernel, s=(SIZE, SIZE))
    streak = (streak - streak.mean()) / max(float(streak.std()), 1e-5)
    fibres = np.clip(0.5 + streak * 0.17, 0.0, 1.0)
    pore_noise = standardize(tile_fbm(9404, ((64, 0.55), (128, 0.45))), 0.30)
    pores = np.clip((pore_noise - 0.86) / 0.12, 0.0, 1.0)
    wear = standardize(tile_fbm(9505, ((4, 0.6), (8, 0.4))), 0.14)
    img = np.stack([fibres, pores, wear], axis=2)
    save_rgb(img, "wood_detail.png")
    print(f"wood_detail: 512px fibres_std={fibres.std():.3f} pores_mean={pores.mean():.3f} "
          f"wear_mean={wear.mean():.3f} seam={wrap_seam(fibres):.3f}")


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    build_micro_normal()
    build_wood_detail()
