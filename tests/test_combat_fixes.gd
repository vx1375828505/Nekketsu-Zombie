extends SceneTree
# Round-2 shared combat P0/P1 & CombatBus additive-signal regression suite.
# Run standalone:
#   godot --headless --path . --script res://tests/test_combat_fixes.gd
# Or invoked from tests/smoke.gd via:
#   load("res://tests/test_combat_fixes.gd").run_suite(self)

const SaveStore := preload("res://scripts/save_store.gd")
const REAL_FILES := [
	"user://profile.json",
	"user://specials.json",
	"user://achievements.json",
]


func _init() -> void:
	print("== 第二轮战斗后端修复回归测试 ==")
	process_frame.connect(_run_standalone, CONNECT_ONE_SHOT)


func _run_standalone() -> void:
	run_suite(self)
	print("== 战斗后端修复回归全部通过 ==")
	await preload("res://tests/audio_teardown.gd").drain(self)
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


static func _stash_group(tree: SceneTree, gname: String) -> Array[Node]:
	var saved: Array[Node] = []
	for n in tree.get_nodes_in_group(gname):
		saved.append(n)
		n.remove_from_group(gname)
	return saved


static func _restore_group(gname: String, saved: Array[Node]) -> void:
	for n in saved:
		if is_instance_valid(n):
			n.add_to_group(gname)


static func run_suite(tree: SceneTree) -> void:
	var tmp_dir := "user://_combat_fixes_tmp_%d" % Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(tmp_dir)
	var snap := _snapshot_real_files()
	var prev_mode := GameProfile.mode
	var prev_players := _stash_group(tree, "players")
	var prev_zombies := _stash_group(tree, "zombies")
	var prev_elites := _stash_group(tree, "elites")
	var prev_bosses := _stash_group(tree, "boss")

	GameProfile.set_save_path_for_test(tmp_dir + "/profile.json")
	GameProfile.reset_all()
	GameProfile.mode = "story"

	# 在 --script 模式下挂载临时 CombatBus / CharacterData / Economy（如果未存在）
	var renamed: Array = []
	var created: Array[Node] = []
	for entry in [
		["CombatBus", "res://scripts/combat_bus.gd"],
		["CharacterData", "res://scripts/character_data.gd"],
		["Economy", "res://scripts/economy.gd"],
	]:
		var ename: String = entry[0]
		var old := tree.root.get_node_or_null(ename)
		if old != null:
			old.name = ename + "_cf_old_%d" % old.get_instance_id()
			renamed.append([old, ename])
		var inst: Node = load(entry[1]).new()
		inst.name = ename
		if ename == "Economy":
			inst.specials_save_path = tmp_dir + "/specials.json"
		tree.root.add_child(inst)
		created.append(inst)

	var bus: Node = tree.root.get_node("CombatBus")
	var cd: Node = tree.root.get_node("CharacterData")
	var econ: Node = tree.root.get_node("Economy")

	_test_p0_1_target_and_vehicle(tree)
	_test_p0_2_dynamic_max_hp_and_heal(tree)
	_test_p0_3_boss_phase_summon_and_defs(tree)
	_test_p0_5_weather_skills_and_scaling(tree)
	_test_p1_enemy_and_elite_fixes(tree)
	_test_p1_torpedo_bag_reset_and_events(tree, bus, cd, econ)
	_test_p1_dlc_rank_tutorial_vehicle_hazard(tree, tmp_dir)
	_test_game_runtime_behavior(tree, bus, econ)
	_test_p2_and_game_source_contracts()

	for c in created:
		if is_instance_valid(c):
			tree.root.remove_child(c)
			c.free()
	for r in renamed:
		var old_n: Node = r[0]
		if is_instance_valid(old_n):
			old_n.name = String(r[1])

	_restore_group("boss", prev_bosses)
	_restore_group("elites", prev_elites)
	_restore_group("zombies", prev_zombies)
	_restore_group("players", prev_players)
	GameProfile.mode = prev_mode
	GameProfile.set_save_path_for_test("")
	GameProfile.load_save()
	_remove_tmp_dir(tmp_dir)
	_restore_real_files(snap)
	print("combat fixes ok")


static func _drop_node(n: Node) -> void:
	if n != null and is_instance_valid(n):
		if n.get_parent() != null:
			n.get_parent().remove_child(n)
		n.queue_free()


