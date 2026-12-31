extends SceneTree

# Direct entry regression, separate from the unmodified story input driver.
const MAPS := ["city4", "city2", "city1", "factory", "city3", "subway", "hospital", "harbor"]

func _initialize() -> void:
	call_deferred("_run")

func _fail(msg: String) -> void:
	push_error(msg)
	quit(1)

func _run() -> void:
	seed(4242042)
	ProfilePort.set_mode("story")
	for k in 8:
		if k == 5 and not PackLoader.activate_pack("chapter2"):
			_fail("chapter2 unavailable")
			return
		var index := k + 1 if k < 5 else k - 4
		var game = load("res://scenes/main.tscn").instantiate()
		game.story_enabled = false
		root.add_child(game)
		current_scene = game
		await process_frame
		await physics_frame
		if index != 1:
			game.load_level(index, false)
		var level = game.get_node("World/Level")
		var back = level.backdrop
		if back == null or back.set_name != MAPS[k] or game.current_level != index:
			_fail("wrong stage %d" % k)
			return
		var paths := []
		for layer in back.get_children():
			if layer is Parallax2D and layer.get_child_count() > 0:
				var sprite := layer.get_child(0) as Sprite2D
				if sprite == null or sprite.texture == null or not sprite.is_visible_in_tree():
					_fail("invisible backdrop")
					return
				paths.append(sprite.texture.resource_path)
		if paths.is_empty():
			_fail("no layers")
			return
		var hero := "thunder_courier" if k % 2 == 0 else "thunder_fist"
		var p: Player = game.player
		p.apply_character(hero)
		var body := p.get_node("Visual/CharaSheet") as AnimatedSprite2D
		var normal := body.scale
		var offset := body.offset
		var before := p.hp
		var seen := {}
		for tick in 240:
			await physics_frame
			if tick == 8:
				p.take_damage(6)
			if body.animation == "hurt":
				var frame := body.sprite_frames.get_frame_texture("hurt", body.frame) as AtlasTexture
				if frame == null or not frame.atlas.resource_path.begins_with("res://assets/reactions/" + hero) or not body.is_visible_in_tree() or p.get_node("Visual/CharaTex").is_visible_in_tree():
					_fail("reaction layer: " + hero)
					return
				seen[body.frame] = true
			if tick > 30 and game.zombies.get_child_count() > 0:
				break
		if seen.size() != 2 or p.hp >= before or body.scale != normal or body.offset != offset or game.wave != 1 or game.zombies.get_child_count() == 0:
			_fail("stage %d frames=%s hp=%d wave=%d enemies=%d" % [k+1, seen, p.hp, game.wave, game.zombies.get_child_count()])
			return
		print("ZQA_STAGE ", k+1, " ", back.set_name, " layers=", paths, " hero=", hero, " frames=", seen, " hp=", before, "->", p.hp, " spawned=", game.zombies.get_child_count())
		current_scene = null
		game.queue_free()
		await process_frame
		await process_frame
	print("ZQA 八关入口与战斗受击全部通过")
	quit(0)
