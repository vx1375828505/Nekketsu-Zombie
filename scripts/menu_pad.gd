extends CanvasLayer
# V3.0 菜单虚拟键（全局 Autoload）
# 作者反馈：手机上打开游戏看不到虚拟按键，不知道怎么选菜单。
# 做法：标题、选人、暂停、商店、成就、对话、结算等「菜单状态」下，屏幕左下角固定显示
# 方向键（上下左右），右下角显示「确认」「返回」两个大键。
# - 方向键 = 在按钮之间移动高亮（发 ui_up/ui_down/ui_left/ui_right）
# - 确认 = 按下高亮的按钮（ui_accept）；返回 = 关闭当前菜单 / 跳过对话（ui_cancel）
# - 菜单里的按钮本身也能直接用手指点
# 战斗中自动隐藏，换成原来的摇杆和出拳键（TouchControls）。

const REPEAT_DELAY := 0.38
const REPEAT_RATE := 0.11

const COL_FILL := Color(0.08, 0.08, 0.12, 0.62)
const COL_FILL_DOWN := Color(1.0, 0.85, 0.25, 0.95)
const COL_EDGE := Color(1, 1, 1, 0.9)
const COL_INK := Color(0, 0, 0, 1)

var _root: Control
var _keys: Array = []          # [{ctrl, action, kind}]
var _held_action := ""
var _held_time := 0.0
var _repeat_acc := 0.0
var _active := false


func _ready() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_build()
	var vp := get_viewport()
	if vp and not vp.size_changed.is_connected(_apply_safe_area):
		vp.size_changed.connect(_apply_safe_area)
	_apply_safe_area()
	_set_active(false)
	_setup_focus_style()
	# V3.5 菜单里换高亮的按钮时「嘀」一声
	get_viewport().gui_focus_changed.connect(func(_c: Control) -> void:
		if _active:
			PresentationPort.play_sound("ui_move", -8.0, 0.0))


# 所有菜单按钮统一的「被选中」样式：亮黄粗框 + 外发光，一眼能看出当前选的是哪个
func _setup_focus_style() -> void:
	var th := ThemeDB.get_default_theme()
	if th == null:
		return
	var sb := StyleBoxFlat.new()
	sb.draw_center = false
	sb.border_color = Color(1.0, 0.86, 0.2)
	sb.set_border_width_all(5)
	sb.set_corner_radius_all(6)
	sb.shadow_color = Color(1.0, 0.8, 0.1, 0.55)
	sb.shadow_size = 10
	sb.expand_margin_left = 4
	sb.expand_margin_right = 4
	sb.expand_margin_top = 4
	sb.expand_margin_bottom = 4
	th.set_stylebox("focus", "Button", sb)


func _build() -> void:
	# 左下：十字方向键
	var c := Vector2(150, -170)   # 相对左下角
	var s := 84.0
	_add_key("ui_up", "up", Vector2(0, 1), Rect2(c.x - s / 2, c.y - s * 1.5, s, s))
	_add_key("ui_down", "down", Vector2(0, 1), Rect2(c.x - s / 2, c.y + s * 0.5, s, s))
	_add_key("ui_left", "left", Vector2(0, 1), Rect2(c.x - s * 1.5, c.y - s / 2, s, s))
	_add_key("ui_right", "right", Vector2(0, 1), Rect2(c.x + s * 0.5, c.y - s / 2, s, s))
	# 右下：确认（大）+ 返回
	_add_key("ui_accept", "确认", Vector2(1, 1), Rect2(-190, -210, 150, 150))
	_add_key("ui_cancel", "返回", Vector2(1, 1), Rect2(-330, -130, 110, 110))


func _add_key(action: String, kind: String, anchor: Vector2, rect: Rect2) -> void:
	var k := PadKey.new()
	k.kind = kind
	k.anchor_left = anchor.x
	k.anchor_right = anchor.x
	k.anchor_top = anchor.y
	k.anchor_bottom = anchor.y
	k.offset_left = rect.position.x
	k.offset_top = rect.position.y
	k.offset_right = rect.end.x
	k.offset_bottom = rect.end.y
	k.focus_mode = Control.FOCUS_NONE
	k.mouse_filter = Control.MOUSE_FILTER_STOP
	k.gui_input.connect(_on_key_input.bind(k, action))
	_root.add_child(k)
	_keys.append({"ctrl": k, "action": action, "anchor": anchor, "base_rect": rect})


