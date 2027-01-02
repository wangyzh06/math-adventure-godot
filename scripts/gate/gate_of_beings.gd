class_name GateOfBeings
extends Control
## 「众生之门」《罗小黑战记》灵质动作 + 无限循环主控制器。
## 限时 5:00（严格在 _physics_process 扣减，随 SceneTree 暂停冻结；严禁阻塞 await）。

signal navigate(target: String, args: Dictionary)

const TIME_LIMIT_SEC: float = 300.0
const ULT_DUR: float = 1.28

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
var _shock_rect: ColorRect = null
var _shock_mat: ShaderMaterial = null
var _iai_canvas: Node2D
var _iai_add_canvas: Node2D = null
var _iai_top_canvas: Node2D = null
var _iai_text_canvas: Node2D = null
var _ult_portrait_actor: UltPortraitActor = null
var _iai_t: float = 0.0
var _ult_active: bool = false
var _ult_t: float = 0.0
var _ult_impact_done: bool = false
var _ult_hero: String = "xiaohei_human"
var _ult_move_name: String = ""
var _ult_portrait: Texture2D = null
var _ult_origin: Vector2 = Vector2(640.0, 360.0)
var _ult_pos_snapshot: Vector2 = Vector2.ZERO
var _ult_enemy_screen_pts: Array[Vector2] = []
var _ult_swords: Array[Dictionary] = []
var _ult_slashes: Array[Dictionary] = []
var _ult_sparks: Array[Dictionary] = []
var _ult_shards: Array[Dictionary] = []
var _ult_rifts: Array[Dictionary] = []
var _ult_mist: Array[Dictionary] = []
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
var _heal_orbs: Array[Dictionary] = []
var _float_texts: Array[Dictionary] = []
var _weather_particles: Array[Dictionary] = []
var _ripples: Array[Dictionary] = []
var _sfx_last_ms: Dictionary = {}
var _modal_active_count: int = 0
var _cam_y: float = 360.0
var _cam_lock_active: bool = false
var _hp_cur_disp: int = 120
var _hp_max_disp: int = 120
var _hp_trail_val: float = 120.0
var _hp_trail_delay: float = 0.0

# HUD
var _hud_layer: CanvasLayer
var _hud_root: Control = null
var _avatar_ctrl: Control = null
var _hero_avatar_tex: Texture2D = null
var _boon_bar_ctrl: Control = null
var _top_bar: MarginContainer
var _hp_bar_ctrl: Control
var _hp_num_label: Label
var _boon_label: Label
var _spirit_bar: ProgressBar
var _spirit_label: Label
var _timer_label: Label
var _score_label: Label
var _combo_label: Label
var _realm_label: Label
var _progress_bar_ctrl: Control
var _boss_panel: PanelContainer
var _boss_name_label: Label
var _boss_bar: ProgressBar
var _banner_label: Label
var _banner_t: float = 0.0
var _portal_guide_lbl: Control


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
	_clear_ult_state()
	Engine.time_scale = 1.0
	get_tree().paused = false
	if _touch != null:
		_touch.reset_all()
	if main != null and main.has_method("set_drag_scroll_enabled"):
		main.call("set_drag_scroll_enabled", true)


func _set_hud_ult_fade(alpha: float) -> void:
	var a: float = clampf(alpha, 0.0, 1.0)
	if _hud_root != null and is_instance_valid(_hud_root):
		_hud_root.modulate.a = a
	if _touch != null and is_instance_valid(_touch) and _touch._root != null and is_instance_valid(_touch._root):
		_touch._root.modulate.a = a


