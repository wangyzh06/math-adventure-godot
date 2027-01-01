class_name GateHeroVisual
extends Node2D
## 角色视觉适配器（剑戟版）：封装 HeroAnim（小黑优先 CharacterRigV2，无限/鹿野走 SakugaActorV2），
## 脚底居中 Node2D 翻转，叠加瞬步青色残影、灵反金环、刀光闪帧、御金剑环与受击闪白。

var hero_key: String = "xiaohei_human"
var _pivot: Node2D
var _hero_anim: HeroAnim = null
var _fallback_mode: bool = false
var _facing: int = 1
var _scale_fx: Vector2 = Vector2.ONE
var _target_scale_fx: Vector2 = Vector2.ONE
var _flash_t: float = 0.0
var _flash_col: Color = Color.WHITE
var _crouching: bool = false
var _dashing: bool = false
var _parry_glow_t: float = 0.0
var _sword_aura_t: float = 0.0
var _afterimages: Array[Dictionary] = []
var _afterimage_cd: float = 0.0
var _t: float = 0.0
var _current_state: String = "idle"
var _accent: Color = GateArt.CYAN
var _accent2: Color = GateArt.GOLD


func setup(key: String) -> void:
	hero_key = key
	var meta: Dictionary = GameData.hero(key)
	_accent = meta.get("accent", GateArt.CYAN) as Color
	_accent2 = meta.get("accent2", GateArt.GOLD) as Color
	if _pivot == null:
		_pivot = Node2D.new()
		_pivot.name = "FootPivot"
		add_child(_pivot)
	if _hero_anim == null:
		_hero_anim = HeroAnim.new()
		_hero_anim.name = "HeroAnimAdapter"
		_hero_anim.size = Vector2(116, 132)
		_hero_anim.position = Vector2(-58, -120)
		_hero_anim.show_fx = false
		_hero_anim.aura_strength = 0.45
		_hero_anim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_pivot.add_child(_hero_anim)
	var opt_tex: Texture2D = GateArt.load_optional_tex("hero_%s" % key)
	if opt_tex != null:
		_hero_anim.visible = false
		_fallback_mode = true
	else:
		_hero_anim.visible = true
		_hero_anim.setup_hero(key, "idle", false, false)
		_fallback_mode = not _hero_anim._has_active_v2() and _hero_anim.current_texture() == null
	_current_state = "idle"
	_afterimages.clear()


func play_action(state_name: String, is_loop: bool = true, force: bool = false) -> void:
	if _current_state == state_name and not force:
		return
	_current_state = state_name
	if _hero_anim != null and _hero_anim.visible:
		_hero_anim.play_state(state_name, is_loop, -1.0, force)


func set_facing(dir: int) -> void:
	_facing = -1 if dir < 0 else 1


func set_flags(crouching: bool, dashing: bool, parry_window: bool, sword_aura: bool) -> void:
	_crouching = crouching
	_dashing = dashing
	if parry_window:
		_parry_glow_t = maxf(_parry_glow_t, 0.08)
	if sword_aura:
		_sword_aura_t = maxf(_sword_aura_t, 0.08)


func trigger_parry_flash() -> void:
	_parry_glow_t = 0.32
	trigger_flash(GateArt.GOLD, 0.16)
	squash_stretch(1.24, 0.86)


func squash_stretch(sx: float, sy: float) -> void:
	_scale_fx = Vector2(sx, sy)


func trigger_flash(color: Color = Color.WHITE, dur: float = 0.16) -> void:
	_flash_t = maxf(_flash_t, dur)
	_flash_col = color
	if _hero_anim != null and _hero_anim.visible:
		_hero_anim.flash_hit(color, dur)


