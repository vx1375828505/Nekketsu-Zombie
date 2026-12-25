# 美术缺口清单、通用安卓真机测试与发布准备清单

基准分支：`ai/gemini/zombie-integration`（2026-12-24）。

## 一、真正仍缺的美术资产清单（供 Dot 按需派给 Codex / Muse）

> 已有且可直接使用、无需重画：原创 9 张 UI（`assets/ui_v46/`）、原创小侠 + 雷霆组 5 人 + 新 Boss 帧表/头像/觉醒特写（`assets/characters/{kid,thunder_courier,thunder_fist,thunder_dash,thunder_guard,thunder_crow,thunder_boss}/`）、CC0 丧尸（`assets/zombies/`）、街景（`assets/backgrounds/`）、15 套特效（`assets/vfx/`）、道具图标（`assets/items/`）、音效（`assets/audio/`）。

| 编号 | 角色 / 对象 | 动作或用途 | 规格 | 参考自有资产 | 目标路径 | 优先级 |
|---|---|---|---|---|---|---|
| 1 | 标题页双主角立绘 | 标题画面左右主视觉（替代旧 `kunio`、`riki`） | 透明底像素/漫画风 PNG，建议 256×256 或 320×320，最近邻清晰 | `assets/characters/thunder_courier/portrait.png`、`thunder_fist/portrait.png` | `assets/ui_v46/title_hero_left.png`、`title_hero_right.png` | 高（若公开分发零抠图版必补） |
| 2 | 街头枪械叠加层（7 把武器） | 持枪站/走/跳/蹲时按 `hand` 点叠加在手部（替代旧衍生 `aim_XX.png`） | 透明底 PNG，约 32×16 像素，附 `weapons.json` 的 `grip` / `muzzle` 坐标 | `assets/items/` 现有像素道具风格 | `assets/weapons/<id>.png` + `weapons.json` | 中 |
| 3 | NPC 对话头像（小雪、暴走族干部、白岳社长） | 对话框左侧头像（当前为色块+首字占位） | 96×96 或 64×64 像素风透明底 PNG（粗黑描边） | `assets/characters/thunder_courier/portrait.png` | `assets/portraits/npc_{xiaoxue,bosozoku_cadre,shachou}.png` | 中 |
| 4 | 可破坏场景道具（自动贩卖机、垃圾桶） | 替换关卡里仍为色块+描边的占位物 | 像素风透明底 PNG，64×64（含完好/破损两态） | `assets/props/` 现有续章道具风格 | `assets/props/{vending_machine,trash_can}.png` | 低 |
| 5 | 实机宣传截图（替换概念图） | README 与商店展示 | 1280×720 横屏实机截图（含 11 角色选人、战斗、觉醒） | 当前实机构建画面 | `docs/images/screenshot-*.png` | 低 |

## 二、通用安卓真机测试清单（不限定单一机型）

安装构建好的调试/预览 APK 后，在**通用安卓真机**上按以下项目逐项核验：

1. **横屏与显示适配**：启动即横屏（支持正/反横屏，不切竖屏）；刘海/挖孔屏与全面屏手势条不遮挡血条、武器框与触屏按键；1280×720 比例缩放正常。
2. **启动与旧存档兼容**：从旧版本覆盖安装或保留旧 `user://profile.json`、`user://specials.json` 启动不闪退；新角色（小侠、雷霆组 5 人）默认 Lv1 / 0 经验，原有角色进度不丢失。
3. **选人界面与 11 角色共存**：11 张角色卡片布局不溢出、不与虚拟键重叠；日文片假名角色名正常渲染（不出现方框缺字）；原 5 人与新 6 人均可正常选中进入关卡。
4. **HUD 与 9 张原创像素 UI**：血条外框、武器底板、暂停菜单背景、选人星徽、4 个触屏功能键、虚拟摇杆底座全部清晰显示；P1 / P2 名称随选人结果实时更新，不写死为旧角色名。
5. **小侠表现与战斗系统**：小侠身高为成人 78%、脚底对齐地面不悬空、受击框高度匹配且不影响 2P 队友；释放「假光线」时播放 `special` 动作并触发后坐力与前方长条电光判定；`CombatBus` 事件驱动的特效与音效触发正常。
6. **触屏操作与切后台**：左侧浮动摇杆灵敏无粘连；按键间滑动切换、多点触控（边走边射/跳）正常；切后台再切回不会出现角色自动一直走或静音失效。
7. **帧率与内存稳定性**：15 只丧尸同屏 + 雷雨天气 + 觉醒大招连发时，在通用安卓真机上无明显卡顿、闪退或发热异常；确认安装包体积较旧版明显缩小（已排除 2763 个无用旧文件）。
8. **音频平衡**：背景音乐、雨声环境音与枪声/拳脚/受击音效音量比例舒适，无破音或延迟。

## 三、发布准备与剩余工作

- **当前已完成**：
  - 集成 PR #24（11 角色共存、小侠帧表、新 Boss、HUD 名称修复、CombatBus）+ PR #28（9 张原创像素 UI `assets/ui_v46/`）+ PR #25（小侠 78% 身高与 `special` 动作）。
  - 完成 PR #26 素材清查同步并在 `export_presets.cfg` 隔离 2763 个零引用旧文件（不删 Git 历史文件）。
  - 更新 `CREDITS.md` 与 `PROGRESS.md`。
- **尚未完成 / 待后续拍板**：
  1. 在通用安卓真机上完成上述 8 项实测并回收截图/音量反馈。
  2. 决定公开正式版是否仅暴露原创 6 人（从而把 A 组旧 5 人目录也写入 `exclude_filter`）并补齐上方第 1、2 项美术缺口。
  3. 统一旧文档口径（`PROJECT.md`、`项目完整说明.md`、`assets/README.md` 仍写早期版本）。
  4. 正式发布前仍需作者亲自确认合并与正式签名流程（本阶段严格停在 Draft PR，不改签名、不发版）。
