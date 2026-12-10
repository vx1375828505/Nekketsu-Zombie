class_name DialogBox
extends CanvasLayer
# V2.4 通用对话框（热血系列风：底部黑框白边 + 左侧头像 + 逐字显示）
# 用法：var d := DialogBox.new(); add_child(d); d.play(lines); await d.finished
# - 点屏幕 / 按任意键：正在打字时直接显示整句，否则下一句
# - 右上角「跳过」：跳过整段对话
# - 播放期间暂停游戏（get_tree().paused），结束后恢复

signal finished

const CHARS_PER_SEC := 36.0
const BOX_COLOR := Color(0.04, 0.04, 0.08, 0.94)
const BORDER_COLOR := Color(1, 1, 1, 1)
const NAME_COLOR := Color(1.0, 0.85, 0.3, 1)

var _lines: Array = []
var _index := -1
var _shown := 0.0
var _typing := false
var _was_paused := false
var _done := false

var _dim: ColorRect
var _box: Panel
var _portrait_bg: Panel
var _portrait: TextureRect
var _portrait_letter: Label
var _name: Label
var _text: Label
var _arrow: Label
var _place: Label
var _skip: Button
var _arrow_t := 0.0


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


func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_dim = ColorRect.new()
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.color = Color(0, 0, 0, 0.35)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_dim.gui_input.connect(_on_dim_input)
	root.add_child(_dim)

	# 地点字幕（屏幕上方正中）
	_place = Label.new()
	_place.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_place.offset_left = -400
	_place.offset_right = 400
	_place.offset_top = 90
	_place.offset_bottom = 150
	_place.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place.add_theme_font_size_override("font_size", 40)
	_place.add_theme_color_override("font_color", Color(1, 1, 1))
	_place.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_place.add_theme_constant_override("outline_size", 10)
	_place.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place.visible = false
	root.add_child(_place)

	# 对话框：底部，白色粗边
	_box = Panel.new()
	_box.anchor_left = 0.0
	_box.anchor_right = 1.0
	_box.anchor_top = 1.0
	_box.anchor_bottom = 1.0
	_box.offset_left = 40
	_box.offset_right = -40
	_box.offset_top = -230
	_box.offset_bottom = -24
	var sb := StyleBoxFlat.new()
	sb.bg_color = BOX_COLOR
	sb.border_color = BORDER_COLOR
	sb.set_border_width_all(5)
	sb.set_corner_radius_all(6)
	_box.add_theme_stylebox_override("panel", sb)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_box)

	# 头像框
	_portrait_bg = Panel.new()
	_portrait_bg.position = Vector2(22, 22)
	_portrait_bg.size = Vector2(160, 160)
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(0.2, 0.35, 0.75)
	psb.border_color = BORDER_COLOR
	psb.set_border_width_all(4)
	_portrait_bg.add_theme_stylebox_override("panel", psb)
	_portrait_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(_portrait_bg)

	_portrait = TextureRect.new()
	_portrait.position = Vector2(8, 8)
	_portrait.size = Vector2(144, 144)
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait_bg.add_child(_portrait)

	_portrait_letter = Label.new()
	_portrait_letter.set_anchors_preset(Control.PRESET_FULL_RECT)
	_portrait_letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_portrait_letter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_portrait_letter.add_theme_font_size_override("font_size", 72)
	_portrait_letter.add_theme_color_override("font_color", Color(1, 1, 1))
	_portrait_letter.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_portrait_letter.add_theme_constant_override("outline_size", 8)
	_portrait_letter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait_bg.add_child(_portrait_letter)

	_name = Label.new()
	_name.position = Vector2(206, 18)
	_name.size = Vector2(600, 40)
	_name.add_theme_font_size_override("font_size", 30)
	_name.add_theme_color_override("font_color", NAME_COLOR)
	_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(_name)

	_text = Label.new()
	_text.anchor_right = 1.0
	_text.offset_left = 206
	_text.offset_top = 64
	_text.offset_right = -40
	_text.offset_bottom = 190
	_text.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_text.add_theme_font_size_override("font_size", 32)
	_text.add_theme_color_override("font_color", Color(1, 1, 1))
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(_text)

	_arrow = Label.new()
	_arrow.anchor_left = 1.0
	_arrow.anchor_right = 1.0
	_arrow.anchor_top = 1.0
	_arrow.anchor_bottom = 1.0
	_arrow.offset_left = -56
	_arrow.offset_top = -50
	_arrow.offset_right = -20
	_arrow.offset_bottom = -12
	_arrow.text = "▼"
	_arrow.add_theme_font_size_override("font_size", 26)
	_arrow.add_theme_color_override("font_color", NAME_COLOR)
	_arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(_arrow)

	_skip = Button.new()
	_skip.text = "跳过 ▶▶"
	_skip.anchor_left = 1.0
	_skip.anchor_right = 1.0
	_skip.offset_left = -190
	_skip.offset_right = -30
	_skip.offset_top = 80
	_skip.offset_bottom = 136
	_skip.add_theme_font_size_override("font_size", 26)
	_skip.focus_mode = Control.FOCUS_NONE
	_skip.pressed.connect(_finish)
	_skip.focus_mode = Control.FOCUS_NONE   # 不让虚拟键自动高亮「跳过」，免得按确认整段跳过
	root.add_child(_skip)


func _next() -> void:
	_index += 1
	if _index >= _lines.size():
		_finish()
		return
	var line: Dictionary = _lines[_index]
	var who: String = String(line.get("who", "narr"))
	var speaker := StoryData.speaker_name(who)
	_name.text = speaker
	_text.text = String(line.get("text", ""))
	_text.visible_characters = 0
	_shown = 0.0
	_typing = true

	# 头像：有图用图，没图用色块 + 名字首字，旁白不显示头像
	var narr := who == "narr"
	_portrait_bg.visible = not narr
	_name.visible = not narr
	_text.offset_left = 40 if narr else 206
	if not narr:
		var path := StoryData.portrait_path(who)
		var psb := _portrait_bg.get_theme_stylebox("panel") as StyleBoxFlat
		if path != "" and ResourceLoader.exists(path):
			_portrait.texture = load(path)
			_portrait.visible = true
			_portrait_letter.visible = false
			psb.bg_color = Color(0.2, 0.35, 0.75)
		else:
			_portrait.visible = false
			_portrait_letter.visible = true
			_portrait_letter.text = speaker.substr(0, 1)
			psb.bg_color = StoryData.NPC_COLORS.get(speaker, Color(0.35, 0.35, 0.4))

	var place: String = String(line.get("place", ""))
	if place != "":
		_place.text = place
		_place.visible = true
		_place.modulate.a = 1.0
		var tw := create_tween()
		tw.tween_interval(2.0)
		tw.tween_property(_place, "modulate:a", 0.0, 0.6)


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
