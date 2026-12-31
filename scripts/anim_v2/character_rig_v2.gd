class_name CharacterRigV2
extends Node2D
## 电影2官方造型 · 罗小黑（人形态）混合动画骨骼组件 V2（方案 C：拆件骨骼 + 预留逐帧覆盖）。
## - 解决 A-01：彻底取代已损坏的旧 8 帧光流 run_strip，实现真正双腿交替火影跑。
## - 解决 A-02：统一 512x512 逻辑画布与脚底原点 (0,0)，切招零比例突变。
## - 解决 A-04：接入 HitstopController 真实时间顿帧。
## - 解决 A-05：内置优先级状态机、取消窗口、输入缓冲、非均匀关键帧时长与超时兜底。
## - 解决 A-06：世界坐标快照残影对象池（6 个复用节点），残影不再跟随本体跳动。
## - 解决 A-08：hero_rim.gdshader 仅作用于 BodyRoot，严禁污染地面阴影、光环与残影。
## - 皮肤/觉醒：支持 classic（默认橄榄绿外套）/ dragontee（爆裂龙黑T皮肤）及 white_hair 觉醒形态彩蛋。

signal state_changed(from_state: StringName, to_state: StringName)
signal hit_frame(action_id: StringName, hit_index: int, weight: float, is_finisher: bool)
signal vfx_cue(cue_name: StringName, anchor_pos: Vector2, params: Dictionary)
signal sfx_cue(sfx_name: StringName, pitch: float, volume_db: float)
signal action_finished(action_id: StringName, interrupted: bool)

const ASSET_ROOT := "res://assets/characters_v2/xiaohei_human"
const LOGICAL_HEIGHT := 360.0
const POOL_SIZE := 6
const INPUT_BUFFER_TTL := 0.18

