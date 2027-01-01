extends Node
# Economy 单例（Autoload，名称 Economy）— V1.2 模块1：热血经济循环 + 黑市商店
# 全局金币管理、商店商品数据、购买结算、死亡金钱减半、永久技能书升级
# 跨场景持久化：重开时由 game.gd 调用 reset() 清空

# ---- 核心经济变量 ----
var coins: int = 0                       # 当前金币
var total_earned: int = 0                # 累计获得金币（供成就系统读取）
var shop_open: bool = false               # 商店是否处于打开状态

signal coins_changed(new_amount: int)     # 金币数量变化（增减/减半/重置都广播）

# ---- 商店商品数据 ----
# category: ammo(弹药) / gear(装备) / food(食物回复) / skill(永久技能书)
const SHOP_ITEMS := {
	"ammo_mg": {"name": "机枪弹药x60", "price": 50, "category": "ammo", "desc": "机枪弹药+60"},
	"ammo_shotgun": {"name": "霰弹x12", "price": 40, "category": "ammo", "desc": "霰弹弹药+12"},
	"grenade_x3": {"name": "手雷x3", "price": 60, "category": "ammo", "desc": "手雷+3"},
	"armor_vest": {"name": "护甲背心", "price": 100, "category": "gear", "desc": "减伤50%，持续20s"},
	"iron_pipe": {"name": "铁管", "price": 80, "category": "gear", "desc": "近战范围+50%，持续20s"},
	"onigiri": {"name": "饭团", "price": 30, "category": "food", "desc": "回血25"},
	"noodles": {"name": "泡面", "price": 25, "category": "food", "desc": "回血15+能量20"},
	"sports_drink": {"name": "运动饮料", "price": 35, "category": "food", "desc": "移速+30%，持续15s"},
	"skill_combo_plus": {"name": "技能书：连击强化", "price": 200, "category": "skill", "desc": "连击伤害+20%（永久）"},
	"skill_special_boost": {"name": "技能书：必杀强化", "price": 250, "category": "skill", "desc": "必杀伤害+30%（永久）"},
	"skill_special_fire": {"name": "技能书：火焰必杀", "price": 600, "category": "skill", "desc": "放必杀时全场丧尸着火"},
	"skill_special_thunder": {"name": "技能书：雷电必杀", "price": 600, "category": "skill", "desc": "放必杀时闪电劈遍全场丧尸"},
	# ---- V2.2 角色专属必杀书（书店）：购买即解锁该角色个人武技 ----
	"book_mach_kick": {"name": "雷鸣踢之书", "price": 3000, "category": "skill", "desc": "解锁急使专属必杀「雷鸣踢」", "skill_id": "mach_kick", "char_id": "pompadour"},
	"book_mach_punch": {"name": "迅雷拳之书", "price": 3000, "category": "skill", "desc": "解锁铁拳专属必杀「迅雷拳」", "skill_id": "mach_punch", "char_id": "fighter"},
	"book_earthquake": {"name": "大地震击之书", "price": 4000, "category": "skill", "desc": "解锁雷神专属必杀「大地震击」", "skill_id": "earthquake", "char_id": "tank"},
	"book_tornado_kick": {"name": "旋风踢之书", "price": 3500, "category": "skill", "desc": "解锁稲妻专属必杀「旋风踢」", "skill_id": "tornado_kick", "char_id": "sprinter"},
	"book_human_torpedo": {"name": "落雷冲之书", "price": 8000, "category": "skill", "desc": "最贵却最弱？解锁黒雷专属必杀「落雷冲」", "skill_id": "human_torpedo", "char_id": "bosozoku"},
	"book_fake_beam": {"name": "假光线之书", "price": 2500, "category": "skill", "desc": "解锁小侠专属必杀「假光线」（其实是手电筒）", "skill_id": "fake_beam", "char_id": "kid"},
}

# ---- 永久技能书状态 ----
var purchased_skills: Dictionary = {}    # key=技能id, value=true（已购买不可重复购买）
var combo_damage_mult: float = 1.0        # 连击伤害倍率（技能书提升，默认1.0）
var special_damage_mult: float = 1.0      # 必杀伤害倍率（技能书提升，默认1.0）
var special_element: String = ""          # V3.3 必杀附加属性：fire 火焰 / electric 雷电（技能书买）

# ---- V2.2 角色专属必杀习得持久化（user://specials.json）----
const SaveStore := preload("res://scripts/save_store.gd")
const EconomyRules := preload("res://scripts/economy_rules.gd")  # 纯规则层：判定/算术/载荷规范化
const SPECIALS_SAVE_VERSION := 1
var unlocked_specials: Dictionary = {}     # key=skill_id（如 mach_kick）, value=true
const SPECIALS_SAVE_PATH := "user://specials.json"
var specials_save_path: String = SPECIALS_SAVE_PATH

