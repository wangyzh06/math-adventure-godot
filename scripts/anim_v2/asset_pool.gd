class_name AssetPool
extends RefCounted
## 按场景/角色作用域管理的贴图缓存池（修复第一阶段审计发现 UIKit._tex_cache 只增不删导致 79.5MB 显存堆积的问题）。
## 支持 LRU 上限、按当前上阵角色释放闲置资源、以及粗略 RGBA8 显存估算。

const DEFAULT_MAX_ENTRIES := 72

static var _cache: Dictionary = {}       # path -> {"tex": Texture2D, "tag": String, "last_ms": int, "bytes": int}
static var _max_entries: int = DEFAULT_MAX_ENTRIES


static func set_max_entries(limit: int) -> void:
	_max_entries = maxi(16, limit)


static func get_tex(path: String, tag: String = "shared") -> Texture2D:
	if path == "":
		return null
	var now := Time.get_ticks_msec()
	if _cache.has(path):
		var entry: Dictionary = _cache[path]
		entry["last_ms"] = now
		return entry["tex"]
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		var res := load(path)
		if res is Texture2D:
			tex = res
	elif FileAccess.file_exists(path):
		var img := Image.load_from_file(ProjectSettings.globalize_path(path))
		if img != null:
			tex = ImageTexture.create_from_image(img)
	if tex == null:
		return null
	var est_bytes := tex.get_width() * tex.get_height() * 4
	_cache[path] = {"tex": tex, "tag": tag, "last_ms": now, "bytes": est_bytes}
	_enforce_cap()
	return tex


static func evict_other_heroes(keep_hero_id: String) -> int:
	## 离开战斗或切换主角色时调用：保留 shared 与当前角色，释放其他角色大图
	var remove_keys: Array[String] = []
	for k in _cache.keys():
		var t: String = str(_cache[k]["tag"])
		if t.begins_with("hero:") and t != "hero:" + keep_hero_id:
			remove_keys.append(k)
	for k in remove_keys:
		_cache.erase(k)
	return remove_keys.size()


static func clear_tag(tag: String) -> int:
	var remove_keys: Array[String] = []
	for k in _cache.keys():
		if str(_cache[k]["tag"]) == tag:
			remove_keys.append(k)
	for k in remove_keys:
		_cache.erase(k)
	return remove_keys.size()


static func clear_all() -> void:
	_cache.clear()


static func estimate_vram_mb() -> float:
	var total := 0
	for v in _cache.values():
		total += int(v["bytes"])
	return float(total) / (1024.0 * 1024.0)


static func stats() -> Dictionary:
	return {
		"entries": _cache.size(),
		"max_entries": _max_entries,
		"est_vram_mb": snappedf(estimate_vram_mb(), 0.01),
	}


static func _enforce_cap() -> void:
	while _cache.size() > _max_entries:
		var oldest_k := ""
		var oldest_t := 9223372036854775807
		for k in _cache.keys():
			var e: Dictionary = _cache[k]
			if str(e["tag"]) == "shared":
				continue
			if int(e["last_ms"]) < oldest_t:
				oldest_t = int(e["last_ms"])
				oldest_k = k
		if oldest_k == "":
			break
		_cache.erase(oldest_k)