static func _test_p0_1_target_and_vehicle(tree: SceneTree) -> void:
	var p := load("res://scenes/player.tscn").instantiate() as Player
	tree.root.add_child(p)
	p.global_position = Vector2(200, 490)
	p.facing = 1

	var e: Node = load("res://scenes/elite.tscn").instantiate()
	e.elite_id = "bosozoku_leader"
	tree.root.add_child(e)
	e.global_position = Vector2(228, 490)
	e.hp = 60
	e.max_hp = 60

	# _enemy_close_in_front 识别存活敌人，跳过 dying 敌人
	assert(p._enemy_close_in_front(), "前方存活精英应触发贴脸判断")
	e.dying = true
	assert(not p._enemy_close_in_front(), "dying 敌人不得触发贴脸判断")
	e.dying = false

	# _bot_find_nearest_zombie 可识别精英并跳过 dying
	assert(p._bot_find_nearest_zombie() == e, "_bot_find_nearest_zombie 应返回存活精英")
	e.dying = true
	assert(p._bot_find_nearest_zombie() == null, "_bot_find_nearest_zombie 应跳过 dying 精英")
	e.dying = false

	# _blood_spray 可命中 Boss
	var b: Node = load("res://scenes/boss.tscn").instantiate()
	tree.root.add_child(b)
	b.global_position = Vector2(260, 490)
	var b_hp_before: int = b.hp
	p._blood_spray()
	assert(b.hp < b_hp_before, "半尸化血喷应能伤害 Boss")

	# Vehicle._destroy 可命中精英并跳过 dying 敌人
	var v: Node = load("res://scenes/vehicle.tscn").instantiate()
	tree.root.add_child(v)
	v.global_position = Vector2(228, 490)
	var e_hp_before: int = e.hp
	var b_dying: bool = bool(b.dying)
	b.dying = true
	var b_hp_after_spray: int = b.hp
	v._destroy()
	assert(e.hp < e_hp_before, "载具自爆应伤害爆炸范围内精英")
	assert(b.hp == b_hp_after_spray, "载具自爆应跳过 dying 敌人")
	b.dying = b_dying

	_drop_node(v)
	_drop_node(b)
	_drop_node(e)
	_drop_node(p)


static func _test_p0_2_dynamic_max_hp_and_heal(tree: SceneTree) -> void:
	var p := load("res://scenes/player.tscn").instantiate() as Player
	tree.root.add_child(p)
	p.apply_character("tank")
	assert(p.get_max_hp() == 140 and p.max_hp == 140 and p.hp == 140, "tank 初始上限应为 140")
	p.hp = 130
	p.heal(25)
	assert(p.hp == 140, "tank 130+25 回血应封顶 140 而非倒扣 100")

	p.apply_character("kid")
	assert(p.get_max_hp() == 65 and p.max_hp == 65 and p.hp == 65, "kid 初始上限应为 65")
	p.hp = 50
	p.heal(60)
	assert(p.hp == 65, "kid 50+60 回血应封顶 65")

	p.hp = 0
	p.dead = true
	p.heal(20)
	assert(p.hp == 0, "死亡状态 heal 不得回血")
	_drop_node(p)


static func _test_p0_3_boss_phase_summon_and_defs(tree: SceneTree) -> void:
	# EnemyDefs 阶段攻击表应包含 high_kick / throw
	for bid in ["street_boss", "final_boss"]:
		var bdef: Dictionary = EnemyDefs.get_boss_def(bid)
		var all_atks: Array = []
		for ph in bdef.get("phases", []):
			all_atks.append_array(ph.get("attacks", []))
		assert(all_atks.has("high_kick") and all_atks.has("throw"), "%s 招式表应接入 high_kick 与 throw" % bid)

	var holder := Node2D.new()
	tree.root.add_child(holder)
	var b: Node = load("res://scenes/boss.tscn").instantiate()
	b.boss_id = "street_boss"
	holder.add_child(b)
	b.global_position = Vector2(500, 420)
	assert(is_equal_approx(b.POSE_DURATION, 1.5), "保留 POSE_DURATION == 1.5 冒烟契约")
	assert(is_equal_approx(b._weak_point_stun_duration, 3.0), "弱点硬直应读取配置 3.0s")

	# 阶段单调递增，吸血回满不得倒退
	b.current_phase = 2
	b.hp = b.max_hp
	b._check_phase()
	assert(b.current_phase == 2, "Boss 阶段不得从 2 倒退回 1")

	# hp_changed 发出非负 hp
	var emitted_hps: Array[int] = []
	b.hp_changed.connect(func(cur: int, _mx: int) -> void: emitted_hps.append(cur))
	b.take_damage(9999, false)
	assert(b.hp == 0 and emitted_hps.size() >= 1 and emitted_hps[-1] == 0, "Boss 致死受击 hp_changed 应先钳位至 0")

	# _do_summon 使用 phase summon_count 并加入 zombies 组
	var b2: Node = load("res://scenes/boss.tscn").instantiate()
	b2.boss_id = "street_boss"
	holder.add_child(b2)
	b2.global_position = Vector2(500, 420)
	b2.current_phase = 2
	b2._phase_def = EnemyDefs.get_boss_def("street_boss")["phases"][1]
	var z_before := tree.get_nodes_in_group("zombies").size()
	b2._do_summon()
	var z_after := tree.get_nodes_in_group("zombies").size()
	assert(z_after - z_before == 3, "street_boss 阶段 2 应召唤 3 只小怪并全部加入 zombies 组（实际 +%d）" % (z_after - z_before))

	# 未命中 roll 也要设短冷却，避免 60Hz 重骰
	var p := load("res://scenes/player.tscn").instantiate() as Player
	holder.add_child(p)
	p.global_position = Vector2(600, 420)
	b2.player = p
	b2.attack_cooldown = 0.0
	b2._phase_def = {"attacks": []}
	b2._decide_attack()
	assert(b2.attack_cooldown >= 0.35, "Boss 未命中攻击决策时应设置 >= 0.35s 冷却")

	_drop_node(holder)


