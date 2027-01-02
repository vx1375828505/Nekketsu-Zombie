extends SceneTree
# Exercise the actual story path. The driver may only inject input and observe game state.
# godot --headless --fixed-fps 60 --script res://tests/test_zqa.gd
# Use an isolated XDG_DATA_HOME. ZQA_CAPTURE is an optional output directory
# for an actual OpenGL run (one frame every five fixed ticks, no sound).
var capture_dir := OS.get_environment("ZQA_CAPTURE")
var samples := 0
var actions := ["move_left", "move_right", "shoot", "melee", "special", "grenade", "jump", "holster"]
var seen := {}
var checked := 0
var wave6_start := -1
var spawned := 0
var sequence: Array[int] = []
var input_ticks := 0
var last_score := -1
var last_progress := 0

func _finish(game: Node) -> void:
	_release()
	paused = false
	current_scene = null
	game.queue_free()
	for j in 5:
		await process_frame
	var audio := root.get_node_or_null("Sound") as SoundKit
	if audio != null:
		audio.release_audio()
		audio.queue_free()
	# Fixed-fps tests can finish before the audio mixer consumes stop commands.
	var deadline := Time.get_ticks_msec() + 450
	while Time.get_ticks_msec() < deadline:
		OS.delay_msec(12)
		await process_frame
	quit(0)

func _initialize() -> void:
	call_deferred("_run")

func _release() -> void:
	for action in actions:
		if Input.is_action_pressed(action):
			Input.action_release(action)

