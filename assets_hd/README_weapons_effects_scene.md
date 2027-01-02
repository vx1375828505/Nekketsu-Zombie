# assets_hd 枪械/特效/场景（任务C）
- weapons/ 7把高清叠加图（pistol/machine_gun/shotgun/grenade/flamer/rocket/laser），朝右透明底，原生高分辨率、最近邻采样不糊。
- index.json 每把含 size、grip（握把锚点）、fore_grip（前握把）、muzzle（枪口）像素+归一化坐标；手雷 muzzle 为 null。
- effects/ 枪口火光4帧、血液4帧、爆炸4帧（512x384中心锚点）、喷火4帧（640x320左锚点）、激光束1帧（640x256左锚点可横向拉伸）。
- scene/ 沥青地面、店铺立面、人行道各一张原图 + _seamless 镜像平铺版（立面横向无缝，地面/人行道双向无缝）。
- 引擎导入：Filter 关闭 / Nearest，Mipmaps 按需；叠加时以 grip 对齐手部握枪点、muzzle 出弹与枪口火光。
