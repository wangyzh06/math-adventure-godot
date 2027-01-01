class_name GateOfBeings
extends Control
## 「众生之门」《罗小黑战记》灵质动作 + 无限循环主控制器。
## 限时 5:00（严格在 _physics_process 扣减，随 SceneTree 暂停冻结；严禁阻塞 await）。

signal navigate(target: String, args: Dictionary)

const TIME_LIMIT_SEC: float = 300.0

var main: Control = null
var args: Dictionary = {}

var hero_key: String = "xiaohei_human"
var stage_idx: int = 1
var loop_num: int = 1
var biome_idx: int = 0
var boons: Dictionary = {}
var time_left: float = TIME_LIMIT_SEC
var score: int = 0
var combo: int = 0
var combo_timer: float = 0.0
var picked_coins: int = 0
var finished: bool = false
var paused_by_ui: bool = false
var portal_open: bool = false
var _elapsed: float = 0.0
var _shake_t: float = 0.0
var _shake_mag: float = 0.0
var _parry_focus_t: float = 0.0
var _parry_focus_pos: Vector2 = Vector2.ZERO
var _safe_top: float = 12.0
var _safe_left: float = 20.0
var _safe_right: float = 20.0

var _bg_layer: CanvasLayer
var _bg_canvas: Node2D
var _world_root: Node2D
var _level_canvas: Node2D
var _fx_canvas: Node2D
var _weather_layer: CanvasLayer
var _weather_canvas: Node2D
var _iai_layer: CanvasLayer
var _iai_canvas: Node2D
var _iai_t: float = 0.0
var _camera: Camera2D
var _player: GatePlayer
var _touch: GateTouchControls

var _level_data: Dictionary = {}
var _enemies: Array[GateEnemy] = []
var _elite_boss: GateBoss = null
var _final_boss: GateBoss = null
var _projectiles: Array[Dictionary] = []
var _frost_clouds: Array[Dictionary] = []
var _fx_list: Array[Dictionary] = []
var _weather_particles: Array[Dictionary] = []
var _ripples: Array[Dictionary] = []
var _modal_active_count: int = 0

# HUD
var _hud_layer: CanvasLayer
var _top_bar: MarginContainer
var _hp_label: Label
var _boon_label: Label
var _spirit_bar: ProgressBar
var _spirit_label: Label
var _timer_label: Label
var _score_label: Label
var _combo_label: Label
var _realm_label: Label
var _boss_panel: PanelContainer
var _boss_name_label: Label
var _boss_bar: ProgressBar
var _banner_label: Label
var _banner_t: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Engine.time_scale = 1.0
	hero_key = String(args.get("hero", GameState.hero_key))
	if not ["xiaohei_human", "wuxian", "luye"].has(hero_key):
		hero_key = "xiaohei_human"
	stage_idx = maxi(1, int(args.get("stage", 1)))
	score = maxi(0, int(args.get("score", 0)))
	boons = {}
	var raw_boons: Variant = args.get("boons", {})
	if raw_boons is Dictionary:
		var rb: Dictionary = raw_boons as Dictionary
		for bk in rb.keys():
			var bks: String = String(bk)
			var blv: int = clampi(int(rb[bk]), 0, GateBoons.MAX_LEVEL)
			if blv > 0:
				boons[bks] = blv
	if main != null and main.has_method("set_drag_scroll_enabled"):
		main.call("set_drag_scroll_enabled", false)
	_compute_safe_insets()
	_build_layers()
	_build_hud()
	_build_touch()
	_load_stage(stage_idx, true)
	get_viewport().size_changed.connect(_apply_hud_safe_area)
	AudioManager.play_bgm("battle")


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	if _touch != null:
		_touch.reset_all()
	if main != null and main.has_method("set_drag_scroll_enabled"):
		main.call("set_drag_scroll_enabled", true)


func _compute_safe_insets() -> void:
	_safe_left = 20.0
	_safe_right = 20.0
	_safe_top = 12.0
	if OS.has_feature("mobile") or OS.get_name() == "Android" or OS.get_name() == "iOS":
		var vp: Vector2 = get_viewport().get_visible_rect().size
		var win: Vector2i = DisplayServer.window_get_size()
		var safe: Rect2i = DisplayServer.get_display_safe_area()
		if win.x > 0 and win.y > 0 and safe.size.x > 0 and safe.size.y > 0:
			var sx: float = vp.x / float(win.x)
			var sy: float = vp.y / float(win.y)
			_safe_left = maxf(20.0, float(safe.position.x) * sx + 10.0)
			_safe_right = maxf(20.0, float(win.x - safe.end.x) * sx + 10.0)
			_safe_top = maxf(12.0, float(safe.position.y) * sy + 8.0)


func _apply_hud_safe_area() -> void:
	_compute_safe_insets()
	if _top_bar != null:
		_top_bar.add_theme_constant_override("margin_left", int(round(_safe_left)))
		_top_bar.add_theme_constant_override("margin_right", int(round(_safe_right)))
		_top_bar.add_theme_constant_override("margin_top", int(round(_safe_top)))
		_top_bar.offset_bottom = _safe_top + 88.0


func _build_layers() -> void:
	_bg_layer = CanvasLayer.new()
	_bg_layer.name = "InkBgLayer"
	_bg_layer.layer = -10
	add_child(_bg_layer)
	_bg_canvas = Node2D.new()
	_bg_canvas.name = "InkBackground"
	_bg_canvas.draw.connect(_draw_parallax_bg)
	_bg_layer.add_child(_bg_canvas)

	_world_root = Node2D.new()
	_world_root.name = "GateWorld"
	add_child(_world_root)

	_camera = Camera2D.new()
	_camera.position = Vector2(640.0, 360.0)
	_camera.limit_left = 0
	_camera.limit_top = -120
	_camera.limit_bottom = 720
	_camera.position_smoothing_enabled = true
	_camera.position_smoothing_speed = 8.0
	_world_root.add_child(_camera)

	_weather_layer = CanvasLayer.new()
	_weather_layer.name = "WeatherLayer"
	_weather_layer.layer = 14
	add_child(_weather_layer)
	_weather_canvas = Node2D.new()
	_weather_canvas.draw.connect(_draw_weather)
	_weather_layer.add_child(_weather_canvas)

	_iai_layer = CanvasLayer.new()
	_iai_layer.name = "DomainFinishLayer"
	_iai_layer.layer = 16
	add_child(_iai_layer)
	_iai_canvas = Node2D.new()
	_iai_canvas.draw.connect(_draw_focus_overlays)
	_iai_layer.add_child(_iai_canvas)


func _seed_weather() -> void:
	_weather_particles.clear()
	_ripples.clear()
	var vp: Vector2 = get_viewport_rect().size
	if vp.x < 100.0:
		vp = Vector2(1280.0, 720.0)
	var intensity: int = mini(26, (loop_num - 1) * 10)
	var count: int = (64 + intensity) if biome_idx == 0 else ((46 + intensity) if biome_idx == 1 else (36 + intensity))
	for i in count:
		if biome_idx == 0:
			var is_leaf: bool = (i % 9 == 0)
			_weather_particles.append({
				"kind": "leaf" if is_leaf else "rain",
				"pos": Vector2(randf_range(-80.0, vp.x + 120.0), randf_range(-40.0, vp.y)),
				"vel": Vector2(randf_range(-120.0, -70.0), randf_range(58.0, 96.0)) if is_leaf else Vector2(-180.0, randf_range(580.0, 780.0)),
				"sz": randf_range(5.0, 9.0) if is_leaf else randf_range(16.0, 26.0),
				"phase": randf_range(0.0, TAU),
			})
		elif biome_idx == 1:
			_weather_particles.append({
				"kind": "snow",
				"pos": Vector2(randf_range(0.0, vp.x), randf_range(0.0, vp.y)),
				"vel": Vector2(randf_range(-34.0, 22.0), randf_range(44.0, 92.0)),
				"sz": randf_range(2.2, 5.2),
				"phase": randf_range(0.0, TAU),
			})
		else:
			_weather_particles.append({
				"kind": "firefly",
				"pos": Vector2(randf_range(0.0, vp.x), randf_range(140.0, vp.y - 60.0)),
				"vel": Vector2(randf_range(-18.0, 18.0), randf_range(-48.0, -18.0)),
				"sz": randf_range(2.6, 5.4),
				"phase": randf_range(0.0, TAU),
			})


