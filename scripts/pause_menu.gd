extends CanvasLayer
# 暂停菜单 UI（V1.4）：暂停/继续/重开/成就/商店/返回主菜单。
# process_mode=ALWAYS（process_mode=3），游戏暂停时仍可交互；按钮均为 Button，触屏可点。
# 音量项为简化标签（Godot 音频总线较复杂，V1.2 仅显示 100%，不做实际滑块）。
# V1.4：2P 始终为 AI 队友，移除人机队友开关按钮。

@onready var resume_button: Button = $ButtonContainer/ResumeButton
@onready var restart_button: Button = $ButtonContainer/RestartButton
@onready var achievements_button: Button = $ButtonContainer/AchievementsButton
@onready var shop_button: Button = $ButtonContainer/ShopButton
@onready var main_menu_button: Button = $ButtonContainer/MainMenuButton
@onready var close_button: Button = $CloseButton

var _panel_bg: Panel = null
var _safe_bases: Dictionary = {}
var _safe_bases_ready: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	resume_button.pressed.connect(_on_resume)
	restart_button.pressed.connect(_on_restart)
	achievements_button.pressed.connect(_on_achievements)
	shop_button.pressed.connect(_on_shop)
	main_menu_button.pressed.connect(_on_main_menu)
	close_button.pressed.connect(_on_resume)
	# V3.0 磨砂玻璃背景 + 半透明面板（替换原来的紫色贴图面板）
	var bg := get_node_or_null("Background") as ColorRect
	if bg:
		UiKit.frost(bg)
		bg.mouse_filter = Control.MOUSE_FILTER_STOP
	for n in ["Panel", "PanelBgTex"]:
		var c := get_node_or_null(n) as CanvasItem
		if c:
			c.visible = false
	var pnl := UiKit.add_panel(self, Rect2(-210, -250, 420, 480))
	move_child(pnl, 1)
	_panel_bg = pnl
	var title := get_node_or_null("TitleLabel") as Label
	if title:
		UiKit.title_label(title, Color(1.0, 0.85, 0.2), 40, 10)
		title.offset_top = -238
		title.offset_bottom = -180
	# V3.0 街机风大按钮，方向键能上下选、确认键按下
	var cols := [Color(1.0, 0.82, 0.18), Color(0.95, 0.35, 0.35), Color(0.3, 0.75, 0.45), Color(0.25, 0.55, 1.0), Color(0.6, 0.6, 0.68)]
	var btns := [resume_button, restart_button, achievements_button, shop_button, main_menu_button]
	for i in btns.size():
		UiKit.arcade(btns[i], cols[i], 24, Vector2(300, 50))
	# V3.5 设置（音量、震动、按键大小、画质）
	var set_btn := Button.new()
	set_btn.name = "SettingsButton"
	set_btn.text = "设置"
	UiKit.arcade(set_btn, Color(0.55, 0.45, 0.85), 24, Vector2(300, 50))
	set_btn.pressed.connect(func() -> void:
		var sp := SettingsPanel.new()
		add_child(sp)
		sp.closed.connect(func() -> void: set_btn.grab_focus()))
	var bc := get_node_or_null("ButtonContainer")
	if bc:
		bc.add_child(set_btn)
		bc.move_child(set_btn, 3)
	resume_button.set_meta("default_focus", true)
	close_button.focus_mode = Control.FOCUS_NONE
	close_button.visible = false     # 「继续游戏」就是关闭，不再重复
	var vol := find_child("VolumeLabel", true, false) as CanvasItem
	if vol:
		vol.visible = false            # 音量只是个摆设文字（没有真的调节），先藏起来
	var box := get_node_or_null("ButtonContainer") as BoxContainer
	if box:
		box.add_theme_constant_override("separation", 10)
		box.offset_top = -170
		box.offset_left = -150
		box.offset_right = 150
	_capture_safe_area_bases()
	var vp := get_viewport()
	if vp and not vp.size_changed.is_connected(_apply_safe_area):
		vp.size_changed.connect(_apply_safe_area)
	_apply_safe_area()


func _capture_safe_area_bases() -> void:
	_safe_bases = {
		"panel": SafeAreaHelper.capture_offsets(_panel_bg),
		"title": SafeAreaHelper.capture_offsets(get_node_or_null("TitleLabel") as Control),
		"box": SafeAreaHelper.capture_offsets(get_node_or_null("ButtonContainer") as Control),
	}
	_safe_bases_ready = true


func apply_safe_area() -> void:
	_apply_safe_area()


func _apply_safe_area() -> void:
	var bg := get_node_or_null("Background") as ColorRect
	if bg:
		bg.anchor_left = 0.0
		bg.anchor_top = 0.0
		bg.anchor_right = 1.0
		bg.anchor_bottom = 1.0
		bg.offset_left = 0.0
		bg.offset_top = 0.0
		bg.offset_right = 0.0
		bg.offset_bottom = 0.0
	if not _safe_bases_ready:
		_capture_safe_area_bases()
	var m := SafeAreaHelper.margins(get_viewport())
	var cx := (float(m["left"]) - float(m["right"])) * 0.5
	var cy := (float(m["top"]) - float(m["bottom"])) * 0.5
	SafeAreaHelper.apply_shifted_offsets(_panel_bg, _safe_bases["panel"], cx, cy)
	SafeAreaHelper.apply_shifted_offsets(get_node_or_null("TitleLabel") as Control, _safe_bases["title"], cx, cy)
	SafeAreaHelper.apply_shifted_offsets(get_node_or_null("ButtonContainer") as Control, _safe_bases["box"], cx, cy)


func open() -> void:
	_apply_safe_area()
	visible = true
	resume_button.grab_focus.call_deferred()


func close() -> void:
	visible = false


# 查找游戏主节点（当前场景根即 Game），找不到返回 null
func _get_game() -> Node:
	var cs := get_tree().current_scene
	if cs and (cs.has_method("toggle_pause") or cs.has_method("_restart_game") or cs.has_method("_toggle_shop")):
		return cs
	return null


func _on_resume() -> void:
	close()
	var g := _get_game()
	if g and g.has_method("toggle_pause"):
		g.toggle_pause()


func _on_restart() -> void:
	close()
	var g := _get_game()
	if g and g.has_method("_restart_game"):
		g._restart_game()


func _on_achievements() -> void:
	# Achievements Autoload 已自带 _toggle_panel()（H 键同款），暂停下仍可打开
	var ach := PresentationPort.achievements(self)
	if ach and ach.has_method("_toggle_panel"):
		ach._toggle_panel()
	else:
		print("V1.2 暂停菜单：Achievements 不可用")


func _on_shop() -> void:
	close()
	var g := _get_game()
	if g == null:
		return
	if g.has_method("_toggle_shop"):
		g._toggle_shop()
	# 商店接管暂停状态（shop.open 内部 set paused=true），重置 is_paused 标志避免状态残留
	if "is_paused" in g:
		g.set("is_paused", false)


func _on_main_menu() -> void:
	close()
	get_tree().paused = false
	var eco := PresentationPort.economy(self)
	if eco:
		eco.reset()
	var _fx := PresentationPort.fx(self)
	if _fx:
		_fx.change_scene("res://scenes/select.tscn")


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	# 桌面端 R（restart 动作）或 ESC：继续游戏
	if event.is_action_pressed("restart") or event.is_action_pressed("ui_cancel"):
		# 成就面板开着时，返回键先关成就面板（由成就面板自己处理）
		var ach := PresentationPort.achievements(self)
		if event.is_action_pressed("ui_cancel") and ach and ach.get("_panel") and ach._panel.visible:
			return
		_on_resume()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		_on_resume()
