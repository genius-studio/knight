# 现在：项目全景俯瞰 — Project Knight (`knight`)

> **文档定位**：从高层俯瞰项目“现在是什么样”（不堆代码行级细节，3 分钟建立全局心智模型）。  
> **维护约定**：任何功能/规模/目录/资产改动落地时，必须在同一次提交中同步更新本文档。  
> **配套阅读**：过去避坑 → [LESSONS.md](LESSONS.md) · 未来规划 → [ROADMAP.md](ROADMAP.md) · 玩法设计 → [GDD.md](GDD.md)

---

## 一、核心定位与系统闭环

**Godot 4.8 打造的 2D 动作肉鸽** —— *《精灵与萤火意志 × 终焉之莉莉》唯美手绘氛围 ×《空洞骑士》紧致战斗与音效 ×《死亡细胞》高重玩肉鸽循环*。

```mermaid
flowchart LR
    ATMO["视觉氛围与音频<br/>Ori视差 / 法线光影 / 4轨自适应BGM"] --> LOOP["核心局内循环<br/>3大生态区 • 7房/章(4战+波次/精英) • 双Boss池"]
    CTRL["操作与战斗内核<br/>WASD+HK手柄 / 弹反 / 下劈 / 能量法术"] --> LOOP
    BUILD["构筑与探索系统<br/>12武器 • 40遗物 • 6卷轴 • 跑酷可选奖励"] --> LOOP
    LOOP --> META["局外成长与模式<br/>12圣所升级 • 图鉴/皮肤 • Boss Rush / 星历试炼 / 3存档槽"]
    META --> LOOP
```

---

## 二、核心规模快照

| 维度 | 当前状态 |
|---|---|
| **关卡与生态** | **3 大生态区（均含专属手绘远景 + 专属无缝地块与法线图）**（微光林 / 琉璃温室 / 烬光圣殿）· **43 个房间**（**1 间独立非战斗基地 `hub_haven` 微光庇护所** + **42 间闯关房**；**每章 7 房 / 4 战斗房，含双波伏击房 & 精英奖励房**；**每章 1 间全实心零浮岛的差异化 *空洞骑士* 式标志大房**：`whispering_hollow` 下沉棘谷+悬垂岩顶 `3200×1920` / `refracted_well` 竖高光井塔楼 `2480×2360` / `cinder_vault` “回”字双廊闭环 `3240×1960`；全 43 房零 `<160px` 窄缝、含 **30 个**战斗房与 **6 座** Boss 竞技场） |
| **敌人矩阵** | **24 个敌人条目**（6 正式 Boss · 3 中 Boss · 15 常规怪）；**24/24 全部完成独立手绘立绘且 24/24 配备 Sobel `_n.png` 法线图（零占位、零换皮）**，全部 6 位新立绘敌人已回归第二/三章 **18 间**战斗房及 `ChallengeChest` 试炼刷怪池 |
| **构筑与玩法** | **12 把武器**（独立挥砍轮廓 + 专属 `crit_condition` 暴击条件与双语暴击说明）· **40 件遗物**（含免死复生/毒云/拼刀回血等质变）· **6 词缀** · **6 卷轴** · **12 圣所永久升级**（双列大面板） |
| **互动与跑酷** | **手绘弹跳菌（`prop_bounce_flora`）** / 上升气流 / **双向火焰喷口（烈焰处决）** / **双向晶体尖刺（下劈弹跳 + 地形穿刺 + 宽刺坑安全回弹）** / **手绘血祭祭坛（`prop_gamble_shrine`）** / **手绘限时试炼宝箱（`prop_chest_vault`）** / **手绘诅咒宝箱（`prop_chest_cursed`）** / **限时微光币链** / **手绘高空跑酷宝箱（`prop_chest_vault`）** / **手绘力量卷轴（`prop_power_scroll`）** / **营地手绘实时 DPS 木桩（`prop_training_dummy`）** |
| **模式与体验** | 标准闯关（飞升 0–3）· **Boss Rush（6 Boss 连战）** · **星历试炼（按日轮换固定种子）** · **3 独立存档槽** · **7 皮肤 & 3 槽 12 饰品衣橱（8/8 头部+背部饰品已全手绘实装）** · **6/6 只全手绘纯观赏小宠物** · **7 步真掌握新手引导（`spell/heal` 在前，`parry` 收尾，视线区底部居中）** · **开场/通关叙事帷幕（含生态区远景底衬）** · **窗口分辨率切换 / 键鼠+手柄双端改键 & 提示自动切换** / 辅助 / **暂停返回主菜单** |
| **工程质量** | 中英双语严格对齐（`en` / `zh_CN`，中文统一 **“弹反”** / **“飞升”** / **“微光”** / **“无敌冲刺”**，英文统一 **“Astral Trial”** / **“Invulnerable Dash”**，29 种死因零裸 key）· **1130 自动化测试全绿（`tests/suites/` 4 套件，含真人配装 4 档全 6 Boss 胜率门禁、`[35]`–`[46]` 真实行为/导航/迷宫/援军落点/家园基地一二期/生态纯化/商人三选一遗物缓存防重随/起手武器存档/零重叠与高房苔藓岩壁/全房防埋墙/端到端出征/4 项突变/R6–R8 五视角回归、全生态远景地块/6 道具/6 小宠物/8 头背饰品断言，2/2 零抖动、0 退出泄漏）** · 9 张自动实机截图 · `tools/audit_rooms.py` 巡检 · `tools/analyze_playtest_log.py`（含真实躲避率汇总）· GitHub Actions 三平台 CI 导出 |

