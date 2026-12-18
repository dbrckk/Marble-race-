#!/usr/bin/env python3
"""Original orchestral soundtracks rendered with the GeneralUser GS
soundfont (tools/sf2 renderer) instead of raw oscillators.

Run with the audio venv (numpy + tinysoundfont):
    /opt/data/venvs/audio/bin/python tools/render_orchestral_soundtracks.py [woodland glacier forge menu perc]

Outputs (loop-exact, 112 BPM, 24 bars = 51.428571 s = 2 268 000 samples):
    assets/audio/music/woodland_overture.ogg
    assets/audio/music/glacier_prism.ogg
    assets/audio/music/forge_velocity.ogg
    assets/audio/music/marble_workshop.ogg   (menu)
    assets/audio/music/pace_percussion.ogg   (adaptive race drum stem)

GeneralUser GS by S. Christian Collins (GeneralUser GS License v2.0:
free for music creation incl. commercial recordings; the SF2 itself is
not redistributed, only these original-composition audio renders).
Compositions, arrangement, stems, circular reverb and mastering are
original to this project.
"""
from __future__ import annotations

import os
import re
import shutil
import struct
import subprocess
import sys
import tempfile
import wave
from pathlib import Path

import numpy as np
import tinysoundfont

ROOT = Path(__file__).resolve().parents[1]
OUT = Path(os.environ.get("AUDIO_OUT", str(ROOT / "assets" / "audio" / "music")))
SF2 = os.environ.get("SF2_PATH", "/opt/data/tools/sf2/GeneralUser-GS.sf2")
FFMPEG = os.environ.get("FFMPEG", shutil.which("ffmpeg") or "ffmpeg")

SR = 44100
BPM = 112.0
BEAT = 23625                     # samples per beat at 44.1 kHz / 112 BPM
BARS = 24
LOOP_BEATS = BARS * 4            # 96
LOOP = LOOP_BEATS * BEAT         # 2 268 000 samples = 51.428571 s
TAIL_BEATS = 10.0

NOTE_OFFSET = {"C": 0, "C#": 1, "Db": 1, "D": 2, "D#": 3, "Eb": 3, "E": 4, "F": 5,
               "F#": 6, "Gb": 6, "G": 7, "G#": 8, "Ab": 8, "A": 9, "A#": 10, "Bb": 10,
               "B": 11}


def n(name: str) -> int:
    """'F#5' -> MIDI number (C4 = 60)."""
    name = name.strip()
    if name.lstrip("-").isdigit():
        return int(name)
    pitch = name[:-1]
    return 12 * (int(name[-1]) + 1) + NOTE_OFFSET[pitch]


def P(spec: str, vel: int = 92, transpose: int = 0, off_vel: float = 0.86):
    """'D5:0:1 G5:1:.5' -> [(beat, dur, key, velocity)] with softer off-beats."""
    out = []
    for tok in spec.replace("|", " ").split():
        name, beat, dur = tok.split(":")
        beat = float(beat)
        dur = float(dur)
        on_beat = abs(beat - round(beat)) < 1e-6
        out.append((beat, dur, n(name) + transpose, vel if on_beat else int(round(vel * off_vel))))
    return out


class Track:
    def __init__(self, name: str, preset: int, peak_db: float, pan: float = 0.0,
                 drums: bool = False, bank: int = 0):
        self.name = name
        self.preset = preset
        self.peak_db = peak_db
        self.pan = pan
        self.drums = drums
        self.bank = bank
        self.notes: list[tuple[float, float, int, int]] = []

    def add(self, beat: float, dur: float, key: int, vel: int = 90) -> None:
        self.notes.append((beat, dur, int(key), int(np.clip(vel, 1, 127))))

    def phrase(self, notes, at: float = 0.0, vel_scale: float = 1.0, transpose: int = 0) -> None:
        for beat, dur, key, vel in notes:
            self.add(at + beat, dur, key + transpose, int(round(vel * vel_scale)))


def _events(track: Track):
    ev = []
    for beat, dur, key, vel in track.notes:
        on = int(round(beat * BEAT))
        off = max(on + 1, int(round((beat + dur) * BEAT)))
        ev.append((off, 0, key, 0))      # note-offs first at shared boundaries
        ev.append((on, 1, key, vel))
    ev.sort(key=lambda e: (e[0], e[1]))
    return ev


def render_track(track: Track) -> np.ndarray:
    """Renders one track dry, folds its ring-out circularly (exact loop)."""
    if not track.notes:
        return np.zeros((LOOP, 2), dtype=np.float64)
    synth = tinysoundfont.Synth(samplerate=SR)
    sid = synth.sfload(SF2)
    synth.program_select(0, sid, track.bank, track.preset, is_drums=track.drums)
    total = LOOP + int(TAIL_BEATS * BEAT)
    chunks = []
    pos = 0

    def pump(until: int) -> None:
        nonlocal pos
        while pos < until:
            step = min(until - pos, 2048)
            buf = np.frombuffer(synth.generate(step), dtype=np.float32).reshape(-1, 2)
            chunks.append(buf.astype(np.float64))
            pos += step

    for sample, kind, key, vel in _events(track):
        pump(min(sample, total))
        if pos >= total:
            break
        if kind == 1:
            synth.noteon(0, key, vel)
        else:
            synth.noteoff(0, key)
    pump(total)
    raw = np.concatenate(chunks, axis=0)
    out = raw[:LOOP].copy()
    tail = raw[LOOP:]
    i = 0
    while i < len(tail):
        seg = min(LOOP, len(tail) - i)
        out[:seg] += tail[i:i + seg]
        i += seg
    peak = float(np.abs(out).max())
    if peak > 1e-9:
        out *= (10.0 ** (track.peak_db / 20.0)) / peak
    if abs(track.pan) > 1e-6:
        out[:, 0] *= min(1.0, 1.0 - track.pan)
        out[:, 1] *= min(1.0, 1.0 + track.pan)
    return out


# ---------------------------------------------------------------------------
# Circular space: synthetic stereo hall impulse + FFT convolution
# ---------------------------------------------------------------------------

def make_ir(rt60: float, seconds: float, predelay: float, damp: float, seed: int) -> np.ndarray:
    rng = np.random.default_rng(seed)
    n_ir = int(SR * seconds)
    t = np.arange(n_ir) / SR
    pre = np.zeros(int(SR * predelay))
    ir = np.zeros((n_ir + len(pre), 2), dtype=np.float64)
    freqs = np.fft.rfftfreq(n_ir, 1.0 / SR)
    fc = 7500.0 - 5200.0 * np.clip(damp, 0.0, 1.0)
    for ch in range(2):
        noise = rng.standard_normal(n_ir) * np.exp(-6.9078 * t / rt60)
        spec = np.fft.rfft(noise) / np.sqrt(1.0 + (freqs / fc) ** 2)
        tail = np.fft.irfft(spec, n=n_ir)
        tail *= np.minimum(1.0, t / 0.004)  # no click at the IR onset
        tail /= np.sqrt(np.sum(tail ** 2)) or 1.0
        ir[len(pre):, ch] = tail
    return ir


