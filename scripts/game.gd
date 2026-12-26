extends Node2D
# 主控：波次生成、多武器子弹/手雷/近战/必杀结算、拾取结算、buff、时间追踪、援护召唤

const ZOMBIE_SCENE := preload("res://scenes/zombie.tscn")
const BULLET_SCENE := preload("res://scenes/bullet.tscn")
const GRENADE_SCENE := preload("res://scenes/grenade.tscn")
const PICKUP_SCENE := preload("res://scenes/item_pickup.tscn")
const SHOP_SCENE := preload("res://scenes/shop.tscn")
const PAUSE_MENU_SCENE := preload("res://scenes/pause_menu.tscn")
const ELITE_SCENE := preload("res://scenes/elite.tscn")  # V1.3 精英怪通用场景
const GROUND_Y := 520.0
const SPAWN_WAIT := 1.1
const WAVE_BREAK := 3.0
const BLAST_GROUP := "zombies"

var score := 0
var kills := 0
var wave := 0
var alive_needed := 0
var game_over := false
var spawn_timer: Timer
var next_wave_timer: Timer

# ---- V1.2 多关卡系统（数据驱动，LevelConfig 提供波次表）----
var current_level: int = 1            # 当前关卡 1/2/3
var level_transitioning: bool = false # 过关过场期间禁止生成丧尸
var _spawn_queue: Array = []          # 当前波次待生成丧尸类型队列
var _transition_label: Label = null  # 过关/换关横幅（运行时创建，不改 hud.tscn）

# ---- V1.0 时间追踪 ----
var elapsed_time: float = 0.0
var _time_ui_timer := 0.0

@onready var player: Player = $Player
@onready var player2: Player = $Player2
@onready var zombies: Node2D = $Zombies
@onready var bullets: Node2D = $Bullets
@onready var hud: CanvasLayer = $HUD
@onready var vehicle: CharacterBody2D = $Vehicle

# ---- V1.2 黑市商店 UI（运行时实例化，按 B 打开/关闭）----
var shop: CanvasLayer = null

# ---- V1.2 暂停菜单（ESC / 触屏暂停键开关，process_mode=ALWAYS）----
var is_paused: bool = false
var pause_menu: CanvasLayer = null

# ---- V1.1 双人合作 ----
var friendly_fire: bool = true  # 友军伤害开关（近战可误伤友方）
var _zombie_target_timer := 0.0
const ZOMBIE_TARGET_INTERVAL := 0.5

# ---- V1.4 人机队友（bot）：2P 始终为 AI，桌面/安卓均生效 ----
var bot_enabled: bool = true

# ---- V2.2 兄弟连携：双人同刻 melee → 合体技 ----
const COMBO_ATTACK_RANGE := 60.0
const COMBO_ATTACK_COOLDOWN := 5.0
const COMBO_ATTACK_DAMAGE_MULT := 2.0
const COMBO_ATTACK_WINDOW := 0.3       # 双方 melee 时间窗口（秒）
const COMBO_HIT_RANGE := 150.0         # 合体技前方命中范围
var _combo_cooldown: float = 0.0
var _p1_melee_time: float = -999.0
var _p2_melee_time: float = -999.0

# ---- V2.4 镜头拉近：人物放大约一倍，镜头跟随玩家左右移动 ----
const CAMERA_ZOOM := 2.5   # V3.0 再拉近：人物约占屏高 1/5
const CAMERA_FEET_SCREEN_Y := 0.72    # 地面（人物脚下）落在屏幕高度 72% 处，下方留给摇杆按键
const WORLD_LEFT := 0
const WORLD_RIGHT := 1280
var camera: Camera2D = null


func _setup_camera() -> void:
	camera = Camera2D.new()
	camera.zoom = Vector2(CAMERA_ZOOM, CAMERA_ZOOM)
	camera.limit_left = WORLD_LEFT
	camera.limit_right = WORLD_RIGHT
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 6.0
	# 剧情对话时游戏暂停，镜头仍要照常刷新，否则开场画面是空的
	camera.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(camera)
	camera.make_current()
	_update_camera(true)


# 镜头竖直位置固定（地面在屏幕下部），水平跟随 1P；1P 倒下时跟 2P
func _update_camera(snap: bool = false) -> void:
	if camera == null:
		return
	var target: Node2D = player
	if (player.dead or player.in_vehicle) and is_instance_valid(player2) and not player2.dead:
		target = player2
	if player.in_vehicle and is_instance_valid(vehicle):
		target = vehicle
	var view_h := get_viewport_rect().size.y / CAMERA_ZOOM
	var cam_y := GROUND_Y - 30.0 - view_h * (CAMERA_FEET_SCREEN_Y - 0.5)
	camera.position = Vector2(target.global_position.x, cam_y)
	if snap:
		camera.reset_smoothing()


func _process(_delta: float) -> void:
	_update_camera()


func _ready() -> void:
	_setup_camera()
	_setup_weather()
	# V3.0 第 1 关直接摆在 main.tscn 里，也换上分层街景
	var lv0 := $World.get_node_or_null("Level")
	var cfg0: Dictionary = LevelConfig.get_level(current_level)
	if lv0 and lv0.has_method("use_backdrop") and String(cfg0.get("backdrop", "")) != "":
		lv0.use_backdrop(String(cfg0["backdrop"]), GROUND_Y - 30.0, WORLD_LEFT, WORLD_RIGHT)
		var gr := get_node_or_null("World/Ground/GroundRect") as CanvasItem
		if gr:
			gr.visible = false   # 灰色地面色块换成背景里画好的路面
	spawn_timer = Timer.new()
	spawn_timer.wait_time = SPAWN_WAIT
	spawn_timer.timeout.connect(_spawn_zombie)
	add_child(spawn_timer)

	next_wave_timer = Timer.new()
	next_wave_timer.one_shot = true
	next_wave_timer.timeout.connect(_start_wave)
	add_child(next_wave_timer)

	player.shoot_requested.connect(_on_shoot_requested)
	player.melee_requested.connect(_on_melee_requested)
	player.special_used.connect(_on_special_used)
	player.hp_changed.connect(hud.set_hp)
	player.energy_changed.connect(hud.set_energy)
	player.ammo_changed.connect(hud.set_ammo)
	player.died.connect(_on_player_died.bind(player))
	# ---- V1.0 新信号 ----
	player.weapon_changed.connect(hud.set_weapon)
	player.grenade_changed.connect(hud.set_grenades)
	player.buffs_changed.connect(hud.set_buffs)
	player.grenade_requested.connect(_on_grenade_requested)
	# ---- V3.3 激光枪 / 道具栏 ----
	player.laser_fired.connect(_on_laser_fired)
	player2.laser_fired.connect(func(pos: Vector2, dir: Vector2) -> void:
		_on_laser_fired(pos, dir, player2))
	player.items_changed.connect(func() -> void:
		if hud.has_method("set_items"):
			hud.set_items(player))

	# ---- V1.1 P2 信号连接：HUD 直连 P2 函数，战斗事件用 lambda 捕获玩家引用 ----
	player2.hp_changed.connect(hud.set_hp_p2)
	player2.energy_changed.connect(hud.set_energy_p2)
	player2.ammo_changed.connect(hud.set_ammo_p2)
	player2.weapon_changed.connect(hud.set_weapon_p2)
	player2.grenade_changed.connect(hud.set_grenades_p2)
	player2.buffs_changed.connect(hud.set_buffs_p2)
	player2.shoot_requested.connect(func(pos: Vector2, dir: Vector2) -> void:
		_on_shoot_requested(pos, dir, player2))
	player2.melee_requested.connect(func(pos: Vector2, dir: Vector2) -> void:
		_on_melee_requested(pos, dir, player2))
	player2.special_used.connect(func() -> void:
		_on_special_used(player2))
	player2.grenade_requested.connect(func(pos: Vector2, dir: Vector2) -> void:
		_on_grenade_requested(pos, dir, player2))
	player2.died.connect(_on_player_died.bind(player2))
	# ---- V1.1 半尸化状态同步 HUD ----
	player.half_zombie_changed.connect(_on_half_zombie_changed)
	player2.half_zombie_changed.connect(_on_half_zombie_changed)
	# ---- V2.2 根性起身信号（仅日志/反馈，不破坏现有连接）----
	player.stood_up.connect(_on_player_stood_up)
	player2.stood_up.connect(func(p_index: int) -> void: _on_player_stood_up(p_index))

	# 连接场景中已放置的拾取物 + 监听后续动态生成的拾取物
	_scan_for_pickups(self)
	get_tree().node_added.connect(_on_node_added)

	hud.set_hp(player.hp, player.get_max_hp())
	hud.set_energy(0.0, player.MAX_ENERGY)
	hud.set_score(0)
	hud.set_kills(0)
	hud.set_weapon(player.current_weapon)
	hud.set_grenades(int(player.weapon_ammo.get("grenade", 0)))
	hud.set_buffs([])
	hud.set_time(0.0)
	player._refresh_ammo_hud()
	hud.set_items(player)
	# ---- V1.1 P2 HUD 初始化 ----
	hud.set_hp_p2(player2.hp, player2.get_max_hp())
	hud.set_energy_p2(0.0, player2.MAX_ENERGY)
	hud.set_weapon_p2(player2.current_weapon)
	hud.set_grenades_p2(int(player2.weapon_ammo.get("grenade", 0)))
	hud.set_buffs_p2([])
	player2._refresh_ammo_hud()
	# ---- V1.1 载具注册 ----
	vehicle.add_to_group("vehicles")
	# V2.4：第一次进游戏先播开场剧情，播完再开打（重开不再重播）
	_begin_first_level.call_deferred()
	# ---- V1.1 动态生成急救箱 ----
	_spawn_first_aid_kit()

	# ---- V1.2 黑市商店：实例化并隐藏，B 键开关；金币变化同步 HUD ----
	var shop_inst: CanvasLayer = SHOP_SCENE.instantiate()
	shop_inst.name = "Shop"
	add_child(shop_inst)
	shop_inst.visible = false
	shop = shop_inst
	Economy.coins_changed.connect(hud.set_coins)
	hud.set_coins(Economy.coins)

	# ---- V1.2 暂停菜单：实例化并隐藏，ESC 或触屏 BtnPause 开关 ----
	var pm_inst: CanvasLayer = PAUSE_MENU_SCENE.instantiate()
	pm_inst.name = "PauseMenu"
	add_child(pm_inst)
	pm_inst.visible = false
	pause_menu = pm_inst

	# ---- V1.4 人机队友：2P 始终由电脑控制（桌面/安卓均生效）----
	if bot_enabled:
		var p2_node := get_node_or_null("Player2")
		if p2_node != null and p2_node.has_method("setup_as_bot"):
			p2_node.setup_as_bot(player)


func _physics_process(delta: float) -> void:
	if game_over:
		return
	elapsed_time += delta
	_time_ui_timer -= delta
	if _time_ui_timer <= 0.0:
		_time_ui_timer = 0.5
		hud.set_time(elapsed_time)
	# ---- V1.1 每 0.5s 刷新丧尸目标为最近存活玩家 ----
	_zombie_target_timer -= delta
	if _zombie_target_timer <= 0.0:
		_zombie_target_timer = ZOMBIE_TARGET_INTERVAL
		_update_zombie_targets()
	# ---- V2.2 合体技冷却倒计时 + 救援加速检测 ----
	_combo_cooldown = maxf(_combo_cooldown - delta, 0.0)
	_apply_rescue_haste()
	if GameProfile.mode == "challenge":
		_tick_challenge(delta)


