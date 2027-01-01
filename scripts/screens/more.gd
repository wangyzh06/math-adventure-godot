extends Control
## 每日营地：七日签到、每日任务、成就、灵秘宝箱与设置。

signal navigate(target: String, args: Dictionary)

var main: Control
var args: Dictionary = {}
var _tab := "signin"
var _tab_buttons: Dictionary = {}
var _scroll: ScrollContainer
var _content: VBoxContainer
var _coins_l: Label
var _gems_l: Label
var _points_l: Label
var _fruits_l: Label
var _silver_l: Label
var _gold_l: Label
var _wrong_filter_world: String = "全部"
var _wrong_show_mastered: bool = false
var _wrong_expanded_keys: Dictionary = {}
var _debug_tap_count: int = 0
var _debug_tap_window_start: int = 0


func _ready() -> void:
	if args.has("tab"):
		_tab = str(args["tab"])
	_build()
	GameState.changed.connect(_on_changed)
	_switch_tab(_tab)


func _build() -> void:
	UIKit.cover(self, "bg_camp_sanctuary.jpg", 0.80)
	UIKit.overlay_gradient(self, Color(0.02, 0.03, 0.06, 0.9), Color(0.02, 0.03, 0.06, 0.72), true)
	var root := UIKit.margin(40, 20, 40, 18)
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var page := UIKit.vbox(10)
	root.add_child(page)

	var top := UIKit.hbox(10)
	page.add_child(top)
	var back := UIKit.button("‹ 返回", UIKit.MUTED, false, 15, 40)
	back.custom_minimum_size = Vector2(96, 40)
	back.pressed.connect(func(): navigate.emit("menu", {}))
	top.add_child(back)
	var tc := UIKit.vbox(0)
	top.add_child(tc)
	tc.add_child(UIKit.label("每日营地", 25, UIKit.TEXT))
	tc.add_child(UIKit.label("签到 · 任务 · 成就 · 宝箱 · 错题本 · 设置", 13, UIKit.MUTED))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)
	var cp := _res_pill("金币", UIKit.GOLD)
	top.add_child(cp[0])
	_coins_l = cp[1]
	var gp := _res_pill("灵晶", UIKit.BLUE)
	top.add_child(gp[0])
	_gems_l = gp[1]
	var pp := _res_pill("积分", UIKit.TEAL)
	top.add_child(pp[0])
	_points_l = pp[1]
	var fp := _res_pill("灵果", UIKit.GREEN)
	top.add_child(fp[0])
	_fruits_l = fp[1]
	var sk := _res_pill("秘银钥匙", UIKit.PURPLE)
	top.add_child(sk[0])
	_silver_l = sk[1]
	var gk := _res_pill("金龙钥匙", UIKit.GOLD)
	top.add_child(gk[0])
	_gold_l = gk[1]

	var tabs := UIKit.hbox(10)
	page.add_child(tabs)
	for t in [["signin", "七日签到"], ["daily", "每日任务"], ["achieve", "成就勋章"], ["chest", "灵秘宝箱"], ["wrong", "错题本"], ["settings", "设置"]]:
		var b := UIKit.button(t[1], UIKit.TEAL, false, 16, 44)
		b.custom_minimum_size = Vector2(142 if t[0] == "wrong" else 132, 44)
		b.pressed.connect(func(): _switch_tab(t[0]))
		tabs.add_child(b)
		_tab_buttons[t[0]] = b

	var panel := UIKit.panel(Color(0.03, 0.055, 0.10, 0.66), 22, Color(1, 1, 1, 0.07), 1, 16)
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(panel)
	_scroll = UIKit.scroll_view()
	panel.add_child(_scroll)
	_content = UIKit.vbox(12)
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_content)
	_refresh_res()


func _res_pill(caption: String, color: Color) -> Array:
	var p := UIKit.panel(Color(0.04, 0.07, 0.12, 0.75), 999, Color(color.r, color.g, color.b, 0.3), 1, 0)
	var s: StyleBox = p.get_theme_stylebox("panel").duplicate()
	s.content_margin_left = 10
	s.content_margin_right = 12
	s.content_margin_top = 5
	s.content_margin_bottom = 5
	p.add_theme_stylebox_override("panel", s)
	var h := UIKit.hbox(5)
	p.add_child(h)
	h.add_child(UIKit.label(caption, 12, UIKit.MUTED))
	var val := UIKit.label("0", 15, UIKit.TEXT)
	h.add_child(val)
	return [p, val]


