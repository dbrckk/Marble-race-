#!/usr/bin/env python3
"""Procedural sun-cookie masks (grayscale PNG, white = lit) per biome.
Run: PYTHONPATH=/opt/data/.local/lib/python3.14/site-packages python3 tools/build_light_cookies.py
"""
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets/textures/light"
OUT.mkdir(parents=True, exist_ok=True)
S = 512


def leaves() -> Image.Image:
    rng = np.random.default_rng(31001)
    img = Image.new("L", (S, S), 255)
    d = ImageDraw.Draw(img)
    for _ in range(46):                       # branches/leaf clusters as soft dark ellipses
        cx, cy = rng.uniform(0, S), rng.uniform(0, S)
        ang = rng.uniform(0, np.pi)
        rx, ry = rng.uniform(26, 64), rng.uniform(10, 24)
        for k in (-1, 0, 1):
            ox, oy = np.cos(ang) * k * rx * 1.1, np.sin(ang) * k * rx * 0.35
            d.ellipse((cx + ox - rx * .45, cy + oy - ry, cx + ox + rx * .45, cy + oy + ry), fill=90)
    return img.filter(ImageFilter.GaussianBlur(9))


def shards() -> Image.Image:
    rng = np.random.default_rng(31002)
    img = Image.new("L", (S, S), 255)
    d = ImageDraw.Draw(img)
    for _ in range(22):                       # crystalline caustic facets, gentle dimming
        x0, y0 = rng.uniform(0, S), rng.uniform(0, S)
        w = rng.uniform(40, 110)
        pts = [(x0, y0), (x0 + w, y0 + rng.uniform(-30, 30)), (x0 + w * .7, y0 + w * .45)]
        d.polygon(pts, fill=int(rng.uniform(120, 190)))
    img = img.filter(ImageFilter.GaussianBlur(7))
    out = np.asarray(img, np.float32)
    yy, xx = np.mgrid[0:S, 0:S]
    out = np.clip(out + 18 * np.sin((xx + yy * 0.4) / 18.0), 0, 255)
    return Image.fromarray(out.astype(np.uint8), "L").filter(ImageFilter.GaussianBlur(2))


def forge() -> Image.Image:
    img = Image.new("L", (S, S), 255)
    d = ImageDraw.Draw(img)
    for x in range(24, S, 58):                # roof beams / grate slats with rivets
        d.rectangle((x, -20, x + 20, S + 20), fill=120)
    for y in range(30, S, 96):
        d.rectangle((-20, y, S + 20, y + 12), fill=150)
    for x in range(24, S, 58):
        for y in range(30, S, 96):
            d.ellipse((x + 3, y - 1, x + 17, y + 13), fill=70)
    return img.filter(ImageFilter.GaussianBlur(5))


if __name__ == "__main__":
    for name, fn in (("sun_cookie_woodworks", leaves), ("sun_cookie_glacier", shards), ("sun_cookie_forge", forge)):
        fn().save(OUT / f"{name}.png", optimize=True)
        print(f"{name}.png 512x512")