# ---- V1.1 双玩家：丧尸周期性切换到最近的存活玩家 ----
func _get_nearest_alive_player(from_pos: Vector2) -> Player:
	var p1_alive := not player.dead
	var p2_alive := not player2.dead
	if p1_alive and not p2_alive:
		return player
	if p2_alive and not p1_alive:
		return player2
	if not p1_alive and not p2_alive:
		return player
	var d1: float = from_pos.distance_squared_to(player.global_position)
	var d2: float = from_pos.distance_squared_to(player2.global_position)
	return player if d1 <= d2 else player2


var _pending_boss_entrances: int = 0
var _boss_entrance_gen: int = 0


func _is_alive_hostile(n: Node) -> bool:
	if n == null or not is_instance_valid(n) or n.is_queued_for_deletion():
		return false
	if not (n is Node2D) or not n.has_method("take_damage"):
		return false
	if "dying" in n and bool(n.get("dying")):
		return false
	if "hp" in n and int(n.get("hp")) <= 0:
		return false
	return n is Zombie or n.is_in_group("zombies") or n.is_in_group("elites") or n.is_in_group("boss")


func _update_zombie_targets() -> void:
	for child in zombies.get_children():
		if is_instance_valid(child) and not child.is_queued_for_deletion() and child is Node2D:
			if "dying" in child and bool(child.get("dying")):
				continue
			if "player" in child:
				child.set("player", _get_nearest_alive_player((child as Node2D).global_position))


func _start_wave() -> void:
	if game_over:
		return
	if level_transitioning:
		return
	# V2.4：Boss / 精英 / 存活丧尸未清场就不进下一波
	if _blocking_enemy_alive():
		next_wave_timer.start(1.0)
		return
	wave += 1
	# ---- V1.2 数据驱动：本关波次是否已全部打完 ----
	var total: int = _total_waves()
	if wave > total:
		_on_level_cleared()
		return
	var wc: Dictionary = _wave_cfg(wave - 1)
	_on_mode_wave_start()
	# V2.4 关卡第二段：横幅 + 画面换个色调 + 段落对话
	var seg: String = String(wc.get("segment", ""))
	if seg != "":
		_show_transition_banner("第%d关·%s" % [current_level, seg])
		_apply_segment_tint()
		var lvl_now := current_level
		await _play_story(StoryData.get_story("segment", "%d:%s" % [current_level, seg]))
		if not is_instance_valid(self) or game_over or current_level != lvl_now:
			return
	_build_spawn_queue(wc)
	_scatter_throwables()
	alive_needed = _spawn_queue.size()
	spawn_timer.wait_time = float(wc.get("interval", SPAWN_WAIT))
	hud.set_wave(wave)
	spawn_timer.start()
	# V2.0：Boss 波——普通丧尸生成完毕后延迟 1 秒召唤 Boss（不占用 alive_needed 计数）
	var boss_id: String = String(wc.get("boss_id", ""))
	if boss_id != "":
		_boss_entrance(boss_id, true)
	# V2.4：精英波——同样延迟 1 秒登场，打倒才能继续
	var elite_id: String = String(wc.get("elite_id", ""))
	if elite_id != "":
		_boss_entrance(elite_id, false)


# V2.4 Boss / 精英登场：等 1 秒 → 播登场台词 → 出现在 1P 前方；打倒时播倒下台词
func _boss_entrance(id: String, is_boss: bool) -> void:
	var lvl_now := current_level
	var gen := _boss_entrance_gen
	_pending_boss_entrances += 1
	await get_tree().create_timer(1.0).timeout
	if not is_instance_valid(self) or game_over or level_transitioning or current_level != lvl_now or gen != _boss_entrance_gen:
		if is_instance_valid(self) and gen == _boss_entrance_gen:
			_pending_boss_entrances = maxi(_pending_boss_entrances - 1, 0)
		return
	await _play_story(StoryData.get_story("boss_intro", id))
	if not is_instance_valid(self) or game_over or level_transitioning or current_level != lvl_now or gen != _boss_entrance_gen:
		if is_instance_valid(self) and gen == _boss_entrance_gen:
			_pending_boss_entrances = maxi(_pending_boss_entrances - 1, 0)
		return
	var x := clampf(player.global_position.x + 260.0 * player.facing, 120.0, 1160.0)
	var node: Node = spawn_boss(Vector2(x, 420), id) if is_boss else spawn_elite(id, Vector2(x, 470))
	if gen == _boss_entrance_gen:
		_pending_boss_entrances = maxi(_pending_boss_entrances - 1, 0)
	# V3.5 Boss 战换 Boss 音乐，打倒后换回本关音乐
	SoundKit.music("boss")
	if node != null and node.has_signal("died"):
		node.died.connect(func(_n: Node2D) -> void:
			if is_instance_valid(self):
				_play_level_music())
	var defeat: Array = StoryData.get_story("boss_defeat", id)
	if node != null and node.has_signal("died") and not defeat.is_empty():
		node.died.connect(func(_n: Node2D) -> void:
			if is_instance_valid(self) and not game_over:
				_play_story(defeat))


func _blocking_enemy_alive() -> bool:
	if _pending_boss_entrances > 0:
		return true
	for group in ["boss", "elites"]:
		for n in get_tree().get_nodes_in_group(group):
			if _is_alive_hostile(n):
				return true
	for c in zombies.get_children():
		if c is Zombie and _is_alive_hostile(c) and not c.begging:
			return true
	return false


# ---- V3.1 天气 + 调色 ----
var weather: Weather = null


func _setup_weather() -> void:
	weather = Weather.new()
	weather.name = "Weather"
	weather.ground_y = GROUND_Y - 30.0
	add_child(weather)
	# 天气层在 1，血条和触屏按键往上挪，不被雨和调色盖住
	if hud:
		hud.layer = 2
	var tc := get_node_or_null("TouchControls") as CanvasLayer
	if tc:
		tc.layer = 3
	_apply_level_weather(false)


func _apply_level_weather(second_segment: bool) -> void:
	if weather == null:
		return
	var cfg: Dictionary = LevelConfig.get_level(current_level)
	var w := String(cfg.get("weather", "clear"))
	if second_segment and String(cfg.get("weather2", "")) != "":
		w = String(cfg["weather2"])
	weather.set_weather(w)


# 第二段换个色调，让玩家感觉到了新地方
func _apply_segment_tint() -> void:
	var lv := $World.get_node_or_null("Level") as CanvasItem
	var cfg: Dictionary = LevelConfig.get_level(current_level)
	_apply_level_weather(true)
	var bd2 := String(cfg.get("backdrop2", ""))
	if lv and lv.has_method("use_backdrop") and bd2 != "" and bd2 != String(cfg.get("backdrop", "")):
		lv.use_backdrop(bd2, GROUND_Y - 30.0, WORLD_LEFT, WORLD_RIGHT)
		return
	if lv:
		var tw := create_tween()
		tw.tween_property(lv, "modulate", Color(0.92, 0.88, 1.0), 1.0)


# ---- V2.4 剧情 ----
var story_enabled: bool = true


func _spawn_stage_hazards(cfg: Dictionary) -> void:
	for old in get_tree().get_nodes_in_group("stage_hazards"):
		if is_instance_valid(old):
			old.queue_free()
	var hlist: Array = cfg.get("hazards", [])
	for h in hlist:
		if not (h is Dictionary):
			continue
		var hz := StageHazard.new()
		hz.setup(String(h.get("type", "barrel")), float(h.get("x", 500.0)), GROUND_Y - 30.0)
		$World.add_child(hz)


func _begin_first_level() -> void:
	_reset_level_stats()
	_init_run_bounty()
	if GameProfile.mode == "tutorial":
		_start_tutorial()
		return
	if GameProfile.mode == "pack":
		PackLoader.ensure_loaded()
		if LevelConfig.pack_levels.is_empty() and GameProfile.pack_id != "":
			PackLoader.activate_pack(GameProfile.pack_id)
		var lv1: Dictionary = LevelConfig.get_level(1)
		var lv0 := $World.get_node_or_null("Level")
		if lv0 and lv0.has_method("use_backdrop") and String(lv1.get("backdrop", "")) != "":
			lv0.use_backdrop(String(lv1["backdrop"]), GROUND_Y - 30.0, WORLD_LEFT, WORLD_RIGHT)
		_apply_level_weather(false)
		_play_level_music()
		_spawn_stage_hazards(lv1)
		_update_mode_label()
		if not StoryData.opening_seen:
			StoryData.opening_seen = true
			await _play_story(StoryData.get_story("opening"))
		if is_instance_valid(self) and not game_over:
			_start_wave()
		return
	_play_level_music()
	_spawn_stage_hazards(LevelConfig.get_level(current_level))
	if GameProfile.mode != "story":
		_start_mode()
		return
	if not StoryData.opening_seen:
		StoryData.opening_seen = true
		await _play_story(StoryData.get_story("opening"))
	if is_instance_valid(self) and not game_over:
		_start_wave()


# 播放一段对话；播放期间游戏暂停。先松开所有按键，避免对话结束后人物自己走
func _play_story(lines: Array) -> void:
	if not story_enabled or lines.is_empty():
		return
	var tc := get_node_or_null("TouchControls")
	if tc and tc.has_method("release_all"):
		tc.release_all()
	for a in ["move_left", "move_right", "jump", "crouch", "shoot", "melee", "special"]:
		Input.action_release(a)
	var d := DialogBox.new()
	add_child(d)
	d.play(lines)
	await d.finished


# ---- V1.2 按 wave_config 构建本波丧尸类型队列并打散 ----
func _build_spawn_queue(wc: Dictionary) -> void:
	_spawn_queue.clear()
	for i in int(wc.get("walkers", 0)):
		_spawn_queue.append(Zombie.Type.WALKER)
	for i in int(wc.get("runners", 0)):
		_spawn_queue.append(Zombie.Type.RUNNER)
	for i in int(wc.get("fat", 0)):
		_spawn_queue.append(Zombie.Type.FAT)
	# V3.2 一屏丧尸更多：普通丧尸数量 ×CROWD_MULT
	var extra := int(ceil(float(_spawn_queue.size()) * (CROWD_MULT - 1.0)))
	for i in extra:
		_spawn_queue.append(Zombie.Type.WALKER if randf() < 0.7 else Zombie.Type.RUNNER)
	# V3.4 难度：普通丧尸数量 ×count
	var want := maxi(1, int(round(float(_spawn_queue.size()) * GameProfile.diff("count"))))
	while _spawn_queue.size() < want:
		_spawn_queue.append(Zombie.Type.WALKER if randf() < 0.6 else Zombie.Type.RUNNER)
	while _spawn_queue.size() > want:
		_spawn_queue.pop_back()
	# V3.2 变异丧尸：wave_config 里写 "mutants": {"bomber": 1, "spitter": 2}
	var mut: Dictionary = wc.get("mutants", {})
	for mid in mut:
		for i in int(mut[mid]):
			_spawn_queue.append(String(mid))
	_spawn_queue.shuffle()


func _spawn_zombie() -> void:
	if game_over or level_transitioning:
		return
	if alive_needed <= 0:
		spawn_timer.stop()
		next_wave_timer.start(WAVE_BREAK)
		return
	# V3.2 同屏上限：活着的丧尸到上限就先不刷，等打掉几只再补（手机保持流畅）
	if _alive_zombie_count() >= _max_alive():
		return
	alive_needed -= 1
	# ---- V1.2 从本波队列按配置类型生成（队列空时回退步行者，兼容旧逻辑）----
	var t: Variant = Zombie.Type.WALKER
	if not _spawn_queue.is_empty():
		t = _spawn_queue.pop_front()
	_make_zombie(t, _pick_entrance())


# ---- V3.2 同屏数量 / 出场方式 / 尖叫丧尸叫来的同伴 ----
const CROWD_MULT := 1.6
const MAX_ALIVE_DEFAULT := 12


