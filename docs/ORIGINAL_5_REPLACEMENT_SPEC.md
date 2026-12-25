# 11 人正式版：旧 5 槽位原创替代规格、全仓映射与 APK 核实说明

> 制定依据：2026-12-24 思程拍板（总控 Dot 同步 `#670` / `#673`）——正式版保留 **11 人完整阵容**（不缩成 6 人）；现有原创 6 人保留，另外 5 个旧槽位制作完全原创替代角色、精灵帧与头像；**原作提取素材不进公开 APK，仓库历史原文件全部保留不删除**。

---

## 一、协作分工与硬性红线

1. **职责边界**：
   - **Codex（独立美术分支 `ai/codex/zombie-original-art`）**：按顺序先完成 `#670` 第一批（标题双主角立绘、7 把武器透明图层 + `weapons.json`、3 位 NPC 头像），再按本文为 5 个槽位先交**新角色设定 + 1 位完整样板（建议 `orig_pompadour`）**，复核通过后批量完成其余 4 位。**禁止直接修改 Gemini 代码、签名、版本号或删除旧档**。
   - **Gemini（集成草稿分支 `ai/gemini/zombie-integration`）**：负责全仓代码接线、旧存档兼容、通用安卓真机清单与 APK 实际包含项验证。未经复审不合并 `main`、不发版。
2. **原创性与范围约束**：
   - 5 位新角色须具备**完全原创身份、造型与视觉辨识度**，不得复刻任何商业游戏形象，也要与现有 6 位原创角色（`kid`、`thunder_courier/fist/dash/guard/crow`）在剪影和配色上明显区分。
   - 保留现有角色数量、职责定位、战斗数值与必杀/觉醒机制；**未确认的最终中文名或技能改动不自行扩大范围**（先以内部槽位 ID 对齐）。

---

## 二、5 位原创替代角色逐一美术规格（供 Codex 制作）

### 统一技术标准（对齐 `docs/CHARACTER_SPRITE_SPEC.md` 与 `scripts/sprite_sheet.gd`）

- **目标目录**：放入独立新目录 `assets/characters/orig_<slot>/`（**绝不覆盖**旧目录 `kunio/riki/sugata/gouda/onizuka`）。
- **每角色交付文件**：
  - `sheet.png`（必需）：透明底 PNG，单格 **64×64**，固定 **8 列（512 px）× 20 行（1280 px）**；脚底基准线 `y = 60`、身体中线 `x = 32`；一律**面朝右**；1 px 纯黑外描边，无半透明抗锯齿杂边，不画地面阴影；调色板建议 ≤ 16 色；**手里不画枪**（持枪帧仅画握枪手势，武器由代码按 `hand` 坐标叠加）。
  - `frames.json`（必需）：必须通过 `SpriteSheet.validate()`，包含 **8 个必需动作**（`idle` 2帧, `walk` 4帧, `punch` 3帧, `kick` 3帧, `jump` 2帧, `shoot` 2帧, `hurt` 2帧, `knockdown` 2帧）与 **12 个扩展动作**（`run` 4帧, `special` 3帧, `uppercut` 2帧, `jump_kick` 2帧, `crouch` 1帧, `walk_shoot` 4帧, `jump_shoot` 1帧, `crouch_shoot` 1帧, `carry` 2帧, `throw` 2帧, `grab` 2帧, `getup` 2帧），并准确填写 `body_height`、`hit_frame`、`hand`、`hold`、`release_frame`。
  - `portrait.png`（必需）：**128×128** 透明底像素头像（选人卡 / 对话框 / HUD）。
  - `cutin.png`（推荐）：**256×192** 透明底觉醒大招半身特写。
  - `sheet_p2.png`（可选）：与 `sheet.png` 同布局的 2P 换色版。

### 逐槽位量身需求表

| 内部槽位 ID（不改） | 目标目录 | 职责与战斗数值（保持不变） | 必杀 / 觉醒机制（保持不变） | 建议身高 (`body_height`) | 原创视觉区分方向（避开商业旧形象 & 现有 6 位原创） |
|---|---|---|---|---:|---|
| `pompadour`（**建议首做样板**） | `assets/characters/orig_pompadour/` | 均衡全能型（速1.0 / 攻1.0 / 血1.0 / 跳1.0 / 范围1.0，新手推荐） | `mach_kick`（前方扇形突进踢，15伤）/ `meteor`（金黄） | 52 px | 现有 `thunder_courier` 为橙色街头疾使；本位建议原创**亮金+藏青或白红配色**的街头运动/滑板青年形象，强调腿法利落剪影，不画旧校服/旧飞机头。 |
| `fighter` | `assets/characters/orig_fighter/` | 高攻连击型（速1.0 / 攻1.3 / 血0.85 / 跳1.0 / 范围1.1） | `mach_punch`（高速连拳，18伤）/ `emperor`（赤红） | 52 px | 现有 `thunder_fist` 为红色拳馆格斗家；本位建议原创**缠绷带街头拳手或靛蓝配赤红无袖武道格斗者**，强调双拳护具与出拳张力。 |
| `sprinter` | `assets/characters/orig_sprinter/` | 极速机动型（速1.4 / 攻0.85 / 血0.9 / 跳1.25 / 范围1.0） | `tornado_kick`（360°旋风踢，14伤）/ `tempest`（天蓝） | 50 px | 现有 `thunder_dash` 为蓝色跑酷少年、`kid` 为蓝黄纸箱英雄；本位建议原创**青绿/薄荷+白**的轻装疾走跑者或街舞轻盈剪影，突出高跳滞空感。 |
| `tank` | `assets/characters/orig_tank/` | 重装高血型（速0.75 / 攻1.1 / 血1.4 / 跳0.85 / 范围1.3） | `earthquake`（全屏震地，12伤）/ `quake`（橘金） | 56~58 px | 现有 `thunder_guard` 为橙色工地钢筋硬汉；本位建议原创**钢灰+琥珀黄或墨绿**的重型护肩/机修壮汉剪影，肩宽厚重，震地感强。 |
| `bosozoku` | `assets/characters/orig_bosozoku/` | 隐藏高攻高速型（速1.3 / 攻1.4 / 血0.7 / 跳1.15 / 范围1.0，第一章解锁） | `human_torpedo`（冲刺弹回搞笑旋转，8伤）/ `phantom`（暗紫） | 52 px | 现有 `thunder_crow` 为紫雷木刀夜鸦总长；本位建议原创**暗紫+银白**的夜间涂鸦/风衣街头客，动作带夸张滑稽反差，不复刻旧校霸。 |

