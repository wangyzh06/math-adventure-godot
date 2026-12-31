extends Control
## 角色殿堂：四角色展示、积分解锁、上阵、升级、升星与三槽装备。

signal navigate(target: String, args: Dictionary)

var main: Control
var args: Dictionary = {}
var _view_key := "xiaohei_human"
var _t := 0.0
var _stage: Control
var _sprite: HeroAnim
var _glow: TextureRect
var _name_l: Label
var _title_l: Label
var _skill_l: Label
var _ult_l: Label
var _stats_row: HBoxContainer
var _selector: HBoxContainer
var _action_row: HBoxContainer
var _equip_row: HBoxContainer
var _coins_l: Label
var _gems_l: Label
var _points_l: Label
var _fruits_l: Label
var _shards_l: Label
var _hint_l: Label


func _ready() -> void:
	_view_key = GameState.hero_key
	_build()
	GameState.changed.connect(_rebuild)
	_rebuild()


func _build() -> void:
	UIKit.cover(self, "bg_arena_jade.jpg", 0.80)
	UIKit.overlay_gradient(self, Color(0.02, 0.03, 0.06, 0.9), Color(0.02, 0.03, 0.06, 0.72), true)
	var root := UIKit.margin(40, 20, 40, 18)
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var page := UIKit.vbox(10)
	root.add_child(page)

	var top := UIKit.hbox(12)
	page.add_child(top)
	var back := UIKit.button("‹ 返回", UIKit.MUTED, false, 15, 40)
	back.custom_minimum_size = Vector2(96, 40)
	back.pressed.connect(func(): navigate.emit("menu", {}))
	top.add_child(back)
	var tc := UIKit.vbox(0)
	top.add_child(tc)
	tc.add_child(UIKit.label("角色殿堂", 26, UIKit.TEXT))
	tc.add_child(UIKit.label("解锁 · 上阵 · 升级 · 突破升星 · 三槽法宝", 13, UIKit.MUTED))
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
	var shp := _res_pill("碎片", UIKit.PURPLE)
	top.add_child(shp[0])
	_shards_l = shp[1]

	var body := UIKit.hbox(18)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(body)

	# 左：展示
	var left := UIKit.panel(Color(0.035, 0.06, 0.11, 0.78), 24, Color(1, 1, 1, 0.09), 1, 18)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 1.05
	body.add_child(left)
	var lv := UIKit.vbox(8)
	left.add_child(lv)
	_stage = Control.new()
	_stage.custom_minimum_size = Vector2(0, 250)
	_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stage.clip_contents = true
	lv.add_child(_stage)
	_glow = TextureRect.new()
	_glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_glow.stretch_mode = TextureRect.STRETCH_SCALE
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow.modulate = Color(1, 1, 1, 0.4)
	_stage.add_child(_glow)
	_sprite = HeroAnim.new()
	_sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(_sprite)
	_stage.resized.connect(_layout_stage)
	_name_l = UIKit.title("", 34, UIKit.TEXT)
	lv.add_child(_name_l)
	_title_l = UIKit.label("", 15, UIKit.TEAL)
	lv.add_child(_title_l)
	_skill_l = UIKit.label("", 14, UIKit.MUTED, true)
	lv.add_child(_skill_l)
	_ult_l = UIKit.label("", 14, UIKit.GOLD, true)
	lv.add_child(_ult_l)
	_stats_row = UIKit.hbox(8)
	lv.add_child(_stats_row)
	_hint_l = UIKit.label("", 13, UIKit.MUTED, true)
	lv.add_child(_hint_l)

	# 右：选择与操作
	var right := UIKit.vbox(10)
	right.custom_minimum_size = Vector2(600, 0)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(right)
	_selector = UIKit.hbox(8)
	right.add_child(_selector)
	var action_panel := UIKit.panel(Color(0.035, 0.06, 0.11, 0.82), 20, Color(1, 1, 1, 0.09), 1, 14)
	right.add_child(action_panel)
	var av := UIKit.vbox(10)
	action_panel.add_child(av)
	_action_row = UIKit.hbox(8)
	av.add_child(_action_row)
	av.add_child(UIKit.label("装备加成对所有已上阵角色生效；升星可提升攻击、暴击与生命。", 12, UIKit.MUTED, true))
	var equip_panel := UIKit.panel(Color(0.035, 0.06, 0.11, 0.82), 20, Color(1, 1, 1, 0.09), 1, 14)
	equip_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(equip_panel)
	var ev := UIKit.vbox(8)
	equip_panel.add_child(ev)
	var eh := UIKit.hbox(8)
	ev.add_child(eh)
	var et := UIKit.label("灵宝装备", 18, UIKit.TEXT)
	et.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	eh.add_child(et)
	eh.add_child(UIKit.label("三槽：武器 / 护甲 / 法宝", 12, UIKit.MUTED))
	_equip_row = UIKit.hbox(10)
	_equip_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ev.add_child(_equip_row)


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


