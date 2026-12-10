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
			_combo_end()
			if _combo_label:
				var tw := _combo_label.create_tween()
				tw.tween_interval(0.6)
				tw.tween_property(_combo_label, "modulate:a", 0.0, 0.3)
			if _rank_label and is_instance_valid(_rank_label):
				var tw3 := _rank_label.create_tween()
				tw3.tween_property(_rank_label, "modulate:a", 0.0, 0.4)


# ---------------- 一次命中（统一入口）----------------
# 由丧尸 / Boss 的 take_damage 调用：火花 + 数字 + 轻微震屏 + 连击计数，重击加顿帧
func hit(pos: Vector2, dmg: int, melee: bool, kill: bool = false) -> void:
	var heavy := dmg >= 4 or kill
	# V3.5 打击声：拳脚「啪」、子弹「噗」，打死加一声丧尸惨叫
	if melee:
		SoundKit.play("kick" if heavy else "punch", -2.0)
	else:
		SoundKit.play("hit_flesh", -6.0)
	if kill:
		SoundKit.play_any("zombie_die", 2, -4.0)
	spark(pos, heavy)
	number(pos + Vector2(0, -16), dmg, dmg >= 6)
	if melee:
		shake(5.0 if heavy else 2.5, 0.14 if heavy else 0.08)
		hitstop(0.07 if heavy else 0.035)
		_add_combo()
	else:
		# V3.2 子弹命中也算连击（时间窗口短一点）
		_add_combo(0.9)
		if kill:
			shake(2.0, 0.08)


# V3.2 连击评价：D / C / B / A / S，连击断掉时按连击数给金币奖励
const RANKS := [[40, "S", Color(1.0, 0.3, 0.25)], [25, "A", Color(1.0, 0.6, 0.15)], [14, "B", Color(1.0, 0.85, 0.2)], [7, "C", Color(0.5, 0.9, 1.0)], [2, "D", Color(0.8, 0.8, 0.8)]]
var _rank_label: Label = null
var best_combo := 0


static func rank_of(n: int) -> Array:
	for r in RANKS:
		if n >= int(r[0]):
			return r
	return []


func _combo_end() -> void:
	if _combo >= 7:
		var bonus := _combo / 2
		var eco := get_node_or_null("/root/Economy")
		if eco and eco.has_method("add_coins"):
			eco.add_coins(bonus)
		if _combo_label and is_instance_valid(_combo_label):
			_combo_label.text = "+%d 金币" % bonus
			_combo_label.modulate.a = 1.0
	_combo = 0


func _add_combo(window: float = 1.3) -> void:
	_combo += 1
	best_combo = maxi(best_combo, _combo)
	_combo_timer = maxf(_combo_timer, window)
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
		_combo_label.offset_left = -520
		_combo_label.offset_top = 236
		_combo_label.offset_right = -230
		_combo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_combo_label.pivot_offset = Vector2(200, 30)
		_ui.add_child(_combo_label)
	_combo_label.text = "%d HIT!" % _combo
	_combo_label.modulate.a = 1.0
	_combo_label.scale = Vector2(1.5, 1.5)
	var tw := _combo_label.create_tween()
	tw.tween_property(_combo_label, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK)
	# 评价字母（升级那一下放大闪一下）
	var r := rank_of(_combo)
	if r.is_empty():
		return
	if _rank_label == null or not is_instance_valid(_rank_label):
		_rank_label = Label.new()
		_rank_label.add_theme_font_size_override("font_size", 64)
		_rank_label.add_theme_color_override("font_outline_color", Color.BLACK)
		_rank_label.add_theme_constant_override("outline_size", 14)
		_rank_label.anchor_left = 1.0
		_rank_label.anchor_right = 1.0
		_rank_label.offset_left = -222
		_rank_label.offset_top = 220
		_rank_label.offset_right = -140
		_rank_label.pivot_offset = Vector2(30, 40)
		_ui.add_child(_rank_label)
	var changed := _rank_label.text != String(r[1])
	_rank_label.text = String(r[1])
	_rank_label.add_theme_color_override("font_color", r[2])
	_rank_label.modulate.a = 1.0
	if changed:
		_rank_label.scale = Vector2(2.2, 2.2)
		_rank_label.rotation = -0.2
		var tw2 := _rank_label.create_tween().set_parallel(true)
		tw2.tween_property(_rank_label, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK)
		tw2.tween_property(_rank_label, "rotation", 0.0, 0.2)


