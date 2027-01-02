class_name GateTouchControls
extends CanvasLayer
## 多点触控层（磨砂玉石质感）：基于 event.index 独立追踪左摇杆与右侧 4 键（跃 / 攻 / 闪 / 决），
## 按钮内置简洁矢量图标（羽翼/刃弧/疾风/灵印），满灵力时「决」键流光脉冲；命中控件时消费事件防穿透。

const JOY_BASE_RADIUS: float = 81.0
const JOY_KNOB_RADIUS: float = 36.0
const SLASH_DIAMETER: float = 126.0
const AUX_DIAMETER: float = 108.0

var _root: Control
var _joy_finger: int = -1
var _joy_base_center: Vector2 = Vector2(132, 588)
var _joy_center: Vector2 = Vector2(132, 588)
var _joy_vec: Vector2 = Vector2.ZERO
var _btn_fingers: Dictionary = {} # finger_index -> btn_id
var _btn_rects: Dictionary = {}   # btn_id -> dict
var _btn_just_pressed: Dictionary = {}
var _spirit_ratio: float = 0.0
var _art_ready: bool = false
var _finisher_ready: bool = false
var _dash_cd_ratio: float = 0.0
var _slash_cd_ratio: float = 0.0
var _safe_left: float = 24.0
var _safe_right: float = 24.0
var _safe_bottom: float = 20.0
var _t: float = 0.0
var _canvas: Control


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_canvas = Control.new()
	_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_controls)
	_root.add_child(_canvas)
	_btn_rects = {
		"jump": {"center": Vector2.ZERO, "r": AUX_DIAMETER * 0.5, "label": "跃", "icon": "wing", "color": GateArt.CYAN, "held": false, "scale": 1.0},
		"slash": {"center": Vector2.ZERO, "r": SLASH_DIAMETER * 0.5, "label": "攻", "icon": "blade", "color": GateArt.GOLD, "held": false, "scale": 1.0},
		"dash": {"center": Vector2.ZERO, "r": AUX_DIAMETER * 0.5, "label": "闪", "icon": "wind", "color": GateArt.ICE_BLUE, "held": false, "scale": 1.0},
		"art": {"center": Vector2.ZERO, "r": AUX_DIAMETER * 0.5, "label": "决", "icon": "seal", "color": GateArt.ROSE, "held": false, "scale": 1.0},
	}
	_compute_layout()
	get_viewport().size_changed.connect(_compute_layout)


func _compute_layout() -> void:
	var vp: Vector2 = get_viewport().get_visible_rect().size
	_safe_left = 24.0
	_safe_right = 24.0
	_safe_bottom = 18.0
	if OS.has_feature("mobile") or OS.get_name() == "Android" or OS.get_name() == "iOS":
		var win: Vector2i = DisplayServer.window_get_size()
		var safe: Rect2i = DisplayServer.get_display_safe_area()
		if win.x > 0 and win.y > 0 and safe.size.x > 0 and safe.size.y > 0:
			var sx: float = vp.x / float(win.x)
			var sy: float = vp.y / float(win.y)
			_safe_left = maxf(24.0, float(safe.position.x) * sx + 12.0)
			_safe_right = maxf(24.0, float(win.x - safe.end.x) * sx + 12.0)
			_safe_bottom = maxf(18.0, float(win.y - safe.end.y) * sy + 10.0)
	_joy_base_center = Vector2(_safe_left + 108.0, vp.y - _safe_bottom - 94.0)
	_joy_center = _joy_base_center
	var rx: float = vp.x - _safe_right
	var by: float = vp.y - _safe_bottom
	# 放大舒适弧形错落布局（主「攻」126px，辅「跃/闪/决」108px，互不重叠且保留安全区边距）
	(_btn_rects["slash"] as Dictionary)["center"] = Vector2(rx - 196.0, by - 68.0)
	(_btn_rects["jump"] as Dictionary)["center"] = Vector2(rx - 58.0, by - 60.0)
	(_btn_rects["dash"] as Dictionary)["center"] = Vector2(rx - 74.0, by - 186.0)
	(_btn_rects["art"] as Dictionary)["center"] = Vector2(rx - 208.0, by - 206.0)
	if _canvas != null:
		_canvas.queue_redraw()


