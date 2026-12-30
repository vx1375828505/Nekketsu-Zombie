extends Node
# Achievements 单例 (Autoload) — V1.2 成就系统
# 零侵入设计：通过 _process 每 0.5s 轮询游戏状态 + 连接现有信号完成检测，不修改任何玩法脚本。

signal achievement_unlocked(id: String, name: String)

const SaveStore := preload("res://scripts/save_store.gd")
const AchievementRules := preload("res://scripts/achievement_rules.gd")  # 纯规则层：条件评估/增量算术/载荷规范化
const AchievementToastUI := preload("res://scripts/achievement_toast.gd")  # 展示层：Toast UI 构建
const SAVE_PATH := "user://achievements.json"
const SAVE_VERSION := 2  # V2.0 存档 schema 版本号：v1 无 version 字段，v2 增加 version 标记
var save_path: String = SAVE_PATH
const POLL_INTERVAL := 0.5
const ALL_WEAPONS := ["pistol", "machine_gun", "shotgun", "grenade"]
const DRIVE_SECONDS_FOR_VEHICLE_ACH := 30.0  # 载具撞击无法精确轮询，改用“累计驾驶 30 秒”替代指标

# ---- 成就定义（8 个）----
const ACHIEVEMENTS := {
	"first_kill": {"name": "初阵", "desc": "击杀第一只丧尸", "icon": "💀"},
	"hundred_kills": {"name": "百人斩", "desc": "累计击杀 100 只丧尸", "icon": "⚔"},
	"all_weapons": {"name": "武器收藏家", "desc": "使用过全部 4 种武器", "icon": "🔫"},
	"clear_ch1": {"name": "黄昏町制霸", "desc": "通关第一章（第5波）", "icon": "🏆"},
	"flawless": {"name": "无伤过关", "desc": "一波次中不受任何伤害", "icon": "🛡"},
	"special_x10": {"name": "热血魂爆发", "desc": "累计释放必杀 10 次", "icon": "🔥"},
	"capture_x5": {"name": "援护收藏家", "desc": "收服 5 只援护丧尸", "icon": "🤝"},
	"vehicle_squash": {"name": "马路杀手", "desc": "驾驶载具撞击 10 只丧尸", "icon": "🚗"},
	# ---- V3.4 成长和反复玩 ----
	"endless_10": {"name": "撑住了", "desc": "无尽模式撑到第 10 波", "icon": ""},
	"endless_25": {"name": "不死的街道", "desc": "无尽模式撑到第 25 波", "icon": ""},
	"challenge_one": {"name": "挑战者", "desc": "通过任意一个挑战关", "icon": ""},
	"challenge_all": {"name": "全能王", "desc": "通过全部挑战关", "icon": ""},
	"rank_s": {"name": "S 级热血", "desc": "过关评价拿到 S", "icon": ""},
	"level_10": {"name": "老江湖", "desc": "任意角色升到 10 级", "icon": ""},
	"codex_half": {"name": "丧尸研究员", "desc": "图鉴收集过半", "icon": ""},
	"hell_clear": {"name": "地狱归来", "desc": "地狱难度通过任意一关", "icon": ""},
}

var unlocked: Dictionary = {}
var stats: Dictionary = {}

var _poll_timer := 0.0
var _panel: CanvasLayer = null
var _prev_assist_counts := 0
var _prev_wave := 0
var _wave_had_damage := false
var _prev_player_hp: Dictionary = {}
var _prev_session_kills := 0
var _prev_player_grenades: Dictionary = {}
var _bus_poll_queued := false  # CombatBus 事件触发的即时检查合并标记（同帧多事件只查一次）


func _ready() -> void:
	load_save()
	# Autoload 在主场景加载前初始化，延迟一帧再实例化 UI / 连接信号
	call_deferred("_setup_ui")
	call_deferred("_connect_combat_bus")


func _setup_ui() -> void:
	var panel_scene: PackedScene = load("res://scenes/achievement_panel.tscn")
	if panel_scene:
		_panel = panel_scene.instantiate() as CanvasLayer
		get_tree().root.add_child(_panel)


func _process(delta: float) -> void:
	# 累计驾驶载具时长（连续，不依赖 0.5s 轮询节拍）
	for p in get_tree().get_nodes_in_group("players"):
		if p is Player and not p.dead and p.in_vehicle:
			stats["vehicle_drive_time"] = float(stats.get("vehicle_drive_time", 0.0)) + delta
			break
	_poll_timer -= delta
	if _poll_timer <= 0.0:
		_poll_timer = POLL_INTERVAL
		_poll_stats()


# ---- 轮询游戏状态（零侵入）----
# 采集（读 game/players 现场）与状态更新（差值规则在 AchievementRules）分开，
# 执行顺序与拆分前逐条一致；0.5s 轮询兜底 + CombatBus 事件即时触发（见下）。
func _poll_stats() -> void:
	_collect_game_stats()
	var players := get_tree().get_nodes_in_group("players")
	var total_assist := _collect_player_stats(players)
	# 累计收服数：assist_units 会被召唤消耗，用差值累计（召唤使数量下降时不计入）
	var cr := AchievementRules.captures_poll_result(_prev_assist_counts, total_assist, int(stats.get("captures_total", 0)))
	_prev_assist_counts = int(cr["prev_assist_counts"])
	stats["captures_total"] = int(cr["captures_total"])
	_collect_damage_state(players)
	_apply_wave_transition()
	_check_all_achievements()


