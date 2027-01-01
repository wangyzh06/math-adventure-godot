extends Node
## 存档、经济、成长与进度系统（对应旧版 game_store.dart）。

signal changed
signal toast(text: String, color: Color)

const SAVE_PATH := "user://math_adventure_save.json"
const REAL_BACKUP_PATH := "user://math_adventure_real_backup.json"
const DEBUG_SAVE_PATH := "user://math_adventure_debug_save.json"
const MAX_LEVEL := 30
const MAX_STARS := 5
const WRONG_PRACTICE_REWARD_PER_Q := 15
const WRONG_PRACTICE_DAILY_CAP := 150

# 隐藏调试模式运行时状态（默认严格关闭，开启时读写隔离到影子存档）
var debug_mode: bool = false
var debug_battle_assist: bool = false
var debug_full_ult: bool = false

var questions: Array = []
var stages: Array = []

# 基础资源
var hero_key := "xiaohei_human"
var unlocked_heroes: Array = ["xiaohei_human"]
var points := 0
var xp := 40
var level := 1
var coins := 160
var gems := 12
var xp_fruits := 3
var hero_shards := 5
var silver_keys := 2
var gold_keys := 1
var streak := 1

# 统计
var total_answered := 0
var total_correct := 0
var best_combo := 0
var formula_crits := 0
var opened_chests := 0
var heixiu_clears := 0

# 设置
var sfx_enabled := true
var bgm_enabled := true
var voice_enabled := true
var haptics_enabled := true

# 签到 / 每日
var checkin_count := 0
var last_checkin_date := ""
var daily_date := ""
var daily_correct := 0
var daily_max_combo := 0
var daily_ult_used := 0
var daily_heixiu_correct := 0
var claimed_daily: Array = []

# 成长
var hero_levels: Dictionary = {}
var hero_stars: Dictionary = {}
var owned_gear: Array = ["c_heixiu_bell"]
var equipped_gear: Dictionary = {"charm": "c_heixiu_bell"}

# 进度
var stage_stars: Dictionary = {}
var wrong_ids: Array = []
var wrong_book: Array = []
var wrong_practice_gold_today: int = 0
var wrong_practice_date: String = ""
var claimed_world_chests: Array = []
var claimed_achievements: Array = []
var unlocked_codex: Array = []
## 跨关继承的奥义能量（0..1，对应战斗内 ULT_COST 的比例）
var ult_charge := 0.0

# 众生之门（横版动作模式）
const GATE_TICKET_COST := 300
const GATE_MAX_COINS_PER_RUN := 180
var gate_tickets: int = 0
var gate_clears: int = 0
var gate_best_score: int = 0
var gate_best_remain_sec: int = 0
var gate_daily_buys: int = 0
var gate_buy_date: String = ""
var gate_best_stage: int = 0
var gate_saved_stage: int = 1
var gate_saved_hero: String = "xiaohei_human"
var gate_saved_boons: Dictionary = {}
var gate_saved_score: int = 0
var gate_has_continue: bool = false


func _ready() -> void:
	load_questions()
	_init_hero_defaults()
	load_save()
	_init_hero_defaults()
	ensure_daily()


func load_questions() -> void:
	var txt := FileAccess.get_file_as_string("res://assets/data/questions.json")
	var parsed = JSON.parse_string(txt)
	if typeof(parsed) != TYPE_ARRAY:
		push_error("questions.json 解析失败")
		return
	questions = parsed
	var grouped: Dictionary = {}
	for q in questions:
		var sid := str(q.get("set", ""))
		if not grouped.has(sid):
			grouped[sid] = []
		grouped[sid].append(q)
	stages.clear()
	for sid in grouped:
		var qs: Array = grouped[sid]
		var first: Dictionary = qs[0]
		var kp := str(first.get("kp", ""))
		if kp.ends_with("。"):
			kp = kp.substr(0, kp.length() - 1)
		stages.append({
			"id": sid,
			"bank": str(first.get("bank", "")),
			"world": str(first.get("world", "数字王国")),
			"title": kp,
			"questions": qs,
		})
	stages.sort_custom(func(a, b):
		var ia := GameData.WORLD_ORDER.find(a["world"])
		var ib := GameData.WORLD_ORDER.find(b["world"])
		if ia == -1:
			ia = 99
		if ib == -1:
			ib = 99
		if ia != ib:
			return ia < ib
		return str(a["id"]) < str(b["id"])
	)


func _init_hero_defaults() -> void:
	for k in GameData.HERO_ORDER:
		if not hero_levels.has(k):
			hero_levels[k] = 1
		if not hero_stars.has(k):
			hero_stars[k] = 1


func _today() -> String:
	return Time.get_date_string_from_system()


func active_save_path() -> String:
	return DEBUG_SAVE_PATH if debug_mode else SAVE_PATH


func ensure_daily() -> void:
	var t := _today()
	if daily_date != t:
		daily_date = t
		daily_correct = 0
		daily_max_combo = 0
		daily_ult_used = 0
		daily_heixiu_correct = 0
		claimed_daily.clear()
	if wrong_practice_date != t:
		wrong_practice_date = t
		wrong_practice_gold_today = 0


