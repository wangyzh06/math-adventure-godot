extends Control
## 万象图鉴：公式（免费）/ 角色 15 / 首领 3 / 剧情 12，金币解锁并查看详情。

signal navigate(target: String, args: Dictionary)

var main: Control
var args: Dictionary = {}
var _tab := "formula"
var _tab_buttons: Dictionary = {}
var _content: GridContainer
var _scroll: ScrollContainer
var _coins_label: Label
var _gems_label: Label
var _points_label: Label
var _count_label: Label


func _ready() -> void:
	if args.has("tab"):
		_tab = str(args["tab"])
	_build()
	GameState.changed.connect(_refresh_currency)
	_switch_tab(_tab)


func _build() -> void:
	UIKit.cover(self, "bg_camp_sanctuary.jpg", 0.78)
	UIKit.overlay_gradient(self, Color(0.02, 0.03, 0.06, 0.88), Color(0.02, 0.03, 0.06, 0.72), true)
	var root := UIKit.margin(40, 22, 40, 20)
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var page := UIKit.vbox(12)
	root.add_child(page)

	var top := UIKit.hbox(12)
	page.add_child(top)
	var back := UIKit.button("‹ 返回", UIKit.MUTED, false, 15, 40)
	back.custom_minimum_size = Vector2(96, 40)
	back.pressed.connect(func(): navigate.emit("menu", {}))
	top.add_child(back)
	var title_col := UIKit.vbox(0)
	top.add_child(title_col)
	title_col.add_child(UIKit.label("万象图鉴", 26, UIKit.TEXT))
	title_col.add_child(UIKit.label("公式 · 角色 · 妖灵 · 剧情", 13, UIKit.MUTED))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)
	var cp := _cur_pill("金币", UIKit.GOLD)
	top.add_child(cp[0])
	_coins_label = cp[1]
	var gp := _cur_pill("灵晶", UIKit.BLUE)
	top.add_child(gp[0])
	_gems_label = gp[1]
	var pp := _cur_pill("积分", UIKit.TEAL)
	top.add_child(pp[0])
	_points_label = pp[1]

	var tabs := UIKit.hbox(10)
	page.add_child(tabs)
	for t in [["formula", "公式"], ["character", "角色"], ["boss", "妖灵 / 首领"], ["story", "剧情"]]:
		var b := UIKit.button(t[1], UIKit.TEAL, false, 17, 44)
		b.custom_minimum_size = Vector2(130, 44)
		b.pressed.connect(func(): _switch_tab(t[0]))
		tabs.add_child(b)
		_tab_buttons[t[0]] = b
	_count_label = UIKit.label("", 14, UIKit.MUTED)
	_count_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_count_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tabs.add_child(_count_label)

	var content_panel := UIKit.panel(Color(0.03, 0.055, 0.10, 0.62), 22, Color(1, 1, 1, 0.07), 1, 14)
	content_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(content_panel)
	_scroll = UIKit.scroll_view()
	content_panel.add_child(_scroll)
	_content = GridContainer.new()
	_content.columns = 4
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("h_separation", 14)
	_content.add_theme_constant_override("v_separation", 14)
	_scroll.add_child(_content)
	_refresh_currency()


func _cur_pill(caption: String, color: Color) -> Array:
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


func _refresh_currency() -> void:
	if _coins_label == null:
		return
	_coins_label.text = str(GameState.coins)
	_gems_label.text = str(GameState.gems)
	_points_label.text = str(GameState.points)


func _switch_tab(tab: String) -> void:
	_tab = tab
	for k in _tab_buttons:
		var b: Button = _tab_buttons[k]
		var active: bool = k == tab
		b.add_theme_stylebox_override("normal", UIKit.sb(Color(UIKit.TEAL.r, UIKit.TEAL.g, UIKit.TEAL.b, 0.22 if active else 0.06), 14, Color(UIKit.TEAL.r, UIKit.TEAL.g, UIKit.TEAL.b, 0.9 if active else 0.25), 2 if active else 1, 10))
		b.add_theme_color_override("font_color", Color(1, 1, 1) if active else Color(0.78, 0.86, 0.94))
	_rebuild_content()


