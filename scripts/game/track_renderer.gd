class_name TrackRenderer
extends Node2D
## Side-scrolling synthwave neon highway renderer: multi-layer parallax sky,
## sliced retrowave moon/sun, jagged cyber-peaks, beat-reactive city equalizers,
## elevated viaduct road deck, glowing streetlamps, boost strips, jump chevrons,
## and overhead Start / Sector / Finish laser arches.

var track: TrackData
var target_camera: Camera2D

var _bg_layer: CanvasLayer
var _sky_rect: ColorRect
var _sky_mat: ShaderMaterial
var _parallax_draw: Control

var _world_back: Node2D
var _world_front: Node2D
var _time: float = 0.0
var _countdown_stage: int = 0
var _landing_flashes: Array[Dictionary] = [] # {x, life, color}


func _ready() -> void:
	_bg_layer = CanvasLayer.new()
	_bg_layer.name = "SkyParallaxLayer"
	_bg_layer.layer = -2
	add_child(_bg_layer)

	_sky_rect = ColorRect.new()
	_sky_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sky_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sky_mat = ShaderMaterial.new()
	_sky_mat.shader = load("res://shaders/sky_synthwave.gdshader")
	_sky_rect.material = _sky_mat
	_bg_layer.add_child(_sky_rect)

	_parallax_draw = Control.new()
	_parallax_draw.set_anchors_preset(Control.PRESET_FULL_RECT)
	_parallax_draw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_parallax_draw.draw.connect(_draw_parallax_city)
	_bg_layer.add_child(_parallax_draw)

	_world_back = Node2D.new()
	_world_back.z_index = -2
	_world_back.draw.connect(_draw_highway_world)
	add_child(_world_back)

	_world_front = Node2D.new()
	_world_front.z_index = 12
	_world_front.draw.connect(_draw_arches_front)
	add_child(_world_front)


func set_track(new_track: TrackData) -> void:
	track = new_track
	_landing_flashes.clear()
	_sky_mat.set_shader_parameter("sky_top", track.sky_top)
	_sky_mat.set_shader_parameter("sky_mid", track.sky_mid)
	_sky_mat.set_shader_parameter("horizon_color", track.horizon_color)
	_sky_mat.set_shader_parameter("sun_top", track.sun_top)
	_sky_mat.set_shader_parameter("sun_bottom", track.sun_bottom)
	_sky_mat.set_shader_parameter("primary_neon", track.primary_color)


func set_countdown_stage(stage: int) -> void:
	_countdown_stage = stage


func trigger_road_flash(world_x: float, color: Color) -> void:
	_landing_flashes.append({"x": world_x, "life": 1.0, "color": color})
	if _landing_flashes.size() > 16:
		_landing_flashes.pop_front()


func _hdr(c: Color, mult: float, alpha: float = 1.0) -> Color:
	return Color(c.r * mult, c.g * mult, c.b * mult, alpha)


func _process(delta: float) -> void:
	if track == null:
		return
	_time += delta
	var cam_x: float = target_camera.global_position.x if target_camera else 0.0
	_sky_mat.set_shader_parameter("time_sec", _time)
	_sky_mat.set_shader_parameter("beat_energy", AudioManager.bass_energy)
	_sky_mat.set_shader_parameter("beat_pulse", AudioManager.beat_pulse)
	_sky_mat.set_shader_parameter("scroll_x", cam_x)

	var i: int = _landing_flashes.size() - 1
	while i >= 0:
		_landing_flashes[i]["life"] = float(_landing_flashes[i]["life"]) - delta * 2.8
		if float(_landing_flashes[i]["life"]) <= 0.0:
			_landing_flashes.remove_at(i)
		i -= 1

	_parallax_draw.queue_redraw()
	_world_back.queue_redraw()
	_world_front.queue_redraw()


