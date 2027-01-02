extends Node
## CombatBus 战斗事件总线（Autoload，名字 CombatBus；故意不加 class_name，免得和 Autoload 名冲突）
## 后端在对的时刻 emit，前端（特效、音效、HUD、震屏）只管 connect。参数都是值，不传回调。
## 发射方一律用 get_node_or_null("/root/CombatBus") 取，冒烟测试的 --script 模式没有 Autoload 全局名。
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
## ---- 以下 7 个为后端接力（PR #38 / 群 seq817）新增，共 14 信号 ----
## 角色应用到玩家（选人/换人），char_id 用 11 个 canonical ID
signal character_applied(char_id: String)
## 近战挥击触发（拳/踢/武器），kind: "punch"/"kick"/武器 id
signal melee_triggered(kind: String, pos: Vector2, dir: int)
## 技能释放
signal skill_cast(skill_id: String, pos: Vector2)
## 玩家受击（最终扣血后）
signal player_hurt(dmg: int, pos: Vector2)
## 玩家倒地起身完成
signal player_stood_up()
## 玩家死亡
signal player_died()
## 敌人死亡，kind: 击杀类型 melee/bullet/explosion/electric 等
signal enemy_died(enemy_id: String, kind: String, pos: Vector2)


## 暴击规则：和 fx.gd 里的一样，前后端共用这一条
static func is_crit(dmg: int, melee: bool, kill: bool) -> bool:
	return dmg >= 6 or (melee and kill)