func _collect_game_stats() -> void:
	var g := _get_game_node()
	if g:
		var kills_val = g.get("kills")
		var wave_val = g.get("wave")
		if kills_val != null:
			var kr := AchievementRules.kills_poll_result(_prev_session_kills, maxi(int(kills_val), 0), int(stats.get("kills_total", 0)))
			_prev_session_kills = int(kr["prev_session_kills"])
			stats["kills_total"] = int(kr["kills_total"])
		stats["current_wave"] = int(wave_val) if wave_val != null else 0


func _collect_player_stats(players: Array) -> int:
	var total_assist := 0
	var weapons: Array = stats.get("weapons_used", [])
	for p in players:
		if p is Player and not p.is_queued_for_deletion():
			total_assist += p.assist_units.size()
			var w: String = p.current_weapon
			if w not in weapons:
				weapons.append(w)
			var key := str(p.get_instance_id())
			var g_now: int = int(p.weapon_ammo.get("grenade", 0))
			if _prev_player_grenades.has(key) and g_now < int(_prev_player_grenades[key]):
				if "grenade" not in weapons:
					weapons.append("grenade")
			_prev_player_grenades[key] = g_now
			# 尽力连接现有 signal（已连则跳过），不修改 player.gd
			if not p.special_used.is_connected(_on_special_used):
				p.special_used.connect(_on_special_used)
	stats["weapons_used"] = weapons
	return total_assist


func _collect_damage_state(players: Array) -> void:
	# 先检测本波是否受到伤害或死亡（防止切波前最后 0.5s 受伤/死亡漏判）
	for p in players:
		if p is Player and not p.is_queued_for_deletion():
			var key := str(p.get_instance_id())
			var hp_now: int = p.hp
			if p.dead:
				_wave_had_damage = true
			elif _prev_player_hp.has(key) and hp_now < int(_prev_player_hp[key]):
				_wave_had_damage = true
			_prev_player_hp[key] = hp_now


func _apply_wave_transition() -> void:
	# 波次推进：仅当波次严格递增且上一波零伤害时解锁“无伤过关”
	var wt := AchievementRules.wave_transition(_prev_wave, int(stats.get("current_wave", 0)), _wave_had_damage)
	if bool(wt["unlock_flawless"]):
		unlock("flawless")
	_prev_wave = int(wt["prev_wave"])
	_wave_had_damage = bool(wt["wave_had_damage"])


# ---- CombatBus 事件即时检查（0.5s 轮询保留兜底）----
# enemy_died/player_died/skill_cast 只触发一次合并后的延迟 _poll_stats：
# 计数仍走 kills/captures 差值规则（重复触发不重复计数），unlock 幂等，
# 解锁时机只会从轮询时刻提前到事件所在帧末，不改阈值/存档/信号。
# 用 call_deferred 避开物理回调中途改场景树（toast 建节点）。
func _connect_combat_bus() -> void:
	var bus := PresentationPort.bus(self)
	if bus == null:
		return
	if bus.has_signal("enemy_died") and not bus.enemy_died.is_connected(_on_bus_enemy_died):
		bus.enemy_died.connect(_on_bus_enemy_died)
	if bus.has_signal("player_died") and not bus.player_died.is_connected(_on_bus_player_died):
		bus.player_died.connect(_on_bus_player_died)
	if bus.has_signal("skill_cast") and not bus.skill_cast.is_connected(_on_bus_skill_cast):
		bus.skill_cast.connect(_on_bus_skill_cast)


func _on_bus_enemy_died(_enemy_kind: String, _enemy_id: String, _pos: Vector2, _hit_kind: String) -> void:
	_queue_bus_poll()


func _on_bus_player_died(_player_index: int, _char_id: String, _pos: Vector2) -> void:
	_queue_bus_poll()


func _on_bus_skill_cast(_player_index: int, _char_id: String, _skill_id: String, _pos: Vector2, _dir: int) -> void:
	_queue_bus_poll()


func _queue_bus_poll() -> void:
	if _bus_poll_queued:
		return
	_bus_poll_queued = true
	call_deferred("_run_bus_poll")


func _run_bus_poll() -> void:
	_bus_poll_queued = false
	_poll_stats()


func _get_game_node() -> Node:
	var cs := get_tree().current_scene
	if cs and cs.get("kills") != null and cs.get("wave") != null:
		return cs
	for c in get_tree().root.get_children():
		if c.get("kills") != null and c.get("wave") != null:
			return c
	return null


func _on_special_used() -> void:
	stats["specials_used"] = int(stats.get("specials_used", 0)) + 1
	_check_all_achievements()