func _refresh_res() -> void:
	if _coins_l == null:
		return
	_coins_l.text = str(GameState.coins)
	_gems_l.text = str(GameState.gems)
	_points_l.text = str(GameState.points)
	_fruits_l.text = str(GameState.xp_fruits)
	_silver_l.text = str(GameState.silver_keys)
	_gold_l.text = str(GameState.gold_keys)
	if _tab_buttons.has("wrong"):
		var wb: Button = _tab_buttons["wrong"] as Button
		var pending: int = GameState.wrong_pending_count()
		wb.text = "错题本 (%d)" % pending if pending > 0 else "错题本"


func _on_changed() -> void:
	_refresh_res()
	_rebuild()


func _switch_tab(tab: String) -> void:
	_tab = tab
	for k in _tab_buttons:
		var b: Button = _tab_buttons[k]
		var active: bool = k == tab
		b.add_theme_stylebox_override("normal", UIKit.sb(Color(UIKit.TEAL.r, UIKit.TEAL.g, UIKit.TEAL.b, 0.22 if active else 0.06), 14, Color(UIKit.TEAL.r, UIKit.TEAL.g, UIKit.TEAL.b, 0.9 if active else 0.25), 2 if active else 1, 10))
		b.add_theme_color_override("font_color", Color(1, 1, 1) if active else Color(0.78, 0.86, 0.94))
	_rebuild()
	_scroll.scroll_vertical = 0


func _rebuild() -> void:
	if _content == null:
		return
	for c in _content.get_children():
		c.queue_free()
	match _tab:
		"signin":
			_build_signin()
		"daily":
			_build_daily()
		"achieve":
			_build_achieve()
		"chest":
			_build_chest()
		"wrong":
			_build_wrong_book()
		"settings":
			_build_settings()


func _today() -> String:
	return Time.get_date_string_from_system()


func _build_signin() -> void:
	var already := GameState.last_checkin_date == _today()
	var head := UIKit.hbox(10)
	_content.add_child(head)
	var hc := UIKit.vbox(2)
	hc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(hc)
	hc.add_child(UIKit.label("七日签到 · 循环奖励", 22, UIKit.TEXT))
	hc.add_child(UIKit.label("已累计签到 %d 天%s" % [GameState.checkin_count, " · 今天已签到" if already else " · 今天还没签到"], 14, UIKit.MUTED))
	var claim := UIKit.button("今天已签到" if already else "立即签到", UIKit.GOLD, not already, 17, 46)
	claim.custom_minimum_size = Vector2(160, 46)
	claim.disabled = already
	claim.pressed.connect(func():
		var r := GameState.claim_checkin()
		if not r.is_empty():
			AudioManager.play_sfx("coin_reward")
			AudioManager.play_voice("sys", "clear")
			GameState.toast.emit("签到成功：%s" % str(r["desc"]), UIKit.GOLD)
	)
	head.add_child(claim)
	var claimed_in_cycle := 0
	if already:
		claimed_in_cycle = ((GameState.checkin_count - 1) % 7) + 1
	else:
		claimed_in_cycle = GameState.checkin_count % 7
	var row := UIKit.hbox(10)
	_content.add_child(row)
	for i in GameData.CHECKIN_REWARDS.size():
		var r: Dictionary = GameData.CHECKIN_REWARDS[i]
		var claimed := i < claimed_in_cycle
		var is_today := (i == claimed_in_cycle) and not already
		var accent := UIKit.GOLD if is_today else (UIKit.GREEN if claimed else UIKit.MUTED)
		var p := UIKit.panel(Color(0.045, 0.075, 0.13, 0.9) if not is_today else Color(0.20, 0.15, 0.04, 0.92), 16, Color(accent.r, accent.g, accent.b, 0.85 if is_today else 0.25), 2 if is_today else 1, 12)
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.custom_minimum_size = Vector2(0, 168)
		var v := UIKit.vbox(6)
		p.add_child(v)
		var dl := UIKit.label(str(r["title"]), 16, accent.lightened(0.15))
		dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(dl)
		var state_l := UIKit.label("已领取" if claimed else ("今日可领" if is_today else "待解锁"), 12, accent)
		state_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(state_l)
		var desc := UIKit.label(str(r["desc"]), 15, UIKit.TEXT, true)
		desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		v.add_child(desc)
		row.add_child(p)


