class_name Weather
extends CanvasLayer
# V3.1 天气 + 整体调色（去塑料感）
# - 雨：斜线雨丝 + 地面水花，风越大越斜
# - 风：阵风时落叶 / 报纸横飞，人和丧尸都会被往一边推
# - 雷：先在地上出红色预警圈，约 1 秒后落雷——圈里的人和丧尸都挨劈（丧尸被劈焦，玩家掉血）
# - 雾：贴地流动的雾
# - 夜：整体压暗偏蓝，雷闪时一下照亮
# - 调色：每关一套色调 + 色阶抖动 + 颗粒 + 暗角，见 assets/shaders/grade.gdshader
#
# 天气和色调都是数据表（PRESETS / GRADES），关卡在 level_config.gd 里写 "weather": "storm" 就行；
# DLC 可以调用 Weather.register_preset() / register_grade() 加新天气，不用改这里的代码。
# 只画在游戏画面上（layer 1），血条和按键（HUD layer 2、触屏 layer 3）不受影响。

const GRADE_SHADER := preload("res://assets/shaders/grade.gdshader")
const FOG_SHADER := preload("res://assets/shaders/fog.gdshader")

# 天气预设：rain 雨丝数量 / wind 风力(-1~1，正=往右吹) / gusts 是否有阵风 / debris 飞舞杂物数量
# lightning [最短, 最长] 落雷间隔秒 / fog 雾浓度 / darkness 夜晚压暗 / grade 色调名
static var PRESETS := {
	"clear": {"grade": "street"},
	"dusk_wind": {"wind": 0.6, "gusts": true, "debris": 22, "grade": "dusk"},
	"rain": {"rain": 170, "wind": 0.25, "debris": 0, "grade": "rain", "darkness": 0.12},
	"storm": {"rain": 280, "wind": 0.7, "gusts": true, "debris": 10, "lightning": [5.0, 9.0], "grade": "storm", "darkness": 0.3},
	"neon_rain": {"rain": 150, "wind": -0.2, "grade": "night", "darkness": 0.38},
	"toxic_fog": {"fog": 0.6, "wind": 0.15, "debris": 6, "lightning": [8.0, 14.0], "grade": "toxic", "darkness": 0.3},
	"fog": {"fog": 0.5, "wind": 0.1, "grade": "rain", "darkness": 0.1},
	# V4.0 热血足球式强互动天气：暴雪冰面（打滑+冰雹冰冻）、烈风龙卷（龙卷风卷飞丧尸与主角）
	"blizzard": {"rain": 160, "wind": 0.65, "gusts": true, "ice_floor": true, "hail": [4.5, 8.0], "grade": "rain", "darkness": 0.18, "element": "water", "label": "暴雪冰面 · 水元素"},
	"tornado": {"wind": 0.85, "gusts": true, "debris": 26, "tornado": true, "grade": "dusk", "darkness": 0.15, "element": "wind", "label": "热血龙卷风 · 风元素"},
	# V4.0 七大元素完整天灾天气：地震(土)、烈日火雨(火)、陨铁风暴(金)、孢子狂风(木)
	"quake": {"wind": 0.15, "debris": 16, "quake": [6.0, 9.5], "grade": "dusk", "darkness": 0.14, "element": "earth", "label": "大地地震 · 土元素（跳起躲震波）"},
	"heatwave": {"wind": 0.35, "debris": 18, "fireball": [4.5, 7.5], "grade": "dusk", "darkness": 0.05, "element": "fire", "label": "烈日火雨 · 火元素"},
	"meteor_iron": {"wind": 0.45, "debris": 14, "meteor": [5.0, 8.5], "grade": "storm", "darkness": 0.22, "element": "metal", "label": "陨铁风暴 · 金元素"},
	"pollen_gale": {"wind": 0.55, "gusts": true, "debris": 28, "vine_burst": [5.5, 9.0], "grade": "street", "darkness": 0.06, "element": "wood", "label": "疾风孢子 · 木元素"},
}

