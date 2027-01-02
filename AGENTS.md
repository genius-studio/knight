# AGENTS.md — Project Knight (`knight`)

面向**新会话 AI Agent** 与**协作者**的项目接力指南。核心开发者三联文档：过去 **[docs/LESSONS.md](docs/LESSONS.md)** · 现在 **[docs/OVERVIEW.md](docs/OVERVIEW.md)** · 未来 **[docs/ROADMAP.md](docs/ROADMAP.md)**。

## 0. 核心工程原则（无条件遵守）
1. **长期最优，零历史包袱**：始终优先选择干净、可维护的长期架构，不做临时兼容补丁或死代码绕路；替换信号/接口/资产时同步清理旧代码与所有调用方。
2. **项目内记忆，支持多人协作**：所有项目决策、规范、避坑经验与路线状态必须沉淀在 **git 仓库内**（`AGENTS.md`、`docs/`、自动化测试），不能只依赖本机记忆；**任何实现、功能、资产或规模变更必须在同一次提交中同步更新核心开发者三联文档**（尤其是 **[docs/OVERVIEW.md](docs/OVERVIEW.md)**，以及适用的 `LESSONS.md` / `ROADMAP.md`），严禁文档过期。
3. **验证通过后自动推送 `main`**：本地在 `main` 完成验证与提交后自动推送 `origin/main`（无需每次询问）；**创建或推送新 `v*` 发布标签前必须先向用户确认，并主动提醒先让五视角评审团复审**。
4. **开放决策用 `ask_question` 结构化多选**：遇到设计歧义、权衡或待拍板事项时，统一使用多选框列出明确选项与推荐项。
5. **主动纠偏与更优解提案**：如果用户的说法有误、要求不合理（如成本/维护/画风风险过高），或存在明显更优的长期方案，**必须主动指出并给出理由与替代方案**，不要盲目照做。

## 1. 项目快照
- **代号**：`knight`（正式名称待定）— **Godot 4.8** 2D 动作肉鸽（GDScript，桌面 `Forward+` / 移动端 `mobile`）。
- **目标平台**：macOS（`arm64` / Universal）、Windows（`x86_64`）、SteamOS/Linux（`x86_64`）；后续规划 **Android**（APK）与 **iOS 自签**（IPA，暂不上架 App Store）。
- **支持语言**：**English (`en`)** + **简体中文 (`zh_CN`)**（`data/i18n/en.json`、`data/i18n/zh_CN.json`，严格 key 对齐）。
- **三大参考支柱**：
  1. **视觉与音乐**：*Ori and the Will of the Wisps* × *Ender Lilies*（16 姿势手绘银发少女主角、视差手绘远景、Sobel 法线图、着色器法术、4 首 16 秒立体声管弦乐 BGM 循环 + 战斗叠加轨）。
  2. **战斗与音效**：*Hollow Knight* 风格物理与音效（土狼时间、跳跃缓冲、二段跳、蹬墙跳、冲刺/暗影穿行 `1.5s` 冷却、四向斩击+后坐力+下劈弹跳、拼刀硬直、蓄力技、脱战自动回能、能量波/上吼/下砸、轻按药瓶/长按凝神回血）。**玩家可见文案必须直白通用**，禁止生搬 HK 专有术语（如 `骨钉`/`灵魂`/`帝王之翼`/`蛾翼冲刺`/`SOUL`/`Nail`）。
  3. **肉鸽循环**：*Dead Cells*（3 大生态区 **42 房 / 实心阶梯 + 浮台 `>=180px` 净空 & 零 `<160px` 窄缝 / 30 个高纵深战斗房 / 6 座 Boss 竞技场**、Boss Rush 连战、星历试炼、3 独立存档槽、**12 把武器**、**40 件遗物**、橙血挽回、6 卷轴复利、无伤连击里程碑、诅咒宝箱、流浪商人、**12 项圣所永久升级**、跑酷可选奖励）。
