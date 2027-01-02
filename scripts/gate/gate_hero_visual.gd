class_name GateHeroVisual
extends Node2D
## 角色视觉适配器（剑戟版）：封装 HeroAnim（小黑优先 CharacterRigV2，无限/鹿野走 SakugaActorV2），
## 脚底居中 Node2D 翻转，叠加瞬步青色残影、灵反金环、刀光闪帧、御金剑环与受击闪白。

var hero_key: String = "xiaohei_human"
var _pivot: Node2D
var _hero_anim: HeroAnim = null
var _fallback_mode: bool = false
var _facing: int = 1
var _scale_fx: Vector2 = Vector2.ONE
var _target_scale_fx: Vector2 = Vector2.ONE
var _flash_t: float = 0.0
var _flash_col: Color = Color.WHITE
var _crouching: bool = false
var _dashing: bool = false
var _parry_glow_t: float = 0.0
var _sword_aura_t: float = 0.0
var _afterimages: Array[Dictionary] = []
var _afterimage_cd: float = 0.0
var _t: float = 0.0
var _current_state: String = "idle"
var _accent: Color = GateArt.CYAN
var _accent2: Color = GateArt.GOLD
# 五段式跳跃与奔跑弹性视觉状态
var _tilt_rad: float = 0.0
var _target_tilt_rad: float = 0.0
var _bob_y: float = 0.0
var _takeoff_t: float = 0.0
var _double_jump_t: float = 0.0
var _double_jump_dir: float = 1.0
var _land_t: float = 0.0
var _land_heavy: bool = false
var _cloud_rings: Array[Dictionary] = []
var _wind_streaks: Array[Dictionary] = []
var _wind_cd: float = 0.0
var _air_state: String = "ground"  # ground / takeoff / rise / apex / double / fall / land


func setup(key: String) -> void:
	hero_key = key
	var meta: Dictionary = GameData.hero(key)
	_accent = meta.get("accent", GateArt.CYAN) as Color
	_accent2 = meta.get("accent2", GateArt.GOLD) as Color
	if _pivot == null:
		_pivot = Node2D.new()
		_pivot.name = "FootPivot"
		add_child(_pivot)
	if _hero_anim == null:
		_hero_anim = HeroAnim.new()
		_hero_anim.name = "HeroAnimAdapter"
		_hero_anim.size = Vector2(200, 228)
		_hero_anim.position = Vector2(-100, -206)
		_hero_anim.show_fx = false
		_hero_anim.aura_strength = 0.45
		_hero_anim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_pivot.add_child(_hero_anim)
	var opt_tex: Texture2D = GateArt.load_optional_tex("hero_%s" % key)
	if opt_tex != null:
		_hero_anim.visible = false
		_fallback_mode = true
	else:
		_hero_anim.visible = true
		_hero_anim.setup_hero(key, "idle", false, false)
		_hero_anim.set_scripted_mode(true)
		_fallback_mode = not _hero_anim._has_active_v2() and _hero_anim.current_texture() == null
	_current_state = "idle"
	_afterimages.clear()
	_cloud_rings.clear()
	_wind_streaks.clear()
	_tilt_rad = 0.0
	_target_tilt_rad = 0.0
	_bob_y = 0.0
	_takeoff_t = 0.0
	_double_jump_t = 0.0
	_land_t = 0.0
	_air_state = "ground"


func play_action(state_name: String, is_loop: bool = true, force: bool = false) -> bool:
	if _current_state == state_name and not force:
		if _hero_anim != null and _hero_anim.visible:
			return _hero_anim.get_effective_state() == state_name
		return true
	var accepted: bool = true
	if _hero_anim != null and _hero_anim.visible:
		accepted = _hero_anim.play_state(state_name, is_loop, -1.0, force)
	if accepted:
		_current_state = state_name
	return accepted


func get_effective_state() -> String:
	if _hero_anim != null and _hero_anim.visible:
		return _hero_anim.get_effective_state()
	return _current_state


func set_air_phase(phase: String, vy: float = 0.0) -> void:
	if _hero_anim != null and _hero_anim.visible:
		_hero_anim.set_air_phase(phase, vy)


func set_facing(dir: int) -> void:
	_facing = -1 if dir < 0 else 1


func set_flags(crouching: bool, dashing: bool, parry_window: bool, sword_aura: bool) -> void:
	_crouching = crouching
	_dashing = dashing
	if parry_window:
		_parry_glow_t = maxf(_parry_glow_t, 0.08)
	if sword_aura:
		_sword_aura_t = maxf(_sword_aura_t, 0.08)


