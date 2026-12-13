# CombatBus 战斗事件总线（已实现）

> 2026-12-13 Claude（后端）起草。目的：前端（特效、音效、HUD、震屏）不再去改 `player.gd` / `zombie.gd` / `boss.gd` 里面的代码，而是**订阅**后端发出的战斗事件。后端负责在对的时刻发事件，前端负责「看起来、听起来怎么样」。
> 状态：2026-12-13 已实现（`scripts/combat_bus.gd` + 下表的发射行）。`weapon_switched` 实际做法：`player.gd` 在 `_ready()` 里把自己的 `weapon_changed` 信号转发到总线，所以上表 4 个地方都自动覆盖。`fx.gd` 没动，暴击规则在 `CombatBus.is_crit()` 里抄了一份，前端迁移后再统一。Boss 的伤害数字已挪到减伤 / 弱点算完之后。

## 1. Autoload

`scripts/combat_bus.gd`，在 `project.godot` 的 `[autoload]` 里注册为 `CombatBus`（**不加 `class_name`**，否则和 Autoload 名冲突）。

```gdscript
extends Node
# 后端只管 emit，前端只管 connect。所有参数都是值，不传回调。

signal shot_fired(weapon_id: String, muzzle_pos: Vector2, dir: int)
signal weapon_switched(weapon_id: String)            # 收枪时为 "fist"
signal hit_landed(pos: Vector2, dmg: int, melee: bool, crit: bool, kill: bool)
signal counter(pos: Vector2, attacker: Node, target: Node)
signal boss_enter(boss_id: String, boss_name: String)
signal boss_charge(pos: Vector2, style: String)      # style: "hit" / "dash" / "slam"
signal weather_changed(weather_id: String)

# 暴击判定统一放这里（现在写在 `fx.gd:274`，PR #16 里是 `:278`），Fx 和总线用同一条规则
static func is_crit(dmg: int, melee: bool, kill: bool) -> bool:
	return dmg >= 6 or (melee and kill)
```

发射方一律这样取（和现在调 `Fx` 一样）：冒烟测试的 `--script` 模式没有 Autoload 全局名，直接写 `CombatBus.xxx` 会编译失败（`story_data.gd` 就踩过这个坑，见 PR #17）。

```gdscript
var bus := get_node_or_null("/root/CombatBus")
if bus:
	bus.hit_landed.emit(pos, dmg, melee, crit, kill)
```

## 2. 发射点（行号以 main 0ad5595 为准；PR #16 合并后 `fx.gd`、`weather.gd` 行号会变）

| 信号 | 文件:行 | 在哪发 | 备注 |
|---|---|---|---|
| `shot_fired` | `scripts/player.gd:1031`（`_try_shoot()` 里 `SoundKit.play(current_weapon…)` 那行） | 每扣一次扳机发**一次**，不是每颗弹片一次（霰弹 5 颗也只发 1 次） | `dir = facing`；`muzzle_pos = get_muzzle_pos()`；手雷走 `throw_grenade()`（`:981`），不算开枪；炮台支援 `_trigger_turret_support()`（`:2245`）要不要算，等前端说 |
| `weapon_switched` | `scripts/player.gd:870`（`switch_weapon()` 里 `weapon_changed.emit`）、`:910`（`toggle_gun()`）、`:1659`（`reset()`）、`:2135`（本关禁枪时自动收枪） | 换枪、打空自动切回手枪、掏枪 / 收枪 | 收枪传 `"fist"`；`player.gd` 本身已有 `weapon_changed` 信号，总线只是转发一份 |
| `hit_landed` | `scripts/zombie.gd:678`、`scripts/elite.gd:313`、`scripts/boss.gd:468`（三处都是现在调 `_fx.hit(...)` 的地方） | 敌人每挨一下 | `kill = hp <= 0`；`crit = is_crit(...)`。**Boss 要挪位置**：`boss.gd` 现在在格挡减伤、弱点 ×2 **之前**就调 `_fx.hit`，显示的伤害数字不对；总线的发射放到伤害算完之后（顺手把 `_fx.hit` 也挪过去） |
| `counter` | `scripts/zombie.gd:659-665`（`telegraph_timer > 0.0` 分支，现在弹「破招 COUNTER!」那里） | 敌人在红圈预警期间被打中 | `target = self`；`take_damage()` 没有攻击者参数，`attacker` 先用丧尸当前追的 `player`。以后要准确，再给 `take_damage` 加可选的 `source` 参数（调用方有 20 多处，单独做） |
| `boss_enter` | `scripts/game.gd:1517`（`spawn_boss()` 里 `hud.show_boss_bar(...)` 之后） | Boss 生成时 | `boss_name` 用 `display_name`，没有就用 `name` |
| `boss_charge` | `scripts/boss.gd:838`（`_warn(kind)` 开头） | Boss 每次出招预警 | `style = kind`，现在有 `"hit"`（拳 / 高踢）、`"dash"`（冲撞）、`"slam"`（砸地）；`pos = global_position` |
| `weather_changed` | `scripts/weather.gd:138`（`set_weather()` 末尾） | 开局、关卡第二段、无尽模式换天气、过关回晴天 | 传 `preset_name`（找不到的名字会被改成 `"clear"`，传改过之后的） |

## 3. 前端怎么用（举例）

```gdscript
func _ready() -> void:
	var bus := get_node_or_null("/root/CombatBus")
	if bus:
		bus.hit_landed.connect(_on_hit)
		bus.boss_enter.connect(func(id, name): SoundKit.music("boss"))
```

## 4. 实现时要做的

1. 加 `scripts/combat_bus.gd` + 注册 Autoload。
2. 上表 7 种发射点各加 2～3 行。
3. `fx.gd:274` 的暴击判定改调 `is_crit()`（这一行在前端文件里，先和 Gemini 说一声）。
4. `tests/smoke.gd` 加 `_test_combat_bus()`：在 `--script` 模式下手动把 `combat_bus.gd` 挂到 `/root/CombatBus`，然后打丧尸 / 开枪 / 换枪 / 换天气 / 生成 Boss，检查每个信号都收到一次、参数对。
5. 不改任何现有逻辑和数值；`Fx` 现有的直接调用先保留，前端迁移到订阅以后再删。
