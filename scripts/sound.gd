class_name SoundKit
extends Node
# V3.5 声音（Autoload 名 Sound）：音效、背景音乐、环境声（雨 / 风）
# 素材全部由 tools/make_audio.py 用代码合成（原创），在 assets/audio/{sfx,bgm,amb}/。
# 任何脚本直接调静态函数：SoundKit.play("pistol")、SoundKit.music("street")、SoundKit.ambient("rain")
# （冒烟测试的 --script 模式没有 Autoload 时，这些调用什么也不做，不报错）

const SFX_DIR := "res://assets/audio/sfx/"
const BGM_DIR := "res://assets/audio/bgm/"
const AMB_DIR := "res://assets/audio/amb/"
const VOICES := 14
# 同一个音效最短间隔（毫秒），防止一屏丧尸同时挨打时声音糊成一片
const MIN_GAP := {"hit_flesh": 45, "machine_gun": 40, "flamer": 120, "chainsaw": 150, "coin": 60, "zombie_groan": 700, "zombie_die": 80, "punch": 40, "ui_move": 30, "crit_hit": 45, "slash_light": 40, "awakening_slash": 55, "shockwave": 80}

var _voices: Array = []
var _next := 0
var _cache: Dictionary = {}
var _last: Dictionary = {}
var _music: AudioStreamPlayer
var _music_name := ""
var _amb: AudioStreamPlayer
var _amb_name := ""
var music_volume := 0.7
var sfx_volume := 1.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_voices.append(p)
	_music = AudioStreamPlayer.new()
	add_child(_music)
	_amb = AudioStreamPlayer.new()
	add_child(_amb)
	apply_settings()


func apply_settings() -> void:
	music_volume = float(GameProfile.setting("music", 0.7))
	sfx_volume = float(GameProfile.setting("sfx", 1.0))
	if _music:
		_music.volume_db = _lin_db(music_volume * 0.8)
	if _amb:
		_amb.volume_db = _lin_db(sfx_volume * 0.45)


static func _lin_db(v: float) -> float:
	return linear_to_db(maxf(v, 0.0001))


static func _inst() -> SoundKit:
	var ml := Engine.get_main_loop() as SceneTree
	if ml == null or ml.root == null:
		return null
	return ml.root.get_node_or_null("Sound") as SoundKit


func _load(path: String, loop: bool) -> AudioStream:
	if _cache.has(path):
		return _cache[path]
	var s: AudioStream = null
	if ResourceLoader.exists(path):
		s = load(path)
		if loop and s is AudioStreamOggVorbis:
			(s as AudioStreamOggVorbis).loop = true
	_cache[path] = s
	return s


# ---- 音效 ----
static func play(name: String, vol_db: float = 0.0, pitch_var: float = 0.07) -> void:
	var me := _inst()
	if me:
		me._play(name, vol_db, pitch_var)


# 随机挑一个变体：play_any("zombie_groan", 3) → zombie_groan1~3
static func play_any(prefix: String, count: int, vol_db: float = 0.0) -> void:
	var me := _inst()
	if me == null:
		return
	var key := prefix
	if not me._gap_ok(key):
		return
	me._play("%s%d" % [prefix, randi_range(1, count)], vol_db, 0.1, true)


func _gap_ok(key: String) -> bool:
	var now := Time.get_ticks_msec()
	var gap := int(MIN_GAP.get(key, 25))
	if now - int(_last.get(key, -100000)) < gap:
		return false
	_last[key] = now
	return true


func _play(name: String, vol_db: float, pitch_var: float, skip_gap: bool = false) -> void:
	if sfx_volume <= 0.001:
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
	p.pitch_scale = 1.0 + randf_range(-pitch_var, pitch_var)
	p.play()


# ---- 背景音乐（换曲时淡入淡出）----
static func music(name: String) -> void:
	var me := _inst()
	if me:
		me._set_music(name)


func _set_music(name: String) -> void:
	if name == _music_name:
		return
	_music_name = name
	var tw := create_tween()
	if _music.playing:
		tw.tween_property(_music, "volume_db", -40.0, 0.5)
	tw.tween_callback(func() -> void:
		var s := _load(BGM_DIR + name + ".ogg", true) if name != "" else null
		_music.stop()
		if s:
			_music.stream = s
			_music.volume_db = -30.0
			_music.play()
			var tw2 := create_tween()
			tw2.tween_property(_music, "volume_db", _lin_db(music_volume * 0.8), 0.6))


static func current_music() -> String:
	var me := _inst()
	return me._music_name if me else ""


# ---- 环境声（雨、风），"" = 停 ----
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
		me._amb.volume_db = _lin_db(me.sfx_volume * 0.45)
		me._amb.play()


# ---- 手机震动（设置里可关）----
static func vibrate(ms: int = 40) -> void:
	if not bool(GameProfile.setting("vibrate", true)):
		return
	if OS.get_name() == "Android":
		Input.vibrate_handheld(ms)
