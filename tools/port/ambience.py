# Turns tools/port/ambience.js's recordings into seamless OGG loops in audio/ambience: levelled by one gain so the
# recorded `click` matches audio/sfx/click.ogg (the ambience then sits against the other sounds as in the
# prototype), the first seconds (settling) dropped, and the end crossfaded into the start.
# TIME=day writes day_*.ogg (from TIME=day recordings). python3 -I tools/port/ambience.py [wav dir]
import os, re, subprocess, sys
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = sys.argv[1] if len(sys.argv) > 1 else f"{HERE}/wav"
OUT = os.path.join(HERE, "..", "..", "audio", "ambience")
SKIP, FADE = 2.0, 6.0


def ff(*args):
    return subprocess.run(["ffmpeg", "-hide_banner", "-nostats", *args], capture_output=True, text=True).stderr


def peak(path):
    return float(re.search(r"max_volume: (-?[\d.]+) dB", ff("-i", path, "-af", "volumedetect", "-f", "null", "-")).group(1))


def load(path):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-f", "f32le", "-ac", "2", "-ar", "44100", "-"], capture_output=True).stdout
    return np.frombuffer(raw, dtype=np.float32).reshape(-1, 2).copy()


gain_db = peak(os.path.join(HERE, "..", "..", "audio", "sfx", "click.ogg")) - peak(f"{SRC}/click_ref.wav")
gain = 10 ** (gain_db / 20)
print(f"gain {gain_db:+.1f} dB")
os.makedirs(OUT, exist_ok=True)
for name in ["calm", "open"]:
    x = load(f"{SRC}/amb_{name}.wav") * gain
    rate = 44100
    x = x[int(SKIP * rate):]
    f = int(FADE * rate)
    body, tail = x[:-f], x[-f:]
    # The loop's start becomes the recording's end fading out over its own start fading in (equal power).
    k = np.linspace(0, np.pi / 2, f)[:, None]
    body[:f] = body[:f] * np.sin(k) + tail * np.cos(k)
    tmp = f"{HERE}/tmp_amb.wav"
    pcm = np.clip(body * 32767, -32768, 32767).astype("<i2")
    import wave
    with wave.open(tmp, "wb") as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(rate); w.writeframes(pcm.tobytes())
    dst = os.path.join(OUT, f"{os.environ.get('TIME', 'night')}_{name}.ogg")
    subprocess.run(["oggenc", "-Q", "-q", "4", tmp, "-o", dst], check=True)
    os.remove(tmp)
    print(name, f"{len(body) / rate:.1f} s", f"peak {20 * np.log10(np.abs(body).max() + 1e-9):.1f} dB",
          f"rms {20 * np.log10(np.sqrt((body ** 2).mean()) + 1e-9):.1f} dB")