# 商品分类顺序（左侧分类按钮自上而下）
const CATEGORIES: Array = ["ammo", "gear", "food", "skill", "upgrade"]  # V3.4 加「武器升级」


func _ready() -> void:
	_load_specials()


# ---- V2.2 必杀习得查询/解锁接口 ----
# 由 skill_id（角色的 special_skill 字段）查询是否已习得
func is_special_learned(skill_id: String) -> bool:
	return EconomyRules.is_special_learned(unlocked_specials, skill_id)


# 统一查询技能书/必杀书是否已拥有（包含跨重启持久化的专属必杀）
func is_skill_owned(item_id: String) -> bool:
	return EconomyRules.is_skill_owned(purchased_skills, unlocked_specials, item_id, SHOP_ITEMS.get(item_id, {}))


# 由角色 id 查询其专属必杀是否已习得
func has_special_unlocked(char_id: String) -> bool:
	var cd := PresentationPort.character_data(self)
	var skill_id := ""
	if cd != null:
		skill_id = str(cd.get_character(char_id).get("special_skill", ""))
	if skill_id == "":
		return false
	return EconomyRules.is_special_learned(unlocked_specials, skill_id)


# 解锁某个必杀技并持久化到 user://specials.json
func unlock_special(skill_id: String) -> void:
	if skill_id == "":
		return
	unlocked_specials[skill_id] = true
	_save_specials()


func _save_specials() -> void:
	SaveStore.write_json_atomic(specials_save_path, EconomyRules.specials_payload(unlocked_specials, SPECIALS_SAVE_VERSION))


func _load_specials() -> void:
	unlocked_specials.clear()
	var res := SaveStore.read_json_dict(specials_save_path)
	if not bool(res["ok"]):
		return
	var norm := EconomyRules.normalize_specials_payload(res["data"], SPECIALS_SAVE_VERSION)
	unlocked_specials = norm["unlocked"]
	if bool(norm["version_too_new"]):
		push_warning("Economy: specials save version v%d > current v%d, loading compatible fields" % [int(norm["raw_version"]), SPECIALS_SAVE_VERSION])
	if bool(res["recovered"]) or bool(norm["need_migrate"]):
		if bool(res["recovered"]):
			push_warning("Economy: recovered specials save from %s for %s" % [String(res["source"]), specials_save_path])
		_save_specials()


# ---- 金币增删 ----
func add_coins(amount: int) -> void:
	var r := EconomyRules.add_coins_result(coins, total_earned, amount)
	if not bool(r["ok"]):
		return
	PresentationPort.play_sound("coin", -8.0, 0.02)
	coins = int(r["coins"])
	total_earned = int(r["total_earned"])
	coins_changed.emit(coins)


func spend_coins(amount: int) -> bool:
	var r := EconomyRules.spend_coins_result(coins, amount)
	if not bool(r["ok"]):
		return false
	coins = int(r["coins"])
	coins_changed.emit(coins)
	return true


# ---- 死亡金钱减半（学热血物语回档）----
func on_player_death() -> void:
	coins = EconomyRules.death_coins(coins)
	coins_changed.emit(coins)


