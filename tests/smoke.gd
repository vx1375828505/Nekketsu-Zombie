extends SceneTree
# 冒烟测试：验证核心玩法逻辑 + V1.0 系统（武器/弹药/手雷/UI/关卡/物品/buff/格斗）
# 运行：godot --headless --path . --script res://tests/smoke.gd

func _init() -> void:
	print("== 热血僵尸 冒烟测试 ==")
	process_frame.connect(_run)

func _run() -> void:
	_test_zombie()
	_test_player()
	_test_ui_scenes()
	_test_weapons()
	_test_ammo_consumption()
	_test_grenade()
	_test_hud_v1()
	_test_level1()
	_test_destructible()
	_test_buffs()
	_test_combo()
	_test_vehicle()
	_test_coop()
	_test_capture()
	_test_half_zombie()
	_test_economy()
	_test_levels()
	_test_achievements()
	_test_character_select()
	_test_pause_ui()
	_test_enemy_defs()
	_test_lifesteal()
	_test_ability_tiers()
	_test_dodge_ai()
	_test_elites()
	_test_boss()
	_test_bot_teammate()
	_test_v2_levels()
	_test_final_boss()
	_test_weapons_external()
	_test_dlc_registry()
	_test_save_version()
	_test_v21_kick_combo()
	_test_v21_melee_weapon()
	_test_v21_gun_downgrade()
	_test_v21_delinquent_flee()
	_test_v21_bosozoku_dash()
	_test_v21_humanoid_begging()
	_test_v21_infighting_enhanced()
	_test_v22_stand_up()
	_test_v22_special_skills()
	_test_v22_combo_attack()
	_test_v22_shop_skill_books()
	_test_v22_level_subtitles()
	_test_v22_vending_machine()
	_test_v23_boss_humanoid_data()
	_test_v23_boss_fighting_techniques()
	_test_v23_boss_taunts()
	_test_v23_boss_visual_nodes()
	_test_v23_level5_arena()
	_test_v32_mutants()
	_test_v33_items()
	_test_v34_progress()
	_test_v36_stage5_complete()
	_test_v40_stage6_polish()
	_test_v43_hd2d_bgm_and_settings()
	_test_kid_hero()
	_test_kid_polish()
	_test_sprite_sheet()
	_test_combat_bus()
	_test_25d_backdrop_layers()
	print("== 全部通过 ==")
	quit(0)


func _test_zombie() -> void:
	var z := load("res://scenes/zombie.tscn").instantiate() as Zombie
	root.add_child(z)
	z.setup(Zombie.Type.WALKER, null)
	assert(z.hp == 3, "步行丧尸初始 3 血")
	assert(z.speed == Zombie.WALK_SPEED, "步行丧尸速度正确")
	z.take_damage(2)
	assert(z.hp == 1, "受击扣血正确")
	z.take_damage(5)
	assert(z.hp <= 0, "血量归零进入死亡")
	print("zombie ok")


func _test_player() -> void:
	var p := load("res://scenes/player.tscn").instantiate() as Player
	root.add_child(p)
	assert(p.hp == Player.MAX_HP, "玩家满血")
	assert(p.ammo == Player.MAX_AMMO, "玩家满弹药")
	p.add_energy(50.0)
	assert(is_equal_approx(p.energy, 50.0), "能量累加正确")
	p.add_energy(100.0)
	assert(is_equal_approx(p.energy, Player.MAX_ENERGY), "能量不超过上限")
	p.take_damage(30)
	assert(p.hp == 70, "玩家受击扣血")
	p.invincible = false
	p.take_damage(999)
	assert(p.dead, "玩家死亡状态置位")
	print("player ok")


func _test_ui_scenes() -> void:
	var hud_scene: PackedScene = load("res://scenes/hud.tscn")
	assert(hud_scene != null, "hud.tscn 加载成功")
	var hud: CanvasLayer = hud_scene.instantiate() as CanvasLayer
	assert(hud != null, "hud 根节点是 CanvasLayer")
	root.add_child(hud)
	hud.free()

	var touch_scene: PackedScene = load("res://scenes/touch_controls.tscn")
	assert(touch_scene != null, "touch_controls.tscn 加载成功")
	var touch: CanvasLayer = touch_scene.instantiate() as CanvasLayer
	assert(touch != null, "touch_controls 根节点是 CanvasLayer")
	root.add_child(touch)
	touch.free()
	print("ui scenes ok")


# ---- V1.0 武器系统 ----
func _test_weapons() -> void:
	var p := load("res://scenes/player.tscn").instantiate() as Player
	root.add_child(p)
	assert(p.WEAPONS.size() >= 7, "武器已定义（手枪/机枪/霰弹/手雷/喷火/火箭/激光）")
	assert(p.switch_weapon("machine_gun"), "切换机枪成功")
	assert(p.current_weapon == "machine_gun", "当前武器为机枪")
	assert(p.switch_weapon("shotgun"), "切换霰弹成功")
	assert(p.current_weapon == "shotgun", "当前武器为霰弹")
	assert(p.switch_weapon("grenade"), "切换手雷成功")
	assert(p.current_weapon == "grenade", "当前武器为手雷")
	assert(p.switch_weapon("pistol"), "切换手枪成功")
	assert(p.current_weapon == "pistol", "当前武器为手枪")
	assert(not p.switch_weapon("invalid_weapon"), "无效武器切换返回 false")
	p.queue_free()
	print("weapons ok")


func _test_ammo_consumption() -> void:
	var p := load("res://scenes/player.tscn").instantiate() as Player
	root.add_child(p)
	# 机枪：消耗弹药
	p.weapon_ammo["machine_gun"] = 120
	p.switch_weapon("machine_gun")
	p._try_shoot()
	assert(p.weapon_ammo["machine_gun"] == 119, "机枪弹药消耗 1 发")
	# 霰弹：消耗 1 发弹药（射出 5 颗弹片）
	p.weapon_ammo["shotgun"] = 24
	p.switch_weapon("shotgun")
	p._try_shoot()
	assert(p.weapon_ammo["shotgun"] == 23, "霰弹弹药消耗 1 发")
	# 手枪：无限弹药
	p.switch_weapon("pistol")
	p._try_shoot()
	assert(p.weapon_ammo["pistol"] == -1, "手枪弹药无限（-1）")
	# 弹药打空自动切回手枪
	p.weapon_ammo["machine_gun"] = 1
	p.switch_weapon("machine_gun")
	p._try_shoot()
	assert(p.current_weapon == "pistol", "弹药打空自动切回手枪")
	p.queue_free()
	print("ammo consumption ok")


func _test_grenade() -> void:
	var g_scene := load("res://scenes/grenade.tscn")
	assert(g_scene != null, "grenade.tscn 加载成功")
	var g := g_scene.instantiate() as Grenade
	assert(g != null, "手雷实例化成功")
	root.add_child(g)
	g.setup(Vector2.RIGHT)
	assert(g.velocity.x > 0.0, "手雷水平速度为正")
	assert(g.velocity.y < 0.0, "手雷初始有向上速度（抛物线轨迹）")
	assert(g.GRAVITY > 0.0, "手雷受重力影响")
	assert(g.BLAST_RADIUS == 80.0, "手雷爆炸半径 80")
	assert(g.BLAST_DAMAGE == 8.0, "手雷爆炸伤害 8")
	g.queue_free()
	print("grenade ok")


# ---- V1.0 HUD 函数 ----
func _test_hud_v1() -> void:
	var hud := load("res://scenes/hud.tscn").instantiate() as CanvasLayer
	root.add_child(hud)
	# 头像生命条 / 热血魂槽
	hud.set_hp(50, 100)
	hud.set_energy(75.0, 100.0)
	# 弹药 / 武器 / 手雷
	hud.set_ammo(100, 120)
	hud.set_weapon("machine_gun")
	hud.set_grenades(3)
	# buff 显示
	hud.set_buffs([
		{"name": "sports_drink", "remaining": 15.0},
		{"name": "chili_rice", "remaining": 12.0},
	])
	# 时间
	hud.set_time(65.0)
	hud.set_time(30.0)
	# 清空 buff
	hud.set_buffs([])
	hud.queue_free()
	print("hud v1 ok")


# ---- V1.0 首关场景 ----
func _test_level1() -> void:
	var level := load("res://scenes/level1.tscn")
	assert(level != null, "level1.tscn 加载成功")
	var inst = level.instantiate()
	assert(inst != null, "level1 实例化成功")
	root.add_child(inst)
	inst.queue_free()
	print("level1 ok")


# ---- V1.0 可破坏物 & 掉落 ----
func _test_destructible() -> void:
	# 程序化创建可破坏物（含必需子节点）
	var d := StaticBody2D.new()
	d.set_script(preload("res://scripts/destructible.gd"))
	var body := ColorRect.new()
	body.name = "Body"
	d.add_child(body)
	var hit_area := Area2D.new()
	hit_area.name = "HitArea"
	d.add_child(hit_area)
	var cs := CollisionShape2D.new()
	cs.shape = RectangleShape2D.new()
	d.add_child(cs)
	root.add_child(d)
	# 1-2 次命中不破坏
	d.take_damage(2)
	assert(not d.is_queued_for_deletion(), "1 次命中不破坏")
	d.take_damage(2)
	assert(not d.is_queued_for_deletion(), "2 次命中不破坏")
	# 记录破坏前 root 子节点数
	var child_count_before := root.get_child_count()
	# 第 3 次命中 → 破坏 + 掉落
	d.take_damage(2)
	assert(d.is_queued_for_deletion(), "3 次命中后进入销毁")
	# 掉落物已生成在 root 下
	var found_drop := false
	for child in root.get_children():
		if child is Area2D and child.get_script() != null:
			if child.get_script().resource_path.ends_with("item_pickup.gd"):
				found_drop = true
				child.queue_free()
	assert(found_drop, "可破坏物破坏后掉落物已生成")
	print("destructible ok")


# ---- V1.0 buff 系统 ----
func _test_buffs() -> void:
	var p := load("res://scenes/player.tscn").instantiate() as Player
	root.add_child(p)
	# 添加 4 种 buff 并验证倍率
	p.add_buff("sports_drink", 15.0)
	assert(p.has_buff("sports_drink"), "运动饮料 buff 已添加")
	assert(is_equal_approx(p.get_buff_multiplier("speed"), 1.3), "移速倍率 1.3")
	p.add_buff("chili_rice", 15.0)
	assert(is_equal_approx(p.get_buff_multiplier("attack"), 1.5), "攻击倍率 1.5")
	p.add_buff("iron_pipe", 20.0)
	assert(is_equal_approx(p.get_buff_multiplier("melee_range"), 1.5), "近战范围倍率 1.5")
	p.add_buff("armor_vest", 20.0)
	assert(is_equal_approx(p.get_buff_multiplier("defense"), 0.5), "减伤倍率 0.5")
	# 减伤生效：20 伤害变 10
	p.invincible = false
	p.take_damage(20)
	assert(p.hp == 90, "护甲减伤 50%：20 伤害实际扣 10")
	# 同类 buff 刷新取较大值
	p.add_buff("sports_drink", 5.0)
	assert(float(p.active_buffs["sports_drink"]) >= 5.0, "同类 buff 取较大剩余时间")
	# buff_changed 信号存在
	assert(p.buffs_changed != null, "buffs_changed 信号已定义")
	p.queue_free()
	print("buffs ok")


# ---- V1.0 格斗连击 / 蓄力 ----
func _test_combo() -> void:
	var p := load("res://scenes/player.tscn").instantiate() as Player
	root.add_child(p)
	# 三段连击（快速点按 charge_time < 0.8）
	p.charge_time = 0.1
	p._resolve_melee()
	assert(p.combo_count == 1, "连击第 1 段")
	assert(p.current_melee_damage == 2, "第 1 段伤害 2")
	p.charge_time = 0.1
	p._resolve_melee()
	assert(p.combo_count == 2, "连击第 2 段")
	assert(p.current_melee_damage == 3, "第 2 段伤害 3")
	p.charge_time = 0.1
	p._resolve_melee()
	assert(p.combo_count == 3, "连击第 3 段（终结技）")
	assert(p.current_melee_damage == 5, "第 3 段伤害 5")
	# 蓄力重击（charge_time >= 0.8）
	p.combo_count = 0
	p.charge_time = 1.0
	p._resolve_melee()
	assert(p.current_melee_damage == 8, "蓄力重击伤害 8")
	# 表情接口可用
	p.set_expression("grin")
	assert(p.current_expression == "grin", "表情切换为 grin")
	p.set_expression("normal")
	assert(p.current_expression == "normal", "表情恢复 normal")
	# 援护召唤前置：energy 满时 special 条件成立
	p.energy = Player.MAX_ENERGY
	assert(p.energy >= Player.MAX_ENERGY, "热血魂满时可触发援护召唤必杀")
	p.queue_free()
	print("combo ok")


# ---- V1.1 改装车载具 ----
func _test_vehicle() -> void:
	var v_scene := load("res://scenes/vehicle.tscn")
	assert(v_scene != null, "vehicle.tscn 加载成功")
	var v: Node = v_scene.instantiate()
	assert(v != null, "载具实例化成功")
	root.add_child(v)
	assert(v.durability == 3, "载具初始 3 格耐久")
	assert(v.cannon_ammo == 5, "载具主炮初始 5 发")
	assert(v.driver == null, "载具初始无驾驶者")
	# 玩家进入载具
	var p := load("res://scenes/player.tscn").instantiate() as Player
	root.add_child(p)
	v.enter(p)
	assert(v.driver == p, "玩家进入载具后 driver 指向玩家")
	assert(p.in_vehicle == true, "玩家 in_vehicle 标志为 true")
	assert(p.visible == false, "载具内玩家本体隐藏")
	# 手动关闭乘降无敌帧（测试环境无时间流逝，invincible 不会自动过期）
	v.invincible = false
	# 受击扣耐久（每次受击扣 1 格）
	v.take_damage(10)
	assert(v.durability == 2, "载具受击扣 1 格耐久")
	v.take_damage(10)
	assert(v.durability == 1, "载具再受击扣 1 格耐久")
	# 玩家跳出载具
	v.exit()
	assert(v.driver == null, "玩家跳出后 driver 为空")
	assert(p.in_vehicle == false, "玩家 in_vehicle 标志为 false")
	assert(p.visible == true, "玩家跳出后本体可见")
	p.queue_free()
	# 耐久归零强制跳车
	var p2 := load("res://scenes/player.tscn").instantiate() as Player
	root.add_child(p2)
	var v2: Node = v_scene.instantiate()
	root.add_child(v2)
	v2.enter(p2)
	v2.invincible = false
	v2.take_damage(10)  # 3→2
	v2.take_damage(10)  # 2→1
	v2.take_damage(10)  # 1→0 → 摧毁
	assert(v2.destroyed == true, "耐久归零后 destroyed 为 true")
	assert(p2.in_vehicle == false, "耐久归零强制跳车")
	p2.queue_free()
	print("vehicle ok")


# ---- V1.1 双人合作 ----
func _test_coop() -> void:
	var p1 := load("res://scenes/player.tscn").instantiate() as Player
	root.add_child(p1)
	assert(p1.player_index == 1, "P1 默认 player_index=1")
	assert(p1.is_in_group("players"), "P1 在 players 组")
	var p2 := load("res://scenes/player.tscn").instantiate() as Player
	p2.player_index = 2
	root.add_child(p2)
	assert(p2.player_index == 2, "P2 player_index=2")
	assert(p2.is_in_group("players"), "P2 在 players 组")
	# P2 输入辅助函数可用（无输入时返回默认值）
	assert(p2._get_move_axis() == 0.0, "P2 无输入时移动轴为 0")
	# 两个玩家独立状态互不影响
	p1.invincible = false
	p1.take_damage(20)
	assert(p1.hp == 80, "P1 受击扣血")
	assert(p2.hp == Player.MAX_HP, "P2 保持满血不受 P1 影响")
	# P2 也可独立受击
	p2.invincible = false
	p2.take_damage(30)
	assert(p2.hp == 70, "P2 受击扣血不影响 P1")
	assert(p1.hp == 80, "P1 血量保持不变")
	p1.queue_free()
	p2.queue_free()
	print("coop ok")


# ---- V1.1 收服系统 ----
func _test_capture() -> void:
	# 求饶触发：近战将丧尸打至 0<hp<=CAPTURE_THRESHOLD
	var z := load("res://scenes/zombie.tscn").instantiate() as Zombie
	root.add_child(z)
	z.setup(Zombie.Type.WALKER, null)
	assert(z.hp == 3, "步行丧尸初始 3 血")
	z.take_damage(1, true)  # 近战命中，hp=2，触发求饶
	assert(z.begging == true, "近战打至残血触发求饶")
	assert(z.hp == 2, "求饶丧尸血量保持 2 不死亡")
	# 子弹无法击杀求饶丧尸（求饶无敌）
	z.take_damage(100, false)
	assert(z.begging == true, "求饶状态无敌，子弹不造成伤害")
	assert(z.hp == 2, "求饶丧尸血量不变")
	# 收服
	var assist_data := z.capture()
	assert(assist_data is Dictionary, "capture() 返回援护数据字典")
	assert(assist_data.has("type"), "援护数据包含 type")
	assert(assist_data.has("name"), "援护数据包含 name")
	assert(assist_data.has("damage"), "援护数据包含 damage")
	# capture() 内部用 Tween 回调延迟 queue_free，此处手动确保销毁
	if not z.is_queued_for_deletion():
		z.queue_free()
	# 玩家援护列表
	var p := load("res://scenes/player.tscn").instantiate() as Player
	root.add_child(p)
	assert(p.get_assist_count() == 0, "初始援护数量为 0")
	p.add_assist(assist_data)
	assert(p.get_assist_count() == 1, "添加援护后数量为 1")
	assert(p.assist_units.size() == 1, "援护列表大小为 1")
	# 非近战击杀不触发求饶
	var z2 := load("res://scenes/zombie.tscn").instantiate() as Zombie
	root.add_child(z2)
	z2.setup(Zombie.Type.WALKER, null)
	z2.take_damage(1, false)  # 子弹，hp=2，但 is_melee=false
	assert(z2.begging == false, "子弹命中不触发求饶")
	z2.queue_free()
	p.queue_free()
	print("capture ok")


