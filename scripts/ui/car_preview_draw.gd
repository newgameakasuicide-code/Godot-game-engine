class_name CarPreviewDraw
extends Control
## Live animated 8-bit pixel-art supercar showcase preview for the garage.

var model: Dictionary = {}
var _spin: float = 0.0
var _time: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true


func set_model(m: Dictionary) -> void:
	model = m
	queue_redraw()


func _process(delta: float) -> void:
	if not is_visible_in_tree() or model.is_empty():
		return
	_time += delta
	_spin += delta * 8.0
	queue_redraw()


func _draw() -> void:
	if model.is_empty():
		return
	var cx: float = roundf(size.x * 0.5)
	var cy: float = roundf(size.y * 0.58)

	# Crisp checkered showroom floor strip!
	var fy: float = roundf(cy + 20.0)
	var cell: float = 10.0
	var x: float = 6.0
	var i: int = 0
	while x < size.x - 10.0:
		draw_rect(Rect2(x, fy, cell, 4.0), Color(0.92, 0.92, 0.90) if (i % 2 == 0) else Color(0.18, 0.18, 0.24), true)
		x += cell
		i += 1

	var bob: float = roundf(sin(_time * 4.0) * 1.0)
	CarModels.draw_supercar(self, model, _spin, 0.0, false, false, true, 1.48, true, Vector2(cx + 4.0, cy + bob))
