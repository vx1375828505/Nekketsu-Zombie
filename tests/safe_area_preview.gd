extends Node2D
# 安卓横屏安全区实时预览场景（仅用于研发/验收调试，不改动生产场景）。
# 运行：打开 res://tests/safe_area_preview.tscn 按 F6 运行，或命令行 godot --path . res://tests/safe_area_preview.tscn

const PRESETS := [
	{"name": "16:9 无挖孔", "vp": Vector2(1280, 720), "safe": Rect2(0, 0, 1280, 720), "xf": Transform2D.IDENTITY},
	{"name": "20:9 90° 左挖孔+手势条", "vp": Vector2(1600, 720), "safe": Rect2(90, 72, 2250, 942), "xf": Transform2D(Vector2(1.5, 0), Vector2(0, 1.5), Vector2.ZERO)},
	{"name": "20:9 270° 右挖孔+手势条", "vp": Vector2(1600, 720), "safe": Rect2(60, 72, 2250, 942), "xf": Transform2D(Vector2(1.5, 0), Vector2(0, 1.5), Vector2.ZERO)},
	{"name": "4:3 折叠屏双挖孔", "vp": Vector2(960, 720), "safe": Rect2(60, 48, 840, 628), "xf": Transform2D.IDENTITY},
]

var _preset_idx := 0
var _btn_scale := 1.0
var _hud: CanvasLayer
var _tc: CanvasLayer
var _mp: CanvasLayer
var _ap: CanvasLayer
var _pm: CanvasLayer
var _overlay_layer: CanvasLayer
var _overlay: Control
var _status: Label


func _ready() -> void:
	_hud = load("res://scenes/hud.tscn").instantiate()
	_tc = load("res://scenes/touch_controls.tscn").instantiate()
	_mp = load("res://scripts/menu_pad.gd").new()
	_ap = load("res://scenes/achievement_panel.tscn").instantiate()
	_pm = load("res://scenes/pause_menu.tscn").instantiate()
	add_child(_hud)
	add_child(_tc)
	add_child(_mp)
	add_child(_ap)
	add_child(_pm)
	_hud.set_mode_text("安全区预览")
	_hud.set_bounty_text("按 1-4 切预设 | S 缩放 | A 成就 | P 暂停 | M 菜单键 | R 5次旋转")
	_mp.visible = false
	_build_overlay()
	_apply_current()


func _build_overlay() -> void:
	_overlay_layer = CanvasLayer.new()
	_overlay_layer.layer = 100
	add_child(_overlay_layer)
	_overlay = _SafeFrame.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay_layer.add_child(_overlay)
	_status = Label.new()
	_status.anchor_left = 0.5
	_status.anchor_right = 0.5
	_status.offset_left = -360
	_status.offset_right = 360
	_status.offset_top = 180
	_status.offset_bottom = 220
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.add_theme_font_size_override("font_size", 20)
	_status.add_theme_color_override("font_color", Color(0.7, 1.0, 0.7))
	_status.add_theme_color_override("font_outline_color", Color.BLACK)
	_status.add_theme_constant_override("outline_size", 6)
	_overlay_layer.add_child(_status)


func _apply_current() -> void:
	var pr: Dictionary = PRESETS[_preset_idx]
	SafeAreaHelper.set_test_override(pr["safe"], Rect2(Vector2.ZERO, pr["vp"]), pr["xf"])
	GameProfile.data()["settings"]["btn_scale"] = _btn_scale
	_tc.apply_button_scale()
	for n in [_hud, _tc, _mp, _ap, _pm]:
		if n and n.has_method("apply_safe_area"):
			n.apply_safe_area()
	var m := SafeAreaHelper.margins(get_viewport())
	if _overlay:
		_overlay.update_box(pr["vp"], m)
	if _status:
		_status.text = "%s | scale=%.1f | L=%.0f T=%.0f R=%.0f B=%.0f" % [pr["name"], _btn_scale, m["left"], m["top"], m["right"], m["bottom"]]


func run_preset_smoke() -> void:
	for i in PRESETS.size():
		_preset_idx = i
		_apply_current()
	_btn_scale = 1.3
	_apply_current()
	SafeAreaHelper.clear_test_override()


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	match event.keycode:
		KEY_1:
			_preset_idx = 0
			_apply_current()
		KEY_2:
			_preset_idx = 1
			_apply_current()
		KEY_3:
			_preset_idx = 2
			_apply_current()
		KEY_4:
			_preset_idx = 3
			_apply_current()
		KEY_S:
			_btn_scale = 1.3 if _btn_scale < 1.15 else 1.0
			_apply_current()
		KEY_A:
			if _ap.visible:
				_ap.close()
			else:
				_ap.open()
		KEY_P:
			if _pm.visible:
				_pm.close()
			else:
				_pm.open()
		KEY_M:
			_mp.visible = not _mp.visible
		KEY_R:
			for _i in 5:
				_preset_idx = 1
				_apply_current()
				_preset_idx = 2
				_apply_current()


func _exit_tree() -> void:
	SafeAreaHelper.clear_test_override()


class _SafeFrame extends Control:
	var _vp := Vector2(1280, 720)
	var _m := {"left": 0.0, "top": 0.0, "right": 0.0, "bottom": 0.0}

	func update_box(vp: Vector2, m: Dictionary) -> void:
		_vp = vp
		_m = m
		queue_redraw()

	func _draw() -> void:
		var danger := Color(1.0, 0.2, 0.2, 0.22)
		var l := float(_m["left"])
		var t := float(_m["top"])
		var r := float(_m["right"])
		var b := float(_m["bottom"])
		if l > 0.0:
			draw_rect(Rect2(0, 0, l, _vp.y), danger)
		if r > 0.0:
			draw_rect(Rect2(_vp.x - r, 0, r, _vp.y), danger)
		if t > 0.0:
			draw_rect(Rect2(0, 0, _vp.x, t), danger)
		if b > 0.0:
			draw_rect(Rect2(0, _vp.y - b, _vp.x, b), danger)
		draw_rect(Rect2(l, t, _vp.x - l - r, _vp.y - t - b), Color(0.25, 1.0, 0.35, 0.85), false, 3.0)