func _build_daily() -> void:
	_content.add_child(UIKit.label("每日知识悬赏 · 每天 0 点刷新", 22, UIKit.TEXT))
	_content.add_child(UIKit.label("完成下面的小目标，领取金币与灵晶。", 14, UIKit.MUTED))
	for q in GameData.DAILY_QUESTS:
		var prog := GameState.daily_progress(q)
		var target := int(q["target"])
		var claimed := GameState.claimed_daily.has(q["id"])
		var done := prog >= target
		var p := UIKit.panel(Color(0.045, 0.075, 0.13, 0.88), 16, Color(1, 1, 1, 0.07), 1, 14)
		_content.add_child(p)
		var row := UIKit.hbox(14)
		p.add_child(row)
		var badge := UIKit.panel(Color(UIKit.TEAL.r, UIKit.TEAL.g, UIKit.TEAL.b, 0.15), 14, Color(UIKit.TEAL.r, UIKit.TEAL.g, UIKit.TEAL.b, 0.4), 1, 0)
		badge.custom_minimum_size = Vector2(52, 52)
		row.add_child(badge)
		var gl := UIKit.label("日", 22, UIKit.TEAL)
		gl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		gl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		badge.add_child(gl)
		var col := UIKit.vbox(4)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(col)
		col.add_child(UIKit.label("%s · %s" % [q["title"], q["desc"]], 16, UIKit.TEXT))
		var bar := UIKit.progress(min(prog, target), target, UIKit.TEAL if done else UIKit.BLUE, 10)
		col.add_child(bar)
		col.add_child(UIKit.label("进度 %d/%d · 奖励：金币 +%d · 灵晶 +%d" % [min(prog, target), target, int(q["reward_coins"]), int(q["reward_gems"])], 13, UIKit.MUTED))
		var btn := UIKit.button("已领取" if claimed else ("领取" if done else "未完成"), UIKit.GOLD, done and not claimed, 14, 42)
		btn.custom_minimum_size = Vector2(108, 42)
		btn.disabled = claimed or not done
		btn.pressed.connect(func():
			if GameState.claim_daily(str(q["id"])):
				AudioManager.play_sfx("coin_reward")
		)
		row.add_child(btn)


func _build_achieve() -> void:
	_content.add_child(UIKit.label("成就勋章 · 记录你的成长里程碑", 22, UIKit.TEXT))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_child(grid)
	for a in GameData.ACHIEVEMENTS:
		var prog := GameState.achievement_progress(a)
		var target := int(a["target"])
		var claimed := GameState.claimed_achievements.has(a["id"])
		var done := prog >= target
		var color: Color = a["color"]
		var p := UIKit.panel(Color(0.045, 0.075, 0.13, 0.88), 18, Color(color.r, color.g, color.b, 0.3 if done else 0.12), 1, 14)
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.custom_minimum_size = Vector2(0, 190)
		grid.add_child(p)
		var v := UIKit.vbox(5)
		p.add_child(v)
		var h := UIKit.hbox(10)
		v.add_child(h)
		var badge := UIKit.panel(Color(color.r, color.g, color.b, 0.18), 14, Color(color.r, color.g, color.b, 0.55), 1, 0)
		badge.custom_minimum_size = Vector2(48, 48)
		h.add_child(badge)
		var gl := UIKit.label(str(a["glyph"]), 21, color.lightened(0.2))
		gl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		gl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		badge.add_child(gl)
		var hc := UIKit.vbox(0)
		hc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(hc)
		hc.add_child(UIKit.label(str(a["title"]), 18, UIKit.TEXT))
		hc.add_child(UIKit.label(str(a["desc"]), 12, UIKit.MUTED, true))
		var bar := UIKit.progress(min(prog, target), target, color, 8)
		v.add_child(bar)
		v.add_child(UIKit.label("进度 %d/%d · 奖励：金币 +%d · 灵晶 +%d" % [min(prog, target), target, int(a["reward_coins"]), int(a["reward_gems"])], 12, UIKit.MUTED))
		var btn := UIKit.button("已领取" if claimed else ("领取奖励" if done else "未达成"), UIKit.GOLD, done and not claimed, 13, 36)
		btn.disabled = claimed or not done
		btn.pressed.connect(func():
			if GameState.claim_achievement(str(a["id"])):
				AudioManager.play_sfx("coin_reward")
		)
		v.add_child(btn)


