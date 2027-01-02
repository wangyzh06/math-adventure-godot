class_name GateTest
extends Node
## 「众生之门」《胧村正》剑戟版自动化回归测试：
## 1) 门票兑换与单局金币封顶 <= 180
## 2) 4 段疾风连斩、空中滞空微调、瞬步取消后摇与见切弹反飞弹（2.2x + 回 30 灵力 + 重置冷却）
## 3) 专属秘技（35 灵力）与满灵力断空居合（100 灵力清弹幕）
## 4) 灵纹赐福抽取与叠加生效（Lv.3 上限）
## 5) 无限循环动态难度（stage_idx 1 -> 4 -> 7 周目/词缀/双词缀小队长）
## 6) 「继续挑战 / 从头再来」检查点持久化闭环
## 7) 倒计时暂停冻结、退出恢复 drag_scroll_enabled 与 Engine.time_scale == 1.0

var _fails: int = 0
var _checks: int = 0


func _check(cond: bool, label: String) -> void:
	_checks += 1
	if cond:
		print("[PASS] ", label)
	else:
		_fails += 1
		print("[FAIL] ", label)


func _ready() -> void:
	print("=== Gate of Beings (Luo Xiaohei Edition) Test ===")
	_test_ticket_and_coin_cap()
	_test_boons_system()
	_test_checkpoint_persistence()
	await _test_combat_and_looping()
	await _test_main_drag_scroll_toggle()
	GameState.reset_save()
	print("=== Gate Test Done: %d checks, %d failed ===" % [_checks, _fails])
	get_tree().quit(0 if _fails == 0 else 1)


func _test_ticket_and_coin_cap() -> void:
	GameState.reset_save()
	var cost: int = GameState.get_gate_ticket_cost()
	_check(cost == 300, "ticket cost is 300")
	GameState.coins = 299
	var fail_res: Dictionary = GameState.buy_gate_ticket()
	_check(not bool(fail_res.get("ok", true)), "buy fails when coins < 300")
	GameState.coins = 350
	var ok_res: Dictionary = GameState.buy_gate_ticket()
	_check(bool(ok_res.get("ok", false)) and GameState.gate_tickets == 1 and GameState.coins == 50, "buy succeeds and deducts 300")
	_check(GameState.consume_gate_ticket() and GameState.gate_tickets == 0, "consume ticket works")
	_check(not GameState.consume_gate_ticket(), "consume fails at 0")

	# 单局金币强制封顶 <= 180（严格低于 300 门票）
	var rw: Dictionary = GameState.finish_gate(true, 5000, 200, 999, 7)
	_check(int(rw.get("coins", 999)) <= 180, "finish_gate enforces coin cap <= 180")
	_check(int(rw.get("gems", 0)) >= 6 and int(rw.get("hero_shards", 0)) >= 3, "high stage rewards scale gems/shards")


func _test_boons_system() -> void:
	var b: Dictionary = {}
	var picks: Array[String] = GateBoons.roll_choices(b, 3, 42)
	_check(picks.size() == 3, "roll_choices returns 3 boons")
	_check(picks[0] != picks[1] and picks[1] != picks[2], "roll_choices returns distinct boons")
	var lv1: int = GateBoons.apply_boon(b, "wide_edge")
	var lv2: int = GateBoons.apply_boon(b, "wide_edge")
	var lv3: int = GateBoons.apply_boon(b, "wide_edge")
	var lv4: int = GateBoons.apply_boon(b, "wide_edge")
	_check(lv1 == 1 and lv2 == 2 and lv3 == 3 and lv4 == 3, "boon stacks up to Lv.3 max")
	_check(GateBoons.total_picks(b) == 3, "total_picks sums boon levels")
	var after_max: Array[String] = GateBoons.roll_choices(b, 9, 100)
	_check(not after_max.has("wide_edge"), "maxed boon excluded from roll_choices")