func _clear_ult_state() -> void:
	_ult_active = false
	_ult_t = 0.0
	_iai_t = 0.0
	_ult_impact_done = false
	_ult_swords.clear()
	_ult_slashes.clear()
	_ult_sparks.clear()
	_ult_shards.clear()
	_ult_rifts.clear()
	_ult_mist.clear()
	_ult_enemy_screen_pts.clear()
	_shake_t = 0.0
	_shake_mag = 0.0
	_set_hud_ult_fade(1.0)
	if _shock_rect != null and is_instance_valid(_shock_rect):
		_shock_rect.visible = false
	if _iai_add_canvas != null and is_instance_valid(_iai_add_canvas):
		_iai_add_canvas.queue_redraw()
	if _ult_portrait_actor != null and is_instance_valid(_ult_portrait_actor):
		_ult_portrait_actor.queue_free()
		_ult_portrait_actor = null
	if _iai_text_canvas != null and is_instance_valid(_iai_text_canvas):
		_iai_text_canvas.queue_redraw()
	if _iai_top_canvas != null and is_instance_valid(_iai_top_canvas):
		_iai_top_canvas.queue_redraw()
	if _iai_canvas != null and is_instance_valid(_iai_canvas):
		_iai_canvas.queue_redraw()
	if _player != null and is_instance_valid(_player):
		_player.cinematic_invuln = false
	if _camera != null and is_instance_valid(_camera):
		_camera.offset = Vector2.ZERO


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
		_top_bar.offset_bottom = _safe_top + 102.0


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

	# 灵域终结特效层：高于 HUD (18) 与触控层 (20)，低于弹窗/暂停层 (60)
	# 层序：暗幕/裂隙/墨雾(_iai_canvas) → Shader扭曲波纹(_shock_rect) → 加法混合剑光/星芒(_iai_add_canvas) → 切入立绘与书法大字(_iai_top_canvas)
	_iai_layer = CanvasLayer.new()
	_iai_layer.name = "DomainFinishLayer"
	_iai_layer.layer = 40
	_iai_layer.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_iai_layer)

	_iai_canvas = Node2D.new()
	_iai_canvas.name = "UltBaseCanvas"
	_iai_canvas.draw.connect(_draw_focus_overlays)
	_iai_layer.add_child(_iai_canvas)

	_shock_rect = ColorRect.new()
	_shock_rect.name = "UltShockwaveRect"
	_shock_rect.color = Color.WHITE
	_shock_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shock_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shock_rect.visible = false
	if ResourceLoader.exists("res://assets/shaders/shockwave.gdshader"):
		_shock_mat = ShaderMaterial.new()
		_shock_mat.shader = load("res://assets/shaders/shockwave.gdshader") as Shader
		_shock_mat.set_shader_parameter("u_size", Vector2(1280.0, 720.0))
		_shock_mat.set_shader_parameter("u_center", Vector2(0.5, 0.5))
		_shock_mat.set_shader_parameter("u_progress", 0.0)
		_shock_mat.set_shader_parameter("u_intensity", 1.15)
		_shock_mat.set_shader_parameter("u_color", Vector3(GateArt.CYAN.r, GateArt.CYAN.g, GateArt.CYAN.b))
		_shock_rect.material = _shock_mat
	_iai_layer.add_child(_shock_rect)

	_iai_add_canvas = Node2D.new()
	_iai_add_canvas.name = "UltAdditiveCanvas"
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_iai_add_canvas.material = add_mat
	_iai_add_canvas.draw.connect(_draw_ult_additive)
	_iai_layer.add_child(_iai_add_canvas)

	_iai_top_canvas = Node2D.new()
	_iai_top_canvas.name = "UltTopBandCanvas"
	_iai_top_canvas.draw.connect(_draw_ult_cutin_top)
	_iai_layer.add_child(_iai_top_canvas)

	_iai_text_canvas = Node2D.new()
	_iai_text_canvas.name = "UltCutinTextCanvas"
	_iai_text_canvas.z_index = 4
	_iai_text_canvas.draw.connect(_draw_ult_cutin_text)
	_iai_layer.add_child(_iai_text_canvas)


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
	_cam_lock_active = false
	_cam_y = 360.0
	_shake_t = 0.0
	_shake_mag = 0.0
	_projectiles.clear()
	_frost_clouds.clear()
	_fx_list.clear()
	_heal_orbs.clear()
	_float_texts.clear()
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
	_camera.limit_left = 0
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
	_player.set_assist_target_fn(_find_assist_target)
	if keep_hp > 0:
		_player.hp = mini(_player.max_hp, keep_hp)
		_player.spirit = clampf(keep_spirit, 0.0, GatePlayer.SPIRIT_MAX)
		# 每通关一境自动回复 35% 最大生命（含青露归元额外 15%）
		_player.on_stage_clear_heal()
		_hp_trail_val = float(_player.hp)
		_hp_trail_delay = 0.0
		_on_player_hp_changed(_player.hp, _player.max_hp)
		_on_player_spirit_changed(_player.spirit, _player.spirit / GatePlayer.SPIRIT_MAX)
	else:
		_hp_trail_val = float(_player.hp)
		_hp_trail_delay = 0.0
		_on_player_hp_changed(_player.hp, _player.max_hp)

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
	if _boon_bar_ctrl != null:
		_boon_bar_ctrl.queue_redraw()
	if _avatar_ctrl != null:
		_avatar_ctrl.queue_redraw()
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
	_hud_root = Control.new()
	_hud_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_layer.add_child(_hud_root)

	_top_bar = UIKit.margin(int(round(_safe_left)), int(round(_safe_top)), int(round(_safe_right)), 0)
	_top_bar.anchor_left = 0.0
	_top_bar.anchor_right = 1.0
	_top_bar.anchor_top = 0.0
	_top_bar.anchor_bottom = 0.0
	_top_bar.offset_bottom = _safe_top + 102.0
	_top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_root.add_child(_top_bar)

	var av_path: String = "res://assets/images/%s_idle.png" % hero_key
	if ResourceLoader.exists(av_path):
		_hero_avatar_tex = load(av_path) as Texture2D
	else:
		var ult_fb: String = "res://assets/images/ult_%s.png" % hero_key
		_hero_avatar_tex = (load(ult_fb) as Texture2D) if ResourceLoader.exists(ult_fb) else null

	var row: HBoxContainer = UIKit.hbox(12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_bar.add_child(row)

	var left_p: PanelContainer = UIKit.panel(Color(0.048, 0.112, 0.105, 0.94), 18, GateArt.CYAN, 0, 10)
	left_p.custom_minimum_size = Vector2(468, 0)
	left_p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(left_p)
	var left_h: HBoxContainer = UIKit.hbox(10)
	left_h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_p.add_child(left_h)

	# 圆形国风边框角色头像槽
	_avatar_ctrl = Control.new()
	_avatar_ctrl.name = "HeroAvatarSlot"
	_avatar_ctrl.custom_minimum_size = Vector2(58, 58)
	_avatar_ctrl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_avatar_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_avatar_ctrl.draw.connect(_draw_hero_avatar)
	left_h.add_child(_avatar_ctrl)

	var lv: VBoxContainer = UIKit.vbox(4)
	lv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_h.add_child(lv)
	var lhead: HBoxContainer = UIKit.hbox(8)
	lv.add_child(lhead)
	var meta_d: Dictionary = GameData.hero(hero_key)
	lhead.add_child(UIKit.label(String(meta_d.get("short", "小黑")), 16, GateArt.PAPER_WHITE))
	_hp_bar_ctrl = Control.new()
	_hp_bar_ctrl.custom_minimum_size = Vector2(246, 20)
	_hp_bar_ctrl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hp_bar_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hp_bar_ctrl.draw.connect(_draw_hp_bar)
	lhead.add_child(_hp_bar_ctrl)
	_hp_num_label = UIKit.label("120 / 120", 14, GateArt.PAPER_WHITE)
	_hp_num_label.custom_minimum_size = Vector2(76, 0)
	_hp_num_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lhead.add_child(_hp_num_label)
	var srow: HBoxContainer = UIKit.hbox(8)
	lv.add_child(srow)
	_spirit_bar = UIKit.progress(0.0, 100.0, GateArt.CYAN, 9, false)
	_spirit_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	srow.add_child(_spirit_bar)
	_spirit_label = UIKit.label("灵力 0", 13, GateArt.CYAN)
	srow.add_child(_spirit_label)
	var brow: HBoxContainer = UIKit.hbox(6)
	brow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lv.add_child(brow)
	_boon_label = UIKit.label("灵纹 0", 12, GateArt.GOLD)
	brow.add_child(_boon_label)
	_boon_bar_ctrl = Control.new()
	_boon_bar_ctrl.name = "MiniBoonBar"
	_boon_bar_ctrl.custom_minimum_size = Vector2(180, 18)
	_boon_bar_ctrl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_boon_bar_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boon_bar_ctrl.draw.connect(_draw_mini_boon_bar)
	brow.add_child(_boon_bar_ctrl)

	var mid_p: PanelContainer = UIKit.panel(Color(0.048, 0.112, 0.105, 0.94), 18, GateArt.GOLD, 0, 8)
	mid_p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid_p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(mid_p)
	var mv: VBoxContainer = UIKit.vbox(2)
	mid_p.add_child(mv)
	_timer_label = UIKit.title("05:00", 26, GateArt.PAPER_WHITE)
	_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mv.add_child(_timer_label)
	_realm_label = UIKit.label("第 1 境 · 第 1 周目 · 青林夜雨", 13, GateArt.CYAN)
	_realm_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mv.add_child(_realm_label)
	_progress_bar_ctrl = Control.new()
	_progress_bar_ctrl.name = "StageProgressBar"
	_progress_bar_ctrl.custom_minimum_size = Vector2(240, 24)
	_progress_bar_ctrl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_progress_bar_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_progress_bar_ctrl.draw.connect(_draw_stage_progress)
	mv.add_child(_progress_bar_ctrl)

	var right_p: PanelContainer = UIKit.panel(Color(0.048, 0.112, 0.105, 0.94), 18, GateArt.CYAN, 0, 10)
	right_p.custom_minimum_size = Vector2(262, 0)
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
	_hud_root.add_child(_boss_panel)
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
	_hud_root.add_child(_banner_label)

	# 清关后右侧边缘「灵门已开 →」引导指示器
	_portal_guide_lbl = Control.new()
	_portal_guide_lbl.anchor_left = 1.0
	_portal_guide_lbl.anchor_right = 1.0
	_portal_guide_lbl.anchor_top = 0.46
	_portal_guide_lbl.anchor_bottom = 0.46
	_portal_guide_lbl.offset_left = -168.0
	_portal_guide_lbl.offset_right = -18.0
	_portal_guide_lbl.offset_top = -24.0
	_portal_guide_lbl.offset_bottom = 24.0
	_portal_guide_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portal_guide_lbl.visible = false
	_portal_guide_lbl.draw.connect(_draw_portal_guide)
	_hud_root.add_child(_portal_guide_lbl)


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

	if _ult_active:
		_ult_t += delta
		_update_ult_particles(delta)
		# 平滑淡隐 HUD 与触控层至 <= 0.12，绝不遮挡或被大招横切
		var hud_a: float = 1.0
		if _ult_t < 0.14:
			hud_a = lerpf(1.0, 0.08, _ult_t / 0.14)
		elif _ult_t > ULT_DUR - 0.24:
			hud_a = lerpf(0.08, 1.0, clampf((_ult_t - (ULT_DUR - 0.24)) / 0.24, 0.0, 1.0))
		else:
			hud_a = 0.08
		_set_hud_ult_fade(hud_a)
		if _shock_rect != null and _shock_mat != null and _ult_hero == "xiaohei_human":
			if _ult_t >= 0.26 and _ult_t <= 1.16:
				_shock_rect.visible = true
				var sw_p: float = clampf((_ult_t - 0.26) / 0.88, 0.0, 1.0)
				_shock_mat.set_shader_parameter("u_progress", sw_p)
				_shock_mat.set_shader_parameter("u_intensity", 0.78 * (1.0 - sw_p * 0.30))
			else:
				_shock_rect.visible = false
		elif _shock_rect != null:
			_shock_rect.visible = false
		if not _ult_impact_done and _ult_t >= 0.42:
			_apply_ult_impact()
		if _ult_t >= ULT_DUR:
			_clear_ult_state()
		if _iai_canvas != null:
			_iai_canvas.queue_redraw()
		if _iai_add_canvas != null:
			_iai_add_canvas.queue_redraw()
		if _iai_top_canvas != null:
			_iai_top_canvas.queue_redraw()
		if _iai_text_canvas != null:
			_iai_text_canvas.queue_redraw()
		if _ult_portrait_actor != null and is_instance_valid(_ult_portrait_actor):
			_ult_portrait_actor.tick(delta)
			_ult_portrait_actor.visible = _ult_t < 0.88
		if _shake_t > 0.0 and _camera != null:
			_shake_t = maxf(0.0, _shake_t - delta)
			_camera.offset = Vector2(sin(_elapsed * 78.0), cos(_elapsed * 69.0)) * _shake_mag * clampf(_shake_t * 3.0, 0.0, 1.0)
		elif _camera != null:
			_camera.offset = Vector2.ZERO
		if _progress_bar_ctrl != null:
			_progress_bar_ctrl.queue_redraw()
		return
	elif _camera != null and _shake_t <= 0.0:
		_camera.offset = Vector2.ZERO

	# 延迟 0.35s 白色缓冲残血条平滑追落 + 低血量（< 30%）脉冲刷新
	if _hp_trail_val > float(_hp_cur_disp):
		if _hp_trail_delay > 0.0:
			_hp_trail_delay = maxf(0.0, _hp_trail_delay - delta)
		else:
			_hp_trail_val = move_toward(_hp_trail_val, float(_hp_cur_disp), maxf(32.0, float(_hp_max_disp) * 0.65) * delta)
	else:
		_hp_trail_val = float(_hp_cur_disp)
	if _hp_bar_ctrl != null:
		_hp_bar_ctrl.queue_redraw()
	if _progress_bar_ctrl != null:
		_progress_bar_ctrl.queue_redraw()

	# 5 分钟倒计时（严格随 SceneTree 暂停，大招演出期间暂停）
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
	_update_heal_orbs(delta, p_hurt)
	_update_float_texts(delta)
	_update_fx(delta)
	_update_weather(delta)

	var px: float = float(_level_data.get("portal_x", 2200.0))
	if not portal_open:
		_check_stage_clear()
	else:
		if absf(_player.global_position.x - px) < 72.0:
			open_boon_modal()
			return
	if _portal_guide_lbl != null:
		var show_guide: bool = portal_open and (px - _camera.position.x > 520.0)
		_portal_guide_lbl.visible = show_guide
		if show_guide:
			_portal_guide_lbl.queue_redraw()

	# 镜头：微前瞻 + 垂直防抖死区 + 锁屏精英/Boss 房平滑限定 + 克制震屏
	var ww: float = float(_level_data.get("world_width", 2400.0))
	var min_cam_x: float = 640.0
	var max_cam_x: float = maxf(640.0, ww - 640.0)
	var lock_active: bool = false
	if _elite_boss != null and is_instance_valid(_elite_boss) and not _elite_boss.is_dead() and absf(_player.global_position.x - _elite_boss.global_position.x) < 620.0:
		var e_info: Dictionary = _level_data.get("elite_spawn", {}) as Dictionary
		var e_min: float = float(e_info.get("min_x", _elite_boss.global_position.x - 560.0))
		var e_max: float = float(e_info.get("max_x", _elite_boss.global_position.x + 560.0))
		min_cam_x = clampf(e_min + 340.0, 640.0, max_cam_x)
		max_cam_x = clampf(e_max - 340.0, min_cam_x, maxf(min_cam_x, ww - 640.0))
		lock_active = true
	elif _final_boss != null and is_instance_valid(_final_boss) and not _final_boss.is_dead():
		lock_active = true
	_cam_lock_active = lock_active
	var cam_target_x: float = clampf(_player.global_position.x + float(_player.facing) * 110.0, min_cam_x, max_cam_x)
	if lock_active and _elite_boss != null and is_instance_valid(_elite_boss) and not _elite_boss.is_dead():
		cam_target_x = clampf((_player.global_position.x + _elite_boss.global_position.x) * 0.5, min_cam_x, max_cam_x)
	# 垂直死区：常规小跳不剧烈晃动，跨大落差或落地时平滑跟随
	var desired_cam_y: float = 360.0
	var p_dy: float = _player.global_position.y - 540.0
	if p_dy < -170.0:
		desired_cam_y = clampf(360.0 + (p_dy + 170.0) * 0.35, 290.0, 360.0)
	elif p_dy > 40.0:
		desired_cam_y = clampf(360.0 + (p_dy - 40.0) * 0.45, 360.0, 410.0)
	_cam_y = lerpf(_cam_y, desired_cam_y, minf(1.0, delta * 5.0))
	var shake_off: Vector2 = Vector2.ZERO
	if _shake_t > 0.0:
		_shake_t = maxf(0.0, _shake_t - delta)
		shake_off = Vector2(sin(_elapsed * 70.0), cos(_elapsed * 63.0)) * _shake_mag * (_shake_t * 3.0)
	_camera.position = Vector2(cam_target_x, _cam_y) + shake_off

	if _touch != null:
		_touch.set_hud_state(
			_player.spirit / GatePlayer.SPIRIT_MAX,
			_player.spirit >= GatePlayer.ART_COST,
			_player.spirit >= GatePlayer.SPIRIT_MAX,
			_player.get_dash_cd_ratio(),
			_player.get_slash_cd_ratio()
		)
	if _bg_canvas != null:
		_bg_canvas.queue_redraw()
	if _level_canvas != null:
		_level_canvas.queue_redraw()
	if _fx_canvas != null:
		_fx_canvas.queue_redraw()
	if _weather_canvas != null:
		_weather_canvas.queue_redraw()


func _find_assist_target(origin: Vector2, max_dist: float) -> Variant:
	var best_pos: Vector2 = Vector2.ZERO
	var best_d: float = max_dist + 0.01
	var found: bool = false
	for en in _enemies:
		if is_instance_valid(en) and not en.is_dead():
			var d: float = absf(en.global_position.x - origin.x)
			var dy: float = absf(en.global_position.y - origin.y)
			if d < best_d and dy < 130.0:
				best_d = d
				best_pos = en.global_position
				found = true
	for b in [_elite_boss, _final_boss]:
		if b != null and is_instance_valid(b) and not b.is_dead() and b.active:
			var d: float = absf(b.global_position.x - origin.x)
			var dy: float = absf(b.global_position.y - origin.y)
			if d < best_d and dy < 150.0:
				best_d = d
				best_pos = b.global_position
				found = true
	return best_pos if found else null


func _spawn_heal_orb(pos: Vector2, val: int, is_big: bool = false) -> void:
	_heal_orbs.append({
		"pos": pos,
		"vel": Vector2(randf_range(-40.0, 40.0), -180.0),
		"val": val,
		"big": is_big,
		"life": 12.0,
		"t": 0.0,
	})


func _update_heal_orbs(delta: float, p_hurt: Rect2) -> void:
	var g_y: float = float(_level_data.get("ground_y", 540.0))
	var p_center: Vector2 = _player.global_position + Vector2(0.0, -54.0)
	for i in range(_heal_orbs.size() - 1, -1, -1):
		var orb: Dictionary = _heal_orbs[i] as Dictionary
		var life: float = float(orb["life"]) - delta
		orb["life"] = life
		orb["t"] = float(orb["t"]) + delta
		if life <= 0.0:
			_heal_orbs.remove_at(i)
			continue
		var pos: Vector2 = orb["pos"] as Vector2
		var vel: Vector2 = orb["vel"] as Vector2
		var dist: float = pos.distance_to(p_center)
		if dist < 190.0:
			# 自动轻微吸附
			var pull: Vector2 = (p_center - pos).normalized() * lerpf(160.0, 420.0, 1.0 - dist / 190.0)
			vel = vel.lerp(pull, minf(1.0, delta * 9.0))
			pos += vel * delta
		else:
			vel.x = move_toward(vel.x, 0.0, 140.0 * delta)
			vel.y = minf(vel.y + 720.0 * delta, 360.0)
			pos += vel * delta
			if pos.y > g_y - 16.0:
				pos.y = g_y - 16.0
				vel.y = -vel.y * 0.35
		orb["pos"] = pos
		orb["vel"] = vel
		var pick_r: float = 40.0 if bool(orb["big"]) else 34.0
		if p_hurt.has_point(pos) or dist < pick_r:
			var val: int = int(orb["val"])
			_player.heal(val)
			_spawn_fx("ring", pos, Color(0.32, 0.94, 0.62), 54.0 if bool(orb["big"]) else 38.0)
			_play_sfx_throttled("star_pop", 1.15 if bool(orb["big"]) else 1.32, 0.08)
			_heal_orbs.remove_at(i)


func _spawn_float_text(pos: Vector2, text: String, col: Color, size_px: int = 20) -> void:
	_float_texts.append({
		"pos": pos + Vector2(randf_range(-14.0, 14.0), -10.0),
		"vel": Vector2(randf_range(-18.0, 18.0), -78.0),
		"text": text,
		"color": col,
		"size": size_px,
		"t": 0.0,
		"dur": 0.68,
	})


func _update_float_texts(delta: float) -> void:
	for i in range(_float_texts.size() - 1, -1, -1):
		var ft: Dictionary = _float_texts[i] as Dictionary
		var nt: float = float(ft["t"]) + delta
		ft["t"] = nt
		if nt >= float(ft["dur"]):
			_float_texts.remove_at(i)
			continue
		var vel: Vector2 = ft["vel"] as Vector2
		var pos: Vector2 = ft["pos"] as Vector2
		pos += vel * delta
		vel.y *= 0.92
		ft["pos"] = pos
		ft["vel"] = vel


func _play_sfx_throttled(nm: String, pitch: float = 1.0, min_gap_sec: float = 0.055) -> void:
	var last_t: float = float(_sfx_last_ms.get(nm, -99.0))
	if _elapsed - last_t < min_gap_sec:
		return
	_sfx_last_ms[nm] = _elapsed
	AudioManager.play_sfx(nm, pitch)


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
		_show_banner("灵门开启！前往右侧择取赐福", GateArt.GOLD, 2.2)
		_play_sfx_throttled("star_pop", 1.15, 0.20)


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
					var pdmg: int = int(pr["dmg"])
					var killed: bool = en.take_damage(pdmg, pos.x, bool(pr.get("pierce", false)), false, GateBoons.get_level(boons, "armor_break"))
					_spawn_float_text(pos + Vector2(0.0, -18.0), "%d" % pdmg, GateArt.GOLD if bool(pr.get("pierce", false)) else GateArt.PAPER_WHITE, 21)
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
						var bdmg: int = int(pr["dmg"])
						b.take_damage(bdmg, pos.x, GateBoons.get_level(boons, "armor_break"))
						_spawn_float_text(pos + Vector2(0.0, -18.0), "%d" % bdmg, GateArt.GOLD if bool(pr.get("pierce", false)) else GateArt.PAPER_WHITE, 23)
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
					var mult: float = GatePlayer.PARRY_REFLECT_MULT * (1.25 if hero_key == "luye" else 1.0)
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
			# 尖刺伤害 8 并触发向上轻弹而非持续扣血
			_player.bounce_from_hazard(8, r.position.x + r.size.x * 0.5)
	var pks: Array = _level_data.get("pickups", []) as Array
	for pk_v in pks:
		var pk: Dictionary = pk_v as Dictionary
		if bool(pk["collected"]):
			continue
		var p: Vector2 = pk["pos"] as Vector2
		if p_hurt.has_point(p) or p.distance_to(_player.global_position + Vector2(0.0, -54.0)) < 62.0:
			pk["collected"] = true
			var kind: String = String(pk["kind"])
			var val: int = int(pk["val"])
			if kind == "coin":
				picked_coins = mini(GameState.GATE_MAX_COINS_PER_RUN, picked_coins + val)
				_add_score(val * 6)
				_spawn_fx("ring", p, GateArt.GOLD, 54.0)
				_play_sfx_throttled("coin_reward", 1.0, 0.08)
			elif kind == "chest":
				picked_coins = mini(GameState.GATE_MAX_COINS_PER_RUN, picked_coins + val)
				_add_score(160)
				_player.heal(20)
				_spawn_fx("ring", p, GateArt.GOLD, 92.0)
				_spawn_fx("spark", p, GateArt.CYAN, 1.4)
				_spawn_float_text(p + Vector2(0.0, -28.0), "宝箱 +%d" % val, GateArt.GOLD, 22)
				_play_sfx_throttled("star_pop", 1.25, 0.08)
			elif kind == "fruit":
				_player.heal(val)
				_add_score(80)
				_play_sfx_throttled("star_pop", 1.15, 0.08)


func _update_fx(delta: float) -> void:
	for i in range(_fx_list.size() - 1, -1, -1):
		var fx: Dictionary = _fx_list[i] as Dictionary
		var t_val: float = float(fx["t"]) + delta
		fx["t"] = t_val
		if t_val >= float(fx["dur"]):
			_fx_list.remove_at(i)


func _on_player_melee(hit_rect: Rect2, dmg: int, kind: String, _knock_dir: int, meta: Dictionary) -> void:
	var is_air: bool = bool(meta.get("is_air", false))
	var is_crit: bool = bool(meta.get("is_crit", false))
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
			var hit_p: Vector2 = en.global_position + Vector2(0.0, -en.display_h * 0.72)
			var killed: bool = en.take_damage(dmg, _player.global_position.x, break_sh, launch, ab_lv)
			_spawn_float_text(hit_p, "%d" % dmg, GateArt.GOLD if is_crit else GateArt.PAPER_WHITE, 23 if is_crit else 19)
			_spawn_fx("spark", hit_p, GateArt.GOLD if is_crit else GateArt.CYAN, 1.0)
			if kind != "sword_aura":
				_player.add_spirit(8.0)
			if killed:
				_player.on_enemy_killed()
	for b in [_elite_boss, _final_boss]:
		if b != null and is_instance_valid(b) and not b.is_dead() and b.active:
			if hit_rect.intersects(b.get_hit_rect()):
				hit_any = true
				var hit_p: Vector2 = b.global_position + Vector2(0.0, -b.display_h * 0.72)
				b.take_damage(dmg, _player.global_position.x, ab_lv)
				_spawn_float_text(hit_p, "%d" % dmg, GateArt.GOLD if is_crit else GateArt.PAPER_WHITE, 25 if is_crit else 20)
				_spawn_fx("spark", hit_p, GateArt.GOLD if is_crit else GateArt.CYAN, 1.2)
				if kind != "sword_aura":
					_player.add_spirit(8.0)
				_add_score(30)
	if hit_any:
		_play_sfx_throttled("impact_crit" if is_crit else "impact", 1.15 if is_crit else 1.05, 0.055)
		if is_air:
			_player.on_air_slash_hit()


func _on_parry_succeeded(pos: Vector2, _reflect_mult: float) -> void:
	_shake_t = 0.16
	_shake_mag = 6.5
	_parry_focus_t = 0.26
	_parry_focus_pos = pos
	_add_score(160)
	_show_banner("灵反！", GateArt.GOLD, 0.72)
	_spawn_float_text(pos + Vector2(0.0, -28.0), "灵反！", GateArt.CYAN.lerp(GateArt.GOLD, 0.45), 24)
	for b in [_elite_boss, _final_boss]:
		if b != null and is_instance_valid(b) and not b.is_dead() and b.active and absf(b.global_position.x - pos.x) < 280.0:
			b.try_parry_stun()
	var tp_lv: int = GateBoons.get_level(boons, "thunder_parry")
	if tp_lv > 0:
		for en in _enemies:
			if is_instance_valid(en) and not en.is_dead() and absf(en.global_position.x - pos.x) < 380.0:
				var td: int = 32 + tp_lv * 20
				en.take_damage(td, pos.x, true, false, GateBoons.get_level(boons, "armor_break"))
				_spawn_float_text(en.global_position + Vector2(0.0, -64.0), "%d" % td, GateArt.SPARK_YELLOW, 22)
				_spawn_fx("bolt", en.global_position + Vector2(0.0, -32.0), GateArt.SPARK_YELLOW, 76.0)
		for b in [_elite_boss, _final_boss]:
			if b != null and is_instance_valid(b) and not b.is_dead() and b.active and absf(b.global_position.x - pos.x) < 420.0:
				var bd: int = 36 + tp_lv * 22
				b.take_damage(bd, pos.x, GateBoons.get_level(boons, "armor_break"))
				_spawn_float_text(b.global_position + Vector2(0.0, -96.0), "%d" % bd, GateArt.SPARK_YELLOW, 24)
				_spawn_fx("bolt", b.global_position + Vector2(0.0, -48.0), GateArt.SPARK_YELLOW, 98.0)


func _on_dash_started(pos: Vector2, _facing: int, frost_lv: int) -> void:
	_spawn_fx("dust", pos + Vector2(0.0, 26.0), GateArt.CYAN, 1.0)
	if frost_lv > 0:
		_frost_clouds.append({"pos": pos, "lv": frost_lv, "t": 0.0, "dur": 1.6 + float(frost_lv) * 0.4})


func _on_plunge_landed(pos: Vector2, shock_lv: int) -> void:
	_shake_t = 0.14
	_shake_mag = 5.5 + float(shock_lv) * 2.0
	_spawn_fx("dust", pos, GateArt.PAPER_WHITE, 1.5)
	_spawn_fx("ring", pos, GateArt.GOLD, 84.0 + float(shock_lv) * 42.0)


func _on_player_art(hk: String, pos: Vector2, dir: int, is_final: bool) -> void:
	var flame_lv: int = GateBoons.get_level(boons, "flame_art")
	var ab_lv: int = GateBoons.get_level(boons, "armor_break")
	var move_nm: String = GateArt.hero_art_name(hk, is_final)
	if is_final:
		_start_ult_cinematic(hk, pos, move_nm)
		return
	_shake_t = 0.14
	_shake_mag = 5.5
	_show_banner("%s！" % move_nm, GateArt.CYAN if hk == "xiaohei_human" else (GateArt.PAPER_WHITE if hk == "wuxian" else GateArt.GOLD), 0.9)
	if hk == "xiaohei_human":
		var rx: float = pos.x + (0.0 if dir >= 0 else -260.0)
		var rr := Rect2(rx, pos.y - 68.0, 260.0, 128.0)
		for en in _enemies:
			if is_instance_valid(en) and not en.is_dead() and rr.intersects(en.get_hit_rect()):
				var killed: bool = en.take_damage(68, pos.x, true, false, ab_lv)
				_spawn_float_text(en.global_position + Vector2(0.0, -64.0), "68", GateArt.CYAN, 23)
				if flame_lv > 0 and not killed:
					en.apply_burn(12 + flame_lv * 6, 3.0)
				if killed:
					_player.on_enemy_killed()
		for b in [_elite_boss, _final_boss]:
			if b != null and is_instance_valid(b) and not b.is_dead() and b.active and rr.intersects(b.get_hit_rect()):
				b.take_damage(68, pos.x, ab_lv)
				_spawn_float_text(b.global_position + Vector2(0.0, -96.0), "68", GateArt.CYAN, 24)
		_spawn_fx("slash", pos + Vector2(float(dir) * 86.0, 0.0), GateArt.CYAN, float(dir) * 1.45)
	elif hk == "wuxian":
		_spawn_fx("ring", pos, GateArt.GOLD, 112.0)
	else:
		var rx: float = pos.x + (0.0 if dir >= 0 else -520.0)
		var rr := Rect2(rx, pos.y - 84.0, 520.0, 150.0)
		for en in _enemies:
			if is_instance_valid(en) and not en.is_dead() and rr.intersects(en.get_hit_rect()):
				var killed: bool = en.take_damage(86, pos.x, true, true, ab_lv)
				_spawn_float_text(en.global_position + Vector2(0.0, -64.0), "86", GateArt.GOLD, 24)
				if flame_lv > 0 and not killed:
					en.apply_burn(12 + flame_lv * 6, 3.0)
				if killed:
					_player.on_enemy_killed()
		for b in [_elite_boss, _final_boss]:
			if b != null and is_instance_valid(b) and not b.is_dead() and b.active and rr.intersects(b.get_hit_rect()):
				b.take_damage(82, pos.x, ab_lv)
				_spawn_float_text(b.global_position + Vector2(0.0, -96.0), "82", GateArt.GOLD, 24)
		_spawn_fx("slash", pos + Vector2(float(dir) * 168.0, 0.0), GateArt.GOLD, float(dir) * 1.9)


func _on_enemy_died(_en: GateEnemy, rpos: Vector2, coin_val: int, score_val: int, split_pos: Vector2, should_split: bool) -> void:
	picked_coins = mini(GameState.GATE_MAX_COINS_PER_RUN, picked_coins + coin_val)
	combo += 1
	combo_timer = 4.0
	_add_score(score_val + combo * 15)
	_spawn_fx("ring", rpos, GateArt.GOLD, 56.0)
	_play_sfx_throttled("impact", 1.15, 0.06)
	# 击杀普通怪在玩家血量 < 80% 时有 25% 概率掉落可轻微吸附回血灵珠（+15 HP）
	if _player != null and not _player.dead and float(_player.hp) < float(_player.max_hp) * 0.80:
		if randf() < 0.25:
			_spawn_heal_orb(rpos, 15, false)
	if should_split:
		_spawn_enemy("spirit_blob", split_pos + Vector2(-36.0, 0.0), 110.0, [], true)
		_spawn_enemy("spirit_blob", split_pos + Vector2(36.0, 0.0), 110.0, [], true)


func _on_boss_died(_boss: GateBoss, is_final: bool, pos: Vector2) -> void:
	_shake_t = 0.26
	_shake_mag = 9.0
	_spawn_fx("ring", pos, GateArt.GOLD, 200.0)
	AudioManager.play_sfx("victory")
	_add_score(800 if is_final else 450)
	picked_coins = mini(GameState.GATE_MAX_COINS_PER_RUN, picked_coins + (32 if is_final else 20))
	# 击败精英必掉大回血灵果（+45 HP）
	if not is_final:
		_spawn_heal_orb(pos, 45, true)
	_hide_boss_bar()
	_check_stage_clear()


func _on_projectile_spawned(data: Dictionary) -> void:
	_projectiles.append(data)


func _on_fx_requested(kind: String, pos: Vector2, col: Color, val: float) -> void:
	if kind == "heal":
		_spawn_float_text(pos, "+%d" % int(round(val)), Color(0.32, 0.96, 0.62), 21)
		return
	elif kind == "damage":
		_spawn_float_text(pos, "-%d" % int(round(val)), GateArt.ROSE, 21)
		return
	_spawn_fx(kind, pos, col, val)


func _spawn_fx(kind: String, pos: Vector2, col: Color, val: float) -> void:
	_fx_list.append({"kind": kind, "pos": pos, "color": col, "val": val, "t": 0.0, "dur": 0.24 if kind == "spark" else (0.32 if kind != "dust" else 0.28)})


func _on_sfx_requested(nm: String, pitch: float) -> void:
	_play_sfx_throttled(nm, pitch, 0.045)


func _on_player_hp_changed(cur: int, max_v: int) -> void:
	var prev_cur: int = _hp_cur_disp
	_hp_cur_disp = maxi(0, cur)
	_hp_max_disp = maxi(1, max_v)
	if _hp_cur_disp < prev_cur:
		# 受击延迟 0.35s 后白色残血缓冲条平滑追落
		_hp_trail_val = maxf(_hp_trail_val, float(prev_cur))
		_hp_trail_delay = 0.35
	elif _hp_cur_disp > int(_hp_trail_val):
		_hp_trail_val = float(_hp_cur_disp)
	if _hp_num_label != null:
		_hp_num_label.text = "%d / %d" % [_hp_cur_disp, _hp_max_disp]
		var low_hp: bool = float(_hp_cur_disp) / float(_hp_max_disp) < 0.30
		_hp_num_label.label_settings.font_color = GateArt.ROSE if low_hp else GateArt.PAPER_WHITE
	if _hp_bar_ctrl != null:
		_hp_bar_ctrl.queue_redraw()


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
	_shake_t = 0.0
	_shake_mag = 0.0
	Engine.time_scale = 1.0
	get_tree().paused = false
	if _portal_guide_lbl != null:
		_portal_guide_lbl.visible = false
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


func _draw_hp_bar() -> void:
	if _hp_bar_ctrl == null:
		return
	var sz: Vector2 = _hp_bar_ctrl.size
	if sz.x < 20.0:
		sz = Vector2(276.0, 22.0)
	var bar_h: float = 20.0
	var by: float = (sz.y - bar_h) * 0.5
	var rect := Rect2(0.0, by, sz.x, bar_h)
	var max_f: float = maxf(1.0, float(_hp_max_disp))
	var hp_ratio: float = clampf(float(_hp_cur_disp) / max_f, 0.0, 1.0)
	var trail_ratio: float = clampf(_hp_trail_val / max_f, hp_ratio, 1.0)
	var low_hp: bool = hp_ratio < 0.30
	var pulse: float = 0.5 + 0.5 * sin(_elapsed * 10.0) if low_hp else 0.0

	# 深底槽 + 外框阴影
	_hp_bar_ctrl.draw_rect(Rect2(1.0, by + 2.0, sz.x, bar_h), Color(0.0, 0.0, 0.0, 0.42))
	_hp_bar_ctrl.draw_rect(rect, Color(0.024, 0.058, 0.056, 0.96))
	# 延迟 0.35s 追落的白色缓冲残血条
	if trail_ratio > hp_ratio + 0.002:
		_hp_bar_ctrl.draw_rect(Rect2(2.0, by + 2.0, maxf(0.0, (sz.x - 4.0) * trail_ratio), bar_h - 4.0), Color(0.98, 0.99, 0.98, 0.88))
	# 翡翠 / 金绿主血条（低血量平滑微红脉冲）
	var fill_w: float = maxf(0.0, (sz.x - 4.0) * hp_ratio)
	if fill_w > 1.0:
		var segs: int = 12
		var sw: float = fill_w / float(segs)
		for i in segs:
			var t: float = float(i) / float(maxi(1, segs - 1))
			var col_a := Color(0.18, 0.72, 0.56)
			var col_b := Color(0.54, 0.92, 0.62)
			var c: Color = col_a.lerp(col_b, t)
			if low_hp:
				c = c.lerp(Color(0.98, 0.34, 0.42), 0.55 + pulse * 0.35)
			elif hp_ratio < 0.55:
				c = c.lerp(GateArt.GOLD, 0.42)
			_hp_bar_ctrl.draw_rect(Rect2(2.0 + float(i) * sw, by + 2.0, sw + 0.6, bar_h - 4.0), c)
		# 顶部玉石高光边
		_hp_bar_ctrl.draw_rect(Rect2(2.0, by + 2.0, fill_w, 4.0), Color(1.0, 1.0, 1.0, 0.30))
		# 锋端金亮切线
		_hp_bar_ctrl.draw_rect(Rect2(2.0 + fill_w - 2.0, by + 2.0, 2.0, bar_h - 4.0), Color(1.0, 0.98, 0.88, 0.72))
	# 玉石边框
	var border_c: Color = Color(0.98, 0.42, 0.50, 0.75 + pulse * 0.25) if low_hp else Color(GateArt.CYAN.r, GateArt.CYAN.g, GateArt.CYAN.b, 0.72)
	_hp_bar_ctrl.draw_rect(rect, border_c, false, 1.8)
	# 中央轻度刻度暗纹
	for k in [0.25, 0.50, 0.75]:
		var tx: float = sz.x * float(k)
		_hp_bar_ctrl.draw_line(Vector2(tx, by + 2.0), Vector2(tx, by + 6.0), Color(0.02, 0.06, 0.06, 0.52), 1.2)


func _draw_portal_guide() -> void:
	if _portal_guide_lbl == null:
		return
	var sz: Vector2 = _portal_guide_lbl.size
	var bob: float = sin(_elapsed * 6.5) * 6.0
	var rect := Rect2(bob, 4.0, sz.x - 10.0, 40.0)
	_portal_guide_lbl.draw_rect(rect, Color(0.048, 0.118, 0.110, 0.92))
	_portal_guide_lbl.draw_rect(rect, GateArt.GOLD, false, 2.0)
	var font_obj: Font = UIKit.font()
	var txt: String = "灵门已开 →"
	var ts: Vector2 = font_obj.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18)
	_portal_guide_lbl.draw_string(font_obj, Vector2(bob + (rect.size.x - ts.x) * 0.5, 31.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, GateArt.GOLD)


func _draw_hero_avatar() -> void:
	if _avatar_ctrl == null:
		return
	var sz: Vector2 = _avatar_ctrl.size
	var c: Vector2 = sz * 0.5
	var r: float = minf(sz.x, sz.y) * 0.5 - 3.0
	# 深玉圆底
	_avatar_ctrl.draw_circle(c, r + 2.5, Color(0.02, 0.06, 0.06, 0.96))
	_avatar_ctrl.draw_circle(c, r, Color(0.06, 0.16, 0.15, 0.96))
	# 圆形裁切绘制角色头像（取立绘上部正面区域）
	if _hero_avatar_tex != null:
		var tw: float = maxf(1.0, float(_hero_avatar_tex.get_width()))
		var th: float = maxf(1.0, float(_hero_avatar_tex.get_height()))
		var crop_side: float = minf(tw * 0.72, th * 0.44)
		var u0: float = 0.5 - (crop_side * 0.5) / tw
		var v0: float = 0.03
		var du: float = crop_side / tw
		var dv: float = crop_side / th
		var pts := PackedVector2Array()
		var cols := PackedColorArray()
		var uvs := PackedVector2Array()
		var segs: int = 28
		for i in segs:
			var ang: float = float(i) * (TAU / float(segs))
			var vx: float = cos(ang)
			var vy: float = sin(ang)
			pts.append(c + Vector2(vx, vy) * (r - 1.5))
			cols.append(Color.WHITE)
			uvs.append(Vector2(u0 + (vx * 0.5 + 0.5) * du, v0 + (vy * 0.5 + 0.5) * dv))
		_avatar_ctrl.draw_polygon(pts, cols, uvs, _hero_avatar_tex)
	else:
		_avatar_ctrl.draw_circle(c + Vector2(0.0, 2.0), r * 0.46, GateArt.CYAN)
	# 国风双环鎏金玉框
	_avatar_ctrl.draw_arc(c, r + 1.2, 0.0, TAU, 32, GateArt.GOLD, 2.2, true)
	_avatar_ctrl.draw_arc(c, r - 1.2, 0.0, TAU, 32, Color(GateArt.CYAN.r, GateArt.CYAN.g, GateArt.CYAN.b, 0.85), 1.4, true)


func _draw_mini_boon_bar() -> void:
	if _boon_bar_ctrl == null:
		return
	var keys: Array = boons.keys()
	if keys.is_empty():
		return
	var max_show: int = mini(4, keys.size())
	var x: float = 4.0
	var cy: float = _boon_bar_ctrl.size.y * 0.5
	var font_obj: Font = UIKit.font()
	for i in max_show:
		var bid: String = String(keys[i])
		var lv: int = int(boons[bid])
		var col: Color = GateBoons.boon_color(bid)
		var pts := PackedVector2Array([
			Vector2(x + 7.0, cy - 7.0), Vector2(x + 14.0, cy),
			Vector2(x + 7.0, cy + 7.0), Vector2(x, cy),
		])
		_boon_bar_ctrl.draw_colored_polygon(pts, Color(col.r, col.g, col.b, 0.86))
		_boon_bar_ctrl.draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), GateArt.PAPER_WHITE, 1.1, true)
		_boon_bar_ctrl.draw_string(font_obj, Vector2(x + 4.0, cy + 4.0), str(lv), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.02, 0.05, 0.05))
		x += 19.0
	if keys.size() > max_show:
		_boon_bar_ctrl.draw_string(font_obj, Vector2(x + 2.0, cy + 4.0), "+%d" % (keys.size() - max_show), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, GateArt.GOLD)