# 换场景时清掉连击、顿帧、震屏
func reset() -> void:
	Engine.time_scale = 1.0
	_hitstop_left = 0.0
	_shake_time = 0.0
	_combo = 0
	_combo_timer = 0.0
	if _combo_label and is_instance_valid(_combo_label):
		_combo_label.modulate.a = 0.0
	if _rank_label and is_instance_valid(_rank_label):
		_rank_label.modulate.a = 0.0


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
	SoundKit.play("ui_ok", -4.0)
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


# ---------------- V3.1 枪械特效 ----------------
# 枪口火光：沿射击方向拉长的星形，机枪小而密，霰弹大
func muzzle(pos: Vector2, dir: Vector2, weapon: String = "pistol") -> void:
	var w := _world()
	if w == null:
		return
	var m := Muzzle.new()
	m.dir = dir
	m.size = 1.6 if weapon == "shotgun" else (0.8 if weapon == "machine_gun" else 1.0)
	m.global_position = pos
	m.z_index = 55
	w.add_child(m)
	if weapon == "shotgun":
		shake(3.0, 0.08)


# 弹壳：往后上方弹出，落地弹一下再消失
func shell(pos: Vector2, facing: int, floor_y: float) -> void:
	var w := _world()
	if w == null:
		return
	var s := Shell.new()
	s.global_position = pos
	s.vel = Vector2(-float(facing) * randf_range(50, 90), randf_range(-170, -120))
	s.floor_y = floor_y + randf_range(-3, 3)
	s.z_index = 45
	w.add_child(s)


# 飘字（「掏枪!」「空手!」「没雷了」等）
func text(pos: Vector2, msg: String, col: Color = Color(1.0, 0.9, 0.3)) -> void:
	var w := _world()
	if w == null:
		return
	var l := Label.new()
	l.text = msg
	l.add_theme_font_size_override("font_size", 16)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	l.z_index = 60
	l.position = pos + Vector2(-30, 0)
	l.size = Vector2(60, 20)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	w.add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "position:y", l.position.y - 20.0, 0.5).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.25)
	tw.tween_callback(l.queue_free)


class Muzzle extends Node2D:
	var dir := Vector2.RIGHT
	var size := 1.0
	var _t := 0.0
	const LIFE := 0.06

	func _ready() -> void:
		rotation = dir.angle()

	func _process(delta: float) -> void:
		_t += delta
		if _t >= LIFE:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var k := 1.0 - _t / LIFE
		var L := 16.0 * size * (0.8 + randf() * 0.4)
		var H := 6.0 * size
		var outer := PackedVector2Array([Vector2(-2, 0), Vector2(L * 0.35, -H), Vector2(L * 0.55, -H * 0.4), Vector2(L, 0), Vector2(L * 0.55, H * 0.4), Vector2(L * 0.35, H)])
		draw_colored_polygon(outer, Color(1.0, 0.55, 0.1, k))
		var inner := PackedVector2Array([Vector2(0, 0), Vector2(L * 0.3, -H * 0.5), Vector2(L * 0.7, 0), Vector2(L * 0.3, H * 0.5)])
		draw_colored_polygon(inner, Color(1.0, 0.95, 0.6, k))
		draw_circle(Vector2(2, 0), 4.0 * size, Color(1, 1, 1, k))


class Shell extends Node2D:
	var vel := Vector2.ZERO
	var floor_y := 0.0
	var _bounced := false
	var _life := 0.9

	func _process(delta: float) -> void:
		_life -= delta
		vel.y += 700.0 * delta
		position += vel * delta
		rotation += 18.0 * delta * signf(vel.x)
		if global_position.y >= floor_y and vel.y > 0.0:
			global_position.y = floor_y
			if _bounced:
				vel = Vector2.ZERO
			else:
				vel = Vector2(vel.x * 0.4, -vel.y * 0.35)
				_bounced = true
		modulate.a = clampf(_life / 0.3, 0.0, 1.0)
		if _life <= 0.0:
			queue_free()
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(-2.5, -1.2, 5, 2.4), Color(0.1, 0.06, 0.0))
		draw_rect(Rect2(-2, -0.8, 4, 1.6), Color(0.95, 0.75, 0.25))


