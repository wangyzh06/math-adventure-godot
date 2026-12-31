extends Control
## 数学动作战斗：答对出招、答错反击、连击、奥义演出与三星结算。

signal navigate(target: String, args: Dictionary)

const KEYPAD := ["7", "8", "9", "÷", "退格", "4", "5", "6", "×", "(", "1", "2", "3", "−", ")", "0", ".", "%", ":", "+"]

var main: Control
var args: Dictionary = {}

var stage_idx := 0
var stage: Dictionary = {}
var questions: Array = []
var q_idx := 0
var current_q: Dictionary = {}

var hero_key := "xiaohei_human"
var hero_meta: Dictionary = {}
var hero_stats: Dictionary = {}
var monster_key := "fox"
var monster_meta: Dictionary = {}

var monster_max_hp := 300
var monster_hp := 300
var hero_max_hp := 5
var hero_hp := 5
var combo := 0
var best_combo_run := 0
var correct_count := 0
var wrong_count := 0
var ult_gauge := 0.0
var busy := false
var finished := false
var _t := 0.0
var _frame_t := 0.0
var _run_anim := false
var _hero_busy := false
var _monster_busy := false
var _ult_playing := false
var _shake_time := 0.0
var _shake_total := 0.0
var _shake_strength := 0.0

var _world_root: Control
var _bg: TextureRect
var _hero_sprite: Sprite2D
var _monster_sprite: Sprite2D
var _hero_glow: TextureRect
var _monster_glow: TextureRect
var _fx: BattleFX
var _ui_root: Control
var _panel: PanelContainer
var _answer_area: VBoxContainer
var _stem_label: RichTextLabel
var _hint_label: Label
var _hint_used := false
var _question_counter: Label
var _combo_label: Label
var _ult_btn: Button
var _monster_hp_bar: ProgressBar
var _monster_name: Label
var _hero_status: Label
var _hero_hp_bar: ProgressBar
var _stage_title: Label
var _flash_rect: ColorRect
var _choice_buttons: Array = []
var _input_buttons: Array = []
var _answer_values: Array = []
var _active_input := 0
var _answer_built_for := ""
var _hero_base_pos := Vector2.ZERO
var _monster_base_pos := Vector2.ZERO
var _hero_base_scale := Vector2.ONE
var _monster_base_scale := Vector2.ONE
var _intro_playing := false
var _stance_t := 0.0
var _stance_up := false
var _hero_anim_t := 0.0
var _hero_anim_fps := 8.0
var _hero_anim_loop := true
var _monster_anim_t := 0.0
var _monster_anim_fps := 8.0
var _result_layer: CanvasLayer = null


func _ready() -> void:
	stage_idx = int(args.get("stage", 0))
	stage_idx = clampi(stage_idx, 0, GameState.stages.size() - 1)
	stage = GameState.stages[stage_idx]
	questions = stage["questions"]
	hero_key = GameState.hero_key
	hero_meta = GameData.hero(hero_key)
	hero_stats = GameState.hero_stats(hero_key)
	monster_key = GameData.WORLD_MONSTER.get(str(stage["world"]), "fox")
	monster_meta = GameData.MONSTERS[monster_key]
	monster_max_hp = 300 + stage_idx * 8
	monster_hp = monster_max_hp
	hero_max_hp = int(hero_stats["max_hp"])
	hero_hp = hero_max_hp
	_build()
	AudioManager.play_bgm("battle")
	AudioManager.play_voice(hero_meta["voice"], "select")
	resized.connect(_layout_characters)
	call_deferred("_layout_characters")
	_next_question()
	call_deferred("_play_intro")


func _play_intro() -> void:
	await get_tree().process_frame
	if finished:
		return
	_intro_playing = true
	busy = true
	_hero_busy = true
	_monster_busy = true
	_run_anim = true
	_frame_t = 0.0
	_set_hero_texture(hero_meta["run"], int(hero_meta.get("run_frames", 8)))
	_hero_sprite.position = Vector2(-220, _hero_base_pos.y)
	_monster_sprite.modulate = Color(1, 1, 1, 0)
	_monster_sprite.position = _monster_base_pos + Vector2(200, 0)
	_monster_sprite.rotation = 0.15
	_monster_glow.modulate.a = 0.0
	AudioManager.play_sfx("whoosh")
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_hero_sprite, "position", _hero_base_pos, 0.65).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(_monster_sprite, "modulate:a", 1.0, 0.45).set_delay(0.25)
	tw.tween_property(_monster_sprite, "position", _monster_base_pos, 0.55).set_delay(0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_monster_sprite, "rotation", 0.0, 0.55).set_delay(0.25)
	tw.tween_property(_monster_glow, "modulate:a", 0.5, 0.5).set_delay(0.35)
	await tw.finished
	_run_anim = false
	_hero_idle_anim()
	_hero_sprite.position = _hero_base_pos
	_hero_sprite.scale = _hero_base_scale
	_hero_busy = false
	_monster_busy = false
	_monster_sprite.scale = _monster_base_scale
	_monster_idle_anim()
	AudioManager.play_sfx("lock_on")
	_fx.big_text(Vector2(size.x * 0.5, size.y * 0.24), "战斗开始！", hero_meta["accent2"], 58)
	await get_tree().create_timer(0.45).timeout
	_intro_playing = false
	busy = false


