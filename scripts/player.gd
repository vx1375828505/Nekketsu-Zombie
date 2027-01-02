class_name Player
extends CharacterBody2D
# 热血不良主角：移动 / 跳跃 / 多武器射击 / 连击蓄力格斗 / buff / 热血必杀

signal shoot_requested(pos: Vector2, dir: Vector2)
signal melee_requested(pos: Vector2, dir: Vector2)
signal special_used
signal hp_changed(hp: int, max_hp: int)
signal energy_changed(energy: float, max_energy: float)
signal ammo_changed(ammo: int, max_ammo: int)
signal died
# ---- V1.0 新增信号 ----
signal grenade_requested(pos: Vector2, dir: Vector2)
signal weapon_changed(name: String)
signal grenade_changed(count: int)
signal laser_fired(pos: Vector2, dir: Vector2)
signal buffs_changed(active: Array)
# ---- V1.1 半尸化变身系统 ----
signal half_zombie_changed(active: bool, player_index: int)
# ---- V2.2 根性起身：每局限一次的站起信号 ----
signal stood_up(player_index: int)

const GRAVITY := 980.0
const SPEED := 260.0
const JUMP_VELOCITY := -430.0
const MAX_HP := 100
const MAX_AMMO := 24
const MAX_ENERGY := 100.0

# ---- 武器定义表（V2.0 外置至 Weapons 单例）：冷却 / 最大弹药（-1 无限）/ 伤害 / 子弹速度 ----
# 使用 static var 引用 Weapons.WEAPONS（Weapons.WEAPONS 为 static var，支持 DLC 运行时追加）。
# 保持 Player.WEAPONS 对外可访问（game.gd 中 Player.WEAPONS.get(w, {}) 引用不变）。
static var WEAPONS := Weapons.WEAPONS

var hp := MAX_HP
var max_hp: int = MAX_HP
var ammo := MAX_AMMO  # 遗留弹药计数（冒烟测试 / 旧掉落兼容）
var energy := 0.0
var facing := 1
var invincible := false
var dead := false

# ---- V1.1 多玩家支持：1=P1, 2=P2（在场景实例上覆盖设置）----
@export var player_index: int = 1

# ---- V1.1 收服援护列表：每个元素 Dictionary {"type": int, "name": String, "damage": int} ----
var assist_units: Array = []

# ---- V1.1 载具系统 ----
var in_vehicle: bool = false
var current_vehicle: Node = null
var vehicle_invincible: bool = false
var vehicle_invincible_timer: float = 0.0

# ---- V1.1 半尸化变身系统 ----
var half_zombie: bool = false  # 是否处于半尸化状态
var blood_spray_cooldown: float = 0.0  # 血腥喷射冷却
const BLOOD_SPRAY_INTERVAL := 0.1  # 喷射间隔（高速持续喷射）
const BLOOD_SPRAY_DAMAGE := 5  # 每次喷射伤害
const BLOOD_SPRAY_RANGE := 130.0  # 喷射范围（像素）
const HALF_ZOMBIE_SPEED_MULT := 0.6  # 半尸化移速倍率

# ---- V2.2 根性気力站起（致敬热血物语気力≥32 自动站起）----
const STAND_UP_ENERGY_COST := 32.0   # 根性阈值：消耗 32 热血魂站起
const STAND_UP_HP_RATIO := 0.3        # 恢复 30% 最大 HP
const STAND_UP_DURATION := 1.5        # 起身硬直时间
var can_stand_up: bool = true         # 每局限一次
var standing_up: bool = false        # 当前正在起身硬直中
var _stand_up_timer: float = 0.0
var _stand_up_hastened: bool = false # 本次起身是否已被队友救援加速

# ---- V2.2 兄弟连携 / 挡枪 ----
const COMBO_ATTACK_RANGE := 60.0      # P1/P2 合体技距离阈值
const COMBO_ATTACK_COOLDOWN := 5.0
const COMBO_ATTACK_DAMAGE_MULT := 2.0
const BLOCK_COOLDOWN := 2.0           # P2 挡枪冷却
var _block_cooldown: float = 0.0

# ---- V1.2 角色选择系统：属性倍率（由 CharacterData 注入）----
var character_id: String = "pompadour"
var char_speed_mult: float = 1.0
var char_atk_mult: float = 1.0
var char_hp_mult: float = 1.0
var char_jump_mult: float = 1.0
var char_melee_range_mult: float = 1.0

# ---- V1.0 武器状态 ----
var current_weapon: String = "pistol"
var weapon_ammo: Dictionary = {"pistol": -1, "machine_gun": 0, "shotgun": 0, "grenade": START_GRENADES, "flamer": 0, "rocket": 0, "laser": 0}
var shoot_cooldown: float = 0.0

# ---- V3.3 道具 / 特殊子弹 ----
signal items_changed()
const BAG_SIZE := 2
const BAG_AUTO_USE_HP := 0.35       # 血低于 35% 自动吃道具栏里的东西
var special_ammo := ""               # fire / electric / ice / pierce / explosive / spread
var special_ammo_time := 0.0
var star_time := 0.0                 # 无敌星剩余秒数
var magnet_time := 0.0               # 磁铁剩余秒数
var hits_taken := 0                   # V3.4 本关挨打次数（结算评价用）
var second_wind_used := false         # V3.4「不死身」被动本关用过没有
var gun_locked := false               # V3.4 挑战关：不许用枪
signal got_hit(dmg: int)
var bag: Array = []                  # 道具栏（最多 2 个）
var _saw_timer := 0.0

# ---- V3.1 持枪为主（回到最初的合金弹头式设定）----
# gun_drawn = 掏枪状态：射击键开枪，贴脸时自动踢；收枪 = 空手，拳脚伤害 ×1.3、跑得更快
const START_GRENADES := 3
const CLOSE_KICK_RANGE := 38.0
const UNARMED_DMG_MULT := 1.3
const UNARMED_SPEED_MULT := 1.1
var gun_drawn: bool = true
# ---- V3.2 举着的东西（篮球 / 交通锥 / 自行车…），按「扔」扔出去 ----
var carry_item: String = ""
var _carry_spr: Sprite2D = null
var melee_finisher: bool = false   # 这一拳是连击第 3 下（会抓摔）

# ---- V1.0 格斗连击 / 蓄力 ----
var combo_count: int = 0
var combo_timer: float = 0.0
var current_melee_damage: int = 2
var charge_time: float = 0.0
const COMBO_WINDOW := 0.5
const CHARGE_THRESHOLD := 0.8
const CHARGE_DAMAGE := 8
const COMBO_DAMAGES := [2, 3, 5]  # 第 1/2/3 段
var _melee_swing_tween: Tween

# ---- V2.1 踢击系统 ----
var kick_count: int = 0
var kick_cooldown: float = 0.0
const KICK_COOLDOWN_TIME := 0.3
const KICK_DAMAGES := [3, 4]  # 第 1/2 段踢
const JUMP_KICK_DAMAGE := 6
const JUMP_KICK_LAND_HARDSTUN := 0.2
const KICK_RANGE_MULT := 1.2
var jump_kick_hardstun: float = 0.0

# ---- V2.1 拳脚交替奖励 ----
var combo_last_type: String = ""  # "punch" / "kick" / ""
var combo_alt_count: int = 0
const COMBO_ALT_BONUS := 1.5

# ---- V2.1 冲刺拳（方向键双击 → dash → 冲刺拳）----
var dash_active: bool = false
var dash_timer: float = 0.0
const DASH_DURATION := 0.2
const DASH_SPEED_MULT := 2.0
const DASH_PUNCH_DAMAGE := 7
var _dash_clock: float = 0.0
var _dash_press_dir: float = 0.0
var _dash_press_time: float = -999.0
var _prev_axis: float = 0.0

# ---- V2.1 近战武器（日用品当武器）----
var equipped_melee_weapon: String = ""
var melee_weapon_durability: int = 0
var current_melee_range_mult: float = 1.0  # 本次 melee_requested 的范围倍率（game.gd 读取）

# ---- V1.0 buff ----
var active_buffs: Dictionary = {}  # name -> 剩余秒数
var _buff_ui_timer := 0.0

# ---- 程序化动画状态 ----
var _anim_state := "idle"
var _anim_time := 0.0
var _hurt_time := 0.0
var _recoil := 0.0
const RECOIL_DURATION := 0.08
const HURT_DURATION := 0.2
var _anim_tweens: Array[Tween] = []

# ---- 夸张表情系统 ----
var current_expression := "normal"
var _expr_tween: Tween
var _expr_timer := 0.0
var _temp_expr := "normal"
var _idle_expr_timer := 4.0

# ---- V1.3 人机队友（bot）：P2 始终由电脑控制 ----
var is_bot: bool = false            # 是否由电脑控制
var bot_target: Node2D = null       # bot 跟随目标（通常 P1）
var bot_attack_cooldown: float = 0.0
var bot_state: String = "follow"    # follow/attack/rescue/retreat/strafe
var bot_preferred_weapon: String = "pistol"
# ---- V1.4 强化 AI：走位/集火/救援辅助变量 ----
var _bot_time: float = 0.0                # 累计时间（正弦走位用）
var _bot_p1_stationary_time: float = 0.0   # P1 站定时长累积

@onready var visual: Node2D = $Visual
@onready var arm_l: Node2D = $Visual/ArmL
@onready var arm_r: Node2D = $Visual/ArmR
@onready var leg_l: Node2D = $Visual/LegL
@onready var leg_r: Node2D = $Visual/LegR
@onready var head: Node2D = $Visual/Head
@onready var eye_l: ColorRect = $Visual/Head/EyeL
@onready var eye_r: ColorRect = $Visual/Head/EyeR
@onready var mouth: ColorRect = $Visual/Head/Mouth
@onready var brow_l: ColorRect = $Visual/Head/BrowL
@onready var brow_r: ColorRect = $Visual/Head/BrowR
@onready var mouth_big: ColorRect = $Visual/Head/MouthBig
@onready var tongue: ColorRect = $Visual/Head/Tongue
@onready var eye_cross_l: ColorRect = $Visual/Head/EyeCrossL
@onready var eye_cross_r: ColorRect = $Visual/Head/EyeCrossR


func get_max_hp() -> int:
	return maxi(1, int(100 * char_hp_mult))


func _ready() -> void:
	add_to_group("players")
	# CombatBus：换枪 / 掏枪 / 收枪 都转发一份给前端
	weapon_changed.connect(_bus_weapon_switched)
	# V1.2：根据 P1/P2 选人结果注入角色属性（Autoload 不存在时用默认均衡型）
	var cd := PresentationPort.character_data(self)
	if cd != null:
		apply_character(cd.get_selected(player_index))
	else:
		apply_character("pompadour")


# ---- V1.2 角色属性注入：仅做乘法，不推翻 V1.0 数值基线常量 ----
func apply_character(char_id: String) -> void:
	_clear_clip()
	_clear_time = 0.0
	_stride_time = 0.0
	_clip_assets.clear()
	char_id = ProfilePort.canonical_char_id(char_id)
	character_id = char_id
	var data: Dictionary = {}
	var cd := PresentationPort.character_data(self)
	if cd != null:
		data = cd.get_character(char_id)
	if data.is_empty():
		# Autoload 缺失或未知 id：使用默认倍率（不影响 V1.0 基线）
		char_speed_mult = 1.0
		char_atk_mult = 1.0
		char_hp_mult = 1.0
		char_jump_mult = 1.0
		char_melee_range_mult = 1.0
		max_hp = MAX_HP
		hp = max_hp
		hp_changed.emit(hp, max_hp)
		var bus_empty := PresentationPort.bus(self)
		if bus_empty:
			bus_empty.character_applied.emit(player_index, character_id, max_hp, char_height_scale)
		return
	char_speed_mult = float(data.get("speed_mult", 1.0))
	char_atk_mult = float(data.get("atk_mult", 1.0))
	char_hp_mult = float(data.get("hp_mult", 1.0))
	# V3.4 角色等级：每级 +4% 血、+3% 攻（GameProfile 长期存档）
	char_hp_mult *= ProfilePort.hp_mult(char_id)
	char_atk_mult *= ProfilePort.atk_mult(char_id)
	char_jump_mult = float(data.get("jump_mult", 1.0))
	char_melee_range_mult = float(data.get("melee_range_mult", 1.0))
	# 体力倍率：不改 MAX_HP 常量，只调整实际 hp 上限
	max_hp = get_max_hp()
	hp = max_hp
	hp_changed.emit(hp, max_hp)
	# V2.4 角色外观：换成该角色自己的贴图（原来所有角色共用主角 1 的贴图、只整体染色，
	# 挨打后染色还会丢失，看起来忽黄忽白）
	if visual != null:
		visual.modulate = Color.WHITE
		var tex_path: String = String(data.get("sprite", ""))
		var chara := visual.get_node_or_null("CharaTex") as Sprite2D
		if chara != null and tex_path != "" and VisualAssets.has(tex_path):
			chara.texture = VisualAssets.texture(tex_path)
			_pose_dir = tex_path.get_base_dir()
			_pose_cache.clear()
		# 借用别人贴图的角色（小侠）用色调区分；不动 visual.modulate，受伤闪红照旧
		if chara != null:
			chara.self_modulate = data.get("sprite_tint", Color.WHITE)
		# 小孩身高缩放（默认 1.0；脚底保持不动，碰撞框独立复制以免影响 2P）
		char_height_scale = float(data.get("height_scale", 1.0))
		_apply_height_scale()
		# 原创帧表（docs/CHARACTER_SPRITE_SPEC.md）：有 frames.json 就用新图，没有就继续用上面的旧单帧贴图
		_setup_sheet(String(data.get("sheet_dir", "")))
	var bus := PresentationPort.bus(self)
	if bus:
		bus.character_applied.emit(player_index, character_id, max_hp, char_height_scale)


# ---- V1.1 多玩家输入辅助：根据 player_index 选择 P1/P2 动作名 ----
func _get_move_axis() -> float:
	return PlayerInput.move_axis(player_index)


func _is_jump_pressed() -> bool:
	return PlayerInput.is_jump_pressed(player_index)


func _is_crouch_held() -> bool:
	return PlayerInput.is_crouch_held(player_index)


func _is_shoot_pressed() -> bool:
	return PlayerInput.is_shoot_pressed(player_index)


func _is_shoot_held() -> bool:
	return PlayerInput.is_shoot_held(player_index)


func _is_holster_pressed() -> bool:
	return PlayerInput.is_holster_pressed(player_index)


func _is_use_item_pressed() -> bool:
	return PlayerInput.is_use_item_pressed(player_index)


func _is_grenade_pressed() -> bool:
	return PlayerInput.is_grenade_pressed(player_index)


func _is_melee_pressed() -> bool:
	return PlayerInput.is_melee_pressed(player_index)


