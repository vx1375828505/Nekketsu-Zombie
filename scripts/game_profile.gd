class_name GameProfile
extends RefCounted
# V3.4 长期存档（路线图阶段 4「成长和反复玩」）
# 全部是静态函数 + 静态变量，任何脚本直接 GameProfile.xxx() 调用（冒烟测试的 --script 模式也能用）。
# 存在 user://profile.json，内容：
#   角色经验 / 等级、武器升级等级、难度、无尽最高波数、挑战通关记录、图鉴、累计统计、每关最好评价。
# 本局用的「模式」（剧情 / 无尽 / 挑战）也放在这里，但不存盘。

const SAVE_PATH := "user://profile.json"
const MAX_LEVEL := 20

# ---- 难度（DLC 可 register_difficulty 加）----
# count 每波丧尸数量倍率 / hp 丧尸血量 / speed 丧尸速度 / drop 掉落概率 / hurt 玩家受伤 / coin 结算金币
static var DIFFICULTIES := {
	"easy":   {"name": "简单", "count": 0.75, "hp": 0.75, "speed": 0.9, "drop": 1.4, "hurt": 0.6, "coin": 0.8, "desc": "丧尸少、血薄，掉落多"},
	"normal": {"name": "普通", "count": 1.0, "hp": 1.0, "speed": 1.0, "drop": 1.0, "hurt": 1.0, "coin": 1.0, "desc": "标准难度"},
	"hell":   {"name": "地狱", "count": 1.5, "hp": 1.35, "speed": 1.2, "drop": 0.6, "hurt": 1.4, "coin": 1.8, "desc": "丧尸多 50%、更快更硬，掉落少，金币多"},
}
const DIFFICULTY_ORDER := ["easy", "normal", "hell"]

# ---- 角色等级被动（每 5 级一个）----
static var PASSIVES := [
	{"level": 5, "id": "kick_knock", "name": "贴脸踢带击退", "desc": "贴脸自动踢会把丧尸踢飞"},
	{"level": 10, "id": "lucky", "name": "好运", "desc": "道具掉落率 +30%"},
	{"level": 15, "id": "tough", "name": "铁骨", "desc": "受到伤害 -15%"},
	{"level": 20, "id": "second_wind", "name": "不死身", "desc": "每关一次：被打倒时满血站起"},
]

# ---- 武器升级（商店「升级」页）：每把枪 3 级 ----
const UPGRADE_WEAPONS := ["pistol", "machine_gun", "shotgun", "flamer", "rocket", "laser"]
const UPGRADE_COST := [400, 900, 1800]
const UPGRADE_NAMES := {"pistol": "手枪", "machine_gun": "机枪", "shotgun": "霰弹枪", "flamer": "火焰枪", "rocket": "火箭筒", "laser": "激光枪"}
const MAX_WEAPON_LEVEL := 3
# 满级换外观：子弹 / 枪口火光带金色
const MAXED_TINT := Color(1.0, 0.85, 0.3)

# ---- 本局模式（不存盘）----
static var mode := "story"           # story 剧情 / pack 剧情包 / tutorial 教学 / endless 无尽 / challenge 挑战
static var challenge_id := ""
static var pack_id := ""

static var _data: Dictionary = {}
static var _loaded := false


static func _default() -> Dictionary:
	return {
		"version": 1,
		"difficulty": "normal",
		"char_xp": {},          # 角色 id → 累计经验
		"weapon_lv": {},        # 武器 → 0~3
		"best_wave": 0,         # 无尽最高波数
		"challenges": {},       # 挑战 id → 最好成绩（true / 用时）
		"pack_clears": {},      # V3.6 剧情包 id → true
		"tutorial_done": false,
		"ng_plus": 0, # V4.0 新手教学是否完成
		"codex": {"zombies": {}, "mutants": {}, "bosses": {}, "weapons": {}, "items": {}},
		"stats": {"kills": 0, "best_combo": 0, "clears": 0, "play_time": 0.0, "deaths": 0},
		"level_rank": {},       # "关卡号" → 最好评价 S/A/B/C/D
		# V3.5 设置：音乐 / 音效音量（0~1）、震动、按键大小（倍数）、画质 high / low（low 关掉雾和调色）
		"settings": {
			"music": 0.75, "music_enabled": true,
			"sfx": 1.0, "sfx_enabled": true,
			"ambient": 0.6, "ambient_enabled": true,
			"bgm_loop_mode": "list", "bgm_track": 0,
			"vibrate": true, "btn_scale": 1.0, "btn_opacity": 0.9, "joy_fixed": false,
			"quality": "high", "hd2d_lighting": true, "bloom": true,
			"screen_shake": true, "hitstop": true, "damage_numbers": true, "impact_frames": true,
			"fps_limit": 60, "show_fps": false,
		},
	}


