extends Node
## RPG 系统逻辑测试：经济、解锁、成长、装备、签到、任务、成就、图鉴、星图宝箱。

var _fails := 0

func _check(cond: bool, label: String) -> void:
	if cond:
		print("[PASS] ", label)
	else:
		_fails += 1
		print("[FAIL] ", label)

func _ready() -> void:
	GameState.reset_save()
	# 初始状态
	_check(GameState.unlocked_heroes == ["xiaohei_human"], "only default hero unlocked")
	_check(GameState.hero_key == "xiaohei_human", "default hero selected")
	# 解锁角色
	GameState.points = 200
	_check(GameState.unlock_hero("xiaohei_cat"), "unlock cat hero with points")
	_check(GameState.points == 80 and GameState.unlocked_heroes.has("xiaohei_cat"), "points deducted / hero added")
	_check(GameState.hero_key == "xiaohei_cat", "new hero auto selected")
	_check(GameState.select_hero("xiaohei_human"), "select default hero")
	# 升级
	GameState.coins = 1000
	GameState.xp_fruits = 5
	var lv0: int = int(GameState.hero_levels["xiaohei_human"])
	var atk0: int = int(GameState.hero_stats("xiaohei_human")["atk"])
	_check(GameState.level_up_hero("xiaohei_human"), "level up hero")
	_check(int(GameState.hero_levels["xiaohei_human"]) == lv0 + 1, "level incremented")
	_check(int(GameState.hero_stats("xiaohei_human")["atk"]) == atk0 + 2, "atk +2 on level up")
	# 升星
	GameState.hero_shards = 20
	var st0: int = int(GameState.hero_stars["xiaohei_human"])
	_check(GameState.star_up_hero("xiaohei_human"), "star up hero")
	_check(int(GameState.hero_stars["xiaohei_human"]) == st0 + 1, "star incremented")
	# 装备
	var atk1: int = int(GameState.hero_stats("xiaohei_human")["atk"])
	GameState.add_reward({"gear": "w_abacus"})
	_check(GameState.owned_gear.has("w_abacus"), "gear added to inventory")
	_check(int(GameState.hero_stats("xiaohei_human")["atk"]) == atk1 + 8, "gear auto-equipped and bonus applied")
	GameState.equip_gear("weapon", "")
	_check(int(GameState.hero_stats("xiaohei_human")["atk"]) == atk1, "unequip removes bonus")
	GameState.equip_gear("weapon", "w_abacus")
	_check(int(GameState.hero_stats("xiaohei_human")["atk"]) == atk1 + 8, "weapon atk bonus applied")
	# 宝箱
	GameState.coins = 500
	GameState.silver_keys = 2
	GameState.gold_keys = 1
	var chest1 := GameState.open_chest("wood")
	_check(not chest1.is_empty(), "wood chest opened")
	var chest2 := GameState.open_chest("silver")
	_check(not chest2.is_empty() and GameState.silver_keys == 1, "silver chest uses key")
	var chest3 := GameState.open_chest("gold")
	_check(not chest3.is_empty() and GameState.gold_keys == 0, "gold chest uses key")
	_check(GameState.opened_chests == 3, "opened chest counter")
	# 签到
	var c1 := GameState.claim_checkin()
	_check(not c1.is_empty(), "first checkin succeeds")
	var c2 := GameState.claim_checkin()
	_check(c2.is_empty(), "second checkin same day rejected")
	# 每日任务
	GameState.daily_correct = 10
	_check(GameState.claim_daily("dq_answer"), "daily quest claim")
	_check(not GameState.claim_daily("dq_answer"), "daily quest cannot double claim")
	# 成就
	GameState.total_correct = 10
	_check(GameState.claim_achievement("a_ans10"), "achievement claim")
	# 图鉴
	GameState.coins = 500
	_check(GameState.unlock_codex("ch_xiaohei", 60), "codex unlock")
	_check(GameState.unlocked_codex.has("ch_xiaohei"), "codex entry recorded")
	# 关卡解锁
	GameState.stage_stars.clear()
	_check(GameState.is_stage_unlocked(0), "stage 0 unlocked")
	_check(not GameState.is_stage_unlocked(1), "stage 1 locked without 1 star")
	GameState.stage_stars["KP01-A"] = 1
	_check(GameState.is_stage_unlocked(1), "stage 1 unlocked with 1 star")
	# 星图宝箱
	GameState.stage_stars["KP01-A"] = 3
	_check(GameState.claim_world_chest("数字王国", 3), "world chest claim")
	_check(not GameState.claim_world_chest("数字王国", 3), "world chest cannot double claim")
	# 结算
	var r := GameState.finish_stage("KP01-A", 2, 10, 12)
	_check(int(GameState.stage_stars["KP01-A"]) == 3 and r["stars"] == 2, "stage result keeps max stars")
	_check(int(r["coins"]) > 0 and int(r["points"]) > 0, "stage rewards granted")
	# 重置
	GameState.reset_save()
	_check(GameState.coins == 160 and GameState.unlocked_heroes == ["xiaohei_human"], "reset save restores defaults")
	print("LOGIC DONE fails=", _fails)
	get_tree().quit(0 if _fails == 0 else 1)