func _is_melee_held() -> bool:
	return PlayerInput.is_melee_held(player_index)


func _is_special_pressed() -> bool:
	return PlayerInput.is_special_pressed(player_index)


func _physics_process(delta: float) -> void:
	_tick_items(delta)
	# 冷却 / 连击窗口 / buff 倒计时（无论生死都推进，死时也无害）
	shoot_cooldown = maxf(shoot_cooldown - delta, 0.0)
	blood_spray_cooldown = maxf(blood_spray_cooldown - delta, 0.0)
	kick_cooldown = maxf(kick_cooldown - delta, 0.0)
	jump_kick_hardstun = maxf(jump_kick_hardstun - delta, 0.0)
	_block_cooldown = maxf(_block_cooldown - delta, 0.0)
	_dash_clock += delta
	if combo_timer > 0.0:
		combo_timer = maxf(combo_timer - delta, 0.0)
		if combo_timer <= 0.0:
			combo_count = 0
			kick_count = 0
			combo_last_type = ""
			combo_alt_count = 0
	_update_buffs(delta)
	_tick_25d_and_skills(delta)

	if dead:
		velocity.x = move_toward(velocity.x, 0.0, 2000.0 * delta)
		velocity.y += GRAVITY * delta
		move_and_slide()
		_set_anim("death")
		_update_anim(delta)
		_update_expression(delta)
		return

	# ---- V2.2 根性起身硬直：不可移动/攻击/跳跃，速度衰减到 0，身体微微发抖 ----
	if standing_up:
		_stand_up_timer = maxf(_stand_up_timer - delta, 0.0)
		velocity.x = move_toward(velocity.x, 0.0, 1500.0 * delta)
		if not is_on_floor():
			velocity.y += GRAVITY * delta
		move_and_slide()
		visual.scale.x = facing
		_set_anim("idle")
		_update_anim(delta)
		_update_expression(delta)
		visual.position.x += randf_range(-1.0, 1.0)
		visual.position.y += randf_range(-1.0, 1.0)
		if _stand_up_timer <= 0.0:
			standing_up = false
		return

	# ---- V1.1 载具内状态：玩家隐藏，由载具接管输入 ----
	if in_vehicle and current_vehicle and is_instance_valid(current_vehicle):
		global_position = current_vehicle.global_position
		if vehicle_invincible_timer > 0.0:
			vehicle_invincible_timer = maxf(vehicle_invincible_timer - delta, 0.0)
			if vehicle_invincible_timer <= 0.0:
				vehicle_invincible = false
		return
	elif in_vehicle:
		# 载具已被销毁但标记未清除，恢复正常
		in_vehicle = false
		current_vehicle = null

	# ---- V1.3 人机队友：bot 不读键盘，velocity 由 _bot_process 直接驱动 ----
	if is_bot and not in_vehicle:
		_bot_process(delta)
		if not is_on_floor():
			velocity.y += GRAVITY * delta
		move_and_slide()
		visual.scale.x = facing
		_set_anim(PlayerAnimRules.locomotion_anim(is_on_floor(), velocity.x))
		_update_anim(delta)
		_update_expression(delta)
		return

	# ---- V1.1 载具进入：crouch 刚按下且附近有空载具时进入（bot 不读键盘，跳过）----
	if not in_vehicle and not is_bot:
		var crouch_just := PlayerInput.is_crouch_just_pressed(player_index)
		if crouch_just:
			for v in get_tree().get_nodes_in_group("vehicles"):
				if v is CharacterBody2D and v.get("driver") == null and not v.get("destroyed"):
					if global_position.distance_to(v.global_position) < 80.0:
						v.enter(self)
						break

	var dir := _get_move_axis()
	var crouching := _is_crouch_held() and is_on_floor()
	# ---- V1.1 半尸化：不能下蹲 + 移速降低（载具内不生效）----
	if half_zombie and not in_vehicle:
		crouching = false
	# ---- V2.1 方向键双击检测（dash）----
	if dir != 0.0 and _prev_axis == 0.0 and not dash_active:
		var sdir := signf(dir)
		if sdir == _dash_press_dir and (_dash_clock - _dash_press_time) < 0.3:
			dash_active = true
			dash_timer = DASH_DURATION
		_dash_press_dir = sdir
		_dash_press_time = _dash_clock
	_prev_axis = dir
	# ---- V2.1 dash 状态推进 ----
	if dash_active:
		dash_timer = maxf(dash_timer - delta, 0.0)
		if dash_timer <= 0.0:
			dash_active = false
	var speed := SPEED * get_buff_multiplier("speed") * (0.5 if crouching else 1.0) * (1.0 if gun_drawn else UNARMED_SPEED_MULT)
	if dash_active:
		speed *= DASH_SPEED_MULT
	velocity.x = dir * speed
	if half_zombie and not in_vehicle:
		velocity.x *= HALF_ZOMBIE_SPEED_MULT
	# V1.2：角色速度倍率（不改 SPEED 常量）
	velocity.x *= char_speed_mult
	if dir != 0.0:
		facing = signf(dir)

	if not is_on_floor():
		velocity.y += GRAVITY * delta
	if _is_jump_pressed() and is_on_floor():
		velocity.y = JUMP_VELOCITY * char_jump_mult

	move_and_slide()

	visual.scale.x = facing

	_set_anim(PlayerAnimRules.locomotion_anim(is_on_floor(), velocity.x))
	_update_anim(delta)
	_update_expression(delta)

	if _is_shoot_pressed() and carry_item != "":
		throw_item()   # 举着东西时按射击也是扔
	elif _is_shoot_pressed():
		# V3.1：掏枪时射击键 = 开枪（地面空中都能打），贴脸自动变踢（合金弹头式）；
		# 收枪 / 半尸化时射击键 = 踢（空中跳踢）
		if not gun_drawn or half_zombie:
			if not is_on_floor():
				_try_jump_kick()
			else:
				_try_kick()
		elif is_on_floor() and _enemy_close_in_front():
			_try_kick()
			if has_passive("kick_knock"):
				_kick_knock()
		else:
			_try_shoot()
	elif gun_drawn and not half_zombie and current_weapon in ["machine_gun", "flamer", "laser"] and _is_shoot_held():
		_try_shoot()  # 机枪 / 喷火器 / 激光按住连发
	if _is_holster_pressed():
		toggle_gun()
	if _is_grenade_pressed():
		throw_grenade()

	# ---- V1.1 半尸化：血腥喷射代替射击（按住持续喷射，0.1s 间隔）----
	if half_zombie and not in_vehicle:
		var _spray_held := _is_shoot_held()
		if _spray_held and blood_spray_cooldown <= 0.0:
			_blood_spray()

	# ---- V3.3 电锯：按住拳键一直锯 ----
	if equipped_melee_weapon == "chainsaw":
		_saw_timer = maxf(_saw_timer - delta, 0.0)
		if _is_melee_held() and _saw_timer <= 0.0 and not dead:
			_saw_timer = 0.12
			current_melee_damage = int(round(float(Weapons.MELEE_WEAPONS["chainsaw"]["damage"]) * char_atk_mult))
			current_melee_range_mult = float(Weapons.MELEE_WEAPONS["chainsaw"]["range_mult"])
			melee_finisher = false
			melee_weapon_durability -= 1
			PresentationPort.play_sound("chainsaw", -4.0)
			_show_pose(POSE_PUNCH[0], 0.14)
			var bus_saw := PresentationPort.bus(self)
			if bus_saw:
				bus_saw.melee_triggered.emit(player_index, "chainsaw", global_position, int(facing), current_melee_damage)
			melee_requested.emit(global_position, Vector2(facing, 0.0))
			if melee_weapon_durability <= 0:
				_break_melee_weapon()
		charge_time = 0.0
	# ---- 近战：按下开始蓄力，松开结算（快速点按=连击，长按>=0.8s=蓄力重击）----
	elif _is_melee_pressed():
		charge_time = 0.0
	if equipped_melee_weapon == "chainsaw":
		pass
	elif _is_melee_held():
		charge_time += delta
	elif charge_time > 0.0:
		_resolve_melee()
		charge_time = 0.0

	if _is_special_pressed() and energy >= MAX_ENERGY:
		# ---- V2.2：已习得专属必杀 → 释放个人武技；否则保持通用援护召唤 ----
		if _try_release_personal_special():
			return
		energy = 0.0
		energy_changed.emit(energy, MAX_ENERGY)
		_temp_expr = "grin"
		_expr_timer = 0.5
		special_used.emit()


# ---- V2.2 个人武技释放：按当前角色 special_skill 分发不同效果 ----
# 已习得则释放并返回 true；未习得返回 false（调用方回退到通用援护召唤）
func _try_release_personal_special() -> bool:
	var cd := PresentationPort.character_data(self)
	var ec := PresentationPort.economy(self)
	var skill_id := ""
	var base_dmg := 0
	if cd != null:
		var data: Dictionary = cd.get_character(character_id)
		skill_id = str(data.get("special_skill", ""))
		base_dmg = int(data.get("special_damage", 10))
	if skill_id == "":
		return false
	var has_it := false
	if ec != null and ec.has_method("has_special_unlocked"):
		has_it = ec.has_special_unlocked(character_id)
	if not has_it:
		return false
	# 技能书「必杀强化」倍率
	var dmg_mult := 1.0
	if ec != null and "special_damage_mult" in ec:
		dmg_mult = float(ec.special_damage_mult)
	var g := get_tree().current_scene
	if g and g.has_method("apply_special_element"):
		g.apply_special_element(self)
	energy = 0.0
	energy_changed.emit(energy, MAX_ENERGY)
	var bus := PresentationPort.bus(self)
	if bus:
		bus.skill_cast.emit(player_index, character_id, skill_id, global_position, int(facing))
	set_expression("grin")
	_expr_timer = 0.6
	# 临时无敌帧 0.3s + 屏幕微震
	invincible = true
	var off := create_tween()
	_anim_tweens.append(off)
	off.tween_interval(0.3)
	off.tween_callback(func() -> void:
		invincible = false
	)
	_screen_shake(0.25, 3.0)
	var dmg := int(round(float(base_dmg) * dmg_mult))
	match skill_id:
		"mach_kick", "mach_punch":
			# 前方 120px 扇形
			_hit_front_fan(120.0, deg_to_rad(35.0), dmg)
			velocity.x += facing * 220.0
		"earthquake":
			# 全屏 AOE ×0.8
			for z in get_tree().get_nodes_in_group("zombies"):
				_damage_zombie(z, int(round(float(dmg) * 0.8)))
		"tornado_kick":
			# 周围 100px 360°
			_hit_radius(100.0, dmg)
			var sp := create_tween()
			_anim_tweens.append(sp)
			sp.set_parallel(true)
			sp.tween_property(visual, "rotation", visual.rotation + TAU * 2.0, 0.5)
		"human_torpedo":
			# 向前冲刺 200px 撞敌，按角色 special_damage × special_damage_mult 结算并去重
			velocity.x = facing * 520.0
			var tgt_x: float = global_position.x + facing * 200.0
			var dash := create_tween()
			_anim_tweens.append(dash)
			dash.tween_property(self, "global_position:x", tgt_x, 0.25).set_trans(Tween.TRANS_LINEAR)
			dash.tween_callback(func() -> void:
				velocity.x = -facing * 300.0
				var spin := create_tween()
				_anim_tweens.append(spin)
				spin.tween_property(visual, "rotation", visual.rotation + TAU * 3.0, 0.5)
			)
			_hit_torpedo_corridor(200.0, 60.0, dmg)
		"fake_beam":
			# 小侠「假光线」：前方 360px 长条（上下 ±48px）全打到，伤害不高；光线摇摇晃晃
			_show_pose(POSE_SPECIAL, _special_anim_time())
			_hit_front_band(FAKE_BEAM_LENGTH, FAKE_BEAM_HALF_HEIGHT, dmg)
			velocity.x -= facing * 90.0  # 后坐力：小孩被自己的光线推得退一步
			var fx := PresentationPort.fx(self)
			if fx and fx.has_method("zap"):
				var from := global_position + Vector2(facing * 14.0, -30.0)
				for i in 3:
					fx.zap(from, from + Vector2(facing * FAKE_BEAM_LENGTH, randf_range(-16.0, 16.0)))
	return true


# 必杀动作放完要多久：按帧表 special 的帧数 / fps，没有帧表就 0.4 秒
func _special_anim_time() -> float:
	var a: Dictionary = (_sheet_info.get("anims", {}) as Dictionary).get(SpriteSheet.resolve(_sheet_info, "special"), {}) if not _sheet_info.is_empty() else {}
	if a.is_empty():
		return 0.4
	return clampf(float(a.get("frames", 4)) / maxf(float(a.get("fps", 10)), 1.0), 0.2, 1.2)


# 小侠「假光线」的范围
const FAKE_BEAM_LENGTH := 360.0
const FAKE_BEAM_HALF_HEIGHT := 48.0


# 肉弹冲刺判定：起点 60px 圆或前方 length × ±56px 走廊内敌人各命中一次
func _hit_torpedo_corridor(length: float, start_radius: float, dmg: int) -> void:
	var hit_ids: Dictionary = {}
	for z in get_tree().get_nodes_in_group("zombies"):
		if z == null or z.is_queued_for_deletion():
			continue
		if "dying" in z and bool(z.get("dying")):
			continue
		var zid := z.get_instance_id()
		if hit_ids.has(zid):
			continue
		var to_z: Vector2 = z.global_position - global_position
		var ahead := to_z.x * float(facing)
		var in_start := to_z.length() <= start_radius
		var in_corridor := ahead >= -10.0 and ahead <= length and absf(to_z.y) <= 56.0
		if in_start or in_corridor:
			hit_ids[zid] = true
			_damage_zombie(z, dmg)


# 前方长条（按 facing）：x 在 0..length、y 偏差在 ±half_h 之内的 zombies 组敌人造成 dmg
func _hit_front_band(length: float, half_h: float, dmg: int) -> void:
	for z in get_tree().get_nodes_in_group("zombies"):
		if z == null or z.is_queued_for_deletion():
			continue
		var to_z: Vector2 = z.global_position - global_position
		var ahead := to_z.x * float(facing)
		if ahead < -10.0 or ahead > length or absf(to_z.y) > half_h:
			continue
		_damage_zombie(z, dmg)


# ---- V2.2 必杀伤害工具：对单个 zombies 组成员安全扣血 ----
func _damage_zombie(z: Node, dmg: int) -> void:
	if z == null or z.is_queued_for_deletion():
		return
	if z.has_method("take_damage"):
		z.take_damage(dmg)