static func data() -> Dictionary:
	if not _loaded:
		load_save()
	return _data


static func load_save() -> void:
	_loaded = true
	_data = _default()
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary:
		for k in (parsed as Dictionary):
			if _data.has(k) and _data[k] is Dictionary and parsed[k] is Dictionary:
				(_data[k] as Dictionary).merge(parsed[k], true)
			else:
				_data[k] = parsed[k]


static func save() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data()))


static func reset_all() -> void:
	_data = _default()
	_loaded = true
	save()


# ================= 设置 =================
static func setting(key: String, def: Variant = null) -> Variant:
	return (data()["settings"] as Dictionary).get(key, def)


static func set_setting(key: String, v: Variant) -> void:
	(data()["settings"] as Dictionary)[key] = v
	save()


static func reset_settings() -> void:
	data()["settings"] = (_default()["settings"] as Dictionary).duplicate(true)
	save()


static func reset_tutorial() -> void:
	data()["tutorial_done"] = false
	save()


# ================= 难度 =================
static func difficulty() -> String:
	var d := String(data().get("difficulty", "normal"))
	return d if DIFFICULTIES.has(d) else "normal"


static func set_difficulty(d: String) -> void:
	if DIFFICULTIES.has(d):
		data()["difficulty"] = d
		save()


static func cycle_difficulty() -> String:
	var i := DIFFICULTY_ORDER.find(difficulty())
	var nd: String = DIFFICULTY_ORDER[(i + 1) % DIFFICULTY_ORDER.size()]
	set_difficulty(nd)
	return nd


static func diff(key: String) -> float:
	return float(DIFFICULTIES[difficulty()].get(key, 1.0))


static func register_difficulty(id: String, def: Dictionary) -> void:
	DIFFICULTIES[id] = def


# ================= 角色经验 / 等级 =================
# 升到下一级要的经验：80 + 40×当前级
static func xp_for_next(level: int) -> int:
	return 80 + 40 * level


static func get_xp(char_id: String) -> int:
	return int((data()["char_xp"] as Dictionary).get(char_id, 0))


static func get_level(char_id: String) -> int:
	var xp := get_xp(char_id)
	var lv := 1
	while lv < MAX_LEVEL and xp >= xp_for_next(lv):
		xp -= xp_for_next(lv)
		lv += 1
	return lv


# 当前级里攒了多少 / 要多少（进度条用）
static func level_progress(char_id: String) -> Vector2i:
	var xp := get_xp(char_id)
	var lv := 1
	while lv < MAX_LEVEL and xp >= xp_for_next(lv):
		xp -= xp_for_next(lv)
		lv += 1
	if lv >= MAX_LEVEL:
		return Vector2i(1, 1)
	return Vector2i(xp, xp_for_next(lv))


# 加经验，返回 {from, to, passives:[新解锁的被动]}
static func add_xp(char_id: String, amount: int) -> Dictionary:
	var before := get_level(char_id)
	var cx: Dictionary = data()["char_xp"]
	cx[char_id] = get_xp(char_id) + maxi(amount, 0)
	var after := get_level(char_id)
	var got: Array = []
	for p in PASSIVES:
		if int(p["level"]) > before and int(p["level"]) <= after:
			got.append(p)
	save()
	return {"from": before, "to": after, "passives": got}


# 每级 +4% 血、+3% 攻
static func hp_mult(char_id: String) -> float:
	return 1.0 + 0.04 * float(get_level(char_id) - 1)


static func atk_mult(char_id: String) -> float:
	return 1.0 + 0.03 * float(get_level(char_id) - 1)


static func has_passive(char_id: String, passive_id: String) -> bool:
	var lv := get_level(char_id)
	for p in PASSIVES:
		if String(p["id"]) == passive_id:
			return lv >= int(p["level"])
	return false


# ================= 武器升级 =================
static func weapon_level(w: String) -> int:
	return int((data()["weapon_lv"] as Dictionary).get(w, 0))


static func upgrade_cost(w: String) -> int:
	var lv := weapon_level(w)
	if lv >= MAX_WEAPON_LEVEL:
		return -1
	return UPGRADE_COST[lv]


static func upgrade_weapon(w: String) -> bool:
	if not UPGRADE_WEAPONS.has(w) or weapon_level(w) >= MAX_WEAPON_LEVEL:
		return false
	(data()["weapon_lv"] as Dictionary)[w] = weapon_level(w) + 1
	save()
	return true


# 每级：射速 +12%、弹夹 +25%、伤害 +20%
static func weapon_rate_mult(w: String) -> float:
	return 1.0 + 0.12 * weapon_level(w)


