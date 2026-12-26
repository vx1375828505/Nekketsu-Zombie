extends Node
# Achievements 单例 (Autoload) — V1.2 成就系统
# 零侵入设计：通过 _process 每 0.5s 轮询游戏状态 + 连接现有信号完成检测，不修改任何玩法脚本。

signal achievement_unlocked(id: String, name: String)

const SaveStore := preload("res://scripts/save_store.gd")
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


func _ready() -> void:
	load_save()
	# Autoload 在主场景加载前初始化，延迟一帧再实例化 UI / 连接信号
	call_deferred("_setup_ui")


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
func _poll_stats() -> void:
	var g := _get_game_node()
	if g:
		var kills_val = g.get("kills")
		var wave_val = g.get("wave")
		if kills_val != null:
			var session_kills := maxi(int(kills_val), 0)
			if session_kills < _prev_session_kills:
				_prev_session_kills = 0
			var delta_kills := session_kills - _prev_session_kills
			_prev_session_kills = session_kills
			if delta_kills > 0:
				stats["kills_total"] = int(stats.get("kills_total", 0)) + delta_kills
			else:
				stats["kills_total"] = maxi(int(stats.get("kills_total", 0)), session_kills)
		stats["current_wave"] = int(wave_val) if wave_val != null else 0

	var players := get_tree().get_nodes_in_group("players")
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

	# 累计收服数：assist_units 会被召唤消耗，用差值累计（召唤使数量下降时不计入）
	var delta_caps := maxi(total_assist - _prev_assist_counts, 0)
	if delta_caps > 0:
		stats["captures_total"] = int(stats.get("captures_total", 0)) + delta_caps
	_prev_assist_counts = total_assist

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

	# 波次推进：仅当波次严格递增且上一波零伤害时解锁“无伤过关”
	var cur_wave := int(stats.get("current_wave", 0))
	if cur_wave != _prev_wave:
		if _prev_wave >= 1 and cur_wave > _prev_wave and not _wave_had_damage:
			unlock("flawless")
		_prev_wave = cur_wave
		_wave_had_damage = false

	_check_all_achievements()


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
func _check_all_achievements() -> void:
	if int(stats.get("kills_total", 0)) >= 1:
		unlock("first_kill")
	if int(stats.get("kills_total", 0)) >= 100:
		unlock("hundred_kills")
	var weapons: Array = stats.get("weapons_used", [])
	var all_have := true
	for w in ALL_WEAPONS:
		if w not in weapons:
			all_have = false
	if all_have:
		unlock("all_weapons")
	if GameProfile.mode == "story" and (GameProfile.best_rank(1) != "" or int(stats.get("current_wave", 0)) >= LevelConfig.get_total_waves(1)):
		unlock("clear_ch1")
	if int(stats.get("specials_used", 0)) >= 10:
		unlock("special_x10")
	if int(stats.get("captures_total", 0)) >= 5:
		unlock("capture_x5")
	if float(stats.get("vehicle_drive_time", 0.0)) >= DRIVE_SECONDS_FOR_VEHICLE_ACH:
		unlock("vehicle_squash")
	_check_v34()


# V3.4：读 GameProfile 长期存档判断
func _check_v34() -> void:
	if GameProfile.best_wave() >= 10:
		unlock("endless_10")
	if GameProfile.best_wave() >= 25:
		unlock("endless_25")
	var cleared := 0
	for id in ModeDefs.challenge_ids():
		if GameProfile.challenge_cleared(id):
			cleared += 1
	if cleared >= 1:
		unlock("challenge_one")
	if cleared >= ModeDefs.challenge_ids().size():
		unlock("challenge_all")
	var raw_ranks: Variant = GameProfile.data().get("level_rank", {})
	var ranks: Dictionary = raw_ranks if raw_ranks is Dictionary else {}
	if ranks.values().has("S"):
		unlock("rank_s")
	if GameProfile.stat("hell_clears") > 0:
		unlock("hell_clear")
	var cd := get_node_or_null("/root/CharacterData")
	if cd:
		for cid in cd.CHARACTERS:
			if GameProfile.get_level(String(cid)) >= 10:
				unlock("level_10")
				break
	var got := 0
	var total := 0
	var raw_cx: Variant = GameProfile.data().get("codex", {})
	var cx: Dictionary = raw_cx if raw_cx is Dictionary else {}
	for kind in ["zombies", "mutants", "bosses", "weapons", "items"]:
		var book: Variant = cx.get(kind, {})
		if book is Dictionary:
			got += (book as Dictionary).size()
	total = 5 + EnemyDefs.MUTANTS.size() + 4 + 10 + ItemDefs.ITEMS.size()
	if got * 2 >= total:
		unlock("codex_half")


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