func _draw_stage_progress() -> void:
	if _progress_bar_ctrl == null:
		return
	var sz: Vector2 = _progress_bar_ctrl.size
	if sz.x < 60.0:
		return
	var ww: float = maxf(1.0, float(_level_data.get("world_width", 2400.0)))
	var px_goal: float = float(_level_data.get("portal_x", ww - 200.0))
	var bar_h: float = 10.0
	var cy: float = sz.y * 0.5 + 1.0
	var by: float = cy - bar_h * 0.5
	var pad_x: float = 16.0
	var track_w: float = maxf(30.0, sz.x - pad_x * 2.0)
	var player_x: float = _player.global_position.x if (_player != null and is_instance_valid(_player)) else 180.0
	var ratio: float = clampf(player_x / maxf(1.0, px_goal), 0.0, 1.0)
	# 古风微缩画卷底纸（宣纸暗玉渐变感）
	_progress_bar_ctrl.draw_rect(Rect2(pad_x, by - 1.5, track_w, bar_h + 3.0), Color(0.06, 0.13, 0.12, 0.94))
	_progress_bar_ctrl.draw_rect(Rect2(pad_x, by + 1.0, track_w, bar_h - 2.0), Color(0.11, 0.19, 0.17, 0.90))
	# 已行进青玉进度
	if ratio > 0.005:
		var fw: float = track_w * ratio
		_progress_bar_ctrl.draw_rect(Rect2(pad_x, by + 1.0, fw, bar_h - 2.0), Color(0.24, 0.80, 0.68, 0.92))
		_progress_bar_ctrl.draw_rect(Rect2(pad_x, by + 1.0, fw, 2.5), Color(0.84, 0.99, 0.96, 0.52))
	_progress_bar_ctrl.draw_rect(Rect2(pad_x, by - 1.5, track_w, bar_h + 3.0), Color(GateArt.GOLD.r, GateArt.GOLD.g, GateArt.GOLD.b, 0.56), false, 1.1)
	# 两端雕金木轴卷轴头
	for sx_roll in [pad_x - 3.0, pad_x + track_w + 3.0]:
		_progress_bar_ctrl.draw_rect(Rect2(sx_roll - 3.0, by - 4.0, 6.0, bar_h + 8.0), Color(0.42, 0.28, 0.14))
		_progress_bar_ctrl.draw_rect(Rect2(sx_roll - 3.0, by - 4.0, 6.0, 3.0), GateArt.GOLD)
		_progress_bar_ctrl.draw_rect(Rect2(sx_roll - 3.0, by + bar_h + 1.0, 6.0, 3.0), GateArt.GOLD)
	# 地标刻度（宝箱/鏖战/精英/首领）
	var lms: Array = _level_data.get("landmarks", []) as Array
	for lm_v in lms:
		var lm: Dictionary = lm_v as Dictionary
		var lkind: String = String(lm.get("kind", ""))
		if lkind == "portal":
			continue
		var lx: float = clampf(float(lm.get("x", 0.0)) / maxf(1.0, px_goal), 0.0, 1.0)
		var sx: float = pad_x + track_w * lx
		var lcol: Color = GateArt.GOLD if lkind == "chest" else (GateArt.ROSE if (lkind == "elite" or lkind == "boss") else Color(0.95, 0.72, 0.36))
		_progress_bar_ctrl.draw_rect(Rect2(sx - 1.5, by - 3.0, 3.0, bar_h + 6.0), lcol)
	# 右端发光「灵门」微缩牌坊图标
	var end_x: float = pad_x + track_w
	var gcol: Color = GateArt.GOLD if portal_open else Color(0.62, 0.88, 0.84, 0.90)
	if portal_open:
		_progress_bar_ctrl.draw_circle(Vector2(end_x, cy), 10.0, Color(GateArt.GOLD.r, GateArt.GOLD.g, GateArt.GOLD.b, 0.28 + 0.12 * sin(_elapsed * 7.0)))
	_progress_bar_ctrl.draw_rect(Rect2(end_x - 5.5, cy - 5.0, 2.0, 11.0), gcol)
	_progress_bar_ctrl.draw_rect(Rect2(end_x + 3.5, cy - 5.0, 2.0, 11.0), gcol)
	_progress_bar_ctrl.draw_rect(Rect2(end_x - 7.5, cy - 7.0, 15.0, 2.8), gcol)
	_progress_bar_ctrl.draw_rect(Rect2(end_x - 3.0, cy - 2.0, 6.0, 7.5), Color(0.40, 0.96, 0.86, 0.85 if portal_open else 0.35))
	# 主角位置：精致小黑猫头图标
	var cur_x: float = pad_x + track_w * ratio
	_progress_bar_ctrl.draw_circle(Vector2(cur_x, cy), 9.0, Color(GateArt.CYAN.r, GateArt.CYAN.g, GateArt.CYAN.b, 0.28))
	var ear_l := PackedVector2Array([Vector2(cur_x - 5.5, cy - 2.0), Vector2(cur_x - 6.0, cy - 9.0), Vector2(cur_x - 1.0, cy - 4.5)])
	var ear_r := PackedVector2Array([Vector2(cur_x + 5.5, cy - 2.0), Vector2(cur_x + 6.0, cy - 9.0), Vector2(cur_x + 1.0, cy - 4.5)])
	_progress_bar_ctrl.draw_colored_polygon(ear_l, Color(0.05, 0.08, 0.08))
	_progress_bar_ctrl.draw_colored_polygon(ear_r, Color(0.05, 0.08, 0.08))
	_progress_bar_ctrl.draw_circle(Vector2(cur_x, cy), 6.2, Color(0.04, 0.07, 0.07))
	_progress_bar_ctrl.draw_arc(Vector2(cur_x, cy), 6.2, 0.0, TAU, 16, GateArt.CYAN, 1.3, true)
	_progress_bar_ctrl.draw_circle(Vector2(cur_x - 2.2, cy - 0.5), 1.5, GateArt.PAPER_WHITE)
	_progress_bar_ctrl.draw_circle(Vector2(cur_x + 2.2, cy - 0.5), 1.5, GateArt.PAPER_WHITE)


