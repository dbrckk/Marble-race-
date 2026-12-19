#!/usr/bin/env python3
"""Generate tileable procedural material masks used by the biome shaders.

Run with:
  PYTHONPATH=/opt/data/.local/lib/python3.14/site-packages python3 tools/build_material_maps.py
Writes:
  assets/textures/materials/ice_craze.png    R cracks, G frost clouds, B cells
  assets/textures/materials/alloy_brush.png  R brushing, G oxide, B pitting
All three channels are linear data: do NOT bind these samplers with source_color.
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


def voronoi_edges(cells, seed):
    """Tileable F2-F1 cellular edge distance, 0 on cell borders."""
    rng = np.random.default_rng(seed)
    jitter = rng.random((cells, cells, 2), dtype=np.float32)
    yy, xx = np.mgrid[0:SIZE, 0:SIZE].astype(np.float32) / SIZE
    cx = np.floor(xx * cells).astype(np.int32)
    cy = np.floor(yy * cells).astype(np.int32)
    f1 = np.full((SIZE, SIZE), 9.0, np.float32)
    f2 = f1.copy()
    for oy in (-1, 0, 1):
        for ox in (-1, 0, 1):
            ix = (cx + ox) % cells
            iy = (cy + oy) % cells
            j = jitter[iy, ix]
            px = (cx + ox + j[:, :, 0]) / cells
            py = (cy + oy + j[:, :, 1]) / cells
            d2 = (xx - px) ** 2 + (yy - py) ** 2
            f2 = np.minimum(np.maximum(f1, d2), f2)
            f1 = np.minimum(f1, d2)
    return np.sqrt(f2) - np.sqrt(f1)


def wrap_seam(img):
    return float(max(np.abs(img[:, 0] - img[:, -1]).mean(),
                     np.abs(img[0, :] - img[-1, :]).mean()))


def save_rgb(img, name):
    out = (np.clip(img, 0.0, 1.0) * 255.0 + 0.5).astype(np.uint8)
    Image.fromarray(out, "RGB").save(OUT / name, optimize=True)


def build_ice():
    edges_a = voronoi_edges(7, 7101)
    edges_b = voronoi_edges(13, 7202)
    cracks = np.clip(1.0 - edges_a / 0.016, 0.0, 1.0) ** 2
    cracks += 0.30 * np.clip(1.0 - edges_b / 0.012, 0.0, 1.0) ** 2
    cracks = np.clip(cracks, 0.0, 1.0)
    frost = standardize(tile_fbm(7303, ((6, 0.55), (12, 0.30), (24, 0.15))), 0.16)
    cells = standardize(tile_fbm(7404, ((4, 0.65), (8, 0.35))), 0.14)
    img = np.stack([cracks, frost, cells], axis=2)
    save_rgb(img, "ice_craze.png")
    print(f"ice_craze: 512px crack_mean={cracks.mean():.3f} frost_mean={frost.mean():.3f} "
          f"seam={wrap_seam(cracks):.3f}")


def build_alloy():
    rng = np.random.default_rng(8101)
    raw = rng.normal(0.0, 1.0, (SIZE, SIZE)).astype(np.float32)
    fy = np.fft.fftfreq(SIZE)[:, None]
    fx = np.fft.rfftfreq(SIZE)[None, :]
    # sigma_x = 0.8 px, sigma_y = 34 px: streaks run along V, like the track axis.
    kernel = np.exp(-2.0 * np.pi ** 2 * ((fx * 0.8) ** 2 + (fy * 34.0) ** 2))
    streak = np.fft.irfft2(np.fft.rfft2(raw) * kernel, s=(SIZE, SIZE))
    streak = (streak - streak.mean()) / max(float(streak.std()), 1e-5)
    brush = np.clip(0.5 + streak * 0.16, 0.0, 1.0)
    oxide = standardize(tile_fbm(8202, ((5, 0.6), (10, 0.4))), 0.14)
    dots = (rng.random((SIZE, SIZE)) > 0.992).astype(np.float32)
    pit_kernel = np.exp(-2.0 * np.pi ** 2 * ((fx * 1.4) ** 2 + (fy * 1.4) ** 2))
    pits = np.fft.irfft2(np.fft.rfft2(dots) * pit_kernel, s=(SIZE, SIZE))
    pits = np.clip(pits / max(float(pits.max()), 1e-5) * 1.2, 0.0, 1.0)
    img = np.stack([brush, oxide, pits], axis=2)
    save_rgb(img, "alloy_brush.png")
    print(f"alloy_brush: 512px streak_std={brush.std():.3f} oxide_mean={oxide.mean():.3f} "
          f"pits_mean={pits.mean():.3f} seam={wrap_seam(brush):.3f}")


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    build_ice()
    build_alloy()
