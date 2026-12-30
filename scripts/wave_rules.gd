class_name WaveRules
extends RefCounted
## 波次导演纯规则：从 game.gd 刷怪节奏 / 波次推进 / 掉落 / 结算协调段
## 抽出的无场景、无 Autoload 判定与计算（第三阶段 B 路）。
##
## 约定与 domain_rules / mode_rules 一致：全 static 纯函数，不读
## GameProfile / Economy / HUD，状态由 game.gd 取好后以参数传入；
## 计时器、生成节点、发金币、横幅等副作用仍留在 game.gd。
## 数值、文案、判定顺序与抽取前原实现逐条一致；涉及 RNG 的判定
## 由调用方先取好随机数传入（或以 Callable 延迟取数），保证全局
## RNG 调用次数与顺序不变。


## 刷怪计时器一跳的动作（原 _spawn_zombie 前段判定）。
## 返回 "ignore"（过场/结束，不动计时器）/ "wave_done"（本波刷完，
## 停刷怪计时器并启动波间计时）/ "wait_cap"（同屏到上限，等下一跳）/
## "spawn"（刷一只）。alive_count_fn / max_alive_fn 只在走到同屏判定
## 时才调用，与原实现短路顺序一致。
static func spawn_tick_action(game_over: bool, level_transitioning: bool,
		alive_needed: int, alive_count_fn: Callable, max_alive_fn: Callable) -> String:
	if game_over or level_transitioning:
		return "ignore"
	if alive_needed <= 0:
		return "wave_done"
	if int(alive_count_fn.call()) >= int(max_alive_fn.call()):
		return "wait_cap"
	return "spawn"


## 出场方式（原 _pick_entrance）：r 为调用方取好的 randf()。
static func pick_entrance(r: float) -> String:
	if r < 0.22:
		return "rise"
	if r < 0.34:
		return "drop"
	return "walk"


## 冠军词缀野怪概率（原 _make_zombie：第 2 波起，封顶 0.38）。
## 教学模式的免刷与 randf() 取数仍由调用方短路控制。
static func champion_chance(wave: int, current_level: int, ng_plus: int) -> float:
	var chance := (0.14 + float(current_level) * 0.03 + float(ng_plus) * 0.06) if wave >= 2 else 0.0
	return minf(chance, 0.38)


## 刷怪缩放（原 _make_zombie）：耐打倍率套到基础血量，下限 4。
static func scaled_max_hp(base_max_hp: int, total_hp_mult: float) -> int:
	return maxi(4, int(round(float(base_max_hp) * total_hp_mult)))


## 刷怪缩放：速度的关卡成长倍率（每关 +4%，封顶 +20%），
## 难度速度倍率由调用方另乘。
static func speed_level_mult(current_level: int) -> float:
	return 1.0 + minf(float(maxi(current_level - 1, 0)) * 0.04, 0.20)


## 每波撒可扔道具的数量（原 _scatter_throwables：场上最多 3 样，
## 每波最多补 2 样）。
static func scatter_throwable_count(have: int) -> int:
	return maxi(0, mini(2, 3 - have))


## 尖叫丧尸叫同伴是否被同屏上限挡住（原 spawn_extra_zombies：
## 不占本波计数，但受同屏上限 +3 约束）。
static func extra_spawn_blocked(alive_count: int, max_alive: int) -> bool:
	return alive_count >= max_alive + 3


## 击杀金币掉落区间（原 _on_zombie_died 按丧尸类型 match）。
## ztype 为 Zombie.Type 序号（walker/runner/fat/delinquent/bosozoku）；
## 未知类型返回 (0, 0) 表示不掉（原 match 无默认分支）。
## randi_range 取数仍由调用方执行，RNG 顺序不变。
static func kill_coin_range(ztype: int) -> Vector2i:
	match ztype:
		0:
			return Vector2i(5, 10)
		1:
			return Vector2i(8, 15)
		2:
			return Vector2i(20, 40)
		3:
			return Vector2i(10, 18)
		4:
			return Vector2i(15, 28)
	return Vector2i(0, 0)


## 击杀掉枪概率（原 _on_zombie_died：精英/Boss 60%，普通 5%）。
static func gun_drop_chance(is_elite_or_boss: bool) -> float:
	return 0.6 if is_elite_or_boss else 0.05


## 玩家死亡后的结算协调判定（原 _on_player_died 后段）。
## 返回 "continue"（未双亡，继续游戏）/ "endless_end" / "challenge_end" /
## "rollback"（剧情第 2 关起回退上一关）/ "game_over"。
## 金钱惩罚、跳车、停计时器、发经验等副作用仍留在 game.gd，
## 且顺序与原实现一致（本判定在跳车兜底之后）。
static func player_death_action(p1_dead: bool, p2_dead: bool,
		mode: String, current_level: int) -> String:
	if not (p1_dead and p2_dead):
		return "continue"
	if mode == "endless":
		return "endless_end"
	if mode == "challenge":
		return "challenge_end"
	if current_level > 1:
		return "rollback"
	return "game_over"


## 图鉴武器 id 映射（原 _codex_item 前段）：weapon_ 前缀剥离、
## mg 归一为 machine_gun、近战道具直录；其余返回 ""，
## 调用方再走 ItemDefs.has_item 的道具图鉴分支。
static func codex_weapon_id(item_type: String) -> String:
	if item_type.begins_with("weapon_"):
		var w := item_type.substr(7)
		if w == "mg":
			w = "machine_gun"
		return w
	if item_type in ["chainsaw", "iron_pipe", "tire", "trash_lid"]:
		return item_type
	return ""


## 本关音乐名（原 _play_level_music）：无尽模式固定 endless，
## 其余用关卡配置 bgm（调用方取好，缺省 "street"）。
static func level_music_name(mode: String, cfg_bgm: String) -> String:
	if mode == "endless":
		return "endless"
	return cfg_bgm


## 波次开始横幅文案（原 _on_mode_wave_start）：无尽第 2 波起
## 显示「第 N 波」，其余返回 "" 表示不弹横幅。
static func wave_banner_text(mode: String, wave: int) -> String:
	if mode == "endless" and wave > 1:
		return "第 %d 波" % wave
	return ""


## 关卡第二段横幅文案（原 _start_wave segment 段）。
static func segment_banner_text(current_level: int, segment: String) -> String:
	return "第%d关·%s" % [current_level, segment]
