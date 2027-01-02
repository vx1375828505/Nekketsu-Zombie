#!/usr/bin/env python3
"""Build crisp HD sprites: logical cell 112x96 anchor(48,80), source 4x => 448x384 anchor(192,320).
Hard alpha (0/255), NEAREST only, no LANCZOS blur. Keyframes from generated sheets;
transition frames = integer-pixel offset resampling (support-foot counter-move), documented in index."""
from PIL import Image
import numpy as np, json, pathlib, math
from scipy import ndimage
HOME=pathlib.Path.home()
GEN=HOME/"workspace/zombie-remake/sprites_gen"
OLD=HOME/"workspace/zombie-remake/repo/hd2d_hd/assets"
OUT=HOME/"workspace/zombie-remake/repo/assets_hd"
CELL=(448,384); ANCHOR=(192,320)

def hard_alpha_white(im):
    a=np.asarray(im.convert("RGB")).astype(np.int16)
    mn,mx=a.min(2),a.max(2)
    mask=(mn<205)|((mx-mn>30)&(mn<250))
    # drop ground shadow: gray low-sat rows near bottom handled by largest component keep + shadow removal
    mask[(mx-mn<25)&(mn>110)]=False
    lab,n=ndimage.label(mask)
    if n:
        sizes=ndimage.sum(mask,lab,range(1,n+1))
        keep=np.isin(lab,[i+1 for i,s in enumerate(sizes) if s>=120])
        mask=keep
    rgba=np.dstack([a.astype(np.uint8),(mask*255).astype(np.uint8)])
    return Image.fromarray(rgba,"RGBA")

def trim(im):
    bb=im.getbbox(); return im.crop(bb) if bb else im

def slice_grid(path,rows,cols=8):
    """Connected-component slicing per row band (grid cells clip wide poses)."""
    im=Image.open(path); W,H=im.size; out=[]
    for r in range(rows):
        y0,y1=r*H//rows,(r+1)*H//rows
        band=im.crop((0,y0,W,y1))
        a=np.asarray(band.convert("RGB")).astype(np.int16)
        mn,mx=a.min(2),a.max(2)
        mask=((mn<205)|((mx-mn>30)&(mn<250))) & ~((mx-mn<25)&(mn>110))
        lab,n=ndimage.label(ndimage.binary_dilation(mask,iterations=1))
        boxes=[]
        for i,sl in enumerate(ndimage.find_objects(lab),1):
            h,w=sl[0].stop-sl[0].start,sl[1].stop-sl[1].start
            if h<50 or w<30: continue
            boxes.append([sl[1].start,sl[0].start,sl[1].stop,sl[0].stop])
        boxes.sort(key=lambda b:b[0])
        merged=[]
        for b in boxes:
            if merged and b[0]<merged[-1][2]+2:
                m=merged[-1]; m[0]=min(m[0],b[0]); m[1]=min(m[1],b[1]); m[2]=max(m[2],b[2]); m[3]=max(m[3],b[3])
            else: merged.append(b[:])
        # split boxes that merged two adjacent frames at emptiest column near middle
        split=[]
        for b in merged:
            while b[2]-b[0]>340 and mask[b[1]:b[3],b[0]+90:b[2]-90].sum(0).min()<8:
                proj=mask[b[1]:b[3],b[0]+90:b[2]-90].sum(0)
                cut=b[0]+90+int(proj.argmin())
                split.append([b[0],b[1],cut,b[3]]); b=[cut,b[1],b[2],b[3]]
            split.append(b)
        merged=split
        if len(merged)>cols:  # keep largest by area, restore order
            merged=sorted(sorted(merged,key=lambda b:-(b[2]-b[0])*(b[3]-b[1]))[:cols],key=lambda b:b[0])
        row=[]
        for b in merged:
            cell=band.crop((max(0,b[0]-4),max(0,b[1]-4),min(W,b[2]+4),min(y1-y0,b[3]+4)))
            fr=trim(hard_alpha_white(cell))
            if fr.width>20 and fr.height>20: row.append(fr)
        out.append(row)
    return out

def load_old(who,act):
    frames=[]
    for p in sorted((OLD/who).glob(f"{act}_*.png")):
        im=Image.open(p).convert("RGBA")
        a=np.array(im); a[...,3]=np.where(a[...,3]>110,255,0)
        frames.append(trim(Image.fromarray(a)))
    return frames