func set_hud_state(spirit_ratio: float, can_art: bool, finisher_ready: bool, dash_cd_ratio: float = 0.0, slash_cd_ratio: float = 0.0) -> void:
	var new_r: float = clampf(spirit_ratio, 0.0, 1.0)
	var new_dc: float = clampf(dash_cd_ratio, 0.0, 1.0)
	var new_sc: float = clampf(slash_cd_ratio, 0.0, 1.0)
	var changed: bool = absf(new_r - _spirit_ratio) > 0.002 or can_art != _art_ready or finisher_ready != _finisher_ready or absf(new_dc - _dash_cd_ratio) > 0.01 or absf(new_sc - _slash_cd_ratio) > 0.01
	_spirit_ratio = new_r
	_art_ready = can_art
	_finisher_ready = finisher_ready
	_dash_cd_ratio = new_dc
	_slash_cd_ratio = new_sc
	var ad: Dictionary = _btn_rects["art"] as Dictionary
	ad["label"] = "决"
	ad["color"] = GateArt.GOLD if finisher_ready else (GateArt.CYAN if can_art else Color(0.62, 0.72, 0.76))
	if changed and _canvas != null:
		_canvas.queue_redraw()


func get_move_axis() -> float:
	if absf(_joy_vec.x) < 0.16:
		return 0.0
	return clampf(_joy_vec.x, -1.0, 1.0)


func is_down_held() -> bool:
	return _joy_vec.y > 0.50


func is_button_held(btn_id: String) -> bool:
	if not _btn_rects.has(btn_id):
		return false
	var d: Dictionary = _btn_rects[btn_id] as Dictionary
	return bool(d.get("held", false))


func consume_just_pressed(btn_id: String) -> bool:
	var val: bool = bool(_btn_just_pressed.get(btn_id, false))
	_btn_just_pressed[btn_id] = false
	return val


func reset_all() -> void:
	_joy_finger = -1
	_joy_vec = Vector2.ZERO
	_joy_center = _joy_base_center
	_btn_fingers.clear()
	for k in _btn_rects.keys():
		var d: Dictionary = _btn_rects[k] as Dictionary
		d["held"] = false
		d["scale"] = 1.0
	_btn_just_pressed.clear()
	if _canvas != null:
		_canvas.queue_redraw()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch:
		var te: InputEventScreenTouch = event as InputEventScreenTouch
		var consumed: bool = false
		if te.pressed:
			consumed = _handle_touch_down(te.index, te.position)
		else:
			consumed = _handle_touch_up(te.index)
		if consumed:
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		var de: InputEventScreenDrag = event as InputEventScreenDrag
		if _handle_touch_drag(de.index, de.position):
			get_viewport().set_input_as_handled()


func _handle_touch_down(idx: int, pos: Vector2) -> bool:
	for k in _btn_rects.keys():
		var id: String = String(k)
		var d: Dictionary = _btn_rects[id] as Dictionary
		var c: Vector2 = d["center"] as Vector2
		var r: float = float(d["r"]) * 1.18
		if pos.distance_to(c) <= r:
			_btn_fingers[idx] = id
			d["held"] = true
			_btn_just_pressed[id] = true
			if GameState.haptics_enabled:
				Input.vibrate_handheld(10)
			if _canvas != null:
				_canvas.queue_redraw()
			return true
	var vp: Vector2 = get_viewport().get_visible_rect().size
	if _joy_finger == -1 and pos.x < vp.x * 0.48 and pos.y > vp.y * 0.28:
		_joy_finger = idx
		# 舒适动态微调：摇杆盘轻柔贴合落指点（限制在左半安全区内）
		_joy_center = Vector2(
			clampf(pos.x, _safe_left + JOY_BASE_RADIUS * 0.85, vp.x * 0.34),
			clampf(pos.y, vp.y * 0.56, vp.y - _safe_bottom - JOY_BASE_RADIUS * 0.85)
		)
		_update_joy(pos)
		return true
	return false


func _handle_touch_drag(idx: int, pos: Vector2) -> bool:
	if idx == _joy_finger:
		_update_joy(pos)
		return true
	if _btn_fingers.has(idx):
		return true
	return false


func _handle_touch_up(idx: int) -> bool:
	if idx == _joy_finger:
		_joy_finger = -1
		_joy_vec = Vector2.ZERO
		_joy_center = _joy_base_center
		if _canvas != null:
			_canvas.queue_redraw()
		return true
	elif _btn_fingers.has(idx):
		var id: String = String(_btn_fingers[idx])
		_btn_fingers.erase(idx)
		if _btn_rects.has(id):
			var still_held: bool = false
			for fkey in _btn_fingers.keys():
				if String(_btn_fingers[fkey]) == id:
					still_held = true
					break
			var d: Dictionary = _btn_rects[id] as Dictionary
			d["held"] = still_held
		if _canvas != null:
			_canvas.queue_redraw()
		return true
	return false


