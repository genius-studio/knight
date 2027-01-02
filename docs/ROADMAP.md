# 未来：战略路线图与商业验收清单 — Project Knight (`knight`)

> **文档定位**：面向核心开发者的**未来规划入口**（高层战略分工 + Demo → EA → 1.0 逐项验收清单 + 已完成里程碑速览）。  
> **配套阅读**：过去避坑 → [LESSONS.md](LESSONS.md) · 现在全景 → [OVERVIEW.md](OVERVIEW.md) · 玩法设计 → [GDD.md](GDD.md) · 协作红线 → [AGENTS.md](../AGENTS.md)

---

## 0. 高层战略视图（AI 独立 vs 人类/外部资源）

> **三大已定方向（2026-12-27，源自第三方深度评测 `ASSESSMENT.md`）**：  
> 1. **画风定为手绘**（启用 mipmap + 线性过滤，逐步用骨骼拆件与手绘资产替换占位物）；  
> 2. **音乐找作曲**（先以微光森林 90–150s 三层循环为样板，现有合成音轨仅作占位）；  
> 3. **重开保留实际获得的微光**（死亡/重开/回标题/退出统一结算，不含 `starting_gold` 赠送额，离开前弹窗确认）。  
> **阶段一「止血」已完成（2026-12-27）**：V1 着色器去双乘、X1 轮廓闪白、R1–R5、C1–C3/C18、U1–U2、I1–I2、P8 与双语 README 纠错全部落地并有 `[28]` 回归测试。  
> **阶段二「战斗成立」已完成（2026-12-27）**：10 种地面怪悬崖检测（C4）、切武器冷却防 cancel（C5）、砍盾不给收益 & `EmberJuggernaut` 盾生效（C6/C13）、弹幕与近战墙体遮挡（C7）、Boss 纵向身体判定 & 2 次弹反硬直门槛（C8）、飞升伤害统一收口（C9）、`PlagueBomber` 精确弹道（C10）、`MyceliumMatriarch`/`PrismSeraph` 横扫贴地命中（C11/C12）、`VineHopper` 转身防卡（C14）、`GaleHarpy` 地形碰撞（C15）及过厚保护机制收敛。  
> **阶段三/四/五零配额项已完成（2026-12-27）**：72 张角色/主角贴图开启 `mipmaps`（V2）、地板裙边适配 `16:10`（V9）、移除温室竖条与植物防挡陷阱（V10/V11）、59 WAV 全加 `8ms` 尾淡出（A5）与 `>300Hz` 重击/Boss 预警重做（A1，`<-2.5dB` 损失）、8 路 `AudioStreamPlayer2D` 空间声像（A3）+ `flame_vent_hiss`（A4）+ 命中/UI 层级拉宽（A2）+ 结算音频低通（A6）、标题页设置入口（U5）、失焦/断手柄自动暂停（I6）、`LB/RB` 切页（I8）、战斗隐藏鼠标（I13）、减弱闪光/震动开关（X2）及字号放大（X3）。  
> **评测修复阶段 1（快速修复）& 阶段 2（数值与循环重做）已完成（2026-12-27）**：桌面端 `SafeAreaLayout` 跳过菜单栏偏移、`project.godot` 启用 `default_texture_filter=2` 激活 mipmap、死亡保留主角并播 `heroine_death` + 记录真实死因、Boss 血条转阶段刻度对齐（`0.50` / `0.55`）、商人 `760×740` / 圣所 `1140×740` 双列大面板、Voltaic 精英 `0.5s` 预警圈、`vampiric_frenzy` 双语对齐 `+4/s`、换房自动拾取微光、清零退出 `2 ObjectDB` / `slam_impact.wav` 泄漏；Boss HP 上调 ×3.2–4.0 & 常规怪 ×1.35、全 6 Boss 改为距离加权防重复选招 + 修复 `MyceliumMatriarch` 贴身盲区、`EnemyProjectile._consumed` 修复同帧多段击杀、脱战被动回能封顶 `20 < 33`、拼刀窗口收紧至 `0.055s` 且弹幕弹反不再送无敌、12 武器全补 `crit_condition` 暴击条件、`WeaponRack` 换装降 1 级、飞升改为全 3 章通关解锁，并新增 `[31]` Boss 站撸 Bot 存活门禁。  
> **评测修复阶段 3（单局内容、节奏与 UI 打磨）已完成（2026-12-27）**：每章扩充至 **7 房（4 战斗房：含第 2 战双波伏击房 & 第 3 战精英奖励房）**、`RoomBuilder.spawn_enemy_instance()` 统一生成、Boss 击杀清零残留诅咒、全部 **14** 种常规/精英怪接入攻击令牌（上限 `2`）、常规斩击 `SlashFX` 加厚提亮、`RunEndUI` 补齐耗时/武器/遗物/击败来源、`CodexUI` 新增 `HFlowContainer` 图鉴徽章网格、`PauseUI` 滑条补实时百分比、`RunMapOverlay` 支持 7 房布局+双波/精英标签+备选 Boss 预览（`[32]` 回归测试）。  
> **评测收尾打磨波（首印象/引导/叙事/经济）已完成（2026-12-27）**：`TrainingDummy` 默认隐藏伤害字且换为柔和旧木布色、`SecretWall` 降为微弱裂纹（不再蓝框剧透）、新手引导扩至 **7 步（新增第一章“弹反”且改为命中/真回血判定，提示移至底部居中视线区）**、`zh_CN.json` 术语 100% 统一为“弹反”、能量条重画为 **3 格离散充能槽** + 卷轴悬停说明 + HUD 字号提升、新增 `StoryCurtainUI`（开场与通关帷幕）、圣所升级与蓝图定价上调 `~1.55×` 适配 7 房产出，并沉淀两轮评测 5 条铁律至 `docs/LESSONS.md`（`[33]` 回归测试）。  
> **R2 复评根治波与 5 条防复发硬门禁已完成（2026-12-27）**：`RoomBuilder.snap_to_walkable_floor()` 根治精英房卷轴埋地（`60/60` 可达）、`LocaleManager.has_key()` + 补齐 4 早期怪名与非 Boss 弹幕 `source_id` 根治死亡结算裸 key（`29×2` 零泄漏）、第 2 波援军加 `0.85s` 红色预警光圈、引导 `parry` 移至末步（不挡法术/治疗）、收紧橙血（`0.30 / 1.65s / 6–10`）+ 法术 `30` + Boss 伤害 `×1.20`、第一章 100% 全手绘怪阵容、校准微光产出至估算 `5.08` 局买满、`eclipse` 隐藏血条刻度 / `prism_seraph` 对齐 `55%`、路线图字号 `10→13`、武器架明示强化 `-1`、`StoryCurtainUI` 接入远景底衬。  
> **R3 步骤 1（确定性测试 & 真实行为门禁）已完成（2026-12-29）**：Boss-Bot 固定 3 种子 `[101, 202, 303]` 并覆盖全 6 位 Boss（消除随机抖动，连续 5 次运行结果完全一致）；新增 `[35]` 直接实例化真实 `Main.tscn` 验证精英卷轴高台落点、Wave 2 首帧零刷怪+预警圈、Boss 击杀清零诅咒、换房自动收微光、`astral_spear` 凌空暴击、`voltaic` 精英 0.50s 预警、`0.055s` 拼刀窗口与弹幕弹反零无敌（`941 passed, 0 failed`，0 泄漏）。  
> **R3 步骤 2（小 Bug 修复与单一数据源收口）已完成（2026-12-29）**：`Player._get_nearest_interactable()` 严格优先奖励/祭坛高于 `ExitPortal` 且精英卷轴避让传送门 `>=130px`；进入 Boss 房立即驱散残留诅咒并提示（击杀清零保留双保险）；`StoryCurtainUI` 底色改全不透明 `a=1.0`、开场隐藏 HUD 并用 `AtlasTexture` 裁剪 `62%` 远景消除镜像；补齐 `MossColossus`/`HollowedStag`/`VoidReaver` 弹幕 `source_id`；抽离 `EnemyBase.get_boss_phase_threshold()` 作为 5 位转阶段 Boss 与 `HUD` 血条刻度的单一数据源；12 把武器中英文描述全部补齐暴击触发条件；新增 `[36]` 真实行为回归测试（`952 passed, 0 failed`，2/2 零抖动、0 泄漏）。  
> **R3 步骤 3（Boss「破绽窗口」战斗规则、`PrismSeraph` 强化与双胜率门禁）已完成（2026-12-29）**：`EnemyBase` 新增 `3.0s` 破绽窗口（闪避 Boss 攻击或停手 `>=0.42s` 主动弹反触发；破绽内 `1.30×` 伤害，破绽外 `0.65×` 伤害与 `0.35×` 能量/橙血，金边 rim 高亮与双语 `破绽！`/`OPENING!` 浮字）；`PrismSeraph` 强化至 `3350 HP`、增发瞄准羽箭并收紧冷却；新增 `[37]` 多种子双胜率门禁（`Fast-No-Dodge` **1/12 (8.3%)** vs `Slow-Dodge(65%)` **11/12 (91.7%)**；`MirrorWarden` 1/4 vs 4/4、`PrismSeraph` 0/4 vs 4/4、`AstralSovereign` 0/4 vs 3/4；`960 passed, 0 failed`，2/2 零抖动、0 泄漏）。  
> **R3 步骤 4（全 3 章战斗房去占位化）已完成（2026-12-29）**：在 Nano Banana 美术配额恢复前，按空中→空中、地面→地面职责将第二/三章（琉璃温室 18 处 + 烬光圣殿 21 处，共 **39 处**）占位怪临时替换为已手绘敌人（6 个待生图敌人脚本与 `data/enemies.json` 保留待配额恢复后回归）；`[34]` Gate 3 升级为自动扫描全 3 章 **30/30** 战斗房磁盘立绘（`missing sprites: []`）；经济 Gate 4 实测 **`5.25` 局买满**（`meta=5225`, `est_run=995`）；`960 passed, 0 failed`，2/2 零抖动、0 泄漏。  
> **焦点驱动 UI 说明补齐已完成（2026-12-29）**：`CodexUI` Tab 0 已解锁徽章改为可聚焦按钮并新增底部详情栏（`focus_entered` / `mouse_entered` 双驱动，零鼠标可查全部遗物/武器/敌人说明）；`GameHUD` 遗物徽章补齐 `FOCUS_ALL` + `focus_entered`/`focus_exited` 提示；`RunMapOverlay` 底部新增双语卷轴图例（手柄按住地图即可看懂 6 项卷轴缩写）；新增 `[38]` 回归测试（`966 passed, 0 failed`，2/2 零抖动、0 泄漏）。  
> **首份真人试玩漏网修复已完成（2026-12-29）**：根据 `.playtest_logs/latest.jsonl` 发现的 `plague_bomber` 漏网来源，抽离 `ChallengeChest.get_trial_enemy_types()` 将 3 生态区试炼宝箱刷怪池全部替换为 100% 手绘怪（`glimmerwood: thorn_sentinel/gale_harpy`、`conservatory: frost_lancer/crystal_weaver`、`ashen_spire: shade_assassin/crystal_weaver`），并扩展 `[34]` Gate 3 同步扫描 30 个战斗房 + 3 个试炼宝箱池（`966 passed, 0 failed`，2/2 零抖动、0 泄漏）。  
> **首份真人试玩地形导航修复已完成（2026-12-29）**：将全部 6 种非 Boss 飞行怪统一启用 `World` 碰撞（补齐 `CrystalWeaver`/`AetherJelly`/`RuneSentinel` 之前缺失的 `collision_mask = 1`），并为 `CrystalWeaver`/`SporeWisp` 增加向上偏置拉扯防钻地；在 `EnemyBase` 统一新增凹陷地形检测（左右 `145px` 双墙射线）与跃起/安全台面脱困机制（`0.65s` 尝试跃起、`2.20s` 安全上移）；新增 `[39]` 回归测试（`970 passed, 0 failed`，2/2 零抖动、0 泄漏）。  
> **双向地形杀已完成（2026-12-29）**：`CrystalHazard` 与 `FlameVent` 启用 `collision_mask = 12`（Player + Enemy），常规/精英怪入刺造成 `45%` 最大生命穿刺（`地形穿刺！`/`SPIKE IMPALE!`）、入火造成 `35%` 最大生命灼烧（`烈焰处决！`/`SCORCHED!`），Boss 伤害封顶（`32`/`28`）；`Player` 记录 `_last_safe_ground_pos`，宽刺坑（`>=180px`）失足自动安全回弹；新增 `[40]` 回归测试（`976 passed, 0 failed`，2/2 零抖动、0 泄漏）。  
> **3 间标志性立体迷宫大房与离屏敌方边缘箭头已完成（2026-12-29）**：将三章各 1 间战斗房（`whispering_hollow` `3200×1920`、`refracted_well` `3200×1960`、`cinder_vault` `3240×1960`）升级为 *空洞骑士* 式 Z 字三层折返迷宫（`OneWay` 叠层全满足 `>=180px` 净空、高处出口、宽刺坑安全回弹、弹跳菌/上升气流、双向火焰喷口与左上角跑酷支路宝箱）；`GameHUD` 新增 `EnemyEdgeIndicator`（仅剩 `1–2` 只离屏非 Boss 怪时显示柔和琥珀方向箭头）；经济 Gate 4 实测 **`5.18` 局买满**（`meta=5225`, `est_run=1009`）；新增 `[41]` 回归测试（`980 passed, 0 failed`，2/2 零抖动、0 泄漏）。  
> **连续凝神回血、飞行怪高空限位与必出迷宫房已完成（2026-12-29）**：`Player` 按住治疗键可在能量与血量允许时连续凝神回血（松开仍防误喝药瓶）；`EnemyBase.apply_air_altitude_leash()` 接入全部 6 种非 Boss 飞行怪（过高自动回降至可斩击高度，过低向上偏置防钻地）；`RunGenerator` 保底每章包含 1 间标志性迷宫大房，并新增 `--room=<id>` 启动参数直达指定房间测试；新增 `[42]` 回归测试（`985 passed, 0 failed`，2/2 零抖动、0 泄漏）。  
> **援军安全台面刷点与凹槽气流弹跳修复已完成（2026-12-29）**：新增 `RoomBuilder.pick_wave2_spawn_pos()` 将双波援军严格落在宽阔高台并避开 `wind_updrafts` 气流井（全 30 战斗房 122 个刷点 `0` 落坑/`0` 进气流/`0` 埋墙）；兼容 `wind_updrafts`（`w`/`width`, `h`/`height`）与 `flame_vents`（`h`/`jet_height`, `phase`/`offset`）双键名；`EnemyBase._update_pit_escape()` 对双墙凹槽改为 `0.45s` 直接安全脱困到上方台面（消除在气流槽内反复原地起跳的“浮空假象”）；新增 `[43]` 回归测试（`988 passed, 0 failed`，2/2 零抖动、0 泄漏）。  
> **气流可控悬停斩击与 3 间全实心*遗忘十字路*迷宫洞室重构已完成（2026-12-29）**：`WindUpdraft` 改为可控浮力（默悬 `-300`、挥砍稳悬 `-110`、按住跳/上高速爬升、按住下可控下降）；`RoomBuilder` 底裙 `+240px` 仅限最底部外墙地板，杜绝中层岩板往下透黑边；`whispering_hollow`、`refracted_well`、`cinder_vault` 全部移除 `one_way` 浮岛（`989 passed, 0 failed`，2/2 零抖动、0 泄漏）。  
> **3 大差异化*空洞骑士*空间原型已落地（2026-12-29）**：将 3 间标志大房重塑为截然不同的全实心架构（均 `0` 浮岛、`[3]` 全六项通过）——第一章 `whispering_hollow`（苍绿之径：高崖进出 + U 型双刺坑棘谷 + 悬垂岩顶 `3200×1920`）、第二章 `refracted_well`（泪水之城×水晶山峰：竖高 `2480×2360` 中央光井塔楼 + 7 层左右交替壁龛）、第三章 `cinder_vault`（深邃巢穴×白宫：`3240×1960` “回”字形双通道实心石廊 + `2200px` 黑曜石隔断 + 3 处双向火柱）（`989 passed, 0 failed`，2/2 零抖动、0 泄漏）。  
> **家园基地第一期 `hub_haven`（微光庇护所）已落地（2026-12-29）**：独立非战斗基地房（不改动任何局内休整/整备房），包含 5 类 `HubStation`（长椅回满生命能量药瓶、更衣镜直达图鉴衣橱页、进度感知动态台词守灯人 NPC、图鉴石碑、出征之门 `ExpeditionUI` 统管标准冒险+升格阶数/星历试炼/Boss 连战），复用圣所祭坛、基地自由试手武器架与训练木桩；标题页与结算面板「返回庇护所」均直达 `hub_haven` 并保留武器选择；新增 `[44]` 回归测试（`1010 passed, 0 failed`，2/2 零抖动、0 泄漏）。**第二期规划**：已解锁小宠物在长椅周边自由散步互动、随进度渐进点亮的庇护所灯火氛围。  
> **高房苔藓镶边、宽隔断岩壁立面与实心块重叠修复已完成（2026-12-30）**：`RoomBuilder._build_solid_block()` 动态传入 `room_w`/`room_h`，修复 `whispering_hollow`/`cinder_vault`/`refracted_well` 底层 `y > 1400` 缺失苔藓镶边/边缘光/植被及 `cinder_vault` 中央 `2200px` 隔断缺失有机岩壁立面的问题；收窄 `sunken_ruins`、`prism_vault` 各 `20px` 消除内部实心块重叠；`[41]` 新增 3 项防复发断言（`1013 passed, 0 failed`，2/2 零抖动、0 泄漏）。  
> **R4 复评全面整改已完成（2026-12-30，提交 `1e6f54a` + `b9aee08`）**：① 收紧 Boss「破绽」触发（必须暗影无敌冲刺 + `>=1.0s` 间隔 + 避开非接触攻击/弹幕），升级 `[37]` 为真实 `1.5s` 冷却全 6 Boss 三策略胜率门禁；② 新增破绽金边脉冲、血条 `破绽已开` 横幅、破绽外灰字伤害、进 Boss 房规则提示及基地内隐藏战斗引导；③ 修复 `astral_spire`/`cinder_vault` 埋墙弹跳菌、新增传送门未领奖励与残血 `<30%` 进 Boss 房二次提醒、`HubStation` 预埋 `hub_*.png` 自动加载钩子；④ 新增 `[45]` 全 43 房防埋墙、端到端 `hub_haven → ExpeditionGate → sanctuary_start` 及 4 项突变门禁，同步修正 README/GDD 旧“5 房”口径并沉淀 4 条防复发铁律至 `docs/LESSONS.md`。  
> **局内成长曲线收紧与真人配装 4 档门禁已完成（2026-12-30，提交 `96715b1`）**：基于 `ASSESSMENT_PLAYER_SKILL.md` 真人记录校准——① `MerchantUI` 每章武器最多强化 1 次（上限随幕递增 `+1/+2/+3`），武器品级倍率收紧为 `[1.0, 1.14, 1.28, 1.44]`；② 卷轴复利收紧（近战/法术 `1.09`、生存生命 `1.07`、副生命 `1.03`）；③ `EnemyBase.BOSS_GUARDED_DMG_MULT` 收紧为 `0.48`，修复 `MyceliumMatriarch` 悬停高度与反制机制；④ 新增 `player_dash`/`player_dodge` 遥测并在 `tools/analyze_playtest_log.py` 输出真实躲避率；⑤ `[37]` 升级为**真人配装（含 1/2/4 件遗物）全 6 Boss 四档胜率门禁**。  
> **R6 五视角评审团纯代码 P0/P1 修复已完成（2026-12-30，提交 `180a216`）**：① **HK 战斗手感**：修复凝神长按 `>=0.35s` 松开误烧药瓶、冲刺破绽门限调整为 `>=0.68s`、主动弹幕弹反（`>=0.70s` 间隔开 `1.5s` 短破绽）/招式期下劈/下砸无敌均奖励破绽、双子破绽信号防误关 & `BLINK_SIDE` 关接触伤害、`WindUpdraft` 跳跃优先并补风声；② **肉鸽循环**：`MerchantUI` 卷轴改为 `60` 微光三选一单卷轴、`preferred_starter_weapon_id` 跨「立刻再战」保留基地武器；③ **新手与文案**：`ONBOARDING_STEPS` 调为 `dash → pogo`、基地房间名简化为「微光庇护所」、Boss 破绽提示延后至标题卡结束并去掉 `"Shade-Dash"`、同步卷轴提示 `+9%/+9%/+7%` 与统一双语术语（`飞升`/`微光`/`Astral Trial`）；④ **画面与音频快赢**：出征大门复用 `portal_arch.png`、`OriAtmosphere` 新增 `hub` 暖黄氛围、破绽开启/结束/护甲闷响/传送门警告音效分流、基地弹窗补齐低通滤波及 `play_sfx_at` headless 保护；新增 `[46]` 回归测试（**`1043 passed, 0 failed`**，2/2 零抖动、0 泄漏）。  
> **美术 Wave 1–3 全量收官（2026-12-31，定时唤醒自动完成）**：① 基地 4 大站点全部手绘完成并带 Sobel 法线图与 mipmap（`hub_keeper`、`hub_bench`、`hub_wardrobe`、`hub_codex`，出征大门复用 `portal_arch.png`，**基地 5/5 零几何占位**）；② 最后 **6 个敌人立绘全部补齐**（`ember_juggernaut`、`aether_jelly`、`ash_gargoyle`、`plague_bomber`、`rune_sentinel`、`thorn_crawler`，全部 `rem_key_px=0` + Sobel `_n.png` + mipmap，**24/24 全敌人独立手绘完成，零占位、零换皮**）。  
> **6 位新立绘敌人回归第二/三章生态池已完成（2026-12-31，提交 `dbccd71`）**：① 将全部 6 位新敌人按原生生态与空/地职责恢复回第二/三章 **18 间战斗房**（`ember_juggernaut ×10`、`aether_jelly ×3`、`ash_gargoyle ×8`、`plague_bomber ×5`、`rune_sentinel ×13`、`thorn_crawler ×2`）；② `ChallengeChest.get_trial_enemy_types()` 更新为生态差异化全手绘池（`conservatory: frost_lancer/aether_jelly`、`ashen_spire: ember_juggernaut/ash_gargoyle`）；③ 经济 Gate 4 实测 **`5.02` 局买满**（`meta=5225, est_run=1041`）。  
> **R7 五视角评审团复审与纯代码 P1/P2 修复已完成（2026-12-31，提交 `a2804e6`）**：画面总监首次过线 **`8.7 PASS`**、展会纯新手 **`9.0 PASS`**、5-BC 死亡细胞 **`8.9 PASS`**、音频 **`8.8 PASS`**；HK 动作速通精准抓出的 **4 项 P1**（`AetherJelly`/`AshGargoyle` 立绘双重偏移、`ThornCrawler` 旋转被覆盖与前摇不可见、`EmberJuggernaut` 血条/拼刀星标/砸地判定、`Player` 凝神打断防误烧药瓶）以及硬直/释放音效/`HUD._refresh_all()` 基地标题/`HubStation` 呼吸动态/`ScrollPedestal` 调光与双语残留术语全部修复入库。  
> **画面总监 P1 四张高频手绘道具全量落地（2026-12-31，提交 `36514ef`）**：① `prop_training_dummy`（`TrainingDummy.gd` 营地木桩，彻底消除首屏右侧几何十字假人）；② `prop_chest_cursed`（`CursedChest.gd` 暗黑铁木诅咒魔眼箱）；③ `prop_chest_vault`（`ChallengeChest.gd` + `ParkourChest.gd` 鎏金秘宝/试炼箱）；④ `prop_power_scroll`（`ScrollPedestal.gd` 翠缎红印羊皮卷轴，消除战斗房中央平板泛白矩形）。  
> **手绘观赏小宠物 Wave 1–2（6/6）全量收官（2026-12-31，提交 `1bc4f94` + `e9ded86`）**：① `pet_glimmer_wisp`、`pet_moss_shroom`、`pet_prism_moth`、`pet_mini_grimoire`、`pet_eclipse_orbs`（星盘内环镂空零咬边）、`pet_astral_drake` 全部 **`rem_key_px=0`** + Sobel `_n.png` + mipmaps；② `CompanionPet.gd` 自动加载钩子零碰撞体纯观赏。  
> **P2 手绘美术收官（2026-12-31，提交 `fc2e388`）**：① `bg_conservatory_far.png`（`2560×1080`）；② `prop_gamble_shrine.png`（`GambleShrine.gd`）；③ `prop_bounce_flora.png`（`BounceFlora.gd`）。  
> **纯代码 P2 打磨 + 家园基地二期（2027-01-02，提交 `3a2a91b`）**：生态纯化（Act 2/3 零串味）、经济 Gate 4 **`5.00` 局**、商人遗物三选一防吞单、起手武器写入存档、试炼箱动态宽度、局内弹窗低通滤波、`SpellFX` 剪影防过曝、`hub_haven` 漫步小宠物与渐进天棚灯火。  
> **Batch 2/3：第 2/3 章专属无缝地块 + 8/8 头背手绘饰品收官（2027-01-02，提交 `37adf51`）**：`tex_conservatory_stone.png`、`tex_ashen_basalt.png`（无缝 `np.roll` 法线图 + mipmaps）及全部 **8/8 件头部+背部手绘饰品**（`rem_key_px=0` + mipmaps）。  
> **R8 五视角评审团严审与 P1 全量清零（2027-01-02）**：画面总监 **`8.9 PASS`**、展会纯新手 **`9.1 PASS`**、5-BC 死亡细胞 **`8.8 PASS`**、音频 **`8.6 PASS`**、HK 动作 **`8.4`**（R7 4 项全过）；已一次性修复五位评委全部 P1/高价值 P2——① 清零 `PrismSeraph`/`MyceliumMatriarch`/`CrystalWeaver`/`GaleHarpy` 双重纵向偏移并补 `AshGargoyle`/`CrystalWeaver`/`SporeWisp` 硬直中断；② 修复 `AshGargoyle` 无效 SFX key `"spell_cast" → "spirit_lance"` 并严格配对诅咒/血祭低通滤波；③ `RelicPedestal` 缓存三选一候选防取消免费重随、对齐商人遗物文案、修复 `ChallengeChest` 窄房边界；④ `EnemyEdgeIndicator` 过滤 `hub_haven` 与 `training_dummy`、错开标题主角与守灯人站位、为 PNG 模式饰品补微动效，**`1130 passed, 0 failed`**（2/2 零抖动、0 泄漏）。

