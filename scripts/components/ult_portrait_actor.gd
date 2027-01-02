class_name UltPortraitActor
extends Control
## 四层纵深动态奥义立绘组件（可复用于数学战斗 3.85s 演出与众生之门 1.2s–1.4s 快节奏演出）：
## 1. 后景灵气层（高速定向速度线 + 扩张水墨灵压环）
## 2. 双层残影回声层（2 张时间延迟 + 微放大偏移 Additive 发光立绘副本）
## 3. 主动态立绘层（挂载 ult_portrait_flow.gdshader + 切入弹冲 / 蓄势活态 / 爆发前冲三段运镜）
## 4. 前景氛围层（立绘身前飞掠的专属粒子：空间裂晶 / 剑意光丝 / 翡翠竹叶 / 灵动光斑）
## 全部由可暂停 delta 驱动，严禁阻塞式 await。

const SHADER_PATH := "res://assets/shaders/ult_portrait_flow.gdshader"

var hero_key: String = "xiaohei_human"
var total_dur: float = 3.2
var slide_from_right: bool = true
var fast_mode: bool = false
var _accent: Color = Color(0.37, 0.92, 0.83)
var _accent2: Color = Color(1.0, 0.80, 0.42)
var _tex: Texture2D = null
var _mat: ShaderMaterial = null

var _back_layer: Node2D = null
var _echo_b: TextureRect = null
var _echo_a: TextureRect = null
var _main_rect: TextureRect = null
var _front_layer: Node2D = null

var _t: float = 0.0
var _active: bool = false
var _base_size: Vector2 = Vector2(460.0, 560.0)
var _rest_pos: Vector2 = Vector2.ZERO
var _pose_history: Array[Dictionary] = []
var _front_particles: Array[Dictionary] = []
var _speed_lines: Array[Dictionary] = []
var _cur_aberration: float = 0.0
var _cur_glint: float = -0.6
var _cur_flash: float = 0.0


func setup(key: String, draw_size: Vector2, duration: float = 3.2, from_right: bool = true, is_fast: bool = false) -> void:
	hero_key = key
	_base_size = draw_size
	total_dur = maxf(0.45, duration)
	slide_from_right = from_right
	fast_mode = is_fast
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = draw_size
	_resolve_hero_theme()
	_load_portrait_texture()
	_build_layers()
	_seed_particles()
	_active = true
	_t = 0.0
	_pose_history.clear()
	_apply_choreography(0.0)


func _resolve_hero_theme() -> void:
	var meta: Dictionary = GameData.hero(hero_key)
	_accent = meta.get("accent2", Color(0.37, 0.92, 0.83)) as Color
	_accent2 = meta.get("accent", Color(0.13, 0.77, 0.37)) as Color
	match hero_key:
		"wuxian":
			_accent = Color(1.0, 0.82, 0.40)
			_accent2 = Color(0.46, 0.86, 1.0)
		"luye":
			_accent = Color(0.40, 0.96, 0.74)
			_accent2 = Color(0.92, 0.99, 0.96)
		"xiaohei_cat":
			_accent = Color(0.98, 0.86, 0.34)
			_accent2 = Color(0.32, 0.92, 0.56)
		_:
			_accent = Color(0.38, 0.94, 0.86)
			_accent2 = Color(0.06, 0.22, 0.22)


func _load_portrait_texture() -> void:
	var ult_path: String = "res://assets/images/ult_%s.png" % hero_key
	if ResourceLoader.exists(ult_path):
		_tex = load(ult_path) as Texture2D
		return
	var idle_path: String = "res://assets/images/%s_idle.png" % hero_key
	if ResourceLoader.exists(idle_path):
		_tex = load(idle_path) as Texture2D
		return
	_tex = null


