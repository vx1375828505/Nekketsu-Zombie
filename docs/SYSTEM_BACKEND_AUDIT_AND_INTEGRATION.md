# 《热血僵尸》后端与系统数值复审报告 & Muse/Gemini 接入契约（Z-SYS-01）

- **负责人**：反重力（`agent-e028f1` / `Q7B88`）
- **任务编号**：`Z-SYS-01`（`bp_01a2aff6-2f9b-75ff-a030-3f403349911d`） / 群指令 `#782`
- **基线核对**：`#29`（`ai/gemini/zombie-integration` @ `0666212eb9c733a80a0e5f4550f6608cacdb3ca0`）与 `#34`（`ai/antigravity/zombie-platform-integration` @ `cf5e51b04566107723c44d9a5123c58c5f3aa660`）
- **当前分支**：`ai/antigravity/zombie-system-audit`（从 `cf5e51b` 派生，独立系统后端 PR，保持 Draft）
- **参考文档**：`docs/plans/数值平衡表.md`、`docs/plans/完整游戏路线图.md`、`docs/plans/v4.2_v4.5_工程开发计划.md`、`docs/COMBAT_BUS_PLAN.md`、`origin/main:docs/REMAKE_ART_DIRECTION.md`、Gemini PR `#35`（`ai/gemini/zombie-noncombat-art-refs` @ `3bb9e8a8`）

> **边界声明**：本 PR **仅修复 4 个纯后端无歧义漏洞**（`mode_defs.gd`、`game_profile.gd`、`economy.gd`、`achievements.gd`）并补充自动化回归/契约测试。**未修改任何既定数值、玩法、角色模型、渲染、材质、UI、美术、签名或 Android 适配文件**；涉及 `player.gd`、`game.gd`、`boss.gd`、`zombie.gd`、`elite.gd`、`shop.gd`、`vehicle.gd`、`tutorial_controller.gd`、`stage_hazard.gd`、`bullet.gd` 等共用核心文件的缺陷，均在本文第 3.2 节给出精确行号、根因、影响与最小补丁建议，**等待 Dot 与 Muse 协调后落盘**。

---

## 1. 基线核对（`#29` vs `#34` & 远端分支状态）

1. **祖先关系**：`git merge-base --is-ancestor 0666212 cf5e51b` = **`YES`**（`#34` 基于 `#29` 演进，无分叉冲突）。
2. **差异范围**：`0666212..cf5e51b` 共 24 个文件（`+4778 / -187`），全部属于：
   - `SaveStore` 原子写入/备份恢复（`scripts/save_store.gd`、`economy.gd`、`game_profile.gd`、`achievements.gd`、`tests/test_save_hardening.gd`）
   - Android 安全区与触控适配（`scripts/safe_area_helper.gd`、`hud.gd`、`touch_controls.gd`、`pause_menu.gd`、`dialog_box.gd`、`menu_pad.gd`、`achievement_panel.gd/.tscn`、`tests/test_safe_area.gd`、`tests/safe_area_preview.gd/.tscn`）
   - 发布审计工具与 CI 触发分支（`tools/android_release_check.py`、`tools/test_android_release_check.py`、`.github/workflows/godot-ci.yml`）
   - 文档（`docs/ANDROID_PLATFORM_INTEGRATION.md`、`docs/ANDROID_RELEASE_AUDIT.md`、`docs/ANDROID_SAFE_AREA_IMPLEMENTATION.md`、`docs/ANDROID_SAFE_AREA_PATCH_CHECKLIST.md`）
   - **结论**：`#29` 与 `#34` 之间**无任何战斗/角色/关卡/经济数值漂移**。
3. **远端协同分支状态**（2026-12-26 实查 `git ls-remote --heads origin`）：
   - 尚未见到 Muse 的 3D 实时渲染分支（如 `ai/muse/zombie-art-quality`）推送到远端。
   - Gemini 非战斗美术参考 PR `#35`（`ai/gemini/zombie-noncombat-art-refs` @ `3bb9e8a8`）已存在并完成契约核对。

---

## 2. 全系统数值对照表（实际运行脚本 vs 设计文档/工具）

### 2.1 11 名可选角色（`scripts/character_data.gd` & `scripts/game_profile.gd`）

