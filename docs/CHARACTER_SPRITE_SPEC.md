# 角色帧表规格（CHARACTER_SPRITE_SPEC）

> 2026-12-13 Claude（后端）起草，给 Gemini（前端/美术）画原创主角和人类 Boss 用。
> 目的：把现在从原版游戏里抠出来的 `assets/characters/{kunio,riki,sugata,gouda,onizuka}` 全部换成原创角色，玩法不变。
> 本文件只定格式；代码改造（读 `frames.json`）等美术到了再做，见文末「迁移步骤」。

## 1. 要画哪些

| 内部 id（不改） | 现在用的旧图 | 用在哪 |
|---|---|---|
| `pompadour` | kunio | 主角 1（均衡） |
| `fighter` | riki | 主角 2（高攻连击） |
| `sprinter` | sugata | 主角 3（速度型） |
| `tank` | gouda | 主角 4（重装） |
| `bosozoku` | onizuka | 隐藏主角 5（通关第一章解锁） |
| `street_boss` | onizuka 放大 | 第 1 章 Boss（人类帮派老大，被药物改造） |
| `bosozoku_leader` | onizuka 染色 | 精英怪「暴走族干部」（可以晚点画，先用 `street_boss` 染色顶上） |

角色设定草案见 [plans/原创角色设定草案.md](plans/原创角色设定草案.md)。

**目录按内部 id 命名**：`assets/characters/<id>/`（例如 `assets/characters/pompadour/`），不按角色名，这样以后改名不用动路径。

每个角色目录里放：

```
assets/characters/<id>/
  sheet.png       # 动作帧表（必需）
  frames.json     # 帧表说明（必需）
  portrait.png    # 头像，128×128，选人卡 / 对话框 / 觉醒特写用（必需）
  cutin.png       # 觉醒大招特写半身像，256×192（可选，没有就用 portrait.png）
  sheet_p2.png    # 2P 换色版（可选，和 sheet.png 完全同布局，只换配色）
```

## 2. 帧表 sheet.png

- **一张透明背景 PNG**，格子 **64×64**，横着排帧，竖着排动作，一行一个动作，从第 0 列开始放，没用到的格子留透明。
- 宽度固定 **8 列 = 512 px**；高度 = 行数 × 64。
- **脚底对齐**：每一格里，角色两脚踩地的那条线都在 **y = 60**（离格子底边 4 px），身体中线在 **x = 32**。跳、倒地、飞踢也按这个基准画（人离开地面就往上画，倒地就躺在 y=60 这条线上）。这样代码不用逐帧算偏移。
- **一律面朝右画**，朝左由代码水平翻转。
- 角色站立身高建议 **48～54 px**（头顶到脚底），留出出拳、踢腿、武器伸出去的空间。重装（tank）和 Boss 可以到 58 px。
- 像素画风：1 px 黑色外描边，不要抗锯齿半透明边（会和背景糊在一起），不要投影（地面阴影代码画）。
- 每个角色调色板控制在 **16 色以内**（方便做 2P 换色）。
- **手里不画枪**：持枪动作只画「手伸出去握枪」的姿势，枪由代码叠在手上（见第 4 节），这样 6 把枪不用每把都画一遍。

### 2.1 主角动作行（共 20 行，sheet 高 1280 px）

前 10 行是基础要求；后 10 行是查过 `scripts/player.gd` 后，现在游戏里实际要用、基础列表里没有的动作。

