class_name HD2DLighting
extends Node2D
# V4.3 HD-2D 动态光影与前景视差层（替代粗糙的 3D 方块建模 Stage3D）
# 1. 场景专属动态 2D 氛围灯晕（商店街暖红灯笼 / 霓虹青粉招牌 / 铁桥警示红灯 / 工厂生化绿光）
# 2. 前景高速视差剪影层（z_index = 45, scroll_scale = 1.18），复刻《合金弹头》《怒之铁拳4》2.5D 纵深感
# 3. 完整接入画质设置（quality: high/medium/low、hd2d_lighting、bloom）

var theme_name := "city1"
var ground_y := 490.0
var world_left := 0.0
var world_right := 1280.0

var _time := 0.0
var _lights: Array = []          # [{pos: Vector2, radius: float, color: Color, phase: float, speed: float}]
var subway_mid: Node2D
var _fg_layer: Node2D = null
var _fg_canvas: _ForegroundSilhouettes = null
var _bloom_enabled := true
var _lighting_enabled := true

const THEME_PALETTES := {
	"city1": {
		"colors": [Color(1.0, 0.42, 0.18), Color(1.0, 0.78, 0.35), Color(0.25, 0.88, 1.0)],
		"fg_col": Color(0.08, 0.04, 0.06, 0.82),
		"fg_style": "poles",
	},
	"city2": {
		"colors": [Color(1.0, 0.62, 0.24), Color(1.0, 0.86, 0.48), Color(1.0, 0.38, 0.25)],
		"fg_col": Color(0.09, 0.06, 0.08, 0.78),
		"fg_style": "guardrail",
	},
	"city3": {
		"colors": [Color(1.0, 0.18, 0.62), Color(0.16, 0.92, 1.0), Color(1.0, 0.78, 0.22)],
		"fg_col": Color(0.04, 0.05, 0.11, 0.85),
		"fg_style": "neon_poles",
	},
	"city4": {
		"colors": [Color(1.0, 0.22, 0.15), Color(1.0, 0.56, 0.22), Color(1.0, 0.82, 0.40)],
		"fg_col": Color(0.07, 0.05, 0.05, 0.84),
		"fg_style": "truss",
	},
	"factory": {
		"colors": [Color(0.32, 1.0, 0.38), Color(1.0, 0.52, 0.14), Color(0.85, 1.0, 0.25)],
		"fg_col": Color(0.05, 0.07, 0.06, 0.86),
		"fg_style": "beams",
	},
	"subway": {
		"colors": [Color(0.35, 0.88, 1.0), Color(1.0, 0.85, 0.45), Color(1.0, 0.28, 0.22)],
		"fg_col": Color(0.04, 0.05, 0.07, 0.85),
		"fg_style": "beams",
	},
	"hospital": {
		"colors": [Color(0.45, 1.0, 0.75), Color(0.92, 0.98, 1.0), Color(1.0, 0.25, 0.25)],
		"fg_col": Color(0.04, 0.07, 0.06, 0.82),
		"fg_style": "poles",
	},
	"harbor": {
		"colors": [Color(1.0, 0.65, 0.25), Color(0.28, 0.78, 1.0), Color(1.0, 0.32, 0.20)],
		"fg_col": Color(0.05, 0.06, 0.09, 0.84),
		"fg_style": "truss",
	},
}


func setup(theme: String, gy: float, wl: float, wr: float) -> void:
	theme_name = theme if THEME_PALETTES.has(theme) else "city1"
	ground_y = gy
	world_left = wl
	world_right = wr
	_build_lights()
	_build_foreground_parallax()
	apply_graphics_settings()


func _build_lights() -> void:
	_lights.clear()
	var pal: Dictionary = THEME_PALETTES[theme_name]
	var cols: Array = pal["colors"]
	var span := maxf(1200.0, world_right - world_left + 600.0)
	var step := 220.0
	var count := int(ceil(span / step))
	var start_x := world_left - 240.0
	for i in count:
		var lx := start_x + float(i) * step + float((i * 53) % 70)
		var ly := ground_y - 120.0 - float((i * 37) % 85)
		var c: Color = cols[i % cols.size()]
		var rad := 62.0 + float((i * 29) % 44)
		_lights.append({
			"pos": Vector2(lx, ly),
			"radius": rad,
			"color": c,
			"phase": float(i) * 1.17,
			"speed": 1.6 + float(i % 3) * 0.55,
		})


