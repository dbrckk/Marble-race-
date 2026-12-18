#!/usr/bin/env python3
"""Original procedural soundtrack and loop library for Marble Race: Lost Tracks.

Every file is synthesised from scratch with numpy (no samples, no downloads):

  music/woodland_overture.wav  Woodworks score  22.05 kHz mono 16-bit seamless loop
  music/glacier_prism.wav      Glacier score    22.05 kHz mono 16-bit seamless loop
  music/forge_velocity.wav     Forge score      22.05 kHz mono 16-bit seamless loop
  music/marble_workshop.ogg    Menu score       44.1 kHz stereo Vorbis seamless loop
  music/pace_percussion.ogg    Adaptive drum stem 44.1 kHz stereo Vorbis, 12 bars
  sfx/airrush.ogg              High-speed wind bed, 5.6 s loop
  sfx/wood_roll.ogg            Wooden marble rolling loop, 3.0 s
  sfx/mechanism_loop.ogg       Clockwork mechanism loop, 2.0 s
  sfx/bridge_*_roll.ogg        Timber / ice / steel bridge rolling loops, 2.0 s
  sfx/boost.ogg, start.ogg, checkpoint.ogg, finish.ogg, count.ogg, fanfare.ogg

All loops share the game's 112 BPM / 12-bar grid (25.714 s) so the adaptive
percussion stem and the three world scores stay phase-locked. Notes are placed
into a circular buffer and reverb/delay fold around the loop boundary, so
there is no crossfade dip or click at the seam. Every file is mastered to a
measured EBU R128 target through FFmpeg, with a soft limiter under -1 dBFS.

Usage (numpy + imageio-ffmpeg, or FFmpeg on PATH):
    python3 tools/generate_soundtracks.py [woodland glacier forge menu perc loops sfx]
Set AUDIO_OUT to render into another directory (default: assets/audio).
"""
from __future__ import annotations

import os
import subprocess
import sys
import tempfile
import wave
from pathlib import Path

import numpy as np

SR = 44100
BPM = 112.0
BEAT = 60.0 / BPM
BAR = 4.0 * BEAT
BARS = 12
LOOP_SECONDS = BARS * BAR              # 25.7142857 s = 1 134 000 frames at 44.1 kHz
ROOT = Path(__file__).resolve().parents[1]
OUT = Path(os.environ.get("AUDIO_OUT", str(ROOT / "assets" / "audio")))
MUSIC = OUT / "music"
SFX = OUT / "sfx"
MUSIC.mkdir(parents=True, exist_ok=True)
SFX.mkdir(parents=True, exist_ok=True)

try:  # FFmpeg binary used for Vorbis encoding and EBU R128 loudness calibration.
    import imageio_ffmpeg

    FFMPEG = imageio_ffmpeg.get_ffmpeg_exe()
except Exception:  # pragma: no cover - fall back to a system FFmpeg
    FFMPEG = "ffmpeg"

_NOISE = np.random.default_rng(1)


def reseed(seed: int) -> None:
    global _NOISE
    _NOISE = np.random.default_rng(seed)


def hz(midi: float) -> float:
    return 440.0 * 2.0 ** ((midi - 69.0) / 12.0)


def frames(seconds: float) -> int:
    return int(round(seconds * SR))


def loop_frames() -> int:
    return frames(LOOP_SECONDS)


# ----------------------------------------------------------------------------
# Circular placement and effects
# ----------------------------------------------------------------------------

def place(buf: np.ndarray, start: float, sig: np.ndarray, gain: float = 1.0) -> None:
    """Add a note/sample into a circular buffer, wrapping its tail to the start."""
    n = len(buf)
    if not len(sig):
        return
    s = int(round(start * SR)) % n
    if len(sig) <= n:
        end = s + len(sig)
        if end <= n:
            buf[s:end] += sig * gain
        else:
            k = n - s
            buf[s:] += sig[:k] * gain
            buf[: end - n] += sig[k:] * gain
    else:
        idx = (s + np.arange(len(sig))) % n
        np.add.at(buf, idx, sig * gain)


def place_stereo(buf: np.ndarray, start: float, sig: np.ndarray, gain: float = 1.0,
                 pan: float = 0.5) -> None:
    """Equal-power pan a mono note into a stereo circular buffer (pan 0..1)."""
    angle = np.clip(pan, 0.0, 1.0) * np.pi * 0.5
    tmp = np.zeros(len(buf))
    place(tmp, start, sig, 1.0)
    buf[:, 0] += tmp * np.cos(angle) * gain
    buf[:, 1] += tmp * np.sin(angle) * gain


def _frequency_gain(length: int) -> np.ndarray:
    return np.fft.rfftfreq(length, 1.0 / SR)


def band_noise(seconds: float, low: float, high: float, seed: int,
               circular: bool = True) -> np.ndarray:
    """Band-limited noise; circular buffers stay seamless when repeated."""
    rng = np.random.default_rng(seed)
    n = frames(seconds)
    noise = rng.standard_normal(n)
    if not circular:
        noise[-1] = noise[0]
    spectrum = np.fft.rfft(noise)
    f = _frequency_gain(n)
    safe = np.maximum(f, 1e-3)
    response = 1.0 / np.sqrt((1.0 + (low / safe) ** 8) * (1.0 + (f / high) ** 8))
    out = np.fft.irfft(spectrum * response, n)
    return out / max(1e-12, float(np.std(out)))


def circular_reverb(x: np.ndarray, decay: float, wet: float, seed: int,
                    predelay: float = 0.018, damp: float = 5200.0,
                    stereo: bool = False) -> np.ndarray:
    """Add a circular convolution reverb so the tail wraps around the loop."""
    n = len(x)
    rng = np.random.default_rng(seed)
    ir_len = min(n, frames(min(decay * 5.0, LOOP_SECONDS)))

    def make_ir() -> np.ndarray:
        t = np.arange(ir_len) / SR
        env = np.exp(-t / decay) * (t >= predelay)
        ir = rng.standard_normal(ir_len) * env
        spectrum = np.fft.rfft(ir)
        f = np.fft.rfftfreq(ir_len, 1.0 / SR)
        spectrum *= 1.0 / (1.0 + (f / damp) ** 2) ** 0.8
        ir = np.fft.irfft(spectrum, ir_len)
        energy = float(np.sqrt(np.sum(ir * ir)))
        return ir / max(energy, 1e-9)

    def convolve(signal: np.ndarray, ir: np.ndarray) -> np.ndarray:
        padded = np.zeros(n)
        padded[: min(n, ir_len)] = ir
        return np.fft.irfft(np.fft.rfft(signal) * np.fft.rfft(padded), n)

    if stereo and x.ndim == 2:
        return np.stack([
            x[:, 0] + wet * convolve(x[:, 0], make_ir()),
            x[:, 1] + wet * convolve(x[:, 1], make_ir()),
        ], axis=1)
    return x + wet * convolve(x, make_ir())


def circular_delay(x: np.ndarray, seconds: float, feedback: float, mix: float) -> np.ndarray:
    """Circular echo; for stereo buffers echoes alternate sides (ping-pong)."""
    n = len(x)
    d = int(round(seconds * SR)) % n
    out = x.copy()
    if x.ndim == 2:
        for k in range(1, 5):
            gain = mix * feedback ** (k - 1)
            rolled = np.roll(x[:, (k + 1) % 2], d * k)
            out[:, k % 2] += rolled * gain
    else:
        for k in range(1, 5):
            out += np.roll(x, d * k) * (mix * feedback ** (k - 1))
    return out


def stereoize(mono: np.ndarray, width: float, offset_ms: float = 7.0) -> np.ndarray:
    """Create a modest-width stereo signal from a mono one (Haas + phase tilt)."""
    n = len(mono)
    shift = int(round(offset_ms * 0.001 * SR))
    delayed = np.roll(mono, shift)
    spectrum = np.fft.rfft(delayed)
    f = _frequency_gain(n)
    tilt = 1.0 / (1.0 + (f / 2400.0) ** 1.4)
    dark = np.fft.irfft(spectrum * tilt, n)
    left = mono * (1.0 - width * 0.15) + delayed * width * 0.25
    right = mono * (1.0 - width * 0.15) - delayed * width * 0.25 + (dark - mono) * width * 0.35
    return np.stack([left, right], axis=1)


def remove_dc(x: np.ndarray) -> np.ndarray:
    n = len(x)
    f = _frequency_gain(n)
    hp = 1.0 / np.sqrt(1.0 + (22.0 / np.maximum(f, 1e-3)) ** 8)
    if x.ndim == 2:
        return np.stack([np.fft.irfft(np.fft.rfft(x[:, c]) * hp, n) for c in range(x.shape[1])], axis=1)
    return np.fft.irfft(np.fft.rfft(x) * hp, n)


# ----------------------------------------------------------------------------
# Instruments
# ----------------------------------------------------------------------------

def mallet(freq: float, ring: float = 0.9, vel: float = 1.0, bright: float = 1.0) -> np.ndarray:
    """Warm marimba: fundamental, tuned 4th partial, bright 10th partial, mallet click."""
    n = frames(ring)
    t = np.arange(n) / SR
    w = 2 * np.pi * freq
    sig = np.zeros(n)
    for k, amp, decay in ((1.0, 1.0, 3.2), (3.98, 0.46 * bright, 9.5), (9.9, 0.16 * bright, 22.0)):
        if freq * k < 0.46 * SR:
            sig += amp * np.sin(w * k * t + 0.37 * k) * np.exp(-t * decay / max(ring, 0.2))
    c = min(n, frames(0.005))
    sig[:c] += _NOISE.normal(0, 1, c) * np.linspace(1, 0, c) ** 2 * 0.24 * bright
    return sig * np.minimum(1.0, t / 0.0009) * vel