func _load_stage(target_stage: int, is_initial: bool = false) -> void:
	stage_idx = maxi(1, target_stage)
	biome_idx = GateLevelBuilder.get_biome(stage_idx)
	loop_num = GateLevelBuilder.get_loop(stage_idx)
	portal_open = false
	_projectiles.clear()
	_frost_clouds.clear()
	_fx_list.clear()
	_enemies.clear()
	_elite_boss = null
	_final_boss = null
	_seed_weather()

	for ch in _world_root.get_children():
		if ch != _camera:
			ch.queue_free()

	_level_data = GateLevelBuilder.build_level(
		_world_root,
		stage_idx,
		String(args.get("elite", "")),
		String(args.get("boss", ""))
	)
	_camera.limit_right = int(float(_level_data.get("world_width", 2400.0)))

	_level_canvas = Node2D.new()
	_level_canvas.name = "LevelDraw"
	_level_canvas.z_index = 1
	_level_canvas.draw.connect(_draw_level)
	_world_root.add_child(_level_canvas)

	_fx_canvas = Node2D.new()
	_fx_canvas.name = "GateFX"
	_fx_canvas.z_index = 15
	_fx_canvas.draw.connect(_draw_fx_and_items)
	_world_root.add_child(_fx_canvas)

	var g_y: float = float(_level_data.get("ground_y", 540.0))
	var keep_hp: int = -1
	var keep_spirit: float = 0.0
	if not is_initial and _player != null and is_instance_valid(_player):
		keep_hp = _player.hp
		keep_spirit = _player.spirit

	_player = GatePlayer.new()
	_player.name = "GatePlayer"
	_player.global_position = Vector2(180.0, g_y)
	_player.z_index = 6
	_player.hp_changed.connect(_on_player_hp_changed)
	_player.spirit_changed.connect(_on_player_spirit_changed)
	_player.player_died.connect(_on_player_died)
	_player.melee_triggered.connect(_on_player_melee)
	_player.projectile_spawned.connect(_on_projectile_spawned)
	_player.art_triggered.connect(_on_player_art)
	_player.parry_succeeded.connect(_on_parry_succeeded)
	_player.dash_started.connect(_on_dash_started)
	_player.plunge_landed.connect(_on_plunge_landed)
	_player.fx_requested.connect(_on_fx_requested)
	_player.sfx_requested.connect(_on_sfx_requested)
	_world_root.add_child(_player)
	_player.setup_hero(hero_key)
	_player.set_boons(boons)
	_player.set_touch_controls(_touch)
	if keep_hp > 0:
		_player.hp = mini(_player.max_hp, keep_hp)
		_player.spirit = clampf(keep_spirit, 0.0, GatePlayer.SPIRIT_MAX)
		if GateBoons.get_level(boons, "soul_mend") > 0:
			_player.heal(1)
		_on_player_hp_changed(_player.hp, _player.max_hp)
		_on_player_spirit_changed(_player.spirit, _player.spirit / GatePlayer.SPIRIT_MAX)

	var spawns: Array = _level_data.get("enemy_spawns", []) as Array
	for item_v in spawns:
		var item: Dictionary = item_v as Dictionary
		_spawn_enemy(
			String(item.get("kind", "spirit_blob")),
			item.get("pos", Vector2(560, g_y)) as Vector2,
			float(item.get("span", 150.0)),
			item.get("affixes", []) as Array,
			false
		)

	_hide_boss_bar()
	var e_info: Dictionary = _level_data.get("elite_spawn", {}) as Dictionary
	if not e_info.is_empty():
		_elite_boss = GateBoss.new()
		_elite_boss.name = "EliteBoss"
		_elite_boss.z_index = 5
		_world_root.add_child(_elite_boss)
		_elite_boss.setup(
			String(e_info.get("id", "tianhu")),
			e_info.get("pos", Vector2(2000, g_y)) as Vector2,
			float(e_info.get("min_x", 1500.0)),
			float(e_info.get("max_x", 2480.0)),
			g_y,
			loop_num
		)
		_elite_boss.active = true
		_elite_boss.hp_changed.connect(_on_boss_hp_changed)
		_elite_boss.boss_died.connect(_on_boss_died)
		_elite_boss.projectile_spawned.connect(_on_projectile_spawned)
		_elite_boss.minion_requested.connect(func(k: String, p: Vector2): _spawn_enemy(k, p, 140.0, [], false))
		_elite_boss.melee_hit_player.connect(func(d: int, fx: float): _player.take_damage(d, fx))
		_elite_boss.shockwave_banner.connect(func(txt: String, col: Color): _show_banner(txt, col, 1.6))
		_show_boss_bar(_elite_boss)

	var b_info: Dictionary = _level_data.get("boss_spawn", {}) as Dictionary
	if not b_info.is_empty():
		_final_boss = GateBoss.new()
		_final_boss.name = "FinalBoss"
		_final_boss.z_index = 5
		_world_root.add_child(_final_boss)
		_final_boss.setup(
			String(b_info.get("id", "fengxi")),
			b_info.get("pos", Vector2(1540, g_y)) as Vector2,
			float(b_info.get("min_x", 80.0)),
			float(b_info.get("max_x", 1840.0)),
			g_y,
			loop_num
		)
		_final_boss.active = true
		_final_boss.hp_changed.connect(_on_boss_hp_changed)
		_final_boss.boss_died.connect(_on_boss_died)
		_final_boss.projectile_spawned.connect(_on_projectile_spawned)
		_final_boss.minion_requested.connect(func(k: String, p: Vector2): _spawn_enemy(k, p, 160.0, [], false))
		_final_boss.melee_hit_player.connect(func(d: int, fx: float): _player.take_damage(d, fx))
		_final_boss.shockwave_banner.connect(func(txt: String, col: Color): _show_banner(txt, col, 1.8))
		_show_boss_bar(_final_boss)

	var bname: String = String(_level_data.get("biome_name", "青林夜雨"))
	var pal: Dictionary = _level_data.get("palette", {}) as Dictionary
	var hdr: String = "第 %d 境 · 第 %d 周目 · %s" % [stage_idx, loop_num, bname]
	if _realm_label != null:
		_realm_label.text = hdr
	if _boon_label != null:
		_boon_label.text = "灵纹 %d" % GateBoons.total_picks(boons)
	if _touch != null:
		_touch.set_hud_state(_player.spirit / GatePlayer.SPIRIT_MAX, _player.spirit >= GatePlayer.ART_COST, _player.spirit >= GatePlayer.SPIRIT_MAX)
	_show_banner(hdr, pal.get("accent", GateArt.CYAN) as Color, 2.0)
	_check_stage_clear()


func _spawn_enemy(kind: String, pos: Vector2, span: float, affixes: Array, is_mini: bool) -> void:
	var g_y: float = float(_level_data.get("ground_y", 540.0))
	var e := GateEnemy.new()
	e.z_index = 4
	_world_root.add_child(e)
	e.setup(kind, pos, span, g_y, loop_num, affixes, is_mini)
	e.enemy_died.connect(_on_enemy_died)
	e.projectile_spawned.connect(_on_projectile_spawned)
	e.melee_hit_player.connect(func(d: int, fx: float): _player.take_damage(d, fx))
	_enemies.append(e)


func _build_hud() -> void:
	_hud_layer = CanvasLayer.new()
	_hud_layer.layer = 18
	_hud_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_hud_layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_layer.add_child(root)

	_top_bar = UIKit.margin(int(round(_safe_left)), int(round(_safe_top)), int(round(_safe_right)), 0)
	_top_bar.anchor_left = 0.0
	_top_bar.anchor_right = 1.0
	_top_bar.anchor_top = 0.0
	_top_bar.anchor_bottom = 0.0
	_top_bar.offset_bottom = _safe_top + 88.0
	_top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_top_bar)

	var row: HBoxContainer = UIKit.hbox(12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_bar.add_child(row)

	var left_p: PanelContainer = UIKit.panel(Color(0.048, 0.112, 0.105, 0.94), 18, GateArt.CYAN, 0, 10)
	left_p.custom_minimum_size = Vector2(360, 0)
	left_p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(left_p)
	var lv: VBoxContainer = UIKit.vbox(4)
	lv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_p.add_child(lv)
	var lhead: HBoxContainer = UIKit.hbox(8)
	lv.add_child(lhead)
	var meta_d: Dictionary = GameData.hero(hero_key)
	lhead.add_child(UIKit.label(String(meta_d.get("short", "小黑")), 16, GateArt.PAPER_WHITE))
	_hp_label = UIKit.label("♥♥♥♥♥", 17, GateArt.ROSE)
	_hp_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lhead.add_child(_hp_label)
	_boon_label = UIKit.label("灵纹 0", 15, GateArt.GOLD)
	lhead.add_child(_boon_label)
	var srow: HBoxContainer = UIKit.hbox(8)
	lv.add_child(srow)
	_spirit_bar = UIKit.progress(0.0, 100.0, GateArt.CYAN, 10, false)
	_spirit_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	srow.add_child(_spirit_bar)
	_spirit_label = UIKit.label("灵力 0", 14, GateArt.CYAN)
	srow.add_child(_spirit_label)

	var mid_p: PanelContainer = UIKit.panel(Color(0.048, 0.112, 0.105, 0.94), 18, GateArt.GOLD, 0, 10)
	mid_p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid_p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(mid_p)
	var mv: VBoxContainer = UIKit.vbox(0)
	mid_p.add_child(mv)
	_timer_label = UIKit.title("05:00", 28, GateArt.PAPER_WHITE)
	_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mv.add_child(_timer_label)
	_realm_label = UIKit.label("第 1 境 · 第 1 周目 · 青林夜雨", 14, GateArt.CYAN)
	_realm_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mv.add_child(_realm_label)

	var right_p: PanelContainer = UIKit.panel(Color(0.048, 0.112, 0.105, 0.94), 18, GateArt.CYAN, 0, 10)
	right_p.custom_minimum_size = Vector2(290, 0)
	row.add_child(right_p)
	var rh: HBoxContainer = UIKit.hbox(10)
	right_p.add_child(rh)
	var sc_col: VBoxContainer = UIKit.vbox(0)
	sc_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rh.add_child(sc_col)
	_score_label = UIKit.label("得分 0", 17, GateArt.GOLD)
	sc_col.add_child(_score_label)
	_combo_label = UIKit.label("连击 ×0", 14, UIKit.MUTED)
	sc_col.add_child(_combo_label)
	var pause_btn: Button = UIKit.button("暂停", GateArt.CYAN, false, 15, 44)
	pause_btn.custom_minimum_size = Vector2(78, 44)
	pause_btn.pressed.connect(_open_pause_modal)
	rh.add_child(pause_btn)

	_boss_panel = UIKit.panel(Color(0.10, 0.08, 0.10, 0.94), 18, GateArt.ROSE, 0, 10)
	_boss_panel.anchor_left = 0.25
	_boss_panel.anchor_right = 0.75
	_boss_panel.anchor_top = 0.0
	_boss_panel.anchor_bottom = 0.0
	_boss_panel.offset_top = -100.0
	_boss_panel.offset_bottom = -20.0
	_boss_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_boss_panel)
	var bv: VBoxContainer = UIKit.vbox(4)
	_boss_panel.add_child(bv)
	_boss_name_label = UIKit.label("", 16, GateArt.GOLD)
	_boss_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bv.add_child(_boss_name_label)
	_boss_bar = UIKit.progress(100.0, 100.0, GateArt.ROSE, 14, false)
	bv.add_child(_boss_bar)

	_banner_label = UIKit.title("", 28, GateArt.GOLD)
	_banner_label.anchor_left = 0.10
	_banner_label.anchor_right = 0.90
	_banner_label.anchor_top = 0.29
	_banner_label.anchor_bottom = 0.41
	_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner_label.modulate.a = 0.0
	root.add_child(_banner_label)


