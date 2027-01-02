class_name Zombie
extends CharacterBody2D
# 丧尸：三种类型（步行 / 疾跑 / 胖子），追踪玩家并近身撕咬
# 附带随机荒谬行为：发呆 / 整理头发 / 互殴 / 偷吃

enum Type { WALKER, RUNNER, FAT, DELINQUENT, BOSOZOKU }

const GRAVITY := 980.0
const WALK_SPEED := 70.0
const RUN_SPEED := 155.0
const FAT_SPEED := 45.0

var ztype: Type = Type.WALKER
var hp := 3
var max_hp: int = 3  # V1.1 记录最大血量
var speed := WALK_SPEED
var player: Node2D = null
var attack_cooldown := 0.0
var dying := false

# ---- V1.1 收服系统 ----
var begging: bool = false  # 是否处于求饶状态
const CAPTURE_THRESHOLD := 2  # 求饶血量阈值（0 < hp <= 2 且最后一击为近战）

# ---- V1.1 FAT 特殊攻击：撕咬突进 ----
var special_cooldown: float = 0.0  # 特殊攻击冷却
const SPECIAL_INTERVAL := 3.0  # 特殊攻击间隔（秒）
var lunging: bool = false  # 是否正在突进撕咬
var lunge_timer: float = 0.0  # 突进持续计时
const LUNGE_DURATION := 0.3  # 突进持续时间
const LUNGE_SPEED := 350.0  # 突进速度
const LUNGE_RANGE := 80.0  # 触发突进的距离阈值
const INFECT_CHANCE := 0.4  # 撕咬命中后触发半尸化的概率（40%）
var lunge_dir: float = 1.0  # 突进方向
var bit_player: bool = false  # 本次突进是否已咬中（避免重复伤害）

# ---- V1.3 吸血系统（所有 Zombie 类型生效，比例读取 EnemyDefs）----
var lifesteal_rate: float = 0.05        # 小怪5% / 精英8% / Boss10%
var _heal_tween: Tween                   # 回血泛绿反馈 tween（与受击闪红区分）

# ---- V1.3 能力数值档位（乘数层叠加，不推翻 V1.0 常量）----
var _type_name: String = "walker"
var base_ability: float = 0.5
var burst_ability: float = 2.0
var current_ability: float = 0.5

# ---- V1.3 AI：躲避 ----
var dodge_cooldown_timer: float = 0.0
var dodge_cooldown: float = 1.5
var dodge_chance: float = 0.40
var hit_streak_threshold: int = 3
var consecutive_hits: int = 0
var is_dodging: bool = false
var dodge_dir: float = 1.0
var _dodge_timer: float = 0.0
const DODGE_DURATION := 0.3
const DODGE_SPEED_MULT := 1.8

# ---- V1.3 AI：扛伤（后撤 / 硬直抗性 / 霸体帧）----
var stun_resist: float = 0.0
var super_armor: bool = false
var _knockback_timer: float = 0.0
var _knockback_vx: float = 0.0
const KNOCKBACK_SPEED := 30.0
const KNOCKBACK_DURATION := 0.1

# ---- V1.3 AI：包围 ----
var _zid: float = 0.0
var _surround_role: float = 0.0
const SURROUND_HORDE := 3
const SURROUND_RANGE := 200.0
const SURROUND_Y := 20.0

# ---- V1.3 AI：疾跑冲锋爆发（runner 专用）----
var dash_cooldown_timer: float = 0.0
var dash_state: String = "none"   # none / telegraph / dash
var _dash_timer: float = 0.0
var dash_dir: float = 1.0
var runner_dashing: bool = false
const DASH_COOLDOWN := 4.0
const DASH_RANGE := 150.0
const DASH_TELEGRAPH := 0.4
const DASH_DURATION := 0.25
const DASH_SPEED_MULT := 2.5
const DASH_DAMAGE_MULT := 1.5
var _eye_orig_l: Color = Color(1, 1, 1)
var _eye_orig_r: Color = Color(1, 1, 1)

# ---- V1.3 同类互殴吞噬回血 ----
var _brawl_heal_accum: float = 0.0

# 荒谬行为状态机：none / zone_out / fix_hair / brawl / snack / look_at_watch / argue
var silly_state := "none"
var silly_timer := 0.0
var _silly_tween: Tween

# =====================================================================
# V2.1 人形敌（DELINQUENT / BOSOZOKU）：人味化行为
# 求饶/逃跑/内讧/发呆 + 打残收服援护
# =====================================================================
var humanoid: bool = false          # 是否人形敌
var can_flee: bool = false          # 是否会逃跑
var flee_hp_ratio: float = 0.3      # 逃跑触发血量比例
var personality: String = ""        # 收服援护性格标签
var fleeing: bool = false          # 逃跑状态
var _flee_timer: float = 0.0
var _brawl_partner: Node2D = null  # 本次互殴对象（用于内讧记仇）
const FLEE_DURATION := 2.0
const FLEE_SPEED_MULT := 1.3
const FLEE_MELEE_TO_BEG_CHANCE := 0.40
# 生气（内讧记仇）
var _angry: bool = false
var _anger_timer: float = 0.0
var _angry_target: Node2D = null
const ANGER_SPEED_MULT := 1.2
const ANGER_DURATION := 3.0
# BOSOZOKU 冲刺攻击（独立于 runner dash）
var _boso_dash_cooldown: float = 0.0
var _boso_dash_state: String = "none"   # none / telegraph / dash / recover
var _boso_dash_timer: float = 0.0
var _boso_dash_dir: float = 1.0
const BOSO_DASH_TELEGRAPH := 0.5
const BOSO_DASH_DURATION := 0.3
const BOSO_DASH_SPEED_MULT := 2.8
const BOSO_DASH_COOLDOWN := 5.0
const BOSO_DASH_RECOVER := 0.5
const BOSO_DASH_RANGE := 140.0
const BOSO_DASH_DAMAGE := 25.0

var _anim_time := 0.0
var _hurt_tween: Tween

# ---- V3.2 变异 / 伤害来源 / 死法 ----
var mutant_id := ""                 # 变异种 id（EnemyDefs.MUTANTS），空 = 普通丧尸
var mutation: ZombieMutation = null
var contact_damage := 10            # 贴身抓挠伤害
var last_hit_kind := "bullet"       # 这一下是什么打的：bullet / melee / explosion / lightning / fire / electric / throw
var _death_kind := "bullet"

@onready var visual: Node2D = $Visual
@onready var head: Node2D = $Visual/Head
@onready var body_rect: ColorRect = $Visual/Body
@onready var eye_l: ColorRect = $Visual/Head/EyeL
@onready var eye_r: ColorRect = $Visual/Head/EyeR
@onready var arm_l: Node2D = $Visual/ArmL
@onready var arm_r: Node2D = $Visual/ArmR
@onready var leg_l: Node2D = $Visual/LegL
@onready var leg_r: Node2D = $Visual/LegR
@onready var beg_label: Label = $Visual/BegLabel
@onready var mouth: ColorRect = $Visual/Head/Mouth

signal died(z: Node2D)

# ---- V3.0 换皮：真正画出来的丧尸（ashuuya「128x128 2D Zombies」，CC0，见 CREDITS.md）----
# 原来的色块身体（Head/Body/Arm/Leg）还留着给旧动画代码用，只是不显示。
const SKIN_BASE_SCALE := 0.46     # 帧里人物约 125 像素高 → 约 58 世界单位，和主角差不多高
const SKIN_FRAME := Vector2(120, 140)
const SKIN_ANCHOR_X := 44.0
static var _skin_frames_cache: Dictionary = {}
var skin: AnimatedSprite2D = null
var _attack_anim_timer := 0.0


static func _skin_frames(skin_name: String) -> SpriteFrames:
	if _skin_frames_cache.has(skin_name):
		return _skin_frames_cache[skin_name]
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	for anim in ["walk", "attack"]:
		var tex := VisualAssets.texture(VisualFrameRules.zombie_skin_path(skin_name, anim))
		if tex == null:
			continue
		sf.add_animation(anim)
		sf.set_animation_speed(anim, 7.0 if anim == "walk" else 9.0)
		sf.set_animation_loop(anim, true)
		var n := VisualFrameRules.sheet_frame_count(tex.get_width(), SKIN_FRAME.x)
		for i in n:
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = VisualFrameRules.sheet_frame_region(i, SKIN_FRAME)
			sf.add_frame(anim, at)
	_skin_frames_cache[skin_name] = sf
	return sf


