# Synthesizes the shuttle's idle as a placeholder (owner, 2026-12-09: "still make an ambient sound while sitting
# there"): a seamless loop in audio/sfx/shuttleIdle.ogg of its engine ticking over on the pier: a soft low hum with
# a slow throb, a faint airy hiss of the vents, a little shimmer up top.
# python3 -I tools/port/idle_sound.py  (needs numpy and oggenc)
import os
import subprocess
import wave

import numpy as np

# (The helpers as tape_sound.py's, which writes its own sound when imported.)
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

rng = np.random.default_rng(5)
SECS = 6.0
n = int((SECS + 2.0) * RATE)
t = np.arange(n) / RATE
throb = 0.75 + 0.25 * np.sin(2 * np.pi * 0.5 * t)
hum = (np.sin(2 * np.pi * 62 * t) + 0.5 * np.sin(2 * np.pi * 124.4 * t) + 0.2 * np.sin(2 * np.pi * 187 * t)) * throb
air = fast_lowpass(highpass(rng.standard_normal(n), 300), 1400) * 0.25 * (0.9 + 0.1 * np.sin(2 * np.pi * 0.33 * t))
shimmer = np.sin(2 * np.pi * 880 * t + 3 * np.sin(2 * np.pi * 0.4 * t)) * 0.03
write(loop(hum * 0.5 + air + shimmer, 2.0), os.path.join(ROOT, "audio", "sfx", "shuttleIdle.ogg"))
