class_name SettingsPanel
extends CanvasLayer
# V4.3 完整手游级设置模块（5 大分类页签：声音 / 游戏 / 操作 / 画面 / 存档）
# 标题页「设置」和局内暂停菜单「设置」都打开这个，所有改动实时生效并自动持久化到 GameProfile。

signal closed

const TABS := [
	{"id": "audio", "label": "声音", "col": Color(0.22, 0.62, 0.96)},
	{"id": "gameplay", "label": "游戏", "col": Color(0.92, 0.42, 0.22)},
	{"id": "controls", "label": "操作", "col": Color(0.28, 0.76, 0.44)},
	{"id": "graphics", "label": "画面", "col": Color(0.68, 0.36, 0.92)},
	{"id": "data", "label": "存档", "col": Color(0.82, 0.62, 0.18)},
]

const BTN_SCALES := [[0.85, "小 (85%)"], [1.0, "中 (100%)"], [1.15, "大 (115%)"], [1.3, "特大 (130%)"]]
const BTN_OPACITIES := [[0.5, "50%"], [0.7, "70%"], [0.9, "90%"], [1.0, "100%"]]
const QUALITY_MODES := [
	["high", "极高（HD-2D 动态光影 + 辉光 + 全天气）"],
	["medium", "均衡（HD-2D 精简光照）"],
	["low", "省电（关光影关雾保 60 FPS）"],
]

var _was_paused := false
var _cur_tab := "audio"
var _tab_btns: Dictionary = {}
var _content_box: VBoxContainer = null
var _status_lbl: Label = null
var _wipe_armed := false


func _init() -> void:
	layer = 75
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	_was_paused = get_tree().paused
	get_tree().paused = true

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.02, 0.06, 0.78)
	UiKit.frost(dim, Color(0.05, 0.03, 0.1, 0.65))
	root.add_child(dim)

	var panel := UiKit.add_panel(root, Rect2(-420, -285, 840, 570))
	panel.mouse_filter = Control.MOUSE_FILTER_PASS

	var title := Label.new()
	title.text = "游戏设置"
	UiKit.title_label(title, Color(1.0, 0.88, 0.25), 36)
	title.position = Vector2(26, 12)
	panel.add_child(title)

	_status_lbl = Label.new()
	_status_lbl.text = "改动实时生效 · 自动保存"
	UiKit.title_label(_status_lbl, Color(0.75, 0.88, 1.0), 16, 4)
	_status_lbl.position = Vector2(200, 24)
	panel.add_child(_status_lbl)

	var back := Button.new()
	back.text = "关闭"
	UiKit.arcade(back, Color(1.0, 0.82, 0.18), 22, Vector2(132, 46))
	back.position = Vector2(686, 14)
	back.pressed.connect(close)
	panel.add_child(back)

	var tab_bar := HBoxContainer.new()
	tab_bar.position = Vector2(24, 70)
	tab_bar.add_theme_constant_override("separation", 10)
	panel.add_child(tab_bar)
	for td in TABS:
		var tid := String(td["id"])
		var tb := Button.new()
		tb.text = String(td["label"])
		UiKit.arcade(tb, td["col"], 20, Vector2(150, 44))
		tb.pressed.connect(func() -> void:
			PresentationPort.play_sound("ui_move", -4.0, 0.0)
			switch_tab(tid))
		tab_bar.add_child(tb)
		_tab_btns[tid] = tb

	var scroll := ScrollContainer.new()
	scroll.position = Vector2(24, 128)
	scroll.size = Vector2(792, 418)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)

	_content_box = VBoxContainer.new()
	_content_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_box.add_theme_constant_override("separation", 12)
	scroll.add_child(_content_box)

	switch_tab("audio")
	var first_tab: Button = _tab_btns["audio"]
	first_tab.set_meta("default_focus", true)
	first_tab.grab_focus.call_deferred()


func switch_tab(tab_id: String) -> void:
	_cur_tab = tab_id
	_wipe_armed = false
	for tid in _tab_btns:
		var b: Button = _tab_btns[tid]
		b.modulate = Color(1.15, 1.15, 1.15, 1.0) if tid == tab_id else Color(0.72, 0.72, 0.78, 0.92)
	for c in _content_box.get_children():
		c.queue_free()
	match tab_id:
		"audio":
			_build_audio_tab()
		"gameplay":
			_build_gameplay_tab()
		"controls":
			_build_controls_tab()
		"graphics":
			_build_graphics_tab()
		"data":
			_build_data_tab()


