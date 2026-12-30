extends CanvasLayer
# 移动端触摸控件 V2.1（手感重做）
# - 浮动摇杆：左半屏任意位置按下，摇杆就以手指为中心出现；松手回到左下角原位。
# - 摇杆左右 = 移动，往下推 = 下蹲/上车（不再需要去点左上角小按钮）。
# - 按钮判定改为「圆形 + 放大 20%」，并支持手指在按钮之间滑动切换（格斗游戏常用搓招方式）。
# - 离开场景 / 切到后台时自动松开所有按键，修复「重开后人物自己一直走」的问题。
# 通过 Input.action_press / Input.action_release 驱动已注册输入动作。

const DEAD_ZONE := 18.0          # 摇杆死区（像素），小于此偏移不算移动
const KNOB_RADIUS := 70.0        # 摇杆头最大偏移
const CROUCH_RATIO := 0.6        # 往下推超过半径 60% 且明显偏下 → 下蹲
const JOY_ZONE_WIDTH := 0.45     # 左侧 45% 屏幕都可以按出摇杆
const JOY_ZONE_TOP := 150.0      # 顶部 150 像素留给血条和小按钮
const BUTTON_HIT_SCALE := 1.2    # 按钮判定半径放大倍数（手指粗，判定要宽松）
const JOY_IDLE_ALPHA := 0.55
const JOY_ACTIVE_ALPHA := 0.95

# 各按钮正常/按下配色（按下提亮 + 提高不透明度）
const SHOOT_NORMAL := Color(0.9, 0.12, 0.12, 0.9)
const SHOOT_PRESSED := Color(1.0, 0.38, 0.38, 1.0)
const JUMP_NORMAL := Color(0.15, 0.45, 0.95, 0.9)
const JUMP_PRESSED := Color(0.4, 0.65, 1.0, 1.0)
const SPECIAL_NORMAL := Color(1.0, 0.8, 0.1, 0.9)
const SPECIAL_PRESSED := Color(1.0, 0.9, 0.35, 1.0)
const WHITE_NORMAL := Color(0.92, 0.92, 0.95, 0.8)
const WHITE_PRESSED := Color(1.0, 1.0, 1.0, 0.95)
const SMALL_NORMAL := Color(0.85, 0.85, 0.9, 0.5)
const SMALL_PRESSED := Color(0.95, 0.95, 1.0, 0.85)
const CUSTOM_NORMAL := Color(0.25, 0.25, 0.3, 0.5)
const CUSTOM_PRESSED := Color(0.45, 0.45, 0.55, 0.85)

# 主按钮显示的中文字（原先显示的是 A/B/X/Y 手柄图标，玩家看不懂哪个是哪个）
const BUTTON_TEXT := {
	"BtnShoot": "射击",
	"BtnJump": "跳",
	"BtnMelee": "拳",
	"BtnSpecial": "觉醒",
}

var joy_area: Control
var joy_base: Panel
var joy_knob: Panel
var joy_index := -1
var joy_h_dir := ""
var joy_crouch := false
var _joy_home := Vector2.ZERO    # 摇杆底座原位（左上角坐标）
var buttons: Dictionary = {}
var custom_buttons: Dictionary = {}

var p2_touch_enabled: bool = false
var _skill_buttons: Array = []
var _layout_specs: Array = []


func _ready() -> void:
	joy_area = $JoyArea
	joy_base = $JoyArea/JoyBase
	joy_knob = $JoyArea/JoyBase/JoyKnob
	joy_base.visible = true
	joy_base.modulate.a = JOY_IDLE_ALPHA

	_register_button("BtnShoot", "shoot", SHOOT_NORMAL, SHOOT_PRESSED)
	_register_button("BtnJump", "jump", JUMP_NORMAL, JUMP_PRESSED)
	_register_button("BtnMelee", "melee", WHITE_NORMAL, WHITE_PRESSED)
	_register_button("BtnSpecial", "special", SPECIAL_NORMAL, SPECIAL_PRESSED)
	_register_button("BtnCrouch", "crouch", SMALL_NORMAL, SMALL_PRESSED)
	_register_button("BtnRestart", "restart", SPECIAL_NORMAL, SPECIAL_PRESSED)
	# 互动键复用 crouch 动作
	_register_button("BtnInteract", "crouch", SMALL_NORMAL, SMALL_PRESSED)
	# 商店 / 暂停（自定义回调）
	_register_custom_button("BtnShop", "shop")
	_register_custom_button("BtnPause", "pause")

	_add_extra_buttons()
	_apply_button_text()
	_apply_layout()
	var vp := get_viewport()
	if vp and not vp.size_changed.is_connected(_apply_safe_area):
		vp.size_changed.connect(_apply_safe_area)
	apply_button_scale()
	_apply_safe_area()
	# 等布局算完再记录摇杆原位
	_capture_joy_home.call_deferred()
	apply_button_scale.call_deferred()


