extends Node
## 渲染截图：真实窗口模式下保存各页面画面，供人工预览。

const OUT := "res://build/screenshots/"

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	_run()

func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(OUT + name + ".png")
	print("SHOT ", name, " ", img.get_size())

func _run() -> void:
	get_tree().root.size = Vector2i(1280, 720)
	await get_tree().process_frame
	var main = load("res://main.tscn").instantiate()
	add_child(main)
	await _wait(1.2)
	await _shot("01_menu")

	main.switch_to("map", {"focus": "latest"})
	await _wait(1.2)
	await _shot("02_map")

	main.switch_to("battle", {"stage": 0})
	await _wait(1.2)
	var b = main.current_screen
	await _shot("03_battle")
	# 找一道输入题
	for i in b.questions.size():
		var q: Dictionary = b.questions[i]
		if str(q.get("judge", {}).get("mode", "")) != "choice":
			b.q_idx = i
			b._next_question()
			break
	await _wait(0.5)
	b._answer_values[0] = "50"
	b._refresh_inputs()
	await _wait(0.3)
	await _shot("04_battle_input")

	b.ult_gauge = 100.0
	b._update_hud()
	b._on_ult_pressed()
	await _wait(1.9)
	await _shot("05_ult")
	await _wait(3.6)
	b._finish(true)
	await _wait(1.0)
	await _shot("06_result")

	main.switch_to("heixiu", {})
	await _wait(1.2)
	await _shot("07_heixiu")

	# 嘿咻结算（三星点亮 + 彩带）
	main.current_screen.correct_total = 16
	main.current_screen.wrong_total = 2
	main.current_screen.best_combo = 7
	main.current_screen.lap = 3
	main.current_screen.cell = 9
	main.current_screen._show_settlement()
	await _wait(1.4)
	await _shot("15_heixiu_settlement")

	main.switch_to("codex", {})
	await _wait(1.0)
	await _shot("08_codex")
	main.current_screen._switch_tab("character")
	await _wait(0.5)
	await _shot("09_codex_characters")

	main.switch_to("heroes", {})
	await _wait(1.0)
	await _shot("10_heroes")

	main.switch_to("more", {})
	await _wait(1.0)
	await _shot("11_more_signin")
	main.current_screen._switch_tab("chest")
	await _wait(0.5)
	await _shot("12_more_chest")

	# 动画连拍：同一画面连续 4 帧，用于直观确认动作在播放
	main.switch_to("menu", {})
	await _wait(1.0)
	for i in 4:
		await _shot("13_anim_menu_%d" % (i + 1))
		await _wait(0.22)

	# 诊断用：角色开/关两张图，用于确认骨骼确实渲染出可见像素
	main.current_screen._hero_sprite.visible = true
	await _wait(0.3)
	await _shot("90_hero_on")
	main.current_screen._hero_sprite.visible = false
	await _wait(0.3)
	await _shot("91_hero_off")
	main.current_screen._hero_sprite.visible = true
	await _wait(0.2)

	main.switch_to("battle", {"stage": 0})
	await _wait(2.6)
	if main.current_screen.ult_gauge < 62.0:
		main.current_screen.ult_gauge = 62.0
		main.current_screen._update_hud()
	await _wait(0.5)
	await _shot("16_battle_ult_ready")
	for i in 4:
		await _shot("14_anim_battle_%d" % (i + 1))
		await _wait(0.20)

	print("SHOTS DONE")
	get_tree().quit(0)
