class_name HeroAnim
extends Control
## 电影级多状态角色动画控件（每个角色 20+ 帧动作）：
## 支持 idle / idle2 / run(8f火影跑) / dash(8f疾驰) / combo(4f连招) / skill(4f结印演武) / seal / callout / charge / action / action2 / guard / hurt / victory。
## 内置地面阴影、旋转灵力光环、奔跑风痕、动态拖影残影、角色专属环绕物、边缘光 shader 与 UI 自动巡演。

signal state_changed(state: String)

var hero_key := "xiaohei_human"
var state := "run"
var accent := Color(0.133, 0.773, 0.369)
var accent2 := Color(0.369, 0.918, 0.831)

var sheet: Texture2D = null
var frames := 1
var fps := 12.0
var playing := true
var loop := true
var frame := 0
var flip_h := false
var show_fx := true
var show_orbit_props := true
var showcase_mode := false
var auto_reel := false
var aura_strength := 1.0
var air_offset := 0.0
var ghost_tint := Color(0, 0, 0, 0)
var use_v2_rig := true  # 一键回滚开关：设 false 立即切回旧版逐帧 HeroAnim
var skin_id := "classic" # "classic" | "dragontee"
var awakened := false    # 白发觉醒形态彩蛋
var _v2_rig: CharacterRigV2 = null
var _sakuga_actor: SakugaActorV2 = null

var _t := 0.0
var _frame_t := 0.0
var _reel_t := 0.0
var _reel_idx := 0
var _flash_t := 0.0
var _flash_dur := 0.16
var _flash_color := Color(1, 1, 1)
var _squash := Vector2.ONE
var _target_squash := Vector2.ONE
var _flourish_active := false
var _wind_lines: Array = []
var _smear_trail: Array = []
var _poses: Dictionary = {}
var _pose_frames: Dictionary = {}
var _rim_mat: ShaderMaterial = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_init_wind()
	if ResourceLoader.exists("res://assets/shaders/hero_rim.gdshader"):
		_rim_mat = ShaderMaterial.new()
		_rim_mat.shader = load("res://assets/shaders/hero_rim.gdshader")
		_rim_mat.set_shader_parameter("u_flash", 0.0)
		_rim_mat.set_shader_parameter("u_rim_strength", 0.24)
		_rim_mat.set_shader_parameter("u_rim_color", accent2)
		material = _rim_mat


func _init_wind() -> void:
	_wind_lines.clear()
	for i in 7:
		_wind_lines.append({
			"x": randf(),
			"y": randf_range(0.42, 0.96),
			"len": randf_range(0.15, 0.36),
			"speed": randf_range(1.7, 3.2),
			"a": randf_range(0.18, 0.48),
		})


func set_sheet(tex: Texture2D, frame_count: int = 1, play: bool = true, speed: float = 10.0) -> void:
	sheet = tex
	frames = maxi(1, frame_count)
	fps = speed
	playing = play
	loop = true
	frame = 0
	_frame_t = 0.0
	queue_redraw()


