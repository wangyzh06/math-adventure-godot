class_name GateEnemy
extends Node2D
## 「众生之门」《罗小黑》妖灵反派与词缀小队长：
## - 优先加载 res://assets/images/gate/enemy_<kind>.png 高清国风立绘，套用呼吸/摇摆/受击压扁拉伸动画
## - 缺失外部 PNG 时仍按赛璐珞分层妖灵剪影绘制（躯干+头+发光双目+摆动部件+墨线描边），严禁单一几何体
## - 所有进攻带清晰白/金闪光攻击前摇（0.28s–0.42s），便于触发「灵反」
## - 词缀：妖化体表光环 + 精致小标签牌 [疾风] / [玄盾] / [分影] / [连矢]。

signal enemy_died(enemy: GateEnemy, reward_pos: Vector2, coin_val: int, score_val: int, split_pos: Vector2, should_split: bool)
signal projectile_spawned(data: Dictionary)
signal melee_hit_player(dmg: int, from_x: float)

var enemy_kind: String = "spirit_blob"
var max_hp: int = 40
var hp: int = 40
var speed: float = 95.0
var facing: int = -1
var patrol_min_x: float = 0.0
var patrol_max_x: float = 0.0
var home_pos: Vector2 = Vector2.ZERO
var radius: float = 34.0
var display_h: float = 84.0
var is_flying: bool = false
var has_shield: bool = false
var shield_hp: int = 0
var affixes: Array[String] = []
var is_captain: bool = false
var loop_num: int = 1
var is_mini: bool = false

var frozen: bool = false
var _slow_t: float = 0.0
var _freeze_t: float = 0.0
var _burn_t: float = 0.0
var _burn_dmg: int = 0
var _burn_tick_cd: float = 0.0
var _flash_t: float = 0.0
var _squash: Vector2 = Vector2.ONE
var _attack_cd: float = 1.6
var _windup_t: float = 0.0
var _windup_total: float = 0.36
var _knock_vel: Vector2 = Vector2.ZERO
var _t: float = 0.0
var _opt_tex: Texture2D = null
var _dead: bool = false
var _ground_y: float = 540.0
var _spark_ring_t: float = 0.0
var _air_vy: float = 0.0


func setup(kind: String, pos: Vector2, span: float = 160.0, ground_y: float = 540.0, in_loop: int = 1, in_affixes: Array = [], mini_spawn: bool = false) -> void:
	enemy_kind = kind
	global_position = pos
	home_pos = pos
	_ground_y = ground_y
	loop_num = maxi(1, in_loop)
	is_mini = mini_spawn
	patrol_min_x = pos.x - span
	patrol_max_x = pos.x + span
	_opt_tex = GateArt.load_optional_tex("enemy_%s" % kind)
	_dead = false
	frozen = false
	has_shield = false
	shield_hp = 0
	is_flying = false
	_squash = Vector2.ONE
	affixes = []
	for a_v in in_affixes:
		var a_s: String = String(a_v)
		if GateArt.AFFIX_META.has(a_s) and not affixes.has(a_s):
			affixes.append(a_s)
	is_captain = affixes.size() >= 2

	match kind:
		"spirit_blob":
			max_hp = 26
			speed = 105.0
			radius = 42.0
			display_h = 105.0
			_attack_cd = 2.40
			_windup_total = 0.45
		"flame_imp":
			max_hp = 32
			speed = 90.0
			radius = 44.0
			display_h = 124.0
			_attack_cd = 2.55
			_windup_total = 0.48
		"frost_wisp":
			max_hp = 30
			speed = 84.0
			radius = 44.0
			display_h = 120.0
			is_flying = true
			_attack_cd = 2.70
			_windup_total = 0.50
		"vine_stalker":
			max_hp = 36
			speed = 74.0
			radius = 50.0
			display_h = 132.0
			_attack_cd = 2.45
			_windup_total = 0.46
		"thunder_puppet":
			max_hp = 42
			speed = 68.0
			radius = 48.0
			display_h = 138.0
			_attack_cd = 2.85
			_windup_total = 0.52
		"armored_drone":
			max_hp = 46
			speed = 86.0
			radius = 53.0
			display_h = 146.0
			is_flying = false
			has_shield = true
			shield_hp = 30
			_attack_cd = 2.80
			_windup_total = 0.55
		_:
			max_hp = 26
			speed = 90.0
			radius = 42.0
			display_h = 105.0
			_windup_total = 0.46

	var hp_mult: float = 1.0 + float(loop_num - 1) * 0.22
	if is_captain:
		hp_mult *= 1.26
		display_h *= 1.14
	if is_mini:
		hp_mult *= 0.45
		radius *= 0.72
		display_h *= 0.72
	max_hp = maxi(14, int(round(float(max_hp) * hp_mult)))
	hp = max_hp

	if affixes.has("swift"):
		speed *= 1.32
		_attack_cd *= 0.80
		_windup_total = maxf(0.40, _windup_total * 0.90)
	if affixes.has("shielded"):
		has_shield = true
		shield_hp = maxi(shield_hp, int(round(float(max_hp) * 0.48)))
	if loop_num >= 3:
		_windup_total = maxf(0.38, _windup_total * 0.92)


