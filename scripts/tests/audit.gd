extends Node
## 布局审计：检查控件溢出/零尺寸，并打印关键界面尺寸。

var _fails := 0
var _vp := Rect2(0, 0, 1280, 720)


func _ready() -> void:
	_run()


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _in_scroll(c: Control) -> bool:
	var p = c.get_parent()
	while p != null:
		if p is ScrollContainer:
			return true
		p = p.get_parent()
	return false


func _audit(screen: Control, label: String) -> void:
	var bad: Array = []
	var zero: Array = []
	var clipped: Array = []
	var stack: Array = [screen]
	while not stack.is_empty():
		var n = stack.pop_back()
		for ch in n.get_children():
			stack.append(ch)
		if n is Control and n.is_visible_in_tree() and not _in_scroll(n):
			if n is Label and n.text != "":
				var min_y: float = n.get_combined_minimum_size().y
				if min_y > n.size.y + 2.0:
					clipped.append("'%s' need=%d have=%d" % [n.text.substr(0, 16).replace("\n", " "), int(min_y), int(n.size.y)])
			var r: Rect2 = n.get_global_rect()
			if r.size.x > 1.0 and r.size.y > 1.0:
				if r.position.x < -4 or r.position.y < -4 or r.end.x > _vp.size.x + 4 or r.end.y > _vp.size.y + 4:
					var txt := ""
					if n is Label:
						txt = n.text.substr(0, 20)
					elif n is Button:
						txt = n.text.substr(0, 20).replace("\n", " ")
					bad.append("%s %s rect=%s '%s'" % [n.get_class(), n.name, str(r), txt])
			elif (n is Label and n.text != "") or (n is Button):
				zero.append("%s %s size=%s" % [n.get_class(), n.name, str(r.size)])
	print("== AUDIT ", label, " overflow=", bad.size(), " zero=", zero.size(), " clipped=", clipped.size())
	for i in min(8, bad.size()):
		print("  OVER: ", bad[i])
	for i in min(5, zero.size()):
		print("  ZERO: ", zero[i])
	for i in min(6, clipped.size()):
		print("  CLIP: ", clipped[i])


func _run() -> void:
	get_tree().root.size = Vector2i(1280, 720)
	await get_tree().process_frame
	var main = load("res://main.tscn").instantiate()
	add_child(main)
	await _wait(0.6)
	_vp = Rect2(Vector2.ZERO, main.get_viewport_rect().size)
	print("viewport ", _vp.size)
	_audit(main.current_screen, "menu")
	# 定位主页最小宽度来源
	var mstack: Array = [main.current_screen]
	var wide: Array = []
	while not mstack.is_empty():
		var nd = mstack.pop_back()
		for ch in nd.get_children():
			mstack.append(ch)
			if ch is Control:
				var mw: float = ch.get_combined_minimum_size().x
				if mw > 380.0:
					wide.append("%s(min_w=%.0f)" % [ch.get_class(), mw])
	print("  [menu min-width] ", ", ".join(wide.slice(0, 8)))

	main.switch_to("map", {"focus": "latest"})
	await _wait(0.8)
	_audit(main.current_screen, "map")

	main.switch_to("battle", {"stage": 0})
	await _wait(0.9)
	var b = main.current_screen
	_audit(b, "battle-choice")
	print("  battle panel=", b._panel.get_global_rect(), " answer=", b._answer_area.get_global_rect(), " stem=", b._stem_label.get_global_rect())
	# 跳到输入题（targets 非空）
	for i in b.questions.size():
		var q: Dictionary = b.questions[i]
		if str(q.get("judge", {}).get("mode", "")) != "choice":
			b.q_idx = i
			b._next_question()
			break
	await _wait(0.4)
	_audit(b, "battle-input")
	print("  battle panel=", b._panel.get_global_rect(), " answer=", b._answer_area.get_global_rect())
	for c in b._answer_area.get_children():
		print("    answer child ", c.get_class(), " ", c.get_global_rect())
	# 多目标题
	for i in b.questions.size():
		var q: Dictionary = b.questions[i]
		if q.get("judge", {}).get("targets", []).size() >= 2:
			b.q_idx = i
			b._next_question()
			break
	await _wait(0.4)
	_audit(b, "battle-multi")
	print("  battle panel=", b._panel.get_global_rect(), " answer=", b._answer_area.get_global_rect())

	main.switch_to("heixiu", {})
	await _wait(0.9)
	var h = main.current_screen
	_audit(h, "heixiu")
	var rp = h._answer_label.get_parent().get_parent().get_parent()
	print("  heixiu right panel=", rp.get_global_rect())
	h._feedback_label.visible = true
	h._feedback_label.text = "测试反馈信息\n第二行测试"
	await _wait(0.2)
	_audit(h, "heixiu-feedback")
	print("  feedback rect=", h._feedback_label.get_global_rect())
	var root_margin = null
	for ch in h.get_children():
		if ch is MarginContainer:
			root_margin = ch
			break
	if root_margin != null:
		var page = root_margin.get_child(0)
		print("  heixiu root min=", root_margin.get_combined_minimum_size(), " rect=", root_margin.get_global_rect())
		print("  heixiu page min=", page.get_combined_minimum_size(), " rect=", page.get_global_rect())
		for ch in page.get_children():
			print("    page child ", ch.get_class(), " min=", ch.get_combined_minimum_size(), " rect=", ch.get_global_rect())
		var body_h = page.get_child(1)
		for ch in body_h.get_children():
			print("      body child ", ch.get_class(), " min=", ch.get_combined_minimum_size(), " rect=", ch.get_global_rect())
			for gc in ch.get_children():
				print("        sub ", gc.get_class(), " min=", gc.get_combined_minimum_size(), " rect=", gc.get_global_rect())
				if gc is VBoxContainer:
					for gg in gc.get_children():
						print("          item ", gg.get_class(), " min=", gg.get_combined_minimum_size(), " rect=", gg.get_global_rect())

	main.switch_to("codex", {})
	await _wait(0.8)
	_audit(main.current_screen, "codex")
	main.switch_to("heroes", {})
	await _wait(0.8)
	_audit(main.current_screen, "heroes")
	main.switch_to("more", {})
	await _wait(0.8)
	_audit(main.current_screen, "more")
	for t in ["daily", "achieve", "chest", "settings"]:
		main.current_screen._switch_tab(t)
		await _wait(0.3)
		_audit(main.current_screen, "more-" + t)

	print("AUDIT DONE")
	get_tree().quit(0)
