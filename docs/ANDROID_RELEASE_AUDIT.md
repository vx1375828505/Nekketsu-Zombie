# Android 工程 / 交付验收与发布资产审查报告

- **审查方**：反重力（独立支线 `ai/antigravity/zombie-release-check`）
- **审查基准**：PR `#29` 提交 `051501a9b30ef85b37c3c0cd0b37d5411d369c69`（`ai/gemini/zombie-integration`）+ GitHub Actions 运行 [`51689230339`](https://github.com/vx1375828505/Nekketsu-Zombie/actions/runs/51689230339)（交叉核对后续规格提交 `dba57015d3df19e05d8ad8775aa872533c3c9eab` 的 `docs/ORIGINAL_5_REPLACEMENT_SPEC.md`）
- **修改范围约束**：仅新增 `tools/android_release_check.py`、`tools/test_android_release_check.py`、`docs/ANDROID_RELEASE_AUDIT.md` 三个文件；未改动任何现有脚本、`export_presets.cfg`、`project.godot`、CI 或签名配置，未提取/重新分发任何旧素材。

---

## 一、总体结论（Executive Summary）

> **结论：软件集成阶段（Draft）通过；正式公开分发展开前为 `NOT_RELEASE_READY`（存在 4 项阻断级问题需关闭）。**

| 阻断编号 | 级别 | 问题描述 | 涉及位置 |
|---|---|---|---|
| **B1** | `RELEASE_BLOCKER` | **A 组旧 5 位角色素材仍打包进 APK**：共 `3,230` 个 `.import`（含 `120` 个 `aim_*.png.import`）+ `3,230` 个 `.ctex` = **`6,460` 个条目（占 `assets/` 总条目 90.9%，`1,912,249` B）**；源码仍有 10 个文件共 32 处活跃引用 | `assets/characters/{kunio,riki,sugata,gouda,onizuka}/`、`export_presets.cfg` |
| **B2** | `RELEASE_BLOCKER` | **CI 自动发版条件错误**：`.github/workflows/godot-ci.yml:220` 为 `if: github.event_name == 'push'` 且 `on.push` 监听 `main/master`，历史已误发 15+ 个 `auto-*` 公开 Release；**若在修复前合并 PR `#29` 到 `main`，会立即自动公开一个包含旧素材与 debug 签名的 Release** | `.github/workflows/godot-ci.yml:220` |
| **B3** | `RELEASE_BLOCKER` | **导出仍为调试模板与临时 debug 证书**：`AndroidManifest.xml` 中 `android:debuggable=true`，证书为每轮 CI 现生成的 `CN=Android Debug`（序列号 `eb11128f463207c8`），导致跨构建无法覆盖安装（`INSTALL_FAILED_UPDATE_INCOMPATIBLE`），叠加 `allowBackup=false`，卸载即丢 `user://` 存档 | GitHub Secrets + `.github/workflows/godot-ci.yml` |
| **B4** | `WARN → 建议随发版拦截` | **非运行时资产混入 APK（`2.27 MiB` / `2,375,678` B）**：`docs/images/screenshot-concept.jpg`（`.ctex` 高达 `2,301,508` B，为全包第 4 大文件）及 `tests/smoke.gd` / `tests/_shot_driver.gd`（`73,963` B）被无条件打进包体 | `export_presets.cfg` |

---

## 二、CI `51689230339` APK 实包取证表

- **文件名**：`hot-blood-zombie.apk`
- **体积**：`38,270,786` 字节（`36.50 MiB`）
- **SHA-256**：`31d722024be4f864dbd983ecf9f1456623538c4b5cdc185a5c814f920af56c3d`
- **ZIP 总条目数**：`7,186`（其中 `assets/` 占 `7,104` 条，未压缩 `12,714,507` B / 压缩 `12,025,466` B）
- **Godot 打包形态**：非 Gradle 导出（`use_gradle_build=false`），**无独立 `.pck` 文件**，资源直接位于 APK 内 `assets/` 目录。

### 2.1 二进制 `AndroidManifest.xml` 实测值

| 属性 | 实测值 | 评估 |
|---|---|---|
| `package` | `com.hotblood.zombie` | 正常 |
| `versionCode` / `versionName` | `40` / `4.0.0` | **建议递增**：仍停留在 `4.0.0`，与当前 v4.6 里程碑不一致 |
| `minSdkVersion` / `targetSdkVersion` / `compileSdkVersion` | `21` / `34` / `34` | 满足 Android 14 目标 SDK 要求 |
| `glEsVersion` | `0x00030000` (GLES 3.0, required=true) | 与 `gl_compatibility` 匹配 |
| `android:debuggable` | **`true`** | **阻断**：`--export-debug` 导出产物，禁止正式发布 |
| `android:allowBackup` | `false` | 本地 `user://` 存档不随系统备份迁移，更依赖稳定正式签名 |
| `android:extractNativeLibs` | `true` | 正常（压缩 `.so` 减小下载体积，增大安装后占用） |
| `GodotApp screenOrientation` | `11` (`SCREEN_ORIENTATION_USER_LANDSCAPE`) | 双横屏并尊重系统旋转锁定，符合预期 |
| `GodotApp resizeableActivity` | `true` | 折叠屏/分屏可能进入 4:3 等非 16:9 比例，需补超宽/窄屏 UI 适配 |

### 2.2 ABI 与签名验证

- **原生库**：仅 `lib/arm64-v8a/`（`libgodot_android.so` `65,494,072` B 未压缩 / `20,144,673` B 压缩；`libc++_shared.so` `6,933,952` B 未压缩 / `1,705,092` B 压缩）。不含 `armeabi-v7a`（符合商店 64 位要求，排除极老旧纯 32 位 ARMv7 设备）。
- **APK Signature Block (`APK Sig Block 42`)**：包含 `v2`（`0x7109871a`）、`v3`（`0xf05368c0`）与 `0x42726577`（SourceStamp/Padding），外加 JAR v1 签名，结构满足 `targetSdkVersion=34`。
- **签名证书**（`keytool -printcert -jarfile`）：`Owner: CN=Android Debug, O=Android, C=US`，Serial `eb11128f463207c8`，有效期 `2026-12-24` 至 `2054-05-10`，SHA-256 `D2:05:D2:08:56:D3:2B:74:28:5E:44:F6:A7:39:D5:1C:9D:F8:A3:87:82:EB:B6:50:5D:0A:82:2E:BD:44:A3:CE`。**系临时 debug 证书，非正式密钥**。

### 2.3 `assets/` 全量清单汇总

- `assets/.godot/imported/`：`3,465` 个文件（`0` 个孤立文件，全部被 `.import` 指向）：
  - `.ctex`：`3,415` 个，`6,290,376` B（其中 `screenshot-concept.jpg` 单文件 `2,301,508` B，A 组 `3,230` 个共 `1,288,460` B）
  - `.oggvorbisstr`：`10` 个，`2,089,124` B
  - `.sample`：`38` 个，`1,597,468` B
  - `.fontdata`：`2` 个，`1,001,120` B
- `assets/.godot/exported/`：`21` 个场景（`106,083` B）+ `uid_cache.bin`（`329,320` B）
- `assets/scripts/`：`55` 个 `.gdc` + `55` 个 `.gd.remap`（`110` 条目，`script_export_mode=2`）
- `assets/assets/*/frames.json`：`7` 个（`kid`、`thunder_boss`、`thunder_courier`、`thunder_crow`、`thunder_dash`、`thunder_fist`、`thunder_guard`）
- `assets/assets/*.import`：`3,463` 个
- `assets/assets/ui_v46/`：`9` 张原创像素 UI `.import`（关联 `.ctex` `3,842` B）
- `assets/assets/portraits/`：`9` 张 NPC 头像 `.svg.import`（关联 `.ctex` `2,260` B）
- `assets/assets/zombies/`：`6` 张 CC0 丧尸 `.import`（关联 `.ctex` `21,224` B）
- `assets/assets/props/`：`4` 张道具 `.import`（关联 `.ctex` `13,822` B）
- `assets/assets/vfx/`：`15` 张 PixelFX `.import`（关联 `.ctex` `808,534` B）

### 2.4 旧素材隔离与 A 组明细

- **已成功隔离（APK 内 0 条目，0 孤立 `.ctex`）**：B 组 `assets/characters/_original_backup/*`、C 组 `assets/characters/_extract_log.txt`、D 组 `assets/enemies/*`、E 组 `assets/ui/*`。
- **仍在包内 — A 组旧 5 位角色**：

| 角色目录 | `.import` 数 | 其中 `aim_*` | 关联 `.ctex` 数 | 合计未压缩字节（`.import` + `.ctex`） |
|---|---:|---:|---:|---:|
| `kunio` | 1,681 | 24 | 1,681 | 970,422 B |
| `riki` | 693 | 24 | 693 | 417,395 B |
| `onizuka` | 311 | 24 | 311 | 193,045 B |
| `sugata` | 274 | 24 | 274 | 165,425 B |
| `gouda` | 271 | 24 | 271 | 165,962 B |
| **合计** | **3,230** | **120** | **3,230** | **1,912,249 B（6,460 条目）** |

- **仍在包内 — 非运行时冗余**：
  - `assets/docs/images/screenshot-concept.jpg.import`（`207` B）+ `.ctex`（`2,301,508` B）= `2,301,715` B
  - `assets/tests/`（`smoke.gdc/.remap` + `_shot_driver.gdc/.remap`）= `73,963` B
  - **合计可瘦身**：`2,375,678` B（`2.27 MiB`）；叠加 A 组排除后可减少 `6,465` 个条目与 `~4.09 MiB` 资源载荷。
- **署名缺口**：`CREDITS.md` 未登记目前随包发布的 9 张 `assets/portraits/*.svg`（`xiaoxue`、`civilian`、`bosozoku_sub`、`shiradake`、`butcher`、`cyborg`、`mystery`、`nurse`、`dock_boss`）。建议按 `#670` 替换其中 3 张的同时，在 `CREDITS.md` 补明全部 9 张（或替换后剩 6 张）的原创来源与许可。

### 2.5 阻断 A 组排除的源码活跃引用清单（10 文件，28 处）

1. `scenes/player.tscn:4` — `res://assets/characters/kunio/000.png`
2. `scenes/title.tscn:5-6`（及 `:381`, `:494`）— `kunio/000.png`, `riki/000.png`
3. `scripts/title.gd:55` — `kunio/000.png`, `riki/000.png`
4. `scripts/character_data.gd:7,25,42,59,76,98` — 5 旧主角与 `kid` 临时借用 `sugata/000.png`
5. `scripts/select.gd:30-35` — `AVATAR_TEX` 硬编码旧路径（含 `kid` 借用 `sugata/000.png`）
6. `scripts/story_data.gd:26-31,40` — 5 旧主角、`kid`、`黒雷` 引用 `onizuka/000.png`
7. `scripts/boss.gd:142` — `SkinKit.apply(visual, "onizuka", ...)`
8. `scripts/elite.gd:157` — `SkinKit.apply(visual, "onizuka", ...)`
9. `scripts/codex_panel.gd:18-19` — `bosozoku_leader` / `street_boss` 使用 `"onizuka"`
10. `scripts/aim_frames.gd:5-9` — 旧 5 人 `aim_XX.png` 枪口坐标表（`scripts/skin_kit.gd` 另有注释提及，非运行引用）

---

## 三、分维度审查详情与可直接落地的修复建议（供 Gemini 统一接入）

### 3.1 横屏 / 分辨率 / 超宽屏 `expand` 适配

- `project.godot` 为 `1280×720`、`orientation=4`、`stretch/mode="canvas_items"`、`stretch/aspect="expand"`、`gl_compatibility`、最近邻过滤 `default_texture_filter=0`。
- **问题 1**：`scenes/achievement_panel.tscn` 的 `Background` 节点硬编码 `offset_right = 1280.0, offset_bottom = 720.0`（缺 `anchors_preset = 15`），`Panel` 硬编码 `offset_left = 240.0..1040.0`。在 `2400×1080`（等效 `1600×720`）超宽横屏手机上，右侧 `320px` 不会压暗且弹窗偏左。
  - **修复建议**：将 `Background` 改为 `anchors_preset = 15`（`anchor_right = 1.0, anchor_bottom = 1.0`, 四边 offset 归 `0`）；`Panel` 改为 `anchor_left/right = 0.5`（`offset_left = -400.0, offset_right = 400.0`）。
- **问题 2**：`scripts/title.gd:55` 立绘 X 坐标硬编码 `250` 和 `1030`。建议改为按 `get_viewport().get_visible_rect().size.x` 比例定位（如 `0.20 * w` 与 `0.80 * w`）。

### 3.2 刘海 / 挖孔 / 底部手势条安全区（Safe Area）

目前仅 `scripts/hud.gd:293` (`_apply_safe_area()`) 调用了 `DisplayServer.get_display_safe_area()`，存在以下遗漏：

1. **`scripts/touch_controls.gd` / `scenes/touch_controls.tscn`**：未调用 `get_display_safe_area()`。`JoyArea` `offset_left = 44.0`（`JoyBase` 左侧仅 `49px`，`btn_scale = 1.3` 时压缩至 `23.5px`）；`BtnPause` 距右缘仅 `26px`（放大后更窄）。双横屏旋转时易被前摄挖孔或侧滑返回区遮挡。
2. **`scripts/menu_pad.gd`**：左下十字方向键（中心 `x=150`）与右下确认/返回键（距右 `40px`）未偏移安全区。
3. **`scripts/hud.gd:113`**：`_item_label` 在 `_refresh_items()` 中懒创建且固定 `offset_left = 16`，绕过了 `_ready()` 中已执行的 `_apply_safe_area()`。
4. **`scripts/dialog_box.gd:278-285`**：右上 `_skip` 按钮（`offset_right = -30, offset_top = 48`）未叠加上/右安全区边距。
- **修复建议**：提取公共 helper（计算 `left/top/right/bottom` 画布边距），在 `hud.gd`（含 `_item_label`）、`touch_controls.gd`、`menu_pad.gd`、`dialog_box.gd` 启动与 `size_changed` 时统一应用。

### 3.3 `export_presets.cfg` 导出配置建议

- 原创 5 位替代角色接线完毕后，将 `exclude_filter` 升级为：
  ```ini
  exclude_filter="assets/characters/_original_backup/*,assets/characters/_extract_log.txt,assets/characters/kunio/*,assets/characters/riki/*,assets/characters/sugata/*,assets/characters/gouda/*,assets/characters/onizuka/*,assets/enemies/*,assets/ui/*,docs/*,tests/*"
  ```
- 正式发布前同步递增 `version/code`（如 `46`）与 `version/name`（如 `"4.6.0"`）。
- `project.godot` 开启了 `import_etc2_astc=true`，而 `export_presets.cfg` 的 `astc/etc2` 均为 `false`；当前纯 2D `.ctex` 无影响，但后续若引入 VRAM 压缩纹理需同步开启 `etc2=true`。

### 3.4 CI 与正式签名流程修复建议（`.github/workflows/godot-ci.yml`）

1. **立即修复自动发版条件（第 220 行）**：
   ```yaml
   if: startsWith(github.ref, 'refs/tags/v')
   ```
2. **在 `export-android` 的上传前与 `release` job 中加入门禁**：
   ```yaml
   - name: 发布资产与签名严格校验
     if: startsWith(github.ref, 'refs/tags/v')
     run: |
       python3 tools/android_release_check.py \
         --apk build/android/hot-blood-zombie.apk \
         --strict-release \
         --format markdown
   ```
3. **正式密钥配置与保管**：由仓库维护者按 `docs/发布签名指南.md` 与 `tools/setup_release_keystore.sh` 配置 `ANDROID_KEYSTORE_BASE64`、`ANDROID_KEYSTORE_USER`、`ANDROID_KEYSTORE_PASS` 三个 GitHub Secrets，并在离线位置备份 `.keystore`（一旦更换密钥，现有用户因 `allowBackup=false` 将无法保档覆盖更新）。

### 3.5 旧存档兼容与防损坏加固

- **ID 保留情况（PASS）**：`user://profile.json`、`user://achievements.json`、`user://specials.json` 三份存档中涉及的 11 个角色 ID（`pompadour`、`fighter`、`sprinter`、`tank`、`bosozoku`、`kid`、`thunder_*`）与 5 个旧必杀 ID（`mach_kick`、`mach_punch`、`tornado_kick`、`earthquake`、`human_torpedo`）在 `051501a` 与 `docs/ORIGINAL_5_REPLACEMENT_SPEC.md` 中均 100% 保留，签名一致即可零迁移覆盖继承。
- **加固建议 1（类型守卫）**：`scripts/game_profile.gd:100-104` 的 `load_save()` 在 `parsed[k]` 为 `null` 或 `[]` 而 `_data[k]` 默认是 `Dictionary` 时，会走 `else: _data[k] = parsed[k]` 覆盖默认字典，导致后续 `(data()["settings"] as Dictionary)` 报错。建议改为：
  ```gdscript
  if _data.has(k) and _data[k] is Dictionary:
      if parsed[k] is Dictionary:
          (_data[k] as Dictionary).merge(parsed[k], true)
  else:
      _data[k] = parsed[k]
  ```
- **加固建议 2（原子写入）**：`game_profile.gd`、`achievements.gd`、`economy.gd` 均直接用 `FileAccess.WRITE` 截断原文件。建议先写入 `*.tmp` 并关闭，再使用 `DirAccess.rename_absolute` 原子替换，避免 Android 后台杀进程产生 0 字节损坏存档。

---

## 四、Android 真机性能与交付验收清单

### 4.1 静态已具备优化 & 热点关注

- **已具备**：`gl_compatibility` 渲染器；`weather.gd` 自适应 LOD（`PERF_ZOMBIE_THRESHOLD = 12`，`_perf_scale = 0.5`）；`settings_panel.gd` 三档画质（`high` / `medium` / `low`）；0.5× 最近邻量化 PixelFX（`817 KB`）。
- **需真机压测热点**：`HD2DLighting` 逐帧 `_draw()` 灯晕叠加填充率 + `Weather` 暴雪/雷暴粒子与 `CombatBus` 事件高频触发；同屏 ≥15 只丧尸叠加 Boss 觉醒全屏特效时的帧时间尖刺。

### 4.2 分档机型与验收指标矩阵

| 验收项 | 中端机基准（骁龙 778G / 天玑 8100，高画质） | 入门机基准（骁龙 680 / Helio G85，均衡/省电） | 通过判定 |
|---|---|---|---|
| 冷启动至标题页可交互 | ≤ 3.0 s | ≤ 4.5 s | `adb shell am start -W` `TotalTime` |
| 同屏 15 丧尸 + 雷雨/暴雪（60 s） | ≥ 55 FPS（P95 帧时 ≤ 16.6 ms） | ≥ 50 FPS（P95 帧时 ≤ 20.0 ms） | `adb shell dumpsys gfxinfo com.hotblood.zombie framestats` |
| 战斗峰值内存（PSS） | ≤ 350 MB | ≤ 320 MB | `adb shell dumpsys meminfo com.hotblood.zombie` |
| 15 min 连续游玩降频 | 掉帧 ≤ 10%，无明显发烫断触 | 掉帧 ≤ 15%，无闪退/ANR | 帧率曲线 + `logcat` 零 OOM/ANR |
| 超宽屏（20:9）/ 折叠屏（4:3）双横屏旋转 | UI 不裁切、无未遮罩黑边、成就面板居中 | 同左 | 截图核对（重点查 `touch_controls`/`hud`/`achievement_panel`） |
| 覆盖升级与旧档保留（`adb install -r`） | 旧等级/必杀书/成就/设置 100% 继承 | 同左 | v1.2/v3.4/v4.0 测试存档对比 |
| 切后台 / 来电 / 锁屏恢复 | BGM/SFX 正常恢复，触控不卡死按住状态 | 同左 | 连续切换 5 次验证 |
| 正式签名校验 | `android_release_check.py --strict-release` 退出码 `0` | 同左 | CI 自动门禁通过 |

---

## 五、可执行检查脚本使用方式

```bash
# 1. 草稿期完整审查（仅 B/C/D/E 回退或解析错误返回非零）
python3 tools/android_release_check.py --apk build/android/hot-blood-zombie.apk

# 2. 导出 JSON / Markdown 报告
python3 tools/android_release_check.py --apk build/android/hot-blood-zombie.apk --format markdown --json-out /tmp/audit.json

# 3. 正式发版严格门禁（存在任一 RELEASE_BLOCKER / FAIL 即返回退出码 1）
python3 tools/android_release_check.py --apk build/android/hot-blood-zombie.apk --strict-release

# 4. 运行脚本自身单元测试
python3 -m unittest discover -s tools -p "test_*.py" -v
```

---

## 六、`#686` 最小发布防护补丁状态

本分支已对 `.github/workflows/godot-ci.yml` 实施最小发布防护（待复审后合入，不改密钥、不建标签、不触发发布）：

1. **主线/PR Push 仅测试与产出 Artifact**：`release` job 条件改为 `github.event_name == 'push' && startsWith(github.ref, 'refs/tags/v')`，并移除旧 `auto-$(date ...)` 自动发版逻辑，合并后不再误发公开 Release（**关闭 B2**）。
2. **正式版本 tag 禁 debug 回退**：`export-android` 检测到 `refs/tags/vX.Y.Z`（含预发布后缀）时强制要求 3 个正式签名 Secrets 齐全，缺失直接失败，禁止回退 `--export-debug`。
3. **新增 `release-audit` 与严格门禁**：所有构建新增单元测试 + 草稿期审查 job；`release` job 强制校验语义化版本 tag 并执行 `tools/android_release_check.py --apk build/android/hot-blood-zombie.apk --strict-release`，同时把「证书无法校验（`APK_CERT_UNVERIFIED`）」列为阻断项。
4. **未授权素材与正式签名仍照实拦截**：在 A 组旧 5 位角色替换完成（**B1**）及正式签名 Secrets 配置完毕（**B3**）前，正式 tag 门禁会稳定拦截发布。
