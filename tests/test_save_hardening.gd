extends SceneTree
# Isolated save compatibility, alias migration, atomic write & fault-recovery tests (#689).
# Can run standalone:
#   godot --headless --path . --script res://tests/test_save_hardening.gd
# Or invoked from tests/smoke.gd via:
#   load("res://tests/test_save_hardening.gd").run_suite(self)
#
# Strictly operates inside user://_save_hardening_tmp_<ticks>/ and snapshots/restores
# any pre-existing real user://*.json save files without modifying or clearing them.

const SaveStore := preload("res://scripts/save_store.gd")
const REAL_FILES := [
	"user://profile.json",
	"user://specials.json",
	"user://achievements.json",
]


func _init() -> void:
	print("== 存档加固专项测试 ==")
	process_frame.connect(_run_standalone, CONNECT_ONE_SHOT)


func _run_standalone() -> void:
	run_suite(self)
	print("== 存档加固测试全部通过 ==")
	await preload("res://tests/audio_teardown.gd").drain(self)
	quit(0)


static func _snapshot_real_files() -> Dictionary:
	var snap: Dictionary = {}
	for path in REAL_FILES:
		if FileAccess.file_exists(path):
			var f := FileAccess.open(path, FileAccess.READ)
			snap[path] = {"exists": true, "bytes": f.get_buffer(f.get_length()) if f else PackedByteArray()}
			if f:
				f.close()
		else:
			snap[path] = {"exists": false, "bytes": PackedByteArray()}
	return snap


static func _assert_real_files_unchanged(snap: Dictionary) -> void:
	for path in REAL_FILES:
		var prev: Dictionary = snap[path]
		var now_exists := FileAccess.file_exists(path)
		assert(now_exists == bool(prev["exists"]), "real save existence unchanged: %s" % path)
		if now_exists:
			var f := FileAccess.open(path, FileAccess.READ)
			var now_bytes := f.get_buffer(f.get_length()) if f else PackedByteArray()
			if f:
				f.close()
			assert(now_bytes == prev["bytes"], "real save bytes untouched: %s" % path)


static func _write_raw(path: String, text: String) -> void:
	SaveStore.ensure_parent_dir(path)
	var f := FileAccess.open(path, FileAccess.WRITE)
	assert(f != null, "write raw temp fixture: %s" % path)
	f.store_string(text)
	f.flush()
	f.close()


static func _read_raw(path: String) -> String:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return ""
	var text := f.get_as_text()
	f.close()
	return text


static func _cleanup_dir(dir_path: String) -> void:
	var abs_dir := ProjectSettings.globalize_path(dir_path)
	var da := DirAccess.open(abs_dir)
	if da == null:
		return
	da.list_dir_begin()
	var fn := da.get_next()
	while fn != "":
		if fn != "." and fn != "..":
			DirAccess.remove_absolute(abs_dir.path_join(fn))
		fn = da.get_next()
	da.list_dir_end()
	DirAccess.remove_absolute(abs_dir)


static func run_suite(tree: SceneTree) -> void:
	var real_snap := _snapshot_real_files()
	var prev_gp_path := GameProfile.get_save_path()
	var prev_gp_data: Dictionary = GameProfile._data.duplicate(true)
	var prev_gp_loaded: bool = GameProfile._loaded

	var tmp_dir := "user://_save_hardening_tmp_%d" % Time.get_ticks_usec()
	SaveStore.ensure_parent_dir(tmp_dir + "/placeholder.json")
	var profile_p := tmp_dir + "/profile.json"
	var specials_p := tmp_dir + "/specials.json"
	var ach_p := tmp_dir + "/achievements.json"

	var econ = load("res://scripts/economy.gd").new()
	econ.specials_save_path = specials_p
	var ach = load("res://scripts/achievements.gd").new()
	ach.save_path = ach_p
	tree.root.add_child(econ)
	tree.root.add_child(ach)

	_test_t1_roster_and_alias_migration(profile_p)
	_test_t2_economy_invariants_and_specials(profile_p, econ)
	_test_t3_profile_schema_sanitization(profile_p)
	_test_t4_achievements_migration_and_sanitization(ach_p, ach)
	_test_t5_specials_corrupt_and_legacy_formats(specials_p, econ)
	_test_t6_atomic_write_and_fault_recovery(profile_p, specials_p, ach_p, econ, ach)
	_test_t7_injectable_fault_regression(profile_p)
	SaveStore.reset_test_hooks()

	econ.queue_free()
	ach.queue_free()
	_cleanup_dir(tmp_dir)
	assert(not DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(tmp_dir)), "temp dir cleaned up")

	GameProfile._save_path = prev_gp_path
	GameProfile._data = prev_gp_data
	GameProfile._loaded = prev_gp_loaded

	_assert_real_files_unchanged(real_snap)
	print("save hardening ok")


