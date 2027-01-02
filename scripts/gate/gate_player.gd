class_name GatePlayer
extends CharacterBody2D
## 「众生之门」《罗小黑战记》高速灵质动作主角控制器：
## - 二段跳（直身踏云跃）+ 空中连斩滞空微调（最多 3 次）+ 落燕下劈
## - 地面 4 段疾风连斩（第 3 段轻微浮空击飞、第 4 段终结大斩），攻击可随时被瞬步取消
## - 瞬步・灵反（0.16s 无敌穿透、0.38s 冷却、0.26s 灵反窗口 → 顿帧 0.07s + 2.2x 反射 + 回 35 灵力 + 回 10 HP + 重置瞬步冷却）
## - 灵力 0..100：35..99 释放角色专属灵技（0.25s 无敌）；100 释放全屏「灵域终结」
## - 严禁阻塞式 await：全部计时器在 _physics_process(delta) 中驱动。

signal hp_changed(hp: int, max_hp: int)
signal spirit_changed(spirit: float, ratio: float)
signal player_died
signal melee_triggered(hit_rect: Rect2, dmg: int, kind: String, knock_dir: int, meta: Dictionary)
signal projectile_spawned(data: Dictionary)
signal art_triggered(hero_key: String, pos: Vector2, facing: int, is_iai: bool)
signal parry_succeeded(pos: Vector2, reflect_mult: float)
signal dash_started(pos: Vector2, facing: int, frost_lv: int)
signal plunge_landed(pos: Vector2, shock_lv: int)
signal fx_requested(kind: String, pos: Vector2, col: Color, val: float)
signal sfx_requested(name: String, pitch: float)

const RUN_SPEED: float = 365.0
const GRAVITY: float = 1520.0
const JUMP_VEL: float = -620.0
const DOUBLE_JUMP_VEL: float = -560.0
const JUMP_CUT_MULT: float = 0.52
const JUMP_CUT_THRESHOLD: float = -150.0
const APEX_VEL_THRESHOLD: float = 95.0
const APEX_GRAV_MULT: float = 0.55
const APEX_AIR_ACCEL_MULT: float = 1.18
const FALL_GRAV_MULT: float = 1.32
const MAX_FALL_SPEED: float = 720.0
const COYOTE_TIME: float = 0.14
const JUMP_BUFFER: float = 0.14
const ACTION_BUFFER: float = 0.15
const INVULN_TIME: float = 1.50
const DASH_SPEED: float = 820.0
const DASH_DUR: float = 0.14
const DASH_CD: float = 0.68
const PARRY_WINDOW: float = 0.15
const PARRY_SUCCESS_CD: float = 0.22
const PARRY_INVULN: float = 0.32
const PARRY_HEAL_HP: int = 0
const PARRY_SPIRIT_GAIN: float = 18.0
const PARRY_REFLECT_MULT: float = 1.5
const AIR_HANG_VY: float = -115.0
const MAX_AIR_HANGS: int = 3
const SPIRIT_MAX: float = 100.0
const ART_COST: float = 35.0
const WUXIAN_AURA_DUR: float = 4.0

const MASK_SOLID: int = 1
const MASK_ONEWAY: int = 2

var hero_key: String = "xiaohei_human"
var max_hp: int = 120
var hp: int = 120
var facing: int = 1
var spirit: float = 0.0
var combo_step: int = 0
var dead: bool = false
var is_crouching: bool = false
var is_dashing: bool = false
var is_parry_window: bool = false
var cinematic_invuln: bool = false
var air_jumps_left: int = 1
var air_hangs_left: int = MAX_AIR_HANGS
var air_dashes_left: int = 1
var boons: Dictionary = {}

var _coyote_t: float = 0.0
var _jump_buf_t: float = 0.0
var _slash_buf_t: float = 0.0
var _dash_buf_t: float = 0.0
var _art_buf_t: float = 0.0
var _jump_cut_done: bool = false
var _jump_held_prev: bool = false
var _invuln_t: float = 0.0
var _attack_t: float = 0.0
var _attack_cd: float = 0.0
var _attack_cd_max: float = 0.16
var _combo_reset_t: float = 0.0
var _drop_through_t: float = 0.0
var _knock_t: float = 0.0
var _plunge_active: bool = false
var _dash_t: float = 0.0
var _dash_cd_t: float = 0.0
var _parry_t: float = 0.0
var _swift_crit_ready: bool = false
var _sword_aura_t: float = 0.0
var _sword_aura_tick_cd: float = 0.0
var _kills_for_mend: int = 0
var _lunge_vel_x: float = 0.0
var _lunge_t: float = 0.0
var _dust_cd: float = 0.0
var _last_air_vy: float = 0.0
var _assist_target_fn: Callable = Callable()

