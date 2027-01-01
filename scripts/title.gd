extends Control
# 开场标题画面：暗灰废墟 + 白色"热血" + 金色"僵尸"（游戏名：热血僵尸） + 闪烁 PRESS START

@onready var press_label: Label = $PressLabel
@onready var title_red: Label = $TitleLayer/TitleRed
@onready var title_gold: Label = $TitleLayer/TitleGold

var _blink: float = 0.0
var _can_advance: bool = true


func _ready() -> void:
	Engine.max_fps = int(ProfilePort.setting("fps_limit", 60))
	PackLoader.ensure_loaded()
	PresentationPort.play_music("title")
	PresentationPort.play_ambient("")
	_apply_hotblood_style()
	_apply_v3_scene()


# ---- V3.0 标题页：画好的夕阳街景 + 两位主角大立 + 真正的菜单按钮 ----
# 原来「点屏幕任意处就开始」，作者不知道怎么选菜单 → 改成「开始游戏 / 成就」两个按钮，
# 能直接点，也能用左下方向键 + 右下「确认」选。
var _start_btn: Button
var _ach_btn: Button

func _apply_v3_scene() -> void:
	# 藏起色块拼的天空、楼、路、旧人物
	for c in get_children():
		if c is CanvasItem and c.name != "TitleLayer" and c.name != "PressLabel":
			(c as CanvasItem).visible = false
	# 分层街景（480x270 的像素画，放大到 1280x720 正好 8/3 倍）
	var bg := Control.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	move_child(bg, 0)
	var dir := VisualAssets.asset_path("backgrounds/city4")
	for f in _bg_files(dir):
		var tr := TextureRect.new()
		tr.texture = VisualAssets.texture(VisualAssets.join_path(dir, f))
		tr.set_anchors_preset(Control.PRESET_FULL_RECT)
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bg.add_child(tr)
	# 暗角，让标题字和按钮更突出
	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.05, 0.02, 0.08, 0.25)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.add_child(shade)
	# 两位主角（急使、铁拳）站在广场上
	for spec in [[VisualAssets.character_frame_path("kunio", 0), Vector2(250, 640), 1.0], [VisualAssets.character_frame_path("riki", 0), Vector2(1030, 640), -1.0]]:
		var sp := Sprite2D.new()
		sp.texture = VisualAssets.texture(String(spec[0]))
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sp.scale = Vector2(7.0 * spec[2], 7.0)
		sp.centered = true
		sp.offset = Vector2(0, -17)
		sp.position = spec[1]
		add_child(sp)
		var tw := sp.create_tween().set_loops()
		tw.tween_property(sp, "position:y", spec[1].y - 6, 0.6).set_trans(Tween.TRANS_SINE)
		tw.tween_property(sp, "position:y", spec[1].y, 0.6).set_trans(Tween.TRANS_SINE)
	# 菜单按钮（V3.4：剧情 / 无尽 / 挑战 / 图鉴 / 成就 / 难度）
	var box := VBoxContainer.new()
	box.anchor_left = 0.5
	box.anchor_right = 0.5
	box.anchor_top = 1.0
	box.anchor_bottom = 1.0
	box.offset_left = -330
	box.offset_right = 330
	box.offset_top = -330
	box.offset_bottom = -96
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 14)
	add_child(box)
	_start_btn = Button.new()
	_start_btn.text = "剧情模式"
	UiKit.arcade(_start_btn, Color(1.0, 0.82, 0.18), 34, Vector2(340, 76))
	_start_btn.set_meta("default_focus", true)
	_start_btn.pressed.connect(_advance)
	_start_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(_start_btn)
	var row1 := HBoxContainer.new()
	row1.alignment = BoxContainer.ALIGNMENT_CENTER
	row1.add_theme_constant_override("separation", 14)
	box.add_child(row1)
	var row2 := HBoxContainer.new()
	row2.alignment = BoxContainer.ALIGNMENT_CENTER
	row2.add_theme_constant_override("separation", 14)
	box.add_child(row2)
	_add_btn(row1, "剧情包", Color(0.18, 0.70, 0.54), _open_packs)
	_add_btn(row1, "无尽模式", Color(0.9, 0.35, 0.25), _start_endless)
	_add_btn(row1, "挑战关", Color(0.9, 0.35, 0.25), _open_challenges)
	_add_btn(row1, "图鉴", Color(0.25, 0.55, 1.0), _open_codex)
	_add_btn(row2, "新手教学", Color(0.22, 0.72, 0.35), _start_tutorial)
	_ach_btn = _add_btn(row2, "成就", Color(0.25, 0.55, 1.0), _open_achievements)
	_diff_btn = _add_btn(row2, "", Color(0.35, 0.35, 0.45), _cycle_difficulty)
	_diff_btn.custom_minimum_size = Vector2(220, 54)
	_add_btn(row2, "设置", Color(0.55, 0.45, 0.85), _open_settings)
	_refresh_diff()
	_start_btn.grab_focus.call_deferred()
	if press_label:
		press_label.text = "方向键选择 · 确认键进入"
		press_label.add_theme_font_size_override("font_size", 24)
		press_label.offset_top = -80
		press_label.offset_left = -260
		press_label.offset_right = 260


