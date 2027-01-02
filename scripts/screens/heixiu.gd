extends Control
## 嘿咻战记：4×4 蛇形无尽飞行棋，14 秒强制进位/借位口算。

signal navigate(target: String, args: Dictionary)

const TIME_LIMIT := 14.0

var main: Control
var args: Dictionary = {}
var _t := 0.0

var cell := 1
var lap := 1
var score := 0
var combo := 0
var best_combo := 0
var correct_total := 0
var wrong_total := 0
var answer_str := ""
var problem: Dictionary = {}
var timer_left := TIME_LIMIT
var locked := false
var session_rewards := {"coins": 0, "points": 0, "gems": 0, "xp_fruits": 0}
var last_reward := {"coins": 0, "points": 0, "gems": 0, "xp_fruits": 0}

var _board: Control
var _cells: Array = []
var _cell_centers: Array = []
var _pawn: HeixiuPawn
var _pawn_glow: TextureRect
var _expr_label: Label
var _kind_pill_holder: Control
var _kind_label: Label
var _answer_label: Label
var _timer_bar: ProgressBar
var _timer_label: Label
var _feedback_label: Label
var _reward_label: Label
var _score_label: Label
var _lap_label: Label
var _combo_label: Label
var _pos_label: Label
var _lap_info: Label
var _question_no_label: Label
var _feedback_panel: Control
var _settlement_open := false
var _round_id := 0


func _ready() -> void:
	_build()
	AudioManager.play_bgm("heixiu")
	AudioManager.play_voice("sys", "heixiu_go")
	_new_problem()
	call_deferred("_layout_board")
	resized.connect(_layout_board)


