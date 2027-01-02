class_name CodexPanel
extends CanvasLayer
# V3.4 图鉴：打过的丧尸、遇到的 Boss、捡过的武器和道具都会记下来（ProfilePort 图鉴）
# 没遇到过的显示黑影 + 「？？？」。标题页「图鉴」按钮打开；返回键 / 「返回」按钮关闭。

signal closed

const TABS := [["zombies", "丧尸"], ["bosses", "Boss"], ["weapons", "武器"], ["items", "道具"]]
const ZOMBIE_LOOK := {
	"walker": ["walker", "green", Color.WHITE, "普通丧尸"],
	"runner": ["runner", "girl", Color.WHITE, "疾跑丧尸"],
	"fat": ["fat", "gray", Color(1.0, 0.85, 0.75), "胖子丧尸"],
	"delinquent": ["delinquent", "green", Color(0.7, 0.75, 0.95), "不良少年丧尸"],
	"bosozoku": ["bosozoku", "gray", Color(1.0, 0.6, 0.6), "暴走族丧尸"],
}
const BOSS_LOOK := {
	"zombie_butcher": ["gray", Color(1.0, 0.72, 0.68)],
	"bosozoku_leader": ["onizuka", Color(0.85, 0.75, 1.0)],
	"street_boss": ["onizuka", Color.WHITE],
	"final_boss": ["gray", Color(0.85, 0.6, 1.0)],
}
const WEAPON_LIST := [["machine_gun", "weapon_mg", "机枪"], ["shotgun", "weapon_shotgun", "霰弹枪"], ["grenade", "weapon_grenade", "手雷"],
	["flamer", "weapon_flamer", "火焰枪"], ["rocket", "weapon_rocket", "火箭筒"], ["laser", "weapon_laser", "激光枪"],
	["iron_pipe", "iron_pipe", "铁管"], ["tire", "tire", "轮胎"], ["trash_lid", "trash_lid", "垃圾桶盖"], ["chainsaw", "chainsaw", "电锯"]]

var _grid: GridContainer
var _count_label: Label
var _tab_btns: Array = []
var _cur := "zombies"


func _init() -> void:
	layer = 70
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.02, 0.06, 0.7)
	UiKit.frost(dim, Color(0.05, 0.03, 0.1, 0.6))
	root.add_child(dim)
	var panel := UiKit.add_panel(root, Rect2(-620, -352, 1240, 446))  # 下面左右两角留给菜单虚拟键
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	var title := Label.new()
	title.text = "图鉴"
	UiKit.title_label(title, Color(1.0, 0.88, 0.25), 40)
	title.position = Vector2(28, 12)
	panel.add_child(title)
	_count_label = Label.new()
	UiKit.title_label(_count_label, Color(0.85, 0.9, 1.0), 22, 5)
	_count_label.position = Vector2(820, 26)
	panel.add_child(_count_label)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 14)
	tabs.position = Vector2(170, 14)
	panel.add_child(tabs)
	for t in TABS:
		var b := Button.new()
		b.text = String(t[1])
		UiKit.arcade(b, Color(0.25, 0.55, 1.0), 22, Vector2(140, 50))
		var id := String(t[0])
		b.pressed.connect(func() -> void: _show(id))
		b.focus_entered.connect(func() -> void: _show(id))
		tabs.add_child(b)
		_tab_btns.append(b)
	_grid = GridContainer.new()
	_grid.columns = 8
	_grid.add_theme_constant_override("h_separation", 10)
	_grid.add_theme_constant_override("v_separation", 8)
	_grid.position = Vector2(24, 74)
	panel.add_child(_grid)
	var back := Button.new()
	back.text = "返回"
	UiKit.arcade(back, Color(1.0, 0.82, 0.18), 24, Vector2(160, 50))
	back.position = Vector2(1050, 14)
	back.pressed.connect(close)
	panel.add_child(back)
	_tab_btns[0].set_meta("default_focus", true)
	_tab_btns[0].grab_focus.call_deferred()
	_show("zombies")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	closed.emit()
	queue_free()


