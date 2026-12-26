extends Node
# V1.2 角色数据 Autoload 单例：角色定义 + P1/P2 选人结果存储
# 注册于 project.godot [autoload] 段

const CHARACTERS := {
	"pompadour": {
		"sprite": "res://assets/characters/orig_pompadour/portrait.png",  # V4.7 原创替换主角 1 号（保留旧目录不删）
		"sheet_dir": "res://assets/characters/orig_pompadour/",
		"name": "雷霆急使駆街头",
		"desc": "雷霆组 · 均衡型：速度/攻击/体力三项均衡，推荐新手",
		"color": Color(1, 0.85, 0.3, 1),
		"speed_mult": 1.0,
		"atk_mult": 1.0,
		"hp_mult": 1.0,
		"jump_mult": 1.0,
		"melee_range_mult": 1.0,
		# ---- V2.2 专属必杀（个人武技）----
		"special_skill": "mach_kick",
		"special_damage": 15,
		"awakening_name": "真·热血流星连蹴",
		"awakening_sub": "AWAKENING · METEOR KICK",
		"awakening_color": Color(1.0, 0.82, 0.18, 1.0),
		"awakening_style": "meteor",
	},
	"fighter": {
		"sprite": "res://assets/characters/riki/000.png",  # V2.4 原版 FC 角色贴图（保留原图不覆盖）
		"name": "连雷铁拳砕ヤミ",
		"desc": "雷霆组 · 连击型：拳脚伤害高、连击更强，但体力略低",
		"color": Color(0.9, 0.3, 0.2, 1),
		"speed_mult": 1.0,
		"atk_mult": 1.3,
		"hp_mult": 0.85,
		"jump_mult": 1.0,
		"melee_range_mult": 1.1,
		"special_skill": "mach_punch",
		"special_damage": 18,
		"awakening_name": "真·极武霸皇拳",
		"awakening_sub": "AWAKENING · EMPEROR FIST",
		"awakening_color": Color(1.0, 0.25, 0.20, 1.0),
		"awakening_style": "emperor",
	},
	"sprinter": {
		"sprite": "res://assets/characters/sugata/000.png",  # V2.4 原版 FC 角色贴图（保留原图不覆盖）
		"name": "稲妻少年翔ソラ",
		"desc": "雷霆组 · 速度型：移动/跳跃速度大幅提升，攻击略低",
		"color": Color(0.3, 0.8, 1.0, 1),
		"speed_mult": 1.4,
		"atk_mult": 0.85,
		"hp_mult": 0.9,
		"jump_mult": 1.25,
		"melee_range_mult": 1.0,
		"special_skill": "tornado_kick",
		"special_damage": 14,
		"awakening_name": "真·苍穹飓风乱舞",
		"awakening_sub": "AWAKENING · TEMPEST",
		"awakening_color": Color(0.22, 0.88, 1.0, 1.0),
		"awakening_style": "tempest",
	},
	"tank": {
		"sprite": "res://assets/characters/gouda/000.png",  # V2.4 原版 FC 角色贴图（保留原图不覆盖）
		"name": "铁壁雷神守マチ",
		"desc": "雷霆组 · 重装型：体力高、抗击打强、近战范围大，但移动慢",
		"color": Color(0.5, 0.5, 0.55, 1),
		"speed_mult": 0.75,
		"atk_mult": 1.1,
		"hp_mult": 1.4,
		"jump_mult": 0.85,
		"melee_range_mult": 1.3,
		"special_skill": "earthquake",
		"special_damage": 12,
		"awakening_name": "真·崩山裂地斩",
		"awakening_sub": "AWAKENING · EARTHSHAKER",
		"awakening_color": Color(1.0, 0.48, 0.12, 1.0),
		"awakening_style": "quake",
	},
	"bosozoku": {
		"sprite": "res://assets/characters/onizuka/000.png",  # V2.4 原版 FC 角色贴图（保留原图不覆盖）
		"name": "黒雷夜鸦啼ヨゾラ",
		"desc": "夜鸦团总长：高攻高速但体力最低（隐藏角色，通关第一章解锁）",
		"color": Color(0.8, 0.2, 0.8, 1),
		"speed_mult": 1.3,
		"atk_mult": 1.4,
		"hp_mult": 0.7,
		"jump_mult": 1.15,
		"melee_range_mult": 1.0,
		"hidden": true,
		# 贵≠强反差：书最贵 8000，但伤害仅 8，且有搞笑弹回演出
		"special_skill": "human_torpedo",
		"special_damage": 8,
		"awakening_name": "真·鬼神夜叉斩",
		"awakening_sub": "AWAKENING · PHANTOM SLASH",
		"awakening_color": Color(0.78, 0.25, 1.0, 1.0),
		"awakening_style": "phantom",
	},
	# ---- 2026-12-13 第 6 个角色：雷电小侠放ビーム（小侠）----
	# 5 岁左右的小孩，穿纸箱 + 浴巾自己做的英雄服，蓝黄配色。
	# 新图没画好前：借用稲妻的帧，蓝色调区分（sprite_tint），等 Gemini 的帧表放进 sheet_dir 再换
	"kid": {
		"sprite": "res://assets/characters/sugata/000.png",
		"sprite_tint": Color(0.62, 0.78, 1.0, 1),
		"height_scale": 0.78,
		"sheet_dir": "res://assets/characters/kid/",
		"name": "雷电小侠放ビーム",
		"desc": "雷霆组 · 灵巧型：跑跳最快、体力最低，必杀「假光线」横扫一整排",
		"color": Color(0.25, 0.55, 1.0, 1),
		"speed_mult": 1.3,
		"atk_mult": 0.8,
		"hp_mult": 0.65,
		"jump_mult": 1.35,
		"melee_range_mult": 0.85,
		# 假光线：前方一长条，摇摇晃晃，伤害不高但打得远、打一排
		"special_skill": "fake_beam",
		"special_damage": 10,
		"awakening_name": "真·超级无敌假光线",
		"awakening_sub": "AWAKENING · CARDBOARD BEAM",
		"awakening_color": Color(1.0, 0.9, 0.2, 1.0),
		"awakening_style": "beam",
	},
	# ---- 2026-12-13 原创「雷霆组」独立 5 名新主角（与原版 FC 5 人 + 小侠共存，共 11 名可选角色）----
	"thunder_courier": {
		"sprite": "res://assets/characters/thunder_courier/portrait.png",
		"sheet_dir": "res://assets/characters/thunder_courier/",
		"name": "雷霆急使駆街头",
		"desc": "雷霆组新星 · 均衡型：原创 2.5D 帧表，腿法迅捷全能",
		"color": Color(0.95, 0.55, 0.16, 1),
		"speed_mult": 1.05,
		"atk_mult": 1.0,
		"hp_mult": 1.0,
		"jump_mult": 1.05,
		"melee_range_mult": 1.0,
		"special_skill": "mach_kick",
		"special_damage": 15,
		"awakening_name": "真·热血流星连蹴",
		"awakening_sub": "AWAKENING · METEOR KICK",
		"awakening_color": Color(1.0, 0.82, 0.18, 1.0),
		"awakening_style": "meteor",
	},
	"thunder_fist": {
		"sprite": "res://assets/characters/thunder_fist/portrait.png",
		"sheet_dir": "res://assets/characters/thunder_fist/",
		"name": "连雷铁拳砕ヤミ",
		"desc": "雷霆组新星 · 连击型：原创拳馆格斗家，高速连拳爆发",
		"color": Color(0.9, 0.22, 0.22, 1),
		"speed_mult": 1.0,
		"atk_mult": 1.3,
		"hp_mult": 0.85,
		"jump_mult": 1.0,
		"melee_range_mult": 1.1,
		"special_skill": "mach_punch",
		"special_damage": 18,
		"awakening_name": "真·极武霸皇拳",
		"awakening_sub": "AWAKENING · EMPEROR FIST",
		"awakening_color": Color(1.0, 0.25, 0.20, 1.0),
		"awakening_style": "emperor",
	},
	"thunder_dash": {
		"sprite": "res://assets/characters/thunder_dash/portrait.png",
		"sheet_dir": "res://assets/characters/thunder_dash/",
		"name": "稲妻少年翔ソラ",
		"desc": "雷霆组新星 · 速度型：原创跑酷少年，空中飞踢与龙卷踢",
		"color": Color(0.18, 0.77, 0.95, 1),
		"speed_mult": 1.4,
		"atk_mult": 0.85,
		"hp_mult": 0.9,
		"jump_mult": 1.25,
		"melee_range_mult": 1.0,
		"special_skill": "tornado_kick",
		"special_damage": 14,
		"awakening_name": "真·苍穹飓风乱舞",
		"awakening_sub": "AWAKENING · TEMPEST",
		"awakening_color": Color(0.22, 0.88, 1.0, 1.0),
		"awakening_style": "tempest",
	},
	"thunder_guard": {
		"sprite": "res://assets/characters/thunder_guard/portrait.png",
		"sheet_dir": "res://assets/characters/thunder_guard/",
		"name": "铁壁雷神守マチ",
		"desc": "雷霆组新星 · 重装型：原创工地钢筋硬汉，高血重击震地",
		"color": Color(1.0, 0.55, 0.12, 1),
		"speed_mult": 0.75,
		"atk_mult": 1.15,
		"hp_mult": 1.4,
		"jump_mult": 0.85,
		"melee_range_mult": 1.3,
		"special_skill": "earthquake",
		"special_damage": 14,
		"awakening_name": "真·崩山裂地斩",
		"awakening_sub": "AWAKENING · EARTHSHAKER",
		"awakening_color": Color(1.0, 0.48, 0.12, 1.0),
		"awakening_style": "quake",
	},
	"thunder_crow": {
		"sprite": "res://assets/characters/thunder_crow/portrait.png",
		"sheet_dir": "res://assets/characters/thunder_crow/",
		"name": "黒雷夜鸦啼ヨゾラ",
		"desc": "夜鸦团总长（原创版）：高攻高速木刀斩击，紫雷破阵",
		"color": Color(0.68, 0.28, 0.92, 1),
		"speed_mult": 1.3,
		"atk_mult": 1.4,
		"hp_mult": 0.75,
		"jump_mult": 1.15,
		"melee_range_mult": 1.05,
		"special_skill": "human_torpedo",
		"special_damage": 10,
		"awakening_name": "真·鬼神夜叉斩",
		"awakening_sub": "AWAKENING · PHANTOM SLASH",
		"awakening_color": Color(0.78, 0.25, 1.0, 1.0),
		"awakening_style": "phantom",
	},
}

