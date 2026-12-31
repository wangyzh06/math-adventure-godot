# 动画系统全面审计报告 (`animation_audit.md`)

> 审计范围：`/home/antigravity/godot_deepseek_scripts/`（脚本、V3 新素材、着色器）与 `/home/antigravity/godot_handoff_pack/`（原始 V5 素材、音频与参考逻辑）。  
> 审计性质：**第一阶段只读审计，未修改任何 `.gd` / `.gdshader` 或素材文件**。  
> 环境说明：当前 VM 未安装 Godot 4 引擎且工程中未检出 `project.godot`，因此本文所有数据来自**源码静态审查 + 图像像素级实测 + 目视检查精灵图**。标注 **「需实机验证」** 的条目须在 Godot 4 中截取运行画面或录屏确认。

---

## 1. 目录结构与资产盘点

| 目录 | 文件数 | 内容说明 |
| --- | ---: | --- |
| `godot_deepseek_scripts/scripts/autoload/` | 8 | `audio_manager.gd`, `game_data.gd`, `game_state.gd`, `ui_kit.gd`（及 `.uid`） |
| `godot_deepseek_scripts/scripts/components/` | 6 | `battle_fx.gd`, `hero_anim.gd`, `ult_cinematic.gd`（及 `.uid`） |
| `godot_deepseek_scripts/scripts/screens/` | 14 | `adventure_map.gd`, `battle.gd`, `codex.gd`, `heixiu.gd`, `heroes.gd`, `main_menu.gd`, `more.gd`（及 `.uid`） |
| `godot_deepseek_scripts/scripts/` | 6 | `main.gd`, `judge.gd`, `heixiu_gen.gd`（及 `.uid`） |
| `godot_deepseek_scripts/scripts/tests/` | 12 | `audit`, `logic`, `shots`, `smoke`（`.gd` + `.tscn` + `.uid`） |
| `godot_deepseek_scripts/assets/images/` | 30 | V3 新增：`*_combo_strip.png` (4)、`*_skill_strip.png` (4)、独立姿势 PNG (16)、`cutin_*.jpg` (4)、`vfx_*_strip.png` (2) |
| `godot_deepseek_scripts/assets/shaders/` | 3 | `hero_rim.gdshader`, `impact_frame.gdshader`, `transition_wipe.gdshader` |
| `godot_handoff_pack/assets/images/` | 49 | V5 原有：4 套 `*_run_strip.png`、单帧姿势、3 只怪物、4 张奥义背景、5 张奥义立绘、3 个宝箱、棋盘与场景背景 |
| `godot_handoff_pack/assets/audio/` | 41 | 3 首循环 BGM MP3、16 个 WAV 音效、22 条中文角色语音 MP3 |
| `godot_handoff_pack/assets/data/` | 1 | `questions.json`（396 题，33 关） |

> 未在工程根目录发现 `project.godot` 或 `.tscn` 主场景文件（`tests/*.tscn` 引用 `res://main.tscn`），推测由用户本地 Godot 工程托管。

---

## 2. Godot 原生动画节点与 API 使用现状

全量扫描 `scripts/` 下所有 21 个 GDScript 文件：

| 节点 / API | 命中文件数 | 使用位置与评价 |
| --- | ---: | --- |
| `AnimatedSprite2D` | **0** | 未使用 |
| `SpriteFrames` | **0** | 未使用（无统一动画资源库、无独立帧时长配置） |
| `AnimationPlayer` | **0** | 未使用（无关键帧时间轴、无 Call Method 帧事件） |
| `AnimationTree` | **0** | 未使用（无状态机图、无过渡条件） |
| `Skeleton2D` / `Bone2D` | **0** | 未使用（待机/头发/尾巴/衣物全部依赖程序 sin 摇摆） |
| `GPUParticles2D` | **0** | 未使用 |
| `CPUParticles2D` | 3 | `battle_fx.gd` (L217, L265)、`battle.gd` (L205, L1485)、`main_menu.gd` (L47) |
| `Camera2D` | **0** | 未使用（通过缩放/平移 `_world_root` Control 模拟镜头） |
| `ShaderMaterial` | 4 | `main.gd` (L46)、`hero_anim.gd` (L49)、`battle_fx.gd` (L406)、`ult_cinematic.gd` (L124) |
| `Tween` / `create_tween` | 7 | 全项目高频散落（`battle.gd` 40 处、`ui_kit.gd` 34 处、`ult_cinematic.gd` 23 处） |
| `Sprite2D` | 2 | `battle.gd`（怪物立绘）、`battle_fx.gd`（VFX 序列帧） |
| `TextureRect` | 10 | 全界面大量使用（含残影、光晕、棋子、立绘） |