static func _test_p0_5_weather_skills_and_scaling(tree: SceneTree) -> void:
	var sc_script := GDScript.new()
	sc_script.source_code = "extends Node2D\nvar weather: Node = null\n"
	assert(sc_script.reload() == OK, "mock_scene 脚本加载成功")
	var sc := Node2D.new()
	sc.set_script(sc_script)
	tree.root.add_child(sc)

	var w := Weather.new()
	w.name = "Weather"
	sc.add_child(w)
	sc.set("weather", w)
	w.set_weather("storm")

	var p := load("res://scenes/player.tscn").instantiate() as Player
	sc.add_child(p)
	p.apply_character("pompadour")
	p.global_position = Vector2(300, 490)
	p.facing = 1

	var we := p._current_weather_and_element()
	assert(String(we[0]) == "storm" and String(we[1]) == "thunder", "_current_weather_and_element 应读到 storm/thunder，实际 %s" % str(we))

	var b_storm: Node = load("res://scenes/boss.tscn").instantiate()
	sc.add_child(b_storm)
	b_storm.global_position = Vector2(350, 490)
	b_storm.depth_y = 0.0
	b_storm._block_state = "idle"
	b_storm._block_cooldown = 99.0
	p.depth_y = -46.0
	p.skill_cd[0] = 0.0
	var hp_storm_before: int = b_storm.hp
	assert(p.cast_skill(0), "cast_skill(0) 释放成功")
	var dmg_storm: int = hp_storm_before - int(b_storm.hp)
	assert(dmg_storm > 0, "上挑应凭精英/Boss 纵深容差命中 depth_y=-46 时的 Boss")
	_drop_node(b_storm)

	w.set_weather("clear")
	var b_clear: Node = load("res://scenes/boss.tscn").instantiate()
	sc.add_child(b_clear)
	b_clear.global_position = Vector2(350, 490)
	b_clear.depth_y = 0.0
	b_clear._block_state = "idle"
	b_clear._block_cooldown = 99.0
	p.depth_y = 0.0
	p.skill_cd[0] = 0.0
	var hp_clear_before: int = b_clear.hp
	p.cast_skill(0)
	var dmg_clear: int = hp_clear_before - int(b_clear.hp)
	assert(dmg_storm > dmg_clear, "雷暴天气上挑伤害(%d)应高于晴天(%d)" % [dmg_storm, dmg_clear])

	# 攻击倍率（fighter 1.3 × chili_rice 1.5）应放大主动技能伤害
	b_clear.hp = b_clear.max_hp
	b_clear._block_state = "idle"
	b_clear._block_cooldown = 99.0
	p.apply_character("fighter")
	p.add_buff("chili_rice", 10.0)
	p.skill_cd[0] = 0.0
	var hp_buff_before: int = b_clear.hp
	p.cast_skill(0)
	var dmg_buff: int = hp_buff_before - int(b_clear.hp)
	assert(dmg_buff > dmg_clear, "角色攻击与辣椒饭加成应放大主动技能伤害 (%d > %d)" % [dmg_buff, dmg_clear])

	_drop_node(sc)