func _build() -> void:
	UIKit.cover(self, "heixiu_board_bg.jpg", 0.55)
	UIKit.overlay_gradient(self, Color(0.02, 0.035, 0.065, 0.86), Color(0.02, 0.035, 0.065, 0.55), true)
	var root := UIKit.margin(34, 18, 34, 18)
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var page := UIKit.vbox(10)
	root.add_child(page)

	# 顶栏
	var top := UIKit.hbox(12)
	page.add_child(top)
	var back := UIKit.button("‹ 返回", UIKit.MUTED, false, 15, 40)
	back.custom_minimum_size = Vector2(96, 40)
	back.pressed.connect(_confirm_exit)
	top.add_child(back)
	var tcol := UIKit.vbox(0)
	top.add_child(tcol)
	tcol.add_child(UIKit.label("嘿咻战记 · 无尽飞行棋", 25, UIKit.TEXT))
	tcol.add_child(UIKit.label("14 秒心算 · 强制进位借位 · 答对前进", 13, UIKit.MUTED))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)
	var lap_stat := _top_stat("圈数", "第 1 圈", UIKit.TEAL)
	top.add_child(lap_stat[0])
	_lap_label = lap_stat[1]
	var score_stat := _top_stat("得分", "0", UIKit.GOLD)
	top.add_child(score_stat[0])
	_score_label = score_stat[1]
	var combo_stat := _top_stat("连击", "×0", UIKit.ROSE)
	top.add_child(combo_stat[0])
	_combo_label = combo_stat[1]
	var end_btn := UIKit.button("结束挑战", UIKit.ROSE, false, 15, 40)
	end_btn.custom_minimum_size = Vector2(104, 40)
	end_btn.pressed.connect(_confirm_exit)
	top.add_child(end_btn)

	# 主体
	var body := UIKit.hbox(18)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(body)

	# 左：棋盘
	var left := UIKit.panel(Color(0.03, 0.055, 0.10, 0.62), 26, Color(1, 1, 1, 0.10), 1, 14)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(left)
	var lv := UIKit.vbox(6)
	left.add_child(lv)
	var lhead := UIKit.hbox(10)
	lv.add_child(lhead)
	_pos_label = UIKit.label("第 1 格 · 起点", 17, UIKit.TEAL)
	_pos_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lhead.add_child(_pos_label)
	_lap_info = UIKit.label("答对 +1 格 · 连击≥3 +2 格 · 错/超时 -1 格", 13, UIKit.MUTED)
	lhead.add_child(_lap_info)
	var board_center := CenterContainer.new()
	board_center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	board_center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lv.add_child(board_center)
	_board = Control.new()
	_board.custom_minimum_size = Vector2(460, 460)
	board_center.add_child(_board)
	_board.resized.connect(_layout_board)
	# 16 个格子
	for n in range(1, 17):
		var cp := PanelContainer.new()
		cp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var is_start := n == 1
		var is_end := n == 16
		var bg := Color(0.065, 0.10, 0.17, 0.92)
		var border := Color(1, 1, 1, 0.08)
		if is_start:
			bg = Color(0.08, 0.30, 0.26, 0.92)
			border = Color(UIKit.TEAL.r, UIKit.TEAL.g, UIKit.TEAL.b, 0.7)
		elif is_end:
			bg = Color(0.32, 0.24, 0.06, 0.92)
			border = Color(UIKit.GOLD.r, UIKit.GOLD.g, UIKit.GOLD.b, 0.7)
		cp.add_theme_stylebox_override("panel", UIKit.sb(bg, 16, border, 1, 0))
		_board.add_child(cp)
		var lbl := UIKit.label(str(n), 24, Color(0.86, 0.92, 1.0) if not is_end else UIKit.GOLD)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
		cp.add_child(lbl)
		if is_start or is_end:
			var tag := UIKit.label("起点" if is_start else "终点", 11, Color(1, 1, 1, 0.7))
			tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			tag.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
			tag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			tag.size_flags_vertical = Control.SIZE_EXPAND_FILL
			cp.add_child(tag)
		_cells.append(cp)
	# 棋子光晕 + 棋子
	_pawn_glow = TextureRect.new()
	_pawn_glow.texture = UIKit.dot_tex(UIKit.TEAL)
	_pawn_glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pawn_glow.stretch_mode = TextureRect.STRETCH_SCALE
	_pawn_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pawn_glow.size = Vector2(120, 120)
	_board.add_child(_pawn_glow)
	_pawn = HeixiuPawn.new()
	_pawn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pawn.size = Vector2(84, 84)
	_pawn.pivot_offset = Vector2(42, 42)
	_board.add_child(_pawn)
	_cell_centers.resize(17)

	# 右：口算面板
	var right := UIKit.panel(Color(0.035, 0.062, 0.115, 0.94), 26, Color(1, 1, 1, 0.10), 1, 20)
	right.custom_minimum_size = Vector2(520, 0)
	body.add_child(right)
	var rv := UIKit.vbox(4)
	right.add_child(rv)
	var rhead := UIKit.hbox(8)
	rv.add_child(rhead)
	_question_no_label = UIKit.label("心算挑战 · 第 1 题", 15, UIKit.MUTED)
	_question_no_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rhead.add_child(_question_no_label)
	_timer_label = UIKit.label("14.0s", 17, UIKit.TEAL)
	rhead.add_child(_timer_label)
	_timer_bar = UIKit.progress(TIME_LIMIT, TIME_LIMIT, UIKit.TEAL, 10)
	rv.add_child(_timer_bar)
	# 题型
	_kind_label = UIKit.label("进位加", 13, UIKit.GOLD)
	rv.add_child(_kind_label)
	_expr_label = UIKit.title("", 44, UIKit.TEXT)
	_expr_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_expr_label.custom_minimum_size = Vector2(0, 64)
	rv.add_child(_expr_label)
	var ans_panel := UIKit.panel(Color(0.055, 0.09, 0.15, 0.95), 16, Color(UIKit.TEAL.r, UIKit.TEAL.g, UIKit.TEAL.b, 0.35), 1, 6)
	ans_panel.custom_minimum_size = Vector2(0, 50)
	rv.add_child(ans_panel)
	_answer_label = UIKit.label("?", 32, UIKit.TEAL)
	_answer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_answer_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ans_panel.add_child(_answer_label)
	_reward_label = UIKit.label("", 15, UIKit.GREEN)
	_reward_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_reward_label.custom_minimum_size = Vector2(0, 20)
	rv.add_child(_reward_label)
	# 键盘
	var pad := GridContainer.new()
	pad.columns = 3
	pad.add_theme_constant_override("h_separation", 7)
	pad.add_theme_constant_override("v_separation", 6)
	pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rv.add_child(pad)
	for k in ["1", "2", "3", "4", "5", "6", "7", "8", "9", "清空", "0", "退格"]:
		var kb := UIKit.key_button(k, UIKit.TEAL, 25 if k.length() == 1 else 17, 42)
		if k == "清空":
			kb.pressed.connect(func(): _press_key("clear"))
		elif k == "退格":
			kb.pressed.connect(func(): _press_key("back"))
		else:
			kb.pressed.connect(func(): _press_key(k))
		pad.add_child(kb)
	var ok_btn := UIKit.button("确认", UIKit.TEAL, true, 19, 50)
	ok_btn.pressed.connect(_submit)
	rv.add_child(ok_btn)
	# 反馈浮层：普通 Control 承载，不影响右侧面板的最小尺寸
	var fb := Control.new()
	right.add_child(fb)
	fb.anchor_left = 0.0
	fb.anchor_right = 1.0
	fb.anchor_top = 1.0
	fb.anchor_bottom = 1.0
	fb.offset_left = 16
	fb.offset_right = -16
	fb.offset_top = -108
	fb.offset_bottom = -12
	fb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fb.visible = false
	var fb_bg := Panel.new()
	fb.add_child(fb_bg)
	fb_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fb_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fb_bg.add_theme_stylebox_override("panel", UIKit.sb(Color(0.10, 0.07, 0.03, 0.97), 16, Color(UIKit.GOLD.r, UIKit.GOLD.g, UIKit.GOLD.b, 0.65), 2, 10))
	_feedback_label = UIKit.label("", 14, UIKit.GOLD, true)
	_feedback_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_feedback_label.clip_text = false
	_feedback_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	fb.add_child(_feedback_label)
	_feedback_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_feedback_label.offset_left = 12
	_feedback_label.offset_right = -12
	_feedback_label.offset_top = 8
	_feedback_label.offset_bottom = -8
	_feedback_panel = fb