# ---- 购买结算 ----
# item_id: SHOP_ITEMS 的 key；player: 收货玩家（P1 或最近存活玩家）
# 返回 true=购买成功并已生效；false=商品不存在/金币不足/技能书已拥有
func buy_item(item_id: String, player: Player) -> bool:
	# V3.4 武器升级（永久，存在存档，经 ProfilePort）
	if item_id.begins_with("up_"):
		var w := item_id.substr(3)
		var cost := ProfilePort.upgrade_cost(w)
		if not bool(EconomyRules.upgrade_gate(coins, cost)["ok"]):
			return false
		if not ProfilePort.upgrade_weapon(w):
			return false
		spend_coins(cost)
		if player:
			_deliver_purchase_effect(player, {"refresh_ammo_hud": true})
		return true
	if not SHOP_ITEMS.has(item_id):
		return false
	var item: Dictionary = SHOP_ITEMS[item_id]
	var price: int = int(item["price"])
	var category: String = str(item["category"])
	# 判定委托纯规则层（顺序不变）：技能书已拥有 -> 无收货玩家 -> 金币不足
	var gate := EconomyRules.purchase_gate(coins, price, category, is_skill_owned(item_id), player != null)
	if not bool(gate["ok"]):
		return false
	spend_coins(price)
	# 发货效果化：ammo/gear/food 只组 effect 交 player.apply_purchase_effect 应用，
	# Economy 不再直写 player 字段（顺序/数值与原直写逐条一致；泡面 heal 在 energy 前）。
	# effect 结构：{ammo:{武器id:数量}, buffs:[[buff_id, 秒]], heal:int, energy:float,
	# refresh_ammo_hud:bool}，缺的键表示无此效果。
	var effect: Dictionary = {}
	match category:
		"ammo":
			match item_id:
				"ammo_mg":
					effect = {"ammo": {"machine_gun": 60}, "refresh_ammo_hud": true}
				"ammo_shotgun":
					effect = {"ammo": {"shotgun": 12}, "refresh_ammo_hud": true}
				"grenade_x3":
					effect = {"ammo": {"grenade": 3}, "refresh_ammo_hud": true}
		"gear":
			match item_id:
				"armor_vest":
					effect = {"buffs": [["armor_vest", 20.0]]}
				"iron_pipe":
					effect = {"buffs": [["iron_pipe", 20.0]]}
		"food":
			match item_id:
				"onigiri":
					effect = {"heal": 25}
				"noodles":
					effect = {"heal": 15, "energy": 20.0}
				"sports_drink":
					effect = {"buffs": [["sports_drink", 15.0]]}
		"skill":
			# 永久升级：记录并提升倍率（实际伤害倍率在 player.gd 未接入，
			# 此处仅维护 Economy 上的接口值，供后续模块/UI 读取）
			purchased_skills[item_id] = true
			var book_effect := EconomyRules.skill_book_effect(item_id)
			if book_effect.has("combo_damage_mult"):
				combo_damage_mult = float(book_effect["combo_damage_mult"])
			if book_effect.has("special_damage_mult"):
				special_damage_mult = float(book_effect["special_damage_mult"])
			if book_effect.has("special_element"):
				special_element = str(book_effect["special_element"])
			# ---- V2.2 必杀书：解锁对应角色个人武技（持久化）----
			if item.has("skill_id"):
				unlock_special(str(item["skill_id"]))
	if not effect.is_empty():
		_deliver_purchase_effect(player, effect)
	return true


# ---- 查询接口 ----
func get_items_by_category(category: String) -> Array:
	var result: Array = []
	if category == "upgrade":
		for w in ProfilePort.upgrade_weapons():
			result.append("up_" + w)
		return result
	return EconomyRules.items_by_category(SHOP_ITEMS, category)


func get_categories() -> Array:
	return CATEGORIES.duplicate()


func get_item(item_id: String) -> Dictionary:
	if item_id.begins_with("up_"):
		var w := item_id.substr(3)
		if not ProfilePort.upgrade_weapons().has(w):
			return {}
		var lv := ProfilePort.weapon_level(w)
		var nm := String(ProfilePort.upgrade_names().get(w, w))
		if lv >= ProfilePort.max_weapon_level():
			return {"name": "%s 满级（金色子弹）" % nm, "price": 0, "category": "upgrade", "maxed": true, "desc": "已经满级"}
		return {"name": "%s Lv%d → Lv%d" % [nm, lv, lv + 1], "price": ProfilePort.upgrade_cost(w), "category": "upgrade",
			"desc": "%s 射速 +12%%、弹夹 +25%%、伤害 +20%%（永久）%s" % [nm, "，满级子弹变金色" if lv + 1 == ProfilePort.max_weapon_level() else ""]}
	return SHOP_ITEMS.get(item_id, {})


# 把购买效果交给 player 应用；player 无 apply_purchase_effect 时回退原直写保兼容。
func _deliver_purchase_effect(player: Player, effect: Dictionary) -> void:
	if player.has_method("apply_purchase_effect"):
		player.apply_purchase_effect(effect)
		# 接收方目前只在 effect 带弹药时刷 HUD；武器升级是纯刷新 effect，
		# 这里补一次保证原 _refresh_ammo_hud 行为不丢（HUD setter 幂等，
		# 接收方补齐 refresh_ammo_hud 后可删此兜底）。
		if bool(effect.get("refresh_ammo_hud", false)) and (effect.get("ammo", {}) as Dictionary).is_empty():
			player._refresh_ammo_hud()
		return
	var ammo: Dictionary = effect.get("ammo", {})
	for weapon_id in ammo:
		player.weapon_ammo[weapon_id] = int(player.weapon_ammo.get(weapon_id, 0)) + int(ammo[weapon_id])
	if bool(effect.get("refresh_ammo_hud", false)):
		player._refresh_ammo_hud()
	for buff in effect.get("buffs", []):
		player.add_buff(String(buff[0]), float(buff[1]))
	if effect.has("heal"):
		player.heal(int(effect["heal"]))
	if effect.has("energy"):
		player.add_energy(float(effect["energy"]))


# ---- 重开清空 ----
func reset() -> void:
	coins = 0
	total_earned = 0
	purchased_skills.clear()
	combo_damage_mult = 1.0
	special_damage_mult = 1.0
	special_element = ""
	shop_open = false
	coins_changed.emit(coins)
