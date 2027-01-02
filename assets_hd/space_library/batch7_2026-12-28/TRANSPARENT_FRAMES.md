# Batch7 透明散帧清单（transparent/）

44张透明PNG，与 hero/ 原图同名（.png）、同尺寸 1152x2048、RGBA alpha。抠图方法：按每图边框中位深灰底色做中性灰候选、仅去除与画布边缘连通的背景区（保护角色内部灰色衣物/盔甲），边缘2px中性灰羽化。原图未改动。
锚点：脚底图底中心（画布底边中点为地面参考，角色脚底接近图底）；逻辑格 112x96，锚点 (48,80)，2x 锚点 (96,160)。整画布等比缩放进逻辑格、勿裁切；每帧 alpha_bbox 与覆盖率见 batch7_manifest.json，拼装时可用 bbox 做逐帧微调但须保持锚点一致。
注意：速度线、尘土、汗滴、命中星芒为原图搞笑夸张元素，透明帧中保留；如拼装方不要，可按 alpha 连通域剔除小碎片。封闭区域内的深灰（如肢体围合处）可能残留小块，验收时留意。

## 每角色动作帧序建议

通用节奏：walk 12帧@18fps 循环；run 16帧@24fps 循环；punch 10帧@30fps 单次；hurt 10帧@30fps 单次。本批均为中间加密姿势（mid/rebound），插入既有关键帧之间，缺帧骨点插值。

| 角色 | walk 12@18 | run 16@24 | punch 10@30 | hurt 10@30 |
|---|---|---|---|---|
| pompadour | 接地→pompadour_walk_mid.png→过脚→接地（循环） | 接地→腾空→pompadour_run_mid.png→落地（循环） | 蓄力→pompadour_punch_mid.png→命中停顿→收招 | 受击后仰→pompadour_hurt_rebound.png→回弹站稳 |
| fighter | 接地→fighter_walk_mid.png→过脚→接地（循环） | 接地→腾空→fighter_run_mid.png→落地（循环） | 蓄力→fighter_punch_mid.png→命中停顿→收招 | 受击后仰→fighter_hurt_rebound.png→回弹站稳 |
| sprinter | 接地→sprinter_walk_mid.png→过脚→接地（循环） | 接地→腾空→sprinter_run_mid.png→落地（循环） | 蓄力→sprinter_punch_mid.png→命中停顿→收招 | 受击后仰→sprinter_hurt_rebound.png→回弹站稳 |
| tank | 接地→tank_walk_mid.png→过脚→接地（循环） | 接地→腾空→tank_run_mid.png→落地（循环） | 蓄力→tank_punch_mid.png→命中停顿→收招 | 受击后仰→tank_hurt_rebound.png→回弹站稳 |
| bosozoku | 接地→bosozoku_walk_mid.png→过脚→接地（循环） | 接地→腾空→bosozoku_run_mid.png→落地（循环） | 蓄力→bosozoku_punch_mid.png→命中停顿→收招 | 受击后仰→bosozoku_hurt_rebound.png→回弹站稳 |
| kid | 接地→kid_walk_mid.png→过脚→接地（循环） | 接地→腾空→kid_run_mid.png→落地（循环） | 蓄力→kid_punch_mid.png→命中停顿→收招 | 受击后仰→kid_hurt_rebound.png→回弹站稳 |
| thunder_courier | 接地→thunder_courier_walk_mid.png→过脚→接地（循环） | 接地→腾空→thunder_courier_run_mid.png→落地（循环） | 蓄力→thunder_courier_punch_mid.png→命中停顿→收招 | 受击后仰→thunder_courier_hurt_rebound.png→回弹站稳 |
| thunder_fist | 接地→thunder_fist_walk_mid.png→过脚→接地（循环） | 接地→腾空→thunder_fist_run_mid.png→落地（循环） | 蓄力→thunder_fist_punch_mid.png→命中停顿→收招 | 受击后仰→thunder_fist_hurt_rebound.png→回弹站稳 |
| thunder_dash | 接地→thunder_dash_walk_mid.png→过脚→接地（循环） | 接地→腾空→thunder_dash_run_mid.png→落地（循环） | 蓄力→thunder_dash_punch_mid.png→命中停顿→收招 | 受击后仰→thunder_dash_hurt_rebound.png→回弹站稳 |
| thunder_guard | 接地→thunder_guard_walk_mid.png→过脚→接地（循环） | 接地→腾空→thunder_guard_run_mid.png→落地（循环） | 蓄力→thunder_guard_punch_mid.png→命中停顿→收招 | 受击后仰→thunder_guard_hurt_rebound.png→回弹站稳 |
| thunder_crow | 接地→thunder_crow_walk_mid.png→过脚→接地（循环） | 接地→腾空→thunder_crow_run_mid.png→落地（循环） | 蓄力→thunder_crow_punch_mid.png→命中停顿→收招 | 受击后仰→thunder_crow_hurt_rebound.png→回弹站稳 |

