extends SceneTree
# System audit regression & Muse/Gemini integration contract tests (Z-SYS-01).
# Can run standalone:
#   godot --headless --path . --script res://tests/test_system_audit.gd
# Or invoked from tests/smoke.gd via:
#   load("res://tests/test_system_audit.gd").run_suite(self)

const SaveStore := preload("res://scripts/save_store.gd")
const REAL_FILES := [
	"user://profile.json",
	"user://specials.json",
	"user://achievements.json",
]


func _init() -> void:
	print("== 系统数值与后端复审专项测试 ==")
	process_frame.connect(_run_standalone, CONNECT_ONE_SHOT)


func _run_standalone() -> void:
	run_suite(self)
	print("== 系统复审测试全部通过 ==")
	quit(0)


static func _snapshot_real_files() -> Dictionary:
	var snap: Dictionary = {}
	for path in REAL_FILES:
		if FileAccess.file_exists(path):
			var f := FileAccess.open(path, FileAccess.READ)
			snap[path] = {"exists": true, "bytes": f.get_buffer(f.get_length()) if f else PackedByteArray()}
			if f:
				f.close()
		else:
			snap[path] = {"exists": false, "bytes": PackedByteArray()}
	return snap


static func _restore_real_files(snap: Dictionary) -> void:
	for path in REAL_FILES:
		var prev: Dictionary = snap[path]
		if bool(prev["exists"]):
			var f := FileAccess.open(path, FileAccess.WRITE)
			if f:
				f.store_buffer(prev["bytes"])
				f.close()
		else:
			SaveStore.remove_save_files(path)


static func run_suite(tree: SceneTree) -> void:
	var tmp_dir := "user://_sys_audit_tmp_%d" % Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(tmp_dir)
	var snap := _snapshot_real_files()
	var prev_mode := GameProfile.mode
	var prev_pack_id := LevelConfig.active_pack_id

	_test_mode_defs_endless()
	_test_game_profile_guards(tmp_dir)
	_test_economy_guards_and_books(tree, tmp_dir)
	_test_achievements_fixes(tree, tmp_dir)
	_test_character_and_level_contracts()
	_test_enemy_weapon_element_bus_contracts(tree)

	# 恢复运行态与目录清理
	PackLoader.clear_active_pack()
	if prev_pack_id != "":
		PackLoader.activate_pack(prev_pack_id)
	GameProfile.mode = prev_mode
	GameProfile.set_save_path_for_test("")
	GameProfile.load_save()
	_remove_tmp_dir(tmp_dir)
	_restore_real_files(snap)
	print("system audit ok")


static func _remove_tmp_dir(dir_path: String) -> void:
	var da := DirAccess.open(dir_path)
	if da:
		da.list_dir_begin()
		var fn := da.get_next()
		while fn != "":
			if not da.current_is_dir():
				da.remove(fn)
			fn = da.get_next()
		da.list_dir_end()
	DirAccess.remove_absolute(dir_path)


static func _test_mode_defs_endless() -> void:
	# 第 5 / 15 / 25 / 35 波必须交替出现 zombie_butcher 与 bosozoku_leader
	assert(String(ModeDefs.endless_wave(5).get("elite_id", "")) == "zombie_butcher", "无尽第 5 波应刷 zombie_butcher")
	assert(String(ModeDefs.endless_wave(15).get("elite_id", "")) == "bosozoku_leader", "无尽第 15 波应刷 bosozoku_leader")
	assert(String(ModeDefs.endless_wave(25).get("elite_id", "")) == "zombie_butcher", "无尽第 25 波应刷 zombie_butcher")
	assert(String(ModeDefs.endless_wave(35).get("elite_id", "")) == "bosozoku_leader", "无尽第 35 波应刷 bosozoku_leader")
	# 第 10 / 20 波仍为 Boss
	assert(String(ModeDefs.endless_wave(10).get("boss_id", "")) == "street_boss", "无尽第 10 波应刷 street_boss")
	assert(String(ModeDefs.endless_wave(20).get("boss_id", "")) == "final_boss", "无尽第 20 波应刷 final_boss")
	# 非正波次边界保护
	var w0 := ModeDefs.endless_wave(0)
	assert(int(w0.get("walkers", 0)) >= 4, "endless_wave(0) 钳位至第 1 波")
	assert(ModeDefs.endless_weather(0) == ModeDefs.ENDLESS_WEATHER[0], "endless_weather(0) 安全回退首项天气")
	assert(ModeDefs.endless_weather(-5) == ModeDefs.ENDLESS_WEATHER[0], "endless_weather(-5) 安全回退首项天气")


