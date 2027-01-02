extends Node
## OpenGL 3.3 四项修复与动态奥义立绘验收截图：
## 1) fix_01_gate_jump_knee_tuck.png —— 小黑·人空中提膝跃起姿态（动态骨骼，告别僵硬站立感）
## 2) fix_02_gate_land_run.png —— 跳跃落地后持续右跑（不再卡死在跳姿）
## 3) fix_03_gate_ult_charge_glint.png —— 众生之门奥义动态立绘关键帧 1（蓄势推近 + 斜向流光扫光）
## 4) fix_04_gate_ult_burst_aberration.png —— 众生之门奥义动态立绘关键帧 2（爆发前冲 + 残影回声 + 色散闪白）
## 5) fix_05_battle_ult_charge.png —— 数学战斗 UltCinematic 动态立绘关键帧 1（蓄势扫光）
## 6) fix_06_battle_ult_burst.png —— 数学战斗 UltCinematic 动态立绘关键帧 2（爆发前冲 + 冲击波）

const OUT_DIR := "res://build/screenshots"


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var packed: PackedScene = load("res://scenes/gate/gate_of_beings.tscn") as PackedScene
	var gate: GateOfBeings = packed.instantiate() as GateOfBeings
	gate.args = {"hero": "xiaohei_human", "stage": 1}
	add_child(gate)
	await _wait_frames(12)
	var p: GatePlayer = gate._player
	gate._banner_t = 0.0
	gate._banner_label.modulate.a = 0.0

	# 图 1：小黑·人空中提膝跃起姿态（动态骨骼 rise phase，固定空中防止软件渲染帧耗时过长导致落地）
	p.set_physics_process(false)
	p.global_position = Vector2(360.0, 310.0)
	p.velocity = Vector2(220.0, -440.0)
	p.facing = 1
	p._visual.set_facing(1)
	p._visual.play_action("jump", true, true)
	p._visual.set_air_phase("rise", -440.0)
	p._visual.trigger_double_jump()
	var rig: CharacterRigV2 = p._visual._hero_anim._v2_rig
	if rig != null:
		for _i in 12:
			rig._update_smooth_skeleton(0.04)
	for _i in 4:
		p._visual.tick(0.016, false, Vector2(220.0, -440.0), false)
	gate._camera.position = Vector2(640.0, 355.0)
	await _wait_frames(2)
	await _snap("fix_01_gate_jump_knee_tuck.png")

	# 图 2：跳跃落地后持续右跑（验证彻底退出跳姿、回到 run 帧）
	p.set_physics_process(true)
	p.global_position = Vector2(560.0, 540.0)
	p.velocity = Vector2(320.0, 0.0)
	p.set_input_override(true, 1.0, false)
	for _i in 16:
		await get_tree().physics_frame
	p.set_input_override(false, 0.0, false)
	gate._camera.position = Vector2(p.global_position.x + 80.0, 360.0)
	await _wait_frames(2)
	print("[SHOT] after land outer=", p._visual._hero_anim.state, " eff=", p._visual.get_effective_state())
	await _snap("fix_02_gate_land_run.png")

	# 图 3：众生之门奥义动态立绘 —— 蓄势扫光帧（t = 0.36s）
	p.set_physics_process(false)
	p.global_position = Vector2(560.0, 540.0)
	gate._camera.position = Vector2(640.0, 360.0)
	gate._start_ult_cinematic("xiaohei_human", p.global_position + Vector2(0.0, -76.0), "双生灵域")
	gate.set_process(false)
	gate.set_physics_process(false)
	gate._ult_t = 0.36
	gate._set_hud_ult_fade(0.08)
	if gate._ult_portrait_actor != null:
		gate._ult_portrait_actor._t = 0.0
		for _i in 18:
			gate._ult_portrait_actor.tick(0.02)
		gate._ult_portrait_actor.visible = true
	if gate._shock_rect != null and gate._shock_mat != null:
		gate._shock_rect.visible = true
		gate._shock_mat.set_shader_parameter("u_progress", 0.20)
		gate._shock_mat.set_shader_parameter("u_intensity", 0.72)
		gate._shock_mat.set_shader_parameter("u_color", Vector3(0.24, 0.86, 0.78))
	gate._iai_canvas.queue_redraw()
	gate._iai_add_canvas.queue_redraw()
	gate._iai_top_canvas.queue_redraw()
	gate._iai_text_canvas.queue_redraw()
	await _wait_frames(2)
	await _snap("fix_03_gate_ult_charge_glint.png")

	# 图 4：众生之门奥义动态立绘 —— 爆发前冲、残影回声与色散闪白帧（t = 0.70s，处于淡出前爆发峰）
	gate._ult_t = 0.70
	if gate._ult_portrait_actor != null:
		for _i in 17:
			gate._ult_portrait_actor.tick(0.02)
		gate._ult_portrait_actor.visible = true
	if gate._shock_rect != null and gate._shock_mat != null:
		gate._shock_rect.visible = true
		gate._shock_mat.set_shader_parameter("u_progress", 0.46)
		gate._shock_mat.set_shader_parameter("u_intensity", 0.80)
	gate._update_ult_particles(0.18)
	gate._iai_canvas.queue_redraw()
	gate._iai_add_canvas.queue_redraw()
	gate._iai_top_canvas.queue_redraw()
	gate._iai_text_canvas.queue_redraw()
	await _wait_frames(2)
	await _snap("fix_04_gate_ult_burst_aberration.png")

	gate.set_physics_process(true)
	gate.set_process(true)
	gate._clear_ult_state()
	gate.queue_free()
	await _wait_frames(4)

	# 图 5 & 图 6：数学战斗 UltCinematic 动态立绘（蓄势扫光 + 爆发前冲）
	var ult := UltCinematic.new()
	add_child(ult)
	ult.play("wuxian")
	await _wait_frames(2)
	ult.set_process(false)
	for child in ult._root.get_children():
		if child is CanvasItem:
			(child as CanvasItem).modulate.a = 1.0
	if ult._flash != null:
		ult._flash.color.a = 0.0
	if ult._portrait_actor != null:
		ult._portrait_actor._t = 0.0
		for _i in 29:
			ult._portrait_actor.tick(0.05) # 1.45s -> 蓄势扫光
	if ult._mat != null:
		ult._mat.set_shader_parameter("u_progress", 0.14)
		ult._mat.set_shader_parameter("u_intensity", 0.45)
	await _wait_frames(2)
	await _snap("fix_05_battle_ult_charge.png")

	if ult._portrait_actor != null:
		for _i in 28:
			ult._portrait_actor.tick(0.05) # 2.85s -> 爆发前冲 + 残影 + 色散
	if ult._mat != null:
		ult._mat.set_shader_parameter("u_progress", 0.42)
		ult._mat.set_shader_parameter("u_intensity", 0.85)
	await _wait_frames(2)
	await _snap("fix_06_battle_ult_burst.png")

	ult.queue_free()
	await _wait_frames(2)
	GameState.reset_save()
	print("FIX SHOTS DONE")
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