func _start_ult_cinematic(hk: String, pos: Vector2, move_nm: String) -> void:
	_ult_active = true
	_ult_t = 0.0
	_iai_t = ULT_DUR
	_ult_impact_done = false
	_ult_hero = hk
	_ult_move_name = move_nm
	_ult_pos_snapshot = pos
	_shake_t = 0.24
	_shake_mag = 6.0
	# 清理普通横幅，彻底杜绝大招期间背景出现重影文字
	_banner_t = 0.0
	if _banner_label != null:
		_banner_label.text = ""
		_banner_label.modulate.a = 0.0
	_set_hud_ult_fade(0.08)
	if _player != null and is_instance_valid(_player):
		_player.cinematic_invuln = true
	var vp: Vector2 = get_viewport_rect().size
	if vp.x < 100.0:
		vp = Vector2(1280.0, 720.0)
	var cam_off: Vector2 = (_camera.position - vp * 0.5) if _camera != null else Vector2.ZERO
	_ult_origin = pos - cam_off
	_ult_origin.x = clampf(_ult_origin.x, 140.0, vp.x - 140.0)
	_ult_origin.y = clampf(_ult_origin.y, 160.0, vp.y - 120.0)

	# 配置 Shader 扭曲波纹（小黑「双生灵域」使用）
	if _shock_mat != null:
		_shock_mat.set_shader_parameter("u_size", vp)
		_shock_mat.set_shader_parameter("u_center", Vector2(_ult_origin.x / maxf(1.0, vp.x), _ult_origin.y / maxf(1.0, vp.y)))
		_shock_mat.set_shader_parameter("u_progress", 0.0)
		_shock_mat.set_shader_parameter("u_intensity", 0.78)
		_shock_mat.set_shader_parameter("u_color", Vector3(0.24, 0.86, 0.78))
	if _shock_rect != null:
		_shock_rect.visible = false

	# 优先加载奥义动态立绘（四层纵深：速度线灵压 + 双残影回声 + 护脸风动流光 Shader + 前景专属粒子）
	var ult_path: String = "res://assets/images/ult_%s.png" % hk
	if ResourceLoader.exists(ult_path):
		_ult_portrait = load(ult_path) as Texture2D
	else:
		_ult_portrait = null
	if _ult_portrait_actor != null and is_instance_valid(_ult_portrait_actor):
		_ult_portrait_actor.queue_free()
		_ult_portrait_actor = null
	if _iai_layer != null:
		_ult_portrait_actor = UltPortraitActor.new()
		_ult_portrait_actor.name = "GateUltPortraitActor"
		_ult_portrait_actor.position = Vector2(vp.x * 0.10, vp.y * 0.33 + 176.0 - 340.0 + 48.0)
		_ult_portrait_actor.set_manual_tick(true)
		_iai_layer.add_child(_ult_portrait_actor)
		if _iai_text_canvas != null and is_instance_valid(_iai_text_canvas):
			_iai_layer.move_child(_iai_text_canvas, -1)
		_ult_portrait_actor.setup(hk, Vector2(340.0, 340.0), 0.86, false, true)
		_ult_portrait_actor.visible = true

	# 记录屏幕内敌人坐标供大招星芒斩击定点爆开
	_ult_enemy_screen_pts.clear()
	for en in _enemies:
		if is_instance_valid(en) and not en.is_dead():
			var sp: Vector2 = en.global_position + Vector2(0.0, -64.0) - cam_off
			if sp.x > -80.0 and sp.x < vp.x + 80.0:
				_ult_enemy_screen_pts.append(sp)
	for b in [_elite_boss, _final_boss]:
		if b != null and is_instance_valid(b) and not b.is_dead() and b.active:
			var sp_b: Vector2 = b.global_position + Vector2(0.0, -96.0) - cam_off
			if sp_b.x > -120.0 and sp_b.x < vp.x + 120.0:
				_ult_enemy_screen_pts.append(sp_b)

	# 立刻清除所有敌方飞弹并转化为四散的消散火花
	_ult_sparks.clear()
	for i in range(_projectiles.size() - 1, -1, -1):
		var pr: Dictionary = _projectiles[i] as Dictionary
		if not bool(pr.get("from_player", false)):
			var psp: Vector2 = (pr["pos"] as Vector2) - cam_off
			for _k in 4:
				var ang: float = randf_range(0.0, TAU)
				_ult_sparks.append({
					"pos": psp,
					"vel": Vector2(cos(ang), sin(ang)) * randf_range(120.0, 290.0),
					"col": GateArt.GOLD,
					"t": 0.0,
					"dur": 0.55,
					"sz": randf_range(3.0, 6.0),
				})
			_projectiles.remove_at(i)

	# 预生成三角色差异化成品级主特效元素
	_ult_swords.clear()
	_ult_slashes.clear()
	_ult_shards.clear()
	_ult_rifts.clear()
	_ult_mist.clear()
	if hk == "wuxian":
		# 万剑归宗：3 波共 21 道高燃发光细长剑气光束密集斜掠全屏
		for wave in 3:
			var count_w: int = 7
			for i in count_w:
				var idx: int = wave * count_w + i
				var lane_y: float = 55.0 + float(i) * ((vp.y - 110.0) / float(maxi(1, count_w - 1))) + randf_range(-28.0, 28.0)
				_ult_swords.append({
					"delay": 0.24 + float(wave) * 0.14 + float(i) * 0.022,
					"start": Vector2(-180.0 - float(i % 2) * 80.0, lane_y + 190.0),
					"end": Vector2(vp.x + 220.0, lane_y - 210.0),
					"dur": 0.26,
					"len": randf_range(180.0, 290.0),
					"width": randf_range(5.0, 9.5),
					"col": GateArt.GOLD if idx % 3 != 0 else GateArt.CYAN,
				})
	elif hk == "luye":
		var cuts: Array[Array] = [
			[Vector2(-40.0, vp.y * 0.22), Vector2(vp.x + 40.0, vp.y * 0.52)],
			[Vector2(vp.x + 40.0, vp.y * 0.14), Vector2(-40.0, vp.y * 0.72)],
			[Vector2(-40.0, vp.y * 0.78), Vector2(vp.x + 40.0, vp.y * 0.18)],
			[Vector2(vp.x * 0.14, -40.0), Vector2(vp.x * 0.86, vp.y + 40.0)],
			[Vector2(-40.0, vp.y * 0.48), Vector2(vp.x + 40.0, vp.y * 0.36)],
			[Vector2(vp.x * 0.82, -40.0), Vector2(vp.x * 0.24, vp.y + 40.0)],
			[Vector2(vp.x * 0.46, -40.0), Vector2(vp.x * 0.54, vp.y + 40.0)],
		]
		for i in cuts.size():
			_ult_slashes.append({
				"delay": 0.28 + float(i) * 0.085,
				"p0": cuts[i][0] as Vector2,
				"p1": cuts[i][1] as Vector2,
				"dur": 0.52,
			})
		for _i in 26:
			_ult_shards.append({
				"pos": Vector2(randf_range(0.0, vp.x), randf_range(0.0, vp.y)),
				"vel": Vector2(randf_range(220.0, 520.0), randf_range(-160.0, 160.0)),
				"rot": randf_range(0.0, TAU),
				"sz": randf_range(8.0, 15.0),
				"col": Color(0.40, 0.96, 0.74) if _i % 2 == 0 else GateArt.PAPER_WHITE,
			})
	else:
		# 小黑·人「双生灵域」：不规则黑青水墨空间裂隙 + 翻涌墨雾 + 青金碎晶
		for i in 9:
			var ang: float = float(i) * (TAU / 9.0) + randf_range(-0.18, 0.18)
			var dir_r: Vector2 = Vector2(cos(ang), sin(ang))
			var nrm_r: Vector2 = Vector2(-dir_r.y, dir_r.x)
			var pts_r := PackedVector2Array()
			var segs_r: int = 8
			for s in range(segs_r + 1):
				var frac: float = float(s) / float(segs_r)
				var jag: float = 0.0 if (s == 0 or s == segs_r) else randf_range(-28.0, 28.0)
				pts_r.append(dir_r * (frac * randf_range(340.0, 740.0)) + nrm_r * jag)
			_ult_rifts.append({
				"pts": pts_r,
				"col": GateArt.CYAN if i % 3 != 0 else GateArt.GOLD,
				"w": randf_range(4.5, 9.5),
				"delay": float(i % 3) * 0.05,
			})
		for m in 14:
			var ma: float = float(m) * (TAU / 14.0) + randf_range(-0.2, 0.2)
			_ult_mist.append({
				"pos": _ult_origin + Vector2(cos(ma), sin(ma)) * randf_range(24.0, 120.0),
				"vel": Vector2(cos(ma), sin(ma)) * randf_range(90.0, 240.0),
				"r": randf_range(48.0, 110.0),
				"col": Color(0.02, 0.07, 0.08) if m % 2 == 0 else Color(0.06, 0.22, 0.22),
			})
		for i in 28:
			var ang_s: float = float(i) * (TAU / 28.0) + randf_range(-0.14, 0.14)
			_ult_shards.append({
				"pos": _ult_origin,
				"vel": Vector2(cos(ang_s), sin(ang_s)) * randf_range(320.0, 780.0),
				"rot": ang_s,
				"sz": randf_range(7.0, 16.0),
				"col": GateArt.CYAN if i % 3 != 0 else GateArt.GOLD,
			})

	_play_sfx_throttled("ult_boom", 1.0, 0.10)
	if _iai_canvas != null:
		_iai_canvas.queue_redraw()
	if _iai_add_canvas != null:
		_iai_add_canvas.queue_redraw()
	if _iai_top_canvas != null:
		_iai_top_canvas.queue_redraw()