func save_game() -> void:
	var data := {
		"version": 1,
		"hero_key": hero_key, "unlocked_heroes": unlocked_heroes,
		"points": points, "xp": xp, "level": level, "coins": coins, "gems": gems,
		"xp_fruits": xp_fruits, "hero_shards": hero_shards,
		"silver_keys": silver_keys, "gold_keys": gold_keys, "streak": streak,
		"total_answered": total_answered, "total_correct": total_correct,
		"best_combo": best_combo, "formula_crits": formula_crits,
		"opened_chests": opened_chests, "heixiu_clears": heixiu_clears,
		"sfx_enabled": sfx_enabled, "bgm_enabled": bgm_enabled,
		"voice_enabled": voice_enabled, "haptics_enabled": haptics_enabled,
		"checkin_count": checkin_count, "last_checkin_date": last_checkin_date,
		"daily_date": daily_date, "daily_correct": daily_correct,
		"daily_max_combo": daily_max_combo, "daily_ult_used": daily_ult_used,
		"daily_heixiu_correct": daily_heixiu_correct, "claimed_daily": claimed_daily,
		"hero_levels": hero_levels, "hero_stars": hero_stars,
		"owned_gear": owned_gear, "equipped_gear": equipped_gear,
		"stage_stars": stage_stars, "wrong_ids": wrong_ids,
		"wrong_book": wrong_book,
		"wrong_practice_gold_today": wrong_practice_gold_today,
		"wrong_practice_date": wrong_practice_date,
		"claimed_world_chests": claimed_world_chests,
		"claimed_achievements": claimed_achievements, "unlocked_codex": unlocked_codex,
		"ult_charge": ult_charge,
		"gate_tickets": gate_tickets,
		"gate_clears": gate_clears,
		"gate_best_score": gate_best_score,
		"gate_best_remain_sec": gate_best_remain_sec,
		"gate_daily_buys": gate_daily_buys,
		"gate_buy_date": gate_buy_date,
		"gate_best_stage": gate_best_stage,
		"gate_saved_stage": gate_saved_stage,
		"gate_saved_hero": gate_saved_hero,
		"gate_saved_boons": gate_saved_boons,
		"gate_saved_score": gate_saved_score,
		"gate_has_continue": gate_has_continue,
	}
	var target_path: String = active_save_path()
	var f := FileAccess.open(target_path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data))
		f.close()


func load_save() -> void:
	var target_path: String = active_save_path()
	if not FileAccess.file_exists(target_path):
		return
	var txt := FileAccess.get_file_as_string(target_path)
	var d = JSON.parse_string(txt)
	if typeof(d) != TYPE_DICTIONARY:
		return
	hero_key = str(d.get("hero_key", "xiaohei_human"))
	unlocked_heroes = _str_array(d.get("unlocked_heroes", ["xiaohei_human"]))
	if not unlocked_heroes.has("xiaohei_human"):
		unlocked_heroes.push_front("xiaohei_human")
	if not unlocked_heroes.has(hero_key):
		hero_key = "xiaohei_human"
	points = int(d.get("points", 0))
	xp = int(d.get("xp", 40))
	level = int(d.get("level", 1))
	coins = int(d.get("coins", 160))
	gems = int(d.get("gems", 12))
	xp_fruits = int(d.get("xp_fruits", 3))
	hero_shards = int(d.get("hero_shards", 5))
	silver_keys = int(d.get("silver_keys", 2))
	gold_keys = int(d.get("gold_keys", 1))
	streak = int(d.get("streak", 1))
	total_answered = int(d.get("total_answered", 0))
	total_correct = int(d.get("total_correct", 0))
	best_combo = int(d.get("best_combo", 0))
	formula_crits = int(d.get("formula_crits", 0))
	opened_chests = int(d.get("opened_chests", 0))
	heixiu_clears = int(d.get("heixiu_clears", 0))
	sfx_enabled = bool(d.get("sfx_enabled", true))
	bgm_enabled = bool(d.get("bgm_enabled", true))
	voice_enabled = bool(d.get("voice_enabled", true))
	haptics_enabled = bool(d.get("haptics_enabled", true))
	checkin_count = int(d.get("checkin_count", 0))
	last_checkin_date = str(d.get("last_checkin_date", ""))
	daily_date = str(d.get("daily_date", ""))
	daily_correct = int(d.get("daily_correct", 0))
	daily_max_combo = int(d.get("daily_max_combo", 0))
	daily_ult_used = int(d.get("daily_ult_used", 0))
	daily_heixiu_correct = int(d.get("daily_heixiu_correct", 0))
	claimed_daily = _str_array(d.get("claimed_daily", []))
	var hl = d.get("hero_levels", {})
	if typeof(hl) == TYPE_DICTIONARY:
		for k in hl:
			hero_levels[str(k)] = int(hl[k])
	var hs = d.get("hero_stars", {})
	if typeof(hs) == TYPE_DICTIONARY:
		for k in hs:
			hero_stars[str(k)] = int(hs[k])
	owned_gear = _str_array(d.get("owned_gear", ["c_heixiu_bell"]))
	if not owned_gear.has("c_heixiu_bell"):
		owned_gear.append("c_heixiu_bell")
	var eg = d.get("equipped_gear", {})
	if typeof(eg) == TYPE_DICTIONARY:
		equipped_gear.clear()
		for k in eg:
			equipped_gear[str(k)] = str(eg[k])
	var ss = d.get("stage_stars", {})
	if typeof(ss) == TYPE_DICTIONARY:
		for k in ss:
			stage_stars[str(k)] = int(ss[k])
	wrong_ids = _str_array(d.get("wrong_ids", []))
	wrong_book = []
	var raw_wb: Variant = d.get("wrong_book", [])
	if raw_wb is Array:
		var wb_arr: Array = raw_wb as Array
		for item in wb_arr:
			if item is Dictionary:
				var it: Dictionary = item as Dictionary
				wrong_book.append({
					"key": str(it.get("key", "")),
					"source": str(it.get("source", "explore")),
					"world_name": str(it.get("world_name", "数字王国")),
					"question_id": str(it.get("question_id", "")),
					"prompt": str(it.get("prompt", "")),
					"user_answer": str(it.get("user_answer", "")),
					"correct_answer": str(it.get("correct_answer", "")),
					"explain": str(it.get("explain", "")),
					"wrong_count": maxi(1, int(it.get("wrong_count", 1))),
					"mastered": bool(it.get("mastered", false)),
					"updated_at": str(it.get("updated_at", "")),
				})
	wrong_practice_gold_today = maxi(0, int(d.get("wrong_practice_gold_today", 0)))
	wrong_practice_date = str(d.get("wrong_practice_date", ""))
	claimed_world_chests = _str_array(d.get("claimed_world_chests", []))
	claimed_achievements = _str_array(d.get("claimed_achievements", []))
	unlocked_codex = _str_array(d.get("unlocked_codex", []))
	ult_charge = clampf(float(d.get("ult_charge", 0.0)), 0.0, 1.0)
	gate_tickets = maxi(0, int(d.get("gate_tickets", 0)))
	gate_clears = maxi(0, int(d.get("gate_clears", 0)))
	gate_best_score = maxi(0, int(d.get("gate_best_score", 0)))
	gate_best_remain_sec = maxi(0, int(d.get("gate_best_remain_sec", 0)))
	gate_daily_buys = maxi(0, int(d.get("gate_daily_buys", 0)))
	gate_buy_date = str(d.get("gate_buy_date", ""))
	gate_best_stage = maxi(0, int(d.get("gate_best_stage", 0)))
	gate_saved_stage = maxi(1, int(d.get("gate_saved_stage", 1)))
	gate_saved_hero = str(d.get("gate_saved_hero", "xiaohei_human"))
	if not ["xiaohei_human", "wuxian", "luye"].has(gate_saved_hero):
		gate_saved_hero = "xiaohei_human"
	var raw_boons: Variant = d.get("gate_saved_boons", {})
	gate_saved_boons = {}
	if raw_boons is Dictionary:
		var rb: Dictionary = raw_boons as Dictionary
		for bk in rb.keys():
			var bks: String = String(bk)
			var blv: int = clampi(int(rb[bk]), 0, 3)
			if blv > 0:
				gate_saved_boons[bks] = blv
	gate_saved_score = maxi(0, int(d.get("gate_saved_score", 0)))
	gate_has_continue = bool(d.get("gate_has_continue", false))
	if gate_saved_stage <= 1 and gate_saved_boons.is_empty():
		gate_has_continue = false


