# 推荐混合动画架构 (`animation_architecture.md`)

> 设计原则：**不强行全骨骼化，不丢弃高质量手绘逐帧，把每一帧的演出权交给最擅长的 Godot 原生子系统，并彻底将动画演出与战斗规则解耦。**

---

## 1. 混合动画架构总览

```mermaid
flowchart TD
    B["Battle / UI 业务逻辑层<br/>(battle.gd, main_menu.gd, heroes.gd)<br/>不直接操作贴图和 frame"] --> C["CharacterAnimController<br/>状态机 + 优先级 + 过渡规则"]
    C --> D["AnimationPlayer<br/>关键帧时间表 / Call Method 帧事件 / 非等间隔时长"]
    D --> E["SpriteFrames / AnimatedSprite2D<br/>逐帧主体动作<br/>(Run / Attack / Combo / Jump / Hurt / Down / Ultimate)"]
    D --> F["Skeleton2D + Bone2D (按需局部)<br/>待机呼吸 / 头身微摆 / 头发 / 尾巴 / 衣摆 / 披风"]
    D --> G["Procedural Motion 节点<br/>Tween 惯性 / 挤压拉伸 / 真实坐标残影 / 地面阴影"]
    D --> H["VFX & Audio Event Bus<br/>(Signal: hit_frame / vfx_cue / sfx_cue / voice_cue / finished)"]
    H --> I["BattleFX (GPUParticles2D + 加色斩击/爆炸序列帧 + Shaders)"]
    H --> J["AudioManager (12 声道 SFX + 语音 + BGM 闪避)"]
    H --> K["CombatDirector (Camera2D + 独立真实时间 Hitstop + 电影黑边)"]
    H --> L["战斗结算层 (由事件回调触发 _apply_hit_damage)"]
```

---

## 2. 技术分层与选型建议

| 层级 | 采用技术 | 负责范围 | 为什么适合本项目 |
| --- | --- | --- | --- |
| **核心动作层** | `AnimatedSprite2D` + `SpriteFrames`（或 `Sprite2D` + `AnimationPlayer` 驱动 `region_rect` / `frame`） | `run`, `walk`, `jump`, `attack_01`, `attack_02`, `combo`, `cast/seal`, `hurt`, `guard`, `down`, `victory`, `ultimate` | 保留罗小黑大电影 2D 赛璐珞表现力与夸张姿态，制作成本可控，支持非等间隔帧时长（每帧独立 duration / 关键帧）。 |
| **次级生命感层（选择性）** | `Skeleton2D` + `Bone2D` + `Polygon2D`（**仅拆分适宜部位**） | 罗小黑（人）：猫耳、发梢、帽衫衣摆、围巾；罗小黑（猫）：长尾、头顶小黑咻、耳朵；无限：长发马尾、广袖、腰带；鹿野：侧麻花辫、围巾/发丝 | 只对「低透视、易重复循环」的部位加 3–5 根骨骼，避免全身切图造成接缝穿帮。 |
| **演出与物理感层** | `AnimationPlayer` + 独立 `ProceduralRig` 节点 | 非均匀时间曲线（预备慢 → 发力快 → 命中停 → 收势缓）、重心位移、挤压拉伸、地面阴影缩放、**带世界坐标快照的残影队列** | 彻底解决当前 `HeroAnim._draw()` 把所有东西画在同一 `Control` 和同一 `ShaderMaterial` 上的架构缺陷。 |
| **特效与材质层** | `GPUParticles2D`（加 `CPUParticles2D` 低端降级兜底）+ 独立 `CanvasItem` Shader | 边缘光/闪白仅挂在**角色本体节点**；斩击/爆炸用加色序列帧精灵；溶解/黑白冲击帧/斜切转场/波动各司其职 | 解决 `hero_rim.gdshader` 误染色光环与风痕的问题，同时提升 Android 粒子性能。 |
| **镜头与顿帧层** | 真正 `Camera2D`（放置于独立 `SubViewport` 或世界 `Node2D` 层，隔离 HUD）+ `HitstopController`（**真实 `Time.get_ticks_msec()` 计时暂停动画播放器与粒子速率**） | 变焦推进、跟随攻击目标、trauma² 分层震动、斜角倾切、电影黑边、**真正的命中定格（冻结角色帧与 VFX 帧）** | 解决当前 `battle.gd` 只冻结自己 `_process()` 却漏停 `HeroAnim`/`Tween` 的假顿帧问题。 |

---

## 3. 推荐场景节点树 (`CharacterRig.tscn`)

