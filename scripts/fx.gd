extends Node
# V3.0 打击感特效（全局 Autoload「Fx」）
# - spark：命中火花（白黄星形爆闪 + 飞散小方块）
# - number：伤害数字弹出（粗黑描边，弹跳后淡出；暴击放大变红）
# - shake：震屏
# - hitstop：打中瞬间停顿几十毫秒（街机格斗的「顿感」）
# - combo：连击数「3 HIT!」
# - wipe：换场景 / 换关的斜切黑幕转场

var _shake_amt := 0.0
var _shake_time := 0.0
var _combo := 0
var _combo_timer := 0.0
var _combo_label: Label = null
var _ui: CanvasLayer = null
var _hitstop_left := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ui = CanvasLayer.new()
	_ui.layer = 40
	add_child(_ui)


func _world() -> Node:
	return get_tree().current_scene


# ---------------- 命中火花 ----------------
func spark(pos: Vector2, big: bool = false, col: Color = Color(1.0, 0.92, 0.35)) -> void:
	var w := _world()
	if w == null:
		return
	var s := Spark.new()
	s.big = big
	s.col = col
	s.global_position = pos
	s.z_index = 50
	w.add_child(s)
	# 飞散的小碎块
	for i in (10 if big else 6):
		var d := ColorRect.new()
		d.size = Vector2(3, 3) if not big else Vector2(4, 4)
		d.color = col if i % 2 == 0 else Color.WHITE
		d.position = pos - d.size / 2.0
		d.z_index = 50
		w.add_child(d)
		var ang := randf() * TAU
		var dist := randf_range(14.0, 30.0) * (1.6 if big else 1.0)
		var tw := d.create_tween().set_parallel(true)
		tw.tween_property(d, "position", d.position + Vector2(cos(ang), sin(ang) - 0.4) * dist, 0.28).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(d, "modulate:a", 0.0, 0.28)
		tw.chain().tween_callback(d.queue_free)


# ---------------- 伤害数字 ----------------
func number(pos: Vector2, value: int, crit: bool = false, col: Color = Color(1.0, 0.95, 0.3)) -> void:
	var w := _world()
	if w == null or value <= 0:
		return
	var l := Label.new()
	l.text = str(value)
	l.add_theme_font_size_override("font_size", 26 if crit else 18)
	l.add_theme_color_override("font_color", Color(1.0, 0.3, 0.25) if crit else col)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	l.z_index = 60
	l.position = pos + Vector2(randf_range(-8, 8), -10)
	l.pivot_offset = Vector2(10, 10)
	l.scale = Vector2(0.4, 0.4)
	w.add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector2(1.35, 1.35), 0.08)
	tw.tween_property(l, "scale", Vector2(1.0, 1.0), 0.08)
	tw.parallel().tween_property(l, "position:y", l.position.y - 22.0, 0.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.tween_property(l, "modulate:a", 0.0, 0.25)
	tw.tween_callback(l.queue_free)


# ---------------- 震屏 / 顿帧 ----------------
func shake(amount: float = 4.0, dur: float = 0.18) -> void:
	_shake_amt = maxf(_shake_amt, amount)
	_shake_time = maxf(_shake_time, dur)


func hitstop(dur: float = 0.05) -> void:
	if get_tree().paused:
		return
	_hitstop_left = maxf(_hitstop_left, dur)
	Engine.time_scale = 0.05


func _process(delta: float) -> void:
	# 用真实时间（Engine.time_scale 会影响 delta）
	var real := delta / maxf(Engine.time_scale, 0.0001)
	if _hitstop_left > 0.0:
		_hitstop_left -= real
		if _hitstop_left <= 0.0:
			Engine.time_scale = 1.0
	var cam := get_viewport().get_camera_2d()
	if cam:
		if _shake_time > 0.0:
			_shake_time -= real
			cam.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake_amt
			_shake_amt = lerpf(_shake_amt, 0.0, 0.15)
		elif cam.offset != Vector2.ZERO:
			cam.offset = Vector2.ZERO
	if _combo_timer > 0.0:
		_combo_timer -= real
		if _combo_timer <= 0.0:
			_combo = 0
			if _combo_label:
				var tw := _combo_label.create_tween()
				tw.tween_property(_combo_label, "modulate:a", 0.0, 0.3)


# ---------------- 一次命中（统一入口）----------------
# 由丧尸 / Boss 的 take_damage 调用：火花 + 数字 + 轻微震屏 + 连击计数，重击加顿帧
func hit(pos: Vector2, dmg: int, melee: bool, kill: bool = false) -> void:
	var heavy := dmg >= 4 or kill
	spark(pos, heavy)
	number(pos + Vector2(0, -16), dmg, dmg >= 6)
	if melee:
		shake(5.0 if heavy else 2.5, 0.14 if heavy else 0.08)
		hitstop(0.07 if heavy else 0.035)
		_add_combo()
	elif kill:
		shake(2.0, 0.08)


func _add_combo() -> void:
	_combo += 1
	_combo_timer = 1.3
	if _combo < 2:
		return
	if _combo_label == null or not is_instance_valid(_combo_label):
		_combo_label = Label.new()
		_combo_label.add_theme_font_size_override("font_size", 46)
		_combo_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.15))
		_combo_label.add_theme_color_override("font_outline_color", Color.BLACK)
		_combo_label.add_theme_constant_override("outline_size", 12)
		_combo_label.anchor_left = 1.0
		_combo_label.anchor_right = 1.0
		_combo_label.offset_left = -330
		_combo_label.offset_top = 140
		_combo_label.offset_right = -110
		_combo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_combo_label.pivot_offset = Vector2(200, 30)
		_ui.add_child(_combo_label)
	_combo_label.text = "%d HIT!" % _combo
	_combo_label.modulate.a = 1.0
	_combo_label.scale = Vector2(1.5, 1.5)
	var tw := _combo_label.create_tween()
	tw.tween_property(_combo_label, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK)