func _max_alive() -> int:
	var cfg: Dictionary = LevelConfig.get_level(current_level)
	var m := int(cfg.get("max_alive", MAX_ALIVE_DEFAULT))
	if GameProfile.mode == "challenge" and _rules.has("max_alive"):
		return int(_rules["max_alive"])
	var wc: Dictionary = _wave_cfg(wave - 1)
	if String(wc.get("boss_id", "")) != "" or wc.has("mutants") and int((wc["mutants"] as Dictionary).get("giant", 0)) > 0:
		m += 3   # 大波
	return m


func _alive_zombie_count() -> int:
	var n := 0
	for c in zombies.get_children():
		if c is Zombie and not c.dying and not c.begging and not c.is_queued_for_deletion():
			n += 1
	return n


# 出场方式：从两边走进来 / 从地下钻出来 / 从天上（楼上）掉下来
func _pick_entrance() -> String:
	var r := randf()
	if r < 0.22:
		return "rise"
	if r < 0.34:
		return "drop"
	return "walk"


const ZOMBIE_TYPE_IDS := ["walker", "runner", "fat", "delinquent", "bosozoku"]


func _make_zombie(t: Variant, entrance: String = "walk", near: Vector2 = Vector2.INF) -> Zombie:
	var z := ZOMBIE_SCENE.instantiate() as Zombie
	var from_left := randf() < 0.5
	var pos := Vector2(-60.0 if from_left else 1340.0, 470.0)
	if entrance != "walk":
		# 在镜头里随机找个离玩家不太近的位置
		var cx := camera.get_screen_center_position().x if camera else 640.0
		var px := player.global_position.x
		var x := cx + randf_range(-220.0, 220.0)
		if near != Vector2.INF:
			x = near.x + randf_range(-160.0, 160.0)
		if absf(x - px) < 90.0:
			x = px + (90.0 if x >= px else -90.0)
		pos = Vector2(clampf(x, float(WORLD_LEFT) + 20.0, float(WORLD_RIGHT) - 20.0), 470.0)
		if entrance == "drop":
			pos.y = 300.0
	z.global_position = pos
	zombies.add_child(z)
	var target := _get_nearest_alive_player(z.global_position)
	if t is String:
		z.setup_mutant(String(t), target)
		_introduce_mutant(String(t))
		GameProfile.codex_add("mutants", String(t))
	else:
		z.setup(int(t), target)
		GameProfile.codex_add("zombies", ZOMBIE_TYPE_IDS[clampi(int(t), 0, ZOMBIE_TYPE_IDS.size() - 1)])
	# V4.0 丧尸耐打度渐进成长：基础耐打 2.0× + 每关 +35% + 每波 +8% + 续章 +30% + 周目倍率
	var prog_hp := _zombie_toughness_mult()
	var total_hp_mult := GameProfile.diff("hp") * prog_hp
	z.max_hp = maxi(4, int(round(float(z.max_hp) * total_hp_mult)))
	z.hp = z.max_hp
	z.speed *= GameProfile.diff("speed") * (1.0 + minf(float(maxi(current_level - 1, 0)) * 0.04, 0.20))
	# V4.0 冠军词缀野怪（第 2 波起刷出，耐打+高回报，提升反复刷图乐趣）
	var champ_chance := (0.14 + float(current_level) * 0.03 + float(GameProfile.ng_plus()) * 0.06) if wave >= 2 else 0.0
	if GameProfile.mode != "tutorial" and randf() < minf(champ_chance, 0.38):
		var affixes := ["iron", "berserk", "vampire", "thunder", "golden"]
		var pick: String = "golden" if randf() < 0.16 else affixes[randi() % 4]
		z.apply_champion_affix(pick)
	if randf() < 0.35:
		SoundKit.play_any("zombie_groan", 3, -12.0)
	z.add_to_group(BLAST_GROUP)
	z.died.connect(_on_zombie_died)
	if entrance == "rise":
		_entrance_rise(z)
	return z


# 第一次遇到某种变异丧尸：弹介绍条（这一局只弹一次）
var _seen_mutants: Dictionary = {}


func _introduce_mutant(mid: String) -> void:
	if _seen_mutants.has(mid):
		return
	_seen_mutants[mid] = true
	var md := EnemyDefs.get_mutant_def(mid)
	if md.is_empty():
		return
	var fx := get_node_or_null("/root/Fx")
	if fx and fx.has_method("banner"):
		fx.banner(String(md.get("name", mid)), String(md.get("desc", "")))


# 从地下钻出来：先冒土，身子从脚底一点点长出来，这段时间不动
func _entrance_rise(z: Zombie) -> void:
	var fx := get_node_or_null("/root/Fx")
	if fx and fx.has_method("dirt"):
		fx.dirt(z.global_position + Vector2(0, -2))
	z.set_physics_process(false)
	z.visual.scale.y = 0.05
	z.visual.position.y = 0.0
	var full := absf(z.visual.scale.x)
	var tw := z.create_tween()
	tw.tween_property(z.visual, "scale:y", full, 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.tween_callback(func() -> void:
		if is_instance_valid(z):
			z.set_physics_process(true))


# V3.2 每波开始在镜头里撒几样能扔的东西（篮球、交通锥、自行车、轮胎…），场上最多 3 样
const SCATTER_POOL := ["basketball", "basketball", "cone", "cone", "bike", "tire", "trash_lid", "iron_pipe"]


func _scatter_throwables() -> void:
	var have := 0
	for c in get_children():
		if c is ItemPickup and String(c.item_type) in SCATTER_POOL:
			have += 1
	var cx := camera.get_screen_center_position().x if camera else 640.0
	for i in maxi(0, mini(2, 3 - have)):
		var x := clampf(cx + randf_range(-200.0, 200.0), float(WORLD_LEFT) + 30.0, float(WORLD_RIGHT) - 30.0)
		_spawn_buff_drop(Vector2(x, GROUND_Y - 34.0 + randf_range(-6, 6)), SCATTER_POOL[randi() % SCATTER_POOL.size()])


# 尖叫丧尸叫来的同伴（不占本波计数，但受同屏上限 +3 约束）
func spawn_extra_zombies(count: int, near: Vector2) -> void:
	for i in count:
		if _alive_zombie_count() >= _max_alive() + 3:
			return
		_make_zombie(Zombie.Type.WALKER if randf() < 0.6 else Zombie.Type.RUNNER, "rise", near)


# ---- V1.2 关卡切换：释放旧 Level 节点，从 LevelConfig 加载新场景并重置波次 ----
func load_level(index: int, with_story: bool = true) -> void:
	var _fx := get_node_or_null("/root/Fx")
	if _fx:
		_fx.wipe()
	current_level = index
	level_transitioning = false
	_pending_boss_entrances = 0
	_boss_entrance_gen += 1
	# 清空本关残留战斗丧尸（发呆演出丧尸随 Level 节点一起释放）
	for child in zombies.get_children():
		child.queue_free()
	# 释放旧 Level 节点
	# V3.0 修：旧关卡还没真正删掉时新关卡同名会被自动改名，下次换关就找不到「Level」，
	# 旧关卡永远留着（换背景后两套背景叠在一起才看出来）→ 先移出再删，所有关卡节点都清掉
	for old_level in $World.get_children():
		if old_level.has_method("use_backdrop") or old_level.name == "Level":
			$World.remove_child(old_level)
			old_level.queue_free()
	# 从配置加载新关卡场景
	var lv: Dictionary = LevelConfig.get_level(index)
	var path: String = lv.get("scene", "")
	if path == "":
		return
	var packed: PackedScene = load(path)
	if packed == null:
		return
	var new_level: Node = packed.instantiate()
	new_level.name = "Level"
	$World.add_child(new_level)
	# V3.0 分层街景背景
	if new_level.has_method("use_backdrop") and String(lv.get("backdrop", "")) != "":
		new_level.use_backdrop(String(lv["backdrop"]), GROUND_Y - 30.0, WORLD_LEFT, WORLD_RIGHT)
	_apply_level_weather(false)
	_play_level_music()
	_spawn_stage_hazards(lv)
	# 重置波次并启动第一波
	wave = 0
	_spawn_queue.clear()
	hud.hide_game_over()
	var lv_name: String = lv.get("name", "")
	_reset_level_stats()
	if not with_story:
		level_transitioning = false
		_start_wave()
		return
	_show_transition_banner("第%d关：%s" % [index, lv_name])
	print("V1.2 加载关卡：%s" % lv_name)
	# V2.4：进关剧情
	level_transitioning = true
	await _play_story(StoryData.get_story("level_intro", index))
	if not is_instance_valid(self) or game_over or current_level != index:
		return
	level_transitioning = false
	_start_wave()


# ---- V1.2 本关所有波次清完：推进下一关或通关 ----
func _on_level_cleared() -> void:
	level_transitioning = true
	spawn_timer.stop()
	next_wave_timer.stop()
	if GameProfile.mode == "challenge":
		_challenge_end(true)
		return
	# V2.0 数据驱动：下一关存在则推进，否则进入最终胜利
	var next_lv: Dictionary = LevelConfig.get_level(current_level + 1)
	if not next_lv.is_empty():
		var lv_name: String = LevelConfig.get_level(current_level).get("name", "")
		print("V1.2 关卡通过：%s，准备进入下一关" % lv_name)
		_show_transition_banner("第%d关 通过！" % current_level)
		await get_tree().create_timer(2.0).timeout
		if not is_instance_valid(self) or game_over:
			return
		await _show_level_result()
		if not is_instance_valid(self) or game_over:
			return
		# V2.4：过关剧情
		await _play_story(StoryData.get_story("level_outro", current_level))
		if is_instance_valid(self) and not game_over:
			load_level(current_level + 1)
	else:
		print("V2.0 全部关卡通关！")
		_show_transition_banner("终章通关！热血僵尸完结！")
		await get_tree().create_timer(2.5).timeout
		if not is_instance_valid(self) or game_over:
			return
		await _show_level_result()
		if not is_instance_valid(self) or game_over:
			return
		if GameProfile.mode == "pack" and GameProfile.pack_id != "":
			GameProfile.clear_pack(GameProfile.pack_id)
		if GameProfile.mode in ["story", "pack"]:
			var new_ng := GameProfile.advance_ng_plus()
			_show_transition_banner("已解锁第 %d 周目！野怪更耐打，奖励全面提升！" % (new_ng + 1))
		# V2.4：结局剧情。搭档也活着打到最后 = 好结局，否则普通结局
		var good := not player.dead and is_instance_valid(player2) and not player2.dead
		await _play_story(StoryData.get_story("ending_good" if good else "ending_normal"))
		if is_instance_valid(self) and not game_over:
			hud.show_game_over(score, wave)
			game_over = true


# ---- V1.2 过关/换关横幅（运行时创建 Label，不侵入 hud.tscn）----
func _show_transition_banner(text: String) -> void:
	if _transition_label == null or not is_instance_valid(_transition_label):
		_transition_label = Label.new()
		_transition_label.position = Vector2(340.0, 240.0)
		_transition_label.size = Vector2(600.0, 100.0)
		_transition_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_transition_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_transition_label.add_theme_font_size_override("font_size", 44)
		_transition_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.3, 1.0))
		_transition_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
		_transition_label.add_theme_constant_override("outline_size", 10)
		# V2.4：横幅放到 HUD 层，不跟镜头放大/移动
		hud.add_child(_transition_label)
	_transition_label.text = text
	_transition_label.visible = true
	_transition_label.modulate = Color(1, 1, 1, 1)
	var tw := create_tween()
	tw.tween_interval(1.8)
	tw.tween_property(_transition_label, "modulate:a", 0.0, 0.4)
	tw.tween_callback(func() -> void:
		if is_instance_valid(_transition_label):
			_transition_label.visible = false
			_transition_label.modulate = Color(1, 1, 1, 1)
	)


