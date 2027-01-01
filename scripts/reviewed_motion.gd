class_name ReviewedMotion
extends RefCounted

# Full source frames. x/y = support reference, z = standing height in pixels.
const WALK := {
	"thunder_courier": [["walk", 576, 1917, 1766], ["walk_cross", 598, 1870, 1677], ["walk_opp", 578, 1847, 1597]],
	"thunder_crow": [["walk_mid2", 556, 1806, 1528], ["walk_cross", 567, 1925, 1789], ["walk_opp", 582, 1914, 1731]],
}

static func _frame(id: String, spec: Array) -> AtlasTexture:
	var path := "res://assets/motion30/%s_%s.webp" % [id, spec[0]]
	var tex := VisualAssets.texture(path)
	if tex == null or tex.get_size() != Vector2(1152, 2048):
		return null
	var at := AtlasTexture.new()
	at.atlas = tex
	at.region = Rect2(Vector2.ZERO, tex.get_size())
	at.set_meta("contact", Vector3(spec[1], spec[2], spec[3]))
	return at

static func install(id: String, original: SpriteFrames) -> SpriteFrames:
	if not WALK.has(id) or not original.has_animation("walk"):
		return original
	var copy := original.duplicate(false) as SpriteFrames
	copy.clear("walk")
	for spec in WALK[id]:
		var at := _frame(id, spec)
		if at == null:
			return original
		copy.add_frame("walk", at)
	copy.set_animation_speed("walk", 6.0)
	if id == "thunder_crow" and copy.has_animation("kick") and copy.get_frame_count("kick") == 3:
		# Knee lift -> contact -> guarded recovery. Never mix the legacy grey
		# fighter into a kick; retain the original timing and hit index.
		var lift := _frame(id, ["kick_mid", 508, 1935, 1742])
		var hit := _frame(id, ["kick_mid2_v2", 449, 1769, 1550])
		var guard := _frame(id, ["idle_breath2", 578, 1985, 1879])
		if lift != null and hit != null and guard != null:
			copy.set_frame("kick", 0, lift)
			copy.set_frame("kick", 1, hit)
			copy.set_frame("kick", 2, guard)
	return copy
