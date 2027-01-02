class_name StoryData
extends RefCounted
# V2.4 剧情数据：开场、每关开头/结尾、结局的对话全写在这里。
# 以后加剧情只改这个文件，不用动代码。
#
# 每句对话是一个字典：
#   "who"   说话的人。特殊值：hero=玩家选的角色，buddy=搭档，narr=旁白；其他直接写名字。
#   "text"  台词
#   "place" （可选）这一句开始时在屏幕上方显示的地点字幕

# 本次打开游戏是否已看过开场（重开不再重复播放）
static var opening_seen: bool = false

# 角色 id → 对话里的称呼
const HERO_NAMES := {
	"pompadour": "急使",
	"fighter": "铁拳",
	"sprinter": "稲妻",
	"tank": "雷神",
	"bosozoku": "黒雷",
	"kid": "小侠",
}

# 角色 id → 头像图
const PORTRAITS := {
	"pompadour": "res://assets/characters/orig_pompadour/portrait.png",
	"fighter": "res://assets/characters/riki/000.png",
	"sprinter": "res://assets/characters/sugata/000.png",
	"tank": "res://assets/characters/gouda/000.png",
	"bosozoku": "res://assets/characters/onizuka/000.png",
	"kid": "res://assets/characters/sugata/000.png",  # 小侠：新图到之前先借用
}

# V3.6 NPC 像素头像（SVG 原生导入）
const NPC_PORTRAITS := {
	"小雪": "res://assets/portraits/xiaoxue.svg",
	"路人": "res://assets/portraits/civilian.svg",
	"暴走族干部": "res://assets/portraits/bosozoku_sub.svg",
	"白岳社长": "res://assets/portraits/shiradake.svg",
	"黒雷": "res://assets/characters/onizuka/000.png",
	"食堂大叔": "res://assets/portraits/butcher.svg",
	"改造兵": "res://assets/portraits/cyborg.svg",
	"???": "res://assets/portraits/mystery.svg",
	"护士长": "res://assets/portraits/nurse.svg",
	"码头老大": "res://assets/portraits/dock_boss.svg",
}

# 兜底色块（若外部 DLC 未提供头像时使用）
const NPC_COLORS := {
	"小雪": Color(0.95, 0.55, 0.7),
	"路人": Color(0.5, 0.55, 0.5),
	"暴走族干部": Color(0.75, 0.25, 0.75),
	"白岳社长": Color(0.85, 0.85, 0.9),
	"黒雷": Color(0.55, 0.2, 0.6),
	"食堂大叔": Color(0.9, 0.75, 0.55),
	"改造兵": Color(0.45, 0.75, 0.45),
	"???": Color(0.3, 0.3, 0.35),
	"护士长": Color(0.35, 0.75, 0.7),
	"码头老大": Color(0.85, 0.45, 0.15),
}

# V3.6 剧情包覆盖表（DLC 通过 PackLoader 注入）
static var pack_story: Dictionary = {}
static var pack_portraits: Dictionary = {}

const OPENING := [
	{"who": "narr", "text": "黄昏町，放学铃刚响。", "place": "黄昏町 · 放学后"},
	{"who": "buddy", "text": "喂！今天放学去吃拉面，你请客。"},
	{"who": "hero", "text": "上次就是我请的！……算了，叫上小雪一起。"},
	{"who": "narr", "text": "轰——！白岳制药的运输车冲上人行道，翻倒在校门口。"},
	{"who": "narr", "text": "绿色的雾从车厢里涌了出来……"},
	{"who": "路人", "text": "啊啊……好、好难受……"},
	{"who": "buddy", "text": "他的眼睛……怎么变红了？！"},
	{"who": "hero", "text": "是丧尸！抄家伙，先杀出这条街，再去找小雪！"},
]

