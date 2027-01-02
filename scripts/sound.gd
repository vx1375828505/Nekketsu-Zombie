class_name SoundKit
extends Node
# V4.2 声音系统（Autoload 名 Sound）：
# - 7 首玩家自选 44.1kHz 高音质立体声 BGM 自动循环歌单（列表循环 / 随机循环 / 单曲循环 + 随时切歌）
# - 独立背景音乐 / 音效 / 环境声开关与音量调节
# - 兼容旧版 SoundKit.play() / SoundKit.music() / SoundKit.ambient() / SoundKit.vibrate()

const SFX_DIR := "res://assets/audio/sfx/"
const BGM_DIR := "res://assets/audio/bgm/"
const AMB_DIR := "res://assets/audio/amb/"
const VOICES := 14
const MIN_GAP := {"hit_flesh": 45, "machine_gun": 40, "flamer": 120, "chainsaw": 150, "coin": 60, "zombie_groan": 700, "zombie_die": 80, "punch": 40, "ui_move": 30, "crit_hit": 45, "slash_light": 40, "awakening_slash": 55, "shockwave": 80}

const PLAYLIST_TRACKS := [
	{"id": "bgm_01", "title": "01 · 极寒电音 (Can't Go Cold)", "duration": "2:15"},
	{"id": "bgm_02", "title": "02 · 街头律动 (Check It Out)", "duration": "0:30"},
	{"id": "bgm_03", "title": "03 · 霓虹狂飙 (Club Remix)", "duration": "1:10"},
	{"id": "bgm_04", "title": "04 · 热血暴走 (Heavy Drop)", "duration": "1:07"},
	{"id": "bgm_05", "title": "05 · 烈焰油门 (Gasolina EDM)", "duration": "1:00"},
	{"id": "bgm_06", "title": "06 · 夜城疾驰 (Melodic House)", "duration": "1:00"},
	{"id": "bgm_07", "title": "07 · 终极狂欢 (Bounce Anthem)", "duration": "2:00"},
]

const LOOP_MODES := ["list", "shuffle", "single"]
const LOOP_MODE_LABELS := {
	"list": "列表循环",
	"shuffle": "随机循环",
	"single": "单曲循环",
}

# Audio throttling uses wall time. Never let skipped sounds change combat RNG.
var _audio_rng := RandomNumberGenerator.new()
var _voices: Array = []
var _next := 0
var _cache: Dictionary = {}
var _last: Dictionary = {}
var _music: AudioStreamPlayer
var _music_name := ""
var _amb: AudioStreamPlayer
var _amb_name := ""
var music_volume := 0.75
var music_enabled := true
var sfx_volume := 1.0
var sfx_enabled := true
var ambient_volume := 0.6
var ambient_enabled := true
var _playlist_idx := 0
var _loop_mode := "list"
var _using_playlist := false


func release_audio() -> void:
	_using_playlist = false
	for voice in get_children():
		if voice is AudioStreamPlayer:
			voice.stop()
			voice.stream = null
	_cache.clear()
	_last.clear()

func _exit_tree() -> void:
	release_audio()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_voices.append(p)
	_music = AudioStreamPlayer.new()
	_music.finished.connect(_on_music_finished)
	add_child(_music)
	_amb = AudioStreamPlayer.new()
	add_child(_amb)
	_playlist_idx = clampi(int(ProfilePort.setting("bgm_track", 0)), 0, PLAYLIST_TRACKS.size() - 1)
	_loop_mode = String(ProfilePort.setting("bgm_loop_mode", "list"))
	if not LOOP_MODES.has(_loop_mode):
		_loop_mode = "list"
	apply_settings()
	call_deferred("_connect_combat_bus")


func _connect_combat_bus() -> void:
	var bus := PresentationPort.bus(self)
	if bus == null:
		return
	if bus.has_signal("weapon_switched") and not bus.weapon_switched.is_connected(_on_bus_weapon_switched):
		bus.weapon_switched.connect(_on_bus_weapon_switched)
	if bus.has_signal("counter") and not bus.counter.is_connected(_on_bus_counter):
		bus.counter.connect(_on_bus_counter)
	if bus.has_signal("boss_charge") and not bus.boss_charge.is_connected(_on_bus_boss_charge):
		bus.boss_charge.connect(_on_bus_boss_charge)


