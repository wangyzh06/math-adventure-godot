# 数学思维探险营 · Godot 4 重构版

《罗小黑战记2》题材的数学动作 RPG 学习游戏。本工程基于《数学思维探险营 Godot 素材包 V5.0》的 49 张图片、41 条音频与 396 道题库，在 **Godot 4.8** 中重写为完整可运行、可导出安卓 APK 的工程。

仓库：<https://github.com/wangyzh06/math-adventure-godot>（私有仓库；因素材版权原因未公开，可按需调整可见性）

## 交付物

| 内容 | 位置 |
|---|---|
| 安卓安装包（arm64-v8a，已签名） | [GitHub Releases · v1.0.0](https://github.com/wangyzh06/math-adventure-godot/releases/tag/v1.0.0) |
| 工程入口 | `project.godot` |
| 主场景 | `main.tscn` |
| 安卓导出预设 | `export_presets.cfg` |
| 界面预览 | `screenshots/` |

- 包名：`com.mathcamp.adventure`
- 版本：`1.0.0`（versionCode 1）
- minSdk 24（Android 7.0）/ targetSdk 36
- 仅包含 `arm64-v8a` 原生库（现代安卓手机）
- 已启用 VIBRATE 权限（答对/答错震动反馈）
- 签名密钥不随仓库分发；重新导出前请生成自己的密钥并填写到 `export_presets.cfg`（见下文）

## 界面预览

![主菜单](screenshots/01_menu.png)
![战斗界面](screenshots/03_battle.png)
![奥义演出](screenshots/05_ult.png)
![嘿咻战记](screenshots/07_heixiu.png)
![角色殿堂](screenshots/10_heroes.png)

## 相比旧版 Flutter/Flame 的改进

### 动画
- 角色待机呼吸、轻微摇摆、光晕脉动；突进时使用素材包中的 **8 帧横向跑图**（`hframes = 8`，18fps 逐帧播放）。
- 出招连段：跑图突进 → 攻击/飞踢定格 → 斩击弧光 → 怪物受击闪白 + 击退回弹 → 跑图返回。
- 怪物待机悬浮呼吸；反击时前扑、玩家受击换 hurt 图并红屏闪烁。
- 主菜单/角色殿堂的角色立绘悬浮动画；萤火/灵气粒子氛围。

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
```

本机测试结果：`smoke` 0 失败、`logic` 0 失败、`audit` 仅装饰性光晕超出边界、OpenGL 3.3 真实渲染下 `smoke` 0 失败。

## 重新导出 APK

前置条件：Godot 4.8 导出模板（`%APPDATA%\Godot\export_templates\4.8.stable\` 下含 `android_debug.apk`、`android_release.apk`、`version.txt`）、Android SDK（platform-tools、platforms/android-36、build-tools/36.1.0）、JDK 17+（本机使用 21）。

签名密钥需要自己生成（仓库中不含密钥）：

```powershell
keytool -genkeypair -v -keystore android/release.keystore -alias mathadventure `
  -keyalg RSA -keysize 2048 -validity 10000 -storepass <你的密码> -keypass <你的密码> `
  -dname "CN=Math Adventure Camp, OU=GameDev, O=MathCamp, L=Shanghai, S=Shanghai, C=CN"
```

然后在 `export_presets.cfg` 的 `[preset.0.options]` 中填写 `keystore/release`、`keystore/release_user`、`keystore/release_password`（调试密钥同理，可在 Godot 编辑器设置中配置默认 debug keystore）。

```powershell
$env:ANDROID_HOME = "D:\py_process\tools\android-sdk"
$env:JAVA_HOME = "C:\Program Files\Android\openjdk\jdk-21.0.8"
godot --headless --path . --export-release "Android" "build/MathAdventureCamp.apk"
```

导出预设使用 `gradle_build/use_gradle_build=false`（预编译模板 + apksigner 签名），不依赖 Gradle 网络下载；`exclude_filter="scripts/tests/*"` 已排除测试脚本。

## 已知边界

- **未在真机/模拟器上安装运行**：本机没有连接安卓设备，也没有安装 Android 模拟器；已通过 APK 结构、v2/v3 签名校验、`aapt2` 清单检查，以及桌面 OpenGL 真实渲染的完整冒烟测试。首次真机启动如遇问题，优先查看 `adb logcat` 中 Godot 日志。
- APK 仅 `arm64-v8a`；如需要 32 位或模拟器 x86_64，可在导出预设中勾选对应架构并重新导出。
- 奥义与技能语音使用素材包自带 `v_*_ult / select / hurt / win` 等配音；普通攻击只播 SFX，未额外配音。
- 无联网、无云存档、无内购与广告；所有进度保存在本机。
- 题库、图片、音频均来自素材包，未做内容改动；判分与口算生成器由 Dart 参考实现移植并做了自动化测试。

## 版权说明

素材包声明：《罗小黑战记》相关二次创作素材与官图抠图，仅供个人非商业学习与开发使用。本工程仅作为学习/开发用途，相关角色与素材版权归原作者及版权方所有。
