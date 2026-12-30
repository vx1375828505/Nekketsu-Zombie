extends CanvasLayer
# HUD V2.0 街机像素风：顶部黑条（角色名+红色横血槽+黄色能量格 / SCORE / INSERT COIN）
# 左下/右下暗灰武器面板（十字图标 + 武器名 + 大弹药数）。全部函数签名与 V1.x 保持兼容。

# ---- 顶部信息条 ----
@onready var score_label: Label = $ScoreLabel
@onready var wave_label: Label = $InfoBar/WaveLabel
@onready var kills_label: Label = $InfoBar/KillsLabel
@onready var coins_label: Label = $InfoBar/CoinsLabel
@onready var time_label: Label = $InfoBar/TimeLabel
@onready var insert_coin_label: Label = $InsertCoinLabel

# ---- P1 血槽 / 能量格 ----
@onready var p1_name_label: Label = $P1Group/NameLabel
@onready var hp_fill: ColorRect = $P1Group/HPFill
@onready var crack_rect: ColorRect = $P1Group/CrackRect
@onready var energy_grid: HBoxContainer = $P1Group/EnergyGrid
@onready var hz_label: Label = $P1Group/HzLabel

# ---- P1 武器面板 ----
@onready var weapon_panel: Control = $WeaponPanel
@onready var weapon_name: Label = $WeaponPanel/WeaponName
@onready var ammo_label: Label = $WeaponPanel/AmmoLabel
@onready var grenade_label: Label = $WeaponPanel/GrenadeLabel

@onready var buff_bar: HBoxContainer = $BuffBar

@onready var game_over: PanelContainer = $GameOver
@onready var final_score: Label = $GameOver/Margin/FinalScore

# ---- P2 镜像 ----
@onready var p2_name_label: Label = $P2Group/NameLabel2
@onready var hp_fill2: ColorRect = $P2Group/HPFill2
@onready var crack_rect2: ColorRect = $P2Group/CrackRect2
@onready var energy_grid2: HBoxContainer = $P2Group/EnergyGrid2
@onready var hz_label2: Label = $P2Group/HzLabel2

@onready var weapon_panel2: Control = $WeaponPanel2
@onready var weapon_name2: Label = $WeaponPanel2/WeaponName2
@onready var ammo_label2: Label = $WeaponPanel2/AmmoLabel2
@onready var grenade_label2: Label = $WeaponPanel2/GrenadeLabel2

# ---- Boss 血条 ----
@onready var boss_bar: Control = $BossHealthBar
@onready var boss_fill: ColorRect = $BossHealthBar/BossFill
@onready var boss_name_label: Label = $BossHealthBar/BossNameLabel
@onready var boss_phase_label: Label = $BossHealthBar/BossPhaseLabel

# 血槽填充几何（P1 血槽在 P1Group 内 offset_left=92，宽 186；P2 宽 126，右锚）
const P1_FILL_X := 92.0
const P1_FILL_W := 186.0
const P2_FILL_X := 42.0
const P2_FILL_W := 126.0
const P1_ENERGY_COUNT := 6
const P2_ENERGY_COUNT := 4
const BUFF_ICON_SIZE := 36.0

const HP_COLOR := Color(0.85, 0.15, 0.15, 1)
const ENERGY_ON := Color(1.0, 0.82, 0.25, 1)
const ENERGY_OFF := Color(0.18, 0.18, 0.22, 1)

const BUFF_COLORS := {
	"sports_drink": Color(0.3, 0.6, 0.95, 1),
	"chili_rice": Color(0.9, 0.25, 0.2, 1),
	"iron_pipe": Color(0.55, 0.55, 0.55, 1),
	"armor_vest": Color(0.3, 0.75, 0.35, 1),
}

var _p1_squares: Array[ColorRect] = []
var _p2_squares: Array[ColorRect] = []
var _energy_tween: Tween = null
var _energy_tween2: Tween = null
var _coin_tween: Tween = null
var _hz_tween: Tween = null
var _hz_tween2: Tween = null

# ---- V3.3 道具状态条（武器框上面一行）：特殊子弹剩余秒数、无敌星、磁铁、道具栏 ----
# V3.4 无尽 / 挑战模式：屏幕上方中间显示「第几波 / 剩几秒 / 击倒几只」
var _mode_label: Label = null


