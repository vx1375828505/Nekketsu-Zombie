# 《热血僵尸》Z-ART-LONG 真实美术缺口清点表（Gemini 独立美术分支 PR #35）

> **职责边界（对齐 2026-12-28 #858 分工）**：Gemini 专注 **敌人/Boss、8 关卡无缝分层场景、道具/可破坏物、NPC 对话立绘、UI 缺件**；不修改生产游戏代码（`assets/`、`scripts/`、`scenes/`），不重复制作 Muse（PR #40 / `Z-REMAKE-01`）负责的 11 位可玩主角及专属技能 VFX。
>
> **统一 HD-2D 规范**：非 Q 版真实比例 32-bit 街机像素风；脚底居中锚点 `(0.5, 1.0)`；默认面朝右；战斗动作 `12 FPS` / 待机 `8 FPS`；全部为项目原创资产（无未授权老游戏提取素材）。

---

## 一、敌人、精英与 Boss（对照 `scripts/enemy_defs.gd` 全量 16 类）

| 类别 | ID | 中文名 | 现有仓库状态 | 复用/来源 | 当前状态 | 缺失核心内容与交付规范 |
|---|---|---|---|---|---|---|
| 普通丧尸 | `walker` | 普通丧尸 | 旧 21×34 零散帧；#40 已有 12 动作 158 格（113 独立帧）；PR #35 有 34 槽位（32 独立帧） | 复用 `#40` (`c2348e3`) + PR #35 `zombie_normal_hd2d_sheet.png` | **已合格/复用（待补2过渡帧）** | 不重复制作基础普通丧尸，显式标注复用槽位并补齐 2 处过渡帧 |
| 普通丧尸 | `runner` | 疾跑丧尸 | 旧 32×32 低分帧 | 原创补齐 | **缺失** | HD-2D 独立多帧图集：待机/前倾狂奔/红眼冲刺预警(`runner_dash`)/扑咬/受击/倒地/起身/死亡 |
| 普通丧尸 | `fat` | 肥胖丧尸 | 旧 25×36 低分帧 | 原创补齐 | **缺失** | HD-2D 独立重型图集：重步/蓄力重扑(`fat_lunge`)/撕咬/受击/倒地/死亡 |
| 人形敌人 | `delinquent` | 不良少年 | 旧 28×38 低分帧 | 原创补齐 | **缺失** | HD-2D 独立图集：挑衅/逃跑/求饶/内讧/近战拳脚/受击倒地 |
| 人形敌人 | `bosozoku` | 暴走族 | 旧 33×35 低分帧 | 原创补齐 | **缺失** | HD-2D 独立图集：特攻服木刀或铁管近战冲撞(`melee_dash`)/受击/倒地 |
| 精英怪 | `bosozoku_leader` | 暴走族干部 | 极缺（每态仅 1 帧，约 50×36px） | 原创补齐 | **缺失（高优）** | HD-2D 完整多帧图集：待机/霸体冲撞(`melee_dash`)/侧闪子弹(`dodge_bullets`)/连击/受击/死亡 |
| 精英怪 | `zombie_butcher` | 丧尸屠夫（食堂大叔） | 极缺（每态仅 1 帧，约 49×40px） | 原创补齐 | **缺失（高优）** | HD-2D 完整多帧图集：持大砍刀/大范围横扫劈砍(`swing_aoe`)/嗜血狂暴(`high_lifesteal`)/受击/死亡 |
| Boss | `street_boss` | 黑雷夜鸦啼·鬼冢改造体 | 完全缺失独立图集 | 原创补齐 | **缺失（高优）** | HD-2D 3 阶段 Boss 全套动作：拳连击/高踢/投技/冲锋/泰山压顶/吸血狂暴/召唤小弟/3秒破防虚弱(`weak_point_stun`) |
| Boss | `final_boss` | 白岳·究极改造体 | 完全缺失独立图集 | 原创补齐 | **缺失（高优）** | HD-2D 3 阶段终极 Boss 全套动作：究极形态变化 + 全套攻击/召唤/破防虚弱/终结演出 |
| 变异丧尸 | `bomber` | 自爆胖子 | 无独立图（仅代码染色缩放 `fat` 1.25x） | 原创补齐 | **缺失** | 发光膨胀脓包视觉辨识度 + 自爆蓄力膨胀/爆炸前摇多帧 |
| 变异丧尸 | `spitter` | 吐酸丧尸 | 无独立图（染色复用 `walker`） | 原创补齐 | **缺失** | 荧光绿酸液喉囊 + 蓄力喷吐酸液动作多帧 |
| 变异丧尸 | `armored` | 铁皮丧尸 | 无独立图（染色复用 `walker` 1.1x） | 原创补齐 | **缺失** | 破损警用头盔 + 防弹背心 + 格挡/破甲受击多帧 |
| 变异丧尸 | `screamer` | 尖叫丧尸 | 无独立图（复用 `girl` 1.0x） | 原创补齐 | **缺失** | 裂口女丧尸 + 蓄力声波尖叫（扩散环前摇）多帧 |
| 变异丧尸 | `leaper` | 跳跃丧尸 | 无独立图（复用 `girl` 0.95x） | 原创补齐 | **缺失** | 四肢伏地蓄力 + 高速飞扑/落地翻滚多帧 |
| 变异丧尸 | `vampire` | 吸血丧尸 | 无独立图（染色复用 `walker`） | 原创补齐 | **缺失** | 苍白暗红爪影 + 突进啃咬回血动作多帧 |
| 变异丧尸 | `giant` | 巨型丧尸 | 无独立图（放大 `fat` 1.9x） | 原创补齐 | **缺失** | 超大体型 1.9x 压迫感 + 双拳砸地震地冲击波多帧 |

