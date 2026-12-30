class_name ModeDefs
extends RefCounted
# V3.4 玩法模式数据：无尽模式的波次生成 + 挑战关定义（DLC 可 register_challenge 加新挑战）

# ================= 无尽模式 =================
# 一波比一波多；第 3 波起混变异丧尸；每 5 波一个精英，每 10 波一个 Boss；每 5 波换天气。
const ENDLESS_MUTANTS := ["vampire", "bomber", "spitter", "armored", "screamer", "leaper", "giant"]
const ENDLESS_WEATHER := ["dusk_wind", "rain", "storm", "blizzard", "tornado", "quake", "heatwave", "meteor_iron", "pollen_gale", "neon_rain", "toxic_fog"]
const ENDLESS_ELITES := ["zombie_butcher", "bosozoku_leader"]
const ENDLESS_BOSSES := ["street_boss", "final_boss"]


static func endless_wave(n: int) -> Dictionary:
	n = maxi(n, 1)
	var wc := {
		"walkers": 3 + n,
		"runners": n / 2,
		"fat": n / 4,
		"interval": maxf(0.4, 1.3 - 0.05 * float(n)),
	}
	if n >= 3:
		var muts := {}
		var cnt := mini(1 + n / 4, 7)
		var pool: Array = ENDLESS_MUTANTS.slice(0, mini(2 + n / 2, ENDLESS_MUTANTS.size()))
		for i in cnt:
			var m: String = pool[(n * 7 + i * 3) % pool.size()]
			if m == "giant" and muts.has("giant"):
				continue
			muts[m] = int(muts.get(m, 0)) + 1
		wc["mutants"] = muts
	if n % 10 == 0:
		wc["boss_id"] = ENDLESS_BOSSES[(n / 10 - 1) % ENDLESS_BOSSES.size()]
	elif n % 5 == 0:
		wc["elite_id"] = ENDLESS_ELITES[((n / 5) / 2) % ENDLESS_ELITES.size()]
	return wc


static func endless_weather(n: int) -> String:
	var idx := maxi(n - 1, 0) / 5
	return ENDLESS_WEATHER[idx % ENDLESS_WEATHER.size()]


# ================= 挑战关 =================
# rules：
#   no_gun        枪被收走，只能拳脚 / 捡东西
#   inf_grenades  手雷无限
#   only_grenade  没有枪，只有手雷（配合 inf_grenades）
#   time_limit    限时（秒），时间到还没完成算失败（survive=true 时时间到算赢）
#   kill_target   击倒多少只算赢
#   survive       撑过 time_limit 就算赢
#   fail_on_hit   挨一下就失败
#   max_alive     同屏上限覆盖
#   waves         打完这么多波算赢（波次用无尽模式的生成器，start_wave 起）
static var CHALLENGES := {
	"fists": {"name": "拳王之路", "desc": "枪被收走了，只能用拳脚和地上的东西，打完 5 波", "level": 2,
		"rules": {"no_gun": true, "waves": 5, "start_wave": 1}, "reward": 600, "weather": "dusk_wind"},
	"grenadier": {"name": "爆破专家", "desc": "没有枪，手雷管够，炸完 5 波", "level": 4,
		"rules": {"no_gun": true, "inf_grenades": true, "waves": 5, "start_wave": 3}, "reward": 600, "weather": "toxic_fog"},
	"time_attack": {"name": "九十秒", "desc": "90 秒内击倒 60 只丧尸", "level": 1,
		"rules": {"time_limit": 90.0, "kill_target": 60, "start_wave": 4, "max_alive": 18}, "reward": 800, "weather": "storm"},
	"untouchable": {"name": "一下都不许挨", "desc": "打完 3 波，被碰到一下就失败", "level": 3,
		"rules": {"fail_on_hit": true, "waves": 3, "start_wave": 2}, "reward": 1000, "weather": "rain"},
	"horde": {"name": "尸潮", "desc": "一屏 24 只丧尸涌上来，撑过 60 秒", "level": 5,
		"rules": {"survive": true, "time_limit": 60.0, "start_wave": 8, "max_alive": 24, "interval": 0.25}, "reward": 800, "weather": "neon_rain"},
}
static var CHALLENGE_ORDER := ["fists", "grenadier", "time_attack", "untouchable", "horde"]


static func register_challenge(id: String, def: Dictionary) -> void:
	CHALLENGES[id] = def
	if not CHALLENGE_ORDER.has(id):
		CHALLENGE_ORDER.append(id)


static func get_challenge(id: String) -> Dictionary:
	return CHALLENGES.get(id, {})


static func challenge_ids() -> Array:
	var out: Array = []
	for id in CHALLENGE_ORDER:
		out.append(id)
	for id in CHALLENGES:
		if not out.has(id):
			out.append(id)
	return out