| 阶段 | 核心目标 | AI 可独立推进 | 依赖人类 / 外部资源 |
|---|---|---|---|
| **阶段 A：Demo (`v0.2.x`)** | 第一印象零占位、20–30 分钟无槽点可玩 | 补齐最后 6 张敌人立绘（等配额）+ 可选 2 张第 2/3 层地砖贴图（衣橱/3 槽饰品框架代码已上线） | 真人试玩收集 `.playtest_logs/latest.jsonl` 校准 Boss/能量/帧耗时 |
| **阶段 B：EA (`v0.5.x`)** | 支撑 5–15 小时重玩、具备商业发行门槛 | **【高优先】主角手绘服装/饰品资产 + 主角关键多帧动画精修（挥砍过渡/起跳落地缓冲帧）**、挑战裂隙、NPC 对话框架、音频格式切换 | 正式游戏名与商标排查、长循环编曲/外包、Apple/Win 签名证书、Steamworks 接入与低配/掌机压测 |
| **阶段 C：1.0 (`v1.0.0`)** | 完整口碑作品与长线终局生态 | 多语种框架、移动端触控调优 | 6 大 Boss/核心怪精细多帧动画预算、开场演出/真结局叙事定稿、海外发行与本地化校对 |

---

## 1. 当前资产与完成度快照