def circular_wet(dry: np.ndarray, ir: np.ndarray) -> np.ndarray:
    n = dry.shape[0]
    wet = np.zeros_like(dry)
    for ch in range(2):
        k = np.zeros(n, dtype=np.float64)
        m = min(len(ir), n)
        k[:m] = ir[:m, ch]
        wet[:, ch] = np.fft.irfft(np.fft.rfft(dry[:, ch]) * np.fft.rfft(k), n=n)
    return wet


def highpass_circular(x: np.ndarray, cutoff: float = 28.0) -> np.ndarray:
    n = x.shape[0]
    freqs = np.fft.rfftfreq(n, 1.0 / SR)
    hp = 1.0 - 1.0 / np.sqrt(1.0 + (freqs / cutoff) ** 4)
    out = np.empty_like(x)
    for ch in range(2):
        out[:, ch] = np.fft.irfft(np.fft.rfft(x[:, ch]) * hp, n=n)
    return out


def mix_tracks(tracks: list[Track], wet_amount: float, rt60: float, damp: float,
               predelay: float, seed: int) -> np.ndarray:
    dry = np.zeros((LOOP, 2), dtype=np.float64)
    for tr in tracks:
        dry += render_track(tr)
    dry = highpass_circular(dry, 30.0)
    ir = make_ir(rt60, min(rt60 * 1.15, 3.4), predelay, damp, seed)
    wet = circular_wet(dry, ir)
    out = dry + wet_amount * wet
    return highpass_circular(out, 26.0)


# ---------------------------------------------------------------------------
# Mastering + Ogg Vorbis
# ---------------------------------------------------------------------------

def write_float_wav(path: Path, x: np.ndarray) -> None:
    x = np.ascontiguousarray(x, dtype=np.float32)
    frames = x.shape[0]
    channels = x.shape[1]
    data = x.tobytes()
    with open(path, "wb") as fh:
        fh.write(b"RIFF" + struct.pack("<I", 36 + len(data)) + b"WAVE")
        fh.write(b"fmt " + struct.pack("<IHHIIHH", 16, 3, channels, SR, SR * channels * 4, channels * 4, 32))
        fh.write(b"data" + struct.pack("<I", len(data)) + data)


def measure(x: np.ndarray) -> tuple[float, float]:
    with tempfile.TemporaryDirectory() as tmp:
        p = Path(tmp) / "m.wav"
        write_float_wav(p, x)
        res = subprocess.run([FFMPEG, "-hide_banner", "-nostats", "-i", str(p),
                              "-filter_complex", "ebur128=peak=true", "-f", "null", "-"],
                             capture_output=True, text=True, check=True)
        text = res.stderr
        lufs = re.findall(r"I:\s+(-?[\d.]+)\s+LUFS", text)[-1]
        peak = re.findall(r"Peak:\s+(-?[\d.]+)\s+dBFS", text)[-1]
        return float(lufs), float(peak)


def soft_limit(x: np.ndarray, ceiling_db: float) -> np.ndarray:
    c = 10.0 ** (ceiling_db / 20.0)
    knee = c * 0.80
    ax = np.abs(x)
    over = ax > knee
    y = x.copy()
    y[over] = np.sign(x[over]) * (knee + (c - knee) * np.tanh((ax[over] - knee) / (c - knee)))
    return y


def master(x: np.ndarray, target_lufs: float, ceiling_tp: float = -1.2,
           air_db: float = 0.0, presence_db: float = 0.0) -> tuple[np.ndarray, float, float]:
    """Circular spectral tone shaping (presence + air shelves) then a static
    loudness solve with a true-peak guarded soft limiter."""
    if air_db > 0.0 or presence_db > 0.0:
        freqs = np.fft.rfftfreq(len(x), 1.0 / SR)
        pres = np.clip((freqs - 1200.0) / 3300.0, 0.0, 1.0) ** 1.2
        air = np.clip((freqs - 4200.0) / 6500.0, 0.0, 1.0) ** 0.9
        gain_db = presence_db * pres + air_db * air
        shelf = 10.0 ** (gain_db / 20.0)
        for ch in range(2):
            x[:, ch] = np.fft.irfft(np.fft.rfft(x[:, ch]) * shelf, n=len(x))
    x = x - x.mean(axis=0, keepdims=True)
    peak = float(np.abs(x).max())
    x *= (10.0 ** (-4.0 / 20.0)) / max(peak, 1e-9)
    measured_i, measured_tp = measure(x)
    for _ in range(6):
        gain = target_lufs - measured_i
        x *= 10.0 ** (gain / 20.0)
        measured_i, measured_tp = measure(x)
        if measured_tp <= ceiling_tp:
            break
        x = soft_limit(x, ceiling_tp - 0.5)
        measured_i, measured_tp = measure(x)
    # Sample-boundary continuity metric for loop QA.
    seam = float(np.sqrt(np.mean((x[0] - x[-1]) ** 2)) / (np.sqrt(np.mean(x ** 2)) + 1e-12))
    return x, measured_i, measured_tp


def encode_ogg(x: np.ndarray, path: Path, quality: int = 5) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        wav = Path(tmp) / "master.wav"
        write_float_wav(wav, x)
        subprocess.run([FFMPEG, "-hide_banner", "-loglevel", "error", "-y", "-i", str(wav),
                        "-c:a", "libvorbis", "-q:a", str(quality), "-ar", str(SR), "-ac", "2", str(path)],
                       check=True)


def finish(name: str, x: np.ndarray, target: float, quality: int = 5,
           ceiling_tp: float = -1.2, air_db: float = 0.0, presence_db: float = 0.0) -> None:
    mastered, lufs, tp = master(x, target, ceiling_tp, air_db, presence_db)
    path = OUT / name
    encode_ogg(mastered, path, quality)
    seam = float(np.sqrt(np.mean((mastered[0] - mastered[-1]) ** 2)) /
                 (np.sqrt(np.mean(mastered ** 2)) + 1e-12))
    print(f"{name:26s} {len(mastered)/SR:7.3f}s  {lufs:6.1f} LUFS  TP {tp:5.1f} dBTP  "
          f"seam {seam:.2f}x  {path.stat().st_size//1024} KiB", flush=True)


# ---------------------------------------------------------------------------
# Accompaniment helpers
# ---------------------------------------------------------------------------

def add_pad(tr: Track, chords: list[str], voic: dict, first: int, last: int,
            vel: int = 50, dur: float = 3.95, idx=(0, 1, 2), octave: int = 0) -> None:
    for bar in range(first, last):
        chord = chords[bar]
        tones = voic[chord][1]
        for k in idx:
            tr.add(bar * 4.0, dur, tones[k] + octave, vel)


