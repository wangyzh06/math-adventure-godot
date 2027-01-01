class_name GateArt
extends RefCounted
## 「众生之门」《罗小黑战记》灵质世界观配色、周目天色层次、词缀元数据、
## 灵墨刀光与定制灵纹图标绘制辅助。严格仅使用 ResourceLoader.exists() 加载贴图。

const INK_DARK := Color(0.032, 0.072, 0.068)
const INK_GREEN := Color(0.062, 0.145, 0.132)
const INK_MID := Color(0.105, 0.220, 0.200)
const MODAL_BG := Color(0.052, 0.118, 0.110, 1.0)
const MODAL_DIM := Color(0.03, 0.06, 0.06, 0.86)
const CYAN := Color(0.404, 0.902, 0.784)      # #67E6C8
const GOLD := Color(1.0, 0.780, 0.427)        # #FFC76D
const ROSE := Color(1.0, 0.569, 0.643)        # #FF91A4
const ICE_BLUE := Color(0.565, 0.865, 1.0)
const FIRE_ORANGE := Color(1.0, 0.510, 0.265)
const WHIP_JADE := Color(0.376, 0.878, 0.556)
const SPARK_YELLOW := Color(1.0, 0.922, 0.365)
const HAMMER_STEEL := Color(0.765, 0.816, 0.902)
const PAPER_WHITE := Color(0.955, 0.985, 0.972)

const AFFIX_META := {
	"swift": {"name": "疾风", "color": Color(1.0, 0.64, 0.38)},
	"shielded": {"name": "玄盾", "color": Color(0.74, 0.86, 1.0)},
	"split": {"name": "分影", "color": Color(0.80, 0.58, 1.0)},
	"barrage": {"name": "连矢", "color": Color(1.0, 0.52, 0.66)},
}

static var _tex_cache: Dictionary = {}


static func load_optional_tex(id: String) -> Texture2D:
	if id == "":
		return null
	if _tex_cache.has(id):
		var cached: Variant = _tex_cache[id]
		return cached as Texture2D
	var path: String = "res://assets/images/gate/%s.png" % id
	return _load_cached(id, path)


static func load_res_tex(path: String) -> Texture2D:
	if path == "":
		return null
	var key: String = "path:" + path
	if _tex_cache.has(key):
		var cached: Variant = _tex_cache[key]
		return cached as Texture2D
	return _load_cached(key, path)


static func _load_cached(key: String, path: String) -> Texture2D:
	var out: Texture2D = null
	if ResourceLoader.exists(path):
		var loaded: Resource = load(path)
		if loaded is Texture2D:
			out = loaded as Texture2D
	_tex_cache[key] = out
	return out


static func biome_bg_tex(biome: int) -> Texture2D:
	if biome == 0:
		var t0: Texture2D = load_res_tex("res://assets/images/gate/bg_bamboo_rain.jpg")
		if t0 != null:
			return t0
		return load_res_tex("res://assets/images/bg_arena_bamboo.jpg")
	elif biome == 1:
		var t1: Texture2D = load_res_tex("res://assets/images/gate/bg_ice_pavilion.jpg")
		if t1 != null:
			return t1
		return load_res_tex("res://assets/images/bg_arena_jade.jpg")
	var t2: Texture2D = load_res_tex("res://assets/images/bg_arena_sky.jpg")
	if t2 != null:
		return t2
	return load_res_tex("res://assets/images/bg_arena_jade.jpg")


