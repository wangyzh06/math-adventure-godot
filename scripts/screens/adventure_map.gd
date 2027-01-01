extends Control
## 星图：六界页签 + 蜿蜒关卡路径 + 关卡详情 + 星图宝箱。

signal navigate(target: String, args: Dictionary)

class MapPath:
	extends Control
	var pts: Array = []
	var tint: Color = Color(0.4, 0.92, 0.84, 0.5)

	func _draw() -> void:
		if pts.size() < 2:
			return
		var arr := PackedVector2Array(pts)
		draw_polyline(arr, Color(tint.r, tint.g, tint.b, 0.10), 14.0, true)
		draw_polyline(arr, Color(tint.r, tint.g, tint.b, 0.42), 3.0, true)

var main: Control
var args: Dictionary = {}
var _t := 0.0
var _selected_world := "数字王国"
var _selected_stage := 0
var _world_buttons: Dictionary = {}
var _area: Control
var _path: MapPath
var _node_buttons: Array = []
var _pulse_node: Button = null
var _area_bg: TextureRect
var _monster_img: TextureRect
var _monster_glow: TextureRect
var _monster_base_y := 0.0
var _world_title: Label
var _world_desc: Label
var _world_badge: Label
var _info_index: Label
var _info_title: Label
var _info_stars: Label
var _info_meta: Label
var _info_best: Label
var _start_btn: Button
var _milestone_box: VBoxContainer
var _world_stars_label: Label
var _coins_label: Label
var _gems_label: Label
var _points_label: Label


func _ready() -> void:
	var focus := str(args.get("focus", "latest"))
	var focus_idx := GameState.latest_unlocked_stage()
	if args.has("stage"):
		focus_idx = int(args["stage"])
	_selected_stage = focus_idx
	_selected_world = str(GameState.stages[focus_idx]["world"])
	if args.has("world") and GameData.WORLD_ORDER.has(str(args["world"])):
		_selected_world = str(args["world"])
	_build()
	GameState.changed.connect(_refresh)
	_select_world(_selected_world, true)
	_select_stage(focus_idx)
	call_deferred("_layout_nodes")


