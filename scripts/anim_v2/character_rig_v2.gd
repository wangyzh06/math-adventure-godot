class_name CharacterRigV2
extends Node2D
## 电影2官方造型 · 罗小黑（人形态）混合动画系统 V3（方案 C 完整体：逐帧原画关键帧 + 丝滑缓动骨骼 + 赛璐珞多层打击 VFX）。
## 核心升级：
## 1. 接入 12 张电影 2 官方造型手绘感夸张逐帧（run×4 / 直拳蓄力+爆发 / 腾空飞踢+滑步落地 / 空中受击+倒地滑撑 / 领域结印 / 白发觉醒双掌爆发）。
## 2. 接入 4 张赛璐珞打击特效（vfx_punch_star / vfx_kick_slash / vfx_domain_shatter / vfx_ult_vortex），以 BLEND_MODE_ADD 叠加 + 动态缩放/旋转/速度线/火花。
## 3. 未覆写状态（idle/walk/guard/victory）改用平滑 cubic/lerp 骨骼插值 + 挤压拉伸，告别僵硬跳格。
## 4. 完整保留：真实墙钟 HitstopController、优先级状态机、取消窗口、输入缓冲、世界坐标残影池、BodyRoot 独立 Shader、皮肤与白发觉醒彩蛋。

signal state_changed(from_state: StringName, to_state: StringName)
signal hit_frame(action_id: StringName, hit_index: int, weight: float, is_finisher: bool)
signal vfx_cue(cue_name: StringName, anchor_pos: Vector2, params: Dictionary)
signal sfx_cue(sfx_name: StringName, pitch: float, volume_db: float)
signal action_finished(action_id: StringName, interrupted: bool)

const ASSET_ROOT := "res://assets/characters_v2/xiaohei_human"
const LOGICAL_HEIGHT := 360.0
const POOL_SIZE := 6
const VFX_POOL_SIZE := 6
const INPUT_BUFFER_TTL := 0.18

const STATE_PRIORITY := {
	&"idle": 0,
	&"walk": 10,
	&"run": 15,
	&"dash": 20,
	&"fall": 28,
	&"jump": 30,
	&"attack_01": 40,
	&"attack_02": 50,
	&"combo": 55,
	&"seal": 60,
	&"skill": 60,
	&"guard": 70,
	&"hurt": 80,
	&"down": 90,
	&"victory": 85,
	&"ultimate": 100,
}

const LEGACY_MAP := {
	"idle": &"idle",
	"idle2": &"idle",
	"walk": &"walk",
	"run": &"run",
	"dash": &"dash",
	"fall": &"fall",
	"jump": &"jump",
	"combo": &"combo",
	"skill": &"seal",
	"seal": &"seal",
	"callout": &"attack_01",
	"charge": &"seal",
	"action": &"attack_01",
	"action2": &"attack_02",
	"attack_01": &"attack_01",
	"attack_02": &"attack_02",
	"guard": &"guard",
	"hurt": &"hurt",
	"down": &"down",
	"happy": &"victory",
	"victory": &"victory",
	"ultimate": &"ultimate",
}

## 骨骼平滑动作库（用于 idle / walk / jump / fall / guard / victory 及未挂载逐帧时兜底）
const WALK_POSES := [
	{"torso": 5.0, "head": -3.0, "ear": 3.0,  "cord": 5.0,  "ua_f": 22.0,  "fa_f": -16.0, "ua_b": -22.0, "fa_b": -14.0, "th_f": -24.0, "sh_f": 8.0,  "th_b": 22.0,  "sh_b": 14.0, "by": 0.0},
	{"torso": 6.0, "head": -4.0, "ear": 6.0,  "cord": 8.0,  "ua_f": 6.0,   "fa_f": -12.0, "ua_b": -6.0,  "fa_b": -12.0, "th_f": -4.0,  "sh_f": 10.0, "th_b": 6.0,   "sh_b": 26.0, "by": -5.0},
	{"torso": 5.0, "head": -3.0, "ear": 3.0,  "cord": 5.0,  "ua_f": -22.0, "fa_f": -14.0, "ua_b": 22.0,  "fa_b": -16.0, "th_f": 22.0,  "sh_f": 14.0, "th_b": -24.0, "sh_b": 8.0,  "by": 0.0},
	{"torso": 6.0, "head": -4.0, "ear": 6.0,  "cord": 8.0,  "ua_f": -6.0,  "fa_f": -12.0, "ua_b": 6.0,   "fa_b": -12.0, "th_f": 6.0,   "sh_f": 26.0, "th_b": -4.0,  "sh_b": 10.0, "by": -5.0},
]

# 四段式空中轻功姿态（消除僵硬人字站立感）
const JUMP_RISE_POSE := {"torso": 13.0, "head": -8.0, "ear": 18.0,  "cord": 24.0,  "ua_f": -76.0,  "fa_f": -64.0, "ua_b": 48.0,  "fa_b": -28.0, "th_f": -58.0, "sh_f": 70.0, "th_b": 28.0, "sh_b": 28.0, "by": -6.0}
const JUMP_APEX_POSE := {"torso": 3.0,  "head": -2.0, "ear": 10.0,  "cord": 14.0,  "ua_f": -46.0,  "fa_f": -38.0, "ua_b": 26.0,  "fa_b": -24.0, "th_f": -36.0, "sh_f": 44.0, "th_b": 18.0, "sh_b": 34.0, "by": -4.0}
const JUMP_FALL_POSE := {"torso": -2.0, "head": 3.0,  "ear": -14.0, "cord": -20.0, "ua_f": -110.0, "fa_f": -24.0, "ua_b": -84.0, "fa_b": -32.0, "th_f": -26.0, "sh_f": 22.0, "th_b": 12.0, "sh_b": 20.0, "by": -2.0}
const JUMP_LAND_POSE := {"torso": 9.0,  "head": -6.0, "ear": -6.0,  "cord": 8.0,   "ua_f": -28.0,  "fa_f": -42.0, "ua_b": 20.0,  "fa_b": -36.0, "th_f": -32.0, "sh_f": 54.0, "th_b": 24.0, "sh_b": 46.0, "by": 12.0}