---

## 三、全仓原创替换接线映射表（Gemini 统一接入）

素材到位后，Gemini 按下表一次性完成代码接线，彻底切断代码对旧目录的运行时引用：

| 模块 | 当前旧引用位置 | 替换目标（全部为原创/已授权） |
|---|---|---|
| 玩家默认场景 | `scenes/player.tscn:4`（`kunio/000.png`） | `res://assets/characters/orig_pompadour/portrait.png`（进入场景后由 `sheet_dir` 接管动画） |
| 标题页双主角 | `scenes/title.tscn:5-6`、`scripts/title.gd:55`（`kunio`、`riki`） | Codex `#670` 交付的 `assets/ui_v46/title_hero_left.png`、`title_hero_right.png` |
| 角色表与战斗动画 | `scripts/character_data.gd`（5 个旧槽位 `sprite`） | 保留原 5 个内部 ID，全部补充 `sheet_dir: "res://assets/characters/orig_<id>/"`，`sprite` 改为 `portrait.png`；`kid` 的 `sprite` 同步切为 `assets/characters/kid/portrait.png` |
| 选人界面头像 | `scripts/select.gd:27-33`（`AVATAR_TEX` 硬编码旧图） | 统一优先读取 `CharacterData` 中各角色的 `portrait.png`（消除硬编码旧路径） |
| 剧情对话头像 | `scripts/story_data.gd:26-33,40`（`PORTRAITS` 与 `NPC_PORTRAITS["黒雷"]`） | 5 位主角 + `kid` 全切 `portrait.png`；小雪/暴走族干部/白岳社长接入 Codex `#670` 新头像；`黒雷` 接入 `assets/characters/thunder_boss/portrait.png`（或 `orig_bosozoku/portrait.png`） |
| Boss / 精英 / 图鉴 | `scripts/skin_kit.gd:34`、`scripts/boss.gd:142`、`scripts/elite.gd:157`、`scripts/codex_panel.gd:18-19,152`（引用 `onizuka`） | `street_boss` 与 `bosozoku_leader` 接入仓库已有原创 `assets/characters/thunder_boss/`（29 行完整 Boss 动作表 + 头像） |
| 持枪叠加层 | `scripts/player.gd`（`aim_frames.gd` 衍生旧帧） | 接入 Codex `#670` 的 `assets/weapons/<id>.png` + `weapons.json` 与 `frames.json` 的 `hand` 握枪点，不再依赖 `aim_XX.png` |

### 旧存档 ID 兼容方案（零迁移、零丢失）

- `user://profile.json`（角色经验/等级、关卡最佳评价、无尽纪录、挑战、图鉴）与 `user://specials.json`（已购专属必杀书）**100% 保留原有 5 个内部 ID**（`pompadour`、`fighter`、`sprinter`、`tank`、`bosozoku`）及 6 个新 ID（`kid`、`thunder_courier`、`thunder_fist`、`thunder_dash`、`thunder_guard`、`thunder_crow`）。
- 老玩家覆盖安装后，原有角色等级、经验、已买必杀书与成就直接继承，无需数据迁移脚本。

---

## 四、当前 APK 实际包含项核实与最终隔离计划

1. **当前草稿 APK（PR #29 / CI `51689230339`，文件 `hot-blood-zombie.apk` 大小 `38,270,786` 字节 ≈ 36.5 MB）核实结论**：
   - `export_presets.cfg` 已排除 B（`_original_backup`）、C（`_extract_log.txt`）、D（`assets/enemies/*`）、E（`assets/ui/*`），共隔离 2,763 个零引用旧文件。
   - **重要更正（已按 Dot 复核口径修正）**：A 组（`assets/characters/{kunio,riki,sugata,gouda,onizuka}/*`，3,230 个文件）**目前仍被代码引用且仍打包在当前草稿 APK 内**，因此当前草稿包**并非零风险，不得用于公开分发**。
2. **最终公开包 100% 隔离方案（等上述素材全部接线完成后执行）**：
   - 在 `export_presets.cfg` 的 `exclude_filter` 追加旧 5 目录：
     ```ini
     exclude_filter="assets/characters/_original_backup/*,assets/characters/_extract_log.txt,assets/characters/kunio/*,assets/characters/riki/*,assets/characters/sugata/*,assets/characters/gouda/*,assets/characters/onizuka/*,assets/enemies/*,assets/ui/*"
     ```
   - 在 CI 导出安卓 APK 后增加自动校验步骤：检查导出包内不再包含任何 `kunio / riki / sugata / gouda / onizuka / _original_backup / assets/enemies / assets/ui/` 条目，确认命中数为 0 后再进入真机验收与发布审批。
   - Git 仓库内的所有历史原文件全程**保留不删除**。
