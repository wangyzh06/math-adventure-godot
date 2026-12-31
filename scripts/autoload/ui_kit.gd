class_name UIKit
extends RefCounted
## 全局 UI 设计系统：统一色彩、圆角玻璃卡片、按钮、渐变与模态框。

## 新配色：墨绿底 + 杏暖高光（替代原先的深蓝墨色）
const INK := Color(0.024, 0.063, 0.055)
const BG := Color(0.043, 0.098, 0.086)
const PANEL := Color(0.071, 0.169, 0.148, 0.90)
const PANEL_2 := Color(0.098, 0.216, 0.188, 0.92)
const TEXT := Color(0.949, 0.984, 0.969)
const MUTED := Color(0.729, 0.839, 0.808)
const TEAL := Color(0.404, 0.902, 0.784)
const GOLD := Color(1.0, 0.780, 0.427)
const ROSE := Color(1.0, 0.569, 0.643)
const BLUE := Color(0.529, 0.749, 1.0)
const GREEN := Color(0.486, 0.902, 0.616)
const PURPLE := Color(0.790, 0.639, 0.976)

const FONT_SCALE := 1.28

static var _font: Font = null
static var _font_cache: Dictionary = {}
static var _tex_cache: Dictionary = {}
static var _dot_cache: Dictionary = {}
static var _cloud_tex: ImageTexture = null


static func cloud_texture() -> Texture2D:
	## 运行时生成云朵形底纹（多圆并集 + 软边），供 StyleBoxTexture 九宫格拉伸与染色。
	if _cloud_tex != null:
		return _cloud_tex
	var s := 200
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	img.fill(Color(1, 1, 1, 0))
	var lobes := [
		Vector3(0.50, 0.54, 0.38),
		Vector3(0.27, 0.46, 0.23),
		Vector3(0.73, 0.46, 0.23),
		Vector3(0.34, 0.70, 0.24),
		Vector3(0.66, 0.70, 0.24),
		Vector3(0.18, 0.62, 0.17),
		Vector3(0.82, 0.62, 0.17),
		Vector3(0.50, 0.30, 0.25),
		Vector3(0.38, 0.34, 0.18),
		Vector3(0.62, 0.34, 0.18),
	]
	for y in s:
		var v := (y + 0.5) / float(s)
		for x in s:
			var u := (x + 0.5) / float(s)
			var a := 0.0
			for l in lobes:
				var dx: float = (u - float(l.x)) / float(l.z)
				var dy: float = (v - float(l.y)) / float(l.z)
				var d: float = sqrt(dx * dx + dy * dy)
				var cov := clampf((1.0 - d) * 7.0, 0.0, 1.0)
				if cov > a:
					a = cov
			if a > 0.0:
				img.set_pixel(x, y, Color(1, 1, 1, a))
	_cloud_tex = ImageTexture.create_from_image(img)
	return _cloud_tex


static func cloud_box(bg: Color, pad: int = 18) -> StyleBoxTexture:
	var sbx := StyleBoxTexture.new()
	sbx.texture = cloud_texture()
	sbx.modulate_color = bg
	# 不做九宫格：整块云形随尺寸拉伸，保证任何大小都是有机轮廓（不会退化成矩形）
	sbx.texture_margin_left = 0
	sbx.texture_margin_right = 0
	sbx.texture_margin_top = 0
	sbx.texture_margin_bottom = 0
	sbx.set_content_margin_all(pad)
	sbx.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	sbx.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	return sbx


static func fs(size: int) -> int:
	return int(round(float(size) * FONT_SCALE))


static func font() -> Font:
	return font_weighted(620)


static func font_weighted(weight: int) -> Font:
	## 可变字体按字重取实例：默认 620 让中文在小字号下不发虚。
	if _font_cache.has(weight):
		return _font_cache[weight]
	if _font == null:
		_font = load("res://assets/fonts/NotoSansSC-VF.ttf")
	var out: Font = _font
	if _font != null and _font is FontFile:
		var fv := FontVariation.new()
		fv.base_font = _font
		# OpenType 'wght' 标签字面值（TextServer.name_to_tag 在 4.8 非静态）
		fv.variation_opentype = {0x77676874: weight}
		fv.variation_embolden = 0.30
		out = fv
	_font_cache[weight] = out
	return out