const GUARD_POSE := {"torso": 8.0, "head": -6.0, "ear": -10.0, "cord": 4.0, "ua_f": -68.0, "fa_f": -76.0, "ua_b": -46.0, "fa_b": -78.0, "th_f": -22.0, "sh_f": 22.0, "th_b": 22.0, "sh_b": 10.0, "by": 6.0}
const VICTORY_KEYS := [
	{"dur": 0.12, "expr": "",      "pose": {"torso": 10.0, "head": -6.0, "ear": 4.0,  "cord": 4.0,  "ua_f": 18.0,   "fa_f": -32.0, "ua_b": 12.0,  "fa_b": -24.0, "th_f": -20.0, "sh_f": 34.0, "th_b": 12.0, "sh_b": 20.0, "by": 10.0}},
	{"dur": 0.42, "expr": "shout", "pose": {"torso": -6.0, "head": -6.0, "ear": 14.0, "cord": 16.0, "ua_f": -142.0, "fa_f": -18.0, "ua_b": 28.0,  "fa_b": -40.0, "th_f": -24.0, "sh_f": 48.0, "th_b": 20.0, "sh_b": 22.0, "by": -32.0}},
	{"dur": 0.30, "expr": "",      "pose": {"torso": 2.0,  "head": -2.0, "ear": 4.0,  "cord": 4.0,  "ua_f": -12.0,  "fa_f": -28.0, "ua_b": 10.0,  "fa_b": -18.0, "th_f": -6.0,  "sh_f": 4.0,  "th_b": 8.0,  "sh_b": 2.0,  "by": 0.0}},
]

## 运行状态
var skin := "classic"
var awakened := false
var use_front_view := false
var current_state: StringName = &"run"
var fallback_state: StringName = &"run"
var flip_h := false
var debug_draw := false
var loop_state := true
var scripted_mode: bool = false

var _meta: Dictionary = {}
var _base_scale := 0.44
var _joints: Dictionary = {}
var _ready_ok := false
var _manual_frame := false
var _elapsed := 0.0
var _state_t := 0.0
var _frame_idx := 0
var _action_uid := 0
var _cancel_open := false
var _emitted_hits: Dictionary = {}
var _emitted_vfx: Dictionary = {}
var _buffered_state: StringName = &""
var _buffered_ttl := 0.0
var _flash_t := 0.0
var _flash_dur := 0.16
var _flash_col := Color.WHITE
var _last_event := ""
var _accent := Color(0.133, 0.773, 0.369)
var _accent2 := Color(0.369, 0.918, 0.831)
var _squash := Vector2.ONE
var _target_squash := Vector2.ONE
var _cur_pose: Dictionary = {}
var _air_phase: String = "rise"
var _air_vy: float = 0.0
var _land_pose_t: float = 0.0

# 节点层级
var _shadow: Sprite2D
var _afterimage_pool: Array[Sprite2D] = []
var _afterimage_cursor := 0
var _afterimage_timer := 0.0
var _vfx_pool: Array[Sprite2D] = []
var _vfx_cursor := 0
var _body_root: Node2D
var _rim_mat: ShaderMaterial = null
var _kf_sprite: Sprite2D
var _add_mat: CanvasItemMaterial

# 12 张逐帧原画 + 4 张赛璐珞打击 VFX 字典
var _kf_tex: Dictionary = {}
var _vfx_tex: Dictionary = {}
var _keyframe_timelines: Dictionary = {}

# 骨骼节点（Side / Front）
var _side_root: Node2D
var _s_hip: Node2D
var _s_torso: Sprite2D
var _s_cord: Sprite2D
var _s_neck: Node2D
var _s_head: Sprite2D
var _s_expr_blink: Sprite2D
var _s_expr_shout: Sprite2D
var _s_expr_hurt: Sprite2D
var _s_ear: Sprite2D
var _s_sh_b: Node2D
var _s_ua_b: Sprite2D
var _s_el_b: Node2D
var _s_fa_b: Sprite2D
var _s_sh_f: Node2D
var _s_ua_f: Sprite2D
var _s_el_f: Node2D
var _s_fa_f: Sprite2D
var _s_th_b: Sprite2D
var _s_kn_b: Node2D
var _s_shn_b: Sprite2D
var _s_th_f: Sprite2D
var _s_kn_f: Node2D
var _s_shn_f: Sprite2D
var _tex_head_black: Texture2D
var _tex_head_white: Texture2D

var _front_root: Node2D
var _f_body: Sprite2D
var _f_head: Sprite2D
var _f_ear_l: Sprite2D
var _f_ear_r: Sprite2D
var _tex_f_head_black: Texture2D
var _tex_f_head_white: Texture2D
var _tex_f_body_classic: Texture2D
var _tex_f_body_dragon: Texture2D


static func is_available() -> bool:
	return (
		ResourceLoader.exists(ASSET_ROOT + "/rig_side/rig_meta.json")
		or FileAccess.file_exists(ASSET_ROOT + "/rig_side/rig_meta.json")
	)


func _ready() -> void:
	_load_meta_and_build()


func _load_tex(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path)
	if FileAccess.file_exists(path):
		var img := Image.load_from_file(ProjectSettings.globalize_path(path))
		if img != null:
			return ImageTexture.create_from_image(img)
	return null


