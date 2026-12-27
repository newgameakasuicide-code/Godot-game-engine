class_name CarModels
extends RefCounted
## Shared high-craft side-profile vector renderer for 5 iconic supercar models:
## lamborghini (VORTEX SV), koenigsegg (AETHER RS), porsche (KRONOS 911),
## ferrari (SCUDERIA F8), and mclaren (VALKYR P1).
## Used by both live RaceCar nodes and the Title Screen Car Showcase preview!

static func _hdr(c: Color, m: float, a: float = 1.0) -> Color:
	return Color(c.r * m, c.g * m, c.b * m, a)


static func _fill_poly(ci: CanvasItem, pts: PackedVector2Array, col: Color) -> void:
	var cols := PackedColorArray()
	cols.resize(pts.size())
	cols.fill(col)
	ci.draw_polygon(pts, cols)


static func _stroke_loop(ci: CanvasItem, pts: PackedVector2Array, col: Color, width: float) -> void:
	var loop: PackedVector2Array = pts.duplicate()
	loop.append(pts[0])
	ci.draw_polyline(loop, col, width, true)


static func draw_supercar(
	ci: CanvasItem,
	model_id: String,
	body_c: Color,
	trim_c: Color,
	accent_c: Color,
	wheel_spin: float,
	susp_y: float,
	braking: bool,
	gas_on: bool,
	exhaust_len: float,
	exhaust_col: Color,
	headlight_alpha: float = 0.22,
	hdr_mult: float = 1.0,
	grounded: bool = true
) -> void:
	# 1. Ground contact shadow + neon underglow skirt.
	var under_a: float = 0.28 if grounded else 0.08
	ci.draw_line(Vector2(-38.0, 14.0), Vector2(40.0, 14.0), _hdr(trim_c, 1.3 * hdr_mult, under_a), 10.0)
	if grounded:
		ci.draw_rect(Rect2(-41.0, 12.0, 82.0, 6.0), Color(0.0, 0.0, 0.0, 0.56), true)

	# 2. Volumetric projector headlight beam sweeping forward right!
	if headlight_alpha > 0.01:
		var beam_len: float = 215.0 + clampf(exhaust_len * 2.0, 0.0, 95.0)
		var b_near := Color(0.82, 0.96, 1.25 * hdr_mult, headlight_alpha)
		var b_far := Color(0.82, 0.96, 1.25 * hdr_mult, 0.0)
		ci.draw_polygon(
			PackedVector2Array([Vector2(43.0, -2.5), Vector2(43.0 + beam_len, -48.0), Vector2(43.0 + beam_len, 38.0)]),
			PackedColorArray([b_near, b_far, b_far])
		)

	# 3. Exhaust flame jet from rear diffuser / high-mount exit!
	if gas_on and exhaust_len > 2.0:
		var ex_y: float = -7.5 if model_id == "mclaren" else -1.0
		var ex_x: float = -43.5
		var fc := _hdr(exhaust_col, 2.2 * hdr_mult, 0.92)
		ci.draw_polygon(
			PackedVector2Array([Vector2(ex_x, ex_y - 4.0), Vector2(ex_x - exhaust_len, ex_y + 0.5), Vector2(ex_x, ex_y + 4.0)]),
			PackedColorArray([fc, Color(fc.r, fc.g, fc.b, 0.0), fc])
		)

	# 4. Dispatch bespoke iconic supercar chassis, glass, wing, vents, lights!
	var rim_style: String = "twin5"
	match model_id:
		"koenigsegg":
			_draw_koenigsegg(ci, body_c, trim_c, accent_c, braking, hdr_mult)
			rim_style = "turbine"
		"porsche":
			_draw_porsche(ci, body_c, trim_c, accent_c, braking, hdr_mult)
			rim_style = "multi10"
		"ferrari":
			_draw_ferrari(ci, body_c, trim_c, accent_c, braking, hdr_mult)
			rim_style = "star5"
		"mclaren":
			_draw_mclaren(ci, body_c, trim_c, accent_c, braking, hdr_mult)
			rim_style = "yspoke"
		_:
			_draw_lamborghini(ci, body_c, trim_c, accent_c, braking, hdr_mult)
			rim_style = "twin5"

	# 5. Independent bouncing neon multi-spoke wheels!
	var wy: float = 9.0 + susp_y
	for wx in [-27.0, 27.5]:
		_draw_wheel(ci, Vector2(wx, wy), rim_style, wheel_spin, trim_c, accent_c, hdr_mult)


