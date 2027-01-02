# Batch7 美术清单（只美术不拼装）

生图空间 re-xie-sang-shi-sheng-tu-kong-jian，id 331-374，共44张，全部 done。空间现374张。
11角色 pompadour/fighter/sprinter/tank/bosozoku/kid/thunder_courier/thunder_fist/thunder_dash/thunder_guard/thunder_crow，各4加密姿势 walk_mid/run_mid/punch_mid/hurt_rebound。
原图 webp 未量化未降分辨率（1152x2048，逐张解码校验、sha256 与空间 blob etag 一致）；正常比例非Q版；深灰底。hero/ 为原图，transparent/ 为同尺寸透明PNG散帧，contact_batch7.jpg 为接触表（行=角色，列=walk_mid/run_mid/punch_mid/hurt_rebound）。
锚点：脚底图底中心；逻辑格 112x96，锚点 (48,80)（2x 锚点 (96,160)）。拼装时整画布等比缩放、勿裁切，alpha_bbox 见 batch7_manifest.json。
建议帧序/FPS：walk 12帧@18fps（walk_mid 置于过脚与接地之间）、run 16帧@24fps（run_mid 置于腾空前后）、punch 10帧@30fps（蓄力→punch_mid→命中→收招）、hurt 10帧@30fps（受击→hurt_rebound 回弹→站稳）；中间帧由拼装方骨点插值。详见 TRANSPARENT_FRAMES.md。
目检：44张无坏图；个别速度线/尘土/汗滴为原图元素，抠图保留。fighter 与 thunder_fist 同红道服，靠发型/裤色区分。仍缺：其余动作加密、分页图集、逐动作预览，待 Dot/Codex 验收。
版权：空间原创生成，未提取参考包素材。

