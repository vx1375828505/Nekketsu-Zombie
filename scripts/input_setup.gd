extends Node
# 输入映射注册（代码注册，避免手写复杂的事件对象）
# 桌面端：A/D 或方向键移动，W/空格 跳跃，S 下蹲，J/鼠标左键 射击，K 近战，L 必杀，U 收枪/掏枪，I 手雷，R 重开

const PIXEL_FONT := "res://assets/fonts/fusion-pixel-12px-proportional-zh_hans.ttf"
const PIXEL_FONT_KANA := "res://assets/fonts/fusion-pixel-12px-proportional-ja-kana.ttf"


func _ready() -> void:
	_setup_pixel_font()
	_add_key_action("move_left", [KEY_A, KEY_LEFT])
	_add_key_action("move_right", [KEY_D, KEY_RIGHT])
	_add_key_action("jump", [KEY_W, KEY_UP, KEY_SPACE])
	_add_key_action("crouch", [KEY_S, KEY_DOWN])
	_add_key_action("shoot", [KEY_J])
	_add_key_action("melee", [KEY_K])
	_add_key_action("special", [KEY_L])
	_add_key_action("restart", [KEY_R])
	# V3.1 收枪/掏枪、扔手雷
	_add_key_action("holster", [KEY_U])
	_add_key_action("grenade", [KEY_I])
	_add_key_action("use_item", [KEY_O])

	# ---- V1.1 本地双人：P2 键位（小键盘，与 P1 完全不冲突）----
	_add_key_action("p2_move_left", [KEY_KP_4])
	_add_key_action("p2_move_right", [KEY_KP_6])
	_add_key_action("p2_jump", [KEY_KP_8])
	_add_key_action("p2_crouch", [KEY_KP_5])
	_add_key_action("p2_shoot", [KEY_KP_ENTER])
	_add_key_action("p2_melee", [KEY_KP_ADD])
	_add_key_action("p2_special", [KEY_KP_SUBTRACT])
	_add_key_action("p2_restart", [KEY_KP_MULTIPLY])
	_add_key_action("p2_holster", [KEY_KP_7])
	_add_key_action("p2_grenade", [KEY_KP_9])
	_add_key_action("p2_use_item", [KEY_KP_3])

	# 鼠标左键射击只在电脑上开：手机上已打开「触摸模拟鼠标」（让按钮能点），
	# 若也绑定左键，每次摸屏幕（包括推摇杆）都会误触发射击。
	if not DisplayServer.is_touchscreen_available():
		if not InputMap.has_action("shoot"):
			InputMap.add_action("shoot")
		var mb := InputEventMouseButton.new()
		mb.button_index = MOUSE_BUTTON_LEFT
		InputMap.action_add_event("shoot", mb)


func _add_key_action(action: String, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)


# V2.4 像素字体：关掉抗锯齿和微调，字边缘保持一格一格的像素感
func _setup_pixel_font() -> void:
	if not ResourceLoader.exists(PIXEL_FONT):
		return
	var f := load(PIXEL_FONT) as FontFile
	if f == null:
		return
	f.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	f.hinting = TextServer.HINTING_NONE
	f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	if ResourceLoader.exists(PIXEL_FONT_KANA):
		var jp_f := load(PIXEL_FONT_KANA) as FontFile
		if jp_f != null:
			jp_f.antialiasing = TextServer.FONT_ANTIALIASING_NONE
			jp_f.hinting = TextServer.HINTING_NONE
			jp_f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
			f.fallbacks = [jp_f]
	ThemeDB.fallback_font = f