func is_dead() -> bool:
	return _dead


func get_hit_rect() -> Rect2:
	return Rect2(global_position.x - radius, global_position.y - display_h, radius * 2.0, display_h)


func has_affix(a: String) -> bool:
	return affixes.has(a)


func is_telegraphing() -> bool:
	return _windup_t > 0.0


func freeze(dur: float = 2.2) -> void:
	if _dead:
		return
	frozen = true
	_freeze_t = maxf(_freeze_t, dur)
	_slow_t = maxf(_slow_t, dur + 1.0)
	_windup_t = 0.0
	_flash_t = 0.14
	queue_redraw()


func apply_slow(dur: float = 2.4) -> void:
	if _dead:
		return
	_slow_t = maxf(_slow_t, dur)


func apply_burn(dmg_per_tick: int, dur: float = 3.0) -> void:
	if _dead:
		return
	_burn_dmg = maxi(_burn_dmg, dmg_per_tick)
	_burn_t = maxf(_burn_t, dur)


func take_damage(dmg: int, from_x: float, break_shield: bool = false, launch: bool = false, armor_break_lv: int = 0) -> bool:
	if _dead:
		return false
	var actual: int = maxi(1, dmg)
	var from_front: bool = (from_x > global_position.x and facing > 0) or (from_x < global_position.x and facing < 0)
	if has_shield and shield_hp > 0 and from_front:
		if armor_break_lv > 0:
			actual = int(round(float(actual) * (1.0 + float(armor_break_lv) * 0.22)))
		if break_shield:
			shield_hp = 0
			has_shield = false
		else:
			shield_hp = maxi(0, shield_hp - actual)
			actual = maxi(4, int(float(actual) * 0.35))
			if shield_hp <= 0:
				has_shield = false
	elif is_captain and armor_break_lv > 0:
		actual = int(round(float(actual) * (1.0 + float(armor_break_lv) * 0.22)))
	hp -= actual
	_flash_t = 0.14
	_squash = Vector2(0.84, 1.18)
	var push: float = -1.0 if from_x >= global_position.x else 1.0
	_knock_vel = Vector2(push * (160.0 if has_shield else 220.0), 0.0)
	if launch and not is_flying:
		_air_vy = -340.0
	if hp <= 0:
		_die()
		return true
	queue_redraw()
	return false


func _die() -> void:
	_dead = true
	var coin_val: int = 4 if is_mini else (10 if is_captain else 6)
	var score_val: int = 60 if is_mini else (220 if is_captain else 120)
	var should_split: bool = affixes.has("split") and not is_mini
	enemy_died.emit(self, global_position + Vector2(0.0, -display_h * 0.5), coin_val, score_val, global_position, should_split)
	queue_free()


