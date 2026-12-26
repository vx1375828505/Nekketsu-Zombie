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

### 3.2 待 Dot & Muse 协调后落盘的共用核心文件最小补丁清单（本 PR 未改动）

| 优先级 | 文件与精确行号 | 漏洞现象 / 运行链路证据 | 影响 | 建议最小补丁方向 |
| --- | --- | --- | --- | --- |
| **P0-1** | `scripts/game.gd:260,871,1037,1143,1205`；`scripts/player.gd:1684`；`scripts/vehicle.gd:97` | 仅判断 `is Zombie`，但 `Elite` 与 `Boss` 直接继承 `CharacterBody2D`。更严重的是贴脸 Boss 按射击触发 `_enemy_close_in_front()`（查 `"zombies"` 组为真）→ 转为近战踢 → `_on_melee_requested()` 跳过 Boss → **贴脸 Boss 按射击 0 伤害**；P1 死亡后 `Elite`/`Boss` 也不切换目标到 P2。 | 拳脚/连携/援护/半尸血喷/载具自爆全打不到精英与 Boss；双人 P1 死后精英/Boss 呆滞。 | 统一改为 `is_in_group("zombies") and not is_queued_for_deletion()` 并按 `has_method("take_damage")` / `"dying"` 字段判活。 |
| **P0-2** | `scripts/player.gd:1646-1648`；关联 `game.gd:176,187`、`player.gd:991,2011,2036,2047,2084` | `Player.heal()` 写死 `mini(hp + amount, MAX_HP)` (`100`)。高血量/高等级角色（如 Lv1 `tank` 140 HP 或 Lv10 `pompadour` 136 HP）在 130 HP 时吃食物或触发木元素回血（+3）反而**掉血至 100**。 | 越级/坦克角色回血倒扣血；HUD 开局最大血量显示错位。 | 在 `player.gd` 提供统一 `get_actual_max_hp()` 方法并在 `heal()`/HUD/AI 判定中替换常量 `MAX_HP`。 |
| **P0-3** | `scripts/boss.gd:25,128,314-329,384-392,727,767-790` | ① `enemy_defs.gd` 未把 `throw`/`high_kick` 配进阶段 `attacks`（死代码），`lifesteal_frenzy` 未实现；② `_check_phase()` 用 `new_phase != current_phase`，吸血越过 33%/66% 线后**阶段倒退**；③ `_do_summon()` 未执行 `z.add_to_group("zombies")` 且未连 `z.died` 到 `game._on_zombie_died`，亦忽略 `summon_count`；④ `_decide_attack()` 未命中 roll 时不设 CD（60Hz 重骰）；⑤ `POSE_DURATION = 1.5` vs 配置 `3.0`；⑥ `slam_damage` 漏乘 `damage_mult`；⑦ `hp_changed` 先发负值再 clamp。 | Boss 阶段反复回退；召唤小怪打不中/无分数金币；弱点窗口减半；动作节奏异常。 | ① 阶段推进改 `new_phase > current_phase`；② 召唤复用 `game` 回调或补 `add_to_group("zombies")`；③ 未中 roll 给短间隔（如 `0.25s`）；④ 对齐 `stun_duration` / `damage_mult` / `hp` clamp。 |
| **P0-4** | `scripts/game.gd:479-482` | 波次清空仅等 `_blocking_enemy_alive()`（Boss/精英），刷完最后一只怪 3 秒后直接跳波/通关，场上仍可残留 12+ 普通/巨型丧尸。 | 无精英/Boss 的波次与主线第 1 关可不杀怪拖时间过关。 | 将存活普通/变异丧尸计入阻塞条件（或在 `WAVE_BREAK` 倒计时前确认清场）。 |
| **P0-5** | `scripts/player.gd:2510-2517,2529-2615` | `_current_weather_and_element()` 读 `sc._weather.current_name`，但 `game.gd` 成员名为 `weather`、`weather.gd` 属性名为 `preset_name`，**恒返回 `["clear", active_element]`**；DNF 3 主动技也漏乘 `char_atk_mult`/`chili_rice`；`Elite`/`Boss` 缺 `depth_y`（默认 0），上路边缘（`depth_y < -44`）打空。 | 3 个主动技的天气元素联动 100% 失效；技能吃不到角色攻击与辣椒饭加成。 | 读取 `sc.get("weather")` 与 `w.get("preset_name")`；补充攻击倍率与 `Elite`/`Boss` `depth_y` 属性或放宽判定。 |
| **P1-1** | `scripts/economy.gd:207`（注释已写明未接入） | `Economy.combo_damage_mult`（`skill_combo_plus`，200 金币）在 `player.gd`/`game.gd` 全库零读取。 | 玩家花 200 金币买到无效果道具。 | 在近战/连击伤害结算处读取 `Economy.combo_damage_mult`。 |
| **P1-2** | `scripts/player.gd:592-605` | `human_torpedo` 硬编码伤害 `8`，忽略 `thunder_crow` 的 `special_damage: 10` 及 `Economy.special_damage_mult`，且在冲刺前原地判定。 | `thunder_crow` 与必杀强化书对此技无效。 | 改为读取角色 `special_damage * Economy.special_damage_mult` 并对齐冲刺判定位置。 |
| **P1-3** | `scripts/game.gd:768,787`；`scripts/bullet.gd:111-122` | 枪械/激光漏乘 `char_atk_mult`；激光与火箭漏 `ElementDefs.apply_hit()`（激光还漏元素伤害）。 | 高攻角色持枪无加成；元素流派在激光/火箭断裂。 | 补传 `char_atk_mult` 与 `ElementDefs.apply_hit()`。 |
| **P1-4** | `scripts/game.gd:1254-1262` | 拾取 `weapon_mg`/`weapon_shotgun` 硬编码 `120`/`24` 且恒发给 P1。 | 倒扣满级武器弹夹上限（Lv3 应为 `210`/`42`）。 | 按 `Weapons` 基础弹夹乘 `GameProfile.weapon_clip_mult()` 并发给拾取者。 |
| **P1-5** | `scripts/player.gd:1496,2222,1722,2404,2294` | ① L1496 `energy < MAX_ENERGY` 导致满气(100)禁根性起身；② L2222 `and not e.has("energy")` 阻断 `food_noodles`/`energy_drink`/`dragon_pill` 入背包；③ L1722 `reset()` 漏清 `carry_item`/`active_element`/`element_time`/`super_armor_time`/`shadow_cloak_time`/`depth_y`/`skill_cd`/`gun_locked`/`melee_finisher`/`hits_taken`/`second_wind_used`；④ L2404 炮台 `await` 后可能空树崩溃；⑤ L1356/装备近战武器未发 `weapon_changed("fist")`。 | 满气反被秒杀；道具栏规则违背配置；重开残存无敌/隐身/元素/CD。 | 去掉 `energy < MAX_ENERGY`；核对 `bag: true` 规则；补全 `reset()` 字段；`await` 后加 `is_inside_tree()` 检查；补 emit。 |
| **P1-6** | `scripts/zombie.gd:setup()`；`scripts/game.gd:558-561,1915`；`scripts/elite.gd:146,151` | ① `zombie.gd` 未读 `def["damage"]`；② `_zombie_toughness_mult()` 仅加在普通怪，后期第 4 关第 9 波普通 `fat`（94 HP）反超 `zombie_butcher`（90）和 `bosozoku_leader`（60）；③ `elite.gd` 未 `.duplicate()` 碰撞形状，多个精英共用 `RectangleShape2D`。 | 数值曲线倒挂；精英碰撞框相互覆盖。 | 需 Dot 拍板是否按原定表启用 `def["damage"]` 与精英/Boss 缩放；`elite.gd` 启动时 `.duplicate()`。 |
| **P1-7** | `scripts/game.gd:1365-1377,1428-1439,1643,1760,1885-1904`；`scripts/tutorial_controller.gd:195`；`scripts/shop.gd:117` | ① 人机 P2 死亡也调 `_on_player_died` 扣 P1 一半金币；② 击杀掉落漏 `DELINQUENT`/`BOSOZOKU`，精英/Boss 死亡漏金币与统计；③ 调试快捷键 `1..5` 全模式生效（续章 3 关按 4/5 越界）；④ `no_gun` 挑战不锁 P2 人机；⑤ `record_rank(current_level, rank)` 主线 1–3 与续章 DLC 1–3 键冲突；⑥ `ng_reward_mult()` 未用于结算奖励、`play_time` 未累计；⑦ 教学结束未调 `Economy.reset()`；⑧ `tutorial_controller.gd:195` `"max_hp" in _player` 恒假（免死失效）；⑨ `shop.gd:117` 仍只查 `purchased_skills.has()`。 | 经济与结算一致性受损；商店重开后已购必杀书仍显示可买（虽已在后端拦截扣款）。 | `shop.gd:117` 直接改用本 PR 新增的 `Economy.is_skill_owned(item_id)`；其余按清单分批协调修补。 |
| **P1-8** | `scripts/vehicle.gd:139,149`；`scripts/stage_hazard.gd:241-246,367` | ① `signi(int(axis))` 在触控摇杆 `0 < axis < 1` 时变 `0`（子弹静止/炮塔消失），下蹲上车同帧触发下车；② 连锁油桶爆炸传 `dmg=2` 被忽略，近战/手雷/火箭/激光无法打爆机关。 | 移动端载具与机关交互缺陷。 | 改用 `signf(axis)` 并加乘降按键沿防抖；机关补 `take_damage` 累伤与多武器命中入口。 |
| **P2-1** | `scripts/achievements.gd:150`；`tools/balance_audit.py` | ① `clear_ch1` 仍按旧版 `current_wave >= 5` 判定，无尽/挑战(`start_wave=8`) 也会误触发（主线 1 关现为 7 波），待 Dot 确认口径后再改；② `tools/balance_audit.py` 硬编码过期 HP 表，建议改为从 `enemy_defs.gd` 动态解析。 | 成就误解锁与审计脚本失真。 | 待 Dot 确认口径后在后续小 PR 同步。 |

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

