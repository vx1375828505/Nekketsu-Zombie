class_name PackMenu
extends CanvasLayer
# V3.6 剧情包选择菜单（路线图 5.7）：列出 res://dlc/*/pack.gd 扫描到的所有剧情包
# 选择后激活对应关卡表与剧情表 → 进入选人界面 → 开打。

signal picked(pack_id: String)
signal closed

var _desc: Label
var _selected_id: String = ""
var _start_btn: Button


func _init() -> void:
	layer = 70
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	PackLoader.ensure_loaded()
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.02, 0.06, 0.72)
	UiKit.frost(dim, Color(0.05, 0.03, 0.1, 0.6))
	root.add_child(dim)

	var panel := UiKit.add_panel(root, Rect2(-400, -345, 800, 480))
	panel.mouse_filter = Control.MOUSE_FILTER_PASS

	var title := Label.new()
	title.text = "DLC 剧情包"
	UiKit.title_label(title, Color(0.35, 0.95, 0.75), 38)
	title.position = Vector2(28, 12)
	panel.add_child(title)

	var back := Button.new()
	back.text = "返回"
	UiKit.arcade(back, Color(1.0, 0.82, 0.18), 24, Vector2(160, 50))
	back.position = Vector2(620, 14)
	back.pressed.connect(close)
	panel.add_child(back)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	box.position = Vector2(36, 84)
	panel.add_child(box)

	var packs := PackLoader.list_packs()
	var first: Button = null
	for info in packs:
		var pid := String(info.get("id", ""))
		var cleared := GameProfile.pack_cleared(pid)
		var b := Button.new()
		b.text = ("【通】" if cleared else "") + String(info.get("name", pid))
		UiKit.arcade(b, Color(0.25, 0.65, 0.45) if cleared else Color(0.2, 0.58, 0.88), 24, Vector2(330, 62))
		b.focus_entered.connect(func() -> void: _describe(pid))
		b.pressed.connect(func() -> void:
			_selected_id = pid
			_launch_selected())
		box.add_child(b)
		if first == null:
			first = b

	_desc = Label.new()
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiKit.title_label(_desc, Color.WHITE, 23, 5)
	_desc.position = Vector2(392, 86)
	_desc.size = Vector2(380, 290)
	panel.add_child(_desc)

	_start_btn = Button.new()
	_start_btn.text = "开始剧情包"
	UiKit.arcade(_start_btn, Color(1.0, 0.82, 0.18), 26, Vector2(240, 58))
	_start_btn.position = Vector2(460, 398)
	_start_btn.pressed.connect(_launch_selected)
	panel.add_child(_start_btn)

	if first != null:
		first.set_meta("default_focus", true)
		first.grab_focus.call_deferred()
		_describe(String((packs[0] as Dictionary).get("id", "")))
	else:
		_desc.text = "暂未检测到剧情包。\n将剧情包放入 dlc/<包名>/pack.gd 即可自动加载。"
		_start_btn.disabled = true
		back.grab_focus.call_deferred()


func _describe(pid: String) -> void:
	_selected_id = pid
	var info := PackLoader.get_pack_info(pid)
	var lines: Array[String] = []
	lines.append(String(info.get("desc", "")))
	var lvls: Array = info.get("level_names", [])
	if not lvls.is_empty():
		lines.append("\n包含关卡（共 %d 关）：" % lvls.size())
		for i in lvls.size():
			lines.append("  %d. %s" % [i + 1, String(lvls[i])])
	var feat := String(info.get("features", ""))
	if feat != "":
		lines.append("\n特色：" + feat)
	if GameProfile.pack_cleared(pid):
		lines.append("\n状态：已通关")
	_desc.text = "\n".join(lines)


func _launch_selected() -> void:
	if _selected_id == "":
		return
	picked.emit(_selected_id)
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	closed.emit()
	queue_free()
