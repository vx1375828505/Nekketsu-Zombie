class_name DialogBox
extends CanvasLayer
# V3.6 漫画分镜过场对话框（路线图 5.3）：
# - 保留原有接口：var d := DialogBox.new(); add_child(d); d.play(lines); await d.finished
# - 2 格倾斜漫画分镜：左上小格回放上一句（变暗留白），中央主分镜展示大立绘 + 漫画气泡 / 旁白黄框
# - 自动识别台词中的「轰 / ？！ / ！」弹出漫画拟声词印章与轻微震动
# - 点屏幕 / 按确认键：打字中直接显示整句，否则下一句；右上「跳过」或返回键跳过整段

signal finished

const CHARS_PER_SEC := 40.0
const PAGE_DIM := Color(0.03, 0.03, 0.06, 0.72)
const PANEL_BG_HERO := Color(0.14, 0.24, 0.52, 0.96)
const PANEL_BG_NPC := Color(0.32, 0.14, 0.28, 0.96)
const PANEL_BG_NARR := Color(0.08, 0.08, 0.12, 0.96)
const BUBBLE_BG := Color(0.98, 0.97, 0.93, 0.98)
const NARR_BG := Color(1.0, 0.88, 0.26, 0.98)
const INK_BLACK := Color(0.06, 0.06, 0.09, 1.0)
const NAME_COLOR := Color(1.0, 0.88, 0.24, 1.0)

var _lines: Array = []
var _index := -1
var _shown := 0.0
var _typing := false
var _was_paused := false
var _done := false
var _arrow_t := 0.0

var _dim: ColorRect
var _place_box: Panel
var _place: Label
var _prev_panel: Panel
var _prev_portrait: TextureRect
var _prev_letter: Label
var _prev_text: Label
var _main_panel: Panel
var _portrait_bg: Panel
var _portrait: TextureRect
var _portrait_letter: Label
var _name_badge: Panel
var _name: Label
var _bubble: Panel
var _text: Label
var _arrow: Label
var _sfx_stamp: Label
var _skip: Button


func _init() -> void:
	add_to_group("dialog_box")   # V3.0 菜单虚拟键看到对话框时自动隐藏（对话框点屏幕就能翻页）
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS


func play(lines: Array) -> void:
	_lines = lines
	_build_ui()
	_was_paused = get_tree().paused
	get_tree().paused = true
	_next()


func _make_comic_box(bg: Color, border: Color, bw: int = 5, radius: int = 4) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.shadow_color = Color(0, 0, 0, 0.65)
	sb.shadow_size = 8
	sb.shadow_offset = Vector2(6, 6)
	return sb


