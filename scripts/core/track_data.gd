class_name TrackData
extends RefCounted
## Side-scrolling 8-bit race course data scaled cleanly for 640x360 pixel art:
## smooth rolling elevation profiles, boost strips, jump crests, grandstands,
## cheering flag-waving spectator layouts, billboards, trees, and parallax hills.

const SAMPLE_STEP: float = 24.0

var id: String = ""
var track_name: String = ""
var subtitle: String = ""
var difficulty: int = 1
var theme: String = "grand_prix"
var length: float = 14800.0
var start_x: float = 340.0
var finish_x: float = 14800.0

var sky_top: Color
var sky_mid: Color
var sky_low: Color
var hill_far: Color
var hill_near: Color
var grass_top: Color
var kerb_a: Color
var kerb_b: Color
var asphalt: Color
var asphalt_dark: Color
var primary_color: Color

var heights: PackedFloat32Array = PackedFloat32Array()
var sample_count: int = 0
var min_y: float = -160.0
var max_y: float = 160.0

var boost_pads: Array[Dictionary] = []
var jump_zones: Array[Dictionary] = []
var arches: Array[Dictionary] = []
var grandstands: Array[Dictionary] = [] # {x, w, tiers, spectators: [...]}
var billboards: Array[Dictionary] = []  # {x, text, bg, fg}
var trees: Array[Dictionary] = []       # {x, h, kind}
var flags: Array[Dictionary] = []       # {x, col}
var tire_stacks: Array[float] = []
var clouds: Array[Dictionary] = []
var far_peaks: PackedVector2Array = PackedVector2Array()


static func build_from_def(def: Dictionary) -> TrackData:
	var t := TrackData.new()
	t.id = str(def["id"])
	t.track_name = str(def["name"])
	t.subtitle = str(def["subtitle"])
	t.difficulty = int(def["difficulty"])
	t.theme = str(def["theme"])
	t.length = float(def["length"])
	t.start_x = 360.0
	t.finish_x = t.length

	t.sky_top = def["sky_top"]
	t.sky_mid = def["sky_mid"]
	t.sky_low = def["sky_low"]
	t.hill_far = def["hill_far"]
	t.hill_near = def["hill_near"]
	t.grass_top = def["grass_top"]
	t.kerb_a = def["kerb_a"]
	t.kerb_b = def["kerb_b"]
	t.asphalt = def["asphalt"]
	t.asphalt_dark = def["asphalt_dark"]
	t.primary_color = def["primary_color"]

	var preset: String = str(def["profile_preset"])
	t._generate_profile(preset)
	t._build_features(preset)
	t._build_scenery()
	return t


func _generate_profile(preset: String) -> void:
	var total_len: float = finish_x + 1600.0
	sample_count = int(ceil(total_len / SAMPLE_STEP)) + 1
	heights.resize(sample_count)

	# Elevation keyframes crafted specifically so supercars catch BIG fun air on
	# crests while staying cleanly visible inside the 640x360 retro frame!
	var kf: Array[Vector2] = []
	match preset:
		"gp":
			kf = [
				Vector2(0.0, 0.0),
				Vector2(1050.0, 0.0),    # Grand Prix main straight past grandstands!
				Vector2(1800.0, -56.0),
				Vector2(2350.0, -110.0), # sweeping launch crest
				Vector2(2880.0, 62.0),   # fast downhill dip!
				Vector2(3600.0, 82.0),
				Vector2(4200.0, -82.0),  # jump kicker!
				Vector2(4760.0, 48.0),
				Vector2(5600.0, 48.0),   # mid grandstand straight
				Vector2(6300.0, -68.0),
				Vector2(6950.0, -135.0), # high chicane hill
				Vector2(7600.0, 96.0),   # thrilling drop!
				Vector2(8400.0, 76.0),
				Vector2(9050.0, -96.0),  # big flip kicker!
				Vector2(9680.0, 64.0),
				Vector2(10550.0, 0.0),
				Vector2(11300.0, -108.0),
				Vector2(11980.0, 72.0),
				Vector2(12750.0, -72.0),
				Vector2(13450.0, 40.0),
				Vector2(14100.0, 0.0),   # final stadium grandstand straight!
				Vector2(14800.0, 0.0),
				Vector2(16600.0, 0.0),
			]
		"alpine":
			kf = [
				Vector2(0.0, 0.0),
				Vector2(900.0, 0.0),
				Vector2(1500.0, -105.0),
				Vector2(2050.0, 118.0),
				Vector2(2650.0, -88.0),
				Vector2(3250.0, 132.0),
				Vector2(3950.0, 90.0),
				Vector2(4550.0, -130.0),
				Vector2(5250.0, 108.0),
				Vector2(6000.0, -76.0),
				Vector2(6600.0, 96.0),
				Vector2(7250.0, -120.0),
				Vector2(7900.0, 128.0),
				Vector2(8600.0, 20.0),
				Vector2(9250.0, -140.0),
				Vector2(10000.0, 126.0),
				Vector2(10800.0, -90.0),
				Vector2(11500.0, 105.0),
				Vector2(12250.0, -135.0),
				Vector2(13000.0, 120.0),
				Vector2(13850.0, -80.0),
				Vector2(14700.0, 65.0),
				Vector2(15450.0, 0.0),
				Vector2(16200.0, 0.0),
				Vector2(18000.0, 0.0),
			]
		_:
			kf = [
				Vector2(0.0, 0.0),
				Vector2(950.0, 0.0),
				Vector2(1650.0, -118.0),
				Vector2(2350.0, 135.0),
				Vector2(3150.0, -155.0),
				Vector2(3950.0, 140.0),
				Vector2(4750.0, -80.0),
				Vector2(5400.0, 75.0),
				Vector2(6150.0, -165.0),
				Vector2(7000.0, 165.0),
				Vector2(7850.0, 95.0),
				Vector2(8550.0, -135.0),
				Vector2(9350.0, 110.0),
				Vector2(10200.0, -155.0),
				Vector2(11100.0, 145.0),
				Vector2(12000.0, -95.0),
				Vector2(12750.0, 105.0),
				Vector2(13550.0, -150.0),
				Vector2(14400.0, 155.0),
				Vector2(15300.0, -115.0),
				Vector2(16150.0, 60.0),
				Vector2(16900.0, 0.0),
				Vector2(17600.0, 0.0),
				Vector2(19400.0, 0.0),
			]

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
		if x < 720.0:
			y *= clampf((x - 460.0) / 260.0, 0.0, 1.0)
		elif x > finish_x - 480.0:
			y *= clampf((finish_x - 80.0 - x) / 400.0, 0.0, 1.0)
		heights[i] = y
		min_y = minf(min_y, y)
		max_y = maxf(max_y, y)