# 前方扇形（按 facing）内 zombies 组敌人造成 dmg
func _hit_front_fan(range_px: float, half_angle: float, dmg: int) -> void:
	var face_vec := Vector2(facing, 0.0)
	for z in get_tree().get_nodes_in_group("zombies"):
		if z == null or z.is_queued_for_deletion():
			continue
		var to_z: Vector2 = z.global_position - global_position
		if to_z.length() > range_px:
			continue
		if to_z.length_squared() > 0.01 and to_z.normalized().dot(face_vec) < cos(half_angle):
			continue
		_damage_zombie(z, dmg)


# 圆形范围（360°）内 zombies 组敌人造成 dmg
func _hit_radius(radius: float, dmg: int) -> void:
	for z in get_tree().get_nodes_in_group("zombies"):
		if z == null or z.is_queued_for_deletion():
			continue
		if global_position.distance_to(z.global_position) <= radius:
			_damage_zombie(z, dmg)


# 屏幕/身体微震（本地 visual 抖动，不改场景相机引用）
func _screen_shake(duration: float, amplitude: float) -> void:
	var base := visual.position
	var tw := create_tween()
	_anim_tweens.append(tw)
	var steps := 8
	for i in steps:
		tw.tween_property(visual, "position", base + Vector2(randf_range(-amplitude, amplitude), randf_range(-amplitude, amplitude)), duration / steps)
	tw.tween_property(visual, "position", base, duration / steps)


# ---- V3.0 主角动作帧：原来全程只有一张站立图，现在按状态换帧 ----
# 帧号在 5 个角色的贴图目录里是一致的（已逐个对过）：
# 0 站立 / 2 走路交替 / 6 下蹲 / 9 出拳 / 14 重拳(上勾) / 105 踢腿 / 24 跳 / 104 受击 / 27 倒地
const POSE_IDLE := 0
const POSE_WALK := [0, 2]
const POSE_CROUCH := 6
const POSE_PUNCH := [9, 14]
const POSE_KICK := 105
const POSE_JUMP := 24
const POSE_HURT := 104
const POSE_DOWN := 27
const POSE_CARRY := [16, 17]   # V3.2 双手举过头（举东西）
const POSE_SPECIAL := 800  # 只有新帧表有（special 动作）；旧贴图没有这一帧，保持原样
var _pose_dir := ""
var _pose_cache: Dictionary = {}
var _pose_frame := -1
var _pose_timer := 0.0
var _punch_alt := 0
var _pose_frame_shown := -1
# 原创帧表：有 frames.json 时用 AnimatedSprite2D「CharaSheet」代替 CharaTex
var _sheet_spr: AnimatedSprite2D = null
var _sheet_info: Dictionary = {}
var _reaction_enabled := false
var _standard_scale := Vector2.ONE
var _standard_offset := Vector2.ZERO
const SHEET_SCREEN_HEIGHT := 61.2   # 旧贴图 34 px × 1.8：新角色在屏幕上和现在一样高
# ---- 角色身高（character_data 的 height_scale，默认 1.0）----
const CHARA_BASE_SCALE := 1.8        # player.tscn 里 CharaTex 的缩放
const FEET_Y := 22.1                 # 脚底位置：CharaTex y -8.5 + 半帧高 17 × 1.8
const BODY_SHAPE_SIZE := Vector2(26, 44)  # player.tscn 的碰撞 / 受击框
var char_height_scale := 1.0


# 按身高缩放旧贴图和碰撞框，脚底保持在原地（新帧表在 _setup_sheet 里乘同一个倍率）
func _apply_height_scale() -> void:
	var k := char_height_scale
	var chara := visual.get_node_or_null("CharaTex") as Sprite2D if visual else null
	if chara:
		chara.scale = Vector2(CHARA_BASE_SCALE, CHARA_BASE_SCALE) * k
		chara.position.y = FEET_Y - 17.0 * CHARA_BASE_SCALE * k
	var cs := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if cs and cs.shape is RectangleShape2D:
		# 场景里的形状是 1P / 2P 共用的资源，先复制一份再改，免得把另一个玩家也缩了
		if not cs.has_meta("own_shape"):
			cs.shape = cs.shape.duplicate()
			cs.set_meta("own_shape", true)
		var rs := cs.shape as RectangleShape2D
		rs.size = Vector2(BODY_SHAPE_SIZE.x, BODY_SHAPE_SIZE.y * k)
		cs.position.y = BODY_SHAPE_SIZE.y / 2.0 * (1.0 - k)


func _aim_char_key() -> String:
	return _pose_dir.get_file()


func _pose_tex(idx: int) -> Texture2D:
	if _pose_dir == "":
		return null
	if not _pose_cache.has(idx):
		var path := VisualFrameRules.pose_frame_path(_pose_dir, idx)
		_pose_cache[idx] = VisualAssets.texture(path) if VisualAssets.has(path) else null
	return _pose_cache[idx]


func _setup_sheet(dir: String) -> void:
	var chara := visual.get_node_or_null("CharaTex") as Sprite2D if visual else null
	var frames := SpriteSheet.load_frames(dir) if dir != "" else null
	if frames == null:
		if _sheet_spr != null:
			_sheet_spr.queue_free()
			_sheet_spr = null
		_sheet_info = {}
		if chara:
			chara.visible = true
		return
	_sheet_info = SpriteSheet.load_info(dir)
	if _sheet_spr == null:
		_sheet_spr = AnimatedSprite2D.new()
		_sheet_spr.name = "CharaSheet"
		_sheet_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		visual.add_child(_sheet_spr)
		if chara:
			visual.move_child(_sheet_spr, chara.get_index())
	var installed := ReviewedMotion.install(character_id, CombatReaction.install(character_id, frames, HURT_DURATION))
	_reaction_enabled = installed != frames
	_sheet_spr.sprite_frames = installed
	if not _sheet_spr.frame_changed.is_connected(_align_reviewed_frame):
		_sheet_spr.frame_changed.connect(_align_reviewed_frame)
		# Switching animations at index zero does not emit frame_changed.
		_sheet_spr.animation_changed.connect(_align_reviewed_frame)
	var cell := SpriteSheet.vec(_sheet_info.get("cell", [64, 64]))
	var feet := SpriteSheet.vec(_sheet_info.get("feet", [32, 60]))
	var s := SHEET_SCREEN_HEIGHT * char_height_scale / float(_sheet_info.get("body_height", 52))
	_sheet_spr.scale = Vector2(s, s)
	# 脚底点对到旧贴图的脚底（CharaTex 中心 + 半个帧高 × 缩放）
	var feet_y := (chara.position.y + 17.0 * chara.scale.y) if chara else 22.1
	_sheet_spr.position = Vector2(0.0, feet_y)
	_sheet_spr.offset = cell / 2.0 - feet
	_standard_scale = _sheet_spr.scale
	_standard_offset = _sheet_spr.offset
	_sheet_spr.play(SpriteSheet.resolve(_sheet_info, "idle"))
	if chara:
		chara.visible = false


# 旧的帧号 → 新帧表的动作名
func _align_reviewed_frame() -> void:
	if _sheet_spr == null or _sheet_spr.sprite_frames == null:
		return
	var sf := _sheet_spr.sprite_frames
	var anim := _sheet_spr.animation
	if not sf.has_animation(anim) or _sheet_spr.frame >= sf.get_frame_count(anim):
		return
	var frame := sf.get_frame_texture(anim, _sheet_spr.frame)
	if frame != null and frame.has_meta("contact"):
		var anchor: Vector3 = frame.get_meta("contact")
		_sheet_spr.scale = Vector2.ONE * SHEET_SCREEN_HEIGHT * char_height_scale / anchor.z
		_sheet_spr.offset = frame.get_size() / 2.0 - Vector2(anchor.x, anchor.y)
	elif _reaction_enabled and anim == "hurt" and frame != null and frame.get_size() == CombatReaction.CELL:
		_sheet_spr.scale = Vector2.ONE * SHEET_SCREEN_HEIGHT * char_height_scale / CombatReaction.HEIGHT
		_sheet_spr.offset = CombatReaction.CELL / 2.0 - CombatReaction.FEET
	else:
		_sheet_spr.scale = _standard_scale
		_sheet_spr.offset = _standard_offset


func _pose_to_anim(idx: int) -> String:
	return PlayerAnimRules.pose_to_anim(idx, _anim_state, is_on_floor())


func _show_pose(idx: int, dur: float) -> void:
	_pose_frame = idx
	_pose_timer = dur


# Render only reviewed sequences, keeping gameplay, legacy aim and the
# character's regular atlas untouched. Pixel anchors are in source coordinates.
const CLIPS := {
	"fighter": {
		"impact": [
			["fighter_hurt_comic", 528, 1893, 1648],
			["fighter_hurt_mid2", 553, 1887, 1677],
			["fighter_fb_clutch_v2", 606, 1911, 1688]
		]
	},
	"sprinter": {
		"impact": [
			["sprinter_hurt_comic", 544, 1878, 1693],
			["sprinter_hurt_unify", 579, 1858, 1727],
			["sprinter_hurt_mid2", 643, 1900, 1660]
		]
	},
	"tank": {
		"impact": [
			["tank_hurt_mid2", 609, 1902, 1739],
			["tank_fb_clutch_v2", 595, 1823, 1680]
		]
	},
	"bosozoku": {
		"impact": [
			["bosozoku_hurt_comic", 567, 1900, 1725],
			["bosozoku_hurt_mid2", 564, 1893, 1716],
			["bosozoku_fb_clutch_v3", 578, 1910, 1735]
		],
		"stride": [
			["bosozoku_walk_pass_rightsupport", 562, 1906, 1756],
			["bosozoku_walk_opp", 586, 1785, 1580],
			["bosozoku_walk_pass_leftsupport", 578, 1915, 1758],
			["bosozoku_walk_cross", 578, 1874, 1643]
		]
	},
	"kid": {
		"victory": [
			["kid_victory_start", 588, 1889, 1726],
			["kid_victory_recover", 587, 1914, 1705]
		]
	},
	"thunder_guard": {
		"victory": [
			["thunder_guard_victory_start", 591, 1874, 1593],
			["thunder_guard_victory_recover", 602, 1927, 1763]
		]
	}
}
var _clip: Sprite2D
var _clip_assets := {}
var _clear_time := 0.0
var _stride_time := 0.0

func celebrate_clear() -> void:
	if not dead and CLIPS.get(character_id, {}).has("victory"):
		_clear_time = 1.2

func _clear_clip() -> void:
	if not is_instance_valid(_clip) or not _clip.visible:
		return
	_clip.hide()
	_clip.texture = null
	if is_instance_valid(_sheet_spr):
		_sheet_spr.show()
	else:
		visual.get_node("CharaTex").show()

func _play_clip(key: String, progress: float) -> bool:
	var sequence: Array = CLIPS.get(character_id, {}).get(key, [])
	if sequence.is_empty():
		return false
	var spec: Array = sequence[clampi(int(progress * sequence.size()), 0, sequence.size()-1)]
	var path := "res://assets/motion40/%s.webp" % spec[0]
	if not _clip_assets.has(path):
		_clip_assets[path] = VisualAssets.texture(path)
	var source := _clip_assets[path] as Texture2D
	if source == null:
		return false
	if not is_instance_valid(_clip):
		_clip = Sprite2D.new()
		_clip.name = "ReviewedPose"
		_clip.centered = false
		_clip.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		visual.add_child(_clip)
	_clip.texture = source
	_clip.scale = Vector2.ONE * SHEET_SCREEN_HEIGHT * char_height_scale / float(spec[3])
	_clip.position = Vector2(0, FEET_Y) - Vector2(spec[1],spec[2]) * _clip.scale
	visual.get_node("CharaTex").hide()
	if is_instance_valid(_sheet_spr):
		_sheet_spr.hide()
	_clip.show()
	return true

func _update_pose_frame(delta: float) -> void:
	if _pose_timer > 0.0:
		_pose_timer = maxf(_pose_timer - delta, 0.0)
	var chara := visual.get_node_or_null("CharaTex") as Sprite2D if visual else null
	if chara == null:
		return
	if _pose_dir == "" and chara.texture:
		_pose_dir = chara.texture.resource_path.get_base_dir()
	var idx := PlayerAnimRules.select_pose({
		"dead": dead, "anim_state": _anim_state, "pose_timer": _pose_timer,
		"pose_frame": _pose_frame, "hurt_time": _hurt_time,
		"on_floor": is_on_floor(), "crouch_held": _is_crouch_held(),
		"is_bot": is_bot, "anim_time": _anim_time, "carry_item": carry_item,
		"aiming": gun_drawn and not half_zombie and not in_vehicle and carry_item == "", "current_weapon": current_weapon})
	var walking := not dead and character_id == "bosozoku" and _pose_to_anim(idx) == "walk"
	_stride_time = fposmod(_stride_time + delta, 0.58) if walking else 0.0
	_clear_time = maxf(0.0, _clear_time - delta)
	if not dead and not in_vehicle:
		if _hurt_time > 0 and _play_clip("impact", 1.0 - _hurt_time/HURT_DURATION):
			return
		if _clear_time > 0 and _play_clip("victory", 1.0 - _clear_time/1.2):
			return
		if walking and _play_clip("stride", _stride_time/0.58):
			return
	_clear_clip()
	if _sheet_spr != null:
		_pose_frame_shown = -1
		var anim := SpriteSheet.resolve(_sheet_info, _pose_to_anim(idx))
		if _sheet_spr.animation != anim:
			_sheet_spr.play(anim)
			_align_reviewed_frame()
		return
	var tex := _pose_tex(idx)
	_pose_frame_shown = idx if tex else -1
	if tex and chara.texture != tex:
		chara.texture = tex
		# 不同帧尺寸不一样，保持脚底对齐（标准帧高 34）
		var ox := 0.0
		var ch := _aim_char_key()
		if idx >= 900 and AimFrames.DATA.has(ch) and AimFrames.DATA[ch].has(idx):
			# 持枪帧右边加宽了一截（手臂 + 枪），身体要保持在原位
			ox = (float(AimFrames.DATA[ch][idx][2]) - float(AimFrames.DATA[ch][idx][3])) / 2.0
		chara.offset = Vector2(ox, (34.0 - tex.get_height()) / 2.0)


func _set_anim(n: String) -> void:
	if n == _anim_state:
		return
	_anim_state = n
	if n == "death":
		_start_death_anim()


func _start_death_anim() -> void:
	for t in _anim_tweens:
		if t.is_valid():
			t.kill()
	_anim_tweens.clear()
	var t := create_tween()
	_anim_tweens.append(t)
	t.set_parallel(true)
	t.tween_property(visual, "rotation", PI / 2.0, 0.5)
	t.tween_property(visual, "position:y", visual.position.y + 8.0, 0.5)


