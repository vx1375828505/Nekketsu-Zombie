# 热血僵尸分层解耦：依赖图与迁移计划

> 基线：PR #39 `b06293f01cda3d7252ddcd9e70c95a4217d4b58a`，Godot 4.3。
> 本文档所有数字均为在该基线上的静态实查（`wc -l` / grep 计数），不是估算。
> 计数口径：Autoload 引用 = 单词边界出现次数（排除其自身定义文件），含注释/字符串中的出现，
> 因此是**上界**；`/root/` 为子串出现次数；preload/load 只统计字符串字面量形式。
> 现状数字锚定基线；第一阶段实际落地结果见 §8（整合后回填）。

## 1. 现状总览（实查数字）

- `scripts/*.gd` 共 **57 个文件、20,826 行**。
- 行数 Top 10：

  | 文件 | 行数 | 占总量 |
  |---|---:|---:|
  | `player.gd` | 2,752 | 13.2% |
  | `game.gd` | 2,101 | 10.1% |
  | `zombie.gd` | 1,499 | 7.2% |
  | `fx.gd` | 1,197 | 5.7% |
  | `boss.gd` | 951 | 4.6% |
  | `touch_controls.gd` | 637 | 3.1% |
  | `weather.gd` | 629 | 3.0% |
  | `hud.gd` | 623 | 3.0% |
  | `game_profile.gd` | 567 | 2.7% |
  | `dialog_box.gd` | 508 | 2.4% |

  前五大文件合计 8,500 行，占全部脚本的 **40.8%**——耦合治理的收益几乎全在这五个文件里。

- `extends` 分布：`RefCounted` 17、`CanvasLayer` 14、`Node2D` 7、`Node` 7、
  `CharacterBody2D` 6、`Control` 2、`Area2D` 2、`StaticBody2D` 1，另 `aim_frames.gd`
  无显式 extends。17 个 RefCounted 多为数据/规则类，是现成分层里最干净的一块。
- 场景 `scenes/*.tscn` 共 21 个（title/select/main/level1–5/player/zombie/boss/elite/
  bullet/grenade/item_pickup/vehicle/hud/touch_controls/pause_menu/shop/achievement_panel）。

### 1.1 Autoload 清单与引用面

`project.godot` 的 `[autoload]` 共 8 个（按声明顺序）：
`InputSetup`、`Economy`、`Achievements`、`CharacterData`、`MenuPad`、`Fx`、`Sound`、`CombatBus`。

| Autoload | 定义文件（行数） | 被引用文件数 | 出现次数 | 主要引用方 |
|---|---|---:|---:|---|
| Fx | `fx.gd`（1,197） | 19 | 72 | game 17、player 15、zombie 12、weather 8、stage_hazard 3 |
| Economy | `economy.gd`（274） | 6 | 50 | game 32、shop 13、player 2 |
| CombatBus | `combat_bus.gd`（39） | 8 | 24 | player 12、boss 4、game 2、zombie 2 |
| CharacterData | `character_data.gd`（255） | 7 | 23 | select 10、player 4、game 3 |
| Achievements | `achievements.gd`（375） | 4 | 10 | pause_menu 4、character_data 3、achievement_panel 2 |
| Sound | `sound.gd`（321） | 1 | 1 | settings_panel 1（其余走 `SoundKit.` 静态面，见 §3） |
| InputSetup | `input_setup.gd`（73） | 0 | 0 | 无引用，靠 `_ready` 自初始化 |
| MenuPad | `menu_pad.gd`（311） | 0 | 0 | 无引用，自带 CanvasLayer 处理菜单输入 |

要点：真正被当作全局服务直连的是 **Fx 与 Economy**；InputSetup/MenuPad 是自运行型 Autoload，
不构成耦合面；Sound 的 Autoload 名几乎没人用，实际耦合走 `class_name SoundKit` 的静态调用面。

### 1.2 `/root/` 直连

`scripts/` 内 `/root/` 共 **112 处，分布在 27 个文件**：

