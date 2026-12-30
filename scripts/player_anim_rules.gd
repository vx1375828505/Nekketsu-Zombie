class_name PlayerAnimRules
extends RefCounted
## 动画姿态纯判定：从 player.gd 姿态/程序化动画段抽出。
##
## 全 static 纯函数：只根据传入状态选动作名/姿态帧/肢体目标角，
## 实际播放、贴图切换、节点旋转仍在 player.gd。POSE_* 数值与
## player.gd 同名常量一致（player 保留常量供其它引用）。

const POSE_IDLE := 0
const POSE_WALK := [0, 2]
const POSE_CROUCH := 6
const POSE_PUNCH := [9, 14]
const POSE_KICK := 105
const POSE_JUMP := 24
const POSE_HURT := 104
const POSE_DOWN := 27
const POSE_CARRY := [16, 17]
const POSE_SPECIAL := 800


## 移动状态动画名：空中 jump、水平移动 run、否则 idle。
static func locomotion_anim(on_floor: bool, velocity_x: float) -> String:
	if not on_floor:
		return "jump"
	if velocity_x != 0.0:
		return "run"
	return "idle"


## 旧帧号 → 新帧表动作名（原 _pose_to_anim，判定顺序原样）。
static func pose_to_anim(idx: int, anim_state: String, on_floor: bool) -> String:
	if idx >= 900:
		match int((idx - 900) / 10):
			1: return "walk_shoot"
			2: return "jump_shoot"
			3: return "crouch_shoot"
		return "walk_shoot" if anim_state == "run" else "shoot"
	if idx == POSE_SPECIAL:
		return "special"
	if idx == POSE_DOWN:
		return "knockdown"
	if idx == POSE_HURT:
		return "hurt"
	if idx == POSE_KICK:
		return "jump_kick" if not on_floor else "kick"
	if idx == POSE_PUNCH[1]:
		return "uppercut"
	if idx == POSE_PUNCH[0]:
		return "punch"
	if idx == POSE_JUMP:
		return "jump"
	if idx == POSE_CROUCH:
		return "crouch"
	if idx in POSE_CARRY:
		return "carry"
	if idx == POSE_WALK[1] or (anim_state == "run" and idx in POSE_WALK):
		return "walk"
	return "idle"


## 当前应显示的姿态帧（原 _update_pose_frame 的 idx 选择段，含举物与
## 持枪帧覆盖，顺序原样）。state 键：dead/anim_state/pose_timer/pose_frame/
## hurt_time/on_floor/crouch_held/is_bot/anim_time/carry_item/aiming/current_weapon。
static func select_pose(state: Dictionary) -> int:
	var anim_state := String(state["anim_state"])
	var anim_time := float(state["anim_time"])
	var idx := POSE_IDLE
	if bool(state["dead"]) or anim_state == "death":
		idx = POSE_DOWN
	elif float(state["pose_timer"]) > 0.0:
		idx = int(state["pose_frame"])
	elif float(state["hurt_time"]) > 0.0:
		idx = POSE_HURT
	elif not bool(state["on_floor"]):
		idx = POSE_JUMP
	elif bool(state["crouch_held"]) and not bool(state["is_bot"]):
		idx = POSE_CROUCH
	elif anim_state == "run":
		idx = POSE_WALK[int(anim_time * 8.0) % POSE_WALK.size()]
	# V3.2 举着东西：双手举过头顶的帧
	if String(state["carry_item"]) != "" and float(state["pose_timer"]) <= 0.0 \
			and float(state["hurt_time"]) <= 0.0 and not bool(state["dead"]) \
			and bool(state["on_floor"]):
		idx = POSE_CARRY[int(anim_time * 6.0) % POSE_CARRY.size()] \
			if anim_state == "run" else POSE_CARRY[0]
	# V3.1 持枪姿势：站 / 走 / 跳 / 蹲 换成手里拿枪的帧（出拳出脚、受伤、倒地时不换）
	if bool(state["aiming"]) and float(state["pose_timer"]) <= 0.0 \
			and float(state["hurt_time"]) <= 0.0 and not bool(state["dead"]) \
			and anim_state != "death":
		var base := 0
		if idx == POSE_JUMP:
			base = 2
		elif idx == POSE_CROUCH:
			base = 3
		elif idx == POSE_WALK[1]:
			base = 1
		var gi := 0
		match String(state["current_weapon"]):
			"machine_gun": gi = 1
			"shotgun": gi = 2
			"flamer": gi = 3
			"rocket": gi = 4
			"laser": gi = 5
		idx = 900 + base * 10 + gi
	return idx


## 程序化肢体目标姿态（原 _update_anim 的 match 段）：
## 返回 {body_y, body_rot, arm_l, arm_r, leg_l, leg_r}，插值仍在 player。
static func body_pose(anim_state: String, anim_time: float) -> Dictionary:
	var out := {"body_y": 0.0, "body_rot": 0.0, "arm_l": 0.0, "arm_r": 0.0,
		"leg_l": 0.0, "leg_r": 0.0}
	match anim_state:
		"idle":
			out["body_y"] = sin(anim_time * 3.0) * 2.0
		"run":
			var ph := anim_time * TAU / 0.25
			out["leg_l"] = sin(ph) * 0.6
			out["leg_r"] = sin(ph + PI) * 0.6
			out["arm_l"] = sin(ph + PI) * 0.5
			out["arm_r"] = sin(ph) * 0.5
			out["body_rot"] = deg_to_rad(4.0)
			out["body_y"] = -absf(sin(ph)) * 1.0
		"jump":
			out["leg_l"] = deg_to_rad(-30.0)
			out["leg_r"] = deg_to_rad(-20.0)
			out["arm_l"] = deg_to_rad(-40.0)
			out["arm_r"] = deg_to_rad(-50.0)
			out["body_rot"] = deg_to_rad(6.0)
	return out
