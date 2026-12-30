# 《热血僵尸》关卡 5 → 8 结构缺口与后端核查报告

> **审计基线**：PR `#41` 已验头 `3508691d98ba6171d3fd5e66c84498f207ea110a`（分支 `ai/antigravity/zombie-stage5to8-audit`）  
> **任务边界**：仅核查关卡后端配置（`level_config` / `dlc` / `pack_loader` / 解锁 / 波次 / 存档 / 场景与资源依赖）及补充回归单测；不重拆 `#41` 解耦模块、不改 `#40` 美术、不改 Codex `#42` 图集/前端拼装，不合 `main`、不发版，不对未定 6–8 关主线/美术/玩法进行杜撰补齐。

---

## 1. 「实际登记 5 关」与「目标 8 关」口径差异溯源

全仓之所以同时出现「5 关」与「8 关」两套表述，原因在于**主线与续章采用了「5 + 3 DLC 剧情包」分离注册结构**：

1. **主线战役（`LevelConfig.LEVELS`，共 5 关 `1..5`）**
   - 定义位置：`scripts/level_config.gd`（行 `1..130`），对应场景 `res://scenes/level1.tscn` ～ `res://scenes/level5.tscn`。
   - 数据契约护栏：`tests/smoke.gd:1005` 明确断言 `LevelConfig.get_level(6).is_empty()`；`tests/test_system_audit.gd:284-291` 校验主线 5 关波次 `{1: 7, 2: 8, 3: 8, 4: 9, 5: 3}`。
2. **历史已确认的第 6–8 关（`dlc/chapter2/pack.gd`，共 3 关 `chapter2:1..3`）**
   - 定义位置：`dlc/chapter2/pack.gd`（V3.6 落地，包 ID `"chapter2"`、名称 `"续章：黄昏暗流"`），由 `PackLoader`（`scripts/pack_loader.gd`）挂载，按本地索引 `1..3` 对应「黄昏地铁站 / 白岳附属医院 / 黄昏货柜码头」，对应路线图阶段 5.4（`docs/plans/完整游戏路线图.md:74`）、`docs/plans/数值平衡表.md:1,3,14-16` 与 `tools/balance_audit.py` 的「主线 5 关 + 续章 DLC 3 关 = 8 关」口径。
   - 切换方式：仅当玩家从标题页进入「剧情包」（`PackMenu` -> `PackLoader.activate_pack("chapter2")`）将 `ProfilePort.mode()` 切为 `"pack"` 时，`LevelConfig.get_level(1..3)` 与 `StoryData.get_story(...)` 才切换到续章 3 关（对应目标体系中的第 6–8 关）。

---

## 2. 实际已存在的 ID / 配置 / 路径 / 依赖清单

### 2.1 全 8 关关卡登记与后端配置对照

