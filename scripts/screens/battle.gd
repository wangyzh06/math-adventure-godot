extends Control
## 数学动作战斗：8 帧火影跑常驻动态站姿、四角色专属多段出招、格挡受击、顿帧倾角、3D 实体按键反馈与奥义演出。

signal navigate(target: String, args: Dictionary)

const KEYPAD := [
	"7", "8", "9", "÷", "/", "退格",
	"4", "5", "6", "×", "(", ")",
	"1", "2", "3", "−", ":", "π",
	"0", ".", "%", "+", "又", "=",
]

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
const ULT_COST := 62.0
var busy := false
var finished := false
var _t := 0.0
var _hero_busy := false
var _monster_busy := false
var _monster_anim_t := 0.0
var _monster_state := "idle"
var _monster_enraged := false
var _monster_skill_idx := 0
var _monster_aura_timer := 0.0
var _ult_playing := false
var _hitstop_time := 0.0
var _trauma := 0.0
var _cam_zoom := 1.0
var _cam_target_zoom := 1.0
var _cam_pan := Vector2.ZERO
var _cam_target_pan := Vector2.ZERO
var _tilt_amount := 0.0

var _world_root: Control
var _bg: TextureRect
var _hero_actor: HeroAnim
var _monster_sprite: Sprite2D
var _monster_shadow: TextureRect
var _hero_shadow: TextureRect
var _hero_glow: TextureRect
var _monster_glow: TextureRect
var _fx: BattleFX
var _bar_top: ColorRect
var _bar_bot: ColorRect
var _ui_root: Control
var _panel: PanelContainer
var _answer_area: VBoxContainer
var _stem_label: RichTextLabel
var _hint_label: Label
var _hint_used := false
var _question_counter: Label
var _combo_label: Label
var _ult_btn: Button
var _ult_preview: PanelContainer
var _ult_preview_img: TextureRect
var _monster_hp_bar: ProgressBar
var _monster_name: Label
var _hero_status: Label
var _hero_hp_bar: ProgressBar
var _stage_title: Label
var _flash_rect: ColorRect
var _choice_buttons: Array = []
var _input_buttons: Array = []
var _keypad_map: Dictionary = {}
var _submit_btn: Button = null
var _clear_btn: Button = null
var _answer_values: Array = []
var _active_input := 0
var _hero_base_pos := Vector2.ZERO
var _hero_actor_size := Vector2(220, 260)
var _monster_base_pos := Vector2.ZERO
var _hero_base_scale := Vector2.ONE
var _monster_base_scale := Vector2.ONE
var _monster_base_tint := Color(1.0, 1.0, 1.0, 1.0)
var _last_user_answer := ""
var _result_layer: CanvasLayer = null


func _ready() -> void:
	stage_idx = clampi(int(args.get("stage", 0)), 0, maxi(0, GameState.stages.size() - 1))
	stage = GameState.stages[stage_idx]
	questions = stage["questions"]
	hero_key = GameState.hero_key
	hero_meta = GameData.hero(hero_key)
	hero_stats = GameState.hero_stats(hero_key)
	if bool(args.get("rush", false)):
		monster_key = GameData.monster_key_for_rush(int(args.get("rush_step", stage_idx)))
	else:
		monster_key = GameData.monster_key_for_stage(str(stage["id"]), str(stage["world"]))
	monster_meta = GameData.MONSTERS.get(monster_key, GameData.MONSTERS["fox"])
	_monster_base_tint = monster_meta.get("tint", Color(1.0, 1.0, 1.0, 1.0))
	var hp_mult: float = float(monster_meta.get("hp_mult", 1.0))
	monster_max_hp = int(round(float(300 + stage_idx * 8) * hp_mult))
	monster_hp = monster_max_hp
	hero_max_hp = int(hero_stats["max_hp"])
	hero_hp = hero_max_hp
	# 遭遇即自动解锁该怪物图鉴档案
	GameState.unlock_monster_codex(monster_key)
	# 跨关继承：把上一关/上一场留下的奥义能量带进来
	ult_gauge = ULT_COST if GameState.debug_full_ult else clampf(GameState.ult_charge, 0.0, 1.0) * ULT_COST
	_build()
	AudioManager.play_bgm("battle")
	AudioManager.play_voice(hero_meta["voice"], "select")
	resized.connect(_layout_characters)
	call_deferred("_layout_characters")
	_next_question()
	call_deferred("_play_intro")


func _hero_center() -> Vector2:
	return _hero_actor.position + _hero_actor.size * 0.5


func _hero_home_pos() -> Vector2:
	return _hero_base_pos - _hero_actor_size * 0.5


func _set_letterbox(show_bars: bool, dur: float = 0.24) -> void:
	## 已按需求去掉上下黑边：保留函数签名供调用点使用，不再绘制任何黑条。
	if _bar_top != null:
		_bar_top.visible = false
	if _bar_bot != null:
		_bar_bot.visible = false


func _cam_focus(zoom: float, pan: Vector2) -> void:
	_cam_target_zoom = zoom
	_cam_target_pan = pan