func setup_hero(key: String, start_state: String = "run", showcase: bool = false, enable_auto_reel: bool = false) -> void:
	hero_key = key
	showcase_mode = showcase
	auto_reel = enable_auto_reel
	_reel_t = 0.0
	_reel_idx = 0
	var meta: Dictionary = GameData.hero(key)
	accent = meta.get("accent", UIKit.TEAL)
	accent2 = meta.get("accent2", UIKit.TEAL)
	if _rim_mat != null:
		_rim_mat.set_shader_parameter("u_rim_color", accent2)
	_poses.clear()
	_pose_frames.clear()
	var rf := int(meta.get("run_frames", 8))
	var cf := int(meta.get("combo_frames", 4))
	var sf := int(meta.get("skill_frames", 4))
	_register_pose("idle", str(meta.get("idle", "")), 1)
	_register_pose("idle2", str(meta.get("idle2", meta.get("idle", ""))), 1)
	_register_pose("run", str(meta.get("run", "")), rf)
	_register_pose("dash", str(meta.get("run", "")), rf)
	_register_pose("combo", str(meta.get("combo", meta.get("action2", ""))), cf if meta.has("combo") else 1)
	_register_pose("skill", str(meta.get("skill_strip", meta.get("action", ""))), sf if meta.has("skill_strip") else 1)
	_register_pose("seal", str(meta.get("seal", meta.get("charge", ""))), 1)
	_register_pose("callout", str(meta.get("callout", meta.get("action", ""))), 1)
	_register_pose("charge", str(meta.get("charge", meta.get("idle", ""))), 1)
	_register_pose("action", str(meta.get("action", meta.get("idle", ""))), 1)
	_register_pose("action2", str(meta.get("action2", meta.get("action", ""))), 1)
	_register_pose("guard", str(meta.get("guard", meta.get("idle", ""))), 1)
	_register_pose("hurt", str(meta.get("hurt", meta.get("idle", ""))), 1)
	_register_pose("happy", str(meta.get("happy", meta.get("victory", meta.get("idle", "")))), 1)
	_register_pose("victory", str(meta.get("victory", meta.get("happy", meta.get("idle", "")))), 1)
	if use_v2_rig and key == "xiaohei_human" and CharacterRigV2.is_available():
		if _sakuga_actor != null:
			_sakuga_actor.reset_pools()
			_sakuga_actor.visible = false
		if _v2_rig == null:
			_v2_rig = CharacterRigV2.new()
			add_child(_v2_rig)
		material = null  # 隔离 hero_rim.gdshader，严禁污染阴影/光环/残影
		_v2_rig.visible = true
		_v2_rig.set_front_view(showcase)
		_v2_rig.set_skin(skin_id)
		_v2_rig.set_awakened(awakened)
		_v2_rig.flip_h = flip_h
		_v2_rig.fallback_state = &"idle" if showcase else &"run"
		_sync_v2_transform()
	elif use_v2_rig and SakugaActorV2.is_available(key):
		var prof := CharacterAnimProfile.for_hero(key)
		if prof != null:
			if _v2_rig != null:
				_v2_rig.reset_pools()
				_v2_rig.visible = false
			if _sakuga_actor == null:
				_sakuga_actor = SakugaActorV2.new()
				add_child(_sakuga_actor)
			material = null
			_sakuga_actor.visible = true
			_sakuga_actor.flip_h = flip_h
			_sakuga_actor.setup(prof, start_state, showcase)
			_sync_v2_transform()
		else:
			_hide_v2_actors()
	else:
		_hide_v2_actors()
	play_state(start_state, true, -1.0, true)


func _register_pose(pose: String, filename: String, frame_count: int) -> void:
	if filename == "":
		return
	var tex := UIKit.tex(filename)
	if tex != null:
		_poses[pose] = tex
		_pose_frames[pose] = maxi(1, frame_count)


func set_scripted_mode(enabled: bool) -> void:
	if _v2_rig != null:
		_v2_rig.scripted_mode = enabled
	if _sakuga_actor != null:
		_sakuga_actor.scripted_mode = enabled


func play_state(new_state: String, is_loop: bool = true, fps_override: float = -1.0, force: bool = false) -> bool:
	var v2_active := _has_active_v2()
	if not v2_active and not _poses.has(new_state):
		if _poses.has("run"):
			new_state = "run"
		elif _poses.has("idle"):
			new_state = "idle"
		else:
			return false
	# 仅允许紧急打断（hurt / down / death）或显式 force=true 绕过底层状态优先级与取消窗口
	var do_force: bool = force or new_state == "hurt" or new_state == "down" or new_state == "death"
	var accepted: bool = true
	if _v2_rig != null and _v2_rig.visible:
		accepted = _v2_rig.play_state(new_state, is_loop, do_force)
	elif _sakuga_actor != null and _sakuga_actor.visible:
		accepted = _sakuga_actor.play_state(new_state, is_loop, do_force)
	if not accepted:
		return false
	state = new_state
	if _poses.has(new_state):
		sheet = _poses[new_state]
		frames = int(_pose_frames.get(new_state, 1))
	loop = is_loop
	playing = true
	frame = 0
	_frame_t = 0.0
	if fps_override > 0.0:
		fps = fps_override
	else:
		match new_state:
			"dash":
				fps = 22.0
			"combo":
				fps = 9.5
			"skill":
				fps = 2.6 if showcase_mode else 6.0
			"run":
				fps = 12.0 if showcase_mode else 14.5
			_:
				fps = 10.0
	match new_state:
		"charge", "seal":
			_squash = Vector2(1.12, 0.88)
		"combo", "action", "action2", "callout":
			_squash = Vector2(1.16, 0.88)
		"hurt":
			_squash = Vector2(0.86, 1.14)
		"guard":
			_squash = Vector2(0.92, 1.07)
		"victory", "happy":
			_squash = Vector2(0.88, 1.16)
		_:
			_squash = Vector2(1.04, 0.96)
	state_changed.emit(state)
	queue_redraw()
	return true


