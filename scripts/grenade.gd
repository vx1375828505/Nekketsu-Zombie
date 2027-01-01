class_name Grenade
extends CharacterBody2D
# 手雷：抛物线投掷，落地后 1.5s 引信闪烁，然后 AOE 爆炸（半径 80，伤害 8）。

const GRAVITY := 980.0
const THROW_X := 400.0
const THROW_UP := 300.0
const FUSE_TIME := 1.5
const BLAST_RADIUS := 80.0
const BLAST_DAMAGE := 8.0

var _fuse_timer := 0.0
var _fuse_started := false
var _blink_timer := 0.0
var _exploded := false

@onready var body_rect: ColorRect = $Body
var _spr: Sprite2D


func _ready() -> void:
	# V3.1 用像素手雷图代替绿色方块
	var tex_path := VisualFrameRules.item_texture_path("weapon_grenade")
	if VisualAssets.has(tex_path):
		_spr = Sprite2D.new()
		_spr.texture = VisualAssets.texture(tex_path)
		_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_spr.scale = Vector2(1.6, 1.6)
		add_child(_spr)
		body_rect.color = Color(0, 0, 0, 0)


func setup(d: Vector2) -> void:
	velocity = d.normalized() * THROW_X + Vector2.UP * THROW_UP


func _physics_process(delta: float) -> void:
	if _exploded:
		return
	if not is_on_floor():
		velocity.y += GRAVITY * delta
	move_and_slide()
	if _spr:
		if not is_on_floor():
			_spr.rotation += 14.0 * delta * signf(velocity.x)
		_spr.modulate = Color(1, 0.3, 0.3) if (_fuse_started and fmod(_blink_timer, 0.2) < 0.1) else Color.WHITE

	# 落地 → 启动引信
	if not _fuse_started and is_on_floor():
		_fuse_started = true
		_fuse_timer = FUSE_TIME

	if _fuse_started:
		_fuse_timer -= delta
		# 引信闪烁警告
		_blink_timer += delta
		body_rect.visible = fmod(_blink_timer, 0.2) < 0.1
		if _fuse_timer <= 0.0:
			_explode()


func _explode() -> void:
	if _exploded:
		return
	_exploded = true
	body_rect.visible = false
	if _spr:
		_spr.visible = false
	# AOE 伤害：对半径内所有丧尸（精英 / Boss 也会被炸）
	for z in get_tree().get_nodes_in_group("zombies"):
		if z is Node2D and z.has_method("take_damage") and not z.is_queued_for_deletion():
			if "dying" in z and bool(z.get("dying")):
				continue
			if global_position.distance_to(z.global_position) <= BLAST_RADIUS:
				if "last_hit_kind" in z:
					z.last_hit_kind = "explosion"
				z.take_damage(int(BLAST_DAMAGE))
	for h in get_tree().get_nodes_in_group("stage_hazards"):
		if is_instance_valid(h) and not h.is_queued_for_deletion() and h.has_method("take_damage") and h.global_position.distance_to(global_position) <= BLAST_RADIUS + 16.0:
			h.take_damage(2)
	# V3.1 爆炸视觉：火球 + 烟 + 冲击波圈 + 碎片 + 震屏（原来是一个橙色方块）
	var fxn := PresentationPort.fx(self)
	if fxn and fxn.has_method("explosion"):
		fxn.explosion(global_position, BLAST_RADIUS)
	queue_free()
