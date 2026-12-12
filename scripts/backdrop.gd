extends Node2D
class_name Backdrop
# V3.0 分层画好的街景背景（替换原来色块拼的关卡背景）
# 素材：CraftPix.net「Pixel Art Street Backgrounds」「Industrial Zone Tileset」（OGA-BY 3.0），见 CREDITS.md。
# 每套背景是 480x270 的像素画分层（assets/backgrounds/<套名>/NN_*.png 或 *.svg，文件名序号 = 从后到前）。
# V3.6：支持 DLC 通过 register_set() 动态注册新背景，并支持 .svg 分层图。

const ART_PX := 1.2              # 1 个画面像素 = 1.2 世界单位（镜头放大 2.5 倍后约 3 个屏幕像素，和人物像素粗细接近）
const IMG_W := 480.0
const IMG_H := 270.0

# 每套：feet = 人物脚底对应画面第几行；scroll = 每层视差系数（1 = 和地面同速）；ground = 画面下方补的路面颜色
static var SETS := {
	"city1": {"feet": 212, "scroll": [0.05, 0.3, 0.6, 1.0, 1.0, 1.0, 1.0], "ground": Color(0.09, 0.09, 0.11)},
	"city2": {"feet": 214, "scroll": [0.05, 0.25, 0.55, 1.0, 1.0, 1.0], "ground": Color(0.2, 0.2, 0.22)},
	"city3": {"feet": 226, "scroll": [0.05, 0.3, 0.6, 1.0, 1.0, 1.0], "ground": Color(0.15, 0.13, 0.17)},
	"city4": {"feet": 228, "scroll": [0.05, 1.0, 0.45, 1.0, 1.0, 1.0, 1.0], "ground": Color(0.3, 0.18, 0.12)},
	"factory": {"feet": 212, "scroll": [0.05, 0.2, 0.35, 0.55, 0.75, 1.0, 1.0], "ground": Color(0.09, 0.09, 0.11)},
	"subway": {"feet": 222, "scroll": [0.85], "ground": Color(0.18, 0.16, 0.15)},
	"hospital": {"feet": 224, "scroll": [0.85], "ground": Color(0.18, 0.21, 0.19)},
	"harbor": {"feet": 222, "scroll": [0.85], "ground": Color(0.22, 0.20, 0.19)},
}

var set_name := ""
var _layers: Array = []


static func register_set(name: String, cfg: Dictionary) -> void:
	SETS[name] = cfg


static func base_name(n: String) -> String:
	return n.replace("_pale", "")


func build(name: String, ground_y: float, world_left: float, world_right: float) -> void:
	set_name = name
	var cfg: Dictionary = SETS.get(base_name(name), SETS["city1"])
	var dir: String = String(cfg.get("dir", "res://assets/backgrounds/%s" % name))
	var files: Array = []
	var da := DirAccess.open(dir)
	if da == null:
		push_warning("背景不存在：" + dir)
		return
	if ResourceLoader.exists(dir + "/bg_full.png"):
		files.append("bg_full.png")
	else:
		for f in da.get_files():
			# 导出到安卓后 png/svg 会变成 .import / .remap，统一按原名处理
			var fn := f.replace(".import", "").replace(".remap", "")
			if (fn.ends_with(".png") or fn.ends_with(".svg")) and not files.has(fn):
				files.append(fn)
		files.sort()
	var top := ground_y - float(cfg["feet"]) * ART_PX
	var tile_w := IMG_W * ART_PX
	var scrolls: Array = cfg["scroll"]
	for i in files.size():
		var tex := load(dir + "/" + files[i]) as Texture2D
		if tex == null:
			continue
		var p := Parallax2D.new()
		var sc: float = scrolls[mini(i, scrolls.size() - 1)]
		p.scroll_scale = Vector2(sc, 1.0)
		p.repeat_size = Vector2(tile_w, 0)
		p.repeat_times = 6
		p.z_index = -20 + i
		var spr := Sprite2D.new()
		spr.texture = tex
		spr.centered = false
		spr.scale = Vector2(ART_PX, ART_PX)
		spr.position = Vector2(0, top)
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		p.add_child(spr)
		add_child(p)
		_layers.append(p)
	# 画面下方补一段路面，避免镜头往下看时露空
	var g := ColorRect.new()
	g.color = cfg["ground"]
	g.position = Vector2(world_left - 2000, top + IMG_H * ART_PX - 1)
	g.size = Vector2(world_right - world_left + 4000, 600)
	g.z_index = -20 + files.size()
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(g)
	# V4.0 动态环境氛围微粒（黄昏尘粒 / 霓虹光点 / 工厂火星），让像素街景更有层次感
	var amb := AmbientMotes.new()
	amb.setup(base_name(name), ground_y, world_left, world_right)
	amb.z_index = -2
	add_child(amb)


class AmbientMotes extends Node2D:
	var _motes: Array = []
	var _col := Color(1.0, 0.88, 0.62, 0.45)
	var _left := 0.0
	var _right := 1280.0
	var _ground := 490.0

	func setup(bname: String, gy: float, wl: float, wr: float) -> void:
		_ground = gy
		_left = wl
		_right = wr
		if bname in ["city3", "subway"]:
			_col = Color(0.45, 0.85, 1.0, 0.42)
		elif bname in ["factory", "hospital"]:
			_col = Color(0.75, 1.0, 0.45, 0.38)
		else:
			_col = Color(1.0, 0.85, 0.55, 0.42)
		for i in 22:
			_motes.append([Vector2(randf_range(wl, wr), randf_range(gy - 190.0, gy - 8.0)), randf_range(6.0, 18.0), randf() * TAU, randf_range(1.5, 2.8)])

	func _process(delta: float) -> void:
		if String(GameProfile.setting("quality", "high")) == "low":
			visible = false
			return
		visible = true
		for m in _motes:
			var p: Vector2 = m[0]
			m[2] = float(m[2]) + delta * 1.8
			p.x += float(m[1]) * delta
			p.y += sin(float(m[2])) * 6.0 * delta
			if p.x > _right + 20.0:
				p.x = _left - 20.0
			m[0] = p
		queue_redraw()

	func _draw() -> void:
		for m in _motes:
			var p: Vector2 = m[0]
			var sz: float = float(m[3])
			var a := (0.45 + 0.55 * sin(float(m[2]))) * _col.a
			draw_rect(Rect2(p, Vector2(sz, sz)), Color(_col.r, _col.g, _col.b, a))