func _build_audio_tab() -> void:
	_add_toggle("背景音乐开关", "music_enabled", true, "开启 / 静音游戏背景音乐", func() -> void: _sync_audio())
	_add_slider("背景音乐音量", "music", 0.75, func(_v: float) -> void: _sync_audio())
	_add_toggle("战斗音效开关", "sfx_enabled", true, "拳脚打击、枪械、爆炸与界面提示音", func() -> void: _sync_audio())
	_add_slider("战斗音效音量", "sfx", 1.0, func(_v: float) -> void:
		_sync_audio()
		PresentationPort.play_sound("ui_ok", -4.0, 0.0))
	_add_toggle("天气环境音", "ambient_enabled", true, "雨声、狂风与场景环境氛围声", func() -> void: _sync_audio())
	_add_slider("环境声音量", "ambient", 0.6, func(_v: float) -> void: _sync_audio())

	var row := _make_row("当前背景音乐")
	var prev_b := Button.new()
	prev_b.text = "◀ 上一首"
	UiKit.arcade(prev_b, Color(0.28, 0.54, 0.92), 18, Vector2(118, 46))
	var track_lbl := Label.new()
	track_lbl.text = SoundKit.current_track_title()
	track_lbl.custom_minimum_size = Vector2(300, 46)
	track_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	track_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UiKit.title_label(track_lbl, Color(1.0, 0.92, 0.42), 18, 4)
	var next_b := Button.new()
	next_b.text = "下一首 ▶"
	UiKit.arcade(next_b, Color(0.28, 0.54, 0.92), 18, Vector2(118, 46))
	prev_b.pressed.connect(func() -> void:
		SoundKit.prev_track()
		track_lbl.text = SoundKit.current_track_title()
		PresentationPort.play_sound("ui_ok", -6.0, 0.0))
	next_b.pressed.connect(func() -> void:
		SoundKit.next_track()
		track_lbl.text = SoundKit.current_track_title()
		PresentationPort.play_sound("ui_ok", -6.0, 0.0))
	row.add_child(prev_b)
	row.add_child(track_lbl)
	row.add_child(next_b)

	_add_cycle("音乐循环模式",
		func() -> String: return String(SoundKit.LOOP_MODE_LABELS.get(SoundKit.get_loop_mode(), "列表循环")),
		func() -> void:
			var cur := SoundKit.get_loop_mode()
			var idx := SoundKit.LOOP_MODES.find(cur)
			var nxt := String(SoundKit.LOOP_MODES[(idx + 1) % SoundKit.LOOP_MODES.size()])
			SoundKit.set_loop_mode(nxt)
			_flash_status("循环模式已切换：" + String(SoundKit.LOOP_MODE_LABELS[nxt])))


func _build_gameplay_tab() -> void:
	_add_cycle("游戏难度",
		func() -> String:
			var d: Dictionary = ProfilePort.difficulties()[ProfilePort.difficulty()]
			return "%s — %s" % [String(d["name"]), String(d["desc"])],
		func() -> void:
			var nd := ProfilePort.cycle_difficulty()
			var d: Dictionary = ProfilePort.difficulties()[nd]
			_flash_status("难度已切换为「%s」（下波/新关卡生效）" % String(d["name"])))
	_add_toggle("打击顿帧", "hitstop", true, "重击与破招时短暂定帧，增强街机格斗打击感")
	_add_toggle("破招黑白闪帧", "impact_frames", true, "暴击/破招/觉醒终结瞬间的漫画高对比闪帧")
	_add_toggle("伤害飘字", "damage_numbers", true, "命中时弹出伤害与暴击数字")
	_add_toggle("屏幕震动", "screen_shake", true, "爆炸、重击、崩山震与 Boss 砸地镜头震动")


func _build_controls_tab() -> void:
	_add_cycle("触控按键大小",
		func() -> String:
			var s := float(ProfilePort.setting("btn_scale", 1.0))
			for e in BTN_SCALES:
				if absf(float(e[0]) - s) < 0.02:
					return String(e[1])
			return "中 (100%)",
		func() -> void:
			var s := float(ProfilePort.setting("btn_scale", 1.0))
			var i := 1
			for k in BTN_SCALES.size():
				if absf(float(BTN_SCALES[k][0]) - s) < 0.02:
					i = k
			ProfilePort.set_setting("btn_scale", float(BTN_SCALES[(i + 1) % BTN_SCALES.size()][0]))
			_sync_controls())
	_add_cycle("按键透明度",
		func() -> String:
			var a := float(ProfilePort.setting("btn_opacity", 0.9))
			for e in BTN_OPACITIES:
				if absf(float(e[0]) - a) < 0.03:
					return String(e[1])
			return "90%",
		func() -> void:
			var a := float(ProfilePort.setting("btn_opacity", 0.9))
			var i := 2
			for k in BTN_OPACITIES.size():
				if absf(float(BTN_OPACITIES[k][0]) - a) < 0.03:
					i = k
			ProfilePort.set_setting("btn_opacity", float(BTN_OPACITIES[(i + 1) % BTN_OPACITIES.size()][0]))
			_sync_controls())
	_add_toggle("固定摇杆位置", "joy_fixed", false, "关 = 左半屏随手浮动摇杆；开 = 固定在左下角", func() -> void: _sync_controls())
	_add_toggle("手机震动反馈", "vibrate", true, "暴击、觉醒与受击时触发手机触觉震动")


