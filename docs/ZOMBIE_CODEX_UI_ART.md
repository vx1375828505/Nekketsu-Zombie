# 第三稿 · 封锁街区（待评审）

![黄昏街头主菜单](quarantine.svg)

1280×720 原创矢量概念稿，使用系统字体。保留九个入口，采用单列主操作和低对比辅助操作。人物和街区仅为构图示意，不替代 Gemini 的生产资源。未接入游戏。前两批配色和美术方向已否决，以下仅留作尺寸及历史对照，请勿接入。

# 热血僵尸 · 触控补图 01

基于 #29 9cdaf87b，核对 scenes/touch_controls.tscn 与 scripts/touch_controls.gd 的运行时布局。未修改现有场景、脚本或 ui_v46。下图上排按原脚本样式模拟，下方为 SVG 实际渲染。RETRY 仅代表游戏文字层，原文为「重开」。不是设备截图。

![控件对照](zombie-controls.svg)

|节点|资源前缀（res://assets/ui_codex/）|尺寸|运行时左上角（W、H 为逻辑视口）|
|---|---|---|---|
|BtnPause|pause_|66×66|(W−90,150)|
|BtnShop|shop_|66×66|(W−90,226)|
|BtnRestart|restart_|180×64|(W/2−90,H/2+125)，仅结算|

每组后缀 normal.svg、pressed.svg、disabled.svg。透明矢量源文件为本次原创，按本项目许可证提供，无外部字体或图标依赖。对照图文字由查看器提供。保留九张原有 UI。

## Godot 4.3 接入建议

- 保持 Panel 原尺寸、锚点、触控判定和显隐。首个子节点放全矩形 TextureRect，忽略最小尺寸及鼠标输入。清空旧圆底的不透明绘制，防止透出。暂停与商店仅在新纹理可用时隐藏 Label，重开保留本地化 Label 置顶。
- 原脚本会写 StyleBoxFlat.bg_color。接入时同步调整写色逻辑，按现有触点 index 和可用性选择纹理，取消触控恢复 normal。禁用图仅为备用，禁用需同步阻止输入。
- restart 可作 NinePatchRect，左右边距 38、上下 16，中心拉伸，避免压缩箭头。按下时文字可随面板下移 3px。
- 1280×720 与 1600×720 下，右侧列距右边 24，纵距 10。结算按钮分别起于 (550,485)、(710,485)。真机另查刘海安全区、结算框遮挡与多指操作。

## 02 · 菜单、选人、战斗状态与设置

以下均是组件排版稿，文字与数据用于演示，未接 Godot。原项目主菜单由 UiKit.arcade 绘色，选人用 StyleBoxFlat 金框，低血用红色 ColorRect，开关用【开/关】文字。新图不替换现有九张贴图或角色。源 SVG 无文字，预览使用系统字体，不分发字库。

![菜单](ui-menu.svg)
![选人](ui-roster.svg)
![HUD](ui-hud.svg)
![设置](ui-settings.svg)

### 接入与验收

1. scripts/title.gd：剧情 340×76，普通 170×54，难度 220×54。用 StyleBoxTexture 作为 normal，保留 UiKit 的输入及文字；上色底板用浅字，剧情用深字。focus_ring 作为 focus，四边各 30。原 VBox 声明宽 660，子行最小宽 722/772；建议按实际最小宽居中，检查长译名。剧情在 720 高时从 y=390 开始。
2. scripts/select.gd：184×212 的网格模式专用。底卡放到 PanelContainer 后，P1 叠层由 _mark_card 的 is_p1 驱动，焦点层随 focus_entered/exited。两层 mouse_filter=IGNORE，不替换现有头像。11 张以 6+5 居中，间距 10，首排宽 1154，在 1280 和 1600 下两侧各余 63 和 223。预览数字仅标示顺序。
3. scripts/hud.gd：CrackRect 和 CrackRect2 保留原 ColorRect 类型和 pct < 0.3 逻辑。可在同级放 TextureRect 跟随可见性，将旧底色置透明，P1 原位 (92,19)，P2 (42,5)。满能量符号跟随 pct >= 1，放在能量格外，勿混入计数子节点。演示条长及格数仅示意。
4. scripts/settings_panel.gd：五张图标用作 150×44 页签 Button.icon。开关采用 548×48 行内图标，保留状态文字与说明，按 GameProfile 实值切换；长文本需测试换行。440×44 的 HSlider 使用 slider、grabber_area 的 StyleBoxTexture（左右切边 4）和 grabber 图标，保留 0.05 步进、百分比和回调。
5. 验证范围为 SVG 光栅化、透明区及静态排版。仍缺真机安全区、焦点切换、中文长文案与真实角色/战斗背景对比，暂停面板沿用原图。勿将预览当作实机截图。

### 02 文件明细

全部为本批原创，按本项目许可证提供。文件在 assets/ui_codex/ 下，未接入。

|文件|像素|用途|
|---|---|---|
|menu_story.svg|340×76|标题 / 剧情模式|
|menu_pack.svg|170×54|标题 / 剧情包|
|menu_fight.svg|170×54|标题 / 无尽/挑战|
|menu_info.svg|170×54|标题 / 图鉴/成就|
|menu_learn.svg|170×54|标题 / 教学|
|menu_options.svg|170×54|标题 / 设置入口|
|menu_difficulty.svg|220×54|标题 / 难度|
|focus_ring.svg|64×64|通用 / 键盘焦点九宫格|
|roster_idle.svg|184×212|选人 / 普通底卡|
|roster_selected.svg|184×212|选人 / P1 叠层|
|roster_focus.svg|184×212|选人 / 手柄焦点|
|danger_p1.svg|186×16|HUD / P1 血量低于 30%|
|danger_p2.svg|126×14|HUD / P2 血量低于 30%|
|energy_ready.svg|24×24|HUD / 满能量闪电|
|tab_audio.svg|28×28|设置 / 声音|
|tab_gameplay.svg|28×28|设置 / 游戏|
|tab_controls.svg|28×28|设置 / 操作|
|tab_graphics.svg|28×28|设置 / 画面|
|tab_data.svg|28×28|设置 / 存档|
|toggle_on.svg|52×28|设置 / 开启|
|toggle_off.svg|52×28|设置 / 关闭|
|slider_thumb.svg|30×36|设置 / 音量滑块|
|slider_track.svg|48×12|设置 / 音量轨道|
|slider_fill.svg|48×12|设置 / 音量进度|