func _str_array(v) -> Array:
	var out: Array = []
	if typeof(v) == TYPE_ARRAY:
		for x in v:
			out.append(str(x))
	return out


func reset_save() -> void:
	hero_key = "xiaohei_human"
	unlocked_heroes = ["xiaohei_human"]
	points = 0
	xp = 40
	level = 1
	coins = 160
	gems = 12
	xp_fruits = 3
	hero_shards = 5
	silver_keys = 2
	gold_keys = 1
	streak = 1
	total_answered = 0
	total_correct = 0
	best_combo = 0
	formula_crits = 0
	opened_chests = 0
	heixiu_clears = 0
	checkin_count = 0
	last_checkin_date = ""
	daily_date = ""
	daily_correct = 0
	daily_max_combo = 0
	daily_ult_used = 0
	daily_heixiu_correct = 0
	claimed_daily = []
	hero_levels = {}
	hero_stars = {}
	owned_gear = ["c_heixiu_bell"]
	equipped_gear = {"charm": "c_heixiu_bell"}
	stage_stars = {}
	wrong_ids = []
	wrong_book = []
	wrong_practice_gold_today = 0
	wrong_practice_date = ""
	claimed_world_chests = []
	claimed_achievements = []
	unlocked_codex = []
	ult_charge = 0.0
	gate_tickets = 0
	gate_clears = 0
	gate_best_score = 0
	gate_best_remain_sec = 0
	gate_daily_buys = 0
	gate_buy_date = ""
	gate_best_stage = 0
	gate_saved_stage = 1
	gate_saved_hero = "xiaohei_human"
	gate_saved_boons = {}
	gate_saved_score = 0
	gate_has_continue = false
	_init_hero_defaults()
	ensure_daily()
	save_game()
	changed.emit()


func add_reward(r: Dictionary) -> void:
	coins += int(r.get("coins", 0))
	gems += int(r.get("gems", 0))
	points += int(r.get("points", 0))
	xp_fruits += int(r.get("xp_fruits", 0))
	hero_shards += int(r.get("hero_shards", 0))
	silver_keys += int(r.get("silver_keys", 0))
	gold_keys += int(r.get("gold_keys", 0))
	var gid := str(r.get("gear", ""))
	if gid != "" and not owned_gear.has(gid):
		owned_gear.append(gid)
		var slot := str(GameData.GEAR.get(gid, {}).get("slot", ""))
		if slot != "" and not equipped_gear.has(slot):
			equipped_gear[slot] = gid
	changed.emit()


