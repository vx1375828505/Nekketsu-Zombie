# 用法：python3 tools/make_aim_frames.py assets/characters scripts/aim_frames.gd
# 生成持枪姿势帧：把前手拳头往前推，接一截袖子，再画枪
import sys, json, os
from PIL import Image
from collections import Counter
ROOT = sys.argv[1]
CHARS = ['kunio','riki','sugata','gouda','onizuka']
BASES = {'stand':'000','walk':'002','jump':'024','crouch':'006'}
O = (0,0,0,255)
# 枪：字符画，G=枪身深灰 H=高光 B=木/握把 .=透明；坐标以握把(手)为原点左上
GUNS = {
 'pistol': ["HHHHHH",
            "GGGGGG",
            "GB...."],
 'machine_gun': ["....HHHHHHHH.",
                 "HGGGGGGGGGGGG",
                 "BGGGGGGGGG...",
                 "BB.G.GG......"],
 'shotgun': ["HHHHHHHHHHH",
             "GGGGGGGGGGG",
             "BBBBBGGGGGG",
             "BB.........."],
 # V3.3 喷火器（红色油罐 + 喷嘴）/ 火箭筒（扛肩长筒）/ 激光枪（紫色）
 'flamer': ["...........GG",
            "RRRGGGGGGGGGF",
            "RRRGGGGG.....",
            "RRR.B........"],
 'rocket': ["HHHHHHHHHHHHHH.",
            "GGGGGGGGGGGGGGR",
            "GGGGGGGGGGGGGGR",
            "....B.B........"],
 'laser': ["...CCCCC....",
           "MMMMMMMMMMCC",
           "BMMMMM......",
           "BB.........."],
}
COL = {'R':(200,40,30,255),'F':(255,140,30,255),'C':(120,220,255,255),'M':(150,90,210,255),'G':(52,56,66,255),'H':(150,158,170,255),'B':(110,70,40,255)}

SKIN=set()
def _skinish(c):
    r,g,b,a=c
    return a>0 and r>g>b and r-b>40 and not (r>230 and g>230)
def face_palette(im):
    w,h=im.size
    c=Counter(im.getpixel((x,y)) for y in range(int(h*0.22),int(h*0.4)) for x in range(w) if _skinish(im.getpixel((x,y))))
    return {k for k,_ in c.most_common(2)}
def is_skin(c):
    return c in SKIN
def fist_box(im):
    w,h=im.size
    ylo,yhi=int(h*0.45),int(h*0.75)
    pts={(x,y) for y in range(ylo,yhi) for x in range(w) if is_skin(im.getpixel((x,y)))}
    comps=[]
    while pts:
        st=[pts.pop()];comp=[]
        while st:
            q=st.pop();comp.append(q)
            for d in ((1,0),(-1,0),(0,1),(0,-1)):
                n=(q[0]+d[0],q[1]+d[1])
                if n in pts: pts.remove(n);st.append(n)
        if len(comp)>=6: comps.append(comp)
    if not comps: return None
    comp=max(comps,key=lambda c:max(p[0] for p in c))
    xs=[p[0] for p in comp]; ys=[p[1] for p in comp]
    return min(xs),min(ys),max(xs),max(ys)
def sleeve_color(im):
    w,h=im.size
    c=Counter()
    for y in range(int(h*0.45),int(h*0.8)):
        for x in range(w):
            p=im.getpixel((x,y))
            if p[3]>0 and p[:3]!=(0,0,0) and not is_skin(p): c[p]+=1
    return c.most_common(1)[0][0] if c else (200,200,200,255)
meta={}
for ch in CHARS:
    meta[ch]={}
    for bi,(bname,bf) in enumerate(BASES.items()):
        src=Image.open(f'{ROOT}/{ch}/{bf}.png').convert('RGBA')
        w,h=src.size
        SKIN.clear(); SKIN.update(face_palette(Image.open(f'{ROOT}/{ch}/000.png').convert('RGBA')))
        box=fist_box(src)
        sl=sleeve_color(src)
        for gi,(gname,g) in enumerate(GUNS.items()):
            DX=6
            im=Image.new('RGBA',(w+DX+len(g[0])+2,h),(0,0,0,0))
            im.paste(src,(0,0))
            if box is None:
                fx,fy=w-4,h//2
            else:
                x0,y0,x1,y1=box
                fist=src.crop((x0-1,y0-1,x1+2,y1+2))
                # 抹掉原拳头 → 袖子色
                for y in range(y0,y1+1):
                    for x in range(x0,x1+1):
                        if is_skin(src.getpixel((x,y))): im.putpixel((x,y),sl)
                # 袖子：从拳头左边到推出后的位置
                ay0=y0; ay1=min(y0+3,y1)
                for x in range(x0-1,x1+DX+1):
                    im.putpixel((x,ay0-1),O)
                    for y in range(ay0,ay1+1): im.putpixel((x,y),sl)
                    im.putpixel((x,ay1+1),O)
                fist2=Image.new('RGBA',fist.size)
                fist2.paste(fist,(0,0))
                im.alpha_composite(fist2,(x0-1+DX,y0-1))
                fx,fy=x1+DX-1,y0+1
            # 画枪：握把在拳头里，枪身向前
            gx=fx-1; gy=fy-1
            for yy,row in enumerate(g):
                for xx,chh in enumerate(row):
                    if chh=='.': continue
                    X,Y=gx+xx,gy+yy
                    if 0<=X<im.width and 0<=Y<im.height: im.putpixel((X,Y),COL[chh])
            # 枪外描边
            px=im.load(); W2,H2=im.size
            gunpix=set()
            for yy,row in enumerate(g):
                for xx,chh in enumerate(row):
                    if chh!='.': gunpix.add((gx+xx,gy+yy))
            for (X,Y) in list(gunpix):
                for dx,dy in ((1,0),(-1,0),(0,1),(0,-1)):
                    q=(X+dx,Y+dy)
                    if 0<=q[0]<W2 and 0<=q[1]<H2 and q not in gunpix and px[q][3]==0: px[q]=O
            muzzle=(gx+len(g[0])+1, gy+1)
            # 裁掉右侧多余透明
            bb=im.getbbox(); im=im.crop((0,0,max(bb[2],w),h))
            idx=900+bi*10+gi
            im.save(f'{ROOT}/{ch}/aim_{idx-900:02d}.png')
            meta[ch][str(idx)]={'muzzle':muzzle,'size':im.size,'base_w':w}
lines=["class_name AimFrames","# 持枪姿势帧的数据（tools/make_aim_frames.py 生成，勿手改）：帧号 → [枪口x, 枪口y, 图宽, 原图宽]","# 帧号 = 900 + 姿势*10 + 枪（文件名 aim_XX.png，XX = 帧号-900）；姿势 0站 1走 2跳 3蹲，枪 0手枪 1机枪 2霰弹","const DATA := {"]
for ch,d in meta.items():
    items=", ".join(f'{k}: [{v["muzzle"][0]}, {v["muzzle"][1]}, {v["size"][0]}, {v["base_w"]}]' for k,v in d.items())
    lines.append(f'\t"{ch}": {{{items}}},')
lines.append("}")
open(sys.argv[2],'w').write("\n".join(lines)+"\n")
print('ok')
