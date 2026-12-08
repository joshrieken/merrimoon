# Synthesizes the weather's sounds as placeholders (owner, 2026-12-08: weather): seamless loops in audio/ambience
# (rain: a hiss of drops with near ones ticking; storm: heavier rain under a wind that rises and falls; snow: a soft
# low hush) and thunder claps in audio/sfx (a crack rolling into a long low rumble, three of them).
# python3 -I tools/port/weather_sounds.py  (needs numpy and oggenc)
import os, subprocess, wave
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..", "..")
RATE = 44100
rng = np.random.default_rng(7)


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


def drops(n_sec, per_sec, level):
    # Near drops: short bright ticks at random, each panned.
    out = np.zeros((int(n_sec * RATE), 2))
    t = np.arange(int(0.03 * RATE)) / RATE
    for _ in range(int(n_sec * per_sec)):
        at = rng.integers(0, len(out) - len(t))
        f = rng.uniform(2200, 5200)
        tick = np.sin(2 * np.pi * f * t) * np.exp(-t * rng.uniform(120, 260)) * rng.uniform(0.3, 1.0) * level
        pan = rng.uniform(0.15, 0.85)
        out[at:at + len(t), 0] += tick * (1 - pan)
        out[at:at + len(t), 1] += tick * pan
    return out


def rain(n_sec, heavy=False):
    n = int(n_sec * RATE)
    hiss = np.stack([highpass(fast_lowpass(rng.standard_normal(n), 7000 if heavy else 5500), 500) for _ in range(2)], 1)
    # A slow swell in the rain's strength.
    swell = 0.8 + 0.2 * np.sin(np.linspace(0, 2 * np.pi * 3, n))[:, None]
    x = hiss * swell * (1.0 if heavy else 0.6) + drops(n_sec, 70 if heavy else 35, 0.9)
    return x


def wind(n_sec, level):
    n = int(n_sec * RATE)
    w = np.stack([fast_lowpass(rng.standard_normal(n), 420) for _ in range(2)], 1)
    gust = fast_lowpass(rng.standard_normal(n), 0.15)
    gust = 0.45 + 0.55 * (gust - gust.min()) / (gust.max() - gust.min())
    return w * gust[:, None] * level


SEC = 33
os.makedirs(os.path.join(ROOT, "audio", "ambience"), exist_ok=True)
write(loop(rain(SEC)), os.path.join(ROOT, "audio", "ambience", "rain.ogg"))
write(loop(rain(SEC, True) + wind(SEC, 2.2)), os.path.join(ROOT, "audio", "ambience", "storm.ogg"))
write(loop(wind(SEC, 1.0) * 0.6), os.path.join(ROOT, "audio", "ambience", "snow.ogg"))
for i in range(3):
    n = int(5.5 * RATE)
    t = np.arange(n) / RATE
    crack = highpass(rng.standard_normal(n), 900) * np.exp(-t * 9) * (0.6 + 0.2 * i)
    rumble = fast_lowpass(rng.standard_normal(n), 110 + 30 * i) * 9
    env = np.minimum(1, t / 0.25) * np.exp(-t * (0.7 + 0.15 * i))
    roll = 0.75 + 0.25 * np.sin(2 * np.pi * (0.9 + 0.3 * i) * t)
    x = crack + rumble * env * roll
    st = np.stack([x, np.roll(x, 300)], 1)
    write(st, os.path.join(ROOT, "audio", "sfx", "thunder%d.ogg" % (i + 1)))
print("weather sounds written")
