extends SceneTree
## Z-VISUAL-DECOUPLE 专项回归：资源适配层路径/缺件/注入、帧映射纯函数、源码契约。

const VA := preload("res://scripts/visual_assets.gd")
const VFR := preload("res://scripts/visual_frame_rules.gd")
const SS := preload("res://scripts/sprite_sheet.gd")


func _init() -> void:
	print("== 视觉解耦回归测试 ==")
	# 路径构建
	assert(VA.asset_path("ui/a.png") == "res://assets/ui/a.png", "asset_path")
	assert(VA.character_frame_path("pompadour", 0) == "res://assets/characters/pompadour/000.png",
		"character_frame_path int")
	assert(VA.join_path("res://assets/bg/", "layer.png") == "res://assets/bg/layer.png", "join_path 去尾斜杠")
	assert(VA.join_path("res://assets/bg", "layer.png") == "res://assets/bg/layer.png", "join_path 无尾斜杠")
	# 缺件语义：不存在返回 null/false，不报错
	assert(VA.texture("res://assets/__missing__/nope.png") == null, "缺图返回 null")
	assert(not VA.has("res://assets/__missing__/nope.png"), "缺图 has=false")
	# 测试注入
	var img := Image.create(2, 2, false, Image.FORMAT_RGBA8)
	var tex := ImageTexture.create_from_image(img)
	VA.set_override_for_test("res://assets/__test__/fake.png", tex)
	assert(VA.texture("res://assets/__test__/fake.png") == tex, "注入贴图转发")
	VA.clear_overrides_for_test()
	assert(VA.texture("res://assets/__test__/fake.png") == null, "清除注入后缺图 null")
	# 帧映射纯函数
	assert(VFR.sheet_frame_count(256.0, 64.0) == 4, "图集帧数")
	assert(VFR.sheet_frame_region(2, Vector2(64, 64)) == Rect2(128, 0, 64, 64), "帧区域")
	assert(SS.frame_region(Vector2(64, 64), 1, 2) == Rect2(128, 64, 64, 64), "sprite_sheet 帧区域")
	assert(SS.grid_size(Vector2(256, 128), Vector2(64, 64)) == Vector2i(4, 2), "网格尺寸")
	assert(SS.vec([32, 60]) == Vector2(32, 60), "公开 vec 转换")
	# 源码契约：迁移文件不再直用 ResourceLoader 动态贴图加载
	for path in ["res://scripts/backdrop.gd", "res://scripts/fx.gd",
			"res://scripts/codex_panel.gd", "res://scripts/dialog_box.gd",
			"res://scripts/destructible.gd", "res://scripts/grenade.gd"]:
		assert(not FileAccess.get_file_as_string(path).contains("ResourceLoader."),
			path + " 应经 VisualAssets")
	assert(not FileAccess.get_file_as_string("res://scripts/player.gd").contains("SpriteSheet._vec"),
		"player 不直用 SpriteSheet 私有函数")
	print("visual decoupling ok")
	print("== 视觉解耦回归全部通过 ==")
	quit()