# 色调：tint 亮部染色 / shadow 暗部偏色 / sat 饱和度 / con 对比度
static var GRADES := {
	"street": {"tint": Color(1.0, 0.93, 0.82), "shadow": Color(0.14, 0.09, 0.16), "sat": 0.85, "con": 1.15},
	"dusk": {"tint": Color(1.0, 0.82, 0.62), "shadow": Color(0.2, 0.08, 0.18), "sat": 0.9, "con": 1.2},
	"rain": {"tint": Color(0.82, 0.9, 0.98), "shadow": Color(0.06, 0.08, 0.14), "sat": 0.7, "con": 1.12},
	"storm": {"tint": Color(0.78, 0.84, 0.95), "shadow": Color(0.05, 0.05, 0.12), "sat": 0.62, "con": 1.25},
	"night": {"tint": Color(0.75, 0.8, 1.0), "shadow": Color(0.08, 0.03, 0.16), "sat": 1.0, "con": 1.2},
	"toxic": {"tint": Color(0.85, 0.95, 0.72), "shadow": Color(0.06, 0.1, 0.06), "sat": 0.7, "con": 1.2},
}

const STRIKE_WARN := 1.0        # 落雷预警时间
const STRIKE_RADIUS := 34.0     # 落雷范围（世界坐标，水平）
const STRIKE_PLAYER_DMG := 12
const STRIKE_ZOMBIE_DMG := 10
const MAX_SPLASHES := 48
const PERF_ZOMBIE_THRESHOLD := 12
static var DEBRIS_POLY_1 := PackedVector2Array([Vector2(-6, 0), Vector2(0, -4), Vector2(6, 0), Vector2(0, 4)])
static var DEBRIS_POLY_2 := PackedVector2Array([Vector2(-5, 0), Vector2(0, -3), Vector2(5, 0), Vector2(0, 3)])

var preset_name := "clear"
var cfg: Dictionary = {}
var ground_y := 490.0           # 世界坐标里的地面线（脚底）

var _grade: ColorRect
var _fog: ColorRect
var _drawer: Node2D
var _drops: Array = []          # [pos(Vector2 屏幕), speed, len]
var _splashes: Array = []       # [pos, t]
var _debris: Array = []         # [pos, vel, rot, kind, phase]
var _strikes: Array = []        # {x, t, hit}
var _bolts: Array = []          # {pts, t}
var _scorches: Array = []       # {x, t}
var _flash := 0.0
var _lightning_timer := 6.0
var _gust := 0.0
var _gust_timer := 6.0
var _gust_left := 0.0
# V4.0 手机 60fps 自适应 LOD（1.0 = 全量，0.5 = 15只丧尸/高负载降载）
var _perf_scale := 1.0
var _rain_pts := PackedVector2Array()
# V4.0 热血足球互动天气状态：冰雹计时 & 移动龙卷风柱
var _hail_timer := 4.0
var _tornado_x := 320.0
var _tornado_dir := 1.0
var _quake_timer := 5.0
var _fire_timer := 4.5
var _meteor_timer := 5.0
var _vine_timer := 5.5
var _event_cd := 0.0


# 返回当前天气自然赋予战场的七大元素（金/木/水/火/土/风/雷）
func ambient_element() -> String:
	var explicit := String(cfg.get("element", ""))
	if explicit != "":
		return explicit
	match preset_name:
		"storm", "subway_flicker":
			return "thunder"
		"rain", "neon_rain", "harbor_gale":
			return "water"
		"dusk_wind":
			return "wind"
		"toxic_fog", "fog", "hospital_mist":
			return "wood"
	return ""


static func register_preset(name: String, data: Dictionary) -> void:
	PRESETS[name] = data


static func register_grade(name: String, data: Dictionary) -> void:
	GRADES[name] = data


func _ready() -> void:
	layer = 1
	_drawer = Node2D.new()
	_drawer.draw.connect(_on_draw)
	add_child(_drawer)
	_fog = ColorRect.new()
	_fog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fog.set_anchors_preset(Control.PRESET_FULL_RECT)
	var fm := ShaderMaterial.new()
	fm.shader = FOG_SHADER
	_fog.material = fm
	_fog.visible = false
	add_child(_fog)
	_grade = ColorRect.new()
	_grade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_grade.set_anchors_preset(Control.PRESET_FULL_RECT)
	var gm := ShaderMaterial.new()
	gm.shader = GRADE_SHADER
	_grade.material = gm
	add_child(_grade)
	if cfg.is_empty():
		set_weather(preset_name)


