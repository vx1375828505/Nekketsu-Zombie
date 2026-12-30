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
# V4.0 手机 60fps 特效粒子预算（15只丧尸同屏或低画质时自动收紧并发节点）
const MAX_FX_NORMAL := 48
const MAX_FX_CROWD := 22
var _active_fx := 0

# V4.0 真实开源像素特效精灵表（来源：patch-gg/pixelfx，MIT，见 CREDITS.md）
const VFX_SHEETS := {
	"big_explosion": {"path": "res://assets/vfx/big_explosion.png", "fw": 180, "fh": 150, "cols": 5, "frames": 20, "px": 90, "py": 131, "fps": 22.0},
	"small_explosion": {"path": "res://assets/vfx/small_explosion.png", "fw": 150, "fh": 120, "cols": 5, "frames": 20, "px": 75, "py": 98, "fps": 24.0},
	"flame_pillar": {"path": "res://assets/vfx/flame_pillar.png", "fw": 92, "fh": 128, "cols": 5, "frames": 20, "px": 46, "py": 116, "fps": 22.0},
	"frost_nova": {"path": "res://assets/vfx/frost_nova.png", "fw": 144, "fh": 96, "cols": 5, "frames": 20, "px": 72, "py": 75, "fps": 22.0},
	"crit_hit": {"path": "res://assets/vfx/crit_hit.png", "fw": 108, "fh": 68, "cols": 5, "frames": 17, "px": 42, "py": 53, "fps": 26.0},
	"ground_slam": {"path": "res://assets/vfx/ground_slam.png", "fw": 144, "fh": 104, "cols": 5, "frames": 20, "px": 72, "py": 82, "fps": 24.0},
	"hit_spark": {"path": "res://assets/vfx/hit_spark.png", "fw": 68, "fh": 40, "cols": 5, "frames": 10, "px": 22, "py": 32, "fps": 26.0},
	"parry": {"path": "res://assets/vfx/parry.png", "fw": 100, "fh": 56, "cols": 5, "frames": 19, "px": 50, "py": 48, "fps": 26.0},
	"lightning_strike": {"path": "res://assets/vfx/lightning_strike.png", "fw": 120, "fh": 132, "cols": 5, "frames": 20, "px": 60, "py": 114, "fps": 24.0},
	"heavy_cleave": {"path": "res://assets/vfx/heavy_cleave.png", "fw": 104, "fh": 58, "cols": 5, "frames": 20, "px": 34, "py": 48, "fps": 28.0},
	"sword_slash": {"path": "res://assets/vfx/sword_slash.png", "fw": 68, "fh": 52, "cols": 5, "frames": 15, "px": 22, "py": 46, "fps": 28.0},
	"uppercut": {"path": "res://assets/vfx/uppercut.png", "fw": 66, "fh": 64, "cols": 5, "frames": 16, "px": 24, "py": 55, "fps": 26.0},
	"quake": {"path": "res://assets/vfx/quake.png", "fw": 144, "fh": 52, "cols": 5, "frames": 20, "px": 72, "py": 44, "fps": 22.0},
	"spore_burst": {"path": "res://assets/vfx/spore_burst.png", "fw": 106, "fh": 66, "cols": 5, "frames": 20, "px": 53, "py": 59, "fps": 22.0},
	"tornado": {"path": "res://assets/vfx/tornado.png", "fw": 98, "fh": 84, "cols": 5, "frames": 20, "px": 49, "py": 76, "fps": 22.0},
}
const ELEMENT_VFX_MAP := {
	"metal": "parry",
	"wood": "spore_burst",
	"water": "frost_nova",
	"fire": "flame_pillar",
	"earth": "quake",
	"wind": "tornado",
	"thunder": "lightning_strike",
}
var _vfx_cache: Dictionary = {}


func _get_vfx_tex(key: String) -> Texture2D:
	if _vfx_cache.has(key):
		return _vfx_cache[key] as Texture2D
	if not VFX_SHEETS.has(key):
		return null
	var p: String = String(VFX_SHEETS[key]["path"])
	if not ResourceLoader.exists(p):
		return null
	var tex := load(p) as Texture2D
	_vfx_cache[key] = tex
	return tex