### 1.1 客观量化盘点
| 维度 | 当前数据 |
|---|---|
| 代码规模 | `89` 个 GDScript 文件、`25,285` 行代码、`12` 个 Shader |
| 自动化验证 | `1130 passed, 0 failed`（`tests/TestRunner.tscn`，2/2 连续运行零抖动、含 `[35]`–`[46]` 真人配装 4 档全 6 Boss 胜率门禁/真实行为/导航/迷宫/援军落点/家园基地一二期/生态纯化/商人三选一遗物缓存防重随/起手武器存档/零重叠与高房苔藓岩壁/全房防埋墙/端到端出征/4 项突变/R6–R8 五视角回归、全生态远景地块/6 道具/6 小宠物/8 头背饰品断言，0 泄漏）、9 张实机预览截图、三平台 CI 导出 |
| 音频资产 | `59` 个程序合成 WAV（4 首 16 秒立体声 BGM + 战斗叠加轨 + 3 条生态区环境底噪 + 3 条材质脚步声 + 火焰喷口嘶声 + Boss 登场/胜利音 + HK 风格 SFX 与 4 类预警音） |
| 关卡与流程 | `43` 个房间（`1` 间独立家园基地 `hub_haven` + `42` 间闯关房，3 大生态区、**全 43 房零 `<160px` 窄缝**、**6 座 Boss 竞技场 / 双 Boss 池**、**30 个高纵深战斗房**、Boss Rush + 星历试炼（按日轮换固定种子） + 3 独立存档槽） |
| 敌人矩阵 | `24` 个敌人条目（6 位正式 Boss、3 位中 Boss、15 种常规怪） |
| 肉鸽构筑 | `12` 把武器、`40` 件遗物、`6` 条词缀、`6` 种力量卷轴、`12` 项圣所永久升级、`0–3` 飞升难度 |
| **敌人美术现状** | **手绘立绘 `24` 个（100%）** / **着色换皮 `0` 个** / **纯矢量占位 `0` 个** |

