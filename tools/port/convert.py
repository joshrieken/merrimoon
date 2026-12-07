# Trims each recorded song (first sound to the silence after its fade), raises them all by one gain so the
# loudest peak sits at -1 dBFS (their relative levels stay as the prototype's), and writes OGG.
import os, re, subprocess, sys
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = "/Users/facto/development/personal/merrimoon/audio/music"
NAMES = ["the-ark", "pier-lights", "moonwater", "far-shore", "lantern-waltz", "moonrise", "silver-tide",
         "trial/merrimoon-anthem", "trial/moonward", "trial/silverline", "trial/lamplighter"]

def ff(*args):
    return subprocess.run(["ffmpeg", "-hide_banner", "-nostats", *args], capture_output=True, text=True).stderr

songs = []
for i, name in enumerate(NAMES):
    src = f"{HERE}/wav/{i}.wav"
    if not os.path.exists(src):
        print("missing", name); continue
    log = ff("-i", src, "-af", "silencedetect=noise=-60dB:d=2.5", "-f", "null", "-")
    starts = [float(x) for x in re.findall(r"silence_start: ([\d.]+)", log)]
    ends = [float(x) for x in re.findall(r"silence_end: ([\d.]+)", log)]
    begin = ends[0] if starts and starts[0] < 0.5 and ends else 0.0
    tail = [s for s in starts if s > 60]
    end = (tail[0] + 0.5) if tail else None
    peak = float(re.search(r"max_volume: (-?[\d.]+) dB", ff("-i", src, "-af", "volumedetect", "-f", "null", "-")).group(1))
    songs.append((name, src, max(0.0, begin - 0.05), end, peak))
    print(f"{name}: {begin:.2f}-{end if end else 'END'} peak {peak} dB")

gain = -1.0 - max(s[4] for s in songs)
print(f"gain {gain:+.1f} dB")
for name, src, begin, end, _ in songs:
    dst = f"{OUT}/{name}.ogg"
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    cut = ["-ss", f"{begin}"] + (["-to", f"{end}"] if end else [])
    tmp = f"{HERE}/tmp16.wav"
    ff("-y", "-i", src, *cut, "-af", f"volume={gain}dB", "-c:a", "pcm_s16le", tmp)
    subprocess.run(["oggenc", "-Q", "-q", "5", tmp, "-o", dst], check=True)
    os.remove(tmp)
print("done")
