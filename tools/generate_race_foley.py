#!/usr/bin/env python3
"""Original, deterministic mobile racing Foley (32 kHz mono Ogg Vorbis).

Dependencies: NumPy, SciPy and FFmpeg with libvorbis. Use --output to render
an audition without overwriting game assets. No sample libraries required.
"""
import argparse
from pathlib import Path
import shutil
import subprocess
import tempfile
import wave

import numpy as np
from scipy.signal import butter, sosfilt

SR = 32_000
TAU = np.pi * 2.0


def timeline(seconds):
    return np.arange(round(seconds * SR), dtype=np.float64) / SR


def env(t, rise, decay):
    return -np.expm1(-t * rise) * np.exp(-t * decay)


def modes(t, partials):
    return sum(gain * np.sin(TAU * pitch * t) * env(t, 900, decay)
               for pitch, gain, decay in partials)


def noise(rng, t, low, high):
    raw = rng.standard_normal(len(t))
    return sosfilt(butter(2, (low, high), btype="bandpass", fs=SR, output="sos"), raw)


def glide(t, start, end, rate):
    phase = end * t + (start - end) * -np.expm1(-t * rate) / rate
    return np.sin(TAU * phase)


def accent(target, seconds, signal):
    begin = round(seconds * SR)
    span = min(len(target) - begin, len(signal))
    target[begin:begin + span] += signal[:span]


def boosts(rng):
    t = timeline(.45)
    # Rising turbine with a mid-range pair, vapor release and an audible
    # lock-in. Its solid ramp/hold differs from jump's single spring snap.
    x = .33 * glide(t, 192, 521, 14) * env(t, 62, 7)
    x += .25 * glide(t, 419, 1098, 14) * env(t, 82, 9.5)
    x += .13 * glide(t, 624, 1520, 15) * env(t, 112, 14)
    x += .14 * noise(rng, t, 640, 3100) * env(t, 90, 12)
    accent(x, .12, modes(t, [(1060, .055, 22), (1480, .037, 27)]))
    yield "boost", x, -7.5


def checkpoints(rng):
    t = timeline(.42)
    # Two distinct reeds, not the faster three-hit timed danger cadence.
    x = modes(t, [(748, .45, 28), (1496, .09, 39), (2244, .035, 53)])
    accent(x, .093, modes(t, [(1119, .38, 17), (1568, .075, 24), (2238, .04, 42)]))
    x += .045 * noise(rng, t, 900, 2900) * env(t, 850, 105)
    yield "checkpoint", x, -10.0


def impacts(rng):
    for i, body in enumerate((255, 326, 202), start=1):
        t = timeline(.333 if i == 3 else .266)
        # Fibrous dry transients identify timber even when bass vanishes.
        x = modes(t, [(body, .46, 37), (body * 2.09, .18, 54),
                      (body * 3.19, .13, 69), (body * 5.2, .08, 100)])
        x += .18 * noise(rng, t, 390, 3450) * env(t, 1380, 95)
        accent(x, .026 + .008 * i, modes(t, [(body * 1.48, .07, 63), (941, .05, 78)]))
        yield f"wood_{i}", x, -7.7

    for i, body in enumerate((913, 1196, 1484), start=1):
        t = timeline((.210, .210, .543)[i - 1])
        ring = 17 if i == 3 else 37
        x = modes(t, [(body, .39, ring), (body * 1.64, .19, ring + 13),
                      (body * 2.25, .085, ring + 28), (body * 2.8, .062, ring + 42)])
        x += .15 * noise(rng, t, 1150, 5250) * env(t, 1560, 140)
        if i == 3:
            accent(x, .035, modes(t, [(1991, .085, 29), (2920, .034, 36)]))
        yield f"glass_{i}", x, -8.7

    for i, body in enumerate((326, 237), start=1):
        t = timeline(.390 if i == 1 else .560)
        x = modes(t, [(body, .29, 22), (body * 1.73, .24, 21),
                      (body * 2.69, .16, 23), (body * 4.12, .13, 39),
                      (body * 6.24, .085, 45)])
        x += .16 * noise(rng, t, 710, 5120) * env(t, 1300, 87)
        accent(x, .024 if i == 1 else .036, modes(t, [(570, .071, 43), (970, .049, 56)]))
        yield f"metal_hit_{i}", x, -7.7

    for hard in (False, True):
        t = timeline(.43 if hard else .27)
        x = .40 * glide(t, 178 if hard else 208, 122 if hard else 160, 30) * env(t, 550, 20)
        x += .21 * glide(t, 679 if hard else 784, 481 if hard else 576, 38) * env(t, 700, 31)
        x += .18 * glide(t, 1090 if hard else 1320, 616 if hard else 711, 32) * env(t, 1300, 38)
        x += .14 * noise(rng, t, 550, 3450) * env(t, 790, 92)
        accent(x, .060 if hard else .045, modes(t, [(505, .085, 30), (785, .056, 50)]))
        yield "bumper_hard" if hard else "bumper_soft", x, -6.8 if hard else -10.4