def bell(freq: float, ring: float = 1.8, vel: float = 1.0, shimmer: float = 0.0012) -> np.ndarray:
    """Glass bell: inharmonic partials with slow beating pairs for shimmer."""
    n = frames(ring)
    t = np.arange(n) / SR
    sig = np.zeros(n)
    for k, amp, decay in ((1.0, 1.0, 2.4), (2.76, 0.56, 4.2), (5.40, 0.32, 7.4), (8.93, 0.19, 11.5)):
        f = freq * k
        if f < 0.45 * SR:
            sig += amp * np.sin(2 * np.pi * f * (1 + shimmer * k) * t + k) * np.exp(-t * decay / ring)
            sig += amp * 0.5 * np.sin(2 * np.pi * f * (1 - shimmer * k) * t + k * 1.7) * np.exp(-t * (decay + 1.2) / ring)
    c = min(n, frames(0.004))
    sig[:c] += _NOISE.normal(0, 1, c) * np.linspace(1, 0, c) ** 2 * 0.14
    return sig * np.minimum(1.0, t / 0.0012) * vel * 0.62


def _unused_bell_marker():
    pass


def rhodes(freq: float, dur: float, vel: float = 1.0) -> np.ndarray:
    """Soft electric piano: 2-op FM with decaying index, tine partial and tremolo."""
    n = frames(dur)
    t = np.arange(n) / SR
    index = 1.65 * np.exp(-t * (3.2 / max(dur, 0.3))) + 0.3
    carrier = np.sin(2 * np.pi * freq * t + index * np.sin(2 * np.pi * freq * t))
    tine = 0.11 * np.sin(2 * np.pi * freq * 7.0 * t) * np.exp(-t * 21.0)
    env = np.minimum(1.0, t / 0.007) * (0.35 + 0.65 * np.exp(-t * (1.5 / max(dur, 0.4))))
    tremolo = 1.0 - 0.06 * np.cos(2 * np.pi * 5.1 * t)
    rel = min(n, frames(0.06))
    env[-rel:] *= np.linspace(1, 0, rel)
    return (carrier * 0.78 + tine) * env * tremolo * vel


def pluck(freq: float, dur: float, vel: float = 1.0, bright: float = 1.0) -> np.ndarray:
    """Band-limited saw pluck whose upper partials die first (filter-envelope feel)."""
    n = frames(dur)
    t = np.arange(n) / SR
    sig = np.zeros(n)
    k = 1
    while freq * k < 0.45 * SR and k < 28:
        rate = (3.2 + 0.30 * k * k * bright) / max(dur * 0.9, 0.10)
        sig += (1.0 / k) * np.sin(2 * np.pi * freq * k * t + k * 0.45) * np.exp(-t * rate)
        k += 1
    env = np.minimum(1.0, t / 0.0025)
    rel = min(n, frames(0.012))
    env[-rel:] *= np.linspace(1, 0, rel)
    return sig * env * vel


def saw_bass(freq: float, dur: float, vel: float = 1.0, cutoff: float = 640.0,
             punch: float = 0.0) -> np.ndarray:
    n = frames(dur)
    t = np.arange(n) / SR
    sig = np.zeros(n)
    k = 1
    while freq * k < 0.45 * SR and k < 30:
        sig += (1.0 / k) * np.exp(-k * freq / cutoff) * np.sin(2 * np.pi * freq * k * t)
        k += 1
    env = np.minimum(1.0, t / 0.0035)
    if punch > 0.0:
        env *= 0.62 + 0.38 * np.exp(-t / max(punch, 0.02))
    rel = min(n, frames(0.028))
    env[-rel:] *= np.linspace(1, 0, rel)
    return sig * env * vel


def sub_bass(freq: float, dur: float, vel: float = 1.0) -> np.ndarray:
    n = frames(dur)
    t = np.arange(n) / SR
    sig = np.sin(2 * np.pi * freq * t) + 0.16 * np.sin(4 * np.pi * freq * t) * np.exp(-t * 5.0)
    env = np.minimum(1.0, t / 0.012) * (0.82 + 0.18 * np.exp(-t * 2.2))
    rel = min(n, frames(0.07))
    env[-rel:] *= np.linspace(1, 0, rel)
    return sig * env * vel


def pad(freqs, dur: float, vel: float = 1.0, attack: float = 0.5, release: float = 0.7,
        cutoff: float = 1350.0, detune: float = 0.0035, stereo: bool = False) -> np.ndarray:
    """Warm detuned additive pad; returns mono or (n, 2)."""
    n = frames(dur)
    t = np.arange(n) / SR
    out = np.zeros((n, 2)) if stereo else np.zeros(n)
    for i, freq in enumerate(freqs):
        voices = [(-detune, 0.12), (0.0, 0.5), (detune, 0.88)]
        for j, (det, pan) in enumerate(voices):
            ff = freq * (1.0 + det + 0.001 * i)
            sig = np.zeros(n)
            k = 1
            while ff * k < 0.45 * SR and k < 26:
                weight = (1.0 / k) * np.exp(-k * ff / cutoff)
                sig += weight * np.sin(2 * np.pi * ff * k * t + k * 0.6 + i * 1.3 + j)
                k += 1
            sig *= 0.84 + 0.16 * np.sin(2 * np.pi * (0.11 + 0.037 * i) * t + i + j)
            if stereo:
                ang = pan * np.pi * 0.5
                out[:, 0] += sig * np.cos(ang)
                out[:, 1] += sig * np.sin(ang)
            else:
                out += sig
    env = np.minimum(1.0, t / max(attack, 0.01))
    env *= np.minimum(1.0, (dur - t) / max(release, 0.01))
    env = np.clip(env, 0.0, 1.0)
    if stereo:
        out *= env[:, None] * vel
    else:
        out *= env * vel
    return out


def kick(vel: float = 1.0, f0: float = 150.0, f1: float = 44.0, decay: float = 16.0,
         click: float = 0.22) -> np.ndarray:
    n = frames(0.45)
    t = np.arange(n) / SR
    freq = f1 + (f0 - f1) * np.exp(-t * 34.0)
    phase = 2 * np.pi * np.cumsum(freq) / SR
    sig = np.sin(phase) * np.exp(-t * decay * 2.1)
    sig += _NOISE.normal(0, 1, n) * np.exp(-t * 165.0) * click * 0.45
    return sig * np.minimum(1.0, t / 0.0014) * vel * 0.92


def snare(vel: float = 1.0, tone: float = 188.0) -> np.ndarray:
    n = frames(0.30)
    t = np.arange(n) / SR
    noise = _NOISE.normal(0, 1, n)
    spectrum = np.fft.rfft(noise)
    f = _frequency_gain(n)
    band = 1.0 / np.sqrt((1 + (900.0 / np.maximum(f, 1e-3)) ** 4) * (1 + (f / 6800.0) ** 4))
    noise = np.fft.irfft(spectrum * band, n)
    noise /= max(1e-9, float(np.std(noise)))
    body = np.sin(2 * np.pi * (tone * t + 40.0 * np.exp(-t * 40.0) * t) * 1.0)
    sig = noise * np.exp(-t * 27.0) * 0.62 + body * np.exp(-t * 34.0) * 0.4
    return sig * np.minimum(1.0, t / 0.001) * vel * 0.7


def hat(vel: float = 1.0, open_: bool = False) -> np.ndarray:
    dur = 0.32 if open_ else 0.075
    n = frames(dur)
    t = np.arange(n) / SR
    noise = _NOISE.normal(0, 1, n)
    spectrum = np.fft.rfft(noise)
    f = _frequency_gain(n)
    response = 1.0 / np.sqrt(1.0 + (7200.0 / np.maximum(f, 1e-3)) ** 6)
    noise = np.fft.irfft(spectrum * response, n)
    noise /= max(1e-9, float(np.std(noise)))
    decay = 13.0 if open_ else 62.0
    return noise * np.exp(-t * decay) * np.minimum(1.0, t / 0.0008) * vel * (0.46 if open_ else 0.40)


def shaker(vel: float = 1.0) -> np.ndarray:
    n = frames(0.085)
    t = np.arange(n) / SR
    noise = _NOISE.normal(0, 1, n)
    spectrum = np.fft.rfft(noise)
    f = _frequency_gain(n)
    response = 1.0 / np.sqrt((1.0 + (4200.0 / np.maximum(f, 1e-3)) ** 6) * (1.0 + (f / 10500.0) ** 6))
    noise = np.fft.irfft(spectrum * response, n)
    noise /= max(1e-9, float(np.std(noise)))
    env = np.minimum(1.0, t / 0.008) * np.exp(-np.maximum(0.0, t - 0.008) * 46.0)
    return noise * env * vel * 0.36


def clap(vel: float = 1.0) -> np.ndarray:
    n = frames(0.30)
    t = np.arange(n) / SR
    noise = _NOISE.normal(0, 1, n)
    spectrum = np.fft.rfft(noise)
    f = _frequency_gain(n)
    band = 1.0 / np.sqrt((1 + (800.0 / np.maximum(f, 1e-3)) ** 4) * (1 + (f / 3800.0) ** 4))
    noise = np.fft.irfft(spectrum * band, n)
    noise /= max(1e-9, float(np.std(noise)))
    env = np.zeros(n)
    for k, centre in enumerate((0.0, 0.010, 0.021)):
        start = frames(centre)
        seg = np.arange(n - start)
        env[start:] += np.exp(-seg / SR * (65.0 if k < 2 else 17.0)) * (0.8 if k < 2 else 0.6)
    return noise * env * np.minimum(1.0, t / 0.0009) * vel * 0.35


def woodblock(freq: float = 740.0, vel: float = 1.0) -> np.ndarray:
    n = frames(0.10)
    t = np.arange(n) / SR
    sig = np.sin(2 * np.pi * freq * t) * np.exp(-t * 78.0)
    sig += 0.42 * np.sin(2 * np.pi * freq * 2.41 * t) * np.exp(-t * 105.0)
    sig += _NOISE.normal(0, 1, n) * np.exp(-t * 300.0) * 0.15
    return sig * np.minimum(1.0, t / 0.0008) * vel * 0.72


def rim(vel: float = 1.0) -> np.ndarray:
    n = frames(0.07)
    t = np.arange(n) / SR
    sig = np.sin(2 * np.pi * 1720.0 * t) * np.exp(-t * 190.0)
    sig += 0.5 * np.sin(2 * np.pi * 420.0 * t) * np.exp(-t * 120.0)
    sig += _NOISE.normal(0, 1, n) * np.exp(-t * 380.0) * 0.35
    return sig * np.minimum(1.0, t / 0.0006) * vel * 0.62


