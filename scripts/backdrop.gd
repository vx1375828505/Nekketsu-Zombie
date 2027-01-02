extends Node2D
class_name Backdrop
# V4.3 HD-2D 全景美术背景 + 动态 2D 光影与前景视差层
# 主线 5 关（city1/city2/city3/city4/factory）优先加载 1280x720 32-bit HD-2D 像素全景（bg_hd.png）
# 续章 3 关（subway/hospital/harbor）优先加载全景像素背景（bg_full.png），缺失时自动回退分层素材。

const ART_PX := 1.2              # 1 个基准像素 = 1.2 世界单位（镜头放大 2.5 倍后约 3 个屏幕像素）
const IMG_W := 480.0
const IMG_H := 270.0

static var SETS := {
	"city1": {"feet": 212, "scroll": [0.05, 0.3, 0.6, 1.0, 1.0, 1.0, 1.0], "ground": Color(0.09, 0.09, 0.11)},
	"city2": {"feet": 214, "scroll": [0.05, 0.25, 0.55, 1.0, 1.0, 1.0], "ground": Color(0.16, 0.15, 0.18)},
	"city3": {"feet": 226, "scroll": [0.05, 0.3, 0.6, 1.0, 1.0, 1.0], "ground": Color(0.10, 0.10, 0.15)},
	"city4": {"feet": 228, "scroll": [0.05, 1.0, 0.45, 1.0, 1.0, 1.0, 1.0], "ground": Color(0.22, 0.15, 0.12)},
	"factory": {"feet": 212, "scroll": [0.05, 0.2, 0.35, 0.55, 0.75, 1.0, 1.0], "ground": Color(0.08, 0.09, 0.10)},
	"subway": {"feet": 222, "scroll": [0.85], "ground": Color(0.18, 0.16, 0.15)},
	"hospital": {"feet": 224, "scroll": [0.85], "ground": Color(0.18, 0.21, 0.19)},
	"harbor": {"feet": 222, "scroll": [0.85], "ground": Color(0.22, 0.20, 0.19)},
}

# V4.7 可复用 2.5D 分层场景配置（远景/中景/前景遮挡与滚动倍率按场景注册，支持后续无缝扩展到全 8 关）
static var SETS_25D := {
	"city4": {
		"dir": "res://assets/backgrounds/city4_25d",
		"layers": [
			{"file": "layer_0_sky.png", "scroll": 0.08, "z": -25, "repeat": 6},
			{"file": "layer_2_mid.png", "scroll": 0.58, "z": -18, "repeat": 6},
			{"file": "layer_4_fg.png", "scroll": 1.18, "z": 45, "repeat": 6},
		],
	},
	"city1": {
		"dir": "res://assets/backgrounds/city1_25d",
		"layers": [
			{"file": "layer_0_sky.png", "scroll": 0.08, "z": -25, "repeat": 6},
			{"file": "layer_2_mid.png", "scroll": 0.58, "z": -18, "repeat": 6},
			{"file": "layer_4_fg.png", "scroll": 1.18, "z": 45, "repeat": 6},
		],
	},
	"factory": {
		"dir": "res://assets/backgrounds/factory_25d",
		"layers": [
			{"file": "layer_0_sky.png", "scroll": 0.08, "z": -25, "repeat": 6},
			{"file": "layer_2_mid.png", "scroll": 0.58, "z": -18, "repeat": 6},
			{"file": "layer_4_fg.png", "scroll": 1.18, "z": 45, "repeat": 6},
		],
	},
}

var set_name := ""
var _layers: Array = []
var hd2d_lighting: HD2DLighting = null


static func register_set(name: String, cfg: Dictionary) -> void:
	SETS[name] = cfg


static func register_25d_set(name: String, cfg_25d: Dictionary) -> void:
	SETS_25D[name] = cfg_25d


static func base_name(n: String) -> String:
	return n.replace("_pale", "")