**敌人美术明细**：
- **全部 24/24 已有独立手绘立绘与 Sobel 法线图**：`bramble_stalker`, `spore_wisp`, `thorn_sentinel`, `vine_hopper`, `root_warden`, `mirror_warden`, `astral_sovereign`, `mycelium_matriarch`, `prism_seraph`, `eclipse_sol`, `eclipse_umbra`, `moss_colossus`, `void_reaver`, `hollowed_stag`, `shade_assassin`, `gale_harpy`, `crystal_weaver`, `frost_lancer`, `ember_juggernaut`, `aether_jelly`, `ash_gargoyle`, `thorn_crawler`, `plague_bomber`, `rune_sentinel`

### 1.2 六大维度商业就绪度评分

| 维度 | 内部原型 | 新品节 Demo | Early Access | 1.0 正式版 | 核心差距一句话总结 |
|---|---:|---:|---:|---:|---|
| 美术与动画统一性 | **80%** | **45%** | **30%** | **20%** | 17 个敌人仍非独立手绘；第 2/3 层复用第 1 层泥土苔藓地块与中景树 |
| 战斗手感与 Boss 机制 | **92%** | **78%** | **65%** | **55%** | 底层手感强，缺 Boss 入场演出、多怪攻击令牌调度与真实玩家数值校准 |
| 肉鸽体量与重玩深度 | **88%** | **70%** | **42%** | **28%** | 11 个战斗房偏少、缺互动机关/事件房，武器与机制型遗物/局外升级需大幅扩充 |
| 音频与音乐 | **85%** | **70%** | **40%** | **25%** | 16 秒 BGM 循环偏短，缺 Boss 专属曲、环境底噪与 OGG 包体压缩 |
| 叙事、包装与引导 | **75%** | **60%** | **40%** | **25%** | 缺正式游戏名、开场引子、NPC 对话、真结局/演职员表、视频设置与多存档槽 |
| 商业发行与多平台 | **70%** | **55%** | **35%** | **20%** | 缺 Steamworks、Win/macOS 签名公证、多语种（日/韩/繁/欧）与低配/掌机压测 |
| **综合进度估算** | **~95%** | **~65%** | **~40%** | **~25–30%** | — |