func _top_stat(caption: String, value: String, color: Color) -> Array:
	var p := UIKit.panel(Color(0.04, 0.07, 0.12, 0.75), 14, Color(color.r, color.g, color.b, 0.3), 1, 0)
	var s: StyleBox = p.get_theme_stylebox("panel").duplicate()
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 4
	s.content_margin_bottom = 4
	p.add_theme_stylebox_override("panel", s)
	var v := UIKit.vbox(0)
	p.add_child(v)
	var c := UIKit.label(caption, 11, UIKit.MUTED)
	c.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(c)
	var val := UIKit.label(value, 16, color)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(val)
	return [p, val]


func _layout_board() -> void:
	if _board == null or _cells.is_empty():
		return
	var sz := _board.size
	if sz.x < 10.0:
		return
	var gap := 10.0
	var cs: float = (minf(sz.x, sz.y) - gap * 3.0) / 4.0
	for idx in 16:
		var row := idx / 4
		var col := idx % 4
		if row % 2 == 1:
			col = 3 - col
		var pos := Vector2(col * (cs + gap), row * (cs + gap))
		var cp: PanelContainer = _cells[idx]
		cp.position = pos
		cp.size = Vector2(cs, cs)
		_cell_centers[idx + 1] = pos + Vector2(cs, cs) * 0.5
	var ps: float = clampf(cs * 0.68, 72.0, 124.0)
	_pawn.size = Vector2(ps, ps)
	_pawn.pivot_offset = _pawn.size * 0.5
	_pawn_glow.size = Vector2(ps * 1.42, ps * 1.42)
	_place_pawn(false)