func _capture_joy_home() -> void:
	_joy_home = joy_base.position
	_reset_knob()


# V2.4 布局重排：屏幕下方只留摇杆和主按钮，小按钮挪到右侧一列，互不遮挡
func _set_rect(ctrl: Control, anchor: Vector2, rect: Rect2) -> void:
	ctrl.anchor_left = anchor.x
	ctrl.anchor_right = anchor.x
	ctrl.anchor_top = anchor.y
	ctrl.anchor_bottom = anchor.y
	ctrl.offset_left = rect.position.x
	ctrl.offset_top = rect.position.y
	ctrl.offset_right = rect.end.x
	ctrl.offset_bottom = rect.end.y


# V3.5 设置里的「按键大小」：按钮和摇杆整体放大 / 缩小（以各自中心为准）
func apply_button_scale() -> void:
	var s := clampf(float(ProfilePort.setting("btn_scale", 1.0)), 0.7, 1.4)
	var op := clampf(float(ProfilePort.setting("btn_opacity", 0.9)), 0.35, 1.0)
	var nodes: Array = buttons.keys()
	for cb in custom_buttons.keys():
		nodes.append(cb)
	var ja := get_node_or_null("JoyArea") as Control
	if ja:
		nodes.append(ja)
	for n in nodes:
		var c := n as Control
		if c == null or not is_instance_valid(c):
			continue
		var sz := Vector2(c.offset_right - c.offset_left, c.offset_bottom - c.offset_top)
		if sz.x <= 0.0 or sz.y <= 0.0:
			sz = c.size
		c.pivot_offset = sz * 0.5
		c.scale = Vector2(s, s)
		c.modulate.a = op
	if not _layout_specs.is_empty():
		_apply_safe_area()


func _set_layout_spec(node_name: String, anchor: Vector2, rect: Rect2, group: String) -> void:
	var ctrl := get_node_or_null(node_name) as Control
	if ctrl == null:
		return
	_set_rect(ctrl, anchor, rect)
	_layout_specs.append({"node": ctrl, "anchor": anchor, "rect": rect, "group": group})


func apply_safe_area() -> void:
	_apply_safe_area()


func _apply_safe_area() -> void:
	var m := SafeAreaHelper.margins(get_viewport())
	var left_m := float(m["left"])
	var top_m := float(m["top"])
	var right_m := float(m["right"])
	var bottom_m := float(m["bottom"])
	for entry in _layout_specs:
		var c: Control = entry["node"]
		if c == null or not is_instance_valid(c):
			continue
		var anchor: Vector2 = entry["anchor"]
		var base_rect: Rect2 = entry["rect"]
		var group: String = String(entry["group"])
		var dx := 0.0
		var dy := 0.0
		var extra := SafeAreaHelper.scale_extra_half_extent(base_rect.size, c.scale.x)
		match group:
			"bottom_left":
				dx = left_m
				dy = -bottom_m
				if base_rect.position.x - extra.x < 0.0:
					dx += -(base_rect.position.x - extra.x)
				if base_rect.end.y + extra.y > 0.0:
					dy -= (base_rect.end.y + extra.y)
			"top_right":
				dx = -right_m
				dy = top_m
				if base_rect.end.x + extra.x > 0.0:
					dx -= (base_rect.end.x + extra.x)
				if base_rect.position.y - extra.y < 0.0:
					dy += -(base_rect.position.y - extra.y)
			"bottom_right":
				dx = -right_m
				dy = -bottom_m
				if base_rect.end.x + extra.x > 0.0:
					dx -= (base_rect.end.x + extra.x)
				if base_rect.end.y + extra.y > 0.0:
					dy -= (base_rect.end.y + extra.y)
			"center":
				dx = (left_m - right_m) * 0.5
				dy = (top_m - bottom_m) * 0.5
		SafeAreaHelper.apply_shifted_rect(c, anchor, base_rect, dx, dy)
	if joy_area and joy_base:
		var ja_sz := Vector2(joy_area.offset_right - joy_area.offset_left, joy_area.offset_bottom - joy_area.offset_top)
		var jb_sz := joy_base.size
		if jb_sz == Vector2.ZERO:
			jb_sz = Vector2(joy_base.offset_right - joy_base.offset_left, joy_base.offset_bottom - joy_base.offset_top)
		_joy_home = (ja_sz - jb_sz) * 0.5
		if joy_index == -1:
			joy_base.position = _joy_home
			_reset_knob()


