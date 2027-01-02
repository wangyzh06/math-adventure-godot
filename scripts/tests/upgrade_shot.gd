extends Node
## OpenGL 3.3 视觉验收截图：
## 1) 众生之门：放大后主角与怪物比例 + 加长地图进度条 + 放大摇杆与跃/攻/闪/决按钮
## 2) 众生之门：二段跳直身轻功踏云气环与残影（无 360° 僵硬旋转）
## 3) 众生之门：小黑「双生灵域」全屏大招主特效绽放瞬间
## 4) 众生之门：无限「万剑归宗」全屏大招主特效绽放瞬间
## 5) 数学战斗：放大后主角与怪物比例（无遮挡）
## 6) 主菜单：放大后角色展示立绘（零溢出）

const OUT_DIR := "res://build/screenshots"


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var packed: PackedScene = load("res://scenes/gate/gate_of_beings.tscn") as PackedScene

	# 图 1：常态（石砖青苔地形 + 圆形头像 + 灵纹徽章 + 卷轴进度条 + 鎏金玉石按键 + 边缘高光 + 古风灵币）
	var gate: GateOfBeings = packed.instantiate() as GateOfBeings
	gate.args = {"hero": "xiaohei_human", "stage": 1, "boons": {"wide_edge": 2, "swift_step": 1, "spirit_flow": 1}}
	add_child(gate)
	await _wait_frames(14)
	var p: GatePlayer = gate._player
	p.global_position = Vector2(2260.0, 540.0)
	p.facing = 1
	p.spirit = 100.0
	gate._on_player_spirit_changed(100.0, 1.0)
	if gate._enemies.size() >= 2:
		gate._enemies[0].global_position = Vector2(2560.0, 540.0)
		gate._enemies[1].global_position = Vector2(2760.0, 540.0)
	gate._camera.position = Vector2(2480.0, 360.0)
	gate._banner_t = 0.0
	gate._banner_label.modulate.a = 0.0
	if gate._boon_bar_ctrl != null:
		gate._boon_bar_ctrl.queue_redraw()
	if gate._touch != null:
		gate._touch.set_hud_state(1.0, true, true, 0.0, 0.0)
	await _wait_frames(8)
	await _snap("upgrade_01_gate_scaled_hud.png")

	# 图 2：二段跳直身踏云跃（2 圈明晰青白双弧气环 + 5 道上冲风丝 + 3 道残影）
	p.global_position = Vector2(2160.0, 340.0)
	p.velocity = Vector2(240.0, -340.0)
	p.facing = 1
	p._visual.play_action("dash", true, true)
	p._visual.trigger_double_jump()
	p._visual.tick(0.08, false, p.velocity, false)
	gate._float_texts.clear()
	gate._camera.position = Vector2(2280.0, 355.0)
	await _wait_frames(2)
	await _snap("upgrade_02_gate_cloud_double_jump.png")

	# 图 3：小黑「双生灵域」全屏大招（Shader 扭曲波纹 + 黑青水墨裂隙 + 无重影无遮挡切入标题）
	p.global_position = Vector2(2360.0, 540.0)
	gate._camera.position = Vector2(2480.0, 360.0)
	gate._start_ult_cinematic("xiaohei_human", p.global_position + Vector2(0.0, -76.0), "双生灵域")
	gate._ult_t = 0.50
	gate._set_hud_ult_fade(0.08)
	if gate._shock_rect != null and gate._shock_mat != null:
		gate._shock_rect.visible = true
		gate._shock_mat.set_shader_parameter("u_progress", 0.34)
		gate._shock_mat.set_shader_parameter("u_intensity", 0.76)
		gate._shock_mat.set_shader_parameter("u_color", Vector3(0.24, 0.86, 0.78))
	gate._update_ult_particles(0.24)
	gate._iai_canvas.queue_redraw()
	gate._iai_add_canvas.queue_redraw()
	gate._iai_top_canvas.queue_redraw()
	await _wait_frames(1)
	await _snap("upgrade_03_gate_ult_xiaohei.png")

	gate._clear_ult_state()
	gate.queue_free()
	await _wait_frames(3)

	# 图 4：无限「万剑归宗」全屏大招（统一立绘切入横幅 + 密集发光细长剑气光束 + 十字星芒命中）
	var gate_wx: GateOfBeings = packed.instantiate() as GateOfBeings
	gate_wx.args = {"hero": "wuxian", "stage": 1}
	add_child(gate_wx)
	await _wait_frames(10)
	var pw: GatePlayer = gate_wx._player
	pw.global_position = Vector2(460.0, 540.0)
	pw.spirit = 100.0
	gate_wx._on_player_spirit_changed(100.0, 1.0)
	gate_wx._camera.position = Vector2(640.0, 360.0)
	gate_wx._banner_t = 0.0
	gate_wx._banner_label.modulate.a = 0.0
	gate_wx._start_ult_cinematic("wuxian", pw.global_position + Vector2(0.0, -76.0), "万剑归宗")
	gate_wx._ult_enemy_screen_pts.clear()
	gate_wx._ult_enemy_screen_pts.append(Vector2(890.0, 460.0))
	gate_wx._ult_enemy_screen_pts.append(Vector2(1070.0, 430.0))
	gate_wx._ult_t = 0.56
	gate_wx._set_hud_ult_fade(0.08)
	gate_wx._iai_canvas.queue_redraw()
	gate_wx._iai_add_canvas.queue_redraw()
	gate_wx._iai_top_canvas.queue_redraw()
	await _wait_frames(1)
	await _snap("upgrade_04_gate_ult_wuxian.png")

	gate_wx._clear_ult_state()
	gate_wx.queue_free()
	await _wait_frames(4)

	# 图 6：主菜单（色调统一 2×2 云朵卡片 + 干净主角展示区 + 每日营地提示点）
	var main_node: Control = (load("res://main.tscn") as PackedScene).instantiate() as Control
	add_child(main_node)
	await _wait_frames(18)
	await _snap("upgrade_06_menu_scaled.png")

	# 图 5：数学战斗（脚底接地阴影 + 不顶标题 + 精修墨玉选项卡）
	main_node.call("switch_to", "battle", {"stage": 0}, true)
	await _wait_frames(28)
	await _snap("upgrade_05_battle_scaled.png")

	main_node.queue_free()
	await _wait_frames(2)
	GameState.reset_save()
	print("UPGRADE SHOTS DONE")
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