| 逻辑序号 | 注册位置与键 | 关卡名 / 副标题 | 波数 / `segment` | `bgm`（`assets/audio/bgm/*.ogg`） | `backdrop` / `backdrop2` | `weather` / `weather2` | `scene` 映射 | `hazards` | Boss / 精英 ID |
|---|---|---|---|---|---|---|---|---|---|
| 1（主线 1） | `LevelConfig.LEVELS[1]` | 黄昏町街道 / 鞋柜区·异变始动 | 7 / `"后巷"` | `street` | `city4` / `city1` | `dusk_wind` / `storm` | `res://scenes/level1.tscn`（独立） | `barrel@540`, `puddle@880`（2 处） | 无 |
| 2（主线 2） | `LevelConfig.LEVELS[2]` | 白鹰高中 / 教室与走廊 | 8 / `"体育馆"` | `school` | `city2` / `city2_pale` | `rain` / `blizzard` | `res://scenes/level2.tscn`（独立） | `puddle@460`, `billboard@820`（2 处） | `zombie_butcher` |
| 3（主线 3） | `LevelConfig.LEVELS[3]` | 暴走族聚集地 / 天台与体育馆 | 8 / `"暴走族总部"` | `bosozoku` | `city1` / `city1_pale` | `storm` / `tornado` | `res://scenes/level3.tscn`（独立） | `barrel@460`, `billboard@860`（2 处） | `street_boss` |
| 4（主线 4） | `LevelConfig.LEVELS[4]` | 白岳制药工厂 / 商店街·霓虹夜 | 9 / `"地下实验室"` | `factory` | `factory` / `factory` | `toxic_fog` / `quake` | `res://scenes/level4.tscn`（独立） | `puddle@420`, `barrel@760`（2 处） | `bosozoku_leader`, `zombie_butcher` |
| 5（主线 5） | `LevelConfig.LEVELS[5]` | 终章·最终 Boss 战 / 工厂深处·终局 | 3 / 无 | `final` | `city3` / `city3_pale` | `heatwave` / `storm` | `res://scenes/level5.tscn`（独立） | `barrel@380`, `puddle@640`, `barrel@920`（3 处） | `final_boss` |
| 6（续章 1） | `chapter2.levels()[1]` | 黄昏地铁站 / 末班车月台·漏电封锁 | 6 / `"地下隧道"` | `bosozoku`（复用） | `subway` / `subway` | `subway_flicker` / `toxic_fog` | `res://scenes/level1.tscn`（复用） | `puddle/barrel/billboard/puddle/barrel`（5 处） | `zombie_butcher` |
| 7（续章 2） | `chapter2.levels()[2]` | 白岳附属医院 / 急诊走廊·白雾异变 | 6 / `"隔离病房"` | `school`（复用） | `hospital` / `hospital` | `hospital_mist` / `storm` | `res://scenes/level2.tscn`（复用） | `barrel/puddle/billboard/barrel/puddle`（5 处） | `bosozoku_leader` |
| 8（续章 3） | `chapter2.levels()[3]` | 黄昏货柜码头 / 深夜泊位·截断走私船 | 5 / `"主泊位"` | `final`（复用） | `harbor` / `harbor` | `harbor_gale` / `storm` | `res://scenes/level5.tscn`（复用） | `barrel/puddle/billboard/barrel/billboard`（5 处） | `final_boss` |

### 2.2 配套依赖已存在情况

- **天气与调色（`scripts/weather.gd` & `dlc/chapter2/pack.gd`）**：`subway` / `hospital` / `harbor` 调色键与 `subway_flicker` / `hospital_mist` / `harbor_gale` 天气预设均已在 `pack.gd:register()` 注册，且 `scripts/element_defs.gd:68,78,80` 已接入上述 3 个天气的元素联动。
- **光影主题（`scripts/hd2d_lighting.gd:21-60`）**：`THEME_PALETTES` 已完整定义全部 8 个主题（`city1..4`, `factory`, `subway`, `hospital`, `harbor`）。
- **背景配置与资产（`scripts/backdrop.gd` & `assets/backgrounds/` & `tools/v40_asset_pack/`）**：
  - `Backdrop.SETS` 已含 8 套键；其中 `subway`（`feet: 222, scroll: [0.85]`）、`hospital`（`feet: 224, scroll: [0.85]`）、`harbor`（`feet: 222, scroll: [0.85]`）已在 `backdrop.gd:17-19` 按 V4.0 全景参数登记。
  - Git 仓库内的 `assets/backgrounds/{subway,hospital,harbor}/` 存有 V3.6 4 层 `.svg`；CI / 打包阶段由 `tools/fetch_v40_assets.py` 从 `tools/v40_asset_pack/ai_art_*.b64` 解出 `assets/backgrounds/{subway,hospital,harbor}/bg_full.png`（`320×180` 全景图）。
- **剧情与头像（`dlc/chapter2/pack.gd:164-238` & `scripts/story_data.gd:35-46`）**：
  - 续章已完整提供 `opening`、`level_intro[2..3]`、`level_outro[1..2]`、`segment["1:地下隧道"|"2:隔离病房"|"3:主泊位"]`、`boss_intro["zombie_butcher"|"bosozoku_leader"|"final_boss"]`、`boss_defeat["zombie_butcher"|"bosozoku_leader"]`、`ending_good`、`ending_normal`。
  - `StoryData.NPC_PORTRAITS` 已将续章出场角色 `"小雪"`、`"食堂大叔"`、`"改造兵"`、`"护士长"`、`"码头老大"` 映射至 `res://assets/portraits/*.svg`（9 张 SVG 头像文件均在 `assets/portraits/` 实存）。
- **存档与通关隔离（`scripts/game_profile.gd:93,98,475-522`）**：
  - 主线评价写入 `"1".."5"`，续章评价写入 `"chapter2:1".."chapter2:3"`；续章通关单独记录在 `pack_clears["chapter2"]`；无 `"pack_clears"` 的旧版本 `profile.json` 读取时自动补默认空字典，兼容无损。