func _build_layers() -> void:
	for ch in get_children():
		ch.queue_free()

	# 1. 后景灵气层（定向速度线 + 扩张灵压环）
	_back_layer = Node2D.new()
	_back_layer.name = "UltPortraitBack"
	_back_layer.draw.connect(_draw_back_layer)
	add_child(_back_layer)

	# 2. 双层 Additive 残影回声层
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	_echo_b = TextureRect.new()
	_echo_b.name = "UltEchoB"
	_echo_b.texture = _tex
	_echo_b.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_echo_b.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_echo_b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_echo_b.size = _base_size
	_echo_b.pivot_offset = Vector2(_base_size.x * 0.50, _base_size.y * 0.30)
	_echo_b.material = add_mat
	_echo_b.modulate = Color(_accent2.r, _accent2.g, _accent2.b, 0.0)
	add_child(_echo_b)

	_echo_a = TextureRect.new()
	_echo_a.name = "UltEchoA"
	_echo_a.texture = _tex
	_echo_a.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_echo_a.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_echo_a.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_echo_a.size = _base_size
	_echo_a.pivot_offset = Vector2(_base_size.x * 0.50, _base_size.y * 0.30)
	_echo_a.material = add_mat
	_echo_a.modulate = Color(_accent.r, _accent.g, _accent.b, 0.0)
	add_child(_echo_a)

	# 3. 主动态立绘层（护脸风动流光着色器）
	_main_rect = TextureRect.new()
	_main_rect.name = "UltPortraitMain"
	_main_rect.texture = _tex
	_main_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_main_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_main_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_main_rect.size = _base_size
	_main_rect.pivot_offset = Vector2(_base_size.x * 0.50, _base_size.y * 0.30)
	if ResourceLoader.exists(SHADER_PATH):
		_mat = ShaderMaterial.new()
		_mat.shader = load(SHADER_PATH) as Shader
		_mat.set_shader_parameter("u_time", 0.0)
		_mat.set_shader_parameter("u_glint_pos", -0.6)
		_mat.set_shader_parameter("u_glint_color", Vector3(_accent.r, _accent.g, _accent.b))
		_mat.set_shader_parameter("u_flash_strength", 0.0)
		_mat.set_shader_parameter("u_aberration", 0.0)
		_mat.set_shader_parameter("u_flow_amp", 0.011 if fast_mode else 0.0085)
		_mat.set_shader_parameter("u_focus_center", Vector2(0.5, 0.30))
		_mat.set_shader_parameter("u_breathe_amp", 0.008)
		_main_rect.material = _mat
	add_child(_main_rect)

	# 4. 前景氛围层（掠过身前的专属粒子与星闪）
	_front_layer = Node2D.new()
	_front_layer.name = "UltPortraitFront"
	_front_layer.draw.connect(_draw_front_layer)
	add_child(_front_layer)


func _seed_particles() -> void:
	_front_particles.clear()
	_speed_lines.clear()
	var dir_s: float = -1.0 if slide_from_right else 1.0
	for i in 12:
		_speed_lines.append({
			"y": randf_range(0.08, 0.92) * _base_size.y,
			"len": randf_range(120.0, 260.0),
			"spd": randf_range(820.0, 1480.0) * dir_s,
			"x": randf_range(-160.0, _base_size.x + 160.0),
			"w": randf_range(1.6, 3.6),
			"a": randf_range(0.22, 0.56),
		})
	var pcount: int = 16 if fast_mode else 22
	for i in pcount:
		_front_particles.append({
			"pos": Vector2(randf_range(-60.0, _base_size.x + 60.0), randf_range(0.0, _base_size.y)),
			"vel": Vector2(randf_range(210.0, 480.0) * dir_s, randf_range(-130.0, 65.0)),
			"sz": randf_range(6.0, 14.0),
			"rot": randf_range(0.0, TAU),
			"col": _accent if i % 3 != 0 else Color.WHITE,
			"is_star": (i % 5 == 0),
		})


func tick(delta: float) -> void:
	if not _active:
		return
	_t += delta
	_apply_choreography(delta)


