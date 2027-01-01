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
			"impact":
				# 命中：同心冲击环 + 十字星芒
				var ipos: Vector2 = e["pos"]
				var base_r: float = float(e["radius"])
				for k in 3:
					var rr: float = base_r * (0.42 + 0.58 * clampf(p - k * 0.10, 0.0, 1.0))
					var aa: float = (1.0 - clampf(p - k * 0.10, 0.0, 1.0)) * 0.9
					draw_arc(ipos, rr, 0.0, TAU, 48, Color(col.r, col.g, col.b, aa), 7.0 * (1.0 - p) + 1.5, true)
				var spike := base_r * (0.35 + p * 0.9)
				for k in 8:
					var ang := TAU * float(k) / 8.0 + float(e.get("seed", 0.0))
					var dir := Vector2(cos(ang), sin(ang))
					draw_line(ipos + dir * spike * 0.28, ipos + dir * spike, Color(1, 1, 1, (1.0 - p) * 0.85), 4.0 * (1.0 - p) + 1.0, true)
				var flash := 1.0 - minf(1.0, p * 2.4)
				draw_circle(ipos, base_r * 0.22 * (1.0 - p * 0.4), Color(1, 1, 1, flash * 0.75))
			"slash_anim":
				# 斩击：中间厚两头细的弧形刃光
				var spos: Vector2 = e["pos"]
				var sang: float = float(e["angle"])
				var srad: float = float(e["radius"])
				var segs := 18
				for k in segs:
					var f0 := float(k) / float(segs)
					var f1 := float(k + 1) / float(segs)
					var a0 := sang - 1.05 + 2.1 * f0
					var a1 := sang - 1.05 + 2.1 * f1
					var thick := sin(f0 * PI) * float(e["width"]) * (1.0 - p * 0.6) + 1.0
					var alpha := (1.0 - p) * 0.95 * sin(f0 * PI)
					draw_line(spos + Vector2(cos(a0), sin(a0)) * srad, spos + Vector2(cos(a1), sin(a1)) * srad,
						Color(col.r, col.g, col.b, alpha), thick, true)
					draw_line(spos + Vector2(cos(a0), sin(a0)) * srad * 0.9, spos + Vector2(cos(a1), sin(a1)) * srad * 0.9,
						Color(1, 1, 1, alpha * 0.65), thick * 0.4, true)
			"claw":
				# 爪痕：三道带弧度的撕裂
				var cpos: Vector2 = e["pos"]
				var csize: float = float(e["radius"])
				for k in 3:
					var off := (float(k) - 1.0) * csize * 0.30
					var a0 := -2.5
					var a1 := -0.7
					var rr := csize * (0.70 + 0.10 * float(k))
					var pts := PackedVector2Array()
					for s in 14:
						var f := float(s) / 13.0
						var ang := lerpf(a0, a1, f)
						var wob := sin(f * PI) * csize * 0.10
						pts.append(cpos + Vector2(cos(ang) * rr + off, sin(ang) * rr) - Vector2(0, wob))
					var a := (1.0 - p) * (0.95 - 0.2 * float(k))
					draw_polyline(pts, Color(col.r, col.g, col.b, a), 9.0 * (1.0 - p) + 1.5, true)
					draw_polyline(pts, Color(1, 1, 1, a * 0.6), 3.0 * (1.0 - p) + 1.0, true)
			"cage":
				# 囚笼：环形立柱 + 上下箍环
				var gpos: Vector2 = e["pos"]
				var grad: float = float(e["radius"])
				var gn: int = int(e.get("count", 10))
				var grow := grad * (0.85 + 0.15 * minf(1.0, p * 3.0))
				for k in gn:
					var ang := TAU * float(k) / float(gn) + p * 0.5
					var px := gpos.x + cos(ang) * grow * 0.55
					var pz := sin(ang)
					var depth := 0.55 + 0.45 * (pz * 0.5 + 0.5)
					var a := (1.0 - p) * 0.8 * depth
					draw_line(Vector2(px, gpos.y - grow * 0.95), Vector2(px, gpos.y + grow * 0.35),
						Color(col.r, col.g, col.b, a), 3.0 + 2.0 * depth, true)
				draw_arc(gpos + Vector2(0, -grow * 0.95), grow * 0.55, 0.0, TAU, 40, Color(col.r, col.g, col.b, (1.0 - p) * 0.75), 4.0, true)
				draw_arc(gpos + Vector2(0, grow * 0.35), grow * 0.55, 0.0, TAU, 40, Color(col.r, col.g, col.b, (1.0 - p) * 0.55), 3.0, true)
			"portal":
				# 传送门：双椭圆环 + 内旋能量
				var opos: Vector2 = e["pos"]
				var orad: float = float(e["radius"])
				var open := minf(1.0, p * 3.4)
				var shut := 1.0 - clampf((p - 0.65) / 0.35, 0.0, 1.0)
				var hh := orad * 1.15 * open * shut
				var ww2 := orad * 0.42 * open * shut
				if hh > 1.0 and ww2 > 1.0:
					var verts := PackedVector2Array()
					for k in 33:
						var a := TAU * float(k) / 32.0
						verts.append(opos + Vector2(cos(a) * ww2, sin(a) * hh))
					draw_polyline(verts, Color(col.r, col.g, col.b, 0.85 * shut), 5.0, true)
					draw_polyline(verts, Color(1, 1, 1, 0.55 * shut), 1.8, true)
					for k in 3:
						var a2 := p * 7.0 + float(k) * TAU / 3.0
						draw_arc(opos, minf(ww2, hh) * (0.35 + 0.18 * float(k)), a2, a2 + 2.0,
							18, Color(col.r, col.g, col.b, 0.45 * shut), 3.0, true)
			"rune":
				# 符文法阵：双环 + 刻度 + 内三角
				var rpos: Vector2 = e["pos"]
				var rrad: float = float(e["radius"]) * (0.7 + 0.3 * minf(1.0, p * 3.0))
				var ra := 1.0 - clampf((p - 0.7) / 0.3, 0.0, 1.0)
				draw_arc(rpos, rrad, p * 1.4, p * 1.4 + TAU * 0.86, 56, Color(col.r, col.g, col.b, 0.85 * ra), 3.0, true)
				draw_arc(rpos, rrad * 0.72, -p * 2.1, -p * 2.1 + TAU * 0.78, 48, Color(1, 1, 1, 0.5 * ra), 2.0, true)
				for k in 12:
					var ang := TAU * float(k) / 12.0 - p * 1.4
					var d := Vector2(cos(ang), sin(ang))
					draw_line(rpos + d * rrad * 0.86, rpos + d * rrad, Color(col.r, col.g, col.b, 0.7 * ra), 2.0, true)
				for k in 3:
					var a0 := TAU * float(k) / 3.0 + p * 1.1
					var a1 := TAU * float(k + 1) / 3.0 + p * 1.1
					draw_line(rpos + Vector2(cos(a0), sin(a0)) * rrad * 0.52,
						rpos + Vector2(cos(a1), sin(a1)) * rrad * 0.52, Color(1, 1, 1, 0.4 * ra), 2.0, true)
			"reticle":
				# 准星：四角折线向内收拢 + 外圈刻度
				var tpos: Vector2 = e["pos"]
				var trad: float = float(e["radius"]) * lerpf(1.35, 0.82, minf(1.0, p * 2.6))
				var ta := 1.0 - clampf((p - 0.75) / 0.25, 0.0, 1.0)
				for k in 4:
					var ang := TAU * float(k) / 4.0 + PI * 0.25
					var d := Vector2(cos(ang), sin(ang))
					var c1 := tpos + d * trad
					var c2 := tpos + d.rotated(0.5) * trad * 0.82
					draw_line(c1, c2, Color(e["color2"].r, e["color2"].g, e["color2"].b, ta), 3.5, true)
				draw_arc(tpos, trad * 1.02, 0.0, TAU, 40, Color(col.r, col.g, col.b, ta * 0.6), 1.5, true)
				draw_circle(tpos, 3.0, Color(col.r, col.g, col.b, ta))
			"tether":
				# 银丝束缚：两点之间的正弦抖动细线
				var tfrom: Vector2 = e["from"]
				var tto: Vector2 = e["to"]
				var tw: float = float(e["width"])
				var ta2 := 1.0 - clampf((p - 0.7) / 0.3, 0.0, 1.0)
				var pts2 := PackedVector2Array()
				var n := 22
				var normal := (tto - tfrom).orthogonal().normalized()
				for k in n + 1:
					var f := float(k) / float(n)
					var wob := sin(f * 12.0 + p * 26.0) * 6.0 * sin(f * PI)
					pts2.append(tfrom.lerp(tto, f) + normal * wob)
				draw_polyline(pts2, Color(col.r, col.g, col.b, 0.9 * ta2), tw, true)
				draw_polyline(pts2, Color(1, 1, 1, 0.5 * ta2), tw * 0.4, true)
			"shards_anim":
				# 碎片：从中心飞出的小三角
				var shpos: Vector2 = e["pos"]
				var cnt: int = int(e.get("count", 12))
				var spd: float = float(e.get("speed", 520.0))
				var scl: float = float(e.get("scale", 1.0))
				var ease_p := 1.0 - pow(1.0 - p, 2.2)
				for k in cnt:
					var ang := TAU * float(k) / float(cnt) + float(e.get("seed", 0.0))
					var d := Vector2(cos(ang), sin(ang))
					var dist := spd * ease_p * (0.55 + 0.45 * fmod(float(k) * 0.37, 1.0))
					var cpos := shpos + d * dist + Vector2(0, 160.0 * p * p)
					var sz := (12.0 - 9.0 * p) * scl
					if sz <= 0.4:
						continue
					var a := 1.0 - p
					var side := d.orthogonal() * sz * 0.5
					var tri := PackedVector2Array([cpos + d * sz, cpos - d * sz * 0.4 + side, cpos - d * sz * 0.4 - side])
					draw_colored_polygon(tri, Color(col.r, col.g, col.b, a * 0.9))
					draw_polyline(PackedVector2Array([tri[0], tri[1], tri[2], tri[0]]), Color(1, 1, 1, a * 0.55), 1.0, true)
			"speedline":
				# 速度线：横向拉丝
				var spos2: Vector2 = e["pos"]
				var cnt2: int = int(e.get("count", 20))
				for k in cnt2:
					var rnd := float(k) * 0.137
					var y := spos2.y + (fmod(rnd, 1.0) - 0.5) * float(e["radius"])
					var len := 90.0 + fmod(rnd * 311.0, 1.0) * 210.0
					var x := spos2.x + (fmod(rnd * 97.0, 1.0) - 0.5) * size.x * 0.9 - p * 220.0
					var a := (1.0 - p) * (0.35 + 0.4 * fmod(rnd * 53.0, 1.0))
					draw_line(Vector2(x, y), Vector2(x + len, y), Color(col.r, col.g, col.b, a), 2.0, true)
			"impact_frame":
				# 全屏冲击框：四角括号 + 边缘暗角
				var uv: Vector2 = e["pos"]
				var center := Vector2(uv.x * size.x, uv.y * size.y)
				var rad := minf(size.x, size.y) * (0.20 + 0.26 * p)
				var a3 := (1.0 - p)
				var arm := rad * 0.34
				for sx in [-1.0, 1.0]:
					for sy in [-1.0, 1.0]:
						var corner := center + Vector2(sx * rad, sy * rad)
						draw_line(corner, corner - Vector2(sx * arm, 0), Color(1, 1, 1, a3 * 0.9), 4.0, true)
						draw_line(corner, corner - Vector2(0, sy * arm), Color(1, 1, 1, a3 * 0.9), 4.0, true)
				draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, a3 * 0.22), false, 0.0)
			"projectile":
				var pf: Vector2 = e["from"]
				var pt: Vector2 = e["to"]
				var head := pf.lerp(pt, minf(1.0, p * 1.25))
				var tail := pf.lerp(pt, maxf(0.0, p * 1.25 - 0.35))
				var dir := (pt - pf).normalized()
				var side := dir.orthogonal() * float(e.get("scale", 8.0))
				if str(e.get("kind", "blade")) == "orb":
					var r_orb := float(e.get("scale", 12.0)) * (0.9 + 0.25 * sin(p * 18.0))
					var wave := dir.orthogonal() * sin(p * 12.0) * 18.0
					var ohead := head + wave
					var otail := tail + wave * 0.4
					draw_line(otail, ohead, Color(col.r, col.g, col.b, 0.50 * (1.0 - p * 0.35)), r_orb * 1.05, true)
					draw_circle(ohead, r_orb * 1.25, Color(col.r, col.g, col.b, 0.42))
					draw_circle(ohead, r_orb * 0.85, Color(col.r, col.g, col.b, 0.95))
					draw_circle(ohead, r_orb * 0.42, Color(1, 1, 1, 0.95))
				else:
					var diamond := PackedVector2Array([
						head + dir * side.x * 1.6,
						head + side,
						head - dir * side.x * 0.8,
						head - side,
					])
					draw_colored_polygon(diamond, Color(col.r, col.g, col.b, 0.95))
					draw_line(tail, head, Color(col.r, col.g, col.b, 0.55), float(e.get("scale", 8.0)) * 1.4, true)
					draw_line(tail, head, Color(1, 1, 1, 0.65), float(e.get("scale", 8.0)) * 0.5, true)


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