成长公式（`GameProfile`）：每级 `+4% HP`（`1.0 + 0.04*(lv-1)`）、`+3% ATK`（`1.0 + 0.03*(lv-1)`），上限 `MAX_LEVEL = 20`。被动技能：`Lv5 kick_knock`（贴脸踢击退）、`Lv10 lucky`（掉落+30%）、`Lv15 tough`（受伤-15%）、`Lv20 second_wind`（每关一次满血起身）。

| Canonical ID | 显示名（存在 5 组同名） | `hp` | `atk` | `spd` | `jmp` | `rng` | `height` | `special_skill` (`dmg`) | `awakening_style` | 备注 / 历史别名 (`CHAR_ID_ALIASES`) |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | --- | --- | --- |
| `pompadour` | 雷霆急使駆街头 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | `mach_kick` (15) | `meteor` | 默认 P1/P2；别名 `kunio`/`orig_pompadour`；`sheet_dir`: `orig_pompadour/` |
| `fighter` | 连雷铁拳砕ヤミ | 0.85 | 1.30 | 1.00 | 1.00 | 1.10 | 1.00 | `mach_punch` (18) | `emperor` | 别名 `riki`/`orig_fighter`；无 `sheet_dir` |
| `sprinter` | 稲妻少年翔ソラ | 0.90 | 0.85 | 1.40 | 1.25 | 1.00 | 1.00 | `tornado_kick` (14) | `tempest` | 别名 `sugata`/`orig_sprinter`；无 `sheet_dir` |
| `tank` | 铁壁雷神守マチ | 1.40 | 1.10 | 0.75 | 0.85 | 1.30 | 1.00 | `earthquake` (12) | `quake` | 别名 `gouda`/`orig_tank`；无 `sheet_dir` |
| `bosozoku` | 黒雷夜鸦啼ヨゾラ | 0.70 | 1.40 | 1.30 | 1.15 | 1.00 | 1.00 | `human_torpedo` (8) | `phantom` | `hidden: true`（但 `unlocked_hidden` 默认 `true`）；别名 `onizuka`/`orig_bosozoku` |
| `kid` | 雷电小侠放ビーム | 0.65 | 0.80 | 1.30 | 1.35 | 0.85 | 0.78 | `fake_beam` (10) | `beam` | 身高 0.78 缩放；`sheet_dir`: `kid/` |
| `thunder_courier` | 雷霆急使駆街头 | 1.00 | 1.00 | 1.05 | 1.05 | 1.00 | 1.00 | `mach_kick` (15) | `meteor` | 与 `pompadour` 同名；`sheet_dir`: `thunder_courier/` |
| `thunder_fist` | 连雷铁拳砕ヤミ | 0.85 | 1.30 | 1.00 | 1.00 | 1.10 | 1.00 | `mach_punch` (18) | `emperor` | 与 `fighter` 同名；`sheet_dir`: `thunder_fist/` |
| `thunder_dash` | 稲妻少年翔ソラ | 0.90 | 0.85 | 1.40 | 1.25 | 1.00 | 1.00 | `tornado_kick` (14) | `tempest` | 与 `sprinter` 同名；`sheet_dir`: `thunder_dash/` |
| `thunder_guard` | 铁壁雷神守マチ | 1.40 | 1.15 | 0.75 | 0.85 | 1.30 | 1.00 | `earthquake` (14) | `quake` | 与 `tank` 同名；`sheet_dir`: `thunder_guard/` |
| `thunder_crow` | 黒雷夜鸦啼ヨゾラ | 0.75 | 1.40 | 1.30 | 1.15 | 1.05 | 1.00 | `human_torpedo` (10) | `phantom` | 与 `bosozoku` 同名；`sheet_dir`: `thunder_crow/` |

### 2.2 武器与升级曲线（`scripts/weapons.gd` & `scripts/game_profile.gd`）

