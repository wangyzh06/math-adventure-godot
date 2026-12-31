# 统一动画规范 V2 (`animation_spec_v2.md`)

> 阶段：**第二阶段（规范与设计）** — 本文件锁定后续第三至第五阶段的唯一技术契约。  
> 保护原则：新增资源统一落盘至 `res://assets/characters_v2/<hero>/`，**不删除、不覆盖 `res://assets/images/` 任何现有素材**；动画事件只发信号通知业务层，**绝不修改 `judge.gd` / `game_state.gd` / 伤害公式**。

---

## 1. 动画命名规范与旧键名兼容映射

### 1.1 命名格式
统一采用：`<hero>_<action>[_<variant>][_dir]`（全小写蛇形；默认朝右 `_r` 可省略，仅在需要区分方向时显式加 `_r` / `_l`）。

| 标准动画名 | 旧版 `game_data.gd` 键名 / 节点状态 | 循环 | 说明 |
| --- | --- | :---: | --- |
| `<hero>_idle` | `idle` / `idle2` | ✅ | 呼吸、眨眼、耳/发/衣摆次级运动 |
| `<hero>_walk` | *（新增，无旧键）* | ✅ | 自然步态（大厅/过场/胜后慢走） |
| `<hero>_run` | `run` (`*_run_strip.png`) | ✅ | 战斗主跑姿（火影跑/四足奔跑） |
| `<hero>_dash` | `dash`（原复用 `run` @22fps） | ✅ | 加速冲刺（独立速度与倾角/残影频率） |
| `<hero>_jump` | *（新增，无旧键）* | ❌ | 起跳蓄力 → 上升 → 顶点 → 下落 → 落地缓冲 |
| `<hero>_attack_01` | `combo` f0–f1 / `action` | ❌ | 轻击/起手招（含预备、发力、命中、收势） |
| `<hero>_attack_02` | `combo` f2–f3 / `action2` (`kick`) | ❌ | 衔接重击（与 `attack_01` 姿态截然不同） |
| `<hero>_combo` | `combo` (`*_combo_strip.png`) | ❌ | 完整连段演出（支持取消窗口接续） |
| `<hero>_skill` / `<hero>_seal` | `seal` / `charge` / `callout` | ❌ | 结印蓄力与技能发动 |
| `<hero>_guard` | `guard` | ❌/保持 | 格挡姿态（可接微震受击反馈） |
| `<hero>_hurt` | `hurt` | ❌ | 受力后仰/前倾反馈（区分轻重受击） |
| `<hero>_down` | *（新增，无旧键）* | ❌ | 击倒 → 卧地 → 起身（战败则停卧地帧） |
| `<hero>_victory` | `victory` / `happy` | ❌/循环 | 胜利起跳与角色性格展示 |
| `<hero>_ultimate` | `ult_img` + `ult_bg` + `cutin` | ❌ | 大招主体动作（与镜头/特效/黑边时间轴同步） |

> 迁移期内通过 `CharacterAnimProfile.legacy_alias_map` 自动将 `battle.gd` 旧字符串（如 `"action"`、`"dash"`）映射到新动画名，避免一次性大改主场景。

---

## 2. 逻辑画布、锚点与素材技术规范

| 规范项 | 统一标准值 | 严格约束 |
| --- | --- | --- |
| **逻辑单帧画布** | **`512 × 512 px`**（RGBA8 透明底） | 所有状态共用同一逻辑画布，**禁止再按贴图外框 `size / texture_height` 动态缩放** |
| **世界/节点原点** | **脚底参考点 `(256, 480)`** → 映射 `CharacterRig` 本地 `(0, 0)` | 换动作、换帧、翻面（`scale.x = ±1`）时脚底基准线不跳动 |
| **角色视觉参考高度** | 人形站立头顶至鞋底 **`360 px`（±4%）**；猫形态 **`260 px`（±4%）** | 禁止拉伸变形凑尺寸；蹲伏/腾空高度变化必须符合力学规律，且**腾空帧必须保留脚底离地留白或在时间表中配置 `visual_offset_y`** |
| **安全边距** | 四边透明留白 **`≥ 12 px`** | 严禁任何像素触边裁切（`edge_touch = []`） |
| **透明通道与边缘** | 预乘前纯净 RGBA，零白边光晕 | `max_fringe`（不含加色 VFX）须 `< 0.12`；禁止出现光流插值重影、白条撕裂、肢体融化 |
| **帧文件命名** | `<hero>_<action>_00.png` .. `<hero>_<action>_0N.png`（合图则 `<hero>_atlas_01.png` + `SpriteFrames .tres`） | 禁止跳号；合图单张尺寸上限 **`2048 × 2048`** |
| **Godot 导入参数** | 角色精灵：**Lossless + Mipmaps Off + Filter Linear**；背景/特写大图：**VRAM Compressed (ETC2/ASTC)** | 确保Android 端线条锐利无黑边，同时控制显存 |
| **目录结构** | `res://assets/characters_v2/<hero>/` | 独立目录，保留 `res://assets/images/` 旧素材作一键回滚 |

