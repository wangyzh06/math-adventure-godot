extends Control
## 主控制器：页面切换、全局淡入淡出、Toast 与主题。

const SCREENS := {
	"menu": preload("res://scripts/screens/main_menu.gd"),
	"map": preload("res://scripts/screens/adventure_map.gd"),
	"battle": preload("res://scripts/screens/battle.gd"),
	"heixiu": preload("res://scripts/screens/heixiu.gd"),
	"codex": preload("res://scripts/screens/codex.gd"),
	"heroes": preload("res://scripts/screens/heroes.gd"),
	"more": preload("res://scripts/screens/more.gd"),
}

const SCENE_ROUTES := {
	"gate": "res://scenes/gate/gate_of_beings.tscn",
}

var drag_scroll_enabled: bool = true
var current_screen: Control = null
var _switching := false
var _switch_started_ms := 0
var _fade_layer: CanvasLayer
var _fade: ColorRect
var _toast_layer: CanvasLayer
var _toast_box: PanelContainer
var _toast_label: Label
var _toast_tween: Tween
var _safe_insets := Vector4.ZERO
var _drag_target: ScrollContainer = null
var _drag_active := false
var _drag_moved := false
var _drag_start := Vector2.ZERO
var _drag_last_y := 0.0
var _drag_velocity := 0.0
var _drag_momentum := 0.0
var _momentum_target: ScrollContainer = null


func set_drag_scroll_enabled(enabled: bool) -> void:
	drag_scroll_enabled = enabled
	if not enabled:
		_drag_active = false
		_drag_moved = false
		_drag_target = null
		_drag_velocity = 0.0
		_drag_momentum = 0.0
		_momentum_target = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var th := Theme.new()
	th.default_font = UIKit.font()
	th.default_font_size = 18
	theme = th
	_build_overlays()
	GameState.toast.connect(_show_toast)
	_compute_safe_area()
	AudioManager.play_bgm("camp")
	switch_to("menu", {}, true)


func _compute_safe_area() -> void:
	if not (OS.has_feature("mobile") or OS.get_name() == "Android" or OS.get_name() == "iOS"):
		return
	var win := DisplayServer.window_get_size()
	if win.x <= 0 or win.y <= 0:
		return
	var safe := DisplayServer.get_display_safe_area()
	if safe.size.x <= 0 or safe.size.y <= 0:
		return
	if safe.position.x <= 0 and safe.position.y <= 0 and safe.size == win:
		return
	var vp := get_viewport_rect().size
	var sx := vp.x / float(win.x)
	var sy := vp.y / float(win.y)
	_safe_insets = Vector4(
		float(maxi(0, safe.position.x)) * sx,
		float(maxi(0, safe.position.y)) * sy,
		float(maxi(0, win.x - safe.end.x)) * sx,
		float(maxi(0, win.y - safe.end.y)) * sy
	)


func _input(event: InputEvent) -> void:
	if not drag_scroll_enabled:
		return
	# 触摸被 emulate_mouse_from_touch 转成鼠标事件后，ScrollContainer 自带的触摸拖拽不会触发，
	# 所以这里统一接管「按住拖动 = 滚动」，触摸与鼠标都走同一条路径。
	if event is InputEventScreenTouch:
		if event.pressed:
			_begin_drag(event.position)
		else:
			_end_drag()
		return
	if event is InputEventScreenDrag:
		_update_drag(event.position)
		if _drag_moved:
			get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_begin_drag(event.position)
		else:
			_end_drag()
		return
	if event is InputEventMouseMotion and _drag_active:
		_update_drag(event.position)
		if _drag_moved:
			get_viewport().set_input_as_handled()


func _begin_drag(pos: Vector2) -> void:
	_drag_momentum = 0.0
	_drag_velocity = 0.0
	_drag_target = null
	if current_screen != null:
		_drag_target = _find_scroll_at(current_screen, pos)
	_drag_active = _drag_target != null
	_drag_moved = false
	_drag_start = pos
	_drag_last_y = pos.y


func _update_drag(pos: Vector2) -> void:
	if not _drag_active or _drag_target == null or not is_instance_valid(_drag_target):
		return
	var dy := pos.y - _drag_last_y
	_drag_last_y = pos.y
	_drag_velocity = lerpf(_drag_velocity, dy, 0.5)
	if not _drag_moved and absf(pos.y - _drag_start.y) > 8.0:
		_drag_moved = true
	if _drag_moved:
		_drag_target.scroll_vertical -= int(round(dy))


func _end_drag() -> void:
	if _drag_active and _drag_moved:
		_drag_momentum = clampf(_drag_velocity * 6.0, -1400.0, 1400.0)
		_momentum_target = _drag_target
	else:
		_drag_momentum = 0.0
		_momentum_target = null
	_drag_active = false
	_drag_moved = false
	_drag_target = null


func _find_scroll_at(node: Node, pos: Vector2) -> ScrollContainer:
	var found: ScrollContainer = null
	for ch in node.get_children():
		var deeper := _find_scroll_at(ch, pos)
		if deeper != null:
			found = deeper
	if node is ScrollContainer:
		var sc: ScrollContainer = node
		if sc.is_visible_in_tree() and sc.get_global_rect().has_point(pos):
			found = sc
	return found