func _update_anim(delta: float) -> void:
	_anim_time += delta
	_update_pose_frame(delta)
	if _hurt_time > 0.0:
		_hurt_time = maxf(_hurt_time - delta, 0.0)
	if _recoil > 0.0:
		_recoil = maxf(_recoil - delta, 0.0)

	if _anim_state == "death":
		return

	var k := 1.0 - exp(-18.0 * delta)
	var pose := PlayerAnimRules.body_pose(_anim_state, _anim_time)
	var body_y := float(pose["body_y"])
	var body_rot := float(pose["body_rot"])
	var t_arm_l := float(pose["arm_l"])
	var t_arm_r := float(pose["arm_r"])
	var t_leg_l := float(pose["leg_l"])
	var t_leg_r := float(pose["leg_r"])
	arm_l.rotation = lerp_angle(arm_l.rotation, t_arm_l, k)
	arm_r.rotation = lerp_angle(arm_r.rotation, t_arm_r, k)
	leg_l.rotation = lerp_angle(leg_l.rotation, t_leg_l, k)
	leg_r.rotation = lerp_angle(leg_r.rotation, t_leg_r, k)

	visual.position.y = body_y + depth_y
	z_index = 20 + int(depth_y)
	visual.position.x = -4.0 * facing * (_recoil / RECOIL_DURATION)
	visual.rotation = body_rot + (deg_to_rad(-8.0) if _hurt_time > 0.0 else 0.0)

	# 蓄力时身体微微发抖（±1px）
	var charging := _is_melee_held() and charge_time > 0.3 and not dead
	if charging:
		visual.position.x += randf_range(-1.0, 1.0)
		visual.position.y += randf_range(-1.0, 1.0)


# ---- 夸张表情 ----
func set_expression(expr: String) -> void:
	current_expression = expr
	_apply_expression()


func _apply_expression() -> void:
	if _expr_tween and _expr_tween.is_valid():
		_expr_tween.kill()
	var flattened := current_expression == "flattened"
	var stare := current_expression == "stare"
	var grin := current_expression == "grin"
	var want_tongue := current_expression == "tongue_out"

	eye_l.visible = not flattened
	eye_r.visible = not flattened
	eye_cross_l.visible = flattened
	eye_cross_r.visible = flattened
	brow_l.visible = stare
	brow_r.visible = stare
	mouth.visible = not grin and not want_tongue
	mouth_big.visible = grin or want_tongue
	tongue.visible = want_tongue

	_expr_tween = create_tween()
	_expr_tween.set_parallel(true)
	_expr_tween.tween_property(head, "scale:y", 0.6 if flattened else 1.0, 0.1)
	var eye_s := Vector2(1.5, 1.5) if stare else (Vector2(1.0, 0.3) if grin else Vector2.ONE)
	_expr_tween.tween_property(eye_l, "scale", eye_s, 0.1)
	_expr_tween.tween_property(eye_r, "scale", eye_s, 0.1)


func _update_expression(delta: float) -> void:
	if _expr_timer > 0.0:
		_expr_timer = maxf(_expr_timer - delta, 0.0)
	var forced := "normal"
	if dead:
		forced = "normal"
	elif hp < get_max_hp() * 0.3:
		forced = "flattened"
	elif _expr_timer > 0.0:
		forced = _temp_expr
	else:
		_idle_expr_timer -= delta
		if _idle_expr_timer <= 0.0:
			_idle_expr_timer = randf_range(3.0, 5.0)
			_temp_expr = "grin" if randf() < 0.5 else "tongue_out"
			_expr_timer = 0.8
			forced = _temp_expr
	if forced != current_expression:
		set_expression(forced)


# ---- V1.0 武器系统 ----
func switch_weapon(name: String) -> bool:
	if not WEAPONS.has(name):
		return false
	if name != current_weapon:
		current_weapon = name
		shoot_cooldown = 0.0
		weapon_changed.emit(name)
	_refresh_ammo_hud()
	return true


func get_weapon_max_ammo(name: String) -> int:
	var m := int(WEAPONS.get(name, {}).get("max_ammo", -1))
	if m > 0:
		m = int(round(float(m) * ProfilePort.weapon_clip_mult(name)))  # V3.4 武器升级：弹夹变大
	return m


func _refresh_ammo_hud() -> void:
	var cur: int = int(weapon_ammo.get(current_weapon, -1))
	var mx := get_weapon_max_ammo(current_weapon)
	ammo_changed.emit(cur, mx)
	grenade_changed.emit(int(weapon_ammo.get("grenade", 0)))


# ---- 判断当前能不能开枪（V3.1：手枪也算，掏枪状态下永远有枪）----
func has_gun_equipped() -> bool:
	if half_zombie or not gun_drawn:
		return false
	var cur: int = int(weapon_ammo.get(current_weapon, 0))
	return cur != 0


# ---- V3.1 收枪 / 掏枪 ----
func toggle_gun() -> void:
	if dead or half_zombie:
		return
	if gun_locked and not gun_drawn:
		var fxl := PresentationPort.fx(self)
		if fxl:
			fxl.text(global_position + Vector2(0, -70), "这关不许用枪!", Color(1.0, 0.45, 0.3))
		return
	gun_drawn = not gun_drawn
	var fx := PresentationPort.fx(self)
	if fx and fx.has_method("text"):
		fx.text(global_position + Vector2(0, -70), "掏枪!" if gun_drawn else "空手!", Color(1.0, 0.85, 0.2) if gun_drawn else Color(1.0, 0.45, 0.3))
	weapon_changed.emit(current_weapon if gun_drawn else "fist")


# V3.4「贴脸踢带击退」被动：贴脸踢把前面的丧尸踢倒往后滑
func _kick_knock() -> void:
	for z in get_tree().get_nodes_in_group("zombies"):
		var n := z as Node2D
		if n == null or n.is_queued_for_deletion() or not n.has_method("knock_down"):
			continue
		var dx := n.global_position.x - global_position.x
		if dx * float(facing) > -6.0 and absf(dx) < CLOSE_KICK_RANGE + 8.0 and absf(n.global_position.y - global_position.y) < 40.0:
			n.knock_down(float(facing))


# 前方贴脸有没有敌人（有 → 射击键自动变踢）
func _enemy_close_in_front() -> bool:
	for z in get_tree().get_nodes_in_group("zombies"):
		var n := z as Node2D
		if n == null or n.is_queued_for_deletion():
			continue
		if "dead" in n and n.dead:
			continue
		if "dying" in n and bool(n.get("dying")):
			continue
		var dx := n.global_position.x - global_position.x
		if dx * float(facing) > -6.0 and absf(dx) < CLOSE_KICK_RANGE and absf(n.global_position.y - global_position.y) < 40.0:
			return true
	return false


# ---- V3.2 举起地上的东西（像热血物语那样举过头顶）----
func carry(item: String) -> void:
	if item == "":
		return
	if carry_item != "":
		throw_item()
	carry_item = item
	if _carry_spr == null:
		_carry_spr = Sprite2D.new()
		_carry_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_carry_spr.scale = Vector2(2, 2)
		_carry_spr.z_index = 5
		add_child(_carry_spr)
	var path := VisualFrameRules.item_texture_path(item)
	_carry_spr.texture = VisualAssets.texture(path) if VisualAssets.has(path) else null
	_carry_spr.position = Vector2(0, -45)
	_carry_spr.visible = true


# 扔：举着东西就扔东西；拿着铁管等就把它扔出去；都没有就扔手雷
func throw_item() -> bool:
	var id := carry_item
	if id == "" and equipped_melee_weapon != "" and Thrown.is_throwable(equipped_melee_weapon):
		id = equipped_melee_weapon
		equipped_melee_weapon = ""
		melee_weapon_durability = 0
		current_melee_range_mult = 1.0
	elif id != "":
		carry_item = ""
		if _carry_spr:
			_carry_spr.visible = false
	if id == "":
		return false
	var th := Thrown.new()
	th.setup(id, global_position + Vector2(14.0 * facing, -48.0), float(facing), global_position.y)
	get_tree().current_scene.add_child(th)
	_show_pose(POSE_PUNCH[1], 0.22)
	PresentationPort.play_sound("throw")
	return true


# ---- V3.1 手雷单独一个键（合金弹头式），不用切武器 ----
# V3.2：这个键现在叫「扔」，先扔手上 / 头顶的东西，没有才扔手雷
func throw_grenade() -> void:
	if dead or half_zombie:
		return
	if throw_item():
		return
	var n: int = int(weapon_ammo.get("grenade", 0))
	if n <= 0:
		var fx := PresentationPort.fx(self)
		if fx and fx.has_method("text"):
			fx.text(global_position + Vector2(0, -70), "没雷了", Color(0.8, 0.8, 0.8))
		return
	weapon_ammo["grenade"] = n - 1
	PresentationPort.play_sound("throw")
	grenade_requested.emit(global_position + Vector2(10.0 * facing, -30.0), Vector2(facing, 0.0))
	_show_pose(POSE_PUNCH[0], 0.18)
	_refresh_ammo_hud()


# 当前帧的枪口世界坐标（持枪姿势帧里记录了枪口像素位置）
func _bus_weapon_switched(weapon_id: String) -> void:
	var bus := PresentationPort.bus(self)
	if bus:
		bus.weapon_switched.emit(weapon_id)


func get_muzzle_pos() -> Vector2:
	if _sheet_spr != null:
		var hp_pt = SpriteSheet.hand_point(_sheet_info, String(_sheet_spr.animation), _sheet_spr.frame)
		if hp_pt != null:
			# 握枪点往前 12 px 当枪口（枪的 weapons.json 到了再按 grip / muzzle 算）
			var cell := SpriteSheet.vec(_sheet_info.get("cell", [64, 64]))
			var local: Vector2 = hp_pt + Vector2(12.0, 0.0) - cell / 2.0 + _sheet_spr.offset
			return _sheet_spr.to_global(local)
	var chara := visual.get_node_or_null("CharaTex") as Sprite2D if visual else null
	var ch := _aim_char_key()
	if chara and chara.texture and _pose_frame_shown >= 900 and AimFrames.DATA.has(ch) and AimFrames.DATA[ch].has(_pose_frame_shown):
		var m: Array = AimFrames.DATA[ch][_pose_frame_shown]
		var sz := chara.texture.get_size()
		var local := Vector2(float(m[0]), float(m[1])) - sz / 2.0 + chara.offset
		return chara.to_global(local)
	return global_position + Vector2(22.0 * facing, -30.0)


func _try_shoot() -> void:
	if half_zombie:  # V1.1 半尸化：锁武器，不发射子弹
		return
	if dead or shoot_cooldown > 0.0:
		return
	var cur: int = int(weapon_ammo.get(current_weapon, -1))
	if cur == 0:  # 有限弹药打空
		return
	if cur > 0:
		weapon_ammo[current_weapon] = cur - 1
	shoot_cooldown = float(WEAPONS[current_weapon].cooldown) / ProfilePort.weapon_rate_mult(current_weapon)  # V3.4 武器升级

	var d := Vector2(facing, 0.0)
	var muzzle := get_muzzle_pos()
	var fx := PresentationPort.fx(self)
	if fx and fx.has_method("muzzle"):
		fx.muzzle(muzzle, d, current_weapon)
		if current_weapon != "grenade":
			fx.shell(muzzle + Vector2(-10.0 * facing, 2.0), facing, global_position.y)
	var spread := special_ammo == "spread" and current_weapon in ["pistol", "machine_gun"]
	PresentationPort.play_sound(current_weapon, -3.0 if current_weapon in ["machine_gun", "flamer"] else 0.0)
	var bus := PresentationPort.bus(self)
	if bus:
		bus.shot_fired.emit(String(current_weapon), muzzle, int(facing))
	match current_weapon:
		"pistol", "machine_gun", "rocket":
			shoot_requested.emit(muzzle, d)
			if spread:
				shoot_requested.emit(muzzle, d.rotated(deg_to_rad(-12)))
				shoot_requested.emit(muzzle, d.rotated(deg_to_rad(12)))
		"flamer":
			# 喷火：一团一团往前喷，上下抖一点
			shoot_requested.emit(muzzle, d.rotated(deg_to_rad(randf_range(-8, 8))))
		"laser":
			laser_fired.emit(muzzle, d)
		"shotgun":
			# 5 颗扇形弹片，±20° 散布
			for i in 5:
				var ang_deg := -20.0 + float(i) * 10.0
				shoot_requested.emit(muzzle, d.rotated(deg_to_rad(ang_deg)))
		"grenade":
			grenade_requested.emit(muzzle, d)

	_recoil = RECOIL_DURATION

	# 弹药耗尽（非手枪）自动切回手枪
	var now: int = int(weapon_ammo.get(current_weapon, -1))
	if now == 0 and current_weapon != "pistol":
		switch_weapon("pistol")
	else:
		_refresh_ammo_hud()


func _emit_melee_triggered(action_kind: String) -> void:
	var bus := PresentationPort.bus(self)
	if bus:
		bus.melee_triggered.emit(player_index, action_kind, global_position, int(facing), current_melee_damage)


# ---- V1.0 格斗连击 / 蓄力 ----
# V2.1 扩展：dash 期间触发冲刺拳；装备近战武器时改为武器挥舞；
# 否则走原拳连击/蓄力逻辑。拳踢交替时第 3 击伤害 ×1.5。
func _resolve_melee() -> void:
	if dead:
		return
	# ---- V2.1 冲刺拳（dash 期间按 melee）----
	if dash_active:
		dash_active = false
		dash_timer = 0.0
		current_melee_damage = DASH_PUNCH_DAMAGE
		current_melee_range_mult = 1.0
		velocity.x += facing * 300.0
		_temp_expr = "grin"
		_expr_timer = 0.5
		_play_melee_anim(1, true)
		_register_combo_alt("punch")
		current_melee_damage = int(round(float(current_melee_damage) * char_atk_mult))
		if combo_alt_count >= 3:
			current_melee_damage = int(round(float(current_melee_damage) * COMBO_ALT_BONUS))
		_emit_melee_triggered("dash_punch")
		melee_requested.emit(global_position, Vector2(facing, 0.0))
		return
	# ---- V2.1 近战武器挥舞（装备日用品武器后 melee 键改为挥武器）----
	if equipped_melee_weapon != "":
		var wdef: Dictionary = Weapons.MELEE_WEAPONS.get(equipped_melee_weapon, {})
		var wdmg: int = int(wdef.get("damage", 4))
		current_melee_range_mult = float(wdef.get("range_mult", 1.0))
		current_melee_damage = int(round(float(wdmg) * char_atk_mult))
		melee_weapon_durability -= 1
		_temp_expr = "grin"
		_expr_timer = 0.5
		_play_melee_anim(1, false)
		_register_combo_alt("punch")
		if combo_alt_count >= 3:
			current_melee_damage = int(round(float(current_melee_damage) * COMBO_ALT_BONUS))
		_emit_melee_triggered("weapon_swing")
		melee_requested.emit(global_position, Vector2(facing, 0.0))
		if melee_weapon_durability <= 0:
			_break_melee_weapon()
		return
	# ---- 原拳连击 / 蓄力（徒手）----
	current_melee_range_mult = 1.0
	var action_kind := "punch_1"
	if charge_time >= CHARGE_THRESHOLD:
		# 蓄力重击
		melee_finisher = false
		current_melee_damage = CHARGE_DAMAGE
		combo_count = 0
		combo_timer = 0.0
		action_kind = "charge"
		_temp_expr = "stare"
		_expr_timer = 0.4
		_play_melee_anim(-1, true)
	else:
		# 连击推进
		combo_count = (combo_count % 3) + 1
		melee_finisher = combo_count == 3
		combo_timer = COMBO_WINDOW
		current_melee_damage = COMBO_DAMAGES[combo_count - 1]
		action_kind = "punch_%d" % combo_count
		_temp_expr = "grin"
		_expr_timer = 0.5
		var side := 1 if combo_count % 2 == 1 else -1
		_play_melee_anim(side, combo_count == 3)
	# V1.2：角色攻击倍率作用于近战伤害（不改 COMBO/CHARGE 基线常量）
	current_melee_damage = int(round(float(current_melee_damage) * char_atk_mult))
	_register_combo_alt("punch")
	if combo_alt_count >= 3:
		current_melee_damage = int(round(float(current_melee_damage) * COMBO_ALT_BONUS))
	_emit_melee_triggered(action_kind)
	melee_requested.emit(global_position, Vector2(facing, 0.0))


