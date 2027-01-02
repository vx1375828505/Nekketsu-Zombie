extends SceneTree
# 安卓横屏安全区与触控适配隔离测试（独立运行或由 tests/smoke.gd 调用）。
# 独立运行：godot --headless --path . --script res://tests/test_safe_area.gd
# 全程使用 SafeAreaHelper 测试注入，不写盘、不改真实 user://*.json，结束后自动清理状态。

const EPS := 0.01
const PRESET_16_9 := {"name": "16:9_no_cutout", "vp": Vector2(1280, 720), "safe": Rect2(0, 0, 1280, 720), "xf": Transform2D.IDENTITY}
const PRESET_20_9_90 := {"name": "20:9_90_left_notch", "vp": Vector2(1600, 720), "safe": Rect2(90, 72, 2250, 942), "xf": Transform2D(Vector2(1.5, 0), Vector2(0, 1.5), Vector2.ZERO)}
const PRESET_20_9_270 := {"name": "20:9_270_right_notch", "vp": Vector2(1600, 720), "safe": Rect2(60, 72, 2250, 942), "xf": Transform2D(Vector2(1.5, 0), Vector2(0, 1.5), Vector2.ZERO)}
const PRESET_4_3_DUAL := {"name": "4:3_dual_cutout", "vp": Vector2(960, 720), "safe": Rect2(60, 48, 840, 628), "xf": Transform2D.IDENTITY}
const PRESET_16_9_DUAL := {"name": "16:9_dual_cutout", "vp": Vector2(1280, 720), "safe": Rect2(60, 48, 1160, 628), "xf": Transform2D.IDENTITY}
const PRESET_20_9_DUAL := {"name": "20:9_dual_cutout", "vp": Vector2(1600, 720), "safe": Rect2(60, 48, 1480, 628), "xf": Transform2D.IDENTITY}


func _init() -> void:
	print("== 安卓横屏安全区专项测试 ==")
	process_frame.connect(_run_standalone, CONNECT_ONE_SHOT)


func _run_standalone() -> void:
	run_suite(self)
	print("== 安全区测试全部通过 ==")
	await preload("res://tests/audio_teardown.gd").drain(self)
	quit(0)


static func _apply_preset(preset: Dictionary) -> void:
	var vp: Vector2 = preset["vp"]
	var safe: Rect2 = preset["safe"]
	var xf: Transform2D = preset["xf"]
	SafeAreaHelper.set_test_override(safe, Rect2(Vector2.ZERO, vp), xf)


static func _resolve_rect(ctrl: Control, vp_size: Vector2) -> Rect2:
	var raw_pos := Vector2(ctrl.anchor_left * vp_size.x + ctrl.offset_left, ctrl.anchor_top * vp_size.y + ctrl.offset_top)
	var raw_end := Vector2(ctrl.anchor_right * vp_size.x + ctrl.offset_right, ctrl.anchor_bottom * vp_size.y + ctrl.offset_bottom)
	var raw_size := raw_end - raw_pos
	var pivot := ctrl.pivot_offset
	var scaled_pos := raw_pos + pivot * (Vector2.ONE - ctrl.scale)
	var scaled_size := raw_size * ctrl.scale
	return Rect2(scaled_pos, scaled_size)


static func _rect_approx(a: Rect2, b: Rect2, tol: float = EPS) -> bool:
	return absf(a.position.x - b.position.x) <= tol \
		and absf(a.position.y - b.position.y) <= tol \
		and absf(a.size.x - b.size.x) <= tol \
		and absf(a.size.y - b.size.y) <= tol


static func _offset_approx(a: Vector4, b: Vector4, tol: float = EPS) -> bool:
	return absf(a.x - b.x) <= tol and absf(a.y - b.y) <= tol and absf(a.z - b.z) <= tol and absf(a.w - b.w) <= tol


static func _offset_size(ctrl: Control) -> Vector2:
	return Vector2(ctrl.offset_right - ctrl.offset_left, ctrl.offset_bottom - ctrl.offset_top)


