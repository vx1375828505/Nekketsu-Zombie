class_name ChallengeMenu
extends CanvasLayer
# V3.4 挑战关选择：列出 ModeDefs.CHALLENGES，选一个 → 去选人 → 开打
# 通过过的挑战名字前打勾。返回键 / 「返回」关闭。

signal picked(id: String)
signal closed

var _desc: Label


func _init() -> void:
	layer = 70
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.02, 0.06, 0.7)
	UiKit.frost(dim, Color(0.05, 0.03, 0.1, 0.6))
	root.add_child(dim)
	var panel := UiKit.add_panel(root, Rect2(-390, -345, 780, 470))  # 下面左右两角留给菜单虚拟键
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	var title := Label.new()
	title.text = "挑战关"
	UiKit.title_label(title, Color(1.0, 0.88, 0.25), 40)
	title.position = Vector2(28, 12)
	panel.add_child(title)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	box.position = Vector2(40, 80)
	panel.add_child(box)
	var first: Button = null
	for id in ModeDefs.challenge_ids():
		var cd := ModeDefs.get_challenge(id)
		var b := Button.new()
		b.text = String(cd.get("name", id))
		if GameProfile.challenge_cleared(id):
			b.text = "【过】" + String(cd.get("name", id))
		UiKit.arcade(b, Color(0.9, 0.35, 0.25) if not GameProfile.challenge_cleared(id) else Color(0.3, 0.6, 0.35), 24, Vector2(320, 58))
		var cid := String(id)
		b.pressed.connect(func() -> void:
			picked.emit(cid)
			queue_free())
		b.focus_entered.connect(func() -> void: _describe(cid))
		box.add_child(b)
		if first == null:
			first = b
	_desc = Label.new()
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiKit.title_label(_desc, Color.WHITE, 26, 6)
	_desc.position = Vector2(390, 90)
	_desc.size = Vector2(360, 300)
	panel.add_child(_desc)
	var back := Button.new()
	back.text = "返回"
	UiKit.arcade(back, Color(1.0, 0.82, 0.18), 24, Vector2(160, 50))
	back.position = Vector2(600, 14)
	back.pressed.connect(close)
	panel.add_child(back)
	if first:
		first.set_meta("default_focus", true)
		first.grab_focus.call_deferred()
		_describe(ModeDefs.challenge_ids()[0])


func _describe(id: String) -> void:
	var cd := ModeDefs.get_challenge(id)
	var t := String(cd.get("desc", ""))
	t += "\n\n奖励：%d 金币" % int(cd.get("reward", 0))
	if GameProfile.challenge_cleared(id):
		t += "（已通过，再过一次给 1/5）"
	_desc.text = t


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	closed.emit()
	queue_free()