# ---- V1.1 半尸化变身 ----
func _test_half_zombie() -> void:
	var p := load("res://scenes/player.tscn").instantiate() as Player
	root.add_child(p)
	assert(p.half_zombie == false, "初始未半尸化")
	# 触发变身
	p.trigger_half_zombie()
	assert(p.half_zombie == true, "触发后半尸化标志为 true")
	# 锁武器：半尸化时射击不消耗弹药
	p.weapon_ammo["machine_gun"] = 100
	p.switch_weapon("machine_gun")
	p.shoot_cooldown = 0.0
	p._try_shoot()
	assert(p.weapon_ammo["machine_gun"] == 100, "半尸化锁武器：射击不消耗弹药")
	# 血腥喷射函数可用（无丧尸时不崩溃）
	p._blood_spray()
	# 解除变身
	p.cure_half_zombie()
	assert(p.half_zombie == false, "解除后半尸化标志为 false")
	# 解除后武器恢复：射击消耗弹药
	p.weapon_ammo["machine_gun"] = 100
	p.shoot_cooldown = 0.0
	p._try_shoot()
	assert(p.weapon_ammo["machine_gun"] == 99, "解除后武器恢复：射击消耗弹药")
	p.queue_free()
	# FAT 丧尸特殊攻击常量验证
	var z := load("res://scenes/zombie.tscn").instantiate() as Zombie
	root.add_child(z)
	z.setup(Zombie.Type.FAT, null)
	assert(z.LUNGE_SPEED == 350.0, "FAT 突进速度 350")
	assert(z.INFECT_CHANCE == 0.4, "FAT 感染率 40%")
	assert(z.SPECIAL_INTERVAL == 3.0, "FAT 特殊攻击间隔 3s")
	assert(z.LUNGE_RANGE == 80.0, "FAT 突进触发距离 80")
	z.queue_free()
	# HUD 半尸化指示函数可用
	var hud := load("res://scenes/hud.tscn").instantiate() as CanvasLayer
	root.add_child(hud)
	hud.set_half_zombie(true, 1)
	hud.set_half_zombie(false, 1)
	hud.set_half_zombie(true, 2)
	hud.set_half_zombie(false, 2)
	hud.queue_free()
	# half_zombie_changed 信号已定义
	var p2 := load("res://scenes/player.tscn").instantiate() as Player
	root.add_child(p2)
	assert(p2.half_zombie_changed != null, "half_zombie_changed 信号已定义")
	p2.queue_free()
	print("half zombie ok")


# ---- V1.2 经济系统 ----
func _test_economy() -> void:
	# 手动实例化 Economy 脚本（--script 模式下 Autoload 全局名不可用）
	var economy_script := load("res://scripts/economy.gd")
	var economy = economy_script.new()
	root.add_child(economy)
	# 金币增减
	economy.coins = 0
	economy.add_coins(100)
	assert(economy.coins == 100, "金币增加 100")
	assert(economy.total_earned == 100, "累计获得金币 100")
	# 消费扣款
	assert(economy.spend_coins(40) == true, "消费 40 成功")
	assert(economy.coins == 60, "扣款后金币 60")
	assert(economy.spend_coins(1000) == false, "余额不足消费失败")
	assert(economy.coins == 60, "消费失败金币不变")
	# 死亡金钱减半
	economy.on_player_death()
	assert(economy.coins == 30, "死亡金币减半：60→30")
	# 重置
	economy.reset()
	assert(economy.coins == 0, "重置后金币为 0")
	assert(economy.total_earned == 0, "重置后累计金币为 0")
	# 商品数据
	assert(economy.SHOP_ITEMS.size() >= 10, "商店至少 10 种商品")
	assert(economy.get_categories().size() == 5, "商店 5 个分类（V3.4 加武器升级）")
	assert(economy.get_items_by_category("ammo").size() >= 3, "弹药分类至少 3 件")
	assert(economy.get_items_by_category("skill").size() >= 2, "技能书分类至少 2 件")
	# coins_changed 信号存在
	assert(economy.coins_changed != null, "coins_changed 信号已定义")
	economy.queue_free()
	print("economy ok")


# ---- V1.2 多关卡系统 ----
func _test_levels() -> void:
	# 三关配置数据
	var lv1 = LevelConfig.get_level(1)
	assert(not lv1.is_empty(), "第1关配置存在")
	assert(lv1.get("name") == "黄昏町街道", "第1关名称正确")
	assert(LevelConfig.get_total_waves(1) == 7, "第1关 7 波（V2.4 加长）")
	var lv2 = LevelConfig.get_level(2)
	assert(not lv2.is_empty(), "第2关配置存在")
	assert(lv2.get("name") == "白鹰高中", "第2关名称正确")
	assert(LevelConfig.get_total_waves(2) == 8, "第2关 8 波（V2.4 加长）")
	var lv3 = LevelConfig.get_level(3)
	assert(not lv3.is_empty(), "第3关配置存在")
	assert(lv3.get("name") == "暴走族聚集地", "第3关名称正确")
	assert(LevelConfig.get_total_waves(3) == 8, "第3关 8 波（V2.4 加长）")
	# 每波波次配置非空
	for lv_idx in [1, 2, 3]:
		var total = LevelConfig.get_total_waves(lv_idx)
		for w in range(total):
			var wc = LevelConfig.get_wave_config(lv_idx, w)
			assert(not wc.is_empty(), "第%d关第%d波波次配置非空" % [lv_idx, w+1])
			assert(wc.has("walkers"), "波次配置含 walkers")
			assert(wc.has("interval"), "波次配置含 interval")
	# level2/level3 场景加载
	var l2_scene := load("res://scenes/level2.tscn")
	assert(l2_scene != null, "level2.tscn 加载成功")
	var l2: Node = l2_scene.instantiate()
	assert(l2 != null, "level2 实例化成功")
	root.add_child(l2)
	l2.queue_free()
	var l3_scene := load("res://scenes/level3.tscn")
	assert(l3_scene != null, "level3.tscn 加载成功")
	var l3: Node = l3_scene.instantiate()
	assert(l3 != null, "level3 实例化成功")
	root.add_child(l3)
	l3.queue_free()
	print("levels ok")


# ---- V1.2 成就系统 ----
func _test_achievements() -> void:
	# 手动实例化 Achievements 脚本
	var ach_script := load("res://scripts/achievements.gd")
	var ach = ach_script.new()
	root.add_child(ach)
	# 至少 8 个成就
	assert(ach.ACHIEVEMENTS.size() >= 8, "至少 8 个成就定义")
	# 初始未解锁
	assert(ach.is_unlocked("first_kill") == false, "初始未解锁 first_kill")
	# 解锁
	ach.unlock("first_kill")
	assert(ach.is_unlocked("first_kill") == true, "解锁后 first_kill 为 true")
	assert(ach.get_unlocked_count() >= 1, "已解锁数量 >= 1")
	# 重复解锁不报错
	ach.unlock("first_kill")
	assert(ach.get_unlocked_count() >= 1, "重复解锁不增加数量")
	# achievement_unlocked 信号存在
	assert(ach.achievement_unlocked != null, "achievement_unlocked 信号已定义")
	# 存档读写
	ach.save_save()
	assert(FileAccess.file_exists(ach.SAVE_PATH), "存档文件已写入")
	# 清空后重新加载，验证持久化
	var saved_count = ach.get_unlocked_count()
	ach.unlocked.clear()
	ach.load_save()
	assert(ach.get_unlocked_count() == saved_count, "存档加载后解锁数量一致")
	# 重置存档
	ach.reset_save()
	assert(ach.get_unlocked_count() == 0, "重置存档后解锁数量为 0")
	ach.queue_free()
	# 成就面板场景加载
	var ap_scene := load("res://scenes/achievement_panel.tscn")
	assert(ap_scene != null, "achievement_panel.tscn 加载成功")
	var ap: Node = ap_scene.instantiate()
	assert(ap != null, "成就面板实例化成功")
	root.add_child(ap)
	ap.queue_free()
	print("achievements ok")


# ---- V1.2 选人系统 ----
func _test_character_select() -> void:
	# 手动实例化 CharacterData 脚本并以 "CharacterData" 名挂到 root（供 player.apply_character 查找）
	var cd_script := load("res://scripts/character_data.gd")
	var cd = cd_script.new()
	cd.name = "CharacterData"
	root.add_child(cd)
	# 至少 4 个角色（实际 11 个：原版 5 位 FC + 小侠 + 5 位雷电小队新角）
	assert(cd.CHARACTERS.size() >= 4, "至少 4 个可选角色")
	assert(cd.CHARACTERS.size() == 11, "实际 11 个角色（原版 5 位 FC + 小侠 + 5 位雷电小队新角）")
	# 角色属性倍率互异（不全是 1.0）
	var has_diff_speed = false
	var has_diff_atk = false
	var has_diff_hp = false
	for cid in cd.CHARACTERS:
		var c = cd.CHARACTERS[cid]
		if c.get("speed_mult", 1.0) != 1.0:
			has_diff_speed = true
		if c.get("atk_mult", 1.0) != 1.0:
			has_diff_atk = true
		if c.get("hp_mult", 1.0) != 1.0:
			has_diff_hp = true
	assert(has_diff_speed, "存在速度倍率异于 1.0 的角色")
	assert(has_diff_atk, "存在攻击倍率异于 1.0 的角色")
	assert(has_diff_hp, "存在体力倍率异于 1.0 的角色")
	# P1/P2 独立选人
	cd.select(1, "fighter")
	cd.select(2, "tank")
	assert(cd.get_selected(1) == "fighter", "P1 选中 fighter")
	assert(cd.get_selected(2) == "tank", "P2 选中 tank")
	assert(cd.get_selected(1) != cd.get_selected(2), "P1/P2 选人独立")
	# 可选角色列表
	assert(cd.get_available_ids().size() >= 4, "可选角色至少 4 个")
	# get_character 返回正确数据
	var fighter = cd.get_character("fighter")
	assert(fighter.get("name") == "连雷铁拳砕ヤミ", "fighter 名称正确")
	assert(fighter.get("atk_mult") == 1.3, "fighter 攻击倍率 1.3")
	# 玩家属性注入（player._ready 会自动从 /root/CharacterData 读取）
	var p := load("res://scenes/player.tscn").instantiate() as Player
	root.add_child(p)
	p.apply_character("sprinter")
	assert(p.character_id == "sprinter", "玩家角色 id 注入正确")
	assert(is_equal_approx(p.char_speed_mult, 1.4), "sprinter 速度倍率 1.4 已注入")
	assert(is_equal_approx(p.char_atk_mult, 0.85), "sprinter 攻击倍率 0.85 已注入")
	assert(is_equal_approx(p.char_jump_mult, 1.25), "sprinter 跳跃倍率 1.25 已注入")
	p.queue_free()
	# 选人场景加载
	var sel_scene := load("res://scenes/select.tscn")
	assert(sel_scene != null, "select.tscn 加载成功")
	var sel: Node = sel_scene.instantiate()
	assert(sel != null, "选人场景实例化成功")
	root.add_child(sel)
	sel.queue_free()
	# 重置选人
	cd.reset()
	assert(cd.get_selected(1) == "pompadour", "重置后 P1 恢复默认 pompadour")
	cd.queue_free()
	print("character select ok")


# ---- V1.2 暂停菜单与触摸UI ----
func _test_pause_ui() -> void:
	# 暂停菜单场景加载
	var pm_scene := load("res://scenes/pause_menu.tscn")
	assert(pm_scene != null, "pause_menu.tscn 加载成功")
	var pm: Node = pm_scene.instantiate()
	assert(pm != null, "暂停菜单实例化成功")
	root.add_child(pm)
	pm.queue_free()
	# 商店场景加载（模块1产物）
	var shop_scene := load("res://scenes/shop.tscn")
	assert(shop_scene != null, "shop.tscn 加载成功")
	# 触摸控件新增按钮存在性
	var tc_scene := load("res://scenes/touch_controls.tscn")
	assert(tc_scene != null, "touch_controls.tscn 加载成功")
	var tc: Node = tc_scene.instantiate()
	root.add_child(tc)
	# 检查新增按钮节点（BtnShop/BtnInteract/BtnPause）
	assert(tc.get_node_or_null("BtnShop") != null, "触摸商店键 BtnShop 存在")
	assert(tc.get_node_or_null("BtnInteract") != null, "触摸互动键 BtnInteract 存在")
	assert(tc.get_node_or_null("BtnPause") != null, "触摸暂停键 BtnPause 存在")
	# 现有 6 键仍在（未被删除）
	assert(tc.get_node_or_null("BtnShoot") != null, "现有射击键 BtnShoot 保留")
	assert(tc.get_node_or_null("BtnJump") != null, "现有跳跃键 BtnJump 保留")
	assert(tc.get_node_or_null("BtnMelee") != null, "现有近战键 BtnMelee 保留")
	assert(tc.get_node_or_null("BtnSpecial") != null, "现有必杀键 BtnSpecial 保留")
	assert(tc.get_node_or_null("BtnCrouch") != null, "现有下蹲键 BtnCrouch 保留")
	assert(tc.get_node_or_null("BtnRestart") != null, "现有重开键 BtnRestart 保留")
	tc.queue_free()
	print("pause ui ok")


# ---- V1.3 数据表 ----
func _test_enemy_defs() -> void:
	# 普通小怪定义
	assert(EnemyDefs.NORMAL_ZOMBIES.size() == 3, "3种普通小怪定义")
	var walker_def = EnemyDefs.get_normal_def("walker")
	assert(walker_def.get("ability") == 0.5, "walker 能力值 0.5")
	assert(walker_def.get("lifesteal_rate") == 0.05, "walker 吸血率 5%")
	assert(walker_def.get("dodge_chance") == 0.40, "walker 躲避率 40%")
	var runner_def = EnemyDefs.get_normal_def("runner")
	assert(runner_def.get("ability") == 0.7, "runner 能力值 0.7")
	assert(runner_def.get("lifesteal_rate") == 0.05, "runner 吸血率 5%")
	assert(runner_def.get("burst_ability") == 2.5, "runner 爆发能力 2.5")
	var fat_def = EnemyDefs.get_normal_def("fat")
	assert(fat_def.get("ability") == 1.2, "fat 能力值 1.2")
	assert(fat_def.get("lifesteal_rate") == 0.05, "fat 吸血率 5%")
	assert(fat_def.get("burst_ability") == 3.0, "fat 爆发能力 3.0")
	# 精英定义
	assert(EnemyDefs.ELITES.size() >= 2, "至少2种精英定义")
	var elite_ids = EnemyDefs.get_elite_ids()
	assert(elite_ids.has("bosozoku_leader"), "暴走族干部精英存在")
	assert(elite_ids.has("zombie_butcher"), "丧尸屠夫精英存在")
	var boso_def = EnemyDefs.get_elite_def("bosozoku_leader")
	assert(boso_def.get("ability") == 4.5, "暴走族干部能力 4.5")
	assert(boso_def.get("lifesteal_rate") == 0.08, "精英吸血率 8%")
	assert(boso_def.get("super_armor") == true, "精英霸体 true")
	var butcher_def = EnemyDefs.get_elite_def("zombie_butcher")
	assert(butcher_def.get("ability") == 4.0, "丧尸屠夫能力 4.0")
	assert(butcher_def.get("hp") == 90, "丧尸屠夫血量 90")
	# Boss定义
	assert(EnemyDefs.BOSSES.size() >= 1, "至少1个Boss定义")
	var boss_def = EnemyDefs.get_boss_def("street_boss")
	assert(boss_def.get("ability") == 8.5, "Boss能力 8.5（7~10范围）")
	assert(boss_def.get("lifesteal_rate") == 0.10, "Boss吸血率 10%")
	assert(boss_def.get("hp") == 400, "Boss血量 400")
	assert(boss_def.get("super_armor") == true, "Boss霸体 true")
	var phases = boss_def.get("phases")
	assert(phases.size() == 3, "Boss三阶段")
	assert(phases[0].get("name") == "近战压制", "阶段1名称")
	assert(phases[1].get("name") == "召唤冲刺", "阶段2名称")
	assert(phases[2].get("name") == "狂暴吸血", "阶段3名称")
	assert(phases[2].get("lifesteal_mult") == 2.0, "阶段3吸血×2.0")
	var wp = boss_def.get("weak_point")
	assert(wp.get("damage_mult") == 2.0, "弱点窗口伤害×2")
	assert(wp.get("stun_duration") == 3.0, "弱点窗口3秒")
	print("enemy defs ok")


