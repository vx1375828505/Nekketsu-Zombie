class_name AchievementRules
extends RefCounted
# Achievements 纯规则层（分层解耦 C 路）：解锁条件评估、轮询增量算术、
# 存档载荷规范化。无 Autoload、无场景依赖、无 IO、无信号、无 UI；
# 轮询采集、unlock 广播/toast、存档读写仍由 achievements.gd（应用层）执行。
# 所有阈值/顺序/兼容语义与抽取前的 achievements.gd 逐字一致。

# 与 save_store.gd SaveStore.is_number 相同口径（bool 不是 int/float）。
static func is_number(v: Variant) -> bool:
	return v is int or v is float


# ---- 解锁条件评估 ----
# stats: achievements.gd 维护的统计 Dictionary。
# context: 应用层从 GameProfile/CharacterData/各 Defs 采集的外部事实：
#   all_weapons: Array（全部武器 id）
#   drive_seconds_threshold: float
#   clear_ch1: bool（story 模式且第一章已通关/波次达标，由应用层算好）
#   best_wave: int, challenges_cleared: int, challenges_total: int
#   has_rank_s: bool, hell_clears: int, any_level_10: bool
#   codex_got: int, codex_total: int
# 返回应解锁 id 列表，顺序与原 _check_all_achievements + _check_v34 的
# unlock 调用顺序一致；已解锁过滤仍由应用层 unlock() 做（幂等）。
static func evaluate_unlocks(stats: Dictionary, context: Dictionary) -> Array:
	var ids := evaluate_core_unlocks(stats, context)
	ids.append_array(evaluate_v34_unlocks(context))
	return ids


# 核心成就（原 _check_all_achievements 前半，含 clear_ch1）。
static func evaluate_core_unlocks(stats: Dictionary, context: Dictionary) -> Array:
	var ids: Array = []
	if int(stats.get("kills_total", 0)) >= 1:
		ids.append("first_kill")
	if int(stats.get("kills_total", 0)) >= 100:
		ids.append("hundred_kills")
	var weapons: Array = stats.get("weapons_used", [])
	var all_have := true
	for w in context.get("all_weapons", []):
		if w not in weapons:
			all_have = false
	if all_have:
		ids.append("all_weapons")
	if bool(context.get("clear_ch1", false)):
		ids.append("clear_ch1")
	if int(stats.get("specials_used", 0)) >= 10:
		ids.append("special_x10")
	if int(stats.get("captures_total", 0)) >= 5:
		ids.append("capture_x5")
	if float(stats.get("vehicle_drive_time", 0.0)) >= float(context.get("drive_seconds_threshold", 30.0)):
		ids.append("vehicle_squash")
	return ids


# V3.4 成就（原 _check_v34 顺序）。
static func evaluate_v34_unlocks(context: Dictionary) -> Array:
	var ids: Array = []
	if int(context.get("best_wave", 0)) >= 10:
		ids.append("endless_10")
	if int(context.get("best_wave", 0)) >= 25:
		ids.append("endless_25")
	var cleared := int(context.get("challenges_cleared", 0))
	if cleared >= 1:
		ids.append("challenge_one")
	# 原语义：cleared >= 总数即全清（总数为 0 时 0>=0 成立，照原样保留）。
	if cleared >= int(context.get("challenges_total", 0)):
		ids.append("challenge_all")
	if bool(context.get("has_rank_s", false)):
		ids.append("rank_s")
	if int(context.get("hell_clears", 0)) > 0:
		ids.append("hell_clear")
	if bool(context.get("any_level_10", false)):
		ids.append("level_10")
	# 原语义：got * 2 >= total（图鉴过半）。
	if int(context.get("codex_got", 0)) * 2 >= int(context.get("codex_total", 0)):
		ids.append("codex_half")
	return ids


# ---- 轮询增量算术 ----
# 本局击杀差值累计：session 回退（重开）时基准清零；
# delta>0 累加，否则与 session 取 max（原 _poll_stats 语义）。
static func kills_poll_result(prev_session_kills: int, session_kills: int, kills_total: int) -> Dictionary:
	var prev := prev_session_kills
	if session_kills < prev:
		prev = 0
	var delta := session_kills - prev
	var total := kills_total
	if delta > 0:
		total = total + delta
	else:
		total = maxi(total, session_kills)
	return {"prev_session_kills": session_kills, "delta_kills": delta, "kills_total": total}