func set_weather(name: String) -> void:
	preset_name = name if PRESETS.has(name) else "clear"
	cfg = PRESETS[preset_name]
	var g: Dictionary = GRADES.get(String(cfg.get("grade", "street")), GRADES["street"])
	if _grade:
		var m := _grade.material as ShaderMaterial
		m.set_shader_parameter("tint", g["tint"])
		m.set_shader_parameter("shadow_tint", g["shadow"])
		m.set_shader_parameter("saturation", g["sat"])
		m.set_shader_parameter("contrast", g["con"])
		m.set_shader_parameter("darkness", float(cfg.get("darkness", 0.0)))
	if _fog:
		_fog.visible = float(cfg.get("fog", 0.0)) > 0.0
		(_fog.material as ShaderMaterial).set_shader_parameter("density", float(cfg.get("fog", 0.0)))
		(_fog.material as ShaderMaterial).set_shader_parameter("wind", 0.02 + absf(float(cfg.get("wind", 0.0))) * 0.05)
	# V3.5 环境声：下雨放雨声，有风放风声
	if int(cfg.get("rain", 0)) > 0:
		PresentationPort.play_ambient("rain")
	elif absf(float(cfg.get("wind", 0.0))) >= 0.3 or float(cfg.get("fog", 0.0)) > 0.0:
		PresentationPort.play_ambient("wind")
	else:
		PresentationPort.play_ambient("")
	var vs := _view_size()
	_drops.clear()
	for i in int(cfg.get("rain", 0)):
		_drops.append([Vector2(randf() * vs.x, randf() * vs.y), randf_range(900, 1300), randf_range(14, 26)])
	_debris.clear()
	for i in int(cfg.get("debris", 0)):
		_debris.append(_new_debris(vs, true))
	var lt: Array = cfg.get("lightning", [])
	_lightning_timer = randf_range(float(lt[0]), float(lt[1])) * 0.5 if lt.size() == 2 else 0.0
	_strikes.clear()
	_bolts.clear()
	_scorches.clear()
	apply_quality()
	var wlbl := String(cfg.get("label", ""))
	if wlbl != "" and is_inside_tree():
		var fx_w := PresentationPort.fx(self)
		if fx_w and fx_w.has_method("text"):
			var cam := get_viewport().get_camera_2d()
			var pos := cam.global_position + Vector2(0, -90) if cam else Vector2(640, 260)
			fx_w.text(pos, "天气：" + wlbl, Color(0.85, 0.95, 1.0))
	var bus := PresentationPort.bus(self)
	if bus:
		bus.weather_changed.emit(preset_name)


# V3.5 画质「低」：关掉全屏调色和雾（这两个最吃手机显卡），雨点减半
func apply_quality() -> void:
	var q := String(GameProfile.setting("quality", "high"))
	var low := q == "low"
	var med := q == "medium"
	if _grade:
		_grade.visible = not low
	if _fog:
		_fog.visible = (not low and not med) and float(cfg.get("fog", 0.0)) > 0.0
	if (low or med) and _drops.size() > 70:
		_drops.resize(_drops.size() / 2)


func _view_size() -> Vector2:
	if not is_inside_tree():
		return Vector2(1280, 720)
	return get_viewport().get_visible_rect().size


func _canvas_xf() -> Transform2D:
	return get_viewport().get_canvas_transform()


func _new_debris(vs: Vector2, anywhere: bool) -> Array:
	var w := float(cfg.get("wind", 0.5))
	var x := randf() * vs.x if anywhere else (-20.0 if w >= 0.0 else vs.x + 20.0)
	return [Vector2(x, randf_range(vs.y * 0.25, vs.y * 0.95)), Vector2(signf(w if w != 0.0 else 1.0) * randf_range(120, 260), randf_range(-20, 20)), randf() * TAU, randi() % 3, randf() * TAU]