func _build_features(preset: String) -> void:
	boost_pads.clear()
	jump_zones.clear()
	arches.clear()

	var pad_fracs: Array = [0.08, 0.22, 0.37, 0.52, 0.67, 0.82, 0.92]
	if preset == "alpine":
		pad_fracs = [0.06, 0.18, 0.30, 0.43, 0.56, 0.69, 0.81, 0.91]
	elif preset == "coast":
		pad_fracs = [0.06, 0.17, 0.28, 0.39, 0.51, 0.62, 0.74, 0.85, 0.93]
	for frac in pad_fracs:
		var sx: float = lerpf(start_x + 280.0, finish_x - 560.0, float(frac))
		boost_pads.append({"x_start": sx, "x_end": sx + 160.0})

	var x: float = 1100.0
	while x < finish_x - 600.0:
		var s_prev: float = get_slope_at(x - 75.0)
		var s_next: float = get_slope_at(x + 75.0)
		if s_prev < -0.17 and s_next > 0.04:
			jump_zones.append({"x": x})
			x += 580.0
		else:
			x += 75.0

	arches.append({"x": start_x, "kind": "start", "label": "START"})
	arches.append({"x": lerpf(start_x, finish_x, 0.333), "kind": "checkpoint", "label": "SEC 2"})
	arches.append({"x": lerpf(start_x, finish_x, 0.666), "kind": "checkpoint", "label": "SEC 3"})
	arches.append({"x": finish_x, "kind": "finish", "label": "FINISH"})