static func _draw_wheel(ci: CanvasItem, c: Vector2, style: String, spin: float, trim_c: Color, accent_c: Color, hdr_mult: float) -> void:
	# Recessed dark wheel arch well.
	ci.draw_circle(c, 14.5, Color(0.012, 0.015, 0.032, 1.0))
	# Low-profile racing tire rubber.
	ci.draw_arc(c, 11.4, 0.0, TAU, 26, Color(0.04, 0.05, 0.09, 1.0), 5.0)
	# Glowing neon rim lip.
	ci.draw_arc(c, 8.9, 0.0, TAU, 26, _hdr(trim_c, 1.85 * hdr_mult, 0.98), 2.1)
	# Subtle brake caliper flash peeking through rim!
	ci.draw_arc(c, 6.2, -0.5, 0.5, 8, _hdr(accent_c, 1.5 * hdr_mult, 0.55), 2.2)

	var sc := _hdr(accent_c, 1.35 * hdr_mult, 0.92)
	match style:
		"turbine":
			# Koenigsegg signature 5-aero-slot disc!
			for i in range(5):
				var a: float = spin + float(i) * (TAU / 5.0)
				ci.draw_arc(c, 6.0, a - 0.16, a + 0.16, 6, sc, 3.0)
		"multi10":
			# Porsche GT3 RS classic 10-spoke center-lock!
			for i in range(10):
				var a: float = spin + float(i) * (TAU / 10.0)
				ci.draw_line(c, c + Vector2.from_angle(a) * 8.2, sc, 1.35)
		"star5":
			# Ferrari iconic crisp 5-point star rim!
			for i in range(5):
				var a: float = spin + float(i) * (TAU / 5.0)
				ci.draw_line(c, c + Vector2.from_angle(a) * 8.4, sc, 2.2)
		"yspoke":
			# McLaren lightweight split Y-spoke!
			for i in range(5):
				var a: float = spin + float(i) * (TAU / 5.0)
				var mid: Vector2 = c + Vector2.from_angle(a) * 3.8
				ci.draw_line(c, mid, sc, 1.5)
				ci.draw_line(mid, c + Vector2.from_angle(a - 0.24) * 8.2, sc, 1.35)
				ci.draw_line(mid, c + Vector2.from_angle(a + 0.24) * 8.2, sc, 1.35)
		_:
			# Lamborghini razor twin-5 spoke!
			for i in range(5):
				var a: float = spin + float(i) * (TAU / 5.0)
				ci.draw_line(c + Vector2.from_angle(a - 0.12) * 2.0, c + Vector2.from_angle(a - 0.08) * 8.4, sc, 1.5)
				ci.draw_line(c + Vector2.from_angle(a + 0.12) * 2.0, c + Vector2.from_angle(a + 0.08) * 8.4, sc, 1.5)
	ci.draw_circle(c, 2.5, _hdr(trim_c, 2.1 * hdr_mult, 1.0))


# 1. VORTEX SV (Lamborghini Aventador / Revuelto razor wedge!)
static func _draw_lamborghini(ci: CanvasItem, body_c: Color, trim_c: Color, accent_c: Color, braking: bool, h: float) -> void:
	var hull := PackedVector2Array([
		Vector2(-44.0, -2.0),
		Vector2(-46.0, -11.5),
		Vector2(-40.0, -16.5),
		Vector2(-22.0, -17.5),
		Vector2(-8.0, -24.0),   # razor angular peak
		Vector2(8.0, -23.5),
		Vector2(28.0, -11.0),   # extreme raked windshield
		Vector2(44.5, -5.0),    # chisel wedge hood
		Vector2(48.5, 1.0),     # sharp splitter nose
		Vector2(45.5, 8.8),
		Vector2(-42.0, 9.0),
		Vector2(-45.5, 5.5),
	])
	_fill_poly(ci, hull, body_c)
	_stroke_loop(ci, hull, _hdr(trim_c, 1.75 * h, 0.98), 2.1)

	# Sharp angular stealth canopy glass.
	var glass := PackedVector2Array([
		Vector2(-14.5, -14.0), Vector2(-6.5, -21.2), Vector2(7.0, -20.8),
		Vector2(24.0, -10.5), Vector2(-13.5, -10.2),
	])
	_fill_poly(ci, glass, Color(0.03, 0.08, 0.16, 0.97))
	ci.draw_line(Vector2(2.0, -19.8), Vector2(14.0, -11.0), Color(0.85, 0.96, 1.0, 0.45), 2.2)

	# Signature Y-shaped side air intake & hexagonal rear louvers.
	ci.draw_polyline(PackedVector2Array([Vector2(-8.0, -9.0), Vector2(-15.5, -2.5), Vector2(-4.5, 3.0)]), _hdr(accent_c, 1.45 * h, 0.9), 2.0)
	ci.draw_line(Vector2(-15.5, -2.5), Vector2(-24.0, -2.5), _hdr(trim_c, 1.3 * h, 0.8), 1.8)
	for lx in [-24.0, -29.0, -34.0]:
		ci.draw_line(Vector2(lx, -15.5), Vector2(lx - 4.0, -11.5), _hdr(trim_c, 1.1 * h, 0.65), 1.6)

	# Aggressive angular GT wing.
	ci.draw_line(Vector2(-38.0, -15.5), Vector2(-44.0, -26.5), Color(0.08, 0.10, 0.18, 1.0), 3.4)
	_fill_poly(ci, PackedVector2Array([Vector2(-50.5, -28.0), Vector2(-34.0, -25.0), Vector2(-34.0, -22.2), Vector2(-50.5, -25.2)]), _hdr(trim_c, 1.85 * h, 1.0))

	# Y-slash DRL headlight + angular rear blade taillight.
	ci.draw_polyline(PackedVector2Array([Vector2(38.0, -4.5), Vector2(45.5, -1.5), Vector2(40.0, 1.8)]), Color(2.2 * h, 2.4 * h, 2.7 * h, 1.0), 2.4)
	var tm: float = 2.7 * h if braking else 1.7 * h
	ci.draw_polyline(PackedVector2Array([Vector2(-45.5, -10.5), Vector2(-41.5, -7.2), Vector2(-45.0, -4.0)]), Color(tm, 0.14, 0.36, 1.0), 3.0)


