# 视觉解耦：帧表 / 图集审计与资源适配层边界（Z-VISUAL-DECOUPLE D 路）

> 基线：#41 `3508691`（本地工作树含解耦三阶段改动）。本文数字均为 2026-12-31 实查，
> 未核实项明确登记，不编造。其他路（A/B/C）落地后由整合方回填对照表。
>
> **勘误（2027-01-01，Dot 群 964/966 交接核对）**：本文初版 §1.4/§3/§7 称
> 「player 直用私有 `SpriteSheet._vec()` 3 处、待整合改公开口」，与 #44 实际源码不符——
> 整合时已加公开 `SpriteSheet.vec()` 并迁移 player，初版未回填。§1.4/§2/§3/§5/§7 已按
> 源码逐条修正；§1.5/§1.6/§7 的 #40 接口与 CombatBus 7 信号差异亦按本地清单补核，
> 未核实为 #40 新头的部分明确标注。生产代码未因本次勘误改动。

## 1. 现状审计（实查）

### 1.1 谁构建 SpriteFrames / AtlasTexture

全仓 `SpriteFrames.new` / `AtlasTexture.new` / `AnimatedSprite2D` 命中按文件计：

| 文件 | 命中 | 角色 |
|---|---|---|
| `scripts/zombie.gd` | 4 | `_skin_frames()` 自建敌人皮肤帧（单行横排，`SKIN_FRAME` 切格），不走 SpriteSheet |
| `scripts/player.gd` | 3 | 建 `AnimatedSprite2D`「CharaSheet」节点并播放，帧来自 SpriteSheet |
| `scripts/sprite_sheet.gd` | 2 | 唯一的通用帧表构建器：`load_frames()` 生成 SpriteFrames |
| `scripts/skin_kit.gd` | 1 | 精英/敌人套皮建 AnimatedSprite2D，锚点公式写死在文件内 |

结论：图集构建有三个入口（SpriteSheet 通用、zombie 皮肤专用、skin_kit 套皮专用），
没有统一的资源适配层；新美术接入时要逐个入口核对。

### 1.2 帧序 / 脚点 / 方向在哪定

- **帧序约定**：`docs/CHARACTER_SPRITE_SPEC.md` 定格式（格 64×64、横排帧、竖排动作、
  一行一动作、从第 0 列起、面朝右画、脚底线 y=60、中线 x=32）；`sprite_sheet.gd`
  按 `frames.json` 的 `anims.<name>.{row,frames,fps,loop,hit_frame,release_frame,hand,hold}`
  切图。必需动作 8 个（idle/walk/punch/kick/jump/shoot/hurt/knockdown），
  可选动作 12 个走 `FALLBACK` 链退回（resolve 最多跳 6 次，最后 idle）。
- **脚点/缩放**：帧表自带 `cell` / `feet` / `body_height`；player 侧算
  `offset = cell/2 - feet`、缩放 `SHEET_SCREEN_HEIGHT * char_height_scale / body_height`
  （player.gd:771-778，勘误：初版行号 773-780 已随整合漂移）。即脚点数据在资源里、
  换算在 player 里，两边各一半。
- **方向**：资源一律朝右，`flip_h` 翻转只出现在 backdrop / fx / player 三个文件；
  敌人皮肤（zombie/skin_kit）的朝向处理不在 SpriteSheet 契约内。
- **握枪点**：`hand_point()` 按帧返回格内坐标（朝右），player 换算世界坐标；
  这是展示→战斗的回流点（枪口对齐），与 #40 `muzzle_global()` 同类。

### 1.3 实际帧表资产

`assets/characters/*/frames.json` 共 8 份，全部 cell 64×64、feet [32,60]：

| 目录 | body_height | 动作数 |
|---|---|---|
| kid / orig_pompadour / thunder_courier / thunder_crow / thunder_fist | 52 | 20 |
| thunder_dash | 50 | 20 |
| thunder_guard | 56 | 20 |
| thunder_boss | 58 | 21（含 beg/block/body_slam 等 Boss 专属） |

11 可玩角色中多数尚无帧表（smoke 断言 pompadour 无帧表时 `load_frames` 返回 null、
调用方回退旧单帧贴图）——回退路径是现行契约的一部分，拼装时不能删。