static func _test_p1_enemy_and_elite_fixes(tree: SceneTree) -> void:
	# zombie.gd setup 读取 def["damage"]
	var z := load("res://scenes/zombie.tscn").instantiate() as Zombie
	tree.root.add_child(z)
	z.setup(Zombie.Type.FAT, null)
	assert(z.contact_damage == 15, "FAT 接触伤害应读取 15")
	z.setup(Zombie.Type.DELINQUENT, null)
	assert(z.contact_damage == 12, "DELINQUENT 接触伤害应读取 12")
	z.setup(Zombie.Type.BOSOZOKU, null)
	assert(z.contact_damage == 18, "BOSOZOKU 接触伤害应读取 18")
	_drop_node(z)

	# elite.gd 独立 duplicate 碰撞形状
	var e1: Node = load("res://scenes/elite.tscn").instantiate()
	e1.elite_id = "bosozoku_leader"
	tree.root.add_child(e1)
	var e2: Node = load("res://scenes/elite.tscn").instantiate()
	e2.elite_id = "zombie_butcher"
	tree.root.add_child(e2)
	var s1 := (e1.get_node("CollisionShape2D") as CollisionShape2D).shape as RectangleShape2D
	var s2 := (e2.get_node("CollisionShape2D") as CollisionShape2D).shape as RectangleShape2D
	assert(s1 != s2 and s1.size == Vector2(30, 50) and s2.size == Vector2(40, 56), "多个精英碰撞形状必须独立，不得互相覆盖")
	_drop_node(e1)
	_drop_node(e2)


