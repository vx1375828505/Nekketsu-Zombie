class_name ProfilePort
extends RefCounted
## 玩家档案门面：全仓读/写 GameProfile 状态的唯一入口（第三阶段 D 路）。
##
## 原来 212 处 GameProfile.* 散在战斗、展示、数据各层，存档结构和静态面
## 硬编码进每个调用方。现在统一经本门面转发：参数、返回、副作用与
## game_profile.gd 原实现逐条一致，行为零变化；以后换存档实现只动这里。
##
## 约定：属性读改函数调用（mode()），属性写改 setter（set_mode(v)）；
## 常量/静态表改只读访问函数（difficulties() 等），返回原对象引用，
## 调用方不得改写。测试专用面（set_save_path_for_test 等）不进门面，
## 仍由测试直连 GameProfile。


# --- 运行模式（原 static var mode / pack_id / challenge_id） ---

static func mode() -> String:
	return GameProfile.mode


static func set_mode(v: String) -> void:
	GameProfile.mode = v


static func pack_id() -> String:
	return GameProfile.pack_id


static func set_pack_id(v: String) -> void:
	GameProfile.pack_id = v


static func challenge_id() -> String:
	return GameProfile.challenge_id


static func set_challenge_id(v: String) -> void:
	GameProfile.challenge_id = v


# --- 设置与难度 ---

static func setting(key: String, def: Variant = null) -> Variant:
	return GameProfile.setting(key, def)


static func set_setting(key: String, v: Variant) -> void:
	GameProfile.set_setting(key, v)


static func reset_settings() -> void:
	GameProfile.reset_settings()


static func difficulty() -> String:
	return GameProfile.difficulty()


static func set_difficulty(d: String) -> void:
	GameProfile.set_difficulty(d)


static func cycle_difficulty() -> String:
	return GameProfile.cycle_difficulty()


static func diff(key: String) -> float:
	return GameProfile.diff(key)


static func register_difficulty(id: String, def: Dictionary) -> void:
	GameProfile.register_difficulty(id, def)


## 难度定义表（原 GameProfile.DIFFICULTIES 静态表，返回原引用只读用）。
static func difficulties() -> Dictionary:
	return GameProfile.DIFFICULTIES


# --- 存档本体 ---

static func data() -> Dictionary:
	return GameProfile.data()


static func load_save() -> void:
	GameProfile.load_save()


## 落盘（原 GameProfile.save）。
static func save_profile() -> void:
	GameProfile.save()


static func reset_all() -> void:
	GameProfile.reset_all()


static func canonical_char_id(char_id: String) -> String:
	return GameProfile.canonical_char_id(char_id)


# --- 角色等级 / XP / 被动 ---

static func xp_for_next(level: int) -> int:
	return GameProfile.xp_for_next(level)


static func get_xp(char_id: String) -> int:
	return GameProfile.get_xp(char_id)


static func get_level(char_id: String) -> int:
	return GameProfile.get_level(char_id)


static func level_progress(char_id: String) -> Vector2i:
	return GameProfile.level_progress(char_id)


static func add_xp(char_id: String, amount: int) -> Dictionary:
	return GameProfile.add_xp(char_id, amount)


static func hp_mult(char_id: String) -> float:
	return GameProfile.hp_mult(char_id)


static func atk_mult(char_id: String) -> float:
	return GameProfile.atk_mult(char_id)


static func has_passive(char_id: String, passive_id: String) -> bool:
	return GameProfile.has_passive(char_id, passive_id)


# --- 武器升级 ---

static func weapon_level(w: String) -> int:
	return GameProfile.weapon_level(w)


static func upgrade_cost(w: String) -> int:
	return GameProfile.upgrade_cost(w)


static func upgrade_weapon(w: String) -> bool:
	return GameProfile.upgrade_weapon(w)


static func weapon_rate_mult(w: String) -> float:
	return GameProfile.weapon_rate_mult(w)


static func weapon_clip_mult(w: String) -> float:
	return GameProfile.weapon_clip_mult(w)


static func weapon_dmg_mult(w: String) -> float:
	return GameProfile.weapon_dmg_mult(w)


static func weapon_maxed(w: String) -> bool:
	return GameProfile.weapon_maxed(w)


static func upgrade_weapons() -> Array:
	return GameProfile.UPGRADE_WEAPONS


static func upgrade_costs() -> Array:
	return GameProfile.UPGRADE_COST


static func upgrade_names() -> Dictionary:
	return GameProfile.UPGRADE_NAMES


static func max_weapon_level() -> int:
	return GameProfile.MAX_WEAPON_LEVEL


static func maxed_tint() -> Color:
	return GameProfile.MAXED_TINT


# --- 图鉴与统计 ---

static func codex_add(kind: String, id: String) -> bool:
	return GameProfile.codex_add(kind, id)


static func codex_has(kind: String, id: String) -> bool:
	return GameProfile.codex_has(kind, id)


static func codex_count(kind: String, id: String) -> int:
	return GameProfile.codex_count(kind, id)


static func stat(key: String) -> float:
	return GameProfile.stat(key)


static func stat_add(key: String, v: float) -> void:
	GameProfile.stat_add(key, v)


static func stat_max(key: String, v: float) -> void:
	GameProfile.stat_max(key, v)


# --- 进度：无尽纪录 / 挑战 / 剧情包 / 教学 ---

static func best_wave() -> int:
	return GameProfile.best_wave()


static func record_wave(w: int) -> bool:
	return GameProfile.record_wave(w)


static func challenge_cleared(id: String) -> bool:
	return GameProfile.challenge_cleared(id)


static func clear_challenge(id: String) -> bool:
	return GameProfile.clear_challenge(id)


static func pack_cleared(id: String) -> bool:
	return GameProfile.pack_cleared(id)


static func clear_pack(id: String) -> bool:
	return GameProfile.clear_pack(id)


static func tutorial_done() -> bool:
	return GameProfile.tutorial_done()


static func set_tutorial_done() -> void:
	GameProfile.set_tutorial_done()


static func reset_tutorial() -> void:
	GameProfile.reset_tutorial()


# --- 评级与周目 ---

static func record_rank(level: int, rank: String, pack: String = "") -> void:
	GameProfile.record_rank(level, rank, pack)


static func best_rank(level: int, pack: String = "") -> String:
	return GameProfile.best_rank(level, pack)


static func calc_rank(time_s: float, kills: int, best_combo: int, hits: int,
		par_time: float) -> Dictionary:
	return GameProfile.calc_rank(time_s, kills, best_combo, hits, par_time)


static func rank_order() -> Array:
	return GameProfile.RANK_ORDER


static func rank_coins() -> Dictionary:
	return GameProfile.RANK_COINS


static func rank_xp() -> Dictionary:
	return GameProfile.RANK_XP


static func ng_plus() -> int:
	return GameProfile.ng_plus()


static func advance_ng_plus() -> int:
	return GameProfile.advance_ng_plus()


static func ng_hp_mult() -> float:
	return GameProfile.ng_hp_mult()


static func ng_reward_mult() -> float:
	return GameProfile.ng_reward_mult()
