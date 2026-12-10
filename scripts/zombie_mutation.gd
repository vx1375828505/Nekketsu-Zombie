class_name ZombieMutation
extends Node2D
# V3.2 变异丧尸的能力（挂在 Zombie 下面的小组件）。数值在 EnemyDefs.MUTANTS，这里只管行为和画面。
# 丧尸每帧调用 process(delta)：返回 true 表示这一帧的移动由变异能力接管。
# 受伤前调用 modify_damage()，死亡时调用 on_death()。
#
# kind：bomber 自爆 / spitter 吐酸 / armored 铁皮 / screamer 尖叫 / leaper 跳扑 / vampire 吸血 / giant 巨型

var kind := ""
var def: Dictionary = {}
var z: Zombie = null
var state := ""          # 各能力自己的小状态机
var t := 0.0             # 当前状态计时
var cd := 0.0            # 能力冷却
var _screams := 0
var _anim := 0.0


func setup(zombie: Zombie, mutant_id: String) -> void:
	z = zombie
	def = EnemyDefs.get_mutant_def(mutant_id)
	kind = String(def.get("kind", mutant_id))
	z.mutant_id = mutant_id
	z.hp = int(def.get("hp", z.hp))
	z.max_hp = z.hp
	z.speed = float(def.get("speed", z.speed))
	z.contact_damage = int(def.get("damage", 10))
	match kind:
		"vampire":
			z.lifesteal_rate = 0.6
		"giant":
			z.super_armor = true
			z.stun_resist = 1.0
			z.dodge_chance = 0.0
		"armored":
			z.dodge_chance = 0.0
			z.stun_resist = 0.6
		"bomber":
			z.dodge_chance = 0.0
	cd = randf_range(0.5, 1.5)
	z_index = 2


func _target() -> Node2D:
	if z.player and is_instance_valid(z.player) and not z.player.dead:
		return z.player
	return null


func _fx() -> Node:
	return get_node_or_null("/root/Fx")


# ---------------- 每帧 ----------------
func process(delta: float) -> bool:
	_anim += delta
	cd = maxf(cd - delta, 0.0)
	t += delta
	queue_redraw()
	var p := _target()
	match kind:
		"bomber":
			return _bomber(delta, p)
		"spitter":
			return _spitter(delta, p)
		"screamer":
			return _screamer(delta, p)
		"leaper":
			return _leaper(delta, p)
		"giant":
			return _giant(delta, p)
	return false


func _dist(p: Node2D) -> float:
	return absf(p.global_position.x - z.global_position.x) if p else 9999.0


func _face(p: Node2D) -> void:
	if p:
		var d := signf(p.global_position.x - z.global_position.x)
		if d != 0.0:
			z.visual.scale.x = d * absf(z.visual.scale.x)


# 自爆：贴近 → 冒烟 0.9 秒（停住、闪红、鼓起来）→ 爆炸
func _bomber(_delta: float, p: Node2D) -> bool:
	if state == "fuse":
		z.velocity.x = 0.0
		z.visual.modulate = Color(1.6, 0.5, 0.4) if fmod(t, 0.16) < 0.08 else Color.WHITE
		var k := 1.0 + t * 0.25
		z.skin.scale = z.skin.get_meta("base_scale", z.skin.scale) * k if z.skin else Vector2.ONE
		if t >= 0.9:
			explode()
		return true
	if p and _dist(p) < 46.0 and absf(p.global_position.y - z.global_position.y) < 50.0:
		state = "fuse"
		t = 0.0
		if z.skin:
			z.skin.set_meta("base_scale", z.skin.scale)
		var fx := _fx()
		if fx:
			fx.text(z.global_position + Vector2(0, -80), "要炸了!", Color(1.0, 0.4, 0.2))
		return true
	return false


var _exploded := false


func explode() -> void:
	if _exploded:
		return
	_exploded = true
	var pos := z.global_position + Vector2(0, -20)
	var fx := _fx()
	if fx:
		fx.explosion(pos, 64.0)
	var dmg := int(def.get("damage", 22))
	for n in get_tree().get_nodes_in_group("players"):
		var pl := n as Node2D
		if pl and pl.global_position.distance_to(pos) < 70.0 and pl.has_method("take_damage") and not pl.dead:
			pl.take_damage(dmg)
	for n in get_tree().get_nodes_in_group("zombies"):
		var o := n as Node2D
		if o and o != z and not o.is_queued_for_deletion() and o.global_position.distance_to(pos) < 70.0 and o.has_method("take_damage"):
			if "last_hit_kind" in o:
				o.last_hit_kind = "explosion"
			o.take_damage(6)
	if not z.dying:
		z.last_hit_kind = "explosion"
		z.take_damage(maxi(z.hp, 1))


