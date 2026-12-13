class_name CombatConfig
extends RefCounted
## 战斗数值中心配置（本项目自己定的数值）
##
## 注意：现在没有脚本读这个文件。正式流程（main.tscn → game.gd / player.gd / zombie.gd）的数值写在各自脚本里；
## 早期 6 波原型（main.gd / enemy.gd / enemy_spawner.gd / hitbox.gd / enemy.tscn）已在 2026-12-13 删除。
## 保留它是为了以后把数值集中到一处。
##
## 设计规则（2026-12-13 后端重写，不引用任何其它游戏的数据）：
## 1. 节奏：以 60fps 为准。轻攻击一整套约 0.33 秒（一秒能出三下），
##    每重一档，起手和收招各乘 1.25；判定时间固定 4~5 帧，保证手机上好按中。
## 2. 伤害：轻拳 = 5 作为 1 个单位。踢 ≈ 2.2 单位，武器 ≈ 2.8 单位，空中踢 ≈ 2.6 单位。
## 3. 击退：轻 110 → 中 230 → 重 380，每档约 ×2 再收一点，避免把丧尸打出屏幕。
## 4. 顿帧：轻拳 0（连打流畅），其余 ≈ 伤害 ÷ 170 秒，越重越顿。
## 5. 丧尸：按「几下打死」倒推血量。普通丧尸 ≈ 一套三连拳加两脚；快速丧尸要一个完整连段；
##    重装丧尸要连段加武器。丧尸打玩家按「几下打死你」倒推：普通 25 下、快速 9 下、重装 4 下。
## 6. 速度：丧尸都比玩家慢。普通 ≈ 玩家走路的 15%，快速 ≈ 33%，重装最慢。

# ============================================================
# 玩家基础属性
# ============================================================
const PLAYER := {
	"max_hp": 250.0,		# 普通丧尸 25 下、重装丧尸 4 下打死
	"max_sp": 100.0,		# 预留给能量系统
	"walk_speed": 220.0,
	"run_speed": 320.0,
	"jump_velocity": -520.0,
	"gravity": 1800.0,
	"max_fall_speed": 900.0,
	"face_offset_x": 24.0,
}

# ============================================================
# 四套攻击（单位：秒）
# 每套分三段：起手(telegraph) → 判定(active) → 收招(recovery)
# 连击：在 recovery 末尾的 cancel_window 内再次按攻击键可衔接下一击
# ============================================================
const ATTACKS := {
	"punch": {
		# 轻档：基准。0.09 + 0.067 + 0.17 ≈ 0.33 秒
		"telegraph": 0.09,
		"active": 0.067,		# 4 帧
		"recovery": 0.17,
		"cancel_window": 0.05,
		"damage": 5.0,			# 1 个单位
		"knockback": 110.0,		# 轻击退
		"hitstop": 0.0,			# 轻拳不顿，连打更顺
		"stagger": 0.15,
		"hitbox_size": Vector2(50, 60),
		"max_combo": 3,			# 三连拳
	},
	"kick": {
		# 中档：起手、收招 ×1.25
		"telegraph": 0.11,
		"active": 0.067,		# 4 帧
		"recovery": 0.21,
		"cancel_window": 0.06,
		"damage": 11.0,			# ≈ 2.2 单位
		"knockback": 230.0,		# 中击退
		"hitstop": 0.065,		# 11 ÷ 170
		"stagger": 0.30,
		"hitbox_size": Vector2(70, 70),
		"max_combo": 2,
	},
	"weapon": {
		# 重档：起手、收招再 ×1.25
		"telegraph": 0.14,
		"active": 0.083,		# 5 帧
		"recovery": 0.26,
		"cancel_window": 0.04,
		"damage": 14.0,			# ≈ 2.8 单位
		"knockback": 380.0,		# 重击退
		"hitstop": 0.082,		# 14 ÷ 170
		"stagger": 0.55,		# 能把普通丧尸打倒
		"hitbox_size": Vector2(90, 80),
		"max_combo": 1,
	},
	"jump": {
		# 空中踢：起手很短（人在空中），落地就是收招
		"telegraph": 0.05,
		"active": 0.083,		# 5 帧
		"recovery": 0.0,
		"cancel_window": 0.0,
		"damage": 13.0,			# ≈ 2.6 单位
		"knockback": 320.0,		# 中重之间
		"hitstop": 0.076,		# 13 ÷ 170
		"stagger": 0.40,
		"hitbox_size": Vector2(60, 60),
		"max_combo": 1,
	},
}

