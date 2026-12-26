class_name Bullet
extends Area2D
# 子弹：直线飞行，命中丧尸造成伤害。速度/颜色按武器区分。
# V3.1：画成发光拖尾（曳光弹），不再是一个色块
# V3.3：特殊子弹效果（effect）：fire 着火 / electric 电击连锁 / ice 冰冻 / pierce 穿透 / explosive 爆裂 / spread 散射（在开枪时处理）
#       新武器：flamer 喷火（短程火团，点着、能穿过几只）/ rocket 火箭（命中大爆炸）

var dir := Vector2.RIGHT
var damage := 2
var speed := 640.0
var life := 2.0
var weapon := "pistol"
var effect := ""
var element := ""
var weather_name := "clear"
var owner_player: Node = null
var _col := Color(1.0, 0.9, 0.3)
var _trail := 18.0
var _age := 0.0
var _pierce_left := 0
var _hit: Dictionary = {}

@onready var rect: ColorRect = $Rect

func setup(d: Vector2, dmg: int, spd: float = 640.0, weapon_name: String = "", fx_kind: String = "", el_kind: String = "", w_name: String = "clear") -> void:
	dir = d
	damage = dmg
	speed = spd
	weapon = weapon_name
	effect = fx_kind
	element = el_kind
	weather_name = w_name
	match weapon_name:
		"machine_gun":
			_col = Color(1.0, 0.75, 0.25)   # 机枪 → 橙黄长拖尾
			_trail = 28.0
		"shotgun":
			_col = Color(1.0, 0.5, 0.15)    # 霰弹 → 橙短粗
			_trail = 10.0
		"flamer":
			life = float(Weapons.WEAPONS["flamer"].get("life", 0.32))
			effect = "fire"
			_pierce_left = 3
		"rocket":
			_col = Color(1.0, 0.6, 0.2)
			_trail = 30.0
		_:
			_col = Color(1.0, 0.92, 0.45)   # 手枪 → 黄
			_trail = 18.0
	if effect != "" and weapon_name != "flamer" and ItemDefs.SPECIAL_AMMO.has(effect):
		_col = ItemDefs.SPECIAL_AMMO[effect]["color"]
		_trail += 6.0
	elif element != "" and weapon_name != "flamer":
		var ed := ElementDefs.get_element(element)
		if not ed.is_empty():
			_col = ed["color"]
			_trail += 8.0
	if effect == "pierce":
		_pierce_left = 5
	rotation = dir.angle()
	var r := get_node_or_null("Rect") as ColorRect
	if r:
		r.visible = false

func _ready() -> void:
	body_entered.connect(_on_hit)

func _physics_process(delta: float) -> void:
	_age += delta
	position += dir * speed * delta
	queue_redraw()
	life -= delta
	if life <= 0.0:
		queue_free()

func _draw() -> void:
	if weapon == "flamer":
		# 火团：越飞越大越淡
		var k := clampf(_age / 0.32, 0.0, 1.0)
		var r := 4.0 + k * 10.0
		draw_circle(Vector2.ZERO, r + 2.0, Color(0.6, 0.1, 0.0, 0.35 * (1.0 - k)))
		draw_circle(Vector2.ZERO, r, Color(1.0, 0.45 + 0.3 * (1.0 - k), 0.1, 0.85 * (1.0 - k * 0.7)))
		draw_circle(Vector2(-r * 0.2, 0), r * 0.45, Color(1.0, 0.95, 0.6, 0.9 * (1.0 - k)))
		return
	if weapon == "rocket":
		draw_rect(Rect2(-10, -3, 14, 6), Color.BLACK)
		draw_rect(Rect2(-9, -2, 12, 4), Color(0.45, 0.5, 0.4))
		draw_rect(Rect2(3, -2, 3, 4), Color(0.85, 0.2, 0.1))
		for i in 3:
			draw_circle(Vector2(-14 - i * 6 - randf() * 3, randf_range(-2, 2)), 3.0 + i, Color(0.6, 0.6, 0.6, 0.5 - i * 0.12))
		draw_circle(Vector2(-11, 0), 3.0, Color(1.0, 0.8, 0.3))
		return
	# 拖尾刚射出时短，飞出后拉满
	var L := minf(_trail, 6.0 + _age * speed)
	draw_line(Vector2(-L, 0), Vector2(0, 0), Color(_col.r, _col.g, _col.b, 0.35), 5.0)
	draw_line(Vector2(-L * 0.8, 0), Vector2(0, 0), _col, 2.6)
	draw_line(Vector2(-L * 0.35, 0), Vector2(1.5, 0), Color(1, 1, 0.92), 1.6)
	if effect == "electric" and _age > 0.02:
		var p := Vector2(-L, 0)
		for i in 4:
			var q := Vector2(-L + L * (i + 1) / 4.0, randf_range(-4, 4))
			draw_line(p, q, Color(1, 1, 0.6, 0.8), 1.2)
			p = q