static func _assert_in_safe_rect(r: Rect2, vp: Vector2, m: Dictionary, label: String, tol: float = 0.5) -> void:
	var min_x := float(m["left"]) - tol
	var max_x := vp.x - float(m["right"]) + tol
	var min_y := float(m["top"]) - tol
	var max_y := vp.y - float(m["bottom"]) + tol
	assert(r.position.x >= min_x, "%s left inside safe: %.2f >= %.2f" % [label, r.position.x, min_x])
	assert(r.end.x <= max_x, "%s right inside safe: %.2f <= %.2f" % [label, r.end.x, max_x])
	assert(r.position.y >= min_y, "%s top inside safe: %.2f >= %.2f" % [label, r.position.y, min_y])
	assert(r.end.y <= max_y, "%s bottom inside safe: %.2f <= %.2f" % [label, r.end.y, max_y])


static func _save_in_memory_settings() -> Dictionary:
	var s: Dictionary = GameProfile.data().get("settings", {})
	return {
		"has_btn_scale": s.has("btn_scale"),
		"btn_scale": s.get("btn_scale", 1.0),
		"has_btn_opacity": s.has("btn_opacity"),
		"btn_opacity": s.get("btn_opacity", 0.9),
		"has_show_fps": s.has("show_fps"),
		"show_fps": s.get("show_fps", false),
	}


static func _restore_in_memory_settings(saved: Dictionary) -> void:
	var s: Dictionary = GameProfile.data().get("settings", {})
	if bool(saved["has_btn_scale"]):
		s["btn_scale"] = saved["btn_scale"]
	else:
		s.erase("btn_scale")
	if bool(saved["has_btn_opacity"]):
		s["btn_opacity"] = saved["btn_opacity"]
	else:
		s.erase("btn_opacity")
	if bool(saved["has_show_fps"]):
		s["show_fps"] = saved["show_fps"]
	else:
		s.erase("show_fps")


static func run_suite(tree: SceneTree) -> void:
	var root := tree.root
	var prev_paused := tree.paused
	var saved_settings := _save_in_memory_settings()
	var settings: Dictionary = GameProfile.data()["settings"]
	settings["btn_scale"] = 1.0
	settings["show_fps"] = false

	_t1_helper_math()
	_t2_five_rotations_idempotent(root)
	_t3_hud_paired_and_lazy(root, settings)
	_t4_touch_controls_scale_and_joy(root, settings)
	_t5_menu_pad_and_dialog(root, tree)
	_t6_achievement_and_pause_masks(root, tree)
	_t7_preview_scene_loads(root)

	SafeAreaHelper.clear_test_override()
	_restore_in_memory_settings(saved_settings)
	tree.paused = prev_paused
	print("safe area ok")


static func _t1_helper_math() -> void:
	# 空安全区与退化变换
	var z0 := SafeAreaHelper.compute_margins(Rect2(), Rect2(0, 0, 1280, 720))
	assert(z0["left"] == 0.0 and z0["top"] == 0.0 and z0["right"] == 0.0 and z0["bottom"] == 0.0, "empty safe area -> zero")
	var deg_xf := Transform2D(Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)
	var zd := SafeAreaHelper.compute_margins(Rect2(10, 10, 100, 100), Rect2(0, 0, 1280, 720), deg_xf)
	assert(zd["left"] == 0.0 and zd["bottom"] == 0.0, "degenerate transform -> zero")

	# 20:9 物理 2400x1080 映射到 1600x720（缩放 1.5x），90° 左挖孔 + 顶部 + 手势条
	var m90 := SafeAreaHelper.compute_margins(Rect2(90, 72, 2250, 942), Rect2(0, 0, 1600, 720), Transform2D(Vector2(1.5, 0), Vector2(0, 1.5), Vector2.ZERO))
	assert(absf(float(m90["left"]) - 60.0) <= EPS, "20:9 90deg left=60")
	assert(absf(float(m90["top"]) - 48.0) <= EPS, "20:9 90deg top=48")
	assert(absf(float(m90["right"]) - 40.0) <= EPS, "20:9 90deg right=40")
	assert(absf(float(m90["bottom"]) - 44.0) <= EPS, "20:9 90deg bottom=44")

	# 270° 反向横屏：右挖孔
	var m270 := SafeAreaHelper.compute_margins(Rect2(60, 72, 2250, 942), Rect2(0, 0, 1600, 720), Transform2D(Vector2(1.5, 0), Vector2(0, 1.5), Vector2.ZERO))
	assert(absf(float(m270["left"]) - 40.0) <= EPS and absf(float(m270["right"]) - 60.0) <= EPS, "20:9 270deg mirrored")

	# 4:3 双挖孔
	var m43 := SafeAreaHelper.compute_margins(Rect2(60, 48, 840, 628), Rect2(0, 0, 960, 720))
	assert(absf(float(m43["left"]) - 60.0) <= EPS and absf(float(m43["right"]) - 60.0) <= EPS, "4:3 dual cutout")

	# 极端超大挖孔保护
	var m_ext := SafeAreaHelper.compute_margins(Rect2(600, 350, 20, 20), Rect2(0, 0, 1000, 700))
	assert(float(m_ext["left"]) <= 450.0 and float(m_ext["right"]) <= 450.0, "degenerate margin clamp")

	# apply_shifted_offsets 幂等不改变宽高
	var ctrl := Control.new()
	var base := Vector4(16.0, 20.0, 216.0, 80.0)
	SafeAreaHelper.apply_shifted_offsets(ctrl, base, 50.0, 30.0)
	assert(_offset_approx(SafeAreaHelper.capture_offsets(ctrl), Vector4(66.0, 50.0, 266.0, 110.0)), "shifted offsets exact")
	SafeAreaHelper.apply_shifted_offsets(ctrl, base, -25.0, -10.0)
	assert(_offset_size(ctrl).is_equal_approx(Vector2(200.0, 60.0)), "shifted offsets preserve size")
	ctrl.free()


