extends Node2D
# 关卡主控（V1.0 黄昏町街道）：远景霓虹灯闪烁 + 发呆丧尸/整理头发氛围演出。
# 物品拾取（item_pickup.gd）与可破坏物（destructible.gd）均通过信号与 game.gd 解耦，
# 具体数值结算由后续在 game.gd 中连接 item_picked 信号处理。
# V1.2：新增 level_index 导出（1=街道 / 2=白鹰高中 / 3=暴走族聚集地），
# 追加 "flicker" 组（教室灯光快速闪）与 "fire" 组（火光颜色渐变），不改 level1 霓虹逻辑。

@export var level_index: int = 1

var backdrop: Backdrop = null


# V3.0 道具（贩卖机、垃圾桶、轮胎、掉落物）原来是平涂色块，和画好的背景放一起很突兀：
# 每块加黑色粗描边 + 顶部高光 + 底部暗面，变成漫画风的小物件
var _props_done := false

func _comicify_props() -> void:
	if _props_done:
		return
	_props_done = true
	var props := get_node_or_null("Props")
	if props == null:
		return
	for c in props.find_children("*", "ColorRect", true, false):
		var r := c as ColorRect
		if r == null or r.color.a < 0.9 or r.get_parent() is Zombie or r.name.begins_with("_"):
			continue
		var sz := r.size
		if sz.x < 2 or sz.y < 2:
			continue
		var ol := ColorRect.new()
		ol.name = "_Outline"
		ol.color = Color(0.04, 0.03, 0.06)
		ol.position = Vector2(-1.5, -1.5)
		ol.size = sz + Vector2(3, 3)
		ol.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ol.show_behind_parent = true   # 挂在色块下面画在它后面；色块被打碎隐藏时描边一起消失
		r.add_child(ol)
		var hi := ColorRect.new()
		hi.name = "_Hi"
		hi.color = Color(1, 1, 1, 0.28)
		hi.size = Vector2(sz.x, maxf(1.0, sz.y * 0.18))
		hi.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.add_child(hi)
		var sh := ColorRect.new()
		sh.name = "_Sh"
		sh.color = Color(0, 0, 0, 0.25)
		sh.position = Vector2(0, sz.y * 0.75)
		sh.size = Vector2(sz.x, sz.y * 0.25)
		sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.add_child(sh)


# V3.0 换成画好的分层街景：藏起原来色块拼的远景 / 中景 / 近景 / 装饰，保留道具和边界
func use_backdrop(set_name: String, ground_y: float, world_left: float, world_right: float) -> void:
	for n in ["FarLayer", "MidLayer", "NearLayer", "Decor"]:
		var c := get_node_or_null(n) as CanvasItem
		if c:
			c.visible = false
	_comicify_props()
	var old := backdrop
	backdrop = Backdrop.new()
	backdrop.name = "Backdrop"
	add_child(backdrop)
	move_child(backdrop, 0)
	backdrop.build(set_name, ground_y, world_left, world_right)
	if old and is_instance_valid(old):
		# 第二段换背景：新背景淡入，旧的淡出后删掉
		backdrop.modulate.a = 0.0
		var tw := create_tween().set_parallel(true)
		tw.tween_property(backdrop, "modulate:a", 1.0, 0.8)
		tw.tween_property(old, "modulate:a", 0.0, 0.8)
		tw.chain().tween_callback(old.queue_free)


func _ready() -> void:
	_apply_bright_palette()
	_setup_neon_flicker()
	_setup_idle_shows()
	# V1.2 追加：新关卡氛围闪烁（level1 无 flicker/fire 组节点，调用为空操作）
	_setup_flicker()
	_setup_fire_glow()


func _setup_neon_flicker() -> void:
	# 远景霓虹招牌：透明度循环闪烁
	for c in find_children("*", "ColorRect", true, false):
		if c is ColorRect and c.is_in_group("neon"):
			var tw := c.create_tween().set_loops()
			tw.tween_property(c, "modulate:a", 0.35, 0.5)
			tw.tween_property(c, "modulate:a", 1.0, 0.7)


