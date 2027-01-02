class_name SakugaActorV2
extends Node2D
## 通用电影级多角色动画组件 V2（第四阶段抽象成果，现驱动 鹿野 / 无限 / 小黑·猫）。
## 通过 CharacterAnimProfile 数据驱动，内置：
## - 优先级状态机 + 取消窗口 + 输入缓冲 + 非均匀关键帧时间轴 + 超时回退兜底
## - 世界坐标快照残影池（6 复用节点）
## - 赛璐珞加色 VFX 对象池（6 复用节点，BLEND_MODE_ADD）
## - 真实墙钟 HitstopController 顿帧同步
## - 独立 BodyRoot shader（严禁污染阴影/VFX/残影）
## - AssetPool 按角色作用域缓存（防 Android 显存堆积）

signal state_changed(from_state: StringName, to_state: StringName)
signal hit_frame(action_id: StringName, hit_index: int, weight: float, is_finisher: bool)
signal action_finished(action_id: StringName, interrupted: bool)

const POOL_SIZE := 6
const VFX_POOL_SIZE := 6
const INPUT_BUFFER_TTL := 0.18

const STATE_PRIORITY := {
	&"idle": 0, &"walk": 10, &"run": 15, &"dash": 20, &"fall": 28, &"jump": 30,
	&"attack_01": 40, &"attack_02": 50, &"combo": 55, &"seal": 60, &"skill": 60,
	&"guard": 70, &"hurt": 80, &"victory": 85, &"down": 90, &"ultimate": 100,
}

const LEGACY_MAP := {
	"idle": &"idle", "idle2": &"idle", "walk": &"walk", "run": &"run", "dash": &"dash",
	"fall": &"fall", "jump": &"jump", "combo": &"combo", "skill": &"seal", "seal": &"seal",
	"callout": &"attack_01", "charge": &"seal", "action": &"attack_01", "action2": &"attack_02",
	"attack_01": &"attack_01", "attack_02": &"attack_02", "guard": &"guard",
	"hurt": &"hurt", "down": &"down", "happy": &"victory", "victory": &"victory", "ultimate": &"ultimate",
}

var profile: CharacterAnimProfile = null
var current_state: StringName = &"run"
var fallback_state: StringName = &"run"
var flip_h := false
var loop_state := true
var debug_draw := false
var scripted_mode: bool = false

var _nodes_built := false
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
var _squash := Vector2.ONE
var _target_squash := Vector2.ONE
var _afterimage_timer := 0.0
var _last_event := ""

var _kf_tex: Dictionary = {}
var _vfx_tex: Dictionary = {}
var _shadow: Sprite2D
var _body_root: Node2D
var _sprite: Sprite2D
var _rim_mat: ShaderMaterial = null
var _add_mat: CanvasItemMaterial
var _afterimage_pool: Array[Sprite2D] = []
var _afterimage_cursor := 0
var _vfx_pool: Array[Sprite2D] = []
var _vfx_cursor := 0


static func is_available(hero_key: String) -> bool:
	var root := "res://assets/characters_v2/%s/keyframes/run_00.png" % hero_key
	return ResourceLoader.exists(root) or FileAccess.file_exists(root)


func setup(hero_profile: CharacterAnimProfile, start_state: String = "run", is_ui: bool = false) -> void:
	if hero_profile == null:
		return
	var same_hero := (profile != null and profile.hero_id == hero_profile.hero_id and _ready_ok)
	profile = hero_profile
	fallback_state = profile.default_ui_state if is_ui else profile.default_battle_state
	if _nodes_built:
		if _sprite != null:
			_sprite.offset = Vector2(-256.0, -profile.foot_origin_y)
		if not same_hero:
			reset_pools()
			_load_assets()
		if _rim_mat != null:
			_rim_mat.set_shader_parameter("u_rim_color", profile.accent2)
		_ready_ok = not _kf_tex.is_empty()
		play_state(start_state, true, true)
		_apply_current_frame(true)
	else:
		current_state = LEGACY_MAP.get(start_state, fallback_state)


func reset_pools() -> void:
	for g in _afterimage_pool:
		if is_instance_valid(g):
			g.visible = false
			g.set_meta("life", 0.0)
	for vs in _vfx_pool:
		if is_instance_valid(vs):
			vs.visible = false
			vs.set_meta("life", 0.0)