func _build_foreground_parallax() -> void:
	if _fg_layer and is_instance_valid(_fg_layer):
		_fg_layer.queue_free()
	var pal: Dictionary = THEME_PALETTES[theme_name]
	if theme_name in ["subway", "hospital", "harbor"]:
		_fg_layer = Node2D.new()
	else:
		var scroll := Parallax2D.new()
		scroll.scroll_scale = Vector2(1.18, 1.0)
		scroll.repeat_size = Vector2(960.0, 0.0)
		scroll.repeat_times = 4
		_fg_layer = scroll
	if is_instance_valid(subway_mid):
		subway_mid.queue_free()
	if theme_name == "subway":
		subway_mid = Node2D.new()
		subway_mid.name = "StationFurniture"
		subway_mid.z_index = 2
		add_child(subway_mid)
		# World space furniture behind actors and ahead of the scrolling panorama.
		for n in range(3):
			var bench := Sprite2D.new()
			bench.texture = preload("res://assets/props34/subway_bench_iso_v2.webp")
			bench.centered = false
			bench.scale = Vector2.ONE * 85.0 / 1243.0
			bench.position = Vector2(298 + 540*n, ground_y - 10) - Vector2(592,1718) * bench.scale
			subway_mid.add_child(bench)
			var sign_board := Sprite2D.new()
			sign_board.texture = preload("res://assets/props34/subway_sign_iso_v2.webp")
			sign_board.centered = false
			sign_board.scale = Vector2.ONE * 70.0 / 981.0
			sign_board.position = Vector2(390 + 540*n, ground_y - 122) - Vector2(586,1344) * sign_board.scale
			subway_mid.add_child(sign_board)
	_fg_layer.name = "ForegroundParallax"
	_fg_layer.z_as_relative = theme_name not in ["subway", "hospital", "harbor"]
	_fg_layer.z_index = 45
	_fg_canvas = _ForegroundSilhouettes.new()
	_fg_canvas.setup(String(pal["fg_style"]), pal["fg_col"], ground_y, theme_name)
	_fg_layer.add_child(_fg_canvas)
	add_child(_fg_layer)


func apply_graphics_settings() -> void:
	var q := String(ProfilePort.setting("quality", "high"))
	_lighting_enabled = bool(ProfilePort.setting("hd2d_lighting", true)) and q != "low"
	_bloom_enabled = bool(ProfilePort.setting("bloom", true)) and q == "high"
	visible = _lighting_enabled
	if _fg_layer and is_instance_valid(_fg_layer):
		_fg_layer.visible = _lighting_enabled
	queue_redraw()


func _process(delta: float) -> void:
	if not _lighting_enabled:
		return
	if is_instance_valid(_fg_canvas):
		if not _fg_canvas.props.is_empty():
			var left := get_canvas_transform().affine_inverse().origin.x
			_fg_canvas.position.x = left - fposmod(left * 1.18, 960.0)
		_fg_canvas.update_cover(get_tree().get_nodes_in_group("players"), delta)
	_time += delta
	queue_redraw()


func _draw() -> void:
	if not _lighting_enabled:
		return
	var alpha_mul := 0.20 if _bloom_enabled else 0.11
	for item in _lights:
		var pos: Vector2 = item["pos"]
		var r: float = float(item["radius"])
		var c: Color = item["color"]
		var pulse := 0.78 + 0.22 * sin(_time * float(item["speed"]) + float(item["phase"]))
		# 3 层同心柔和光晕（无 Shader 开销，手机端 60 FPS 零掉帧）
		draw_circle(pos, r * pulse, Color(c.r, c.g, c.b, alpha_mul * 0.42))
		draw_circle(pos, r * 0.56 * pulse, Color(c.r, c.g, c.b, alpha_mul * 0.75))
		if _bloom_enabled:
			draw_circle(pos, r * 0.22 * pulse, Color(minf(1.0, c.r + 0.25), minf(1.0, c.g + 0.25), minf(1.0, c.b + 0.25), alpha_mul * 1.15))


