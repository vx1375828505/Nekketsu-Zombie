extends RefCounted
# V3.6 首个官方示范 DLC 剧情包：《续章：黄昏暗流》
# 包含路线图 5.4 的 3 个新关卡：地铁站 / 白岳附属医院 / 黄昏货柜码头
# 配套新分层像素背景、新天气/色调、场景机关（漏电水坑 / 爆炸油桶 / 坍塌广告牌）与完整漫画分镜剧情。


func info() -> Dictionary:
	return {
		"id": "chapter2",
		"name": "续章：黄昏暗流",
		"version": "1.0.0",
		"desc": "白岳工厂倒塌后，地下地铁、附属医院与货柜码头仍藏着残余原液。三关全新战场，迎战幕后余党！",
		"features": "地铁站 / 医院 / 码头新场景 · 漏电水坑 / 爆炸油桶 / 坍塌广告牌机关",
	}


func register() -> void:
	# 仅当无 2.5D / 高清 / V4.0 全景资源时才注册 V3.6 4 层 SVG 回退参数，
	# 避免在 bg_full.png 存在时把 Backdrop.SETS 的 scroll [0.85] 与 feet 222/224 覆盖回旧参数。
	var svg_fallbacks: Dictionary = {
		"subway": {
			"feet": 212,
			"scroll": [0.1, 0.4, 0.75, 1.0],
			"ground": Color(0.12, 0.14, 0.18),
		},
		"hospital": {
			"feet": 216,
			"scroll": [0.08, 0.35, 0.7, 1.0],
			"ground": Color(0.22, 0.28, 0.31),
		},
		"harbor": {
			"feet": 214,
			"scroll": [0.05, 0.25, 0.6, 1.0],
			"ground": Color(0.15, 0.20, 0.23),
		},
	}
	for raw_key in ["subway", "hospital", "harbor"]:
		var bg_key: String = String(raw_key)
		var bg_dir: String = "res://assets/backgrounds/" + bg_key
		var has_hd: bool = Backdrop.SETS_25D.has(bg_key) or ResourceLoader.exists(bg_dir + "/bg_hd.png") or ResourceLoader.exists(bg_dir + "/bg_full.png") or FileAccess.file_exists(bg_dir + "/bg_hd.png") or FileAccess.file_exists(bg_dir + "/bg_full.png")
		if has_hd and Backdrop.SETS.has(bg_key):
			continue
		var cfg: Dictionary = svg_fallbacks[bg_key]
		if has_hd:
			cfg = {"feet": 222, "scroll": [0.85], "ground": cfg["ground"]}
		Backdrop.register_set(bg_key, cfg)

	# 注册新色调与新天气
	Weather.register_grade("subway", {
		"tint": Color(0.84, 0.92, 1.0),
		"shadow": Color(0.05, 0.07, 0.14),
		"sat": 0.78,
		"con": 1.22,
	})
	Weather.register_grade("hospital", {
		"tint": Color(0.82, 0.98, 0.92),
		"shadow": Color(0.05, 0.12, 0.11),
		"sat": 0.72,
		"con": 1.18,
	})
	Weather.register_grade("harbor", {
		"tint": Color(0.85, 0.88, 1.0),
		"shadow": Color(0.06, 0.08, 0.18),
		"sat": 0.86,
		"con": 1.24,
	})
	Weather.register_preset("subway_flicker", {
		"wind": 0.2,
		"debris": 12,
		"fog": 0.25,
		"grade": "subway",
		"darkness": 0.26,
	})
	Weather.register_preset("hospital_mist", {
		"fog": 0.55,
		"wind": 0.08,
		"debris": 4,
		"grade": "hospital",
		"darkness": 0.22,
	})
	Weather.register_preset("harbor_gale", {
		"rain": 230,
		"wind": 0.85,
		"gusts": true,
		"debris": 16,
		"lightning": [6.0, 10.0],
		"grade": "harbor",
		"darkness": 0.28,
	})