func _build() -> void:
	_world_root = Control.new()
	add_child(_world_root)
	_world_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_world_root.clip_contents = true

	_bg = TextureRect.new()
	_bg.texture = UIKit.tex(GameData.WORLD_BG.get(str(stage["world"]), "bg_arena_jade.jpg"))
	_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_world_root.add_child(_bg)
	_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg.modulate = Color(0.92, 0.94, 1.0, 1.0)

	var gtop := UIKit.gradient(Color(0.015, 0.025, 0.05, 0.80), Color(0.015, 0.025, 0.05, 0.0), true)
	_world_root.add_child(gtop)
	gtop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var gbot := UIKit.gradient(Color(0.015, 0.025, 0.05, 0.0), Color(0.015, 0.025, 0.05, 0.55), true)
	_world_root.add_child(gbot)
	gbot.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# 氛围粒子
	var amb := CPUParticles2D.new()
	amb.texture = UIKit.dot_tex(Color(1, 1, 1))
	amb.position = Vector2(800, 520)
	amb.amount = 26
	amb.lifetime = 7.0
	amb.preprocess = 7.0
	amb.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	amb.emission_rect_extents = Vector2(720, 300)
	amb.gravity = Vector2(0, -22)
	amb.initial_velocity_min = 6.0
	amb.initial_velocity_max = 26.0
	amb.spread = 40.0
	amb.direction = Vector2(0, -1)
	amb.scale_amount_min = 0.04
	amb.scale_amount_max = 0.16
	var mglow: Color = monster_meta["glow"]
	amb.color = Color(mglow.r, mglow.g, mglow.b, 0.55)
	_world_root.add_child(amb)

	# 光晕
	_monster_glow = TextureRect.new()
	_monster_glow.texture = UIKit.dot_tex(mglow)
	_monster_glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_monster_glow.stretch_mode = TextureRect.STRETCH_SCALE
	_monster_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_monster_glow.modulate = Color(1, 1, 1, 0.5)
	_world_root.add_child(_monster_glow)
	_hero_glow = TextureRect.new()
	_hero_glow.texture = UIKit.dot_tex(hero_meta["accent"])
	_hero_glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hero_glow.stretch_mode = TextureRect.STRETCH_SCALE
	_hero_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hero_glow.modulate = Color(1, 1, 1, 0.42)
	_world_root.add_child(_hero_glow)

	_hero_sprite = Sprite2D.new()
	_hero_sprite.texture = UIKit.tex(hero_meta["idle"])
	_hero_sprite.centered = true
	_world_root.add_child(_hero_sprite)
	_monster_sprite = Sprite2D.new()
	var mon_sheet := str(monster_meta.get("idle_sheet", ""))
	if mon_sheet != "" and UIKit.tex(mon_sheet) != null:
		_monster_sprite.texture = UIKit.tex(mon_sheet)
		_monster_sprite.hframes = int(monster_meta.get("idle_frames", 10))
		_monster_anim_fps = 8.0
	else:
		_monster_sprite.texture = UIKit.tex(monster_meta["asset"])
	_monster_sprite.centered = true
	_world_root.add_child(_monster_sprite)

	_fx = BattleFX.new()
	_world_root.add_child(_fx)

	# 闪白层
	var fx_layer := CanvasLayer.new()
	fx_layer.layer = 25
	add_child(fx_layer)
	_flash_rect = ColorRect.new()
	_flash_rect.color = Color(1, 1, 1, 0)
	_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx_layer.add_child(_flash_rect)
	_flash_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# ---------- HUD ----------
	_ui_root = Control.new()
	_ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ui_root)
	_ui_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var top := UIKit.hbox(12)
	_ui_root.add_child(top)
	top.anchor_left = 0.0
	top.anchor_right = 1.0
	top.anchor_top = 0.0
	top.anchor_bottom = 0.0
	top.offset_left = 22
	top.offset_right = -22
	top.offset_top = 14
	top.offset_bottom = 104
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var exit_btn := UIKit.button("‹ 退出", UIKit.MUTED, false, 15, 40)
	exit_btn.custom_minimum_size = Vector2(100, 46)
	exit_btn.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	exit_btn.pressed.connect(_confirm_exit)
	top.add_child(exit_btn)

	var title_col := UIKit.vbox(0)
	title_col.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var world_l := UIKit.label("%s · %s" % [stage["world"], _tier_of(str(stage["id"]))], 14, GameData.world_color(str(stage["world"])).lightened(0.25))
	title_col.add_child(world_l)
	_stage_title = UIKit.label(str(stage["title"]), 19, UIKit.TEXT)
	title_col.add_child(_stage_title)
	top.add_child(title_col)

	var spacer1 := Control.new()
	spacer1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer1.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(spacer1)

	# 首领血条
	var mon_panel := UIKit.panel(Color(0.03, 0.05, 0.09, 0.72), 18, Color(mglow.r, mglow.g, mglow.b, 0.35), 1, 0)
	var mps: StyleBoxFlat = mon_panel.get_theme_stylebox("panel").duplicate()
	mps.content_margin_left = 16
	mps.content_margin_right = 16
	mps.content_margin_top = 8
	mps.content_margin_bottom = 8
	mon_panel.add_theme_stylebox_override("panel", mps)
	mon_panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	mon_panel.custom_minimum_size = Vector2(460, 0)
	top.add_child(mon_panel)
	var mv := UIKit.vbox(3)
	mon_panel.add_child(mv)
	var mrow := UIKit.hbox(8)
	mv.add_child(mrow)
	_monster_name = UIKit.label(str(monster_meta["name"]), 17, Color(0.96, 0.97, 1.0))
	_monster_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mrow.add_child(_monster_name)
	mrow.add_child(UIKit.label(str(monster_meta["title"]), 12, mglow.lightened(0.25)))
	_monster_hp_bar = UIKit.progress(monster_hp, monster_max_hp, mglow, 14)
	_monster_hp_bar.show_percentage = true
	mv.add_child(_monster_hp_bar)

	# 连击 + 奥义
	var right_col := UIKit.vbox(6)
	right_col.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	right_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(right_col)
	var combo_panel := UIKit.panel(Color(0.03, 0.05, 0.09, 0.72), 14, Color(UIKit.GOLD.r, UIKit.GOLD.g, UIKit.GOLD.b, 0.30), 1, 0)
	var cps: StyleBoxFlat = combo_panel.get_theme_stylebox("panel").duplicate()
	cps.content_margin_left = 14
	cps.content_margin_right = 14
	cps.content_margin_top = 4
	cps.content_margin_bottom = 4
	combo_panel.add_theme_stylebox_override("panel", cps)
	right_col.add_child(combo_panel)
	_combo_label = UIKit.label("连击 ×0", 19, UIKit.GOLD)
	_combo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	combo_panel.add_child(_combo_label)
	_ult_btn = Button.new()
	_ult_btn.text = "奥义\n0%"
	_ult_btn.focus_mode = Control.FOCUS_NONE
	_ult_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_ult_btn.custom_minimum_size = Vector2(126, 68)
	_ult_btn.add_theme_font_override("font", UIKit.font())
	_ult_btn.add_theme_font_size_override("font_size", UIKit.fs(15))
	_ult_btn.pressed.connect(_on_ult_pressed)
	right_col.add_child(_ult_btn)
	_update_ult_style()

	# ---------- 题目面板 ----------
	_panel = UIKit.panel(Color(0.03, 0.052, 0.095, 0.94), 24, Color(1, 1, 1, 0.10), 1, 14)
	_ui_root.add_child(_panel)
	_panel.anchor_left = 0.0
	_panel.anchor_right = 1.0
	_panel.anchor_top = 0.455
	_panel.anchor_bottom = 1.0
	_panel.offset_left = 18
	_panel.offset_right = -18
	_panel.offset_top = 2
	_panel.offset_bottom = -14
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var body := UIKit.hbox(22)
	_panel.add_child(body)

	var left := UIKit.vbox(6)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 1.08
	body.add_child(left)
	var qhead := UIKit.hbox(10)
	left.add_child(qhead)
	_hero_status = UIKit.label("", 15, hero_meta["accent2"].lightened(0.1))
	qhead.add_child(_hero_status)
	_hero_hp_bar = UIKit.progress(hero_hp, hero_max_hp, UIKit.ROSE, 10)
	_hero_hp_bar.custom_minimum_size = Vector2(90, 10)
	_hero_hp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	qhead.add_child(_hero_hp_bar)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	qhead.add_child(sp)
	_question_counter = UIKit.label("第 1/12 题", 14, UIKit.MUTED)
	qhead.add_child(_question_counter)
	var hint_btn := UIKit.button("提示", UIKit.GOLD, false, 13, 38)
	hint_btn.custom_minimum_size = Vector2(78, 38)
	hint_btn.pressed.connect(_on_hint)
	qhead.add_child(hint_btn)

	_stem_label = UIKit.rich("", 19, UIKit.TEXT)
	_stem_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stem_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stem_label.custom_minimum_size = Vector2(0, 150)
	left.add_child(_stem_label)
	_hint_label = UIKit.label("", 14, UIKit.GOLD, true)
	_hint_label.visible = false
	left.add_child(_hint_label)

	_answer_area = UIKit.vbox(6)
	_answer_area.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_answer_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_answer_area.custom_minimum_size = Vector2(540, 0)
	body.add_child(_answer_area)

	_update_hud()


func _tier_of(set_id: String) -> String:
	if set_id.ends_with("-A"):
		return "初阵"
	if set_id.ends_with("-B"):
		return "进阶"
	if set_id.ends_with("-C"):
		return "首领"
	return "试炼"


