# 《热血僵尸》HD-2D 样片美术包清单（Gemini 独立美术交付）

对应需求：Muse #801 HD-2D 样片清单（分支 `ai/gemini/zombie-noncombat-art-refs`，不改生产目录 `assets/`、`scripts/`、`scenes/`、不改 `#29`、不合 `main`）。

## 统一规格
- 角色/敌人单帧：`128×128` RGBA 透明底，脚底锚点 `[64, 120]`，统一朝右（引擎镜像朝左）。
- 视角与画风：侧视带轻微 3/4 视角，成熟街机像素风，统一像素密度，非 Q 版/方块风。
- 射击挂枪：主角 16 张射击帧全部为空手持枪姿态，`protagonist_hd2d_meta.json` 逐帧提供 `hand` 坐标；武器叠加图集 `weapons_overlay_meta.json` 提供 `grip` 与 `muzzle` 坐标，引擎将 `weapon.grip` 对齐帧 `hand` 即可挂载，子弹/火焰/光束从 `muzzle` 发射。

## 本次新增文件（`art_references/gemini_noncombat/hd2d_sample_pack/`）
1. `protagonist_hd2d_sheet.png`（`1024×896`，55 帧）+ `protagonist_hd2d_meta.json`
   - 动作清单：`idle`(4, 150ms)、`walk`(8, 95ms)、`run`(8, 75ms)、`jump`(4, 110ms)、`punch`(4, 80ms)、`kick`(4, 85ms)、`shoot_stand`(4, 90ms)、`shoot_walk`(8, 95ms)、`shoot_crouch`(2, 100ms)、`shoot_jump`(2, 110ms)、`hurt`(3, 110ms)、`down_getup`(4, 150ms)。
2. `zombie_normal_hd2d_sheet.png`（`1024×512`，28 帧）+ `zombie_normal_hd2d_meta.json`
   - 动作清单：`walk`(8, 115ms)、`bite`(4, 95ms)、`hurt`(4, 100ms)、`dodge`(2, 95ms)、`down`(3, 120ms)、`getup`(3, 140ms)、`death`(4, 140ms)。
3. `weapons_overlay_sheet.png`（`384×64`，6 格 `64×64`）+ `weapons_overlay_meta.json`
   - 6 把独立朝右武器：`pistol`、`machinegun`、`shotgun`、`flamethrower`、`rocket`、`laser`。
4. `dusk_town_facade_tileable_1024.webp`（`1024×1024`，水平无缝黄昏城镇建筑立面，冷暖层次分明、避免全屏橘红糊片）。

## 可直接复用的同分支现成贴图（`art_references/gemini_noncombat/hd2d_validation/dusk_street_textures/`）
- `dusk_asphalt_road_tileable_1024.webp`（柏油路面，1024 无缝）
- `dusk_brick_wall_tileable_1024.webp`（砖墙，1024 无缝）
- `dusk_sidewalk_paving_tileable_1024.webp`（人行道铺装，1024 无缝）
- `dusk_wood_door_tileable_1024.webp`（木门，1024 无缝）
- `dusk_street_facade_tileable_1280x640.webp`（街景立面备选，1280×640 水平无缝）
