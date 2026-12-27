extends SceneTree
## 路线A回归: 11角色x8场景加载 / 第1关5-6波中景 / 1280x720触控误触 / 安全区
## godot --headless --path . --script tests/test_route_a_regression.gd
var fails := 0
func check(c: bool, n: String) -> void:
	print(("PASS " if c else "FAIL ") + n)
	if not c: fails += 1
func _init() -> void:
	await process_frame
	# 8 场景可加载实例化
	for s in ["title","select","main","level1","level2","level3","level4","level5"]:
		var ps: PackedScene = load("res://scenes/%s.tscn" % s)
		check(ps != null, "scene load " + s)
		if ps:
			var inst = ps.instantiate()
			check(inst != null, "scene instantiate " + s)
			inst.free()
	# 11 角色逐个应用到 player
	var cd = root.get_node_or_null("CharacterData")
	check(cd != null and cd.CHARACTERS.size() == 11, "11 characters")
	var pl = load("res://scenes/player.tscn").instantiate()
	root.add_child(pl)
	await process_frame
	for id in cd.CHARACTERS.keys():
		pl.apply_character(id)
		await process_frame
		check(pl.character_id == id, "apply char " + id)
		var spr: String = cd.CHARACTERS[id].get("sprite", "")
		if spr != "" and not ResourceLoader.exists(spr): print("WARN missing portrait (guarded fallback) ", id)
	pl.free()
	# 第1关第6波 segment 换 backdrop2=city1, 中景层必须整套加载
	check(String(LevelConfig.LEVELS[1].backdrop2) == "city1", "level1 backdrop2 city1")
	check(String(LevelConfig.LEVELS[1].wave_config[5].get("segment","")) != "", "wave6 segment")
	for set_name in Backdrop.SETS_25D.keys():
		var texs := Backdrop.load_25d_textures(Backdrop.SETS_25D[set_name])
		check(texs.size() == Backdrop.SETS_25D[set_name].layers.size(), "25d layers load " + set_name)
	var bd := Backdrop.new()
	root.add_child(bd)
	bd.build("city1", 490.0, 0.0, 1280.0)
	await process_frame
	check(bd.get_child_count() >= 4, "city1 midground built wave5-6")
	bd.free()
	# 触控: 冲/震中心必须命中技能而非跳/觉醒 (1280x720)
	var tc = load("res://scenes/touch_controls.tscn").instantiate()
	root.add_child(tc)
	await process_frame
	await process_frame
	for pair in [["BtnSkill2","skill_1"],["BtnSkill3","skill_2"],["BtnJump","jump"],["BtnSpecial","special"]]:
		var btn: Control = tc.get_node(pair[0])
		var hit: Array = tc._nearest_hit(btn.get_global_rect().get_center())
		var kind := ""
		if not hit.is_empty():
			kind = String(hit[1].get("kind", hit[1].get("action","")))
		check(kind == pair[1], "touch center %s -> %s (got %s)" % [pair[0], pair[1], kind])
	# 安全区函数可调用且不破坏布局 (headless inset=0)
	tc._apply_safe_area()
	check(tc.get_node("BtnShoot").get_global_rect().end.x <= 1280.0 + 1.0, "safe area shoot in viewport")
	print("RESULT ", "ALL PASS" if fails == 0 else "%d FAIL" % fails)
	quit(1 if fails else 0)
