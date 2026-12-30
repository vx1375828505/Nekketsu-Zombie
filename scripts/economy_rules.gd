class_name EconomyRules
extends RefCounted
# Economy 纯规则层（分层解耦 C 路）：金币算术、购买判定、技能拥有判定、
# 专属必杀存档载荷规范化。无 Autoload、无场景依赖、无 IO、无信号；
# 实际扣款广播、给 Player 发货、存档读写仍由 economy.gd（应用层）执行。
# 所有数值/顺序/兼容语义与抽取前的 economy.gd 逐字一致。

# 与 save_store.gd SaveStore.is_number 相同口径（bool 不是 int/float）。
static func is_number(v: Variant) -> bool:
	return v is int or v is float


# ---- 金币算术 ----
# amount <= 0 时不生效（原 add_coins 直接 return，不广播）。
static func add_coins_result(coins: int, total_earned: int, amount: int) -> Dictionary:
	if amount <= 0:
		return {"ok": false, "coins": coins, "total_earned": total_earned}
	return {"ok": true, "coins": coins + amount, "total_earned": total_earned + amount}


# amount < 0 或余额不足时不生效；amount == 0 视为成功扣 0（原 spend_coins 语义）。
static func spend_coins_result(coins: int, amount: int) -> Dictionary:
	if amount < 0 or coins < amount:
		return {"ok": false, "coins": coins}
	return {"ok": true, "coins": coins - amount}


static func can_afford(coins: int, price: int) -> bool:
	return coins >= price


# 死亡金钱减半：原式 int(floor(coins / 2.0))，奇数向下取整。
static func death_coins(coins: int) -> int:
	return int(floor(coins / 2.0))


# ---- 购买判定 ----
# 武器升级判定：cost < 0（满级/非法）或金币不足都不可买。
static func upgrade_gate(coins: int, cost: int) -> Dictionary:
	if cost < 0:
		return {"ok": false, "reason": "invalid_cost"}
	if coins < cost:
		return {"ok": false, "reason": "insufficient"}
	return {"ok": true, "reason": "ok"}


# 普通商品判定，检查顺序与原 buy_item 一致：
# 技能书已拥有 -> 无收货玩家（ammo/gear/food）-> 金币不足。
static func purchase_gate(coins: int, price: int, category: String, owned: bool, has_player: bool) -> Dictionary:
	if category == "skill" and owned:
		return {"ok": false, "reason": "owned"}
	if not has_player and category in ["ammo", "gear", "food"]:
		return {"ok": false, "reason": "no_player"}
	if coins < price:
		return {"ok": false, "reason": "insufficient"}
	return {"ok": true, "reason": "ok"}


# ---- 技能拥有判定 ----
static func is_special_learned(unlocked_specials: Dictionary, skill_id: String) -> bool:
	return bool(unlocked_specials.get(skill_id, false))


# item 为 SHOP_ITEMS[item_id]（不存在时传 {}）；含跨重启持久化的专属必杀。
static func is_skill_owned(purchased_skills: Dictionary, unlocked_specials: Dictionary, item_id: String, item: Dictionary) -> bool:
	if purchased_skills.has(item_id):
		return true
	if item.has("skill_id"):
		return is_special_learned(unlocked_specials, str(item["skill_id"]))
	return false


# 永久技能书的倍率/属性效果映射（数值原样）；非技能书或必杀书返回 {}。
# 返回的键即 economy.gd 上要写入的字段名。
static func skill_book_effect(item_id: String) -> Dictionary:
	match item_id:
		"skill_combo_plus":
			return {"combo_damage_mult": 1.2}
		"skill_special_boost":
			return {"special_damage_mult": 1.3}
		"skill_special_fire":
			return {"special_element": "fire"}
		"skill_special_thunder":
			return {"special_element": "electric"}
	return {}


# 按分类列商品 id，顺序为 shop_items 的迭代顺序（与原 get_items_by_category 一致）。
# "upgrade" 分类依赖 GameProfile，仍由 economy.gd 处理，不在此处。
static func items_by_category(shop_items: Dictionary, category: String) -> Array:
	var result: Array = []
	for item_id in shop_items.keys():
		if str(shop_items[item_id]["category"]) == category:
			result.append(item_id)
	return result


# ---- 专属必杀存档载荷（user://specials.json，格式不变）----
static func specials_payload(unlocked_specials: Dictionary, version: int) -> Dictionary:
	return {"version": version, "unlocked": unlocked_specials.duplicate()}


# 规范化已解析的存档 Dictionary。返回：
# {unlocked, need_migrate, version_too_new, raw_version}
# 兼容语义与原 _load_specials 一致：
# - version 缺失/非数字/<1 -> need_migrate；> current -> version_too_new（调用方打 warning 后仍加载兼容字段）
# - unlocked 为 Dictionary：bool true 收录，bool false 跳过，数字 !=0 收录并迁移，其余类型忽略
# - unlocked 为 Array（旧格式 ["mach_kick", ...]）：非空字符串收录，整体标记迁移
static func normalize_specials_payload(parsed: Dictionary, current_version: int) -> Dictionary:
	var unlocked: Dictionary = {}
	var need_migrate := false
	var version_too_new := false
	var raw_version := 0
	var raw_ver: Variant = parsed.get("version", null)
	if not is_number(raw_ver) or int(raw_ver) < 1:
		need_migrate = true
	elif int(raw_ver) > current_version:
		version_too_new = true
		raw_version = int(raw_ver)

	var raw_ul: Variant = parsed.get("unlocked", null)
	if raw_ul is Dictionary:
		var ul: Dictionary = raw_ul
		for k in ul.keys():
			var sid := str(k)
			if sid != "" and ul[k] is bool and bool(ul[k]):
				unlocked[sid] = true
			elif sid != "" and ul[k] is bool and not bool(ul[k]):
				continue
			elif sid != "" and is_number(ul[k]) and int(ul[k]) != 0:
				unlocked[sid] = true
				need_migrate = true
	elif raw_ul is Array:
		for item in (raw_ul as Array):
			if item is String and String(item) != "":
				unlocked[String(item)] = true
		need_migrate = true

	return {
		"unlocked": unlocked,
		"need_migrate": need_migrate,
		"version_too_new": version_too_new,
		"raw_version": raw_version,
	}