func tick(delta: float, player_pos: Vector2, player_hurt_rect: Rect2) -> void:
	if _dead:
		return
	_t += delta
	_flash_t = maxf(0.0, _flash_t - delta)
	_spark_ring_t = maxf(0.0, _spark_ring_t - delta)
	_slow_t = maxf(0.0, _slow_t - delta)
	_squash = _squash.lerp(Vector2.ONE, minf(1.0, delta * 12.0))

	if _burn_t > 0.0:
		_burn_t = maxf(0.0, _burn_t - delta)
		_burn_tick_cd -= delta
		if _burn_tick_cd <= 0.0:
			_burn_tick_cd = 0.55
			hp -= maxi(1, _burn_dmg)
			_flash_t = 0.08
			if hp <= 0:
				_die()
				return

	if frozen:
		_freeze_t -= delta
		if _freeze_t <= 0.0:
			frozen = false
		queue_redraw()
		return

	var spd_mult: float = 0.55 if _slow_t > 0.0 else 1.0
	if _knock_vel.length() > 8.0:
		global_position.x += _knock_vel.x * delta
		_knock_vel = _knock_vel.move_toward(Vector2.ZERO, 960.0 * delta)
	if not is_flying and (global_position.y < _ground_y or _air_vy < 0.0):
		_air_vy = minf(_air_vy + 1180.0 * delta, 720.0)
		global_position.y += _air_vy * delta
		if global_position.y >= _ground_y:
			global_position.y = _ground_y
			_air_vy = 0.0
			_squash = Vector2(1.18, 0.84)

	var dist_to_player: float = global_position.distance_to(player_pos)
	var dx: float = player_pos.x - global_position.x
	if dist_to_player < 560.0 and _windup_t <= 0.0:
		facing = -1 if dx < 0.0 else 1

	if _windup_t > 0.0:
		_windup_t -= delta
		if _windup_t <= 0.0:
			_fire_skill(player_pos)
	else:
		if enemy_kind == "spirit_blob" and absf(dx) < 280.0 and absf(player_pos.y - global_position.y) < 110.0:
			global_position.x += float(facing) * speed * 1.65 * spd_mult * delta
		else:
			global_position.x += float(facing) * speed * spd_mult * delta
			if global_position.x < patrol_min_x:
				global_position.x = patrol_min_x
				facing = 1
			elif global_position.x > patrol_max_x:
				global_position.x = patrol_max_x
				facing = -1
		if is_flying:
			global_position.y = home_pos.y + sin(_t * 2.6) * 16.0

	_attack_cd -= delta * spd_mult
	if _attack_cd <= 0.0 and dist_to_player < 470.0:
		_windup_t = _windup_total
		_attack_cd = 2.95 if not affixes.has("swift") else 2.15

	# 接触判定（灵反窗口内可弹反；伤害 10-12，小分裂体 8）
	var hr: Rect2 = get_hit_rect()
	if _spark_ring_t > 0.0:
		hr = hr.grow(34.0)
	if hr.intersects(player_hurt_rect):
		var cdmg: int = 8 if is_mini else (12 if (is_captain or _spark_ring_t > 0.0) else 10)
		melee_hit_player.emit(cdmg, global_position.x)
	queue_redraw()