### 4.2 动作事件与状态接口（`CombatBus` & 节点信号）

1. **现有 `CombatBus`（Autoload `/root/CombatBus`，7 个信号，保持签名不破坏）**：
   - `shot_fired(weapon_id: String, muzzle_pos: Vector2, dir: int)`
   - `weapon_switched(weapon_id: String)`（收枪为 `"fist"`）
   - `hit_landed(pos: Vector2, dmg: int, melee: bool, crit: bool, kill: bool)`（暴击口径共用 `CombatBus.is_crit()`）
   - `counter(pos: Vector2, attacker: Node, target: Node)`
   - `boss_enter(boss_id: String, boss_name: String)`
   - `boss_charge(pos: Vector2, style: String)`（`"hit"` / `"dash"` / `"slam"`）
   - `weather_changed(weather_id: String)`
2. **现有节点级信号**：
   - `Player`：`shoot_requested`、`melee_requested`、`grenade_requested`、`laser_fired`、`special_used`、`hp_changed`、`energy_changed`、`ammo_changed`、`weapon_changed`、`grenade_changed`、`buffs_changed`、`half_zombie_changed`、`stood_up`、`items_changed`、`got_hit`、`died`。
   - `Boss`：`hp_changed(current, max)`、`phase_changed(phase)`、`died(b)`；`Zombie`/`Elite`：`died(node)`。