### 推荐目录结构
```text
res://assets/characters_v2/
├── xiaohei_human/
│   ├── profile_xiaohei_human.tres      # CharacterAnimProfile 资源
│   ├── frames_xiaohei_human.tres       # SpriteFrames 资源
│   ├── xiaohei_human_atlas_core.png    # 核心动作图集 (≤2048×2048)
│   ├── xiaohei_human_atlas_combat.png  # 战斗动作图集 (≤2048×2048)
│   ├── rig_parts/                      # 局部 Skeleton2D 部件 PNG（耳、呆毛、衣摆、抽绳）
│   └── storyboard_ref/                 # 仅编辑器参考的设计图（导出排除）
├── luye/
├── xiaohei_cat/
└── wuxian/
```

---

## 3. 非均匀关键帧时间规范（禁止等间隔 FPS）

每个动作在 `AnimationPlayer`（或 `SpriteFrames` 独立 `frame_duration`）中必须按动漫作画五阶段独立配时：

| 阶段 | 作用 | 推荐时长范围 | 节奏与演出要求 |
| --- | --- | --- | --- |
| **① 预备 (Anticipation)** | 蓄力、压缩、反拉重心 | `0.08 – 0.16 s`（重击可达 `0.20 s`） | 相对较慢，让玩家清晰读懂即将出招 |
| **② 发力 (Active / Smear)** | 爆发加速、抹帧拉伸 | `0.03 – 0.06 s`（极快 1–2 帧） | 速度感核心；可叠加拉伸、风痕与残影快照 |
| **③ 命中 (Contact / Hitstop)** | 打击定格、冲击帧 | `0.05 – 0.09 s`（暴击可达 `0.11 s`） | **真实时间顿帧**冻结本体+VFX；触发 `hit_frame` 信号与镜头震动 |
| **④ 随动 (Follow-through)** | 惯性过冲、衣发滞后 | `0.06 – 0.10 s` | 体现重量与次级运动延迟 |
| **⑤ 收势 (Recovery)** | 缓冲落脚、回战斗姿 | `0.10 – 0.18 s` | 开放「连招取消窗口 / 受击打断窗口」 |

**循环动作规则**：
- `idle`、`walk`、`run` 必须确保 **最后一帧 → 第 0 帧** 的姿态与重心平滑闭合（`loop_diff` 不得高于相邻帧均值的 `1.3×`）。
- 跑步循环按 **左右脚交替**（触地 Contact → 下压 Down → 通过 Passing → 腾空 High）严格成对设计，**严禁复用半周期镜像冒充 8 帧或光流插值补帧**。

---

## 4. 动画状态机、优先级与打断矩阵

### 4.1 优先级阶梯（高 → 低）