func _build() -> void:
	UIKit.cover(self, "bg_arena_sky.jpg", 0.72)
	UIKit.overlay_gradient(self, Color(0.02, 0.035, 0.06, 0.86), Color(0.02, 0.035, 0.06, 0.35), true)

	var root := UIKit.margin(40, 22, 40, 22)
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var page := UIKit.vbox(12)
	root.add_child(page)

	# 顶栏
	var top := UIKit.hbox(14)
	page.add_child(top)
	var back := UIKit.button("‹ 返回大厅", UIKit.MUTED, false, 15, 40)
	back.custom_minimum_size = Vector2(118, 40)
	back.pressed.connect(func(): navigate.emit("menu", {}))
	top.add_child(back)
	var ttl := UIKit.label("星图 · 六界探险", 26, UIKit.TEXT)
	ttl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(ttl)
	var cp := _cur_pill("金币", UIKit.GOLD)
	top.add_child(cp[0])
	_coins_label = cp[1]
	var gp := _cur_pill("灵晶", UIKit.BLUE)
	top.add_child(gp[0])
	_gems_label = gp[1]
	var pp := _cur_pill("积分", UIKit.TEAL)
	top.add_child(pp[0])
	_points_label = pp[1]

	# 世界页签
	var tabs := UIKit.hbox(8)
	page.add_child(tabs)
	for w in GameData.WORLD_ORDER:
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.custom_minimum_size = Vector2(0, 64)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_override("font", UIKit.font())
		b.add_theme_font_size_override("font_size", UIKit.fs(15))
		b.pressed.connect(func(): _select_world(w))
		tabs.add_child(b)
		_world_buttons[w] = b

	# 主体
	var body := UIKit.hbox(16)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(body)

	# 左：世界舞台 + 路径
	var left_panel := UIKit.panel(Color(0.035, 0.06, 0.11, 0.72), 24, Color(1, 1, 1, 0.08), 1, 0)
	left_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(left_panel)
	_area = Control.new()
	_area.clip_contents = true
	left_panel.add_child(_area)
	_area.resized.connect(_layout_nodes)

	_area_bg = TextureRect.new()
	_area_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_area_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_area_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_area.add_child(_area_bg)
	_area_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var grad := UIKit.gradient(Color(0.02, 0.035, 0.065, 0.88), Color(0.02, 0.035, 0.065, 0.15), true)
	_area.add_child(grad)
	grad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var grad2 := UIKit.gradient(Color(0.02, 0.035, 0.065, 0.05), Color(0.02, 0.035, 0.065, 0.78), true)
	_area.add_child(grad2)
	grad2.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_monster_glow = TextureRect.new()
	_monster_glow.texture = UIKit.dot_tex(UIKit.TEAL)
	_monster_glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_monster_glow.stretch_mode = TextureRect.STRETCH_SCALE
	_monster_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_area.add_child(_monster_glow)
	_monster_img = TextureRect.new()
	_monster_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_monster_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_monster_img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_monster_img.modulate = Color(1, 1, 1, 0.74)
	_area.add_child(_monster_img)

	_world_title = UIKit.title("", 34, UIKit.TEAL)
	_area.add_child(_world_title)
	_world_title.position = Vector2(26, 20)
	_world_badge = UIKit.label("", 14, UIKit.MUTED)
	_area.add_child(_world_badge)
	_world_badge.position = Vector2(28, 64)
	_world_desc = UIKit.label("", 14, Color(0.78, 0.86, 0.95), true)
	_world_desc.size = Vector2(440, 66)
	_area.add_child(_world_desc)
	_world_desc.position = Vector2(28, 88)

	_path = MapPath.new()
	_path.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_area.add_child(_path)
	_path.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# 右：关卡详情
	var right := UIKit.panel(Color(0.04, 0.068, 0.12, 0.88), 24, Color(1, 1, 1, 0.10), 1, 20)
	right.custom_minimum_size = Vector2(360, 0)
	body.add_child(right)
	var rv := UIKit.vbox(6)
	right.add_child(rv)
	_info_index = UIKit.label("第 1 关 · 初阵", 18, UIKit.TEAL)
	rv.add_child(_info_index)
	_info_title = UIKit.label("", 22, UIKit.TEXT, true)
	_info_title.custom_minimum_size = Vector2(0, 58)
	rv.add_child(_info_title)
	_info_stars = UIKit.label("☆☆☆", 28, UIKit.GOLD)
	rv.add_child(_info_stars)
	_info_meta = UIKit.label("本关 12 题", 14, UIKit.MUTED)
	rv.add_child(_info_meta)
	_info_best = UIKit.label("历史最佳：尚未通关", 14, UIKit.MUTED)
	rv.add_child(_info_best)
	_start_btn = UIKit.button("开始挑战", UIKit.TEAL, true, 19, 56)
	_start_btn.pressed.connect(_on_start)
	rv.add_child(_start_btn)
	rv.add_child(UIKit.divider())
	var chest_head := UIKit.hbox(8)
	rv.add_child(chest_head)
	var chest_title := UIKit.label("星图宝箱", 17, UIKit.TEXT)
	chest_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chest_head.add_child(chest_title)
	_world_stars_label = UIKit.label("★ 0/27", 14, UIKit.GOLD)
	chest_head.add_child(_world_stars_label)
	_milestone_box = UIKit.vbox(8)
	rv.add_child(_milestone_box)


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