var _touch: GateTouchControls = null
var _visual: GateHeroVisual = null
var _body_col: CollisionShape2D = null
var _override_active: bool = false
var _override_move: float = 0.0
var _override_down: bool = false


static func get_base_max_hp(key: String) -> int:
	if key == "wuxian":
		return 150
	elif key == "luye":
		return 110
	return 120


func _ready() -> void:
	collision_layer = 4
	collision_mask = MASK_SOLID | MASK_ONEWAY
	var shape := RectangleShape2D.new()
	shape.size = Vector2(62.0, 118.0)
	_body_col = CollisionShape2D.new()
	_body_col.shape = shape
	_body_col.position = Vector2(0.0, -59.0)
	add_child(_body_col)
	_visual = GateHeroVisual.new()
	add_child(_visual)
	setup_hero(hero_key)


func setup_hero(key: String) -> void:
	hero_key = key if ["xiaohei_human", "wuxian", "luye"].has(key) else "xiaohei_human"
	max_hp = get_base_max_hp(hero_key)
	hp = max_hp
	spirit = 0.0
	combo_step = 0
	dead = false
	is_crouching = false
	is_dashing = false
	is_parry_window = false
	air_jumps_left = 1
	air_hangs_left = MAX_AIR_HANGS
	air_dashes_left = _max_air_dashes()
	_dash_t = 0.0
	_dash_cd_t = 0.0
	_parry_t = 0.0
	_slash_buf_t = 0.0
	_dash_buf_t = 0.0
	_art_buf_t = 0.0
	_jump_buf_t = 0.0
	_jump_cut_done = false
	_jump_held_prev = false
	_swift_crit_ready = false
	_sword_aura_t = 0.0
	_attack_t = 0.0
	_attack_cd = 0.0
	_plunge_active = false
	_kills_for_mend = 0
	_last_air_vy = 0.0
	if _visual != null:
		_visual.setup(hero_key)
	hp_changed.emit(hp, max_hp)
	spirit_changed.emit(spirit, spirit / SPIRIT_MAX)


func set_boons(new_boons: Dictionary) -> void:
	boons = new_boons.duplicate()


func set_touch_controls(tc: GateTouchControls) -> void:
	_touch = tc


func set_assist_target_fn(fn: Callable) -> void:
	_assist_target_fn = fn


func set_input_override(active: bool, move_x: float = 0.0, down_held: bool = false) -> void:
	_override_active = active
	_override_move = move_x
	_override_down = down_held


func _max_air_dashes() -> int:
	return 2 if hero_key == "luye" else 1


func get_dash_cooldown() -> float:
	var lv: int = GateBoons.get_level(boons, "swift_step")
	return maxf(0.34, DASH_CD * (1.0 - float(lv) * 0.15))


func get_dash_cd_ratio() -> float:
	var cd: float = get_dash_cooldown()
	return clampf(_dash_cd_t / maxf(0.01, cd), 0.0, 1.0)


func get_slash_cd_ratio() -> float:
	return clampf(_attack_cd / maxf(0.01, _attack_cd_max), 0.0, 1.0)


func get_slash_range_mult() -> float:
	var base_m: float = 1.0
	if hero_key == "luye":
		base_m = 1.24
	elif hero_key == "wuxian":
		base_m = 1.18
	var w_lv: int = GateBoons.get_level(boons, "wide_edge")
	return base_m * (1.0 + float(w_lv) * 0.12)


func get_slash_dmg_mult() -> float:
	var w_lv: int = GateBoons.get_level(boons, "wide_edge")
	return 1.0 + float(w_lv) * 0.16


func get_attack_speed_mult() -> float:
	return 1.20 if hero_key == "xiaohei_human" else 1.0


func get_move_speed() -> float:
	if hero_key == "luye":
		return RUN_SPEED * 1.10
	return RUN_SPEED


func get_hurt_rect() -> Rect2:
	# 隐形公平判定：比放大后视觉身体缩小约 18%
	var w: float = 54.0
	var h: float = 64.0 if is_crouching else 94.0
	return Rect2(global_position.x - w * 0.5, global_position.y - h, w, h)