def add_arp8(tr: Track, chords: list[str], voic: dict, first: int, last: int,
             pattern=(0, 1, 2, 3, 2, 1, 2, 3), octave: int = 12, vel: int = 54,
             dur: float = 0.48, accent: int = 8) -> None:
    for bar in range(first, last):
        bass, tones = voic[chords[bar]]
        for i, k in enumerate(pattern):
            tr.add(bar * 4.0 + i * 0.5, dur, tones[k % 4] + octave,
                   vel + (accent if i % 4 == 0 else 0))


def add_bass_walk(tr: Track, chords: list[str], voic: dict, first: int, last: int,
                  vel: int = 80, pattern=(0, 7, 12, 7), dur: float = 0.9) -> None:
    for bar in range(first, last):
        bass = voic[chords[bar]][0]
        for beat_i, off in enumerate(pattern):
            tr.add(bar * 4.0 + beat_i, dur, bass + off, vel if beat_i in (0, 2) else vel - 8)


def add_drum_run(tr: Track, beat0: float, keys: tuple[int, ...], vels: tuple[int, ...],
                 step: float = 0.25) -> None:
    for i, key in enumerate(keys):
        tr.add(beat0 + i * step, 0.3, key, vels[min(i, len(vels) - 1)])


# ---------------------------------------------------------------------------
# 1) WOODWORKS — "Woodland Overture" (G major, storybook adventure)
# ---------------------------------------------------------------------------

def build_woodland() -> list[Track]:
    A = ["G", "D/F#", "Em7", "Cmaj7", "G/B", "Am7", "C/D", "D7"]
    B = ["Em", "Cmaj7", "G/B", "D", "Em", "Cmaj7", "Am7", "D7"]
    chords = A + B + A
    voic = {
        "G": (43, [55, 59, 62, 67]), "D/F#": (42, [54, 57, 62, 66]),
        "Em7": (40, [52, 55, 59, 62]), "Cmaj7": (36, [48, 52, 55, 59]),
        "G/B": (47, [50, 55, 59, 62]), "Am7": (45, [57, 60, 64, 67]),
        "C/D": (50, [55, 57, 60, 62]), "D7": (50, [54, 57, 60, 62]),
        "Em": (40, [52, 55, 59, 64]), "D": (50, [54, 57, 62, 66]),
    }
    piano = Track("piano_comp", 0, -11.0, pan=-0.12)
    add_arp8(piano, chords, voic, 0, 24, pattern=(0, 1, 2, 3, 3, 2, 1, 2), octave=12,
             vel=50, dur=0.46, accent=10)
    # left-hand roots anchor the broken chords
    for bar in range(24):
        bass = voic[chords[bar]][0]
        piano.add(bar * 4.0, 1.9, bass, 58)
        piano.add(bar * 4.0 + 2.0, 1.9, bass + 7, 50)

    guitar = Track("nylon", 24, -13.0, pan=0.30)
    add_arp8(guitar, chords, voic, 8, 24, pattern=(1, 2, 3, 2, 1, 2, 3, 2), octave=12,
             vel=48, dur=0.42, accent=6)

    strings = Track("strings", 48, -13.0, pan=0.05)
    add_pad(strings, chords, voic, 0, 8, vel=42)
    add_pad(strings, chords, voic, 8, 16, vel=56)
    add_pad(strings, chords, voic, 16, 24, vel=60)
    add_pad(strings, chords, voic, 8, 24, idx=(0, 1, 2, 3), vel=46, dur=3.9)

    horn = Track("horns", 60, -14.0, pan=-0.25)
    for bar in range(8, 16):
        bass = voic[chords[bar]][0]
        horn.add(bar * 4.0, 3.9, bass + 12, 46)
        horn.add(bar * 4.0, 3.9, voic[chords[bar]][1][1], 42)

    bass = Track("acoustic_bass", 32, -6.5)
    add_bass_walk(bass, chords, voic, 0, 8, vel=76)
    add_bass_walk(bass, chords, voic, 8, 24, vel=84, pattern=(0, 7, 12, 7))

    pizz = Track("pizzicato", 45, -11.0, pan=0.18)
    for bar in range(8, 24):
        tones = voic[chords[bar]][1]
        pizz.add(bar * 4.0 + 1.0, 0.32, tones[1], 64)
        pizz.add(bar * 4.0 + 2.5, 0.32, tones[2], 58)
        pizz.add(bar * 4.0 + 3.5, 0.28, tones[1], 52)

    flute = Track("flute", 73, -6.5, pan=0.15)
    flute_A = P(
        "D5:0:1 G5:1:1 B5:2:1.5 A5:3.5:.5 | A5:4:1 F#5:5:1 A5:6:1 D6:7:.5 A5:7.5:.5 |"
        "G5:8:1.5 E5:9.5:.5 G5:10:1 B5:11:1 | E5:12:1 G5:13:.5 C6:13.5:1.5 B5:15:.5 G5:15.5:.5 |"
        "D5:16:1.5 B4:17.5:.5 D5:18:1 G5:19:1 | A4:20:1 C5:21:1 E5:22:1.5 D5:23.5:.5 |"
        "D5:24:1 E5:25:1 G5:26:1 A5:27:.5 B5:27.5:.5 | A5:28:1 F#5:29:.5 D5:29.5:.5 E5:30:1", vel=94)
    flute_B = P(
        "B4:32:1 E5:33:1 G5:34:1.5 F#5:35.5:.5 | E5:36:1.5 G5:37.5:.5 B5:38:1 C6:39:1 |"
        "B5:40:1 G5:41:1 D5:42:1.5 E5:43.5:.5 | F#5:44:1 A5:45:1 D6:46:1.5 A5:47.5:.5 |"
        "G5:48:1 B5:49:.5 E6:49.5:1.5 D6:51:.5 B5:51.5:.5 | C6:52:1.5 B5:53.5:.5 G5:54:1 E5:55:1 |"
        "A5:56:1 C6:57:1 E6:58:1 C6:59:.5 A5:59.5:.5 | D6:60:1.5 A5:61.5:.5 F#5:62:1 A5:63:1", vel=96)
    flute_C = P(
        "D6:64:1 B5:65:.5 G5:65.5:.5 B5:66:1.5 A5:67.5:.5 | A5:68:1 F#5:69:1 A5:70:1 D6:71:1 |"
        "G5:72:1.5 E5:73.5:.5 G5:74:1 B5:75:.5 D6:75.5:.5 | E6:76:1.5 C6:77.5:.5 G5:78:1 E5:79:1 |"
        "D5:80:1 G5:81:1 B5:82:1.5 A5:83.5:.5 | C6:84:1 A5:85:1 E5:86:1 G5:87:1 |"
        "D5:88:1 G5:89:1 A5:90:1 F#5:91:1 | A5:92:1 F#5:93:.5 D5:93.5:.5 E5:94:1", vel=98)
    flute.phrase(flute_A, 0.0, 0.92)
    flute.phrase(flute_B, 0.0, 1.0)
    flute.phrase(flute_C, 0.0, 1.0)

    oboe = Track("oboe", 68, -9.5, pan=-0.22)
    oboe.phrase(P(
        "E5:32:2 D5:34:1 B4:35:1 | G4:36:3 C5:39:1 | D5:40:2 B4:42:1 G4:43:1 | A4:44:3 F#4:47:1 |"
        "G4:48:2 B4:50:1 E5:51:1 | E5:52:2 D5:54:1 C5:55:1 | C5:56:2 B4:58:1 A4:59:1 |"
        "A4:60:2 F#4:62:1 D5:63:1", vel=88))

    glock = Track("glockenspiel", 9, -12.0, pan=0.22)
    for bar in (2, 6, 10, 14, 18, 22):
        tones = voic[chords[bar]][1]
        for i, k in enumerate((1, 2, 3, 2)):
            glock.add(bar * 4.0 + i * 0.5, 0.9, tones[k] + 24, 58 - i * 3)

    for beat, dur, key, vel in flute_C:
        if dur >= 1.0 and key + 12 <= 96:
            glock.add(beat + 0.02, 0.8, key + 12, 52)
    harp = Track("harp", 46, -9.5, pan=-0.3)
    g_major = [n(x) for x in ("G3", "A3", "B3", "C4", "D4", "E4", "F#4", "G4", "A4", "B4",
                              "C5", "D5", "E5", "F#5", "G5", "A5", "B5", "C6", "D6")]
    for start in (30.0, 62.0):
        for i in range(10):
            harp.add(start + i * 0.2, 0.9, g_major[7 + i], 68 + i)
    for i in range(12):
        harp.add(93.0 + i * 0.24, 0.9, g_major[5 + i], 66 + i)
    for bar in (0, 8, 16):
        harp.add(bar * 4.0, 2.2, voic[chords[bar]][1][0] + 12, 62)
    violin = Track("violin", 40, -10.5, pan=0.30)
    violin.phrase(flute_C, 0.0, 0.88)
    return [piano, guitar, strings, horn, bass, pizz, flute, oboe, glock, harp, violin]