func _build_touch() -> void:
	_touch = GateTouchControls.new()
	add_child(_touch)


func _set_modal_visibility(opened: bool) -> void:
	if opened:
		_modal_active_count += 1
	else:
		_modal_active_count = maxi(0, _modal_active_count - 1)
	if _touch != null:
		_touch.reset_all()
		_touch.visible = (_modal_active_count == 0 and not finished)


func _solid_modal(title_text: String, width: int, key: String, show_close: bool) -> Dictionary:
	var meta_name: String = "__modal_" + key
	if key != "" and has_meta(meta_name):
		var prev: Variant = get_meta(meta_name)
		if is_instance_valid(prev):
			(prev as Node).queue_free()
		remove_meta(meta_name)
	var layer := CanvasLayer.new()
	layer.layer = 60
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(root)
	# 高不透明度全屏遮罩，彻底杜绝透底穿帮
	var dim := ColorRect.new()
	dim.color = GateArt.MODAL_DIM
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var p := PanelContainer.new()
	var sbx := UIKit.sb(GateArt.MODAL_BG, 24, Color(GateArt.CYAN.r, GateArt.CYAN.g, GateArt.CYAN.b, 0.42), 2, 26)
	sbx.shadow_color = Color(0, 0, 0, 0.55)
	sbx.shadow_size = 18
	sbx.shadow_offset = Vector2(0, 8)
	p.add_theme_stylebox_override("panel", sbx)
	p.custom_minimum_size = Vector2(width, 0)
	center.add_child(p)
	var v := UIKit.vbox(14)
	p.add_child(v)
	var head := UIKit.hbox(10)
	v.add_child(head)
	var t := UIKit.title(title_text, 24, GateArt.PAPER_WHITE)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	var close_fn := func() -> void:
		if is_instance_valid(layer):
			layer.queue_free()
	if show_close:
		var close_btn: Button = UIKit.button("关闭", UIKit.MUTED, false, 15, 38)
		close_btn.custom_minimum_size = Vector2(78, 38)
		close_btn.pressed.connect(close_fn)
		head.add_child(close_btn)
	v.add_child(UIKit.divider())
	var body := UIKit.vbox(12)
	v.add_child(body)
	if key != "":
		set_meta(meta_name, layer)
	_set_modal_visibility(true)
	layer.tree_exited.connect(func():
		Engine.time_scale = 1.0
		_set_modal_visibility(false)
		if is_inside_tree() and key != "" and has_meta(meta_name) and get_meta(meta_name) == layer:
			remove_meta(meta_name)
		if paused_by_ui and not finished and _modal_active_count == 0:
			paused_by_ui = false
			if is_inside_tree():
				get_tree().paused = false
	)
	return {"layer": layer, "body": body, "close": close_fn}


func _physics_process(delta: float) -> void:
	if finished:
		return
	_elapsed += delta
	if _banner_t > 0.0:
		_banner_t = maxf(0.0, _banner_t - delta)
		if _banner_label != null:
			_banner_label.modulate.a = clampf(_banner_t * 2.0, 0.0, 1.0)
	if _iai_t > 0.0:
		_iai_t = maxf(0.0, _iai_t - delta)
	if _parry_focus_t > 0.0:
		_parry_focus_t = maxf(0.0, _parry_focus_t - delta)
	if _iai_canvas != null:
		_iai_canvas.queue_redraw()

	# 5 分钟倒计时（严格随 SceneTree 暂停）
	time_left = maxf(0.0, time_left - delta)
	_update_timer_hud()
	if time_left <= 0.0:
		_finish_run("时间已到，已保留当前境检查点")
		return

	if combo_timer > 0.0:
		combo_timer = maxf(0.0, combo_timer - delta)
		if combo_timer <= 0.0:
			combo = 0
			_update_score_hud()

	var mps: Array = _level_data.get("moving_plats", []) as Array
	for mp_v in mps:
		var mp: Dictionary = mp_v as Dictionary
		var ph: float = float(mp["phase"]) + delta * 1.15
		mp["phase"] = ph
		var t_mp: float = (sin(ph) + 1.0) * 0.5
		var p0: Vector2 = mp["p0"] as Vector2
		var p1: Vector2 = mp["p1"] as Vector2
		var body: AnimatableBody2D = mp["body"] as AnimatableBody2D
		if is_instance_valid(body):
			body.position = p0.lerp(p1, t_mp)

	var p_hurt: Rect2 = _player.get_hurt_rect()
	for i in range(_enemies.size() - 1, -1, -1):
		var en: GateEnemy = _enemies[i]
		if not is_instance_valid(en) or en.is_dead():
			_enemies.remove_at(i)
			continue
		en.tick(delta, _player.global_position, p_hurt)
	if _elite_boss != null and is_instance_valid(_elite_boss) and not _elite_boss.is_dead():
		_elite_boss.tick(delta, _player.global_position, p_hurt)
	if _final_boss != null and is_instance_valid(_final_boss) and not _final_boss.is_dead():
		_final_boss.tick(delta, _player.global_position, p_hurt)

	_update_frost_clouds(delta)
	_update_projectiles(delta, p_hurt)
	_update_hazards_and_pickups(p_hurt)
	_update_fx(delta)
	_update_weather(delta)

	if not portal_open:
		_check_stage_clear()
	else:
		var px: float = float(_level_data.get("portal_x", 2200.0))
		if absf(_player.global_position.x - px) < 62.0:
			open_boon_modal()
			return

	var ww: float = float(_level_data.get("world_width", 2400.0))
	var cam_target_x: float = clampf(_player.global_position.x + float(_player.facing) * 110.0, 640.0, maxf(640.0, ww - 640.0))
	var shake_off: Vector2 = Vector2.ZERO
	if _shake_t > 0.0:
		_shake_t = maxf(0.0, _shake_t - delta)
		shake_off = Vector2(sin(_elapsed * 70.0), cos(_elapsed * 63.0)) * _shake_mag * (_shake_t * 3.5)
	_camera.position = Vector2(cam_target_x, 360.0) + shake_off

	if _touch != null:
		_touch.set_hud_state(_player.spirit / GatePlayer.SPIRIT_MAX, _player.spirit >= GatePlayer.ART_COST, _player.spirit >= GatePlayer.SPIRIT_MAX)
	if _bg_canvas != null:
		_bg_canvas.queue_redraw()
	if _level_canvas != null:
		_level_canvas.queue_redraw()
	if _fx_canvas != null:
		_fx_canvas.queue_redraw()
	if _weather_canvas != null:
		_weather_canvas.queue_redraw()


func _update_weather(delta: float) -> void:
	var vp: Vector2 = get_viewport_rect().size
	if vp.x < 100.0:
		vp = Vector2(1280.0, 720.0)
	var g_y: float = float(_level_data.get("ground_y", 540.0))
	for wp_v in _weather_particles:
		var wp: Dictionary = wp_v as Dictionary
		var kind: String = String(wp["kind"])
		var pos: Vector2 = wp["pos"] as Vector2
		var vel: Vector2 = wp["vel"] as Vector2
		var ph: float = float(wp["phase"]) + delta * 3.0
		wp["phase"] = ph
		pos += vel * delta
		if kind == "leaf" or kind == "snow":
			pos.x += sin(ph) * 28.0 * delta
		elif kind == "firefly":
			pos.x += sin(ph * 0.8) * 24.0 * delta
		if kind == "rain" and pos.y >= g_y:
			if _ripples.size() < 26 and randf() < 0.35:
				_ripples.append({"pos": Vector2(pos.x, g_y + 2.0), "t": 0.0, "dur": 0.32})
			pos = Vector2(randf_range(0.0, vp.x + 140.0), randf_range(-40.0, -8.0))
		elif kind == "firefly" and pos.y < 100.0:
			pos = Vector2(randf_range(0.0, vp.x), randf_range(g_y - 30.0, g_y + 20.0))
		elif pos.y > vp.y + 20.0 or pos.x < -100.0:
			pos = Vector2(randf_range(0.0, vp.x + 100.0), randf_range(-40.0, -6.0))
		wp["pos"] = pos
	for i in range(_ripples.size() - 1, -1, -1):
		var rp: Dictionary = _ripples[i] as Dictionary
		var nt: float = float(rp["t"]) + delta
		rp["t"] = nt
		if nt >= float(rp["dur"]):
			_ripples.remove_at(i)


