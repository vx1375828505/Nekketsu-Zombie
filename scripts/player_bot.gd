class_name PlayerBot
extends RefCounted
## bot 纯决策：从 player.gd 人机队友段抽出的无场景判定。
##
## 约定与其它规则层一致：全 static 纯函数，不遍历场景树、不读 Autoload；
## 场景遍历与过滤（组、dying、拾取物类型）仍在 player.gd，结果以候选
## Dictionary 数组传入；移动/攻击的实际执行（velocity、_try_*、冷却赋值）
## 仍在 player.gd，这里只输出意图。阈值、比较方向（严格 <）与抽取前原样。


## 最近目标：候选 {ref, dist_sq}，严格小于才替换（并列取先到者，与原遍历一致）。
static func pick_nearest(candidates: Array) -> Variant:
	var best: Variant = null
	var best_sq: float = INF
	for c in candidates:
		var sq := float(c["dist_sq"])
		if sq < best_sq:
			best_sq = sq
			best = c["ref"]
	return best


## 最优目标：候选 {ref, dist_sq, high_threat}；高威胁（精英/Boss/FAT）优先，
## 同级取最近；无高威胁才返回普通最近者。
static func pick_best_target(candidates: Array) -> Variant:
	var best_regular: Variant = null
	var best_regular_sq: float = INF
	var best_threat: Variant = null
	var best_threat_sq: float = INF
	for c in candidates:
		var sq := float(c["dist_sq"])
		if bool(c["high_threat"]):
			if sq < best_threat_sq:
				best_threat_sq = sq
				best_threat = c["ref"]
		else:
			if sq < best_regular_sq:
				best_regular_sq = sq
				best_regular = c["ref"]
	if best_threat != null:
		return best_threat
	return best_regular


## 集火目标：候选 {ref, dist, high_threat}（方向/300px 过滤已在 player 做），
## 初始上限 300 严格小于才入选，高威胁优先。
static func pick_focus_target(candidates: Array) -> Variant:
	var best: Variant = null
	var best_d: float = 300.0
	var best_threat: Variant = null
	var best_threat_d: float = 300.0
	for c in candidates:
		var d := float(c["dist"])
		if bool(c["high_threat"]):
			if d < best_threat_d:
				best_threat_d = d
				best_threat = c["ref"]
		else:
			if d < best_d:
				best_d = d
				best = c["ref"]
	if best_threat != null:
		return best_threat
	return best


## 近战武器拾取物：候选 {ref, dist}，120px 内最近者（严格小于）。
static func pick_weapon_pickup(candidates: Array) -> Variant:
	var best: Variant = null
	var best_d: float = 120.0
	for c in candidates:
		var d := float(c["dist"])
		if d < best_d:
			best_d = d
			best = c["ref"]
	return best


## 半径内存活敌对计数：distances 为已过滤（存活）目标到指定点的距离。
static func count_within(distances: Array, radius: float) -> int:
	var count := 0
	for d in distances:
		if float(d) < radius:
			count += 1
	return count


## P1 站定计时：|vx|<5 且在地面则累积，否则清零。
static func stationary_time(prev: float, delta: float, target_vx: float, target_on_floor: bool) -> float:
	if absf(target_vx) < 5.0 and target_on_floor:
		return prev + delta
	return 0.0


## 拾武器移动意图：横距 >20 才走向拾取物。facing=0 表示保持原朝向。
static func pickup_move(wdx: float) -> Dictionary:
	if absf(wdx) > 20.0:
		var dir := signf(wdx)
		return {"move_dir": dir, "facing": int(dir)}
	return {"move_dir": 0.0, "facing": 0}


## 生存撤退是否触发：有跟随目标、自身血量 <30%、高威胁在 150px 内。
static func retreat_due(target_valid: bool, hp: float, self_max_hp: float,
		has_danger: bool, danger_dist: float) -> bool:
	return target_valid and hp < self_max_hp * 0.3 and has_danger and danger_dist < 150.0


## 撤退移动意图：背离敌人跑、面朝来敌边退边打；与敌人同 x 时向左退。
static func retreat_move(self_x: float, danger_x: float) -> Dictionary:
	var away := signf(self_x - danger_x)
	if away == 0.0:
		away = -1.0
	return {"move_dir": away, "facing": -int(signf(away))}


## P1 是否需要救援：倒下 / 起身硬直 / 血量<30% 且附近有敌 / 被 ≥2 只包围。
static func rescue_needed(target_dead: bool, target_standing_up: bool,
		low_hp_with_enemy_near: bool, surrounded: bool) -> bool:
	return target_dead or target_standing_up or low_hp_with_enemy_near or surrounded