func _process(delta: float) -> void:
	if not _active or not is_visible_in_tree():
		return
	# 兼容单独挂载或由外部显式 tick() 驱动（避免双倍推进）
	if has_meta("__manual_tick"):
		return
	tick(delta)


func set_manual_tick(enabled: bool) -> void:
	set_meta("__manual_tick", enabled)


func _apply_choreography(delta: float) -> void:
	var p: float = clampf(_t / maxf(0.05, total_dur), 0.0, 1.0)
	var dir_sign: float = 1.0 if slide_from_right else -1.0

	var offset_x: float = 0.0
	var offset_y: float = 0.0
	var sc: Vector2 = Vector2.ONE
	var rot_deg: float = 0.0
	var alpha: float = 1.0
	var glint_pos: float = -0.6
	var flash_v: float = 0.0
	var aberr: float = 0.0

	if p < 0.18:
		# ① 切入弹冲：高速滑入 + 横向动态拉伸 + 过冲微回弹
		var q: float = p / 0.18
		var ease_out: float = 1.0 - pow(1.0 - q, 3.0)
		var overshoot: float = sin(q * PI) * 0.09
		offset_x = dir_sign * (1.0 - ease_out) * (_base_size.x * 0.62) - dir_sign * sin(q * PI) * 22.0
		sc = Vector2(1.16 - ease_out * 0.16 + overshoot, 0.90 + ease_out * 0.10)
		rot_deg = dir_sign * (1.0 - ease_out) * 6.5
		alpha = clampf(q * 2.1, 0.0, 1.0)
		glint_pos = -0.55
		aberr = (1.0 - ease_out) * 0.0055
	elif p < 0.68:
		# ② 蓄势活态（持续动态，绝不静止）：推近 1.00 -> 1.12 + 呼吸起伏 + 重心微摆 + 高光扫光
		var q: float = (p - 0.18) / 0.50
		var zoom: float = lerpf(1.00, 1.12, q)
		var breath: float = sin(_t * (6.2 if fast_mode else 3.8))
		offset_x = sin(_t * (3.2 if fast_mode else 1.8)) * 7.5
		offset_y = breath * 6.5
		sc = Vector2(zoom + breath * 0.012, zoom - breath * 0.010)
		rot_deg = sin(_t * (2.6 if fast_mode else 1.4)) * 2.1
		alpha = 1.0
		glint_pos = lerpf(-0.45, 1.55, q)
		flash_v = maxf(0.0, sin(q * PI)) * 0.16
		aberr = 0.0012 * absf(sin(q * PI * 2.0))
	else:
		# ③ 爆发前冲：微缩蓄力 (0.97) -> 骤然前冲放大 (1.20) + RGB 色散与闪白脉冲
		var q: float = (p - 0.68) / 0.32
		if q < 0.24:
			var c_q: float = q / 0.24
			var coil: float = lerpf(1.12, 0.97, c_q)
			sc = Vector2(coil * 1.03, coil * 0.97)
			offset_x = dir_sign * 14.0 * c_q
			rot_deg = dir_sign * 2.5 * c_q
			glint_pos = 1.55
			flash_v = c_q * 0.22
			aberr = c_q * 0.003
		else:
			var b_q: float = (q - 0.24) / 0.76
			var ease_b: float = 1.0 - pow(1.0 - b_q, 3.0)
			var surge: float = lerpf(0.97, 1.20, ease_b)
			sc = Vector2(surge, surge)
			offset_x = lerpf(dir_sign * 14.0, -dir_sign * 34.0, ease_b)
			offset_y = lerpf(0.0, -10.0, ease_b)
			rot_deg = lerpf(dir_sign * 2.5, -dir_sign * 2.2, ease_b)
			glint_pos = lerpf(-0.30, 1.60, ease_b)
			flash_v = clampf((1.0 - b_q * 1.2) * 0.85, 0.0, 0.85)
			aberr = clampf(sin(b_q * PI) * 0.012, 0.0, 0.014)
		if fast_mode and q > 0.58:
			alpha = clampf(1.0 - (q - 0.58) / 0.42, 0.0, 1.0)

	_cur_aberration = aberr
	_cur_glint = glint_pos
	_cur_flash = flash_v

	# 更新主立绘变换与 Shader 参数
	if _main_rect != null:
		_main_rect.position = _rest_pos + Vector2(offset_x, offset_y)
		_main_rect.scale = sc
		_main_rect.rotation_degrees = rot_deg
		_main_rect.modulate.a = alpha
	if _mat != null:
		_mat.set_shader_parameter("u_time", _t * (1.8 if fast_mode else 1.25))
		_mat.set_shader_parameter("u_glint_pos", glint_pos)
		_mat.set_shader_parameter("u_flash_strength", flash_v)
		_mat.set_shader_parameter("u_aberration", aberr)

	# 维护 2 层延迟残影回声队列
	_pose_history.push_front({"pos": _rest_pos + Vector2(offset_x, offset_y), "sc": sc, "rot": rot_deg, "a": alpha})
	while _pose_history.size() > 8:
		_pose_history.pop_back()
	if _echo_a != null and _pose_history.size() >= 3:
		var ha: Dictionary = _pose_history[2] as Dictionary
		_echo_a.position = (ha["pos"] as Vector2) + Vector2(dir_sign * 14.0, -4.0)
		_echo_a.scale = (ha["sc"] as Vector2) * 1.045
		_echo_a.rotation_degrees = float(ha["rot"])
		_echo_a.modulate = Color(_accent.r, _accent.g, _accent.b, float(ha["a"]) * (0.42 if p < 0.72 else 0.56))
	if _echo_b != null and _pose_history.size() >= 6:
		var hb: Dictionary = _pose_history[5] as Dictionary
		_echo_b.position = (hb["pos"] as Vector2) + Vector2(dir_sign * 30.0, -9.0)
		_echo_b.scale = (hb["sc"] as Vector2) * 1.095
		_echo_b.rotation_degrees = float(hb["rot"])
		_echo_b.modulate = Color(_accent2.r, _accent2.g, _accent2.b, float(hb["a"]) * 0.28)

	# 更新前后景粒子与速度线
	for ln_v in _speed_lines:
		var ln: Dictionary = ln_v as Dictionary
		var nx: float = float(ln["x"]) + float(ln["spd"]) * delta
		if nx < -320.0:
			nx = _base_size.x + 240.0
		elif nx > _base_size.x + 320.0:
			nx = -240.0
		ln["x"] = nx
	for fp_v in _front_particles:
		var fp: Dictionary = fp_v as Dictionary
		var pos: Vector2 = (fp["pos"] as Vector2) + (fp["vel"] as Vector2) * delta
		if pos.x < -120.0:
			pos.x = _base_size.x + 100.0
			pos.y = randf_range(0.0, _base_size.y)
		elif pos.x > _base_size.x + 120.0:
			pos.x = -100.0
			pos.y = randf_range(0.0, _base_size.y)
		if pos.y < -80.0 or pos.y > _base_size.y + 80.0:
			pos.y = randf_range(0.0, _base_size.y)
		fp["pos"] = pos
		fp["rot"] = float(fp["rot"]) + delta * 3.8

	if _back_layer != null:
		_back_layer.queue_redraw()
	if _front_layer != null:
		_front_layer.queue_redraw()


