class_name TrackRenderer
extends Node2D
## Authentic 8-bit side-scrolling race world renderer:
## - Daytime blue sky (or Alpine blue / Riviera sunset), pixel sun, drifting clouds
## - Distant parallax hills, alpine snow peaks, or sparkling sunset ocean
## - Multi-tiered GRANDSTANDS filled with animated cheering spectators waving flags!
## - Cypress/pine/palm trees, sponsor billboards, tire stacks, corner pennants
## - Red/white FIA kerbs, asphalt road, speed-boost chevron strips, checkered arches!

var track: TrackData
var target_camera: Camera2D

var _bg_layer: CanvasLayer
var _bg_draw: Control
var _world_back: Node2D
var _world_front: Node2D

var _time: float = 0.0
var _countdown_stage: int = 0
var _road_flashes: Array[Dictionary] = []


func _ready() -> void:
	_bg_layer = CanvasLayer.new()
	_bg_layer.name = "SkyParallaxLayer"
	_bg_layer.layer = -2
	add_child(_bg_layer)

	_bg_draw = Control.new()
	_bg_draw.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg_draw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg_draw.draw.connect(_draw_sky_and_parallax)
	_bg_layer.add_child(_bg_draw)

	_world_back = Node2D.new()
	_world_back.z_index = -2
	_world_back.draw.connect(_draw_world_back)
	add_child(_world_back)

	_world_front = Node2D.new()
	_world_front.z_index = 12
	_world_front.draw.connect(_draw_arches_front)
	add_child(_world_front)


func set_track(new_track: TrackData) -> void:
	track = new_track
	_road_flashes.clear()


func set_countdown_stage(stage: int) -> void:
	_countdown_stage = stage


func trigger_road_flash(world_x: float, color: Color) -> void:
	_road_flashes.append({"x": world_x, "life": 1.0, "color": color})
	if _road_flashes.size() > 10:
		_road_flashes.pop_front()


func _process(delta: float) -> void:
	if track == null:
		return
	_time += delta
	var i: int = _road_flashes.size() - 1
	while i >= 0:
		_road_flashes[i]["life"] = float(_road_flashes[i]["life"]) - delta * 3.2
		if float(_road_flashes[i]["life"]) <= 0.0:
			_road_flashes.remove_at(i)
		i -= 1
	_bg_draw.queue_redraw()
	_world_back.queue_redraw()
	_world_front.queue_redraw()


