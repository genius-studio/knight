# Project Knight (`knight`)

[![Version](https://img.shields.io/badge/version-v0.1.4-5ef2ff)](#)
[![Engine](https://img.shields.io/badge/Godot-4.8-478cbf)](https://godotengine.org/)
[![Platform](https://img.shields.io/badge/platform-macOS%20%7C%20Windows-lightgrey)](#预构建版本与未签名提示)
[![Code License](https://img.shields.io/badge/code-MIT-green)](LICENSE)
[![Asset License](https://img.shields.io/badge/assets-CC%20BY--NC--SA%204.0-orange)](LICENSE-ASSETS)

[English](README.md) | **简体中文**

使用 **Godot 4.8**（GDScript，Forward+ 渲染器）开发的 2D 动作肉鸽游戏，支持 **macOS / Windows**、**键盘 + Xbox / PlayStation / Switch 手柄**，以及实时 **英文 / 简体中文** 切换。

> *当前为开发代号 `knight`（正式标题待定）。*  
> *灵感来源（无隶属关系）：《精灵与萤火意志》、《终焉之莉莉》、《空洞骑士》与《死亡细胞》。*

<p align="center">
  <img src="docs/screenshots/01_title_sanctuary.jpg" alt="微光圣殿主界面" width="100%">
</p>

<p align="center">
  <img src="docs/screenshots/02_combat_spells.jpg" alt="动作战斗与能量法术展示" width="49%">
  <img src="docs/screenshots/03_conservatory_boss.jpg" alt="沉没玻璃温室 — 镜之守卫 Boss" width="49%">
</p>

## 核心特色
- **手绘风格氛围与法线动态光影**：16 姿势银发女主角、*神秘商人* NPC、Sobel 法线贴图（`_n.png`）、丁达尔光束、地面薄雾、波光水面及着色器传送门/法术特效。
- **爽快操作与战斗**：宽容土狼时间、跳跃缓冲、三段抛物线重力跳跃、**二段/三段跳**、**蹬墙跳**、**冲刺**（`1.5s` 冷却穿身无敌）、四向攻击与后坐力、**下劈**、**弹反拼刀**与硬直、**蓄力斩**（大斩/冲刺斩/旋风斩）、三大能量法术（能量波/升空冲击/下砸冲击，脱战自动回气）以及短按喝药/长按蓄力回血。
- **死亡细胞式肉鸽循环**：可复现种子**每章 7 房**（含双波伏击与精英房），包含 **3 大生态区**（微光林 / 琉璃温室 / 烬光圣殿）、**43 个房间**（含独立非战斗基地 `hub_haven` 微光庇护所 + 42 间闯关房）、**6 位 Boss + 3 位中 Boss**、**12 把武器**、**40 件遗物**、**6 种武器词缀**、橙色**挽回生命（Rally）**、**6 种力量卷轴**、无伤连击奖励、诅咒宝箱、**首领连战**、**星历试炼**、**3 独立存档槽**、**飞升难度 0–3**、**12 项圣所永久升级**及局外 **图鉴档案**。
- **自适应程序化配乐与音效**：58 个立体声 WAV（占位合成 BGM 循环、3 条生态环境底噪、材质脚步声、Boss 演出音及战斗音效），独立 `BGM` / `Ambience` / `SFX` / `UI` 总线与暂停低通滤波。
- **无障碍与多语言**：游戏内支持**键盘 + 手柄双端改键**（图标自动切换）、**辅助模式**滑块（受伤倍率、敌速、震屏、顿帧）、窗口分辨率切换以及即时中英切换（保存至 `user://settings.json`）。

## 操作键位

键盘与手柄按键均可在游戏内 **暂停 → 操作与改键** 中自定义。

| 操作 | 键盘 | Xbox | PlayStation | Switch |
|---|---|---|---|---|
| 移动 / 瞄准 | `WASD` | 左摇杆 / 十字键 | 左摇杆 / 十字键 | 左摇杆 / 十字键 |
| 攻击 / 长按蓄力斩 | `J` | `X` | `□` | `Y` |
| 专属下劈 | `N` | `下 + X` | `下 + □` | `下 + Y` |
| 跳跃 / 二段跳 | `K` | `A` | `×` | `B` |
| 冲刺 | `L` | `RT` | `R2` | `ZR` |
| 能量法术（消耗 33） | `H` | `RB` | `R1` | `R` |
| 治疗（短按药水 / 长按回血） | `U` | `B` | `○` | `A` |
| 交互 | `F` | `↑` | `↑` | `↑` |
| 切换武器 | `I` | `Y` | `△` | `X` |
| 按住看地图 | `M` | `LB` | `L1` | `L` |
| 暂停 / 设置 / 图鉴 | `Esc` | `Menu` | `Options` | `+` |

> 提示：按住 **`S` + `H`** 释放*下砸冲击*（地面与空中均可发动）；按住 **`W` + `H`** 释放*升空冲击*。脱离战斗时能量会自动快速恢复。

## 从源码快速运行

需要安装 **Godot 4.8**（确保 `godot` 命令在 `PATH` 中）。

```bash
git clone https://github.com/genius-studio/knight.git
cd knight

# 1. 首次无头导入资源
godot --headless --path . --editor --quit

# 2. 启动游戏
godot --path .
```

### 常用开发与验证命令

```bash
# 运行完整自动化测试（务必使用 TestRunner.tscn）
godot --headless --path . res://tests/TestRunner.tscn

# 自动截取预览图到 .preview_captures/
godot --path . -- --capture-preview --locale=zh_CN
godot --path . -- --capture-preview --locale=en

# 使用 Movie Maker 录制 60 秒英文版预告片
godot --path . --write-movie .preview_captures/trailer_en.avi --fixed-fps 60 -- --record-trailer --locale=en

# 可选：重新生成全部 58 个程序化立体声 WAV
python3 tools/generate_sfx.py
```

## 预构建版本与未签名提示

推送 `v*` 标签后，GitHub Actions（`.github/workflows/ci.yml`）会自动导出 **macOS Universal** 与 **Windows Desktop (`x86_64`)** 包。由于开源构建**未经过 Apple 公证或 Windows EV 代码签名**，首次打开可能会触发系统拦截：

- **macOS（Gatekeeper）**：右键 `.app` → **打开**（或在系统设置 → 隐私与安全性 → **仍要打开**），或执行：
  ```bash
  xattr -dr com.apple.quarantine "/path/to/ProjectKnight.app"
  ```
- **Windows（SmartScreen）**：点击 **更多信息** → **仍要运行**。

## AI 与程序化内容说明

为保证开源社区透明性：
- **美术资产（`assets/art/`）**：角色、场景、地砖与道具采用 AI 辅助生成（**Nano Banana**），再经本地脚本（`tools/process_art.py`）进行抠图、去紫边与 Sobel 法线生成。
- **音频资产（`assets/audio/`）**：全部 58 个立体声 WAV 均由 Python 脚本（`tools/generate_sfx.py`）程序化合成（占位配乐，后续计划由作曲替换），不含第三方商业采样。
- **字体**：运行时通过 `LocaleManager.gd` 调用跨平台系统回退字体，仓库不包含专有字体文件。

详见 **[CREDITS.md](CREDITS.md)**。

## 核心文档索引
**给核心开发者看的三联文档（过去 / 现在 / 未来）：**
- **[docs/LESSONS.md](docs/LESSONS.md)** — **过去**：关键经验与避坑法则（避免重复踩坑，不记流水账）
- **[docs/OVERVIEW.md](docs/OVERVIEW.md)** — **现在**：项目全景俯瞰（架构图、规模快照、目录与物理层速查）
- **[docs/ROADMAP.md](docs/ROADMAP.md)** — **未来**：战略路线图与 Demo → EA → 1.0 商业验收清单

**玩法设计与协作规范：**
- **[docs/GDD.md](docs/GDD.md)** — 玩法与收集设计案（跑酷可选奖励、主角服装与饰品分层设计）
- **[AGENTS.md](AGENTS.md)** — 协作规范、工程红线与常用命令

## 开源协议

本仓库采用**双许可协议**：
- **源代码、GDScript、着色器、工具脚本、场景、测试、CI 与 JSON 配置**：**[MIT License](LICENSE)**
- **美术、音频、截图及设计/叙事文档（`assets/`、`docs/`）**：**[CC BY-NC-SA 4.0](LICENSE-ASSETS)**

提交贡献即表示您同意代码部分适用 MIT 协议，素材部分适用 CC BY-NC-SA 4.0 协议。