static func weapon_clip_mult(w: String) -> float:
	return 1.0 + 0.25 * weapon_level(w)


static func weapon_dmg_mult(w: String) -> float:
	return 1.0 + 0.2 * weapon_level(w)


static func weapon_maxed(w: String) -> bool:
	return weapon_level(w) >= MAX_WEAPON_LEVEL


# ================= 图鉴 =================
static func codex_add(kind: String, id: String) -> bool:
	var cx: Dictionary = data()["codex"]
	if not cx.has(kind):
		cx[kind] = {}
	var book: Dictionary = cx[kind]
	var first := not book.has(id)
	book[id] = int(book.get(id, 0)) + 1
	return first


static func codex_has(kind: String, id: String) -> bool:
	return (data()["codex"] as Dictionary).get(kind, {}).has(id)


static func codex_count(kind: String, id: String) -> int:
	return int((data()["codex"] as Dictionary).get(kind, {}).get(id, 0))


# ================= 统计 / 记录 =================
static func stat_add(key: String, v: float) -> void:
	var st: Dictionary = data()["stats"]
	st[key] = float(st.get(key, 0)) + v


static func stat_max(key: String, v: float) -> void:
	var st: Dictionary = data()["stats"]
	st[key] = maxf(float(st.get(key, 0)), v)


static func stat(key: String) -> float:
	return float((data()["stats"] as Dictionary).get(key, 0))


static func best_wave() -> int:
	return int(data().get("best_wave", 0))


static func record_wave(w: int) -> bool:
	if w > best_wave():
		data()["best_wave"] = w
		save()
		return true
	return false


static func challenge_cleared(id: String) -> bool:
	return (data()["challenges"] as Dictionary).has(id)


static func clear_challenge(id: String) -> bool:
	var first := not challenge_cleared(id)
	(data()["challenges"] as Dictionary)[id] = true
	save()
	return first


static func pack_cleared(id: String) -> bool:
	if id == "":
		return false
	var pc: Dictionary = data().get("pack_clears", {})
	return pc.has(id)


static func clear_pack(id: String) -> bool:
	if id == "":
		return false
	var first := not pack_cleared(id)
	if not data().has("pack_clears") or not (data()["pack_clears"] is Dictionary):
		data()["pack_clears"] = {}
	(data()["pack_clears"] as Dictionary)[id] = true
	save()
	return first


static func tutorial_done() -> bool:
	return bool(data().get("tutorial_done", false))


static func set_tutorial_done() -> void:
	data()["tutorial_done"] = true
	save()


const RANK_ORDER := ["D", "C", "B", "A", "S"]


static func record_rank(level: int, rank: String) -> void:
	var lr: Dictionary = data()["level_rank"]
	var old := String(lr.get(str(level), ""))
	if old == "" or RANK_ORDER.find(rank) > RANK_ORDER.find(old):
		lr[str(level)] = rank
	save()


static func best_rank(level: int) -> String:
	return String((data()["level_rank"] as Dictionary).get(str(level), ""))


# ================= 关卡评价 =================
# 用时（秒）、击倒、最高连击、受伤次数 → S～D 和 0～100 分
static func calc_rank(time_s: float, kills: int, best_combo: int, hits: int, par_time: float) -> Dictionary:
	var pts := 40.0
	pts += clampf((par_time - time_s) / par_time * 30.0, -15.0, 20.0)   # 越快越好
	pts += clampf(float(best_combo) * 0.8, 0.0, 25.0)                  # 连击
	pts -= float(hits) * 4.0                                           # 挨打扣分
	pts += clampf(float(kills) * 0.15, 0.0, 15.0)
	pts = clampf(pts, 0.0, 100.0)
	var r := "D"
	if pts >= 85.0:
		r = "S"
	elif pts >= 70.0:
		r = "A"
	elif pts >= 55.0:
		r = "B"
	elif pts >= 40.0:
		r = "C"
	return {"rank": r, "points": int(pts)}


const RANK_COINS := {"S": 300, "A": 200, "B": 120, "C": 70, "D": 40}
const RANK_XP := {"S": 120, "A": 90, "B": 70, "C": 50, "D": 35}


# V4.0 多周目（NG+）系统：通关后开启更高周目，野怪更耐打、冠军怪更多、金币/经验收益更高
static func ng_plus() -> int:
	return int(data().get("ng_plus", 0))


static func advance_ng_plus() -> int:
	var d := data()
	d["ng_plus"] = int(d.get("ng_plus", 0)) + 1
	save()
	return int(d["ng_plus"])


static func ng_hp_mult() -> float:
	return 1.0 + float(ng_plus()) * 0.45


static func ng_reward_mult() -> float:
	return 1.0 + float(ng_plus()) * 0.35
