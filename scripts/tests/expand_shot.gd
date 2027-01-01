extends Node
## 输出 3 张真实 OpenGL3 验收截图到 build/screenshots/。

func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _save(filename: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	if img != null:
		var out_dir: String = ProjectSettings.globalize_path("res://build/screenshots")
		DirAccess.make_dir_recursive_absolute(out_dir)
		var path: String = out_dir.path_join(filename)
		var err: int = img.save_png(path)
		print("[SHOT] ", path, " err=", err, " size=", img.get_size())


func _ready() -> void:
	_run()


func _run() -> void:
	var orig_had: bool = FileAccess.file_exists(GameState.SAVE_PATH)
	var orig_txt: String = FileAccess.get_file_as_string(GameState.SAVE_PATH) if orig_had else ""

	get_tree().root.size = Vector2i(1280, 720)
	var main = load("res://main.tscn").instantiate()
	add_child(main)
	await _wait(0.8)

	# 图 1：新专属怪物战斗画面（空间城堡：折空夜枭 / 或 规律森林：竹影螳螂）
	# 找 KP08-A (spatial_owl) 展示新立绘 + 光环 + 战斗 HUD
	var target_stage: int = 1
	for i in GameState.stages.size():
		if str(GameState.stages[i]["id"]) == "KP08-A":
			target_stage = i
			break
	main.switch_to("battle", {"stage": target_stage})
	await _wait(1.6)
	await _save("expand_01_new_monsters.png")

	# 图 2：每日营地错题本界面（注入 6 条示例错题，第 1 条设为高频易错并展开解析）
	GameState.enable_debug_mode()
	GameState.inject_sample_wrong_questions()
	GameState.record_wrong_question({
		"key": "dbg_sample_6", "source": "heixiu", "world_name": "嘿咻口算",
		"question_id": "", "prompt": "83 − 47",
		"user_answer": "44", "correct_answer": "36",
		"explain": "个位 3 减 7 不够借 1 当 13−7=6，十位 7−4=3，结果 36。",
	})
	main.refresh_debug_overlay()
	main.switch_to("more", {"tab": "wrong"})
	await _wait(2.4)
	main.current_screen._wrong_expanded_keys["dbg_sample_6"] = true
	main.current_screen._rebuild()
	await _wait(0.6)
	await _save("expand_02_wrong_book.png")

	# 图 3：调试模式控制台与全满状态（主菜单背底全满资源 + [DEBUG] 按钮 + 云朵控制台弹窗）
	main.switch_to("menu", {})
	await _wait(0.9)
	main.open_debug_console()
	await _wait(0.6)
	await _save("expand_03_debug_console.png")

	# 还原原始存档，确保零残留
	GameState.disable_debug_mode()
	if orig_had:
		var f := FileAccess.open(GameState.SAVE_PATH, FileAccess.WRITE)
		if f != null:
			f.store_string(orig_txt)
			f.close()
		GameState.load_save()
	else:
		if FileAccess.file_exists(GameState.SAVE_PATH):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.SAVE_PATH))
		GameState.reset_save()

	print("EXPAND_SHOT DONE")
	get_tree().quit(0)