# 根据类型选皮肤：普通 = 绿皮 / 灰皮随机，疾跑 = 女高中生，胖子 = 放大的灰皮，
# 不良少年 = 绿皮染深，暴走族 = 灰皮染红
# Muse batch26: only unarmoured green walkers use this pair.
# Reuse the active skin node. Its cached walk/attack frames remain unchanged.
var _impact_active := false
var _impact_home := Transform2D.IDENTITY
var _impact_original: SpriteFrames

func _restore_impact() -> void:
	if not _impact_active:
		return
	_impact_active = false
	skin.transform = _impact_home
	skin.flip_h = false
	skin.sprite_frames = _impact_original
	skin.play("walk")

func _show_impact() -> void:
	if skin == null or ztype != Type.WALKER or mutant_id != "" or humanoid or _thrown_t >= 0.0:
		return
	var repeat := _impact_active
	_restore_impact()
	if skin.sprite_frames != _skin_frames("green"):
		return
	var tex: Texture2D = preload("res://assets/reactions/ordinary_fb2_multi_shake.webp") if repeat else preload("res://assets/reactions/ordinary_fb1_hit_stagger.webp")
	var foot := Vector2(577, 1940) if repeat else Vector2(551, 1957)
	var height := 1803.0 if repeat else 1875.0
	_impact_home = skin.transform
	_impact_original = skin.sprite_frames
	_impact_active = true
	var frame := SpriteFrames.new()
	frame.add_frame("default", tex)
	skin.sprite_frames = frame
	skin.play("default")
	# Source art looks left; the walker's local forward axis is +X.
	skin.flip_h = true
	skin.scale = Vector2.ONE * (125.0 * SKIN_BASE_SCALE / height)
	skin.position = Vector2(0, 20) - Vector2(tex.get_width() - foot.x, foot.y) * skin.scale

func _impact_follow() -> void:
	if not _impact_active or not is_instance_valid(skin) or dying:
		return
	var follow := preload("res://assets/reactions/ordinary_hurt_mid2.webp")
	var next := SpriteFrames.new()
	next.add_frame("default", follow)
	skin.sprite_frames = next
	skin.scale = Vector2.ONE * (125.0 * SKIN_BASE_SCALE / 1494.0)
	skin.position = Vector2(0,20) - Vector2(follow.get_width()-812,1548) * skin.scale

func _apply_skin() -> void:
	_restore_impact()
	var skin_name := "green"
	var size_mult := 1.0
	var tint := Color.WHITE
	if skin and is_instance_valid(skin):
		skin.queue_free()
		skin = null
	match ztype:
		Type.WALKER:
			skin_name = "green" if randf() < 0.6 else "gray"
		Type.RUNNER:
			skin_name = "girl"
			size_mult = 0.95
		Type.FAT:
			skin_name = "gray"
			size_mult = 1.3
			tint = Color(1.0, 0.85, 0.75)
		Type.DELINQUENT:
			skin_name = "green"
			tint = Color(0.7, 0.75, 0.95)
		Type.BOSOZOKU:
			skin_name = "gray"
			size_mult = 1.1
			tint = Color(1.0, 0.6, 0.6)
	for c in visual.get_children():
		if c is CanvasItem and c != beg_label:
			(c as CanvasItem).visible = false
	skin = AnimatedSprite2D.new()
	skin.name = "Skin"
	skin.sprite_frames = _skin_frames(skin_name)
	skin.centered = false
	skin.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	skin.self_modulate = tint
	# 抵消原来按类型拉伸的 Visual 比例（胖子原来横向拉 1.7 倍会变形）
	var vs := visual.scale.abs()
	var k := SKIN_BASE_SCALE * size_mult
	skin.scale = Vector2(k / maxf(vs.x, 0.01), k / maxf(vs.y, 0.01))
	skin.position = Vector2(-SKIN_ANCHOR_X * skin.scale.x, -(SKIN_FRAME.y - 2) * skin.scale.y + 20.0 / maxf(vs.y, 0.01))
	if mutant_id != "":
		var md := EnemyDefs.get_mutant_def(mutant_id)
		skin.sprite_frames = _skin_frames(String(md.get("skin", skin_name)))
		skin.self_modulate = md.get("tint", Color.WHITE)
		var k2 := SKIN_BASE_SCALE * float(md.get("size", 1.0))
		skin.scale = Vector2(k2 / maxf(vs.x, 0.01), k2 / maxf(vs.y, 0.01))
		skin.position = Vector2(-SKIN_ANCHOR_X * skin.scale.x, -(SKIN_FRAME.y - 2) * skin.scale.y + 20.0 / maxf(vs.y, 0.01))
	skin.play("walk")
	skin.speed_scale = randf_range(0.85, 1.15)
	visual.add_child(skin)
	visual.move_child(skin, 0)


func _update_skin(delta: float, moving: bool) -> void:
	if skin == null:
		return
	if _impact_active:
		return
	_attack_anim_timer = maxf(_attack_anim_timer - delta, 0.0)
	var near := false
	if player and is_instance_valid(player) and not player.dead:
		near = absf(player.global_position.x - global_position.x) < 56.0
	if mutation and mutation.state != "":
		near = true   # 变异能力发动时摆攻击姿势
	if _attack_anim_timer > 0.0 or near or lunging:
		if skin.animation != "attack":
			skin.play("attack")
	elif moving:
		if skin.animation != "walk" or not skin.is_playing():
			skin.play("walk")
	else:
		skin.play("walk")
		skin.pause()
		skin.frame = 0


func _ready() -> void:
	# 丧尸前伸姿势：手臂从下垂转到指向身前(+x 本地方向)
	arm_l.rotation = 1.45
	arm_r.rotation = 1.45
	# V4.0 像素接地阴影（去贴纸漂浮感，保持原像素风格）
	var sh := Polygon2D.new()
	sh.name = "ContactShadow"
	var pts := PackedVector2Array()
	for i in 12:
		var a := TAU * float(i) / 12.0
		pts.append(Vector2(cos(a) * 14.0, sin(a) * 4.5))
	sh.polygon = pts
	sh.color = Color(0.0, 0.0, 0.0, 0.36)
	sh.position = Vector2(0, 26.0)
	sh.z_index = -1
	add_child(sh)
	_setup_hp_bar()


func setup(t: Type, target: Node2D) -> void:
	ztype = t
	player = target
	match t:
		Type.WALKER:
			hp = 3
			speed = WALK_SPEED
			body_rect.color = Color(0.52, 0.38, 0.72)
			visual.scale = Vector2.ONE
		Type.RUNNER:
			hp = 2
			speed = RUN_SPEED
			body_rect.color = Color(0.18, 0.66, 0.44)
			visual.scale = Vector2(0.8, 0.85)
		Type.FAT:
			hp = 14
			speed = FAT_SPEED
			body_rect.color = Color(0.62, 0.42, 0.22)
			visual.scale = Vector2(1.7, 1.15)
		Type.DELINQUENT:
			# V2.1 丧尸化不良少年：学兰黑制服 + 飞机头
			hp = 5
			speed = 90
			body_rect.color = Color(0.15, 0.15, 0.2)
			visual.scale = Vector2.ONE
			head.scale.y = 1.3
		Type.BOSOZOKU:
			# V2.1 丧尸化暴走族：特攻服深色 + 染红眼
			hp = 8
			speed = 130
			body_rect.color = Color(0.25, 0.1, 0.1)
			visual.scale = Vector2(1.1, 1.05)
			eye_l.color = Color(1.0, 0.25, 0.2)
			eye_r.color = Color(1.0, 0.25, 0.2)
	max_hp = hp

	# V1.3：从 EnemyDefs 数据驱动读取能力档位 / 吸血 / 躲避参数
	# 注意：hp/speed 仍使用上方 V1.0 既有常量赋值，此处只做乘数层/标注层叠加
	match t:
		Type.WALKER:
			_type_name = "walker"
		Type.RUNNER:
			_type_name = "runner"
		Type.FAT:
			_type_name = "fat"
		Type.DELINQUENT:
			_type_name = "delinquent"
		Type.BOSOZOKU:
			_type_name = "bosozoku"
	var def: Dictionary = EnemyDefs.get_normal_def(_type_name)
	contact_damage = int(def.get("damage", 10))
	lifesteal_rate = float(def.get("lifesteal_rate", 0.05))
	dodge_chance = float(def.get("dodge_chance", 0.40))
	dodge_cooldown = float(def.get("dodge_cooldown", 1.5))
	stun_resist = float(def.get("stun_resist", 0.0))
	super_armor = bool(def.get("super_armor", false))
	hit_streak_threshold = int(def.get("hit_streak_threshold", 3))
	base_ability = float(def.get("ability", 0.5))
	burst_ability = float(def.get("burst_ability", 2.0))
	current_ability = base_ability
	# V2.1 人形敌参数
	humanoid = bool(def.get("humanoid", false))
	can_flee = bool(def.get("can_flee", false))
	flee_hp_ratio = float(def.get("flee_hp_ratio", 0.3))
	if ztype == Type.DELINQUENT:
		personality = "懦弱小弟"
	elif ztype == Type.BOSOZOKU:
		personality = "暴躁大哥"
	_zid = randf() * TAU
	_surround_role = randf()
	# 记录眼睛原色（冲锋前摇会临时染红，结束后恢复）
	_eye_orig_l = eye_l.color
	_eye_orig_r = eye_r.color
	depth_y = randf_range(-34.0, 26.0)
	z_index = 20 + int(depth_y)
	_apply_skin()


