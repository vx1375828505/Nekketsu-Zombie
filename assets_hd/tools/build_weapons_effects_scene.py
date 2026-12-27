import json, os
import numpy as np
from PIL import Image, ImageDraw

SRC='/home/hatch/workspace/zombie-remake/assets_hd_src'
OUT='/home/hatch/workspace/zombie-remake/repo/assets_hd'
W=f'{SRC}/media-generation-high-detail-crisp-pixel-art-we-0-004a1bb3-0de1-4bcd-8603-964df6c07e25.webp'
E=f'{SRC}/media-generation-high-detail-crisp-pixel-art-sp-0-3a7d82de-6a31-4443-b4fa-5b42e893c998.webp'
S=f'{SRC}/media-generation-high-detail-crisp-pixel-art-en-0-e02217fc-731f-42ec-8299-8ccf4eb84a04.webp'
index={"version":1,"note":"HD crisp pixel assets, nearest-neighbor sampling in engine, no smoothing","weapons":{},"effects":{},"scene":{}}

def crop_frac(img, box):
    w,h=img.size; x0,y0,x1,y1=box
    return img.crop((int(x0*w),int(y0*h),int(x1*w),int(y1*h)))

def white_to_alpha(img, thresh=242):
    a=np.array(img.convert('RGB')).astype(np.int32)
    # distance from white
    d=255-a.min(axis=2)
    alpha=np.clip((d-8)*255//40,0,255).astype(np.uint8)
    # despill: where semi, push color away from white
    out=np.dstack([a.astype(np.uint8),alpha])
    return Image.fromarray(out,'RGBA')

def black_to_alpha(img):
    a=np.array(img.convert('RGB')).astype(np.float32)
    alpha=a.max(axis=2)
    alpha=np.clip((alpha-14)*255//70,0,255)
    # unpremultiply-ish boost
    scale=np.where(alpha>0,255/np.maximum(alpha,1),1)
    rgb=np.clip(a*np.minimum(scale,1.6)[...,None],0,255)
    return Image.fromarray(np.dstack([rgb,alpha]).astype(np.uint8),'RGBA')

def trim(img, pad=6):
    bbox=img.getchannel('A').point(lambda v:255 if v>12 else 0).getbbox()
    if not bbox: return img
    x0,y0,x1,y1=bbox
    return img.crop((max(0,x0-pad),max(0,y0-pad),min(img.width,x1+pad),min(img.height,y1+pad)))

# --- weapons ---
img=Image.open(W)
weapons={
 'pistol':      ((0.005,0.15,0.245,0.42),(0.30,0.60),None,(0.99,0.22)),
 'machine_gun': ((0.25,0.15,0.625,0.44),(0.22,0.62),(0.55,0.55),(0.99,0.30)),
 'shotgun':     ((0.62,0.18,0.998,0.38),(0.30,0.50),(0.80,0.48),(0.99,0.28)),
 'grenade':     ((0.005,0.58,0.145,0.84),(0.48,0.38),None,None),
 'flamer':      ((0.14,0.58,0.43,0.84),(0.42,0.82),(0.70,0.62),(0.99,0.56)),
 'rocket':      ((0.425,0.60,0.705,0.83),(0.32,0.78),(0.52,0.78),(0.99,0.50)),
 'laser':       ((0.705,0.60,0.998,0.83),(0.38,0.72),(0.78,0.70),(0.99,0.46)),
}
for name,(box,grip,fore,muzzle) in weapons.items():
    spr=trim(white_to_alpha(crop_frac(img,box)))
    path=f'{OUT}/weapons/{name}.png'; spr.save(path)
    def pt(p): return None if p is None else {"x":round(p[0]*spr.width),"y":round(p[1]*spr.height),"nx":p[0],"ny":p[1]}
    index['weapons'][name]={"file":f'weapons/{name}.png',"size":[spr.width,spr.height],
      "grip":pt(grip),"fore_grip":pt(fore),"muzzle":pt(muzzle),"anchor":"grip","facing":"right"}
    print(name,spr.size)

# --- effects ---
img=Image.open(E)
rows={'muzzle_flash':(0.02,0.30),'blood':(0.30,0.52),'explosion':(0.52,0.78)}
cols=[(0.02,0.23),(0.25,0.45),(0.47,0.71),(0.73,0.98)]
for name,(y0,y1) in rows.items():
    frames=[]
    for i,(x0,x1) in enumerate(cols):
        spr=trim(black_to_alpha(crop_frac(img,(x0,y0,x1,y1))))
        # normalize canvas 512x384 center
        canvas=Image.new('RGBA',(512,384),(0,0,0,0))
        s=min(500/spr.width,372/spr.height,1.0)
        if s<1: spr=spr.resize((int(spr.width*s),int(spr.height*s)),Image.NEAREST)
        canvas.alpha_composite(spr,((512-spr.width)//2,(384-spr.height)//2))
        fn=f'{name}_{i}.png'; canvas.save(f'{OUT}/effects/{fn}'); frames.append(fn)
    index['effects'][name]={"frames":[f'effects/{f}' for f in frames],"size":[512,384],
      "anchor":{"x":256,"y":192},"fps":24,"loop":False}
# flame + laser row
flame_boxes=[(0.01,0.17),(0.16,0.36),(0.35,0.55),(0.53,0.73)]
frames=[]
for i,(x0,x1) in enumerate(flame_boxes):
    spr=trim(black_to_alpha(crop_frac(img,(x0,0.78,x1,0.98))))
    canvas=Image.new('RGBA',(640,320),(0,0,0,0))
    s=min(620/spr.width,300/spr.height,1.0)
    if s<1: spr=spr.resize((int(spr.width*s),int(spr.height*s)),Image.NEAREST)
    canvas.alpha_composite(spr,(8,(320-spr.height)//2))
    fn=f'flame_{i}.png'; canvas.save(f'{OUT}/effects/{fn}'); frames.append(fn)
index['effects']['flame']={"frames":[f'effects/{f}' for f in frames],"size":[640,320],
  "anchor":{"x":8,"y":160},"fps":18,"loop":True,"note":"anchor at nozzle, cone extends right"}
spr=trim(black_to_alpha(crop_frac(img,(0.73,0.78,0.99,0.98))))
canvas=Image.new('RGBA',(640,256),(0,0,0,0))
s=min(620/spr.width,236/spr.height,1.0)
if s<1: spr=spr.resize((int(spr.width*s),int(spr.height*s)),Image.NEAREST)
canvas.alpha_composite(spr,(8,(256-spr.height)//2))
canvas.save(f'{OUT}/effects/laser_beam_0.png')
index['effects']['laser_beam']={"frames":['effects/laser_beam_0.png'],"size":[640,256],
  "anchor":{"x":8,"y":128},"fps":24,"loop":True,"note":"stretch horizontally from muzzle"}

# --- scene ---
img=Image.open(S).convert('RGB')
a=np.array(img); mask=(a.min(axis=2)<238)
row_has=mask.mean(axis=1)>0.5
bands=[]; start=None
for y,v in enumerate(row_has):
    if v and start is None: start=y
    if not v and start is not None: bands.append((start,y)); start=None
if start is not None: bands.append((start,len(row_has)))
bands=[b for b in bands if b[1]-b[0]>100]
print('bands',bands)
names=['asphalt_ground','shop_facade','sidewalk']
for name,(y0,y1) in zip(names,bands):
    # x extent
    sub=mask[y0:y1]; col_has=sub.mean(axis=0)>0.5
    xs=np.where(col_has)[0]; x0,x1=xs.min(),xs.max()+1
    panel=img.crop((x0,y0,x1,y1))
    panel.save(f'{OUT}/scene/{name}.png')
    # seamless via mirror tiling
    if name=='shop_facade':
        tile=Image.new('RGB',(panel.width*2,panel.height))
        tile.paste(panel,(0,0)); tile.paste(panel.transpose(Image.FLIP_LEFT_RIGHT),(panel.width,0))
        axes='horizontal'
    else:
        tile=Image.new('RGB',(panel.width*2,panel.height*2))
        tile.paste(panel,(0,0)); tile.paste(panel.transpose(Image.FLIP_LEFT_RIGHT),(panel.width,0))
        tile.paste(panel.transpose(Image.FLIP_TOP_BOTTOM),(0,panel.height))
        tile.paste(panel.transpose(Image.FLIP_LEFT_RIGHT).transpose(Image.FLIP_TOP_BOTTOM),(panel.width,panel.height))
        axes='both'
    tile.save(f'{OUT}/scene/{name}_seamless.png')
    index['scene'][name]={"file":f'scene/{name}.png',"size":[panel.width,panel.height],
      "seamless_file":f'scene/{name}_seamless.png',"seamless_size":[tile.width,tile.height],
      "tile_axes":axes,"method":"mirror-tile (guaranteed seamless)"}
    print(name,panel.size,tile.size)

json.dump(index,open(f'{OUT}/index.json','w'),ensure_ascii=False,indent=2)

# contact sheet checkerboard
sheet=Image.new('RGB',(1600,1100),(40,40,48)); d=ImageDraw.Draw(sheet)
for yy in range(0,1100,32):
    for xx in range(0,1600,32):
        if (xx//32+yy//32)%2: d.rectangle([xx,yy,xx+31,yy+31],fill=(58,58,68))
y=10
for name in weapons:
    spr=Image.open(f'{OUT}/weapons/{name}.png')
    s=min(760/spr.width,140/spr.height); spr2=spr.resize((int(spr.width*s),int(spr.height*s)),Image.NEAREST)
    sheet.paste(spr2,(10,y),spr2)
    g=index['weapons'][name]['grip']; d.ellipse([10+g['x']*s-5,y+g['y']*s-5,10+g['x']*s+5,y+g['y']*s+5],outline=(0,255,0),width=2)
    m=index['weapons'][name]['muzzle']
    if m: d.ellipse([10+m['x']*s-5,y+m['y']*s-5,10+m['x']*s+5,y+m['y']*s+5],outline=(255,60,60),width=2)
    d.text((790,y+10),name,fill=(255,255,255))
    y+=150
for i,fn in enumerate(['muzzle_flash_2.png','blood_2.png','explosion_3.png','flame_2.png','laser_beam_0.png']):
    spr=Image.open(f'{OUT}/effects/{fn}'); spr.thumbnail((300,180),Image.NEAREST)
    sheet.paste(spr,(900+(i%2)*340,60+(i//2)*200),spr)
sheet.save(f'{OUT}/contact_sheet.jpg',quality=90)
print('done')