func _build_graphics_tab() -> void:
	_add_cycle("画质预设",
		func() -> String:
			var q := String(ProfilePort.setting("quality", "high"))
			for e in QUALITY_MODES:
				if String(e[0]) == q:
					return String(e[1])
			return String(QUALITY_MODES[0][1]),
		func() -> void:
			var q := String(ProfilePort.setting("quality", "high"))
			var i := 0
			for k in QUALITY_MODES.size():
				if String(QUALITY_MODES[k][0]) == q:
					i = k
			var nq := String(QUALITY_MODES[(i + 1) % QUALITY_MODES.size()][0])
			ProfilePort.set_setting("quality", nq)
			if nq == "low":
				ProfilePort.set_setting("hd2d_lighting", false)
				ProfilePort.set_setting("bloom", false)
			elif nq == "high":
				ProfilePort.set_setting("hd2d_lighting", true)
				ProfilePort.set_setting("bloom", true)
			else:
				ProfilePort.set_setting("hd2d_lighting", true)
				ProfilePort.set_setting("bloom", false)
			_sync_graphics()
			switch_tab("graphics"))
	_add_toggle("HD-2D 光影与前景视差", "hd2d_lighting", true, "开启霓虹/灯笼动态氛围光晕与 2.5D 前景高速视差剪影", func() -> void: _sync_graphics())
	_add_toggle("霓虹与特效辉光", "bloom", true, "HD-2D 霓虹灯牌、路灯与技能打击感加强辉光", func() -> void: _sync_graphics())
	_add_cycle("帧率上限",
		func() -> String: return "%d FPS" % int(ProfilePort.setting("fps_limit", 60)),
		func() -> void:
			var cur := int(ProfilePort.setting("fps_limit", 60))
			var nxt := 30 if cur >= 60 else 60
			ProfilePort.set_setting("fps_limit", nxt)
			Engine.max_fps = nxt
			_flash_status("帧率上限已设为 %d FPS" % nxt))
	_add_toggle("显示实时 FPS", "show_fps", false, "在战斗画面右上角显示当前帧率", func() -> void: _sync_hud())


func _build_data_tab() -> void:
	var st: Dictionary = ProfilePort.data().get("stats", {})
	var mins := int(float(st.get("play_time", 0.0)) / 60.0)
	var summary := Label.new()
	summary.text = "当前存档战绩：累计击杀 %d  ·  最高连击 %d  ·  通关 %d 次  ·  游玩 %d 分钟" % [
		int(st.get("kills", 0)), int(st.get("best_combo", 0)), int(st.get("clears", 0)), mins
	]
	UiKit.title_label(summary, Color(1.0, 0.94, 0.58), 19, 4)
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_content_box.add_child(summary)

	_add_action("恢复默认设置", "仅重置声音/画质/操作设置，保留关卡与角色存档", Color(0.25, 0.58, 0.92), func() -> void:
		ProfilePort.reset_settings()
		_sync_audio()
		_sync_controls()
		_sync_graphics()
		_sync_hud()
		Engine.max_fps = int(ProfilePort.setting("fps_limit", 60))
		_flash_status("已恢复全部默认设置"))

	_add_action("重置新手教学", "下次进入第 1 关时重新触发操作引导", Color(0.32, 0.72, 0.48), func() -> void:
		ProfilePort.reset_tutorial()
		_flash_status("新手教学状态已重置"))

	var wipe_row := _make_row("清除全部存档")
	var wipe_btn := Button.new()
	wipe_btn.text = "清除全部进度（点击二次确认）"
	UiKit.arcade(wipe_btn, Color(0.86, 0.22, 0.22), 19, Vector2(548, 48))
	wipe_btn.pressed.connect(func() -> void:
		if not _wipe_armed:
			_wipe_armed = true
			wipe_btn.text = "⚠️ 再次点击确认清空所有金币/角色/关卡记录！"
			PresentationPort.play_sound("ui_back", -2.0, 0.0)
			return
		_wipe_armed = false
		ProfilePort.reset_all()
		_sync_audio()
		_sync_controls()
		_sync_graphics()
		_sync_hud()
		_flash_status("全部存档已清空")
		switch_tab("data"))
	wipe_row.add_child(wipe_btn)