func tick(delta: float, invuln_blink: bool) -> void:
	_t += delta
	_flash_t = maxf(0.0, _flash_t - delta)
	_parry_glow_t = maxf(0.0, _parry_glow_t - delta)
	_sword_aura_t = maxf(0.0, _sword_aura_t - delta)
	_afterimage_cd = maxf(0.0, _afterimage_cd - delta)
	if _dashing and _afterimage_cd <= 0.0:
		_afterimage_cd = 0.032
		_afterimages.append({"offset": Vector2.ZERO, "facing": _facing, "t": 0.0, "dur": 0.22})
	for i in range(_afterimages.size() - 1, -1, -1):
		var ai: Dictionary = _afterimages[i] as Dictionary
		var nt: float = float(ai["t"]) + delta
		var off: Vector2 = ai["offset"] as Vector2
		off.x -= float(ai["facing"]) * 240.0 * delta
		ai["t"] = nt
		ai["offset"] = off
		if nt >= float(ai["dur"]):
			_afterimages.remove_at(i)
	if _dashing:
		_target_scale_fx = Vector2(1.26, 0.80)
	elif _crouching:
		_target_scale_fx = Vector2(1.16, 0.72)
	else:
		_target_scale_fx = Vector2.ONE
	_scale_fx = _scale_fx.lerp(_target_scale_fx, minf(1.0, delta * 16.0))
	if _pivot != null:
		_pivot.scale = Vector2(float(_facing) * _scale_fx.x, _scale_fx.y)
		if invuln_blink and not _dashing:
			_pivot.modulate.a = 0.45 if (int(_t * 18.0) % 2 == 0) else 0.95
		else:
			_pivot.modulate.a = 1.0
	queue_redraw()


func _draw() -> void:
	# 脚底柔影
	GateArt.draw_ink_blob(self, Vector2(0.0, 2.0), 28.0, 7.0, Color(0.0, 0.0, 0.0, 0.36), Color(0.0, 0.0, 0.0, 0.0))
	# 水墨青色瞬步残影
	for ai_v in _afterimages:
		var ai: Dictionary = ai_v as Dictionary
		var ratio: float = clampf(float(ai["t"]) / maxf(0.01, float(ai["dur"])), 0.0, 1.0)
		var off: Vector2 = ai["offset"] as Vector2
		var col: Color = Color(GateArt.CYAN.r, GateArt.CYAN.g, GateArt.CYAN.b, (1.0 - ratio) * 0.46)
		GateArt.draw_ink_blob(self, off + Vector2(0.0, -38.0), 22.0, 36.0, col, Color(col.r, col.g, col.b, col.a * 1.4))
	# 若缺少贴图（纯程序化兜底）绘制角色剪影
	if _fallback_mode:
		var body_col: Color = _accent
		var body_h: float = 68.0 if not _crouching else 46.0
		GateArt.draw_ink_blob(self, Vector2(0.0, -body_h * 0.5), 24.0, body_h * 0.52, body_col, _accent2)
		draw_circle(Vector2(float(_facing) * 8.0, -body_h * 0.72), 6.0, GateArt.PAPER_WHITE)
		draw_circle(Vector2(float(_facing) * 10.0, -body_h * 0.72), 2.8, GateArt.INK_DARK)
	# 灵反窗口/成功青金锐环（不遮挡角色轮廓）
	if _parry_glow_t > 0.0:
		var pa: float = clampf(_parry_glow_t * 3.5, 0.0, 1.0)
		draw_arc(Vector2(0.0, -44.0), 48.0 + (1.0 - pa) * 18.0, 0.0, TAU, 32, Color(GateArt.CYAN.r, GateArt.CYAN.g, GateArt.CYAN.b, pa * 0.85), 2.8, true)
		draw_arc(Vector2(0.0, -44.0), 42.0 + (1.0 - pa) * 12.0, -0.8, 2.2, 18, Color(GateArt.GOLD.r, GateArt.GOLD.g, GateArt.GOLD.b, pa * 0.92), 2.2, true)
	# 无限 · 御金剑环环绕飞剑
	if _sword_aura_t > 0.0:
		for i in 4:
			var ang: float = _t * 7.5 + float(i) * (TAU * 0.25)
			var sp: Vector2 = Vector2(cos(ang) * 74.0, -44.0 + sin(ang) * 26.0)
			var dir: Vector2 = Vector2(-sin(ang), cos(ang) * 0.35).normalized()
			draw_line(sp - dir * 16.0, sp + dir * 20.0, GateArt.PAPER_WHITE, 4.2, true)
			draw_line(sp - dir * 12.0, sp + dir * 16.0, GateArt.GOLD, 2.0, true)
	# 受击/灵反轻闪遮罩
	if _flash_t > 0.0:
		draw_circle(Vector2(0.0, -46.0), 34.0, Color(_flash_col.r, _flash_col.g, _flash_col.b, minf(0.32, _flash_t * 2.2)))