func _build_chest() -> void:
	_content.add_child(UIKit.label("灵秘宝箱 · 开启可获得金币、积分、灵果、碎片与装备", 22, UIKit.TEXT))
	var row := UIKit.hbox(14)
	_content.add_child(row)
	for kind in ["wood", "silver", "gold"]:
		var c: Dictionary = GameData.CHESTS[kind]
		var color: Color = c["color"]
		var p := UIKit.panel(Color(0.045, 0.075, 0.13, 0.9), 20, Color(color.r, color.g, color.b, 0.35), 1, 16)
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.custom_minimum_size = Vector2(0, 390)
		row.add_child(p)
		var v := UIKit.vbox(8)
		p.add_child(v)
		var img := TextureRect.new()
		img.texture = UIKit.tex(str(c["asset"]))
		img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		img.custom_minimum_size = Vector2(0, 170)
		img.size_flags_vertical = Control.SIZE_EXPAND_FILL
		v.add_child(img)
		var name_l := UIKit.label(str(c["name"]), 22, color.lightened(0.25))
		name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(name_l)
		var desc := UIKit.label(str(c["desc"]), 13, UIKit.MUTED, true)
		desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(desc)
		var cost_text := ""
		if kind == "wood":
			cost_text = "消耗 %d 金币" % int(c["cost_coins"])
		elif kind == "silver":
			cost_text = "消耗 1 把秘银钥匙（%d）" % GameState.silver_keys
		else:
			cost_text = "消耗 1 把金龙钥匙（%d）" % GameState.gold_keys
		var cost_l := UIKit.label(cost_text, 13, UIKit.GOLD)
		cost_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(cost_l)
		var btn := UIKit.button("开启宝箱", color.lightened(0.2), true, 17, 46)
		btn.pressed.connect(func(): _open_chest(kind))
		v.add_child(btn)


func _open_chest(kind: String) -> void:
	var result := GameState.open_chest(kind)
	if result.is_empty():
		return
	AudioManager.play_sfx("coin_reward")
	AudioManager.play_sfx("star_pop")
	var c: Dictionary = GameData.CHESTS[kind]
	var shell := UIKit.modal_shell(self, "开启 %s" % str(c["name"]), 560, 0.72, "chest_result")
	var body: VBoxContainer = shell["body"]
	var img := TextureRect.new()
	img.texture = UIKit.tex(str(c["asset"]))
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	img.custom_minimum_size = Vector2(0, 190)
	body.add_child(img)
	var r: Dictionary = result["rewards"]
	var lines: Array = []
	if int(r.get("coins", 0)) > 0:
		lines.append("金币 +%d" % int(r["coins"]))
	if int(r.get("gems", 0)) > 0:
		lines.append("灵晶 +%d" % int(r["gems"]))
	if int(r.get("points", 0)) > 0:
		lines.append("积分 +%d" % int(r["points"]))
	if int(r.get("xp_fruits", 0)) > 0:
		lines.append("灵果 +%d" % int(r["xp_fruits"]))
	if int(r.get("hero_shards", 0)) > 0:
		lines.append("角色碎片 +%d" % int(r["hero_shards"]))
	if str(r.get("gear", "")) != "":
		var g: Dictionary = GameData.GEAR.get(str(r["gear"]), {})
		lines.append("获得装备：%s（%s）" % [g.get("name", ""), GameData.RARITY_NAMES.get(g.get("rarity", ""), "")])
	if str(result.get("duplicate_gear", "")) != "":
		var dg: Dictionary = GameData.GEAR.get(str(result["duplicate_gear"]), {})
		lines.append("重复装备 %s 已折算为 120 金币" % dg.get("name", ""))
	var reward_l := UIKit.label("\n".join(lines), 19, UIKit.GOLD, true)
	reward_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(reward_l)
	var ok := UIKit.button("收下", UIKit.TEAL, true, 17, 46)
	ok.pressed.connect(func(): shell["close"].call())
	body.add_child(ok)