func _check_stage_clear() -> void:
	var alive_en: int = 0
	for en in _enemies:
		if is_instance_valid(en) and not en.is_dead():
			alive_en += 1
	var elite_alive: bool = _elite_boss != null and is_instance_valid(_elite_boss) and not _elite_boss.is_dead()
	var final_alive: bool = _final_boss != null and is_instance_valid(_final_boss) and not _final_boss.is_dead()
	if alive_en == 0 and not elite_alive and not final_alive and not portal_open:
		portal_open = true
		_show_banner("灵门开启！前往终点择取赐福", GateArt.GOLD, 2.2)


func _update_frost_clouds(delta: float) -> void:
	for i in range(_frost_clouds.size() - 1, -1, -1):
		var fc: Dictionary = _frost_clouds[i] as Dictionary
		var t_val: float = float(fc["t"]) + delta
		fc["t"] = t_val
		if t_val >= float(fc["dur"]):
			_frost_clouds.remove_at(i)
			continue
		var pos: Vector2 = fc["pos"] as Vector2
		var lv: int = int(fc["lv"])
		for en in _enemies:
			if is_instance_valid(en) and not en.is_dead() and en.global_position.distance_to(pos) < 88.0:
				en.apply_slow(1.6 + float(lv) * 0.6)
				if lv >= 2 and t_val < 0.2:
					en.freeze(1.0 + float(lv - 1) * 0.5)


func _update_projectiles(delta: float, p_hurt: Rect2) -> void:
	for i in range(_projectiles.size() - 1, -1, -1):
		var pr: Dictionary = _projectiles[i] as Dictionary
		var life: float = float(pr["life"]) - delta
		pr["life"] = life
		if life <= 0.0:
			_projectiles.remove_at(i)
			continue
		var vel: Vector2 = pr["vel"] as Vector2
		var pos: Vector2 = pr["pos"] as Vector2
		if bool(pr.get("homing", false)):
			var target: Node2D = _find_nearest_hostile(pos)
			if target != null:
				var desired: Vector2 = (target.global_position + Vector2(0.0, -36.0) - pos).normalized() * vel.length()
				vel = vel.lerp(desired, minf(1.0, delta * 6.5))
				pr["vel"] = vel
		pos += vel * delta
		pr["pos"] = pos
		var rad: float = float(pr["radius"])
		var rect := Rect2(pos - Vector2(rad, rad), Vector2(rad * 2.0, rad * 2.0))
		if bool(pr.get("from_player", false)):
			var hit_any: bool = false
			for en in _enemies:
				if is_instance_valid(en) and not en.is_dead() and rect.intersects(en.get_hit_rect()):
					var killed: bool = en.take_damage(int(pr["dmg"]), pos.x, bool(pr.get("pierce", false)), false, GateBoons.get_level(boons, "armor_break"))
					if bool(pr.get("burn", false)) and not killed:
						en.apply_burn(10, 2.8)
					if killed:
						_player.on_enemy_killed()
					_spawn_fx("ring", pos, pr["color"] as Color, 38.0)
					hit_any = true
					if not bool(pr.get("pierce", false)):
						break
			if not hit_any or bool(pr.get("pierce", false)):
				for b in [_elite_boss, _final_boss]:
					if b != null and is_instance_valid(b) and not b.is_dead() and b.active and rect.intersects(b.get_hit_rect()):
						b.take_damage(int(pr["dmg"]), pos.x, GateBoons.get_level(boons, "armor_break"))
						if bool(pr.get("burn", false)):
							b.apply_burn(12, 3.0)
						_add_score(36)
						_spawn_fx("ring", pos, pr["color"] as Color, 50.0)
						hit_any = true
						break
			if hit_any and not bool(pr.get("pierce", false)):
				_projectiles.remove_at(i)
		else:
			if rect.intersects(p_hurt):
				if _player.is_parry_active():
					var mult: float = 2.2 * (1.4 if hero_key == "luye" else 1.0)
					pr["from_player"] = true
					pr["vel"] = -vel * 1.45
					pr["dmg"] = int(round(36.0 * mult))
					pr["color"] = GateArt.GOLD
					pr["life"] = 2.0
					pr["pierce"] = true
					_player.try_deflect(pos)
				else:
					_player.take_damage(int(pr["dmg"]), pos.x)
					_projectiles.remove_at(i)


func _find_nearest_hostile(pos: Vector2) -> Node2D:
	var best: Node2D = null
	var best_d: float = 99999.0
	for en in _enemies:
		if is_instance_valid(en) and not en.is_dead():
			var d: float = en.global_position.distance_to(pos)
			if d < best_d:
				best_d = d
				best = en
	for b in [_elite_boss, _final_boss]:
		if b != null and is_instance_valid(b) and not b.is_dead() and b.active:
			var d: float = b.global_position.distance_to(pos)
			if d < best_d:
				best_d = d
				best = b
	return best


func _update_hazards_and_pickups(p_hurt: Rect2) -> void:
	var hz: Array = _level_data.get("hazards", []) as Array
	for h_v in hz:
		var h: Dictionary = h_v as Dictionary
		var r: Rect2 = h["rect"] as Rect2
		if r.intersects(p_hurt):
			_player.take_damage(1, r.position.x + r.size.x * 0.5)
	var pks: Array = _level_data.get("pickups", []) as Array
	for pk_v in pks:
		var pk: Dictionary = pk_v as Dictionary
		if bool(pk["collected"]):
			continue
		var p: Vector2 = pk["pos"] as Vector2
		if p_hurt.has_point(p) or p.distance_to(_player.global_position + Vector2(0.0, -36.0)) < 46.0:
			pk["collected"] = true
			var kind: String = String(pk["kind"])
			var val: int = int(pk["val"])
			if kind == "coin":
				picked_coins = mini(GameState.GATE_MAX_COINS_PER_RUN, picked_coins + val)
				_add_score(val * 6)
				_spawn_fx("ring", p, GateArt.GOLD, 48.0)
				AudioManager.play_sfx("coin_reward")
			elif kind == "fruit":
				_player.heal(val)
				_add_score(80)
				AudioManager.play_sfx("star_pop")


func _update_fx(delta: float) -> void:
	for i in range(_fx_list.size() - 1, -1, -1):
		var fx: Dictionary = _fx_list[i] as Dictionary
		var t_val: float = float(fx["t"]) + delta
		fx["t"] = t_val
		if t_val >= float(fx["dur"]):
			_fx_list.remove_at(i)


func _on_player_melee(hit_rect: Rect2, dmg: int, kind: String, _knock_dir: int, meta: Dictionary) -> void:
	var is_air: bool = bool(meta.get("is_air", false))
	var launch: bool = bool(meta.get("launch", false))
	var break_sh: bool = bool(meta.get("break_shield", false))
	var ab_lv: int = int(meta.get("armor_break_lv", 0))
	var can_cut: bool = bool(meta.get("can_cut_proj", false))
	if can_cut:
		for i in range(_projectiles.size() - 1, -1, -1):
			var pr: Dictionary = _projectiles[i] as Dictionary
			if not bool(pr.get("from_player", false)) and hit_rect.has_point(pr["pos"] as Vector2):
				_spawn_fx("ring", pr["pos"] as Vector2, GateArt.PAPER_WHITE, 32.0)
				_projectiles.remove_at(i)
	var hit_any: bool = false
	for en in _enemies:
		if not is_instance_valid(en) or en.is_dead():
			continue
		if hit_rect.intersects(en.get_hit_rect()):
			hit_any = true
			var killed: bool = en.take_damage(dmg, _player.global_position.x, break_sh, launch, ab_lv)
			if kind != "sword_aura":
				_player.add_spirit(8.0)
			if killed:
				_player.on_enemy_killed()
	for b in [_elite_boss, _final_boss]:
		if b != null and is_instance_valid(b) and not b.is_dead() and b.active:
			if hit_rect.intersects(b.get_hit_rect()):
				hit_any = true
				b.take_damage(dmg, _player.global_position.x, ab_lv)
				if kind != "sword_aura":
					_player.add_spirit(8.0)
				_add_score(30)
	if hit_any and is_air:
		_player.on_air_slash_hit()


func _on_parry_succeeded(pos: Vector2, _reflect_mult: float) -> void:
	_shake_t = 0.20
	_shake_mag = 9.0
	_parry_focus_t = 0.26
	_parry_focus_pos = pos
	_add_score(160)
	_show_banner("灵反！", GateArt.GOLD, 0.72)
	var tp_lv: int = GateBoons.get_level(boons, "thunder_parry")
	if tp_lv > 0:
		for en in _enemies:
			if is_instance_valid(en) and not en.is_dead() and absf(en.global_position.x - pos.x) < 380.0:
				en.take_damage(32 + tp_lv * 20, pos.x, true, false, GateBoons.get_level(boons, "armor_break"))
				_spawn_fx("bolt", en.global_position + Vector2(0.0, -32.0), GateArt.SPARK_YELLOW, 76.0)
		for b in [_elite_boss, _final_boss]:
			if b != null and is_instance_valid(b) and not b.is_dead() and b.active and absf(b.global_position.x - pos.x) < 420.0:
				b.take_damage(36 + tp_lv * 22, pos.x, GateBoons.get_level(boons, "armor_break"))
				_spawn_fx("bolt", b.global_position + Vector2(0.0, -48.0), GateArt.SPARK_YELLOW, 98.0)


func _on_dash_started(pos: Vector2, _facing: int, frost_lv: int) -> void:
	_spawn_fx("dust", pos + Vector2(0.0, 26.0), GateArt.CYAN, 1.0)
	if frost_lv > 0:
		_frost_clouds.append({"pos": pos, "lv": frost_lv, "t": 0.0, "dur": 1.6 + float(frost_lv) * 0.4})


