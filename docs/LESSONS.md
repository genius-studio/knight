# 过去：关键经验与避坑法则 — Project Knight (`knight`)

> **文档定位**：核心开发者必读的**防踩坑清单**（**不记流水账**，只留未来最容易复发的高价值教训与吸收的外部最佳实践）。  
> **配套阅读**：现在全景 → [OVERVIEW.md](OVERVIEW.md) · 未来规划 → [ROADMAP.md](ROADMAP.md) · 玩法设计 → [GDD.md](GDD.md)

---

## 一、项目内 7 条关键踩坑与永久防线

| # | 踩坑现象 | 根因 | 永久防线 |
|---|---|---|---|
| **1** | 无头测试用 `--script` 启动直接报大量编译错误 | Godot 4.8 `--script` 会跳过 `project.godot` 的 Autoload 注册 | 永远使用 `godot --headless --path . res://tests/TestRunner.tscn` |
| **2** | 早期“平地+一堆零散浮岛”导致下劈撞头、传送门嵌入高台、体验单调；但一刀切禁浮台也会牺牲立体环路与对空博弈 | 缺少空间度量（Metrics）规范与自动化几何校验 | **实心台阶做地形骨架**（相邻高台要么 `0px` 无缝拼接，要么 `>=180px` 宽谷放机关）；**单向浮台不搞一刀切禁止**，只要求**头顶/下方净空 `>=180px`** 且服务于立体环路（*Dead Cells* 上跳下砸）/喘息换位；Boss 房按型设计（地面压迫型纯平实心，空中/弹幕型可在远离主战区侧翼放 `>=220px` 高净空台）。由 `TestRunner.gd` 与 `tools/audit_rooms.py` 强制校验 |
| **3** | 商店/祭坛连续按确认跳焦、切武器后键位冲突、部分弹窗无法取消 | `Button` 买后禁用失焦、键位未全局统一 | 全局统一 **`WASD` 导航 + `K/A` 确认 + `L/B` 取消** + 手柄对标空洞骑士；弹窗重建保留焦点键且行按钮保持可聚焦；所有选择弹窗支持取消不消耗奖励 |
| **4** | 预览脚本退出时报 `3 resources still in use at exit` | `AudioManager` 停播后未等待异步音频资源释放即强退 | 所有退出路径统一走 `Main.quit_game_cleanly()`（先 `AudioManager.prepare_for_quit()` + 短暂帧缓冲） |
| **5** | 主角动作生硬/像史莱姆，以及 Boss 受击被“打成弹簧”变形 | 早期依赖程序化挤压拉伸弥补缺帧，且 Boss 与小怪共用弹性缩放 | 主角改用 **16 张独立手绘姿势帧**（含 4 帧跑动）并严格统一高度锚点；**Boss 禁用受击缩放变形**；敌人现阶段保持单帧高精立绘+程序化动作，多帧动作留到 1.0 后期打磨 |
| **6** | AI 生图配额频繁 `429/503` 阻塞开发进度 | 美术资源与代码强耦合导致缺图无法推进 | 所有敌人脚本统一预埋 `ResourceLoader.exists()` **同名 PNG 自动加载钩子**（缺图平滑回退），并严格遵守 3–4 张/波小批生图；禁止直接跑 `process_art.py` 的 `main()`（防覆盖手修贴图） |
| **7** | 局内/局外货币混花、遗物超模无代价、同品质颜色不一致 | 经济与词条边界未集中收口 | 圣所升级严格只花 `bank_motes`，商人严格只花 `run_motes`；遗物上限 `6` 件（满额支持对比替换/分解）并引入代价词条；全局统一 `GameState.get_rarity_color()` |
| **8** | 上帝脚本（`1,100–1,600+` 行）和子类手写状态机导致同类 Bug 反复出现 | AI 快速迭代时易往主文件不断堆砌逻辑 | **坚持代码 + JSON 数据驱动**（不强改重 `.tscn` 拖拽）；单脚本逼近 `600–800` 行及时拆出组合/静态工具模块（如 `StatCalculator`、`SaveManager`、`PlayerVFX`、`PreviewCapturer`）；共性生命周期（如攻击预警与令牌释放）必须下沉基类（`EnemyBase`） |
| **9** | Godot 4 着色器把角色暗部压黑（V1）、三元数组赋给 typed 变量运行时报错（C1） | Godot 4 `canvas_item` 的 `fragment()` 里 `COLOR` **已含 `texture(TEXTURE, UV)`**，再乘一次会变成平方压黑；GDScript 三元表达式无法安全推断为 typed `Array[float]` | `sprite_living.gdshader` 必须用 `vec4 base = COLOR;`；typed 数组分支赋值用 `if/else`；所有异步死亡流程必须带取消令牌 `_death_seq_id`；所有模态弹窗必须加打开防误触与关闭松键保护；**静态评审不能替代实机运行与像素/音频测量** |
| **10** | 开启 `.import` mipmap 后锯齿仍在、macOS 窗口 HUD 下移 96–128px、单元测试全绿但 Boss 5–19s 被站撸秒杀、弹幕 `queue_free()` 同帧多段扣血 | `project.godot` 缺 `default_texture_filter=2` 导致仍采样 mip 0；`SafeAreaLayout` 误把桌面菜单栏算作窗口内边距；单元测试未覆盖数值平衡与真实战斗时长；`queue_free()` 延迟到帧末 | 全局渲染显式开启 `textures/canvas_textures/default_texture_filter=2`；`SafeAreaLayout` 仅在 `is_mobile_os()` 生效；`TestRunner` 必须内置 **Boss 站撸 Bot 存活门禁** 并退出前调用 `AudioManager.prepare_for_quit()`；一次性弹幕命中/销毁前立即置 `_consumed = true` |

---

## 二、吸收自三大标杆的核心设计原则

| 参考支柱 | 核心原则 | 在本项目中的落地 |
|---|---|---|
| **《精灵与萤火意志》** | **明暗与锐度分层 + 光束导航** | 远景去饱和雾化、中景压暗压柔和，让主角/敌人/危险物一眼跳出；体积光束引导行进方向；先做灰盒间距校验再堆美术 |
| **《空洞骑士》** | **紧致物理 + 风险/收益反馈 + 分类型听觉预警** | 三段抛物线重力、土狼时间、跳跃缓冲、下劈转危险为机动；4 类攻击预警音（`telegraph_*`）让玩家在粒子混战中也能凭耳朵反应 |
| **《死亡细胞》** | **模块化随机拼接 + 微作弊手感保护 + 数据驱动调优** | 手工纵深房间 + 确定性图洗牌；冲刺取消攻击后摇（Dash-Cancel）、平台边缘轻抬（Ledge-Nudge）、一击保护（OSP）；`DebugLogger` 遥测驱动数值平衡 |
