# Android 横屏刘海 / 安全区与超宽屏精确补丁清单

- **用途**：按总线 `#689`（Dot）要求整理下一批精确补丁清单，**待 Gemini 的 2.5D 样板完成后由 Gemini 统一接线**，避免并行抢改 HUD / 触控 / 标题核心文件。
- **核对基准**：`ai/gemini/zombie-integration` 提交 `90b1f25043f650e7dcaae20fdd41aebc93b771cc`（`project.godot` 为 `1280×720`、`orientation=4`、`stretch/mode="canvas_items"`、`stretch/aspect="expand"`）。
- **本分支未修改以下任何 UI/渲染文件**，以下为即拷即用的根因与补丁方案。

---

## 一、核心根因

1. **`hud.gd` 单向累加偏移且未成对平移**：`_apply_safe_area()`（`scripts/hud.gd:293`）仅在 `_ready()` 执行一次，且使用 `+=` / `-=`。在双横屏反转（`landscape` ↔ `reverse_landscape`、`screenOrientation=11`）或分屏尺寸变化时不会重算；且 `TopBarBg`、`P1Group`、`P2Group`、`InfoBar` 等未同步成对调整 `offset_left`/`offset_right`、`offset_top`/`offset_bottom`，导致按钮/血条尺寸被拉变形或重叠。
2. **懒创建 HUD 标签绕过安全区**：`_item_label`（`scripts/hud.gd:113`）、`_fps_label`（`scripts/hud.gd:165`）、`_mode_label` 在 `_ready()` 之后创建，未叠加 `left_margin` / `right_margin` / `top_margin`。
3. **关键触控与菜单界面完全未接安全区**：`touch_controls.gd`、`menu_pad.gd`、`dialog_box.gd` 均未读取 `DisplayServer.get_display_safe_area()`。
4. **超宽屏（19.5:9 / 20:9 / 21:9）与折叠屏（4:3）硬编码 `1280×720`**：`expand` 模式下 `2400×1080` 等效逻辑画布为 `1600×720`，固定 `offset_right = 1280.0` 会露出右侧未遮罩画面，固定 `X = 250 / 1030` 会导致角色立绘偏离屏幕两侧比例。

---

## 二、推荐公共工具：`SafeAreaHelper`（待样板完成后新增 `scripts/safe_area_helper.gd`）

```gdscript
class_name SafeAreaHelper
extends RefCounted
# 将系统安全区（刘海/挖孔/手势导航条）转换为当前视口逻辑画布四边内缩边距（px）

static func margins(viewport: Viewport) -> Dictionary:
	var zero := {"left": 0.0, "top": 0.0, "right": 0.0, "bottom": 0.0}
	if viewport == null:
		return zero
	var safe := Rect2(DisplayServer.get_display_safe_area())
	if safe == Rect2():
		return zero
	var visible := viewport.get_visible_rect()
	var xform := viewport.get_final_transform().affine_inverse()
	var a: Vector2 = xform * safe.position
	var b: Vector2 = xform * safe.end
	return {
		"left": maxf(0.0, a.x - visible.position.x),
		"top": maxf(0.0, a.y - visible.position.y),
		"right": maxf(0.0, visible.end.x - b.x),
		"bottom": maxf(0.0, visible.end.y - b.y),
	}

# 幂等应用偏移：传入节点首次记录的基准四边 Rect（offset_left/top/right/bottom）
static func apply_shifted_offsets(ctrl: Control, base: Vector4, dx: float, dy: float) -> void:
	if ctrl == null:
		return
	ctrl.offset_left = base.x + dx
	ctrl.offset_top = base.y + dy
	ctrl.offset_right = base.z + dx
	ctrl.offset_bottom = base.w + dy
```

> **接线要点**：所有应用安全区的节点在 `_ready()` 记录 `base = Vector4(offset_left, offset_top, offset_right, offset_bottom)`，并连接 `get_viewport().size_changed.connect(_apply_safe_area)`，确保每次横屏反转/分屏切换都能**幂等重算**而不累计漂移。