# target height in 4x cell: hero/zombie standing ~300px (75 logical)
def place(fr,target_h=300,dx=0,dy=0,air=0):
    scale=target_h/fr.height
    if fr.width>fr.height*1.15: scale=min(scale,340/fr.width)  # lying/wide poses scale by width
    if fr.width*scale>380: scale=380/fr.width
    w,h=max(1,round(fr.width*scale)),max(1,round(fr.height*scale))
    fr=fr.resize((w,h),Image.NEAREST)
    a=np.array(fr); a[...,3]=np.where(a[...,3]>110,255,0); fr=Image.fromarray(a)
    canvas=Image.new("RGBA",CELL,(0,0,0,0))
    x=max(4,min(CELL[0]-w-4,ANCHOR[0]-w//2+dx)); y=ANCHOR[1]-h+dy-air
    canvas.alpha_composite(fr,(x,y))
    return canvas

def expand(keys,count,loop=True,bob=3):
    """Resample keyframes to count with integer transition offsets."""
    out=[]
    n=len(keys)
    for i in range(count):
        t=i/count*n if loop else i/max(1,count-1)*(n-1)
        idx=int(math.floor(t))%n
        frac=t-math.floor(t)
        dx=int(round(math.sin(frac*math.pi)*2)) if n>1 else 0
        dy=-int(round(math.sin(frac*math.pi)*bob)) if loop else 0
        out.append((keys[idx],dx,dy))
    return out

hero_new=slice_grid(GEN/"media-generation-using-the-exact-same-hero-char-0-6c13ac71-0898-476e-b98e-adc988eb43f9.webp",6)
# jumpshoot/crouchshoot rows: muzzle flash bridges CCs -> grid slice those rows
_im=Image.open(GEN/"media-generation-using-the-exact-same-hero-char-0-6c13ac71-0898-476e-b98e-adc988eb43f9.webp")
for _r in (4,5):
    hero_new[_r]=[trim(hard_alpha_white(_im.crop((c*_im.width//8,_r*_im.height//6,(c+1)*_im.width//8,(_r+1)*_im.height//6)))) for c in range(8)]
zomb_new=slice_grid(GEN/"media-generation-using-the-exact-same-ordinary-0-f7a29d13-ef5b-4349-8b6b-e607472b133c.webp",5)
print("hero_new rows",[len(r) for r in hero_new],"zomb_new",[len(r) for r in zomb_new])

# action: (keys, codex_frames, fps, loop, air_profile)
ACTIONS={
 "hero":{
  "idle":(load_old("hero","idle"),12,12,True),
  "walk":(hero_new[0],12,18,True),
  "run":(load_old("hero","run"),16,24,True),
  "turn":(hero_new[1],8,24,False),
  "shoot":(load_old("hero","stand_shoot"),6,30,False),
  "walkshoot":(load_old("hero","walk_shoot"),16,24,True),
  "reload":(hero_new[2],16,24,False),
  "jump":(hero_new[3],16,24,False),
  "jumpshoot":(hero_new[4],16,24,False),
  "crouchshoot":(hero_new[5],8,24,True),
  "punch":(load_old("hero","punch"),10,30,False),
  "kick":(load_old("hero","kick"),14,30,False),
  "hurt":(load_old("hero","hurt"),10,30,False),
  "knockdown":(load_old("hero","knockdown"),16,24,False),
  "getup":(list(reversed(load_old("hero","knockdown"))),16,24,False),
 },
 "zombie":{
  "walk":(load_old("zombie","walk"),16,20,True),
  "run":(zomb_new[0],16,24,True),
  "lunge":(zomb_new[1],14,24,False),
  "bite":(load_old("zombie","bite"),10,24,False),
  "hurt":(load_old("zombie","hurt"),10,30,False),
  "dodge":(zomb_new[3],10,24,False),
  "knockdown":(load_old("zombie","knockdown"),16,24,False),
  "getup":(zomb_new[2],16,24,False),
  "death":(zomb_new[4],14,18,False),
 }
}
index={"logical_cell":[112,96],"logical_anchor":[48,80],"scale":4,"cell":list(CELL),"anchor":list(ANCHOR),
 "filter":"nearest","alpha":"hard 0/255","facing":"right (mirror around anchor for left)",
 "transition_frames":"integer-pixel offset resampling between generated keyframes; keyframe_count recorded per action",
 "characters":{}}
for who,acts in ACTIONS.items():
    index["characters"][who]={}
    for act,(keys,count,fps,loop) in acts.items():
        if not keys: print("MISSING",who,act); continue
        d=OUT/who/act; d.mkdir(parents=True,exist_ok=True)
        files=[]
        for i,(fr,dx,dy) in enumerate(expand(keys,count,loop)):
            air=0
            if act in ("jump","jumpshoot"): air=int(math.sin(i/max(1,count-1)*math.pi)*70)
            if act=="lunge": air=int(math.sin(i/max(1,count-1)*math.pi)*36)
            # lying frames: keep baseline, smaller target height handled by width cap
            img=place(fr,272,dx,dy,air)
            p=d/f"{act}_{i:02d}.png"; img.save(p,optimize=True)
            files.append(f"{who}/{act}/{p.name}")
        index["characters"][who][act]={"frames":count,"fps":fps,"loop":loop,"keyframes":len(keys),"files":files}
        print(who,act,count,"keys",len(keys))
(OUT/"index.json").write_text(json.dumps(index,ensure_ascii=False,indent=1))
print("index written")