# 2. AETHER RS (Koenigsegg Jesko / Agera wrap-around visor & towering wing!)
static func _draw_koenigsegg(ci: CanvasItem, body_c: Color, trim_c: Color, accent_c: Color, braking: bool, h: float) -> void:
	var hull := PackedVector2Array([
		Vector2(-44.5, -1.5),
		Vector2(-46.0, -10.5),
		Vector2(-39.0, -17.0),
		Vector2(-24.0, -19.5),
		Vector2(-10.0, -26.5),  # signature domed roof
		Vector2(6.0, -26.2),
		Vector2(21.0, -13.0),
		Vector2(36.0, -9.5),
		Vector2(45.5, -3.5),
		Vector2(47.5, 4.0),
		Vector2(44.5, 9.2),
		Vector2(-42.0, 9.5),
		Vector2(-45.5, 5.5),
	])
	_fill_poly(ci, hull, body_c)
	_stroke_loop(ci, hull, _hdr(trim_c, 1.75 * h, 0.98), 2.1)

	# Wrap-around fighter-jet visor cockpit glass!
	var visor := PackedVector2Array([
		Vector2(-16.0, -14.0), Vector2(-8.0, -24.2), Vector2(5.5, -24.0),
		Vector2(19.5, -12.0), Vector2(12.0, -10.5), Vector2(-13.5, -11.0),
	])
	_fill_poly(ci, visor, Color(0.04, 0.08, 0.18, 0.98))
	ci.draw_line(Vector2(-2.0, -22.5), Vector2(10.5, -12.2), Color(0.95, 0.85, 1.0, 0.48), 2.4)

	# Sculpted aero carbon side blade + splitter lip.
	ci.draw_line(Vector2(-28.0, -1.5), Vector2(18.0, -3.0), _hdr(accent_c, 1.45 * h, 0.85), 2.5)
	ci.draw_line(Vector2(36.0, 7.2), Vector2(47.5, 7.2), _hdr(accent_c, 1.6 * h, 0.95), 2.2)

	# Iconic towering top-mounted Jesko dual-blade swan-neck wing!
	ci.draw_line(Vector2(-32.0, -18.5), Vector2(-39.0, -34.0), Color(0.09, 0.10, 0.18, 1.0), 3.6)
	ci.draw_line(Vector2(-38.0, -17.0), Vector2(-43.0, -33.0), Color(0.09, 0.10, 0.18, 1.0), 2.6)
	_fill_poly(ci, PackedVector2Array([Vector2(-52.0, -36.5), Vector2(-31.0, -32.5), Vector2(-31.0, -29.0), Vector2(-52.0, -33.0)]), _hdr(trim_c, 1.9 * h, 1.0))

	# Vertical aero headlight & razor tail LED bar.
	ci.draw_line(Vector2(43.0, -5.5), Vector2(46.0, 1.5), Color(2.2 * h, 2.4 * h, 2.7 * h, 1.0), 3.0)
	var tm: float = 2.8 * h if braking else 1.75 * h
	ci.draw_line(Vector2(-45.5, -10.5), Vector2(-43.5, -2.5), Color(tm, 0.14, 0.48, 1.0), 3.8)