# 收服数差值累计：召唤消耗使数量下降时不计入（原 _poll_stats 语义）。
static func captures_poll_result(prev_assist_counts: int, total_assist: int, captures_total: int) -> Dictionary:
	var delta := maxi(total_assist - prev_assist_counts, 0)
	var total := captures_total
	if delta > 0:
		total = total + delta
	return {"prev_assist_counts": total_assist, "delta_captures": delta, "captures_total": total}


# 波次推进与无伤判定：仅波次严格递增且上一波零伤害才解锁 flawless；
# 波次变化（含回退）时重置伤害标记（原 _poll_stats 语义）。
static func wave_transition(prev_wave: int, cur_wave: int, wave_had_damage: bool) -> Dictionary:
	if cur_wave == prev_wave:
		return {"changed": false, "unlock_flawless": false, "prev_wave": prev_wave, "wave_had_damage": wave_had_damage}
	return {
		"changed": true,
		"unlock_flawless": prev_wave >= 1 and cur_wave > prev_wave and not wave_had_damage,
		"prev_wave": cur_wave,
		"wave_had_damage": false,
	}


# ---- 存档载荷（user://achievements.json，格式不变）----
static func default_stats() -> Dictionary:
	return {
		"kills_total": 0,
		"current_wave": 0,
		"specials_used": 0,
		"captures_total": 0,
		"vehicle_drive_time": 0.0,
		"weapons_used": [],
	}


static func save_payload(unlocked: Dictionary, stats: Dictionary, version: int) -> Dictionary:
	return {"version": version, "unlocked": unlocked.duplicate(), "stats": stats.duplicate(true)}


# 规范化已解析的存档 Dictionary。返回：
# {unlocked, stats（已填默认值）, need_migrate, version_too_new, raw_version}
# 兼容语义与原 load_save 一致：
# - version 缺失/非数字/<1 -> need_migrate（v1 旧档）；> current -> version_too_new
# - unlocked 仅收录非空 id 且值为 bool true 的条目
# - stats 坏字段降级：int 键非数字->0、负数钳到 0；vehicle_drive_time 同理；
#   weapons_used 仅留非空字符串并去重（保序）
static func normalize_save_payload(parsed: Dictionary, current_version: int) -> Dictionary:
	var unlocked: Dictionary = {}
	var stats: Dictionary = {}
	var need_migrate := false
	var version_too_new := false
	var raw_version := 0
	var raw_ver: Variant = parsed.get("version", null)
	if not is_number(raw_ver) or int(raw_ver) < 1:
		need_migrate = true
	else:
		raw_version = int(raw_ver)
		if raw_version > current_version:
			version_too_new = true

	var raw_ul: Variant = parsed.get("unlocked", null)
	if raw_ul is Dictionary:
		for raw_k in (raw_ul as Dictionary).keys():
			var aid := str(raw_k)
			if aid != "" and (raw_ul as Dictionary)[raw_k] is bool and bool((raw_ul as Dictionary)[raw_k]):
				unlocked[aid] = true

	var raw_st: Variant = parsed.get("stats", null)
	if raw_st is Dictionary:
		var st_in: Dictionary = raw_st
		for int_key in ["kills_total", "current_wave", "specials_used", "captures_total"]:
			var iv: Variant = st_in.get(int_key, 0)
			stats[int_key] = maxi(int(iv), 0) if is_number(iv) else 0
		var dv: Variant = st_in.get("vehicle_drive_time", 0.0)
		stats["vehicle_drive_time"] = maxf(float(dv), 0.0) if is_number(dv) else 0.0
		var wv: Variant = st_in.get("weapons_used", [])
		var clean_weapons: Array = []
		if wv is Array:
			for item in (wv as Array):
				if item is String and String(item) != "" and not clean_weapons.has(String(item)):
					clean_weapons.append(String(item))
		stats["weapons_used"] = clean_weapons

	var defaults := default_stats()
	for k in defaults.keys():
		if not stats.has(k):
			stats[k] = defaults[k]

	return {
		"unlocked": unlocked,
		"stats": stats,
		"need_migrate": need_migrate,
		"version_too_new": version_too_new,
		"raw_version": raw_version,
	}