func add_spirit(amount: float) -> void:
	if amount <= 0.0:
		return
	var sf_lv: int = GateBoons.get_level(boons, "spirit_flow")
	var mult: float = 1.0 + float(sf_lv) * 0.25
	spirit = clampf(spirit + amount * mult, 0.0, SPIRIT_MAX)
	spirit_changed.emit(spirit, spirit / SPIRIT_MAX)


func heal(amount: int) -> void:
	var gain: int = maxi(0, amount)
	if gain <= 0:
		return
	var old_hp: int = hp
	hp = mini(max_hp, hp + gain)
	hp_changed.emit(hp, max_hp)
	if hp > old_hp:
		fx_requested.emit("heal", global_position + Vector2(0.0, -56.0), Color(0.32, 0.94, 0.62), float(hp - old_hp))


func on_stage_clear_heal() -> void:
	var pct: float = 0.35 + (0.15 if GateBoons.get_level(boons, "soul_mend") > 0 else 0.0)
	heal(int(round(float(max_hp) * pct)))


func on_enemy_killed() -> void:
	var sm_lv: int = GateBoons.get_level(boons, "soul_mend")
	if sm_lv > 0:
		_kills_for_mend += 1
		var need: int = maxi(3, 6 - sm_lv)
		if _kills_for_mend >= need:
			_kills_for_mend = 0
			heal(12 + sm_lv * 4)


func on_air_slash_hit() -> void:
	if not is_on_floor() and air_hangs_left > 0:
		air_hangs_left -= 1
		velocity.y = minf(velocity.y, AIR_HANG_VY)


func is_parry_active() -> bool:
	return _parry_t > 0.0 and not dead


func try_deflect(from_pos: Vector2) -> bool:
	if not is_parry_active():
		return false
	_parry_t = 0.0
	_dash_cd_t = PARRY_SUCCESS_CD
	_invuln_t = maxf(_invuln_t, PARRY_INVULN)
	add_spirit(PARRY_SPIRIT_GAIN)
	if PARRY_HEAL_HP > 0:
		heal(PARRY_HEAL_HP)
	HitstopController.trigger(0.068, 1.0)
	var reflect_mult: float = PARRY_REFLECT_MULT * (1.25 if hero_key == "luye" else 1.0)
	parry_succeeded.emit(global_position + Vector2(float(facing) * 20.0, -44.0), reflect_mult)
	fx_requested.emit("ring", from_pos, GateArt.GOLD, 98.0)
	sfx_requested.emit("metal_ring", 1.35)
	if _visual != null:
		_visual.trigger_parry_flash()
	return true


func trigger_jump() -> void:
	if dead:
		return
	_jump_buf_t = JUMP_BUFFER


func trigger_jump_release() -> void:
	if velocity.y < JUMP_CUT_THRESHOLD and not _jump_cut_done and not is_dashing and _knock_t <= 0.0:
		velocity.y *= JUMP_CUT_MULT
		_jump_cut_done = true


func trigger_dash() -> void:
	if dead:
		return
	_dash_buf_t = ACTION_BUFFER


func trigger_slash() -> void:
	if dead:
		return
	_slash_buf_t = ACTION_BUFFER


func trigger_art() -> bool:
	if dead:
		return false
	if _knock_t <= 0.0 and spirit >= ART_COST:
		return _execute_art()
	_art_buf_t = ACTION_BUFFER
	return false


func _execute_dash() -> bool:
	if dead or _dash_cd_t > 0.0 or _knock_t > 0.0:
		return false
	if not is_on_floor() and air_dashes_left <= 0:
		return false
	if not is_on_floor():
		air_dashes_left -= 1
	# 瞬步随时自由取消攻击后摇
	_attack_t = 0.0
	_attack_cd = 0.0
	_plunge_active = false
	_lunge_t = 0.0
	var mx: float = _get_move_input()
	if absf(mx) > 0.15:
		facing = -1 if mx < 0.0 else 1
	_dash_t = DASH_DUR
	_dash_cd_t = get_dash_cooldown()
	_parry_t = PARRY_WINDOW
	_invuln_t = maxf(_invuln_t, DASH_DUR)
	is_dashing = true
	if GateBoons.get_level(boons, "swift_step") > 0:
		_swift_crit_ready = true
	velocity.x = float(facing) * DASH_SPEED
	velocity.y = 0.0
	sfx_requested.emit("whoosh", 1.42)
	dash_started.emit(global_position + Vector2(0.0, -36.0), facing, GateBoons.get_level(boons, "frost_dash"))
	if _visual != null:
		_visual.play_action("dash", true, true)
		_visual.squash_stretch(1.30, 0.78)
	return true


