class_name TrackData
extends RefCounted
## Smooth continuous side-scrolling elevation highway builder with fast O(1)
## height/slope queries, boost strips, jump kickers, checkpoints, streetlamps,
## overhead arches, and parallax skyline silhouettes.

const SAMPLE_STEP: float = 40.0

var id: String = ""
var track_name: String = ""
var subtitle: String = ""
var difficulty: int = 1
var length: float = 24000.0
var start_x: float = 520.0
var finish_x: float = 23500.0
var primary_color: Color = Color(0.0, 0.96, 1.0, 1.0)
var secondary_color: Color = Color(1.0, 0.16, 0.62, 1.0)
var accent_color: Color = Color(1.0, 0.72, 0.08, 1.0)
var sky_top: Color = Color(0.006, 0.008, 0.028, 1.0)
var sky_mid: Color = Color(0.022, 0.010, 0.062, 1.0)
var horizon_color: Color = Color(0.28, 0.04, 0.24, 1.0)
var sun_top: Color = Color(1.0, 0.70, 0.15, 1.0)
var sun_bottom: Color = Color(1.0, 0.10, 0.56, 1.0)
var target_gold_time: float = 28.0

var heights: PackedFloat32Array = PackedFloat32Array()
var sample_count: int = 0
var min_y: float = -300.0
var max_y: float = 300.0

var boost_pads: Array[Dictionary] = [] # {x_start, x_end}
var jump_zones: Array[Dictionary] = [] # {x, y, slope}
var arches: Array[Dictionary] = []     # {x, kind: "start"|"checkpoint"|"finish", label}
var street_lamps: Array[float] = []
var far_peaks: PackedVector2Array = PackedVector2Array()
var far_city: Array[Dictionary] = []
var mid_city: Array[Dictionary] = []


static func build_from_def(def: Dictionary) -> TrackData:
	var t := TrackData.new()
	t.id = str(def["id"])
	t.track_name = str(def["name"])
	t.subtitle = str(def["subtitle"])
	t.difficulty = int(def["difficulty"])
	t.length = float(def["length"])
	t.start_x = 560.0
	t.finish_x = t.length
	t.primary_color = def["primary_color"]
	t.secondary_color = def["secondary_color"]
	t.accent_color = def["accent_color"]
	t.sky_top = def["sky_top"]
	t.sky_mid = def["sky_mid"]
	t.horizon_color = def["horizon_color"]
	t.sun_top = def["sun_top"]
	t.sun_bottom = def["sun_bottom"]
	t.target_gold_time = float(def["target_gold_time"])

	var preset: String = str(def["profile_preset"])
	t._generate_profile(preset)
	t._build_features(preset)
	t._build_parallax()
	return t


