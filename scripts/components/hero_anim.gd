class_name HeroAnim
extends Control
## 横向序列帧角色动画控件（用于主菜单 / 角色殿堂的循环跑图展示）。

var sheet: Texture2D = null
var frames := 1
var fps := 10.0
var playing := true
var frame := 0
var _t := 0.0


func set_sheet(tex: Texture2D, frame_count: int = 1, play: bool = true, speed: float = 10.0) -> void:
	sheet = tex
	frames = max(1, frame_count)
	fps = speed
	playing = play
	frame = 0
	_t = 0.0
	queue_redraw()


func _process(delta: float) -> void:
	if not playing or sheet == null or frames <= 1:
		return
	_t += delta
	var f := int(_t * fps) % frames
	if f != frame:
		frame = f
		queue_redraw()


func _draw() -> void:
	if sheet == null:
		return
	var fw := float(sheet.get_width()) / float(frames)
	var fh := float(sheet.get_height())
	if fw <= 0.0 or fh <= 0.0:
		return
	var src := Rect2(float(frame) * fw, 0.0, fw, fh)
	var sc := minf(size.x / fw, size.y / fh)
	var draw_size := Vector2(fw, fh) * sc
	var dst := Rect2((size - draw_size) * 0.5, draw_size)
	draw_texture_rect_region(sheet, dst, src, Color(1, 1, 1, 1))
