extends Node
# 临时截图驱动（不提交）
var t := 0.0
var step := 0
var out := OS.get_environment("SHOT_DIR")
var plan := []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var p := OS.get_environment("SHOT_PLAN")
	plan = p.split(";")

func shot(name: String) -> void:
	var img := get_viewport().get_texture().get_image()
	img.save_png(out + "/" + name + ".png")
	print("SHOT ", name, " FPS=", Engine.get_frames_per_second())

func key(k: int) -> void:
	for pressed in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k; e.physical_keycode = k; e.pressed = pressed
		Input.parse_input_event(e)

func act(a: String) -> void:
	for pressed in [true, false]:
		var e := InputEventAction.new(); e.action = a; e.pressed = pressed
		Input.parse_input_event(e)

func tap(pos: Vector2) -> void:
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT; e.pressed = pressed; e.position = pos; e.global_position = pos
		Input.parse_input_event(e)

func _process(delta: float) -> void:
	t += delta
	if step >= plan.size():
		get_tree().quit(); return
	var cmd: String = plan[step]
	var parts := cmd.split(":")
	match parts[0]:
		"wait":
			if t < float(parts[1]): return
		"shot": shot(parts[1])
		"key": key(OS.find_keycode_from_string(parts[1]))
		"down", "up":
			var e := InputEventKey.new()
			var k := OS.find_keycode_from_string(parts[1])
			e.keycode = k; e.physical_keycode = k; e.pressed = parts[0] == "down"
			Input.parse_input_event(e)
		"act": act(parts[1])
		"tap": tap(Vector2(float(parts[1]), float(parts[2])))
		"scene": get_tree().change_scene_to_file(cmd.substr(6))
		"call":
			var n := get_tree().current_scene
			if parts.size() > 2: n = n.get_node(parts[2])
			n.call(parts[1])
		"call1":
			var n1 := get_tree().current_scene
			if parts.size() > 3: n1 = n1.get_node(parts[3])
			n1.call(parts[1], parts[2])
		"mode":
			GameProfile.mode = parts[1]
			if parts.size() > 2: GameProfile.challenge_id = parts[2]
		"boss":
			get_tree().current_scene.spawn_boss(Vector2(float(parts[2]), 420), parts[1])
		"elite":
			get_tree().current_scene.spawn_elite(parts[1], Vector2(float(parts[2]), 470))
		"level":
			get_tree().current_scene.load_level(int(parts[1]))
		"strike":
			var g := get_tree().current_scene
			g.weather.strike_at(g.player.global_position.x + float(parts[1]))
		"mutant":
			var g := get_tree().current_scene
			var z = g._make_zombie(int(parts[1]) if parts[1].is_valid_int() else parts[1], "walk")
			z.global_position = Vector2(g.player.global_position.x + float(parts[2]), 470)
		"drop":
			var g := get_tree().current_scene
			g._spawn_buff_drop(g.player.global_position + Vector2(float(parts[2]), -4), parts[1])
		"weather":
			get_tree().current_scene.weather.set_weather(parts[1])
		"gameover":
			var g := get_tree().current_scene
			if not ("game_over" in g):
				return
			g.game_over = true
			g.hud.show_game_over(1234, 5)
		"skipdlg":
			for d in get_tree().root.find_children("*", "", true, false):
				if d.has_method("_finish") and d.get_script() and str(d.get_script().resource_path).ends_with("dialog_box.gd"):
					d._finish()
	t = 0.0
	step += 1
