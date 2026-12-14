# 字体

- `fusion-pixel-12px-proportional-zh_hans.ttf`：缝合像素字体（Fusion Pixel Font）12px 比例宽度·简体中文版，
  作者 TakWolf，SIL Open Font License 1.1（见 `OFL.txt`，所含上游字体许可见 `licenses/`）。
  为减小安装包，只合并了拉丁字母、常用标点和中日韩统一汉字基本区（去掉了韩文、扩展区等），未改动字形。
- `fusion-pixel-12px-proportional-ja-kana.ttf`：同源缝合像素字体 v2026.11.10 日文版（SIL OFL 1.1）轻量假名子集（含平/片假名与角色名汉字，约 54 KB），在 `scripts/input_setup.gd` 中挂载为主字体的 `fallbacks`，确保「ヤミ / ソラ / マチ / ヨゾラ / ビーム」等角色名以一致的 12px 像素字形显示。
- 在 `project.godot` 里设为全局默认字体；`scripts/input_setup.gd` 启动时关闭抗锯齿，保持像素清晰。