func _build_settings() -> void:
	var title_btn := Button.new()
	title_btn.text = "设置"
	title_btn.flat = true
	title_btn.focus_mode = Control.FOCUS_NONE
	title_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	title_btn.mouse_default_cursor_shape = Control.CURSOR_ARROW
	title_btn.add_theme_font_override("font", UIKit.font())
	title_btn.add_theme_font_size_override("font_size", UIKit.fs(22))
	title_btn.add_theme_color_override("font_color", UIKit.TEXT)
	title_btn.add_theme_color_override("font_hover_color", UIKit.TEXT)
	title_btn.add_theme_color_override("font_pressed_color", UIKit.TEXT)
	title_btn.pressed.connect(_on_debug_secret_tap)
	_content.add_child(title_btn)
	var items := [
		["背景音乐", "bgm_enabled"],
		["战斗音效", "sfx_enabled"],
		["角色配音", "voice_enabled"],
		["震动反馈", "haptics_enabled"],
	]
	for it in items:
		var p := UIKit.panel(Color(0.045, 0.075, 0.13, 0.88), 16, Color(1, 1, 1, 0.07), 1, 14)
		_content.add_child(p)
		var row := UIKit.hbox(12)
		p.add_child(row)
		var l := UIKit.label(it[0], 17, UIKit.TEXT)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		var on: bool = bool(GameState.get(it[1]))
		var btn := UIKit.button("已开启" if on else "已关闭", UIKit.TEAL if on else UIKit.MUTED, on, 14, 40)
		btn.custom_minimum_size = Vector2(110, 40)
		btn.pressed.connect(func():
			GameState.set(it[1], not bool(GameState.get(it[1])))
			GameState.save_game()
			GameState.changed.emit()
			AudioManager.play_sfx("click")
		)
		row.add_child(btn)
	var p2 := UIKit.panel(Color(0.045, 0.075, 0.13, 0.88), 16, Color(UIKit.ROSE.r, UIKit.ROSE.g, UIKit.ROSE.b, 0.25), 1, 14)
	_content.add_child(p2)
	var row2 := UIKit.hbox(12)
	p2.add_child(row2)
	var l2 := UIKit.label("重置存档（清空全部进度与角色）", 16, UIKit.TEXT)
	l2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row2.add_child(l2)
	var reset_btn := UIKit.button("重置存档", UIKit.ROSE, false, 14, 40)
	reset_btn.pressed.connect(func():
		var shell := UIKit.modal_shell(self, "确认重置存档", 480, 0.72, "reset_confirm")
		var b: VBoxContainer = shell["body"]
		b.add_child(UIKit.label("这会清空关卡星星、金币、角色、装备与图鉴解锁，且无法恢复。确定继续吗？", 16, UIKit.MUTED, true))
		var r := UIKit.hbox(10)
		b.add_child(r)
		var no := UIKit.button("取消", UIKit.MUTED, false, 15, 44)
		no.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		no.pressed.connect(func(): shell["close"].call())
		r.add_child(no)
		var yes := UIKit.button("确认重置", UIKit.ROSE, true, 15, 44)
		yes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		yes.pressed.connect(func():
			shell["close"].call()
			GameState.reset_save()
			GameState.toast.emit("存档已重置", UIKit.TEAL)
		)
		r.add_child(yes)
	)
	row2.add_child(reset_btn)
	var info := UIKit.label("数学思维探险营 V%s · Godot 4.8 重构版\n素材与题库来自《数学思维探险营 Godot 素材包 V5.0》，仅供个人非商业学习与开发使用。" % GameData.VERSION, 13, Color(0.58, 0.66, 0.76), true)
	info.mouse_filter = Control.MOUSE_FILTER_STOP
	info.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_on_debug_secret_tap()
	)
	_content.add_child(info)


func _on_debug_secret_tap() -> void:
	var now_ms: int = Time.get_ticks_msec()
	if _debug_tap_count == 0 or (now_ms - _debug_tap_window_start) > 5000:
		_debug_tap_window_start = now_ms
		_debug_tap_count = 1
		return
	_debug_tap_count += 1
	if _debug_tap_count >= 4 and _debug_tap_count <= 6:
		var remain: int = 7 - _debug_tap_count
		GameState.toast.emit("再轻点 %d 次开启隐藏调试模式" % remain, UIKit.GOLD)
	elif _debug_tap_count >= 7:
		_debug_tap_count = 0
		_confirm_enable_debug_mode()


func _confirm_enable_debug_mode() -> void:
	var shell := UIKit.modal_shell(self, "开启隐藏调试模式", 560, 0.84, "debug_enable")
	var b: VBoxContainer = shell["body"]
	b.add_child(UIKit.label("开启后将自动备份当前真实存档，并切换至独立影子存档（全资源、全角色、33 关、图鉴全解锁）。退出调试模式即可 100% 恢复真实进度。", 16, UIKit.TEXT, true))
	var row := UIKit.hbox(12)
	b.add_child(row)
	var no := UIKit.button("暂不开启", UIKit.MUTED, false, 16, 46)
	no.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	no.pressed.connect(func(): shell["close"].call())
	row.add_child(no)
	var yes := UIKit.button("确认开启", UIKit.GOLD, true, 16, 46)
	yes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	yes.pressed.connect(func():
		shell["close"].call()
		GameState.enable_debug_mode()
		if main != null and main.has_method("refresh_debug_overlay"):
			main.call("refresh_debug_overlay")
	)
	row.add_child(yes)