---

## 2. 三阶段发售推进路线

```mermaid
flowchart LR
    NOW["当前基线 v0.1.4"] --> MA["阶段 A：Steam 新品节 Demo (v0.2.x)"]
    MA --> MB["阶段 B：Steam Early Access (v0.5.x)"]
    MB --> MC["阶段 C：1.0 正式商业发售 (v1.0.0)"]
```

---

## 3. 阶段 A：对外可公开试玩 Demo（`v0.2.x`）

**目标**：消除所有影响第一印象的「占位感」与体验硬伤，让陌生玩家能爽快、完整、零槽点地玩完 20–30 分钟并愿意加入愿望单。

### 3.1 美术统一（最高优先级）
- [x] **清零全部 17 个待生图敌人立绘（+ Sobel `_n.png` 法线图）**，已完成 **17/17（24/24 全敌人独立手绘，零占位、零换皮！）**：
  - [x] **Wave 1（新 Boss · 最影响观感）**：`char_mycelium_matriarch`, `char_prism_seraph`, `char_eclipse_sol`, `char_eclipse_umbra`（全部带 `_n.png`）
  - [x] **Wave 2（中 Boss & 常用换皮怪）**：`char_moss_colossus`, `char_void_reaver`, `char_hollowed_stag`, `char_shade_assassin`（全部带 `_n.png`）
  - [x] **Wave 3（高频战斗怪，4/4）**：`char_gale_harpy`、`char_crystal_weaver`、`char_ember_juggernaut`、`char_aether_jelly`（全部带 `_n.png` + mipmap）
  - [x] **Wave 4（补齐剩余怪，5/5）**：`char_frost_lancer`、`char_ash_gargoyle`、`char_thorn_crawler`、`char_plague_bomber`、`char_rune_sentinel`（全部带 `_n.png` + mipmap）