static func _test_t1_roster_and_alias_migration(profile_p: String) -> void:
	GameProfile.set_save_path_for_test(profile_p)
	GameProfile.reset_all()
	var all_ids := [
		"pompadour", "fighter", "sprinter", "tank", "bosozoku", "kid",
		"thunder_courier", "thunder_fist", "thunder_dash", "thunder_guard", "thunder_crow",
	]
	for i in all_ids.size():
		GameProfile.add_xp(all_ids[i], 100 + i * 50)
	GameProfile.load_save()
	for i in all_ids.size():
		assert(GameProfile.get_xp(all_ids[i]) == 100 + i * 50, "xp kept for %s" % all_ids[i])

	# Alias merge (kunio / orig_pompadour -> pompadour, keep max XP)
	var alias_payload := {
		"char_xp": {
			"pompadour": 200,
			"kunio": 650,
			"orig_pompadour": 400,
			"riki": 300,
			"orig_fighter": 520,
			"sugata": "bad",
			"gouda": -90,
			"onizuka": 777,
			"kid": 333,
		}
	}
	_write_raw(profile_p, JSON.stringify(alias_payload))
	GameProfile.load_save()
	assert(GameProfile.get_xp("pompadour") == 650, "alias max xp for pompadour")
	assert(GameProfile.get_xp("fighter") == 520, "alias max xp for fighter")
	assert(GameProfile.get_xp("sprinter") == 0, "invalid string xp ignored")
	assert(GameProfile.get_xp("tank") == 0, "negative xp clamped to 0")
	assert(GameProfile.get_xp("bosozoku") == 777, "onizuka alias maps to bosozoku")
	assert(GameProfile.get_xp("kid") == 333, "kid xp preserved")
	assert(GameProfile.get_xp("orig_pompadour") == 650, "canonical lookup works for orig_*")


static func _test_t2_economy_invariants_and_specials(profile_p: String, econ: Node) -> void:
	# Verify core economy prices/costs were NOT changed.
	assert(GameProfile.UPGRADE_COST == [400, 900, 1800], "UPGRADE_COST unchanged")
	assert(int(GameProfile.RANK_COINS["S"]) == 300 and int(GameProfile.RANK_COINS["D"]) == 40, "RANK_COINS unchanged")
	assert(int(GameProfile.RANK_XP["S"]) == 120 and int(GameProfile.RANK_XP["D"]) == 35, "RANK_XP unchanged")
	assert(int(econ.SHOP_ITEMS["book_mach_kick"]["price"]) == 3000, "book_mach_kick price unchanged")
	assert(int(econ.SHOP_ITEMS["book_human_torpedo"]["price"]) == 8000, "book_human_torpedo price unchanged")
	assert(int(econ.SHOP_ITEMS["book_fake_beam"]["price"]) == 2500, "book_fake_beam price unchanged")

	GameProfile.set_save_path_for_test(profile_p)
	GameProfile.reset_all()
	assert(GameProfile.upgrade_weapon("pistol"), "upgrade pistol lv1")
	assert(GameProfile.upgrade_weapon("pistol"), "upgrade pistol lv2")
	GameProfile.load_save()
	assert(GameProfile.weapon_level("pistol") == 2, "weapon upgrade persisted")

	econ.coins = 0
	econ.add_coins(500)
	assert(econ.coins == 500, "coins add ok")
	assert(econ.spend_coins(200) and econ.coins == 300, "coins spend ok")
	assert(not econ.spend_coins(999) and econ.coins == 300, "coins reject overspend")

	for sp in ["mach_kick", "mach_punch", "tornado_kick", "earthquake", "human_torpedo", "fake_beam"]:
		econ.unlock_special(sp)
	econ._load_specials()
	for sp in ["mach_kick", "mach_punch", "tornado_kick", "earthquake", "human_torpedo", "fake_beam"]:
		assert(econ.is_special_learned(sp), "special persisted: %s" % sp)