- **仓库**：GitHub 开源仓库（`main` 分支；代码 `MIT`，资产 `CC BY-NC-SA 4.0`；远端地址见本地 `.git/config`）。

## 2. 环境准备与日常命令

### 前置依赖
- **Godot 4.8**（macOS：`brew install --cask godot` → `/opt/homebrew/bin/godot`；Windows：将 Godot 4.8 二进制加入 `PATH`）。
- **Python 3**（可选，仅重生成音效或重处理美术资产时使用；编译好的 PNG/WAV 均已入库）。

### 多账号 GitHub 凭据规范（重要）
严禁明文写入 token，操作完不得篡改全局 `gh` 默认活动账号。在新设备配置仓库级 `.git/config`：
```ini
[credential]
	helper =
	helper = "!f() { test \"$1\" = get && echo username=<github-account> && echo \"password=$(gh auth token -u <github-account>)\"; }; f"
```

### 核心命令
```bash
# 新克隆项目执行一次资源导入
godot --headless --path . --editor --quit

# 运行全量自动化测试（必须用 TestRunner.tscn，严禁用 --script！）
godot --headless --path . res://tests/TestRunner.tscn

# 自动截取 9 张实机预览图到 .preview_captures/
godot --path . -- --capture-preview --locale=en
godot --path . -- --capture-preview --locale=zh_CN

# 启动可玩窗口
godot --path .

# 汇总真人试玩日志
python3 tools/analyze_playtest_log.py

# 重新生成程序合成音乐与音效（58 个 WAV）
python3 tools/generate_sfx.py
```

> **提示**：`.preview_captures/` 与 `assets/art/raw/` 已加入 `.gitignore`，切勿提交。

## 3. 核心工程红线（改代码前必读）
1. **测试启动方式**：`godot --script` 会跳过 Autoload 注册导致编译失败，**永远**使用 `godot --headless --path . res://tests/TestRunner.tscn`。
2. **GDScript 严格类型**：typed `for` 循环或变量初始化禁止无类型字面量推断（如显式写 `Array[float]`、`Array[Control]`、`var tw: Tween = ...`）。
3. **国际化强制对齐**：禁止在 UI/世界脚本硬编码玩家可见文案；所有新 key 必须同时写入 `data/i18n/en.json` 与 `data/i18n/zh_CN.json`（`TestRunner.gd` Section `[8]` 强制校验）。
4. **CJK 字体安全**：统一调用 `LocaleManager.get_ui_font(serif)`，防止中文显示为 `□□□`。
5. **主角立绘与残影**：16 张姿势帧在 `HeroineRig.gd` 内统一按 `BASE_HEIGHT` 高度归一化并脚底锚定；渲染用 `GlowTextureFactory.make_lit_texture()`，残影必须用 `load_tex()`（普通 `Texture2D`，非 `CanvasTexture`）。
6. **经济隔离**：圣所升级只花永久 `bank_motes`，流浪商人只花局内 `run_motes`（新局调用 `MerchantUI.reset_stock()`）。
7. **战斗与键位不变式**：
   - 默认键位：`WASD` + `J`（斩）/ `K`（跳 & UI 确认）/ `L`（冲刺 & UI 取消）/ `H`（法术）/ `U`（治疗）/ `N`（下劈）/ `F`（交互）/ `I`（切武器）/ `M`（按住看地图）。手柄 1:1 对标空洞骑士（`A` 跳 / `X` 斩 / `B` 治疗 / `RB` 法术 / `RT` 冲刺 / `LB` 地图 / `Y` 切武器 / `↑` 交互）。
   - 玩家文案中冲刺统一简称为 `"Dash"` / `"冲刺"`。
   - **冲刺取消（Dash-Cancel）**、**平台边缘轻抬（Ledge-Nudge `<= 16px`）**、**一击保护（OSP，`>=25%` 血防秒杀至 `1 HP`，诅咒绕过）**、**4 类攻击预警音效**、**多怪攻击令牌上限 `2`** 均为核心保护机制。
   - 下劈（`slash_type == "down"`）禁止被拼刀劫持；Boss 禁用受击弹簧缩放变形。
   - 暂停拦截必须覆盖 `_relic_ui`、`_upgrade_ui`、`_scroll_ui`、`_merchant_ui`、`_confirm_ui`、`_codex_ui`、`_run_end_ui`。