static func _test_game_profile_guards(tmp_dir: String) -> void:
	GameProfile.set_save_path_for_test(tmp_dir + "/profile.json")
	GameProfile.reset_all()
	assert(GameProfile.upgrade_cost("nonexistent") == -1, "非法武器 upgrade_cost 返回 -1")
	assert(GameProfile.upgrade_cost("grenade") == -1, "不可升级武器 grenade upgrade_cost 返回 -1")
	assert(GameProfile.upgrade_cost("pistol") == GameProfile.UPGRADE_COST[0], "合法武器 pistol 初始升级价正确")
	assert(not GameProfile.upgrade_weapon("nonexistent"), "非法武器 upgrade_weapon 返回 false")

	# calc_rank 除零保护
	var r0 := GameProfile.calc_rank(30.0, 20, 10, 0, 0.0)
	var rn := GameProfile.calc_rank(30.0, 20, 10, 0, -15.0)
	assert(int(r0["points"]) >= 0 and int(r0["points"]) <= 100, "par_time=0 评价不产生 NaN/越界")
	assert(int(rn["points"]) >= 0 and int(rn["points"]) <= 100, "par_time<0 评价不产生 NaN/越界")
	assert(String(r0["rank"]) in GameProfile.RANK_ORDER, "par_time=0 返回合法评级")
	assert(String(rn["rank"]) in GameProfile.RANK_ORDER, "par_time<0 返回合法评级")


static func _test_economy_guards_and_books(tree: SceneTree, tmp_dir: String) -> void:
	GameProfile.set_save_path_for_test(tmp_dir + "/profile_econ.json")
	GameProfile.reset_all()
	var econ_script := load("res://scripts/economy.gd")
	var econ1 = econ_script.new()
	econ1.specials_save_path = tmp_dir + "/specials.json"
	tree.root.add_child(econ1)

	# 负/零金币与负消费保护
	econ1.add_coins(500)
	econ1.add_coins(0)
	econ1.add_coins(-100)
	assert(econ1.coins == 500 and econ1.total_earned == 500, "add_coins 拦截 <=0 金额")
	assert(not econ1.spend_coins(-10) and econ1.coins == 500, "spend_coins 拦截负数金额")

	# 非法武器升级不扣费、get_item 返回空字典
	assert(econ1.get_item("up_nonexistent").is_empty(), "get_item 对非法 up_* 返回空字典")
	assert(not econ1.buy_item("up_nonexistent", null), "buy_item 拒绝非法 up_*")
	assert(econ1.coins == 500, "非法升级不得误扣金币")

	# player == null 购买消耗品不扣费不崩溃
	assert(not econ1.buy_item("onigiri", null), "null 玩家不可购买食物")
	assert(not econ1.buy_item("ammo_mg", null), "null 玩家不可购买弹药")
	assert(not econ1.buy_item("armor_vest", null), "null 玩家不可购买装备")
	assert(econ1.coins == 500, "null 玩家购买失败不得扣费")

	# 持久必杀书：购买 -> reset() -> 再次购买必须被拦截；新实例加载后也必须拦截
	econ1.add_coins(10000)
	var p := load("res://scenes/player.tscn").instantiate() as Player
	tree.root.add_child(p)
	assert(econ1.buy_item("book_mach_kick", p), "首次购买雷鸣踢之书成功")
	assert(econ1.is_skill_owned("book_mach_kick"), "购买后 is_skill_owned 为 true")
	econ1.reset()
	econ1.add_coins(10000)
	assert(econ1.is_skill_owned("book_mach_kick"), "reset 后持久必杀书仍为已拥有")
	assert(not econ1.buy_item("book_mach_kick", p), "reset 后不得重复购买已习得必杀书")
	assert(econ1.coins == 10000, "拦截重购时不得扣费")

	var econ2 = econ_script.new()
	econ2.specials_save_path = tmp_dir + "/specials.json"
	tree.root.add_child(econ2)
	econ2.add_coins(10000)
	assert(econ2.is_skill_owned("book_mach_kick"), "重载存档后 is_skill_owned 为 true")
	assert(not econ2.buy_item("book_mach_kick", p), "重载存档后不得重复购买已习得必杀书")
	assert(econ2.coins == 10000, "重载拦截重购时不得扣费")

	p.queue_free()
	econ1.queue_free()
	econ2.queue_free()


