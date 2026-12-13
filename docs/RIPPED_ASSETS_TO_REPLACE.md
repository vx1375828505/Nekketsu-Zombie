# 从原版游戏提取的素材：替换清单（RIPPED_ASSETS_TO_REPLACE）

清点基于 main `ad0d6ce`（2026-12-14）。目的：列出仓库里所有从 *River City Rival Showdown*（PC 版 Unity 客户端）抠出来的素材，说明代码哪里在用、换成原创需要画什么，全部换完后整组删除。

判断依据：
- `probe_bundle.py`、`extract_enemy_textures.py` 用 UnityPy 读原版的 `nk21_charasprite_assets_all.bundle` 和 `nk21_chara_npc_assets_all.bundle`。
- `assets/characters/_extract_log.txt` 记录了 5 个角色共 3110 张帧图的提取。
- 提交 `86c1e32`（09-23）「接入原版 UI 贴图与角色立绘」：自己写明 740 张原版 UI 贴图 + 3110 张角色贴图。
- 提交 `62f7c22`（09-23）「整合Unity丧尸版玩法」：加入 `assets/enemies/` 和 `assets/characters/_original_backup/`。
- `PROJECT.md`、`PROJECT_ANDROID.md` 第 3 节写明主角、敌人贴图从原版提取。
- 这几组都不在 `CREDITS.md` 里。

## 0. 汇总

| 组 | 路径 | 文件数 | 体积 | 代码在用 | 处理 |
|---|---|---:|---:|---|---|
| A 主角帧图 | `assets/characters/{kunio,riki,sugata,gouda,onizuka}/` | 3230 | 约 17 MB（含 B、C） | 在用（每人约 14 个姿势帧 + 24 张持枪帧） | 按 `CHARACTER_SPRITE_SPEC.md` 画新帧表后删除 |
| B 旧备份 | `assets/characters/_original_backup/{gouda,onizuka,sugata}/` | 784 | （含在上面） | 没用 | 现在就能删 |
| C 提取日志 | `assets/characters/_extract_log.txt` | 1 | — | 没用 | 现在就能删 |
| D 敌人帧图 | `assets/enemies/` | 1238 | 约 5.1 MB | 没用 | 现在就能删 |
| E 原版 UI | `assets/ui/` | 740 | 约 3.8 MB | 在用 9 张 | 换掉 9 张后整组删除 |
| **合计** | | **5993** | **约 26 MB** | | |

注意：`export_presets.cfg` 是 `export_filter="all_resources"`，没被引用的 PNG 也会打进 APK。所以 B、C、D 以及 E 里没用的 731 张现在也在安装包里。

另有 2 个只为抠图存在的脚本和一批分析原版的文档，见第 6、7 节。

## A. 主角帧图（3230 张，在用）

| 目录 | 文件数 | 其中持枪帧 `aim_XX.png` | 角色 id（`character_data.gd`） | 现在的名字 |
|---|---:|---:|---|---|
| `kunio/` | 1681 | 24 | `pompadour` | 雷霆急使駆街头 |
| `riki/` | 693 | 24 | `fighter` | 连雷铁拳砕ヤミ |
| `sugata/` | 274 | 24 | `sprinter`（小侠 `kid` 也暂借它的 `000.png`） | 稲妻少年翔ソラ |
| `gouda/` | 271 | 24 | `tank` | 铁壁雷神守マチ |
| `onizuka/` | 311 | 24 | `bosozoku`；同时是第 1 章 Boss、精英「暴走族干部」的皮 | 黒雷夜鸦啼ヨゾラ |

`aim_XX.png` 是 `tools/make_aim_frames.py` 用原版帧改出来的，也算衍生，一起换。

**代码实际读的帧**（`scripts/player.gd` 的 `POSE_*`，按 `"%03d.png"` 读）：
`000` 站、`000/002` 走、`006` 蹲、`009–014` 拳、`105` 踢、`024` 跳、`104` 受伤、`027` 倒地、`016/017` 举东西，外加 24 张 `aim_XX`（站/走/跳/蹲 × 手枪/机枪/霰弹）。其余 3000 多张从来没被读过。