func _update_joy(pos: Vector2) -> void:
	var diff: Vector2 = pos - _joy_center
	var dist: float = diff.length()
	if dist > JOY_BASE_RADIUS:
		diff = diff / dist * JOY_BASE_RADIUS
	_joy_vec = diff / JOY_BASE_RADIUS
	if _canvas != null:
		_canvas.queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	var dirty: bool = _finisher_ready
	for k in _btn_rects.keys():
		var d: Dictionary = _btn_rects[k] as Dictionary
		var target_sc: float = 0.89 if bool(d["held"]) else 1.0
		var cur_sc: float = float(d["scale"])
		var nxt_sc: float = lerpf(cur_sc, target_sc, minf(1.0, delta * 24.0))
		if absf(nxt_sc - cur_sc) > 0.002:
			d["scale"] = nxt_sc
			dirty = true
	if dirty and _canvas != null:
		_canvas.queue_redraw()


func _draw_controls() -> void:
	if _canvas == null:
		return
	var font_obj: Font = UIKit.font()
	# 左虚拟摇杆（国风玉石鎏金盘 + 四向三角刻度 + 方向高亮弧）
	_canvas.draw_circle(_joy_center + Vector2(0, 5), JOY_BASE_RADIUS + 3.0, Color(0.0, 0.0, 0.0, 0.42))
	_canvas.draw_circle(_joy_center, JOY_BASE_RADIUS, Color(0.055, 0.135, 0.128, 0.62))
	_canvas.draw_circle(_joy_center, JOY_BASE_RADIUS * 0.72, Color(0.11, 0.28, 0.26, 0.26))
	_canvas.draw_arc(_joy_center, JOY_BASE_RADIUS - 4.0, 0.0, TAU, 44, Color(0.015, 0.04, 0.04, 0.56), 7.5, true)
	_canvas.draw_arc(_joy_center, JOY_BASE_RADIUS, 0.0, TAU, 44, Color(GateArt.GOLD.r, GateArt.GOLD.g, GateArt.GOLD.b, 0.60), 2.8, true)
	_canvas.draw_arc(_joy_center, JOY_BASE_RADIUS - 8.5, 0.0, TAU, 44, Color(GateArt.CYAN.r, GateArt.CYAN.g, GateArt.CYAN.b, 0.46), 1.8, true)
	_canvas.draw_arc(_joy_center, JOY_BASE_RADIUS - 12.0, -PI * 0.85, -PI * 0.15, 20, Color(1.0, 1.0, 1.0, 0.20), 2.0, true)
	# 方向高亮指示弧
	if _joy_vec.length() > 0.22:
		var ang: float = _joy_vec.angle()
		_canvas.draw_arc(_joy_center, JOY_BASE_RADIUS - 2.0, ang - 0.55, ang + 0.55, 16, GateArt.CYAN, 5.0, true)
	# 下蹲区提示弧
	_canvas.draw_arc(_joy_center, JOY_BASE_RADIUS - 5.5, PI * 0.28, PI * 0.72, 16, Color(GateArt.GOLD.r, GateArt.GOLD.g, GateArt.GOLD.b, 0.84 if is_down_held() else 0.48), 4.0, true)
	# 四向三角刻度提示
	var dirs: Array[Vector2] = [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]
	for d_vec in dirs:
		var lit: bool = (_joy_vec.dot(d_vec) > 0.35)
		var tc: Color = GateArt.GOLD if (lit and d_vec.y > 0.5) else (GateArt.CYAN if lit else Color(0.76, 0.90, 0.88, 0.52))
		var tip: Vector2 = _joy_center + d_vec * (JOY_BASE_RADIUS - 10.0)
		var nrm := Vector2(-d_vec.y, d_vec.x)
		_canvas.draw_colored_polygon(PackedVector2Array([
			tip, tip - d_vec * 8.0 + nrm * 5.0, tip - d_vec * 8.0 - nrm * 5.0,
		]), tc)
	var knob_pos: Vector2 = _joy_center + _joy_vec * (JOY_BASE_RADIUS * 0.56)
	_canvas.draw_circle(knob_pos + Vector2(0, 4), JOY_KNOB_RADIUS + 1.0, Color(0.0, 0.0, 0.0, 0.42))
	_canvas.draw_circle(knob_pos, JOY_KNOB_RADIUS, Color(0.20, 0.48, 0.45, 0.86 if _joy_finger != -1 else 0.68))
	_canvas.draw_circle(knob_pos, JOY_KNOB_RADIUS * 0.66, Color(0.42, 0.80, 0.74, 0.30))
	_canvas.draw_arc(knob_pos, JOY_KNOB_RADIUS, 0.0, TAU, 32, Color(GateArt.GOLD.r, GateArt.GOLD.g, GateArt.GOLD.b, 0.76), 2.4, true)
	_canvas.draw_arc(knob_pos, JOY_KNOB_RADIUS - 4.0, 0.0, TAU, 28, Color(GateArt.PAPER_WHITE.r, GateArt.PAPER_WHITE.g, GateArt.PAPER_WHITE.b, 0.58), 1.6, true)
	_canvas.draw_circle(knob_pos + Vector2(-7, -8), 9.0, Color(1.0, 1.0, 1.0, 0.22))

	# 右侧 4 个国风玉石鎏金浮雕双环按键（跃 / 攻 / 闪 / 决）
	for k in _btn_rects.keys():
		var id: String = String(k)
		var d: Dictionary = _btn_rects[id] as Dictionary
		var c: Vector2 = d["center"] as Vector2
		var sc: float = float(d["scale"])
		var r: float = float(d["r"]) * sc
		var col: Color = d["color"] as Color
		var held: bool = bool(d["held"])
		var active_ok: bool = (id != "art") or _art_ready
		var rim_outer: Color = GateArt.GOLD if (id == "art" and _finisher_ready) else col.lerp(GateArt.GOLD, 0.35)
		# 满灵力「决」键金色流光脉冲
		if id == "art" and _finisher_ready:
			var pulse: float = 0.5 + 0.5 * sin(_t * 8.5)
			_canvas.draw_circle(c, r + 10.0 + pulse * 6.0, Color(GateArt.GOLD.r, GateArt.GOLD.g, GateArt.GOLD.b, 0.14 + pulse * 0.10))
			_canvas.draw_arc(c, r + 5.0 + pulse * 6.0, 0.0, TAU, 40, Color(GateArt.GOLD.r, GateArt.GOLD.g, GateArt.GOLD.b, 0.45 + pulse * 0.45), 4.2, true)
			_canvas.draw_arc(c, r + 2.0, _t * 3.0, _t * 3.0 + PI * 0.80, 24, GateArt.PAPER_WHITE, 2.8, true)
		# 外投影
		_canvas.draw_circle(c + Vector2(0, 5), r + 2.5, Color(0.0, 0.0, 0.0, 0.46))
		# 玉石径向渐变底（暗玉外缘 + 柔玉内核）
		var jade_base: Color = Color(col.r * 0.16 + 0.045, col.g * 0.22 + 0.095, col.b * 0.20 + 0.088, 0.88 if held else (0.76 if active_ok else 0.52))
		_canvas.draw_circle(c, r, jade_base)
		_canvas.draw_circle(c + Vector2(0, -r * 0.10), r * 0.72, Color(col.r, col.g, col.b, 0.14 if active_ok else 0.05))
		# 加厚内浮雕阴影 + 顶部弧形玉光
		_canvas.draw_arc(c, r - 4.5, 0.0, TAU, 40, Color(0.01, 0.03, 0.03, 0.58), 7.5, true)
		_canvas.draw_arc(c, r - 9.0, -PI * 0.82, -PI * 0.18, 20, Color(1.0, 1.0, 1.0, 0.26 if active_ok else 0.10), 3.0, true)
		# 鎏金玉石双环微光描边
		_canvas.draw_arc(c, r, 0.0, TAU, 40, Color(rim_outer.r, rim_outer.g, rim_outer.b, 0.96 if (held or active_ok) else 0.46), 3.4 if held else 2.8, true)
		_canvas.draw_arc(c, r - 7.0, 0.0, TAU, 36, Color(GateArt.PAPER_WHITE.r, GateArt.PAPER_WHITE.g, GateArt.PAPER_WHITE.b, 0.36 if active_ok else 0.14), 1.6, true)
		# 冷却弧形进度 / 灵力蓄能弧
		if id == "art" and not _finisher_ready:
			_canvas.draw_arc(c, r - 3.0, -PI * 0.5, -PI * 0.5 + TAU * _spirit_ratio, 32, GateArt.GOLD if _art_ready else GateArt.CYAN, 4.0, true)
		elif id == "dash" and _dash_cd_ratio > 0.02:
			# 清晰扇形冷却遮罩 + 进度环
			var pie_pts := PackedVector2Array([c])
			var span_ang: float = TAU * _dash_cd_ratio
			var start_ang: float = -PI * 0.5
			var steps_p: int = maxi(6, int(ceil(_dash_cd_ratio * 24.0)))
			for si in range(steps_p + 1):
				var a_p: float = start_ang + span_ang * (float(si) / float(steps_p))
				pie_pts.append(c + Vector2(cos(a_p), sin(a_p)) * (r - 2.0))
			_canvas.draw_colored_polygon(pie_pts, Color(0.015, 0.04, 0.05, 0.62))
			_canvas.draw_arc(c, r - 3.0, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - _dash_cd_ratio), 28, Color(GateArt.ICE_BLUE.r, GateArt.ICE_BLUE.g, GateArt.ICE_BLUE.b, 0.92), 4.2, true)
		elif id == "slash" and _slash_cd_ratio > 0.05:
			_canvas.draw_arc(c, r - 3.0, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - _slash_cd_ratio), 24, Color(GateArt.GOLD.r, GateArt.GOLD.g, GateArt.GOLD.b, 0.78), 3.4, true)
		# 居中矢量图标 + 锐利汉字
		var btn_sc: float = sc * (float(d["r"]) / 46.0)
		var ic: String = String(d.get("icon", ""))
		var ic_col: Color = GateArt.PAPER_WHITE if active_ok else Color(0.75, 0.82, 0.84, 0.55)
		_draw_btn_icon(c + Vector2(0.0, -10.5 * btn_sc), ic, ic_col, col, btn_sc)
		var lbl: String = String(d["label"])
		var fsize: int = int(round(17.5 * btn_sc))
		var ts: Vector2 = font_obj.get_string_size(lbl, HORIZONTAL_ALIGNMENT_CENTER, -1, fsize)
		_canvas.draw_string(font_obj, c + Vector2(-ts.x * 0.5 + 1.0, 28.0 * btn_sc), lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, Color(0.02, 0.05, 0.05, 0.85))
		_canvas.draw_string(font_obj, c + Vector2(-ts.x * 0.5, 27.0 * btn_sc), lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, ic_col)