func _draw_back_layer() -> void:
	if _back_layer == null:
		return
	var p: float = clampf(_t / maxf(0.05, total_dur), 0.0, 1.0)
	var vis_a: float = clampf(p * 4.5, 0.0, 1.0) * (1.0 if not fast_mode else (1.0 - clampf((p - 0.80) / 0.20, 0.0, 1.0)))
	var center: Vector2 = _base_size * Vector2(0.5, 0.46)
	# 扩张水墨灵压环
	var r1: float = fmod(_t * (260.0 if fast_mode else 150.0), _base_size.x * 0.72) + 46.0
	var a1: float = (1.0 - r1 / (_base_size.x * 0.78)) * 0.48 * vis_a
	if a1 > 0.01:
		_back_layer.draw_arc(center, r1, 0.0, TAU, 40, Color(_accent.r, _accent.g, _accent.b, a1), 3.6, true)
		_back_layer.draw_arc(center, r1 * 0.78, 0.0, TAU, 36, Color(_accent2.r, _accent2.g, _accent2.b, a1 * 0.72), 2.4, true)
	# 定向速度线
	for ln_v in _speed_lines:
		var ln: Dictionary = ln_v as Dictionary
		var lx: float = float(ln["x"])
		var ly: float = float(ln["y"])
		var ll: float = float(ln["len"])
		_back_layer.draw_line(Vector2(lx, ly), Vector2(lx + ll, ly - 10.0), Color(_accent.r, _accent.g, _accent.b, float(ln["a"]) * vis_a * 0.65), float(ln["w"]), true)