func trigger_takeoff() -> void:
	_takeoff_t = 0.14
	_double_jump_t = 0.0
	_land_t = 0.0
	_air_state = "takeoff"
	_scale_fx = Vector2(0.84, 1.22)
	_target_scale_fx = Vector2(0.93, 1.09)
	if _hero_anim != null and _hero_anim.visible:
		_hero_anim.set_air_phase("rise", -620.0)


func trigger_double_jump() -> void:
	_double_jump_t = 0.26
	_double_jump_dir = float(_facing)
	_takeoff_t = 0.0
	_air_state = "double"
	_scale_fx = Vector2(0.84, 1.22)
	_target_scale_fx = Vector2.ONE
	# 切入腾空提膝跃起姿态（小黑走动态骨骼提膝，无限/鹿野走 Profile 跃起关键帧）
	if _hero_anim != null and _hero_anim.visible:
		_hero_anim.set_air_phase("rise", -560.0)
		if _hero_anim.play_state("jump", true, -1.0, true):
			_current_state = "jump"
	# 两层明晰的青白水墨「踏云扩散环」
	_cloud_rings.append({"pos": Vector2(0.0, 2.0), "t": 0.0, "delay": 0.0, "dur": 0.38, "r": 84.0, "drop": 8.0})
	_cloud_rings.append({"pos": Vector2(0.0, 12.0), "t": 0.0, "delay": 0.06, "dur": 0.42, "r": 112.0, "drop": 22.0})
	# 5 道竖向上冲风丝粒子
	for i in 5:
		_wind_streaks.append({
			"pos": Vector2(-48.0 + float(i) * 24.0, randf_range(-16.0, 18.0)),
			"len": randf_range(38.0, 62.0),
			"t": 0.0,
			"dur": 0.32,
		})
	# 3 道快速淡出的青色轻功残影
	for i in 3:
		_afterimages.append({
			"offset": Vector2(-float(_facing) * float(i) * 20.0, float(i + 1) * 28.0),
			"facing": _facing,
			"t": float(i) * 0.03,
			"dur": 0.30,
			"col": GateArt.CYAN,
		})


func trigger_landing(impact_vy: float) -> void:
	_land_heavy = impact_vy >= 540.0
	_land_t = 0.18 if _land_heavy else 0.12
	_takeoff_t = 0.0
	_double_jump_t = 0.0
	_air_state = "land"
	if _land_heavy:
		_scale_fx = Vector2(1.26, 0.74)
	else:
		_scale_fx = Vector2(1.12, 0.88)
	if _hero_anim != null and _hero_anim.visible:
		_hero_anim.set_air_phase("land", 0.0)


func get_air_visual_state() -> String:
	return _air_state


func trigger_parry_flash() -> void:
	_parry_glow_t = 0.32
	trigger_flash(GateArt.GOLD, 0.16)
	squash_stretch(1.24, 0.86)


func squash_stretch(sx: float, sy: float) -> void:
	_scale_fx = Vector2(sx, sy)


func trigger_flash(color: Color = Color.WHITE, dur: float = 0.16) -> void:
	_flash_t = maxf(_flash_t, dur)
	_flash_col = color
	if _hero_anim != null and _hero_anim.visible:
		_hero_anim.flash_hit(color, dur)


