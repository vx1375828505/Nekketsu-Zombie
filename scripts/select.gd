extends Control
# V2.0 角色选择界面：暗灰废墟色调 + 白色像素标题 + 金色高亮选中
# P1 选角色，P2 固定为电脑 AI 队友；卡片由 _build_cards() 程序化生成

var current_selector: int = 1  # 始终为 P1

@onready var cards_container: HBoxContainer = $Center/VBox/CardsContainer
@onready var p1_indicator: Label = $BottomBar/P1Indicator
@onready var p2_indicator: Label = $BottomBar/P2Indicator
@onready var start_button: Button = $BottomBar/StartButton
@onready var subtitle: Label = $TitleBar/SubTitleLabel

const CARD_SIZE := Vector2(200, 300)   # V3.0 略缩小、整体上移，给左下 / 右下的虚拟键让位
const CARD_SIZE_COMPACT := Vector2(184, 300)  # 6 个角色时用窄一点的卡，1280 宽放得下
const CARD_SIZE_GRID := Vector2(184, 212)     # 7~12 个角色时两排网格卡，1280x720 不拥挤不裁切
const BAR_MAX := 1.5  # 属性条满格对应倍率
const BAR_FULL_WIDTH := 140.0
const BAR_WIDTH_COMPACT := 124.0
var _compact := false
var _grid_mode := false
var _card_nodes: Array[Control] = []

const COL_GOLD := Color(1.0, 0.85, 0.30, 1)
const COL_GOLD_GLOW := Color(1.0, 0.85, 0.30, 0.25)
const COL_GRAY_BORDER := Color(0.30, 0.30, 0.32, 1)
const COL_PANEL := Color(0.08, 0.08, 0.10, 1)

# 角色立绘贴图（取自已提取的角色 PNG，000.png 为正面站立帧）
const AVATAR_TEX := {
	"pompadour": "res://assets/characters/orig_pompadour/portrait.png",
	"fighter": "res://assets/characters/riki/000.png",
	"sprinter": "res://assets/characters/sugata/000.png",
	"tank": "res://assets/characters/gouda/000.png",
	"bosozoku": "res://assets/characters/onizuka/000.png",
	"kid": "res://assets/characters/sugata/000.png",  # 小侠：新图到之前先借用，卡片上染蓝
}


func _ready() -> void:
	_v3_layout()
	_build_cards()
	_update_indicators()
	_update_subtitle()
	if start_button != null:
		start_button.pressed.connect(_on_start)


# V3.0 版面：背景换成画好的街景（压暗），卡片区上移，START 放正中间，
# 左下和右下留给虚拟方向键和确认 / 返回键
func _v3_layout() -> void:
	for n in ["BGBase", "BGTextureA", "BGTextureB"]:
		var c := get_node_or_null(n) as CanvasItem
		if c:
			c.visible = false
	var bg := Control.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	move_child(bg, 0)
	var dir := VisualAssets.asset_path("backgrounds/city2_pale")
	var da := DirAccess.open(dir)
	var files: Array = []
	if da:
		for f in da.get_files():
			var fn := f.replace(".import", "").replace(".remap", "")
			if fn.ends_with(".png") and not files.has(fn):
				files.append(fn)
	files.sort()
	for f in files:
		var tr := TextureRect.new()
		tr.texture = VisualAssets.texture(VisualAssets.join_path(dir, f))
		tr.set_anchors_preset(Control.PRESET_FULL_RECT)
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bg.add_child(tr)
	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.04, 0.03, 0.08, 0.62)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.add_child(shade)
	var center := get_node_or_null("Center") as Control
	if center:
		center.offset_top = 92
		center.offset_bottom = -300
	var bar := get_node_or_null("BottomBar") as HBoxContainer
	if bar:
		bar.alignment = BoxContainer.ALIGNMENT_CENTER
		bar.offset_top = -120
		bar.offset_bottom = -30
	if p1_indicator:
		p1_indicator.visible = false
	if p2_indicator:
		p2_indicator.visible = false
	# V3.4 显示这次玩什么模式、什么难度
	var ml := Label.new()
	ml.anchor_left = 0.5
	ml.anchor_right = 0.5
	ml.anchor_top = 1.0
	ml.anchor_bottom = 1.0
	ml.offset_left = -400
	ml.offset_right = 400
	ml.offset_top = -160
	ml.offset_bottom = -124
	ml.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiKit.title_label(ml, Color(1.0, 0.88, 0.3), 24, 6)
	var pack_title := String(PackLoader.get_pack_info(ProfilePort.pack_id()).get("name", ProfilePort.pack_id()))
	var mode_name := {"story": "剧情模式", "tutorial": "新手教学（第 0 关）", "pack": "剧情包：" + pack_title, "endless": "无尽模式", "challenge": "挑战：" + String(ModeDefs.get_challenge(ProfilePort.challenge_id()).get("name", ""))}
	ml.text = "%s    难度：%s" % [mode_name.get(ProfilePort.mode(), ""), String(ProfilePort.difficulties()[ProfilePort.difficulty()]["name"])]
	add_child(ml)
	if start_button:
		start_button.text = "开 始"
		UiKit.arcade(start_button, Color(1.0, 0.82, 0.18), 34, Vector2(300, 80))
		start_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER


