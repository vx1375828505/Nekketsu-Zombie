class_name CodexMotionAnim
extends Sprite2D
## Codex seq827/832 骨点分段插值动画管线（生产运行时）。
## 精灵表由 tools 侧分段 warp 生成：112x96 格、锚点 (48,80)、统一朝右、
## 最近邻、透明留白、一行一动作。本节点只按帧表 fps 推进有效帧，
## 镜像绕锚点（flip 不漂移脚底），不做整图拉伸、不做交叉淡化混帧。
## 清晰度：texture_filter 强制最近邻 + 整数倍缩放，像素边缘不糊。

signal action_finished(action: String)
signal anim_frame(action: String, frame: int)

const SHEET := "res://assets/characters/codex_motion/codex_motion_sheet.png"
const META := "res://assets/characters/codex_motion/codex_motion_sheet.json"

var character := "hero"
var action := "idle"
var facing := 1
var _rows := {}          # "hero/idle" -> {row, frames, fps}
var _cell := Vector2i(112, 96)
var _anchor := Vector2i(48, 80)
var _frame := 0
var _t := 0.0
var _loop := true
var _playing := true

func _init(p_character := "hero", p_scale := 1.0) -> void:
	character = p_character
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	scale = Vector2(p_scale, p_scale)

func _ready() -> void:
	_load_meta()
	_apply_region()

func _load_meta() -> void:
	if not _rows.is_empty():
		return
	var f := FileAccess.open(META, FileAccess.READ)
	if f == null:
		push_error("codex_motion meta missing: " + META)
		return
	var data: Dictionary = JSON.parse_string(f.get_as_text())
	_cell = Vector2i(int(data.cell[0]), int(data.cell[1]))
	_anchor = Vector2i(int(data.anchor[0]), int(data.anchor[1]))
	for r in data.rows:
		_rows["%s/%s" % [r.character, r.action]] = {
			"row": int(r.row), "frames": int(r.frames), "fps": float(r.fps), "loop": bool(r.get("loop", true))}
	if texture == null:
		if ResourceLoader.exists(SHEET):
			texture = load(SHEET)
		else:  # 未经编辑器导入时直读 PNG（本地开发兜底）
			var img := Image.load_from_file(ProjectSettings.globalize_path(SHEET))
			if img:
				texture = ImageTexture.create_from_image(img)

func has_action(a: String) -> bool:
	_load_meta()
	return _rows.has("%s/%s" % [character, a])

func play(a: String, loop := true) -> void:
	_load_meta()
	if _rows.has("%s/%s" % [character, a]):
		loop = loop and bool(_rows["%s/%s" % [character, a]].get("loop", true))
	if not has_action(a):
		push_warning("no action %s/%s" % [character, a])
		return
	if a != action or not _playing:
		action = a
		_frame = 0
		_t = 0.0
	_loop = loop
	_playing = true
	_apply_region()

func set_facing(dir: int) -> void:
	if dir != 0:
		facing = signi(dir)
	_apply_region()

func _row() -> Dictionary:
	return _rows.get("%s/%s" % [character, action], {"row": 0, "frames": 1, "fps": 12.0})

func _apply_region() -> void:
	region_enabled = true
	region_rect = Rect2(_frame * _cell.x, int(_row().row) * _cell.y, _cell.x, _cell.y)
	# 锚点对齐节点原点（脚底）；镜像绕锚点，脚底不漂移
	centered = false
	offset = Vector2(-_anchor.x, -_anchor.y)
	flip_h = facing < 0
	if flip_h:
		offset.x = -(_cell.x - _anchor.x)

func _process(delta: float) -> void:
	if not _playing:
		return
	var r := _row()
	_t += delta
	var step := 1.0 / maxf(1.0, float(r.fps))
	while _t >= step:
		_t -= step
		_frame += 1
		if _frame >= int(r.frames):
			if _loop:
				_frame = 0
			else:
				_frame = int(r.frames) - 1
				_playing = false
				action_finished.emit(action)
				break
		anim_frame.emit(action, _frame)
	_apply_region()

## 枪口世界坐标（持枪帧枪在右上区），供开火当帧出弹/火光对齐
func muzzle_global() -> Vector2:
	return global_position + Vector2(facing * 58.0 * scale.x, -46.0 * scale.y)

## 按目标身高缩放（body 约 56 逻辑px，cell 含 2x 源图时自动换算）
func set_display_height(h: float) -> void:
	_load_meta()
	var body_px := 56.0 * float(_cell.y) / 96.0
	var k := h / maxf(body_px, 1.0)
	scale = Vector2(k, k)