func _rebuild_content() -> void:
	for c in _content.get_children():
		c.queue_free()
	match _tab:
		"formula":
			_content.columns = 4
			_count_label.text = "共 %d 条公式 · 全部免费" % GameData.FORMULAS.size()
			for f in GameData.FORMULAS:
				_content.add_child(_formula_card(f))
		"character":
			_content.columns = 5
			var unlocked := 0
			for c in GameData.CODEX_CHARACTERS:
				if GameState.unlocked_codex.has(c["id"]):
					unlocked += 1
			_count_label.text = "已解锁 %d/%d · 金币解锁" % [unlocked, GameData.CODEX_CHARACTERS.size()]
			for c in GameData.CODEX_CHARACTERS:
				_content.add_child(_character_card(c))
		"boss":
			_content.columns = 4
			var bosses: Array = GameData.all_codex_bosses()
			var unlocked2: int = 0
			for b in bosses:
				var bd: Dictionary = b as Dictionary
				if GameState.unlocked_codex.has(str(bd.get("id", ""))):
					unlocked2 += 1
			_count_label.text = "已解锁 %d/%d · 遭遇解锁或金币解锁" % [unlocked2, bosses.size()]
			for b in bosses:
				_content.add_child(_boss_card(b as Dictionary))
		"story":
			_content.columns = 4
			var unlocked3 := 0
			for s in GameData.CODEX_STORIES:
				if GameState.unlocked_codex.has(s["id"]):
					unlocked3 += 1
			_count_label.text = "已解锁 %d/%d · 金币解锁" % [unlocked3, GameData.CODEX_STORIES.size()]
			for s in GameData.CODEX_STORIES:
				_content.add_child(_story_card(s))


func _formula_card(f: Dictionary) -> PanelContainer:
	var p := UIKit.panel(Color(0.045, 0.075, 0.13, 0.85), 18, Color(f["color"].r, f["color"].g, f["color"].b, 0.35), 1, 14)
	p.custom_minimum_size = Vector2(0, 210)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := UIKit.vbox(6)
	p.add_child(v)
	v.add_child(UIKit.pill(str(f["world"]), f["color"], 12))
	v.add_child(UIKit.label(str(f["title"]), 18, UIKit.TEXT, true))
	var formula := UIKit.label(str(f["formula"]), 15, f["color"].lightened(0.25), true)
	formula.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(formula)
	v.add_child(UIKit.divider())
	v.add_child(UIKit.label(str(f["tip"]), 12, UIKit.MUTED, true))
	return p


func _character_card(c: Dictionary) -> PanelContainer:
	var unlocked := GameState.unlocked_codex.has(c["id"])
	var color: Color = c["color"]
	var p := UIKit.panel(Color(0.045, 0.075, 0.13, 0.86), 18, Color(color.r, color.g, color.b, 0.35 if unlocked else 0.15), 1, 12)
	p.custom_minimum_size = Vector2(0, 312)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := UIKit.vbox(5)
	p.add_child(v)
	# 立绘 / 字徽
	var portrait_holder := Control.new()
	portrait_holder.custom_minimum_size = Vector2(0, 136)
	v.add_child(portrait_holder)
	var badge: PanelContainer = null
	var glow := TextureRect.new()
	glow.texture = UIKit.dot_tex(color)
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.stretch_mode = TextureRect.STRETCH_SCALE
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait_holder.add_child(glow)
	glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	glow.modulate = Color(1, 1, 1, 0.32 if unlocked else 0.14)
	var card_art := GameData.codex_art(str(c["id"]))
	if card_art == "":
		card_art = str(c.get("asset", ""))
	if card_art != "":
		var tr := TextureRect.new()
		tr.texture = UIKit.tex(card_art)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tr.modulate = Color(1, 1, 1, 1.0) if unlocked else Color(0.55, 0.58, 0.66, 0.75)
		portrait_holder.add_child(tr)
		tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		if not unlocked:
			var lock_l := UIKit.label("未解锁", 13, Color(1, 1, 1, 0.85))
			lock_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lock_l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
			lock_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			portrait_holder.add_child(lock_l)
			lock_l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			lock_l.offset_bottom = -6
	else:
		badge = UIKit.panel(Color(color.r, color.g, color.b, 0.18), 999, Color(color.r, color.g, color.b, 0.65), 2, 0)
		badge.custom_minimum_size = Vector2(88, 88)
		badge.size = Vector2(88, 88)
		badge.position = Vector2(90, 12)
		portrait_holder.add_child(badge)
		var gl := UIKit.label(str(c["glyph"]), 38, color.lightened(0.25))
		gl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		gl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		badge.add_child(gl)
	portrait_holder.resized.connect(func():
		if badge != null and is_instance_valid(badge):
			badge.position = Vector2((portrait_holder.size.x - 88.0) * 0.5, 20)
	)
	v.add_child(UIKit.label(str(c["name"]), 17, UIKit.TEXT, true))
	v.add_child(UIKit.label(str(c["tag"]), 11, UIKit.MUTED))
	var ability := UIKit.label(str(c["ability"]), 12, color.lightened(0.2), true)
	ability.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(ability)
	if unlocked:
		var b := UIKit.button("查看档案", color, false, 13, 34)
		b.pressed.connect(func(): _show_character(c))
		v.add_child(b)
	else:
		var b2 := UIKit.button("解锁 · %d 金币" % int(c["cost"]), UIKit.GOLD, false, 13, 34)
		b2.pressed.connect(func(): _unlock(c["id"], int(c["cost"])))
		v.add_child(b2)
	return p