func _update_ult_particles(delta: float) -> void:
	for i in range(_ult_sparks.size() - 1, -1, -1):
		var sp: Dictionary = _ult_sparks[i] as Dictionary
		var nt: float = float(sp["t"]) + delta
		sp["t"] = nt
		if nt >= float(sp["dur"]):
			_ult_sparks.remove_at(i)
		else:
			var vel: Vector2 = sp["vel"] as Vector2
			sp["pos"] = (sp["pos"] as Vector2) + vel * delta
			sp["vel"] = vel * 0.94
	for sh_v in _ult_shards:
		var sh: Dictionary = sh_v as Dictionary
		sh["pos"] = (sh["pos"] as Vector2) + (sh["vel"] as Vector2) * delta
		sh["rot"] = float(sh["rot"]) + delta * 5.0
	for ms_v in _ult_mist:
		var ms: Dictionary = ms_v as Dictionary
		ms["pos"] = (ms["pos"] as Vector2) + (ms["vel"] as Vector2) * delta
		ms["vel"] = (ms["vel"] as Vector2) * 0.96
		ms["r"] = float(ms["r"]) + delta * 36.0


func _apply_ult_impact() -> void:
	_ult_impact_done = true
	_shake_t = 0.28
	_shake_mag = 9.0
	var flame_lv: int = GateBoons.get_level(boons, "flame_art")
	var ab_lv: int = GateBoons.get_level(boons, "armor_break")
	var pos: Vector2 = _ult_pos_snapshot
	for en in _enemies:
		if is_instance_valid(en) and not en.is_dead():
			var killed: bool = en.take_damage(145, pos.x, true, true, ab_lv)
			_spawn_float_text(en.global_position + Vector2(0.0, -90.0), "145", GateArt.GOLD, 28)
			if flame_lv > 0 and not killed:
				en.apply_burn(14 + flame_lv * 8, 3.5)
			if killed and _player != null and is_instance_valid(_player):
				_player.on_enemy_killed()
	for b in [_elite_boss, _final_boss]:
		if b != null and is_instance_valid(b) and not b.is_dead() and b.active:
			b.take_damage(135, pos.x, ab_lv)
			_spawn_float_text(b.global_position + Vector2(0.0, -124.0), "135", GateArt.GOLD, 30)
			if flame_lv > 0:
				b.apply_burn(16 + flame_lv * 10, 3.5)
	_add_score(300)
	_play_sfx_throttled("impact_crit", 0.92, 0.06)
	if OS.has_feature("mobile"):
		Input.vibrate_handheld(45)


