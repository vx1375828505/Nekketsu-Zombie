class_name CombatReaction
extends RefCounted

# Muse batch23 impact -> batch17 recovery. Align shoe contact on the same
# baseline; the courier's first pose is airborne. Keep shared SpriteFrames intact.
const POSES := {
	"thunder_courier": [Vector2(585, 1852), Vector2(585, 1907)],
	"thunder_fist": [Vector2(540, 1928), Vector2(585, 1847)],
}
const HEIGHT := 1700.0
const CELL := Vector2(1536, 2240)
const FEET := Vector2(768, 1984)

static func install(id: String, original: SpriteFrames, duration: float) -> SpriteFrames:
	if not POSES.has(id) or not original.has_animation("hurt"):
		return original
	var frames := original.duplicate(false) as SpriteFrames
	frames.clear("hurt")
	frames.set_animation_loop("hurt", false)
	frames.set_animation_speed("hurt", 2.0 / duration)
	for i in 2:
		var path := "res://assets/reactions/%s_hurt_%s.webp" % [id, ["comic", "mid2"][i]]
		if not ResourceLoader.exists(path):
			return original
		var tex := load(path) as Texture2D
		if tex == null or tex.get_size() != Vector2(1152, 2048):
			return original
		var frame := AtlasTexture.new()
		frame.atlas = tex
		var anchor: Vector2 = POSES[id][i]
		frame.region = Rect2(Vector2.ZERO, tex.get_size())
		frame.margin = Rect2(FEET - anchor, CELL - tex.get_size())
		frames.add_frame("hurt", frame)
	return frames