func total_stars() -> int:
	var s := 0
	for k in stage_stars:
		s += int(stage_stars[k])
	return s


func world_stars(world: String) -> int:
	var s := 0
	for st in stages:
		if st["world"] == world:
			s += int(stage_stars.get(st["id"], 0))
	return s


func world_stages(world: String) -> Array:
	var out: Array = []
	for i in stages.size():
		if stages[i]["world"] == world:
			out.append(i)
	return out


func is_stage_unlocked(idx: int) -> bool:
	if idx <= 0:
		return true
	if idx >= stages.size():
		return false
	var prev_id := str(stages[idx - 1]["id"])
	return int(stage_stars.get(prev_id, 0)) >= 1


func latest_unlocked_stage() -> int:
	var last := 0
	for i in stages.size():
		if is_stage_unlocked(i):
			last = i
	return last


func latest_incomplete_stage() -> int:
	for i in stages.size():
		if is_stage_unlocked(i) and int(stage_stars.get(stages[i]["id"], 0)) == 0:
			return i
	return latest_unlocked_stage()


func hero_stats(key: String) -> Dictionary:
	var meta: Dictionary = GameData.HEROES.get(key, GameData.HEROES["xiaohei_human"])
	var lv := int(hero_levels.get(key, 1))
	var st := int(hero_stars.get(key, 1))
	var atk := int(meta["atk"]) + (lv - 1) * 2 + (st - 1) * 3
	var crit := int(meta["crit"]) + (st - 1) * 2
	var max_hp := int(meta["hp"])
	if st >= 3:
		max_hp += 1
	if st >= 5:
		max_hp += 1
	var ult_bonus := 0
	for slot in GameData.GEAR_SLOTS:
		var gid := str(equipped_gear.get(slot, ""))
		if gid != "":
			var g: Dictionary = GameData.GEAR.get(gid, {})
			atk += int(g.get("atk", 0))
			crit += int(g.get("crit", 0))
			max_hp += int(g.get("hp", 0))
			ult_bonus += int(g.get("ult", 0))
	return {"atk": atk, "crit": crit, "max_hp": max_hp, "ult_bonus": ult_bonus, "level": lv, "stars": st}


func hero_level_cost(key: String) -> int:
	return 50 + int(hero_levels.get(key, 1)) * 35


func hero_star_cost(key: String) -> int:
	var st := int(hero_stars.get(key, 1))
	return st + 1


func unlock_hero(key: String) -> bool:
	if unlocked_heroes.has(key):
		return false
	var cost := int(GameData.hero(key)["cost"])
	if points < cost:
		toast.emit("积分不足，还需要 %d 积分" % (cost - points), UIKit.GOLD)
		return false
	points -= cost
	unlocked_heroes.append(key)
	hero_key = key
	save_game()
	changed.emit()
	toast.emit("解锁成功：%s" % GameData.hero(key)["name"], UIKit.TEAL)
	return true


func select_hero(key: String) -> bool:
	if not unlocked_heroes.has(key):
		return false
	hero_key = key
	save_game()
	changed.emit()
	return true


func level_up_hero(key: String) -> bool:
	var lv := int(hero_levels.get(key, 1))
	if lv >= MAX_LEVEL:
		toast.emit("已达到最高等级", UIKit.MUTED)
		return false
	var cost := hero_level_cost(key)
	if coins < cost or xp_fruits < 1:
		toast.emit("需要 %d 金币 + 1 灵果" % cost, UIKit.GOLD)
		return false
	coins -= cost
	xp_fruits -= 1
	hero_levels[key] = lv + 1
	save_game()
	changed.emit()
	toast.emit("%s 升至 Lv.%d" % [GameData.hero(key)["short"], lv + 1], UIKit.TEAL)
	return true


func star_up_hero(key: String) -> bool:
	var st := int(hero_stars.get(key, 1))
	if st >= MAX_STARS:
		toast.emit("已达到最高星级", UIKit.MUTED)
		return false
	var need_shards := hero_star_cost(key)
	var need_coins := 100 * st
	if hero_shards < need_shards or coins < need_coins:
		toast.emit("需要 %d 碎片 + %d 金币" % [need_shards, need_coins], UIKit.GOLD)
		return false
	hero_shards -= need_shards
	coins -= need_coins
	hero_stars[key] = st + 1
	save_game()
	changed.emit()
	toast.emit("%s 突破至 %d★" % [GameData.hero(key)["short"], st + 1], UIKit.GOLD)
	return true


func equip_gear(slot: String, gid: String) -> void:
	if gid != "" and not owned_gear.has(gid):
		return
	if gid == "":
		equipped_gear.erase(slot)
	else:
		if str(GameData.GEAR.get(gid, {}).get("slot", "")) != slot:
			return
		equipped_gear[slot] = gid
	save_game()
	changed.emit()