func _build_cards() -> void:
	# 清空旧卡片
	for c in cards_container.get_children():
		c.queue_free()
	_card_nodes.clear()
	var ids: Array = CharacterData.get_available_ids()
	_grid_mode = ids.size() > 6
	_compact = ids.size() >= 6
	if _grid_mode:
		var center := get_node_or_null("Center") as Control
		if center:
			center.offset_top = 74
			center.offset_bottom = -170
		var rows_box := VBoxContainer.new()
		rows_box.alignment = BoxContainer.ALIGNMENT_CENTER
		rows_box.add_theme_constant_override("separation", 10)
		cards_container.add_child(rows_box)
		var per_row := int(ceil(float(ids.size()) / 2.0))
		for row_idx in range(2):
			var row := HBoxContainer.new()
			row.alignment = BoxContainer.ALIGNMENT_CENTER
			row.add_theme_constant_override("separation", 10)
			rows_box.add_child(row)
			var start_i := row_idx * per_row
			var end_i := mini(ids.size(), start_i + per_row)
			for i in range(start_i, end_i):
				var char_id: String = ids[i]
				var data: Dictionary = CharacterData.get_character(char_id)
				if data.is_empty():
					continue
				var card := _make_card(char_id, data)
				row.add_child(card)
				_card_nodes.append(card)
				_mark_card(card, char_id)
		return
	if _compact:
		cards_container.add_theme_constant_override("separation", 10)
	for char_id in ids:
		var data: Dictionary = CharacterData.get_character(char_id)
		if data.is_empty():
			continue
		var card := _make_card(char_id, data)
		cards_container.add_child(card)
		_card_nodes.append(card)
		_mark_card(card, char_id)