# 吐酸：保持距离 → 张嘴 0.5 秒 → 吐一口酸（抛物线），落地变酸池
func _spitter(_delta: float, p: Node2D) -> bool:
	if p == null:
		return false
	var d := _dist(p)
	if state == "aim":
		z.velocity.x = 0.0
		_face(p)
		if t >= 0.5:
			_spit(p)
			state = ""
			cd = 2.8
		return true
	if d < 150.0 and d > 60.0 and cd <= 0.0 and z.is_on_floor():
		state = "aim"
		t = 0.0
		return true
	if d < 110.0 and d > 60.0:
		# 想拉开一点距离再吐
		z.velocity.x = -signf(p.global_position.x - z.global_position.x) * z.speed * 0.6
		return true
	return false


func _spit(p: Node2D) -> void:
	var glob := AcidGlob.new()
	var from := z.global_position + Vector2(signf(z.visual.scale.x) * 14.0, -40.0)
	glob.global_position = from
	var dx := p.global_position.x - from.x
	var air := 0.7
	glob.vel = Vector2(dx / air, -260.0)
	glob.ground_y = z.global_position.y
	glob.damage = int(def.get("damage", 8))
	get_tree().current_scene.add_child(glob)


# 尖叫：第一次看到玩家就停下尖叫 1 秒，喊来 3 只同伴（最多叫 2 次）
func _screamer(_delta: float, p: Node2D) -> bool:
	if state == "scream":
		z.velocity.x = 0.0
		_face(p)
		if t >= 1.0:
			state = ""
			cd = 8.0
			_screams += 1
			var g := get_tree().current_scene
			if g and g.has_method("spawn_extra_zombies"):
				g.spawn_extra_zombies(3, z.global_position)
		return true
	if p and _screams < 2 and cd <= 0.0 and _dist(p) < 260.0:
		state = "scream"
		t = 0.0
		var fx := _fx()
		if fx:
			fx.text(z.global_position + Vector2(0, -84), "啊啊啊——!", Color(0.85, 0.6, 1.0))
			fx.shake(3.0, 0.6)
		return true
	return false


# 跳扑：中距离 → 蹲 0.35 秒（预警）→ 扑过去，落地砸到人
func _leaper(_delta: float, p: Node2D) -> bool:
	if state == "crouch":
		z.velocity.x = 0.0
		_face(p)
		z.visual.scale.y = absf(z.visual.scale.x) * 0.75
		if t >= 0.35:
			state = "air"
			t = 0.0
			z.visual.scale.y = absf(z.visual.scale.x)
			var dir := signf(z.visual.scale.x)
			z.velocity = Vector2(dir * 270.0, -380.0)
		return true
	if state == "air":
		if p and not z.get_meta("leap_hit", false) and _dist(p) < 30.0 and absf(p.global_position.y - z.global_position.y) < 60.0:
			z.set_meta("leap_hit", true)
			p.take_damage(int(def.get("damage", 14)))
		if t > 0.15 and z.is_on_floor():
			state = ""
			cd = 2.5
			z.set_meta("leap_hit", false)
			z.velocity.x = 0.0
		return true
	if p and cd <= 0.0 and z.is_on_floor() and _dist(p) > 80.0 and _dist(p) < 170.0:
		state = "crouch"
		t = 0.0
		return true
	return false


# 巨型：靠近 → 举手 0.6 秒 → 砸地，震波伤人
func _giant(_delta: float, p: Node2D) -> bool:
	if state == "raise":
		z.velocity.x = 0.0
		_face(p)
		z.visual.position.y = -sin(minf(t / 0.6, 1.0) * PI * 0.5) * 8.0
		if t >= 0.6:
			state = "slam"
			t = 0.0
			z.visual.position.y = 0.0
			var fx := _fx()
			if fx:
				fx.shake(12.0, 0.35)
				fx.spark(z.global_position + Vector2(signf(z.visual.scale.x) * 30.0, -4), true, Color(0.85, 0.75, 0.55))
			for n in get_tree().get_nodes_in_group("players"):
				var pl := n as Node2D
				if pl and not pl.dead and absf(pl.global_position.x - z.global_position.x) < 85.0 and absf(pl.global_position.y - z.global_position.y) < 40.0:
					pl.take_damage(int(def.get("damage", 18)))
		return true
	if state == "slam":
		z.velocity.x = 0.0
		if t >= 0.4:
			state = ""
			cd = 2.6
		return true
	if p and cd <= 0.0 and _dist(p) < 70.0:
		state = "raise"
		t = 0.0
		return true
	return false


