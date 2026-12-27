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
	# 黄昏町（第 1 关）：2.5D 分层套见 SETS_25D["dusk_town"]；整套预检失败时
	# 回退 city4 旧分层（dir 指向 city4，避免 dusk_town 目录不存在时无背景）。
	"dusk_town": {"feet": 228, "scroll": [0.05, 1.0, 0.45, 1.0, 1.0, 1.0, 1.0], "ground": Color(0.22, 0.15, 0.12), "dir": "res://assets/backgrounds/city4"},
}

# V4.7 可复用 2.5D 分层场景配置（远景/中景/前景遮挡与滚动倍率按场景注册，支持后续无缝扩展到全 8 关）
# 每层可选键（缺省保持旧行为：整图拉满 480x270 美术瓦片、nearest）：
#   "path": 绝对 res:// 路径（覆盖 dir + "/" + file，如跨目录引用素材）
#   "y"/"h": 在 480x270 美术坐标内的纵向位置/高度（美术像素，脚线见 SETS feet）
#   "region": [x, y, w, h] 源图裁剪区（裁掉层内烘焙的路面等）
#   "filter": "linear" 时用线性过滤（高清图），缺省 nearest（像素图）
static var SETS_25D := {
	# 黄昏町：city4_25d 天空/町屋/前景 + 独立路面层（scene_v2 纵深方案）。
	# 中景裁到 232 高去掉烘焙路面，路面以滚动 1.0 独立铺在脚下：
	# 路面 y=219（脚线 228 落在人行道带内、近景车道至路缘 255 前），
	# 与建筑基底重叠 13px 藏住接缝；z=-10 盖住地面色块（z=-12），
	# 又在动态光影（z=-5）与人物之下。assets_hd/scene 的 seamless 图为
	# 镜像拼接的不透明透视地面、与像素町屋风格冲突，未采用。
	"dusk_town": {
		"dir": "res://assets/backgrounds/city4_25d",
		"layers": [
			{"file": "layer_0_sky.png", "scroll": 0.08, "z": -25, "repeat": 6},
			{"file": "layer_2_mid.png", "scroll": 0.58, "z": -18, "repeat": 6, "region": [0, 0, 480, 232], "y": 0, "h": 232},
			{"file": "scene_v2_road.png", "scroll": 1.0, "z": -10, "repeat": 6, "y": 219, "h": 96},
			{"file": "layer_4_fg.png", "scroll": 1.18, "z": 45, "repeat": 6},
		],
	},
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


# 2.5D 分层整套预检：全部必需层都存在且能加载为非空纹理才算可用。
# 任一层缺失/损坏（load 返回 null）→ 整套放弃、回退 HD/旧分层背景，
# 绝不只挂成功的那几层（缺中景/前景会露出破图）。返回纹理数组与 layers 同序；
# 不可用时返回空数组。纯静态、无副作用，便于冒烟测试直接验证回退逻辑。
static func load_25d_textures(cfg25: Dictionary) -> Array:
	var dir25: String = String(cfg25.get("dir", ""))
	var layer_defs: Array = cfg25.get("layers", [])
	if dir25.is_empty() or layer_defs.is_empty():
		return []
	var textures: Array = []
	for ld in layer_defs:
		var lpath := String(ld.get("path", dir25 + "/" + String(ld.get("file", ""))))
		if not ResourceLoader.exists(lpath):
			push_warning("2.5D 背景层缺失，整套回退：" + lpath)
			return []
		var ltex := load(lpath) as Texture2D
		if ltex == null:  # 未 import 时直读 PNG 兜底（正式打包前仍需 import）
			var img := Image.load_from_file(ProjectSettings.globalize_path(lpath))
			if img:
				ltex = ImageTexture.create_from_image(img)
		if ltex == null or ltex.get_width() <= 0 or ltex.get_height() <= 0:
			push_warning("2.5D 背景层损坏/无法加载，整套回退：" + lpath)
			return []
		textures.append(ltex)
	return textures


func build(name: String, ground_y: float, world_left: float, world_right: float) -> void:
	set_name = name
	var bname := base_name(name)
	var is_pale := name.ends_with("_pale")
	var cfg: Dictionary = SETS.get(bname, SETS["city1"])
	var dir: String = String(cfg.get("dir", "res://assets/backgrounds/%s" % name))
	var base_dir: String = "res://assets/backgrounds/%s" % bname
	var top := ground_y - float(cfg["feet"]) * ART_PX
	var tile_w := IMG_W * ART_PX
	var tile_h := IMG_H * ART_PX

	var used_hd := false
	if SETS_25D.has(bname):
		var cfg25: Dictionary = SETS_25D[bname]
		var layer_defs: Array = cfg25.get("layers", [])
		# 先整套预检（全部层加载成功才挂载）；任一层缺失/损坏则整套回退，
		# 不再按 loaded>0 部分挂载。
		var textures_25d := load_25d_textures(cfg25)
		if textures_25d.size() == layer_defs.size() and not textures_25d.is_empty():
			used_hd = true
		for i in textures_25d.size():
			var ld: Dictionary = layer_defs[i]
			var ltex := textures_25d[i] as Texture2D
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
			# 可选源图裁剪（region）与纵向落位（y/h，美术像素）；缺省整图满瓦片。
			var region: Array = ld.get("region", [])
			if region.size() == 4:
				lspr.region_enabled = true
				lspr.region_rect = Rect2(float(region[0]), float(region[1]),
						float(region[2]), float(region[3]))
				ltw = maxf(1.0, float(region[2]))
				lth = maxf(1.0, float(region[3]))
			var layer_y := float(ld.get("y", 0.0)) * ART_PX
			var layer_h := float(ld.get("h", IMG_H)) * ART_PX
			lspr.scale = Vector2(tile_w / ltw, layer_h / lth)
			lspr.position = Vector2(0.0, top + layer_y)
			lspr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR \
					if String(ld.get("filter", "")) == "linear" \
					else CanvasItem.TEXTURE_FILTER_NEAREST
			if is_pale:
				lspr.modulate = Color(0.80, 0.84, 0.92, 1.0)
			lp.add_child(lspr)
			add_child(lp)
			_layers.append(lp)

	var hd_path := dir + "/bg_hd.png"
	if not ResourceLoader.exists(hd_path) and base_dir != dir:
		hd_path = base_dir + "/bg_hd.png"
	if not used_hd and ResourceLoader.exists(hd_path):
		var hd_tex := load(hd_path) as Texture2D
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
		if ResourceLoader.exists(dir + "/bg_full.png"):
			files.append("bg_full.png")
		else:
			for f in da.get_files():
				var fn := f.replace(".import", "").replace(".remap", "")
				if (fn.ends_with(".png") or fn.ends_with(".svg")) and fn != "bg_hd.png" and not files.has(fn):
					files.append(fn)
			files.sort()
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

	# dusk_town 复用 city4 的暖红灯笼光影主题（HD2DLighting 无此键名会回退 city1）。
	var theme := "city4" if bname == "dusk_town" else bname
	hd2d_lighting = HD2DLighting.new()
	hd2d_lighting.name = "HD2DLighting"
	hd2d_lighting.z_index = -5
	add_child(hd2d_lighting)
	hd2d_lighting.setup(theme, ground_y, world_left, world_right)

	var amb := AmbientMotes.new()
	amb.setup(theme, ground_y, world_left, world_right)
	amb.z_index = -2
	add_child(amb)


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