# 关卡号 → 进关时的对话（第 1 关由开场代替）
const LEVEL_INTRO := {
	2: [
		{"who": "buddy", "text": "走廊里全是丧尸……学生会那帮家伙也变了。", "place": "白鹰高中 · 教学楼"},
		{"who": "hero", "text": "小雪在三楼。一路打上去！"},
	],
	3: [
		{"who": "暴走族干部", "text": "站住！这是我们的地盘，丧尸也好人也好，一律不准过！", "place": "河堤 · 暴走族聚集地"},
		{"who": "hero", "text": "没空跟你吵，后面一大群丧尸追过来了！"},
		{"who": "暴走族干部", "text": "……什么？！"},
	],
	4: [
		{"who": "hero", "text": "好大的工厂……空气里全是那股绿雾的味道。", "place": "白岳制药工厂 · 夜"},
		{"who": "buddy", "text": "看那边，穿白大褂的也变成丧尸了。"},
		{"who": "hero", "text": "解药一定在最深处。冲！"},
	],
	5: [
		{"who": "白岳社长", "text": "就用我的身体，证明「白岳原液」的力量吧！", "place": "工厂深处 · 终局"},
		{"who": "hero", "text": "热血的拳头，可不会输给药水！"},
	],
}

# 关卡号 → 过关后的对话
const LEVEL_OUTRO := {
	1: [
		{"who": "hero", "text": "街上的总算清干净了。"},
		{"who": "buddy", "text": "小雪发短信了！「我在白鹰高中教室，门被堵住了」。"},
		{"who": "hero", "text": "白鹰高中？走！"},
	],
	2: [
		{"who": "小雪", "text": "哥！你们终于来了！"},
		{"who": "hero", "text": "没受伤吧？"},
		{"who": "小雪", "text": "没有……王老师说，病毒是白岳制药故意放的，解药在他们工厂。"},
		{"who": "buddy", "text": "去工厂要过河，桥那边是暴走族的地盘。"},
		{"who": "hero", "text": "那就从暴走族中间穿过去。"},
	],
	3: [
		{"who": "暴走族干部", "text": "总长他……是被白岳的人抓去打了针才变成那样的。"},
		{"who": "暴走族干部", "text": "我们还有一半兄弟被关在药厂。我带你们抄近路，从商店街进去。"},
		{"who": "buddy", "text": "打着打着就成朋友了，老规矩。"},
	],
	4: [
		{"who": "buddy", "text": "前面就是实验室了。"},
		{"who": "???", "text": "欢迎光临，黄昏町的小鬼们。"},
		{"who": "hero", "text": "你就是白岳制药的社长？"},
		{"who": "白岳社长", "text": "病毒只是试验品。真正的杰作——是我自己！"},
	],
}

# V2.4 关卡第二段开头的对话，键 = "关卡号:地名"（地名和 level_config.gd 里的 segment 一致）
const SEGMENT := {
	"1:后巷": [
		{"who": "buddy", "text": "大路被翻倒的车堵死了，从后巷绕过去！"},
	],
	"2:体育馆": [
		{"who": "hero", "text": "三楼的楼梯塌了……只能穿过体育馆。"},
		{"who": "buddy", "text": "里面好像有什么大家伙在动。"},
	],
	"3:暴走族总部": [
		{"who": "暴走族干部", "text": "前面就是我们总部。总长……总长他好像不太对劲。"},
	],
	"4:地下实验室": [
		{"who": "hero", "text": "楼梯往下……是地下实验室。"},
		{"who": "暴走族干部", "text": "那些笼子里的……是我们的兄弟！"},
	],
}

# V2.4 Boss / 精英登场前、被打倒后的台词，键 = enemy_defs.gd 里的 id
const BOSS_INTRO := {
	"zombie_butcher": [
		{"who": "食堂大叔", "text": "今天的……午饭……是……你们……！"},
		{"who": "buddy", "text": "这不是食堂大叔吗？！手里的菜刀比我胳膊还长！"},
	],
	"street_boss": [
		{"who": "黒雷", "text": "白岳的药真不错……力量一直往上涌啊！"},
		{"who": "暴走族干部", "text": "总长！醒醒！"},
		{"who": "黒雷", "text": "滚开！谁挡路，谁就是下一个！"},
	],
	"bosozoku_leader": [
		{"who": "改造兵", "text": "呜……呜啊啊……"},
		{"who": "暴走族干部", "text": "是我们的兄弟……被改造成这样了。下手轻点，打晕就好！"},
	],
}

const BOSS_DEFEAT := {
	"zombie_butcher": [
		{"who": "hero", "text": "食堂大叔，对不起了……等解药做出来，我们再来吃你做的饭。"},
	],
	"street_boss": [
		{"who": "黒雷", "text": "我……刚才是怎么了……"},
		{"who": "暴走族干部", "text": "总长！你没事吧！"},
	],
	"bosozoku_leader": [
		{"who": "暴走族干部", "text": "他还有气！先把他拖到安全的地方。"},
	],
}

