extends Node
## 动画验证：确认多帧动画表都被正确加载、帧号真的在推进。

var _fails := 0

func _check(cond: bool, label: String) -> void:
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
	# 素材完整性
	for k in GameData.HERO_ORDER:
		var m: Dictionary = GameData.hero(k)
		for field in ["idle_sheet", "win_sheet", "hit_sheet"]:
			var n := str(m.get(field, ""))
			_check(n != "" and UIKit.tex(n) != null, "%s %s loaded" % [k, field])
		var g := str(m.get("guard_sheet", ""))
		if g != "":
			_check(UIKit.tex(g) != null, "%s guard_sheet loaded" % k)
	for mon in ["fox", "golem", "dragon"]:
		var mm: Dictionary = GameData.MONSTERS[mon]
		_check(UIKit.tex(str(mm.get("idle_sheet", ""))) != null, "%s idle_sheet loaded" % mon)

	# 帧数与非空尺寸
	var sheet: Texture2D = UIKit.tex("anim/xiaohei_human_idle_anim.png")
	_check(sheet != null and sheet.get_width() == 217 * 12, "idle sheet width = 12 frames")

	get_tree().root.size = Vector2i(1280, 720)
	await get_tree().process_frame
	var main = load("res://main.tscn").instantiate()
	add_child(main)
	await _wait(1.2)

	# 主菜单角色动画推进
	var menu = main.current_screen
	_check(menu._hero_sprite.frames == 12, "menu uses 12-frame idle sheet")
	var f1: int = menu._hero_sprite.frame
	await _wait(0.5)
	var f2: int = menu._hero_sprite.frame
	_check(f1 != f2, "menu hero frame advances (%d -> %d)" % [f1, f2])

	# 战斗：待机动画 + 怪物动画
	main.switch_to("battle", {"stage": 0})
	await _wait(3.0)
	var b = main.current_screen
	_check(b._hero_sprite.hframes == 12, "battle hero uses 12 frames")
	var h1: int = b._hero_sprite.frame
	await _wait(0.4)
	var h2: int = b._hero_sprite.frame
	_check(h1 != h2, "battle hero idle animates (%d -> %d)" % [h1, h2])
	_check(b._monster_sprite.hframes == 10, "monster uses 10 frames")
	var m1: int = b._monster_sprite.frame
	await _wait(0.4)
	var m2: int = b._monster_sprite.frame
	_check(m1 != m2, "monster idle animates (%d -> %d)" % [m1, m2])

	# 受击动画（6 帧，非循环）
	b._monster_attack()
	await _wait(0.5)
	_check(b._hero_sprite.hframes == 6, "hurt plays 6-frame hit sheet")

	await _wait(1.6)
	# 胜利动画（12 帧循环）
	b._finish(true)
	await _wait(0.5)
	_check(b._hero_sprite.hframes == 12, "victory switches back to 12-frame sheet")

	print("ANIM DONE fails=", _fails)
	get_tree().quit(0 if _fails == 0 else 1)