func play_sheet(key: String, pos: Vector2, facing: int = 1, tint: Color = Color.WHITE, scale_mul: float = 1.0, z_idx: int = 56) -> bool:
	var w := _world()
	if w == null or not VFX_SHEETS.has(key):
		return false
	var tex := _get_vfx_tex(key)
	if tex == null:
		return false
	var spec: Dictionary = VFX_SHEETS[key]
	var fx := SpriteSheetFx.new()
	fx.tex = tex
	fx.fw = int(spec["fw"])
	fx.fh = int(spec["fh"])
	fx.cols = int(spec["cols"])
	fx.frames = int(spec["frames"])
	fx.pivot = Vector2(float(spec["px"]), float(spec["py"]))
	fx.fps = float(spec["fps"])
	fx.facing = 1 if facing >= 0 else -1
	fx.scale = Vector2(scale_mul, scale_mul)
	fx.modulate = tint
	fx.global_position = pos
	fx.z_index = z_idx
	w.add_child(fx)
	_track_fx(fx)
	return true


func element_vfx(el: String, pos: Vector2, facing: int = 1, scale_mul: float = 0.85) -> void:
	if _active_fx >= _fx_budget() + 4:
		return
	var key := String(ELEMENT_VFX_MAP.get(el, ""))
	if key != "":
		play_sheet(key, pos, facing, Color.WHITE, scale_mul, 55)


class SpriteSheetFx extends Node2D:
	var tex: Texture2D = null
	var fw := 64
	var fh := 64
	var cols := 5
	var frames := 12
	var pivot := Vector2(32, 32)
	var fps := 22.0
	var facing := 1
	var _t := 0.0

	func _ready() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func _process(delta: float) -> void:
		_t += delta
		var idx := int(_t * fps)
		if idx >= frames:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		if tex == null:
			return
		var idx := clampi(int(_t * fps), 0, frames - 1)
		var c := idx % cols
		var r := idx / cols
		var src := Rect2(float(c * fw), float(r * fh), float(fw), float(fh))
		if facing < 0:
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(-1.0, 1.0))
		var dst := Rect2(-pivot, Vector2(float(fw), float(fh)))
		draw_texture_rect_region(tex, dst, src)



func _fx_budget() -> int:
	var low := String(GameProfile.setting("quality", "high")) == "low"
	var zcount := get_tree().get_nodes_in_group("zombies").size() if is_inside_tree() else 0
	return MAX_FX_CROWD if (low or zcount >= 12) else MAX_FX_NORMAL


func _track_fx(n: Node) -> void:
	_active_fx += 1
	n.tree_exiting.connect(func() -> void: _active_fx = maxi(_active_fx - 1, 0), CONNECT_ONE_SHOT)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ui = CanvasLayer.new()
	_ui.layer = 40
	add_child(_ui)
	call_deferred("_connect_combat_bus")


func _connect_combat_bus() -> void:
	var bus := PresentationPort.bus(self)
	if bus == null:
		return
	if bus.has_signal("shot_fired") and not bus.shot_fired.is_connected(_on_bus_shot_fired):
		bus.shot_fired.connect(_on_bus_shot_fired)
	if bus.has_signal("counter") and not bus.counter.is_connected(_on_bus_counter):
		bus.counter.connect(_on_bus_counter)
	if bus.has_signal("boss_enter") and not bus.boss_enter.is_connected(_on_bus_boss_enter):
		bus.boss_enter.connect(_on_bus_boss_enter)
	if bus.has_signal("boss_charge") and not bus.boss_charge.is_connected(_on_bus_boss_charge):
		bus.boss_charge.connect(_on_bus_boss_charge)


func _on_bus_shot_fired(weapon_id: String, muzzle_pos: Vector2, dir: int) -> void:
	if weapon_id == "fist" or _active_fx >= _fx_budget():
		return
	play_sheet("hit_spark", muzzle_pos + Vector2(dir * 6, 0), dir, Color(1.0, 0.92, 0.55), 0.55, 53)