static func _test_p1_torpedo_bag_reset_and_events(tree: SceneTree, bus: Node, _cd: Node, econ: Node) -> void:
	var events: Dictionary = {}
	var rec := func(sig: String, args: Array) -> void:
		if not events.has(sig):
			events[sig] = []
		events[sig].append(args)
	for sname in ["character_applied", "melee_triggered", "skill_cast", "player_hurt", "player_stood_up", "player_died", "enemy_died"]:
		assert(bus.has_signal(sname), "CombatBus 必须具备新增信号 %s" % sname)
	bus.character_applied.connect(func(pi, cid, mhp, hs): rec.call("character_applied", [pi, cid, mhp, hs]))
	bus.melee_triggered.connect(func(pi, ak, pos, dir, dmg): rec.call("melee_triggered", [pi, ak, pos, dir, dmg]))
	bus.skill_cast.connect(func(pi, cid, sid, pos, dir): rec.call("skill_cast", [pi, cid, sid, pos, dir]))
	bus.player_hurt.connect(func(pi, cid, dmg, left, mhp): rec.call("player_hurt", [pi, cid, dmg, left, mhp]))
	bus.player_stood_up.connect(func(pi, cid, kind): rec.call("player_stood_up", [pi, cid, kind]))
	bus.player_died.connect(func(pi, cid, pos): rec.call("player_died", [pi, cid, pos]))
	bus.enemy_died.connect(func(ek, eid, pos, hk): rec.call("enemy_died", [ek, eid, pos, hk]))

	var p := load("res://scenes/player.tscn").instantiate() as Player
	tree.root.add_child(p)
	p.global_position = Vector2(100, 490)
	p.facing = 1

	# character_applied 归一化别名
	events.clear()
	p.apply_character("kunio")
	assert(p.character_id == "pompadour", "apply_character 应归一化历史别名 kunio -> pompadour")
	assert(events.get("character_applied", []).size() == 1 and events["character_applied"][0][1] == "pompadour", "应发射归一化 character_applied 事件")

	# equip_melee_weapon 收枪发 weapon_changed("fist")
	var w_emits: Array[String] = []
	p.weapon_changed.connect(func(w: String) -> void: w_emits.append(w))
	p.gun_drawn = true
	p.equip_melee_weapon("iron_pipe")
	assert(w_emits.has("fist"), "equip_melee_weapon 自动收枪时应发出 weapon_changed('fist')")

	# melee_triggered 事件
	p.equipped_melee_weapon = ""
	p.charge_time = 0.0
	events.clear()
	p._resolve_melee()
	assert(events.get("melee_triggered", []).size() == 1 and events["melee_triggered"][0][1] == "punch_1", "徒手第 1 拳应发射 melee_triggered('punch_1')")

	# human_torpedo 伤害读取 thunder_crow (10) × special_damage_mult (1.5) 并命中 160px 走廊敌人一次
	p.apply_character("thunder_crow")
	econ.unlock_special("human_torpedo")
	econ.special_damage_mult = 1.5
	var z_far := load("res://scenes/zombie.tscn").instantiate() as Zombie
	tree.root.add_child(z_far)
	z_far.add_to_group("zombies")
	z_far.setup(Zombie.Type.WALKER, null)
	z_far.max_hp = 50
	z_far.hp = 50
	z_far.global_position = Vector2(260, 490)
	events.clear()
	assert(p._try_release_personal_special(), "thunder_crow 专属必杀应成功释放")
	assert(z_far.hp == 35, "human_torpedo 应命中前方 160px 敌人并造成 10×1.5=15 伤害，实际剩余 %d" % z_far.hp)
	assert(events.get("skill_cast", []).size() == 1 and events["skill_cast"][0][2] == "human_torpedo", "应发射 skill_cast('human_torpedo')")
	_drop_node(z_far)

	# energy_drink 入包规则：未满气直接喝，满血满气存包
	p.bag.clear()
	p.hp = p.get_max_hp()
	p.energy = 10.0
	p.pick_item("energy_drink")
	assert(p.bag.is_empty() and p.energy > 10.0, "未满气拾取 energy_drink 应直接使用")
	p.energy = Player.MAX_ENERGY
	p.pick_item("energy_drink")
	assert(p.bag.size() == 1 and p.bag[0] == "energy_drink", "满血满气拾取 energy_drink 应允许存包")

	# Player.reset() 清理 14 项残余状态并触发 items_changed
	p.carry_item = "basketball"
	p.active_element = "fire"
	p.element_time = 5.0
	p.super_armor_time = 4.0
	p.shadow_cloak_time = 3.0
	p._cloak_fx_t = 0.08
	p.depth_y = -20.0
	p.touch_depth_axis = 0.8
	p.skill_cd.assign([1.0, 2.0, 3.0])
	p._skill_prev_keys.assign([true, true, true])
	p.gun_locked = true
	p.melee_finisher = true
	p.hits_taken = 7
	p.second_wind_used = true
	var ic_count := [0]
	p.items_changed.connect(func() -> void: ic_count[0] += 1)
	p.reset()
	assert(p.carry_item == "" and p.active_element == "" and p.element_time == 0.0, "reset 清理携带物与元素")
	assert(p.super_armor_time == 0.0 and p.shadow_cloak_time == 0.0 and p._cloak_fx_t == 0.0, "reset 清理霸体与暗影斗篷")
	assert(p.depth_y == 0.0 and p.touch_depth_axis == 0.0, "reset 清理 2.5D 纵深状态")
	assert(p.skill_cd[0] == 0.0 and p.skill_cd[1] == 0.0 and p.skill_cd[2] == 0.0, "reset 清理主动技冷却")
	assert(not p._skill_prev_keys[0] and not p.gun_locked and not p.melee_finisher and p.hits_taken == 0 and not p.second_wind_used, "reset 清理按键沿/禁枪/终结技/统计/不死身")
	assert(ic_count[0] >= 1, "reset 应发射 items_changed")

	# player_hurt / player_stood_up / player_died / enemy_died 事件
	events.clear()
	p.apply_character("pompadour")
	p.invincible = false
	p.take_damage(10)
	assert(events.get("player_hurt", []).size() == 1 and events["player_hurt"][0][2] == 10, "player_hurt 应记录实扣伤害 10")
	p.invincible = false
	p.energy = 50.0
	p.can_stand_up = true
	p.take_damage(200)
	assert(events.get("player_stood_up", []).size() == 1 and events["player_stood_up"][0][2] == "guts", "根性起身应发射 player_stood_up('guts')")
	p.invincible = false
	p.standing_up = false
	p.energy = 0.0
	p.take_damage(200)
	assert(p.dead and events.get("player_died", []).size() == 1, "阵亡应发射 player_died")

	var zd := load("res://scenes/zombie.tscn").instantiate() as Zombie
	tree.root.add_child(zd)
	zd.setup(Zombie.Type.WALKER, null)
	zd.take_damage(99, true)
	var bd: Node = load("res://scenes/boss.tscn").instantiate()
	bd.boss_id = "street_boss"
	tree.root.add_child(bd)
	bd.last_hit_kind = "explosion"
	bd.take_damage(9999, false)
	assert(bd.last_hit_kind == "bullet", "Boss take_damage 后应重置 last_hit_kind 为 bullet")
	var ed: Node = load("res://scenes/elite.tscn").instantiate()
	ed.elite_id = "cadre"
	tree.root.add_child(ed)
	ed.last_hit_kind = "electric"
	ed.take_damage(9999, false)
	assert(ed.last_hit_kind == "bullet", "Elite take_damage 后应重置 last_hit_kind 为 bullet")
	var ed_melee: Node = load("res://scenes/elite.tscn").instantiate()
	ed_melee.elite_id = "butcher"
	tree.root.add_child(ed_melee)
	ed_melee.take_damage(9999, true)
	var enemy_deaths: Array = events.get("enemy_died", [])
	assert(enemy_deaths.size() >= 4, "丧尸/Boss/精英阵亡均应发射 enemy_died")
	var boss_hit_kind: String = ""
	var elite_electric_kind: String = ""
	var elite_melee_kind: String = ""
	for row_var in enemy_deaths:
		var row: Array = row_var
		if row[0] == "boss" and row[1] == "street_boss":
			boss_hit_kind = String(row[3])
		elif row[0] == "elite" and row[1] == "cadre":
			elite_electric_kind = String(row[3])
		elif row[0] == "elite" and row[1] == "butcher":
			elite_melee_kind = String(row[3])
	assert(boss_hit_kind == "explosion", "Boss 爆炸击杀应保留 last_hit_kind='explosion'，实际 '%s'" % boss_hit_kind)
	assert(elite_electric_kind == "electric", "精英电击击杀应保留 last_hit_kind='electric'，实际 '%s'" % elite_electric_kind)
	assert(elite_melee_kind == "melee", "精英近战击杀应发射 hit_kind='melee'，实际 '%s'" % elite_melee_kind)
	_drop_node(zd)
	_drop_node(bd)
	_drop_node(ed)
	_drop_node(ed_melee)
	_drop_node(p)