func set_pose_frame(pose: String, frame_idx: int) -> void:
	if _v2_rig != null and _v2_rig.visible:
		state = pose
		_v2_rig.set_pose_frame(pose, frame_idx)
		return
	if _sakuga_actor != null and _sakuga_actor.visible:
		state = pose
		_sakuga_actor.set_pose_frame(pose, frame_idx)
		return
	if _poses.has(pose):
		state = pose
		sheet = _poses[pose]
		frames = int(_pose_frames.get(pose, 1))
		playing = false
		frame = clampi(frame_idx, 0, maxi(0, frames - 1))
		_squash = Vector2(1.14, 0.89)
		queue_redraw()


func set_skin(new_skin: String) -> void:
	skin_id = new_skin
	if _v2_rig != null:
		_v2_rig.set_skin(skin_id)


func set_awakened(enabled: bool) -> void:
	awakened = enabled
	if _v2_rig != null:
		_v2_rig.set_awakened(enabled)


func set_air_phase(phase: String, vy: float = 0.0) -> void:
	if _v2_rig != null and _v2_rig.visible:
		_v2_rig.set_air_phase(phase, vy)


func get_effective_state() -> String:
	if _v2_rig != null and _v2_rig.visible:
		return String(_v2_rig.current_state)
	if _sakuga_actor != null and _sakuga_actor.visible:
		return String(_sakuga_actor.current_state)
	return state


func _hide_v2_actors() -> void:
	if _v2_rig != null:
		_v2_rig.reset_pools()
		_v2_rig.visible = false
	if _sakuga_actor != null:
		_sakuga_actor.reset_pools()
		_sakuga_actor.visible = false
	if _rim_mat != null:
		material = _rim_mat


func _has_active_v2() -> bool:
	return (_v2_rig != null and _v2_rig.visible) or (_sakuga_actor != null and _sakuga_actor.visible)


func _sync_v2_transform() -> void:
	var h := maxf(64.0, size.y)
	if _v2_rig != null and _v2_rig.visible:
		var sc := (h * 0.86) / CharacterRigV2.LOGICAL_HEIGHT
		_v2_rig.position = Vector2(size.x * 0.5, h * 0.90 + air_offset)
		_v2_rig.scale = Vector2(sc, sc)
		_v2_rig.flip_h = flip_h
	if _sakuga_actor != null and _sakuga_actor.visible:
		var lh := _sakuga_actor.profile.logical_height if _sakuga_actor.profile != null else 380.0
		var sc2 := (h * 0.86) / maxf(180.0, lh)
		_sakuga_actor.position = Vector2(size.x * 0.5, h * 0.90 + air_offset)
		_sakuga_actor.scale = Vector2(sc2, sc2)
		_sakuga_actor.flip_h = flip_h


func current_texture() -> Texture2D:
	return sheet


func current_draw_rect() -> Rect2:
	if sheet == null:
		return Rect2()
	var fw := float(sheet.get_width()) / float(maxi(1, frames))
	var fh := float(sheet.get_height())
	if fw <= 0.0 or fh <= 0.0:
		return Rect2()
	var sc := minf(size.x * 0.94 / fw, size.y * 0.88 / fh)
	var draw_size := Vector2(fw, fh) * sc
	return Rect2((size - draw_size) * 0.5, draw_size)