func _on_bus_counter(pos: Vector2, _attacker: Node, _target: Node) -> void:
	play_sheet("parry", pos, 1, Color(0.35, 0.95, 1.0), 0.95, 58)
	hitstop(0.06)
	shake(5.5, 0.16)


func _on_bus_boss_enter(_boss_id: String, _boss_name: String) -> void:
	camera_punch(0.14, 0.45)
	shake(5.0, 0.25)


func _on_bus_boss_charge(pos: Vector2, style: String) -> void:
	if _active_fx >= _fx_budget():
		return
	play_sheet("ground_slam" if style == "slam" else "crit_hit", pos, 1, Color(1.0, 0.35, 0.25), 0.72, 54)


func _world() -> Node:
	return get_tree().current_scene


# ---------------- 命中火花 ----------------
func spark(pos: Vector2, big: bool = false, col: Color = Color(1.0, 0.92, 0.35)) -> void:
	var w := _world()
	if w == null:
		return
	var sheet_ok := play_sheet("crit_hit" if big else "hit_spark", pos, 1 if randf() < 0.5 else -1, Color.WHITE.lerp(col, 0.35), 0.78 if big else 0.75, 52)
	if not sheet_ok:
		var s := Spark.new()
		s.big = big
		s.col = col
		s.global_position = pos
		s.z_index = 50
		w.add_child(s)
		_track_fx(s)
	# 飞散的小碎块（超出并发预算时自动减半/跳过，防止手机掉帧）
	var budget := _fx_budget()
	var debris_n := (10 if big else 6) if _active_fx < budget else (3 if big else 0)
	for i in debris_n:
		var d := ColorRect.new()
		d.size = Vector2(3, 3) if not big else Vector2(4, 4)
		d.color = col if i % 2 == 0 else Color.WHITE
		d.position = pos - d.size / 2.0
		d.z_index = 50
		w.add_child(d)
		_track_fx(d)
		var ang := randf() * TAU
		var dist := randf_range(14.0, 30.0) * (1.6 if big else 1.0)
		var tw := d.create_tween().set_parallel(true)
		tw.tween_property(d, "position", d.position + Vector2(cos(ang), sin(ang) - 0.4) * dist, 0.28).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(d, "modulate:a", 0.0, 0.28)
		tw.chain().tween_callback(d.queue_free)


# ---------------- 伤害数字 ----------------
func number(pos: Vector2, value: int, crit: bool = false, col: Color = Color(1.0, 0.95, 0.3)) -> void:
	if not bool(GameProfile.setting("damage_numbers", true)):
		return
	var w := _world()
	if w == null or value <= 0:
		return
	if not crit and _active_fx >= _fx_budget() + 12:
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
	_track_fx(l)
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector2(1.35, 1.35), 0.08)
	tw.tween_property(l, "scale", Vector2(1.0, 1.0), 0.08)
	tw.parallel().tween_property(l, "position:y", l.position.y - 22.0, 0.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.tween_property(l, "modulate:a", 0.0, 0.25)
	tw.tween_callback(l.queue_free)


# ---------------- 震屏 / 顿帧 ----------------
func shake(amount: float = 4.0, dur: float = 0.18) -> void:
	if not bool(GameProfile.setting("screen_shake", true)):
		return
	_shake_amt = maxf(_shake_amt, amount)
	_shake_time = maxf(_shake_time, dur)


# V4.0 镜头动态冲击微缩放（觉醒/重击终结时推进再弹回，不改变原有像素比例）
func camera_punch(zoom_add: float = 0.22, dur: float = 0.40) -> void:
	var cam := get_viewport().get_camera_2d() if is_inside_tree() else null
	if cam == null:
		return
	var base_z := Vector2(2.5, 2.5)
	var tw := cam.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(cam, "zoom", base_z + Vector2(zoom_add, zoom_add), dur * 0.28).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(cam, "zoom", base_z, dur * 0.72).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_QUAD)