func _apply_layout() -> void:
	_layout_specs.clear()
	# 左上「↓」下蹲键去掉：摇杆往下推就是下蹲
	# 右下按钮背后的灰色大底板去掉，按钮直接放在画面上（街机风）
	var group_bg := get_node_or_null("ActionGroup") as Control
	if group_bg:
		group_bg.visible = false
	var crouch_btn := get_node_or_null("BtnCrouch") as Control
	if crouch_btn:
		crouch_btn.visible = false
	# 摇杆与右下动作键（1.3x 缩放下在 20:9 / 16:9 / 4:3 + 双挖孔 + 手势条内均无裁切无重叠）
	_set_layout_spec("JoyArea", Vector2(0, 1), Rect2(44, -224, 180, 180), "bottom_left")
	_set_layout_spec("BtnShoot", Vector2(1, 1), Rect2(-156, -156, 120, 120), "bottom_right")
	_set_layout_spec("BtnJump", Vector2(1, 1), Rect2(-268, -268, 96, 96), "bottom_right")
	_set_layout_spec("BtnSpecial", Vector2(1, 1), Rect2(-138, -288, 96, 96), "bottom_right")
	_set_layout_spec("BtnMelee", Vector2(1, 1), Rect2(-384, -204, 88, 88), "bottom_right")
	_set_layout_spec("BtnGrenade", Vector2(1, 1), Rect2(-282, -112, 78, 78), "bottom_right")
	_set_layout_spec("BtnHolster", Vector2(1, 1), Rect2(-380, -90, 68, 68), "bottom_right")
	_set_layout_spec("BtnItem", Vector2(1, 1), Rect2(-468, -86, 66, 66), "bottom_right")
	_set_layout_spec("BtnSkill1", Vector2(1, 1), Rect2(-392, -310, 62, 62), "bottom_right")
	_set_layout_spec("BtnSkill2", Vector2(1, 1), Rect2(-304, -364, 62, 62), "bottom_right")
	_set_layout_spec("BtnSkill3", Vector2(1, 1), Rect2(-210, -384, 62, 62), "bottom_right")
	# 暂停 / 商店并排置于 BuffBar 下方，互动键位于暂停键下方，避开顶部增益与右下觉醒键
	_set_layout_spec("BtnPause", Vector2(1, 0), Rect2(-90, 140, 66, 66), "top_right")
	_set_layout_spec("BtnShop", Vector2(1, 0), Rect2(-186, 140, 66, 66), "top_right")
	_set_layout_spec("BtnInteract", Vector2(1, 0), Rect2(-90, 232, 64, 64), "top_right")
	# 重开：平时隐藏，游戏结束时出现在结算框下方正中
	var restart_btn := get_node_or_null("BtnRestart") as Control
	if restart_btn:
		_set_layout_spec("BtnRestart", Vector2(0.5, 0.5), Rect2(-90, 125, 180, 64), "center")
		restart_btn.visible = false
		var lbl := restart_btn.get_node_or_null("Label") as Label
		if lbl:
			lbl.add_theme_font_size_override("font_size", 28)
			lbl.add_theme_color_override("font_color", Color(0.15, 0.1, 0.05, 1))
			lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
			lbl.offset_left = 0
			lbl.offset_top = 0
			lbl.offset_right = 0
			lbl.offset_bottom = 0


