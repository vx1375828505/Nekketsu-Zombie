class_name PlayerInput
extends RefCounted
## 玩家输入适配层：P1/P2 动作名映射与键盘直读的唯一入口。
##
## 原来 player.gd 里散写 player_index == 2 ? "p2_xxx" : "xxx" 的分支，
## 动作名硬编码在战斗/移动逻辑里。现在统一经本模块解析：
## player_index == 2 走 p2_ 前缀动作，其余（P1）走无前缀动作，
## 与抽取前的判定完全一致。just_pressed / pressed 语义、holster /
## use_item / grenade 的 InputMap.has_action 守卫均原样保留。
## 触控轴（touch_depth_axis 等）与 bot 决策仍归 player.gd，
## 本模块只负责把物理输入翻译成与玩家序号无关的查询结果。


## 动作名映射：P2 加 p2_ 前缀，P1 用原名。
static func action_name(player_index: int, base_action: String) -> String:
	return "p2_" + base_action if player_index == 2 else base_action


## 左右移动轴（-1..1）。
static func move_axis(player_index: int) -> float:
	if player_index == 2:
		return Input.get_axis("p2_move_left", "p2_move_right")
	return Input.get_axis("move_left", "move_right")


static func is_jump_pressed(player_index: int) -> bool:
	return Input.is_action_just_pressed(action_name(player_index, "jump"))


static func is_crouch_held(player_index: int) -> bool:
	return Input.is_action_pressed(action_name(player_index, "crouch"))


## crouch 刚按下（载具进入判定用）。
static func is_crouch_just_pressed(player_index: int) -> bool:
	return Input.is_action_just_pressed(action_name(player_index, "crouch"))


static func is_shoot_pressed(player_index: int) -> bool:
	return Input.is_action_just_pressed(action_name(player_index, "shoot"))


static func is_shoot_held(player_index: int) -> bool:
	return Input.is_action_pressed(action_name(player_index, "shoot"))


## 以下三个动作可能未在 InputMap 注册，保留 has_action 守卫。
static func is_holster_pressed(player_index: int) -> bool:
	var a := action_name(player_index, "holster")
	return InputMap.has_action(a) and Input.is_action_just_pressed(a)


static func is_use_item_pressed(player_index: int) -> bool:
	var a := action_name(player_index, "use_item")
	return InputMap.has_action(a) and Input.is_action_just_pressed(a)


static func is_grenade_pressed(player_index: int) -> bool:
	var a := action_name(player_index, "grenade")
	return InputMap.has_action(a) and Input.is_action_just_pressed(a)


static func is_melee_pressed(player_index: int) -> bool:
	return Input.is_action_just_pressed(action_name(player_index, "melee"))


static func is_melee_held(player_index: int) -> bool:
	return Input.is_action_pressed(action_name(player_index, "melee"))


static func is_special_pressed(player_index: int) -> bool:
	return Input.is_action_just_pressed(action_name(player_index, "special"))


## 纵深键盘轴增量：仅 P1 读 W/S/方向键，P2 返回 0（触控轴由调用方叠加）。
static func depth_key_axis(player_index: int) -> float:
	var v := 0.0
	if player_index == 1:
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
			v -= 1.0
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
			v += 1.0
	return v


## DNF 主动技能快捷键（Q/E/R）当前是否按住；边沿检测状态归调用方。
static func is_skill_key_pressed(skill_index: int) -> bool:
	var keys := [KEY_Q, KEY_E, KEY_R]
	return Input.is_key_pressed(keys[skill_index])