func _make_card(char_id: String, data: Dictionary) -> Control:
	# 外层包裹：负责外发光 + 黄色箭头（自包含，随选中态切换）
	var outer := Control.new()
	var card_size := CARD_SIZE_GRID if _grid_mode else (CARD_SIZE_COMPACT if _compact else CARD_SIZE)
	outer.custom_minimum_size = card_size
	outer.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	outer.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	# 外发光（默认透明）
	var glow := ColorRect.new()
	glow.set_anchors_preset(Control.PRESET_FULL_RECT)
	glow.offset_left = -8
	glow.offset_top = -8
	glow.offset_right = 8
	glow.offset_bottom = 8
	glow.color = Color(1.0, 0.85, 0.30, 0.0)
	outer.add_child(glow)

	# 卡片面板
	var card := PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_FULL_RECT)
	var style := StyleBoxFlat.new()
	style.bg_color = COL_PANEL
	style.border_color = COL_GRAY_BORDER
	style.set_border_width_all(2)
	style.set_content_margin_all(10)
	card.add_theme_stylebox_override("panel", style)
	outer.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.alignment = VBoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 6)
	card.add_child(vbox)

	# 角色头像（优先使用真实立绘贴图，失败时回退像素半身像）
	var avatar_wrap := CenterContainer.new()
	vbox.add_child(avatar_wrap)
	avatar_wrap.add_child(_make_pixel_avatar(char_id, data))

	# 角色名
	var name_lbl := Label.new()
	var lvl := ProfilePort.get_level(char_id)
	name_lbl.text = "%s\nLv%d" % [data.get("name", "?"), lvl] if _compact else "%s  Lv%d" % [data.get("name", "?"), lvl]  # V3.4 角色等级
	name_lbl.add_theme_font_size_override("font_size", 16 if _compact else 24)
	name_lbl.add_theme_color_override("font_color", Color.WHITE)
	name_lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	name_lbl.add_theme_constant_override("outline_size", 4)
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if _compact:
		name_lbl.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
		name_lbl.custom_minimum_size = Vector2(card_size.x - 20.0, 0)
	vbox.add_child(name_lbl)

	# 描述（两排 11 卡模式下隐藏长简介以保头像与属性条清晰）
	if not _grid_mode:
		var desc_lbl := Label.new()
		desc_lbl.text = data.get("desc", "")
		desc_lbl.add_theme_font_size_override("font_size", 12)
		desc_lbl.add_theme_color_override("font_color", Color(0.72, 0.72, 0.75, 1))
		desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.custom_minimum_size = Vector2(card_size.x - 20.0, 38)
		vbox.add_child(desc_lbl)

	# 属性条
	vbox.add_child(_make_stat_bar("速度", float(data.get("speed_mult", 1.0)), Color(0.3, 0.9, 0.4)))
	vbox.add_child(_make_stat_bar("攻击", float(data.get("atk_mult", 1.0)), Color(0.9, 0.35, 0.3)))
	vbox.add_child(_make_stat_bar("体力", float(data.get("hp_mult", 1.0)), Color(0.95, 0.85, 0.3)))

	# 选择按钮（仅 P1 可用）
	var btn := Button.new()
	btn.text = "选择"
	UiKit.arcade(btn, Color(0.95, 0.3, 0.35), 14 if _grid_mode else 18, Vector2(104, 28) if _grid_mode else Vector2(120, 40))
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	# V3.0：方向键移到哪张卡就选中哪张；已选中的卡再按确认 = 开始
	btn.focus_entered.connect(_on_card_focus.bind(char_id))
	btn.pressed.connect(_on_card_pressed.bind(char_id))
	vbox.add_child(btn)

	# 选中指示箭头（黄色三角形，指向右侧；仅选中时显示）
	var arrow := Polygon2D.new()
	arrow.color = COL_GOLD
	arrow.polygon = PackedVector2Array([Vector2(0, 0), Vector2(22, 14), Vector2(0, 28)])
	arrow.position = Vector2(card_size.x - 4, card_size.y / 2.0 - 14)
	arrow.visible = false
	outer.add_child(arrow)

	outer.set_meta("char_id", char_id)
	outer.set_meta("card_panel", card)
	outer.set_meta("glow", glow)
	outer.set_meta("arrow", arrow)
	outer.set_meta("select_button", btn)
	return outer