# ===== 错题本（错题灵册） =====

func _build_wrong_book() -> void:
	GameState.ensure_daily()
	var pending_all: Array = GameState.get_wrong_questions("", false)
	var head := UIKit.hbox(12)
	_content.add_child(head)
	var hcol := UIKit.vbox(2)
	hcol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(hcol)
	hcol.add_child(UIKit.label("错题灵册 · 自动收录探险 / 闯关 / 嘿咻口算错题", 20, UIKit.TEXT))
	hcol.add_child(UIKit.label("今日特训奖励：%d / %d 金币（每题 +%d）" % [
		GameState.wrong_practice_gold_today,
		GameState.WRONG_PRACTICE_DAILY_CAP,
		GameState.WRONG_PRACTICE_REWARD_PER_Q,
	], 15, UIKit.GOLD))
	var practice_btn := UIKit.button("错题特训 (%d)" % mini(6, pending_all.size()), UIKit.TEAL, not pending_all.is_empty(), 16, 46)
	practice_btn.custom_minimum_size = Vector2(180, 46)
	practice_btn.disabled = pending_all.is_empty()
	practice_btn.pressed.connect(func():
		var batch: Array = GameState.get_wrong_questions(_wrong_filter_world, false)
		if batch.is_empty():
			batch = pending_all
		_open_wrong_practice_modal(batch.slice(0, mini(6, batch.size())))
	)
	head.add_child(practice_btn)

	# 界别筛选栏 + 状态切换
	var filters: Array = ["全部"]
	for w in GameData.WORLD_ORDER:
		filters.append(str(w))
	filters.append("嘿咻口算")
	var filter_row := HFlowContainer.new()
	filter_row.add_theme_constant_override("h_separation", 8)
	filter_row.add_theme_constant_override("v_separation", 8)
	_content.add_child(filter_row)
	for fw in filters:
		var fw_s: String = str(fw)
		var is_sel: bool = _wrong_filter_world == fw_s
		var fb := UIKit.button(fw_s, UIKit.TEAL if is_sel else UIKit.MUTED, is_sel, 15, 38)
		fb.custom_minimum_size = Vector2(0, 38)
		fb.pressed.connect(func():
			_wrong_filter_world = fw_s
			_rebuild()
		)
		filter_row.add_child(fb)

	var status_row := UIKit.hbox(10)
	_content.add_child(status_row)
	var btn_pending := UIKit.button("待攻克", UIKit.ROSE if not _wrong_show_mastered else UIKit.MUTED, not _wrong_show_mastered, 15, 38)
	btn_pending.custom_minimum_size = Vector2(126, 38)
	btn_pending.pressed.connect(func():
		_wrong_show_mastered = false
		_rebuild()
	)
	status_row.add_child(btn_pending)
	var btn_mastered := UIKit.button("已掌握", UIKit.GREEN if _wrong_show_mastered else UIKit.MUTED, _wrong_show_mastered, 15, 38)
	btn_mastered.custom_minimum_size = Vector2(126, 38)
	btn_mastered.pressed.connect(func():
		_wrong_show_mastered = true
		_rebuild()
	)
	status_row.add_child(btn_mastered)

	var raw_list: Array = GameState.get_wrong_questions(_wrong_filter_world, true)
	var shown: Array = []
	for item_v in raw_list:
		var item: Dictionary = item_v as Dictionary
		if bool(item.get("mastered", false)) == _wrong_show_mastered:
			shown.append(item)

	if shown.is_empty():
		var empty_p := UIKit.panel(Color(0.055, 0.11, 0.098, 0.96), 20, Color(1, 1, 1, 0.10), 1, 22)
		_content.add_child(empty_p)
		var empty_txt: String = "暂无待攻克错题，继续保持！" if not _wrong_show_mastered else "还没有已掌握的错题，去完成一次错题特训吧。"
		var el := UIKit.label(empty_txt, 17, UIKit.MUTED, true)
		el.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_p.add_child(el)
		return

	for item_v in shown:
		var it: Dictionary = item_v as Dictionary
		var key: String = str(it.get("key", ""))
		var wname: String = str(it.get("world_name", "数字王国"))
		var wc: int = int(it.get("wrong_count", 1))
		var is_mastered: bool = bool(it.get("mastered", false))
		var accent: Color = GameData.world_color(wname) if GameData.WORLD_COLORS.has(wname) else UIKit.BLUE
		var card := PanelContainer.new()
		var cbox: StyleBoxFlat = UIKit.sb(Color(0.062, 0.140, 0.124, 0.99), 16, Color(accent.r, accent.g, accent.b, 0.55), 2, 18)
		card.add_theme_stylebox_override("panel", cbox)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_content.add_child(card)
		var cv := UIKit.vbox(8)
		card.add_child(cv)
		var top_r := UIKit.hbox(10)
		cv.add_child(top_r)
		top_r.add_child(UIKit.pill(wname, accent, 15))
		if wc >= 2:
			top_r.add_child(UIKit.pill("高频易错 ×%d" % wc, UIKit.ROSE, 15))
		else:
			top_r.add_child(UIKit.pill("错 %d 次" % wc, UIKit.GOLD, 15))
		if is_mastered:
			top_r.add_child(UIKit.pill("已掌握", UIKit.GREEN, 15))
		var sp_c := Control.new()
		sp_c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top_r.add_child(sp_c)
		top_r.add_child(UIKit.label(str(it.get("updated_at", "")).substr(0, 16), 15, UIKit.MUTED))

		var prompt_l := UIKit.label(str(it.get("prompt", "")), 17, UIKit.TEXT, true)
		cv.add_child(prompt_l)

		var ans_r := UIKit.hbox(18)
		cv.add_child(ans_r)
		var u_ans: String = str(it.get("user_answer", ""))
		if u_ans == "":
			u_ans = "未作答"
		ans_r.add_child(UIKit.label("我的错答：%s" % u_ans, 16, UIKit.ROSE))
		ans_r.add_child(UIKit.label("正确答案：%s" % str(it.get("correct_answer", "")), 16, UIKit.GREEN))

		var expanded: bool = bool(_wrong_expanded_keys.get(key, false))
		var exp_text: String = str(it.get("explain", "")).strip_edges()
		if expanded and exp_text != "":
			var ep := PanelContainer.new()
			ep.add_theme_stylebox_override("panel", UIKit.sb(Color(0.032, 0.080, 0.070, 0.99), 12, Color(accent.r, accent.g, accent.b, 0.45), 1, 14))
			cv.add_child(ep)
			ep.add_child(UIKit.label("解析：%s" % exp_text, 16, UIKit.TEXT, true))

		var act_r := UIKit.hbox(12)
		cv.add_child(act_r)
		var exp_btn := UIKit.button("收起解析" if expanded else "展开解析", UIKit.BLUE, false, 15, 40)
		exp_btn.custom_minimum_size = Vector2(138, 40)
		exp_btn.pressed.connect(func():
			_wrong_expanded_keys[key] = not expanded
			_rebuild()
		)
		act_r.add_child(exp_btn)
		var retry_btn := UIKit.button("重练此题", UIKit.TEAL, not is_mastered, 15, 40)
		retry_btn.custom_minimum_size = Vector2(138, 40)
		retry_btn.pressed.connect(func():
			_open_wrong_practice_modal([it])
		)
		act_r.add_child(retry_btn)