### 1.4 调用方

生产代码只有 player.gd 调 SpriteSheet，共 9 处（2027-01-01 grep 实查）：
`resolve` ×3（player.gd:605/779/810）、`load_frames` ×1（:753）、`load_info` ×1（:762）、
`hand_point` ×1（:1083）、公开 `vec` ×3（:771 cell、:772 feet、:1086 cell）。
**勘误**：初版称「3 处直用私有 `SpriteSheet._vec()`、待整合改公开口」不成立——
整合时已在 sprite_sheet.gd:176-177 加公开包装 `static func vec(v) -> Vector2: return _vec(v)`，
player 三处均调 `SpriteSheet.vec(...)`，全仓生产代码 `SpriteSheet._vec` 零命中；
`_vec` 本体（sprite_sheet.gd:180）只被 sprite_sheet 内部调用（:64/70/102/130/166/177）。
`tests/test_visual_decoupling.gd:39` 有源码契约断言守住「player 不含 `SpriteSheet._vec`」，
同文件另断言 `SS.vec([32, 60]) == Vector2(32, 60)`。故 cell/feet 解析已是公开口，
不再是待整合耦合点（残余语义问题见 §7）。tests/smoke.gd 有帧表契约断言
（缺表回退、resolve 退回、validate 报错）。

### 1.5 #40 codex_motion_anim 接口（只读核对登记）

本地工作树**没有** `scripts/codex_motion_anim.gd`（#40 分支独有），以下引自
`docs/DECOUPLING.md` §4 既往只读核对，未在本次复核 #40 新头：
`CodexMotionAnim extends Sprite2D`，信号 `action_finished(action)` / `anim_frame(action, frame)`，
方法 `has_action / play / set_facing / muzzle_global / set_display_height`，
格 112×96、锚点 (48,80)、朝右、meta JSON 驱动行/帧/fps/loop，
图集路径写死在常量里。与 SpriteSheet 的契约差异：格尺寸与锚点不同
（112×96/(48,80) vs 64×64/feet[32,60]）、驱动方式不同（节点自推进 vs SpriteFrames）、
动作键不同（`character/action` vs 动作名）。两套后端并存时，战斗代码只能感知
「播动作名 + 朝向 + 枪口点」，不能感知格/锚点/路径。

**2027-01-01 补核（仍未核实为 #40 新头）**：本地另有一份旧副本
`~/workspace/zombie-remake/repo/scripts/codex_motion_anim.gd`（170 行，文件时间
2026-12-26），与上引 DECOUPLING.md §4 的 123 行版本已不一致：信号仍为
`action_finished(action)` / `anim_frame(action, frame)`，格 112×96、锚点 (48,80) 不变，
但方法面已扩为 `resolve_action / has_action / action_duration / is_playing /
current_frame / play(a, loop, restart) / play_once / set_paused / squash /
set_facing / muzzle_global / set_display_height`，且路径常量已变为单帧原图
`assets/characters/space_orig/frames/%s/%s/%02d.png` + `space_orig_sheet.json`
（不再是上引的 `codex_motion_sheet.png/.json` 图集）。该副本无法证明等于 #40 当前头，
拼装前必须以 #40 实际头重核，不得拿本文任一版本当新版接口定版。

### 1.6 CombatBus 信号签名核对（#40 旧口径 vs #44 口径）

两边都是 14 个信号、前 7 个签名逐字一致
（shot_fired / weapon_switched / hit_landed / counter / boss_enter / boss_charge /
weather_changed）；**后 7 个同名信号参数不兼容**——#40 侧本地旧副本
（`zombie-remake/repo/scripts/combat_bus.gd`，注释自述为「PR #38 / 群 seq817 新增」，
与 `zombie-remake/formal_integration_check.md` §3 表一致）为简版签名，
#44 本地 `scripts/combat_bus.gd:24-36` 为扩版签名，且 #44 的 emit/connect/测试
均已按扩版接线（如 player.gd:244/278/491/547/1155/1443/1457/1486/1570/2464、
achievements.gd:160-164、tests/test_combat_fixes.gd:384-390）：