static func _test_achievements_fixes(tree: SceneTree, tmp_dir: String) -> void:
	# 隔离前序冒烟测试可能遗留未释放的 Player 节点（例如 _test_player 留下 dead=true 实例）
	var pre_players: Array[Node] = []
	for existing in tree.get_nodes_in_group("players"):
		pre_players.append(existing)
		existing.remove_from_group("players")

	# 构造只含 kills / wave 属性的轻量 mock game 节点
	var mock_script := GDScript.new()
	mock_script.source_code = "extends Node\nvar kills: int = 0\nvar wave: int = 1\n"
	assert(mock_script.reload() == OK, "mock_game 脚本加载成功")
	var mock_game := Node.new()
	mock_game.set_script(mock_script)
	tree.root.add_child(mock_game)

	var ach_script := load("res://scripts/achievements.gd")
	var ach = ach_script.new()
	ach.save_path = tmp_dir + "/achievements.json"
	tree.root.add_child(ach)
	# 避免 _setup_ui 在测试期挂载多余面板
	ach.reset_save()
	assert(int(ach.stats.get("kills_total", -1)) == 0, "reset_save 重建 kills_total")
	assert(ach.stats.has("weapons_used") and ach.stats.has("vehicle_drive_time"), "reset_save 重建全部默认统计键")

	# 1. 累计击杀跨重开不覆盖清零
	ach.stats["kills_total"] = 95
	mock_game.set("kills", 3)
	mock_game.set("wave", 1)
	ach._poll_stats()
	assert(int(ach.stats["kills_total"]) == 98, "累计击杀按会话增量累加 95+3=98")
	mock_game.set("kills", 0)
	ach._poll_stats()
	assert(int(ach.stats["kills_total"]) == 98, "新局 kills=0 不覆盖历史累计击杀")
	mock_game.set("kills", 2)
	ach._poll_stats()
	assert(int(ach.stats["kills_total"]) == 100 and ach.is_unlocked("hundred_kills"), "再杀 2 只达到 100 解锁 hundred_kills")

	# 2. 手雷投掷统计进入 weapons_used
	var p := load("res://scenes/player.tscn").instantiate() as Player
	tree.root.add_child(p)
	p.weapon_ammo["grenade"] = 3
	ach._poll_stats()
	p.weapon_ammo["grenade"] = 2
	ach._poll_stats()
	assert((ach.stats["weapons_used"] as Array).has("grenade"), "手雷数量减少应计入 weapons_used")

	# 3. flawless 防退波白嫖与死亡漏判
	ach.reset_save()
	p.dead = false
	p.hp = 100
	mock_game.set("wave", 2)
	ach._poll_stats()
	mock_game.set("wave", 1)
	ach._poll_stats()
	assert(not ach.is_unlocked("flawless"), "退波 2->1 不得误解锁 flawless")

	p.dead = true
	p.hp = 0
	mock_game.set("wave", 2)
	ach._poll_stats()
	assert(not ach.is_unlocked("flawless"), "本波死亡切波不得误解锁 flawless")

	ach.reset_save()
	p.dead = false
	p.hp = 100
	mock_game.set("wave", 1)
	ach._poll_stats()
	mock_game.set("wave", 2)
	ach._poll_stats()
	assert(ach.is_unlocked("flawless"), "第 1 波全程无伤升第 2 波应正常解锁 flawless")

	p.queue_free()
	ach.queue_free()
	mock_game.queue_free()
	for existing in pre_players:
		if is_instance_valid(existing):
			existing.add_to_group("players")