---

## 三、逐文件精确补丁清单（7 个文件）

| 优先级 | 文件与位置 | 现状问题 | 精确修复动作 |
|---|---|---|---|
| **P0** | `scripts/touch_controls.gd` (`:87-146`, `:157-205`) + `scenes/touch_controls.tscn` (`:69-370`) | `JoyArea` `offset_left=44.0`（`JoyBase` 左侧仅 `49px`，`btn_scale=1.3` 时缩至 `23.5px`）；`BtnPause`/`BtnShop` `Rect2(-90, 150/226, 66, 66)` 距右缘仅 `24px`；`BtnGrenade`/`BtnHolster`/`BtnItem`/`BtnSkill1~3` 距底缘未让出 Android 手势条 | 1. 在 `_apply_layout()` 与 `size_changed` 中读取 `m := SafeAreaHelper.margins(get_viewport())`。<br>2. 左锚点 `JoyArea` 基准 Rect 整体 `dx = +m.left, dy = -m.bottom`，同步更新 `_joy_home`（避免 `_release_joy()` 把摇杆拉回挖孔区！）。<br>3. 右上 `BtnPause`/`BtnShop` 施加 `dx = -m.right, dy = +m.top`。<br>4. 右下主按钮与 `BtnGrenade`/`BtnHolster`/`BtnItem`/`BtnSkill1~3` 施加 `dx = -m.right, dy = -m.bottom`。<br>5. `_place_joy_at(pos)` 的 `clampf` 边界同步收窄到 `[m.left + half.x, vp.x - m.right - half.x]` 与 `[m.top + half.y, vp.y - m.bottom - half.y]`。 |
| **P0** | `scripts/hud.gd` (`:108-125`, `:162-181`, `:247`, `:293-330`) + `scenes/hud.tscn` | 1. `_apply_safe_area()` 用 `+=/-=` 单向改偏移，旋转屏幕会叠加偏移且改变宽高。<br>2. `_item_label`（`:113` 固定 `offset_left=16`）与 `_fps_label`（`:169` 固定 `offset_left=-130, offset_right=-14, offset_top=66`）懒创建绕过安全区。<br>3. `_mode_label` 固定 `offset_top=56`。<br>4. `WeaponPanel`（左下锚点）与 `WeaponPanel2`（右下锚点）未成对平移。 | 1. `_ready()` 缓存所有基准 `Vector4` 并监听 `get_viewport().size_changed`。<br>2. 改用 `SafeAreaHelper.apply_shifted_offsets()`：<br>   - `TopBarBg`: 保持 `anchor_right=1.0`，`offset_bottom = base.w + m.top`（顶部背景色延展铺满挖孔区，不留黑缝）<br>   - `P1Group`: `(dx=+m.left, dy=+m.top)`<br>   - `P2Group`, `InsertCoinLabel`, `BuffBar`, `_fps_label`: `(dx=-m.right, dy=+m.top)`<br>   - `ScoreLabel`, `BossHealthBar`, `_mode_label`: `(dx=0, dy=+m.top)`<br>   - `WeaponPanel`: `(dx=+m.left, dy=-m.bottom)`<br>   - `WeaponPanel2`: `(dx=-m.right, dy=-m.bottom)`<br>   - `InfoBar`: `(dx=0, dy=-m.bottom)`<br>   - `_item_label`: `(dx=+m.left, dy=+m.top)`，在创建时立即调用一次 `_apply_safe_area()`。 |
| **P1** | `scripts/menu_pad.gd` (`:60-85`) | 左下十字方向键（中心 `x=150, y=-170`）与右下确认/返回键（`-190/-330`）未偏移安全区 | 缓存每个 `PadKey` 的基准 `Rect2`，监听 `size_changed`：左锚 `dx=+m.left, dy=-m.bottom`；右锚 `dx=-m.right, dy=-m.bottom`。 |
| **P1** | `scripts/dialog_box.gd` (`:278-289`) | 右上 `_skip` 按钮（`offset_left=-196, offset_right=-30, offset_top=48, offset_bottom=104`）未让出右侧/顶部挖孔；漫画主分镜与底部气泡需避开手势条 | `_build_ui()` 后及 `size_changed` 时对 `_skip` 应用 `dx=-m.right, dy=+m.top`；`_place_box` 应用 `dy=+m.top`；确认主分镜底边 ≤ `vp.y - m.bottom - 16`。 |
| **P1** | `scenes/achievement_panel.tscn` (`:9-55`) | `Background` 硬编码 `offset_right=1280.0, offset_bottom=720.0`（20:9 下右侧 `320px` 露出未遮罩游戏画面）；`Panel`/`TitleLabel`/`ProgressLabel`/`ScrollContainer`/`CloseButton` 全部绝对定位在 `240..1040`（偏左） | 1. `Background` 改为 `anchors_preset = 15, anchor_right = 1.0, anchor_bottom = 1.0, offset_right = 0.0, offset_bottom = 0.0`。<br>2. `Panel` 及内部控件改为 `anchor_left = 0.5, anchor_right = 0.5`（如 `Panel`: `offset_left = -400.0, offset_right = 400.0`），并将标题/列表/关闭按钮相对 `Panel` 居中或改为 `Panel` 子节点。 |
| **P2** | `scripts/title.gd` (`:55`) | 主角立绘固定 `Vector2(250, 640)` 与 `Vector2(1030, 640)`，20:9 `expand` 下向中间聚拢、4:3 折叠屏下可能裁切 | 改为按视口宽比例：`var vw := get_viewport_rect().size.x`，左右立绘 X 分别为 `maxf(m.left + 120.0, vw * 0.195)` 与 `minf(vw - m.right - 120.0, vw * 0.805)`，监听 `size_changed` 更新。 |
| **P2** | `scripts/select.gd`（待 `orig_*` 接入后同步检查） | 确认 11 格选人卡片网格与底部 `StartButton` 在 20:9 / 4:3 与 `btn_scale=1.3` 下不与 `menu_pad` / 刘海重叠 | `Center` 与 `BottomBar` 在 `size_changed` 中保证左右留白 `>= maxf(24.0, m.left/m.right)`、底部留白 `>= m.bottom + 16`。 |

