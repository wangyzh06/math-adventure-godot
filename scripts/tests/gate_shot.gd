class_name GateShot
extends Node
## 使用 --rendering-driver opengl3 截取「众生之门」商业级视觉打磨验收截图到 build/screenshots/。

const OUT_DIR := "res://build/screenshots"


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	# 1. 入场准备弹窗（不透明实心底 + 未解锁存档角色冲突修复演示）
	GameState.reset_save()
	GameState.coins = 500
	GameState.gate_tickets = 2
	GameState.save_gate_checkpoint(4, "luye", {"swift_step": 2, "thunder_parry": 1}, 2680)
	var main_packed: PackedScene = load("res://main.tscn") as PackedScene
	var main_node: Control = main_packed.instantiate() as Control
	add_child(main_node)
	await _wait_frames(8)
	while bool(main_node.get("_switching")):
		await _wait_frames(2)
	var menu: Control = main_node.get("current_screen") as Control
	if menu != null and menu.has_method("_open_gate_prep_modal"):
		menu.call("_open_gate_prep_modal")
	await _wait_frames(18)
	await _snap("01_gate_prep_continue.png")
	main_node.queue_free()
	await _wait_frames(4)

	# 2. 第 1 境青林夜雨：原画 + 实体地面 + 高清妖灵 + 锐利水墨刀光 + 灵反焦点
	var packed: PackedScene = load("res://scenes/gate/gate_of_beings.tscn") as PackedScene
	var gate: GateOfBeings = packed.instantiate() as GateOfBeings
	gate.args = {"hero": "xiaohei_human", "stage": 1}
	add_child(gate)
	await _wait_frames(12)
	var p: GatePlayer = gate._player
	p.global_position = Vector2(360.0, 540.0)
	p.spirit = 100.0
	gate._on_player_spirit_changed(100.0, 1.0)
	if gate._touch != null:
		gate._touch.set_hud_state(1.0, true, true)
	for i in gate._enemies.size():
		if i == 0:
			gate._enemies[i].global_position = Vector2(560.0, 540.0)
		elif i == 1:
			gate._enemies[i].global_position = Vector2(730.0, 540.0)
		elif i == 2:
			gate._enemies[i].global_position = Vector2(880.0, 340.0)
		elif i == 3:
			gate._enemies[i].global_position = Vector2(1010.0, 540.0)
	p._visual.play_action("attack_02", false, true)
	p._visual.trigger_parry_flash()
	gate._parry_focus_t = 0.22
	gate._parry_focus_pos = Vector2(465.0, 496.0)
	gate._show_banner("灵反！", GateArt.GOLD, 1.2)
	gate._fx_list.clear()
	gate._fx_list.append({"kind": "slash", "pos": Vector2(412.0, 486.0), "color": GateArt.CYAN, "val": 1.30, "t": 0.02, "dur": 1.0})
	gate._fx_list.append({"kind": "slash", "pos": Vector2(436.0, 494.0), "color": GateArt.GOLD, "val": 1.48, "t": 0.02, "dur": 1.0})
	gate._fx_list.append({"kind": "dust", "pos": Vector2(335.0, 536.0), "color": GateArt.PAPER_WHITE, "val": 1.25, "t": 0.02, "dur": 1.0})
	await _wait_frames(2)
	await _snap("02_gate_combat_parry.png")

	# 3. 灵纹赐福三选一卡片（无关闭按钮、隐藏底层触控）
	gate.boons = {"wide_edge": 1, "swift_step": 2}
	gate.open_boon_modal()
	await _wait_frames(18)
	await _snap("03_gate_boons_modal.png")
	get_tree().paused = false
	gate.paused_by_ui = false
	if gate.has_meta("__modal_gate_boon"):
		var ml: Variant = gate.get_meta("__modal_gate_boon")
		if is_instance_valid(ml):
			(ml as Node).queue_free()
		gate.remove_meta("__modal_gate_boon")
	await _wait_frames(6)

	# 4. 第 5 境（第 2 周目玄冰机阁 + 暮霞天色 + 词缀标签牌 + 精英虚淮）
	gate.args = {"hero": "xiaohei_human", "stage": 5, "elite": "xuhuai"}
	gate._load_stage(5, false)
	gate._player.global_position = Vector2(320.0, 540.0)
	gate._player.spirit = 62.0
	gate._on_player_spirit_changed(62.0, 0.62)
	if gate._touch != null:
		gate._touch.set_hud_state(0.62, true, false)
	for i in gate._enemies.size():
		if i == 0:
			gate._enemies[i].global_position = Vector2(560.0, 540.0)
			gate._enemies[i].hp = int(gate._enemies[i].max_hp * 0.65)
		elif i == 1:
			gate._enemies[i].global_position = Vector2(740.0, 540.0)
		elif i == 2:
			gate._enemies[i].global_position = Vector2(690.0, 320.0)
		elif i == 3:
			gate._enemies[i].global_position = Vector2(920.0, 540.0)
	if gate._elite_boss != null:
		gate._elite_boss.global_position = Vector2(1070.0, 540.0)
	await _wait_frames(12)
	await _snap("04_gate_loop2_affix.png")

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