## 状态优先级（数值越大越难被打断）
const STATE_PRIORITY := {
	&"idle": 0,
	&"walk": 10,
	&"run": 15,
	&"dash": 20,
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

## 旧版 HeroAnim 状态名兼容映射
const LEGACY_MAP := {
	"idle": &"idle",
	"idle2": &"idle",
	"walk": &"walk",
	"run": &"run",
	"dash": &"dash",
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

## 非均匀关键帧动作库（时间单位：秒；角度：度，+顺时针=向后/左，-逆时针=向前/右）
const RUN_POSES := [
	{"torso": 30.0, "head": -18.0, "ear": 14.0, "cord": 24.0, "ua_f": 78.0, "fa_f": -10.0, "ua_b": 64.0, "fa_b": -8.0,  "th_f": -40.0, "sh_f": 10.0, "th_b": 42.0, "sh_b": 34.0, "by": -2.0},
	{"torso": 32.0, "head": -20.0, "ear": 18.0, "cord": 28.0, "ua_f": 82.0, "fa_f": -12.0, "ua_b": 68.0, "fa_b": -10.0, "th_f": -18.0, "sh_f": 34.0, "th_b": 28.0, "sh_b": 54.0, "by": 4.0},
	{"torso": 31.0, "head": -19.0, "ear": 12.0, "cord": 22.0, "ua_f": 76.0, "fa_f": -8.0,  "ua_b": 62.0, "fa_b": -6.0,  "th_f": 8.0,   "sh_f": 16.0, "th_b": -34.0,"sh_b": 60.0, "by": -8.0},
	{"torso": 33.0, "head": -21.0, "ear": 20.0, "cord": 30.0, "ua_f": 86.0, "fa_f": -12.0, "ua_b": 72.0, "fa_b": -10.0, "th_f": 46.0,  "sh_f": 30.0, "th_b": -48.0,"sh_b": 22.0, "by": -24.0},
	{"torso": 30.0, "head": -18.0, "ear": 14.0, "cord": 24.0, "ua_f": 66.0, "fa_f": -8.0,  "ua_b": 78.0, "fa_b": -10.0, "th_f": 42.0,  "sh_f": 34.0, "th_b": -40.0,"sh_b": 10.0, "by": -2.0},
	{"torso": 32.0, "head": -20.0, "ear": 18.0, "cord": 28.0, "ua_f": 70.0, "fa_f": -10.0, "ua_b": 82.0, "fa_b": -12.0, "th_f": 28.0,  "sh_f": 54.0, "th_b": -18.0,"sh_b": 34.0, "by": 4.0},
	{"torso": 31.0, "head": -19.0, "ear": 12.0, "cord": 22.0, "ua_f": 64.0, "fa_f": -6.0,  "ua_b": 76.0, "fa_b": -8.0,  "th_f": -34.0, "sh_f": 60.0, "th_b": 8.0,  "sh_b": 16.0, "by": -8.0},
	{"torso": 33.0, "head": -21.0, "ear": 20.0, "cord": 30.0, "ua_f": 74.0, "fa_f": -10.0, "ua_b": 86.0, "fa_b": -12.0, "th_f": -48.0, "sh_f": 22.0, "th_b": 46.0, "sh_b": 30.0, "by": -24.0},
]

const WALK_POSES := [
	{"torso": 4.0, "head": -2.0, "ear": 2.0,  "cord": 4.0,  "ua_f": 20.0,  "fa_f": -18.0, "ua_b": -22.0, "fa_b": -16.0, "th_f": -22.0, "sh_f": 6.0,  "th_b": 22.0,  "sh_b": 12.0, "by": 0.0},
	{"torso": 5.0, "head": -3.0, "ear": 4.0,  "cord": 6.0,  "ua_f": 8.0,   "fa_f": -14.0, "ua_b": -8.0,  "fa_b": -12.0, "th_f": -4.0,  "sh_f": 8.0,  "th_b": 6.0,   "sh_b": 22.0, "by": -4.0},
	{"torso": 4.0, "head": -2.0, "ear": 2.0,  "cord": 4.0,  "ua_f": -20.0, "fa_f": -16.0, "ua_b": 22.0,  "fa_b": -18.0, "th_f": 22.0,  "sh_f": 12.0, "th_b": -22.0, "sh_b": 6.0,  "by": 0.0},
	{"torso": 5.0, "head": -3.0, "ear": 4.0,  "cord": 6.0,  "ua_f": -8.0,  "fa_f": -12.0, "ua_b": 8.0,   "fa_b": -14.0, "th_f": 6.0,   "sh_f": 22.0, "th_b": -4.0,  "sh_b": 8.0,  "by": -4.0},
]

const JUMP_KEYS := [
	{"dur": 0.08, "pose": {"torso": 16.0, "head": -10.0, "ear": -8.0, "cord": 10.0, "ua_f": 34.0, "fa_f": -32.0, "ua_b": 24.0, "fa_b": -26.0, "th_f": -28.0, "sh_f": 50.0, "th_b": -12.0, "sh_b": 38.0, "by": 14.0}},
	{"dur": 0.12, "pose": {"torso": 4.0,  "head": -6.0,  "ear": 14.0, "cord": 18.0, "ua_f": -60.0,"fa_f": -20.0, "ua_b": 38.0, "fa_b": -14.0, "th_f": -18.0, "sh_f": 26.0, "th_b": 24.0,  "sh_b": 14.0, "by": -32.0}},
	{"dur": 0.14, "pose": {"torso": 12.0, "head": -6.0,  "ear": 10.0, "cord": 12.0, "ua_f": 38.0, "fa_f": -20.0, "ua_b": 26.0, "fa_b": -18.0, "th_f": -44.0, "sh_f": 68.0, "th_b": -20.0, "sh_b": 56.0, "by": -52.0}},
	{"dur": 0.14, "pose": {"torso": 8.0,  "head": -4.0,  "ear": -10.0,"cord": -12.0,"ua_f": 56.0, "fa_f": -10.0, "ua_b": 42.0, "fa_b": -10.0, "th_f": -22.0, "sh_f": 18.0, "th_b": 18.0,  "sh_b": 24.0, "by": -20.0}},
	{"dur": 0.14, "pose": {"torso": 14.0, "head": -8.0,  "ear": -4.0, "cord": 4.0,  "ua_f": 20.0, "fa_f": -34.0, "ua_b": 12.0, "fa_b": -24.0, "th_f": -24.0, "sh_f": 40.0, "th_b": 14.0,  "sh_b": 24.0, "by": 8.0}},
]

const ATTACK_01_KEYS := [
	{"dur": 0.10, "expr": "",      "pose": {"torso": -10.0, "head": 8.0,   "ear": -6.0, "cord": -6.0, "ua_f": 58.0,  "fa_f": -72.0, "ua_b": -28.0, "fa_b": -36.0, "th_f": -16.0, "sh_f": 22.0, "th_b": 26.0, "sh_b": 10.0, "by": 8.0, "bx": -10.0}},
	{"dur": 0.04, "expr": "shout", "pose": {"torso": 22.0,  "head": -14.0, "ear": 16.0, "cord": 20.0, "ua_f": -48.0, "fa_f": -34.0, "ua_b": 52.0,  "fa_b": -10.0, "th_f": -42.0, "sh_f": 24.0, "th_b": 38.0, "sh_b": 8.0,  "by": 2.0, "bx": 10.0, "arm_st": 1.08}},
	{"dur": 0.08, "expr": "shout", "pose": {"torso": 28.0,  "head": -18.0, "ear": 20.0, "cord": 28.0, "ua_f": -90.0, "fa_f": -4.0,  "ua_b": 68.0,  "fa_b": -14.0, "th_f": -46.0, "sh_f": 26.0, "th_b": 44.0, "sh_b": 4.0,  "by": 0.0, "bx": 22.0, "arm_st": 1.15}, "hit": 0, "weight": 0.36, "fin": false},
	{"dur": 0.08, "expr": "shout", "pose": {"torso": 20.0,  "head": -12.0, "ear": 10.0, "cord": 16.0, "ua_f": -74.0, "fa_f": -18.0, "ua_b": 42.0,  "fa_b": -8.0,  "th_f": -32.0, "sh_f": 18.0, "th_b": 30.0, "sh_b": 6.0,  "by": 2.0, "bx": 12.0, "arm_st": 1.04}, "cancel": true},
	{"dur": 0.12, "expr": "",      "pose": {"torso": 8.0,   "head": -4.0,  "ear": 2.0,  "cord": 4.0,  "ua_f": -14.0, "fa_f": -28.0, "ua_b": 14.0,  "fa_b": -18.0, "th_f": -14.0, "sh_f": 10.0, "th_b": 14.0, "sh_b": 6.0,  "by": 0.0, "bx": 0.0}, "cancel": true},
]

const ATTACK_02_KEYS := [
	{"dur": 0.10, "expr": "",      "pose": {"torso": 18.0,  "head": -12.0, "ear": -8.0, "cord": 12.0, "ua_f": 38.0,  "fa_f": -45.0, "ua_b": 28.0,  "fa_b": -30.0, "th_f": -34.0, "sh_f": 56.0, "th_b": -16.0,"sh_b": 42.0, "by": 18.0, "bx": -6.0}},
	{"dur": 0.05, "expr": "shout", "pose": {"torso": -8.0,  "head": 4.0,   "ear": 12.0, "cord": 16.0, "ua_f": 56.0,  "fa_f": -14.0, "ua_b": -38.0, "fa_b": -22.0, "th_f": -58.0, "sh_f": 70.0, "th_b": 20.0, "sh_b": 34.0, "by": -28.0,"bx": 8.0}},
	{"dur": 0.10, "expr": "shout", "pose": {"torso": -22.0, "head": 20.0,  "ear": 18.0, "cord": 22.0, "ua_f": 72.0,  "fa_f": -16.0, "ua_b": -46.0, "fa_b": -28.0, "th_f": -92.0, "sh_f": 4.0,  "th_b": 26.0, "sh_b": 70.0, "by": -44.0,"bx": 20.0}, "hit": 1, "weight": 0.64, "fin": true},
	{"dur": 0.13, "expr": "",      "pose": {"torso": -6.0,  "head": 4.0,   "ear": 10.0, "cord": 10.0, "ua_f": 38.0,  "fa_f": -20.0, "ua_b": -18.0, "fa_b": -26.0, "th_f": -44.0, "sh_f": 54.0, "th_b": 16.0, "sh_b": 30.0, "by": -18.0,"bx": 10.0}, "cancel": true},
	{"dur": 0.18, "expr": "",      "pose": {"torso": 12.0,  "head": -8.0,  "ear": -4.0, "cord": 4.0,  "ua_f": 18.0,  "fa_f": -34.0, "ua_b": 10.0,  "fa_b": -26.0, "th_f": -24.0, "sh_f": 38.0, "th_b": 16.0, "sh_b": 24.0, "by": 8.0,  "bx": 0.0}, "cancel": true},
]

const SEAL_KEYS := [
	{"dur": 0.12, "expr": "",      "pose": {"torso": 6.0,  "head": -4.0, "ear": 8.0,  "cord": 6.0,  "ua_f": -46.0, "fa_f": -58.0, "ua_b": -38.0, "fa_b": -58.0, "th_f": -16.0, "sh_f": 20.0, "th_b": 16.0, "sh_b": 8.0,  "by": 6.0}},
	{"dur": 0.18, "expr": "shout", "pose": {"torso": 10.0, "head": -6.0, "ear": 14.0, "cord": 12.0, "ua_f": -68.0, "fa_f": -48.0, "ua_b": -60.0, "fa_b": -48.0, "th_f": -22.0, "sh_f": 24.0, "th_b": 22.0, "sh_b": 10.0, "by": 2.0}},
	{"dur": 0.14, "expr": "",      "pose": {"torso": 4.0,  "head": -2.0, "ear": 4.0,  "cord": 4.0,  "ua_f": -26.0, "fa_f": -34.0, "ua_b": 14.0,  "fa_b": -18.0, "th_f": -10.0, "sh_f": 8.0,  "th_b": 10.0, "sh_b": 4.0,  "by": 0.0}, "cancel": true},
]

const GUARD_KEYS := [
	{"dur": 0.35, "expr": "", "pose": {"torso": 8.0, "head": -6.0, "ear": -10.0, "cord": 4.0, "ua_f": -68.0, "fa_f": -76.0, "ua_b": -46.0, "fa_b": -78.0, "th_f": -22.0, "sh_f": 22.0, "th_b": 22.0, "sh_b": 10.0, "by": 6.0}},
]

const HURT_KEYS := [
	{"dur": 0.06, "expr": "hurt", "pose": {"torso": -18.0, "head": -6.0,  "ear": -14.0, "cord": -12.0, "ua_f": -34.0, "fa_f": -12.0, "ua_b": 28.0, "fa_b": -14.0, "th_f": -12.0, "sh_f": 14.0, "th_b": 18.0, "sh_b": 20.0, "by": -4.0, "bx": -8.0}},
	{"dur": 0.14, "expr": "hurt", "pose": {"torso": -28.0, "head": -12.0, "ear": -18.0, "cord": -18.0, "ua_f": -48.0, "fa_f": -12.0, "ua_b": 38.0, "fa_b": -18.0, "th_f": -16.0, "sh_f": 18.0, "th_b": 24.0, "sh_b": 24.0, "by": -10.0,"bx": -18.0}},
	{"dur": 0.16, "expr": "",     "pose": {"torso": -8.0,  "head": -2.0,  "ear": -4.0,  "cord": -4.0,  "ua_f": -10.0, "fa_f": -18.0, "ua_b": 10.0, "fa_b": -12.0, "th_f": -10.0, "sh_f": 12.0, "th_b": 12.0, "sh_b": 8.0,  "by": 2.0,  "bx": -6.0}},
]

const DOWN_KEYS := [
	{"dur": 0.12, "expr": "hurt", "pose": {"torso": -52.0, "head": -6.0,  "ear": -16.0, "cord": -20.0, "ua_f": -38.0, "fa_f": -8.0,  "ua_b": 42.0,  "fa_b": -12.0, "th_f": -42.0, "sh_f": 22.0, "th_b": -28.0, "sh_b": 28.0, "by": 38.0}},
	{"dur": 0.16, "expr": "hurt", "pose": {"torso": -86.0, "head": 14.0,  "ear": -12.0, "cord": 0.0,   "ua_f": 22.0,  "fa_f": 18.0,  "ua_b": -30.0, "fa_b": -12.0, "th_f": -78.0, "sh_f": 14.0, "th_b": -86.0, "sh_b": 26.0, "by": 90.0}},
	{"dur": 0.48, "expr": "hurt", "pose": {"torso": -86.0, "head": 14.0,  "ear": -10.0, "cord": 0.0,   "ua_f": 22.0,  "fa_f": 18.0,  "ua_b": -30.0, "fa_b": -12.0, "th_f": -78.0, "sh_f": 14.0, "th_b": -86.0, "sh_b": 26.0, "by": 90.0}},
]

const VICTORY_KEYS := [
	{"dur": 0.10, "expr": "",      "pose": {"torso": 10.0,  "head": -6.0,  "ear": 4.0,  "cord": 4.0,  "ua_f": 18.0,   "fa_f": -32.0, "ua_b": 12.0,  "fa_b": -24.0, "th_f": -20.0, "sh_f": 34.0, "th_b": 12.0, "sh_b": 20.0, "by": 10.0}},
	{"dur": 0.36, "expr": "shout", "pose": {"torso": -6.0,  "head": -6.0,  "ear": 12.0, "cord": 16.0, "ua_f": -142.0, "fa_f": -18.0, "ua_b": 28.0,  "fa_b": -40.0, "th_f": -24.0, "sh_f": 48.0, "th_b": 20.0, "sh_b": 22.0, "by": -32.0}},
	{"dur": 0.28, "expr": "",      "pose": {"torso": 2.0,   "head": -2.0,  "ear": 4.0,  "cord": 4.0,  "ua_f": -12.0,  "fa_f": -28.0, "ua_b": 10.0,  "fa_b": -18.0, "th_f": -6.0,  "sh_f": 4.0,  "th_b": 8.0,  "sh_b": 2.0,  "by": 0.0}},
]

# 运行状态
var skin := "classic"          # "classic" | "dragontee"
var awakened := false          # 白发觉醒彩蛋
var use_front_view := false    # UI 大厅用正面四视图，战斗用侧面骨骼
var current_state: StringName = &"run"
var fallback_state: StringName = &"run"
var flip_h := false
var debug_draw := false
var loop_state := true

var _meta: Dictionary = {}
var _base_scale := 0.44
var _joints: Dictionary = {}
var _ready_ok := false
var _elapsed := 0.0
var _state_t := 0.0
var _frame_idx := 0
var _action_uid := 0
var _cancel_open := false
var _emitted_hits: Dictionary = {}
var _buffered_state: StringName = &""
var _buffered_ttl := 0.0
var _flash_t := 0.0
var _flash_dur := 0.16
var _flash_col := Color.WHITE
var _last_event := ""
var _accent := Color(0.133, 0.773, 0.369)
var _accent2 := Color(0.369, 0.918, 0.831)

# 节点层级（BodyRoot 唯一挂 Shader！）
var _shadow: Sprite2D
var _afterimage_pool: Array[Node2D] = []
var _afterimage_cursor := 0
var _afterimage_timer := 0.0
var _body_root: Node2D
var _rim_mat: ShaderMaterial = null
var _keyframe_overrides: Dictionary = {}
var _override_sprite: Sprite2D = null

# Side rig nodes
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

# Front lobby rig nodes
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
	return ResourceLoader.exists(ASSET_ROOT + "/rig_side/rig_meta.json") or FileAccess.file_exists(ASSET_ROOT + "/rig_side/rig_meta.json")


func _ready() -> void:
	_load_meta_and_build()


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

	# 1. Ground shadow（绝不挂 hero_rim shader）
	_shadow = Sprite2D.new()
	_shadow.texture = _make_shadow_tex()
	_shadow.modulate = Color(0.05, 0.09, 0.14, 0.44)
	_shadow.position = Vector2(0, 2)
	add_child(_shadow)

	# 2. 世界坐标快照残影对象池
	var pool_root := Node2D.new()
	pool_root.name = "AfterimagePool"
	add_child(pool_root)
	for i in POOL_SIZE:
		var g := Sprite2D.new()
		g.visible = false
		g.set_meta("life", 0.0)
		g.set_meta("max_life", 0.22)
		g.top_level = true
		pool_root.add_child(g)
		_afterimage_pool.append(g)

	# 3. BodyRoot（唯一挂载 hero_rim.gdshader 的层级）
	_body_root = Node2D.new()
	_body_root.name = "BodyRoot"
	add_child(_body_root)
	if ResourceLoader.exists("res://assets/shaders/hero_rim.gdshader"):
		_rim_mat = ShaderMaterial.new()
		_rim_mat.shader = load("res://assets/shaders/hero_rim.gdshader")
		_rim_mat.set_shader_parameter("u_flash", 0.0)
		_rim_mat.set_shader_parameter("u_rim_strength", 0.22)
		_rim_mat.set_shader_parameter("u_rim_color", _accent2)
		_body_root.material = _rim_mat

	_override_sprite = Sprite2D.new()
	_override_sprite.visible = false
	_override_sprite.offset = Vector2(0, -224) # 512x512 脚底 y=480 对齐 (0,0)
	_body_root.add_child(_override_sprite)

	_build_side_rig()
	_build_front_rig()
	_apply_view_mode()
	_ready_ok = true
	play_state(current_state, loop_state, true)


func _make_part_sprite(dir: String, info: Dictionary) -> Sprite2D:
	var sp := Sprite2D.new()
	var path := "%s/%s/%s" % [ASSET_ROOT, dir, str(info["file"])]
	if ResourceLoader.exists(path):
		sp.texture = load(path)
	elif FileAccess.file_exists(path):
		var img := Image.load_from_file(ProjectSettings.globalize_path(path))
		if img != null:
			sp.texture = ImageTexture.create_from_image(img)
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

	# 层序：远手 -> 远腿 -> 近腿 -> 躯干/抽绳 -> 头/表情/耳 -> 近手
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

	_f_ear_l = _make_part_sprite("rig_front", fp["ear_l"])
	_f_ear_l.position = Vector2(-80, -108)
	_f_head.add_child(_f_ear_l)

	_f_ear_r = _make_part_sprite("rig_front", fp["ear_r"])
	_f_ear_r.position = Vector2(80, -108)
	_f_head.add_child(_f_ear_r)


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
		_rim_mat.set_shader_parameter("u_rim_strength", 0.42 if enabled else 0.22)


func register_keyframe_override(state_name: StringName, textures: Array, durations: Array) -> void:
	## 方案 C 预留接口：待 Phase 3b 补齐夸张逐帧（拳/飞踢/大招）后可直接热替换单动作
	_keyframe_overrides[state_name] = {"textures": textures, "durations": durations}


func trigger_flash(color: Color = Color.WHITE, dur: float = 0.16) -> void:
	_flash_col = color
	_flash_dur = maxf(0.05, dur)
	_flash_t = _flash_dur


func play_state(raw_state, is_loop: bool = true, force: bool = false) -> bool:
	var target: StringName = LEGACY_MAP.get(str(raw_state), StringName(str(raw_state)))
	if not STATE_PRIORITY.has(target):
		target = fallback_state
	var cur_p := int(STATE_PRIORITY.get(current_state, 0))
	var nxt_p := int(STATE_PRIORITY.get(target, 0))
	if not force and target != current_state and nxt_p < cur_p and not _cancel_open:
		_buffered_state = target
		_buffered_ttl = INPUT_BUFFER_TTL
		return false
	var prev := current_state
	if prev != target and cur_p >= 30:
		action_finished.emit(prev, true)
	current_state = target
	loop_state = is_loop
	_state_t = 0.0
	_frame_idx = 0
	_cancel_open = false
	_action_uid += 1
	_emitted_hits.clear()
	state_changed.emit(prev, current_state)
	_last_event = "state->%s" % String(current_state)
	if current_state == &"dash" or current_state == &"attack_01" or current_state == &"attack_02":
		_spawn_afterimage()
	return true


func set_pose_frame(raw_state: String, frame_idx: int) -> void:
	var target: StringName = LEGACY_MAP.get(raw_state, &"run")
	play_state(target, false, true)
	_frame_idx = maxi(0, frame_idx)


func _process(delta: float) -> void:
	if not _ready_ok:
		return
	# 1. 更新独立闪白与残影（即使 Hitstop 中也让残影缓慢衰减）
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
		var max_life := float(g.get_meta("max_life"))
		g.set_meta("life", life)
		if life >= max_life:
			g.visible = false
		else:
			g.modulate.a = 0.42 * (1.0 - life / max_life)

	# 2. 真实时间顿帧（冻结骨骼姿态与时间轴）
	if HitstopController.is_frozen():
		return

	_elapsed += delta
	_state_t += delta
	_body_root.scale.x = -1.0 if flip_h else 1.0

	if _buffered_ttl > 0.0:
		_buffered_ttl -= delta
		if _buffered_ttl <= 0.0:
			_buffered_state = &""

	# 3. 方案 C 逐帧覆盖优先
	if _keyframe_overrides.has(current_state):
		_update_override_frames()
		if debug_draw:
			queue_redraw()
		return
	_override_sprite.visible = false
	_apply_view_mode()

	# 4. 正面大厅待机 rig（呼吸 + 耳尖微颤 + 觉醒白发）
	if use_front_view and _front_root != null:
		var br := sin(_elapsed * 2.4)
		_f_body.scale = Vector2(1.0 + br * 0.012, 1.0 - br * 0.014)
		_f_head.position.y = -576.0 + br * 4.5
		_f_head.rotation_degrees = sin(_elapsed * 1.4) * 1.6
		_f_ear_l.rotation_degrees = -3.0 + sin(_elapsed * 3.1) * 4.5
		_f_ear_r.rotation_degrees = 3.0 - sin(_elapsed * 3.1 + 0.4) * 4.5
		if debug_draw:
			queue_redraw()
		return

	# 5. 侧面战斗骨骼动画驱动
	_update_side_animation(delta)
	if debug_draw:
		queue_redraw()


func _update_override_frames() -> void:
	var ov: Dictionary = _keyframe_overrides[current_state]
	var texs: Array = ov["textures"]
	var durs: Array = ov["durations"]
	if texs.is_empty():
		return
	_side_root.visible = false
	if _front_root != null:
		_front_root.visible = false
	_override_sprite.visible = true
	var idx := _resolve_key_index(durs, loop_state)
	_frame_idx = idx
	_override_sprite.texture = texs[idx]


func _resolve_key_index(durs: Array, is_loop: bool) -> int:
	var total := 0.0
	for d in durs:
		total += float(d)
	if total <= 0.0:
		return 0
	var t := fmod(_state_t, total) if is_loop else minf(_state_t, total)
	var acc := 0.0
	for i in durs.size():
		acc += float(durs[i])
		if t < acc:
			return i
	return durs.size() - 1


func _update_side_animation(delta: float) -> void:
	var pose: Dictionary = {}
	var expr := ""
	var done := false
	match current_state:
		&"idle":
			var b := sin(_elapsed * 2.5)
			expr = "blink" if fmod(_elapsed, 3.4) > 3.24 else ""
			pose = {"torso": 2.0 + b * 1.5, "head": -2.0 - b * 1.5, "ear": b * 6.0, "cord": b * 5.0, "ua_f": -6.0 + b * 3.0, "fa_f": -16.0, "ua_b": 6.0 - b * 3.0, "fa_b": -10.0, "th_f": -6.0, "sh_f": 4.0, "th_b": 8.0, "sh_b": 2.0, "by": b * 2.0}
		&"walk":
			var widx := int(_state_t / 0.14) % WALK_POSES.size()
			_frame_idx = widx
			pose = WALK_POSES[widx]
		&"run", &"dash":
			var sp := 0.048 if current_state == &"dash" else 0.068
			var ridx := int(_state_t / sp) % RUN_POSES.size()
			_frame_idx = ridx
			pose = RUN_POSES[ridx]
			if current_state == &"dash":
				_afterimage_timer += delta
				if _afterimage_timer >= 0.06:
					_afterimage_timer = 0.0
					_spawn_afterimage()
		&"jump":
			done = _eval_timeline(JUMP_KEYS, pose, expr)
		&"attack_01":
			var res := _eval_timeline_dict(ATTACK_01_KEYS)
			pose = res["pose"]; expr = res["expr"]; done = res["done"]
		&"attack_02", &"combo":
			var res2 := _eval_timeline_dict(ATTACK_02_KEYS)
			pose = res2["pose"]; expr = res2["expr"]; done = res2["done"]
		&"seal", &"skill":
			var rs := _eval_timeline_dict(SEAL_KEYS)
			pose = rs["pose"]; expr = rs["expr"]; done = rs["done"]
		&"guard":
			var rg := _eval_timeline_dict(GUARD_KEYS)
			pose = rg["pose"]; expr = rg["expr"]; done = rg["done"]
		&"hurt":
			var rh := _eval_timeline_dict(HURT_KEYS)
			pose = rh["pose"]; expr = rh["expr"]; done = rh["done"]
		&"down":
			var rd := _eval_timeline_dict(DOWN_KEYS)
			pose = rd["pose"]; expr = rd["expr"]; done = rd["done"]
		&"victory":
			var rv := _eval_timeline_dict(VICTORY_KEYS)
			pose = rv["pose"]; expr = rv["expr"]; done = rv["done"]
		_:
			pose = RUN_POSES[0]

	_apply_side_pose(pose, expr)
	if _cancel_open and _buffered_state != &"":
		var nxt := _buffered_state
		_buffered_state = &""
		_buffered_ttl = 0.0
		play_state(nxt, false, true)
		return
	if done and not loop_state:
		var fin_state := current_state
		action_finished.emit(fin_state, false)
		play_state(fallback_state, true, true)


func _eval_timeline(keys: Array, _out_pose: Dictionary, _out_expr: String) -> bool:
	var r := _eval_timeline_dict(keys)
	for k in r["pose"]:
		_out_pose[k] = r["pose"][k]
	return bool(r["done"])


func _eval_timeline_dict(keys: Array) -> Dictionary:
	var total := 0.0
	for k in keys:
		total += float(k["dur"])
	var acc := 0.0
	var idx := keys.size() - 1
	for i in keys.size():
		acc += float(keys[i]["dur"])
		if _state_t < acc:
			idx = i
			break
	_frame_idx = idx
	var entry: Dictionary = keys[idx]
	_cancel_open = bool(entry.get("cancel", false))
	if entry.has("hit"):
		var hidx := int(entry["hit"])
		var eid := "%d:%s:%d" % [_action_uid, String(current_state), hidx]
		if not _emitted_hits.has(eid):
			_emitted_hits[eid] = true
			hit_frame.emit(current_state, hidx, float(entry.get("weight", 1.0)), bool(entry.get("fin", false)))
			_last_event = "HIT %s#%d" % [String(current_state), hidx]
	return {
		"pose": entry["pose"],
		"expr": str(entry.get("expr", "")),
		"done": _state_t >= total,
	}


func _apply_side_pose(p: Dictionary, expr: String) -> void:
	var base_hip_y := -float(_joints["foot_ground_rel_hip"][1])
	var by := float(p.get("by", 0.0))
	var bx := float(p.get("bx", 0.0))
	_s_hip.position = Vector2(bx / maxf(0.01, _base_scale), base_hip_y + by / maxf(0.01, _base_scale))
	_s_torso.rotation_degrees = float(p.get("torso", 0.0))
	_s_cord.rotation_degrees = float(p.get("cord", 0.0))
	_s_neck.rotation_degrees = float(p.get("head", 0.0))
	_s_ear.rotation_degrees = float(p.get("ear", 0.0))

	var ast := float(p.get("arm_st", 1.0))
	_s_sh_f.rotation_degrees = float(p.get("ua_f", 0.0))
	_s_ua_f.scale = Vector2(1.0, ast)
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

	# 地面阴影随离地高度动态缩放
	var lift := maxf(0.0, -by)
	var sh_sc := maxf(0.45, 1.0 - lift / 150.0)
	_shadow.scale = Vector2(sh_sc, sh_sc)
	_shadow.modulate.a = 0.44 * sh_sc


func _spawn_afterimage() -> void:
	if _afterimage_pool.is_empty():
		return
	var g := _afterimage_pool[_afterimage_cursor]
	_afterimage_cursor = (_afterimage_cursor + 1) % POOL_SIZE
	g.texture = _s_head.texture if _s_head != null else null
	if g.texture == null:
		return
	g.global_position = global_position + Vector2(-12.0 if not flip_h else 12.0, -148.0) * global_scale
	g.scale = Vector2(-_base_scale if flip_h else _base_scale, _base_scale) * global_scale
	g.modulate = Color(_accent2.r, _accent2.g, _accent2.b, 0.42)
	g.set_meta("life", 0.0)
	g.set_meta("max_life", 0.22)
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
	var msg := "[V2] %s f%d p%d %s%s" % [
		String(current_state),
		_frame_idx,
		int(STATE_PRIORITY.get(current_state, 0)),
		"CXL " if _cancel_open else "",
		_last_event,
	]
	draw_rect(Rect2(-90, -230, 190, 22), Color(0, 0, 0, 0.7))
	draw_string(font, Vector2(-84, -214), msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.5, 1.0, 0.85))
	draw_circle(Vector2.ZERO, 4.0, Color.RED)
