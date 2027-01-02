class_name AchievementToast
extends CanvasLayer
## 成就解锁 Toast（展示层）：原 achievements.gd._show_toast 的 UI 构建抽出。
## 外观/位置/时长/文案与抽取前原样：layer 100、380×56 深色底+金边、
## 0.4s 滑入、停留 2.1s、0.4s 滑出后自毁。状态与解锁判定仍归 achievements。

var toast_name: String = ""


func _ready() -> void:
	layer = 100
	var bg := ColorRect.new()
	bg.color = Color(0.1, 0.1, 0.12, 0.95)
	bg.size = Vector2(380, 56)
	bg.position = Vector2(450, -80)
	add_child(bg)
	var border := ColorRect.new()
	border.color = Color(1, 0.85, 0.2, 1)
	border.size = Vector2(380, 3)
	border.position = Vector2(0, 0)
	bg.add_child(border)
	var label := Label.new()
	label.text = "🏆 成就解锁：" + toast_name
	label.add_theme_font_size_override("font_size", 20)
	label.add_theme_color_override("font_color", Color(1, 0.85, 0.2))
	label.position = Vector2(14, 14)
	label.size = Vector2(352, 30)
	bg.add_child(label)
	var tw := create_tween()
	tw.tween_property(bg, "position:y", 24.0, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(2.1)
	tw.tween_property(bg, "position:y", -80.0, 0.4).set_trans(Tween.TRANS_LINEAR)
	tw.chain().tween_callback(func() -> void:
		if is_instance_valid(self):
			queue_free())