func _physics_process(delta: float) -> void:
	if dying:
		velocity = Vector2.ZERO
		return
	if _thrown_t >= 0.0:
		_process_thrown(delta)
		return
	# V3.3 状态：冻住时原地不动
	_tick_status(delta)
	if _frozen_t > 0.0:
		velocity.x = 0.0
		if not is_on_floor():
			velocity.y += GRAVITY * delta
		move_and_slide()
		return
	if begging:
		# 求饶状态：不追踪不攻击，只维持重力与碰撞，保持跪姿
		if not is_on_floor():
			velocity.y += GRAVITY * delta
		velocity.x = 0.0
		move_and_slide()
		return
	if not is_on_floor():
		velocity.y += GRAVITY * delta
	attack_cooldown = maxf(attack_cooldown - delta, 0.0)
	special_cooldown = maxf(special_cooldown - delta, 0.0)
	dodge_cooldown_timer = maxf(dodge_cooldown_timer - delta, 0.0)
	dash_cooldown_timer = maxf(dash_cooldown_timer - delta, 0.0)
	_boso_dash_cooldown = maxf(_boso_dash_cooldown - delta, 0.0)
	# V2.1 内讧记仇：怒气计时到期自动解除
	if _angry:
		_anger_timer -= delta
		if _anger_timer <= 0.0:
			_angry = false
			_angry_target = null

	var want_track: bool = player and is_instance_valid(player) and not player.dead
	var dir := 0.0
	if want_track:
		dir = signf(player.global_position.x - global_position.x)
		_tick_25d_and_telegraph(delta)
	# V2.1 生气时若记仇对象仍在，优先朝它移动（否则朝玩家）
	if _angry and _angry_target and is_instance_valid(_angry_target):
		var zt: Zombie = _angry_target as Zombie
		if zt and not zt.dying:
			dir = signf(zt.global_position.x - global_position.x)

	# V1.3 疾跑冲锋状态机（前摇红眼 / 高速冲锋），在普通追踪之前驱动
	_process_runner_dash(delta, want_track)
	# V2.1 BOSOZOKU 冲刺攻击状态机
	_process_bosozoku_dash(delta, want_track)

	if silly_state != "none":
		# 荒谬行为进行中：不追踪玩家、不攻击
		velocity.x = 0.0
		silly_timer -= delta
		_update_silly_anim(delta)
		if silly_timer <= 0.0:
			_end_silly()
	else:
		# V2.1 人形敌：残血逃跑（仅 can_flee 类型），优先于 silly/普通追踪
		_try_start_flee(delta)
		if fleeing:
			_update_flee(delta, want_track)
		else:
			_maybe_start_silly(delta, dir)
		if not fleeing and silly_state == "none":
			if dash_state == "telegraph":
				# 冲锋前摇：僵住蓄力（红眼在 _process_runner_dash 中处理）
				velocity.x = 0.0
			elif is_dodging:
				# V1.3 躲避：侧移优先，覆盖普通追踪
				_process_dodge_move(delta)
			elif _boso_dash_state != "none":
				# V2.1 BOSOZOKU 冲刺：速度由 _process_bosozoku_dash 覆盖
				pass
			elif _knockback_timer > 0.0:
				# V1.3 扛伤：受击后撤窗口
				_knockback_timer -= delta
				velocity.x = _knockback_vx
			else:
				velocity.x = dir * speed
				if _angry:
					# V2.1 内讧记仇：生气时速度 ×1.2
					velocity.x = dir * speed * ANGER_SPEED_MULT
				if runner_dashing:
					# V1.3 爆发：冲锋速度叠加（speed × 2.5）
					velocity.x = dash_dir * speed * DASH_SPEED_MULT
				if dir != 0.0:
					visual.scale.x = dir * absf(visual.scale.x)
				if want_track and attack_cooldown <= 0.0 \
						and _boso_dash_state == "none" \
						and absf(player.global_position.x - global_position.x) < 42.0 \
						and absf(player.global_position.y - global_position.y) < 64.0:
					var contact_dmg := contact_damage
					if runner_dashing:
						# 爆发状态接触伤害 × 1.5
						contact_dmg = int(round(float(contact_damage) * DASH_DAMAGE_MULT))
					player.take_damage(contact_dmg)
					attack_cooldown = 1.0
					# V1.3 吸血：玩家未死亡则按实际造成伤害回血
					if not player.dead:
						apply_lifesteal(contact_dmg)
		# V1.3 包围：成群时部分丧尸叠加上下包抄视觉偏移
		if silly_state == "none" and not is_dodging and not fleeing and _boso_dash_state == "none":
			_apply_surround_offset(delta, want_track)

	# ---- V1.1 FAT 撕咬突进：覆盖正常追踪速度（不干扰 begging/silly 状态）----
	if mutation == null or mutation.kind in ["vampire", "armored"]:
		_process_lunge(delta)
	# ---- V3.2 变异能力：发动时接管移动 ----
	if mutation and silly_state == "none" and not fleeing:
		mutation.process(delta)
	# V1.3 能力档位随爆发状态更新
	_update_current_ability()

	if _slow_t > 0.0:
		velocity.x *= 0.5
	move_and_slide()
	if silly_state == "none":
		_update_walk_anim(delta, velocity.x != 0.0)
	_update_skin(delta, velocity.x != 0.0)


func _maybe_start_silly(delta: float, dir: float) -> void:
	if dir == 0.0:
		return
	# V2.1 人形敌所有 silly 行为触发概率 ×1.5（人味更浓）
	var silly_mult := 1.5 if humanoid else 1.0
	# 5%/秒 发呆；2%/秒 偷吃
	if randf() < 0.05 * silly_mult * delta:
		_start_zone_out()
	elif randf() < 0.02 * silly_mult * delta:
		_start_snack()
	# V2.1 人形敌专属荒谬行为：看表 2%/秒；对空气争论 3%/秒
	if humanoid and silly_state == "none":
		if randf() < 0.02 * delta:
			_start_look_at_watch()
		elif randf() < 0.03 * delta:
			_start_argue()
	if silly_state == "none":
		_try_brawl(delta)


func _start_zone_out() -> void:
	silly_state = "zone_out"
	silly_timer = 1.5
	velocity.x = 0.0
	eye_l.rotation = 0.6
	eye_r.rotation = 0.6


func _start_snack() -> void:
	silly_state = "snack"
	silly_timer = 1.0
	velocity.x = 0.0


# V2.1 人形敌：抬腕看表
func _start_look_at_watch() -> void:
	silly_state = "look_at_watch"
	silly_timer = 1.2
	velocity.x = 0.0
	arm_l.rotation = -2.5  # 抬腕
	head.rotation = 0.2    # 微低


# V2.1 人形敌：对着空气争论
func _start_argue() -> void:
	silly_state = "argue"
	silly_timer = 1.5
	velocity.x = 0.0
	mouth.scale = Vector2(1.5, 1.5)  # 嘴巴大张


func _start_brawl() -> void:
	silly_state = "brawl"
	silly_timer = 1.0
	velocity.x = 0.0
	_brawl_heal_accum = 0.0  # V1.3 互殴吞噬回血累计器
	# V2.1 人形敌互殴时互相"吵嘴"
	if humanoid:
		var lines := ["看什么看！", "想干架？", "你瞅啥！"]
		_speak(lines[randi() % lines.size()], 1.0)