static func _test_t3_profile_schema_sanitization(profile_p: String) -> void:
	GameProfile.set_save_path_for_test(profile_p)
	var bad_payload := {
		"version": 99,
		"difficulty": "impossible_mode",
		"char_xp": [],
		"weapon_lv": {"pistol": 99, "shotgun": -5, "laser": "abc"},
		"best_wave": -10,
		"ng_plus": "invalid",
		"tutorial_done": "yes",
		"challenges": null,
		"pack_clears": "bad",
		"codex": {"zombies": "oops", "mutants": {"bomber": 4, "spitter": -2, "leaper": "x"}},
		"stats": "not_a_dict",
		"level_rank": {"1": "S", "2": "Z", "3": 123},
		"settings": null,
	}
	_write_raw(profile_p, JSON.stringify(bad_payload))
	GameProfile.load_save()
	assert(GameProfile.difficulty() == "normal", "bad difficulty falls back to normal")
	assert(GameProfile.data()["char_xp"] is Dictionary, "char_xp stays Dictionary when corrupt")
	assert(GameProfile.data()["stats"] is Dictionary, "stats stays Dictionary when corrupt")
	assert(GameProfile.data()["settings"] is Dictionary, "settings stays Dictionary when null")
	assert(GameProfile.data()["challenges"] is Dictionary, "challenges stays Dictionary when null")
	assert(GameProfile.data()["pack_clears"] is Dictionary, "pack_clears stays Dictionary when corrupt")
	assert(GameProfile.weapon_level("pistol") == GameProfile.MAX_WEAPON_LEVEL, "weapon_lv clamped max")
	assert(GameProfile.weapon_level("shotgun") == 0, "weapon_lv clamped min")
	assert(GameProfile.weapon_level("laser") == 0, "weapon_lv string ignored")
	assert(GameProfile.best_wave() == 0, "negative best_wave clamped")
	assert(GameProfile.ng_plus() == 0, "invalid ng_plus defaulted")
	assert(GameProfile.tutorial_done() == false, "non-bool tutorial_done defaulted")
	assert(GameProfile.codex_count("mutants", "bomber") == 4, "valid codex entry kept")
	assert(GameProfile.codex_count("mutants", "spitter") == 0, "negative codex entry clamped")
	assert(GameProfile.codex_has("zombies", "walker") == false, "corrupt codex category healed")
	assert(GameProfile.best_rank(1) == "S", "valid rank kept")
	assert(GameProfile.best_rank(2) == "" and GameProfile.best_rank(3) == "", "invalid ranks dropped")
	assert(bool(GameProfile.setting("hd2d_lighting", false)) == true, "default settings preserved")

	# Clamped settings ranges & invalid quality enum
	_write_raw(profile_p, JSON.stringify({
		"settings": {
			"music": 9.0, "sfx": -2.0, "btn_scale": 10.0, "btn_opacity": 0.01,
			"fps_limit": 999, "quality": "ultra_4k", "show_fps": "true",
		}
	}))
	GameProfile.load_save()
	assert(is_equal_approx(float(GameProfile.setting("music", 0.0)), 1.0), "music clamped 1.0")
	assert(is_equal_approx(float(GameProfile.setting("sfx", 1.0)), 0.0), "sfx clamped 0.0")
	assert(is_equal_approx(float(GameProfile.setting("btn_scale", 1.0)), 2.0), "btn_scale clamped 2.0")
	assert(is_equal_approx(float(GameProfile.setting("btn_opacity", 1.0)), 0.35), "btn_opacity clamped 0.35")
	assert(int(GameProfile.setting("fps_limit", 60)) == 120, "fps_limit clamped 120")
	assert(String(GameProfile.setting("quality", "")) == "high", "invalid quality falls back high")
	assert(bool(GameProfile.setting("show_fps", true)) == false, "non-bool show_fps defaulted")