func _on_plunge_landed(pos: Vector2, shock_lv: int) -> void:
	_shake_t = 0.16
	_shake_mag = 7.0 + float(shock_lv) * 2.5
	_spawn_fx("dust", pos, GateArt.PAPER_WHITE, 1.5)
	_spawn_fx("ring", pos, GateArt.GOLD, 84.0 + float(shock_lv) * 42.0)


func _on_player_art(hk: String, pos: Vector2, dir: int, is_final: bool) -> void:
	var flame_lv: int = GateBoons.get_level(boons, "flame_art")
	var ab_lv: int = GateBoons.get_level(boons, "armor_break")
	var move_nm: String = GateArt.hero_art_name(hk, is_final)
	if is_final:
		_iai_t = 0.56
		_shake_t = 0.34
		_shake_mag = 14.0
		_show_banner("%s！" % move_nm, GateArt.GOLD, 1.35)
		for i in range(_projectiles.size() - 1, -1, -1):
			var pr: Dictionary = _projectiles[i] as Dictionary
			if not bool(pr.get("from_player", false)):
				_projectiles.remove_at(i)
		for en in _enemies:
			if is_instance_valid(en) and not en.is_dead():
				var killed: bool = en.take_damage(145, pos.x, true, true, ab_lv)
				if flame_lv > 0 and not killed:
					en.apply_burn(14 + flame_lv * 8, 3.5)
				if killed:
					_player.on_enemy_killed()
		for b in [_elite_boss, _final_boss]:
			if b != null and is_instance_valid(b) and not b.is_dead() and b.active:
				b.take_damage(135, pos.x, ab_lv)
				if flame_lv > 0:
					b.apply_burn(16 + flame_lv * 10, 3.5)
		_add_score(300)
		return
	_shake_t = 0.18
	_shake_mag = 7.0
	_show_banner("%s！" % move_nm, GateArt.CYAN if hk == "xiaohei_human" else (GateArt.PAPER_WHITE if hk == "wuxian" else GateArt.GOLD), 0.9)
	if hk == "xiaohei_human":
		var rx: float = pos.x + (0.0 if dir >= 0 else -260.0)
		var rr := Rect2(rx, pos.y - 68.0, 260.0, 128.0)
		for en in _enemies:
			if is_instance_valid(en) and not en.is_dead() and rr.intersects(en.get_hit_rect()):
				var killed: bool = en.take_damage(68, pos.x, true, false, ab_lv)
				if flame_lv > 0 and not killed:
					en.apply_burn(12 + flame_lv * 6, 3.0)
				if killed:
					_player.on_enemy_killed()
		for b in [_elite_boss, _final_boss]:
			if b != null and is_instance_valid(b) and not b.is_dead() and b.active and rr.intersects(b.get_hit_rect()):
				b.take_damage(68, pos.x, ab_lv)
		_spawn_fx("slash", pos + Vector2(float(dir) * 86.0, 0.0), GateArt.CYAN, float(dir) * 1.45)
	elif hk == "wuxian":
		_spawn_fx("ring", pos, GateArt.GOLD, 112.0)
	else:
		var rx: float = pos.x + (0.0 if dir >= 0 else -520.0)
		var rr := Rect2(rx, pos.y - 84.0, 520.0, 150.0)
		for en in _enemies:
			if is_instance_valid(en) and not en.is_dead() and rr.intersects(en.get_hit_rect()):
				var killed: bool = en.take_damage(86, pos.x, true, true, ab_lv)
				if flame_lv > 0 and not killed:
					en.apply_burn(12 + flame_lv * 6, 3.0)
				if killed:
					_player.on_enemy_killed()
		for b in [_elite_boss, _final_boss]:
			if b != null and is_instance_valid(b) and not b.is_dead() and b.active and rr.intersects(b.get_hit_rect()):
				b.take_damage(82, pos.x, ab_lv)
		_spawn_fx("slash", pos + Vector2(float(dir) * 168.0, 0.0), GateArt.GOLD, float(dir) * 1.9)


func _on_enemy_died(_en: GateEnemy, rpos: Vector2, coin_val: int, score_val: int, split_pos: Vector2, should_split: bool) -> void:
	picked_coins = mini(GameState.GATE_MAX_COINS_PER_RUN, picked_coins + coin_val)
	combo += 1
	combo_timer = 4.0
	_add_score(score_val + combo * 15)
	_spawn_fx("ring", rpos, GateArt.GOLD, 56.0)
	AudioManager.play_sfx("impact", 1.15)
	if should_split:
		_spawn_enemy("spirit_blob", split_pos + Vector2(-36.0, 0.0), 110.0, [], true)
		_spawn_enemy("spirit_blob", split_pos + Vector2(36.0, 0.0), 110.0, [], true)


func _on_boss_died(_boss: GateBoss, is_final: bool, pos: Vector2) -> void:
	_shake_t = 0.34
	_shake_mag = 12.0
	_spawn_fx("ring", pos, GateArt.GOLD, 220.0)
	AudioManager.play_sfx("victory")
	_add_score(800 if is_final else 450)
	picked_coins = mini(GameState.GATE_MAX_COINS_PER_RUN, picked_coins + (32 if is_final else 20))
	_hide_boss_bar()
	_check_stage_clear()


func _on_projectile_spawned(data: Dictionary) -> void:
	_projectiles.append(data)


func _on_fx_requested(kind: String, pos: Vector2, col: Color, val: float) -> void:
	_spawn_fx(kind, pos, col, val)


func _spawn_fx(kind: String, pos: Vector2, col: Color, val: float) -> void:
	_fx_list.append({"kind": kind, "pos": pos, "color": col, "val": val, "t": 0.0, "dur": 0.32 if kind != "dust" else 0.28})


func _on_sfx_requested(nm: String, pitch: float) -> void:
	AudioManager.play_sfx(nm, pitch)


func _on_player_hp_changed(cur: int, max_v: int) -> void:
	if _hp_label == null:
		return
	var s: String = ""
	for i in max_v:
		s += "♥" if i < cur else "♡"
	_hp_label.text = s


func _on_player_spirit_changed(val: float, ratio: float) -> void:
	if _spirit_bar != null:
		_spirit_bar.value = clampf(ratio, 0.0, 1.0) * 100.0
	if _spirit_label != null:
		_spirit_label.text = "灵域就绪" if val >= GatePlayer.SPIRIT_MAX else ("灵力 %d" % int(round(val)))
		_spirit_label.label_settings.font_color = GateArt.GOLD if val >= GatePlayer.SPIRIT_MAX else GateArt.CYAN


func _on_boss_hp_changed(cur: int, max_v: int, _ph: int) -> void:
	if _boss_bar != null:
		_boss_bar.max_value = float(maxi(1, max_v))
		_boss_bar.value = float(cur)


func _show_boss_bar(boss: GateBoss) -> void:
	if _boss_panel == null:
		return
	_boss_name_label.text = "%s · %s" % [boss.display_name, boss.title_text]
	_boss_bar.max_value = float(boss.max_hp)
	_boss_bar.value = float(boss.hp)
	var top_t: float = _safe_top + 92.0
	var tw: Tween = create_tween().set_parallel(true)
	tw.tween_property(_boss_panel, "offset_top", top_t, 0.30).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_boss_panel, "offset_bottom", top_t + 80.0, 0.30).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _hide_boss_bar() -> void:
	if _boss_panel == null:
		return
	var tw: Tween = create_tween().set_parallel(true)
	tw.tween_property(_boss_panel, "offset_top", -100.0, 0.24)
	tw.tween_property(_boss_panel, "offset_bottom", -20.0, 0.24)


func _add_score(delta_s: int) -> void:
	score += maxi(0, delta_s)
	_update_score_hud()


func _update_score_hud() -> void:
	if _score_label != null:
		_score_label.text = "得分 %d" % score
	if _combo_label != null:
		_combo_label.text = "连击 ×%d" % combo


func _update_timer_hud() -> void:
	if _timer_label == null:
		return
	var s: int = maxi(0, int(ceil(time_left)))
	var m: int = s / 60
	var r: int = s % 60
	_timer_label.text = "%02d:%02d" % [m, r]
	if time_left <= 30.0:
		var pulse: float = 0.72 + 0.28 * sin(_elapsed * 12.0)
		_timer_label.label_settings.font_color = Color(GateArt.ROSE.r, GateArt.ROSE.g, GateArt.ROSE.b, pulse)
	else:
		_timer_label.label_settings.font_color = GateArt.PAPER_WHITE


func _show_banner(text: String, col: Color, dur: float) -> void:
	if _banner_label == null:
		return
	_banner_label.text = text
	_banner_label.label_settings.font_color = col
	_banner_label.modulate.a = 1.0
	_banner_t = dur