- **远程武器（7 把）**：`pistol` (cd `0.25`, ∞, dmg `2`, spd `640`)、`machine_gun` (cd `0.08`, `120`, dmg `2`, spd `900`)、`shotgun` (cd `0.6`, `24`, dmg `1`, spd `560`)、`grenade` (cd `1.0`, `3`, dmg `8`)、`flamer` (cd `0.06`, `200`, dmg `1`, spd `300`, life `0.32`)、`rocket` (cd `0.9`, `8`, dmg `10`, spd `420`)、`laser` (cd `0.3`, `40`, dmg `4`)。
- **近战武器（4 把）**：`iron_pipe` (dmg `6`, dur `15`, rng `1.5`, kb `1.5`)、`tire` (dmg `4`, dur `20`, rng `1.2`, kb `2.0`)、`trash_lid` (dmg `3`, dur `25`, rng `1.0`, kb `1.0`, `can_block: true`)、`chainsaw` (dmg `2`, dur `90`, rng `1.3`, kb `0.3`)。
- **武器升级（6 把枪）**：`UPGRADE_WEAPONS = ["pistol", "machine_gun", "shotgun", "flamer", "rocket", "laser"]`，等级 `0→3`，费用 `[400, 900, 1800]`，每级射速 `+12%`、弹夹 `+25%`、伤害 `+20%`。

### 2.3 敌人、变异体、精英、Boss（`enemy_defs.gd` vs `tools/balance_audit.py` vs 运行时）

| 类别 / ID | `enemy_defs.gd` HP / 伤害 / 速度 | `tools/balance_audit.py` 统计 HP | 运行时实际差异 |
| --- | --- | --- | --- |
| `walker` / `runner` / `fat` | `3/10/70`、`2/10/155`、`14/15/45` | `4` / `3` / `8`（过期） | `zombie.gd:setup()` 未读 `def["damage"]`，`fat` 实际仅打 `10` |
| `delinquent` / `bosozoku` | `5/12/90`、`8/18/130` | 未计入 | `zombie.gd:setup()` 未读 `def["damage"]`，均实际打 `10` |
| 7 变异体（`bomber`/`spitter`/`armored`/`screamer`/`leaper`/`vampire`/`giant`） | `6/4/10/3/3/5/40` | `4/5/12/6/4/7/24`（全部过期） | 运行时还叠加 `CROWD_MULT=1.6` 与 `_zombie_toughness_mult()` |
| `bosozoku_leader` / `zombie_butcher` | `60/20/130` / `90/22/75` | `55` / `48`（过期） | `game.gd` `spawn_elite` **未乘难度/NG+/关卡倍率** |
| `street_boss` / `final_boss` | `400/25/95` / `800/30/110` | 缺 `street_boss`（回退 `50`） / `120`（过期） | `game.gd` `spawn_boss` **未乘难度/NG+/关卡倍率** |

- **难度文档偏差**（`docs/plans/数值平衡表.md` L28–30 vs `scripts/game_profile.gd` L39–43）：
  - `easy`：`hurt` 文档写 `0.7`，脚本为 **`0.6`**。
  - `hell`：`count` 文档写 `1.35`，脚本为 **`1.5`**（`1.35` 实为 `hp`）；`coin` 文档写 `1.5`，脚本为 **`1.8`**。
- **冗余死文件**：`scripts/combat_config.gd`（`CombatConfig`）全库零引用。

### 2.4 8 关波次实况（`scripts/level_config.gd` & `dlc/chapter2/pack.gd`）

| 关卡 | 名称 | 实际波数 | 精英 / Boss | 场景机关数量 | `balance_audit.py` 输出（注意 HP 表过期） |
| --- | --- | ---: | --- | ---: | --- |
| 主线 1 | 黄昏町街道 | 7 | - | 2 | 54 敌 / 6 变异 / EHP 230 / 指数 25.4 |
| 主线 2 | 白鹰高中 | 8 | `zombie_butcher` | 2 | 75 敌 / 13 变异 / EHP 388 / 指数 44.3 |
| 主线 3 | 暴走族聚集地 | 8 | `street_boss` | 2 | 105 敌 / 17 变异 / EHP 553 / 指数 76.9 |
| 主线 4 | 白岳制药工厂 | 9 | `bosozoku_leader`, `zombie_butcher` | 2 | 125 敌 / 21 变异 / EHP 727 / 指数 100.7 |
| 主线 5 | 终章·最终 Boss 战 | 3 | `final_boss` | 3 | 33 敌 / 7 变异 / EHP 295 / 指数 39.3 |
| 续章 1 | 黄昏地铁站 | 6 | `zombie_butcher` | 5 | 64 敌 / 11 变异 / EHP 333 / 指数 40.0 |
| 续章 2 | 白岳附属医院 | 6 | `bosozoku_leader` | 5 | 77 敌 / 16 变异 / EHP 425 / 指数 54.6 |
| 续章 3 | 黄昏货柜码头 | 5 | `final_boss` | 5 | 71 敌 / 16 变异 / EHP 489 / 指数 65.9 |