**核心结论**：当前动画系统本质上是 **「手绘 `Control._draw()` 切片 + 散落 `create_timer` 协程 + 临时 `Tween`」**，尚未使用任何 Godot 原生动画资产化体系（`SpriteFrames` / `AnimationPlayer` / `AnimationTree` / `Skeleton2D`）。

---

## 3. 角色动画调用与状态切换审查

### 3.1 致命与高优缺陷清单

| 编号 | 级别 | 分类 | 位置 | 问题描述 |
| --- | --- | --- | --- | --- |
| A-01 | **P0 致命** | 素材缺陷 | `godot_handoff_pack/assets/images/*_run_strip.png` | **目视实锤**：4 张 8 帧 `*_run_strip.png` 均非真正逐帧手绘奔跑，而是由 2 张奔跑关键帧做光流/插值变形生成，**全部存在重影双手、大腿间白色撕裂/拉丝破洞**；其中 `luye_run_strip.png` 第 5–7 帧后腿靴子**明显融化消失**，`xiaohei_cat_run_strip.png` 第 0–7 帧黑色身体被**锯齿白条贯穿**。详见 `sprite_sheet_audit.md`。 |
| A-02 | **P0 致命** | 比例突变 | `scripts/components/hero_anim.gd:313` | `base_sc := minf(size.x * 0.92 / fw, size.y * 0.86 / fh)` **每次换图都按当前贴图画布重新缩放**。在 `run_strip`（`h=260`）、`combo_strip`（`h=314`）、`guard`（`h=480`）、`charge`（`h=468`）、`kick`（`h=420`）间切换时，角色头身高度发生突变（**需实机录屏定量确认缩放跳跃感**）。 |
| A-03 | **P0 高优** | 控制耦合 | `scripts/screens/battle.gd:839-1075` | 四角色攻击均以 `await get_tree().create_timer(...)` 硬编码时间串联，**`_hit_monster()` 伤害结算、扣血、音效、镜头推进直接写在演出协程里**，缺少动画事件解耦与统一状态机。 |
| A-04 | **P0 高优** | 顿帧失效 | `scripts/screens/battle.gd:1522-1524` | `_hitstop_time` 仅提前 `return` 了 `battle.gd._process()`，**并未暂停 `HeroAnim._process()`、`Tween` 和 `create_timer()`**，命中定格瞬间角色动画、粒子和协程仍在继续推进，顿帧打击感大打折扣（**需实机验证**）。 |
| A-05 | **P1 高优** | 状态机缺失 | `scripts/components/hero_anim.gd:123-166` | `play_state()` 无优先级、无禁止打断窗口、无过渡表；任意调用都会立刻强制切图重置 `frame = 0`，存在攻击/受击未播完就被覆盖的风险。 |
| A-06 | **P1 高优** | 残影错位 | `scripts/components/hero_anim.gd:391-400` | `_smear_trail` 绘制残影时直接使用当前帧的 `foot_pos` / `bob` / `tilt` 而非入队时的世界坐标与姿势快照；在角色快速移动时残影会随本体跳动，且 `dir_x` 偏移与实际位移方向不挂钩（**需实机验证**）。 |
| A-07 | **P1 高优** | 异步悬空 | `scripts/screens/battle.gd:849+`、`ult_cinematic.gd:195+` | 大量 `get_tree().create_timer().timeout` 散落在 `await` 中；若玩家在攻击/奥义中途通过退出弹窗切场景，部分定时器或 `Tween` 依赖人工 `if finished` 兜底，缺少统一的 `CancellationToken` / 状态机退出清理机制。 |
| A-08 | **P1 中优** | 材质冲突 | `scripts/components/hero_anim.gd:48-55` | `HeroAnim` 将 `hero_rim.gdshader` 赋给 `Control.material`，而在 `_draw()` 中同时画了阴影、光环、风痕、残影、环绕物。**Shader 会同时作用于角色与所有矢量光环/风痕**，导致风痕和光环边缘也被加亮/闪白（**需实机验证**，强烈建议拆分节点）。 |
| A-09 | **P1 中优** | 帧率等间隔 | `scripts/components/hero_anim.gd:136-150` | 所有动作均为**固定等间隔 FPS**（`combo` 全程 `9.5 FPS`、`run` 全程 `14.5 FPS`），没有按「预备慢 → 发力极快 → 命中停顿 → 收势缓冲」设置独立帧时长。 |
| A-10 | **P2 中优** | 怪物动作贫乏 | `scripts/screens/battle.gd:1539-1546` | 3 只首领怪物（`mon_fox.png`, `mon_golem.png`, `mon_dragon.png`）**全部只有 1 张静态 PNG**，仅靠正弦上下浮动与受击拉伸，没有攻击、受击、施法、倒地帧。 |
| A-11 | **P2 中优** | 冗余未用素材 | `godot_handoff_pack/assets/images/` | 共 **7 张角色图未被 `game_data.gd` 引用**：`xiaohei_human_run.png`, `xiaohei_human_run2.png`, `xiaohei_cat_run.png`, `wuxian_run.png`, `luye_run.png`, `luye_run2.png`, `ult_xiaohei_cat.png`，浪费包体。 |
| A-12 | **P2 中优** | 音频同步缺失 | `scripts/autoload/audio_manager.gd:85-113` | 音效与语音由 `battle.gd` 手动与 `create_timer` 并行调用，未绑定到动画帧事件；若卡顿或降帧，音画容易错位（**需实机验证**）。 |
| A-13 | **P2 中优** | 镜控非原生 | `scripts/screens/battle.gd:1525-1538` | 使用缩放/平移 `_world_root`（Control 容器）模拟镜头，未隔离背景视差层与前景 UI 层；`battle_fx.gd` 内 `cutin_banner`/`impact_frame` 通过 `get_tree().current_scene` 挂载 `CanvasLayer`，跨场景或嵌在测试场景时存在层级假设。 |