func _layout_characters() -> void:
	if _hero_sprite == null or size.x < 10.0:
		return
	var sz := size
	_hero_base_pos = Vector2(sz.x * 0.235, sz.y * 0.275)
	_monster_base_pos = Vector2(sz.x * 0.765, sz.y * 0.255)
	var hh := sz.y * 0.38 * float(hero_meta["battle_scale"])
	var mh := sz.y * 0.38
	if not _hero_busy:
		_hero_sprite.position = _hero_base_pos
		_scale_hero_texture()
	if not _monster_busy:
		_monster_sprite.position = _monster_base_pos
	_monster_base_scale = Vector2.ONE * (mh / float(_monster_sprite.texture.get_height()))
	_monster_sprite.scale = _monster_base_scale
	_hero_glow.size = Vector2(hh * 1.5, hh * 1.5)
	_hero_glow.position = _hero_base_pos - _hero_glow.size * 0.5
	_monster_glow.size = Vector2(mh * 1.55, mh * 1.55)
	_monster_glow.position = _monster_base_pos - _monster_glow.size * 0.5
	_bg.pivot_offset = sz * 0.5


func _scale_hero_texture() -> void:
	if _hero_sprite.texture == null:
		return
	var sz := size
	var hh := sz.y * 0.38 * float(hero_meta["battle_scale"])
	var fh := float(_hero_sprite.texture.get_height()) / float(max(1, _hero_sprite.vframes))
	if fh > 0.0:
		_hero_base_scale = Vector2.ONE * (hh / fh)
		_hero_sprite.scale = _hero_base_scale


func _set_hero_texture(name: String, frames: int = 1) -> void:
	var tex := UIKit.tex(name)
	if tex == null:
		return
	_hero_sprite.texture = tex
	_hero_sprite.hframes = frames
	_hero_sprite.vframes = 1
	_hero_sprite.frame = 0
	_scale_hero_texture()


func _play_hero_anim(sheet: String, frames: int, fps: float, loop: bool) -> void:
	if sheet == "" or frames <= 1:
		return
	var tex := UIKit.tex(sheet)
	if tex == null:
		return
	_hero_sprite.texture = tex
	_hero_sprite.hframes = frames
	_hero_sprite.vframes = 1
	_hero_sprite.frame = 0
	_hero_anim_t = 0.0
	_hero_anim_fps = fps
	_hero_anim_loop = loop
	_scale_hero_texture()


func _hero_idle_anim() -> void:
	_play_hero_anim(str(hero_meta.get("idle_sheet", "")), int(hero_meta.get("idle_frames", 1)), 9.0, true)


func _monster_idle_anim() -> void:
	var sheet := str(monster_meta.get("idle_sheet", ""))
	if sheet == "":
		return
	if _monster_sprite.texture != UIKit.tex(sheet):
		_monster_sprite.texture = UIKit.tex(sheet)
		_monster_sprite.hframes = int(monster_meta.get("idle_frames", 10))
		_monster_sprite.vframes = 1
		_monster_sprite.scale = _monster_base_scale
	_monster_sprite.frame = 0
	_monster_anim_t = 0.0


func _resized_notify() -> void:
	_layout_characters()


func _next_question() -> void:
	if finished:
		return
	if q_idx >= questions.size():
		_finish(false)
		return
	current_q = questions[q_idx]
	busy = false
	_hint_used = false
	_hint_label.visible = false
	_answer_values.clear()
	var count := _input_count()
	for i in count:
		_answer_values.append("")
	_active_input = 0
	_choice_buttons.clear()
	_input_buttons.clear()
	_question_counter.text = "第 %d/%d 题" % [q_idx + 1, questions.size()]
	_stem_label.text = str(current_q.get("stem", ""))
	_build_answer_area()
	_update_hud()


func _input_count() -> int:
	var judge: Dictionary = current_q.get("judge", {})
	var targets: Array = judge.get("targets", [])
	return max(1, targets.size())


func _is_choice() -> bool:
	return str(current_q.get("judge", {}).get("mode", "")) == "choice" and not current_q.get("opts", []).is_empty()


func _build_answer_area() -> void:
	for c in _answer_area.get_children():
		c.queue_free()
	_choice_buttons.clear()
	_input_buttons.clear()
	if _is_choice():
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 10)
		grid.add_theme_constant_override("v_separation", 10)
		grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_answer_area.add_child(grid)
		var opts: Array = current_q.get("opts", [])
		for i in opts.size():
			var b := Button.new()
			b.text = str(opts[i])
			b.focus_mode = Control.FOCUS_NONE
			b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.custom_minimum_size = Vector2(0, 104)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.size_flags_vertical = Control.SIZE_EXPAND_FILL
			b.add_theme_font_override("font", UIKit.font())
			b.add_theme_font_size_override("font_size", UIKit.fs(15))
			b.add_theme_stylebox_override("normal", UIKit.sb(Color(0.075, 0.11, 0.185, 0.92), 14, Color(1, 1, 1, 0.10), 1, 12))
			b.add_theme_stylebox_override("hover", UIKit.sb(Color(0.11, 0.17, 0.27, 0.96), 14, Color(UIKit.TEAL.r, UIKit.TEAL.g, UIKit.TEAL.b, 0.7), 1, 12))
			b.add_theme_stylebox_override("pressed", UIKit.sb(Color(0.12, 0.2, 0.3, 1.0), 14, UIKit.TEAL, 1, 12))
			b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
			b.add_theme_color_override("font_color", Color(0.90, 0.94, 1.0))
			b.add_theme_color_override("font_hover_color", Color(1, 1, 1))
			b.add_theme_color_override("font_pressed_color", Color(1, 1, 1))
			b.add_theme_color_override("font_disabled_color", Color(0.95, 0.97, 1.0))
			UIKit.tap_feedback(b, UIKit.TEAL, true)
			b.pressed.connect(func(): _on_choice(i))
			grid.add_child(b)
			_choice_buttons.append(b)
	else:
		var in_row := UIKit.hbox(8)
		_answer_area.add_child(in_row)
		for i in _input_count():
			var b := Button.new()
			b.focus_mode = Control.FOCUS_NONE
			b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			b.custom_minimum_size = Vector2(0, 52)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.add_theme_font_override("font", UIKit.font())
			b.add_theme_font_size_override("font_size", UIKit.fs(21))
			UIKit.tap_feedback(b, hero_meta["accent2"], true)
			b.pressed.connect(func():
				if not busy:
					_active_input = i
					_refresh_inputs()
			)
			in_row.add_child(b)
			_input_buttons.append(b)
		var pad := GridContainer.new()
		pad.columns = 5
		pad.add_theme_constant_override("h_separation", 6)
		pad.add_theme_constant_override("v_separation", 5)
		pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_answer_area.add_child(pad)
		for k in KEYPAD:
			var kb := UIKit.key_button(k, hero_meta["accent2"], 20, 46)
			if k == "退格":
				kb.pressed.connect(func(): _on_key("⌫"))
			else:
				kb.pressed.connect(func(): _on_key(k))
			pad.add_child(kb)
		var bottom := UIKit.hbox(10)
		_answer_area.add_child(bottom)
		var clear_btn := UIKit.button("清空", UIKit.MUTED, false, 15, 50)
		clear_btn.custom_minimum_size = Vector2(104, 50)
		clear_btn.pressed.connect(func():
			if not busy and _active_input < _answer_values.size():
				_answer_values[_active_input] = ""
				_refresh_inputs()
		)
		bottom.add_child(clear_btn)
		var sp2 := Control.new()
		sp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bottom.add_child(sp2)
		var ok_btn := UIKit.button("确认作答", UIKit.TEAL, true, 17, 50)
		ok_btn.custom_minimum_size = Vector2(190, 50)
		ok_btn.pressed.connect(_on_submit)
		bottom.add_child(ok_btn)
	_refresh_inputs()


