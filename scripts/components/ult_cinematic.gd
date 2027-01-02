class_name UltCinematic
extends CanvasLayer
## 3.85 秒六段式奥义演出：暗场 → 高潮原画滑入 → 奥义名 → 冲击波 → 闪白 → 收束。

signal finished
signal impact(strength: float)

var _root: Control
var _mat: ShaderMaterial
var _flash: ColorRect
var _accent: Color
var _sz: Vector2
var _portrait_actor: UltPortraitActor = null
var _name_label: Label
var _quote_label: Label
var _playing := false
var _elapsed := 0.0


func play(hero_key: String) -> void:
	var meta: Dictionary = GameData.hero(hero_key)
	_accent = meta["accent2"]
	_sz = get_viewport().get_visible_rect().size
	layer = 40
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.008, 0.025, 0.0)
	_root.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	create_tween().tween_property(dim, "color:a", 0.86, 0.25)

	var bg := TextureRect.new()
	bg.texture = UIKit.tex(meta["ult_bg"])
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.modulate.a = 0.0
	_root.add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.pivot_offset = _sz * 0.5
	bg.scale = Vector2(1.14, 1.14)
	var tw_bg := create_tween().set_parallel(true)
	tw_bg.tween_property(bg, "modulate:a", 1.0, 0.45)
	tw_bg.tween_property(bg, "scale", Vector2.ONE, 3.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	var grad := UIKit.gradient(Color(0.0, 0.01, 0.03, 0.80), Color(0.0, 0.01, 0.03, 0.06), false)
	_root.add_child(grad)
	grad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# 冲击波 shader（置于动态立绘与标题之下，避免高光冲淡文字与人物轮廓）
	var sr := ColorRect.new()
	sr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sr.color = Color(1, 1, 1, 1)
	_root.add_child(sr)
	sr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://assets/shaders/shockwave.gdshader")
	_mat.set_shader_parameter("u_size", _sz)
	_mat.set_shader_parameter("u_center", Vector2(0.56, 0.50))
	_mat.set_shader_parameter("u_color", Vector3(_accent.r, _accent.g, _accent.b))
	_mat.set_shader_parameter("u_progress", 0.0)
	_mat.set_shader_parameter("u_intensity", 1.0)
	sr.material = _mat

	# 角色动态奥义立绘（四层纵深：灵压速度线 + 双残影回声 + 护脸风动流光 Shader + 前景专属粒子）
	_portrait_actor = UltPortraitActor.new()
	_portrait_actor.name = "UltPortraitActor"
	_portrait_actor.position = Vector2(_sz.x * 0.45, _sz.y * 0.06)
	_portrait_actor.set_manual_tick(true)
	_root.add_child(_portrait_actor)
	_portrait_actor.setup(hero_key, Vector2(_sz.x * 0.50, _sz.y * 0.88), 3.45, true, false)

	# 左侧装饰条
	var bar := ColorRect.new()
	bar.color = Color(_accent.r, _accent.g, _accent.b, 0.9)
	bar.position = Vector2(54, _sz.y * 0.255)
	bar.size = Vector2(6, _sz.y * 0.30)
	_root.add_child(bar)
	bar.modulate.a = 0.0
	create_tween().tween_property(bar, "modulate:a", 1.0, 0.3).set_delay(0.35)

	var sub := UIKit.label("奥义 · %s" % meta["short"], 19, Color(1, 1, 1, 0.88))
	sub.position = Vector2(78, _sz.y * 0.22)
	sub.add_theme_color_override("font_shadow_color", Color(0.0, 0.02, 0.03, 0.92))
	sub.add_theme_constant_override("shadow_offset_x", 2)
	sub.add_theme_constant_override("shadow_offset_y", 2)
	_root.add_child(sub)
	sub.modulate.a = 0.0
	create_tween().tween_property(sub, "modulate:a", 1.0, 0.3).set_delay(0.4)

	_name_label = UIKit.title(str(meta["ult"]), 52, Color(1, 1, 1))
	_name_label.position = Vector2(78, _sz.y * 0.265)
	_name_label.size = Vector2(_sz.x * 0.5, 80)
	_name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_name_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.02, 0.03, 0.95))
	_name_label.add_theme_constant_override("shadow_offset_x", 3)
	_name_label.add_theme_constant_override("shadow_offset_y", 3)
	_name_label.modulate.a = 0.0
	_root.add_child(_name_label)
	var tw_name := create_tween().set_parallel(true)
	tw_name.tween_property(_name_label, "modulate:a", 1.0, 0.32).set_delay(0.40)
	tw_name.tween_property(_name_label, "position:x", 78.0, 0.4).from(60.0).set_delay(0.40).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	_quote_label = UIKit.label("「%s」" % meta["ult_quote"], 23, _accent.lightened(0.22))
	_quote_label.position = Vector2(80, _sz.y * 0.265 + 96)
	_quote_label.size = Vector2(_sz.x * 0.48, 40)
	_quote_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.02, 0.03, 0.92))
	_quote_label.add_theme_constant_override("shadow_offset_x", 2)
	_quote_label.add_theme_constant_override("shadow_offset_y", 2)
	_quote_label.modulate.a = 0.0
	_root.add_child(_quote_label)
	create_tween().tween_property(_quote_label, "modulate:a", 1.0, 0.35).set_delay(0.62)

	_flash = ColorRect.new()
	_flash.color = Color(1, 1, 1, 0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_flash)
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# 能量粒子
	var p := CPUParticles2D.new()
	p.texture = UIKit.dot_tex(Color(1, 1, 1))
	p.position = _sz * Vector2(0.55, 0.5)
	p.amount = 70
	p.lifetime = 2.6
	p.preprocess = 0.2
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(_sz.x * 0.5, _sz.y * 0.48)
	p.gravity = Vector2(0, -30)
	p.initial_velocity_min = 10.0
	p.initial_velocity_max = 90.0
	p.spread = 180.0
	p.scale_amount_min = 0.04
	p.scale_amount_max = 0.20
	p.color = Color(_accent.r, _accent.g, _accent.b, 0.85)
	_root.add_child(p)
	p.emitting = true

	_playing = true
	_elapsed = 0.0
	_run_timeline()