# ---------------------------------------------------------------------------
# 2) GLACIER — "Glacier Prism" (D major, crystalline wonder)
# ---------------------------------------------------------------------------

def build_glacier() -> list[Track]:
    A = ["D", "Bm7", "Gmaj7", "A", "D/F#", "Bm7", "Em7", "A7sus"]
    B = ["Bm", "G", "D", "A", "Bm", "G", "Em7", "A7"]
    chords = A + B + A
    voic = {
        "D": (38, [50, 54, 57, 62]), "Bm7": (35, [47, 54, 57, 62]),
        "Gmaj7": (43, [55, 59, 62, 66]), "A": (45, [52, 57, 61, 64]),
        "D/F#": (42, [50, 57, 62, 66]), "Em7": (40, [52, 55, 59, 62]),
        "A7sus": (45, [57, 62, 64, 67]), "Bm": (35, [47, 54, 59, 62]),
        "G": (43, [55, 59, 62, 67]), "A7": (45, [52, 57, 61, 67]),
    }
    piano = Track("piano", 0, -11.5, pan=-0.18)
    add_arp8(piano, chords, voic, 0, 24, pattern=(0, 1, 2, 3, 2, 1, 2, 3), octave=12,
             vel=46, dur=0.60, accent=8)
    for bar in range(24):
        bass = voic[chords[bar]][0]
        piano.add(bar * 4.0, 3.8, bass + 12, 54)

    vibes = Track("vibraphone", 11, -13.0, pan=0.28)
    for bar in range(0, 24, 2):
        tones = voic[chords[bar]][1]
        for i, k in enumerate((0, 1, 2, 3)):
            vibes.add(bar * 4.0 + i * 0.5, 2.4, tones[k] + 12, 50 - i * 2)

    strings = Track("strings", 49, -13.5, pan=0.04)
    add_pad(strings, chords, voic, 0, 8, vel=46)
    add_pad(strings, chords, voic, 8, 16, vel=54)
    add_pad(strings, chords, voic, 16, 24, vel=60)
    add_pad(strings, chords, voic, 8, 24, idx=(0, 1, 2, 3), vel=46, dur=3.9)

    choir = Track("choir_aahs", 52, -15.0, pan=-0.05)
    add_pad(choir, chords, voic, 8, 24, idx=(0, 1, 2), vel=48, dur=3.9, octave=12)

    fretless = Track("fretless", 35, -9.0, pan=-0.1)
    for bar in range(24):
        fretless.add(bar * 4.0, 3.6, voic[chords[bar]][0] + 12, 62)
    contrabass = Track("contrabass", 43, -8.5, pan=0.1)
    for bar in range(0, 24, 2):
        contrabass.add(bar * 4.0, 7.8, voic[chords[bar]][0], 58)

    celesta = Track("celesta", 8, -6.5, pan=0.16)
    cel_A = P(
        "F#5:0:1.5 A5:1.5:.5 D6:2:1.5 A5:3.5:.5 | B5:4:1 F#5:5:1 A5:6:1 B5:7:1 |"
        "G5:8:1.5 B5:9.5:.5 D6:10:1 B5:11:1 | A5:12:1 E5:13:1 A5:14:1.5 C#6:15.5:.5 |"
        "D6:16:1.5 A5:17.5:.5 F#5:18:1 A5:19:1 | B5:20:1 D6:21:1 F#6:22:1.5 E6:23.5:.5 |"
        "E6:24:1 B5:25:1 G5:26:1 B5:27:1 | D6:28:1 E6:29:1 G5:30:1.5 A5:31.5:.5", vel=90)
    cel_C = P(
        "F#5:64:.5 A5:64.5:.5 D6:65:1 A6:66:1 F#6:67:1 | D6:68:1 B5:69:.5 A5:69.5:.5 F#5:70:1 A5:71:1 |"
        "G5:72:1.5 B5:73.5:.5 D6:74:.5 F#6:74.5:.5 A6:75:1 | E6:76:1 C#6:77:.5 A5:77.5:.5 E5:78:1 A5:79:1 |"
        "D6:80:1.5 A5:81.5:.5 F#5:82:1 A5:83:1 | B5:84:1 D6:85:.5 F#6:85.5:.5 B6:86:1.5 A6:87.5:.5 |"
        "G6:88:1 E6:89:1 B5:90:1 G5:91:1 | D6:92:1 E6:93:1 A5:94:1", vel=96)
    celesta.phrase(cel_A, 0.0, 0.94)
    celesta.phrase(cel_C, 0.0, 1.0)
    celesta.phrase(P("F#6:42.5:.5 A6:43:.5 F#6:43.5:.5 | B6:50.5:.5 F#6:51:.5 A6:51.5:.5 |"
                     "E6:58.5:.5 B6:59:.5 E6:59.5:.5", vel=80))

    musicbox = Track("music_box", 10, -11.5, pan=-0.28)
    for beat, dur, key, vel in cel_A:
        if key + 12 <= 96:
            musicbox.add(beat + 0.02, 0.8, key + 12, int(round(vel * 0.78)))
    for beat, dur, key, vel in cel_C:
        if key + 12 <= 96:
            musicbox.add(beat + 0.02, 0.8, key + 12, int(round(vel * 0.82)))

    flute = Track("flute", 73, -8.0, pan=-0.14)
    flute.phrase(P(
        "B4:32:2 D5:34:1 F#5:35:1 | G5:36:2 F#5:38:1 D5:39:1 | F#5:40:2 A5:42:1 F#5:43:1 |"
        "E5:44:1.5 C#5:45.5:.5 E5:46:1 A5:47:1 | B5:48:2 A5:50:1 F#5:51:1 |"
        "G5:52:1.5 A5:53.5:.5 B5:54:1 D6:55:1 | E6:56:2 D6:58:1 B5:59:1 |"
        "C#6:60:2 A5:62:1 E5:63:1", vel=88))

    crystal = Track("crystal", 98, -11.5, pan=0.35)
    for bar in (2, 6, 10, 14, 18, 22):
        tones = voic[chords[bar]][1]
        for i, k in enumerate((1, 2, 3, 2)):
            crystal.add(bar * 4.0 + 1.5 + i * 0.5, 0.9, tones[k] + 24, 46 + i * 2)

    glock = Track("glockenspiel", 9, -10.5, pan=0.05)
    for bar in (0, 8, 16):
        tones = voic[chords[bar]][1]
        glock.add(bar * 4.0, 2.2, tones[2] + 12, 56)
        glock.add(bar * 4.0 + 1.0, 1.8, tones[3] + 12, 48)
    for beat, dur, key, vel in cel_A + cel_C:
        if dur >= 0.5 and key + 12 <= 98:
            glock.add(beat + 0.02, 0.75, key + 12, 46 if dur < 1.0 else 54)

    harp = Track("harp", 46, -9.5, pan=-0.3)
    d_major = [n(x) for x in ("D4", "E4", "F#4", "G4", "A4", "B4", "C#5", "D5", "E5", "F#5",
                              "G5", "A5", "B5", "C#6", "D6", "E6", "F#6", "G6", "A6")]
    for start in (30.2, 62.2):
        for i in range(10):
            harp.add(start + i * 0.18, 1.0, d_major[8 + i], 62 + i)
    for i in range(11):
        harp.add(92.8 + i * 0.23, 1.0, d_major[6 + i], 62 + i)
    violin = Track("violin", 40, -10.5, pan=0.26)
    violin.phrase(cel_C, 0.0, 0.86, transpose=-12)
    return [piano, vibes, strings, choir, fretless, contrabass, celesta, musicbox, flute, crystal, glock, harp, violin]


