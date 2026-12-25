# 技术架构参考 — Project Knight (`knight`)

> 高层全景与避坑原则请先读 **[CORE_OVERVIEW.md](CORE_OVERVIEW.md)**；协作规范与红线见 **[AGENTS.md](../AGENTS.md)**；商业验收清单见 **[RELEASE_PLAN.md](RELEASE_PLAN.md)**。

## 1. 目录结构
```text
/
├── AGENTS.md                  # AI 接力与协作红线（含原则 5）
├── project.godot              # 引擎配置、物理层、输入映射、Autoload 顺序、唯一版本源
├── export_presets.cfg         # macOS / Windows / Linux(SteamOS) 导出预设
├── .github/workflows/ci.yml   # 无头测试 CI 与 v* 标签三平台自动发布
├── assets/
│   ├── art/                   # 手绘远景、地块、道具、15 个敌人手绘立绘及 Sobel _n.png 法线图
│   │   └── heroine/           # 16 张主角手绘姿势帧（+ _n.png）与 3 枚武器图标
│   └── audio/                 # 51 个 WAV（4 首 BGM 循环 + 战斗叠加轨 + HK 风格 SFX + 4 类预警音）
├── data/
│   ├── i18n/                  # en.json & zh_CN.json（严格 key 对齐）
│   ├── relics.json            # 40 件遗物（含质变与代价词条）
│   ├── weapons.json           # 12 把武器
│   ├── affixes.json           # 6 条武器词缀
│   ├── upgrades.json          # 12 项圣所永久升级
│   ├── enemies.json           # 24 个敌人条目（6 Boss / 3 中 Boss / 15 常规怪）
│   └── rooms.json             # 42 个房间（30 高纵深无浮岛战斗房 / 6 Boss 竞技场 / 圣所与神殿）
├── docs/
│   ├── CORE_OVERVIEW.md       # 核心开发者总览（过去 / 现在 / 未来）
│   ├── GDD.md                 # 玩法、跑酷可选奖励与主角服装/饰品设计案
│   ├── ARCHITECTURE.md        # 本文档：技术结构与物理/验证参考
│   ├── RELEASE_PLAN.md        # Demo → EA → 1.0 阶段验收清单
│   └── ROADMAP.md             # 历史里程碑归档
├── scripts/
│   ├── autoload/              # 全局单例（严格按顺序加载）
│   │   ├── DataLoader.gd      # JSON 数据加载与查询
│   │   ├── SettingsManager.gd # 语言、音量、辅助模式、显示/画质、改键与存档槽位
│   │   ├── DebugLogger.gd     # 实机 NDJSON 遥测（.playtest_logs/latest.jsonl）
│   │   ├── LocaleManager.gd   # 中英国际化与跨平台 CJK 字体主题
│   │   ├── InputDeviceTracker.gd # 键鼠/Xbox/PS/Switch 自动识别（预留 TOUCH）
│   │   ├── AudioManager.gd    # BGM/SFX 总线、限幅器、自适应淡入淡出与安全退出
│   │   └── GameState.gd       # 局内状态、数值修正、Boss Rush、每日种子、3 槽原子存档、新手引导
│   ├── visuals/               # HeroineRig, OriAtmosphere, SpellFX, SlashFX, GlowTextureFactory
│   ├── player/                # Player, CameraRig
│   ├── enemies/               # EnemyBase + 23 个具体敌人/Boss 脚本
│   ├── world/                 # RunGenerator, RoomBuilder, ExitPortal, 祭坛/宝箱/商人/弹跳菌/气流/火口/微光币链/跑酷宝箱/木桩 等
│   ├── ui/                    # HUD, RunMapOverlay, RelicChoiceUI, ScrollChoiceUI, MerchantUI, UpgradeUI, CodexUI, PauseUI, RunEndUI
│   └── Main.gd                # 主控编排、标题页、模式启动、--capture-preview 与安全退出
├── shaders/                   # ori_terrain, sprite_living, spell_wisp, slash_arc, water_shimmer 等
├── tests/                     # TestRunner.tscn + TestRunner.gd（682+ 断言）
└── tools/                     # generate_sfx.py, analyze_playtest_log.py, process_art.py, generate_icon.py
```

## 2. 物理碰撞层定义
| 层号 | 位值 | 用途 |
|---:|---:|---|
| 1 | 1 | `World` — 实心地面、高台与墙体 |
| 2 | 2 | `OneWay` — 可下穿浮台（仅圣所/Boss 房少量使用） |
| 3 | 4 | `Player` — 主角碰撞体 |
| 4 | 8 | `Enemy` — 敌人碰撞体 |
| 5 | 16 | `PlayerHitbox` — 斩击与法术判定 |
| 6 | 32 | `EnemyHitbox` — 敌人攻击、弹幕与火焰喷口 |
| 7 | 64 | `Interactable` — 传送门、宝箱、祭坛、音叉、弹跳菌、上升气流 |
| 8 | 128 | `Collectible` — 微光球掉落物 |

## 3. 核心设计吸收矩阵（*Ori* × *Hollow Knight* × *Dead Cells*）
| 参考支柱 | 核心原则 | 本项目落地 |
|---|---|---|
| **Ori** | 远中前景明暗与锐度分离、光束视觉引导 | `OriAtmosphere.gd` 生态色温雾化与体积光 + 灰盒间距校验 |
| **Hollow Knight** | 三段抛物线重力、土狼时间、下劈机动、分类型听觉预警 | `Player.gd` + `AudioManager` 四类预警音（`telegraph_*`） |
| **Dead Cells** | 手工模块化随机拼接、冲刺取消、边缘轻抬、一击保护（OSP）、遥测驱动调优 | `RoomBuilder` / `RunGenerator` + `Player._start_dash` / `_try_ledge_nudge` + `GameState.take_damage` + `DebugLogger` |

## 4. 标准化验证流程
1. **资源导入**：`godot --headless --path . --editor --quit`
2. **全量自动化测试**：`godot --headless --path . res://tests/TestRunner.tscn`（必须 `0 failed`）
3. **自动实机预览**：`godot --path . -- --capture-preview --locale=zh_CN`（检查关键截图且退出 `0` 错误 / `0` 资源泄漏）
4. **真人试玩分析**：`python3 tools/analyze_playtest_log.py`
