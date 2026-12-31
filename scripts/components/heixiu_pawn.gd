class_name HeixiuPawn
extends Control
## 嘿咻棋子：程序化绘制的黑猫团子（可眨眼 / 跳跃挤压 / 开心眯眼）。

var body_color := Color(0.12, 0.14, 0.20)
var cheek_color := Color(1.0, 0.55, 0.62, 0.45)
var eye_color := Color(1, 1, 1)
var pupil_color := Color(0.08, 0.10, 0.15)

var airborne := 0.0          # 0 = 地面, 1 = 最高点
var blink_t := 0.0
var _blink_left := 0.0
var _blink_cd := 2.4
var _t := 0.0
var _happy := 0.0            # >0 时眯眼开心
var _bounce := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	pivot_offset = size * 0.5


func celebrate(dur: float = 0.9) -> void:
	_happy = dur
	var tw := create_tween()
	tw.tween_property(self, "_bounce", 1.0, 0.12)
	tw.tween_property(self, "_bounce", 0.0, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	_t += delta
	_happy = maxf(0.0, _happy - delta)
	# 眨眼循环
	if _blink_left > 0.0:
		_blink_left -= delta
	else:
		_blink_cd -= delta
		if _blink_cd <= 0.0:
			_blink_left = 0.12
			_blink_cd = randf_range(2.2, 4.2)
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w < 8.0 or h < 8.0:
		return
	var s := minf(w, h) / 100.0
	var cx := w * 0.5
	# 跳跃时整体上抬 + 拉长，落地压扁
	var lift := airborne * 7.0 * s
	var squash := 1.0 + airborne * 0.12 - _bounce * 0.16
	var stretch := 1.0 - airborne * 0.10 + _bounce * 0.18
	var body_c := Vector2(cx, h * 0.56 - lift)
	var r := 27.0 * s

	# 地面投影（随跳跃缩小变淡）
	var shadow_a := 0.32 * (1.0 - airborne * 0.55)
	var shadow_r := r * (1.0 - airborne * 0.30)
	draw_set_transform(Vector2(cx, h * 0.92), 0.0, Vector2(1.0, 0.34))
	draw_circle(Vector2.ZERO, shadow_r, Color(0, 0, 0, shadow_a), true, -1.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# 尾巴
	var tail_swing := sin(_t * 3.4) * 6.0 * s
	draw_arc(body_c + Vector2(r * 0.78, r * 0.28), r * 0.42, -1.9, 0.7, 18,
		body_color, 5.0 * s, true)

	# 耳朵（三角）
	var ear_y := body_c.y - r * 0.86
	for sx in [-1.0, 1.0]:
		var base_x: float = cx + float(sx) * r * 0.52
		var tip := Vector2(base_x + sx * r * 0.10, ear_y - r * 0.44 + sin(_t * 2.2 + sx) * 1.2 * s)
		var l := Vector2(base_x - sx * r * 0.26, ear_y + r * 0.10)
		var rr := Vector2(base_x + sx * r * 0.30, ear_y + r * 0.12)
		draw_colored_polygon(PackedVector2Array([tip, l, rr]), body_color)
		# 耳内粉色
		var tip_i := tip.lerp(Vector2((l.x + rr.x) * 0.5, (l.y + rr.y) * 0.5), 0.28)
		draw_colored_polygon(PackedVector2Array([
			tip_i,
			l.lerp(tip, 0.34),
			rr.lerp(tip, 0.34),
		]), Color(1.0, 0.62, 0.68, 0.55))

	# 身体（椭圆：先缩放画圆）
	draw_set_transform(body_c, 0.0, Vector2(stretch, squash))
	draw_circle(Vector2.ZERO, r, body_color, true, -1.0, true)
	draw_circle(Vector2(-r * 0.30, -r * 0.42), r * 0.42, body_color.lightened(0.10), true, -1.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# 脚
	for sx2 in [-1.0, 1.0]:
		draw_circle(Vector2(cx + float(sx2) * r * 0.42, body_c.y + r * 0.86 * squash), r * 0.20,
			body_color.lightened(0.06), true, -1.0, true)

	# 腮红
	for sx3 in [-1.0, 1.0]:
		draw_circle(Vector2(cx + float(sx3) * r * 0.62, body_c.y + r * 0.18), r * 0.17,
			cheek_color, true, -1.0, true)

	# 眼睛：开心时弯月，平时圆眼 + 眨眼
	var eye_y := body_c.y - r * 0.10
	var eye_dx := r * 0.34
	var blink := _blink_left > 0.0
	for sx4 in [-1.0, 1.0]:
		var ec: Vector2 = Vector2(cx + float(sx4) * eye_dx, eye_y)
		if _happy > 0.0:
			draw_arc(ec, r * 0.19, PI * 1.15, PI * 1.85, 14, eye_color, 3.2 * s, true)
		elif blink:
			draw_line(ec + Vector2(-r * 0.16, 0), ec + Vector2(r * 0.16, 0), eye_color, 3.0 * s, true)
		else:
			draw_set_transform(ec, 0.0, Vector2(1.0, 1.05))
			draw_circle(Vector2.ZERO, r * 0.21, eye_color, true, -1.0, true)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			draw_circle(ec + Vector2(float(sx4) * r * 0.03, r * 0.02), r * 0.11, pupil_color, true, -1.0, true)
			draw_circle(ec + Vector2(-r * 0.06, -r * 0.07), r * 0.045, Color(1, 1, 1, 0.95), true, -1.0, true)

	# 小嘴
	if _happy > 0.0:
		draw_arc(Vector2(cx, body_c.y + r * 0.16), r * 0.16, 0.15, PI - 0.15, 14, eye_color, 2.4 * s, true)
	else:
		draw_arc(Vector2(cx, body_c.y + r * 0.14), r * 0.13, 0.6, PI - 0.6, 12,
			Color(1, 1, 1, 0.75), 2.0 * s, true)

	# 开心时的星星
	if _happy > 0.0:
		for i in 3:
			var ang := _t * 3.0 + TAU * float(i) / 3.0
			var p := body_c + Vector2(cos(ang), sin(ang)) * r * 1.32
			_star(p, r * 0.11, Color(1.0, 0.86, 0.35, clampf(_happy, 0.0, 1.0)))


func _star(center: Vector2, radius: float, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var ang := -PI * 0.5 + TAU * float(i) / 10.0
		var rr := radius if i % 2 == 0 else radius * 0.45
		pts.append(center + Vector2(cos(ang), sin(ang)) * rr)
	draw_colored_polygon(pts, color)