func _draw_front_layer() -> void:
	if _front_layer == null:
		return
	var p: float = clampf(_t / maxf(0.05, total_dur), 0.0, 1.0)
	var vis_a: float = clampf(p * 4.5, 0.0, 1.0) * (1.0 if not fast_mode else (1.0 - clampf((p - 0.80) / 0.20, 0.0, 1.0)))
	for fp_v in _front_particles:
		var fp: Dictionary = fp_v as Dictionary
		var pos: Vector2 = fp["pos"] as Vector2
		var sz: float = float(fp["sz"])
		var rot: float = float(fp["rot"])
		var col: Color = fp["col"] as Color
		var ca: Color = Color(col.r, col.g, col.b, vis_a * 0.86)
		if bool(fp["is_star"]):
			_front_layer.draw_colored_polygon(PackedVector2Array([
				pos + Vector2(0, -sz * 1.3), pos + Vector2(sz * 0.28, 0),
				pos + Vector2(0, sz * 1.3), pos + Vector2(-sz * 0.28, 0),
			]), ca)
			_front_layer.draw_colored_polygon(PackedVector2Array([
				pos + Vector2(-sz * 1.3, 0), pos + Vector2(0, -sz * 0.28),
				pos + Vector2(sz * 1.3, 0), pos + Vector2(0, sz * 0.28),
			]), ca)
		elif hero_key == "wuxian":
			# 剑意光丝
			var d := Vector2(cos(-0.26), sin(-0.26))
			_front_layer.draw_line(pos - d * sz * 1.8, pos + d * sz * 1.8, ca, 2.6, true)
		elif hero_key == "luye":
			# 翡翠疾风竹叶
			var d := Vector2(cos(rot), sin(rot))
			var n := Vector2(-d.y, d.x)
			_front_layer.draw_colored_polygon(PackedVector2Array([
				pos - d * sz, pos + n * (sz * 0.34), pos + d * sz, pos - n * (sz * 0.34),
			]), ca)
		elif hero_key == "xiaohei_cat":
			# 灵动光斑
			_front_layer.draw_circle(pos, sz * 0.65, Color(col.r, col.g, col.b, vis_a * 0.35))
			_front_layer.draw_circle(pos, sz * 0.32, ca)
		else:
			# 空间裂晶
			var d := Vector2(cos(rot), sin(rot))
			var n := Vector2(-d.y, d.x)
			_front_layer.draw_colored_polygon(PackedVector2Array([
				pos + d * sz * 1.1, pos + n * (sz * 0.42), pos - d * sz * 0.9, pos - n * (sz * 0.42),
			]), ca)


func get_main_scale() -> Vector2:
	return _main_rect.scale if _main_rect != null else Vector2.ONE


func get_main_position() -> Vector2:
	return _main_rect.position if _main_rect != null else Vector2.ZERO


func get_main_rotation() -> float:
	return _main_rect.rotation_degrees if _main_rect != null else 0.0


func get_shader_param(param: String) -> Variant:
	if _mat == null:
		return null
	return _mat.get_shader_parameter(param)
