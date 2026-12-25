class_name SaveStore
extends RefCounted
# Atomic JSON persistence & fault-recovery helper for user:// saves.
# Pure static functions so both runtime Autoloads and headless --script tests
# can use it via preload("res://scripts/save_store.gd").
#
# Write protocol (write_json_atomic):
#   1. Serialize payload and validate round-trip JSON dictionary.
#   2. Write to <path>.tmp, flush, close, and re-read to verify integrity.
#   3. If existing <path> is valid, atomically snapshot it to <path>.bak;
#      if backup write/rename fails, abort primary overwrite while preserving
#      both the existing <path> (old) and verified <path>.tmp (new).
#   4. Rename <path>.tmp -> <path> using rollback-safe parking (<path>.old)
#      so a failed rename never deletes the last valid save; preserve <path>.tmp
#      if primary replacement fails.
#
# Read recovery order (read_json_dict):
#   primary (<path>) -> backup (<path>.bak) -> complete temp (<path>.tmp) -> parked (<path>.old) -> none.

static var _test_write_hook: Callable = Callable()
static var _test_rename_hook: Callable = Callable()
static var _test_remove_hook: Callable = Callable()


static func reset_test_hooks() -> void:
	_test_write_hook = Callable()
	_test_rename_hook = Callable()
	_test_remove_hook = Callable()


static func tmp_path_for(path: String) -> String:
	return path + ".tmp"


static func bak_path_for(path: String) -> String:
	return path + ".bak"


static func old_path_for(path: String) -> String:
	return path + ".old"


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

	var old := read_file_dict(old_path_for(path))
	if bool(old["ok"]):
		return {"ok": true, "data": old["data"], "source": "old", "recovered": true}

	return {"ok": false, "data": {}, "source": "none", "recovered": false}


static func _op_rename(src: String, dst: String) -> Error:
	if _test_rename_hook.is_valid():
		return _test_rename_hook.call(src, dst) as Error
	return DirAccess.rename_absolute(src, dst)


static func _op_remove(path: String) -> Error:
	if _test_remove_hook.is_valid():
		return _test_remove_hook.call(path) as Error
	return DirAccess.remove_absolute(path)


static func _rename_replace(src: String, dst: String) -> Error:
	if not FileAccess.file_exists(src):
		return ERR_FILE_NOT_FOUND
	var err := _op_rename(src, dst)
	if err == OK:
		return OK
	if not FileAccess.file_exists(dst):
		return err

	# Park existing dst at <dst>.old instead of deleting it blindly; roll back if replacement fails.
	var old_path := old_path_for(dst)
	if FileAccess.file_exists(old_path):
		var rm_stale := _op_remove(old_path)
		if rm_stale != OK and FileAccess.file_exists(old_path):
			return err

	var park_err := _op_rename(dst, old_path)
	if park_err != OK:
		return err

	err = _op_rename(src, dst)
	if err == OK:
		if FileAccess.file_exists(old_path):
			_op_remove(old_path)
		return OK

	# Replacement failed: restore dst from parked old_path so the valid file is never lost.
	_op_rename(old_path, dst)
	return err


static func _write_text_verified(tmp_path: String, text: String) -> bool:
	if _test_write_hook.is_valid():
		var hook_ok: bool = bool(_test_write_hook.call(tmp_path, text))
		if not hook_ok:
			return false
	else:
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
			_op_remove(tmp_path)
		return false

	# Snapshot existing valid primary to .bak atomically before replacing it.
	# If backup creation or replacement fails, abort primary overwrite and preserve verified tmp_path.
	if FileAccess.file_exists(path):
		var prev := read_file_dict(path)
		if bool(prev["ok"]):
			var bak_path := bak_path_for(path)
			var bak_tmp := tmp_path_for(bak_path)
			if not _write_text_verified(bak_tmp, String(prev["text"])):
				if FileAccess.file_exists(bak_tmp):
					_op_remove(bak_tmp)
				return false
			var bak_err := _rename_replace(bak_tmp, bak_path)
			if bak_err != OK:
				if FileAccess.file_exists(bak_tmp) and not bool(read_file_dict(bak_tmp)["ok"]):
					_op_remove(bak_tmp)
				return false

	var err := _rename_replace(tmp_path, path)
	if err != OK:
		# Preserve verified tmp_path on failure so a valid new version remains recoverable.
		return false
	return true


static func remove_save_files(path: String) -> void:
	var bak_path := bak_path_for(path)
	for p in [path, tmp_path_for(path), old_path_for(path), bak_path, tmp_path_for(bak_path), old_path_for(bak_path)]:
		if FileAccess.file_exists(p):
			_op_remove(p)
