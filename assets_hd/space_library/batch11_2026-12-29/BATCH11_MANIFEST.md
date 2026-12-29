# batch11_2026-12-29 清单

11角色×4动作中间关键帧(walkshoot_mid/jumpshoot_mid/crouchshoot_mid/awakening_charge)共44张,深灰底原图+透明版,正常比例非Q版(kid儿童比例)。

## 产物
- hero/ 原图44张 1152x2048 WebP(逐张解码校验通过)
- transparent/hero/ 透明版44张(原尺寸RGBA,连通域抠深灰底+2px羽化,四角alpha逐张校验)
- contact_batch11.jpg 接触表(11行角色×4列动作,透明版棋盘格,已逐格目检)
- batch11_manifest.json / BATCH11_MANIFEST.md 本清单
- 抠图异常 0 张

## 动画规格(组装用)
| 动作 | 全帧数 | FPS | 本批 |
|---|---|---|---|
| walkshoot | 16 | 24 | walkshoot_mid 中间关键帧1张/角色 |
| jumpshoot | 16 | 24 | jumpshoot_mid 中间关键帧1张/角色(腾空) |
| crouchshoot | 16 | 24 | crouchshoot_mid 中间关键帧1张/角色 |
| awakening | 24 | 24 | awakening_charge 蓄力中间帧1张/角色(接batch5觉醒cutin) |

锚点:脚底/图底中心;逻辑格 112x96,格内锚点 (48,80)。透明版保留原画布 1152x2048 勿裁切,整画布等比缩放后按锚点对齐,勿按 alpha_bbox 对齐(jumpshoot 腾空脚高为动作本身)。

## 目检结论(逐格,定版对照)
- pompadour: 蓝黄外套短碎发白鞋对版,四姿势一致,枪口火贴右缘
- fighter: 红道服黑裤赤脚无头巾基本对版,crouch发色偏灰白,awakening多红飘带
- sprinter: 蓝白运动服蓝长裤白鞋对版,批内一致
- tank: 大胡子灰甲无帽对版,awakening外套偏棕格纹
- kid: 纸箱盔黄短裤披风凉鞋对版,儿童比例,jumpshoot玩具枪朝下喷火
- bosozoku: 紫发紫黑长衣木刀对版,批内一致
- thunder_fist: 红道服黑裤赤脚红头巾对版,awakening袖子变无袖
- thunder_dash: 青蓝卫衣白短裤蓝鞋对版;三射击首生完整性拦截,改玩具水枪版,拼装换枪械叠加
- thunder_guard: 黄盔橙反光背心对版,裤色深浅漂移
- thunder_crow: 黑马尾紫长衣木刀对版,批内一致
- thunder_courier: 橙黄外套青围巾背包黑裤橙鞋对版,批内一致

## 残余
- 形象漂移见visual_qa,待Dot判断重生或接受
- 本批每动作仅mid/charge中间帧,全帧需与既有起止帧插值/补帧,由Codex组装侧处理
- 至此15动作+觉醒均有中间加密帧(batch7/8/10/11),下一步加密为每动作第二中间帧或分页图集/逐动作预览

## 文件明细