func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_dim = ColorRect.new()
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.color = PAGE_DIM
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_dim.gui_input.connect(_on_dim_input)
	root.add_child(_dim)

	# 顶部地点漫画章回条
	_place_box = Panel.new()
	_place_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_place_box.offset_left = -300
	_place_box.offset_right = 300
	_place_box.offset_top = 42
	_place_box.offset_bottom = 104
	_place_box.rotation_degrees = -1.5
	_place_box.add_theme_stylebox_override("panel", _make_comic_box(INK_BLACK, NAME_COLOR, 4, 2))
	_place_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place_box.visible = false
	root.add_child(_place_box)

	_place = Label.new()
	_place.set_anchors_preset(Control.PRESET_FULL_RECT)
	_place.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_place.add_theme_font_size_override("font_size", 32)
	_place.add_theme_color_override("font_color", NAME_COLOR)
	_place.add_theme_color_override("font_outline_color", Color.BLACK)
	_place.add_theme_constant_override("outline_size", 6)
	_place.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place_box.add_child(_place)

	# 分镜格 1（左上前情回放格，倾斜 -2.2°）
	_prev_panel = Panel.new()
	_prev_panel.anchor_left = 0.0
	_prev_panel.anchor_top = 0.0
	_prev_panel.anchor_right = 0.0
	_prev_panel.anchor_bottom = 0.0
	_prev_panel.offset_left = PREV_PANEL_BASE.x
	_prev_panel.offset_top = PREV_PANEL_BASE.y
	_prev_panel.offset_right = PREV_PANEL_BASE.z
	_prev_panel.offset_bottom = PREV_PANEL_BASE.w
	_prev_panel.rotation_degrees = -2.2
	_prev_panel.modulate = Color(0.85, 0.85, 0.9, 0.72)
	_prev_panel.add_theme_stylebox_override("panel", _make_comic_box(Color(0.10, 0.11, 0.16, 0.94), Color.WHITE, 4, 2))
	_prev_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prev_panel.visible = false
	root.add_child(_prev_panel)

	_prev_portrait = TextureRect.new()
	_prev_portrait.position = Vector2(14, 14)
	_prev_portrait.size = Vector2(96, 96)
	_prev_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_prev_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_prev_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_prev_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prev_panel.add_child(_prev_portrait)

	_prev_letter = Label.new()
	_prev_letter.position = Vector2(14, 14)
	_prev_letter.size = Vector2(96, 96)
	_prev_letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prev_letter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_prev_letter.add_theme_font_size_override("font_size", 46)
	_prev_letter.add_theme_color_override("font_color", Color.WHITE)
	_prev_letter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prev_panel.add_child(_prev_letter)

	_prev_text = Label.new()
	_prev_text.position = Vector2(124, 16)
	_prev_text.size = Vector2(380, 96)
	_prev_text.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_prev_text.add_theme_font_size_override("font_size", 22)
	_prev_text.add_theme_color_override("font_color", Color(0.92, 0.92, 0.96))
	_prev_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prev_panel.add_child(_prev_text)

	# 分镜格 2（底部主分镜大格，白边黑影 + 微倾斜）
	_main_panel = Panel.new()
	_main_panel.anchor_left = 0.0
	_main_panel.anchor_right = 1.0
	_main_panel.anchor_top = 1.0
	_main_panel.anchor_bottom = 1.0
	_main_panel.offset_left = 48
	_main_panel.offset_right = -48
	_main_panel.offset_top = -310
	_main_panel.offset_bottom = -34
	_main_panel.pivot_offset = Vector2(592, 138)
	_main_panel.add_theme_stylebox_override("panel", _make_comic_box(PANEL_BG_HERO, Color.WHITE, 6, 4))
	_main_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_main_panel)

	# 漫画斜线速度装饰条
	for i in 3:
		var stripe := ColorRect.new()
		stripe.color = Color(1, 1, 1, 0.07)
		stripe.position = Vector2(260 + i * 280, 10)
		stripe.size = Vector2(46, 256)
		stripe.rotation_degrees = 14.0
		stripe.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_main_panel.add_child(stripe)

	# 大头像框
	_portrait_bg = Panel.new()
	_portrait_bg.position = Vector2(26, 26)
	_portrait_bg.size = Vector2(216, 216)
	_portrait_bg.add_theme_stylebox_override("panel", _make_comic_box(Color(0.22, 0.38, 0.78), INK_BLACK, 5, 4))
	_portrait_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_main_panel.add_child(_portrait_bg)

	_portrait = TextureRect.new()
	_portrait.position = Vector2(10, 10)
	_portrait.size = Vector2(196, 196)
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait_bg.add_child(_portrait)

	_portrait_letter = Label.new()
	_portrait_letter.set_anchors_preset(Control.PRESET_FULL_RECT)
	_portrait_letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_portrait_letter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_portrait_letter.add_theme_font_size_override("font_size", 88)
	_portrait_letter.add_theme_color_override("font_color", Color.WHITE)
	_portrait_letter.add_theme_color_override("font_outline_color", Color.BLACK)
	_portrait_letter.add_theme_constant_override("outline_size", 8)
	_portrait_letter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait_bg.add_child(_portrait_letter)

	# 角色名牌（倾斜漫画标签）
	_name_badge = Panel.new()
	_name_badge.position = Vector2(266, 14)
	_name_badge.size = Vector2(240, 44)
	_name_badge.rotation_degrees = -1.8
	_name_badge.add_theme_stylebox_override("panel", _make_comic_box(NAME_COLOR, INK_BLACK, 4, 2))
	_name_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_main_panel.add_child(_name_badge)

	_name = Label.new()
	_name.set_anchors_preset(Control.PRESET_FULL_RECT)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_name.add_theme_font_size_override("font_size", 28)
	_name.add_theme_color_override("font_color", INK_BLACK)
	_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name_badge.add_child(_name)

	# 漫画对话气泡（白底黑框 / 旁白时变黄底黑框）
	_bubble = Panel.new()
	_bubble.anchor_right = 1.0
	_bubble.offset_left = 266
	_bubble.offset_top = 66
	_bubble.offset_right = -30
	_bubble.offset_bottom = 248
	_bubble.add_theme_stylebox_override("panel", _make_comic_box(BUBBLE_BG, INK_BLACK, 5, 16))
	_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_main_panel.add_child(_bubble)

	_text = Label.new()
	_text.set_anchors_preset(Control.PRESET_FULL_RECT)
	_text.offset_left = 22
	_text.offset_top = 18
	_text.offset_right = -44
	_text.offset_bottom = -16
	_text.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_text.add_theme_font_size_override("font_size", 32)
	_text.add_theme_color_override("font_color", INK_BLACK)
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble.add_child(_text)

	_arrow = Label.new()
	_arrow.anchor_left = 1.0
	_arrow.anchor_right = 1.0
	_arrow.anchor_top = 1.0
	_arrow.anchor_bottom = 1.0
	_arrow.offset_left = -46
	_arrow.offset_top = -44
	_arrow.offset_right = -12
	_arrow.offset_bottom = -8
	_arrow.text = "▼"
	_arrow.add_theme_font_size_override("font_size", 26)
	_arrow.add_theme_color_override("font_color", Color(0.92, 0.2, 0.25))
	_arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble.add_child(_arrow)

	# 漫画拟声词印章（轰!! / ?!）
	_sfx_stamp = Label.new()
	_sfx_stamp.anchor_left = 1.0
	_sfx_stamp.anchor_right = 1.0
	_sfx_stamp.offset_left = -220
	_sfx_stamp.offset_right = -24
	_sfx_stamp.offset_top = -34
	_sfx_stamp.offset_bottom = 34
	_sfx_stamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_sfx_stamp.rotation_degrees = 8.0
	_sfx_stamp.add_theme_font_size_override("font_size", 46)
	_sfx_stamp.add_theme_color_override("font_color", Color(1.0, 0.26, 0.42))
	_sfx_stamp.add_theme_color_override("font_outline_color", Color.WHITE)
	_sfx_stamp.add_theme_constant_override("outline_size", 10)
	_sfx_stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sfx_stamp.visible = false
	_main_panel.add_child(_sfx_stamp)

	_skip = Button.new()
	_skip.text = "跳过 ▶▶"
	_skip.anchor_left = 1.0
	_skip.anchor_right = 1.0
	_skip.offset_left = -196
	_skip.offset_right = -30
	_skip.offset_top = 48
	_skip.offset_bottom = 104
	UiKit.arcade(_skip, Color(0.95, 0.35, 0.35), 24, Vector2(166, 56))
	_skip.focus_mode = Control.FOCUS_NONE   # 不让虚拟键自动高亮「跳过」，免得按确认整段跳过
	_skip.pressed.connect(_finish)
	root.add_child(_skip)
	var vp := get_viewport()
	if vp and not vp.size_changed.is_connected(_apply_safe_area):
		vp.size_changed.connect(_apply_safe_area)
	_apply_safe_area()