static func _t2_five_rotations_idempotent(root: Window) -> void:
	_apply_preset(PRESET_16_9)
	var hud: CanvasLayer = (load("res://scenes/hud.tscn") as PackedScene).instantiate() as CanvasLayer
	var tc: CanvasLayer = (load("res://scenes/touch_controls.tscn") as PackedScene).instantiate() as CanvasLayer
	var mp: CanvasLayer = load("res://scripts/menu_pad.gd").new()
	var ap: CanvasLayer = (load("res://scenes/achievement_panel.tscn") as PackedScene).instantiate() as CanvasLayer
	var pm: CanvasLayer = (load("res://scenes/pause_menu.tscn") as PackedScene).instantiate() as CanvasLayer
	var dlg: CanvasLayer = load("res://scripts/dialog_box.gd").new()
	root.add_child(hud)
	root.add_child(tc)
	root.add_child(mp)
	root.add_child(ap)
	root.add_child(pm)
	root.add_child(dlg)
	dlg.play([{"who": "narr", "text": "幂等测试"}])
	hud.set_mode_text("无尽 第 1 波")
	hud.set_bounty_text("悬赏")

	# 首次快照基准（在 20:9 90° 下）
	_apply_preset(PRESET_20_9_90)
	for n in [hud, tc, mp, ap, pm, dlg]:
		n.apply_safe_area()
	var hud_p1_ref := SafeAreaHelper.capture_offsets(hud.get_node("P1Group"))
	var hud_wp_ref := SafeAreaHelper.capture_offsets(hud.get_node("WeaponPanel"))
	var hud_p2_ref := SafeAreaHelper.capture_offsets(hud.get_node("P2Group"))
	var tc_joy_ref := SafeAreaHelper.capture_offsets(tc.get_node("JoyArea"))
	var tc_pause_ref := SafeAreaHelper.capture_offsets(tc.get_node("BtnPause"))
	var mp_entry0: Dictionary = mp._keys[0]
	var mp_key0: Control = mp_entry0["ctrl"]
	var mp_key0_ref := SafeAreaHelper.capture_offsets(mp_key0)
	var dlg_skip_ref := SafeAreaHelper.capture_offsets(dlg._skip)
	var ap_panel_ref := SafeAreaHelper.capture_offsets(ap.get_node("Panel"))
	var pm_box_ref := SafeAreaHelper.capture_offsets(pm.get_node("ButtonContainer"))

	# 5 次完整 90° <-> 270° 旋转 + 分辨率切换（20:9 -> 4:3 -> 16:9 -> 20:9）
	for _i in 5:
		for pr in [PRESET_20_9_270, PRESET_4_3_DUAL, PRESET_16_9, PRESET_20_9_90]:
			_apply_preset(pr)
			for n in [hud, tc, mp, ap, pm, dlg]:
				n.apply_safe_area()

	assert(_offset_approx(SafeAreaHelper.capture_offsets(hud.get_node("P1Group")), hud_p1_ref), "HUD P1Group idempotent after 5 rotations")
	assert(_offset_approx(SafeAreaHelper.capture_offsets(hud.get_node("WeaponPanel")), hud_wp_ref), "HUD WeaponPanel idempotent")
	assert(_offset_approx(SafeAreaHelper.capture_offsets(hud.get_node("P2Group")), hud_p2_ref), "HUD P2Group idempotent")
	assert(_offset_approx(SafeAreaHelper.capture_offsets(tc.get_node("JoyArea")), tc_joy_ref), "TC JoyArea idempotent")
	assert(_offset_approx(SafeAreaHelper.capture_offsets(tc.get_node("BtnPause")), tc_pause_ref), "TC BtnPause idempotent")
	assert(_offset_approx(SafeAreaHelper.capture_offsets(mp_key0), mp_key0_ref), "MenuPad key idempotent")
	assert(_offset_approx(SafeAreaHelper.capture_offsets(dlg._skip), dlg_skip_ref), "Dialog skip idempotent")
	assert(_offset_approx(SafeAreaHelper.capture_offsets(ap.get_node("Panel")), ap_panel_ref), "Achievement panel idempotent")
	assert(_offset_approx(SafeAreaHelper.capture_offsets(pm.get_node("ButtonContainer")), pm_box_ref), "PauseMenu box idempotent")

	dlg._finish()
	dlg.free()
	pm.free()
	ap.free()
	mp.free()
	tc.free()
	hud.free()