---

## 3. 本分支已确证并修复的后端缺陷（Draft 独立修复）

1. **`dlc/chapter2/pack.gd` `register()` 覆盖 V4.0 全景背景参数（高危）**
   - **成因**：`scripts/title.gd:14` 启动即调用 `PackLoader.ensure_loaded()`，触发 `dlc/chapter2/pack.gd` 的 `register()`；原代码无条件调用 `Backdrop.register_set("subway"|"hospital"|"harbor", ...)`，将 `scripts/backdrop.gd:17-19` 中 V4.0 的 `scroll: [0.85]` 与 `feet: 222/224/222` **静默覆盖**为 V3.6 4 层 SVG 参数（`scroll: [0.1, 0.4, 0.75, 1.0]` / `[0.08, ...]` / `[0.05, ...]`，`feet: 212/216/214`）。当 `bg_full.png` 存在时（`Backdrop.build()` 单张加载优先使用 `scroll[0]`），背景卷动倍率被压成 `0.05～0.1` 近乎静止，且脚线错位 `8～10` 像素。
   - **修复**：改为先检测 `Backdrop.SETS_25D.has(bg_key)` 或 `bg_hd.png` / `bg_full.png` 是否存在；仅当不存在高清/2.5D/全景资产时才注册 V3.6 4 层 SVG 回退配置，否则保留 `Backdrop.SETS` 中已有的 `[0.85]` 与 `222/224/222`。
2. **`scripts/level_config.gd` `get_total_waves()` 空关卡边界返回值矛盾**
   - **成因**：`LevelConfig.get_level(6)`（主线模式）及 `LevelConfig.get_level(4)`（`chapter2` 模式）均返回 `{}` 且 `get_wave_config(...)` 返回 `{}`，但 `get_total_waves(level_index)` 对空配置缺省返回 `5`。
   - **修复**：当 `get_level(level_index).is_empty()` 时返回 `0`，使 `get_level` / `get_wave_config` / `get_total_waves` 边界契约一致（不改动 1–5 关与续章 1–3 关任何数值）。
3. **回归单测补强（`tests/test_system_audit.gd`）**
   - 新增 `_test_stage_5_to_8_contracts(tree, tmp_dir)`，覆盖：主线 `1..5` 与第 `6` 关空边界（`get_total_waves(6) == 0`）、`chapter2` 重复 `register()` 不覆盖 `Backdrop.SETS` 全景参数、全部 8 个 `HD2DLighting` 主题（补齐 `tests/smoke.gd:2135` 遗漏的 `"hospital"`）、续章 `1..3` 场景/波次/BGM/天气/机关/变异与 Boss ID、`StoryData` 说话人头像映射及 `GameProfile` 旧档兼容与 `chapter2:*` 评级隔离。

---

## 4. 明确缺失项与待作者确认清单（按边界暂停实现）

以下缺口涉及新关卡场景美术、主线流程拍板、角色立绘或玩法/数值定义，依据红线**不杜撰、不擅自改动**，整理精确缺口供作者拍板：

