extends Node
## 专项回归测试：33关一关一怪 + 错题灵册 + 隐藏调试模式影子存档隔离。

var _fails: int = 0
var _checks: int = 0


func _check(cond: bool, label: String) -> void:
	_checks += 1
	if cond:
		print("[PASS] ", label)
	else:
		_fails += 1
		print("[FAIL] ", label)


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _ready() -> void:
	_run()


func _run() -> void:
	# 1. 默认调试模式必须关闭
	_check(not GameState.debug_mode, "default debug_mode is false")
	_check(not GameState.debug_battle_assist, "default debug_battle_assist is false")
	_check(not GameState.debug_full_ult, "default debug_full_ult is false")

	# 2. 6界33关唯一 monster_id 检查
	_check(GameState.stages.size() == 33, "total stages == 33 (got %d)" % GameState.stages.size())
	var seen_ids: Dictionary = {}
	for st_v in GameState.stages:
		var st: Dictionary = st_v as Dictionary
		var sid: String = str(st.get("id", ""))
		var w: String = str(st.get("world", ""))
		var mkey: String = GameData.monster_key_for_stage(sid, w)
		_check(mkey != "" and GameData.MONSTERS.has(mkey), "stage %s mapped to valid monster %s" % [sid, mkey])
		seen_ids[mkey] = true
	_check(seen_ids.size() == 33, "all 33 stages have UNIQUE monster_id (got %d)" % seen_ids.size())

	# 3. 12 张新增怪物 PNG 资源通过 ResourceLoader.exists() 检查并可加载
	var new_pngs: Array = [
		"abacus_monkey", "bamboo_scroll_imp",
		"gale_swallow", "windfire_hound",
		"bamboo_mantis", "lantern_moth",
		"spatial_owl", "armillary_lion",
		"bagua_fox", "luban_golem",
		"ink_bell_fiend", "cinnabar_ape",
	]
	for nm in new_pngs:
		var path: String = "res://assets/images/monsters/%s.png" % str(nm)
		_check(ResourceLoader.exists(path), "ResourceLoader.exists(%s)" % path)
		_check(UIKit.tex("monsters/%s.png" % str(nm)) != null, "UIKit.tex loaded %s" % str(nm))

	# 4. 全部 33 只怪物立绘与图鉴列表检查
	var all_bosses: Array = GameData.all_codex_bosses()
	_check(all_bosses.size() == 33, "all_codex_bosses size == 33 (got %d)" % all_bosses.size())
	var tex_ok: int = 0
	for mk in GameData.MONSTER_ORDER:
		var m: Dictionary = GameData.MONSTERS[str(mk)]
		var asset: String = str(m.get("asset", ""))
		if UIKit.tex(asset) != null:
			tex_ok += 1
		else:
			print("[FAIL] missing monster texture: ", mk, " -> ", asset)
	_check(tex_ok == 33, "all 33 monster textures load cleanly (%d/33)" % tex_ok)

	# 5. 闯关轮换 helper 检查
	var rush_set: Dictionary = {}
	for i in 33:
		rush_set[GameData.monster_key_for_rush(i)] = true
	_check(rush_set.size() == 33, "monster_key_for_rush cycles all 33 unique monsters")

	# 6. 备份并准备真实测试基线存档
	var had_orig_save: bool = FileAccess.file_exists(GameState.SAVE_PATH)
	var orig_save_text: String = FileAccess.get_file_as_string(GameState.SAVE_PATH) if had_orig_save else ""
	GameState.disable_debug_mode()
	GameState.reset_save()
	GameState.coins = 234
	GameState.gems = 7
	GameState.unlocked_heroes = ["xiaohei_human"]
	GameState.stage_stars = {"KP01-A": 2}
	GameState.gate_tickets = 1
	GameState.save_game()

	# 7. 错题本记录、去重累加、掌握与每日金币上限验证
	GameState.record_wrong_question({
		"key": "test_wb_1",
		"source": "explore",
		"world_name": "数字王国",
		"question_id": "",
		"prompt": "测试题：1 + 1 = ?",
		"user_answer": "3",
		"correct_answer": "2",
		"explain": "1 加 1 等于 2。",
	})
	_check(GameState.get_wrong_questions("数字王国", false).size() == 1, "wrong book records new item")
	GameState.record_wrong_question({
		"key": "test_wb_1",
		"source": "explore",
		"world_name": "数字王国",
		"question_id": "",
		"prompt": "测试题：1 + 1 = ?",
		"user_answer": "4",
		"correct_answer": "2",
		"explain": "1 加 1 等于 2。",
	})
	var wb_list: Array = GameState.get_wrong_questions("数字王国", false)
	_check(wb_list.size() == 1 and int((wb_list[0] as Dictionary).get("wrong_count", 0)) == 2, "duplicate wrong answer increments wrong_count to 2")
	_check(str((wb_list[0] as Dictionary).get("user_answer", "")) == "4", "duplicate wrong answer updates user_answer")

	var marked: bool = GameState.mark_wrong_mastered("test_wb_1")
	_check(marked, "mark_wrong_mastered returns true")
	_check(GameState.get_wrong_questions("数字王国", false).is_empty(), "mastered item excluded from pending list")
	_check(GameState.get_wrong_questions("数字王国", true).size() == 1, "mastered item included when include_mastered=true")

	# 每日特训金币上限 150
	var coin_before_wb: int = GameState.coins
	var granted_total: int = 0
	for _i in 15:
		granted_total += GameState.claim_wrong_practice_reward()
	_check(granted_total == 150, "wrong practice daily reward capped at 150 (got %d)" % granted_total)
	_check(GameState.coins == coin_before_wb + 150, "coins increased by exact 150 cap")

	# 持久化重读验证
	GameState.wrong_book = []
	GameState.load_save()
	_check(GameState.wrong_book.size() == 1 and int((GameState.wrong_book[0] as Dictionary).get("wrong_count", 0)) == 2, "wrong_book persists across load_save")

	# 8. 隐藏调试模式全解锁 & 退出 100% 还原真实存档验证
	var real_coins: int = GameState.coins
	var real_wb_size: int = GameState.wrong_book.size()
	var real_tickets: int = GameState.gate_tickets

	GameState.enable_debug_mode()
	_check(GameState.debug_mode, "debug_mode enabled")
	_check(GameState.active_save_path() == GameState.DEBUG_SAVE_PATH, "active_save_path switched to shadow save")
	_check(GameState.coins == 999999 and GameState.points == 999999, "debug coins/points maxed")
	_check(GameState.gems == 99999 and GameState.xp_fruits == 99999, "debug gems/fruits maxed")
	_check(GameState.hero_shards == 9999 and GameState.gate_tickets == 999, "debug shards/tickets maxed")
	_check(GameState.unlocked_heroes.size() == GameData.HERO_ORDER.size(), "all 4 heroes unlocked in debug mode")
	_check(GameState.stage_stars.size() == 33 and GameState.total_stars() == 99, "all 33 stages at 3 stars (99 total)")
	_check(GameState.owned_gear.size() == GameData.GEAR.size(), "all gear owned in debug mode")
	var expected_codex: int = GameData.CODEX_CHARACTERS.size() + GameData.all_codex_bosses().size() + GameData.CODEX_STORIES.size()
	_check(GameState.unlocked_codex.size() == expected_codex, "all codex unlocked incl 33 monsters (%d/%d)" % [GameState.unlocked_codex.size(), expected_codex])
	_check(is_equal_approx(GameState.ult_charge, 1.0), "ult_charge is 1.0 in debug mode")

	GameState.inject_sample_wrong_questions()
	_check(GameState.wrong_book.size() >= 6, "sample wrong questions injected into shadow save (%d)" % GameState.wrong_book.size())

	# 退出调试模式，确认真实存档零污染
	GameState.disable_debug_mode()
	_check(not GameState.debug_mode, "debug_mode disabled")
	_check(GameState.active_save_path() == GameState.SAVE_PATH, "active_save_path restored to real save")
	_check(GameState.coins == real_coins, "real coins restored (%d == %d)" % [GameState.coins, real_coins])
	_check(GameState.gate_tickets == real_tickets, "real tickets restored (%d == %d)" % [GameState.gate_tickets, real_tickets])
	_check(GameState.unlocked_heroes.size() == 1, "real unlocked_heroes restored (size=1)")
	_check(GameState.stage_stars.size() == 1, "real stage_stars restored (size=1)")
	_check(GameState.wrong_book.size() == real_wb_size, "real wrong_book restored with zero debug pollution (%d == %d)" % [GameState.wrong_book.size(), real_wb_size])

	# 9. 主场景渲染 smoke: 加载新怪关卡与错题本页签
	var main = load("res://main.tscn").instantiate()
	add_child(main)
	await _wait(0.6)
	main.switch_to("battle", {"stage": 1})
	await _wait(0.7)
	var b = main.current_screen
	_check(str(b.monster_key) == "abacus_monkey", "stage 1 loads abacus_monkey (got %s)" % str(b.monster_key))
	_check(b._monster_sprite.hframes == 1, "new PNG monster uses hframes=1")
	_check(b._monster_sprite.texture != null, "new PNG monster texture loaded in battle")

	main.switch_to("battle", {"stage": 4})
	await _wait(0.7)
	var b2 = main.current_screen
	_check(str(b2.monster_key) == "abacus_jade", "stage 4 loads variant abacus_jade (got %s)" % str(b2.monster_key))
	_check(b2._monster_base_tint != Color(1, 1, 1, 1), "variant monster has distinct tint")

	main.switch_to("more", {"tab": "wrong"})
	await _wait(0.5)
	_check(main.current_screen._tab == "wrong", "more.gd opens wrong book tab cleanly")

	# 10. 还原执行测试前的原始存档文件
	if had_orig_save:
		var rf := FileAccess.open(GameState.SAVE_PATH, FileAccess.WRITE)
		if rf != null:
			rf.store_string(orig_save_text)
			rf.close()
		GameState.load_save()
	else:
		if FileAccess.file_exists(GameState.SAVE_PATH):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.SAVE_PATH))
		GameState.reset_save()

	print("EXPAND_DEBUG_TEST DONE checks=%d fails=%d" % [_checks, _fails])
	get_tree().quit(0 if _fails == 0 else 1)