## 文件清单

| id | 透明散帧 | 尺寸 | 字节 | alpha覆盖% | alpha_bbox |
|---|---|---|---|---|---|
| 331 | transparent/pompadour_walk_mid.png | 1152x2048 | 1156924 | 33.66 | [136, 147, 1061, 1888] |
| 332 | transparent/pompadour_run_mid.png | 1152x2048 | 1393372 | 34.64 | [55, 251, 1102, 1870] |
| 341 | transparent/pompadour_punch_mid.png | 1152x2048 | 1384105 | 36.41 | [33, 183, 1125, 1921] |
| 336 | transparent/pompadour_hurt_rebound.png | 1152x2048 | 1087416 | 30.47 | [162, 316, 1054, 1866] |
| 340 | transparent/fighter_walk_mid.png | 1152x2048 | 1308699 | 36.15 | [107, 159, 1049, 1916] |
| 333 | transparent/fighter_run_mid.png | 1152x2048 | 751236 | 21.99 | [0, 532, 1102, 1487] |
| 334 | transparent/fighter_punch_mid.png | 1152x2048 | 1114021 | 33.93 | [32, 264, 1128, 1834] |
| 337 | transparent/fighter_hurt_rebound.png | 1152x2048 | 1151750 | 33.12 | [49, 285, 1110, 1809] |
| 342 | transparent/sprinter_walk_mid.png | 1152x2048 | 1283794 | 35.11 | [67, 174, 1083, 1903] |
| 335 | transparent/sprinter_run_mid.png | 1152x2048 | 1179383 | 27.57 | [48, 394, 1132, 1754] |
| 343 | transparent/sprinter_punch_mid.png | 1152x2048 | 1214993 | 32.81 | [36, 244, 1129, 1844] |
| 339 | transparent/sprinter_hurt_rebound.png | 1152x2048 | 1423876 | 34.02 | [27, 275, 1087, 1923] |
| 338 | transparent/tank_walk_mid.png | 1152x2048 | 1385921 | 35.91 | [91, 210, 1053, 1874] |
| 348 | transparent/tank_run_mid.png | 1152x2048 | 983642 | 26.97 | [32, 491, 1120, 1589] |
| 344 | transparent/tank_punch_mid.png | 1152x2048 | 1227453 | 35.09 | [0, 349, 1151, 1773] |
| 351 | transparent/tank_hurt_rebound.png | 1152x2048 | 1334823 | 32.74 | [84, 314, 1057, 1774] |
| 347 | transparent/bosozoku_walk_mid.png | 1152x2048 | 1333799 | 38.06 | [0, 177, 1151, 1895] |
| 352 | transparent/bosozoku_run_mid.png | 1152x2048 | 1241345 | 29.19 | [0, 405, 1151, 1708] |
| 358 | transparent/bosozoku_punch_mid.png | 1152x2048 | 1398696 | 37.07 | [41, 208, 1129, 1854] |
| 346 | transparent/bosozoku_hurt_rebound.png | 1152x2048 | 1086808 | 28.55 | [23, 418, 1130, 1692] |
| 350 | transparent/kid_walk_mid.png | 1152x2048 | 1240841 | 31.32 | [26, 299, 1120, 1793] |
| 349 | transparent/kid_run_mid.png | 1152x2048 | 1180381 | 26.26 | [29, 409, 1126, 1609] |
| 345 | transparent/kid_punch_mid.png | 1152x2048 | 1413448 | 34.19 | [40, 281, 1122, 1831] |
| 353 | transparent/kid_hurt_rebound.png | 1152x2048 | 1466982 | 35.91 | [29, 272, 1121, 1862] |
| 359 | transparent/thunder_courier_walk_mid.png | 1152x2048 | 1526051 | 40.32 | [51, 237, 1100, 1845] |
| 357 | transparent/thunder_courier_run_mid.png | 1152x2048 | 1063491 | 31.43 | [39, 404, 1113, 1616] |
| 356 | transparent/thunder_courier_punch_mid.png | 1152x2048 | 1407816 | 37.64 | [26, 253, 1149, 1879] |
| 355 | transparent/thunder_courier_hurt_rebound.png | 1152x2048 | 1514922 | 34.36 | [26, 369, 1125, 1755] |
| 354 | transparent/thunder_fist_walk_mid.png | 1152x2048 | 1173044 | 36.03 | [32, 272, 1151, 1823] |
| 366 | transparent/thunder_fist_run_mid.png | 1152x2048 | 1072658 | 26.84 | [32, 456, 1151, 1556] |
| 367 | transparent/thunder_fist_punch_mid.png | 1152x2048 | 1126262 | 27.88 | [29, 410, 1120, 1718] |
| 362 | transparent/thunder_fist_hurt_rebound.png | 1152x2048 | 862697 | 28.07 | [17, 436, 1073, 1677] |
| 360 | transparent/thunder_dash_walk_mid.png | 1152x2048 | 1265065 | 35.7 | [75, 202, 1084, 1886] |
| 361 | transparent/thunder_dash_run_mid.png | 1152x2048 | 1358353 | 29.24 | [0, 420, 1098, 1701] |
| 363 | transparent/thunder_dash_punch_mid.png | 1152x2048 | 1315900 | 35.21 | [21, 263, 1143, 1820] |
| 365 | transparent/thunder_dash_hurt_rebound.png | 1152x2048 | 1277564 | 28.5 | [29, 495, 1138, 1627] |
| 374 | transparent/thunder_guard_walk_mid.png | 1152x2048 | 1071880 | 35.82 | [80, 282, 1151, 1813] |
| 364 | transparent/thunder_guard_run_mid.png | 1152x2048 | 1291348 | 34.06 | [13, 365, 1151, 1687] |
| 371 | transparent/thunder_guard_punch_mid.png | 1152x2048 | 1419176 | 36.58 | [30, 317, 1151, 1801] |
| 368 | transparent/thunder_guard_hurt_rebound.png | 1152x2048 | 1669215 | 40.4 | [15, 296, 1046, 1783] |
| 373 | transparent/thunder_crow_walk_mid.png | 1152x2048 | 1185570 | 34.94 | [61, 236, 1151, 1842] |
| 369 | transparent/thunder_crow_run_mid.png | 1152x2048 | 789812 | 20.63 | [20, 484, 1132, 1585] |
| 372 | transparent/thunder_crow_punch_mid.png | 1152x2048 | 1101057 | 33.11 | [49, 315, 1151, 1773] |
| 370 | transparent/thunder_crow_hurt_rebound.png | 1152x2048 | 1051153 | 33.0 | [29, 404, 1137, 1747] |