func _draw_level() -> void:
	var pal: Dictionary = _level_data.get("palette", {}) as Dictionary
	var acc: Color = pal.get("accent", GateArt.CYAN) as Color
	var g_y: float = float(_level_data.get("ground_y", 540.0))
	var cam_x: float = _camera.position.x if _camera != null else 640.0
	var vis_min_x: float = cam_x - 980.0
	var vis_max_x: float = cam_x + 980.0

	# 背景装饰（视锥裁剪确保 12000px 长图保持 60fps）
	var props: Array = _level_data.get("props", []) as Array
	for pr_v in props:
		var pr_d: Dictionary = pr_v as Dictionary
		var px_p: float = (pr_d["pos"] as Vector2).x
		if px_p >= vis_min_x and px_p <= vis_max_x:
			GateArt.draw_prop(_level_canvas, pr_d, biome_idx, _elapsed)

	# 实体化多层国风主地面与高台断面
	var solids: Array = _level_data.get("solid_rects", []) as Array
	for s_v in solids:
		var sd: Dictionary = s_v as Dictionary
		var r: Rect2 = sd["rect"] as Rect2
		if r.end.x < vis_min_x or r.position.x > vis_max_x:
			continue
		var style: String = String(sd.get("style", "ground"))
		if style == "wall":
			_level_canvas.draw_rect(r, GateArt.INK_DARK)
			continue
		# 超长主地面仅绘制视口可见切片，避免绘制万像素级多余纹路
		if r.size.x > 2600.0:
			var cx0: float = maxf(r.position.x, vis_min_x - 160.0)
			var cx1: float = minf(r.end.x, vis_max_x + 160.0)
			var slice_r := Rect2(cx0, r.position.y, maxf(0.0, cx1 - cx0), r.size.y)
			GateArt.draw_ground_section(_level_canvas, slice_r, biome_idx, acc, _elapsed, false)
		else:
			GateArt.draw_ground_section(_level_canvas, r, biome_idx, acc, _elapsed, style == "rock")

	# 相邻高低差石阶过渡
	var stairs: Array = _level_data.get("stairs", []) as Array
	for st_v in stairs:
		var st_d: Dictionary = st_v as Dictionary
		var st_x: float = float(st_d["base_x"])
		if st_x < vis_min_x - 160.0 or st_x > vis_max_x + 160.0:
			continue
		GateArt.draw_stair_transition(
			_level_canvas,
			st_x,
			float(st_d["top_y"]),
			float(st_d["bottom_y"]),
			bool(st_d["dir_right"]),
			biome_idx
		)

	# 国风栈道木桥 / 镂空雕栏石檐 / 悬浮灵玉踏板
	var oneways: Array = _level_data.get("oneway_rects", []) as Array
	for o_v in oneways:
		var od: Dictionary = o_v as Dictionary
		var or_r: Rect2 = od["rect"] as Rect2
		if or_r.end.x < vis_min_x or or_r.position.x > vis_max_x:
			continue
		GateArt.draw_platform_styled(_level_canvas, or_r, biome_idx, acc, _elapsed)

	var mps: Array = _level_data.get("moving_plats", []) as Array
	for mp_v in mps:
		var mp: Dictionary = mp_v as Dictionary
		var body: AnimatableBody2D = mp["body"] as AnimatableBody2D
		var sz: Vector2 = mp["size"] as Vector2
		if is_instance_valid(body) and body.position.x >= vis_min_x - 200.0 and body.position.x <= vis_max_x + 200.0:
			GateArt.draw_platform_styled(_level_canvas, Rect2(body.position - sz * 0.5, sz), 2, GateArt.GOLD, _elapsed)

	# 青铜/暗玉底座金属尖刺机关
	var hz: Array = _level_data.get("hazards", []) as Array
	for h_v in hz:
		var h: Dictionary = h_v as Dictionary
		var hr: Rect2 = h["rect"] as Rect2
		if hr.end.x < vis_min_x or hr.position.x > vis_max_x:
			continue
		GateArt.draw_spikes_styled(_level_canvas, hr, String(h["kind"]) == "ice_spike", _elapsed)

	# 旋转青金灵纹石阙传送门
	var px: float = float(_level_data.get("portal_x", 2200.0))
	if px >= vis_min_x - 180.0 and px <= vis_max_x + 180.0:
		GateArt.draw_portal_styled(_level_canvas, px, g_y, portal_open, _elapsed)

	# 拾取物（金币 / 宝箱 / 灵果）
	var pks: Array = _level_data.get("pickups", []) as Array
	for pk_v in pks:
		var pk: Dictionary = pk_v as Dictionary
		if bool(pk["collected"]):
			continue
		var p: Vector2 = pk["pos"] as Vector2
		if p.x < vis_min_x or p.x > vis_max_x:
			continue
		var bob: float = sin(_elapsed * 4.5 + p.x * 0.02) * 4.0
		var kind: String = String(pk["kind"])
		if kind == "coin":
			GateArt.draw_spirit_coin(_level_canvas, p + Vector2(0, bob), _elapsed)
		elif kind == "chest":
			var cp := p + Vector2(0.0, bob * 0.4)
			_level_canvas.draw_circle(cp, 28.0, Color(GateArt.GOLD.r, GateArt.GOLD.g, GateArt.GOLD.b, 0.22 + 0.08 * sin(_elapsed * 5.0)))
			_level_canvas.draw_rect(Rect2(cp.x - 18.0, cp.y - 12.0, 36.0, 24.0), Color(0.28, 0.16, 0.08))
			_level_canvas.draw_rect(Rect2(cp.x - 18.0, cp.y - 14.0, 36.0, 9.0), Color(0.42, 0.22, 0.10))
			_level_canvas.draw_rect(Rect2(cp.x - 18.0, cp.y - 14.0, 36.0, 26.0), GateArt.GOLD, false, 2.2)
			_level_canvas.draw_rect(Rect2(cp.x - 5.0, cp.y - 7.0, 10.0, 8.0), GateArt.GOLD)
		elif kind == "fruit":
			_level_canvas.draw_circle(p + Vector2(0, bob), 19.0, Color(0.32, 0.94, 0.62, 0.28))
			_level_canvas.draw_circle(p + Vector2(0, bob), 13.0, Color(0.32, 0.92, 0.60))
			_level_canvas.draw_circle(p + Vector2(-3, bob - 3), 4.5, GateArt.PAPER_WHITE)
			_level_canvas.draw_line(p + Vector2(0, bob - 13.0), p + Vector2(4.0, bob - 19.0), Color(0.46, 0.86, 0.42), 2.4, true)