func set_mode_text(t: String) -> void:
	if _mode_label == null:
		_mode_label = Label.new()
		_mode_label.anchor_left = 0.5
		_mode_label.anchor_right = 0.5
		_mode_label.offset_left = MODE_LABEL_BASE.x
		_mode_label.offset_right = MODE_LABEL_BASE.z
		_mode_label.offset_top = MODE_LABEL_BASE.y
		_mode_label.offset_bottom = MODE_LABEL_BASE.w
		_mode_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_mode_label.add_theme_font_size_override("font_size", 24)
		_mode_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
		_mode_label.add_theme_color_override("font_outline_color", Color.BLACK)
		_mode_label.add_theme_constant_override("outline_size", 8)
		add_child(_mode_label)
		_apply_safe_area()
	_mode_label.text = t
	_mode_label.visible = t != ""


var _item_label: Label = null
var _item_player: Node = null


func set_items(p: Node) -> void:
	_item_player = p
	_refresh_items()


func _refresh_items() -> void:
	if _item_label == null:
		_item_label = Label.new()
		# 放在左上武器框正下方（左下角是摇杆，会挡住）
		_item_label.offset_left = ITEM_LABEL_BASE.x
		_item_label.offset_top = ITEM_LABEL_BASE.y
		_item_label.offset_right = ITEM_LABEL_BASE.z
		_item_label.offset_bottom = ITEM_LABEL_BASE.w
		_item_label.add_theme_font_size_override("font_size", 16)
		_item_label.add_theme_color_override("font_outline_color", Color.BLACK)
		_item_label.add_theme_constant_override("outline_size", 6)
		add_child(_item_label)
		_apply_safe_area()
	var p := _item_player
	if p == null or not is_instance_valid(p):
		_item_label.text = ""
		return
	var parts: Array = []
	if String(p.special_ammo) != "" and ItemDefs.SPECIAL_AMMO.has(p.special_ammo):
		parts.append("%s %d秒" % [ItemDefs.SPECIAL_AMMO[p.special_ammo]["name"], int(ceil(p.special_ammo_time))])
	if float(p.star_time) > 0.0:
		parts.append("无敌 %d秒" % int(ceil(p.star_time)))
	if float(p.magnet_time) > 0.0:
		parts.append("磁铁 %d秒" % int(ceil(p.magnet_time)))
	if "active_element" in p and String(p.active_element) != "" and float(p.element_time) > 0.0:
		var ed := ElementDefs.get_element(String(p.active_element))
		if not ed.is_empty():
			parts.append("【%s】%d秒" % [String(ed["title"]), int(ceil(float(p.element_time)))])
	if "super_armor_time" in p and float(p.super_armor_time) > 0.0:
		parts.append("霸体 %d秒" % int(ceil(float(p.super_armor_time))))
	if "shadow_cloak_time" in p and float(p.shadow_cloak_time) > 0.0:
		parts.append("残影 %d秒" % int(ceil(float(p.shadow_cloak_time))))
	if not (p.bag as Array).is_empty():
		var names: Array = []
		for id in p.bag:
			names.append(String(ItemDefs.get_item(id).get("name", id)))
		parts.append("道具栏：" + "、".join(names))
	# V4.0 界面防乱：最多展示 3 个核心状态胶囊，超长截断保持画面清爽
	if parts.size() > 3:
		parts.resize(3)
	var line1 := " · ".join(parts)
	_item_label.text = (line1 + "\n" + _bounty_text) if (_bounty_text != "" and line1 != "") else (line1 if line1 != "" else _bounty_text)
	var col := Color(1.0, 0.9, 0.4)
	if String(p.special_ammo) != "" and ItemDefs.SPECIAL_AMMO.has(p.special_ammo):
		col = ItemDefs.SPECIAL_AMMO[p.special_ammo]["color"]
	_item_label.add_theme_color_override("font_color", col)


var _item_refresh_t := 0.0
var _fps_label: Label = null
var _fps_refresh_t := 0.0


