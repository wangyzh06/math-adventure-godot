# 数学思维探险营 · Godot 4 重构版

《罗小黑战记2》题材的数学动作 RPG 学习游戏。本工程基于《数学思维探险营 Godot 素材包 V5.0》的 49 张图片、41 条音频与 396 道题库，在 **Godot 4.8** 中重写为完整可运行、可导出安卓 APK 的工程。

## 交付物

| 内容 | 路径 |
|---|---|
| 安卓安装包（arm64-v8a，已签名） | `build/MathAdventureCamp.apk` |
| 工程入口 | `project.godot` |
| 主场景 | `main.tscn` |
| 安卓导出预设 | `export_presets.cfg` |
| 签名密钥 | `android/release.keystore`、`android/debug.keystore` |

- 包名：`com.mathcamp.adventure`
- 版本：`1.0.0`（versionCode 1）
- minSdk 24（Android 7.0）/ targetSdk 36
- 仅包含 `arm64-v8a` 原生库（现代安卓手机）
- 已启用 VIBRATE 权限（答对/答错震动反馈）

## 相比旧版 Flutter/Flame 的改进

### 字体与可读性
- 全局字号基准放大 **28%**（`UIKit.FONT_SCALE = 1.28`），所有标签、按钮、标题、富文本统一走 `UIKit.fs()`，避免零星补丁式调大。
- 手机小屏下 18px 起的主要正文、26px 以上的按钮文字，选择题选项 104px 高、键盘键 42–46px 高，触控目标远大于安卓 48dp 建议下限。
- 自动化审计覆盖 14 个界面状态：0 处布局溢出、0 处零尺寸控件、0 处文字被截断。

### 按键反馈
- 所有数字键 / 运算符键统一用 `UIKit.key_button()`：按下缩放至 0.92、青色波纹扩散、`click` 音效（随机音高）、安卓震动 8ms。
- 选择题选项、确认作答、清空、功能按钮同样带缩放 + 波纹 + 音效。
- 答对/答错额外区分震动时长（18ms / 38ms），嘿咻战记 14ms / 32ms。

### 动画
- **多帧动作表**：每个角色都有 12 帧待机 / 12 帧胜利 / 6 帧受击（小黑人与鹿野另有 8 帧格挡），三只首领各有 10 帧待机，全部在 `assets/images/anim/`。
- 主菜单与角色殿堂循环播放 12 帧待机动作（9fps）；战斗待机同样循环，受击时切 16fps 单次回弹，胜利后切 10fps 胜利循环。
- 战斗入场演出：角色从画面外跑入、首领淡入滑入并摆正、锁定音效 + 「战斗开始！」大字。
- 出招五段连段：**蓄力压低身形 → 5 层残影突进 → 踢击命中 → 后撤半步接第二段斩击 → 跑图归位**；暴击额外追加 25% 追击伤害与白闪。
- 怪物受击：闪白、后退抖动、弹性回弹；反击：后仰蓄势 + 光晕暴涨预警 → 扑击 → 玩家换 hurt 图击退后仰 → 双方归位。
- **战斗待机「架势循环」**：每 2.6 秒重心左右转移一次（横移 + 压扁拉伸 + 微旋转）；小黑（人）与鹿野还会切换格挡立绘，避免站着像纸片。
- 主菜单/角色殿堂萤火与灵气粒子氛围。

### 动作表的来历（为什么不用网络素材）
搜索过的公开素材站（OpenGameArt 等）能拿到的都是西式像素/卡通角色（Tiny 16、Animated Rogue、Ninja Girl 一类），与本作水墨国风立绘**画风完全不同**，混用会明显割裂；《罗小黑战记》同人素材也没有可再分发的授权。因此动作表是**用现有立绘程序化烘焙**出来的，风格 100% 一致、零第三方素材：

1. **逐行横向偏移**：脚站定、越靠上摆幅越大（`(1 - y/h)^1.35`），做出衣摆与发丝飘动；
2. **呼吸缩放**：纵向拉伸 + 横向压缩、锚定脚底，保持体积感；
3. **重心偏移 / 倾斜**：绕脚底中心 ±0.7°–1.4° 旋转；
4. **受击回弹**：整体后撤 13% 宽度 + 反向倾斜 5° + 闪白，6 帧内衰减回原位。