func _fire_skill(player_pos: Vector2) -> void:
	var origin: Vector2 = global_position + Vector2(float(facing) * 24.0, -display_h * 0.52)
	var dir: Vector2 = (player_pos + Vector2(0.0, -36.0) - origin).normalized()
	_squash = Vector2(1.20, 0.86)
	if affixes.has("barrage"):
		for i in 3:
			var ang: float = (float(i) - 1.0) * 0.24
			var v: Vector2 = dir.rotated(ang) * 240.0
			projectile_spawned.emit({
				"pos": origin, "vel": v, "dmg": 10, "kind": "barrage_orb",
				"color": GateArt.ROSE, "life": 2.3, "radius": 11.0, "pierce": false, "from_player": false,
			})
		return
	match enemy_kind:
		"spirit_blob":
			_knock_vel.x = float(facing) * 320.0
		"flame_imp":
			projectile_spawned.emit({
				"pos": origin, "vel": Vector2(float(facing) * 255.0, 0.0), "dmg": 10,
				"kind": "flame_shot", "color": GateArt.FIRE_ORANGE, "life": 2.0, "radius": 12.0, "pierce": false, "from_player": false,
			})
		"frost_wisp":
			projectile_spawned.emit({
				"pos": origin, "vel": dir * 225.0, "dmg": 10,
				"kind": "ice_shard", "color": GateArt.ICE_BLUE, "life": 2.3, "radius": 11.0, "pierce": false, "from_player": false,
			})
		"vine_stalker":
			projectile_spawned.emit({
				"pos": origin, "vel": Vector2(float(facing) * 305.0, 0.0), "dmg": 10,
				"kind": "vine_lash", "color": GateArt.WHIP_JADE, "life": 0.9, "radius": 13.0, "pierce": false, "from_player": false,
			})
		"thunder_puppet":
			_spark_ring_t = 0.72
			projectile_spawned.emit({
				"pos": origin, "vel": Vector2(float(facing) * 210.0, 0.0), "dmg": 10,
				"kind": "spark_ball", "color": GateArt.SPARK_YELLOW, "life": 2.4, "radius": 12.0, "pierce": false, "from_player": false,
			})
		"armored_drone":
			projectile_spawned.emit({
				"pos": origin, "vel": dir * 270.0, "dmg": 10,
				"kind": "drone_bolt", "color": GateArt.ROSE, "life": 2.3, "radius": 10.0, "pierce": false, "from_player": false,
			})


