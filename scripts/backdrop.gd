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