# ---- V2.1 拳脚交替计数：追踪拳/踢交替，第 3 次交替击触发 ×1.5 ----
func _register_combo_alt(attack_type: String) -> void:
	if combo_last_type != "" and combo_last_type != attack_type and combo_timer > 0.0:
		combo_alt_count += 1
	else:
		combo_alt_count = 1
	combo_last_type = attack_type
	combo_timer = COMBO_WINDOW


# ---- V2.1 踢击（shoot 键在无枪时触发）----
func _try_kick() -> void:
	if dead or kick_cooldown > 0.0 or half_zombie:
		return
	kick_cooldown = KICK_COOLDOWN_TIME
	kick_count = (kick_count % 2) + 1
	current_melee_damage = KICK_DAMAGES[kick_count - 1]
	current_melee_range_mult = KICK_RANGE_MULT
	_register_combo_alt("kick")
	current_melee_damage = int(round(float(current_melee_damage) * char_atk_mult))
	if combo_alt_count >= 3:
		current_melee_damage = int(round(float(current_melee_damage) * COMBO_ALT_BONUS))
	_temp_expr = "grin"
	_expr_timer = 0.4
	var leg: Node2D = leg_r
	if leg and _melee_swing_tween and _melee_swing_tween.is_valid():
		_melee_swing_tween.kill()
	_melee_swing_tween = create_tween()
	_anim_tweens.append(_melee_swing_tween)
	_melee_swing_tween.tween_property(leg, "rotation", -0.8, 0.08)
	_melee_swing_tween.tween_property(leg, "rotation", 0.0, 0.14)
	_show_pose(POSE_KICK, 0.25)
	velocity.x += facing * 120.0
	_emit_melee_triggered("kick_%d" % kick_count)
	melee_requested.emit(global_position, Vector2(facing, 0.0))


# ---- V2.1 跳踢（空中按 shoot）----
func _try_jump_kick() -> void:
	if dead or half_zombie:
		return
	current_melee_damage = JUMP_KICK_DAMAGE
	current_melee_range_mult = KICK_RANGE_MULT
	velocity.y += 200.0
	_register_combo_alt("kick")
	current_melee_damage = int(round(float(current_melee_damage) * char_atk_mult))
	if combo_alt_count >= 3:
		current_melee_damage = int(round(float(current_melee_damage) * COMBO_ALT_BONUS))
	_temp_expr = "grin"
	_expr_timer = 0.3
	var leg: Node2D = leg_l
	if leg and _melee_swing_tween and _melee_swing_tween.is_valid():
		_melee_swing_tween.kill()
	_melee_swing_tween = create_tween()
	_anim_tweens.append(_melee_swing_tween)
	_melee_swing_tween.tween_property(leg, "rotation", -1.2, 0.1)
	_melee_swing_tween.tween_property(leg, "rotation", 0.0, 0.15)
	_show_pose(POSE_KICK, 0.3)
	_emit_melee_triggered("jump_kick")
	melee_requested.emit(global_position, Vector2(facing, 0.0))


# ---- V2.1 装备近战武器（日用品）----
func equip_melee_weapon(weapon_name: String) -> void:
	if not Weapons.MELEE_WEAPONS.has(weapon_name):
		return
	if equipped_melee_weapon != "":
		_break_melee_weapon()
	equipped_melee_weapon = weapon_name
	melee_weapon_durability = int(Weapons.MELEE_WEAPONS[weapon_name].get("durability", 10))
	var was_drawn := gun_drawn
	gun_drawn = false  # 捡起铁管 / 轮胎 / 桶盖 → 自动收枪，用道具打
	if was_drawn:
		weapon_changed.emit("fist")
	_temp_expr = "grin"
	_expr_timer = 0.4


# ---- V2.1 武器脱手（耐久归零或更换）----
func _break_melee_weapon() -> void:
	if equipped_melee_weapon == "":
		return
	var fly := ColorRect.new()
	fly.color = Color(0.6, 0.6, 0.6, 1.0)
	fly.size = Vector2(12, 4)
	fly.position = Vector2(10.0 * facing, -20.0)
	add_child(fly)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(fly, "position", Vector2(10.0 * facing, -20.0) + Vector2(facing * 120.0, -30.0), 0.35).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(fly, "modulate:a", 0.0, 0.35)
	tw.chain().tween_callback(func() -> void:
		if is_instance_valid(fly):
			fly.queue_free())
	equipped_melee_weapon = ""
	melee_weapon_durability = 0
	current_melee_range_mult = 1.0


func _play_melee_anim(side: int, lunge: bool) -> void:
	var arm: Node2D = arm_r if side >= 0 else arm_l
	if _melee_swing_tween and _melee_swing_tween.is_valid():
		_melee_swing_tween.kill()
	_melee_swing_tween = create_tween()
	_anim_tweens.append(_melee_swing_tween)
	_melee_swing_tween.tween_property(arm, "rotation", -1.5, 0.08)
	_melee_swing_tween.tween_property(arm, "rotation", 0.0, 0.14)
	_punch_alt = (_punch_alt + 1) % POSE_PUNCH.size()
	_show_pose(POSE_PUNCH[_punch_alt] if not lunge else POSE_PUNCH[1], 0.2)
	if lunge:
		velocity.x += facing * 260.0


# ---- V1.0 buff 系统 ----
func add_buff(name: String, duration: float) -> void:
	if active_buffs.has(name):
		active_buffs[name] = maxf(float(active_buffs[name]), duration)
	else:
		active_buffs[name] = duration
	_push_buffs()


func has_buff(name: String) -> bool:
	return active_buffs.has(name) and float(active_buffs[name]) > 0.0


func get_buff_multiplier(stat: String) -> float:
	match stat:
		"speed":
			return 1.3 if has_buff("sports_drink") else 1.0
		"attack":
			return 1.5 if has_buff("chili_rice") else 1.0
		"melee_range":
			# V1.0: iron_pipe buff 提供 ×1.5；V2.1: 叠加武器/踢击范围与角色近战范围
			var m := 1.5 if has_buff("iron_pipe") else 1.0
			return m * current_melee_range_mult * char_melee_range_mult
		"defense":
			return 0.5 if has_buff("armor_vest") else 1.0
	return 1.0


func _update_buffs(delta: float) -> void:
	if active_buffs.is_empty():
		return
	var changed := false
	for k in active_buffs.keys():
		active_buffs[k] = float(active_buffs[k]) - delta
		if float(active_buffs[k]) <= 0.0:
			active_buffs.erase(k)
			changed = true
	_buff_ui_timer -= delta
	if changed or _buff_ui_timer <= 0.0:
		_buff_ui_timer = 0.5
		_push_buffs()


func _push_buffs() -> void:
	var arr: Array = []
	for k in active_buffs.keys():
		arr.append({"name": k, "remaining": float(active_buffs[k])})
	buffs_changed.emit(arr)


func _try_melee() -> void:
	# 保留兼容入口（实际连击在 _physics_process 中按下/松开驱动）
	if dead:
		return
	_emit_melee_triggered("melee")
	melee_requested.emit(global_position, Vector2(facing, 0.0))


func take_damage(dmg: int) -> void:
	# ---- V1.1 载具伤害重定向：伤害打在载具上，玩家不掉血 ----
	if in_vehicle and current_vehicle and is_instance_valid(current_vehicle):
		current_vehicle.take_damage(dmg)
		return
	# ---- V1.1 跳车无敌帧期间不掉血 ----
	if vehicle_invincible:
		return
	if invincible or dead or star_time > 0.0:
		return
	# ---- V2.2 兄弟连携·挡枪：P2(bot) 在 P1 与敌人之间时替 P1 扛伤害 ----
	if player_index == 1 and not is_bot and _block_cooldown <= 0.0:
		if _try_p2_block(dmg):
			return
	var real := int(round(float(dmg) * get_buff_multiplier("defense")))
	# ---- V2.1 垃圾桶盖格挡：受击伤害 ×0.5，每次格挡耗 2 点耐久 ----
	if equipped_melee_weapon == "trash_lid" and melee_weapon_durability > 0:
		real = int(round(float(real) * 0.5))
		melee_weapon_durability -= 2
		if melee_weapon_durability <= 0:
			_break_melee_weapon()
	# V3.4 难度和「铁骨」被动 + V4.0 土元素护体(-25%)与霸体减伤(-20%)
	var el_def := 0.75 if active_element == "earth" else 1.0
	var sa_def := 0.80 if super_armor_time > 0.0 else 1.0
	real = int(round(float(real) * ProfilePort.diff("hurt") * (0.85 if has_passive("tough") else 1.0) * el_def * sa_def))
	real = maxi(real, 0)
	if real > 0:
		hits_taken += 1
		got_hit.emit(real)
		if not is_bot:
			PresentationPort.play_sound("hurt", -2.0)
			PresentationPort.vibrate(50)
	# V3.4「不死身」被动：每关一次，被打倒时满血站起
	max_hp = get_max_hp()
	if (hp - real) <= 0 and not second_wind_used and has_passive("second_wind"):
		second_wind_used = true
		hp = max_hp
		hp_changed.emit(hp, max_hp)
		var bus_sw := PresentationPort.bus(self)
		if bus_sw:
			bus_sw.player_stood_up.emit(player_index, character_id, "second_wind")
		var fxs := PresentationPort.fx(self)
		if fxs:
			fxs.text(global_position + Vector2(0, -90), "不死身！", Color(1.0, 0.4, 0.3))
		return
	# ---- V2.2 根性起身：本次伤害会致死时，消耗热血魂原地站起 ----
	var actual_max := max_hp
	if (hp - real) <= 0 and can_stand_up and energy >= STAND_UP_ENERGY_COST and energy < MAX_ENERGY:
		_do_stand_up()
		return
	hp = maxi(hp - real, 0)
	hp_changed.emit(hp, actual_max)
	var bus_hit := PresentationPort.bus(self)
	if bus_hit and real > 0:
		bus_hit.player_hurt.emit(player_index, character_id, real, hp, actual_max)
	invincible = true
	visual.modulate = Color(1.0, 0.45, 0.45, 1.0)
	_hurt_time = HURT_DURATION
	# V3.0 挨打：红色火花 + 震屏（只有 1P 挨打才震，队友挨打不震）
	var _fx := PresentationPort.fx(self)
	if _fx:
		_fx.spark(global_position + Vector2(0, -24), false, Color(1.0, 0.3, 0.25))
	if player_index == 1 and not is_bot:
		if _fx:
			_fx.shake(4.0, 0.15)
	_temp_expr = "stare"
	_expr_timer = 0.3
	var flash := create_tween()
	_anim_tweens.append(flash)
	flash.tween_interval(HURT_DURATION)
	flash.tween_callback(func() -> void:
		visual.modulate = Color.WHITE
		_hurt_time = 0.0
	)
	var wait := create_tween()
	_anim_tweens.append(wait)
	wait.tween_interval(0.5)
	wait.tween_callback(func() -> void:
		invincible = false
	)
	if hp <= 0:
		dead = true
		if bus_hit:
			bus_hit.player_died.emit(player_index, character_id, global_position)
		died.emit()


# ---- V2.2 挡枪：P2(bot) 位于 P1 与最近敌人之间且距 P1 < 50px 时，替 P1 扛伤 ----
# 返回 true 表示已挡下（P1 本次不掉血）
func _try_p2_block(dmg: int) -> bool:
	var teammate: Player = null
	for p in get_tree().get_nodes_in_group("players"):
		if p is Player and p != self and not p.dead and not p.is_queued_for_deletion():
			teammate = p
			break
	if teammate == null:
		return false
	# 距 P1 必须足够近（< 50px）
	if global_position.distance_to(teammate.global_position) >= 50.0:
		return false
	# 找最近的存活敌人
	var nearest: Node2D = null
	var best_d: float = INF
	for z in get_tree().get_nodes_in_group("zombies"):
		if z == null or z.is_queued_for_deletion():
			continue
		var is_dying: bool = false
		if "dying" in z:
			is_dying = bool(z.get("dying"))
		if is_dying:
			continue
		var d: float = global_position.distance_to(z.global_position)
		if d < best_d:
			best_d = d
			nearest = z
	if nearest == null:
		return false
	# P2.x 必须在 P1.x 与敌人 x 之间
	var p1x: float = global_position.x
	var tx: float = teammate.global_position.x
	var ex: float = nearest.global_position.x
	if absf(tx - p1x) < 0.01:
		return false
	var between := (tx > minf(p1x, ex) - 1.0) and (tx < maxf(p1x, ex) + 1.0)
	if not between:
		return false
	# 挡枪成功：伤害转嫁给 P2，P2 表情 stare，30% 概率气泡，启动冷却
	teammate.take_damage(dmg)
	teammate.set_expression("stare")
	_block_cooldown = BLOCK_COOLDOWN
	if randf() < 0.3:
		teammate._show_bubble("交给我！")
	return true