func fx_impact_anim(pos: Vector2, color: Color, radius: float = 240.0, dur: float = 0.32) -> void:
	_effects.append({"type": "impact", "pos": pos, "color": color, "radius": radius, "dur": dur,
		"seed": randf() * TAU, "t": 0.0})


func fx_slash_anim(pos: Vector2, color: Color, radius: float = 240.0, angle: float = 0.0,
		dur: float = 0.24, width: float = 16.0) -> void:
	_effects.append({"type": "slash_anim", "pos": pos, "color": color, "radius": radius,
		"angle": angle, "width": width, "dur": dur, "t": 0.0})


func claw_tear(pos: Vector2, color: Color, radius: float = 200.0, dur: float = 0.40) -> void:
	_effects.append({"type": "claw", "pos": pos, "color": color, "radius": radius, "dur": dur, "t": 0.0})


func cage(pos: Vector2, color: Color, radius: float = 114.0, dur: float = 0.46, count: int = 10) -> void:
	_effects.append({"type": "cage", "pos": pos, "color": color, "radius": radius, "count": count,
		"dur": dur, "t": 0.0})


func portal(pos: Vector2, color: Color, radius: float = 82.0, dur: float = 0.42) -> void:
	_effects.append({"type": "portal", "pos": pos, "color": color, "radius": radius, "dur": dur, "t": 0.0})