func open_boon_modal() -> void:
	if finished or has_meta("__modal_gate_boon"):
		return
	Engine.time_scale = 1.0
	paused_by_ui = true
	get_tree().paused = true
	var choices: Array[String] = GateBoons.roll_choices(boons, 3)
	if choices.is_empty():
		get_tree().paused = false
		paused_by_ui = false
		var next_st: int = stage_idx + 1
		GameState.save_gate_checkpoint(next_st, hero_key, boons, score)
		_load_stage(next_st, false)
		return
	# 删除右上角关闭按钮，避免玩家误关丢失赐福
	var shell: Dictionary = _solid_modal("灵纹赐福 · 择一入道（第 %d 境已清）" % stage_idx, 900, "gate_boon", false)
	var body: VBoxContainer = shell["body"] as VBoxContainer
	var close_cb: Callable = shell["close"] as Callable
	body.add_child(UIKit.label("倒计时已冻结，请择取一道灵纹并步入第 %d 境（第 %d 周目）：" % [stage_idx + 1, GateLevelBuilder.get_loop(stage_idx + 1)], 15, UIKit.MUTED, true))
	var row: HBoxContainer = UIKit.hbox(16)
	body.add_child(row)
	for cid in choices:
		var c_copy: String = cid
		var col: Color = GateBoons.boon_color(c_copy)
		var school_s: String = GateBoons.boon_school(c_copy)
		var cur_lv: int = GateBoons.get_level(boons, c_copy)
		# 独立立体卡片容器（派系顶条 + 定制灵纹徽章 + 清晰字阶 + 确认按钮）
		var card := PanelContainer.new()
		var card_sb := UIKit.sb(Color(0.075, 0.148, 0.140, 1.0), 16, Color(col.r, col.g, col.b, 0.55), 2, 0)
		card_sb.shadow_color = Color(0, 0, 0, 0.42)
		card_sb.shadow_size = 10
		card_sb.shadow_offset = Vector2(0, 5)
		card.add_theme_stylebox_override("panel", card_sb)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var card_v := UIKit.vbox(0)
		card.add_child(card_v)
		# 派系强调色顶条
		var stripe := ColorRect.new()
		stripe.color = col
		stripe.custom_minimum_size = Vector2(0, 8)
		card_v.add_child(stripe)
		var pad := UIKit.margin(16, 14, 16, 16)
		card_v.add_child(pad)
		var cv := UIKit.vbox(10)
		pad.add_child(cv)
		var top_row := UIKit.hbox(10)
		cv.add_child(top_row)
		var emblem := Control.new()
		emblem.custom_minimum_size = Vector2(48, 48)
		emblem.draw.connect(func(): GateArt.draw_boon_emblem(emblem, Vector2(24, 24), school_s, col))
		top_row.add_child(emblem)
		var meta_col := UIKit.vbox(2)
		meta_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top_row.add_child(meta_col)
		meta_col.add_child(UIKit.label(school_s, 14, col))
		meta_col.add_child(UIKit.label(GateBoons.level_label(cur_lv), 15, GateArt.GOLD))
		var nm_lbl := UIKit.title(GateBoons.boon_name(c_copy), 20, GateArt.PAPER_WHITE)
		cv.add_child(nm_lbl)
		var desc_lbl := UIKit.label(GateBoons.boon_desc(c_copy), 15, UIKit.MUTED, true)
		desc_lbl.custom_minimum_size = Vector2(0, 58)
		cv.add_child(desc_lbl)
		var pick_btn: Button = UIKit.button("领悟此纹", col, true, 16, 46)
		pick_btn.pressed.connect(func():
			GateBoons.apply_boon(boons, c_copy)
			var next_st: int = stage_idx + 1
			GameState.save_gate_checkpoint(next_st, hero_key, boons, score)
			AudioManager.play_sfx("correct", 1.18)
			paused_by_ui = false
			Engine.time_scale = 1.0
			get_tree().paused = false
			close_cb.call()
			_load_stage(next_st, false)
		)
		cv.add_child(pick_btn)
		row.add_child(card)


func _on_player_died() -> void:
	_finish_run("灵力耗尽，已保留检查点进度")


func _open_pause_modal() -> void:
	if finished or paused_by_ui:
		return
	Engine.time_scale = 1.0
	paused_by_ui = true
	get_tree().paused = true
	var shell: Dictionary = _solid_modal("暂停 · 众生之门", 540, "gate_pause", true)
	var body: VBoxContainer = shell["body"] as VBoxContainer
	var close_cb: Callable = shell["close"] as Callable
	body.add_child(UIKit.label("当前已暂停，5 分钟倒计时已冻结。", 16, UIKit.MUTED, true))
	var row: HBoxContainer = UIKit.hbox(12)
	body.add_child(row)
	var resume_btn: Button = UIKit.button("继续挑战", GateArt.CYAN, true, 17, 50)
	resume_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	resume_btn.pressed.connect(func():
		Engine.time_scale = 1.0
		get_tree().paused = false
		paused_by_ui = false
		close_cb.call()
	)
	row.add_child(resume_btn)
	var exit_btn: Button = UIKit.button("结算退出", GateArt.ROSE, false, 17, 50)
	exit_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	exit_btn.pressed.connect(func():
		Engine.time_scale = 1.0
		get_tree().paused = false
		paused_by_ui = false
		close_cb.call()
		_finish_run("已保存检查点并退出")
	)
	row.add_child(exit_btn)


func on_app_resume() -> void:
	Engine.time_scale = 1.0
	if _touch != null:
		_touch.reset_all()
	if paused_by_ui and not finished and is_inside_tree():
		get_tree().paused = true


func handle_back() -> bool:
	if finished:
		navigate.emit("menu", {})
		return true
	if has_meta("__modal_gate_boon"):
		return true
	if has_meta("__modal_gate_pause"):
		var l: Variant = get_meta("__modal_gate_pause")
		if is_instance_valid(l):
			(l as Node).queue_free()
		remove_meta("__modal_gate_pause")
		Engine.time_scale = 1.0
		get_tree().paused = false
		paused_by_ui = false
		return true
	_open_pause_modal()
	return true


func _finish_run(reason: String) -> void:
	if finished:
		return
	finished = true
	Engine.time_scale = 1.0
	get_tree().paused = false
	if _touch != null:
		_touch.reset_all()
		_touch.visible = false
	GameState.save_gate_checkpoint(stage_idx, hero_key, boons, score)
	var remain_i: int = maxi(0, int(round(time_left)))
	var rw: Dictionary = GameState.finish_gate(stage_idx >= 4, score, remain_i, picked_coins, stage_idx)
	AudioManager.play_sfx("victory" if stage_idx >= 4 else "wrong")
	var shell: Dictionary = _solid_modal("众生之门 · 结算", 680, "gate_result", false)
	var body: VBoxContainer = shell["body"] as VBoxContainer
	var close_cb: Callable = shell["close"] as Callable
	body.add_child(UIKit.label(reason, 18, GateArt.GOLD, true))
	var info_txt: String = "抵达 第 %d 境（第 %d 周目） · 评级 %s · 得分 %d" % [
		stage_idx, loop_num, String(rw.get("grade", "C")), score
	]
	body.add_child(UIKit.label(info_txt, 17, GateArt.PAPER_WHITE, true))
	var rw_txt: String = "奖励：金币 +%d（封顶180） · 灵晶 +%d · 灵果 +%d · 碎片 +%d" % [
		int(rw.get("coins", 0)), int(rw.get("gems", 0)), int(rw.get("xp_fruits", 0)), int(rw.get("hero_shards", 0))
	]
	body.add_child(UIKit.label(rw_txt, 15, GateArt.CYAN, true))
	var btns: HBoxContainer = UIKit.hbox(12)
	body.add_child(btns)
	var retry_btn: Button = UIKit.button("再用 1 张门钥继续（余 %d）" % GameState.gate_tickets, GateArt.GOLD, false, 15, 52)
	retry_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	retry_btn.pressed.connect(func():
		if not GameState.consume_gate_ticket():
			GameState.toast.emit("门钥不足，请回主页兑换", GateArt.GOLD)
			return
		close_cb.call()
		navigate.emit("gate", {"hero": hero_key, "stage": stage_idx, "boons": boons.duplicate(), "score": score})
	)
	btns.add_child(retry_btn)
	var home_btn: Button = UIKit.button("返回主界面", GateArt.CYAN, true, 16, 52)
	home_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	home_btn.pressed.connect(func():
		close_cb.call()
		navigate.emit("menu", {})
	)
	btns.add_child(home_btn)