func apply_hud_settings() -> void:
	var show_fps := bool(ProfilePort.setting("show_fps", false))
	if show_fps and _fps_label == null:
		_fps_label = Label.new()
		_fps_label.name = "FpsLabel"
		_fps_label.anchor_left = 1.0
		_fps_label.anchor_right = 1.0
		_fps_label.offset_left = FPS_LABEL_BASE.x
		_fps_label.offset_right = FPS_LABEL_BASE.z
		_fps_label.offset_top = FPS_LABEL_BASE.y
		_fps_label.offset_bottom = FPS_LABEL_BASE.w
		_fps_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_fps_label.add_theme_font_size_override("font_size", 18)
		_fps_label.add_theme_color_override("font_color", Color(0.45, 1.0, 0.55))
		_fps_label.add_theme_color_override("font_outline_color", Color.BLACK)
		_fps_label.add_theme_constant_override("outline_size", 5)
		add_child(_fps_label)
		_apply_safe_area()
	if _fps_label:
		_fps_label.visible = show_fps


func _process(delta: float) -> void:
	_item_refresh_t -= delta
	if _item_refresh_t <= 0.0 and _item_player != null:
		_item_refresh_t = 0.25
		_refresh_items()
	if _fps_label and _fps_label.visible:
		_fps_refresh_t -= delta
		if _fps_refresh_t <= 0.0:
			_fps_refresh_t = 0.3
			_fps_label.text = "%d FPS" % Engine.get_frames_per_second()


const SHORT_NAMES := {
	"pompadour": "急使",
	"fighter": "铁拳",
	"sprinter": "稲妻",
	"tank": "雷神",
	"bosozoku": "黒雷",
	"kid": "小侠",
	"thunder_courier": "急使",
	"thunder_fist": "铁拳",
	"thunder_dash": "稲妻",
	"thunder_guard": "雷神",
	"thunder_crow": "黒雷",
}


static func _short_name_for(char_id: String) -> String:
	if SHORT_NAMES.has(char_id):
		return String(SHORT_NAMES[char_id])
	var ml := Engine.get_main_loop() as SceneTree
	var cd := ml.root.get_node_or_null("CharacterData") if (ml and ml.root) else null
	if cd and cd.has_method("get_character"):
		var full := String(cd.get_character(char_id).get("name", ""))
		if full != "":
			return full.left(2)
	return "急使"


func refresh_character_names() -> void:
	var cd := PresentationPort.character_data(self)
	if cd == null or not cd.has_method("get_selected"):
		return
	var p1_id := String(cd.get_selected(1))
	if p1_name_label:
		p1_name_label.text = _short_name_for(p1_id)
	var p2_id := String(cd.get_selected(2))
	if p2_name_label:
		p2_name_label.text = _short_name_for(p2_id)


func set_player_name(short_name: String, p_index: int = 1) -> void:
	if p_index == 1 and p1_name_label:
		p1_name_label.text = short_name
	elif p_index == 2 and p2_name_label:
		p2_name_label.text = short_name


func _ready() -> void:
	game_over.visible = false
	_collect_squares()
	refresh_character_names()
	_start_coin_blink()
	_apply_mobile_layout()
	_capture_safe_area_bases()
	var vp := get_viewport()
	if vp and not vp.size_changed.is_connected(_apply_safe_area):
		vp.size_changed.connect(_apply_safe_area)
	_apply_safe_area()
	apply_hud_settings()


# V2.4 手机布局重排：屏幕下方只留摇杆和按键，信息全部挪到上方，互不遮挡。
# - 1P 武器面板：左下 → 左上（顶部黑条下方），缩小到 70%
# - 2P 武器面板：隐藏（2P 是电脑队友，玩家不需要看它的弹药）
# - 波次/击倒/金币/时间：底部中间 → 顶部中间（Boss 血条下方）
const WEAPON_PANEL_SCALE := 0.7
func _apply_mobile_layout() -> void:
	var wp_w := weapon_panel.offset_right - weapon_panel.offset_left
	var wp_h := weapon_panel.offset_bottom - weapon_panel.offset_top
	weapon_panel.anchor_top = 0.0
	weapon_panel.anchor_bottom = 0.0
	weapon_panel.offset_left = 16.0
	weapon_panel.offset_top = 66.0
	weapon_panel.offset_right = 16.0 + wp_w
	weapon_panel.offset_bottom = 66.0 + wp_h
	weapon_panel.scale = Vector2(WEAPON_PANEL_SCALE, WEAPON_PANEL_SCALE)
	weapon_panel2.visible = false
	var ib := $InfoBar as HBoxContainer
	ib.anchor_top = 0.0
	ib.anchor_bottom = 0.0
	ib.offset_top = 100.0
	ib.offset_bottom = 120.0
	ib.alignment = BoxContainer.ALIGNMENT_CENTER
	for lbl in ib.get_children():
		if lbl is Label:
			lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
			lbl.add_theme_constant_override("outline_size", 5)