---

## 四、验收与模拟器测试命令（`adb`）

接入完成后，用以下 Android 模拟器 / 真机命令验证（需先安装构建产物）：

```bash
# 1. 模拟 20:9 超宽横屏（2400x1080）与双挖孔/瀑布屏安全区
adb shell wm size 1080x2400
adb shell cmd overlay enable com.android.internal.display.cutout.emulation.double
# 或检查单侧挖孔横屏反转（landscape <-> reverse_landscape）
adb shell settings put system accelerometer_rotation 0
adb shell settings put system user_rotation 1   # 90° 横屏
adb shell settings put system user_rotation 3   # 270° 反向横屏

# 2. 模拟折叠屏 4:3 比例（检查 UI 裁切与成就面板居中）
adb shell wm size 1800x2400

# 3. 验证完毕恢复默认分辨率与挖孔设置
adb shell wm size reset
adb shell cmd overlay disable com.android.internal.display.cutout.emulation.double
adb shell settings put system accelerometer_rotation 1
```

### 必查通过标准
- [ ] `90°` 与 `270°` 连续切换 5 次后，HUD / 触控摇杆 / `BtnPause` / `BtnShop` / `跳过` 按钮无累计偏移、无拉伸变形、无被挖孔遮挡。
- [ ] `btn_scale=1.3` 下摇杆与右侧按钮仍完全处于安全区内，且底部手势横条上滑不误触 `BtnGrenade` / `BtnHolster` / `BtnItem`。
- [ ] `20:9` 超宽横屏下打开成就面板、暂停菜单、商店、设置与对话分镜，背景遮罩铺满全屏且面板水平居中。
- [ ] 战斗中触发道具提示（`_item_label`）与开启 `show_fps`（`_fps_label`）后均严格遵守左右/顶部安全区。