var selected_p1: String = "pompadour"
var selected_p2: String = "pompadour"
# 隐藏角色解锁开关：V1.2 简化为默认解锁；后续可由 Achievements 单例读取 clear_ch1 成就联动
var unlocked_hidden: bool = true


func _ready() -> void:
	# 预留：从存档 / Achievements 单例读取隐藏角色解锁状态
	var ach := get_node_or_null("/root/Achievements")
	if ach != null and ach.has_method("is_unlocked"):
		unlocked_hidden = ach.is_unlocked("clear_ch1") or unlocked_hidden


func get_character(id: String) -> Dictionary:
	return CHARACTERS.get(GameProfile.canonical_char_id(id), {})


func get_available_ids() -> Array:
	var ids: Array = []
	for key in CHARACTERS.keys():
		var data: Dictionary = CHARACTERS[key]
		if data.get("hidden", false) and not unlocked_hidden:
			continue
		ids.append(key)
	return ids


func select(player_index: int, char_id: String) -> void:
	var canon := GameProfile.canonical_char_id(char_id)
	if player_index == 1:
		selected_p1 = canon
	elif player_index == 2:
		selected_p2 = canon


func get_selected(player_index: int) -> String:
	if player_index == 2:
		return selected_p2
	return selected_p1


func reset() -> void:
	selected_p1 = "pompadour"
	selected_p2 = "pompadour"