func _load_meta_and_build() -> void:
	var meta_path := ASSET_ROOT + "/rig_side/rig_meta.json"
	if not FileAccess.file_exists(meta_path):
		push_warning("CharacterRigV2: missing %s" % meta_path)
		return
	var f := FileAccess.open(meta_path, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	_meta = parsed
	_base_scale = float(_meta.get("scale_to_512", 0.441))
	_joints = _meta.get("joints_rel_hip", {})

	_add_mat = CanvasItemMaterial.new()
	_add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	# 1. 地面阴影（独立于 BodyRoot shader）
	_shadow = Sprite2D.new()
	_shadow.texture = _make_shadow_tex()
	_shadow.modulate = Color(0.05, 0.09, 0.14, 0.44)
	_shadow.position = Vector2(0, 2)
	add_child(_shadow)

	# 2. 世界坐标快照残影池（6 个复用节点）
	var pool_root := Node2D.new()
	pool_root.name = "AfterimagePool"
	add_child(pool_root)
	for i in POOL_SIZE:
		var g := Sprite2D.new()
		g.visible = false
		g.set_meta("life", 0.0)
		g.set_meta("max_life", 0.24)
		g.top_level = true
		pool_root.add_child(g)
		_afterimage_pool.append(g)

	# 3. BodyRoot（唯一挂 hero_rim.gdshader 的层级）
	_body_root = Node2D.new()
	_body_root.name = "BodyRoot"
	add_child(_body_root)
	if ResourceLoader.exists("res://assets/shaders/hero_rim.gdshader"):
		_rim_mat = ShaderMaterial.new()
		_rim_mat.shader = load("res://assets/shaders/hero_rim.gdshader")
		_rim_mat.set_shader_parameter("u_flash", 0.0)
		_rim_mat.set_shader_parameter("u_rim_strength", 0.20)
		_rim_mat.set_shader_parameter("u_rim_color", _accent2)
		_body_root.material = _rim_mat

	# 4. 电影 2 逐帧原画显示节点（foot_y=476 / 512 对齐到本地原点 (0,0)）
	_kf_sprite = Sprite2D.new()
	_kf_sprite.name = "SakugaSprite"
	_kf_sprite.visible = false
	_kf_sprite.centered = false
	_kf_sprite.offset = Vector2(-256.0, -476.0)
	_kf_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_body_root.add_child(_kf_sprite)

	# 5. 加载 12 张夸张逐帧 + 4 张赛璐珞打击 VFX 并构建非均匀时间轴
	_load_sakuga_assets()
	_build_side_rig()
	_build_front_rig()

	# 6. 多层加色打击 VFX 对象池（置于最前，不受 BodyRoot 闪白污染）
	var vfx_root := Node2D.new()
	vfx_root.name = "VfxLayer"
	add_child(vfx_root)
	for i in VFX_POOL_SIZE:
		var vs := Sprite2D.new()
		vs.visible = false
		vs.material = _add_mat
		vs.set_meta("life", 0.0)
		vs.set_meta("max_life", 0.28)
		vs.set_meta("scale0", 0.4)
		vs.set_meta("scale1", 1.15)
		vs.set_meta("rot_spd", 0.0)
		vfx_root.add_child(vs)
		_vfx_pool.append(vs)

	_apply_view_mode()
	_ready_ok = true
	play_state(current_state, loop_state, true)


func _load_sakuga_assets() -> void:
	for nm in [
		"run_00", "run_01", "run_02", "run_03",
		"a1_prep", "a1_punch_hit", "a2_kick_hit", "a2_land_skid",
		"hurt_recoil", "down_skid", "ult_seal", "ult_awaken_blast",
	]:
		var tex := _load_tex("%s/keyframes/%s.png" % [ASSET_ROOT, nm])
		if tex != null:
			_kf_tex[nm] = tex

	for vn in ["vfx_punch_star", "vfx_kick_slash", "vfx_domain_shatter", "vfx_ult_vortex"]:
		var vtex := _load_tex("%s/vfx/%s.png" % [ASSET_ROOT, vn])
		if vtex != null:
			_vfx_tex[vn] = vtex

	# 方案 C 非均匀逐帧时间轴（严格区分 预备 -> 爆发 -> 命中顿帧 -> 随动/取消 -> 收势）
	if _kf_tex.has("run_00") and _kf_tex.has("run_01") and _kf_tex.has("run_03"):
		_keyframe_timelines[&"run"] = [
			{"tex": _kf_tex["run_00"], "dur": 0.085, "dx": 0.0, "dy": 0.0,  "sq": Vector2(1.04, 0.96), "rot": 0.0},
			{"tex": _kf_tex["run_01"], "dur": 0.070, "dx": 0.0, "dy": 5.0,  "sq": Vector2(1.08, 0.92), "rot": 2.0},
			{"tex": _kf_tex["run_03"], "dur": 0.090, "dx": 0.0, "dy": -12.0,"sq": Vector2(0.95, 1.07), "rot": -2.0},
			{"tex": _kf_tex.get("run_02", _kf_tex["run_00"]), "dur": 0.080, "dx": 0.0, "dy": 2.0, "sq": Vector2(1.05, 0.95), "rot": 1.0},
		]
		_keyframe_timelines[&"dash"] = [
			{"tex": _kf_tex["run_00"], "dur": 0.055, "dx": 6.0, "dy": 0.0,   "sq": Vector2(1.12, 0.90), "rot": 4.0, "ghost": true},
			{"tex": _kf_tex["run_03"], "dur": 0.060, "dx": 12.0,"dy": -16.0, "sq": Vector2(1.08, 0.94), "rot": 3.0, "ghost": true},
			{"tex": _kf_tex["run_01"], "dur": 0.050, "dx": 4.0, "dy": 4.0,   "sq": Vector2(1.14, 0.88), "rot": 5.0, "ghost": true},
		]

	if _kf_tex.has("a1_prep") and _kf_tex.has("a1_punch_hit"):
		_keyframe_timelines[&"attack_01"] = [
			{"tex": _kf_tex["a1_prep"],      "dur": 0.11, "dx": -14.0, "dy": 6.0, "sq": Vector2(1.14, 0.86), "rot": -3.0},
			{"tex": _kf_tex["a1_punch_hit"], "dur": 0.10, "dx": 28.0,  "dy": 0.0, "sq": Vector2(1.18, 0.90), "rot": 4.0, "ghost": true, "hit": 0, "weight": 0.36, "fin": false, "hitstop": 0.050, "vfx": "vfx_punch_star", "vpos": Vector2(128, -140), "vs0": 0.30, "vs1": 0.88},
			{"tex": _kf_tex.get("a2_land_skid", _kf_tex["a1_prep"]), "dur": 0.10, "dx": 10.0, "dy": 4.0, "sq": Vector2(1.08, 0.94), "rot": 1.0, "cancel": true},
			{"tex": _kf_tex.get("run_01", _kf_tex["a1_prep"]),       "dur": 0.11, "dx": 0.0,  "dy": 0.0, "sq": Vector2.ONE, "rot": 0.0, "cancel": true},
		]

	if _kf_tex.has("a2_kick_hit") and _kf_tex.has("a2_land_skid"):
		_keyframe_timelines[&"attack_02"] = [
			{"tex": _kf_tex.get("a1_prep", _kf_tex["a2_land_skid"]), "dur": 0.10, "dx": -12.0, "dy": 10.0, "sq": Vector2(1.16, 0.84), "rot": -4.0},
			{"tex": _kf_tex.get("run_03", _kf_tex["a2_kick_hit"]),   "dur": 0.06, "dx": 10.0,  "dy": -26.0,"sq": Vector2(0.92, 1.12), "rot": -5.0, "ghost": true},
			{"tex": _kf_tex["a2_kick_hit"],  "dur": 0.14, "dx": 32.0, "dy": -36.0, "sq": Vector2(1.16, 0.92), "rot": -2.0, "ghost": true, "hit": 1, "weight": 0.64, "fin": true, "hitstop": 0.072, "vfx": "vfx_kick_slash", "vpos": Vector2(138, -172), "vs0": 0.35, "vs1": 1.05, "vfx2": "vfx_domain_shatter", "vpos2": Vector2(150, -162)},
			{"tex": _kf_tex["a2_land_skid"], "dur": 0.16, "dx": 8.0,  "dy": 6.0,   "sq": Vector2(1.14, 0.88), "rot": 3.0, "cancel": true},
		]
		_keyframe_timelines[&"combo"] = _keyframe_timelines[&"attack_02"]

	if _kf_tex.has("hurt_recoil") and _kf_tex.has("down_skid"):
		_keyframe_timelines[&"hurt"] = [
			{"tex": _kf_tex["hurt_recoil"], "dur": 0.20, "dx": -22.0, "dy": -12.0, "sq": Vector2(0.88, 1.14), "rot": -8.0, "ghost": true, "vfx": "vfx_punch_star", "vpos": Vector2(12, -135), "vs0": 0.25, "vs1": 0.68},
			{"tex": _kf_tex["down_skid"],   "dur": 0.16, "dx": -12.0, "dy": 4.0,   "sq": Vector2(1.12, 0.88), "rot": -3.0},
		]
		_keyframe_timelines[&"down"] = [
			{"tex": _kf_tex["hurt_recoil"], "dur": 0.14, "dx": -18.0, "dy": -6.0, "sq": Vector2(0.90, 1.10), "rot": -12.0},
			{"tex": _kf_tex["down_skid"],   "dur": 0.64, "dx": -8.0,  "dy": 2.0,  "sq": Vector2(1.06, 0.94), "rot": 0.0},
		]

	if _kf_tex.has("ult_seal"):
		_keyframe_timelines[&"seal"] = [
			{"tex": _kf_tex["ult_seal"], "dur": 0.42, "dx": 0.0, "dy": -14.0, "sq": Vector2(1.04, 1.04), "rot": 0.0, "vfx": "vfx_domain_shatter", "vpos": Vector2(0, -145), "vs0": 0.28, "vs1": 0.95},
		]
		_keyframe_timelines[&"skill"] = _keyframe_timelines[&"seal"]

	if _kf_tex.has("ult_seal") and _kf_tex.has("ult_awaken_blast"):
		_keyframe_timelines[&"ultimate"] = [
			{"tex": _kf_tex["ult_seal"],         "dur": 0.46, "dx": 0.0,  "dy": -18.0, "sq": Vector2(1.02, 1.06), "rot": 0.0, "vfx": "vfx_domain_shatter", "vpos": Vector2(0, -150), "vs0": 0.30, "vs1": 1.15},
			{"tex": _kf_tex.get("a2_kick_hit", _kf_tex["ult_seal"]), "dur": 0.20, "dx": 22.0, "dy": -30.0, "sq": Vector2(1.12, 0.92), "rot": -3.0, "ghost": true, "vfx": "vfx_kick_slash", "vpos": Vector2(142, -165), "vs0": 0.40, "vs1": 1.25},
			{"tex": _kf_tex["ult_awaken_blast"], "dur": 0.54, "dx": 30.0, "dy": -14.0, "sq": Vector2(1.16, 0.96), "rot": 2.0, "ghost": true, "hit": 2, "weight": 1.0, "fin": true, "hitstop": 0.110, "vfx": "vfx_ult_vortex", "vpos": Vector2(165, -148), "vs0": 0.42, "vs1": 1.48, "vfx2": "vfx_punch_star", "vpos2": Vector2(168, -148)},
		]


func _make_part_sprite(dir: String, info: Dictionary) -> Sprite2D:
	var sp := Sprite2D.new()
	var path := "%s/%s/%s" % [ASSET_ROOT, dir, str(info["file"])]
	sp.texture = _load_tex(path)
	sp.centered = false
	var piv: Array = info["pivot"]
	sp.offset = Vector2(-float(piv[0]), -float(piv[1]))
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	return sp


func _build_side_rig() -> void:
	var p: Dictionary = _meta["parts"]
	_side_root = Node2D.new()
	_side_root.name = "SideRig"
	_side_root.scale = Vector2(_base_scale, _base_scale)
	_body_root.add_child(_side_root)

	_s_hip = Node2D.new()
	_s_hip.position = Vector2(0, -float(_joints["foot_ground_rel_hip"][1]))
	_side_root.add_child(_s_hip)

	var sh_rel: Array = _joints["shoulder"]
	var el_rel: Array = _joints["elbow_rel_shoulder"]
	var kn_rel: Array = _joints["knee_rel_hip"]
	var nk_rel: Array = _joints["neck"]
	var ear_rel: Array = _joints["ear_rel_neck"]
	var cord_rel: Array = _joints["drawstring_rel_hip"]

	_s_sh_b = Node2D.new(); _s_sh_b.position = Vector2(sh_rel[0], sh_rel[1]); _s_hip.add_child(_s_sh_b)
	_s_ua_b = _make_part_sprite("rig_side", p["upper_arm_b"]); _s_sh_b.add_child(_s_ua_b)
	_s_el_b = Node2D.new(); _s_el_b.position = Vector2(el_rel[0], el_rel[1]); _s_ua_b.add_child(_s_el_b)
	_s_fa_b = _make_part_sprite("rig_side", p["forearm_b"]); _s_el_b.add_child(_s_fa_b)

	_s_th_b = _make_part_sprite("rig_side", p["thigh_b"]); _s_hip.add_child(_s_th_b)
	_s_kn_b = Node2D.new(); _s_kn_b.position = Vector2(kn_rel[0], kn_rel[1]); _s_th_b.add_child(_s_kn_b)
	_s_shn_b = _make_part_sprite("rig_side", p["shin_b"]); _s_kn_b.add_child(_s_shn_b)

	_s_th_f = _make_part_sprite("rig_side", p["thigh_f"]); _s_hip.add_child(_s_th_f)
	_s_kn_f = Node2D.new(); _s_kn_f.position = Vector2(kn_rel[0], kn_rel[1]); _s_th_f.add_child(_s_kn_f)
	_s_shn_f = _make_part_sprite("rig_side", p["shin_f"]); _s_kn_f.add_child(_s_shn_f)

	_s_torso = _make_part_sprite("rig_side", p["torso"]); _s_hip.add_child(_s_torso)
	_s_cord = _make_part_sprite("rig_side", p["drawstring"]); _s_cord.position = Vector2(cord_rel[0], cord_rel[1]); _s_torso.add_child(_s_cord)

	_s_neck = Node2D.new(); _s_neck.position = Vector2(nk_rel[0], nk_rel[1]); _s_torso.add_child(_s_neck)
	_s_head = _make_part_sprite("rig_side", p["head"]); _s_neck.add_child(_s_head)
	_tex_head_black = _s_head.texture
	_tex_head_white = _make_part_sprite("rig_side", p["head_white"]).texture
	_s_expr_blink = _make_part_sprite("rig_side", p["expr_blink"]); _s_expr_blink.visible = false; _s_head.add_child(_s_expr_blink)
	_s_expr_shout = _make_part_sprite("rig_side", p["expr_shout"]); _s_expr_shout.visible = false; _s_head.add_child(_s_expr_shout)
	_s_expr_hurt  = _make_part_sprite("rig_side", p["expr_hurt"]);  _s_expr_hurt.visible = false;  _s_head.add_child(_s_expr_hurt)
	_s_ear = _make_part_sprite("rig_side", p["ear"]); _s_ear.position = Vector2(ear_rel[0], ear_rel[1]); _s_head.add_child(_s_ear)

	_s_sh_f = Node2D.new(); _s_sh_f.position = Vector2(sh_rel[0], sh_rel[1]); _s_torso.add_child(_s_sh_f)
	_s_ua_f = _make_part_sprite("rig_side", p["upper_arm_f"]); _s_sh_f.add_child(_s_ua_f)
	_s_el_f = Node2D.new(); _s_el_f.position = Vector2(el_rel[0], el_rel[1]); _s_ua_f.add_child(_s_el_f)
	_s_fa_f = _make_part_sprite("rig_side", p["forearm_f"]); _s_el_f.add_child(_s_fa_f)


func _build_front_rig() -> void:
	var fp: Dictionary = _meta.get("front_parts", {})
	if fp.is_empty():
		return
	_front_root = Node2D.new()
	_front_root.name = "FrontRig"
	_front_root.scale = Vector2(_base_scale, _base_scale)
	_body_root.add_child(_front_root)

	_f_body = _make_part_sprite("rig_front", fp["body"])
	_front_root.add_child(_f_body)
	_tex_f_body_classic = _f_body.texture
	_tex_f_body_dragon = _make_part_sprite("rig_front", fp["body_dragontee"]).texture

	_f_head = _make_part_sprite("rig_front", fp["head"])
	_f_head.position = Vector2(0, -576.0)
	_front_root.add_child(_f_head)
	_tex_f_head_black = _f_head.texture
	_tex_f_head_white = _make_part_sprite("rig_front", fp["head_white"]).texture

	_f_ear_l = _make_part_sprite("rig_front", fp["ear_l"]); _f_ear_l.position = Vector2(-80, -108); _f_head.add_child(_f_ear_l)
	_f_ear_r = _make_part_sprite("rig_front", fp["ear_r"]); _f_ear_r.position = Vector2(80, -108);  _f_head.add_child(_f_ear_r)


func _apply_view_mode() -> void:
	if _side_root != null:
		_side_root.visible = not use_front_view
	if _front_root != null:
		_front_root.visible = use_front_view


func set_front_view(enabled: bool) -> void:
	use_front_view = enabled
	_apply_view_mode()


func set_skin(skin_id: String) -> void:
	skin = skin_id
	if _f_body != null:
		_f_body.texture = _tex_f_body_dragon if skin == "dragontee" else _tex_f_body_classic


func set_awakened(enabled: bool) -> void:
	awakened = enabled
	if _s_head != null:
		_s_head.texture = _tex_head_white if enabled else _tex_head_black
	if _f_head != null:
		_f_head.texture = _tex_f_head_white if enabled else _tex_f_head_black
	if _rim_mat != null:
		_rim_mat.set_shader_parameter("u_rim_color", Color(0.85, 1.0, 0.96) if enabled else _accent2)
		_rim_mat.set_shader_parameter("u_rim_strength", 0.44 if enabled else 0.20)


func register_keyframe_override(state_name: StringName, entries: Array) -> void:
	_keyframe_timelines[state_name] = entries


func trigger_flash(color: Color = Color.WHITE, dur: float = 0.16) -> void:
	_flash_col = color
	_flash_dur = maxf(0.05, dur)
	_flash_t = _flash_dur


func spawn_vfx(vfx_key: String, local_pos: Vector2, scale0: float = 0.35, scale1: float = 1.10, dur: float = 0.28, rot_spd: float = 0.0) -> void:
	if not _vfx_tex.has(vfx_key) or _vfx_pool.is_empty():
		return
	var vs := _vfx_pool[_vfx_cursor]
	_vfx_cursor = (_vfx_cursor + 1) % VFX_POOL_SIZE
	vs.texture = _vfx_tex[vfx_key]
	var lx := -local_pos.x if flip_h else local_pos.x
	vs.position = Vector2(lx, local_pos.y)
	vs.scale = Vector2(scale0 * (-1.0 if flip_h else 1.0), scale0)
	vs.rotation = randf_range(-0.18, 0.18)
	vs.modulate = Color(1, 1, 1, 1)
	vs.set_meta("life", 0.0)
	vs.set_meta("max_life", dur)
	vs.set_meta("scale0", scale0)
	vs.set_meta("scale1", scale1)
	vs.set_meta("rot_spd", rot_spd)
	vs.visible = true


func reset_pools() -> void:
	for g in _afterimage_pool:
		if is_instance_valid(g):
			g.visible = false
			g.set_meta("life", 0.0)
	for vs in _vfx_pool:
		if is_instance_valid(vs):
			vs.visible = false
			vs.set_meta("life", 0.0)


func set_air_phase(phase: String, vy: float = 0.0) -> void:
	_air_vy = vy
	if phase == "land":
		_land_pose_t = 0.10
		_air_phase = "land"
	elif phase == "rise" or phase == "apex" or phase == "fall":
		_air_phase = phase
	else:
		if vy < -90.0:
			_air_phase = "rise"
		elif vy > 90.0:
			_air_phase = "fall"
		else:
			_air_phase = "apex"


func get_cur_pose() -> Dictionary:
	return _cur_pose.duplicate()


func play_state(raw_state, is_loop: bool = true, force: bool = false) -> bool:
	var target: StringName = LEGACY_MAP.get(str(raw_state), StringName(str(raw_state)))
	if not STATE_PRIORITY.has(target):
		target = fallback_state
	var cur_p := int(STATE_PRIORITY.get(current_state, 0))
	var nxt_p := int(STATE_PRIORITY.get(target, 0))
	var can_cancel_air: bool = (current_state == &"jump" or current_state == &"fall") and (target == &"idle" or target == &"walk" or target == &"run" or target == &"dash")
	if not force and target != current_state and nxt_p < cur_p and not _cancel_open and not can_cancel_air:
		_buffered_state = target
		_buffered_ttl = INPUT_BUFFER_TTL
		return false
	var prev := current_state
	if prev != target and cur_p >= 30:
		action_finished.emit(prev, true)
	current_state = target
	loop_state = is_loop
	_manual_frame = false
	_state_t = 0.0
	_frame_idx = 0
	_cancel_open = (target == &"jump" or target == &"fall")
	_action_uid += 1
	_emitted_hits.clear()
	_emitted_vfx.clear()
	state_changed.emit(prev, current_state)
	_last_event = "state->%s" % String(current_state)
	if current_state == &"attack_01" or current_state == &"attack_02" or current_state == &"dash":
		_squash = Vector2(1.16, 0.86)
	elif current_state == &"hurt":
		_squash = Vector2(0.86, 1.16)
	return true


func set_pose_frame(raw_state: String, frame_idx: int) -> void:
	var target: StringName = LEGACY_MAP.get(raw_state, &"run")
	if not STATE_PRIORITY.has(target):
		target = fallback_state
	var prev := current_state
	current_state = target
	loop_state = false
	_manual_frame = true
	var keys: Array = _keyframe_timelines.get(target, [])
	if not keys.is_empty():
		_frame_idx = clampi(frame_idx, 0, keys.size() - 1)
		var acc := 0.0
		for i in _frame_idx:
			acc += float(keys[i]["dur"])
		_state_t = acc
	else:
		_frame_idx = maxi(0, frame_idx)
		_state_t = 0.0
	_cancel_open = true
	_action_uid += 1
	_emitted_hits.clear()
	_emitted_vfx.clear()
	if prev != current_state:
		state_changed.emit(prev, current_state)
	_last_event = "pose %s#%d" % [String(current_state), _frame_idx]
	_squash = Vector2(1.14, 0.89)


func _process(delta: float) -> void:
	if not _ready_ok:
		return
	# 顿帧期间同步冻结主体、残影池、闪白与 VFX 池，恢复后同步续播
	if HitstopController.is_frozen():
		return

	if _flash_t > 0.0:
		_flash_t = maxf(0.0, _flash_t - delta)
		if _rim_mat != null:
			_rim_mat.set_shader_parameter("u_flash", _flash_t / _flash_dur)
			_rim_mat.set_shader_parameter("u_flash_color", _flash_col)
	elif _rim_mat != null:
		_rim_mat.set_shader_parameter("u_flash", 0.0)

	for g in _afterimage_pool:
		if not g.visible:
			continue
		var life := float(g.get_meta("life")) + delta
		var ml := float(g.get_meta("max_life"))
		g.set_meta("life", life)
		if life >= ml:
			g.visible = false
		else:
			g.modulate.a = 0.45 * (1.0 - life / ml)

	for vs in _vfx_pool:
		if not vs.visible:
			continue
		var vlife := float(vs.get_meta("life")) + delta
		var vml := float(vs.get_meta("max_life"))
		vs.set_meta("life", vlife)
		if vlife >= vml:
			vs.visible = false
		else:
			var t := vlife / vml
			var ease_out := 1.0 - pow(1.0 - t, 3.0)
			var sc := lerpf(float(vs.get_meta("scale0")), float(vs.get_meta("scale1")), ease_out)
			vs.scale = Vector2(sc * (-1.0 if flip_h else 1.0), sc)
			vs.rotation += float(vs.get_meta("rot_spd")) * delta
			vs.modulate.a = clampf((1.0 - t) * 1.45, 0.0, 1.0)

	_elapsed += delta
	if not _manual_frame:
		_state_t += delta
	_squash = _squash.lerp(_target_squash, minf(1.0, delta * 14.0))

	if _buffered_ttl > 0.0:
		_buffered_ttl -= delta
		if _buffered_ttl <= 0.0:
			_buffered_state = &""

	# 3. 方案 C 核心：高燃战斗动作优先走电影 2 逐帧原画时间轴！
	if not use_front_view and _keyframe_timelines.has(current_state):
		_update_sakuga_timeline(delta)
		if debug_draw:
			queue_redraw()
		return

	# 4. 正面大厅待机 / 皮肤 / 白发觉醒
	_kf_sprite.visible = false
	_apply_view_mode()
	_body_root.scale = Vector2(( -1.0 if flip_h else 1.0 ) * _squash.x, _squash.y)
	_body_root.rotation_degrees = 0.0
	_body_root.position = Vector2.ZERO
	if use_front_view and _front_root != null:
		var br := sin(_elapsed * 2.4)
		_f_body.scale = Vector2(1.0 + br * 0.014, 1.0 - br * 0.016)
		_f_head.position.y = -576.0 + br * 5.0
		_f_head.rotation_degrees = sin(_elapsed * 1.4) * 1.8
		_f_ear_l.rotation_degrees = -3.0 + sin(_elapsed * 3.1) * 5.5
		_f_ear_r.rotation_degrees = 3.0 - sin(_elapsed * 3.1 + 0.4) * 5.5
		if debug_draw:
			queue_redraw()
		return

	# 5. 平滑骨骼插值驱动（Idle / Walk / Guard / Victory）
	_update_smooth_skeleton(delta)
	if debug_draw:
		queue_redraw()


func _update_sakuga_timeline(delta: float) -> void:
	var keys: Array = _keyframe_timelines[current_state]
	var total := 0.0
	for k in keys:
		total += float(k["dur"])
	var idx := clampi(_frame_idx, 0, keys.size() - 1)
	if not _manual_frame:
		var t_use := fmod(_state_t, total) if (loop_state and total > 0.0) else minf(_state_t, total)
		var acc := 0.0
		idx = keys.size() - 1
		for i in keys.size():
			acc += float(keys[i]["dur"])
			if t_use < acc:
				idx = i
				break
	var entry: Dictionary = keys[idx]
	var changed := (idx != _frame_idx)
	_frame_idx = idx
	_cancel_open = _manual_frame or bool(entry.get("cancel", false))

	_side_root.visible = false
	if _front_root != null:
		_front_root.visible = false
	_kf_sprite.visible = true
	_kf_sprite.texture = entry["tex"]

	# 逐帧挤压拉伸 + 微妙起伏（告别死板切图！）
	_target_squash = entry.get("sq", Vector2.ONE)
	var dir_s := -1.0 if flip_h else 1.0
	var dx := float(entry.get("dx", 0.0)) * dir_s
	var dy := float(entry.get("dy", 0.0))
	if current_state == &"run":
		dy += sin(_elapsed * 18.0) * 3.0
	_body_root.position = _body_root.position.lerp(Vector2(dx, dy), minf(1.0, delta * 24.0))
	_body_root.scale = Vector2(dir_s * _squash.x, _squash.y)
	_body_root.rotation_degrees = lerpf(_body_root.rotation_degrees, float(entry.get("rot", 0.0)) * dir_s, minf(1.0, delta * 22.0))

	# 地面阴影随离地高度缩放
	var lift := maxf(0.0, -dy)
	var sh_sc := maxf(0.42, 1.0 - lift / 140.0)
	_shadow.scale = Vector2(sh_sc, sh_sc)
	_shadow.modulate.a = 0.44 * sh_sc

	# 残影快照
	if (changed and bool(entry.get("ghost", false))) or (current_state == &"dash" and _afterimage_timer > 0.055):
		_afterimage_timer = 0.0
		_spawn_afterimage(entry["tex"])
	_afterimage_timer += delta

	# 幂等打击事件 + 赛璐珞多层 VFX + 真实顿帧
	if entry.has("hit"):
		var hidx := int(entry["hit"])
		var eid := "%d:%s:%d" % [_action_uid, String(current_state), hidx]
		if not _emitted_hits.has(eid):
			_emitted_hits[eid] = true
			if entry.has("hitstop") and not scripted_mode:
				HitstopController.trigger(float(entry["hitstop"]), 1.0)
			trigger_flash(Color(1.0, 0.98, 0.86), 0.10)
			hit_frame.emit(current_state, hidx, float(entry.get("weight", 1.0)), bool(entry.get("fin", false)))
			_last_event = "HIT %s#%d" % [String(current_state), hidx]
	if entry.has("vfx") and not scripted_mode:
		var vid := "%d:%s:vfx:%d" % [_action_uid, String(current_state), idx]
		if not _emitted_vfx.has(vid):
			_emitted_vfx[vid] = true
			spawn_vfx(str(entry["vfx"]), entry.get("vpos", Vector2(120, -140)), float(entry.get("vs0", 0.32)), float(entry.get("vs1", 1.05)), 0.28, 1.2 if str(entry["vfx"]) == "vfx_ult_vortex" else 0.0)
			if entry.has("vfx2"):
				spawn_vfx(str(entry["vfx2"]), entry.get("vpos2", Vector2(130, -145)), 0.28, 0.98, 0.34, -0.8)

	if not _manual_frame:
		if _cancel_open and _buffered_state != &"":
			var nxt := _buffered_state
			_buffered_state = &""
			_buffered_ttl = 0.0
			play_state(nxt, false, true)
			return
		if not loop_state and _state_t >= total:
			var fin := current_state
			action_finished.emit(fin, false)
			play_state(fallback_state, true, true)


func _update_smooth_skeleton(delta: float) -> void:
	if _land_pose_t > 0.0:
		_land_pose_t = maxf(0.0, _land_pose_t - delta)
	var target: Dictionary = {}
	var expr := ""
	var use_angle_lerp := false
	match current_state:
		&"idle":
			var b := sin(_elapsed * 2.5)
			expr = "blink" if fmod(_elapsed, 3.4) > 3.24 else ""
			target = {"torso": 2.0 + b * 2.2, "head": -2.0 - b * 2.0, "ear": b * 7.5, "cord": sin(_elapsed * 2.5 - 0.5) * 7.0, "ua_f": -6.0 + b * 4.0, "fa_f": -16.0, "ua_b": 6.0 - b * 4.0, "fa_b": -10.0, "th_f": -6.0, "sh_f": 4.0, "th_b": 8.0, "sh_b": 2.0, "by": b * 3.0}
		&"walk":
			var phase := fmod(_state_t / 0.16, float(WALK_POSES.size()))
			var i0 := int(phase)
			var i1 := (i0 + 1) % WALK_POSES.size()
			var frac := phase - float(i0)
			var sm := frac * frac * (3.0 - 2.0 * frac) # smoothstep 丝滑过渡！
			for k in WALK_POSES[i0]:
				target[k] = lerpf(float(WALK_POSES[i0][k]), float(WALK_POSES[i1][k]), sm)
		&"jump", &"fall":
			use_angle_lerp = true
			if _land_pose_t > 0.0:
				target = JUMP_LAND_POSE
			elif _air_phase == "rise" or _air_vy < -90.0:
				target = JUMP_RISE_POSE
			elif _air_phase == "fall" or _air_vy > 90.0:
				target = JUMP_FALL_POSE
			else:
				target = JUMP_APEX_POSE
			# 细微风动抖振，保持空中活态
			var air_sway: float = sin(_elapsed * 11.0)
			var dyn_target: Dictionary = target.duplicate()
			dyn_target["ear"] = float(target["ear"]) + air_sway * 4.5
			dyn_target["cord"] = float(target["cord"]) + air_sway * 6.0
			target = dyn_target
		&"guard":
			target = GUARD_POSE
		&"victory":
			var total := 0.84
			var acc := 0.0
			var e: Dictionary = VICTORY_KEYS[-1]
			for k in VICTORY_KEYS:
				acc += float(k["dur"])
				if _state_t < acc:
					e = k; break
			target = e["pose"]; expr = str(e.get("expr", ""))
			if not loop_state and _state_t >= total:
				action_finished.emit(&"victory", false)
				play_state(fallback_state, true, true)
		_:
			target = WALK_POSES[0]

	# 平滑阻尼追踪目标姿态（空中关节用 lerp_angle 消除僵硬跳变！）
	var alpha := minf(1.0, delta * (18.0 if use_angle_lerp else 15.0))
	for k in target:
		var ks: String = String(k)
		var cur_v: float = float(_cur_pose.get(k, target[k]))
		var tgt_v: float = float(target[k])
		if use_angle_lerp and ks != "by" and ks != "bx":
			_cur_pose[k] = rad_to_deg(lerp_angle(deg_to_rad(cur_v), deg_to_rad(tgt_v), alpha))
		else:
			_cur_pose[k] = lerpf(cur_v, tgt_v, alpha)
	_apply_side_pose(_cur_pose, expr)


func _apply_side_pose(p: Dictionary, expr: String) -> void:
	var base_hip_y := -float(_joints["foot_ground_rel_hip"][1])
	var by := float(p.get("by", 0.0))
	var bx := float(p.get("bx", 0.0))
	_s_hip.position = Vector2(bx / maxf(0.01, _base_scale), base_hip_y + by / maxf(0.01, _base_scale))
	_s_torso.rotation_degrees = float(p.get("torso", 0.0))
	_s_cord.rotation_degrees = float(p.get("cord", 0.0))
	_s_neck.rotation_degrees = float(p.get("head", 0.0))
	_s_ear.rotation_degrees = float(p.get("ear", 0.0))
	_s_sh_f.rotation_degrees = float(p.get("ua_f", 0.0))
	_s_el_f.rotation_degrees = float(p.get("fa_f", 0.0))
	_s_sh_b.rotation_degrees = float(p.get("ua_b", 0.0))
	_s_el_b.rotation_degrees = float(p.get("fa_b", 0.0))
	_s_th_f.rotation_degrees = float(p.get("th_f", 0.0))
	_s_kn_f.rotation_degrees = float(p.get("sh_f", 0.0))
	_s_th_b.rotation_degrees = float(p.get("th_b", 0.0))
	_s_kn_b.rotation_degrees = float(p.get("sh_b", 0.0))
	_s_expr_blink.visible = (expr == "blink")
	_s_expr_shout.visible = (expr == "shout")
	_s_expr_hurt.visible = (expr == "hurt")
	var lift := maxf(0.0, -by)
	var sh_sc := maxf(0.45, 1.0 - lift / 150.0)
	_shadow.scale = Vector2(sh_sc, sh_sc)
	_shadow.modulate.a = 0.44 * sh_sc


func _spawn_afterimage(tex: Texture2D) -> void:
	if _afterimage_pool.is_empty() or tex == null:
		return
	var g := _afterimage_pool[_afterimage_cursor]
	_afterimage_cursor = (_afterimage_cursor + 1) % POOL_SIZE
	g.texture = tex
	g.centered = false
	g.offset = Vector2(-256.0, -476.0)
	var ds := -1.0 if flip_h else 1.0
	g.global_position = global_position + _body_root.position * global_scale
	g.scale = Vector2(ds, 1.0) * global_scale
	g.rotation = _body_root.rotation
	g.modulate = Color(_accent2.r, _accent2.g, _accent2.b, 0.45)
	g.set_meta("life", 0.0)
	g.set_meta("max_life", 0.24)
	g.visible = true


func _make_shadow_tex() -> ImageTexture:
	var img := Image.create(128, 32, false, Image.FORMAT_RGBA8)
	for y in 32:
		for x in 128:
			var dx := (float(x) - 64.0) / 60.0
			var dy := (float(y) - 16.0) / 14.0
			var d := dx * dx + dy * dy
			var a := clampf(1.0 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a * a))
	return ImageTexture.create_from_image(img)


func _draw() -> void:
	if not debug_draw:
		return
	var font := ThemeDB.fallback_font
	var msg := "[V3 Sakuga] %s f%d p%d %s%s" % [
		String(current_state),
		_frame_idx,
		int(STATE_PRIORITY.get(current_state, 0)),
		"CXL " if _cancel_open else "",
		_last_event,
	]
	draw_rect(Rect2(-96, -234, 210, 22), Color(0, 0, 0, 0.72))
	draw_string(font, Vector2(-90, -218), msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.5, 1.0, 0.85))
	draw_circle(Vector2.ZERO, 4.0, Color.RED)