func tick(delta: float, invuln_blink: bool, vel: Vector2 = Vector2.ZERO, on_floor: bool = true) -> void:
	_t += delta
	_flash_t = maxf(0.0, _flash_t - delta)
	_parry_glow_t = maxf(0.0, _parry_glow_t - delta)
	_sword_aura_t = maxf(0.0, _sword_aura_t - delta)
	_afterimage_cd = maxf(0.0, _afterimage_cd - delta)
	_takeoff_t = maxf(0.0, _takeoff_t - delta)
	_double_jump_t = maxf(0.0, _double_jump_t - delta)
	_land_t = maxf(0.0, _land_t - delta)
	_wind_cd = maxf(0.0, _wind_cd - delta)

	# 瞬步青色残影
	if _dashing and _afterimage_cd <= 0.0:
		_afterimage_cd = 0.032
		_afterimages.append({"offset": Vector2.ZERO, "facing": _facing, "t": 0.0, "dur": 0.22, "col": GateArt.CYAN})
	for i in range(_afterimages.size() - 1, -1, -1):
		var ai: Dictionary = _afterimages[i] as Dictionary
		var nt: float = float(ai["t"]) + delta
		var off: Vector2 = ai["offset"] as Vector2
		off.x -= float(ai["facing"]) * (180.0 if _dashing else 60.0) * delta
		ai["t"] = nt
		ai["offset"] = off
		if nt >= float(ai["dur"]):
			_afterimages.remove_at(i)

	# 踏云气环更新（支持延迟展开的第二圈）
	for i in range(_cloud_rings.size() - 1, -1, -1):
		var cr: Dictionary = _cloud_rings[i] as Dictionary
		var dly: float = float(cr.get("delay", 0.0))
		if dly > 0.0:
			cr["delay"] = maxf(0.0, dly - delta)
			continue
		var nt: float = float(cr["t"]) + delta
		cr["t"] = nt
		if nt >= float(cr["dur"]):
			_cloud_rings.remove_at(i)

	# 下落风丝更新
	if not on_floor and vel.y > 220.0 and _wind_cd <= 0.0:
		_wind_cd = 0.055
		_wind_streaks.append({
			"pos": Vector2(randf_range(-40.0, 40.0), randf_range(-118.0, -34.0)),
			"len": randf_range(22.0, 38.0),
			"t": 0.0,
			"dur": 0.22,
		})
	for i in range(_wind_streaks.size() - 1, -1, -1):
		var ws: Dictionary = _wind_streaks[i] as Dictionary
		var nt: float = float(ws["t"]) + delta
		var wp: Vector2 = ws["pos"] as Vector2
		wp.y -= 210.0 * delta
		ws["t"] = nt
		ws["pos"] = wp
		if nt >= float(ws["dur"]):
			_wind_streaks.remove_at(i)

	# 五段式姿态目标缩放、倾角与起伏（直身轻功踏云，无僵硬 360° 全身旋转）
	var spd_ratio: float = clampf(vel.x / 365.0, -1.0, 1.0)
	if _dashing:
		_air_state = "dash"
		_target_scale_fx = Vector2(1.24, 0.82)
		_target_tilt_rad = float(_facing) * deg_to_rad(9.5)
		_bob_y = lerpf(_bob_y, 0.0, minf(1.0, delta * 18.0))
	elif _crouching:
		_air_state = "crouch"
		_target_scale_fx = Vector2(1.16, 0.74)
		_target_tilt_rad = 0.0
		_bob_y = lerpf(_bob_y, 0.0, minf(1.0, delta * 18.0))
	elif not on_floor:
		if _hero_anim != null and _hero_anim.visible:
			var ph_s: String = "rise" if vel.y < -90.0 else ("fall" if vel.y > 90.0 else "apex")
			_hero_anim.set_air_phase(ph_s, vel.y)
		if vel.y < -220.0 and _wind_cd <= 0.0:
			_wind_cd = 0.065
			_wind_streaks.append({
				"pos": Vector2(randf_range(-42.0, 42.0), randf_range(-34.0, 12.0)),
				"len": randf_range(24.0, 40.0),
				"t": 0.0,
				"dur": 0.22,
			})
		if _double_jump_t > 0.0:
			_air_state = "double"
			var p: float = 1.0 - _double_jump_t / 0.24
			_target_scale_fx = Vector2(0.86, 1.20).lerp(Vector2.ONE, clampf(p * 1.5, 0.0, 1.0))
			# 直身轻功微倾（最大 ±8.5°），不再做全身 360° 刚性转圈
			_target_tilt_rad = spd_ratio * deg_to_rad(8.5)
		elif _takeoff_t > 0.0:
			_air_state = "takeoff"
			_target_scale_fx = Vector2(0.88, 1.15)
			_target_tilt_rad = spd_ratio * deg_to_rad(8.0)
		elif absf(vel.y) < 95.0:
			_air_state = "apex"
			_target_scale_fx = Vector2(1.04, 0.96)
			_target_tilt_rad = lerpf(_target_tilt_rad, 0.0, minf(1.0, delta * 14.0))
		elif vel.y < 0.0:
			_air_state = "rise"
			var up_f: float = clampf(-vel.y / 620.0, 0.0, 1.0)
			_target_scale_fx = Vector2(1.0 - up_f * 0.08, 1.0 + up_f * 0.10)
			_target_tilt_rad = spd_ratio * deg_to_rad(8.5)
		else:
			_air_state = "fall"
			var dn_f: float = clampf(vel.y / 720.0, 0.0, 1.0)
			_target_scale_fx = Vector2(1.0 - dn_f * 0.09, 1.0 + dn_f * 0.11)
			_target_tilt_rad = spd_ratio * deg_to_rad(6.0)
		_bob_y = lerpf(_bob_y, 0.0, minf(1.0, delta * 14.0))
	else:
		if _land_t > 0.0:
			_air_state = "land"
			_target_scale_fx = Vector2.ONE
			_target_tilt_rad = 0.0
			_bob_y = lerpf(_bob_y, 0.0, minf(1.0, delta * 20.0))
		elif absf(vel.x) > 36.0:
			_air_state = "ground"
			_target_scale_fx = Vector2(1.0 + sin(_t * 14.0) * 0.03, 1.0 - sin(_t * 14.0) * 0.035)
			_target_tilt_rad = spd_ratio * deg_to_rad(4.8)
			_bob_y = absf(sin(_t * 14.0)) * -5.2
		else:
			_air_state = "ground"
			_target_scale_fx = Vector2(1.0, 1.0 + sin(_t * 3.2) * 0.018)
			_target_tilt_rad = 0.0
			_bob_y = lerpf(_bob_y, 0.0, minf(1.0, delta * 12.0))

	var lerp_rate: float = 18.0 if _takeoff_t > 0.0 or _land_t > 0.0 or _double_jump_t > 0.0 else 13.0
	_scale_fx = _scale_fx.lerp(_target_scale_fx, minf(1.0, delta * lerp_rate))
	_tilt_rad = lerpf(_tilt_rad, _target_tilt_rad, minf(1.0, delta * 14.0))
	if _pivot != null:
		_pivot.scale = Vector2(float(_facing) * _scale_fx.x, _scale_fx.y)
		_pivot.position = Vector2(0.0, _bob_y)
		_pivot.rotation = _tilt_rad
		if invuln_blink and not _dashing:
			_pivot.modulate.a = 0.45 if (int(_t * 18.0) % 2 == 0) else 0.95
		else:
			_pivot.modulate.a = 1.0
	queue_redraw()