static func loop_palette(loop_num: int, biome: int) -> Dictionary:
	# 禁止简单染纯暗红：通过光照色温 + 天空云霞层次 + 天气强度区分周目
	var base_accent: Color = CYAN if biome == 0 else (ICE_BLUE if biome == 1 else GOLD)
	var bg_tint: Color = Color(0.68, 0.78, 0.76, 1.0)
	var haze_col: Color = Color(0.62, 0.84, 0.78, 0.16)
	var hill_col: Color = Color(0.055, 0.115, 0.105, 0.56)
	var pillar_col: Color = Color(0.070, 0.155, 0.135, 0.36)
	var cloud_col: Color = Color(0.70, 0.88, 0.84, 0.08)
	var temp_name: String = "清冽"
	if biome == 1:
		bg_tint = Color(0.64, 0.78, 0.88, 1.0)
		haze_col = Color(0.66, 0.86, 1.0, 0.18)
		hill_col = Color(0.05, 0.11, 0.16, 0.50)
		pillar_col = Color(0.09, 0.17, 0.24, 0.32)
		cloud_col = Color(0.74, 0.90, 1.0, 0.09)
	elif biome == 2:
		bg_tint = Color(0.66, 0.70, 0.82, 1.0)
		haze_col = Color(0.56, 0.90, 0.80, 0.14)
		hill_col = Color(0.06, 0.09, 0.14, 0.44)
		pillar_col = Color(0.10, 0.14, 0.20, 0.28)
		cloud_col = Color(0.95, 0.86, 0.62, 0.10)

	if loop_num == 2:
		# 二周目：暮霞暖珀（轻微偏暖金色温与晚霞云层，保留原画细节）
		bg_tint = bg_tint.lerp(Color(0.84, 0.68, 0.64, 1.0), 0.38)
		haze_col = Color(0.95, 0.72, 0.58, 0.16)
		cloud_col = Color(1.0, 0.74, 0.58, 0.12)
		hill_col = hill_col.lerp(Color(0.14, 0.09, 0.11, 0.56), 0.35)
		base_accent = Color(1.0, 0.74, 0.46)
		temp_name = "暮霞"
	elif loop_num == 3:
		# 三周目：幽岚雷云（冷靛紫与青电云霞）
		bg_tint = bg_tint.lerp(Color(0.60, 0.58, 0.84, 1.0), 0.42)
		haze_col = Color(0.68, 0.62, 0.96, 0.18)
		cloud_col = Color(0.76, 0.68, 1.0, 0.12)
		hill_col = hill_col.lerp(Color(0.08, 0.07, 0.17, 0.58), 0.40)
		base_accent = Color(0.78, 0.68, 1.0)
		temp_name = "岚雷"
	elif loop_num >= 4:
		# 四周目+：赤金天象（金辉破云，庄严压迫感）
		bg_tint = bg_tint.lerp(Color(0.82, 0.70, 0.48, 1.0), 0.44)
		haze_col = Color(1.0, 0.84, 0.52, 0.17)
		cloud_col = Color(1.0, 0.88, 0.60, 0.14)
		hill_col = hill_col.lerp(Color(0.15, 0.11, 0.06, 0.58), 0.42)
		base_accent = GOLD
		temp_name = "玄金"

	return {
		"sky": INK_GREEN,
		"bg_tint": bg_tint,
		"haze": haze_col,
		"hill": hill_col,
		"pillar": pillar_col,
		"cloud": cloud_col,
		"accent": base_accent,
		"name": temp_name,
	}


static func hero_art_name(hero_key: String, is_final: bool) -> String:
	if is_final:
		if hero_key == "wuxian":
			return "万剑归宗"
		elif hero_key == "luye":
			return "青影绝尘"
		return "双生灵域"
	if hero_key == "wuxian":
		return "御金剑环"
	elif hero_key == "luye":
		return "青影瞬杀"
	return "裂空穿影"


static func affix_name(affix: String) -> String:
	if not AFFIX_META.has(affix):
		return ""
	var d: Dictionary = AFFIX_META[affix] as Dictionary
	return String(d.get("name", ""))


static func affix_color(affix: String) -> Color:
	if not AFFIX_META.has(affix):
		return CYAN
	var d: Dictionary = AFFIX_META[affix] as Dictionary
	return d.get("color", CYAN) as Color


static func draw_star(canvas: CanvasItem, center: Vector2, outer_r: float, inner_r: float, col: Color, rot: float = 0.0, outline: Color = Color(0, 0, 0, 0)) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var ang: float = rot - PI * 0.5 + float(i) * PI / 5.0
		var r: float = outer_r if (i % 2 == 0) else inner_r
		pts.append(center + Vector2(cos(ang), sin(ang)) * r)
	canvas.draw_colored_polygon(pts, col)
	if outline.a > 0.01:
		var loop_pts := PackedVector2Array(pts)
		loop_pts.append(pts[0])
		canvas.draw_polyline(loop_pts, outline, 2.0, true)


static func draw_ink_blob(canvas: CanvasItem, center: Vector2, rx: float, ry: float, col: Color, rim: Color) -> void:
	canvas.draw_set_transform(center, 0.0, Vector2(1.0, ry / maxf(1.0, rx)))
	canvas.draw_circle(Vector2.ZERO, rx, col)
	if rim.a > 0.01:
		canvas.draw_arc(Vector2.ZERO, rx, 0.0, TAU, 24, rim, 2.0, true)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func draw_slash_arc(canvas: CanvasItem, center: Vector2, radius: float, facing: int, col: Color, alpha: float, tilt: float = 0.0) -> void:
	# 锐利新月形水墨灵光弧（外墨缘 + 渐变灵芒 + 细白锋芯，无厚重 D 形切片感）
	var dir_f: float = 1.0 if facing >= 0 else -1.0
	var base_ang: float = (0.0 if facing >= 0 else PI) + tilt
	var span: float = 1.48
	var segs: int = 20
	var outer_pts := PackedVector2Array()
	var inner_pts := PackedVector2Array()
	for i in segs + 1:
		var t: float = float(i) / float(segs)
		var a: float = base_ang - span * 0.5 + span * t
		var taper: float = pow(sin(t * PI), 1.35)
		var thick: float = (16.0 * taper + 0.8) * alpha
		var r_out: float = radius
		var r_in: float = maxf(8.0, r_out - thick)
		outer_pts.append(center + Vector2(cos(a) * r_out, sin(a) * r_out * 0.96))
		inner_pts.append(center + Vector2(cos(a) * r_in, sin(a) * r_in * 0.96))
	var poly := PackedVector2Array()
	for pt in outer_pts:
		poly.append(pt)
	for i in range(inner_pts.size() - 1, -1, -1):
		poly.append(inner_pts[i])
	if poly.size() >= 3:
		canvas.draw_colored_polygon(poly, Color(col.r, col.g, col.b, alpha * 0.78))
	canvas.draw_polyline(outer_pts, Color(PAPER_WHITE.r, PAPER_WHITE.g, PAPER_WHITE.b, alpha * 0.96), 2.8 * alpha + 0.8, true)
	var tip: Vector2 = outer_pts[outer_pts.size() - 1]
	canvas.draw_line(tip, tip + Vector2(dir_f * 14.0, -6.0), Color(col.r, col.g, col.b, alpha * 0.65), 1.8, true)