class _ForegroundSilhouettes extends Node2D:
	var props: Array[Texture2D] = []
	var _style := "poles"
	var _col := Color(0.06, 0.05, 0.08, 0.82)
	var _gy := 490.0
	var _columns := PackedFloat32Array()
	var _opacity := PackedFloat32Array([1.0, 1.0])

	# Only fade a column that crosses a player, including parallax repeats.
	func update_cover(players: Array, delta: float) -> void:
		for i in _columns.size():
			var distance := INF
			for p in players:
				if p is Node2D and p.is_visible_in_tree():
					var dx := to_local(p.global_position).x - _columns[i]
					distance = minf(distance, absf(wrapf(dx, -480.0, 480.0)))
			var wide := not props.is_empty()
			var target := lerpf(0.18, 1.0, smoothstep(80.0 if wide else 28.0, 118.0 if wide else 58.0, distance))
			if not is_equal_approx(target, _opacity[i]):
				_opacity[i] = move_toward(_opacity[i], target, delta * 9.0)
				queue_redraw()

	func _column_color(x: float) -> Color:
		var i := 0 if x < 480.0 else 1
		return Color(_col, _col.a * _opacity[i])

	func setup(style: String, col: Color, gy: float, theme: String = "") -> void:
		_style = style
		match style:
			"poles", "neon_poles": _columns = PackedFloat32Array([127, 627])
			"truss": _columns = PackedFloat32Array([149, 649])
			"beams": _columns = PackedFloat32Array([110, 590])
		props.clear()
		if theme == "subway":
			props.assign([preload("res://assets/props32/subway_pillar_iso1.webp"), preload("res://assets/props32/subway_pillar_iso2.webp")])
		elif theme == "hospital":
			var chair := preload("res://assets/props34/hospital_occluder_iso_v2.webp")
			props.assign([chair, chair])
		elif theme == "harbor":
			var cargo := preload("res://assets/props32/harbor_occluder_iso.webp")
			props.assign([cargo, cargo])
		_col = col
		_gy = gy
		queue_redraw()

	func _draw() -> void:
		if not props.is_empty():
			for i in props.size():
				# Muse alpha bounds: horizontal center and last solid row.
				var cargo := _style == "truss"
				var foot := Vector2(578, 1726) if cargo else (Vector2(554, 1902) if i == 0 else Vector2(591, 1788))
				var ratio := 146.0 / 1339.0 if cargo else (304.0 / 1726.0 if i == 0 else 276.0 / 1519.0)
				if _style == "poles":
					foot = Vector2(575, 1545)
					ratio = 103.0 / 1030.0
				var origin := Vector2(_columns[i], _gy + 58.0) - foot * ratio
				for repeat_idx in 3:
					var at := origin + Vector2(960 * repeat_idx, 0)
					draw_texture_rect(props[i], Rect2(at, props[i].get_size() * ratio), false, Color(1, 1, 1, _opacity[i]))
			return
		var bottom_y := _gy + 160.0
		var top_y := _gy - 340.0
		match _style:
			"poles", "neon_poles":
				for x in [120.0, 620.0]:
					draw_rect(Rect2(x, top_y, 14.0, bottom_y - top_y), _column_color(x))
					draw_rect(Rect2(x - 16.0, top_y + 42.0, 46.0, 6.0), _col)
				draw_line(Vector2(0.0, top_y + 45.0), Vector2(480.0, top_y + 72.0), _col, 2.0)
				draw_line(Vector2(480.0, top_y + 72.0), Vector2(960.0, top_y + 45.0), _col, 2.0)
				draw_rect(Rect2(360.0, _gy + 34.0, 22.0, 75.0), _col)
			"guardrail":
				draw_rect(Rect2(0.0, _gy + 46.0, 960.0, 10.0), _col)
				for x in [80.0, 320.0, 560.0, 800.0]:
					draw_rect(Rect2(x, _gy + 32.0, 14.0, 90.0), _col)
			"truss":
				for x in [140.0, 640.0]:
					draw_rect(Rect2(x, top_y, 18.0, bottom_y - top_y), _column_color(x))
					draw_line(Vector2(x + 9.0, top_y + 20.0), Vector2(x + 150.0, top_y + 180.0), _col, 8.0)
			"beams":
				for x in [100.0, 580.0]:
					draw_rect(Rect2(x, top_y, 20.0, bottom_y - top_y), _column_color(x))
				draw_rect(Rect2(0.0, top_y, 960.0, 22.0), _col)
				draw_rect(Rect2(0.0, _gy + 52.0, 960.0, 16.0), _col)