# ---- 子弹 / 手雷 ----
func _on_shoot_requested(pos: Vector2, dir: Vector2, source_player: Player = player) -> void:
	var b := BULLET_SCENE.instantiate()
	b.global_position = pos
	var w: String = source_player.current_weapon
	var base_dmg: int = int(Player.WEAPONS.get(w, {}).get("damage", 2))
	var spd: float = float(Player.WEAPONS.get(w, {}).get("speed", 640.0))
	var dmg := int(round(base_dmg * source_player.char_atk_mult * source_player.get_buff_multiplier("attack") * GameProfile.weapon_dmg_mult(w)))
	var eff := source_player.special_ammo if w != "flamer" else ""
	var wname := weather.preset_name if weather != null else "clear"
	var el := String(source_player.active_element)
	if el == "" and weather != null:
		el = weather.ambient_element()
	if el != "":
		dmg = ElementDefs.calc_damage(dmg, el, wname)
	b.setup(dir, dmg, spd, w, eff, el, wname)
	if GameProfile.weapon_maxed(w) and eff == "":
		b.modulate = GameProfile.MAXED_TINT   # 满级：金色子弹
	# V1.1 记录子弹发射者（子弹 collision_mask=2 仅检测丧尸层，本就不命中玩家；
	# 该属性供后续友军伤害/归属统计使用。bullet.gd 不可改，用 set 动态挂属性）
	b.set("owner_player", source_player)
	bullets.add_child(b)


# V3.3 激光：一条直线瞬间打穿前方所有敌对目标
func _on_laser_fired(pos: Vector2, dir: Vector2, source_player: Player = player) -> void:
	var base_dmg := float(Player.WEAPONS["laser"]["damage"]) * source_player.char_atk_mult * source_player.get_buff_multiplier("attack") * GameProfile.weapon_dmg_mult("laser")
	var dmg := int(round(base_dmg))
	var wname := weather.preset_name if weather != null else "clear"
	var el := String(source_player.active_element)
	if el == "" and weather != null:
		el = weather.ambient_element()
	if el != "":
		dmg = ElementDefs.calc_damage(dmg, el, wname)
	var end := pos + dir * 620.0
	for n in get_tree().get_nodes_in_group("zombies"):
		if not _is_alive_hostile(n):
			continue
		var z := n as Node2D
		var dx := (z.global_position.x - pos.x) * dir.x
		if dx > -6.0 and dx < 620.0 and absf(z.global_position.y - source_player.global_position.y) < 56.0:
			if "last_hit_kind" in z:
				z.last_hit_kind = "electric"
			z.take_damage(dmg)
			if source_player.special_ammo in ["fire", "ice"] and z.has_method("apply_status"):
				z.apply_status(source_player.special_ammo)
			if el != "":
				ElementDefs.apply_hit(el, z, source_player, wname)
	for hz in get_tree().get_nodes_in_group("stage_hazards"):
		if is_instance_valid(hz) and hz is Node2D and hz.has_method("take_damage"):
			var hdx := ((hz as Node2D).global_position.x - pos.x) * dir.x
			if hdx > -6.0 and hdx < 620.0 and absf((hz as Node2D).global_position.y - pos.y) < 64.0:
				hz.take_damage(1)
	var fx := get_node_or_null("/root/Fx")
	if fx and fx.has_method("beam"):
		fx.beam(pos, end)


func _on_grenade_requested(pos: Vector2, dir: Vector2, source_player: Player = player) -> void:
	var g := GRENADE_SCENE.instantiate()
	g.global_position = pos
	g.setup(dir)
	bullets.add_child(g)


func _on_melee_requested(pos: Vector2, dir: Vector2, source_player: Player = player) -> void:
	# ---- V2.2 记录 melee 时间戳，供双人合体技检测 ----
	if source_player == player:
		_p1_melee_time = elapsed_time
	elif source_player == player2:
		_p2_melee_time = elapsed_time
	_check_combo_attack()
	var range_x := 60.0 * source_player.get_buff_multiplier("melee_range")
	var combo_mult := float(Economy.combo_damage_mult) if Economy != null and "combo_damage_mult" in Economy else 1.0
	var dmg := int(round(source_player.current_melee_damage * source_player.get_buff_multiplier("attack") * combo_mult))
	# V3.1 收枪空手时拳脚更狠
	if not source_player.gun_drawn and source_player.equipped_melee_weapon == "":
		dmg = int(ceil(float(dmg) * Player.UNARMED_DMG_MULT))
	# V4.0 热血拳脚 DNF 化：空中音速飞踢 / 疾跑冲刺重拳 / 五行元素附魔与残影弧光斩
	var wname := weather.preset_name if weather != null else "clear"
	var el := String(source_player.active_element)
	if el == "" and weather != null:
		el = weather.ambient_element()
	var fx_m := get_node_or_null("/root/Fx")
	var slash_col: Color = ElementDefs.get_element(el).get("color", Color(1.0, 0.85, 0.25)) if el != "" else Color(1.0, 0.85, 0.25)
	var is_air_kick := not source_player.is_on_floor()
	var is_dash_hit := absf(source_player.velocity.x) > 120.0
	if is_air_kick:
		dmg = int(ceil(float(dmg) * 1.45))
		range_x *= 1.25
		source_player.velocity.x = float(source_player.facing) * 260.0
		if fx_m:
			fx_m.afterimage(source_player, slash_col)
			fx_m.slash(source_player.global_position + Vector2(float(source_player.facing) * 26.0, -24.0), source_player.facing, slash_col, true)
			fx_m.text(source_player.global_position + Vector2(0, -76), "音速飞踢!", slash_col)
	elif is_dash_hit:
		dmg = int(ceil(float(dmg) * 1.35))
		if fx_m:
			fx_m.afterimage(source_player, slash_col)
			fx_m.slash(source_player.global_position + Vector2(float(source_player.facing) * 24.0, -26.0), source_player.facing, slash_col, true)
			fx_m.shockwave(source_player.global_position + Vector2(float(source_player.facing) * 32.0, 8.0), 58.0, slash_col)
	else:
		if fx_m and fx_m.has_method("slash"):
			fx_m.slash(source_player.global_position + Vector2(float(source_player.facing) * 22.0, -28.0), source_player.facing, slash_col, source_player.melee_finisher)
	if source_player.shadow_cloak_time > 0.0:
		dmg = int(ceil(float(dmg) * 1.5))
	if el != "":
		dmg = ElementDefs.calc_damage(dmg, el, wname)
	# V3.2 连击第 3 拳：抓起最近的丧尸摔出去（巨型丧尸、Boss 抓不动）
	if source_player.melee_finisher and source_player.equipped_melee_weapon == "":
		source_player.melee_finisher = false
		var best: Zombie = null
		var best_d := 99999.0
		for child in zombies.get_children():
			var zz := child as Zombie
			if zz and zz.can_be_grabbed():
				var ddx: float = zz.global_position.x - source_player.global_position.x
				if ddx * float(source_player.facing) > -4.0 and absf(ddx) < range_x and absf(zz.global_position.y - source_player.global_position.y) < 64.0 and absf(ddx) < best_d:
					best = zz
					best_d = absf(ddx)
		if best:
			best.get_thrown(float(source_player.facing))
			source_player.add_energy(10.0)
			return
	for child in zombies.get_children():
		if _is_alive_hostile(child):
			var z: Node2D = child as Node2D
			var dx: float = z.global_position.x - source_player.global_position.x
			var dy: float = absf(z.global_position.y - source_player.global_position.y)
			if dx * float(source_player.facing) > -8.0 and absf(dx) < range_x and dy < 72.0:
				if z is Zombie and (z as Zombie).begging:
					# 求饶丧尸：近战收服而非伤害
					_capture_zombie(z as Zombie, source_player)
				else:
					# 传入 is_melee=true，残血近战可触发求饶
					z.take_damage(dmg, true)
					if el != "":
						ElementDefs.apply_hit(el, z, source_player, wname)
				source_player.add_energy(8.0)
	for hz in get_tree().get_nodes_in_group("stage_hazards"):
		if is_instance_valid(hz) and hz is Node2D and hz.has_method("take_damage"):
			var hdx := (hz as Node2D).global_position.x - source_player.global_position.x
			var hdy := absf((hz as Node2D).global_position.y - source_player.global_position.y)
			if hdx * float(source_player.facing) > -8.0 and absf(hdx) < range_x and hdy < 72.0:
				hz.take_damage(1)
	# ---- V1.1 友军伤害：近战范围内可命中另一名存活玩家 ----
	if friendly_fire:
		var other: Player = player2 if source_player == player else player
		if not other.dead and not other.is_queued_for_deletion():
			var odx: float = other.global_position.x - source_player.global_position.x
			var ody: float = absf(other.global_position.y - source_player.global_position.y)
			if odx * float(source_player.facing) > 0.0 and absf(odx) < range_x and ody < 64.0:
				other.take_damage(dmg)


# V3.3 必杀附加属性（商店技能书）：火焰 = 全场丧尸着火，雷电 = 闪电从主角劈向每只丧尸
func apply_special_element(source_player: Player) -> void:
	var econ := get_node_or_null("/root/Economy")
	var el := String(econ.special_element) if econ != null else ""
	if el == "":
		return
	var fx := get_node_or_null("/root/Fx")
	var from := source_player.global_position + Vector2(0, -40)
	for n in get_tree().get_nodes_in_group("zombies"):
		if not _is_alive_hostile(n):
			continue
		var z := n as Node2D
		if z == null:
			continue
		if el == "fire" and z.has_method("apply_status"):
			z.apply_status("fire")
		elif el == "electric":
			if fx and fx.has_method("zap"):
				fx.zap(from, z.global_position + Vector2(0, -30))
			if "last_hit_kind" in z:
				z.last_hit_kind = "electric"
			if z.has_method("take_damage"):
				z.take_damage(3)


func _on_special_used(source_player: Player = player) -> void:
	apply_special_element(source_player)
	_run_dnf_awakening(source_player)
	summon_assist("default", source_player)