---

## 4. Android 端资源加载与性能审计

| 指标 | 实测数据 | 风险评估 |
| --- | --- | --- |
| 原 V5 素材包未压缩 RGBA8 显存估算 | **55.66 MB** | 若全部常驻显存，对低端 Android（2–3GB RAM）偏高 |
| V3 新增 30 张素材未压缩 RGBA8 显存估算 | **23.83 MB** | 叠加后总计 **79.50 MB**（未开启 ETC2/ASTC 压缩时） |
| 贴图缓存策略 (`scripts/autoload/ui_kit.gd:21,55-61`) | `static var _tex_cache: Dictionary` **只增不删** | **高风险**：切换 4 角色 + 3 首领 + 4 奥义后显存持续驻留，无按场景释放/LRU 策略 |
| 粒子节点 | 全部使用 `CPUParticles2D` | 粒子量不大（28–80）尚可，但可迁移至 `GPUParticles2D` 并预热减少首帧掉帧 |
| `_draw()` 重绘频率 (`scripts/components/hero_anim.gd:302`) | `HeroAnim._process()` **每帧强制 `queue_redraw()`** | 低端机上多处角色同屏（如主菜单/角色殿堂）会持续占用 CPU 2D 合批提交 |
| 实时 `CanvasItem` Shader | 4 个（`transition_wipe`, `impact_frame`, `hero_rim`, `shockwave`） | `hero_rim` 含 4 次邻域采样（低开销），`impact_frame`/`shockwave` 仅全屏瞬时启用，但 **Android GLES3 / Vulkan Compatibility 渲染器表现需实机验证** |

---

## 5. 现有优点（改造中应保留）

1. **业务与界面已解耦**：数学判题（`judge.gd`）、存档与成长（`game_state.gd`）、题库与静态配置（`game_data.gd`）均独立于渲染节点，改造动画系统**无需触碰任何判题/奖励/存档逻辑**。
2. **UI 交互与音频基础完善**：`UIKit` 3D 键帽反馈、自适应字号、`AudioManager` 12 声道 SFX 池与 BGM Auto-Ducking 已成型。
3. **V3 新素材切图质量高**：实测 8 张新 `*_combo_strip.png` / `*_skill_strip.png` 均无裁切边缘（`edge_touch=[]`）、无白边光晕（`max_fringe 0.048~0.084`），与原立绘画风高度一致。
4. **演出框架雏形完整**：斜切转场、电影黑边、眼部特写分镜、黑白放射冲击帧、四角色差异化出招逻辑与奥义六段式结构均已验证可行。

---

## 6. 需实机截图 / 录屏验证清单

因当前环境无 Godot 4 引擎，以下问题**无法仅凭静态检查定性**，须在 Phase 1 确认后于 Godot 编辑器/Android 真机录屏验证：
1. `hero_anim.gd:313` 切换 `run ↔ combo ↔ guard ↔ hurt` 时的实际角色身高跳跃幅度。
2. `hero_anim.gd:48-55` `hero_rim.gdshader` 对脚底光环、风痕和残影的误着色程度。
3. `battle.gd:1522` 假顿帧（未停 `HeroAnim`/`Tween`）的真实打击手感差距。
4. `battle_fx.gd` 叠加多层 `BLEND_MODE_ADD` 在不同 Android GPU 上的过曝与帧率。
5. `transition_wipe.gdshader` / `impact_frame.gdshader` / `shockwave.gdshader` 在目标 Android 机型渲染器下的编译与流畅度。
6. `hero_anim.gd` 在 `1280×720` 与常见手机宽屏（`20:9`、`19.5:9`）下的裁剪与对齐。
