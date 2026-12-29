# batch9_2026-12-29 清单

生图空间 id419-429 共11张:立绘7(kid/thunder_fist/pompadour/thunder_dash/thunder_guard/thunder_crow/thunder_courier)+漂移重生shoot4(thunder_fist/kid/sprinter/fighter)。深灰底,正常比例非Q版(kid为儿童大头,见目检)。

## 产物
- raw/ 原图11张 1152x2048 WebP(逐张解码校验通过)
- portrait/ 立绘原图7张 *_portrait.webp(原样保留)
- avatar/ 头像7张 *_avatar.webp(头肩方形裁切,512x512)
- transparent/ 透明版11张(7立绘+4shoot,原尺寸RGBA,连通域抠深灰底+2px羽化,四角alpha=0校验)
- contact_batch9.jpg 接触表(透明版棋盘格)
- 抠图异常 0 张

## 目检结论(逐格)
- 419_kid_portrait: 纸箱头盔+黄短裤对版;儿童大头比例偏Q(非成人正常比例),白球鞋
- 420_thunder_fist_shoot: 黑裤+赤脚对版,红道服红刺猬头,霰弹枪开火
- 421_thunder_fist_portrait: 黑裤+赤脚对版,红道服红刺猬头举拳
- 422_pompadour_portrait: 飞机头+蓝黄棒球服+背步枪,正常比例
- 423_kid_shoot: 纸箱头盔+黄短裤对版;但棕靴(立绘白球鞋)+黄披风(立绘米白披风),体型更矮壮偏Q,与立绘有差
- 424_thunder_dash_portrait: 青卫衣白短裤蓝鞋持手枪奔跑姿,正常比例
- 425_sprinter_shoot: 蓝长裤(蓝运动服)+深色发对版,白鞋持步枪
- 426_thunder_guard_portrait: 黄安全帽橙反光背心扛管,壮汉正常比例
- 427_thunder_crow_portrait: 黑长马尾紫长外套持木刀/扫帚状武器,正常比例
- 428_fighter_shoot: 赤脚+红道服+短发对版,黑裤,霰弹枪开火
- 429_thunder_courier_portrait: 黄外套大背包绿围巾持手枪,正常比例

## 文件明细

| 空间id | 文件 | 尺寸 | 透明字节 | alpha覆盖% | alpha_bbox | 四角alpha |
|---|---|---|---|---|---|---|
| 419 | transparent/kid_portrait.webp | 1152x2048 | 287056 | 46.59 | [37, 171, 1115, 1897] | [0, 0, 0, 0] |
| 420 | transparent/thunder_fist_shoot.webp | 1152x2048 | 171854 | 31.77 | [74, 283, 1151, 1830] | [0, 0, 0, 0] |
| 421 | transparent/thunder_fist_portrait.webp | 1152x2048 | 185274 | 36.31 | [230, 55, 1015, 2007] | [0, 0, 0, 0] |
| 422 | transparent/pompadour_portrait.webp | 1152x2048 | 231910 | 40.09 | [189, 83, 978, 1990] | [0, 0, 0, 0] |
| 423 | transparent/kid_shoot.webp | 1152x2048 | 132900 | 24.44 | [43, 834, 1151, 1915] | [0, 0, 0, 0] |
| 424 | transparent/thunder_dash_portrait.webp | 1152x2048 | 164570 | 28.78 | [46, 212, 1126, 1914] | [0, 0, 0, 0] |
| 425 | transparent/sprinter_shoot.webp | 1152x2048 | 153828 | 26.61 | [202, 361, 1151, 1862] | [0, 0, 0, 0] |
| 426 | transparent/thunder_guard_portrait.webp | 1152x2048 | 206732 | 49.44 | [47, 126, 1107, 1965] | [0, 0, 0, 0] |
| 427 | transparent/thunder_crow_portrait.webp | 1152x2048 | 207714 | 40.95 | [133, 71, 973, 2004] | [0, 0, 0, 0] |
| 428 | transparent/fighter_shoot.webp | 1152x2048 | 178794 | 33.16 | [91, 332, 1151, 1890] | [0, 0, 0, 0] |
| 429 | transparent/thunder_courier_portrait.webp | 1152x2048 | 248996 | 41.72 | [72, 96, 1091, 1980] | [0, 0, 0, 0] |

| 头像 | 裁切框 | 尺寸 | 字节 |
|---|---|---|---|
| avatar/kid_avatar.webp | [180, 120, 930, 870] | 512x512 | 65530 |
| avatar/thunder_fist_avatar.webp | [380, 130, 1030, 780] | 512x512 | 51276 |
| avatar/pompadour_avatar.webp | [430, 20, 1080, 670] | 512x512 | 50268 |
| avatar/thunder_dash_avatar.webp | [400, 160, 1050, 810] | 512x512 | 44136 |
| avatar/thunder_guard_avatar.webp | [400, 100, 1050, 750] | 512x512 | 52176 |
| avatar/thunder_crow_avatar.webp | [200, 110, 850, 760] | 512x512 | 50682 |
| avatar/thunder_courier_avatar.webp | [360, 110, 1010, 760] | 512x512 | 65072 |

残余:4张shoot枪口火光/水花触及画布右缘(alpha_bbox x_max=1151,原图即贴边,组装时注意);kid两张儿童大头偏Q且shoot版靴子/披风与立绘不一致,待Dot判断是否重生。

只美术不拼装不合main不发版,交Codex组装/Dot终审。锚点:整画布等比缩放勿裁切(透明版保留原画布)。