func _generate_profile(preset: String) -> void:
	var total_len: float = finish_x + 2800.0 # generous finish run-off zone!
	sample_count = int(ceil(total_len / SAMPLE_STEP)) + 1
	heights.resize(sample_count)

	# Build sculpted elevation keyframes per preset for fun rollers, launch ramps & fast downhills.
	var kf: Array[Vector2] = []
	match preset:
		"ridge":
			kf = [
				Vector2(0.0, 0.0),
				Vector2(1400.0, 0.0),
				Vector2(2600.0, -90.0),
				Vector2(3500.0, -210.0),
				Vector2(4300.0, 110.0),   # big exhilarating downhill drop!
				Vector2(5400.0, 150.0),
				Vector2(6300.0, -140.0),  # launch kicker!
				Vector2(7050.0, 90.0),    # landing slope
				Vector2(8200.0, 120.0),
				Vector2(9200.0, -80.0),
				Vector2(10100.0, 90.0),
				Vector2(11100.0, -120.0),
				Vector2(12000.0, -250.0), # high skyline crest
				Vector2(13000.0, 180.0),  # massive speed dive!
				Vector2(14100.0, 160.0),
				Vector2(14900.0, -160.0), # launch ramp
				Vector2(15800.0, 120.0),
				Vector2(16900.0, 20.0),
				Vector2(17900.0, -190.0),
				Vector2(18900.0, 100.0),
				Vector2(19900.0, -120.0),
				Vector2(20900.0, 140.0),
				Vector2(22100.0, 30.0),
				Vector2(23500.0, 0.0),
				Vector2(26500.0, 0.0),
			]
		"canyon":
			kf = [
				Vector2(0.0, 0.0),
				Vector2(1300.0, 0.0),
				Vector2(2150.0, -180.0),
				Vector2(2900.0, 220.0),
				Vector2(3800.0, -140.0),
				Vector2(4550.0, 260.0),
				Vector2(5600.0, 190.0),
				Vector2(6500.0, -240.0),  # huge double-flip kicker!
				Vector2(7550.0, 190.0),
				Vector2(8600.0, -120.0),
				Vector2(9350.0, 140.0),
				Vector2(10150.0, -160.0), # rhythm whoops!
				Vector2(11000.0, 180.0),
				Vector2(12100.0, -260.0),
				Vector2(13150.0, 240.0),
				Vector2(14300.0, 40.0),
				Vector2(15200.0, -250.0),
				Vector2(16250.0, 220.0),
				Vector2(17400.0, -140.0),
				Vector2(18200.0, 190.0),
				Vector2(19200.0, -220.0),
				Vector2(20200.0, 260.0),
				Vector2(21400.0, -150.0),
				Vector2(22600.0, 160.0),
				Vector2(23600.0, -240.0),
				Vector2(24800.0, 120.0),
				Vector2(26500.0, 0.0),
				Vector2(29500.0, 0.0),
			]
		_:
			# "skyline" — massive high-speed jumps & steep orbital dives!
			kf = [
				Vector2(0.0, 0.0),
				Vector2(1300.0, 0.0),
				Vector2(2300.0, -210.0),
				Vector2(3400.0, 250.0),
				Vector2(4500.0, -280.0),
				Vector2(5700.0, 240.0),
				Vector2(6900.0, -160.0),
				Vector2(7800.0, 140.0),
				Vector2(8800.0, -320.0),  # stratospheric drop!
				Vector2(10100.0, 310.0),
				Vector2(11300.0, 180.0),
				Vector2(12250.0, -240.0),
				Vector2(13350.0, 180.0),
				Vector2(14600.0, -280.0),
				Vector2(15800.0, 260.0),
				Vector2(17000.0, -140.0),
				Vector2(17900.0, 120.0),
				Vector2(18800.0, -240.0),
				Vector2(19800.0, 290.0),
				Vector2(21100.0, -260.0),
				Vector2(22400.0, 220.0),
				Vector2(23700.0, -200.0),
				Vector2(24900.0, 280.0),
				Vector2(26200.0, -220.0),
				Vector2(27600.0, 80.0),
				Vector2(29500.0, 0.0),
				Vector2(32500.0, 0.0),
			]

	# Smooth cosine/Catmull-Rom interpolation across keyframes + subtle micro-flow ripple.
	var k_idx: int = 0
	min_y = INF
	max_y = -INF
	for i in range(sample_count):
		var x: float = float(i) * SAMPLE_STEP
		while k_idx < kf.size() - 2 and kf[k_idx + 1].x < x:
			k_idx += 1
		var p1: Vector2 = kf[k_idx]
		var p2: Vector2 = kf[k_idx + 1]
		var p0: Vector2 = kf[maxi(0, k_idx - 1)]
		var p3: Vector2 = kf[mini(kf.size() - 1, k_idx + 2)]
		var span: float = maxf(p2.x - p1.x, 1.0)
		var u: float = clampf((x - p1.x) / span, 0.0, 1.0)
		var u2: float = u * u
		var u3: float = u2 * u
		var y: float = 0.5 * (
			(2.0 * p1.y)
			+ (-p0.y + p2.y) * u
			+ (2.0 * p0.y - 5.0 * p1.y + 4.0 * p2.y - p3.y) * u2
			+ (-p0.y + 3.0 * p1.y - 3.0 * p2.y + p3.y) * u3
		)
		# Keep launch straight & finish flat.
		if x < 1100.0 or x > finish_x - 700.0:
			var flat_blend: float = clampf((x - 700.0) / 400.0, 0.0, 1.0) if x < 1100.0 else clampf((finish_x - 700.0 - x) / 600.0, 0.0, 1.0)
			if x > finish_x - 700.0:
				flat_blend = clampf((finish_x - 100.0 - x) / 600.0, 0.0, 1.0)
			y *= flat_blend
		heights[i] = y
		min_y = minf(min_y, y)
		max_y = maxf(max_y, y)


