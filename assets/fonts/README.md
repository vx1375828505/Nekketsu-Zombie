# 字体

- `fusion-pixel-12px-proportional-zh_hans.ttf`：缝合像素字体（Fusion Pixel Font）12px 比例宽度·简体中文版，
  作者 TakWolf，SIL Open Font License 1.1（见 `OFL.txt`，所含上游字体许可见 `licenses/`）。
  为减小安装包，只合并了拉丁字母、常用标点和中日韩统一汉字基本区（去掉了韩文、扩展区等），未改动字形。
- 在 `project.godot` 里设为全局默认字体；`scripts/input_setup.gd` 启动时关闭抗锯齿，保持像素清晰。