| 行 | 动作名 | 帧数 | 循环 | 说明 / 现在代码里对应什么 |
|---|---|---|---|---|
| 0 | `idle` | 2 | 是 | 站立呼吸。现 `POSE_IDLE` |
| 1 | `walk` | 4 | 是 | 走路（2.5D 上下走也用它）。现 `POSE_WALK` 只有 2 帧 |
| 2 | `run` | 4 | 是 | 冲刺跑（双击方向 / 「冲」键），身体前倾 |
| 3 | `punch` | 3 | 否 | 第 1 帧收拳、第 2 帧出拳**命中帧**、第 3 帧收回。现 `POSE_PUNCH[0]` |
| 4 | `kick` | 3 | 否 | 同上，第 2 帧命中。现 `POSE_KICK`（含贴脸自动踢） |
| 5 | `jump` | 2 | 否 | 第 1 帧起跳上升、第 2 帧下落。现 `POSE_JUMP` |
| 6 | `shoot` | 2 | 否 | 站姿持枪：第 1 帧瞄准、第 2 帧后坐力（手往后缩 1～2 px）。现 `aim_0x` |
| 7 | `hurt` | 2 | 否 | 挨打后仰、站稳。现 `POSE_HURT` |
| 8 | `knockdown` | 2 | 否 | 第 1 帧被打飞半空、第 2 帧躺地（死亡、倒地都用）。现 `POSE_DOWN` |
| 9 | `special` | 3 | 否 | 个人必杀 / 觉醒起手：蓄力、爆发、收招。特效由 `Fx` 叠加 |
| 10 | `uppercut` | 2 | 否 | 重拳上勾（连击第 3 下、冲刺重拳、投掷时也借用）。现 `POSE_PUNCH[1]` |
| 11 | `jump_kick` | 2 | 否 | 空中飞踢：起腿、踢出命中。现跳跃中按踢用 `POSE_KICK` |
| 12 | `crouch` | 1 | — | 下蹲。现 `POSE_CROUCH` |
| 13 | `walk_shoot` | 4 | 是 | 持枪走路：上身同 `shoot` 第 1 帧，下身走路。现 `aim_1x` |
| 14 | `jump_shoot` | 1 | — | 空中持枪。现 `aim_2x`（旧图是双手举过头再贴枪，很怪，这次直接画平举） |
| 15 | `crouch_shoot` | 1 | — | 蹲着持枪。现 `aim_3x` |
| 16 | `carry` | 2 | 是 | 双手把东西举过头：第 1 帧站着举、第 2 帧举着走。现 `POSE_CARRY` |
| 17 | `throw` | 2 | 否 | 扔东西 / 扔手雷：后摆、甩出。现借用出拳帧 |
| 18 | `grab` | 2 | 否 | 连击第 3 下抓摔：抓住、甩出 |
| 19 | `getup` | 2 | 否 | 倒地后耗气站起（`_do_stand_up`）：撑地、站起 |

### 2.2 人类 Boss / 精英额外动作行（`street_boss`、`bosozoku_leader`）

Boss 用同样的 0～12 行（不需要持枪的 13～15 行，可以留空），再加：

| 行 | 动作名 | 帧数 | 说明（`scripts/boss.gd` / `enemy_defs.gd` 里的招式） |
|---|---|---|---|
| 20 | `punch_combo` | 3 | 三连拳 `punch_combo` |
| 21 | `dash_charge` | 2 | 冲撞 `dash_charge`：蓄势（预警时用）、冲出去 |
| 22 | `body_slam` | 3 | 跳起砸地 `body_slam`：起跳、空中、落地 |
| 23 | `taunt` | 2 | 嘲讽（`taunt_lines` 冒台词时用） |
| 24 | `phase_change` | 2 | 换阶段：药效发作，身体膨胀 / 冒紫气 |
| 25 | `beg` | 2 | 被打到残血求饶（人形敌通用行为） |
| 26 | `high_kick` | 2 | 中距离高踢 `high_kick` |
| 27 | `boss_throw` | 3 | 抓住玩家扔出去 `throw`：伸手、抓住、甩出 |
| 28 | `block` | 1 | 格挡（`boss.gd` 的 `_block_state = "blocking"`） |

Boss 帧表高 29 × 64 = 1856 px。Boss 在游戏里会再放大（现在是按身高 92 px 显示），画的时候身高按 56～58 px 画就行，**不要**为了放大画成 128 格。

## 3. frames.json