func _layout_stage() -> void:
	if _stage == null:
		return
	var sz := _stage.size
	if sz.x < 10.0:
		return
	var h := sz.y * 0.92
	_glow.size = Vector2(h * 1.5, h * 1.5)
	_glow.position = Vector2(sz.x * 0.5 - h * 0.75, sz.y * 0.5 - h * 0.75)
	_sprite.size = Vector2(h * 0.86, h)
	_sprite.position = Vector2(sz.x * 0.5 - h * 0.43, sz.y * 0.5 - h * 0.5)


func _rebuild() -> void:
	if _name_l == null:
		return
	_coins_l.text = str(GameState.coins)
	_gems_l.text = str(GameState.gems)
	_points_l.text = str(GameState.points)
	_fruits_l.text = str(GameState.xp_fruits)
	_shards_l.text = str(GameState.hero_shards)
	var key := _view_key
	if not GameData.HEROES.has(key):
		key = "xiaohei_human"
	var meta: Dictionary = GameData.hero(key)
	var st: Dictionary = GameState.hero_stats(key)
	var accent: Color = meta["accent"]
	var sheet_name := str(meta.get("idle_sheet", ""))
	var sheet_frames := int(meta.get("idle_frames", 1))
	if sheet_name == "" or UIKit.tex(sheet_name) == null:
		sheet_name = str(meta["run"])
		sheet_frames = int(meta.get("run_frames", 8))
	_sprite.set_sheet(UIKit.tex(sheet_name), sheet_frames, true, 9.0)
	_glow.texture = UIKit.dot_tex(accent)
	_name_l.text = str(meta["name"])
	_name_l.label_settings.font_color = UIKit.TEXT
	_title_l.text = "%s · %s" % [meta["title"], meta["element"]]
	_title_l.label_settings.font_color = accent.lightened(0.25)
	_skill_l.text = "技能｜%s\n%s" % [meta["skill"], meta["skill_desc"]]
	_ult_l.text = "奥义｜%s\n%s" % [meta["ult"], meta["ult_desc"]]
	for c in _stats_row.get_children():
		c.queue_free()
	_stats_row.add_child(UIKit.pill("攻击 %d" % st["atk"], UIKit.GOLD, 13))
	_stats_row.add_child(UIKit.pill("暴击 %d%%" % st["crit"], UIKit.ROSE, 13))
	_stats_row.add_child(UIKit.pill("生命 %d" % st["max_hp"], UIKit.GREEN, 13))
	_stats_row.add_child(UIKit.pill("奥义 +%d%%" % st["ult_bonus"], UIKit.BLUE, 13))
	var unlocked := GameState.unlocked_heroes.has(key)
	if unlocked:
		_hint_l.text = "Lv.%d / 30 · %d★ / 5★ · %s" % [st["level"], st["stars"], "当前上阵" if GameState.hero_key == key else "已解锁"]
	else:
		_hint_l.text = "尚未解锁 · 需要 %d 积分兑换" % int(meta["cost"])
	_layout_stage()

	# 选择器
	for c in _selector.get_children():
		c.queue_free()
	for k in GameData.HERO_ORDER:
		var m: Dictionary = GameData.HEROES[k]
		var hs: Dictionary = GameState.hero_stats(k)
		var is_unlocked := GameState.unlocked_heroes.has(k)
		var is_view: bool = k == key
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.custom_minimum_size = Vector2(0, 96)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_override("font", UIKit.font())
		b.add_theme_font_size_override("font_size", UIKit.fs(14))
		if is_unlocked:
			b.text = "%s\nLv.%d · %d★" % [m["short"], hs["level"], hs["stars"]]
		else:
			b.text = "%s\n%d 积分" % [m["short"], int(m["cost"])]
		var ac: Color = m["accent"]
		b.add_theme_stylebox_override("normal", UIKit.sb(Color(ac.r, ac.g, ac.b, 0.22 if is_view else 0.06), 14, Color(ac.r, ac.g, ac.b, 0.95 if is_view else 0.25), 2 if is_view else 1, 6))
		b.add_theme_stylebox_override("hover", UIKit.sb(Color(ac.r, ac.g, ac.b, 0.22), 14, Color(ac.r, ac.g, ac.b, 0.8), 1, 6))
		b.add_theme_stylebox_override("pressed", UIKit.sb(Color(ac.r, ac.g, ac.b, 0.3), 14, ac, 1, 6))
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		b.add_theme_color_override("font_color", Color(1, 1, 1) if is_view else (Color(0.88, 0.93, 1.0) if is_unlocked else Color(0.62, 0.68, 0.78)))
		b.add_theme_color_override("font_hover_color", Color(1, 1, 1))
		b.pressed.connect(func():
			_view_key = k
			AudioManager.play_sfx("click")
			_rebuild()
		)
		_selector.add_child(b)

	# 操作按钮
	for c in _action_row.get_children():
		c.queue_free()
	if not unlocked:
		var ub := UIKit.button("解锁 · %d 积分" % int(meta["cost"]), UIKit.GOLD, true, 17, 54)
		ub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ub.pressed.connect(func():
			if GameState.unlock_hero(key):
				AudioManager.play_sfx("victory")
				AudioManager.play_voice(str(meta["voice"]), "select")
				_view_key = key
		)
		_action_row.add_child(ub)
		var price_l := UIKit.label("当前积分：%d" % GameState.points, 14, UIKit.MUTED)
		price_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_action_row.add_child(price_l)
	else:
		if GameState.hero_key == key:
			var on_btn := UIKit.button("当前上阵", UIKit.TEAL, false, 15, 52)
			on_btn.disabled = true
			on_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_action_row.add_child(on_btn)
		else:
			var sel_btn := UIKit.button("上阵", UIKit.TEAL, true, 15, 52)
			sel_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			sel_btn.pressed.connect(func():
				if GameState.select_hero(key):
					AudioManager.play_sfx("click")
					AudioManager.play_voice(str(meta["voice"]), "select")
			)
			_action_row.add_child(sel_btn)
		var lv_cost := GameState.hero_level_cost(key)
		var lv_btn := UIKit.button("升级 · %d 金币+1灵果" % lv_cost, UIKit.GOLD, false, 13, 52)
		lv_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lv_btn.pressed.connect(func():
			if GameState.level_up_hero(key):
				AudioManager.play_sfx("star_pop")
		)
		_action_row.add_child(lv_btn)
		var star_cost := GameState.hero_star_cost(key)
		var st_btn := UIKit.button("升星 · %d 碎片+%d 金币" % [star_cost, 100 * int(st["stars"])], UIKit.PURPLE, false, 13, 52)
		st_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		st_btn.disabled = int(st["stars"]) >= GameState.MAX_STARS
		st_btn.pressed.connect(func():
			if GameState.star_up_hero(key):
				AudioManager.play_sfx("victory")
		)
		_action_row.add_child(st_btn)

	# 装备
	for c in _equip_row.get_children():
		c.queue_free()
	for slot in GameData.GEAR_SLOTS:
		var gid := str(GameState.equipped_gear.get(slot, ""))
		var g: Dictionary = GameData.GEAR.get(gid, {})
		var slot_name: String = GameData.GEAR_SLOT_NAMES[slot]
		var p := UIKit.panel(Color(0.045, 0.075, 0.13, 0.88), 16, Color(1, 1, 1, 0.08), 1, 12)
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var pv := UIKit.vbox(4)
		p.add_child(pv)
		pv.add_child(UIKit.label(slot_name, 12, UIKit.MUTED))
		if g.is_empty():
			var none_l := UIKit.label("（空）", 17, Color(0.55, 0.62, 0.72))
			none_l.size_flags_vertical = Control.SIZE_EXPAND_FILL
			pv.add_child(none_l)
			var b0 := UIKit.button("装备", UIKit.TEAL, false, 13, 32)
			b0.pressed.connect(func(): _open_gear_picker(slot))
			pv.add_child(b0)
		else:
			var rc: Color = GameData.RARITY_COLORS.get(str(g["rarity"]), UIKit.TEAL)
			var gn := UIKit.label(str(g["name"]), 17, rc.lightened(0.2), true)
			gn.size_flags_vertical = Control.SIZE_EXPAND_FILL
			pv.add_child(gn)
			pv.add_child(UIKit.label(_gear_stat_text(g), 12, UIKit.MUTED, true))
			var b := UIKit.button("更换", UIKit.TEAL, false, 13, 32)
			b.pressed.connect(func(): _open_gear_picker(slot))
			pv.add_child(b)
		UIKit.clickable(p, func(): _open_gear_picker(slot), 1.01)
		_equip_row.add_child(p)