func _update_perf_scale(delta: float) -> void:
	var zcount := get_tree().get_nodes_in_group("zombies").size()
	var low := String(GameProfile.setting("quality", "high")) == "low"
	var target := 0.55 if (low or zcount >= PERF_ZOMBIE_THRESHOLD or delta > 0.019) else 1.0
	_perf_scale = move_toward(_perf_scale, target, delta * 1.5)


func _process(delta: float) -> void:
	if get_tree().paused:
		return
	_update_perf_scale(delta)
	_event_cd = maxf(_event_cd - delta, 0.0)
	var vs := _view_size()
	var wind := float(cfg.get("wind", 0.0))
	# 阵风
	if bool(cfg.get("gusts", false)):
		_gust_timer -= delta
		if _gust_timer <= 0.0:
			_gust_left = randf_range(1.5, 2.5)
			_gust_timer = randf_range(7.0, 12.0)
		if _gust_left > 0.0:
			_gust_left -= delta
			_gust = move_toward(_gust, 1.0, delta * 2.0)
		else:
			_gust = move_toward(_gust, 0.0, delta)
		_push_actors(delta, signf(wind) * _gust * 38.0)
	var wind_now := wind * (1.0 + _gust * 1.5)
	# 雨（按 _perf_scale 仅更新活跃雨丝，原地压缩水花避免每帧闭包分配）
	var ground_screen := (_canvas_xf() * Vector2(0, ground_y)).y
	var active_drops := int(ceil(float(_drops.size()) * _perf_scale))
	var splash_cap := int(MAX_SPLASHES * _perf_scale)
	for idx in active_drops:
		var d: Array = _drops[idx]
		var p: Vector2 = d[0]
		p += Vector2(wind_now * 0.45, 1.0) * float(d[1]) * delta
		if p.y > ground_screen - 50.0 and randf() < 0.08 or p.y > vs.y:
			if p.y > ground_screen - 60.0 and _splashes.size() < splash_cap:
				_splashes.append([p, 0.0])
			p = Vector2(randf_range(-100, vs.x + 100), randf_range(-60, -10))
		if p.x > vs.x + 120:
			p.x -= vs.x + 200
		elif p.x < -120:
			p.x += vs.x + 200
		d[0] = p
	var sw := 0
	for si in _splashes.size():
		var sp: Array = _splashes[si]
		sp[1] = float(sp[1]) + delta
		if float(sp[1]) < 0.22:
			_splashes[sw] = sp
			sw += 1
	_splashes.resize(sw)
	# 杂物
	for i in _debris.size():
		var d: Array = _debris[i]
		var v: Vector2 = d[1]
		var spd := 1.0 + _gust * 2.0
		d[4] = float(d[4]) + delta * 4.0
		d[0] = Vector2(d[0]) + Vector2(v.x * spd, v.y + sin(float(d[4])) * 40.0) * delta
		d[2] = float(d[2]) + delta * 5.0 * spd
		var p: Vector2 = d[0]
		if p.x > vs.x + 40 or p.x < -40:
			_debris[i] = _new_debris(vs, false)
	# 落雷
	var lt: Array = cfg.get("lightning", [])
	if lt.size() == 2:
		_lightning_timer -= delta
		if _lightning_timer <= 0.0:
			_lightning_timer = randf_range(float(lt[0]), float(lt[1]))
			if randf() < 0.25:
				_flash = 0.45   # 远处闪电，只闪不劈
			else:
				strike_at(_pick_strike_x())
	var stw := 0
	for si in _strikes.size():
		var st: Dictionary = _strikes[si]
		st["t"] = float(st["t"]) + delta
		if not bool(st["hit"]) and float(st["t"]) >= STRIKE_WARN:
			st["hit"] = true
			_do_strike(float(st["x"]))
		if float(st["t"]) < STRIKE_WARN + 0.1:
			_strikes[stw] = st
			stw += 1
	_strikes.resize(stw)
	var bw := 0
	for bi in _bolts.size():
		var b: Dictionary = _bolts[bi]
		b["t"] = float(b["t"]) + delta
		if float(b["t"]) < 0.28:
			_bolts[bw] = b
			bw += 1
	_bolts.resize(bw)
	var scw := 0
	for sci in _scorches.size():
		var sc: Dictionary = _scorches[sci]
		sc["t"] = float(sc["t"]) + delta
		if float(sc["t"]) < 5.0:
			_scorches[scw] = sc
			scw += 1
	_scorches.resize(scw)
	# V4.0 热血足球式互动天气效果：冰面打滑 / 冰雹砸人 / 移动龙卷风卷飞
	if bool(cfg.get("ice_floor", false)):
		_apply_ice_slip(delta)
	var hail_cfg: Array = cfg.get("hail", [])
	if hail_cfg.size() == 2:
		_hail_timer -= delta
		if _hail_timer <= 0.0:
			_hail_timer = randf_range(float(hail_cfg[0]), float(hail_cfg[1]))
			_drop_hail(_pick_strike_x())
	if bool(cfg.get("tornado", false)):
		_tick_tornado(delta)
	var qcfg: Array = cfg.get("quake", [])
	if qcfg.size() == 2:
		_quake_timer -= delta
		if _quake_timer <= 0.0:
			_quake_timer = randf_range(float(qcfg[0]), float(qcfg[1]))
			_trigger_quake()
	var fcfg: Array = cfg.get("fireball", [])
	if fcfg.size() == 2:
		_fire_timer -= delta
		if _fire_timer <= 0.0:
			_fire_timer = randf_range(float(fcfg[0]), float(fcfg[1]))
			_drop_fireball(_pick_strike_x())
	var mcfg: Array = cfg.get("meteor", [])
	if mcfg.size() == 2:
		_meteor_timer -= delta
		if _meteor_timer <= 0.0:
			_meteor_timer = randf_range(float(mcfg[0]), float(mcfg[1]))
			_drop_meteor(_pick_strike_x())
	var vcfg: Array = cfg.get("vine_burst", [])
	if vcfg.size() == 2:
		_vine_timer -= delta
		if _vine_timer <= 0.0:
			_vine_timer = randf_range(float(vcfg[0]), float(vcfg[1]))
			_trigger_vine_burst(_pick_strike_x())
	_flash = maxf(_flash - delta * 3.0, 0.0)
	if _grade:
		(_grade.material as ShaderMaterial).set_shader_parameter("flash", _flash)
	_drawer.queue_redraw()