# 角色头像：优先用真实立绘贴图，失败时回退到 ColorRect 拼的像素半身像
func _make_pixel_avatar(char_id: String, data: Dictionary) -> Control:
	var box := Control.new()
	box.custom_minimum_size = Vector2(76, 76) if _grid_mode else Vector2(130, 130)

	# 底色
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.05, 0.05, 0.07, 1)
	box.add_child(bg)

	# 立绘贴图分支：优先加载原创角色目录里的 portrait.png（不叠加染蓝占位色）
	var sheet_dir := String(data.get("sheet_dir", ""))
	if sheet_dir != "":
		var p_path := VisualAssets.join_path(sheet_dir, "portrait.png")
		var p_tex: Texture2D = null
		if VisualAssets.has(p_path):
			p_tex = VisualAssets.texture(p_path)
		elif FileAccess.file_exists(p_path):
			var img := Image.load_from_file(p_path)
			if img != null:
				p_tex = ImageTexture.create_from_image(img)
		if p_tex != null:
			var tr := TextureRect.new()
			tr.set_anchors_preset(Control.PRESET_FULL_RECT)
			tr.texture = p_tex
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			box.add_child(tr)
			return box

	var tex_path: String = AVATAR_TEX.get(char_id, "")
	if tex_path != "" and VisualAssets.has(tex_path):
		var tr := TextureRect.new()
		tr.set_anchors_preset(Control.PRESET_FULL_RECT)
		tr.texture = VisualAssets.texture(tex_path)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tr.self_modulate = data.get("sprite_tint", Color.WHITE)
		box.add_child(tr)
		return box

	var skin := Color(0.95, 0.80, 0.62)
	var hair := Color(0.08, 0.08, 0.10)
	var torso: Color = data.get("color", Color.WHITE)

	# 躯干/肩膀（角色主色）
	var body := ColorRect.new()
	body.offset_left = 16
	body.offset_top = 80
	body.offset_right = 114
	body.offset_bottom = 130
	body.color = torso
	box.add_child(body)

	# 立领
	var collar := ColorRect.new()
	collar.offset_left = 52
	collar.offset_top = 80
	collar.offset_right = 78
	collar.offset_bottom = 94
	collar.color = Color(0.12, 0.12, 0.14, 1)
	box.add_child(collar)

	# 脖子
	var neck := ColorRect.new()
	neck.offset_left = 56
	neck.offset_top = 68
	neck.offset_right = 74
	neck.offset_bottom = 84
	neck.color = skin.darkened(0.08)
	box.add_child(neck)

	# 脸
	var face := ColorRect.new()
	face.offset_left = 44
	face.offset_top = 30
	face.offset_right = 86
	face.offset_bottom = 74
	face.color = skin
	box.add_child(face)

	# 头发
	var hair_rect := ColorRect.new()
	hair_rect.offset_left = 40
	hair_rect.offset_top = 18
	hair_rect.offset_right = 90
	hair_rect.offset_bottom = 42
	hair_rect.color = hair
	box.add_child(hair_rect)

	# 眼睛
	var eye_l := ColorRect.new()
	eye_l.offset_left = 52
	eye_l.offset_top = 48
	eye_l.offset_right = 58
	eye_l.offset_bottom = 54
	eye_l.color = Color(0.08, 0.06, 0.06, 1)
	box.add_child(eye_l)

	var eye_r := ColorRect.new()
	eye_r.offset_left = 72
	eye_r.offset_top = 48
	eye_r.offset_right = 78
	eye_r.offset_bottom = 54
	eye_r.color = Color(0.08, 0.06, 0.06, 1)
	box.add_child(eye_r)

	return box


func _make_stat_bar(label_text: String, mult: float, bar_color: Color) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var lbl := Label.new()
	lbl.text = label_text
	lbl.custom_minimum_size = Vector2(36, 16)
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", Color(0.85, 0.85, 0.85, 1))
	row.add_child(lbl)
	var track := ColorRect.new()
	track.color = Color(0.1, 0.1, 0.12, 1)
	var bar_w := BAR_WIDTH_COMPACT if _compact else BAR_FULL_WIDTH
	track.custom_minimum_size = Vector2(bar_w, 12)
	row.add_child(track)
	var fill := ColorRect.new()
	fill.color = bar_color
	var w := clampf(mult, 0.0, BAR_MAX) / BAR_MAX * bar_w
	fill.custom_minimum_size = Vector2(w, 12)
	# 进度条叠加在轨道左侧
	fill.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	fill.offset_left = 0
	fill.offset_top = 0
	fill.offset_right = w
	fill.offset_bottom = 12
	track.add_child(fill)
	return row


