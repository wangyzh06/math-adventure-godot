extends Control
## 主菜单：营地原画 + 标题 + 角色展示 + 三大模式入口。

signal navigate(target: String, args: Dictionary)

var main: Control
var args: Dictionary = {}

var _t := 0.0
var _hero_stage: Control
var _hero_sprite: HeroAnim
var _hero_glow: TextureRect
var _hero_name: Label
var _hero_title: Label
var _hero_tagline: Label
var _hero_stats: HBoxContainer
var _level_label: Label
var _xp_bar: ProgressBar
var _coins_label: Label
var _gems_label: Label
var _points_label: Label
var _progress_label: Label
var _fireflies: CPUParticles2D
var _bg: TextureRect
var _glow_burst := 0.0
var _camp_badge_dot: Control = null


func _ready() -> void:
	_build()
	GameState.changed.connect(_refresh)
	_refresh()


func _build() -> void:
	var bg := TextureRect.new()
	bg.texture = UIKit.tex("bg_camp_sanctuary.jpg")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg = bg
	# 左侧深色渐变，保证文字可读
	UIKit.overlay_gradient(self, Color(0.02, 0.035, 0.065, 0.94), Color(0.02, 0.035, 0.065, 0.12), false)
	UIKit.overlay_gradient(self, Color(0.02, 0.035, 0.065, 0.0), Color(0.02, 0.035, 0.065, 0.72), true)

	# 萤火粒子
	_fireflies = CPUParticles2D.new()
	_fireflies.texture = UIKit.dot_tex(Color(0.62, 1.0, 0.9))
	_fireflies.amount = 42
	_fireflies.lifetime = 9.0
	_fireflies.preprocess = 9.0
	_fireflies.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_fireflies.emission_rect_extents = Vector2(680, 340)
	_fireflies.gravity = Vector2(0, -10)
	_fireflies.initial_velocity_min = 4.0
	_fireflies.initial_velocity_max = 18.0
	_fireflies.spread = 180.0
	_fireflies.scale_amount_min = 0.04
	_fireflies.scale_amount_max = 0.16
	_fireflies.color = Color(0.55, 0.95, 0.85, 0.65)
	add_child(_fireflies)
	_fireflies.position = Vector2(900, 400)

	var root := UIKit.margin(54, 30, 54, 24)
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var page := UIKit.vbox(11)
	root.add_child(page)

	# ---------- 顶栏 ----------
	var top := UIKit.hbox(12)
	page.add_child(top)
	var brand_dot := UIKit.panel(UIKit.TEAL, 999, UIKit.TEAL, 0, 0)
	brand_dot.custom_minimum_size = Vector2(10, 10)
	brand_dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(brand_dot)
	var brand := UIKit.label("罗小黑战记", 17, Color(0.86, 0.93, 1.0))
	brand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(brand)
	var cp := _currency_pill("金币", UIKit.GOLD)
	top.add_child(cp[0])
	_coins_label = cp[1]
	var gp := _currency_pill("灵晶", UIKit.BLUE)
	top.add_child(gp[0])
	_gems_label = gp[1]
	var pp := _currency_pill("积分", UIKit.TEAL)
	top.add_child(pp[0])
	_points_label = pp[1]
	var settings_btn := UIKit.button("设置", UIKit.MUTED, false, 15, 40)
	settings_btn.custom_minimum_size = Vector2(84, 40)
	settings_btn.pressed.connect(func(): navigate.emit("more", {"tab": "settings"}))
	top.add_child(settings_btn)

	# ---------- 主体 ----------
	var content := UIKit.hbox(22)
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(content)

	# 左列
	var left := UIKit.vbox(10)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 1.05
	content.add_child(left)
	var title_l := UIKit.title("数学思维探险营", 52, Color(0.96, 0.98, 1.0))
	left.add_child(title_l)
	var sub := UIKit.label("用数学点亮六界星图", 22, Color(0.82, 0.96, 0.92))
	left.add_child(sub)
	left.add_child(UIKit.spacer(0, 4))

	# 角色展示卡
	var hero_card := UIKit.panel(Color(0.05, 0.085, 0.145, 0.78), 24, Color(1, 1, 1, 0.10), 1, 14)
	hero_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(hero_card)
	var hero_row := UIKit.hbox(10)
	hero_card.add_child(hero_row)
	_hero_stage = Control.new()
	_hero_stage.custom_minimum_size = Vector2(246, 326)
	_hero_stage.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hero_row.add_child(_hero_stage)
	_hero_glow = TextureRect.new()
	_hero_glow.texture = UIKit.dot_tex(UIKit.TEAL)
	_hero_glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hero_glow.stretch_mode = TextureRect.STRETCH_SCALE
	_hero_glow.position = Vector2(-24, -6)
	_hero_glow.size = Vector2(294, 336)
	_hero_glow.pivot_offset = Vector2(147, 168)
	_hero_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hero_stage.add_child(_hero_glow)
	_hero_sprite = HeroAnim.new()
	_hero_sprite.position = Vector2(-18, -4)
	_hero_sprite.size = Vector2(282, 330)
	_hero_sprite.show_orbit_props = false
	_hero_sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hero_sprite.pivot_offset = Vector2(141, 165)
	_hero_stage.add_child(_hero_sprite)
	_hero_stage.mouse_filter = Control.MOUSE_FILTER_STOP
	_hero_stage.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_hero_stage.gui_input.connect(_on_hero_stage_input)

	var hero_info := UIKit.vbox(8)
	hero_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hero_info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hero_row.add_child(hero_info)
	_hero_name = UIKit.label("", 27, UIKit.TEXT)
	hero_info.add_child(_hero_name)
	_hero_title = UIKit.label("", 16, UIKit.TEAL)
	hero_info.add_child(_hero_title)
	_hero_tagline = UIKit.label("", 16, UIKit.MUTED, true)
	_hero_stats = UIKit.hbox(8)
	hero_info.add_child(_hero_stats)
	var lv_row := UIKit.hbox(10)
	hero_info.add_child(lv_row)
	_level_label = UIKit.label("Lv.1", 16, UIKit.GOLD)
	lv_row.add_child(_level_label)
	_xp_bar = UIKit.progress(0, 100, UIKit.TEAL, 10)
	_xp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_xp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lv_row.add_child(_xp_bar)
	var hero_btn := UIKit.button("角色殿堂 · 培养与换装", UIKit.TEAL, false, 15, 42)
	hero_btn.pressed.connect(func(): navigate.emit("heroes", {}))
	hero_info.add_child(hero_btn)

	# 右列：2×2 主模式网格 + 底部功能入口
	var right := UIKit.vbox(12)
	right.custom_minimum_size = Vector2(540, 0)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_stretch_ratio = 1.06
	content.add_child(right)

	var mode_grid := GridContainer.new()
	mode_grid.columns = 2
	mode_grid.add_theme_constant_override("h_separation", 12)
	mode_grid.add_theme_constant_override("v_separation", 12)
	mode_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mode_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mode_grid.size_flags_stretch_ratio = 3.2
	right.add_child(mode_grid)

	var mode_explore := _mode_card("探", "探险模式", "漫游六界星图\n33 关逐关解锁", UIKit.TEAL, func(): navigate.emit("map", {"focus": "latest"}))
	mode_grid.add_child(mode_explore)
	var mode_battle := _mode_card("战", "闯关模式", "直进最新关卡\n数学即战力", UIKit.GOLD, func(): navigate.emit("battle", {"stage": GameState.latest_incomplete_stage()}))
	mode_grid.add_child(mode_battle)
	var mode_heixiu := _mode_card("咻", "嘿咻战记", "4×4 飞行棋\n14 秒极限心算", UIKit.BLUE, func(): navigate.emit("heixiu", {}))
	mode_grid.add_child(mode_heixiu)
	var mode_gate := _mode_card("门", "众生之门", "限时 5 分钟\n灵反破阵闯境", UIKit.ROSE, _open_gate_prep_modal)
	mode_grid.add_child(mode_gate)

	var small_row := UIKit.hbox(12)
	small_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	small_row.size_flags_stretch_ratio = 0.85
	right.add_child(small_row)
	small_row.add_child(_mini_card("角", "角色殿堂", "解锁 · 升星 · 装备", UIKit.TEAL, func(): navigate.emit("heroes", {})))
	small_row.add_child(_mini_card("鉴", "万象图鉴", "公式 · 角色 · 首领 · 剧情", UIKit.PURPLE, func(): navigate.emit("codex", {})))
	var camp_card := _mini_card("营", "每日营地", "签到 · 任务 · 宝箱", UIKit.GOLD, func(): navigate.emit("more", {}))
	small_row.add_child(camp_card)
	# 零占位微光提示点（存在未领签到或待攻克错题时呼吸闪烁）
	var dot_host := Control.new()
	dot_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot_host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	camp_card.add_child(dot_host)
	_camp_badge_dot = Control.new()
	_camp_badge_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_camp_badge_dot.anchor_left = 1.0
	_camp_badge_dot.anchor_right = 1.0
	_camp_badge_dot.anchor_top = 0.0
	_camp_badge_dot.anchor_bottom = 0.0
	_camp_badge_dot.offset_left = -22.0
	_camp_badge_dot.offset_right = -6.0
	_camp_badge_dot.offset_top = 6.0
	_camp_badge_dot.offset_bottom = 22.0
	_camp_badge_dot.draw.connect(func():
		if _camp_badge_dot == null:
			return
		var pulse: float = 0.65 + 0.35 * sin(_t * 4.8)
		_camp_badge_dot.draw_circle(Vector2(8, 8), 7.5 * (0.9 + 0.15 * pulse), Color(1.0, 0.72, 0.34, 0.28 * pulse))
		_camp_badge_dot.draw_circle(Vector2(8, 8), 4.6, Color(1.0, 0.80, 0.38, 0.96))
	)
	_camp_badge_dot.visible = false
	dot_host.add_child(_camp_badge_dot)

	# ---------- 底栏 ----------
	page.add_child(UIKit.divider(Color(1, 1, 1, 0.08)))
	var bottom := UIKit.hbox(12)
	page.add_child(bottom)
	_progress_label = UIKit.label("", 15, UIKit.MUTED)
	_progress_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(_progress_label)