static func _test_t4_achievements_migration_and_sanitization(ach_p: String, ach: Node) -> void:
	SaveStore.remove_save_files(ach_p)
	# Legacy v1 without version + mixed bad values
	_write_raw(ach_p, JSON.stringify({
		"unlocked": {"first_kill": true, "bad_false": false, "bad_str": "yes"},
		"stats": {"kills_total": 42, "current_wave": -3, "weapons_used": ["pistol", 123, "pistol", "shotgun"], "vehicle_drive_time": "nope"},
	}))
	ach.load_save()
	assert(ach.is_unlocked("first_kill"), "ach v1 valid unlocked preserved")
	assert(not ach.is_unlocked("bad_false") and not ach.is_unlocked("bad_str"), "ach invalid unlocked dropped")
	assert(int(ach.stats["kills_total"]) == 42, "ach kills_total kept")
	assert(int(ach.stats["current_wave"]) == 0, "ach negative wave clamped")
	assert(ach.stats["weapons_used"] == ["pistol", "shotgun"], "ach weapons_used sanitized and deduped")
	assert(is_equal_approx(float(ach.stats["vehicle_drive_time"]), 0.0), "ach bad float defaulted")
	var migrated: Dictionary = SaveStore.read_file_dict(ach_p)["data"]
	assert(int(migrated.get("version", 0)) == ach.SAVE_VERSION, "ach migrated to v2")

	# Future version v99 + corrupt container types
	_write_raw(ach_p, JSON.stringify({"version": 99, "unlocked": [], "stats": "bad"}))
	ach.load_save()
	assert(ach.unlocked is Dictionary and ach.unlocked.is_empty(), "ach corrupt unlocked healed")
	assert(ach.stats is Dictionary and int(ach.stats["kills_total"]) == 0, "ach corrupt stats healed")


static func _test_t5_specials_corrupt_and_legacy_formats(specials_p: String, econ: Node) -> void:
	SaveStore.remove_save_files(specials_p)
	# Legacy array format migrates cleanly to versioned dictionary
	_write_raw(specials_p, JSON.stringify({"unlocked": ["mach_kick", 123, "fake_beam"]}))
	econ._load_specials()
	assert(econ.is_special_learned("mach_kick") and econ.is_special_learned("fake_beam"), "specials array migrated")
	var healed: Dictionary = SaveStore.read_file_dict(specials_p)["data"]
	assert(int(healed.get("version", 0)) == 1 and healed["unlocked"] is Dictionary, "specials rewritten as v1 dict")

	# Explicit false ignored, corrupt unlocked=null/123 safe, future version tolerated
	_write_raw(specials_p, JSON.stringify({"version": 99, "unlocked": {"mach_punch": true, "earthquake": false}}))
	econ._load_specials()
	assert(econ.is_special_learned("mach_punch") and not econ.is_special_learned("earthquake"), "specials bool respected")

	for bad in [JSON.stringify({"unlocked": null}), JSON.stringify({"unlocked": 123})]:
		_write_raw(specials_p, bad)
		econ._load_specials()
		assert(econ.unlocked_specials.is_empty(), "corrupt specials yields empty safely")