func _draw_parallax_city() -> void:
	if track == null:
		return
	var vw: float = _parallax_draw.size.x
	var vh: float = _parallax_draw.size.y
	if vw < 10.0 or vh < 10.0:
		return
	var cam_x: float = target_camera.global_position.x if target_camera else 0.0
	var bass: float = AudioManager.bass_energy
	var beat: float = AudioManager.beat_pulse
	var bars: PackedFloat32Array = AudioManager.spectrum_bars
	var horizon_y: float = vh * 0.78

	# 1. Far jagged cyber-mountains with thin neon ridge-line.
	var m_tile: float = 2400.0
	var m_off: float = fposmod(cam_x * 0.055, m_tile)
	for rep in range(-1, 2):
		var shift: float = float(rep) * m_tile - m_off
		if shift > vw + 200.0 or shift + m_tile < -200.0:
			continue
		var pts := PackedVector2Array()
		var ridge := PackedVector2Array()
		for k in range(track.far_peaks.size()):
			var p: Vector2 = track.far_peaks[k]
			var sp := Vector2(p.x + shift, lerpf(p.y, vh, 0.25) if p.y > 700.0 else p.y * (vh / 720.0) + vh * 0.14)
			pts.append(sp)
			if k > 0 and k < track.far_peaks.size() - 1:
				ridge.append(sp)
		_parallax_draw.draw_colored_polygon(pts, Color(0.015, 0.012, 0.042, 0.96))
		if ridge.size() >= 2:
			_parallax_draw.draw_polyline(ridge, Color(track.secondary_color.r * 0.7, track.secondary_color.g * 0.5, track.secondary_color.b * 0.85, 0.35 + bass * 0.2), 1.8)

	# 2. Far megacity skyline (0.12x parallax).
	var fc_tile: float = 2200.0
	var fc_off: float = fposmod(cam_x * 0.12, fc_tile)
	for rep in range(-1, 2):
		var shift: float = float(rep) * fc_tile - fc_off
		for b in track.far_city:
			var bx: float = float(b["x"]) + shift
			var bw: float = float(b["w"])
			if bx + bw < -40.0 or bx > vw + 40.0:
				continue
			var bh: float = float(b["h"]) * (vh / 720.0)
			var by: float = horizon_y - bh + 28.0
			var nc: Color = b["neon"]
			_parallax_draw.draw_rect(Rect2(bx, by, bw, vh - by + 20.0), Color(0.014, 0.016, 0.042, 0.96), true)
			# Crisp rim lighting on rooftop.
			_parallax_draw.draw_line(Vector2(bx, by), Vector2(bx + bw, by), Color(nc.r, nc.g, nc.b, 0.42 + beat * 0.25), 1.8)
			if bool(b["antenna"]):
				var ax: float = bx + bw * 0.5
				_parallax_draw.draw_line(Vector2(ax, by), Vector2(ax, by - 36.0), Color(0.35, 0.42, 0.65, 0.6), 1.5)
				var blink: float = 0.4 + 0.6 * sin(_time * 4.0 + float(int(b["seed"]) & 63))
				_parallax_draw.draw_circle(Vector2(ax, by - 37.0), 2.8, Color(1.0, 0.2, 0.45, blink))
			# Subtle distant window lights.
			var bseed: int = int(b["seed"])
			var cols: int = maxi(2, int(bw / 16.0))
			var rows: int = maxi(3, int(bh / 22.0))
			for rx in range(cols):
				for ry in range(rows):
					var hsh: int = ((bseed ^ (rx * 73856093)) ^ (ry * 19349663)) & 255
					if hsh < 46:
						var wx: float = bx + 7.0 + float(rx) * ((bw - 14.0) / float(cols))
						var wy: float = by + 12.0 + float(ry) * 20.0
						if wy < horizon_y + 10.0:
							_parallax_draw.draw_rect(Rect2(wx, wy, 5.0, 3.0), Color(nc.r, nc.g, nc.b, 0.28 + bass * 0.14), true)

	# 3. Midground city towers + BEAT-REACTIVE EQUALIZER COLUMNS (0.28x parallax)!
	var mc_tile: float = 2000.0
	var mc_off: float = fposmod(cam_x * 0.28, mc_tile)
	for rep in range(-1, 2):
		var shift: float = float(rep) * mc_tile - mc_off
		for b in track.mid_city:
			var bx: float = float(b["x"]) + shift
			var bw: float = float(b["w"])
			if bx + bw < -60.0 or bx > vw + 60.0:
				continue
			var bh: float = float(b["h"]) * (vh / 720.0)
			var base_y: float = vh * 0.90
			var by: float = base_y - bh
			var mc: Color = b["neon"]
			_parallax_draw.draw_rect(Rect2(bx, by, bw, vh - by + 20.0), Color(0.010, 0.012, 0.030, 0.98), true)
			_parallax_draw.draw_line(Vector2(bx, by), Vector2(bx, base_y), Color(mc.r, mc.g, mc.b, 0.24 + beat * 0.2), 1.6)
			_parallax_draw.draw_line(Vector2(bx, by), Vector2(bx + bw, by), Color(mc.r, mc.g, mc.b, 0.55 + beat * 0.3), 2.2)

			if bool(b["is_eq"]):
				# Giant vertical cyber equalizer bar pulsing directly to Midnight Drift Groove!
				var band: int = int(b["band"]) % bars.size()
				var energy: float = bars[band]
				var seg_count: int = 10
				var lit: int = int(ceil(energy * float(seg_count)))
				var eq_w: float = bw * 0.42
				var eq_x: float = bx + (bw - eq_w) * 0.5
				for s in range(seg_count):
					var sy: float = base_y - 26.0 - float(s) * 18.0
					if sy < by + 14.0:
						break
					var lit_c: Color = mc.lerp(track.accent_color, float(s) / float(seg_count))
					var alpha: float = 0.72 if s < lit else 0.07
					_parallax_draw.draw_rect(Rect2(eq_x, sy, eq_w, 10.0), Color(lit_c.r, lit_c.g, lit_c.b, alpha), true)
			else:
				var mseed: int = int(b["seed"])
				var cols: int = maxi(2, int(bw / 22.0))
				var rows: int = maxi(3, int(bh / 26.0))
				for rx in range(cols):
					for ry in range(rows):
						var hsh: int = ((mseed ^ (rx * 83492791)) ^ (ry * 2971215073)) & 255
						if hsh < 38:
							var wx: float = bx + 10.0 + float(rx) * ((bw - 20.0) / float(cols))
							var wy: float = by + 18.0 + float(ry) * 24.0
							var wc: Color = mc if hsh < 24 else Color(0.55, 0.85, 1.0)
							_parallax_draw.draw_rect(Rect2(wx, wy, 9.0, 4.0), Color(wc.r, wc.g, wc.b, 0.34 + bass * 0.16), true)

	# 4. Low atmospheric neon canyon mist beneath the elevated viaduct.
	var mist_col := Color(track.horizon_color.r * 0.85, track.horizon_color.g * 0.75, track.horizon_color.b * 1.15, 0.24 + bass * 0.08)
	_parallax_draw.draw_polygon(
		PackedVector2Array([Vector2(0.0, vh * 0.68), Vector2(vw, vh * 0.68), Vector2(vw, vh), Vector2(0.0, vh)]),
		PackedColorArray([Color(mist_col.r, mist_col.g, mist_col.b, 0.0), Color(mist_col.r, mist_col.g, mist_col.b, 0.0), mist_col, mist_col])
	)