- [x] **第 2、3 生态区专属环境色调与建筑装饰**（`RoomBuilder.gd` 着色器调色板 + 垂直彩窗石柱 / 鎏金饰边）：
  - 琉璃温室（`conservatory`）：`ori_terrain.gdshader` 蓝紫冷色调 + 垂直彩窗石柱（专属贴图可后期替换）。
  - 烬光圣殿（`ashen_spire`）：`ori_terrain.gdshader` 黑曜石鎏金暖色调 + 鎏金装饰边框（专属贴图可后期替换）。
- [x] **Boss 战视觉一致性检查**：重新跑通全部 9 张预览截图（含 `07` 镜之守卫、`08` 星穹圣主、`09` 日蚀双子），无几何色块、穿模或文字溢出。

### 3.2 战斗演出与 AI 体验打磨
- [x] **Boss 入场仪式**：进入 Boss 房时黑边幕布 + Boss 名号/称号标题卡淡入淡出（`HUD.show_boss_intro`）。
- [x] **Boss 击杀演出**：慢动作收尾 + 冲击波 + 胜利横幅（`HUD.show_boss_victory`）。
- [x] **多怪协同防秒杀（Attack Token）**：`EnemyBase.MAX_CONCURRENT_ATTACKERS := 2`（已接入 `BrambleStalker`、`ShadeAssassin`、`GaleHarpy`、`ThornCrawler`、`FrostLancer`、`VineHopper`）。
- [x] **墙体击飞反馈**：重击/终结技将常规怪击飞撞墙触发额外伤害、硬直、火花与 `"WALL SLAM!"` 提示。

### 3.3 基础包装与设置补齐
- [x] **视频与显示设置**（`PauseUI` 第三标签页 `Display` + `SettingsManager`）：窗口模式（窗口/无边框/全屏）、VSync、帧率上限（60 / 120 / 无限制）、画质等级与高对比度选项。
- [x] **渐进式首局引导**：在右上角新增动态自适应键位的新手引导胶囊（`HUD._onboarding_pill`：跳 → 斩 → 下劈 → 冲刺 → 法术 → 治疗，6 步持久化至存档），全部掌握后自动消隐并淡化圣所路牌（`WorldSignpost`）。
- [ ] **真实玩家试玩调优（2–3 轮）**：收集 **10–20 份** `DebugLogger` 日志（`.playtest_logs/latest.jsonl`），用 `python3 tools/analyze_playtest_log.py` 校准：
  - 每房平均通关时长与受伤热点
  - 能量获取速率 vs 法术/治疗使用频率
  - 6 位 Boss 血量曲线、击杀耗时与一击保护（OSP）触发率
  - 帧耗时 `p95` 与卡顿尖峰（目标 `< 16.6ms`）