const PLACE_BOX_BASE := Vector4(-300.0, 42.0, 300.0, 104.0)
const SKIP_BASE := Vector4(-196.0, 48.0, -30.0, 104.0)
const PREV_PANEL_BASE := Vector4(54.0, 126.0, 574.0, 254.0)
const MAIN_PANEL_BASE := Vector4(48.0, -310.0, -48.0, -34.0)


func apply_safe_area() -> void:
	_apply_safe_area()


func _apply_safe_area() -> void:
	if _main_panel == null:
		return
	var vp := SafeAreaHelper.visible_size(get_viewport())
	var m := SafeAreaHelper.margins(get_viewport())
	var left_m := float(m["left"])
	var top_m := float(m["top"])
	var right_m := float(m["right"])
	var bottom_m := float(m["bottom"])
	SafeAreaHelper.apply_shifted_offsets(_skip, SKIP_BASE, -right_m, top_m)
	SafeAreaHelper.apply_shifted_offsets(_place_box, PLACE_BOX_BASE, 0.0, top_m)
	if _prev_panel:
		var prev_w := minf(PREV_PANEL_BASE.z - PREV_PANEL_BASE.x, maxf(260.0, vp.x - left_m - right_m - 108.0))
		_prev_panel.offset_left = PREV_PANEL_BASE.x + left_m
		_prev_panel.offset_top = PREV_PANEL_BASE.y + top_m
		_prev_panel.offset_right = PREV_PANEL_BASE.x + left_m + prev_w
		_prev_panel.offset_bottom = PREV_PANEL_BASE.w + top_m
		if _prev_text:
			_prev_text.size.x = maxf(120.0, prev_w - _prev_text.position.x - 16.0)
	_main_panel.offset_left = MAIN_PANEL_BASE.x + left_m
	_main_panel.offset_right = MAIN_PANEL_BASE.z - right_m
	_main_panel.offset_top = MAIN_PANEL_BASE.y - bottom_m
	_main_panel.offset_bottom = MAIN_PANEL_BASE.w - bottom_m
	_main_panel.pivot_offset = Vector2(maxf(120.0, (vp.x - left_m - right_m - 96.0) * 0.5), 138.0)