func _process(_delta: float) -> void:
	var restart_btn := get_node_or_null("BtnRestart") as Control
	if restart_btn:
		restart_btn.visible = _is_game_over()
	_update_skill_button_cds()


# V3.1 新增两个小圆键：「雷」扔手雷、「收枪」收枪/掏枪（复制拳键的样子）
func _add_extra_buttons() -> void:
	var src := get_node_or_null("BtnMelee") as Control
	if src == null or get_node_or_null("BtnGrenade"):
		return
	var specs := [
		["BtnGrenade", "grenade", "扔", Rect2(-282, -112, 78, 78), Color(0.35, 0.55, 0.2, 0.9), Color(0.55, 0.8, 0.35, 1.0)],
		["BtnHolster", "holster", "收枪", Rect2(-380, -90, 68, 68), Color(0.3, 0.3, 0.36, 0.85), Color(0.5, 0.5, 0.6, 1.0)],
		["BtnItem", "use_item", "道具", Rect2(-468, -86, 66, 66), Color(0.55, 0.4, 0.15, 0.85), Color(0.85, 0.65, 0.3, 1.0)],
	]
	for sp in specs:
		var b := src.duplicate() as Control
		b.name = sp[0]
		add_child(b)
		_set_rect(b, Vector2(1, 1), sp[3])
		var icon := b.get_node_or_null("IconTex")
		if icon:
			icon.visible = false
		var lbl := b.get_node_or_null("Label") as Label
		if lbl:
			lbl.visible = true
			lbl.text = sp[2]
			lbl.add_theme_font_size_override("font_size", 24 if String(sp[2]).length() > 1 else 30)
			lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
			lbl.add_theme_constant_override("outline_size", 6)
			lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
			lbl.offset_left = 0
			lbl.offset_top = 0
			lbl.offset_right = 0
			lbl.offset_bottom = 0
		_register_button(sp[0], sp[1], sp[4], sp[5])
	# V4.1 DNF 3 大主动功夫小技能栏（上挑 / 疾风冲 / 崩山震，带实时 CD 显示）
	var skill_specs := [
		["BtnSkill1", "skill_0", "挑", Rect2(-392, -310, 62, 62), Color(0.18, 0.55, 0.85, 0.88), Color(0.4, 0.82, 1.0, 1.0)],
		["BtnSkill2", "skill_1", "冲", Rect2(-304, -364, 62, 62), Color(0.85, 0.52, 0.14, 0.88), Color(1.0, 0.78, 0.32, 1.0)],
		["BtnSkill3", "skill_2", "震", Rect2(-210, -384, 62, 62), Color(0.76, 0.22, 0.22, 0.88), Color(1.0, 0.45, 0.35, 1.0)],
	]
	for ssp in skill_specs:
		var sb := src.duplicate() as Control
		sb.name = ssp[0]
		add_child(sb)
		_set_rect(sb, Vector2(1, 1), ssp[3])
		var sicon := sb.get_node_or_null("IconTex")
		if sicon:
			sicon.visible = false
		var slbl := sb.get_node_or_null("Label") as Label
		if slbl:
			slbl.visible = true
			slbl.text = ssp[2]
			slbl.add_theme_font_size_override("font_size", 24)
			slbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
			slbl.add_theme_constant_override("outline_size", 5)
			slbl.set_anchors_preset(Control.PRESET_FULL_RECT)
			slbl.offset_left = 0
			slbl.offset_top = 0
			slbl.offset_right = 0
			slbl.offset_bottom = 0
		_register_custom_button(ssp[0], ssp[1])
		_skill_buttons.append({"node": sb, "label": slbl, "base_text": ssp[2], "slot": _skill_buttons.size()})


