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
	"pompadour": "国夫",
	"fighter": "阿力",
	"sprinter": "飞毛腿",
	"tank": "大壮",
	"bosozoku": "总长",
}

# 角色 id → 头像图
const PORTRAITS := {
	"pompadour": "res://assets/characters/kunio/000.png",
	"fighter": "res://assets/characters/riki/000.png",
	"sprinter": "res://assets/characters/sugata/000.png",
	"tank": "res://assets/characters/gouda/000.png",
	"bosozoku": "res://assets/characters/onizuka/000.png",
}

# 没有头像图的人物：用色块 + 名字首字代替（第 4 步统一美术时再画）
const NPC_COLORS := {
	"小雪": Color(0.95, 0.55, 0.7),
	"路人": Color(0.5, 0.55, 0.5),
	"暴走族干部": Color(0.75, 0.25, 0.75),
	"白岳社长": Color(0.85, 0.85, 0.9),
	"???": Color(0.3, 0.3, 0.35),
}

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
		{"who": "暴走族干部", "text": "你小子……拳头挺硬。白岳的人抓走了我们一半兄弟去做实验。"},
		{"who": "暴走族干部", "text": "我带你们抄近路，从商店街进工厂。"},
		{"who": "buddy", "text": "打着打着就成朋友了，老规矩。"},
	],
	4: [
		{"who": "buddy", "text": "前面就是实验室了。"},
		{"who": "???", "text": "欢迎光临，黄昏町的小鬼们。"},
		{"who": "hero", "text": "你就是白岳制药的社长？"},
		{"who": "白岳社长", "text": "病毒只是试验品。真正的杰作——是我自己！"},
	],
}

const ENDING := [
	{"who": "narr", "text": "白岳社长倒下了，实验室的警报停了。", "place": "黎明"},
	{"who": "小雪", "text": "哥，解药找到了！"},
	{"who": "buddy", "text": "把它撒进全城的供水，大家就能变回来了吧？"},
	{"who": "hero", "text": "嗯。……不过拉面还是你请。"},
	{"who": "narr", "text": "黄昏町的黄昏，又回来了。　—— 完 ——"},
]


static func hero_id() -> String:
	return CharacterData.get_selected(1)


# 搭档：玩家选了阿力就让国夫当搭档，否则搭档是阿力
static func buddy_id() -> String:
	return "pompadour" if hero_id() == "fighter" else "fighter"


static func speaker_name(who: String) -> String:
	match who:
		"hero":
			return HERO_NAMES.get(hero_id(), "国夫")
		"buddy":
			return HERO_NAMES.get(buddy_id(), "阿力")
		"narr":
			return ""
	return who


static func portrait_path(who: String) -> String:
	match who:
		"hero":
			return PORTRAITS.get(hero_id(), "")
		"buddy":
			return PORTRAITS.get(buddy_id(), "")
	return ""
