class_name Thrown
extends Node2D
# V3.2 扔出去的东西（篮球、交通锥、自行车、铁管、轮胎、垃圾桶盖）：
# 低抛物线飞出去，一路撞到的丧尸都挨一下（每只只撞一次），落地弹一下再消失。
# 数值在 THROWABLES 表里，DLC 可以往表里加新东西（图标放 assets/items/<id>.png）。

static var THROWABLES := {
	"basketball": {"name": "篮球", "damage": 3, "speed": 420.0, "bounce": 0.6, "pierce": 2},
	"cone": {"name": "交通锥", "damage": 3, "speed": 380.0, "bounce": 0.2, "pierce": 3},
	"bike": {"name": "自行车", "damage": 6, "speed": 330.0, "bounce": 0.15, "pierce": 6},
	"iron_pipe": {"name": "铁管", "damage": 5, "speed": 460.0, "bounce": 0.2, "pierce": 4},
	"tire": {"name": "轮胎", "damage": 4, "speed": 360.0, "bounce": 0.5, "pierce": 8},
	"trash_lid": {"name": "垃圾桶盖", "damage": 4, "speed": 480.0, "bounce": 0.3, "pierce": 3},
}

var item := "basketball"
var dir := 1.0
var ground_y := 490.0
var vel := Vector2.ZERO
var _spr: Sprite2D
var _hit: Dictionary = {}
var _pierce := 3
var _landed := 0
var _life := 2.5


static func is_throwable(id: String) -> bool:
	return THROWABLES.has(id)


func setup(id: String, from: Vector2, facing: float, floor_y: float) -> void:
	item = id
	dir = facing
	ground_y = floor_y
	global_position = from
	var d: Dictionary = THROWABLES.get(id, THROWABLES["basketball"])
	vel = Vector2(facing * float(d["speed"]), -140.0)
	_pierce = int(d["pierce"])


func _ready() -> void:
	z_index = 40
	_spr = Sprite2D.new()
	var path := VisualFrameRules.item_texture_path(item)
	if VisualAssets.has(path):
		_spr.texture = VisualAssets.texture(path)
	_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_spr.scale = Vector2(2, 2)
	add_child(_spr)


func _process(delta: float) -> void:
	_life -= delta
	vel.y += 600.0 * delta
	position += vel * delta
	_spr.rotation += dir * 12.0 * delta * (1.0 if _landed == 0 else 0.3)
	if global_position.y >= ground_y - 6.0 and vel.y > 0.0:
		global_position.y = ground_y - 6.0
		var b := float(THROWABLES.get(item, {}).get("bounce", 0.3))
		vel = Vector2(vel.x * 0.5, -vel.y * b)
		_landed += 1
	if _landed == 0 and _pierce > 0:
		_check_hits()
	if _landed >= 3 or _life <= 0.0:
		modulate.a = maxf(modulate.a - delta * 3.0, 0.0)
		if modulate.a <= 0.0:
			queue_free()


func _check_hits() -> void:
	var dmg := int(THROWABLES.get(item, {}).get("damage", 3))
	for n in get_tree().get_nodes_in_group("zombies"):
		var z := n as Node2D
		if z == null or _hit.has(z) or z.is_queued_for_deletion():
			continue
		if ("dying" in z and bool(z.get("dying"))) or ("begging" in z and bool(z.get("begging"))):
			continue
		if absf(z.global_position.x - global_position.x) < 22.0 and global_position.y > z.global_position.y - 70.0 and global_position.y < z.global_position.y + 10.0:
			_hit[z] = true
			_pierce -= 1
			if "last_hit_kind" in z:
				z.last_hit_kind = "throw"
			if z.has_method("take_damage"):
				z.take_damage(dmg)
			if z.has_method("knock_down"):
				z.knock_down(dir)
			var fx := PresentationPort.fx(self)
			if fx:
				fx.shake(4.0, 0.1)
			if _pierce <= 0:
				vel = Vector2(-dir * 80.0, -160.0)
				_landed = 1
				return
