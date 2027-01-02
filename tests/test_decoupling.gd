extends SceneTree
## 分层解耦回归测试（Z-DECOUPLE 第一阶段）。
## 覆盖：PresentationPort 注入、DomainRules / EconomyRules / AchievementRules
## 纯函数边界、规则层源码契约、CombatBus 14 信号契约。
## 运行：godot --headless --path . --script res://tests/test_decoupling.gd

const Port := preload("res://scripts/presentation_port.gd")
const DR := preload("res://scripts/domain_rules.gd")
const ER := preload("res://scripts/economy_rules.gd")
const AR := preload("res://scripts/achievement_rules.gd")
const PI_ := preload("res://scripts/player_input.gd")
const MR := preload("res://scripts/mode_rules.gd")
const WR := preload("res://scripts/wave_rules.gd")
const PP := preload("res://scripts/profile_port.gd")


class FakeSound:
	extends Node
	var calls: Array = []
	func play(sound_name: String, vol_db: float, pitch_var: float) -> void:
		calls.append(["play", sound_name, vol_db, pitch_var])
	func play_any(prefix: String, count: int, vol_db: float) -> void:
		calls.append(["play_any", prefix, count, vol_db])
	func music(music_name: String) -> void:
		calls.append(["music", music_name])
	func ambient(ambient_name: String) -> void:
		calls.append(["ambient", ambient_name])
	func vibrate(ms: int) -> void:
		calls.append(["vibrate", ms])

const COMBAT_BUS_SIGNALS := [
	"shot_fired", "weapon_switched", "hit_landed", "counter", "boss_enter",
	"boss_charge", "weather_changed", "character_applied", "melee_triggered",
	"skill_cast", "player_hurt", "player_stood_up", "player_died", "enemy_died",
]


func _init() -> void:
	print("== 分层解耦回归测试 ==")
	process_frame.connect(_run, CONNECT_ONE_SHOT)


func _run() -> void:
	_test_presentation_port()
	_test_domain_rules()
	_test_economy_rules()
	_test_achievement_rules()
	_test_source_contract()
	_test_combat_bus_contract()
	_test_phase2()
	_test_phase3()
	print("decoupling ok")
	print("== 分层解耦回归全部通过 ==")
	await preload("res://tests/audio_teardown.gd").drain(self)
	quit(0)


func _test_presentation_port() -> void:
	var host := Node.new()
	root.add_child(host)
	# 不在场景树 / from 无效：端口返回 null，不报错（原直连判空语义）。
	var orphan := Node.new()
	assert(Port.fx(orphan) == null, "不在场景树时端口返回 null")
	assert(Port.bus(orphan) == null, "不在场景树时 bus 返回 null")
	orphan.free()
	assert(Port.fx(null) == null, "from 为 null 时端口返回 null")
	# 注入假节点：战斗代码可脱离展示层单测。
	var fake_fx := Node.new()
	var fake_bus := Node.new()
	Port.set_override_for_test("Fx", fake_fx)
	Port.set_override_for_test("CombatBus", fake_bus)
	assert(Port.fx(host) == fake_fx, "注入后 fx() 返回假节点")
	assert(Port.bus(host) == fake_bus, "注入后 bus() 返回假节点")
	# 注入 null 模拟 Autoload 缺失。
	Port.set_override_for_test("Fx", null)
	assert(Port.fx(host) == null, "注入 null 模拟缺失")
	Port.clear_overrides_for_test()
	assert(Port.bus(host) != fake_bus, "clear 后不再返回注入节点")
	fake_fx.free()
	fake_bus.free()
	host.free()