static func draw_boon_emblem(canvas: CanvasItem, center: Vector2, school: String, col: Color) -> void:
	canvas.draw_circle(center, 22.0, Color(col.r, col.g, col.b, 0.16))
	canvas.draw_arc(center, 20.0, 0.0, TAU, 28, Color(col.r, col.g, col.b, 0.85), 2.2, true)
	if school == "锋芒系":
		# 锋利交错双刃
		canvas.draw_line(center + Vector2(-11, 11), center + Vector2(11, -11), PAPER_WHITE, 3.0, true)
		canvas.draw_line(center + Vector2(-11, -9), center + Vector2(11, 11), col, 2.6, true)
		canvas.draw_circle(center + Vector2(11, -11), 2.5, GOLD)
	elif school == "身法系":
		# 疾风双弧羽翼
		canvas.draw_arc(center + Vector2(2, 2), 12.0, -2.5, -0.3, 14, PAPER_WHITE, 2.8, true)
		canvas.draw_arc(center + Vector2(-2, 7), 12.0, -2.4, -0.4, 14, col, 2.6, true)
	else:
		# 灵质印记菱环
		var pts := PackedVector2Array([
			center + Vector2(0, -13), center + Vector2(10, 0),
			center + Vector2(0, 13), center + Vector2(-10, 0),
		])
		canvas.draw_colored_polygon(pts, Color(col.r, col.g, col.b, 0.65))
		canvas.draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), PAPER_WHITE, 2.0, true)
		canvas.draw_circle(center, 3.6, GOLD)