func _draw_highway_world() -> void:
	if track == null:
		return
	var cam_x: float = target_camera.global_position.x if target_camera else 640.0
	var cam_zoom_x: float = target_camera.zoom.x if target_camera else 1.0
	var half_span: float = (1280.0 / maxf(cam_zoom_x, 0.35)) * 0.78 + 380.0
	var x_min: float = maxf(0.0, cam_x - half_span)
	var x_max: float = minf(track.finish_x + 2600.0, cam_x + half_span)
	var step: float = 36.0
	var bass: float = AudioManager.bass_energy
	var beat: float = AudioManager.beat_pulse

	# 1. Arching cyber streetlamps behind the road deck!
	for lx in track.street_lamps:
		if lx < x_min - 120.0 or lx > x_max + 120.0:
			continue
		var gy: float = track.get_height_at(lx)
		var lc: Color = track.primary_color if (int(lx / 520.0) % 2 == 0) else track.secondary_color
		# Lamp pole & curved arm
		_world_back.draw_line(Vector2(lx, gy + 2.0), Vector2(lx, gy - 150.0), Color(0.07, 0.09, 0.18, 0.95), 5.0)
		_world_back.draw_line(Vector2(lx, gy - 150.0), Vector2(lx + 42.0, gy - 158.0), Color(0.09, 0.12, 0.22, 0.95), 4.0)
		# Soft downward volumetric light cone onto the wet asphalt!
		var cone := PackedVector2Array([
			Vector2(lx + 38.0, gy - 155.0),
			Vector2(lx - 55.0, gy + 4.0),
			Vector2(lx + 135.0, gy + 4.0),
		])
		var top_c := _hdr(lc, 0.95, 0.16 + bass * 0.05)
		var bot_c := _hdr(lc, 0.75, 0.0)
		_world_back.draw_polygon(cone, PackedColorArray([top_c, bot_c, bot_c]))
		_world_back.draw_circle(Vector2(lx + 40.0, gy - 157.0), 6.0, _hdr(lc, 2.2, 0.98))

	# 2. Jump crest holographic launch chevrons!
	for jz in track.jump_zones:
		var jx: float = float(jz["x"])
		if jx < x_min - 200.0 or jx > x_max + 200.0:
			continue
		for k in range(3):
			var phase: float = fposmod(_time * 2.8 - float(k) * 0.3, 1.0)
			var cx: float = jx - 160.0 + phase * 180.0
			var cy: float = track.get_height_at(cx) - 42.0 - phase * 26.0
			var alpha: float = sin(phase * PI)
			var cc: Color = _hdr(track.accent_color, 1.9, alpha * 0.85)
			_world_back.draw_polyline(PackedVector2Array([
				Vector2(cx - 12.0, cy - 16.0),
				Vector2(cx + 10.0, cy),
				Vector2(cx - 12.0, cy + 16.0),
			]), cc, 3.8)

	# 3. Structural viaduct piers plunging into the abyss underneath the highway.
	var p_start: float = floorf(x_min / 360.0) * 360.0
	var px: float = p_start
	while px <= x_max:
		var py: float = track.get_height_at(px)
		var bot_y: float = py + 1100.0
		_world_back.draw_rect(Rect2(px - 18.0, py + 24.0, 36.0, bot_y - py), Color(0.014, 0.018, 0.042, 0.98), true)
		_world_back.draw_line(Vector2(px - 18.0, py + 28.0), Vector2(px - 18.0, bot_y), _hdr(track.primary_color, 0.75, 0.16), 2.0)
		_world_back.draw_line(Vector2(px + 18.0, py + 28.0), Vector2(px + 18.0, bot_y), _hdr(track.secondary_color, 0.75, 0.14), 2.0)
		px += 360.0

	# 4. Sculpted elevated highway road deck ribbon!
	var top_pts := PackedVector2Array()
	var mid_pts := PackedVector2Array()
	var bot_pts := PackedVector2Array()
	var rx: float = x_min
	while rx <= x_max + step:
		var clamped_x: float = minf(rx, track.finish_x + 2600.0)
		var ry: float = track.get_height_at(clamped_x)
		top_pts.append(Vector2(clamped_x, ry))
		mid_pts.append(Vector2(clamped_x, ry + 34.0))
		bot_pts.append(Vector2(clamped_x, ry + 86.0))
		rx += step

	if top_pts.size() >= 2:
		# Deep under-deck truss fill.
		var deck_fill := PackedVector2Array()
		for p in top_pts:
			deck_fill.append(p)
		for k in range(bot_pts.size() - 1, -1, -1):
			deck_fill.append(bot_pts[k])
		_world_back.draw_colored_polygon(deck_fill, Color(0.018, 0.022, 0.052, 1.0))

		# Upper wet asphalt road surface band (34px thick!).
		var asphalt_fill := PackedVector2Array()
		for p in top_pts:
			asphalt_fill.append(p)
		for k in range(mid_pts.size() - 1, -1, -1):
			asphalt_fill.append(mid_pts[k])
		_world_back.draw_colored_polygon(asphalt_fill, Color(0.032, 0.042, 0.088, 1.0))

		# Diagonal neon structural truss girders underneath the deck!
		var truss_col: Color = _hdr(track.secondary_color, 1.15, 0.28 + bass * 0.22)
		for k in range(0, top_pts.size() - 1, 2):
			var a: Vector2 = mid_pts[k]
			var b: Vector2 = bot_pts[mini(k + 1, bot_pts.size() - 1)]
			var c: Vector2 = mid_pts[mini(k + 2, mid_pts.size() - 1)]
			_world_back.draw_line(a, b, truss_col, 2.2)
			_world_back.draw_line(b, c, truss_col, 2.2)

		# Moving asphalt lane dash stripes inside the deck surface.
		var dash_step: float = 120.0
		var d_x: float = floorf(x_min / dash_step) * dash_step
		while d_x <= x_max:
			var y0: float = track.get_height_at(d_x) + 17.0
			var y1: float = track.get_height_at(d_x + 48.0) + 17.0
			_world_back.draw_line(Vector2(d_x, y0), Vector2(d_x + 48.0, y1), Color(0.75, 0.90, 1.0, 0.22), 2.4)
			d_x += dash_step

		# Sub-rail glow under deck edge.
		_world_back.draw_polyline(bot_pts, _hdr(track.secondary_color, 1.35 + bass * 0.35, 0.72), 3.0, true)

		# Soft neon bloom halo under the top road driving surface!
		_world_back.draw_polyline(top_pts, _hdr(track.primary_color, 1.2 + bass * 0.35, 0.32), 14.0, true)
		# Crisp blazing HDR highway surface rail!
		_world_back.draw_polyline(top_pts, _hdr(track.primary_color, 1.75 + beat * 0.45, 1.0), 4.6, true)

		# Recessed mid separator stripe.
		_world_back.draw_polyline(mid_pts, _hdr(track.primary_color, 0.95, 0.38), 2.0, true)

	# 5. Embedded Animated Neon Boost Strips!
	for pad in track.boost_pads:
		var sx: float = float(pad["x_start"])
		var ex: float = float(pad["x_end"])
		if ex < x_min or sx > x_max:
			continue
		var pad_pts := PackedVector2Array()
		var qx: float = sx
		while qx <= ex:
			pad_pts.append(Vector2(qx, track.get_height_at(qx) + 1.0))
			qx += 28.0
		pad_pts.append(Vector2(ex, track.get_height_at(ex) + 1.0))
		_world_back.draw_polyline(pad_pts, _hdr(track.accent_color, 1.4, 0.42), 18.0, true)
		_world_back.draw_polyline(pad_pts, _hdr(Color(0.2, 1.0, 0.88), 2.05, 1.0), 7.5, true)
		# Animated speed chevrons above the boost strip!
		for k in range(4):
			var phase: float = fposmod(_time * 3.8 - float(k) * 0.25, 1.0)
			var bx: float = lerpf(sx + 16.0, ex - 16.0, phase)
			var by: float = track.get_height_at(bx) - 18.0
			var a: float = sin(phase * PI)
			_world_back.draw_polyline(PackedVector2Array([
				Vector2(bx - 10.0, by - 9.0),
				Vector2(bx + 8.0, by),
				Vector2(bx - 10.0, by + 9.0),
			]), _hdr(track.accent_color, 2.0, a), 3.2)

	# 6. Dynamic landing shockwave flashes on the neon rail!
	for fl in _landing_flashes:
		var fx: float = float(fl["x"])
		var life: float = float(fl["life"])
		var fc: Color = fl["color"]
		var spread: float = (1.0 - life) * 140.0 + 45.0
		var fp := PackedVector2Array()
		var tx: float = fx - spread
		while tx <= fx + spread:
			fp.append(Vector2(tx, track.get_height_at(tx)))
			tx += 24.0
		if fp.size() >= 2:
			_world_back.draw_polyline(fp, _hdr(fc, 2.4, life * 0.9), 11.0 * life + 3.0, true)

	# 7. Back pillars of Start / Sector / Finish arches.
	for arch in track.arches:
		var ax: float = float(arch["x"])
		if ax < x_min - 120.0 or ax > x_max + 120.0:
			continue
		var ay: float = track.get_height_at(ax)
		var kind: String = str(arch["kind"])
		var ac: Color = track.primary_color if kind == "start" else (track.accent_color if kind == "finish" else track.secondary_color)
		_world_back.draw_line(Vector2(ax - 12.0, ay + 4.0), Vector2(ax - 12.0, ay - 270.0), Color(0.05, 0.06, 0.14, 0.96), 12.0)
		_world_back.draw_line(Vector2(ax - 12.0, ay + 4.0), Vector2(ax - 12.0, ay - 270.0), _hdr(ac, 1.5, 0.85), 3.0)