# 主按钮：隐藏手柄字母图标，显示中文字
func _apply_button_text() -> void:
	for node_name in BUTTON_TEXT:
		var btn := get_node_or_null(node_name)
		if btn == null:
			continue
		var icon := btn.get_node_or_null("IconTex")
		if icon:
			icon.visible = false
		var label := btn.get_node_or_null("Label") as Label
		if label:
			label.visible = true
			label.text = BUTTON_TEXT[node_name]
			label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
			label.add_theme_constant_override("outline_size", 6)
			# 文字框撑满按钮，保证居中
			label.set_anchors_preset(Control.PRESET_FULL_RECT)
			label.offset_left = 0
			label.offset_top = 0
			label.offset_right = 0
			label.offset_bottom = 0


# 把按钮 Panel 的共享 stylebox 复制成独立实例，避免按一个按钮污染其它。
func _make_unique_style(node: Node) -> StyleBoxFlat:
	var panel := node as Panel
	if panel == null:
		return null
	var sb := panel.get_theme_stylebox("panel") as StyleBoxFlat
	if sb == null:
		return null
	var dup := sb.duplicate() as StyleBoxFlat
	# V2.4 街机按钮样式：黑色粗边 + 底部投影，像街机台上的圆按钮
	dup.border_color = Color(0, 0, 0, 0.9)
	dup.set_border_width_all(5)
	dup.shadow_color = Color(0, 0, 0, 0.45)
	dup.shadow_size = 0
	dup.shadow_offset = Vector2(0, 6)
	dup.shadow_size = 1
	panel.add_theme_stylebox_override("panel", dup)
	return dup


func _register_button(node_name: String, action: String, normal: Color, pressed: Color) -> void:
	var n := get_node_or_null(node_name)
	if n == null:
		return
	var sb := _make_unique_style(n)
	if sb:
		sb.bg_color = normal
	buttons[n] = { "action": action, "index": -1, "style": sb, "normal": normal, "pressed": pressed }


func _register_custom_button(node_name: String, kind: String) -> void:
	var n := get_node_or_null(node_name)
	if n == null:
		return
	var sb := _make_unique_style(n)
	if sb:
		sb.bg_color = CUSTOM_NORMAL
	custom_buttons[n] = { "kind": kind, "index": -1, "style": sb, "normal": CUSTOM_NORMAL, "pressed": CUSTOM_PRESSED }


# 圆形判定（放大 20%），比原来的方框判定更贴手指
func _hit(ctrl: Control, pos: Vector2) -> bool:
	if not ctrl.is_visible_in_tree():
		return false
	var r := ctrl.get_global_rect()
	var radius := maxf(r.size.x, r.size.y) * 0.5 * BUTTON_HIT_SCALE
	return pos.distance_to(r.get_center()) <= radius


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch:
		_touch(event as InputEventScreenTouch)
	elif event is InputEventScreenDrag:
		_drag(event as InputEventScreenDrag)


func _notification(what: int) -> void:
	# 切到后台 / 来电 / 下拉通知栏时，手指的抬起事件可能丢失，统一松开
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		release_all()


func _exit_tree() -> void:
	# 重开/换场景时松开所有按键（Input 状态是全局的，不松开会带到下一局）
	release_all()


func release_all() -> void:
	if joy_index != -1 or joy_h_dir != "" or joy_crouch:
		_release_joy()
	for b in buttons:
		var info: Dictionary = buttons[b]
		if info["index"] != -1:
			_release_button(info)
	for b in custom_buttons:
		var info: Dictionary = custom_buttons[b]
		info["index"] = -1
		if info["style"]:
			info["style"].bg_color = info["normal"]


func _in_joy_zone(pos: Vector2) -> bool:
	var vp := SafeAreaHelper.visible_size(get_viewport())
	var m := SafeAreaHelper.margins(get_viewport())
	return pos.x >= float(m["left"]) and pos.x <= vp.x * JOY_ZONE_WIDTH and pos.y >= JOY_ZONE_TOP + float(m["top"]) and pos.y <= vp.y - float(m["bottom"])


# 扩大判定区重叠时，按距各自按钮中心的相对距离选中，避免主键抢走技能键。
func _pick_touch_button(pos: Vector2) -> Control:
	var best: Control = null
	var score := INF
	for group in [buttons, custom_buttons]:
		for key in group:
			var ctrl := key as Control
			if not _hit(ctrl, pos):
				continue
			var rect := ctrl.get_global_rect()
			var distance := pos.distance_to(rect.get_center()) / maxf(1.0, maxf(rect.size.x, rect.size.y))
			if distance < score:
				score = distance
				best = ctrl
	return best


