class_name GateLevelBuilder
extends RefCounted
## 「众生之门」无限循环动态关卡生成器：
## biome = (stage_idx - 1) % 3（0 青林夜雨 / 1 玄冰机阁含精英战 / 2 灵质核心 Boss 战）
## loop  = int((stage_idx - 1) / 3) + 1（周目数，决定地形变奏、刷怪波次、词缀与色调）

const GROUND_Y: float = 540.0
const ELITE_POOL: Array[String] = ["tianhu", "xuhuai", "luozhu"]
const BOSS_POOL: Array[String] = ["fengxi", "lingyao"]
const AFFIX_POOL: Array[String] = ["swift", "shielded", "split", "barrage"]
const ENEMY_POOL: Array[String] = ["spirit_blob", "flame_imp", "frost_wisp", "vine_stalker", "thunder_puppet", "armored_drone"]

const BIOME_NAMES: Array[String] = ["青林夜雨", "玄冰机阁", "灵质核心"]


static func get_biome(stage_idx: int) -> int:
	return (maxi(1, stage_idx) - 1) % 3


static func get_loop(stage_idx: int) -> int:
	return int((maxi(1, stage_idx) - 1) / 3) + 1


static func build_level(world_root: Node2D, stage_idx: int = 1, elite_choice: String = "", boss_choice: String = "") -> Dictionary:
	var st: int = maxi(1, stage_idx)
	var biome: int = get_biome(st)
	var loop_num: int = get_loop(st)
	var rng := RandomNumberGenerator.new()
	rng.seed = st * 9973 + biome * 317 + loop_num * 131

	var world_width: float = 10800.0 if biome == 0 else (12000.0 if biome == 1 else 2400.0)
	var solids_node := Node2D.new()
	solids_node.name = "Terrain"
	world_root.add_child(solids_node)

	var solid_rects: Array[Dictionary] = []
	var oneway_rects: Array[Dictionary] = []
	var moving_plats: Array[Dictionary] = []
	var hazards: Array[Dictionary] = []
	var pickups: Array[Dictionary] = []
	var landmarks: Array[Dictionary] = []
	var stairs: Array[Dictionary] = []
	var props: Array[Dictionary] = []
	var enemy_spawns: Array[Dictionary] = []
	var elite_spawn: Dictionary = {}
	var boss_spawn: Dictionary = {}

	# 连续地面与边界墙
	_add_solid(solids_node, solid_rects, Rect2(-80.0, GROUND_Y, world_width + 160.0, 260.0), "ground")
	_add_solid(solids_node, solid_rects, Rect2(-80.0, -240.0, 80.0, 1000.0), "wall")
	_add_solid(solids_node, solid_rects, Rect2(world_width, -240.0, 80.0, 1000.0), "wall")

	var style_name: String = "bamboo" if biome == 0 else ("ice" if biome == 1 else "core")
	var portal_x: float = world_width - 260.0

	if biome == 2:
		# Boss 竞技场（2400px 宽敞闪避空间）
		_add_oneway(solids_node, oneway_rects, Rect2(320.0, 384.0, 260.0, 20.0), style_name)
		_add_oneway(solids_node, oneway_rects, Rect2(world_width - 580.0, 384.0, 260.0, 20.0), style_name)
		_add_oneway(solids_node, oneway_rects, Rect2(world_width * 0.5 - 170.0, 286.0, 340.0, 20.0), style_name)
		props.append({"kind": "jade_brazier", "pos": Vector2(220.0, GROUND_Y)})
		props.append({"kind": "jade_brazier", "pos": Vector2(world_width * 0.5, GROUND_Y)})
		props.append({"kind": "jade_brazier", "pos": Vector2(world_width - 360.0, GROUND_Y)})
		pickups.append({"pos": Vector2(world_width * 0.30, GROUND_Y - 36.0), "kind": "coin", "val": 12, "collected": false})
		pickups.append({"pos": Vector2(world_width * 0.62, 346.0), "kind": "fruit", "val": 40, "collected": false})
		var boss_id: String = boss_choice if BOSS_POOL.has(boss_choice) else BOSS_POOL[(loop_num - 1) % BOSS_POOL.size()]
		boss_spawn = {
			"id": boss_id,
			"pos": Vector2(world_width - 420.0, GROUND_Y),
			"min_x": 80.0,
			"max_x": world_width - 80.0,
		}
		landmarks.append({"kind": "boss", "x": world_width * 0.72, "label": "首领"})
	else:
		# 五段式长卷轴结构：
		# 1. 开场热身段 (0 .. 2100)
		# 2. 双层探索/宝箱段 (2100 .. 5000)
		# 3. 中段遭遇战 / 精英战 (5000 .. 7600)
		# 4. 高低冲刺陷阱段 (7600 .. world_width - 1200)
		# 5. 终点灵门段 (world_width - 1200 .. world_width)
		var seg2_start: float = 2100.0
		var seg3_start: float = 5000.0
		var seg4_start: float = 7800.0 if biome == 1 else 7400.0
		var seg5_start: float = world_width - 1350.0

		# 段 1：开场热身平台
		_add_oneway(solids_node, oneway_rects, Rect2(560.0, 412.0, 220.0, 20.0), style_name)
		_add_oneway(solids_node, oneway_rects, Rect2(1020.0, 356.0, 240.0, 20.0), style_name)
		_add_oneway(solids_node, oneway_rects, Rect2(1540.0, 404.0, 260.0, 20.0), style_name)
		pickups.append({"pos": Vector2(670.0, 372.0), "kind": "coin", "val": 8, "collected": false})
		pickups.append({"pos": Vector2(1140.0, 316.0), "kind": "coin", "val": 8, "collected": false})

		# 段 2：双层探索与宝箱段（实体石阶高台 + 浮空踏板 + 移动浮台 + 宝箱）
		var cx: float = seg2_start + 120.0
		var s2_i: int = 0
		while cx < seg3_start - 360.0:
			if s2_i % 3 == 0:
				var rock_w: float = 240.0
				var rock_y: float = 446.0 if s2_i % 2 == 0 else 426.0
				var rock_r := Rect2(cx, rock_y, rock_w, GROUND_Y - rock_y)
				_add_solid(solids_node, solid_rects, rock_r, "rock")
				stairs.append({"base_x": rock_r.position.x, "top_y": rock_r.position.y, "bottom_y": GROUND_Y, "dir_right": false})
				stairs.append({"base_x": rock_r.end.x, "top_y": rock_r.position.y, "bottom_y": GROUND_Y, "dir_right": true})
				_add_oneway(solids_node, oneway_rects, Rect2(cx + 30.0, rock_y - 122.0, 180.0, 20.0), style_name)
				if s2_i == 0:
					pickups.append({"pos": Vector2(cx + rock_w * 0.5, rock_y - 162.0), "kind": "chest", "val": 14, "collected": false})
			elif s2_i % 3 == 1:
				moving_plats.append(_add_moving_plat(solids_node, Vector2(cx + 60.0, 366.0), Vector2(cx + 260.0, 294.0), 160.0, 20.0))
			else:
				_add_oneway(solids_node, oneway_rects, Rect2(cx, 384.0, 220.0, 20.0), style_name)
				_add_oneway(solids_node, oneway_rects, Rect2(cx + 200.0, 292.0, 210.0, 20.0), style_name)
				pickups.append({"pos": Vector2(cx + 305.0, 250.0), "kind": "fruit", "val": 35, "collected": false})
			cx += 620.0 + rng.randf_range(-30.0, 30.0)
			s2_i += 1
		hazards.append({"rect": Rect2(seg2_start + 520.0, GROUND_Y - 26.0, 96.0, 26.0), "kind": "ice_spike" if biome == 1 else "spike"})
		hazards.append({"rect": Rect2(seg2_start + 1780.0, GROUND_Y - 26.0, 108.0, 26.0), "kind": "ice_spike" if biome == 1 else "spike"})
		landmarks.append({"kind": "chest", "x": seg2_start + 240.0, "label": "宝箱"})

		# 段 3：中段锁屏遭遇战 / 精英守卫战
		if biome == 1:
			var elite_x: float = seg3_start + 1500.0
			_add_oneway(solids_node, oneway_rects, Rect2(seg3_start + 420.0, 392.0, 230.0, 20.0), style_name)
			_add_oneway(solids_node, oneway_rects, Rect2(seg3_start + 1100.0, 336.0, 260.0, 20.0), style_name)
			_add_oneway(solids_node, oneway_rects, Rect2(seg3_start + 1720.0, 392.0, 230.0, 20.0), style_name)
			var elite_id: String = elite_choice if ELITE_POOL.has(elite_choice) else ELITE_POOL[(st + loop_num) % ELITE_POOL.size()]
			elite_spawn = {
				"id": elite_id,
				"pos": Vector2(elite_x, GROUND_Y),
				"min_x": seg3_start + 240.0,
				"max_x": seg4_start - 220.0,
			}
			landmarks.append({"kind": "elite", "x": elite_x, "label": "精英"})
		else:
			var mid_r := Rect2(seg3_start + 620.0, 444.0, 280.0, 96.0)
			_add_solid(solids_node, solid_rects, mid_r, "rock")
			stairs.append({"base_x": mid_r.position.x, "top_y": mid_r.position.y, "bottom_y": GROUND_Y, "dir_right": false})
			stairs.append({"base_x": mid_r.end.x, "top_y": mid_r.position.y, "bottom_y": GROUND_Y, "dir_right": true})
			_add_oneway(solids_node, oneway_rects, Rect2(seg3_start + 200.0, 388.0, 210.0, 20.0), style_name)
			_add_oneway(solids_node, oneway_rects, Rect2(seg3_start + 1120.0, 360.0, 230.0, 20.0), style_name)
			_add_oneway(solids_node, oneway_rects, Rect2(seg3_start + 1620.0, 392.0, 220.0, 20.0), style_name)
			landmarks.append({"kind": "encounter", "x": seg3_start + 900.0, "label": "鏖战"})
		pickups.append({"pos": Vector2(seg3_start + 1230.0, 320.0), "kind": "coin", "val": 12, "collected": false})

		# 段 4：高低冲刺陷阱段（起伏高台 + 移动平台 + 警示地刺）
		var dx: float = seg4_start + 140.0
		var s4_i: int = 0
		while dx < seg5_start - 260.0:
			var py4: float = 396.0 if s4_i % 2 == 0 else 326.0
			_add_oneway(solids_node, oneway_rects, Rect2(dx, py4, 210.0, 20.0), style_name)
			if s4_i % 2 == 1:
				hazards.append({"rect": Rect2(dx + 40.0, GROUND_Y - 26.0, 110.0, 26.0), "kind": "ice_spike" if biome == 1 else "spike"})
			if s4_i == 1:
				moving_plats.append(_add_moving_plat(solids_node, Vector2(dx + 260.0, 354.0), Vector2(dx + 430.0, 354.0), 156.0, 20.0))
				dx += 220.0
			if s4_i == 2:
				pickups.append({"pos": Vector2(dx + 105.0, py4 - 40.0), "kind": "chest", "val": 14, "collected": false})
			dx += 480.0
			s4_i += 1
		pickups.append({"pos": Vector2(seg5_start - 360.0, GROUND_Y - 38.0), "kind": "fruit", "val": 35, "collected": false})
		if loop_num >= 2:
			hazards.append({"rect": Rect2(seg4_start + 980.0, GROUND_Y - 26.0, 96.0, 26.0), "kind": "ice_spike" if biome == 1 else "spike"})

		# 段 5：终点灵门段
		var gate_r := Rect2(seg5_start + 180.0, 464.0, 240.0, 76.0)
		_add_solid(solids_node, solid_rects, gate_r, "rock")
		stairs.append({"base_x": gate_r.position.x, "top_y": gate_r.position.y, "bottom_y": GROUND_Y, "dir_right": false})
		stairs.append({"base_x": gate_r.end.x, "top_y": gate_r.position.y, "bottom_y": GROUND_Y, "dir_right": true})
		_add_oneway(solids_node, oneway_rects, Rect2(seg5_start + 540.0, 396.0, 220.0, 20.0), style_name)
		pickups.append({"pos": Vector2(seg5_start + 650.0, 356.0), "kind": "coin", "val": 12, "collected": false})
		landmarks.append({"kind": "portal", "x": portal_x, "label": "灵门"})

		# 沿长卷轴均匀分布背景氛围点缀（避开左下摇杆安全区）
		var prop_x: float = 380.0
		var p_idx: int = 0
		while prop_x < world_width - 340.0:
			if biome == 0:
				var pkind: String = "lantern" if (p_idx % 3 == 0) else ("moss_rock" if p_idx % 3 == 1 else "bamboo_stump")
				props.append({"kind": pkind, "pos": Vector2(prop_x, GROUND_Y)})
			else:
				props.append({"kind": "gear_post" if p_idx % 2 == 0 else "jade_brazier", "pos": Vector2(prop_x, GROUND_Y)})
			prop_x += 440.0
			p_idx += 1

		# 刷怪波次分布在 5 个路段（节奏紧凑不刷屏，12–16 只左右）
		var wave_xs: Array[float] = []
		if biome == 0:
			wave_xs = [
				780.0, 1460.0,
				2520.0, 3360.0, 4220.0,
				5320.0, 5880.0, 6360.0, 6860.0,
				8020.0, 8760.0,
				9720.0,
			]
		else:
			wave_xs = [
				840.0, 1520.0,
				2640.0, 3540.0, 4420.0,
				5520.0, 6080.0,
				8360.0, 9120.0, 9920.0,
				10960.0,
			]
		var extra_count: int = mini(4, loop_num - 1)
		for k in extra_count:
			wave_xs.append(clampf(2900.0 + float(k) * 1950.0, 900.0, world_width - 900.0))
		for i in wave_xs.size():
			var kind: String = ENEMY_POOL[(st * 2 + i) % ENEMY_POOL.size()]
			var ex: float = wave_xs[i]
			var ey: float = 328.0 if (kind == "frost_wisp" or kind == "armored_drone") else GROUND_Y
			var affixes: Array[String] = []
			if loop_num >= 2:
				var a1: String = AFFIX_POOL[rng.randi_range(0, AFFIX_POOL.size() - 1)]
				affixes.append(a1)
				if loop_num >= 3 and i % 2 == 0:
					var a2: String = AFFIX_POOL[(AFFIX_POOL.find(a1) + 1 + rng.randi_range(0, 2)) % AFFIX_POOL.size()]
					if a2 != a1:
						affixes.append(a2)
			enemy_spawns.append({
				"kind": kind,
				"pos": Vector2(ex, ey),
				"span": 180.0,
				"affixes": affixes,
				"is_captain": affixes.size() >= 2,
			})

	var pal: Dictionary = GateArt.loop_palette(loop_num, biome)
	return {
		"stage_idx": st,
		"biome": biome,
		"biome_name": BIOME_NAMES[biome],
		"loop": loop_num,
		"palette": pal,
		"ground_y": GROUND_Y,
		"world_width": world_width,
		"portal_x": portal_x,
		"solid_rects": solid_rects,
		"oneway_rects": oneway_rects,
		"moving_plats": moving_plats,
		"stairs": stairs,
		"props": props,
		"hazards": hazards,
		"pickups": pickups,
		"landmarks": landmarks,
		"enemy_spawns": enemy_spawns,
		"elite_spawn": elite_spawn,
		"boss_spawn": boss_spawn,
	}