# ---- Toast 提示（程序化构建，滑入动画，2.5s 后自动消失）----
func _show_toast(name: String) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	get_tree().root.add_child(layer)
	var bg := ColorRect.new()
	bg.color = Color(0.1, 0.1, 0.12, 0.95)
	bg.size = Vector2(380, 56)
	bg.position = Vector2(450, -80)
	layer.add_child(bg)
	var border := ColorRect.new()
	border.color = Color(1, 0.85, 0.2, 1)
	border.size = Vector2(380, 3)
	border.position = Vector2(0, 0)
	bg.add_child(border)
	var label := Label.new()
	label.text = "🏆 成就解锁：" + name
	label.add_theme_font_size_override("font_size", 20)
	label.add_theme_color_override("font_color", Color(1, 0.85, 0.2))
	label.position = Vector2(14, 14)
	label.size = Vector2(352, 30)
	bg.add_child(label)
	var tw := layer.create_tween()
	tw.tween_property(bg, "position:y", 24.0, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(2.1)
	tw.tween_property(bg, "position:y", -80.0, 0.4).set_trans(Tween.TRANS_LINEAR)
	tw.chain().tween_callback(func() -> void:
		if is_instance_valid(layer):
			layer.queue_free())


# ---- 本地存档（user:// JSON，V2.0 增加 version 字段，原子写入 + 备份恢复）----
func save_save() -> void:
	var data := {"version": SAVE_VERSION, "unlocked": unlocked, "stats": stats}
	SaveStore.write_json_atomic(save_path, data)


func load_save() -> void:
	unlocked = {}
	stats = {}
	var need_migrate := false  # 旧档 v1（无 version 字段）需要迁移写回
	var res := SaveStore.read_json_dict(save_path)
	if bool(res["ok"]):
		var parsed: Dictionary = res["data"]
		# ---- V2.0 版本检查与迁移 ----
		var raw_ver: Variant = parsed.get("version", null)
		if not SaveStore.is_number(raw_ver) or int(raw_ver) < 1:
			need_migrate = true
		else:
			var ver: int = int(raw_ver)
			if ver > SAVE_VERSION:
				push_warning("Achievements: 存档版本 v%d 高于当前 v%d，可能存在兼容性问题" % [ver, SAVE_VERSION])

		# 仅提取合法类型字段（坏字段降级为空/默认值，不崩溃）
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
				stats[int_key] = maxi(int(iv), 0) if SaveStore.is_number(iv) else 0
			var dv: Variant = st_in.get("vehicle_drive_time", 0.0)
			stats["vehicle_drive_time"] = maxf(float(dv), 0.0) if SaveStore.is_number(dv) else 0.0
			var wv: Variant = st_in.get("weapons_used", [])
			var clean_weapons: Array = []
			if wv is Array:
				for item in (wv as Array):
					if item is String and String(item) != "" and not clean_weapons.has(String(item)):
						clean_weapons.append(String(item))
			stats["weapons_used"] = clean_weapons

		if bool(res["recovered"]):
			push_warning("Achievements: recovered save from %s for %s" % [String(res["source"]), save_path])

	# 填充默认值
	if not stats.has("kills_total"):
		stats["kills_total"] = 0
	if not stats.has("current_wave"):
		stats["current_wave"] = 0
	if not stats.has("specials_used"):
		stats["specials_used"] = 0
	if not stats.has("captures_total"):
		stats["captures_total"] = 0
	if not stats.has("vehicle_drive_time"):
		stats["vehicle_drive_time"] = 0.0
	if not stats.has("weapons_used"):
		stats["weapons_used"] = []

	# v1 旧档迁移或从备份恢复：原子写回 v2 格式
	if need_migrate or bool(res["recovered"]):
		save_save()


func reset_save() -> void:
	unlocked = {}
	stats = {
		"kills_total": 0,
		"current_wave": 0,
		"specials_used": 0,
		"captures_total": 0,
		"vehicle_drive_time": 0.0,
		"weapons_used": [],
	}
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