func _touch(ev: InputEventScreenTouch) -> void:
	if ev.pressed:
		var target := _pick_touch_button(ev.position)
		if target:
			var custom := custom_buttons.has(target)
			var info: Dictionary = custom_buttons[target] if custom else buttons[target]
			if info["index"] != -1:
				return
			if not custom:
				_press_button(info, ev.index)
			else:
				info["index"] = ev.index
				if info["style"]:
					info["style"].bg_color = info["pressed"]
				_on_custom_button_pressed(info["kind"])
			return
		# 左半屏：浮动摇杆（或设置里选「固定摇杆」则留在左下角原位）
		if joy_index == -1 and _in_joy_zone(ev.position):
			joy_index = ev.index
			if not bool(ProfilePort.setting("joy_fixed", false)):
				_place_joy_at(ev.position)
			joy_base.modulate.a = JOY_ACTIVE_ALPHA
			_move_knob(ev.position)
		return

	# 抬起
	if ev.index == joy_index:
		_release_joy()
		return
	for b in buttons:
		var info: Dictionary = buttons[b]
		if info["index"] == ev.index:
			_release_button(info)
			return
	for b in custom_buttons:
		var info: Dictionary = custom_buttons[b]
		if info["index"] == ev.index:
			info["index"] = -1
			if info["style"]:
				info["style"].bg_color = info["normal"]
			return


func _drag(ev: InputEventScreenDrag) -> void:
	if ev.index == joy_index:
		_move_knob(ev.position)
		return
	# 手指按着一个按钮滑到另一个按钮上：松开旧的、按下新的（只在主动作按钮之间切换）
	var held: Dictionary = {}
	for b in buttons:
		if buttons[b]["index"] == ev.index:
			held = buttons[b]
			if _hit(b, ev.position):
				return  # 还在原按钮上
			break
	if held.is_empty():
		return
	for b in buttons:
		var info: Dictionary = buttons[b]
		if info["index"] == -1 and info["action"] != "restart" and _hit(b, ev.position):
			_release_button(held)
			_press_button(info, ev.index)
			return


func _press_button(info: Dictionary, index: int) -> void:
	info["index"] = index
	Input.action_press(info["action"])
	if info["style"]:
		info["style"].bg_color = info["pressed"]
	if info["action"] == "restart" and _is_game_over():
		_restart_game()


func _release_button(info: Dictionary) -> void:
	Input.action_release(info["action"])
	info["index"] = -1
	if info["style"]:
		info["style"].bg_color = info["normal"]


func _on_custom_button_pressed(kind: String) -> void:
	var g := _find_game()
	if g == null:
		return
	if kind == "shop" and g.has_method("_toggle_shop"):
		g._toggle_shop()
	elif kind == "pause" and g.has_method("toggle_pause"):
		g.toggle_pause()
	elif kind.begins_with("skill_"):
		var slot := int(kind.replace("skill_", ""))
		var pl := g.get("player") as Node
		if pl and pl.has_method("cast_skill"):
			pl.cast_skill(slot)


func _restart_game() -> void:
	# 走游戏主控的重开（会清空本局金币），找不到时退回直接重载
	var g := _find_game()
	if g and g.has_method("_restart_game"):
		g._restart_game()
	else:
		get_tree().reload_current_scene()


func _find_game() -> Node:
	var cs := get_tree().current_scene
	if cs and (cs.has_method("_toggle_shop") or cs.has_method("toggle_pause")):
		return cs
	var root_game := get_node_or_null("/root/Game")
	if root_game:
		return root_game
	return null


