class_name GateBoss
extends Node2D
## 「众生之门」精英与关底首领：
## - 优先加载 res://assets/images/gate/boss_<id>.png，其次复用工程现成高质量透明立绘
##   (mon_golem.png / mon_dragon.png / mon_fox.png) 并结合调色、呼吸缩放、摆动与受击闪白
## - 所有进攻补充清晰的白/金闪光攻击前摇（0.28s–0.42s），便于触发「灵反」
## - loop >= 3 起缩短前摇，并在竞技场追加落雷/冰刺环境干扰。

signal hp_changed(hp: int, max_hp: int, phase: int)
signal boss_died(boss: GateBoss, is_final: bool, pos: Vector2)
signal projectile_spawned(data: Dictionary)
signal minion_requested(kind: String, pos: Vector2)
signal melee_hit_player(dmg: int, from_x: float)
signal shockwave_banner(text: String, col: Color)

var boss_id: String = "fengxi"
var display_name: String = "风息"
var title_text: String = "豪夺・木灵领袖"
var is_final_boss: bool = true
var max_hp: int = 480
var hp: int = 480
var phase: int = 1
var loop_num: int = 1
var arena_min_x: float = 80.0
var arena_max_x: float = 1840.0
var ground_y: float = 540.0
var facing: int = -1
var radius: float = 56.0
var display_h: float = 168.0
var accent: Color = GateArt.WHIP_JADE
var sprite_tint: Color = Color.WHITE

var active: bool = false
var _dead: bool = false
var _t: float = 0.0
var _flash_t: float = 0.0
var _squash: Vector2 = Vector2.ONE
var _burn_t: float = 0.0
var _burn_dmg: int = 0
var _burn_tick_cd: float = 0.0
var _state: String = "idle"
var _state_t: float = 1.2
var _windup_total: float = 0.40
var _skill_idx: int = 0
const PARRY_STUN_ICD: float = 2.5

var _domain_active: bool = false
var _shockwave_x: float = -1.0
var _shockwave_dir: float = -1.0
var _dash_vel_x: float = 0.0
var _env_hazard_cd: float = 3.6
var _parry_stun_icd_t: float = 0.0
var _opt_tex: Texture2D = null


func setup(id: String, pos: Vector2, min_x: float, max_x: float, g_y: float, in_loop: int = 1) -> void:
	boss_id = id
	loop_num = maxi(1, in_loop)
	global_position = pos
	arena_min_x = min_x
	arena_max_x = max_x
	ground_y = g_y
	phase = 1
	_dead = false
	_domain_active = false
	_state = "idle"
	_state_t = 1.0
	_skill_idx = 0
	_env_hazard_cd = 3.2
	_squash = Vector2.ONE
	sprite_tint = Color.WHITE
	_opt_tex = GateArt.load_optional_tex("boss_%s" % id)
	match id:
		"tianhu":
			display_name = "天虎"
			title_text = "烈焰拳・精英守卫"
			is_final_boss = false
			max_hp = 180
			radius = 72.0
			display_h = 210.0
			accent = GateArt.FIRE_ORANGE
			sprite_tint = Color(1.12, 0.86, 0.72, 1.0)
			_windup_total = 0.48
			if _opt_tex == null:
				_opt_tex = GateArt.load_res_tex("res://assets/images/mon_golem.png")
		"xuhuai":
			display_name = "虚淮"
			title_text = "冰封界・精英守卫"
			is_final_boss = false
			max_hp = 180
			radius = 72.0
			display_h = 218.0
			accent = GateArt.ICE_BLUE
			sprite_tint = Color(0.84, 0.96, 1.15, 1.0)
			_windup_total = 0.50
			if _opt_tex == null:
				_opt_tex = GateArt.load_res_tex("res://assets/images/mon_dragon.png")
		"luozhu":
			display_name = "洛竹"
			title_text = "木灵影・精英守卫"
			is_final_boss = false
			max_hp = 170
			radius = 68.0
			display_h = 204.0
			accent = GateArt.WHIP_JADE
			sprite_tint = Color(0.86, 1.08, 0.92, 1.0)
			_windup_total = 0.46
			if _opt_tex == null:
				_opt_tex = GateArt.load_res_tex("res://assets/images/mon_fox.png")
		"lingyao":
			display_name = "灵遥 · 玄铁重傀"
			title_text = "符阵机甲・关底首领"
			is_final_boss = true
			max_hp = 420
			radius = 88.0
			display_h = 264.0
			accent = GateArt.GOLD
			sprite_tint = Color.WHITE
			_windup_total = 0.55
			if _opt_tex == null:
				_opt_tex = GateArt.load_res_tex("res://assets/images/mon_golem.png")
		_:
			boss_id = "fengxi"
			display_name = "风息"
			title_text = "木系豪夺・关底首领"
			is_final_boss = true
			max_hp = 390
			radius = 86.0
			display_h = 260.0
			accent = GateArt.WHIP_JADE
			sprite_tint = Color(0.88, 1.08, 0.98, 1.0)
			_windup_total = 0.50
			if _opt_tex == null:
				_opt_tex = GateArt.load_res_tex("res://assets/images/mon_dragon.png")
	var hp_mult: float = 1.0 + float(loop_num - 1) * 0.22
	max_hp = int(round(float(max_hp) * hp_mult))
	if loop_num >= 3:
		_windup_total = maxf(0.38, _windup_total * 0.88)
	hp = max_hp
	hp_changed.emit(hp, max_hp, phase)


