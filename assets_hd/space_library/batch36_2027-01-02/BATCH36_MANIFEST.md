# batch36 热血派发1031定点补齐（2027-01-02）

8张原图(raw/)+透明版(transparent/ WebP+PNG)+接触表。只美术，未拼装未改生产代码未合main未发版，上传≠验收。锚点：alpha_bbox底边=脚底锚、中心x=锚x。

构成：kid_walk_pass_leftsupport/rightsupport（支撑腿垂直、另一脚从下方经过的过渡帧，回应Codex群1023，勿与同侧帧混用，帧序建议 seq1右前→pass_rightsupport→seq3左前→pass_leftsupport 循环，待Codex逐帧验脚）+thunder_fist/sprinter/bosozoku/thunder_crow/tank残余v3/v2+subway_far_opaque（回应1023 far路径，far用raw不透明底图，transparent版勿用）。

自审：kid两帧身份锁一致、支撑腿近垂直摆动腿膝弯在身下，待Codex游戏内验；bosozoku黑外套、thunder_crow深紫外套已修；sprinter仍灰发、thunder_fist裤仍白、tank白裤白靴灰须未清（定点重生候选，勿冒充过关）；subway_far为青色拱门远景，是否同机位待Codex叠图判。

| name | size | cov% | alpha_bbox | subject_h | foot_y | anchor_x | anchor_y | edge | sha256 |
|---|---|---|---|---|---|---|---|---|---|
| bosozoku_fb_clutch_v3 | [1152, 2048] | 38.6 | [69, 176, 1087, 1910] | 1735 | 1910 | 0.5017 | 0.9326 | - | cbeed6dbb34b9eec |
| kid_walk_pass_leftsupport | [1152, 2048] | 29.59 | [57, 289, 1079, 1817] | 1529 | 1817 | 0.4931 | 0.8872 | - | 681b658afdf7a6bf |
| kid_walk_pass_rightsupport | [1152, 2048] | 28.23 | [45, 271, 1086, 1794] | 1524 | 1794 | 0.4909 | 0.876 | - | 3152ca0a138f3526 |
| sprinter_fb_clutch_v3 | [1152, 2048] | 32.38 | [179, 185, 1016, 1925] | 1741 | 1925 | 0.5187 | 0.9399 | - | 19e7a3c599057f36 |
| subway_far_opaque | [2048, 1152] | 40.6 | [0, 0, 2047, 1151] | 1152 | 1151 | 0.4998 | 0.9991 | LTRB | ae3bf92eb93a2679 |
| tank_fb_getup_v3 | [1152, 2048] | 24.11 | [68, 314, 1068, 1773] | 1460 | 1773 | 0.4931 | 0.8657 | - | 95a6fe1368175b1a |
| thunder_crow_fb_getup_v2 | [1152, 2048] | 38.02 | [58, 309, 1095, 1744] | 1436 | 1744 | 0.5004 | 0.8516 | - | e0b8333700202185 |
| thunder_fist_fb_getup_v3 | [1152, 2048] | 29.93 | [77, 339, 1062, 1780] | 1442 | 1780 | 0.4944 | 0.8691 | - | 0ef6b928a2f563b9 |