func build(name: String, ground_y: float, world_left: float, world_right: float) -> void:
	set_name = name
	var bname := base_name(name)
	var is_pale := name.ends_with("_pale")
	var cfg: Dictionary = SETS.get(bname, SETS["city1"])
	var dir: String = String(cfg.get("dir", VisualAssets.asset_path("backgrounds/%s" % name)))
	var base_dir: String = VisualAssets.asset_path("backgrounds/%s" % bname)
	var top := ground_y - float(cfg["feet"]) * ART_PX
	var tile_w := IMG_W * ART_PX
	var tile_h := IMG_H * ART_PX

	var used_hd := false
	if bname in ["subway", "hospital", "harbor"]:
		used_hd = _build_chapter(bname, ground_y, tile_w)
	if SETS_25D.has(bname):
		var cfg25: Dictionary = SETS_25D[bname]
		var dir25: String = String(cfg25.get("dir", ""))
		var layer_defs: Array = cfg25.get("layers", [])
		var loaded_25d := 0
		for ld in layer_defs:
			var lpath := VisualAssets.join_path(dir25, String(ld.get("file", "")))
			if not VisualAssets.has(lpath):
				continue
			var ltex := VisualAssets.texture(lpath)
			if ltex == null:
				continue
			var lp := Parallax2D.new()
			lp.scroll_scale = Vector2(float(ld.get("scroll", 1.0)), 1.0)
			lp.repeat_size = Vector2(tile_w, 0.0)
			lp.repeat_times = int(ld.get("repeat", 6))
			lp.z_index = int(ld.get("z", -20))
			var lspr := Sprite2D.new()
			lspr.texture = ltex
			lspr.centered = false
			var ltw := maxf(1.0, float(ltex.get_width()))
			var lth := maxf(1.0, float(ltex.get_height()))
			lspr.scale = Vector2(tile_w / ltw, tile_h / lth)
			lspr.position = Vector2(0.0, top)
			lspr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			if is_pale:
				lspr.modulate = Color(0.80, 0.84, 0.92, 1.0)
			if not is_pale and bname in ["city1", "factory"]:
				lspr.modulate = Color(1.23, 1.19, 1.14)
			lp.add_child(lspr)
			add_child(lp)
			_layers.append(lp)
			loaded_25d += 1
		if loaded_25d > 0:
			used_hd = true

	var hd_path := VisualAssets.join_path(dir, "bg_hd.png")
	if not VisualAssets.has(hd_path) and base_dir != dir:
		hd_path = VisualAssets.join_path(base_dir, "bg_hd.png")
	var native_street := not is_pale and ((bname == "city2" and VisualAssets.has(VisualAssets.join_path(dir, "05_road_lamps.png"))) or (bname == "city3" and VisualAssets.has(VisualAssets.join_path(dir, "05_crosswalk.png"))))
	if not used_hd and not native_street and VisualAssets.has(hd_path):
		var hd_tex := VisualAssets.texture(hd_path)
		if hd_tex != null:
			used_hd = true
			var tw := maxf(1.0, float(hd_tex.get_width()))
			var th := maxf(1.0, float(hd_tex.get_height()))
			var sx := tile_w / tw
			var sy := tile_h / th
			var p := Parallax2D.new()
			p.scroll_scale = Vector2(0.85, 1.0)
			p.repeat_size = Vector2(tile_w * 2.0, 0.0)
			p.repeat_times = 4
			p.z_index = -20
			for mirror_idx in 2:
				var spr := Sprite2D.new()
				spr.texture = hd_tex
				spr.centered = false
				spr.flip_h = (mirror_idx == 1)
				spr.scale = Vector2(sx, sy)
				spr.position = Vector2(float(mirror_idx) * tile_w, top)
				spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
				if is_pale:
					spr.modulate = Color(0.80, 0.84, 0.92, 1.0)
				p.add_child(spr)
			add_child(p)
			_layers.append(p)

	if not used_hd:
		var files: Array = []
		var da := DirAccess.open(dir)
		if da == null:
			push_warning("背景不存在：" + dir)
			return
		if VisualAssets.has(VisualAssets.join_path(dir, "bg_full.png")):
			files.append("bg_full.png")
		else:
			for f in da.get_files():
				var fn := f.replace(".import", "").replace(".remap", "")
				if (fn.ends_with(".png") or fn.ends_with(".svg")) and fn != "bg_hd.png" and not files.has(fn):
					files.append(fn)
			files.sort()
		var scrolls: Array = cfg["scroll"]
		for i in files.size():
			var tex := VisualAssets.texture(VisualAssets.join_path(dir, String(files[i])))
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
			var tw := maxf(1.0, float(tex.get_width()))
			var th := maxf(1.0, float(tex.get_height()))
			spr.scale = Vector2(tile_w / tw, tile_h / th)
			spr.position = Vector2(0, top)
			spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			p.add_child(spr)
			add_child(p)
			_layers.append(p)

	var g := ColorRect.new()
	g.color = cfg["ground"]
	g.position = Vector2(world_left - 2000, top + tile_h - 1)
	g.size = Vector2(world_right - world_left + 4000, 600)
	g.z_index = -12
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(g)

	_add_landmark(bname, ground_y)
	hd2d_lighting = HD2DLighting.new()
	hd2d_lighting.name = "HD2DLighting"
	hd2d_lighting.z_index = -5
	add_child(hd2d_lighting)
	hd2d_lighting.setup(bname, ground_y, world_left, world_right)

	var amb := AmbientMotes.new()
	amb.setup(bname, ground_y, world_left, world_right)
	amb.z_index = -2
	add_child(amb)


