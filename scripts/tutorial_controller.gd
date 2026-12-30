class_name TutorialController
extends CanvasLayer
# V4.0 新手教学关控制器（第 0 关，路线图 6.1）：
# 依次引导：移动 → 开枪 → 踢/近战 → 收枪/掏枪 → 扔手雷 → 捡东西扔 → 实战演练（击倒 2 只练习丧尸）

signal tutorial_finished(go_story: bool)

const STEPS := [
	{"id": "move", "title": "左右移动", "hint": "拖动左下摇杆 或 按 A / D 左右移动一段距离"},
	{"id": "shoot", "title": "开枪射击", "hint": "按「射击 / J」向正前方开枪"},
	{"id": "melee", "title": "近战拳踢", "hint": "按「拳脚 / K」出拳或飞踢"},
	{"id": "holster", "title": "收枪 / 掏枪", "hint": "按「收枪 / U」切换徒手（跑更快、拳脚更痛）"},
	{"id": "grenade", "title": "投掷手雷", "hint": "按「手雷 / I」扔出范围爆破手雷"},
	{"id": "throw", "title": "捡起东西扔出去", "hint": "走近地上的篮球捡起，再按「手雷 / I」或「射击 / J」扔出！"},
	{"id": "practice", "title": "毕业实战", "hint": "灵活运用刚学的招式，击倒 2 只练习丧尸！"},
]

var _game: Node = null
var _player: Node2D = null
var _step_idx: int = 0
var _done: bool = false
var _start_x: float = 0.0
var _init_gun_drawn: bool = true
var _had_throwable: bool = false
var _practice_spawned: bool = false
var _practice_kills: int = 0
var _step_delay: float = 0.0

var _card: Panel
var _step_lbl: Label
var _hint_lbl: Label
var _bar_fill: ColorRect
var _skip_btn: Button


func _init() -> void:
	layer = 45


func attach(game_node: Node, player_node: Node2D) -> void:
	_game = game_node
	_player = player_node
	if _player != null:
		_start_x = _player.global_position.x
		if "gun_drawn" in _player:
			_init_gun_drawn = bool(_player.gun_drawn)
		if _player.has_signal("shoot_requested"):
			_player.shoot_requested.connect(_on_player_shoot)
		if _player.has_signal("melee_requested"):
			_player.melee_requested.connect(_on_player_melee)
		if _player.has_signal("grenade_requested"):
			_player.grenade_requested.connect(_on_player_grenade)
	_refresh_ui()


func _ready() -> void:
	_build_ui()
	_refresh_ui()


func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_card = Panel.new()
	_card.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_card.offset_left = -360
	_card.offset_right = 360
	_card.offset_top = 74
	_card.offset_bottom = 186
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.08, 0.14, 0.90)
	sb.border_color = Color(1.0, 0.85, 0.22, 1.0)
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(8)
	_card.add_theme_stylebox_override("panel", sb)
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_card)

	_step_lbl = Label.new()
	_step_lbl.position = Vector2(20, 10)
	_step_lbl.size = Vector2(680, 38)
	_step_lbl.add_theme_font_size_override("font_size", 28)
	_step_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.25))
	_step_lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	_step_lbl.add_theme_constant_override("outline_size", 5)
	_step_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(_step_lbl)

	_hint_lbl = Label.new()
	_hint_lbl.position = Vector2(20, 50)
	_hint_lbl.size = Vector2(680, 36)
	_hint_lbl.add_theme_font_size_override("font_size", 22)
	_hint_lbl.add_theme_color_override("font_color", Color.WHITE)
	_hint_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(_hint_lbl)

	var bar_bg := ColorRect.new()
	bar_bg.color = Color(0.2, 0.22, 0.3, 0.9)
	bar_bg.position = Vector2(20, 92)
	bar_bg.size = Vector2(680, 10)
	bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(bar_bg)

	_bar_fill = ColorRect.new()
	_bar_fill.color = Color(0.25, 0.92, 0.58, 1.0)
	_bar_fill.position = Vector2(0, 0)
	_bar_fill.size = Vector2(0, 10)
	_bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_bg.add_child(_bar_fill)

	_skip_btn = Button.new()
	_skip_btn.text = "跳过教学"
	_skip_btn.anchor_left = 1.0
	_skip_btn.anchor_right = 1.0
	_skip_btn.offset_left = -184
	_skip_btn.offset_right = -24
	_skip_btn.offset_top = 80
	_skip_btn.offset_bottom = 130
	UiKit.arcade(_skip_btn, Color(0.85, 0.32, 0.32), 22, Vector2(160, 50))
	_skip_btn.focus_mode = Control.FOCUS_NONE
	_skip_btn.pressed.connect(_finish_tutorial.bind(false))
	root.add_child(_skip_btn)