func open_chest(kind: String) -> Dictionary:
	var c: Dictionary = GameData.CHESTS.get(kind, {})
	if c.is_empty():
		return {}
	if kind == "wood":
		if coins < int(c["cost_coins"]):
			toast.emit("金币不足，需要 %d 金币" % int(c["cost_coins"]), UIKit.GOLD)
			return {}
		coins -= int(c["cost_coins"])
	elif kind == "silver":
		if silver_keys < 1:
			toast.emit("没有秘银钥匙了", UIKit.GOLD)
			return {}
		silver_keys -= 1
	elif kind == "gold":
		if gold_keys < 1:
			toast.emit("没有金龙钥匙了", UIKit.GOLD)
			return {}
		gold_keys -= 1
	opened_chests += 1
	var r := {"coins": 0, "gems": 0, "points": 0, "xp_fruits": 0, "hero_shards": 0, "gear": ""}
	var gear_pool: Array = []
	if kind == "wood":
		r["coins"] = randi_range(25, 55)
		r["points"] = randi_range(1, 4)
		if randf() < 0.5:
			r["xp_fruits"] = 1
		if randf() < 0.35:
			r["hero_shards"] = 1
		gear_pool = ["w_abacus", "a_bamboo_cloak"]
		if randf() < 0.22:
			r["gear"] = gear_pool[randi() % gear_pool.size()]
	elif kind == "silver":
		r["coins"] = randi_range(90, 170)
		r["gems"] = randi_range(2, 5)
		r["points"] = randi_range(4, 10)
		r["hero_shards"] = randi_range(1, 2)
		gear_pool = ["w_silver_lance", "a_cloud_robe", "c_compass"]
		if randf() < 0.6:
			r["gear"] = gear_pool[randi() % gear_pool.size()]
	else:
		r["coins"] = randi_range(220, 400)
		r["gems"] = randi_range(6, 12)
		r["points"] = randi_range(10, 20)
		r["hero_shards"] = randi_range(2, 4)
		gear_pool = ["w_star_ruler", "a_jade_mail", "c_domain_seal"]
		r["gear"] = gear_pool[randi() % gear_pool.size()]
	var got_gear := str(r["gear"])
	var duplicate_gear := got_gear != "" and owned_gear.has(got_gear)
	if duplicate_gear:
		r["gear"] = ""
		r["coins"] = int(r["coins"]) + 120
	add_reward(r)
	save_game()
	return {"rewards": r, "duplicate_gear": got_gear if duplicate_gear else ""}


func claim_checkin() -> Dictionary:
	var today := _today()
	if last_checkin_date == today:
		toast.emit("今天已经签到过了", UIKit.MUTED)
		return {}
	var idx := checkin_count % GameData.CHECKIN_REWARDS.size()
	var reward: Dictionary = GameData.CHECKIN_REWARDS[idx]
	checkin_count += 1
	last_checkin_date = today
	add_reward(reward)
	save_game()
	return reward


func daily_progress(q: Dictionary) -> int:
	return int(get(str(q["metric"])))


func claim_daily(id: String) -> bool:
	if claimed_daily.has(id):
		return false
	for q in GameData.DAILY_QUESTS:
		if q["id"] == id:
			if daily_progress(q) < int(q["target"]):
				return false
			coins += int(q["reward_coins"])
			gems += int(q["reward_gems"])
			claimed_daily.append(id)
			save_game()
			changed.emit()
			toast.emit("领取成功：%s" % q["title"], UIKit.TEAL)
			return true
	return false


func achievement_progress(a: Dictionary) -> int:
	var metric := str(a["metric"])
	if metric == "total_stars":
		return total_stars()
	return int(get(metric))


func claim_achievement(id: String) -> bool:
	if claimed_achievements.has(id):
		return false
	for a in GameData.ACHIEVEMENTS:
		if a["id"] == id:
			if achievement_progress(a) < int(a["target"]):
				return false
			coins += int(a["reward_coins"])
			gems += int(a["reward_gems"])
			claimed_achievements.append(id)
			save_game()
			changed.emit()
			toast.emit("成就达成：%s" % a["title"], UIKit.GOLD)
			return true
	return false


func world_chest_key(world: String, threshold: int) -> String:
	return "%s_%d" % [world, threshold]


func claim_world_chest(world: String, threshold: int) -> bool:
	var key := world_chest_key(world, threshold)
	if claimed_world_chests.has(key):
		return false
	if world_stars(world) < threshold:
		toast.emit("还需集齐 %d 颗星" % threshold, UIKit.MUTED)
		return false
	claimed_world_chests.append(key)
	coins += 60 + threshold * 20
	gems += 2 + threshold / 3
	points += 3 + threshold
	save_game()
	changed.emit()
	toast.emit("领取星图宝箱：金币 +%d · 灵晶 +%d" % [60 + threshold * 20, 2 + threshold / 3], UIKit.GOLD)
	return true


func unlock_codex(id: String, cost: int) -> bool:
	if unlocked_codex.has(id):
		return false
	if coins < cost:
		toast.emit("金币不足，还需要 %d 金币" % (cost - coins), UIKit.GOLD)
		return false
	coins -= cost
	unlocked_codex.append(id)
	save_game()
	changed.emit()
	toast.emit("图鉴已解锁", UIKit.TEAL)
	return true


func record_answer(correct: bool, used_expr_crit: bool, combo_now: int) -> void:
	ensure_daily()
	total_answered += 1
	if correct:
		total_correct += 1
		daily_correct += 1
	if combo_now > best_combo:
		best_combo = combo_now
	if combo_now > daily_max_combo:
		daily_max_combo = combo_now
	if used_expr_crit:
		formula_crits += 1


func record_ult() -> void:
	ensure_daily()
	daily_ult_used += 1


func record_heixiu_correct() -> void:
	ensure_daily()
	daily_heixiu_correct += 1