func hitstop(dur: float = 0.05) -> void:
	if get_tree().paused or not bool(GameProfile.setting("hitstop", true)):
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
	var crit := dmg >= 6 or (melee and kill)
	# V4.0 DNF 风格打击声：暴击/重击叠加金属脆裂低频重拳，近战带破风斩击
	if crit:
		PresentationPort.play_sound("crit_hit", -1.0, 0.08)
	elif melee:
		PresentationPort.play_sound("kick" if heavy else "punch", -2.0)
		PresentationPort.play_sound("slash_light", -6.0, 0.12)
	else:
		PresentationPort.play_sound("hit_flesh", -6.0)
	if kill:
		PresentationPort.play_sound_any("zombie_die", 2, -4.0)
	spark(pos, heavy, Color(1.0, 0.45, 0.18) if crit else Color(1.0, 0.92, 0.35))
	if melee or crit:
		slash(pos, 1 if randf() < 0.5 else -1, Color(1.0, 0.38, 0.15) if crit else Color(1.0, 0.9, 0.35), crit)
	if kill and heavy:
		shockwave(pos + Vector2(0, 14), 48.0, Color(1.0, 0.72, 0.25))
		distortion_ring(pos, 0.26, 0.32)
		ground_decal(pos + Vector2(0, 18), "scorch")
	if crit and (kill or dmg >= 8):
		impact_frame(0.05)
	number(pos + Vector2(0, -16), dmg, crit)
	if melee:
		shake(6.5 if crit else (4.5 if heavy else 2.5), 0.16 if crit else (0.12 if heavy else 0.08))
		hitstop(0.075 if crit else (0.055 if heavy else 0.035))
		_add_combo()
	else:
		# V3.2 子弹命中也算连击（时间窗口短一点）
		_add_combo(0.9)
		if crit or kill:
			shake(3.0 if crit else 2.0, 0.09)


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
	PresentationPort.play_sound("ui_ok", -4.0)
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
	PresentationPort.play_sound("explosion" if radius >= 60.0 else "explosion_small", 0.0, 0.1)
	PresentationPort.vibrate(60)
	var w := _world()
	if w == null:
		return
	var exp_scale := clampf(radius / 72.0, 0.75, 1.65)
	if not play_sheet("big_explosion" if radius >= 60.0 else "small_explosion", pos + Vector2(0, 18), 1, Color.WHITE, exp_scale, 54):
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
	PresentationPort.play_sound("zap", -6.0)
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
	PresentationPort.play_sound("laser", -3.0)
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


# ---------------- V4.0 DNF 风格战斗特效 + 觉醒大招演出 ----------------
func slash(pos: Vector2, facing: int = 1, col: Color = Color(1.0, 0.85, 0.25), big: bool = false) -> void:
	var w := _world()
	if w == null:
		return
	if not big and _active_fx >= _fx_budget():
		return
	if not play_sheet("heavy_cleave" if big else "sword_slash", pos + Vector2(0, 14), facing, Color.WHITE.lerp(col, 0.42), 1.05 if big else 0.92, 56):
		var sl := SlashArc.new()
		sl.global_position = pos
		sl.facing = 1 if facing >= 0 else -1
		sl.col = col
		sl.big = big
		sl.z_index = 56
		w.add_child(sl)
		_track_fx(sl)


func shockwave(pos: Vector2, radius: float = 90.0, col: Color = Color(1.0, 0.8, 0.25)) -> void:
	var w := _world()
	if w == null:
		return
	var sw_scale := clampf(radius / 75.0, 0.7, 1.55)
	if not play_sheet("ground_slam", pos + Vector2(0, 10), 1, Color.WHITE.lerp(col, 0.3), sw_scale, 49):
		var sw := ShockRing.new()
		sw.global_position = pos
		sw.max_radius = radius
		sw.col = col
		sw.z_index = 48
		w.add_child(sw)
		_track_fx(sw)


func pillar(pos: Vector2, col: Color = Color(1.0, 0.78, 0.2), width: float = 64.0) -> void:
	var w := _world()
	if w == null:
		return
	var pl_scale := clampf(width / 52.0, 0.9, 1.7)
	if not play_sheet("flame_pillar", pos + Vector2(0, 18), 1, Color.WHITE.lerp(col, 0.35), pl_scale, 55):
		var pl := AwakeningPillar.new()
		pl.global_position = pos
		pl.col = col
		pl.beam_width = width
		pl.z_index = 54
		w.add_child(pl)
		_track_fx(pl)