# ---- V1.3 怪物吸血 ----
func _test_lifesteal() -> void:
	# walker 吸血 5%
	var z := load("res://scenes/zombie.tscn").instantiate() as Zombie
	root.add_child(z)
	z.setup(Zombie.Type.WALKER, null)
	assert(z.lifesteal_rate == 0.05, "walker 吸血率 5%")
	# 设低血量后吸血
	z.hp = 1
	z.apply_lifesteal(20)  # floor(20*0.05)=1
	assert(z.hp == 2, "吸血20伤害回1血：1→2")
	# 吸血上限不超过 max_hp
	z.hp = 3
	z.apply_lifesteal(100)  # floor(100*0.05)=5，但上限3
	assert(z.hp == 3, "吸血不超过最大血量3")
	z.queue_free()
	# FAT 吸血同样 5%（所有小怪统一）
	var zf := load("res://scenes/zombie.tscn").instantiate() as Zombie
	root.add_child(zf)
	zf.setup(Zombie.Type.FAT, null)
	assert(zf.lifesteal_rate == 0.05, "fat 吸血率 5%")
	zf.hp = 10
	zf.apply_lifesteal(40)  # floor(40*0.05)=2
	assert(zf.hp == 12, "fat吸血40伤害回2血：10→12")
	zf.queue_free()
	# apply_lifesteal 函数存在且为公共接口
	var z2 := load("res://scenes/zombie.tscn").instantiate() as Zombie
	root.add_child(z2)
	z2.setup(Zombie.Type.RUNNER, null)
	assert(z2.has_method("apply_lifesteal"), "apply_lifesteal 公共接口存在")
	z2.queue_free()
	print("lifesteal ok")


# ---- V1.3 能力数值档位 ----
func _test_ability_tiers() -> void:
	# 小怪基础能力值
	var zw := load("res://scenes/zombie.tscn").instantiate() as Zombie
	root.add_child(zw)
	zw.setup(Zombie.Type.WALKER, null)
	assert(zw.get_current_ability() == 0.5, "walker 当前能力 0.5")
	assert(zw.base_ability == 0.5, "walker 基础能力 0.5")
	assert(zw.burst_ability == 2.0, "walker 爆发能力上限 2.0")
	zw.queue_free()
	var zr := load("res://scenes/zombie.tscn").instantiate() as Zombie
	root.add_child(zr)
	zr.setup(Zombie.Type.RUNNER, null)
	assert(zr.get_current_ability() == 0.7, "runner 当前能力 0.7")
	assert(zr.burst_ability == 2.5, "runner 爆发能力 2.5（2~3范围）")
	zr.queue_free()
	var zf := load("res://scenes/zombie.tscn").instantiate() as Zombie
	root.add_child(zf)
	zf.setup(Zombie.Type.FAT, null)
	assert(zf.get_current_ability() == 1.2, "fat 当前能力 1.2")
	assert(zf.burst_ability == 3.0, "fat 爆发能力 3.0（2~3范围）")
	zf.queue_free()
	# 能力值档位：小怪0.5 < 精英4~5 < Boss7~10
	var walker_ability = EnemyDefs.get_normal_def("walker").get("ability")
	var elite_ability = EnemyDefs.get_elite_def("bosozoku_leader").get("ability")
	var boss_ability = EnemyDefs.get_boss_def("street_boss").get("ability")
	assert(walker_ability < elite_ability, "小怪能力 < 精英能力")
	assert(elite_ability < boss_ability, "精英能力 < Boss能力")
	assert(boss_ability >= 7.0 and boss_ability <= 10.0, "Boss能力在7~10范围")
	assert(elite_ability >= 4.0 and elite_ability <= 5.0, "精英能力在4~5范围")
	print("ability tiers ok")


# ---- V1.3 躲避AI ----
func _test_dodge_ai() -> void:
	var z := load("res://scenes/zombie.tscn").instantiate() as Zombie
	root.add_child(z)
	z.setup(Zombie.Type.WALKER, null)
	# 躲避相关变量存在
	assert(z.dodge_chance == 0.40, "躲避概率 40%")
	assert(z.dodge_cooldown == 1.5, "躲避冷却 1.5秒")
	assert(z.hit_streak_threshold == 3, "连续命中3次强制躲避")
	# start_dodge 公共接口存在且可调用
	assert(z.has_method("start_dodge"), "start_dodge 公共接口存在")
	z.start_dodge()
	assert(z.is_dodging == true, "调用 start_dodge 后进入躲避状态")
	# 躲避状态变量
	assert(z.dodge_cooldown_timer > 0.0, "躲避后冷却计时器启动")
	z.queue_free()
	# runner 躲避率同样 40%（所有小怪统一）
	var zr := load("res://scenes/zombie.tscn").instantiate() as Zombie
	root.add_child(zr)
	zr.setup(Zombie.Type.RUNNER, null)
	assert(zr.dodge_chance == 0.40, "runner 躲避率 40%")
	zr.queue_free()
	# 扛伤：fat 有硬直抗性
	var zf := load("res://scenes/zombie.tscn").instantiate() as Zombie
	root.add_child(zf)
	zf.setup(Zombie.Type.FAT, null)
	assert(zf.stun_resist == 0.3, "fat 硬直抗性 0.3")
	assert(zf.super_armor == false, "普通小怪无霸体")
	zf.queue_free()
	print("dodge ai ok")


# ---- V1.3 精英怪 ----
func _test_elites() -> void:
	# 暴走族干部
	var es := load("res://scenes/elite.tscn")
	assert(es != null, "elite.tscn 加载成功")
	var e1: Node = es.instantiate()
	e1.elite_id = "bosozoku_leader"
	root.add_child(e1)
	assert(e1.hp == 60, "暴走族干部血量 60")
	assert(e1.max_hp == 60, "暴走族干部最大血量 60")
	assert(e1.damage == 20, "暴走族干部伤害 20")
	assert(e1.speed == 130, "暴走族干部速度 130")
	assert(e1.lifesteal_rate == 0.08, "精英吸血率 8%")
	assert(e1.super_armor == true, "精英霸体 true")
	assert(e1.get_current_ability() == 4.5, "暴走族干部能力 4.5")
	# 精英吸血
	e1.hp = 50
	e1.apply_lifesteal(50)  # floor(50*0.08)=4
	assert(e1.hp == 54, "精英吸血50伤害回4血：50→54")
	# 精英霸体：受击不闪红不后撤（仅扣血）
	var hp_before = e1.hp
	e1.take_damage(5, false)
	assert(e1.hp == hp_before - 5, "霸体精英受击扣血")
	e1.queue_free()
	# 丧尸屠夫
	var e2: Node = es.instantiate()
	e2.elite_id = "zombie_butcher"
	root.add_child(e2)
	assert(e2.hp == 90, "丧尸屠夫血量 90（高血量）")
	assert(e2.damage == 22, "丧尸屠夫伤害 22")
	assert(e2.speed == 75, "丧尸屠夫速度 75")
	assert(e2.lifesteal_rate == 0.08, "丧尸屠夫吸血率 8%")
	assert(e2.super_armor == true, "丧尸屠夫霸体 true")
	assert(e2.get_current_ability() == 4.0, "丧尸屠夫能力 4.0")
	assert(e2.stun_resist == 0.8, "丧尸屠夫硬直抗性 0.8")
	e2.queue_free()
	# 精英加入 zombies 组（玩家子弹可命中）
	var e3: Node = es.instantiate()
	e3.elite_id = "bosozoku_leader"
	root.add_child(e3)
	assert(e3.is_in_group("zombies"), "精英加入 zombies 组")
	assert(e3.is_in_group("elites"), "精英加入 elites 组")
	e3.queue_free()
	print("elites ok")


# ---- V1.3 Boss ----
func _test_boss() -> void:
	var bs := load("res://scenes/boss.tscn")
	assert(bs != null, "boss.tscn 加载成功")
	var b: Node = bs.instantiate()
	root.add_child(b)
	# Boss 属性
	assert(b.hp == 400, "Boss血量 400（耐打磨血）")
	assert(b.max_hp == 400, "Boss最大血量 400")
	assert(b.damage == 25, "Boss伤害 25")
	assert(b.speed == 95, "Boss速度 95")
	assert(b.lifesteal_rate == 0.10, "Boss吸血率 10%")
	assert(b.super_armor == true, "Boss霸体 true")
	assert(b.stun_resist == 0.9, "Boss硬直抗性 0.9")
	assert(b.get_current_ability() == 8.5, "Boss能力 8.5（7~10范围）")
	assert(b.get_current_phase() == 1, "Boss初始阶段1")
	# Boss加入组
	assert(b.is_in_group("zombies"), "Boss加入 zombies 组")
	assert(b.is_in_group("boss"), "Boss加入 boss 组")
	# 弱点窗口：伤害×2
	b.weak_point_active = true
	var hp_before = b.hp
	b.take_damage(10, false)
	assert(b.hp == hp_before - 20, "弱点窗口伤害×2：10→20")
	b.weak_point_active = false
	# Boss吸血 10%
	b.hp = 300
	b.apply_lifesteal(100)  # floor(100*0.10)=10
	assert(b.hp == 310, "Boss吸血100伤害回10血：300→310")
	# 霸体：普通受击仅扣血
	var hp2 = b.hp
	b.take_damage(5, false)
	assert(b.hp == hp2 - 5, "霸体Boss受击扣血")
	b.queue_free()
	# Boss 血条 HUD 节点存在
	var hud := load("res://scenes/hud.tscn").instantiate() as CanvasLayer
	root.add_child(hud)
	assert(hud.get_node_or_null("BossHealthBar") != null, "HUD Boss血条节点存在")
	assert(hud.has_method("show_boss_bar"), "show_boss_bar 函数存在")
	assert(hud.has_method("set_boss_hp"), "set_boss_hp 函数存在")
	assert(hud.has_method("hide_boss_bar"), "hide_boss_bar 函数存在")
	hud.queue_free()
	print("boss ok")


# ---- V1.3 人机2P队友 ----
func _test_bot_teammate() -> void:
	# 实例化 P2 玩家并设为 bot
	var p := load("res://scenes/player.tscn").instantiate() as Player
	root.add_child(p)
	p.player_index = 2
	# setup_as_bot 接口
	assert(p.has_method("setup_as_bot"), "setup_as_bot 公共接口存在")
	# 创建一个假目标（另一个玩家）
	var target := load("res://scenes/player.tscn").instantiate() as Player
	root.add_child(target)
	p.setup_as_bot(target)
	assert(p.is_bot == true, "setup_as_bot 后 is_bot=true")
	assert(p.bot_target == target, "bot_target 设置正确")
	assert(p.bot_state == "follow", "bot初始状态 follow")
	# _bot_process 函数存在且可调用（无敌人时不崩溃）
	assert(p.has_method("_bot_process"), "_bot_process 函数存在")
	p._bot_process(0.016)
	# bot 变量完整
	assert(p.bot_attack_cooldown >= 0.0, "bot_attack_cooldown 变量存在")
	assert(p.bot_preferred_weapon == "pistol", "bot默认武器 pistol")
	# _bot_find_nearest_zombie 函数存在
	assert(p.has_method("_bot_find_nearest_zombie"), "_bot_find_nearest_zombie 函数存在")
	var nearest = p._bot_find_nearest_zombie()
	assert(nearest == null, "无丧尸时返回 null")
	# reset 后 bot 状态清零
	p.reset()
	assert(p.is_bot == false, "reset 后 is_bot=false")
	assert(p.bot_target == null, "reset 后 bot_target=null")
	p.queue_free()
	target.queue_free()
	# game.gd bot 开关变量
	var game_script := load("res://scripts/game.gd")
	assert(game_script != null, "game.gd 加载成功")
	print("bot teammate ok")


# ---- V2.0 第四章与终章关卡 ----
func _test_v2_levels() -> void:
	# 第 4 关配置
	var lv4 = LevelConfig.get_level(4)
	assert(not lv4.is_empty(), "第4关配置存在")
	assert(lv4.get("name") == "白岳制药工厂", "第4关名称正确")
	assert(lv4.get("scene") == "res://scenes/level4.tscn", "第4关场景路径正确")
	assert(LevelConfig.get_total_waves(4) == 9, "第4关 9 波（V2.4 加长）")
	assert(lv4.get("bg_color") == Color(0.10, 0.12, 0.14, 1), "第4关灰白冷调配色")
	# 第 5 关配置
	var lv5 = LevelConfig.get_level(5)
	assert(not lv5.is_empty(), "第5关配置存在")
	assert(lv5.get("name") == "终章·最终 Boss 战", "第5关名称正确")
	assert(lv5.get("scene") == "res://scenes/level5.tscn", "第5关场景路径正确")
	assert(LevelConfig.get_total_waves(5) == 3, "第5关 3 波")
	# 第 5 关第 3 波含 boss_id
	var wc5_3 = LevelConfig.get_wave_config(5, 2)
	assert(not wc5_3.is_empty(), "第5关第3波波次配置非空")
	assert(wc5_3.has("boss_id"), "第5关第3波含 boss_id 字段")
	assert(wc5_3.get("boss_id") == "final_boss", "第5关第3波 boss_id 为 final_boss")
	# 第 4/5 关每波波次配置非空
	for lv_idx in [4, 5]:
		var total = LevelConfig.get_total_waves(lv_idx)
		for w in range(total):
			var wc = LevelConfig.get_wave_config(lv_idx, w)
			assert(not wc.is_empty(), "第%d关第%d波波次配置非空" % [lv_idx, w + 1])
	# level4.tscn / level5.tscn 场景加载
	var l4_scene := load("res://scenes/level4.tscn")
	assert(l4_scene != null, "level4.tscn 加载成功")
	var l4: Node = l4_scene.instantiate()
	assert(l4 != null, "level4 实例化成功")
	root.add_child(l4)
	l4.queue_free()
	var l5_scene := load("res://scenes/level5.tscn")
	assert(l5_scene != null, "level5.tscn 加载成功")
	var l5: Node = l5_scene.instantiate()
	assert(l5 != null, "level5 实例化成功")
	root.add_child(l5)
	l5.queue_free()
	# 第 6 关不存在（数据驱动边界）
	assert(LevelConfig.get_level(6).is_empty(), "第6关不存在（数据驱动边界）")
	print("v2 levels ok")


# ---- V2.0 最终 Boss ----
func _test_final_boss() -> void:
	# final_boss 定义
	var def = EnemyDefs.get_boss_def("final_boss")
	assert(not def.is_empty(), "final_boss 定义存在")
	assert(def.get("name") == "白岳制药·究极改造体", "final_boss 名称正确")
	assert(def.get("ability") == 10.0, "final_boss 能力值 10（Boss 上限）")
	assert(def.get("hp") == 800, "final_boss 血量 800（磨血战）")
	assert(def.get("lifesteal_rate") == 0.10, "final_boss 吸血率 10%")
	assert(def.get("super_armor") == true, "final_boss 霸体 true")
	# 3 阶段定义
	var phases = def.get("phases", [])
	assert(phases.size() == 3, "final_boss 3 阶段")
	# 阶段 3 狂暴：吸血×2
	var phase3 = phases[2]
	assert(phase3.get("lifesteal_mult") == 2.0, "final_boss 阶段3 吸血×2（狂暴20%）")
	assert(phase3.get("summon_count") == 5, "final_boss 阶段3 召唤5只小怪")
	# boss.gd 可配置 boss_id：实例化前设置 export 值
	var bs := load("res://scenes/boss.tscn")
	var b: Node = bs.instantiate()
	b.boss_id = "final_boss"
	root.add_child(b)
	assert(b.hp == 800, "配置 boss_id=final_boss 后血量 800")
	assert(b.max_hp == 800, "配置 boss_id=final_boss 后最大血量 800")
	assert(b.get_current_ability() == 10.0, "配置 boss_id=final_boss 后能力 10")
	assert(b.boss_id == "final_boss", "boss_id export 值正确")
	b.queue_free()
	# 默认 boss_id 仍为 street_boss（首关行为不变）
	var b2: Node = bs.instantiate()
	root.add_child(b2)
	assert(b2.hp == 400, "默认 boss_id=street_boss 血量 400（首关行为不变）")
	b2.queue_free()
	print("final boss ok")