func _on_bus_weapon_switched(weapon_id: String) -> void:
	play("ui_move" if weapon_id == "fist" else "reload", -4.0, 0.08)


func _on_bus_counter(_pos: Vector2, _attacker: Node, _target: Node) -> void:
	play("crit_hit", -2.0, 0.05)


func _on_bus_boss_charge(_pos: Vector2, _style: String) -> void:
	play("shockwave", -5.0, 0.1)


func _has_playlist_assets() -> bool:
	return ResourceLoader.exists(BGM_DIR + String(PLAYLIST_TRACKS[0]["id"]) + ".ogg")


func apply_settings() -> void:
	music_volume = float(ProfilePort.setting("music", 0.75))
	music_enabled = bool(ProfilePort.setting("music_enabled", true))
	sfx_volume = float(ProfilePort.setting("sfx", 1.0))
	sfx_enabled = bool(ProfilePort.setting("sfx_enabled", true))
	ambient_volume = float(ProfilePort.setting("ambient", 0.6))
	ambient_enabled = bool(ProfilePort.setting("ambient_enabled", true))
	_loop_mode = String(ProfilePort.setting("bgm_loop_mode", "list"))
	if not LOOP_MODES.has(_loop_mode):
		_loop_mode = "list"
	if _music:
		var m_eff := music_volume if music_enabled else 0.0
		_music.volume_db = _lin_db(m_eff * 0.85)
		if _music.stream is AudioStreamOggVorbis and _using_playlist:
			(_music.stream as AudioStreamOggVorbis).loop = (_loop_mode == "single")
	if _amb:
		var a_eff := (ambient_volume * sfx_volume) if (ambient_enabled and sfx_enabled) else 0.0
		_amb.volume_db = _lin_db(a_eff * 0.5)


static func _lin_db(v: float) -> float:
	return linear_to_db(maxf(v, 0.0001))


static func _inst() -> SoundKit:
	var ml := Engine.get_main_loop() as SceneTree
	if ml == null or ml.root == null:
		return null
	return ml.root.get_node_or_null("Sound") as SoundKit


func _load(path: String, loop: bool) -> AudioStream:
	if _cache.has(path):
		var cached: AudioStream = _cache[path]
		if cached is AudioStreamOggVorbis:
			(cached as AudioStreamOggVorbis).loop = loop
		return cached
	var s: AudioStream = null
	if ResourceLoader.exists(path):
		s = load(path)
		if s is AudioStreamOggVorbis:
			(s as AudioStreamOggVorbis).loop = loop
	_cache[path] = s
	return s


static func play(name: String, vol_db: float = 0.0, pitch_var: float = 0.07) -> void:
	var me := _inst()
	if me:
		me._play(name, vol_db, pitch_var)


static func play_any(prefix: String, count: int, vol_db: float = 0.0) -> void:
	var me := _inst()
	if me == null:
		return
	if not me._gap_ok(prefix):
		return
	me._play("%s%d" % [prefix, me._audio_rng.randi_range(1, count)], vol_db, 0.1, true)


func _gap_ok(key: String) -> bool:
	var now := Time.get_ticks_msec()
	var gap := int(MIN_GAP.get(key, 25))
	if now - int(_last.get(key, -100000)) < gap:
		return false
	_last[key] = now
	return true


func _play(name: String, vol_db: float, pitch_var: float, skip_gap: bool = false) -> void:
	if not sfx_enabled or sfx_volume <= 0.001:
		return
	if not skip_gap and not _gap_ok(name):
		return
	var s := _load(SFX_DIR + name + ".wav", false)
	if s == null:
		return
	var p: AudioStreamPlayer = _voices[_next]
	_next = (_next + 1) % _voices.size()
	p.stream = s
	p.volume_db = vol_db + _lin_db(sfx_volume)
	p.pitch_scale = 1.0 + _audio_rng.randf_range(-pitch_var, pitch_var)
	p.play()


static func music(name: String) -> void:
	var me := _inst()
	if me:
		me._set_music(name)


static func select_track(idx: int) -> void:
	var me := _inst()
	if me:
		me._play_playlist_track(posmod(idx, PLAYLIST_TRACKS.size()), true)
	else:
		ProfilePort.set_setting("bgm_track", posmod(idx, PLAYLIST_TRACKS.size()))