# ---------------------------------------------------------------------------
# 3) FORGE — "Forge Velocity" (C minor, heroic industrial drive)
# ---------------------------------------------------------------------------

def build_forge() -> list[Track]:
    A = ["Cm", "Ab", "Eb", "Bb", "Cm", "Ab", "Fm", "G"]
    B = ["Ab", "Eb", "Cm", "Bb", "Ab", "Eb", "Fm", "G"]
    chords = A + B + A
    voic = {
        "Cm": (36, [48, 55, 60, 63]), "Ab": (44, [56, 60, 63, 68]),
        "Eb": (39, [51, 55, 58, 63]), "Bb": (46, [58, 62, 65, 70]),
        "Fm": (41, [53, 56, 60, 65]), "G": (43, [50, 55, 59, 62]),
    }
    theme_A = P(
        "G4:0:.5 C5:.5:.5 Eb5:1:.5 G5:1.5:1 F5:2.5:.5 Eb5:3:1 |"
        "Ab4:4:.5 C5:4.5:.5 Eb5:5:.5 Ab5:5.5:1 G5:6.5:.5 Eb5:7:1 |"
        "G4:8:.5 Bb4:8.5:.5 Eb5:9:.5 G5:9.5:1 F5:10.5:.5 D5:11:1 |"
        "F4:12:.5 Bb4:12.5:.5 D5:13:.5 F5:13.5:1 Eb5:14.5:.5 D5:15:1 |"
        "C5:16:.5 Eb5:16.5:.5 G5:17:.5 C6:17.5:1.5 Bb5:19:.5 G5:19.5:.5 |"
        "Ab4:20:.5 C5:20.5:.5 Eb5:21:.5 Ab5:21.5:1 G5:22.5:.5 F5:23:1 |"
        "F4:24:.5 Ab4:24.5:.5 C5:25:.5 F5:25.5:1 Eb5:26.5:.5 D5:27:1 |"
        "G4:28:.5 B4:28.5:.5 D5:29:.5 G5:29.5:2 F5:31.5:.5", vel=100, off_vel=0.92)
    theme_B = P(
        "Ab4:32:1.5 C5:33.5:.5 Eb5:34:1 Ab5:35:1 | G5:36:1.5 Eb5:37.5:.5 Bb4:38:1 G4:39:1 |"
        "C5:40:1.5 Eb5:41.5:.5 G5:42:1 C6:43:1 | Bb5:44:1 F5:45:1 D5:46:1.5 F5:47.5:.5 |"
        "Ab4:48:1 C5:49:1 Eb5:50:1.5 Ab5:51.5:.5 | G5:52:1 Bb5:53:1 G5:54:1 Eb5:55:1 |"
        "F5:56:1.5 Ab5:57.5:.5 C6:58:1 Ab5:59:1 | D5:60:1 G5:61:1 B5:62:1.5 D6:63.5:.5",
        vel=98, off_vel=0.92)
    theme_C = P(
        "G4:64:.5 C5:64.5:.5 Eb5:65:.5 G5:65.5:1 F5:66.5:.5 Eb5:67:1 |"
        "Ab4:68:.5 C5:68.5:.5 Eb5:69:.5 Ab5:69.5:1 G5:70.5:.5 Eb5:71:1 |"
        "G4:72:.5 Bb4:72.5:.5 Eb5:73:.5 G5:73.5:1 F5:74.5:.5 D5:75:1 |"
        "F4:76:.5 Bb4:76.5:.5 D5:77:.5 F5:77.5:1 Eb5:78.5:.5 D5:79:1 |"
        "C5:80:.5 Eb5:80.5:.5 G5:81:.5 C6:81.5:1.5 Bb5:83:.5 G5:83.5:.5 |"
        "Ab4:84:.5 C5:84.5:.5 Eb5:85:.5 Ab5:85.5:1 G5:86.5:.5 F5:87:1 |"
        "F4:88:.5 Ab4:88.5:.5 C5:89:.5 F5:89.5:1 Eb5:90.5:.5 D5:91:1 |"
        "G4:92:.5 B4:92.5:.5 D5:93:.5 G5:93.5:1 F5:94.5:.5 D5:95:1", vel=104, off_vel=0.92)

    trumpet = Track("trumpet", 56, -6.0, pan=0.12)
    trumpet.phrase(theme_A, 0.0, 0.94)
    trumpet.phrase(theme_B, 0.0, 0.95)
    trumpet.phrase(theme_C, 0.0, 1.0)

    brass = Track("brass_section", 61, -9.5, pan=0.0)
    brass.phrase(theme_B, 0.0, 0.74)
    brass.phrase(theme_C, 0.0, 0.80)

    ostinato = Track("string_ostinato", 48, -9.5, pan=-0.18)
    for bar in range(24):
        root = voic[chords[bar]][0] + 12
        seq = (0, 7, 12, 0, 7, 12, 7, 0)
        accents = (84, 62, 68, 62, 78, 62, 68, 70)
        for i, off in enumerate(seq):
            ostinato.add(bar * 4.0 + i * 0.5, 0.30, root + off, accents[i])

    low = Track("contrabass", 43, -8.5, pan=0.15)
    for bar in range(24):
        root = voic[chords[bar]][0]
        for i in range(8):
            low.add(bar * 4.0 + i * 0.5, 0.34, root + (7 if i in (3, 7) else 0), 80 if i % 2 == 0 else 66)

    e_bass = Track("electric_bass", 34, -9.0, pan=0.0)
    for bar in range(24):
        root = voic[chords[bar]][0]
        seq = (0, 0, 12, 0, 0, 7, 12, 7)
        for i, off in enumerate(seq):
            e_bass.add(bar * 4.0 + i * 0.5, 0.38, root + off, 92 if i in (0, 4) else 80)

    horns = Track("horns", 60, -11.5, pan=-0.3)
    for bar in range(24):
        tones = voic[chords[bar]][1]
        vel = 58 if bar < 8 else (64 if bar < 16 else 70)
        horns.add(bar * 4.0, 3.9, tones[0] + 12, vel)
        horns.add(bar * 4.0, 3.9, tones[1] + 12, vel - 2)
        horns.add(bar * 4.0, 3.9, tones[2] + 12, vel - 2)

    choir = Track("choir_aahs", 52, -13.0, pan=0.05)
    add_pad(choir, chords, voic, 8, 24, idx=(0, 1, 2), vel=50, dur=3.9, octave=12)

    trombones = Track("low_brass_stabs", 57, -11.0, pan=0.25)
    for bar in range(16, 24):
        tones = voic[chords[bar]][1]
        for beat in (1.5, 3.5):
            for k in (0, 1, 2):
                trombones.add(bar * 4.0 + beat, 0.30, tones[k] + 12, 78)

    timpani = Track("timpani", 47, -8.0, pan=-0.08)
    for bar in range(24):
        bass = voic[chords[bar]][0]
        key = bass + 12 if bass + 12 <= 50 else bass
        if bar % 8 == 0:
            timpani.add(bar * 4.0, 1.4, key, 100)
        elif bar % 2 == 0:
            timpani.add(bar * 4.0, 1.0, key, 84)
    for bar in (7, 15):
        key = voic[chords[bar]][0] + 12
        add_drum_run(timpani, bar * 4.0 + 3.0, (key, key, key, key), (62, 74, 86, 98), 0.25)
    # final cadence roll into the loop cadence
    add_drum_run(timpani, 92.0 + 2.0, (55, 55, 55, 55, 55, 55, 55, 55), (60, 68, 76, 84, 90, 96, 102, 108), 0.25)
    sparks = Track("glock_sparks", 9, -15.0, pan=0.3)
    for bar in range(8, 24):
        tones = voic[chords[bar]][1]
        seq = (1, 2, 3, 2) if bar < 16 else (1, 2, 3, 2, 3, 2)
        for i, k in enumerate(seq):
            beat = bar * 4.0 + i * (0.5 if bar < 16 else 0.75)
            key = tones[k] + 24
            if key <= 100:
                sparks.add(beat, 0.6, key, 52 if bar < 16 else 60)
    return [trumpet, brass, ostinato, low, e_bass, horns, choir, trombones, timpani, sparks]


