class_name StageHazard
extends Node2D
# V3.6 场景机关（路线图 5.4）：
# - puddle    漏电水坑：周期通电（安全 → 预警闪烁 → 高压电弧），踩中对丧尸/玩家造成电击伤害
# - barrel    爆炸油桶：子弹/近战/爆炸命中 2 次引爆，范围火球 + 燃烧状态 + 连锁引爆附近油桶
# - billboard 坍塌广告牌：高空悬挂霓虹牌，受击 2 次断链坠落，砸扁下方丧尸并震屏碎裂

@export var hazard_type: String = "barrel"   # "puddle" / "barrel" / "billboard"

const PUDDLE_SAFE_DUR := 1.8
const PUDDLE_WARN_DUR := 0.6
const PUDDLE_ACTIVE_DUR := 1.6
const PUDDLE_TICK_INTERVAL := 0.35
const PUDDLE_ZOMBIE_DMG := 5
const PUDDLE_PLAYER_DMG := 8
const PUDDLE_RADIUS := 48.0

const BARREL_MAX_HITS := 2
const BARREL_BLAST_RADIUS := 115.0
const BARREL_ZOMBIE_DMG := 45
const BARREL_PLAYER_DMG := 12

const BILLBOARD_MAX_HITS := 2
const BILLBOARD_WARN_DUR := 0.45
const BILLBOARD_CRUSH_RADIUS := 95.0
const BILLBOARD_ZOMBIE_DMG := 65
const BILLBOARD_PLAYER_DMG := 10

var ground_y: float = 490.0
var _hits: int = 0
var _triggered: bool = false
var _state: String = "safe"     # puddle: safe / warn / active
var _timer: float = 0.0
var _tick_timer: float = 0.0
var _pulse: float = 0.0

var _visual: Node2D = null
var _warn_label: Label = null
var _arc_drawer: Node2D = null
var _ground_warn: ColorRect = null


func setup(kind: String, x_pos: float, floor_y: float) -> void:
	hazard_type = kind
	ground_y = floor_y
	match kind:
		"puddle":
			position = Vector2(x_pos, floor_y)
		"barrel":
			position = Vector2(x_pos, floor_y - 18.0)
		"billboard":
			position = Vector2(x_pos, floor_y - 135.0)
		_:
			position = Vector2(x_pos, floor_y)


func _ready() -> void:
	add_to_group("stage_hazards")
	match hazard_type:
		"puddle":
			_build_puddle()
			_timer = randf_range(0.5, PUDDLE_SAFE_DUR)
		"barrel":
			_build_barrel()
		"billboard":
			_build_billboard()


func _build_puddle() -> void:
	z_index = -2
	_visual = Node2D.new()
	add_child(_visual)

	# 水坑深蓝底 + 亮青内层
	var outer := ColorRect.new()
	outer.color = Color(0.06, 0.22, 0.38, 0.85)
	outer.position = Vector2(-46, -6)
	outer.size = Vector2(92, 12)
	outer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_visual.add_child(outer)

	var inner := ColorRect.new()
	inner.name = "Inner"
	inner.color = Color(0.18, 0.55, 0.78, 0.85)
	inner.position = Vector2(-38, -4)
	inner.size = Vector2(76, 8)
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_visual.add_child(inner)

	# 裸露电缆头
	var cable := ColorRect.new()
	cable.color = Color(0.15, 0.15, 0.18, 1.0)
	cable.position = Vector2(-50, -10)
	cable.size = Vector2(14, 5)
	cable.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_visual.add_child(cable)

	_arc_drawer = Node2D.new()
	_arc_drawer.draw.connect(_draw_puddle_arcs)
	add_child(_arc_drawer)

	_warn_label = Label.new()
	_warn_label.text = "⚡"
	_warn_label.position = Vector2(-10, -34)
	_warn_label.add_theme_font_size_override("font_size", 20)
	_warn_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.25))
	_warn_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_warn_label.add_theme_constant_override("outline_size", 4)
	_warn_label.visible = false
	add_child(_warn_label)


