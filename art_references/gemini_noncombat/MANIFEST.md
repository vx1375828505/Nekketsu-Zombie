# 《热血僵尸》Gemini 非战斗美术参考与 4 角色源图交接清单

- **任务来源**：群消息 `#752` / `#756` (`Z-REMAKE-01`) / `#757`（Dot 分配，遵循 `docs/REMAKE_ART_DIRECTION.md`）
- **独立分支**：`ai/gemini/zombie-noncombat-art-refs`（基于 `main` @ `0e54da5dc84b59af3cce14fbecbd2217a3dc2dc6`）
- **隔离声明**：本分支仅存放非战斗美术参考与交接源图，**未修改** `#29` (`ai/gemini/zombie-integration`)、**未修改**任何生产资源目录（`assets/`、`scripts/`、`scenes/`）、**未接入**战斗逐帧动画、**未重画**已保留的黄昏町中景店面与黄肩外套主角、**未碰**反重力与 Muse 分支。所有素材由 Muse 验收后决定是否接入。

---

## 一、`#29` 停写与历史上传状态核对

| 项目 | 状态 | 说明 |
|---|---|---|
| `ai/gemini/zombie-integration` (Draft PR #29) | **已停写并冻结** | 最终 HEAD：`0666212eb9c733a80a0e5f4550f6608cacdb3ca0`（CI Run `51788392865` 绿灯）。Muse 可安全基于该 SHA 开 `ai/muse/zombie-art-quality`。 |
| 已提交到 `#29` 的素材 | 保持原状未改 | `assets/backgrounds/{city4_25d,city1_25d,factory_25d}/`、`assets/characters/orig_pompadour/`（其中黄昏町中景与黄肩外套主角已获保留确认；`city1_25d/layer_2_mid.png` 与 `factory_25d/layer_0_sky.png` 损坏修复由 Muse 按 `Z-REMAKE-01` 处理）。 |
| 暂停前未提交的 4 位原创角色 | **未写入 `#29`** | `orig_fighter`（格斗家）、`orig_sprinter`（疾风跑者）、`orig_tank`（重装猛汉）、`orig_bosozoku`（暴走骑士）。原 20 行逐帧精灵表不再接入战斗，完整源图与姿势设计参考板已在本目录 `handoff_4chars/` 交接给 Muse 用于实时 3D/骨骼角色建模参考。 |
| 总线暂存区中断分片 | **已作废清理** | 暂停前中断的两条未合并分片上传（`b2-fgt-port`、`b2-fgt-cut`）未落盘、无残余文件。 |

---

## 二、目录与素材清单（尺寸、用途、来源与许可）

> **统一来源与授权声明**：以下全部 15 张图像均为本项目 2026-12-25 通过 Gemini 原创 AI 图像生成工具全新生成的原创美术参考资产，未提取、描摹或复用任何原作游戏截图、精灵或受版权保护素材，授权专用于 `vx1375828505/Nekketsu-Zombie`（《热血僵尸》）项目开发与重制。

### 1. 4 位原创角色源图与设计参考交接（`handoff_4chars/`）

> **重要提醒**：每张源图参考板汇总了该角色的原始概念立绘源图与两组 3×2 动作姿态参考图，仅供 Muse 制作实时渲染绑定模型/骨骼动画的造型、配色、体态与动作剪影参考，**禁止直接切图接入战斗逐帧动画**。

| 文件路径 | 稳定槽位 | 角色称呼（测试用） | 尺寸 | 格式 | 用途 | 来源与授权 |
|---|---|---|---|---|---|---|
| `handoff_4chars/orig_fighter_source_board.webp` | `fighter` | 格斗家 (`orig_fighter`) | 720×480 | WebP | 原始设计立绘 + 12 姿态参考板（红无袖道服、缠手绷带、红头带） | Gemini 原创生成；项目专属授权 |
| `handoff_4chars/orig_sprinter_source_board.webp` | `sprinter` | 疾风跑者 (`orig_sprinter`) | 720×480 | WebP | 原始设计立绘 + 12 姿态参考板（蓝白荧光绿运动风衣、护目镜、露指手套） | Gemini 原创生成；项目专属授权 |
| `handoff_4chars/orig_tank_source_board.webp` | `tank` | 重装猛汉 (`orig_tank`) | 720×480 | WebP | 原始设计立绘 + 12 姿态参考板（军绿无袖重装背心、白背心、重型露指拳套） | Gemini 原创生成；项目专属授权 |
| `handoff_4chars/orig_bosozoku_source_board.webp` | `bosozoku` | 暴走骑士 (`orig_bosozoku`) | 720×480 | WebP | 原始设计立绘 + 12 姿态参考板（银白背头、琥珀墨镜、黑金红翻领皮夹克、铆钉手套） | Gemini 原创生成；项目专属授权 |

### 2. 4 位角色高清非战斗选人立绘与头像（`hd_noncombat/portraits/`）

> 遵循 `Z-REMAKE-01` 与 `docs/REMAKE_ART_DIRECTION.md`：成熟 90 年代日式街机重制画风（硬朗线条 + 赛璐璐与厚涂结合光影，非幼态/非Q版），统一左上暖金黄昏轮廓光 + 右侧深靛蓝街景暗部补光，无文字无边框，可直接用于选人界面立绘、头像槽位、剧情对话与过场卡。

| 文件路径 | 稳定槽位 | 尺寸 | 格式 | 用途 | 来源与授权 |
|---|---|---|---|---|---|
| `hd_noncombat/portraits/orig_fighter_select_hd.webp` | `fighter` | 432×576 | WebP | 格斗家高清选人半身立绘（非战斗 UI） | Gemini 原创生成（基于 `orig_fighter` 源图）；项目专属授权 |
| `hd_noncombat/portraits/orig_fighter_avatar_256.webp` | `fighter` | 256×256 | WebP | 格斗家高清方形头像（选人槽/HUD/剧情） | 由同角色高清立绘精准裁切；项目专属授权 |
| `hd_noncombat/portraits/orig_sprinter_select_hd.webp` | `sprinter` | 432×576 | WebP | 疾风跑者高清选人半身立绘（非战斗 UI） | Gemini 原创生成（基于 `orig_sprinter` 源图）；项目专属授权 |
| `hd_noncombat/portraits/orig_sprinter_avatar_256.webp` | `sprinter` | 256×256 | WebP | 疾风跑者高清方形头像（选人槽/HUD/剧情） | 由同角色高清立绘精准裁切；项目专属授权 |
| `hd_noncombat/portraits/orig_tank_select_hd.webp` | `tank` | 432×576 | WebP | 重装猛汉高清选人半身立绘（非战斗 UI） | Gemini 原创生成（基于 `orig_tank` 源图）；项目专属授权 |
| `hd_noncombat/portraits/orig_tank_avatar_256.webp` | `tank` | 256×256 | WebP | 重装猛汉高清方形头像（选人槽/HUD/剧情） | 由同角色高清立绘精准裁切；项目专属授权 |
| `hd_noncombat/portraits/orig_bosozoku_select_hd.webp` | `bosozoku` | 432×576 | WebP | 暴走骑士高清选人半身立绘（非战斗 UI） | Gemini 原创生成（基于 `orig_bosozoku` 源图）；项目专属授权 |
| `hd_noncombat/portraits/orig_bosozoku_avatar_256.webp` | `bosozoku` | 256×256 | WebP | 暴走骑士高清方形头像（选人槽/HUD/剧情） | 由同角色高清立绘精准裁切；项目专属授权 |

### 3. 黄昏町环境道具贴图与材质参考（`hd_noncombat/env_props_materials/`）

> 严格对齐 `docs/REMAKE_ART_DIRECTION.md` 第 2 节（独立世界 1.00 路面、路缘砖缝水洼、斜俯视 2.5D 遮挡道具、摊灯受光与材质质感），**未重画**已保留的黄昏町店面中景。

| 文件路径 | 尺寸 | 格式 | 用途与内容明细 | 来源与授权 |
|---|---|---|---|---|
| `hd_noncombat/env_props_materials/dusk_road_materials_hd.webp` | 800×450 | WebP | **黄昏町独立路面材质参考（6 格）**：龟裂风化柏油路、人行道混凝土路缘与砖缝、日式黄色盲道砖、映出落日暖橙与靛蓝天光的雨水洼、磨损白色斑马线标线、路边金属排水井盖。供 1.00 路面层贴图/3D 预烘焙材质参考。 | Gemini 原创生成；项目专属授权 |
| `hd_noncombat/env_props_materials/dusk_street_props_hd.webp` | 896×504 | WebP | **黄昏町街头遮挡道具参考（8 件独立道具）**：暖光复古饮料自动售货机、红白反光锥桶、黄黑斜纹金属路障、木板果箱与胶带纸箱、旧绿金属垃圾桶与回收篮、停放通勤自行车、暖橙提灯式复古路灯杆、低矮钢管人行护栏。统一斜俯视 2.5D 透视与左上黄昏轮廓光。 | Gemini 原创生成；项目专属授权 |
| `hd_noncombat/env_props_materials/dusk_surface_lighting_materials_hd.webp` | 896×504 | WebP | **黄昏町建筑表面材质与光影色板（6 格）**：透出暖光的旧木拉门、微锈波纹金属卷帘门、潮湿带苔藓的矮巷水泥墙、砖墙暖钨丝壁灯光晕衰减、映出夕阳与青暮反光的店面玻璃、镀锌电线杆与架空线束。供 3D 预烘焙与 Godot 灯光材质参考（不重画已保留店面）。 | Gemini 原创生成；项目专属授权 |
