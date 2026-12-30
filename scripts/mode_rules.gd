class_name ModeRules
extends RefCounted
## 模式纯规则：从 game.gd 模式/挑战/结算段抽出的无场景、无 Autoload 判定与计算。
##
## 约定与 domain_rules 一致：全 static 纯函数，不读 GameProfile/Economy/HUD，
## 状态（rules、wave、kills、倍率、文案素材）由 game.gd 取好后以参数传入；
## 发金币/经验、存档、开结算页等副作用仍留在 game.gd。
## 数值、文案、判定顺序与抽取前原实现逐条一致（含 int/int 整除语义）。


## 挑战计时推进一帧（原 _tick_challenge 的 time_limit 段）。
## 返回 {time, ended, win}：无 time_limit 时原样返回且不 ended；
## 到时 ended=true，win 由 rules.survive 决定（生存挑战到时算赢）。
static func challenge_time_tick(rules: Dictionary, challenge_time: float, delta: float) -> Dictionary:
	if not rules.has("time_limit"):
		return {"time": challenge_time, "ended": false, "win": false}
	var t := challenge_time + delta
	if t >= float(rules["time_limit"]):
		return {"time": t, "ended": true, "win": bool(rules.get("survive", false))}
	return {"time": t, "ended": false, "win": false}


## 挑战击倒目标是否达成（原两处击杀回调里的同一判定）。
static func challenge_kill_target_reached(rules: Dictionary, challenge_kills: int) -> bool:
	return int(rules.get("kill_target", 0)) > 0 and challenge_kills >= int(rules["kill_target"])


## 无尽模式本波是否换天气（原 _on_mode_wave_start：wave>1 且每 5 波）。
static func endless_weather_due(wave: int) -> bool:
	return wave > 1 and (wave - 1) % 5 == 0


## 模式 HUD 文案（原 _update_mode_label 的 match 段）。
## challenge_name / pack_name 由调用方查好传入；未知模式返回 ""。
static func mode_label_text(mode: String, wave: int, best_wave: int,
		challenge_name: String, rules: Dictionary, challenge_time: float,
		challenge_kills: int, pack_name: String) -> String:
	match mode:
		"endless":
			return "无尽 第 %d 波   纪录 %d" % [maxi(wave, 1), best_wave]
		"challenge":
			var t := challenge_name
			if rules.has("time_limit"):
				t += "   剩 %d 秒" % int(ceil(maxf(float(rules["time_limit"]) - challenge_time, 0.0)))
			if int(rules.get("kill_target", 0)) > 0:
				t += "   击倒 %d/%d" % [challenge_kills, int(rules["kill_target"])]
			if rules.has("waves"):
				t += "   第 %d/%d 波" % [clampi(wave, 1, int(rules["waves"])), int(rules["waves"])]
			return t
		"tutorial":
			return "第 0 关 · 新手教学"
		"pack":
			return "剧情包 · %s" % pack_name
	return ""


## 用时文案（与 ResultPanel.fmt_time 同式，结算行纯构建用）。
static func format_time(sec: float) -> String:
	var s := int(sec)
	return "%d:%02d" % [s / 60, s % 60]


## 结算行构建（原 _result_rows）：顺序/文案不变。
static func result_rows(elapsed: float, kills: int, combo: int, hits: int,
		difficulty_name: String) -> Array:
	return [
		["用时", format_time(elapsed)],
		["击倒", str(kills)],
		["最高连击", str(combo)],
		["挨打", "%d 次" % hits],
		["难度", difficulty_name],
	]


## XP 结算行（原 _grant_xp 的文案段）：返回 {lines, leveled_up}，
## leveled_up 时由 game.gd 做 apply_character 回满血等副作用。
static func xp_lines(char_name: String, level_from: int, level_to: int,
		passives: Array) -> Dictionary:
	var lines: Array = []
	var leveled_up := level_to > level_from
	if leveled_up:
		lines.append("%s 升到 %d 级！血和攻击都变强了" % [char_name, level_to])
	for ps in passives:
		lines.append("解锁被动「%s」：%s" % [ps["name"], ps["desc"]])
	return {"lines": lines, "leveled_up": leveled_up}


## 关卡评级基准时间（原 _show_level_result 的 par）。
static func level_par_time(total_waves: int) -> float:
	return 40.0 + 14.0 * float(total_waves)


## 过关奖励（原 _show_level_result 的 coins/xp 计算）。
static func level_rewards(rank_coins: int, rank_xp: int, kills: int,
		coin_diff: float, reward_mult: float) -> Dictionary:
	return {
		"coins": int(round(float(rank_coins) * coin_diff * reward_mult)),
		"xp": int(round(float(rank_xp + kills) * reward_mult)),
	}


## 无尽结束奖励（原 _endless_end：金币 reached*20×难度，经验 reached*10+kills/2 整除）。
static func endless_rewards(reached_wave: int, kills: int, coin_diff: float) -> Dictionary:
	return {
		"coins": int(round(float(reached_wave * 20) * coin_diff)),
		"xp": reached_wave * 10 + kills / 2,
	}


## 无尽结算首行文案（新纪录 / 最高纪录）。
static func endless_record_line(new_best: bool, best_wave: int) -> String:
	return "新纪录！" if new_best else "最高纪录：第 %d 波" % best_wave


## 挑战胜利奖励（原 _challenge_end：首通全额、再通 1/5 整除；经验 60+kills/2 整除）。
static func challenge_rewards(reward_base: int, first_clear: bool, kills: int) -> Dictionary:
	return {
		"coins": reward_base if first_clear else reward_base / 5,
		"xp": 60 + kills / 2,
	}


## 挑战结算评级（无伤胜利才给 S，其余空）。
static func challenge_rank(win: bool, hits_taken: int) -> String:
	return "S" if win and hits_taken == 0 else ""