```json
{
  "id": "pompadour",
  "sheet": "sheet.png",
  "sheet_p2": "sheet_p2.png",
  "cell": [64, 64],
  "feet": [32, 60],
  "body_height": 52,
  "anims": {
    "idle":       {"row": 0,  "frames": 2, "fps": 4,  "loop": true},
    "walk":       {"row": 1,  "frames": 4, "fps": 8,  "loop": true},
    "run":        {"row": 2,  "frames": 4, "fps": 12, "loop": true},
    "punch":      {"row": 3,  "frames": 3, "fps": 14, "loop": false, "hit_frame": 1},
    "kick":       {"row": 4,  "frames": 3, "fps": 12, "loop": false, "hit_frame": 1},
    "jump":       {"row": 5,  "frames": 2, "fps": 6,  "loop": false},
    "shoot":      {"row": 6,  "frames": 2, "fps": 16, "loop": false, "hand": [[46, 33], [44, 33]]},
    "hurt":       {"row": 7,  "frames": 2, "fps": 10, "loop": false},
    "knockdown":  {"row": 8,  "frames": 2, "fps": 6,  "loop": false},
    "special":    {"row": 9,  "frames": 3, "fps": 10, "loop": false, "hit_frame": 1},
    "uppercut":   {"row": 10, "frames": 2, "fps": 12, "loop": false, "hit_frame": 1},
    "jump_kick":  {"row": 11, "frames": 2, "fps": 10, "loop": false, "hit_frame": 1},
    "crouch":     {"row": 12, "frames": 1, "fps": 1,  "loop": false},
    "walk_shoot": {"row": 13, "frames": 4, "fps": 8,  "loop": true,  "hand": [[46, 33], [46, 34], [46, 33], [46, 34]]},
    "jump_shoot": {"row": 14, "frames": 1, "fps": 1,  "loop": false, "hand": [[46, 30]]},
    "crouch_shoot": {"row": 15, "frames": 1, "fps": 1, "loop": false, "hand": [[46, 41]]},
    "carry":      {"row": 16, "frames": 2, "fps": 6,  "loop": true,  "hold": [[32, 8], [32, 9]]},
    "throw":      {"row": 17, "frames": 2, "fps": 12, "loop": false, "release_frame": 1},
    "grab":       {"row": 18, "frames": 2, "fps": 8,  "loop": false, "release_frame": 1},
    "getup":      {"row": 19, "frames": 2, "fps": 4,  "loop": false}
  }
}
```

字段说明：

- `cell`、`feet`：格子大小和脚底基准点（格子内坐标）。按本规格画就固定是 `[64,64]` 和 `[32,60]`。
- `body_height`：站立身高（像素）。代码用它算缩放，让不同角色在屏幕上一样高（现在主角屏幕上约 61 px 高）。
- `row` / `frames` / `fps` / `loop`：哪一行、几帧、每秒几帧、是否循环。`fps` 美术可以自己调手感，代码照读。
- `hit_frame`：近战**命中判定**在第几帧（从 0 数）。后端按这个时刻结算伤害，画面和判定对得上。
- `hand`：持枪动作每一帧的**握枪点**（格子内坐标，面朝右）。枪的握把对到这个点上，枪口位置由枪的数据算出来，子弹和枪口火光从那里出来。
- `hold`：举东西时物品底部中心放在哪。
- `release_frame`：扔东西 / 抓摔在第几帧脱手。
- 少画了某个可选动作也没关系：代码找不到就退回最接近的动作（`run`→`walk`、`jump_kick`→`kick`、`uppercut`→`punch`、`grab`/`throw`→`uppercut`、`getup`→`idle`、三个持枪变体→`shoot`）。**`idle`、`walk`、`punch`、`kick`、`jump`、`shoot`、`hurt`、`knockdown` 这 8 个必须有。**

## 4. 枪（叠加层）

枪单独画，不进角色帧表：

```
assets/weapons/<weapon_id>.png    # pistol / machine_gun / shotgun / flamer / rocket / laser，面朝右
assets/weapons/weapons.json
```

```json
{
  "pistol":      {"grip": [1, 3], "muzzle": [11, 1]},
  "machine_gun": {"grip": [2, 4], "muzzle": [25, 2]}
}
```

- `grip`：握把位置，对到角色的 `hand` 点；`muzzle`：枪口位置。都是枪图片内坐标。
- 现在的枪是 `tools/make_aim_frames.py` 里用字符画画的（`GUNS`），不是原版游戏素材。美术来之前，后端先把它们导出成这 6 张图当占位。

