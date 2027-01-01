# batch30 Codex #951/#953 缺图补齐（2027-01-01）

78张，4个热血生图空间并行（AI娘空间未用，避免风格污染），原图直出+透明版（weather_variant整幅不抠），逐格目检，8张定点重生。只美术，未拼装/未改生产代码/未合main/未发版。上传≠验收，待Dot/Codex游戏内验收。

## 对 #951
- thunder_crow_kick_mid2_v2：右脚完整鞋尖、远离边缘。
- thunder_courier/thunder_crow walk_opp（对侧接地）+walk_cross（交叉过渡）各2帧，补同侧迈步缺口。
- fighter/kid/pompadour walkseq1-4 同设定走路序列：fighter短发无头带红道服黑裤赤脚；kid纸箱盔甲+红披风+棕背包同现；pompadour短碎发蓝身黄袖黑内搭深蓝裤白鞋。
- 受击统一 hurt_unify+knockdown_unify：pompadour深蓝裤、sprinter深棕发、tank灰甲+深灰甲裤、kid儿童比例纸箱甲、thunder_guard深蓝工装裤、thunder_crow长袖到腕，完整边界无贴边。
- 其余角色已过审动作顺序/脚点/独立帧路径：batch13-21各角色20动作中间帧（assets_hd/space_library/batch13_2026-12-30/ 至 batch21_2026-12-31/，transparent/hero/<角色>_<动作>.webp），batch22-24搞笑反馈，清单各批BATCH*_MANIFEST.md含bbox/foot_gap，拼装按alpha_bbox归一脚点。
- 续章地铁/医院/港口分层：本批scene/subway_*、hospital_*、harbor_*（far/mid/near_occlusion/road/weather_variant）；既有全景续章包与#35基准图路径见PR#35 art_references/gemini_noncombat/。

## 对 #953
- batch25主角：clutch/fly_back/spin_air黑内搭统一、stumble去飘带、land_flat横躺拍扁正常比例、getup_dizzy深蓝裤（*_v2）。
- batch26：bomber_fb1/fb4/fb5完整手脚倒地朝向、ordinary_fb4去盘状底无左截（*_v2）。
- batch27孤立透明件：road_skid_dust/signboard_drop/weather_rain_leaf各01-04、tire_bounce01-03去背景、trash_lid_spin_02单盖无多余圆盘（*_v2，transparent/scene/）。
- 七关：city2/city1/factory/city3补near_occlusion+weather_variant（far/mid/road已有batch29_2027-01-01/raw/batch29_<关>_far|mid|road.webp）；subway/hospital/harbor全套far/mid/near_occlusion/road/weather_variant。

## 残余（自审）
- kid_walkseq2/4重生后主体偏小，与seq1/3尺度跳变，拼装须按alpha_bbox归一或Dot判重生。
- 场景分层多为半幅/整幅生成图而非真孤立单件，near_occlusion含上半场景、透明版边缘白 fringe；weather_variant偏黄昏湿路面非苍白雨景。交Codex/Dot判裁切/抠图/整幅使用，无缝拼接未验证。
- weather_rain_leaf_01-03雨线触边（叠加件可接受）；tire/trash_lid带霓虹描边。
- tank受击偏战术甲感；各角色跨批服装细节仍待Dot定版。