# ---------------- 受伤 / 死亡 ----------------
func modify_damage(dmg: int, is_melee: bool) -> int:
	if kind == "armored" and not is_melee and z.last_hit_kind == "bullet":
		# 正面子弹只打 1 点（打背后照常）
		var p := _target()
		var facing := signf(z.visual.scale.x)
		if p == null or signf(p.global_position.x - z.global_position.x) == facing:
			var fx := _fx()
			if fx:
				fx.spark(z.global_position + Vector2(facing * 10.0, -34), false, Color(0.85, 0.9, 1.0))
				if randf() < 0.3:
					fx.text(z.global_position + Vector2(0, -80), "叮!", Color(0.8, 0.85, 1.0))
			return 1
	return dmg


func on_death() -> void:
	if kind == "bomber" and not _exploded:
		# 打死也会炸（延迟一下，给玩家一点反应时间）
		_exploded = false
		var tw := create_tween()
		tw.tween_interval(0.15)
		tw.tween_callback(func() -> void:
			if is_instance_valid(self):
				explode())


# ---------------- 画面：变异特征 ----------------
func _draw() -> void:
	if z == null or z.dying or z._thrown_t >= 0.0:
		return
	var f := signf(z.visual.scale.x)
	var sz := float(def.get("size", 1.0))
	# 丧尸原点在脚底上方约 20 处；top = 头顶
	var top := -58.0 * sz + 20.0
	var waist := top + 34.0 * sz
	match kind:
		"bomber":
			# 腰上一圈炸药 + 冒烟时引线火花
			draw_rect(Rect2(-14 * sz, waist - 1, 28 * sz, 3), Color(0.25, 0.18, 0.1))
			for i in 4:
				var x := (-12.0 + i * 6.5) * sz
				draw_rect(Rect2(x - 1, waist - 6, 6, 11), Color.BLACK)
				draw_rect(Rect2(x, waist - 5, 4, 9), Color(0.85, 0.15, 0.1))
			# 引线
			draw_line(Vector2(0, waist - 6), Vector2(f * 6.0, waist - 14), Color(0.9, 0.85, 0.7), 1.5)
			if state == "fuse":
				for i in 4:
					var a := randf() * TAU
					draw_circle(Vector2(f * 6.0, waist - 14) + Vector2(cos(a), sin(a)) * randf_range(2, 8), 1.8, Color(1.0, 0.85, 0.3))
				draw_circle(Vector2(f * 2.0, top - 6 - t * 20.0), 6.0 + t * 8.0, Color(0.3, 0.3, 0.3, 0.5))
		"armored":
			# 黄色安全帽（半圆 + 帽檐）+ 深色防弹背心
			var hc := Vector2(f * 2.0, top + 5)
			var dome := PackedVector2Array()
			var outl := PackedVector2Array()
			for i in 13:
				var ang := PI + PI * i / 12.0
				dome.append(hc + Vector2(cos(ang) * 9.0, sin(ang) * 8.0))
				outl.append(hc + Vector2(cos(ang) * 10.5, sin(ang) * 9.5))
			draw_colored_polygon(outl, Color.BLACK)
			draw_colored_polygon(dome, Color(0.95, 0.75, 0.1))
			draw_rect(Rect2(hc.x - 12 + f * 2.0, hc.y - 1, 24, 4), Color.BLACK)
			draw_rect(Rect2(hc.x - 11 + f * 3.0, hc.y, 22, 2), Color(0.85, 0.62, 0.05))
			draw_circle(hc + Vector2(-3, -5), 1.6, Color(1.0, 0.95, 0.6))
			var vy := top + 26.0 * sz
			draw_rect(Rect2(-11, vy, 22, 16), Color(0.0, 0.0, 0.0, 0.85))
			draw_rect(Rect2(-10, vy + 1, 20, 14), Color(0.22, 0.25, 0.3))
			draw_rect(Rect2(-7, vy + 4, 14, 2), Color(0.9, 0.9, 0.2))
			draw_rect(Rect2(-7, vy + 9, 14, 2), Color(0.9, 0.9, 0.2))
		"spitter":
			# 嘴边滴绿酸；张嘴时冒绿光
			var m := Vector2(f * 10.0, top + 14)
			draw_circle(m + Vector2(0, 4 + fmod(_anim * 10.0, 6.0)), 1.6, Color(0.5, 1.0, 0.2))
			if state == "aim":
				draw_circle(m, 5.0 + t * 8.0, Color(0.5, 1.0, 0.2, 0.5))
		"screamer":
			if state == "scream":
				for i in 3:
					var r := fmod(t * 120.0 + i * 25.0, 75.0)
					draw_arc(Vector2(f * 8.0, top + 12), r, -0.9, 0.9, 12, Color(0.85, 0.6, 1.0, 1.0 - r / 75.0), 3.0)
					draw_arc(Vector2(f * 8.0, top + 12), r, PI - 0.9, PI + 0.9, 12, Color(0.85, 0.6, 1.0, 1.0 - r / 75.0), 3.0)
		"leaper":
			if state == "crouch":
				draw_string(ThemeDB.fallback_font, Vector2(-4, top - 6), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1.0, 0.3, 0.2))
		"vampire":
			# 红眼 + 一圈暗红气
			draw_arc(Vector2(0, -30), 22.0 + sin(_anim * 4.0) * 2.0, 0, TAU, 20, Color(0.8, 0.0, 0.1, 0.35), 3.0)
		"giant":
			if state == "raise":
				draw_string(ThemeDB.fallback_font, Vector2(-6, top - 10), "!!", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(1.0, 0.3, 0.2))
			if state == "slam":
				var r := 20.0 + t * 180.0
				draw_set_transform(Vector2(f * 20.0, 0), 0, Vector2(1, 0.25))
				draw_arc(Vector2.ZERO, r, 0, TAU, 32, Color(0.9, 0.8, 0.6, 1.0 - t / 0.4), 6.0)
				draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)