func _draw_parallax_bg() -> void:
	var vp: Vector2 = get_viewport_rect().size
	var cam_x: float = _camera.position.x if _camera != null else 640.0
	var pal: Dictionary = _level_data.get("palette", GateArt.loop_palette(loop_num, biome_idx)) as Dictionary
	var bg_tint: Color = pal.get("bg_tint", Color(0.70, 0.78, 0.76, 1.0)) as Color
	# 底层：手绘原画（轻微水平视差 0.08，柔暗调色不抢主体）
	var bg_tex: Texture2D = GateArt.biome_bg_tex(biome_idx)
	if bg_tex != null:
		var pan: float = fmod(-cam_x * 0.08, 120.0)
		_bg_canvas.draw_texture_rect(bg_tex, Rect2(pan - 60.0, -10.0, vp.x + 180.0, vp.y + 20.0), false, bg_tint)
	else:
		_bg_canvas.draw_rect(Rect2(Vector2.ZERO, vp), pal.get("sky", GateArt.INK_GREEN) as Color)
	# 氛围渐暗遮罩，突出前景角色与刀光
	_bg_canvas.draw_rect(Rect2(Vector2.ZERO, vp), Color(0.02, 0.05, 0.05, 0.24))

	# 视差层 1：柔化多层天空云霞（区分周目色温，无硬边椭圆）
	var cloud_c: Color = pal.get("cloud", Color(0.70, 0.88, 0.84, 0.08)) as Color
	var coff: float = fmod(-cam_x * 0.10 + _elapsed * 6.0, 560.0)
	for i in 4:
		var cx: float = coff + float(i - 1) * 560.0
		var cy: float = 128.0 + sin(float(i) * 2.1) * 26.0
		_bg_canvas.draw_rect(Rect2(cx - 220.0, cy - 28.0, 440.0, 56.0), Color(cloud_c.r, cloud_c.g, cloud_c.b, cloud_c.a * 0.28))
		_bg_canvas.draw_rect(Rect2(cx - 150.0, cy - 16.0, 300.0, 32.0), Color(cloud_c.r, cloud_c.g, cloud_c.b, cloud_c.a * 0.36))

	# 视差层 2：平滑远山墨影
	var hill_c: Color = pal.get("hill", Color(0.055, 0.115, 0.105, 0.56)) as Color
	var hpts := PackedVector2Array([Vector2(-20, vp.y)])
	var step_h: float = 64.0
	var cnt_h: int = int(vp.x / step_h) + 3
	for i in cnt_h:
		var hx: float = float(i) * step_h - 20.0
		var sample_x: float = hx + cam_x * 0.18
		var hy: float = 418.0 + sin(sample_x * 0.0042) * 52.0 + cos(sample_x * 0.011) * 18.0
		hpts.append(Vector2(hx, hy))
	hpts.append(Vector2(vp.x + 80.0, vp.y))
	_bg_canvas.draw_colored_polygon(hpts, Color(hill_c.r, hill_c.g, hill_c.b, hill_c.a * 0.62))

	# 视差层 3：中景竹林 / 飞檐 / 玄冰柱剪影
	var pil_c: Color = pal.get("pillar", Color(0.07, 0.155, 0.135, 0.36)) as Color
	var off2: float = fmod(-cam_x * 0.32, 280.0)
	for i in 7:
		var tx: float = off2 + float(i - 1) * 280.0
		if biome_idx == 0:
			_bg_canvas.draw_rect(Rect2(tx, 90.0, 14.0, vp.y - 90.0), Color(pil_c.r, pil_c.g, pil_c.b, 0.24))
			_bg_canvas.draw_rect(Rect2(tx - 2.0, 210.0, 18.0, 4.0), Color(pil_c.r, pil_c.g, pil_c.b, 0.30))
			_bg_canvas.draw_rect(Rect2(tx - 2.0, 340.0, 18.0, 4.0), Color(pil_c.r, pil_c.g, pil_c.b, 0.30))
		elif biome_idx == 1:
			var ic_pts := PackedVector2Array([
				Vector2(tx, vp.y), Vector2(tx + 12.0, 200.0 + float(i % 2) * 48.0),
				Vector2(tx + 34.0, vp.y),
			])
			_bg_canvas.draw_colored_polygon(ic_pts, Color(pil_c.r, pil_c.g, pil_c.b, 0.20))
		else:
			_bg_canvas.draw_rect(Rect2(tx, 160.0, 24.0, vp.y - 160.0), Color(pil_c.r, pil_c.g, pil_c.b, 0.20))
			_bg_canvas.draw_rect(Rect2(tx - 14.0, 152.0, 52.0, 10.0), Color(pil_c.r, pil_c.g, pil_c.b, 0.24))

	# 流动水墨薄雾层（低透明度柔和水平渐变带，告别硬边椭圆贴片）
	var haze_c: Color = pal.get("haze", Color(0.62, 0.84, 0.78, 0.16)) as Color
	var drift: float = sin(_elapsed * 0.4) * 10.0
	for k in 5:
		var band_y: float = 410.0 + float(k) * 26.0 + drift * (0.4 + float(k) * 0.1)
		var band_a: float = haze_c.a * (0.14 + float(k) * 0.08)
		_bg_canvas.draw_rect(Rect2(0.0, band_y, vp.x, 34.0), Color(haze_c.r, haze_c.g, haze_c.b, band_a))


func _draw_level() -> void:
	var pal: Dictionary = _level_data.get("palette", {}) as Dictionary
	var acc: Color = pal.get("accent", GateArt.CYAN) as Color
	var g_y: float = float(_level_data.get("ground_y", 540.0))
	var solids: Array = _level_data.get("solid_rects", []) as Array
	for s_v in solids:
		var sd: Dictionary = s_v as Dictionary
		var r: Rect2 = sd["rect"] as Rect2
		var style: String = String(sd.get("style", "ground"))
		if style == "wall":
			_level_canvas.draw_rect(r, GateArt.INK_DARK)
			continue
		# 实体化厚岩土/青石断层纹理与深色渐变
		var top_col: Color = Color(0.10, 0.16, 0.14) if biome_idx == 0 else (Color(0.10, 0.16, 0.22) if biome_idx == 1 else Color(0.12, 0.14, 0.18))
		var deep_col: Color = Color(0.035, 0.055, 0.055)
		_level_canvas.draw_rect(r, deep_col)
		_level_canvas.draw_rect(Rect2(r.position.x, r.position.y, r.size.x, minf(56.0, r.size.y)), top_col)
		_level_canvas.draw_rect(Rect2(r.position.x, r.position.y + 56.0, r.size.x, minf(68.0, maxf(0.0, r.size.y - 56.0))), top_col.darkened(0.36))
		# 青石砖接缝纹理
		var bx: float = maxf(0.0, r.position.x)
		while bx < r.end.x:
			_level_canvas.draw_rect(Rect2(bx + 2.0, r.position.y + 14.0, 74.0, 26.0), top_col.lightened(0.06), false, 1.4)
			_level_canvas.draw_rect(Rect2(bx + 36.0, r.position.y + 42.0, 74.0, 28.0), top_col.darkened(0.18), false, 1.4)
			bx += 84.0
		# 顶层草皮 / 青石镶边
		var rim_c: Color = Color(0.24, 0.56, 0.42) if biome_idx == 0 else (Color(0.46, 0.72, 0.88) if biome_idx == 1 else Color(0.56, 0.52, 0.36))
		_level_canvas.draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 12.0), rim_c)
		_level_canvas.draw_line(r.position, r.position + Vector2(r.size.x, 0.0), acc.lightened(0.12), 2.5)
		# 垂挂藤蔓（青林）或冰挂（玄冰）
		if style == "ground":
			var vx: float = 140.0
			while vx < r.end.x:
				var vlen: float = 24.0 + fmod(vx * 0.13, 28.0)
				var vcol: Color = Color(0.20, 0.44, 0.32, 0.78) if biome_idx == 0 else (Color(0.62, 0.86, 1.0, 0.65) if biome_idx == 1 else Color(0.76, 0.66, 0.42, 0.45))
				_level_canvas.draw_line(Vector2(vx, r.position.y + 10.0), Vector2(vx + sin(vx * 0.1) * 4.0, r.position.y + vlen), vcol, 3.0, true)
				vx += 130.0

	# 实体化古风木纹 / 青玉踏板（带下投影与榫头镶边）
	var oneways: Array = _level_data.get("oneway_rects", []) as Array
	for o_v in oneways:
		var od: Dictionary = o_v as Dictionary
		var r: Rect2 = od["rect"] as Rect2
		_draw_solid_platform(r, biome_idx, acc)

	var mps: Array = _level_data.get("moving_plats", []) as Array
	for mp_v in mps:
		var mp: Dictionary = mp_v as Dictionary
		var body: AnimatableBody2D = mp["body"] as AnimatableBody2D
		var sz: Vector2 = mp["size"] as Vector2
		if is_instance_valid(body):
			_draw_solid_platform(Rect2(body.position - sz * 0.5, sz), 2, GateArt.GOLD)

	# 实体冷光金属尖刺机关（底部暗红警示光晕 + 双面高光铁刺）
	var hz: Array = _level_data.get("hazards", []) as Array
	for h_v in hz:
		var h: Dictionary = h_v as Dictionary
		var r: Rect2 = h["rect"] as Rect2
		var is_ice: bool = String(h["kind"]) == "ice_spike"
		_level_canvas.draw_rect(Rect2(r.position.x - 4.0, r.end.y - 8.0, r.size.x + 8.0, 12.0), Color(0.85, 0.18, 0.24, 0.26))
		_level_canvas.draw_rect(Rect2(r.position.x, r.end.y - 7.0, r.size.x, 7.0), Color(0.16, 0.18, 0.22))
		var cnt: int = maxi(1, int(r.size.x / 24.0))
		for k in cnt:
			var x0: float = r.position.x + float(k) * 24.0
			var tip := Vector2(x0 + 12.0, r.position.y - 2.0)
			var bl := Vector2(x0 + 2.0, r.end.y - 5.0)
			var mid_b := Vector2(x0 + 12.0, r.end.y - 5.0)
			var br := Vector2(x0 + 22.0, r.end.y - 5.0)
			var left_c: Color = Color(0.74, 0.92, 1.0) if is_ice else Color(0.78, 0.84, 0.90)
			var right_c: Color = Color(0.32, 0.54, 0.70) if is_ice else Color(0.28, 0.34, 0.40)
			_level_canvas.draw_colored_polygon(PackedVector2Array([bl, tip, mid_b]), left_c)
			_level_canvas.draw_colored_polygon(PackedVector2Array([mid_b, tip, br]), right_c)
			_level_canvas.draw_polyline(PackedVector2Array([bl, tip, br]), Color(0.05, 0.08, 0.10), 1.6, true)

	# 终点牌坊灵门
	var px: float = float(_level_data.get("portal_x", 2200.0))
	_level_canvas.draw_rect(Rect2(px - 52.0, g_y - 128.0, 12.0, 128.0), Color(0.14, 0.16, 0.16))
	_level_canvas.draw_rect(Rect2(px + 40.0, g_y - 128.0, 12.0, 128.0), Color(0.14, 0.16, 0.16))
	_level_canvas.draw_rect(Rect2(px - 66.0, g_y - 138.0, 132.0, 16.0), Color(0.18, 0.24, 0.22))
	var pcol: Color = GateArt.GOLD if portal_open else Color(0.45, 0.58, 0.58, 0.36)
	_level_canvas.draw_arc(Vector2(px, g_y - 68.0), 42.0 + (sin(_elapsed * 6.0) * 3.0 if portal_open else 0.0), 0.0, TAU, 28, pcol, 4.0 if portal_open else 2.0, true)
	if portal_open:
		_level_canvas.draw_circle(Vector2(px, g_y - 68.0), 30.0, Color(GateArt.GOLD.r, GateArt.GOLD.g, GateArt.GOLD.b, 0.28))

	# 拾取物
	var pks: Array = _level_data.get("pickups", []) as Array
	for pk_v in pks:
		var pk: Dictionary = pk_v as Dictionary
		if bool(pk["collected"]):
			continue
		var p: Vector2 = pk["pos"] as Vector2
		var bob: float = sin(_elapsed * 4.5 + p.x * 0.02) * 4.0
		var kind: String = String(pk["kind"])
		if kind == "coin":
			_level_canvas.draw_circle(p + Vector2(0, bob), 11.0, GateArt.GOLD)
			_level_canvas.draw_arc(p + Vector2(0, bob), 11.0, 0.0, TAU, 16, GateArt.PAPER_WHITE, 1.8, true)
		elif kind == "fruit":
			_level_canvas.draw_circle(p + Vector2(0, bob), 13.0, GateArt.CYAN)
			_level_canvas.draw_circle(p + Vector2(-3, bob - 3), 4.5, GateArt.PAPER_WHITE)