生成脚本见 `tools/gen_hero_anim.py`（不在游戏工程内，仅构建期使用），输出按目标高度 300px 归一化，兼顾清晰度与包体。

### v2 骨骼动画（小黑·人 标杆）
`assets/characters_v2/xiaohei_human/` 下是一套分层部件 + `rig_meta.json` 关节表，由 `scripts/anim_v2/character_rig_v2.gd`（`CharacterRigV2`）驱动：

- **侧视骨骼**：躯干/头/耳/抽绳/双臂（含前臂）/双腿（含小腿）分层，按关节表旋转做跑步、行走、跳跃、两段普攻、封印、格挡、受击、倒地等动作；
- **正视骨骼**：主界面/殿堂的展示视角，含 `classic` 与 `dragontee` 两套皮肤、白发觉醒形态；
- **状态机**：带优先级与打断窗口、逐帧命中事件（`hit_frame`）、VFX/SFX 提示信号、动作超时兜底；
- **残影对象池**、地面阴影、受击闪白、`HitstopController` 真实时间顿帧。

接入方式：`HeroAnim.setup_hero(key, state, showcase, auto_reel)` 会**优先启用 v2 骨骼**（仅当 `CharacterRigV2.is_available()` 且角色为小黑·人），否则自动回退到烘焙动作表。`HeroAnim.use_v2_rig = false` 可一键回滚到逐帧版本。

主界面与角色殿堂使用 `showcase = true`（正视视角）+ `auto_reel = true`，每 3.2 秒在 跑步 / 连段 / 技能 / 胜利 之间自动巡演。

> 说明：本次仅补齐了 v2 代码依赖的辅助接口（`UIKit.add_material/key_sb/pulse_button/_bind_center_pivot`、`AudioManager.play_sfx` 的 `volume_db` 参数）与 `BattleFX` 的 14 个演出方法（冲击、斩击、爪痕、囚笼、传送门、法阵、准星、银丝、碎片、速度线、冲击框、飞行物、尘土、切入横幅），并按你的编排保留首领待机动画。

### V4 全角色动画改造包（增量覆盖）

已合入 `数学思维探险营_电影2全角色动画改造完整包_V4.zip`：

- **新增脚本**：`scripts/anim_v2/` 下 5 个类 —— `HitstopController`、`AssetPool`、`CharacterAnimProfile`、`CharacterRigV2`、`SakugaActorV2`（逐帧"作画"演员，四角色均有 keyframes/vfx）。
- **覆盖脚本**：`scripts/components/hero_anim.gd`（新增 SakugaActorV2 通路与 v2 优先级判定）。
- **保留脚本**：`scripts/screens/battle.gd` **未覆盖** —— 当前版本已包含 V4 要求的全部三处改动（`HitstopController.trigger(0.065, 1.0)`、`HitstopController.trigger(0.048, 0.85)`、`_hero_actor.set_awakened(true)`），另含本地首领待机动画，属超集。
- **新增资源**：`assets/characters_v2/`（小黑·人 rig_side/rig_front/skins、四角色 keyframes/vfx、`_refs` 设计参考图）。
- **新增文档**：`docs/` 8 篇（含 `android_import_and_vram_guide.md`）。

导出配置对应调整：

| 字段 | 值 | 原因 |
|---|---|---|
| `include_filter` | `*.json` | 确保 `rig_side/rig_meta.json` 打进 APK，否则 v2 骨骼静默回退旧版 |
| `exclude_filter` | `scripts/tests/*,assets/characters_v2/_refs/*,docs/*` | 测试脚本、设计参考图、文档不进安装包 |

纹理导入：

- `assets/characters_v2/**` 全部 **Lossless + Mipmaps Off**（87 个 `.import` 实测），保证赛璐珞黑线锐利无黑边；
- `assets/images/*.jpg`（背景 9 张）改为 **VRAM Compressed (ETC2/ASTC)**，APK 体积下降约 3 MB。