# 3. KRONOS 911 (Porsche 911 GT3 RS iconic fastback silhouette!)
static func _draw_porsche(ci: CanvasItem, body_c: Color, trim_c: Color, accent_c: Color, braking: bool, h: float) -> void:
	var hull := PackedVector2Array([
		Vector2(-42.0, -1.0),
		Vector2(-44.0, -10.5),
		Vector2(-38.0, -16.5),
		Vector2(-24.0, -19.0),
		Vector2(-11.0, -26.5),  # signature continuous fastback arc!
		Vector2(4.0, -27.0),
		Vector2(17.0, -15.5),
		Vector2(29.0, -12.5),   # raised rounded 911 front fender
		Vector2(41.5, -8.5),    # frog-eye headlight dome!
		Vector2(45.0, -1.5),
		Vector2(43.5, 8.8),
		Vector2(-40.5, 9.0),
		Vector2(-43.5, 5.2),
	])
	_fill_poly(ci, hull, body_c)
	_stroke_loop(ci, hull, _hdr(trim_c, 1.75 * h, 0.98), 2.1)

	# Curved 911 teardrop side greenhouse.
	var glass := PackedVector2Array([
		Vector2(-19.0, -15.0), Vector2(-10.0, -24.0), Vector2(3.5, -24.4),
		Vector2(14.5, -14.2), Vector2(-17.0, -12.0),
	])
	_fill_poly(ci, glass, Color(0.03, 0.08, 0.15, 0.97))
	ci.draw_line(Vector2(-1.0, -23.0), Vector2(8.0, -14.5), Color(0.95, 0.96, 1.0, 0.42), 2.2)

	# Iconic GT3 RS front fender gill vents & clean racing stripe.
	for gx in [22.0, 26.5, 31.0]:
		ci.draw_line(Vector2(gx, -11.5), Vector2(gx + 2.0, -8.0), _hdr(accent_c, 1.45 * h, 0.88), 1.8)
	ci.draw_line(Vector2(-32.0, 0.5), Vector2(22.0, 0.5), _hdr(accent_c, 1.4 * h, 0.78), 2.6)

	# Iconic tall GT3 RS swan-neck rear wing!
	ci.draw_line(Vector2(-35.0, -16.5), Vector2(-39.0, -32.5), Color(0.08, 0.10, 0.16, 1.0), 3.2)
	_fill_poly(ci, PackedVector2Array([Vector2(-49.5, -34.0), Vector2(-30.0, -31.8), Vector2(-30.0, -28.6), Vector2(-49.5, -30.8)]), _hdr(trim_c, 1.85 * h, 1.0))

	# Upright rounded Porsche headlight bubble + full-width rear LED bar!
	ci.draw_circle(Vector2(40.5, -5.5), 4.0, Color(2.25 * h, 2.35 * h, 2.6 * h, 1.0))
	var tm: float = 2.75 * h if braking else 1.75 * h
	ci.draw_line(Vector2(-43.8, -9.8), Vector2(-39.2, -9.8), Color(tm, 0.16, 0.24, 1.0), 3.8)


