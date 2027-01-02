# 视觉解耦：帧表 / 图集审计与资源适配层边界（Z-VISUAL-DECOUPLE D 路）

> 基线：#41 `3508691`（本地工作树含解耦三阶段改动）。本文数字均为 2026-12-31 实查，
> 未核实项明确登记，不编造。其他路（A/B/C）落地后由整合方回填对照表。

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
  （player.gd:773-780）。即脚点数据在资源里、换算在 player 里，两边各一半。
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

生产代码只有 player.gd 调 SpriteSheet（resolve / load_frames / load_info / hand_point，
共 9 处），且有 3 处直用私有 `SpriteSheet._vec()` 解析 cell/feet——私有函数被外部依赖，
是明确的耦合点，应改为公开的 cell/feet 读取口（整合方处理 player 侧时一并改）。
tests/smoke.gd 有帧表契约断言（缺表回退、resolve 退回、validate 报错）。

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

## 2. 本次改动（D 路）

`sprite_sheet.gd` 原本已大半是纯函数（validate / resolve / hand_point 全 static 无场景依赖），
不硬拆。仅把内联的帧区域与行列计算抽为公开纯函数并内部复用，行为零变化：

- `frame_region(cell, row, frame) -> Rect2`：帧序约定的唯一计算口，`load_frames` 改调它。
- `grid_size(sheet_size, cell) -> Vector2i`：图集行列数，`validate` 改调它（cell 非正返回 ZERO）。

## 3. 耦合前后对照

| 耦合点 | 前 | 后 / 目标 |
|---|---|---|
| 帧区域计算 | load_frames 内联 Rect2 公式 | `frame_region()` 纯函数，拼装工具可复用同一口径 |
| 行列计算 | validate 内联除法 | `grid_size()` 纯函数 |
| cell/feet 解析 | player 直用私有 `_vec()` ×3 | 待整合：SpriteSheet 公开读取口，player 改调（本路未改 player） |
| 敌人皮肤帧 | zombie `_skin_frames` 自建 | 登记保留；新敌人美术接入前评估是否并入 SpriteSheet 契约 |
| 精英套皮锚点 | skin_kit 公式写死 | 登记保留；与 feet 契约统一时再动 |
| #40 动画后端 | 与 SpriteSheet 契约不一致、路径写死 | 拼装时经端口二选一，战斗侧只发动作名/朝向 |

## 4. 依赖图（文字）

```
frames.json + sheet.png（资源，规格 CHARACTER_SPRITE_SPEC）
        │  load_info / validate（纯校验）
        ▼
SpriteSheet（资源适配层：load_frames / resolve / hand_point / frame_region / grid_size）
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
3. 调用方不直用私有函数（`_vec` 等）；需要 cell/feet 走公开口。
4. 缺帧表返回 null + 调用方回退旧贴图，是正式契约，不是临时代码。
5. 第二动画后端（#40）接入时，端口面固定为：播动作名、设朝向、查枪口点、动作结束信号；
   格尺寸/锚点/图集路径不外泄。

## 6. Codex 交接方法

1. 新角色帧表：按 CHARACTER_SPRITE_SPEC 出 sheet.png + frames.json，放
   `assets/characters/<id>/`，跑 smoke 帧表段或直接调 `SpriteSheet.validate(info, size)`
   校验为空再提交。
2. 拼装 #40 后端：先对齐动作名表（REQUIRED 8 + FALLBACK 12）与 #40 meta 的
   `character/action` 键，锚点换算只在适配层内做（(48,80)@112×96 ↔ feet@64×64），
   `muzzle_global()` 以 Vector2 值经端口回流，不让 bullet 依赖节点类型。
3. 敌人/精英新美术：先决定走 SpriteSheet 契约还是保留 zombie/skin_kit 专用入口，
   决定后写回本文 §3，不要三入口各加一份新逻辑。
4. 改帧序/格规格时同步改：CHARACTER_SPRITE_SPEC、sprite_sheet 常量、smoke 帧表断言。

## 7. 剩余风险

- player 直用 `SpriteSheet._vec` 私有函数 3 处，未改（不在本路文件范围）。
- zombie / skin_kit 两套专用构建未并入契约，敌人美术批量接入时是主要返工点。
- #40 接口为既往只读核对结论，本次未复核 #40 新头（本地无该文件）；拼装前须以
  #40 实际头为准重核信号参数（DECOUPLING.md 已登记 #40 后 7 个 CombatBus 信号参数差异）。
- 11 角色帧表未齐，回退旧贴图路径长期存在；真机帧率/视觉未测（不在本路范围）。
- `load_info` 缓存含 Texture 引用，换图须 `clear_cache()`，热更新场景未验证。
