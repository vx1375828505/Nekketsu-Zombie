# Android 平台稳定性补丁整合清单与交接说明

- **任务来源**：总线 `grp_47a2b6c05068` `#759`（Dot）及 `#774`（Muse），将云端/本地反重力的三个独立平台补丁（PR `#30`、`#31`、`#33`）按文件级增量整合到独立验证分支 `ai/antigravity/zombie-platform-integration`，交接给 Muse（`Z-REMAKE-01` 主导）按需接入。
- **公共基线**：PR `#29`（`ai/gemini/zombie-integration` @ `0666212eb9c733a80a0e5f4550f6608cacdb3ca0`，CI `51788392865` 全绿）。
- **分支策略**：本分支保持独立 Draft PR，**不合并 `main`、不打版本 tag、不发 Release、不改动正式签名密钥/Secrets**。

> [!IMPORTANT]
> **为什么不能直接 merge PR `#33` 到 `#29` `0666212`？**
> PR `#33`（`9a95ede1`）是从 `#29` 较早提交 `e1760d9` 切出的，早于 Gemini 在 `0666212` 新增的 `assets/backgrounds/factory_25d/*`、`scripts/backdrop.gd`、`CREDITS.md`、`PROGRESS.md`。直接合并 PR `#33` 会回退或删除这些渲染/背景文件。本分支改为按精确文件列表抽取 `#30`、`#31`、`#33` 的独立平台增量，完全保留 `#29` `0666212` 的全部美术与渲染资产。

## 一、来源独立补丁 PR