static func draw_ground_section(canvas: CanvasItem, r: Rect2, biome_idx: int, acc: Color, elapsed: float, is_rock: bool = false) -> void:
	if r.size.x <= 2.0 or r.size.y <= 2.0:
		return
	var deep_col: Color
	var mid_col: Color
	var top_col: Color
	var rim_col: Color
	if biome_idx == 0:
		deep_col = Color(0.028, 0.048, 0.044)
		mid_col = Color(0.056, 0.095, 0.084)
		top_col = Color(0.115, 0.175, 0.152)
		rim_col = Color(0.24, 0.56, 0.40)
	elif biome_idx == 1:
		deep_col = Color(0.030, 0.052, 0.078)
		mid_col = Color(0.068, 0.118, 0.165)
		top_col = Color(0.135, 0.215, 0.275)
		rim_col = Color(0.68, 0.87, 0.96)
	else:
		deep_col = Color(0.028, 0.042, 0.048)
		mid_col = Color(0.062, 0.098, 0.102)
		top_col = Color(0.108, 0.162, 0.158)
		rim_col = Color(0.46, 0.66, 0.58)

	# 底层深色岩土 / 玉石断面梯度
	canvas.draw_rect(r, deep_col)
	var mid_h: float = minf(120.0, r.size.y)
	canvas.draw_rect(Rect2(r.position.x, r.position.y, r.size.x, mid_h), mid_col)
	var top_h: float = minf(52.0, r.size.y)
	canvas.draw_rect(Rect2(r.position.x, r.position.y, r.size.x, top_h), top_col)

	# 主题化切石纹理与颗粒细节
	var x_start: float = floor(r.position.x / 76.0) * 76.0
	var bx: float = x_start
	var idx: int = 0
	while bx < r.end.x:
		var seg_w: float = 70.0 + float((idx * 17) % 19)
		var rx0: float = maxf(r.position.x + 2.0, bx + 2.0)
		var rx1: float = minf(r.end.x - 2.0, bx + seg_w)
		var rw: float = rx1 - rx0
		if rw > 12.0:
			var slab_y: float = r.position.y + 12.0
			var slab_h: float = minf(26.0, maxf(0.0, r.size.y - 12.0))
			if slab_h > 4.0:
				var tone: float = 0.05 if (idx % 2 == 0) else -0.04
				var slab_c: Color = top_col.lightened(maxf(0.0, tone)) if tone >= 0.0 else top_col.darkened(-tone)
				canvas.draw_rect(Rect2(rx0, slab_y, rw, slab_h), slab_c)
				canvas.draw_rect(Rect2(rx0, slab_y, rw, slab_h), Color(0.02, 0.04, 0.04, 0.52), false, 1.5)
				canvas.draw_line(Vector2(rx0 + 2.0, slab_y + 2.0), Vector2(rx1 - 2.0, slab_y + 2.0), Color(1.0, 1.0, 1.0, 0.08), 1.2)
			# 第二排错缝石砖 / 碎玉基座
			if r.size.y > 46.0:
				var row2_x0: float = maxf(r.position.x + 2.0, bx + 32.0)
				var row2_x1: float = minf(r.end.x - 2.0, bx + 32.0 + seg_w * 0.92)
				if row2_x1 - row2_x0 > 12.0:
					var r2_h: float = minf(28.0, r.size.y - 40.0)
					canvas.draw_rect(Rect2(row2_x0, r.position.y + 40.0, row2_x1 - row2_x0, r2_h), mid_col.lightened(0.04 if (idx % 3 == 0) else 0.0))
					canvas.draw_rect(Rect2(row2_x0, r.position.y + 40.0, row2_x1 - row2_x0, r2_h), Color(0.02, 0.03, 0.03, 0.58), false, 1.4)
					if biome_idx == 2 and idx % 2 == 0:
						var seam_a: float = 0.25 + 0.22 * sin(elapsed * 2.2 + bx * 0.02)
						canvas.draw_line(Vector2(row2_x0, r.position.y + 40.0), Vector2(row2_x1, r.position.y + 40.0), Color(CYAN.r, CYAN.g, CYAN.b, seam_a), 1.8)
			# 深层岩土颗粒/碎石块
			if r.size.y > 88.0:
				var pebble_y: float = r.position.y + 82.0 + float((idx * 29) % 34)
				var pebble_x: float = rx0 + rw * 0.45
				canvas.draw_circle(Vector2(pebble_x, pebble_y), 5.0 + float(idx % 4), deep_col.lightened(0.10))
				canvas.draw_circle(Vector2(pebble_x + 18.0, pebble_y + 12.0), 3.5, deep_col.lightened(0.14))
			# 玄冰机阁：木梁与青铜齿轮托架装饰
			if biome_idx == 1 and not is_rock and idx % 3 == 0 and r.size.y > 96.0:
				var gx: float = rx0 + rw * 0.5
				var gy: float = r.position.y + 72.0
				canvas.draw_rect(Rect2(gx - 8.0, r.position.y + 38.0, 16.0, 74.0), Color(0.24, 0.16, 0.11, 0.78))
				canvas.draw_circle(Vector2(gx, gy), 13.0, Color(0.46, 0.36, 0.20, 0.85))
				canvas.draw_arc(Vector2(gx, gy), 14.0, 0.0, TAU, 10, Color(GOLD.r, GOLD.g, GOLD.b, 0.55), 3.0)
				canvas.draw_circle(Vector2(gx, gy), 5.0, deep_col)
		bx += seg_w + 4.0
		idx += 1

	# 顶层地貌质感
	if biome_idx == 0:
		# 湿润青苔 + 雨夜微反光高光沿
		canvas.draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 12.0), rim_col.darkened(0.18))
		var mx: float = r.position.x
		var mi: int = 0
		while mx < r.end.x - 16.0:
			var mw: float = minf(38.0 + float((mi * 13) % 24), r.end.x - mx)
			var moss_h: float = 8.0 + float((mi * 7) % 9)
			canvas.draw_rect(Rect2(mx, r.position.y, mw, moss_h), rim_col.lightened(0.08 if mi % 2 == 0 else -0.05))
			# 细小青草叶
			if mi % 2 == 0:
				var gx0: float = mx + mw * 0.35
				canvas.draw_line(Vector2(gx0, r.position.y + 1.0), Vector2(gx0 - 4.0, r.position.y - 7.0), rim_col.lightened(0.22), 2.0, true)
				canvas.draw_line(Vector2(gx0 + 3.0, r.position.y + 1.0), Vector2(gx0 + 7.0, r.position.y - 6.0), CYAN.darkened(0.15), 1.8, true)
			mx += mw + 2.0
			mi += 1
		canvas.draw_line(r.position + Vector2(0.0, 1.0), Vector2(r.end.x, r.position.y + 1.0), Color(0.76, 0.96, 0.90, 0.58), 2.2)
	elif biome_idx == 1:
		# 自然起伏积雪冰层 + 晶莹倒挂冰凌
		var snow_pts := PackedVector2Array([Vector2(r.position.x, r.position.y + 14.0)])
		var sx: float = r.position.x
		while sx <= r.end.x:
			var wave: float = sin(sx * 0.04) * 2.5 + cos(sx * 0.09) * 1.4
			snow_pts.append(Vector2(sx, r.position.y - 1.0 + wave))
			sx += 28.0
		snow_pts.append(Vector2(r.end.x, r.position.y + 14.0))
		canvas.draw_colored_polygon(snow_pts, Color(0.78, 0.92, 1.0, 0.94))
		canvas.draw_line(r.position, Vector2(r.end.x, r.position.y), Color(1.0, 1.0, 1.0, 0.85), 2.2)
		var ix: float = r.position.x + 24.0
		var ii: int = 0
		while ix < r.end.x - 16.0:
			var ih: float = 18.0 + float((ii * 19) % 24)
			var ic_pts := PackedVector2Array([
				Vector2(ix - 5.0, r.position.y + 12.0),
				Vector2(ix, r.position.y + 12.0 + ih),
				Vector2(ix + 5.0, r.position.y + 12.0),
			])
			canvas.draw_colored_polygon(ic_pts, Color(0.70, 0.90, 1.0, 0.68))
			ix += 68.0
			ii += 1
	else:
		# 灵质核心：暗玉雕砖 + 青金流动灵纹
		canvas.draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 12.0), rim_col.darkened(0.28))
		var pulse_a: float = 0.42 + 0.30 * sin(elapsed * 2.8)
		canvas.draw_line(r.position + Vector2(0.0, 1.5), Vector2(r.end.x, r.position.y + 1.5), Color(GOLD.r, GOLD.g, GOLD.b, pulse_a + 0.25), 2.6)
		var rx: float = r.position.x + 20.0
		while rx < r.end.x - 20.0:
			var rune_a: float = 0.28 + 0.30 * sin(elapsed * 3.0 + rx * 0.03)
			canvas.draw_rect(Rect2(rx, r.position.y + 4.0, 26.0, 4.0), Color(CYAN.r, CYAN.g, CYAN.b, rune_a))
			rx += 92.0

	# 左右转角倒角投影与石沿描边
	canvas.draw_line(r.position, Vector2(r.position.x, r.end.y), Color(0.01, 0.02, 0.02, 0.65), 2.4)
	canvas.draw_line(Vector2(r.end.x, r.position.y), r.end, Color(0.01, 0.02, 0.02, 0.65), 2.4)
	# 青林主题：垂挂藤蔓
	if biome_idx == 0 and not is_rock:
		var vx: float = r.position.x + 120.0
		var vi: int = 0
		while vx < r.end.x - 40.0:
			var sway: float = sin(elapsed * 1.8 + float(vi) * 1.1) * 4.5
			var vlen: float = 24.0 + float((vi * 23) % 34)
			var pts_v := PackedVector2Array([
				Vector2(vx, r.position.y + 8.0),
				Vector2(vx + sway * 0.5, r.position.y + vlen * 0.55),
				Vector2(vx + sway, r.position.y + vlen),
			])
			canvas.draw_polyline(pts_v, Color(0.22, 0.50, 0.35, 0.84), 3.0, true)
			canvas.draw_circle(pts_v[2], 3.2, Color(0.32, 0.68, 0.48, 0.88))
			vx += 140.0
			vi += 1
	# 灵质高光边缘
	canvas.draw_line(r.position, Vector2(r.end.x, r.position.y), Color(acc.r, acc.g, acc.b, 0.28), 1.4)