func _test_domain_rules() -> void:
	var alive := {
		"valid": true, "is_node2d": true, "has_take_damage": true,
		"has_dying": true, "dying": false, "has_hp": true, "hp": 5,
		"is_zombie": true,
	}
	assert(DR.is_alive_hostile_state(alive), "存活丧尸可打")
	for key in ["valid", "is_node2d", "has_take_damage", "is_zombie"]:
		var s := alive.duplicate()
		s[key] = false
		assert(not DR.is_alive_hostile_state(s), "翻假 " + key + " 后不可打")
	var dying := alive.duplicate()
	dying["dying"] = true
	assert(not DR.is_alive_hostile_state(dying), "dying 不可打")
	var dead := alive.duplicate()
	dead["hp"] = 0
	assert(not DR.is_alive_hostile_state(dead), "hp=0 不可打")
	var elite := alive.duplicate()
	elite["is_zombie"] = false
	elite["in_elites"] = true
	assert(DR.is_alive_hostile_state(elite), "精英组同样可打")

	# 刷怪队列：注入确定性 randf / 不打散，验证构成与 RNG 阈值。
	var rolls := [0.1, 0.9, 0.1, 0.9]
	var idx := [0]
	var randf_fn := func() -> float:
		var v: float = rolls[idx[0] % rolls.size()]
		idx[0] += 1
		return v
	var no_shuffle := func(_q: Array) -> void: pass
	var q: Array = DR.build_spawn_queue(
		{"walkers": 2, "runners": 1, "fat": 1, "mutants": {"bomber": 2}},
		1.0, 1.0, "W", "R", "F", randf_fn, no_shuffle)
	assert(q == ["W", "W", "R", "F", "bomber", "bomber"], "基础队列构成不变: %s" % str(q))
	assert(idx[0] == 0, "倍率 1.0 时不耗随机数")

	assert(DR.max_alive(12, false, 99, {}) == 12, "普通波上限")
	assert(DR.max_alive(12, false, 99, {"boss_id": "street_boss"}) == 15, "Boss 波上限 +3")
	assert(DR.max_alive(12, true, 7, {"boss_id": "x"}) == 7, "挑战覆盖优先")
	assert(DR.count_alive_zombies([
		{"is_zombie": true}, {"is_zombie": true, "dying": true},
		{"is_zombie": true, "begging": true}, {"is_zombie": false},
	]) == 1, "存活计数排除 dying/begging/非丧尸")
	assert(is_equal_approx(DR.drop_mult(1.0, true), 1.3), "lucky 掉落倍率")
	assert(is_equal_approx(DR.zombie_toughness_mult("tutorial", 5, 5, 9.0), 1.0), "教学耐打恒 1")
	assert(DR.total_waves("endless", 3, 8) == 1000000, "无尽总波数")
	assert(DR.total_waves("challenge", 3, 8) == 3, "挑战总波数")
	assert(DR.total_waves("story", 3, 8) == 8, "剧情总波数")
	assert(DR.can_trigger_combo(0.0, false, false, false, false, 50.0, 60.0, 1.0, 1.2, 0.3),
		"合体技条件满足")
	assert(not DR.can_trigger_combo(0.0, false, false, false, false, 60.0, 60.0, 1.0, 1.0, 0.3),
		"距离等于阈值不触发（原 < 语义）")
	assert(not DR.can_trigger_combo(1.0, false, false, false, false, 10.0, 60.0, 1.0, 1.0, 0.3),
		"冷却中不触发")


func _test_economy_rules() -> void:
	assert(ER.add_coins_result(10, 100, 5) == {"ok": true, "coins": 15, "total_earned": 105},
		"加金币算术")
	assert(not ER.add_coins_result(10, 100, 0)["ok"], "加 0 不生效（原语义）")
	assert(ER.spend_coins_result(10, 0)["ok"], "扣 0 成功（原语义）")
	assert(not ER.spend_coins_result(10, 11)["ok"], "余额不足扣款失败")
	assert(ER.death_coins(101) == 50 and ER.death_coins(1) == 0, "死亡金币减半取整")
	assert(ER.purchase_gate(0, 999, "skill", true, false)["reason"] == "owned",
		"购买判定顺序：owned 最先")
	assert(ER.purchase_gate(0, 999, "food", false, false)["reason"] == "no_player",
		"购买判定顺序：no_player 次之")
	assert(ER.purchase_gate(10, 999, "food", false, true)["reason"] == "insufficient",
		"购买判定顺序：insufficient 最后")
	assert(ER.purchase_gate(999, 10, "skill", false, false)["ok"], "技能书不需要 player")
	assert(ER.upgrade_gate(999, -1)["reason"] == "invalid_cost", "升级非法价格先于余额")
	assert(ER.is_skill_owned({}, {"mach_kick": true}, "book_mach_kick", {"skill_id": "mach_kick"}),
		"持久化解锁算拥有")
	assert(ER.skill_book_effect("skill_special_fire") == {"special_element": "fire"},
		"技能书效果映射")
	var n1: Dictionary = ER.normalize_specials_payload({"unlocked": ["mach_kick", ""]}, 1)
	assert(n1["unlocked"] == {"mach_kick": true} and n1["need_migrate"], "specials 旧 Array 迁移")
	var n2: Dictionary = ER.normalize_specials_payload(
		{"version": 99, "unlocked": {"a": true, "b": false, "c": 1}}, 1)
	assert(n2["unlocked"] == {"a": true, "c": true} and n2["version_too_new"],
		"specials v99 兼容字段")