| 目标 | 处数 | 占比 |
|---|---:|---:|
| `/root/Fx` | 72 | 64% |
| `/root/CombatBus` | 23 | 21% |
| `/root/CharacterData` | 7 | 6% |
| `/root/Achievements` | 4 | 4% |
| `/root/Economy` | 4 | 4% |
| `/root/Sound` | 1 | 1% |
| `/root/Game` | 1 | 1% |

逐文件 Top：player 31、game 21、zombie 14、weather 9、boss 5，
pause_menu / stage_hazard / title 各 3，elite / fx / hud / select 各 2，其余 16 个文件各 1。
测试侧 `tests/smoke.gd` 另有 4 处。

成因在 `combat_bus.gd` 头注释里写明了：冒烟测试 `--script` 模式没有 Autoload 全局名，
发射方统一用 `get_node_or_null("/root/CombatBus")` 取总线。这一招后来被 Fx 等一并沿用，
于是「为测试兼容的取节点方式」变成了全仓的默认耦合形态。解耦时端口层要保留
headless 无 Autoload 时可降级（取不到就 no-op）的语义，不能简单换回全局名。

### 1.3 preload / load 主要边

`scripts/` 内字符串字面量 `preload/load` 共 26 处。主要边：

- `game.gd` 是场景装配中心，preload 8 个场景：zombie、bullet、grenade、item_pickup、
  shop、pause_menu、elite、boss（.tscn）。
- `save_store.gd` 被 preload 4 次：achievements、economy、game_profile 及 save_store 自身
  （自引用 preload 是其静态入口的写法）。
- `boss.gd` preload zombie.tscn；`vehicle.gd` preload bullet/grenade.tscn；
  `destructible.gd` preload item_pickup.gd；`achievements.gd` load achievement_panel.tscn。
- 其余为资产 load：fx/weather/ui_kit 的 shader（shockwave/grade/fog/frosted）、
  codex_panel/skin_kit 的角色图 `assets/characters/%s/000.png`、
  zombie 的 `assets/zombies/%s_%s.png`、item_pickup/grenade 的物品图。

即：**脚本间硬依赖边不多，真正的耦合不在 preload，而在 Autoload 直连、class_name 静态面
与分组（group）查询**。分组查询（`get_nodes_in_group` 等）出现最多的文件：
player 21、weather 16、game 9、stage_hazard 8、zombie_mutation 5、bullet 4。

### 1.4 class_name 清单（41 个）

AimFrames、Backdrop、Boss、BuffDefs、Bullet、ChallengeMenu、CodexPanel、CombatConfig、
Destructible、DialogBox、DlcRegistry、ElementDefs、Elite、EnemyDefs、GameProfile、Grenade、
HD2DLighting、ItemDefs、ItemPickup、LevelConfig、ModeDefs、PackLoader、PackMenu、Player、
ResultPanel、SafeAreaHelper、SaveStore、SettingsPanel、SkinKit、SoundKit、SpriteSheet、
StageHazard、StoryData、Thrown、TutorialController、UiKit、Vehicle、Weapons、Weather、
Zombie、ZombieMutation。

其中静态调用面最大的三个（`X.` 形式的行数）：

- **`GameProfile.`：214 行、23 个文件**（含自身 1 行），game.gd 独占 95 行，
  settings_panel 30、sound 15、title 9、economy 9、achievements 8。
  它是事实上的全局状态总线，比任何 Autoload 都更「全局」。
- **`SoundKit.`：87 行、16 个文件**，settings_panel 19、player 13、game 13、fx 12、weather 9。
- **`UiKit.`：68 次出现、13 个文件**（纯展示工具，耦合方向健康）。
- 数据类静态面：ItemDefs 7 文件、EnemyDefs 7 文件、LevelConfig 3 文件、ModeDefs 4 文件、
  ElementDefs 4 文件、StoryData 4 文件——数据被各层直接读，是现状的既定形态（见 §2）。

## 2. 现状分层归类

下表按职责归类全部 57 个脚本；标注「跨层」的文件同时承担两层职责，是迁移对象。