static func draw_stair_transition(canvas: CanvasItem, base_x: float, top_y: float, bottom_y: float, dir_right: bool, biome_idx: int) -> void:
	var h: float = bottom_y - top_y
	if h <= 8.0:
		return
	var steps: int = maxi(3, int(round(h / 24.0)))
	var step_h: float = h / float(steps)
	var step_w: float = 28.0
	var stone_top: Color = Color(0.24, 0.48, 0.38) if biome_idx == 0 else (Color(0.70, 0.88, 0.98) if biome_idx == 1 else Color(0.42, 0.56, 0.52))
	var stone_face: Color = Color(0.11, 0.17, 0.15) if biome_idx == 0 else (Color(0.13, 0.22, 0.28) if biome_idx == 1 else Color(0.10, 0.15, 0.15))
	for i in steps:
		var sy: float = top_y + float(i) * step_h
		var sx: float = (base_x + float(i) * step_w) if dir_right else (base_x - float(i + 1) * step_w)
		var sh: float = bottom_y - sy
		# 转折投影
		canvas.draw_rect(Rect2(sx + (4.0 if dir_right else -4.0), sy + 5.0, step_w, sh), Color(0, 0, 0, 0.28))
		# 石阶立面
		canvas.draw_rect(Rect2(sx, sy, step_w, sh), stone_face.lightened(0.03 * float(i % 2)))
		# 顶面压边与转角高光
		canvas.draw_rect(Rect2(sx - 2.0, sy, step_w + 4.0, 7.0), stone_top)
		canvas.draw_line(Vector2(sx - 2.0, sy + 1.0), Vector2(sx + step_w + 2.0, sy + 1.0), Color(1, 1, 1, 0.36), 1.6)
		canvas.draw_rect(Rect2(sx, sy, step_w, sh), Color(0.02, 0.04, 0.04, 0.65), false, 1.4)


