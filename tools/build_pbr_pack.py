#!/usr/bin/env python3
"""Build the authored PBR detail pack used by shaders/wood.gdshader.

Sources are free CC0 1.0 photo-scanned materials (see ASSET-SOURCES.md):
  - Poly Haven "wood_planks"  -> wood_planks_Diffuse.jpg, _nor_gl.jpg, _Rough.jpg
  - ambientCG  "Ice004"       -> Ice004_Color.jpg, Ice004_NormalGL.jpg, Ice004_Roughness.jpg
  - ambientCG  "Metal011"     -> Metal011_Color.jpg, Metal011_NormalGL.jpg, Metal011_Roughness.jpg

Usage:  python3 tools/build_pbr_pack.py --source <dir-with-the-9-jpegs>
Writes assets/textures/pbr/<name>_detail_albedo_rough.png  (RGBA: toned albedo, A = roughness)
       assets/textures/pbr/<name>_detail_normal.png         (OpenGL tangent-space normal)

The albedo is re-toned around the luminance mean of the previous procedural
maps (0.80 timber / 0.90 frost / 0.87 alloy) so the existing per-biome
`timber_color` tints keep their calibrated brightness, while chroma is kept
from the scanned material. Roughness is stretched into the finish band used by
the shader. The wood set is rotated 90 degrees clockwise so its planks run
along V, matching the longitudinal deck mapping. Requires numpy + Pillow.
"""
from pathlib import Path
import argparse
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets/textures/pbr"
LUMA = np.array([0.2126, 0.7152, 0.0722], np.float32)

# name, albedo, normal, roughness, size, rotate, tone_mean, tone_std_cap, sd_gain, chroma,
# rough_lo, rough_hi, normal_boost, tint(rgb), brush(streak strength, 0 = off)
# sd_gain amplifies the source luminance deviation (z-score) before the cap:
# wood >1 deepens plank seams/grain, ice <1 keeps a clean bright frost surface
# whose character comes from its (boosted) normal + authored roughness.
SETS = [
    ("wood", "wood_planks_Diffuse.jpg", "wood_planks_nor_gl.jpg", "wood_planks_Rough.jpg",
     1024, True, 0.82, 0.115, 2.5, 0.80, 0.50, 0.92, 1.80, (1.0, 1.0, 1.0), 0.0),
    ("ice", "Ice004_Color.jpg", "Ice004_NormalGL.jpg", "Ice004_Roughness.jpg",
     1024, False, 0.93, 0.120, 0.45, 0.75, 0.22, 0.50, 1.85, (0.93, 0.985, 1.05), 0.0),
    ("alloy", "Metal011_Color.jpg", "Metal011_NormalGL.jpg", "Metal011_Roughness.jpg",
     512, False, 0.87, 0.075, 0.95, 0.30, 0.30, 0.60, 1.40, (1.0, 1.0, 1.0), 1.0),
]

_rng = np.random.default_rng(90417)


