extends Node
## 动画验证：素材完整性 + v2 骨骼/逐帧两条通路都在推进。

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
	# 素材完整性（动作表）
	for k in GameData.HERO_ORDER:
		var m: Dictionary = GameData.hero(k)
		for field in ["idle_sheet", "win_sheet", "hit_sheet"]:
			var n := str(m.get(field, ""))
			_check(n != "" and UIKit.tex(n) != null, "%s %s loaded" % [k, field])
	for mon in ["fox", "golem", "dragon"]:
		var mm: Dictionary = GameData.MONSTERS[mon]
		_check(UIKit.tex(str(mm.get("idle_sheet", ""))) != null, "%s idle_sheet loaded" % mon)

	# v2 骨骼资源
	_check(CharacterRigV2.is_available(), "CharacterRigV2 assets available")
	_check(UIKit.tex("anim/xiaohei_human_idle_anim.png") != null, "baked idle sheet still loads")

	get_tree().root.size = Vector2i(1280, 720)
	await get_tree().process_frame
	var main = load("res://main.tscn").instantiate()
	add_child(main)
	await _wait(1.4)

	# 主菜单：v2 骨骼激活 + 动作在推进
	var menu = main.current_screen
	var ha: HeroAnim = menu._hero_sprite
	_check(ha != null, "menu hero anim exists")
	_check(ha._v2_rig != null, "menu uses v2 rig for xiaohei_human")
	var part_count := 0
	var missing_tex := 0
	var visible_parts := 0
	var visible_missing := 0
	var missing_names: Array = []
	if ha._v2_rig != null:
		var stack: Array = [ha._v2_rig]
		while not stack.is_empty():
			var node = stack.pop_back()
			for ch in node.get_children():
				stack.append(ch)
				if ch is Sprite2D:
					part_count += 1
					if ch.texture == null:
						missing_tex += 1
						missing_names.append(str(ch.name))
						if ch.is_visible_in_tree():
							visible_missing += 1
					elif ch.is_visible_in_tree():
						visible_parts += 1
	_check(part_count >= 6, "v2 rig built %d part sprites" % part_count)
	_check(visible_missing == 0, "visible rig parts all textured (missing_visible=%d)" % visible_missing)
	_check(visible_parts >= 2, "visible rig parts = %d" % visible_parts)
	print("[INFO] rig 部件 total=%d visible=%d front_view=%s" % [
		part_count, visible_parts,
		str(ha._v2_rig.use_front_view) if ha._v2_rig != null else "n/a"])
	if missing_tex > 0:
		print("[INFO] 未带贴图的部件(隐藏占位): ", missing_tex, " -> ", missing_names)
	_check(ha.state != "", "menu hero has a state: %s" % ha.state)
	var s1 := ha.state
	var e1: float = ha._v2_rig._elapsed if ha._v2_rig != null else 0.0
	await _wait(3.6)
	var e2: float = ha._v2_rig._elapsed if ha._v2_rig != null else 0.0
	_check(e2 > e1, "v2 rig keeps animating (%.2f -> %.2f)" % [e1, e2])

	# 战斗
	main.switch_to("battle", {"stage": 0})
	await _wait(3.2)
	var b = main.current_screen
	_check(b._hero_actor != null, "battle hero actor exists")
	_check(b._monster_sprite.hframes == 10, "monster uses 10-frame sheet")
	var m1: int = b._monster_sprite.frame
	await _wait(0.4)
	var m2: int = b._monster_sprite.frame
	_check(m1 != m2, "monster idle animates (%d -> %d)" % [m1, m2])

	# 受击：状态切到 hurt
	b._monster_attack()
	var t_hit := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t_hit < 25000:
		if b.hero_hp < b.hero_max_hp:
			break
		await _wait(0.1)
	_check(b._hero_actor.state == "hurt" or b.hero_hp < b.hero_max_hp, "hurt state or hp drop on being hit")

	var t_idle := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t_idle < 25000:
		# 直接调用 _monster_attack() 时 busy 不会被置位，改看角色/怪物自身的忙碌标志
		if not b._hero_busy and not b._monster_busy:
			break
		await _wait(0.1)
	b._finish(true)
	await _wait(0.6)
	_check(b.finished, "battle finished")
	_check(b._hero_actor.state in ["victory", "happy", "idle", "run"], "hero state after victory: %s" % b._hero_actor.state)

	# 四角色 v2 播放器覆盖检查
	main.switch_to("menu", {})
	await _wait(0.8)
	_check_all_heroes(main)

	# UI 可读性回归：字体应为带字重的 FontVariation，主页小字已精简
	var ui_font := UIKit.font()
	_check(ui_font is FontVariation, "UI 字体为 FontVariation（带字重）")
	if ui_font is FontVariation:
		var w: int = int(ui_font.variation_opentype.get(0x77676874, 0))
		_check(w >= 600, "字重 wght=%d (>=600)" % w)
	var small_count := 0
	var stack2: Array = [main.current_screen]
	while not stack2.is_empty():
		var nd = stack2.pop_back()
		for ch2 in nd.get_children():
			stack2.append(ch2)
			if ch2 is Label and ch2.text.strip_edges() != "":
				var ls: LabelSettings = ch2.label_settings
				if ls != null and ls.font_size < UIKit.fs(15):
					small_count += 1
	_check(small_count <= 3, "主页小字数量 = %d (<=3)" % small_count)
	# 嘿咻可爱棋子已替换
	main.switch_to("heixiu", {})
	await _wait(0.9)
	_check(main.current_screen._pawn is HeixiuPawn, "嘿咻棋子为程序化可爱猫团")
	_check(main.current_screen.has_method("_settle_stars"), "嘿咻有结算星级逻辑")

	# 云朵形面板：不再是矩形 StyleBoxFlat
	var probe_panel := UIKit.panel(UIKit.PANEL, 20, Color(1, 1, 1, 0.08), 1, 12)
	var psbx: StyleBox = probe_panel.get_theme_stylebox("panel")
	_check(psbx is StyleBoxTexture, "大面板使用云朵形 StyleBoxTexture")
	if psbx is StyleBoxTexture:
		_check(psbx.texture != null and psbx.texture.get_width() >= 128, "云朵底纹已生成 (%dx%d)" % [
			psbx.texture.get_width(), psbx.texture.get_height()])
	probe_panel.free()
	# 滚动容器可拖拽（统一配置：纵向自动、带死区）
	var sv := UIKit.scroll_view()
	_check(sv.scroll_deadzone > 0 and sv.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_AUTO,
		"滚动容器已启用拖拽死区")
	sv.free()

	# 全关键帧资源完整性审计（扫描全部 Sakuga 角色的全部 keyframes 与 vfx）
	for hk in ["luye", "wuxian", "xiaohei_cat"]:
		var prof: CharacterAnimProfile = CharacterAnimProfile.for_hero(hk)
		_check(prof != null, "profile loaded for %s" % hk)
		if prof == null:
			continue
		var miss_kf: int = 0
		for nm in prof.keyframe_names:
			var kp: String = "%s/keyframes/%s.png" % [prof.asset_root, nm]
			if not ResourceLoader.exists(kp):
				miss_kf += 1
				print("[MISSING KF] hero=%s key=%s path=%s" % [hk, nm, kp])
		_check(miss_kf == 0, "%s all %d keyframes exist" % [hk, prof.keyframe_names.size()])
		var miss_vfx: int = 0
		for vn in prof.vfx_names:
			var vp: String = "%s/vfx/%s.png" % [prof.asset_root, vn]
			if not ResourceLoader.exists(vp):
				miss_vfx += 1
				print("[MISSING VFX] hero=%s key=%s path=%s" % [hk, vn, vp])
		_check(miss_vfx == 0, "%s all %d vfx textures exist" % [hk, prof.vfx_names.size()])

	# 顿帧冻结残影池 / VFX 池 + HeroAnim.play_state() 返回值同步断言
	var probe_sync := HeroAnim.new()
	probe_sync.size = Vector2(240, 282)
	main.add_child(probe_sync)
	probe_sync.setup_hero("wuxian", "idle", false, false)
	var ok_ult: bool = probe_sync.play_state("ultimate", false, -1.0, false)
	_check(ok_ult and probe_sync.state == "ultimate", "play_state accepts higher-priority ultimate")
	var reject_run: bool = probe_sync.play_state("run", true, -1.0, false)
	_check(not reject_run and probe_sync.state == "ultimate", "play_state rejects lower-priority run during ultimate and keeps state synced")
	var s_actor: SakugaActorV2 = probe_sync._sakuga_actor
	if s_actor != null and not s_actor._afterimage_pool.is_empty():
		var g0: Sprite2D = s_actor._afterimage_pool[0]
		g0.visible = true
		g0.set_meta("life", 0.0)
		g0.set_meta("max_life", 0.5)
		HitstopController.trigger(0.25, 1.0)
		s_actor._process(0.05)
		_check(is_zero_approx(float(g0.get_meta("life"))), "hitstop freezes Sakuga afterimage pool lifetime")
		HitstopController.clear()
		s_actor._process(0.05)
		_check(float(g0.get_meta("life")) > 0.04, "afterimage pool resumes cleanly after hitstop")
	probe_sync.queue_free()

	print("ANIM DONE fails=", _fails)
	get_tree().quit(0 if _fails == 0 else 1)


func _check_all_heroes(main: Control) -> void:
	for k in GameData.HERO_ORDER:
		var probe := HeroAnim.new()
		probe.size = Vector2(240, 282)
		main.add_child(probe)
		probe.setup_hero(k, "run", true, false)
		var has_rig := probe._v2_rig != null and probe._v2_rig.visible
		var has_sakuga := probe._sakuga_actor != null and probe._sakuga_actor.visible
		_check(has_rig or has_sakuga, "%s 使用 v2 播放器 (rig=%s sakuga=%s)" % [k, has_rig, has_sakuga])
		probe.queue_free()