static func font_title() -> Font:
	return font_weighted(760)


static func tex(name: String) -> Texture2D:
	if not _tex_cache.has(name):
		var p := name if name.begins_with("res://") else "res://assets/images/" + name
		if ResourceLoader.exists(p):
			_tex_cache[name] = load(p)
		else:
			_tex_cache[name] = null
	return _tex_cache[name]


static func sb(bg: Color, radius: int = 18, border: Color = Color(1, 1, 1, 0.08), bw: int = 1, pad: int = 16) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	s.set_border_width_all(bw)
	s.border_color = border
	s.set_content_margin_all(pad)
	s.anti_aliasing = true
	return s


static func add_material(additive: bool = true) -> CanvasItemMaterial:
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD if additive else CanvasItemMaterial.BLEND_MODE_MIX
	return m


static func key_sb(bg: Color, radius: int = 14, border: Color = Color(1, 1, 1, 0.12), bw: int = 1,
		depth: int = 4, pad_x: int = 10, pad_y: int = 14, shadow_off: int = 4,
		shadow_color: Color = Color(0, 0, 0, 0.4)) -> StyleBoxFlat:
	## 实体键帽样式：底部有厚度阴影，按下时 depth 变小 → 键帽下沉。
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	s.set_border_width_all(bw)
	s.border_color = border
	s.content_margin_left = pad_x
	s.content_margin_right = pad_x
	s.content_margin_top = maxi(0, pad_y - depth)
	s.content_margin_bottom = pad_y + depth
	s.shadow_size = maxi(1, shadow_off)
	s.shadow_color = shadow_color
	s.shadow_offset = Vector2(0, depth)
	s.anti_aliasing = true
	return s


static func _bind_center_pivot(c: Control) -> void:
	if not is_instance_valid(c):
		return
	c.pivot_offset = c.size * 0.5