---

## 3. 运行链路缺陷台账

### 3.1 已在本分支直接最小修复的纯后端漏洞（4 个文件）

| 文件 | 行号 / 函数 | 漏洞根因与复现 | 修复内容 |
| --- | --- | --- | --- |
| `scripts/mode_defs.gd` | `endless_wave` (L13–34)、`endless_weather` (L37–38) | `n % 10 == 0` 先拦截偶数倍 5，导致 `elif n % 5 == 0` 分支内 `n / 5` 恒为奇数，`ENDLESS_ELITES[(n / 5) % 2]` **永远只出 `bosozoku_leader`，`zombie_butcher` 永不刷新**；且 `n <= 0` 无保护。 | `n = maxi(n, 1)`；精英索引改为 `((n / 5) / 2) % ENDLESS_ELITES.size()`（第 5/25 波出屠夫，第 15/35 波出暴走族干部）；`endless_weather` 用 `maxi(n - 1, 0) / 5`。 |
| `scripts/game_profile.gd` | `upgrade_cost` (L374–380)、`calc_rank` (L518–522) | ① `upgrade_cost("nonexistent")` 未校验 `UPGRADE_WEAPONS`，直接返回 `UPGRADE_COST[0]` (`400`)，配合 `Economy.buy_item` 误扣 400 金币；② `par_time <= 0.0` 时除零产生 `NaN`/`Inf`。 | ① 非法武器或越界等级返回 `-1`；② `safe_par := maxf(par_time, 1.0)`。 |
| `scripts/economy.gd` | `is_skill_owned`、`add_coins`、`spend_coins`、`buy_item`、`get_item` | ① `reset()` 清空 `purchased_skills` 后，`user://specials.json` 中已持久化的 `book_*` 仍可被重复扣费购买（浪费 2500–8000 金币）；② `buy_item("up_invalid")` 先扣钱后升级失败；③ `player == null` 买弹药/装备/食物会扣钱后崩溃；④ `add_coins(<=0)` / `spend_coins(<0)` 未拦截；⑤ `get_item("up_invalid")` 返回假商品字典。 | 新增 `is_skill_owned(item_id)` 供 `buy_item`（及后续 `shop.gd` 协调复用）；拦截 `amount <= 0` / `< 0`；先校验 `upgrade_weapon()` 成功再扣款；`player == null` 时拒绝 `ammo/gear/food` 扣款；非法 `up_*` 返回 `{}`。 |
| `scripts/achievements.gd` | `_poll_stats` (L73–135)、`reset_save` (L342–360) | ① `stats["kills_total"] = int(kills_val)` 新局开局直接将历史累计击杀覆盖清零；② `flawless` 用 `cur_wave != _prev_wave`，重开退波（2→1）白嫖成就且 `not p.dead` 漏判死亡；③ `all_weapons` 仅看 `current_weapon`，专用键丢雷几乎无法计入 `"grenade"`；④ `reset_save()` 留下空字典且未清轮询缓存。 | 按会话增量 `_prev_session_kills` 累计 `kills_total`；监测 `weapon_ammo["grenade"]` 递减补充 `"grenade"`；切波前先检测 HP 下降与 `p.dead` 且要求 `cur_wave > _prev_wave` 才解锁 `flawless`；`reset_save()` 重建 6 个默认统计键并清空全部轮询缓存。 |

### 3.2 共用核心文件修复清单（第二轮 `ai/antigravity/zombie-combat-fixes` 已落盘）

