class_name SkinKit
extends RefCounted
# V3.0 Boss / 精英换皮：原来是色块拼的方块人，现在套上画好的人物 / 丧尸贴图。
# 原来的色块节点保留（旧代码还会去改它们的颜色和角度），只是不显示。
# - 丧尸皮（green / gray / girl）：ashuuya「128x128 2D Zombies」，CC0，带走路动画
# - 人物皮（kunio 系贴图目录名，如 onizuka）：仓库里已有的 21x34 像素人物

const ZOMBIE_FRAME := Vector2(120, 140)
const ZOMBIE_ANCHOR_X := 44.0
const ZOMBIE_BODY_H := 128.0   # 帧里人物大约高 128 像素


# visual：要套皮的 Visual 节点；feet_y：脚底在本地坐标的 y；height：人物想要多高（世界单位）
static func apply(visual: Node2D, kind: String, feet_y: float, height: float, tint: Color = Color.WHITE) -> Node2D:
	for c in visual.get_children():
		if c is CanvasItem and not (c is Label):
			(c as CanvasItem).visible = false
	var vs := visual.scale.abs()
	vs.x = maxf(vs.x, 0.01)
	vs.y = maxf(vs.y, 0.01)
	var node: Node2D
	if kind in ["green", "gray", "girl"]:
		var spr := AnimatedSprite2D.new()
		spr.sprite_frames = Zombie._skin_frames(kind)
		spr.centered = false
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		var k := height / ZOMBIE_BODY_H
		spr.scale = Vector2(k / vs.x, k / vs.y)
		spr.position = Vector2(-ZOMBIE_ANCHOR_X * spr.scale.x, feet_y / vs.y - (ZOMBIE_FRAME.y - 2) * spr.scale.y)
		spr.play("walk")
		node = spr
	else:
		var s := Sprite2D.new()
		s.texture = VisualAssets.texture(VisualAssets.character_frame_path(kind, 0))
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var k2 := height / 34.0
		s.scale = Vector2(k2 / vs.x, k2 / vs.y)
		s.position = Vector2(0, feet_y / vs.y - 17.0 * s.scale.y)
		node = s
		# 原地呼吸起伏，别像贴纸一样僵着
		var tw := s.create_tween().set_loops()
		tw.tween_property(s, "scale:y", s.scale.y * 1.04, 0.5).set_trans(Tween.TRANS_SINE)
		tw.tween_property(s, "scale:y", s.scale.y, 0.5).set_trans(Tween.TRANS_SINE)
	node.name = "Skin"
	node.self_modulate = tint
	visual.add_child(node)
	visual.move_child(node, 0)
	return node
