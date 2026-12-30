class_name ElementDefs
extends RefCounted
# V4.0 五行元素系统（金、木、水、火、土）+ 天气联动
# - 金 metal：破甲穿刺（无视减伤，伤害 ×1.35，雨雪导电再 ×1.2）
# - 木 wood ：藤蔓缠绕（定身减速 2s）+ 吸血回血（+2/+3）
# - 水 water：寒流激浪（减速/冰冻 + 击退，雨/雪/水天气 ×1.35）
# - 火 fire ：烈焰灼烧（持续燃烧传染，伤害 ×1.2，晴/风天气 ×1.25）
# - 土 earth：崩山震地（范围冲击波 + 眩晕小怪 + 自身减伤 25%）

const ORDER := ["metal", "wood", "water", "fire", "earth", "wind", "thunder"]

const ELEMENTS := {
	"metal": {
		"name": "金",
		"title": "金·破甲锐刃",
		"color": Color(1.0, 0.86, 0.25, 1.0),
		"dmg_mult": 1.35,
	},
	"wood": {
		"name": "木",
		"title": "木·藤蔓回春",
		"color": Color(0.28, 0.90, 0.45, 1.0),
		"dmg_mult": 1.05,
	},
	"water": {
		"name": "水",
		"title": "水·寒流激浪",
		"color": Color(0.25, 0.80, 1.0, 1.0),
		"dmg_mult": 1.10,
	},
	"fire": {
		"name": "火",
		"title": "火·烈焰焚天",
		"color": Color(1.0, 0.36, 0.14, 1.0),
		"dmg_mult": 1.20,
	},
	"earth": {
		"name": "土",
		"title": "土·崩山护体",
		"color": Color(0.88, 0.62, 0.28, 1.0),
		"dmg_mult": 1.15,
	},
	"wind": {
		"name": "风",
		"title": "风·疾风龙卷",
		"color": Color(0.32, 0.96, 0.78, 1.0),
		"dmg_mult": 1.15,
	},
	"thunder": {
		"name": "雷",
		"title": "雷·天雷连锁",
		"color": Color(0.75, 0.55, 1.0, 1.0),
		"dmg_mult": 1.25,
	},
}


static func get_element(id: String) -> Dictionary:
	return ELEMENTS.get(id, {})


static func random_element() -> String:
	return ORDER[randi() % ORDER.size()]


# 天气对五行的加成倍率（热血足球式天气交互）
static func weather_mult(el: String, weather_name: String) -> float:
	var wet := weather_name in ["rain", "storm", "neon_rain", "blizzard", "harbor_gale"]
	var windy := weather_name in ["dusk_wind", "tornado", "clear"]
	match el:
		"water":
			return 1.35 if wet else 1.0
		"metal":
			return 1.20 if wet else 1.0
		"fire":
			return 1.25 if windy else (0.85 if wet else 1.0)
		"earth":
			return 1.20 if weather_name in ["toxic_fog", "fog", "hospital_mist"] else 1.0
		"wind":
			return 1.35 if weather_name in ["dusk_wind", "tornado", "harbor_gale"] else 1.0
		"thunder":
			return 1.40 if weather_name in ["storm", "rain", "neon_rain"] else 1.0
	return 1.0


static func calc_damage(base_dmg: int, el: String, weather_name: String = "clear") -> int:
	if el == "" or not ELEMENTS.has(el):
		return base_dmg
	var mult := float(ELEMENTS[el].get("dmg_mult", 1.0)) * weather_mult(el, weather_name)
	return maxi(1, int(round(float(base_dmg) * mult)))


# 命中敌人时触发五行特效与状态
static func apply_hit(el: String, target: Node2D, attacker: Node, weather_name: String = "clear") -> void:
	if el == "" or not ELEMENTS.has(el) or not is_instance_valid(target):
		return
	var col: Color = ELEMENTS[el]["color"]
	var fx := PresentationPort.fx(target)
	if fx and fx.has_method("element_vfx"):
		fx.element_vfx(el, target.global_position + Vector2(0, 4), 1, 0.72)
	match el:
		"metal":
			if fx and fx.has_method("slash"):
				fx.slash(target.global_position + Vector2(0, -24), 1, col, true)
		"wood":
			if target.has_method("apply_status"):
				target.apply_status("vine")
			if is_instance_valid(attacker) and attacker.has_method("heal"):
				var heal_amt := 3 if weather_name in ["clear", "dusk_wind", "rain"] else 2
				attacker.heal(heal_amt)
		"water":
			if target.has_method("apply_status"):
				target.apply_status("ice")
			if target.has_method("knock_down") and is_instance_valid(attacker) and attacker is Node2D:
				var dir := signf(target.global_position.x - (attacker as Node2D).global_position.x)
				target.knock_down(dir if dir != 0.0 else 1.0)
		"fire":
			if target.has_method("apply_status"):
				target.apply_status("fire")
		"earth":
			if target.has_method("apply_status"):
				target.apply_status("stun")
			if fx and fx.has_method("shockwave"):
				fx.shockwave(target.global_position + Vector2(0, 8), 72.0, col)
			PresentationPort.play_sound("shockwave", -5.0, 0.1)
		"wind":
			if fx and fx.has_method("slash"):
				fx.slash(target.global_position + Vector2(0, -24), 1, col, true)
			if target is CharacterBody2D and not ("super_armor" in target and target.super_armor):
				(target as CharacterBody2D).velocity.y = -240.0
		"thunder":
			# 天雷连锁：电弧劈向周围最多 2 只丧尸
			var tree := target.get_tree()
			if tree != null:
				var chained := 0
				for n in tree.get_nodes_in_group("zombies"):
					var o := n as Node2D
					if o == null or o == target or o.is_queued_for_deletion():
						continue
					if ("dying" in o and bool(o.get("dying"))) or ("begging" in o and bool(o.get("begging"))):
						continue
					if o.global_position.distance_to(target.global_position) < 150.0:
						if fx and fx.has_method("zap"):
							fx.zap(target.global_position + Vector2(0, -24), o.global_position + Vector2(0, -24))
						if "last_hit_kind" in o:
							o.set("last_hit_kind", "electric")
						if o.has_method("take_damage"):
							o.take_damage(4)
						chained += 1
						if chained >= 2:
							break