func _currency_pill(caption: String, color: Color) -> Array:
	var p := UIKit.panel(Color(0.04, 0.07, 0.12, 0.72), 999, Color(color.r, color.g, color.b, 0.35), 1, 0)
	var s: StyleBox = p.get_theme_stylebox("panel").duplicate()
	s.content_margin_left = 12
	s.content_margin_right = 14
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	p.add_theme_stylebox_override("panel", s)
	var h := UIKit.hbox(6)
	p.add_child(h)
	var dot := UIKit.panel(color, 999, color, 0, 0)
	dot.custom_minimum_size = Vector2(8, 8)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(dot)
	var val := UIKit.label("0", 18, UIKit.TEXT)
	h.add_child(val)
	return [p, val]


func _mode_card(glyph: String, title_text: String, desc: String, accent: Color, cb: Callable) -> PanelContainer:
	var p := PanelContainer.new()
	# 协调的墨绿/青玉/暖杏水墨云朵配色（消除灰褐脏感）
	var tint := Color(0.072, 0.148, 0.144, 0.90)
	match glyph:
		"探":
			tint = Color(0.068, 0.162, 0.156, 0.90)
		"战":
			tint = Color(0.118, 0.148, 0.132, 0.90)
		"咻":
			tint = Color(0.072, 0.138, 0.172, 0.90)
		"门":
			tint = Color(0.112, 0.132, 0.152, 0.90)
	var s := UIKit.cloud_box(tint, 18)
	s.content_margin_left = 22
	s.content_margin_right = 18
	s.content_margin_top = 16
	s.content_margin_bottom = 16
	p.add_theme_stylebox_override("panel", s)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p.custom_minimum_size = Vector2(0, 148)
	var row := UIKit.hbox(12)
	p.add_child(row)
	# 细强调色条 + 标题与短说明（去大字图标）
	var accent_bar := ColorRect.new()
	accent_bar.color = Color(accent.r, accent.g, accent.b, 0.88)
	accent_bar.custom_minimum_size = Vector2(5, 62)
	accent_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	accent_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(accent_bar)
	var text_col := UIKit.vbox(4)
	text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(text_col)
	text_col.add_child(UIKit.label(title_text, 23, UIKit.TEXT))
	text_col.add_child(UIKit.label(desc, 15, UIKit.MUTED, true))
	UIKit.clickable(p, cb, 1.02)
	return p


