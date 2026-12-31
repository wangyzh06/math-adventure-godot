extends Node
## 弹窗/状态机回归测试：复现「第二局无法退出」并覆盖同类卡死隐患。

var _fails := 0

func _check(cond: bool, label: String) -> void:
	if cond:
		print("[PASS] ", label)
	else:
		_fails += 1
		print("[FAIL] ", label)

func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _modal_layers(screen: Control) -> Array:
	var out: Array = []
	for ch in screen.get_children():
		if ch is CanvasLayer and ch.layer == 60:
			out.append(ch)
	return out


func _ready() -> void:
	_run()


func _run() -> void:
	get_tree().root.size = Vector2i(1280, 720)
	await get_tree().process_frame
	var main = load("res://main.tscn").instantiate()
	add_child(main)
	await _wait(0.8)

	# ---------- 1) 嘿咻：报告的核心 bug ----------
	main.switch_to("heixiu", {})
	await _wait(1.0)
	var hx = main.current_screen
	hx._confirm_exit()
	await _wait(0.3)
	_check(_modal_layers(hx).size() == 1, "嘿咻结算弹窗已打开")
	_check(hx._settlement_open, "结算标志已置位")

	# 模拟点击弹窗自带的「关闭」按钮（释放弹层）
	for l in _modal_layers(hx):
		l.queue_free()
	await _wait(0.4)
	_check(not hx._settlement_open, "关闭弹窗后 _settlement_open 自动复位")

	# 关键断言：还能再次打开（修复前这里会失败 → 第二局无法退出）
	hx._confirm_exit()
	await _wait(0.3)
	_check(_modal_layers(hx).size() == 1, "第二次仍能打开结算（历史 bug 已修复）")

	# ---------- 2) 嘿咻：返回键在弹窗打开时的行为 ----------
	var handled: bool = hx.handle_back()
	await _wait(0.4)
	_check(handled and _modal_layers(hx).size() == 0, "返回键关闭结算弹窗（不再卡住）")
	_check(not hx._settlement_open, "返回键关闭后标志复位")
	_check(not hx.locked, "关闭结算后恢复可作答")

	# ---------- 3) 嘿咻：结算期间暂停倒计时 ----------
	hx._confirm_exit()
	await _wait(0.3)
	var t0: float = hx.timer_left
	await _wait(0.6)
	_check(absf(hx.timer_left - t0) < 0.05, "结算打开时倒计时冻结")
	for l in _modal_layers(hx):
		l.queue_free()
	await _wait(0.4)

	# ---------- 4) 战斗：连点退出不应叠加弹窗 ----------
	main.switch_to("battle", {"stage": 0})
	await _wait(2.6)
	var bt = main.current_screen
	bt._confirm_exit()
	await _wait(0.25)
	bt._confirm_exit()
	await _wait(0.25)
	bt._confirm_exit()
	await _wait(0.25)
	_check(_modal_layers(bt).size() == 1, "战斗退出弹窗连点只保留 1 层（实际 %d）" % _modal_layers(bt).size())
	var hb: bool = bt.handle_back()
	await _wait(0.3)
	_check(hb and _modal_layers(bt).size() == 0, "战斗返回键关闭退出弹窗")

	# ---------- 5) 图鉴：重复点开详情不叠加 ----------
	main.switch_to("codex", {})
	await _wait(0.8)
	var cx = main.current_screen
	cx._show_character(GameData.CODEX_CHARACTERS[0])
	await _wait(0.2)
	cx._show_character(GameData.CODEX_CHARACTERS[1])
	await _wait(0.3)
	_check(_modal_layers(cx).size() == 1, "图鉴详情连点只保留 1 层")

	# ---------- 6) 主控：画面切换标志卡死可自愈 ----------
	main._switching = true
	main._switch_started_ms = Time.get_ticks_msec() - 5000
	await _wait(0.2)
	_check(not main._switching, "switch_to 卡死超时后自动复位")
	main.switch_to("menu", {})
	await _wait(1.2)
	_check(main.current_screen != null and main.current_screen.get_script().resource_path.ends_with("main_menu.gd"),
		"复位后仍能正常切页")

	print("FLOWS DONE fails=", _fails)
	get_tree().quit(0 if _fails == 0 else 1)
