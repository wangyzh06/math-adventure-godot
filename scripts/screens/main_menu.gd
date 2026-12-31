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
	var content := UIKit.hbox(36)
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
	var hero_card := UIKit.panel(Color(0.05, 0.085, 0.145, 0.78), 24, Color(1, 1, 1, 0.10), 1, 18)
	hero_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(hero_card)
	var hero_row := UIKit.hbox(14)
	hero_card.add_child(hero_row)
	_hero_stage = Control.new()
	_hero_stage.custom_minimum_size = Vector2(252, 286)
	_hero_stage.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hero_row.add_child(_hero_stage)
	_hero_glow = TextureRect.new()
	_hero_glow.texture = UIKit.dot_tex(UIKit.TEAL)
	_hero_glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hero_glow.stretch_mode = TextureRect.STRETCH_SCALE
	_hero_glow.position = Vector2(-4, 0)
	_hero_glow.size = Vector2(260, 286)
	_hero_glow.pivot_offset = Vector2(130, 143)
	_hero_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hero_stage.add_child(_hero_glow)
	_hero_sprite = HeroAnim.new()
	_hero_sprite.position = Vector2(6, 2)
	_hero_sprite.size = Vector2(240, 282)
	_hero_sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hero_sprite.pivot_offset = Vector2(120, 141)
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

	# 右列：三大模式
	var right := UIKit.vbox(14)
	right.custom_minimum_size = Vector2(470, 0)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_stretch_ratio = 0.95
	content.add_child(right)

	var mode_explore := _mode_card("探", "探险模式", "漫游六界星图 · 33 关逐关解锁", UIKit.TEAL, func(): navigate.emit("map", {"focus": "latest"}))
	right.add_child(mode_explore)
	var mode_battle := _mode_card("战", "闯关模式", "直进最新未通关关卡，数学即战力", UIKit.GOLD, func(): navigate.emit("battle", {"stage": GameState.latest_incomplete_stage()}))
	right.add_child(mode_battle)
	var mode_heixiu := _mode_card("咻", "嘿咻战记", "4×4 无尽口算飞行棋 · 14 秒极限心算", UIKit.BLUE, func(): navigate.emit("heixiu", {}))
	right.add_child(mode_heixiu)

	var small_row := UIKit.hbox(12)
	small_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(small_row)
	small_row.add_child(_mini_card("角", "角色殿堂", "解锁 · 升星 · 装备", UIKit.TEAL, func(): navigate.emit("heroes", {})))
	small_row.add_child(_mini_card("鉴", "万象图鉴", "公式 · 角色 · 首领 · 剧情", UIKit.PURPLE, func(): navigate.emit("codex", {})))
	small_row.add_child(_mini_card("营", "每日营地", "签到 · 任务 · 宝箱", UIKit.GOLD, func(): navigate.emit("more", {})))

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
	# 大卡片改为云朵软边形（无黑边、按强调色微染）
	var tint := Color(
		UIKit.PANEL.r * 0.7 + accent.r * 0.30,
		UIKit.PANEL.g * 0.7 + accent.g * 0.30,
		UIKit.PANEL.b * 0.7 + accent.b * 0.30,
		0.90)
	var s := UIKit.cloud_box(tint, 18)
	s.content_margin_left = 26
	s.content_margin_right = 22
	s.content_margin_top = 16
	s.content_margin_bottom = 16
	p.add_theme_stylebox_override("panel", s)
	p.custom_minimum_size = Vector2(0, 110)
	var row := UIKit.hbox(16)
	p.add_child(row)
	var badge := UIKit.panel(Color(accent.r, accent.g, accent.b, 0.16), 20, Color(accent.r, accent.g, accent.b, 0.5), 1, 0)
	badge.custom_minimum_size = Vector2(72, 72)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(badge)
	var glyph_l := UIKit.label(glyph, 32, accent.lightened(0.2))
	glyph_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	glyph_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.add_child(glyph_l)
	var text_col := UIKit.vbox(2)
	text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(text_col)
	text_col.add_child(UIKit.label(title_text, 27, UIKit.TEXT))
	text_col.add_child(UIKit.label(desc, 15, UIKit.MUTED))
	var arrow := UIKit.label("›", 40, Color(accent.r, accent.g, accent.b, 0.85))
	arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(arrow)
	UIKit.clickable(p, cb, 1.02)
	return p


func _mini_card(glyph: String, title_text: String, desc: String, accent: Color, cb: Callable) -> PanelContainer:
	var p := UIKit.panel(Color(0.045, 0.075, 0.135, 0.80), 20, Color(accent.r, accent.g, accent.b, 0.22), 1, 14)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.custom_minimum_size = Vector2(0, 90)
	var row := UIKit.hbox(10)
	p.add_child(row)
	var badge := UIKit.panel(Color(accent.r, accent.g, accent.b, 0.16), 14, Color(accent.r, accent.g, accent.b, 0.4), 1, 0)
	badge.custom_minimum_size = Vector2(44, 44)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(badge)
	var gl := UIKit.label(glyph, 21, accent.lightened(0.15))
	gl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.add_child(gl)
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
	if _bg != null:
		_bg.position.x = sin(_t * 0.12) * 8.0