func _run_timeline() -> void:
	# 0.00 - 0.55 蓄力
	await get_tree().create_timer(0.52).timeout
	if not _playing:
		return
	# 0.55 - 2.05 第一道冲击波
	impact.emit(0.55)
	var tw := create_tween()
	tw.tween_method(_set_progress, 0.0, 1.0, 1.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	create_tween().tween_method(_set_intensity, 1.0, 0.15, 1.45)
	await get_tree().create_timer(0.95).timeout
	if not _playing:
		return
	# 闪白
	var fw := create_tween()
	fw.tween_property(_flash, "color:a", 0.78, 0.06)
	fw.tween_property(_flash, "color:a", 0.0, 0.34)
	impact.emit(1.0)
	await get_tree().create_timer(0.95).timeout
	if not _playing:
		return
	# 2.42 - 3.4 第二道冲击波
	_mat.set_shader_parameter("u_progress", 0.0)
	_mat.set_shader_parameter("u_intensity", 0.9)
	var tw2 := create_tween()
	tw2.tween_method(_set_progress, 0.0, 1.0, 1.1).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	impact.emit(0.8)
	await get_tree().create_timer(0.8).timeout
	if not _playing:
		return
	var fw2 := create_tween()
	fw2.tween_property(_flash, "color:a", 0.45, 0.05)
	fw2.tween_property(_flash, "color:a", 0.0, 0.3)
	await get_tree().create_timer(0.48).timeout
	if not _playing:
		return
	# 收束
	var out := create_tween()
	out.tween_property(_root, "modulate:a", 0.0, 0.28)
	await out.finished
	_playing = false
	finished.emit()
	queue_free()


func _set_progress(v: float) -> void:
	if _mat != null:
		_mat.set_shader_parameter("u_progress", v)


func _set_intensity(v: float) -> void:
	if _mat != null:
		_mat.set_shader_parameter("u_intensity", v)


func _process(delta: float) -> void:
	if _playing:
		_elapsed += delta
		if _portrait_actor != null and is_instance_valid(_portrait_actor):
			_portrait_actor.tick(delta)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_playing = false
