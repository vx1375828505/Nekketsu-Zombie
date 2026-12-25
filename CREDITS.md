# 素材署名 · CREDITS

《热血僵尸》是免费、开源的同人游戏。下面这些免费素材来自 OpenGameArt.org，按各自许可使用，在此署名并致谢。

| 素材 | 作者 | 许可 | 来源 | 用在哪 |
|---|---|---|---|---|
| Pixel Art Street Backgrounds（4 套分层街景，含 Bright / Pale 两种色调） | CraftPix.net 2D Game Assets | OGA-BY 3.0 | https://opengameart.org/content/pixel-art-street-backgrounds | 第 1、2、3、5 关背景、标题页、选人页（`assets/backgrounds/city1~4*`） |
| Industrial Zone Tileset（背景层） | CraftPix.net 2D Game Assets | OGA-BY 3.0 | https://opengameart.org/node/126698 | 第 4 关工厂远景（`assets/backgrounds/factory`） |
| 128x128 2D Zombies Spritesheet（3 种丧尸，走路 + 攻击） | ashuuya（HellowHowRU） | CC0 | https://opengameart.org/content/128x128-2d-zombies-spritesheet | 所有丧尸、屠夫精英、终章 Boss（`assets/zombies/`） |
| Fusion Pixel Font 缝合像素字体（简中主字体 + 日文假名回退子集） | TakWolf | SIL OFL 1.1 | https://github.com/TakWolf/fusion-pixel-font | 全游戏文字与日文片假名角色名（`assets/fonts/`） |
| PixelFX（15 套像素战斗与七大元素特效精灵表） | patch-gg（参照 Sprite Fusion VFX） | MIT | https://github.com/patch-gg/pixelfx | 斩击、暴击、震地、爆炸、火柱、落雷、冰爆、地震、龙卷风、孢子、破甲（`assets/vfx/`） |
| Kenney Impact Sounds / Sci-Fi Sounds / Digital Audio | Kenney（kenney.nl） | CC0 1.0 | https://kenney.nl/assets/impact-sounds | 拳脚重击、肉体受击、爆炸、觉醒冲击、强化音效（`assets/audio/sfx/`） |
| Freesound CC0 Combat & Cinematic SFX（经 motion-graphics 整理） | Freesound CC0 作者群 | CC0 1.0 | https://github.com/Barty-Bart/motion-graphics/blob/main/skills/sound-effects/LICENSES.md | 暴击重响、破风斩击、震地冲击、觉醒蓄力切入音（`assets/audio/sfx/`） |
| Dungeon Crawl Stone Soup Tiles (`rltiles` 32×32 像素道具与元素图标) | DCSS 社区画师群 | CC0 1.0 | https://github.com/crawl/crawl/tree/master/crawl-ref/source/rltiles | 15 个元素石、卷轴、丹药、道具与食物图标（`assets/items/`） |
| 续章 3 套 16-bit 像素街景与 4 套街头可破坏道具（自动贩卖机/木箱/油桶/垃圾桶） | 本项目生成并经最近邻像素化与手工抠图处理 | MIT（本项目同协议） | 本仓库 `assets/backgrounds/{subway,hospital,harbor}/bg_full.png`、`assets/props/` | 续章地铁/医院/码头背景及全关卡可破坏道具 |
| 原创「雷霆组」5 名独立新主角 + 小侠 + 变异 Boss 像素精灵表、头像与觉醒特写 | 本项目原创生成并经像素量化与 64×64 脚底对齐归一化 | MIT（本项目同协议） | 本仓库 `assets/characters/{kid,thunder_courier,thunder_fist,thunder_dash,thunder_guard,thunder_crow,thunder_boss}/` | 原创新角色战斗动画、像素头像与觉醒特写（与原版 FC 5 人共存） |
| 9 张原创像素风界面贴图（血条外框、武器底板、暂停菜单背景、选人星徽、4 个触屏功能键、虚拟摇杆底座） | 本项目原创重画（v4.6） | MIT（本项目同协议） | 本仓库 `assets/ui_v46/` | 替换全部 9 张原版 UI 贴图（`hud` / `pause_menu` / `select` / `touch_controls`）；原 `assets/ui/` 已从安卓包隔离 |
| 第一关黄昏町街道 2.5D 分层场景（远景天空/中景街屋/前景遮挡）+ 原创替换主角 1 号精灵表、头像与觉醒特写 | 本项目原创绘制（v4.7，第一批最小原型） | MIT（本项目同协议） | 本仓库 `assets/backgrounds/city4_25d/`、`assets/characters/orig_pompadour/` | 第 1 关 `city4` 多层视差与前景遮挡原型、`pompadour` 槽位原创替换（历史旧目录完整保留） |
| 夜雨霓虹后巷（`city1_25d`）与制药工厂室内（`factory_25d`）2.5D 三层视差场景（远景/中景/前景遮挡） | 本项目原创绘制（v4.7，第二批场景扩展） | MIT（本项目同协议） | 本仓库 `assets/backgrounds/city1_25d/`、`assets/backgrounds/factory_25d/` | `SETS_25D` 扩展至 3 套不同风格可运行 2.5D 场景（街头/夜雨/室内工厂），历史旧背景完整保留 |

处理说明：
- 街景原图为 1920x1080（4 倍放大的像素画），用最近邻缩小到 480x270 存入仓库（无损），游戏里再放大显示。
- 丧尸图从原图裁成等宽帧、脚底对齐，并加了 1 像素黑色描边。
- PixelFX 15 套特效导出透明 PNG 精灵表后，按 0.5× 最近邻缩放并抽帧为 10~20 帧/套（总计 817 KB），保持 1:1 像素锐利且适配移动端内存。
- Kenney / Freesound CC0 音效经 `ffmpeg` 统一转码为单声道 44.1kHz 16-bit PCM WAV 存入 `assets/audio/sfx/`。

OGA-BY 3.0 许可全文：https://static.opengameart.org/OGA-BY-3.0.txt