# 风把人和丧尸往一边推
func _push_actors(delta: float, px_per_sec: float) -> void:
	if absf(px_per_sec) < 1.0:
		return
	for grp in ["players", "zombies"]:
		for n in get_tree().get_nodes_in_group(grp):
			var a := n as Node2D
			if a and not a.is_queued_for_deletion() and not a.is_in_group("boss"):
				a.global_position.x += px_per_sec * delta


func _pick_strike_x() -> float:
	var pool: Array = []
	for n in get_tree().get_nodes_in_group("players"):
		if n is Node2D and not ("dead" in n and n.dead):
			pool.append(n)
	var zs := get_tree().get_nodes_in_group("zombies")
	if not zs.is_empty() and randf() < 0.6:
		pool = [zs[randi() % zs.size()]]
	if pool.is_empty():
		var c := _canvas_xf().affine_inverse() * (_view_size() / 2.0)
		return c.x + randf_range(-150, 150)
	var t: Node2D = pool[randi() % pool.size()]
	return t.global_position.x + randf_range(-40, 40)


# 外部也能调（Boss 招雷、DLC 关卡事件）
func strike_at(x: float) -> void:
	_strikes.append({"x": x, "t": 0.0, "hit": false})


func _do_strike(x: float) -> void:
	_flash = 0.9
	PresentationPort.play_sound("thunder", 2.0, 0.15)
	PresentationPort.vibrate(80)
	# 闪电折线：从画面顶端劈到地面
	var top := (_canvas_xf().affine_inverse() * Vector2(0, -20)).y
	var pts := PackedVector2Array()
	var y := top
	var cx := x + randf_range(-30, 30)
	while y < ground_y:
		pts.append(Vector2(cx, y))
		y += randf_range(14, 26)
		cx = lerpf(cx, x, 0.35) + randf_range(-12, 12)
	pts.append(Vector2(x, ground_y))
	_bolts.append({"pts": pts, "t": 0.0})
	_scorches.append({"x": x, "t": 0.0})
	var fx := PresentationPort.fx(self)
	if fx and fx.has_method("explosion"):
		fx.explosion(Vector2(x, ground_y - 6), 34.0)
		fx.shake(10.0, 0.3)
	# 伤害：人和丧尸都劈
	for n in get_tree().get_nodes_in_group("zombies"):
		var z := n as Node2D
		if z and not z.is_queued_for_deletion() and absf(z.global_position.x - x) < STRIKE_RADIUS and absf(z.global_position.y - ground_y) < 50.0:
			if "last_hit_kind" in z:
				z.last_hit_kind = "lightning"
			if z.has_method("take_damage"):
				z.take_damage(STRIKE_ZOMBIE_DMG)
			if is_instance_valid(z):
				z.modulate = Color(0.15, 0.15, 0.2)
				z.create_tween().tween_property(z, "modulate", Color.WHITE, 1.2)
	for n in get_tree().get_nodes_in_group("players"):
		var p := n as Node2D
		if p and absf(p.global_position.x - x) < STRIKE_RADIUS and absf(p.global_position.y - ground_y) < 50.0:
			if p.has_method("take_damage") and not ("dead" in p and p.dead):
				p.take_damage(STRIKE_PLAYER_DMG)
				if fx and fx.has_method("text"):
					fx.text(p.global_position + Vector2(0, -80), "被雷劈了!", Color(0.7, 0.85, 1.0))


