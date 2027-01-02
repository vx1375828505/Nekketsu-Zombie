class_name LevelConfig
extends RefCounted
# V1.2 多关卡静态配置：三关名称/场景/波次表/背景色全部数据驱动。
# 普通静态类（非 Autoload），game.gd / level.gd 通过 LevelConfig.get_level(...) 直接读取。
# V2.4 加长关卡：每关后半段加一个「分段」（波次里写 "segment": 地名，开打前显示横幅），
# 第 2、4 关末尾加精英怪（"elite_id"），第 3 关末尾加 Boss（"boss_id"）。
# 带 elite_id / boss_id 的波次：必须打倒它才能进下一波 / 过关。

const LEVELS = {
	1: {
		"bgm": "street",          # V3.5 背景音乐（assets/audio/bgm/）
		"name": "黄昏町街道",
		"backdrop": "city4",          # V3.0 分层街景（assets/backgrounds/）
		"weather": "dusk_wind",          # V3.1 天气（见 scripts/weather.gd 的 PRESETS）
		"weather2": "storm",         # 第二段的天气
		"backdrop2": "city1",         # 第二段换的背景
		"hazards": [{"type": "barrel", "x": 540.0}, {"type": "puddle", "x": 880.0}],
		"subtitle": "鞋柜区·异变始动",
		"scene": "res://scenes/level1.tscn",
		"waves": 7,
		"wave_config": [
			# 每波：{walkers: int, runners: int, fat: int, interval: float}
			{"walkers": 3, "runners": 0, "fat": 0, "interval": 1.5},
			{"walkers": 4, "runners": 1, "fat": 0, "interval": 1.3},
			{"walkers": 3, "runners": 2, "fat": 0, "interval": 1.2, "mutants": {"vampire": 1}},
			{"walkers": 4, "runners": 2, "fat": 1, "interval": 1.0, "mutants": {"bomber": 1}},
			{"walkers": 5, "runners": 3, "fat": 1, "interval": 0.9, "mutants": {"spitter": 1}},
			# V2.4 第二段：后巷
			{"walkers": 4, "runners": 3, "fat": 1, "interval": 0.9, "segment": "后巷", "mutants": {"screamer": 1}},
			{"walkers": 5, "runners": 4, "fat": 2, "interval": 0.8, "mutants": {"bomber": 1, "vampire": 1}},
		],
		"bg_color": Color(0.25, 0.22, 0.18, 1),
	},
	2: {
		"bgm": "school",          # V3.5 背景音乐（assets/audio/bgm/）
		"name": "白鹰高中",
		"backdrop": "city2",          # V3.0 分层街景（assets/backgrounds/）
		"weather": "rain",          # V3.1 天气（见 scripts/weather.gd 的 PRESETS）
		"weather2": "blizzard",     # 第二段突降暴雪（热血足球式冰面打滑+冰雹）
		"backdrop2": "city2_pale",         # 第二段换的背景
		"hazards": [{"type": "puddle", "x": 460.0}, {"type": "billboard", "x": 820.0}],
		"subtitle": "教室与走廊",
		"scene": "res://scenes/level2.tscn",
		"waves": 8,
		"wave_config": [
			{"walkers": 4, "runners": 1, "fat": 0, "interval": 1.4},
			{"walkers": 3, "runners": 3, "fat": 0, "interval": 1.2, "mutants": {"armored": 1}},
			{"walkers": 4, "runners": 2, "fat": 1, "interval": 1.1, "mutants": {"leaper": 1}},
			{"walkers": 5, "runners": 3, "fat": 1, "interval": 1.0, "mutants": {"spitter": 2}},
			{"walkers": 6, "runners": 3, "fat": 2, "interval": 0.8, "mutants": {"armored": 1, "screamer": 1}},
			# V2.4 第二段：体育馆，末尾精英「丧尸屠夫」（食堂大叔）
			{"walkers": 5, "runners": 4, "fat": 2, "interval": 0.8, "segment": "体育馆", "mutants": {"leaper": 2}},
			{"walkers": 4, "runners": 3, "fat": 1, "interval": 0.9, "mutants": {"bomber": 2}},
			{"walkers": 2, "runners": 2, "fat": 0, "interval": 1.2, "elite_id": "zombie_butcher", "mutants": {"armored": 2, "spitter": 1}},
		],
		"bg_color": Color(0.28, 0.25, 0.20, 1),
	},
	3: {
		"bgm": "bosozoku",          # V3.5 背景音乐（assets/audio/bgm/）
		"name": "暴走族聚集地",
		"backdrop": "city1",          # V3.0 分层街景（assets/backgrounds/）
		"weather": "storm",          # V3.1 天气（见 scripts/weather.gd 的 PRESETS）
		"weather2": "tornado",      # 第二段刮起热血龙卷风（卷飞丧尸+吹起主角空中连击）
		"backdrop2": "city1_pale",         # 第二段换的背景
		"subtitle": "天台与体育馆",
		"scene": "res://scenes/level3.tscn",
		"hazards": [{"type": "barrel", "x": 460.0}, {"type": "billboard", "x": 860.0}],
		"waves": 8,
		"wave_config": [
			{"walkers": 5, "runners": 2, "fat": 1, "interval": 1.2, "mutants": {"leaper": 1}},
			{"walkers": 4, "runners": 4, "fat": 1, "interval": 1.0, "mutants": {"bomber": 1, "vampire": 1}},
			{"walkers": 5, "runners": 3, "fat": 2, "interval": 0.9, "mutants": {"screamer": 1, "spitter": 1}},
			{"walkers": 6, "runners": 4, "fat": 2, "interval": 0.8, "mutants": {"armored": 2}},
			{"walkers": 7, "runners": 4, "fat": 2, "interval": 0.7, "mutants": {"giant": 1}},
			{"walkers": 8, "runners": 5, "fat": 3, "interval": 0.6, "mutants": {"leaper": 2, "bomber": 1}},
			# V2.4 第二段：暴走族总部，末尾 Boss「黒雷夜鸦啼ヨゾラ」（被白岳改造）
			{"walkers": 6, "runners": 5, "fat": 2, "interval": 0.7, "segment": "暴走族总部", "mutants": {"vampire": 2, "screamer": 1}},
			{"walkers": 3, "runners": 2, "fat": 1, "interval": 1.0, "boss_id": "street_boss", "mutants": {"armored": 1, "spitter": 2}},
		],
		"bg_color": Color(0.20, 0.25, 0.32, 1),
	},
	4: {
		"bgm": "factory",          # V3.5 背景音乐（assets/audio/bgm/）
		"name": "白岳制药工厂",
		"backdrop": "factory",          # V3.0 分层街景（assets/backgrounds/）
		"weather": "toxic_fog",          # V3.1 天气（见 scripts/weather.gd 的 PRESETS）
		"weather2": "quake",             # 第二段突发工厂地震（土元素，跳起可躲震波）
		"backdrop2": "factory",         # 第二段换的背景
		"subtitle": "商店街·霓虹夜",
		"scene": "res://scenes/level4.tscn",
		"hazards": [{"type": "puddle", "x": 420.0}, {"type": "barrel", "x": 760.0}],
		"waves": 9,
		"wave_config": [
			# 每波：{walkers: int, runners: int, fat: int, interval: float}
			{"walkers": 5, "runners": 2, "fat": 1, "interval": 1.1, "mutants": {"spitter": 1}},
			{"walkers": 5, "runners": 3, "fat": 2, "interval": 1.0, "mutants": {"armored": 1, "vampire": 1}},
			{"walkers": 6, "runners": 4, "fat": 2, "interval": 0.9, "mutants": {"bomber": 2}},
			{"walkers": 6, "runners": 4, "fat": 3, "interval": 0.8, "mutants": {"leaper": 2, "screamer": 1}},
			{"walkers": 7, "runners": 5, "fat": 3, "interval": 0.7, "mutants": {"giant": 1}},
			{"walkers": 8, "runners": 5, "fat": 4, "interval": 0.6, "mutants": {"spitter": 2, "armored": 1}},
			# V2.4 第二段：地下实验室，末尾精英「改造暴走族」+「丧尸屠夫」
			{"walkers": 6, "runners": 5, "fat": 3, "interval": 0.7, "segment": "地下实验室", "mutants": {"bomber": 2, "vampire": 1}},
			{"walkers": 3, "runners": 2, "fat": 1, "interval": 1.0, "elite_id": "bosozoku_leader", "mutants": {"screamer": 1, "leaper": 2}},
			{"walkers": 3, "runners": 3, "fat": 1, "interval": 1.0, "elite_id": "zombie_butcher", "mutants": {"giant": 1, "armored": 2}},
		],
		"bg_color": Color(0.10, 0.12, 0.14, 1),
	},
	5: {
		"bgm": "final",          # V3.5 背景音乐（assets/audio/bgm/）
		"name": "终章·最终 Boss 战",
		"backdrop": "city3",          # V3.0 分层街景（assets/backgrounds/）
		"weather": "heatwave",           # 终章一段烈日火雨（火元素），二段切换雷雨（雷元素）
		"weather2": "storm",         # 第二段的天气
		"backdrop2": "city3_pale",         # 第二段换的背景
		"hazards": [{"type": "barrel", "x": 380.0}, {"type": "puddle", "x": 640.0}, {"type": "barrel", "x": 920.0}],
		"subtitle": "工厂深处·终局",
		"scene": "res://scenes/level5.tscn",
		"waves": 3,
		"wave_config": [
			# 前 2 波：精英 + 小怪混合波
			{"walkers": 4, "runners": 3, "fat": 1, "interval": 1.0, "mutants": {"bomber": 1, "spitter": 1}},
			{"walkers": 5, "runners": 4, "fat": 2, "interval": 0.9, "mutants": {"armored": 2, "leaper": 1}},
			# 第 3 波：Boss 波（boss_id 为新增可选字段，原有字段保留）
			{"walkers": 3, "runners": 2, "fat": 1, "interval": 0.8, "boss_id": "final_boss", "mutants": {"giant": 1, "vampire": 1}},
		],
		"bg_color": Color(0.10, 0.12, 0.14, 1),
	},
}


# V3.6 剧情包关卡覆盖表（当 ProfilePort.mode() == "pack" 时优先读取）
static var pack_levels: Dictionary = {}
static var active_pack_id: String = ""


static func set_pack_levels(pack_id: String, lvls: Dictionary) -> void:
	active_pack_id = pack_id
	pack_levels = lvls.duplicate(true)


static func clear_pack_levels() -> void:
	active_pack_id = ""
	pack_levels.clear()


static func get_level(index: int) -> Dictionary:
	if ProfilePort.mode() == "pack" and not pack_levels.is_empty():
		return pack_levels.get(index, {})
	return LEVELS.get(index, {})


static func get_wave_config(level_index: int, wave: int) -> Dictionary:
	var lv = get_level(level_index)
	if lv.is_empty():
		return {}
	var wc = lv.get("wave_config", [])
	if wave >= 0 and wave < wc.size():
		return wc[wave]
	return {}


static func get_total_waves(level_index: int) -> int:
	var lv: Dictionary = get_level(level_index)
	if lv.is_empty():
		return 0
	return int(lv.get("waves", 5))