# 把摇杆底座移到以 pos 为中心（不超出安全区）
func _place_joy_at(pos: Vector2) -> void:
	var vp := SafeAreaHelper.visible_size(get_viewport())
	var m := SafeAreaHelper.margins(get_viewport())
	var s := joy_area.scale if joy_area else Vector2.ONE
	var base_sz := joy_base.size
	if base_sz == Vector2.ZERO:
		base_sz = Vector2(joy_base.offset_right - joy_base.offset_left, joy_base.offset_bottom - joy_base.offset_top)
	var half := base_sz * 0.5 * s
	var min_x := float(m["left"]) + half.x
	var max_x := maxf(min_x, vp.x - float(m["right"]) - half.x)
	var min_y := float(m["top"]) + half.y
	var max_y := maxf(min_y, vp.y - float(m["bottom"]) - half.y)
	var center := Vector2(clampf(pos.x, min_x, max_x), clampf(pos.y, min_y, max_y))
	joy_base.global_position = center - half


func _move_knob(world_pos: Vector2) -> void:
	var s := joy_area.scale if joy_area else Vector2.ONE
	var sx := maxf(0.01, s.x)
	var sy := maxf(0.01, s.y)
	var center := joy_base.global_position + joy_base.size * 0.5 * Vector2(sx, sy)
	var raw_off := world_pos - center
	var off := Vector2(raw_off.x / sx, raw_off.y / sy)
	if off.length() > KNOB_RADIUS:
		off = off.normalized() * KNOB_RADIUS
	joy_knob.position = joy_base.size * 0.5 - joy_knob.size * 0.5 + off

	# 左右移动
	var h := off.x
	if absf(h) > DEAD_ZONE:
		var dir := "right" if h > 0.0 else "left"
		if joy_h_dir != dir:
			_release_h_dir()
			Input.action_press("move_" + dir)
			joy_h_dir = dir
	else:
		_release_h_dir()

	# V4.1 2.5D 纵深走位：摇杆上下推动控制街道纵深 depth_y
	var g25 := _find_game()
	if g25:
		var pl25 := g25.get("player") as Node
		if pl25 and "touch_depth_axis" in pl25:
			pl25.touch_depth_axis = clampf(off.y / KNOB_RADIUS, -1.0, 1.0) if absf(off.y) > DEAD_ZONE * 0.8 else 0.0
	# 往下推 = 下蹲（需明显偏下，避免左右移动时误蹲）
	var want_crouch := off.y > KNOB_RADIUS * CROUCH_RATIO and off.y > absf(off.x) * 1.2
	if want_crouch != joy_crouch:
		joy_crouch = want_crouch
		if want_crouch:
			Input.action_press("crouch")
		else:
			Input.action_release("crouch")


func _release_joy() -> void:
	_release_h_dir()
	var g25r := _find_game()
	if g25r:
		var pl25r := g25r.get("player") as Node
		if pl25r and "touch_depth_axis" in pl25r:
			pl25r.touch_depth_axis = 0.0
	if joy_crouch:
		Input.action_release("crouch")
		joy_crouch = false
	joy_index = -1
	# 底座回到原位，摇杆头复位
	joy_base.position = _joy_home
	joy_base.modulate.a = JOY_IDLE_ALPHA
	_reset_knob()


func _reset_knob() -> void:
	joy_knob.position = joy_base.size * 0.5 - joy_knob.size * 0.5


func _release_h_dir() -> void:
	if joy_h_dir == "left":
		Input.action_release("move_left")
	elif joy_h_dir == "right":
		Input.action_release("move_right")
	joy_h_dir = ""


func _is_game_over() -> bool:
	var hud := get_parent().get_node_or_null("HUD")
	if hud == null:
		return false
	var go := hud.get_node_or_null("GameOver")
	return go != null and go.visible


func _update_skill_button_cds() -> void:
	if _skill_buttons.is_empty():
		return
	var g := _find_game()
	var pl := g.get("player") as Node if g else null
	if pl == null or not ("skill_cd" in pl):
		return
	for item in _skill_buttons:
		var slot: int = int(item["slot"])
		var cd: float = float(pl.skill_cd[slot])
		var lbl: Label = item["label"]
		var node: Control = item["node"]
		if lbl and is_instance_valid(lbl):
			lbl.text = ("%d" % int(ceil(cd))) if cd > 0.05 else String(item["base_text"])
		if node and is_instance_valid(node):
			node.modulate = Color(0.55, 0.55, 0.62, 0.72) if cd > 0.05 else Color.WHITE