func afterimage(target: Node2D, col: Color = Color(0.4, 0.85, 1.0, 0.65)) -> void:
	var w := _world()
	if w == null or not is_instance_valid(target):
		return
	if _active_fx >= _fx_budget() + 8:
		return
	var spr := target.get_node_or_null("Sprite2D") as Sprite2D
	if spr == null or spr.texture == null:
		return
	var ghost := Sprite2D.new()
	ghost.texture = spr.texture
	ghost.flip_h = spr.flip_h
	ghost.scale = spr.global_scale
	ghost.global_position = spr.global_position
	ghost.modulate = col
	ghost.z_index = 35
	w.add_child(ghost)
	_track_fx(ghost)
	var tw := ghost.create_tween()
	tw.tween_property(ghost, "modulate:a", 0.0, 0.22)
	tw.tween_callback(ghost.queue_free)


func flash_screen(col: Color = Color(1.0, 0.96, 0.85, 0.45), dur: float = 0.22) -> void:
	if _ui == null:
		return
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.color = col
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(rect)
	var tw := rect.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(rect, "modulate:a", 0.0, dur)
	tw.tween_callback(rect.queue_free)


# DNF 经典觉醒特写 Cut-In：斜切暗黑能量条 + 速度线 + 放大角色立绘滑入 + 觉醒奥义名
func awakening_cutin(title: String, subtitle: String, col: Color, portrait_path: String = "") -> void:
	PresentationPort.play_sound("awakening_cutin", 2.0, 0.03)
	PresentationPort.vibrate(110)
	hitstop(0.16)
	shake(10.0, 0.35)
	flash_screen(Color(col.r, col.g, col.b, 0.38), 0.25)
	if _ui == null:
		return
	var vs := get_viewport().get_visible_rect().size
	var root_ctrl := Control.new()
	root_ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(root_ctrl)

	# 全屏压暗遮罩
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.02, 0.06, 0.62)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ctrl.add_child(dim)

	# 中央斜切能量带（DNF 觉醒立绘底条）
	var band_y := vs.y * 0.26
	var band_h := vs.y * 0.42
	var band := Polygon2D.new()
	band.polygon = PackedVector2Array([
		Vector2(-60, band_y + 28),
		Vector2(vs.x + 60, band_y - 28),
		Vector2(vs.x + 60, band_y + band_h - 28),
		Vector2(-60, band_y + band_h + 28),
	])
	band.color = Color(0.04, 0.04, 0.10, 0.94)
	root_ctrl.add_child(band)

	# 上下亮色霓虹镶边
	for off in [0.0, band_h - 8.0]:
		var edge := Polygon2D.new()
		edge.polygon = PackedVector2Array([
			Vector2(-60, band_y + off + 28),
			Vector2(vs.x + 60, band_y + off - 28),
			Vector2(vs.x + 60, band_y + off - 20),
			Vector2(-60, band_y + off + 36),
		])
		edge.color = col
		root_ctrl.add_child(edge)

	# 高速漫画速度线
	for i in 10:
		var sl := ColorRect.new()
		sl.color = Color(col.r, col.g, col.b, randf_range(0.25, 0.65))
		sl.size = Vector2(randf_range(160, 420), randf_range(3, 8))
		sl.position = Vector2(randf_range(0, vs.x), band_y + randf_range(10, band_h - 16))
		sl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root_ctrl.add_child(sl)

	# 左侧角色放大立绘滑入
	if portrait_path != "" and ResourceLoader.exists(portrait_path):
		var tex := load(portrait_path) as Texture2D
		if tex != null:
			var tr := TextureRect.new()
			tr.texture = tex
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			tr.size = Vector2(260, 260)
			tr.position = Vector2(-280, band_y + 12)
			tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			root_ctrl.add_child(tr)
			var tw_p := tr.create_tween()
			tw_p.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
			tw_p.tween_property(tr, "position:x", 90.0, 0.18).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)

	# 右侧巨大觉醒奥义名 + 英文副标
	var sub_lbl := Label.new()
	sub_lbl.text = subtitle
	sub_lbl.position = Vector2(vs.x + 80, band_y + 44)
	sub_lbl.size = Vector2(760, 42)
	sub_lbl.add_theme_font_size_override("font_size", 24)
	sub_lbl.add_theme_color_override("font_color", col)
	sub_lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	sub_lbl.add_theme_constant_override("outline_size", 6)
	sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ctrl.add_child(sub_lbl)

	var main_lbl := Label.new()
	main_lbl.text = title
	main_lbl.position = Vector2(vs.x + 120, band_y + 94)
	main_lbl.size = Vector2(820, 110)
	main_lbl.add_theme_font_size_override("font_size", 64)
	main_lbl.add_theme_color_override("font_color", Color.WHITE)
	main_lbl.add_theme_color_override("font_outline_color", Color(col.r * 0.45, col.g * 0.45, col.b * 0.45, 1.0))
	main_lbl.add_theme_constant_override("outline_size", 14)
	main_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ctrl.add_child(main_lbl)

	var tw_t := root_ctrl.create_tween().set_parallel(true)
	tw_t.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw_t.tween_property(sub_lbl, "position:x", 380.0, 0.16).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw_t.tween_property(main_lbl, "position:x", 370.0, 0.18).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw_t.chain().tween_interval(0.55)
	tw_t.tween_property(root_ctrl, "modulate:a", 0.0, 0.22)
	tw_t.tween_callback(root_ctrl.queue_free)


