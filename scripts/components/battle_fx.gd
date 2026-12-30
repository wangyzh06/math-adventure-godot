class_name BattleFX
extends Control
## 战斗特效层：粒子爆裂、扩散光环、斩击弧光、光束与伤害数字。

var _effects: Array = []
var _t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_t += delta
	var keep: Array = []
	for e in _effects:
		e["t"] = float(e["t"]) + delta
		if float(e["t"]) < float(e["dur"]):
			keep.append(e)
	_effects = keep
	queue_redraw()


func _draw() -> void:
	for e in _effects:
		var p: float = clampf(float(e["t"]) / float(e["dur"]), 0.0, 1.0)
		var col: Color = e["color"]
		match str(e["type"]):
			"ring":
				var r: float = float(e["radius"]) * (1.0 - pow(1.0 - p, 3.0))
				var w: float = float(e["width"]) * (1.0 - p * 0.8) + 1.0
				draw_arc(e["pos"], r, 0.0, TAU, 64, Color(col.r, col.g, col.b, (1.0 - p) * 0.95), w, true)
				draw_arc(e["pos"], r * 0.72, 0.0, TAU, 48, Color(col.r, col.g, col.b, (1.0 - p) * 0.35), w * 0.5, true)
			"slash":
				var ang: float = float(e["angle"])
				var rad: float = float(e["radius"])
				draw_arc(e["pos"], rad, ang - 1.15, ang + 1.15, 32, Color(1, 1, 1, (1.0 - p) * 0.95), float(e["width"]) * (1.0 - p) + 1.5, true)
				draw_arc(e["pos"], rad * 0.86, ang - 0.9, ang + 0.9, 24, Color(col.r, col.g, col.b, (1.0 - p) * 0.8), float(e["width"]) * 0.8 * (1.0 - p) + 1.0, true)
			"beam":
				var from: Vector2 = e["from"]
				var to: Vector2 = e["to"]
				var head := from.lerp(to, min(1.0, p * 1.6))
				var tail := from.lerp(to, max(0.0, p * 1.6 - 0.35))
				draw_line(tail, head, Color(col.r, col.g, col.b, 0.9 * (1.0 - p)), float(e["width"]), true)
				draw_line(tail, head, Color(1, 1, 1, 0.8 * (1.0 - p)), float(e["width"]) * 0.35, true)
			"pillar":
				var ww: float = float(e["width"]) * (1.0 - p * 0.7)
				var pos: Vector2 = e["pos"]
				draw_rect(Rect2(pos.x - ww * 0.5, 0, ww, pos.y), Color(col.r, col.g, col.b, (1.0 - p) * 0.35))
				draw_rect(Rect2(pos.x - ww * 0.14, 0, ww * 0.28, pos.y), Color(1, 1, 1, (1.0 - p) * 0.6))


func burst(pos: Vector2, color: Color, count: int = 28, speed: float = 420.0, size: float = 1.0) -> void:
	var p := CPUParticles2D.new()
	p.texture = UIKit.dot_tex(Color(1, 1, 1))
	p.position = pos
	p.amount = count
	p.lifetime = 0.65
	p.one_shot = true
	p.explosiveness = 0.95
	p.direction = Vector2(1, 0)
	p.spread = 180.0
	p.gravity = Vector2(0, 520)
	p.initial_velocity_min = speed * 0.35
	p.initial_velocity_max = speed
	p.damping_min = 80.0
	p.damping_max = 160.0
	p.angular_velocity_min = -180.0
	p.angular_velocity_max = 180.0
	p.scale_amount_min = 0.06 * size
	p.scale_amount_max = 0.24 * size
	p.color = color
	add_child(p)
	p.emitting = true
	get_tree().create_timer(1.1).timeout.connect(p.queue_free)


func ring(pos: Vector2, color: Color, max_radius: float = 170.0, dur: float = 0.5, width: float = 8.0) -> void:
	_effects.append({"type": "ring", "pos": pos, "color": color, "radius": max_radius, "dur": dur, "width": width, "t": 0.0})


func slash(pos: Vector2, color: Color, radius: float = 150.0, angle: float = 0.0, dur: float = 0.34, width: float = 14.0) -> void:
	_effects.append({"type": "slash", "pos": pos, "color": color, "radius": radius, "angle": angle, "dur": dur, "width": width, "t": 0.0})


func beam(from: Vector2, to: Vector2, color: Color, dur: float = 0.28, width: float = 14.0) -> void:
	_effects.append({"type": "beam", "from": from, "to": to, "color": color, "dur": dur, "width": width, "t": 0.0})


func pillar(pos: Vector2, color: Color, width: float = 70.0, dur: float = 0.5) -> void:
	_effects.append({"type": "pillar", "pos": pos, "color": color, "width": width, "dur": dur, "t": 0.0})


func damage(pos: Vector2, text: String, color: Color = Color(1, 0.95, 0.6), big: bool = false) -> void:
	var l := Label.new()
	l.text = text
	var ls := LabelSettings.new()
	ls.font = UIKit.font()
	ls.font_size = 46 if big else 30
	ls.font_color = color
	ls.outline_size = 10
	ls.outline_color = Color(0.02, 0.03, 0.06, 0.9)
	ls.shadow_size = 8
	ls.shadow_color = Color(0, 0, 0, 0.45)
	l.label_settings = ls
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size = Vector2(240, 60)
	l.position = pos - Vector2(120, 30)
	l.pivot_offset = Vector2(120, 30)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.z_index = 50
	add_child(l)
	l.scale = Vector2(0.6, 0.6)
	var tw := l.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "scale", Vector2(1.15, 1.15), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "position:y", l.position.y - 78.0, 0.8).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.3).set_delay(0.55)
	tw.chain().tween_callback(l.queue_free)


func big_text(pos: Vector2, text: String, color: Color, size: int = 60) -> void:
	var l := Label.new()
	l.text = text
	var ls := LabelSettings.new()
	ls.font = UIKit.font()
	ls.font_size = size
	ls.font_color = color
	ls.outline_size = 14
	ls.outline_color = Color(0.02, 0.03, 0.06, 0.92)
	ls.shadow_size = 14
	ls.shadow_color = Color(0, 0, 0, 0.5)
	ls.shadow_offset = Vector2(0, 5)
	l.label_settings = ls
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size = Vector2(600, 90)
	l.position = pos - Vector2(300, 45)
	l.pivot_offset = Vector2(300, 45)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.z_index = 60
	add_child(l)
	l.modulate.a = 0.0
	l.scale = Vector2(1.4, 1.4)
	var tw := l.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "modulate:a", 1.0, 0.14)
	tw.tween_property(l, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.chain().tween_interval(0.7)
	tw.chain().tween_property(l, "modulate:a", 0.0, 0.3)
	tw.chain().tween_callback(l.queue_free)