# ---- V2.2 根性起身演出：消耗热血魂，恢复 30% HP，进入起身硬直 ----
func _do_stand_up() -> void:
	energy -= STAND_UP_ENERGY_COST
	energy_changed.emit(energy, MAX_ENERGY)
	max_hp = get_max_hp()
	var actual_max := max_hp
	hp = int(actual_max * STAND_UP_HP_RATIO)
	can_stand_up = false
	standing_up = true
	_stand_up_hastened = false
	_stand_up_timer = STAND_UP_DURATION
	hp_changed.emit(hp, actual_max)
	# 演出：从倒地旋转恢复，身体微微发抖
	for t in _anim_tweens:
		if t.is_valid():
			t.kill()
	_anim_tweens.clear()
	var t := create_tween()
	_anim_tweens.append(t)
	t.set_parallel(true)
	t.tween_property(visual, "rotation", 0.0, 0.3).set_trans(Tween.TRANS_BACK)
	t.tween_property(visual, "position:y", 0.0, 0.3)
	set_expression("normal")
	invincible = true
	var wait := create_tween()
	_anim_tweens.append(wait)
	wait.tween_interval(0.6)
	wait.tween_callback(func() -> void:
		invincible = false
	)
	var bus := PresentationPort.bus(self)
	if bus:
		bus.player_stood_up.emit(player_index, character_id, "guts")
	stood_up.emit(player_index)


# ---- V2.2 漂浮气泡（挡枪"交给我！"/救援"振作点！"）----
func _show_bubble(text: String) -> void:
	var lbl := Label.new()
	lbl.text = text
	lbl.position = Vector2(-20.0, -60.0)
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.95, 0.4, 1.0))
	add_child(lbl)
	var tw := create_tween()
	_anim_tweens.append(tw)
	tw.set_parallel(true)
	tw.tween_property(lbl, "position:y", -80.0, 0.8).set_trans(Tween.TRANS_LINEAR)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.8)
	tw.chain().tween_callback(func() -> void:
		if is_instance_valid(lbl):
			lbl.queue_free())


func add_energy(amount: float) -> void:
	energy = clampf(energy + amount, 0.0, MAX_ENERGY)
	energy_changed.emit(energy, MAX_ENERGY)


func add_ammo(amount: int) -> void:
	ammo = clampi(ammo + amount, 0, MAX_AMMO)
	# 兼容旧掉落：同时补当前主武器弹药（手持手枪/手雷时补机枪）
	var target := current_weapon
	if target == "pistol" or target == "grenade":
		target = "machine_gun"
	var mx := get_weapon_max_ammo(target)
	if mx > 0:
		weapon_ammo[target] = mini(int(weapon_ammo.get(target, 0)) + amount, mx)
	_refresh_ammo_hud()


func heal(amount: int) -> void:
	if amount <= 0 or dead:
		return
	max_hp = get_max_hp()
	hp = mini(hp + amount, max_hp)
	hp_changed.emit(hp, max_hp)


# 商店发货接收（原 economy 直写 weapon_ammo/add_buff/heal/add_energy，
# 现由 economy 组 effect 调用；顺序与原分支一致：弹药→刷 HUD→buff→回血→能量）
# effect: {ammo: {weapon: int}, buffs: [[id, duration], ...], heal: int, energy: float}
func apply_purchase_effect(effect: Dictionary) -> void:
	var ammo_gain: Dictionary = effect.get("ammo", {})
	for weapon in ammo_gain:
		weapon_ammo[weapon] = int(weapon_ammo.get(weapon, 0)) + int(ammo_gain[weapon])
	if not ammo_gain.is_empty():
		_refresh_ammo_hud()
	for b in effect.get("buffs", []):
		add_buff(String(b[0]), float(b[1]))
	if effect.has("heal"):
		heal(int(effect["heal"]))
	if effect.has("energy"):
		add_energy(float(effect["energy"]))


# ---- V1.1 半尸化变身系统 ----
func trigger_half_zombie() -> void:
	if half_zombie:
		return
	half_zombie = true
	set_expression("flattened")  # 变身时表情夸张
	# 变身演出：身体 scale 1.0→1.2→1.0，modulate 闪绿
	var s0: Vector2 = visual.scale
	var t := create_tween()
	t.tween_property(visual, "scale", s0 * 1.2, 0.15).set_trans(Tween.TRANS_BACK)
	t.tween_property(visual, "scale", s0, 0.15)
	var g := create_tween()
	g.tween_property(visual, "modulate", Color(0.5, 1.0, 0.5, 1.0), 0.12)
	g.tween_property(visual, "modulate", Color.WHITE, 0.2)
	half_zombie_changed.emit(true, player_index)


func cure_half_zombie() -> void:
	if not half_zombie:
		return
	half_zombie = false
	set_expression("normal")
	visual.modulate = Color.WHITE
	modulate = Color.WHITE
	blood_spray_cooldown = 0.0
	half_zombie_changed.emit(false, player_index)


func _blood_spray() -> void:
	blood_spray_cooldown = BLOOD_SPRAY_INTERVAL
	# 检测前方扇形范围内的敌对目标（含精英 / Boss）
	var face_vec := Vector2(facing, 0.0)
	for z in get_tree().get_nodes_in_group("zombies"):
		if z == null or not (z is Node2D) or z.is_queued_for_deletion() or not z.has_method("take_damage"):
			continue
		if "dying" in z and bool(z.get("dying")):
			continue
		var to_z: Vector2 = (z as Node2D).global_position - global_position
		if to_z.length() < BLOOD_SPRAY_RANGE and to_z.length_squared() > 0.001 and to_z.normalized().dot(face_vec) > 0.0:
			z.take_damage(BLOOD_SPRAY_DAMAGE)
	# 视觉：3-5 个红色粒子朝 facing 扇形飞出，0.3s 后 queue_free
	var count := 3 + randi() % 3
	for i in count:
		var p := ColorRect.new()
		p.color = Color(0.8, 0.05, 0.05, 0.9)
		p.size = Vector2(6, 6)
		p.position = Vector2(8.0 * facing, -20.0)
		add_child(p)
		var spread := deg_to_rad(randf_range(-30.0, 30.0))
		var vel := Vector2(facing, 0.0).rotated(spread) * randf_range(120.0, 220.0)
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(p, "position", p.position + vel * 0.3, 0.3).set_trans(Tween.TRANS_LINEAR)
		tw.tween_property(p, "modulate:a", 0.0, 0.3)
		tw.chain().tween_callback(func() -> void:
			if is_instance_valid(p):
				p.queue_free())


# ---- V1.1 收服援护接口 ----
func add_assist(unit_data: Dictionary) -> void:
	assist_units.append(unit_data)


func get_assist_count() -> int:
	return assist_units.size()


# ---- V1.1 载具：设置跳车无敌帧 ----
func set_invincible(duration: float) -> void:
	vehicle_invincible = true
	vehicle_invincible_timer = duration


func reset() -> void:
	for t in _anim_tweens:
		if t.is_valid():
			t.kill()
	_anim_tweens.clear()
	max_hp = get_max_hp()
	hp = max_hp
	ammo = MAX_AMMO
	energy = 0.0
	dead = false
	invincible = false
	velocity = Vector2.ZERO
	visual.position = Vector2.ZERO
	visual.rotation = 0.0
	visual.modulate = Color.WHITE
	arm_l.rotation = 0.0
	arm_r.rotation = 0.0
	leg_l.rotation = 0.0
	leg_r.rotation = 0.0
	_anim_state = "idle"
	_anim_time = 0.0
	_hurt_time = 0.0
	_recoil = 0.0
	# ---- V1.0 新增状态复位 ----
	current_weapon = "pistol"
	weapon_ammo = {"pistol": -1, "machine_gun": 0, "shotgun": 0, "grenade": START_GRENADES, "flamer": 0, "rocket": 0, "laser": 0}
	gun_drawn = true
	gun_locked = false
	carry_item = ""
	if _carry_spr != null:
		_carry_spr.visible = false
	melee_finisher = false
	hits_taken = 0
	second_wind_used = false
	special_ammo = ""
	special_ammo_time = 0.0
	star_time = 0.0
	magnet_time = 0.0
	active_element = ""
	element_time = 0.0
	super_armor_time = 0.0
	shadow_cloak_time = 0.0
	_cloak_fx_t = 0.0
	depth_y = 0.0
	touch_depth_axis = 0.0
	skill_cd.assign([0.0, 0.0, 0.0])
	_skill_prev_keys.assign([false, false, false])
	bag.clear()
	shoot_cooldown = 0.0
	combo_count = 0
	combo_timer = 0.0
	current_melee_damage = 2
	charge_time = 0.0
	active_buffs = {}
	_buff_ui_timer = 0.0
	# ---- V2.1 拳脚/冲刺/近战武器状态复位 ----
	kick_count = 0
	kick_cooldown = 0.0
	combo_last_type = ""
	combo_alt_count = 0
	dash_active = false
	dash_timer = 0.0
	jump_kick_hardstun = 0.0
	_dash_clock = 0.0
	_dash_press_dir = 0.0
	_dash_press_time = -999.0
	_prev_axis = 0.0
	equipped_melee_weapon = ""
	melee_weapon_durability = 0
	current_melee_range_mult = 1.0
	# ---- V2.2 根性起身 / 挡枪状态复位 ----
	can_stand_up = true
	standing_up = false
	_stand_up_timer = 0.0
	_stand_up_hastened = false
	_block_cooldown = 0.0
	# ---- V1.1 援护列表清空 ----
	assist_units = []
	# ---- V1.1 载具状态复位 ----
	in_vehicle = false
	current_vehicle = null
	vehicle_invincible = false
	vehicle_invincible_timer = 0.0
	# ---- V1.1 半尸化状态复位 ----
	half_zombie = false
	blood_spray_cooldown = 0.0
	# ---- V1.3 人机队友状态复位 ----
	is_bot = false
	bot_target = null
	bot_attack_cooldown = 0.0
	bot_state = "follow"
	_bot_time = 0.0
	_bot_p1_stationary_time = 0.0
	if _expr_tween and _expr_tween.is_valid():
		_expr_tween.kill()
	current_expression = "normal"
	_temp_expr = "normal"
	_expr_timer = 0.0
	_idle_expr_timer = 4.0
	head.scale = Vector2.ONE
	eye_l.scale = Vector2.ONE
	eye_r.scale = Vector2.ONE
	eye_l.visible = true
	eye_r.visible = true
	eye_cross_l.visible = false
	eye_cross_r.visible = false
	brow_l.visible = false
	brow_r.visible = false
	mouth.visible = true
	mouth_big.visible = false
	tongue.visible = false
	hp_changed.emit(hp, max_hp)
	energy_changed.emit(energy, MAX_ENERGY)
	weapon_changed.emit(current_weapon)
	items_changed.emit()
	_refresh_ammo_hud()
	_push_buffs()
	# V1.2：重开恢复角色属性（倍率 + 角色对应 hp 上限 + 外观色），最后调用覆盖复位值
	apply_character(character_id)


# ======================================================================
# V1.4 人机队友（bot）控制层：强化走位/集火/救援，不改 P1 输入与既有逻辑
# ======================================================================

# 由 game.gd 调用：把 P2 设为 bot
func setup_as_bot(target: Node2D) -> void:
	is_bot = true
	bot_target = target
	bot_state = "follow"
	bot_attack_cooldown = 0.0
	_bot_time = 0.0
	_bot_p1_stationary_time = 0.0
	if gun_locked:
		gun_drawn = false
	switch_weapon(bot_preferred_weapon)


# 遍历 zombies 组，返回最近存活敌对目标（含精英 / Boss）；无则返回 null
func _bot_find_nearest_zombie() -> Node2D:
	var candidates: Array = []
	for z in get_tree().get_nodes_in_group("zombies"):
		if z == null or not (z is Node2D) or z.is_queued_for_deletion() or not z.has_method("take_damage"):
			continue
		if "dying" in z and bool(z.get("dying")):
			continue
		candidates.append({"ref": z, "dist_sq": global_position.distance_squared_to((z as Node2D).global_position)})
	return PlayerBot.pick_nearest(candidates)


# ---- V2.1 bot：查找附近的近战武器拾取物（铁管/轮胎/垃圾桶盖）----
func _bot_find_nearby_weapon_pickup() -> Node2D:
	var candidates: Array = []
	for n in get_tree().root.find_children("*", "ItemPickup", true, false):
		if n is ItemPickup and not n.is_queued_for_deletion():
			if Weapons.MELEE_WEAPONS.has(n.item_type):
				candidates.append({"ref": n, "dist": global_position.distance_to(n.global_position)})
	return PlayerBot.pick_weapon_pickup(candidates)


# 遍历所有敌对单位（zombies 组含普通丧尸/精英/Boss），按威胁优先级返回最优目标
# 精英/Boss > 普通丧尸；距离近者优先
func _bot_find_best_target() -> Node2D:
	var candidates: Array = []
	for n in get_tree().get_nodes_in_group("zombies"):
		if n == null or n.is_queued_for_deletion():
			continue
		# Elite / Boss 也在 zombies 组，且有 dying 属性
		var is_dying: bool = false
		if "dying" in n:
			is_dying = bool(n.get("dying"))
		if is_dying:
			continue
		# 判断是否高威胁（精英/Boss 组，或 FAT 普通丧尸）
		var is_high_threat := false
		if n.is_in_group("elites") or n.is_in_group("boss"):
			is_high_threat = true
		elif n is Zombie and n.ztype == Zombie.Type.FAT:
			is_high_threat = true
		candidates.append({"ref": n, "dist_sq": global_position.distance_squared_to(n.global_position),
			"high_threat": is_high_threat})
	return PlayerBot.pick_best_target(candidates)


# 查找 P1 正在面对的方向上最近的敌对单位（用于配合 P1 集火）
# P1 facing 方向 ±300px 范围内的最近目标，优先精英/Boss
func _bot_find_focus_target() -> Node2D:
	if not is_instance_valid(bot_target):
		return null
	var p1_face: int = bot_target.facing
	var p1_pos: Vector2 = bot_target.global_position
	var candidates: Array = []
	for n in get_tree().get_nodes_in_group("zombies"):
		if n == null or n.is_queued_for_deletion():
			continue
		var is_dying: bool = false
		if "dying" in n:
			is_dying = bool(n.get("dying"))
		if is_dying:
			continue
		var to_n: Vector2 = n.global_position - p1_pos
		# 只看 P1 面向方向的敌人
		if to_n.x != 0 and signf(to_n.x) != p1_face:
			continue
		var d: float = to_n.length()
		if d > 300.0:
			continue
		candidates.append({"ref": n, "dist": d,
			"high_threat": n.is_in_group("elites") or n.is_in_group("boss")})
	return PlayerBot.pick_focus_target(candidates)


# 统计指定位置附近 radius 内的存活敌对单位数量
func _bot_count_hostiles_near(pos: Vector2, radius: float) -> int:
	var distances: Array = []
	for n in get_tree().get_nodes_in_group("zombies"):
		if n == null or n.is_queued_for_deletion():
			continue
		var is_dying: bool = false
		if "dying" in n:
			is_dying = bool(n.get("dying"))
		if is_dying:
			continue
		distances.append(pos.distance_to(n.global_position))
	return PlayerBot.count_within(distances, radius)