# V4.0 DNF 风格觉醒大招：特写 Cut-In + 角色专属多段斩击/冲击波/冲天光柱 + 觉醒无敌帧
func _run_dnf_awakening(source_player: Player) -> void:
	if not is_instance_valid(source_player):
		return
	var bus := get_node_or_null("/root/CombatBus") if is_inside_tree() else null
	if bus:
		bus.skill_cast.emit(source_player.player_index, source_player.character_id, "awakening", source_player.global_position, int(source_player.facing))
	var cdata: Dictionary = CharacterData.get_character(source_player.character_id)
	var title := String(cdata.get("awakening_name", "真·热血觉醒"))
	var sub := String(cdata.get("awakening_sub", "AWAKENING · ULTIMATE"))
	var col: Color = cdata.get("awakening_color", Color(1.0, 0.82, 0.18, 1.0))
	var style := String(cdata.get("awakening_style", "meteor"))
	var portrait := String(cdata.get("sprite", ""))
	var fx := get_node_or_null("/root/Fx")
	# 觉醒期间短暂无敌
	var prev_inv := source_player.invincible
	source_player.invincible = true
	if fx and fx.has_method("awakening_cutin"):
		fx.awakening_cutin(title, sub, col, portrait)
	if fx and fx.has_method("camera_punch"):
		fx.camera_punch(0.28, 0.55)
	var origin := source_player.global_position
	var dir := source_player.facing
	# 第 1 段：疾风连斩 / 斗气冲击（0.18s）
	await get_tree().create_timer(0.18).timeout
	if not is_instance_valid(self) or not is_instance_valid(source_player):
		return
	SoundKit.play("awakening_slash", 1.0, 0.08)
	if fx:
		fx.afterimage(source_player, Color(col.r, col.g, col.b, 0.75))
		for i in 4:
			var p := origin + Vector2(float(dir) * (40.0 + i * 55.0), -26.0 + randf_range(-18.0, 18.0))
			fx.slash(p, dir if i % 2 == 0 else -dir, col, true)
			if style == "tempest":
				fx.zap(origin + Vector2(0, -30), p)
			elif style == "beam":
				# 小侠：一排横着的假光线
				fx.zap(origin + Vector2(float(dir) * 14.0, -30.0), Vector2(p.x + float(dir) * 120.0, origin.y - 30.0 + randf_range(-10.0, 10.0)))
		fx.shockwave(origin + Vector2(0, 10), 110.0, col)
		fx.shake(8.0, 0.2)
	_damage_all_enemies(22, col)
	# 第 2 段：全屏乱舞 / 裂地波（0.20s 后）
	await get_tree().create_timer(0.20).timeout
	if not is_instance_valid(self) or not is_instance_valid(source_player):
		return
	SoundKit.play("awakening_slash", 1.5, 0.1)
	SoundKit.play("shockwave", 0.0, 0.08)
	if fx:
		fx.afterimage(source_player, Color(1.0, 1.0, 1.0, 0.7))
		for i in 5:
			var p := origin + Vector2(randf_range(-180.0, 220.0) * float(dir), -32.0 + randf_range(-24.0, 20.0))
			fx.slash(p, 1 if i % 2 == 0 else -1, col, true)
		if style == "quake" or style == "emperor":
			fx.shockwave(origin + Vector2(float(dir) * 90.0, 10), 150.0, col)
		fx.shake(10.0, 0.25)
	_damage_all_enemies(28, col)
	# 第 3 段：终结破空光柱 + 全屏巨爆（0.24s 后）
	await get_tree().create_timer(0.24).timeout
	if not is_instance_valid(self) or not is_instance_valid(source_player):
		return
	SoundKit.play("awakening_boom", 2.0, 0.05)
	SoundKit.vibrate(140)
	if fx:
		var fin_pos := origin + Vector2(float(dir) * 110.0, 8.0)
		fx.pillar(fin_pos, col, 86.0)
		fx.pillar(fin_pos + Vector2(-95.0, 0.0), col, 48.0)
		fx.pillar(fin_pos + Vector2(95.0, 0.0), col, 48.0)
		fx.shockwave(fin_pos, 210.0, col)
		fx.explosion(fin_pos + Vector2(0, -24), 115.0)
		fx.flash_screen(Color(col.r, col.g, col.b, 0.48), 0.28)
		fx.shake(15.0, 0.45)
		fx.hitstop(0.08)
	_damage_all_enemies(45, col)
	source_player.invincible = prev_inv


func _damage_all_enemies(dmg: int, col: Color) -> void:
	var fx := get_node_or_null("/root/Fx")
	for n in get_tree().get_nodes_in_group("zombies"):
		if _is_alive_hostile(n) and n.has_method("take_damage"):
			n.take_damage(dmg)
			if fx and is_instance_valid(n) and n is Node2D:
				fx.spark((n as Node2D).global_position + Vector2(0, -20), true, col)
			score += 5
	hud.set_score(score)


# ======================================================================
# V2.2 兄弟连携 / 救援增强 / 死亡回上街区
# ======================================================================

# 双人合体技检测：P1/P2 都存活、距离 < 60、0.3s 内双方都按了 melee、冷却就绪
func _check_combo_attack() -> void:
	if _combo_cooldown > 0.0 or game_over or level_transitioning:
		return
	if player.dead or player2.dead:
		return
	if player.global_position.distance_to(player2.global_position) >= COMBO_ATTACK_RANGE:
		return
	if absf(_p1_melee_time - _p2_melee_time) > COMBO_ATTACK_WINDOW:
		return
	_trigger_combo_attack()


# 合体技效果：双方同时前冲，对前方 150px 敌人造成 (P1.atk + P2.atk)×2 伤害
func _trigger_combo_attack() -> void:
	_combo_cooldown = COMBO_ATTACK_COOLDOWN
	player.velocity.x += player.facing * 200.0
	player2.velocity.x += player2.facing * 200.0
	player.set_expression("grin")
	player2.set_expression("grin")
	var mid: Vector2 = (player.global_position + player2.global_position) * 0.5
	var fdir := player.facing
	var p1_atk: int = maxi(player.current_melee_damage, 2)
	var p2_atk: int = maxi(player2.current_melee_damage, 2)
	var combo_mult := float(Economy.combo_damage_mult) if Economy != null and "combo_damage_mult" in Economy else 1.0
	var dmg: int = int(round((p1_atk + p2_atk) * COMBO_ATTACK_DAMAGE_MULT * combo_mult))
	for z in zombies.get_children():
		if _is_alive_hostile(z) and not (z is Zombie and (z as Zombie).begging):
			var z2 := z as Node2D
			var dx: float = z2.global_position.x - mid.x
			var dy: float = absf(z2.global_position.y - mid.y)
			if dx * float(fdir) > 0.0 and absf(dx) < COMBO_HIT_RANGE and dy < 80.0:
				z2.take_damage(dmg)
				score += 5
	hud.set_score(score)
	print("V2.2 兄弟连携触发！伤害 %d" % dmg)


# 救援加速：P2 贴近起身中的 P1（<30px）时，将其站起时间减半一次
func _apply_rescue_haste() -> void:
	if player.standing_up and not player.dead and not player2.dead:
		if not player._stand_up_hastened \
				and player.global_position.distance_to(player2.global_position) < 30.0:
			player._stand_up_timer *= 0.5
			player._stand_up_hastened = true


# 根性起身反馈
func _on_player_stood_up(p_index: int) -> void:
	print("V2.2 根性起身：P%d 凭气势站了起来！" % p_index)


# 死亡回上街区：当前关 > 1 时，延迟 2s 回到上一关并重整玩家
var _rollback_in_progress: bool = false
func _rollback_to_previous_level() -> void:
	if _rollback_in_progress:
		return
	_rollback_in_progress = true
	level_transitioning = true
	spawn_timer.stop()
	next_wave_timer.stop()
	_show_transition_banner("回到上一个街区...")
	print("V2.2 死亡回上街区：第%d关 → 第%d关" % [current_level, current_level - 1])
	await get_tree().create_timer(2.0).timeout
	if not is_instance_valid(self):
		return
	# 玩家状态重置：hp满、energy清、武器回pistol、近战清空
	player.reset()
	player2.reset()
	# reset() 会把 is_bot 置 false，需重新把 P2 设回 bot
	if bot_enabled:
		player2.setup_as_bot(player)
	_rollback_in_progress = false
	load_level(current_level - 1)


# ---- V1.1 收服结算 ----
func _capture_zombie(z: Zombie, capturer: Player) -> void:
	var unit_data: Dictionary = z.capture()
	capturer.add_assist(unit_data)
	capturer.set_expression("grin")
	score += 15
	hud.set_score(score)


# 援护召唤（V1.1 收服系统：优先消耗已收服单位，无则回退默认墨镜大个子）
func summon_assist(assist_type: String, source_player: Player = player) -> void:
	source_player.set_expression("grin")
	# 优先使用已收服的援护单位（消耗品，召唤一次用一个）
	if not source_player.assist_units.is_empty():
		var unit_data: Dictionary = source_player.assist_units.pop_front()
		_spawn_captured_assist(unit_data, source_player)
		return
	if assist_type != "default":
		return
	_spawn_default_assist(source_player)


# V1.0 默认援护：墨镜大个子从左冲入
func _spawn_default_assist(caster: Player) -> void:
	var assist := Area2D.new()
	assist.collision_layer = 0
	assist.collision_mask = 0
	var body := ColorRect.new()
	body.color = Color(0.18, 0.18, 0.24, 1)
	body.offset_left = -22.0
	body.offset_top = -86.0
	body.offset_right = 22.0
	body.offset_bottom = 0.0
	assist.add_child(body)
	# 墨镜
	var gl := ColorRect.new()
	gl.color = Color(0.0, 0.0, 0.0, 1)
	gl.position = Vector2(-16.0, -72.0)
	gl.size = Vector2(13.0, 6.0)
	assist.add_child(gl)
	var gr := ColorRect.new()
	gr.color = Color(0.0, 0.0, 0.0, 1)
	gr.position = Vector2(3.0, -72.0)
	gr.size = Vector2(13.0, 6.0)
	assist.add_child(gr)
	assist.position = Vector2(-80.0, 470.0)
	add_child(assist)
	# 伤害碰撞区
	var hit := Area2D.new()
	hit.collision_layer = 0
	hit.collision_mask = 2  # 检测丧尸（layer 2）
	var cs := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 40.0
	cs.shape = shape
	hit.add_child(cs)
	assist.add_child(hit)
	hit.body_entered.connect(func(b: Node2D) -> void:
		if _is_alive_hostile(b) and not (b is Zombie and (b as Zombie).begging):
			b.take_damage(10)
	)
	# 从左冲入，跑过屏幕后消失
	var tw := create_tween()
	tw.tween_property(assist, "position:x", 1420.0, 1.6).set_trans(Tween.TRANS_LINEAR)
	tw.tween_callback(func() -> void:
		if is_instance_valid(assist):
			assist.queue_free()
	)


# V1.1 收服援护演出：三种类型外观/速度/伤害各异
func _spawn_captured_assist(unit_data: Dictionary, caster: Player) -> void:
	var ztype: int = int(unit_data.get("type", 0))
	var dmg: int = int(unit_data.get("damage", 10))
	# 玩家在左半屏→援护从左冲入；右半屏→从右冲入
	var from_left := caster.global_position.x < 700.0
	var body_color := Color(0.55, 0.30, 0.80, 1)  # Walker 紫色不良少年
	var dur := 1.4
	var w := 44.0
	var h := 86.0
	match ztype:
		Zombie.Type.RUNNER:
			body_color = Color(0.18, 0.66, 0.44, 1)  # 绿色快速单位
			dur = 0.9
			w = 34.0
			h = 70.0
		Zombie.Type.FAT:
			body_color = Color(0.62, 0.42, 0.22, 1)  # 棕色大个子
			dur = 2.3
			w = 60.0
			h = 100.0
		_:
			body_color = Color(0.55, 0.30, 0.80, 1)
			dur = 1.4
			w = 44.0
			h = 86.0
	var assist := Area2D.new()
	assist.collision_layer = 0
	assist.collision_mask = 0
	var body := ColorRect.new()
	body.color = body_color
	body.offset_left = -w / 2.0
	body.offset_top = -h
	body.offset_right = w / 2.0
	body.offset_bottom = 0.0
	assist.add_child(body)
	var start_x := -80.0 if from_left else 1420.0
	var end_x := 1420.0 if from_left else -80.0
	assist.position = Vector2(start_x, 470.0)
	add_child(assist)
	var hit := Area2D.new()
	hit.collision_layer = 0
	hit.collision_mask = 2  # 检测丧尸（layer 2）
	var cs := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 40.0
	cs.shape = shape
	hit.add_child(cs)
	assist.add_child(hit)
	hit.body_entered.connect(func(b: Node2D) -> void:
		if _is_alive_hostile(b) and not (b is Zombie and (b as Zombie).begging):
			b.take_damage(dmg)
	)
	var tw := create_tween()
	tw.tween_property(assist, "position:x", end_x, dur).set_trans(Tween.TRANS_LINEAR)
	tw.tween_callback(func() -> void:
		if is_instance_valid(assist):
			assist.queue_free()
	)


# ---- 物品拾取结算 ----
func _scan_for_pickups(node: Node) -> void:
	if node is ItemPickup:
		_try_connect_pickup(node)
	for c in node.get_children():
		_scan_for_pickups(c)


func _on_node_added(node: Node) -> void:
	if node is ItemPickup:
		_try_connect_pickup(node)


func _try_connect_pickup(n: Node) -> void:
	if n is ItemPickup and not n.item_picked.is_connected(_on_item_picked):
		n.item_picked.connect(_on_item_picked)


