extends SceneTree
## Codex 动画管线 + 黄昏町关卡 + CombatBus14 信号 冒烟测试
## 运行: godot --headless --path . --script tests/test_codex_motion.gd

var fails := 0

func check(cond: bool, name: String) -> void:
	if cond:
		print("PASS ", name)
	else:
		fails += 1
		printerr("FAIL ", name)

func _init() -> void:
	# 1. 精灵表元数据：27 动作、224x192(2x)、锚点 96,160、帧数/fps 按 seq827
	var f := FileAccess.open("res://assets/characters/codex_motion/codex_motion_sheet.json", FileAccess.READ)
	check(f != null, "meta exists")
	var data: Dictionary = JSON.parse_string(f.get_as_text())
	check(data.cell == [224.0, 192.0] and data.anchor == [96.0, 160.0], "cell/anchor 2x")
	check(data.rows.size() == 27, "27 actions")
	var want := {"hero/run": [16, 24], "hero/shoot": [6, 30], "hero/kick": [14, 30],
		"zombie/walk": [16, 20], "zombie/lunge": [14, 24]}
	for r in data.rows:
		var k := "%s/%s" % [r.character, r.action]
		if want.has(k):
			check(int(r.frames) == want[k][0] and int(r.fps) == want[k][1], "frames " + k)
	check(FileAccess.file_exists("res://assets/characters/codex_motion/codex_motion_sheet.png"), "sheet exists")

	# 2. CombatBus 14 信号齐全
	var bus_script: GDScript = load("res://scripts/combat_bus.gd")
	var bus: Node = bus_script.new()
	var names := []
	for s in bus.get_signal_list():
		names.append(s.name)
	for s in ["shot_fired","weapon_switched","hit_landed","counter","boss_enter","boss_charge",
			"weather_changed","character_applied","melee_triggered","skill_cast","player_hurt",
			"player_stood_up","player_died","enemy_died"]:
		check(names.has(s), "signal " + s)

	# 3. 关卡可实例化、敌人生成、吸血回血、枪击杀精英掉机枪
	var level: Node2D = load("res://scenes/dusk_hd2d.tscn").instantiate()
	root.add_child(level)
	await process_frame
	await process_frame
	check(level.enemies.size() > 0, "wave spawned")
	check(level.hero_anim.has_action("walkshoot"), "hero walkshoot")
	check(level.hero_anim.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "nearest crisp")
	var e: Dictionary = level.enemies[0]
	e.hp = 10
	var hp_before: int = level.hero_hp
	level._bite(e)
	check(level.hero_hp < hp_before, "bite hurts hero")
	check(int(e.hp) > 10, "lifesteal heals zombie")
	e.elite = true
	e.hp = 1
	level._damage_enemy(e, 99, false, "bullet")
	check(level.weapon == "machine_gun" and level.ammo == 120, "elite drops machine gun")
	check(level.signal_counts.size() == 14, "14 signals connected")
	# 计数 lambda 真的按信号名分别递增（防闭包捕获串名），且不伪造 Boss 信号
	check(int(level.signal_counts.get("character_applied", 0)) >= 1, "character_applied emitted")
	check(int(level.signal_counts.get("weather_changed", 0)) >= 1, "weather_changed emitted")
	check(int(level.signal_counts.get("player_hurt", 0)) >= 1, "player_hurt emitted")
	check(int(level.signal_counts.get("enemy_died", 0)) >= 1, "enemy_died emitted")
	check(int(level.signal_counts.get("boss_enter", 0)) == 0, "no fake boss_enter")
	check(level.has_method("use_backdrop") and int(level.get("level_index")) == 1, "level interface compat")

	# 4. 路线A正式接入：level1 backdrop + player/zombie 状态机用 Codex 帧表
	check(String(LevelConfig.LEVELS[1].backdrop) == "dusk_town", "level1 backdrop dusk_town")
	var bd := Backdrop.new()
	root.add_child(bd)
	bd.build("dusk_town", 490.0, 0.0, 1280.0)
	await process_frame
	check(bd.get_child_count() >= 4, "dusk_town layered backdrop built")
	var pl: Node2D = load("res://scenes/player.tscn").instantiate()
	root.add_child(pl)
	await process_frame
	check(pl.get("_codex_anim") != null, "player codex anim (pompadour)")
	check(pl.get("_hero3d") == null, "player no hero3d route A")
	var zb: Node2D = load("res://scenes/zombie.tscn").instantiate()
	root.add_child(zb)
	await process_frame
	zb.setup(0, pl)
	await process_frame
	check(zb.get("_codex_anim") != null, "walker zombie codex anim")

	print("RESULT ", "ALL PASS" if fails == 0 else "%d FAIL" % fails)
	quit(1 if fails else 0)
