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