func _execute_slash() -> bool:
	if dead or _attack_cd > 0.0 or _knock_t > 0.0 or _dash_t > 0.0:
		return false
	# 75px 贴近轻微吸附朝向，防止差几像素挥空
	if _assist_target_fn.is_valid():
		var t_pos_v: Variant = _assist_target_fn.call(global_position, 75.0)
		if t_pos_v is Vector2:
			var dx_t: float = (t_pos_v as Vector2).x - global_position.x
			if absf(dx_t) > 6.0 and absf(dx_t) <= 75.0:
				facing = -1 if dx_t < 0.0 else 1
	# 下 + 攻击：落燕下劈
	if not is_on_floor() and _is_down_pressed():
		_plunge_active = true
		velocity.y = 700.0
		_attack_t = 0.34
		_attack_cd = 0.22
		_attack_cd_max = 0.22
		sfx_requested.emit("whoosh", 0.78)
		if _visual != null:
			_visual.play_action("attack_02", false, true)
			_visual.squash_stretch(0.76, 1.32)
		return true
	var spd: float = get_attack_speed_mult()
	if not is_on_floor():
		_perform_air_slash(spd)
		return true
	_perform_ground_combo_slash(spd)
	return true


func _execute_art() -> bool:
	if dead or _knock_t > 0.0:
		return false
	# 灵力 100：灵域终结（全屏切屏清弹幕大招）
	if spirit >= SPIRIT_MAX:
		spirit = 0.0
		spirit_changed.emit(spirit, 0.0)
		_invuln_t = maxf(_invuln_t, 1.35)
		_attack_t = 0.42
		_attack_cd = 0.24
		_attack_cd_max = 0.24
		_dash_t = 0.0
		if _visual != null:
			_visual.play_action("ultimate", false, true)
			_visual.trigger_flash(GateArt.GOLD, 0.24)
			_visual.squash_stretch(1.26, 0.80)
		sfx_requested.emit("ult_boom", 1.0)
		art_triggered.emit(hero_key, global_position + Vector2(0.0, -68.0), facing, true)
		return true
	# 灵力 35..99：角色专属灵技（0.25s 无敌）
	if spirit >= ART_COST:
		spirit = maxf(0.0, spirit - ART_COST)
		spirit_changed.emit(spirit, spirit / SPIRIT_MAX)
		_invuln_t = maxf(_invuln_t, 0.30)
		_attack_t = 0.28
		_attack_cd = 0.20
		_attack_cd_max = 0.20
		_dash_t = 0.0
		if hero_key == "wuxian":
			_sword_aura_t = WUXIAN_AURA_DUR
			_sword_aura_tick_cd = 0.0
		elif hero_key == "xiaohei_human":
			_lunge_t = 0.18
			_lunge_vel_x = float(facing) * 740.0
		if _visual != null:
			_visual.play_action("attack_02", false, true)
			_visual.trigger_flash(GateArt.CYAN, 0.16)
			_visual.squash_stretch(1.22, 0.84)
		sfx_requested.emit("teleport" if hero_key != "wuxian" else "metal_ring", 1.2)
		art_triggered.emit(hero_key, global_position + Vector2(0.0, -68.0), facing, false)
		return true
	return false


func bounce_from_hazard(dmg: int, from_x: float) -> bool:
	var took: bool = take_damage(dmg, from_x)
	if took and not dead:
		velocity.y = -340.0
		_knock_t = 0.14
	return took


func take_damage(amount: int, from_x: float) -> bool:
	if dead or cinematic_invuln:
		return false
	# 灵反窗口内被近战命中直接触发弹反
	if is_parry_active():
		return not try_deflect(Vector2(from_x, global_position.y - 64.0))
	if _invuln_t > 0.0:
		return false
	var final_dmg: int = maxi(1, amount)
	if hero_key == "wuxian" and is_crouching:
		final_dmg = maxi(1, int(ceil(float(final_dmg) * 0.5)))
	hp = maxi(0, hp - final_dmg)
	hp_changed.emit(hp, max_hp)
	_invuln_t = INVULN_TIME
	_knock_t = 0.16
	_dash_t = 0.0
	_plunge_active = false
	var push_dir: float = -1.0 if from_x >= global_position.x else 1.0
	velocity = Vector2(push_dir * 165.0, -175.0)
	HitstopController.trigger(0.036, 0.75)
	if _visual != null:
		_visual.trigger_flash(GateArt.ROSE, 0.20)
		_visual.play_action("hurt", false, true)
		_visual.squash_stretch(0.84, 1.18)
	sfx_requested.emit("impact_crit", 0.90)
	fx_requested.emit("damage", global_position + Vector2(0.0, -112.0), GateArt.ROSE, float(final_dmg))
	if hp <= 0:
		dead = true
		player_died.emit()
	return true