func _on_draw() -> void:
	var xf := _canvas_xf()
	var zoom := xf.get_scale().x
	var ci := _drawer
	# 焦痕
	for sc in _scorches:
		var a := 1.0 - float(sc["t"]) / 5.0
		var c := xf * Vector2(float(sc["x"]), ground_y)
		ci.draw_set_transform(c, 0, Vector2(1, 0.3))
		ci.draw_circle(Vector2.ZERO, 22.0 * zoom, Color(0.05, 0.04, 0.03, 0.55 * a))
		ci.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	# 落雷预警圈
	for s in _strikes:
		if bool(s["hit"]):
			continue
		var k := float(s["t"]) / STRIKE_WARN
		var c := xf * Vector2(float(s["x"]), ground_y)
		var blink := 0.5 + 0.5 * sin(float(s["t"]) * (12.0 + k * 30.0))
		ci.draw_set_transform(c, 0, Vector2(1, 0.32))
		ci.draw_circle(Vector2.ZERO, STRIKE_RADIUS * zoom, Color(1.0, 0.15, 0.1, 0.18 + 0.25 * blink))
		ci.draw_arc(Vector2.ZERO, STRIKE_RADIUS * zoom, 0, TAU, 32, Color(1.0, 0.85, 0.2, 0.6 + 0.4 * blink), 3.0)
		ci.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
		ci.draw_line(Vector2(c.x, 0), c, Color(0.8, 0.9, 1.0, 0.08 + 0.15 * k * blink), 2.0 + 4.0 * k)
	# 雨丝（合批为单次 draw_multiline，手机雷雨下显著降低 Draw Call）
	var wind_now := float(cfg.get("wind", 0.0)) * (1.0 + _gust * 1.5)
	var dir := Vector2(wind_now * 0.45, 1.0).normalized()
	var draw_n := int(ceil(float(_drops.size()) * _perf_scale))
	if draw_n > 0:
		_rain_pts.resize(draw_n * 2)
		for i in draw_n:
			var d: Array = _drops[i]
			var p: Vector2 = d[0]
			_rain_pts[i * 2] = p
			_rain_pts[i * 2 + 1] = p - dir * float(d[2]) * 1.6
		ci.draw_multiline(_rain_pts, Color(0.78, 0.84, 0.95, 0.42), 1.6)
	# 水花
	for s in _splashes:
		var p: Vector2 = s[0]
		var k := float(s[1]) / 0.22
		ci.draw_arc(p, 2.0 + k * 9.0, PI, TAU, 8, Color(0.85, 0.9, 1.0, 0.6 * (1.0 - k)), 1.6)
	# 落叶 / 纸片 / 塑料袋
	for d in _debris:
		var p: Vector2 = d[0]
		ci.draw_set_transform(p, float(d[2]), Vector2(1, 0.6 + 0.4 * sin(float(d[4]))))
		match int(d[3]):
			0:
				ci.draw_rect(Rect2(-6, -4, 12, 8), Color(0.0, 0.0, 0.0, 0.7))
				ci.draw_rect(Rect2(-5, -3, 10, 6), Color(0.85, 0.82, 0.72))
				ci.draw_line(Vector2(-3, -1), Vector2(3, -1), Color(0.4, 0.4, 0.4), 1.0)
			1:
				ci.draw_colored_polygon(DEBRIS_POLY_1, Color(0.75, 0.42, 0.12))
			_:
				ci.draw_colored_polygon(DEBRIS_POLY_2, Color(0.55, 0.3, 0.1))
		ci.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	# 闪电
	for b in _bolts:
		var a := 1.0 - float(b["t"]) / 0.28
		var pts: PackedVector2Array = b["pts"]
		var sp := PackedVector2Array()
		for q in pts:
			sp.append(xf * q)
		ci.draw_polyline(sp, Color(0.55, 0.7, 1.0, 0.45 * a), 12.0)
		ci.draw_polyline(sp, Color(0.85, 0.92, 1.0, 0.9 * a), 5.0)
		ci.draw_polyline(sp, Color(1, 1, 1, a), 2.0)
	# 热血龙卷风柱绘制
	if bool(cfg.get("tornado", false)):
		var tc := xf * Vector2(_tornado_x, ground_y)
		for ring in 7:
			var ry := tc.y - float(ring) * 28.0
			var rw := (16.0 + float(ring) * 10.0) * zoom
			var sway := sin(Time.get_ticks_msec() * 0.012 + float(ring)) * 10.0
			ci.draw_set_transform(Vector2(tc.x + sway, ry), 0.0, Vector2(1.0, 0.28))
			ci.draw_arc(Vector2.ZERO, rw, 0, TAU, 24, Color(0.85, 0.88, 0.95, 0.55 - float(ring) * 0.05), 4.0)
			ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# V4.0 冰面打滑：移动中的人物和丧尸产生惯性滑行（热血足球冰场地手感）