| 层 | 文件（行数） |
|---|---|
| 数据定义 | character_data 255（Autoload）、enemy_defs 337、level_config 163、item_defs 90、combat_config 210、element_defs 151（跨层：含元素结算逻辑）、mode_defs 86、story_data 271、buff 30、weapons 63、dlc_registry 141 |
| 领域/战斗 | player 2,752（跨层：输入+动画+战斗+状态）、zombie 1,499、boss 951、elite 439、bullet 183、grenade 84、thrown 93、destructible 265、vehicle 210、stage_hazard 421、zombie_mutation 404、item_pickup 147 |
| 应用编排 | game 2,101（跨层：波次/生成/结算/HUD 协调/模式/教程）、level 158、tutorial_controller 257、pack_loader 119 |
| 展示 | fx 1,197、hud 623、backdrop 245、sprite_sheet 175、aim_frames 10、skin_kit 48、hd2d_lighting 179、weather 629（跨层：天气规则+画面）、sound 321、dialog_box 508、select 503、title 311、achievement_panel 172、challenge_menu 88、codex_panel 178、pack_menu 124、pause_menu 191、result_panel 134、settings_panel 427、shop 196（跨层：直连 Economy 交易）、ui_kit 103、safe_area_helper 110 |
| 状态/持久化 | economy 274、achievements 375（跨层：轮询检测+解锁状态）、game_profile 567（跨层：配置+存档+静态全局面）、save_store 198 |
| 输入 | input_setup 73、touch_controls 637（跨层：触控绘制+输入判定）、menu_pad 311 |
| 事件边界 | combat_bus 39 |

### 2.1 跨层直连热点

1. **领域 → 展示直连（最重）**：`/root/Fx` 72 处横跨 19 个文件，领域文件是主力——
   zombie 12 次 Fx 引用、player 15、boss/elite/bullet/grenade/thrown/element_defs/
   destructible/zombie_mutation 各有直连；`SoundKit.` 87 行里 player 13、boss 2、zombie 1。
   战斗结算当场播特效/音效，没有经过事件或端口。
2. **应用 → 一切**：game.gd 90 个函数、48 个成员变量，同时做相机、波次导演、刷怪、
   武器/手雷/近战请求处理、特殊元素、觉醒演出、拾取、商店/暂停开关、模式与挑战计时、
   结算与 XP、教程、悬赏。引用面：Fx 17、Economy 32、GameProfile. 95 行、preload 8 场景、
   分组查询 9。**上帝对象证据确凿**。
3. **player.gd 上帝对象**：2,752 行、97 个函数、116 个成员变量、16 个自有信号；
   函数表同时覆盖输入判定（`_is_shoot_pressed` 等 9 个）、动画姿态
   （`_setup_sheet/_set_anim/_update_anim` 等）、战斗结算（`_damage_zombie/_resolve_melee`）、
   武器/弹药、buff、道具、bot AI（`_bot_process` 等 5 个）、技能（`cast_skill`）。
   `/root/` 直连 31 处为全仓第一，CombatBus 引用 12 次、Fx 15 次、分组查询 21 处。
4. **状态层被反向直连**：Economy 被 game（32）与 shop（13）直接读写；
   GameProfile. 214 行散布 23 个文件，展示层（settings_panel 30、title 9、select 7）
   与领域层（player 7）都在直接读写全局状态，没有应用层中介。
5. **achievements 轮询**：头注释自述「通过 `_process` 每 0.5s 轮询游戏状态 + 连接现有信号」，
   是状态层反向窥探领域/应用状态的典型，CombatBus 已有 enemy_died/player_died 等信号可替代大半。

## 3. CombatBus 14 信号：发射方 / 监听方

`scripts/combat_bus.gd`（39 行）声明 14 个信号。发射/监听为 grep `.emit` / `.connect` 实查
（含 tests/）：