**引用位置**（换图时一起改，和 `CHARACTER_SPRITE_SPEC.md` 第 5 节一致）：
- `scenes/player.tscn:4`（默认贴图 `kunio/000.png`）
- `scenes/title.tscn:5-6`、`scripts/title.gd:55`（标题页立绘 `kunio`、`riki`）
- `scripts/character_data.gd`（6 个 `sprite`）
- `scripts/select.gd:27-32`、`scripts/story_data.gd:26-31,40`（选人卡 / 对话头像）
- `scripts/skin_kit.gd:34`、`scripts/boss.gd:142`、`scripts/elite.gd:157`、`scripts/codex_panel.gd:18-19,152`（Boss、精英、图鉴用 `onizuka`）
- `scripts/aim_frames.gd`、`tools/make_aim_frames.py`

**替换需要的东西**：全部按 `docs/CHARACTER_SPRITE_SPEC.md` 来。
- 5 个主角：每人一张 `sheet.png`（20 行动作）+ `frames.json` + `portrait.png` + `cutin.png`，放到 `assets/characters/<角色id>/`。
- `street_boss`、`bosozoku_leader`：规格 2.2 节的人类 Boss / 精英额外动作行。
- 枪叠加层：规格第 4 节。
- 加载器已在 main（PR #22）：放进 `frames.json` 就自动用新图，旧图不用改代码就不再读。
- 小侠 `kid` 的新帧表在 Gemini 的 PR #24（未合并），合并后 `kid` 就不再借 `sugata`。

## B. `_original_backup`（784 张，没用）

`gouda` 247、`onizuka` 287、`sugata` 250。09-23 整合时留的原版备份，代码、场景、CI 都不引用。可以直接删。

## C. `_extract_log.txt`（1 个，没用）

提取日志，里面是作者本机路径。直接删。

## D. 敌人帧图 `assets/enemies/`（1238 张，没用）

| 子目录 | 文件数 | 内容 |
|---|---:|---|
| `walker/` `runner/` `fat/` `delinquent/` | 各 230 | idle / walk / attack / hurt / death 五个动作 + `default.png` |
| `bosozoku/` | 234 | 同上 |
| `normal/` | 26 | 零散 `spr_XXX.png` |
| `heavy/` | 20 | 零散 |
| `bosozoku_leader/` | 15 | |
| `fast/` | 15 | 零散 |
| `zombie_butcher/` | 8 | |

全仓搜不到 `assets/enemies` 的引用（只有 `extract_enemy_textures.py` 写它）。3.0 版换皮以后，丧尸都用 `assets/zombies/`（ashuuya，CC0，已在 CREDITS），屠夫精英和终章 Boss 用放大染色的 `gray` 丧尸。

**替换需要的东西**：不需要重画，直接删。以后想要「暴走族丧尸」这类人形丧尸，按 `CHARACTER_SPRITE_SPEC.md` 另画。

## E. 原版 UI `assets/ui/`（740 张，在用 9 张）

全部平铺在一个目录里。按文件名前缀分：技能图鉴图标 `zukan_skill_*` 108、`ui_icon_*` 52、装备 `ui_equ_*` 43、纯数字名 44、状态 `ui_status_*` 29、按键图标（`nx_*` 任天堂手柄、`ps_*`、`st_*`、`key_*` 等）约 170、原版数字字体 `kunioFONT_*` 约 40、商店 `ui_shop_*` 22，其余零散。

**在用的 9 张**和要画的替代品：