func rune_circle(pos: Vector2, color: Color, radius: float = 98.0, dur: float = 0.44) -> void:
	_effects.append({"type": "rune", "pos": pos, "color": color, "radius": radius, "dur": dur, "t": 0.0})


func reticle(pos: Vector2, color: Color, color2: Color = Color.WHITE, radius: float = 112.0,
		dur: float = 0.56) -> void:
	_effects.append({"type": "reticle", "pos": pos, "color": color, "color2": color2,
		"radius": radius, "dur": dur, "t": 0.0})


func tether(from: Vector2, to: Vector2, color: Color, dur: float = 0.68, width: float = 4.0) -> void:
	_effects.append({"type": "tether", "from": from, "to": to, "color": color, "width": width,
		"dur": dur, "t": 0.0})


func shards(pos: Vector2, color: Color, count: int = 12, speed: float = 520.0, scale: float = 1.0) -> void:
	_effects.append({"type": "shards_anim", "pos": pos, "color": color, "count": count,
		"speed": speed, "scale": scale, "seed": randf() * TAU, "dur": 0.62, "t": 0.0})


func speedlines(pos: Vector2, color: Color, dur: float = 0.45, count: int = 20) -> void:
	_effects.append({"type": "speedline", "pos": pos, "color": color, "count": count,
		"radius": 240.0, "dur": dur, "t": 0.0})


