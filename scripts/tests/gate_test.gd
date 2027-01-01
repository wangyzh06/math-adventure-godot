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
	print("=== Gate of Beings (Muramasa Edition) Test ===")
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

	# 三角色属性差异
	var g_wx: GateOfBeings = packed.instantiate() as GateOfBeings
	g_wx.args = {"hero": "wuxian", "stage": 1}
	add_child(g_wx)
	await get_tree().physics_frame
	_check(g_wx._player.max_hp == 6, "wuxian max_hp == 6")
	g_wx.queue_free()
	await get_tree().process_frame

	var g_ly: GateOfBeings = packed.instantiate() as GateOfBeings
	g_ly.args = {"hero": "luye", "stage": 1}
	add_child(g_ly)
	await get_tree().physics_frame
	_check(g_ly._player.air_dashes_left == 2, "luye has 2 air dashes")
	g_ly.queue_free()
	await get_tree().process_frame

	# 第 1 境战斗测试
	var gate: GateOfBeings = packed.instantiate() as GateOfBeings
	gate.args = {"hero": "xiaohei_human", "stage": 1}
	add_child(gate)
	for _i in 4:
		await get_tree().physics_frame
	var p: GatePlayer = gate._player
	p.set_boons({"wide_edge": 2, "thunder_parry": 1, "sword_chase": 1})

	# 4 段连斩 + 瞬步取消后摇
	var steps: Array[int] = []
	for _i in 4:
		p._attack_cd = 0.0
		p.trigger_slash()
		steps.append(p.combo_step)
	_check(steps == [1, 2, 3, 4], "ground 4-hit combo advances 1->2->3->4")
	p.trigger_dash()
	_check(p.is_dashing and p.is_parry_active(), "dash cancels slash and opens parry window")

	# 空中滞空微调（最多 3 次）
	HitstopController.clear()
	p._dash_t = 0.0
	p.is_dashing = false
	p._parry_t = 0.0
	p.global_position = Vector2(180.0, 260.0)
	p.velocity = Vector2(0.0, 220.0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var hangs0: int = p.air_hangs_left
	p.on_air_slash_hit()
	_check(p.velocity.y <= -110.0 and p.air_hangs_left == hangs0 - 1, "air slash hit gives upward hang boost (floor=%s vy=%.1f hangs=%d->%d)" % [p.is_on_floor(), p.velocity.y, hangs0, p.air_hangs_left])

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

	# 见切弹反飞弹：2.2x 反射 + 回 30 灵力 + 重置瞬步冷却
	p.spirit = 0.0
	p._dash_cd_t = 0.35
	p._parry_t = 0.18
	gate._projectiles.clear()
	gate._projectiles.append({
		"pos": p.global_position + Vector2(0.0, -36.0),
		"vel": Vector2(-300.0, 0.0),
		"dmg": 1,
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
	_check((gate._projectiles[0]["vel"] as Vector2).x > 0.0, "reflected projectile reverses direction")
	_check(p.spirit >= 30.0 and is_zero_approx(p._dash_cd_t), "deflect restores 30 spirit and resets dash cooldown")

	# 专属秘技（35 灵力）
	p.spirit = 50.0
	p._knock_t = 0.0
	_check(p.trigger_art() and is_equal_approx(p.spirit, 15.0), "spirit art consumes 35 spirit")

	# 满灵力断空居合清弹幕
	gate._projectiles.append({
		"pos": Vector2(400.0, 400.0),
		"vel": Vector2(-200.0, 0.0),
		"dmg": 1,
		"kind": "enemy_orb",
		"color": GateArt.ROSE,
		"life": 2.0,
		"radius": 14.0,
		"pierce": false,
		"from_player": false,
	})
	p.spirit = 100.0
	_check(p.trigger_art() and is_zero_approx(p.spirit), "full spirit triggers Iai and consumes 100 spirit")
	var enemy_proj_left: int = 0
	for pr_v in gate._projectiles:
		if not bool((pr_v as Dictionary).get("from_player", false)):
			enemy_proj_left += 1
	_check(enemy_proj_left == 0, "Iai clears all enemy projectiles")

	# 无限循环动态难度验证：stage 1 -> 4 -> 7
	var s1_en_cnt: int = gate._enemies.size()
	var s1_hp: int = gate._enemies[0].max_hp if s1_en_cnt > 0 else 0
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