func _try_brawl(delta: float) -> void:
	# 默认 3%/秒，与身边 40px 内的另一只丧尸互殴；人形敌 8%/秒、60px
	var brawl_rate := 0.03
	var best := 40.0
	if humanoid:
		brawl_rate = 0.08
		best = 60.0
	if randf() >= brawl_rate * delta:
		return
	var par := get_parent()
	if par == null:
		return
	var other: Zombie = null
	for c in par.get_children():
		if c == self or not c is Zombie:
			continue
		var z: Zombie = c
		if z.dying or z.silly_state != "none":
			continue
		var d := absf(z.global_position.x - global_position.x)
		if d < best:
			best = d
			other = z
	if other != null:
		_brawl_partner = other  # V2.1 记录互殴对象（用于内讧记仇）
		_start_brawl()
		other._start_brawl()


func _end_silly() -> void:
	eye_l.rotation = 0.0
	eye_r.rotation = 0.0
	head.rotation = 0.0
	var was_brawl: bool = (silly_state == "brawl")
	if silly_state == "zone_out" and randf() < 0.30:
		# 发呆后 30% 概率整理头发
		silly_state = "fix_hair"
		silly_timer = 0.8
		if _silly_tween and _silly_tween.is_valid():
			_silly_tween.kill()
		_silly_tween = create_tween()
		_silly_tween.tween_property(arm_l, "rotation", -1.2, 0.2)
		return
	silly_state = "none"
	arm_l.rotation = 1.45
	arm_r.rotation = 1.45
	mouth.scale = Vector2.ONE  # V2.1 复位 argue 张大的嘴
	if _silly_tween and _silly_tween.is_valid():
		_silly_tween.kill()
	# V2.1 人形敌互殴结束后 30% 概率进入"生气"（记仇）
	if was_brawl and humanoid and randf() < 0.30:
		_angry = true
		_anger_timer = ANGER_DURATION
		_angry_target = _brawl_partner


func _update_silly_anim(delta: float) -> void:
	_anim_time += delta
	match silly_state:
		"zone_out":
			visual.rotation = sin(_anim_time * 5.0) * 0.1
			visual.position.y = 0.0
		"fix_hair":
			visual.rotation = 0.0
			visual.position.y = 0.0
		"brawl":
			visual.rotation = 0.0
			visual.position.y = 0.0
			arm_l.rotation = 1.45 + sin(_anim_time * 22.0) * 0.5
			arm_r.rotation = 1.45 + sin(_anim_time * 22.0 + PI) * 0.5
			# V1.3 同类互殴吞噬：brawl 期间每秒回复 1 血（不超过 max_hp）
			_brawl_heal_accum += delta
			if _brawl_heal_accum >= 1.0:
				_brawl_heal_accum -= 1.0
				if hp < max_hp:
					hp = mini(hp + 1, max_hp)
		"snack":
			visual.rotation = 0.0
			head.rotation = 0.35 + sin(_anim_time * 12.0) * 0.05
			visual.position.y = 0.0
		"look_at_watch":
			# V2.1 抬腕看表：手臂上举（_start 已设 arm_l=-2.5），身体基本静止
			visual.rotation = 0.0
			visual.position.y = 0.0
		"argue":
			# V2.1 对空气争论：身体左右摇晃
			visual.rotation = sin(_anim_time * 8.0) * 0.15
			visual.position.y = 0.0


func _update_walk_anim(delta: float, moving: bool) -> void:
	_anim_time += delta
	var k := 1.0 - exp(-12.0 * delta)
	if moving:
		var ph := _anim_time * TAU / 0.45
		var t_ll := sin(ph) * 0.35
		var t_rl := sin(ph + PI) * 0.35
		leg_l.rotation = lerp_angle(leg_l.rotation, t_ll, k)
		leg_r.rotation = lerp_angle(leg_r.rotation, t_rl, k)
		visual.position.y = sin(ph * 2.0) * 1.0
		visual.rotation = sin(ph) * 0.08
	else:
		leg_l.rotation = lerp_angle(leg_l.rotation, 0.0, k)
		leg_r.rotation = lerp_angle(leg_r.rotation, 0.0, k)
		visual.position.y = lerpf(visual.position.y, 0.0, k)
		visual.rotation = lerpf(visual.rotation, 0.0, k)


func take_damage(dmg: int, is_melee: bool = false) -> void:
	if dying or begging:
		return
	if is_melee and last_hit_kind == "bullet":
		last_hit_kind = "melee"
	if mutation:
		dmg = mutation.modify_damage(dmg, is_melee)
	if champion_affix == "iron":
		dmg = maxi(1, int(round(float(dmg) * 0.70)))
	if telegraph_timer > 0.0:
		dmg = maxi(dmg + 1, int(ceil(float(dmg) * 1.35)))
		telegraph_timer = 0.0
		var fx_c := PresentationPort.fx(self)
		if fx_c and fx_c.has_method("text"):
			fx_c.text(global_position + Vector2(0, -64 + depth_y), "破招 COUNTER!", Color(1.0, 0.88, 0.22))
		PresentationPort.play_sound("crit_hit", 0.0, 0.06)
		var bus_c := PresentationPort.bus(self)
		if bus_c:
			bus_c.counter.emit(global_position, player if is_instance_valid(player) else null, self)
	_death_kind = last_hit_kind
	last_hit_kind = "bullet"
	hp -= dmg
	_refresh_hp_bar()
	if champion_affix == "thunder" and hp > 0 and randf() < 0.25 and is_instance_valid(player) and global_position.distance_to(player.global_position) < 110.0:
		var fx_t := PresentationPort.fx(self)
		if fx_t and fx_t.has_method("zap"):
			fx_t.zap(global_position + Vector2(0, -24), player.global_position + Vector2(0, -24))
		if player.has_method("take_damage"):
			player.take_damage(4)
	var _fx := PresentationPort.fx(self)
	if _fx:
		_fx.hit(global_position + Vector2(0, -26), dmg, is_melee, hp <= 0)
	var bus := PresentationPort.bus(self)
	if bus:
		bus.hit_landed.emit(global_position + Vector2(0, -26), dmg, is_melee, DomainRules.is_crit(dmg, is_melee, hp <= 0), hp <= 0)
	# V2.1 人形敌受击：15% 概率弹出短痛呼气泡
	if humanoid and hp > 0 and randf() < 0.15:
		var hurt_lines := ["痛！", "哇！", "该死！"]
		_speak(hurt_lines[randi() % hurt_lines.size()], 0.5)
	# V1.3 扛伤：霸体帧不闪红（仅扣血）；普通丧尸受击闪红
	if not super_armor:
		# V3.0 受击闪白（街机格斗的打击感），再回原色
		visual.modulate = Color(3.0, 3.0, 3.0, 1.0)
		if _hurt_tween and _hurt_tween.is_valid():
			_hurt_tween.kill()
		if hp > 0 and dmg > 0:
			_show_impact()
		_hurt_tween = create_tween()
		_hurt_tween.tween_interval(0.07)
		_hurt_tween.tween_property(visual, "modulate", Color(1.0, 0.6, 0.6, 1.0), 0.0)
		_hurt_tween.tween_callback(_impact_follow)
		_hurt_tween.tween_interval(0.06)
		_hurt_tween.tween_callback(func() -> void:
			if is_instance_valid(self):
				_restore_impact()
				visual.modulate = Color.WHITE
		)
	# V1.3 扛伤：受击轻微后撤（霸体/死血不后撤；fat 有硬直抗性×(1-stun_resist)）
	if super_armor:
		_knockback_timer = 0.0
	elif hp > 0 and silly_state == "none":
		var facing: float = signf(visual.scale.x)
		if facing == 0.0:
			facing = 1.0
		_knockback_vx = -facing * KNOCKBACK_SPEED * (1.0 - stun_resist)
		_knockback_timer = KNOCKBACK_DURATION
		if humanoid:
			# V2.1 人形敌被击飞更夸张：身体旋转 ±0.3rad
			visual.rotation = -facing * 0.3
	# V2.1 荒谬行为进行中被命中：20% 概率被"惊醒"直接结束 silly 进入追击
	if hp > 0 and silly_state != "none" and randf() < 0.20:
		_end_silly()
	# V1.3 躲避：子弹命中触发（近战不触发），连续被命中达阈值强制躲避
	if not is_melee and hp > 0 and silly_state == "none":
		consecutive_hits += 1
		if dodge_cooldown_timer <= 0.0:
			if randf() < dodge_chance or consecutive_hits >= hit_streak_threshold:
				start_dodge()
	# V2.1 人形敌求饶血量阈值：普通 2，不良少年 3，暴走族 4
	var beg_threshold := CAPTURE_THRESHOLD
	if ztype == Type.DELINQUENT:
		beg_threshold = 3
	elif ztype == Type.BOSOZOKU:
		beg_threshold = 4
	if hp <= 0:
		if bus:
			var ekind := "mutant" if mutant_id != "" else "zombie"
			var eid := mutant_id if mutant_id != "" else _type_name
			bus.enemy_died.emit(ekind, eid, global_position, _death_kind)
		died.emit(self)
		if mutation:
			mutation.on_death()
		_start_death_anim()
	elif is_melee and hp > 0:
		if fleeing and randf() < FLEE_MELEE_TO_BEG_CHANCE:
			# V2.1 逃跑中被近战命中 40% 概率直接求饶
			_enter_begging()
		elif hp <= beg_threshold:
			# 最后一击为近战且残血进入求饶
			_enter_begging()