func _open_wrong_practice_modal(items: Array) -> void:
	if items.is_empty():
		return
	var shell := UIKit.modal_shell(self, "错题特训（共 %d 题）" % items.size(), 780, 0.88, "wrong_practice")
	var body: VBoxContainer = shell["body"]
	var state: Dictionary = {"idx": 0, "input": "", "mastered": 0, "coins": 0}

	var prog_l := UIKit.label("", 16, UIKit.TEAL)
	body.add_child(prog_l)
	var stem_l := UIKit.label("", 18, UIKit.TEXT, true)
	stem_l.custom_minimum_size = Vector2(0, 74)
	body.add_child(stem_l)
	var ans_box := UIKit.panel(Color(0.035, 0.082, 0.072, 0.98), 14, Color(UIKit.TEAL.r, UIKit.TEAL.g, UIKit.TEAL.b, 0.6), 2, 12)
	body.add_child(ans_box)
	var ans_l := UIKit.label("请输入答案…", 20, UIKit.GOLD)
	ans_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ans_box.add_child(ans_l)
	var fb_l := UIKit.label("", 16, UIKit.MUTED, true)
	body.add_child(fb_l)

	var pad := GridContainer.new()
	pad.columns = 6
	pad.add_theme_constant_override("h_separation", 8)
	pad.add_theme_constant_override("v_separation", 8)
	body.add_child(pad)

	var render_q: Callable
	render_q = func():
		var idx: int = int(state["idx"])
		if idx >= items.size():
			shell["close"].call()
			GameState.toast.emit("特训完成：掌握 %d 题，金币 +%d" % [int(state["mastered"]), int(state["coins"])], UIKit.GREEN)
			_rebuild()
			return
		var it: Dictionary = items[idx] as Dictionary
		prog_l.text = "第 %d / %d 题 · %s" % [idx + 1, items.size(), str(it.get("world_name", ""))]
		stem_l.text = str(it.get("prompt", ""))
		state["input"] = ""
		ans_l.text = "请输入答案…"
		ans_l.label_settings.font_color = UIKit.MUTED
		fb_l.text = ""

	var keys: Array = [
		"7", "8", "9", "/", ".", "退格",
		"4", "5", "6", ":", "%", "清空",
		"1", "2", "3", "−", "+", "提交",
		"0", "(", ")", "A", "B", "C",
		"D", "π", "=", "又", "×", "÷",
	]
	for k in keys:
		var ks: String = str(k)
		var is_sub: bool = ks == "提交"
		var btn := UIKit.button(ks, UIKit.TEAL if is_sub else (UIKit.ROSE if ks == "退格" or ks == "清空" else UIKit.BLUE), is_sub, 16, 44)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(func():
			var idx: int = int(state["idx"])
			if idx >= items.size():
				return
			var cur_in: String = str(state["input"])
			if ks == "退格":
				if cur_in.length() > 0:
					cur_in = cur_in.substr(0, cur_in.length() - 1)
				state["input"] = cur_in
				ans_l.text = cur_in if cur_in != "" else "请输入答案…"
				ans_l.label_settings.font_color = UIKit.GOLD if cur_in != "" else UIKit.MUTED
			elif ks == "清空":
				state["input"] = ""
				ans_l.text = "请输入答案…"
				ans_l.label_settings.font_color = UIKit.MUTED
			elif ks == "提交":
				if cur_in.strip_edges() == "":
					fb_l.text = "请先输入答案哦！"
					fb_l.label_settings.font_color = UIKit.GOLD
					return
				var it: Dictionary = items[idx] as Dictionary
				var ok: bool = false
				var qid: String = str(it.get("question_id", ""))
				var full_q: Dictionary = GameState.find_question_by_id(qid)
				if not full_q.is_empty():
					var mode: String = str(full_q.get("judge", {}).get("mode", ""))
					if mode == "choice":
						var res_c: Dictionary = MathJudge.eval_choice(cur_in, full_q)
						ok = bool(res_c.get("ok", false))
					else:
						var res_s: Dictionary = MathJudge.eval_single_question(cur_in, full_q)
						ok = bool(res_s.get("ok", false))
				if not ok:
					var target_ans: String = str(it.get("correct_answer", "")).strip_edges().to_lower()
					ok = cur_in.strip_edges().to_lower() == target_ans
				if ok:
					AudioManager.play_sfx("correct")
					GameState.mark_wrong_mastered(str(it.get("key", "")))
					var grant: int = GameState.claim_wrong_practice_reward()
					state["mastered"] = int(state["mastered"]) + 1
					state["coins"] = int(state["coins"]) + grant
					fb_l.text = "答对了！已标记为「已掌握」" + (" · 金币 +%d" % grant if grant > 0 else " · 今日特训金币已达上限")
					fb_l.label_settings.font_color = UIKit.GREEN
					state["idx"] = idx + 1
					get_tree().create_timer(0.65).timeout.connect(func():
						if is_instance_valid(body):
							render_q.call()
					)
				else:
					AudioManager.play_sfx("wrong")
					fb_l.text = "还差一点！提示：%s" % str(it.get("explain", "再仔细算一算"))
					fb_l.label_settings.font_color = UIKit.ROSE
			else:
				if cur_in.length() < 24:
					cur_in += ks
				state["input"] = cur_in
				ans_l.text = cur_in
				ans_l.label_settings.font_color = UIKit.GOLD
		)
		pad.add_child(btn)

	render_q.call()