| 缺口类别 | 缺失实体 / ID / 路径 | 现状与阻断说明 | 需要哪方确认 / 供货 |
|---|---|---|---|
| **独立关卡场景文件** | `scenes/level6.tscn`、`scenes/level7.tscn`、`scenes/level8.tscn` | 仓库 `scenes/` 仅存在 `level1.tscn` ～ `level5.tscn`。续章 3 关通过字符串路径复用 `level1`/`level2`/`level5`。其中 `harbor` 复用 `level5.tscn` 时，场景内 `Props/Destructibles`（`EnergyTankL` / `EnergyTankR` / `EnergyCapsule`）不在 `use_backdrop` 隐藏清单（`FarLayer`/`MidLayer`/`NearLayer`/`Decor`），码头关仍保留白岳能量罐可破坏物 | 作者确认：维持 DLC 复用场景，或要求独立建模/制作 `level6..8.tscn` |
| **2.5D 分层与 HD-2D 资产** | `assets/backgrounds/{subway,hospital,harbor}_25d/`、`bg_hd.png`、`Backdrop.SETS_25D["subway"|"hospital"|"harbor"]` | `SETS_25D` 仅注册 `city4` / `city1` / `factory`（`city2`、`city3`、`subway`、`hospital`、`harbor` 均未入 `SETS_25D`）。`origin/pr/35` 中 `art_references/gemini_noncombat/batch2_npcs_stages/stages/{subway,hospital,harbor}_hd2d.webp` 为单张静帧参考图（1280×720 / 960×540），未拆成多层视差条带且未整合 | 美术条线 / 作者确认：是否将 6–8 关升级为多层 2.5D 视差套（并明确是否拆分 `PR #35` 参考图） |
| **主线 1–8 直通 vs 剧情包隔离** | `LevelConfig.LEVELS[6..8]`、`GameProfile.unlocked_levels`、选关界面 | `GameProfile` 无自由选关解锁表，主线与续章互相独立；`tests/smoke.gd:1005` 显式锁死 `LevelConfig.get_level(6).is_empty()` | 作者确认：保留「主线 5 + 续章 `chapter2` 3」分包结构，还是将 6–8 合并进主线 `LEVELS` 顺序通关 |
| **续章专属 BGM 与 Boss 实体** | 续章独立 `.ogg`、独立 `EnemyDefs`Boss（码头老大等） | 续章 `bgm` 复用 `bosozoku.ogg`/`school.ogg`/`final.ogg`；Boss/精英机械实体复用 `zombie_butcher`/`bosozoku_leader`/`final_boss`，仅对话名与头像切换 | 作者确认：是否需要新曲目或独立 Boss 技能/数值表 |
| **11 角色剧情名字/头像全覆盖** | `StoryData.HERO_NAMES` 与 `StoryData.PORTRAITS` 缺失 `thunder_courier`、`thunder_fist`、`thunder_dash`、`thunder_guard`、`thunder_crow` | `scripts/story_data.gd:15-32` 仅登记 6 个角色 ID；选 `thunder_*` 进入主线或续章剧情时，台词称呼回退 `"急使"`，头像返回空字符串 | 作者 / 美术 / Codex 确认：补充 5 名原创角色剧情称呼及头像资源映射 |
| **`DlcRegistry` 关卡结构化登记** | `DlcRegistry.get_all_levels()`（`scripts/dlc_registry.gd:80-81`） | `PackLoader` 写入 `"contents": {"levels": lvl_names}` 仅为显示名字符串数组，全仓 `scripts/` 无调用方，未与 `LevelConfig` 联动 | 后续若做多外部 DLC 管理界面再统一对齐数据结构 |

---

## 5. 跨模块异常与 PR 冲突预警（仅报告，未越界改动）

1. **`scripts/game.gd`（编排层，保留不动以避免干扰 `#41` 基线）**
   - **进入 `"pack"` 模式首关重复建背景**：`game.gd:116-122`（`_ready`）与 `game.gd:449-466`（`_begin_first_level`）都会调用 `lv0.use_backdrop(...)`，造成首关背景重复构建与淡入；若测试或入口未先调用 `PackLoader.activate_pack()`，`_ready()` 会先短暂加载主线 1 关 `"city4"` 再切换 `"subway"`。
   - **无尽模式随机池仅 1–5 关**：`game.gd:1717` `idx = 1 + randi() % 5`，`subway`/`hospital`/`harbor` 不会在无尽模式轮换。
   - **续章通关横幅文案**：`game.gd:749` 在 `"pack"` 模式下仍显示 `"终章通关！热血僵尸完结！"` 并触发 `advance_ng_plus()`（`game.gd:759`）。
   - **调试跳关键仅 `1..5`**：`game.gd:1494-1500` 仅绑定 `KEY_1..KEY_5`。
2. **`tests/smoke.gd:2135`（`#40` 与 `#42` 共同修改该文件，本分支未动）**
   - `HD2DLighting` 验证循环写死 `["city1", "city2", "city3", "city4", "factory", "subway", "harbor"]`，漏检 `"hospital"`；本分支已在 `tests/test_system_audit.gd` 中补测 `"hospital"`，实现零冲突验证。
3. **与 `#40` / `#42` 变更面隔离核验**
   - `#40` 修改 `scripts/level_config.gd:13`（`"backdrop": "dusk_town"`）及 `scripts/backdrop.gd`；本分支仅改动 `scripts/level_config.gd` 末尾 `get_total_waves`（行 `162-166`），无行级重叠，且完全未触碰 `scripts/backdrop.gd`、`scripts/game.gd`、`scripts/touch_controls.gd`、`assets*`、`tests/smoke.gd` 及 `#41` 解耦模块。
