extends CanvasLayer
# 成就面板 UI：列出全部成就及解锁状态，可暂停游戏查看。

@onready var title_label: Label = $TitleLabel
@onready var progress_label: Label = $ProgressLabel
@onready var scroll: ScrollContainer = $ScrollContainer
@onready var list: VBoxContainer = $ScrollContainer/List
@onready var close_button: Button = $CloseButton


func _ready() -> void:
	# 面板在游戏暂停时仍需响应输入与刷新
	process_mode = Node.PROCESS_MODE_ALWAYS
	var bg := get_node_or_null("Background") as ColorRect
	if bg:
		UiKit.frost(bg)
		bg.mouse_filter = Control.MOUSE_FILTER_STOP
	var pc := get_node_or_null("Panel") as ColorRect
	if pc:
		pc.color = Color(0.1, 0.08, 0.16, 0.8)
	layer = 20   # V3.0 原来 11 比暂停菜单（12）低，从暂停菜单打开会被挡住
	visible = false
	UiKit.arcade(close_button, Color(0.25, 0.55, 1.0), 22, Vector2(160, 52))
	close_button.set_meta("default_focus", true)
	close_button.text = "关闭"
	close_button.pressed.connect(close)
	var vp := get_viewport()
	if vp and not vp.size_changed.is_connected(_apply_safe_area):
		vp.size_changed.connect(_apply_safe_area)
	_apply_safe_area()
	_refresh_list()


func apply_safe_area() -> void:
	_apply_safe_area()


func _center_anchor(ctrl: Control) -> void:
	if ctrl == null:
		return
	ctrl.anchor_left = 0.5
	ctrl.anchor_right = 0.5
	ctrl.anchor_top = 0.5
	ctrl.anchor_bottom = 0.5


func _apply_safe_area() -> void:
	var bg := get_node_or_null("Background") as ColorRect
	if bg:
		bg.anchor_left = 0.0
		bg.anchor_top = 0.0
		bg.anchor_right = 1.0
		bg.anchor_bottom = 1.0
		bg.offset_left = 0.0
		bg.offset_top = 0.0
		bg.offset_right = 0.0
		bg.offset_bottom = 0.0
	var vp := SafeAreaHelper.visible_size(get_viewport())
	var m := SafeAreaHelper.margins(get_viewport())
	var left_m := float(m["left"])
	var top_m := float(m["top"])
	var right_m := float(m["right"])
	var bottom_m := float(m["bottom"])
	var safe_w := maxf(320.0, vp.x - left_m - right_m - 32.0)
	var safe_h := maxf(280.0, vp.y - top_m - bottom_m - 32.0)
	var panel_w := minf(800.0, safe_w)
	var panel_h := minf(560.0, safe_h)
	var cx := (left_m - right_m) * 0.5
	var cy := (top_m - bottom_m) * 0.5
	var half_w := panel_w * 0.5
	var half_h := panel_h * 0.5
	var pc := get_node_or_null("Panel") as Control
	if pc:
		_center_anchor(pc)
		pc.offset_left = cx - half_w
		pc.offset_top = cy - half_h
		pc.offset_right = cx + half_w
		pc.offset_bottom = cy + half_h
	if title_label:
		_center_anchor(title_label)
		title_label.offset_left = cx - minf(150.0, half_w - 20.0)
		title_label.offset_top = cy - half_h + 15.0
		title_label.offset_right = cx + minf(150.0, half_w - 20.0)
		title_label.offset_bottom = cy - half_h + 55.0
	if progress_label:
		_center_anchor(progress_label)
		progress_label.offset_left = cx - minf(200.0, half_w - 20.0)
		progress_label.offset_top = cy - half_h + 60.0
		progress_label.offset_right = cx + minf(200.0, half_w - 20.0)
		progress_label.offset_bottom = cy - half_h + 85.0
	if scroll:
		_center_anchor(scroll)
		scroll.offset_left = cx - maxf(120.0, half_w - 40.0)
		scroll.offset_top = cy - half_h + 100.0
		scroll.offset_right = cx + maxf(120.0, half_w - 40.0)
		scroll.offset_bottom = cy + half_h - 50.0
	if close_button:
		_center_anchor(close_button)
		close_button.offset_left = cx + half_w - 170.0
		close_button.offset_top = cy - half_h + 12.0
		close_button.offset_right = cx + half_w - 10.0
		close_button.offset_bottom = cy - half_h + 64.0


var _was_paused := false

func open() -> void:
	_was_paused = get_tree().paused
	_apply_safe_area()
	visible = true
	_refresh_list()
	get_tree().paused = true
	close_button.grab_focus.call_deferred()


func close() -> void:
	visible = false
	# 从暂停菜单打开的，关掉后游戏仍保持暂停
	get_tree().paused = _was_paused
	var vp := get_viewport()
	if vp:
		vp.gui_release_focus()


func _refresh_list() -> void:
	for c in list.get_children():
		c.queue_free()
	var all: Dictionary = Achievements.get_all()
	var unlocked_count := 0
	for id in all.keys():
		var data: Dictionary = all[id]
		var is_unlocked := Achievements.is_unlocked(id)
		if is_unlocked:
			unlocked_count += 1
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var icon_l := Label.new()
		icon_l.text = "★" if is_unlocked else "☆"  # 像素字库没有 emoji，用星号
		icon_l.add_theme_font_size_override("font_size", 22)
		var name_l := Label.new()
		name_l.text = str(data.get("name", ""))
		name_l.add_theme_font_size_override("font_size", 18)
		var desc_l := Label.new()
		desc_l.text = "  —  " + str(data.get("desc", ""))
		desc_l.add_theme_font_size_override("font_size", 16)
		var mark_l := Label.new()
		if is_unlocked:
			mark_l.text = "  已解锁"
			name_l.add_theme_color_override("font_color", Color.WHITE)
			desc_l.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
			mark_l.add_theme_color_override("font_color", Color(0.3, 1.0, 0.4))
		else:
			mark_l.text = "  未解锁"
			name_l.add_theme_color_override("font_color", Color(0.45, 0.45, 0.45))
			desc_l.add_theme_color_override("font_color", Color(0.35, 0.35, 0.35))
		row.add_child(icon_l)
		row.add_child(name_l)
		row.add_child(desc_l)
		row.add_child(mark_l)
		list.add_child(row)
	progress_label.text = "已解锁 %d / %d" % [unlocked_count, all.size()]


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE or event.keycode == KEY_B:
			close()
	elif event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
