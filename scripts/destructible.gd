extends StaticBody2D
class_name Destructible
# 可破坏街景物（自动贩卖机 / 垃圾桶 / 轮胎 / 木箱 / 课桌椅）。
# 命中方式：子节点 HitArea(Area2D) 检测子弹(Area2D, layer=1) 的 area_entered，
#   命中后调用 take_damage 并销毁子弹；N 次后破坏、弹出掉落物。
# 不阻挡玩家：根 StaticBody2D 放在第 4 层（layer 4, 值 8），玩家/丧尸 mask=3 不与其碰撞。
# V2.2：新增 destructible_type 字段区分 generic / vending_machine；
#   vending_machine 2 次命中破坏，掉落 1~2 个补给品。

@export var item_type: String = "ammo"   # 破坏后掉落物类型（generic 类型使用）
@export var destructible_type: String = "generic"  # "generic" 或 "vending_machine"

const DEFAULT_MAX_HITS := 3
const VENDING_MAX_HITS := 2
const VENDING_DROPS: Array[String] = ["food_drink", "food_onigiri", "food_noodles", "first_aid"]

var _hits := 0
var _max_hits: int = DEFAULT_MAX_HITS


func _ready() -> void:
	if destructible_type == "vending_machine":
		_max_hits = VENDING_MAX_HITS
		_setup_vending_machine_visual()
	_setup_polished_art()
	var area := get_node_or_null("HitArea") as Area2D
	if area:
		area.area_entered.connect(_on_area_entered)


func _setup_vending_machine_visual() -> void:
	# 自动贩卖机外观：红色主体 + 上方展示窗 + 下方取货口
	var body := get_node_or_null("Body") as ColorRect
	if body:
		body.color = Color(0.75, 0.15, 0.15, 1.0)  # 饮料品牌红
		# 适配高大矩形 24x50
		body.offset_left = -12.0
		body.offset_right = 12.0
		body.offset_top = -25.0
		body.offset_bottom = 25.0
	# 展示窗（浅蓝色 18x15）
	var display := get_node_or_null("DisplayWindow") as ColorRect
	if display == null:
		display = ColorRect.new()
		display.name = "DisplayWindow"
		add_child(display)
	display.offset_left = -9.0
	display.offset_right = 9.0
	display.offset_top = -20.0
	display.offset_bottom = -5.0
	display.color = Color(0.40, 0.70, 0.95, 1.0)
	# 取货口（黑色 12x6）
	var hole := get_node_or_null("PickupHole") as ColorRect
	if hole == null:
		hole = ColorRect.new()
		hole.name = "PickupHole"
		add_child(hole)
	hole.offset_left = -6.0
	hole.offset_right = 6.0
	hole.offset_top = 12.0
	hole.offset_bottom = 18.0
	hole.color = Color(0.05, 0.05, 0.05, 1.0)


func _on_area_entered(area: Area2D) -> void:
	if _hits >= _max_hits:
		return
	take_damage(2)
	if is_instance_valid(area):
		area.queue_free()


func take_damage(_dmg: int) -> void:
	_hits += 1
	var f: float = clampf(1.0 - float(_hits) / float(_max_hits) * 0.55, 0.35, 1.0)
	var body := get_node_or_null("Body") as ColorRect
	if body:
		body.modulate = Color(f, f, f)
	var pspr := get_node_or_null("PropSprite") as Sprite2D
	if pspr:
		pspr.modulate = Color(1.0, f, f)
	# 命中左右抖动
	var shake := create_tween()
	shake.tween_property(self, "position:x", position.x + 3.0, 0.05)
	shake.tween_property(self, "position:x", position.x - 3.0, 0.05)
	shake.tween_property(self, "position:x", position.x, 0.04)
	if _hits >= _max_hits:
		_destroy()


func _destroy() -> void:
	var fx := PresentationPort.fx(self)
	if fx:
		fx.spark(global_position, true, Color(1.0, 0.8, 0.3))
		if fx.has_method("shockwave"):
			fx.shockwave(global_position + Vector2(0, 16), 44.0, Color(0.95, 0.78, 0.4))
	PresentationPort.play_sound("shockwave", -6.0, 0.18)
	_spawn_drop()
	queue_free()