func _apply_ice_slip(delta: float) -> void:
	for grp in ["players", "zombies"]:
		for n in get_tree().get_nodes_in_group(grp):
			if n is CharacterBody2D and not n.is_queued_for_deletion():
				var cb := n as CharacterBody2D
				if absf(cb.velocity.x) > 15.0:
					cb.global_position.x += signf(cb.velocity.x) * 32.0 * delta


# V4.0 天降冰雹：命中丧尸冰冻+扣血
func _drop_hail(x: float) -> void:
	var fx := PresentationPort.fx(self)
	if fx and fx.has_method("shockwave"):
		fx.shockwave(Vector2(x, ground_y), 52.0, Color(0.55, 0.9, 1.0))
	PresentationPort.play_sound("shockwave", -4.0, 0.2)
	for n in get_tree().get_nodes_in_group("zombies"):
		var z := n as Node2D
		if z and not z.is_queued_for_deletion() and absf(z.global_position.x - x) < 42.0:
			if z.has_method("apply_status"):
				z.apply_status("ice")
			if z.has_method("take_damage"):
				z.take_damage(4)


# V4.0 热血龙卷风：左右巡游，把丧尸卷飞扣血，把主角吹起高跳接空中连击
func _tick_tornado(delta: float) -> void:
	_tornado_x += _tornado_dir * 135.0 * delta
	if _tornado_x > 1160.0:
		_tornado_dir = -1.0
	elif _tornado_x < 120.0:
		_tornado_dir = 1.0
	for n in get_tree().get_nodes_in_group("zombies"):
		var z := n as Node2D
		if z and not z.is_queued_for_deletion() and not z.is_in_group("boss") and absf(z.global_position.x - _tornado_x) < 34.0:
			z.global_position.x += _tornado_dir * 180.0 * delta
			if z is CharacterBody2D and (z as CharacterBody2D).is_on_floor():
				(z as CharacterBody2D).velocity.y = -320.0
	for n in get_tree().get_nodes_in_group("players"):
		if n is CharacterBody2D and not ("dead" in n and n.dead):
			var p := n as CharacterBody2D
			if absf(p.global_position.x - _tornado_x) < 32.0 and p.is_on_floor():
				p.velocity.y = -480.0
				var fx := PresentationPort.fx(self)
				if fx and fx.has_method("text"):
					fx.text(p.global_position + Vector2(0, -82), "龙卷升空!", Color(0.6, 0.95, 1.0))