func _boss_card(b: Dictionary) -> PanelContainer:
	var bid: String = str(b.get("id", ""))
	var unlocked: bool = GameState.unlocked_codex.has(bid)
	var color: Color = b.get("color", UIKit.TEAL)
	var tint: Color = b.get("tint", Color(1, 1, 1, 1))
	var p := UIKit.panel(Color(0.045, 0.075, 0.13, 0.88), 18, Color(color.r, color.g, color.b, 0.42 if unlocked else 0.16), 1, 14)
	p.custom_minimum_size = Vector2(0, 312)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := UIKit.vbox(5)
	p.add_child(v)
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(0, 144)
	v.add_child(holder)
	var glow := TextureRect.new()
	glow.texture = UIKit.dot_tex(color)
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.stretch_mode = TextureRect.STRETCH_SCALE
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.modulate = Color(1, 1, 1, 0.34 if unlocked else 0.12)
	holder.add_child(glow)
	glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var img := TextureRect.new()
	img.texture = UIKit.tex(str(b.get("asset", "")))
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if unlocked:
		img.modulate = Color(tint.r, tint.g, tint.b, 1.0)
	else:
		img.modulate = Color(tint.r * 0.45, tint.g * 0.45, tint.b * 0.45, 0.55)
	holder.add_child(img)
	img.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.add_child(UIKit.pill(str(b.get("faction", "")), color, 12))
	v.add_child(UIKit.label(str(b.get("name", "")), 18, UIKit.TEXT, true))
	v.add_child(UIKit.label("%s · %s" % [str(b.get("tag", "")), str(b.get("ability", ""))], 12, color.lightened(0.2), true))
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sp)
	if unlocked:
		var btn := UIKit.button("查看档案", color, false, 14, 36)
		btn.pressed.connect(func(): _show_boss(b))
		v.add_child(btn)
	else:
		var cost: int = int(b.get("cost", 80))
		var btn2 := UIKit.button("解锁 · %d 金币" % cost, UIKit.GOLD, false, 14, 36)
		btn2.pressed.connect(func(): _unlock(bid, cost))
		v.add_child(btn2)
	return p


func _story_card(s: Dictionary) -> PanelContainer:
	var unlocked := GameState.unlocked_codex.has(s["id"])
	var color: Color = s["color"]
	var p := UIKit.panel(Color(0.045, 0.075, 0.13, 0.86), 18, Color(color.r, color.g, color.b, 0.35 if unlocked else 0.15), 1, 14)
	p.custom_minimum_size = Vector2(0, 230)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := UIKit.vbox(5)
	p.add_child(v)
	var head := UIKit.hbox(8)
	v.add_child(head)
	var badge := UIKit.panel(Color(color.r, color.g, color.b, 0.18), 12, Color(color.r, color.g, color.b, 0.5), 1, 0)
	badge.custom_minimum_size = Vector2(44, 44)
	head.add_child(badge)
	var gl := UIKit.label(str(s["glyph"]), 21, color.lightened(0.25))
	gl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.add_child(gl)
	var hc := UIKit.vbox(0)
	hc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(hc)
	hc.add_child(UIKit.label("%s · %s" % [s["series"], s["chapter"]], 12, color.lightened(0.2)))
	hc.add_child(UIKit.label(str(s["title"]), 17, UIKit.TEXT, true))
	var summary := UIKit.label(str(s["summary"]), 12, UIKit.MUTED, true)
	summary.size_flags_vertical = Control.SIZE_EXPAND_FILL
	summary.max_lines_visible = 4
	v.add_child(summary)
	if unlocked:
		var btn := UIKit.button("阅读篇章", color, false, 14, 34)
		btn.pressed.connect(func(): _show_story(s))
		v.add_child(btn)
	else:
		var btn2 := UIKit.button("解锁 · %d 金币" % int(s["cost"]), UIKit.GOLD, false, 14, 34)
		btn2.pressed.connect(func(): _unlock(s["id"], int(s["cost"])))
		v.add_child(btn2)
	return p


func _unlock(id: String, cost: int) -> void:
	if GameState.unlock_codex(id, cost):
		AudioManager.play_sfx("coin_reward")
		_rebuild_content()