func _mini_card(glyph: String, title_text: String, desc: String, accent: Color, cb: Callable) -> PanelContainer:
	var p := UIKit.panel(Color(0.055, 0.116, 0.118, 0.84), 20, Color(accent.r, accent.g, accent.b, 0.28), 1, 14)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.custom_minimum_size = Vector2(0, 90)
	var row := UIKit.hbox(10)
	p.add_child(row)
	var accent_bar := ColorRect.new()
	accent_bar.color = Color(accent.r, accent.g, accent.b, 0.82)
	accent_bar.custom_minimum_size = Vector2(4, 30)
	accent_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	accent_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(accent_bar)
	var col := UIKit.vbox(0)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(col)
	col.add_child(UIKit.label(title_text, 18, UIKit.TEXT))
	UIKit.clickable(p, cb, 1.03)
	return p


func _refresh() -> void:
	_coins_label.text = str(GameState.coins)
	_gems_label.text = str(GameState.gems)
	_points_label.text = str(GameState.points)
	var hero_key := GameState.hero_key
	var meta: Dictionary = GameData.hero(hero_key)
	var st: Dictionary = GameState.hero_stats(hero_key)
	_hero_sprite.setup_hero(hero_key, "run", false, true)
	_hero_glow.texture = UIKit.dot_tex(meta["accent"])
	_hero_glow.modulate = Color(1, 1, 1, 0.45)
	_hero_name.text = str(meta["name"])
	_hero_name.label_settings.font_color = UIKit.TEXT
	_hero_title.text = "%s · %s" % [meta["title"], meta["element"]]
	_hero_title.label_settings.font_color = meta["accent2"]
	for c in _hero_stats.get_children():
		c.queue_free()
	_hero_stats.add_child(UIKit.pill("攻击 %d" % st["atk"], UIKit.GOLD, 15))
	_hero_stats.add_child(UIKit.pill("暴击 %d%%" % st["crit"], UIKit.ROSE, 15))
	_hero_stats.add_child(UIKit.pill("生命 %d" % st["max_hp"], UIKit.GREEN, 15))
	_level_label.text = "Lv.%d" % GameState.level
	_xp_bar.max_value = GameState.level * 100
	_xp_bar.value = GameState.xp
	var cleared := 0
	for k in GameState.stage_stars:
		if int(GameState.stage_stars[k]) > 0:
			cleared += 1
	_progress_label.text = "通关 %d/%d   ·   ★ %d/%d   ·   最高连击 %d" % [
		cleared, GameState.stages.size(), GameState.total_stars(), GameState.stages.size() * 3,
		GameState.best_combo,
	]
	if _camp_badge_dot != null:
		var need_camp: bool = (GameState.last_checkin_date != GameState._today()) or (GameState.wrong_pending_count() > 0)
		_camp_badge_dot.visible = need_camp
		if need_camp:
			_camp_badge_dot.queue_redraw()