func _draw_btn_icon(center: Vector2, icon_name: String, fg: Color, acc: Color, sc: float) -> void:
	match icon_name:
		"wing":
			# 羽翼图标（跃）
			_canvas.draw_arc(center + Vector2(-4 * sc, 5 * sc), 13.0 * sc, -2.1, -0.35, 14, fg, 2.8 * sc, true)
			_canvas.draw_arc(center + Vector2(2 * sc, 9 * sc), 12.0 * sc, -2.2, -0.5, 14, acc, 2.2 * sc, true)
			_canvas.draw_line(center + Vector2(-10 * sc, 6 * sc), center + Vector2(10 * sc, -8 * sc), fg, 2.2 * sc, true)
		"blade":
			# 刃弧图标（攻）
			_canvas.draw_arc(center + Vector2(-3 * sc, 2 * sc), 14.0 * sc, -1.1, 0.95, 14, acc, 3.6 * sc, true)
			_canvas.draw_line(center + Vector2(-10 * sc, 10 * sc), center + Vector2(11 * sc, -10 * sc), fg, 2.6 * sc, true)
		"wind":
			# 疾风图标（闪）
			_canvas.draw_line(center + Vector2(-13 * sc, -5 * sc), center + Vector2(9 * sc, -5 * sc), fg, 2.4 * sc, true)
			_canvas.draw_line(center + Vector2(-9 * sc, 2 * sc), center + Vector2(13 * sc, 2 * sc), acc, 2.8 * sc, true)
			_canvas.draw_line(center + Vector2(-12 * sc, 9 * sc), center + Vector2(5 * sc, 9 * sc), fg, 2.0 * sc, true)
		"seal":
			# 灵印图标（决）
			var r: float = 11.5 * sc
			var pts := PackedVector2Array([
				center + Vector2(0, -r), center + Vector2(r * 0.85, 0),
				center + Vector2(0, r), center + Vector2(-r * 0.85, 0),
			])
			_canvas.draw_colored_polygon(pts, Color(acc.r, acc.g, acc.b, 0.55))
			_canvas.draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), fg, 2.0 * sc, true)
			_canvas.draw_circle(center, 3.2 * sc, GateArt.GOLD if _finisher_ready else fg)