# ---- V1.1 求饶状态 ----
func _enter_begging() -> void:
	_restore_impact()
	begging = true
	silly_state = "none"
	if _silly_tween and _silly_tween.is_valid():
		_silly_tween.kill()
	if _hurt_tween and _hurt_tween.is_valid():
		_hurt_tween.kill()
	velocity = Vector2.ZERO
	visual.modulate = Color.WHITE
	# 下蹲跪姿
	visual.position.y = 10.0
	visual.scale.y = 0.75
	arm_l.rotation = -2.0
	arm_r.rotation = 2.0
	head.rotation = 0.2
	# 求饶指示
	beg_label.visible = true
	# V2.1 求饶台词气泡（人形敌更会求饶，普通丧尸也可出声）
	var beg_lines := ["饶命！", "我投降！", "别打了！", "大哥我错了！"]
	_speak(beg_lines[randi() % beg_lines.size()], 1.5)
	# 从 zombies 组移除：必杀/手雷 AOE 不再命中求饶丧尸
	remove_from_group("zombies")


# ---- V1.1 收服：返回援护数据并播放收服演出 ----
func capture() -> Dictionary:
	var dmg := 10
	var nm := "Walker"
	match ztype:
		Type.RUNNER:
			dmg = 8
			nm = "Runner"
		Type.FAT:
			dmg = 18
			nm = "FAT"
		Type.DELINQUENT:
			dmg = 12
			nm = "Delinquent"
		Type.BOSOZOKU:
			dmg = 20
			nm = "Bosozoku"
		_:
			dmg = 10
			nm = "Walker"
	var start_scale: Vector2 = visual.scale
	var t := create_tween()
	t.tween_property(visual, "scale", start_scale * 1.3, 0.15)
	t.tween_property(visual, "scale", start_scale, 0.15)
	t.tween_callback(func() -> void:
		if is_instance_valid(self):
			queue_free()
	)
	var ret := {"type": ztype, "name": nm, "damage": dmg}
	# V2.1 人形敌援护：携带性格标签
	if humanoid:
		ret["humanoid"] = true
		ret["personality"] = personality
	return ret


func _start_death_anim() -> void:
	_restore_impact()
	dying = true
	silly_state = "none"
	velocity = Vector2.ZERO
	if _hurt_tween and _hurt_tween.is_valid():
		_hurt_tween.kill()
	if _silly_tween and _silly_tween.is_valid():
		_silly_tween.kill()
	# V2.1 人形敌死亡 20% 概率说出最后遗言
	if humanoid and randf() < 0.20:
		var last_words := ["我还会回来的...", "老大..."]
		_speak(last_words[randi() % last_words.size()], 1.0)
	remove_from_group("zombies")
	_play_death_style(_death_kind)


