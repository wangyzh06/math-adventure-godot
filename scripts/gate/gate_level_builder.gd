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

	var world_width: float = 2400.0 if biome == 0 else (2600.0 if biome == 1 else 1920.0)
	var solids_node := Node2D.new()
	solids_node.name = "Terrain"
	world_root.add_child(solids_node)

	var solid_rects: Array[Dictionary] = []
	var oneway_rects: Array[Dictionary] = []
	var moving_plats: Array[Dictionary] = []
	var hazards: Array[Dictionary] = []
	var pickups: Array[Dictionary] = []

	# 连续地面与边界墙
	_add_solid(solids_node, solid_rects, Rect2(-80.0, GROUND_Y, world_width + 160.0, 260.0), "ground")
	_add_solid(solids_node, solid_rects, Rect2(-80.0, -240.0, 80.0, 1000.0), "wall")
	_add_solid(solids_node, solid_rects, Rect2(world_width, -240.0, 80.0, 1000.0), "wall")

	var style_name: String = "bamboo" if biome == 0 else ("ice" if biome == 1 else "core")
	var stairs: Array[Dictionary] = []
	var props: Array[Dictionary] = []
	if biome == 2:
		# Boss 竞技场：双侧高台方便纵横腾挪
		_add_oneway(solids_node, oneway_rects, Rect2(280.0, 384.0, 220.0, 20.0), style_name)
		_add_oneway(solids_node, oneway_rects, Rect2(world_width - 500.0, 384.0, 220.0, 20.0), style_name)
		_add_oneway(solids_node, oneway_rects, Rect2(world_width * 0.5 - 140.0, 290.0, 280.0, 20.0), style_name)
		props.append({"kind": "jade_brazier", "pos": Vector2(180.0, GROUND_Y)})
		props.append({"kind": "jade_brazier", "pos": Vector2(world_width * 0.5, GROUND_Y)})
		props.append({"kind": "jade_brazier", "pos": Vector2(world_width - 300.0, GROUND_Y)})
	else:
		# 按 stage_idx 确定性变化的平台布局（高低差配实体石阶过渡）
		var seg_count: int = 5 if biome == 0 else 6
		var step_x: float = (world_width - 520.0) / float(seg_count)
		for i in seg_count:
			var px: float = 280.0 + float(i) * step_x + rng.randf_range(-20.0, 20.0)
			var py: float = rng.randf_range(312.0, 418.0)
			var pw: float = rng.randf_range(168.0, 228.0)
			if i == 2 and biome == 0:
				var rock_r := Rect2(px, 444.0, 196.0, 96.0)
				_add_solid(solids_node, solid_rects, rock_r, "rock")
				stairs.append({"base_x": rock_r.position.x, "top_y": rock_r.position.y, "bottom_y": GROUND_Y, "dir_right": false})
				stairs.append({"base_x": rock_r.end.x, "top_y": rock_r.position.y, "bottom_y": GROUND_Y, "dir_right": true})
			elif i == 1 and biome == 1:
				moving_plats.append(_add_moving_plat(solids_node, Vector2(px, 345.0), Vector2(px + 180.0, 304.0), 148.0, 20.0))
			elif i == 3 and biome == 1:
				var plinth_r := Rect2(px, 456.0, 184.0, 84.0)
				_add_solid(solids_node, solid_rects, plinth_r, "rock")
				stairs.append({"base_x": plinth_r.position.x, "top_y": plinth_r.position.y, "bottom_y": GROUND_Y, "dir_right": false})
				stairs.append({"base_x": plinth_r.end.x, "top_y": plinth_r.position.y, "bottom_y": GROUND_Y, "dir_right": true})
			else:
				_add_oneway(solids_node, oneway_rects, Rect2(px, py, pw, 20.0), style_name)
		# 背景氛围点缀（不挡路）
		var prop_x: float = 160.0
		var p_idx: int = 0
		while prop_x < world_width - 260.0:
			if biome == 0:
				var pkind: String = "lantern" if (p_idx % 3 == 0) else ("moss_rock" if p_idx % 3 == 1 else "bamboo_stump")
				props.append({"kind": pkind, "pos": Vector2(prop_x, GROUND_Y)})
			else:
				props.append({"kind": "gear_post" if p_idx % 2 == 0 else "jade_brazier", "pos": Vector2(prop_x, GROUND_Y)})
			prop_x += 340.0
			p_idx += 1
		# 机关密度随周目递增（留出充足安全落脚点）
		var hz_count: int = mini(3, 1 + int(loop_num / 2))
		for h in hz_count:
			var hx: float = 540.0 + float(h) * ((world_width - 1020.0) / maxf(1.0, float(hz_count)))
			hazards.append({
				"rect": Rect2(hx, GROUND_Y - 26.0, 96.0, 26.0),
				"kind": "ice_spike" if biome == 1 else "spike",
			})

	# 单境拾取物（严格控制金币期望，确保整局受 <= 180 封顶约束；灵果大口回血）
	pickups.append({"pos": Vector2(world_width * 0.34, 304.0 if biome != 2 else GROUND_Y - 36.0), "kind": "coin", "val": 12, "collected": false})
	pickups.append({"pos": Vector2(world_width * 0.68, 352.0 if biome != 2 else GROUND_Y - 36.0), "kind": "fruit", "val": 35, "collected": false})
	if biome != 2:
		pickups.append({"pos": Vector2(world_width * 0.80, GROUND_Y - 34.0), "kind": "coin", "val": 15, "collected": false})

	# 刷怪波次与词缀分配
	var enemy_spawns: Array[Dictionary] = []
	var base_count: int = 5 if biome == 0 else (4 if biome == 1 else 0)
	var extra_count: int = mini(4, loop_num - 1)
	var total_enemies: int = base_count + extra_count
	for i in total_enemies:
		var kind: String = ENEMY_POOL[(st * 2 + i) % ENEMY_POOL.size()]
		var frac: float = 0.18 + 0.64 * (float(i) / maxf(1.0, float(total_enemies - 1)))
		var ex: float = clampf(world_width * frac, 380.0, world_width - 420.0)
		var ey: float = 328.0 if (kind == "frost_wisp" or kind == "armored_drone") else GROUND_Y
		var affixes: Array[String] = []
		if loop_num >= 2:
			var a1: String = AFFIX_POOL[rng.randi_range(0, AFFIX_POOL.size() - 1)]
			affixes.append(a1)
			# loop >= 3 起每 2 只混编一只双词缀小队长
			if loop_num >= 3 and i % 2 == 0:
				var a2: String = AFFIX_POOL[(AFFIX_POOL.find(a1) + 1 + rng.randi_range(0, 2)) % AFFIX_POOL.size()]
				if a2 != a1:
					affixes.append(a2)
		enemy_spawns.append({
			"kind": kind,
			"pos": Vector2(ex, ey),
			"span": 150.0,
			"affixes": affixes,
			"is_captain": affixes.size() >= 2,
		})

	var elite_spawn: Dictionary = {}
	var boss_spawn: Dictionary = {}
	if biome == 1:
		var elite_id: String = elite_choice if ELITE_POOL.has(elite_choice) else ELITE_POOL[(st + loop_num) % ELITE_POOL.size()]
		elite_spawn = {
			"id": elite_id,
			"pos": Vector2(world_width - 420.0, GROUND_Y),
			"min_x": world_width - 960.0,
			"max_x": world_width - 80.0,
		}
	elif biome == 2:
		var boss_id: String = boss_choice if BOSS_POOL.has(boss_choice) else BOSS_POOL[(loop_num - 1) % BOSS_POOL.size()]
		boss_spawn = {
			"id": boss_id,
			"pos": Vector2(world_width - 360.0, GROUND_Y),
			"min_x": 80.0,
			"max_x": world_width - 80.0,
		}

	var pal: Dictionary = GateArt.loop_palette(loop_num, biome)
	return {
		"stage_idx": st,
		"biome": biome,
		"biome_name": BIOME_NAMES[biome],
		"loop": loop_num,
		"palette": pal,
		"ground_y": GROUND_Y,
		"world_width": world_width,
		"portal_x": world_width - 150.0,
		"solid_rects": solid_rects,
		"oneway_rects": oneway_rects,
		"moving_plats": moving_plats,
		"stairs": stairs,
		"props": props,
		"hazards": hazards,
		"pickups": pickups,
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
