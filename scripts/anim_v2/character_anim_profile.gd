class_name CharacterAnimProfile
extends Resource
## 通用角色动画配置资源（第四阶段核心抽象）。
## 让罗小黑（人）、罗小黑（猫）、无限、鹿野共享同一套 SakugaActorV2 / 状态机与特效池，新增角色零改控制器代码。

@export var hero_id: String = ""
@export var asset_root: String = ""
@export var logical_height: float = 360.0
@export var foot_origin_y: float = 476.0
@export var accent: Color = Color(0.133, 0.773, 0.369)
@export var accent2: Color = Color(0.369, 0.918, 0.831)
@export var default_battle_state: StringName = &"run"
@export var default_ui_state: StringName = &"idle"
@export var keyframe_names: Array[String] = []
@export var vfx_names: Array[String] = []
## 每状态对应的非均匀关键帧时间轴字典（键：StringName；值：Array[Dictionary]）
@export var timelines: Dictionary = {}


static func for_hero(hero_key: String) -> CharacterAnimProfile:
	var p := CharacterAnimProfile.new()
	p.hero_id = hero_key
	p.asset_root = "res://assets/characters_v2/" + hero_key
	match hero_key:
		"luye":
			p.logical_height = 390.0
			p.accent = Color(0.220, 0.741, 0.973)
			p.accent2 = Color(0.984, 0.749, 0.141)
			p.keyframe_names = ["run_00", "a1_prep", "a1_strike", "a2_kick_hit", "hurt_recoil", "down_skid", "guard_shield", "ult_threads"]
			p.vfx_names = ["vfx_wire_slash", "vfx_kick_arc", "vfx_lock_shatter", "vfx_ult_threads"]
			p.timelines = {
				&"idle": [
					{"kf": "a1_prep", "dur": 1.6, "dx": 0.0, "dy": 0.0, "sq": Vector2(1.01, 0.99), "rot": 0.0, "breathe": true},
				],
				&"walk": [
					{"kf": "run_00", "dur": 0.22, "dx": 0.0, "dy": -3.0, "sq": Vector2(0.99, 1.02), "rot": -2.0},
					{"kf": "a1_prep", "dur": 0.22, "dx": 0.0, "dy": 2.0, "sq": Vector2(1.03, 0.97), "rot": 0.0},
				],
				&"run": [
					{"kf": "run_00", "dur": 0.16, "dx": 0.0, "dy": -4.0, "sq": Vector2(1.06, 0.95), "rot": 2.0, "run_bob": true},
				],
				&"dash": [
					{"kf": "run_00", "dur": 0.08, "dx": 12.0, "dy": -8.0, "sq": Vector2(1.14, 0.90), "rot": 5.0, "ghost": true},
				],
				&"attack_01": [
					{"kf": "a1_prep",   "dur": 0.11, "dx": -12.0, "dy": 6.0, "sq": Vector2(1.14, 0.88), "rot": -3.0},
					{"kf": "a1_strike", "dur": 0.11, "dx": 28.0,  "dy": 0.0, "sq": Vector2(1.16, 0.92), "rot": 4.0, "ghost": true, "hit": 0, "weight": 0.38, "fin": false, "hitstop": 0.048, "vfx": "vfx_wire_slash", "vpos": Vector2(142, -165), "vs0": 0.32, "vs1": 0.96},
					{"kf": "a1_prep",   "dur": 0.11, "dx": 4.0,   "dy": 2.0, "sq": Vector2(1.04, 0.96), "rot": 0.0, "cancel": true},
				],
				&"attack_02": [
					{"kf": "a1_prep",     "dur": 0.09, "dx": -10.0, "dy": 10.0,  "sq": Vector2(1.16, 0.85), "rot": -4.0},
					{"kf": "a2_kick_hit", "dur": 0.15, "dx": 32.0,  "dy": -26.0, "sq": Vector2(1.14, 0.93), "rot": -2.0, "ghost": true, "hit": 1, "weight": 0.62, "fin": true, "hitstop": 0.070, "vfx": "vfx_kick_arc", "vpos": Vector2(145, -182), "vs0": 0.36, "vs1": 1.08, "vfx2": "vfx_lock_shatter", "vpos2": Vector2(158, -172)},
					{"kf": "down_skid",   "dur": 0.16, "dx": 6.0,   "dy": 6.0,   "sq": Vector2(1.12, 0.90), "rot": 2.0, "cancel": true},
				],
				&"combo": [],
				&"guard": [
					{"kf": "guard_shield", "dur": 0.42, "dx": -4.0, "dy": 0.0, "sq": Vector2(0.96, 1.04), "rot": -2.0},
				],
				&"seal": [
					{"kf": "guard_shield", "dur": 0.34, "dx": 0.0, "dy": -4.0, "sq": Vector2(1.03, 1.03), "rot": 0.0, "vfx": "vfx_lock_shatter", "vpos": Vector2(96, -165), "vs0": 0.25, "vs1": 0.82},
				],
				&"hurt": [
					{"kf": "hurt_recoil", "dur": 0.20, "dx": -24.0, "dy": -20.0, "sq": Vector2(0.88, 1.14), "rot": -7.0, "ghost": true, "vfx": "vfx_wire_slash", "vpos": Vector2(0, -155), "vs0": 0.22, "vs1": 0.62},
					{"kf": "down_skid",   "dur": 0.18, "dx": -10.0, "dy": 4.0,   "sq": Vector2(1.10, 0.90), "rot": -2.0},
				],
				&"down": [
					{"kf": "hurt_recoil", "dur": 0.14, "dx": -18.0, "dy": -10.0, "sq": Vector2(0.90, 1.10), "rot": -10.0},
					{"kf": "down_skid",   "dur": 0.68, "dx": -8.0,  "dy": 2.0,   "sq": Vector2(1.06, 0.94), "rot": 0.0},
				],
				&"victory": [
					{"kf": "guard_shield", "dur": 0.65, "dx": 0.0, "dy": -6.0, "sq": Vector2(1.02, 1.02), "rot": 0.0, "breathe": true},
				],
				&"ultimate": [
					{"kf": "a1_prep",     "dur": 0.24, "dx": -8.0, "dy": 6.0,   "sq": Vector2(1.12, 0.88), "rot": -2.0, "vfx": "vfx_lock_shatter", "vpos": Vector2(110, -172), "vs0": 0.30, "vs1": 1.05},
					{"kf": "a2_kick_hit", "dur": 0.18, "dx": 24.0, "dy": -24.0, "sq": Vector2(1.12, 0.93), "rot": -2.0, "ghost": true, "vfx": "vfx_kick_arc", "vpos": Vector2(148, -182), "vs0": 0.40, "vs1": 1.18},
					{"kf": "ult_threads", "dur": 0.56, "dx": 30.0, "dy": -18.0, "sq": Vector2(1.15, 0.95), "rot": 2.0, "ghost": true, "hit": 2, "weight": 1.0, "fin": true, "hitstop": 0.105, "vfx": "vfx_ult_threads", "vpos": Vector2(168, -168), "vs0": 0.38, "vs1": 1.48},
				],
			}
			p.timelines[&"combo"] = p.timelines[&"attack_02"]
			p.timelines[&"skill"] = p.timelines[&"seal"]

		"wuxian":
			p.logical_height = 400.0
			p.accent = Color(0.376, 0.647, 0.980)
			p.accent2 = Color(0.878, 0.949, 0.996)
			p.keyframe_names = ["run_00", "a1_prep", "a1_blade", "a2_spear", "hurt_recoil", "guard_shield", "ult_seal", "ult_void"]
			p.vfx_names = ["vfx_silver_slash", "vfx_spear_pierce", "vfx_metal_rings", "vfx_black_hole"]
			p.timelines = {
				&"idle": [
					{"kf": "a1_prep", "dur": 1.8, "dx": 0.0, "dy": 0.0, "sq": Vector2(1.01, 0.99), "rot": 0.0, "breathe": true},
				],
				&"walk": [
					{"kf": "run_00", "dur": 0.24, "dx": 0.0, "dy": -4.0, "sq": Vector2(1.00, 1.02), "rot": -2.0},
					{"kf": "a1_prep", "dur": 0.24, "dx": 0.0, "dy": 1.0, "sq": Vector2(1.02, 0.98), "rot": 0.0},
				],
				&"run": [
					{"kf": "run_00", "dur": 0.16, "dx": 0.0, "dy": -8.0, "sq": Vector2(1.05, 0.96), "rot": 2.0, "run_bob": true},
				],
				&"dash": [
					{"kf": "run_00", "dur": 0.08, "dx": 14.0, "dy": -12.0, "sq": Vector2(1.14, 0.90), "rot": 5.0, "ghost": true},
				],
				&"attack_01": [
					{"kf": "a1_prep",  "dur": 0.12, "dx": -8.0, "dy": 0.0, "sq": Vector2(1.08, 0.94), "rot": -2.0},
					{"kf": "a1_blade", "dur": 0.12, "dx": 24.0, "dy": 0.0, "sq": Vector2(1.15, 0.93), "rot": 3.0, "ghost": true, "hit": 0, "weight": 0.40, "fin": false, "hitstop": 0.052, "vfx": "vfx_silver_slash", "vpos": Vector2(148, -162), "vs0": 0.34, "vs1": 1.02},
					{"kf": "a1_prep",  "dur": 0.12, "dx": 0.0,  "dy": 0.0, "sq": Vector2.ONE, "rot": 0.0, "cancel": true},
				],
				&"attack_02": [
					{"kf": "a1_prep",  "dur": 0.10, "dx": -12.0, "dy": 2.0, "sq": Vector2(1.12, 0.90), "rot": -3.0},
					{"kf": "a2_spear", "dur": 0.16, "dx": 36.0,  "dy": 0.0, "sq": Vector2(1.18, 0.92), "rot": 2.0, "ghost": true, "hit": 1, "weight": 0.65, "fin": true, "hitstop": 0.078, "vfx": "vfx_spear_pierce", "vpos": Vector2(172, -165), "vs0": 0.38, "vs1": 1.16, "vfx2": "vfx_metal_rings", "vpos2": Vector2(162, -165)},
					{"kf": "a1_prep",  "dur": 0.14, "dx": 4.0,   "dy": 0.0, "sq": Vector2(1.03, 0.98), "rot": 0.0, "cancel": true},
				],
				&"combo": [],
				&"guard": [
					{"kf": "guard_shield", "dur": 0.46, "dx": -4.0, "dy": 0.0, "sq": Vector2(0.98, 1.02), "rot": -1.0},
				],
				&"seal": [
					{"kf": "ult_seal", "dur": 0.42, "dx": 0.0, "dy": -20.0, "sq": Vector2(1.02, 1.04), "rot": 0.0, "vfx": "vfx_metal_rings", "vpos": Vector2(0, -172), "vs0": 0.28, "vs1": 1.04},
				],
				&"hurt": [
					{"kf": "hurt_recoil",  "dur": 0.20, "dx": -22.0, "dy": -14.0, "sq": Vector2(0.90, 1.12), "rot": -6.0, "ghost": true, "vfx": "vfx_metal_rings", "vpos": Vector2(8, -160), "vs0": 0.24, "vs1": 0.64},
					{"kf": "guard_shield", "dur": 0.16, "dx": -6.0,  "dy": 0.0,   "sq": Vector2(1.04, 0.96), "rot": 0.0},
				],
				&"down": [
					{"kf": "hurt_recoil", "dur": 0.22, "dx": -20.0, "dy": -8.0, "sq": Vector2(0.92, 1.08), "rot": -10.0},
					{"kf": "a1_prep",     "dur": 0.56, "dx": -8.0,  "dy": 10.0, "sq": Vector2(1.08, 0.90), "rot": -4.0},
				],
				&"victory": [
					{"kf": "ult_seal", "dur": 0.72, "dx": 0.0, "dy": -18.0, "sq": Vector2(1.01, 1.03), "rot": 0.0, "breathe": true},
				],
				&"ultimate": [
					{"kf": "ult_seal", "dur": 0.42, "dx": 0.0,  "dy": -24.0, "sq": Vector2(1.02, 1.05), "rot": 0.0, "vfx": "vfx_metal_rings", "vpos": Vector2(0, -176), "vs0": 0.30, "vs1": 1.18},
					{"kf": "a2_spear", "dur": 0.18, "dx": 28.0, "dy": -6.0,  "sq": Vector2(1.16, 0.92), "rot": 2.0, "ghost": true, "vfx": "vfx_spear_pierce", "vpos": Vector2(175, -165), "vs0": 0.40, "vs1": 1.24},
					{"kf": "ult_void", "dur": 0.58, "dx": 26.0, "dy": -18.0, "sq": Vector2(1.12, 0.96), "rot": 1.0, "ghost": true, "hit": 2, "weight": 1.0, "fin": true, "hitstop": 0.115, "vfx": "vfx_black_hole", "vpos": Vector2(176, -165), "vs0": 0.36, "vs1": 1.56, "vfx_rot": 1.4},
				],
			}
			p.timelines[&"combo"] = p.timelines[&"attack_02"]
			p.timelines[&"skill"] = p.timelines[&"seal"]

		"xiaohei_cat":
			p.logical_height = 265.0
			p.accent = Color(0.290, 0.871, 0.502)
			p.accent2 = Color(0.992, 0.878, 0.278)
			p.keyframe_names = ["run_00", "a1_prep", "a1_pounce", "a2_claw", "hurt_recoil", "down_skid", "victory", "ult_giant"]
			p.vfx_names = ["vfx_claw_slash", "vfx_paw_burst", "vfx_spirit_roar", "vfx_giant_claws"]
			p.timelines = {
				&"idle": [
					{"kf": "a1_prep", "dur": 1.4, "dx": 0.0, "dy": 0.0, "sq": Vector2(1.03, 0.97), "rot": 0.0, "breathe": true},
				],
				&"walk": [
					{"kf": "run_00", "dur": 0.18, "dx": 0.0, "dy": -10.0, "sq": Vector2(1.04, 0.96), "rot": -2.0},
					{"kf": "a1_prep", "dur": 0.18, "dx": 0.0, "dy": 4.0,  "sq": Vector2(1.08, 0.92), "rot": 2.0},
				],
				&"run": [
					{"kf": "run_00", "dur": 0.14, "dx": 0.0, "dy": -16.0, "sq": Vector2(1.10, 0.92), "rot": 2.0, "run_bob": true},
				],
				&"dash": [
					{"kf": "a1_pounce", "dur": 0.07, "dx": 14.0, "dy": -24.0, "sq": Vector2(1.16, 0.88), "rot": 4.0, "ghost": true},
				],
				&"attack_01": [
					{"kf": "a1_prep",   "dur": 0.10, "dx": -12.0, "dy": 8.0,   "sq": Vector2(1.18, 0.82), "rot": -4.0},
					{"kf": "a1_pounce", "dur": 0.12, "dx": 30.0,  "dy": -28.0, "sq": Vector2(1.16, 0.90), "rot": 4.0, "ghost": true, "hit": 0, "weight": 0.42, "fin": false, "hitstop": 0.048, "vfx": "vfx_claw_slash", "vpos": Vector2(118, -118), "vs0": 0.34, "vs1": 1.00},
					{"kf": "a1_prep",   "dur": 0.11, "dx": 4.0,   "dy": 4.0,   "sq": Vector2(1.08, 0.92), "rot": 0.0, "cancel": true},
				],
				&"attack_02": [
					{"kf": "a1_prep", "dur": 0.09, "dx": -10.0, "dy": 10.0,  "sq": Vector2(1.20, 0.80), "rot": -5.0},
					{"kf": "a2_claw", "dur": 0.15, "dx": 28.0,  "dy": -38.0, "sq": Vector2(1.14, 0.92), "rot": 6.0, "ghost": true, "hit": 1, "weight": 0.64, "fin": true, "hitstop": 0.068, "vfx": "vfx_paw_burst", "vpos": Vector2(124, -128), "vs0": 0.32, "vs1": 1.04, "vfx2": "vfx_claw_slash", "vpos2": Vector2(130, -124)},
					{"kf": "victory", "dur": 0.16, "dx": 6.0,   "dy": -12.0, "sq": Vector2(0.96, 1.06), "rot": -2.0, "cancel": true},
				],
				&"combo": [],
				&"guard": [
					{"kf": "a1_prep", "dur": 0.38, "dx": -4.0, "dy": 4.0, "sq": Vector2(1.12, 0.88), "rot": -3.0},
				],
				&"seal": [
					{"kf": "a1_prep", "dur": 0.30, "dx": 0.0, "dy": 2.0, "sq": Vector2(1.14, 0.88), "rot": 0.0, "vfx": "vfx_spirit_roar", "vpos": Vector2(0, -108), "vs0": 0.25, "vs1": 0.88},
				],
				&"hurt": [
					{"kf": "hurt_recoil", "dur": 0.22, "dx": -24.0, "dy": -20.0, "sq": Vector2(0.86, 1.18), "rot": -10.0, "ghost": true, "vfx": "vfx_paw_burst", "vpos": Vector2(0, -108), "vs0": 0.22, "vs1": 0.64},
					{"kf": "down_skid",   "dur": 0.20, "dx": -10.0, "dy": 4.0,   "sq": Vector2(1.10, 0.90), "rot": 0.0},
				],
				&"down": [
					{"kf": "hurt_recoil", "dur": 0.15, "dx": -18.0, "dy": -10.0, "sq": Vector2(0.88, 1.14), "rot": -12.0},
					{"kf": "down_skid",   "dur": 0.65, "dx": -6.0,  "dy": 2.0,   "sq": Vector2(1.06, 0.94), "rot": 0.0},
				],
				&"victory": [
					{"kf": "victory", "dur": 0.65, "dx": 0.0, "dy": -20.0, "sq": Vector2(0.96, 1.08), "rot": 0.0, "breathe": true},
				],
				&"ultimate": [
					{"kf": "a1_prep",   "dur": 0.24, "dx": 0.0,  "dy": 4.0,   "sq": Vector2(1.22, 0.80), "rot": 0.0, "vfx": "vfx_spirit_roar", "vpos": Vector2(0, -112), "vs0": 0.28, "vs1": 1.16},
					{"kf": "ult_giant", "dur": 0.66, "dx": 18.0, "dy": -6.0,  "sq": Vector2(1.36, 1.36), "rot": 2.0, "ghost": true, "hit": 2, "weight": 1.0, "fin": true, "hitstop": 0.115, "vfx": "vfx_giant_claws", "vpos": Vector2(162, -162), "vs0": 0.42, "vs1": 1.54, "vfx2": "vfx_spirit_roar", "vpos2": Vector2(110, -155)},
				],
			}
			p.timelines[&"combo"] = p.timelines[&"attack_02"]
			p.timelines[&"skill"] = p.timelines[&"seal"]
		_:
			return null
	return p