| 信号 | 发射方 | 生产监听方 | 备注 |
|---|---|---|---|
| shot_fired(weapon_id, muzzle_pos, dir) | player | fx | smoke 亦监听 |
| weapon_switched(weapon_id) | player | sound | smoke 亦监听 |
| hit_landed(pos, dmg, melee, crit, kill) | zombie、elite、boss | 无 | 仅 smoke 监听 |
| counter(pos, attacker, target) | zombie | fx、sound | |
| boss_enter(boss_id, boss_name) | game | fx | smoke/test_combat_fixes 亦发射做契约测试 |
| boss_charge(pos, style) | boss | fx、sound | |
| weather_changed(weather_id) | weather | 无 | 仅 smoke 监听 |
| character_applied(player_index, char_id, max_hp, height_scale) | player（2 处） | 无 | 仅 test_combat_fixes 监听 |
| melee_triggered(player_index, action_kind, pos, dir, dmg) | player（2 处） | 无 | 仅 test_combat_fixes 监听 |
| skill_cast(player_index, char_id, skill_id, pos, dir) | player（2 处）、game | 无 | 仅 test_combat_fixes 监听 |
| player_hurt(player_index, char_id, dmg, hp_left, max_hp) | player | 无 | 仅 test_combat_fixes 监听 |
| player_stood_up(player_index, char_id, kind) | player（2 处） | 无 | 仅 test_combat_fixes 监听 |
| player_died(player_index, char_id, pos) | player | 无 | 仅 test_combat_fixes 监听 |
| enemy_died(enemy_kind, enemy_id, pos, hit_kind) | zombie、elite、boss | 无 | test_combat_fixes 监听 2 处 |

结论：事件边界只建了一半——14 个信号里只有 **5 个有生产监听方**（fx 4 个、sound 3 个，
counter/boss_charge 两边都听），其余 9 个目前只是「发了没人听」的契约面，
靠测试守住。这正是解耦的现成抓手：领域侧已经在发事件，展示侧却仍靠领域直连 Fx/SoundKit
干活；把监听补上、把直连撤下，信号契约一个都不用改。

另注意 `combat_bus.gd` 还挂了一个静态规则 `is_crit(dmg, melee, kill)`，
注释称与 fx.gd 共用——规则住在事件总线里是错位，本批次纯规则抽取应把它归到领域规则模块，
CombatBus 只留信号声明。

## 4. #40 动画/渲染接口只读核对

只读核对完成（GitHub 只读工具，未改 #40 任何内容）：

- PR #40「feat(hd2d): 路线A视觉层接入（黄昏町+Codex帧表）」，Draft、open；
  head 分支 `ai/muse/zombie-route-a`，head SHA `1ca568ecfa474eb00822040a1e1edb560ef19bc8`；
  base `ai/gemini/zombie-integration`（`0666212`）；158 个提交、1,288 个变更文件。
- `scripts/codex_motion_anim.gd` 在该分支存在（blob SHA `299ef306…`），123 行，
  `class_name CodexMotionAnim extends Sprite2D`。基线 #39 没有这个文件，
  基线 player 动画走 `SpriteSheet`（REQUIRED 动作 idle/walk/punch/kick/jump/shoot/hurt/
  knockdown）+ `AimFrames`。
- 接口面：信号 `action_finished(action)`、`anim_frame(action, frame)`；
  方法 `has_action(a)`、`play(a, loop)`、`set_facing(dir)`、`muzzle_global()`、
  `set_display_height(h)`；构造 `_init(p_character, p_scale)`。
  常量写死图集与元数据路径 `assets/characters/codex_motion/codex_motion_sheet.png/.json`；
  格 112×96、锚点 (48,80)、朝右、最近邻、整数倍缩放、镜像绕锚点不漂移脚底，
  动作行/帧数/fps/loop 全部由 meta JSON 驱动（`character/action` 为键）。
- 对解耦的含义：
  1. 这是纯展示层节点（Sprite2D + 帧推进），领域/应用只需经端口发「播某动作/朝向」，
     不应感知格尺寸、锚点、图集路径——`presentation_port` 要为它留位置，
     后续拼装时 player 动画后端可二选一（SpriteSheet / CodexMotionAnim）而不动战斗代码。
  2. `muzzle_global()` 是展示→领域的回流点（枪口世界坐标供出弹/火光对齐），
     拼装时须经端口以值传递，不能让 bullet 生成逻辑直接依赖该节点类型。
  3. 本次只核对了这一个接口文件；#40 的 meta JSON 内容、图集资产、backdrop 分层
     与实机视觉均未核对（见 §7）。