static func draw_platform_styled(canvas: CanvasItem, r: Rect2, style_biome: int, acc: Color, elapsed: float) -> void:
	# 下方柔和悬浮投影（一眼区分实心厚地面）
	draw_ink_blob(canvas, Vector2(r.position.x + r.size.x * 0.5, r.end.y + 11.0), r.size.x * 0.44, 6.0, Color(0, 0, 0, 0.26), Color(0, 0, 0, 0))
	# 弧形承重托架
	var br_c: Color = Color(0.28, 0.20, 0.14) if style_biome == 0 else (Color(0.22, 0.36, 0.44) if style_biome == 1 else Color(0.18, 0.32, 0.30))
	canvas.draw_arc(Vector2(r.position.x + 28.0, r.end.y + 2.0), 14.0, PI * 0.5, PI, 10, br_c.darkened(0.15), 3.6, true)
	canvas.draw_arc(Vector2(r.end.x - 28.0, r.end.y + 2.0), 14.0, 0.0, PI * 0.5, 10, br_c.darkened(0.15), 3.6, true)
	# 实体栈道 / 雕栏石檐 / 悬浮灵玉板身
	var body_c: Color = Color(0.27, 0.19, 0.13) if style_biome == 0 else (Color(0.19, 0.34, 0.42) if style_biome == 1 else Color(0.16, 0.30, 0.28))
	canvas.draw_rect(r, body_c)
	# 镂空木缝 / 雕纹装饰
	var sx: float = r.position.x + 18.0
	while sx < r.end.x - 14.0:
		if style_biome == 0:
			canvas.draw_line(Vector2(sx, r.position.y + 5.0), Vector2(sx, r.end.y - 3.0), body_c.darkened(0.32), 1.8)
		elif style_biome == 1:
			canvas.draw_rect(Rect2(sx - 5.0, r.position.y + 6.0, 10.0, 8.0), body_c.lightened(0.12), false, 1.4)
		else:
			var glow_a: float = 0.35 + 0.25 * sin(elapsed * 3.0 + sx * 0.05)
			canvas.draw_circle(Vector2(sx, r.position.y + r.size.y * 0.52), 2.8, Color(CYAN.r, CYAN.g, CYAN.b, glow_a))
		sx += 28.0
	# 清晰高亮可站立顶棱线
	canvas.draw_rect(Rect2(r.position.x - 2.0, r.position.y, r.size.x + 4.0, 6.0), acc.lerp(PAPER_WHITE, 0.30))
	canvas.draw_line(Vector2(r.position.x - 2.0, r.position.y + 1.0), Vector2(r.end.x + 2.0, r.position.y + 1.0), Color(1.0, 1.0, 1.0, 0.72), 1.8)
	canvas.draw_rect(r, Color(0.03, 0.06, 0.06, 0.80), false, 1.6)
	# 两端雕饰榫头
	canvas.draw_rect(Rect2(r.position.x - 6.0, r.position.y - 2.0, 10.0, r.size.y + 4.0), body_c.lightened(0.16))
	canvas.draw_rect(Rect2(r.end.x - 4.0, r.position.y - 2.0, 10.0, r.size.y + 4.0), body_c.lightened(0.16))
	# 轻盈垂藤 / 冰棱 / 灵玉灯穗
	var sway: float = sin(elapsed * 2.2 + r.position.x * 0.02) * 3.0
	if style_biome == 0:
		canvas.draw_line(Vector2(r.position.x + 12.0, r.end.y), Vector2(r.position.x + 12.0 + sway, r.end.y + 20.0), Color(0.28, 0.58, 0.40, 0.82), 2.2, true)
		canvas.draw_line(Vector2(r.end.x - 14.0, r.end.y), Vector2(r.end.x - 14.0 + sway * 0.8, r.end.y + 16.0), Color(0.28, 0.58, 0.40, 0.78), 2.0, true)
	elif style_biome == 1:
		for k in 3:
			var ix: float = r.position.x + 28.0 + float(k) * ((r.size.x - 56.0) * 0.5)
			canvas.draw_colored_polygon(PackedVector2Array([
				Vector2(ix - 4.0, r.end.y), Vector2(ix, r.end.y + 16.0 + float(k % 2) * 6.0), Vector2(ix + 4.0, r.end.y),
			]), Color(0.72, 0.92, 1.0, 0.72))
	else:
		for tx in [r.position.x + 10.0, r.end.x - 10.0]:
			canvas.draw_line(Vector2(tx, r.end.y), Vector2(tx + sway * 0.5, r.end.y + 14.0), Color(GOLD.r, GOLD.g, GOLD.b, 0.65), 1.8, true)
			canvas.draw_circle(Vector2(tx + sway * 0.5, r.end.y + 16.0), 3.6, Color(GOLD.r, GOLD.g, GOLD.b, 0.82))