func _refresh_inputs() -> void:
	for i in _input_buttons.size():
		var b: Button = _input_buttons[i]
		var v := str(_answer_values[i]) if i < _answer_values.size() else ""
		b.text = v if v != "" else "（%d）" % (i + 1)
		var active := i == _active_input
		var accent: Color = hero_meta["accent2"]
		b.add_theme_stylebox_override("normal", UIKit.sb(Color(0.085, 0.125, 0.205, 0.95) if not active else Color(accent.r, accent.g, accent.b, 0.16), 12, Color(accent.r, accent.g, accent.b, 0.95) if active else Color(1, 1, 1, 0.10), 2 if active else 1, 8))
		b.add_theme_stylebox_override("hover", UIKit.sb(Color(accent.r, accent.g, accent.b, 0.16), 12, Color(accent.r, accent.g, accent.b, 0.8), 2, 8))
		b.add_theme_stylebox_override("pressed", UIKit.sb(Color(accent.r, accent.g, accent.b, 0.24), 12, accent, 2, 8))
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		b.add_theme_color_override("font_color", Color(1, 1, 1) if v != "" else Color(0.60, 0.68, 0.78))
		b.add_theme_color_override("font_hover_color", Color(1, 1, 1))


func _on_key(key: String) -> void:
	if busy or finished:
		return
	if _active_input < 0 or _active_input >= _answer_values.size():
		return
	var v := str(_answer_values[_active_input])
	if key == "⌫":
		if v.length() > 0:
			v = v.substr(0, v.length() - 1)
	elif key == "清空":
		v = ""
	else:
		if v.length() < 28:
			v += key
	_answer_values[_active_input] = v
	_refresh_inputs()


func _on_hint() -> void:
	if finished:
		return
	var hints: Array = current_q.get("hints", [])
	if hints.is_empty():
		hints = [str(current_q.get("key", "仔细读题，先找单位 1 或数量关系。"))]
	var idx := 0
	if _hint_used:
		idx = 1
	_hint_used = true
	_hint_label.text = "提示：%s" % str(hints[min(idx, hints.size() - 1)])
	_hint_label.visible = true


func _on_choice(index: int) -> void:
	if busy or finished or not _is_choice():
		return
	busy = true
	var letter := char(65 + index)
	var res := MathJudge.eval_choice(letter, current_q)
	var target := str(current_q.get("judge", {}).get("ans", "")).strip_edges().to_upper()
	for i in _choice_buttons.size():
		var b: Button = _choice_buttons[i]
		var l := char(65 + i)
		b.disabled = true
		if l == target:
			b.add_theme_stylebox_override("disabled", UIKit.sb(Color(0.10, 0.32, 0.22, 0.96), 14, UIKit.GREEN, 2, 10))
			b.add_theme_color_override("font_disabled_color", Color(0.85, 1.0, 0.9))
		elif i == index:
			b.add_theme_stylebox_override("disabled", UIKit.sb(Color(0.34, 0.10, 0.14, 0.96), 14, UIKit.ROSE, 2, 10))
			b.add_theme_color_override("font_disabled_color", Color(1.0, 0.86, 0.88))
		else:
			b.add_theme_stylebox_override("disabled", UIKit.sb(Color(0.07, 0.10, 0.17, 0.7), 14, Color(1, 1, 1, 0.06), 1, 10))
			b.add_theme_color_override("font_disabled_color", Color(0.55, 0.62, 0.72))
	_handle_result(res)


func _on_submit() -> void:
	if busy or finished:
		return
	var any_filled := false
	for v in _answer_values:
		if str(v).strip_edges() != "":
			any_filled = true
			break
	if not any_filled:
		GameState.toast.emit("请先输入答案或算式", UIKit.GOLD)
		return
	busy = true
	var judge: Dictionary = current_q.get("judge", {})
	var targets: Array = judge.get("targets", [])
	var res: Dictionary
	if targets.size() <= 1:
		res = MathJudge.eval_single_question(str(_answer_values[0]), current_q)
	else:
		res = MathJudge.eval_parts(_answer_values, current_q)
	_handle_result(res)


func _handle_result(res: Dictionary) -> void:
	var ok: bool = res.get("ok", false)
	if GameState.haptics_enabled:
		Input.vibrate_handheld(18 if ok else 38)
	if ok:
		combo += 1
		if combo > best_combo_run:
			best_combo_run = combo
		correct_count += 1
		var bonus_crit: bool = res.get("bonus_crit", false)
		GameState.record_answer(true, bonus_crit, combo)
		ult_gauge = minf(100.0, ult_gauge + 16.0 + (8.0 if bonus_crit else 0.0))
		_update_hud()
		AudioManager.play_sfx("correct")
		if bonus_crit:
			_fx.big_text(Vector2(size.x * 0.5, size.y * 0.16), "算式暴击！", UIKit.GOLD, 52)
			AudioManager.play_sfx("lock_on")
		await _hero_attack(bonus_crit)
		if finished:
			return
		await get_tree().create_timer(0.30).timeout
		if finished:
			return
		q_idx += 1
		_next_question()
	else:
		combo = 0
		wrong_count += 1
		GameState.record_answer(false, false, 0)
		_update_hud()
		AudioManager.play_sfx("wrong")
		await _monster_attack()
		if finished:
			return
		await _show_explanation(res)
		if finished:
			return
		if hero_hp <= 0:
			_finish(false)
			return
		q_idx += 1
		if q_idx >= questions.size():
			_finish(false)
			return
		_next_question()