static func next_track() -> void:
	var me := _inst()
	if me:
		var nxt := (me._playlist_idx + 1) % PLAYLIST_TRACKS.size()
		if me._loop_mode == "shuffle" and PLAYLIST_TRACKS.size() > 1:
			nxt = (me._playlist_idx + me._audio_rng.randi_range(1, PLAYLIST_TRACKS.size() - 1)) % PLAYLIST_TRACKS.size()
		me._play_playlist_track(nxt, true)


static func prev_track() -> void:
	var me := _inst()
	if me:
		me._play_playlist_track(posmod(me._playlist_idx - 1, PLAYLIST_TRACKS.size()), true)


static func current_track_index() -> int:
	var me := _inst()
	if me:
		return me._playlist_idx
	return clampi(int(ProfilePort.setting("bgm_track", 0)), 0, PLAYLIST_TRACKS.size() - 1)


static func current_track_title() -> String:
	var idx := current_track_index()
	return String(PLAYLIST_TRACKS[idx]["title"])


static func set_loop_mode(mode: String) -> void:
	if not LOOP_MODES.has(mode):
		return
	ProfilePort.set_setting("bgm_loop_mode", mode)
	var me := _inst()
	if me:
		me.apply_settings()


static func get_loop_mode() -> String:
	var m := String(ProfilePort.setting("bgm_loop_mode", "list"))
	return m if LOOP_MODES.has(m) else "list"


func _set_music(name: String) -> void:
	if name == "":
		_music_name = ""
		_using_playlist = false
		_music.stop()
		return
	if _has_playlist_assets():
		_using_playlist = true
		if _music.playing and _music_name.begins_with("bgm_"):
			return
		_play_playlist_track(_playlist_idx, false)
		return
	_using_playlist = false
	if name == _music_name:
		return
	_music_name = name
	_crossfade_to(BGM_DIR + name + ".ogg", true)


func _play_playlist_track(idx: int, save_choice: bool) -> void:
	_playlist_idx = clampi(idx, 0, PLAYLIST_TRACKS.size() - 1)
	if save_choice:
		ProfilePort.set_setting("bgm_track", _playlist_idx)
	var track_id := String(PLAYLIST_TRACKS[_playlist_idx]["id"])
	_using_playlist = true
	_music_name = track_id
	var loop_single := (_loop_mode == "single")
	_crossfade_to(BGM_DIR + track_id + ".ogg", loop_single)


func _crossfade_to(path: String, loop_flag: bool) -> void:
	var tw := create_tween()
	if _music.playing:
		tw.tween_property(_music, "volume_db", -40.0, 0.35)
	tw.tween_callback(func() -> void:
		var s := _load(path, loop_flag)
		_music.stop()
		if s:
			_music.stream = s
			_music.volume_db = -30.0
			_music.play()
			var target_v := (music_volume if music_enabled else 0.0) * 0.85
			var tw2 := create_tween()
			tw2.tween_property(_music, "volume_db", _lin_db(target_v), 0.45))


func _on_music_finished() -> void:
	if not _using_playlist:
		return
	if _loop_mode == "single":
		_play_playlist_track(_playlist_idx, false)
	elif _loop_mode == "shuffle" and PLAYLIST_TRACKS.size() > 1:
		var nxt := (_playlist_idx + _audio_rng.randi_range(1, PLAYLIST_TRACKS.size() - 1)) % PLAYLIST_TRACKS.size()
		_play_playlist_track(nxt, false)
	else:
		_play_playlist_track((_playlist_idx + 1) % PLAYLIST_TRACKS.size(), false)


static func current_music() -> String:
	var me := _inst()
	return me._music_name if me else ""


static func ambient(name: String) -> void:
	var me := _inst()
	if me == null or name == me._amb_name:
		return
	me._amb_name = name
	me._amb.stop()
	if name == "":
		return
	var s := me._load(AMB_DIR + name + ".ogg", true)
	if s:
		me._amb.stream = s
		var a_eff := (me.ambient_volume * me.sfx_volume) if (me.ambient_enabled and me.sfx_enabled) else 0.0
		me._amb.volume_db = _lin_db(a_eff * 0.5)
		me._amb.play()


static func vibrate(ms: int = 40) -> void:
	if not bool(ProfilePort.setting("vibrate", true)):
		return
	if OS.get_name() == "Android":
		Input.vibrate_handheld(ms)