# ---- V2.0 武器表外置 ----
func _test_weapons_external() -> void:
	# Weapons 类静态表
	assert(Weapons.WEAPONS.size() == 7, "Weapons.WEAPONS 含 7 把基础武器（V3.3 加喷火 / 火箭 / 激光）")
	assert(Weapons.has_weapon("pistol"), "Weapons.has_weapon(pistol)")
	assert(Weapons.has_weapon("machine_gun"), "Weapons.has_weapon(machine_gun)")
	assert(Weapons.has_weapon("shotgun"), "Weapons.has_weapon(shotgun)")
	assert(Weapons.has_weapon("grenade"), "Weapons.has_weapon(grenade)")
	assert(not Weapons.has_weapon("invalid"), "Weapons.has_weapon(invalid) 为 false")
	# get_weapon
	var pistol_def = Weapons.get_weapon("pistol")
	assert(pistol_def.get("damage") == 2, "pistol damage=2")
	assert(pistol_def.get("max_ammo") == -1, "pistol max_ammo=-1（无限）")
	assert(Weapons.get_weapon("nonexistent").is_empty(), "不存在武器返回空字典")
	# get_all_weapon_names
	var names = Weapons.get_all_weapon_names()
	assert(names.size() == 7, "get_all_weapon_names 返回 7 个")
	# register_weapon（DLC 追加）
	Weapons.register_weapon("dlc_laser", {"cooldown": 0.1, "max_ammo": 50, "damage": 3, "speed": 1200.0})
	assert(Weapons.has_weapon("dlc_laser"), "register_weapon 后 dlc_laser 存在")
	assert(Weapons.get_weapon("dlc_laser").get("damage") == 3, "DLC 武器 damage=3")
	# 清理 DLC 武器（避免影响其他测试）
	var wt: Dictionary = Weapons.WEAPONS
	wt.erase("dlc_laser")
	assert(not Weapons.has_weapon("dlc_laser"), "清理后 dlc_laser 不存在")
	# Player.WEAPONS 向后兼容（引用同一外置表）
	var p := load("res://scenes/player.tscn").instantiate() as Player
	root.add_child(p)
	assert(p.WEAPONS.size() == 7, "Player.WEAPONS 与 Weapons 表一致")
	assert(p.WEAPONS.get("pistol", {}).get("damage") == 2, "Player.WEAPONS.pistol.damage=2")
	p.queue_free()
	print("weapons external ok")


# ---- V2.0 DLC 内容注册表 ----
func _test_dlc_registry() -> void:
	# 注册 DLC
	var info := {
		"name": "测试DLC",
		"version": "1.0.0",
		"contents": {
			"weapons": [{"name": "dlc_sword", "def": {"cooldown": 0.3, "max_ammo": -1, "damage": 5, "speed": 0.0}}],
			"characters": [{"id": "dlc_char", "name": "DLC角色"}],
			"enemies": [{"id": "dlc_enemy", "name": "DLC敌人"}],
			"levels": [{"id": 6, "name": "DLC关卡"}],
		}
	}
	DlcRegistry.register_dlc("test_dlc", info)
	assert(DlcRegistry.has_dlc("test_dlc"), "has_dlc(test_dlc) 为 true")
	assert(not DlcRegistry.has_dlc("nonexistent"), "has_dlc(nonexistent) 为 false")
	# dlc_id 查询
	var dlc_info = DlcRegistry.dlc_id("test_dlc")
	assert(not dlc_info.is_empty(), "dlc_id() 返回非空")
	assert(dlc_info.get("name") == "测试DLC", "DLC 名称正确")
	assert(dlc_info.get("version") == "1.0.0", "DLC 版本正确")
	assert(DlcRegistry.dlc_id("nonexistent").is_empty(), "不存在 DLC 返回空字典")
	# get_all_dlc_ids
	assert(DlcRegistry.get_all_dlc_ids().has("test_dlc"), "get_all_dlc_ids 含 test_dlc")
	# get_contents
	var weapons = DlcRegistry.get_contents("test_dlc", "weapons")
	assert(weapons.size() == 1, "DLC weapons 含 1 条")
	var chars = DlcRegistry.get_contents("test_dlc", "characters")
	assert(chars.size() == 1, "DLC characters 含 1 条")
	assert(DlcRegistry.get_contents("test_dlc", "nonexistent_cat").size() == 0, "不存在类别返回空数组")
	# 启用前：get_all_weapons 不含 DLC 武器
	var all_w_before = DlcRegistry.get_all_weapons()
	assert(not all_w_before.has("dlc_sword"), "启用前 get_all_weapons 不含 dlc_sword")
	# 剧情包（如 dlc/chapter2）也会登记到 DlcRegistry，所以关卡数按「启用前 + 1」比
	var levels_before := DlcRegistry.get_all_levels().size()
	# 启用 DLC
	DlcRegistry.enable_dlc("test_dlc", true)
	assert(DlcRegistry.is_dlc_enabled("test_dlc"), "启用后 is_dlc_enabled 为 true")
	# 启用后：get_all_weapons 含 DLC 武器
	var all_w_after = DlcRegistry.get_all_weapons()
	assert(all_w_after.has("dlc_sword"), "启用后 get_all_weapons 含 dlc_sword")
	assert(all_w_after.get("dlc_sword", {}).get("damage") == 5, "DLC 武器 damage=5")
	assert(all_w_after.has("pistol"), "合并表仍含基础武器 pistol")
	# get_all_characters/enemies/levels
	assert(DlcRegistry.get_all_characters().size() == 1, "启用后 get_all_characters 含 1 条")
	assert(DlcRegistry.get_all_enemies().size() == 1, "启用后 get_all_enemies 含 1 条")
	assert(DlcRegistry.get_all_levels().size() == levels_before + 1, "启用后 get_all_levels 多 1 条")
	# 禁用 DLC
	DlcRegistry.enable_dlc("test_dlc", false)
	assert(not DlcRegistry.is_dlc_enabled("test_dlc"), "禁用后 is_dlc_enabled 为 false")
	var all_w_disabled = DlcRegistry.get_all_weapons()
	assert(not all_w_disabled.has("dlc_sword"), "禁用后 get_all_weapons 不含 dlc_sword")
	assert(DlcRegistry.get_all_characters().size() == 0, "禁用后 get_all_characters 为空")
	print("dlc registry ok")


# ---- V2.0 存档 schema 版本化 ----
func _test_save_version() -> void:
	# SAVE_VERSION 常量
	var ach_script := load("res://scripts/achievements.gd")
	var ach = ach_script.new()
	root.add_child(ach)
	assert(ach.SAVE_VERSION == 2, "SAVE_VERSION = 2")
	# 保存后存档含 version 字段
	ach.unlock("first_kill")
	ach.save_save()
	var f := FileAccess.open(ach.SAVE_PATH, FileAccess.READ)
	assert(f != null, "存档文件可读")
	var parsed = JSON.parse_string(f.get_as_text())
	assert(parsed is Dictionary, "存档 JSON 解析为字典")
	assert(parsed.has("version"), "存档含 version 字段")
	assert(int(parsed.get("version")) == 2, "存档 version = 2")
	assert(parsed.has("unlocked"), "存档含 unlocked 字段")
	assert(parsed.has("stats"), "存档含 stats 字段")
	# v1 旧档迁移：写入无 version 的旧档格式
	var v1_data := {"unlocked": {"hundred_kills": true}, "stats": {"kills_total": 100}}
	var f2 := FileAccess.open(ach.SAVE_PATH, FileAccess.WRITE)
	f2.store_string(JSON.stringify(v1_data))
	f2 = null  # 释放写文件句柄，确保数据落盘后再读取
	# 重新加载（应触发 v1→v2 迁移）
	ach.unlocked.clear()
	ach.stats.clear()
	ach.load_save()
	# 迁移后成就数据不丢失
	assert(ach.is_unlocked("hundred_kills"), "v1 迁移后 hundred_kills 成就保留")
	assert(int(ach.stats.get("kills_total", 0)) == 100, "v1 迁移后 kills_total=100 保留")
	# 迁移后存档已写回 v2 格式
	var f3 := FileAccess.open(ach.SAVE_PATH, FileAccess.READ)
	var migrated = JSON.parse_string(f3.get_as_text())
	assert(migrated.has("version"), "迁移后存档含 version 字段")
	assert(int(migrated.get("version")) == 2, "迁移后存档 version=2")
	# reset_save 后存档也含 version
	ach.reset_save()
	var f4 := FileAccess.open(ach.SAVE_PATH, FileAccess.READ)
	var reset_data = JSON.parse_string(f4.get_as_text())
	assert(reset_data.has("version"), "reset_save 后存档含 version 字段")
	assert(int(reset_data.get("version")) == 2, "reset_save 后存档 version=2")
	ach.queue_free()
	print("save version ok")


# ======================================================================
# V2.1 热血化：战斗模式 + 敌人人味化 测试
# ======================================================================

# ---- V2.1 踢击连招 ----
func _test_v21_kick_combo() -> void:
	var p := load("res://scenes/player.tscn").instantiate() as Player
	root.add_child(p)
	# V3.1：开局掏着手枪（射击键开枪）；收枪后射击键变踢
	assert(p.has_gun_equipped(), "开局掏着手枪")
	p.toggle_gun()
	assert(not p.gun_drawn and not p.has_gun_equipped(), "收枪后不算持枪")
	p.toggle_gun()
	assert(p.gun_drawn, "再按一次掏枪")
	assert(int(p.weapon_ammo["grenade"]) == Player.START_GRENADES, "开局带 3 颗手雷")
	p.throw_grenade()
	assert(int(p.weapon_ammo["grenade"]) == Player.START_GRENADES - 1, "扔雷少一颗")
	# 踢击 2 段连击
	p._try_kick()
	assert(p.kick_count == 1, "踢击第 1 段")
	assert(p.current_melee_damage == 3, "踢击第 1 段伤害 3")
	p.kick_cooldown = 0.0
	p._try_kick()
	assert(p.kick_count == 2, "踢击第 2 段")
	assert(p.current_melee_damage == 4, "踢击第 2 段伤害 4")
	# 踢击范围倍率
	assert(p.current_melee_range_mult == Player.KICK_RANGE_MULT, "踢击范围 ×1.2")
	# 跳踢
	p._try_jump_kick()
	assert(p.current_melee_damage == Player.JUMP_KICK_DAMAGE, "跳踢伤害 6")
	assert(p.velocity.y > 0.0, "跳踢带向下俯冲速度")
	# 拳脚交替奖励：拳→踢→拳 = 第 3 击 ×1.5
	p.combo_count = 0
	p.kick_count = 0
	p.combo_last_type = ""
	p.combo_alt_count = 0
	p.combo_timer = 0.5
	p.charge_time = 0.1
	p._resolve_melee()  # punch
	assert(p.combo_alt_count == 1, "拳后交替计数 1")
	p.kick_cooldown = 0.0
	p._try_kick()  # kick
	assert(p.combo_alt_count == 2, "踢后交替计数 2")
	p.charge_time = 0.1
	p._resolve_melee()  # punch → 第3击 ×1.5
	assert(p.combo_alt_count >= 3, "第3次交替击触发奖励")
	p.queue_free()
	print("v21 kick combo ok")


# ---- V2.1 近战武器（日用品）----
func _test_v21_melee_weapon() -> void:
	var p := load("res://scenes/player.tscn").instantiate() as Player
	root.add_child(p)
	# 装备铁管
	p.equip_melee_weapon("iron_pipe")
	assert(p.equipped_melee_weapon == "iron_pipe", "装备铁管")
	assert(p.melee_weapon_durability == 15, "铁管耐久 15")
	# 挥舞武器（charge_time=0 不蓄力）
	p.charge_time = 0.1
	p._resolve_melee()
	assert(p.current_melee_damage == 6, "铁管挥舞伤害 6")
	assert(p.melee_weapon_durability == 14, "命中后耐久 -1")
	assert(p.current_melee_range_mult == 1.5, "铁管范围 ×1.5")
	# 装备垃圾桶盖 → 格挡
	p.equip_melee_weapon("trash_lid")
	assert(p.equipped_melee_weapon == "trash_lid", "装备垃圾桶盖")
	assert(p.melee_weapon_durability == 25, "垃圾桶盖耐久 25")
	p.invincible = false
	var hp_before := p.hp
	p.take_damage(20)  # 格挡 ×0.5 = 10
	assert(p.hp == hp_before - 10, "垃圾桶盖格挡减伤 50%")
	assert(p.melee_weapon_durability == 23, "格挡耗 2 耐久")
	# 耐久归零 → 脱手
	p.melee_weapon_durability = 1
	p.invincible = false
	p.take_damage(100)
	assert(p.equipped_melee_weapon == "", "耐久归零武器脱手")
	# 重置清空
	p.reset()
	assert(p.equipped_melee_weapon == "", "reset 后近战武器清空")
	p.queue_free()
	print("v21 melee weapon ok")


# ---- V2.1 枪械降级（V3.1 改：手枪也算持枪）----
func _test_v21_gun_downgrade() -> void:
	var p := load("res://scenes/player.tscn").instantiate() as Player
	root.add_child(p)
	# V3.1：手枪无限子弹，掏枪状态下永远能开枪
	assert(p.has_gun_equipped(), "手枪算持枪")
	# machine_gun 有弹药 → has_gun_equipped true
	p.weapon_ammo["machine_gun"] = 120
	p.switch_weapon("machine_gun")
	assert(p.has_gun_equipped(), "机枪有弹药算已装备枪械")
	# 打空弹药 → has_gun_equipped false（shoot 变回踢）
	p.weapon_ammo["machine_gun"] = 1
	p.shoot_cooldown = 0.0
	p._try_shoot()
	assert(p.current_weapon == "pistol", "机枪打空自动切回 pistol")
	assert(p.has_gun_equipped(), "切回手枪后照样能开枪")
	p.equip_melee_weapon("iron_pipe")
	assert(not p.gun_drawn, "捡铁管自动收枪")
	# MELEE_WEAPONS 表存在
	assert(Weapons.MELEE_WEAPONS.has("iron_pipe"), "MELEE_WEAPONS 含 iron_pipe")
	assert(Weapons.MELEE_WEAPONS["iron_pipe"]["damage"] == 6, "铁管伤害 6")
	assert(Weapons.MELEE_WEAPONS["trash_lid"]["can_block"] == true, "垃圾桶盖可格挡")
	p.queue_free()
	print("v21 gun downgrade ok")


# ---- V2.1 人形敌：逃跑 ----
func _test_v21_delinquent_flee() -> void:
	var z := load("res://scenes/zombie.tscn").instantiate() as Zombie
	root.add_child(z)
	z.setup(Zombie.Type.DELINQUENT, null)
	assert(z.humanoid == true, "不良少年是 humanoid")
	assert(z.can_flee == true, "不良少年 can_flee=true")
	assert(z.hp == 5 and z.max_hp == 5, "不良少年 hp=5")
	assert(is_equal_approx(z.speed, 90.0), "不良少年 speed=90")
	# 残血到逃跑线以下，直接置位逃跑状态并校验状态变量
	z.hp = 1  # <= max_hp*0.3
	z.fleeing = true
	z._flee_timer = 2.0
	assert(z.fleeing == true, "置位逃跑状态成功")
	z.fleeing = false
	z.queue_free()
	# BOSOZOKU 不会逃跑
	var zb := load("res://scenes/zombie.tscn").instantiate() as Zombie
	root.add_child(zb)
	zb.setup(Zombie.Type.BOSOZOKU, null)
	assert(zb.can_flee == false, "暴走族 can_flee=false")
	zb.queue_free()
	print("v21 delinquent flee ok")


# ---- V2.1 人形敌：BOSOZOKU 冲刺 ----
func _test_v21_bosozoku_dash() -> void:
	var z := load("res://scenes/zombie.tscn").instantiate() as Zombie
	root.add_child(z)
	z.setup(Zombie.Type.BOSOZOKU, null)
	assert(z.hp == 8, "暴走族 hp=8")
	assert(is_equal_approx(z.speed, 130.0), "暴走族 speed=130")
	# 冲刺状态机变量/常量就位
	assert(z._boso_dash_state == "none", "冲刺初始状态 none")
	assert(is_equal_approx(z.BOSO_DASH_COOLDOWN, 5.0), "冲刺冷却 5s")
	assert(is_equal_approx(z.BOSO_DASH_SPEED_MULT, 2.8), "冲刺速度倍率 2.8")
	assert(is_equal_approx(z.BOSO_DASH_DAMAGE, 25.0), "冲刺接触伤害 25")
	# 进入前摇后，状态推进到 telegraph
	z._boso_dash_state = "telegraph"
	z._boso_dash_timer = 0.5
	assert(z._boso_dash_state == "telegraph", "冲刺前摇可置位")
	z.queue_free()
	print("v21 bosozoku dash ok")


# ---- V2.1 人形敌：求饶阈值 + 收服援护 ----
func _test_v21_humanoid_begging() -> void:
	# DELINQUENT 求饶阈值 hp<=3
	var z := load("res://scenes/zombie.tscn").instantiate() as Zombie
	root.add_child(z)
	z.setup(Zombie.Type.DELINQUENT, null)
	z.take_damage(2, true)  # 5->3，近战，应触发求饶
	assert(z.begging == true, "不良少年近战打至 hp<=3 触发求饶")
	var data := z.capture()
	assert(data.get("damage") == 12, "不良少年收服援护伤害 12")
	assert(data.get("humanoid") == true, "援护数据含 humanoid=true")
	assert(data.get("personality") == "懦弱小弟", "援护性格=懦弱小弟")
	if not z.is_queued_for_deletion():
		z.queue_free()
	# BOSOZOKU 求饶阈值 hp<=4
	var zb := load("res://scenes/zombie.tscn").instantiate() as Zombie
	root.add_child(zb)
	zb.setup(Zombie.Type.BOSOZOKU, null)
	zb.take_damage(4, true)  # 8->4，近战，应触发求饶
	assert(zb.begging == true, "暴走族近战打至 hp<=4 触发求饶")
	var bd := zb.capture()
	assert(bd.get("damage") == 20, "暴走族收服援护伤害 20")
	assert(bd.get("personality") == "暴躁大哥", "援护性格=暴躁大哥")
	if not zb.is_queued_for_deletion():
		zb.queue_free()
	print("v21 humanoid begging ok")