func _hero_attack(bonus_crit: bool) -> void:
	var is_crit := bonus_crit or (randi() % 100) < int(hero_stats["crit"])
	var mult := 1.0 + minf(float(combo), 10.0) * 0.05
	if is_crit:
		mult *= 1.5
	if bonus_crit:
		mult *= 1.25
	var dmg := int(round(float(hero_stats["atk"]) * mult * randf_range(0.92, 1.08)))
	var accent: Color = hero_meta["accent2"]
	_hero_busy = true
	# ① 蓄力：压低身形 + 光晕收缩 + 粒子内吸
	_set_hero_texture(hero_meta["charge"], 1)
	AudioManager.play_sfx("lock_on", 0.85)
	var glow_tw := create_tween()
	glow_tw.tween_property(_hero_glow, "modulate:a", 0.85, 0.16)
	glow_tw.tween_property(_hero_glow, "modulate:a", 0.42, 0.22)
	var charge_tw := create_tween().set_parallel(true)
	charge_tw.tween_property(_hero_sprite, "scale", _hero_base_scale * 0.88, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	charge_tw.tween_property(_hero_sprite, "position", _hero_base_pos + Vector2(-24, 10), 0.14)
	_fx.burst(_hero_sprite.position + Vector2(0, 20), accent, 14, 150.0, 0.7)
	await get_tree().create_timer(0.18).timeout
	# ② 残影突进
	_set_hero_texture(hero_meta["run"], int(hero_meta.get("run_frames", 8)))
	_run_anim = true
	_frame_t = 0.0
	AudioManager.play_sfx("whoosh")
	var target_pos := _monster_base_pos + Vector2(-size.x * 0.10, 0.0)
	var dash_tw := create_tween().set_parallel(true)
	dash_tw.tween_property(_hero_sprite, "position", target_pos, 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	dash_tw.tween_property(_hero_sprite, "scale", _hero_base_scale, 0.14)
	_spawn_afterimages(_hero_sprite, 5, 0.30, accent)
	await dash_tw.finished
	_run_anim = false
	_hero_sprite.frame = 0
	# ③ 第一段：踢击
	_set_hero_texture(hero_meta["action2"], 1)
	AudioManager.play_sfx("impact_crit" if is_crit else "impact")
	_fx.slash(_monster_sprite.position + Vector2(0, -10), accent, 156.0, -0.7, 0.32, 17.0)
	_fx.burst(_monster_sprite.position, accent, 30 if is_crit else 20, 520.0, 1.15 if is_crit else 1.0)
	_fx.ring(_monster_sprite.position, accent, 130.0 if is_crit else 100.0, 0.34, 8.0)
	_hit_monster(dmg, is_crit)
	await get_tree().create_timer(0.16).timeout
	if monster_hp <= 0:
		await _monster_defeat()
		_finish(true)
		return
	# ④ 第二段：掌印/斩击收尾（后撤半步再突进）
	_set_hero_texture(hero_meta["action"], 1)
	var back_pos := target_pos + Vector2(-58, 0)
	var back_tw := create_tween()
	back_tw.tween_property(_hero_sprite, "position", back_pos, 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await back_tw.finished
	AudioManager.play_sfx("whoosh", 1.15)
	var fin_tw := create_tween()
	fin_tw.tween_property(_hero_sprite, "position", target_pos + Vector2(24, -6), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await fin_tw.finished
	AudioManager.play_sfx("shatter" if is_crit else "metal_ring")
	_fx.slash(_monster_sprite.position + Vector2(-18, 12), Color(1, 1, 1), 124.0, 0.7, 0.26, 11.0)
	_fx.burst(_monster_sprite.position, Color(1, 1, 1), 16, 380.0, 1.0)
	_fx.ring(_monster_sprite.position, Color(1, 1, 1, 1), 190.0, 0.4, 6.0)
	var crit_extra := int(round(float(dmg) * 0.25)) if is_crit else 0
	if crit_extra > 0:
		_hit_monster(crit_extra, false, true)
	if is_crit:
		_fx.big_text(Vector2(size.x * 0.5, size.y * 0.16), "暴击！", Color(1, 0.78, 0.3), 54)
		_shake(15.0, 0.30)
		_flash_screen(Color(1.0, 0.95, 0.75), 0.30, 0.27)
	else:
		_shake(7.0, 0.20)
	await get_tree().create_timer(0.20).timeout
	if monster_hp <= 0:
		await _monster_defeat()
		_finish(true)
		return
	# ⑤ 归位：跑图返回
	_set_hero_texture(hero_meta["run"], int(hero_meta.get("run_frames", 8)))
	_run_anim = true
	_frame_t = 0.0
	var ret_tw := create_tween()
	ret_tw.tween_property(_hero_sprite, "position", _hero_base_pos, 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_spawn_afterimages(_hero_sprite, 3, 0.22, accent)
	await ret_tw.finished
	_run_anim = false
	_hero_idle_anim()
	_hero_sprite.position = _hero_base_pos
	_hero_sprite.scale = _hero_base_scale
	_hero_busy = false


func _hit_monster(dmg: int, is_crit: bool, silent_number: bool = false) -> void:
	monster_hp = max(0, monster_hp - dmg)
	_update_hud()
	if not silent_number:
		_fx.damage(_monster_sprite.position + Vector2(0, -100), "-%d" % dmg, Color(1, 0.9, 0.5) if not is_crit else Color(1, 0.62, 0.22), is_crit)
	else:
		_fx.damage(_monster_sprite.position + Vector2(28, -128), "-%d" % dmg, Color(1, 0.75, 0.35), false)
	# 受击：闪白 + 抖动 + 后退
	_monster_busy = true
	var mp := _monster_base_pos
	_monster_sprite.modulate = Color(2.6, 2.6, 2.6, 1.0)
	var twf := create_tween()
	twf.tween_property(_monster_sprite, "modulate", Color(1, 1, 1, 1), 0.26)
	var rec := create_tween().set_parallel(true)
	rec.tween_property(_monster_sprite, "position", mp + Vector2(34 if is_crit else 22, -8), 0.07)
	rec.tween_property(_monster_sprite, "rotation", 0.10 if not is_crit else 0.18, 0.07)
	rec.chain().tween_property(_monster_sprite, "position", mp, 0.24).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	rec.chain().parallel().tween_property(_monster_sprite, "rotation", 0.0, 0.24)
	get_tree().create_timer(0.13).timeout.connect(func(): _monster_busy = false)


func _spawn_afterimages(src: Sprite2D, count: int, lifespan: float, tint: Color) -> void:
	if src.texture == null:
		return
	for i in count:
		var img := Sprite2D.new()
		img.texture = src.texture
		img.hframes = src.hframes
		img.vframes = src.vframes
		img.frame = src.frame
		img.centered = true
		img.scale = src.scale
		img.rotation = src.rotation
		img.position = src.position + Vector2(-14.0 * i, 0.0)
		img.modulate = Color(tint.r, tint.g, tint.b, 0.42 - i * 0.05)
		_world_root.add_child(img)
		_world_root.move_child(img, _hero_sprite.get_index())
		var tw := img.create_tween()
		tw.tween_interval(0.04 * i)
		tw.tween_property(img, "modulate:a", 0.0, lifespan)
		tw.parallel().tween_property(img, "position:x", img.position.x - 46.0, lifespan)
		tw.chain().tween_callback(img.queue_free)


func _monster_attack() -> void:
	_monster_busy = true
	AudioManager.play_sfx("pounce")
	var mp := _monster_base_pos
	# ① 预警：后仰蓄势 + 眼睛发亮
	var wind := create_tween().set_parallel(true)
	wind.tween_property(_monster_sprite, "position", mp + Vector2(-34, -10), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	wind.tween_property(_monster_sprite, "scale", _monster_base_scale * 1.10, 0.16)
	wind.tween_property(_monster_glow, "modulate:a", 0.85, 0.16)
	_fx.ring(_monster_sprite.position, Color(1, 0.35, 0.4), 120.0, 0.3, 5.0)
	await wind.finished
	# ② 扑击
	var to := _hero_sprite.position + Vector2(104, 0)
	AudioManager.play_sfx("whoosh", 0.8)
	var tw := create_tween()
	tw.tween_property(_monster_sprite, "position", to, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(_monster_sprite, "scale", _monster_base_scale * 0.94, 0.18)
	await tw.finished
	# ③ 命中：玩家换 hurt 图 + 后仰
	var hit_sheet := str(hero_meta.get("hit_sheet", ""))
	if hit_sheet != "" and UIKit.tex(hit_sheet) != null:
		_play_hero_anim(hit_sheet, int(hero_meta.get("hit_frames", 6)), 16.0, false)
	else:
		_set_hero_texture(hero_meta["hurt"], 1)
	hero_hp = max(0, hero_hp - 1)
	_update_hud()
	AudioManager.play_sfx("impact_crit")
	AudioManager.play_voice(hero_meta["voice"], "hurt")
	_fx.burst(_hero_sprite.position, Color(1, 0.42, 0.45), 26, 420.0, 1.15)
	_fx.slash(_hero_sprite.position, Color(1, 0.35, 0.4), 110.0, 1.9, 0.26, 12.0)
	_fx.damage(_hero_sprite.position + Vector2(0, -96), "-1", Color(1, 0.45, 0.45))
	_shake(12.0, 0.28)
	_flash_screen(Color(0.9, 0.1, 0.16), 0.36, 0.30)
	var knock := create_tween()
	knock.tween_property(_hero_sprite, "position", _hero_base_pos + Vector2(-52, -6), 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	knock.parallel().tween_property(_hero_sprite, "rotation", -0.16, 0.10)
	await knock.finished
	await get_tree().create_timer(0.20).timeout
	# ④ 怪物回位
	var back := create_tween().set_parallel(true)
	back.tween_property(_monster_sprite, "position", mp, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	back.tween_property(_monster_sprite, "scale", _monster_base_scale, 0.24)
	back.tween_property(_monster_glow, "modulate:a", 0.48, 0.24)
	# ⑤ 玩家回位并恢复待机
	var hero_back := create_tween().set_parallel(true)
	hero_back.tween_property(_hero_sprite, "position", _hero_base_pos, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	hero_back.tween_property(_hero_sprite, "rotation", 0.0, 0.26)
	await back.finished
	await hero_back.finished
	_monster_busy = false
	_hero_idle_anim()
	_hero_sprite.position = _hero_base_pos
	_hero_sprite.rotation = 0.0


func _monster_defeat() -> void:
	var mglow: Color = monster_meta["glow"]
	AudioManager.play_sfx("shatter")
	AudioManager.play_sfx("victory")
	_fx.burst(_monster_sprite.position, mglow, 64, 660.0, 1.8)
	_fx.burst(_monster_sprite.position, Color(1, 1, 1), 24, 420.0, 1.0)
	_fx.ring(_monster_sprite.position, mglow, 300.0, 0.7, 12.0)
	_flash_screen(Color(1, 1, 1), 0.55, 0.4)
	_shake(18.0, 0.4)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_monster_sprite, "modulate:a", 0.0, 0.55)
	tw.tween_property(_monster_sprite, "scale", _monster_sprite.scale * 1.18, 0.55)
	tw.tween_property(_monster_glow, "modulate:a", 0.0, 0.55)
	await tw.finished


func _on_ult_pressed() -> void:
	if busy or finished or ult_gauge < 100.0 or _ult_playing:
		return
	busy = true
	_ult_playing = true
	ult_gauge = 0.0
	_update_hud()
	AudioManager.play_voice(hero_meta["voice"], "ult")
	var ult := UltCinematic.new()
	add_child(ult)
	ult.impact.connect(_on_ult_impact)
	ult.play(hero_key)
	await ult.finished
	_ult_playing = false
	var dmg := int(round(float(monster_max_hp) * (0.30 + float(hero_stats["ult_bonus"]) * 0.01)))
	dmg = min(dmg, monster_hp)
	monster_hp = max(0, monster_hp - dmg)
	GameState.record_ult()
	AudioManager.play_sfx("impact_crit")
	_fx.damage(_monster_sprite.position + Vector2(0, -120), "-%d" % dmg, Color(1, 0.86, 0.42), true)
	_fx.burst(_monster_sprite.position, hero_meta["accent2"], 48, 620.0, 1.5)
	_fx.ring(_monster_sprite.position, hero_meta["accent2"], 260.0, 0.6, 12.0)
	_shake(16.0, 0.35)
	_update_hud()
	await get_tree().create_timer(0.35).timeout
	if monster_hp <= 0:
		await _monster_defeat()
		_finish(true)
		return
	busy = false


func _on_ult_impact(strength: float) -> void:
	var accent: Color = hero_meta["accent2"]
	_shake(14.0 * strength, 0.32)
	AudioManager.play_sfx("ult_boom" if strength >= 0.99 else "whoosh")
	var c := Vector2(size.x * 0.56, size.y * 0.46)
	_fx.burst(c, accent, 54, 760.0, 1.7)
	_fx.ring(c, accent, 560.0, 0.7, 18.0)
	_flash_screen(Color(1, 1, 1), 0.45 * strength, 0.3)


func _shake(strength: float, dur: float) -> void:
	_shake_strength = strength
	_shake_time = dur
	_shake_total = dur


func _flash_screen(color: Color, alpha: float, dur: float) -> void:
	_flash_rect.color = Color(color.r, color.g, color.b, alpha)
	var tw := create_tween()
	tw.tween_property(_flash_rect, "color:a", 0.0, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _update_hud() -> void:
	if _monster_hp_bar == null:
		return
	_monster_hp_bar.max_value = monster_max_hp
	_monster_hp_bar.value = monster_hp
	_hero_hp_bar.max_value = hero_max_hp
	_hero_hp_bar.value = hero_hp
	_hero_status.text = "%s  Lv.%d   生命 %d/%d" % [hero_meta["short"], hero_stats["level"], hero_hp, hero_max_hp]
	_combo_label.text = "连击 ×%d" % combo
	_combo_label.label_settings.font_color = UIKit.GOLD if combo >= 2 else Color(0.72, 0.78, 0.88)
	if combo >= 2:
		_combo_label.pivot_offset = _combo_label.size * 0.5
		var tw := create_tween()
		tw.tween_property(_combo_label, "scale", Vector2(1.22, 1.22), 0.08)
		tw.tween_property(_combo_label, "scale", Vector2.ONE, 0.16)
	_ult_btn.text = "奥义\n就绪！" if ult_gauge >= 100.0 else "奥义\n%d%%" % int(ult_gauge)
	_ult_btn.disabled = ult_gauge < 100.0 or finished
	_update_ult_style()


func _update_ult_style() -> void:
	if _ult_btn == null:
		return
	var ready := ult_gauge >= 100.0
	if ready:
		_ult_btn.add_theme_stylebox_override("normal", UIKit.sb(Color(1.0, 0.82, 0.30, 0.96), 16, Color(1, 0.95, 0.7), 2, 6))
		_ult_btn.add_theme_stylebox_override("hover", UIKit.sb(Color(1.0, 0.90, 0.50, 1.0), 16, Color(1, 1, 0.85), 2, 6))
		_ult_btn.add_theme_stylebox_override("pressed", UIKit.sb(Color(0.95, 0.72, 0.2, 1.0), 16, Color(1, 0.95, 0.7), 2, 6))
		_ult_btn.add_theme_stylebox_override("disabled", UIKit.sb(Color(1.0, 0.82, 0.30, 0.96), 16, Color(1, 0.95, 0.7), 2, 6))
		_ult_btn.add_theme_color_override("font_color", Color(0.08, 0.06, 0.02))
		_ult_btn.add_theme_color_override("font_hover_color", Color(0.08, 0.06, 0.02))
		_ult_btn.add_theme_color_override("font_pressed_color", Color(0.08, 0.06, 0.02))
		_ult_btn.add_theme_color_override("font_disabled_color", Color(0.08, 0.06, 0.02))
	else:
		_ult_btn.add_theme_stylebox_override("normal", UIKit.sb(Color(0.08, 0.12, 0.20, 0.85), 16, Color(UIKit.GOLD.r, UIKit.GOLD.g, UIKit.GOLD.b, 0.30), 1, 6))
		_ult_btn.add_theme_stylebox_override("hover", UIKit.sb(Color(0.08, 0.12, 0.20, 0.85), 16, Color(UIKit.GOLD.r, UIKit.GOLD.g, UIKit.GOLD.b, 0.30), 1, 6))
		_ult_btn.add_theme_stylebox_override("pressed", UIKit.sb(Color(0.08, 0.12, 0.20, 0.85), 16, Color(UIKit.GOLD.r, UIKit.GOLD.g, UIKit.GOLD.b, 0.30), 1, 6))
		_ult_btn.add_theme_stylebox_override("disabled", UIKit.sb(Color(0.08, 0.12, 0.20, 0.85), 16, Color(UIKit.GOLD.r, UIKit.GOLD.g, UIKit.GOLD.b, 0.30), 1, 6))
		_ult_btn.add_theme_color_override("font_color", Color(UIKit.GOLD.r, UIKit.GOLD.g, UIKit.GOLD.b, 0.85))
		_ult_btn.add_theme_color_override("font_hover_color", Color(UIKit.GOLD.r, UIKit.GOLD.g, UIKit.GOLD.b, 0.85))
		_ult_btn.add_theme_color_override("font_pressed_color", Color(UIKit.GOLD.r, UIKit.GOLD.g, UIKit.GOLD.b, 0.85))
		_ult_btn.add_theme_color_override("font_disabled_color", Color(UIKit.GOLD.r, UIKit.GOLD.g, UIKit.GOLD.b, 0.55))


func _show_explanation(res: Dictionary) -> void:
	var shell := UIKit.modal_shell(self, "答错了 · 看看解析", 840, 0.66)
	var body: VBoxContainer = shell["body"]
	var ans_text := "正确答案：%s" % str(current_q.get("ans", ""))
	var ans_l := UIKit.label(ans_text, 18, UIKit.GREEN.lightened(0.2), true)
	body.add_child(ans_l)
	var parts: Array = res.get("parts", [])
	if not parts.is_empty():
		var prow := UIKit.hbox(8)
		prow.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.add_child(prow)
		for p in parts:
			var ok_p: bool = p["ok"]
			prow.add_child(UIKit.pill("%s %s" % [p["label"], "正确" if ok_p else "错误"], UIKit.GREEN if ok_p else UIKit.ROSE, 13))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 330)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	var sv := UIKit.vbox(10)
	sv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(sv)
	var exp_text := str(current_q.get("exp", ""))
	if exp_text != "":
		sv.add_child(UIKit.label("解析", 15, UIKit.TEAL))
		sv.add_child(UIKit.label(exp_text, 16, Color(0.88, 0.92, 0.98), true))
	var key_text := str(current_q.get("key", ""))
	if key_text != "":
		sv.add_child(UIKit.label("关键提示", 15, UIKit.GOLD))
		sv.add_child(UIKit.label(key_text, 16, Color(0.95, 0.88, 0.70), true))
	var err_text := str(current_q.get("err", ""))
	if err_text != "":
		sv.add_child(UIKit.label("易错点", 15, UIKit.ROSE))
		sv.add_child(UIKit.label(err_text, 15, Color(0.95, 0.78, 0.82), true))
	var btn := UIKit.button("继续战斗", UIKit.TEAL, true, 18, 48)
	btn.custom_minimum_size = Vector2(220, 48)
	body.add_child(btn)
	btn.pressed.connect(func(): shell["close"].call())
	while is_instance_valid(shell["layer"]) and is_instance_valid(self) and not finished:
		await get_tree().process_frame


func _confirm_exit() -> void:
	if finished:
		return
	var shell := UIKit.modal_shell(self, "退出战斗", 480, 0.7)
	var body: VBoxContainer = shell["body"]
	body.add_child(UIKit.label("确定要放弃本次挑战吗？本局已答对的题目会记入统计，但不会结算关卡星星。", 16, UIKit.MUTED, true))
	var row := UIKit.hbox(12)
	body.add_child(row)
	var stay := UIKit.button("继续战斗", UIKit.TEAL, true, 16, 46)
	stay.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stay.pressed.connect(func(): shell["close"].call())
	row.add_child(stay)
	var leave := UIKit.button("退出", UIKit.ROSE, false, 16, 46)
	leave.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	leave.pressed.connect(func():
		shell["close"].call()
		GameState.save_game()
		navigate.emit("map", {"stage": stage_idx})
	)
	row.add_child(leave)


func handle_back() -> bool:
	if finished:
		navigate.emit("map", {"stage": stage_idx})
	else:
		_confirm_exit()
	return true


func _finish(victory: bool) -> void:
	if finished:
		return
	finished = true
	busy = true
	_run_anim = false
	if victory:
		_play_hero_anim(str(hero_meta.get("win_sheet", "")), int(hero_meta.get("win_frames", 12)), 10.0, true)
		_hero_busy = false
	var total := questions.size()
	var stars := 0
	if victory:
		if correct_count >= 11:
			stars = 3
		elif correct_count >= 9:
			stars = 2
		else:
			stars = 1
	var reward := {}
	if victory:
		reward = GameState.finish_stage(str(stage["id"]), stars, correct_count, total)
		AudioManager.play_sfx("victory")
		AudioManager.play_voice(hero_meta["voice"], "win")
		if stars == 3:
			AudioManager.play_voice("sys", "clear")
	else:
		GameState.save_game()
		AudioManager.play_sfx("wrong")

	_result_layer = CanvasLayer.new()
	_result_layer.layer = 35
	add_child(_result_layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	_result_layer.add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.02, 0.04, 0.78)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var accent := UIKit.GOLD if victory else UIKit.ROSE
	var p := UIKit.panel(Color(0.045, 0.075, 0.135, 0.98), 26, Color(accent.r, accent.g, accent.b, 0.4), 1, 26)
	p.custom_minimum_size = Vector2(660, 0)
	center.add_child(p)
	var v := UIKit.vbox(12)
	p.add_child(v)
	var title_l := UIKit.title("挑战成功！" if victory else "挑战失败", 40, accent.lightened(0.15))
	title_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title_l)
	var sub := UIKit.label("%s · %s · %s" % [stage["world"], _tier_of(str(stage["id"])), stage["title"]], 15, UIKit.MUTED, true)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	# 星星
	var star_row := UIKit.hbox(16)
	star_row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(star_row)
	var star_labels: Array = []
	for i in 3:
		var sl := UIKit.title("★" if i < stars else "☆", 54, UIKit.GOLD if i < stars else Color(0.35, 0.42, 0.52))
		sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sl.custom_minimum_size = Vector2(64, 66)
		sl.modulate.a = 0.25
		sl.scale = Vector2(0.5, 0.5)
		sl.pivot_offset = Vector2(32, 33)
		star_row.add_child(sl)
		star_labels.append(sl)
	# 统计
	var stats_panel := UIKit.panel(Color(0.03, 0.05, 0.09, 0.8), 16, Color(1, 1, 1, 0.06), 1, 14)
	v.add_child(stats_panel)
	var stats_row := UIKit.hbox(10)
	stats_panel.add_child(stats_row)
	stats_row.add_child(_stat_block("答对", "%d/%d" % [correct_count, total], UIKit.TEAL))
	stats_row.add_child(_stat_block("最高连击", "×%d" % best_combo_run, UIKit.GOLD))
	stats_row.add_child(_stat_block("剩余生命", "%d/%d" % [hero_hp, hero_max_hp], UIKit.ROSE))
	if victory:
		var rw := UIKit.label("奖励：金币 +%d   积分 +%d   XP +%d%s" % [
			reward.get("coins", 0), reward.get("points", 0), reward.get("xp", 0),
			"   首次通关额外 +30 金币" if reward.get("first_clear", false) else "",
		], 15, UIKit.TEXT, true)
		rw.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(rw)
		if reward.get("level_up", false):
			var lv_l := UIKit.label("营地等级提升至 Lv.%d！" % reward.get("level", 1), 16, UIKit.GOLD)
			lv_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(lv_l)
	else:
		var hint_l := UIKit.label("生命耗尽或题目用完了。回顾解析，再来一次一定行！", 15, UIKit.MUTED, true)
		hint_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(hint_l)
	# 按钮
	var btns := UIKit.hbox(10)
	v.add_child(btns)
	var map_btn := UIKit.button("返回星图", UIKit.MUTED, false, 16, 48)
	map_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_btn.pressed.connect(func(): navigate.emit("map", {"stage": stage_idx}))
	btns.add_child(map_btn)
	if victory:
		var next_btn := UIKit.button("下一关", UIKit.TEAL, true, 16, 48)
		next_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var has_next := stage_idx + 1 < GameState.stages.size() and GameState.is_stage_unlocked(stage_idx + 1)
		next_btn.disabled = not has_next
		next_btn.pressed.connect(func(): navigate.emit("battle", {"stage": stage_idx + 1}))
		btns.add_child(next_btn)
	var again_btn := UIKit.button("再来一次", UIKit.GOLD, false, 16, 48)
	again_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	again_btn.pressed.connect(func(): navigate.emit("battle", {"stage": stage_idx}))
	btns.add_child(again_btn)

	# 入场动画
	p.modulate.a = 0.0
	p.scale = Vector2(0.9, 0.9)
	var twp := p.create_tween()
	twp.tween_property(p, "modulate:a", 1.0, 0.18)
	twp.parallel().tween_property(p, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# 星星逐颗点亮
	if victory:
		for i in stars:
			var sl: Label = star_labels[i]
			var tws := create_tween()
			tws.tween_interval(0.35 + i * 0.26)
			tws.tween_callback(func():
				AudioManager.play_sfx("star_pop")
				sl.modulate.a = 1.0
				sl.scale = Vector2(1.7, 1.7)
			)
			tws.tween_property(sl, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# 彩带
	if victory:
		var conf := CPUParticles2D.new()
		conf.texture = UIKit.dot_tex(Color(1, 1, 1), 32)
		conf.amount = 70
		conf.lifetime = 2.6
		conf.one_shot = true
		conf.explosiveness = 0.75
		conf.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		conf.emission_rect_extents = Vector2(size.x * 0.45, 10)
		conf.position = Vector2(size.x * 0.5, -10)
		conf.gravity = Vector2(0, 380)
		conf.initial_velocity_min = 80.0
		conf.initial_velocity_max = 320.0
		conf.spread = 50.0
		conf.direction = Vector2(0, 1)
		conf.scale_amount_min = 0.12
		conf.scale_amount_max = 0.32
		conf.color = UIKit.GOLD
		root.add_child(conf)
		conf.emitting = true


func _stat_block(caption: String, value: String, color: Color) -> PanelContainer:
	var p := UIKit.panel(Color(0.055, 0.085, 0.145, 0.9), 14, Color(color.r, color.g, color.b, 0.22), 1, 10)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := UIKit.vbox(2)
	p.add_child(v)
	var c := UIKit.label(caption, 12, UIKit.MUTED)
	c.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(c)
	var val := UIKit.label(value, 22, color)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(val)
	return p


func _process(delta: float) -> void:
	_t += delta
	if _shake_time > 0.0:
		_shake_time -= delta
		var k := clampf(_shake_time / max(0.01, _shake_total), 0.0, 1.0)
		_world_root.position = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _shake_strength * k
	elif _world_root != null:
		_world_root.position = Vector2.ZERO
	if _run_anim and _hero_sprite != null:
		_frame_t += delta
		_hero_sprite.frame = int(_frame_t * 18.0) % max(1, _hero_sprite.hframes)
	elif _hero_sprite != null and _hero_sprite.hframes > 1 and not _hero_busy:
		_hero_anim_t += delta * _hero_anim_fps
		var hf := int(_hero_anim_t)
		if _hero_anim_loop:
			hf = hf % _hero_sprite.hframes
		else:
			hf = mini(hf, _hero_sprite.hframes - 1)
		_hero_sprite.frame = hf
	if _monster_sprite != null and _monster_sprite.hframes > 1:
		_monster_anim_t += delta * _monster_anim_fps
		_monster_sprite.frame = int(_monster_anim_t) % _monster_sprite.hframes
	if _hero_sprite != null and not _hero_busy:
		if _hero_sprite.hframes <= 1:
			_hero_sprite.position.y = _hero_base_pos.y + sin(_t * 2.2) * 5.0
			_hero_sprite.rotation = sin(_t * 1.5) * 0.012
			var hb := 1.0 + 0.022 * sin(_t * 2.8)
			_hero_sprite.scale = Vector2(_hero_base_scale.x * hb, _hero_base_scale.y / hb)
		# 战斗待机「架势循环」：每 2.6 秒换一次重心，有 guard 立绘的角色还会切换姿势
		_stance_t += delta
		if _stance_t > 2.6:
			_stance_t = 0.0
			_cycle_stance()
	if _monster_sprite != null and not _monster_busy:
		if _monster_sprite.hframes <= 1:
			_monster_sprite.position.y = _monster_base_pos.y + sin(_t * 1.7 + 1.0) * 7.0
			_monster_sprite.rotation = sin(_t * 1.1) * 0.01
			var mb := 1.0 + 0.018 * sin(_t * 2.1 + 0.7)
			_monster_sprite.scale = Vector2(_monster_base_scale.x * mb, _monster_base_scale.y / mb)
	if _hero_glow != null:
		_hero_glow.modulate.a = 0.38 + 0.10 * sin(_t * 2.4)
	if _monster_glow != null and not finished:
		_monster_glow.modulate.a = 0.44 + 0.12 * sin(_t * 2.0 + 0.7)
	if _bg != null:
		var sc := 1.03 + 0.012 * sin(_t * 0.5)
		_bg.scale = Vector2(sc, sc)
	if _ult_btn != null and ult_gauge >= 100.0 and not finished:
		_ult_btn.pivot_offset = _ult_btn.size * 0.5
		var s := 1.0 + 0.04 * sin(_t * 5.0)
		_ult_btn.scale = Vector2(s, s)


func _cycle_stance() -> void:
	if _hero_sprite == null or _hero_busy or finished:
		return
	_stance_up = not _stance_up
	var guard_sheet := str(hero_meta.get("guard_sheet", ""))
	var has_guard := guard_sheet != "" and UIKit.tex(guard_sheet) != null
	if has_guard:
		if _stance_up:
			_play_hero_anim(guard_sheet, int(hero_meta.get("guard_frames", 8)), 9.0, true)
		else:
			_hero_idle_anim()
	# 重心转移：横向微移 + 压扁拉伸
	var dx := 9.0 if _stance_up else -9.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_hero_sprite, "position:x", _hero_base_pos.x + dx, 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(_hero_sprite, "rotation", (0.035 if _stance_up else -0.02), 0.18)
	tw.tween_property(_hero_sprite, "scale", Vector2(_hero_base_scale.x * 1.03, _hero_base_scale.y * 0.97), 0.14)
	tw.chain().tween_property(_hero_sprite, "position:x", _hero_base_pos.x, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.chain().parallel().tween_property(_hero_sprite, "rotation", 0.0, 0.55)
	tw.chain().parallel().tween_property(_hero_sprite, "scale", _hero_base_scale, 0.35)
	if has_guard:
		get_tree().create_timer(1.5).timeout.connect(func():
			if is_instance_valid(_hero_sprite) and not _hero_busy and not finished:
				_hero_idle_anim()
				_stance_up = false
		)