# 换场景时清掉连击、顿帧、震屏
func reset() -> void:
	Engine.time_scale = 1.0
	_hitstop_left = 0.0
	_shake_time = 0.0
	_combo = 0
	_combo_timer = 0.0
	if _combo_label and is_instance_valid(_combo_label):
		_combo_label.modulate.a = 0.0


# ---------------- 转场：黑色斜切幕布扫过 ----------------
func wipe(mid_callback: Callable = Callable(), dur: float = 0.35) -> void:
	var r := Polygon2D.new()
	var vs := get_viewport().get_visible_rect().size
	var slant := 200.0
	r.polygon = PackedVector2Array([Vector2(0, 0), Vector2(vs.x + slant, 0), Vector2(vs.x, vs.y), Vector2(-slant, vs.y)])
	r.color = Color(0.03, 0.02, 0.05)
	r.position = Vector2(-(vs.x + slant), 0)
	var stripe := Polygon2D.new()
	stripe.polygon = PackedVector2Array([Vector2(vs.x + slant, 0), Vector2(vs.x + slant + 26, 0), Vector2(vs.x + 26, vs.y), Vector2(vs.x, vs.y)])
	stripe.color = Color(1.0, 0.8, 0.15)
	r.add_child(stripe)
	_ui.add_child(r)
	var tw := r.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(r, "position:x", 0.0 - slant / 2.0, dur).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	tw.tween_callback(func() -> void:
		if mid_callback.is_valid():
			mid_callback.call()
		reset())
	tw.tween_interval(0.08)
	tw.tween_property(r, "position:x", vs.x + slant, dur).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_callback(r.queue_free)


func change_scene(path: String) -> void:
	wipe(func() -> void: get_tree().change_scene_to_file(path))


# 命中火花：两层旋转星形（白芯 + 黄边），一闪而过
class Spark extends Node2D:
	var big := false
	var col := Color(1.0, 0.92, 0.35)
	var _t := 0.0
	const LIFE := 0.16

	func _process(delta: float) -> void:
		_t += delta
		if _t >= LIFE:
			queue_free()
			return
		queue_redraw()

	func _star(r_out: float, r_in: float, n: int, rot: float) -> PackedVector2Array:
		var pts := PackedVector2Array()
		for i in n * 2:
			var a := rot + PI * i / n
			var r := r_out if i % 2 == 0 else r_in
			pts.append(Vector2(cos(a), sin(a)) * r)
		return pts

	func _draw() -> void:
		var k := _t / LIFE
		var sz := (24.0 if big else 15.0) * (0.7 + k * 0.8)
		var a := 1.0 - k * k
		draw_colored_polygon(_star(sz * 1.25, sz * 0.4, 8, 0.2), Color(0, 0, 0, a * 0.8))
		draw_colored_polygon(_star(sz, sz * 0.32, 8, 0.2), Color(col.r, col.g, col.b, a))
		draw_colored_polygon(_star(sz * 0.55, sz * 0.2, 6, 0.6), Color(1, 1, 1, a))