func finish_stage(stage_id: String, stars: int, correct: int, total: int) -> Dictionary:
	ensure_daily()
	var old := int(stage_stars.get(stage_id, 0))
	var first_clear := old == 0
	if stars > old:
		stage_stars[stage_id] = stars
	var lv_before := level
	var reward_coins := 30 + stars * 20 + correct * 2
	var reward_points := 10 + stars * 8 + correct
	var reward_xp := 40 + stars * 15 + correct * 2
	if first_clear:
		reward_coins += 30
	coins += reward_coins
	points += reward_points
	xp += reward_xp
	while xp >= level * 100 and level < 50:
		xp -= level * 100
		level += 1
	save_game()
	changed.emit()
	return {
		"coins": reward_coins, "points": reward_points, "xp": reward_xp,
		"first_clear": first_clear, "level_up": level > lv_before,
		"level": level, "stars": stars,
	}


func finish_heixiu() -> void:
	heixiu_clears += 1
	save_game()
	changed.emit()


func get_gate_ticket_cost() -> int:
	return GATE_TICKET_COST


func buy_gate_ticket() -> Dictionary:
	var cost: int = get_gate_ticket_cost()
	if coins < cost:
		var miss: int = cost - coins
		var msg: String = "金币不足，还需 %d 金币" % miss
		toast.emit(msg, UIKit.GOLD)
		return {"ok": false, "reason": msg}
	var today: String = _today()
	if gate_buy_date != today:
		gate_buy_date = today
		gate_daily_buys = 0
	coins -= cost
	gate_tickets += 1
	gate_daily_buys += 1
	save_game()
	changed.emit()
	toast.emit("成功兑换 1 张门钥（当前 %d 张）" % gate_tickets, UIKit.TEAL)
	return {"ok": true, "reason": ""}


func consume_gate_ticket() -> bool:
	if gate_tickets <= 0:
		return false
	gate_tickets -= 1
	save_game()
	changed.emit()
	return true


func save_gate_checkpoint(stage: int, hero: String, boons: Dictionary, score_val: int) -> void:
	var st: int = maxi(1, stage)
	var clean_boons: Dictionary = {}
	for bk in boons.keys():
		var bks: String = String(bk)
		var blv: int = clampi(int(boons[bk]), 0, 3)
		if blv > 0:
			clean_boons[bks] = blv
	var h: String = hero if ["xiaohei_human", "wuxian", "luye"].has(hero) else "xiaohei_human"
	if st > gate_best_stage:
		gate_best_stage = st
	gate_saved_stage = st
	gate_saved_hero = h
	gate_saved_boons = clean_boons
	gate_saved_score = maxi(0, score_val)
	gate_has_continue = (st > 1) or (not clean_boons.is_empty())
	save_game()
	changed.emit()


func clear_gate_checkpoint() -> void:
	gate_saved_stage = 1
	gate_saved_hero = "xiaohei_human"
	gate_saved_boons = {}
	gate_saved_score = 0
	gate_has_continue = false
	save_game()
	changed.emit()


func finish_gate(cleared: bool, score_val: int, remain_sec: int, picked_coins: int, stage_idx: int = 1) -> Dictionary:
	var st: int = maxi(1, stage_idx)
	var loop_num: int = int((st - 1) / 3) + 1
	var reward_coins: int = clampi(picked_coins, 0, GATE_MAX_COINS_PER_RUN)
	var reward_gems: int = mini(20, int(st / 2) + loop_num)
	var reward_fruits: int = mini(10, int(st / 3))
	var reward_shards: int = mini(12, int((st + 1) / 2))
	var grade: String = "C"
	if cleared or st >= 4:
		if cleared:
			gate_clears += 1
		if st >= 7 or (remain_sec >= 120 and score_val >= 2800):
			grade = "S"
			reward_coins = mini(GATE_MAX_COINS_PER_RUN, reward_coins + 60)
			reward_gems += 6
			reward_fruits += 2
			reward_shards += 3
		elif st >= 4 or (remain_sec >= 60 and score_val >= 1800):
			grade = "A"
			reward_coins = mini(GATE_MAX_COINS_PER_RUN, reward_coins + 40)
			reward_gems += 4
			reward_fruits += 1
			reward_shards += 2
		else:
			grade = "B"
			reward_coins = mini(GATE_MAX_COINS_PER_RUN, reward_coins + 25)
			reward_gems += 2
			reward_fruits += 1
			reward_shards += 1
		if cleared and remain_sec > gate_best_remain_sec:
			gate_best_remain_sec = remain_sec
	if st > gate_best_stage:
		gate_best_stage = st
	if score_val > gate_best_score:
		gate_best_score = score_val
	# 双重封顶，确保单局金币严格低于 300 门票
	reward_coins = clampi(reward_coins, 0, GATE_MAX_COINS_PER_RUN)
	coins += reward_coins
	gems += reward_gems
	xp_fruits += reward_fruits
	hero_shards += reward_shards
	save_game()
	changed.emit()
	return {
		"cleared": cleared,
		"grade": grade,
		"stage": st,
		"loop": loop_num,
		"coins": reward_coins,
		"gems": reward_gems,
		"xp_fruits": reward_fruits,
		"hero_shards": reward_shards,
		"best_score": gate_best_score,
		"best_stage": gate_best_stage,
		"best_remain_sec": gate_best_remain_sec,
	}