打包校验（脚本逐条核对 `.import` → `.ctex` 是否存在）：82 张角色 PNG 全部命中，`rig_meta.json` 6469 字节且含 `parts`/`front_parts` 两段。

### UI 可读性与手感优化（本轮）

| 问题 | 处理 |
|---|---|
| 字体太细看不清 | 全站改用 `FontVariation`：正文 `wght 620`、小字 `wght 640`、标题 `wght 760`，并加 `variation_embolden 0.30` 与 1px 深色投影；`MUTED` 提亮到 `(0.76,0.81,0.88)` |
| 主页小字太多 | 删除版本号、介绍句、角色 tagline、次级卡片说明、货币名称文字；主页「小字（<19px）」实测 **13 → 0** 处 |
| 主页点击角色无反应 | 角色展示区可点击 → `play_flourish()`（蓄力→连段→奥义姿势三段演出）+ 角色语音 + 光晕爆发 + 弹性缩放 + 震动 |
| 主页没动画 | 展示改用**侧视骨骼**（原先正视是静态姿势），连续帧变化从 ~0% 提升到 ~2% |
| 嘿咻结算/过关特效缺失 | 新增结算面板（三星逐颗点亮 + 彩带 + 星级音效）；跑完一圈触发金色彩带、庆祝动作、「第 N 圈完成」横幅 |
| 奥义预览缺失 | 战斗 HUD 新增**奥义立绘预览窗**（`ult_*.png`），充满前半透明、充满后点亮 |
| 打击动画太快 | 四个角色招式时间轴里的 16 处等待统一放慢 **1.55×**；打击停顿 0.065→0.095 s、0.048→0.075 s |
| 奥义条件太高 | 释放阈值 `100 → 62`（`ULT_COST`），进度按 62 归一显示百分比 |
| 过关清空能量条 | 胜利结算时若能量低于一半，补至 `ULT_COST × 0.5`，不再清空 |
| 嘿咻动作是滑行 | 改为**抛物线跳跃**：起跳挤压 → 空中拉长 + 影子分离 → 落地压扁 + 尘土 + 落地音 |
| 嘿咻形象不可爱 | 棋子换成程序化绘制的**黑猫团子**（`HeixiuPawn`）：耳朵/腮红/高光眼/眨眼/尾巴摆动/开心眯眼 + 星星 |
| 图鉴缺人物图 | 小黑改用 `classic_front_512` 正面立绘；四名可玩角色详情页新增大图 + **奥义立绘**；未解锁角色也显示灰化立绘 |

### 界面视觉重做（云朵形态）

- **大面板不再是矩形**：`UIKit.panel()` 全部改用运行时生成的**云朵形底纹**（`ImageTexture` 多圆并集 + 软边，200×200，`StyleBoxTexture` 拉伸绘制）。轮廓是有机的、带不规则起伏，任何尺寸都保持云形；小到 8px 的圆点、大到整块战斗面板都是软边，**没有任何方角与描边**。
- **配色由深蓝墨色改为墨绿 + 杏暖**：`PANEL #12302B`、`TEXT #F2FBF7`、`TEAL #67E6C8`、`GOLD #FFC76D`、`ROSE #FF91A4`、`BLUE #87BFFF`。
- **去掉黑边框**：战斗里上下两条影院黑边（letterbox）彻底关掉；面板不再有描边，仅靠云形边缘与底色区分层次。
- **小元素保留轻量圆角**（按钮/按键/关卡节点），避免云形在极小尺寸下糊成一团。

### 滚动与拖拽修复

根因：工程开启 `pointing/emulate_mouse_from_touch=true`，触摸被转成鼠标事件，而 `ScrollContainer` 的原生拖拽只响应触摸事件，所以手指拖动几乎不生效。

修复：