static func _t3_hud_paired_and_lazy(root: Window, settings: Dictionary) -> void:
	_apply_preset(PRESET_16_9)
	var hud: CanvasLayer = (load("res://scenes/hud.tscn") as PackedScene).instantiate() as CanvasLayer
	root.add_child(hud)
	var base_p1_sz := _offset_size(hud.get_node("P1Group"))
	var base_p2_sz := _offset_size(hud.get_node("P2Group"))
	var base_wp_sz := _offset_size(hud.get_node("WeaponPanel"))
	var base_ib_sz := _offset_size(hud.get_node("InfoBar"))
	var base_top_bottom := float(hud.get_node("TopBarBg").offset_bottom)

	# 在安全区生效后懒创建 _mode_label / _item_label / _fps_label
	_apply_preset(PRESET_20_9_90)
	hud.apply_safe_area()
	var m := SafeAreaHelper.margins(root)
	assert(absf(float(hud.get_node("TopBarBg").offset_bottom) - (base_top_bottom + float(m["top"]))) <= EPS, "TopBarBg stretches into top safe area")
	assert(absf(float(hud.get_node("TopBarBg").offset_left)) <= EPS and absf(float(hud.get_node("TopBarBg").offset_right)) <= EPS, "TopBarBg stays full width")
	assert(_offset_size(hud.get_node("P1Group")).is_equal_approx(base_p1_sz), "P1Group size preserved")
	assert(_offset_size(hud.get_node("P2Group")).is_equal_approx(base_p2_sz), "P2Group size preserved")
	assert(_offset_size(hud.get_node("WeaponPanel")).is_equal_approx(base_wp_sz), "WeaponPanel size preserved")
	assert(_offset_size(hud.get_node("InfoBar")).is_equal_approx(base_ib_sz), "InfoBar size preserved")

	hud.set_mode_text("挑战模式")
	hud.set_bounty_text("击倒 10 只")
	settings["show_fps"] = true
	hud.apply_hud_settings()
	assert(hud._mode_label != null and absf(hud._mode_label.offset_top - (56.0 + float(m["top"]))) <= EPS, "_mode_label obeys top safe area")
	assert(hud._item_label != null and absf(hud._item_label.offset_left - (16.0 + float(m["left"]))) <= EPS and absf(hud._item_label.offset_top - (132.0 + float(m["top"]))) <= EPS, "_item_label obeys left+top safe area")
	assert(hud._fps_label != null and absf(hud._fps_label.offset_right - (-14.0 - float(m["right"]))) <= EPS and absf(hud._fps_label.offset_top - (66.0 + float(m["top"]))) <= EPS, "_fps_label obeys right+top safe area")

	# 切到 270° 确认懒创建标签同步跟随
	_apply_preset(PRESET_20_9_270)
	hud.apply_safe_area()
	var m2 := SafeAreaHelper.margins(root)
	assert(absf(hud._item_label.offset_left - (16.0 + float(m2["left"]))) <= EPS, "_item_label follows 270deg")
	assert(absf(hud._fps_label.offset_right - (-14.0 - float(m2["right"]))) <= EPS, "_fps_label follows 270deg")
	hud.free()