func _pulse(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	root.push_input(event, true)
	event.pressed = false
	root.push_input(event, true)

func _drive(p: Node2D, tick: int) -> void:
	_release()
	var target: Node2D
	var nearest := INF
	# Match the actual wave barrier, including enemies not in the targeting group.
	for z in current_scene.zombies.get_children():
		if not (z is Zombie or z is Boss) or z.is_queued_for_deletion() or z.hp <= 0 or (z is Zombie and (z.get("dying") == true or z.get("begging") == true)):
			continue
		var dist := absf(z.global_position.x - p.global_position.x)
		if dist < nearest:
			nearest = dist
			target = z
	if target == null:
		if absf(p.global_position.x - 610) > 60:
			Input.action_press("move_right" if p.global_position.x < 610 else "move_left")
		return
	var direction := signf(target.global_position.x - p.global_position.x)
	var dlc := OS.get_environment("ZQA_ROUTE") == "chapter2"
	# Picking up a melee item holsters the gun. Re-draw at range instead
	# of spending several seconds kicking air or toggling a working gun.
	if dlc and not p.get("gun_drawn") and not p.get("half_zombie") and nearest > 80 and tick % 12 == 0:
		Input.action_press("holster")
	if tick - last_progress > 360:
		# Pursue the last straggler, jump obstructions and switch to close combat.
		if tick % 180 == 0:
			print("ZQA pursuit ", p.position, " target=", target.position, " hp=", target.get("hp"))
		if nearest > 32 or direction != p.get("facing"):
			Input.action_press("move_right" if direction > 0 else "move_left")
		if nearest > 85 and tick % 85 == 0:
			Input.action_press("jump")
		if nearest < 85 and tick % 15 == 0:
			Input.action_press("melee")
		if not dlc and tick % 140 == 0:
			Input.action_press("holster")
	elif dlc and nearest < 155 and tick % 32 < 9 and p.global_position.x > 110 and p.global_position.x < 1170:
		Input.action_press("move_left" if direction > 0 else "move_right")
	elif not dlc and nearest < 100 and tick % 45 < 18:
		Input.action_press("move_left" if direction > 0 else "move_right")
	elif direction != p.get("facing") or nearest > 380:
		Input.action_press("move_right" if direction > 0 else "move_left")
	if tick % (2 if dlc else 4) == 0:
		Input.action_press("shoot")
	if nearest < 100 and tick % 9 == 0:
		Input.action_press("melee")
	# On the DLC route, react to early damage instead of saving every
	# grenade until tick 3100. Use the same limited ammo as a player.
	var pressured := dlc and int(p.get("hp")) < 90
	if pressured and nearest < 95 and tick % 75 == 0:
		Input.action_press("jump")
	if (tick > 3100 or pressured) and nearest < 330 and tick % 300 == 0:
		Input.action_press("grenade")
	if nearest < 230 and tick % 20 == 0:
		Input.action_press("special")
	input_ticks += 1

func _single_cell(p: Node2D) -> bool:
	var visual := p.get_node("Visual")
	var sheet := visual.get_node_or_null("CharaSheet") as AnimatedSprite2D
	if sheet == null or not sheet.is_visible_in_tree() or visual.get_node("CharaTex").is_visible_in_tree():
		return false
	var current := sheet.sprite_frames.get_frame_texture(sheet.animation, sheet.frame) as AtlasTexture
	if current == null or current.atlas == null:
		return false
	var cell := Vector2(64, 64)
	if current.atlas.resource_path.begins_with("res://assets/motion30/"):
		if not current.has_meta("contact") or not sheet.animation in [&"walk", &"kick"]:
			return false
		cell = current.atlas.get_size()
	elif current.atlas.resource_path.begins_with("res://assets/reactions/"):
		if sheet.animation != "hurt" or current.get_size() != CombatReaction.CELL:
			return false
		cell = current.atlas.get_size()
	if current.region.size != cell or not Rect2(Vector2.ZERO, current.atlas.get_size()).encloses(current.region):
		return false
	seen[sheet.animation] = true
	checked += 1
	return true

func _touch_pair(tc: Node) -> bool:
	for spec in [["BtnJump", "jump"], ["BtnSpecial", "special"]]:
		var button := tc.get_node(spec[0]) as Control
		var center := button.get_global_rect().get_center()
		for down in [true, false]:
			var ev := InputEventScreenTouch.new()
			ev.index = 2
			ev.position = center
			ev.pressed = down
			root.push_input(ev, true)
			if Input.is_action_pressed(spec[1]) != down:
				return false
			if Input.is_action_pressed("jump" if spec[1] == "special" else "special"):
				return false
	for pair in [[2, "BtnJump", true, true, false], [3, "BtnSpecial", true, true, true], [2, "BtnJump", false, false, true], [3, "BtnSpecial", false, false, false]]:
		var e := InputEventScreenTouch.new()
		e.index = pair[0]
		e.position = (tc.get_node(pair[1]) as Control).get_global_rect().get_center()
		e.pressed = pair[2]
		root.push_input(e, true)
		if Input.is_action_pressed("jump") != pair[3] or Input.is_action_pressed("special") != pair[4]:
			return false
	print("ZQA dual touch independent release OK")
	print("ZQA touch jump/special pressed and released at ", root.get_visible_rect().size)
	return true

func _capture() -> void:
	RenderingServer.force_draw(false)
	var image := root.get_texture().get_image()
	if image == null or image.is_empty():
		push_error("ZQA viewport unavailable")
		quit(1)
		return
	var file := capture_dir.path_join("shot_%05d.png" % samples)
	if image.save_png(file) != OK:
		push_error("ZQA cannot save " + file)
		quit(1)
	samples += 1

func _run() -> void:
	var route := OS.get_environment("ZQA_ROUTE")
	if route != "":
		await _campaign(route)
		return
	if not capture_dir.is_empty():
		RenderingServer.render_loop_enabled = false
	seed(4242042)
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	var last := 0
	var p = game.player
	game.zombies.child_entered_tree.connect(func(n):
		if n is Zombie and game.wave == 6:
			spawned += 1)
	for tick in range(18000):
		await physics_frame
		if not capture_dir.is_empty() and game.wave in [5, 6] and tick % 5 == 0:
			_capture()
		if paused:
			_release()
			if tick % 12 == 0:
				_pulse("ui_accept")
			continue
		if game.game_over:
			break
		if not _single_cell(p):
			push_error("ZQA body layer or atlas invalid at tick %d" % tick)
			quit(1)
			return
		if game.wave != last:
			last = game.wave
			sequence.append(last)
			if last == 6:
				wave6_start = tick
			print("ZQA wave=", last, " tick=", tick, " hp=", p.hp, " score=", game.score, " backdrop=", game.get_node("World/Level").backdrop.set_name)
		if game.score != last_score:
			last_progress = tick
			last_score = game.score
		_drive(p, tick)
		if game.wave == 6 and spawned > 0 and tick - wave6_start >= 90:
			var back = game.get_node("World/Level").backdrop
			var layers := []
			for layer in back.get_children():
				if layer is Parallax2D and layer.get_child_count() > 0:
					layers.append(layer.get_child(0).texture.resource_path)
			print("ZQA layers=", layers, " checked=", checked, " actions=", seen.keys(), " wave6_spawns=", spawned)
			if sequence != [1, 2, 3, 4, 5, 6] or back.set_name != "city1" or layers.size() != 3 or not layers.has("res://assets/backgrounds/city1_25d/layer_2_mid.png") or input_ticks == 0:
				quit(1)
				return
			_release()
			if not _touch_pair(game.get_node("TouchControls")):
				push_error("ZQA screen-touch mapping failed")
				quit(1)
				return
			print("ZQA reached wave 6 ", sequence, " input_ticks=", input_ticks, " hp=", p.hp, " samples=", samples)
			await _finish(game)
			return
	_release()
	for z in game.zombies.get_children():
		print("ZQA remaining ", z.name, " ", z.position, " hp=", z.get("hp"), " begging=", z.get("begging"))
	print("ZQA driver end ", p.position, " tick state ", game.game_over, " pending=", game.alive_needed)
	print("ZQA incomplete ", sequence, " hp=", p.hp, " score=", game.score, " paused=", paused)
	quit(1)

# Start one campaign per clean profile. No level jumps or combat state writes.
func _campaign(route: String) -> void:
	seed(4242042)
	var maps := ["city4", "city2", "city1", "factory", "city3"]
	ProfilePort.set_mode("story")
	if route == "chapter2":
		maps = ["subway", "hospital", "harbor"]
		if not PackLoader.activate_pack(route):
			quit(1)
			return
	elif route != "story":
		quit(1)
		return
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	var before := ProfilePort.ng_plus()
	var stage := 0
	var wave := 0
	var p = game.player
	for tick in range(180000):
		await physics_frame
		if game.game_over:
			break
		if paused or game.level_transitioning:
			_release()
			if tick % 15 == 0:
				_pulse("ui_accept")
			continue
		if game.wave < 1:
			continue
		if game.current_level != stage:
			if game.current_level != stage + 1 or stage >= maps.size():
				push_error("Unexpected stage transition")
				quit(1)
				return
			stage += 1
			wave = 0
			var back = game.get_node("World/Level").backdrop
			print("ROUTE ", route, " stage=", stage, " map=", back.set_name)
			if back.set_name != maps[stage - 1]:
				quit(1)
				return
		if game.wave != wave:
			if game.wave != wave + 1:
				quit(1)
				return
			wave += 1
			print("ROUTE tick=", tick, " wave=", wave, " hp=", p.hp, " score=", game.score)
		if game.score != last_score:
			last_progress = tick
			last_score = game.score
		_drive(p, tick)
	_release()
	print("ROUTE END ", route, " stage=", stage, " wave=", wave, " hp=", p.hp, " inputs=", input_ticks, " ng=", before, "->", ProfilePort.ng_plus(), " game_over=", game.game_over)
	if game.game_over and stage == maps.size() and input_ticks > 0 and ProfilePort.ng_plus() == before + 1:
		print("ROUTE CLEAR ", route)
		await _finish(game)
		return
	quit(1)