static func _add_solid(parent: Node2D, list: Array[Dictionary], rect: Rect2, style: String) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = GatePlayer.MASK_SOLID
	body.collision_mask = 0
	var col := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = rect.size
	col.shape = sh
	col.position = rect.position + rect.size * 0.5
	body.add_child(col)
	parent.add_child(body)
	list.append({"rect": rect, "style": style})


static func _add_oneway(parent: Node2D, list: Array[Dictionary], rect: Rect2, style: String) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = GatePlayer.MASK_ONEWAY
	body.collision_mask = 0
	var col := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = rect.size
	col.shape = sh
	col.one_way_collision = true
	col.one_way_collision_margin = 6.0
	col.position = rect.position + rect.size * 0.5
	body.add_child(col)
	parent.add_child(body)
	list.append({"rect": rect, "style": style})


static func _add_moving_plat(parent: Node2D, p0: Vector2, p1: Vector2, w: float, h: float) -> Dictionary:
	var body := AnimatableBody2D.new()
	body.collision_layer = GatePlayer.MASK_ONEWAY
	body.collision_mask = 0
	body.position = p0
	var col := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(w, h)
	col.shape = sh
	col.one_way_collision = true
	col.one_way_collision_margin = 6.0
	body.add_child(col)
	parent.add_child(body)
	return {"body": body, "p0": p0, "p1": p1, "size": Vector2(w, h), "phase": 0.0}