func _draw() -> void:
	# 脚底柔影（等比放大并严格贴合地面，起跳微缩小）
	var sh_scale: float = 0.88 if _air_state == "land" else 1.0
	if _air_state != "ground" and _air_state != "land" and _air_state != "crouch":
		sh_scale = 0.70
	GateArt.draw_ink_blob(self, Vector2(0.0, 3.0), 46.0 * sh_scale, 11.0 * sh_scale, Color(0.0, 0.0, 0.0, 0.44 * sh_scale), Color(0.0, 0.0, 0.0, 0.0))
	# 夜雨冷色边缘高光（柔光背衬，让主角在暗绿竹林背景下立体清晰）
	var rim_a: float = 0.14 if not _dashing else 0.24
	GateArt.draw_ink_blob(self, Vector2(0.0, -88.0), 56.0, 86.0, Color(GateArt.CYAN.r, GateArt.CYAN.g, GateArt.CYAN.b, rim_a * 0.45), Color(0.0, 0.0, 0.0, 0.0))
	draw_arc(Vector2(0.0, -90.0), 62.0, -PI * 0.78, -PI * 0.22, 20, Color(0.76, 0.97, 0.96, 0.22), 2.4, true)
	# 踏云气环（二段跳：2 圈明晰青白双弧依次扩散并微向下落）
	for cr_v in _cloud_rings:
		var cr: Dictionary = cr_v as Dictionary
		if float(cr.get("delay", 0.0)) > 0.0:
			continue
		var ratio: float = clampf(float(cr["t"]) / maxf(0.01, float(cr["dur"])), 0.0, 1.0)
		var ease_r: float = 1.0 - pow(1.0 - ratio, 2.2)
		var rx: float = float(cr["r"]) * (0.32 + 0.92 * ease_r)
		var ry: float = rx * 0.28
		var a: float = (1.0 - ratio) * 0.96
		var cp: Vector2 = (cr["pos"] as Vector2) + Vector2(0.0, float(cr.get("drop", 0.0)) * ratio)
		# 柔和踏云填充雾
		GateArt.draw_ink_blob(self, cp, rx, ry, Color(0.76, 0.98, 0.96, a * 0.26), Color(0, 0, 0, 0))
		# 外层明晰青白粗弧 + 内层亮白核心弧
		var outer_pts := PackedVector2Array()
		var inner_pts := PackedVector2Array()
		for k in 33:
			var ang: float = float(k) * (TAU / 32.0)
			outer_pts.append(cp + Vector2(cos(ang) * rx, sin(ang) * ry))
			inner_pts.append(cp + Vector2(cos(ang) * rx * 0.72, sin(ang) * ry * 0.72))
		draw_polyline(outer_pts, Color(GateArt.CYAN.r, GateArt.CYAN.g, GateArt.CYAN.b, a), 3.8 * (1.0 - ratio * 0.35), true)
		draw_polyline(inner_pts, Color(GateArt.PAPER_WHITE.r, GateArt.PAPER_WHITE.g, GateArt.PAPER_WHITE.b, a * 0.94), 2.6 * (1.0 - ratio * 0.35), true)
	# 瞬步 & 二段跳青色残影
	for ai_v in _afterimages:
		var ai: Dictionary = ai_v as Dictionary
		var ratio: float = clampf(float(ai["t"]) / maxf(0.01, float(ai["dur"])), 0.0, 1.0)
		var off: Vector2 = ai["offset"] as Vector2
		var base_c: Color = ai.get("col", GateArt.CYAN) as Color
		var col: Color = Color(base_c.r, base_c.g, base_c.b, (1.0 - ratio) * 0.48)
		GateArt.draw_ink_blob(self, off + Vector2(0.0, -68.0), 34.0, 58.0, col, Color(GateArt.PAPER_WHITE.r, GateArt.PAPER_WHITE.g, GateArt.PAPER_WHITE.b, (1.0 - ratio) * 0.52))
	# 上扬/下落风丝
	for ws_v in _wind_streaks:
		var ws: Dictionary = ws_v as Dictionary
		var ratio: float = clampf(float(ws["t"]) / maxf(0.01, float(ws["dur"])), 0.0, 1.0)
		var wp: Vector2 = ws["pos"] as Vector2
		var wl: float = float(ws["len"])
		draw_line(wp, wp + Vector2(0.0, -wl), Color(GateArt.PAPER_WHITE.r, GateArt.PAPER_WHITE.g, GateArt.PAPER_WHITE.b, (1.0 - ratio) * 0.72), 2.4, true)
	# 若缺少贴图（纯程序化兜底）绘制角色剪影
	if _fallback_mode:
		var body_col: Color = _accent
		var body_h: float = 114.0 if not _crouching else 74.0
		GateArt.draw_ink_blob(self, Vector2(0.0, -body_h * 0.5), 38.0, body_h * 0.52, body_col, _accent2)
		draw_circle(Vector2(float(_facing) * 12.0, -body_h * 0.72), 9.0, GateArt.PAPER_WHITE)
		draw_circle(Vector2(float(_facing) * 15.0, -body_h * 0.72), 4.2, GateArt.INK_DARK)
	# 灵反窗口/成功青金锐环（不遮挡角色轮廓）
	if _parry_glow_t > 0.0:
		var pa: float = clampf(_parry_glow_t * 3.5, 0.0, 1.0)
		draw_arc(Vector2(0.0, -76.0), 74.0 + (1.0 - pa) * 26.0, 0.0, TAU, 32, Color(GateArt.CYAN.r, GateArt.CYAN.g, GateArt.CYAN.b, pa * 0.88), 3.2, true)
		draw_arc(Vector2(0.0, -76.0), 64.0 + (1.0 - pa) * 18.0, -0.8, 2.2, 18, Color(GateArt.GOLD.r, GateArt.GOLD.g, GateArt.GOLD.b, pa * 0.94), 2.6, true)
	# 无限 · 御金剑环环绕飞剑
	if _sword_aura_t > 0.0:
		for i in 4:
			var ang: float = _t * 7.5 + float(i) * (TAU * 0.25)
			var sp: Vector2 = Vector2(cos(ang) * 108.0, -76.0 + sin(ang) * 38.0)
			var dir: Vector2 = Vector2(-sin(ang), cos(ang) * 0.35).normalized()
			draw_line(sp - dir * 22.0, sp + dir * 26.0, GateArt.PAPER_WHITE, 4.8, true)
			draw_line(sp - dir * 16.0, sp + dir * 22.0, GateArt.GOLD, 2.4, true)
	# 受击/灵反轻闪遮罩
	if _flash_t > 0.0:
		draw_circle(Vector2(0.0, -76.0), 54.0, Color(_flash_col.r, _flash_col.g, _flash_col.b, minf(0.32, _flash_t * 2.2)))