### 3.4 阶段 A 验收标准（Exit Criteria）
- **0 个矢量占位敌人**（全部 24 个敌人条目拥有独立手绘贴图或正式美术资产）。
- 3 大生态区均有各自辨识度明确的地面与中景资产。
- 6 位 Boss 均具备入场标题卡与击杀慢动作演出。
- 自动化测试全部通过，实机日志无 `enemy_stuck_warning`、无运行报错、无退出资源泄漏。

---

## 4. 阶段 B：Steam Early Access 抢先体验版（`v0.5.x`）

**目标**：具备支撑 **5–15 小时高重玩性** 的肉鸽内容厚度、完整长循环音乐、基础 Steam 生态集成与可信的桌面端签名包。

### 4.1 肉鸽内容与构筑深度
- [x] **战斗房间池扩充**：已扩充至 **`30` 个** 高纵深无浮岛战斗房（每层 10 个独特战斗房，总房间 **`42` 个**）。
- [x] **环境互动机关与陷阱**：已上线 `BounceFlora` 弹跳菌、`WindUpdraft` 上升气流、`FlameVent` 周期火焰喷口（全部带预警阶段）。
- [x] **特殊事件道具**：已上线 `GambleShrine` 血祭祭坛（`-25% HP` → 史诗遗物或 `+65` 微光，可取消确认）。
- [x] **武器库扩充**：已扩充至 **`12` 把**（新增 `astral_spear`, `sun_chakram`, `void_sawblade`，全部独立 `SlashFX` 轮廓）。
- [x] **机制型遗物与法术改造**：已扩充至 **`40` 件**（新增 12 件规则改造型遗物，含 `phoenix_feather` 一次免死复生、`venom_nova` 尸爆毒云、`aegis_counter` 拼刀回血、`twin_spirit` 连锁能量波等）。
- [x] **圣所局外成长深化**：已扩充至 **`12` 项** 永久升级（新增 `boss_slayer`, `second_wind`, `starting_gold`）+ **营地 `TrainingDummy` 训练木桩（实时显示 3s DPS / 单次 / 总伤）**。

### 4.1.5 主角外观与关键帧精修（已提至高优先级）
- [x] **分层主角服装与 3 槽饰品底层框架代码**（设计见 [GDD.md](GDD.md)）：已上线 `7` 套主题皮肤（含圣银骑士铠/星穹秘学者/暗月礼服）、`12` 件 3 槽饰品（`head`/`back`/`trail`）、`HeroineAccessories` 纯观赏挂载与 PNG 自动加载、`PlayerVFX` 尾迹染色、`CodexUI` 切换与 3 存档槽持久化。
- [ ] **主角手绘服装套图与饰品 PNG 资产**：待生图配额恢复后，紧随最后 6 张敌人立绘优先产出 3 套主题服装与首批饰品贴图。
- [ ] **主角关键多帧动画精修**：为主角补齐**挥砍过渡帧、起跳/落地缓冲帧**（优先于敌人多帧表，最大化主角操控观感与打击顺滑度）。

### 4.2 音频全面升级
- [x] **程序化音频与混音打磨（独立 Bus / 环境底噪 / 材质脚步声 / Boss 演出音）**：已新增 `Ambience` 与 `UI` 总线、3 条 16s 无缝立体声生态区环境底噪、3 条材质脚步声、`boss_intro_sting`/`boss_victory_fanfare` 演出音、音叉币链绕过节流阀，并修复压缩 WAV `loop_end` 计算（共 `58` 个 WAV）。
- [ ] **长循环编曲 BGM**：将 4 首 16 秒循环升级为每首 **1.5–3 分钟完整段落编曲**（采样音源制作或作曲外包）。
- [ ] **Boss 差异化主题曲**：至少为 3 个生态区的核心 Boss 或终极 Boss 制作独立旋律段落。
- [x] **环境底噪与材质脚步声（基础程序版）**：森林风声/溪水、琉璃温室空灵回响、烬光圣殿低沉灰烬风声及泥土/石砖/灰烬脚步声已接入（阶段 B 可替换为实录采样）。
- [ ] **音频格式压缩**：全部 BGM 转为 **OGG Vorbis**，显著降低安装包体积与内存占用。

### 4.3 商业工程与 Steam 发行硬门槛
- [ ] **定案正式游戏名与品牌视觉**：完成商标/重名排查、制作 Steam 商店页全套 Capsule 图、宣传预告片与精选截图。
- [ ] **代码签名与系统公证**：
  - macOS：Apple Developer 证书签名 + `notarytool` 公证（消除 Gatekeeper 拦截）。
  - Windows：OV/EV 代码签名证书（消除 SmartScreen 警告）。
- [ ] **Steamworks SDK 集成**：Steam Cloud 云存档、首批 **20–30 个 Steam 成就**、Steam Input 手柄兼容。
- [ ] **硬件兼容性压测**：在入门级 Windows 核显本、M1 Air、Steam Deck 上完成 `1080p` / `720p` 稳定 **60 FPS** 验证。

### 4.4 阶段 B 验收标准（Exit Criteria）
- 30+ 战斗房、12+ 武器、40+ 遗物、12+ 局外升级，玩家连玩 10 局仍能遇到新地形/新流派组合。
- 完整长循环 OGG 音乐与 Boss 主题上线，无明显听觉疲劳。
- macOS / Windows 正式签名包可在干净测试机双击零警告启动并正常同步 Steam 云存档。

---

## 5. 阶段 C：1.0 正式商业发售版（`v1.0.0`）

**目标**：交付口碑完整的商业独立游戏作品，补齐动画细节、叙事闭环、终局模式、全球多语种与移动端延伸。

- [ ] **敌人关键动作帧精细化**（按 `AGENTS.md` 预算原则留到后期打磨；主角关键过渡帧已提至阶段 B 高优先）：
  - 为 6 位 Boss 与核心常规怪补齐多帧关键动作（待机、前摇蓄力、挥砍/突刺、受击、死亡）。