## 5. 目标分层

原则：依赖只向下；领域不认识展示；状态/持久化是基础设施，被应用层调用、
不反向窥探领域；CombatBus 是领域→外界的事件边界；展示经端口被驱动、经信号回报。

```mermaid
flowchart TD
    subgraph PRES["展示层 Presentation"]
        FX[fx / sound]
        HUD[hud / panels / menus / dialog]
        ANIM[sprite_sheet / backdrop / weather画面<br/>后续: CodexMotionAnim #40]
        TOUCH[touch_controls 绘制]
    end
    subgraph APP["应用层 Application"]
        GAME[game.gd 编排<br/>后续拆: 波次导演 / HUD协调 / 结算]
        LEVEL[level.gd / tutorial]
        PORT[presentation_port<br/>展示端口: 领域与应用只对它说话]
    end
    subgraph DOM["领域层 Domain"]
        PLAYER[player / zombie / boss / elite]
        PROJ[bullet / grenade / thrown / destructible / vehicle]
        RULES[domain_rules<br/>纯规则: 暴击/伤害/元素等, 无节点依赖]
    end
    subgraph DATA["数据层 Data"]
        DEFS[character_data / enemy_defs / level_config<br/>item_defs / combat_config / mode_defs / story_data]
    end
    subgraph INFRA["基础设施 State / Persistence"]
        ECON[economy + economy_rules<br/>纯结算规则与状态分离]
        ACH[achievements<br/>事件订阅, 去轮询]
        PROFILE[game_profile / save_store<br/>旧档兼容]
    end
    BUS{{CombatBus 14 信号<br/>事件边界, 只声明信号}}
    INPUT[input_setup / menu_pad / touch 输入判定]

    INPUT --> APP
    INPUT --> DOM
    APP --> DOM
    APP --> INFRA
    APP --> PORT
    PORT --> PRES
    DOM --> DATA
    DOM --> RULES
    DOM -. emit .-> BUS
    BUS -. connect .-> PRES
    BUS -. connect .-> INFRA
    ECON --> DATA
    PROFILE --> DATA
```

第一阶段新模块位置（已落地，见 §8）：

- `presentation_port`：应用层与展示层之间的端口。战斗/应用侧原先
  `/root/Fx`、`/root/CombatBus` 直连收敛到这里统一解析，带测试注入钩子；
  `SoundKit.` 静态直连本阶段未迁。#40 的 CodexMotionAnim 后续也挂在端口之后。
- `domain_rules`：领域层纯规则（RefCounted/静态函数，无场景树依赖），
  收纳从 game.gd 抽出的存活判定、刷怪队列、上限/倍率、合体技条件等；
  combat_bus 的 `is_crit` 本阶段未动，仍是下一阶段归位项。
- `economy_rules` / `achievement_rules`：状态层纯判定与载荷规范化，
  economy/achievements 只保留状态、广播、发货、轮询采集与存档 IO。

## 6. 分阶段迁移计划

### 第一阶段（已落地，细节见 §8）

1. **端口收敛**：战斗/应用侧 `/root/Fx`、`/root/CombatBus` 直连改经
   `presentation_port`；展示层内部文件（fx/sound/hud/菜单/title/select）保留直连。
2. **纯规则抽取**：`domain_rules`（game.gd 六组规则）、`economy_rules`、
   `achievement_rules`；CombatBus 14 信号声明不变，`is_crit` 未动。
3. **本文档 + `tests/test_decoupling.gd`**：依赖图基线与解耦回归测试。

### 下一阶段（建议顺序，每步独立可验）

1. **achievements 去轮询**：`_process` 0.5s 轮询改为订阅 CombatBus
   （enemy_died/player_died/skill_cast 等现成信号）+ economy 状态信号。
   验收：smoke + test_system_audit；成就解锁时机与旧行为逐项对照。