```text
CharacterRig (Node2D)                    # 统一逻辑坐标与朝向 scale.x，脚底原点 (0, 0)
├── GroundShadow (Sprite2D)              # 独立阴影：不随跳跃离地，不受角色闪白 shader 影响
├── AuraLayer (Node2D)                   # 脚底法阵 / 旋转光环（独立于角色 shader）
├── AfterimagePool (Node2D)              # 预分配残影节点池（记录世界坐标快照，避免 GC 抖动）
├── VisualRoot (Node2D)                  # 应用挤压拉伸、程序化倾斜、跳跃高度 offset.y
│   ├── BodySprite (AnimatedSprite2D)    # 挂 hero_rim.gdshader（仅作用于角色本体！）
│   └── SecondaryRig (Node2D)            # [可选] Skeleton2D：耳朵/尾巴/马尾/辫子/衣摆（仅 Idle/Run 等适配状态启用）
├── WeaponVfxAnchor (Marker2D)           # 手掌 / 踢脚 / 武器发射锚点
├── CenterAnchor (Marker2D)              # 受击火花 / 环绕物中心锚点
├── OverheadAnchor (Marker2D)            # 伤害数字 / 情绪图标锚点
├── AnimPlayer (AnimationPlayer)         # 统一时间轴 + Call Method 触发关键事件
└── DebugOverlay (Node2D)                # [仅调试模式] 显示当前状态、帧号、锚点、事件触发日志
```

**关键改进**：
1. 锚点彻底从 `Control` 中心改为 **脚底原点 `(0, 0)`**，与物理地面、阴影、技能法阵严格对齐。
2. `BodySprite` 是唯一挂载 `hero_rim.gdshader` 的节点，闪白/边缘光再也不会污染风痕和光环。
3. **节点与资源可配置化**：通过 `CharacterAnimProfile`（自定义 `Resource`）描述每个角色的逻辑画布尺寸、缩放系数、锚点、`SpriteFrames`、动作优先级表和每招独立时间轴，新增角色零改控制器代码。

---

## 4. 动画状态机与优先级设计

```text
优先级（高 → 低）：
  [100] Ultimate（大招演出：不可被普通动作打断）
  [ 90] Down / Death（倒地/战败：不可打断，仅允许复活/结算）
  [ 80] Hurt（受击：可打断 Idle/Walk/Run/Attack 收势段；不可打断 Ultimate/霸体帧）
  [ 70] Guard（格挡：受击前预警窗口进入，可接 Hurt 或回 Run/Idle）
  [ 60] Skill / Seal（结印/技能：不可被 Idle/Run 打断）
  [ 50] Attack_02 / Combo（连击续招：仅在 Attack_01 取消窗口内衔接）
  [ 40] Attack_01（普攻：预备/发力段不可打断，收势段允许取消进 Combo/Hurt）
  [ 30] Jump（跳跃：起跳/滞空/下落/落地，仅可被 Hurt/AirAttack 打断）
  [ 20] Run / Dash（奔跑/冲刺）
  [ 10] Walk（步行）
  [  0] Idle（待机：默认兜底状态）
```

**关键护栏**：
- 每次动作结束自动通过 `AnimationPlayer.animation_finished` 回到预设的 `fallback_state`（战斗内为 `run`，大厅为 `idle`），杜绝「卡在攻击/受击帧回不来」。
- 攻击判定通过 **`hit_frame(attack_id, hit_index, weight)` 信号**通知 `battle.gd`，**由 `battle.gd` 的原有伤害公式计算并扣血**；用 `event_id` 去重表防止同一招式重复触发伤害事件。

---

## 5. Android 显存与性能优化架构

1. **按场景生命周期加载**：新增 `AssetPool`（替换 `UIKit._tex_cache` 永久强引用），离开战斗时自动释放非当前角色/首领的奥义大图（`ult_*.png`, `ult_bg_*.jpg`, `cutin_*.jpg`），预计常驻显存可从 **79.5 MB 降至 18–26 MB**。
2. **纹理压缩导入规范**：在 Godot `.import` 中对背景与特写大图开启 **VRAM Compressed (ETC2 / ASTC)**，对角色精灵条开启 **Lossless + Mipmaps Off + Filter Linear**（边缘锐利且避免黑边）。
3. **残影对象池 + 静态图集**：将同一角色的 `idle/run/attack/hurt/guard` 尽量打包为 **≤2048×2048** 纹理图集，降低 Android Draw Call；残影使用预建 6 个 `Sprite2D` 池复用，避免高频 `new()` / `queue_free()` 抖动。
4. **分级画质开关**：设置页预留「粒子/Shader 画质（高/标准）」选项（中低端 Android 自动降低粒子量、用 `CPUParticles2D` 兜底、关闭额外边缘光采样）。