func _entries(kind: String) -> Array:
	# 每项：[图鉴类别, id, 名字, 图标描述]
	var out: Array = []
	match kind:
		"zombies":
			for id in ZOMBIE_LOOK:
				var lk: Array = ZOMBIE_LOOK[id]
				out.append(["zombies", id, lk[3], {"skin": lk[1], "tint": lk[2]}])
			for id in EnemyDefs.MUTANTS:
				var md: Dictionary = EnemyDefs.MUTANTS[id]
				out.append(["mutants", id, String(md.get("name", id)), {"skin": String(md.get("skin", "green")), "tint": md.get("tint", Color.WHITE)}])
		"bosses":
			for id in BOSS_LOOK:
				var d := EnemyDefs.get_elite_def(id) if EnemyDefs.ELITES.has(id) else EnemyDefs.get_boss_def(id)
				var lk2: Array = BOSS_LOOK[id]
				out.append(["bosses", id, String(d.get("display_name", d.get("name", id))), {"skin": lk2[0], "tint": lk2[1]}])
		"weapons":
			for w in WEAPON_LIST:
				out.append(["weapons", w[0], w[2], {"icon": VisualAssets.asset_path("items/%s.png" % w[1])}])
		"items":
			for id in ItemDefs.ITEMS:
				out.append(["items", id, String(ItemDefs.ITEMS[id].get("name", id)), {"icon": VisualAssets.asset_path("items/%s.png" % id)}])
	return out


func _show(kind: String) -> void:
	_cur = kind
	for c in _grid.get_children():
		c.queue_free()
	var got := 0
	var all := _entries(kind)
	for e in all:
		var seen := ProfilePort.codex_has(String(e[0]), String(e[1]))
		if seen:
			got += 1
		_grid.add_child(_card(e, seen))
	_count_label.text = "收集 %d / %d" % [got, all.size()]


func _card(e: Array, seen: bool) -> Control:
	var card := Panel.new()
	card.custom_minimum_size = Vector2(141, 114)
	card.add_theme_stylebox_override("panel", UiKit.panel_box(Color(0.12, 0.1, 0.2, 0.9) if seen else Color(0.05, 0.05, 0.08, 0.9), Color(1, 1, 1, 0.7) if seen else Color(0.4, 0.4, 0.5, 0.6)))
	var look: Dictionary = e[3]
	var tex: Texture2D = null
	var tint: Color = look.get("tint", Color.WHITE)
	if look.has("icon") and VisualAssets.has(String(look["icon"])):
		tex = VisualAssets.texture(String(look["icon"]))
	elif look.has("skin"):
		var skin := String(look["skin"])
		if skin in ["green", "gray", "girl"]:
			var sf := Zombie._skin_frames(skin)
			if sf and sf.has_animation("walk") and sf.get_frame_count("walk") > 0:
				tex = sf.get_frame_texture("walk", 0)
		elif VisualAssets.has(VisualAssets.character_frame_path(skin, 0)):
			tex = VisualAssets.texture(VisualAssets.character_frame_path(skin, 0))
	if tex:
		var tr := TextureRect.new()
		tr.texture = tex
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tr.position = Vector2(10, 4)
		tr.size = Vector2(121, 76)
		tr.modulate = tint if seen else Color(0, 0, 0, 0.85)
		card.add_child(tr)
	var l := Label.new()
	l.text = String(e[2]) if seen else "？？？"
	UiKit.title_label(l, Color.WHITE if seen else Color(0.5, 0.5, 0.6), 16, 4)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.position = Vector2(0, 82)
	l.size = Vector2(141, 26)
	card.add_child(l)
	if seen:
		var n := ProfilePort.codex_count(String(e[0]), String(e[1]))
		var c := Label.new()
		c.text = "×%d" % n
		UiKit.title_label(c, Color(1.0, 0.85, 0.3), 14, 3)
		c.position = Vector2(108, 4)
		card.add_child(c)
	return card
