#!/usr/bin/env python3
"""Derive ORM maps + tileable macro breakup from the existing authored PBR
detail sets. Run with:
  PYTHONPATH=/opt/data/.local/lib/python3.14/site-packages python3 tools/build_pbr_orm.py
Writes assets/textures/pbr/<wood|ice|alloy>_detail_orm.png (R=AO, G=rough, B=metal)
and assets/textures/pbr/macro_breakup.png (512x512 tileable spectral noise).
"""
from pathlib import Path
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
PBR = ROOT / "assets/textures/pbr"
LUMA = np.array([0.2126, 0.7152, 0.0722], np.float32)
SETS = [("wood", 0.0), ("ice", 0.0), ("alloy", 0.85)]


def blur_wrap(x: np.ndarray, sigma: float) -> np.ndarray:
    h, w = x.shape
    fy = np.fft.fftfreq(h)[:, None]
    fx = np.fft.rfftfreq(w)[None, :]
    g = np.exp(-2.0 * (np.pi ** 2) * (sigma ** 2) * (fx ** 2 + fy ** 2))
    return np.fft.irfft2(np.fft.rfft2(x) * g, s=(h, w))


def build_set(name: str, metal: float) -> None:
    src = np.asarray(Image.open(PBR / f"{name}_detail_albedo_rough.png").convert("RGBA"), np.float32) / 255.0
    albedo, rough = src[:, :, :3], src[:, :, 3]
    lum = albedo @ LUMA
    local = np.maximum(blur_wrap(lum, 5.0) - blur_wrap(lum, 1.2), 0.0)
    ao = np.clip(1.0 - local * 8.0, 0.45, 1.0)
    orm = np.stack([ao, rough, np.full_like(ao, metal)], axis=2)
    Image.fromarray((np.clip(orm, 0.0, 1.0) * 255.0 + 0.5).astype(np.uint8), "RGB").save(
        PBR / f"{name}_detail_orm.png", optimize=True)
    print(f"{name}: {ao.shape[1]}px ao_mean={ao.mean():.3f} rough_mean={rough.mean():.3f} metal={metal:.2f}")


def build_macro() -> None:
    rng = np.random.default_rng(424242)
    h = w = 512
    fy = np.fft.fftfreq(h)[:, None] * h
    fx = np.fft.rfftfreq(w)[None, :] * w
    k = np.sqrt(fx * fx + fy * fy)
    k[0, 0] = 1.0
    amp = np.where(k >= 1.5, k ** -1.8, 0.0)
    phase = rng.uniform(0.0, 2.0 * np.pi, amp.shape)
    n = np.fft.irfft2(amp * np.exp(1j * phase), s=(h, w))
    n = (n - n.mean()) / n.std()
    img = np.clip(0.5 + n * 0.14, 0.0, 1.0)
    rgb = np.repeat((img * 255.0 + 0.5).astype(np.uint8)[:, :, None], 3, axis=2)
    Image.fromarray(rgb, "RGB").save(PBR / "macro_breakup.png", optimize=True)
    print(f"macro: 512px std={img.std():.3f} mean={img.mean():.3f}")


if __name__ == "__main__":
    for set_name, metalness in SETS:
        build_set(set_name, metalness)
    build_macro()
