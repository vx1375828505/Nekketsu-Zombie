class_name ItemDefs
extends RefCounted
# V3.3 掉落道具数据表（数据驱动）。图标在 assets/items/<id>.png（tools/make_item_icons.py 生成）。
# 每个道具：name 名字 / effect 效果 / color 名字颜色 / bag 能不能放进道具栏（血满时捡到先存着，快没血自动吃）
# effect 字段：heal 回血、energy 回气（必杀那条蓝条）、ammo 补当前枪子弹、buff [名字, 秒]、
#              invincible 无敌秒数、magnet 吸金秒数、special 特殊子弹 [种类, 秒]、cure 解半尸化
# DLC 用 ItemDefs.register_item() 加新道具，用 DROP_TABLE 调掉率。

static var ITEMS := {
	"food_onigiri": {"name": "饭团", "effect": {"heal": 25}, "color": Color(1, 1, 1), "bag": true},
	"food_bento": {"name": "便当", "effect": {"heal": 60}, "color": Color(1.0, 0.85, 0.5), "bag": true},
	"food_noodles": {"name": "泡面", "effect": {"heal": 15, "energy": 30}, "color": Color(1.0, 0.8, 0.4), "bag": true},
	"energy_drink": {"name": "能量饮料", "effect": {"energy": 50}, "color": Color(0.5, 0.75, 1.0), "bag": true},
	"food_drink": {"name": "运动饮料", "effect": {"buff": ["sports_drink", 15.0]}, "color": Color(0.5, 0.9, 1.0)},
	"chili_rice": {"name": "辣椒饭", "effect": {"buff": ["chili_rice", 15.0]}, "color": Color(1.0, 0.4, 0.3)},
	"armor_vest": {"name": "护甲", "effect": {"buff": ["armor_vest", 20.0]}, "color": Color(0.8, 0.8, 0.9)},
	"first_aid": {"name": "急救箱", "effect": {"heal": 30, "cure": true}, "color": Color(1.0, 0.4, 0.4)},
	"ammo": {"name": "弹药箱", "effect": {"ammo": true}, "color": Color(0.6, 1.0, 0.5)},
	"star": {"name": "无敌星", "effect": {"invincible": 6.0}, "color": Color(1.0, 0.95, 0.3)},
	"magnet": {"name": "吸金磁铁", "effect": {"magnet": 12.0}, "color": Color(1.0, 0.5, 0.5)},
	"ammo_fire": {"name": "燃烧弹", "effect": {"special": ["fire", 15.0]}, "color": Color(1.0, 0.5, 0.1)},
	"ammo_electric": {"name": "电击弹", "effect": {"special": ["electric", 15.0]}, "color": Color(1.0, 0.95, 0.3)},
	"ammo_ice": {"name": "冰冻弹", "effect": {"special": ["ice", 15.0]}, "color": Color(0.6, 0.9, 1.0)},
	"ammo_pierce": {"name": "穿透弹", "effect": {"special": ["pierce", 15.0]}, "color": Color(1, 1, 1)},
	"ammo_explosive": {"name": "爆裂弹", "effect": {"special": ["explosive", 15.0]}, "color": Color(1.0, 0.4, 0.2)},
	"ammo_spread": {"name": "散射弹", "effect": {"special": ["spread", 15.0]}, "color": Color(1.0, 1.0, 0.6)},
}

# 特殊子弹：名字 / 子弹颜色
static var SPECIAL_AMMO := {
	"fire": {"name": "燃烧弹", "color": Color(1.0, 0.45, 0.1)},
	"electric": {"name": "电击弹", "color": Color(1.0, 0.95, 0.35)},
	"ice": {"name": "冰冻弹", "color": Color(0.55, 0.9, 1.0)},
	"pierce": {"name": "穿透弹", "color": Color(1.0, 1.0, 1.0)},
	"explosive": {"name": "爆裂弹", "color": Color(1.0, 0.35, 0.15)},
	"spread": {"name": "散射弹", "color": Color(1.0, 1.0, 0.55)},
}

# 普通丧尸死亡时的掉落表：[道具, 权重]；总掉率 DROP_CHANCE
const DROP_CHANCE := 0.16
static var DROP_TABLE := [
	["food_onigiri", 22], ["food_noodles", 12], ["energy_drink", 12], ["food_bento", 5],
	["ammo_fire", 6], ["ammo_electric", 6], ["ammo_ice", 6], ["ammo_pierce", 5], ["ammo_explosive", 4], ["ammo_spread", 5],
	["chili_rice", 5], ["food_drink", 5], ["armor_vest", 4], ["star", 2], ["magnet", 3], ["ammo", 6],
]
# 精英 / Boss 额外掉的大件武器
static var BIG_WEAPONS := ["weapon_mg", "weapon_shotgun", "weapon_flamer", "weapon_rocket", "weapon_laser", "chainsaw"]


static func register_item(id: String, def: Dictionary, drop_weight: int = 0) -> void:
	ITEMS[id] = def
	if drop_weight > 0:
		DROP_TABLE.append([id, drop_weight])


static func has_item(id: String) -> bool:
	return ITEMS.has(id)


static func get_item(id: String) -> Dictionary:
	return ITEMS.get(id, {})


static func roll_drop() -> String:
	var total := 0
	for e in DROP_TABLE:
		total += int(e[1])
	var r := randi() % maxi(total, 1)
	for e in DROP_TABLE:
		r -= int(e[1])
		if r < 0:
			return String(e[0])
	return "food_onigiri"