func _refresh() -> void:
	_coins_label.text = str(GameState.coins)
	_gems_label.text = str(GameState.gems)
	_points_label.text = str(GameState.points)
	for w in GameData.WORLD_ORDER:
		var b: Button = _world_buttons[w]
		var total := 0
		for idx in GameState.world_stages(w):
			total += 3
		b.text = "%s\n★ %d/%d" % [w, GameState.world_stars(w), total]
		var accent: Color = GameData.world_color(w)
		var selected: bool = w == _selected_world
		b.add_theme_stylebox_override("normal", UIKit.sb(Color(accent.r, accent.g, accent.b, 0.24 if selected else 0.06), 14, Color(accent.r, accent.g, accent.b, 0.9 if selected else 0.25), 1 if not selected else 2, 6))
		b.add_theme_stylebox_override("hover", UIKit.sb(Color(accent.r, accent.g, accent.b, 0.22), 14, Color(accent.r, accent.g, accent.b, 0.8), 1, 6))
		b.add_theme_stylebox_override("pressed", UIKit.sb(Color(accent.r, accent.g, accent.b, 0.3), 14, accent, 1, 6))
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		b.add_theme_color_override("font_color", Color(0.95, 0.98, 1.0) if selected else Color(0.78, 0.85, 0.94))
		b.add_theme_color_override("font_hover_color", Color(1, 1, 1))
	_refresh_world_panel()
	_refresh_stage_panel()


func _select_world(world: String, silent: bool = false) -> void:
	_selected_world = world
	var accent: Color = GameData.world_color(world)
	_area_bg.texture = UIKit.tex(GameData.WORLD_BG.get(world, "bg_arena_jade.jpg"))
	var mon: Dictionary = GameData.monster_for_world(world)
	_monster_img.texture = UIKit.tex(mon["asset"])
	_monster_glow.texture = UIKit.dot_tex(mon["glow"])
	_world_title.text = world
	_world_title.label_settings.font_color = accent.lightened(0.15)
	_world_badge.text = "%s · %s" % [mon["name"], mon["title"]]
	_world_desc.text = GameData.WORLD_DESC.get(world, "")
	_path.tint = accent
	# 选中该世界最新的已解锁关卡，否则第一关
	var w_stages: Array = GameState.world_stages(world)
	var pick := int(w_stages[0]) if not w_stages.is_empty() else 0
	for idx in w_stages:
		if GameState.is_stage_unlocked(int(idx)):
			pick = int(idx)
	if not silent:
		_selected_stage = pick
	_refresh()
	_rebuild_nodes()
	_refresh_stage_panel()


func _rebuild_nodes() -> void:
	for b in _node_buttons:
		if is_instance_valid(b):
			b.queue_free()
	_node_buttons.clear()
	var w_stages: Array = GameState.world_stages(_selected_world)
	var accent: Color = GameData.world_color(_selected_world)
	for local_i in w_stages.size():
		var idx: int = int(w_stages[local_i])
		var st: Dictionary = GameState.stages[idx]
		var tier := _tier_of(str(st["id"]))
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.custom_minimum_size = Vector2(88, 88)
		b.size = Vector2(88, 88)
		b.add_theme_font_override("font", UIKit.font())
		b.add_theme_font_size_override("font_size", UIKit.fs(15))
		var unlocked := GameState.is_stage_unlocked(idx)
		var stars := int(GameState.stage_stars.get(str(st["id"]), 0))
		var bg := Color(0.045, 0.075, 0.13, 0.94)
		var border := Color(0.55, 0.62, 0.72, 0.4) if not unlocked else Color(accent.r, accent.g, accent.b, 0.9)
		if stars > 0:
			bg = Color(accent.r * 0.25, accent.g * 0.25, accent.b * 0.25, 0.96)
		b.add_theme_stylebox_override("normal", UIKit.sb(bg, 44, border, 2, 4))
		b.add_theme_stylebox_override("hover", UIKit.sb(Color(accent.r, accent.g, accent.b, 0.30), 44, accent.lightened(0.2), 2, 4))
		b.add_theme_stylebox_override("pressed", UIKit.sb(Color(accent.r, accent.g, accent.b, 0.45), 44, accent.lightened(0.3), 2, 4))
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		if unlocked:
			b.text = "%d\n%s" % [local_i + 1, tier]
			b.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0))
			b.add_theme_color_override("font_hover_color", Color(1, 1, 1))
		else:
			b.text = "锁\n%d" % (local_i + 1)
			b.add_theme_color_override("font_color", Color(0.55, 0.62, 0.72))
			b.add_theme_color_override("font_hover_color", Color(0.7, 0.76, 0.84))
		b.pressed.connect(func(): _select_stage(idx))
		_area.add_child(b)
		# 星星
		var star_l := UIKit.label(_stars_text(stars, 3), 13, UIKit.GOLD if stars > 0 else Color(0.45, 0.52, 0.62))
		star_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		star_l.size = Vector2(88, 22)
		star_l.position = Vector2(0, 70)
		star_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(star_l)
		_node_buttons.append(b)
	_layout_nodes()