func _test_checkpoint_persistence() -> void:
	GameState.reset_save()
	# 第 1 境且无赐福不标记可继续
	GameState.save_gate_checkpoint(1, "xiaohei_human", {}, 100)
	_check(not GameState.gate_has_continue, "stage 1 with no boons does not mark continue")
	# 第 4 境带赐福保存检查点并持久化读写
	GameState.save_gate_checkpoint(4, "luye", {"swift_step": 2, "thunder_parry": 1}, 2400)
	_check(GameState.gate_has_continue, "stage 4 checkpoint marks continue")
	GameState.gate_saved_stage = 1
	GameState.gate_saved_boons = {}
	GameState.gate_has_continue = false
	GameState.load_save()
	_check(GameState.gate_has_continue and GameState.gate_saved_stage == 4 and GameState.gate_saved_hero == "luye", "checkpoint persists across load_save")
	_check(int(GameState.gate_saved_boons.get("swift_step", 0)) == 2, "checkpoint preserves boons")
	GameState.clear_gate_checkpoint()
	_check(not GameState.gate_has_continue and GameState.gate_saved_stage == 1 and GameState.gate_saved_boons.is_empty(), "clear_gate_checkpoint resets cleanly")


func _test_combat_and_looping() -> void:
	var packed: PackedScene = load("res://scenes/gate/gate_of_beings.tscn") as PackedScene
	_check(packed != null, "gate_of_beings.tscn loads cleanly")
	if packed == null:
		return

	# 三角色大血量差异（小黑 120 / 无限 150 / 鹿野 110）
	var g_wx: GateOfBeings = packed.instantiate() as GateOfBeings
	g_wx.args = {"hero": "wuxian", "stage": 1}
	add_child(g_wx)
	await get_tree().physics_frame
	_check(g_wx._player.max_hp == 150 and g_wx._player.hp == 150, "wuxian max_hp == 150")
	g_wx.queue_free()
	await get_tree().process_frame

	var g_ly: GateOfBeings = packed.instantiate() as GateOfBeings
	g_ly.args = {"hero": "luye", "stage": 1}
	add_child(g_ly)
	await get_tree().physics_frame
	_check(g_ly._player.max_hp == 110 and g_ly._player.air_dashes_left == 2, "luye max_hp == 110 and 2 air dashes")
	g_ly.queue_free()
	await get_tree().process_frame

	# 第 1 境战斗与手感测试
	var gate: GateOfBeings = packed.instantiate() as GateOfBeings
	gate.args = {"hero": "xiaohei_human", "stage": 1}
	add_child(gate)
	for _i in 4:
		await get_tree().physics_frame
	var p: GatePlayer = gate._player
	_check(p.max_hp == 120 and is_equal_approx(GatePlayer.INVULN_TIME, 1.50), "xiaohei max_hp == 120 and invuln == 1.5s")
	_check(is_equal_approx(GatePlayer.PARRY_WINDOW, 0.15), "parry window tightened to 0.15s")
	_check(GatePlayer.DASH_CD >= 0.65 and is_equal_approx(GatePlayer.DASH_DUR, 0.14), "dash cooldown >= 0.65s and invuln == 0.14s")
	_check(p.get_hurt_rect().size.x <= 54.5 and p.get_hurt_rect().size.y <= 94.5, "player hurtbox scaled & shrunk ~18% for fairness")
	var ww_b0: float = float(gate._level_data.get("world_width", 0.0))
	_check(ww_b0 >= 10400.0 and ww_b0 <= 12800.0, "biome 0 map lengthened to 10400-12800px (got %.0f)" % ww_b0)
	_check(gate._progress_bar_ctrl != null, "top HUD stage progress bar exists")
	_check(gate._player._visual._hero_anim.size.y >= 190.0, "gate hero visual enlarged (size.y=%.0f)" % gate._player._visual._hero_anim.size.y)
	_check(GateTouchControls.JOY_BASE_RADIUS * 2.0 >= 156.0 and GateTouchControls.JOY_BASE_RADIUS * 2.0 <= 168.0, "touch joystick base diameter in 156-168px")
	_check(GateTouchControls.SLASH_DIAMETER >= 122.0 and GateTouchControls.SLASH_DIAMETER <= 130.0, "touch slash button diameter in 122-130px")
	_check(GateTouchControls.AUX_DIAMETER >= 104.0 and GateTouchControls.AUX_DIAMETER <= 112.0, "touch aux button diameter in 104-112px")
	p.set_boons({"wide_edge": 2, "thunder_parry": 1, "sword_chase": 1})

	# 4 段连斩 + 瞬步/跳跃自由取消后摇（通过 0.15s 输入缓冲）
	var steps: Array[int] = []
	for _i in 4:
		p._attack_cd = 0.0
		p.trigger_slash()
		p._execute_slash()
		steps.append(p.combo_step)
	_check(steps == [1, 2, 3, 4], "ground 4-hit combo advances 1->2->3->4")
	HitstopController.clear()
	p.trigger_dash()
	await get_tree().physics_frame
	_check(p.is_dashing and p.is_parry_active(), "dash cancels slash and opens 0.15s parry window")

	# 可变跳高 + 五段动画状态与缩放
	HitstopController.clear()
	p._dash_t = 0.0
	p.is_dashing = false
	p._parry_t = 0.0
	p._knock_t = 0.0
	p.global_position = Vector2(180.0, 540.0)
	p.velocity = Vector2.ZERO
	await get_tree().physics_frame
	await get_tree().physics_frame
	p.trigger_jump()
	await get_tree().physics_frame
	var vy_rise: float = p.velocity.y
	if vy_rise >= -400.0:
		print("[DBG] takeoff fail: pos=", p.global_position, " floor=", p.is_on_floor(), " coyote=", p._coyote_t, " jbuf=", p._jump_buf_t, " dash=", p.is_dashing, " hs=", HitstopController.is_frozen(), " vy=", p.velocity.y, " state=", p._visual.get_air_visual_state())
	_check(vy_rise < -400.0 and p._visual.get_air_visual_state() == "takeoff", "jump takeoff triggers stretch (state=%s vy=%.1f)" % [p._visual.get_air_visual_state(), vy_rise])
	p.trigger_jump_release()
	_check(p.velocity.y > vy_rise * 0.65, "variable jump release cuts upward velocity (before=%.1f after=%.1f)" % [vy_rise, p.velocity.y])

	# 空中骨骼动态验证（上升提膝 vs 下落伸展）
	var rig: CharacterRigV2 = p._visual._hero_anim._v2_rig
	if rig != null:
		p._visual.play_action("jump", true, true)
		p.global_position = Vector2(180.0, 220.0)
		p.velocity = Vector2(0.0, -420.0)
		p._visual.set_air_phase("rise", -420.0)
		await get_tree().process_frame
		for _i in 10:
			rig._update_smooth_skeleton(0.04)
		var pose_rise: Dictionary = rig.get_cur_pose()
		p.global_position = Vector2(180.0, 220.0)
		p.velocity = Vector2(0.0, 420.0)
		p._visual.set_air_phase("fall", 420.0)
		await get_tree().process_frame
		for _i in 10:
			rig._update_smooth_skeleton(0.04)
		var pose_fall: Dictionary = rig.get_cur_pose()
		var thigh_diff: float = absf(float(pose_rise.get("th_f", 0.0)) - float(pose_fall.get("th_f", 0.0)))
		var arm_diff: float = absf(float(pose_rise.get("ua_b", 0.0)) - float(pose_fall.get("ua_b", 0.0)))
		_check(thigh_diff > 18.0 and arm_diff > 40.0, "jump rig limbs dynamically transition rise->fall (thigh_diff=%.1f arm_diff=%.1f)" % [thigh_diff, arm_diff])

	# 二段跳清除下坠惯性 + 直身踏云（无 360° 旋转）+ 2 圈踏云气环与 3 道残影
	p.global_position = Vector2(180.0, 260.0)
	p.velocity = Vector2(0.0, 280.0)
	p.is_dashing = false
	p._dash_t = 0.0
	await get_tree().physics_frame
	p._coyote_t = 0.0
	p.air_jumps_left = 1
	p.trigger_jump()
	await get_tree().physics_frame
	var dj_rot_deg: float = absf(rad_to_deg(p._visual._pivot.rotation))
	if p.velocity.y >= -450.0 or p._visual.get_air_visual_state() != "double":
		print("[DBG] double fail: pos=", p.global_position, " floor=", p.is_on_floor(), " ceil=", p.is_on_ceiling(), " vy=", p.velocity.y, " coyote=", p._coyote_t, " jbuf=", p._jump_buf_t, " air_j=", p.air_jumps_left, " dash=", p.is_dashing, " knock=", p._knock_t, " hs=", HitstopController.is_frozen(), " state=", p._visual.get_air_visual_state())
	_check(p.velocity.y < -450.0 and p._visual.get_air_visual_state() == "double", "double jump clears fall vel and enters cloud leap state (vy=%.1f state=%s)" % [p.velocity.y, p._visual.get_air_visual_state()])
	_check(dj_rot_deg <= 12.0, "double jump stays upright with no 360-deg rigid spin (rot=%.1f deg)" % dj_rot_deg)
	_check(p._visual._cloud_rings.size() >= 2 and p._visual._afterimages.size() >= 3, "double jump spawns 2 cloud rings and 3 afterimages")

	# 防卡跳姿硬性回归：落地后持续右跑 10 帧，HeroAnim.state == "run" 且底层 != "jump"/"fall"
	p.global_position = Vector2(180.0, 540.0)
	p.velocity = Vector2(240.0, 0.0)
	p.set_input_override(true, 1.0, false)
	for _i in 10:
		await get_tree().physics_frame
	p.set_input_override(false, 0.0, false)
	var eff_after_land: String = p._visual.get_effective_state()
	_check(p._visual._hero_anim.state == "run" and eff_after_land == "run", "landing and running exits jump pose cleanly (outer=%s eff=%s)" % [p._visual._hero_anim.state, eff_after_land])

	# 空中滞空微调（最多 3 次）
	p.global_position = Vector2(180.0, 260.0)
	p.velocity = Vector2(0.0, 220.0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var hangs0: int = p.air_hangs_left
	p.on_air_slash_hit()
	_check(p.velocity.y <= -110.0 and p.air_hangs_left == hangs0 - 1, "air slash hit gives upward hang boost")

	# 落地压扁缓冲
	p._visual.trigger_landing(620.0)
	_check(p._visual._scale_fx.x > 1.20 and p._visual._scale_fx.y < 0.80, "heavy landing triggers squash scale")

	# 灵纹赐福三选一弹窗无报错弹出
	gate.open_boon_modal()
	_check(gate.has_meta("__modal_gate_boon") and get_tree().paused, "open_boon_modal opens and pauses countdown")
	if gate.has_meta("__modal_gate_boon"):
		var ml: Variant = gate.get_meta("__modal_gate_boon")
		if is_instance_valid(ml):
			(ml as Node).queue_free()
		gate.remove_meta("__modal_gate_boon")
	get_tree().paused = false
	gate.paused_by_ui = false
	await get_tree().process_frame

	# 受击白条延迟 0.35s 缓冲 + 尖刺 8 伤害轻弹
	p._invuln_t = 0.0
	p._parry_t = 0.0
	p.hp = 100
	gate._on_player_hp_changed(100, 120)
	var took_spike: bool = p.bounce_from_hazard(8, p.global_position.x)
	_check(took_spike and p.hp == 92 and p.velocity.y < -250.0, "hazard spike deals 8 dmg and pops hero upward")
	_check(gate._hp_trail_val >= 99.9 and gate._hp_trail_delay > 0.25, "HP white buffer holds previous value for 0.35s delay")

	# 灵反重平衡验证：窗口 0.15s、0 HP 回血、+18 灵力、1.5x 反射、0.22s 冷却重置、0.32s 无敌
	p.hp = 80
	p.spirit = 0.0
	p._dash_cd_t = 0.65
	p._parry_t = GatePlayer.PARRY_WINDOW
	gate._projectiles.clear()
	gate._projectiles.append({
		"pos": p.global_position + Vector2(0.0, -56.0),
		"vel": Vector2(-240.0, 0.0),
		"dmg": 10,
		"kind": "test_orb",
		"color": GateArt.ROSE,
		"life": 1.5,
		"radius": 18.0,
		"pierce": false,
		"from_player": false,
	})
	gate._update_projectiles(0.016, p.get_hurt_rect())
	HitstopController.clear()
	_check(gate._projectiles.size() == 1 and bool(gate._projectiles[0]["from_player"]), "deflect reflects enemy projectile")
	_check((gate._projectiles[0]["vel"] as Vector2).x > 0.0 and int(gate._projectiles[0]["dmg"]) == 54, "reflected projectile reverses at 1.5x multiplier (dmg=%d)" % int(gate._projectiles[0]["dmg"]))
	_check(is_equal_approx(p.spirit, 18.0) and p.hp == 80 and is_equal_approx(p._dash_cd_t, 0.22), "deflect restores +18 spirit, 0 HP, and resets dash cooldown to 0.22s")

	# Boss 2.5s 灵反硬直内置冷却验证
	var test_boss := GateBoss.new()
	gate.add_child(test_boss)
	test_boss.setup("fengxi", Vector2(400.0, 540.0), 80.0, 900.0, 540.0, 1)
	test_boss.active = true
	test_boss._state = "windup"
	_check(test_boss.try_parry_stun(), "boss accepts first parry stun")
	test_boss._state = "windup"
	_check(not test_boss.try_parry_stun(), "boss rejects second parry stun during 2.5s ICD")
	test_boss.queue_free()

	# 回血灵珠吸附拾取（+15 HP）
	p.hp = 70
	gate._heal_orbs.clear()
	gate._spawn_heal_orb(p.global_position + Vector2(0.0, -54.0), 15, false)
	gate._update_heal_orbs(0.016, p.get_hurt_rect())
	_check(p.hp == 85, "heal orb restores +15 HP on pickup")

	# 专属秘技（35 灵力）
	p.spirit = 50.0
	p._knock_t = 0.0
	_check(p.trigger_art() and is_equal_approx(p.spirit, 15.0), "spirit art consumes 35 spirit")

	# 满灵力灵域终结 + 动态 UltPortraitActor 多帧运动/着色器变化断言
	gate._projectiles.append({
		"pos": Vector2(400.0, 400.0),
		"vel": Vector2(-180.0, 0.0),
		"dmg": 10,
		"kind": "enemy_orb",
		"color": GateArt.ROSE,
		"life": 2.0,
		"radius": 14.0,
		"pierce": false,
		"from_player": false,
	})
	p.spirit = 100.0
	_check(p.trigger_art() and is_zero_approx(p.spirit), "full spirit triggers finisher and consumes 100 spirit")
	_check(gate._ult_active and gate._iai_layer.layer >= 40 and p.cinematic_invuln, "finisher activates DomainFinishLayer >= 40 with cinematic invuln")
	_check(gate._shock_rect != null and gate._iai_add_canvas != null and gate._iai_top_canvas != null and gate._iai_text_canvas != null, "finisher shader shockwave rect, additive canvas, band canvas, and text canvas exist")
	_check(gate._ult_portrait_actor != null and is_instance_valid(gate._ult_portrait_actor), "finisher spawns dynamic UltPortraitActor")
	if gate._ult_portrait_actor != null:
		var actor: UltPortraitActor = gate._ult_portrait_actor
		actor.tick(0.18)
		var p1_pos: Vector2 = actor.get_main_position()
		var p1_sc: Vector2 = actor.get_main_scale()
		var p1_rot: float = actor.get_main_rotation()
		var p1_time: float = float(actor.get_shader_param("u_time"))
		var p1_glint: float = float(actor.get_shader_param("u_glint_pos"))
		actor.tick(0.54)
		var p2_pos: Vector2 = actor.get_main_position()
		var p2_sc: Vector2 = actor.get_main_scale()
		var p2_rot: float = actor.get_main_rotation()
		var p2_time: float = float(actor.get_shader_param("u_time"))
		var p2_glint: float = float(actor.get_shader_param("u_glint_pos"))
		var p2_aberr: float = float(actor.get_shader_param("u_aberration"))
		_check(p1_pos.distance_to(p2_pos) > 1.0 or p1_sc.distance_to(p2_sc) > 0.03 or absf(p1_rot - p2_rot) > 0.2, "UltPortraitActor transforms continuously across delta frames")
		_check(p2_time > p1_time and absf(p2_glint - p1_glint) > 0.2 and p2_aberr > 0.0, "UltPortraitActor shader time, glint_pos, and aberration animate dynamically")
	_check(gate._avatar_ctrl != null and gate._boon_bar_ctrl != null, "HUD circular hero avatar slot and mini boon bar exist")
	_check(gate._hud_root.modulate.a <= 0.12 and gate._touch._root.modulate.a <= 0.12, "HUD and touch controls fade <= 0.12 during finisher")
	_check(gate._banner_label.modulate.a <= 0.01, "ordinary banner cleared during finisher to prevent ghost text")
	var enemy_proj_left: int = 0
	for pr_v in gate._projectiles:
		if not bool((pr_v as Dictionary).get("from_player", false)):
			enemy_proj_left += 1
	_check(enemy_proj_left == 0, "finisher clears all enemy projectiles")
	gate._clear_ult_state()
	_check(not gate._ult_active and not p.cinematic_invuln and gate._ult_portrait_actor == null, "finisher cleanup clears active state, invuln, and dynamic portrait actor")
	_check(is_equal_approx(gate._hud_root.modulate.a, 1.0) and is_equal_approx(gate._touch._root.modulate.a, 1.0), "HUD and touch controls restore to alpha 1.0 after finisher")
	_check(not gate._shock_rect.visible, "shockwave shader rect hidden after finisher cleanup")

	# 过境回复 35% 最大生命 + 下调后小怪血量与预警时长
	p.hp = 40
	p.on_stage_clear_heal()
	_check(p.hp == 82, "stage clear heals 35% max HP (40 -> 82)")
	var s1_en_cnt: int = gate._enemies.size()
	var s1_hp: int = gate._enemies[0].max_hp if s1_en_cnt > 0 else 0
	_check(s1_hp > 0 and s1_hp <= 46, "stage 1 normal enemy HP lowered (<= 46, got %d)" % s1_hp)
	_check(gate._enemies[0]._windup_total >= 0.45, "enemy telegraph windup >= 0.45s (got %.2f)" % gate._enemies[0]._windup_total)

	# 无限循环动态难度验证：stage 1 -> 4 -> 7
	gate._load_stage(4, false)
	await get_tree().physics_frame
	_check(gate.loop_num == 2 and gate.biome_idx == 0, "stage 4 maps to loop 2 biome 0")
	var has_affix_l2: bool = false
	for en in gate._enemies:
		if not en.affixes.is_empty():
			has_affix_l2 = true
			break
	_check(has_affix_l2, "loop 2 enemies carry affixes")

	gate._load_stage(7, false)
	await get_tree().physics_frame
	_check(gate.loop_num == 3 and gate._enemies.size() >= s1_en_cnt, "stage 7 maps to loop 3 with scaled waves")
	var has_captain_l3: bool = false
	for en in gate._enemies:
		if en.is_captain and en.affixes.size() >= 2:
			has_captain_l3 = true
			break
	_check(has_captain_l3, "loop 3 spawns dual-affix captains")
	if gate._enemies.size() > 0 and s1_hp > 0:
		_check(gate._enemies[0].max_hp > s1_hp, "loop 3 enemy hp scales up moderately")

	# 倒计时扣减与暂停冻结
	var t_before: float = gate.time_left
	for _i in 10:
		await get_tree().physics_frame
	_check(gate.time_left < t_before, "countdown decreases when unpaused")
	get_tree().paused = true
	var t_paused: float = gate.time_left
	for _i in 10:
		await get_tree().physics_frame
	_check(is_equal_approx(gate.time_left, t_paused), "countdown freezes when paused")
	get_tree().paused = false

	gate.queue_free()
	await get_tree().process_frame
	_check(is_equal_approx(Engine.time_scale, 1.0), "Engine.time_scale stays 1.0 after exiting gate")


func _wait_switch_idle(main_node: Control, max_frames: int = 120) -> void:
	for _i in max_frames:
		await get_tree().process_frame
		if not bool(main_node.get("_switching")):
			return


func _test_main_drag_scroll_toggle() -> void:
	var main_packed: PackedScene = load("res://main.tscn") as PackedScene
	_check(main_packed != null, "main.tscn loads cleanly")
	if main_packed == null:
		return
	var main_node: Control = main_packed.instantiate() as Control
	add_child(main_node)
	await _wait_switch_idle(main_node)
	_check(bool(main_node.get("drag_scroll_enabled")), "drag_scroll_enabled true on menu")
	main_node.call("switch_to", "gate", {"hero": "xiaohei_human", "stage": 1}, true)
	await _wait_switch_idle(main_node)
	_check(not bool(main_node.get("drag_scroll_enabled")), "drag_scroll_enabled disabled while in gate")
	main_node.call("switch_to", "menu", {}, true)
	await _wait_switch_idle(main_node)
	_check(bool(main_node.get("drag_scroll_enabled")), "drag_scroll_enabled restored after exiting gate")
	_check(is_equal_approx(Engine.time_scale, 1.0), "Engine.time_scale == 1.0 after returning to menu")
	main_node.queue_free()
	await get_tree().process_frame