static func draw_spikes_styled(canvas: CanvasItem, r: Rect2, is_ice: bool, elapsed: float) -> void:
	var pulse: float = 0.22 + 0.14 * sin(elapsed * 5.0)
	# 底部微弱绯红预警气晕
	canvas.draw_rect(Rect2(r.position.x - 8.0, r.end.y - 12.0, r.size.x + 16.0, 16.0), Color(0.92, 0.20, 0.28, pulse))
	# 深青铜/暗玉底座
	var base_c: Color = Color(0.14, 0.20, 0.24) if is_ice else Color(0.18, 0.16, 0.13)
	canvas.draw_rect(Rect2(r.position.x - 2.0, r.end.y - 9.0, r.size.x + 4.0, 9.0), base_c)
	canvas.draw_line(Vector2(r.position.x - 2.0, r.end.y - 9.0), Vector2(r.end.x + 2.0, r.end.y - 9.0), Color(GOLD.r, GOLD.g, GOLD.b, 0.45), 1.6)
	var cnt: int = maxi(1, int(r.size.x / 24.0))
	for k in cnt:
		var x0: float = r.position.x + float(k) * 24.0
		var tip := Vector2(x0 + 12.0, r.position.y - 3.0)
		var bl := Vector2(x0 + 2.0, r.end.y - 8.0)
		var mid_b := Vector2(x0 + 12.0, r.end.y - 8.0)
		var br := Vector2(x0 + 22.0, r.end.y - 8.0)
		var left_c: Color = Color(0.78, 0.94, 1.0) if is_ice else Color(0.84, 0.88, 0.92)
		var right_c: Color = Color(0.28, 0.52, 0.68) if is_ice else Color(0.26, 0.30, 0.36)
		canvas.draw_colored_polygon(PackedVector2Array([bl, tip, mid_b]), left_c)
		canvas.draw_colored_polygon(PackedVector2Array([mid_b, tip, br]), right_c)
		canvas.draw_polyline(PackedVector2Array([bl, tip, br]), Color(0.04, 0.06, 0.08), 1.5, true)
		# 锋尖微冷光
		canvas.draw_circle(tip, 1.8, PAPER_WHITE)


static func draw_portal_styled(canvas: CanvasItem, px: float, g_y: float, is_open: bool, elapsed: float) -> void:
	var stone_c := Color(0.14, 0.19, 0.18)
	var trim_c: Color = GOLD if is_open else Color(0.36, 0.48, 0.48)
	# 石阙双柱与飞檐顶梁
	canvas.draw_rect(Rect2(px - 58.0, g_y - 134.0, 16.0, 134.0), stone_c)
	canvas.draw_rect(Rect2(px + 42.0, g_y - 134.0, 16.0, 134.0), stone_c)
	canvas.draw_rect(Rect2(px - 62.0, g_y - 14.0, 24.0, 14.0), stone_c.lightened(0.08))
	canvas.draw_rect(Rect2(px + 38.0, g_y - 14.0, 24.0, 14.0), stone_c.lightened(0.08))
	var roof_pts := PackedVector2Array([
		Vector2(px - 80.0, g_y - 132.0),
		Vector2(px - 68.0, g_y - 150.0),
		Vector2(px + 68.0, g_y - 150.0),
		Vector2(px + 80.0, g_y - 132.0),
	])
	canvas.draw_colored_polygon(roof_pts, stone_c.lightened(0.05))
	canvas.draw_polyline(PackedVector2Array([roof_pts[0], roof_pts[1], roof_pts[2], roof_pts[3], roof_pts[0]]), trim_c, 2.2, true)
	# 旋转青金灵纹法阵
	var pc := Vector2(px, g_y - 68.0)
	if is_open:
		var pulse: float = 0.5 + 0.5 * sin(elapsed * 5.0)
		canvas.draw_circle(pc, 40.0 + pulse * 5.0, Color(CYAN.r, CYAN.g, CYAN.b, 0.22 + pulse * 0.14))
		canvas.draw_circle(pc, 26.0, Color(GOLD.r, GOLD.g, GOLD.b, 0.28 + pulse * 0.16))
		canvas.draw_arc(pc, 42.0, elapsed * 2.2, elapsed * 2.2 + TAU * 0.78, 28, GOLD, 3.8, true)
		canvas.draw_arc(pc, 32.0, -elapsed * 3.0, -elapsed * 3.0 + TAU * 0.72, 24, CYAN, 2.8, true)
		# 向上流光丝
		for i in 5:
			var lx: float = px - 26.0 + float(i) * 13.0
			var lt: float = fmod(elapsed * 1.4 + float(i) * 0.23, 1.0)
			var ly: float = g_y - 10.0 - lt * 116.0
			var la: float = sin(lt * PI) * 0.80
			canvas.draw_line(Vector2(lx, ly + 18.0), Vector2(lx, ly), Color(PAPER_WHITE.r, PAPER_WHITE.g, PAPER_WHITE.b, la), 2.0, true)
	else:
		canvas.draw_arc(pc, 38.0, 0.0, TAU, 24, Color(0.42, 0.56, 0.56, 0.36), 2.2, true)
		draw_star(canvas, pc, 12.0, 5.0, Color(0.55, 0.70, 0.70, 0.42), elapsed * 0.4)