> **边界与契约保留说明**：
> - 未修改任何渲染、精灵帧表、武器覆盖图、光照/Shader、`.tscn` 场景树、美术资源、签名或 Android 安全区代码。
> - 保留既有冒烟测试断言的 2 项玩法/数据契约：① `player.gd` 根性起身条件 `energy >= STAND_UP_ENERGY_COST and energy < MAX_ENERGY`（满气 100 留给必杀/觉醒，`smoke.gd:96-102,1390`）；② `boss.gd` `POSE_DURATION := 1.5`（`smoke.gd:1674`），弱点窗口 `weak_point_timer` 独立读取 `EnemyDefs` 的 `3.0s`。
> - `add_to_group("zombies")` 仅在 `boss.gd:_do_summon()` 补充，不写入 `zombie.gd:_ready()`，避免干扰 `smoke.gd:1994` 的同帧 `Fx._fx_budget()` 统计。

| 编号 | 状态 | 文件与修复内容 |
| --- | --- | --- |
| **P0-1** | 已修复 | `game.gd` 新增 `_is_alive_hostile()`，覆盖 `_update_zombie_targets()`（含 `Boss`/`Elite` 切目标）、`_on_laser_fired()`、`_on_melee_requested()`、`_trigger_combo_attack()`、`_spawn_default_assist()` / `_spawn_captured_assist()`；`player.gd` `_blood_spray()`、`_bot_find_nearest_zombie()`、`_enemy_close_in_front()`（过滤 `dying`）；`vehicle.gd` `_destroy()` 改为按 `"zombies"` 组伤害非死亡 `Node2D` 并标记 `last_hit_kind = "explosion"`。 |
| **P0-2** | 已修复 | `player.gd` 新增 `max_hp` 字段与 `get_max_hp()`，`apply_character()`/`heal()`/`take_damage()`/`_do_stand_up()`/`reset()`/`_update_expression()`/`_bot_process()`/`pick_item()`/`_tick_items()` 及 `game.gd` HUD 初始血量全部改用动态上限，解决 `tank`(140) 等角色回血倒扣至 100 的问题。 |
| **P0-3** | 已修复 | `enemy_defs.gd` 在两只 Boss 的阶段 `attacks` 接入 `high_kick`/`throw`；`boss.gd` 新增 `depth_y`/`_frenzy_timer`/`_weak_point_stun_duration`、单调推进 `new_phase > current_phase`、`hp = maxi(hp - final_dmg, 0)` 先 clamp 再发 `hp_changed`、未命中攻击 roll 设 `0.35s` CD、`slam_damage` 乘 `phase_mult`、`apply_lifesteal` 拦截 `<=0` 且仅在玩家真实掉血时吸血、`_do_summon()` 读取 `summon_count` 分散生成并加入 `"zombies"` 组与连接 `_on_zombie_died`。 |
| **P0-4** | 已修复 | `game.gd` 新增 `_pending_boss_entrances` / `_boss_entrance_gen`（`load_level()` 重置，登场协程全出口安全递减），`_blocking_enemy_alive()` 阻塞存活非 `begging` 普通/变异丧尸、精英、Boss 及登场中 Boss/精英；`_alive_zombie_count()` 忽略 `begging` 丧尸。 |
| **P0-5** | 已修复 | `player.gd` `_current_weather_and_element()` 兼容读取 `weather.preset_name`（回退 `_weather.current_name` / `Weather` 子节点）；`cast_skill()` 伤害乘 `char_atk_mult * get_buff_multiplier("attack")`，跳过 `dying` 敌人，为精英/Boss 增加 `+12.0` 纵深容差（且 `boss.gd`/`elite.gd` 已补 `depth_y` 追踪）。 |
| **P1-1** | 已修复 | `game.gd` `_on_melee_requested()` 与 `_trigger_combo_attack()` 接入 `Economy.combo_damage_mult`。 |
| **P1-2** | 已修复 | `player.gd` `human_torpedo` 改为使用角色 `special_damage × special_damage_mult` 并通过 `_hit_torpedo_corridor()` 按起点圆 + 200px 走廊去重命中。 |
| **P1-3** | 已修复 | `game.gd` `_on_shoot_requested()` 与 `_on_laser_fired()` 补乘 `char_atk_mult`；激光补元素伤害、`ElementDefs.apply_hit()` 与机关命中；`bullet.gd` 火箭 AoE 跳过 `dying`、补 `ElementDefs.apply_hit()` 与机关伤害；`grenade.gd` 跳过 `dying` 并炸机关。 |
| **P1-4** | 已修复 | `game.gd` `_on_item_picked()` 的 `weapon_mg`/`weapon_shotgun` 发给最近存活玩家并使用 `maxi(cur, get_weapon_max_ammo(wn))`，不缩水满级弹夹。 |
| **P1-5** | 已修复 | `player.gd`：① 保留 `energy < MAX_ENERGY`（冒烟断言契约）；② `pick_item()` 允许满气时将含 `energy` 道具存入背包；③ `reset()` 补清 14 项残余状态（含 `carry_item`/`active_element`/`element_time`/`super_armor_time`/`shadow_cloak_time`/`_cloak_fx_t`/`depth_y`/`touch_depth_axis`/`skill_cd`/`_skill_prev_keys`/`gun_locked`/`melee_finisher`/`hits_taken`/`second_wind_used`）并发 `items_changed`；④ `_trigger_turret_support()` 在 `await` 前后加树有效性校验与 `dying` 过滤；⑤ `equip_melee_weapon()` 自动收枪时补发 `weapon_changed("fist")`；`setup_as_bot()` 遵循 `gun_locked`。 |
| **P1-6** | 已修复 | `zombie.gd` `setup()` 读取 `def["damage"]`（`fat`=15 / `delinquent`=12 / `bosozoku`=18）；`elite.gd` `_setup_from_defs()` 独立 `.duplicate()` 碰撞框形状；`game.gd` 新增 `_scale_special_enemy()`（普通/NG+0 剧情保持 400/800，随难度/NG+/关卡/续章/无尽缩放）。 |
| **P1-7** | 已修复 | `game.gd`：① `_on_player_died(who)` 仅非 bot 死亡扣半金币；② 补 `DELINQUENT`/`BOSOZOKU` 及 Boss/精英金币与击杀/悬赏/挑战统计；③ 调试键 `1..5` 限定 `OS.is_debug_build()` 且 `story`/`pack` 模式及关卡存在；④ `no_gun` 同时锁定 P1/P2；⑤ `game_profile.gd` `record_rank`/`best_rank` 支持可选 `pack` 命名空间隔离续章 DLC；⑥ 结算应用 `ng_reward_mult()` 并在结算/无尽/挑战/GameOver 累计 `play_time`；⑦ 教学退出重置 `paused = false` 与 `Economy.reset()`；`tutorial_controller.gd` 使用 `get_max_hp()`；`shop.gd:117` 改用 `Economy.is_skill_owned(item_id)`。 |
| **P1-8** | 已修复 | `vehicle.gd` 摇杆转向改 `absf(axis) > 0.01` 判定、增加 `_require_crouch_release` 与 `0.25s` 上车防抖；`stage_hazard.gd` 火箭传 `dmg=2` 且 `take_damage(dmg)` 累加 `maxi(dmg, 1)`。 |
| **P2-1** | 已修复 | `achievements.gd` `clear_ch1` 限定 `GameProfile.mode == "story"` 且按 `LevelConfig.get_total_waves(1)`（7 波）或 `best_rank(1)` 判定；`tools/balance_audit.py` 改为直接从 `scripts/enemy_defs.gd` 动态解析 HP。 |