func _collect_squares() -> void:
	for c in energy_grid.get_children():
		if c is ColorRect:
			_p1_squares.append(c)
	for c in energy_grid2.get_children():
		if c is ColorRect:
			_p2_squares.append(c)

# INSERT COIN 街机闪烁
func _start_coin_blink() -> void:
	_coin_tween = create_tween().set_loops()
	_coin_tween.tween_property(insert_coin_label, "modulate:a", 0.25, 0.6).set_trans(Tween.TRANS_SINE)
	_coin_tween.tween_property(insert_coin_label, "modulate:a", 1.0, 0.6).set_trans(Tween.TRANS_SINE)

const MODE_LABEL_BASE := Vector4(-360.0, 56.0, 360.0, 88.0)
const ITEM_LABEL_BASE := Vector4(16.0, 132.0, 640.0, 186.0)
const FPS_LABEL_BASE := Vector4(-130.0, 66.0, -14.0, 92.0)

var _safe_bases: Dictionary = {}
var _safe_bases_ready: bool = false


func _capture_safe_area_bases() -> void:
	_safe_bases = {
		"TopBarBg": SafeAreaHelper.capture_offsets($TopBarBg),
		"P1Group": SafeAreaHelper.capture_offsets($P1Group),
		"P2Group": SafeAreaHelper.capture_offsets($P2Group),
		"insert_coin_label": SafeAreaHelper.capture_offsets(insert_coin_label),
		"score_label": SafeAreaHelper.capture_offsets(score_label),
		"weapon_panel": SafeAreaHelper.capture_offsets(weapon_panel),
		"weapon_panel2": SafeAreaHelper.capture_offsets(weapon_panel2),
		"InfoBar": SafeAreaHelper.capture_offsets($InfoBar),
		"buff_bar": SafeAreaHelper.capture_offsets(buff_bar),
		"boss_bar": SafeAreaHelper.capture_offsets(boss_bar),
		"game_over": SafeAreaHelper.capture_offsets(game_over),
	}
	_safe_bases_ready = true


func apply_safe_area() -> void:
	_apply_safe_area()