# V4.0 地图街景物精细化绘制：替换掉简陋纯色块，画出粗黑描边 + 霓虹贩卖机陈列窗/饮料罐 或 铆钉木纹板条箱
const PROP_SPRITES := {
	"vending_machine": "res://assets/props/vending_machine.png",
	"crate": "res://assets/props/crate.png",
	"barrel": "res://assets/props/barrel.png",
	"trash_can": "res://assets/props/trash_can.png",
}

func _pick_prop_path() -> String:
	if destructible_type == "vending_machine":
		return PROP_SPRITES["vending_machine"]
	if PROP_SPRITES.has(destructible_type):
		return PROP_SPRITES[destructible_type]
	var pool := ["crate", "barrel", "trash_can"]
	var idx := absi(int(position.x) / 73 + int(position.y)) % pool.size()
	return PROP_SPRITES[pool[idx]]

func _setup_polished_art() -> void:
	var body := get_node_or_null("Body") as CanvasItem
	if body:
		body.visible = false
	for n_name in ["DisplayWindow", "PickupHole"]:
		var old := get_node_or_null(n_name) as CanvasItem
		if old:
			old.visible = false
	var ppath := _pick_prop_path()
	if VisualAssets.has(ppath):
		var tex := VisualAssets.texture(ppath)
		if tex:
			var sh := Polygon2D.new()
			var pts := PackedVector2Array()
			var rx := 20.0 if destructible_type == "vending_machine" else 17.0
			for i in 12:
				var a := TAU * float(i) / 12.0
				pts.append(Vector2(cos(a) * rx, sin(a) * 5.0))
			sh.polygon = pts
			sh.color = Color(0.0, 0.0, 0.0, 0.42)
			sh.position = Vector2(0, 24.0 if destructible_type == "vending_machine" else 15.0)
			sh.z_index = 1
			add_child(sh)
			var spr := Sprite2D.new()
			spr.name = "PropSprite"
			spr.texture = tex
			spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			spr.position = Vector2(0, -6.0 if destructible_type == "vending_machine" else -3.0)
			spr.z_index = 2
			add_child(spr)
			return
	var art := Node2D.new()
	art.name = "PolishedArt"
	art.z_index = 2
	art.draw.connect(_draw_polished_art.bind(art))
	add_child(art)
	art.queue_redraw()


func _draw_polished_art(ci: Node2D) -> void:
	if destructible_type == "vending_machine":
		# 投影 + 粗黑漫画描边外壳
		ci.draw_rect(Rect2(-15, 22, 30, 6), Color(0, 0, 0, 0.42))
		ci.draw_rect(Rect2(-14, -27, 28, 54), Color(0.06, 0.05, 0.08))
		ci.draw_rect(Rect2(-12, -25, 24, 50), Color(0.84, 0.16, 0.18))
		ci.draw_rect(Rect2(-12, -25, 4, 50), Color(1.0, 0.36, 0.32))
		# 顶部发光灯箱 + 展示窗 + 两排彩色饮料罐
		ci.draw_rect(Rect2(-10, -23, 20, 4), Color(1.0, 0.92, 0.45))
		ci.draw_rect(Rect2(-10, -17, 20, 16), Color(0.12, 0.2, 0.32))
		ci.draw_rect(Rect2(-9, -16, 18, 14), Color(0.75, 0.92, 1.0))
		var can_cols := [Color(0.95, 0.25, 0.25), Color(0.25, 0.8, 0.35), Color(0.25, 0.65, 1.0), Color(1.0, 0.78, 0.2)]
		for r in 2:
			for c in 4:
				ci.draw_rect(Rect2(-8 + c * 4, -15 + r * 7, 3, 5), can_cols[(c + r) % 4])
		# 投币口 + 取货口
		ci.draw_rect(Rect2(5, 2, 4, 5), Color(0.2, 0.22, 0.26))
		ci.draw_rect(Rect2(-9, 10, 18, 10), Color(0.08, 0.08, 0.1))
		ci.draw_rect(Rect2(-7, 12, 14, 2), Color(0.35, 0.38, 0.45))
	else:
		# 铆钉加强木纹板条箱（带地面投影与粗黑描边）
		ci.draw_rect(Rect2(-16, 13, 32, 6), Color(0, 0, 0, 0.38))
		ci.draw_rect(Rect2(-15, -15, 30, 30), Color(0.07, 0.05, 0.04))
		ci.draw_rect(Rect2(-13, -13, 26, 26), Color(0.66, 0.43, 0.22))
		ci.draw_rect(Rect2(-13, -13, 26, 4), Color(0.82, 0.58, 0.32))
		ci.draw_line(Vector2(-11, -11), Vector2(11, 11), Color(0.42, 0.24, 0.10), 3.0)
		ci.draw_line(Vector2(11, -11), Vector2(-11, 11), Color(0.42, 0.24, 0.10), 3.0)
		for rx in [-10, 10]:
			for ry in [-10, 10]:
				ci.draw_circle(Vector2(rx, ry), 1.6, Color(0.85, 0.85, 0.9))


