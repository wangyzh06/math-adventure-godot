# Android 端纹理导入规范与全角色显存优化指南 (`android_import_and_vram_guide.md`)

> 阶段：**第四 / 第五阶段工程规范** — 配套 `AssetPool`（LRU + 角色作用域释放）与 4 位电影 2 风格角色 `res://assets/characters_v2/`。

---

## 1. Godot 4 纹理导入（`.import`）分级规范

| 素材类型 | 目录 | 推荐压缩模式 | Mipmaps | Filter | 说明 |
| --- | --- | --- | :---: | --- | --- |
| **角色逐帧关键帧 / 骨骼拆件** | `assets/characters_v2/<hero>/keyframes/`, `rig_*/` | **Lossless** | **Off** | Linear | 保持赛璐珞黑线锐利，杜绝压缩色块与边缘黑圈 |
| **赛璐珞打击 VFX** | `assets/characters_v2/<hero>/vfx/` | **Lossless** (或 VRAM High) | **Off** | Linear | `BLEND_MODE_ADD` 加色叠加专用，避免暗部带状伪影 |
| **大招背景 / 战斗背景 / Cut-in** | `assets/images/bg_*.jpg`, `ult_bg_*.jpg`, `cutin_*.jpg` | **VRAM Compressed (ETC2 / ASTC)** | Off | Linear | 大幅压低 Android 显存占用（约降为 RGBA8 的 1/4–1/6） |
| **UI 图标 / 宝箱 / 棋子** | `assets/images/chest_*.png` | **Lossless** | Off | Linear | 图标体积小，优先保证清晰度 |

---

## 2. 全工程 `AssetPool` 显存策略（修复第一阶段 A-14 / `_tex_cache` 堆积）

- **旧版问题**：`UIKit._tex_cache` 只增不删，4 角色 + 3 首领 + 4 奥义累计 **79.50 MB 未压缩 RGBA8**。
- **新版方案**：[asset_pool.gd](file:///home/antigravity/godot_deepseek_scripts/scripts/anim_v2/asset_pool.gd)
  - 按 `tag = "hero:<hero_id>"` 隔离每个角色的逐帧与特效贴图；
  - 切换上阵角色或进出战斗时自动调用 `AssetPool.evict_other_heroes(active_hero_id)` 释放非当前角色贴图；
  - 默认 LRU 上限 `72` 张，可通过 `AssetPool.stats()` 随时打印当前驻留张数与 `est_vram_mb`。
- **低端 Android 建议**：在 `project.godot` 的 `rendering/renderer/rendering_method.mobile` 中使用 **`gl_compatibility`** 或 **`mobile` (Vulkan)**，对 2–3 GB RAM 机型建议将 `AssetPool.set_max_entries(48)`。

---

## 3. 全角色 V2 资源与运行期单角色显存估算

| 角色 | 关键帧数 | 专属赛璐珞 VFX | 运行期单角色常驻估算 (RGBA8 未压缩) |
| --- | ---: | ---: | ---: |
| **小黑·人 (`xiaohei_human`)** | 12 + 骨骼拆件 (`rig_side`/`rig_front`) | 4 (`punch_star`, `kick_slash`, `domain_shatter`, `ult_vortex`) | ~`16 MB`（仅加载当前视图约 `12–14 MB`；开启 ASTC 可压至 `3–4 MB`） |
| **鹿野 (`luye`)** | 8 | 4 (`wire_slash`, `kick_arc`, `lock_shatter`, `ult_threads`) | ~`12 MB`（切换角色时自动卸载小黑贴图） |
| **无限 (`wuxian`)** | 8 | 4 (`silver_slash`, `spear_pierce`, `metal_rings`, `black_hole`) | ~`12 MB` |
| **小黑·猫 (`xiaohei_cat`)** | 8 | 4 (`claw_slash`, `paw_burst`, `spirit_roar`, `giant_claws`) | ~`12 MB` |

> **关键收益**：同时期内存中**仅驻留 1 位当前上阵角色**的 V2 资产（约 `12–16 MB`），相较旧版 4 角色常驻堆积 **`79.50 MB`**，显存峰值下降约 **75%–80%**。

---

## 4. 仍需用户本地 Godot 4 / Android 真机验证清单

因当前 VM 未安装 Godot 4 且无真机设备，以下条目须导入压缩包后实测确认：
1. **回归测试**：运行 `tests/smoke.tscn`、`tests/logic.tscn`，确认判题、存档、奖励、伤害数值 100% 一致。
2. **四角色战斗实机录屏**：分别选择 **小黑·人、鹿野、无限、小黑·猫**，检查 `Run` / `Attack 01` / `Attack 02` / `Hurt` / `Guard` / `Ultimate`（含 `0.25×` 慢放）及 **小黑·人白发觉醒彩蛋**。
3. **Android 端性能与渲染器**：在 `16:9` 与 `20:9` 宽屏真机测试 `BLEND_MODE_ADD` 加色 VFX 亮度与帧率（目标 60 FPS，低端机 ≥30 FPS）及切换角色 10 次后无显存泄漏 / 无闪退。
4. **首领怪物扩展（可选后续）**：当前 3 只首领怪物（`mon_fox` / `mon_golem` / `mon_dragon`）仍为单帧静态 PNG，如需同级多帧攻击/受击/倒地演出，可在下一轮按同一 `SakugaActorV2` 框架无缝接入。