func apply_safe_area() -> void:
	_apply_safe_area()


func _apply_safe_area() -> void:
	var m := SafeAreaHelper.margins(get_viewport())
	var left_m := float(m["left"])
	var top_m := float(m["top"])
	var right_m := float(m["right"])
	var bottom_m := float(m["bottom"])
	for entry in _keys:
		var ctrl: Control = entry["ctrl"]
		var anchor: Vector2 = entry["anchor"]
		var base_rect: Rect2 = entry["base_rect"]
		var dx := left_m if anchor.x < 0.5 else -right_m
		var dy := top_m if anchor.y < 0.5 else -bottom_m
		SafeAreaHelper.apply_shifted_rect(ctrl, anchor, base_rect, dx, dy)


func _on_key_input(event: InputEvent, k: PadKey, action: String) -> void:
	var pressed := false
	var released := false
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		pressed = event.pressed
		released = not event.pressed
	elif event is InputEventScreenTouch:
		pressed = event.pressed
		released = not event.pressed
	else:
		return
	k.get_viewport().set_input_as_handled()
	if pressed and not k.down:
		k.down = true
		k.queue_redraw()
		_press(action)
		_held_action = action
		_held_time = 0.0
		_repeat_acc = 0.0
	elif released and k.down:
		k.down = false
		k.queue_redraw()
		_release(action)
		if _held_action == action:
			_held_action = ""


func _press(action: String) -> void:
	if action == "ui_accept":
		PresentationPort.play_sound("ui_ok", -4.0, 0.0)
	elif action == "ui_cancel":
		PresentationPort.play_sound("ui_back", -4.0, 0.0)
	# 方向键第一次按下时，如果还没有任何按钮被高亮，先高亮默认按钮
	if action.begins_with("ui_") and action != "ui_cancel" and get_viewport().gui_get_focus_owner() == null:
		if focus_default() and action != "ui_accept":
			return
	_send(action, true)


func _release(action: String) -> void:
	_send(action, false)


func _send(action: String, pressed: bool) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = pressed
	ev.strength = 1.0 if pressed else 0.0
	Input.parse_input_event(ev)


func _process(delta: float) -> void:
	var want := is_menu_state()
	if want != _active:
		_set_active(want)
	if not _active:
		return
	# 当前没有高亮按钮时，自动高亮最上层菜单的第一个按钮（让玩家一眼看到「现在选的是哪个」）
	if get_viewport().gui_get_focus_owner() == null:
		focus_default()
	# 长按方向键连续移动
	if _held_action in ["ui_up", "ui_down", "ui_left", "ui_right"]:
		_held_time += delta
		if _held_time > REPEAT_DELAY:
			_repeat_acc += delta
			while _repeat_acc >= REPEAT_RATE:
				_repeat_acc -= REPEAT_RATE
				_send(_held_action, true)
				_send(_held_action, false)


func _set_active(on: bool) -> void:
	_active = on
	visible = on
	if not on:
		for k in _keys:
			var key: PadKey = k["ctrl"]
			if key.down:
				key.down = false
				_release(k["action"])
		_held_action = ""
	# 菜单状态下把战斗用的摇杆和出拳键藏起来，避免两套按键叠在一起
	var cs := get_tree().current_scene
	if cs:
		var tc := cs.get_node_or_null("TouchControls") as CanvasLayer
		if tc:
			tc.visible = not on