def anvil(freq: float = 372.0, vel: float = 1.0) -> np.ndarray:
    n = frames(1.6)
    t = np.arange(n) / SR
    sig = np.zeros(n)
    for ratio, amp, decay in ((1.0, 0.62, 3.4), (2.77, 0.42, 5.0), (4.33, 0.30, 7.2),
                              (6.58, 0.22, 10.5), (9.05, 0.12, 15.0)):
        sig += amp * np.sin(2 * np.pi * freq * ratio * t + ratio) * np.exp(-t * decay)
    sig += _NOISE.normal(0, 1, n) * np.exp(-t * 120.0) * 0.5
    return sig * np.minimum(1.0, t / 0.0009) * vel * 0.42


def tom(freq: float = 115.0, vel: float = 1.0) -> np.ndarray:
    n = frames(0.42)
    t = np.arange(n) / SR
    f_env = freq * (1.0 + 0.6 * np.exp(-t * 22.0))
    phase = 2 * np.pi * np.cumsum(f_env) / SR
    sig = np.sin(phase) * np.exp(-t * 12.0)
    sig += _NOISE.normal(0, 1, n) * np.exp(-t * 60.0) * 0.22
    return sig * np.minimum(1.0, t / 0.001) * vel * 0.72


def riser(dur: float, low: float = 300.0, high: float = 4800.0, vel: float = 1.0) -> np.ndarray:
    """Rising noise sweep that ends at full level (place so it ends on a bar line)."""
    n = frames(dur)
    t = np.arange(n) / SR
    noise = _NOISE.normal(0, 1, n)
    out = np.zeros(n)
    # Crossfade two static bands with a power curve for a rising illusion.
    low_band = band_noise_arr(noise, low, low * 2.2)
    high_band = band_noise_arr(noise, high * 0.55, high)
    p = (t / max(dur, 1e-6)) ** 1.8
    out = low_band * (1 - p) + high_band * p
    out *= p ** 1.2 * vel * 0.5
    edge = min(n, frames(0.012))
    out[-edge:] *= np.linspace(1.0, 0.0, edge)
    return out


def band_noise_arr(noise: np.ndarray, low: float, high: float) -> np.ndarray:
    n = len(noise)
    spectrum = np.fft.rfft(noise)
    f = _frequency_gain(n)
    response = 1.0 / np.sqrt((1.0 + (low / np.maximum(f, 1e-3)) ** 6) * (1.0 + (f / high) ** 6))
    out = np.fft.irfft(spectrum * response, n)
    return out / max(1e-9, float(np.std(out)))


# ----------------------------------------------------------------------------
# Mastering, encoding and verification helpers
# ----------------------------------------------------------------------------

def steam_hiss(seed: int, dur: float = 0.55, vel: float = 1.0) -> np.ndarray:
    """Industrial steam release: crisp attack and noisy decay (a-loopable)."""
    n = frames(dur)
    x = band_noise(dur, 1500.0, 5200.0, seed, circular=False)[:n]
    t = np.arange(n) / SR
    env = np.minimum(1.0, t / 0.012) * np.exp(-t * 7.0)
    return x * env * vel * 0.32


def measure_loudness(path: Path) -> tuple[float, float]:
    """Return (integrated LUFS, sample peak in dBFS) using FFmpeg's EBU R128 meter."""
    run = subprocess.run(
        [FFMPEG, "-hide_banner", "-nostats", "-i", str(path), "-af", "ebur128=peak=true",
         "-f", "null", "-"], capture_output=True, text=True)
    text = run.stderr
    lufs = -70.0
    peak = -99.0
    for line in text.splitlines():
        stripped = line.strip()
        if stripped.startswith("I:") and "LUFS" in stripped:
            try:
                lufs = float(stripped.split()[1])
            except ValueError:
                pass
        if stripped.startswith("Peak:") and "dBFS" in stripped:
            try:
                peak = max(peak, float(stripped.split()[1]))
            except ValueError:
                pass
    return lufs, peak


def _write_wav(path: Path, samples: np.ndarray, rate: int = SR) -> None:
    data = np.clip(samples, -0.999, 0.999)
    if data.ndim == 2:
        channels = data.shape[1]
        pcm = (data * 32767.0).astype("<i2").reshape(-1)
    else:
        channels = 1
        pcm = (data * 32767.0).astype("<i2")
    with wave.open(str(path), "wb") as handle:
        handle.setnchannels(channels)
        handle.setsampwidth(2)
        handle.setframerate(rate)
        handle.writeframes(pcm.tobytes())


def air_shelf(x: np.ndarray, gain_db: float, corner: float = 2400.0) -> np.ndarray:
    """Gentle high shelf for presence; circular (safe for loops)."""
    if abs(gain_db) < 0.05:
        return x
    n = len(x)
    f = _frequency_gain(n)
    shelf = 1.0 + (10 ** (gain_db / 20.0) - 1.0) * (f / corner) ** 2 / (1.0 + (f / corner) ** 2)
    if x.ndim == 2:
        return np.stack([np.fft.irfft(np.fft.rfft(x[:, c]) * shelf, n) for c in range(2)], axis=1)
    return np.fft.irfft(np.fft.rfft(x) * shelf, n)


def master(samples: np.ndarray, target_lufs: float, ceiling_db: float = -1.0,
           air_db: float = 0.0, decimate: bool = False) -> np.ndarray:
    """Drive the mix through a soft tanh limiter and bisect the gain to hit LUFS.

    With decimate=True the 44.1 kHz render is first converted to the 22.05 kHz
    mono QOA master, so the loudness measurement matches the shipped file.
    """
    ceiling = 10.0 ** (ceiling_db / 20.0)
    clean = air_shelf(remove_dc(samples), air_db)
    rate = SR
    if decimate:
        if clean.ndim == 2:
            clean = clean.mean(axis=1)
        clean = downsample_half(clean)
        rate = 22050

    def shaped(gain: float) -> np.ndarray:
        return ceiling * np.tanh(clean * gain / ceiling)

    def loudness_at(gain: float) -> float:
        with tempfile.TemporaryDirectory() as tmp:
            probe = Path(tmp) / "probe.wav"
            _write_wav(probe, shaped(gain), rate)
            return measure_loudness(probe)[0]

    # Bisect in log space on the tanh drive so loudness meets the target closely.
    l_low, l_high = -18.0, 27.0
    best = shaped(10 ** (l_low / 20.0))
    for _ in range(9):
        mid = 0.5 * (l_low + l_high)
        current = loudness_at(10 ** (mid / 20.0))
        best = shaped(10 ** (mid / 20.0))
        if current < target_lufs:
            l_low = mid
        else:
            l_high = mid
    return best


def master_rms(samples: np.ndarray, target_rms_db: float, ceiling_db: float = -1.0,
               air_db: float = 0.0) -> np.ndarray:
    """Short one-shots: calibrate RMS through the same soft limiter (EBU gating
    cannot measure sub-400 ms cues reliably)."""
    ceiling = 10.0 ** (ceiling_db / 20.0)
    clean = air_shelf(remove_dc(samples), air_db)
    gain = 10 ** (target_rms_db / 20.0) / max(1e-9, float(np.sqrt(np.mean(clean ** 2))))
    for _ in range(8):
        shaped = ceiling * np.tanh(clean * gain / ceiling)
        rms = float(np.sqrt(np.mean(shaped ** 2)))
        gain *= 10 ** ((target_rms_db - 20.0 * np.log10(max(rms, 1e-9))) / 20.0)
    return ceiling * np.tanh(clean * gain / ceiling)