# ============================================================
# 丧尸数值（按「几下打死」倒推）
# 普通：90 血 ≈ 三连拳 15 + 一脚 11 → 约 5~6 次命中
# 快速：260 血 ≈ 一个完整连段（拳拳拳踢踢）三遍
# 重装：1200 血 ≈ 要靠武器和必杀
# ============================================================
const ENEMIES := {
	"zombie_normal": {
		"display_name": "普通丧尸",
		"max_hp": 90.0,
		"walk_speed": 32.0,		# 玩家走路的 15%
		"chase_speed": 48.0,
		"attack_range": 55.0,
		"attack_damage": 10.0,	# 250 ÷ 10 = 25 下
		"attack_telegraph": 0.45,	# 起手长，给玩家看清
		"attack_active": 0.15,
		"attack_recovery": 0.5,
		"stagger_resist": 0.0,	# 一打就晃
		"knockback_resist": 0.0,
		"touch_damage": 0.0,
		"color": Color(0.35, 0.6, 0.35),
		"collision_radius": 22.0,
	},
	"zombie_fast": {
		"display_name": "快速丧尸",
		"max_hp": 260.0,
		"walk_speed": 72.0,		# 玩家走路的 33%
		"chase_speed": 105.0,
		"attack_range": 50.0,
		"attack_damage": 28.0,	# 约 9 下打死玩家
		"attack_telegraph": 0.30,
		"attack_active": 0.12,
		"attack_recovery": 0.35,
		"stagger_resist": 0.15,
		"knockback_resist": 0.10,
		"touch_damage": 0.0,
		"color": Color(0.85, 0.75, 0.2),
		"collision_radius": 18.0,
	},
	"zombie_heavy": {
		"display_name": "重装丧尸",
		"max_hp": 1200.0,
		"walk_speed": 24.0,		# 最慢
		"chase_speed": 30.0,
		"attack_range": 65.0,
		"attack_damage": 65.0,	# 4 下打死玩家，起手最长
		"attack_telegraph": 0.65,
		"attack_active": 0.20,
		"attack_recovery": 0.80,
		"stagger_resist": 0.50,	# 一半攻击打不晃
		"knockback_resist": 0.60,
		"touch_damage": 0.0,
		"color": Color(0.5, 0.3, 0.6),
		"collision_radius": 30.0,
	},
}

# ============================================================
# 波次配置：6 波，先教普通，再加快速，最后上重装
# 同屏最多 6 只（手机屏幕能看清），波次间隔 4 秒
# ============================================================
const WAVES := {
	"wave_interval": 4.0,
	"spawn_interval": 0.6,
	"max_active_enemies": 6,
	"spawn_margin": 80.0,
	"total_stock": 30,			# 下面 6 波加起来
	"waves": [
		[{"type": "zombie_normal", "count": 4}],
		[{"type": "zombie_normal", "count": 5}],
		[{"type": "zombie_normal", "count": 3}, {"type": "zombie_fast", "count": 2}],
		[{"type": "zombie_normal", "count": 2}, {"type": "zombie_fast", "count": 3}, {"type": "zombie_heavy", "count": 1}],
		[{"type": "zombie_fast", "count": 3}, {"type": "zombie_heavy", "count": 2}],
		[{"type": "zombie_normal", "count": 2}, {"type": "zombie_fast", "count": 2}, {"type": "zombie_heavy", "count": 1}],
	],
}

# ============================================================
# 打击手感参数
# ============================================================
const FEEL := {
	"hitstop_global_scale": 1.0,
	"camera_shake_amount": 6.0,
	"camera_shake_duration": 0.15,
	"hit_flash_duration": 0.08,
	"death_fall_duration": 0.6,
	"death_fade_duration": 0.5,
}

# ============================================================
# 场景边界（1280x720，地面在 y≈560）
# ============================================================
const WORLD := {
	"ground_y": 560.0,
	"left_bound": 60.0,
	"right_bound": 1220.0,
	"floor_height": 60.0,
}


# ---- 便捷取值方法 ----
static func get_player() -> Dictionary:
	return PLAYER

static func get_attack(name: String) -> Dictionary:
	return ATTACKS.get(name, {})

static func get_enemy(type: String) -> Dictionary:
	return ENEMIES.get(type, {})

static func get_waves() -> Dictionary:
	return WAVES

static func get_feel() -> Dictionary:
	return FEEL

static func get_world() -> Dictionary:
	return WORLD