---

## 二、8 关卡无缝分层场景（对照 `scripts/level_config.gd` 与 `scripts/backdrop.gd`）

| 关卡 | Backdrop ID | 场景名称 | 现有仓库状态 | 复用/来源 | 当前状态 | 缺失核心内容 |
|---|---|---|---|---|---|---|
| 第 1 关 | `city4` | 黄昏町街道（鞋柜区/后巷） | 1280×720 单张镜像 `bg_hd.png` + 旧 480×270 分层 | 复用 `#40` 黄昏町合格图层 + PR #35 砖墙无缝纹理 | **待修/补齐** | 补齐无缝循环远/中/近景与前景遮挡层，消除镜像竖缝，配暴雨(`storm`)变体 |
| 第 2 关 | `city2` / `city2_pale` | 白鹰高中（教室走廊/体育馆） | 1280×720 镜像图 + 旧 480×270 | 原创补齐 | **缺失** | 真无缝循环 HD-2D 校园/走廊分层 + 雨夜(`rain`)/暴雪(`blizzard`)变体 |
| 第 3 关 | `city1` / `city1_pale` | 暴走族聚集地（天台/总部） | 1280×720 镜像图 + 旧 480×270 | 原创补齐 | **缺失** | 真无缝循环天台霓虹铁网分层 + 雷暴(`storm`)/龙卷风(`tornado`)氛围层 |
| 第 4 关 | `factory` | 白岳制药工厂（商店街/地下实验室） | 1280×720 镜像图 + 旧 480×270 | 原创补齐 | **缺失** | 真无缝循环工业厂房与培养槽实验室分层 + 毒雾(`toxic_fog`)/地震(`quake`)变体 |
| 第 5 关 | `city3` / `city3_pale` | 终章·工厂深处 | 1280×720 镜像图 + 旧 480×270 | 原创补齐 | **缺失** | 真无缝循环终局废墟核心分层 + 烈日火雨(`heatwave`)/雷雨(`storm`)变体 |
| 续章 6 | `subway` | 废弃地铁站台 | 仅 4 个占位 SVG (0.8–2.7KB) + 480×270 `bg_full.png` | 原创补齐 | **已补基准图（Batch 2，待补无缝分层）** | `batch2_npcs_stages/stages/subway_hd2d.webp` (1280×720) |
| 续章 7 | `hospital` | 废墟医院病房 | 仅 4 个占位 SVG (0.5–2.8KB) + 480×270 `bg_full.png` | 原创补齐 | **已补基准图（Batch 2，待补无缝分层）** | `batch2_npcs_stages/stages/hospital_hd2d.webp` (960×540) |
| 续章 8 | `harbor` | 暴雨港口码头 | 仅 4 个占位 SVG (0.6–3.4KB) + 480×270 `bg_full.png` | 原创补齐 | **已补基准图（Batch 2，待补无缝分层）** | `batch2_npcs_stages/stages/harbor_hd2d.webp` (960×540) |