# ---------------- V3.1 爆炸（手雷 / 落雷 / 自爆丧尸共用）----------------
func explosion(pos: Vector2, radius: float = 80.0) -> void:
	SoundKit.play("explosion" if radius >= 60.0 else "explosion_small", 0.0, 0.1)
	SoundKit.vibrate(60)
	var w := _world()
	if w == null:
		return
	var e := Boom.new()
	e.radius = radius
	e.global_position = pos
	e.z_index = 52
	w.add_child(e)
	# 飞溅碎块
	for i in 14:
		var d := ColorRect.new()
		d.size = Vector2(4, 4)
		d.color = [Color(1.0, 0.8, 0.2), Color(0.25, 0.2, 0.18), Color(1.0, 0.45, 0.1)][i % 3]
		d.position = pos - d.size / 2.0
		d.z_index = 53
		w.add_child(d)
		var ang := randf_range(PI * 1.05, PI * 1.95)
		var dist := randf_range(0.5, 1.1) * radius
		var tw := d.create_tween().set_parallel(true)
		tw.tween_property(d, "position", d.position + Vector2(cos(ang), sin(ang)) * dist, 0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(d, "modulate:a", 0.0, 0.5)
		tw.chain().tween_callback(d.queue_free)
	shake(9.0, 0.3)
	hitstop(0.05)


class Boom extends Node2D:
	var radius := 80.0
	var _t := 0.0
	const LIFE := 0.7
	var _puffs: Array = []

	func _ready() -> void:
		for i in 9:
			var a := randf() * TAU
			_puffs.append([Vector2(cos(a) * randf_range(0.1, 0.5), sin(a) * randf_range(0.1, 0.35) - 0.2), randf_range(0.3, 0.55)])

	func _process(delta: float) -> void:
		_t += delta
		if _t >= LIFE:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var k := _t / LIFE
		# 冲击波圈
		var ring_r := radius * (0.3 + k * 1.1)
		draw_arc(Vector2.ZERO, ring_r, 0, TAU, 40, Color(1, 0.95, 0.8, maxf(0.0, 0.8 - k * 1.6)), 4.0)
		# 第一帧白闪
		if k < 0.08:
			draw_circle(Vector2.ZERO, radius * 0.9, Color(1, 1, 0.9, 0.9))
		# 火球 → 烟
		for p in _puffs:
			var off: Vector2 = p[0] * radius
			off.y -= k * radius * 0.6
			var r: float = float(p[1]) * radius * (0.6 + k * 0.7)
			var fire := clampf(1.0 - k * 2.2, 0.0, 1.0)
			var col := Color(0.18, 0.15, 0.14, 0.85 * (1.0 - k)).lerp(Color(1.0, 0.55, 0.12, 1.0), fire)
			draw_circle(off + Vector2(2, 3), r, Color(0, 0, 0, 0.5 * (1.0 - k)))
			draw_circle(off, r, col)
			if fire > 0.3:
				draw_circle(off + Vector2(-r * 0.2, -r * 0.2), r * 0.55, Color(1.0, 0.92, 0.5, fire))


# ---------------- V3.2 溅血 / 成灰 ----------------
func blood(pos: Vector2, dir: Vector2) -> void:
	var w := _world()
	if w == null:
		return
	for i in 8:
		var d := ColorRect.new()
		d.size = Vector2(3, 3)
		d.color = Color(0.55, 0.05, 0.05) if i % 2 == 0 else Color(0.35, 0.02, 0.04)
		d.position = pos
		d.z_index = 44
		w.add_child(d)
		var v := (dir.normalized() + Vector2(randf_range(-0.4, 0.4), randf_range(-0.6, 0.2))) * randf_range(20, 45)
		var tw := d.create_tween().set_parallel(true)
		tw.tween_property(d, "position", pos + v + Vector2(0, 18), 0.35).set_ease(Tween.EASE_OUT)
		tw.tween_property(d, "modulate:a", 0.0, 0.5)
		tw.chain().tween_callback(d.queue_free)


func ash(pos: Vector2) -> void:
	var w := _world()
	if w == null:
		return
	for i in 18:
		var d := ColorRect.new()
		d.size = Vector2(3, 3)
		d.color = [Color(0.15, 0.13, 0.12), Color(0.3, 0.28, 0.26), Color(1.0, 0.5, 0.15)][i % 3]
		d.position = pos + Vector2(randf_range(-10, 10), randf_range(-24, 20))
		d.z_index = 44
		w.add_child(d)
		var tw := d.create_tween().set_parallel(true)
		tw.tween_property(d, "position", d.position + Vector2(randf_range(-14, 14), randf_range(-30, -8)), 0.9).set_ease(Tween.EASE_OUT)
		tw.tween_property(d, "modulate:a", 0.0, 0.9)
		tw.chain().tween_callback(d.queue_free)



# 从地下钻出来时冒的土
func dirt(pos: Vector2) -> void:
	var w := _world()
	if w == null:
		return
	for i in 12:
		var d := ColorRect.new()
		d.size = Vector2(4, 4)
		d.color = [Color(0.35, 0.25, 0.15), Color(0.5, 0.38, 0.22), Color(0.2, 0.15, 0.1)][i % 3]
		d.position = pos + Vector2(randf_range(-12, 12), 0)
		d.z_index = 44
		w.add_child(d)
		var tw := d.create_tween().set_parallel(true)
		tw.tween_property(d, "position", d.position + Vector2(randf_range(-20, 20), randf_range(-28, -10)), 0.3).set_ease(Tween.EASE_OUT)
		tw.chain().tween_property(d, "position:y", pos.y, 0.25).set_ease(Tween.EASE_IN)
		tw.tween_property(d, "modulate:a", 0.0, 0.3)
		tw.chain().tween_callback(d.queue_free)


# ---------------- V3.2 新敌人介绍条（第一次遇到某种变异丧尸时弹一下）----------------
var _banner_queue: Array = []
var _banner_busy := false


func banner(title: String, desc: String, col: Color = Color(1.0, 0.4, 0.25)) -> void:
	_banner_queue.append([title, desc, col])
	if not _banner_busy:
		_next_banner()


func _next_banner() -> void:
	if _banner_queue.is_empty():
		_banner_busy = false
		return
	_banner_busy = true
	var b: Array = _banner_queue.pop_front()
	_show_banner(String(b[0]), String(b[1]), b[2])


func _show_banner(title: String, desc: String, col: Color) -> void:
	var box := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.03, 0.06, 0.88)
	sb.border_color = col
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	box.add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	box.add_child(v)
	var t := Label.new()
	t.text = "【新敌人】" + title
	t.add_theme_font_size_override("font_size", 26)
	t.add_theme_color_override("font_color", col)
	t.add_theme_color_override("font_outline_color", Color.BLACK)
	t.add_theme_constant_override("outline_size", 6)
	v.add_child(t)
	var d := Label.new()
	d.text = desc
	d.add_theme_font_size_override("font_size", 18)
	d.add_theme_color_override("font_color", Color(0.95, 0.92, 0.85))
	v.add_child(d)
	box.anchor_left = 0.5
	box.anchor_right = 0.5
	box.offset_top = 150
	_ui.add_child(box)
	await get_tree().process_frame
	if not is_instance_valid(box):
		_banner_busy = false
		return
	box.position.x = (get_viewport().get_visible_rect().size.x - box.size.x) / 2.0
	box.modulate.a = 0.0
	var tw := box.create_tween()
	tw.tween_property(box, "modulate:a", 1.0, 0.2)
	tw.tween_interval(2.6)
	tw.tween_property(box, "modulate:a", 0.0, 0.3)
	tw.tween_callback(box.queue_free)
	tw.tween_callback(_next_banner)