func is_dead() -> bool:
	return _dead


func get_hit_rect() -> Rect2:
	return Rect2(global_position.x - radius, global_position.y - display_h, radius * 2.0, display_h)


func apply_burn(dmg_per_tick: int, dur: float = 3.0) -> void:
	if _dead:
		return
	_burn_dmg = maxi(_burn_dmg, dmg_per_tick)
	_burn_t = maxf(_burn_t, dur)


func take_damage(dmg: int, _from_x: float, armor_break_lv: int = 0) -> bool:
	if _dead or not active:
		return false
	var actual: int = maxi(1, dmg)
	if armor_break_lv > 0:
		actual = int(round(float(actual) * (1.0 + float(armor_break_lv) * 0.22)))
	hp = maxi(0, hp - actual)
	_flash_t = 0.14
	_squash = Vector2(0.90, 1.10)
	if is_final_boss and phase == 1 and hp > 0 and hp <= max_hp / 2:
		phase = 2
		if boss_id == "fengxi":
			_domain_active = true
			shockwave_banner.emit("风息 · 灵质领域展开！", GateArt.WHIP_JADE)
		else:
			shockwave_banner.emit("玄铁重傀 · 过载暴走！", GateArt.ROSE)
	hp_changed.emit(hp, max_hp, phase)
	if hp <= 0:
		_dead = true
		boss_died.emit(self, is_final_boss, global_position + Vector2(0.0, -display_h * 0.5))
		queue_free()
		return true
	queue_redraw()
	return false


func try_parry_stun() -> bool:
	if _dead or not active:
		return false
	if _parry_stun_icd_t > 0.0:
		return false
	if _state == "windup" or _state == "attack":
		_parry_stun_icd_t = PARRY_STUN_ICD
		_state = "recover"
		_state_t = 0.65
		_dash_vel_x = 0.0
		_flash_t = 0.18
		_squash = Vector2(0.84, 1.18)
		shockwave_banner.emit("%s · 灵反破势！" % display_name, GateArt.GOLD)
		return true
	return false


func tick(delta: float, player_pos: Vector2, player_hurt_rect: Rect2) -> void:
	if _dead or not active:
		return
	_t += delta
	_flash_t = maxf(0.0, _flash_t - delta)
	_parry_stun_icd_t = maxf(0.0, _parry_stun_icd_t - delta)
	_squash = _squash.lerp(Vector2.ONE, minf(1.0, delta * 10.0))
	if _burn_t > 0.0:
		_burn_t = maxf(0.0, _burn_t - delta)
		_burn_tick_cd -= delta
		if _burn_tick_cd <= 0.0:
			_burn_tick_cd = 0.55
			hp -= maxi(1, _burn_dmg)
			hp_changed.emit(hp, max_hp, phase)
			if hp <= 0:
				_dead = true
				boss_died.emit(self, is_final_boss, global_position + Vector2(0.0, -display_h * 0.5))
				queue_free()
				return

	var dx: float = player_pos.x - global_position.x
	if _state == "idle":
		facing = -1 if dx < 0.0 else 1

	if loop_num >= 3:
		_env_hazard_cd -= delta
		if _env_hazard_cd <= 0.0:
			_env_hazard_cd = 4.2
			var hx: float = clampf(player_pos.x + randf_range(-80.0, 80.0), arena_min_x + 60.0, arena_max_x - 60.0)
			projectile_spawned.emit({
				"pos": Vector2(hx, ground_y - 340.0), "vel": Vector2(0.0, 285.0), "dmg": 16 if is_final_boss else 14,
				"kind": "env_bolt", "color": GateArt.SPARK_YELLOW if boss_id != "xuhuai" else GateArt.ICE_BLUE,
				"life": 2.1, "radius": 14.0, "pierce": false, "from_player": false,
			})

	if _shockwave_x >= 0.0:
		_shockwave_x += _shockwave_dir * 340.0 * delta
		var sw_rect := Rect2(_shockwave_x - 24.0, ground_y - 46.0, 48.0, 48.0)
		if sw_rect.intersects(player_hurt_rect):
			melee_hit_player.emit(22 if is_final_boss else 18, _shockwave_x)
		if _shockwave_x < arena_min_x - 100.0 or _shockwave_x > arena_max_x + 100.0:
			_shockwave_x = -1.0

	_state_t -= delta
	var speed_mult: float = (1.28 if phase == 2 else 1.0) * (1.0 + float(loop_num - 1) * 0.06)
	match _state:
		"idle":
			global_position.y = ground_y
			global_position.x = clampf(global_position.x + float(facing) * 68.0 * speed_mult * delta, arena_min_x + 60.0, arena_max_x - 60.0)
			if _state_t <= 0.0:
				_state = "windup"
				_state_t = _windup_total
		"windup":
			if _state_t <= 0.0:
				_state = "attack"
				_state_t = 0.68 / speed_mult
				_squash = Vector2(1.16, 0.88)
				_execute_skill(player_pos)
		"attack":
			if absf(_dash_vel_x) > 10.0:
				global_position.x = clampf(global_position.x + _dash_vel_x * delta, arena_min_x + 56.0, arena_max_x - 56.0)
				_dash_vel_x = move_toward(_dash_vel_x, 0.0, 740.0 * delta)
			if _state_t <= 0.0:
				_state = "recover"
				_state_t = 1.25 / speed_mult
		"recover":
			if _state_t <= 0.0:
				_state = "idle"
				_state_t = 1.25 / speed_mult

	if get_hit_rect().intersects(player_hurt_rect):
		melee_hit_player.emit(16 if is_final_boss else 14, global_position.x)
	queue_redraw()