# 安全区适配：基于首次记录的基准偏移成对幂等平移，避免双横屏反转/分屏变化时累计漂移。
func _apply_safe_area() -> void:
	if not _safe_bases_ready:
		_capture_safe_area_bases()
	var m := SafeAreaHelper.margins(get_viewport())
	var left_m := float(m["left"])
	var top_m := float(m["top"])
	var right_m := float(m["right"])
	var bottom_m := float(m["bottom"])
	# TopBarBg 保持全宽铺满左右挖孔区，底边随 top_m 下延消除黑缝
	var top_base: Vector4 = _safe_bases["TopBarBg"]
	$TopBarBg.offset_left = top_base.x
	$TopBarBg.offset_top = top_base.y
	$TopBarBg.offset_right = top_base.z
	$TopBarBg.offset_bottom = top_base.w + top_m
	# P1 组（左上）
	SafeAreaHelper.apply_shifted_offsets($P1Group, _safe_bases["P1Group"], left_m, top_m)
	# P2 组（右上）
	SafeAreaHelper.apply_shifted_offsets($P2Group, _safe_bases["P2Group"], -right_m, top_m)
	SafeAreaHelper.apply_shifted_offsets(insert_coin_label, _safe_bases["insert_coin_label"], -right_m, top_m)
	SafeAreaHelper.apply_shifted_offsets(score_label, _safe_bases["score_label"], 0.0, top_m)
	# 左上武器面板（V2.4 已挪到顶部）与右下 2P 武器面板
	SafeAreaHelper.apply_shifted_offsets(weapon_panel, _safe_bases["weapon_panel"], left_m, top_m)
	SafeAreaHelper.apply_shifted_offsets(weapon_panel2, _safe_bases["weapon_panel2"], -right_m, -bottom_m)
	var info_dy := -bottom_m if $InfoBar.anchor_top > 0.5 else top_m
	SafeAreaHelper.apply_shifted_offsets($InfoBar, _safe_bases["InfoBar"], 0.0, info_dy)
	# buff 区与 Boss 血条
	SafeAreaHelper.apply_shifted_offsets(buff_bar, _safe_bases["buff_bar"], -right_m, top_m)
	SafeAreaHelper.apply_shifted_offsets(boss_bar, _safe_bases["boss_bar"], 0.0, top_m)
	# 懒创建标签同样遵守当前安全区
	if _mode_label != null and is_instance_valid(_mode_label):
		SafeAreaHelper.apply_shifted_offsets(_mode_label, MODE_LABEL_BASE, 0.0, top_m)
	if _item_label != null and is_instance_valid(_item_label):
		SafeAreaHelper.apply_shifted_offsets(_item_label, ITEM_LABEL_BASE, left_m, top_m)
	if _fps_label != null and is_instance_valid(_fps_label):
		SafeAreaHelper.apply_shifted_offsets(_fps_label, FPS_LABEL_BASE, -right_m, top_m)

# ==================== P1 ====================
func set_hp(v: int, m: int) -> void:
	var pct := 1.0
	if m > 0:
		pct = float(v) / float(m)
	pct = clampf(pct, 0.0, 1.0)
	# 红色横条：左锚定，按比例缩短
	hp_fill.offset_left = P1_FILL_X
	hp_fill.offset_right = P1_FILL_X + P1_FILL_W * pct
	crack_rect.visible = pct < 0.3
	crack_rect.modulate.a = 1.0

func set_energy(v: float, m: float) -> void:
	var pct := 0.0
	if m > 0.0:
		pct = clampf(v / m, 0.0, 1.0)
	var filled := int(round(pct * _p1_squares.size()))
	for i in _p1_squares.size():
		_p1_squares[i].color = ENERGY_ON if i < filled else ENERGY_OFF
	# 满能量闪烁
	if pct >= 1.0:
		if _energy_tween == null or not _energy_tween.is_running():
			_energy_tween = create_tween().set_loops()
			_energy_tween.tween_property(energy_grid, "modulate", Color(1.4, 1.2, 0.6), 0.4).set_trans(Tween.TRANS_SINE)
			_energy_tween.tween_property(energy_grid, "modulate", Color(1, 1, 1), 0.4).set_trans(Tween.TRANS_SINE)
	else:
		if _energy_tween != null and _energy_tween.is_running():
			_energy_tween.kill()
		energy_grid.modulate = Color(1, 1, 1)

# V2.4 武器名显示中文、无限弹药显示 ∞（原先显示 pistol、-1/-1）
const WEAPON_NAMES := {
	"pistol": "手枪", "machine_gun": "机关枪", "shotgun": "霰弹枪", "grenade": "手雷",
	"iron_pipe": "铁管", "tire": "轮胎", "trash_lid": "垃圾桶盖", "fist": "空手（拳脚 ×1.3）", "flamer": "喷火器", "rocket": "火箭筒", "laser": "激光枪", "chainsaw": "电锯",
}

static func _weapon_text(id: String) -> String:
	return WEAPON_NAMES.get(id, id)

static func _ammo_text(v: int, m: int) -> String:
	if m < 0 or v < 0:
		return "∞"
	return "%d/%d" % [v, m]

func set_ammo(v: int, m: int) -> void:
	ammo_label.text = _ammo_text(v, m)

func set_wave(w: int) -> void:
	wave_label.text = "第 %d 波" % w

func set_score(s: int) -> void:
	score_label.text = "SCORE %d" % s

func set_kills(k: int) -> void:
	kills_label.text = "击倒 %d" % k

