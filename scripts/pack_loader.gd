class_name PackLoader
extends RefCounted
# V3.6 剧情包（DLC）扫描与加载器（路线图 5.7）
# 扫描 res://dlc/*/pack.gd（兼容导出后的 .gdc / .remap），每个包提供：
#   info()     -> {id, name, desc, version, levels_count, features}
#   register() -> 注册新天气/色调/背景/道具/变异丧尸/挑战关等
#   levels()   -> {1: {...}, 2: {...}, ...}
#   story()    -> {opening, level_intro, level_outro, segment, boss_intro, boss_defeat, ending_good, ending_normal, portraits}

const DLC_DIR := "res://dlc"
const BUILTIN_PACKS := [
	"res://dlc/chapter2/pack.gd",
]

static var _loaded: bool = false
static var _packs: Dictionary = {}   # pack_id -> {info, obj, path}
static var _order: Array = []


static func ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	var paths: Array = []
	for bp in BUILTIN_PACKS:
		if ResourceLoader.exists(bp) and not paths.has(bp):
			paths.append(bp)
	var da := DirAccess.open(DLC_DIR)
	if da != null:
		for sub in da.get_directories():
			if sub.begins_with(".") or sub.begins_with("_"):
				continue
			var candidate := "%s/%s/pack.gd" % [DLC_DIR, sub]
			if ResourceLoader.exists(candidate) and not paths.has(candidate):
				paths.append(candidate)
	for p in paths:
		_load_pack_script(String(p))


static func _load_pack_script(path: String) -> void:
	var res := ResourceLoader.load(path)
	if res == null or not (res is Script):
		push_warning("PackLoader: 无法加载剧情包脚本 " + path)
		return
	var obj: Object = (res as Script).new()
	if obj == null or not obj.has_method("info"):
		push_warning("PackLoader: 剧情包缺少 info() 方法 " + path)
		return
	var info: Dictionary = obj.call("info")
	var pid := String(info.get("id", ""))
	if pid == "":
		pid = path.get_base_dir().get_file()
		info["id"] = pid
	if obj.has_method("register"):
		obj.call("register")
	var lvls: Dictionary = obj.call("levels") if obj.has_method("levels") else {}
	info["levels_count"] = lvls.size()
	var lvl_names: Array = []
	var keys := lvls.keys()
	keys.sort()
	for k in keys:
		lvl_names.append(String((lvls[k] as Dictionary).get("name", "关卡 %s" % str(k))))
	info["level_names"] = lvl_names
	_packs[pid] = {
		"info": info,
		"obj": obj,
		"path": path,
	}
	if not _order.has(pid):
		_order.append(pid)
	# 同步登记到 DlcRegistry（保持旧接口兼容）
	DlcRegistry.register_dlc(pid, {
		"name": String(info.get("name", pid)),
		"version": String(info.get("version", "1.0.0")),
		"enabled": true,
		"contents": {
			"levels": lvl_names,
		},
	})


static func list_packs() -> Array:
	ensure_loaded()
	var out: Array = []
	for pid in _order:
		if _packs.has(pid):
			out.append((_packs[pid] as Dictionary)["info"])
	return out


static func get_pack_info(pack_id: String) -> Dictionary:
	ensure_loaded()
	if not _packs.has(pack_id):
		return {}
	return (_packs[pack_id] as Dictionary)["info"]


static func activate_pack(pack_id: String) -> bool:
	ensure_loaded()
	if not _packs.has(pack_id):
		return false
	var entry: Dictionary = _packs[pack_id]
	var obj: Object = entry["obj"]
	var lvls: Dictionary = obj.call("levels") if obj.has_method("levels") else {}
	var st: Dictionary = obj.call("story") if obj.has_method("story") else {}
	if lvls.is_empty():
		return false
	ProfilePort.set_mode("pack")
	ProfilePort.set_pack_id(pack_id)
	LevelConfig.set_pack_levels(pack_id, lvls)
	StoryData.set_pack_story(st)
	StoryData.opening_seen = false
	return true


static func clear_active_pack() -> void:
	ProfilePort.set_pack_id("")
	LevelConfig.clear_pack_levels()
	StoryData.clear_pack_story()