---

## 三、模块边界（职责一目了然）

- **全局服务层（`scripts/autoload/` & `scripts/systems/`）**：配置加载（`DataLoader`）、设置与显示/改键（`SettingsManager`）、实机遥测（`DebugLogger`）、国际化与 CJK 字体（`LocaleManager`）、设备识别（`InputDeviceTracker`）、音频与自适应音乐（`AudioManager`）、状态编排（`GameState`，核心计算与存档已拆至 `StatCalculator` / `SaveManager`）。
- **表现层（`scripts/visuals/`）**：`HeroineRig`（16 姿势主角 + 皮肤自动加载）、`HeroineAccessories`（3 槽纯观赏饰品挂载）、`CompanionPet`（6 只纯观赏跟随小宠物）、`OriAtmosphere`（视差与生态色温）、`SpellFX` / `SlashFX`（着色器法术与武器轮廓）。
- **战斗与关卡层**：`scripts/player/`（`Player` + `PlayerVFX`；打击感、物理、HK 进阶技巧、0.055s 精准弹反（**对 Boss 需 `>=0.42s` 主动停手间隔**）、弹幕弹反零无敌、**Boss 破绽触发已收紧为：必须暗影无敌冲刺 + 间隔 `>=1.0s` + 真正避开非接触攻击/弹幕**、**`player_dash`/`player_dodge` 遥测埋点**、12 武器专属暴击及真实死因/死亡帧展示）、`scripts/enemies/`（`EnemyBase` 攻击令牌上限 `2` **已覆盖全部 14 种常规/精英怪**、**全 6 种非 Boss 飞行怪启用 `World` 碰撞 + `apply_air_altitude_leash()` 双向高度限位**、**地面怪凹陷地形快速脱困**、**Boss 破绽窗口（`3.0s`：`1.30×` 金字伤害 + 脉冲金边 vs 破绽外 `0.48×` 灰字伤害 & `0.35×` 能量/橙血，并广播 `GameState.boss_opening_changed`）**、`pick_weighted_attack` 距离加权防连招、Voltaic 精英 0.5s 预警圈、`EnemyProjectile` `_consumed` 防同帧多段、Boss 调优（`MyceliumMatriarch` `2650 HP` / 悬停 `y=755` / 瞄准提灯炸弹 / 3 枚下射孢子 / `0.38s` 后摇、`PrismSeraph` `3650 HP`、`EclipseTwins` `2150 HP / 1.05s CD`）+ 23 个敌人/Boss）、`scripts/world/`（**`HubStation` 家园基地 5 类交互站，已预埋 `hub_*.png` 自动加载钩子**；每章 7 房随机路径且**每章保底包含 1 间标志性三层迷宫大房**、双波伏击/精英房、地形搭建、跑酷机关、`WeaponRack` 局内换装降 1 级防白嫖 / 基地自由试手、`SpiritMote` 换房自动拾取、`PreviewCapturer`）。
- **界面与编排层**：`scripts/ui/`（含独立 `TitleScreenUI`、**`ExpeditionUI` 出征之门模式/升格选择弹窗**、`StoryCurtainUI` 开场/通关帷幕含不透明底色与裁剪远景底衬；**3 格离散充能能量条**、**Boss 血条破绽金边与 `破绽已开` 横幅**、**仅剩 `1–2` 只离屏非 Boss 怪时显示柔和琥珀边缘箭头**、**基地内自动隐藏无怪可练的引导步骤**、**手柄/键盘焦点驱动图鉴详情栏与 HUD 遗物提示、路线图内嵌卷轴说明图例**、HUD 正文字号放大、桌面端跳过移动端安全区、单一数据源 `EnemyBase.get_boss_phase_threshold()` 驱动 Boss 转阶段血条刻度、760×740 商人（**每章武器强化最多 1 次，品级上限随幕递增 `+1/+2/+3`**） / 1140×740 双列圣所升级面板、**结算面板首选「返回庇护所」兼顾「立刻再战」与「返回标题」**、图鉴支持 `open_codex(initial_tab)` 直开衣橱、暂停滑条实时百分比、7 房波次/精英/备选 Boss 路线图；统一聚焦/滚动/取消协议）、`scripts/Main.gd`（主控编排，标题页与战后默认落回 `hub_haven` 微光庇护所，**传送门离开前对未领奖励及残血 `<30%` 进 Boss 房二次确认提醒**，进 Boss 房提示破绽规则，飞升改为通关全 3 章后解锁，脱战被动回能封顶 `20 < 33`，**进入 Boss 房及击杀 Boss 均自动清零残留诅咒，精英房卷轴避让传送门 `>=130px` 且交互优先高于传送门**）。
- **R2/R3/R4 与玩家成长校准快照**：**全部 3 章共 30 个战斗房及 `ChallengeChest` 3 生态区试炼刷怪池已 100% 纯化为全手绘原生生态阵容**（Act 2 `conservatory` 零灰烬/毒炸怪、Act 3 `ashen_spire` 零寒霜/苔藓怪；零占位怪、零跨区串味）；**商人遗物与卷轴均已升级为三选一（取消时脚下掉落防吞单）**、`preferred_starter_weapon_id` 已持久化进 `SaveManager`；**局内成长曲线已收紧**（`WEAPON_TIER_DMG_MULT = [1.0, 1.14, 1.28, 1.44]` + 每章限强化 1 次；卷轴改为近战/法术 `1.09`、生存生命 `1.07`、副生命 `1.03`）；`mote_drop` 按 7 房节奏校准至估算 **`~5.00`** 局买满圣所（`meta=5225, est_run=1046`）；全 43 房 14 类物件零埋入实心块；**家园基地二期已上线**（已解锁未装备小宠物在长椅旁自由散步 + 随 Boss 击败/飞升解锁渐进点亮 `1–6` 盏暖金天棚灯火）。**当前 `[37]` 真人配装（含遗物：Act 1 `1` 件 / Act 2 `2` 件 / Act 3 `4` 件）全 6 Boss 四档胜率门禁实测**（真实 `1.5s` 无敌冲刺冷却，3 固定种子 `[101,202,303]`）：**`Face-Tank` `4/18` (22.2% `<=25%`)**、**`Dash-Spam` `4/18` (22.2% `<=25%`)**、**`Average-Player(1.0/s,60%)` `18/18` (100% `>=45%`)**、**`Skilled-Player(1.7/s,80%)` `18/18` (100% `>=80%`)**（注：前 4 位 Boss 均 `0/3, 0/3, 3/3, 3/3`，`mycelium_matriarch` `2/3, 3/3` 与 `eclipse_sol` `2/3, 1/3` 仍需真人试玩复核）。
- **R6 / R7 五视角复审纯代码修复快照**：凝神新增 `_focus_started_this_press`（长按进入凝神后无论松键/移动/受击打断均不误烧药瓶）；普通位移冲刺破绽门限 `>=0.68s`、主动弹幕弹反（`>=0.70s` 间隔开 `1.5s` 短破绽）/招式期下劈/下砸无敌均奖励破绽；双子破绽信号防误关、`BLINK_SIDE` 关接触伤害；`WindUpdraft` 跳跃优先并补风声；`MerchantUI` 卷轴为 `60` 微光三选一单卷轴；`preferred_starter_weapon_id` 跨「立刻再战」保留；`ONBOARDING_STEPS` 为 `dash → pogo`；**R7 回归修复**：清零 `AetherJelly`/`AshGargoyle` 立绘双重偏移、补 `AetherJelly`/`RuneSentinel` 硬直中断、修复 `ThornCrawler` 滚动旋转覆盖与全程前摇环、补 `EmberJuggernaut` 血条/拼刀星标/无 `camera_rig` 砸地伤害、补 `PlagueBomber`/`AshGargoyle`/`ThornCrawler` 释放与撞墙/砸地音效、修复 `HUD._refresh_all()` 基地切语言标题回退、加 `HubStation` 呼吸浮沉与 `ScrollPedestal` 防过曝调光、统一最后 3 处双语术语残留。

