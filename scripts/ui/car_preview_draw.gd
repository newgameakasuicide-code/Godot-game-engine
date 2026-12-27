class_name CarPreviewDraw
extends Control
## Live animated side-profile supercar showcase preview for the Title Screen.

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
	_spin += delta * 7.5
	queue_redraw()


func _draw() -> void:
	if model.is_empty():
		return
	var cx: float = size.x * 0.5
	var cy: float = size.y * 0.62
	var trim_c: Color = model["trim_color"]
	var accent_c: Color = model["accent_color"]
	var body_c: Color = model["body_color"]

	# Subtle showroom floor reflection line.
	var floor_y: float = cy + 28.0
	draw_line(Vector2(20.0, floor_y), Vector2(size.x - 20.0, floor_y), Color(trim_c.r, trim_c.g, trim_c.b, 0.45), 2.0)

	# Draw the exact sculpted supercar silhouette (hdr_mult clamped <= 0.72 so UI stays crisp!).
	var bob: float = sin(_time * 2.8) * 1.4
	draw_set_transform(Vector2(cx - 4.0, cy + bob), 0.0, Vector2(1.48, 1.48))
	CarModels.draw_supercar(
		self,
		str(model["id"]),
		body_c,
		trim_c,
		accent_c,
		_spin,
		0.0,
		false,
		true,
		10.0 + sin(_time * 16.0) * 3.0,
		trim_c,
		0.14,
		0.62,
		true
	)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