func _ready() -> void:
	_add_mat = CanvasItemMaterial.new()
	_add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	_shadow = Sprite2D.new()
	_shadow.texture = _make_shadow_tex()
	_shadow.modulate = Color(0.05, 0.09, 0.14, 0.44)
	_shadow.position = Vector2(0, 2)
	add_child(_shadow)

	var pool_root := Node2D.new()
	pool_root.name = "AfterimagePool"
	add_child(pool_root)
	for i in POOL_SIZE:
		var g := Sprite2D.new()
		g.visible = false
		g.top_level = true
		g.set_meta("life", 0.0)
		g.set_meta("max_life", 0.24)
		pool_root.add_child(g)
		_afterimage_pool.append(g)

	_body_root = Node2D.new()
	_body_root.name = "BodyRoot"
	add_child(_body_root)
	if ResourceLoader.exists("res://assets/shaders/hero_rim.gdshader"):
		_rim_mat = ShaderMaterial.new()
		_rim_mat.shader = load("res://assets/shaders/hero_rim.gdshader")
		_rim_mat.set_shader_parameter("u_flash", 0.0)
		_rim_mat.set_shader_parameter("u_rim_strength", 0.20)
		_rim_mat.set_shader_parameter("u_rim_color", profile.accent2 if profile != null else Color.WHITE)
		_body_root.material = _rim_mat

	_sprite = Sprite2D.new()
	_sprite.centered = false
	var fy := profile.foot_origin_y if profile != null else 476.0
	_sprite.offset = Vector2(-256.0, -fy)
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_body_root.add_child(_sprite)

	var vfx_root := Node2D.new()
	vfx_root.name = "VfxLayer"
	add_child(vfx_root)
	for i in VFX_POOL_SIZE:
		var vs := Sprite2D.new()
		vs.visible = false
		vs.material = _add_mat
		vs.set_meta("life", 0.0)
		vs.set_meta("max_life", 0.30)
		vs.set_meta("scale0", 0.35)
		vs.set_meta("scale1", 1.15)
		vs.set_meta("rot_spd", 0.0)
		vfx_root.add_child(vs)
		_vfx_pool.append(vs)

	_nodes_built = true
	if profile != null:
		_load_assets()
		_ready_ok = not _kf_tex.is_empty()
		play_state(current_state, loop_state, true)
		_apply_current_frame(true)


func _load_assets() -> void:
	_kf_tex.clear()
	_vfx_tex.clear()
	if profile == null:
		return
	var tag := "hero:" + profile.hero_id
	AssetPool.evict_other_heroes(profile.hero_id)
	for nm in profile.keyframe_names:
		var path := "%s/keyframes/%s.png" % [profile.asset_root, nm]
		var t := AssetPool.get_tex(path, tag)
		if t != null:
			_kf_tex[nm] = t
		else:
			push_warning("SakugaActorV2: missing keyframe '%s' for hero '%s' at %s" % [nm, profile.hero_id, path])
	for vn in profile.vfx_names:
		var vpath := "%s/vfx/%s.png" % [profile.asset_root, vn]
		var vt := AssetPool.get_tex(vpath, tag)
		if vt != null:
			_vfx_tex[vn] = vt
		else:
			push_warning("SakugaActorV2: missing vfx '%s' for hero '%s' at %s" % [vn, profile.hero_id, vpath])


func trigger_flash(color: Color = Color.WHITE, dur: float = 0.16) -> void:
	_flash_col = color
	_flash_dur = maxf(0.05, dur)
	_flash_t = _flash_dur


func spawn_vfx(vfx_key: String, local_pos: Vector2, scale0: float = 0.35, scale1: float = 1.10, dur: float = 0.30, rot_spd: float = 0.0) -> void:
	if not _vfx_tex.has(vfx_key) or _vfx_pool.is_empty():
		return
	var vs := _vfx_pool[_vfx_cursor]
	_vfx_cursor = (_vfx_cursor + 1) % VFX_POOL_SIZE
	vs.texture = _vfx_tex[vfx_key]
	vs.position = Vector2(-local_pos.x if flip_h else local_pos.x, local_pos.y)
	vs.scale = Vector2(scale0 * (-1.0 if flip_h else 1.0), scale0)
	vs.rotation = randf_range(-0.15, 0.15)
	vs.modulate = Color(1, 1, 1, 1)
	vs.set_meta("life", 0.0)
	vs.set_meta("max_life", dur)
	vs.set_meta("scale0", scale0)
	vs.set_meta("scale1", scale1)
	vs.set_meta("rot_spd", rot_spd)
	vs.visible = true