func _layout_nodes() -> void:
	if _area == null or _path == null:
		return
	var sz := _area.size
	if sz.x < 10.0 or sz.y < 10.0:
		return
	var w_stages: Array = GameState.world_stages(_selected_world)
	var n := w_stages.size()
	if n == 0:
		return
	var margin_x := 50.0
	var pts: Array = []
	var node_size := 88.0
	for i in n:
		var x := margin_x + (sz.x - margin_x * 2.0) * (float(i) / float(max(1, n - 1)))
		var y := sz.y * 0.57 + sin(float(i) * 1.35 - 0.4) * sz.y * 0.10
		if n == 1:
			x = sz.x * 0.5
		pts.append(Vector2(x, y))
		if i < _node_buttons.size():
			var b: Button = _node_buttons[i]
			b.position = Vector2(x - node_size * 0.5, y - node_size * 0.5)
			b.size = Vector2(node_size, node_size)
	_path.pts = pts
	_path.queue_redraw()
	# 怪物在右下方
	var msize: float = minf(sz.x * 0.28, sz.y * 0.56)
	_monster_img.size = Vector2(msize, msize)
	_monster_img.position = Vector2(sz.x - msize - 14, sz.y - msize - 6)
	_monster_base_y = _monster_img.position.y
	_monster_glow.size = Vector2(msize * 1.25, msize * 1.25)
	_monster_glow.position = _monster_img.position - Vector2(msize * 0.125, msize * 0.125)
	_world_desc.size.x = max(260.0, sz.x * 0.52)
	_pulse_node = null
	for i in _node_buttons.size():
		var idx: int = int(w_stages[i])
		if idx == GameState.latest_unlocked_stage():
			_pulse_node = _node_buttons[i]


func _tier_of(set_id: String) -> String:
	if set_id.ends_with("-A"):
		return "初阵"
	if set_id.ends_with("-B"):
		return "进阶"
	if set_id.ends_with("-C"):
		return "首领"
	return "试炼"


func _stars_text(stars: int, total: int) -> String:
	var s := ""
	for i in total:
		s += "★" if i < stars else "☆"
	return s


func _select_stage(idx: int) -> void:
	if idx < 0 or idx >= GameState.stages.size():
		return
	_selected_stage = idx
	if str(GameState.stages[idx]["world"]) != _selected_world:
		_selected_world = str(GameState.stages[idx]["world"])
		_select_world(_selected_world, true)
	_refresh_stage_panel()