static func _t4_touch_controls_scale_and_joy(root: Window, settings: Dictionary) -> void:
	settings["btn_scale"] = 1.3
	_apply_preset(PRESET_16_9)
	var tc: CanvasLayer = (load("res://scenes/touch_controls.tscn") as PackedScene).instantiate() as CanvasLayer
	root.add_child(tc)
	tc.apply_button_scale()

	var check_names := [
		"JoyArea", "BtnShoot", "BtnJump", "BtnSpecial", "BtnMelee",
		"BtnGrenade", "BtnHolster", "BtnItem",
		"BtnSkill1", "BtnSkill2", "BtnSkill3",
		"BtnPause", "BtnShop", "BtnInteract",
	]
	for pr in [PRESET_20_9_DUAL, PRESET_16_9_DUAL, PRESET_4_3_DUAL]:
		_apply_preset(pr)
		tc.apply_safe_area()
		var vp: Vector2 = pr["vp"]
		var m := SafeAreaHelper.margins(root)
		var rects: Array = []
		for nm in check_names:
			var ctrl := tc.get_node(nm) as Control
			assert(ctrl != null, "touch node exists: %s" % nm)
			var r := _resolve_rect(ctrl, vp)
			_assert_in_safe_rect(r, vp, m, "%s@%s" % [nm, pr["name"]])
			rects.append({"name": nm, "rect": r})
		# 检查两两圆形区域不重叠（与触控圆形判定一致）
		for i in rects.size():
			for j in range(i + 1, rects.size()):
				var a: Rect2 = rects[i]["rect"]
				var b: Rect2 = rects[j]["rect"]
				var dist := a.get_center().distance_to(b.get_center())
				var min_dist := (minf(a.size.x, a.size.y) + minf(b.size.x, b.size.y)) * 0.5
				assert(dist >= min_dist - 0.5, "no overlap %s vs %s @ %s (dist=%.1f < %.1f)" % [rects[i]["name"], rects[j]["name"], pr["name"], dist, min_dist])
		tc.visible = true
		for pair in [["BtnSkill2", "BtnJump"], ["BtnSkill3", "BtnSpecial"]]:
			var skill := tc.get_node(pair[0]) as Control
			var primary := tc.get_node(pair[1]) as Control
			var sc := skill.get_global_rect().get_center()
			var pc := primary.get_global_rect().get_center()
			assert(tc._pick_touch_button(sc) == skill, "skill center " + str(pair))
			assert(tc._pick_touch_button(pc) == primary, "primary center " + str(pair))
			var towards := sc.direction_to(pc)
			var edge := sc + towards * skill.get_global_rect().size.x * 0.45
			assert(tc._pick_touch_button(edge) == skill, "skill inner edge " + str(pair))
		# 检查左侧摇杆区拒绝挖孔与底部手势条
		assert(not tc._in_joy_zone(Vector2(float(m["left"]) - 5.0, vp.y * 0.6)), "joy rejects left cutout")
		assert(not tc._in_joy_zone(Vector2(vp.x * 0.2, vp.y - float(m["bottom"]) + 5.0)), "joy rejects gesture bar")
		assert(not tc._in_joy_zone(Vector2(vp.x * 0.2, float(m["top"]) + 10.0)), "joy rejects top safe area")
		assert(tc._in_joy_zone(Vector2(float(m["left"]) + 80.0, vp.y * 0.65)), "joy accepts valid zone")
		# 检查 _place_joy_at 钳制和 _release_joy 复位到 _joy_home
		tc._place_joy_at(Vector2(0.0, vp.y))
		var base_sz: Vector2 = tc.joy_base.size if tc.joy_base.size != Vector2.ZERO else Vector2(170.0, 170.0)
		var joy_scale: Vector2 = tc.joy_area.scale
		var half: Vector2 = base_sz * 0.5 * joy_scale
		var center: Vector2 = tc.joy_base.global_position + half
		assert(center.x - half.x >= float(m["left"]) - 0.5, "joy clamp left @ %s" % pr["name"])
		assert(center.y + half.y <= vp.y - float(m["bottom"]) + 0.5, "joy clamp bottom @ %s" % pr["name"])
		tc._release_joy()
		assert(tc.joy_base.position.is_equal_approx(tc._joy_home), "joy returns to _joy_home")

	settings["btn_scale"] = 1.0
	tc.free()