| 信号 | #40 旧口径（本地旧副本，未核实新头） | #44 口径（本地实查） |
|---|---|---|
| character_applied | `(char_id: String)` | `(player_index: int, char_id: String, max_hp: int, height_scale: float)` |
| melee_triggered | `(kind: String, pos: Vector2, dir: int)` | `(player_index: int, action_kind: String, pos: Vector2, dir: int, dmg: int)` |
| skill_cast | `(skill_id: String, pos: Vector2)` | `(player_index: int, char_id: String, skill_id: String, pos: Vector2, dir: int)` |
| player_hurt | `(dmg: int, pos: Vector2)` | `(player_index: int, char_id: String, dmg: int, hp_left: int, max_hp: int)`（无 pos） |
| player_stood_up | `()` | `(player_index: int, char_id: String, kind: String)` |
| player_died | `()` | `(player_index: int, char_id: String, pos: Vector2)` |
| enemy_died | `(enemy_id: String, kind: String, pos: Vector2)` | `(enemy_kind: String, enemy_id: String, pos: Vector2, hit_kind: String)`（前两参顺序亦不同） |

结论：拼装时 CombatBus 只能定版一套签名；若 #40 新头仍是简版，直接合并会让
7 个信号的 emit/connect 参数个数/顺序对不上（Godot 运行时报错或静默错位，
enemy_died 尤甚）。#42 本地无代码/清单可核，其 combat_bus 口径**未核实**，
须以 #42 实际头的 `scripts/combat_bus.gd` 为准确认与 #44 扩版是否一致，
再决定 #40 侧是改签名还是加适配转发。**勘误**：初版 §7 称「DECOUPLING.md
已登记 #40 后 7 个 CombatBus 信号参数差异」，实查 DECOUPLING.md 并无此登记，
差异以本节为准。

## 2. 本次改动（D 路）

`sprite_sheet.gd` 原本已大半是纯函数（validate / resolve / hand_point 全 static 无场景依赖），
不硬拆。仅把内联的帧区域与行列计算抽为公开纯函数并内部复用，行为零变化：

- `frame_region(cell, row, frame) -> Rect2`：帧序约定的唯一计算口，`load_frames` 改调它。
- `grid_size(sheet_size, cell) -> Vector2i`：图集行列数，`validate` 改调它（cell 非正返回 ZERO）。

整合方回填（勘误补记，非 D 路原改动）：公开 `vec(v) -> Vector2`
（sprite_sheet.gd:176-177，内部转 `_vec`），player 三处 cell/feet 解析改调之，
并在 test_visual_decoupling 加源码契约断言。初版 §1.4/§3/§7 未回填此项，
已于 2027-01-01 勘误。

## 3. 耦合前后对照

| 耦合点 | 前 | 后 / 目标 |
|---|---|---|
| 帧区域计算 | load_frames 内联 Rect2 公式 | `frame_region()` 纯函数，拼装工具可复用同一口径 |
| 行列计算 | validate 内联除法 | `grid_size()` 纯函数 |
| cell/feet 解析 | player 直用私有 `_vec()` ×3（D 路审计时） | **已完成（勘误）**：公开 `SpriteSheet.vec()` ×3（player.gd:771/772/1086），生产代码 `_vec` 外部零命中，test_visual_decoupling:39 断言守住 |
| 敌人皮肤帧 | zombie `_skin_frames` 自建 | 登记保留；新敌人美术接入前评估是否并入 SpriteSheet 契约 |
| 精英套皮锚点 | skin_kit 公式写死 | 登记保留；与 feet 契约统一时再动 |
| #40 动画后端 | 与 SpriteSheet 契约不一致、路径写死 | 拼装时经端口二选一，战斗侧只发动作名/朝向 |

## 4. 依赖图（文字）

