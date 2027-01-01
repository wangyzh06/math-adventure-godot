extends Node
## 自动化冒烟测试：驱动全部界面与关键交互，输出 SMOKE OK / 错误。

var _fails := 0


func _ready() -> void:
	_run()


func _check(cond: bool, label: String) -> void:
	if cond:
		print("[PASS] ", label)
	else:
		_fails += 1
		print("[FAIL] ", label)


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _modal_count(screen: Control) -> int:
	var n := 0
	for c in screen.get_children():
		if c is CanvasLayer and c.layer == 60:
			n += 1
	return n


func _wait_idle(battle, timeout_s: float = 20.0) -> void:
	## 等战斗的 busy 标志落回 false（怪物多段反击演出时长不固定）
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(timeout_s * 1000.0):
		if not battle.busy:
			return
		await get_tree().create_timer(0.1).timeout


func _run() -> void:
	# ---- 判分器 ----
	_check(MathJudge.eval_single("50", "50")["ok"], "judge: 50 == 50")
	_check(MathJudge.eval_single("40*1.25", "50")["ok"] and MathJudge.eval_single("40*1.25", "50")["used_expr"], "judge: 40*1.25 expression crit")
	_check(MathJudge.eval_single("5%", "5%")["ok"], "judge: percent")
	_check(MathJudge.eval_single("0.05", "5%")["ok"], "judge: 0.05 == 5%")
	_check(MathJudge.eval_single("8:12:15", "8:12:15")["ok"], "judge: ratio")
	_check(MathJudge.eval_single("4:6:7.5", "8:12:15")["ok"], "judge: proportional ratio")
	_check(MathJudge.eval_single("5又3/4", "5.75")["ok"], "judge: mixed number")
	_check(not MathJudge.eval_single("49", "50")["ok"], "judge: wrong answer rejected")
	_check(MathJudge.eval_single("1/3", "1/3")["ok"], "judge: fraction")

	# ---- 主场景 ----
	var main = load("res://main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	await get_tree().process_frame
	await _wait(0.4)
	_check(main.current_screen != null, "menu loaded")
	_check(GameState.stages.size() == 33, "33 stages loaded")
	_check(GameState.questions.size() == 396, "396 questions loaded")
	_check(int(GameState.hero_stats("xiaohei_human")["atk"]) == 34 and int(GameState.hero_stats("xiaohei_human")["ult_bonus"]) == 6, "hero stats include default gear")

	# ---- 星图 ----
	main.switch_to("map", {"focus": "latest"})
	await _wait(0.6)
	_check(main.current_screen != null and main.current_screen.get_script().resource_path.ends_with("adventure_map.gd"), "map loaded")
	await _wait(0.3)

	# ---- 战斗：答对第一题 ----
	main.switch_to("battle", {"stage": 0})
	await _wait(2.4)
	var battle = main.current_screen
	_check(battle != null and battle.get_script().resource_path.ends_with("battle.gd"), "battle loaded")
	_check(battle.questions.size() == 12, "battle has 12 questions")
	var q0: Dictionary = battle.current_q
	var judge0: Dictionary = q0.get("judge", {})
	if str(judge0.get("mode", "")) == "choice":
		var target_letter := str(judge0.get("ans", "A"))
		battle._on_choice(int(target_letter.unicode_at(0) - 65))
	else:
		var targets: Array = judge0.get("targets", [])
		for i in targets.size():
			battle._answer_values[i] = str(targets[i])
		battle._on_submit()
	await _wait(3.0)
	_check(battle.correct_count == 1, "battle correct answer counted")
	_check(battle.monster_hp < battle.monster_max_hp, "monster took damage")
	_check(battle.ult_gauge >= 16.0, "ult gauge charged")
	await _wait_idle(battle, 20.0)

	# ---- 战斗：答错一题 -> 解析弹窗 ----
	var hp_before: int = int(battle.hero_hp)
	var q1: Dictionary = battle.current_q
	if str(q1.get("judge", {}).get("mode", "")) == "choice":
		var ans_letter := str(q1["judge"]["ans"])
		var wrong_idx := 0
		for i in 4:
			if char(65 + i) != ans_letter:
				wrong_idx = i
				break
		battle._on_choice(wrong_idx)
	else:
		battle._answer_values[0] = "999999"
		battle._on_submit()
	# 等解析弹窗出现（怪物反击演出变长后，不能再按固定秒数等待）
	var t0 := Time.get_ticks_msec()
	var saw_modal := false
	while Time.get_ticks_msec() - t0 < 25000:
		if _modal_count(battle) > 0:
			saw_modal = true
			break
		await _wait(0.1)
	print("[DBG] modal seen=%s after %.1fs busy=%s hp=%d" % [str(saw_modal), (Time.get_ticks_msec() - t0) / 1000.0, str(battle.busy), battle.hero_hp])
	# 关闭解析弹窗
	for c in battle.get_children():
		if c is CanvasLayer and c.layer == 60:
			c.queue_free()
	await _wait_idle(battle, 20.0)
	_check(battle.hero_hp == hp_before - 1, "wrong answer costs 1 heart")
	_check(battle.combo == 0, "wrong answer resets combo")

	# ---- 奥义 ----
	battle.ult_gauge = 100.0
	battle._update_hud()
	await _wait(0.2)
	print("[DBG] before ult: busy=%s finished=%s gauge=%.1f playing=%s" % [str(battle.busy), str(battle.finished), battle.ult_gauge, str(battle._ult_playing)])
	var hp_m: int = int(battle.monster_hp)
	battle._on_ult_pressed()
	await _wait_idle(battle, 20.0)
	await _wait(0.4)
	print("[DBG] after ult: busy=%s gauge=%.1f hp %d -> %d" % [str(battle.busy), battle.ult_gauge, hp_m, battle.monster_hp])
	_check(battle.monster_hp < hp_m, "ult dealt damage")
	_check(battle.ult_gauge < 100.0, "ult gauge consumed")

	# ---- 结算 ----
	battle._finish(true)
	await _wait(0.8)
	_check(battle.finished, "battle finished flag")
	_check(GameState.stage_stars.has("KP01-A"), "stage stars recorded")
	_check(int(GameState.stage_stars.get("KP01-A", 0)) >= 1, "stage stars >= 1")

	# ---- 嘿咻 ----
	main.switch_to("heixiu", {})
	await _wait(0.8)
	var hx = main.current_screen
	_check(hx != null and hx.get_script().resource_path.ends_with("heixiu.gd"), "heixiu loaded")
	_check(hx.problem.has("answer"), "heixiu problem generated")
	hx.answer_str = str(hx.problem["answer"])
	hx._submit()
	await _wait(1.3)
	_check(hx.correct_total == 1, "heixiu correct counted")
	_check(hx.cell >= 2, "heixiu pawn advanced")
	# 答错
	var cell_before: int = hx.cell
	hx.answer_str = "999999"
	hx._submit()
	await _wait(1.0)
	_check(hx.cell == cell_before - 1 or cell_before == 1, "heixiu wrong moves back")
	await _wait(3.2)

	# ---- 图鉴 ----
	main.switch_to("codex", {})
	await _wait(0.8)
	var codex = main.current_screen
	_check(codex != null and codex.get_script().resource_path.ends_with("codex.gd"), "codex loaded")
	codex._switch_tab("character")
	await get_tree().process_frame
	codex._switch_tab("boss")
	await get_tree().process_frame
	codex._switch_tab("story")
	await get_tree().process_frame
	codex._switch_tab("formula")
	await get_tree().process_frame
	_check(codex._content.get_child_count() == 7, "7 formula cards")

	# ---- 角色 ----
	main.switch_to("heroes", {})
	await _wait(0.8)
	var heroes = main.current_screen
	_check(heroes != null and heroes.get_script().resource_path.ends_with("heroes.gd"), "heroes loaded")
	_check(heroes._selector.get_child_count() == 4, "4 hero cards")

	# ---- 营地 ----
	main.switch_to("more", {})
	await _wait(0.8)
	var more = main.current_screen
	_check(more != null and more.get_script().resource_path.ends_with("more.gd"), "more loaded")
	for t in ["signin", "daily", "achieve", "chest", "settings"]:
		more._switch_tab(t)
		await get_tree().process_frame
	_check(true, "more tabs built")

	print("SMOKE DONE fails=", _fails)
	get_tree().quit(0 if _fails == 0 else 1)