var _selected_frame := -1


func _on_card_focus(char_id: String) -> void:
	if CharacterData.selected_p1 != char_id:
		_selected_frame = Engine.get_process_frames()
		_on_select(char_id)


func _on_card_pressed(char_id: String) -> void:
	# 同一帧刚选中（手指第一次点这张卡）只选中不开始；再点一次 / 按确认才开始
	if CharacterData.selected_p1 == char_id and Engine.get_process_frames() != _selected_frame:
		_on_start()
	else:
		_on_select(char_id)


func _on_select(char_id: String) -> void:
	# P2 固定为电脑 AI，不参与轮选；只记录 P1 选择
	CharacterData.select(1, char_id)
	_update_indicators()
	_update_subtitle()
	_mark_all_cards()


func _update_indicators() -> void:
	var p1_name: String = CharacterData.get_character(CharacterData.selected_p1).get("name", "?")
	if p1_indicator != null:
		p1_indicator.text = "P1: " + p1_name
	if p2_indicator != null:
		p2_indicator.text = "P2：电脑（AI 队友）"


func _update_subtitle() -> void:
	if subtitle != null:
		var pack_title := String(PackLoader.get_pack_info(ProfilePort.pack_id()).get("name", ProfilePort.pack_id()))
		var mode_name := {"story": "剧情模式", "tutorial": "新手教学（第 0 关）", "pack": "剧情包：" + pack_title, "endless": "无尽模式", "challenge": "挑战：" + String(ModeDefs.get_challenge(ProfilePort.challenge_id()).get("name", ""))}
		subtitle.text = "%s · 难度%s · ← → 选角色 · 按「确认」开始" % [mode_name.get(ProfilePort.mode(), ""), String(ProfilePort.difficulties()[ProfilePort.difficulty()]["name"])]


func _mark_all_cards() -> void:
	for c in _card_nodes:
		if not is_instance_valid(c):
			continue
		var char_id: String = c.get_meta("char_id", "")
		_mark_card(c, char_id)


func _mark_card(card: Control, char_id: String) -> void:
	var panel := card.get_meta("card_panel", null) as PanelContainer
	if panel == null:
		return
	var st := panel.get_theme_stylebox("panel") as StyleBoxFlat
	var glow := card.get_meta("glow", null) as ColorRect
	var arrow := card.get_meta("arrow", null) as Polygon2D
	var is_p1 := CharacterData.selected_p1 == char_id
	if st != null:
		if is_p1:
			st.border_color = COL_GOLD
			st.set_border_width_all(5)
		else:
			st.border_color = COL_GRAY_BORDER
			st.set_border_width_all(2)
	if glow != null:
		glow.color = COL_GOLD_GLOW if is_p1 else Color(1.0, 0.85, 0.30, 0.0)
	if arrow != null:
		arrow.visible = is_p1


var _starting := false


func _on_start() -> void:
	if _starting:
		return
	_starting = true
	# P2 = 剧情搭档（选铁拳时搭档是急使，否则是铁拳），由 AI 控制
	CharacterData.select(2, StoryData.buddy_id())  # V2.4：2P 用剧情里的搭档
	var _fx := PresentationPort.fx(self)
	if _fx:
		_fx.change_scene("res://scenes/main.tscn")
	else:
		get_tree().change_scene_to_file("res://scenes/main.tscn")


func _unhandled_input(event: InputEvent) -> void:
	if _starting:
		return
	var go: bool = event.is_action_pressed("ui_accept") or event.is_action_pressed("restart") \
		or (event is InputEventKey and event.pressed and event.keycode == KEY_ENTER)
	if go:
		var vp := get_viewport()
		_on_start()
		if vp:
			vp.set_input_as_handled()
	elif event.is_action_pressed("ui_cancel"):
		# 返回键：回标题页
		_starting = true
		var fx := PresentationPort.fx(self)
		if fx:
			fx.change_scene("res://scenes/title.tscn")
		else:
			get_tree().change_scene_to_file("res://scenes/title.tscn")