static func _test_p1_dlc_rank_tutorial_vehicle_hazard(tree: SceneTree, tmp_dir: String) -> void:
	# DLC record_rank / best_rank 命名空间隔离
	GameProfile.set_save_path_for_test(tmp_dir + "/profile_rank.json")
	GameProfile.reset_all()
	GameProfile.record_rank(1, "B", "")
	GameProfile.record_rank(1, "S", "chapter2")
	GameProfile.record_rank(1, "INVALID", "")
	assert(GameProfile.best_rank(1) == "B", "主线 1 关评级应保持 B")
	assert(GameProfile.best_rank(1, "chapter2") == "S", "续章 DLC 1 关评级应独立为 S")

	# TutorialController 35% 保护血线（使用 tank 140 HP -> 49）
	var p := load("res://scenes/player.tscn").instantiate() as Player
	tree.root.add_child(p)
	p.apply_character("tank")
	var tc := TutorialController.new()
	tree.root.add_child(tc)
	tc._player = p
	tc._done = false
	p.hp = 1
	tc._process(0.016)
	assert(p.hp == 49, "教学关 tank(140) 百分之35 保护下限应为 49，实际 %d" % p.hp)
	_drop_node(tc)

	# Vehicle 摇杆小幅转向 + 下蹲防抖
	var v: Node = load("res://scenes/vehicle.tscn").instantiate()
	tree.root.add_child(v)
	v.enter(p)
	assert(v._enter_grace > 0.0, "上车应开启防抖保护窗口")
	v.exit()
	_drop_node(v)
	_drop_node(p)

	# StageHazard take_damage(2) 一次引爆油桶
	var hz := StageHazard.new()
	hz.setup("barrel", 300.0, 490.0)
	tree.root.add_child(hz)
	hz.take_damage(2)
	assert(hz._triggered, "油桶受 2 点伤害应立即引爆")
	_drop_node(hz)