func _on_item_picked(item_type: String) -> void:
	_codex_item(item_type)
	# V3.3 道具表里有的（吃的、特殊子弹、无敌星…）统一走 ItemDefs
	if ItemDefs.has_item(item_type):
		var who: Player = _get_nearest_alive_player(player.global_position)
		who.pick_item(item_type)
		if item_type == "first_aid":
			score += 10
			hud.set_score(score)
		return
	match item_type:
		"weapon_flamer", "weapon_rocket", "weapon_laser":
			var wn := item_type.substr(7)
			var pw: Player = _get_nearest_alive_player(player.global_position)
			pw.weapon_ammo[wn] = maxi(int(pw.weapon_ammo.get(wn, 0)), pw.get_weapon_max_ammo(wn))
			if not pw.gun_locked:
				pw.gun_drawn = true
			pw.switch_weapon(wn)
			pw._refresh_ammo_hud()
		"chainsaw":
			_get_nearest_alive_player(player.global_position).equip_melee_weapon("chainsaw")
		"weapon_mg":
			var pmg: Player = _get_nearest_alive_player(player.global_position)
			if not pmg.gun_locked:
				pmg.gun_drawn = true
			pmg.switch_weapon("machine_gun")
			pmg.weapon_ammo["machine_gun"] = maxi(int(pmg.weapon_ammo.get("machine_gun", 0)), pmg.get_weapon_max_ammo("machine_gun"))
			pmg._refresh_ammo_hud()
		"weapon_shotgun":
			var psg: Player = _get_nearest_alive_player(player.global_position)
			if not psg.gun_locked:
				psg.gun_drawn = true
			psg.switch_weapon("shotgun")
			psg.weapon_ammo["shotgun"] = maxi(int(psg.weapon_ammo.get("shotgun", 0)), psg.get_weapon_max_ammo("shotgun"))
			psg._refresh_ammo_hud()
		"weapon_grenade":
			player.weapon_ammo["grenade"] = int(player.weapon_ammo.get("grenade", 0)) + 3
			player._refresh_ammo_hud()
		"food_onigiri":
			player.heal(25)
		"food_noodles":
			player.heal(15)
			player.add_energy(20.0)
		"food_drink":
			player.add_buff("sports_drink", 15.0)
		"chili_rice":
			player.add_buff("chili_rice", 15.0)
		"iron_pipe":
			# V2.1：iron_pipe 现为近战武器（不再是 buff），装备到最近存活玩家
			_get_nearest_alive_player(player.global_position).equip_melee_weapon("iron_pipe")
		"tire":
			_get_nearest_alive_player(player.global_position).equip_melee_weapon("tire")
		"trash_lid":
			_get_nearest_alive_player(player.global_position).equip_melee_weapon("trash_lid")
		"armor_vest":
			player.add_buff("armor_vest", 20.0)
		"basketball", "cone", "bike":
			# V3.2 举起来，按「扔」扔出去
			_get_nearest_alive_player(player.global_position).carry(item_type)
		"ammo":
			_refill_ammo()
		"first_aid":
			# 拾取者（最近存活玩家）解除半尸化并回血 30
			var healer: Player = _get_nearest_alive_player(Vector2(920, 480))
			healer.cure_half_zombie()
			healer.heal(30)
			score += 10
			hud.set_score(score)


func _refill_ammo() -> void:
	# V2.1：pistol 为无限弹药副武器，不需要补 ammo；仅补 machine_gun/shotgun
	var target := player.current_weapon
	if target == "pistol" or target == "grenade":
		target = "machine_gun"
	var mx := player.get_weapon_max_ammo(target)
	if mx > 0 and player.current_weapon != "pistol":
		player.weapon_ammo[target] = mini(int(player.weapon_ammo.get(target, 0)) + 10, mx)
	player._refresh_ammo_hud()
	hud.set_items(player)


# ---- V1.1 半尸化状态同步 HUD ----
func _on_half_zombie_changed(active: bool, p_index: int) -> void:
	hud.set_half_zombie(active, p_index)


# ---- V1.1 动态生成急救箱（玩家走过即拾取，item_picked 由 _on_node_added 自动连接）----
func _spawn_first_aid_kit() -> void:
	var p := PICKUP_SCENE.instantiate()
	p.item_type = "first_aid"
	p.global_position = Vector2(920, 480)
	add_child(p)


func _spawn_buff_drop(pos: Vector2, buff_name: String) -> void:
	var p := PICKUP_SCENE.instantiate()
	p.item_type = buff_name
	p.position = pos - global_position
	# 丧尸常在子弹碰撞回调里死掉，那时不能直接加 Area2D，延后一帧加
	add_child.call_deferred(p)


func _on_zombie_died(z: Node2D) -> void:
	_on_champion_and_bounty_kill(z)
	kills += 1
	score += 10
	hud.set_kills(kills)
	hud.set_score(score)
	# V1.1 掉落物/能量给最近存活玩家
	var recipient: Player = _get_nearest_alive_player(z.global_position)
	# V2.1：普通丧尸不再掉 ammo，改为 50% 能量 + 50% 金币
	if randf() < 0.5:
		recipient.add_energy(15.0)
	else:
		Economy.add_coins(randi_range(5, 10))
	# V3.3 掉落表（ItemDefs.DROP_TABLE）：吃的、回气、特殊子弹、无敌星、磁铁…
	_lv_kills += 1
	GameProfile.stat_add("kills", 1)
	if GameProfile.mode == "challenge":
		_challenge_kills += 1
		if int(_rules.get("kill_target", 0)) > 0 and _challenge_kills >= int(_rules["kill_target"]):
			_challenge_end(true)
	if randf() < ItemDefs.DROP_CHANCE * _drop_mult():
		_spawn_buff_drop(z.global_position + Vector2(-12, 0), ItemDefs.roll_drop())
	# V3.1 枪回到主力：普通丧尸 5% 掉机枪/霰弹，精英/Boss 60%；另有 4% 掉手雷
	if randf() < 0.04:
		_spawn_buff_drop(z.global_position + Vector2(14, 0), "weapon_grenade")
	var gun_chance := 0.6 if (z.is_in_group("elites") or z.is_in_group("boss")) else 0.05
	if true:
		if randf() < gun_chance:
			var wt: String = "weapon_mg" if randf() < 0.5 else "weapon_shotgun"
			if z.is_in_group("elites") or z.is_in_group("boss") or randf() < 0.25:
				wt = String(ItemDefs.BIG_WEAPONS[randi() % ItemDefs.BIG_WEAPONS.size()])
			_spawn_buff_drop(z.global_position, wt)
	# ---- V1.2 金币掉落（按丧尸类型，不影响既有掉落物/buff/能量逻辑）----
	if z is Zombie:
		match z.ztype:
			Zombie.Type.WALKER:
				Economy.add_coins(randi_range(5, 10))
			Zombie.Type.RUNNER:
				Economy.add_coins(randi_range(8, 15))
			Zombie.Type.FAT:
				Economy.add_coins(randi_range(20, 40))
			Zombie.Type.DELINQUENT:
				Economy.add_coins(randi_range(10, 18))
			Zombie.Type.BOSOZOKU:
				Economy.add_coins(randi_range(15, 28))


func _on_player_died(who: Player = null) -> void:
	# ---- V1.2 死亡金钱减半（人机队友死亡不惩罚 P1 金币）----
	if who == null or not who.is_bot:
		Economy.on_player_death()
	# ---- V1.1 载具：玩家死亡时强制跳车兜底（伤害重定向理论上不会触发）----
	if player.in_vehicle and is_instance_valid(player.current_vehicle):
		player.current_vehicle.exit()
	if player2.in_vehicle and is_instance_valid(player2.current_vehicle):
		player2.current_vehicle.exit()
	# V1.1 双玩家：两人都死亡才 game over，单人死亡继续游戏
	if not player.dead and not player2.dead:
		return
	if not (player.dead and player2.dead):
		return
	if GameProfile.mode == "endless":
		_endless_end()
		return
	if GameProfile.mode == "challenge":
		_challenge_end(false)
		return
	# ---- V2.2 死亡回上街区：当前关 > 1 时回退上一关，否则保持 game over ----
	if current_level > 1:
		_rollback_to_previous_level()
		return
	game_over = true
	spawn_timer.stop()
	next_wave_timer.stop()
	# V3.4 剧情模式死了也给点经验（击倒数的一半）
	GameProfile.add_xp(player.character_id, kills / 2)
	GameProfile.stat_add("deaths", 1)
	GameProfile.stat_add("play_time", maxf(elapsed_time - _lv_start_time, 0.0))
	GameProfile.save()
	SoundKit.music("")
	SoundKit.play("game_over")
	hud.show_game_over(score, wave)


func _unhandled_input(event: InputEvent) -> void:
	if game_over and (event.is_action_pressed("restart") or event.is_action_pressed("p2_restart")):
		# V1.2 重开：清空金币/累计/永久技能（Economy 为跨场景 Autoload）
		Economy.reset()
		get_tree().reload_current_scene()
		return
	# ---- V1.2 暂停时冻结快捷键（商店/跳关等），暂停菜单自身处理 ESC/R ----
	if is_paused:
		return
	# ---- V1.2 ESC 暂停/继续（桌面端；移动端用触屏 BtnPause）----
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE and not game_over and not Economy.shop_open:
		toggle_pause()
		return
	# ---- V1.2 B 键开关黑市商店（游戏未结束且商店未开时响应；打开后由商店自身在暂停中处理 B 关闭）----
	if not game_over and not Economy.shop_open:
		if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_B:
			_toggle_shop()
	# ---- V1.2 关卡选择（仅调试包 & 剧情/剧情包模式有效，防止续章/挑战/发布包越界跳关）----
	if OS.is_debug_build() and GameProfile.mode in ["story", "pack"] and not game_over and not level_transitioning:
		if event is InputEventKey and event.pressed and not event.echo:
			var lv_num := 0
			match event.keycode:
				KEY_1: lv_num = 1
				KEY_2: lv_num = 2
				KEY_3: lv_num = 3
				KEY_4: lv_num = 4
				KEY_5: lv_num = 5
			if lv_num > 0 and not LevelConfig.get_level(lv_num).is_empty():
				load_level(lv_num)


# ---- V1.2 黑市商店开关 ----
func _toggle_shop() -> void:
	if game_over or shop == null:
		return
	if Economy.shop_open:
		shop.close()
	else:
		shop.open()


# ---- V1.2 暂停菜单开关（桌面 ESC / 触屏 BtnPause / 菜单按钮共用）----
func toggle_pause() -> void:
	is_paused = not is_paused
	get_tree().paused = is_paused
	if is_paused:
		if pause_menu == null or not is_instance_valid(pause_menu):
			var pm_inst: CanvasLayer = PAUSE_MENU_SCENE.instantiate()
			pm_inst.name = "PauseMenu"
			add_child(pm_inst)
			pause_menu = pm_inst
		pause_menu.open()
	else:
		if pause_menu and is_instance_valid(pause_menu):
			pause_menu.close()


# ---- V1.2 重新开始（暂停菜单"重新开始"复用；含 Economy.reset）----
func _restart_game() -> void:
	is_paused = false
	get_tree().paused = false
	Economy.reset()
	get_tree().reload_current_scene()


# ---- V1.4 人机队友开关回调（保留供调试/未来扩展；2P 始终为 AI）----
func set_bot_enabled(enabled: bool) -> void:
	bot_enabled = enabled
	var p2_node := get_node_or_null("Player2")
	if p2_node == null:
		return
	if enabled and p2_node.has_method("setup_as_bot"):
		p2_node.setup_as_bot(player)
	elif not enabled:
		p2_node.set("is_bot", false)


# ---- V1.3 首关 Boss 生成（独立函数，不改既有波次/经济/双人/暂停逻辑）----
const BOSS_SCENE := preload("res://scenes/boss.tscn")