func _on_hit(body: Node2D) -> void:
	if _hit.has(body):
		return
	_hit[body] = true
	var fx := get_node_or_null("/root/Fx")
	if weapon == "rocket":
		# 火箭：命中就炸，范围伤害（含直击目标、元素触发与机关引爆）
		if fx:
			fx.explosion(global_position, 60.0)
		for n in get_tree().get_nodes_in_group("zombies"):
			var z := n as Node2D
			if z and z.has_method("take_damage") and not z.is_queued_for_deletion():
				if "dying" in z and bool(z.get("dying")):
					continue
				if z == body or z.global_position.distance_to(global_position) < 72.0:
					if "last_hit_kind" in z:
						z.last_hit_kind = "explosion"
					z.take_damage(damage)
					if is_instance_valid(z) and element != "":
						ElementDefs.apply_hit(element, z, owner_player, weather_name)
		for h in get_tree().get_nodes_in_group("stage_hazards"):
			if is_instance_valid(h) and not h.is_queued_for_deletion() and h.has_method("take_damage") and h.global_position.distance_to(global_position) < 80.0:
				h.take_damage(2)
		queue_free()
		return
	if body.has_method("take_damage"):
		if effect == "electric" and "last_hit_kind" in body:
			body.last_hit_kind = "electric"
		body.take_damage(damage)
	if is_instance_valid(body) and element != "":
		ElementDefs.apply_hit(element, body, owner_player, weather_name)
	if is_instance_valid(body):
		match effect:
			"fire", "ice":
				if body.has_method("apply_status"):
					body.apply_status(effect)
			"electric":
				_chain_lightning(body, fx)
			"explosive":
				if fx:
					fx.explosion(global_position, 26.0)
				for n in get_tree().get_nodes_in_group("zombies"):
					var z := n as Node2D
					if z and z != body and z.has_method("take_damage") and not z.is_queued_for_deletion() and z.global_position.distance_to(global_position) < 32.0:
						if "last_hit_kind" in z:
							z.last_hit_kind = "explosion"
						z.take_damage(2)
	if _pierce_left > 0:
		_pierce_left -= 1
		return
	queue_free()


# 电击：从命中的丧尸跳到附近最多 3 只，每只 2 点
func _chain_lightning(first: Node2D, fx: Node) -> void:
	var from := first.global_position + Vector2(0, -30)
	var done := {first: true}
	for i in 3:
		var best: Node2D = null
		var bd := 95.0
		for n in get_tree().get_nodes_in_group("zombies"):
			var z := n as Node2D
			if z == null or done.has(z) or z.is_queued_for_deletion():
				continue
			var d := z.global_position.distance_to(from + Vector2(0, 30))
			if d < bd:
				bd = d
				best = z
		if best == null:
			return
		done[best] = true
		var to := best.global_position + Vector2(0, -30)
		if fx and fx.has_method("zap"):
			fx.zap(from, to)
		if "last_hit_kind" in best:
			best.last_hit_kind = "electric"
		best.take_damage(2)
		from = to