func _build_overlays() -> void:
	_fade_layer = CanvasLayer.new()
	_fade_layer.layer = 90
	add_child(_fade_layer)
	_fade = ColorRect.new()
	_fade.color = Color(0.015, 0.024, 0.05, 0.0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade_layer.add_child(_fade)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_toast_layer = CanvasLayer.new()
	_toast_layer.layer = 100
	add_child(_toast_layer)
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_toast_layer.add_child(holder)
	_toast_box = UIKit.panel(Color(0.045, 0.075, 0.13, 0.97), 999, Color(1, 1, 1, 0.16), 1, 0)
	_toast_box.add_theme_stylebox_override("panel", UIKit.sb(Color(0.045, 0.075, 0.13, 0.97), 999, Color(1, 1, 1, 0.16), 1, 0))
	_toast_box.anchor_left = 0.5
	_toast_box.anchor_right = 0.5
	_toast_box.anchor_top = 1.0
	_toast_box.anchor_bottom = 1.0
	_toast_box.offset_top = -126
	_toast_box.offset_bottom = -72
	_toast_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(_toast_box)
	var m := UIKit.margin(24, 10, 24, 10)
	_toast_box.add_child(m)
	_toast_label = UIKit.label("", 17, UIKit.TEAL)
	m.add_child(_toast_label)
	_toast_box.visible = false


func _show_toast(text: String, color: Color = UIKit.TEAL) -> void:
	if not is_instance_valid(_toast_box):
		return
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_label.text = text
	_toast_label.label_settings.font_color = color
	_toast_box.visible = true
	_toast_box.modulate.a = 0.0
	_toast_box.offset_top = -110
	_toast_box.offset_bottom = -56
	_toast_tween = create_tween()
	_toast_tween.set_parallel(true)
	_toast_tween.tween_property(_toast_box, "modulate:a", 1.0, 0.16)
	_toast_tween.tween_property(_toast_box, "offset_top", -126, 0.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_toast_tween.tween_property(_toast_box, "offset_bottom", -72, 0.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_toast_tween.chain().tween_interval(1.7)
	_toast_tween.chain().tween_property(_toast_box, "modulate:a", 0.0, 0.25)
	_toast_tween.chain().tween_callback(func(): _toast_box.visible = false)


func switch_to(target: String, args: Dictionary = {}, instant: bool = false) -> void:
	var has_script: bool = SCREENS.has(target)
	var has_scene: bool = SCENE_ROUTES.has(target)
	if _switching or (not has_script and not has_scene):
		return
	_switching = true
	_switch_started_ms = Time.get_ticks_msec()
	if not instant:
		_fade.mouse_filter = Control.MOUSE_FILTER_STOP
		var tw := create_tween()
		tw.tween_property(_fade, "color:a", 1.0, 0.15)
		await tw.finished
	else:
		_fade.color.a = 1.0
	if current_screen != null:
		current_screen.queue_free()
		current_screen = null
	var scr: Control = null
	if has_scene:
		var path_str: String = str(SCENE_ROUTES[target])
		var packed: PackedScene = load(path_str) as PackedScene
		if packed != null:
			scr = packed.instantiate() as Control
	else:
		scr = SCREENS[target].new()
	if scr == null:
		_fade.color.a = 0.0
		_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_switching = false
		return
	set_drag_scroll_enabled(target != "gate")
	scr.set("main", self)
	scr.set("args", args)
	add_child(scr)
	scr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if _safe_insets != Vector4.ZERO and target != "gate":
		scr.offset_left = _safe_insets.x
		scr.offset_top = _safe_insets.y
		scr.offset_right = -_safe_insets.z
		scr.offset_bottom = -_safe_insets.w
	if scr.has_signal("navigate"):
		scr.connect("navigate", Callable(self, "_on_screen_navigate"))
	current_screen = scr
	await get_tree().process_frame
	await get_tree().process_frame
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tw2 := create_tween()
	tw2.tween_property(_fade, "color:a", 0.0, 0.22)
	await tw2.finished
	_switching = false


func _process(_delta: float) -> void:
	# 拖拽惯性
	if not _drag_active and absf(_drag_momentum) > 12.0 and is_instance_valid(_momentum_target):
		_momentum_target.scroll_vertical -= int(round(_drag_momentum * _delta))
		_drag_momentum *= pow(0.02, _delta)
	else:
		_drag_momentum = 0.0
		_momentum_target = null
	# 兜底：切换流程若因异常中断（界面被释放 / 补间被打断），_switching 会卡住，
	# 后续所有跳转都会被拦掉。超过 3 秒即强制复位并清除遮罩。
	if _switching and Time.get_ticks_msec() - _switch_started_ms > 3000:
		push_warning("switch_to 超时未完成，已强制复位（target 流程可能被中断）")
		_switching = false
		if _fade != null:
			_fade.color.a = 0.0
			_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _on_screen_navigate(target: String, args: Dictionary = {}) -> void:
	switch_to(target, args)


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_GO_BACK_REQUEST:
			_handle_back()
		NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED:
			_on_app_pause()
		NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_APPLICATION_RESUMED:
			_on_app_resume()


func _on_app_pause() -> void:
	GameState.save_game()
	if not OS.has_feature("mobile"):
		return
	if current_screen != null and current_screen.has_method("on_app_pause"):
		current_screen.call("on_app_pause")
	get_tree().paused = true


func _on_app_resume() -> void:
	if not OS.has_feature("mobile"):
		return
	get_tree().paused = false
	if current_screen != null and current_screen.has_method("on_app_resume"):
		current_screen.call("on_app_resume")


func _handle_back() -> void:
	if _switching:
		return
	if current_screen != null and current_screen.has_method("handle_back"):
		if bool(current_screen.call("handle_back")):
			return
	if current_screen != null and str(current_screen.get_script().resource_path).ends_with("main_menu.gd"):
		get_tree().quit()
	else:
		switch_to("menu", {})