func impact_frame(uv: Vector2, color: Color = Color.WHITE, dur: float = 0.11) -> void:
	_effects.append({"type": "impact_frame", "pos": uv, "color": color, "dur": dur, "t": 0.0})


func projectile(from: Vector2, to: Vector2, color: Color, dur: float = 0.24,
		kind: String = "blade", scale: float = 8.0) -> void:
	_effects.append({"type": "projectile", "from": from, "to": to, "color": color,
		"kind": kind, "scale": scale, "dur": dur, "t": 0.0})


func dust(pos: Vector2, color: Color = Color(0.75, 0.78, 0.82), count: int = 12) -> void:
	## 落地/起步尘土：低初速、上扬后下落。
	var p := CPUParticles2D.new()
	p.texture = UIKit.dot_tex(Color(1, 1, 1))
	p.position = pos
	p.amount = maxi(4, count)
	p.lifetime = 0.55
	p.one_shot = true
	p.explosiveness = 0.9
	p.direction = Vector2(0, -1)
	p.spread = 68.0
	p.gravity = Vector2(0, 320)
	p.initial_velocity_min = 40.0
	p.initial_velocity_max = 130.0
	p.damping_min = 60.0
	p.damping_max = 120.0
	p.scale_amount_min = 0.05
	p.scale_amount_max = 0.18
	p.color = Color(color.r, color.g, color.b, 0.75)
	add_child(p)
	p.emitting = true
	get_tree().create_timer(1.0).timeout.connect(p.queue_free)