# bot AI 主循环：撤退 > 救援 > 侧移避险 > 集火 > 攻击 > 跟随（含走位/1P指令影响）
func _bot_process(delta: float) -> void:
	bot_attack_cooldown = maxf(bot_attack_cooldown - delta, 0.0)
	_bot_time += delta
	var speed: float = SPEED * char_speed_mult * get_buff_multiplier("speed")
	var move_dir: float = 0.0
	var do_shoot := false
	var do_melee := false
	var do_kick := false  # V2.1 bot 踢击触发
	var target_valid := is_instance_valid(bot_target)

	# ---- V2.1 bot 拾取附近近战武器：无武器时移动到附近武器拾取物 ----
	if equipped_melee_weapon == "" and bot_state == "follow":
		var wp := _bot_find_nearby_weapon_pickup()
		if wp != null:
			var intent := PlayerBot.pickup_move(wp.global_position.x - global_position.x)
			if int(intent["facing"]) != 0:
				move_dir = float(intent["move_dir"])
				facing = int(intent["facing"])

	# ---- 追踪 P1 站定状态（1P 指令影响：站定时靠拢防守阵型）----
	if target_valid:
		_bot_p1_stationary_time = PlayerBot.stationary_time(
			_bot_p1_stationary_time, delta, bot_target.velocity.x, bot_target.is_on_floor())

	# ---- 查找自身最近的高威胁单位（精英/Boss/FAT）----
	var danger_enemy: Node2D = null
	var danger_dist: float = INF
	for n in get_tree().get_nodes_in_group("zombies"):
		if n == null or n.is_queued_for_deletion():
			continue
		var is_dying: bool = false
		if "dying" in n:
			is_dying = bool(n.get("dying"))
		if is_dying:
			continue
		var is_threat := n.is_in_group("elites") or n.is_in_group("boss")
		if not is_threat and n is Zombie and n.ztype == Zombie.Type.FAT:
			is_threat = true
		if is_threat:
			var d: float = global_position.distance_to(n.global_position)
			if d < danger_dist:
				danger_dist = d
				danger_enemy = n

	# ========== 优先级 0：生存撤退（血量<30% 且精英/Boss 在 150px 内）==========
	var self_max_hp: float = float(get_max_hp())
	if PlayerBot.retreat_due(target_valid, hp, self_max_hp, danger_enemy != null, danger_dist):
		bot_state = "retreat"
		var retreat := PlayerBot.retreat_move(global_position.x, danger_enemy.global_position.x)
		move_dir = float(retreat["move_dir"])
		facing = int(retreat["facing"])  # 撤退时面朝来敌方向，边退边打
		velocity.x = move_dir * speed * 1.2
		if not is_on_floor():
			velocity.y += GRAVITY * delta
		move_and_slide()
		visual.scale.x = facing
		_set_anim("run")
		_update_anim(delta)
		_update_expression(delta)
		return

	# ========== 优先级 1：救援 P1 ==========
	var p1_need_rescue := false
	if target_valid:
		var target_max_hp: float = float(bot_target.get_max_hp()) if bot_target.has_method("get_max_hp") else float(MAX_HP)
		# 血量危险判定保留原短路：仅未倒下/未起身且血量<30% 时才数附近敌人
		var low_hp_enemy := false
		if not bot_target.dead and not bot_target.standing_up and bot_target.hp < target_max_hp * 0.3:
			low_hp_enemy = _bot_count_hostiles_near(bot_target.global_position, 100.0) > 0
		p1_need_rescue = PlayerBot.rescue_needed(bot_target.dead, bot_target.standing_up,
			low_hp_enemy, _bot_count_hostiles_near(bot_target.global_position, 80.0) >= 2)

	if p1_need_rescue:
		if hp > self_max_hp * 0.2:
			# 自身血量>20%：冲入敌群近战挡枪式救援
			bot_state = "rescue"
			# V2.2：冲到 P1 身边（<30px）后将其起身硬直减半一次
			if target_valid and bot_target.standing_up and not bot_target._stand_up_hastened \
					and bot_target.global_position.distance_to(global_position) < 30.0:
				bot_target._stand_up_timer *= 0.5
				bot_target._stand_up_hastened = true
				_show_bubble("振作点！")
			var rescue := PlayerBot.rescue_move(bot_target.global_position.x - global_position.x)
			move_dir = float(rescue["move_dir"])
			if int(rescue["facing"]) != 0:
				facing = int(rescue["facing"])
			# 身边有丧尸就连续近战
			var zr: Node2D = _bot_find_best_target()
			if zr != null and global_position.distance_to(zr.global_position) < 70.0:
				var dz: float = zr.global_position.x - global_position.x
				facing = int(signf(dz)) if dz != 0 else facing
				do_melee = true
		else:
			# 自身血量<=20%：不冲入，改为远程射击支援
			bot_state = "attack"
			var zr2: Node2D = _bot_find_best_target()
			if zr2 != null:
				var dz2: float = zr2.global_position.x - global_position.x
				facing = int(signf(dz2)) if dz2 != 0 else facing
				var d2: float = global_position.distance_to(zr2.global_position)
				if PlayerBot.ranged_support_shoot(d2, has_gun_equipped(), bot_attack_cooldown):
					do_shoot = true
					bot_attack_cooldown = 0.3

	# ========== 优先级 2：侧移避险（血量<50% 且精英/Boss 在 100px 内，不直线后退）==========
	if bot_state != "rescue" and bot_state != "retreat":
		if PlayerBot.strafe_due(danger_enemy != null, danger_dist, hp, self_max_hp):
			bot_state = "strafe"
			var strafe := PlayerBot.strafe_move(global_position.x, danger_enemy.global_position.x)
			move_dir = float(strafe["move_dir"])  # 侧移速度稍慢于逃跑
			facing = int(strafe["facing"])  # 面朝敌人方向保持攻击朝向

	# ========== 优先级 3：配合 P1 集火 ==========
	if bot_state != "rescue" and bot_state != "retreat" and bot_state != "strafe":
		var focus_target := _bot_find_focus_target()
		if focus_target != null:
			bot_state = "attack"
			var to_focus: Vector2 = focus_target.global_position - global_position
			var fd: float = to_focus.length()
			var fdx: float = to_focus.x
			facing = int(signf(fdx)) if fdx != 0 else facing
			# 同步集火：靠拢到敌人 200px 内射击
			var focus := PlayerBot.focus_action(fd, fdx, has_gun_equipped(), bot_attack_cooldown)
			move_dir = float(focus["move_dir"])
			if focus["action"] == "melee":
				do_melee = true
			elif focus["action"] == "shoot":
				do_shoot = true
			if bool(focus["set_cooldown"]):
				bot_attack_cooldown = 0.3

	# ========== 优先级 4：自动攻击最优目标（兜底）==========
	if bot_state == "follow" or (bot_state == "attack" and not target_valid):
		var z: Node2D = _bot_find_best_target()
		if z != null:
			var to_z: Vector2 = z.global_position - global_position
			var dist: float = to_z.length()
			var face_vec := Vector2(facing, 0.0)
			var dot: float = 0.0
			if to_z.length_squared() > 0.01:
				dot = face_vec.normalized().dot(to_z.normalized())
			var atk := PlayerBot.auto_attack(dist, dot, has_gun_equipped(), bot_attack_cooldown)
			if bool(atk["engage"]):
				bot_state = "attack"
				facing = int(signf(to_z.x)) if to_z.x != 0 else facing
				match atk["action"]:
					"melee":
						do_melee = true
					"kick":  # V2.1 中距离：用踢击代替射击
						do_kick = true
					"shoot":
						do_shoot = true
				if bool(atk["move_dir_set"]):
					move_dir = float(atk["move_dir"])
				if bool(atk["set_cooldown"]):
					bot_attack_cooldown = 0.3

	# ========== 优先级 5：跟随 P1（含聪明走位 + 1P 指令影响）==========
	if bot_state == "follow" and target_valid:
		var follow := PlayerBot.follow_move(
			bot_target.global_position.x - global_position.x,
			_bot_p1_stationary_time, _bot_time,
			bot_target.global_position.x, global_position.x)
		move_dir = float(follow["move_dir"])
		if int(follow["facing"]) != 0:
			facing = int(follow["facing"])

	# ---- 执行攻击动作 ----
	if do_melee:
		_try_melee()
	if do_kick:
		_try_kick()
	if do_shoot:
		_try_shoot()
	# ---- V2.1 bot 跳踢：空中且敌人在下方时触发 ----
	if not is_on_floor() and bot_state == "attack":
		var tgt := _bot_find_best_target()
		if PlayerBot.jump_kick_due(is_on_floor(), bot_state, tgt != null,
				tgt.global_position.y if tgt != null else 0.0, global_position.y):
			_try_jump_kick()

	# ---- 应用移动与动画（retreat 已提前 return）----
	if bot_state != "retreat":
		velocity.x = move_dir * speed
		if not is_on_floor():
			velocity.y += GRAVITY * delta
		move_and_slide()
		visual.scale.x = facing
		_set_anim(PlayerAnimRules.locomotion_anim(is_on_floor(), velocity.x))
		_update_anim(delta)
		_update_expression(delta)



# ---------------- V3.3 道具 ----------------
# 捡到道具：按 ItemDefs 表生效。血满时能存的食物先放进道具栏（最多 2 个），快没血时自动吃。
func pick_item(id: String) -> bool:
	var d := ItemDefs.get_item(id)
	if d.is_empty():
		return false
	PresentationPort.play_sound("powerup" if (d.get("effect", {}) as Dictionary).has("special") or id in ["star", "magnet"] else "pickup", -3.0)
	var e: Dictionary = d.get("effect", {})
	var fx := PresentationPort.fx(self)
	var actual_max := get_max_hp()
	if bool(d.get("bag", false)) and hp >= actual_max and bag.size() < BAG_SIZE and (not e.has("energy") or energy >= MAX_ENERGY):
		bag.append(id)
		items_changed.emit()
		if fx:
			fx.text(global_position + Vector2(0, -80), "存进道具栏", Color(0.8, 0.9, 1.0))
		return true
	_apply_effect(e)
	if fx:
		fx.text(global_position + Vector2(0, -80), String(d.get("name", id)), d.get("color", Color.WHITE))
	return true


func _apply_effect(e: Dictionary) -> void:
	if e.has("heal"):
		heal(int(e["heal"]))
	if e.has("energy"):
		add_energy(float(e["energy"]))
	if e.has("buff"):
		var b: Array = e["buff"]
		add_buff(String(b[0]), float(b[1]))
	if bool(e.get("cure", false)):
		cure_half_zombie()
	if bool(e.get("ammo", false)):
		var target := current_weapon
		if target == "pistol" or target == "grenade":
			target = "machine_gun"
			switch_weapon("machine_gun")
		weapon_ammo[target] = mini(int(weapon_ammo.get(target, 0)) + maxi(get_weapon_max_ammo(target) / 2, 10), get_weapon_max_ammo(target))
		gun_drawn = true
		_refresh_ammo_hud()
	if e.has("invincible"):
		star_time = float(e["invincible"])
	if e.has("magnet"):
		magnet_time = float(e["magnet"])
	if e.has("special"):
		var sp: Array = e["special"]
		special_ammo = String(sp[0])
		special_ammo_time = float(sp[1])
		gun_drawn = true
	# V4.0 五行元素与新增特殊道具效果
	if e.has("element"):
		var el_arr: Array = e["element"]
		var el_id := String(el_arr[0])
		if el_id == "random":
			el_id = ElementDefs.random_element()
		active_element = el_id
		element_time = float(el_arr[1])
		var fx_el := PresentationPort.fx(self)
		var ed := ElementDefs.get_element(el_id)
		if fx_el and not ed.is_empty():
			fx_el.shockwave(global_position + Vector2(0, 8), 85.0, ed["color"])
			fx_el.text(global_position + Vector2(0, -96), String(ed["title"]) + "!", ed["color"])
	if e.has("super_armor"):
		super_armor_time = maxf(super_armor_time, float(e["super_armor"]))
	if e.has("shadow_cloak"):
		shadow_cloak_time = maxf(shadow_cloak_time, float(e["shadow_cloak"]))
	if e.has("time_slow"):
		_trigger_time_watch(float(e["time_slow"]))
	if e.has("turret"):
		_trigger_turret_support(int(e["turret"]))
	if e.has("coins"):
		var eco := PresentationPort.economy(self)
		if eco and eco.has_method("add_coins"):
			eco.add_coins(int(e["coins"]))
	items_changed.emit()


func _tick_items(delta: float) -> void:
	_update_melee_spr(delta)
	_update_ground_shadow_and_aura(delta)
	if gun_locked and gun_drawn:
		gun_drawn = false
		weapon_changed.emit("fist")
	var changed := false
	if special_ammo_time > 0.0:
		special_ammo_time -= delta
		if special_ammo_time <= 0.0:
			special_ammo = ""
			changed = true
	if star_time > 0.0:
		star_time -= delta
		# 无敌星：彩色闪
		if visual:
			visual.modulate = Color.from_hsv(fmod(star_time * 3.0, 1.0), 0.5, 1.3) if star_time > 0.0 else Color.WHITE
		if star_time <= 0.0:
			changed = true
	if magnet_time > 0.0:
		magnet_time -= delta
		# 磁铁：把附近的掉落物吸过来
		for n in get_tree().get_nodes_in_group("pickups"):
			var it := n as Node2D
			if it and it.global_position.distance_to(global_position) < 360.0:
				it.global_position = it.global_position.move_toward(global_position + Vector2(0, -6), 420.0 * delta)
		if magnet_time <= 0.0:
			changed = true
	# 道具栏：按「道具」键自己吃；血太低（35% 以下）自动吃一个保命
	if not dead and not bag.is_empty() and (_is_use_item_pressed() or hp < int(float(get_max_hp()) * BAG_AUTO_USE_HP)):
		var id: String = bag.pop_front()
		var d := ItemDefs.get_item(id)
		_apply_effect(d.get("effect", {}))
		var fx := PresentationPort.fx(self)
		if fx:
			fx.text(global_position + Vector2(0, -80), "吃了" + String(d.get("name", "")) + "!", Color(0.6, 1.0, 0.6))
		changed = true
	if element_time > 0.0:
		element_time -= delta
		if element_time <= 0.0:
			active_element = ""
			changed = true
	if super_armor_time > 0.0:
		super_armor_time = maxf(super_armor_time - delta, 0.0)
	if shadow_cloak_time > 0.0:
		shadow_cloak_time = maxf(shadow_cloak_time - delta, 0.0)
		_cloak_fx_t -= delta
		if _cloak_fx_t <= 0.0 and absf(velocity.x) > 40.0:
			_cloak_fx_t = 0.09
			var fx_c := PresentationPort.fx(self)
			if fx_c and fx_c.has_method("afterimage"):
				fx_c.afterimage(self, Color(0.72, 0.45, 1.0, 0.55))
	if changed:
		items_changed.emit()