static func pulse_button(b: BaseButton, accent: Color = TEAL, sfx_name: String = "click") -> void:
	## 键盘/快捷键触发按钮时，模拟一次真实按压反馈。
	if not is_instance_valid(b) or b.disabled:
		return
	b.pivot_offset = b.size * 0.5
	var tw := b.create_tween()
	tw.tween_property(b, "scale", Vector2(0.93, 0.93), 0.05)
	tw.tween_property(b, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	ripple(b, accent)
	AudioManager.play_sfx(sfx_name, randf_range(0.96, 1.06), -3.0)
	if GameState.haptics_enabled:
		Input.vibrate_handheld(8)


static func panel(bg: Color = Color(0.067, 0.098, 0.169, 0.86), radius: int = 20, border: Color = Color(1, 1, 1, 0.09), bw: int = 1, pad: int = 18) -> PanelContainer:
	var p := PanelContainer.new()
	# 云朵形软边底纹，无黑边描边；radius/border/bw 仅为兼容旧调用签名
	p.add_theme_stylebox_override("panel", cloud_box(bg, pad))
	return p


static func label(text: String, size: int = 18, color: Color = TEXT, wrap: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	var ls := LabelSettings.new()
	ls.font = font_weighted(640 if size <= 16 else 620)
	ls.font_size = fs(size)
	ls.font_color = color
	ls.shadow_size = 2
	ls.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	ls.shadow_offset = Vector2(0, 1)
	l.label_settings = ls
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


static func title(text: String, size: int = 34, color: Color = TEXT) -> Label:
	var l := label(text, size, color)
	var ls := LabelSettings.new()
	ls.font = font_title()
	ls.font_size = fs(size)
	ls.font_color = color
	ls.outline_size = 8
	ls.outline_color = Color(0.0, 0.0, 0.0, 0.55)
	ls.shadow_size = 10
	ls.shadow_color = Color(0.0, 0.0, 0.0, 0.35)
	ls.shadow_offset = Vector2(0, 4)
	l.label_settings = ls
	return l


static func button(text: String, accent: Color = TEAL, filled: bool = false, font_size: int = 18, min_h: int = 50) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.custom_minimum_size = Vector2(0, min_h)
	b.add_theme_font_override("font", font())
	b.add_theme_font_size_override("font_size", fs(font_size))
	var normal: StyleBoxFlat
	var hover: StyleBoxFlat
	var pressed: StyleBoxFlat
	if filled:
		normal = sb(accent, 14, accent.lightened(0.25), 1, 10)
		hover = sb(accent.lightened(0.14), 14, accent.lightened(0.5), 2, 10)
		pressed = sb(accent.darkened(0.12), 14, accent, 1, 10)
		b.add_theme_color_override("font_color", Color(0.03, 0.06, 0.10))
		b.add_theme_color_override("font_hover_color", Color(0.03, 0.06, 0.10))
		b.add_theme_color_override("font_pressed_color", Color(0.03, 0.06, 0.10))
		b.add_theme_color_override("font_disabled_color", Color(0.03, 0.06, 0.10, 0.45))
	else:
		normal = sb(Color(accent.r, accent.g, accent.b, 0.10), 14, Color(accent.r, accent.g, accent.b, 0.35), 1, 10)
		hover = sb(Color(accent.r, accent.g, accent.b, 0.22), 14, Color(accent.r, accent.g, accent.b, 0.85), 1, 10)
		pressed = sb(Color(accent.r, accent.g, accent.b, 0.32), 14, accent, 1, 10)
		b.add_theme_color_override("font_color", accent.lightened(0.18))
		b.add_theme_color_override("font_hover_color", Color(1, 1, 1))
		b.add_theme_color_override("font_pressed_color", Color(1, 1, 1))
		b.add_theme_color_override("font_disabled_color", Color(0.55, 0.60, 0.68, 0.55))
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("disabled", sb(Color(0.12, 0.15, 0.21, 0.7), 14, Color(1, 1, 1, 0.06), 1, 10))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.mouse_entered.connect(func():
		if not b.disabled:
			_scale_to(b, 1.035, 0.10)
	)
	b.mouse_exited.connect(func(): _scale_to(b, 1.0, 0.10))
	b.button_down.connect(func():
		_scale_to(b, 0.94, 0.05)
		AudioManager.play_sfx("click", randf_range(0.96, 1.06))
		if GameState.haptics_enabled:
			Input.vibrate_handheld(8)
	)
	b.button_up.connect(func(): _scale_to(b, 1.0, 0.12))
	return b


static func _scale_to(c: Control, s: float, dur: float) -> void:
	if not is_instance_valid(c):
		return
	c.pivot_offset = c.size * 0.5
	var tw := c.create_tween()
	tw.tween_property(c, "scale", Vector2(s, s), dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


static func pop(c: Control, amount: float = 1.12) -> void:
	if not is_instance_valid(c):
		return
	c.pivot_offset = c.size * 0.5
	var tw := c.create_tween()
	tw.tween_property(c, "scale", Vector2(amount, amount), 0.06)
	tw.tween_property(c, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static func ripple(btn: BaseButton, accent: Color = TEAL) -> void:
	if not is_instance_valid(btn) or btn.size.x <= 1.0:
		return
	var dot := TextureRect.new()
	dot.texture = dot_tex(accent)
	dot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dot.stretch_mode = TextureRect.STRETCH_SCALE
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var start_size := 18.0
	dot.size = Vector2(start_size, start_size)
	dot.position = btn.size * 0.5 - Vector2(start_size, start_size) * 0.5
	dot.modulate = Color(1, 1, 1, 0.85)
	btn.add_child(dot)
	var end_size := btn.size * 1.5
	var tw := dot.create_tween().set_parallel(true)
	tw.tween_property(dot, "size", end_size, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(dot, "position", btn.size * 0.5 - end_size * 0.5, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(dot, "modulate:a", 0.0, 0.28)
	tw.chain().tween_callback(dot.queue_free)


static func tap_feedback(b: BaseButton, accent: Color = TEAL, with_ripple: bool = true) -> void:
	b.button_down.connect(func():
		if b.disabled:
			return
		_scale_to(b, 0.92, 0.05)
		AudioManager.play_sfx("click", randf_range(0.96, 1.06))
		if GameState.haptics_enabled:
			Input.vibrate_handheld(8)
		if with_ripple:
			ripple(b, accent)
	)
	b.button_up.connect(func(): _scale_to(b, 1.0, 0.12))


static func key_button(text: String, accent: Color = Color(0.75, 0.86, 1.0), font_size: int = 20, min_h: int = 46) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.custom_minimum_size = Vector2(0, min_h)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_vertical = Control.SIZE_EXPAND_FILL
	b.add_theme_font_override("font", font())
	b.add_theme_font_size_override("font_size", fs(font_size))
	b.add_theme_stylebox_override("normal", sb(Color(0.085, 0.125, 0.205, 0.95), 12, Color(1, 1, 1, 0.09), 1, 2))
	b.add_theme_stylebox_override("hover", sb(Color(accent.r * 0.45, accent.g * 0.45, accent.b * 0.45, 0.98), 12, Color(accent.r, accent.g, accent.b, 0.75), 1, 2))
	b.add_theme_stylebox_override("pressed", sb(Color(accent.r, accent.g, accent.b, 0.42), 12, accent, 2, 2))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_color_override("font_color", Color(0.93, 0.96, 1.0))
	b.add_theme_color_override("font_hover_color", Color(1, 1, 1))
	b.add_theme_color_override("font_pressed_color", Color(1, 1, 1))
	tap_feedback(b, accent, true)
	return b


static func clickable(c: Control, cb: Callable, hover_scale: float = 1.02) -> void:
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	c.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	c.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			AudioManager.play_sfx("click", randf_range(0.96, 1.06))
			if GameState.haptics_enabled:
				Input.vibrate_handheld(8)
			cb.call()
			c.accept_event()
	)
	c.mouse_entered.connect(func(): _scale_to(c, hover_scale, 0.12))
	c.mouse_exited.connect(func(): _scale_to(c, 1.0, 0.12))


static func pill(text: String, color: Color = TEAL, size: int = 15) -> PanelContainer:
	var p := PanelContainer.new()
	var s := sb(Color(color.r, color.g, color.b, 0.14), 999, Color(color.r, color.g, color.b, 0.42), 1, 0)
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 5
	s.content_margin_bottom = 5
	p.add_theme_stylebox_override("panel", s)
	p.add_child(label(text, size, color.lightened(0.15)))
	return p


static func progress(value: float, max_value: float, color: Color, height: int = 10, show_text: bool = false) -> ProgressBar:
	var pb := ProgressBar.new()
	pb.max_value = max_value
	pb.value = clampf(value, 0.0, max_value)
	pb.show_percentage = show_text
	pb.custom_minimum_size = Vector2(0, height)
	pb.add_theme_stylebox_override("background", sb(Color(1, 1, 1, 0.08), height / 2, Color(0, 0, 0, 0), 0, 0))
	pb.add_theme_stylebox_override("fill", sb(color, height / 2, Color(1, 1, 1, 0.0), 0, 0))
	pb.add_theme_font_override("font", font())
	pb.add_theme_font_size_override("font_size", max(10, height - 2))
	return pb


static func divider(color: Color = Color(1, 1, 1, 0.08), h: int = 1) -> ColorRect:
	var r := ColorRect.new()
	r.color = color
	r.custom_minimum_size = Vector2(0, h)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static func spacer(w: float = 0.0, h: float = 0.0) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(w, h)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func cover(parent: Control, name: String, dim: float = 0.0) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex(name)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(t)
	t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if dim > 0.0:
		var d := ColorRect.new()
		d.color = Color(0.02, 0.03, 0.06, dim)
		d.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parent.add_child(d)
		d.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return t


static func gradient(c1: Color, c2: Color, vertical: bool = true) -> TextureRect:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 1.0])
	g.colors = PackedColorArray([c1, c2])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = 64
	gt.height = 64
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1) if vertical else Vector2(1, 0)
	var t := TextureRect.new()
	t.texture = gt
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


static func overlay_gradient(parent: Control, c1: Color, c2: Color, vertical: bool = true) -> TextureRect:
	var t := gradient(c1, c2, vertical)
	parent.add_child(t)
	t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return t


static func dot_tex(color: Color = Color(1, 1, 1, 1), size: int = 64) -> GradientTexture2D:
	var key := "%s_%d" % [color.to_html(true), size]
	if _dot_cache.has(key):
		return _dot_cache[key]
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	g.colors = PackedColorArray([Color(color.r, color.g, color.b, 1.0), Color(color.r, color.g, color.b, 0.45), Color(color.r, color.g, color.b, 0.0)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = size
	gt.height = size
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	_dot_cache[key] = gt
	return gt


static func glow(parent: Control, color: Color, size_px: float, center: Vector2, strength: float = 0.55) -> TextureRect:
	var t := TextureRect.new()
	t.texture = dot_tex(color)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.modulate = Color(1, 1, 1, strength)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(t)
	t.position = center - Vector2(size_px, size_px) * 0.5
	t.size = Vector2(size_px, size_px)
	return t


static func hbox(sep: int = 10) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	return h


static func vbox(sep: int = 10) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v


static func margin(left: int, top: int, right: int, bottom: int) -> MarginContainer:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", left)
	m.add_theme_constant_override("margin_top", top)
	m.add_theme_constant_override("margin_right", right)
	m.add_theme_constant_override("margin_bottom", bottom)
	return m


static func scroll_view() -> ScrollContainer:
	## 统一滚动容器：仅纵向、带死区、可被全局拖拽滚动接管。
	var s := ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	s.scroll_deadzone = 6
	s.follow_focus = false
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return s


static func full(c: Control) -> void:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.grow_horizontal = Control.GROW_DIRECTION_BOTH
	c.grow_vertical = Control.GROW_DIRECTION_BOTH


static func rich(text: String, size: int = 18, color: Color = TEXT, min_h: float = 0.0) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.text = text
	r.fit_content = false
	r.scroll_active = true
	r.mouse_filter = Control.MOUSE_FILTER_PASS
	r.add_theme_font_override("normal_font", font())
	r.add_theme_font_override("bold_font", font())
	r.add_theme_font_size_override("normal_font_size", fs(size))
	r.add_theme_font_size_override("bold_font_size", fs(size))
	r.add_theme_color_override("default_color", color)
	r.add_theme_constant_override("line_separation", 6)
	if min_h > 0.0:
		r.custom_minimum_size = Vector2(0, min_h)
	return r


static func modal_shell(host: Control, title_text: String, width: int = 680, dim_alpha: float = 0.72,
		key: String = "") -> Dictionary:
	## key 非空时，同一 host 上同 key 的旧弹层会先被释放，避免连点叠加；
	## 弹层释放后自动清理登记，调用方可用 host.has_meta("__modal_"+key) 判断是否仍有弹窗。
	var meta_name := ""
	if key != "":
		meta_name = "__modal_" + key
		if host.has_meta(meta_name):
			var prev = host.get_meta(meta_name)
			if is_instance_valid(prev):
				prev.queue_free()
			host.remove_meta(meta_name)
	var layer := CanvasLayer.new()
	layer.layer = 60
	host.add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.01, 0.03, dim_alpha)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var p := panel(Color(0.055, 0.082, 0.145, 0.98), 24, Color(1, 1, 1, 0.12), 1, 24)
	p.custom_minimum_size = Vector2(width, 0)
	center.add_child(p)
	var v := vbox(14)
	p.add_child(v)
	var head := hbox(10)
	v.add_child(head)
	var t := title(title_text, 26, TEXT)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	var close_btn := button("关闭", MUTED, false, 14, 36)
	close_btn.custom_minimum_size = Vector2(76, 36)
	head.add_child(close_btn)
	v.add_child(divider())
	var body := vbox(12)
	v.add_child(body)
	var close_fn := func():
		if is_instance_valid(layer):
			layer.queue_free()
	close_btn.pressed.connect(close_fn)
	p.modulate.a = 0.0
	p.scale = Vector2(0.94, 0.94)
	p.pivot_offset = p.size * 0.5
	var tw := p.create_tween().set_parallel(true)
	tw.tween_property(p, "modulate:a", 1.0, 0.16)
	tw.tween_property(p, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if meta_name != "":
		host.set_meta(meta_name, layer)
		var mn := meta_name
		layer.tree_exited.connect(func():
			if is_instance_valid(host) and host.has_meta(mn) and host.get_meta(mn) == layer:
				host.remove_meta(mn)
		)
	return {"layer": layer, "root": root, "panel": p, "body": body, "close": close_fn}


static func toast_text(text: String, color: Color = TEAL) -> void:
	GameState.toast.emit(text, color)