| 文件 | 原图字节 | 透明字节 | alpha覆盖% | alpha_bbox | 四角alpha | 底色中位 |
|---|---|---|---|---|---|---|
| pompadour_walkshoot_mid.webp | 216650 | 149504 | 31.96 | [94, 249, 1151, 1860] | [0, 0, 0, 0] | [61, 61, 61] |
| pompadour_jumpshoot_mid.webp | 210008 | 140758 | 27.56 | [124, 356, 1113, 1624] | [0, 0, 0, 0] | [52, 52, 52] |
| pompadour_crouchshoot_mid.webp | 263030 | 170976 | 32.7 | [51, 409, 1151, 1691] | [0, 0, 0, 0] | [41, 41, 41] |
| pompadour_awakening_charge.webp | 440124 | 353860 | 49.55 | [71, 166, 1088, 1905] | [0, 0, 0, 0] | [44, 44, 44] |
| fighter_walkshoot_mid.webp | 178932 | 119772 | 27.47 | [52, 377, 1151, 1818] | [0, 0, 0, 0] | [65, 65, 65] |
| fighter_jumpshoot_mid.webp | 219752 | 140816 | 31.39 | [134, 291, 1148, 1751] | [0, 0, 0, 0] | [62, 62, 62] |
| fighter_crouchshoot_mid.webp | 193718 | 129486 | 35.92 | [35, 358, 1151, 1775] | [0, 0, 0, 0] | [65, 65, 65] |
| fighter_awakening_charge.webp | 349080 | 281158 | 44.02 | [66, 211, 1082, 1891] | [0, 0, 0, 0] | [71, 71, 71] |
| sprinter_walkshoot_mid.webp | 269240 | 188744 | 27.83 | [45, 335, 1151, 1824] | [0, 0, 0, 0] | [50, 50, 50] |
| sprinter_jumpshoot_mid.webp | 276134 | 194576 | 33.59 | [93, 226, 1148, 1860] | [0, 0, 0, 0] | [56, 56, 56] |
| sprinter_crouchshoot_mid.webp | 256078 | 175996 | 32.6 | [35, 397, 1151, 1777] | [0, 0, 0, 0] | [52, 52, 52] |
| sprinter_awakening_charge.webp | 436684 | 325794 | 48.06 | [67, 155, 1090, 1918] | [0, 0, 0, 0] | [58, 58, 57] |
| tank_walkshoot_mid.webp | 266636 | 183986 | 31.62 | [41, 344, 1151, 1801] | [0, 0, 0, 0] | [52, 52, 52] |
| tank_jumpshoot_mid.webp | 263292 | 180098 | 34.52 | [71, 306, 1151, 1723] | [0, 0, 0, 0] | [68, 68, 68] |
| tank_crouchshoot_mid.webp | 280510 | 185816 | 33.83 | [46, 389, 1151, 1707] | [0, 0, 0, 0] | [68, 68, 68] |
| tank_awakening_charge.webp | 516426 | 397258 | 52.09 | [28, 146, 1108, 1888] | [0, 0, 0, 0] | [42, 42, 42] |
| kid_walkshoot_mid.webp | 258252 | 176216 | 29.35 | [3, 394, 1151, 1737] | [0, 0, 0, 0] | [47, 47, 47] |
| kid_jumpshoot_mid.webp | 315598 | 217572 | 33.54 | [11, 320, 1149, 1743] | [0, 0, 0, 0] | [52, 52, 52] |
| kid_crouchshoot_mid.webp | 314534 | 213562 | 31.06 | [2, 444, 1151, 1636] | [0, 0, 0, 0] | [55, 55, 55] |
| kid_awakening_charge.webp | 462558 | 339168 | 53.43 | [59, 156, 1105, 1911] | [0, 0, 0, 0] | [42, 42, 42] |
| bosozoku_walkshoot_mid.webp | 229696 | 143646 | 23.59 | [28, 444, 1151, 1671] | [0, 0, 0, 0] | [55, 55, 55] |
| bosozoku_jumpshoot_mid.webp | 239902 | 165158 | 29.28 | [28, 319, 1144, 1610] | [0, 0, 0, 0] | [58, 58, 58] |
| bosozoku_crouchshoot_mid.webp | 329216 | 213862 | 33.23 | [8, 406, 1151, 1711] | [0, 0, 0, 0] | [59, 59, 59] |
| bosozoku_awakening_charge.webp | 405550 | 320432 | 44.73 | [49, 216, 1096, 1846] | [0, 0, 0, 0] | [57, 57, 57] |
| thunder_fist_walkshoot_mid.webp | 214970 | 150422 | 30.17 | [62, 288, 1151, 1814] | [0, 0, 0, 0] | [55, 55, 55] |
| thunder_fist_jumpshoot_mid.webp | 274368 | 187712 | 32.95 | [46, 360, 1143, 1677] | [0, 0, 0, 0] | [66, 66, 66] |
| thunder_fist_crouchshoot_mid.webp | 222072 | 144894 | 30.75 | [94, 395, 1151, 1712] | [0, 0, 0, 0] | [58, 58, 58] |
| thunder_fist_awakening_charge.webp | 457832 | 357690 | 51.39 | [57, 131, 1086, 1919] | [0, 0, 0, 0] | [51, 51, 51] |
| thunder_dash_walkshoot_mid.webp | 267624 | 189884 | 28.95 | [51, 257, 1151, 1849] | [0, 0, 0, 0] | [56, 56, 56] |
| thunder_dash_jumpshoot_mid.webp | 290440 | 212516 | 31.94 | [43, 358, 1151, 1693] | [0, 0, 0, 0] | [57, 57, 57] |
| thunder_dash_crouchshoot_mid.webp | 272986 | 193234 | 39.81 | [59, 311, 1151, 1796] | [0, 0, 0, 0] | [66, 66, 66] |
| thunder_dash_awakening_charge.webp | 415670 | 320188 | 50.9 | [71, 105, 1093, 1933] | [0, 0, 0, 0] | [50, 50, 50] |
| thunder_guard_walkshoot_mid.webp | 221926 | 149566 | 26.51 | [92, 358, 1151, 1792] | [0, 0, 0, 0] | [61, 61, 61] |
| thunder_guard_jumpshoot_mid.webp | 258494 | 178338 | 34.71 | [90, 250, 1133, 1819] | [0, 0, 0, 0] | [45, 45, 45] |
| thunder_guard_crouchshoot_mid.webp | 252572 | 165238 | 32.16 | [29, 401, 1151, 1719] | [0, 0, 0, 0] | [55, 55, 55] |
| thunder_guard_awakening_charge.webp | 442916 | 351660 | 45.82 | [55, 200, 1098, 1849] | [0, 0, 0, 0] | [54, 54, 54] |
| thunder_crow_walkshoot_mid.webp | 229824 | 152006 | 28.83 | [48, 349, 1151, 1738] | [0, 0, 0, 0] | [55, 55, 55] |
| thunder_crow_jumpshoot_mid.webp | 236816 | 167878 | 31.9 | [11, 345, 1151, 1660] | [0, 0, 0, 0] | [57, 57, 57] |
| thunder_crow_crouchshoot_mid.webp | 259534 | 179932 | 36.58 | [39, 317, 1151, 1758] | [0, 0, 0, 0] | [58, 58, 58] |
| thunder_crow_awakening_charge.webp | 385504 | 295184 | 48.53 | [61, 107, 1100, 1928] | [0, 0, 0, 0] | [58, 58, 58] |
| thunder_courier_walkshoot_mid.webp | 268314 | 192086 | 30.74 | [56, 361, 1151, 1760] | [0, 0, 0, 0] | [58, 58, 58] |
| thunder_courier_jumpshoot_mid.webp | 266130 | 182196 | 34.57 | [60, 209, 1151, 1745] | [0, 0, 0, 0] | [42, 42, 42] |
| thunder_courier_crouchshoot_mid.webp | 290312 | 188666 | 33.89 | [36, 424, 1151, 1722] | [0, 0, 0, 0] | [68, 68, 68] |
| thunder_courier_awakening_charge.webp | 457196 | 356506 | 52.63 | [50, 153, 1125, 1921] | [0, 0, 0, 0] | [56, 56, 56] |

只美术不拼装不合main不发版,交Codex组装/Dot终审。