func _draw_sky_and_parallax() -> void:
	if track == null:
		return
	var vw: float = _bg_draw.size.x
	var vh: float = _bg_draw.size.y
	if vw < 8.0 or vh < 8.0:
		return
	var cam_x: float = target_camera.global_position.x if target_camera else 0.0

	# 1. Stepped 8-bit banded sky gradient (crisp retro color bands, NO blur!).
	var bands: int = 8
	for b in range(bands):
		var frac: float = float(b) / float(bands - 1)
		var col: Color = track.sky_top.lerp(track.sky_mid, frac * 1.4) if frac < 0.6 else track.sky_mid.lerp(track.sky_low, (frac - 0.6) / 0.4)
		var y0: float = floorf(float(b) * vh / float(bands))
		var bh: float = ceilf(vh / float(bands)) + 1.0
		_bg_draw.draw_rect(Rect2(0.0, y0, vw, bh), col, true)

	# 2. Crisp chunky pixel Sun!
	var sun_x: float = vw * 0.78
	var sun_y: float = 72.0 if track.theme != "coast" else 178.0
	var sun_r: float = 28.0 if track.theme != "coast" else 42.0
	var sun_outer: Color = Color(1.0, 0.94, 0.56, 0.30) if track.theme != "coast" else Color(1.0, 0.64, 0.22, 0.34)
	var sun_core: Color = Color(1.0, 0.96, 0.68, 1.0) if track.theme != "coast" else Color(1.0, 0.86, 0.30, 1.0)
	_bg_draw.draw_circle(Vector2(sun_x, sun_y), sun_r + 10.0, sun_outer)
	_bg_draw.draw_circle(Vector2(sun_x, sun_y), sun_r, sun_core)
	_bg_draw.draw_circle(Vector2(sun_x - 4.0, sun_y - 4.0), sun_r * 0.62, Color(1.0, 0.99, 0.88, 0.72))

	# 3. Drifting puffy 8-bit pixel clouds!
	var cloud_tile: float = 1400.0
	for cl in track.clouds:
		var raw_x: float = float(cl["x"]) - cam_x * 0.045 - _time * float(cl["speed"])
		var cx: float = fposmod(raw_x, cloud_tile) - 80.0
		if cx > vw + 80.0:
			continue
		var cy: float = float(cl["y"])
		var cw: float = float(cl["w"])
		var ch: float = float(cl["h"])
		var c_body: Color = Color(0.98, 0.98, 1.0, 1.0) if track.theme != "coast" else Color(1.0, 0.88, 0.74, 1.0)
		var c_sh: Color = Color(0.76, 0.86, 0.96, 1.0) if track.theme != "coast" else Color(0.94, 0.64, 0.48, 1.0)
		_bg_draw.draw_rect(Rect2(roundf(cx), roundf(cy), cw, ch), c_body, true)
		_bg_draw.draw_rect(Rect2(roundf(cx + 8.0), roundf(cy - ch * 0.55), cw - 16.0, ch * 0.65), c_body, true)
		_bg_draw.draw_rect(Rect2(roundf(cx), roundf(cy + ch - 3.0), cw, 3.0), c_sh, true)

	# 4. Distant parallax backdrop (Ocean for Coast, Rolling Hills / Snow Peaks for GP & Alpine!).
	if track.theme == "coast":
		_bg_draw.draw_rect(Rect2(0.0, 198.0, vw, vh - 198.0), track.hill_far, true)
		_bg_draw.draw_rect(Rect2(0.0, 224.0, vw, vh - 224.0), track.hill_near, true)
		# Shimmering sunset sun-glint pixel ripples on the sea!
		for row in range(10):
			var ry: float = 204.0 + float(row) * 14.0
			var rw: float = 18.0 + float(row) * 10.0 + sin(_time * 4.0 + float(row)) * 8.0
			_bg_draw.draw_rect(Rect2(sun_x - rw * 0.5, ry, rw, 3.0), Color(1.0, 0.86, 0.40, 0.82), true)
	else:
		var m_tile: float = 1280.0
		var m_off: float = fposmod(cam_x * 0.08, m_tile)
		for rep in range(-1, 2):
			var shift: float = float(rep) * m_tile - m_off
			if shift > vw + 100.0 or shift + m_tile < -100.0:
				continue
			var pts := PackedVector2Array()
			for p in track.far_peaks:
				pts.append(Vector2(p.x + shift, p.y))
			_bg_draw.draw_colored_polygon(pts, track.hill_far)
			# Snow caps on Alpine peaks!
			if track.theme == "alpine":
				for k in range(1, track.far_peaks.size() - 1):
					var peak: Vector2 = track.far_peaks[k]
					if peak.y < 142.0:
						var px: float = peak.x + shift
						_bg_draw.draw_colored_polygon(PackedVector2Array([
							Vector2(px, peak.y),
							Vector2(px - 22.0, peak.y + 30.0),
							Vector2(px + 22.0, peak.y + 30.0),
						]), Color(0.95, 0.97, 1.0, 1.0))

		# Closer rolling green hillside layer (0.16x parallax).
		var h_tile: float = 420.0
		var h_off: float = fposmod(cam_x * 0.16, h_tile)
		var near_pts := PackedVector2Array()
		near_pts.append(Vector2(-40.0, vh + 20.0))
		var hx: float = -40.0
		while hx <= vw + 80.0:
			var wy: float = 228.0 + sin((hx + h_off) / h_tile * TAU) * 20.0 + cos((hx + h_off) / (h_tile * 0.5) * TAU) * 9.0
			near_pts.append(Vector2(hx, roundf(wy)))
			hx += 16.0
		near_pts.append(Vector2(vw + 80.0, vh + 20.0))
		_bg_draw.draw_colored_polygon(near_pts, track.hill_near)