func cutin_banner(hero_key: String, text: String, dur: float = 0.5) -> void:
	## 角色切入横幅：左侧色条 + 角色名 + 标语，快速切入再淡出。
	var meta: Dictionary = GameData.hero(hero_key)
	var accent: Color = meta.get("accent2", UIKit.TEAL)
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(holder)
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var bar := ColorRect.new()
	bar.color = Color(accent.r, accent.g, accent.b, 0.92)
	bar.position = Vector2(size.x * 0.06, size.y * 0.30)
	bar.size = Vector2(5, 76)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(bar)

	var name_l := UIKit.title(str(meta.get("short", "")), 34, Color(1, 1, 1))
	name_l.position = Vector2(size.x * 0.06 + 18, size.y * 0.30 - 4)
	name_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(name_l)

	var tag_l := UIKit.label(text, 22, accent.lightened(0.2))
	tag_l.position = Vector2(size.x * 0.06 + 20, size.y * 0.30 + 46)
	tag_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(tag_l)

	holder.modulate.a = 0.0
	var slide := size.x * 0.03
	bar.position.x -= slide
	name_l.position.x -= slide
	tag_l.position.x -= slide

	var tw := holder.create_tween().set_parallel(true)
	tw.tween_property(holder, "modulate:a", 1.0, 0.12)
	tw.tween_property(bar, "position:x", bar.position.x + slide, 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(name_l, "position:x", name_l.position.x + slide, 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(tag_l, "position:x", tag_l.position.x + slide, 0.20).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.chain().tween_interval(maxf(0.05, dur))
	tw.chain().tween_property(holder, "modulate:a", 0.0, 0.18)
	tw.chain().tween_callback(holder.queue_free)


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