# 4. SCUDERIA F8 (Ferrari 488 / F8 sleek curves, side scoop, ducktail, twin round taillights!)
static func _draw_ferrari(ci: CanvasItem, body_c: Color, trim_c: Color, accent_c: Color, braking: bool, h: float) -> void:
	var hull := PackedVector2Array([
		Vector2(-43.5, -1.0),
		Vector2(-45.0, -9.5),
		Vector2(-39.0, -14.8),  # sculpted ducktail flip (no big wing!)
		Vector2(-28.0, -13.5),
		Vector2(-15.0, -15.5),  # muscular curving rear haunch
		Vector2(-6.0, -23.0),   # compact low cockpit dome
		Vector2(9.0, -22.5),
		Vector2(24.0, -11.5),
		Vector2(41.5, -7.2),
		Vector2(46.8, -0.5),
		Vector2(44.5, 8.6),
		Vector2(-41.5, 9.0),
		Vector2(-44.8, 5.2),
	])
	_fill_poly(ci, hull, body_c)
	_stroke_loop(ci, hull, _hdr(trim_c, 1.75 * h, 0.98), 2.1)

	# Silky low dome cabin glass.
	var glass := PackedVector2Array([
		Vector2(-11.5, -13.5), Vector2(-4.5, -20.6), Vector2(8.0, -20.2),
		Vector2(21.0, -10.8), Vector2(-9.5, -10.8),
	])
	_fill_poly(ci, glass, Color(0.03, 0.06, 0.12, 0.97))
	ci.draw_line(Vector2(2.0, -19.2), Vector2(12.0, -11.2), Color(1.0, 0.92, 0.88, 0.45), 2.2)

	# Signature sweeping Ferrari mid-engine side scoop!
	_fill_poly(ci, PackedVector2Array([Vector2(-17.0, -8.5), Vector2(-2.0, -5.5), Vector2(-4.0, 2.0), Vector2(-19.0, -1.5)]), Color(0.02, 0.02, 0.04, 0.95))
	ci.draw_line(Vector2(-17.0, -8.5), Vector2(6.0, -4.5), _hdr(accent_c, 1.45 * h, 0.85), 2.2)

	# Sleek integrated ducktail aero lip highlight.
	ci.draw_line(Vector2(-43.5, -13.8), Vector2(-34.0, -15.2), _hdr(trim_c, 1.95 * h, 1.0), 2.8)

	# Sleek blade headlight + iconic twin round glowing taillights!
	ci.draw_line(Vector2(36.0, -6.0), Vector2(44.5, -2.5), Color(2.3 * h, 2.35 * h, 2.55 * h, 1.0), 3.0)
	var tm: float = 2.8 * h if braking else 1.85 * h
	ci.draw_circle(Vector2(-43.5, -7.8), 3.1, Color(tm, 0.12, 0.16, 1.0))
	ci.draw_circle(Vector2(-38.5, -7.8), 2.6, Color(tm, 0.12, 0.16, 1.0))


# 5. VALKYR P1 (McLaren P1 / Senna teardrop hypercar + deep boomerang door channel!)
static func _draw_mclaren(ci: CanvasItem, body_c: Color, trim_c: Color, accent_c: Color, braking: bool, h: float) -> void:
	var hull := PackedVector2Array([
		Vector2(-44.0, -1.5),
		Vector2(-45.5, -11.0),
		Vector2(-39.5, -15.8),
		Vector2(-22.0, -15.0),  # exposed low engine bay
		Vector2(-8.0, -25.2),   # dramatic teardrop dome!
		Vector2(8.0, -24.8),
		Vector2(22.5, -12.0),
		Vector2(38.0, -8.5),
		Vector2(47.2, -1.8),    # low racing splitter nose
		Vector2(45.2, 8.8),
		Vector2(-42.0, 9.0),
		Vector2(-45.2, 5.2),
	])
	_fill_poly(ci, hull, body_c)
	_stroke_loop(ci, hull, _hdr(trim_c, 1.75 * h, 0.98), 2.1)

	# Full teardrop panoramic canopy glass.
	var glass := PackedVector2Array([
		Vector2(-15.5, -13.0), Vector2(-6.5, -23.0), Vector2(7.0, -22.6),
		Vector2(19.5, -11.4), Vector2(-13.5, -10.8),
	])
	_fill_poly(ci, glass, Color(0.04, 0.06, 0.16, 0.97))
	ci.draw_line(Vector2(0.0, -21.5), Vector2(10.5, -11.8), Color(0.92, 0.86, 1.0, 0.45), 2.2)

	# Signature deep curved boomerang door undercut aero channel!
	ci.draw_polyline(PackedVector2Array([Vector2(14.0, -4.5), Vector2(-2.0, 3.0), Vector2(-20.0, -6.5)]), _hdr(accent_c, 1.55 * h, 0.92), 2.8)
	_fill_poly(ci, PackedVector2Array([Vector2(11.0, -3.5), Vector2(-2.5, 2.2), Vector2(-17.0, -5.5), Vector2(-3.5, -5.5)]), Color(0.015, 0.015, 0.035, 0.92))

	# Cantilevered forward-swept active rear wing!
	ci.draw_line(Vector2(-35.0, -14.8), Vector2(-32.5, -27.5), Color(0.08, 0.08, 0.16, 1.0), 3.0)
	_fill_poly(ci, PackedVector2Array([Vector2(-49.0, -30.5), Vector2(-30.0, -26.5), Vector2(-30.0, -23.5), Vector2(-49.0, -27.5)]), _hdr(trim_c, 1.85 * h, 1.0))

	# Crescent headlight + ultra-thin curved LED tail strip.
	ci.draw_arc(Vector2(41.0, -3.8), 4.5, -0.8, 0.7, 10, Color(2.25 * h, 2.35 * h, 2.7 * h, 1.0), 2.6)
	var tm: float = 2.8 * h if braking else 1.75 * h
	ci.draw_line(Vector2(-45.2, -10.2), Vector2(-44.0, -2.5), Color(tm, 0.18, 0.46, 1.0), 3.2)