8. **物理层**：`1=World`, `2=OneWay`, `3=Player`, `4=Enemy`, `5=PlayerHitbox`, `6=EnemyHitbox`, `7=Interactable`, `8=Collectible`。
9. **美术管线 caution**：禁止直接执行 `tools/process_art.py` 的 `main()`（会覆盖手修贴图 `tex_moss_trim.png`），按需单独调用 `chroma_flood_cutout` / `trim_and_resize` / `generate_alpha_normal`（法线图文件名必须为 `*_n.png`）。
10. **生图配额与敌人多帧策略**：Nano Banana 按 3–4 张/波小批生成；现阶段保持敌人单帧高精立绘+程序化动作，多帧攻击/受击表留到后期打磨。
11. **单一版本源**：以 `project.godot` 的 `application/config/version` 为准，发版时同步更新 `export_presets.cfg`、`GameState.gd` 默认值、`TestRunner.gd` 及双语 README 徽章。
12. **核心文档同步红线**：每次功能、架构、数量规模或美术资产变更提交前，必须同步检查并更新 `docs/OVERVIEW.md`（尤其是规模快照、模块边界与核心目录）；新增关键踩坑写入 `docs/LESSONS.md`，里程碑状态变更同步 `docs/ROADMAP.md`。

## 4. 五视角评委质量门禁
重大里程碑及**每次创建/推送新 `v*` 发版标签前**，必须先由五视角评审团复审把关（当前为 **R8 商业标准严审** 基线，**4/5 过线 PASS（最高 `9.1`），且 5 位评委指出的全部 P1 纯代码漏洞均已在同轮修复并入库回归测试**，发版前仅待真人试玩 + HK 最终复核确认）：
| 评委视角 | 最新评分（R8） | 状态 |
|---|---:|---|
| 画面总监（*Ori* × *Ender Lilies*） | **8.9 / 10**（+0.2） | **PASS**（3/3 远景+地块、6/6 道具、6/6 小宠物、8/8 头背饰品全齐） |
| 展会纯新手 | **9.1 / 10**（+0.1） | **PASS**（已修遗物三选一文案、基地木桩黄箭头、标题主角与守灯人错位） |
| 5-BC 死亡细胞老玩家 | **8.8 / 10** | **PASS**（已修 `RelicPedestal` 缓存候选防取消免费重随、`ChallengeChest` 窄房边界） |
| 音频与音乐制作人 | **8.6 / 10** | **PASS**（已修 `AshGargoyle` 无效 key `spell_cast` → `spirit_lance` 与诅咒/血祭低通配对） |
| HK 动作速通玩家 | **8.4 / 10**（4 项 P1 已修） | **待复核**（已清零 `PrismSeraph`/`MyceliumMatriarch`/`CrystalWeaver`/`GaleHarpy` 双重偏移与硬直打断） |

## 5. 文档索引
- **[docs/LESSONS.md](docs/LESSONS.md)** — 过去：关键经验与避坑法则（防踩坑，不记流水账；**新踩坑时更新**）
- **[docs/OVERVIEW.md](docs/OVERVIEW.md)** — 现在：项目全景俯瞰（架构图、规模快照、目录与物理层速查；**每次实现/资产/规模变更必同步**）
- **[docs/ROADMAP.md](docs/ROADMAP.md)** — 未来：战略路线图、Demo → EA → 1.0 商业验收清单与里程碑速览（**里程碑进展变化时更新**）
- **[docs/GDD.md](docs/GDD.md)** — 玩法与收集系统设计案（跑酷可选奖励、主角服装/饰品设计定案 & 6 只观赏小宠物）
