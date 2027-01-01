class_name DomainRules
extends RefCounted
## 领域纯规则：从 game.gd 抽出的无场景 / 无 Autoload 依赖判定与计算。
##
## 约定：
## - 全部 static 纯函数：不引用 Autoload、不 get_node、不 preload 场景、
##   不读存档、不直接调全局 RNG。外部状态（节点属性、难度倍率、模式、
##   随机数）一律由调用方（game.gd）取好后以参数传入。
## - 数值与判定顺序与抽取前的 game.gd 原实现逐条一致，本文件不做平衡调整。
## - 随机相关的函数通过 Callable 注入 randf / shuffle，调用方传入的
##   lambda 仍走全局 RNG，因此调用次数、顺序与抽取前完全相同。


## 敌对目标是否存活可打。state 键（缺省按 false / 0 处理）：
## valid, queued_for_deletion, is_node2d, has_take_damage,
## has_dying, dying, has_hp, hp,
## is_zombie, in_zombies, in_elites, in_boss
## 判定顺序与原 _is_alive_hostile 一致。
static func is_alive_hostile_state(state: Dictionary) -> bool:
	if not bool(state.get("valid", false)) or bool(state.get("queued_for_deletion", false)):
		return false
	if not bool(state.get("is_node2d", false)) or not bool(state.get("has_take_damage", false)):
		return false
	if bool(state.get("has_dying", false)) and bool(state.get("dying", false)):
		return false
	if bool(state.get("has_hp", false)) and int(state.get("hp", 0)) <= 0:
		return false
	return bool(state.get("is_zombie", false)) \
		or bool(state.get("in_zombies", false)) \
		or bool(state.get("in_elites", false)) \
		or bool(state.get("in_boss", false))


## 按 wave_config 构建本波丧尸类型队列并打散（原 _build_spawn_queue）。
## walker_type / runner_type / fat_type 由调用方传 Zombie.Type 枚举值，
## 本文件不引用 Zombie 类。变异怪仍以 String id 入队。
## randf_fn 每次调用须返回 [0,1) 浮点；shuffle_fn 收到队列 Array 并原地打散。
## RNG 调用点与原实现一一对应：extra 段每只 1 次（阈值 0.7）、
## 难度补齐段每只 1 次（阈值 0.6）、最后 shuffle 1 次；其余步骤不耗随机数。
static func build_spawn_queue(wc: Dictionary, crowd_mult: float, count_mult: float,
		walker_type: Variant, runner_type: Variant, fat_type: Variant,
		randf_fn: Callable, shuffle_fn: Callable) -> Array:
	var queue: Array = []
	for i in int(wc.get("walkers", 0)):
		queue.append(walker_type)
	for i in int(wc.get("runners", 0)):
		queue.append(runner_type)
	for i in int(wc.get("fat", 0)):
		queue.append(fat_type)
	# V3.2 一屏丧尸更多：普通丧尸数量 ×crowd_mult
	var extra := int(ceil(float(queue.size()) * (crowd_mult - 1.0)))
	for i in extra:
		queue.append(walker_type if float(randf_fn.call()) < 0.7 else runner_type)
	# V3.4 难度：普通丧尸数量 ×count_mult（至少 1 只）
	var want := maxi(1, int(round(float(queue.size()) * count_mult)))
	while queue.size() < want:
		queue.append(walker_type if float(randf_fn.call()) < 0.6 else runner_type)
	while queue.size() > want:
		queue.pop_back()
	# V3.2 变异丧尸：wave_config 里写 "mutants": {"bomber": 1, "spitter": 2}
	var mut: Dictionary = wc.get("mutants", {})
	for mid in mut:
		for i in int(mut[mid]):
			queue.append(String(mid))
	if shuffle_fn.is_valid():
		shuffle_fn.call(queue)
	return queue