static func _test_t6_atomic_write_and_fault_recovery(
	profile_p: String,
	specials_p: String,
	ach_p: String,
	econ: Node,
	ach: Node
) -> void:
	# 1) Profile: two saves create valid primary + .bak, zero leftover .tmp
	SaveStore.remove_save_files(profile_p)
	GameProfile.set_save_path_for_test(profile_p)
	GameProfile.reset_all()
	GameProfile.add_xp("pompadour", 200)
	GameProfile.add_xp("pompadour", 300)
	assert(FileAccess.file_exists(profile_p), "profile primary exists")
	assert(FileAccess.file_exists(SaveStore.bak_path_for(profile_p)), "profile .bak exists")
	assert(not FileAccess.file_exists(SaveStore.tmp_path_for(profile_p)), "no leftover profile .tmp")

	# Truncated .tmp alongside intact primary must NOT harm primary
	_write_raw(SaveStore.tmp_path_for(profile_p), "{\"char_xp\":{\"pomp")
	GameProfile.load_save()
	assert(GameProfile.get_xp("pompadour") == 500, "primary wins over truncated .tmp")

	# Corrupt primary (truncated / 0-byte / non-dict JSON) recovers from .bak (200 XP)
	for bad_raw in ["{\"broken", "", "[1,2,3]"]:
		SaveStore.remove_save_files(profile_p)
		GameProfile.reset_all()
		GameProfile.add_xp("pompadour", 200)
		GameProfile.add_xp("pompadour", 300)
		_write_raw(profile_p, bad_raw)
		GameProfile.load_save()
		assert(GameProfile.get_xp("pompadour") == 200, "profile recovered from .bak on bad primary: %s" % bad_raw)
		assert(bool(SaveStore.read_file_dict(profile_p)["ok"]), "recovered primary atomically repaired")

	# Missing primary + .bak, intact valid .tmp recovers from .tmp
	SaveStore.remove_save_files(profile_p)
	_write_raw(SaveStore.tmp_path_for(profile_p), JSON.stringify({"version": 1, "char_xp": {"tank": 999}}))
	GameProfile.load_save()
	assert(GameProfile.get_xp("tank") == 999, "profile recovered from complete .tmp")
	assert(FileAccess.file_exists(profile_p), "recovered .tmp promoted to primary")

	# Triple corruption falls back cleanly to defaults
	_write_raw(profile_p, "{corrupt")
	_write_raw(SaveStore.bak_path_for(profile_p), "{corrupt")
	_write_raw(SaveStore.tmp_path_for(profile_p), "")
	GameProfile.load_save()
	assert(GameProfile.get_xp("pompadour") == 0 and GameProfile.difficulty() == "normal", "triple corrupt falls back cleanly")

	# 2) Specials backup recovery
	SaveStore.remove_save_files(specials_p)
	econ.unlocked_specials.clear()
	econ.unlock_special("mach_kick")
	econ.unlock_special("fake_beam")
	_write_raw(specials_p, "{truncated")
	econ._load_specials()
	assert(econ.is_special_learned("mach_kick"), "specials recovered from .bak")
	assert(bool(SaveStore.read_file_dict(specials_p)["ok"]), "specials primary repaired")

	# 3) Achievements backup recovery
	SaveStore.remove_save_files(ach_p)
	ach.unlocked.clear()
	ach.stats = {"kills_total": 10}
	ach.save_save()
	ach.stats = {"kills_total": 55}
	ach.save_save()
	_write_raw(ach_p, "{truncated")
	ach.load_save()
	assert(int(ach.stats["kills_total"]) == 10, "achievements recovered from .bak")
	assert(bool(SaveStore.read_file_dict(ach_p)["ok"]), "achievements primary repaired")


