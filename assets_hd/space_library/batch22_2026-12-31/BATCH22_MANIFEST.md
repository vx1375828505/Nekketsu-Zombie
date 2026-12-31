# batch22_2026-12-31 清单

夸张搞笑反馈:主角pompadour朝右8张(hurt_face_squash/flatten/flyaway_spin/xeyes_stars/leanback/slip_fall/recoil_comic/victory_comic)+普通丧尸朝左8张(hurt_recoil/flatten/flyaway/head_spin/slip_fall/bite_miss/lifesteal_comic/knockdown_comic)共16张,深灰底原图+透明版,正常比例非Q版。来源:生图空间 id710-725。

## 产物
- hero/ 主角原图8 + zombie/ 丧尸原图8(竖图1152x2048,原图直出不压缩)
- transparent/hero/ + transparent/zombie/ 透明版16(原尺寸RGBA,连通域抠深灰底+2px羽化)
- contact_batch22.jpg(4行x4列) / queue.json / batch22_manifest.json

## 目检
{'ids': '710-725', 'audit': '16张逐格目检:夸张搞笑不正经到位(脸拍扁变形/拍扁/X眼星星鸟/飞出旋转/滑倒/咬空倒栽/吸血陶醉爱心),非一本正经,正常比例非Q版,主角朝右丧尸朝左,蓝黄外套短碎发白鞋与绿皮破衫棕裤赤脚对版,bad=[] dup_hashes={}', 'residuals': ['pompadour_leanback/victory_comic外套蓝黄面板互换(黄身蓝袖),与其余帧不一致待Dot定版或单张重生', 'pompadour_recoil_comic左右贴边(bbox x 0-1151)拼装注意裁切', 'pompadour_victory_comic枪为橙色玩具感且悬空,slip_fall枪蓝黄玩具感,拼装换枪械叠加图', '丧尸多张青边光晕(flatten/head_spin/knockdown较明显),游戏内查', '脚底锚点浮动,Codex按alpha_bbox归一', '真机未测,未拼装未合main未发版']}

## 残余
夸张反馈先行组(调查报告回来再补其余角色/动作);拼装归Codex;只美术不合main不发版

## 文件明细
|文件|尺寸|原图字节|透明字节|alpha%|bbox|脚底y|贴边|raw_sha256|
|---|---|---|---|---|---|---|---|---|
|pompadour_hurt_face_squash.webp|[1152, 2048]|350038|257224|41.35|[22, 159, 1132, 1917]|1917|{'left': False, 'right': False, 'top': False, 'bottom': False}|874b38006bb43eb2…|
|pompadour_flatten.webp|[1152, 2048]|340322|155004|22.8|[5, 746, 1145, 1587]|1587|{'left': False, 'right': False, 'top': False, 'bottom': False}|c892c06b6e155e45…|
|pompadour_flyaway_spin.webp|[1152, 2048]|285710|213240|31.26|[37, 296, 1093, 1805]|1805|{'left': False, 'right': False, 'top': False, 'bottom': False}|481badce84abf016…|
|pompadour_xeyes_stars.webp|[1152, 2048]|231314|156872|38.49|[193, 113, 976, 1968]|1968|{'left': False, 'right': False, 'top': False, 'bottom': False}|5c0f3d1c692fe84d…|
|pompadour_leanback.webp|[1152, 2048]|284444|213772|32.17|[52, 155, 1098, 1943]|1943|{'left': False, 'right': False, 'top': False, 'bottom': False}|574e1205b9f235da…|
|pompadour_slip_fall.webp|[1152, 2048]|261462|181206|22.85|[36, 406, 1113, 1411]|1411|{'left': False, 'right': False, 'top': False, 'bottom': False}|bf3c9451bee428f4…|
|pompadour_recoil_comic.webp|[1152, 2048]|305206|210654|31.85|[0, 463, 1151, 1703]|1703|{'left': True, 'right': True, 'top': False, 'bottom': False}|4c47475eb1076a26…|
|pompadour_victory_comic.webp|[1152, 2048]|300282|215936|33.09|[72, 128, 1104, 1720]|1720|{'left': False, 'right': False, 'top': False, 'bottom': False}|86eb22a54888d4a9…|
|zombie_hurt_recoil.webp|[1152, 2048]|329852|231594|33.15|[138, 366, 1107, 1886]|1886|{'left': False, 'right': False, 'top': False, 'bottom': False}|c265ad2169271418…|
|zombie_flatten.webp|[1152, 2048]|259476|129964|30.29|[6, 763, 1144, 1864]|1864|{'left': False, 'right': False, 'top': False, 'bottom': False}|69042fad5135dacd…|
|zombie_flyaway.webp|[1152, 2048]|277010|208270|25.14|[36, 456, 1147, 1608]|1608|{'left': False, 'right': False, 'top': False, 'bottom': False}|e676dd5fb505b16b…|
|zombie_head_spin.webp|[1152, 2048]|282670|201398|39.67|[76, 149, 1078, 1936]|1936|{'left': False, 'right': False, 'top': False, 'bottom': False}|c2d7445f1a50755c…|
|zombie_slip_fall.webp|[1152, 2048]|265566|136688|16.19|[24, 592, 1131, 1397]|1397|{'left': False, 'right': False, 'top': False, 'bottom': False}|c88cbbf805086503…|
|zombie_bite_miss.webp|[1152, 2048]|332334|239318|33.36|[53, 258, 1094, 1809]|1809|{'left': False, 'right': False, 'top': False, 'bottom': False}|829ffdcf351644e7…|
|zombie_lifesteal_comic.webp|[1152, 2048]|233506|152582|27.6|[126, 130, 996, 1944]|1944|{'left': False, 'right': False, 'top': False, 'bottom': False}|0ed4c10488d5ca8a…|
|zombie_knockdown_comic.webp|[1152, 2048]|267390|178540|26.95|[18, 364, 1136, 1552]|1552|{'left': False, 'right': False, 'top': False, 'bottom': False}|9d4b9bab61b4a14b…|