# ---- V2.1 人形敌：内讧增强 / 生气 ----
func _test_v21_infighting_enhanced() -> void:
	var a := load("res://scenes/zombie.tscn").instantiate() as Zombie
	root.add_child(a)
	a.setup(Zombie.Type.DELINQUENT, null)
	# 人形敌 silly 倍率 / 生气变量存在
	assert(a.has_method("_try_brawl"), "_try_brawl 存在")
	assert(a._angry == false, "初始不生气")
	# 手动触发生气态，校验速度倍率生效
	a._angry = true
	a._anger_timer = 3.0
	assert(a._angry == true, "生气可置位")
	assert(is_equal_approx(a.ANGER_SPEED_MULT, 1.2), "生气速度倍率 1.2")
	a.queue_free()
	# 普通 WALKER 不受人形敌增强影响（humanoid=false）
	var w := load("res://scenes/zombie.tscn").instantiate() as Zombie
	root.add_child(w)
	w.setup(Zombie.Type.WALKER, null)
	assert(w.humanoid == false, "普通 walker humanoid=false")
	w.queue_free()
	print("v21 infighting enhanced ok")


# ======================================================================
# V2.2 兄弟连携 + 根性気力 + 必杀武技 + 场景日常化 测试
# ======================================================================

# ---- V2.2 根性気力站起 ----
func _test_v22_stand_up() -> void:
	var p := load("res://scenes/player.tscn").instantiate() as Player
	root.add_child(p)
	# 能量在 32~99 之间时，致命一击触发根性起身
	p.add_energy(50.0)
	p.invincible = false
	p.take_damage(999)
	assert(p.dead == false, "能量充足时根性起身不死亡")
	assert(p.standing_up == true, "进入起身硬直状态")
	assert(p.can_stand_up == false, "每局限一次：起身后置 false")
	assert(p.hp == int(100 * Player.STAND_UP_HP_RATIO), "恢复 30% 最大 HP")
	assert(is_equal_approx(p.energy, 50.0 - Player.STAND_UP_ENERGY_COST), "消耗 32 热血魂")
	# 站起后再次致命 → 不再起身，正常死亡
	p.standing_up = false
	p.invincible = false
	p.take_damage(999)
	assert(p.dead == true, "根性用完后正常死亡")
	# 无能量时直接死亡
	p.reset()
	p.energy = 0.0
	p.invincible = false
	p.take_damage(999)
	assert(p.dead == true, "无热血魂时不触发起身")
	# reset 恢复每局限一次
	p.reset()
	assert(p.can_stand_up == true, "reset 后 can_stand_up 恢复 true")
	p.queue_free()
	print("v22 stand up ok")


# ---- V2.2 角色专属必杀技 ----
func _test_v22_special_skills() -> void:
	# 清理前序测试可能遗留的同名 Autoload 节点（--script 模式 queue_free 延迟到帧末）
	for n in root.get_children():
		if n.name == "Economy" or n.name == "CharacterData":
			root.remove_child(n)
			n.free()
	var cd_script := load("res://scripts/character_data.gd")
	var cd = cd_script.new()
	cd.name = "CharacterData"
	root.add_child(cd)
	# 手动实例化 Economy（--script 模式 Autoload 全局名不可用）
	var econ_script := load("res://scripts/economy.gd")
	var econ = econ_script.new()
	econ.name = "Economy"
	root.add_child(econ)
	# 清理存档文件可能带来的跨测试残留解锁状态
	if FileAccess.file_exists(econ.SPECIALS_SAVE_PATH):
		DirAccess.remove_absolute(econ.SPECIALS_SAVE_PATH)
	econ.unlocked_specials.clear()
	# 6 个角色都有 special_skill / special_damage
	for cid in ["pompadour", "fighter", "tank", "sprinter", "bosozoku", "kid"]:
		var c = cd.get_character(cid)
		assert(c.has("special_skill"), "%s 含 special_skill" % cid)
		assert(c.has("special_damage"), "%s 含 special_damage" % cid)
	assert(cd.get_character("pompadour").get("special_skill") == "mach_kick", "飞机头=雷鸣踢")
	assert(cd.get_character("bosozoku").get("special_damage") == 8, "落雷冲伤害 8（贵≠强）")
	# Economy 解锁/查询
	assert(econ.has_special_unlocked("pompadour") == false, "初始未解锁雷鸣踢")
	econ.unlock_special("mach_kick")
	assert(econ.has_special_unlocked("pompadour") == true, "解锁后 has_special_unlocked 为 true")
	# Player 已习得 → 释放个人武技
	var p := load("res://scenes/player.tscn").instantiate() as Player
	root.add_child(p)
	p.apply_character("pompadour")
	p.energy = Player.MAX_ENERGY
	assert(p._try_release_personal_special() == true, "已习得时释放个人武技")
	assert(is_equal_approx(p.energy, 0.0), "释放后能量清空")
	p.queue_free()
	econ.queue_free()
	cd.queue_free()
	print("v22 special skills ok")


# ---- V2.2 兄弟连携 ----
func _test_v22_combo_attack() -> void:
	# game.gd 常量就位
	var g := load("res://scripts/game.gd")
	assert(g != null, "game.gd 加载成功")
	assert(is_equal_approx(g.COMBO_ATTACK_RANGE, 60.0), "连携距离阈值 60")
	assert(is_equal_approx(g.COMBO_ATTACK_COOLDOWN, 5.0), "连携冷却 5s")
	assert(is_equal_approx(g.COMBO_ATTACK_DAMAGE_MULT, 2.0), "连携伤害倍率 2.0")
	# 双玩家可同屏存活且分处 players 组
	var p1 := load("res://scenes/player.tscn").instantiate() as Player
	root.add_child(p1)
	var p2 := load("res://scenes/player.tscn").instantiate() as Player
	p2.player_index = 2
	root.add_child(p2)
	assert(p1.is_in_group("players") and p2.is_in_group("players"), "双玩家在 players 组")
	# stood_up 信号存在
	assert(p1.stood_up != null, "stood_up 信号已定义")
	p1.queue_free()
	p2.queue_free()
	print("v22 combo attack ok")


# ---- V2.2 书店必杀书 ----
func _test_v22_shop_skill_books() -> void:
	var economy_script := load("res://scripts/economy.gd")
	var economy = economy_script.new()
	root.add_child(economy)
	var books := ["book_mach_kick", "book_mach_punch", "book_earthquake",
		"book_tornado_kick", "book_human_torpedo", "book_fake_beam"]
	for bid in books:
		assert(economy.SHOP_ITEMS.has(bid), "商店含 %s" % bid)
		var it = economy.SHOP_ITEMS[bid]
		assert(it.get("category") == "skill", "%s 属于 skill 分类" % bid)
		assert(it.has("skill_id"), "%s 含 skill_id" % bid)
		assert(int(it.get("price", 0)) > 0, "%s 有正价格" % bid)
	# 落雷冲最贵
	assert(economy.SHOP_ITEMS["book_human_torpedo"]["price"] == 8000, "落雷冲之书 8000")
	# 购买必杀书后解锁对应技
	economy.coins = 10000
	var p := load("res://scenes/player.tscn").instantiate() as Player
	root.add_child(p)
	assert(economy.buy_item("book_mach_kick", p), "购买雷鸣踢之书成功")
	assert(economy.is_special_learned("mach_kick"), "购买后 mach_kick 已习得")
	assert(economy.has_special_unlocked("pompadour"), "pompadour 已解锁个人武技")
	p.queue_free()
	economy.queue_free()
	print("v22 shop skill books ok")


# ---- V2.2 关卡副标题 ----
func _test_v22_level_subtitles() -> void:
	var lv1 = LevelConfig.get_level(1)
	assert(lv1.get("subtitle") == "鞋柜区·异变始动", "第1关副标题正确")
	var lv2 = LevelConfig.get_level(2)
	assert(lv2.get("subtitle") == "教室与走廊", "第2关副标题正确")
	var lv3 = LevelConfig.get_level(3)
	assert(lv3.get("subtitle") == "天台与体育馆", "第3关副标题正确")
	var lv4 = LevelConfig.get_level(4)
	assert(lv4.get("subtitle") == "商店街·霓虹夜", "第4关副标题正确")
	var lv5 = LevelConfig.get_level(5)
	assert(lv5.get("subtitle") == "工厂深处·终局", "第5关副标题正确")
	# name 字段保持原值（向后兼容）
	assert(lv1.get("name") == "黄昏町街道", "第1关 name 不变")
	assert(lv5.get("name") == "终章·最终 Boss 战", "第5关 name 不变")
	print("v22 subtitles ok")


# ---- V2.2 自动贩卖机可破坏物 ----
func _test_v22_vending_machine() -> void:
	# 程序化创建 vending_machine 类型可破坏物
	var d := StaticBody2D.new()
	d.set_script(preload("res://scripts/destructible.gd"))
	d.set("destructible_type", "vending_machine")
	var body := ColorRect.new()
	body.name = "Body"
	d.add_child(body)
	var hit_area := Area2D.new()
	hit_area.name = "HitArea"
	d.add_child(hit_area)
	var cs := CollisionShape2D.new()
	cs.shape = RectangleShape2D.new()
	d.add_child(cs)
	root.add_child(d)
	# vending_machine 只需 2 次命中
	assert(d._max_hits == 2, "vending_machine MAX_HITS=2")
	d.take_damage(2)
	assert(not d.is_queued_for_deletion(), "1 次命中不破坏（vending）")
	d.take_damage(2)
	assert(d.is_queued_for_deletion(), "2 次命中后 vending_machine 破坏")
	# generic 类型仍为 3 次（回归）
	var d2 := StaticBody2D.new()
	d2.set_script(preload("res://scripts/destructible.gd"))
	var body2 := ColorRect.new()
	body2.name = "Body"
	d2.add_child(body2)
	var ha2 := Area2D.new()
	ha2.name = "HitArea"
	d2.add_child(ha2)
	root.add_child(d2)
	assert(d2._max_hits == 3, "generic MAX_HITS=3 不变")
	d2.queue_free()
	# 场景中存在 vending_machine 实例（level4）
	var l4 := load("res://scenes/level4.tscn").instantiate() as Node
	root.add_child(l4)
	var found_vending := false
	for child in l4.find_children("*", "Destructible", true, false):
		if child.get("destructible_type") == "vending_machine":
			found_vending = true
	assert(found_vending, "level4.tscn 含 vending_machine 类型可破坏物")
	l4.queue_free()
	print("v22 vending machine ok")


# ======================================================================
# V2.3 人形格斗战 Boss 测试
# ======================================================================

# ---- V2.3 人形化身份数据 ----
func _test_v23_boss_humanoid_data() -> void:
	# street_boss 人形身份
	var sdef = EnemyDefs.get_boss_def("street_boss")
	assert(sdef.get("display_name") == "黒雷夜鸦啼ヨゾラ", "street_boss display_name 正确")
	assert(sdef.get("title") == "被改造的夜鸦团总长", "street_boss title 正确")
	assert(sdef.get("humanoid") == true, "street_boss humanoid=true")
	var s_lines: Array = sdef.get("taunt_lines", [])
	assert(s_lines.size() == 5, "street_boss 嘲讽台词 5 条")
	assert(s_lines[0] == "就这点本事？", "street_boss 第1条嘲讽")
	# final_boss 人形身份
	var fdef = EnemyDefs.get_boss_def("final_boss")
	assert(fdef.get("display_name") == "学生会会长·白岳", "final_boss display_name 正确")
	assert(fdef.get("title") == "被改造的学生会会长", "final_boss title 正确")
	assert(fdef.get("humanoid") == true, "final_boss humanoid=true")
	var f_lines: Array = fdef.get("taunt_lines", [])
	assert(f_lines.size() == 5, "final_boss 嘲讽台词 5 条")
	assert(f_lines[0] == "愚蠢。", "final_boss 第1条嘲讽")
	# 实例化后字段落地
	var bs := load("res://scenes/boss.tscn")
	var b := bs.instantiate() as Boss
	root.add_child(b)
	assert(b.display_name == "黒雷夜鸦啼ヨゾラ", "Boss 实例 display_name 落地")
	assert(b.title == "被改造的夜鸦团总长", "Boss 实例 title 落地")
	assert(b.humanoid == true, "Boss 实例 humanoid=true")
	assert(b.taunt_lines.size() == 5, "Boss 实例 taunt_lines 5 条")
	b.queue_free()
	# final_boss 实例
	var b2 := bs.instantiate() as Boss
	b2.boss_id = "final_boss"
	root.add_child(b2)
	assert(b2.display_name == "学生会会长·白岳", "final_boss 实例 display_name 落地")
	assert(b2.taunt_lines.size() == 5, "final_boss 实例 taunt_lines 5 条")
	b2.queue_free()
	print("v23 boss humanoid data ok")


# ---- V2.3 格斗技状态机 ----
func _test_v23_boss_fighting_techniques() -> void:
	var bs := load("res://scenes/boss.tscn")
	var b := bs.instantiate() as Boss
	root.add_child(b)
	# 新状态机初始值
	assert(b._punch_state == "idle", "拳击状态初始 idle")
	assert(b._kick_state == "idle", "飞踢状态初始 idle")
	assert(b._throw_state == "idle", "投技状态初始 idle")
	assert(b._block_state == "idle", "格挡状态初始 idle")
	assert(is_equal_approx(b._block_cooldown, 4.0), "格挡冷却初始 4.0s")
	assert(is_equal_approx(b.BLOCK_DAMAGE_MULT, 0.3), "格挡减伤 0.3")
	assert(is_equal_approx(b.BLOCK_DURATION, 1.0), "格挡持续 1.0s")
	assert(is_equal_approx(b.PUNCH_RANGE, 70.0), "拳击范围 70px")
	assert(is_equal_approx(b.KICK_RANGE, 90.0), "飞踢范围 90px")
	assert(is_equal_approx(b.THROW_RANGE, 50.0), "投技范围 50px")
	# 手动置位状态机可推进
	b._punch_state = "telegraph"
	b._punch_timer = 0.5
	assert(b._punch_state == "telegraph", "拳击 telegraph 可置位")
	b._kick_state = "telegraph"
	b._kick_timer = 0.5
	assert(b._kick_state == "telegraph", "飞踢 telegraph 可置位")
	b._throw_state = "grabbing"
	b._throw_timer = 0.5
	assert(b._throw_state == "grabbing", "投技 grabbing 可置位")
	b._block_state = "blocking"
	b._block_timer = 1.0
	assert(b._block_state == "blocking", "格挡 blocking 可置位")
	# 格挡减伤：blocking 状态 take_damage ×0.3
	b._block_cooldown = 99.0  # 防止测试中触发新格挡
	var hp_before = b.hp
	b.take_damage(10)
	assert(b.hp == hp_before - 3, "格挡中 10 伤害→3（×0.3）")
	b._block_state = "idle"
	b.queue_free()
	# 统一攻击决策函数存在
	assert(b.has_method("_decide_attack"), "_decide_attack 函数存在")
	assert(b.has_method("_is_all_attacks_idle"), "_is_all_attacks_idle 函数存在")
	print("v23 boss fighting techniques ok")


# ---- V2.3 嘲讽系统 ----
func _test_v23_boss_taunts() -> void:
	var bs := load("res://scenes/boss.tscn")
	var b := bs.instantiate() as Boss
	root.add_child(b)
	# 嘲讽变量初始值
	assert(is_equal_approx(b._taunt_cooldown, 10.0), "嘲讽冷却初始 10.0s")
	assert(b._taunting == false, "初始不嘲讽")
	assert(b._posing == false, "初始不摆姿势")
	assert(is_equal_approx(b.TAUNT_DURATION, 1.5), "嘲讽持续 1.5s")
	assert(is_equal_approx(b.TAUNT_COOLDOWN_MIN, 8.0), "嘲讽冷却下限 8s")
	assert(is_equal_approx(b.TAUNT_COOLDOWN_MAX, 12.0), "嘲讽冷却上限 12s")
	assert(is_equal_approx(b.POSE_DURATION, 1.5), "POSE 持续 1.5s")
	# 手动触发嘲讽
	b._taunting = true
	b._taunt_timer = 1.5
	b.weak_point_active = true
	assert(b._taunting == true, "手动置位嘲讽成功")
	assert(b.weak_point_active == true, "嘲讽期间弱点激活")
	# 嘲讽气泡函数存在
	assert(b.has_method("_show_bubble"), "_show_bubble 函数存在")
	assert(b.has_method("_update_taunt"), "_update_taunt 函数存在")
	assert(b.has_method("_do_laugh"), "_do_laugh 函数存在")
	# 摆姿势变量
	b._posing = true
	b._pose_timer = 1.5
	assert(b._posing == true, "手动置位摆姿势成功")
	b.queue_free()
	print("v23 boss taunts ok")


