class_name UiKit
extends RefCounted
# V3.0 统一的街机风按钮样式：粗黑边 + 底部投影 + 亮色底，按下 / 选中时变亮。
# 标题、选人、暂停、商店、成就、结算都用这一套，手指好点、一眼能看出选中的是哪个。

const INK := Color(0, 0, 0, 1)


static func _box(bg: Color, border: Color, border_w: int, shadow: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.border_width_bottom = border_w + shadow
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8 + shadow
	return sb


# 把一个 Button 变成街机风大按钮
static func arcade(btn: Button, base: Color = Color(1.0, 0.82, 0.18), font_size: int = 30, min_size: Vector2 = Vector2(280, 70)) -> void:
	var light := base.lightened(0.25)
	btn.add_theme_stylebox_override("normal", _box(base, INK, 4, 5))
	btn.add_theme_stylebox_override("hover", _box(light, INK, 4, 5))
	btn.add_theme_stylebox_override("pressed", _box(light, INK, 4, 1))
	btn.add_theme_stylebox_override("disabled", _box(base.darkened(0.5), INK, 4, 5))
	# 选中（键盘 / 虚拟方向键高亮）：白色粗外框 + 黄色外发光
	var f := StyleBoxFlat.new()
	f.draw_center = false
	f.border_color = Color.WHITE
	f.set_border_width_all(5)
	f.set_corner_radius_all(10)
	f.expand_margin_left = 6
	f.expand_margin_right = 6
	f.expand_margin_top = 6
	f.expand_margin_bottom = 6
	f.shadow_color = Color(1.0, 0.85, 0.1, 0.8)
	f.shadow_size = 12
	btn.add_theme_stylebox_override("focus", f)
	var dark_text := base.get_luminance() > 0.55
	var txt := Color(0.1, 0.06, 0.02) if dark_text else Color.WHITE
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		btn.add_theme_color_override(k, txt)
	btn.add_theme_color_override("font_outline_color", Color(1, 1, 1, 0.0) if dark_text else INK)
	btn.add_theme_constant_override("outline_size", 0 if dark_text else 6)
	btn.add_theme_font_size_override("font_size", font_size)
	btn.custom_minimum_size = min_size
	btn.focus_mode = Control.FOCUS_ALL


# 面板底：深色半透明 + 粗白边 + 黑色外描（漫画分镜框的感觉）
static func panel_box(bg: Color = Color(0.07, 0.06, 0.12, 0.94), border: Color = Color.WHITE) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(5)
	sb.set_corner_radius_all(10)
	sb.shadow_color = Color(0, 0, 0, 0.6)
	sb.shadow_size = 14
	sb.content_margin_left = 24
	sb.content_margin_right = 24
	sb.content_margin_top = 18
	sb.content_margin_bottom = 18
	return sb


# 磨砂玻璃背景：把 ColorRect 换成「后面画面模糊 + 压暗」
static func frost(rect: ColorRect, tint: Color = Color(0.06, 0.04, 0.12, 0.55)) -> void:
	var sh := load("res://assets/shaders/frosted.gdshader") as Shader
	if sh == null:
		return
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("tint", tint)
	rect.material = m


# 面板：深色半透明 + 白色粗边，放到 parent 的指定位置
static func add_panel(parent: Node, rect: Rect2, anchor: Vector2 = Vector2(0.5, 0.5)) -> Panel:
	var p := Panel.new()
	p.anchor_left = anchor.x
	p.anchor_right = anchor.x
	p.anchor_top = anchor.y
	p.anchor_bottom = anchor.y
	p.offset_left = rect.position.x
	p.offset_top = rect.position.y
	p.offset_right = rect.end.x
	p.offset_bottom = rect.end.y
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", panel_box(Color(0.1, 0.08, 0.16, 0.72), Color(1, 1, 1, 0.9)))
	parent.add_child(p)
	return p


# 大标题字：粗黑描边
static func title_label(lbl: Label, col: Color, size: int, outline: int = 10) -> void:
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", INK)
	lbl.add_theme_constant_override("outline_size", outline)
	lbl.add_theme_font_size_override("font_size", size)
