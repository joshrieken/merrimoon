# Synthesizes the time-lapse sound as a placeholder (owner, 2026-12-08: "instead of speeding up the music make a
# sound like a tape rewinding or fast forwarding"): a seamless loop in audio/sfx/tapeWind.ogg of a cassette on fast
# forward: the hiss of the tape, the motor's whine, and the music on it squeaking past as quick gliding chirps.
# python3 -I tools/port/tape_sound.py  (needs numpy and oggenc)
import os
import subprocess
import wave

import numpy as np

# (The helpers as weather_sounds.py's: that script writes its sounds when it's imported.)
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..", "..")
RATE = 44100


def fast_lowpass(x, cut):
    # The same filter done in the frequency domain (fine for long noise).
    f = np.fft.rfftfreq(len(x), 1 / RATE)
    h = 1 / (1 + (f / cut) ** 4)
    return np.fft.irfft(np.fft.rfft(x) * h, len(x))


def highpass(x, cut):
    return x - fast_lowpass(x, cut)


def loop(x, fade=3.0):
    # Seamless: the end crossfaded over the start (equal power).
    f = int(fade * RATE)
    body, tail = x[:-f].copy(), x[-f:]
    k = np.linspace(0, np.pi / 2, f)
    if body.ndim == 2:
        k = k[:, None]
    body[:f] = body[:f] * np.sin(k) + tail * np.cos(k)
    return body


def write(x, path):
    x = x / max(1e-9, np.abs(x).max()) * 0.85
    wav = path + ".wav"
    raw = (np.clip(x, -1, 1) * 32767).astype(np.int16)
    ch = 2 if raw.ndim == 2 else 1
    with wave.open(wav, "wb") as w:
        w.setnchannels(ch)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(raw.tobytes())
    subprocess.run(["oggenc", "-Q", "-q", "4", "-o", path, wav], check=True)
    os.remove(wav)



rng = np.random.default_rng(11)
SECS = 4.0
n = int((SECS + 1.0) * RATE)
t = np.arange(n) / RATE

# The tape's hiss: bright noise, gently wavering.
hiss = highpass(rng.standard_normal(n), 2500) * 0.18 * (1 + 0.15 * np.sin(2 * np.pi * 0.7 * t))
# The motor: a low buzz and a high whine that wobbles a little.
buzz = 0.05 * np.sign(np.sin(2 * np.pi * 118 * t))
buzz = fast_lowpass(buzz, 900)
whine = 0.05 * np.sin(2 * np.pi * (2900 + 60 * np.sin(2 * np.pi * 3.1 * t)) * t)
# The music racing past: short notes, each sliding fast up or down, a dozen or so a second, faint harmonics.
chirps = np.zeros(n)
at = 0
while at < n:
    dur = rng.uniform(0.04, 0.11)
    m = int(dur * RATE)
    if at + m >= n:
        break
    f0 = rng.uniform(700, 2200)
    f1 = f0 * rng.choice([0.6, 0.75, 1.33, 1.6])
    k = np.arange(m) / m
    f = f0 + (f1 - f0) * k
    phase = 2 * np.pi * np.cumsum(f) / RATE
    env = np.sin(np.pi * k) ** 0.6
    note = (np.sin(phase) + 0.35 * np.sin(2 * phase) + 0.15 * np.sin(3 * phase)) * env
    chirps[at:at + m] += note * rng.uniform(0.12, 0.3)
    at += m + int(rng.uniform(0.0, 0.04) * RATE)
chirps = fast_lowpass(chirps, 5000)

mono = hiss + buzz + whine + chirps
# A touch of stereo: the chirps a little to one side, the hiss wide.
left = mono + 0.04 * highpass(rng.standard_normal(n), 3000)
right = mono + 0.04 * highpass(rng.standard_normal(n), 3000)
x = loop(np.stack([left, right], axis=1), fade=1.0)
write(x * 0.7, os.path.join(ROOT, "audio", "sfx", "tapeWind.ogg"))
print("wrote audio/sfx/tapeWind.ogg")