# ---- 成就条件检查 ----
# 应用层只采集外部事实（GameProfile/CharacterData/各 Defs）组装 context，
# 阈值判定与解锁顺序在 AchievementRules.evaluate_unlocks（纯函数）。
func _check_all_achievements() -> void:
	# 先核心成就（与原顺序一致：核心 unlock 先于 V3.4 采集/判定）
	var core_context := {
		"all_weapons": ALL_WEAPONS,
		"drive_seconds_threshold": DRIVE_SECONDS_FOR_VEHICLE_ACH,
		"clear_ch1": GameProfile.mode == "story" and (GameProfile.best_rank(1) != "" or int(stats.get("current_wave", 0)) >= LevelConfig.get_total_waves(1)),
	}
	for aid in AchievementRules.evaluate_core_unlocks(stats, core_context):
		unlock(String(aid))
	var cleared := 0
	for id in ModeDefs.challenge_ids():
		if GameProfile.challenge_cleared(id):
			cleared += 1
	var raw_ranks: Variant = GameProfile.data().get("level_rank", {})
	var ranks: Dictionary = raw_ranks if raw_ranks is Dictionary else {}
	var any_level_10 := false
	var cd := get_node_or_null("/root/CharacterData")
	if cd:
		for cid in cd.CHARACTERS:
			if GameProfile.get_level(String(cid)) >= 10:
				any_level_10 = true
				break
	var got := 0
	var raw_cx: Variant = GameProfile.data().get("codex", {})
	var cx: Dictionary = raw_cx if raw_cx is Dictionary else {}
	for kind in ["zombies", "mutants", "bosses", "weapons", "items"]:
		var book: Variant = cx.get(kind, {})
		if book is Dictionary:
			got += (book as Dictionary).size()
	var context := {
		"best_wave": GameProfile.best_wave(),
		"challenges_cleared": cleared,
		"challenges_total": ModeDefs.challenge_ids().size(),
		"has_rank_s": ranks.values().has("S"),
		"hell_clears": GameProfile.stat("hell_clears"),
		"any_level_10": any_level_10,
		"codex_got": got,
		"codex_total": 5 + EnemyDefs.MUTANTS.size() + 4 + 10 + ItemDefs.ITEMS.size(),
	}
	for aid in AchievementRules.evaluate_v34_unlocks(context):
		unlock(String(aid))


# ---- 解锁 ----
func unlock(id: String) -> void:
	if unlocked.has(id):
		return
	if not ACHIEVEMENTS.has(id):
		return
	unlocked[id] = true
	var nm: String = ACHIEVEMENTS[id].get("name", id)
	achievement_unlocked.emit(id, nm)
	save_save()
	_show_toast(nm)


func is_unlocked(id: String) -> bool:
	return unlocked.has(id)


func get_all() -> Dictionary:
	return ACHIEVEMENTS


func get_unlocked_count() -> int:
	return unlocked.size()


# ---- Toast 提示（UI 构建在 achievement_toast.gd 展示层，此处只委托）----
func _show_toast(name: String) -> void:
	var toast: CanvasLayer = AchievementToastUI.new()
	toast.toast_name = name
	get_tree().root.add_child(toast)


# ---- 本地存档（user:// JSON，V2.0 增加 version 字段，原子写入 + 备份恢复）----
func save_save() -> void:
	SaveStore.write_json_atomic(save_path, AchievementRules.save_payload(unlocked, stats, SAVE_VERSION))


func load_save() -> void:
	unlocked = {}
	stats = AchievementRules.default_stats()
	var need_migrate := false  # 旧档 v1（无 version 字段）需要迁移写回
	var res := SaveStore.read_json_dict(save_path)
	if bool(res["ok"]):
		var norm := AchievementRules.normalize_save_payload(res["data"], SAVE_VERSION)
		unlocked = norm["unlocked"]
		stats = norm["stats"]
		need_migrate = bool(norm["need_migrate"])
		if bool(norm["version_too_new"]):
			push_warning("Achievements: 存档版本 v%d 高于当前 v%d，可能存在兼容性问题" % [int(norm["raw_version"]), SAVE_VERSION])
		if bool(res["recovered"]):
			push_warning("Achievements: recovered save from %s for %s" % [String(res["source"]), save_path])

	# v1 旧档迁移或从备份恢复：原子写回 v2 格式
	if need_migrate or bool(res["recovered"]):
		save_save()


func reset_save() -> void:
	unlocked = {}
	stats = AchievementRules.default_stats()
	_prev_assist_counts = 0
	_prev_wave = 0
	_wave_had_damage = false
	_prev_player_hp.clear()
	_prev_player_grenades.clear()
	_prev_session_kills = 0
	SaveStore.remove_save_files(save_path)
	save_save()


# ---- H 键切换成就面板（Autoload 自身监听，不侵入 game.gd）----
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_H:
			_toggle_panel()


func _toggle_panel() -> void:
	if _panel == null or not is_instance_valid(_panel):
		return
	if _panel.visible:
		_panel.close()
	else:
		_panel.open()