- [ ] **叙事闭环与真结局**：
  - 确定主角身世、开场引子动画/绘本过场、圣所/中途营地 NPC 互动对话。
  - [x] 通关结算页已内置 **演职员表（Victory Credits）** 与模式标识（`RunEndUI.gd`）；开场引子动画与隐藏真结局彩蛋待后续补齐。
- [x] **终局模式（Boss Rush & 星历试炼）**：标题页直入 **`首领连战（6 大 Boss）`**（`RunGenerator.generate_boss_rush()`）与 **`星历试炼`（按日轮换固定种子）**（`GameState.get_daily_seed_info()`）。
- [x] **多存档槽位**：已上线 **3 个独立存档槽位**（标题页循环切换，槽位 1–3 文件完全隔离）。
- [ ] **存档与无障碍完善**：3 个独立存档槽、色盲高对比度描边选项、字幕缩放。
- [ ] **多语种全球本地化**：在现有 `en` / `zh_CN` 基础上补齐 **`zh_TW` / `ja` / `ko`**，视愿望单分布扩展欧语（`fr`/`de`/`es`/`pt_BR`）。
- [ ] **移动端落地（按需分阶段）**：实机调优 `TouchControlsUI` 虚拟摇杆/手势、刘海屏安全区与 `medium/low` 渲染分级，产出 **Android APK** 与 **iOS 自签 IPA**。

---

## 6. 关键风险与应对机制

| 风险项 | 影响 | 应对策略 |
|---|---|---|
| **Nano Banana 生图配额 / 503 抖动** | 阶段 A 17 张敌人立绘进度易卡顿 | 按 3–4 张/波小批生成；预留同名 PNG 自动加载接口；配额不足时优先推进代码/演出/日志调优，或针对核心 Boss 考虑人工/外包绘师精修 |
| **音频质量与版权合规** | 程序合成短循环难以满足商业发售期待 | 阶段 B 切换为正式采样音源编曲或独立作曲人合作，确保 100% 商用授权可追溯并记录在 `CREDITS.md` |
| **平台签名与 Steam 审核周期** | 临近发售可能耽误上线窗口 | 提前 4–6 周启动 Steam 商店页审核、Apple Developer / Windows 证书申请 |
| **数值失衡与难度断层** | 公开 Demo 容易因太难或太简单遭差评 | 强制要求每轮改动结合 `DebugLogger` + `tools/analyze_playtest_log.py` 实机数据复盘，而不是纯凭感觉调参 |
| **范围蔓延（Scope Creep）** | 过早铺开移动端/多语种会拖垮 Demo 品质 | 严格遵守 **阶段 A → B → C** 顺序，在阶段 A 完成前冻结移动端与多语种功能开发 |

---

## 7. 工程地基加固（不依赖生图配额，可随时推进）

- [x] **科学浮台空间度量校验升级**：废除“一刀切禁浮台”，升级为 `>=180px` 净空 + `0px` / `>=160px` 间距防窄缝（`TestRunner.gd` + 新增 `tools/audit_rooms.py` 静态巡检工具）。
- [x] **拆解核心上帝脚本（零 API 破坏）**：已抽出 `scripts/systems/StatCalculator.gd`（属性聚合）、`scripts/systems/SaveManager.gd`（原子存档与迁移）、`scripts/player/PlayerVFX.gd`（残影/粒子/光环）及 `scripts/world/PreviewCapturer.gd`（9 图自动截图器）。
- [x] **`EnemyBase` 攻击生命周期基类加固**：新增 `begin_telegraph()` / `end_attack_cycle()`，从框架层收口预警与攻击令牌释放。
- [x] **后续 P1 地基全部完成**：已从 `Main.gd` 抽离 `scripts/ui/TitleScreenUI.gd`；已将 `TestRunner.gd` 拆为 `tests/suites/` 下 4 个领域套件（主入口仅 `45` 行）；已为 `RoomBuilder.gd` 与 `tools/audit_rooms.py` 接入可选 `on_solid` 相对高台锚点（完全向后兼容绝对坐标）。

---

## 8. 建议的日常迭代节奏

1. **当前立刻可做的最高性价比组合（推进阶段 A）**：
   - 趁每次 Nano Banana 容量窗口，优先把 **Wave 1（4 个新 Boss）** 的手绘立绘补上。
   - 无生图配额时，并行落地 **Boss 入场/击杀演出**、**多怪攻击令牌**、**视频显示设置（全屏/分辨率/帧率上限）** 与 **第 2/3 层专属地块规划**。
2. **每轮大改后必跑**：
   - `godot --headless --path . res://tests/TestRunner.tscn`（确保 `0 failed`）
   - `godot --path . -- --capture-preview --locale=zh_CN`（目视检查关键截图 & `0` 资源泄漏）
   - 真人试玩 1–2 局后跑 `python3 tools/analyze_playtest_log.py` 回收数据

---

## 9. 已完成里程碑速览
- **M1 · 垂直切片与五视角评审**：确立三大参考支柱，5 视角评委全数 `APPROVED`（画面 `8.3` / 动作 `8.8` / 肉鸽 `8.7` / 新手 `9.1` / 音频 `9.1`）。
- **M2 · 主角 16 姿势与双 Boss 池**：完成主角 16 张手绘姿势帧（含 4 帧跑动）及 3 大生态区、6 位正式 Boss。
- **M3 · 操作统一与无浮岛纵深**：统一 `WASD + J/K/L/H/U/N/F` 与空洞骑士手柄映射；战斗房全面改为无浮岛实心台阶；上线 `DebugLogger` 遥测。
- **M4 · 开源发布与三平台 CI**：双协议开源、自定义图标与 GitHub Actions `macOS / Windows / Linux(SteamOS)` 自动构建（`v0.1.0`–`v0.1.4`）。
- **M5 · 阶段 A/B/C 工程与跑酷扩展**：补齐 8 张 Wave 1–2 立绘（`15/24`）、42 房/12 武器/40 遗物/12 升级、Boss 演出、攻击令牌、显示设置、Boss Rush、星历试炼、3 存档槽、6 步新手引导与跑酷可选奖励（`689 passed, 0 failed`）。