func _perform_ground_combo_slash(spd: float) -> void:
	combo_step = (combo_step % 4) + 1
	_combo_reset_t = 0.66
	var dur: float = (0.14 if combo_step < 4 else 0.22) / spd
	_attack_t = dur
	_attack_cd = dur * 0.86
	_attack_cd_max = maxf(0.08, _attack_cd)
	var is_finisher: bool = combo_step == 4
	var is_launch: bool = combo_step == 3
	# 公平判定：随角色等比放大 (~1.38×)，攻击范围仍比视觉刀光弧线扩大约 15%
	var base_w: float = (132.0 if combo_step <= 2 else (154.0 if combo_step == 3 else 212.0)) * 1.15
	var w: float = base_w * get_slash_range_mult()
	var h: float = (110.0 if not is_finisher else 148.0) * 1.15
	var x0: float = global_position.x + (4.0 if facing >= 0 else -4.0 - w)
	var hr := Rect2(x0, global_position.y - h - 2.0, w, h)
	var base_dmg: int = 24 if combo_step == 1 else (28 if combo_step == 2 else (34 if combo_step == 3 else 48))
	var dmg: int = int(round(float(base_dmg) * get_slash_dmg_mult()))
	var is_crit: bool = _swift_crit_ready or is_finisher
	if _swift_crit_ready:
		_swift_crit_ready = false
		dmg = int(round(float(dmg) * (1.8 if hero_key == "luye" else 1.45)))
	var slash_col: Color = GateArt.GOLD if is_crit else (GateArt.PAPER_WHITE if hero_key == "wuxian" else GateArt.CYAN)
	var meta: Dictionary = {
		"step": combo_step,
		"is_air": false,
		"is_crit": is_crit,
		"launch": is_launch,
		"break_shield": is_finisher,
		"can_cut_proj": hero_key == "wuxian",
		"armor_break_lv": GateBoons.get_level(boons, "armor_break"),
	}
	# 挥招轻微前踏步
	_lunge_t = 0.08
	_lunge_vel_x = float(facing) * (220.0 if combo_step < 4 else 310.0)
	melee_triggered.emit(hr, dmg, "slash", facing, meta)
	if is_finisher:
		HitstopController.trigger(0.042, 0.8)
		var chase_lv: int = GateBoons.get_level(boons, "sword_chase")
		if chase_lv > 0:
			projectile_spawned.emit({
				"pos": global_position + Vector2(float(facing) * 62.0, -68.0),
				"vel": Vector2(float(facing) * 580.0, 0.0),
				"dmg": 22 + chase_lv * 14,
				"kind": "chase_wave",
				"color": GateArt.GOLD,
				"life": 1.1,
				"radius": 24.0,
				"pierce": false,
				"homing": true,
				"from_player": true,
			})
	if _visual != null:
		_visual.play_action("attack_01" if (combo_step % 2 == 1) else "attack_02", false, true)
		_visual.squash_stretch(1.18 if is_finisher else 1.10, 0.86 if is_finisher else 0.92)
	sfx_requested.emit("whoosh", 1.0 + float(combo_step) * 0.14)
	var vis_cx: float = global_position.x + float(facing) * (w * 0.44)
	fx_requested.emit("slash", Vector2(vis_cx, global_position.y - 68.0), slash_col, float(facing) * (1.35 if is_finisher else 1.10))