func _execute_skill(player_pos: Vector2) -> void:
	var s: int = _skill_idx % 3
	_skill_idx += 1
	var origin: Vector2 = global_position + Vector2(float(facing) * 28.0, -display_h * 0.5)
	var dir: Vector2 = (player_pos + Vector2(0.0, -38.0) - origin).normalized()
	match boss_id:
		"tianhu":
			_dash_vel_x = float(facing) * 440.0
			projectile_spawned.emit({"pos": origin, "vel": Vector2(float(facing) * 270.0, 0.0), "dmg": 16, "kind": "flame_shot", "color": GateArt.FIRE_ORANGE, "life": 2.1, "radius": 18.0, "pierce": false, "from_player": false})
			if s == 1:
				_shockwave_x = global_position.x
				_shockwave_dir = float(facing)
		"xuhuai":
			for i in 3:
				var off_x: float = (float(i) - 1.0) * 120.0
				projectile_spawned.emit({"pos": Vector2(clampf(player_pos.x + off_x, arena_min_x + 40.0, arena_max_x - 40.0), ground_y - 320.0), "vel": Vector2(0.0, 240.0), "dmg": 16, "kind": "ice_shard", "color": GateArt.ICE_BLUE, "life": 2.2, "radius": 14.0, "pierce": false, "from_player": false})
		"luozhu":
			var target_x: float = clampf(player_pos.x + (180.0 if player_pos.x < (arena_min_x + arena_max_x) * 0.5 else -180.0), arena_min_x + 60.0, arena_max_x - 60.0)
			global_position.x = target_x
			facing = -1 if player_pos.x < global_position.x else 1
			projectile_spawned.emit({"pos": global_position + Vector2(float(facing) * 20.0, -40.0), "vel": Vector2(float(facing) * 320.0, 0.0), "dmg": 16, "kind": "vine_lash", "color": GateArt.WHIP_JADE, "life": 1.2, "radius": 16.0, "pierce": false, "from_player": false})
		"fengxi":
			if s == 0:
				for i in (4 if phase == 2 else 3):
					var vy: float = (float(i) - 1.5) * 28.0
					projectile_spawned.emit({"pos": origin, "vel": Vector2(float(facing) * (330.0 + float(i) * 30.0), vy), "dmg": 18, "kind": "vine_lash", "color": GateArt.WHIP_JADE, "life": 2.0, "radius": 16.0, "pierce": false, "from_player": false})
			elif s == 1:
				var dest_x: float = clampf(player_pos.x + (220.0 if player_pos.x < (arena_min_x + arena_max_x) * 0.5 else -220.0), arena_min_x + 64.0, arena_max_x - 64.0)
				global_position.x = dest_x
				facing = -1 if player_pos.x < global_position.x else 1
				_dash_vel_x = float(facing) * (490.0 if phase == 2 else 390.0)
			else:
				for i in 5:
					var ang: float = -0.6 + float(i) * 0.3
					var v: Vector2 = Vector2(float(facing) * cos(ang), sin(ang)) * 240.0
					projectile_spawned.emit({"pos": origin, "vel": v, "dmg": 18, "kind": "spirit_orb", "color": GateArt.CYAN, "life": 2.5, "radius": 13.0, "pierce": false, "from_player": false})
		"lingyao":
			if s == 0:
				projectile_spawned.emit({"pos": origin, "vel": dir * 360.0, "dmg": 18, "kind": "laser_bolt", "color": GateArt.ROSE, "life": 2.1, "radius": 16.0, "pierce": false, "from_player": false})
				projectile_spawned.emit({"pos": origin + Vector2(0, -32), "vel": Vector2(float(facing) * 320.0, 0.0), "dmg": 18, "kind": "laser_bolt", "color": GateArt.GOLD, "life": 2.1, "radius": 13.0, "pierce": false, "from_player": false})
			elif s == 1:
				minion_requested.emit("armored_drone", Vector2(clampf((arena_min_x + arena_max_x) * 0.5, arena_min_x + 120.0, arena_max_x - 120.0), ground_y))
			else:
				shockwave_banner.emit("贴地灵浪！跃起或灵反躲避！", GateArt.GOLD)
				_shockwave_x = global_position.x
				_shockwave_dir = float(facing)