func set_coins(amount: int) -> void:
	coins_label.text = "金币 %d" % amount

func set_time(t: float) -> void:
	var secs := int(t)
	if secs < 60:
		time_label.text = "%ds" % secs
	else:
		var mm := secs / 60
		var ss := secs % 60
		time_label.text = "%02d:%02d" % [mm, ss]

func set_weapon(name: String) -> void:
	weapon_name.text = _weapon_text(name)

func set_grenades(count: int) -> void:
	grenade_label.text = "手雷 x%d" % count

func set_buffs(active: Array) -> void:
	for child in buff_bar.get_children():
		child.queue_free()
	var count: int = mini(active.size(), 4)
	buff_bar.visible = count > 0
	for i in count:
		var entry: Dictionary = active[i]
		var buff_name: String = str(entry.get("name", ""))
		var remaining: float = float(entry.get("remaining", 0.0))
		var color: Color = BUFF_COLORS.get(buff_name, Color(0.7, 0.7, 0.7, 1))
		var item := Control.new()
		item.custom_minimum_size = Vector2(BUFF_ICON_SIZE, 54.0)
		var icon := ColorRect.new()
		icon.color = color
		icon.position = Vector2(0, 0)
		icon.size = Vector2(BUFF_ICON_SIZE, BUFF_ICON_SIZE)
		item.add_child(icon)
		var timer_lbl := Label.new()
		timer_lbl.text = "%ds" % int(ceil(remaining))
		timer_lbl.position = Vector2(0, BUFF_ICON_SIZE + 2)
		timer_lbl.size = Vector2(BUFF_ICON_SIZE, 14)
		timer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		timer_lbl.add_theme_font_size_override("font_size", 12)
		timer_lbl.add_theme_color_override("font_color", Color(1, 1, 1, 0.95))
		item.add_child(timer_lbl)
		buff_bar.add_child(item)

func show_game_over(s: int, w: int) -> void:
	final_score.text = "分数 %d · 撑到第 %d 波" % [s, w]
	_ensure_game_over_buttons()
	game_over.visible = true
	if _go_retry:
		_go_retry.grab_focus.call_deferred()


# V3.0 结算框加两个大按钮：「再来一次」「回主菜单」，能点，也能用方向键 + 确认选
var _go_retry: Button = null

func _ensure_game_over_buttons() -> void:
	if _go_retry != null:
		return
	var margin := game_over.get_node_or_null("Margin") as MarginContainer
	if margin == null:
		return
	game_over.offset_top = -150
	game_over.offset_bottom = 150
	game_over.offset_left = -320
	game_over.offset_right = 320
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 22)
	margin.remove_child(final_score)
	vb.add_child(final_score)
	final_score.add_theme_font_size_override("font_size", 30)
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 24)
	_go_retry = Button.new()
	_go_retry.text = "再来一次"
	UiKit.arcade(_go_retry, Color(1.0, 0.82, 0.18), 28, Vector2(230, 70))
	_go_retry.set_meta("default_focus", true)
	_go_retry.pressed.connect(func() -> void:
		var g := get_tree().current_scene
		if g and g.has_method("_restart_game"):
			g._restart_game())
	var home := Button.new()
	home.text = "回主菜单"
	UiKit.arcade(home, Color(0.25, 0.55, 1.0), 28, Vector2(230, 70))
	home.pressed.connect(func() -> void:
		get_tree().paused = false
		PresentationPort.economy(self).reset()
		var fx := PresentationPort.fx(self)
		if fx:
			fx.change_scene("res://scenes/title.tscn")
		else:
			get_tree().change_scene_to_file("res://scenes/title.tscn"))
	hb.add_child(_go_retry)
	hb.add_child(home)
	vb.add_child(hb)
	margin.add_child(vb)
	game_over.process_mode = Node.PROCESS_MODE_ALWAYS

func hide_game_over() -> void:
	game_over.visible = false

# ==================== P2 ====================
func set_hp_p2(v: int, m: int) -> void:
	var pct := 1.0
	if m > 0:
		pct = float(v) / float(m)
	pct = clampf(pct, 0.0, 1.0)
	# P2 血槽右锚定，从右侧消耗
	hp_fill2.offset_left = P2_FILL_X + P2_FILL_W * (1.0 - pct)
	hp_fill2.offset_right = P2_FILL_X + P2_FILL_W
	crack_rect2.visible = pct < 0.3

