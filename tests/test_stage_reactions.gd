extends SceneTree

# Direct entry regression, separate from the unmodified story input driver.
const MAPS := ["city4", "city2", "city1", "factory", "city3", "subway", "hospital", "harbor"]

func _initialize() -> void:
	call_deferred("_run")

func _fail(msg: String) -> void:
	push_error(msg)
	quit(1)

var capture := OS.get_environment("ZQA_STAGE_CAPTURE")

func _shot(k: int, phase: String) -> void:
	if capture.is_empty():
		return
	RenderingServer.force_draw(false)
	var image := root.get_texture().get_image()
	if image == null or image.is_empty() or image.save_png(capture.path_join("%02d_%s.png" % [k+1, phase])) != OK:
		_fail("capture " + phase)

# AnimatedSprite2D queues a redraw when the cell changes. A forced draw
# inside the same physics tick can still use the previous canvas command.
func _visible_motion(body: AnimatedSprite2D) -> bool:
	if capture.is_empty():
		return true
	await process_frame
	await process_frame
	RenderingServer.force_draw(false)
	var drawn := root.get_texture().get_image()
	body.hide()
	RenderingServer.force_draw(false)
	var hidden := root.get_texture().get_image()
	body.show()
	if drawn == null or hidden == null:
		return false
	var changed := 0
	for y in range(0, drawn.get_height(), 4):
		for x in range(0, drawn.get_width(), 4):
			if drawn.get_pixel(x, y) != hidden.get_pixel(x, y):
				changed += 1
	print("ZQA_VISIBLE ", body.animation, " ", body.frame, " sampled pixels=", changed)
	return changed > 30