func _draw_puddle_arcs() -> void:
	if _state == "safe":
		return
	var col := Color(1.0, 0.9, 0.25, 0.85) if _state == "warn" else Color(0.45, 0.92, 1.0, 0.95)
	var count := 2 if _state == "warn" else 5
	for i in count:
		var x0 := randf_range(-40.0, 20.0)
		var x1 := x0 + randf_range(12.0, 26.0)
		var y0 := randf_range(-5.0, 3.0)
		var ymid := y0 - randf_range(6.0, 18.0 if _state == "active" else 9.0)
		var y1 := randf_range(-5.0, 3.0)
		_arc_drawer.draw_line(Vector2(x0, y0), Vector2((x0 + x1) * 0.5, ymid), col, 2.0)
		_arc_drawer.draw_line(Vector2((x0 + x1) * 0.5, ymid), Vector2(x1, y1), Color.WHITE, 1.5)


func _build_barrel() -> void:
	z_index = 2
	_visual = Node2D.new()
	add_child(_visual)

	# 粗黑描边 + 红桶身 + 黄色危险带
	var outline := ColorRect.new()
	outline.color = Color(0.05, 0.04, 0.06, 1.0)
	outline.position = Vector2(-15, -20)
	outline.size = Vector2(30, 40)
	outline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_visual.add_child(outline)

	var body := ColorRect.new()
	body.name = "Body"
	body.color = Color(0.84, 0.16, 0.14, 1.0)
	body.position = Vector2(-13, -18)
	body.size = Vector2(26, 36)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_visual.add_child(body)

	var stripe := ColorRect.new()
	stripe.color = Color(1.0, 0.82, 0.15, 1.0)
	stripe.position = Vector2(-13, -5)
	stripe.size = Vector2(26, 10)
	stripe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_visual.add_child(stripe)

	var mark := Label.new()
	mark.text = "!"
	mark.position = Vector2(-4, -10)
	mark.add_theme_font_size_override("font_size", 14)
	mark.add_theme_color_override("font_color", Color(0.1, 0.05, 0.05))
	_visual.add_child(mark)

	_add_hit_area(Vector2(28, 38))


func _build_billboard() -> void:
	z_index = 4
	_visual = Node2D.new()
	add_child(_visual)

	# 顶部悬挂链条
	for cx in [-28.0, 24.0]:
		var chain := ColorRect.new()
		chain.color = Color(0.35, 0.38, 0.44, 1.0)
		chain.position = Vector2(cx, -54)
		chain.size = Vector2(4, 38)
		chain.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_visual.add_child(chain)

	# 霓虹招牌框
	var border := ColorRect.new()
	border.color = Color(0.06, 0.06, 0.09, 1.0)
	border.position = Vector2(-42, -18)
	border.size = Vector2(84, 36)
	border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_visual.add_child(border)

	var face := ColorRect.new()
	face.name = "Body"
	face.color = Color(0.12, 0.24, 0.46, 1.0)
	face.position = Vector2(-39, -15)
	face.size = Vector2(78, 30)
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_visual.add_child(face)

	var neon := ColorRect.new()
	neon.color = Color(1.0, 0.35, 0.65, 1.0)
	neon.position = Vector2(-37, -13)
	neon.size = Vector2(74, 4)
	neon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_visual.add_child(neon)

	var txt := Label.new()
	txt.text = "危 险"
	txt.position = Vector2(-24, -8)
	txt.add_theme_font_size_override("font_size", 16)
	txt.add_theme_color_override("font_color", Color(1.0, 0.92, 0.25))
	txt.add_theme_color_override("font_outline_color", Color.BLACK)
	txt.add_theme_constant_override("outline_size", 4)
	_visual.add_child(txt)

	# 地面红色砸落预警区（平时隐藏）
	_ground_warn = ColorRect.new()
	_ground_warn.color = Color(1.0, 0.2, 0.15, 0.42)
	_ground_warn.position = Vector2(-48, ground_y - position.y - 6.0)
	_ground_warn.size = Vector2(96, 12)
	_ground_warn.visible = false
	_ground_warn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ground_warn)

	_add_hit_area(Vector2(82, 36))


