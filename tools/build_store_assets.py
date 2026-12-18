#!/usr/bin/env python3
"""Build Play Store assets from real Godot frames.

Inputs (produced by tools/capture_showcase.gd and tools/render_icon.gd):
  <captures>/menu_woodworks.png, perks.png, race_{0,1,2}_{a,b}.png, results.png
  <captures>/icon_hero_render.png (1024x1024 hero close-up)

Outputs under docs/store/:
  feature_graphic_1024x500.png, icon-512.png, icon-hero-512.png,
  boot_splash.png, phone/01..06_*.png (1920x1080)

Requires Pillow. Usage:
  python3 tools/build_store_assets.py --captures /path/to/captures
"""
import argparse, os, sys
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FONT_BOLD = os.path.join(ROOT, "assets/fonts/Rajdhani-Bold.ttf")
FONT_REG = os.path.join(ROOT, "assets/fonts/Rajdhani-Medium.ttf")
ORANGE = (255, 180, 73)
CREAM = (255, 241, 220)
DIM = (200, 187, 176)
NAVY = (10, 16, 24)


def font(path, size):
    return ImageFont.truetype(path, size)


def upscale(img, size=(1920, 1080)):
    return img.convert("RGB").resize(size, Image.LANCZOS)


def gradient_overlay(size, stops, horizontal=True):
    """stops: list of (pos, (r,g,b,a)). Returns RGBA image."""
    w, h = size
    # Build a 1-D ramp then stretch to the full size.
    n = w if horizontal else h
    ramp = Image.new("RGBA", (n, 1) if horizontal else (1, n))
    rp = ramp.load()
    for index in range(n):
        t = index / max(1, n - 1)
        col = stops[-1][1]
        for (a0, c0), (a1, c1) in zip(stops, stops[1:]):
            if a0 <= t <= a1:
                k = (t - a0) / max(1e-6, a1 - a0)
                col = tuple(int(c0[j] + (c1[j] - c0[j]) * k) for j in range(4))
                break
        if horizontal:
            rp[index, 0] = col
        else:
            rp[0, index] = col
    return ramp.resize((w, h), Image.BILINEAR)


def circle_mask(size, radius):
    mask = Image.new("L", (size, size), 0)
    d = ImageDraw.Draw(mask)
    d.ellipse((size / 2 - radius, size / 2 - radius, size / 2 + radius, size / 2 + radius), fill=255)
    return mask