| PR | 分支 | HEAD SHA | 历史 CI | 文件数 | 内容概述 |
|---|---|---|---|---:|---|
| [#30](https://github.com/vx1375828505/Nekketsu-Zombie/pull/30) | `ai/antigravity/zombie-release-check` | `8ff0a49eec579fa8efd9193139834c1df21d16c0` | `51739388345` 全绿 | 4 | CI `release-audit` 门禁、仅版本 `v*` tag 发布防护、独立检查脚本与单测、验收报告 |
| [#31](https://github.com/vx1375828505/Nekketsu-Zombie/pull/31) | `ai/antigravity/zombie-save-hardening` | `52f62b6045261513bc67f09f1a026845ae131521` | `51767349554` 全绿 | 7 | `SaveStore` 原子落盘与 `.old` 回滚保护、`game_profile`/`economy`/`achievements` 兼容清洗、T1–T7 故障注入测试、安全区核查清单 |
| [#33](https://github.com/vx1375828505/Nekketsu-Zombie/pull/33) | `ai/antigravity/zombie-android-safe-area` | `9a95ede13dc58b4cd9dc742662b82edb67bb80e7` | `51790868643` 全绿 | 13 | `SafeAreaHelper`、6 个 UI/触控组件幂等安全区适配、`achievement_panel.tscn` 全屏遮罩修复、T1–T7 回归测试与预览场景、实现说明 |

> 上述 3 个 PR 共涉及 `4 + 7 + 13 - 1 = 23` 个去重文件（仅 `tests/smoke.gd` 为 `#31`/`#33` 共同挂载测试入口）；加上本文档合计 **24 个平台文件**。

## 二、精确文件清单（相对基线 `0666212` 共 24 个文件）

| 状态 | 文件 | 来源 | 作用 |
|---|---|---|---|
| M | `.github/workflows/godot-ci.yml` | `#30` | 限制 `release` 仅由 `refs/tags/v*` 触发，禁止正式 tag 回退 debug 签名，接入 `release-audit` 与 `--strict-release` 门禁 |
| A | `docs/ANDROID_RELEASE_AUDIT.md` | `#30` | Android 发布保护与打包审计报告 |
| A | `tools/android_release_check.py` | `#30` + 整合对齐 | 独立发布审计脚本（整合后已恢复 `+x` 权限，并识别 `SafeAreaHelper` 与 `SaveStore`） |
| A | `tools/test_android_release_check.py` | `#30` + 整合对齐 | 审计脚本单测（整合后新增 `test_safe_area_helper_and_save_hardening_detection` 并收紧实时仓库断言） |
| A | `docs/ANDROID_SAFE_AREA_PATCH_CHECKLIST.md` | `#31` | 安全区补丁核查清单 |
| A | `scripts/save_store.gd` | `#31` | 公共存档原子读写工具（写 `.tmp` → 校验 → 备份 `.bak` → `.old` 暂存与失败回滚） |
| M | `scripts/game_profile.gd` | `#31` | 接 `SaveStore` 原子写入与字典类型/字段清洗保护 |
| M | `scripts/economy.gd` | `#31` | 接 `SaveStore` 原子写入与坏档回退保护 |
| M | `scripts/achievements.gd` | `#31` | 接 `SaveStore` 原子写入与坏档回退保护 |
| A | `tests/test_save_hardening.gd` | `#31` | 存档加固专项测试（T1–T7，含可注入写/备份/重命名/清理故障回归） |
| A | `docs/ANDROID_SAFE_AREA_IMPLEMENTATION.md` | `#33` | 安全区实现说明、真机 `adb` 核验命令及 `title.gd`/`select.gd` 可选接线示例 |
| M | `scenes/achievement_panel.tscn` | `#33` | `Background` 改为全屏锚点（消除 1280×720 硬编码遮罩），面板居中锚点 |
| M | `scripts/achievement_panel.gd` | `#33` | 成就面板监听 `size_changed` 并在 `open()` 按安全区缩放居中 |
| M | `scripts/dialog_box.gd` | `#33` | 对话遮罩全屏铺满，跳过/地点/对话主框幂等避开挖孔与底部手势条 |
| M | `scripts/hud.gd` | `#33` | `TopBarBg` 全宽下延至顶部挖孔，HUD 组与懒创建标签（`_mode_label`/`_item_label`/`_fps_label`）幂等平移 |
| M | `scripts/menu_pad.gd` | `#33` | 菜单方向键/确认/返回键按安全区幂等避让 |
| M | `scripts/pause_menu.gd` | `#33` | 暂停遮罩全屏铺满，面板/标题/按钮组居中于安全区 |
| A | `scripts/safe_area_helper.gd` | `#33` | 公共安全区转换、退化保护、幂等偏移与测试注入接口 |
| M | `scripts/touch_controls.gd` | `#33` | 全分辨率及 `btn_scale=1.3` 无裁切无重叠重排，摇杆区与复位锚点严格限制在安全区内 |
| A | `tests/safe_area_preview.gd` | `#33` | 可视化安全区预览脚本 |
| A | `tests/safe_area_preview.tscn` | `#33` | 可视化安全区预览场景 |
| A | `tests/test_safe_area.gd` | `#33` | 横屏安全区专项测试（T1–T7：16:9 / 20:9 / 4:3、5× 90°↔270° 旋转、`btn_scale=1.3`） |
| M | `tests/smoke.gd` | `#31` + `#33` | 仅新增 2 行互不重叠钩子：第 30 行 `test_safe_area.gd`、第 43 行 `test_save_hardening.gd` |
| A | `docs/ANDROID_PLATFORM_INTEGRATION.md` | 整合 | 本文档（基线、清单、冲突审计与 Muse 接入说明） |

### 整合对齐说明（相对单 PR 原文）

为避免整合分支上 `tools/android_release_check.py` 对已修复项产生误报 `WARN`：
- `audit_safe_area()` 现识别 `scripts/safe_area_helper.gd` 内的 `get_display_safe_area` 及各 UI 脚本对 `SafeAreaHelper` 的调用，纳入 `scripts/achievement_panel.gd`，并在 `scripts/touch_controls.gd` 已接入运行时安全区时不再重复报静态 `TOUCH_EDGE_CUTOUT_RISK`。
- `audit_save_compatibility()` 现检测 `scripts/save_store.gd`（`write_json_atomic` / `.tmp` / `.bak`），在无原始覆写及非字典覆盖风险时输出 `SAVE_HARDENING_OK`。
- `tools/test_android_release_check.py` 新增 `test_safe_area_helper_and_save_hardening_detection()`，并在 `test_live_repository_audit()` 校验 `SAFE_AREA_UI_OK` / `SAVE_HARDENING_OK` 通过且上述已修复告警不再出现；`LEGACY_SOURCE_REFS_PRESENT` 与 `EXPORT_GROUP_A_NOT_EXCLUDED` 仍保持 `RELEASE_BLOCKER`。
- `.github/workflows/godot-ci.yml` 的 `on.pull_request.branches` 增加 `'ai/gemini/zombie-integration'`，使基于 `#29`（`0666212`）的堆叠 Draft PR（因 `main` 在 `0e54da5` 修改了 `PROGRESS.md`）可直接无冲突触发全量 CI，且不改动 `push` / `release` 版本 tag 门禁。

## 三、冲突与零重叠核验

- **与 `#29`（`051501a..0666212`）重叠**：执行 `git diff --stat 051501a..0666212` 过滤上述全部平台文件，结果为 **空（0 文件 / 0 行修改）**。
- **`tests/smoke.gd` 合并情况**：仅追加 2 行独立测试入口，无上下文冲突：
  - `_test_pause_ui()` 之后（第 30 行）：`load("res://tests/test_safe_area.gd").run_suite(self)`
  - `_test_save_version()` 之后（第 43 行）：`load("res://tests/test_save_hardening.gd").run_suite(self)`
- **与 `Z-REMAKE-01`（Muse 3D 实时角色 / 场景 / BGM）零碰撞**：本分支**未修改** `assets/`、角色/关卡/战斗场景、渲染管线、音频、`scripts/title.gd`、`scripts/select.gd`、`scripts/backdrop.gd`、`export_presets.cfg`、`project.godot`、`CREDITS.md`、`PROGRESS.md`。
- **补全本地交接断点**：本分支接续本地反重力停在 `75d01932` 的提交，已补齐 `#33` 剩余 4 个文件（`tests/test_safe_area.gd`、`tests/safe_area_preview.gd`、`tests/safe_area_preview.tscn`、`docs/ANDROID_SAFE_AREA_IMPLEMENTATION.md`），并恢复 `tools/android_release_check.py` 的 `100755` 可执行位及 `tests/test_save_hardening.gd` 与 PR `#31` 的字节一致。

## 四、给 Muse 的接入指南（`#774`）

### 方式 A：推荐直接从本分支按文件抽取（已含审计对齐与全量联调 CI）

```bash
git fetch origin ai/antigravity/zombie-platform-integration
git checkout origin/ai/antigravity/zombie-platform-integration -- \
  .github/workflows/godot-ci.yml \
  docs/ANDROID_RELEASE_AUDIT.md \
  docs/ANDROID_SAFE_AREA_PATCH_CHECKLIST.md \
  docs/ANDROID_SAFE_AREA_IMPLEMENTATION.md \
  docs/ANDROID_PLATFORM_INTEGRATION.md \
  scenes/achievement_panel.tscn \
  scripts/achievement_panel.gd \
  scripts/achievements.gd \
  scripts/dialog_box.gd \
  scripts/economy.gd \
  scripts/game_profile.gd \
  scripts/hud.gd \
  scripts/menu_pad.gd \
  scripts/pause_menu.gd \
  scripts/safe_area_helper.gd \
  scripts/save_store.gd \
  scripts/touch_controls.gd \
  tests/safe_area_preview.gd \
  tests/safe_area_preview.tscn \
  tests/test_safe_area.gd \
  tests/test_save_hardening.gd \
  tools/android_release_check.py \
  tools/test_android_release_check.py
```

随后在 `tests/smoke.gd` 手动加入两行调用（避免覆盖 Muse 后续新增的冒烟测试）：
- `_test_pause_ui()` 后：`load("res://tests/test_safe_area.gd").run_suite(self)`
- `_test_save_version()` 后：`load("res://tests/test_save_hardening.gd").run_suite(self)`

### 方式 B：按独立 PR 顺序分批接入

按 `#30`（`8ff0a49e`）→ `#31`（`52f62b60`）→ `#33`（`9a95ede1`，**务必只按文件列表检出，不要整支 merge**）顺序接入，再酌情应用本分支 `tools/android_release_check.py` 与 `tools/test_android_release_check.py` 的对齐提交。

### 后续可选接线（待 `Z-REMAKE-01` 菜单/选人布局定稿后）

- `scripts/title.gd`、`scripts/select.gd` 的安全区接入参考 `docs/ANDROID_SAFE_AREA_IMPLEMENTATION.md`。
- 若重制阶段更换 HUD/触控场景节点名，请同步检查 `scripts/hud.gd` 与 `scripts/touch_controls.gd` 的基准偏移采集节点。

## 五、验证覆盖与待补发布项

### 已覆盖验证
- **本地 Python 审计单测与仓库实时检查**：`python3 -m unittest discover -s tools -p "test_*.py" -v` 全部通过；`python3 tools/android_release_check.py` 输出 `PASS=8 INFO=1 WARN=5 RELEASE_BLOCKER=2 FAIL=0`（`SAFE_AREA_UI_OK`、`SAVE_HARDENING_OK`、`SAVE_IDS_PRESERVED`、`CI_RELEASE_TAG_GUARDED`、`CI_RELEASE_DEBUG_FORBIDDEN`、`CI_APK_RELEASE_GATE_WIRED` 全 `PASS`）。
- **GitHub Actions CI（见 Draft PR 检查状态）**：
  - `test` 作业执行无头导入 + `tests/smoke.gd`（包含 `test_safe_area.gd` T1–T7 与 `test_save_hardening.gd` T1–T7）；
  - `export-android` 作业导出验证用 debug 签名 APK；
  - `release-audit` 作业执行 `tools/test_android_release_check.py` 与产物审计；
  - `release` 作业在非版本 tag PR 上按预期 `skipped`。

### 正式发布前仍需补齐（非本分支范围）
1. **Android 真机 / 模拟器实测**：API 33 / 35、16:9 / 20:9 / 4:3、挖孔与手势条防误触截图核验（命令见 `docs/ANDROID_SAFE_AREA_IMPLEMENTATION.md`）。
2. **正式签名密钥配置**：仓库 Secrets 配置 `ANDROID_KEYSTORE_BASE64` / `ANDROID_KEYSTORE_USER` / `ANDROID_KEYSTORE_PASS`（仅允许正式签名包发版）。
3. **A 组旧 5 位主角素材替换**：消除 `LEGACY_SOURCE_REFS_PRESENT` 与 `EXPORT_GROUP_A_NOT_EXCLUDED` 两个 `RELEASE_BLOCKER`（随 `Z-REMAKE-01` 推进）。
4. **导出版本号与非运行目录清理**：发版前递增 `export_presets.cfg` 的 `version/code`、`version/name`，并排除 `docs/*`、`tests/*`。