static func _test_game_runtime_behavior(tree: SceneTree, bus: Node, econ: Node) -> void:
	# 1. 运行时实例化 game.gd 轻量子类（跳过 _ready/_process），实测濒死过滤与禁枪拾取行为
	var harness_gd := GDScript.new()
	harness_gd.source_code = "extends \"res://scripts/game.gd\"\nfunc _ready() -> void:\n\tpass\nfunc _process(_delta: float) -> void:\n\tpass\nfunc _physics_process(_delta: float) -> void:\n\tpass\nfunc _unhandled_input(_event: InputEvent) -> void:\n\tpass\n"
	assert(harness_gd.reload() == OK, "game.gd 测试子类应能编译加载")
	var g: Node2D = harness_gd.new()
	var hud_gd := GDScript.new()
	hud_gd.source_code = "extends CanvasLayer\nvar last_score: int = -1\nfunc set_score(s: int) -> void:\n\tlast_score = s\n"
	assert(hud_gd.reload() == OK, "MockHud 应能编译加载")
	var mock_hud: CanvasLayer = hud_gd.new()
	mock_hud.name = "HUD"
	g.add_child(mock_hud)
	var p1 := load("res://scenes/player.tscn").instantiate() as Player
	p1.name = "Player"
	g.add_child(p1)
	var p2 := load("res://scenes/player.tscn").instantiate() as Player
	p2.name = "Player2"
	p2.is_bot = true
	p2.dead = true
	g.add_child(p2)
	for child_name in ["Zombies", "Bullets"]:
		var holder := Node2D.new()
		holder.name = child_name
		g.add_child(holder)
	var dummy_vehicle := CharacterBody2D.new()
	dummy_vehicle.name = "Vehicle"
	g.add_child(dummy_vehicle)
	tree.root.add_child(g)
	g.set("player", p1)
	g.set("player2", p2)
	g.set("hud", mock_hud)

	# 1a. _damage_all_enemies 跳过 dying Boss，仅伤害存活敌人并只计一次分
	var z_alive := load("res://scenes/zombie.tscn").instantiate() as Zombie
	tree.root.add_child(z_alive)
	z_alive.setup(Zombie.Type.WALKER, p1)
	z_alive.add_to_group("zombies")
	z_alive.hp = 50
	z_alive.max_hp = 50
	z_alive.global_position = Vector2(260, 490)
	var b_dying: Node = load("res://scenes/boss.tscn").instantiate()
	b_dying.boss_id = "street_boss"
	tree.root.add_child(b_dying)
	b_dying.add_to_group("zombies")
	b_dying.dying = true
	b_dying.hp = 0
	b_dying.global_position = Vector2(280, 490)
	g.set("score", 0)
	g.call("_damage_all_enemies", 10, Color.WHITE)
	assert(z_alive.hp == 40, "_damage_all_enemies 应对存活敌人扣 10 血，实际 %d" % z_alive.hp)
	assert(int(g.get("score")) == 5, "_damage_all_enemies 不应对 dying Boss 计分，实际 score=%d" % int(g.get("score")))
	assert(int(mock_hud.get("last_score")) == 5, "HUD 分数应同步为 5")

	# 1b. apply_special_element("electric") 跳过 dying 目标，对存活敌人透传 hit_kind='electric'
	var death_events: Array = []
	var on_dead := func(ekind: String, eid: String, _pos: Vector2, hkind: String) -> void:
		death_events.append([ekind, eid, hkind])
	bus.enemy_died.connect(on_dead)
	var prev_special_el: String = String(econ.get("special_element"))
	econ.set("special_element", "electric")
	z_alive.hp = 2
	g.call("apply_special_element", p1)
	econ.set("special_element", prev_special_el)
	assert(z_alive.dying, "apply_special_element('electric') 应击杀 2 血存活敌人")
	assert(death_events.size() == 1 and String(death_events[0][2]) == "electric", "必杀电击应仅触发一次且 hit_kind='electric'")

	# 1c. 禁枪模式拾取重武器不拔枪且不覆盖更高弹药；非禁枪模式正常拔枪补弹
	p1.gun_locked = true
	p1.gun_drawn = false
	p1.weapon_ammo["flamer"] = 999
	g.call("_on_item_picked", "weapon_flamer")
	assert(not p1.gun_drawn, "gun_locked=true 时拾取重武器不得拔枪")
	assert(int(p1.weapon_ammo.get("flamer", 0)) == 999, "重武器拾取应通过 maxi 保留更高弹药")
	p1.gun_locked = false
	p1.gun_drawn = false
	p1.weapon_ammo["rocket"] = 0
	g.call("_on_item_picked", "weapon_rocket")
	assert(p1.gun_drawn, "gun_locked=false 时拾取重武器应拔枪")
	assert(int(p1.weapon_ammo.get("rocket", 0)) == p1.get_weapon_max_ammo("rocket"), "重武器拾取应补满弹药")

	_drop_node(z_alive)
	_drop_node(b_dying)

	# 2. ElementDefs.apply_hit("thunder") 跳过 dying/begging 邻居，连锁真实目标并透传 electric
	death_events.clear()
	var z_src := load("res://scenes/zombie.tscn").instantiate() as Zombie
	var z_skip_dying := load("res://scenes/zombie.tscn").instantiate() as Zombie
	var z_skip_beg := load("res://scenes/zombie.tscn").instantiate() as Zombie
	var z_chain_real := load("res://scenes/zombie.tscn").instantiate() as Zombie
	for zn in [z_src, z_skip_dying, z_skip_beg, z_chain_real]:
		tree.root.add_child(zn)
		zn.setup(Zombie.Type.WALKER, p1)
		zn.add_to_group("zombies")
	z_src.global_position = Vector2(300, 490)
	z_skip_dying.global_position = Vector2(310, 490)
	z_skip_dying.dying = true
	z_skip_beg.global_position = Vector2(320, 490)
	z_skip_beg.begging = true
	z_chain_real.global_position = Vector2(340, 490)
	z_chain_real.hp = 3
	ElementDefs.apply_hit("thunder", z_src, p1, "storm")
	assert(z_chain_real.dying, "天雷连锁应跳过 dying/begging 命中真实存活丧尸")
	assert(death_events.size() == 1 and String(death_events[0][2]) == "electric", "天雷连锁击杀应发射 hit_kind='electric'")
	for zn in [z_src, z_skip_dying, z_skip_beg, z_chain_real]:
		_drop_node(zn)

	# 3. Thrown._check_hits() 跳过 dying 丧尸，不浪费穿透次数
	var z_corpse := load("res://scenes/zombie.tscn").instantiate() as Zombie
	var z_behind := load("res://scenes/zombie.tscn").instantiate() as Zombie
	tree.root.add_child(z_corpse)
	tree.root.add_child(z_behind)
	z_corpse.setup(Zombie.Type.WALKER, p1)
	z_behind.setup(Zombie.Type.WALKER, p1)
	z_corpse.add_to_group("zombies")
	z_behind.add_to_group("zombies")
	z_corpse.global_position = Vector2(400, 490)
	z_corpse.dying = true
	z_behind.global_position = Vector2(405, 490)
	z_behind.hp = 10
	var th := Thrown.new()
	tree.root.add_child(th)
	th.setup("basketball", Vector2(400, 470), 1.0, 490.0)
	th._pierce = 1
	th._check_hits()
	assert(z_behind.hp == 7, "投掷物应跳过 dying 尸体不浪费穿透次数，实际剩余血量 %d" % z_behind.hp)
	_drop_node(th)
	_drop_node(z_corpse)
	_drop_node(z_behind)

	if bus.enemy_died.is_connected(on_dead):
		bus.enemy_died.disconnect(on_dead)
	_drop_node(g)


