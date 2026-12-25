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
- 待核对：菜单、选人、设置和战斗状态效果。角色、场景与渲染由 Gemini 负责。本批未在 Godot 或手机上运行。