# ===== 怪物图鉴自动解锁（遭遇或击败） =====

func unlock_monster_codex(monster_key: String) -> void:
	if not GameData.MONSTERS.has(monster_key):
		return
	var meta: Dictionary = GameData.MONSTERS[monster_key]
	var cid: String = str(meta.get("codex_id", "boss_" + monster_key))
	if not unlocked_codex.has(cid):
		unlocked_codex.append(cid)
		save_game()
		changed.emit()


# ===== 错题本（错题灵册） =====

func record_wrong_question(entry: Dictionary) -> void:
	ensure_daily()
	var src: String = str(entry.get("source", "explore"))
	var wname: String = str(entry.get("world_name", "数字王国"))
	var qid: String = str(entry.get("question_id", ""))
	var prompt_str: String = str(entry.get("prompt", "")).strip_edges()
	var key: String = str(entry.get("key", ""))
	if key == "":
		if qid != "":
			key = "%s:%s" % [src, qid]
		else:
			key = "%s:%s" % [src, prompt_str]
	var now_str: String = Time.get_datetime_string_from_system(false, true)
	var user_ans: String = str(entry.get("user_answer", ""))
	var correct_ans: String = str(entry.get("correct_answer", ""))
	var explain_str: String = str(entry.get("explain", ""))
	if qid != "" and not wrong_ids.has(qid):
		wrong_ids.append(qid)
	for i in wrong_book.size():
		var item: Dictionary = wrong_book[i] as Dictionary
		if str(item.get("key", "")) == key:
			item["wrong_count"] = int(item.get("wrong_count", 1)) + 1
			item["user_answer"] = user_ans
			if correct_ans != "":
				item["correct_answer"] = correct_ans
			if explain_str != "":
				item["explain"] = explain_str
			item["mastered"] = false
			item["updated_at"] = now_str
			wrong_book[i] = item
			save_game()
			changed.emit()
			return
	wrong_book.push_front({
		"key": key,
		"source": src,
		"world_name": wname,
		"question_id": qid,
		"prompt": prompt_str,
		"user_answer": user_ans,
		"correct_answer": correct_ans,
		"explain": explain_str,
		"wrong_count": 1,
		"mastered": false,
		"updated_at": now_str,
	})
	save_game()
	changed.emit()


func mark_wrong_mastered(key: String) -> bool:
	for i in wrong_book.size():
		var item: Dictionary = wrong_book[i] as Dictionary
		if str(item.get("key", "")) == key:
			item["mastered"] = true
			item["updated_at"] = Time.get_datetime_string_from_system(false, true)
			wrong_book[i] = item
			save_game()
			changed.emit()
			return true
	return false


func get_wrong_questions(filter_world: String = "", include_mastered: bool = false) -> Array:
	var out: Array = []
	for item_v in wrong_book:
		if not (item_v is Dictionary):
			continue
		var item: Dictionary = item_v as Dictionary
		var is_mastered: bool = bool(item.get("mastered", false))
		if not include_mastered and is_mastered:
			continue
		if filter_world != "" and filter_world != "全部":
			if str(item.get("world_name", "")) != filter_world:
				continue
		out.append(item)
	return out


func wrong_pending_count() -> int:
	var count: int = 0
	for item_v in wrong_book:
		if item_v is Dictionary:
			var item: Dictionary = item_v as Dictionary
			if not bool(item.get("mastered", false)):
				count += 1
	return count


func claim_wrong_practice_reward() -> int:
	ensure_daily()
	var remain: int = maxi(0, WRONG_PRACTICE_DAILY_CAP - wrong_practice_gold_today)
	var grant: int = mini(WRONG_PRACTICE_REWARD_PER_Q, remain)
	if grant > 0:
		coins += grant
		wrong_practice_gold_today += grant
		save_game()
		changed.emit()
	return grant


func find_question_by_id(qid: String) -> Dictionary:
	if qid == "":
		return {}
	for q_v in questions:
		if q_v is Dictionary:
			var q: Dictionary = q_v as Dictionary
			if str(q.get("id", "")) == qid:
				return q
	return {}


func inject_sample_wrong_questions() -> void:
	var samples: Array = [
		{
			"key": "dbg_sample_1", "source": "explore", "world_name": "数字王国",
			"question_id": "", "prompt": "一件外套原价 200 元，先打八折再打九折，现价是多少元？",
			"user_answer": "140", "correct_answer": "144",
			"explain": "折上折要连乘：200 × 0.8 × 0.9 = 144 元，不是直接打七折。",
		},
		{
			"key": "dbg_sample_2", "source": "explore", "world_name": "速度世界",
			"question_id": "", "prompt": "甲车每小时行 60 km，乙车每小时行 40 km，两地相距 250 km 相向而行，几小时相遇？",
			"user_answer": "3", "correct_answer": "2.5",
			"explain": "相遇时间 = 路程和 ÷ 速度和 = 250 ÷ (60 + 40) = 2.5 小时。",
		},
		{
			"key": "dbg_sample_3", "source": "explore", "world_name": "规律森林",
			"question_id": "", "prompt": "5 支队伍进行单循环比赛（每两队赛一场），一共要赛多少场？",
			"user_answer": "20", "correct_answer": "10",
			"explain": "单循环场数 = n×(n−1)÷2 = 5×4÷2 = 10 场。",
		},
		{
			"key": "dbg_sample_4", "source": "explore", "world_name": "空间城堡",
			"question_id": "", "prompt": "长 5、宽 4、高 3 的长方体木箱，最多能装几个棱长为 2 的正方体？",
			"user_answer": "7", "correct_answer": "4",
			"explain": "不能除总体积！长宽高分别取整：⌊5/2⌋ × ⌊4/2⌋ × ⌊3/2⌋ = 2 × 2 × 1 = 4。",
		},
		{
			"key": "dbg_sample_5", "source": "explore", "world_name": "逻辑迷宫",
			"question_id": "", "prompt": "鸡兔同笼共 10 个头、28 只脚，兔子有几只？",
			"user_answer": "6", "correct_answer": "4",
			"explain": "假设全为鸡有 20 只脚，兔 = (28 − 20) ÷ (4 − 2) = 4 只。",
		},
		{
			"key": "dbg_sample_6", "source": "heixiu", "world_name": "嘿咻口算",
			"question_id": "", "prompt": "83 − 47",
			"user_answer": "44", "correct_answer": "36",
			"explain": "个位 3 减 7 不够借 1 当 13−7=6，十位 7−4=3，结果 36。",
		},
	]
	for s in samples:
		record_wrong_question(s as Dictionary)