func _draw_world_back() -> void:
	if track == null:
		return
	var cam_x: float = target_camera.global_position.x if target_camera else 320.0
	var cam_zx: float = target_camera.zoom.x if target_camera else 1.0
	var half_span: float = (640.0 / maxf(cam_zx, 0.35)) * 0.72 + 220.0
	var x_min: float = maxf(0.0, cam_x - half_span)
	var x_max: float = minf(track.finish_x + 1500.0, cam_x + half_span)
	var step: float = 24.0
	var beat: float = AudioManager.beat_pulse

	# 1. Trees behind the track (cypress / pine / palm!).
	for tr_d in track.trees:
		var tx: float = float(tr_d["x"])
		if tx < x_min - 60.0 or tx > x_max + 60.0:
			continue
		var gy: float = track.get_height_at(tx)
		_draw_pixel_tree(tx, gy, float(tr_d["h"]), str(tr_d["kind"]))

	# 2. PACKED MULTI-TIERED GRANDSTANDS WITH BOUNCING SPECTATORS & WAVING FLAGS!
	for gs in track.grandstands:
		var gx: float = float(gs["x"])
		var gw: float = float(gs["w"])
		if gx + gw < x_min - 80.0 or gx > x_max + 80.0:
			continue
		_draw_grandstand(gs, beat)

	# 3. Classic GP Sponsor Billboards!
	var font: Font = ThemeDB.fallback_font
	for bb in track.billboards:
		var bx: float = float(bb["x"])
		if bx < x_min - 90.0 or bx > x_max + 90.0:
			continue
		var gy: float = track.get_height_at(bx)
		var bg_c: Color = bb["bg"]
		var fg_c: Color = bb["fg"]
		var label: String = str(bb["text"])
		# Wooden/steel posts
		_world_back.draw_rect(Rect2(bx - 28.0, gy - 26.0, 4.0, 28.0), Color(0.28, 0.28, 0.34), true)
		_world_back.draw_rect(Rect2(bx + 24.0, gy - 26.0, 4.0, 28.0), Color(0.28, 0.28, 0.34), true)
		# Crisp outlined billboard panel
		_world_back.draw_rect(Rect2(bx - 42.0, gy - 50.0, 84.0, 26.0), Color(0.10, 0.08, 0.12), true)
		_world_back.draw_rect(Rect2(bx - 40.0, gy - 48.0, 80.0, 22.0), bg_c, true)
		_world_back.draw_rect(Rect2(bx - 40.0, gy - 48.0, 80.0, 3.0), fg_c, true)
		var sz: Vector2 = font.get_string_size(label, HORIZONTAL_ALIGNMENT_CENTER, -1, 10)
		_world_back.draw_string(font, Vector2(roundf(bx - sz.x * 0.5), roundf(gy - 33.0)), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, fg_c)

	# 4. Trackside Fluttering Racing Flag Poles!
	for fl in track.flags:
		var fx: float = float(fl["x"])
		if fx < x_min - 40.0 or fx > x_max + 40.0:
			continue
		var gy: float = track.get_height_at(fx)
		var phase: float = float(fl["phase"])
		var col: Color = fl["col"]
		_world_back.draw_rect(Rect2(fx - 1.0, gy - 58.0, 3.0, 60.0), Color(0.84, 0.86, 0.90), true)
		_world_back.draw_rect(Rect2(fx - 2.0, gy - 60.0, 5.0, 3.0), Color(0.98, 0.84, 0.16), true)
		# Waving segmented pixel flag!
		for seg in range(4):
			var wy: float = gy - 57.0 + sin(_time * 8.5 + phase + float(seg) * 0.85) * 2.4
			var fc: Color = col if seg < 3 else col.darkened(0.18)
			_world_back.draw_rect(Rect2(fx + 2.0 + float(seg) * 5.0, roundf(wy), 5.0, 10.0), fc, true)

	# 5. Tire Barrier Stacks along shoulders!
	for tsx in track.tire_stacks:
		if tsx < x_min - 40.0 or tsx > x_max + 40.0:
			continue
		var gy: float = track.get_height_at(tsx)
		for row in range(2):
			for col_i in range(3):
				var tx: float = tsx + float(col_i) * 9.0
				var ty: float = gy - 6.0 - float(row) * 7.0
				var tc: Color = track.kerb_a if (col_i + row) % 2 == 0 else track.kerb_b
				_world_back.draw_rect(Rect2(tx, ty, 8.0, 6.0), Color(0.12, 0.12, 0.16), true)
				_world_back.draw_rect(Rect2(tx + 1.0, ty + 1.0, 6.0, 4.0), tc, true)

	# 6. Jump launch chevron signposts!
	for jz in track.jump_zones:
		var jx: float = float(jz["x"])
		if jx < x_min - 120.0 or jx > x_max + 120.0:
			continue
		var ky: float = track.get_height_at(jx - 32.0)
		_world_back.draw_rect(Rect2(jx - 34.0, ky - 30.0, 4.0, 32.0), Color(0.24, 0.24, 0.30), true)
		_world_back.draw_rect(Rect2(jx - 46.0, ky - 46.0, 28.0, 18.0), Color(0.10, 0.08, 0.12), true)
		_world_back.draw_rect(Rect2(jx - 44.0, ky - 44.0, 24.0, 14.0), Color(0.98, 0.80, 0.10), true)
		_world_back.draw_polyline(PackedVector2Array([
			Vector2(jx - 37.0, ky - 33.0),
			Vector2(jx - 32.0, ky - 41.0),
			Vector2(jx - 27.0, ky - 33.0),
		]), Color(0.10, 0.08, 0.12), 2.5)

	# 7. Solid Terrain / Grass Earth Skirt & Asphalt Road Deck with Classic Red/White Kerbs!
	var top_pts := PackedVector2Array()
	var bot_pts := PackedVector2Array()
	var rx: float = x_min
	while rx <= x_max + step:
		var cx: float = minf(rx, track.finish_x + 1500.0)
		var ry: float = track.get_height_at(cx)
		top_pts.append(Vector2(cx, ry))
		bot_pts.append(Vector2(cx, ry + 560.0))
		rx += step

	if top_pts.size() >= 2:
		# Deep solid ground/grass fill beneath the road.
		var earth_fill := PackedVector2Array()
		for p in top_pts:
			earth_fill.append(p)
		for k in range(bot_pts.size() - 1, -1, -1):
			earth_fill.append(bot_pts[k])
		var earth_c: Color = track.grass_top.darkened(0.32)
		_world_back.draw_colored_polygon(earth_fill, earth_c)

		# Crisp upper asphalt ribbon (26px thick) with alternating FIA red/white kerbs!
		var road_bot := PackedVector2Array()
		var curb_top := PackedVector2Array()
		for p in top_pts:
			road_bot.append(p + Vector2(0.0, 28.0))
			curb_top.append(p + Vector2(0.0, 22.0))
		var asphalt_poly := PackedVector2Array()
		for p in top_pts:
			asphalt_poly.append(p)
		for k in range(road_bot.size() - 1, -1, -1):
			asphalt_poly.append(road_bot[k])
		_world_back.draw_colored_polygon(asphalt_poly, track.asphalt)

		# Darker lower track shadow strip.
		var dark_strip := PackedVector2Array()
		for p in curb_top:
			dark_strip.append(p)
		for k in range(road_bot.size() - 1, -1, -1):
			dark_strip.append(road_bot[k])
		_world_back.draw_colored_polygon(dark_strip, track.asphalt_dark)

		# Crisp alternating pixel grass verge strip right under the track edge!
		var k_step: float = 28.0
		var kx: float = floorf(x_min / k_step) * k_step
		while kx <= x_max:
			var y0: float = track.get_height_at(kx)
			var y1: float = track.get_height_at(kx + k_step)
			var alt: bool = (int(floorf(kx / k_step)) % 2 == 0)
			# Lower bright grass band right beneath asphalt!
			_world_back.draw_colored_polygon(PackedVector2Array([
				Vector2(kx, y0 + 28.0), Vector2(kx + k_step, y1 + 28.0),
				Vector2(kx + k_step, y1 + 42.0), Vector2(kx, y0 + 42.0),
			]), track.grass_top if alt else track.grass_top.darkened(0.09))
			# Classic alternating Red/White (or Amber/White) FIA kerb stripe along TOP road lip!
			_world_back.draw_colored_polygon(PackedVector2Array([
				Vector2(kx, y0 - 1.0), Vector2(kx + k_step, y1 - 1.0),
				Vector2(kx + k_step, y1 + 5.0), Vector2(kx, y0 + 5.0),
			]), track.kerb_a if alt else track.kerb_b)
			kx += k_step

		# Dashed white centerline inside asphalt!
		var d_step: float = 64.0
		var dx: float = floorf(x_min / d_step) * d_step
		while dx <= x_max:
			var y0: float = track.get_height_at(dx) + 14.0
			var y1: float = track.get_height_at(dx + 28.0) + 14.0
			_world_back.draw_line(Vector2(dx, y0), Vector2(dx + 28.0, y1), Color(0.92, 0.92, 0.88, 0.72), 2.0)
			dx += d_step

		# Crisp dark 8-bit outline along road lip!
		_world_back.draw_polyline(top_pts, Color(0.08, 0.08, 0.12, 0.95), 2.0, false)

	# 8. Speed Boost Strips (bright retro arcade yellow/orange scrolling arrows!).
	for pad in track.boost_pads:
		var sx: float = float(pad["x_start"])
		var ex: float = float(pad["x_end"])
		if ex < x_min or sx > x_max:
			continue
		var pad_pts := PackedVector2Array()
		var qx: float = sx
		while qx <= ex:
			pad_pts.append(Vector2(qx, track.get_height_at(qx) + 2.0))
			qx += 16.0
		pad_pts.append(Vector2(ex, track.get_height_at(ex) + 2.0))
		_world_back.draw_polyline(pad_pts, Color(0.10, 0.08, 0.12), 10.0, false)
		_world_back.draw_polyline(pad_pts, Color(1.0, 0.78, 0.12), 6.0, false)
		for k in range(4):
			var phase: float = fposmod(_time * 4.5 - float(k) * 0.25, 1.0)
			var bx: float = lerpf(sx + 8.0, ex - 8.0, phase)
			var by: float = track.get_height_at(bx) - 10.0
			_world_back.draw_polyline(PackedVector2Array([
				Vector2(bx - 5.0, by - 5.0),
				Vector2(bx + 4.0, by),
				Vector2(bx - 5.0, by + 5.0),
			]), Color(1.0, 0.92, 0.22), 2.4)

	# 9. Brief golden dust/spark flash on road landing.
	for fl in _road_flashes:
		var fx: float = float(fl["x"])
		var life: float = float(fl["life"])
		var fc: Color = fl["color"]
		var spread: float = (1.0 - life) * 52.0 + 18.0
		_world_back.draw_rect(Rect2(fx - spread, track.get_height_at(fx) - 3.0, spread * 2.0, 6.0), Color(fc.r, fc.g, fc.b, life * 0.85), true)

	# 10. Back pillars of Start / Sector / Finish checkered gantries.
	for arch in track.arches:
		var ax: float = float(arch["x"])
		if ax < x_min - 80.0 or ax > x_max + 80.0:
			continue
		var ay: float = track.get_height_at(ax)
		_world_back.draw_rect(Rect2(ax - 7.0, ay - 146.0, 8.0, 148.0), Color(0.18, 0.20, 0.26), true)
		_world_back.draw_rect(Rect2(ax - 5.0, ay - 144.0, 4.0, 144.0), Color(0.76, 0.78, 0.84), true)