func _perform_air_slash(spd: float) -> void:
	var dur: float = 0.15 / spd
	_attack_t = dur
	_attack_cd = dur * 0.86
	_attack_cd_max = maxf(0.08, _attack_cd)
	if hero_key == "xiaohei_human":
		_lunge_t = 0.09
		_lunge_vel_x = float(facing) * 290.0
	var w: float = 148.0 * 1.15 * get_slash_range_mult()
	var h: float = 116.0 * 1.15
	var x0: float = global_position.x + (0.0 if facing >= 0 else -w)
	var hr := Rect2(x0, global_position.y - h, w, h)
	var dmg: int = int(round(28.0 * get_slash_dmg_mult()))
	var is_crit: bool = _swift_crit_ready
	if _swift_crit_ready:
		_swift_crit_ready = false
		dmg = int(round(float(dmg) * (1.8 if hero_key == "luye" else 1.45)))
	var meta: Dictionary = {
		"step": 1,
		"is_air": true,
		"is_crit": is_crit,
		"launch": false,
		"break_shield": false,
		"can_cut_proj": hero_key == "wuxian",
		"armor_break_lv": GateBoons.get_level(boons, "armor_break"),
	}
	melee_triggered.emit(hr, dmg, "air_slash", facing, meta)
	if _visual != null:
		_visual.play_action("attack_01", false, true)
		_visual.squash_stretch(1.12, 0.90)
	sfx_requested.emit("whoosh", 1.32)
	var vis_cx: float = global_position.x + float(facing) * (w * 0.44)
	fx_requested.emit("slash", Vector2(vis_cx, global_position.y - 66.0), GateArt.GOLD if is_crit else GateArt.CYAN, float(facing) * 1.10)


func _is_down_pressed() -> bool:
	if _override_active:
		return _override_down
	var k_down: bool = Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)
	var t_down: bool = _touch != null and _touch.is_down_held()
	return k_down or t_down


func _is_jump_held() -> bool:
	var k_jump: bool = Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_UP)
	var t_jump: bool = _touch != null and _touch.is_button_held("jump")
	return k_jump or t_jump


func _get_move_input() -> float:
	if _override_active:
		return _override_move
	var mx: float = 0.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		mx -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		mx += 1.0
	if _touch != null:
		var tx: float = _touch.get_move_axis()
		if absf(tx) > absf(mx):
			mx = tx
	return clampf(mx, -1.0, 1.0)


func _unhandled_key_input(event: InputEvent) -> void:
	if dead or not (event is InputEventKey):
		return
	var ke: InputEventKey = event as InputEventKey
	if ke.echo:
		return
	if ke.pressed:
		if ke.keycode == KEY_W or ke.keycode == KEY_SPACE or ke.keycode == KEY_UP:
			trigger_jump()
		elif ke.keycode == KEY_J:
			trigger_slash()
		elif ke.keycode == KEY_K or ke.keycode == KEY_SHIFT:
			trigger_dash()
		elif ke.keycode == KEY_L:
			trigger_art()
	else:
		if ke.keycode == KEY_W or ke.keycode == KEY_SPACE or ke.keycode == KEY_UP:
			trigger_jump_release()