func _draw_arches_front() -> void:
	if track == null:
		return
	var cam_x: float = target_camera.global_position.x if target_camera else 640.0
	var font: Font = ThemeDB.fallback_font
	for arch in track.arches:
		var ax: float = float(arch["x"])
		if absf(ax - cam_x) > 1700.0:
			continue
		var ay: float = track.get_height_at(ax)
		var kind: String = str(arch["kind"])
		var label: String = str(arch["label"])
		var ac: Color = track.primary_color if kind == "start" else (track.accent_color if kind == "finish" else track.secondary_color)

		# Foreground gantry header beam & checkered finish strip.
		var beam_y: float = ay - 255.0
		_world_front.draw_rect(Rect2(ax - 22.0, beam_y - 24.0, 44.0, 48.0), Color(0.03, 0.04, 0.10, 0.96), true)
		_world_front.draw_rect(Rect2(ax - 22.0, beam_y - 24.0, 44.0, 48.0), _hdr(ac, 1.7, 0.95), false, 3.0)

		# Vertical laser curtain for Finish / Checkpoint!
		if kind == "finish":
			for r in range(10):
				var cy: float = ay - float(r + 1) * 23.0
				var light_c := Color(1.6, 1.6, 1.7, 0.52) if (r % 2 == 0) else Color(0.02, 0.02, 0.04, 0.35)
				_world_front.draw_rect(Rect2(ax - 6.0, cy, 12.0, 22.0), light_c, true)
		else:
			_world_front.draw_line(Vector2(ax, ay), Vector2(ax, beam_y + 24.0), _hdr(ac, 1.4, 0.22), 4.0)

		# Start Gate countdown lights!
		if kind == "start":
			for k in range(3):
				var ly: float = beam_y - 12.0 + float(k) * 14.0
				var lc := Color(0.14, 0.16, 0.24, 0.95)
				if _countdown_stage == 4:
					lc = Color(0.15, 2.3, 0.85, 1.0)
				elif _countdown_stage >= k + 1 and _countdown_stage <= 3:
					lc = Color(2.4, 0.22, 0.32, 1.0)
				_world_front.draw_circle(Vector2(ax, ly), 5.0, lc)

		# Clean glowing arch sign text above gantry.
		var sz: Vector2 = font.get_string_size(label, HORIZONTAL_ALIGNMENT_CENTER, -1, 16)
		_world_front.draw_string(font, Vector2(ax - sz.x * 0.5, beam_y - 34.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(minf(ac.r, 1.0), minf(ac.g, 1.0), minf(ac.b, 1.0), 0.96))