1. `main.gd` 统一接管拖拽滚动（`_input` 同时处理 `InputEventScreenTouch/Drag` 与鼠标按下+移动），超过 8px 死区才判定为拖动并吞掉事件，避免误触按钮；
2. 松手后按速度做惯性滚动，逐渐衰减；
3. `UIKit.scroll_view()` 统一滚动容器配置：仅纵向、`scroll_deadzone=6`、`follow_focus=false`；
4. 图鉴 / 每日营地 / 战斗解析三处滚动容器全部换用该配置。

### 图鉴立绘挂载位

- 新增 `assets/images/codex/`：把 `<角色id>.png`（如 `ch_fengxi.png`）放进该目录即自动成为图鉴立绘，无需改代码；支持 png/webp/jpg，也接受去掉 `ch_` 的短名。
- 主角三人（小黑 / 无限 / 鹿野）详情页新增**立绘相册**（可点击缩略图切换主图，小黑含常服 / 龙纹 T / 白发觉醒 / 奥义图）。

### 奥义能量跨关继承 / 等级加速 / 填空格式标注（本轮）

- **跨关继承**：`GameState.ult_charge`（0..1）随存档保存；战斗开局按 `ULT_COST × ult_charge` 载入，答对、释放奥义、退出、结算、切后台时回写。探险与闯关共用同一槽位。
- **等级加速**：单次答对充能 `(16 + 8×算式暴击) × (1 + 0.035 × (等级-1))`，即 Lv.1 为 24 点、Lv.21 为 40.8 点（测试实测）。
- **填空格式标注**：非选择题在输入框上方显示「本题要求」提示，按判分目标自动判定——最简整数比（如 `8:12:15`）、百分数（如 `25%`）、分数（如 `3/8`）、数字结果（可写算式，如 `40×1.25`）、多小问分别填写。
- **主页去图标**：模式卡片与次级卡片左侧的「探 / 战 / 咻 / 角 / 鉴 / 营」大字徽章全部移除，改为一条细强调色条 + 标题与说明。

### 合入 Gemini 提交 `e6ad274` 时的两处修复

Gemini 的提交（题库扩充、判分增强、全角色/怪物动作系统）拉取后无法直接编译运行，做了两处**最小必要修复**：

1. **`judge.gd` 类型推断**：`direct_ok` / `swap_ok` 在 Godot 4.8 严格模式下无法从 `Variant` 推断类型，补 `bool()` 显式转换（判分逻辑未改）。
2. **`battle.gd` 怪物攻击永久卡住（严重）**：`_monster_attack()` 尾段先 `await back.finished`（0.26s），再 `await hero_back.finished`（0.24s）——后者在主流程到达前**已经结束并发出过 finished 信号**，于是 `await` 永久挂起，`_hero_busy` / `_monster_busy` 永不释放，表现为**被首领打中一次后整场战斗卡死、无法继续答题**。修复为 `if tween.is_running(): await tween.finished`。

测试同步调整：`smoke` / `anim` 不再用固定秒数等待怪物多段反击，改为轮询 `busy` / 血量 / 忙碌标志，避免演出变长后误判。

### 手机适配
- **刘海屏安全区**：`DisplayServer.get_display_safe_area()` 换算成逻辑像素后作用到每个界面，避免内容被挖孔/圆角裁掉（桌面端不生效）。
- **切后台暂停**：手机端失焦自动暂停场景树（嘿咻战记 14 秒倒计时不会在后台偷偷跑完），并立即落盘存档。
- 横屏沉浸式、保持屏幕常亮、返回键逐级回退（战斗/嘿咻弹确认框）。

### 特效
- 3.85 秒六段式奥义演出：暗场蓄力 → 奥义高潮原画滑入 → 奥义名/台词 → 径向色散冲击波（`shockwave.gdshader`，由 `shockwave.frag` 移植）→ 闪白 → 收束。
- 命中粒子爆裂、扩散光环、双重斩击弧光、伤害数字、暴击大字、屏幕震动、全屏闪白。
- 连击计数、暴击（含“算式暴击”）、奥义充能条与就绪脉冲。
- 嘿咻棋子跳跃、光圈、金币奖励飘字、14 秒倒计时进度条（最后 4 秒变红）。