static func _test_character_and_level_contracts() -> void:
	var cd_script := load("res://scripts/character_data.gd")
	var chars: Dictionary = cd_script.CHARACTERS
	assert(chars.size() == 11, "11 名可选角色数量契约")
	var valid_skills: Dictionary = {}
	for cid in chars.keys():
		var c: Dictionary = chars[cid]
		assert(float(c.get("hp_mult", 0.0)) > 0.0, "%s hp_mult > 0" % cid)
		assert(float(c.get("atk_mult", 0.0)) > 0.0, "%s atk_mult > 0" % cid)
		assert(float(c.get("speed_mult", 0.0)) > 0.0, "%s speed_mult > 0" % cid)
		assert(float(c.get("jump_mult", 0.0)) > 0.0, "%s jump_mult > 0" % cid)
		assert(float(c.get("height_scale", 1.0)) > 0.0, "%s height_scale > 0" % cid)
		var sk := String(c.get("special_skill", ""))
		assert(sk != "", "%s 含 special_skill" % cid)
		valid_skills[sk] = true
		assert(String(c.get("awakening_name", "")) != "", "%s 含 awakening_name" % cid)
		assert(String(c.get("awakening_style", "")) != "", "%s 含 awakening_style" % cid)

	for alias in GameProfile.CHAR_ID_ALIASES.keys():
		var canon := GameProfile.canonical_char_id(String(alias))
		assert(chars.has(canon), "别名 %s 映射到合法角色 %s" % [alias, canon])

	var econ_script := load("res://scripts/economy.gd")
	for item_id in econ_script.SHOP_ITEMS.keys():
		var it: Dictionary = econ_script.SHOP_ITEMS[item_id]
		if it.has("skill_id"):
			var sid := String(it["skill_id"])
			assert(valid_skills.has(sid), "商店技能书 %s 对应合法角色必杀 %s" % [item_id, sid])

	# 主线 5 关波次契约
	GameProfile.mode = "story"
	PackLoader.clear_active_pack()
	var expected_main_waves := {1: 7, 2: 8, 3: 8, 4: 9, 5: 3}
	for lv in expected_main_waves.keys():
		assert(LevelConfig.get_total_waves(lv) == int(expected_main_waves[lv]), "主线第 %d 关波数契约" % lv)
		for w in range(LevelConfig.get_total_waves(lv)):
			assert(not LevelConfig.get_wave_config(lv, w).is_empty(), "主线 %d-%d 波次非空" % [lv, w + 1])

	# 续章 DLC 3 关波次契约
	assert(PackLoader.activate_pack("chapter2"), "激活 chapter2 剧情包成功")
	var expected_dlc_waves := {1: 6, 2: 6, 3: 5}
	for lv in expected_dlc_waves.keys():
		assert(LevelConfig.get_total_waves(lv) == int(expected_dlc_waves[lv]), "续章第 %d 关波数契约" % lv)
		for w in range(LevelConfig.get_total_waves(lv)):
			assert(not LevelConfig.get_wave_config(lv, w).is_empty(), "续章 %d-%d 波次非空" % [lv, w + 1])
	PackLoader.clear_active_pack()
	GameProfile.mode = "story"


static func _test_enemy_weapon_element_bus_contracts(tree: SceneTree) -> void:
	assert(EnemyDefs.NORMAL_ZOMBIES.size() == 3, "NORMAL_ZOMBIES = 3")
	assert(EnemyDefs.HUMANOID_ZOMBIES.size() == 2, "HUMANOID_ZOMBIES = 2")
	assert(EnemyDefs.MUTANTS.size() == 7, "MUTANTS = 7")
	assert(EnemyDefs.ELITES.size() == 2, "ELITES = 2")
	assert(EnemyDefs.BOSSES.size() == 2, "BOSSES = 2")
	assert(Weapons.WEAPONS.size() == 7, "Weapons.WEAPONS = 7")
	assert(Weapons.MELEE_WEAPONS.size() == 4, "Weapons.MELEE_WEAPONS = 4")
	assert(ElementDefs.ORDER.size() == 7, "ElementDefs.ORDER = 7")

	var bus := tree.root.get_node_or_null("CombatBus")
	var own_bus := false
	if bus == null:
		bus = load("res://scripts/combat_bus.gd").new()
		bus.name = "CombatBus"
		tree.root.add_child(bus)
		own_bus = true
	for sig in ["shot_fired", "weapon_switched", "hit_landed", "counter", "boss_enter", "boss_charge", "weather_changed"]:
		assert(bus.has_signal(sig), "CombatBus 信号契约存在：" + sig)
	if own_bus:
		bus.queue_free()
