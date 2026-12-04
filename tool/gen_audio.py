"""Procedurally synthesise every sound effect and ambient loop used by the game.

Reproducible and licence-free: `python tool/gen_audio.py` rewrites assets/audio/*.wav.
"""
import wave
from pathlib import Path
import numpy as np

OUT = Path(__file__).resolve().parents[1] / "assets" / "audio"
OUT.mkdir(parents=True, exist_ok=True)
rng = np.random.default_rng(2112)


def t(dur, sr):
    return np.arange(int(dur * sr)) / sr


def env(n, a=0.005, r=0.2, sr=44100):
    e = np.ones(n)
    na, nr = max(1, int(a * sr)), max(1, int(r * sr))
    e[:na] = np.linspace(0, 1, na)
    e[-nr:] *= np.linspace(1, 0, nr) ** 2
    return e


def lowpass(x, cutoff, sr):
    # one-pole low-pass, good enough for soft UI textures
    a = np.exp(-2 * np.pi * cutoff / sr)
    y = np.empty_like(x)
    acc = 0.0
    for i, v in enumerate(x):
        acc = (1 - a) * v + a * acc
        y[i] = acc
    return y


def write(name, x, sr=44100, peak=0.7):
    x = np.asarray(x, dtype=np.float64)
    m = np.max(np.abs(x)) or 1.0
    x = (x / m * peak * 32767).astype(np.int16)
    with wave.open(str(OUT / f"{name}.wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(sr); w.writeframes(x.tobytes())
    print(name, f"{len(x) / sr:.2f}s")


def sweep(f0, f1, dur, sr=44100):
    tt = t(dur, sr)
    f = np.geomspace(f0, f1, len(tt))
    return np.sin(2 * np.pi * np.cumsum(f) / sr)


def bell(freq, dur, sr=44100):
    tt = t(dur, sr)
    return (np.sin(2 * np.pi * freq * tt) + 0.35 * np.sin(2 * np.pi * freq * 2.76 * tt)) * np.exp(-tt * 5)


SR = 44100
write("ui_tap", sweep(1500, 1100, 0.05) * env(int(0.05 * SR), r=0.04), peak=0.35)
c = np.concatenate([sweep(620, 640, 0.07) * env(int(0.07 * SR), r=0.05), sweep(930, 960, 0.11) * env(int(0.11 * SR), r=0.09)])
write("ui_confirm", c, peak=0.4)
write("ui_back", sweep(760, 430, 0.12) * env(int(0.12 * SR), r=0.1), peak=0.35)

pulse = lambda: np.sign(np.sin(2 * np.pi * 440 * t(0.13, SR))) * env(int(0.13 * SR), r=0.05)
gap = np.zeros(int(0.07 * SR))
write("alert", lowpass(np.concatenate([pulse(), gap, pulse()]), 2200, SR), peak=0.4)

d = 1.8; n = int(d * SR); tt = t(d, SR)
noise = lowpass(rng.standard_normal(n), 900, SR)
rise = np.sin(np.pi * tt / d) ** 2
jump = noise * rise * 0.8 + sweep(60, 240, d) * rise * 0.6 + sweep(400, 2400, d) * (tt / d) ** 3 * 0.15
write("jump", jump * env(n, a=0.05, r=0.3), peak=0.6)

d = 0.9; n = int(d * SR); tt = t(d, SR)
arrive = np.sin(2 * np.pi * 70 * tt) * np.exp(-tt * 6) + 0.3 * bell(1320, d) + 0.2 * bell(1760, d)
write("arrive", arrive * env(n, r=0.3), peak=0.5)

d = 1.6; parts = []
for i, f in enumerate([523.25, 659.25, 783.99, 1046.5]):
    s = np.zeros(int(d * SR)); b = bell(f, d - i * 0.09); off = int(i * 0.09 * SR)
    s[off:off + len(b)] += b[: len(s) - off]; parts.append(s)
write("discovery", sum(parts), peak=0.45)

d = 2.0; n = int(d * SR); tt = t(d, SR)
chord = sum(np.sin(2 * np.pi * f * tt) for f in (110, 130.81, 164.81, 220))
swell = np.minimum(tt / 0.6, 1) * np.exp(-np.maximum(tt - 0.6, 0) * 1.6)
write("decision", lowpass(chord * swell, 1400, SR), peak=0.4)

d = 0.7; tt = t(d, SR)
write("success", bell(880, d) + bell(1318.5, d) * 0.7, peak=0.4)
write("failure", lowpass(sweep(300, 140, 0.6) * env(int(0.6 * SR), r=0.4), 900, SR), peak=0.45)
write("upgrade", np.concatenate([bell(660, 0.15), bell(880, 0.15), bell(1320, 0.6)]), peak=0.4)

# Ambient bridge loop: every periodic component completes whole cycles so the loop is seamless.
SRA = 22050; d = 24.0; n = int(d * SRA); tt = np.arange(n) / SRA
drone = sum(a * np.sin(2 * np.pi * f * tt) for f, a in ((55, 1.0), (82.5, 0.5), (110, 0.25), (165, 0.08)))
lfo = 0.75 + 0.25 * np.sin(2 * np.pi * tt / 8.0)          # 3 cycles per loop
hum = drone * lfo
air = rng.standard_normal(n)
air = np.convolve(air, np.ones(60) / 60, mode="same")
air *= 0.6 + 0.4 * np.sin(2 * np.pi * tt / 12.0 + 1.0)  # 2 cycles per loop
beeps = np.zeros(n)
for start, f in ((3.1, 1760), (3.25, 2093), (11.4, 1568), (17.8, 1975), (18.0, 1760)):
    b = np.sin(2 * np.pi * f * np.arange(int(0.06 * SRA)) / SRA) * np.hanning(int(0.06 * SRA))
    i = int(start * SRA); beeps[i:i + len(b)] += b * 0.06
amb = hum * 0.5 + air * 2.2 + beeps
fade = int(0.5 * SRA)                                       # crossfade tail into head
amb[:fade] = amb[:fade] * np.linspace(0, 1, fade) + amb[-fade:] * np.linspace(1, 0, fade)
amb = amb[:-fade]
write("ambient_bridge", amb, sr=SRA, peak=0.5)