# ---------------- V3.3 电弧 / 激光 ----------------
func zap(a: Vector2, b: Vector2) -> void:
	SoundKit.play("zap", -6.0)
	var w := _world()
	if w == null:
		return
	var l := Line2D.new()
	l.width = 2.5
	l.default_color = Color(1.0, 1.0, 0.55)
	l.z_index = 55
	var n := 6
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		if i > 0 and i < n:
			p += Vector2(randf_range(-6, 6), randf_range(-6, 6))
		l.add_point(p)
	w.add_child(l)
	var g := l.duplicate() as Line2D
	g.width = 7.0
	g.default_color = Color(0.6, 0.7, 1.0, 0.4)
	g.z_index = 54
	w.add_child(g)
	for x in [l, g]:
		var tw := (x as Line2D).create_tween()
		tw.tween_property(x, "modulate:a", 0.0, 0.18)
		tw.tween_callback((x as Line2D).queue_free)


func beam(a: Vector2, b: Vector2) -> void:
	SoundKit.play("laser", -3.0)
	var w := _world()
	if w == null:
		return
	for spec in [[10.0, Color(0.7, 0.3, 1.0, 0.45)], [4.0, Color(0.85, 0.6, 1.0)], [1.6, Color(1, 1, 1)]]:
		var l := Line2D.new()
		l.width = float(spec[0])
		l.default_color = spec[1]
		l.z_index = 55
		l.add_point(a)
		l.add_point(b)
		w.add_child(l)
		var tw := l.create_tween()
		tw.tween_interval(0.08)
		tw.tween_property(l, "width", 0.0, 0.18)
		tw.tween_callback(l.queue_free)
	spark(a, false, Color(0.85, 0.6, 1.0))