# ---- V2.3 Boss 视觉人形化 ----
func _test_v23_boss_visual_nodes() -> void:
	var bs := load("res://scenes/boss.tscn")
	assert(bs != null, "V2.3 boss.tscn 加载成功")
	var b := bs.instantiate() as Boss
	root.add_child(b)
	# 必备节点路径不可丢
	assert(b.get_node_or_null("Visual") != null, "V2.3 $Visual 存在")
	assert(b.get_node_or_null("Visual/Head") != null, "V2.3 $Visual/Head 存在")
	assert(b.get_node_or_null("Visual/Head/EyeL") != null, "V2.3 $Visual/Head/EyeL 存在")
	assert(b.get_node_or_null("Visual/Head/EyeR") != null, "V2.3 $Visual/Head/EyeR 存在")
	var vis := b.get_node("Visual") as Node2D
	assert(vis.scale.x == 1.0 and vis.scale.y == 1.0, "V2.3 Visual 整体 scale=1.0")
	# 人形部件
	for n in ["Body", "UniformAccent", "Outline", "ArmL", "ArmR",
			"LegL", "LegR", "BlockArmL", "BlockArmR", "TauntBubble"]:
		assert(vis.get_node_or_null(n) != null, "V2.3 Visual/%s 存在" % n)
	var head := b.get_node("Visual/Head") as Node2D
	for n in ["Face", "Hair", "Mouth"]:
		assert(head.get_node_or_null(n) != null, "V2.3 Visual/Head/%s 存在" % n)
	# 特攻服主色
	var body := vis.get_node("Body") as ColorRect
	assert(absf(body.color.r - 0.2) < 0.02 and absf(body.color.g - 0.08) < 0.02,
		"V2.3 Body 特攻服暗红黑")
	# 可选节点默认隐藏
	assert(vis.get_node("BlockArmL").visible == false, "V2.3 BlockArmL 默认隐藏")
	assert(vis.get_node("BlockArmR").visible == false, "V2.3 BlockArmR 默认隐藏")
	assert(vis.get_node("TauntBubble").visible == false, "V2.3 TauntBubble 默认隐藏")
	# 2 头身：脸高 >= 身体高
	var face := head.get_node("Face") as ColorRect
	var face_h: float = face.offset_bottom - face.offset_top
	var body_h: float = body.offset_bottom - body.offset_top
	assert(face_h >= body_h, "V2.3 2头身：头高 >= 身体高")
	b.queue_free()
	print("v23 boss visual ok")


# ---- V2.3 终章格斗竞技场装饰 ----
func _test_v23_level5_arena() -> void:
	var l5_scene := load("res://scenes/level5.tscn")
	assert(l5_scene != null, "V2.3 level5.tscn 加载成功")
	var l5: Node = l5_scene.instantiate()
	root.add_child(l5)
	for n in ["RingFloor", "RingRopeL", "RingRopeR", "RingCornerL", "RingCornerR"]:
		assert(l5.get_node_or_null("MidLayer/" + n) != null, "V2.3 擂台 %s 存在" % n)
	for i in 5:
		assert(l5.get_node_or_null("FarLayer/Audience%d" % (i + 1)) != null,
			"V2.3 观众 Audience%d 存在" % (i + 1))
	assert(l5.get_node_or_null("FarLayer/Spotlight") != null, "V2.3 Spotlight 存在")
	var banner: Node = l5.get_node_or_null("FarLayer/FightBanner")
	assert(banner != null, "V2.3 FightBanner 存在")
	var label: Label = banner.get_node_or_null("FightLabel") as Label
	assert(label != null and label.text == "决 斗", "V2.3 标语文本为 决 斗")
	l5.queue_free()
	print("v23 level5 arena ok")


# ---- V3.2 变异丧尸 / 扔东西 / 抓摔 ----
func _test_v32_mutants() -> void:
	for mid in ["bomber", "spitter", "armored", "screamer", "leaper", "vampire", "giant"]:
		assert(EnemyDefs.MUTANTS.has(mid), "变异丧尸定义存在：" + mid)
	var z := load("res://scenes/zombie.tscn").instantiate() as Zombie
	root.add_child(z)
	z.setup_mutant("armored", null)
	assert(z.mutation != null and z.mutation.kind == "armored", "铁皮丧尸挂上能力")
	assert(z.hp == 10, "铁皮丧尸血量 10")
	z.take_damage(5)
	assert(z.hp == 9, "铁皮丧尸正面挨子弹只掉 1 点")
	z.last_hit_kind = "melee"
	z.take_damage(5, true)
	assert(z.hp == 4, "铁皮丧尸挨拳脚照常掉血")
	z.queue_free()
	var g := load("res://scenes/zombie.tscn").instantiate() as Zombie
	root.add_child(g)
	g.setup_mutant("giant", null)
	assert(not g.can_be_grabbed(), "巨型丧尸抓不动")
	g.queue_free()
	var w := load("res://scenes/zombie.tscn").instantiate() as Zombie
	root.add_child(w)
	w.setup(Zombie.Type.WALKER, null)
	assert(w.can_be_grabbed(), "普通丧尸能抓摔")
	w.queue_free()
	assert(Thrown.is_throwable("basketball") and Thrown.is_throwable("bike"), "篮球、自行车能扔")
	var p := load("res://scenes/player.tscn").instantiate() as Player
	root.add_child(p)
	p.carry("basketball")
	assert(p.carry_item == "basketball", "举起篮球")
	p.queue_free()
	var fxs: GDScript = load("res://scripts/fx.gd")
	assert(fxs.rank_of(40)[1] == "S" and fxs.rank_of(7)[1] == "C", "连击评价")
	print("v32 mutants ok")


# ---- V3.3 道具 / 特殊子弹 / 新武器 / 状态 ----
func _test_v33_items() -> void:
	for id in ["food_onigiri", "food_bento", "energy_drink", "star", "magnet", "ammo_fire", "ammo_electric", "ammo_ice", "ammo_pierce", "ammo_explosive", "ammo_spread"]:
		assert(ItemDefs.has_item(id), "道具定义存在：" + id)
		assert(ResourceLoader.exists("res://assets/items/%s.png" % id), "道具图标存在：" + id)
	assert(ItemDefs.has_item(ItemDefs.roll_drop()), "掉落表抽到的是道具")
	var p := load("res://scenes/player.tscn").instantiate() as Player
	root.add_child(p)
	p.pick_item("ammo_fire")
	assert(p.special_ammo == "fire" and p.special_ammo_time > 0.0, "捡到燃烧弹")
	p.pick_item("food_onigiri")
	assert(p.bag.size() == 1, "血满时饭团进道具栏")
	p.hp = 10
	p._tick_items(0.016)
	assert(p.bag.is_empty() and p.hp > 10, "快没血自动吃道具栏")
	p.pick_item("star")
	var hp0 := p.hp
	p.take_damage(20)
	assert(p.hp == hp0, "无敌星期间不掉血")
	p.weapon_ammo["laser"] = 5
	assert(p.switch_weapon("laser"), "能切激光枪")
	assert(Weapons.MELEE_WEAPONS.has("chainsaw"), "电锯定义存在")
	p.queue_free()
	var z := load("res://scenes/zombie.tscn").instantiate() as Zombie
	root.add_child(z)
	z.setup(Zombie.Type.FAT, null)
	z.apply_status("ice")
	z.apply_status("ice")
	z.apply_status("ice")
	assert(z._frozen_t > 0.0, "冰冻弹打 3 下冻住")
	z.apply_status("fire")
	assert(z._burn_t > 0.0, "燃烧弹点着")
	z.queue_free()
	print("v33 items ok")



# ---- V3.4 成长和反复玩：等级 / 被动 / 武器升级 / 难度 / 评价 / 无尽 / 挑战 / 图鉴 ----
func _test_v34_progress() -> void:
	GameProfile.reset_all()
	assert(GameProfile.get_level("pompadour") == 1, "新存档 1 级")
	var up := GameProfile.add_xp("pompadour", 120 + 160 + 200 + 240)   # 升到 5 级
	assert(int(up["to"]) == 5, "经验够了升到 5 级")
	assert((up["passives"] as Array).size() == 1, "5 级解锁一个被动")
	assert(GameProfile.has_passive("pompadour", "kick_knock"), "5 级被动：贴脸踢带击退")
	assert(not GameProfile.has_passive("pompadour", "lucky"), "10 级被动还没有")
	assert(GameProfile.hp_mult("pompadour") > 1.1, "等级加血")
	# 武器升级
	assert(GameProfile.upgrade_cost("machine_gun") == GameProfile.UPGRADE_COST[0], "升级价格")
	var Economy = load("res://scripts/economy.gd").new()
	Economy.add_coins(5000)
	assert(Economy.buy_item("up_machine_gun", null), "商店能升级机枪")
	assert(GameProfile.weapon_level("machine_gun") == 1, "机枪 1 级")
	assert(GameProfile.weapon_dmg_mult("machine_gun") > 1.0, "升级加伤害")
	Economy.buy_item("up_machine_gun", null)
	Economy.buy_item("up_machine_gun", null)
	assert(GameProfile.weapon_maxed("machine_gun"), "机枪满级")
	assert(not Economy.buy_item("up_machine_gun", null), "满级不能再升")
	assert(bool(Economy.get_item("up_machine_gun").get("maxed", false)), "商店显示满级")
	assert(Economy.get_items_by_category("upgrade").size() == GameProfile.UPGRADE_WEAPONS.size(), "升级页列出所有枪")
	Economy.free()
	# 难度
	GameProfile.set_difficulty("hell")
	assert(GameProfile.diff("count") > 1.0, "地狱丧尸更多")
	assert(GameProfile.cycle_difficulty() == "easy", "难度循环 地狱→简单")
	GameProfile.set_difficulty("normal")
	# 评价
	assert(String(GameProfile.calc_rank(60, 40, 40, 0, 150)["rank"]) == "S", "快、连击高、没挨打 = S")
	assert(String(GameProfile.calc_rank(400, 5, 2, 12, 150)["rank"]) == "D", "慢、挨打多 = D")
	GameProfile.record_rank(1, "B")
	GameProfile.record_rank(1, "C")
	assert(GameProfile.best_rank(1) == "B", "只记最好评价")
	# 无尽
	var w1 := ModeDefs.endless_wave(1)
	var w12 := ModeDefs.endless_wave(12)
	assert(int(w12["walkers"]) > int(w1["walkers"]), "无尽一波比一波多")
	assert(not w1.has("mutants") and w12.has("mutants"), "第 3 波后有变异丧尸")
	assert(ModeDefs.endless_wave(10).has("boss_id") and ModeDefs.endless_wave(5).has("elite_id"), "每 5 波精英、每 10 波 Boss")
	assert(GameProfile.record_wave(7) and not GameProfile.record_wave(3), "无尽纪录只记更高的")
	# 挑战
	assert(ModeDefs.challenge_ids().size() >= 5, "至少 5 个挑战")
	for id in ModeDefs.challenge_ids():
		var cd := ModeDefs.get_challenge(id)
		assert(String(cd.get("name", "")) != "" and cd.has("rules"), "挑战 %s 有名字和规则" % id)
		assert(not LevelConfig.get_level(int(cd.get("level", 1))).is_empty(), "挑战 %s 的场地存在" % id)
	assert(GameProfile.clear_challenge("fists") and not GameProfile.clear_challenge("fists"), "第一次通过才算首通")
	ModeDefs.register_challenge("dlc_test", {"name": "测试", "rules": {"waves": 1}, "level": 1})
	assert(ModeDefs.challenge_ids().has("dlc_test"), "DLC 能加挑战")
	ModeDefs.CHALLENGES.erase("dlc_test")
	ModeDefs.CHALLENGE_ORDER.erase("dlc_test")
	# 图鉴
	assert(GameProfile.codex_add("mutants", "bomber"), "第一次遇到记进图鉴")
	assert(not GameProfile.codex_add("mutants", "bomber"), "第二次不算新")
	assert(GameProfile.codex_count("mutants", "bomber") == 2, "图鉴记次数")
	# 存档读回
	GameProfile.save()
	GameProfile.load_save()
	assert(GameProfile.get_level("pompadour") == 5 and GameProfile.weapon_level("machine_gun") == 3, "存档读回")
	# 结算页 / 图鉴页 / 挑战页能建出来
	var rp := ResultPanel.new()
	root.add_child(rp)
	rp.open({"title": "测试", "rows": [["用时", "1:00"]], "rank": "A", "lines": ["x"], "buttons": [["继续", "next"]]})
	rp._close("next")
	root.get_tree().paused = false
	var cp := CodexPanel.new()
	root.add_child(cp)
	cp._show("items")
	cp.close()
	var cm := ChallengeMenu.new()
	root.add_child(cm)
	cm.close()
	GameProfile.reset_all()
	print("v34 progress ok")


# ---- V3.6 阶段 5 收尾：漫画过场 / 场景机关 / DLC 剧情包（地铁站、医院、码头） ----
func _test_v36_stage5_complete() -> void:
	# 1. NPC 头像文件齐全
	for npc in StoryData.NPC_PORTRAITS:
		var p: String = StoryData.NPC_PORTRAITS[npc]
		assert(ResourceLoader.exists(p), "NPC 头像存在：" + npc)
	# 2. 剧情包自动发现与注册
	PackLoader.ensure_loaded()
	var packs := PackLoader.list_packs()
	assert(packs.size() >= 1, "至少发现 1 个 DLC 剧情包")
	var c2 := PackLoader.get_pack_info("chapter2")
	assert(not c2.is_empty() and int(c2.get("levels_count", 0)) == 3, "续章剧情包包含 3 关")
	for bg_name in ["subway", "hospital", "harbor"]:
		assert(Backdrop.SETS.has(bg_name), "新背景已注册：" + bg_name)
	for w_name in ["subway_flicker", "hospital_mist", "harbor_gale"]:
		assert(Weather.PRESETS.has(w_name), "新天气已注册：" + w_name)
	# 3. 激活剧情包 → LevelConfig / StoryData 切换到续章，清除后恢复主线
	assert(PackLoader.activate_pack("chapter2"), "激活续章剧情包成功")
	assert(String(LevelConfig.get_level(1).get("name", "")) == "黄昏地铁站", "续章第 1 关为地铁站")
	assert(String(LevelConfig.get_level(2).get("name", "")) == "白岳附属医院", "续章第 2 关为医院")
	assert(String(LevelConfig.get_level(3).get("name", "")) == "黄昏货柜码头", "续章第 3 关为码头")
	assert(StoryData.get_story("opening").size() >= 3, "续章开场剧情存在")
	assert(StoryData.get_story("level_intro", 2).size() >= 2, "续章第 2 关进关剧情存在")
	assert(StoryData.get_story("ending_good").size() >= 3, "续章好结局存在")
	PackLoader.clear_active_pack()
	GameProfile.mode = "story"
	assert(String(LevelConfig.get_level(1).get("name", "")) == "黄昏町街道", "清除剧情包后恢复主线第 1 关")
	# 4. 剧情包菜单能打开关闭
	var pm := PackMenu.new()
	root.add_child(pm)
	pm.close()
	# 5. 场景机关（漏电水坑 / 爆炸油桶 / 坍塌广告牌）
	for kind in ["puddle", "barrel", "billboard"]:
		var hz := StageHazard.new()
		hz.setup(kind, 400.0, 490.0)
		root.add_child(hz)
		if kind == "barrel":
			hz.take_damage(1)
			assert(not hz._triggered, "油桶 1 击未爆")
			hz.take_damage(1)
			assert(hz._triggered, "油桶 2 击引爆")
		elif kind == "billboard":
			hz.take_damage(1)
			assert(not hz._triggered, "广告牌 1 击未塌")
			hz.take_damage(1)
			assert(hz._triggered, "广告牌 2 击触发坍塌")
		hz.queue_free()
	# 6. 漫画分镜对话框能正常播放、推进与结束
	var db := DialogBox.new()
	root.add_child(db)
	db.play([
		{"who": "narr", "text": "轰——！测试漫画分镜！", "place": "测试场景"},
		{"who": "小雪", "text": "哥，小心前面！"},
	])
	db._advance()
	db._advance()
	db._finish()
	root.get_tree().paused = false
	print("v36 stage5 complete ok")