## 救援冲入移动意图：横距 >24 冲向 P1，否则停步面朝 P1。
static func rescue_move(dx: float) -> Dictionary:
	if absf(dx) > 24.0:
		var dir := signf(dx)
		return {"move_dir": dir, "facing": int(dir)}
	return {"move_dir": 0.0, "facing": int(signf(dx)) if dx != 0 else 0}


## 远程支援射击判定：目标在 (150, 350) 内、有枪、攻击冷却就绪。
static func ranged_support_shoot(dist: float, has_gun: bool, cooldown: float) -> bool:
	return dist < 350.0 and dist > 150.0 and has_gun and cooldown <= 0.0


## 侧移避险是否触发：高威胁在 100px 内且自身血量 <50%。
static func strafe_due(has_danger: bool, danger_dist: float, hp: float, self_max_hp: float) -> bool:
	return has_danger and danger_dist < 100.0 and hp < self_max_hp * 0.5


## 侧移移动意图：水平侧移拉开（0.8 倍速）、面朝敌人；同 x 时向右移。
static func strafe_move(self_x: float, danger_x: float) -> Dictionary:
	var away_x := signf(self_x - danger_x)
	if away_x == 0.0:
		away_x = 1.0
	return {"move_dir": away_x * 0.8, "facing": -int(away_x)}


## 集火行动意图：>200 靠拢、<60 近战停步、其余停步且 >150 时远程射击。
## 返回 {move_dir, action: ""/melee/shoot, set_cooldown}。
static func focus_action(fd: float, fdx: float, has_gun: bool, cooldown: float) -> Dictionary:
	if fd > 200.0:
		return {"move_dir": signf(fdx), "action": "", "set_cooldown": false}
	if fd < 60.0:
		return {"move_dir": 0.0, "action": "melee", "set_cooldown": false}
	if fd > 150.0 and has_gun and cooldown <= 0.0:
		return {"move_dir": 0.0, "action": "shoot", "set_cooldown": true}
	return {"move_dir": 0.0, "action": "", "set_cooldown": false}


## 自动攻击意图（兜底）：350 内且在面朝半平面才交战；<60 近战、
## <150 踢击、其余射击（踢/射需冷却就绪，触发后置冷却）。
## 350 内但背对时只转身进 attack 状态（engage=true、action=""）。
## 返回 {engage, action: ""/melee/kick/shoot, move_dir_set, move_dir, set_cooldown}。
static func auto_attack(dist: float, dot: float, has_gun: bool, cooldown: float) -> Dictionary:
	var out := {"engage": false, "action": "", "move_dir_set": false,
		"move_dir": 0.0, "set_cooldown": false}
	if dist < 350.0 and dot > 0.0:
		out["engage"] = true
		if dist < 60.0:
			out["action"] = "melee"
			out["move_dir_set"] = true
		elif dist < 150.0:
			if cooldown <= 0.0:
				out["action"] = "kick"
				out["set_cooldown"] = true
		elif has_gun and cooldown <= 0.0:
			out["action"] = "shoot"
			out["set_cooldown"] = true
	elif dist < 350.0:
		out["engage"] = true
	return out


## 跟随 P1 移动意图：站定 >1s 靠拢 80-100px 防守阵型；正常跟随最佳
## 80-150px，区间内正弦晃动走位。facing=0 表示保持原朝向。
static func follow_move(dx: float, stationary: float, bot_time: float,
		target_x: float, self_x: float) -> Dictionary:
	var d := absf(dx)
	if stationary > 1.0:
		if d > 100.0:
			var dir := signf(dx)
			return {"move_dir": dir, "facing": int(dir)}
		if d < 80.0:
			return {"move_dir": -signf(dx) * 0.4 if dx != 0 else 0.0,
				"facing": int(signf(dx)) if dx != 0 else 0}
		return {"move_dir": 0.0, "facing": 0}
	if d > 150.0:
		var dir2 := signf(dx)
		return {"move_dir": dir2, "facing": int(dir2)}
	if d < 60.0:
		return {"move_dir": -signf(dx) * 0.5 if dx != 0 else 0.0,
			"facing": int(signf(dx)) if dx != 0 else 0}
	var sway: float = sin(bot_time * 1.5) * 15.0
	var sway_dx: float = target_x + sway - self_x
	if absf(sway_dx) > 6.0:
		return {"move_dir": signf(sway_dx) * 0.5, "facing": int(signf(sway_dx))}
	return {"move_dir": 0.0, "facing": 0}


## 空中跳踢判定：不在地面、attack 状态、有目标且目标在下方。
static func jump_kick_due(on_floor: bool, state: String, has_target: bool,
		target_y: float, self_y: float) -> bool:
	return not on_floor and state == "attack" and has_target and target_y > self_y
