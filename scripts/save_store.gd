class_name SaveStore
extends RefCounted
# Atomic JSON persistence & fault-recovery helper for user:// saves.
# Pure static functions so both runtime Autoloads and headless --script tests
# can use it via preload("res://scripts/save_store.gd").
#
# Write protocol (write_json_atomic):
#   1. Serialize payload and validate round-trip JSON dictionary.
#   2. Write to <path>.tmp, flush, close, and re-read to verify integrity.
#   3. If existing <path> is valid, atomically snapshot it to <path>.bak
#      (never overwriting a good backup with a corrupt primary).
#   4. Rename <path>.tmp -> <path> (with remove-and-retry fallback for platforms
#      that refuse renaming over an existing file).
#
# Read recovery order (read_json_dict):
#   primary (<path>) -> backup (<path>.bak) -> complete temp (<path>.tmp) -> none.


static func tmp_path_for(path: String) -> String:
	return path + ".tmp"


static func bak_path_for(path: String) -> String:
	return path + ".bak"


static func is_number(v: Variant) -> bool:
	return v is int or v is float


static func ensure_parent_dir(path: String) -> void:
	var base_dir := path.get_base_dir()
	if base_dir == "" or base_dir == "user:" or base_dir == "user:/" or base_dir == "user://":
		return
	var abs_dir := ProjectSettings.globalize_path(base_dir) if base_dir.begins_with("user://") else base_dir
	DirAccess.make_dir_recursive_absolute(abs_dir)


static func parse_json_dict(raw: String) -> Dictionary:
	# Use JSON.new().parse() instead of JSON.parse_string() so corrupt/truncated
	# save samples never spam Parse Error lines into logs or CI output.
	if raw.strip_edges() == "":
		return {"ok": false, "data": {}}
	var parser := JSON.new()
	var err := parser.parse(raw)
	if err != OK or not (parser.data is Dictionary):
		return {"ok": false, "data": {}}
	return {"ok": true, "data": parser.data}


static func read_file_dict(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"ok": false, "data": {}, "text": ""}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {"ok": false, "data": {}, "text": ""}
	var text := f.get_as_text()
	f.close()
	var parsed := parse_json_dict(text)
	return {"ok": bool(parsed["ok"]), "data": parsed["data"], "text": text}


static func read_json_dict(path: String) -> Dictionary:
	var primary := read_file_dict(path)
	if bool(primary["ok"]):
		return {"ok": true, "data": primary["data"], "source": "primary", "recovered": false}

	var bak := read_file_dict(bak_path_for(path))
	if bool(bak["ok"]):
		return {"ok": true, "data": bak["data"], "source": "backup", "recovered": true}

	var tmp := read_file_dict(tmp_path_for(path))
	if bool(tmp["ok"]):
		return {"ok": true, "data": tmp["data"], "source": "tmp", "recovered": true}

	return {"ok": false, "data": {}, "source": "none", "recovered": false}


static func _rename_replace(src: String, dst: String) -> Error:
	var err := DirAccess.rename_absolute(src, dst)
	if err == OK:
		return OK
	if FileAccess.file_exists(dst):
		DirAccess.remove_absolute(dst)
		err = DirAccess.rename_absolute(src, dst)
	return err


static func _write_text_verified(tmp_path: String, text: String) -> bool:
	var f := FileAccess.open(tmp_path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(text)
	f.flush()
	f.close()
	var check := read_file_dict(tmp_path)
	return bool(check["ok"])


static func write_json_atomic(path: String, payload: Dictionary) -> bool:
	ensure_parent_dir(path)
	var text := JSON.stringify(payload)
	if not bool(parse_json_dict(text)["ok"]):
		return false

	var tmp_path := tmp_path_for(path)
	if not _write_text_verified(tmp_path, text):
		if FileAccess.file_exists(tmp_path):
			DirAccess.remove_absolute(tmp_path)
		return false

	# Snapshot existing valid primary to .bak atomically before replacing it.
	if FileAccess.file_exists(path):
		var prev := read_file_dict(path)
		if bool(prev["ok"]):
			var bak_path := bak_path_for(path)
			var bak_tmp := tmp_path_for(bak_path)
			if _write_text_verified(bak_tmp, String(prev["text"])):
				var bak_err := _rename_replace(bak_tmp, bak_path)
				if bak_err != OK and FileAccess.file_exists(bak_tmp):
					DirAccess.remove_absolute(bak_tmp)
			elif FileAccess.file_exists(bak_tmp):
				DirAccess.remove_absolute(bak_tmp)

	var err := _rename_replace(tmp_path, path)
	if err != OK:
		if FileAccess.file_exists(tmp_path):
			DirAccess.remove_absolute(tmp_path)
		return false
	return true


static func remove_save_files(path: String) -> void:
	for p in [path, tmp_path_for(path), bak_path_for(path), tmp_path_for(bak_path_for(path))]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