func _gear_stat_text(g: Dictionary) -> String:
	var parts: Array = []
	if int(g.get("atk", 0)) > 0:
		parts.append("攻+%d" % int(g["atk"]))
	if int(g.get("crit", 0)) > 0:
		parts.append("暴+%d%%" % int(g["crit"]))
	if int(g.get("hp", 0)) > 0:
		parts.append("命+%d" % int(g["hp"]))
	if int(g.get("ult", 0)) > 0:
		parts.append("奥+%d%%" % int(g["ult"]))
	return " · ".join(parts)


func _open_gear_picker(slot: String) -> void:
	var slot_name: String = GameData.GEAR_SLOT_NAMES[slot]
	var shell := UIKit.modal_shell(self, "选择%s" % slot_name, 640)
	var body: VBoxContainer = shell["body"]
	var equipped := str(GameState.equipped_gear.get(slot, ""))
	var any := false
	for gid in GameState.owned_gear:
		var g: Dictionary = GameData.GEAR.get(gid, {})
		if g.is_empty() or str(g["slot"]) != slot:
			continue
		any = true
		var row := UIKit.hbox(10)
		body.add_child(row)
		var rc: Color = GameData.RARITY_COLORS.get(str(g["rarity"]), UIKit.TEAL)
		var badge := UIKit.panel(Color(rc.r, rc.g, rc.b, 0.18), 12, Color(rc.r, rc.g, rc.b, 0.5), 1, 0)
		badge.custom_minimum_size = Vector2(44, 44)
		row.add_child(badge)
		var gl := UIKit.label(str(g["glyph"]), 20, rc.lightened(0.2))
		gl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		gl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		badge.add_child(gl)
		var col := UIKit.vbox(0)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(col)
		col.add_child(UIKit.label("%s · %s" % [g["name"], GameData.RARITY_NAMES.get(g["rarity"], "")], 16, UIKit.TEXT))
		col.add_child(UIKit.label(_gear_stat_text(g), 13, UIKit.MUTED))
		var btn := UIKit.button("已装备" if gid == equipped else "装备", UIKit.TEAL, gid != equipped, 14, 38)
		btn.custom_minimum_size = Vector2(96, 38)
		btn.disabled = gid == equipped
		btn.pressed.connect(func():
			GameState.equip_gear(slot, gid)
			AudioManager.play_sfx("click")
			shell["close"].call()
		)
		row.add_child(btn)
	if not any:
		body.add_child(UIKit.label("还没有该槽位的装备。可以在「每日营地 → 宝箱」中开启宝箱获取。", 16, UIKit.MUTED, true))
	if equipped != "":
		var off := UIKit.button("卸下当前装备", UIKit.ROSE, false, 14, 40)
		off.pressed.connect(func():
			GameState.equip_gear(slot, "")
			shell["close"].call()
		)
		body.add_child(off)


func _process(delta: float) -> void:
	_t += delta
	if _sprite != null:
		_sprite.position.y = (_stage.size.y - _sprite.size.y) * 0.5 + sin(_t * 2.0) * 3.0
	if _glow != null:
		_glow.modulate.a = 0.36 + 0.12 * sin(_t * 2.2)