---

## 三、NPC 对话立绘（对照 `scripts/story_data.gd` 与 `assets/portraits/` 全量 9 位）

| ID | 角色名 | 现有状态 | 当前状态 | 交付路径（PR #35） |
|---|---|---|---|---|
| `xiaoxue` | 小雪 | 1.5KB 占位 SVG | **已补（Batch 1）** | `art_references/gemini_noncombat/batch1_npc_props/npc_portraits/xiaoxue_hd2d.webp` (512×512) |
| `shiradake` | 白岳（会长/社长） | 1.6KB 占位 SVG | **已补（Batch 1）** | `art_references/gemini_noncombat/batch1_npc_props/npc_portraits/shiradake_hd2d.webp` (512×512) |
| `bosozoku_sub` | 暴走族干部 | 1.6KB 占位 SVG | **已补（Batch 1）** | `art_references/gemini_noncombat/batch1_npc_props/npc_portraits/bosozoku_sub_hd2d.webp` (512×512) |
| `butcher` | 丧尸屠夫（食堂大叔） | 1.5KB 占位 SVG | **已补（Batch 2）** | `batch2_npcs_stages/npc_portraits/butcher_hd2d.webp` (512×512) |
| `cyborg` | 改造人/鬼冢改造体 | 1.5KB 占位 SVG | **已补（Batch 2）** | `batch2_npcs_stages/npc_portraits/cyborg_hd2d.webp` (512×512) |
| `dock_boss` | 码头老大 | 1.6KB 占位 SVG | **已补（Batch 2）** | `batch2_npcs_stages/npc_portraits/dock_boss_hd2d.webp` (512×512) |
| `nurse` | 医院护士 | 1.7KB 占位 SVG | **已补（Batch 2）** | `batch2_npcs_stages/npc_portraits/nurse_hd2d.webp` (512×512) |
| `civilian` | 幸存市民 | 1.4KB 占位 SVG | **已补（Batch 2）** | `batch2_npcs_stages/npc_portraits/civilian_hd2d.webp` (512×512) |
| `mystery` | 神秘剪影人 | 0.6KB 占位 SVG | **已补（Batch 2）** | `batch2_npcs_stages/npc_portraits/mystery_hd2d.webp` (512×512) |

---

## 四、可破坏场景物、机关、道具与 UI 缺件

| 分类 | 对象 | 现有状态 | 当前状态 | 说明 / 交付路径 |
|---|---|---|---|---|
| 可破坏物 (4) | `vending_machine` 自动售货机 | 旧 39×64 单态图 | **已补（Batch 1）** | 完好+破损双态透明图集 `art_references/gemini_noncombat/batch1_npc_props/props_destructibles/vending_machine_states_hd2d.webp` (512×256) |
| 可破坏物 (4) | `trash_can` 街头垃圾桶 | 旧 28×38 单态图 | **已补（Batch 1）** | 完好+破损双态透明图集 `art_references/gemini_noncombat/batch1_npc_props/props_destructibles/trash_can_states_hd2d.webp` (384×192) |
| 可破坏物 (4) | `crate` 工业木箱 | 旧 39×38 单态图 | **已补（Batch 1）** | 完好+破损双态透明图集 `art_references/gemini_noncombat/batch1_npc_props/props_destructibles/crate_states_hd2d.webp` (384×192) |
| 可破坏物 (4) | `barrel` 危险品铁油桶 | 旧 26×42 单态图 | **已补（Batch 1）** | 完好+破损双态透明图集 `art_references/gemini_noncombat/batch1_npc_props/props_destructibles/barrel_states_hd2d.webp` (384×192) |
| 场景机关/载具 | `puddle` 水洼、`billboard` 倒塌招牌、街道载具 | 代码绘制/占位 | **缺失（Batch 3）** | 补齐 HD-2D 透明道具图与破坏态 |
| 掉落道具图标 | 五行元素珠 (`elem_*`) 与 V4 道具 | 32×32 高清图标 | **已合格/复用** | 保留复用，不重做 |
| 掉落道具图标 | 旧补给/弹药/拾取武器 (`food_*` / `ammo_*` / `first_aid` / `weapon_*`) | 仅 6×9–18×4px 极小像素 | **缺失（Batch 3）** | 统一升级为 64×64 透明 HD-2D 道具图标图集 |
| UI 与主界面 | 9 枚 `ui_v46/` 基础触控按钮与血条框 | 已有 62×64 基础版 | **已合格/复用** | 复用 `#40` batch4 与原有 9 枚，补齐主界面原创双人主视觉 KV 与 Boss 血条框 |