func _draw_grandstand(gs: Dictionary, beat: float) -> void:
	var gx: float = float(gs["x"])
	var gw: float = float(gs["w"])
	var tiers: int = int(gs["tiers"])
	var gy_left: float = track.get_height_at(gx)
	var gy_right: float = track.get_height_at(gx + gw)
	var base_y: float = minf(gy_left, gy_right) + 12.0 # Sit flush cleanly into hill/ground!

	var top_deck_y: float = base_y - float(tiers * 18 + 26)
	# Steel support legs down below slope so grandstand never floats!
	_world_back.draw_rect(Rect2(gx + 4.0, base_y - 16.0, 8.0, 96.0), Color(0.24, 0.26, 0.34), true)
	_world_back.draw_rect(Rect2(gx + gw - 12.0, base_y - 16.0, 8.0, 96.0), Color(0.24, 0.26, 0.34), true)

	# Concrete stepped seating backdrop!
	var back_h: float = float(tiers * 18 + 18)
	_world_back.draw_rect(Rect2(gx, base_y - back_h, gw, back_h + 12.0), Color(0.12, 0.12, 0.16), true)
	_world_back.draw_rect(Rect2(gx + 2.0, base_y - back_h + 2.0, gw - 4.0, back_h + 8.0), Color(0.28, 0.30, 0.36), true)

	# Stepped seating tiers + horizontal railing.
	for t in range(tiers):
		var ty: float = base_y - 14.0 - float(t) * 18.0
		_world_back.draw_rect(Rect2(gx + 2.0, ty, gw - 4.0, 7.0), Color(0.46, 0.48, 0.54), true)
		_world_back.draw_rect(Rect2(gx + 2.0, ty + 7.0, gw - 4.0, 3.0), Color(0.20, 0.22, 0.28), true)

	# ANIMATED CHEERING 8-BIT SPECTATORS + WAVING RACING FLAGS!
	var specs: Array = gs["spectators"]
	for sp in specs:
		var sx: float = gx + float(sp["lx"])
		var t: int = int(sp["tier"])
		var phase: float = float(sp["phase"])
		# Enthusiastic jumping crowd bouncing with the beat of Midnight Drift Groove!
		var hop: float = roundf(maxf(0.0, sin(_time * 7.2 + phase)) * (2.6 + beat * 2.5))
		var base_sp_y: float = base_y - 14.0 - float(t) * 18.0 - hop
		var shirt: Color = sp["shirt"]
		var skin: Color = sp["skin"]

		# Dark outline body silhouette + shirt torso + head!
		_world_back.draw_rect(Rect2(sx - 1.0, base_sp_y - 12.0, 7.0, 12.0), Color(0.08, 0.06, 0.10), true)
		_world_back.draw_rect(Rect2(sx, base_sp_y - 7.0, 5.0, 6.0), shirt, true)
		_world_back.draw_rect(Rect2(sx + 1.0, base_sp_y - 11.0, 3.0, 4.0), skin, true)

		# Cheering waving arm OR waving flag!
		if bool(sp["has_flag"]):
			var sway: float = roundf(sin(_time * 9.5 + phase) * 3.0)
			var pole_top := Vector2(sx + 5.0 + sway, base_sp_y - 21.0)
			_world_back.draw_line(Vector2(sx + 4.0, base_sp_y - 6.0), pole_top, Color(0.84, 0.84, 0.88), 1.0)
			if bool(sp["checkered"]):
				_world_back.draw_rect(Rect2(pole_top.x, pole_top.y, 4.0, 3.0), Color(0.98, 0.98, 0.98), true)
				_world_back.draw_rect(Rect2(pole_top.x + 4.0, pole_top.y, 4.0, 3.0), Color(0.10, 0.10, 0.12), true)
				_world_back.draw_rect(Rect2(pole_top.x, pole_top.y + 3.0, 4.0, 3.0), Color(0.10, 0.10, 0.12), true)
				_world_back.draw_rect(Rect2(pole_top.x + 4.0, pole_top.y + 3.0, 4.0, 3.0), Color(0.98, 0.98, 0.98), true)
			else:
				_world_back.draw_rect(Rect2(pole_top.x, pole_top.y, 8.0, 6.0), sp["flag_col"], true)
		elif int(_time * 4.0 + phase) % 2 == 0:
			# Raised cheering hands!
			_world_back.draw_rect(Rect2(sx - 1.0, base_sp_y - 10.0, 1.5, 4.0), skin, true)
			_world_back.draw_rect(Rect2(sx + 4.5, base_sp_y - 10.0, 1.5, 4.0), skin, true)

	# Front concrete barrier strip with checkered Grand Prix bunting!
	_world_back.draw_rect(Rect2(gx, base_y - 6.0, gw, 8.0), Color(0.90, 0.90, 0.88), true)
	var bx: float = gx + 4.0
	var bi: int = 0
	while bx < gx + gw - 10.0:
		_world_back.draw_rect(Rect2(bx, base_y - 5.0, 10.0, 6.0), track.kerb_a if bi % 2 == 0 else Color(0.14, 0.16, 0.22), true)
		bx += 12.0
		bi += 1

	# Awning canopy roof & red/white striped racing trim!
	_world_back.draw_rect(Rect2(gx - 6.0, top_deck_y, gw + 12.0, 12.0), Color(0.10, 0.08, 0.12), true)
	_world_back.draw_rect(Rect2(gx - 4.0, top_deck_y + 2.0, gw + 8.0, 8.0), Color(0.94, 0.94, 0.92), true)
	var sx_s: float = gx - 4.0
	var si: int = 0
	while sx_s < gx + gw:
		if si % 2 == 0:
			_world_back.draw_rect(Rect2(sx_s, top_deck_y + 2.0, minf(16.0, gx + gw + 4.0 - sx_s), 5.0), track.kerb_a, true)
		sx_s += 16.0
		si += 1
	# Support canopy columns.
	_world_back.draw_rect(Rect2(gx + 6.0, top_deck_y + 10.0, 4.0, base_y - top_deck_y - 10.0), Color(0.76, 0.78, 0.84), true)
	_world_back.draw_rect(Rect2(gx + gw - 10.0, top_deck_y + 10.0, 4.0, base_y - top_deck_y - 10.0), Color(0.76, 0.78, 0.84), true)


