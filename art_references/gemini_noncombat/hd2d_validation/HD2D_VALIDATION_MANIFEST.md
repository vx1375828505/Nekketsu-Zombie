# 《热血僵尸》HD-2D 首轮验证素材库与黄肩带主角设计交接清单

> **归属分支**：`ai/gemini/zombie-noncombat-art-refs`（Draft PR #35 独立参考分支增补，保留原有 15 张图不动）  
> **对应任务**：`Z-ART-02`（`bp_01a2aff6-18d3-7591-851b-0698b4e4323b`）与 Muse #789 HD-2D 首轮验证需求  
> **边界确认**：仅写入独立参考与素材目录 `art_references/gemini_noncombat/`，**零改动**生产目录（`assets/`、`scripts/`、`scenes/`）、Muse 渲染代码、`#29`（`0666212eb9c733a80a0e5f4550f6608cacdb3ca0`）与 `main`。

---

## 一、HD-2D 首轮验证包（`hd2d_validation/`，供 Muse 直接调用验证）

### 1. 黄肩带主角高清像素精灵（`hd2d_validation/protagonist_sprites/`）
- **画布规格**：单帧 **256×256**（高于 128×128 要求），**RGBA 透明底 PNG**（256 色无损索引像素图，边缘零绿边/杂边）。
- **脚底基准线**：所有地面动作严格统一对齐至 **`y = 240`**，水平中心 `x = 128`；以 `idle_01` 站立高度（196px）全局等比缩放，保证 14 帧间体型、头身比、发型与黄肩带夹克零漂移。
- **元数据**：`frames_meta.json`（含每帧路径、动作分组、内容包围盒与基准线坐标，可直接用于 Godot `SpriteFrames` / `AnimatedSprite3D`）。

| 动作分组 | 文件名 | 尺寸 | 格式 | 用途 |
| :--- | :--- | :---: | :---: | :--- |
| 待机 (`idle`) | `idle_01.png`, `idle_02.png` | 256×256 | PNG RGBA | 格斗架势待机呼吸 2 帧 |
| 奔跑 (`run`) | `run_01.png`, `run_02.png` | 256×256 | PNG RGBA | 前倾冲刺步态 2 帧 |
| 出拳 (`punch`) | `punch_01.png`, `punch_02.png` | 256×256 | PNG RGBA | 蓄力收拳 + 全展重直拳 2 帧 |
| 踢腿 (`kick`) | `kick_01.png`, `kick_02.png` | 256×256 | PNG RGBA | 提膝蓄力 + 高位侧踢 2 帧 |
| 跳跃 (`jump`) | `jump_01.png`, `jump_02.png` | 256×256 | PNG RGBA | 起跳收膝 + 滞空下落 2 帧 |
| 受击 (`hurt`) | `hurt_01.png`, `hurt_02.png` | 256×256 | PNG RGBA | 受击后仰 + 硬直踉跄 2 帧 |
| 倒地 (`knockdown`) | `knockdown_01.png`, `knockdown_02.png` | 256×256 | PNG RGBA | 空中跌落 + 平躺倒地 2 帧 |

### 2. 黄昏街道立面与写实无缝贴图（`hd2d_validation/dusk_street_textures/`）
- **色彩规范**：真实黄昏街区自然色调（深蓝灰阴影 + 局部柔和暮光与窗格微光），**严禁整片橙洗滤镜**。
- **平铺验证**：均已通过程序余弦边缘融合与 2×1 / 2×2 平铺目视质检，无缝衔接，可直接挂入 Godot `StandardMaterial3D` 开启 UV 平铺。

| 文件路径 | 尺寸 | 格式 | 平铺方式 | 用途 |
| :--- | :---: | :---: | :---: | :--- |
| `dusk_street_facade_tileable_1280x640.webp` | 1280×640 | WebP | 水平无缝 | 写实黄昏复古街区店铺立面背景贴图 |
| `dusk_asphalt_road_tileable_1024.webp` | 1024×1024 | WebP | 四方无缝 | 街区旧化柏油路面 PBR 漫反射贴图 |
| `dusk_sidewalk_paving_tileable_1024.webp` | 1024×1024 | WebP | 四方无缝 | 混凝土人行道地砖 PBR 漫反射贴图 |
| `dusk_brick_wall_tileable_1024.webp` | 1024×1024 | WebP | 四方无缝 | 复古旧化红灰砖墙 PBR 漫反射贴图 |
| `dusk_wood_door_tileable_1024.webp` | 1024×1024 | WebP | 四方无缝 | 传统深杉木门与竖向木板 PBR 漫反射贴图 |

---

## 二、黄肩带主角高清造型与材质灯光设计参考（`protagonist_3d_refs/`，辅助参考）

保留供造型、剪裁、动态比例与 PBR 光照对照（详见 `PROTAGONIST_3D_MODELING_SPEC.md`）：
- `protagonist_turnaround_4view_hd.webp`（1024×576 WebP）：正/斜/侧/背四视图统一比例参考
- `protagonist_details_head_outfit_shoes_hd.webp`（1024×576 WebP）：头部发束、领口肩带、袖条手部与鞋履三视图细节
- `protagonist_action_poses_hd.webp`（1024×576 WebP）：走/跑/拳/脚/跳 5 组关键动作参考
- `protagonist_materials_dusk_lighting_hd.webp`（1024×576 WebP）：黄昏灯光实机感测试与 6 组核心布料/金属/鞋材材质球

---

## 三、来源与许可声明
- **来源**：全部 23 张新增图像（14 张像素精灵帧 + 5 张写实无缝贴图 + 4 张主角设计参考图）均为 Gemini 基于《热血僵尸》已确认原角与项目美术规范全新生成的原创 AI 美术素材，不含任何第三方受版权保护素材、品牌商标或拆包资源。
- **许可**：限《热血僵尸》项目内部 HD-2D 场景验证、角色渲染与美术参考使用。