static func _test_p2_and_game_source_contracts() -> void:
	# game.gd 依赖 Economy Autoload，在 --script 模式核查关键修复契约存在
	var gsrc := FileAccess.get_file_as_string("res://scripts/game.gd")
	for needle in [
		"func _is_alive_hostile(",
		"_pending_boss_entrances",
		"_scale_special_enemy(",
		"combo_damage_mult",
		"source_player.char_atk_mult",
		"get_weapon_max_ammo(",
		"not who.is_bot",
		"OS.is_debug_build()",
		"ProfilePort.ng_reward_mult()",
		"ProfilePort.stat_add(\"play_time\"",
		"economy(self).reset()",
		"boss_enter.emit(boss_id, boss_name)",
		"ProfilePort.pack_id() if ProfilePort.mode() == \"pack\" else \"\"",
		"if _is_alive_hostile(n) and n.has_method(\"take_damage\"):",
		"if not pw.gun_locked:",
	]:
		assert(gsrc.find(needle) >= 0, "game.gd 应包含修复契约: %s" % needle)
	var ssrc := FileAccess.get_file_as_string("res://scripts/shop.gd")
	assert(ssrc.find("economy(self).is_skill_owned(item_id)") >= 0, "shop.gd 应经端口复用 is_skill_owned(item_id)")
	var asrc := FileAccess.get_file_as_string("res://scripts/achievements.gd")
	assert(asrc.find("LevelConfig.get_total_waves(1)") >= 0 and asrc.find("ProfilePort.mode() == \"story\"") >= 0, "achievements.gd clear_ch1 应限定 story 模式并读取主线 1 关总波数")
	var vsrc := FileAccess.get_file_as_string("res://scripts/vehicle.gd")
	assert(vsrc.find("absf(axis) > 0.01") >= 0 and vsrc.find("_require_crouch_release") >= 0, "vehicle.gd 应支持小幅摇杆转向与下蹲释放防抖")