func _show_character(c: Dictionary) -> void:
	var shell := UIKit.modal_shell(self, str(c["name"]), 820, 0.72, "codex_detail")
	var body: VBoxContainer = shell["body"]
	var color: Color = c["color"]
	# 大图立绘（左）+ 档案文字（右）
	var row := UIKit.hbox(16)
	body.add_child(row)
	var art_col := UIKit.vbox(8)
	art_col.custom_minimum_size = Vector2(300, 0)
	row.add_child(art_col)
	var art := TextureRect.new()
	var main_art := GameData.codex_art(str(c["id"]))
	if main_art == "":
		main_art = str(c.get("asset", ""))
	art.texture = UIKit.tex(main_art) if main_art != "" else null
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.custom_minimum_size = Vector2(300, 320)
	art_col.add_child(art)
	# 立绘相册：有 gallery 的角色可切换主图
	var gallery: Array = c.get("gallery", [])
	if not gallery.is_empty():
		var thumbs := UIKit.hbox(6)
		art_col.add_child(thumbs)
		for g in gallery:
			var gt := UIKit.tex(str(g))
			if gt == null:
				continue
			var btn := TextureButton.new()
			btn.texture_normal = gt
			btn.ignore_texture_size = true
			btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
			btn.custom_minimum_size = Vector2(52, 52)
			btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			thumbs.add_child(btn)
			btn.pressed.connect(func():
				art.texture = gt
				AudioManager.play_sfx("click", 1.05, -4.0)
			)
	var ult_path := str(c.get("ult_art", ""))
	if ult_path != "" and UIKit.tex(ult_path) != null:
		var ult_art := TextureRect.new()
		ult_art.texture = UIKit.tex(ult_path)
		ult_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ult_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		ult_art.custom_minimum_size = Vector2(300, 128)
		ult_art.clip_contents = true
		art_col.add_child(ult_art)
		art_col.add_child(UIKit.label("奥义立绘", 13, color.lightened(0.2)))
	var info := UIKit.vbox(10)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	var head := UIKit.hbox(10)
	info.add_child(head)
	head.add_child(UIKit.pill(str(c["tag"]), color, 13))
	head.add_child(UIKit.pill(str(c["ability"]), UIKit.TEAL, 13))
	info.add_child(UIKit.label(str(c["faction"]), 15, UIKit.MUTED))
	info.add_child(UIKit.label(str(c["desc"]), 17, UIKit.TEXT, true))
	var quote := UIKit.label("「%s」" % str(c["quote"]), 18, color.lightened(0.25), true)
	info.add_child(quote)


func _show_boss(b: Dictionary) -> void:
	var shell := UIKit.modal_shell(self, str(b.get("name", "")), 760, 0.72, "codex_detail")
	var body: VBoxContainer = shell["body"]
	var color: Color = b.get("color", UIKit.TEAL)
	var tint: Color = b.get("tint", Color(1, 1, 1, 1))
	var row := UIKit.hbox(18)
	body.add_child(row)
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(240, 240)
	row.add_child(holder)
	var glow := TextureRect.new()
	glow.texture = UIKit.dot_tex(color)
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.stretch_mode = TextureRect.STRETCH_SCALE
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.modulate = Color(1, 1, 1, 0.42)
	holder.add_child(glow)
	glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var art := TextureRect.new()
	art.texture = UIKit.tex(str(b.get("asset", "")))
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.modulate = Color(tint.r, tint.g, tint.b, 1.0)
	holder.add_child(art)
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var info := UIKit.vbox(10)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	var head := UIKit.hbox(10)
	info.add_child(head)
	head.add_child(UIKit.pill(str(b.get("tag", "")), color, 13))
	head.add_child(UIKit.pill(str(b.get("ability", "")), UIKit.TEAL, 13))
	info.add_child(UIKit.label("镇守界别：%s" % str(b.get("faction", "")), 15, UIKit.MUTED))
	info.add_child(UIKit.label(str(b.get("desc", "")), 17, UIKit.TEXT, true))
	info.add_child(UIKit.label("「%s」" % str(b.get("quote", "")), 18, color.lightened(0.25), true))


func _show_story(s: Dictionary) -> void:
	var shell := UIKit.modal_shell(self, "%s · %s" % [s["series"], s["title"]], 760, 0.72, "codex_detail")
	var body: VBoxContainer = shell["body"]
	var color: Color = s["color"]
	body.add_child(UIKit.pill("%s · %s" % [s["series"], s["chapter"]], color, 13))
	body.add_child(UIKit.label(str(s["summary"]), 18, UIKit.TEXT, true))
	body.add_child(UIKit.label("高光：%s" % str(s["highlight"]), 16, color.lightened(0.25), true))
