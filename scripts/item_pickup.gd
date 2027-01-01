extends Area2D
class_name ItemPickup
# 可拾取物（武器 / 回复道具 / 破坏掉落物）。
# 玩家走入触发区即拾取，发出 item_picked 信号；数值结算由 game.gd 连接后处理。

signal item_picked(item_type: String)
@export var item_type: String = "ammo"


func _ready() -> void:
	add_to_group("pickups")
	collision_mask = 1   # 检测玩家（Player 在 layer 1）
	collision_layer = 0
	body_entered.connect(_on_body_entered)
	# V1.1 急救箱：白底 + 红色十字视觉
	if item_type == "first_aid":
		_setup_first_aid_visual()
	# V2.1 近战武器拾取视觉
	elif item_type in ["iron_pipe", "tire", "trash_lid"]:
		_setup_melee_weapon_visual()
	# V3.1 枪械 / 手雷：像素图标 + 上下浮动 + 闪光 + 名字
	if VisualAssets.has(VisualFrameRules.item_texture_path(item_type)):
		_setup_icon_visual()


const ITEM_NAMES := {"weapon_mg": "机枪", "weapon_shotgun": "霰弹枪", "weapon_grenade": "手雷+3",
	"weapon_flamer": "喷火器", "weapon_rocket": "火箭筒", "weapon_laser": "激光枪", "chainsaw": "电锯",
	"basketball": "篮球", "cone": "交通锥", "bike": "自行车", "iron_pipe": "铁管", "tire": "轮胎", "trash_lid": "桶盖"}


func _setup_icon_visual() -> void:
	var icon := get_node_or_null("Icon") as CanvasItem
	if icon:
		icon.visible = false
	var holder := Node2D.new()
	add_child(holder)
	var glow := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 16:
		var ang := TAU * i / 16.0
		pts.append(Vector2(cos(ang) * 20.0, sin(ang) * 9.0))
	glow.polygon = pts
	glow.color = Color(1.0, 0.85, 0.2, 0.35)
	glow.position = Vector2(0, 6)
	holder.add_child(glow)
	var tex := VisualAssets.texture(VisualFrameRules.item_texture_path(item_type))
	var spr := Sprite2D.new()
	spr.texture = tex
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var sc := 32.0 / maxf(float(tex.get_width()), 16.0) if tex else 2.0
	spr.scale = Vector2(sc, sc)
	spr.position = Vector2(0, -8)
	holder.add_child(spr)
	# V4.1 DNF 风格稀有掉落像素光柱（金色=重武器/神药，紫色=元素/特殊秘宝）
	var beam_col := Color(0, 0, 0, 0)
	if item_type in ["weapon_rocket", "weapon_laser", "weapon_flamer", "chainsaw", "dragon_pill", "turret_box"]:
		beam_col = Color(1.0, 0.82, 0.20, 0.42)
	elif item_type.begins_with("elem_") or item_type in ["shadow_cloak", "time_watch", "gold_magnet", "weapon_mg", "weapon_shotgun"]:
		beam_col = Color(0.72, 0.42, 1.0, 0.38)
	if beam_col.a > 0.0:
		var beam := ColorRect.new()
		beam.size = Vector2(10.0, 120.0)
		beam.position = Vector2(-5.0, -116.0)
		beam.color = beam_col
		beam.z_index = -1
		holder.add_child(beam)
		var core := ColorRect.new()
		core.size = Vector2(4.0, 112.0)
		core.position = Vector2(-2.0, -108.0)
		core.color = Color(1.0, 1.0, 0.92, 0.48)
		core.z_index = -1
		holder.add_child(core)
		var b_tw := beam.create_tween().set_loops()
		b_tw.tween_property(beam, "modulate:a", 0.45, 0.55)
		b_tw.tween_property(beam, "modulate:a", 1.0, 0.55)
	var l := Label.new()
	l.text = String(ITEM_NAMES.get(item_type, ItemDefs.get_item(item_type).get("name", "")))
	l.add_theme_font_size_override("font_size", 11)
	l.add_theme_color_override("font_color", Color(1.0, 0.9, 0.3))
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 4)
	l.position = Vector2(-30, -34)
	l.size = Vector2(60, 14)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	holder.add_child(l)
	var tw := spr.create_tween().set_loops()
	tw.tween_property(spr, "position:y", -14.0, 0.45).set_trans(Tween.TRANS_SINE)
	tw.tween_property(spr, "position:y", -8.0, 0.45).set_trans(Tween.TRANS_SINE)
	var tw2 := glow.create_tween().set_loops()
	tw2.tween_property(glow, "modulate:a", 0.3, 0.45)
	tw2.tween_property(glow, "modulate:a", 1.0, 0.45)


func _setup_melee_weapon_visual() -> void:
	var icon: ColorRect = get_node_or_null("Icon") as ColorRect
	if icon == null:
		return
	match item_type:
		"iron_pipe":
			icon.color = Color(0.7, 0.7, 0.72, 1.0)  # 银灰
			icon.offset_left = -12.0
			icon.offset_right = 12.0
			icon.offset_top = -3.0
			icon.offset_bottom = 3.0
		"tire":
			icon.color = Color(0.08, 0.08, 0.08, 1.0)  # 黑
			icon.offset_left = -10.0
			icon.offset_right = 10.0
			icon.offset_top = -10.0
			icon.offset_bottom = 10.0
		"trash_lid":
			icon.color = Color(0.15, 0.35, 0.2, 1.0)  # 深绿
			icon.offset_left = -9.0
			icon.offset_right = 9.0
			icon.offset_top = -9.0
			icon.offset_bottom = 9.0


func _setup_first_aid_visual() -> void:
	var icon := get_node_or_null("Icon") as ColorRect
	if icon == null:
		return  # 售货机 / 可破坏物掉的急救箱是代码生成的，没有 Icon 节点
	icon.color = Color(0.95, 0.95, 0.95, 1.0)  # 白底
	# 红色十字（竖 + 横）
	var v := ColorRect.new()
	v.color = Color(0.85, 0.1, 0.1, 1.0)
	v.offset_left = -1.5
	v.offset_top = -6.0
	v.offset_right = 1.5
	v.offset_bottom = 6.0
	icon.add_child(v)
	var h := ColorRect.new()
	h.color = Color(0.85, 0.1, 0.1, 1.0)
	h.offset_left = -6.0
	h.offset_top = -1.5
	h.offset_right = 6.0
	h.offset_bottom = 1.5
	icon.add_child(h)


func _on_body_entered(body: Node2D) -> void:
	# V3.2 已经举着东西就不再捡能扔的东西（走开再走回来才捡）
	if body is Player and item_type in ["basketball", "cone", "bike"] and (body as Player).carry_item != "":
		return
	if body is Player and not is_queued_for_deletion():
		item_picked.emit(item_type)
		queue_free()
