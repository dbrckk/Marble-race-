"""Crop and encode original Godot circuit captures for the menu gallery."""
import argparse
from pathlib import Path
from PIL import Image, ImageOps

CARDS = {
    "woodworks": ("wood-grid", (43, 129, 960, 537)),
    "switchback": ("ice-bridge", (80, 145, 954, 534)),
    "gauntlet": ("forge-finish", (18, 101, 942, 512)),
}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("captures", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    args.output.mkdir(parents=True, exist_ok=True)
    for name, (shot, bounds) in CARDS.items():
        with Image.open(args.captures / f"{shot}.png") as source:
            if source.size != (960, 540):
                raise ValueError(f"{shot}: expected a 960×540 Godot capture")
            photo = ImageOps.fit(source.convert("RGB").crop(bounds), (640, 284),
                                 method=Image.Resampling.LANCZOS)
            photo.save(args.output / f"circuit_{name}.webp",
                       format="WEBP", quality=87, method=6, exact=True)


if __name__ == "__main__":
    main()