func _physics_process(delta: float) -> void:
	if HitstopController.is_frozen():
		return
	if dead:
		velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
		velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL_SPEED)
		move_and_slide()
		if _visual != null:
			_visual.tick(delta, false, velocity, is_on_floor())
		return

	# 轮询触控单次触发按钮（跃 / 攻 / 闪 / 决）
	if _touch != null:
		if _touch.consume_just_pressed("jump"):
			trigger_jump()
		if _touch.consume_just_pressed("slash"):
			trigger_slash()
		if _touch.consume_just_pressed("dash"):
			trigger_dash()
		if _touch.consume_just_pressed("art"):
			trigger_art()

	var jump_held_now: bool = _is_jump_held()
	if _jump_held_prev and not jump_held_now:
		trigger_jump_release()
	_jump_held_prev = jump_held_now

	# 计时器推进
	_coyote_t = maxf(0.0, _coyote_t - delta)
	_jump_buf_t = maxf(0.0, _jump_buf_t - delta)
	_slash_buf_t = maxf(0.0, _slash_buf_t - delta)
	_dash_buf_t = maxf(0.0, _dash_buf_t - delta)
	_art_buf_t = maxf(0.0, _art_buf_t - delta)
	_invuln_t = maxf(0.0, _invuln_t - delta)
	_attack_t = maxf(0.0, _attack_t - delta)
	_attack_cd = maxf(0.0, _attack_cd - delta)
	_combo_reset_t = maxf(0.0, _combo_reset_t - delta)
	if _combo_reset_t <= 0.0:
		combo_step = 0
	_knock_t = maxf(0.0, _knock_t - delta)
	_dash_t = maxf(0.0, _dash_t - delta)
	_dash_cd_t = maxf(0.0, _dash_cd_t - delta)
	_parry_t = maxf(0.0, _parry_t - delta)
	_lunge_t = maxf(0.0, _lunge_t - delta)
	_sword_aura_t = maxf(0.0, _sword_aura_t - delta)
	_sword_aura_tick_cd = maxf(0.0, _sword_aura_tick_cd - delta)
	_dust_cd = maxf(0.0, _dust_cd - delta)
	is_dashing = _dash_t > 0.0
	is_parry_window = _parry_t > 0.0
	if _drop_through_t > 0.0:
		_drop_through_t = maxf(0.0, _drop_through_t - delta)
		if _drop_through_t <= 0.0:
			collision_mask = MASK_SOLID | MASK_ONEWAY

	# 消费动作输入缓冲（瞬步与灵技可随时打断普通攻击后摇）
	if _dash_buf_t > 0.0 and _execute_dash():
		_dash_buf_t = 0.0
	elif _art_buf_t > 0.0 and _execute_art():
		_art_buf_t = 0.0
	elif _slash_buf_t > 0.0 and _execute_slash():
		_slash_buf_t = 0.0

	var was_on_floor: bool = is_on_floor()
	if was_on_floor:
		_coyote_t = COYOTE_TIME
		air_jumps_left = 1
		air_hangs_left = MAX_AIR_HANGS
		air_dashes_left = _max_air_dashes()
		_jump_cut_done = false
		if _plunge_active:
			_plunge_active = false
			var shock_lv: int = GateBoons.get_level(boons, "dive_shock")
			var pr := Rect2(global_position.x - 92.0 - float(shock_lv) * 44.0, global_position.y - 48.0, 184.0 + float(shock_lv) * 88.0, 54.0)
			melee_triggered.emit(pr, int(round(44.0 * get_slash_dmg_mult())) + shock_lv * 18, "plunge", facing, {
				"launch": shock_lv > 0,
				"break_shield": true,
				"is_crit": true,
				"armor_break_lv": GateBoons.get_level(boons, "armor_break"),
			})
			plunge_landed.emit(global_position, shock_lv)
			sfx_requested.emit("impact", 0.85)
			if _visual != null:
				_visual.trigger_landing(720.0)

	var mx: float = _get_move_input()
	var down_held: bool = _is_down_pressed()
	is_crouching = was_on_floor and down_held and not is_dashing and _knock_t <= 0.0

	# 顶点滞空检测（空中小范围加速，消除僵硬感）
	var in_apex: bool = (not was_on_floor) and (not is_dashing) and (not _plunge_active) and absf(velocity.y) < APEX_VEL_THRESHOLD

	# 水平移动（高响应平滑启停曲线）
	if is_dashing:
		velocity.x = float(facing) * DASH_SPEED
		velocity.y = 0.0
	elif _lunge_t > 0.0:
		velocity.x = _lunge_vel_x
		if not is_on_floor() and hero_key == "xiaohei_human":
			velocity.y = minf(velocity.y, 0.0)
	elif _knock_t > 0.0:
		velocity.x = move_toward(velocity.x, 0.0, 480.0 * delta)
	else:
		var spd: float = get_move_speed() * (0.20 if is_crouching else 1.0)
		var accel: float = 3400.0 if was_on_floor else (2600.0 * (APEX_AIR_ACCEL_MULT if in_apex else 1.0))
		var decel: float = 3200.0 if was_on_floor else 1850.0
		if absf(mx) > 0.05:
			facing = -1 if mx < 0.0 else 1
			velocity.x = move_toward(velocity.x, mx * spd, accel * delta)
		else:
			velocity.x = move_toward(velocity.x, 0.0, decel * delta)

	# 蔚蓝/空洞式跳跃 + 自由打断攻击后摇 + 单向薄板干脆穿透
	if _jump_buf_t > 0.0 and _knock_t <= 0.0 and not is_dashing:
		if was_on_floor and down_held:
			# 干脆穿透薄平台
			_attack_t = 0.0
			_attack_cd = 0.0
			collision_mask = MASK_SOLID
			_drop_through_t = 0.24
			position.y += 5.0
			velocity.y = 220.0
			_jump_buf_t = 0.0
			_coyote_t = 0.0
			_jump_cut_done = true
			sfx_requested.emit("whoosh", 1.08)
			fx_requested.emit("dust", global_position + Vector2(0.0, -4.0), GateArt.PAPER_WHITE, 0.85)
		elif _coyote_t > 0.0:
			# 跳跃自由取消普攻后摇
			_attack_t = 0.0
			_attack_cd = 0.0
			_plunge_active = false
			velocity.y = JUMP_VEL
			_coyote_t = 0.0
			_jump_buf_t = 0.0
			_jump_cut_done = false
			sfx_requested.emit("dice_hop", 1.12)
			fx_requested.emit("dust", global_position + Vector2(0.0, -4.0), GateArt.PAPER_WHITE, 1.25)
			if _visual != null:
				_visual.trigger_takeoff()
		elif air_jumps_left > 0:
			_attack_t = 0.0
			_attack_cd = 0.0
			_plunge_active = false
			air_jumps_left -= 1
			# 立刻清除下坠惯性并给予干脆二段跳初速
			velocity.y = DOUBLE_JUMP_VEL
			_jump_buf_t = 0.0
			_jump_cut_done = false
			sfx_requested.emit("pounce", 1.25)
			fx_requested.emit("ring", global_position + Vector2(0.0, -8.0), GateArt.CYAN, 52.0)
			if _visual != null:
				_visual.trigger_double_jump()

	# 分段重力：顶点滞空 0.55x / 下落 1.32x（最大下落速度 720）
	if not is_dashing:
		var grav_mult: float = 1.0
		if velocity.y > 0.0:
			grav_mult = FALL_GRAV_MULT
		elif in_apex:
			grav_mult = APEX_GRAV_MULT
		velocity.y = minf(velocity.y + GRAVITY * grav_mult * delta, MAX_FALL_SPEED)

	if not is_on_floor():
		_last_air_vy = velocity.y

	# 无限 · 御金剑环持续切割
	if _sword_aura_t > 0.0 and _sword_aura_tick_cd <= 0.0:
		_sword_aura_tick_cd = 0.22
		var sr := Rect2(global_position.x - 88.0, global_position.y - 98.0, 176.0, 112.0)
		melee_triggered.emit(sr, 22, "sword_aura", facing, {
			"can_cut_proj": true,
			"break_shield": false,
			"armor_break_lv": GateBoons.get_level(boons, "armor_break"),
		})

	move_and_slide()

	# 落地缓冲（按瞬时速度分轻/重落地）+ 显式 force 交接 run/idle（杜绝卡死在跳姿）
	if not was_on_floor and is_on_floor() and not _plunge_active:
		var heavy: bool = _last_air_vy >= 540.0
		fx_requested.emit("dust", global_position + Vector2(-12.0, -4.0), GateArt.PAPER_WHITE, 1.45 if heavy else 1.0)
		fx_requested.emit("dust", global_position + Vector2(12.0, -4.0), GateArt.PAPER_WHITE, 1.45 if heavy else 1.0)
		sfx_requested.emit("impact" if heavy else "click", 0.72 if heavy else 0.90)
		if _visual != null:
			_visual.trigger_landing(_last_air_vy)
			if _knock_t <= 0.0 and not is_dashing and _attack_t <= 0.0 and not cinematic_invuln:
				var land_st: String = "run" if absf(velocity.x) > 15.0 else "idle"
				_visual.play_action(land_st, true, true)
		_last_air_vy = 0.0
	elif is_on_floor() and absf(velocity.x) > 120.0 and _dust_cd <= 0.0:
		_dust_cd = 0.14
		fx_requested.emit("dust", global_position + Vector2(-float(facing) * 14.0, -4.0), GateArt.PAPER_WHITE, 0.72)

	# 五段式动作视觉同步 + 落地每帧自愈兜底（杜绝底层停留在 jump/fall）
	if _visual != null:
		_visual.set_facing(facing)
		_visual.set_flags(is_crouching, is_dashing, is_parry_window, _sword_aura_t > 0.0)
		if _knock_t > 0.0:
			_visual.play_action("hurt", false)
		elif is_dashing:
			_visual.play_action("dash", true)
		elif _attack_t > 0.0:
			pass
		elif is_crouching:
			_visual.play_action("guard", true)
		elif absf(velocity.x) > 36.0 and is_on_floor():
			_visual.play_action("run", true)
		elif not is_on_floor():
			_visual.play_action("jump" if velocity.y <= 90.0 else "fall", true)
		else:
			_visual.play_action("idle", true)
		# 每帧自愈兜底：已接地且非攻击/瞬闪/受击/大招锁定时，若底层仍停留在 jump/fall 则强切 run/idle
		if is_on_floor() and _attack_t <= 0.0 and not is_dashing and _knock_t <= 0.0 and not cinematic_invuln and not is_crouching:
			var eff: String = _visual.get_effective_state()
			if eff == "jump" or eff == "fall":
				_visual.play_action("run" if absf(velocity.x) > 15.0 else "idle", true, true)
		_visual.tick(delta, _invuln_t > 0.0, velocity, is_on_floor())