def downsample_half(x: np.ndarray) -> np.ndarray:
    """Circular FFT half-band decimation 44.1 kHz -> 22.05 kHz (keeps loop seam exact)."""
    n = len(x)
    out_n = n // 2
    spectrum = np.fft.rfft(x)
    # Keep only the lower half of the spectrum; rfft() of the shorter buffer must
    # be scaled by out_n / n to preserve amplitude.
    return np.fft.irfft(spectrum[: out_n // 2 + 1], out_n) * (out_n / float(n))


def write_wav_master(name: str, samples: np.ndarray, target_lufs: float, mono_22k: bool = True,
                     air_db: float = 0.0, ceiling_db: float = -1.5) -> None:
    mastered = master(samples, target_lufs, ceiling_db, air_db, decimate=mono_22k)
    if mastered.ndim == 2:
        mastered = mastered.mean(axis=1)
    final = OUT / "music" / name
    data = np.clip(mastered, -0.999, 0.999)
    pcm = (data * 32767.0).astype("<i2")
    with wave.open(str(final), "wb") as handle:
        handle.setnchannels(1)
        handle.setsampwidth(2)
        handle.setframerate(22050 if mono_22k else SR)
        handle.writeframes(pcm.tobytes())
    lufs, peak = measure_loudness(final)
    print(f"{name:24s} {len(pcm)/22050:6.3f}s  {lufs:6.1f} LUFS  peak {peak:5.1f} dBFS  {final.stat().st_size//1024} KiB")


def write_ogg_master(path: Path, samples: np.ndarray, target: float, quality: int = 6,
                     channels: int = 2, mode: str = "lufs", air_db: float = 0.0) -> None:
    if mode == "rms":
        mastered = master_rms(samples, target, -1.5, air_db)
    else:
        mastered = master(samples, target, -2.0, air_db)
    if channels == 1 and mastered.ndim == 2:
        mastered = mastered.mean(axis=1)
    with tempfile.TemporaryDirectory() as tmp:
        source = Path(tmp) / "master.wav"
        _write_wav(source, mastered)
        subprocess.run([FFMPEG, "-hide_banner", "-loglevel", "error", "-y", "-i", str(source),
                        "-c:a", "libvorbis", "-q:a", str(quality), "-ar", str(SR),
                        "-ac", str(channels), str(path)], check=True)
    lufs, peak = measure_loudness(path)
    print(f"{path.name:24s} {len(mastered)/SR:6.3f}s  {lufs:6.1f} LUFS  peak {peak:5.1f} dBFS  {path.stat().st_size//1024} KiB")


def b(bar: int, beat: float) -> float:
    """Absolute time (seconds) of a beat inside the 12-bar loop (bar 0-indexed)."""
    return (bar * 4.0 + beat) * BEAT


# ----------------------------------------------------------------------------
# WOODWORKS — "Woodland Overture" (F major, 112 BPM, 12 bars)
# ----------------------------------------------------------------------------

def render_woodland() -> np.ndarray:
    reseed(11201)
    n = loop_frames()
    melody = np.zeros(n)
    harmony = np.zeros(n)
    bass = np.zeros(n)
    perc_kick = np.zeros(n)
    perc_shaker = np.zeros(n)
    perc_wood = np.zeros(n)
    sparkle = np.zeros(n)
    lift = np.zeros(n)

    # Bar -> (bass root, rhodes voicing, pad voicing)
    F = (41, [57, 60, 64, 69], [53, 57, 60, 65])
    Dm = (38, [57, 62, 65, 69], [50, 53, 57, 62])
    Bb = (34, [58, 62, 65, 70], [46, 50, 53, 58])
    C = (36, [55, 60, 64, 67], [48, 52, 55, 60])
    progression = [F, F, Dm, Bb, F, C, Dm, Bb, F, C, Bb, F]
    walk = {41: 45, 38: 42, 34: 46, 36: 48}  # approach note into the next chord's root

    # Marimba lead — 8th/quarter phrases, mostly chord tones with stepwise passing notes.
    lead = [
        # phrase A (bars 1-4)
        (0, 0.0, 0.75, 77, 0.95), (0, 0.75, 0.25, 74, 0.55), (0, 1.0, 0.5, 72, 0.75),
        (0, 1.5, 0.75, 69, 0.85), (0, 2.5, 0.5, 72, 0.7), (0, 3.0, 1.0, 74, 0.8),
        (1, 0.0, 0.5, 72, 0.85), (1, 1.0, 0.5, 69, 0.6), (1, 1.5, 0.75, 72, 0.8),
        (1, 2.5, 0.5, 74, 0.65), (1, 3.0, 1.0, 77, 0.85),
        (2, 0.0, 0.75, 74, 0.95), (2, 0.75, 0.25, 72, 0.55), (2, 1.0, 0.5, 69, 0.8),
        (2, 1.5, 1.25, 74, 0.9), (2, 3.0, 0.5, 77, 0.7), (2, 3.5, 0.5, 74, 0.65),
        (3, 0.0, 1.0, 72, 0.8), (3, 1.0, 0.5, 69, 0.7), (3, 1.5, 1.5, 65, 0.75),
        # phrase B (bars 5-8)
        (4, 0.0, 0.75, 72, 0.95), (4, 0.75, 0.25, 74, 0.55), (4, 1.0, 0.5, 77, 0.8),
        (4, 1.5, 0.75, 81, 0.95), (4, 2.5, 0.5, 79, 0.7), (4, 3.0, 1.0, 77, 0.85),
        (5, 0.0, 0.5, 76, 0.85), (5, 0.5, 0.5, 74, 0.65), (5, 1.0, 0.75, 72, 0.8),
        (5, 1.75, 0.25, 74, 0.55), (5, 2.0, 0.5, 76, 0.7), (5, 2.5, 1.25, 79, 0.9),
        (6, 0.0, 0.75, 74, 0.9), (6, 0.75, 0.25, 72, 0.55), (6, 1.0, 0.5, 74, 0.75),
        (6, 1.5, 0.5, 77, 0.8), (6, 2.0, 1.0, 74, 0.8), (6, 3.0, 0.5, 72, 0.65), (6, 3.5, 0.5, 69, 0.6),
        (7, 0.0, 1.0, 74, 0.85), (7, 1.0, 0.5, 77, 0.8), (7, 1.5, 1.0, 74, 0.8),
        (7, 2.5, 0.5, 72, 0.65), (7, 3.0, 1.0, 69, 0.75),
        # phrase C (bars 9-12) — recap with a lift
        (8, 0.0, 0.75, 77, 0.95), (8, 0.75, 0.25, 74, 0.55), (8, 1.0, 0.5, 72, 0.75),
        (8, 1.5, 0.75, 69, 0.85), (8, 2.5, 0.5, 72, 0.7), (8, 3.0, 1.0, 74, 0.8),
        (9, 0.0, 0.5, 76, 0.85), (9, 0.5, 0.5, 74, 0.65), (9, 1.0, 0.5, 72, 0.75),
        (9, 1.5, 0.75, 76, 0.85), (9, 2.5, 0.5, 79, 0.8), (9, 3.0, 1.0, 76, 0.85),
        (10, 0.0, 0.75, 74, 0.95), (10, 0.75, 0.25, 72, 0.55), (10, 1.0, 0.5, 74, 0.75),
        (10, 1.5, 1.0, 77, 0.9), (10, 2.5, 0.5, 74, 0.7), (10, 3.0, 1.0, 72, 0.8),
        (11, 0.0, 1.0, 69, 0.8), (11, 1.0, 0.5, 72, 0.75), (11, 1.5, 0.5, 74, 0.75),
        (11, 2.0, 0.5, 72, 0.65), (11, 2.5, 1.25, 69, 0.7),
    ]
    for bar, beat, dur, midi, vel in lead:
        note = mallet(hz(midi), ring=1.15, vel=vel, bright=1.0)
        place(melody, b(bar, beat), note, 0.55)
    # Gentle octave sparkle an octave up at selected downbeats.
    for bar in (0, 4, 8):
        place(melody, b(bar, 0.0), mallet(hz(lead[0][3] + 12), ring=1.0, vel=0.35, bright=0.8), 0.45)
    # Celesta twinkles answer the odd-bar phrases two octaves above the pad.
    for bar in (1, 3, 5, 7, 9, 11):
        tones = [m + 24 for m in progression[bar][2][1:]]
        for beat, tone_index, vel in ((0.50, 2, 0.28), (1.50, 1, 0.22), (2.50, 0, 0.26),
                                      (3.25, 1, 0.20), (3.50, 2, 0.24)):
            place(sparkle, b(bar, beat), bell(hz(tones[tone_index % len(tones)]),
                ring=0.80, vel=vel, shimmer=0.0011), 0.40)

    for bar in range(BARS):
        root, voicing, pad_notes = progression[bar]
        next_chord = progression[(bar + 1) % BARS]
        # Rhodes comping: two relaxed hits, second one pushed to the "and" of 2.
        for beat, dur, vel in ((0.0, 1.9, 0.7), (2.5, 1.35, 0.55)):
            for i, midi in enumerate(voicing):
                place(harmony, b(bar, beat) + i * 0.012, rhodes(hz(midi), dur * BEAT, vel=vel), 0.20)
        # Warm pad bed one octave below the rhodes voicing.
        place(harmony, b(bar, 0.0), pad([hz(m) for m in pad_notes], BAR + 0.2, vel=0.24,
                                        attack=0.35, release=0.6, cutoff=1050.0), 1.0)
        # Recap lift (bars 9-12): a bright upper pad opens the last phrase.
        if bar >= 8:
            place(lift, b(bar, 0.0), pad([hz(m + 12) for m in pad_notes[-3:]], BAR + 0.3,
                                         vel=0.15, attack=0.55, release=0.7, cutoff=2600.0), 1.0)
        # Pizzicato bass: root, offbeat rest, fifth/root again, chromatic-ish approach.
        place(bass, b(bar, 0.0), saw_bass(hz(root), 1.35 * BEAT, vel=0.95, cutoff=420.0, punch=0.12), 0.58)
        place(bass, b(bar, 2.0), saw_bass(hz(root), 0.85 * BEAT, vel=0.78, cutoff=430.0, punch=0.1), 0.55)
        pick = walk.get(next_chord[0], next_chord[0] + 7)
        place(bass, b(bar, 3.5), saw_bass(hz(pick), 0.42 * BEAT, vel=0.6, cutoff=480.0), 0.46)

        # Soft kit: kick on 1 and 3, brushed shaker 16ths, woodblock offbeats.
        place(perc_kick, b(bar, 0.0), kick(vel=0.72, f0=118.0, f1=46.0, decay=11.0, click=0.12), 0.50)
        place(perc_kick, b(bar, 2.0), kick(vel=0.5, f0=112.0, f1=46.0, decay=12.0, click=0.08), 0.44)
        for step in range(16):
            accent = 1.0 if step % 4 == 0 else (0.62 if step % 2 == 1 else 0.48)
            place(perc_shaker, b(bar, step * 0.25), shaker(vel=accent), 0.36)
        for beat in (1.5, 3.5):
            place(perc_wood, b(bar, beat), woodblock(690.0 if beat < 2 else 810.0, vel=0.5), 0.5)
        if bar in (3, 7, 11):
            place(perc_wood, b(bar, 3.75), woodblock(920.0, vel=0.35), 0.42)

    melody = circular_reverb(circular_delay(melody, 0.75 * BEAT, 0.24, 0.16), 0.95, 0.22, 101)
    harmony = circular_reverb(harmony, 1.15, 0.20, 102)
    perc_shaker = circular_reverb(perc_shaker, 0.35, 0.12, 103)
    sparkle = circular_reverb(circular_delay(sparkle, 0.5 * BEAT, 0.20, 0.12), 1.25, 0.28, 104)
    lift = circular_reverb(lift, 1.6, 0.24, 105)

    mix = melody * 1.2 + harmony * 0.85 + bass * 0.8 + perc_kick * 0.8 + perc_shaker * 2.0 + perc_wood * 1.5 + sparkle * 0.85 + lift * 0.95
    return mix


# ----------------------------------------------------------------------------
# GLACIER — "Glacier Prism" (B minor / D major, 112 BPM, 12 bars)
# ----------------------------------------------------------------------------

def render_glacier() -> np.ndarray:
    reseed(22402)
    n = loop_frames()
    bells = np.zeros(n)
    arps = np.zeros(n)
    padbuf = np.zeros(n)
    bass = np.zeros(n)
    perc_soft = np.zeros(n)
    ticks = np.zeros(n)
    choir = np.zeros(n)
    swell = np.zeros(n)

    # Bm(add9), Gmaj7, Em9, A6/9 — lydian colour from the F#/C# extensions.
    Bm = (35, [59, 62, 66, 69], [47, 54, 59, 61, 66], [71, 74, 78, 81])
    G = (31, [55, 59, 62, 66], [43, 50, 55, 59, 62], [66, 71, 74, 78])
    Em = (40, [55, 59, 62, 64], [40, 47, 52, 55, 59], [67, 71, 74, 76])
    A = (33, [57, 61, 64, 66], [45, 52, 57, 59, 61], [69, 73, 76, 78])
    D = (38, [54, 57, 62, 66], [38, 45, 50, 54, 57], [66, 69, 74, 78])
    prog = [Bm, G, Em, A, Bm, G, D, A, Em, Bm, G, A]

    # Slow glass-bell melody (two bar phrases, lots of air).
    melody = [
        (0, 0.0, 1.6, 78, 0.9), (0, 2.0, 1.2, 81, 0.85), (0, 3.25, 0.9, 86, 0.8),
        (1, 0.0, 2.4, 83, 0.9), (1, 2.5, 1.0, 78, 0.7),
        (2, 0.0, 1.6, 79, 0.9), (2, 2.0, 1.4, 83, 0.85),
        (3, 0.0, 2.2, 85, 0.9), (3, 2.5, 0.9, 81, 0.7),
        (4, 0.0, 1.4, 78, 0.88), (4, 1.5, 1.4, 86, 0.9), (4, 3.25, 0.9, 81, 0.72),
        (5, 0.0, 2.4, 83, 0.9), (5, 2.5, 1.0, 78, 0.7),
        (6, 0.0, 1.5, 81, 0.88), (6, 1.75, 1.3, 86, 0.88), (6, 3.25, 0.9, 90, 0.78),
        (7, 0.0, 2.2, 85, 0.9), (7, 2.5, 0.9, 81, 0.7),
        (8, 0.0, 1.6, 79, 0.9), (8, 2.0, 1.4, 83, 0.85),
        (9, 0.0, 1.2, 81, 0.86), (9, 1.5, 0.9, 78, 0.72), (9, 2.25, 1.2, 86, 0.9),
        (10, 0.0, 2.4, 83, 0.9), (10, 2.5, 1.0, 78, 0.7),
        (11, 0.0, 1.4, 85, 0.88), (11, 1.5, 0.9, 88, 0.82), (11, 2.25, 1.6, 90, 0.86),
    ]
    for bar, beat, dur, midi, vel in melody:
        place(bells, b(bar, beat), bell(hz(midi), ring=1.9, vel=vel), 0.50)
        if dur > 1.2:
            place(bells, b(bar, beat) + 0.012, bell(hz(midi - 12), ring=1.6, vel=vel * 0.35), 0.30)

    # Procedural 16th-note arpeggio over each bar's chord tones, with breathing rests.
    pattern = [0, 1, 2, 3, 2, 1, 2, 3, 0, 1, 2, 3, 2, 3, 1, 2]
    for bar in range(BARS):
        tones = prog[bar][3]
        for step in range(16):
            if bar % 4 == 0 and step < 2:
                continue                    # downbeat stays clear for the melody
            if step in (7, 15) and bar % 2 == 1:
                continue                    # tiny breath
            note = tones[pattern[step] % len(tones)]
            vel = 0.42 if step % 4 == 0 else (0.30 if step % 2 == 0 else 0.34)
            place(arps, b(bar, step * 0.25), bell(hz(note + 12), ring=0.8, vel=vel, shimmer=0.0006), 0.34)
        # Sub bass: one long note per bar with a soft pulse on beat 2.5.
        root = prog[bar][0]
        place(bass, b(bar, 0.0), sub_bass(hz(root), 2.9 * BEAT, vel=0.86), 0.52)
        place(bass, b(bar, 2.5), sub_bass(hz(root), 1.3 * BEAT, vel=0.42), 0.44)
        # Glassy pad grows across the bar.
        place(padbuf, b(bar, 0.0), pad([hz(m) for m in prog[bar][2]], BAR + 0.25, vel=0.30,
                                       attack=0.55, release=0.8, cutoff=1500.0), 1.0)
        # High airy sheen an octave above the top chord tones.
        place(choir, b(bar, 0.0), pad([hz(m + 12) for m in prog[bar][2][-2:]], BAR + 0.3,
                                      vel=0.17, attack=0.75, release=0.85, cutoff=3000.0), 1.0)
        # Sparse half-time percussion: soft kick, shaker 16ths, rim on the offbeats.
        place(perc_soft, b(bar, 0.0), kick(vel=0.52, f0=96.0, f1=40.0, decay=9.0, click=0.06), 0.48)
        if bar % 2 == 1:
            place(perc_soft, b(bar, 2.5), kick(vel=0.35, f0=92.0, f1=40.0, decay=10.0, click=0.04), 0.42)
        for step in range(16):
            accent = 0.9 if step % 4 == 0 else (0.5 if step % 2 == 0 else 0.62)
            place(ticks, b(bar, step * 0.25), shaker(vel=accent), 0.28)
        for beat in (1.5, 3.0):
            place(ticks, b(bar, beat), rim(vel=0.34), 0.38)

    # Aurora swells that resolve on the bar-9 downbeat and wrap into bar 1.
    place(swell, b(8, 0.0) - 2.0 * BEAT, riser(2.0 * BEAT, 600.0, 5200.0, vel=0.50), 0.38)
    place(swell, b(0, 0.0) - 2.0 * BEAT, riser(2.0 * BEAT, 600.0, 5200.0, vel=0.34), 0.34)
    bells = circular_reverb(circular_delay(bells, 1.5 * BEAT, 0.28, 0.2), 2.3, 0.34, 201)
    arps = circular_reverb(circular_delay(arps, 0.75 * BEAT, 0.3, 0.18), 1.9, 0.30, 202)
    padbuf = circular_reverb(padbuf, 2.1, 0.20, 203)
    ticks = circular_reverb(ticks, 0.6, 0.16, 204)
    choir = circular_reverb(choir, 2.3, 0.30, 205)
    swell = circular_reverb(swell, 1.3, 0.18, 206)

    return bells * 1.1 + arps * 1.5 + padbuf * 0.7 + bass * 0.8 + perc_soft * 0.8 + ticks * 2.2 + choir * 0.9 + swell * 0.8


# ----------------------------------------------------------------------------
# FORGE — "Forge Velocity" (D minor, 112 BPM, 12 bars)
# ----------------------------------------------------------------------------

def render_forge() -> np.ndarray:
    reseed(33603)
    n = loop_frames()
    lead = np.zeros(n)
    stabs = np.zeros(n)
    bass = np.zeros(n)
    kickbuf = np.zeros(n)
    snarebuf = np.zeros(n)
    hats = np.zeros(n)
    metal = np.zeros(n)
    toms = np.zeros(n)
    fx = np.zeros(n)
    steam = np.zeros(n)

    Dm = (38, [62, 65, 69, 74])
    Bb = (34, [58, 62, 65, 70])
    C = (36, [60, 64, 67, 72])
    F = (41, [65, 69, 72, 77])
    Gm = (43, [62, 67, 70, 74])
    A = (45, [57, 61, 64, 69])
    prog = [Dm, Dm, Bb, C, Dm, F, Gm, A, Dm, Bb, C, Dm]

    # --- driving 16th-note bass ostinato -------------------------------------
    bass_steps = [0, 2, 3, 6, 8, 10, 11, 14]
    for bar in range(BARS):
        root = prog[bar][0]
        for step in bass_steps:
            octave_up = 12 if step in (6, 14) else 0
            vel = 1.0 if step in (0, 8) else (0.74 if step in (3, 11) else 0.62)
            length = 0.5 * BEAT if step in (0, 8) else 0.30 * BEAT
            note = saw_bass(hz(root + octave_up), length, vel=vel, cutoff=760.0, punch=0.07)
            place(bass, b(bar, step * 0.25), note, 0.56)

    # --- chord stabs on syncopated offbeats ----------------------------------
    for bar in range(BARS):
        voicing = prog[bar][1]
        for step in (3, 6, 11):
            for i, midi in enumerate(voicing):
                place(stabs, b(bar, step * 0.25) + i * 0.006,
                      pluck(hz(midi), 0.34 * BEAT, vel=0.62, bright=1.1), 0.26)

    # --- lead: sparse answer phrases in the middle 4-bar sections ------------
    lead_notes = [
        (2, 0.0, 0.6, 77, 0.9), (2, 0.75, 0.5, 81, 0.82), (2, 1.5, 0.9, 82, 0.88),
        (2, 2.5, 0.5, 81, 0.78), (2, 3.0, 0.9, 77, 0.8),
        (3, 0.0, 0.75, 79, 0.9), (3, 1.0, 0.5, 76, 0.78), (3, 1.5, 0.9, 79, 0.85),
        (3, 2.5, 0.5, 84, 0.88), (3, 3.0, 0.9, 79, 0.8),
        (6, 0.0, 0.6, 79, 0.9), (6, 0.75, 0.5, 82, 0.82), (6, 1.5, 0.9, 86, 0.9),
        (6, 2.5, 0.5, 82, 0.78), (6, 3.0, 0.9, 79, 0.8),
        (7, 0.0, 0.75, 81, 0.92), (7, 1.0, 0.5, 76, 0.78), (7, 1.5, 0.9, 81, 0.85),
        (7, 2.5, 0.5, 85, 0.88), (7, 3.0, 0.9, 81, 0.82),
        (8, 0.0, 0.6, 74, 0.92), (8, 0.75, 0.5, 77, 0.82), (8, 1.5, 0.9, 81, 0.9),
        (8, 2.5, 0.5, 86, 0.88), (8, 3.0, 0.9, 81, 0.82),
        (9, 0.0, 0.75, 82, 0.9), (9, 1.0, 0.5, 81, 0.78), (9, 1.5, 0.9, 77, 0.85),
        (9, 2.5, 0.5, 74, 0.78), (9, 3.0, 0.9, 77, 0.8),
        (10, 0.0, 0.6, 79, 0.9), (10, 0.75, 0.5, 84, 0.84), (10, 1.5, 0.9, 88, 0.9),
        (10, 2.5, 0.5, 84, 0.8), (10, 3.0, 0.9, 79, 0.82),
        (11, 0.0, 0.75, 77, 0.9), (11, 1.0, 0.5, 74, 0.8), (11, 1.5, 0.9, 69, 0.85),
        (11, 2.5, 0.5, 74, 0.8), (11, 3.0, 0.9, 77, 0.86),
    ]
    for bar, beat, dur, midi, vel in lead_notes:
        place(lead, b(bar, beat), pluck(hz(midi), dur * BEAT, vel=vel, bright=1.0), 0.40)

    # --- drums ----------------------------------------------------------------
    for bar in range(BARS):
        for beat in (0.0, 1.0, 2.0, 3.0):
            place(kickbuf, b(bar, beat), kick(vel=0.95, f0=165.0, f1=47.0, decay=15.0, click=0.26), 0.62)
        place(kickbuf, b(bar, 2.75), kick(vel=0.5, f0=140.0, f1=48.0, decay=17.0, click=0.14), 0.46)
        for beat in (1.0, 3.0):
            place(snarebuf, b(bar, beat), snare(vel=0.9), 0.56)
        # Ghost snares in the sixteenth gaps tighten the driving groove.
        place(snarebuf, b(bar, 1.75), snare(vel=0.26), 0.42)
        place(snarebuf, b(bar, 3.75), snare(vel=0.22), 0.40)
        for step in range(16):
            if step % 4 == 2:
                place(hats, b(bar, step * 0.25), hat(vel=0.75, open_=True), 1.0)
            else:
                accent = 0.78 if step % 2 == 0 else 0.48
                place(hats, b(bar, step * 0.25), hat(vel=accent), 1.0)
        if bar in (0, 4, 8):
            place(metal, b(bar, 0.0), anvil(372.0, vel=0.7), 0.62)
        if bar in (2, 6, 10):
            # Echoing anvil answers between the kicks and backbeat snare.
            place(metal, b(bar, 1.5), anvil(415.0, vel=0.34), 0.48)
            place(metal, b(bar, 3.5), anvil(523.0, vel=0.28), 0.48)
        if bar in (3, 7, 11):
            # tom fill on the last beat
            place(toms, b(bar, 2.5), tom(140.0, vel=0.7), 0.52)
            place(toms, b(bar, 2.75), tom(118.0, vel=0.8), 0.52)
            place(toms, b(bar, 3.0), tom(98.0, vel=0.9), 0.52)
            place(toms, b(bar, 3.5), tom(82.0, vel=0.65), 0.48)

    # Section risers that resolve on the bar-9 downbeat and wrap into bar 1.
    place(fx, b(8, 0.0) - 1.5 * BEAT, riser(1.5 * BEAT, vel=0.8), 0.5)
    place(fx, b(0, 0.0) - 1.5 * BEAT, riser(1.5 * BEAT, vel=0.6), 0.45)
    # Steam releases mark each four-bar section and its turnaround.
    for bar in (0, 4, 8):
        place(steam, b(bar, 0.0), steam_hiss(5100 + bar, 0.55, 0.90), 0.55)
        place(steam, b(bar, 3.75), steam_hiss(5200 + bar, 0.38, 0.55), 0.45)

    lead = circular_reverb(circular_delay(lead, 0.75 * BEAT, 0.26, 0.18), 1.1, 0.18, 301)
    stabs = circular_reverb(circular_delay(stabs, 0.75 * BEAT, 0.18, 0.12), 0.8, 0.14, 302)
    metal = circular_reverb(metal, 1.6, 0.24, 303)
    snarebuf = circular_reverb(snarebuf, 0.55, 0.10, 304)
    fx = circular_reverb(fx, 0.8, 0.12, 305)
    steam = circular_reverb(steam, 0.8, 0.10, 306)

    return lead * 1.15 + stabs * 1.35 + bass * 0.8 + kickbuf * 0.8 + snarebuf * 1.2 + hats * 0.95 + metal * 1.1 + toms * 0.9 + fx * 1.3 + steam * 0.8


# ----------------------------------------------------------------------------
# MENU — "Marble Workshop" (G major, 112 BPM, 12 bars, stereo)
# ----------------------------------------------------------------------------

def render_menu() -> np.ndarray:
    reseed(44804)
    n = loop_frames()
    melody = np.zeros((n, 2))
    harmony = np.zeros((n, 2))
    padbuf = np.zeros((n, 2))
    bass = np.zeros(n)
    kickbuf = np.zeros(n)
    shakers = np.zeros(n)
    woodb = np.zeros(n)
    arps = np.zeros((n, 2))

    G = (43, [59, 62, 67, 71], [43, 50, 55, 59, 62])
    Em = (40, [59, 62, 64, 67], [40, 47, 52, 55, 59])
    Cmaj = (36, [55, 60, 62, 64], [36, 43, 48, 52, 55])
    D = (38, [57, 62, 66, 69], [38, 45, 50, 54, 57])
    Bm = (47, [59, 62, 66, 69], [47, 54, 59, 62, 66])
    Gb = (43, [55, 59, 62, 67], [43, 50, 55, 59, 62])  # G/B
    Dsus = (38, [55, 60, 62, 64], [38, 45, 50, 55, 57])
    prog = [G, Em, Cmaj, D, G, Bm, Cmaj, D, Em, Cmaj, Gb, D]

    # Marimba melody (G major: F#), warm and curious.
    lead = [
        (0, 0.0, 0.75, 74, 0.92), (0, 0.75, 0.25, 76, 0.55), (0, 1.0, 0.5, 74, 0.75),
        (0, 1.5, 0.75, 71, 0.82), (0, 2.5, 0.5, 74, 0.7), (0, 3.0, 1.0, 79, 0.86),
        (1, 0.0, 0.5, 76, 0.85), (1, 0.5, 0.5, 74, 0.65), (1, 1.0, 0.75, 71, 0.78),
        (1, 1.75, 0.25, 74, 0.55), (1, 2.0, 0.5, 76, 0.72), (1, 2.5, 1.25, 79, 0.88),
        (2, 0.0, 0.75, 76, 0.9), (2, 0.75, 0.25, 74, 0.55), (2, 1.0, 0.5, 72, 0.76),
        (2, 1.5, 0.75, 76, 0.82), (2, 2.5, 0.5, 79, 0.72), (2, 3.0, 1.0, 76, 0.85),
        (3, 0.0, 0.5, 74, 0.86), (3, 0.5, 0.5, 78, 0.7), (3, 1.0, 0.75, 81, 0.9),
        (3, 1.75, 0.25, 79, 0.58), (3, 2.0, 0.5, 78, 0.72), (3, 2.5, 1.25, 74, 0.85),
        (4, 0.0, 0.75, 74, 0.94), (4, 0.75, 0.25, 76, 0.55), (4, 1.0, 0.5, 79, 0.8),
        (4, 1.5, 0.75, 83, 0.92), (4, 2.5, 0.5, 81, 0.7), (4, 3.0, 1.0, 79, 0.85),
        (5, 0.0, 0.5, 78, 0.84), (5, 0.5, 0.5, 76, 0.66), (5, 1.0, 0.75, 74, 0.78),
        (5, 1.75, 0.25, 76, 0.55), (5, 2.0, 0.5, 78, 0.72), (5, 2.5, 1.25, 71, 0.82),
        (6, 0.0, 0.75, 76, 0.9), (6, 0.75, 0.25, 74, 0.55), (6, 1.0, 0.5, 76, 0.76),
        (6, 1.5, 0.5, 79, 0.8), (6, 2.0, 1.0, 76, 0.8), (6, 3.0, 0.5, 74, 0.66), (6, 3.5, 0.5, 72, 0.6),
        (7, 0.0, 1.0, 74, 0.86), (7, 1.0, 0.5, 78, 0.8), (7, 1.5, 1.0, 74, 0.8),
        (7, 2.5, 0.5, 71, 0.66), (7, 3.0, 1.0, 69, 0.76),
        (8, 0.0, 0.75, 76, 0.92), (8, 0.75, 0.25, 74, 0.55), (8, 1.0, 0.5, 71, 0.76),
        (8, 1.5, 0.75, 76, 0.82), (8, 2.5, 0.5, 79, 0.72), (8, 3.0, 1.0, 83, 0.88),
        (9, 0.0, 0.5, 81, 0.86), (9, 0.5, 0.5, 79, 0.66), (9, 1.0, 0.75, 76, 0.78),
        (9, 1.75, 0.25, 79, 0.56), (9, 2.0, 0.5, 81, 0.74), (9, 2.5, 1.25, 84, 0.9),
        (10, 0.0, 0.5, 83, 0.84), (10, 0.5, 0.5, 79, 0.66), (10, 1.0, 0.5, 74, 0.74),
        (10, 1.5, 0.75, 79, 0.82), (10, 2.5, 0.5, 76, 0.7), (10, 3.0, 1.0, 74, 0.82),
        (11, 0.0, 1.0, 74, 0.82), (11, 1.0, 0.5, 78, 0.76), (11, 1.5, 0.5, 74, 0.68),
        (11, 2.0, 0.5, 71, 0.64), (11, 2.5, 1.25, 74, 0.78),
    ]
    for bar, beat, dur, midi, vel in lead:
        place_stereo(melody, b(bar, beat),
                     mallet(hz(midi), ring=1.1, vel=vel, bright=1.0), 0.52, pan=0.58)

    # Rhodes comping slightly left / wide, with a little strum.
    for bar in range(BARS):
        root, voicing, pad_notes = prog[bar]
        next_root = prog[(bar + 1) % BARS][0]
        for beat, dur, vel in ((0.0, 2.0, 0.68), (2.5, 1.25, 0.5)):
            for i, midi in enumerate(voicing):
                place_stereo(harmony, b(bar, beat) + i * 0.011, rhodes(hz(midi), dur * BEAT, vel=vel),
                             0.19, pan=0.36 + 0.05 * i)
        place(padbuf, b(bar, 0.0), pad([hz(m) for m in pad_notes], BAR + 0.25, vel=0.26,
                                       attack=0.4, release=0.7, cutoff=1200.0, stereo=True), 1.0)
        # Warm bass: root, offbeat, walking approach up to the next root.
        place(bass, b(bar, 0.0), saw_bass(hz(root), 1.4 * BEAT, vel=0.9, cutoff=400.0, punch=0.14), 0.6)
        place(bass, b(bar, 2.0), saw_bass(hz(root), 0.9 * BEAT, vel=0.74, cutoff=410.0, punch=0.1), 0.56)
        approach = root + (5 if next_root < root else -2)
        approach = max(28, min(47, approach))
        place(bass, b(bar, 3.5), saw_bass(hz(approach), 0.42 * BEAT, vel=0.58, cutoff=450.0), 0.46)

        # Percussion: soft kick, 16th shakers, woodblock on the offbeats.
        place(kickbuf, b(bar, 0.0), kick(vel=0.74, f0=122.0, f1=45.0, decay=11.0, click=0.12), 0.52)
        place(kickbuf, b(bar, 2.0), kick(vel=0.5, f0=116.0, f1=45.0, decay=12.0, click=0.08), 0.45)
        for step in range(16):
            accent = 1.0 if step % 4 == 0 else (0.6 if step % 2 == 1 else 0.46)
            place(shakers, b(bar, step * 0.25), shaker(vel=accent), 0.34)
        for beat in (1.5, 3.5):
            place(woodb, b(bar, beat), woodblock(700.0 if beat < 2 else 820.0, vel=0.5), 0.48)
        if bar in (3, 7, 11):
            place(woodb, b(bar, 3.75), woodblock(930.0, vel=0.35), 0.42)
        # Soft right-side bell arpeggio answering the melody every second bar.
        if bar % 2 == 0:
            tones = [voicing[1] + 24, voicing[2] + 24, voicing[3] + 24, voicing[1] + 24]
            for i, midi in enumerate(tones):
                place_stereo(arps, b(bar, 1.25 + i * 0.25),
                             bell(hz(midi), ring=1.2, vel=0.3, shimmer=0.0008), 0.30, pan=0.78)

    melody_stereo = circular_reverb(circular_delay(melody, 0.75 * BEAT, 0.24, 0.16),
                                    1.0, 0.22, 501, stereo=True)
    harmony = circular_reverb(harmony, 1.2, 0.2, 502, stereo=True)
    arps = circular_reverb(circular_delay(arps, 1.5 * BEAT, 0.3, 0.2), 1.8, 0.3, 503, stereo=True)
    padbuf = circular_reverb(padbuf, 1.4, 0.16, 504, stereo=True)
    shakers = circular_reverb(stereoize(shakers, 0.6), 0.35, 0.12, 505, stereo=True)

    mix = melody_stereo * 1.2 + harmony * 0.9 + padbuf * 0.75 + arps * 1.3 + shakers * 1.7
    mono_bed = bass * 0.8 + kickbuf * 0.8 + woodb * 1.5
    mix[:, 0] += mono_bed
    mix[:, 1] += mono_bed
    return mix


# ----------------------------------------------------------------------------
# Adaptive 112 BPM drum stem (stereo OGG, 12 bars)
# ----------------------------------------------------------------------------

def render_percussion() -> np.ndarray:
    reseed(55005)
    n = loop_frames()
    bed = np.zeros((n, 2))
    hats = np.zeros(n)
    for bar in range(BARS):
        for beat in (0.0, 1.5, 2.0, 3.5):
            place_stereo(bed, b(bar, beat), kick(vel=0.40, f0=132.0, f1=46.0, decay=13.0, click=0.16), 0.5, pan=0.5)
        for step in range(16):
            accent = 1.0 if step % 4 == 0 else (0.5 if step % 2 == 0 else 0.66)
            place(hats, b(bar, step * 0.25), hat(vel=accent * 0.8), 1.0)
        if bar % 4 == 3:
            place_stereo(bed, b(bar, 2.5), tom(120.0, vel=0.45), 0.5, pan=0.35)
            place_stereo(bed, b(bar, 3.0), tom(95.0, vel=0.56), 0.5, pan=0.5)
            place_stereo(bed, b(bar, 3.5), tom(78.0, vel=0.45), 0.5, pan=0.65)
        if bar % 2 == 0:
            place_stereo(bed, b(bar, 1.0), clap(vel=0.7), 0.62, pan=0.55)
        for beat in (1.5, 3.5):
            place_stereo(bed, b(bar, beat), rim(vel=0.45), 0.5, pan=0.38 if beat < 2 else 0.62)
    hats_stereo = stereoize(hats, 0.7)
    hats_stereo = circular_reverb(hats_stereo, 0.35, 0.10, 601, stereo=True)
    bed = circular_reverb(bed, 0.5, 0.10, 602, stereo=True)
    return bed + hats_stereo * 0.32


# ----------------------------------------------------------------------------
# Loop beds: wind, rolling, bridge surfaces, mechanism
# ----------------------------------------------------------------------------

def render_airrush() -> np.ndarray:
    """5.6 s stereo wind loop: three circular noise bands with slow breathing."""
    reseed(66006)
    seconds = 5.6
    n = frames(seconds)
    t = np.arange(n) / SR
    channels = []
    for channel in range(2):
        low = band_noise(seconds, 70.0, 420.0, 661 + channel)
        mid = band_noise(seconds, 380.0, 2100.0, 663 + channel)
        high = band_noise(seconds, 1900.0, 6200.0, 665 + channel)
        breathe = 0.72 + 0.16 * np.sin(2 * np.pi * ((2 + channel) / seconds) * t + 0.6 * channel)
        gust = 0.6 + 0.4 * np.sin(2 * np.pi * ((6 + channel) / seconds) * t + 1.1)
        sig = low * 0.38 * breathe + mid * 0.46 * (0.55 + 0.45 * gust) + high * 0.20 * gust
        channels.append(sig)
    return np.stack(channels, axis=1)


def render_wood_roll() -> np.ndarray:
    """3.0 s stereo wooden rolling loop: low rumble, fine grain, soft periodic thud."""
    reseed(77007)
    seconds = 3.0
    n = frames(seconds)
    t = np.arange(n) / SR
    channels = []
    for channel in range(2):
        rumble = band_noise(seconds, 55.0, 260.0, 771 + channel)
        grain = band_noise(seconds, 480.0, 2600.0, 773 + channel)
        shimmer = band_noise(seconds, 2800.0, 7600.0, 775 + channel)
        wobble = 0.78 + 0.22 * np.sin(2 * np.pi * 4.0 * t + 0.6 * channel)
        grain_lfo = 0.55 + 0.45 * np.sin(2 * np.pi * 7.0 * t + 1.2 + 0.4 * channel)
        sig = rumble * 0.46 * wobble + grain * 0.52 * grain_lfo + shimmer * 0.14 * wobble
        # Tiny periodic contact thumps (rolling over plank seams), circular by construction.
        phase = np.mod(t * 4.0 + 0.13 * channel, 1.0)
        thump = np.exp(-phase * 26.0) * np.sin(2 * np.pi * 92.0 * phase)
        sig += thump * 0.16
        channels.append(sig)
    return np.stack(channels, axis=1)


def render_bridge_roll(name: str) -> np.ndarray:
    """2.0 s stereo bridge rolling loops for timber, ice and steel decks."""
    seconds = 2.0
    n = frames(seconds)
    t = np.arange(n) / SR
    seed = {"timber": 88008, "ice": 89009, "steel": 90010}[name]
    reseed(seed)
    channels = []
    for channel in range(2):
        if name == "timber":
            body = band_noise(seconds, 120.0, 700.0, seed + 1 + channel)
            bright = band_noise(seconds, 700.0, 2600.0, seed + 3 + channel)
            rate, decay = 8.0, 62.0
            sig = body * 0.78 + bright * 0.24
            joints = (np.mod(t * rate + 0.12 * channel, 1.0) / rate)
            sig += (np.minimum(1.0, joints * 900.0) * np.exp(-joints * decay)) * (
                np.sin(2 * np.pi * 228.0 * joints) * 0.9 + np.sin(2 * np.pi * 566.0 * joints) * 0.3)
        elif name == "ice":
            body = band_noise(seconds, 1100.0, 4600.0, seed + 1 + channel)
            low = band_noise(seconds, 250.0, 900.0, seed + 3 + channel)
            shimmer = 0.82 + 0.18 * np.sin(2 * np.pi * 3.0 * t + 0.5 * channel)
            sig = (body * 0.50 + low * 0.42) * shimmer
            joints = (np.mod(t * 5.5 + 0.17 * channel, 1.0) / 5.5)
            sig += (np.minimum(1.0, joints * 1200.0) * np.exp(-joints * 120.0)) * (
                np.sin(2 * np.pi * 1430.0 * joints) * 0.35 + np.sin(2 * np.pi * 2580.0 * joints) * 0.2)
        else:  # steel
            body = band_noise(seconds, 160.0, 820.0, seed + 1 + channel)
            ring = band_noise(seconds, 1200.0, 3800.0, seed + 3 + channel)
            sig = body * 0.62 + ring * 0.16
            joints = (np.mod(t * 12.0 + 0.09 * channel, 1.0) / 12.0)
            sig += (np.minimum(1.0, joints * 1500.0) * np.exp(-joints * 70.0)) * (
                np.sin(2 * np.pi * 384.0 * joints) * 0.9 + np.sin(2 * np.pi * 908.0 * joints) * 0.65
                + np.sin(2 * np.pi * 1955.0 * joints) * 0.3)
        channels.append(sig)
    return np.stack(channels, axis=1)


def render_mechanism_loop() -> np.ndarray:
    """2.0 s stereo clockwork loop: gear whirr with eight evenly spaced pawl clicks."""
    reseed(91011)
    seconds = 2.0
    n = frames(seconds)
    t = np.arange(n) / SR
    channels = []
    for channel in range(2):
        whirr = (np.sin(2 * np.pi * 77.0 * t) * 0.020
                 + np.sin(2 * np.pi * 154.0 * t + 0.6 * np.sin(2 * np.pi * 7.0 * t)) * 0.022
                 + np.sin(2 * np.pi * 310.0 * t) * 0.008)
        whirr *= 0.68 + 0.24 * np.sin(2 * np.pi * 4.0 * t + 0.3 * channel) ** 2
        hiss = band_noise(seconds, 900.0, 4200.0, 911 + channel) * 0.016
        sig = whirr + hiss
        for k in range(8):
            at = int(round((k * 0.25 + 0.012 * channel) * SR)) % n
            length = frames(0.05)
            age = np.arange(length) / SR
            click = (np.sin(2 * np.pi * 1280.0 * age) * 0.55 + np.sin(2 * np.pi * 2420.0 * age) * 0.28)
            click += _NOISE.normal(0, 1, length) * 0.4
            click *= np.exp(-age * 110.0) * 0.20
            place(sig, at / SR, click, 1.0)
        channels.append(sig)
    return np.stack(channels, axis=1)


# ----------------------------------------------------------------------------
# Tonal one-shot cues (boost, countdown, start, checkpoint, finish, fanfare)
# ----------------------------------------------------------------------------

def _single_channel(mono: np.ndarray) -> np.ndarray:
    return mono


def render_boost() -> np.ndarray:
    """0.5 s stereo ignition: rising harmonic sweep, airy whoosh, sub thump."""
    reseed(92012)
    dur = 0.5
    n = frames(dur)
    t = np.arange(n) / SR
    glide = 165.0 + (760.0 - 165.0) * (t / dur) ** 0.72
    phase = 2 * np.pi * np.cumsum(glide) / SR
    sweep = np.sin(phase) * 0.55 + np.sin(phase * 1.5) * 0.20 + np.sin(phase * 2.0) * 0.10
    sweep *= np.minimum(1.0, t / 0.02) * np.exp(-np.maximum(0.0, t - 0.18) * 6.2)
    thump = np.sin(2 * np.pi * np.cumsum(52.0 + 70.0 * np.exp(-t * 26.0)) / SR) * np.exp(-t * 15.0) * 0.45
    whoosh = band_noise_arr(_NOISE.normal(0, 1, n), 900.0, 6200.0) * (t / dur) ** 1.4 * np.exp(-np.maximum(0.0, t - 0.3) * 9.0) * 0.18
    mono = sweep * 0.55 + thump + whoosh
    left = mono + band_noise_arr(_NOISE.normal(0, 1, n), 1800.0, 7000.0) * (t / dur) ** 1.6 * 0.10
    right = mono - band_noise_arr(_NOISE.normal(0, 1, n), 1800.0, 7000.0) * (t / dur) ** 1.6 * 0.10
    env = np.minimum(1.0, (dur - t) / 0.03).clip(0, 1)
    return np.stack([left, right], axis=1) * env[:, None]


def render_start() -> np.ndarray:
    """0.36 s bright mallet triad rising to a confident 'go' (stereo)."""
    reseed(93013)
    dur = 0.40
    n = frames(dur)
    out = np.zeros(n)
    for i, (midi, when, vel) in enumerate(((72, 0.0, 0.8), (76, 0.055, 0.85), (79, 0.11, 0.95), (84, 0.165, 1.0))):
        sig = mallet(hz(midi + 12), ring=0.55, vel=vel, bright=1.25) * 0.5
        start = frames(when)
        seg = sig[: n - start]
        out[start:] += seg
    out[: frames(0.004)] += _NOISE.normal(0, 1, frames(0.004)) * np.linspace(1, 0, frames(0.004)) ** 2 * 0.2
    env = np.minimum(1.0, (dur - np.arange(n) / SR) / 0.04).clip(0, 1)
    return stereoize(out * env, 0.5)


def render_count() -> np.ndarray:
    """0.16 s clean countdown tick: sine blip with a short wooden knock."""
    reseed(94014)
    dur = 0.16
    n = frames(dur)
    t = np.arange(n) / SR
    blip = np.sin(2 * np.pi * 880.0 * t) * np.exp(-t * 34.0) * 0.72
    blip += np.sin(2 * np.pi * 1760.0 * t) * np.exp(-t * 55.0) * 0.18
    knock = _NOISE.normal(0, 1, n) * np.exp(-t * 300.0) * 0.16
    sig = (blip + knock) * np.minimum(1.0, t / 0.0012)
    env = np.minimum(1.0, (dur - t) / 0.02).clip(0, 1)
    return sig * env


def render_checkpoint() -> np.ndarray:
    """0.42 s two-note rising checkpoint chime (stereo, light shimmer)."""
    reseed(95015)
    dur = 0.46
    n = frames(dur)
    out = np.zeros(n)
    for midi, when, vel in ((79, 0.0, 0.8), (88, 0.10, 0.95)):
        sig = bell(hz(midi), ring=0.42, vel=vel, shimmer=0.0008)
        start = frames(when)
        seg = sig[: n - start]
        out[start:start + len(seg)] += seg * 0.55
    env = np.minimum(1.0, (dur - np.arange(n) / SR) / 0.03).clip(0, 1)
    return stereoize(out * env, 0.45)


def render_finish() -> np.ndarray:
    """1.8 s resolved finish arpeggio with a warm tail."""
    reseed(96016)
    dur = 1.8
    n = frames(dur)
    out = np.zeros(n)
    for i, (midi, when, vel) in enumerate(((72, 0.0, 0.9), (76, 0.09, 0.85), (79, 0.18, 0.9),
                                             (84, 0.28, 0.95), (88, 0.42, 0.9), (91, 0.58, 0.85))):
        sig = bell(hz(midi), ring=1.3, vel=vel, shimmer=0.0009)
        start = frames(when)
        seg = sig[: n - start]
        out[start:start + len(seg)] += seg * 0.5
    # Soft chord swell under the bells.
    for midi in (60, 64, 67):
        sig = rhodes(hz(midi), dur, vel=0.3)
        out[: min(n, len(sig))] += sig[: min(n, len(sig))] * 0.6
    env = np.minimum(1.0, (dur - np.arange(n) / SR) / 0.25).clip(0, 1)
    return stereoize(out * env, 0.55)


def render_fanfare() -> np.ndarray:
    """2.1 s victory fanfare: rising bell run over a warm brass-ish chord stack."""
    reseed(97017)
    dur = 2.15
    n = frames(dur)
    total = frames(dur + 1.5)
    out = np.zeros(total)
    run = ((76, 0.0, 0.85), (80, 0.16, 0.88), (83, 0.32, 0.92), (88, 0.50, 0.98), (91, 0.68, 0.92), (96, 0.90, 0.95))
    for midi, when, vel in run:
        sig = bell(hz(midi), ring=1.5, vel=vel, shimmer=0.0009)
        start = frames(when)
        seg = sig[: total - start]
        out[start:start + len(seg)] += seg * 0.46
    chord_start = frames(0.50)
    for midi in (60, 64, 67, 72):
        pad_sig = pad([hz(midi), hz(midi + 12)], dur - 0.5, vel=0.42, attack=0.12, release=0.5, cutoff=2100.0)
        out[chord_start:chord_start + len(pad_sig)] += pad_sig[: total - chord_start] * 0.6
    out = circular_reverb(out, 0.7, 0.2, 971, stereo=False)
    # Trim to the musical length; the 1.5 s extra buffer keeps the reverb tail
    # from wrapping onto the opening bell.
    out = out[:n]
    env = np.minimum(1.0, (dur - np.arange(n) / SR) / 0.3).clip(0, 1)
    return stereoize(out * env, 0.55)


# ----------------------------------------------------------------------------
# Entry point
# ----------------------------------------------------------------------------

def main() -> None:
    wanted = sys.argv[1:] or ["woodland", "glacier", "forge", "menu", "perc", "loops", "sfx"]
    if "woodland" in wanted:
        write_wav_master("woodland_overture.wav", render_woodland(), -16.0, True, air_db=5.0)
    if "glacier" in wanted:
        write_wav_master("glacier_prism.wav", render_glacier(), -16.0, True, air_db=6.0)
    if "forge" in wanted:
        # Dense hats/anvils/steam need a lower sample ceiling to keep the
        # inter-sample true peak under -1 dBTP after the air shelf.
        write_wav_master("forge_velocity.wav", render_forge(), -15.5, True, air_db=3.0, ceiling_db=-3.8)
    if "menu" in wanted:
        write_ogg_master(MUSIC / "marble_workshop.ogg", render_menu(), -16.0, quality=6, air_db=5.0)
    if "perc" in wanted:
        write_ogg_master(MUSIC / "pace_percussion.ogg", render_percussion(), -18.0, quality=5, air_db=0.0)
    if "loops" in wanted:
        write_ogg_master(SFX / "airrush.ogg", render_airrush(), -18.0, quality=5)
        write_ogg_master(SFX / "wood_roll.ogg", render_wood_roll(), -19.0, quality=5)
        for surface in ("timber", "ice", "steel"):
            write_ogg_master(SFX / f"bridge_{surface}_roll.ogg", render_bridge_roll(surface), -19.0, quality=5)
        write_ogg_master(SFX / "mechanism_loop.ogg", render_mechanism_loop(), -19.0, quality=5)
    if "sfx" in wanted:
        write_ogg_master(SFX / "boost.ogg", render_boost(), -14.5, quality=5, mode="rms")
        write_ogg_master(SFX / "start.ogg", render_start(), -15.0, quality=5, mode="rms")
        write_ogg_master(SFX / "count.ogg", render_count(), -15.0, quality=5, channels=1, mode="rms")
        write_ogg_master(SFX / "checkpoint.ogg", render_checkpoint(), -15.5, quality=5, mode="rms")
        write_ogg_master(SFX / "finish.ogg", render_finish(), -15.5, quality=5)
        write_ogg_master(SFX / "fanfare.ogg", render_fanfare(), -14.5, quality=5)
    print("generate_soundtracks: done")


if __name__ == "__main__":
    main()