func _test_achievement_rules() -> void:
	var ctx := {
		"all_weapons": ["pistol", "machine_gun", "shotgun", "grenade"],
		"drive_seconds_threshold": 30.0, "clear_ch1": true, "best_wave": 25,
		"challenges_cleared": 3, "challenges_total": 3, "has_rank_s": true,
		"hell_clears": 1, "any_level_10": true, "codex_got": 10, "codex_total": 20,
	}
	var stats := {
		"kills_total": 100,
		"weapons_used": ["pistol", "machine_gun", "shotgun", "grenade"],
		"specials_used": 10, "captures_total": 5, "vehicle_drive_time": 30.0,
	}
	assert(AR.evaluate_unlocks(stats, ctx) == [
		"first_kill", "hundred_kills", "all_weapons", "clear_ch1", "special_x10",
		"capture_x5", "vehicle_squash", "endless_10", "endless_25",
		"challenge_one", "challenge_all", "rank_s", "hell_clear", "level_10",
		"codex_half"], "全满足时 15 成就顺序不变")
	var almost := stats.duplicate()
	almost["kills_total"] = 99
	assert(not AR.evaluate_unlocks(almost, ctx).has("hundred_kills"), "99 杀不解锁百杀")
	assert(AR.kills_poll_result(50, 10, 80)["kills_total"] == 90, "击杀轮询重开回退")
	assert(AR.captures_poll_result(5, 3, 7)["captures_total"] == 7, "收服轮询不倒扣")
	assert(AR.wave_transition(1, 2, false)["unlock_flawless"], "无伤推进解锁 flawless")
	assert(not AR.wave_transition(1, 2, true)["unlock_flawless"], "受伤推进不解锁")
	assert(not AR.wave_transition(0, 1, false)["unlock_flawless"], "首波不解锁 flawless")
	var n3: Dictionary = AR.normalize_save_payload({
		"unlocked": {"first_kill": true, "x": 1},
		"stats": {"kills_total": -5, "weapons_used": ["pistol", "pistol", ""]},
	}, 2)
	assert(n3["need_migrate"] and n3["unlocked"] == {"first_kill": true}, "成就 v1 迁移")
	assert(n3["stats"]["kills_total"] == 0 and n3["stats"]["weapons_used"] == ["pistol"],
		"成就坏字段降级/去重")
	assert(AR.save_payload({}, AR.default_stats(), 2)["version"] == 2, "成就载荷版本")


func _test_source_contract() -> void:
	# 规则层不许反向依赖场景/Autoload/存档单例。
	for path in [
		"res://scripts/domain_rules.gd",
		"res://scripts/economy_rules.gd",
		"res://scripts/achievement_rules.gd",
		"res://scripts/mode_rules.gd",
	]:
		var src := FileAccess.get_file_as_string(path)
		assert(src != "", "规则文件可读: " + path)
		for banned in ["get_node(", "\"/root/", "GameProfile.", "preload(\"res://scenes"]:
			assert(not src.contains(banned), "%s 不应包含 %s" % [path, banned])
	# 战斗/应用侧不许再硬编码展示层 Autoload 路径（展示层内部文件除外）。
	for path in [
		"res://scripts/player.gd", "res://scripts/game.gd", "res://scripts/zombie.gd",
		"res://scripts/boss.gd", "res://scripts/elite.gd", "res://scripts/bullet.gd",
		"res://scripts/grenade.gd", "res://scripts/thrown.gd",
		"res://scripts/destructible.gd", "res://scripts/element_defs.gd",
		"res://scripts/weather.gd", "res://scripts/stage_hazard.gd",
		"res://scripts/zombie_mutation.gd", "res://scripts/tutorial_controller.gd",
	]:
		var src := FileAccess.get_file_as_string(path)
		assert(not src.contains("\"/root/Fx\""), path + " 应经 PresentationPort 取 Fx")
		assert(not src.contains("\"/root/CombatBus\""), path + " 应经 PresentationPort 取 CombatBus")