# ---------------------------------------------------------------------------
# 4) MENU — "Marble Workshop" (C major, warm invitation)
# ---------------------------------------------------------------------------

def build_menu() -> list[Track]:
    A = ["C", "Am7", "Fmaj7", "G", "C/E", "Fmaj7", "Dm7", "G"]
    B = ["Am", "F", "C/E", "G", "Am", "F", "Dm7", "G7"]
    C = ["C", "Am7", "Fmaj7", "G", "C/E", "Fmaj7", "Dm7", "G"]
    chords = A + B + C
    voic = {
        "C": (36, [48, 52, 55, 60]), "Am7": (45, [57, 60, 64, 67]),
        "Fmaj7": (41, [53, 57, 60, 64]), "G": (43, [50, 55, 59, 62]),
        "C/E": (40, [52, 55, 60, 64]), "Dm7": (38, [50, 53, 57, 60]),
        "Am": (45, [57, 60, 64, 69]), "F": (41, [53, 57, 60, 65]),
        "G7": (43, [50, 53, 55, 59]),
    }
    piano = Track("piano", 0, -7.5, pan=-0.1)
    melody_A = P(
        "E5:0:1 G5:1:1 C6:2:1.5 B5:3.5:.5 | A5:4:1 E5:5:1 G5:6:1 A5:7:1 |"
        "F5:8:1.5 A5:9.5:.5 C6:10:1 A5:11:1 | G5:12:1 D5:13:1 G5:14:1.5 A5:15.5:.5 |"
        "G5:16:1.5 E5:17.5:.5 C5:18:1 E5:19:1 | F5:20:1 A5:21:1 C6:22:1.5 D6:23.5:.5 |"
        "D6:24:1 A5:25:1 F5:26:1 A5:27:1 | G5:28:1 B5:29:1 D6:30:2", vel=86, off_vel=0.88)
    melody_C = P(
        "E6:64:.5 D6:64.5:.5 C6:65:1 G5:66:1 E5:67:1 | A5:68:1 C6:69:1 E6:70:1.5 D6:71.5:.5 |"
        "C6:72:1 A5:73:1 F5:74:1 A5:75:1 | G5:76:1 B5:77:1 D6:78:1.5 B5:79.5:.5 |"
        "C6:80:1.5 G5:81.5:.5 E5:82:1 G5:83:1 | A5:84:1 C6:85:1 F6:86:1.5 E6:87.5:.5 |"
        "D6:88:1 C6:89:1 A5:90:1 F5:91:1 | G5:92:1 B5:93:1 D6:94:1", vel=92, off_vel=0.9)
    piano.phrase(melody_A, 0.0, 0.94)
    piano.phrase(melody_C, 0.0, 1.0)

    comp = Track("piano_comp", 0, -12.0, pan=-0.22)
    add_arp8(comp, chords, voic, 0, 24, pattern=(0, 1, 2, 3, 3, 2, 1, 2), octave=12,
             vel=46, dur=0.48, accent=8)
    for bar in range(24):
        bass = voic[chords[bar]][0]
        comp.add(bar * 4.0, 1.9, bass, 54)
        comp.add(bar * 4.0 + 2.0, 1.9, bass + 7, 46)

    strings = Track("strings", 48, -13.5, pan=0.06)
    add_pad(strings, chords, voic, 0, 8, vel=42)
    add_pad(strings, chords, voic, 8, 16, vel=52)
    add_pad(strings, chords, voic, 16, 24, vel=56)
    add_pad(strings, chords, voic, 8, 24, idx=(0, 1, 2, 3), vel=44, dur=3.9)

    horn = Track("horns", 60, -14.5, pan=-0.3)
    for bar in range(8, 16):
        tones = voic[chords[bar]][1]
        horn.add(bar * 4.0, 3.9, tones[0] + 12, 46)
        horn.add(bar * 4.0, 3.9, tones[1], 44)
        horn.add(bar * 4.0, 3.9, tones[2], 44)

    bass = Track("acoustic_bass", 32, -9.5)
    for bar in range(24):
        root = voic[chords[bar]][0]
        bass.add(bar * 4.0, 1.8, root, 70)
        bass.add(bar * 4.0 + 2.0, 1.7, root + 7, 60)

    flute = Track("flute", 73, -9.0, pan=0.22)
    flute.phrase(P(
        "E5:32:2 C5:34:1 A4:35:1 | A4:36:2 C5:38:1 F5:39:1 | E5:40:2 G5:42:1 E5:43:1 |"
        "D5:44:1.5 B4:45.5:.5 D5:46:1 G5:47:1 | A5:48:2 G5:50:1 E5:51:1 |"
        "F5:52:1.5 G5:53.5:.5 A5:54:1 C6:55:1 | D6:56:2 C6:58:1 A5:59:1 |"
        "B5:60:2 G5:62:1 D5:63:1", vel=84))

    celesta = Track("celesta", 8, -11.5, pan=0.28)
    celesta.phrase(melody_C, 0.0, 0.72, transpose=12)
    celesta.phrase(P("D6:14:1 G6:15:.5 | C6:22:1.5 D6:23.5:.5 | B5:46:1 D6:47:1 |"
                     "C6:70:1.5 E6:71.5:.5 | G6:78:1 B6:79:1", vel=72))

    harp = Track("harp", 46, -11.0, pan=-0.26)
    add_arp8(harp, chords, voic, 16, 24, pattern=(0, 1, 2, 3, 2, 1, 2, 3), octave=12,
             vel=48, dur=0.5, accent=6)
    c_major = [n(x) for x in ("C4", "D4", "E4", "F4", "G4", "A4", "B4", "C5", "D5", "E5",
                              "F5", "G5", "A5", "B5", "C6", "D6", "E6")]
    for start in (30.0, 62.0):
        for i in range(10):
            harp.add(start + i * 0.2, 0.9, c_major[6 + i], 60 + i)
    for i in range(10):
        harp.add(93.0 + i * 0.26, 0.9, c_major[5 + i], 58 + i)

    glock = Track("glockenspiel", 9, -12.0, pan=0.32)
    for bar in (0, 8, 16):
        tones = voic[chords[bar]][1]
        glock.add(bar * 4.0, 2.0, tones[2] + 12, 54)
        glock.add(bar * 4.0 + 2.0, 1.6, tones[3] + 12, 46)
    violin = Track("violin", 40, -13.5, pan=0.20)
    violin.phrase(melody_C, 0.0, 0.72)
    return [piano, comp, strings, horn, bass, flute, celesta, harp, glock, violin]