2. **player.gd 拆分**：先拆输入判定（9 个 `_is_*`）为输入适配，再拆动画姿态
   （SpriteSheet/CodexMotionAnim 双后端经端口），bot AI 独立成组件；
   战斗结算留在领域。验收：smoke、test_combat_fixes；11 角色 apply_character 回归。
3. **game.gd 拆分**：波次导演（spawn/wave/boss 入场）、HUD/结算协调、模式与挑战计时
   依次拆为应用层组件，game.gd 只留装配与转发。验收：smoke 全量 + CI 导入检查。
4. **GameProfile 静态面收敛**：214 行调用先分类（读配置/读存档/写状态），
   写路径收回应用层，展示层只读快照。验收：test_save_hardening（旧档兼容）+ smoke。
5. **CombatBus 监听补全**：hit_landed/player_hurt/enemy_died 等 9 个无生产监听信号
   逐步接上 fx/sound/hud/achievements，同步撤掉对应直连。验收：信号表逐行核销。

### 验收方式（现有测试清单）

- `tests/smoke.gd`（2,466 行）：核心玩法 + 系统冒烟，headless `--script` 运行，
  并串联调用下列套件。
- `tests/test_combat_fixes.gd`（730 行）：战斗契约与 CombatBus 信号回归。
- `tests/test_system_audit.gd`（323 行）：系统审计与集成契约。
- `tests/test_save_hardening.gd`（453 行）：存档兼容/迁移/原子写/故障恢复（旧档红线守门）。
- `tests/test_safe_area.gd`（380 行）+ `tests/safe_area_preview.gd`：安全区与触控适配。
- CI `.github/workflows/godot-ci.yml`：无头导入检查、冒烟测试、安卓 APK 导出、发布审计。

### 红线

- 不合 main、不发版；解耦走独立分支 + Draft PR。
- 不动美术分支（#40 `ai/muse/zombie-route-a`、Gemini #35），不改 #39 原分支。
- 保留 11 个可玩角色（character_data 实查 11 个 ID：pompadour/fighter/sprinter/tank/
  bosozoku/kid + thunder 组 5 人）、关卡结构、CombatBus 14 信号契约、
  旧档格式与触控行为。注：基线 `level_config.gd` 实查为 5 关配置（level1–5 场景），
  与任务口径「8 关」不一致，疑含 DLC/续作关卡，整合时请以任务口径为准并核对来源，
  本文档不擅自改数。
- 不重写无问题模块；每阶段以 grep 计数下降 + 测试全绿为完成证据，不以行数搬家冒充解耦。

## 7. 未测 / 未核对项

- §1–§5 为静态审计；运行验证结果见 §8。
- #40 只核对了 PR 元数据与 `scripts/codex_motion_anim.gd` 一个接口文件；
  其 meta JSON、图集资产、backdrop 分层、其余 1,287 个变更文件与实机视觉未核对。
- `SoundKit.` 静态直连、`/root/Economy`、`/root/CharacterData` 等非展示层直连
  本阶段未收敛，计数仍含在基线数字里。
- grep 计数含注释/字符串出现，为上界；动态调用（`call()`、信号名字符串拼接）
  与场景 .tscn 内的节点路径引用未计入。
- 「8 关」口径与基线 5 关配置的差异未溯源（见 §6 红线注）。


## 8. 第一阶段落地结果（整合回填）

基线 #39 `b06293f` 之上，独立解耦分支，行为零变化目标：