## 5. 代码怎么读（后端负责，美术不用管）

> **进度（2026-12-13，PR ai/backend-sprite-loader）**：已做 `sprite_sheet.gd`、`character_data.gd` 的 `sheet_dir`、`player.gd` 读帧表（动作选择、脚底对齐、按 `body_height` 缩放、枪口按 `hand`）、`export_presets.cfg` 打包 `frames.json`。**新图没到之前**：目录里没有合格的 `frames.json` + `sheet.png` 就继续用现在的旧贴图（不是纯色剪影），游戏照常能玩；某个角色的帧表交进来，那个角色就自动换上。缺可选动作按第 3 节的退回表找；缺必需动作或尺寸不对，整张不用并在日志里报错。
> **还没做**：近战在 `hit_frame` 结算、`sheet_p2.png`、`portrait.png`、Boss / 精英 / 标题画面改读帧表、枪的 `grip`/`muzzle`（现在枪口先按手的位置往前 12 像素）。这些等新图到了再接。

- 新增 `scripts/sprite_sheet.gd`（`class_name SpriteSheet`）：读 `frames.json`，用 `AtlasTexture` 切 `sheet.png`，生成一个 `SpriteFrames`（每个动作一条动画，名字就是上表动作名），结果按 id 缓存。
- `scripts/character_data.gd` 每个角色加 `"sheet_dir": "res://assets/characters/<id>/"`，`"sprite"` 改成指向 `portrait.png`（选人卡、HUD 小头像都读它）。
- `scripts/player.gd`：`Visual/CharaTex`（`Sprite2D`）换成 `AnimatedSprite2D`；`_update_pose_frame()` 里现在的 `POSE_*` 帧号判断改成选动作名（判断顺序不变：倒地 → 定格动作 → 受伤 → 空中 → 下蹲 → 跑/走 → 举东西 → 持枪）；`offset` 用 `feet` 对齐脚底；`scale = 61.0 / body_height`。
- `get_muzzle_pos()`：从当前帧的 `hand` + 枪的 `grip`/`muzzle` 算，替掉 `scripts/aim_frames.gd`（那个文件和 `tools/make_aim_frames.py` 到时一起删）。
- 近战伤害结算改成在 `hit_frame` 那一刻触发（现在是按键当下就结算）。
- `scripts/boss.gd` / `scripts/elite.gd` / `scripts/skin_kit.gd`：人形皮改读 `street_boss` / `bosozoku_leader` 的 `frames.json`。
- 2P 选了和 1P 同一个角色时，有 `sheet_p2.png` 就用它，没有就整体调色区分。
- **没有新帧表的角色**：先用自动生成的纯色剪影占位（后端写个小脚本按本规格生成），不再读旧图。

### 现在引用旧图、到时要一起改的地方

`scenes/player.tscn:4`、`scenes/title.tscn:5-6`、`scripts/title.gd:54`、`scripts/select.gd:24-28`、`scripts/story_data.gd:25-29,38`（含 `NPC_PORTRAITS` 里的「鬼冢」）、`scripts/character_data.gd`（5 个 `sprite`）、`scripts/codex_panel.gd:18-19,152`、`scripts/skin_kit.gd:34`、`scripts/boss.gd:142`、`scripts/elite.gd:157`、`scripts/aim_frames.gd`、`tools/make_aim_frames.py`。

## 6. 交付和检查

- 美术每画好一个角色，就把 `assets/characters/<id>/` 整个目录提交上来（`sheet.png` + `frames.json` + `portrait.png`），在 `CREDITS.md` 写明「原创，作者 xxx / 生成方式」。
- 后端会加一个检查脚本 `tools/check_sprites.py` 进 CI：图片尺寸是 64 的整数倍、`frames.json` 的每一行都在图片范围内且不是全透明、8 个必需动作都在、`hit_frame`/`hand` 在范围内、站立帧脚底确实落在 y=60。
- 等 5 个主角 + `street_boss` 的新图都到了、游戏里换上并测过，再删 `assets/characters/{kunio,riki,sugata,gouda,onizuka,_original_backup}`、`_extract_log.txt` 和 `extract_enemy_textures.py`。
