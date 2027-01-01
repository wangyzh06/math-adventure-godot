class_name GateShot
extends Node
## 使用 --rendering-driver opengl3 截取「众生之门」商业级视觉打磨验收截图到 build/screenshots/。

const OUT_DIR := "res://build/screenshots"


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var packed: PackedScene = load("res://scenes/gate/gate_of_beings.tscn") as PackedScene

	# 图 1：青林夜雨美化后的地面、石阶、浮台、石灯笼与加长玉色血条
	var gate: GateOfBeings = packed.instantiate() as GateOfBeings
	gate.args = {"hero": "xiaohei_human", "stage": 1}
	add_child(gate)
	await _wait_frames(12)
	var p: GatePlayer = gate._player
	p.global_position = Vector2(780.0, 540.0)
	p.facing = 1
	p.spirit = 58.0
	gate._on_player_spirit_changed(58.0, 0.58)
	gate._camera.position = Vector2(960.0, 360.0)
	gate._banner_t = 0.0
	gate._banner_label.modulate.a = 0.0
	if gate._touch != null:
		gate._touch.set_hud_state(0.58, true, false, 0.38, 0.0)
	await _wait_frames(10)
	await _snap("01_bamboo_terrain_hud.png")

	# 图 2：角色跳跃 / 二段跳空中动态姿态（含踏云气环与 3 道淡出残影）
	p.global_position = Vector2(540.0, 340.0)
	p.velocity = Vector2(220.0, -340.0)
	p.facing = 1
	p._visual.play_action("jump", true, true)
	p._visual.trigger_double_jump()
	p._visual.tick(0.06, false, p.velocity, false)
	gate._fx_list.clear()
	gate._fx_list.append({"kind": "ring", "pos": Vector2(540.0, 336.0), "color": GateArt.CYAN, "val": 56.0, "t": 0.06, "dur": 0.5})
	gate._camera.position = Vector2(640.0, 350.0)
	await _wait_frames(2)
	await _snap("02_jump_double_jump_pose.png")

	# 图 3：玄冰机阁主题地面 / 浮台与实战战斗（含伤害飘字、回血灵珠与高清怪物贴图）
	gate.args = {"hero": "xiaohei_human", "stage": 5, "elite": "xuhuai"}
	gate._load_stage(5, false)
	gate._banner_t = 0.0
	gate._banner_label.modulate.a = 0.0
	var p3: GatePlayer = gate._player
	p3.global_position = Vector2(440.0, 540.0)
	p3.spirit = 80.0
	p3.hp = 96
	gate._on_player_hp_changed(96, 120)
	gate._on_player_spirit_changed(80.0, 0.80)
	gate._hp_trail_val = 114.0
	gate._hp_trail_delay = 0.25
	for i in gate._enemies.size():
		if i == 0:
			gate._enemies[i].global_position = Vector2(590.0, 540.0)
			gate._enemies[i].hp = int(gate._enemies[i].max_hp * 0.55)
		elif i == 1:
			gate._enemies[i].global_position = Vector2(760.0, 540.0)
		elif i == 2:
			gate._enemies[i].global_position = Vector2(710.0, 320.0)
		elif i == 3:
			gate._enemies[i].global_position = Vector2(960.0, 540.0)
	if gate._elite_boss != null:
		gate._elite_boss.global_position = Vector2(1140.0, 540.0)
	p3._visual.play_action("attack_02", false, true)
	gate._fx_list.clear()
	gate._fx_list.append({"kind": "slash", "pos": Vector2(525.0, 492.0), "color": GateArt.GOLD, "val": 1.35, "t": 0.02, "dur": 1.0})
	gate._fx_list.append({"kind": "spark", "pos": Vector2(582.0, 490.0), "color": GateArt.GOLD, "val": 1.25, "t": 0.02, "dur": 1.0})
	gate._spawn_heal_orb(Vector2(660.0, 520.0), 15, false)
	gate._float_texts.clear()
	gate._float_texts.append({"pos": Vector2(585.0, 442.0), "vel": Vector2.ZERO, "text": "48", "color": GateArt.GOLD, "size": 26, "t": 0.0, "dur": 1.0})
	gate._float_texts.append({"pos": Vector2(742.0, 456.0), "vel": Vector2.ZERO, "text": "28", "color": GateArt.PAPER_WHITE, "size": 22, "t": 0.0, "dur": 1.0})
	gate._float_texts.append({"pos": Vector2(436.0, 440.0), "vel": Vector2.ZERO, "text": "+15", "color": Color(0.32, 0.96, 0.62), "size": 22, "t": 0.0, "dur": 1.0})
	if gate._touch != null:
		gate._touch.set_hud_state(0.80, true, false, 0.0, 0.0)
	gate._camera.position = Vector2(680.0, 360.0)
	await _wait_frames(3)
	await _snap("03_ice_combat_fx.png")

	# 图 4：受击白条缓冲（低血量预警态）与灵质核心 Boss 战全貌
	gate.args = {"hero": "wuxian", "stage": 3, "boss": "fengxi"}
	gate.hero_key = "wuxian"
	gate._load_stage(3, false)
	gate._banner_t = 0.0
	gate._banner_label.modulate.a = 0.0
	var p4: GatePlayer = gate._player
	p4.global_position = Vector2(480.0, 540.0)
	p4.spirit = 100.0
	p4.hp = 40
	gate._on_player_hp_changed(40, 150)
	gate._hp_trail_val = 96.0
	gate._hp_trail_delay = 0.30
	gate._on_player_spirit_changed(100.0, 1.0)
	if gate._final_boss != null:
		gate._final_boss.global_position = Vector2(1020.0, 540.0)
		gate._final_boss.hp = int(gate._final_boss.max_hp * 0.68)
		gate._on_boss_hp_changed(gate._final_boss.hp, gate._final_boss.max_hp, 1)
	gate._float_texts.clear()
	gate._float_texts.append({"pos": Vector2(468.0, 444.0), "vel": Vector2.ZERO, "text": "-22", "color": GateArt.ROSE, "size": 24, "t": 0.0, "dur": 1.0})
	gate._float_texts.append({"pos": Vector2(990.0, 378.0), "vel": Vector2.ZERO, "text": "灵反！", "color": GateArt.CYAN.lerp(GateArt.GOLD, 0.45), "size": 24, "t": 0.0, "dur": 1.0})
	if gate._touch != null:
		gate._touch.set_hud_state(1.0, true, true, 0.0, 0.0)
	gate._camera.position = Vector2(740.0, 360.0)
	await _wait_frames(10)
	await _snap("04_hp_buffer_boss.png")

	gate.queue_free()
	await _wait_frames(2)
	GameState.reset_save()
	print("GATE SHOTS DONE")
	get_tree().quit(0)


func _wait_frames(n: int) -> void:
	for _i in n:
		await get_tree().process_frame


func _snap(filename: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	if img != null:
		var path: String = ProjectSettings.globalize_path(OUT_DIR + "/" + filename)
		var err: Error = img.save_png(path)
		print("SNAP ", filename, " err=", err, " size=", img.get_size())
	else:
		print("SNAP FAILED ", filename)