func _update_prev_panel() -> void:
	if _index <= 0:
		_prev_panel.visible = false
		return
	var prev: Dictionary = _lines[_index - 1]
	var pwho: String = String(prev.get("who", "narr"))
	var pspeaker := StoryData.speaker_name(pwho)
	var ptext: String = String(prev.get("text", ""))
	_prev_panel.visible = true
	if pwho == "narr":
		_prev_portrait.visible = false
		_prev_letter.visible = false
		_prev_text.position.x = 20
		_prev_text.size.x = 480
		_prev_text.text = ptext
	else:
		_prev_text.position.x = 124
		_prev_text.size.x = 380
		_prev_text.text = "%s：%s" % [pspeaker, ptext]
		var ppath := StoryData.portrait_path(pwho)
		if ppath != "" and VisualAssets.has(ppath):
			_prev_portrait.texture = VisualAssets.texture(ppath)
			_prev_portrait.visible = true
			_prev_letter.visible = false
		else:
			_prev_portrait.visible = false
			_prev_letter.visible = true
			_prev_letter.text = pspeaker.substr(0, 1)


func _next() -> void:
	_index += 1
	if _index >= _lines.size():
		_finish()
		return
	_update_prev_panel()

	var line: Dictionary = _lines[_index]
	var who: String = String(line.get("who", "narr"))
	var speaker := StoryData.speaker_name(who)
	var body_text: String = String(line.get("text", ""))
	_name.text = speaker
	_text.text = body_text
	_text.visible_characters = 0
	_shown = 0.0
	_typing = true

	var narr := who == "narr"
	var is_ally := who in ["hero", "buddy", "小雪", "护士长"]
	_portrait_bg.visible = not narr
	_name_badge.visible = not narr

	var main_sb := _main_panel.get_theme_stylebox("panel") as StyleBoxFlat
	var bub_sb := _bubble.get_theme_stylebox("panel") as StyleBoxFlat
	if narr:
		main_sb.bg_color = PANEL_BG_NARR
		bub_sb.bg_color = NARR_BG
		bub_sb.set_corner_radius_all(4)
		_bubble.offset_left = 34
		_bubble.offset_top = 34
		_bubble.offset_right = -34
		_main_panel.rotation_degrees = 0.0
	else:
		main_sb.bg_color = PANEL_BG_HERO if is_ally else PANEL_BG_NPC
		bub_sb.bg_color = BUBBLE_BG
		bub_sb.set_corner_radius_all(18)
		_bubble.offset_left = 266
		_bubble.offset_top = 66
		_bubble.offset_right = -30
		_main_panel.rotation_degrees = -0.8 if is_ally else 0.8
		var path := StoryData.portrait_path(who)
		var psb := _portrait_bg.get_theme_stylebox("panel") as StyleBoxFlat
		if path != "" and VisualAssets.has(path):
			_portrait.texture = VisualAssets.texture(path)
			_portrait.visible = true
			_portrait_letter.visible = false
			psb.bg_color = Color(0.22, 0.38, 0.78) if is_ally else Color(0.55, 0.2, 0.32)
		else:
			_portrait.visible = false
			_portrait_letter.visible = true
			_portrait_letter.text = speaker.substr(0, 1)
			psb.bg_color = StoryData.NPC_COLORS.get(speaker, Color(0.35, 0.35, 0.4))

	# 漫画分镜切入弹性动效
	_main_panel.scale = Vector2(0.95, 0.95)
	var pop := create_tween()
	pop.tween_property(_main_panel, "scale", Vector2(1.0, 1.0), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	# 漫画拟声词印章检测
	var sfx_word := ""
	if "轰" in body_text:
		sfx_word = "轰!!"
	elif "？！" in body_text or "?!" in body_text:
		sfx_word = "?!"
	elif "！" in body_text or "!" in body_text:
		sfx_word = "燃!" if is_ally else "危!"
	if sfx_word != "":
		_sfx_stamp.text = sfx_word
		_sfx_stamp.visible = true
		_sfx_stamp.scale = Vector2(1.5, 1.5)
		var stw := create_tween()
		stw.tween_property(_sfx_stamp, "scale", Vector2(1.0, 1.0), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		_sfx_stamp.visible = false

	var place: String = String(line.get("place", ""))
	if place != "":
		_place.text = place
		_place_box.visible = true
		_place_box.modulate.a = 1.0
		var tw := create_tween()
		tw.tween_interval(2.2)
		tw.tween_property(_place_box, "modulate:a", 0.0, 0.5)


func _process(delta: float) -> void:
	if _done or _text == null:
		return
	if _typing:
		_shown += delta * CHARS_PER_SEC
		_text.visible_characters = int(_shown)
		if _text.visible_characters >= _text.get_total_character_count():
			_text.visible_characters = -1
			_typing = false
	_arrow_t += delta
	_arrow.visible = not _typing and fmod(_arrow_t, 0.6) < 0.4


func _advance() -> void:
	if _done:
		return
	if _typing:
		_text.visible_characters = -1
		_typing = false
	else:
		_next()


func _on_dim_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_advance()
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if _done:
		return
	# V3.0 菜单虚拟键：确认 = 下一句，返回 = 跳过整段
	if event.is_action_pressed("ui_cancel") and not (event is InputEventKey):
		_finish()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_accept") and not (event is InputEventKey):
		_advance()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			_finish()
		else:
			_advance()
		get_viewport().set_input_as_handled()


func _finish() -> void:
	if _done:
		return
	_done = true
	get_tree().paused = _was_paused
	finished.emit()
	queue_free()
