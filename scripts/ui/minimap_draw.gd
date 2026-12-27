class_name MinimapDraw
extends Control
## Crisp 8-bit side-scrolling elevation profile map for track cards and race HUD.

var track: TrackData
var cars: Array = []
var show_cars: bool = true
var stroke_width: float = 2.0
var padding: float = 6.0
var is_selected: bool = true


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true


func set_track_data(new_track: TrackData, new_cars: Array = []) -> void:
	track = new_track
	cars = new_cars
	queue_redraw()


func _process(_delta: float) -> void:
	if show_cars and not cars.is_empty():
		queue_redraw()


func _draw() -> void:
	if track == null:
		return
	var w: float = size.x - padding * 2.0
	var h: float = size.y - padding * 2.0
	if w <= 8.0 or h <= 8.0:
		return

	var span_y: float = maxf(track.max_y - track.min_y, 60.0)
	var pts := PackedVector2Array()
	var fill_pts := PackedVector2Array()
	var segs: int = 56 if show_cars else 42
	for i in range(segs + 1):
		var frac: float = float(i) / float(segs)
		var wx: float = lerpf(track.start_x, track.finish_x, frac)
		var wy: float = track.get_height_at(wx)
		var mx: float = roundf(padding + frac * w)
		var my: float = roundf(clampf(padding + ((wy - track.min_y) / span_y) * h * 0.62 + h * 0.19, padding, size.y - padding))
		pts.append(Vector2(mx, my))
		fill_pts.append(Vector2(mx, my))

	var base_c: Color = track.primary_color if is_selected else Color(0.55, 0.58, 0.66, 0.85)
	for sf in [0.333, 0.666]:
		var sx: float = roundf(padding + sf * w)
		draw_line(Vector2(sx, padding * 0.6), Vector2(sx, size.y - padding * 0.6), Color(0.85, 0.85, 0.85, 0.22), 1.0)

	fill_pts.append(Vector2(padding + w, size.y - padding * 0.4))
	fill_pts.append(Vector2(padding, size.y - padding * 0.4))
	draw_colored_polygon(fill_pts, Color(track.grass_top.r * 0.7, track.grass_top.g * 0.7, track.grass_top.b * 0.7, 0.55))

	for pad in track.boost_pads:
		var f0: float = track.get_progress(float(pad["x_start"]))
		var f1: float = track.get_progress(float(pad["x_end"]))
		var x0: float = padding + f0 * w
		var x1: float = padding + f1 * w
		var y0: float = clampf(padding + ((track.get_height_at(float(pad["x_start"])) - track.min_y) / span_y) * h * 0.62 + h * 0.19, padding, size.y - padding)
		draw_line(Vector2(x0, y0), Vector2(maxf(x1, x0 + 3.0), y0), Color(1.0, 0.82, 0.14, 1.0), stroke_width + 1.0)

	draw_polyline(pts, Color(0.96, 0.96, 0.92, 0.96) if is_selected else base_c, stroke_width, false)

	var fin_y: float = pts[pts.size() - 1].y
	draw_rect(Rect2(padding + w - 1.0, fin_y - 6.0, 3.0, 12.0), Color(0.98, 0.84, 0.16), true)

	if show_cars:
		for c in cars:
			if c == null:
				continue
			var f: float = clampf(c.get_progress(), 0.0, 1.0)
			var cx: float = roundf(clampf(padding + f * w, padding, size.x - padding))
			var cy: float = roundf(clampf(padding + ((c.pos.y - track.min_y) / span_y) * h * 0.62 + h * 0.19, padding, size.y - padding))
			var cc: Color = c.trim_color
			var sz: float = 6.0 if c.is_player else 4.0
			draw_rect(Rect2(cx - sz * 0.5 - 1.0, cy - sz * 0.5 - 1.0, sz + 2.0, sz + 2.0), Color(0.06, 0.06, 0.08), true)
			draw_rect(Rect2(cx - sz * 0.5, cy - sz * 0.5, sz, sz), cc, true)
