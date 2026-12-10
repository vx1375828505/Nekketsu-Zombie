# 生成掉落道具的像素图标（枪械 / 手雷），黑色描边，和人物像素风一致
# 用法：python3 tools/make_item_icons.py assets/items
import sys
from PIL import Image
OUT = sys.argv[1]
COL = {'K':(30,30,30,255),'D':(70,70,75,255),'S':(190,190,200,255),'o':(230,110,30,255),'n':(150,60,10,255),'w':(245,245,245,255),'r':(200,40,30,255),'b':(40,90,200,255),'g':(40,110,60,255),'G2':(0,0,0,255),'G':(52,56,66,255),'H':(150,158,170,255),'B':(110,70,40,255),'O':(60,90,40,255),'L':(120,160,70,255),'Y':(230,200,60,255),'R':(200,40,30,255),'W':(240,240,240,255)}
ICONS = {
 'basketball': ["..oooo..",
                ".onoonno",
                "onoonooo",
                "nnnnnnnn",
                "ooonoono",
                "onoonoo.",
                ".oonooo.",
                "..oooo.."],
 'cone': ["...oo...",
          "...oo...",
          "..owwo..",
          "..oooo..",
          ".oooooo.",
          ".owwwwo.",
          "oooooooo",
          "KKKKKKKK"],
 'bike': ["....rrrrr......",
          ".....r..r...KK.",
          "...KKKr.rr..K..",
          "..K..rKrrrrKK..",
          ".K...rK.r.rK.K.",
          "K....SK..r.K..K",
          ".K...K....K..K.",
          "..KKK......KK.."],
 'iron_pipe': ["SSSSSSSSSSSSSSDD",
               "DDDDDDDDDDDDDDDD"],
 'tire': ["..KKKK..",
          ".KDDDDK.",
          "KDKKKKDK",
          "KDK..KDK",
          "KDK..KDK",
          "KDKKKKDK",
          ".KDDDDK.",
          "..KKKK.."],
 'trash_lid': ["...DD...",
               ".SSSSSS.",
               "SSDSSDSS",
               "DDDDDDDD"],

 'weapon_mg': ["....HHHHHHHHHH.",
               "HGGGGGGGGGGGGGG",
               "BGGGGGGGGGGG...",
               "BBB.G.GGG......",
               "BB...GGG.......",
               "......G........"],
 'weapon_shotgun': ["HHHHHHHHHHHHHH",
                    "GGGGGGGGGGGGGG",
                    "BBBBBBBGGGGGGG",
                    "BBBB..........",
                    "BBB..........."],
 'weapon_grenade': ["..HHH.",
                    ".GGYG.",
                    "OLLLLO",
                    "OLOLOO",
                    "OLLLLO",
                    "OOLLOO",
                    ".OOOO."],
}
for name, art in ICONS.items():
    w = max(len(r) for r in art); h = len(art)
    im = Image.new('RGBA', (w + 2, h + 2), (0, 0, 0, 0))
    pts = set()
    for y, row in enumerate(art):
        for x, c in enumerate(row):
            if c != '.':
                im.putpixel((x + 1, y + 1), COL[c]); pts.add((x + 1, y + 1))
    for (x, y) in list(pts):
        for dx, dy in ((1,0),(-1,0),(0,1),(0,-1)):
            q = (x + dx, y + dy)
            if q not in pts and 0 <= q[0] < im.width and 0 <= q[1] < im.height:
                im.putpixel(q, (0, 0, 0, 255))
    im.save(f'{OUT}/{name}.png')
print('ok')