# ---- V3.3 手里拿着的近战武器（铁管/轮胎/桶盖/电锯）画在手上 ----
var _melee_spr: Sprite2D = null
var _melee_spr_id := ""


func _update_melee_spr(_delta: float) -> void:
	if equipped_melee_weapon == "" or dead or carry_item != "":
		if _melee_spr != null:
			_melee_spr.visible = false
		return
	if _melee_spr == null:
		_melee_spr = Sprite2D.new()
		_melee_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_melee_spr.scale = Vector2(1.3, 1.3)
		_melee_spr.z_index = 4
		add_child(_melee_spr)
	if _melee_spr_id != equipped_melee_weapon:
		_melee_spr_id = equipped_melee_weapon
		var path := VisualFrameRules.item_texture_path(equipped_melee_weapon)
		_melee_spr.texture = VisualAssets.texture(path) if VisualAssets.has(path) else null
	_melee_spr.visible = true
	_melee_spr.flip_h = facing < 0
	var base := Vector2(11.0 * facing, -2.0)
	if equipped_melee_weapon == "chainsaw" and _saw_timer > 0.0:
		# 锯的时候抖 + 往前顶 + 冒火星
		base += Vector2(2.0 * facing + randf_range(-0.8, 0.8), randf_range(-0.8, 0.8))
		if randf() < 0.35:
			var fx := PresentationPort.fx(self)
			if fx and fx.has_method("spark"):
				fx.spark(to_global(base + Vector2(9.0 * facing, 0)), false, Color(1.0, 0.8, 0.3))
	_melee_spr.position = base


# ---- V3.4 角色等级被动 ----
func has_passive(pid: String) -> bool:
	if is_bot:
		return false
	return ProfilePort.has_passive(character_id, pid)


# ---- V4.0 五行元素 & 新增特殊道具状态 ----
var active_element: String = ""
var element_time: float = 0.0
var super_armor_time: float = 0.0
var shadow_cloak_time: float = 0.0
var _cloak_fx_t: float = 0.0


func _trigger_time_watch(dur: float) -> void:
	PresentationPort.play_sound("powerup", 0.0, 0.05)
	var fx := PresentationPort.fx(self)
	if fx:
		fx.flash_screen(Color(0.45, 0.85, 1.0, 0.30), 0.25)
		fx.text(global_position + Vector2(0, -96), "子弹时间!", Color(0.55, 0.9, 1.0))
	for n in get_tree().get_nodes_in_group("zombies"):
		if is_instance_valid(n) and "_slow_t" in n:
			n._slow_t = maxf(float(n._slow_t), dur)


func _trigger_turret_support(bursts: int) -> void:
	var fx := PresentationPort.fx(self)
	if fx:
		fx.text(global_position + Vector2(0, -96), "机枪炮台部署!", Color(0.85, 0.95, 1.0))
	for _b in bursts:
		if not is_instance_valid(self) or not is_inside_tree() or dead:
			return
		var tree := get_tree()
		if tree == null:
			return
		var target: Node2D = null
		var best_d := 420.0
		for n in tree.get_nodes_in_group("zombies"):
			var z := n as Node2D
			if z == null or z.is_queued_for_deletion():
				continue
			if "dying" in z and bool(z.get("dying")):
				continue
			var d := z.global_position.distance_to(global_position)
			if d < best_d:
				best_d = d
				target = z
		if target and target.has_method("take_damage"):
			PresentationPort.play_sound("machine_gun", -4.0, 0.1)
			if fx and fx.has_method("beam"):
				fx.beam(global_position + Vector2(0, -30), target.global_position + Vector2(0, -24))
			target.take_damage(8)
		await tree.create_timer(0.65).timeout
		if not is_instance_valid(self) or not is_inside_tree() or dead:
			return


# ---- V4.0 接地像素阴影 + 旋转元素像素光环（去漂浮感，一眼看清元素/霸体状态）----
# ---- V4.1 真正 2.5D DNF 纵深走位（Y 轴街道纵深 + Z 轴独立浮空 + 3 大主动功夫技能栏）----
const DEPTH_MIN := -46.0
const DEPTH_MAX := 34.0
const DEPTH_SPEED := 148.0
const DEPTH_HIT_TOLERANCE := 44.0
const SKILL_NAMES := ["上挑", "疾风冲", "崩山震"]
const SKILL_MAX_CD := [3.5, 5.0, 7.0]

var depth_y: float = 0.0
var touch_depth_axis: float = 0.0
var skill_cd: Array[float] = [0.0, 0.0, 0.0]
var _skill_prev_keys: Array[bool] = [false, false, false]

var _ground_fx: Node2D = null
var _aura_t: float = 0.0


func _update_ground_shadow_and_aura(delta: float) -> void:
	_aura_t += delta
	if _ground_fx == null:
		_ground_fx = Node2D.new()
		_ground_fx.name = "GroundShadowAndAura"
		_ground_fx.z_index = -1
		_ground_fx.draw.connect(_draw_ground_shadow_and_aura)
		add_child(_ground_fx)
	_ground_fx.queue_redraw()


func _draw_ground_shadow_and_aura() -> void:
	if _ground_fx == null or dead:
		return
	# 接触阴影：落地最清晰，起跳时随离地高度柔和缩小
	var air_h := clampf(490.0 - global_position.y, 0.0, 140.0)
	var s := clampf(1.0 - air_h / 220.0, 0.35, 1.0)
	_ground_fx.draw_set_transform(Vector2(0, 26.0 + depth_y + air_h * 0.15), 0.0, Vector2(1.0, 0.34))
	_ground_fx.draw_circle(Vector2.ZERO, 15.0 * s, Color(0.0, 0.0, 0.0, 0.42 * s))
	# 激活七大元素或霸体时绘制旋转像素光环
	if active_element != "":
		var ed := ElementDefs.get_element(active_element)
		if not ed.is_empty():
			var c: Color = ed["color"]
			var pulse := 1.0 + 0.12 * sin(_aura_t * 7.0)
			_ground_fx.draw_arc(Vector2.ZERO, 20.0 * pulse, _aura_t * 3.5, _aura_t * 3.5 + PI * 1.45, 20, Color(c.r, c.g, c.b, 0.82), 3.0)
			_ground_fx.draw_arc(Vector2.ZERO, 16.0 * pulse, -_aura_t * 4.5, -_aura_t * 4.5 + PI * 1.1, 16, Color(1, 1, 1, 0.55), 1.8)
	elif super_armor_time > 0.0:
		var pulse2 := 1.0 + 0.14 * sin(_aura_t * 9.0)
		_ground_fx.draw_arc(Vector2.ZERO, 21.0 * pulse2, 0.0, TAU, 24, Color(1.0, 0.82, 0.22, 0.78), 2.8)
	_ground_fx.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _get_depth_axis() -> float:
	if is_bot or dead or standing_up or in_vehicle:
		return 0.0
	var v := touch_depth_axis + PlayerInput.depth_key_axis(player_index)
	return clampf(v, -1.0, 1.0)


func _tick_25d_and_skills(delta: float) -> void:
	for i in 3:
		if skill_cd[i] > 0.0:
			skill_cd[i] = maxf(skill_cd[i] - delta, 0.0)
	if dead or standing_up or in_vehicle:
		return
	var dy := _get_depth_axis()
	if absf(dy) > 0.05:
		depth_y = clampf(depth_y + dy * DEPTH_SPEED * delta, DEPTH_MIN, DEPTH_MAX)
	# 键盘 Q / E / R 快捷释放 DNF 3 大主动技能（非 bot）
	if not is_bot and player_index == 1:
		for i in 3:
			var now := PlayerInput.is_skill_key_pressed(i)
			if now and not _skill_prev_keys[i]:
				cast_skill(i)
			_skill_prev_keys[i] = now


func _current_weather_and_element() -> Array:
	var wname := "clear"
	var el := active_element
	var sc: Node = get_tree().current_scene if is_inside_tree() else null
	if sc == null and is_inside_tree():
		sc = get_parent()
	var w_node: Node = null
	if sc != null:
		if "weather" in sc and sc.get("weather") != null:
			w_node = sc.get("weather")
		elif "_weather" in sc and sc.get("_weather") != null:
			w_node = sc.get("_weather")
		else:
			w_node = sc.get_node_or_null("Weather")
	if w_node != null and w_node.has_method("ambient_element"):
		if "preset_name" in w_node:
			wname = String(w_node.get("preset_name"))
		elif "current_name" in w_node:
			wname = String(w_node.get("current_name"))
		if el == "":
			el = String(w_node.ambient_element())
	return [wname, el]


# V4.1 DNF 主动功夫技能（0=上挑浮空 1=疾风冲拳聚怪 2=崩山震地元素爆发）
func cast_skill(slot: int) -> bool:
	if slot < 0 or slot >= 3 or dead or standing_up or in_vehicle:
		return false
	if skill_cd[slot] > 0.0:
		return false
	skill_cd[slot] = SKILL_MAX_CD[slot]
	var skill_ids := ["dnf_uppercut", "dnf_gale_dash", "dnf_quake"]
	var bus := PresentationPort.bus(self)
	if bus:
		bus.skill_cast.emit(player_index, character_id, skill_ids[slot], global_position, int(facing))
	var fx := PresentationPort.fx(self)
	var we := _current_weather_and_element()
	var wname: String = String(we[0])
	var el: String = String(we[1])
	var atk_scale := char_atk_mult * get_buff_multiplier("attack")
	var col: Color = ElementDefs.get_element(el).get("color", Color(1.0, 0.85, 0.25)) if el != "" else Color(1.0, 0.85, 0.25)
	var hit_origin := global_position + Vector2(facing * 42.0, depth_y)
	var zombies := get_tree().get_nodes_in_group("zombies") if is_inside_tree() else []

	match slot:
		0:
			# 技能 1「上挑」：升龙浮空追击
			PresentationPort.play_sound("kick", -1.0, 0.08)
			PresentationPort.play_sound("slash_light", -3.0, 0.1)
			if fx:
				if fx.has_method("play_sheet"):
					fx.play_sheet("uppercut", hit_origin + Vector2(0, 6), facing, Color.WHITE.lerp(col, 0.3), 1.0, 56)
				if fx.has_method("text"):
					fx.text(global_position + Vector2(0, -56 + depth_y), "上挑!", Color(0.45, 0.92, 1.0))
			for n in zombies:
				var z := n as Node2D
				if z == null or z.is_queued_for_deletion():
					continue
				if "dying" in z and bool(z.get("dying")):
					continue
				var dx := (z.global_position.x - global_position.x) * float(facing)
				var zdy := float(z.get("depth_y")) if "depth_y" in z else 0.0
				var tol_bonus := 12.0 if (z.is_in_group("elites") or z.is_in_group("boss")) else 0.0
				if dx >= -16.0 and dx <= 86.0 and absf(zdy - depth_y) <= DEPTH_HIT_TOLERANCE + tol_bonus:
					var dmg := ElementDefs.calc_damage(maxi(1, int(round(6.0 * atk_scale))), el, wname)
					if z.has_method("take_damage"):
						z.take_damage(dmg, true)
					if z is CharacterBody2D and not ("super_armor" in z and z.super_armor):
						(z as CharacterBody2D).velocity.y = -340.0
						(z as CharacterBody2D).velocity.x = float(facing) * 90.0
					if el != "":
						ElementDefs.apply_hit(el, z, self, wname)
		1:
			# 技能 2「疾风冲」：高速突进 + 沿途聚怪
			PresentationPort.play_sound("awakening_slash", -2.0, 0.08)
			velocity.x = float(facing) * 520.0
			dash_active = true
			dash_timer = 0.24
			if fx:
				if fx.has_method("afterimage"):
					fx.afterimage(self, Color(0.35, 0.9, 1.0, 0.72))
				if fx.has_method("slash"):
					fx.slash(hit_origin + Vector2(facing * 24.0, -14.0), facing, col, true)
				if fx.has_method("text"):
					fx.text(global_position + Vector2(0, -56 + depth_y), "疾风冲!", Color(1.0, 0.82, 0.25))
			var gather_x := global_position.x + float(facing) * 92.0
			for n in zombies:
				var z := n as Node2D
				if z == null or z.is_queued_for_deletion():
					continue
				if "dying" in z and bool(z.get("dying")):
					continue
				var dx := (z.global_position.x - global_position.x) * float(facing)
				var zdy := float(z.get("depth_y")) if "depth_y" in z else 0.0
				var tol_bonus := 12.0 if (z.is_in_group("elites") or z.is_in_group("boss")) else 0.0
				if dx >= -10.0 and dx <= 150.0 and absf(zdy - depth_y) <= DEPTH_HIT_TOLERANCE + 14.0 + tol_bonus:
					var dmg := ElementDefs.calc_damage(maxi(1, int(round(7.0 * atk_scale))), el, wname)
					if z.has_method("take_damage"):
						z.take_damage(dmg, true)
					if not ("super_armor" in z and z.super_armor):
						z.global_position.x = lerpf(z.global_position.x, gather_x, 0.65)
						if "depth_y" in z:
							z.depth_y = lerpf(zdy, depth_y, 0.65)
					if el != "":
						ElementDefs.apply_hit(el, z, self, wname)
		2:
			# 技能 3「崩山震」：霸体震地 + 当前天气元素大爆发
			super_armor_time = maxf(super_armor_time, 0.65)
			PresentationPort.play_sound("shockwave", 0.0, 0.06)
			if fx:
				if fx.has_method("shockwave"):
					fx.shockwave(global_position + Vector2(0, 14 + depth_y), 115.0, col)
				if fx.has_method("shake"):
					fx.shake(7.5, 0.24)
				if fx.has_method("text"):
					fx.text(global_position + Vector2(0, -56 + depth_y), "崩山震!", Color(1.0, 0.45, 0.18))
			for n in zombies:
				var z := n as Node2D
				if z == null or z.is_queued_for_deletion():
					continue
				if "dying" in z and bool(z.get("dying")):
					continue
				var zdy := float(z.get("depth_y")) if "depth_y" in z else 0.0
				var tol_bonus := 12.0 if (z.is_in_group("elites") or z.is_in_group("boss")) else 0.0
				if absf(z.global_position.x - global_position.x) <= 125.0 and absf(zdy - depth_y) <= DEPTH_HIT_TOLERANCE + 22.0 + tol_bonus:
					var dmg := ElementDefs.calc_damage(maxi(1, int(round(10.0 * atk_scale))), el, wname)
					if z.has_method("take_damage"):
						z.take_damage(dmg, true)
					if z is CharacterBody2D and not ("super_armor" in z and z.super_armor):
						(z as CharacterBody2D).velocity.y = -280.0
					if el != "":
						ElementDefs.apply_hit(el, z, self, wname)
	return true