func flash_hit(color: Color = Color(1, 1, 1), dur: float = 0.16) -> void:
	_flash_color = color
	_flash_dur = maxf(0.05, dur)
	_flash_t = _flash_dur
	if _v2_rig != null and _v2_rig.visible:
		_v2_rig.trigger_flash(color, dur)
		return
	if _sakuga_actor != null and _sakuga_actor.visible:
		_sakuga_actor.trigger_flash(color, dur)
		return
	if _rim_mat != null:
		_rim_mat.set_shader_parameter("u_flash_color", color)
		_rim_mat.set_shader_parameter("u_flash", 0.85)
	queue_redraw()


func set_air_offset(y_px: float) -> void:
	air_offset = y_px
	queue_redraw()


func set_aura_strength(s: float) -> void:
	aura_strength = maxf(0.0, s)
	queue_redraw()


func play_flourish() -> void:
	if _flourish_active or (_poses.is_empty() and not _has_active_v2()):
		return
	_flourish_active = true
	_reel_t = 0.0
	var meta: Dictionary = GameData.hero(hero_key)
	AudioManager.play_voice(str(meta.get("voice", "xh")), "skill")
	AudioManager.play_sfx("lock_on", 1.05, -2.0)
	play_state("seal", false, -1.0, true)
	flash_hit(accent2, 0.14)
	await get_tree().create_timer(0.36).timeout
	if not is_instance_valid(self):
		return
	AudioManager.play_sfx("whoosh", 1.12, -1.5)
	play_state("attack_01", false, -1.0, true)
	await get_tree().create_timer(0.36).timeout
	if not is_instance_valid(self):
		return
	AudioManager.play_sfx("metal_ring", 1.08, -2.0)
	play_state("combo", false, 6.2, true)
	flash_hit(Color(1, 1, 1), 0.12)
	await get_tree().create_timer(0.52).timeout
	if not is_instance_valid(self):
		return
	AudioManager.play_sfx("star_pop", 1.05, -3.0)
	play_state("victory", false, -1.0, true)
	await get_tree().create_timer(0.60).timeout
	if not is_instance_valid(self):
		return
	_flourish_active = false
	play_state("run", true, -1.0, true)


func _process(delta: float) -> void:
	var v2_active := _has_active_v2()
	if v2_active:
		_sync_v2_transform()
	if HitstopController.is_frozen():
		return
	_t += delta

	# UI 主菜单/殿堂自动多动作巡演（覆盖全部 V2 角色与旧版角色）
	if auto_reel and not _flourish_active:
		_reel_t += delta
		if _reel_t >= 2.8:
			_reel_t = 0.0
			_reel_idx = (_reel_idx + 1) % 6
			match _reel_idx:
				0:
					play_state("run", true, 12.0, true)
				1:
					play_state("attack_01", true, 6.0, true)
				2:
					play_state("combo", true, 5.2, true)
				3:
					play_state("seal", true, 2.2, true)
				4:
					play_state("guard", true, 8.0, true)
				5:
					play_state("victory", true, 8.0, true)

	if show_fx and (state == "run" or state == "dash" or state == "combo" or state == "attack_01" or state == "attack_02"):
		var mult := 2.0 if state == "dash" else (1.5 if (state == "combo" or state == "attack_02") else 1.0)
		for w in _wind_lines:
			w["x"] = float(w["x"]) - delta * float(w["speed"]) * mult
			if float(w["x"]) < -float(w["len"]):
				w["x"] = 1.08 + randf() * 0.25
				w["y"] = randf_range(0.38, 0.94)

	if v2_active:
		queue_redraw()
		return

	if _flash_t > 0.0:
		_flash_t = maxf(0.0, _flash_t - delta)
		if _rim_mat != null:
			_rim_mat.set_shader_parameter("u_flash", (_flash_t / _flash_dur) * 0.85)
	elif _rim_mat != null:
		_rim_mat.set_shader_parameter("u_flash", 0.0)
		var pulse_rim := 0.22 + 0.14 * sin(_t * 3.8)
		if state == "dash" or state == "combo" or state == "seal":
			pulse_rim = 0.56
		_rim_mat.set_shader_parameter("u_rim_strength", pulse_rim)

	_squash = _squash.lerp(_target_squash, minf(1.0, delta * 12.0))
	if playing and sheet != null and frames > 1:
		_frame_t += delta
		var raw_f := int(_frame_t * fps)
		var new_f := (raw_f % frames) if loop else mini(raw_f, frames - 1)
		if new_f != frame and (state == "dash" or state == "combo"):
			_smear_trail.append({"tex": sheet, "frames": frames, "frame": frame, "t": 0.0, "dur": 0.18})
		frame = new_f

	# 残影寿命更新
	var keep_smear: Array = []
	for s in _smear_trail:
		s["t"] = float(s["t"]) + delta
		if float(s["t"]) < float(s["dur"]):
			keep_smear.append(s)
	_smear_trail = keep_smear
	queue_redraw()