func _play_intro() -> void:
	await get_tree().process_frame
	if finished or not is_instance_valid(self):
		return
	busy = true
	_hero_busy = true
	_monster_busy = true
	_set_letterbox(true, 0.20)
	_cam_focus(1.06, Vector2(-16, 12))
	_hero_actor.play_state("dash", true)
	_hero_actor.position = Vector2(-_hero_actor_size.x * 1.15, _hero_home_pos().y)
	_monster_sprite.modulate = Color(1, 1, 1, 0)
	_monster_glow.modulate.a = 0.0
	var mglow: Color = monster_meta["glow"]
	if monster_key == "fox":
		_monster_sprite.position = _monster_base_pos + Vector2(90, -18)
		_monster_sprite.scale = _monster_base_scale * 0.72
		_monster_sprite.rotation = -0.10
		_fx.portal(_monster_base_pos, mglow, 128.0, 0.56)
		_fx.rune_circle(_monster_base_pos, mglow, 118.0, 0.54)
	elif monster_key == "golem":
		_monster_sprite.position = _monster_base_pos + Vector2(0, -240)
		_monster_sprite.scale = _monster_base_scale * 1.10
		_monster_sprite.rotation = 0.0
	else:
		_monster_sprite.position = _monster_base_pos + Vector2(260, -160)
		_monster_sprite.scale = _monster_base_scale * 1.08
		_monster_sprite.rotation = 0.22
	AudioManager.play_sfx("whoosh", 1.0, 1.0)
	_fx.speedlines(Vector2(size.x * 0.5, size.y * 0.25), hero_meta["accent2"], 0.45, 22)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_hero_actor, "position", _hero_home_pos(), 0.50).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(_monster_sprite, "modulate:a", 1.0, 0.34).set_delay(0.14)
	if monster_key == "golem":
		tw.tween_property(_monster_sprite, "position", _monster_base_pos, 0.38).set_delay(0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	else:
		tw.tween_property(_monster_sprite, "position", _monster_base_pos, 0.46).set_delay(0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_monster_sprite, "scale", _monster_base_scale, 0.42).set_delay(0.18)
	tw.tween_property(_monster_sprite, "rotation", 0.0, 0.46).set_delay(0.16)
	tw.tween_property(_monster_glow, "modulate:a", 0.56, 0.44).set_delay(0.26)
	await tw.finished
	if finished or not is_instance_valid(self):
		return
	if monster_key == "golem":
		_fx.dust(_monster_base_pos + Vector2(0, 76), mglow, 22)
		_fx.ring(_monster_base_pos + Vector2(0, 46), mglow, 250.0, 0.48, 12.0)
		_fx.shards(_monster_base_pos + Vector2(0, 36), mglow, 16, 480.0, 1.0)
		_shake(0.75)
	elif monster_key == "dragon":
		_fx.impact_frame(Vector2(0.74, 0.28), mglow, 0.14)
		_fx.ring(_monster_base_pos, mglow, 260.0, 0.52, 12.0)
		_fx.speedlines(_monster_base_pos, mglow, 0.35, 22)
		_shake(0.68)
	else:
		_fx.fx_impact_anim(_monster_base_pos + Vector2(0, 20), mglow, 240.0, 0.32)
		_fx.ring(_monster_base_pos, mglow, 210.0, 0.42, 9.0)
		_shake(0.50)
	_hero_actor.play_state("callout", false)
	_hero_actor.position = _hero_home_pos()
	_fx.dust(_hero_base_pos + Vector2(-20, _hero_actor_size.y * 0.36), hero_meta["accent2"], 12)
	_fx.cutin_banner(hero_key, "战斗开始！", 0.54)
	AudioManager.play_sfx("lock_on", 1.08, 0.5)
	await get_tree().create_timer(0.46).timeout
	if finished or not is_instance_valid(self):
		return
	_hero_actor.play_state("run", true)
	_hero_busy = false
	_monster_busy = false
	_monster_state = "idle"
	_monster_sprite.scale = _monster_base_scale
	_cam_focus(1.0, Vector2.ZERO)
	_set_letterbox(false, 0.28)
	busy = false


func _build() -> void:
	_world_root = Control.new()
	add_child(_world_root)
	_world_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_world_root.clip_contents = true
	_world_root.resized.connect(func():
		if is_instance_valid(_world_root):
			_world_root.pivot_offset = _world_root.size * 0.5
	)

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
	var gbot := UIKit.gradient(Color(0.015, 0.025, 0.05, 0.0), Color(0.015, 0.025, 0.05, 0.58), true)
	_world_root.add_child(gbot)
	gbot.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# 氛围粒子
	var amb := CPUParticles2D.new()
	amb.texture = UIKit.dot_tex(Color(1, 1, 1))
	amb.material = UIKit.add_material()
	amb.position = Vector2(640, 260)
	amb.amount = 28
	amb.lifetime = 6.5
	amb.preprocess = 6.5
	amb.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	amb.emission_rect_extents = Vector2(680, 220)
	amb.gravity = Vector2(0, -18)
	amb.initial_velocity_min = 6.0
	amb.initial_velocity_max = 26.0
	amb.spread = 45.0
	amb.direction = Vector2(0, -1)
	amb.scale_amount_min = 0.05
	amb.scale_amount_max = 0.16
	var mglow: Color = monster_meta["glow"]
	amb.color = Color(mglow.r, mglow.g, mglow.b, 0.55)
	_world_root.add_child(amb)

	# 角色与怪物光晕
	_monster_glow = TextureRect.new()
	_monster_glow.texture = UIKit.dot_tex(mglow)
	_monster_glow.material = UIKit.add_material()
	_monster_glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_monster_glow.stretch_mode = TextureRect.STRETCH_SCALE
	_monster_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_monster_glow.modulate = Color(1, 1, 1, 0.52)
	_world_root.add_child(_monster_glow)

	_monster_shadow = TextureRect.new()
	_monster_shadow.texture = UIKit.dot_tex(Color(0.0, 0.0, 0.0, 0.72))
	_monster_shadow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_monster_shadow.stretch_mode = TextureRect.STRETCH_SCALE
	_monster_shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_world_root.add_child(_monster_shadow)

	_hero_shadow = TextureRect.new()
	_hero_shadow.texture = UIKit.dot_tex(Color(0.0, 0.0, 0.0, 0.68))
	_hero_shadow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hero_shadow.stretch_mode = TextureRect.STRETCH_SCALE
	_hero_shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_world_root.add_child(_hero_shadow)

	_hero_glow = TextureRect.new()
	_hero_glow.texture = UIKit.dot_tex(hero_meta["accent"])
	_hero_glow.material = UIKit.add_material()
	_hero_glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hero_glow.stretch_mode = TextureRect.STRETCH_SCALE
	_hero_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hero_glow.modulate = Color(1, 1, 1, 0.44)
	_world_root.add_child(_hero_glow)

	# 主角：多状态 8 帧火影跑动画控件
	_hero_actor = HeroAnim.new()
	_hero_actor.setup_hero(hero_key, "run", false)
	_hero_actor.set_scripted_mode(true)
	_hero_actor.aura_strength = 1.15
	_world_root.add_child(_hero_actor)

	# 首领 / 关卡怪物
	_monster_sprite = Sprite2D.new()
	var msheet: String = str(monster_meta.get("idle_sheet", ""))
	if msheet != "" and UIKit.tex(msheet) != null:
		_monster_sprite.texture = UIKit.tex(msheet)
		_monster_sprite.hframes = maxi(1, int(monster_meta.get("idle_frames", 10)))
	else:
		_monster_sprite.texture = UIKit.tex(str(monster_meta.get("asset", "mon_fox.png")))
		_monster_sprite.hframes = 1
	_monster_sprite.modulate = _monster_base_tint
	_monster_sprite.centered = true
	_world_root.add_child(_monster_sprite)

	_fx = BattleFX.new()
	_world_root.add_child(_fx)

	# 闪白层 + 影院黑边
	var fx_layer := CanvasLayer.new()
	fx_layer.layer = 25
	add_child(fx_layer)
	_bar_top = ColorRect.new()
	_bar_top.color = Color(0.0, 0.0, 0.0, 0.0)
	_bar_top.visible = false
	_bar_top.position = Vector2(0, -80)
	_bar_top.size = Vector2(1280, 60)
	_bar_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx_layer.add_child(_bar_top)
	_bar_bot = ColorRect.new()
	_bar_bot.color = Color(0.0, 0.0, 0.0, 0.0)
	_bar_bot.visible = false
	_bar_bot.position = Vector2(0, 800)
	_bar_bot.size = Vector2(1280, 60)
	_bar_bot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx_layer.add_child(_bar_bot)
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
	top.offset_left = 20
	top.offset_right = -20
	top.offset_top = 12
	top.offset_bottom = 110
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var exit_btn := UIKit.button("‹ 退出", UIKit.MUTED, false, 15, 48)
	exit_btn.custom_minimum_size = Vector2(108, 48)
	exit_btn.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	exit_btn.pressed.connect(_confirm_exit)
	top.add_child(exit_btn)

	var title_col := UIKit.vbox(0)
	title_col.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var world_l := UIKit.label("%s · %s" % [stage["world"], _tier_of(str(stage["id"]))], 14, GameData.world_color(str(stage["world"])).lightened(0.28))
	title_col.add_child(world_l)
	_stage_title = UIKit.label(str(stage["title"]), 19, UIKit.TEXT)
	title_col.add_child(_stage_title)
	if GameState.debug_battle_assist:
		var dbg_row := UIKit.hbox(6)
		title_col.add_child(dbg_row)
		var dbg_ans := UIKit.button("秒答", UIKit.GOLD, false, 12, 28)
		dbg_ans.custom_minimum_size = Vector2(64, 28)
		dbg_ans.pressed.connect(func():
			if not busy and not finished:
				busy = true
				_handle_result({"ok": true, "bonus_crit": false})
		)
		dbg_row.add_child(dbg_ans)
		var dbg_win := UIKit.button("秒过", UIKit.TEAL, false, 12, 28)
		dbg_win.custom_minimum_size = Vector2(64, 28)
		dbg_win.pressed.connect(func():
			if not finished:
				correct_count = maxi(correct_count, questions.size())
				monster_hp = 0
				_update_hud()
				_finish(true)
		)
		dbg_row.add_child(dbg_win)
	top.add_child(title_col)

	var spacer1 := Control.new()
	spacer1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer1.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(spacer1)

	# 首领血条
	var mon_panel := UIKit.panel(Color(0.03, 0.05, 0.09, 0.78), 18, Color(mglow.r, mglow.g, mglow.b, 0.42), 1, 0)
	var mps: StyleBox = mon_panel.get_theme_stylebox("panel").duplicate()
	mps.content_margin_left = 16
	mps.content_margin_right = 16
	mps.content_margin_top = 8
	mps.content_margin_bottom = 8
	mon_panel.add_theme_stylebox_override("panel", mps)
	mon_panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	mon_panel.custom_minimum_size = Vector2(440, 0)
	top.add_child(mon_panel)
	var mv := UIKit.vbox(4)
	mon_panel.add_child(mv)
	var mrow := UIKit.hbox(8)
	mv.add_child(mrow)
	_monster_name = UIKit.label(str(monster_meta["name"]), 17, Color(0.96, 0.97, 1.0))
	_monster_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mrow.add_child(_monster_name)
	mrow.add_child(UIKit.label(str(monster_meta["title"]), 12, mglow.lightened(0.28)))
	_monster_hp_bar = UIKit.progress(monster_hp, monster_max_hp, mglow, 16, true)
	mv.add_child(_monster_hp_bar)

	# 连击 + 奥义
	var right_col := UIKit.vbox(6)
	right_col.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	right_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(right_col)
	var combo_panel := UIKit.panel(Color(0.03, 0.05, 0.09, 0.78), 14, Color(UIKit.GOLD.r, UIKit.GOLD.g, UIKit.GOLD.b, 0.35), 1, 0)
	var cps: StyleBox = combo_panel.get_theme_stylebox("panel").duplicate()
	cps.content_margin_left = 14
	cps.content_margin_right = 14
	cps.content_margin_top = 4
	cps.content_margin_bottom = 4
	combo_panel.add_theme_stylebox_override("panel", cps)
	right_col.add_child(combo_panel)
	_combo_label = UIKit.label("连击 ×0", 18, UIKit.GOLD)
	_combo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	combo_panel.add_child(_combo_label)
	# 奥义预览：角色奥义立绘，充满后点亮
	_ult_preview = PanelContainer.new()
	_ult_preview.custom_minimum_size = Vector2(142, 66)
	_ult_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ult_preview.clip_contents = true
	_ult_preview.add_theme_stylebox_override("panel",
		UIKit.sb(Color(0.03, 0.05, 0.09, 0.82), 14,
			Color(hero_meta["accent2"].r, hero_meta["accent2"].g, hero_meta["accent2"].b, 0.45), 1, 3))
	right_col.add_child(_ult_preview)
	var ult_tex := UIKit.tex(str(hero_meta.get("ult_img", "")))
	_ult_preview_img = TextureRect.new()
	_ult_preview_img.texture = ult_tex
	_ult_preview_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_ult_preview_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_ult_preview_img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ult_preview_img.modulate = Color(1, 1, 1, 0.45)
	_ult_preview.add_child(_ult_preview_img)
	_ult_btn = Button.new()
	_ult_btn.text = "奥义 0%"
	_ult_btn.focus_mode = Control.FOCUS_NONE
	_ult_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_ult_btn.custom_minimum_size = Vector2(142, 58)
	_ult_btn.add_theme_font_override("font", UIKit.font())
	_ult_btn.add_theme_font_size_override("font_size", UIKit.fs(15))
	UIKit.tap_feedback(_ult_btn, UIKit.GOLD, true)
	_ult_btn.pressed.connect(_on_ult_pressed)
	right_col.add_child(_ult_btn)
	_update_ult_style()

	# ---------- 题目面板（实心半透明墨玉圆角卡，避免拉伸云纹黑边，清晰护眼） ----------
	_panel = PanelContainer.new()
	var psb := UIKit.sb(Color(0.036, 0.076, 0.080, 0.92), 22, Color(0.40, 0.90, 0.78, 0.34), 1, 14)
	psb.shadow_color = Color(0.0, 0.0, 0.0, 0.42)
	psb.shadow_size = 14
	psb.shadow_offset = Vector2(0, 6)
	_panel.add_theme_stylebox_override("panel", psb)
	_ui_root.add_child(_panel)
	_panel.anchor_left = 0.0
	_panel.anchor_right = 1.0
	_panel.anchor_top = 0.435
	_panel.anchor_bottom = 1.0
	_panel.offset_left = 16
	_panel.offset_right = -16
	_panel.offset_top = 0
	_panel.offset_bottom = -12
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var body := UIKit.hbox(18)
	_panel.add_child(body)

	var left := UIKit.vbox(6)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 0.96
	body.add_child(left)
	var qhead := UIKit.hbox(10)
	left.add_child(qhead)
	_hero_status = UIKit.label("", 15, hero_meta["accent2"].lightened(0.12))
	qhead.add_child(_hero_status)
	_hero_hp_bar = UIKit.progress(hero_hp, hero_max_hp, UIKit.ROSE, 12)
	_hero_hp_bar.custom_minimum_size = Vector2(92, 12)
	_hero_hp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	qhead.add_child(_hero_hp_bar)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	qhead.add_child(sp)
	_question_counter = UIKit.label("第 1/12 题", 14, UIKit.MUTED)
	qhead.add_child(_question_counter)
	var hint_btn := UIKit.button("提示", UIKit.GOLD, false, 14, 42)
	hint_btn.custom_minimum_size = Vector2(88, 42)
	hint_btn.pressed.connect(_on_hint)
	qhead.add_child(hint_btn)

	_stem_label = UIKit.rich("", 19, UIKit.TEXT)
	_stem_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stem_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stem_label.custom_minimum_size = Vector2(0, 140)
	left.add_child(_stem_label)
	_hint_label = UIKit.label("", 14, UIKit.GOLD, true)
	_hint_label.visible = false
	left.add_child(_hint_label)

	_answer_area = UIKit.vbox(6)
	_answer_area.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_answer_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_answer_area.custom_minimum_size = Vector2(598, 0)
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
	if _hero_actor == null or size.x < 10.0:
		return
	var sz := size
	_hero_base_pos = Vector2(sz.x * 0.24, sz.y * 0.258)
	_monster_base_pos = Vector2(sz.x * 0.76, sz.y * 0.250)
	var hh := sz.y * 0.40 * float(hero_meta["battle_scale"])
	var mh := sz.y * 0.40 * float(monster_meta.get("scale_mult", 1.0))
	_hero_actor_size = Vector2(hh * 1.15, hh * 1.08)
	_hero_actor.size = _hero_actor_size
	if not _hero_busy:
		_hero_actor.position = _hero_home_pos()
	if not _monster_busy:
		_monster_sprite.position = _monster_base_pos
	if _monster_sprite.texture != null:
		var frame_h: float = maxf(1.0, float(_monster_sprite.texture.get_height()))
		var frame_w: float = maxf(1.0, float(_monster_sprite.texture.get_width()) / float(maxi(1, _monster_sprite.hframes)))
		var fit_s: float = minf(mh / frame_h, (sz.x * 0.30) / frame_w)
		_monster_base_scale = Vector2.ONE * fit_s
		_monster_sprite.scale = _monster_base_scale
	_monster_shadow.size = Vector2(mh * 0.88, mh * 0.16)
	_monster_shadow.position = _monster_base_pos + Vector2(-_monster_shadow.size.x * 0.5, mh * 0.39)
	if _hero_shadow != null:
		_hero_shadow.size = Vector2(hh * 0.74, hh * 0.14)
		_hero_shadow.position = _hero_base_pos + Vector2(-_hero_shadow.size.x * 0.5, hh * 0.41)
	_hero_glow.size = Vector2(hh * 1.40, hh * 1.30)
	_hero_glow.position = _hero_base_pos - _hero_glow.size * 0.5
	_monster_glow.size = Vector2(mh * 1.46, mh * 1.46)
	_monster_glow.position = _monster_base_pos - _monster_glow.size * 0.5
	_bg.pivot_offset = sz * 0.5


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
	_keypad_map.clear()
	_submit_btn = null
	_clear_btn = null
	_question_counter.text = "第 %d/%d 题" % [q_idx + 1, questions.size()]
	_stem_label.text = str(current_q.get("stem", ""))
	_build_answer_area()
	_update_hud()


func _input_count() -> int:
	var judge: Dictionary = current_q.get("judge", {})
	var targets: Array = judge.get("targets", [])
	return maxi(1, targets.size())


func _input_format_tip() -> String:
	## 按判分目标推断本题要求的作答形式，避免学生不知道「填数还是写算式」。
	if str(current_q.get("input_format", "")) == "time":
		return "本题要求：填写到达时刻，格式如 11:30"
	var judge: Dictionary = current_q.get("judge", {})
	var targets: Array = judge.get("targets", [])
	var has_ratio := false
	var has_pct := false
	var has_frac := false
	for t in targets:
		var s := str(t)
		if s.contains(":"):
			has_ratio = true
		if s.contains("%"):
			has_pct = true
		if s.contains("/"):
			has_frac = true
	var n := targets.size()
	var parts: Array = []
	if has_ratio:
		parts.append("最简整数比（如 8:12:15）")
	if has_frac:
		parts.append("分数（如 3/8）")
	if has_pct:
		parts.append("百分数（如 25%）")
	if not parts.is_empty():
		var head := "本题要求：" if n <= 1 else "本题共 %d 空，依次填写 " % n
		return head + " / ".join(parts)
	if n >= 2:
		return "本题共 %d 空：请按每空标注分别填写数字结果，也可以写算式" % n
	return "本题要求：填写数字结果（也可以直接写算式，如 40×1.25）"


func _is_choice() -> bool:
	return str(current_q.get("judge", {}).get("mode", "")) == "choice" and not current_q.get("opts", []).is_empty()


func _build_answer_area() -> void:
	for c in _answer_area.get_children():
		c.queue_free()
	_choice_buttons.clear()
	_input_buttons.clear()
	_keypad_map.clear()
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
			b.custom_minimum_size = Vector2(0, 108)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.size_flags_vertical = Control.SIZE_EXPAND_FILL
			b.add_theme_font_override("font", UIKit.font())
			b.add_theme_font_size_override("font_size", UIKit.fs(14))
			b.add_theme_stylebox_override("normal", UIKit.key_sb(Color(0.062, 0.128, 0.128, 0.96), 14, Color(0.40, 0.90, 0.78, 0.34), 1, 4, 8, 10, 4, Color(0, 0, 0, 0.42)))
			b.add_theme_stylebox_override("hover", UIKit.key_sb(Color(0.088, 0.192, 0.188, 0.98), 14, Color(0.40, 0.94, 0.82, 0.88), 2, 4, 8, 10, 6, Color(0.40, 0.90, 0.78, 0.30)))
			b.add_theme_stylebox_override("pressed", UIKit.key_sb(Color(0.115, 0.255, 0.248, 1.0), 14, Color(1, 1, 1, 0.92), 2, 1, 11, 7, 2, Color(0, 0, 0, 0.26)))
			b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
			b.add_theme_color_override("font_color", Color(0.93, 0.97, 0.96))
			b.add_theme_color_override("font_hover_color", Color(1, 1, 1))
			b.add_theme_color_override("font_pressed_color", Color(1, 1, 1))
			b.add_theme_color_override("font_disabled_color", Color(0.95, 0.97, 1.0))
			UIKit.tap_feedback(b, UIKit.TEAL, true)
			b.pressed.connect(func(): _on_choice(i))
			grid.add_child(b)
			_choice_buttons.append(b)
	else:
		# 填空 / 多问题：明确标注本题要求的作答形式（数字 / 算式 / 比 / 百分数 / 分数 / 时刻）
		var tip := _input_format_tip()
		if tip != "":
			var tip_l := UIKit.label(tip, 14, Color(1.0, 0.86, 0.52))
			tip_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_answer_area.add_child(tip_l)
		var labels: Array = current_q.get("input_labels", [])
		var n_in := _input_count()
		var in_row := UIKit.hbox(6)
		_answer_area.add_child(in_row)
		for i in n_in:
			var col := UIKit.vbox(2)
			col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			in_row.add_child(col)
			if i < labels.size() and str(labels[i]) != "":
				var tag := UIKit.label(str(labels[i]), 11, UIKit.MUTED)
				tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				tag.clip_text = true
				col.add_child(tag)
			var b := Button.new()
			b.focus_mode = Control.FOCUS_NONE
			b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			b.custom_minimum_size = Vector2(0, 50 if i < labels.size() else 56)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.add_theme_font_override("font", UIKit.font())
			b.add_theme_font_size_override("font_size", UIKit.fs(15 if n_in >= 4 else (17 if n_in == 3 else 20)))
			b.clip_text = true
			UIKit.tap_feedback(b, hero_meta["accent2"], true)
			b.pressed.connect(func():
				if not busy:
					_active_input = i
					_refresh_inputs()
			)
			col.add_child(b)
			_input_buttons.append(b)
		var pad := GridContainer.new()
		pad.columns = 6
		pad.add_theme_constant_override("h_separation", 6)
		pad.add_theme_constant_override("v_separation", 6)
		pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_answer_area.add_child(pad)
		for k in KEYPAD:
			var kb := UIKit.key_button(k, hero_meta["accent2"], 19 if k != "退格" else 15, 46)
			if k == "退格":
				kb.pressed.connect(func(): _on_key("⌫"))
				_keypad_map["⌫"] = kb
			else:
				kb.pressed.connect(func(): _on_key(k))
				_keypad_map[k] = kb
			pad.add_child(kb)
		var bottom := UIKit.hbox(10)
		_answer_area.add_child(bottom)
		var clear_btn := UIKit.button("清空", UIKit.ROSE, false, 16, 50)
		clear_btn.custom_minimum_size = Vector2(118, 50)
		clear_btn.pressed.connect(func():
			if not busy and _active_input < _answer_values.size():
				_answer_values[_active_input] = ""
				_refresh_inputs()
				if _active_input < _input_buttons.size():
					UIKit.pop(_input_buttons[_active_input], 0.94)
		)
		bottom.add_child(clear_btn)
		_clear_btn = clear_btn
		var sp2 := Control.new()
		sp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bottom.add_child(sp2)
		var ok_btn := UIKit.button("确认作答", UIKit.TEAL, true, 18, 50)
		ok_btn.custom_minimum_size = Vector2(210, 50)
		ok_btn.pressed.connect(_on_submit)
		bottom.add_child(ok_btn)
		_submit_btn = ok_btn
	_refresh_inputs()


func _refresh_inputs() -> void:
	for i in _input_buttons.size():
		var b: Button = _input_buttons[i]
		var v := str(_answer_values[i]) if i < _answer_values.size() else ""
		b.text = v if v != "" else "（%d）" % (i + 1)
		var active := i == _active_input
		var accent: Color = hero_meta["accent2"]
		b.add_theme_stylebox_override("normal", UIKit.sb(Color(0.085, 0.125, 0.205, 0.96) if not active else Color(accent.r, accent.g, accent.b, 0.18), 14, Color(accent.r, accent.g, accent.b, 0.95) if active else Color(1, 1, 1, 0.12), 2 if active else 1, 8))
		b.add_theme_stylebox_override("hover", UIKit.sb(Color(accent.r, accent.g, accent.b, 0.18), 14, Color(accent.r, accent.g, accent.b, 0.85), 2, 8))
		b.add_theme_stylebox_override("pressed", UIKit.sb(Color(accent.r, accent.g, accent.b, 0.28), 14, accent, 2, 8))
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		b.add_theme_color_override("font_color", Color(1, 1, 1) if v != "" else Color(0.62, 0.70, 0.82))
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
	if _active_input < _input_buttons.size():
		var slot_btn: Button = _input_buttons[_active_input]
		UIKit.pop(slot_btn, 1.07 if key != "⌫" else 0.95)


func _unhandled_key_input(event: InputEvent) -> void:
	if busy or finished or _is_choice():
		return
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var k: InputEventKey = event
	var ch := ""
	if k.keycode == KEY_BACKSPACE:
		ch = "⌫"
	elif k.keycode == KEY_ENTER or k.keycode == KEY_KP_ENTER:
		if _submit_btn != null:
			UIKit.pulse_button(_submit_btn, UIKit.TEAL)
		_on_submit()
		return
	elif k.keycode == KEY_TAB and _input_buttons.size() > 1:
		_active_input = (_active_input + 1) % _input_buttons.size()
		_refresh_inputs()
		return
	elif k.unicode > 0:
		var u := char(k.unicode)
		match u:
			"0", "1", "2", "3", "4", "5", "6", "7", "8", "9", ".", "%", ":", "(", ")", "+", "/", "=":
				ch = u
			"-":
				ch = "−"
			"*":
				ch = "×"
			"：":
				ch = ":"
			"％":
				ch = "%"
			"（":
				ch = "("
			"）":
				ch = ")"
	if ch == "":
		if k.keycode >= KEY_0 and k.keycode <= KEY_9:
			ch = str(k.keycode - KEY_0)
		elif k.keycode >= KEY_KP_0 and k.keycode <= KEY_KP_9:
			ch = str(k.keycode - KEY_KP_0)
		elif k.keycode == KEY_PERIOD or k.keycode == KEY_KP_PERIOD:
			ch = "."
		elif k.keycode == KEY_PLUS or k.keycode == KEY_KP_ADD:
			ch = "+"
		elif k.keycode == KEY_MINUS or k.keycode == KEY_KP_SUBTRACT:
			ch = "−"
		elif k.keycode == KEY_ASTERISK or k.keycode == KEY_KP_MULTIPLY:
			ch = "×"
		elif k.keycode == KEY_SLASH or k.keycode == KEY_KP_DIVIDE:
			ch = "/"
	if ch != "":
		if _keypad_map.has(ch):
			UIKit.pulse_button(_keypad_map[ch], hero_meta["accent2"], ch if ch != "⌫" else "退格")
		_on_key(ch)


func _on_hint() -> void:
	if finished:
		return
	var hints: Array = current_q.get("hints", [])
	if hints.is_empty():
		hints = [str(current_q.get("key", "仔细读题，先找单位 1 或数量关系。"))]
	var idx := 1 if _hint_used else 0
	_hint_used = true
	_hint_label.text = "提示：%s" % str(hints[mini(idx, hints.size() - 1)])
	_hint_label.visible = true
	UIKit.pop(_hint_label, 1.04)


func _on_choice(index: int) -> void:
	if busy or finished or not _is_choice():
		return
	busy = true
	var letter := char(65 + index)
	_last_user_answer = letter
	var res := MathJudge.eval_choice(letter, current_q)
	var target := str(current_q.get("judge", {}).get("ans", "")).strip_edges().to_upper()
	for i in _choice_buttons.size():
		var b: Button = _choice_buttons[i]
		var l := char(65 + i)
		b.disabled = true
		if l == target:
			b.add_theme_stylebox_override("disabled", UIKit.sb(Color(0.10, 0.34, 0.23, 0.98), 14, UIKit.GREEN, 2, 12))
			b.add_theme_color_override("font_disabled_color", Color(0.88, 1.0, 0.92))
		elif i == index:
			b.add_theme_stylebox_override("disabled", UIKit.sb(Color(0.36, 0.10, 0.14, 0.98), 14, UIKit.ROSE, 2, 12))
			b.add_theme_color_override("font_disabled_color", Color(1.0, 0.88, 0.90))
		else:
			b.add_theme_stylebox_override("disabled", UIKit.sb(Color(0.07, 0.10, 0.17, 0.72), 14, Color(1, 1, 1, 0.06), 1, 12))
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
		if not _input_buttons.is_empty():
			UIKit.pop(_input_buttons[_active_input], 1.08)
		return
	busy = true
	var judge: Dictionary = current_q.get("judge", {})
	var targets: Array = judge.get("targets", [])
	var res: Dictionary
	if targets.size() <= 1:
		_last_user_answer = str(_answer_values[0]).strip_edges()
		res = MathJudge.eval_single_question(str(_answer_values[0]), current_q)
	else:
		var joined_parts: PackedStringArray = PackedStringArray()
		for av in _answer_values:
			joined_parts.append(str(av).strip_edges())
		_last_user_answer = "；".join(joined_parts)
		res = MathJudge.eval_parts(_answer_values, current_q)
	_handle_result(res)


func _handle_result(res: Dictionary) -> void:
	var ok: bool = res.get("ok", false)
	if GameState.haptics_enabled:
		Input.vibrate_handheld(20 if ok else 40)
	if ok:
		combo += 1
		if combo > best_combo_run:
			best_combo_run = combo
		correct_count += 1
		var bonus_crit: bool = res.get("bonus_crit", false)
		GameState.record_answer(true, bonus_crit, combo)
		ult_gauge = minf(ULT_COST, ult_gauge + _charge_amount(bonus_crit))
		if GameState.debug_full_ult:
			ult_gauge = ULT_COST
		_store_ult()
		_update_hud()
		AudioManager.play_sfx("correct", 1.0 + minf(0.18, float(combo) * 0.02))
		if bonus_crit:
			_fx.big_text(Vector2(size.x * 0.5, size.y * 0.16), "算式暴击！", UIKit.GOLD, 50)
			AudioManager.play_sfx("lock_on", 1.1)
		elif combo >= 3:
			_fx.big_text(Vector2(size.x * 0.5, size.y * 0.16), "连击 ×%d！" % combo, hero_meta["accent2"], 44)
		await _hero_attack(bonus_crit)
		if finished:
			return
		await get_tree().create_timer(0.28).timeout
		if finished:
			return
		q_idx += 1
		_next_question()
	else:
		combo = 0
		wrong_count += 1
		GameState.record_answer(false, false, 0)
		var q_src: String = "rush" if bool(args.get("rush", false)) else "explore"
		var exp_full: String = str(current_q.get("exp", "")).strip_edges()
		if exp_full == "":
			exp_full = str(current_q.get("key", "")).strip_edges()
		GameState.record_wrong_question({
			"source": q_src,
			"world_name": str(stage.get("world", "数字王国")),
			"question_id": str(current_q.get("id", "")),
			"prompt": str(current_q.get("stem", current_q.get("q", ""))),
			"user_answer": _last_user_answer,
			"correct_answer": str(current_q.get("ans", "")),
			"explain": exp_full,
		})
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


func _spawn_afterimage(tint: Color, lifespan: float = 0.28) -> void:
	if _hero_actor == null or _hero_actor.current_texture() == null:
		return
	var tex := _hero_actor.current_texture()
	var img := TextureRect.new()
	var at := AtlasTexture.new()
	var fw := float(tex.get_width()) / float(maxi(1, _hero_actor.frames))
	var fh := float(tex.get_height())
	at.atlas = tex
	at.region = Rect2(float(_hero_actor.frame) * fw, 0, fw, fh)
	img.texture = at
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	img.position = _hero_actor.position
	img.size = _hero_actor.size
	img.flip_h = _hero_actor.flip_h
	img.modulate = Color(tint.r, tint.g, tint.b, 0.52)
	img.material = UIKit.add_material()
	_world_root.add_child(img)
	_world_root.move_child(img, _hero_actor.get_index())
	var tw := img.create_tween().set_parallel(true)
	tw.tween_property(img, "modulate:a", 0.0, lifespan)
	tw.tween_property(img, "position:x", img.position.x - 42.0, lifespan)
	tw.chain().tween_callback(img.queue_free)


func _hero_attack(bonus_crit: bool) -> void:
	var is_crit := bonus_crit or (randi() % 100) < int(hero_stats["crit"])
	var mult := 1.0 + minf(float(combo), 10.0) * 0.05
	if is_crit:
		mult *= 1.5
	if bonus_crit:
		mult *= 1.25
	var dmg := int(round(float(hero_stats["atk"]) * mult * randf_range(0.92, 1.08)))
	_hero_busy = true
	AudioManager.play_voice(hero_meta["voice"], "skill")
	match hero_key:
		"xiaohei_cat":
			await _attack_xiaohei_cat(dmg, is_crit)
		"wuxian":
			await _attack_wuxian(dmg, is_crit)
		"luye":
			await _attack_luye(dmg, is_crit)
		_:
			await _attack_xiaohei_human(dmg, is_crit)
	if monster_hp <= 0:
		await _monster_defeat()
		_finish(true)
		return
	_hero_actor.flip_h = false
	_hero_actor.position = _hero_home_pos()
	_hero_actor.play_state("run", true)
	_hero_busy = false


func _attack_xiaohei_human(dmg: int, is_crit: bool) -> void:
	var c1: Color = hero_meta["accent"]
	var c2: Color = hero_meta["accent2"]
	var home := _hero_home_pos()
	var mpos := _monster_base_pos
	# ① 结印法阵 + 镜头微推进
	_hero_actor.play_state("seal", false)
	_cam_focus(1.07, Vector2(20, 12))
	_fx.rune_circle(_hero_center(), c2, 98.0, 0.44)
	AudioManager.play_sfx("lock_on", 0.94, -1.0)
	await get_tree().create_timer(0.217).timeout
	if finished or not is_instance_valid(_hero_actor):
		return
	# ② 8 帧火影跑 + 传送门闪逝
	_hero_actor.play_state("dash", true)
	AudioManager.play_sfx("whoosh", 1.08, 0.0)
	var mid_pos := home.lerp(mpos - _hero_actor_size * 0.5, 0.42)
	var tdash := create_tween()
	tdash.tween_property(_hero_actor, "position", mid_pos, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_fx.dust(_hero_base_pos + Vector2(-10, _hero_actor_size.y * 0.34), c2, 8)
	await tdash.finished
	if finished or not is_instance_valid(_hero_actor):
		return
	_fx.portal(_hero_center() + Vector2(20, 0), c2, 82.0, 0.42)
	AudioManager.play_sfx("teleport", 1.02, 0.5)
	_hero_actor.modulate.a = 0.0
	await get_tree().create_timer(0.093).timeout
	if finished or not is_instance_valid(_hero_actor):
		return
	# ③ 敌前传送门破出 + 4 帧连招动画（拳→腾空飞踢→双掌）+ 赛璐珞斩击/爆炸序列帧
	var kick_pos := mpos + Vector2(-size.x * 0.12, -16) - _hero_actor_size * 0.5
	_hero_actor.position = kick_pos
	_hero_actor.modulate.a = 1.0
	_fx.portal(_hero_center(), c1, 86.0, 0.40)
	_hero_actor.set_pose_frame("combo", 1)
	_cam_focus(1.13, Vector2(-52, 18))
	AudioManager.play_sfx("impact", 1.04, 0.5)
	_fx.fx_slash_anim(mpos + Vector2(-24, 0), c2, 240.0, -0.25, 0.24)
	_hit_monster(int(round(dmg * 0.36)), false, true)
	await get_tree().create_timer(0.171).timeout
	if finished or monster_hp <= 0:
		_cam_focus(1.0, Vector2.ZERO)
		return
	_hero_actor.set_pose_frame("combo", 2)
	_hero_actor.position = kick_pos + Vector2(18, -28)
	AudioManager.play_sfx("impact_crit" if is_crit else "impact", 1.0, 1.2)
	_fx.fx_slash_anim(mpos + Vector2(-8, -14), c2, 290.0, -0.68, 0.28)
	_fx.fx_impact_anim(mpos, c1 if not is_crit else UIKit.GOLD, 270.0 if is_crit else 210.0, 0.30)
	_fx.shards(mpos, c2, 16 if is_crit else 10, 540.0, 1.1)
	_hit_monster(int(round(dmg * 0.64)), is_crit)
	_apply_impact_feel(is_crit)
	await get_tree().create_timer(0.248).timeout
	if finished or monster_hp <= 0:
		_cam_focus(1.0, Vector2.ZERO)
		return
	# ④ 双掌收尾 + 领域脉冲
	_hero_actor.set_pose_frame("combo", 3)
	_hero_actor.position = kick_pos + Vector2(12, 0)
	AudioManager.play_sfx("shatter" if is_crit else "metal_ring", 1.05, 0.5)
	_fx.ring(mpos, c2, 230.0, 0.40, 10.0)
	_fx.speedlines(mpos, c2, 0.26, 20)
	if is_crit:
		_hit_monster(int(round(dmg * 0.22)), false, true)
	await get_tree().create_timer(0.279).timeout
	if finished or not is_instance_valid(_hero_actor):
		return
	# ⑤ 传送回位
	_fx.portal(_hero_center(), c2, 72.0, 0.32)
	AudioManager.play_sfx("teleport", 1.16, -1.0)
	_hero_actor.position = home
	_cam_focus(1.0, Vector2.ZERO)
	_fx.portal(_hero_center(), c1, 72.0, 0.32)
	await get_tree().create_timer(0.217).timeout


func _attack_xiaohei_cat(dmg: int, is_crit: bool) -> void:
	var c1: Color = hero_meta["accent"]
	var c2: Color = hero_meta["accent2"]
	var home := _hero_home_pos()
	var mpos := _monster_base_pos
	# ① 炸毛哈气蓄力
	_hero_actor.set_pose_frame("combo", 0)
	_cam_focus(1.08, Vector2(14, 12))
	_fx.ring(_hero_center(), c2, 95.0, 0.28, 6.0)
	AudioManager.play_sfx("pounce", 1.08, 0.0)
	await get_tree().create_timer(0.186).timeout
	if finished or not is_instance_valid(_hero_actor):
		return
	# ② Z 字三连扑击（4 帧连招依次切换）
	var pts := [
		mpos + Vector2(-size.x * 0.14, -72) - _hero_actor_size * 0.5,
		mpos + Vector2(-size.x * 0.05, 16) - _hero_actor_size * 0.5,
		mpos + Vector2(-size.x * 0.10, -24) - _hero_actor_size * 0.5,
	]
	var hit_splits := [0.28, 0.28, 0.44]
	for i in 3:
		_hero_actor.set_pose_frame("combo", mini(i + 1, 3))
		var tw := create_tween()
		tw.tween_property(_hero_actor, "position", pts[i], 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		await tw.finished
		if finished or not is_instance_valid(_hero_actor):
			return
		AudioManager.play_sfx("impact_crit" if (i == 2 and is_crit) else "impact", 0.96 + float(i) * 0.12, 0.5)
		if i == 2:
			_cam_focus(1.14, Vector2(-56, 18))
			_fx.claw_tear(mpos, c1, 200.0, 0.40)
			_fx.fx_impact_anim(mpos, c2, 270.0, 0.30)
			_fx.burst(mpos, c2, 30, 560.0, 1.3)
			_hit_monster(int(round(dmg * hit_splits[i])), is_crit)
			_apply_impact_feel(is_crit)
		else:
			_fx.fx_slash_anim(mpos + Vector2(randf_range(-24, 24), randf_range(-28, 20)), c2 if i == 0 else c1, 220.0, -0.7 + float(i) * 1.4, 0.22)
			_hit_monster(int(round(dmg * hit_splits[i])), false, i == 0)
		if monster_hp <= 0:
			_cam_focus(1.0, Vector2.ZERO)
			return
		await get_tree().create_timer(0.124).timeout
	# ③ 开心跳跃回位
	_hero_actor.play_state("victory", false)
	_cam_focus(1.0, Vector2.ZERO)
	var back_tw := create_tween()
	back_tw.tween_property(_hero_actor, "position", home, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await back_tw.finished


func _attack_wuxian(dmg: int, is_crit: bool) -> void:
	var c1: Color = hero_meta["accent"]
	var c2: Color = hero_meta["accent2"]
	var home := _hero_home_pos()
	var mpos := _monster_base_pos
	# ① 双指剑诀御金起手 + 银刃齐射
	_hero_actor.play_state("seal", false)
	_cam_focus(1.08, Vector2(18, 12))
	_fx.rune_circle(_hero_center(), c1, 112.0, 0.56)
	AudioManager.play_sfx("metal_ring", 1.0, 1.0)
	for i in 5:
		var offset := Vector2(randf_range(-30, 30), (float(i) - 2.0) * 32.0)
		_fx.projectile(_hero_center() + offset * 0.6, mpos + Vector2(0, offset.y * 0.4), c2, 0.22 + float(i) * 0.03, "blade", 32.0)
	await get_tree().create_timer(0.341).timeout
	if finished or not is_instance_valid(_hero_actor):
		return
	AudioManager.play_sfx("impact", 1.12, 0.5)
	_fx.fx_slash_anim(mpos, c2, 230.0, 0.1, 0.22)
	_hit_monster(int(round(dmg * 0.34)), false, true)
	if monster_hp <= 0:
		_cam_focus(1.0, Vector2.ZERO)
		return
	# ② 突进 + 4 帧行云流水掌枪连招
	_hero_actor.set_pose_frame("combo", 0)
	var atk_pos := mpos + Vector2(-size.x * 0.14, -8) - _hero_actor_size * 0.5
	var tdash := create_tween()
	tdash.tween_property(_hero_actor, "position", atk_pos, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tdash.finished
	if finished or not is_instance_valid(_hero_actor):
		return
	_hero_actor.set_pose_frame("combo", 1)
	await get_tree().create_timer(0.124).timeout
	if finished or not is_instance_valid(_hero_actor):
		return
	_hero_actor.set_pose_frame("combo", 2)
	_cam_focus(1.14, Vector2(-58, 18))
	_fx.projectile(_hero_center() + Vector2(-10, 0), mpos + Vector2(70, 0), c2, 0.24, "lance", 48.0)
	_fx.beam(_hero_center(), mpos + Vector2(120, 0), c1, 0.28, 22.0)
	_fx.fx_impact_anim(mpos, c2, 310.0, 0.34)
	_fx.shards(mpos, c2, 20, 620.0, 1.2)
	_fx.speedlines(mpos, c2, 0.32, 24)
	AudioManager.play_sfx("impact_crit" if is_crit else "shatter", 0.94, 1.5)
	_hit_monster(int(round(dmg * 0.68)), is_crit)
	_apply_impact_feel(is_crit)
	await get_tree().create_timer(0.248).timeout
	if finished or not is_instance_valid(_hero_actor):
		return
	_hero_actor.set_pose_frame("combo", 3)
	await get_tree().create_timer(0.217).timeout
	if finished or not is_instance_valid(_hero_actor):
		return
	_cam_focus(1.0, Vector2.ZERO)
	_hero_actor.play_state("run", true)
	var ret := create_tween()
	ret.tween_property(_hero_actor, "position", home, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await ret.finished


func _attack_luye(dmg: int, is_crit: bool) -> void:
	var c1: Color = hero_meta["accent"]
	var c2: Color = hero_meta["accent2"]
	var home := _hero_home_pos()
	var mpos := _monster_base_pos
	# ① 追毫锁敌手势 + 银丝 + 红→金准星
	_hero_actor.play_state("seal", false)
	_cam_focus(1.08, Vector2(16, 12))
	_fx.tether(_hero_center() + Vector2(40, -10), mpos, c2, 0.68, 4.0)
	_fx.reticle(mpos, UIKit.ROSE, c2, 112.0, 0.56)
	AudioManager.play_sfx("lock_on", 1.15, 1.0)
	await get_tree().create_timer(0.310).timeout
	if finished or not is_instance_valid(_hero_actor):
		return
	# ② 战术突进 + 4 帧肘击→高回旋踢连招
	_hero_actor.set_pose_frame("combo", 0)
	AudioManager.play_sfx("whoosh", 1.15, 0.0)
	var atk_pos := mpos + Vector2(-size.x * 0.12, -10) - _hero_actor_size * 0.5
	var tdash := create_tween()
	tdash.tween_property(_hero_actor, "position", atk_pos, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tdash.finished
	if finished or not is_instance_valid(_hero_actor):
		return
	_hero_actor.set_pose_frame("combo", 1)
	_fx.fx_slash_anim(mpos + Vector2(-20, 4), c1, 220.0, 0.25, 0.20)
	_hit_monster(int(round(dmg * 0.30)), false, true)
	await get_tree().create_timer(0.155).timeout
	if finished or monster_hp <= 0:
		_cam_focus(1.0, Vector2.ZERO)
		return
	_hero_actor.set_pose_frame("combo", 2)
	_cam_focus(1.14, Vector2(-54, 16))
	AudioManager.play_sfx("impact_crit" if is_crit else "impact", 1.04, 1.0)
	_fx.fx_slash_anim(mpos, c2, 300.0, -0.45, 0.28)
	_fx.fx_impact_anim(mpos, c2, 260.0, 0.30)
	_hit_monster(int(round(dmg * 0.70)), is_crit)
	_apply_impact_feel(is_crit)
	await get_tree().create_timer(0.248).timeout
	if finished or monster_hp <= 0:
		_cam_focus(1.0, Vector2.ZERO)
		return
	# ③ 结成 3D 球笼爆裂绞杀 + 落地防反架势
	_hero_actor.set_pose_frame("combo", 3)
	_fx.cage(mpos, c2, 114.0, 0.46, 10)
	AudioManager.play_sfx("shatter", 1.08, 1.0)
	_fx.shards(mpos, c1, 18, 560.0, 1.1)
	await get_tree().create_timer(0.310).timeout
	if finished or not is_instance_valid(_hero_actor):
		return
	_cam_focus(1.0, Vector2.ZERO)
	_hero_actor.play_state("run", true)
	var ret := create_tween()
	ret.tween_property(_hero_actor, "position", home, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await ret.finished


func _apply_impact_feel(is_crit: bool) -> void:
	if is_crit:
		_fx.big_text(Vector2(size.x * 0.5, size.y * 0.16), "暴击！", UIKit.GOLD, 52)
		_fx.impact_frame(Vector2(0.72, 0.32), hero_meta["accent2"], 0.11)
		_fx.cutin_banner(hero_key, "暴击破阵！", 0.46)
		_shake(0.88)
		_tilt_amount = 0.025 if randf() > 0.5 else -0.025
		_hitstop_time = 0.065
		HitstopController.trigger(0.095, 1.0)
		_flash_screen(Color(1.0, 0.96, 0.80), 0.36, 0.26)
	else:
		_shake(0.42)
		_tilt_amount = 0.009 if randf() > 0.5 else -0.009


func _monster_rest_tint() -> Color:
	if _monster_enraged:
		return Color(
			clampf(_monster_base_tint.r * 1.18, 0.0, 1.35),
			clampf(_monster_base_tint.g * 0.78, 0.0, 1.35),
			clampf(_monster_base_tint.b * 0.82, 0.0, 1.35),
			1.0
		)
	return _monster_base_tint


func _hit_monster(dmg: int, is_crit: bool, silent_number: bool = false) -> void:
	monster_hp = maxi(0, monster_hp - dmg)
	_update_hud()
	var mglow: Color = monster_meta["glow"]
	if not silent_number:
		_fx.damage(_monster_sprite.position + Vector2(0, -104), "-%d" % dmg, Color(1, 0.92, 0.52) if not is_crit else Color(1, 0.62, 0.20), is_crit)
	else:
		_fx.damage(_monster_sprite.position + Vector2(36, -132), "-%d" % dmg, Color(1, 0.78, 0.36), false)
	_monster_busy = true
	_monster_state = "hurt"
	var mp := _monster_base_pos
	var rest_tint: Color = _monster_rest_tint()
	_monster_sprite.modulate = Color(3.0, 2.8, 2.4, 1.0) if is_crit else Color(2.4, 2.4, 2.6, 1.0)
	var twf := create_tween()
	twf.tween_property(_monster_sprite, "modulate", rest_tint, 0.24)
	# 不同怪物的受击反馈：九尾狐灵雾闪退 / 机关兽护盾震荡 / 苍龙昂首甩尾
	if monster_key == "golem" and not is_crit and not silent_number:
		_fx.ring(mp + Vector2(-28, 0), mglow, 118.0, 0.26, 5.0)
	if is_crit:
		_fx.shards(mp, mglow, 10, 420.0, 0.85)
	var kx := (46.0 if is_crit else 26.0) * (0.75 if monster_key == "golem" else 1.15 if monster_key == "fox" else 1.0)
	var ky := -22.0 if (is_crit and monster_key != "golem") else -8.0
	var rec := create_tween().set_parallel(true)
	rec.tween_property(_monster_sprite, "position", mp + Vector2(kx, ky), 0.065)
	rec.tween_property(_monster_sprite, "rotation", (0.24 if is_crit else 0.12) * (0.6 if monster_key == "golem" else 1.0), 0.065)
	rec.tween_property(_monster_sprite, "scale", Vector2(_monster_base_scale.x * 0.88, _monster_base_scale.y * 1.14), 0.065)
	rec.chain().tween_property(_monster_sprite, "position", mp, 0.26).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	rec.chain().parallel().tween_property(_monster_sprite, "rotation", 0.0, 0.26)
	rec.chain().parallel().tween_property(_monster_sprite, "scale", _monster_base_scale, 0.24)
	if monster_hp > 0 and not _monster_enraged and float(monster_hp) / float(maxi(1, monster_max_hp)) <= 0.45:
		_check_monster_enrage()
	get_tree().create_timer(0.18).timeout.connect(func():
		if is_instance_valid(self) and _monster_state == "hurt":
			_monster_state = "idle"
			_monster_busy = false
	)


func _check_monster_enrage() -> void:
	if _monster_enraged or monster_hp <= 0:
		return
	_monster_enraged = true
	var mglow: Color = monster_meta["glow"]
	var mp := _monster_base_pos
	_fx.big_text(Vector2(size.x * 0.5, size.y * 0.14), "%s · 狂暴！" % monster_meta["name"], UIKit.ROSE, 46)
	_fx.ring(mp, UIKit.ROSE, 290.0, 0.62, 12.0)
	_fx.ring(mp, mglow, 220.0, 0.48, 8.0)
	_fx.shards(mp, UIKit.ROSE, 18, 560.0, 1.1)
	_fx.speedlines(mp, UIKit.ROSE, 0.36, 20)
	_flash_screen(UIKit.ROSE, 0.26, 0.28)
	_shake(0.65)
	AudioManager.play_sfx("shatter", 0.78, 1.5)
	if _monster_glow != null:
		_monster_glow.texture = UIKit.dot_tex(mglow.lerp(UIKit.ROSE, 0.48))


func _monster_attack() -> void:
	_monster_busy = true
	_monster_state = "windup"
	_hero_busy = true
	var skill := _monster_skill_idx % 2
	_monster_skill_idx += 1
	var mglow: Color = monster_meta["glow"]
	var mp := _monster_base_pos
	var home := _hero_home_pos()
	var hcenter := _hero_center()
	_cam_focus(1.06, Vector2(36, 12))
	_hero_actor.play_state("guard", false)
	var skill_col := UIKit.ROSE if _monster_enraged else mglow

	var mstyle: String = str(monster_meta.get("fx_style", monster_key))
	if mstyle == "fox":
		if skill == 0:
			# 九尾幻影弹：符文旋转 → 3 枚幻雾弹连发
			AudioManager.play_sfx("lock_on", 0.85, 0.0)
			_fx.rune_circle(mp, skill_col, 148.0, 0.52)
			_fx.big_text(Vector2(mp.x, mp.y - 118), "九尾幻影弹", skill_col.lightened(0.25), 34)
			var w1 := create_tween().set_parallel(true)
			w1.tween_property(_monster_sprite, "position", mp + Vector2(28, -28), 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			w1.tween_property(_monster_sprite, "scale", _monster_base_scale * 1.12, 0.22)
			w1.tween_property(_monster_glow, "modulate:a", 0.96, 0.22)
			await w1.finished
			if finished or not is_instance_valid(_hero_actor):
				return
			_monster_state = "attack"
			for i in 3:
				var off := Vector2(0, (float(i) - 1.0) * 34.0)
				_fx.projectile(mp + Vector2(-42, off.y * 0.5), hcenter + off * 0.25, skill_col, 0.22, "orb", 16.0)
				AudioManager.play_sfx("whoosh", 1.10 + float(i) * 0.12, -1.0)
				await get_tree().create_timer(0.08).timeout
				if finished or not is_instance_valid(_hero_actor):
					return
			await get_tree().create_timer(0.14).timeout
		else:
			# 迷雾爪袭：瞬移闪烁 → 弧光爪击
			AudioManager.play_sfx("teleport", 0.90, 0.5)
			_fx.portal(mp, skill_col, 118.0, 0.36)
			_fx.big_text(Vector2(mp.x, mp.y - 118), "迷雾爪袭", skill_col.lightened(0.25), 34)
			var fade_o := create_tween()
			fade_o.tween_property(_monster_sprite, "modulate:a", 0.12, 0.16)
			await fade_o.finished
			if finished or not is_instance_valid(_hero_actor):
				return
			_monster_state = "attack"
			_monster_sprite.position = hcenter + Vector2(106, -12)
			_fx.portal(_monster_sprite.position, skill_col, 96.0, 0.30)
			_monster_sprite.modulate.a = 1.0
			_fx.claw_tear(hcenter, skill_col, 170.0, 0.34)
			AudioManager.play_sfx("whoosh", 0.85, 1.0)
			await get_tree().create_timer(0.14).timeout
	elif mstyle == "golem":
		if skill == 0:
			# 震岳重砸：升空蓄力 → 泰山压顶 → 双重冲击波
			AudioManager.play_sfx("lock_on", 0.70, 1.0)
			_fx.big_text(Vector2(mp.x, mp.y - 122), "震岳重砸", skill_col.lightened(0.25), 34)
			_fx.ring(mp, skill_col, 155.0, 0.38, 8.0)
			var lift := create_tween().set_parallel(true)
			lift.tween_property(_monster_sprite, "position", mp + Vector2(-24, -74), 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			lift.tween_property(_monster_sprite, "scale", _monster_base_scale * 1.18, 0.28)
			lift.tween_property(_monster_glow, "modulate:a", 0.96, 0.28)
			await lift.finished
			if finished or not is_instance_valid(_hero_actor):
				return
			_monster_state = "attack"
			var slam := create_tween().set_parallel(true)
			slam.tween_property(_monster_sprite, "position", hcenter + Vector2(118, 12), 0.17).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			slam.tween_property(_monster_sprite, "scale", Vector2(_monster_base_scale.x * 1.16, _monster_base_scale.y * 0.86), 0.17)
			await slam.finished
			if finished or not is_instance_valid(_hero_actor):
				return
			_fx.dust(hcenter + Vector2(72, 68), skill_col, 24)
			_fx.ring(hcenter + Vector2(68, 36), skill_col, 220.0, 0.44, 11.0)
			_fx.shards(hcenter + Vector2(68, 32), skill_col, 16, 490.0, 1.05)
		else:
			# 几何激光阵：准星锁定 → 双道穿甲激光
			AudioManager.play_sfx("lock_on", 1.18, 1.0)
			_fx.big_text(Vector2(mp.x, mp.y - 122), "几何激光阵", skill_col.lightened(0.25), 34)
			_fx.reticle(hcenter, UIKit.ROSE, skill_col, 116.0, 0.42)
			var w2 := create_tween().set_parallel(true)
			w2.tween_property(_monster_sprite, "position", mp + Vector2(20, -14), 0.26)
			w2.tween_property(_monster_sprite, "scale", _monster_base_scale * 1.08, 0.26)
			w2.tween_property(_monster_glow, "modulate:a", 1.0, 0.26)
			await w2.finished
			if finished or not is_instance_valid(_hero_actor):
				return
			_monster_state = "attack"
			_fx.beam(mp + Vector2(-46, -24), hcenter + Vector2(-18, -12), skill_col, 0.30, 16.0)
			_fx.beam(mp + Vector2(-46, 22), hcenter + Vector2(-18, 14), Color(1, 0.92, 0.52), 0.30, 12.0)
			AudioManager.play_sfx("shatter", 1.12, 0.8)
			await get_tree().create_timer(0.20).timeout
	elif mstyle == "dragon":
		if skill == 0:
			# 星渊龙息：昂首聚能 → 极光吐息光束
			AudioManager.play_sfx("pounce", 0.72, 1.5)
			_fx.big_text(Vector2(mp.x, mp.y - 126), "星渊龙息", skill_col.lightened(0.25), 34)
			_fx.rune_circle(mp + Vector2(-48, -16), skill_col, 126.0, 0.42)
			var w3 := create_tween().set_parallel(true)
			w3.tween_property(_monster_sprite, "position", mp + Vector2(46, -34), 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			w3.tween_property(_monster_sprite, "rotation", 0.18, 0.28)
			w3.tween_property(_monster_sprite, "scale", _monster_base_scale * 1.16, 0.28)
			w3.tween_property(_monster_glow, "modulate:a", 1.0, 0.28)
			await w3.finished
			if finished or not is_instance_valid(_hero_actor):
				return
			_monster_state = "attack"
			_fx.beam(mp + Vector2(-18, -22), hcenter + Vector2(-36, 0), skill_col, 0.36, 26.0)
			_fx.speedlines(Vector2(size.x * 0.5, hcenter.y), skill_col, 0.28, 18)
			AudioManager.play_sfx("whoosh", 0.65, 1.8)
			await get_tree().create_timer(0.22).timeout
		else:
			# 雷霆俯冲：高空盘旋 → 流星突袭
			AudioManager.play_sfx("whoosh", 0.90, 1.2)
			_fx.big_text(Vector2(mp.x, mp.y - 126), "雷霆俯冲", skill_col.lightened(0.25), 34)
			var soar := create_tween().set_parallel(true)
			soar.tween_property(_monster_sprite, "position", mp + Vector2(88, -148), 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			soar.tween_property(_monster_sprite, "rotation", -0.22, 0.26)
			await soar.finished
			if finished or not is_instance_valid(_hero_actor):
				return
			_monster_state = "attack"
			var dive := create_tween().set_parallel(true)
			dive.tween_property(_monster_sprite, "position", hcenter + Vector2(92, -8), 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			dive.tween_property(_monster_sprite, "rotation", 0.20, 0.18)
			_fx.speedlines(hcenter, skill_col, 0.24, 20)
			await dive.finished
			if finished or not is_instance_valid(_hero_actor):
				return
			_fx.impact_frame(Vector2(0.26, 0.30), skill_col, 0.12)
			_fx.shards(hcenter, skill_col, 20, 560.0, 1.15)
	else:
		# 新妖灵按 fx_style 施展差异化国风反击特效
		var mlabel: String = str(monster_meta.get("element", "灵气袭扰")).split(" · ")[0] + "袭"
		AudioManager.play_sfx("lock_on", 0.96, 0.4)
		_fx.big_text(Vector2(mp.x, mp.y - 118), mlabel, skill_col.lightened(0.25), 32)
		_fx.ring(mp, skill_col, 138.0, 0.32, 6.0)
		var wu := create_tween().set_parallel(true)
		wu.tween_property(_monster_sprite, "position", mp + Vector2(24, -22), 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		wu.tween_property(_monster_sprite, "scale", _monster_base_scale * 1.12, 0.22)
		wu.tween_property(_monster_glow, "modulate:a", 0.96, 0.22)
		await wu.finished
		if finished or not is_instance_valid(_hero_actor):
			return
		_monster_state = "attack"
		match mstyle:
			"claw":
				_fx.claw_tear(hcenter, skill_col, 168.0, 0.32)
				AudioManager.play_sfx("whoosh", 0.95, 1.0)
			"rune":
				_fx.rune_circle(hcenter, skill_col, 152.0, 0.42)
				_fx.projectile(mp + Vector2(-36, 0), hcenter, skill_col, 0.22, "orb", 16.0)
			"tether":
				_fx.tether(mp + Vector2(-30, -8), hcenter, skill_col, 0.34)
				_fx.ring(hcenter, skill_col, 118.0, 0.28, 5.0)
			"slash":
				_fx.slash(hcenter, skill_col, -0.35, 190.0, 0.28)
				_fx.fx_slash_anim(hcenter, skill_col, 180.0, 0.26)
				AudioManager.play_sfx("whoosh", 1.12, 0.8)
			"portal":
				_fx.portal(mp, skill_col, 108.0, 0.32)
				_fx.portal(hcenter + Vector2(88, -10), skill_col, 96.0, 0.32)
				_fx.claw_tear(hcenter, skill_col, 150.0, 0.28)
				AudioManager.play_sfx("teleport", 0.95, 0.6)
			"impact":
				_fx.impact_frame(Vector2(0.28, 0.30), skill_col, 0.12)
				_fx.ring(hcenter, skill_col, 200.0, 0.40, 10.0)
				_fx.dust(hcenter + Vector2(40, 62), skill_col, 18)
				AudioManager.play_sfx("shatter", 0.88, 1.0)
			"beam":
				_fx.beam(mp + Vector2(-42, -12), hcenter, skill_col, 0.32, 18.0)
				_fx.speedlines(hcenter, skill_col, 0.24, 16)
				AudioManager.play_sfx("shatter", 1.08, 0.6)
			"dust":
				_fx.dust(hcenter + Vector2(20, 56), skill_col, 22)
				_fx.projectile(mp + Vector2(-36, 0), hcenter, skill_col, 0.24, "orb", 18.0)
			_:
				for i in 2:
					var off_y: float = -18.0 + float(i) * 36.0
					_fx.projectile(mp + Vector2(-40, off_y * 0.4), hcenter + Vector2(0, off_y * 0.3), skill_col, 0.22, "orb", 15.0)
					AudioManager.play_sfx("whoosh", 1.05 + float(i) * 0.15, -0.5)
		await get_tree().create_timer(0.22).timeout

	if finished or not is_instance_valid(_hero_actor):
		return
	# 命中结算（统一触发主角受击、震屏、顿帧与闪红）
	_fx.ring(hcenter + Vector2(30, 0), UIKit.BLUE, 98.0, 0.26, 6.0)
	_fx.fx_impact_anim(hcenter, UIKit.ROSE, 235.0, 0.28)
	_hero_actor.play_state("hurt", false)
	_hero_actor.flash_hit(UIKit.ROSE, 0.22)
	hero_hp = maxi(0, hero_hp - 1)
	_update_hud()
	AudioManager.play_sfx("impact_crit", 0.92, 1.0)
	AudioManager.play_voice(hero_meta["voice"], "hurt")
	_fx.burst(hcenter, UIKit.ROSE, 30, 460.0, 1.25)
	_fx.damage(hcenter + Vector2(0, -104), "-1", UIKit.ROSE, true)
	_shake(0.80 if _monster_enraged else 0.70)
	_tilt_amount = -0.022
	_hitstop_time = 0.050
	HitstopController.trigger(0.080, 0.90)
	_flash_screen(Color(0.92, 0.12, 0.18), 0.38, 0.28)
	var knock := create_tween()
	knock.tween_property(_hero_actor, "position", home + Vector2(-58, -8), 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await knock.finished
	await get_tree().create_timer(0.16).timeout
	if finished or not is_instance_valid(_hero_actor):
		return
	_cam_focus(1.0, Vector2.ZERO)
	var rest_tint: Color = _monster_rest_tint()
	var back := create_tween().set_parallel(true)
	back.tween_property(_monster_sprite, "position", mp, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	back.tween_property(_monster_sprite, "scale", _monster_base_scale, 0.26)
	back.tween_property(_monster_sprite, "rotation", 0.0, 0.26)
	back.tween_property(_monster_sprite, "modulate", rest_tint, 0.20)
	back.tween_property(_monster_glow, "modulate:a", 0.72 if _monster_enraged else 0.48, 0.26)
	var hero_back := create_tween()
	hero_back.tween_property(_hero_actor, "position", home, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	# 注意：hero_back(0.24s) 比 back(0.26s) 先结束，若先 await back 再 await hero_back，
	# 后者的 finished 早已发出，await 会永久挂起（曾导致被打中后整场战斗卡死）。
	if back.is_running():
		await back.finished
	if hero_back.is_running():
		await hero_back.finished
	_monster_busy = false
	_monster_state = "idle"
	_hero_actor.position = home
	_hero_actor.play_state("run", true)
	_hero_busy = false


func _monster_defeat() -> void:
	_monster_busy = true
	_monster_state = "defeat"
	var mglow: Color = monster_meta["glow"]
	var mp := _monster_sprite.position
	_set_letterbox(true, 0.20)
	_cam_focus(1.14, Vector2(-36, 18))
	_hero_actor.play_state("victory", true)
	# 阶段 1：硬直闪烁 + 裂纹光环
	HitstopController.trigger(0.11, 1.0)
	for i in 3:
		_monster_sprite.modulate = Color(3.0, 3.0, 3.0, 1.0)
		_monster_sprite.position = mp + Vector2(randf_range(-16, 16), randf_range(-10, 10))
		_fx.ring(mp, mglow if i % 2 == 0 else UIKit.GOLD, 160.0 + float(i) * 58.0, 0.28, 7.0)
		AudioManager.play_sfx("impact", 0.85 + float(i) * 0.14, 0.6)
		await get_tree().create_timer(0.10).timeout
		if not is_instance_valid(self):
			return
		_monster_sprite.modulate = Color(1.0, 0.65, 0.72, 1.0)
		await get_tree().create_timer(0.06).timeout
		if not is_instance_valid(self):
			return
	# 阶段 2：爆发消散
	_fx.impact_frame(Vector2(0.74, 0.28), mglow, 0.20)
	_fx.fx_impact_anim(mp, mglow, 420.0, 0.48)
	AudioManager.play_sfx("shatter", 0.88, 2.0)
	AudioManager.play_sfx("victory", 1.0, 1.0)
	_fx.shards(mp, mglow, 32, 760.0, 1.5)
	_fx.burst(mp, mglow, 72, 720.0, 1.9)
	_fx.ring(mp, mglow, 360.0, 0.76, 15.0)
	_flash_screen(Color(1, 1, 1), 0.66, 0.44)
	_shake(1.0)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_monster_sprite, "modulate:a", 0.0, 0.56)
	tw.tween_property(_monster_sprite, "scale", _monster_base_scale * 1.32, 0.56)
	tw.tween_property(_monster_sprite, "position:y", mp.y - 36.0, 0.56)
	tw.tween_property(_monster_glow, "modulate:a", 0.0, 0.56)
	tw.tween_property(_monster_shadow, "modulate:a", 0.0, 0.56)
	await tw.finished
	_set_letterbox(false, 0.30)
	_cam_focus(1.0, Vector2.ZERO)


func _on_ult_pressed() -> void:
	if busy or finished or ult_gauge < ULT_COST or _ult_playing:
		return
	busy = true
	_ult_playing = true
	ult_gauge = 0.0
	_store_ult()
	_update_hud()
	if hero_key == "xiaohei_human" and is_instance_valid(_hero_actor):
		_hero_actor.set_awakened(true)  # 白发觉醒彩蛋（本场战斗后续保持白发！）
	AudioManager.play_voice(hero_meta["voice"], "ult")
	var ult := UltCinematic.new()
	add_child(ult)
	ult.impact.connect(_on_ult_impact)
	ult.play(hero_key)
	await ult.finished
	_ult_playing = false
	var dmg := int(round(float(monster_max_hp) * (0.32 + float(hero_stats["ult_bonus"]) * 0.01)))
	dmg = mini(dmg, monster_hp)
	monster_hp = maxi(0, monster_hp - dmg)
	GameState.record_ult()
	AudioManager.play_sfx("impact_crit", 0.9, 2.0)
	_fx.fx_impact_anim(_monster_sprite.position, hero_meta["accent2"], 360.0, 0.38)
	_fx.damage(_monster_sprite.position + Vector2(0, -124), "-%d" % dmg, Color(1, 0.86, 0.42), true)
	_fx.burst(_monster_sprite.position, hero_meta["accent2"], 52, 680.0, 1.6)
	_fx.shards(_monster_sprite.position, hero_meta["accent"], 20, 620.0, 1.2)
	_fx.ring(_monster_sprite.position, hero_meta["accent2"], 280.0, 0.62, 14.0)
	_shake(0.95)
	_update_hud()
	await get_tree().create_timer(0.35).timeout
	if monster_hp <= 0:
		await _monster_defeat()
		_finish(true)
		return
	busy = false


func _on_ult_impact(strength: float) -> void:
	var accent: Color = hero_meta["accent2"]
	_shake(0.9 * strength)
	AudioManager.play_sfx("ult_boom" if strength >= 0.95 else "whoosh", 1.0, 1.5)
	var c := Vector2(size.x * 0.56, size.y * 0.44)
	_fx.burst(c, accent, 54, 760.0, 1.7)
	_fx.ring(c, accent, 560.0, 0.7, 18.0)
	_flash_screen(Color(1, 1, 1), 0.48 * strength, 0.3)


func _shake(amount: float) -> void:
	_trauma = clampf(_trauma + amount, 0.0, 1.0)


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
	_hero_status.text = "%s Lv.%d  生命 %d/%d" % [hero_meta["short"], hero_stats["level"], hero_hp, hero_max_hp]
	_combo_label.text = "连击 ×%d" % combo
	_combo_label.label_settings.font_color = UIKit.GOLD if combo >= 2 else Color(0.76, 0.82, 0.90)
	if combo >= 2:
		UIKit.pop(_combo_label, 1.24)
	_ult_btn.text = "奥义就绪！" if ult_gauge >= ULT_COST else "奥义 %d%%" % int(round(ult_gauge / ULT_COST * 100.0))
	_ult_btn.disabled = ult_gauge < ULT_COST or finished
	_update_ult_style()


func _update_ult_style() -> void:
	if _ult_btn == null:
		return
	var ready := ult_gauge >= ULT_COST
	if _ult_preview_img != null:
		var target_a := 1.0 if ready else 0.45
		if absf(_ult_preview_img.modulate.a - target_a) > 0.02:
			create_tween().tween_property(_ult_preview_img, "modulate:a", target_a, 0.18)
	if _ult_preview != null:
		_ult_preview.modulate = Color(1, 1, 1, 1.0) if ready else Color(0.86, 0.9, 0.96, 0.86)
	if ready:
		_ult_btn.add_theme_stylebox_override("normal", UIKit.key_sb(Color(1.0, 0.82, 0.28, 0.98), 16, Color(1, 0.97, 0.78), 2, 5, 6, 10, 8, Color(1.0, 0.82, 0.28, 0.45)))
		_ult_btn.add_theme_stylebox_override("hover", UIKit.key_sb(Color(1.0, 0.90, 0.48, 1.0), 16, Color(1, 1, 0.88), 2, 5, 6, 10, 10, Color(1.0, 0.9, 0.4, 0.55)))
		_ult_btn.add_theme_stylebox_override("pressed", UIKit.key_sb(Color(0.95, 0.72, 0.18, 1.0), 16, Color(1, 1, 0.9), 2, 1, 10, 6, 2, Color(0, 0, 0, 0.3)))
		_ult_btn.add_theme_stylebox_override("disabled", UIKit.sb(Color(1.0, 0.82, 0.28, 0.96), 16, Color(1, 0.95, 0.7), 2, 6))
		_ult_btn.add_theme_color_override("font_color", Color(0.08, 0.05, 0.01))
		_ult_btn.add_theme_color_override("font_hover_color", Color(0.08, 0.05, 0.01))
		_ult_btn.add_theme_color_override("font_pressed_color", Color(0.08, 0.05, 0.01))
		_ult_btn.add_theme_color_override("font_disabled_color", Color(0.08, 0.05, 0.01))
	else:
		_ult_btn.add_theme_stylebox_override("normal", UIKit.sb(Color(0.08, 0.12, 0.20, 0.86), 16, Color(UIKit.GOLD.r, UIKit.GOLD.g, UIKit.GOLD.b, 0.34), 1, 6))
		_ult_btn.add_theme_stylebox_override("hover", UIKit.sb(Color(0.08, 0.12, 0.20, 0.86), 16, Color(UIKit.GOLD.r, UIKit.GOLD.g, UIKit.GOLD.b, 0.34), 1, 6))
		_ult_btn.add_theme_stylebox_override("pressed", UIKit.sb(Color(0.08, 0.12, 0.20, 0.86), 16, Color(UIKit.GOLD.r, UIKit.GOLD.g, UIKit.GOLD.b, 0.34), 1, 6))
		_ult_btn.add_theme_stylebox_override("disabled", UIKit.sb(Color(0.08, 0.12, 0.20, 0.86), 16, Color(UIKit.GOLD.r, UIKit.GOLD.g, UIKit.GOLD.b, 0.34), 1, 6))
		_ult_btn.add_theme_color_override("font_color", Color(UIKit.GOLD.r, UIKit.GOLD.g, UIKit.GOLD.b, 0.88))
		_ult_btn.add_theme_color_override("font_hover_color", Color(UIKit.GOLD.r, UIKit.GOLD.g, UIKit.GOLD.b, 0.88))
		_ult_btn.add_theme_color_override("font_pressed_color", Color(UIKit.GOLD.r, UIKit.GOLD.g, UIKit.GOLD.b, 0.88))
		_ult_btn.add_theme_color_override("font_disabled_color", Color(UIKit.GOLD.r, UIKit.GOLD.g, UIKit.GOLD.b, 0.60))


func _show_explanation(res: Dictionary) -> void:
	var shell := UIKit.modal_shell(self, "答错了 · 看看解析", 880, 0.68, "explain")
	var body: VBoxContainer = shell["body"]
	var ans_text := "正确答案：%s" % str(current_q.get("ans", ""))
	body.add_child(UIKit.label(ans_text, 19, UIKit.GREEN.lightened(0.22), true))
	var parts: Array = res.get("parts", [])
	if not parts.is_empty():
		var prow := HFlowContainer.new()
		prow.add_theme_constant_override("h_separation", 8)
		prow.add_theme_constant_override("v_separation", 6)
		body.add_child(prow)
		for p in parts:
			var ok_p: bool = p["ok"]
			prow.add_child(UIKit.pill("%s %s" % [p["label"], "正确" if ok_p else "错误"], UIKit.GREEN if ok_p else UIKit.ROSE, 14))
	var scroll := UIKit.scroll_view()
	scroll.custom_minimum_size = Vector2(0, 320)
	body.add_child(scroll)
	var sv := UIKit.vbox(10)
	sv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(sv)
	var exp_text := str(current_q.get("exp", ""))
	if exp_text != "":
		sv.add_child(UIKit.label("解析", 16, UIKit.TEAL))
		sv.add_child(UIKit.label(exp_text, 17, Color(0.90, 0.94, 0.99), true))
	var key_text := str(current_q.get("key", ""))
	if key_text != "":
		sv.add_child(UIKit.label("关键提示", 16, UIKit.GOLD))
		sv.add_child(UIKit.label(key_text, 17, Color(0.96, 0.90, 0.72), true))
	var err_text := str(current_q.get("err", ""))
	if err_text != "":
		sv.add_child(UIKit.label("易错点", 16, UIKit.ROSE))
		sv.add_child(UIKit.label(err_text, 16, Color(0.96, 0.80, 0.84), true))
	var btn := UIKit.button("继续战斗", UIKit.TEAL, true, 18, 52)
	btn.custom_minimum_size = Vector2(240, 52)
	body.add_child(btn)
	btn.pressed.connect(func(): shell["close"].call())
	while is_instance_valid(shell["layer"]) and is_instance_valid(self) and not finished:
		await get_tree().process_frame


func _confirm_exit() -> void:
	if finished:
		return
	var shell := UIKit.modal_shell(self, "退出战斗", 520, 0.72, "battle_exit")
	var body: VBoxContainer = shell["body"]
	body.add_child(UIKit.label("确定要放弃本次挑战吗？本局已答对的题目会记入统计，但不会结算关卡星星。", 16, UIKit.MUTED, true))
	var row := UIKit.hbox(12)
	body.add_child(row)
	var stay := UIKit.button("继续战斗", UIKit.TEAL, true, 17, 50)
	stay.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stay.pressed.connect(func(): shell["close"].call())
	row.add_child(stay)
	var leave := UIKit.button("退出", UIKit.ROSE, false, 17, 50)
	leave.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	leave.pressed.connect(func():
		shell["close"].call()
		_store_ult()
		GameState.save_game()
		navigate.emit("map", {"stage": stage_idx})
	)
	row.add_child(leave)


func _store_ult() -> void:
	## 把当前奥义能量折算成 0..1 存回全局，下一关继承。
	GameState.ult_charge = clampf(ult_gauge / ULT_COST, 0.0, 1.0)


func _charge_amount(bonus_crit: bool) -> float:
	## 单次答对获得的奥义能量：角色等级越高越快（每级 +3.5%）。
	var lv := float(maxi(0, int(hero_stats.get("level", 1)) - 1))
	var mult := 1.0 + 0.035 * lv
	return (16.0 + (8.0 if bonus_crit else 0.0)) * mult


func handle_back() -> bool:
	if has_meta("__modal_battle_exit"):
		var l = get_meta("__modal_battle_exit")
		if is_instance_valid(l):
			l.queue_free()
		remove_meta("__modal_battle_exit")
		return true
	if finished:
		navigate.emit("map", {"stage": stage_idx})
	else:
		_confirm_exit()
	return true


func on_app_pause() -> void:
	_store_ult()
	GameState.save_game()


func _finish(victory: bool) -> void:
	if finished:
		return
	finished = true
	busy = true
	# 过关保留部分奥义能量，不清空能量条
	if victory and ult_gauge < ULT_COST:
		ult_gauge = maxf(ult_gauge, ULT_COST * 0.5)
		_update_hud()
	_store_ult()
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
	var p := UIKit.panel(Color(0.045, 0.075, 0.135, 0.98), 26, Color(accent.r, accent.g, accent.b, 0.45), 1, 26)
	p.custom_minimum_size = Vector2(690, 0)
	center.add_child(p)
	var v := UIKit.vbox(12)
	p.add_child(v)
	var title_l := UIKit.title("挑战成功！" if victory else "挑战失败", 40, accent.lightened(0.15))
	title_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title_l)
	var sub := UIKit.label("%s · %s · %s" % [stage["world"], _tier_of(str(stage["id"])), stage["title"]], 16, UIKit.MUTED, true)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	var star_row := UIKit.hbox(18)
	star_row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(star_row)
	var star_labels: Array = []
	for i in 3:
		var sl := UIKit.title("★" if i < stars else "☆", 54, UIKit.GOLD if i < stars else Color(0.35, 0.42, 0.52))
		sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sl.custom_minimum_size = Vector2(68, 70)
		sl.modulate.a = 0.25
		sl.scale = Vector2(0.5, 0.5)
		sl.pivot_offset = Vector2(34, 35)
		star_row.add_child(sl)
		star_labels.append(sl)
	var stats_panel := UIKit.panel(Color(0.03, 0.05, 0.09, 0.8), 16, Color(1, 1, 1, 0.08), 1, 14)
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
		], 16, UIKit.TEXT, true)
		rw.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(rw)
		if reward.get("level_up", false):
			var lv_l := UIKit.label("营地等级提升至 Lv.%d！" % reward.get("level", 1), 17, UIKit.GOLD)
			lv_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(lv_l)
	else:
		var hint_l := UIKit.label("生命耗尽或题目用完了。回顾解析，再来一次一定行！", 16, UIKit.MUTED, true)
		hint_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(hint_l)
	var btns := UIKit.hbox(10)
	v.add_child(btns)
	var map_btn := UIKit.button("返回星图", UIKit.MUTED, false, 16, 52)
	map_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_btn.pressed.connect(func(): navigate.emit("map", {"stage": stage_idx}))
	btns.add_child(map_btn)
	if victory:
		var next_btn := UIKit.button("下一关", UIKit.TEAL, true, 16, 52)
		next_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var has_next := stage_idx + 1 < GameState.stages.size() and GameState.is_stage_unlocked(stage_idx + 1)
		next_btn.disabled = not has_next
		next_btn.pressed.connect(func(): navigate.emit("battle", {"stage": stage_idx + 1}))
		btns.add_child(next_btn)
	var again_btn := UIKit.button("再来一次", UIKit.GOLD, false, 16, 52)
	again_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	again_btn.pressed.connect(func(): navigate.emit("battle", {"stage": stage_idx}))
	btns.add_child(again_btn)

	UIKit._bind_center_pivot(p)
	p.modulate.a = 0.0
	p.scale = Vector2(0.9, 0.9)
	var twp := p.create_tween()
	twp.tween_property(p, "modulate:a", 1.0, 0.18)
	twp.parallel().tween_property(p, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if victory:
		for i in stars:
			var sl: Label = star_labels[i]
			var tws := create_tween()
			tws.tween_interval(0.35 + i * 0.26)
			tws.tween_callback(func():
				AudioManager.play_sfx("star_pop")
				sl.modulate.a = 1.0
				sl.scale = Vector2(1.75, 1.75)
			)
			tws.tween_property(sl, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		var conf := CPUParticles2D.new()
		conf.texture = UIKit.dot_tex(Color(1, 1, 1), 32)
		conf.material = UIKit.add_material()
		conf.amount = 80
		conf.lifetime = 2.6
		conf.one_shot = true
		conf.explosiveness = 0.78
		conf.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		conf.emission_rect_extents = Vector2(size.x * 0.45, 10)
		conf.position = Vector2(size.x * 0.5, -10)
		conf.gravity = Vector2(0, 380)
		conf.initial_velocity_min = 80.0
		conf.initial_velocity_max = 320.0
		conf.spread = 50.0
		conf.direction = Vector2(0, 1)
		conf.scale_amount_min = 0.12
		conf.scale_amount_max = 0.34
		conf.color = UIKit.GOLD
		root.add_child(conf)
		conf.emitting = true


func _stat_block(caption: String, value: String, color: Color) -> PanelContainer:
	var p := UIKit.panel(Color(0.055, 0.085, 0.145, 0.9), 14, Color(color.r, color.g, color.b, 0.25), 1, 10)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := UIKit.vbox(2)
	p.add_child(v)
	var c := UIKit.label(caption, 13, UIKit.MUTED)
	c.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(c)
	var val := UIKit.label(value, 22, color)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(val)
	return p


func _process(delta: float) -> void:
	if _hitstop_time > 0.0:
		_hitstop_time -= delta
		return
	if HitstopController.is_frozen():
		return
	_t += delta
	_trauma = maxf(0.0, _trauma - delta * 2.2)
	var sh := _trauma * _trauma * 24.0
	var shake_off := Vector2(
		sin(_t * 73.0) * 0.65 + sin(_t * 131.0) * 0.35,
		cos(_t * 61.0) * 0.65 + sin(_t * 109.0) * 0.35
	) * sh
	_cam_zoom = lerpf(_cam_zoom, _cam_target_zoom, minf(1.0, delta * 8.5))
	_cam_pan = _cam_pan.lerp(_cam_target_pan, minf(1.0, delta * 8.5))
	_tilt_amount = lerpf(_tilt_amount, 0.0, minf(1.0, delta * 9.0))
	if _world_root != null:
		_world_root.position = _cam_pan + shake_off
		_world_root.scale = Vector2(_cam_zoom, _cam_zoom)
		_world_root.rotation = _tilt_amount + sin(_t * 47.0) * _trauma * _trauma * 0.025
	if _monster_sprite != null and not _monster_busy and not finished:
		var anim_fps := 12.5 if _monster_enraged else (7.0 if monster_key == "golem" else 9.0)
		if _monster_sprite.hframes > 1:
			_monster_anim_t += delta * anim_fps
			_monster_sprite.frame = int(_monster_anim_t) % _monster_sprite.hframes
		var mstyle: String = str(monster_meta.get("fx_style", monster_key))
		var mx := 0.0
		var mbob := 0.0
		var mrot := 0.0
		var mb := 1.0
		if mstyle == "fox":
			# 九尾狐：灵动 8 字飘移 + 轻盈摇摆
			mx = sin(_t * 1.45) * 14.0
			mbob = sin(_t * 2.9 + 0.6) * 10.0
			mrot = sin(_t * 1.45) * 0.036
			mb = 1.0 + 0.028 * sin(_t * 3.1 + 0.4)
		elif mstyle == "golem" or mstyle == "impact":
			# 机关兽/石狮/鲁班匣：厚重悬浮律动 + 呼吸微沉
			mx = sin(_t * 0.85) * 5.0
			mbob = sin(_t * 1.7 + 1.0) * 7.0
			mrot = sin(_t * 0.9) * 0.018
			mb = 1.0 + 0.034 * sin(_t * 2.2)
		elif mstyle == "dragon":
			# 苍灵龙：天穹盘旋滑翔 + 翼倾角
			mx = sin(_t * 1.15) * 18.0
			mbob = sin(_t * 2.0 + 0.9) * 14.0
			mrot = cos(_t * 1.15) * 0.045
			mb = 1.0 + 0.026 * sin(_t * 2.4 + 0.8)
		else:
			# 全新单图妖灵：呼吸伸缩 + 轻柔浮摆 + 重心倾斜
			mx = sin(_t * 1.55) * 11.0
			mbob = sin(_t * 2.6 + 0.3) * 10.5
			mrot = sin(_t * 1.55) * 0.032
			mb = 1.0 + 0.038 * sin(_t * 2.9 + 0.5)
		_monster_aura_timer += delta
		if _monster_enraged:
			mx += sin(_t * 38.0) * 2.4
			mbob += cos(_t * 31.0) * 1.6
			if _monster_aura_timer >= 0.85 and _fx != null:
				_monster_aura_timer = 0.0
				_fx.ring(_monster_base_pos + Vector2(mx, mbob), UIKit.ROSE, 138.0, 0.46, 5.0)
		elif _monster_sprite.hframes == 1 and _monster_aura_timer >= 1.75 and _fx != null:
			_monster_aura_timer = 0.0
			var aura_col: Color = monster_meta.get("aura_color", monster_meta.get("glow", UIKit.TEAL))
			_fx.ring(_monster_base_pos + Vector2(mx, mbob), Color(aura_col.r, aura_col.g, aura_col.b, 0.65), 116.0, 0.55, 3.5)
		_monster_sprite.position = _monster_base_pos + Vector2(mx, mbob)
		_monster_sprite.rotation = mrot
		_monster_sprite.scale = Vector2(_monster_base_scale.x * mb, _monster_base_scale.y / mb)
		if _monster_shadow != null:
			var sc := clampf(1.0 - mbob * 0.012, 0.72, 1.24)
			_monster_shadow.scale = Vector2(sc, 1.0)
			_monster_shadow.position.x = _monster_base_pos.x + mx - _monster_shadow.size.x * 0.5
	if GameState.debug_full_ult and ult_gauge < ULT_COST and not finished:
		ult_gauge = ULT_COST
		_update_hud()
	if _hero_glow != null:
		_hero_glow.modulate.a = 0.36 + 0.14 * sin(_t * 2.8)
	if _monster_glow != null and not finished:
		_monster_glow.modulate.a = (0.62 + 0.24 * sin(_t * 5.2)) if _monster_enraged else (0.44 + 0.16 * sin(_t * 2.2 + 0.7))
	if _bg != null:
		var sc_bg := 1.035 + 0.014 * sin(_t * 0.5)
		_bg.scale = Vector2(sc_bg, sc_bg)
	if _ult_btn != null and ult_gauge >= ULT_COST and not finished:
		UIKit._bind_center_pivot(_ult_btn)
		var s := 1.0 + 0.05 * sin(_t * 6.0)
		_ult_btn.scale = Vector2(s, s)
