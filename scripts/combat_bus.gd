extends Node

const _DomainRules := preload("res://scripts/domain_rules.gd")
## CombatBus 战斗事件总线（Autoload，名字 CombatBus；故意不加 class_name，免得和 Autoload 名冲突）
## 后端在对的时刻 emit，前端（特效、音效、HUD、震屏）只管 connect。参数都是值，不传回调。
## 发射方一律经 PresentationPort.bus(self) 取（见 presentation_port.gd），冒烟测试的 --script 模式没有 Autoload 全局名。
## 详细说明见 docs/COMBAT_BUS_PLAN.md。

## 每扣一次扳机发一次（霰弹 5 颗也只发 1 次）；手雷不算开枪。dir = 朝向 1 / -1
signal shot_fired(weapon_id: String, muzzle_pos: Vector2, dir: int)
## 换枪、打空自动换枪、掏枪 / 收枪；收枪时为 "fist"
signal weapon_switched(weapon_id: String)
## 敌人每挨一下（伤害算完之后）。dmg 是最终扣的血
signal hit_landed(pos: Vector2, dmg: int, melee: bool, crit: bool, kill: bool)
## 敌人在红圈预警期间被打中（破招）。attacker 暂时是丧尸当前追的玩家
signal counter(pos: Vector2, attacker: Node, target: Node)
## Boss 生成时。boss_name 用 display_name，没有就用 name
signal boss_enter(boss_id: String, boss_name: String)
## Boss 每次出招预警。style: "hit"（拳 / 高踢）/ "dash"（冲撞）/ "slam"（砸地）
signal boss_charge(pos: Vector2, style: String)
## 天气切换后（找不到的名字会被改成 "clear"，这里传改过之后的）
signal weather_changed(weather_id: String)
## 角色属性应用完成（char_id 已归一化为 11 个标准槽位 ID 之一）
signal character_applied(player_index: int, char_id: String, max_hp: int, height_scale: float)
## 近战/拳脚/近战武器出招（action_kind: punch_1..3 / charge / dash_punch / kick_1..2 / jump_kick / weapon_swing / chainsaw / melee）
signal melee_triggered(player_index: int, action_kind: String, pos: Vector2, dir: int, dmg: int)
## 主动技能/专属必杀/觉醒释放（skill_id: dnf_uppercut / dnf_gale_dash / dnf_quake / mach_kick 等 / awakening）
signal skill_cast(player_index: int, char_id: String, skill_id: String, pos: Vector2, dir: int)
## 玩家实际受击扣血（dmg > 0）
signal player_hurt(player_index: int, char_id: String, dmg: int, hp_left: int, max_hp: int)
## 玩家触发根性起身或不死身被动（kind: "guts" / "second_wind"）
signal player_stood_up(player_index: int, char_id: String, kind: String)
## 玩家阵亡
signal player_died(player_index: int, char_id: String, pos: Vector2)
## 敌人阵亡（enemy_kind: zombie / mutant / elite / boss；enemy_id: walker / bomber / zombie_butcher / street_boss 等）
signal enemy_died(enemy_kind: String, enemy_id: String, pos: Vector2, hit_kind: String)


## 接线审计（第三阶段，逐信号查生产 emit/connect，测试监听不计）：
## 有生产监听（8）：shot_fired→fx、weapon_switched→sound、counter→fx+sound、
## boss_enter→fx、boss_charge→fx+sound、skill_cast/player_died/enemy_died→achievements。
## 无生产监听（6，保留不删）：hit_landed（伤害数字/暴击表现现由 fx 直调，
## 留作命中表现解耦入口）、weather_changed（天气表现现由 weather 自理，留作
## HUD/音效订阅入口）、character_applied（留作 HUD/选角回显订阅入口）、
## melee_triggered（近战音效/特效现由 player 直调，留作表现订阅入口）、
## player_hurt（受击闪红/音效现由 player 直调，留作 HUD 订阅入口）、
## player_stood_up（根性/不死身表现现由 player 直调，留作特效/音效订阅入口）。
## 六个均有生产 emit 与测试断言，删了会丢已验证的事件契约；接线属表现层
## 改造，不为接线改玩法，故本阶段只登记。

## 暴击规则已归位 DomainRules.is_crit；这里保留同名委托，兼容既有调用与测试。
static func is_crit(dmg: int, melee: bool, kill: bool) -> bool:
	return _DomainRules.is_crit(dmg, melee, kill)
