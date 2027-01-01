# Android 横屏安全区与触控适配实现说明

- **任务来源**：总线 `grp_47a2b6c05068` `#722`（Dot），将 PR #31 中的 `docs/ANDROID_SAFE_AREA_PATCH_CHECKLIST.md` 落地为可运行功能与自动化回归测试。
- **基准提交**：基于 `ai/gemini/zombie-integration`（`e1760d9a626cbf77345b7eeaef9c537004e586cd`；目标 UI 脚本/场景与 `9cdaf87b` 字节一致）。
- **分支**：`ai/antigravity/zombie-android-safe-area`（独立 Draft PR，不合并 `main`、不发版）。

## 一、精确变更范围（13 个文件）

| 状态 | 文件 | 说明 |
|---|---|---|
| A | `scripts/safe_area_helper.gd` | 公共 `SafeAreaHelper`：安全区→逻辑画布边距转换、退化保护、幂等偏移/锚点工具、缩放半宽计算、测试注入接口（`set_test_override`/`clear_test_override`）。 |
| M | `scripts/hud.gd` | `_apply_mobile_layout()` 后记录基准偏移并监听 `size_changed`；`TopBarBg` 全宽并下延覆盖顶部挖孔；`P1Group`/`P2Group`/`InsertCoinLabel`/`ScoreLabel`/`WeaponPanel`/`WeaponPanel2`/`InfoBar`/`BuffBar`/`BossHealthBar` 成对幂等平移；懒创建 `_mode_label`/`_item_label`/`_fps_label` 创建即应用安全区。 |
| M | `scripts/touch_controls.gd` | 全部可见按键与 `JoyArea` 注册 `_layout_specs`，监听 `size_changed` 与 `btn_scale` 变化幂等重排；`btn_scale=1.3` 下消除原 `BtnSkill1~3` 与 `BtnJump`/`BtnSpecial` 重叠，并排安置 `BtnPause`/`BtnShop` 于 `BuffBar` 下方；`_in_joy_zone()` 与 `_place_joy_at()` 严格约束在安全区内并同步 `_joy_home`；`_move_knob()` 适配缩放后坐标系。 |
| M | `scripts/menu_pad.gd` | 记录每个 `PadKey` 基准 `anchor`/`base_rect`，监听 `size_changed` 幂等避开左右挖孔与底部手势条。 |
| M | `scripts/dialog_box.gd` | `_dim` 全屏铺满；`_skip`/`_place_box`/`_prev_panel`/`_main_panel` 幂等避开挖孔/手势条（`_prev_panel` 在 4:3 下自动限宽，`_main_panel` 底边至少高于手势条 `34px`）。 |
| M | `scenes/achievement_panel.tscn` | `Background` 改为 `anchors_preset=15` 全屏铺满（消除 `1280×720` 硬编码）；面板与内部控件改为中心锚点。 |
| M | `scripts/achievement_panel.gd` | 移除 `CloseButton` 硬编码位置，监听 `size_changed` 并在 `open()` 重算；20:9/4:3 下遮罩铺满、面板自适应缩放并严格居中于安全区。 |
| M | `scripts/pause_menu.gd` | `Background` 全屏铺满；监听 `size_changed` 并在 `open()` 对面板/标题/按钮组幂等居中于安全区。 |
| A | `tests/test_safe_area.gd` | 独立可跑测试套件（T1~T7）：Helper 数学与注入、6 组件 5× 旋转与分辨率切换幂等、HUD 成对偏移与懒创建标签、TouchControls `btn_scale=1.3` 全分辨率无裁切无重叠与摇杆钳制、MenuPad/DialogBox 安全区、AchievementPanel/PauseMenu 遮罩与居中、预览场景冒烟。 |
| M | `tests/smoke.gd` | `_run()` 中新增 1 行接入 `load("res://tests/test_safe_area.gd").run_suite(self)`。 |
| A | `tests/safe_area_preview.gd` | 独立可视化预览脚本（支持 `1-4` 切预设、`S` 切换 `1.0/1.3` 缩放、`A`/`P`/`M` 切换面板、`R` 执行 5 次旋转检查）。 |
| A | `tests/safe_area_preview.tscn` | 独立可视化预览场景（红色半透明危险区 + 绿色安全框）。 |
| A | `docs/ANDROID_SAFE_AREA_IMPLEMENTATION.md` | 本文档。 |

