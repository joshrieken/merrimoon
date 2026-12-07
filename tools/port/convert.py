# Trims each recorded song (first sound to the silence after its fade), raises them all by one gain so the
# loudest peak sits at -1 dBFS (their relative levels stay as the prototype's), and writes OGG.
#   python3 -I tools/port/convert.py           songs from tools/port/record.js (./wav/<i>.wav)
#   python3 -I tools/port/convert.py stems DIR the rotation's songs and their trip layers from tools/port/stems.js:
#     each layer (<i>_m1, <i>_m2, <i>_rush) cut and raised exactly as its song, so they stay in step, and faded
#     out with the song's own fade; into audio/music/stems/<name>_<layer>.ogg.
import os, re, subprocess, sys
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = "/Users/facto/development/personal/merrimoon/audio/music"
NAMES = ["the-ark", "pier-lights", "moonwater", "far-shore", "lantern-waltz", "moonrise", "silver-tide",
         "trial/merrimoon-anthem", "trial/moonward", "trial/silverline", "trial/lamplighter"]
STEMS = sys.argv[1:2] == ["stems"]
SRC = sys.argv[2] if STEMS and len(sys.argv) > 2 else f"{HERE}/wav"
LAYERS = ["m1", "m2", "rush"]
# The last seconds of a song are its fade (hooks.js: the music's gain falls away over the last bar or so).
FADE = 4.0

def ff(*args):
    return subprocess.run(["ffmpeg", "-hide_banner", "-nostats", *args], capture_output=True, text=True).stderr

def ogg(src, dst, cut, gain, fade_at=None):
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    tmp = f"{HERE}/tmp16.wav"
    af = f"volume={gain}dB" + (f",afade=t=out:st={fade_at:.3f}:d={FADE}" if fade_at is not None else "")
    ff("-y", "-i", src, *cut, "-af", af, "-c:a", "pcm_s16le", tmp)
    subprocess.run(["oggenc", "-Q", "-q", "5", tmp, "-o", dst], check=True)
    os.remove(tmp)

songs = []
for i, name in enumerate(NAMES[:7] if STEMS else NAMES):
    src = f"{SRC}/{i}.wav"
    if not os.path.exists(src):
        print("missing", name); continue
    log = ff("-i", src, "-af", "silencedetect=noise=-60dB:d=2.5", "-f", "null", "-")
    starts = [float(x) for x in re.findall(r"silence_start: ([\d.]+)", log)]
    ends = [float(x) for x in re.findall(r"silence_end: ([\d.]+)", log)]
    begin = ends[0] if starts and starts[0] < 0.5 and ends else 0.0
    # The quiet after the fade can be short (a recording stopped soon after it): look for 1.5 s of it.
    tail_log = ff("-i", src, "-af", "silencedetect=noise=-50dB:d=1.5", "-f", "null", "-")
    tail = [float(x) for x in re.findall(r"silence_start: ([\d.]+)", tail_log) if float(x) > 60]
    end = (tail[0] + 0.5) if tail else None
    peak = float(re.search(r"max_volume: (-?[\d.]+) dB", ff("-i", src, "-af", "volumedetect", "-f", "null", "-")).group(1))
    songs.append((i, name, src, max(0.0, begin - 0.05), end, peak))
    print(f"{name}: {begin:.2f}-{end if end else 'END'} peak {peak} dB")

gain = -1.0 - max(s[5] for s in songs)
print(f"gain {gain:+.1f} dB")
for i, name, src, begin, end, _ in songs:
    cut = ["-ss", f"{begin}"] + (["-to", f"{end}"] if end else [])
    ogg(src, f"{OUT}/{name}.ogg", cut, gain)
    if STEMS:
        # The layers don't fade with the song (they're forced on): fade them where the song's sound runs out
        # (in the recording's time: the cut is made after the filters).
        fade_at = (end - FADE) if end else None
        for layer in LAYERS:
            ogg(f"{SRC}/{i}_{layer}.wav", f"{OUT}/stems/{name}_{layer}.ogg", cut, gain, fade_at)
print("done")