func _draw_pixel_tree(tx: float, gy: float, h: float, kind: String) -> void:
	match kind:
		"coast":
			# Swaying sunset palm tree!
			var sway: float = sin(_time * 2.2 + tx * 0.05) * 3.0
			var top := Vector2(tx + sway + 6.0, gy - h)
			_world_back.draw_line(Vector2(tx, gy + 2.0), top, Color(0.38, 0.24, 0.14), 5.0)
			for ang_deg in [-160, -125, -45, -10, 20]:
				var dir: Vector2 = Vector2.from_angle(deg_to_rad(float(ang_deg)))
				_world_back.draw_line(top, top + dir * 22.0, Color(0.14, 0.42, 0.20), 4.0)
				_world_back.draw_line(top, top + dir * 20.0 + Vector2(0, -1.5), Color(0.24, 0.62, 0.28), 2.0)
		"alpine":
			# Chunky tiered pixel pine tree!
			_world_back.draw_rect(Rect2(tx - 3.0, gy - 12.0, 6.0, 14.0), Color(0.36, 0.22, 0.12), true)
			for tier in range(3):
				var tw: float = 20.0 - float(tier) * 5.0
				var ty: float = gy - 12.0 - float(tier) * 12.0
				_world_back.draw_colored_polygon(PackedVector2Array([
					Vector2(tx, ty - 18.0), Vector2(tx - tw, ty), Vector2(tx + tw, ty),
				]), Color(0.10, 0.34, 0.22) if tier == 0 else Color(0.16, 0.46, 0.28))
		_:
			# Tall Tuscan Grand Prix cypress tree!
			_world_back.draw_rect(Rect2(tx - 2.0, gy - 10.0, 4.0, 12.0), Color(0.36, 0.22, 0.12), true)
			_world_back.draw_rect(Rect2(tx - 7.0, gy - h + 8.0, 14.0, h - 16.0), Color(0.12, 0.38, 0.18), true)
			_world_back.draw_rect(Rect2(tx - 5.0, gy - h, 10.0, h - 12.0), Color(0.18, 0.50, 0.22), true)
			_world_back.draw_rect(Rect2(tx - 3.0, gy - h + 4.0, 4.0, h - 22.0), Color(0.28, 0.66, 0.28), true)


