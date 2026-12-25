# 从原版游戏提取的素材：清查与隔离清单（RIPPED_ASSETS_TO_REPLACE）

清查基准：`main` (`ad0d6ce`) + PR #28 (`ai/v46-original-ui-9-and-progress`) + 本次集成支线 `ai/gemini/zombie-integration`（2026-12-24）。

**原则**：
1. **历史原文件全部保留在仓库中（不删除）**，防止破坏历史对照与回溯。
2. **未授权/未确认来源且不再被引用的旧素材不得打进新安卓安装包**：已在 `export_presets.cfg` 中通过 `exclude_filter` 隔离。

## 1. 汇总与安卓包隔离状态

| 组 | 路径 | 文件数 | 体积 | 当前代码引用 | 安卓安装包处理 |
|---|---|---:|---:|---|---|
| A 旧 5 位主角帧图 | `assets/characters/{kunio,riki,sugata,gouda,onizuka}/` | 3230 | 约 17 MB（含 B、C） | 在用（11 角色共存版保留的旧 5 人；另被标题页立绘、第 1 章 Boss/精英/图鉴引用） | **暂时保留**（待作者决定是否切为全原创默认发布包后再在 `export_presets.cfg` 排除） |
| B 旧备份 | `assets/characters/_original_backup/{gouda,onizuka,sugata}/` | 784 | （含在 A） | 0 引用（无用） | **已通过 `exclude_filter` 从安卓包排除**（仓库保留） |
| C 提取日志 | `assets/characters/_extract_log.txt` | 1 | — | 0 引用（无用） | **已通过 `exclude_filter` 从安卓包排除**（仓库保留） |
| D 敌人帧图 | `assets/enemies/` | 1238 | 约 5.1 MB | 0 引用（丧尸全部已用 CC0 `assets/zombies/`） | **已通过 `exclude_filter` 从安卓包排除**（仓库保留） |
| E 原版 UI | `assets/ui/` | 740 | 约 3.8 MB | **0 引用**（9 张在用 UI 已由 PR #28 全部切换为原创 `assets/ui_v46/`） | **已通过 `exclude_filter` 从安卓包排除**（仓库保留） |
| **已从安卓包隔离小计** | B + C + D + E | **2763** | **约 13 MB+** | **0 引用** | **不进入新 APK，零风险** |

`export_presets.cfg` 当前隔离配置：
```ini
exclude_filter="assets/characters/_original_backup/*,assets/characters/_extract_log.txt,assets/enemies/*,assets/ui/*"
```

## 2. A 组（仍被代码引用）后续原创替换路径

若要面向外部公开分发一个「100% 零原版抠图」的正式安卓包，建议按以下最小改动把 A 组也从打包范围隔离（**仍保留 Git 历史文件不删**）：

1. **5 名旧主角替换映射**：当前仓库 PR #24 / #28 已有完整的原创 64×64「雷霆组」5 人帧表与头像（`thunder_courier`、`thunder_fist`、`thunder_dash`、`thunder_guard`、`thunder_crow`）以及原创 `thunder_boss`（29 行动作表）。
2. **剩余引用点**（见 `docs/ART_AND_TEST_CHECKLIST.md` 缺口表）：
   - `scenes/player.tscn` 默认贴图（`kunio/000.png`）→ 可切为 `thunder_courier/portrait.png` 或默认走 `sheet_dir`。
   - `scenes/title.tscn` / `scripts/title.gd` 标题页立绘（`kunio`、`riki`）→ 可切为原创 `thunder_courier` / `thunder_fist` 立绘或新画双主角标题立绘。
   - `scripts/skin_kit.gd` / `scripts/boss.gd` / `scripts/elite.gd` / `scripts/codex_panel.gd`（`onizuka`）→ 可接入已有的 `thunder_boss` 精灵表。
   - `scripts/aim_frames.gd` / `tools/make_aim_frames.py` → 等原创角色 `hand` 点全面接管枪械叠加层后从导出包隔离。
3. **本批次未删除 `probe_bundle.py` / `extract_enemy_textures.py` / PR #27 内容**，遵守「保留历史原文件」约束。