### UI
- 统一设计系统（`UIKit`）：深墨蓝底 + 青色/金色强调、玻璃拟态圆角卡片、描边、统一字号与按钮悬停/按下缩放反馈。
- 16:9 基准 1280×720，`canvas_items` + `expand` 自适应宽屏手机（20:9 不拉伸、不黑边）。
- 主菜单：营地原画 + 萤火粒子 + 大标题 + 角色展示卡（等级/经验/攻击/暴击/生命）+ 三大模式卡片 + 三个次级入口 + 资源栏。
- 星图：六界页签、世界原画、首领立绘、蜿蜒关卡路径、星级、关卡详情、星图宝箱（3★/6★/9★）。
- 战斗：首领血条、玩家生命、连击、奥义按钮、可滚动题干、四选一/多空输入/自定义数学键盘（含 `÷ × − ( ) : % .` 与退格）。
- 结算：三星逐颗点亮、彩带、奖励明细、下一关/再来一次/返回星图。

## 功能清单

- **主菜单**：探险模式、闯关模式、嘿咻战记；角色殿堂、万象图鉴、每日营地。
- **星图探险**：6 界 33 关，每关 12 题；前一关 ≥1★ 解锁下一关；历史最佳星级只增不减。
- **数学战斗**：答对出招、答错被反击（扣 1 生命）、连击加成、暴击、奥义（充满后释放，造成首领最大生命 30%+ 装备加成伤害）；生命耗尽或题目用完则失败；胜利按答对数评 1–3★（≥11 题 3★、≥9 题 2★）。
- **判分器**（`scripts/judge.gd`，移植自 `math_judge.dart`）：选择题、数值/算式、百分数等价、分数、带分数（`5又3/4`、`5 3/4`）、连比（`8:12:15` 及等比形式）、括号/乘方/百分号运算、等号两边验算、多小问分别判定、错因提示。
- **嘿咻战记**：4×4 蛇形 16 格无尽飞行棋；14 秒限时；强制进位/借位的加、减、乘、除口算（移植 `heixiu_generator.dart`）；答对前进 1 格、≥3 连击前进 2 格并随机获得金币/积分/灵晶/灵果；答错或超时扣回上一步奖励、退 1 格并显示该题进退位讲解；跨过第 16 格结算圈奖励并进入下一圈。
- **万象图鉴**：7 条公式（免费）、15 位角色、3 只首领、12 篇剧情；金币解锁并查看档案。
- **角色殿堂**：4 个角色（小黑·人默认；小黑·猫 120 积分；鹿野 260 积分；无限 420 积分）；积分解锁、上阵、金币+灵果升级（+2 攻击/级，上限 30 级）、碎片+金币升星（+3 攻击、+2 暴击，3★/5★ 加生命）、三槽装备（武器/护甲/法宝）与装备更换/卸下。
- **每日营地**：七日循环签到（第 6 天送追毫罗盘）、每日任务（答对 10 题/最高连击 5/奥义 1 次/嘿咻答对 8 题）、9 个成就、木灵箱/秘银匣/传说金龙箱、设置（BGM/SFX/配音/震动开关、重置存档）。
- **存档**：`user://math_adventure_save.json` 自动保存资源、进度、星级、角色成长、装备、图鉴、签到与每日任务状态。
- **安卓适配**：横屏、沉浸式、返回键（子页面回大厅；战斗/嘿咻弹确认框）、触控按钮、震动反馈。

## 工程结构