func _make_row(label_text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	_content_box.add_child(row)
	var l := Label.new()
	l.text = label_text
	l.custom_minimum_size = Vector2(210, 48)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UiKit.title_label(l, Color.WHITE, 21, 5)
	row.add_child(l)
	return row


func _add_slider(label_text: String, key: String, def_v: float, on_change: Callable) -> void:
	var row := _make_row(label_text)
	var sl := HSlider.new()
	sl.min_value = 0.0
	sl.max_value = 1.0
	sl.step = 0.05
	sl.value = float(ProfilePort.setting(key, def_v))
	sl.custom_minimum_size = Vector2(440, 44)
	var val_lbl := Label.new()
	val_lbl.text = "%d%%" % int(round(sl.value * 100.0))
	val_lbl.custom_minimum_size = Vector2(88, 44)
	val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UiKit.title_label(val_lbl, Color(1.0, 0.9, 0.35), 20, 4)
	sl.value_changed.connect(func(v: float) -> void:
		ProfilePort.set_setting(key, v)
		val_lbl.text = "%d%%" % int(round(v * 100.0))
		on_change.call(v))
	row.add_child(sl)
	row.add_child(val_lbl)


func _add_toggle(label_text: String, key: String, def_v: bool, hint: String = "", on_change: Callable = Callable()) -> void:
	var row := _make_row(label_text)
	var b := Button.new()
	var update_txt := func() -> void:
		var on := bool(ProfilePort.setting(key, def_v))
		b.text = ("【开】 " if on else "【关】 ") + hint
		b.modulate = Color(1.0, 1.0, 1.0) if on else Color(0.74, 0.74, 0.80)
	UiKit.arcade(b, Color(0.24, 0.56, 0.92), 18, Vector2(548, 48))
	update_txt.call()
	b.pressed.connect(func() -> void:
		ProfilePort.set_setting(key, not bool(ProfilePort.setting(key, def_v)))
		update_txt.call()
		if on_change.is_valid():
			on_change.call()
		PresentationPort.play_sound("ui_ok", -4.0, 0.0))
	row.add_child(b)


func _add_cycle(label_text: String, value_fn: Callable, on_press: Callable) -> void:
	var row := _make_row(label_text)
	var b := Button.new()
	UiKit.arcade(b, Color(0.26, 0.54, 0.95), 18, Vector2(548, 48))
	b.text = String(value_fn.call())
	b.pressed.connect(func() -> void:
		on_press.call()
		b.text = String(value_fn.call())
		PresentationPort.play_sound("ui_ok", -4.0, 0.0))
	row.add_child(b)


func _add_action(label_text: String, btn_text: String, col: Color, on_press: Callable) -> void:
	var row := _make_row(label_text)
	var b := Button.new()
	b.text = btn_text
	UiKit.arcade(b, col, 18, Vector2(548, 48))
	b.pressed.connect(func() -> void:
		on_press.call()
		PresentationPort.play_sound("ui_ok", -4.0, 0.0))
	row.add_child(b)


func _flash_status(msg: String) -> void:
	if _status_lbl:
		_status_lbl.text = msg


func _sync_audio() -> void:
	var snd := get_node_or_null("/root/Sound")
	if snd and snd.has_method("apply_settings"):
		snd.apply_settings()


func _sync_controls() -> void:
	var cs := get_tree().current_scene
	var tc := cs.get_node_or_null("TouchControls") if cs else null
	if tc and tc.has_method("apply_button_scale"):
		tc.apply_button_scale()


func _sync_graphics() -> void:
	var cs := get_tree().current_scene
	if cs == null:
		return
	if "weather" in cs and cs.weather and cs.weather.has_method("apply_quality"):
		cs.weather.apply_quality()
	for n in cs.find_children("*", "HD2DLighting", true, false):
		if n.has_method("apply_graphics_settings"):
			n.apply_graphics_settings()


func _sync_hud() -> void:
	var cs := get_tree().current_scene
	var hud := cs.get_node_or_null("HUD") if cs else null
	if hud and hud.has_method("apply_hud_settings"):
		hud.apply_hud_settings()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	get_tree().paused = _was_paused
	closed.emit()
	queue_free()
