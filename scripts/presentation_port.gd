class_name PresentationPort
extends RefCounted
## 展示层端口：战斗 / 敌人 / 投射物代码取 Fx、CombatBus、音效的唯一入口。
## 第三阶段起也解析状态层 Autoload（Economy / CharacterData / Achievements），
## 机制与 fx/bus 相同：正式运行按 /root/ 取，测试可注入假节点，缺失返回 null。
##
## 原来各文件散写 get_node_or_null("/root/Fx")、get_node_or_null("/root/CombatBus")，
## 展示层 Autoload 的名字和位置硬编码进了战斗逻辑，headless 测试也无从注入假节点。
## 现在统一经本端口解析：正式运行仍按原路径取 Autoload，找不到返回 null，
## 调用方原有的判空 / has_method 逻辑原样保留，行为零变化。
##
## 注意 --script 模式没有 Autoload 全局名，所以这里也只能用
## from.get_node_or_null("/root/...")，不能直接写 Fx / CombatBus 全局名。
## CombatBus 的 14 个信号定义、emit 参数都不在本文件，仍归 combat_bus.gd。

# 测试注入钩子：键为 Autoload 名（"Fx" / "CombatBus" / "Sound" / "Economy" /
# "CharacterData" / "Achievements"），值为假节点或 null。
# "Sound" 假节点需有 play/play_any/music/ambient/vibrate 方法（缺哪个哪个 no-op）。
# 键存在即生效（值为 null 表示模拟 Autoload 缺失）；正式运行不写入此表。
static var _overrides: Dictionary = {}


## 取 Fx 展示节点（特效 / 伤害数字 / 震屏等）；缺失或 from 无效时返回 null。
static func fx(from: Node) -> Node:
	return _resolve(from, "Fx")


## 取 CombatBus 事件总线节点；缺失或 from 无效时返回 null。
static func bus(from: Node) -> Node:
	return _resolve(from, "CombatBus")


## 取 Economy 状态节点（金币 / 商店 / 必杀习得）；缺失返回 null。
static func economy(from: Node) -> Node:
	return _resolve(from, "Economy")


## 取 CharacterData 状态节点（角色表 / 选角）；缺失返回 null。
static func character_data(from: Node) -> Node:
	return _resolve(from, "CharacterData")


## 取 Achievements 状态节点（成就解锁 / 面板）；缺失返回 null。
static func achievements(from: Node) -> Node:
	return _resolve(from, "Achievements")


## 播音效（原 SoundKit.play）；有 "Sound" 注入时转发假节点，否则转发 SoundKit。
static func play_sound(sound_name: String, vol_db: float = 0.0, pitch_var: float = 0.07) -> void:
	var fake := _sound_override()
	if fake != null:
		if fake.has_method("play"):
			fake.play(sound_name, vol_db, pitch_var)
		return
	SoundKit.play(sound_name, vol_db, pitch_var)


## 随机播一组音效之一（原 SoundKit.play_any）。
static func play_sound_any(prefix: String, count: int, vol_db: float = 0.0) -> void:
	var fake := _sound_override()
	if fake != null:
		if fake.has_method("play_any"):
			fake.play_any(prefix, count, vol_db)
		return
	SoundKit.play_any(prefix, count, vol_db)


## 切背景音乐（原 SoundKit.music）。
static func play_music(music_name: String) -> void:
	var fake := _sound_override()
	if fake != null:
		if fake.has_method("music"):
			fake.music(music_name)
		return
	SoundKit.music(music_name)


## 切环境音（原 SoundKit.ambient，传 "" 停）。
static func play_ambient(ambient_name: String) -> void:
	var fake := _sound_override()
	if fake != null:
		if fake.has_method("ambient"):
			fake.ambient(ambient_name)
		return
	SoundKit.ambient(ambient_name)


## 震动（原 SoundKit.vibrate）。
static func vibrate(ms: int = 40) -> void:
	var fake := _sound_override()
	if fake != null:
		if fake.has_method("vibrate"):
			fake.vibrate(ms)
		return
	SoundKit.vibrate(ms)


# 有 "Sound" 注入时返回假节点（注入 null/已释放返回哨兵空节点，调用方按 has_method no-op，
# 不回落 SoundKit，保证测试隔离）；无注入返回 null，调用方走 SoundKit 静态方法。
static func _sound_override() -> Object:
	if not _overrides.has("Sound"):
		return null
	var injected: Variant = _overrides["Sound"]
	return injected if is_instance_valid(injected) else _missing_sound


# 注入为 null/已释放时的哨兵：无任何音效方法，has_method 守卫下全部 no-op。
# 用 RefCounted 而非 Node，避免静态持有节点在退出时报 ObjectDB 泄漏。
static var _missing_sound := RefCounted.new()


## 仅供测试：为某个 Autoload 名注入假节点（传 null 模拟缺失）。
## 注入后 fx() / bus() 不再走 /root/ 解析，headless 无 Autoload 也能测。
static func set_override_for_test(autoload_name: String, node: Node) -> void:
	_overrides[autoload_name] = node


## 仅供测试：清掉全部注入，恢复正式的 /root/ 解析。每个用例结束都应调用。
static func clear_overrides_for_test() -> void:
	_overrides.clear()


static func _resolve(from: Node, autoload_name: String) -> Node:
	if _overrides.has(autoload_name):
		var injected: Variant = _overrides[autoload_name]
		# 注入的假节点已被释放时按缺失处理，和 get_node_or_null 的判空语义一致。
		return injected if is_instance_valid(injected) else null
	if from == null or not is_instance_valid(from) or not from.is_inside_tree():
		# 不在场景树里时绝对路径取不到（原直连会报错并返回 null），这里直接按缺失处理。
		return null
	return from.get_node_or_null("/root/" + autoload_name)