```text
math_adventure_godot/
├── project.godot
├── main.tscn
├── export_presets.cfg
├── icon.svg
├── assets/
│   ├── images/            # 素材包 49 张图片（原样）
│   ├── audio/             # 素材包 41 条音频（原样）
│   ├── data/questions.json# 396 道题库（原样）
│   ├── fonts/NotoSansSC-VF.ttf
│   ├── images/anim/       # 程序化烘焙的动作表（待机/胜利/受击/格挡）
│   └── shaders/           # shockwave / aura / energy_flow
├── scripts/
│   ├── main.gd            # 页面切换、淡入淡出、Toast、返回键
│   ├── judge.gd           # 判分器（MathJudge）
│   ├── heixiu_gen.gd      # 口算生成器
│   ├── autoload/
│   │   ├── game_data.gd   # 六界/角色/怪物/装备/图鉴/成就/签到/宝箱数据
│   │   ├── game_state.gd  # 存档与经济成长
│   │   ├── audio_manager.gd
│   │   └── ui_kit.gd      # UI 设计系统
│   ├── components/
│   │   ├── battle_fx.gd   # 粒子/光环/斩击/伤害数字
│   │   └── ult_cinematic.gd # 3.85s 奥义演出
│   ├── screens/           # menu / map / battle / heixiu / codex / heroes / more
│   └── tests/             # 自动化测试场景（已从导出中排除）
├── android/               # 签名密钥（.gdignore）
└── build/                 # APK、日志、截图（.gdignore）
```

## 运行与调试

用 Godot 4.8 打开本目录，按 F5 运行；或命令行：

```powershell
Godot_v4.8-stable_win64_console.exe --path . --rendering-driver opengl3
```

自动化测试（无需人工操作）：

```powershell
# 主流程冒烟（判分 + 菜单/星图/战斗/奥义/结算/嘿咻/图鉴/角色/营地）
godot --headless --path . res://scripts/tests/smoke.tscn
# RPG 系统逻辑
godot --headless --path . res://scripts/tests/logic.tscn
# 1280x720 布局溢出审计
godot --headless --path . res://scripts/tests/audit.tscn
# 真实渲染截图（输出 build/screenshots）
godot --path . --rendering-driver opengl3 res://scripts/tests/shots.tscn
# 动作表加载与帧推进验证
godot --headless --path . res://scripts/tests/anim.tscn
```

本机测试结果：`smoke` 0 失败、`logic` 0 失败、`anim` 0 失败（17 张动作表全部加载、帧号确实推进）、`audit` 14 个界面状态 0 溢出 / 0 截断、OpenGL 3.3 真实渲染下 `smoke` 0 失败。

## 重新导出 APK

前置条件：Godot 4.8 导出模板（`%APPDATA%\Godot\export_templates\4.8.stable\` 下含 `android_debug.apk`、`android_release.apk`、`version.txt`）、Android SDK（platform-tools、platforms/android-36、build-tools/36.1.0）、JDK 17+（本机使用 21）。

```powershell
$env:ANDROID_HOME = "D:\py_process\tools\android-sdk"
$env:JAVA_HOME = "C:\Program Files\Android\openjdk\jdk-21.0.8"
godot --headless --path . --export-release "Android" "build/MathAdventureCamp.apk"
```

导出预设使用 `gradle_build/use_gradle_build=false`（预编译模板 + apksigner 签名），不依赖 Gradle 网络下载；`exclude_filter="scripts/tests/*"` 已排除测试脚本。

签名信息（本地开发用，正式发布请替换为自己的密钥）：
- release：`android/release.keystore`，别名 `mathadventure`
- debug：`android/debug.keystore`，别名 `androiddebugkey`

## 已知边界

- **未在真机/模拟器上安装运行**：本机没有连接安卓设备，也没有安装 Android 模拟器；已通过 APK 结构、v2/v3 签名校验、`aapt2` 清单检查，以及桌面 OpenGL 真实渲染的完整冒烟测试。首次真机启动如遇问题，优先查看 `adb logcat` 中 Godot 日志。
- APK 仅 `arm64-v8a`；如需要 32 位或模拟器 x86_64，可在导出预设中勾选对应架构并重新导出。
- 奥义与技能语音使用素材包自带 `v_*_ult / select / hurt / win` 等配音；普通攻击只播 SFX，未额外配音。
- 无联网、无云存档、无内购与广告；所有进度保存在本机。
- 题库、图片、音频均来自素材包，未做内容改动；判分与口算生成器由 Dart 参考实现移植并做了自动化测试。

## 版权说明

素材包声明：《罗小黑战记》相关二次创作素材与官图抠图，仅供个人非商业学习与开发使用。本工程仅作为学习/开发用途，相关角色与素材版权归原作者及版权方所有。