```
frames.json + sheet.png（资源，规格 CHARACTER_SPRITE_SPEC）
        │  load_info / validate（纯校验）
        ▼
SpriteSheet（资源适配层：load_frames / resolve / hand_point / frame_region / grid_size / vec）
        │  SpriteFrames + 动作名 + 握枪点（值）
        ▼
player.gd（编排：选动作 PlayerAnimRules、offset/缩放换算、flip_h、播放）
        ▲
战斗状态（pose/朝向/枪口需求）——只传动作名与方向，不传格/锚点/路径

旁路（未并入适配层，登记）：
zombie._skin_frames ──► 敌人皮肤 AnimatedSprite2D
skin_kit.apply ──────► 精英套皮 AnimatedSprite2D
#40 CodexMotionAnim ─► Sprite2D 自推进（拼装时经端口接入，muzzle_global 以值回流）
```

## 5. 资源适配层边界（约定）

1. 资源格式只认 `frames.json` 契约（cell/feet/body_height/anims），新美术先过
   `SpriteSheet.validate` 再进仓；必需 8 动作缺一不用整表。
2. 适配层（SpriteSheet）只做：读表、校验、切帧、动作退回、握枪点查询、区域计算。
   不做：选动作（PlayerAnimRules）、缩放/偏移换算（player）、朝向翻转（播放方）、
   战斗判定（hit_frame 只作数据暴露，命中时机归战斗代码）。
3. 调用方不直用私有函数（`_vec` 等）；需要 cell/feet 走公开口 `SpriteSheet.vec()`
   （已落地，见 §1.4 勘误）。
4. 缺帧表返回 null + 调用方回退旧贴图，是正式契约，不是临时代码。
5. 第二动画后端（#40）接入时，端口面固定为：播动作名、设朝向、查枪口点、动作结束信号；
   格尺寸/锚点/图集路径不外泄。

## 6. Codex 交接方法

1. 新角色帧表：按 CHARACTER_SPRITE_SPEC 出 sheet.png + frames.json，放
   `assets/characters/<id>/`，跑 smoke 帧表段或直接调 `SpriteSheet.validate(info, size)`
   校验为空再提交。
2. 拼装 #40 后端：先以 #40 实际头重核 codex_motion_anim 接口面（§1.5 两版本
   均未核实为新头），再对齐动作名表（REQUIRED 8 + FALLBACK 12）与 #40 meta 的
   `character/action` 键，锚点换算只在适配层内做（(48,80)@112×96 ↔ feet@64×64），
   `muzzle_global()` 以 Vector2 值经端口回流，不让 bullet 依赖节点类型。
   同时定版 CombatBus 签名：后 7 信号 #40 简版与 #44 扩版不兼容（§1.6），
   合并前先确认 #40/#42 实际头口径，再决定改签名或加适配转发，不要直接拼。
3. 敌人/精英新美术：先决定走 SpriteSheet 契约还是保留 zombie/skin_kit 专用入口，
   决定后写回本文 §3，不要三入口各加一份新逻辑。
4. 改帧序/格规格时同步改：CHARACTER_SPRITE_SPEC、sprite_sheet 常量、smoke 帧表断言。

## 7. 剩余风险

- ~~player 直用 `SpriteSheet._vec` 私有函数 3 处，未改~~（勘误作废：已改公开
  `vec()`，见 §1.4/§3）。残余语义：`vec()` 注释称「[x, y] 数组/Vector2 统一成
  Vector2」，但 `_vec` 只认 Array、非 Array 一律返回 `Vector2.ZERO`
  （sprite_sheet.gd:180-183），传 Vector2 会静默归零；现行调用方只传 JSON 数组/
  默认数组故无实害，公开口契约与实现不一致，定版时 either 修实现 or 改注释，
  本次勘误未改生产代码。
- zombie / skin_kit 两套专用构建未并入契约，敌人美术批量接入时是主要返工点。
- #40 接口未核实为新头：解耦工作树无 codex_motion_anim.gd，DECOUPLING.md §4
  123 行版与本地旧副本 170 行版方法面/路径已不一致（§1.5）；CombatBus 后 7 信号
  #40 简版与 #44 扩版同名不兼容（§1.6），#42 口径本地无据未核实。拼装前须以
  #40/#42 实际头为准重核 codex_motion_anim 与 combat_bus 两文件再定版。
- 11 角色帧表未齐，回退旧贴图路径长期存在；真机帧率/视觉未测（不在本路范围）。
- `load_info` 缓存含 Texture 引用，换图须 `clear_cache()`，热更新场景未验证。