func current_step_id() -> String:
	if _done or _step_idx >= STEPS.size():
		return ""
	return String(STEPS[_step_idx]["id"])


func is_finished() -> bool:
	return _done


func complete_step(step_id: String) -> void:
	if _done or current_step_id() != step_id:
		return
	PresentationPort.play_sound("pickup", 0.0)
	var fx := PresentationPort.fx(self)
	if fx and fx.has_method("text") and is_instance_valid(_player):
		fx.text(_player.global_position + Vector2(0, -86), "完成!", Color(0.35, 1.0, 0.55))
	_step_idx += 1
	_step_delay = 0.25
	if _step_idx >= STEPS.size():
		_finish_tutorial(true)
		return
	_on_enter_step(current_step_id())
	_refresh_ui()


func _on_enter_step(step_id: String) -> void:
	if _player == null or not is_instance_valid(_player):
		return
	match step_id:
		"holster":
			if "gun_drawn" in _player:
				_init_gun_drawn = bool(_player.gun_drawn)
		"grenade":
			if "weapon_ammo" in _player:
				_player.weapon_ammo["grenade"] = maxi(int(_player.weapon_ammo.get("grenade", 0)), 3)
				if _player.has_method("_refresh_ammo_hud"):
					_player._refresh_ammo_hud()
		"throw":
			_had_throwable = false
			if _game and _game.has_method("spawn_tutorial_throwable"):
				_game.spawn_tutorial_throwable(_player.global_position.x + 110.0)
		"practice":
			if not _practice_spawned and _game and _game.has_method("spawn_tutorial_dummies"):
				_practice_spawned = true
				_practice_kills = 0
				_game.spawn_tutorial_dummies(2)


func _refresh_ui() -> void:
	if _step_lbl == null:
		return
	if _done or _step_idx >= STEPS.size():
		_step_lbl.text = "教学完成！已掌握全部操作"
		_hint_lbl.text = "准备好踏上黄昏町的冒险吧！"
		_bar_fill.size.x = 680.0
		return
	var s: Dictionary = STEPS[_step_idx]
	_step_lbl.text = "新手教学 %d/%d · %s" % [_step_idx + 1, STEPS.size(), String(s["title"])]
	_hint_lbl.text = String(s["hint"])
	_bar_fill.size.x = 680.0 * (float(_step_idx) / float(STEPS.size()))


func _process(delta: float) -> void:
	if _done or _player == null or not is_instance_valid(_player):
		return
	# 教学关保护：血量不低于 35%，避免新手练习时意外阵亡
	if "hp" in _player:
		var max_hp_val := 100
		if _player.has_method("get_max_hp"):
			max_hp_val = int(_player.get_max_hp())
		elif "max_hp" in _player:
			max_hp_val = int(_player.max_hp)
		var floor_hp := maxi(int(max_hp_val * 0.35), 10)
		if int(_player.hp) < floor_hp:
			_player.hp = floor_hp
			if _player.has_signal("hp_changed"):
				_player.hp_changed.emit(_player.hp, max_hp_val)
	if _step_delay > 0.0:
		_step_delay -= delta
		return
	var sid := current_step_id()
	match sid:
		"move":
			if absf(_player.global_position.x - _start_x) >= 80.0:
				complete_step("move")
		"holster":
			if "gun_drawn" in _player and bool(_player.gun_drawn) != _init_gun_drawn:
				complete_step("holster")
		"throw":
			# 检测玩家捡起并扔出物件（或场景中出现飞行中的 Thrown 节点）
			if "carry_item" in _player and String(_player.carry_item) != "":
				_had_throwable = true
			elif _had_throwable:
				complete_step("throw")
			elif _game != null:
				for c in _game.get_children():
					if c is Thrown:
						complete_step("throw")
						break
		"practice":
			if _practice_spawned and get_tree().get_nodes_in_group("zombies").is_empty():
				complete_step("practice")


func _on_player_shoot(_pos: Vector2, _dir: Vector2) -> void:
	if current_step_id() == "shoot":
		complete_step("shoot")


func _on_player_melee(_pos: Vector2, _dir: Vector2) -> void:
	if current_step_id() == "melee":
		complete_step("melee")


func _on_player_grenade(_pos: Vector2, _dir: Vector2) -> void:
	if current_step_id() == "grenade":
		complete_step("grenade")


func _finish_tutorial(completed: bool) -> void:
	if _done:
		return
	_done = true
	if completed:
		GameProfile.set_tutorial_done()
	_refresh_ui()
	if _skip_btn:
		_skip_btn.visible = false
	tutorial_finished.emit(completed)
