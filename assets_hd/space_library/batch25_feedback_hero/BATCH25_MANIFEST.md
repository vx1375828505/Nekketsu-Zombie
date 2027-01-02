# batch25_feedback_hero 清单

P0样板:pompadour英雄受击8相位连续链(impact/clutch/stumble/fly_back/spin_air/land_flat/knockdown_bounce/getup_dizzy)。深灰底原图+透明版,正常比例非Q版,破功搞笑表情。来源:热血生图空间1 re-xie-sang-shi-sheng-tu-kong-jian id726-733。

## 产物
- hero/ 原图8张WebP未量化(5竖3横)
- transparent/hero/ 透明版8张(原尺寸RGBA,连通域抠深灰底+2px羽化)
- contact_batch25.jpg(4列x2行,按相位序)
- queue.json/batch25_manifest.json/BATCH25_MANIFEST.md

## 锚点
impact/clutch/stumble/getup_dizzy脚底图底中心;fly_back/spin_air/bounce身体中心(center_x/y);land_flat身体底中心;透明版原尺寸勿裁切,拼装按alpha_bbox归一化

## 目检
逐格目检 contact_batch25.jpg（4列x2行相位序，透明版棋盘底）2026-12-31：
总体：8帧同一短碎发（非高飞机头）+蓝身黄袖varsity外套红白领口袖口+深裤白鞋，正常比例非Q版（land_flat头身比略大除外），空手无枪；破功度达标、非一本正经帅哥版，每帧至少有星/汗/舌头/X眼/蚊香眼/方块咬牙之一；bad=[] dup_hash=[] edge_touch全False，四角alpha全0，无贴边裁切，抠图无明显灰底残块（接触表尺度）。
1 hurt_impact：头后仰、>_<眼、方块大嘴舌头侧吐、脸颊波纹、黄冲击星、单脚离地，破功最强，达标。
2 hurt_clutch：弓腰C形捂肚、方块咬牙腮帮鼓、汗滴、膝盖内扣，达标；内搭变白T（与1/3黑内搭不一致，漂移）。
3 hurt_stumble：双臂风车、双脚离地绊腿、瞪眼吐舌、汗，达标；左侧多一条蓝色飘带/围巾状物（形象锁无此件，漂移），内搭黑。
4 fly_back：身体轴线打横头左脚右、挤眼吐长舌、黄运动线+星，达标；内搭露白。
5 spin_air：腾空倒置头下脚上、蚊香眼吐舌、星环，达标；内搭白T。
6 land_flat：X眼吐舌抬头看镜头、双臂星形摊开、劈叉贴地+底部尘带，搞笑达标；但非拍扁压薄而是坐地劈叉，头身比明显大于其余帧（略Q），alpha覆盖50.6%为全批最高，尺度偏大，残余待判是否重生。
7 knockdown_bounce：倒U反弓头脚垂两端、蚊香眼张嘴、底部尘星，达标；主体尺度明显小于6（subject_w1198 vs 1900），拼装须按bbox归一化。
8 getup_dizzy：蚊香眼吐舌、星环、外套滑肩露黑背心、摇晃半起身非帅气恢复，达标；左腿裤子变灰白水洗色与右腿黑裤不一致（漂移），外套滑肩幅度大。
残余汇总：内搭黑/白交替（2/4/5白，1/3/6/8黑）；3蓝飘带多余件；6非拍扁+头大+尺度大；7尺度偏小；8单腿灰裤。相位连续性：受击向左退/横飞头左脚右/倒置/落地/起身链成立。样板够不够不正经待用户/Dot判，未擅自重生。

## 待验收
- 用户/Dot判样板够不够不正经再推广11角色+10敌人,勿先扩量
- Codex拼装:8相位时序+hitstop60-90ms+影子留地+定格0.4-1.2s(引擎侧);贴边/青边/封闭灰残块游戏内查
- 真机帧率/实机视觉未验

只美术不拼装不合main不发版;P0样板链,中间帧加密与开枪后坐/被扑倒/必杀pose为后续批次

## 文件明细
|id|空间名|文件|朝向|锚点|尺寸|原图字节|透明字节|alpha%|bbox|脚底gap|中心|四角|edge|原图sha|透明sha|
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
|726|batch25_pompadour_hurt_impact|hero/pompadour_hurt_impact.webp|portrait|feet_bottom_center|1152x2048|240126|162358|33.88|[39, 200, 1100, 1907]|140|569,1053|[0, 0, 0, 0]|-|7347339d64934359…|ea5a776455c8f02c…|
|727|batch25_pompadour_hurt_clutch|hero/pompadour_hurt_clutch.webp|portrait|feet_bottom_center|1152x2048|272786|185702|37.46|[99, 207, 1069, 1866]|181|584,1036|[0, 0, 0, 0]|-|c8e92ae398b61667…|1e5e619dd19a2be4…|
|728|batch25_pompadour_hurt_stumble|hero/pompadour_hurt_stumble.webp|portrait|feet_bottom_center|1152x2048|281120|208694|34.19|[47, 190, 1098, 1813]|234|572,1001|[0, 0, 0, 0]|-|b2027858a9eeb24b…|e4ed95468d74bc92…|
|729|batch25_pompadour_fly_back|hero/pompadour_fly_back.webp|landscape|body_center|2048x1152|249942|194430|28.68|[255, 100, 1891, 1073]|78|1073,586|[0, 0, 0, 0]|-|43fde5bb8e6a8885…|54d7b50b503f46ba…|
|730|batch25_pompadour_spin_air|hero/pompadour_spin_air.webp|portrait|body_center|1152x2048|282692|220614|32.07|[33, 308, 1121, 1680]|367|577,994|[0, 0, 0, 0]|-|82f1e53e919aa81f…|abd714ccecefbf92…|
|731|batch25_pompadour_land_flat|hero/pompadour_land_flat.webp|landscape|body_bottom_center|2048x1152|348320|256874|50.6|[85, 73, 1984, 1089]|62|1034,581|[0, 0, 0, 0]|-|b6c071b05c8046a1…|4ff7b799d87b7367…|
|732|batch25_pompadour_knockdown_bounce|hero/pompadour_knockdown_bounce.webp|landscape|body_center|2048x1152|227710|168784|24.29|[415, 55, 1612, 1103]|48|1013,579|[0, 0, 0, 0]|-|67ecc4c29cb0aab3…|b64556345cec2ba4…|
|733|batch25_pompadour_getup_dizzy|hero/pompadour_getup_dizzy.webp|portrait|feet_bottom_center|1152x2048|289336|218752|34.95|[25, 216, 1131, 1852]|195|578,1034|[0, 0, 0, 0]|-|438e065194dfeacb…|0c638034c3ef0fa7…|