func _build_features(preset: String) -> void:
	boost_pads.clear()
	jump_zones.clear()
	arches.clear()
	street_lamps.clear()

	# Place crisp glowing neon boost strips at exciting spots (valley exits & straightaways).
	var pad_fracs: Array = [0.06, 0.19, 0.34, 0.49, 0.63, 0.77, 0.89]
	if preset == "skyline":
		pad_fracs = [0.05, 0.14, 0.25, 0.36, 0.47, 0.57, 0.68, 0.78, 0.88, 0.94]
	elif preset == "canyon":
		pad_fracs = [0.06, 0.17, 0.28, 0.40, 0.52, 0.64, 0.76, 0.86, 0.93]
	for frac in pad_fracs:
		var sx: float = lerpf(start_x + 400.0, finish_x - 900.0, float(frac))
		boost_pads.append({"x_start": sx, "x_end": sx + 280.0})

	# Automatically detect crests / launch lips for glowing neon jump chevron markers!
	var x: float = 1600.0
	while x < finish_x - 900.0:
		var s_prev: float = get_slope_at(x - 120.0)
		var s_next: float = get_slope_at(x + 120.0)
		# Negative slope = going UP (since Godot Y is down!). Crest switches from up (-) to down (+).
		if s_prev < -0.18 and s_next > 0.05:
			jump_zones.append({"x": x, "y": get_height_at(x), "slope": s_prev})
			x += 900.0
		else:
			x += 120.0

	# Overhead arches: Start, Sector 1/3, Sector 2/3, Finish!
	arches.append({"x": start_x, "kind": "start", "label": "START"})
	arches.append({"x": lerpf(start_x, finish_x, 0.333), "kind": "checkpoint", "label": "SECTOR 2"})
	arches.append({"x": lerpf(start_x, finish_x, 0.666), "kind": "checkpoint", "label": "SECTOR 3"})
	arches.append({"x": finish_x, "kind": "finish", "label": "FINISH"})

	var lx: float = 200.0
	while lx < finish_x + 2000.0:
		street_lamps.append(lx)
		lx += 520.0


func _build_parallax() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = id.hash()

	# Far jagged cyber-mountain skyline (wraps cleanly over 2400px).
	far_peaks.clear()
	var px: float = -200.0
	var base_y: float = 520.0
	far_peaks.append(Vector2(px, 900.0))
	while px <= 2600.0:
		var py: float = rng.randf_range(260.0, 440.0)
		far_peaks.append(Vector2(px, py))
		px += rng.randf_range(110.0, 220.0)
	far_peaks.append(Vector2(2600.0, 900.0))

	# Far megacity skyline (tiles every 2200 px).
	far_city.clear()
	var cx: float = 0.0
	while cx < 2200.0:
		var bw: float = rng.randf_range(58.0, 128.0)
		var bh: float = rng.randf_range(140.0, 390.0)
		var nc: Color = primary_color if rng.randf() < 0.55 else secondary_color
		far_city.append({
			"x": cx,
			"w": bw,
			"h": bh,
			"neon": nc,
			"seed": rng.randi(),
			"antenna": rng.randf() < 0.35,
			"spire": rng.randf() < 0.22,
		})
		cx += bw + rng.randf_range(6.0, 24.0)

	# Midground sleek towers + vertical beat-reactive equalizer columns (tiles every 2000 px).
	mid_city.clear()
	var mx: float = 0.0
	var eq_i: int = 0
	while mx < 2000.0:
		var mw: float = rng.randf_range(76.0, 152.0)
		var mh: float = rng.randf_range(120.0, 310.0)
		var mc: Color = secondary_color if rng.randf() < 0.5 else (primary_color if rng.randf() < 0.8 else accent_color)
		mid_city.append({
			"x": mx,
			"w": mw,
			"h": mh,
			"neon": mc,
			"seed": rng.randi(),
			"is_eq": (eq_i % 3 == 0),
			"band": eq_i % 16,
		})
		eq_i += 1
		mx += mw + rng.randf_range(18.0, 56.0)
	var _unused_base: float = base_y


func get_height_at(x: float) -> float:
	if sample_count == 0:
		return 0.0
	var fx: float = clampf(x / SAMPLE_STEP, 0.0, float(sample_count - 1))
	var i0: int = int(floor(fx))
	var i1: int = mini(i0 + 1, sample_count - 1)
	var frac: float = fx - float(i0)
	return lerpf(heights[i0], heights[i1], frac)


func get_slope_at(x: float) -> float:
	var eps: float = 16.0
	return (get_height_at(x + eps) - get_height_at(x - eps)) / (eps * 2.0)


func get_angle_at(x: float) -> float:
	return atan(get_slope_at(x))


func is_on_boost_pad(x: float) -> bool:
	for p in boost_pads:
		if x >= float(p["x_start"]) and x <= float(p["x_end"]):
			return true
	return false


func get_progress(x: float) -> float:
	return clampf((x - start_x) / maxf(finish_x - start_x, 1.0), 0.0, 1.0)
