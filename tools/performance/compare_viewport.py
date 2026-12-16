#!/usr/bin/env python3
"""Compare matched native Godot render submissions and screenshots, not FPS."""
import argparse
import json
import statistics
from pathlib import Path

from PIL import Image, ImageChops

PHASES = ("grid", "chase", "bridge", "return", "late")
KEYS = {(biome, phase) for biome in range(3) for phase in PHASES}


def read(folder):
    records = {}
    for line in (folder / "godot.log").read_text(encoding="utf-8").splitlines():
        if line.startswith("MR_PERF "):
            record = json.loads(line[8:])
            key = (record["biome"], record["pose"])
            if key in records or len(record["draws"]) != 4:
                raise ValueError(f"{folder}: duplicate or incomplete data at {key}")
            records[key] = record
    if set(records) != KEYS:
        raise ValueError(f"{folder}: incomplete three-circuit comparison")
    return records


def metrics(frames, pass_type):
    return [int(statistics.median(sample[pass_type][index] for sample in frames))
            for index in range(3)]


def compare(before, after):
    left_records, right_records = read(before), read(after)
    for biome in range(3):
        for pose in PHASES:
            left, right = left_records[(biome, pose)], right_records[(biome, pose)]
            left_draws, right_draws = left.pop("draws"), right.pop("draws")
            if left != right or left["count"] != 30:
                raise ValueError(f"{biome}/{pose}: compare only matching camera and racers")
            name = f"{biome}-{pose}.png"
            with Image.open(before / name) as a, Image.open(after / name) as b:
                if a.size != b.size:
                    raise ValueError(f"{name}: mismatched resolutions")
                diff = ImageChops.difference(a.convert("RGB"), b.convert("RGB"))
                red, green, blue = diff.split()
                max_channel = ImageChops.lighter(ImageChops.lighter(red, green), blue)
                changed = a.width * a.height - max_channel.histogram()[0]
                max_delta = max_channel.getextrema()[1]
            yield {
                "biome": biome,
                "pose": pose,
                "visible_before": metrics(left_draws, 0),
                "visible_after": metrics(right_draws, 0),
                "shadow_before": metrics(left_draws, 1),
                "shadow_after": metrics(right_draws, 1),
                "canvas_before": metrics(left_draws, 2),
                "canvas_after": metrics(right_draws, 2),
                "pixels_changed": changed,
                "max_rgb_delta": max_delta,
            }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("baseline", type=Path)
    parser.add_argument("candidate", type=Path)
    args = parser.parse_args()
    for result in compare(args.baseline, args.candidate):
        print(json.dumps(result, separators=(",", ":"), sort_keys=True))


if __name__ == "__main__":
    main()
