#!/usr/bin/env python3
"""Generate the repeatable 256px painted-polymer micro textures.

Outputs (both original procedural, no third-party samples):
  assets/textures/lacquer_micro.png  - RGB pigment grain / mineral flecks / roughness noise
  assets/textures/lacquer_normal.png - tileable tangent-space normal: orange-peel enamel
                                       bumps, broad lacquer waviness, micro grain and a few
                                       soft unidirectional scuff streaks (slope RMS ~0.16,
                                       OpenGL Y+). Consumed by shaders/lacquer.gdshader.
"""
from pathlib import Path
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
DEST = ROOT / "assets/textures/lacquer_micro.png"
DEST.parent.mkdir(parents=True, exist_ok=True)
rng = np.random.default_rng(20061019)
size = 256
y, x = np.mgrid[:size, :size]
fiber = (np.sin(x * 2.1 + np.sin(y * .035) * .8) * 0.16 +
         np.sin(x * .22 + y * .025) * 0.08)
noise = rng.normal(0, 0.11, (size, size))
granular = np.clip(.50 + fiber + noise, 0, 1)
flecks = np.where(rng.random((size, size)) > .987, 1.0, .40 + rng.normal(0, .08, (size, size)))
roughness = np.clip(.52 + rng.normal(0, .16, (size, size)) + np.sin(x * .11 + y * .08) * .055, .0, 1)
pixel = np.stack([granular, flecks, roughness], axis=2)
Image.fromarray(np.clip(pixel * 255, 0, 255).astype('uint8'), 'RGB').save(DEST, optimize=True)
print(DEST, DEST.stat().st_size)

# --- Tileable enamel micro-normal (independent RNG so the micro RGB above is unchanged).
n_rng = np.random.default_rng(20061020)
N = size
fy = np.fft.fftfreq(N)[:, None]
fx = np.fft.fftfreq(N)[None, :]


def _band_noise(sigma_x: float, sigma_y: float) -> np.ndarray:
    white = n_rng.normal(0, 1, (N, N))
    spec = np.fft.fft2(white)
    filt = np.exp(-2.0 * (np.pi ** 2) * ((sigma_x * fx) ** 2 + (sigma_y * fy) ** 2))
    out = np.fft.ifft2(spec * filt).real
    out -= out.mean()
    return out / max(float(out.std()), 1e-6)


height = (0.55 * _band_noise(1.6, 1.6) +      # fine orange peel
          0.80 * _band_noise(5.5, 5.5) +      # broad lacquer waviness
          0.30 * _band_noise(0.8, 0.8) +      # micro grain
          0.42 * _band_noise(1.1, 9.0))       # soft elongated scuff streaks
gx = (np.roll(height, -1, axis=1) - np.roll(height, 1, axis=1)) * 0.5
gy = (np.roll(height, -1, axis=0) - np.roll(height, 1, axis=0)) * 0.5
rms = float(np.sqrt(np.mean(gx * gx + gy * gy)))
scale = 0.16 / max(rms, 1e-6)
gx *= scale
gy *= scale
nrm = np.stack([-gx, -gy, np.ones_like(gx)], axis=2)
nrm /= np.linalg.norm(nrm, axis=2, keepdims=True)
normal_rgb = np.clip((nrm * 0.5 + 0.5) * 255.0 + 0.5, 0, 255).astype('uint8')
NDEST = ROOT / "assets/textures/lacquer_normal.png"
Image.fromarray(normal_rgb, 'RGB').save(NDEST, optimize=True)
print(NDEST, NDEST.stat().st_size, 'slope_rms=%.3f' % rms)