func _scale_special_enemy(node: Node, is_boss: bool) -> void:
	if node == null or not is_instance_valid(node):
		return
	var hp_mult := GameProfile.diff("hp") * GameProfile.ng_hp_mult()
	if is_boss:
		if GameProfile.mode == "pack":
			hp_mult *= 1.20
		if GameProfile.mode == "endless":
			hp_mult *= 1.0 + float(maxi(wave - 10, 0)) * 0.025
	else:
		hp_mult *= 1.0 + float(maxi(current_level - 1, 0)) * 0.25
		if GameProfile.mode == "pack":
			hp_mult *= 1.25
		if GameProfile.mode == "endless":
			hp_mult *= 1.0 + float(maxi(wave - 5, 0)) * 0.03
	if "max_hp" in node and "hp" in node:
		var scaled_hp := maxi(1, int(round(float(node.get("max_hp")) * hp_mult)))
		node.set("max_hp", scaled_hp)
		node.set("hp", scaled_hp)
	if "speed" in node:
		node.set("speed", float(node.get("speed")) * GameProfile.diff("speed"))


func spawn_boss(pos: Vector2, boss_id: String = "street_boss") -> Node:
	var boss := BOSS_SCENE.instantiate() as Node
	# V2.0：在 add_child 前设置 export 值（_ready 在 add_child 时执行）
	boss.boss_id = boss_id
	boss.global_position = pos
	GameProfile.codex_add("bosses", boss_id)
	zombies.add_child(boss)
	if boss.has_method("setup"):
		boss.setup(player)
	_scale_special_enemy(boss, true)
	# 信号连接：血量/阶段 → HUD，死亡 → 隐藏血条
	if boss.has_signal("hp_changed"):
		boss.hp_changed.connect(func(cur: int, mx: int) -> void:
			if is_instance_valid(boss):
				hud.set_boss_hp(cur, mx, boss.get_current_phase()))
	if boss.has_signal("phase_changed"):
		boss.phase_changed.connect(func(ph: int) -> void:
			if is_instance_valid(boss):
				hud.set_boss_hp(boss.hp, boss.max_hp, ph))
	if boss.has_signal("died"):
		boss.died.connect(func(_b: Node2D) -> void:
			hud.hide_boss_bar()
			kills += 1
			_lv_kills += 1
			score += 200
			hud.set_kills(kills)
			hud.set_score(score)
			GameProfile.stat_add("kills", 1)
			_on_champion_and_bounty_kill(_b)
			var base_reward := 180.0 if boss_id == "final_boss" else 120.0
			Economy.add_coins(int(round(base_reward * GameProfile.diff("coin") * GameProfile.ng_reward_mult())))
			# V3.3：Boss 必掉一件大武器 + 便当
			_spawn_buff_drop(_b.global_position, String(ItemDefs.BIG_WEAPONS[randi() % ItemDefs.BIG_WEAPONS.size()]))
			_spawn_buff_drop(_b.global_position + Vector2(24, 0), "food_bento"))
	# V2.0：HUD 血条名称从 Boss 定义读取（不再写死）
	var boss_def: Dictionary = EnemyDefs.get_boss_def(boss_id)
	# V2.4：有 display_name（如「黒雷夜鸦啼ヨゾラ」）优先显示
	var boss_name: String = String(boss_def.get("display_name", boss_def.get("name", boss_id)))
	var boss_max_hp: int = int(boss.max_hp) if "max_hp" in boss else int(boss_def.get("hp", 400))
	hud.show_boss_bar(boss_name, boss_max_hp)
	var bus := get_node_or_null("/root/CombatBus")
	if bus:
		bus.boss_enter.emit(boss_id, boss_name)
	return boss


# ---- V1.3 精英怪生成（独立函数，不改既有波次/经济/双人/暂停逻辑）----
# elite_id: "bosozoku_leader"（暴走族干部）/ "zombie_butcher"（丧尸屠夫）
func spawn_elite(elite_id: String, pos: Vector2) -> Node:
	var e: Node = ELITE_SCENE.instantiate()
	e.elite_id = elite_id
	e.global_position = pos
	GameProfile.codex_add("bosses", elite_id)
	zombies.add_child(e)
	# 追踪目标：最近存活玩家
	e.setup(_get_nearest_alive_player(pos))
	_scale_special_enemy(e, false)
	# 死亡结算（独立 lambda，不新增命名函数；精英给更高击杀分）
	if e.has_signal("died"):
		e.died.connect(func(_eb: Node2D) -> void:
			kills += 1
			_lv_kills += 1
			score += 50
			hud.set_kills(kills)
			hud.set_score(score)
			GameProfile.stat_add("kills", 1)
			_on_champion_and_bounty_kill(_eb)
			if GameProfile.mode == "challenge":
				_challenge_kills += 1
				if int(_rules.get("kill_target", 0)) > 0 and _challenge_kills >= int(_rules["kill_target"]):
					_challenge_end(true)
			Economy.add_coins(int(round(float(randi_range(35, 55)) * GameProfile.diff("coin") * GameProfile.ng_reward_mult())))
			# V3.3：精英 70% 掉一件大武器，另掉一样道具
			if randf() < 0.7:
				_spawn_buff_drop(_eb.global_position, String(ItemDefs.BIG_WEAPONS[randi() % ItemDefs.BIG_WEAPONS.size()]))
			_spawn_buff_drop(_eb.global_position + Vector2(24, 0), ItemDefs.roll_drop()))
	return e



# ======================= V3.4 成长和反复玩 =======================
# 每关统计（结算页用）
var _lv_start_time := 0.0
var _lv_kills := 0
var _rules: Dictionary = {}
var _challenge_time := 0.0
var _challenge_kills := 0
var _mode_ended := false


# V3.5 本关背景音乐：关卡表里的 bgm，无尽模式用 endless
func _play_level_music() -> void:
	if GameProfile.mode == "endless":
		SoundKit.music("endless")
		return
	SoundKit.music(String(LevelConfig.get_level(current_level).get("bgm", "street")))


func _reset_level_stats() -> void:
	_lv_start_time = elapsed_time
	_lv_kills = 0
	for p in [player, player2]:
		if is_instance_valid(p):
			p.hits_taken = 0
			p.second_wind_used = false
	var fx := get_node_or_null("/root/Fx")
	if fx and "best_combo" in fx:
		fx.best_combo = 0


func _drop_mult() -> float:
	var m := GameProfile.diff("drop")
	if player.has_passive("lucky"):
		m *= 1.3
	return m


func _codex_item(item_type: String) -> void:
	var w := ""
	if item_type.begins_with("weapon_"):
		w = item_type.substr(7)
		if w == "mg":
			w = "machine_gun"
	elif item_type in ["chainsaw", "iron_pipe", "tire", "trash_lid"]:
		w = item_type
	if w != "":
		GameProfile.codex_add("weapons", w)
	elif ItemDefs.has_item(item_type):
		GameProfile.codex_add("items", item_type)


# 波次来源：剧情 = 关卡表；无尽 / 挑战 = ModeDefs 生成
func _wave_cfg(w_index: int) -> Dictionary:
	match GameProfile.mode:
		"endless":
			return ModeDefs.endless_wave(w_index + 1)
		"challenge":
			var wc := ModeDefs.endless_wave(int(_rules.get("start_wave", 1)) + w_index)
			wc.erase("boss_id")
			wc.erase("elite_id")
			if _rules.has("interval"):
				wc["interval"] = float(_rules["interval"])
			return wc
	return LevelConfig.get_wave_config(current_level, w_index)


func _total_waves() -> int:
	match GameProfile.mode:
		"endless":
			return 1000000
		"challenge":
			return int(_rules.get("waves", 1000000))
	return LevelConfig.get_total_waves(current_level)


# 开局：无尽 / 挑战不播剧情，直接换场地开打
func _start_mode() -> void:
	var idx := 1
	var title := ""
	if GameProfile.mode == "endless":
		idx = 1 + randi() % 5
		title = "无尽模式  最高纪录：第 %d 波" % GameProfile.best_wave()
	else:
		var cd := ModeDefs.get_challenge(GameProfile.challenge_id)
		if cd.is_empty():
			GameProfile.mode = "story"
			_begin_first_level()
			return
		_rules = cd.get("rules", {})
		idx = int(cd.get("level", 1))
		title = "挑战：" + String(cd.get("name", ""))
		if bool(_rules.get("no_gun", false)):
			for pg in [player, player2]:
				if is_instance_valid(pg):
					pg.gun_locked = true
					pg.gun_drawn = false
					pg.weapon_changed.emit("fist")
		if bool(_rules.get("fail_on_hit", false)):
			player.got_hit.connect(func(_d: int) -> void: _challenge_end(false))
	load_level(idx, false)
	if GameProfile.mode == "challenge":
		var wn := String(ModeDefs.get_challenge(GameProfile.challenge_id).get("weather", ""))
		if wn != "" and weather:
			weather.set_weather(wn)
		var cd2 := ModeDefs.get_challenge(GameProfile.challenge_id)
		var fx := get_node_or_null("/root/Fx")
		if fx and fx.has_method("banner"):
			fx.banner(String(cd2.get("name", "")), String(cd2.get("desc", "")), Color(1.0, 0.75, 0.2))
	_show_transition_banner(title)
	_update_mode_label()


func _on_mode_wave_start() -> void:
	if GameProfile.mode == "endless":
		if wave > 1 and (wave - 1) % 5 == 0 and weather:
			weather.set_weather(ModeDefs.endless_weather(wave))
		if wave > 1:
			_show_transition_banner("第 %d 波" % wave)
	_update_mode_label()


func _update_mode_label() -> void:
	if not hud.has_method("set_mode_text"):
		return
	match GameProfile.mode:
		"endless":
			hud.set_mode_text("无尽 第 %d 波   纪录 %d" % [maxi(wave, 1), GameProfile.best_wave()])
		"challenge":
			var cd := ModeDefs.get_challenge(GameProfile.challenge_id)
			var t := String(cd.get("name", ""))
			if _rules.has("time_limit"):
				t += "   剩 %d 秒" % int(ceil(maxf(float(_rules["time_limit"]) - _challenge_time, 0.0)))
			if int(_rules.get("kill_target", 0)) > 0:
				t += "   击倒 %d/%d" % [_challenge_kills, int(_rules["kill_target"])]
			if _rules.has("waves"):
				t += "   第 %d/%d 波" % [clampi(wave, 1, int(_rules["waves"])), int(_rules["waves"])]
			hud.set_mode_text(t)
		"tutorial":
			hud.set_mode_text("第 0 关 · 新手教学")
		"pack":
			var pinfo := PackLoader.get_pack_info(GameProfile.pack_id)
			hud.set_mode_text("剧情包 · %s" % String(pinfo.get("name", GameProfile.pack_id)))
		_:
			hud.set_mode_text("")


var _mode_label_t := 0.0


func _tick_challenge(delta: float) -> void:
	if _mode_ended or level_transitioning:
		return
	if bool(_rules.get("inf_grenades", false)):
		for p in [player, player2]:
			if is_instance_valid(p) and int(p.weapon_ammo.get("grenade", 0)) < 9:
				p.weapon_ammo["grenade"] = 9
				p._refresh_ammo_hud()
	if _rules.has("time_limit"):
		_challenge_time += delta
		if _challenge_time >= float(_rules["time_limit"]):
			_challenge_end(bool(_rules.get("survive", false)))
			return
	_mode_label_t -= delta
	if _mode_label_t <= 0.0:
		_mode_label_t = 0.25
		_update_mode_label()


func _stop_fighting() -> void:
	game_over = true
	spawn_timer.stop()
	next_wave_timer.stop()


