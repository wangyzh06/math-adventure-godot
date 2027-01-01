class_name GateBoons
extends RefCounted
## 「众生之门」过境三选一「灵纹赐福」系统：10 种可叠加至圆满（三重）。
## 派系：锋芒系 / 身法系 / 灵质系（全面切换为《罗小黑》灵质世界观命名）。

const MAX_LEVEL: int = 3

const BOON_ORDER: Array[String] = [
	"sword_chase", "wide_edge", "dive_shock", "armor_break",
	"thunder_parry", "frost_dash", "swift_step",
	"flame_art", "spirit_flow", "soul_mend",
]

const BOON_META := {
	"sword_chase": {
		"name": "追影灵锋",
		"school": "锋芒系",
		"color": Color(1.0, 0.78, 0.43),
		"desc": "终结式放出追踪灵气刃（伤害随重数递增）",
	},
	"wide_edge": {
		"name": "凌锋御刃",
		"school": "锋芒系",
		"color": Color(1.0, 0.62, 0.40),
		"desc": "刃弧射程 +12%/重，斩击伤害 +16%/重",
	},
	"dive_shock": {
		"name": "踏岳震浪",
		"school": "锋芒系",
		"color": Color(0.98, 0.72, 0.32),
		"desc": "落空重击激起横扫灵浪并震飞妖灵",
	},
	"armor_break": {
		"name": "破玄灵铭",
		"school": "锋芒系",
		"color": Color(1.0, 0.56, 0.64),
		"desc": "对玄盾、精英与首领伤害 +22%/重",
	},
	"thunder_parry": {
		"name": "惊雷灵反",
		"school": "身法系",
		"color": Color(1.0, 0.92, 0.36),
		"desc": "触发「灵反」时召来连锁灵雷劈击",
	},
	"frost_dash": {
		"name": "凝霜疾步",
		"school": "身法系",
		"color": Color(0.56, 0.87, 1.0),
		"desc": "闪步留霜雾，减速并冰封触及妖灵",
	},
	"swift_step": {
		"name": "御风折影",
		"school": "身法系",
		"color": Color(0.40, 0.90, 0.78),
		"desc": "闪步冷却缩短 18%/重，闪后首击必暴",
	},
	"flame_art": {
		"name": "离火灵诀",
		"school": "灵质系",
		"color": Color(1.0, 0.49, 0.26),
		"desc": "灵技与灵域终结附带持续灼燃",
	},
	"spirit_flow": {
		"name": "生息灵源",
		"school": "灵质系",
		"color": Color(0.53, 0.75, 1.0),
		"desc": "普攻与灵反灵力回复 +25%/重",
	},
	"soul_mend": {
		"name": "青露归元",
		"school": "灵质系",
		"color": Color(0.48, 0.90, 0.62),
		"desc": "击破妖灵累积回血，过境额外回复 15% 生命",
	},
}


static func get_level(boons: Dictionary, boon_id: String) -> int:
	if not boons.has(boon_id):
		return 0
	return clampi(int(boons[boon_id]), 0, MAX_LEVEL)


static func boon_meta(boon_id: String) -> Dictionary:
	if not BOON_META.has(boon_id):
		return {}
	return BOON_META[boon_id] as Dictionary


static func boon_name(boon_id: String) -> String:
	var d: Dictionary = boon_meta(boon_id)
	return String(d.get("name", boon_id))


static func boon_school(boon_id: String) -> String:
	var d: Dictionary = boon_meta(boon_id)
	return String(d.get("school", ""))


static func boon_desc(boon_id: String) -> String:
	var d: Dictionary = boon_meta(boon_id)
	return String(d.get("desc", ""))


static func boon_color(boon_id: String) -> Color:
	var d: Dictionary = boon_meta(boon_id)
	return d.get("color", GateArt.CYAN) as Color


static func level_label(cur_lv: int) -> String:
	if cur_lv <= 0:
		return "初成"
	elif cur_lv == 1:
		return "一重→二重"
	elif cur_lv == 2:
		return "二重→圆满"
	return "圆满"


static func total_picks(boons: Dictionary) -> int:
	var sum_v: int = 0
	for k in boons.keys():
		sum_v += clampi(int(boons[k]), 0, MAX_LEVEL)
	return sum_v


static func apply_boon(boons: Dictionary, boon_id: String) -> int:
	if not BOON_META.has(boon_id):
		return 0
	var next_lv: int = mini(MAX_LEVEL, get_level(boons, boon_id) + 1)
	boons[boon_id] = next_lv
	return next_lv


static func roll_choices(boons: Dictionary, count: int = 3, seed_val: int = 0) -> Array[String]:
	var pool: Array[String] = []
	for id in BOON_ORDER:
		if get_level(boons, id) < MAX_LEVEL:
			pool.append(id)
	if pool.is_empty():
		return []
	var rng := RandomNumberGenerator.new()
	if seed_val != 0:
		rng.seed = seed_val
	else:
		rng.randomize()
	var picks: Array[String] = []
	while picks.size() < count and not pool.is_empty():
		var idx: int = rng.randi_range(0, pool.size() - 1)
		picks.append(pool[idx])
		pool.remove_at(idx)
	return picks