3. **3D 实时渲染接入缺口（建议后续协调以增量信号补齐，零破坏兼容）**：
   - 玩家动作起点事件：拳击 1/2/3 段、踢击 1/2 段、跳踢、蓄力重击、近战武器挥舞、投掷物出手；
   - 技能/奥义演出事件：`cast_skill(0..2)`、个人必杀释放（携带 `skill_id`）、觉醒大招 cut-in（携带 `char_id`/`awakening_style`）；
   - 玩家状态变化事件：受击硬直/击飞、格挡成功、半尸化切换、根性起身；
   - 敌人/Boss 动作事件：前摇 telegraph 起止、躲避、胖子突进、暴走冲刺、砸地、格挡、嘲讽、阶段切换硬直姿态、`begging` 求饶、`death_kind`（子弹/近战/爆炸/雷/火/冰）；
   - 连续地面坐标推送：`(x, depth_y, air_y, facing)`（供 3D 摄像机投影与脚底贴地，不直接读 2D `$Visual`）。

### 4.3 碰撞判定、物理层、锚点与 2.5D 深度契约

- **物理层/掩码**（实查 `scenes/*.tscn`）：
  - `player.tscn`：`collision_layer = 1`, `collision_mask = 3`；受击框 `RectangleShape2D(26, 44)` × `height_scale`，脚底锚点 **`FEET_Y = 22.1`**。
  - `zombie.tscn`：`collision_layer = 2`, `collision_mask = 3`；受击框 `RectangleShape2D(26, 40)`。
  - `elite.tscn`：`collision_layer = 2`, `collision_mask = 5`（注意与 Boss/Zombie 掩码不同，待协调统一）；受击框基础 `30×50`（屠夫分支放大）。
  - `boss.tscn`：`collision_layer = 2`, `collision_mask = 3`；受击框 `RectangleShape2D(50, 70)`（脚底偏移 `35.0`）。
  - `bullet.tscn`：`collision_layer = 1`, `collision_mask = 2`；`grenade.tscn`：`collision_layer = 0`, `collision_mask = 1`。
  - 可破坏物与机关 `HitArea`：Layer 4（bit `8`）。