func _add_hit_area(sz: Vector2) -> void:
	var area := Area2D.new()
	area.name = "HitArea"
	area.collision_layer = 8
	area.collision_mask = 1
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = sz
	cs.shape = sh
	area.add_child(cs)
	area.area_entered.connect(_on_area_entered)
	add_child(area)


func _on_area_entered(area: Area2D) -> void:
	if _triggered:
		return
	var dmg := 1
	if is_instance_valid(area) and "weapon" in area and String(area.get("weapon")) == "rocket":
		dmg = 2
	take_damage(dmg)
	if is_instance_valid(area) and area.get_script() != null:
		area.queue_free()


func take_damage(dmg: int = 1) -> void:
	if _triggered or hazard_type == "puddle":
		return
	_hits += maxi(dmg, 1)
	var max_h := BARREL_MAX_HITS if hazard_type == "barrel" else BILLBOARD_MAX_HITS
	if _visual:
		var tw := create_tween()
		tw.tween_property(_visual, "position:x", 4.0, 0.04)
		tw.tween_property(_visual, "position:x", -4.0, 0.04)
		tw.tween_property(_visual, "position:x", 0.0, 0.04)
	PresentationPort.play_sound("hit_flesh", -4.0)
	if _hits >= max_h:
		if hazard_type == "barrel":
			_explode_barrel()
		elif hazard_type == "billboard":
			_drop_billboard()


func _process(delta: float) -> void:
	if hazard_type != "puddle":
		return
	_pulse += delta
	_timer -= delta
	if _timer <= 0.0:
		match _state:
			"safe":
				_state = "warn"
				_timer = PUDDLE_WARN_DUR
				if _warn_label:
					_warn_label.visible = true
			"warn":
				_state = "active"
				_timer = PUDDLE_ACTIVE_DUR
				_tick_timer = 0.0
				PresentationPort.play_sound("zap", -6.0)
			"active":
				_state = "safe"
				_timer = PUDDLE_SAFE_DUR
				if _warn_label:
					_warn_label.visible = false
	if _visual:
		var inner := _visual.get_node_or_null("Inner") as ColorRect
		if inner:
			match _state:
				"safe":
					inner.color = Color(0.18, 0.52, 0.75, 0.8)
				"warn":
					inner.color = Color(0.95, 0.88, 0.25, 0.9) if fmod(_pulse, 0.16) < 0.08 else Color(0.2, 0.6, 0.85, 0.85)
				"active":
					inner.color = Color(0.55, 0.96, 1.0, 0.98)
	if _arc_drawer:
		_arc_drawer.queue_redraw()
	if _state == "active":
		_tick_timer -= delta
		if _tick_timer <= 0.0:
			_tick_timer = PUDDLE_TICK_INTERVAL
			_shock_in_puddle()


func _shock_in_puddle() -> void:
	if not is_inside_tree():
		return
	var fx := PresentationPort.fx(self)
	for n in get_tree().get_nodes_in_group("zombies"):
		var z := n as Node2D
		if z == null or z.is_queued_for_deletion():
			continue
		if absf(z.global_position.x - global_position.x) <= PUDDLE_RADIUS and absf(z.global_position.y - global_position.y) < 42.0:
			if "last_hit_kind" in z:
				z.last_hit_kind = "electric"
			if z.has_method("take_damage"):
				z.take_damage(PUDDLE_ZOMBIE_DMG)
			if fx and fx.has_method("zap"):
				fx.zap(global_position + Vector2(0, -4), z.global_position + Vector2(0, -24))
	for n in get_tree().get_nodes_in_group("players"):
		var p := n as Node2D
		if p == null or p.is_queued_for_deletion():
			continue
		if p.has_method("is_on_floor") and not p.is_on_floor():
			continue
		if absf(p.global_position.x - global_position.x) <= PUDDLE_RADIUS - 8.0 and absf(p.global_position.y - global_position.y) < 36.0:
			if p.has_method("take_damage"):
				p.take_damage(PUDDLE_PLAYER_DMG)


