extends Control
# 开场标题画面：暗灰废墟 + 白色"热血" + 金色"僵尸"（游戏名：热血僵尸） + 闪烁 PRESS START

@onready var press_label: Label = $PressLabel
@onready var title_red: Label = $TitleLayer/TitleRed
@onready var title_gold: Label = $TitleLayer/TitleGold

var _blink: float = 0.0
var _can_advance: bool = true


func _ready() -> void:
	# 立即允许进入，不等延时（安卓触摸卡死修复）
	_apply_hotblood_style()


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


# 用 _input 而非 _unhandled_input，双保险确保触摸事件被捕获
func _input(event: InputEvent) -> void:
	if not _can_advance:
		return
	if event is InputEventScreenTouch and event.pressed:
		_advance()
	elif event is InputEventMouseButton and event.pressed:
		_advance()
	elif event is InputEventKey and event.pressed:
		_advance()


func _advance() -> void:
	_can_advance = false
	get_tree().change_scene_to_file("res://scenes/select.tscn")