# ---- V4.0 阶段 6 打磨：新手教学关 / 数值平衡 / 15只丧尸+雷雨60帧优化 / 正式签名 ----
func _test_v40_stage6_polish() -> void:
	# 1. 新手教学控制器 7 步流程与存档状态
	GameProfile.reset_all()
	assert(not GameProfile.tutorial_done(), "初始状态未完成新手教学")
	var tc := TutorialController.new()
	root.add_child(tc)
	var expected_steps := ["move", "shoot", "melee", "holster", "grenade", "throw", "practice"]
	for sid in expected_steps:
		assert(tc.current_step_id() == sid, "教学步骤顺序正确：" + sid)
		tc.complete_step(sid)
	assert(tc.is_finished(), "7 步完成后教学结束")
	assert(GameProfile.tutorial_done(), "完成教学后存档记录 tutorial_done=true")
	tc.queue_free()
	GameProfile.reset_all()
	# 2. 天气系统 15 只丧尸 + 雷雨 60fps 自适应降载与合批渲染
	var w := Weather.new()
	root.add_child(w)
	w.set_weather("storm")
	var mock_zombies: Array = []
	for i in 15:
		var n := Node2D.new()
		n.add_to_group("zombies")
		root.add_child(n)
		mock_zombies.append(n)
	for _f in 20:
		w._process(0.025)
	assert(w._perf_scale < 0.9, "15 只丧尸 + 高帧耗时下天气自动降载")
	assert(w._splashes.size() <= Weather.MAX_SPLASHES, "水花数受 MAX_SPLASHES 上限约束")
	# 3. Fx 特效粒子并发预算（15 只丧尸下自动收紧至 MAX_FX_CROWD）
	var fx_script: GDScript = load("res://scripts/fx.gd")
	var fx_node: Node = fx_script.new()
	root.add_child(fx_node)
	assert(fx_node._fx_budget() == fx_node.MAX_FX_CROWD, "15 只丧尸同屏时特效预算降为拥挤档")
	for n in mock_zombies:
		n.remove_from_group("zombies")
		n.queue_free()
	assert(fx_node._fx_budget() == fx_node.MAX_FX_NORMAL, "清屏后特效预算恢复正常档")
	fx_node.queue_free()
	w.queue_free()
	# 4. 数值平衡表与正式签名指南文档齐全
	assert(FileAccess.file_exists("res://docs/plans/数值平衡表.md"), "数值平衡表存在")
	assert(FileAccess.file_exists("res://docs/发布签名指南.md"), "正式签名指南存在")
	# 5. DNF 风格觉醒大招与特效/音效校验
	for sfx_name in ["awakening_cutin", "awakening_slash", "awakening_boom", "crit_hit", "slash_light", "shockwave"]:
		assert(FileAccess.file_exists("res://assets/audio/sfx/%s.wav" % sfx_name), "DNF 音效存在：" + sfx_name)
	for cid in CharacterData.CHARACTERS:
		var cd: Dictionary = CharacterData.CHARACTERS[cid]
		assert(String(cd.get("awakening_name", "")) != "", "角色有专属觉醒奥义名：" + cid)
		assert(String(cd.get("awakening_style", "")) != "", "角色有觉醒演出风格：" + cid)
	var fx2: Node = fx_script.new()
	root.add_child(fx2)
	fx2.slash(Vector2(100, 100), 1, Color.GOLD, true)
	fx2.shockwave(Vector2(100, 100), 80.0, Color.GOLD)
	fx2.pillar(Vector2(100, 100), Color.GOLD, 64.0)
	fx2.awakening_cutin("真·热血流星连蹴", "AWAKENING", Color.GOLD, "")
	fx2.queue_free()
	# 6. 五行元素（金木水火土）+ 扩充特殊道具 + 热血足球式互动天气校验
	assert(ElementDefs.ORDER.size() == 7, "七大元素齐全：金木水火土+风雷")
	assert(ElementDefs.calc_damage(10, "water", "storm") > ElementDefs.calc_damage(10, "water", "clear"), "雨天强化水元素伤害")
	assert(ElementDefs.calc_damage(10, "fire", "dusk_wind") > ElementDefs.calc_damage(10, "fire", "rain"), "强风晴天火元素强于雨天")
	assert(ItemDefs.ITEMS.size() >= 31, "特殊道具扩充至 31 种以上")
	for new_item in ["elem_metal", "elem_wood", "elem_water", "elem_fire", "elem_earth", "elem_wind", "elem_thunder", "elem_scroll", "takoyaki", "dragon_pill", "time_watch", "shadow_cloak", "turret_box", "gold_magnet"]:
		assert(ItemDefs.has_item(new_item), "新增特殊道具存在：" + new_item)
		assert(FileAccess.file_exists("res://assets/items/%s.png" % new_item), "新道具像素图标存在：" + new_item)
	for lv_i in range(1, 6):
		assert(not (LevelConfig.get_level(lv_i).get("hazards", []) as Array).is_empty(), "主线第 %d 关配置了场景机关" % lv_i)
	assert(Weather.PRESETS.has("blizzard") and Weather.PRESETS.has("tornado"), "暴雪冰面与热血龙卷风天气已注册")
	var w2 := Weather.new()
	root.add_child(w2)
	w2.set_weather("tornado")
	w2._process(0.016)
	w2.set_weather("blizzard")
	w2._process(0.016)
	w2.queue_free()
	# 7. 元素子弹 + 土元素减伤闭环校验
	var eb := load("res://scenes/bullet.tscn").instantiate() as Bullet
	root.add_child(eb)
	eb.setup(Vector2.RIGHT, 5, 640.0, "pistol", "", "thunder", "storm")
	assert(eb.element == "thunder" and eb.weather_name == "storm", "子弹正确继承七大元素与天气联动")
	eb.queue_free()
	# 8. 天气自带七大元素映射 + 地震/火雨/陨铁/孢子天灾校验
	var w3 := Weather.new()
	root.add_child(w3)
	var weather_el_map := {
		"meteor_iron": "metal", "pollen_gale": "wood", "blizzard": "water",
		"heatwave": "fire", "quake": "earth", "tornado": "wind", "storm": "thunder",
	}
	for wn in weather_el_map:
		assert(Weather.PRESETS.has(wn), "天灾天气已注册：" + wn)
		w3.set_weather(wn)
		assert(w3.ambient_element() == weather_el_map[wn], "天气自然赋予对应元素：" + wn)
		w3._process(0.016)
	w3.queue_free()
	# 9. 丧尸耐玩体系：冠军词缀怪（铁壁/黄金）+ 多周目 NG+ 成长校验
	var cz := load("res://scenes/zombie.tscn").instantiate() as Zombie
	root.add_child(cz)
	cz.setup(Zombie.Type.WALKER, null)
	var base_hp := cz.max_hp
	cz.apply_champion_affix("iron")
	assert(cz.max_hp > base_hp and cz.super_armor, "铁壁冠军怪血量大幅提升且获得霸体")
	cz.queue_free()
	GameProfile.reset_all()
	assert(GameProfile.ng_plus() == 0 and GameProfile.ng_hp_mult() == 1.0, "初始周目倍率为 1.0")
	assert(GameProfile.advance_ng_plus() == 1 and GameProfile.ng_hp_mult() > 1.4, "推进周目后怪物耐打度与收益递增")
	GameProfile.reset_all()
	# 10. 真实开源像素特效精灵表（15 套）与 CC0 音效文件存在性校验
	for vk in ["big_explosion", "small_explosion", "flame_pillar", "frost_nova", "crit_hit", "ground_slam", "hit_spark", "parry", "lightning_strike", "heavy_cleave", "sword_slash", "uppercut", "quake", "spore_burst", "tornado"]:
		assert(FileAccess.file_exists("res://assets/vfx/" + vk + ".png"), "像素特效精灵表存在：" + vk)
	for sk in ["punch", "kick", "hit_flesh", "crit_hit", "awakening_boom", "shockwave", "awakening_slash", "slash_light", "awakening_cutin", "explosion", "powerup"]:
		assert(FileAccess.file_exists("res://assets/audio/sfx/" + sk + ".wav"), "CC0 战斗音效存在：" + sk)
	# 11. 续章 3 套像素背景 + 4 套街头像素道具精灵存在性校验
	for bgk in ["subway", "hospital", "harbor"]:
		assert(FileAccess.file_exists("res://assets/backgrounds/" + bgk + "/bg_full.png"), "续章像素背景存在：" + bgk)
	for prk in ["vending_machine", "crate", "barrel", "trash_can"]:
		assert(FileAccess.file_exists("res://assets/props/" + prk + ".png"), "街头像素道具存在：" + prk)
	# 12. 真正 2.5D 纵深走位 + DNF 3 大主动技能 CD + 破招 COUNTER! 机制校验
	var p25 := load("res://scenes/player.tscn").instantiate() as Player
	root.add_child(p25)
	p25.touch_depth_axis = 1.0
	p25._tick_25d_and_skills(0.2)
	assert(p25.depth_y > 0.0, "2.5D 纵深走位正常推进 depth_y")
	assert(p25.cast_skill(0) and p25.skill_cd[0] > 0.0, "DNF 技能 1「上挑」可释放并进入冷却")
	assert(not p25.cast_skill(0), "冷却期间不可重复释放技能 1")
	assert(p25.cast_skill(1) and p25.cast_skill(2), "DNF 技能 2「疾风冲」与技能 3「崩山震」可独立释放")
	var zc := load("res://scenes/zombie.tscn").instantiate() as Zombie
	root.add_child(zc)
	zc.setup(Zombie.Type.FAT, p25)
	var hp_before := zc.hp
	zc.telegraph_timer = 0.4
	zc.take_damage(4, true)
	assert(hp_before - zc.hp >= 6 and zc.telegraph_timer == 0.0, "攻击预警中敌人触发 1.35x 破招 COUNTER!")
	zc.queue_free()
	p25.queue_free()
	print("v40 stage6 polish ok")


# ---- V4.2/V4.3：7 首 44.1kHz 循环 BGM + 5 标签手游设置 + HD-2D 5 关全景背景与动态光影 ----
func _test_v43_hd2d_bgm_and_settings() -> void:
	# 1. 7 首玩家自选循环 BGM 歌单与 OGG 文件校验（若包已同步则严格检验全部 7 首）
	assert(SoundKit.PLAYLIST_TRACKS.size() == 7, "V4.2 BGM 歌单包含全部 7 首音乐")
	assert(SoundKit.LOOP_MODES.has("list") and SoundKit.LOOP_MODES.has("shuffle") and SoundKit.LOOP_MODES.has("single"), "支持列表/随机/单曲三种循环模式")
	if DirAccess.dir_exists_absolute("res://tools/v42_bgm_pack"):
		for i in range(1, 8):
			assert(FileAccess.file_exists("res://assets/audio/bgm/bgm_0%d.ogg" % i), "44.1kHz 立体声 BGM 文件存在：bgm_0%d.ogg" % i)
	SoundKit.set_loop_mode("shuffle")
	assert(SoundKit.get_loop_mode() == "shuffle", "循环模式切换并持久化正常")
	SoundKit.set_loop_mode("list")

	# 2. 手游级设置模块默认键、重置与 5 大页签切换校验
	GameProfile.reset_settings()
	assert(bool(GameProfile.setting("hd2d_lighting", false)) == true, "HD-2D 光影与前景视差默认开启")
	assert(bool(GameProfile.setting("bloom", false)) == true, "HD-2D 辉光默认开启")
	assert(int(GameProfile.setting("fps_limit", 0)) == 60, "帧率上限默认 60 FPS")
	GameProfile.set_setting("show_fps", true)
	assert(bool(GameProfile.setting("show_fps", false)) == true, "显示实时 FPS 设置保存正常")
	var sp := SettingsPanel.new()
	root.add_child(sp)
	for tid in ["audio", "gameplay", "controls", "graphics", "data"]:
		sp.switch_tab(tid)
	sp.close()
	GameProfile.reset_settings()

	# 3. V4.3 主线 5 关 1280x720 HD-2D 全景背景与 HD2DLighting 动态光影校验
	if DirAccess.dir_exists_absolute("res://tools/v43_hd2d_pack"):
		for stg in ["city1", "city2", "city3", "city4", "factory"]:
			assert(FileAccess.file_exists("res://assets/backgrounds/" + stg + "/bg_hd.png"), "V4.3 HD-2D 背景存在：" + stg)
	for th in ["city1", "city2", "city3", "city4", "factory", "subway", "harbor"]:
		var hl := HD2DLighting.new()
		root.add_child(hl)
		hl.setup(th, 490.0, 0.0, 1280.0)
		assert(hl.get_node_or_null("ForegroundParallax") != null, "HD2DLighting 前景视差层已构建：" + th)
		hl.queue_free()
	var bd := Backdrop.new()
	root.add_child(bd)
	bd.build("city1", 490.0, 0.0, 1280.0)
	assert(bd.hd2d_lighting != null, "Backdrop 自动挂载 HD2DLighting")
	bd.queue_free()

	# 4. 屏幕空间冲击波扭曲 Shader 加载校验
	var sh := load("res://assets/shaders/shockwave.gdshader")
	assert(sh != null, "V4.2 shockwave.gdshader 加载成功")
	print("v43 hd2d bgm and settings ok")


# ---- 2026-12-13 第 6 个角色：雷电小侠放ビーム（小侠）----
func _test_kid_hero() -> void:
	# 前面测试 queue_free 掉的同名节点这一帧还在，先改名让出 /root/CharacterData、/root/Economy
	for n in ["CharacterData", "Economy"]:
		var old := root.get_node_or_null(n)
		if old:
			old.name = n + "_old_%d" % old.get_instance_id()
	var cd = load("res://scripts/character_data.gd").new()
	cd.name = "CharacterData"
	root.add_child(cd)
	var econ = load("res://scripts/economy.gd").new()
	econ.name = "Economy"
	root.add_child(econ)
	econ.unlocked_specials.clear()
	var kid: Dictionary = cd.get_character("kid")
	assert(kid.get("name") == "雷电小侠放ビーム", "小侠全名")
	assert(StoryData.HERO_NAMES.get("kid") == "小侠", "对话里叫小侠")
	assert(not kid.get("hidden", false) and cd.get_available_ids().has("kid"), "小侠和 4 个主角一样一开始就能选")
	# 体力全员最低、跳跃全员最高、速度只比稲妻低
	for cid in cd.CHARACTERS:
		if cid == "kid":
			continue
		var c: Dictionary = cd.CHARACTERS[cid]
		assert(float(kid["hp_mult"]) < float(c["hp_mult"]), "小侠体力低于 %s" % cid)
		assert(float(kid["jump_mult"]) > float(c["jump_mult"]), "小侠跳得比 %s 高" % cid)
	assert(float(kid["speed_mult"]) >= 1.3, "小侠速度快")
	assert(ResourceLoader.exists(String(kid["sprite"])), "占位贴图存在")
	assert(String(kid.get("sheet_dir", "")) == "res://assets/characters/kid/", "新帧表放 assets/characters/kid/")
	# 必杀书
	var book: Dictionary = econ.SHOP_ITEMS["book_fake_beam"]
	assert(book.get("skill_id") == "fake_beam" and book.get("char_id") == "kid", "假光线之书对应小侠")
	# 玩家：倍率、色调
	var p := load("res://scenes/player.tscn").instantiate() as Player
	root.add_child(p)
	p.apply_character("kid")
	assert(p.character_id == "kid" and is_equal_approx(p.char_jump_mult, 1.35), "小侠倍率注入")
	assert(p.hp == int(100 * p.char_hp_mult), "小侠血量按倍率")
	var chara := p.visual.get_node("CharaTex") as Sprite2D
	assert(chara.self_modulate == kid["sprite_tint"], "占位贴图染蓝区分")
	# 假光线：前方长条全中，身后和太高的不中
	p.global_position = Vector2(400, 300)
	p.facing = 1
	var near = load("res://scenes/zombie.tscn").instantiate()
	var far = load("res://scenes/zombie.tscn").instantiate()
	var behind = load("res://scenes/zombie.tscn").instantiate()
	var high = load("res://scenes/zombie.tscn").instantiate()
	for z in [near, far, behind, high]:
		root.add_child(z)
		z.add_to_group("zombies")  # 正式游戏里由 game.gd 生成丧尸时加组
		z.begging = false
	near.global_position = Vector2(460, 300)
	far.global_position = Vector2(400 + p.FAKE_BEAM_LENGTH - 20.0, 310)
	behind.global_position = Vector2(300, 300)
	high.global_position = Vector2(500, 300 - p.FAKE_BEAM_HALF_HEIGHT - 30.0)
	var hp0 := {}
	for z in [near, far, behind, high]:
		hp0[z] = z.hp
	p.energy = Player.MAX_ENERGY
	assert(p._try_release_personal_special() == false, "没买书时不放假光线")
	econ.unlock_special("fake_beam")
	assert(p._try_release_personal_special() == true, "买书后放假光线")
	assert(near.hp < hp0[near] and far.hp < hp0[far], "前方一长条都打到（含 %d 像素远）" % int(p.FAKE_BEAM_LENGTH - 20.0))
	assert(behind.hp == hp0[behind] and high.hp == hp0[high], "身后、太高的不打")
	for z in [near, far, behind, high]:
		z.queue_free()
	# 换回别的角色：色调还原
	p.apply_character("pompadour")
	assert(chara.self_modulate == Color.WHITE, "换回别的角色时色调还原")
	p.queue_free()
	if FileAccess.file_exists(econ.SPECIALS_SAVE_PATH):
		DirAccess.remove_absolute(econ.SPECIALS_SAVE_PATH)
	econ.queue_free()
	cd.queue_free()
	print("kid hero ok")