def _box_blur_v(a, k):
    """Box blur along axis 0 with a k-tap kernel (vertical streaks stay)."""
    k = max(1, int(k))
    pad = np.pad(a, ((k // 2, k - 1 - k // 2), (0, 0)), mode="reflect")
    c = np.cumsum(pad, axis=0, dtype=np.float64)
    c = np.vstack([np.zeros((1, c.shape[1])), c])
    return ((c[k:] - c[:-k]) / k).astype(np.float32)


def _brush_streak(h, w):
    """Authored anisotropic brushing for the alloy finish: fine vertical
    lines (rapid across U, slow along V) used for albedo, roughness and a
    micro normal slope. Deterministic seed, mean 0 / std 1."""
    raw = _rng.normal(0.0, 1.0, (h, w)).astype(np.float32)
    streak = _box_blur_v(raw, 96)
    fine = _rng.normal(0.0, 1.0, (1, w)).astype(np.float32)
    streak = streak + 0.55 * fine
    streak -= streak.mean()
    return streak / max(float(streak.std()), 1e-5)


def load_f32(path, mode):
    return np.asarray(Image.open(path).convert(mode), np.float32) / 255.0


def build(name, albedo, normal, rough, size, rotate, tone_mean, tone_std_cap, sd_gain, chroma,
          rough_lo, rough_hi, normal_boost, tint, brush):
    a, n, r = Image.open(albedo, "r"), Image.open(normal, "r"), Image.open(rough, "r")
    if rotate:
        # ROTATE_270 is 90 degrees clockwise: planks become vertical (along V).
        a = a.transpose(Image.ROTATE_270)
        n = n.transpose(Image.ROTATE_270)
        r = r.transpose(Image.ROTATE_270)
    size2 = (size, size)
    a = a.convert("RGB").resize(size2, Image.LANCZOS)
    n = n.convert("RGB").resize(size2, Image.LANCZOS)
    r = r.convert("L").resize(size2, Image.LANCZOS)
    af, nf, rf = np.asarray(a, np.float32) / 255.0, np.asarray(n, np.float32) / 255.0, np.asarray(r, np.float32) / 255.0
    luma = af @ LUMA
    mu, sd = float(luma.mean()), max(float(luma.std()), 1e-4)
    tone_std = min(tone_std_cap, sd * sd_gain)
    tone = np.clip(tone_mean + (luma - mu) / sd * tone_std, 0.22, 1.25)
    residual = af - af.mean(axis=2, keepdims=True)
    rgb = np.clip(tone[:, :, None] + residual * chroma, 0.0, 1.0)
    # Tint can push a channel past 1.0: clip again so uint8 conversion
    # cannot wrap (a wrapped blue channel turned the ice set olive).
    rgb = np.clip(rgb * np.array(tint, np.float32)[None, None, :], 0.0, 1.0)
    lo, hi = np.percentile(rf, 2.0), np.percentile(rf, 98.0)
    rr = np.clip((rf - lo) / max(float(hi - lo), 1e-4), 0.0, 1.0)
    rough_out = rough_lo + rr * (rough_hi - rough_lo)
    # Normal strength: rescale the captured tangent XY around flat, then
    # renormalize so seams read without inverting any encoded shape.
    v = nf * 2.0 - 1.0
    v[:, :, :2] *= normal_boost
    v[:, :, 2] = np.maximum(v[:, :, 2], 0.05)
    v /= np.maximum(np.linalg.norm(v, axis=2, keepdims=True), 1e-5)
    nf = v * 0.5 + 0.5
    if brush > 0.0:
        hh, ww = rgb.shape[:2]
        streak = _brush_streak(hh, ww)
        rgb = np.clip(rgb * (1.0 + streak[:, :, None] * 0.034 * brush), 0.0, 1.0)
        rough_out = np.clip(rough_out + streak * 0.055 * brush, rough_lo, rough_hi)
        v = nf * 2.0 - 1.0
        v[:, :, 0] += np.gradient(streak, axis=1) * 0.09 * brush
        v[:, :, 1] += np.gradient(streak, axis=0) * 0.03 * brush
        v /= np.maximum(np.linalg.norm(v, axis=2, keepdims=True), 1e-5)
        nf = v * 0.5 + 0.5
    rgba = np.concatenate([rgb, rough_out[:, :, None]], axis=2)
    Image.fromarray((rgba * 255.0 + 0.5).astype(np.uint8), "RGBA").save(
        OUT / f"{name}_detail_albedo_rough.png", optimize=True)
    Image.fromarray((nf * 255.0 + 0.5).astype(np.uint8), "RGB").save(
        OUT / f"{name}_detail_normal.png", optimize=True)
    print(f"{name}: {size}px albedo_mean={rgb.mean(axis=(0,1)).round(3)} "
          f"albedo_std={rgb.std():.3f} rough={rough_out.mean():.2f} "
          f"[{rough_out.min():.2f}..{rough_out.max():.2f}] src_luma_sd={sd:.3f}")


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--source", required=True, help="directory containing the 9 CC0 JPEG maps")
    src = Path(parser.parse_args().source)
    OUT.mkdir(parents=True, exist_ok=True)
    for entry in SETS:
        name, albedo, normal, rough = entry[:4]
        for f in (albedo, normal, rough):
            if not (src / f).exists():
                raise SystemExit(f"missing source map: {src / f}")
        build(name, str(src / albedo), str(src / normal), str(src / rough), *entry[4:])
    print("Built authored PBR detail pack:", Out := OUT.relative_to(ROOT))


if __name__ == "__main__":
    main()