# 好结局：1P 和搭档都撑到了最后
const ENDING_GOOD := [
	{"who": "narr", "text": "白岳社长倒下了，实验室的警报停了。", "place": "黎明"},
	{"who": "小雪", "text": "哥，解药找到了！"},
	{"who": "buddy", "text": "把它撒进全城的供水，大家就能变回来了吧？"},
	{"who": "暴走族干部", "text": "笼子里的兄弟们也都救出来了。这份情，暴走族记下了！"},
	{"who": "黒雷", "text": "……下次比一场，不靠药，堂堂正正。"},
	{"who": "hero", "text": "随时奉陪。……不过今天，拉面我请，大家一起去！"},
	{"who": "narr", "text": "一个人都没少。黄昏町的黄昏，又回来了。　—— 完（好结局）——"},
]

# 普通结局：搭档在路上倒下了
const ENDING_NORMAL := [
	{"who": "narr", "text": "白岳社长倒下了，实验室的警报停了。", "place": "黎明"},
	{"who": "小雪", "text": "哥，解药找到了！……你的搭档还好吗？"},
	{"who": "hero", "text": "放心，那家伙命硬。先把解药送去医院。"},
	{"who": "narr", "text": "黄昏町慢慢恢复了平静。但这一路上，有些人没能一起走到最后……"},
	{"who": "narr", "text": "—— 完 ——　（和搭档一起撑到最后，会看到不一样的结局）"},
]


static func hero_id() -> String:
	# 不直接写 Autoload 全局名 CharacterData：冒烟测试用 --script 模式跑时没有 Autoload 全局名，
	# 直接引用会让本文件（以及引用它的 pack_loader / dialog_box / smoke.gd）编译失败。
	var tree := Engine.get_main_loop() as SceneTree
	var cd: Node = tree.root.get_node_or_null("CharacterData") if tree != null else null
	if cd == null:
		return "pompadour"
	return String(cd.call("get_selected", 1))


# 搭档：玩家选了铁拳（fighter）就让急使（pompadour）当搭档，否则搭档是铁拳
static func buddy_id() -> String:
	return "pompadour" if hero_id() == "fighter" else "fighter"


static func speaker_name(who: String) -> String:
	match who:
		"hero":
			return HERO_NAMES.get(hero_id(), "急使")
		"buddy":
			return HERO_NAMES.get(buddy_id(), "铁拳")
		"narr":
			return ""
	return who


static func set_pack_story(data: Dictionary) -> void:
	pack_story = data.duplicate(true)
	pack_portraits = (data.get("portraits", {}) as Dictionary).duplicate(true)


static func clear_pack_story() -> void:
	pack_story.clear()
	pack_portraits.clear()


# V3.6 统一对话查询：剧情包模式优先读 pack_story，否则读主线常量
# kind: opening / level_intro / level_outro / segment / boss_intro / boss_defeat / ending_good / ending_normal
static func get_story(kind: String, key: Variant = null) -> Array:
	if ProfilePort.mode() == "pack" and not pack_story.is_empty():
		var entry: Variant = pack_story.get(kind, null)
		if entry is Array:
			return entry
		if entry is Dictionary and key != null:
			return (entry as Dictionary).get(key, [])
		return []
	match kind:
		"opening":
			return OPENING
		"level_intro":
			return LEVEL_INTRO.get(key, [])
		"level_outro":
			return LEVEL_OUTRO.get(key, [])
		"segment":
			return SEGMENT.get(key, [])
		"boss_intro":
			return BOSS_INTRO.get(key, [])
		"boss_defeat":
			return BOSS_DEFEAT.get(key, [])
		"ending_good":
			return ENDING_GOOD
		"ending_normal":
			return ENDING_NORMAL
	return []


static func portrait_path(who: String) -> String:
	match who:
		"hero":
			return PORTRAITS.get(hero_id(), "")
		"buddy":
			return PORTRAITS.get(buddy_id(), "")
	if pack_portraits.has(who):
		return String(pack_portraits[who])
	if NPC_PORTRAITS.has(who):
		return String(NPC_PORTRAITS[who])
	return ""