func _explode_barrel() -> void:
	if _triggered:
		return
	_triggered = true
	PresentationPort.play_sound("explosion", 0.0)
	PresentationPort.vibrate(140)
	var fx := PresentationPort.fx(self)
	if fx:
		if fx.has_method("boom"):
			fx.boom(global_position, 1.25)
		elif fx.has_method("spark"):
			fx.spark(global_position, true, Color(1.0, 0.5, 0.15))
		if fx.has_method("shake"):
			fx.shake(9.0, 0.3)
	if is_inside_tree():
		for n in get_tree().get_nodes_in_group("zombies"):
			var z := n as Node2D
			if z == null or z.is_queued_for_deletion():
				continue
			if z.global_position.distance_to(global_position) <= BARREL_BLAST_RADIUS:
				if "last_hit_kind" in z:
					z.last_hit_kind = "explosion"
				if z.has_method("take_damage"):
					z.take_damage(BARREL_ZOMBIE_DMG)
				if z.has_method("apply_status"):
					z.apply_status("fire")
		for n in get_tree().get_nodes_in_group("players"):
			var p := n as Node2D
			if p == null or p.is_queued_for_deletion():
				continue
			if p.global_position.distance_to(global_position) <= 65.0 and p.has_method("take_damage"):
				p.take_damage(BARREL_PLAYER_DMG)
		# 连锁引爆附近油桶或震落上方广告牌
		for h in get_tree().get_nodes_in_group("stage_hazards"):
			if h != self and is_instance_valid(h) and not h.is_queued_for_deletion() and h is StageHazard:
				if h.global_position.distance_to(global_position) <= BARREL_BLAST_RADIUS + 40.0:
					h.call_deferred("take_damage", 2)
	queue_free()


func _drop_billboard() -> void:
	if _triggered:
		return
	_triggered = true
	if _ground_warn:
		_ground_warn.visible = true
	var tw := create_tween()
	if _visual:
		tw.tween_property(_visual, "rotation", 0.14, 0.1)
		tw.tween_property(_visual, "rotation", -0.14, 0.1)
		tw.tween_property(_visual, "rotation", 0.18, 0.12)
		tw.tween_property(_visual, "rotation", -0.06, 0.13)
	else:
		tw.tween_interval(BILLBOARD_WARN_DUR)
	tw.tween_property(self, "position:y", ground_y - 16.0, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(_on_billboard_impact)


func _on_billboard_impact() -> void:
	if not is_inside_tree():
		queue_free()
		return
	PresentationPort.play_sound("explosion_small", 1.0)
	PresentationPort.vibrate(110)
	var fx := PresentationPort.fx(self)
	if fx:
		if fx.has_method("shake"):
			fx.shake(8.0, 0.25)
		if fx.has_method("dirt"):
			fx.dirt(Vector2(global_position.x, ground_y))
		if fx.has_method("spark"):
			fx.spark(Vector2(global_position.x, ground_y - 10.0), true, Color(1.0, 0.85, 0.25))
	for n in get_tree().get_nodes_in_group("zombies"):
		var z := n as Node2D
		if z == null or z.is_queued_for_deletion():
			continue
		if absf(z.global_position.x - global_position.x) <= BILLBOARD_CRUSH_RADIUS:
			if "last_hit_kind" in z:
				z.last_hit_kind = "explosion"
			if z.has_method("take_damage"):
				z.take_damage(BILLBOARD_ZOMBIE_DMG)
	for n in get_tree().get_nodes_in_group("players"):
		var p := n as Node2D
		if p == null or p.is_queued_for_deletion():
			continue
		if absf(p.global_position.x - global_position.x) <= 55.0 and p.has_method("take_damage"):
			p.take_damage(BILLBOARD_PLAYER_DMG)
	queue_free()
