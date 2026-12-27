class_name MinimapDraw
extends Control
## Crisp reusable side-scrolling elevation profile map used in both the HUD
## progress bar and the title screen track-selector preview cards.

var track: TrackData
var cars: Array = []
var show_cars: bool = true
var stroke_width: float = 2.8
var padding: float = 12.0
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

	var span_y: float = maxf(track.max_y - track.min_y, 120.0)
	var pts := PackedVector2Array()
	var fill_pts := PackedVector2Array()
	var segs: int = 80 if show_cars else 56
	for i in range(segs + 1):
		var frac: float = float(i) / float(segs)
		var wx: float = lerpf(track.start_x, track.finish_x, frac)
		var wy: float = track.get_height_at(wx)
		var mx: float = padding + frac * w
		var my: float = clampf(padding + ((wy - track.min_y) / span_y) * h * 0.58 + h * 0.21, padding, size.y - padding)
		pts.append(Vector2(mx, my))
		fill_pts.append(Vector2(mx, my))

	var base_c: Color = track.primary_color if is_selected else Color(0.55, 0.65, 0.80, 0.7)
	# Subtle sector divider ticks (1/3 and 2/3 progress).
	for sf in [0.333, 0.666]:
		var sx: float = padding + sf * w
		draw_line(Vector2(sx, padding * 0.6), Vector2(sx, size.y - padding * 0.6), Color(0.65, 0.78, 0.95, 0.16), 1.0)

	# Subtle gradient-like fill beneath the elevation ridge.
	fill_pts.append(Vector2(padding + w, size.y - padding * 0.45))
	fill_pts.append(Vector2(padding, size.y - padding * 0.45))
	draw_colored_polygon(fill_pts, Color(base_c.r * 0.35, base_c.g * 0.35, base_c.b * 0.35, 0.22))

	# Boost pad highlights along the profile.
	for pad in track.boost_pads:
		var f0: float = track.get_progress(float(pad["x_start"]))
		var f1: float = track.get_progress(float(pad["x_end"]))
		var x0: float = padding + f0 * w
		var x1: float = padding + f1 * w
		var y0: float = clampf(padding + ((track.get_height_at(float(pad["x_start"])) - track.min_y) / span_y) * h * 0.58 + h * 0.21, padding, size.y - padding)
		draw_line(Vector2(x0, y0), Vector2(maxf(x1, x0 + 4.0), y0), Color(1.0, 0.78, 0.16, 0.9), stroke_width + 1.0)

	# Main profile neon line.
	draw_polyline(pts, Color(base_c.r, base_c.g, base_c.b, 0.34), stroke_width + 3.0, true)
	draw_polyline(pts, Color(minf(base_c.r, 1.0), minf(base_c.g, 1.0), minf(base_c.b, 1.0), 0.96), stroke_width, true)

	# Finish flag marker tick on the right edge.
	var fin_y: float = pts[pts.size() - 1].y
	draw_line(Vector2(padding + w, fin_y - 10.0), Vector2(padding + w, fin_y + 10.0), Color(1.0, 0.85, 0.2, 0.95), 2.5)

	# Live racer dots on the elevation contour!
	if show_cars:
		for c in cars:
			if c == null:
				continue
			var f: float = clampf(c.get_progress(), 0.0, 1.0)
			var cx: float = clampf(padding + f * w, padding * 0.85, size.x - padding * 0.85)
			var cy: float = clampf(padding + ((c.pos.y - track.min_y) / span_y) * h * 0.58 + h * 0.21, padding * 0.85, size.y - padding * 0.85)
			var cc: Color = c.trim_color
			var rad: float = 5.4 if c.is_player else 3.8
			draw_circle(Vector2(cx, cy), rad + 2.0, Color(0.0, 0.0, 0.0, 0.78))
			draw_circle(Vector2(cx, cy), rad, Color(minf(cc.r, 1.0), minf(cc.g, 1.0), minf(cc.b, 1.0), 1.0))
			if c.is_player:
				draw_arc(Vector2(cx, cy), rad + 2.8, 0.0, TAU, 16, Color(1.0, 1.0, 1.0, 0.92), 1.3)