func _spawn_drop() -> void:
	if destructible_type == "vending_machine":
		_spawn_vending_drops()
	else:
		_spawn_single_drop(item_type, 0.0)


func _spawn_vending_drops() -> void:
	# 自动贩卖机破坏：随机掉落 1~2 个补给品
	var num_drops := randi_range(1, 2)
	for i in range(num_drops):
		var drop_item: String = VENDING_DROPS[randi() % VENDING_DROPS.size()]
		_spawn_single_drop(drop_item, float(i * 18.0) - 9.0)


func _spawn_single_drop(drop_item: String, offset_x: float) -> void:
	var drop_script := preload("res://scripts/item_pickup.gd")
	var drop := Area2D.new()
	drop.set_script(drop_script)
	drop.set("item_type", drop_item)

	var parent_node := get_parent()
	var local_pos := position  # 原来写成 to_local(global_position)=0，掉落物跑到关卡最左边
	drop.position = local_pos + Vector2(offset_x, 0.0)
	if Engine.is_in_physics_frame():
		# 常在子弹碰撞回调里被打爆，那时不能直接加 Area2D，延后一帧
		parent_node.add_child.call_deferred(drop)
	else:
		parent_node.add_child(drop)

	# 触发碰撞体
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(18, 14)
	cs.shape = shape
	drop.add_child(cs)

	# 掉落物视觉（弹药盒/金币/近战武器）
	var vr := ColorRect.new()
	var drop_size := Vector2(16, 10)
	match drop_item:
		"coin":
			vr.color = Color(1.0, 0.85, 0.3, 1.0)
		"iron_pipe":
			vr.color = Color(0.7, 0.7, 0.72, 1.0)  # 银灰
			drop_size = Vector2(22, 6)
		"tire":
			vr.color = Color(0.08, 0.08, 0.08, 1.0)  # 黑
			drop_size = Vector2(20, 20)
		"trash_lid":
			vr.color = Color(0.15, 0.35, 0.2, 1.0)  # 深绿
			drop_size = Vector2(18, 18)
		"food_drink":
			vr.color = Color(0.20, 0.50, 0.90, 1.0)  # 饮料蓝
			drop_size = Vector2(8, 12)
		"food_onigiri":
			vr.color = Color(0.95, 0.95, 0.95, 1.0)  # 饭团白
			drop_size = Vector2(14, 10)
		"food_noodles":
			vr.color = Color(0.85, 0.20, 0.15, 1.0)  # 泡面红
			drop_size = Vector2(14, 10)
		"first_aid":
			vr.color = Color(0.95, 0.95, 0.95, 1.0)  # 急救箱白
			drop_size = Vector2(16, 12)
		_:
			vr.color = Color(0.9, 0.7, 0.2, 1.0)  # 弹药盒
	vr.offset_left = -drop_size.x / 2.0
	vr.offset_top = -drop_size.y / 2.0
	vr.offset_right = drop_size.x / 2.0
	vr.offset_bottom = drop_size.y / 2.0
	drop.add_child(vr)

	# 弹出动画：上抛后落地
	var tw := get_tree().create_tween().bind_node(drop)
	tw.tween_property(drop, "position:y", drop.position.y - 44.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(drop, "position:y", drop.position.y - 4.0, 0.24).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_IN)
