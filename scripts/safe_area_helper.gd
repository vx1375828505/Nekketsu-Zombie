class_name SafeAreaHelper
extends RefCounted
# 安卓横屏刘海 / 挖孔 / 手势导航条安全区公共工具。
# 支持测试注入（安全区、视口可见区域、最终变换），确保逻辑测试与多分辨率/旋转幂等可测。

static var _override_enabled: bool = false
static var _override_safe_area: Rect2 = Rect2()
static var _override_visible_rect: Rect2 = Rect2()
static var _override_final_transform: Transform2D = Transform2D.IDENTITY


static func set_test_override(safe_area: Rect2, visible_rect: Rect2, final_transform: Transform2D = Transform2D.IDENTITY) -> void:
	_override_enabled = true
	_override_safe_area = safe_area
	_override_visible_rect = visible_rect
	_override_final_transform = final_transform


static func clear_test_override() -> void:
	_override_enabled = false
	_override_safe_area = Rect2()
	_override_visible_rect = Rect2()
	_override_final_transform = Transform2D.IDENTITY


static func has_test_override() -> bool:
	return _override_enabled


static func compute_margins(safe_area: Rect2, visible_rect: Rect2, final_transform: Transform2D = Transform2D.IDENTITY) -> Dictionary:
	var zero := {"left": 0.0, "top": 0.0, "right": 0.0, "bottom": 0.0}
	if safe_area.size.x <= 0.0 or safe_area.size.y <= 0.0:
		return zero
	if visible_rect.size.x <= 0.0 or visible_rect.size.y <= 0.0:
		return zero
	if is_zero_approx(final_transform.determinant()):
		return zero
	var inv := final_transform.affine_inverse()
	var a: Vector2 = inv * safe_area.position
	var b: Vector2 = inv * safe_area.end
	var min_x := minf(a.x, b.x)
	var max_x := maxf(a.x, b.x)
	var min_y := minf(a.y, b.y)
	var max_y := maxf(a.y, b.y)
	var left_m := maxf(0.0, min_x - visible_rect.position.x)
	var top_m := maxf(0.0, min_y - visible_rect.position.y)
	var right_m := maxf(0.0, visible_rect.end.x - max_x)
	var bottom_m := maxf(0.0, visible_rect.end.y - max_y)
	# 防退化保护：避免极端异常系统回报导致左右/上下边距吞没视口（剩余可用宽/高不足 10% 时钳制）
	if left_m + right_m >= visible_rect.size.x * 0.9:
		var max_side_x := visible_rect.size.x * 0.45
		left_m = minf(left_m, max_side_x)
		right_m = minf(right_m, max_side_x)
	if top_m + bottom_m >= visible_rect.size.y * 0.9:
		var max_side_y := visible_rect.size.y * 0.45
		top_m = minf(top_m, max_side_y)
		bottom_m = minf(bottom_m, max_side_y)
	return {"left": left_m, "top": top_m, "right": right_m, "bottom": bottom_m}


static func margins(viewport: Viewport) -> Dictionary:
	if _override_enabled:
		return compute_margins(_override_safe_area, _override_visible_rect, _override_final_transform)
	if viewport == null:
		return {"left": 0.0, "top": 0.0, "right": 0.0, "bottom": 0.0}
	var safe := Rect2(DisplayServer.get_display_safe_area())
	return compute_margins(safe, viewport.get_visible_rect(), viewport.get_final_transform())


static func visible_size(viewport: Viewport) -> Vector2:
	if _override_enabled:
		return _override_visible_rect.size
	if viewport == null:
		return Vector2(1280.0, 720.0)
	return viewport.get_visible_rect().size


static func capture_offsets(ctrl: Control) -> Vector4:
	if ctrl == null:
		return Vector4.ZERO
	return Vector4(ctrl.offset_left, ctrl.offset_top, ctrl.offset_right, ctrl.offset_bottom)


# 幂等平移：基于首次记录的基准偏移成对调整四边，宽高恒定且不累计漂移
static func apply_shifted_offsets(ctrl: Control, base: Vector4, dx: float, dy: float) -> void:
	if ctrl == null:
		return
	ctrl.offset_left = base.x + dx
	ctrl.offset_top = base.y + dy
	ctrl.offset_right = base.z + dx
	ctrl.offset_bottom = base.w + dy


static func apply_shifted_rect(ctrl: Control, anchor: Vector2, base_rect: Rect2, dx: float, dy: float) -> void:
	if ctrl == null:
		return
	ctrl.anchor_left = anchor.x
	ctrl.anchor_right = anchor.x
	ctrl.anchor_top = anchor.y
	ctrl.anchor_bottom = anchor.y
	ctrl.offset_left = base_rect.position.x + dx
	ctrl.offset_top = base_rect.position.y + dy
	ctrl.offset_right = base_rect.end.x + dx
	ctrl.offset_bottom = base_rect.end.y + dy


# 以中心为轴缩放时，每侧向外多扩出的像素半宽/半高
static func scale_extra_half_extent(size: Vector2, scale_factor: float) -> Vector2:
	var factor := maxf(0.0, (scale_factor - 1.0) * 0.5)
	return size * factor