func _draw_fx_and_items() -> void:
	for fc_v in _frost_clouds:
		var fc: Dictionary = fc_v as Dictionary
		var ratio: float = 1.0 - clampf(float(fc["t"]) / maxf(0.01, float(fc["dur"])), 0.0, 1.0)
		_fx_canvas.draw_circle(fc["pos"] as Vector2, 74.0, Color(GateArt.ICE_BLUE.r, GateArt.ICE_BLUE.g, GateArt.ICE_BLUE.b, ratio * 0.28))
	# 可自动吸附的回血灵珠（+15）与精英大回血灵果（+45）
	for orb_v in _heal_orbs:
		var orb: Dictionary = orb_v as Dictionary
		var op: Vector2 = orb["pos"] as Vector2
		var is_big: bool = bool(orb["big"])
		var pulse: float = 0.5 + 0.5 * sin(float(orb["t"]) * 8.0)
		var r: float = 16.0 if is_big else 10.0
		var col: Color = Color(0.34, 0.96, 0.64)
		_fx_canvas.draw_circle(op, r + 6.0 + pulse * 4.0, Color(col.r, col.g, col.b, 0.28))
		_fx_canvas.draw_circle(op, r, GateArt.GOLD if is_big else col)
		_fx_canvas.draw_arc(op, r, 0.0, TAU, 18, GateArt.PAPER_WHITE, 2.0, true)
		_fx_canvas.draw_circle(op + Vector2(-r * 0.25, -r * 0.28), r * 0.32, GateArt.PAPER_WHITE)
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
			GateArt.draw_slash_arc(_fx_canvas, pos, 78.0 * maxf(0.85, absf(d_val)), dir_i, col, alpha)
		elif kind == "spark":
			var sc_sp: float = float(fx["val"])
			for j in 4:
				var a: float = float(j) * (PI * 0.5) + 0.4
				var d0: Vector2 = Vector2(cos(a), sin(a)) * (6.0 + p_ratio * 10.0) * sc_sp
				var d1: Vector2 = Vector2(cos(a), sin(a)) * (18.0 + p_ratio * 22.0) * sc_sp
				_fx_canvas.draw_line(pos + d0, pos + d1, Color(col.r, col.g, col.b, alpha), 2.4 * alpha + 0.8, true)
		elif kind == "bolt":
			_fx_canvas.draw_line(pos + Vector2(-8, -160), pos + Vector2(6, -60), Color(col.r, col.g, col.b, alpha), 5.0, true)
			_fx_canvas.draw_line(pos + Vector2(6, -60), pos + Vector2(0, 20), Color(GateArt.PAPER_WHITE.r, GateArt.PAPER_WHITE.g, GateArt.PAPER_WHITE.b, alpha), 3.0, true)
		elif kind == "dust":
			var sc: float = float(fx["val"])
			for j in 3:
				var dx: float = (float(j) - 1.0) * 14.0 * sc + p_ratio * (float(j) - 1.0) * 18.0
				_fx_canvas.draw_circle(pos + Vector2(dx, -p_ratio * 10.0), (8.0 + float(j % 2) * 3.0) * sc * (1.0 - p_ratio * 0.45), Color(0.76, 0.86, 0.82, alpha * 0.46))
	# 分层清晰伤害/回血/灵反飘字
	var font_obj: Font = UIKit.font()
	for ft_v in _float_texts:
		var ft: Dictionary = ft_v as Dictionary
		var pr: float = clampf(float(ft["t"]) / maxf(0.01, float(ft["dur"])), 0.0, 1.0)
		var fa: float = clampf((1.0 - pr) * 1.4, 0.0, 1.0)
		var fp: Vector2 = ft["pos"] as Vector2
		var fcol: Color = ft["color"] as Color
		var fsz: int = int(ft["size"])
		var txt: String = String(ft["text"])
		_fx_canvas.draw_string(font_obj, fp + Vector2(1.5, 1.5), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color(0.02, 0.04, 0.04, fa * 0.85))
		_fx_canvas.draw_string(font_obj, fp, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color(fcol.r, fcol.g, fcol.b, fa))


func _draw_weather() -> void:
	var vp: Vector2 = get_viewport_rect().size
	if vp.x < 100.0:
		vp = Vector2(1280.0, 720.0)
	for wp_v in _weather_particles:
		var wp: Dictionary = wp_v as Dictionary
		var kind: String = String(wp["kind"])
		var p: Vector2 = wp["pos"] as Vector2
		var sz: float = float(wp["sz"])
		if kind == "rain":
			_weather_canvas.draw_line(p, p + Vector2(-5.0, sz), Color(0.76, 0.90, 0.92, 0.30), 1.4, true)
		elif kind == "leaf":
			var ang: float = float(wp["phase"])
			_weather_canvas.draw_line(p, p + Vector2(cos(ang) * sz * 1.4, sin(ang) * sz), Color(0.38, 0.72, 0.50, 0.72), 2.4, true)
		elif kind == "snow":
			_weather_canvas.draw_circle(p, sz, Color(0.88, 0.95, 1.0, 0.60))
		else:
			var glow_a: float = 0.35 + 0.45 * sin(float(wp["phase"]))
			_weather_canvas.draw_circle(p, sz * 1.8, Color(GateArt.CYAN.r, GateArt.CYAN.g, GateArt.CYAN.b, glow_a * 0.28))
			_weather_canvas.draw_circle(p, sz * 0.7, Color(GateArt.GOLD.r, GateArt.GOLD.g, GateArt.GOLD.b, glow_a))
	for rp_v in _ripples:
		var rp: Dictionary = rp_v as Dictionary
		var pr: float = clampf(float(rp["t"]) / maxf(0.01, float(rp["dur"])), 0.0, 1.0)
		var pos: Vector2 = rp["pos"] as Vector2
		GateArt.draw_ink_blob(_weather_canvas, pos, 6.0 + pr * 15.0, 2.0 + pr * 3.2, Color(0, 0, 0, 0), Color(0.78, 0.94, 0.92, (1.0 - pr) * 0.50))
	# 前景缓慢摇曳的暗色竹叶剪影（增加景深，绝不遮挡战斗区）
	if biome_idx == 0:
		var sway_b: float = sin(_elapsed * 1.35) * 9.0
		var leaf_col := Color(0.02, 0.06, 0.055, 0.52)
		var branches: Array[Vector2] = [
			Vector2(vp.x - 16.0, 118.0 + sway_b),
			Vector2(vp.x - 74.0, 146.0 + sway_b * 1.15),
			Vector2(vp.x - 32.0, 168.0 + sway_b * 0.8),
			Vector2(28.0, 134.0 - sway_b * 0.9),
			Vector2(68.0, 158.0 - sway_b * 0.7),
		]
		for bi in branches.size():
			var tip: Vector2 = branches[bi]
			var root_x: float = vp.x + 18.0 if bi < 3 else -18.0
			var root_pt := Vector2(root_x, tip.y - 34.0)
			var d: Vector2 = (tip - root_pt).normalized()
			var n: Vector2 = Vector2(-d.y, d.x)
			var mid: Vector2 = root_pt.lerp(tip, 0.45)
			var poly := PackedVector2Array([root_pt, mid + n * 10.0, tip, mid - n * 9.0])
			_weather_canvas.draw_colored_polygon(poly, leaf_col)


func _draw_focus_overlays() -> void:
	var vp: Vector2 = get_viewport_rect().size
	if vp.x < 100.0:
		vp = Vector2(1280.0, 720.0)
	# 「灵反」短暂压暗焦点 + 锐利青金环纹（不糊住人物姿态）
	if _parry_focus_t > 0.0:
		var pa: float = clampf(_parry_focus_t / 0.26, 0.0, 1.0)
		_iai_canvas.draw_rect(Rect2(Vector2.ZERO, vp), Color(0.02, 0.05, 0.05, pa * 0.26))
		var sp: Vector2 = _parry_focus_pos - (_camera.position - vp * 0.5) if _camera != null else vp * 0.5
		_iai_canvas.draw_arc(sp, 44.0 + (1.0 - pa) * 90.0, 0.0, TAU, 36, Color(GateArt.CYAN.r, GateArt.CYAN.g, GateArt.CYAN.b, pa * 0.85), 2.8, true)
		_iai_canvas.draw_arc(sp, 32.0 + (1.0 - pa) * 62.0, -0.9, 2.4, 24, Color(GateArt.GOLD.r, GateArt.GOLD.g, GateArt.GOLD.b, pa * 0.95), 2.4, true)

	if not _ult_active and _iai_t <= 0.0:
		return
	var t: float = _ult_t
	var fade_out: float = 1.0 - clampf((t - 0.96) / 0.32, 0.0, 1.0)
	var dim_in: float = clampf(t / 0.14, 0.0, 1.0)
	var bg_a: float = dim_in * fade_out * 0.74
	var theme_c: Color = GateArt.CYAN if _ult_hero == "xiaohei_human" else (GateArt.GOLD if _ult_hero == "wuxian" else Color(0.40, 0.96, 0.72))
	_iai_canvas.draw_rect(Rect2(Vector2.ZERO, vp), Color(0.015, 0.038, 0.044, bg_a))

	# 暗场动态速度线（处于暗幕层，柔和衬托前景）
	for i in 16:
		var ly: float = fmod(float(i) * 51.0 + t * 140.0, vp.y)
		var lx: float = fmod(t * (1200.0 + float(i % 4) * 280.0) + float(i) * 230.0, vp.x + 480.0) - 240.0
		_iai_canvas.draw_line(Vector2(lx, ly), Vector2(lx + 210.0, ly - 18.0), Color(theme_c.r, theme_c.g, theme_c.b, bg_a * 0.28), 1.8, true)

	# 小黑「双生灵域」底层：翻涌水墨黑雾 + 墨黑空间裂隙底痕
	if _ult_hero == "xiaohei_human" and t >= 0.22:
		var m_p: float = clampf((t - 0.22) / 0.72, 0.0, 1.0)
		var ma: float = fade_out
		for ms_v in _ult_mist:
			var ms: Dictionary = ms_v as Dictionary
			var mc: Color = ms["col"] as Color
			_iai_canvas.draw_circle(ms["pos"] as Vector2, float(ms["r"]), Color(mc.r, mc.g, mc.b, ma * 0.52 * (1.0 - m_p * 0.45)))
		for rf_v in _ult_rifts:
			var rf: Dictionary = rf_v as Dictionary
			var lt: float = t - (0.24 + float(rf["delay"]))
			if lt < 0.0:
				continue
			var prog: float = clampf(lt / 0.22, 0.0, 1.0)
			var pts_all: PackedVector2Array = rf["pts"] as PackedVector2Array
			var n_draw: int = maxi(2, int(round(float(pts_all.size()) * prog)))
			var seg_pts := PackedVector2Array()
			for k in mini(n_draw, pts_all.size()):
				seg_pts.append(_ult_origin + pts_all[k])
			if seg_pts.size() >= 2:
				_iai_canvas.draw_polyline(seg_pts, Color(0.01, 0.03, 0.04, ma * 0.94), float(rf["w"]) * 2.8, true)

	# 敌方弹幕消散火花
	for sp_v in _ult_sparks:
		var sp: Dictionary = sp_v as Dictionary
		var sa: float = 1.0 - clampf(float(sp["t"]) / maxf(0.01, float(sp["dur"])), 0.0, 1.0)
		var scol: Color = sp["col"] as Color
		_iai_canvas.draw_circle(sp["pos"] as Vector2, float(sp["sz"]), Color(scol.r, scol.g, scol.b, sa))