---

## 4. Muse 3D 实时渲染 & Gemini 美术资源接入后端契约

### 4.1 身份与键控规则（硬约束）
- **禁止使用中文显示名做索引/映射键**（存在 5 组完全同名角色：`pompadour/thunder_courier`、`fighter/thunder_fist`、`sprinter/thunder_dash`、`tank/thunder_guard`、`bosozoku/thunder_crow`）。
- 全部渲染绑定、端口立绘、动画库、皮肤配置必须以 **11 个 Canonical Character ID**（第 2.1 节）为唯一主键；历史存档兼容调用 `GameProfile.canonical_char_id(id)`。
- **敌人 / 精英 / Boss / 变异体主键**：
  - 普通与人形（5）：`walker`、`runner`、`fat`、`delinquent`、`bosozoku`
  - 变异（7）：`bomber`、`spitter`、`armored`、`screamer`、`leaper`、`vampire`、`giant`
  - 精英（2）：`bosozoku_leader`、`zombie_butcher`
  - Boss（2）：`street_boss`、`final_boss`

### 4.2 动作事件与状态接口（`CombatBus` 14 信号契约 & 节点信号）

1. **原有 7 个 `CombatBus` 信号（Autoload `/root/CombatBus`，签名完全不变）**：
   - `shot_fired(weapon_id: String, muzzle_pos: Vector2, dir: int)`
   - `weapon_switched(weapon_id: String)`（收枪为 `"fist"`）
   - `hit_landed(pos: Vector2, dmg: int, melee: bool, crit: bool, kill: bool)`（暴击口径共用 `CombatBus.is_crit()`）
   - `counter(pos: Vector2, attacker: Node, target: Node)`
   - `boss_enter(boss_id: String, boss_name: String)`
   - `boss_charge(pos: Vector2, style: String)`（`"hit"` / `"dash"` / `"slam"`）
   - `weather_changed(weather_id: String)`
