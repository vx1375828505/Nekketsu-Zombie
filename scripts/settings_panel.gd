class_name SettingsPanel
extends CanvasLayer
# V3.5 设置：音乐音量、音效音量、震动、按键大小、画质（低配手机关掉雾和调色）
# 标题页「设置」和暂停菜单「设置」都打开这个。改完立刻生效并存档（GameProfile.settings）。

signal closed

const VOL_STEPS := [0.0, 0.2, 0.4, 0.6, 0.8, 1.0]
const BTN_SCALES := [[0.85, "小"], [1.0, "中"], [1.2, "大"]]

var _rows: Array = []
var _first: Button
var _was_paused := false


func _init() -> void:
	layer = 75
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	_was_paused = get_tree().paused
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.02, 0.06, 0.7)
	UiKit.frost(dim, Color(0.05, 0.03, 0.1, 0.6))
	root.add_child(dim)
	var panel := UiKit.add_panel(root, Rect2(-360, -345, 720, 470))
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	var title := Label.new()
	title.text = "设置"
	UiKit.title_label(title, Color(1.0, 0.88, 0.25), 40)
	title.position = Vector2(28, 12)
	panel.add_child(title)
	var back := Button.new()
	back.text = "返回"
	UiKit.arcade(back, Color(1.0, 0.82, 0.18), 24, Vector2(150, 50))
	back.position = Vector2(540, 14)
	back.pressed.connect(close)
	panel.add_child(back)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	box.position = Vector2(40, 84)
	panel.add_child(box)
	_first = _add_row(box, "音乐", func() -> String: return _vol_text("music"), func() -> void: _cycle_vol("music"))
	_add_row(box, "音效", func() -> String: return _vol_text("sfx"), func() -> void: _cycle_vol("sfx"))
	_add_row(box, "震动", func() -> String: return "开" if bool(GameProfile.setting("vibrate", true)) else "关",
		func() -> void: GameProfile.set_setting("vibrate", not bool(GameProfile.setting("vibrate", true))))
	_add_row(box, "按键大小", func() -> String: return _scale_text(), _cycle_scale)
	_add_row(box, "画质", func() -> String: return "高（有雾和调色）" if String(GameProfile.setting("quality", "high")) == "high" else "低（省电，手机卡就选这个）",
		func() -> void:
			GameProfile.set_setting("quality", "low" if String(GameProfile.setting("quality", "high")) == "high" else "high")
			_apply_quality())
	_first.set_meta("default_focus", true)
	_first.grab_focus.call_deferred()


func _add_row(box: VBoxContainer, label: String, value_fn: Callable, on_press: Callable) -> Button:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	box.add_child(row)
	var l := Label.new()
	l.text = label
	l.custom_minimum_size = Vector2(150, 56)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UiKit.title_label(l, Color.WHITE, 26, 6)
	row.add_child(l)
	var b := Button.new()
	UiKit.arcade(b, Color(0.25, 0.55, 1.0), 22, Vector2(460, 56))
	b.text = value_fn.call()
	b.pressed.connect(func() -> void:
		on_press.call()
		b.text = value_fn.call()
		var snd := get_node_or_null("/root/Sound")
		if snd and snd.has_method("apply_settings"):
			snd.apply_settings()
		SoundKit.play("ui_ok", -4.0, 0.0))
	row.add_child(b)
	_rows.append(b)
	return b


func _vol_text(key: String) -> String:
	var v := float(GameProfile.setting(key, 1.0))
	var bars := int(round(v * 5.0))
	return "■".repeat(bars) + "□".repeat(5 - bars) + "  %d%%" % int(round(v * 100.0))


func _cycle_vol(key: String) -> void:
	var v := float(GameProfile.setting(key, 1.0))
	var i := 0
	for k in VOL_STEPS.size():
		if absf(VOL_STEPS[k] - v) < 0.05:
			i = k
	GameProfile.set_setting(key, VOL_STEPS[(i + 1) % VOL_STEPS.size()])


func _scale_text() -> String:
	var s := float(GameProfile.setting("btn_scale", 1.0))
	for e in BTN_SCALES:
		if absf(float(e[0]) - s) < 0.01:
			return String(e[1])
	return "中"


func _cycle_scale() -> void:
	var s := float(GameProfile.setting("btn_scale", 1.0))
	var i := 1
	for k in BTN_SCALES.size():
		if absf(float(BTN_SCALES[k][0]) - s) < 0.01:
			i = k
	GameProfile.set_setting("btn_scale", float(BTN_SCALES[(i + 1) % BTN_SCALES.size()][0]))
	var cs := get_tree().current_scene
	var tc := cs.get_node_or_null("TouchControls") if cs else null
	if tc and tc.has_method("apply_button_scale"):
		tc.apply_button_scale()


func _apply_quality() -> void:
	var cs := get_tree().current_scene
	if cs and "weather" in cs and cs.weather and cs.weather.has_method("apply_quality"):
		cs.weather.apply_quality()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	get_tree().paused = _was_paused
	closed.emit()
	queue_free()