func _on_hero_stage_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		_hero_stage.accept_event()
		_play_hero_showcase()


func _play_hero_showcase() -> void:
	if _hero_sprite == null or not is_instance_valid(_hero_sprite):
		return
	_hero_sprite.play_flourish()
	_glow_burst = 0.6
	if GameState.haptics_enabled:
		Input.vibrate_handheld(14)
	# 光晕爆发 + 立绘弹跳，让点击有明确反馈
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_hero_glow, "modulate:a", 1.0, 0.10)
	tw.tween_property(_hero_glow, "scale", Vector2(1.12, 1.12), 0.12)
	tw.chain().tween_property(_hero_glow, "modulate:a", 0.45, 0.45)
	tw.chain().parallel().tween_property(_hero_glow, "scale", Vector2.ONE, 0.45)
	_hero_sprite.pivot_offset = _hero_sprite.size * 0.5
	var pop := create_tween()
	pop.tween_property(_hero_sprite, "scale", Vector2(1.08, 0.94), 0.08)
	pop.tween_property(_hero_sprite, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	_t += delta
	if _hero_sprite != null:
		_hero_sprite.position.y = 2.0 + sin(_t * 2.0) * 3.0
		_hero_sprite.rotation = sin(_t * 1.4) * 0.012
	if _hero_glow != null:
		_glow_burst = maxf(0.0, _glow_burst - delta)
		if _glow_burst <= 0.0:
			_hero_glow.modulate.a = 0.42 + 0.12 * sin(_t * 2.2)
	if _camp_badge_dot != null and _camp_badge_dot.visible:
		_camp_badge_dot.queue_redraw()
	if _bg != null:
		_bg.position.x = sin(_t * 0.12) * 8.0


func _format_gate_time(sec_val: int) -> String:
	var s: int = maxi(0, sec_val)
	var m: int = s / 60
	var r: int = s % 60
	return "%02d:%02d" % [m, r]


func _open_gate_prep_modal() -> void:
	if has_meta("__modal_gate_prep"):
		var prev: Variant = get_meta("__modal_gate_prep")
		if is_instance_valid(prev):
			(prev as Node).queue_free()
		remove_meta("__modal_gate_prep")

	var layer := CanvasLayer.new()
	layer.layer = 60
	add_child(layer)
	set_meta("__modal_gate_prep", layer)
	layer.tree_exited.connect(func():
		if has_meta("__modal_gate_prep") and get_meta("__modal_gate_prep") == layer:
			remove_meta("__modal_gate_prep")
	)

	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(root)
	# 高不透明度全屏遮罩，确保底层主菜单文字 0 透出
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.06, 0.06, 0.86)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var panel := PanelContainer.new()
	var sbx := UIKit.sb(Color(0.052, 0.118, 0.110, 1.0), 24, Color(GateArt.CYAN.r, GateArt.CYAN.g, GateArt.CYAN.b, 0.42), 2, 24)
	sbx.shadow_color = Color(0, 0, 0, 0.56)
	sbx.shadow_size = 18
	sbx.shadow_offset = Vector2(0, 8)
	panel.add_theme_stylebox_override("panel", sbx)
	panel.custom_minimum_size = Vector2(780, 0)
	center.add_child(panel)

	var body := UIKit.vbox(12)
	panel.add_child(body)
	var close_cb := func() -> void:
		if is_instance_valid(layer):
			layer.queue_free()

	var head := UIKit.hbox(10)
	body.add_child(head)
	var title_l := UIKit.title("众生之门 · 入场准备", 25, GateArt.PAPER_WHITE)
	title_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title_l)
	var close_btn: Button = UIKit.button("关闭", UIKit.MUTED, false, 15, 38)
	close_btn.custom_minimum_size = Vector2(78, 38)
	close_btn.pressed.connect(close_cb)
	head.add_child(close_btn)
	body.add_child(UIKit.divider())

	var allowed_heroes: Array[String] = ["xiaohei_human", "wuxian", "luye"]
	var picked_state: Dictionary = {"key": GameState.hero_key}
	if not allowed_heroes.has(String(picked_state["key"])) or not GameState.unlocked_heroes.has(String(picked_state["key"])):
		picked_state["key"] = "xiaohei_human"

	# 顶部核心资源栏：突出门钥与金币
	var res_box := PanelContainer.new()
	res_box.add_theme_stylebox_override("panel", UIKit.sb(Color(0.08, 0.16, 0.15, 1.0), 14, Color(GateArt.GOLD.r, GateArt.GOLD.g, GateArt.GOLD.b, 0.30), 1, 12))
	body.add_child(res_box)
	var status_row: HBoxContainer = UIKit.hbox(14)
	res_box.add_child(status_row)
	var ticket_lbl: Label = UIKit.label("", 18, UIKit.TEAL)
	ticket_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_row.add_child(ticket_lbl)
	var coin_lbl: Label = UIKit.label("", 18, UIKit.GOLD)
	status_row.add_child(coin_lbl)
	var buy_btn: Button = UIKit.button("兑换 1 张（%d 金币）" % GameState.get_gate_ticket_cost(), UIKit.GOLD, false, 15, 42)
	buy_btn.custom_minimum_size = Vector2(210, 42)
	status_row.add_child(buy_btn)

	# 存档进度提示（自动校验存档角色是否已解锁，杜绝冲突矛盾）
	var ckpt_box := PanelContainer.new()
	ckpt_box.add_theme_stylebox_override("panel", UIKit.sb(Color(0.11, 0.15, 0.12, 1.0), 12, Color(GateArt.GOLD.r, GateArt.GOLD.g, GateArt.GOLD.b, 0.42), 1, 10))
	body.add_child(ckpt_box)
	var ckpt_lbl: Label = UIKit.label("", 15, UIKit.GOLD, true)
	ckpt_box.add_child(ckpt_lbl)

	var hero_title: Label = UIKit.label("出战灵使（从头开始时生效）", 15, UIKit.MUTED)
	body.add_child(hero_title)
	var hero_row: HBoxContainer = UIKit.hbox(10)
	body.add_child(hero_row)
	var hero_btns: Dictionary = {}

	var role_hints: Dictionary = {
		"xiaohei_human": "裂空穿影 · 双生灵域",
		"wuxian": "御金剑环 · 万剑归宗",
		"luye": "青影瞬杀 · 青影绝尘",
	}

	var action_row: HBoxContainer = UIKit.hbox(12)
	body.add_child(action_row)
	var continue_btn: Button = UIKit.button("", UIKit.TEAL, true, 17, 56)
	continue_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var enter_btn: Button = UIKit.button("开启众生之门（限时 5:00）", UIKit.ROSE, true, 17, 56)
	enter_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	action_row.add_child(continue_btn)
	action_row.add_child(enter_btn)

	var record_lbl: Label = UIKit.label("", 15, UIKit.MUTED, true)
	record_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(record_lbl)

	var resolved_saved_hero := func() -> String:
		var sh: String = GameState.gate_saved_hero
		if allowed_heroes.has(sh) and GameState.unlocked_heroes.has(sh):
			return sh
		return String(picked_state["key"])

	var refresh_modal := func() -> void:
		ticket_lbl.text = "门钥：%d 张" % GameState.gate_tickets
		coin_lbl.text = "金币：%d" % GameState.coins
		if GameState.gate_best_stage > 0 or GameState.gate_clears > 0:
			record_lbl.text = "最高抵达 第 %d 境 · 最高分 %d · 单局金币上限 %d" % [
				maxi(1, GameState.gate_best_stage),
				GameState.gate_best_score,
				GameState.GATE_MAX_COINS_PER_RUN,
			]
		else:
			record_lbl.text = "四段连击 · 灵反破招 · 过境灵纹三选一（单局金币上限 180）"
		var has_ckpt: bool = GameState.gate_has_continue
		continue_btn.visible = has_ckpt
		ckpt_box.visible = has_ckpt
		if has_ckpt:
			var eff_hero: String = String(resolved_saved_hero.call())
			var saved_meta: Dictionary = GameData.hero(eff_hero)
			var saved_loop: int = GateLevelBuilder.get_loop(GameState.gate_saved_stage)
			var boon_cnt: int = GateBoons.total_picks(GameState.gate_saved_boons)
			var fallback_note: String = "（原存档角色未解锁，已切回 %s）" % String(saved_meta.get("short", "小黑")) if eff_hero != GameState.gate_saved_hero else ""
			ckpt_lbl.text = "存档进度：第 %d 境（第 %d 周目） · 灵使 %s · 灵纹 %d 重%s" % [
				GameState.gate_saved_stage,
				saved_loop,
				String(saved_meta.get("short", eff_hero)),
				boon_cnt,
				fallback_note,
			]
			continue_btn.text = "继续第 %d 境" % GameState.gate_saved_stage
			enter_btn.text = "从头再来（第 1 境）"
		else:
			enter_btn.text = "开启众生之门（限时 5:00）" if GameState.gate_tickets > 0 else "门钥不足，请先兑换"
		for hk in hero_btns.keys():
			var hks: String = String(hk)
			var hb: Button = hero_btns[hks] as Button
			var is_unlk: bool = GameState.unlocked_heroes.has(hks)
			var is_sel: bool = hks == String(picked_state["key"])
			var meta_d: Dictionary = GameData.hero(hks)
			var ac: Color = meta_d.get("accent2", UIKit.TEAL) as Color
			hb.disabled = not is_unlk
			hb.add_theme_stylebox_override("normal", UIKit.sb(
				Color(ac.r, ac.g, ac.b, 0.24 if is_sel else 0.08),
				14,
				Color(ac.r, ac.g, ac.b, 0.95 if is_sel else 0.28),
				2 if is_sel else 1,
				8
			))
			hb.add_theme_stylebox_override("disabled", UIKit.sb(Color(0.08, 0.11, 0.13, 0.92), 14, Color(1, 1, 1, 0.10), 1, 8))
			var short_nm: String = String(meta_d.get("short", hks))
			var sub_txt: String = String(role_hints.get(hks, "")) if is_unlk else "未解锁"
			hb.text = "%s\n%s" % [short_nm, sub_txt]

	for hk in allowed_heroes:
		var hb: Button = UIKit.button("", UIKit.TEAL, false, 15, 72)
		hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var h_copy: String = hk
		hb.pressed.connect(func():
			if GameState.unlocked_heroes.has(h_copy):
				picked_state["key"] = h_copy
				var m_d: Dictionary = GameData.hero(h_copy)
				AudioManager.play_voice(String(m_d.get("voice", "xh")), "select")
				refresh_modal.call()
		)
		hero_row.add_child(hb)
		hero_btns[h_copy] = hb

	buy_btn.pressed.connect(func():
		var res: Dictionary = GameState.buy_gate_ticket()
		if bool(res.get("ok", false)):
			AudioManager.play_sfx("coin_reward")
		else:
			AudioManager.play_sfx("wrong")
		refresh_modal.call()
	)

	continue_btn.pressed.connect(func():
		if GameState.gate_tickets <= 0:
			GameState.toast.emit("请先消耗 %d 金币兑换 1 张门钥" % GameState.get_gate_ticket_cost(), UIKit.GOLD)
			AudioManager.play_sfx("wrong")
			return
		if not GameState.consume_gate_ticket():
			return
		AudioManager.play_sfx("teleport")
		var saved_args: Dictionary = {
			"hero": String(resolved_saved_hero.call()),
			"stage": GameState.gate_saved_stage,
			"boons": GameState.gate_saved_boons.duplicate(),
			"score": GameState.gate_saved_score,
		}
		close_cb.call()
		navigate.emit("gate", saved_args)
	)

	enter_btn.pressed.connect(func():
		if GameState.gate_tickets <= 0:
			GameState.toast.emit("请先消耗 %d 金币兑换 1 张门钥" % GameState.get_gate_ticket_cost(), UIKit.GOLD)
			AudioManager.play_sfx("wrong")
			return
		var chosen: String = String(picked_state["key"])
		if not GameState.consume_gate_ticket():
			return
		GameState.clear_gate_checkpoint()
		AudioManager.play_sfx("teleport")
		close_cb.call()
		navigate.emit("gate", {"hero": chosen, "stage": 1, "boons": {}, "score": 0})
	)

	refresh_modal.call()


func handle_back() -> bool:
	if has_meta("__modal_gate_prep"):
		var l: Variant = get_meta("__modal_gate_prep")
		if is_instance_valid(l):
			(l as Node).queue_free()
		remove_meta("__modal_gate_prep")
		return true
	return false