func _result_rows() -> Array:
	var fx := get_node_or_null("/root/Fx")
	var combo := int(fx.best_combo) if fx and "best_combo" in fx else 0
	return [
		["用时", ResultPanel.fmt_time(elapsed_time - _lv_start_time)],
		["击倒", str(_lv_kills)],
		["最高连击", str(combo)],
		["挨打", "%d 次" % player.hits_taken],
		["难度", String(GameProfile.DIFFICULTIES[GameProfile.difficulty()]["name"])],
	]


# 给经验，返回结算页要显示的几行字（升级 / 新被动）
func _grant_xp(amount: int) -> Array:
	var lines: Array = []
	var up := GameProfile.add_xp(player.character_id, amount)
	var cname := String(CharacterData.get_character(player.character_id).get("name", "")) if has_node("/root/CharacterData") else ""
	if int(up["to"]) > int(up["from"]):
		lines.append("%s 升到 %d 级！血和攻击都变强了" % [cname, int(up["to"])])
		# 升级当场生效（顺便回满血）
		player.apply_character(player.character_id)
	for ps in up["passives"]:
		lines.append("解锁被动「%s」：%s" % [ps["name"], ps["desc"]])
	return lines


func _show_level_result() -> void:
	var fx := get_node_or_null("/root/Fx")
	var combo := int(fx.best_combo) if fx and "best_combo" in fx else 0
	var t := elapsed_time - _lv_start_time
	var par := 40.0 + 14.0 * float(LevelConfig.get_total_waves(current_level))
	var r := GameProfile.calc_rank(t, _lv_kills, combo, player.hits_taken, par)
	var rank := String(r["rank"])
	var reward_mult := GameProfile.ng_reward_mult()
	var coins := int(round(float(GameProfile.RANK_COINS[rank]) * GameProfile.diff("coin") * reward_mult))
	var xp := int(round(float(int(GameProfile.RANK_XP[rank]) + _lv_kills) * reward_mult))
	Economy.add_coins(coins)
	GameProfile.record_rank(current_level, rank, GameProfile.pack_id if GameProfile.mode == "pack" else "")
	GameProfile.stat_add("clears", 1)
	GameProfile.stat_add("play_time", maxf(t, 0.0))
	if GameProfile.difficulty() == "hell":
		GameProfile.stat_add("hell_clears", 1)
	GameProfile.stat_max("best_combo", combo)
	var lines: Array = ["+%d 金币    +%d 经验" % [coins, xp]]
	lines.append_array(_grant_xp(xp))
	GameProfile.save()
	var rp := ResultPanel.new()
	add_child(rp)
	rp.open({"title": "第%d关 通过！" % current_level, "rows": _result_rows(), "rank": rank, "lines": lines, "buttons": [["继续", "next"]]})
	await rp.closed


func _endless_end() -> void:
	if _mode_ended:
		return
	_mode_ended = true
	_stop_fighting()
	var reached := maxi(wave, 1)
	var new_best := GameProfile.record_wave(reached)
	var coins := int(round(float(reached * 20) * GameProfile.diff("coin")))
	Economy.add_coins(coins)
	var xp := reached * 10 + _lv_kills / 2
	var fx := get_node_or_null("/root/Fx")
	GameProfile.stat_max("best_combo", int(fx.best_combo) if fx and "best_combo" in fx else 0)
	GameProfile.stat_add("play_time", maxf(elapsed_time - _lv_start_time, 0.0))
	var lines: Array = ["新纪录！" if new_best else "最高纪录：第 %d 波" % GameProfile.best_wave(), "+%d 金币    +%d 经验" % [coins, xp]]
	lines.append_array(_grant_xp(xp))
	GameProfile.save()
	var rows: Array = [["撑到", "第 %d 波" % reached]]
	rows.append_array(_result_rows())
	await get_tree().create_timer(1.2).timeout
	_open_mode_result("无尽模式 结束", rows, "", lines, "game_over")


func _challenge_end(win: bool) -> void:
	if _mode_ended:
		return
	_mode_ended = true
	_stop_fighting()
	var cd := ModeDefs.get_challenge(GameProfile.challenge_id)
	var lines: Array = []
	if win:
		var first := GameProfile.clear_challenge(GameProfile.challenge_id)
		var reward := int(cd.get("reward", 500)) if first else int(cd.get("reward", 500)) / 5
		Economy.add_coins(reward)
		lines.append(("第一次通过！" if first else "再次通过") + "  +%d 金币" % reward)
		lines.append_array(_grant_xp(60 + _lv_kills / 2))
	else:
		lines.append("差一点！再来一次")
	GameProfile.stat_add("play_time", maxf(elapsed_time - _lv_start_time, 0.0))
	GameProfile.save()
	var rows: Array = [["挑战", String(cd.get("name", ""))], ["结果", "成功" if win else "失败"]]
	rows.append_array(_result_rows().slice(0, 3))
	await get_tree().create_timer(0.8).timeout
	_open_mode_result("挑战成功！" if win else "挑战失败", rows, "S" if win and player.hits_taken == 0 else "", lines, "level_clear" if win else "game_over")


func _open_mode_result(title: String, rows: Array, rank: String, lines: Array, snd: String = "level_clear") -> void:
	if not is_instance_valid(self):
		return
	SoundKit.music("")
	var rp := ResultPanel.new()
	add_child(rp)
	rp.open({"title": title, "rows": rows, "rank": rank, "lines": lines, "sound": snd, "buttons": [["再来一次", "retry"], ["回标题", "title"]]})
	var choice: String = await rp.closed
	if choice == "retry":
		_restart_game()
	else:
		go_to_title()


func go_to_title() -> void:
	get_tree().paused = false
	Economy.reset()
	PackLoader.clear_active_pack()
	GameProfile.mode = "story"
	var fx := get_node_or_null("/root/Fx")
	if fx and fx.has_method("change_scene"):
		fx.change_scene("res://scenes/title.tscn")
	else:
		get_tree().change_scene_to_file("res://scenes/title.tscn")


# ---- V4.0 新手教学关（第 0 关，路线图 6.1）----
var _tutorial: TutorialController = null


func _start_tutorial() -> void:
	current_level = 1
	wave = 0
	alive_needed = 0
	spawn_timer.stop()
	next_wave_timer.stop()
	if weather:
		weather.set_weather("clear")
	_play_level_music()
	_update_mode_label()
	if is_instance_valid(player2):
		player2.visible = false
		player2.set_physics_process(false)
		player2.set_process(false)
	player.global_position = Vector2(360.0, GROUND_Y - 30.0)
	player.gun_drawn = true
	player.weapon_ammo["grenade"] = maxi(int(player.weapon_ammo.get("grenade", 0)), 3)
	if player.has_method("_refresh_ammo_hud"):
		player._refresh_ammo_hud()
	_tutorial = TutorialController.new()
	add_child(_tutorial)
	_tutorial.attach(self, player)
	_tutorial.tutorial_finished.connect(_on_tutorial_finished)


func spawn_tutorial_throwable(x: float) -> void:
	var px := clampf(x, float(WORLD_LEFT) + 80.0, float(WORLD_RIGHT) - 80.0)
	_spawn_buff_drop(Vector2(px, GROUND_Y - 34.0), "basketball")


func spawn_tutorial_dummies(count: int) -> void:
	for i in count:
		var sx := clampf(player.global_position.x + 220.0 + float(i) * 90.0, float(WORLD_LEFT) + 80.0, float(WORLD_RIGHT) - 80.0)
		var z := _make_zombie(Zombie.Type.WALKER, "walk", Vector2(sx, GROUND_Y - 30.0))
		if is_instance_valid(z):
			z.global_position = Vector2(sx, GROUND_Y - 30.0)


func _on_tutorial_finished(completed: bool) -> void:
	if not is_instance_valid(self):
		return
	var rp := ResultPanel.new()
	add_child(rp)
	rp.open({
		"title": "新手教学完成！" if completed else "已跳过新手教学",
		"rows": [["进度", "7 / 7 全部掌握" if completed else "已跳过"]],
		"rank": "S" if completed else "B",
		"lines": ["随时可在标题页再次进入新手教学"],
		"buttons": [["开始第 1 关", "story"], ["回标题", "title"]],
	})
	var act: String = await rp.closed
	if not is_instance_valid(self):
		return
	get_tree().paused = false
	Economy.reset()
	if act == "story":
		GameProfile.mode = "story"
		get_tree().change_scene_to_file("res://scenes/main.tscn")
	else:
		get_tree().change_scene_to_file("res://scenes/title.tscn")


# ---- V4.0 丧尸渐进耐打度 + 冠军怪战利品 + 每局动态悬赏任务（拒绝流水线通关）----
var bounty_id: String = ""
var bounty_title: String = ""
var bounty_target: int = 0
var bounty_progress: int = 0
var bounty_done: bool = false


func _zombie_toughness_mult() -> float:
	if GameProfile.mode == "tutorial":
		return 1.0
	var lv_bonus := 1.0 + float(maxi(current_level - 1, 0)) * 0.35
	var w_bonus := 1.0 + float(maxi(wave - 1, 0)) * 0.08
	var pack_bonus := 1.30 if GameProfile.mode == "pack" else 1.0
	return 2.0 * lv_bonus * w_bonus * pack_bonus * GameProfile.ng_hp_mult()


func _init_run_bounty() -> void:
	bounty_done = false
	bounty_progress = 0
	if GameProfile.mode == "tutorial":
		bounty_id = ""
		bounty_title = ""
		return
	var pool := [
		["kills", "街头清道夫：击倒 25 只丧尸", 25],
		["champions", "赏金猎人：击倒 2 只冠军词缀怪", 2],
		["air_or_combo", "热血格斗家：达成 18 连击", 18],
	]
	var pick: Array = pool[randi() % pool.size()]
	bounty_id = String(pick[0])
	bounty_title = String(pick[1])
	bounty_target = int(pick[2])
	if hud and hud.has_method("set_bounty_text"):
		hud.set_bounty_text("悬赏：%s (0/%d)" % [bounty_title, bounty_target])


func _on_champion_and_bounty_kill(z: Node2D) -> void:
	if not is_instance_valid(z):
		return
	var is_champ := ("champion_affix" in z and String(z.champion_affix) != "")
	if is_champ:
		var af := String(z.champion_affix)
		var bonus_coins := int(round((80.0 if af == "golden" else 30.0) * GameProfile.ng_reward_mult()))
		Economy.add_coins(bonus_coins)
		var fx := get_node_or_null("/root/Fx")
		if fx:
			fx.text(z.global_position + Vector2(0, -78), "+%d 金币 冠军战利品!" % bonus_coins, Color(1.0, 0.88, 0.2))
		var drop_id := "dragon_pill" if af == "golden" else ItemDefs.roll_drop()
		_spawn_buff_drop(z.global_position, drop_id)
	if bounty_done or bounty_id == "":
		return
	if bounty_id == "kills":
		bounty_progress += 1
	elif bounty_id == "champions" and is_champ:
		bounty_progress += 1
	elif bounty_id == "air_or_combo":
		var fx2 := get_node_or_null("/root/Fx")
		if fx2 and "best_combo" in fx2:
			bounty_progress = maxi(bounty_progress, int(fx2.best_combo))
	if bounty_progress >= bounty_target:
		bounty_done = true
		var reward := int(round(150.0 * GameProfile.ng_reward_mult()))
		Economy.add_coins(reward)
		player.add_energy(100.0)
		SoundKit.play("rank_s", 0.0)
		var fx3 := get_node_or_null("/root/Fx")
		if fx3 and fx3.has_method("banner"):
			fx3.banner("悬赏达成！", "+%d 金币 · 觉醒能量回满！" % reward, Color(1.0, 0.85, 0.2))
		if hud and hud.has_method("set_bounty_text"):
			hud.set_bounty_text("悬赏完成 ✓")
	elif hud and hud.has_method("set_bounty_text"):
		hud.set_bounty_text("悬赏：%s (%d/%d)" % [bounty_title, bounty_progress, bounty_target])