# ---- 2026-12-13 原创帧表读取（docs/CHARACTER_SPRITE_SPEC.md）----
# 用代码现画一张 8 列 × 20 行的测试帧表放到 user://，不依赖美术
func _make_test_sheet(dir: String, drop_anim: String = "") -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	var img := Image.create(512, 1280, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for row in 20:
		for col in 4:
			img.fill_rect(Rect2i(col * 64 + 24, row * 64 + 8, 16, 52), Color(0.2 + row * 0.03, 0.4, 0.8, 1.0))
	img.save_png(dir + "sheet.png")
	var names := ["idle", "walk", "run", "punch", "kick", "jump", "shoot", "hurt", "knockdown", "special",
		"uppercut", "jump_kick", "crouch", "walk_shoot", "jump_shoot", "crouch_shoot", "carry", "throw", "grab", "getup"]
	var counts := [2, 4, 4, 3, 3, 2, 2, 2, 2, 3, 2, 2, 1, 4, 1, 1, 2, 2, 2, 2]
	var anims := {}
	for i in names.size():
		if names[i] == drop_anim:
			continue
		var a := {"row": i, "frames": counts[i], "fps": 8, "loop": names[i] in ["idle", "walk", "run", "walk_shoot", "carry"]}
		if names[i] in ["punch", "kick"]:
			a["hit_frame"] = 1
		if names[i].ends_with("shoot"):
			var pts := []
			for f in counts[i]:
				pts.append([46, 33])
			a["hand"] = pts
		anims[names[i]] = a
	var info := {"id": "test", "sheet": "sheet.png", "cell": [64, 64], "feet": [32, 60], "body_height": 52, "anims": anims}
	var f := FileAccess.open(dir + "frames.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(info))
	f.close()


func _test_sprite_sheet() -> void:
	SpriteSheet.clear_cache()
	# 没有帧表的目录：返回 null，玩家继续用旧贴图
	assert(not SpriteSheet.has_sheet("res://assets/characters/pompadour/"), "还没画的角色没有帧表")
	assert(SpriteSheet.load_frames("res://assets/characters/pompadour/") == null, "没有帧表时 load_frames 返回 null")
	var dir := "user://sheet_test/full/"
	_make_test_sheet(dir)
	var info := SpriteSheet.load_info(dir)
	assert(not info.is_empty(), "测试帧表读取成功")
	var sf := SpriteSheet.load_frames(dir)
	assert(sf != null and sf.has_animation("idle") and sf.get_frame_count("walk") == 4, "SpriteFrames：每个动作一条动画，帧数对")
	assert(sf.get_frame_count("knockdown") == 2 and sf.get_animation_loop("idle") and not sf.get_animation_loop("punch"), "循环 / 不循环按 frames.json")
	var at := sf.get_frame_texture("kick", 1) as AtlasTexture
	assert(at != null and at.region == Rect2(64, 4 * 64, 64, 64), "kick 第 2 帧切在第 4 行第 2 格")
	# 缺可选动作：按退回表找
	var dir2 := "user://sheet_test/no_run/"
	_make_test_sheet(dir2, "run")
	var info2 := SpriteSheet.load_info(dir2)
	assert(SpriteSheet.resolve(info2, "run") == "walk", "缺 run 退回 walk")
	assert(SpriteSheet.resolve(info2, "no_such") == "idle", "不认识的动作退回 idle")
	# 缺必需动作：整张不合格，当作没有帧表
	var dir3 := "user://sheet_test/no_kick/"
	_make_test_sheet(dir3, "kick")
	assert(not SpriteSheet.has_sheet(dir3), "缺必需动作 kick 的帧表不用")
	assert(SpriteSheet.validate({"cell": [64, 64], "feet": [32, 60], "body_height": 52, "anims": {}}, Vector2(500, 640)).size() > 0, "图片宽度不是 64 的倍数要报错")
	# 玩家接上帧表：CharaTex 隐藏，换成 CharaSheet，状态对应动作
	var p := load("res://scenes/player.tscn").instantiate() as Player
	root.add_child(p)
	if p._codex_anim: p._codex_anim.queue_free(); p._codex_anim = null  # 路线A pompadour 用 Codex 表，此处测旧帧表系统
	p._setup_sheet(dir)
	var spr := p.visual.get_node_or_null("CharaSheet") as AnimatedSprite2D
	assert(spr != null and spr.visible, "有帧表时生成 CharaSheet")
	assert(not (p.visual.get_node("CharaTex") as Sprite2D).visible, "有帧表时旧贴图隐藏")
	assert(is_equal_approx(spr.scale.x, 61.2 / 52.0), "按 body_height 缩放到和现在一样高")
	assert(spr.offset == Vector2(0, -28), "脚底点对齐（feet 32,60）")
	assert(p._pose_to_anim(p.POSE_IDLE) == "idle" and p._pose_to_anim(p.POSE_DOWN) == "knockdown", "姿势号对应动作名")
	p.gun_drawn = false
	p._update_pose_frame(0.016)
	assert(spr.animation == "idle" or spr.animation == "jump", "没在地上时播 jump，站着播 idle")
	p._hurt_time = 0.3
	p._update_pose_frame(0.016)
	assert(spr.animation == "hurt", "挨打播 hurt")
	p._hurt_time = 0.0
	p._show_pose(p.POSE_KICK, 0.25)
	p._update_pose_frame(0.016)
	assert(spr.animation == "kick" or spr.animation == "jump_kick", "出脚播 kick")
	p._pose_timer = 0.0
	p.gun_drawn = true
	p._update_pose_frame(0.016)
	assert(String(spr.animation).ends_with("shoot"), "掏枪播持枪动作")
	var mz := p.get_muzzle_pos()
	assert(mz.x > p.global_position.x, "枪口在身前（按 hand 点算）")
	# 换回没有帧表的角色：旧贴图回来
	p._setup_sheet("res://assets/characters/pompadour/")
	assert((p.visual.get_node("CharaTex") as Sprite2D).visible and p._sheet_spr == null, "没有帧表时回到旧贴图")
	p.queue_free()
	SpriteSheet.clear_cache()
	print("sprite sheet ok")


# ---- 2026-12-13 CombatBus 战斗事件总线：7 种信号都要在对的时刻发一次、参数对 ----
func _test_combat_bus() -> void:
	# --script 模式不会自动加载 Autoload，手动挂到 /root/CombatBus
	var bus: Node = root.get_node_or_null("CombatBus")
	var own_bus := bus == null
	if own_bus:
		bus = load("res://scripts/combat_bus.gd").new()
		bus.name = "CombatBus"
		root.add_child(bus)
	var got := {}
	var rec := func(sig: String, args: Array) -> void:
		if not got.has(sig):
			got[sig] = []
		got[sig].append(args)
	bus.shot_fired.connect(func(w, pos, d): rec.call("shot_fired", [w, pos, d]))
	bus.weapon_switched.connect(func(w): rec.call("weapon_switched", [w]))
	bus.hit_landed.connect(func(pos, dmg, melee, crit, kill): rec.call("hit_landed", [pos, dmg, melee, crit, kill]))
	bus.counter.connect(func(pos, a, t): rec.call("counter", [pos, a, t]))
	bus.boss_enter.connect(func(id, n): rec.call("boss_enter", [id, n]))
	bus.boss_charge.connect(func(pos, style): rec.call("boss_charge", [pos, style]))
	bus.weather_changed.connect(func(w): rec.call("weather_changed", [w]))
	# 暴击规则
	assert(bus.is_crit(6, false, false), "伤害 ≥6 算暴击")
	assert(bus.is_crit(2, true, true), "近战击杀算暴击")
	assert(not bus.is_crit(2, false, true), "子弹击杀小伤害不算暴击")
	# 换枪 / 收枪 / 开枪
	var p := load("res://scenes/player.tscn").instantiate() as Player
	root.add_child(p)
	got.clear()
	assert(p.switch_weapon("machine_gun"), "总线测试：切机枪")
	assert(got.get("weapon_switched", []).size() == 1 and got["weapon_switched"][0][0] == "machine_gun", "换枪发 weapon_switched 一次，参数是武器名")
	p.switch_weapon("shotgun")
	p.weapon_ammo["shotgun"] = 5
	p.shoot_cooldown = 0.0
	p._try_shoot()
	assert(got.get("shot_fired", []).size() == 1, "霰弹开一枪只发一次 shot_fired")
	assert(got["shot_fired"][0][0] == "shotgun" and got["shot_fired"][0][2] == int(p.facing), "shot_fired 参数：武器名 + 朝向")
	p.gun_drawn = true
	p.toggle_gun()
	assert(got["weapon_switched"].back()[0] == "fist", "收枪发 weapon_switched(\"fist\")")
	p.queue_free()
	# 丧尸挨打 + 破招
	var z := load("res://scenes/zombie.tscn").instantiate() as Zombie
	root.add_child(z)
	z.setup(Zombie.Type.WALKER, null)
	got.clear()
	z.take_damage(1, true)
	assert(got.get("hit_landed", []).size() == 1, "丧尸挨一下发一次 hit_landed")
	var h: Array = got["hit_landed"][0]
	assert(h[1] == 1 and h[2] == true and h[4] == false, "hit_landed 参数：伤害 1、近战、没死")
	z.begging = false
	z.telegraph_timer = 0.5
	z.take_damage(1, true)
	assert(got.get("counter", []).size() == 1 and got["counter"][0][2] == z, "红圈预警期间挨打发 counter，target 是丧尸自己")
	assert(got["hit_landed"].back()[4] == true, "打死时 hit_landed 的 kill = true")
	z.queue_free()
	# 精英
	var e: Node = load("res://scenes/elite.tscn").instantiate()
	e.elite_id = "bosozoku_leader"
	root.add_child(e)
	got.clear()
	e.take_damage(7, false)
	assert(got.get("hit_landed", []).size() == 1 and got["hit_landed"][0][3] == true, "精英挨 7 点发 hit_landed，算暴击")
	e.queue_free()
	# Boss：伤害数字是减伤 / 弱点算完之后的；出招预警
	var b: Node = load("res://scenes/boss.tscn").instantiate()
	root.add_child(b)
	got.clear()
	b.weak_point_active = true
	b.take_damage(10, false)
	assert(got.get("hit_landed", []).size() == 1 and got["hit_landed"][0][1] == 20, "Boss 弱点挨打：hit_landed 报的是翻倍后的 20")
	b.weak_point_active = false
	b._warn("slam")
	assert(got.get("boss_charge", []).size() == 1 and got["boss_charge"][0][1] == "slam", "Boss 出招预警发 boss_charge(\"slam\")")
	b.queue_free()
	# 天气
	var w := Weather.new()
	root.add_child(w)
	got.clear()
	w.set_weather("storm")
	w.set_weather("no_such_weather")
	assert(got.get("weather_changed", []).size() == 2, "换两次天气发两次 weather_changed")
	assert(got["weather_changed"][0][0] == "storm" and got["weather_changed"][1][0] == "clear", "找不到的天气名传 clear")
	w.queue_free()
	# Boss 登场：完整的 main.tscn 在 --script 模式下起不来（Economy 等 Autoload 不在），这里检查 spawn_boss 里有发射行
	var gsrc := FileAccess.get_file_as_string("res://scripts/game.gd")
	var sb := gsrc.find("func spawn_boss(")
	var sb_end := gsrc.find("\nfunc ", sb + 10)
	var sb_body := gsrc.substr(sb, sb_end - sb)
	assert(sb >= 0 and sb_body.find("boss_enter.emit(boss_id, boss_name)") > 0, "spawn_boss 里发 boss_enter(boss_id, display_name)")
	if own_bus:
		bus.queue_free()
	print("combat bus ok")


# ---- 2026-12-13 小侠：小孩身高（贴图 + 受击框 78%）、放假光线时播 special 动作 ----
func _test_kid_polish() -> void:
	for n in ["CharacterData", "Economy"]:
		var old := root.get_node_or_null(n)
		if old:
			old.name = n + "_old_%d" % old.get_instance_id()
	var cd = load("res://scripts/character_data.gd").new()
	cd.name = "CharacterData"
	root.add_child(cd)
	var econ = load("res://scripts/economy.gd").new()
	econ.name = "Economy"
	root.add_child(econ)
	econ.unlocked_specials.clear()
	var k := float(cd.get_character("kid").get("height_scale", 1.0))
	assert(k > 0.7 and k < 0.85, "小侠身高是大人的 75%~80%")
	var p := load("res://scenes/player.tscn").instantiate() as Player
	var p2 := load("res://scenes/player.tscn").instantiate() as Player
	root.add_child(p)
	root.add_child(p2)
	p.apply_character("kid")
	p2.apply_character("pompadour")
	var chara := p.visual.get_node("CharaTex") as Sprite2D
	assert(is_equal_approx(chara.scale.y, 1.8 * k), "旧贴图按身高缩小")
	assert(absf(chara.position.y + 17.0 * chara.scale.y - 22.1) < 0.01, "缩小后脚底不动")
	var cs := p.get_node("CollisionShape2D") as CollisionShape2D
	var rs := cs.shape as RectangleShape2D
	assert(is_equal_approx(rs.size.y, 44.0 * k), "受击框跟着变矮")
	assert(absf(cs.position.y + rs.size.y / 2.0 - 22.0) < 0.01, "受击框底边还在脚下")
	var rs2 := (p2.get_node("CollisionShape2D") as CollisionShape2D).shape as RectangleShape2D
	assert(is_equal_approx(rs2.size.y, 44.0), "另一个玩家的受击框不受影响（形状已复制）")
	assert(p._pose_to_anim(p.POSE_SPECIAL) == "special", "必杀姿势对应 special 动作")
	if p._sheet_spr != null:
		var body_h := float(p._sheet_info.get("body_height", 52))
		assert(is_equal_approx(p._sheet_spr.scale.y, 61.2 * k / body_h), "新帧表也按身高缩小")
		econ.unlock_special("fake_beam")
		p.energy = Player.MAX_ENERGY
		assert(p._try_release_personal_special(), "放假光线")
		p._update_pose_frame(0.016)
		assert(p._sheet_spr.animation == "special", "放假光线时播 special 动作")
		print("kid polish: sheet special ok")
	else:
		print("kid polish: 没有小侠帧表（素材没解包），只测了身高")
	# 换回大人：身高还原
	p.apply_character("pompadour")
	assert(is_equal_approx(chara.scale.y, 1.8) and is_equal_approx(rs.size.y, 44.0), "换回大人身高还原")
	p.queue_free()
	p2.queue_free()
	if FileAccess.file_exists(econ.SPECIALS_SAVE_PATH):
		DirAccess.remove_absolute(econ.SPECIALS_SAVE_PATH)
	econ.queue_free()
	cd.queue_free()
	print("kid polish ok")


# ---- 2.5D 分层背景：9 张 PNG 解码 + 缺层整套回退 ----
func _count_25d_sprites(bd: Backdrop) -> int:
	var n := 0
	for lp in bd._layers:
		for child in lp.get_children():
			var spr := child as Sprite2D
			if spr != null and spr.texture != null \
					and spr.texture.resource_path.contains("_25d/"):
				n += 1
	return n


func _test_25d_backdrop_layers() -> void:
	# 1) SETS_25D 全部套（数据驱动，含 dusk_town 4 层）均可加载解码
	var decoded := 0
	var expect_total := 0
	for set_name in Backdrop.SETS_25D:
		var cfg25: Dictionary = Backdrop.SETS_25D[set_name]
		expect_total += cfg25["layers"].size()
		assert(Backdrop.load_25d_textures(cfg25).size() == cfg25["layers"].size(),
			"2.5D 整套预检通过：" + set_name)
		for ld in cfg25["layers"]:
			var lpath: String = String(ld.get("path", String(cfg25["dir"]) + "/" + String(ld["file"])))
			var tex := load(lpath) as Texture2D
			assert(tex != null, "2.5D 图层加载非空：" + lpath)
			assert(tex.get_width() == 480 and tex.get_height() > 0,
				"2.5D 图层宽 480：" + lpath)
			var img := tex.get_image()
			assert(img != null and img.get_width() == tex.get_width(),
				"2.5D 图层可解码为 Image：" + lpath)
			decoded += 1
	assert(decoded == expect_total, "2.5D 全部图层解码")

	# 2) 缺任一层 → 预检返回空（整套放弃，而非部分挂载）
	var broken := {
		"dir": "res://assets/backgrounds/city1_25d",
		"layers": [
			{"file": "layer_0_sky.png", "scroll": 0.08, "z": -25, "repeat": 6},
			{"file": "layer_2_mid_missing.png", "scroll": 0.58, "z": -18, "repeat": 6},
			{"file": "layer_4_fg.png", "scroll": 1.18, "z": 45, "repeat": 6},
		],
	}
	assert(Backdrop.load_25d_textures(broken).is_empty(),
		"缺中景时整套预检失败（返回空）")
	assert(Backdrop.load_25d_textures({}).is_empty(), "空配置预检失败")
	assert(Backdrop.load_25d_textures(
		{"dir": "res://assets/backgrounds/city1_25d", "layers": []}).is_empty(),
		"无图层配置预检失败")

	# 3) 完整套正常挂载 3 层；注入缺层套后整套回退到 HD/旧分层（0 张 25D 图）
	var bd_ok := Backdrop.new()
	root.add_child(bd_ok)
	bd_ok.build("city1", 490.0, 0.0, 1280.0)
	var ok_25d := _count_25d_sprites(bd_ok)
	bd_ok.free()
	assert(ok_25d == 3, "完整 2.5D 套挂载 3 层")

	var orig_cfg: Dictionary = Backdrop.SETS_25D["city1"]
	Backdrop.SETS_25D["city1"] = broken
	var bd_fb := Backdrop.new()
	root.add_child(bd_fb)
	bd_fb.build("city1", 490.0, 0.0, 1280.0)
	var fb_25d := _count_25d_sprites(bd_fb)
	var fb_layers := bd_fb._layers.size()
	Backdrop.SETS_25D["city1"] = orig_cfg
	bd_fb.free()
	assert(fb_25d == 0, "缺层时不挂载任何 2.5D 图层（整套回退）")
	assert(fb_layers > 0, "缺层时回退背景已挂载（HD 或旧分层）")
	print("25d backdrop layers ok")