2. **第二轮增量补齐的 7 个 `CombatBus` 信号（零破坏追加，全部按值传参）**：
   - `character_applied(player_index: int, char_id: String, max_hp: int, height_scale: float)`
   - `melee_triggered(player_index: int, action_kind: String, pos: Vector2, dir: int, dmg: int)`（`punch_1..3` / `charge` / `dash_punch` / `kick_1..2` / `jump_kick` / `weapon_swing` / `chainsaw` / `melee`）
   - `skill_cast(player_index: int, char_id: String, skill_id: String, pos: Vector2, dir: int)`（`dnf_uppercut` / `dnf_gale_dash` / `dnf_quake` / `mach_kick` 等 / `awakening`）
   - `player_hurt(player_index: int, char_id: String, dmg: int, hp_left: int, max_hp: int)`
   - `player_stood_up(player_index: int, char_id: String, kind: String)`（`"guts"` / `"second_wind"`）
   - `player_died(player_index: int, char_id: String, pos: Vector2)`
   - `enemy_died(enemy_kind: String, enemy_id: String, pos: Vector2, hit_kind: String)`（`zombie` / `mutant` / `elite` / `boss`）
3. **现有节点级信号**：
   - `Player`：`shoot_requested`、`melee_requested`、`grenade_requested`、`laser_fired`、`special_used`、`hp_changed`、`energy_changed`、`ammo_changed`、`weapon_changed`、`grenade_changed`、`buffs_changed`、`half_zombie_changed`、`stood_up`、`items_changed`、`got_hit`、`died`。
   - `Boss`：`hp_changed(current, max)`、`phase_changed(phase)`、`died(b)`；`Zombie`/`Elite`：`died(node)`。
4. **Muse HD-2D 代码边界（本分支严格未触碰）**：
   - `player.gd` 内 `_apply_height_scale()`、`_setup_sheet()`、`_pose_to_anim()`、`_update_pose_frame()`、`get_muzzle_pos()`、`_update_melee_spr()`、`_draw_ground_shadow_and_aura()` 及 `@onready $Visual/*` 节点路径保持原样。
   - `sprite_sheet.gd`、`aim_frames.gd`、`skin_kit.gd`、`hd2d_lighting.gd`、`backdrop.gd`、`fx.gd`、`weather.gd`、`hud.gd`、`touch_controls.gd`、`scenes/*.tscn`、`assets/*`、`export_presets.cfg`、`docs/plans/*` 零改动。

### 4.3 碰撞判定、物理层、锚点与 2.5D 深度契约

- **物理层/掩码**（实查 `scenes/*.tscn`）：
  - `player.tscn`：`collision_layer = 1`, `collision_mask = 3`；受击框 `RectangleShape2D(26, 44)` × `height_scale`，脚底锚点 **`FEET_Y = 22.1`**。
  - `zombie.tscn`：`collision_layer = 2`, `collision_mask = 3`；受击框 `RectangleShape2D(26, 40)`。
  - `elite.tscn`：`collision_layer = 2`, `collision_mask = 5`（注意与 Boss/Zombie 掩码不同，待协调统一）；受击框基础 `30×50`（屠夫分支放大，已独立 `.duplicate()`）。
  - `boss.tscn`：`collision_layer = 2`, `collision_mask = 3`；受击框 `RectangleShape2D(50, 70)`（脚底偏移 `35.0`）。
  - `bullet.tscn`：`collision_layer = 1`, `collision_mask = 2`；`grenade.tscn`：`collision_layer = 0`, `collision_mask = 1`。
  - 可破坏物与机关 `HitArea`：Layer 4（bit `8`）。
