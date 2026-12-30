class_name ResultPanel
extends CanvasLayer
# V3.4 结算页（过关 / 无尽结束 / 挑战成功失败 通用）
# 用法：
#   var rp := ResultPanel.new(); add_child(rp)
#   rp.open({"title": "第1关 通过！", "rows": [["用时", "2:31"], ...], "rank": "A",
#            "lines": ["急使 升到 6 级！"], "buttons": [["继续", "next"]]})
#   var choice: String = await rp.closed
# 打开时暂停游戏（菜单虚拟键会自动出现），选完自动关掉并恢复。

signal closed(choice: String)

const RANK_COLORS := {"S": Color(1.0, 0.3, 0.25), "A": Color(1.0, 0.6, 0.15), "B": Color(1.0, 0.85, 0.2), "C": Color(0.5, 0.9, 1.0), "D": Color(0.8, 0.8, 0.8)}

var _first_btn: Button = null
var _was_paused := false


func _init() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS


func open(info: Dictionary) -> void:
	PresentationPort.play_sound(String(info.get("sound", "level_clear")))
	_was_paused = get_tree().paused
	get_tree().paused = true
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.02, 0.06, 0.6)
	UiKit.frost(dim, Color(0.05, 0.03, 0.1, 0.55))
	root.add_child(dim)
	var panel := UiKit.add_panel(root, Rect2(-380, -270, 760, 520))
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	# 标题
	var title := Label.new()
	title.text = String(info.get("title", "结算"))
	UiKit.title_label(title, Color(1.0, 0.88, 0.25), 44)
	title.position = Vector2(30, 14)
	panel.add_child(title)
	# 左边：数据行
	var y := 90.0
	for r in info.get("rows", []):
		var k := Label.new()
		k.text = String(r[0])
		UiKit.title_label(k, Color(0.85, 0.85, 0.95), 26, 6)
		k.position = Vector2(40, y)
		panel.add_child(k)
		var v := Label.new()
		v.text = String(r[1])
		UiKit.title_label(v, Color.WHITE, 26, 6)
		v.position = Vector2(220, y)
		panel.add_child(v)
		_pop_in(k, (y - 90.0) / 40.0 * 0.12)
		_pop_in(v, (y - 90.0) / 40.0 * 0.12 + 0.05)
		y += 40.0
	# 右边：大评价字，盖章一样砸下来
	var rank := String(info.get("rank", ""))
	if rank != "":
		var cap := Label.new()
		cap.text = "总评"
		UiKit.title_label(cap, Color(0.9, 0.9, 1.0), 24, 6)
		cap.position = Vector2(560, 92)
		panel.add_child(cap)
		var rl := Label.new()
		rl.text = rank
		UiKit.title_label(rl, RANK_COLORS.get(rank, Color.WHITE), 150, 18)
		rl.position = Vector2(540, 110)
		rl.size = Vector2(170, 170)
		rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rl.pivot_offset = Vector2(85, 95)
		panel.add_child(rl)
		rl.scale = Vector2(3, 3)
		rl.modulate.a = 0.0
		var tw := rl.create_tween()
		tw.tween_interval(0.6)
		tw.tween_property(rl, "modulate:a", 1.0, 0.05)
		tw.parallel().tween_property(rl, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_callback(func() -> void:
			PresentationPort.play_sound("rank_s" if rank == "S" else "stamp")
			var fx := PresentationPort.fx(self)
			if fx and fx.has_method("shake"):
				fx.shake(6.0, 0.2))
	# 下面：升级 / 解锁 / 奖励说明
	var ly := maxf(y + 8.0, 300.0)
	for line in info.get("lines", []):
		var l := Label.new()
		l.text = String(line)
		UiKit.title_label(l, Color(0.6, 1.0, 0.6), 22, 5)
		l.position = Vector2(40, ly)
		panel.add_child(l)
		_pop_in(l, 0.8)
		ly += 30.0
	# 按钮
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 24)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.position = Vector2(30, 430)
	box.size = Vector2(700, 70)
	panel.add_child(box)
	var btns: Array = info.get("buttons", [["继续", "next"]])
	for b in btns:
		var btn := Button.new()
		btn.text = String(b[0])
		UiKit.arcade(btn, Color(1.0, 0.82, 0.18) if btn == null or box.get_child_count() == 0 else Color(0.25, 0.55, 1.0), 28, Vector2(220, 64))
		var choice := String(b[1])
		btn.pressed.connect(func() -> void: _close(choice))
		box.add_child(btn)
		if _first_btn == null:
			_first_btn = btn
			btn.set_meta("default_focus", true)
	if _first_btn:
		_first_btn.grab_focus.call_deferred()


func _pop_in(c: CanvasItem, delay: float) -> void:
	c.modulate.a = 0.0
	var tw := c.create_tween()
	tw.tween_interval(delay)
	tw.tween_property(c, "modulate:a", 1.0, 0.15)


func _close(choice: String) -> void:
	get_tree().paused = _was_paused
	closed.emit(choice)
	queue_free()


static func fmt_time(sec: float) -> String:
	var s := int(sec)
	return "%d:%02d" % [s / 60, s % 60]