# 酸液：抛物线飞，落地变成酸池（3 秒，站在上面每 0.5 秒掉血）
class AcidGlob extends Node2D:
	var vel := Vector2.ZERO
	var ground_y := 490.0
	var damage := 8
	var _pool := false
	var _life := 3.0
	var _tick := 0.0

	func _ready() -> void:
		z_index = 30

	func _process(delta: float) -> void:
		if not _pool:
			vel.y += 700.0 * delta
			position += vel * delta
			if global_position.y >= ground_y and vel.y > 0.0:
				global_position.y = ground_y
				_pool = true
				for n in get_tree().get_nodes_in_group("players"):
					var p := n as Node2D
					if p and not p.dead and absf(p.global_position.x - global_position.x) < 22.0 and absf(p.global_position.y - global_position.y) < 40.0:
						p.take_damage(damage)
		else:
			_life -= delta
			_tick -= delta
			if _tick <= 0.0:
				_tick = 0.5
				for n in get_tree().get_nodes_in_group("players"):
					var p := n as Node2D
					if p and not p.dead and absf(p.global_position.x - global_position.x) < 26.0 and absf(p.global_position.y - global_position.y) < 14.0:
						p.take_damage(4)
			if _life <= 0.0:
				queue_free()
		queue_redraw()

	func _draw() -> void:
		if not _pool:
			draw_circle(Vector2.ZERO, 6.0, Color.BLACK)
			draw_circle(Vector2.ZERO, 5.0, Color(0.5, 1.0, 0.2))
			draw_circle(Vector2(-1.5, -1.5), 2.0, Color(0.85, 1.0, 0.7))
		else:
			var a := clampf(_life / 0.6, 0.0, 1.0)
			draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.3))
			draw_circle(Vector2.ZERO, 28.0, Color(0.1, 0.25, 0.0, 0.6 * a))
			draw_circle(Vector2.ZERO, 24.0, Color(0.45, 0.95, 0.15, 0.55 * a))
			for i in 3:
				var bx := sin(_life * 3.0 + i * 2.0) * 14.0
				draw_circle(Vector2(bx, -2), 3.0, Color(0.8, 1.0, 0.5, 0.7 * a))
			draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