func _build_scenery() -> void:
	grandstands.clear()
	billboards.clear()
	trees.clear()
	flags.clear()
	tire_stacks.clear()
	clouds.clear()
	far_peaks.clear()

	var rng := RandomNumberGenerator.new()
	rng.seed = id.hash()

	# Fluffy 8-bit sky clouds wrapping over 1400 px.
	for i in range(14):
		clouds.append({
			"x": rng.randf_range(0.0, 1400.0),
			"y": rng.randf_range(24.0, 118.0),
			"w": rng.randi_range(38, 78),
			"h": rng.randi_range(12, 20),
			"speed": rng.randf_range(4.0, 11.0),
		})

	# Far pixel hills / mountain ridge wrapping over 1280 px.
	var px: float = -80.0
	far_peaks.append(Vector2(px, 400.0))
	while px <= 1360.0:
		var py: float = rng.randf_range(148.0, 212.0) if theme != "alpine" else rng.randf_range(88.0, 178.0)
		far_peaks.append(Vector2(px, py))
		px += rng.randf_range(64.0, 128.0)
	far_peaks.append(Vector2(1360.0, 400.0))

	# Grand Prix shirt & flag palettes for cheering animated spectators!
	var shirt_cols: Array[Color] = [
		Color(0.92, 0.20, 0.22), # Red
		Color(0.18, 0.48, 0.92), # Blue
		Color(0.98, 0.80, 0.14), # Yellow
		Color(0.95, 0.96, 0.98), # White
		Color(0.22, 0.72, 0.34), # Green
		Color(0.98, 0.48, 0.14), # Orange
	]
	var flag_cols: Array[Color] = [
		Color(0.96, 0.18, 0.18),
		Color(0.98, 0.84, 0.14),
		Color(0.18, 0.56, 0.96),
		Color(0.96, 0.96, 0.96), # Checkered flag sentinel!
	]

	if theme == "grand_prix":
		# PACKED multi-tiered Grand Prix grandstands along the main straight,
		# mid-section, and finish straight — loaded with waving spectators!
		var gs_xs: Array = [140.0, 520.0, 920.0, 1340.0, 3260.0, 5180.0, 5600.0, 8040.0, 10200.0, 10620.0, 13650.0, 14080.0, 14510.0, 14950.0]
		for gx in gs_xs:
			var w: float = 280.0
			var tiers: int = 3
			var spectators: Array[Dictionary] = []
			for t in range(tiers):
				var sx: float = 12.0
				while sx < w - 12.0:
					var has_flag: bool = rng.randf() < 0.32
					spectators.append({
						"lx": sx,
						"tier": t,
						"shirt": shirt_cols[rng.randi() % shirt_cols.size()],
						"skin": Color(0.95, 0.78, 0.62) if rng.randf() < 0.6 else Color(0.72, 0.50, 0.34),
						"phase": rng.randf_range(0.0, TAU),
						"has_flag": has_flag,
						"flag_col": flag_cols[rng.randi() % flag_cols.size()],
						"checkered": rng.randf() < 0.35,
					})
					sx += rng.randf_range(9.0, 13.0)
			grandstands.append({"x": float(gx), "w": w, "tiers": tiers, "spectators": spectators})

		# Classic Grand Prix sponsor billboards!
		var labels := ["GRAND PRIX", "APEX GP", "TURBO", "BOX BOX", "POLE POS", "SCUDERIA"]
		var bb_bgs := [Color(0.84, 0.16, 0.16), Color(0.14, 0.38, 0.78), Color(0.94, 0.72, 0.10), Color(0.14, 0.58, 0.30)]
		var bx: float = 380.0
		var bi: int = 0
		while bx < finish_x + 400.0:
			billboards.append({
				"x": bx,
				"text": labels[bi % labels.size()],
				"bg": bb_bgs[bi % bb_bgs.size()],
				"fg": Color(0.98, 0.98, 0.96),
			})
			bx += rng.randf_range(680.0, 920.0)
			bi += 1

	# Spectators / small cheering stands on Alpine & Coast maps too!
	elif theme == "alpine":
		for gx in [200.0, 620.0, 5400.0, 10800.0, 15700.0, 16120.0]:
			var spectators: Array[Dictionary] = []
			for t in range(2):
				var sx: float = 12.0
				while sx < 176.0:
					spectators.append({
						"lx": sx, "tier": t,
						"shirt": shirt_cols[rng.randi() % shirt_cols.size()],
						"skin": Color(0.94, 0.78, 0.62),
						"phase": rng.randf_range(0.0, TAU),
						"has_flag": rng.randf() < 0.28,
						"flag_col": flag_cols[rng.randi() % flag_cols.size()],
						"checkered": rng.randf() < 0.4,
					})
					sx += 12.0
			grandstands.append({"x": float(gx), "w": 188.0, "tiers": 2, "spectators": spectators})

	# Trees (Mediterranean cypress for Grand Prix, pines for Alpine, palms for Coast).
	var tx: float = 120.0
	while tx < finish_x + 1200.0:
		var skip: bool = false
		for gs in grandstands:
			if tx > float(gs["x"]) - 24.0 and tx < float(gs["x"]) + float(gs["w"]) + 24.0:
				skip = true
				break
		if not skip:
			trees.append({
				"x": tx,
				"h": rng.randf_range(38.0, 62.0),
				"kind": theme,
			})
		tx += rng.randf_range(120.0, 260.0)

	# Trackside fluttering flag poles & tire stacks!
	var fx: float = 240.0
	var fi: int = 0
	while fx < finish_x + 1200.0:
		flags.append({"x": fx, "col": flag_cols[fi % flag_cols.size()], "phase": rng.randf_range(0.0, TAU)})
		if fi % 2 == 0:
			tire_stacks.append(fx + 85.0)
		fx += 340.0
		fi += 1


func get_height_at(x: float) -> float:
	if sample_count == 0:
		return 0.0
	var fx: float = clampf(x / SAMPLE_STEP, 0.0, float(sample_count - 1))
	var i0: int = int(floor(fx))
	var i1: int = mini(i0 + 1, sample_count - 1)
	var frac: float = fx - float(i0)
	return lerpf(heights[i0], heights[i1], frac)


func get_slope_at(x: float) -> float:
	var eps: float = 12.0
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