# ---- V3.2 不同死法：枪打出血倒地 / 拳脚打飞 / 炸飞 / 雷劈成灰 / 烧焦 / 电抽搐 ----
func _play_death_style(kind: String) -> void:
	var fx := PresentationPort.fx(self)
	var f := signf(visual.scale.x)
	if f == 0.0:
		f = 1.0
	var t := create_tween()
	match kind:
		"explosion", "throw":
			# 炸飞：往后上方飞出去打转，落地再消失
			var away := -f
			if player and is_instance_valid(player):
				away = signf(global_position.x - player.global_position.x)
			t.set_parallel(true)
			t.tween_property(self, "global_position:x", global_position.x + away * randf_range(70, 120), 0.6).set_ease(Tween.EASE_OUT)
			t.tween_property(visual, "position:y", -60.0, 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
			t.tween_property(visual, "rotation", away * TAU * 1.5, 0.6)
			t.chain().tween_property(visual, "position:y", 0.0, 0.3).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
			t.tween_property(visual, "modulate:a", 0.0, 0.4)
		"lightning", "fire":
			# 劈焦 / 烧焦：变黑 → 原地碎成灰
			visual.modulate = Color(0.12, 0.1, 0.1)
			t.tween_interval(0.35)
			t.tween_callback(func() -> void:
				if fx and fx.has_method("ash"):
					fx.ash(global_position + Vector2(0, -26)))
			t.tween_property(visual, "scale:y", 0.05, 0.25)
			t.parallel().tween_property(visual, "modulate:a", 0.0, 0.25)
		"electric":
			# 电得抽搐：抖几下变黑倒下
			for i in 6:
				t.tween_property(visual, "position:x", 3.0 if i % 2 == 0 else -3.0, 0.04)
				t.parallel().tween_property(visual, "modulate", Color(1.6, 1.6, 2.5) if i % 2 == 0 else Color(0.2, 0.2, 0.3), 0.04)
			t.tween_property(visual, "rotation", -f * PI / 2.0, 0.25)
			t.tween_property(visual, "modulate:a", 0.0, 0.4)
		"melee":
			# 拳脚：被打飞后倒地弹一下（热血那种）
			var away := -f
			if player and is_instance_valid(player):
				away = signf(global_position.x - player.global_position.x)
			t.set_parallel(true)
			t.tween_property(self, "global_position:x", global_position.x + away * 46.0, 0.35).set_ease(Tween.EASE_OUT)
			t.tween_property(visual, "rotation", away * PI / 2.0, 0.3)
			t.tween_property(visual, "position:y", -16.0, 0.15).set_ease(Tween.EASE_OUT)
			t.chain().tween_property(visual, "position:y", 0.0, 0.15).set_ease(Tween.EASE_IN)
			t.tween_property(visual, "position:y", -5.0, 0.08)
			t.tween_property(visual, "position:y", 0.0, 0.08)
			t.tween_interval(0.3)
			t.tween_property(visual, "modulate:a", 0.0, 0.4)
		_:
			# 枪打：往后仰倒，溅血
			if fx and fx.has_method("blood"):
				fx.blood(global_position + Vector2(0, -30), Vector2(-f, -0.3))
			t.set_parallel(true)
			t.tween_property(visual, "rotation", -f * PI / 2.0, 0.35).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
			t.chain().tween_interval(0.25)
			t.tween_property(visual, "modulate:a", 0.0, 0.4)
	t.chain().tween_callback(func() -> void:
		if is_instance_valid(self):
			queue_free()
	)


# ---- V3.3 状态：着火 / 冰冻减速 / 冻住（特殊子弹、喷火器、必杀附加）----
var _burn_t := 0.0
var _burn_tick := 0.0
var _slow_t := 0.0
var _ice_hits := 0
var _frozen_t := 0.0


func apply_status(kind: String) -> void:
	if dying:
		return
	match kind:
		"fire":
			_burn_t = 3.0
		"ice":
			_slow_t = 2.0
			_ice_hits += 1
			if _ice_hits >= 3 and not super_armor:
				_ice_hits = 0
				_frozen_t = 1.5
				var fx := PresentationPort.fx(self)
				if fx:
					fx.text(global_position + Vector2(0, -80), "冻住了!", Color(0.6, 0.9, 1.0))
		"vine":
			# 木元素：藤蔓缠绕大幅减速/短定身
			_slow_t = maxf(_slow_t, 2.2)
			if not super_armor:
				_frozen_t = maxf(_frozen_t, 0.7)
			var fx_v := PresentationPort.fx(self)
			if fx_v:
				fx_v.text(global_position + Vector2(0, -80), "藤蔓缠绕!", Color(0.3, 0.95, 0.45))
		"stun":
			# 土元素：崩山震晕
			if not super_armor:
				_frozen_t = maxf(_frozen_t, 1.0)
			_slow_t = maxf(_slow_t, 1.5)
			var fx_s := PresentationPort.fx(self)
			if fx_s:
				fx_s.text(global_position + Vector2(0, -80), "震晕!", Color(0.95, 0.75, 0.3))


func _tick_status(delta: float) -> void:
	_refresh_hp_bar()
	_slow_t = maxf(_slow_t - delta, 0.0)
	_frozen_t = maxf(_frozen_t - delta, 0.0)
	var tint := Color.WHITE
	if _frozen_t > 0.0:
		tint = Color(0.55, 0.85, 1.4)
	elif _slow_t > 0.0:
		tint = Color(0.75, 0.9, 1.2)
	if _burn_t > 0.0:
		_burn_t -= delta
		_burn_tick -= delta
		tint = Color(1.4, 0.8, 0.5) if fmod(_burn_t, 0.2) < 0.1 else Color(1.2, 0.6, 0.4)
		if _burn_tick <= 0.0:
			_burn_tick = 0.5
			var fx := PresentationPort.fx(self)
			if fx:
				fx.spark(global_position + Vector2(randf_range(-8, 8), randf_range(-50, -10)), false, Color(1.0, 0.5, 0.1))
			# 火会传给贴着的丧尸
			for n in get_tree().get_nodes_in_group("zombies"):
				var o := n as Node2D
				if o and o != self and o.has_method("apply_status") and randf() < 0.3 and o.global_position.distance_to(global_position) < 26.0:
					o.apply_status("fire")
			last_hit_kind = "fire"
			take_damage(1)
	if skin and is_instance_valid(skin):
		skin.modulate = tint


# ---- V3.2 被扔中：往后踉跄 ----
func knock_down(dir: float) -> void:
	if dying or super_armor:
		return
	_knockback_vx = dir * 140.0
	_knockback_timer = 0.25
	visual.rotation = dir * 0.4
	var tw := create_tween()
	tw.tween_property(visual, "rotation", 0.0, 0.3)


# ---- V3.2 被抓摔：连击第 3 拳抓起来往前扔，一路撞倒别的丧尸 ----
var _thrown_t := -1.0
var _thrown_dir := 1.0
var _thrown_start := Vector2.ZERO
var _thrown_hit: Dictionary = {}
const THROWN_TIME := 0.45
const THROWN_DIST := 140.0


func can_be_grabbed() -> bool:
	return not dying and not begging and _thrown_t < 0.0 and (mutation == null or mutation.kind != "giant")


func get_thrown(dir: float) -> void:
	_restore_impact()
	if not can_be_grabbed():
		return
	_thrown_t = 0.0
	_thrown_dir = dir
	_thrown_start = global_position
	_thrown_hit = {}
	velocity = Vector2.ZERO
	var fx := PresentationPort.fx(self)
	if fx and fx.has_method("text"):
		fx.text(global_position + Vector2(0, -84), "抓摔!", Color(1.0, 0.85, 0.2))


func _process_thrown(delta: float) -> void:
	_thrown_t += delta
	var k := minf(_thrown_t / THROWN_TIME, 1.0)
	global_position = Vector2(_thrown_start.x + _thrown_dir * THROWN_DIST * k, _thrown_start.y - sin(k * PI) * 55.0)
	visual.rotation = _thrown_dir * k * TAU
	for n in get_tree().get_nodes_in_group("zombies"):
		var o := n as Node2D
		if o == null or o == self or _thrown_hit.has(o) or o.is_queued_for_deletion():
			continue
		if absf(o.global_position.x - global_position.x) < 26.0 and absf(o.global_position.y - _thrown_start.y) < 40.0:
			_thrown_hit[o] = true
			if "last_hit_kind" in o:
				o.last_hit_kind = "throw"
			o.take_damage(3)
			if o.has_method("knock_down"):
				o.knock_down(_thrown_dir)
	if k >= 1.0:
		_thrown_t = -1.0
		visual.rotation = 0.0
		global_position.y = _thrown_start.y
		var fx := PresentationPort.fx(self)
		if fx:
			fx.shake(7.0, 0.18)
			fx.spark(global_position + Vector2(0, -6), true, Color(0.9, 0.85, 0.7))
		last_hit_kind = "throw"
		take_damage(4)


# ---- V3.2 生成变异丧尸：先按 base 普通类型 setup，再挂上变异能力 ----
func setup_mutant(mid: String, target: Node2D) -> void:
	var md := EnemyDefs.get_mutant_def(mid)
	var base_name := String(md.get("base", "walker"))
	var bt: Type = Type.WALKER
	match base_name:
		"runner": bt = Type.RUNNER
		"fat": bt = Type.FAT
	mutant_id = mid
	setup(bt, target)
	mutation = ZombieMutation.new()
	add_child(mutation)
	mutation.setup(self, mid)
	_apply_skin()


# ---- V1.1 FAT 丧尸特殊攻击：撕咬突进 ----
func _process_lunge(delta: float) -> void:
	if dying or begging:
		return
	var want_track: bool = player and is_instance_valid(player) and not player.dead
	if lunging:
		# 高速突进，覆盖正常追踪速度；仍受重力与碰撞（move_and_slide 在外层）
		velocity.x = lunge_dir * LUNGE_SPEED
		lunge_timer -= delta
		# 突进中与玩家重叠则撕咬（一次突进只咬一次）
		if want_track and not bit_player:
			var dx: float = player.global_position.x - global_position.x
			var dy: float = player.global_position.y - global_position.y
			if absf(dx) < 30.0 and absf(dy) < 50.0:
				_lunge_bite(player)
		if lunge_timer <= 0.0:
			lunging = false
			bit_player = false
			mouth.scale = Vector2.ONE
			visual.rotation = 0.0
		return
	# 非突进状态：FAT 丧尸在冷却结束且靠近玩家时启动突进
	if ztype != Type.FAT:
		return
	if special_cooldown > 0.0:
		return
	if not want_track:
		return
	var dx: float = player.global_position.x - global_position.x
	var dy: float = player.global_position.y - global_position.y
	if absf(dx) < LUNGE_RANGE and absf(dy) < 80.0:
		lunging = true
		lunge_timer = LUNGE_DURATION
		special_cooldown = SPECIAL_INTERVAL
		bit_player = false
		lunge_dir = signf(dx)
		if lunge_dir == 0.0:
			lunge_dir = 1.0
		# 视觉表现：嘴巴张大，身体前倾
		mouth.scale = Vector2(1.5, 2.0)
		visual.rotation = 0.1 * lunge_dir


func _lunge_bite(target: Player) -> void:
	if bit_player:
		return
	bit_player = true
	target.take_damage(15)  # 撕咬高伤害
	# V1.3 吸血：玩家未死亡则按撕咬 15 伤害回血
	if not target.dead:
		apply_lifesteal(15)
	if randf() < INFECT_CHANCE:
		target.trigger_half_zombie()  # 40% 概率触发半尸化变身
	# 撕咬演出：嘴巴闭合再张开
	mouth.scale = Vector2(0.6, 0.4)
	var tw := create_tween()
	tw.tween_property(mouth, "scale", Vector2(1.5, 2.0), 0.08)


# =====================================================================
# V1.3 扩展：吸血系统 / 能力档位 / AI 强化（躲避·扛伤·包围·爆发）
# =====================================================================

# ---- 公共接口：吸血 ----
# 按造成伤害 * lifesteal_rate 回复自身血量，至少 1 点（伤害>0 时），不超过 max_hp
func apply_lifesteal(damage_dealt: int) -> void:
	if dying or begging:
		return
	if damage_dealt <= 0:
		return
	var heal := int(floor(float(damage_dealt) * lifesteal_rate))
	if heal < 1:
		heal = 1
	if hp + heal > max_hp:
		heal = max_hp - hp
	if heal <= 0:
		return
	hp += heal
	# 回血视觉反馈：身体短暂泛绿（与受击闪红区分），0.15s 后恢复
	if _heal_tween and _heal_tween.is_valid():
		_heal_tween.kill()
	visual.modulate = Color(0.6, 1.0, 0.6)
	_heal_tween = create_tween()
	_heal_tween.tween_interval(0.15)
	_heal_tween.tween_callback(func() -> void:
		if is_instance_valid(self):
			visual.modulate = Color.WHITE
	)


# ---- 公共接口：当前能力值 ----
# 返回基础 ability 或爆发 ability（突进/冲锋时为 burst_ability）
func get_current_ability() -> float:
	return current_ability


# 每帧根据是否处于爆发状态更新能力档位（标注层，不改 V1.0 常量）
func _update_current_ability() -> void:
	if lunging or runner_dashing or dash_state == "telegraph" or _boso_dash_state != "none":
		current_ability = burst_ability
	else:
		current_ability = base_ability


# ---- 公共接口：手动触发躲避 ----
func start_dodge() -> void:
	if dying or begging or silly_state != "none" or is_dodging:
		return
	is_dodging = true
	_dodge_timer = DODGE_DURATION
	dodge_cooldown_timer = dodge_cooldown
	# 侧移方向：优先远离玩家方向，否则随机侧方
	if player and is_instance_valid(player) and not player.dead:
		var away: float = signf(global_position.x - player.global_position.x)
		dodge_dir = away if away != 0.0 else (1.0 if randf() < 0.5 else -1.0)
	else:
		dodge_dir = 1.0 if randf() < 0.5 else -1.0


# 躲避移动：0.3s 侧向 ×1.8 速度，视觉微旋 ±0.15rad，结束后重置连击
func _process_dodge_move(delta: float) -> void:
	_dodge_timer -= delta
	velocity.x = dodge_dir * speed * DODGE_SPEED_MULT
	visual.rotation = dodge_dir * 0.15
	if _dodge_timer <= 0.0:
		is_dodging = false
		consecutive_hits = 0
		visual.rotation = 0.0


# ---- AI：包围 ----
# 同屏 >=3 只丧尸且靠近玩家时，部分丧尸（30%）叠加上下正弦偏移，制造包抄视觉
func _apply_surround_offset(delta: float, want_track: bool) -> void:
	if not want_track:
		return
	if _surround_role >= 0.30:
		return
	var par := get_parent()
	if par == null:
		return
	var count := 0
	for c in par.get_children():
		if c == self or not c is Zombie:
			continue
		var z: Zombie = c
		if z.dying:
			continue
		if absf(z.global_position.x - player.global_position.x) < SURROUND_RANGE \
				and absf(z.global_position.y - player.global_position.y) < 120.0:
			count += 1
	# count 为其他丧尸数，+1 含自己
	if count + 1 >= SURROUND_HORDE:
		velocity.y += sin(_anim_time * 2.0 + _zid) * SURROUND_Y


# ---- AI：疾跑冲锋爆发（runner 专用）----
# 前摇 0.4s 红眼 → 冲锋 0.25s（speed×2.5，接触伤害×1.5），冷却 4s
func _process_runner_dash(delta: float, want_track: bool) -> void:
	if dying or begging or ztype != Type.RUNNER:
		return
	match dash_state:
		"telegraph":
			_dash_timer -= delta
			if _dash_timer <= 0.0:
				dash_state = "dash"
				_dash_timer = DASH_DURATION
				runner_dashing = true
				if want_track:
					dash_dir = signf(player.global_position.x - global_position.x)
				else:
					dash_dir = 1.0
				if dash_dir == 0.0:
					dash_dir = 1.0
		"dash":
			_dash_timer -= delta
			if _dash_timer <= 0.0:
				dash_state = "none"
				runner_dashing = false
				dash_cooldown_timer = DASH_COOLDOWN
				_restore_eye_color()
		_:
			if dash_cooldown_timer > 0.0:
				return
			if not want_track:
				return
			var dx: float = player.global_position.x - global_position.x
			var dy: float = player.global_position.y - global_position.y
			if absf(dx) < DASH_RANGE and absf(dy) < 80.0:
				if randf() < 0.6:
					dash_state = "telegraph"
					_dash_timer = DASH_TELEGRAPH
					dash_dir = signf(dx)
					if dash_dir == 0.0:
						dash_dir = 1.0
					# 冲锋前摇：眼睛变红
					eye_l.color = Color(1, 0.2, 0.2)
					eye_r.color = Color(1, 0.2, 0.2)


# 恢复眼睛原色
func _restore_eye_color() -> void:
	if is_instance_valid(eye_l):
		eye_l.color = _eye_orig_l
	if is_instance_valid(eye_r):
		eye_r.color = _eye_orig_r


# =====================================================================
# V2.1 人形敌：台词气泡 / 逃跑 / BOSOZOKU 冲刺攻击
# =====================================================================

# 在头顶动态生成一行台词气泡，life 秒后自动销毁
func _speak(text: String, life: float) -> void:
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_color_override("font_color", Color(1, 1, 1))
	lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	lbl.add_theme_constant_override("outline_size", 3)
	lbl.add_theme_font_size_override("font_size", 20)
	lbl.position = Vector2(-45, -125)
	visual.add_child(lbl)
	var tw := create_tween()
	tw.tween_interval(life)
	tw.tween_callback(func() -> void:
		if is_instance_valid(lbl):
			lbl.queue_free()
	)


# 逃跑触发：仅 can_flee 类型、血量 <= 30% 时，每帧 5% 概率进入逃跑
func _try_start_flee(delta: float) -> void:
	if fleeing or dying or begging:
		return
	if not can_flee:
		return
	if hp <= 0 or hp > max_hp * flee_hp_ratio:
		return
	if not (player and is_instance_valid(player) and not player.dead):
		return
	if randf() < 0.05 * delta:
		fleeing = true
		_flee_timer = FLEE_DURATION


# 逃跑移动：远离玩家、速度 ×1.3、身体前倾 ±0.1、手臂后摆；2 秒后恢复
func _update_flee(delta: float, want_track: bool) -> void:
	_flee_timer -= delta
	var away := 1.0
	if want_track:
		away = signf(global_position.x - player.global_position.x)
		if away == 0.0:
			away = 1.0
		velocity.x = away * speed * FLEE_SPEED_MULT
		visual.rotation = away * 0.1  # 身体前倾
		arm_l.rotation = -1.4         # 手臂向后摆
		arm_r.rotation = -1.4
	else:
		velocity.x = 0.0
	if _flee_timer <= 0.0:
		# 自动恢复追踪（若仍残血，下一帧仍可能再次触发逃跑）
		fleeing = false
		visual.rotation = 0.0
		arm_l.rotation = 1.45
		arm_r.rotation = 1.45


# BOSOZOKU 冲刺攻击：前摇 0.5s（红眼+下沉）→ 冲锋 0.3s（×2.8，接触25）→ 0.5s 硬直
func _process_bosozoku_dash(delta: float, want_track: bool) -> void:
	if dying or begging or ztype != Type.BOSOZOKU or fleeing:
		return
	match _boso_dash_state:
		"telegraph":
			velocity.x = 0.0
			visual.position.y = 3.0  # 身体下沉
			_boso_dash_timer -= delta
			if _boso_dash_timer <= 0.0:
				_boso_dash_state = "dash"
				_boso_dash_timer = BOSO_DASH_DURATION
		"dash":
			velocity.x = _boso_dash_dir * speed * BOSO_DASH_SPEED_MULT
			visual.rotation = _boso_dash_dir * 0.1
			_boso_dash_timer -= delta
			# 冲锋接触伤害
			if want_track and attack_cooldown <= 0.0:
				if absf(player.global_position.x - global_position.x) < 40.0 \
						and absf(player.global_position.y - global_position.y) < 64.0:
					player.take_damage(int(BOSO_DASH_DAMAGE))
					attack_cooldown = 0.8
					if not player.dead:
						apply_lifesteal(int(BOSO_DASH_DAMAGE))
			if _boso_dash_timer <= 0.0:
				_boso_dash_state = "recover"
				_boso_dash_timer = BOSO_DASH_RECOVER
				visual.rotation = 0.0
				visual.position.y = 0.0
				_restore_eye_color()
		"recover":
			# 冲刺后 0.5 秒硬直（不追踪）
			velocity.x = 0.0
			_boso_dash_timer -= delta
			if _boso_dash_timer <= 0.0:
				_boso_dash_state = "none"
				_boso_dash_cooldown = BOSO_DASH_COOLDOWN
		_:
			if _boso_dash_cooldown > 0.0:
				return
			if not want_track:
				return
			var dx: float = player.global_position.x - global_position.x
			var dy: float = player.global_position.y - global_position.y
			if absf(dx) < BOSO_DASH_RANGE and absf(dy) < 80.0:
				_boso_dash_state = "telegraph"
				_boso_dash_timer = BOSO_DASH_TELEGRAPH
				_boso_dash_dir = signf(dx)
				if _boso_dash_dir == 0.0:
					_boso_dash_dir = 1.0
				# 前摇：眼睛变红（原色在 _restore_eye_color 恢复）
				eye_l.color = Color(1, 0.1, 0.1)
				eye_r.color = Color(1, 0.1, 0.1)


# ---- V4.0 丧尸耐玩体系：微型像素血条 + DNF 冠军词缀野怪 + 残血狂暴 ----
const CHAMPION_AFFIXES := {
	"iron": {"tag": "【铁壁】", "color": Color(0.72, 0.84, 1.0), "hp_mult": 1.85, "dmg_mult": 1.1, "spd_mult": 0.92, "super_armor": true},
	"berserk": {"tag": "【狂暴】", "color": Color(1.0, 0.32, 0.24), "hp_mult": 1.35, "dmg_mult": 1.35, "spd_mult": 1.28, "super_armor": false},
	"vampire": {"tag": "【嗜血】", "color": Color(0.92, 0.22, 0.55), "hp_mult": 1.45, "dmg_mult": 1.15, "spd_mult": 1.08, "super_armor": false},
	"thunder": {"tag": "【雷霆】", "color": Color(0.75, 0.55, 1.0), "hp_mult": 1.40, "dmg_mult": 1.2, "spd_mult": 1.12, "super_armor": false},
	"golden": {"tag": "【黄金宝藏】", "color": Color(1.0, 0.86, 0.18), "hp_mult": 2.0, "dmg_mult": 0.85, "spd_mult": 1.32, "super_armor": false},
}

var champion_affix: String = ""
var depth_y: float = 0.0
var telegraph_timer: float = 0.0
var _telegraph_cd: float = 2.8
var _telegraph_node: Node2D = null
var _enraged: bool = false
var _hp_bar_node: Node2D = null
var _affix_label: Label = null


func apply_champion_affix(affix_id: String) -> void:
	if not CHAMPION_AFFIXES.has(affix_id):
		return
	champion_affix = affix_id
	var a: Dictionary = CHAMPION_AFFIXES[affix_id]
	max_hp = maxi(max_hp + 4, int(round(float(max_hp) * float(a["hp_mult"]))))
	hp = max_hp
	speed *= float(a["spd_mult"])
	contact_damage = int(round(float(contact_damage) * float(a["dmg_mult"])))
	if bool(a["super_armor"]):
		super_armor = true
		stun_resist = maxf(stun_resist, 0.75)
	if affix_id == "vampire":
		lifesteal_rate = 0.25
	# 冠军称号小标（极简清晰，不遮挡画面）
	if _affix_label == null:
		_affix_label = Label.new()
		_affix_label.add_theme_font_size_override("font_size", 11)
		_affix_label.add_theme_color_override("font_outline_color", Color.BLACK)
		_affix_label.add_theme_constant_override("outline_size", 4)
		_affix_label.position = Vector2(-42, -52)
		_affix_label.size = Vector2(84, 16)
		_affix_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_affix_label.z_index = 12
		add_child(_affix_label)
	_affix_label.text = String(a["tag"])
	_affix_label.add_theme_color_override("font_color", a["color"])
	if visual:
		visual.scale *= 1.12
	_refresh_hp_bar()


func _setup_hp_bar() -> void:
	_hp_bar_node = Node2D.new()
	_hp_bar_node.name = "MiniHpBar"
	_hp_bar_node.position = Vector2(0, -36)
	_hp_bar_node.z_index = 11
	_hp_bar_node.draw.connect(_draw_mini_hp_bar)
	add_child(_hp_bar_node)


func _refresh_hp_bar() -> void:
	if _hp_bar_node and is_instance_valid(_hp_bar_node):
		_hp_bar_node.queue_redraw()
	# 残血狂暴：耐打怪（max_hp >= 12）血量跌破 35% 触发一次狂暴加速
	if not _enraged and not dying and max_hp >= 12 and hp > 0 and float(hp) <= float(max_hp) * 0.35:
		_enraged = true
		speed *= 1.22
		var fx := PresentationPort.fx(self)
		if fx and fx.has_method("text"):
			fx.text(global_position + Vector2(0, -68), "狂暴!", Color(1.0, 0.3, 0.25))


func _draw_mini_hp_bar() -> void:
	if _hp_bar_node == null or dying or max_hp < 5:
		return
	if hp >= max_hp and champion_affix == "":
		return
	var ratio := clampf(float(hp) / float(maxi(max_hp, 1)), 0.0, 1.0)
	var w := 30.0 if champion_affix != "" else 24.0
	var h := 4.0 if champion_affix != "" else 3.0
	_hp_bar_node.draw_rect(Rect2(-w * 0.5 - 1.0, -1.0, w + 2.0, h + 2.0), Color(0, 0, 0, 0.85))
	_hp_bar_node.draw_rect(Rect2(-w * 0.5, 0.0, w, h), Color(0.18, 0.06, 0.08, 0.9))
	var fill_col := Color(1.0, 0.82, 0.18) if champion_affix == "golden" else (Color(1.0, 0.35, 0.22) if _enraged else Color(0.95, 0.24, 0.24))
	_hp_bar_node.draw_rect(Rect2(-w * 0.5, 0.0, w * ratio, h), fill_col)


# V4.1 2.5D 纵深追击 + 精英/冠军怪地面红圈预警（玩家可 Y 轴错位躲避，或抢招触发破招 COUNTER!）
func _tick_25d_and_telegraph(delta: float) -> void:
	if is_instance_valid(player):
		var target_dy := float(player.get("depth_y")) if "depth_y" in player else 0.0
		var dy_diff := target_dy - depth_y
		if absf(dy_diff) > 4.0:
			depth_y = clampf(depth_y + signf(dy_diff) * minf(absf(dy_diff), 68.0 * delta), -44.0, 34.0)
	z_index = 20 + int(depth_y)
	if visual:
		visual.position.y = depth_y
	if _hp_bar_node and is_instance_valid(_hp_bar_node):
		_hp_bar_node.position.y = -36.0 + depth_y
	if _affix_label and is_instance_valid(_affix_label):
		_affix_label.position.y = -52.0 + depth_y
	# 冠军怪 / 霸体怪 / 重型怪周期性释放地面红圈重击预警
	var can_telegraph := champion_affix != "" or super_armor or ztype in [Type.FAT, Type.DELINQUENT, Type.BOSOZOKU]
	if can_telegraph and is_instance_valid(player) and not dying:
		_telegraph_cd = maxf(_telegraph_cd - delta, 0.0)
		if telegraph_timer > 0.0:
			telegraph_timer -= delta
			if _telegraph_node and is_instance_valid(_telegraph_node):
				_telegraph_node.queue_redraw()
			if telegraph_timer <= 0.0:
				# 预警结束：结算重击（若玩家已通过 Y 轴走位或 X 轴撤离则完美躲开！）
				var pdy := float(player.get("depth_y")) if "depth_y" in player else 0.0
				if absf(player.global_position.x - global_position.x) <= 68.0 and absf(pdy - depth_y) <= 28.0:
					if player.has_method("take_damage"):
						player.take_damage(maxi(int(round(10.0 * current_ability)), 8))
				var fx_s := PresentationPort.fx(self)
				if fx_s and fx_s.has_method("shockwave"):
					fx_s.shockwave(global_position + Vector2(0, 12 + depth_y), 58.0, Color(1.0, 0.25, 0.2))
				if _telegraph_node and is_instance_valid(_telegraph_node):
					_telegraph_node.queue_redraw()
		elif _telegraph_cd <= 0.0 and absf(player.global_position.x - global_position.x) <= 85.0:
			telegraph_timer = 0.55
			_telegraph_cd = 4.6
			if _telegraph_node == null:
				_telegraph_node = Node2D.new()
				_telegraph_node.name = "TelegraphRing"
				_telegraph_node.z_index = -1
				_telegraph_node.draw.connect(_draw_telegraph_ring)
				add_child(_telegraph_node)
			_telegraph_node.queue_redraw()


func _draw_telegraph_ring() -> void:
	if _telegraph_node == null or telegraph_timer <= 0.0 or dying:
		return
	var k := clampf(1.0 - telegraph_timer / 0.55, 0.0, 1.0)
	_telegraph_node.draw_set_transform(Vector2(0, 22.0 + depth_y), 0.0, Vector2(1.0, 0.36))
	_telegraph_node.draw_circle(Vector2.ZERO, 62.0 * k, Color(1.0, 0.16, 0.14, 0.28 + 0.22 * k))
	_telegraph_node.draw_arc(Vector2.ZERO, 62.0, 0.0, TAU, 28, Color(1.0, 0.22, 0.18, 0.92), 3.0)
	_telegraph_node.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