| id | 角色 | 动作 | 原图 | 透明散帧 | 尺寸 | 原图字节 | alpha覆盖% |
|---|---|---|---|---|---|---|---|
| 331 | pompadour | walk_mid | hero/pompadour_walk_mid.webp | transparent/pompadour_walk_mid.png | 1152x2048 | 258550 | 33.66 |
| 332 | pompadour | run_mid | hero/pompadour_run_mid.webp | transparent/pompadour_run_mid.png | 1152x2048 | 294486 | 34.64 |
| 341 | pompadour | punch_mid | hero/pompadour_punch_mid.webp | transparent/pompadour_punch_mid.png | 1152x2048 | 306492 | 36.41 |
| 336 | pompadour | hurt_rebound | hero/pompadour_hurt_rebound.webp | transparent/pompadour_hurt_rebound.png | 1152x2048 | 241046 | 30.47 |
| 340 | fighter | walk_mid | hero/fighter_walk_mid.webp | transparent/fighter_walk_mid.png | 1152x2048 | 281698 | 36.15 |
| 333 | fighter | run_mid | hero/fighter_run_mid.webp | transparent/fighter_run_mid.png | 1152x2048 | 259952 | 21.99 |
| 334 | fighter | punch_mid | hero/fighter_punch_mid.webp | transparent/fighter_punch_mid.png | 1152x2048 | 252360 | 33.93 |
| 337 | fighter | hurt_rebound | hero/fighter_hurt_rebound.webp | transparent/fighter_hurt_rebound.png | 1152x2048 | 247728 | 33.12 |
| 342 | sprinter | walk_mid | hero/sprinter_walk_mid.webp | transparent/sprinter_walk_mid.png | 1152x2048 | 276144 | 35.11 |
| 335 | sprinter | run_mid | hero/sprinter_run_mid.webp | transparent/sprinter_run_mid.png | 1152x2048 | 256988 | 27.57 |
| 343 | sprinter | punch_mid | hero/sprinter_punch_mid.webp | transparent/sprinter_punch_mid.png | 1152x2048 | 266506 | 32.81 |
| 339 | sprinter | hurt_rebound | hero/sprinter_hurt_rebound.webp | transparent/sprinter_hurt_rebound.png | 1152x2048 | 296364 | 34.02 |
| 338 | tank | walk_mid | hero/tank_walk_mid.webp | transparent/tank_walk_mid.png | 1152x2048 | 309236 | 35.91 |
| 348 | tank | run_mid | hero/tank_run_mid.webp | transparent/tank_run_mid.png | 1152x2048 | 238082 | 26.97 |
| 344 | tank | punch_mid | hero/tank_punch_mid.webp | transparent/tank_punch_mid.png | 1152x2048 | 274898 | 35.09 |
| 351 | tank | hurt_rebound | hero/tank_hurt_rebound.webp | transparent/tank_hurt_rebound.png | 1152x2048 | 294872 | 32.74 |
| 347 | bosozoku | walk_mid | hero/bosozoku_walk_mid.webp | transparent/bosozoku_walk_mid.png | 1152x2048 | 285022 | 38.06 |
| 352 | bosozoku | run_mid | hero/bosozoku_run_mid.webp | transparent/bosozoku_run_mid.png | 1152x2048 | 267938 | 29.19 |
| 358 | bosozoku | punch_mid | hero/bosozoku_punch_mid.webp | transparent/bosozoku_punch_mid.png | 1152x2048 | 300918 | 37.07 |
| 346 | bosozoku | hurt_rebound | hero/bosozoku_hurt_rebound.webp | transparent/bosozoku_hurt_rebound.png | 1152x2048 | 240230 | 28.55 |
| 350 | kid | walk_mid | hero/kid_walk_mid.webp | transparent/kid_walk_mid.png | 1152x2048 | 281922 | 31.32 |
| 349 | kid | run_mid | hero/kid_run_mid.webp | transparent/kid_run_mid.png | 1152x2048 | 276648 | 26.26 |
| 345 | kid | punch_mid | hero/kid_punch_mid.webp | transparent/kid_punch_mid.png | 1152x2048 | 294264 | 34.19 |
| 353 | kid | hurt_rebound | hero/kid_hurt_rebound.webp | transparent/kid_hurt_rebound.png | 1152x2048 | 313870 | 35.91 |
| 359 | thunder_courier | walk_mid | hero/thunder_courier_walk_mid.webp | transparent/thunder_courier_walk_mid.png | 1152x2048 | 316512 | 40.32 |
| 357 | thunder_courier | run_mid | hero/thunder_courier_run_mid.webp | transparent/thunder_courier_run_mid.png | 1152x2048 | 244790 | 31.43 |
| 356 | thunder_courier | punch_mid | hero/thunder_courier_punch_mid.webp | transparent/thunder_courier_punch_mid.png | 1152x2048 | 306324 | 37.64 |
| 355 | thunder_courier | hurt_rebound | hero/thunder_courier_hurt_rebound.webp | transparent/thunder_courier_hurt_rebound.png | 1152x2048 | 331112 | 34.36 |
| 354 | thunder_fist | walk_mid | hero/thunder_fist_walk_mid.webp | transparent/thunder_fist_walk_mid.png | 1152x2048 | 253026 | 36.03 |
| 366 | thunder_fist | run_mid | hero/thunder_fist_run_mid.webp | transparent/thunder_fist_run_mid.png | 1152x2048 | 250216 | 26.84 |
| 367 | thunder_fist | punch_mid | hero/thunder_fist_punch_mid.webp | transparent/thunder_fist_punch_mid.png | 1152x2048 | 246324 | 27.88 |
| 362 | thunder_fist | hurt_rebound | hero/thunder_fist_hurt_rebound.webp | transparent/thunder_fist_hurt_rebound.png | 1152x2048 | 211322 | 28.07 |
| 360 | thunder_dash | walk_mid | hero/thunder_dash_walk_mid.webp | transparent/thunder_dash_walk_mid.png | 1152x2048 | 277812 | 35.7 |
| 361 | thunder_dash | run_mid | hero/thunder_dash_run_mid.webp | transparent/thunder_dash_run_mid.png | 1152x2048 | 299732 | 29.24 |
| 363 | thunder_dash | punch_mid | hero/thunder_dash_punch_mid.webp | transparent/thunder_dash_punch_mid.png | 1152x2048 | 278380 | 35.21 |
| 365 | thunder_dash | hurt_rebound | hero/thunder_dash_hurt_rebound.webp | transparent/thunder_dash_hurt_rebound.png | 1152x2048 | 356840 | 28.5 |
| 374 | thunder_guard | walk_mid | hero/thunder_guard_walk_mid.webp | transparent/thunder_guard_walk_mid.png | 1152x2048 | 234130 | 35.82 |
| 364 | thunder_guard | run_mid | hero/thunder_guard_run_mid.webp | transparent/thunder_guard_run_mid.png | 1152x2048 | 277336 | 34.06 |
| 371 | thunder_guard | punch_mid | hero/thunder_guard_punch_mid.webp | transparent/thunder_guard_punch_mid.png | 1152x2048 | 316644 | 36.58 |
| 368 | thunder_guard | hurt_rebound | hero/thunder_guard_hurt_rebound.webp | transparent/thunder_guard_hurt_rebound.png | 1152x2048 | 356554 | 40.4 |
| 373 | thunder_crow | walk_mid | hero/thunder_crow_walk_mid.webp | transparent/thunder_crow_walk_mid.png | 1152x2048 | 261296 | 34.94 |
| 369 | thunder_crow | run_mid | hero/thunder_crow_run_mid.webp | transparent/thunder_crow_run_mid.png | 1152x2048 | 198976 | 20.63 |
| 372 | thunder_crow | punch_mid | hero/thunder_crow_punch_mid.webp | transparent/thunder_crow_punch_mid.png | 1152x2048 | 252848 | 33.11 |
| 370 | thunder_crow | hurt_rebound | hero/thunder_crow_hurt_rebound.webp | transparent/thunder_crow_hurt_rebound.png | 1152x2048 | 232980 | 33.0 |
