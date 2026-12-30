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
	tc.add_child(UIKit.label("签到 · 任务 · 成就 · 宝箱 · 设置", 13, UIKit.MUTED))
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
	for t in [["signin", "七日签到"], ["daily", "每日任务"], ["achieve", "成就勋章"], ["chest", "灵秘宝箱"], ["settings", "设置"]]:
		var b := UIKit.button(t[1], UIKit.TEAL, false, 16, 44)
		b.custom_minimum_size = Vector2(132, 44)
		b.pressed.connect(func(): _switch_tab(t[0]))
		tabs.add_child(b)
		_tab_buttons[t[0]] = b

	var panel := UIKit.panel(Color(0.03, 0.055, 0.10, 0.66), 22, Color(1, 1, 1, 0.07), 1, 16)
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(panel)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_child(_scroll)
	_content = UIKit.vbox(12)
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_content)
	_refresh_res()


func _res_pill(caption: String, color: Color) -> Array:
	var p := UIKit.panel(Color(0.04, 0.07, 0.12, 0.75), 999, Color(color.r, color.g, color.b, 0.3), 1, 0)
	var s: StyleBoxFlat = p.get_theme_stylebox("panel").duplicate()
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
	var shell := UIKit.modal_shell(self, "开启 %s" % str(c["name"]), 560)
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
	_content.add_child(UIKit.label("设置", 22, UIKit.TEXT))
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
		var shell := UIKit.modal_shell(self, "确认重置存档", 480)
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
	_content.add_child(info)