func _setup_idle_shows() -> void:
	# 放置的 zombie 实例未调用 setup()，player=null，原地站立发呆。
	# 标记 hair_fix 的丧尸循环抬臂摸头；其余丧尸头部微微摇摆。
	for z in find_children("*", "Zombie", true, false):
		if not (z is Node2D):
			continue
		# V3.0 摆在关卡里发呆的丧尸也换上画好的皮肤
		if z.has_method("_apply_skin") and z.get("skin") == null:
			z._apply_skin()
		if z.is_in_group("hair_fix") and z.has_node("Visual/ArmR"):
			var arm: Node2D = z.get_node("Visual/ArmR")
			var tw := arm.create_tween().set_loops()
			tw.tween_property(arm, "rotation", -2.3, 0.5)
			tw.tween_property(arm, "rotation", 1.45, 0.6)
		elif z.has_node("Visual/Head"):
			var hd: Node2D = z.get_node("Visual/Head")
			var tw := hd.create_tween().set_loops()
			tw.tween_property(hd, "rotation", 0.15, 1.2)
			tw.tween_property(hd, "rotation", -0.12, 1.2)


# ---- V1.2 追加：flicker 组（教室灯/走廊灯快速明暗闪）----
func _setup_flicker() -> void:
	for c in find_children("*", "ColorRect", true, false):
		if c is ColorRect and c.is_in_group("flicker"):
			var tw := c.create_tween().set_loops()
			tw.tween_property(c, "modulate:a", 0.45, 0.18)
			tw.tween_property(c, "modulate:a", 1.0, 0.22)
			tw.tween_property(c, "modulate:a", 0.6, 0.12)
			tw.tween_property(c, "modulate:a", 1.0, 0.30)


# ---- V1.2 追加：fire 组（远处火光颜色在橙红/亮黄间渐变）----
func _setup_fire_glow() -> void:
	for c in find_children("*", "ColorRect", true, false):
		if c is ColorRect and c.is_in_group("fire"):
			var base: Color = c.color
			var hot := Color(1.0, 0.85, 0.35, base.a)
			var dim := Color(0.85, 0.25, 0.10, base.a)
			var tw := c.create_tween().set_loops()
			tw.tween_property(c, "color", hot, 0.45).set_trans(Tween.TRANS_SINE)
			tw.tween_property(c, "color", dim, 0.7).set_trans(Tween.TRANS_SINE)
			tw.tween_property(c, "color", base, 0.35).set_trans(Tween.TRANS_SINE)


# ---- V2.4 热血化配色：原背景偏暗偏灰，整体提亮、加饱和，接近热血系列的明快色调 ----
# 只改关卡里的色块（背景、建筑、地面），不影响人物；灯光闪烁类色块保持原样。
const BRIGHT_VALUE_MULT := 1.45
const BRIGHT_VALUE_ADD := 0.06
const BRIGHT_VALUE_CAP := 0.72      # 提亮后的上限，避免浅色块被冲成一片白
const BRIGHT_ONLY_BELOW := 0.55     # 只提亮原本偏暗的色块，浅色块保持原样
const BRIGHT_SAT_MULT := 1.2

func _apply_bright_palette() -> void:
	for c in find_children("*", "ColorRect", true, false):
		if not (c is ColorRect):
			continue
		if c.is_in_group("neon") or c.is_in_group("fire") or c.is_in_group("flicker"):
			continue
		var col: Color = c.color
		var v := col.v
		if v < BRIGHT_ONLY_BELOW:
			v = minf(v * BRIGHT_VALUE_MULT + BRIGHT_VALUE_ADD, BRIGHT_VALUE_CAP)
		var s := minf(col.s * BRIGHT_SAT_MULT, 1.0)
		c.color = Color.from_hsv(col.h, s, v, col.a)
