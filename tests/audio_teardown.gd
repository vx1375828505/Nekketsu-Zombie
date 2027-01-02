extends RefCounted

# Test processes can advance fixed ticks faster than the audio mixing thread.
# Stop every voice, then let the mixer release its references before quitting.
static func drain(tree: SceneTree) -> void:
	var audio := tree.root.get_node_or_null("Sound") as SoundKit
	if audio == null:
		return
	audio.release_audio()
	audio.queue_free()
	var deadline := Time.get_ticks_msec() + 450
	while Time.get_ticks_msec() < deadline:
		OS.delay_msec(12)
		await tree.process_frame