def build_hero_icon(hero_path, out_path, size=512):
    """Full-bleed 512 icon: tight square crop of the in-game glass marble.
    Google Play applies its own rounded mask, so no pre-rounding is baked in."""
    hero = Image.open(hero_path).convert("RGB")
    w, h = hero.size
    side = int(min(w, h) * 0.80)
    cx, cy = int(w * 0.632), int(h * 0.43)
    left = max(0, min(w - side, cx - side // 2))
    top = max(0, min(h - side, cy - side // 2))
    crop = hero.crop((left, top, left + side, top + side)).resize((size, size), Image.LANCZOS)
    # Subtle radial vignette to focus the glass; the marble stays untouched.
    vig = Image.new("L", (size, size), 0)
    vd = ImageDraw.Draw(vig)
    vd.ellipse((size * 0.02, size * 0.02, size * 0.98, size * 0.98), fill=255)
    vig = vig.filter(ImageFilter.GaussianBlur(size * 0.10))
    dark = Image.new("RGB", (size, size), (8, 12, 18))
    crop = Image.composite(crop, Image.blend(crop, dark, 0.45), vig)
    crop.save(out_path)


def build_feature_graphic(race_path, out_path, w=1024, h=500):
    src = Image.open(race_path).convert("RGB")
    sw, sh = src.size
    # Crop a 2.048:1 band from the gameplay frame, biased to include the pack.
    band_h = int(sw / (w / h))
    top = max(0, min(sh - band_h, int(sh * 0.16)))
    band = src.crop((0, top, sw, top + band_h)).resize((w, h), Image.LANCZOS)
    scroll = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    scroll.paste(band, (0, 0))
    left = gradient_overlay((w, h), [(0.0, (6, 10, 18, 246)), (0.40, (6, 10, 18, 228)), (0.62, (6, 10, 18, 90)), (1.0, (6, 10, 18, 0))])
    scroll = Image.alpha_composite(scroll, left)
    bottom = gradient_overlay((w, h), [(0.0, (6, 10, 18, 0)), (1.0, (6, 10, 18, 170))], horizontal=False)
    scroll = Image.alpha_composite(scroll, bottom)
    d = ImageDraw.Draw(scroll)
    d.text((54, 64), "MARBLE RACE", font=font(FONT_BOLD, 86), fill=CREAM)
    d.text((58, 156), "L O S T   T R A C K S", font=font(FONT_BOLD, 32), fill=ORANGE)
    d.rectangle((58, 208, 178, 214), fill=ORANGE)
    d.text((58, 232), "30 glass marbles. 3 worlds. 9 layouts.", font=font(FONT_REG, 29), fill=CREAM)
    d.text((58, 272), "A new Daily Dash for everyone, every day.", font=font(FONT_REG, 29), fill=DIM)
    d.rounded_rectangle((58, 338, 330, 402), radius=16, fill=(255, 180, 73, 255))
    d.text((88, 350), "DAILY DASH  ·  FREE", font=font(FONT_BOLD, 27), fill=(35, 22, 12))
    scroll.convert("RGB").save(out_path)


def build_splash(hero_path, out_path, w=1024, h=512):
    img = Image.new("RGB", (w, h), (11, 16, 24))
    glow = Image.new("L", (w, h), 0)
    gd = ImageDraw.Draw(glow)
    gd.ellipse((60, 80, 520, 440), fill=70)
    glow = glow.filter(ImageFilter.GaussianBlur(70))
    img = Image.composite(Image.new("RGB", (w, h), (26, 58, 82)), img, glow)
    d = ImageDraw.Draw(img)
    if hero_path and os.path.exists(hero_path):
        icon = Image.open(hero_path).convert("RGB").resize((300, 300), Image.LANCZOS)
        mask = circle_mask(300, 138)
        rim = mask.filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.GaussianBlur(3))
        img.paste(Image.new("RGB", (300, 300), ORANGE), (92, 106), rim)
        img.paste(icon.resize((300, 300), Image.LANCZOS), (92, 106), mask)
    d.text((430, 150), "MARBLE RACE", font=font(FONT_BOLD, 84), fill=CREAM)
    d.text((436, 248), "L O S T   T R A C K S", font=font(FONT_BOLD, 30), fill=ORANGE)
    d.text((436, 310), "30 marbles · 3 worlds · Daily Dash", font=font(FONT_REG, 24), fill=DIM)
    img.save(out_path)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--captures", required=True)
    ap.add_argument("--out", default=os.path.join(ROOT, "docs/store"))
    args = ap.parse_args()
    cap = args.captures
    out = args.out
    os.makedirs(os.path.join(out, "phone"), exist_ok=True)

    # Phone screenshots (16:9 upscaled to 1920x1080).
    shots = [
        ("01_menu.png", "menu_woodworks.png"),
        ("02_woodworks.png", "race_0_a.png"),
        ("03_switchback.png", "race_1_b.png"),
        ("04_gauntlet.png", "race_2_a.png"),
        ("05_briefing.png", "perks.png"),
        ("06_results.png", "results.png"),
    ]
    for name, src in shots:
        p = os.path.join(cap, src)
        if os.path.exists(p):
            upscale(Image.open(p)).save(os.path.join(out, "phone", name))
            print("phone", name)
        else:
            print("skip missing", src)

    race_a = os.path.join(cap, "race_0_clean.png")
    if not os.path.exists(race_a):
        race_a = os.path.join(cap, "race_0_a.png")
    if os.path.exists(race_a):
        build_feature_graphic(race_a, os.path.join(out, "feature_graphic_1024x500.png"))
        print("feature graphic")
    hero = os.path.join(cap, "icon_hero_render.png")
    icon = Image.open(os.path.join(ROOT, "assets/textures/icon.png")).convert("RGB")
    if icon.size != (512, 512):
        icon = icon.resize((512, 512), Image.LANCZOS)
    icon.save(os.path.join(out, "icon-512.png"))
    if os.path.exists(hero):
        build_hero_icon(hero, os.path.join(out, "icon-hero-512.png"))
        print("hero icon")
    build_splash(hero if os.path.exists(hero) else None, os.path.join(out, "boot_splash.png"))
    print("splash")


if __name__ == "__main__":
    main()