static func _bg_files(dir: String) -> Array:
	var out: Array = []
	var da := DirAccess.open(dir)
	if da == null:
		return out
	for f in da.get_files():
		var fn := f.replace(".import", "").replace(".remap", "")
		if fn.ends_with(".png") and not out.has(fn):
			out.append(fn)
	out.sort()
	return out


var _diff_btn: Button


func _add_btn(parent: Node, text: String, col: Color, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	UiKit.arcade(b, col, 24, Vector2(170, 54))
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


func _refresh_diff() -> void:
	var d: Dictionary = ProfilePort.difficulties()[ProfilePort.difficulty()]
	_diff_btn.text = "难度：" + String(d.get("name", ""))


func _cycle_difficulty() -> void:
	ProfilePort.cycle_difficulty()
	_refresh_diff()
	var d: Dictionary = ProfilePort.difficulties()[ProfilePort.difficulty()]
	if press_label:
		press_label.text = String(d.get("desc", ""))


func _start_tutorial() -> void:
	PackLoader.clear_active_pack()
	ProfilePort.set_mode("tutorial")
	_go_select()


func _start_endless() -> void:
	PackLoader.clear_active_pack()
	ProfilePort.set_mode("endless")
	_go_select()


func _open_packs() -> void:
	var pm := PackMenu.new()
	add_child(pm)
	pm.picked.connect(func(id: String) -> void:
		if PackLoader.activate_pack(id):
			_go_select())
	pm.closed.connect(func() -> void: _start_btn.grab_focus())


func _open_challenges() -> void:
	var m := ChallengeMenu.new()
	add_child(m)
	m.picked.connect(func(id: String) -> void:
		PackLoader.clear_active_pack()
		ProfilePort.set_mode("challenge")
		ProfilePort.set_challenge_id(id)
		_go_select())
	m.closed.connect(func() -> void: _start_btn.grab_focus())


func _open_settings() -> void:
	var sp := SettingsPanel.new()
	add_child(sp)
	sp.closed.connect(func() -> void:
		_refresh_diff()
		_start_btn.grab_focus())


func _open_codex() -> void:
	var c := CodexPanel.new()
	add_child(c)
	c.closed.connect(func() -> void: _start_btn.grab_focus())


func _go_select() -> void:
	_can_advance = false
	var fx := PresentationPort.fx(self)
	if fx and fx.has_method("change_scene"):
		fx.change_scene("res://scenes/select.tscn")
	else:
		get_tree().change_scene_to_file("res://scenes/select.tscn")


func _open_achievements() -> void:
	var ach := PresentationPort.achievements(self)
	if ach and ach.has_method("_toggle_panel"):
		ach._toggle_panel()


# V2.4 热血系列风格标题：蓝天白云 + 亮色街道 + 粉红粗描边大字（不改场景文件，运行时重新上色）
const SKY := Color(0.42, 0.68, 1.0)
const SKY_TOP := Color(0.28, 0.52, 0.95)
const BUILDING := Color(0.55, 0.62, 0.80)
const BUILDING_DARK := Color(0.46, 0.53, 0.72)
const WINDOW := Color(1.0, 0.92, 0.55)
const ASPHALT := Color(0.40, 0.40, 0.44)
const CURB := Color(0.85, 0.82, 0.74)
const LINE := Color(1.0, 1.0, 1.0, 0.9)
const TITLE_PINK := Color(1.0, 0.33, 0.62)
const TITLE_YELLOW := Color(1.0, 0.88, 0.22)

func _apply_hotblood_style() -> void:
	_tint("BGBase", SKY)
	_tint("SkyShade", SKY_TOP)
	for n in ["FB1", "FB3", "FR1", "FR3"]:
		_tint(n, BUILDING)
	for n in ["FB2", "FB4", "FR2", "FR4"]:
		_tint(n, BUILDING_DARK)
	for n in ["Win1", "Win2", "Win3", "Win4"]:
		_tint(n, WINDOW)
	_tint("Ground", ASPHALT)
	_tint("Curb", CURB)
	_tint("StreetSheen", Color(0.46, 0.46, 0.50))
	for n in ["RoadDash1", "RoadDash2"]:
		_tint(n, LINE)
	# 废墟瓦砾不符合热血系列的明快街景，隐藏
	for n in ["RubLBase", "RubLMid", "RubLTop", "RubRBase", "RubRMid", "RubRTop", "Deb1", "Deb2", "LeftGlow", "RightGlow"]:
		var c := get_node_or_null(n) as CanvasItem
		if c:
			c.visible = false
	_add_clouds()
	# 大字：「热血」粉红、「僵尸」亮黄，黑色粗描边。
	# 12 像素的像素字放到 100 多号会断笔，大字改用系统粗黑体
	var logo_font := SystemFont.new()
	logo_font.font_names = PackedStringArray(["Noto Sans CJK SC", "Source Han Sans SC", "PingFang SC", "Microsoft YaHei", "sans-serif"])
	logo_font.font_weight = 900
	title_red.add_theme_font_override("font", logo_font)
	title_gold.add_theme_font_override("font", logo_font)
	title_red.add_theme_color_override("font_color", TITLE_PINK)
	title_red.add_theme_constant_override("outline_size", 24)
	title_red.add_theme_font_size_override("font_size", 144)
	title_gold.add_theme_color_override("font_color", TITLE_YELLOW)
	title_gold.add_theme_constant_override("outline_size", 20)
	title_gold.add_theme_font_size_override("font_size", 108)
	title_gold.offset_top = 195
	title_gold.offset_bottom = 320
	if press_label:
		press_label.text = "点击屏幕开始"
		press_label.add_theme_color_override("font_color", Color(1, 1, 1))
		press_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
		press_label.add_theme_constant_override("outline_size", 8)
		press_label.add_theme_font_size_override("font_size", 36)


func _tint(node_name: String, col: Color) -> void:
	var c := get_node_or_null(node_name) as ColorRect
	if c:
		c.color = col


# 几朵像素白云（方块拼成），在天空里慢慢飘
func _add_clouds() -> void:
	var specs := [Vector2(90, 70), Vector2(980, 50), Vector2(760, 300), Vector2(240, 330)]
	for i in specs.size():
		var cloud := Control.new()
		cloud.position = specs[i]
		cloud.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for r in [Rect2(0, 24, 160, 32), Rect2(24, 8, 64, 24), Rect2(72, 0, 56, 30), Rect2(120, 16, 32, 16)]:
			var b := ColorRect.new()
			b.position = r.position
			b.size = r.size
			b.color = Color(1, 1, 1, 0.95)
			b.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cloud.add_child(b)
		add_child(cloud)
		move_child(cloud, 2)  # 放在天空之上、楼房之下
		var tw := create_tween().set_loops()
		tw.tween_property(cloud, "position:x", specs[i].x + 60.0, 6.0 + i).set_trans(Tween.TRANS_SINE)
		tw.tween_property(cloud, "position:x", specs[i].x, 6.0 + i).set_trans(Tween.TRANS_SINE)


func _process(delta: float) -> void:
	if _can_advance and press_label != null:
		_blink += delta * 4.0
		press_label.modulate.a = 0.4 + 0.6 * (0.5 + 0.5 * sin(_blink))


func _advance() -> void:
	if not _can_advance:
		return
	PackLoader.clear_active_pack()
	ProfilePort.set_mode("story")
	_can_advance = false
	var fx := PresentationPort.fx(self)
	if fx:
		fx.change_scene("res://scenes/select.tscn")
	else:
		get_tree().change_scene_to_file("res://scenes/select.tscn")