# 是否处于「菜单状态」（需要显示方向键 + 确认键）
func is_menu_state() -> bool:
	var cs := get_tree().current_scene
	if cs == null:
		return false
	# 战斗场景：暂停 / 商店 / 成就 / 对话（都会暂停游戏）或者结算时
	# 对话中不显示（虚拟键会挡住对话文字；点屏幕任意处翻页，右上角有「跳过」）
	if not get_tree().get_nodes_in_group("dialog_box").is_empty():
		return false
	if cs.has_method("toggle_pause"):
		if get_tree().paused:
			return true
		if "game_over" in cs and cs.game_over:
			return true
		return false
	# 其他场景（标题、选人）都是菜单
	return true


# 在最上层可见的界面里找第一个可以高亮的按钮
func focus_default() -> bool:
	var best: Control = null
	var best_layer := -99999
	for btn in get_tree().root.find_children("*", "BaseButton", true, false):
		var b := btn as BaseButton
		if b == null or b is PadKey or b.focus_mode == Control.FOCUS_NONE:
			continue
		if not b.is_visible_in_tree() or b.disabled:
			continue
		if b.has_meta("no_auto_focus"):
			continue
		var lay := _layer_of(b)
		var prio := 1 if b.has_meta("default_focus") else 0
		var score := lay * 10 + prio
		if best == null or score > best_layer:
			best = b
			best_layer = score
	if best:
		best.grab_focus()
		return true
	return false


func _layer_of(n: Node) -> int:
	var p := n.get_parent()
	while p:
		if p is CanvasLayer:
			return (p as CanvasLayer).layer
		p = p.get_parent()
	return 0


# ---------------------------------------------------------------
# 单个虚拟键：自己画（圆角方块 / 圆形 + 箭头或文字），按下变亮黄色
class PadKey extends Button:
	const COL_FILL := Color(0.08, 0.08, 0.12, 0.62)
	const COL_FILL_DOWN := Color(1.0, 0.85, 0.25, 0.95)
	const COL_EDGE := Color(1, 1, 1, 0.9)
	const COL_INK := Color(0, 0, 0, 1)
	var kind := ""
	var down := false

	func _init() -> void:
		flat = true
		text = ""

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var fill := COL_FILL_DOWN if down else COL_FILL
		var is_round := kind == "确认" or kind == "返回"
		if is_round:
			var c := size / 2.0
			var rad := minf(size.x, size.y) / 2.0
			draw_circle(c + Vector2(0, 5), rad, Color(0, 0, 0, 0.45))
			draw_circle(c, rad, COL_INK)
			draw_circle(c, rad - 5, COL_EDGE)
			draw_circle(c, rad - 9, Color(0.95, 0.25, 0.3, 0.92) if kind == "确认" else Color(0.25, 0.45, 0.95, 0.85))
			if down:
				draw_circle(c, rad - 9, COL_FILL_DOWN)
			var f := get_theme_default_font()
			var fs := 34 if kind == "确认" else 28
			var ts := f.get_string_size(kind, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
			var pos := c + Vector2(-ts.x / 2.0, ts.y / 4.0 + 4)
			draw_string_outline(f, pos, kind, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 8, COL_INK)
			draw_string(f, pos, kind, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
		else:
			var sb := StyleBoxFlat.new()
			sb.bg_color = fill
			sb.border_color = COL_EDGE
			sb.set_border_width_all(4)
			sb.set_corner_radius_all(14)
			sb.shadow_color = Color(0, 0, 0, 0.4)
			sb.shadow_size = 4
			draw_style_box(sb, r)
			var c := size / 2.0
			var a := size.x * 0.24
			var pts := PackedVector2Array()
			match kind:
				"up":
					pts = [c + Vector2(0, -a), c + Vector2(a, a * 0.6), c + Vector2(-a, a * 0.6)]
				"down":
					pts = [c + Vector2(0, a), c + Vector2(-a, -a * 0.6), c + Vector2(a, -a * 0.6)]
				"left":
					pts = [c + Vector2(-a, 0), c + Vector2(a * 0.6, -a), c + Vector2(a * 0.6, a)]
				"right":
					pts = [c + Vector2(a, 0), c + Vector2(-a * 0.6, a), c + Vector2(-a * 0.6, -a)]
			draw_colored_polygon(pts, COL_INK if down else Color.WHITE)