| 优先级 | 状态 | 霸体 / 不可打断时段 | 默认回退状态 (`fallback`) | 最大超时兜底 |
| ---: | --- | --- | --- | ---: |
| `100` | `ultimate` | 全程不可被打断 | 战斗内 `run` / 大厅 `idle` | `6.0 s` |
| `90` | `down` | 全程不可被打断（战败停留卧地帧） | `idle` / `run`（仅起身分支） | `2.0 s` |
| `80` | `hurt` | 前 `0.12 s` 不可被低优先级覆盖 | 战斗内 `run` / 大厅 `idle` | `0.8 s` |
| `70` | `guard` | 被攻击命中可转 `hurt`（破防）或播格挡震动 | 战斗内 `run` / 大厅 `idle` | `1.2 s` |
| `60` | `skill` / `seal` | 结印前摇不可被 `idle/run` 覆盖，可被 `hurt`/`ultimate` 打断 | 战斗内 `run` / 大厅 `idle` | `1.8 s` |
| `50` | `attack_02` / `combo` | 发力与命中段不可被低优先级覆盖 | 战斗内 `run` / 大厅 `idle` | `1.5 s` |
| `40` | `attack_01` | 发力与命中段锁死；**收势段开放取消进 `attack_02`/`combo`** | 战斗内 `run` / 大厅 `idle` | `1.2 s` |
| `30` | `jump` | 落地缓冲前不可被 `walk/run` 覆盖，可被 `hurt`/`ultimate` 打断 | `run` / `idle` | `1.5 s` |
| `20` | `dash` | 可随时被更高优先级打断 | `run` | `1.5 s` |
| `15` | `run` | 可随时切换 | — | 循环 |
| `10` | `walk` | 可随时切换 | — | 循环 |
| `0` | `idle` | 默认兜底状态 | — | 循环 |

### 4.2 状态切换规则
1. **允许切换条件**：`next_priority >= current_priority`，**或者** 当前处于 `cancel_window == true`，**或者** `force == true`（仅限场景初始化/战败结算/超时兜底）。
2. **打断清理**：状态退出 `_exit_state()` 时必须自动清理：待发残影快照、临时 `hitstop`、局部闪白、未完成的程序化 `Tween`（**严禁留悬空 `create_timer`**）。
3. **动作队列**：当 `attack_01` 播放期间收到 `attack_02` 请求，若未进入取消窗口则缓存为 `buffered_next_state`（缓冲有效期 `0.18 s`），一进入窗口立即无缝衔接。

---

## 5. 动画事件总线与幂等防重契约

`CharacterAnimController` 向外部（`battle.gd` / `BattleFX` / `AudioManager`）暴露标准信号：

```gdscript
signal state_changed(from_state: StringName, to_state: StringName)
signal hit_frame(action_id: StringName, hit_index: int, weight: float, is_finisher: bool)
signal vfx_cue(cue_name: StringName, anchor: StringName, params: Dictionary)
signal sfx_cue(sfx_name: StringName, pitch: float, volume_db: float)
signal voice_cue(voice_key: StringName)
signal camera_cue(mode: StringName, zoom: float, offset: Vector2, shake: float)
signal action_finished(action_id: StringName, interrupted: bool)
```

- **幂等防重**：每次播放新动作生成递增 `instance_uid: int`；`battle.gd` 侧记录 `_consumed_hits["%d:%s:%d" % [uid, action_id, hit_index]]`，同一击**绝不可能重复扣血**。
- **业务隔离**：动画时间轴只传递 `weight`（如 `0.36` / `0.64` / `0.22`）与 `is_finisher`，最终伤害、暴击判定、奥义充能仍 100% 由 `battle.gd` 现有函数计算。

---

## 6. `CharacterAnimProfile` 资源 Schema

```gdscript
class_name CharacterAnimProfile
extends Resource

@export var hero_id: StringName = &""
@export var logical_canvas: Vector2i = Vector2i(512, 512)
@export var foot_origin: Vector2 = Vector2(256, 480)
@export var display_scale: float = 1.0           # 角色间体型差（如猫 0.72 / 人 0.96 / 无限 1.06）
@export var sprite_frames: SpriteFrames
@export var legacy_alias_map: Dictionary = {}    # {"action": &"attack_01", "action2": &"attack_02"}
@export var default_battle_state: StringName = &"run"
@export var default_ui_state: StringName = &"idle"
@export var secondary_rig_scene: PackedScene     # 可选：局部 Skeleton2D 次级运动节点
@export var action_meta: Dictionary = {}         # 每动作 priority / cancel_from / max_duration / frame_offsets
@export var vfx_anchors: Dictionary = {}         # weapon / center / overhead 相对脚底原点坐标
```