# ===== 隐藏调试模式（影子存档 100% 隔离真实存档） =====

func enable_debug_mode() -> void:
	if debug_mode:
		apply_debug_max_all()
		return
	# 先落盘当前真实进度，并备份真实存档（已有备份不覆盖）
	save_game()
	if not FileAccess.file_exists(REAL_BACKUP_PATH) and FileAccess.file_exists(SAVE_PATH):
		var raw_real: String = FileAccess.get_file_as_string(SAVE_PATH)
		var bf := FileAccess.open(REAL_BACKUP_PATH, FileAccess.WRITE)
		if bf != null:
			bf.store_string(raw_real)
			bf.close()
	debug_mode = true
	debug_battle_assist = false
	debug_full_ult = false
	apply_debug_max_all()
	toast.emit("已进入调试模式（影子存档已隔离）", UIKit.GOLD)


func apply_debug_max_all() -> void:
	coins = 999999
	points = 999999
	gems = 99999
	xp_fruits = 99999
	hero_shards = 9999
	silver_keys = 999
	gold_keys = 999
	gate_tickets = 999
	level = 50
	xp = 0
	ult_charge = 1.0
	unlocked_heroes = []
	for hk in GameData.HERO_ORDER:
		var hks: String = str(hk)
		unlocked_heroes.append(hks)
		hero_levels[hks] = MAX_LEVEL
		hero_stars[hks] = MAX_STARS
	stage_stars = {}
	for st_v in stages:
		if st_v is Dictionary:
			var st: Dictionary = st_v as Dictionary
			stage_stars[str(st.get("id", ""))] = 3
	owned_gear = []
	for gid in GameData.GEAR.keys():
		owned_gear.append(str(gid))
	equipped_gear = {
		"weapon": "w_star_ruler",
		"armor": "a_jade_mail",
		"charm": "c_domain_seal",
	}
	unlocked_codex = []
	for c_v in GameData.CODEX_CHARACTERS:
		if c_v is Dictionary:
			var cid: String = str((c_v as Dictionary).get("id", ""))
			if cid != "" and not unlocked_codex.has(cid):
				unlocked_codex.append(cid)
	for b_v in GameData.all_codex_bosses():
		if b_v is Dictionary:
			var bid: String = str((b_v as Dictionary).get("id", ""))
			if bid != "" and not unlocked_codex.has(bid):
				unlocked_codex.append(bid)
	for s_v in GameData.CODEX_STORIES:
		if s_v is Dictionary:
			var sid: String = str((s_v as Dictionary).get("id", ""))
			if sid != "" and not unlocked_codex.has(sid):
				unlocked_codex.append(sid)
	total_correct = maxi(total_correct, 100)
	best_combo = maxi(best_combo, 20)
	formula_crits = maxi(formula_crits, 10)
	checkin_count = maxi(checkin_count, 7)
	opened_chests = maxi(opened_chests, 10)
	save_game()
	changed.emit()


func disable_debug_mode() -> void:
	if not debug_mode:
		return
	debug_battle_assist = false
	debug_full_ult = false
	debug_mode = false
	# 如有备份则恢复真实存档文件，确保真实进度 0 污染
	if FileAccess.file_exists(REAL_BACKUP_PATH):
		var raw_bak: String = FileAccess.get_file_as_string(REAL_BACKUP_PATH)
		var rf := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
		if rf != null:
			rf.store_string(raw_bak)
			rf.close()
		DirAccess.remove_absolute(ProjectSettings.globalize_path(REAL_BACKUP_PATH))
	# 重新读回真实存档（先清空内存容器避免影子状态残留）
	stage_stars = {}
	wrong_ids = []
	wrong_book = []
	claimed_world_chests = []
	claimed_achievements = []
	unlocked_codex = []
	owned_gear = ["c_heixiu_bell"]
	equipped_gear = {"charm": "c_heixiu_bell"}
	hero_levels = {}
	hero_stars = {}
	if FileAccess.file_exists(SAVE_PATH):
		load_save()
	else:
		reset_save()
	_init_hero_defaults()
	ensure_daily()
	changed.emit()
	toast.emit("已退出调试模式并恢复真实存档", UIKit.TEAL)