# ---------------------------------------------------------------------------
# 5) ADAPTIVE PERCUSSION STEM (24 bars, Standard kit)
# ---------------------------------------------------------------------------

def _noise_band(n_samples: int, low: float, high: float, seed: int) -> np.ndarray:
    rng = np.random.default_rng(seed)
    noise = rng.standard_normal(n_samples)
    spec = np.fft.rfft(noise)
    f = np.fft.rfftfreq(n_samples, 1.0 / SR)
    resp = 1.0 / np.sqrt((1.0 + (low / np.maximum(f, 1.0)) ** 8) * (1.0 + (f / high) ** 8))
    out = np.fft.irfft(spec * resp, n=n_samples)
    return out / max(1e-9, float(np.std(out)))


def _place_circular(buf: np.ndarray, sample: int, sig: np.ndarray, gain: float, pan: float) -> None:
    n = len(buf)
    gl = np.sqrt(0.5 * (1.0 - pan)) * 1.41421356
    gr = np.sqrt(0.5 * (1.0 + pan)) * 1.41421356
    i = 0
    while i < len(sig):
        seg = min(len(sig) - i, n - (sample + i) % n)
        base = (sample + i) % n
        buf[base:base + seg, 0] += sig[i:i + seg] * gain * gl
        buf[base:base + seg, 1] += sig[i:i + seg] * gain * gr
        i += seg


def _noise_hat(open_: bool, seed: int) -> np.ndarray:
    dur = 0.24 if open_ else 0.075
    n_s = int(SR * dur)
    t = np.arange(n_s) / SR
    body = _noise_band(n_s, 6200.0, 13500.0, seed)
    env = np.minimum(1.0, t / 0.0015) * np.exp(-t * (14.0 if open_ else 62.0))
    return body * env


def _noise_shaker(seed: int) -> np.ndarray:
    n_s = int(SR * 0.085)
    t = np.arange(n_s) / SR
    body = _noise_band(n_s, 4300.0, 10800.0, seed)
    env = np.minimum(1.0, t / 0.009) * np.exp(-np.maximum(0.0, t - 0.009) * 46.0)
    return body * env


def _noise_clap(seed: int) -> np.ndarray:
    n_s = int(SR * 0.22)
    t = np.arange(n_s) / SR
    body = _noise_band(n_s, 900.0, 3800.0, seed)
    env = np.zeros(n_s)
    for delay in (0.0, 0.012, 0.026):
        d = int(delay * SR)
        env[d:] += np.minimum(1.0, t[:n_s - d] / 0.0006) * np.exp(-t[:n_s - d] * (38.0 if delay > 0 else 60.0)) * (0.7 if delay > 0 else 1.0)
    return body * env


def _noise_rim(seed: int) -> np.ndarray:
    n_s = int(SR * 0.035)
    t = np.arange(n_s) / SR
    body = _noise_band(n_s, 1500.0, 4200.0, seed)
    return body * np.exp(-t * 140.0) * np.minimum(1.0, t / 0.0005)