func _draw() -> void:
	if size.x < 4.0 or size.y < 4.0:
		return
	var foot_pos := Vector2(size.x * 0.5, size.y * 0.90)
	if _has_active_v2():
		if show_fx:
			var vbase := Vector2(size.x * 0.72, size.y * 0.78)
			var air_ratio := clampf(1.0 - absf(air_offset) / maxf(40.0, size.y * 0.45), 0.45, 1.0)
			var sh_rx := vbase.x * 0.42 * air_ratio
			var sh_ry := vbase.y * 0.068 * air_ratio
			if aura_strength > 0.01:
				draw_set_transform(foot_pos, 0.0, Vector2(1.0, sh_ry / maxf(1.0, sh_rx)))
				var pulse := 0.88 + 0.15 * sin(_t * 4.4)
				draw_arc(Vector2.ZERO, sh_rx * 1.18 * pulse, 0.0, TAU, 36, Color(accent2.r, accent2.g, accent2.b, 0.34 * aura_strength * air_ratio), 2.8, true)
				var spin_ang := _t * 2.6
				draw_arc(Vector2.ZERO, sh_rx * 1.42, spin_ang, spin_ang + 1.7, 18, Color(accent.r, accent.g, accent.b, 0.52 * aura_strength * air_ratio), 2.8, true)
				draw_arc(Vector2.ZERO, sh_rx * 1.42, spin_ang + PI, spin_ang + PI + 1.7, 18, Color(accent2.r, accent2.g, accent2.b, 0.52 * aura_strength * air_ratio), 2.8, true)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			if state == "run" or state == "dash" or state == "combo" or state == "attack_01" or state == "attack_02":
				var dir_sign := 1.0 if flip_h else -1.0
				for w in _wind_lines:
					var wx := size.x * float(w["x"])
					var wy := size.y * float(w["y"])
					var wl := size.x * float(w["len"]) * (1.45 if state == "dash" else 1.0)
					var alpha := float(w["a"]) * (1.3 if state == "dash" else 0.86)
					draw_line(Vector2(wx, wy), Vector2(wx - dir_sign * wl, wy), Color(accent2.r, accent2.g, accent2.b, clampf(alpha, 0.0, 0.72)), 2.5 if state == "dash" else 1.7, true)
			_draw_orbit_props(foot_pos + Vector2(0, -vbase.y * 0.52 + air_offset), vbase, false)
			_draw_orbit_props(foot_pos + Vector2(0, -vbase.y * 0.52 + air_offset), vbase, true)
		return
	if sheet == null:
		return
	var fw := float(sheet.get_width()) / float(maxi(1, frames))
	var fh := float(sheet.get_height())
	if fw <= 0.0 or fh <= 0.0:
		return

	var base_sc := minf(size.x * 0.92 / fw, size.y * 0.86 / fh)
	var base_size := Vector2(fw, fh) * base_sc

	# 1. 步频弹跳 + 呼吸弹性 + 前倾角度
	var bob := 0.0
	var tilt := 0.0
	var sx := _squash.x
	var sy := _squash.y
	if state == "run":
		var phase := _t * (12.0 if showcase_mode else 14.5) * TAU / float(maxi(1, frames))
		bob = -absf(sin(phase)) * (size.y * 0.036)
		var stride_sq := 1.0 + 0.038 * sin(phase * 2.0)
		sx *= stride_sq
		sy *= (2.0 - stride_sq)
		tilt = 0.05 + 0.024 * sin(phase)
	elif state == "dash":
		var phase_d := _t * 22.0 * TAU / float(maxi(1, frames))
		bob = -absf(sin(phase_d)) * (size.y * 0.045)
		sx *= 1.08
		sy *= 0.93
		tilt = 0.15
	elif state == "combo":
		bob = -absf(sin(_t * 14.0)) * (size.y * 0.030)
		tilt = 0.07 * sin(_t * 11.0)
	elif state == "charge" or state == "seal":
		bob = size.y * 0.015 + sin(_t * 18.0) * 1.8
		sx *= 1.04 + 0.025 * sin(_t * 16.0)
		sy *= 0.96 - 0.02 * sin(_t * 16.0)
		tilt = -0.04
	elif state == "hurt":
		bob = sin(_t * 36.0) * 2.2
		tilt = -0.14
	elif state == "victory" or state == "happy":
		bob = -absf(sin(_t * 6.8)) * (size.y * 0.052)
		tilt = sin(_t * 4.5) * 0.045
	else:
		bob = sin(_t * 2.8) * (size.y * 0.018)
		var breath := 1.0 + 0.026 * sin(_t * 3.1)
		sx *= breath
		sy *= 2.0 - breath
		tilt = sin(_t * 1.7) * 0.016
	if flip_h:
		tilt = -tilt

	# 2. 地面阴影 & 灵力光环
	if show_fx:
		var air_ratio := clampf(1.0 - (absf(bob) + absf(air_offset)) / maxf(40.0, size.y * 0.45), 0.42, 1.0)
		var sh_rx := base_size.x * 0.38 * air_ratio
		var sh_ry := base_size.y * 0.056 * air_ratio
		draw_set_transform(foot_pos, 0.0, Vector2(1.0, sh_ry / maxf(1.0, sh_rx)))
		draw_circle(Vector2.ZERO, sh_rx, Color(0.0, 0.0, 0.0, 0.44 * air_ratio))
		if aura_strength > 0.01:
			var pulse := 0.85 + 0.16 * sin(_t * 4.5)
			draw_arc(Vector2.ZERO, sh_rx * 1.22 * pulse, 0.0, TAU, 36, Color(accent2.r, accent2.g, accent2.b, 0.38 * aura_strength * air_ratio), 3.0, true)
			var spin_ang := _t * 2.8
			draw_arc(Vector2.ZERO, sh_rx * 1.44, spin_ang, spin_ang + 1.6, 16, Color(accent.r, accent.g, accent.b, 0.55 * aura_strength * air_ratio), 2.8, true)
			draw_arc(Vector2.ZERO, sh_rx * 1.44, spin_ang + PI, spin_ang + PI + 1.6, 16, Color(accent2.r, accent2.g, accent2.b, 0.55 * aura_strength * air_ratio), 2.8, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		# 3. 速度风痕
		if state == "run" or state == "dash" or state == "combo":
			var dir_sign := 1.0 if flip_h else -1.0
			for w in _wind_lines:
				var wx := size.x * float(w["x"])
				var wy := size.y * float(w["y"])
				var wl := size.x * float(w["len"]) * (1.5 if state == "dash" else 1.0)
				var alpha := float(w["a"]) * (1.35 if state == "dash" else 0.92)
				draw_line(Vector2(wx, wy), Vector2(wx - dir_sign * wl, wy), Color(accent2.r, accent2.g, accent2.b, clampf(alpha, 0.0, 0.78)), 2.6 if state == "dash" else 1.8, true)

		# 4. 后层专属环绕物
		_draw_orbit_props(foot_pos + Vector2(0, -base_size.y * 0.48 + bob + air_offset), base_size, false)

		# 5. 动态拖影残影（dash / combo 自动生成）
		for s in _smear_trail:
			var p: float = float(s["t"]) / float(s["dur"])
			var stex: Texture2D = s["tex"]
			var sfr := maxi(1, int(s["frames"]))
			var sfw := float(stex.get_width()) / float(sfr)
			var sfh := float(stex.get_height())
			var ssc := minf(size.x * 0.92 / sfw, size.y * 0.86 / sfh)
			var sds := Vector2(sfw, sfh) * ssc
			var dir_x := (22.0 + 38.0 * p) * (1.0 if flip_h else -1.0)
			draw_set_transform(foot_pos + Vector2(dir_x, bob + air_offset), tilt, Vector2(-1.0 if flip_h else 1.0, 1.0))
			draw_texture_rect_region(stex, Rect2(-sds.x * 0.5, -sds.y, sds.x, sds.y), Rect2(float(s["frame"]) * sfw, 0.0, sfw, sfh), Color(accent2.r, accent2.g, accent2.b, (1.0 - p) * 0.42))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# 6. 绘制角色当前帧
	var src := Rect2(float(frame) * fw, 0.0, fw, fh)
	var draw_size := Vector2(base_size.x * sx, base_size.y * sy)
	var pivot := foot_pos + Vector2(0.0, bob + air_offset)
	draw_set_transform(pivot, tilt, Vector2(-1.0 if flip_h else 1.0, 1.0))
	var dst := Rect2(-draw_size.x * 0.5, -draw_size.y, draw_size.x, draw_size.y)
	var tint := Color(1, 1, 1, 1)
	if ghost_tint.a > 0.01:
		tint = ghost_tint
	elif _flash_t > 0.0 and _rim_mat == null:
		var fk := _flash_t / _flash_dur
		tint = Color(1.0 + fk * 2.0, 1.0 + fk * 2.0, 1.0 + fk * 2.0, 1.0)
	draw_texture_rect_region(sheet, dst, src, tint)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# 7. 前层专属环绕物
	if show_fx:
		_draw_orbit_props(foot_pos + Vector2(0, -base_size.y * 0.48 + bob + air_offset), base_size, true)


func _draw_orbit_props(center: Vector2, base_size: Vector2, front: bool) -> void:
	if not show_orbit_props or aura_strength <= 0.01:
		return
	var r := minf(base_size.x, base_size.y) * 0.56
	if hero_key == "wuxian":
		for i in 3:
			var ang := _t * (2.6 + float(i) * 0.55) + float(i) * TAU / 3.0
			if (sin(ang) >= 0.0) != front:
				continue
			var p := center + Vector2(cos(ang) * r * 1.15, sin(ang) * r * 0.30 + sin(_t * 2.5 + float(i)) * 8.0)
			draw_arc(p, 8.0 + float(i) * 1.2, 0.0, TAU, 18, Color(0.88, 0.95, 1.0, 0.82 * aura_strength), 2.4, true)
			draw_circle(p, 3.0, Color(0.45, 0.78, 1.0, 0.90 * aura_strength))
	elif hero_key == "luye":
		for i in 4:
			var ang := _t * 3.1 + float(i) * TAU * 0.25
			if (sin(ang) >= 0.0) != front:
				continue
			var p := center + Vector2(cos(ang) * r * 1.08, sin(ang) * r * 0.42)
			var tail := center + Vector2(cos(ang - 0.34) * r * 1.08, sin(ang - 0.34) * r * 0.42)
			var col := accent2 if i % 2 == 0 else accent
			draw_line(tail, p, Color(col.r, col.g, col.b, 0.62 * aura_strength), 2.2, true)
			draw_circle(p, 3.8, Color(col.r, col.g, col.b, 0.95 * aura_strength))
	else:
		for i in 3:
			var ang := _t * (2.2 + float(i) * 0.4) + float(i) * TAU / 3.0
			if (sin(ang) >= 0.0) != front:
				continue
			var p := center + Vector2(cos(ang) * r * 1.05, sin(ang) * r * 0.44 - absf(sin(_t * 3.2 + float(i))) * 10.0)
			if i == 0:
				draw_circle(p, 7.2, Color(0.06, 0.10, 0.10, 0.90 * aura_strength))
				draw_arc(p, 7.6, 0.0, TAU, 16, Color(accent2.r, accent2.g, accent2.b, 0.85 * aura_strength), 1.8, true)
				draw_circle(p + Vector2(-2.2, -0.8), 1.5, Color(1, 1, 1, 0.95))
				draw_circle(p + Vector2(2.2, -0.8), 1.5, Color(1, 1, 1, 0.95))
			else:
				draw_circle(p, 3.6, Color(accent2.r, accent2.g, accent2.b, 0.88 * aura_strength))
