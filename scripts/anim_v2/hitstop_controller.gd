class_name HitstopController
extends RefCounted
## 全局真实时间顿帧控制器（修复 A-04 假顿帧缺陷）。
## 使用 Time.get_ticks_msec() 墙钟计时，使角色动画、粒子/特效与镜头震动在命中瞬间同步冻结，
## 不会因为 battle.gd 单独 return 而漏冻 HeroAnim 或 Tween。

static var _freeze_until_ms: int = 0
static var _freeze_intensity: float = 0.0


static func trigger(duration_sec: float, intensity: float = 1.0) -> void:
	if duration_sec <= 0.0:
		return
	var until := Time.get_ticks_msec() + int(round(duration_sec * 1000.0))
	if until > _freeze_until_ms:
		_freeze_until_ms = until
		_freeze_intensity = maxf(_freeze_intensity, intensity)


static func is_frozen() -> bool:
	if _freeze_until_ms <= 0:
		return false
	if Time.get_ticks_msec() < _freeze_until_ms:
		return true
	_freeze_until_ms = 0
	_freeze_intensity = 0.0
	return false


static func time_scale() -> float:
	return 0.0 if is_frozen() else 1.0


static func intensity() -> float:
	return _freeze_intensity if is_frozen() else 0.0


static func clear() -> void:
	_freeze_until_ms = 0
	_freeze_intensity = 0.0