func _draw_ult_additive() -> void:
	if _iai_add_canvas == null or (not _ult_active and _iai_t <= 0.0):
		return
	var vp: Vector2 = get_viewport_rect().size
	if vp.x < 100.0:
		vp = Vector2(1280.0, 720.0)
	var t: float = _ult_t
	var fade_out: float = 1.0 - clampf((t - 0.96) / 0.32, 0.0, 1.0)
	if t >= 0.24:
		var ma: float = fade_out
		if _ult_hero == "xiaohei_human":
			# 青金空间裂隙发光锋芒 + 飞散青金灵晶碎屑（加法混合，彻底告别车轮圆盘）
			for rf_v in _ult_rifts:
				var rf: Dictionary = rf_v as Dictionary
				var lt: float = t - (0.24 + float(rf["delay"]))
				if lt < 0.0:
					continue
				var prog: float = clampf(lt / 0.22, 0.0, 1.0)
				var pts_all: PackedVector2Array = rf["pts"] as PackedVector2Array
				var n_draw: int = maxi(2, int(round(float(pts_all.size()) * prog)))
				var seg_pts := PackedVector2Array()
				for k in mini(n_draw, pts_all.size()):
					seg_pts.append(_ult_origin + pts_all[k])
				if seg_pts.size() >= 2:
					var rc: Color = rf["col"] as Color
					var rw: float = float(rf["w"])
					_iai_add_canvas.draw_polyline(seg_pts, Color(rc.r, rc.g, rc.b, ma * 0.50), rw * 2.1, true)
					_iai_add_canvas.draw_polyline(seg_pts, Color(0.86, 1.0, 0.98, ma * 0.96), maxf(2.0, rw * 0.52), true)
			# 中心青金爆核
			var core_a: float = clampf(1.0 - (t - 0.24) / 0.42, 0.0, 1.0) * ma
			if core_a > 0.02:
				_iai_add_canvas.draw_circle(_ult_origin, 64.0 + (1.0 - core_a) * 140.0, Color(GateArt.CYAN.r, GateArt.CYAN.g, GateArt.CYAN.b, core_a * 0.34))
				_iai_add_canvas.draw_circle(_ult_origin, 26.0 + (1.0 - core_a) * 48.0, Color(1.0, 1.0, 1.0, core_a * 0.72))
			for sh_v in _ult_shards:
				var sh: Dictionary = sh_v as Dictionary
				var sp: Vector2 = sh["pos"] as Vector2
				var sr: float = float(sh["sz"])
				var rot: float = float(sh["rot"])
				var scol: Color = sh["col"] as Color
				var pts := PackedVector2Array([
					sp + Vector2(cos(rot), sin(rot)) * (sr * 1.45),
					sp + Vector2(cos(rot + 1.8), sin(rot + 1.8)) * (sr * 0.38),
					sp + Vector2(cos(rot + 3.14), sin(rot + 3.14)) * (sr * 1.1),
					sp + Vector2(cos(rot - 1.3), sin(rot - 1.3)) * (sr * 0.38),
				])
				_iai_add_canvas.draw_colored_polygon(pts, Color(scol.r, scol.g, scol.b, ma * 0.88))
		elif _ult_hero == "wuxian":
			# 万剑归宗：3 波密集发光细长剑气光束（柔光金青尾迹 + 极细高亮白芯）+ 锐利十字星芒斩光
			for sw_v in _ult_swords:
				var sw: Dictionary = sw_v as Dictionary
				var lt: float = t - float(sw["delay"])
				var dur_sw: float = float(sw["dur"])
				if lt < 0.0 or lt > dur_sw:
					continue
				var pr_sw: float = lt / dur_sw
				var s_pos: Vector2 = (sw["start"] as Vector2).lerp(sw["end"] as Vector2, pr_sw)
				var dir_sw: Vector2 = ((sw["end"] as Vector2) - (sw["start"] as Vector2)).normalized()
				var nrm: Vector2 = Vector2(-dir_sw.y, dir_sw.x)
				var slen: float = float(sw["len"])
				var bw: float = float(sw["width"])
				var scol: Color = sw["col"] as Color
				var tip: Vector2 = s_pos + dir_sw * (slen * 0.25)
				var tail: Vector2 = s_pos - dir_sw * (slen * 1.15)
				var mid_p: Vector2 = s_pos - dir_sw * (slen * 0.05)
				# 尖锐收尾的流光外晕菱形（彻底告别钝头矩形光条）
				var mid_glow: Vector2 = s_pos - dir_sw * (slen * 0.14)
				_iai_add_canvas.draw_colored_polygon(PackedVector2Array([
					tip + dir_sw * 18.0,
					mid_glow + nrm * (bw * 1.45),
					tail,
					mid_glow - nrm * (bw * 1.45),
				]), Color(scol.r, scol.g, scol.b, ma * 0.30))
				_iai_add_canvas.draw_colored_polygon(PackedVector2Array([
					tip + dir_sw * 10.0,
					mid_p + nrm * (bw * 0.90),
					s_pos - dir_sw * (slen * 0.82),
					mid_p - nrm * (bw * 0.90),
				]), Color(scol.r, scol.g, scol.b, ma * 0.66))
				# 尖锐细长白芯剑芒
				_iai_add_canvas.draw_colored_polygon(PackedVector2Array([
					tip + dir_sw * 6.0,
					mid_p + nrm * (bw * 0.42),
					s_pos - dir_sw * (slen * 0.56),
					mid_p - nrm * (bw * 0.42),
				]), Color(1.0, 0.99, 0.92, ma * 0.98))
			if t >= 0.40:
				var xp: float = clampf((t - 0.40) / 0.54, 0.0, 1.0)
				var xa: float = (1.0 - xp * 0.82) * ma
				var cr_pts: Array[Vector2] = []
				if not _ult_enemy_screen_pts.is_empty():
					cr_pts = _ult_enemy_screen_pts
				else:
					cr_pts.append(Vector2(vp.x * 0.62, vp.y * 0.56))
					cr_pts.append(Vector2(vp.x * 0.44, vp.y * 0.42))
					cr_pts.append(Vector2(vp.x * 0.78, vp.y * 0.46))
				for ep in cr_pts:
					var h_len: float = 95.0 + xp * 125.0
					var v_len: float = 70.0 + xp * 92.0
					var star_t: float = maxf(1.5, (1.0 - xp * 0.65) * 9.0)
					# 锐利细长十字星芒（横/竖 + 45°细芒，告别粗叉圆圈）
					_iai_add_canvas.draw_colored_polygon(PackedVector2Array([
						ep + Vector2(-h_len, 0.0), ep + Vector2(0.0, -star_t),
						ep + Vector2(h_len, 0.0), ep + Vector2(0.0, star_t),
					]), Color(GateArt.GOLD.r, GateArt.GOLD.g, GateArt.GOLD.b, xa * 0.84))
					_iai_add_canvas.draw_colored_polygon(PackedVector2Array([
						ep + Vector2(0.0, -v_len), ep + Vector2(star_t * 0.85, 0.0),
						ep + Vector2(0.0, v_len), ep + Vector2(-star_t * 0.85, 0.0),
					]), Color(1.0, 0.99, 0.94, xa * 0.96))
					_iai_add_canvas.draw_circle(ep, 18.0 + (1.0 - xp) * 20.0, Color(1.0, 0.96, 0.78, xa * 0.65))
		else:
			# 青影绝尘：7 道高速交错的翡翠银白锐利渐变刀痕 + 飞散竹叶火星
			for sl_v in _ult_slashes:
				var sl: Dictionary = sl_v as Dictionary
				var lt: float = t - float(sl["delay"])
				if lt < 0.0 or lt > float(sl["dur"]):
					continue
				var sp_r: float = lt / float(sl["dur"])
				var sa: float = (1.0 - sp_r * 0.72) * ma
				var p0: Vector2 = sl["p0"] as Vector2
				var p1: Vector2 = p0.lerp(sl["p1"] as Vector2, clampf(lt / 0.09, 0.0, 1.0))
				var dir_l: Vector2 = (p1 - p0).normalized()
				var nrm_l: Vector2 = Vector2(-dir_l.y, dir_l.x)
				var mid_l: Vector2 = p0.lerp(p1, 0.5)
				var wid: float = 11.0 * (1.0 - sp_r * 0.55)
				_iai_add_canvas.draw_colored_polygon(PackedVector2Array([
					p0, mid_l + nrm_l * wid, p1, mid_l - nrm_l * wid,
				]), Color(0.24, 0.96, 0.70, sa * 0.68))
				_iai_add_canvas.draw_line(p0, p1, Color(1.0, 1.0, 1.0, sa), 3.6 * (1.0 - sp_r * 0.4), true)
			for sh_v in _ult_shards:
				var sh: Dictionary = sh_v as Dictionary
				var lp: Vector2 = sh["pos"] as Vector2
				var lsz: float = float(sh["sz"])
				var lrot: float = float(sh["rot"])
				var lcol: Color = sh["col"] as Color
				_iai_add_canvas.draw_line(lp, lp + Vector2(cos(lrot) * lsz * 2.1, sin(lrot) * lsz * 0.7), Color(lcol.r, lcol.g, lcol.b, ma * 0.85), 3.0, true)

	# 阶段 3（0.94–1.14s）：短暂高光闪白收束
	if t >= 0.94 and t <= 1.14:
		var fp: float = 1.0 - absf((t - 1.04) / 0.10)
		fp = clampf(fp, 0.0, 1.0)
		_iai_add_canvas.draw_rect(Rect2(Vector2.ZERO, vp), Color(1.0, 1.0, 1.0, fp * 0.36))


func _draw_ult_cutin_top() -> void:
	if _iai_top_canvas == null or (not _ult_active and _iai_t <= 0.0):
		return
	var t: float = _ult_t
	if t >= 0.86:
		return
	var vp: Vector2 = get_viewport_rect().size
	if vp.x < 100.0:
		vp = Vector2(1280.0, 720.0)
	var theme_c: Color = GateArt.CYAN if _ult_hero == "xiaohei_human" else (GateArt.GOLD if _ult_hero == "wuxian" else Color(0.40, 0.96, 0.72))
	var p_in: float = clampf(t / 0.15, 0.0, 1.0)
	var ease_in: float = 1.0 - pow(1.0 - p_in, 3.0)
	var p_out: float = 1.0 - clampf((t - 0.62) / 0.24, 0.0, 1.0)
	var ba: float = ease_in * p_out
	if ba <= 0.01:
		return

	# 统一高燃水墨笔刷暗底条（位于动态立绘后方、核心特效之上）
	var band_y: float = vp.y * 0.33
	var band_h: float = 176.0
	_iai_top_canvas.draw_rect(Rect2(0.0, band_y, vp.x, band_h), Color(0.025, 0.068, 0.072, ba * 0.92))
	_iai_top_canvas.draw_rect(Rect2(0.0, band_y + 10.0, vp.x, band_h - 20.0), Color(0.04, 0.11, 0.11, ba * 0.48))
	_iai_top_canvas.draw_line(Vector2(0.0, band_y), Vector2(vp.x, band_y), Color(theme_c.r, theme_c.g, theme_c.b, ba), 3.6, true)
	_iai_top_canvas.draw_line(Vector2(0.0, band_y + band_h), Vector2(vp.x, band_y + band_h), Color(GateArt.GOLD.r, GateArt.GOLD.g, GateArt.GOLD.b, ba), 3.6, true)


func _draw_ult_cutin_text() -> void:
	if _iai_text_canvas == null or (not _ult_active and _iai_t <= 0.0):
		return
	var t: float = _ult_t
	if t >= 0.86:
		return
	var vp: Vector2 = get_viewport_rect().size
	if vp.x < 100.0:
		vp = Vector2(1280.0, 720.0)
	var font_obj: Font = UIKit.font()
	var theme_c: Color = GateArt.CYAN if _ult_hero == "xiaohei_human" else (GateArt.GOLD if _ult_hero == "wuxian" else Color(0.40, 0.96, 0.72))
	var p_in: float = clampf(t / 0.15, 0.0, 1.0)
	var ease_in: float = 1.0 - pow(1.0 - p_in, 3.0)
	var p_out: float = 1.0 - clampf((t - 0.62) / 0.24, 0.0, 1.0)
	var ba: float = ease_in * p_out
	if ba <= 0.01:
		return
	# 最顶层招式书法大字 + 「灵域终结」副标（位于动态立绘之上，清晰无遮挡、无重影）
	var band_y: float = vp.y * 0.33
	var title_x: float = lerpf(vp.x * 0.72, vp.x * 0.43, ease_in)
	_iai_text_canvas.draw_string(font_obj, Vector2(title_x + 3.0, band_y + 108.0), _ult_move_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 76, Color(0.01, 0.02, 0.02, ba * 0.96))
	_iai_text_canvas.draw_string(font_obj, Vector2(title_x, band_y + 105.0), _ult_move_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 76, Color(GateArt.GOLD.r, GateArt.GOLD.g, GateArt.GOLD.b, ba))
	_iai_text_canvas.draw_line(Vector2(title_x, band_y + 122.0), Vector2(title_x + 286.0, band_y + 122.0), Color(theme_c.r, theme_c.g, theme_c.b, ba * 0.85), 2.4, true)
	_iai_text_canvas.draw_string(font_obj, Vector2(title_x + 4.0, band_y + 154.0), "灵域终结", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(theme_c.r, theme_c.g, theme_c.b, ba * 0.96))