func _place_pawn(animated: bool) -> void:
	if cell < 1 or cell > 16 or _cell_centers.size() < 17:
		return
	var c: Vector2 = _cell_centers[cell]
	var target := c - _pawn.size * 0.5
	if animated:
		var tw := _pawn.create_tween().set_parallel(true)
		tw.tween_property(_pawn, "position", target, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(_pawn, "scale", Vector2(1.18, 1.18), 0.12)
		tw.tween_property(_pawn, "scale", Vector2.ONE, 0.14).set_delay(0.12)
	else:
		_pawn.position = target
	_pawn.airborne = 0.0
	_pawn_glow.position = c - _pawn_glow.size * 0.5


func _hop_to(target_cell: int) -> void:
	if target_cell < 1 or target_cell > 16 or _cell_centers.size() < 17:
		cell = clampi(target_cell, 1, 16)
		return
	var from_cell := cell
	cell = target_cell
	var from: Vector2 = (_cell_centers[from_cell] as Vector2) - _pawn.size * 0.5
	var to: Vector2 = (_cell_centers[cell] as Vector2) - _pawn.size * 0.5
	var arc := 58.0
	var dur := 0.36
	AudioManager.play_sfx("dice_hop", randf_range(0.95, 1.1))
	# 起跳挤压
	var takeoff := _pawn.create_tween()
	takeoff.tween_property(_pawn, "scale", Vector2(0.86, 1.16), 0.07)
	await takeoff.finished
	var tw := _pawn.create_tween()
	tw.tween_method(
		func(t: float):
			_pawn.position = from.lerp(to, t) + Vector2(0, -sin(PI * t) * arc)
			_pawn.airborne = sin(PI * t)
			_pawn_glow.position = from.lerp(to, t) + _pawn.size * 0.5 - _pawn_glow.size * 0.5
			_pawn_glow.modulate.a = 0.7 - 0.4 * sin(PI * t),
		0.0, 1.0, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished
	_pawn.airborne = 0.0
	_pawn.position = to
	_pawn_glow.position = to + _pawn.size * 0.5 - _pawn_glow.size * 0.5
	# 落地压扁 + 尘土
	var land := _pawn.create_tween()
	land.tween_property(_pawn, "scale", Vector2(1.16, 0.84), 0.06)
	land.tween_property(_pawn, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_dust_at(to + _pawn.size * 0.5)
	AudioManager.play_sfx("impact", 1.5, -4.0)
	await get_tree().create_timer(0.14).timeout
	_update_board_info()


func _dust_at(center: Vector2) -> void:
	var p := CPUParticles2D.new()
	p.texture = UIKit.dot_tex(Color(1, 1, 1))
	p.position = center
	p.amount = 10
	p.lifetime = 0.45
	p.one_shot = true
	p.explosiveness = 0.95
	p.direction = Vector2(0, -1)
	p.spread = 75.0
	p.gravity = Vector2(0, 260)
	p.initial_velocity_min = 30.0
	p.initial_velocity_max = 100.0
	p.scale_amount_min = 0.04
	p.scale_amount_max = 0.13
	p.color = Color(0.85, 0.88, 0.95, 0.7)
	_board.add_child(p)
	p.emitting = true
	get_tree().create_timer(0.8).timeout.connect(p.queue_free)


func _play_lap_clear(finished_lap: int) -> void:
	## 跑完一圈（过关）特效：金色彩带 + 庆祝动作 + 横幅 + 音效。
	_pawn.celebrate(1.1)
	AudioManager.play_sfx("victory", 1.1)
	AudioManager.play_sfx("star_pop")
	AudioManager.play_sfx("ult_boom", 1.2, -4.0)
	if GameState.haptics_enabled:
		Input.vibrate_handheld(26)
	for i in 26:
		var star := Panel.new()
		star.add_theme_stylebox_override("panel", UIKit.sb(
			Color(1.0, 0.84, 0.32, 0.95), 2, Color(1, 1, 1, 0.8), 1, 0))
		star.size = Vector2(9, 9)
		star.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var origin := Vector2(size.x * 0.5, size.y * 0.42)
		star.position = origin
		add_child(star)
		var ang := randf_range(-PI, 0.0)
		var dist := randf_range(180.0, 460.0)
		var tw := star.create_tween().set_parallel(true)
		tw.tween_property(star, "position",
			origin + Vector2(cos(ang), sin(ang)) * dist + Vector2(0, 240), 0.9) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(star, "rotation", randf_range(-6.0, 6.0), 0.9)
		tw.tween_property(star, "modulate:a", 0.0, 0.5).set_delay(0.45)
		tw.chain().tween_callback(star.queue_free)
	var banner := UIKit.title("第 %d 圈 · 完成！" % finished_lap, 44, UIKit.GOLD)
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.size = Vector2(size.x, 70)
	banner.position = Vector2(0, size.y * 0.30)
	banner.modulate.a = 0.0
	banner.pivot_offset = banner.size * 0.5
	add_child(banner)
	var bt := banner.create_tween().set_parallel(true)
	bt.tween_property(banner, "modulate:a", 1.0, 0.14)
	bt.tween_property(banner, "scale", Vector2.ONE, 0.30).from(Vector2(0.6, 0.6)) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	bt.chain().tween_interval(0.75)
	bt.chain().tween_property(banner, "modulate:a", 0.0, 0.3)
	bt.chain().tween_callback(banner.queue_free)


func _update_board_info() -> void:
	_lap_label.text = "第 %d 圈" % lap
	_score_label.text = str(score)
	_combo_label.text = "×%d" % combo
	_pos_label.text = "第 %d 圈 · 第 %d 格" % [lap, cell]


func _new_problem() -> void:
	problem = HeixiuGen.next_problem(correct_total + wrong_total)
	answer_str = ""
	timer_left = TIME_LIMIT
	locked = false
	_expr_label.text = str(problem["expr"])
	_kind_label.text = "%s · 答对前进%s" % [problem["kind"], " 2 格" if combo >= 3 else " 1 格"]
	_kind_label.label_settings.font_color = UIKit.GOLD
	_answer_label.text = "?"
	_answer_label.label_settings.font_color = UIKit.TEAL
	_feedback_label.visible = false
	if _feedback_panel != null:
		_feedback_panel.visible = false
	_question_no_label.text = "心算挑战 · 第 %d 题" % (correct_total + wrong_total + 1)
	_timer_bar.max_value = TIME_LIMIT
	_timer_bar.value = TIME_LIMIT
	_timer_label.text = "%.1fs" % TIME_LIMIT
	_timer_label.label_settings.font_color = UIKit.TEAL
	_update_board_info()


func _press_key(k: String) -> void:
	if locked:
		return
	if k == "clear":
		answer_str = ""
	elif k == "back":
		if answer_str.length() > 0:
			answer_str = answer_str.substr(0, answer_str.length() - 1)
	else:
		if answer_str.length() < 6:
			answer_str += k
	_answer_label.text = answer_str if answer_str != "" else "?"
	_answer_label.label_settings.font_color = UIKit.TEXT if answer_str != "" else UIKit.TEAL


func _submit() -> void:
	if locked:
		return
	if answer_str == "":
		GameState.toast.emit("先输入答案哦", UIKit.GOLD)
		return
	locked = true
	var ok := int(answer_str) == int(problem["answer"])
	if ok:
		_on_correct()
	else:
		_on_wrong(false)


func _on_correct() -> void:
	var rid := _round_id
	if GameState.haptics_enabled:
		Input.vibrate_handheld(14)
	AudioManager.play_sfx("correct")
	combo += 1
	if combo > best_combo:
		best_combo = combo
	correct_total += 1
	GameState.record_heixiu_correct()
	score += 10 + combo * 2
	# 随机奖励
	var r := {"coins": 0, "points": 0, "gems": 0, "xp_fruits": 0}
	var roll := randf()
	if roll < 0.58:
		r["coins"] = randi_range(6, 16)
	elif roll < 0.82:
		r["points"] = randi_range(1, 3)
	elif roll < 0.94:
		r["xp_fruits"] = 1
	else:
		r["gems"] = 1
	last_reward = r.duplicate()
	GameState.add_reward(r)
	for k in session_rewards:
		session_rewards[k] = int(session_rewards[k]) + int(r[k])
	var reward_parts: Array = []
	if r["coins"] > 0:
		reward_parts.append("金币 +%d" % r["coins"])
	if r["points"] > 0:
		reward_parts.append("积分 +%d" % r["points"])
	if r["gems"] > 0:
		reward_parts.append("灵晶 +%d" % r["gems"])
	if r["xp_fruits"] > 0:
		reward_parts.append("灵果 +1")
	_show_reward("答对啦！%s" % " · ".join(reward_parts))
	AudioManager.play_sfx("coin_reward")
	# 前进
	var steps := 2 if combo >= 3 else 1
	_kind_label.text = "%s · 连击 ×%d，前进 %d 格！" % [problem["kind"], combo, steps]
	for s in steps:
		var nxt := cell + 1
		if nxt > 16:
			nxt = 1
			lap += 1
			score += 30
			var bonus := {"coins": 30, "gems": 1}
			GameState.add_reward(bonus)
			session_rewards["coins"] += 30
			session_rewards["gems"] += 1
			_show_reward("完成第 %d 圈！圈奖励：金币 +30 · 灵晶 +1" % (lap - 1))
			_play_lap_clear(lap - 1)
		await _hop_to(nxt)
		if rid != _round_id:
			return
	_update_board_info()
	GameState.save_game()
	await get_tree().create_timer(0.55).timeout
	if rid != _round_id:
		return
	_new_problem()


func _on_wrong(timeout: bool) -> void:
	var rid := _round_id
	if GameState.haptics_enabled:
		Input.vibrate_handheld(32)
	locked = true
	AudioManager.play_sfx("wrong")
	combo = 0
	wrong_total += 1
	var wrong_input: String = "超时" if timeout else answer_str
	GameState.record_wrong_question({
		"source": "heixiu",
		"world_name": "嘿咻口算",
		"question_id": "",
		"prompt": str(problem.get("expr", "")),
		"user_answer": wrong_input,
		"correct_answer": str(problem.get("answer", "")),
		"explain": str(problem.get("tip", "")),
	})
	# 扣除上一步奖励
	var deduct_txt := ""
	if int(last_reward["coins"]) > 0 or int(last_reward["points"]) > 0 or int(last_reward["gems"]) > 0 or int(last_reward["xp_fruits"]) > 0:
		GameState.coins = max(0, GameState.coins - int(last_reward["coins"]))
		GameState.points = max(0, GameState.points - int(last_reward["points"]))
		GameState.gems = max(0, GameState.gems - int(last_reward["gems"]))
		GameState.xp_fruits = max(0, GameState.xp_fruits - int(last_reward["xp_fruits"]))
		session_rewards["coins"] = max(0, int(session_rewards["coins"]) - int(last_reward["coins"]))
		session_rewards["points"] = max(0, int(session_rewards["points"]) - int(last_reward["points"]))
		session_rewards["gems"] = max(0, int(session_rewards["gems"]) - int(last_reward["gems"]))
		session_rewards["xp_fruits"] = max(0, int(session_rewards["xp_fruits"]) - int(last_reward["xp_fruits"]))
		GameState.changed.emit()
		deduct_txt = "（已扣回上一步奖励）"
	last_reward = {"coins": 0, "points": 0, "gems": 0, "xp_fruits": 0}
	# 后退一格
	if cell > 1:
		await _hop_to(cell - 1)
	else:
		_update_board_info()
	AudioManager.play_sfx("whoosh", 0.8)
	var head := "时间到！" if timeout else "答错了！"
	_feedback_label.text = "%s正确答案是 %d%s\n%s" % [head, int(problem["answer"]), deduct_txt, str(problem["tip"])]
	_feedback_label.visible = true
	_feedback_panel.visible = true
	_answer_label.text = str(problem["answer"])
	_answer_label.label_settings.font_color = UIKit.ROSE
	GameState.save_game()
	await get_tree().create_timer(3.2).timeout
	while get_tree().paused:
		await get_tree().process_frame
	if rid != _round_id:
		return   # 期间已开新一局或已结算，丢弃这次残留流程
	_feedback_panel.visible = false
	_new_problem()


func on_app_pause() -> void:
	GameState.save_game()


func _show_reward(text: String) -> void:
	_reward_label.text = text
	_reward_label.modulate.a = 1.0
	var tw := _reward_label.create_tween()
	tw.tween_interval(1.0)
	tw.tween_property(_reward_label, "modulate:a", 0.0, 0.35)


func _confirm_exit() -> void:
	_show_settlement()


func _settle_stars() -> int:
	var answered := correct_total + wrong_total
	if answered <= 0:
		return 0
	var acc := float(correct_total) / float(answered)
	if acc >= 0.85 and correct_total >= 15:
		return 3
	if acc >= 0.70 and correct_total >= 8:
		return 2
	if correct_total >= 3:
		return 1
	return 0


func _show_settlement() -> void:
	if _settlement_open:
		return
	_settlement_open = true
	locked = true
	var stars := _settle_stars()
	var shell := UIKit.modal_shell(self, "嘿咻战记 · 结算", 640, 0.78, "settlement")
	# 无论从哪个入口关闭（关闭按钮 / 返回大厅 / 再战），都要复位标志，
	# 否则第二局起 _confirm_exit() 会被永久拦截（历史 bug）。
	var layer: CanvasLayer = shell["layer"]
	layer.tree_exited.connect(func(): _settlement_open = false)
	var body: VBoxContainer = shell["body"]

	# 三星逐颗点亮
	var star_row := UIKit.hbox(18)
	star_row.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_child(star_row)
	var star_labels: Array = []
	for i in 3:
		var sl := UIKit.title("★" if i < stars else "☆", 56,
			UIKit.GOLD if i < stars else Color(0.38, 0.44, 0.54))
		sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sl.custom_minimum_size = Vector2(66, 70)
		sl.modulate.a = 0.25
		sl.scale = Vector2(0.5, 0.5)
		sl.pivot_offset = Vector2(33, 35)
		star_row.add_child(sl)
		star_labels.append(sl)

	var answered := correct_total + wrong_total
	var acc_pct: float = 0.0 if answered == 0 else round(float(correct_total) * 1000.0 / float(answered)) / 10.0
	var stats_row := UIKit.hbox(10)
	body.add_child(stats_row)
	stats_row.add_child(_settle_block("答对", "%d 题" % correct_total, UIKit.TEAL))
	stats_row.add_child(_settle_block("正确率", "%.1f%%" % acc_pct, UIKit.GREEN))
	stats_row.add_child(_settle_block("最高连击", "×%d" % best_combo, UIKit.GOLD))
	stats_row.add_child(_settle_block("到达", "第 %d 圈 %d 格" % [lap, cell], UIKit.BLUE))

	var reward_l := UIKit.label("本局奖励：金币 +%d · 积分 +%d · 灵晶 +%d · 灵果 +%d" % [
		int(session_rewards["coins"]), int(session_rewards["points"]),
		int(session_rewards["gems"]), int(session_rewards["xp_fruits"]),
	], 17, UIKit.TEXT, true)
	reward_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(reward_l)

	var row := UIKit.hbox(12)
	body.add_child(row)
	var leave := UIKit.button("返回大厅", UIKit.GOLD, true, 17, 50)
	leave.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	leave.pressed.connect(func():
		shell["close"].call()
		GameState.finish_heixiu()
		navigate.emit("menu", {})
	)
	row.add_child(leave)
	var stay := UIKit.button("再战一局", UIKit.TEAL, false, 17, 50)
	stay.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stay.pressed.connect(func():
		shell["close"].call()
		_settlement_open = false
		_round_id += 1          # 作废上一局残留的异步流程
		locked = false
		correct_total = 0
		wrong_total = 0
		best_combo = 0
		score = 0
		lap = 1
		cell = 1
		session_rewards = {"coins": 0, "points": 0, "gems": 0, "xp_fruits": 0}
		last_reward = {"coins": 0, "points": 0, "gems": 0, "xp_fruits": 0}
		_place_pawn(false)
		_update_board_info()
		_new_problem()
	)
	row.add_child(stay)

	# 星星逐颗点亮 + 音效
	for i in stars:
		var sl: Label = star_labels[i]
		var tws := create_tween()
		tws.tween_interval(0.25 + i * 0.28)
		tws.tween_callback(func():
			AudioManager.play_sfx("star_pop")
			sl.modulate.a = 1.0
			sl.scale = Vector2(1.7, 1.7)
		)
		tws.tween_property(sl, "scale", Vector2.ONE, 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	# 彩带庆祝
	var conf := CPUParticles2D.new()
	conf.texture = UIKit.dot_tex(Color(1, 1, 1), 32)
	conf.amount = 70
	conf.lifetime = 2.4
	conf.one_shot = true
	conf.explosiveness = 0.8
	conf.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	conf.emission_rect_extents = Vector2(size.x * 0.42, 8)
	conf.position = Vector2(size.x * 0.5, -12)
	conf.gravity = Vector2(0, 360)
	conf.initial_velocity_min = 70.0
	conf.initial_velocity_max = 300.0
	conf.spread = 55.0
	conf.direction = Vector2(0, 1)
	conf.scale_amount_min = 0.10
	conf.scale_amount_max = 0.30
	conf.color = UIKit.GOLD
	add_child(conf)
	conf.emitting = true
	if stars >= 2:
		AudioManager.play_sfx("victory", 1.05)
		AudioManager.play_voice("sys", "clear")
	else:
		AudioManager.play_sfx("coin_reward")


func _settle_block(caption: String, value: String, color: Color) -> PanelContainer:
	var p := UIKit.panel(Color(0.055, 0.085, 0.145, 0.92), 14,
		Color(color.r, color.g, color.b, 0.28), 1, 10)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := UIKit.vbox(2)
	p.add_child(v)
	var c := UIKit.label(caption, 13, UIKit.MUTED)
	c.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(c)
	var val := UIKit.label(value, 20, color)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(val)
	return p


func handle_back() -> bool:
	if _settlement_open:
		_close_settlement()
		return true
	_confirm_exit()
	return true


func _close_settlement() -> void:
	var meta := "__modal_settlement"
	if has_meta(meta):
		var l = get_meta(meta)
		if is_instance_valid(l):
			l.queue_free()
		remove_meta(meta)
	_settlement_open = false
	locked = false


func _process(delta: float) -> void:
	_t += delta
	if not locked:
		timer_left -= delta
		if timer_left <= 0.0:
			timer_left = 0.0
			_timer_bar.value = 0.0
			_timer_label.text = "0.0s"
			locked = true
			_on_wrong(true)
		else:
			_timer_bar.value = timer_left
			_timer_label.text = "%.1fs" % timer_left
			if timer_left <= 4.0:
				_timer_label.label_settings.font_color = UIKit.ROSE
				_timer_bar.add_theme_stylebox_override("fill", UIKit.sb(UIKit.ROSE, 5, Color(0, 0, 0, 0), 0, 0))
			else:
				_timer_label.label_settings.font_color = UIKit.TEAL
				_timer_bar.add_theme_stylebox_override("fill", UIKit.sb(UIKit.TEAL, 5, Color(0, 0, 0, 0), 0, 0))
	if _pawn_glow != null:
		_pawn_glow.modulate.a = 0.42 + 0.16 * sin(_t * 3.0)
	if _pawn != null:
		_pawn.rotation = sin(_t * 2.0) * 0.03
		_pawn.position.y += sin(_t * 3.2) * 0.08