func _draw_arches_front() -> void:
	if track == null:
		return
	var cam_x: float = target_camera.global_position.x if target_camera else 320.0
	var font: Font = ThemeDB.fallback_font
	for arch in track.arches:
		var ax: float = float(arch["x"])
		if absf(ax - cam_x) > 900.0:
			continue
		var ay: float = track.get_height_at(ax)
		var kind: String = str(arch["kind"])
		var label: String = str(arch["label"])

		var beam_y: float = ay - 138.0
		# Classic checkered Start/Finish vertical ribbon!
		if kind == "finish" or kind == "start":
			for r in range(11):
				var cy: float = ay - float(r + 1) * 12.0
				var light_c := Color(0.96, 0.96, 0.94, 0.85) if (r % 2 == 0) else Color(0.10, 0.10, 0.12, 0.82)
				_world_front.draw_rect(Rect2(ax - 3.0, cy, 6.0, 12.0), light_c, true)

		# Overhead gantry header box!
		var hdr_c: Color = track.kerb_a if kind == "start" else (Color(0.14, 0.14, 0.18) if kind == "finish" else Color(0.18, 0.42, 0.78))
		_world_front.draw_rect(Rect2(ax - 28.0, beam_y - 16.0, 56.0, 26.0), Color(0.08, 0.08, 0.12), true)
		_world_front.draw_rect(Rect2(ax - 26.0, beam_y - 14.0, 52.0, 22.0), hdr_c, true)

		if kind == "start":
			# Classic 3-pod F1 starting gantry lights!
			for k in range(3):
				var lx: float = ax - 14.0 + float(k) * 14.0
				var lc := Color(0.20, 0.20, 0.24)
				if _countdown_stage == 4:
					lc = Color(0.20, 0.92, 0.34)
				elif _countdown_stage >= k + 1 and _countdown_stage <= 3:
					lc = Color(1.0, 0.18, 0.18)
				_world_front.draw_circle(Vector2(lx, beam_y - 3.0), 4.0, lc)
		else:
			var sz: Vector2 = font.get_string_size(label, HORIZONTAL_ALIGNMENT_CENTER, -1, 10)
			_world_front.draw_string(font, Vector2(roundf(ax - sz.x * 0.5), roundf(beam_y + 1.0)), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.98, 0.98, 0.94))