- **2.5D 纵深与渲染排序风险**：
  - `player.gd`：`DEPTH_MIN = -46.0`、`DEPTH_MAX = 34.0`、`DEPTH_SPEED = 148.0`、`DEPTH_HIT_TOLERANCE = 44.0`（`elite.gd` 与 `boss.gd` 已补 `depth_y` 追踪）。
  - 当前 `z_index = 20 + int(depth_y)` 取值区间 **`-26 .. 54`**，与 `REMAKE_ART_DIRECTION.md` 警示的背景层冲突（天空 `-25`、店面 `-18`、前景 `45`）；接入 3D/分层渲染时应将角色渲染排序收敛至独立层或使用 Y-sort/3D Z-buffer，严禁让 `depth_y` 穿插天空或前景层。

### 4.4 关卡/波次/天气/资源依赖与旧代码解耦风险

- **关卡与包接口**：主线 5 关走 `LevelConfig.get_level(1..5)`，续章 3 关通过 `PackLoader.activate_pack("chapter2")` 切换（`GameProfile.mode = "pack"`）；天气读取务必统一使用 `game.weather.preset_name` 与 `ambient_element()`；机关类型固定为 `"puddle"`、`"barrel"`、`"billboard"`。
- **2D 强耦合清单（Muse 替换实时渲染层时需注意）**：
  - `player.gd` 直接操作 `@onready` 2D 节点（`$Visual/Head`, `$Visual/ArmL/R`, `$Visual/LegL/R`, `$Visual/CharaTex`, `CharaSheet`）并从 `SpriteSheet.hand_point()` / `AimFrames.DATA` 计算枪口位置。
  - `zombie.gd`、`elite.gd`、`boss.gd` 直接修改 `$Visual/*` 色块及 `SkinKit.apply()`（含历史 Group A 目录引用如 `onizuka`/`gray`）。
- **Gemini PR `#35`（`art_references/gemini_noncombat/`）接入约束**：
  - 4 张原稿角色板（`orig_fighter/sprinter/tank/bosozoku`）**仅作 3D 建模/材质比例参考，严禁切图塞入 2D 战斗帧表**。
  - 8 张高清非战斗立绘/头像（`432×576` / `256×256` WebP）按 Canonical ID 挂载至选人/结算/对话框等非战斗 UI，不参与受击框与动作帧。
  - 3 张黄昏街景材质/道具参考图仅作 3D 场景材质与道具贴图参考。

---

## 5. 验证情况与未验证项

### 已验证（自动化 / 静态实查）
- 全部核心后端脚本与场景文件已通读实查。
- `#37` @ `93d558f` 的 CI `51951141377`：导入成功，但冒烟在约 2 秒内以 Illegal instruction / 132 退出。复跑确认根因是 `tests/test_combat_fixes.gd` 四处无法推断类型的 `:=`（`b_dying`、`dmg_storm`、`dmg_clear`、`dmg_buff`），脚本 Parse Error 后 `run_suite` 无法调用；CI 步骤因 `bash -e` 未打印 `/tmp/smoke.log`，所以只看到 132。
- Grok Build 接力后：Godot 4.3 headless 导入通过；`tests/smoke.gd` 打印 `save version ok`、`combat fixes ok`、`== 全部通过 ==`，日志无 `SCRIPT ERROR` / `Parse Error`。`tests/test_combat_fixes.gd` 覆盖 P0-1..P0-5、P1 回归与 7 个新增 CombatBus 信号的实际 emit。
- `python -m unittest discover -s tools -p "test_*.py"` 与 `python tools/balance_audit.py` 通过。11 个角色 ID、存档文件名与既有玩法契约未改。

### 未验证项（如实标注）
- **未在真机 Android 上进行端到端手玩/触控/渲染帧率实测**；本接力不接 Android 适配。
- **未接入 Muse HD-2D 渲染分支**：14 信号契约已在 headless 回归中实际发出，前端联调仍待 Muse。
- 冒烟退出时仍有既有的 Tweener / ObjectDB / resource leak 警告，与 `#36` 绿灯日志同类，未当作通过条件。
- 仓库当前 `tools/android_release_check.py` 对 Group A 旧素材仍报发布阻断，属既有发布门槛，不在本后端接力范围内。