def airtime(rng):
    t = timeline(.34)
    # A short bend of a physical spring with a fast upward airy release.
    x = .40 * glide(t, 334, 753, 22) * env(t, 450, 13)
    x += .18 * glide(t, 693, 1771, 21) * env(t, 790, 19)
    x += .23 * noise(rng, t, 750, 4120) * env(t, 110, 22)
    accent(x, .053, modes(t, [(1210, .09, 38), (2419, .048, 50)]))
    yield "jump", x, -8.0

    # Landing has a lower downward click and skid, never the jump rise.
    for name, body, stop_band, decay in (
            ("wood", 274, 2500, 50), ("ice", 833, 4900, 43), ("metal", 395, 4000, 30)):
        t = timeline(.20 if name == "wood" else .23)
        x = .36 * glide(t, body * 1.22, body * .90, 30) * env(t, 800, decay)
        x += modes(t, [(body * 1.86, .17, decay + 13),
                      (body * 2.73, .10, decay + 19), (body * 3.94, .045, decay + 23)])
        x += .20 * noise(rng, t, 410 if name == "wood" else 790, stop_band) * env(t, 950, 59)
        yield f"landing_{name}", x, -8.7

    t = timeline(.38)
    x = modes(t, [(449, .22, 43), (898, .21, 32), (1347, .07, 45)])
    accent(x, .055, modes(t, [(1222, .29, 17), (1833, .11, 24), (2444, .053, 40)]))
    accent(x, .116, modes(t, [(1833, .12, 19), (2750, .045, 43)]))
    yield "landing_perfect", x, -9.0

    t = timeline(.47)
    x = .34 * glide(t, 539, 280, 20) * env(t, 560, 15)
    x += modes(t, [(532, .21, 34), (809, .18, 27), (1781, .065, 37)])
    x += .22 * noise(rng, t, 390, 3150) * env(t, 800, 44)
    accent(x, .082, modes(t, [(620, .19, 27), (930, .10, 31), (1524, .039, 46)]))
    yield "landing_big_air", x, -6.8


def write(ffmpeg, folder, name, signal, peak_db):
    # Fade the final 18 ms, and keep decoded oversampling headroom.
    signal *= 1.0 - np.clip((np.arange(len(signal)) - (len(signal)-576)) / 575, 0, 1)
    signal *= 10 ** (peak_db / 20) / np.max(np.abs(signal))
    pcm = np.rint(signal * 32767).astype("<i2").tobytes()
    with tempfile.TemporaryDirectory() as temp:
        path = Path(temp) / "foley.wav"
        with wave.open(str(path), "wb") as stream:
            stream.setparams((1, 2, SR, 0, "NONE", "not compressed"))
            stream.writeframes(pcm)
        subprocess.run([ffmpeg, "-hide_banner", "-loglevel", "error", "-y",
                        "-i", str(path), "-map_metadata", "-1", "-fflags", "+bitexact",
                        "-flags:a", "+bitexact", "-c:a", "libvorbis", "-q:a", "4",
                        str(folder / f"{name}.ogg")], check=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", type=Path,
                        default=Path(__file__).resolve().parents[1] / "assets/audio/sfx")
    parser.add_argument("--ffmpeg", default=shutil.which("ffmpeg"))
    cli = parser.parse_args()
    if not cli.ffmpeg:
        parser.error("FFmpeg with libvorbis is required.")
    cli.output.mkdir(parents=True, exist_ok=True)
    for i, design in enumerate((boosts, checkpoints, impacts, airtime)):
        rng = np.random.default_rng(10837 + i)
        for name, signal, peak_db in design(rng):
            write(cli.ffmpeg, cli.output, name, signal, peak_db)


if __name__ == "__main__":
    main()