func _run() -> void:
	if not capture.is_empty():
		RenderingServer.render_loop_enabled = false
	seed(4242042)
	# A repeated pole must fade independently and restore after the player leaves.
	var lighting := HD2DLighting.new()
	root.add_child(lighting)
	lighting.setup("city1", 490.0, 0.0, 1280.0)
	var column = lighting._fg_canvas
	var probe := Node2D.new()
	root.add_child(probe)
	probe.global_position = column.to_global(Vector2(1087, 490))
	column.update_cover([probe], 0.2)
	if column._opacity[0] > 0.2 or column._opacity[1] != 1.0:
		_fail("repeated column opacity")
		return
	probe.position.x += 140
	column.update_cover([probe], 0.2)
	if column._opacity[0] != 1.0:
		_fail("foreground restoration")
		return
	probe.free()
	lighting.free()
	print("ZQA_COVER repeated pole fade + restore OK")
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
		if k in [5, 6, 7]:
			var fg = back.hd2d_lighting._fg_canvas
			if fg.props.size() != 2 or not fg.is_visible_in_tree():
				_fail("missing batch32 foreground " + MAPS[k])
				return
			if k == 5 and back.hd2d_lighting.subway_mid.get_child_count() != 6:
				_fail("station furniture")
				return
			var cover_probe := Node2D.new()
			root.add_child(cover_probe)
			cover_probe.global_position = fg.to_global(Vector2(fg._columns[0] + 960, 490))
			fg.update_cover([cover_probe], 0.2)
			cover_probe.free()
			if fg._opacity[0] > 0.2 or fg._opacity[1] != 1.0:
				_fail("batch32 repeated cover " + MAPS[k])
				return
			fg.update_cover([], 0.2)
			if fg._opacity[0] != 1.0:
				_fail("batch32 restore")
				return
			print("ZQA_PROP32 ", MAPS[k], " fade and restore ", fg.props[0].resource_path)
		var paths := []
		for layer in back.get_children():
			if layer is Parallax2D and layer.get_child_count() > 0:
				var sprite := layer.get_child(0) as Sprite2D
				if sprite == null or sprite.texture == null or not sprite.is_visible_in_tree():
					_fail("invisible backdrop")
					return
				paths.append(sprite.texture.resource_path)
		if not paths.has("res://assets/depth/detail/%s.webp" % MAPS[k]):
			_fail("missing landmark " + MAPS[k])
			return
		if paths.size() < 4:
			_fail("no layers")
			return
		var hero := "thunder_courier" if k % 2 == 0 else "thunder_fist"
		if k == 0:
			hero = "pompadour"
		var p: Player = game.player
		p.apply_character(hero)
		var body := p.get_node("Visual/CharaSheet") as AnimatedSprite2D
		var normal := body.scale
		var offset := body.offset
		var before := p.hp
		var after := before
		var seen := {}
		for tick in 240:
			await physics_frame
			if tick == 8:
				before = p.hp
				p.take_damage(6)
				after = p.hp
			if body.animation == "hurt":
				var frame := body.sprite_frames.get_frame_texture("hurt", body.frame) as AtlasTexture
				if frame == null or not frame.atlas.resource_path.begins_with("res://assets/reactions/" + hero) or not body.is_visible_in_tree() or p.get_node("Visual/CharaTex").is_visible_in_tree():
					_fail("reaction layer: " + hero)
					return
				if not seen.has(body.frame):
					_shot(k, "hit%d" % body.frame)
				seen[body.frame] = true
			if tick > 30 and game.zombies.get_child_count() > 0:
				break
		if seen.size() != (1 if k == 0 else 2) or after >= before or not body.scale.is_equal_approx(normal) or not body.offset.is_equal_approx(offset) or game.wave != 1 or game.zombies.get_child_count() == 0:
			_fail("stage %d frames=%s hp=%d->%d now=%d scale=%s/%s offset=%s/%s wave=%d enemies=%d" % [k+1, seen, before, after, p.hp, body.scale, normal, body.offset, offset, game.wave, game.zombies.get_child_count()])
			return
		_shot(k, "spawn")
		if not capture.is_empty():
			var detail: Node2D = back.get_node("StreetDetail")
			var with_detail := root.get_texture().get_image()
			detail.hide()
			_shot(k, "without_detail")
			var without_detail := root.get_texture().get_image()
			detail.show()
			var changed := 0
			for y in range(0, with_detail.get_height(), 4):
				for x in range(0, with_detail.get_width(), 4):
					if with_detail.get_pixel(x,y) != without_detail.get_pixel(x,y):
						changed += 1
			print("ZQA_DETAIL ", MAPS[k], " pixels_sampled_changed=", changed)
			if changed < 15:
				_fail("landmark offscreen " + MAPS[k])
				return
		if not capture.is_empty():
			# Synchronous render cost, separate from simulated fixed physics FPS.
			var costs: Array[int] = []
			for sample in 13:
				var began := Time.get_ticks_usec()
				RenderingServer.force_draw(false)
				RenderingServer.force_sync()
				if sample > 0:
					costs.append(Time.get_ticks_usec() - began)
			costs.sort()
			print("ZQA_RENDER ", MAPS[k], " gl_us p50=", costs[5], " max=", costs[11], " n=12 sync_draws_per_sec=", 12000000.0 / costs.reduce(func(a, b): return a + b))
		if k in [5, 6, 7] and not capture.is_empty():
			# Wait for the level cross-fade to finish before measuring pixels.
			for settle in 55:
				await physics_frame
			var cover: Node2D = back.hd2d_lighting._fg_canvas
			paused = true
			await process_frame
			await process_frame
			_shot(k, "foreground")
			var visible_image := root.get_texture().get_image()
			cover.hide()
			_shot(k, "background")
			var base_image := root.get_texture().get_image()
			cover.show()
			paused = false
			var pixels_changed := 0
			for y in range(0, base_image.get_height(), 4):
				for x in range(0, base_image.get_width(), 4):
					if base_image.get_pixel(x,y) != visible_image.get_pixel(x,y):
						pixels_changed += 1
			print("ZQA_PROP_PIXELS ", MAPS[k], " changed=", pixels_changed, " origin=", cover.get_global_transform_with_canvas().origin, " alpha=", back.modulate.a)
			if pixels_changed < 100:
				_fail("missing rendered foreground " + MAPS[k])
				return
		print("ZQA_STAGE ", k+1, " ", back.set_name, " layers=", paths, " hero=", hero, " frames=", seen, " hp=", before, "->", after, " current=", p.hp, " spawned=", game.zombies.get_child_count())
		if k == 0:
			# A separate green walker fixture checks repeat hits and restoration.
			var walker: Zombie = load("res://scenes/zombie.tscn").instantiate()
			game.add_child(walker)
			walker.setup(Zombie.Type.WALKER, p)
			walker.position = p.position + Vector2(84, 0)
			walker.skin.sprite_frames = Zombie._skin_frames("green")
			var base := walker.skin.transform
			for phase in ["fb1", "fb2"]:
				walker.take_damage(1)
				var art := walker.skin.sprite_frames.get_frame_texture(walker.skin.animation, 0)
				if not walker.skin.flip_h or not art.resource_path.contains(phase):
					_fail("walker " + phase)
					return
			var saw_follow := false
			for step in 20:
				await physics_frame
				if not saw_follow and walker._impact_active and walker.skin.sprite_frames.get_frame_texture("default",0).resource_path.ends_with("ordinary_hurt_mid2.webp"):
					saw_follow = true
					_shot(k, "walker_follow")
			if not saw_follow:
				_fail("walker follow missing")
				return
			if walker.skin.flip_h or walker.skin.sprite_frames != Zombie._skin_frames("green") or not walker.skin.transform.is_equal_approx(base):
				_fail("walker restore")
				return
			print("ZQA_WALKER impact, repeat and restore OK")
		if k == 0:
			paused = true
			for actor in ["thunder_crow", "thunder_courier"]:
				p.apply_character(actor)
				var home_scale := body.scale
				var home_offset := body.offset
				var sf := body.sprite_frames
				if sf.get_frame_count("walk") != 3:
					_fail("walk fallback " + actor)
					return
				for action in ["walk", "kick"]:
					if actor == "thunder_courier" and action == "kick":
						continue
					body.play(action)
					for idx in 3:
						body.frame = idx
						var tex := sf.get_frame_texture(action, idx)
						if not tex is AtlasTexture or not tex.has_meta("contact"):
							_fail("legacy cell in reviewed sequence")
							return
						if action in ["walk", "kick"]:
							var contact: Vector3 = tex.get_meta("contact", Vector3.ZERO)
							if contact.z <= 0 or body.offset != tex.get_size() / 2.0 - Vector2(contact.x, contact.y):
								_fail("motion anchor %s %s %d" % [actor, action, idx])
								return
						if not await _visible_motion(body):
							_fail("motion not rendered " + actor)
							return
						_shot(k, "%s_%s_%d" % [actor, action, idx])
				body.play("idle")
				if body.offset != home_offset or not body.scale.is_equal_approx(home_scale):
					_fail("motion restoration")
					return
				print("ZQA_MOTION ", actor, " verified")
			# Test-only candidate sequence, never replace the shipped walk.
			p.apply_character("kid")
			var preview := body.sprite_frames.duplicate(false) as SpriteFrames
			preview.clear("walk")
			var anchors := [Vector3(557,1808,1525), Vector3(538,1871,1631), Vector3(571,1758,1431), Vector3(561,1830,1591)]
			for j in 4:
				var frame := AtlasTexture.new()
				frame.atlas = load("res://tests/fixtures/review33/kid%d.webp" % j)
				if frame.atlas == null:
					_fail("missing kid candidate")
					return
				frame.region = Rect2(Vector2.ZERO, frame.atlas.get_size())
				frame.set_meta("contact", anchors[j])
				preview.add_frame("walk", frame)
			body.sprite_frames = preview
			body.play("walk")
			var height := 0.0
			for j in 4:
				body.frame = j
				var ref: Vector3 = anchors[j]
				var pixels := ref.z * body.scale.y
				if j == 0:
					height = pixels
				if height <= 0 or absf(pixels - height) > 0.1 or body.offset != Vector2(576,1024) - Vector2(ref.x,ref.y):
					_fail("kid alignment %d" % j)
					return
				if not await _visible_motion(body):
					_fail("kid invisible")
					return
				_shot(k, "review_kid_%d" % j)
				print("ZQA_KID_REVIEW frame=", j, " height=", pixels, " foot=", ref.y)
			# Recheck Muse's two passing poses separately from the original four.
			for side in ["right", "left"]:
				var frame := AtlasTexture.new()
				frame.atlas = load("res://tests/fixtures/review33/kid_pass_%s.webp" % side)
				frame.region = Rect2(Vector2.ZERO, frame.atlas.get_size())
				frame.set_meta("contact", Vector3(566,1794,1524) if side == "right" else Vector3(568,1817,1529))
				preview.add_frame("walk", frame)
				body.frame = preview.get_frame_count("walk") - 1
				if not await _visible_motion(body):
					_fail("passing frame " + side)
					return
				_shot(k, "kid_pass_" + side)
			for id in ["pompadour","fighter","sprinter","tank","bosozoku","kid","thunder_courier","thunder_fist","thunder_dash","thunder_guard","thunder_crow"]:
				p.apply_character(id)
				await process_frame
				var active: AnimatedSprite2D = p._sheet_spr
				var counts := {}
				if is_instance_valid(active):
					for move in ["walk","hurt","kick","jump"]:
						counts[move] = active.sprite_frames.get_frame_count(move) if active.sprite_frames.has_animation(move) else 0
					if counts["walk"] > 0:
						active.play("walk")
				elif not p.get_node("Visual/CharaTex").is_visible_in_tree():
					_fail("no body for " + id)
					return
				await process_frame
				await process_frame
				print("ZQA_ROSTER ", id, " actual=", p.character_id, " frames=", counts)
				_shot(k, "roster_" + id)
				var sequences: Dictionary = Player.CLIPS.get(id, {})
				for clip_name in sequences:
					var total: int = sequences[clip_name].size()
					for step in total:
						var phase := (step + 0.5) / total
						if clip_name == "impact":
							p._hurt_time = Player.HURT_DURATION * (1.0 - phase)
							p._update_pose_frame(0.0)
						elif clip_name == "victory":
							p.celebrate_clear()
							p._update_pose_frame(1.2 * phase)
						elif not p._play_clip(clip_name, phase):
							_fail("missing clip " + id)
							return
						await process_frame
						await process_frame
						if not is_instance_valid(p._clip) or not p._clip.is_visible_in_tree() or p.get_node("Visual/CharaTex").is_visible_in_tree() or (is_instance_valid(active) and active.visible):
							_fail("body overlap " + id)
							return
						_shot(k, "%s_%s_%d" % [id,clip_name,step])
					p._hurt_time = 0.0
					p._clear_time = 0.0
					p._clear_clip()
					print("ZQA_CLIP ", id, " ", clip_name, " count=", total)
			paused = false
		current_scene = null
		game.queue_free()
		await process_frame
		await process_frame
	print("ZQA 八关入口与战斗受击全部通过")
	await preload("res://tests/audio_teardown.gd").drain(self)
	quit(0)
