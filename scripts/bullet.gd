class_name Bullet
extends Area2D
# 子弹：直线飞行，命中丧尸造成伤害。速度/颜色按武器区分。
# V3.1：画成发光拖尾（曳光弹），不再是一个色块

var dir := Vector2.RIGHT
var damage := 2
var speed := 640.0
var life := 2.0
var _col := Color(1.0, 0.9, 0.3)
var _trail := 18.0
var _age := 0.0

@onready var rect: ColorRect = $Rect

func setup(d: Vector2, dmg: int, spd: float = 640.0, weapon_name: String = "") -> void:
	dir = d
	damage = dmg
	speed = spd
	match weapon_name:
		"machine_gun":
			_col = Color(1.0, 0.75, 0.25)   # 机枪 → 橙黄长拖尾
			_trail = 28.0
		"shotgun":
			_col = Color(1.0, 0.5, 0.15)    # 霰弹 → 橙短粗
			_trail = 10.0
		_:
			_col = Color(1.0, 0.92, 0.45)   # 手枪 → 黄
			_trail = 18.0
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
	# 拖尾刚射出时短，飞出后拉满
	var L := minf(_trail, 6.0 + _age * speed)
	draw_line(Vector2(-L, 0), Vector2(0, 0), Color(_col.r, _col.g, _col.b, 0.35), 5.0)
	draw_line(Vector2(-L * 0.8, 0), Vector2(0, 0), _col, 2.6)
	draw_line(Vector2(-L * 0.35, 0), Vector2(1.5, 0), Color(1, 1, 0.92), 1.6)


func _on_hit(body: Node2D) -> void:
	if body.has_method("take_damage"):
		body.take_damage(damage)
	queue_free()