func set_energy_p2(v: float, m: float) -> void:
	var pct := 0.0
	if m > 0.0:
		pct = clampf(v / m, 0.0, 1.0)
	var filled := int(round(pct * _p2_squares.size()))
	for i in _p2_squares.size():
		_p2_squares[i].color = ENERGY_ON if i < filled else ENERGY_OFF
	if pct >= 1.0:
		if _energy_tween2 == null or not _energy_tween2.is_running():
			_energy_tween2 = create_tween().set_loops()
			_energy_tween2.tween_property(energy_grid2, "modulate", Color(0.8, 1.0, 1.4), 0.4).set_trans(Tween.TRANS_SINE)
			_energy_tween2.tween_property(energy_grid2, "modulate", Color(1, 1, 1), 0.4).set_trans(Tween.TRANS_SINE)
	else:
		if _energy_tween2 != null and _energy_tween2.is_running():
			_energy_tween2.kill()
		energy_grid2.modulate = Color(1, 1, 1)

func set_ammo_p2(v: int, m: int) -> void:
	ammo_label2.text = _ammo_text(v, m)

func set_weapon_p2(name: String) -> void:
	weapon_name2.text = _weapon_text(name)

func set_grenades_p2(count: int) -> void:
	grenade_label2.text = "手雷 x%d" % count

func set_buffs_p2(active: Array) -> void:
	pass

# ==================== 半尸化 ====================
func set_half_zombie(active: bool, p_index: int = 1) -> void:
	if p_index == 1:
		if active:
			hz_label.visible = true
			hz_label.modulate = Color(0.4, 1.0, 0.4, 1.0)
			if _hz_tween != null and _hz_tween.is_running():
				_hz_tween.kill()
			_hz_tween = create_tween().set_loops()
			_hz_tween.tween_property(hz_label, "modulate:a", 0.9, 0.5).set_trans(Tween.TRANS_SINE)
			_hz_tween.tween_property(hz_label, "modulate:a", 0.3, 0.5).set_trans(Tween.TRANS_SINE)
		else:
			if _hz_tween != null and _hz_tween.is_running():
				_hz_tween.kill()
			hz_label.visible = false
	else:
		if active:
			hz_label2.visible = true
			hz_label2.modulate = Color(0.4, 1.0, 0.4, 1.0)
			if _hz_tween2 != null and _hz_tween2.is_running():
				_hz_tween2.kill()
			_hz_tween2 = create_tween().set_loops()
			_hz_tween2.tween_property(hz_label2, "modulate:a", 0.9, 0.5).set_trans(Tween.TRANS_SINE)
			_hz_tween2.tween_property(hz_label2, "modulate:a", 0.3, 0.5).set_trans(Tween.TRANS_SINE)
		else:
			if _hz_tween2 != null and _hz_tween2.is_running():
				_hz_tween2.kill()
			hz_label2.visible = false

# ==================== Boss 血条 ====================
func show_boss_bar(boss_name: String, max_hp: int) -> void:
	boss_name_label.text = boss_name
	boss_name_label.offset_right = 636.0
	boss_name_label.add_theme_font_size_override("font_size", 14 if boss_name.length() > 12 else 16)
	boss_phase_label.text = "阶段 1/3"
	_set_boss_fill_ratio(1.0)
	boss_bar.visible = true

func set_boss_hp(current: int, max: int, phase: int) -> void:
	var pct := 1.0
	if max > 0:
		pct = float(current) / float(max)
	pct = clampf(pct, 0.0, 1.0)
	_set_boss_fill_ratio(pct)
	boss_phase_label.text = "阶段 %d/3" % phase

func hide_boss_bar() -> void:
	boss_bar.visible = false

func _set_boss_fill_ratio(pct: float) -> void:
	var BAR_W := 800.0
	boss_fill.offset_left = 0.0
	boss_fill.offset_right = BAR_W * pct


var _bounty_text: String = ""


func set_bounty_text(txt: String) -> void:
	_bounty_text = txt
	_refresh_items()
