"""The Get up icon (emotes 1f305-sunrise; owner picked B4 2026-12-09): dawn between hills over the lake, in a
rounded frame. A first pass; art/src/emotes.aseprite is the truth after it."""
from PIL import Image, ImageDraw
import math
S=18; OUT=(27,22,48,255)
GOLD=(255,206,84,255); LIGHT=(255,240,180,255); ORANGE=(246,164,84,255)
SKY=[(150,130,214,255),(186,150,222,255),(224,164,206,255),(248,190,176,255),(255,214,170,255)]
FAR=(176,140,190,255)
HILL=(92,156,122,255); HILL_D=(62,120,100,255); HILL_L=(134,194,142,255)
LAKE=(104,160,206,255); LAKE_D=(80,128,186,255)
def make(far, hill_r, sun_r, sun_y, sparkle):
    im=Image.new("RGBA",(S,S),(0,0,0,0)); p=im.load()
    edges=[4,6,8,10]
    for y in range(1,17):
        for x in range(1,17):
            i=sum(1 for e in edges if y>=e)
            if y in edges and (x+y)%2==0: i-=1
            p[x,y]=SKY[i]
    for y in range(1,14):
        for x in range(1,17):
            d=math.hypot(x-8.5,y-sun_y)
            if d<=sun_r: p[x,y]=LIGHT if y<sun_y-1.2 else GOLD if y<sun_y+1 else ORANGE
    if far:
        for x in range(1,9):
            h=11+round(1.2*math.cos((x-1)/7*math.pi*1.0))
            for y in range(h,14): 
                if math.hypot(x-8.5,y-sun_y)>sun_r or y>=12: p[x,y]=FAR
    for y in range(1,14):
        for x in range(1,9):
            d=math.hypot(x-0.5,y-15.0)
            if d<=hill_r:
                p[x,y]=HILL_L if d>hill_r-1 and (x+y)%2==0 else HILL_D if x<=2 and y>=11 else HILL
    for y in range(14,17):
        for x in range(1,17): p[x,y]=LAKE if y!=15 else LAKE_D
    for y,(a,b) in zip(range(14,17),[(6,11),(7,10),(8,9)]):
        for x in range(a,b+1): p[x,y]=LIGHT if (x+y)%2==0 else GOLD
    for y in range(S):
        for x in range(9,S): p[x,y]=p[S-1-x,y]
    if sparkle:
        for xy in [(4,3),(13,2)]: p[xy]=LIGHT
    for i in range(S):
        for xy in [(i,0),(i,17),(0,i),(17,i)]: p[xy]=OUT
    for xy in [(0,0),(17,0),(0,17),(17,17)]: p[xy]=(0,0,0,0)
    for xy in [(1,1),(16,1),(1,16),(16,16)]: p[xy]=OUT
    return im
opts={"B3":Image.open("B3.png"),
      "B4":make(False,6.6,4.4,12.0,False),
      "B5":make(True,6.0,4.4,12.0,False),
      "B6":make(True,6.0,4.4,12.0,True)}
for n,im in opts.items(): im.save(f"{n}.png")
sheet=Image.new("RGBA",(4*125+20,150),(178,240,214,255)); dr=ImageDraw.Draw(sheet)
for i,(n,im) in enumerate(opts.items()):
    big=im.resize((108,108),Image.NEAREST); sheet.paste(big,(10+i*125,8),big)
    dr.text((55+i*125,125),n,fill=(20,20,40,255))
sheet.save("b_sheet.png")