# Each plane comes from a separate source. Crop the empty margins of the raw
# far plates and anchor the road surface below the midground's foundation.
# Muse 44. A non-colliding plane just behind the walking lane.
func _add_landmark(key: String, gy: float) -> void:
	var heights := {"city4": 56, "city1": 83, "city2": 87, "city3": 74, "factory": 49, "subway": 62, "hospital": 76, "harbor": 69}
	if not heights.has(key):
		return
	var tex := load("res://assets/depth/detail/%s.webp" % key) as Texture2D
	if tex == null:
		return
	var plane := Parallax2D.new()
	plane.name = "StreetDetail"
	plane.z_index = -9
	plane.scroll_scale = Vector2(0.91, 1)
	plane.repeat_size = Vector2(790, 0)
	var prop := Sprite2D.new()
	prop.texture = tex
	# Transparent margins differ across the eight 1600px canvases.
	var bounds := {"city4": Vector2(892,1187), "city1": Vector2(1322,1474), "city2": Vector2(1246,1431), "city3": Vector2(1050,1333), "factory": Vector2(677,1149), "subway": Vector2(996,1303), "hospital": Vector2(1337,1488), "harbor": Vector2(1334,1474)}
	var box: Vector2 = bounds[key]
	prop.scale = Vector2.ONE * (float(heights[key]) / box.x)
	prop.offset.y = tex.get_height() * 0.5 - box.y
	prop.position = Vector2(153 if key == "subway" else 278, gy - (71 if key == "city4" else 9))
	prop.modulate = Color(0.79, 0.78, 0.75, 0.94)
	plane.add_child(prop)
	add_child(plane)

func _build_chapter(key: String, gy: float, width: float) -> bool:
	var cuts := {
		"subway": [[0,1152,-263,336,0.22], [646,506,-60,150,1.0], [267,624,-207,164,0.78]],
		"hospital": [[0,560,-255,149,0.18], [453,480,-137,108,0.62], [692,460,-32,122,1.0]],
		"harbor": [[0,470,-253,147,0.16], [378,511,-133,108,0.59], [656,496,-28,120,1.0]]
	}
	var parts := ["far","road","mid"] if key == "subway" else ["far","mid","road"]
	var textures: Array[Texture2D] = []
	for part in parts:
		var tex := VisualAssets.texture("res://assets/depth/%s_%s.webp" % [key, part])
		if tex == null or tex.get_size() != Vector2(2048,1152):
			return false
		textures.append(tex)
	for i in 3:
		var spec: Array = cuts[key][i]
		var plane := Parallax2D.new()
		plane.name = "Scene_" + String(parts[i])
		plane.scroll_scale = Vector2(float(spec[4]),1)
		plane.repeat_size = Vector2(width * 2,0)
		plane.repeat_times = 4
		plane.z_index = -24 + i
		for j in 2:
			var part := Sprite2D.new()
			part.texture = textures[i]
			part.region_enabled = true
			part.region_rect = Rect2(0,spec[0],2048,spec[1])
			part.region_filter_clip_enabled = true
			part.centered = false
			part.flip_h = j == 1
			part.position = Vector2(width * j, gy + float(spec[2]))
			part.scale = Vector2(width/2048.0,float(spec[3])/float(spec[1]))
			plane.add_child(part)
		add_child(plane)
		_layers.append(plane)
	return true

func apply_graphics_settings() -> void:
	if hd2d_lighting and is_instance_valid(hd2d_lighting):
		hd2d_lighting.apply_graphics_settings()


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
		if String(ProfilePort.setting("quality", "high")) == "low":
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