func _draw() -> void:
	# 脚底接触柔影（飞行怪投影在下方地面，更扎实接地）
	var sh_y: float = 3.0 if not is_flying else maxf(18.0, _ground_y - global_position.y + 3.0)
	var sh_scale: float = 1.0 if not is_flying else clampf(1.0 - sh_y / 360.0, 0.45, 0.90)
	GateArt.draw_ink_blob(self, Vector2(0.0, sh_y), radius * 1.06 * sh_scale, 9.0 * sh_scale, Color(0.0, 0.0, 0.0, 0.52 * sh_scale), Color(0, 0, 0, 0))

	# 冷色夜雨边缘背光（让深色机关傀儡/妖灵从暗绿竹林中清晰分离）
	var rim_c: Color = GateArt.ICE_BLUE if enemy_kind == "frost_wisp" else (GateArt.FIRE_ORANGE if enemy_kind == "flame_imp" else (GateArt.SPARK_YELLOW if enemy_kind == "thunder_puppet" else GateArt.CYAN))
	GateArt.draw_ink_blob(self, Vector2(0.0, -display_h * 0.50), radius * 0.96, display_h * 0.46, Color(rim_c.r, rim_c.g, rim_c.b, 0.16), Color(0.0, 0.0, 0.0, 0.0))
	draw_arc(Vector2(0.0, -display_h * 0.54), maxf(radius, display_h * 0.36) * 1.02, -PI * 0.80, -PI * 0.20, 18, Color(0.84, 0.97, 0.98, 0.26), 2.4, true)

	# 周目妖化体表光环
	for i in affixes.size():
		var ac: Color = GateArt.affix_color(affixes[i])
		var ring_r: float = radius + 8.0 + float(i) * 8.0 + sin(_t * 5.0 + float(i)) * 2.5
		draw_arc(Vector2(0.0, -display_h * 0.50), ring_r, _t * (1.8 if i == 0 else -1.8), _t * (1.8 if i == 0 else -1.8) + TAU * 0.62, 24, Color(ac.r, ac.g, ac.b, 0.65), 2.4, true)

	# 呼吸缩放 + 轻微摇摆 + 朝向翻转
	var breathe: float = 1.0 + sin(_t * 4.2 + home_pos.x * 0.02) * 0.04
	var sway: float = sin(_t * 3.1 + home_pos.x * 0.01) * 0.04
	var flip_dir: float = -1.0 if facing < 0 else 1.0
	if enemy_kind == "spirit_blob" or enemy_kind == "vine_stalker":
		# 原图朝左，向右走时翻转
		flip_dir = 1.0 if facing < 0 else -1.0

	draw_set_transform(Vector2.ZERO, sway, Vector2(flip_dir * _squash.x * (2.0 - breathe), _squash.y * breathe))
	if _opt_tex != null:
		var tw: float = maxf(1.0, float(_opt_tex.get_width()))
		var th: float = maxf(1.0, float(_opt_tex.get_height()))
		var dh: float = display_h
		var dw: float = dh * (tw / th)
		var base_mod: Color = Color(1.16, 1.18, 1.22, 1.0) if (enemy_kind == "armored_drone" or enemy_kind == "thunder_puppet") else Color(1.06, 1.08, 1.08, 1.0)
		var tint: Color = Color(2.4, 2.4, 2.4, 1.0) if _flash_t > 0.0 else (Color(0.75, 0.90, 1.0, 1.0) if frozen else base_mod)
		draw_texture_rect(_opt_tex, Rect2(-dw * 0.5, -dh, dw, dh), false, tint)
	else:
		_draw_cel_fallback()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# 雷符灵环
	if _spark_ring_t > 0.0:
		draw_arc(Vector2(0.0, -display_h * 0.5), radius + 34.0, _t * 9.0, _t * 9.0 + TAU * 0.85, 24, GateArt.SPARK_YELLOW, 3.6, true)
	# 玄盾
	if has_shield and shield_hp > 0:
		var sx: float = float(facing) * (radius + 6.0)
		draw_line(Vector2(sx, -display_h * 0.92), Vector2(sx, -6.0), GateArt.HAMMER_STEEL, 5.5, true)
		draw_line(Vector2(sx, -display_h * 0.92), Vector2(sx, -6.0), GateArt.CYAN, 2.0, true)
	# 冰封 / 灼燃
	if frozen:
		var r := Rect2(-radius, -display_h, radius * 2.0, display_h)
		draw_rect(r, Color(0.55, 0.88, 1.0, 0.34))
		draw_rect(r, GateArt.PAPER_WHITE, false, 2.0)
	if _burn_t > 0.0:
		draw_circle(Vector2(0.0, -display_h * 0.94), 7.0 + sin(_t * 18.0) * 2.0, Color(GateArt.FIRE_ORANGE.r, GateArt.FIRE_ORANGE.g, GateArt.FIRE_ORANGE.b, 0.86))
	# 白/金闪光攻击前摇（灵反提示）
	if _windup_t > 0.0:
		var wp: float = 1.0 - clampf(_windup_t / maxf(0.01, _windup_total), 0.0, 1.0)
		var glint_col: Color = GateArt.GOLD if wp > 0.55 else GateArt.PAPER_WHITE
		var gp: Vector2 = Vector2(float(facing) * radius * 0.55, -display_h * 0.62)
		draw_arc(Vector2(0.0, -display_h * 0.52), radius + 12.0 + wp * 8.0, 0.0, TAU, 24, Color(glint_col.r, glint_col.g, glint_col.b, 0.88), 2.8, true)
		GateArt.draw_star(self, gp, 11.0 + wp * 9.0, 3.0, glint_col, _t * 9.0)

	# 精致血条
	var top_y: float = -display_h - 14.0
	if hp < max_hp or is_captain:
		var bw: float = 58.0 if is_captain else 48.0
		var bh: float = 6.0
		var ratio: float = clampf(float(hp) / float(max_hp), 0.0, 1.0)
		draw_rect(Rect2(-bw * 0.5 - 1.0, top_y - 1.0, bw + 2.0, bh + 2.0), Color(0.02, 0.05, 0.05, 0.85))
		draw_rect(Rect2(-bw * 0.5, top_y, bw * ratio, bh), GateArt.GOLD if is_captain else GateArt.ROSE)
		top_y -= 10.0

	# 词缀小标签牌：[疾风] [玄盾] [分影] [连矢]
	if not affixes.is_empty():
		var font_obj: Font = UIKit.font()
		var total_w: float = 0.0
		var badges: Array[Dictionary] = []
		for a_s in affixes:
			var txt: String = "[%s]" % GateArt.affix_name(a_s)
			var tw: float = font_obj.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 10.0
			badges.append({"txt": txt, "w": tw, "col": GateArt.affix_color(a_s)})
			total_w += tw + 4.0
		total_w -= 4.0
		var bx: float = -total_w * 0.5
		var by: float = top_y - 18.0
		for bd in badges:
			var bw2: float = float(bd["w"])
			var bc: Color = bd["col"] as Color
			draw_rect(Rect2(bx, by, bw2, 20.0), Color(0.04, 0.09, 0.09, 0.88))
			draw_rect(Rect2(bx, by, bw2, 20.0), Color(bc.r, bc.g, bc.b, 0.78), false, 1.4)
			draw_string(font_obj, Vector2(bx + 5.0, by + 15.0), String(bd["txt"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, bc)
			bx += bw2 + 4.0


func _draw_cel_fallback() -> void:
	# 缺失外部 PNG 时的赛璐珞分层妖灵剪影兜底（躯干+头+发光双目+摆动部件+墨线外描边）
	var ink := Color(0.04, 0.07, 0.07)
	var base: Color = Color.WHITE if _flash_t > 0.0 else Color(0.18, 0.24, 0.26)
	var glow: Color = GateArt.CYAN
	match enemy_kind:
		"flame_imp":
			base = Color.WHITE if _flash_t > 0.0 else Color(0.24, 0.16, 0.14)
			glow = GateArt.FIRE_ORANGE
		"frost_wisp":
			base = Color.WHITE if _flash_t > 0.0 else Color(0.32, 0.56, 0.68)
			glow = GateArt.ICE_BLUE
		"vine_stalker":
			base = Color.WHITE if _flash_t > 0.0 else Color(0.24, 0.30, 0.18)
			glow = GateArt.WHIP_JADE
		"thunder_puppet":
			base = Color.WHITE if _flash_t > 0.0 else Color(0.36, 0.28, 0.20)
			glow = GateArt.SPARK_YELLOW
		"armored_drone":
			base = Color.WHITE if _flash_t > 0.0 else Color(0.26, 0.28, 0.26)
			glow = GateArt.CYAN
	# 摆动尾/披风
	var tail_sway: float = sin(_t * 6.0) * 8.0
	var tail_pts := PackedVector2Array([
		Vector2(-12, -26), Vector2(-34, -46 + tail_sway), Vector2(-26, -18),
	])
	draw_colored_polygon(tail_pts, base.darkened(0.2))
	draw_polyline(PackedVector2Array([tail_pts[0], tail_pts[1], tail_pts[2], tail_pts[0]]), ink, 2.6, true)
	# 躯干
	GateArt.draw_ink_blob(self, Vector2(0, -28), 22.0, 26.0, base, ink)
	# 头部与双耳轮廓
	GateArt.draw_ink_blob(self, Vector2(2, -56), 19.0, 17.0, base.lightened(0.08), ink)
	var ear_l := PackedVector2Array([Vector2(-12, -66), Vector2(-18, -86), Vector2(-2, -70)])
	var ear_r := PackedVector2Array([Vector2(6, -68), Vector2(18, -88), Vector2(18, -62)])
	draw_colored_polygon(ear_l, base)
	draw_colored_polygon(ear_r, base)
	draw_polyline(PackedVector2Array([ear_l[0], ear_l[1], ear_l[2], ear_l[0]]), ink, 2.4, true)
	draw_polyline(PackedVector2Array([ear_r[0], ear_r[1], ear_r[2], ear_r[0]]), ink, 2.4, true)
	# 发光双目
	draw_circle(Vector2(10, -56), 4.5, glow)
	draw_circle(Vector2(10, -56), 2.2, GateArt.PAPER_WHITE)
	draw_circle(Vector2(0, -56), 4.0, glow)
	draw_circle(Vector2(0, -56), 1.8, GateArt.PAPER_WHITE)