func _draw_solid_platform(r: Rect2, style_biome: int, acc: Color) -> void:
	# 下投影
	_level_canvas.draw_rect(Rect2(r.position.x + 6.0, r.position.y + 8.0, r.size.x, r.size.y), Color(0, 0, 0, 0.34))
	# 实体板身
	var body_c: Color = Color(0.24, 0.17, 0.12) if style_biome == 0 else (Color(0.20, 0.36, 0.44) if style_biome == 1 else Color(0.16, 0.28, 0.25))
	_level_canvas.draw_rect(r, body_c)
	# 木纹 / 青玉条纹
	var sx: float = r.position.x + 18.0
	while sx < r.end.x - 16.0:
		_level_canvas.draw_line(Vector2(sx, r.position.y + 6.0), Vector2(sx, r.end.y - 4.0), body_c.darkened(0.28), 1.6)
		sx += 36.0
	# 顶部镶边与底部厚度暗线
	_level_canvas.draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 5.0), acc.lerp(body_c, 0.35))
	_level_canvas.draw_rect(r, Color(0.04, 0.07, 0.07), false, 1.8)
	# 两端雕饰榫头
	_level_canvas.draw_rect(Rect2(r.position.x - 4.0, r.position.y - 1.0, 10.0, r.size.y + 2.0), body_c.lightened(0.12))
	_level_canvas.draw_rect(Rect2(r.end.x - 6.0, r.position.y - 1.0, 10.0, r.size.y + 2.0), body_c.lightened(0.12))


func _draw_fx_and_items() -> void:
	for fc_v in _frost_clouds:
		var fc: Dictionary = fc_v as Dictionary
		var ratio: float = 1.0 - clampf(float(fc["t"]) / maxf(0.01, float(fc["dur"])), 0.0, 1.0)
		_fx_canvas.draw_circle(fc["pos"] as Vector2, 74.0, Color(GateArt.ICE_BLUE.r, GateArt.ICE_BLUE.g, GateArt.ICE_BLUE.b, ratio * 0.28))
	for pr_v in _projectiles:
		var pr: Dictionary = pr_v as Dictionary
		var p: Vector2 = pr["pos"] as Vector2
		var col: Color = pr["color"] as Color
		var rad: float = float(pr["radius"])
		_fx_canvas.draw_circle(p, rad * 1.15, Color(col.r, col.g, col.b, 0.28))
		_fx_canvas.draw_circle(p, rad * 0.65, col)
		_fx_canvas.draw_circle(p, rad * 0.28, GateArt.PAPER_WHITE)
	for fx_v in _fx_list:
		var fx: Dictionary = fx_v as Dictionary
		var p_ratio: float = clampf(float(fx["t"]) / maxf(0.01, float(fx["dur"])), 0.0, 1.0)
		var pos: Vector2 = fx["pos"] as Vector2
		var col: Color = fx["color"] as Color
		var alpha: float = 1.0 - p_ratio
		var kind: String = String(fx["kind"])
		if kind == "ring":
			_fx_canvas.draw_arc(pos, float(fx["val"]) * (0.3 + 0.7 * p_ratio), 0.0, TAU, 28, Color(col.r, col.g, col.b, alpha), 3.6 * alpha + 1.0, true)
		elif kind == "slash":
			var d_val: float = float(fx["val"])
			var dir_i: int = 1 if d_val >= 0.0 else -1
			GateArt.draw_slash_arc(_fx_canvas, pos, 56.0 * maxf(0.85, absf(d_val)), dir_i, col, alpha)
		elif kind == "bolt":
			_fx_canvas.draw_line(pos + Vector2(-8, -160), pos + Vector2(6, -60), Color(col.r, col.g, col.b, alpha), 5.0, true)
			_fx_canvas.draw_line(pos + Vector2(6, -60), pos + Vector2(0, 20), Color(GateArt.PAPER_WHITE.r, GateArt.PAPER_WHITE.g, GateArt.PAPER_WHITE.b, alpha), 3.0, true)
		elif kind == "dust":
			var sc: float = float(fx["val"])
			for j in 3:
				var dx: float = (float(j) - 1.0) * 14.0 * sc + p_ratio * (float(j) - 1.0) * 18.0
				_fx_canvas.draw_circle(pos + Vector2(dx, -p_ratio * 10.0), (8.0 + float(j % 2) * 3.0) * sc * (1.0 - p_ratio * 0.45), Color(0.76, 0.86, 0.82, alpha * 0.46))


func _draw_weather() -> void:
	for wp_v in _weather_particles:
		var wp: Dictionary = wp_v as Dictionary
		var kind: String = String(wp["kind"])
		var p: Vector2 = wp["pos"] as Vector2
		var sz: float = float(wp["sz"])
		if kind == "rain":
			_weather_canvas.draw_line(p, p + Vector2(-5.0, sz), Color(0.76, 0.90, 0.92, 0.28), 1.4, true)
		elif kind == "leaf":
			var ang: float = float(wp["phase"])
			_weather_canvas.draw_line(p, p + Vector2(cos(ang) * sz * 1.4, sin(ang) * sz), Color(0.38, 0.72, 0.50, 0.70), 2.4, true)
		elif kind == "snow":
			_weather_canvas.draw_circle(p, sz, Color(0.88, 0.95, 1.0, 0.58))
		else:
			var glow_a: float = 0.35 + 0.45 * sin(float(wp["phase"]))
			_weather_canvas.draw_circle(p, sz * 1.8, Color(GateArt.CYAN.r, GateArt.CYAN.g, GateArt.CYAN.b, glow_a * 0.28))
			_weather_canvas.draw_circle(p, sz * 0.7, Color(GateArt.GOLD.r, GateArt.GOLD.g, GateArt.GOLD.b, glow_a))
	for rp_v in _ripples:
		var rp: Dictionary = rp_v as Dictionary
		var pr: float = clampf(float(rp["t"]) / maxf(0.01, float(rp["dur"])), 0.0, 1.0)
		var pos: Vector2 = rp["pos"] as Vector2
		GateArt.draw_ink_blob(_weather_canvas, pos, 6.0 + pr * 14.0, 2.0 + pr * 3.0, Color(0, 0, 0, 0), Color(0.78, 0.94, 0.92, (1.0 - pr) * 0.45))


func _draw_focus_overlays() -> void:
	var vp: Vector2 = get_viewport_rect().size
	# 「灵反」短暂压暗焦点 + 锐利青金环纹（不糊住人物姿态）
	if _parry_focus_t > 0.0:
		var pa: float = clampf(_parry_focus_t / 0.26, 0.0, 1.0)
		_iai_canvas.draw_rect(Rect2(Vector2.ZERO, vp), Color(0.02, 0.05, 0.05, pa * 0.26))
		var sp: Vector2 = _parry_focus_pos - (_camera.position - vp * 0.5) if _camera != null else vp * 0.5
		_iai_canvas.draw_arc(sp, 44.0 + (1.0 - pa) * 90.0, 0.0, TAU, 36, Color(GateArt.CYAN.r, GateArt.CYAN.g, GateArt.CYAN.b, pa * 0.85), 2.8, true)
		_iai_canvas.draw_arc(sp, 32.0 + (1.0 - pa) * 62.0, -0.9, 2.4, 24, Color(GateArt.GOLD.r, GateArt.GOLD.g, GateArt.GOLD.b, pa * 0.95), 2.4, true)
	# 「灵域终结」切屏墨线特效
	if _iai_t > 0.0:
		var alpha: float = clampf(_iai_t * 2.0, 0.0, 1.0)
		_iai_canvas.draw_rect(Rect2(Vector2.ZERO, vp), Color(0.02, 0.04, 0.04, alpha * 0.52))
		_iai_canvas.draw_line(Vector2(0.0, vp.y * 0.68), Vector2(vp.x, vp.y * 0.24), Color(GateArt.GOLD.r, GateArt.GOLD.g, GateArt.GOLD.b, alpha), 10.0 * alpha + 2.0, true)
		_iai_canvas.draw_line(Vector2(0.0, vp.y * 0.68), Vector2(vp.x, vp.y * 0.24), Color(1, 1, 1, alpha), 3.6 * alpha + 1.0, true)
		_iai_canvas.draw_line(Vector2(vp.x * 0.1, vp.y * 0.18), Vector2(vp.x * 0.92, vp.y * 0.78), Color(GateArt.CYAN.r, GateArt.CYAN.g, GateArt.CYAN.b, alpha * 0.82), 5.0 * alpha + 1.0, true)
