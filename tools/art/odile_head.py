"""Odile's hair and face repainted by hand (owner, 2026-12-09: "make sure the rest of her face is good, and hair"):
a tapered chin, swept bangs parted on her right, side locks that sway with a strand and a sheen down each (the
left edged teal from the screens), no black gaps beside her neck; the hair behind kept inside the locks. Columns are
x 8-39 from y 4. A first pass; art/src/odile48.aseprite is the truth after (tools/art/add_layer.lua). Writes
OUT/head.png and OUT/head_back.png (from the layer as it was)."""
from PIL import Image, ImageDraw
import sys
K={'D':(22,16,38),'d':(32,24,50),'b':(43,33,64),'m':(64,50,98),'s':(94,78,148),'h':(132,116,196),'r':(52,92,108),
 'k':(224,179,148),'K':(200,146,124),'n':(214,164,136),'l':(236,196,164),'p':(246,212,182),'q':(176,116,110),
 'g':(255,243,196),'G':(255,250,228),'i':(255,217,138),'j':(214,158,98),'Q':(176,242,228),'E':(111,216,196),'F':(64,150,140)}
# columns: x = 8 + index; rows from y = 4
R = [
#  0123456789012345678901234567890 1
  ".........dbbbbbbbbbbbbd.........",  # 4
  ".......dbbbbbbbmmmmmmmbd........",  # 5
  "......dbbbbbbmmsssssssmbd.......",  # 6
  ".....dbbbbbmmsshhhhhssmbbd......",  # 7
  ".....dbbbmmmsssssmmbbbigGgbd....",  # 8
  "....dbbbbbbmmmmmmmmbbbjibbbd....",  # 9
  "....rbbbbbbbbbbbmbbbbbbbbbbbbd..",  # 10
  "...rbbmbbbbbbbbmbbbbmbbbbbbbbbd.",  # 11
  "...rbbmbbbbbbbmbbbbmbkkdbbmsbbd.",  # 12
  "...rbsmbbbbbbmbbbbmbbkkkdbmsbbd.",  # 13
  "..rbssmdbbbbmbbbbmbbKkkkdbmssbd.",  # 14
  "..rbsmbdbdKbbdKbbbdKkkkkdbmssbd.",  # 15
  "..rbmmbdKKkKKkKKKkKkkkkndbmsmbd.",  # 16
  "..rbmbbdKnkkkkkkkkkkkkkndbmsmbd.",  # 17
  "..rbmbbdKnkkkkkkkkkkllkndbmsmbd.",  # 18
  "..rbmbbdKnkkkkkkkkkklpkndbmsmbd.",  # 19
  "..rbmbbdKnkkkkkkkkkkkkkndbmsmbd.",  # 20
  "..rbmbbdKnkkkkknlkkkkkkndbmsmbd.",  # 21
  "..rbmbbdKnkkkkkkkkkkkkknQEmsmbd.",  # 22
  "..rbmbbdKnkkkkkkkkkkkkknEFmsmbd.",  # 23
  "..rbmbbdKnkkkkkkkkkkkkkndbmsmbd.",  # 24
  "..rbmbbddKkkkkkkkkkkkkndbbmsmbd.",  # 25
  "..rbmbbddKnkkkkkkkkkkkndbbmsmbd.",  # 26
  "..rbmbbdddKkkkkkkkkkkndbbbmsmbd.",  # 27
  "..rbmbbdddddKkkkkkkndbbbbbmsmbd.",  # 28
  "..rbmbbddddddKKKKKKdddbbbbmsmbd.",  # 29
  "..rbmbbddddd.......dddbbbbmsmbd.",  # 30
  "..rbmbbdddd........dddbbbbmsmbd.",  # 31
  "..rbmbbd.................bmsmbd.",  # 32
  ".rbmmbd...................bmsmbd",  # 33
  ".rbmbbd...................bmsmbd",  # 34
  ".rbmbd.....................bmsbd",  # 35
  "rbmbbd.....................bmsbd",  # 36
  "rbmbd.......................bmbd",  # 37
  "rbmd.........................bmd",  # 38
  "rbd...........................bd",  # 39
]
for i,r in enumerate(R): assert len(r)==32,(i+4,len(r))
import math
R=[list(r) for r in R]
def wave(y, ph): return int(round(0.5+0.5*math.sin((y+ph)/2.6)))
for y in range(14,40):
    i=y-4; row=R[i]
    # the left lock: outer edge sways, strands follow it
    w=wave(y,0)
    if y<=31: lo,hi=2+w,7
    else: lo,hi=max(0,2+w-(y-31)//2),max(3,7-(y-31)//2)
    for c in range(0,8):
        if row[c] in 'rbmsdD': row[c]='.'
    for c in range(lo,hi+1): row[c]='b'
    row[lo]='r'; row[hi]='d' if y<32 else 'b'
    st=lo+2+wave(y,3)
    if st<hi: row[st]='m'
    if y in (14,15,16) and lo+1<hi: row[lo+1]='m'  # (her left lock is on the shadow side)
    if 32<=y<=36 and st+1<hi: row[st+1]='s' if y==34 else 'm'
    if y>=37: row[hi]='d'
    # the right lock: lit, sheen strand down its middle
    w=wave(y,1.3)
    if y<=31: ro,rh=24,29+w
    else: ro,rh=min(29,24+(y-31)//2+1),min(31,29+w+(y-31)//2)
    for c in range(24,32):
        if row[c] in 'rbmsdDh': row[c]='.'
    for c in range(ro,rh+1): row[c]='b'
    row[ro]='d'; row[rh]='d'
    sh=ro+2+wave(y,4.2)
    if sh<rh: row[sh]='s'
    if sh-1>ro: row[sh-1]='m'

R[22-4][24:26]=['E','Q']; R[23-4][24:26]=['F','E']  # the earring, over the lock, lit at its top right
# The light (owner, 2026-12-09: "make sure our lighting direction stays consistent"): the key from the upper right,
# in front of her; the teal screen behind her right shoulder (the picture's right) edges her hair there; the porthole
# on the left is dark, so no rim on that side.
for row in R:
    for c in range(32):
        if row[c] == 'r':
            row[c] = 'd'
for i in range(2, 24):  # rows 6 to 27: the outermost hair pixel on the right takes the screen's teal
    row = R[i]
    xs = [c for c in range(32) if row[c] in 'bdmsD']
    if xs and xs[-1] > 24:
        row[xs[-1]] = 'r'
for i in range(6, 11):  # rows 10 to 14: the bangs' clumps nearest the light catch it
    row = R[i]
    for c in range(16, 21):
        if row[c] == 'm':
            row[c] = 's'
for i in range(12, 21):  # rows 16 to 24: the face's right edge, on the lit side, not shaded
    if R[i][23] == 'n':
        R[i][23] = 'k'
R=[''.join(r) for r in R]
im=Image.new('RGBA',(48,48)); 
for y,row in enumerate(R):
    for c,ch in enumerate(row):
        if ch!='.': im.putpixel((8+c,4+y),(*K[ch],255))
# The nose (owner, 2026-12-09: "bridge + shadow ... make it better"): the bridge lit, its far side shaded, a deeper
# shadow under the tip.
for p, c in [((23, 21), "k"), ((24, 21), "p"), ((24, 20), "l"), ((23, 22), (186, 128, 114))]:
    im.putpixel(p, (*(K[c] if isinstance(c, str) else c), 255))
im.putpixel((23, 21), (*K["n"], 255))
# The jaw narrowing from under the cheeks, to a narrower chin (owner, 2026-12-09: "the slimmer jaw is way better").
SKIN = {K[c] for c in "kKnlpq"}
for y, (a, b) in {23: (16, 31), 24: (17, 30), 25: (17, 30), 26: (18, 29), 27: (19, 28), 28: (20, 27), 29: (21, 26)}.items():
    for x in range(48):
        p = im.getpixel((x, y))
        if p[3] and p[:3] in SKIN and (x < a or x > b):
            im.putpixel((x, y), (*K["d"], 255))
    im.putpixel((a, y), (*K["K"], 255))
    im.putpixel((b, y), (*K["k" if y < 25 else ("n" if y < 29 else "K")], 255))
im.save(sys.argv[1]+'/head.png')
# the hair behind: inside the locks, no edge of its own showing past them
bk=Image.open('art/odile48/head_back.png').convert('RGBA'); bp=bk.load()
for y in range(48):
    for x in range(48):
        if bp[x,y][3]:
            if x < 13 or x > 35: bp[x,y]=(0,0,0,0)
            else: bp[x,y]=(*(K['d'] if y>=24 else K['b']),255)
bk.save(sys.argv[1]+'/head_back.png')
