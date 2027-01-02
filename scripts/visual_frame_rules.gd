class_name VisualFrameRules
extends RefCounted
## 战斗实体视觉纯规则：帧路径映射与图集切片计算（Z-VISUAL-DECOUPLE C 路）。
## 全 static 纯函数；贴图加载经 VisualAssets，碰撞/战斗逻辑不在此。

const AIM_POSE_BASE := 900


## 道具/武器图标路径（原各实体内联 "res://assets/items/%s.png"）。
static func item_texture_path(item: String) -> String:
	return VisualAssets.asset_path("items/%s.png" % item)


## 丧尸皮肤图集路径（原 zombie._skin_frames 内联拼接）。
static func zombie_skin_path(skin_name: String, anim: String) -> String:
	return VisualAssets.asset_path("zombies/%s_%s.png" % [skin_name, anim])


## 主角姿态帧路径：idx>=900 为瞄准帧 aim_%02d（原 player._pose_tex）。
static func pose_frame_path(pose_dir: String, idx: int) -> String:
	if idx >= AIM_POSE_BASE:
		return VisualAssets.join_path(pose_dir, "aim_%02d.png" % (idx - AIM_POSE_BASE))
	return VisualAssets.join_path(pose_dir, "%03d.png" % idx)


## 横向图集帧数（原 zombie: int(tex_width / frame_w)）。
static func sheet_frame_count(tex_width: float, frame_w: float) -> int:
	return int(tex_width / frame_w)


## 横向图集第 i 帧区域（原 zombie AtlasTexture.region）。
static func sheet_frame_region(i: int, frame_size: Vector2) -> Rect2:
	return Rect2(i * frame_size.x, 0, frame_size.x, frame_size.y)
