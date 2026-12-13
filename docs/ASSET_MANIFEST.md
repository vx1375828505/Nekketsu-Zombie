# 《热血僵尸》游戏资产与素材总清单（Asset Manifest）

> 本文档登记仓库内所有美术、特效、音效、BGM 及着色器资产的归属、规格、打包方式与一键同步流程。
> 本地开发与 GitHub Actions CI 均只需执行 `python3 tools/fetch_v40_assets.py` 即可完整解包并就位全部运行时二进制资产。

---

## 1. 资产同步流水线概览

| 序号 | 资产包 / 来源 | 仓库内存储路径 | 解包后目标路径 | 数量与规格 | 许可 / 来源 |
| :--- | :--- | :--- | :--- | :--- | :--- |
| 1 | **V4.3 主线 5 关 HD-2D 背景包** | `tools/v43_hd2d_pack/hd2d_00..03.b64` (961 KB) | `assets/backgrounds/{city1..4,factory}/bg_hd.png` | 5 张 `1280×720` 32-bit HD-2D 全景图 | AI 定制生成（合金弹头 × 热血少女像素风格） |
| 2 | **V4.2 玩家自选 7 首 BGM 歌单包** | `tools/v42_bgm_pack/bgm_00..23.b64` (6.09 MB) | `assets/audio/bgm/bgm_01..07.ogg` | 7 首 `44.1kHz` 立体声 OGG（总时长 9 分 02 秒，EBU R128 响度归一化） | 用户上传原声提取与母带处理 |
| 3 | **V4.0 续章背景 / 道具 / 图标包** | `tools/v40_asset_pack/ai_art_00..01.b64` | `assets/backgrounds/{subway,hospital,harbor}/bg_full.png`、`assets/props/*.png`、`assets/items/*.png` | 3 张续章背景 + 4 件街头道具 + 15 枚 `32×32` 道具图标 | AI 生成 + DCSS (CC0) |
| 4 | **V4.0/V4.1 动作打击与 UI 音效** | `tools/fetch_v40_assets.py` (CI 自动拉取转码) | `assets/audio/sfx/*.wav` | 18 个 `22050Hz` 16-bit PCM WAV（拳击/踢击/暴击/觉醒/爆炸/UI） | Kenney / Freesound (CC0) |
| 5 | **V4.0 像素特效序列帧（PixelFX）** | `tools/fetch_v40_assets.py` (CI 自动渲染切片) | `assets/vfx/*.png` | 15 张 5 列透明序列帧图集（打击火花/剑气/上挑/火柱/雷击/冰霜/爆炸） | `patch-gg/pixelfx` (MIT) |
| 6 | **原生角色、敌人、枪械与基础图层** | 直接追踪于 `assets/` 目录 | `assets/characters/`、`assets/enemies/`、`assets/backgrounds/*/`、`assets/audio/` | 5 名主角 + 7 类敌人 + 7 把武器音效 + 传统分层回退背景 | 项目原生像素素材 + CraftPix (OGA-BY 3.0) |

---

## 2. 主线与续章关卡场景背景（8 大主题）

| 场景 ID | 中文场景名 | 优先加载资源 | 规格与滚动策略 | 动态光影与前景视差（`HD2DLighting`） |
| :--- | :--- | :--- | :--- | :--- |
| `city1` | 热血黄昏商店街 | `assets/backgrounds/city1/bg_hd.png` | `1280×720` 镜像无缝平铺 | 暖红灯笼/暖黄路灯/贩卖机青光 + 街边电线杆前景 |
| `city2` | 夕阳高架大道 | `assets/backgrounds/city2/bg_hd.png` | `1280×720` 镜像无缝平铺 | 落日橘光/路灯光晕 + 高架护栏立柱前景 |
| `city3` | 霓虹雨夜商店街 | `assets/backgrounds/city3/bg_hd.png` | `1280×720` 镜像无缝平铺 | 赛博霓虹粉/电光青/招牌金光 + 雨夜霓虹杆前景 |
| `city4` | 末日战损跨海铁桥 | `assets/backgrounds/city4/bg_hd.png` | `1280×720` 镜像无缝平铺 | 桥塔警示红灯/火光橙光 + 跨海铁桥钢桁架前景 |
| `factory` | 重工业生化厂区 | `assets/backgrounds/factory/bg_hd.png` | `1280×720` 镜像无缝平铺 | 生化绿光/熔炉橙光 + 重工业工字钢与管道前景 |
| `subway` | 末日地下铁站台 | `assets/backgrounds/subway/bg_full.png` | 全景像素图 | 站台冷青灯/应急红灯 + 地铁立柱前景 |
| `hospital` | 废弃生化医院 | `assets/backgrounds/hospital/bg_full.png` | 全景像素图 | 病房惨绿灯/报警红灯 + 走廊支柱前景 |
| `harbor` | 集装箱货运码头 | `assets/backgrounds/harbor/bg_full.png` | 全景像素图 | 探照暖光/海港蓝灯 + 龙门吊桁架前景 |

---

## 3. 一键校验与同步命令

```bash
python3 tools/fetch_v40_assets.py
godot --headless --import
godot --headless --path . --script res://tests/smoke.gd
```