| 文件 | 用在哪 | 替代品 |
|---|---|---|
| `ui_enemy_gauge_body.png` | `scenes/hud.tscn` 血条框（2 处） | 血条外框，可九宫格拉伸 |
| `ui_status_textbg.png` | `scenes/hud.tscn` 武器面板底（2 处） | 半透明文字底板，可九宫格 |
| `ui_pausemenu_bg_yamada.png` | `scenes/pause_menu.tscn` 暂停菜单背景 | 暂停菜单背景板 |
| `nx_button_a_white.png` `nx_button_b_white.png` `nx_button_x_white.png` `nx_button_y_white.png` | `scenes/touch_controls.tscn` 触屏 4 个按钮 | 4 个圆形按钮图标（白色，代码染色） |
| `nx_l_stick_white.png` | `scenes/touch_controls.tscn` 虚拟摇杆 | 摇杆底座 / 摇杆头 |
| `icon_yellow_01.png` | `scenes/select.tscn` 选人页装饰（2 处） | 小装饰图标 |

这 9 张也可以先用代码画（`StyleBoxFlat`、圆形）顶上，不一定要等美术。换完后整个 `assets/ui/` 删除。

## 6. 只为抠图存在的脚本（删除）

| 文件 | 做什么 |
|---|---|
| `probe_bundle.py`（仓库根目录） | 用 UnityPy 列出原版 bundle 里的精灵名 |
| `extract_enemy_textures.py`（仓库根目录） | 从原版 bundle 抠敌人帧到 `assets/enemies/` |
| `tools/make_aim_frames.py` + `scripts/aim_frames.gd` | 用原版帧改出持枪帧和枪口数据。新帧表的 `hand` 点接管后删除（规格第 5 节） |

两个根目录脚本里写死了作者本机的原版游戏路径，代码里没人调用，可以现在就删。

## 7. 讲原版游戏的文档（建议改写或删除）

这些不是素材，但内容是分析或改造原版游戏：
- `docs/_UnityDLL结构分析报告.md`、`docs/_Unity本体融合玩法说明.md`、`docs/_PC丧尸版改造说明.md`、`docs/_融合版改造说明.md`、`docs/_分析_*.md`、`docs/_移植_*.md`、`docs/_融合_0*.md`、`docs/_调查_系统复用可行性.md`、`docs/_修改日志.md`、`docs/热血物语末日丧尸_情报收集总报告.md`
- `项目完整说明.md`（介绍 Unity PC 丧尸版成品，含下载链接）、`INTEGRATION_CHANGES.md`
- `PROJECT.md` 第 53-54 行、`PROJECT_ANDROID.md` 第 3 节「资产来源」：换图后改成原创来源
- `assets/README.md`：内容过时（还写着「尚无真实美术资源」）

## 8. 查过、不算提取的

| 路径 | 来源 |
|---|---|
| `assets/zombies/`（6） | ashuuya，CC0，在 CREDITS |
| `assets/backgrounds/`（71） | CraftPix OGA-BY 3.0 + 本项目生成的续章背景，在 CREDITS |
| `assets/items/`（30） | DCSS CC0 + 本项目生成，在 CREDITS |
| `assets/fonts/`（6） | Fusion Pixel，OFL，在 CREDITS |
| `assets/audio/bgm/`、`amb/` | `tools/make_audio.py` 代码合成 |
| `assets/audio/sfx/` | `make_audio.py` 合成 + Kenney / Freesound CC0（CREDITS） |
| `assets/portraits/*.svg`（9） | `tools/make_stage5_assets.py` 生成 |
| `assets/shaders/`（4） | 项目自写 |
| `docs/images/screenshot-concept.jpg` | README 概念图，AI 生成插画，不是原版素材；主角形象还是旧的飞机头风格，有新角色后建议换成实机截图 |

## 9. 建议顺序

1. 现在就能做（不影响画面）：删 B、C、D、E 里没用的 731 张、第 6 节两个根目录脚本。安装包约小 20 MB。
2. UI 9 张：代码画或 Gemini 画，换完删 `assets/ui/`。
3. 主角：Gemini 按规格交 5 人 + 2 个 Boss/精英帧表；每到一个就生效，全部到齐后删 A 组、`aim_frames.gd`、`make_aim_frames.py`，标题页换新立绘。
4. 改写第 7 节文档。