func levels() -> Dictionary:
	return {
		1: {
			"bgm": "bosozoku",
			"name": "黄昏地铁站",
			"backdrop": "subway",
			"backdrop2": "subway",
			"weather": "subway_flicker",
			"weather2": "toxic_fog",
			"subtitle": "末班车月台·漏电封锁",
			"scene": "res://scenes/level1.tscn",
			"waves": 6,
			"hazards": [
				{"type": "puddle", "x": 360.0},
				{"type": "barrel", "x": 600.0},
				{"type": "billboard", "x": 820.0},
				{"type": "puddle", "x": 990.0},
				{"type": "barrel", "x": 1120.0},
			],
			"wave_config": [
				{"walkers": 4, "runners": 2, "fat": 0, "interval": 1.2, "mutants": {"leaper": 1}},
				{"walkers": 4, "runners": 3, "fat": 1, "interval": 1.1, "mutants": {"bomber": 1}},
				{"walkers": 5, "runners": 3, "fat": 1, "interval": 1.0, "mutants": {"armored": 1, "spitter": 1}},
				{"walkers": 5, "runners": 4, "fat": 2, "interval": 0.9, "segment": "地下隧道", "mutants": {"screamer": 1, "vampire": 1}},
				{"walkers": 6, "runners": 4, "fat": 2, "interval": 0.8, "mutants": {"bomber": 2, "leaper": 1}},
				{"walkers": 3, "runners": 2, "fat": 1, "interval": 1.0, "elite_id": "zombie_butcher", "mutants": {"armored": 1, "spitter": 1}},
			],
			"bg_color": Color(0.10, 0.12, 0.16, 1),
		},
		2: {
			"bgm": "school",
			"name": "白岳附属医院",
			"backdrop": "hospital",
			"backdrop2": "hospital",
			"weather": "hospital_mist",
			"weather2": "storm",
			"subtitle": "急诊走廊·白雾异变",
			"scene": "res://scenes/level2.tscn",
			"waves": 6,
			"hazards": [
				{"type": "barrel", "x": 320.0},
				{"type": "puddle", "x": 540.0},
				{"type": "billboard", "x": 740.0},
				{"type": "barrel", "x": 960.0},
				{"type": "puddle", "x": 1100.0},
			],
			"wave_config": [
				{"walkers": 5, "runners": 2, "fat": 1, "interval": 1.1, "mutants": {"spitter": 2}},
				{"walkers": 5, "runners": 3, "fat": 1, "interval": 1.0, "mutants": {"vampire": 2}},
				{"walkers": 6, "runners": 4, "fat": 2, "interval": 0.9, "mutants": {"armored": 2, "bomber": 1}},
				{"walkers": 5, "runners": 4, "fat": 2, "interval": 0.85, "segment": "隔离病房", "mutants": {"giant": 1, "screamer": 1}},
				{"walkers": 6, "runners": 5, "fat": 2, "interval": 0.8, "mutants": {"leaper": 2, "spitter": 2}},
				{"walkers": 3, "runners": 3, "fat": 1, "interval": 0.95, "elite_id": "bosozoku_leader", "mutants": {"bomber": 2, "vampire": 1}},
			],
			"bg_color": Color(0.12, 0.20, 0.22, 1),
		},
		3: {
			"bgm": "final",
			"name": "黄昏货柜码头",
			"backdrop": "harbor",
			"backdrop2": "harbor",
			"weather": "harbor_gale",
			"weather2": "storm",
			"subtitle": "深夜泊位·截断走私船",
			"scene": "res://scenes/level5.tscn",
			"waves": 5,
			"hazards": [
				{"type": "barrel", "x": 300.0},
				{"type": "puddle", "x": 490.0},
				{"type": "billboard", "x": 690.0},
				{"type": "barrel", "x": 880.0},
				{"type": "billboard", "x": 1060.0},
			],
			"wave_config": [
				{"walkers": 5, "runners": 3, "fat": 2, "interval": 1.0, "mutants": {"bomber": 2, "armored": 1}},
				{"walkers": 6, "runners": 4, "fat": 2, "interval": 0.9, "mutants": {"leaper": 2, "spitter": 2}},
				{"walkers": 6, "runners": 4, "fat": 2, "interval": 0.85, "segment": "主泊位", "mutants": {"giant": 1, "vampire": 2}},
				{"walkers": 6, "runners": 5, "fat": 3, "interval": 0.8, "mutants": {"screamer": 1, "bomber": 2, "armored": 1}},
				{"walkers": 3, "runners": 2, "fat": 1, "interval": 0.9, "boss_id": "final_boss", "mutants": {"giant": 1, "spitter": 1}},
			],
			"bg_color": Color(0.10, 0.14, 0.22, 1),
		},
	}