# V4.0 地震天灾（土元素）：震屏 + 地面冲击波，地面丧尸被震晕弹起，主角跳起可躲！
func _trigger_quake() -> void:
	if _event_cd > 0.0:
		return
	_event_cd = 2.8
	PresentationPort.play_sound("shockwave", 2.0, 0.08)
	PresentationPort.vibrate(120)
	var fx := PresentationPort.fx(self)
	if fx:
		fx.shake(12.0, 0.45)
	for n in get_tree().get_nodes_in_group("zombies"):
		var z := n as Node2D
		if z and not z.is_queued_for_deletion():
			if z is CharacterBody2D and (z as CharacterBody2D).is_on_floor():
				(z as CharacterBody2D).velocity.y = -210.0
				if z.has_method("apply_status"):
					z.apply_status("stun")
				if z.has_method("take_damage"):
					z.take_damage(3)
	for n in get_tree().get_nodes_in_group("players"):
		if n is CharacterBody2D and not ("dead" in n and n.dead):
			var p := n as CharacterBody2D
			if p.is_on_floor():
				p.velocity.y = -180.0
				if fx:
					fx.shockwave(p.global_position + Vector2(0, 12), 110.0, Color(0.88, 0.62, 0.28))
					fx.text(p.global_position + Vector2(0, -84), "地震震波!", Color(0.95, 0.72, 0.3))


# V4.0 烈日火雨（火元素）：火球砸地爆炸并点燃周围丧尸
func _drop_fireball(x: float) -> void:
	if _event_cd > 0.0:
		return
	_event_cd = 2.8
	var fx := PresentationPort.fx(self)
	if fx:
		fx.explosion(Vector2(x, ground_y - 6.0), 54.0)
	for n in get_tree().get_nodes_in_group("zombies"):
		var z := n as Node2D
		if z and not z.is_queued_for_deletion() and absf(z.global_position.x - x) < 52.0:
			if z.has_method("apply_status"):
				z.apply_status("fire")
			if z.has_method("take_damage"):
				z.take_damage(5)


# V4.0 陨铁风暴（金元素）：高空铁块砸落破甲重击
func _drop_meteor(x: float) -> void:
	if _event_cd > 0.0:
		return
	_event_cd = 2.8
	var fx := PresentationPort.fx(self)
	if fx:
		fx.pillar(Vector2(x, ground_y), Color(1.0, 0.86, 0.25), 34.0)
		fx.shockwave(Vector2(x, ground_y), 68.0, Color(1.0, 0.86, 0.25))
	PresentationPort.play_sound("crit_hit", 0.0, 0.12)
	for n in get_tree().get_nodes_in_group("zombies"):
		var z := n as Node2D
		if z and not z.is_queued_for_deletion() and absf(z.global_position.x - x) < 48.0:
			if z.has_method("take_damage"):
				z.take_damage(7)


# V4.0 疾风孢子（木元素）：地面藤蔓缠绕附近丧尸并给靠近的玩家微回血
func _trigger_vine_burst(x: float) -> void:
	if _event_cd > 0.0:
		return
	_event_cd = 2.8
	var fx := PresentationPort.fx(self)
	if fx:
		fx.shockwave(Vector2(x, ground_y), 64.0, Color(0.28, 0.90, 0.45))
	for n in get_tree().get_nodes_in_group("zombies"):
		var z := n as Node2D
		if z and not z.is_queued_for_deletion() and absf(z.global_position.x - x) < 56.0:
			if z.has_method("apply_status"):
				z.apply_status("vine")
	for n in get_tree().get_nodes_in_group("players"):
		var p := n as Node2D
		if p and not ("dead" in p and p.dead) and absf(p.global_position.x - x) < 64.0 and p.has_method("heal"):
			p.heal(4)