func _refresh_stage_panel() -> void:
	if _selected_stage < 0 or _selected_stage >= GameState.stages.size():
		return
	var st: Dictionary = GameState.stages[_selected_stage]
	var sid := str(st["id"])
	var w_stages: Array = GameState.world_stages(str(st["world"]))
	var local_i := w_stages.find(_selected_stage) + 1
	var stars := int(GameState.stage_stars.get(sid, 0))
	_info_index.text = "第 %d 关 · %s" % [local_i, _tier_of(sid)]
	_info_title.text = str(st["title"])
	_info_stars.text = _stars_text(stars, 3)
	_info_stars.label_settings.font_color = UIKit.GOLD if stars > 0 else Color(0.45, 0.52, 0.62)
	_info_meta.text = "本关 %d 题 · %s" % [st["questions"].size(), sid]
	if stars > 0:
		_info_best.text = "历史最佳：%d★" % stars
	else:
		_info_best.text = "历史最佳：尚未通关"
	var unlocked := GameState.is_stage_unlocked(_selected_stage)
	_start_btn.disabled = not unlocked
	_start_btn.text = "开始挑战" if unlocked else "未解锁 · 先通关上一关"
	var accent: Color = GameData.world_color(str(st["world"]))
	_start_btn.add_theme_stylebox_override("normal", UIKit.sb(accent if unlocked else Color(0.16, 0.19, 0.25), 14, accent.lightened(0.25) if unlocked else Color(1, 1, 1, 0.06), 1, 10))
	_start_btn.add_theme_stylebox_override("hover", UIKit.sb(accent.lightened(0.15) if unlocked else Color(0.16, 0.19, 0.25), 14, accent.lightened(0.4) if unlocked else Color(1, 1, 1, 0.06), 2, 10))
	_start_btn.add_theme_stylebox_override("pressed", UIKit.sb(accent.darkened(0.12) if unlocked else Color(0.16, 0.19, 0.25), 14, accent if unlocked else Color(1, 1, 1, 0.06), 1, 10))
	_start_btn.add_theme_color_override("font_color", Color(0.03, 0.06, 0.1) if unlocked else Color(0.55, 0.6, 0.68))
	_start_btn.add_theme_color_override("font_disabled_color", Color(0.55, 0.6, 0.68))
	# 预览当前选中关卡的专属怪物
	var mon: Dictionary = GameData.monster_for_stage(sid, str(st["world"]))
	var m_asset: String = str(mon.get("asset", "mon_fox.png"))
	var m_tex: Texture2D = UIKit.tex(m_asset)
	if m_tex != null:
		_monster_img.texture = m_tex
	var mtint: Color = mon.get("tint", Color(1, 1, 1, 1))
	_monster_img.modulate = Color(mtint.r, mtint.g, mtint.b, 0.84)
	var maura: Color = mon.get("aura_color", mon.get("glow", UIKit.TEAL))
	_monster_glow.texture = UIKit.dot_tex(maura)
	_world_badge.text = "本关镇守：%s · %s" % [str(mon.get("name", "")), str(mon.get("title", ""))]
	# 世界宝箱
	_refresh_world_panel()


func _refresh_world_panel() -> void:
	if _milestone_box == null:
		return
	for c in _milestone_box.get_children():
		c.queue_free()
	var world := _selected_world
	var total_stars := 0
	for idx in GameState.world_stages(world):
		total_stars += 3
	_world_stars_label.text = "★ %d/%d" % [GameState.world_stars(world), total_stars]
	for th in [3, 6, 9]:
		var key := GameState.world_chest_key(world, th)
		var claimed := GameState.claimed_world_chests.has(key)
		var reached: bool = GameState.world_stars(world) >= th
		var row := UIKit.hbox(8)
		_milestone_box.add_child(row)
		var lbl := UIKit.label("%d★ 宝箱" % th, 15, UIKit.GOLD if reached else UIKit.MUTED)
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(lbl)
		var btn := UIKit.button("已领取" if claimed else ("领取" if reached else "未达成"), UIKit.GOLD, reached and not claimed, 13, 40)
		btn.custom_minimum_size = Vector2(100, 40)
		btn.disabled = claimed or not reached
		btn.pressed.connect(func():
			if GameState.claim_world_chest(world, th):
				AudioManager.play_sfx("coin_reward")
		)
		row.add_child(btn)


func _on_start() -> void:
	if _selected_stage < 0 or _selected_stage >= GameState.stages.size():
		return
	if not GameState.is_stage_unlocked(_selected_stage):
		GameState.toast.emit("先通关上一关才能挑战这里", UIKit.GOLD)
		return
	AudioManager.play_sfx("click")
	navigate.emit("battle", {"stage": _selected_stage})


func _process(delta: float) -> void:
	_t += delta
	if _pulse_node != null and is_instance_valid(_pulse_node):
		_pulse_node.pivot_offset = _pulse_node.size * 0.5
		var s := 1.0 + 0.05 * sin(_t * 3.2)
		_pulse_node.scale = Vector2(s, s)
	if _monster_img != null:
		_monster_img.position.y = _monster_base_y + sin(_t * 1.4) * 5.0
		_monster_glow.modulate.a = 0.42 + 0.1 * sin(_t * 2.0)