## 同屏丧尸上限（原 _max_alive 的计算部分）。
## challenge_override 为真时直接返回 challenge_max，不看 wave_cfg；
## 否则大波（有 boss_id，或 mutants 里有 giant）上限 +3。
static func max_alive(base_max: int, challenge_override: bool, challenge_max: int,
		wave_cfg: Dictionary) -> int:
	if challenge_override:
		return challenge_max
	var m := base_max
	if String(wave_cfg.get("boss_id", "")) != "" \
			or (wave_cfg.has("mutants")
				and int((wave_cfg["mutants"] as Dictionary).get("giant", 0)) > 0):
		m += 3   # 大波
	return m


## 统计存活丧尸数（原 _alive_zombie_count 的计数部分）。
## states 每项键：is_zombie, dying, begging, queued_for_deletion。
## 只有 Zombie 本体计入；dying / begging / 待删除的不计。
static func count_alive_zombies(states: Array) -> int:
	var n := 0
	for s in states:
		var state: Dictionary = s
		if bool(state.get("is_zombie", false)) \
				and not bool(state.get("dying", false)) \
				and not bool(state.get("begging", false)) \
				and not bool(state.get("queued_for_deletion", false)):
			n += 1
	return n


## 掉落倍率（原 _drop_mult）：难度基础倍率，带 lucky 被动再 ×1.3。
static func drop_mult(base_mult: float, has_lucky: bool) -> float:
	var m := base_mult
	if has_lucky:
		m *= 1.3
	return m


## 丧尸耐打倍率（原 _zombie_toughness_mult）。
## tutorial 模式恒为 1.0；否则 2.0 × 关卡加成 × 波次加成 × pack 加成 × ng_hp_mult。
static func zombie_toughness_mult(mode: String, current_level: int, wave: int,
		ng_hp_mult: float) -> float:
	if mode == "tutorial":
		return 1.0
	var lv_bonus := 1.0 + float(maxi(current_level - 1, 0)) * 0.35
	var w_bonus := 1.0 + float(maxi(wave - 1, 0)) * 0.08
	var pack_bonus := 1.30 if mode == "pack" else 1.0
	return 2.0 * lv_bonus * w_bonus * pack_bonus * ng_hp_mult


## 挑战模式波次修正（原 _wave_cfg 的 challenge 分支后半段）：
## 去掉 boss / elite，rules 带 interval 时覆盖刷怪间隔。
## 与原实现一样原地修改并返回传入的 wc。
static func adjust_challenge_wave(wc: Dictionary, rules: Dictionary) -> Dictionary:
	wc.erase("boss_id")
	wc.erase("elite_id")
	if rules.has("interval"):
		wc["interval"] = float(rules["interval"])
	return wc


## 总波数选择（原 _total_waves）：无尽恒为 1000000（视为无限），
## 挑战用 rules 的 waves，剧情用关卡表的 story_total_waves。
static func total_waves(mode: String, challenge_waves: int, story_total_waves: int) -> int:
	match mode:
		"endless":
			return 1000000
		"challenge":
			return challenge_waves
	return story_total_waves


## 双人合体技触发条件（原 _check_combo_attack 的判定部分）：
## 冷却就绪、未结束/未过场、双人存活、距离 < attack_range、
## 双方 melee 时间差 <= melee_window。判定顺序与原实现一致。
static func can_trigger_combo(combo_cooldown: float, game_over: bool,
		level_transitioning: bool, p1_dead: bool, p2_dead: bool,
		distance: float, attack_range: float,
		p1_melee_time: float, p2_melee_time: float, melee_window: float) -> bool:
	if combo_cooldown > 0.0 or game_over or level_transitioning:
		return false
	if p1_dead or p2_dead:
		return false
	if distance >= attack_range:
		return false
	if absf(p1_melee_time - p2_melee_time) > melee_window:
		return false
	return true


## 暴击判定（原 combat_bus.gd 的 is_crit，规则归位领域层）：
## 伤害 >= 6，或近战击杀。fx 表现与 hit_landed 信号共用这一条。
static func is_crit(dmg: int, melee: bool, kill: bool) -> bool:
	return dmg >= 6 or (melee and kill)