static func draw_prop(canvas: CanvasItem, prop: Dictionary, biome_idx: int, elapsed: float) -> void:
	var p: Vector2 = prop["pos"] as Vector2
	var kind: String = String(prop["kind"])
	if kind == "lantern":
		var glow_p: float = 0.5 + 0.5 * sin(elapsed * 3.2 + p.x * 0.03)
		canvas.draw_circle(p + Vector2(0.0, -52.0), 34.0 + glow_p * 8.0, Color(GOLD.r, GOLD.g, GOLD.b, 0.14 + glow_p * 0.08))
		canvas.draw_rect(Rect2(p.x - 10.0, p.y - 10.0, 20.0, 10.0), Color(0.14, 0.18, 0.16))
		canvas.draw_rect(Rect2(p.x - 5.0, p.y - 44.0, 10.0, 34.0), Color(0.16, 0.22, 0.19))
		canvas.draw_rect(Rect2(p.x - 9.0, p.y - 60.0, 18.0, 16.0), Color(0.18, 0.24, 0.21))
		canvas.draw_rect(Rect2(p.x - 5.0, p.y - 56.0, 10.0, 9.0), Color(1.0, 0.86, 0.52, 0.88))
		canvas.draw_colored_polygon(PackedVector2Array([
			Vector2(p.x - 15.0, p.y - 60.0), Vector2(p.x, p.y - 72.0), Vector2(p.x + 15.0, p.y - 60.0),
		]), Color(0.12, 0.18, 0.16))
	elif kind == "moss_rock":
		draw_ink_blob(canvas, p + Vector2(0.0, -12.0), 24.0, 14.0, Color(0.10, 0.15, 0.14), Color(0.24, 0.48, 0.36, 0.65))
		draw_ink_blob(canvas, p + Vector2(18.0, -8.0), 14.0, 9.0, Color(0.08, 0.13, 0.12), Color(0.24, 0.48, 0.36, 0.55))
	elif kind == "bamboo_stump":
		canvas.draw_rect(Rect2(p.x - 8.0, p.y - 34.0, 16.0, 34.0), Color(0.13, 0.26, 0.19))
		canvas.draw_rect(Rect2(p.x - 10.0, p.y - 20.0, 20.0, 4.0), Color(0.20, 0.38, 0.27))
		canvas.draw_circle(p + Vector2(0.0, -34.0), 8.0, Color(0.28, 0.52, 0.36))
	elif kind == "jade_brazier":
		var fl_a: float = 0.65 + 0.3 * sin(elapsed * 7.0 + p.x)
		canvas.draw_circle(p + Vector2(0.0, -48.0), 26.0, Color(CYAN.r, CYAN.g, CYAN.b, 0.18 * fl_a))
		canvas.draw_rect(Rect2(p.x - 12.0, p.y - 24.0, 24.0, 24.0), Color(0.10, 0.18, 0.18))
		canvas.draw_colored_polygon(PackedVector2Array([
			Vector2(p.x - 18.0, p.y - 24.0), Vector2(p.x - 12.0, p.y - 38.0),
			Vector2(p.x + 12.0, p.y - 38.0), Vector2(p.x + 18.0, p.y - 24.0),
		]), Color(0.16, 0.28, 0.26))
		canvas.draw_circle(p + Vector2(0.0, -46.0), 8.0 + sin(elapsed * 12.0) * 2.0, Color(CYAN.r, CYAN.g, CYAN.b, fl_a))
		canvas.draw_circle(p + Vector2(0.0, -46.0), 4.0, PAPER_WHITE)
	elif kind == "gear_post":
		canvas.draw_rect(Rect2(p.x - 6.0, p.y - 46.0, 12.0, 46.0), Color(0.22, 0.16, 0.12))
		var g_ang: float = elapsed * 0.7 if biome_idx == 1 else 0.0
		canvas.draw_arc(p + Vector2(0.0, -44.0), 14.0, g_ang, g_ang + TAU * 0.88, 12, Color(GOLD.r, GOLD.g, GOLD.b, 0.52), 3.2, true)
		canvas.draw_circle(p + Vector2(0.0, -44.0), 5.0, ICE_BLUE)