func play_state(raw_state, is_loop: bool = true, force: bool = false) -> bool:
	if profile == null:
		return false
	var target: StringName = LEGACY_MAP.get(str(raw_state), StringName(str(raw_state)))
	if not profile.timelines.has(target):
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
	_cancel_open = false
	_action_uid += 1
	_emitted_hits.clear()
	_emitted_vfx.clear()
	state_changed.emit(prev, current_state)
	_last_event = "state->%s" % String(current_state)
	if current_state == &"attack_01" or current_state == &"attack_02" or current_state == &"dash":
		_squash = Vector2(1.15, 0.87)
	elif current_state == &"hurt":
		_squash = Vector2(0.87, 1.15)
	if _ready_ok:
		_apply_current_frame(true)
	return true


func set_pose_frame(raw_state: String, frame_idx: int) -> void:
	if profile == null:
		return
	var target: StringName = LEGACY_MAP.get(raw_state, fallback_state)
	if not profile.timelines.has(target):
		target = fallback_state
	var keys: Array = profile.timelines.get(target, [])
	if keys.is_empty():
		return
	var prev := current_state
	current_state = target
	loop_state = false
	_manual_frame = true
	_frame_idx = clampi(frame_idx, 0, keys.size() - 1)
	var acc := 0.0
	for i in _frame_idx:
		acc += float(keys[i]["dur"])
	_state_t = acc
	_cancel_open = true
	_action_uid += 1
	_emitted_hits.clear()
	_emitted_vfx.clear()
	if prev != current_state:
		state_changed.emit(prev, current_state)
	_last_event = "pose %s#%d" % [String(current_state), _frame_idx]
	_squash = Vector2(1.14, 0.89)
	if _ready_ok:
		_apply_current_frame(true)


func _process(delta: float) -> void:
	if not _ready_ok or profile == null:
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
			g.modulate.a = 0.44 * (1.0 - life / ml)

	for vs in _vfx_pool:
		if not vs.visible:
			continue
		var vl := float(vs.get_meta("life")) + delta
		var vml := float(vs.get_meta("max_life"))
		vs.set_meta("life", vl)
		if vl >= vml:
			vs.visible = false
		else:
			var t := vl / vml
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

	_apply_current_frame(false, delta)

	if debug_draw:
		queue_redraw()