---

## 四、目录、物理层与验证速查

### 核心目录
- `assets/art/` — **3/3 生态区专属手绘远景**（`bg_glimmerwood_far` / `bg_conservatory_far` / `bg_ashen_spire_far` + `bg_boss_far` / `bg_shrine_far`）、**3/3 生态区专属无缝地块与法线图**（`tex_mossy_earth` / `tex_conservatory_stone` / `tex_ashen_basalt`）、**24/24 敌人手绘立绘及法线图**、**5/5 基地站点手绘立绘**（`hub_{keeper,bench,wardrobe,codex}.png` + `portal_arch.png`）、**6/6 高频手绘交互道具**（`prop_training_dummy` / `prop_chest_cursed` / `prop_chest_vault` / `prop_power_scroll` / `prop_gamble_shrine` / `prop_bounce_flora`）、**6/6 全手绘观赏小宠物**（`pet_*`）、**8/8 头背手绘饰品**（`accessories/acc_*.png`，均已烘焙 mipmap；`heroine/` 含 16 张主角姿势帧）
- `assets/audio/` — 59 个程序合成 WAV（占位 BGM 循环 + 战斗叠加轨 + 3 条生态区环境底噪 + 3 条材质脚步声 + 火焰喷口嘶声 + Boss 登场/胜利演出音 + HK 风格 SFX/高可闻度预警音）
- `data/` — JSON 配置（43 房 = 42 闯关房 + `hub_haven` 基地 / 24 敌人 / 12 武器 / 40 遗物 / 6 词缀 / 12 升级）与 `i18n/{en,zh_CN}.json`
- `shaders/`、`tests/`（`TestRunner.tscn` + `suites/` 4 领域测试套件）、`tools/`（音效/美术/图标/房间巡检 `audit_rooms.py`/试玩日志分析脚本）

### 物理碰撞层
| 层号 | 位值 | 用途 | 层号 | 位值 | 用途 |
|---:|---:|---|---:|---:|---|
| 1 | 1 | `World` 实心地面/高台/墙体 | 5 | 16 | `PlayerHitbox` 斩击/法术判定 |
| 2 | 2 | `OneWay` 可下穿浮台 | 6 | 32 | `EnemyHitbox` 攻击/弹幕/火口 |
| 3 | 4 | `Player` 主角 | 7 | 64 | `Interactable` 门/宝箱/音叉/弹跳菌/气流 |
| 4 | 8 | `Enemy` 敌人 | 8 | 128 | `Collectible` 微光球掉落物 |

### 常用验证命令
```bash
godot --headless --path . --editor --quit                    # 导入资产
godot --headless --path . res://tests/TestRunner.tscn        # 全量无头测试（须 0 failed）
godot --path . -- --capture-preview --locale=zh_CN           # 生成 9 张实机截图（须 0 泄漏）
```