---

## 五、Dot #870 核验回执：普通僵尸与坏图修复帧去重/复用台账

1. **PR #35 坏图修复核验（commit `b4d6a4395755865d1cf89c385196356d62dd084a`）**：5 份历史损坏文件（`protagonist_hd2d_sheet.png`、`zombie_normal_hd2d_sheet.png`、待机帧、砖墙纹理、`orig_tank_select_hd.webp`）已由 Dot 复验全部完整解码通过。
2. **#40（`c2348e3`）普通僵尸去重现状**：158 个切片文件经像素内容哈希核验，实际有效独立内容为 **113 帧**（其余 45 帧为完全相同的复用帧）。后续由 Gemini 承接普通僵尸扩量时，严格区分「计划槽位帧数」与「有效独立帧数」，不再将重复帧计入有效帧。
3. **#35（`b4d6a43`）`zombie_normal_hd2d_sheet.png` 去重现状**：JSON 切片表共定义 **34 槽位**，实际有效独立像素内容为 **32 帧**，其中 2 处为显式复用：
   - `walk_00 == idle_00`（行走起始起势复用待机首帧）
   - `idle_04 == idle_01`（待机呼吸回摆复用第 2 帧）
   - 处置计划：已在 `Z_ART_LONG` 清单中显式标注 `planned_frames=34 / unique_frames=32`，下一批敌人动画增补时将上述 2 处替换为独立过渡帧并按「每独立角色数百有效帧」标准持续扩量。
4. **Batch 1 交付汇总（本批已入仓 `art_references/gemini_noncombat/batch1_npc_props/`）**：
   - NPC 对话立绘 3 枚（512×512 RGB WebP，`unique_frames=1` 静态立绘）：`xiaoxue`（小雪）、`shiradake`（白岳）、`bosozoku_sub`（暴走族干部），均 100% 原创自产、完整解码通过。
   - 可破坏场景物双态透明图集 4 枚（RGBA WebP，脚底居中锚点 `[0.5, 1.0]`，`planned_frames=2 / unique_frames=2`：`intact` + `damaged`）：`vending_machine`（512×256）、`trash_can`（384×192）、`crate`（384×192）、`barrel`（384×192），均 0 洋红残边、完整解码通过。
   - 预览图：`batch1_contact_sheet.webp`（880×352）。
5. **Batch 2 已补齐（2026-12-29，PR #35）**：
   - `art_references/gemini_noncombat/batch2_npcs_stages/npc_portraits/`：补齐剩余 6 张 NPC 对话立绘（`butcher` / `cyborg` / `dock_boss` / `nurse` / `civilian` / `mystery`，512×512 HD-2D WebP，`story_data.gd` 9/9 全部收口）。
   - `art_references/gemini_noncombat/batch2_npcs_stages/stages/`：补齐续章 3 关 HD-2D 基准横版场景（`subway_hd2d.webp` 1280×720、`hospital_hd2d.webp` 960×540、`harbor_hd2d.webp` 960×540）。
   - 预览图与清单：`batch2_npc_contact_sheet.webp`（832×600）、`batch2_stages_contact_sheet.webp`（768×456）、`batch2_manifest.json`（全量 Git Blob SHA1 校验通过）。