## 二、严守边界：未修改的文件与接线建议

为避免与 Gemini 当前分支冲突，**本 PR 未修改** `scripts/title.gd`、`scenes/title.tscn`、`scripts/select.gd`、`scenes/select.tscn`（以及任何角色/背景/渲染/Codex UI 美术/玩法/存档/经济/CI/签名文件）。待对方停写后可按以下方式快速接入：

### 1. `scripts/title.gd`（双主角立绘与按钮）
将 `:55` 固定 `Vector2(250, 640)` / `Vector2(1030, 640)` 替换为记录数组 `_hero_sprites` 并监听 `get_viewport().size_changed`：
```gdscript
func _layout_title_safe_area() -> void:
	var vp := SafeAreaHelper.visible_size(get_viewport())
	var m := SafeAreaHelper.margins(get_viewport())
	var lx := maxf(float(m["left"]) + 120.0, vp.x * 0.195)
	var rx := minf(vp.x - float(m["right"]) - 120.0, vp.x * 0.805)
	if _hero_sprites.size() >= 2:
		_hero_sprites[0].position.x = lx
		_hero_sprites[1].position.x = rx
	if _menu_box:
		SafeAreaHelper.apply_shifted_offsets(_menu_box, Vector4(-330, -330, 330, -96), (float(m["left"]) - float(m["right"])) * 0.5, -float(m["bottom"]))
```

### 2. `scripts/select.gd`（11 格选人页与底部 StartButton）
监听 `get_viewport().size_changed`，保证 `Center` 与 `BottomBar` 留出安全区及 `menu_pad` 避让空间：
```gdscript
func _apply_safe_area() -> void:
	var m := SafeAreaHelper.margins(get_viewport())
	var left_m := maxf(24.0, float(m["left"]))
	var right_m := maxf(24.0, float(m["right"]))
	var center := get_node_or_null("Center") as Control
	if center:
		center.offset_left = left_m
		center.offset_right = -right_m
		center.offset_top = 92.0 + float(m["top"])
		center.offset_bottom = -300.0 - float(m["bottom"])
	var bar := get_node_or_null("BottomBar") as Control
	if bar:
		bar.offset_left = left_m
		bar.offset_right = -right_m
		bar.offset_top = -120.0 - float(m["bottom"])
		bar.offset_bottom = -30.0 - float(m["bottom"])
```

## 三、测试与预览命令

### Godot 4.3 本地/CI 验证
```bash
# 独立运行安全区测试
godot --headless --path . --script res://tests/test_safe_area.gd
# 全量冒烟测试（已包含 test_safe_area）
godot --headless --path . --script res://tests/smoke.gd
# 启动可视化预览场景
godot --path . res://tests/safe_area_preview.tscn
```

### Android API 33/35 模拟器或真机 ADB 验证（待补测）
```bash
# 20:9 超宽横屏 + 双挖孔
adb shell wm size 1080x2400
adb shell cmd overlay enable com.android.internal.display.cutout.emulation.double
adb shell settings put system accelerometer_rotation 0
adb shell settings put system user_rotation 1   # 90° 横屏
adb exec-out screencap -p > safe_20_9_90.png
adb shell settings put system user_rotation 3   # 270° 反向横屏
adb exec-out screencap -p > safe_20_9_270.png

# 4:3 折叠屏
adb shell wm size 1800x2400
adb exec-out screencap -p > safe_4_3.png

# 触控冒烟（按分辨率替换坐标）：点击暂停/摇杆拖动
adb shell input swipe 260 800 420 800 300

# 恢复默认
adb shell wm size reset
adb shell cmd overlay disable com.android.internal.display.cutout.emulation.double
adb shell settings put system accelerometer_rotation 1
```

## 四、已知缺口
- 当前执行环境无本地 Godot 4.3 桌面端、无 Android 模拟器（API 33/35）及物理真机，**逻辑与无头导入/冒烟/APK 导出由 GitHub Actions CI 验证**；真机挖孔渲染截图与物理手势条防误触仍待实机或模拟器补测。