- **2.5D 纵深与渲染排序风险**：
  - `player.gd`：`DEPTH_MIN = -46.0`、`DEPTH_MAX = 34.0`、`DEPTH_SPEED = 148.0`、`DEPTH_HIT_TOLERANCE = 44.0`。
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
- 全部核心后端脚本与场景文件已通读实查（行号均对应 `cf5e51b` 基线）。
- `tests/test_system_audit.gd` 已接入 `tests/smoke.gd`，在 GitHub Actions Godot headless CI 覆盖：
  - 4 项纯后端修复的回归断言（无尽精英轮换、非法武器升级不扣钱、`calc_rank` 除零保护、负/零金币与空玩家保护、跨重启持久必杀书防重购、`achievements` 累计击杀/手雷统计/退波与死亡防白嫖/重置清理）。
  - 11 角色属性与别名契约、全部 `book_*` 映射、8 关（主线 5 + 续章 3）波次非空契约、`EnemyDefs`/`Weapons`/`ElementDefs`/`CombatBus` 7 信号完整性。
- `python3 -m unittest discover -s tools -p "test_*.py" -v` 与 `python3 tools/android_release_check.py` 本地执行通过（详见 PR 描述与 CI Run 记录）。

### 未验证项（如实标注）
- **无本地 Godot 4 可执行文件**：Godot 回归测试以 GitHub Actions `test` job 实跑为准。
- **未在真机 Android 上进行端到端手玩/触控/渲染帧率实测**。
- **未接入 Muse 3D 实时渲染分支**（远端尚未推送对应分支），第 4.2 节增量事件建议待 Muse 给出前端视图接口后联合联调确认。
- **共用核心文件（第 3.2 节 P0/P1）尚未落盘修改**，待 Dot 与 Muse 协调排期后再单独提补丁 PR 验证。
