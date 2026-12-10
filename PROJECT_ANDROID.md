# 热血僵尸 — 安卓版项目说明

## 1. 项目概述

| 项目 | 说明 |
|------|------|
| 游戏名称 | 热血僵尸 |
| 类型 | 2.5D 横版动作（Beat'em up） |
| 引擎 | Godot 4.x |
| 安卓版本 | v2.0.0 |
| 包名 | `com.hotblood.zombie` |
| 仓库 | https://github.com/qq1375828505/hot-blood-zombie |

---

## 2. 特色玩法系统

### 2.1 角色选择
- 5 名可操作角色：**飞机头 / 格斗 / 疾风 / 铁壁 / 暴走族**
- 采用**倍率制属性**体系，不同角色在攻击、速度、血量等维度有差异化倍率

### 2.2 战斗系统
- **拳 3 段 / 踢 2 段**基础连招
- **蓄力攻击**（长按释放）
- **冲刺**位移与闪避
- **交替加成**（切换角色时获得临时增益）
- **根性起身**（残血倒地后概率起身反击）
- **合体技**（双人联动大招）
- **挡枪**机制（近战可格挡远程子弹）
- **半尸化**状态（角色受伤后获得临时强化）

### 2.3 武器系统
- **远程 4 种**：手枪（无限弹药）/ 冲锋枪 MG / 霰弹枪 / 手雷
- **近战 3 种**：铁管 / 轮胎 / 垃圾桶盖

### 2.4 经济系统
- 单货币制：**金币**
- 击杀敌人获取金币
- 角色死亡时金币**减半**

### 2.5 商店系统
- 4 个分类，共 15 件商品
- 包含 **5 本角色必杀技书**

### 2.6 成就系统
- 8 个成就
- 轮询检测触发条件
- JSON 格式存档持久化

### 2.7 敌人 AI
- **普通敌人 5 种** + **精英敌人 2 种** + **Boss 2 种**
- Boss 采用**三阶段**战斗设计
- **打残收服机制**：敌人血量低于阈值时可收服为同伴

### 2.8 关卡系统
- 5 个关卡，波次制（Wave-based）推进

### 2.9 载具系统
- 可改装**战车**
- 武器：火神机枪 + 主炮
- 载具有耐久度，耐久归零时**自爆**

### 2.10 可破坏物
- 贩卖机 / 垃圾桶等场景物件可破坏
- 破坏后随机掉落道具

### 2.11 Buff 系统
- 4 种 Buff 效果，战斗中拾取或激活

---

## 3. 资产来源

### 3.1 主角贴图
- 来源：从 Unity 版「热血物语」提取
- 角色：国夫 / 阿力 / 鬼冢 / 疾风 / 铁壁
- 数量：共 **3110 张**贴图

### 3.2 敌人贴图
- 来源：从 Unity 丧尸化修改版 bundle 提取
- 风格：灰绿皮肤 + 血迹效果
- 数量：共 **1170 张**贴图
- 分类：`walker / runner / fat / delinquent / bosozoku / bosozoku_leader / zombie_butcher`

---

## 4. 安卓配置

| 配置项 | 值 |
|--------|-----|
| 屏幕方向 | 横屏 |
| 分辨率 | 1280 × 720 |
| 渲染器 | `gl_compatibility` |
| 输入方式 | 虚拟摇杆 + 虚拟按钮（打开即显示，不做设备检测） |
| ABI | arm64-v8a |
| 包名 | `com.hotblood.zombie` |

---

## 5. CI/CD

- 触发条件：push 到 `main` 分支
- 流程：godot-ci 自动构建 APK → 自动发布 GitHub Release
- APK 产出位置：https://github.com/qq1375828505/hot-blood-zombie/releases

---

## 6. 目录结构

```
hot-blood-zombie/
├── project.godot              # Godot 项目配置
├── export_presets.cfg         # 导出预设（安卓）
├── scenes/                    # 场景文件
│   ├── main.tscn              # 主场景
│   ├── player.tscn            # 玩家
│   ├── enemy.tscn / zombie.tscn / boss.tscn / elite.tscn
│   ├── level1~5.tscn           # 5 个关卡
│   ├── shop.tscn / hud.tscn / select.tscn / title.tscn
│   ├── vehicle.tscn / bullet.tscn / grenade.tscn
│   └── touch_controls.tscn     # 虚拟触控
├── scripts/                   # GDScript 脚本
│   ├── player.gd / enemy.gd / boss.gd
│   ├── game.gd / economy.gd / achievements.gd
│   └── ...
├── assets/
│   ├── characters/            # 主角贴图（5 角色，3110 张）
│   ├── enemies/               # 敌人贴图（7 类，1170 张）
│   └── ui/                    # UI 素材
├── tests/                     # 冒烟测试
└── .github/
    └── workflows/
        └── godot-ci.yml       # CI 构建工作流
```

---

## 7. 已知限制

1. **本地无 Godot 环境**：开发机未安装 Godot 编辑器，冒烟测试在 CI 环境中运行。
2. **高级玩法接口为精简版**：武器弹药、Buff、载具等系统当前使用精简版 `player.gd` 实现，持续迭代中。
3. **资产体积较大**：贴图合计约 4000+ 张，仓库体积偏大。

---

## 8. 构建记录

| 版本 | 日期 | Commit | 说明 |
|------|------|--------|------|
| v2.0.0 | 2026-09-23 | `c239a04` | 融合 Unity 丧尸资产 + 安卓 v2.0.0 打包配置 |