static func _test_t7_injectable_fault_regression(profile_p: String) -> void:
	var bak_p := SaveStore.bak_path_for(profile_p)
	var tmp_p := SaveStore.tmp_path_for(profile_p)
	var bak_tmp_p := SaveStore.tmp_path_for(bak_p)

	# 1) Backup write failure must abort primary overwrite, keep valid primary, and preserve verified .tmp
	SaveStore.reset_test_hooks()
	SaveStore.remove_save_files(profile_p)
	assert(SaveStore.write_json_atomic(profile_p, {"version": 1, "char_xp": {"pompadour": 100}}), "seed primary v1")
	SaveStore._test_write_hook = func(target: String, text: String) -> bool:
		if target == bak_tmp_p:
			return false
		var f := FileAccess.open(target, FileAccess.WRITE)
		if f == null:
			return false
		f.store_string(text)
		f.flush()
		f.close()
		return true
	var ok_bak_write := SaveStore.write_json_atomic(profile_p, {"version": 1, "char_xp": {"pompadour": 250}})
	SaveStore.reset_test_hooks()
	assert(not ok_bak_write, "backup write failure aborts write_json_atomic")
	assert(int(SaveStore.read_file_dict(profile_p)["data"]["char_xp"]["pompadour"]) == 100, "primary kept intact on backup write fail")
	assert(int(SaveStore.read_file_dict(tmp_p)["data"]["char_xp"]["pompadour"]) == 250, "verified .tmp preserved on backup write fail")

	# 2) Backup rename failure must NOT delete existing .bak and must abort primary overwrite
	SaveStore.remove_save_files(profile_p)
	assert(SaveStore.write_json_atomic(profile_p, {"version": 1, "char_xp": {"pompadour": 100}}), "seed primary 100")
	assert(SaveStore.write_json_atomic(profile_p, {"version": 1, "char_xp": {"pompadour": 200}}), "seed primary 200 + bak 100")
	SaveStore._test_rename_hook = func(src: String, dst: String) -> Error:
		if dst == bak_p or src == bak_p:
			return ERR_FILE_NO_PERMISSION
		return DirAccess.rename_absolute(src, dst)
	var ok_bak_ren := SaveStore.write_json_atomic(profile_p, {"version": 1, "char_xp": {"pompadour": 300}})
	SaveStore.reset_test_hooks()
	assert(not ok_bak_ren, "backup rename failure aborts write_json_atomic")
	assert(int(SaveStore.read_file_dict(profile_p)["data"]["char_xp"]["pompadour"]) == 200, "primary not overwritten when backup rename fails")
	assert(int(SaveStore.read_file_dict(bak_p)["data"]["char_xp"]["pompadour"]) == 100, "existing .bak NOT deleted when backup rename fails")
	assert(int(SaveStore.read_file_dict(tmp_p)["data"]["char_xp"]["pompadour"]) == 300, "verified .tmp preserved when backup rename fails")

	# 3) Primary rename failure after parking primary -> .old must roll back primary and keep .bak + .tmp
	SaveStore.remove_save_files(profile_p)
	assert(SaveStore.write_json_atomic(profile_p, {"version": 1, "char_xp": {"fighter": 111}}), "seed fighter 111")
	assert(SaveStore.write_json_atomic(profile_p, {"version": 1, "char_xp": {"fighter": 222}}), "seed fighter 222 + bak 111")
	SaveStore._test_rename_hook = func(src: String, dst: String) -> Error:
		# Simulate platform refusing rename over existing, parking succeeds, then final tmp->primary fails.
		if src == tmp_p and dst == profile_p:
			return ERR_FILE_NO_PERMISSION
		return DirAccess.rename_absolute(src, dst)
	var ok_pri_ren := SaveStore.write_json_atomic(profile_p, {"version": 1, "char_xp": {"fighter": 333}})
	SaveStore.reset_test_hooks()
	assert(not ok_pri_ren, "primary rename failure returns false")
	assert(int(SaveStore.read_file_dict(profile_p)["data"]["char_xp"]["fighter"]) == 222, "rollback restored primary after rename failure")
	assert(int(SaveStore.read_file_dict(bak_p)["data"]["char_xp"]["fighter"]) == 222, ".bak remains valid (222) after primary rename failure")
	assert(int(SaveStore.read_file_dict(tmp_p)["data"]["char_xp"]["fighter"]) == 333, "verified .tmp preserved after primary rename failure")

	# 4) Even if both tmp->primary rename AND old->primary rollback fail, read_json_dict still recovers a verified version
	SaveStore.remove_save_files(profile_p)
	assert(SaveStore.write_json_atomic(profile_p, {"version": 1, "char_xp": {"sprinter": 400}}), "seed sprinter 400")
	SaveStore._test_rename_hook = func(src: String, dst: String) -> Error:
		if dst == profile_p:
			return ERR_FILE_NO_PERMISSION
		return DirAccess.rename_absolute(src, dst)
	var ok_both_fail := SaveStore.write_json_atomic(profile_p, {"version": 1, "char_xp": {"sprinter": 500}})
	SaveStore.reset_test_hooks()
	assert(not ok_both_fail, "both rename+rollback fail returns false")
	var rec := SaveStore.read_json_dict(profile_p)
	assert(bool(rec["ok"]), "at least one verified old/new version remains recoverable")
	var xp_rec := int(rec["data"]["char_xp"]["sprinter"])
	assert(xp_rec == 400 or xp_rec == 500, "recovered version is valid old(400) or new(500)")

	# 5) Remove failure on .old cleanup after successful primary replace must still succeed cleanly
	SaveStore.remove_save_files(profile_p)
	assert(SaveStore.write_json_atomic(profile_p, {"version": 1, "char_xp": {"tank": 600}}), "seed tank 600")
	var first_pri_attempt := [true]
	SaveStore._test_rename_hook = func(src: String, dst: String) -> Error:
		if src == tmp_p and dst == profile_p and first_pri_attempt[0]:
			first_pri_attempt[0] = false
			return ERR_ALREADY_EXISTS
		return DirAccess.rename_absolute(src, dst)
	SaveStore._test_remove_hook = func(_p: String) -> Error:
		return ERR_FILE_NO_PERMISSION
	var ok_rm_fail := SaveStore.write_json_atomic(profile_p, {"version": 1, "char_xp": {"tank": 700}})
	SaveStore.reset_test_hooks()
	assert(ok_rm_fail, "remove failure on .old cleanup does not break atomic write")
	assert(int(SaveStore.read_file_dict(profile_p)["data"]["char_xp"]["tank"]) == 700, "primary updated to 700")
	assert(int(SaveStore.read_file_dict(bak_p)["data"]["char_xp"]["tank"]) == 600, "backup holds 600")

