# Synthesizes the ark's bay doors as placeholders (owner, 2026-12-09: "need a sound for when the bottom of the ark
# opens to let the shuttle out"): audio/sfx/bayOpen.ogg, a latch letting go, a hiss of air and the doors' motor
# running them out, ending on a soft stop; audio/sfx/bayShut.ogg, the motor running them back and a firm seal.
# Heard from the pier, the ark up in the sky: muffled, with a short echo off the water.
# python3 -I tools/port/bay_sound.py  (needs numpy and oggenc)
import os
import subprocess
import wave

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..", "..")
RATE = 44100
rng = np.random.default_rng(7)


def lowpass(x, cut):
    f = np.fft.rfftfreq(len(x), 1 / RATE)
    return np.fft.irfft(np.fft.rfft(x) / (1 + (f / cut) ** 4), len(x))


def bandpass(x, lo, hi):
    return lowpass(x, hi) - lowpass(x, lo)


def env(n, a, d):
    # Rise over a, fall over d (seconds), in n samples.
    t = np.arange(n) / RATE
    return np.minimum(1, t / max(a, 1e-4)) * np.exp(-np.maximum(0, t - a) / max(d, 1e-4))


def thunk(n, at, f, amp, decay):
    # A heavy latch or stop: a low pitch dropping, with a knock of noise on top.
    out = np.zeros(n)
    m = int(0.5 * RATE)
    t = np.arange(m) / RATE
    tone = np.sin(2 * np.pi * np.cumsum(f * (1 + 0.6 * np.exp(-t / 0.02))) / RATE) * np.exp(-t / decay)
    knock = bandpass(rng.standard_normal(m), 300, 2500) * np.exp(-t / 0.012) * 0.6
    i = int(at * RATE)
    seg = (tone + knock) * amp
    out[i:i + m] += seg[: max(0, min(m, n - i))]
    return out


def motor(n, start, length, f0, f1, amp):
    # The doors' motor: a geared whir sliding in pitch, its grind a little rough.
    out = np.zeros(n)
    m = int(length * RATE)
    k = np.arange(m) / m
    f = f0 + (f1 - f0) * np.sin(k * np.pi / 2)
    ph = 2 * np.pi * np.cumsum(f) / RATE
    whir = np.sin(ph) + 0.5 * np.sin(2 * ph) + 0.3 * np.sin(3 * ph + 0.4) + 0.15 * np.sign(np.sin(6 * ph))
    grind = 1 + 0.25 * np.sin(2 * np.pi * 23 * k * length)
    shape = np.sin(np.pi * np.minimum(1, k / 0.15) / 2) * np.sin(np.pi * np.minimum(1, (1 - k) / 0.2) / 2)
    i = int(start * RATE)
    out[i:i + m] += whir * grind * shape * amp
    return out


def hiss(n, start, length, amp):
    out = np.zeros(n)
    m = int(length * RATE)
    i = int(start * RATE)
    out[i:i + m] += bandpass(rng.standard_normal(m), 900, 6000) * env(m, 0.03, length / 3) * amp
    return out


def far(x):
    # Far up: muffled, and an echo off the lake.
    x = lowpass(x, 2600)
    echo = np.zeros_like(x)
    d = int(0.13 * RATE)
    echo[d:] = x[:-d] * 0.28
    d2 = int(0.29 * RATE)
    echo[d2:] += x[:-d2] * 0.12
    return x + lowpass(echo, 1400)


def write(x, name):
    x = x / max(1e-9, np.abs(x).max()) * 0.85
    fade = int(0.05 * RATE)
    x[-fade:] *= np.linspace(1, 0, fade)
    path = os.path.join(ROOT, "audio", "sfx", name + ".ogg")
    wav = path + ".wav"
    with wave.open(wav, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes((np.clip(x, -1, 1) * 32767).astype(np.int16).tobytes())
    subprocess.run(["oggenc", "-Q", "-q", "4", "-o", path, wav], check=True)
    os.remove(wav)


n = int(1.5 * RATE)
opening = (
    thunk(n, 0.0, 70, 0.9, 0.12)  # the latch
    + hiss(n, 0.04, 0.55, 0.35)  # air as the seal breaks
    + motor(n, 0.08, 0.75, 95, 150, 0.16)
    + thunk(n, 0.84, 95, 0.35, 0.07)  # the doors at their stops
)
write(far(opening), "bayOpen")
n = int(1.3 * RATE)
shutting = motor(n, 0.0, 0.55, 150, 100, 0.16) + hiss(n, 0.5, 0.25, 0.18) + thunk(n, 0.55, 60, 1.0, 0.16)
write(far(shutting), "bayShut")
print("done")
