class_name SpriteSheet
extends RefCounted
## 原创角色帧表读取（规格见 docs/CHARACTER_SPRITE_SPEC.md）
## 读 <dir>/frames.json，用 AtlasTexture 切 <dir>/sheet.png，生成 SpriteFrames（一个动作一条动画）。
## 结果按目录缓存。目录里没有帧表时返回 null，调用方继续用旧的单帧贴图（美术到之前游戏照常跑）。

## 这 8 个动作必须有
const REQUIRED := ["idle", "walk", "punch", "kick", "jump", "shoot", "hurt", "knockdown"]
## 可选动作缺了就退回最接近的
const FALLBACK := {
	"run": "walk",
	"jump_kick": "kick",
	"uppercut": "punch",
	"grab": "uppercut",
	"throw": "uppercut",
	"getup": "idle",
	"walk_shoot": "shoot",
	"jump_shoot": "shoot",
	"crouch_shoot": "shoot",
	"crouch": "idle",
	"carry": "idle",
	"special": "punch",
}

static var _info_cache: Dictionary = {}
static var _frames_cache: Dictionary = {}


static func _norm_dir(dir: String) -> String:
	return dir if dir.ends_with("/") else dir + "/"


## 目录里有没有帧表（frames.json + 它写的 sheet 图）
static func has_sheet(dir: String) -> bool:
	return not load_info(dir).is_empty()


## 读 frames.json 并校验；不存在或不合格返回 {}
static func load_info(dir: String) -> Dictionary:
	if dir == "":
		return {}
	dir = _norm_dir(dir)
	if _info_cache.has(dir):
		return _info_cache[dir]
	var info: Dictionary = {}
	var json_path := dir + "frames.json"
	if FileAccess.file_exists(json_path):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(json_path))
		if parsed is Dictionary:
			var tex := _load_tex(dir + String(parsed.get("sheet", "sheet.png")))
			if tex != null and validate(parsed, tex.get_size()).is_empty():
				info = parsed
				info["_dir"] = dir
				info["_texture"] = tex
			elif tex != null:
				push_warning("SpriteSheet: %s 不合格：%s" % [json_path, ", ".join(validate(parsed, tex.get_size()))])
	_info_cache[dir] = info
	return info


## 检查帧表：返回问题列表，空数组 = 合格（CI / 冒烟测试也用它）
static func validate(info: Dictionary, sheet_size: Vector2) -> Array:
	var errs: Array = []
	var cell := _vec(info.get("cell", [64, 64]))
	if cell.x <= 0 or cell.y <= 0:
		errs.append("cell 不对")
		return errs
	if int(sheet_size.x) % int(cell.x) != 0 or int(sheet_size.y) % int(cell.y) != 0:
		errs.append("图片尺寸不是格子的整数倍")
	var feet := _vec(info.get("feet", [32, 60]))
	if feet.x < 0 or feet.y < 0 or feet.x > cell.x or feet.y > cell.y:
		errs.append("feet 超出格子")
	if float(info.get("body_height", 0)) <= 0.0:
		errs.append("body_height 要大于 0")
	var anims = info.get("anims", {})
	if not anims is Dictionary:
		errs.append("anims 不是对象")
		return errs
	for req in REQUIRED:
		if not anims.has(req):
			errs.append("缺必需动作 " + req)
	var grid := grid_size(sheet_size, cell)
	var cols := grid.x
	var rows := grid.y
	for anim_name in anims:
		var a: Dictionary = anims[anim_name]
		var row := int(a.get("row", -1))
		var n := int(a.get("frames", 0))
		if row < 0 or row >= rows:
			errs.append("%s 的 row 超出图片" % anim_name)
		if n <= 0 or n > cols:
			errs.append("%s 的 frames 不对" % anim_name)
		for key in ["hit_frame", "release_frame"]:
			if a.has(key) and (int(a[key]) < 0 or int(a[key]) >= n):
				errs.append("%s 的 %s 超出帧数" % [anim_name, key])
		for key in ["hand", "hold"]:
			if a.has(key):
				var pts: Array = a[key]
				if pts.size() != n:
					errs.append("%s 的 %s 要每帧一个点" % [anim_name, key])
				for pt in pts:
					var v := _vec(pt)
					if v.x < 0 or v.y < 0 or v.x > cell.x or v.y > cell.y:
						errs.append("%s 的 %s 超出格子" % [anim_name, key])
						break
	return errs


## 第 row 行第 frame 帧在图集里的区域（纯计算，帧序约定：横排帧、竖排动作、从第 0 列起）
static func frame_region(cell: Vector2, row: int, frame: int) -> Rect2:
	return Rect2(Vector2(frame * cell.x, row * cell.y), cell)


## 图集的格子行列数（纯计算；validate 与拼装工具共用同一口径）
static func grid_size(sheet_size: Vector2, cell: Vector2) -> Vector2i:
	if cell.x <= 0.0 or cell.y <= 0.0:
		return Vector2i.ZERO
	return Vector2i(int(sheet_size.x / cell.x), int(sheet_size.y / cell.y))


## 生成 SpriteFrames；没有帧表返回 null
static func load_frames(dir: String) -> SpriteFrames:
	var info := load_info(dir)
	if info.is_empty():
		return null
	var key := String(info["_dir"])
	if _frames_cache.has(key):
		return _frames_cache[key]
	var tex: Texture2D = info["_texture"]
	var cell := _vec(info.get("cell", [64, 64]))
	var sf := SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")
	var anims: Dictionary = info["anims"]
	for anim_name in anims:
		var a: Dictionary = anims[anim_name]
		sf.add_animation(anim_name)
		sf.set_animation_speed(anim_name, float(a.get("fps", 8)))
		sf.set_animation_loop(anim_name, bool(a.get("loop", false)))
		for i in int(a.get("frames", 1)):
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = frame_region(cell, int(a.get("row", 0)), i)
			sf.add_frame(anim_name, at)
	_frames_cache[key] = sf
	return sf


## 动作名 → 实际有的动作名（按 FALLBACK 一路退，最后退到 idle）
static func resolve(info: Dictionary, anim_name: String) -> String:
	var anims: Dictionary = info.get("anims", {})
	var n := anim_name
	for _i in 6:
		if anims.has(n):
			return n
		n = String(FALLBACK.get(n, "idle"))
	return "idle"


## 某动作某一帧的握枪点（格子内坐标，面朝右）；没有就用 null
static func hand_point(info: Dictionary, anim_name: String, frame: int):
	var a: Dictionary = info.get("anims", {}).get(anim_name, {})
	var pts: Array = a.get("hand", [])
	if pts.is_empty():
		return null
	return _vec(pts[clampi(frame, 0, pts.size() - 1)])


## 清缓存（测试 / 换图后用）
static func clear_cache() -> void:
	_info_cache.clear()
	_frames_cache.clear()


## 公开向量转换（info 里的 [x, y] 数组/Vector2 统一成 Vector2），供渲染侧使用。
static func vec(v) -> Vector2:
	return _vec(v)


static func _vec(v) -> Vector2:
	if v is Array and v.size() >= 2:
		return Vector2(float(v[0]), float(v[1]))
	return Vector2.ZERO


static func _load_tex(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	if FileAccess.file_exists(path):
		var img := Image.load_from_file(path)
		if img != null:
			return ImageTexture.create_from_image(img)
	return null
