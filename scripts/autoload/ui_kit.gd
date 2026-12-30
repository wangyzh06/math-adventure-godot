class_name UIKit
extends RefCounted
## 全局 UI 设计系统：统一色彩、圆角玻璃卡片、按钮、渐变与模态框。

const INK := Color(0.027, 0.043, 0.078)
const BG := Color(0.043, 0.063, 0.110)
const PANEL := Color(0.067, 0.098, 0.169)
const PANEL_2 := Color(0.086, 0.129, 0.216)
const TEXT := Color(0.933, 0.957, 1.0)
const MUTED := Color(0.624, 0.690, 0.788)
const TEAL := Color(0.369, 0.918, 0.831)
const GOLD := Color(0.984, 0.749, 0.141)
const ROSE := Color(0.984, 0.443, 0.522)
const BLUE := Color(0.376, 0.647, 0.980)
const GREEN := Color(0.290, 0.871, 0.502)
const PURPLE := Color(0.753, 0.518, 0.988)

static var _font: Font = null
static var _tex_cache: Dictionary = {}
static var _dot_cache: Dictionary = {}


static func font() -> Font:
	if _font == null:
		_font = load("res://assets/fonts/NotoSansSC-VF.ttf")
	return _font


static func tex(name: String) -> Texture2D:
	if not _tex_cache.has(name):
		var p := "res://assets/images/" + name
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


static func panel(bg: Color = Color(0.067, 0.098, 0.169, 0.86), radius: int = 20, border: Color = Color(1, 1, 1, 0.09), bw: int = 1, pad: int = 18) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", sb(bg, radius, border, bw, pad))
	return p


static func label(text: String, size: int = 18, color: Color = TEXT, wrap: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	var ls := LabelSettings.new()
	ls.font = font()
	ls.font_size = size
	ls.font_color = color
	l.label_settings = ls
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


static func title(text: String, size: int = 34, color: Color = TEXT) -> Label:
	var l := label(text, size, color)
	var ls := LabelSettings.new()
	ls.font = font()
	ls.font_size = size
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
	b.add_theme_font_size_override("font_size", font_size)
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
	b.button_down.connect(func(): _scale_to(b, 0.97, 0.06))
	b.button_up.connect(func(): _scale_to(b, 1.0, 0.08))
	return b


static func _scale_to(c: Control, s: float, dur: float) -> void:
	if not is_instance_valid(c):
		return
	c.pivot_offset = c.size * 0.5
	var tw := c.create_tween()
	tw.tween_property(c, "scale", Vector2(s, s), dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


static func clickable(c: Control, cb: Callable, hover_scale: float = 1.02) -> void:
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	c.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	c.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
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
	r.add_theme_font_size_override("normal_font_size", size)
	r.add_theme_font_size_override("bold_font_size", size)
	r.add_theme_color_override("default_color", color)
	r.add_theme_constant_override("line_separation", 6)
	if min_h > 0.0:
		r.custom_minimum_size = Vector2(0, min_h)
	return r


static func modal_shell(host: Control, title_text: String, width: int = 680, dim_alpha: float = 0.72) -> Dictionary:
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
	return {"layer": layer, "root": root, "panel": p, "body": body, "close": close_fn}


static func toast_text(text: String, color: Color = TEAL) -> void:
	GameState.toast.emit(text, color)