func _apply_current_frame(instant: bool = false, delta: float = 0.016) -> void:
	if profile == null or _sprite == null or _body_root == null:
		return
	var keys: Array = profile.timelines.get(current_state, [])
	if keys.is_empty():
		return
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
	var changed := (idx != _frame_idx) or instant
	_frame_idx = idx
	_cancel_open = _manual_frame or bool(entry.get("cancel", false))

	var kf_key := str(entry.get("kf", ""))
	if _kf_tex.has(kf_key):
		_sprite.texture = _kf_tex[kf_key]
	else:
		if changed:
			push_warning("SakugaActorV2: timeline keyframe '%s' missing for hero '%s' state '%s'" % [kf_key, profile.hero_id, String(current_state)])
		if _sprite.texture == null and not _kf_tex.is_empty():
			_sprite.texture = _kf_tex.values()[0]

	_target_squash = entry.get("sq", Vector2.ONE)
	var dir_s := -1.0 if flip_h else 1.0
	var dx := float(entry.get("dx", 0.0)) * dir_s
	var dy := float(entry.get("dy", 0.0))
	var rot := float(entry.get("rot", 0.0)) * dir_s
	if bool(entry.get("breathe", false)):
		var br := sin(_elapsed * 2.6)
		dy += br * 4.5
		rot += sin(_elapsed * 1.4) * 1.2 * dir_s
		_target_squash = Vector2(1.0 + br * 0.018, 1.0 - br * 0.020)
	if bool(entry.get("float_bob", false)):
		var fb := sin(_elapsed * 2.2)
		dy += fb * 9.0
		rot += cos(_elapsed * 1.6) * 2.0 * dir_s
	if bool(entry.get("sway", false)):
		dx += sin(_elapsed * 3.0) * 5.0 * dir_s
		rot += sin(_elapsed * 3.0) * 3.2 * dir_s
	if bool(entry.get("run_bob", false)):
		var ph := _elapsed * 16.0
		dy -= absf(sin(ph)) * 12.0
		rot += sin(ph * 0.5) * 2.8 * dir_s
		_target_squash = Vector2(1.045 + 0.042 * sin(ph * 2.0), 0.955 - 0.042 * sin(ph * 2.0))
	if bool(entry.get("tremble", false)):
		dx += sin(_elapsed * 52.0) * 3.2
		dy += cos(_elapsed * 43.0) * 1.8

	if instant:
		_squash = _target_squash
		_body_root.position = Vector2(dx, dy)
		_body_root.rotation_degrees = rot
	else:
		_body_root.position = _body_root.position.lerp(Vector2(dx, dy), minf(1.0, delta * 24.0))
		_body_root.rotation_degrees = lerpf(_body_root.rotation_degrees, rot, minf(1.0, delta * 22.0))
	_body_root.scale = Vector2(dir_s * _squash.x, _squash.y)

	var lift := maxf(0.0, -dy)
	var sh_sc := maxf(0.42, 1.0 - lift / 140.0)
	_shadow.scale = Vector2(sh_sc, sh_sc)
	_shadow.modulate.a = 0.44 * sh_sc

	if not instant:
		if (changed and bool(entry.get("ghost", false))) or ((current_state == &"dash" or bool(entry.get("ghost", false))) and _afterimage_timer > 0.06):
			_afterimage_timer = 0.0
			if _sprite.texture != null:
				_spawn_afterimage(_sprite.texture)
		_afterimage_timer += delta

	if entry.has("hit") and not instant:
		var hidx := int(entry["hit"])
		var eid := "%d:%s:%d" % [_action_uid, String(current_state), hidx]
		if not _emitted_hits.has(eid):
			_emitted_hits[eid] = true
			if entry.has("hitstop") and not scripted_mode:
				HitstopController.trigger(float(entry["hitstop"]), 1.0)
			trigger_flash(Color(1.0, 0.98, 0.88), 0.11)
			hit_frame.emit(current_state, hidx, float(entry.get("weight", 1.0)), bool(entry.get("fin", false)))
			_last_event = "HIT %s#%d" % [String(current_state), hidx]

	if entry.has("vfx") and not instant and not scripted_mode:
		var vid := "%d:%s:vfx:%d" % [_action_uid, String(current_state), idx]
		if not _emitted_vfx.has(vid):
			_emitted_vfx[vid] = true
			spawn_vfx(str(entry["vfx"]), entry.get("vpos", Vector2(140, -155)), float(entry.get("vs0", 0.32)), float(entry.get("vs1", 1.08)), float(entry.get("vdur", 0.30)), float(entry.get("vfx_rot", 0.0)))
			if entry.has("vfx2"):
				spawn_vfx(str(entry["vfx2"]), entry.get("vpos2", Vector2(150, -155)), 0.28, 1.02, 0.36, -0.7)
			if entry.has("vfx3"):
				spawn_vfx(str(entry["vfx3"]), entry.get("vpos3", Vector2(110, -165)), 0.24, 0.96, 0.34, 0.9)

	if not _manual_frame and not instant:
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


func _spawn_afterimage(tex: Texture2D) -> void:
	if _afterimage_pool.is_empty():
		return
	var g := _afterimage_pool[_afterimage_cursor]
	_afterimage_cursor = (_afterimage_cursor + 1) % POOL_SIZE
	g.texture = tex
	g.centered = false
	g.offset = Vector2(-256.0, -profile.foot_origin_y)
	var ds := -1.0 if flip_h else 1.0
	g.global_position = global_position + _body_root.position * global_scale
	g.scale = Vector2(ds, 1.0) * global_scale
	g.rotation = _body_root.rotation
	g.modulate = Color(profile.accent2.r, profile.accent2.g, profile.accent2.b, 0.44)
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
	if not debug_draw or profile == null:
		return
	var font := ThemeDB.fallback_font
	var msg := "[V4 %s] %s f%d %s" % [profile.hero_id, String(current_state), _frame_idx, _last_event]
	draw_rect(Rect2(-96, -240, 210, 22), Color(0, 0, 0, 0.72))
	draw_string(font, Vector2(-90, -224), msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, profile.accent2)
	draw_circle(Vector2.ZERO, 4.0, Color.RED)
