class_name VisualAssets
extends RefCounted
## 视觉资源适配层：动态贴图加载与素材路径拼接的唯一入口。
##
## 调用方只给路径/相对名，不再各自 ResourceLoader.exists + load 拼 fallback；
## 资源缺失统一返回 null，调用方按原 fallback 顺序处理。测试可注入假贴图。

static var _cache: Dictionary = {}
static var _overrides: Dictionary = {}


static func set_override_for_test(path: String, tex: Texture2D) -> void:
	_overrides[path] = tex


static func clear_overrides_for_test() -> void:
	_overrides.clear()


static func has(path: String) -> bool:
	if _overrides.has(path):
		return _overrides[path] != null
	return path != "" and ResourceLoader.exists(path)


static func texture(path: String) -> Texture2D:
	if _overrides.has(path):
		return _overrides[path] as Texture2D
	if _cache.has(path):
		return _cache[path] as Texture2D
	if path == "" or not ResourceLoader.exists(path):
		return null
	var tex := load(path) as Texture2D
	if tex != null:
		_cache[path] = tex
	return tex


static func asset_path(rel: String) -> String:
	return "res://assets/" + rel.trim_prefix("/")


static func character_frame_path(skin: String, frame: Variant) -> String:
	# frame 为 int 时格式化 000.png；为 String 时按文件名原样拼（兼容已有调用）。
	if frame is int:
		return "res://assets/characters/%s/%03d.png" % [skin, frame]
	return join_path("res://assets/characters/" + skin, String(frame))


static func join_path(dir: String, file: String) -> String:
	return dir.trim_suffix("/") + "/" + file.trim_prefix("/")