| 项 | 结果 |
|---|---|
| 展示端口 | 新建 `scripts/presentation_port.gd`（`fx(from)`/`bus(from)` + 测试注入钩子）；战斗/应用侧 **85 处**直连迁移（boss/elite/bullet/grenade/thrown/destructible/element_defs/zombie 26 处 + player 26、game 19、weather 9、stage_hazard 3、zombie_mutation 1、tutorial_controller 1）；剩余 `/root/Fx`、`/root/CombatBus` 直连仅展示层内部 9 处 + combat_bus 注释已改指端口 |
| 领域纯规则 | 新建 `scripts/domain_rules.gd`（157 行）；game.gd 委托六组规则（存活判定、刷怪队列含 RNG 顺序保留、同屏上限/计数、掉落/耐打倍率、挑战波次修正/总波数、合体技条件），原签名保留 |
| 状态纯规则 | 新建 `scripts/economy_rules.gd`（144 行）、`scripts/achievement_rules.gd`（189 行）；economy/achievements 委托判定/算术/载荷规范化，公开 API、信号、价格、阈值、存档路径/版本/JSON 原样 |
| 新增测试 | `tests/test_decoupling.gd`：端口注入、纯函数边界、规则层源码契约、CombatBus 14 信号契约 |
| 本地回归（Godot 4.3 headless） | test_decoupling / test_combat_fixes / test_save_hardening / test_system_audit / test_safe_area 全过；smoke 清空 app_userdata 后「全部通过」，仅剩既存 `awakening_cutin` 音效缺失断言（CI 的 prepare-assets 会拉取音频/ui_v46 素材，本地无此素材） |
| 未动 | 美术分支 #40/#35、#39 原分支、main；未合 main、未发版；`SoundKit.`、`is_crit` 归位、achievements 去轮询、player/game 拆分留待下一阶段 |

## 9. 第二阶段落地结果

| 项 | 结果 |
|---|---|
| player 输入适配 | 新建 `scripts/player_input.gd`；player.gd 已无 `Input.`/`InputMap.` 直用（触控轴状态与 bot 决策仍在 player，登记未抽） |
| game 模式规则 | 新建 `scripts/mode_rules.gd`（125 行）；挑战计时/击倒目标/无尽天气/HUD 文案/结算行/XP 文案/奖励评级七组纯规则委托 |
| 音效端口 | `presentation_port` 新增 `play_sound/play_sound_any/play_music/play_ambient/vibrate`（带 `"Sound"` 注入钩子）；战斗/应用/展示侧 SoundKit 音效直连全部收敛，仅 settings_panel 曲目控制（current_track_title/prev/next/loop）保留展示层内部直连 |
| is_crit 归位 | `DomainRules.is_crit` 为唯一实现，`combat_bus.is_crit` 委托兼容，boss/elite/zombie 改调领域规则 |
| achievements 拆分 | toast UI 抽 `scripts/achievement_toast.gd`；`_poll_stats` 拆采集/状态更新；订阅 CombatBus `enemy_died/player_died/skill_cast` 合并延迟即时检查，0.5s 轮询兜底保留，差值计数不重复、unlock 幂等 |
| 展示层内部直连 | hud/pause_menu/result_panel/select/title/fx 的 `/root/Fx`、`/root/CombatBus` 改经端口；剩余 `/root/` 仅状态/数据层（CharacterData/Achievements/Economy/Sound/Game） |
| 仍未拆 | player 动画姿态与 bot、game 波次导演/HUD 协调、GameProfile 静态面、economy 发货直写 Player、CombatBus 无生产监听信号接线 |

## 10. 第三阶段落地结果

| 项 | 结果 |
|---|---|
| player bot/动画 | 新建 `player_bot.gd`（意图判定纯函数）、`player_anim_rules.gd`（姿态选择）；player 2719→2564 行 |
| game 波次导演 | 新建 `wave_rules.gd`（14 纯函数：刷怪节奏/出场/缩放/掉落/结算去向/文案） |
| economy 发货 | 组 effect 交 `player.apply_purchase_effect`，无方法回退直写；永久升级逻辑不动 |
| 状态端口 | `presentation_port` 新增 `economy()/character_data()/achievements()`；剩余 `/root/` 仅 settings 的 Sound 与 touch_controls 的 Game |
| GameProfile 收口 | 新建 `profile_port.gd`（65 转发函数）；生产代码 `GameProfile.` 直连清零 |
| CombatBus 审计 | 14 信号 8 个有生产监听；6 个无监听保留理由登记在 combat_bus.gd 注释，未删未硬接 |
| 仍未拆 | game 的 Economy Autoload 静态直连、player/game 本体协调逻辑（场景遍历/velocity/HUD 副作用）属编排层保留 |