static func _t5_menu_pad_and_dialog(root: Window, tree: SceneTree) -> void:
	var mp: CanvasLayer = load("res://scripts/menu_pad.gd").new()
	var dlg: CanvasLayer = load("res://scripts/dialog_box.gd").new()
	root.add_child(mp)
	root.add_child(dlg)
	dlg.play([{"who": "narr", "text": "对话安全区测试"}])

	for pr in [PRESET_20_9_DUAL, PRESET_16_9_DUAL, PRESET_4_3_DUAL]:
		_apply_preset(pr)
		mp.apply_safe_area()
		dlg.apply_safe_area()
		var vp: Vector2 = pr["vp"]
		var m := SafeAreaHelper.margins(root)
		for entry in mp._keys:
			var key_ctrl: Control = entry["ctrl"]
			var r := _resolve_rect(key_ctrl, vp)
			_assert_in_safe_rect(r, vp, m, "MenuPad:%s@%s" % [entry["action"], pr["name"]])
		assert(dlg._dim.anchor_left == 0.0 and dlg._dim.anchor_top == 0.0 and dlg._dim.anchor_right == 1.0 and dlg._dim.anchor_bottom == 1.0, "Dialog _dim full rect")
		_assert_in_safe_rect(_resolve_rect(dlg._skip, vp), vp, m, "DialogSkip@%s" % pr["name"])
		_assert_in_safe_rect(_resolve_rect(dlg._place_box, vp), vp, m, "DialogPlace@%s" % pr["name"])
		_assert_in_safe_rect(_resolve_rect(dlg._prev_panel, vp), vp, m, "DialogPrev@%s" % pr["name"])
		var main_r := _resolve_rect(dlg._main_panel, vp)
		_assert_in_safe_rect(main_r, vp, m, "DialogMain@%s" % pr["name"])
		assert(main_r.end.y <= vp.y - float(m["bottom"]) - 16.0 + 0.5, "DialogMain leaves 16px above gesture bar")

	dlg._finish()
	tree.paused = false
	dlg.free()
	mp.free()


static func _t6_achievement_and_pause_masks(root: Window, tree: SceneTree) -> void:
	var ap: CanvasLayer = (load("res://scenes/achievement_panel.tscn") as PackedScene).instantiate() as CanvasLayer
	var pm: CanvasLayer = (load("res://scenes/pause_menu.tscn") as PackedScene).instantiate() as CanvasLayer
	root.add_child(ap)
	root.add_child(pm)
	ap.open()
	pm.open()

	for pr in [PRESET_20_9_DUAL, PRESET_4_3_DUAL]:
		_apply_preset(pr)
		ap.apply_safe_area()
		pm.apply_safe_area()
		var vp: Vector2 = pr["vp"]
		var m := SafeAreaHelper.margins(root)
		for pair in [["AchievementPanel", ap], ["PauseMenu", pm]]:
			var label_name: String = pair[0]
			var panel_node: Node = pair[1]
			var bg := panel_node.get_node("Background") as ColorRect
			assert(bg.anchor_left == 0.0 and bg.anchor_top == 0.0 and bg.anchor_right == 1.0 and bg.anchor_bottom == 1.0, "%s bg full anchors" % label_name)
			assert(bg.offset_left == 0.0 and bg.offset_top == 0.0 and bg.offset_right == 0.0 and bg.offset_bottom == 0.0, "%s bg zero offsets" % label_name)
		var ap_r := _resolve_rect(ap.get_node("Panel"), vp)
		_assert_in_safe_rect(ap_r, vp, m, "AchievementPanel@%s" % pr["name"])
		var close_r := _resolve_rect(ap.get_node("CloseButton"), vp)
		_assert_in_safe_rect(close_r, vp, m, "AchievementClose@%s" % pr["name"])
		var pm_r := _resolve_rect(pm._panel_bg, vp)
		_assert_in_safe_rect(pm_r, vp, m, "PauseMenuPanel@%s" % pr["name"])

	ap.close()
	pm.close()
	tree.paused = false
	pm.free()
	ap.free()


static func _t7_preview_scene_loads(root: Window) -> void:
	var sc := load("res://tests/safe_area_preview.tscn") as PackedScene
	assert(sc != null, "safe_area_preview.tscn loads")
	var inst := sc.instantiate()
	assert(inst != null, "safe_area_preview instantiates")
	root.add_child(inst)
	if inst.has_method("run_preset_smoke"):
		inst.run_preset_smoke()
	inst.free()