func _test_combat_bus_contract() -> void:
	var bus: Node = load("res://scripts/combat_bus.gd").new()
	var expected := {
		"shot_fired": ["weapon_id", "muzzle_pos", "dir"],
		"weapon_switched": ["weapon_id"],
		"hit_landed": ["pos", "dmg", "melee", "crit", "kill"],
		"counter": ["pos", "attacker", "target"],
		"boss_enter": ["boss_id", "boss_name"],
		"boss_charge": ["pos", "style"],
		"weather_changed": ["weather_id"],
		"character_applied": ["player_index", "char_id", "max_hp", "height_scale"],
		"melee_triggered": ["player_index", "action_kind", "pos", "dir", "dmg"],
		"skill_cast": ["player_index", "char_id", "skill_id", "pos", "dir"],
		"player_hurt": ["player_index", "char_id", "dmg", "hp_left", "max_hp"],
		"player_stood_up": ["player_index", "char_id", "kind"],
		"player_died": ["player_index", "char_id", "pos"],
		"enemy_died": ["enemy_kind", "enemy_id", "pos", "hit_kind"]
	}
	for entry in bus.get_signal_list():
		var key := String(entry["name"])
		if expected.has(key):
			var names: Array = []
			for arg in entry["args"]:
				names.append(String(arg["name"]))
			assert(names == expected[key], "CombatBus ordered parameters: " + key)
	for sig in COMBAT_BUS_SIGNALS:
		assert(bus.has_signal(sig), "CombatBus 14 信号契约: " + sig)
	bus.free()


func _test_phase2() -> void:
	# player 输入适配：动作名映射 p1/p2 原样。
	assert(PI_.action_name(1, "jump") == "jump", "P1 动作名")
	assert(PI_.action_name(2, "jump") == "p2_jump", "P2 动作名")
	assert(PI_.action_name(2, "move_left") == "p2_move_left", "P2 移动动作名")
	# mode 纯规则边界。
	assert(MR.challenge_time_tick({}, 5.0, 1.0)["ended"] == false, "无时限挑战不结束")
	assert(MR.challenge_time_tick({"time_limit": 10.0, "survive": true}, 9.5, 1.0)["win"],
		"生存挑战到时算赢")
	assert(not MR.challenge_kill_target_reached({}, 99), "无击倒目标不达成")
	assert(MR.challenge_kill_target_reached({"kill_target": 10}, 10), "击倒目标达成")
	assert(MR.endless_weather_due(6) and not MR.endless_weather_due(1)
		and not MR.endless_weather_due(5), "无尽换天气波次")
	assert(MR.format_time(125.0) == "2:05", "用时文案")
	# is_crit 归位后原式不变。
	assert(DR.is_crit(6, false, false), "伤害≥6 暴击")
	assert(DR.is_crit(2, true, true), "近战击杀暴击")
	assert(not DR.is_crit(2, false, true), "子弹小伤害击杀不暴击")
	# 音效端口注入转发 + 注入 null no-op。
	var fake := FakeSound.new()
	Port.set_override_for_test("Sound", fake)
	Port.play_sound("hit", -4.0, 0.0)
	Port.play_music("street")
	Port.vibrate(50)
	assert(fake.calls == [["play", "hit", -4.0, 0.0], ["music", "street"], ["vibrate", 50]],
		"音效端口转发假节点: %s" % str(fake.calls))
	Port.set_override_for_test("Sound", null)
	Port.play_sound("hit")
	assert(fake.calls.size() == 3, "注入 null 时音效 no-op 不回落")
	Port.clear_overrides_for_test()
	fake.free()
	# 战斗/应用侧不再直连 SoundKit（settings 曲目控制除外）。
	for path in ["res://scripts/player.gd", "res://scripts/game.gd",
			"res://scripts/zombie.gd", "res://scripts/boss.gd", "res://scripts/fx.gd"]:
		assert(not FileAccess.get_file_as_string(path).contains("SoundKit."),
			path + " 应经 PresentationPort 发音效")


func _test_phase3() -> void:
	# ProfilePort 转发与 GameProfile 一致（mode 静态往返后恢复）。
	var prev_mode := PP.mode()
	PP.set_mode("endless")
	assert(PP.mode() == "endless", "ProfilePort mode 往返")
	PP.set_mode(prev_mode)
	assert(PP.diff("coin") > 0.0, "ProfilePort diff 转发")
	# wave 纯规则存在性与边界（细节由各路自检覆盖）。
	assert(WR.scaled_max_hp(10, 1.5) == 15, "wave 刷怪血量缩放")
	# 生产代码 GameProfile 直连清零（profile_port/game_profile 本体除外）。
	for path in ["res://scripts/game.gd", "res://scripts/player.gd",
			"res://scripts/economy.gd", "res://scripts/achievements.gd",
			"res://scripts/settings_panel.gd", "res://scripts/title.gd"]:
		assert(not FileAccess.get_file_as_string(path).contains("GameProfile."),
			path + " 应经 ProfilePort")