func story() -> Dictionary:
	return {
		"opening": [
			{"who": "narr", "text": "白岳工厂崩塌三天后，黄昏町本该迎来平静。", "place": "续章 · 黄昏地铁站"},
			{"who": "小雪", "text": "哥！地铁末班车发来求救信号，地下通道里又冒出绿雾了！"},
			{"who": "buddy", "text": "白岳的残党想走地下把原液运出城？做梦！"},
			{"who": "hero", "text": "当心脚下漏电的水坑和油桶——走，杀进地铁站！"},
		],
		"level_intro": {
			2: [
				{"who": "护士长", "text": "你们来得正好！白岳附属医院的隔离区失守了，原液样本还在里头！", "place": "白岳附属医院 · 急诊走廊"},
				{"who": "hero", "text": "伤员先撤出去，里面的丧尸交给我们。"},
				{"who": "buddy", "text": "顺便把天花板摇摇欲坠的牌子打下来砸它们！"},
			],
			3: [
				{"who": "码头老大", "text": "海风这么大还敢追过来？这批货今晚必须出海！", "place": "黄昏货柜码头 · 深夜泊位"},
				{"who": "hero", "text": "想把病毒送到别的城市？先问过我们的拳头和枪！"},
				{"who": "buddy", "text": "把整片码头的油桶一起点着，送他们上天！"},
			],
		},
		"level_outro": {
			1: [
				{"who": "hero", "text": "月台清干净了。地上的箱子印着「白岳附属医院」。"},
				{"who": "buddy", "text": "下一站去医院，别让那群家伙把样本转走！"},
			],
			2: [
				{"who": "护士长", "text": "太感谢了！刚才听见他们说，最后一批样本已经拉去货柜码头装船了。"},
				{"who": "hero", "text": "货柜码头吗……走，今晚彻底做个了断！"},
			],
		},
		"segment": {
			"1:地下隧道": [
				{"who": "buddy", "text": "前面电线全断了，水坑一闪一闪的，踩上去准触电！"},
			],
			"2:隔离病房": [
				{"who": "hero", "text": "白雾越来越浓……隔离病房就在前面，打起精神！"},
			],
			"3:主泊位": [
				{"who": "码头老大", "text": "货轮马上起锚！把最强那台家伙放出来拦住他们！"},
			],
		},
		"boss_intro": {
			"zombie_butcher": [
				{"who": "食堂大叔", "text": "末班车……谁也……别想走……！"},
				{"who": "hero", "text": "连地铁站都有这大家伙，先放倒再说！"},
			],
			"bosozoku_leader": [
				{"who": "改造兵", "text": "样本……绝不……交出去……！"},
				{"who": "buddy", "text": "又是个被药水洗脑的硬茬，小心应付！"},
			],
			"final_boss": [
				{"who": "码头老大", "text": "既然挡我的财路，就一起沉进黄昏海里吧！"},
				{"who": "hero", "text": "黄昏町的事，就在这片码头画上句号！"},
			],
		},
		"boss_defeat": {
			"zombie_butcher": [
				{"who": "buddy", "text": "总算放倒了，前面出口就是医院方向！"},
			],
			"bosozoku_leader": [
				{"who": "护士长", "text": "医疗队接手这里，你们快去码头！"},
			],
		},
		"ending_good": [
			{"who": "narr", "text": "货轮的引擎熄火，最后一批原液箱沉入海底销毁。", "place": "黄昏码头 · 黎明"},
			{"who": "小雪", "text": "哥！医院那边说全城监测已经全部归零了！"},
			{"who": "buddy", "text": "地铁、医院、码头跑了个遍，这次拉面得加双份叉烧！"},
			{"who": "hero", "text": "行！只要黄昏町还在，我们随时上阵。　—— 续章·完（好结局）——"},
		],
		"ending_normal": [
			{"who": "narr", "text": "走私船被彻底截停，残余的原液危机终于画上句号。", "place": "黄昏码头 · 黎明"},
			{"who": "hero", "text": "海风真冷啊……回去把搭档接回来，再去吃碗热拉面。"},
			{"who": "narr", "text": "—— 续章·完 ——"},
		],
	}