class SlashArc extends Node2D:
	var facing := 1
	var col := Color(1.0, 0.85, 0.25)
	var big := false
	var _t := 0.0
	var _ang := 0.0
	const LIFE := 0.20

	func _ready() -> void:
		_ang = randf_range(-0.45, 0.45)

	func _process(delta: float) -> void:
		_t += delta
		if _t >= LIFE:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var k := _t / LIFE
		var a := 1.0 - k * k
		var r := (46.0 if big else 26.0) * (0.75 + k * 0.55)
		var w := (12.0 if big else 6.5) * (1.0 - k * 0.7)
		var start_a := (-0.95 if facing > 0 else PI - 0.95) + _ang
		var end_a := (0.95 if facing > 0 else PI + 0.95) + _ang
		draw_arc(Vector2.ZERO, r, start_a, end_a, 18, Color(0, 0, 0, a * 0.8), w + 5.0)
		draw_arc(Vector2.ZERO, r, start_a, end_a, 18, Color(col.r, col.g, col.b, a), w)
		draw_arc(Vector2.ZERO, r * 0.94, start_a + 0.15, end_a - 0.15, 14, Color(1, 1, 1, a), w * 0.45)


class ShockRing extends Node2D:
	var max_radius := 90.0
	var col := Color(1.0, 0.8, 0.25)
	var _t := 0.0
	const LIFE := 0.34

	func _process(delta: float) -> void:
		_t += delta
		if _t >= LIFE:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var k := _t / LIFE
		var a := 1.0 - k
		var r := max_radius * (0.2 + k * 0.95)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.32))
		draw_arc(Vector2.ZERO, r, 0, TAU, 36, Color(0, 0, 0, a * 0.6), 9.0 * a + 2.0)
		draw_arc(Vector2.ZERO, r, 0, TAU, 36, Color(col.r, col.g, col.b, a * 0.95), 6.0 * a + 1.5)
		draw_arc(Vector2.ZERO, r * 0.72, 0, TAU, 28, Color(1, 1, 1, a * 0.8), 2.5 * a + 1.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


class AwakeningPillar extends Node2D:
	var col := Color(1.0, 0.78, 0.2)
	var beam_width := 64.0
	var _t := 0.0
	const LIFE := 0.55

	func _process(delta: float) -> void:
		_t += delta
		if _t >= LIFE:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var k := _t / LIFE
		var a := 1.0 - k * k
		var w := beam_width * (1.25 - k * 0.65)
		draw_rect(Rect2(-w * 0.75, -520.0, w * 1.5, 540.0), Color(col.r, col.g, col.b, a * 0.35))
		draw_rect(Rect2(-w * 0.45, -520.0, w * 0.9, 540.0), Color(col.r, col.g, col.b, a * 0.85))
		draw_rect(Rect2(-w * 0.20, -520.0, w * 0.4, 540.0), Color(1, 1, 1, a))


# ---------------- V4.2 高清打击特效：破招黑白闪帧 / 屏幕冲击波扭曲 / 持久地面残留 ----------------
const SHOCKWAVE_SHADER := preload("res://assets/shaders/shockwave.gdshader")
var _impact_rect: ColorRect = null


func impact_frame(dur: float = 0.055) -> void:
	if not bool(GameProfile.setting("impact_frames", true)) or _ui == null:
		return
	if _impact_rect == null or not is_instance_valid(_impact_rect):
		_impact_rect = ColorRect.new()
		_impact_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		_impact_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ui.add_child(_impact_rect)
	_impact_rect.visible = true
	_impact_rect.color = Color(1.0, 0.96, 0.82, 0.42)
	var tw := _impact_rect.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(_impact_rect, "color", Color(0.05, 0.05, 0.08, 0.48), dur * 0.45)
	tw.tween_property(_impact_rect, "color", Color(1.0, 1.0, 1.0, 0.0), dur * 0.55)
	tw.tween_callback(func() -> void:
		if _impact_rect and is_instance_valid(_impact_rect):
			_impact_rect.visible = false)


func distortion_ring(world_pos: Vector2, max_radius: float = 0.28, dur: float = 0.34) -> void:
	if String(GameProfile.setting("quality", "high")) == "low" or _ui == null or not is_inside_tree():
		return
	var vrect := get_viewport().get_visible_rect().size
	if vrect.x <= 1.0 or vrect.y <= 1.0:
		return
	var screen_p := get_viewport().get_canvas_transform() * world_pos
	var uv := Vector2(clampf(screen_p.x / vrect.x, 0.05, 0.95), clampf(screen_p.y / vrect.y, 0.05, 0.95))
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sm := ShaderMaterial.new()
	sm.shader = SHOCKWAVE_SHADER
	sm.set_shader_parameter("center", uv)
	sm.set_shader_parameter("radius", 0.01)
	sm.set_shader_parameter("force", 0.042)
	sm.set_shader_parameter("aspect", vrect.x / vrect.y)
	rect.material = sm
	_ui.add_child(rect)
	var tw := rect.create_tween().set_parallel(true)
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_method(func(r: float) -> void: sm.set_shader_parameter("radius", r), 0.01, max_radius, dur).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_method(func(f: float) -> void: sm.set_shader_parameter("force", f), 0.045, 0.0, dur)
	tw.chain().tween_callback(rect.queue_free)


func ground_decal(pos: Vector2, kind: String = "crack") -> void:
	var w := _world()
	if w == null or _active_fx >= _fx_budget() + 8:
		return
	var d := GroundDecal.new()
	d.kind = kind
	d.global_position = pos
	d.z_index = -1
	w.add_child(d)
	_track_fx(d)


class GroundDecal extends Node2D:
	var kind := "crack"
	var _t := 0.0
	const LIFE := 9.0

	func _process(delta: float) -> void:
		_t += delta
		if _t >= LIFE:
			queue_free()
			return
		if _t > LIFE - 2.0:
			modulate.a = clampf((LIFE - _t) / 2.0, 0.0, 1.0)

	func _draw() -> void:
		if kind == "scorch":
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.42))
			draw_circle(Vector2.ZERO, 20.0, Color(0.06, 0.05, 0.05, 0.52))
			draw_circle(Vector2.ZERO, 11.0, Color(0.18, 0.08, 0.04, 0.45))
		elif kind == "frost":
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.42))
			draw_circle(Vector2.ZERO, 22.0, Color(0.55, 0.88, 1.0, 0.45))
		else:
			draw_line(Vector2(-16, 0), Vector2(16, 2), Color(0.08, 0.06, 0.06, 0.72), 2.0)
			draw_line(Vector2(-6, -5), Vector2(8, 5), Color(0.08, 0.06, 0.06, 0.65), 1.5)
			draw_line(Vector2(2, -4), Vector2(-9, 6), Color(0.08, 0.06, 0.06, 0.65), 1.5)