func _draw() -> void:
	# 脚底接触阴影（更扎实）
	GateArt.draw_ink_blob(self, Vector2(0.0, 4.0), radius * 1.24, 13.0, Color(0, 0, 0, 0.56), Color(0, 0, 0, 0))
	# 冷色边缘背光，提升暗景轮廓清晰度
	GateArt.draw_ink_blob(self, Vector2(0.0, -display_h * 0.50), radius * 1.08, display_h * 0.46, Color(accent.r, accent.g, accent.b, 0.16), Color(0, 0, 0, 0))
	draw_arc(Vector2(0.0, -display_h * 0.52), radius * 1.06, -PI * 0.80, -PI * 0.20, 24, Color(0.90, 0.97, 0.98, 0.26), 3.0, true)
	# 灵质领域光环
	if _domain_active or phase == 2:
		var dc: Color = GateArt.WHIP_JADE if boss_id == "fengxi" else GateArt.ROSE
		draw_arc(Vector2(0.0, -display_h * 0.5), radius * 1.8 + sin(_t * 5.0) * 10.0, 0.0, TAU, 48, Color(dc.r, dc.g, dc.b, 0.36), 3.6, true)

	var breathe: float = 1.0 + sin(_t * 3.0) * 0.035
	var sway: float = sin(_t * 2.2) * 0.03
	var flip_dir: float = 1.0 if facing < 0 else -1.0
	draw_set_transform(Vector2.ZERO, sway, Vector2(flip_dir * _squash.x * (2.0 - breathe), _squash.y * breathe))
	if _opt_tex != null:
		var tw: float = maxf(1.0, float(_opt_tex.get_width()))
		var th: float = maxf(1.0, float(_opt_tex.get_height()))
		var dh: float = display_h
		var dw: float = dh * (tw / th)
		var tint: Color = Color(2.4, 2.4, 2.4, 1.0) if _flash_t > 0.0 else sprite_tint
		draw_texture_rect(_opt_tex, Rect2(-dw * 0.5, -dh, dw, dh), false, tint)
	else:
		GateArt.draw_ink_blob(self, Vector2(0, -display_h * 0.5), radius, display_h * 0.48, accent.darkened(0.35), accent)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# 白/金闪光攻击前摇（灵反提示）
	if _state == "windup":
		var wp: float = 1.0 - clampf(_state_t / maxf(0.01, _windup_total), 0.0, 1.0)
		var glint_col: Color = GateArt.GOLD if wp > 0.5 else GateArt.PAPER_WHITE
		draw_arc(Vector2(0.0, -display_h * 0.52), radius + 16.0 + wp * 10.0, 0.0, TAU, 32, glint_col, 3.6, true)
		GateArt.draw_star(self, Vector2(float(facing) * radius * 0.5, -display_h * 0.68), 16.0 + wp * 10.0, 4.5, glint_col, _t * 8.0)

	if _shockwave_x >= 0.0:
		var local_sx: float = _shockwave_x - global_position.x
		var pts := PackedVector2Array([
			Vector2(local_sx - 28.0, 0.0),
			Vector2(local_sx, -58.0),
			Vector2(local_sx + 28.0, 0.0),
		])
		draw_colored_polygon(pts, GateArt.GOLD)
		draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[0]]), GateArt.PAPER_WHITE, 2.6, true)