def build_percussion():
    """Hybrid kit: GeneralUser Power/Electronic drums for kick, snare, toms,
    crash, ride and open hats; procedural noise layers keep the 16th hats,
    shaker, clap and rim crisp on phone speakers.
    Returns (tracks, numpy_top_buffer)."""
    low = Track("kit_low", 24, -3.0, drums=True)
    metal = Track("kit_electronic", 24, -9.5, pan=-0.12, drums=True)
    KICK, SNARE, HAT, OPEN, CRASH, RIDE, TAMB = 36, 38, 42, 46, 49, 51, 54
    TOM_HI, TOM_MID, TOM_LO, TOM_FLOOR = 50, 47, 45, 41
    rng = np.random.default_rng(77001)
    top = np.zeros((LOOP, 2), dtype=np.float64)
    shaker_bank = [_noise_shaker(77010 + i) for i in range(4)]
    hat_closed = _noise_hat(False, 77100)
    hat_open = _noise_hat(True, 77101)
    clap_bank = [_noise_clap(77200 + i) for i in range(3)]
    rim_bank = [_noise_rim(77300 + i) for i in range(2)]

    def noise_at(beat: float, sig: np.ndarray, gain: float, pan: float) -> None:
        _place_circular(top, int(round(beat * BEAT)), sig, gain, pan)

    def add_run(tr: Track, beat0: float, keys, vels, step: float = 0.25) -> None:
        for i, key in enumerate(keys):
            tr.add(beat0 + i * step, 0.25, key, vels[min(i, len(vels) - 1)])

    for b in range(24):
        base = b * 4.0
        section = b // 8
        fill = b in (3, 7, 11, 15, 19, 23)
        # ----- SF2 low kit
        if section == 0:
            kicks = [(0.0, 108), (2.0, 100), (2.75, 84)]
        elif section == 1:
            kicks = [(0.0, 106), (1.5, 86), (2.0, 100)]
        else:
            kicks = [(0.0, 110), (1.5, 88), (2.0, 102)] if not fill else [(0.0, 110), (1.5, 90), (2.0, 102)]
        for beat, vel in kicks:
            low.add(base + beat, 0.25, KICK, vel)
        low.add(base + 1.0, 0.25, SNARE, 108 if section == 2 else 102)
        low.add(base + 1.75, 0.25, SNARE, 44 if section == 2 else 36)
        low.add(base + 3.0, 0.25, SNARE, 110 if section != 2 else 114)
        if fill:
            if b == 23:
                add_run(low, base + 3.0, (TOM_HI, TOM_MID, TOM_LO, TOM_FLOOR, SNARE, SNARE),
                        (86, 92, 98, 104, 100, 112), 0.16)
                low.add(base + 3.9, 0.2, KICK, 102)
            elif section == 2:
                add_run(low, base + 3.25, (TOM_HI, TOM_MID, TOM_HI, TOM_LO, TOM_FLOOR),
                        (80, 86, 90, 96, 104), 0.19)
            else:
                add_run(low, base + 3.25, (TOM_HI, TOM_MID, TOM_LO), (84, 92, 100), 0.25)
        # ----- SF2 cymbals / open hats
        if b in (0, 8, 16):
            metal.add(base, 0.5, CRASH, 96)
        if section == 1:
            for i in range(8):
                if fill and i >= 6:
                    continue
                metal.add(base + i * 0.5, 0.3, RIDE, 80 if i % 2 == 0 else 62)
        else:
            metal.add(base + 3.5, 0.4, OPEN, 72)
        # ----- procedural top: 16th hats, shaker, clap, rim
        for i in range(16):
            if fill and i >= 13:
                continue
            acc = (0.95 if i % 4 == 0 else (0.50 if i % 2 == 0 else 0.68))
            noise_at(base + i * 0.25, shaker_bank[i % 4], 0.30 * acc, 0.30 if i % 2 == 0 else 0.62)
            if i % 2 == 0:
                noise_at(base + i * 0.25, hat_closed, 0.40 * (1.0 if i % 4 == 0 else 0.72), 0.58)
            if i == 10 and b % 2 == 1:
                noise_at(base + 2.5, hat_open, 0.24, 0.58)
        if b % 2 == 0:
            noise_at(base + 1.0, clap_bank[(b // 2) % 3], 0.44, 0.55)
        for beat, gain, pan in ((1.0, 0.30, 0.42), (3.0, 0.34, 0.60), (1.5, 0.22, 0.36), (3.5, 0.24, 0.64)):
            noise_at(base + beat, rim_bank[int(beat * 2) % 2], gain, pan)
    top_peak = float(np.abs(top).max()) or 1.0
    top *= (10.0 ** (-7.0 / 20.0)) / top_peak
    return [low, metal], top


# ---------------------------------------------------------------------------
# Driver
# ---------------------------------------------------------------------------

# name, builder, LUFS target, vorbis q, true-peak ceiling, hall rt60, damping,
# reverb wet, hall predelay (ms), high air shelf (dB), presence shelf (dB)
PIECES = {
    "woodland": ("woodland_overture.ogg", build_woodland, -16.0, 5, -1.0, 2.2, 0.16, 0.24, 4.0, 5.0, 6.5),
    "glacier": ("glacier_prism.ogg", build_glacier, -16.0, 5, -1.0, 2.8, 0.14, 0.32, 12.0, 6.0, 7.0),
    "forge": ("forge_velocity.ogg", build_forge, -15.5, 5, -1.0, 2.1, 0.5, 0.24, 4.0, 4.0, 5.0),
    "menu": ("marble_workshop.ogg", build_menu, -16.0, 6, -1.0, 2.4, 0.16, 0.26, 6.0, 5.0, 6.5),
    "perc": ("pace_percussion.ogg", build_percussion, -18.0, 5, -1.5, 0.9, 0.3, 0.07, 14.0, 2.0, 2.5),
}


def main() -> None:
    wanted = sys.argv[1:] or list(PIECES.keys())
    if not Path(SF2).exists():
        raise SystemExit(f"Missing SF2: {SF2} (GeneralUser GS; see docs/ASSET-SOURCES.md)")
    OUT.mkdir(parents=True, exist_ok=True)
    for key in wanted:
        if key not in PIECES:
            raise SystemExit(f"Unknown piece: {key}")
        name, builder, target, quality, tp, rt60, damp, wet, predelay, air_db, presence_db = PIECES[key]
        print(f"--- {key}: {name}", flush=True)
        built = builder()
        extra = None
        if isinstance(built, tuple):
            tracks, extra = built
        else:
            tracks = built
        mix = mix_tracks(tracks, wet, rt60, damp, predelay,
                         seed=sum(ord(c) * (i + 1) for i, c in enumerate(key)))
        if extra is not None:
            mix = mix + extra
        finish(name, mix, target, quality, tp, air_db=air_db, presence_db=presence_db)


if __name__ == "__main__":
    main()
