class_name CarModels
extends RefCounted
## Authentic 8-bit / 16-bit procedural pixel-art sprite rasterizer for all 5
## iconic supercar models: Lamborghini, Koenigsegg, Porsche, Ferrari, McLaren.
## Generates crisp nearest-filtered ImageTextures with bold dark outlines,
## cel-shaded bodywork, racing stripes, custom wings, spinning pixel wheels,
## and multi-frame flickering pixel exhaust flames!

const SPRITE_W: int = 68
const SPRITE_H: int = 28
const WHEEL_SZ: int = 12
const OUTLINE: Color = Color(0.08, 0.06, 0.11, 1.0)
const GLASS_DARK: Color = Color(0.10, 0.16, 0.28, 1.0)
const GLASS_MID: Color = Color(0.22, 0.44, 0.68, 1.0)
const GLASS_HI: Color = Color(0.76, 0.92, 1.0, 1.0)
const CARBON: Color = Color(0.18, 0.20, 0.25, 1.0)
const CARBON_HI: Color = Color(0.32, 0.35, 0.42, 1.0)
const TIRE: Color = Color(0.12, 0.11, 0.15, 1.0)
const TIRE_HI: Color = Color(0.26, 0.25, 0.31, 1.0)

static var _body_cache: Dictionary = {}
static var _wheel_cache: Dictionary = {}
static var _flame_frames: Array[ImageTexture] = []


static func _get_body_tex(model_id: String, body_c: Color, hi_c: Color, sh_c: Color, stripe_c: Color, braking: bool) -> ImageTexture:
	var key: String = "%s_%d" % [model_id, 1 if braking else 0]
	if _body_cache.has(key):
		return _body_cache[key]

	var img: Image = Image.create(SPRITE_W, SPRITE_H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	match model_id:
		"koenigsegg":
			_paint_koenigsegg(img, body_c, hi_c, sh_c, stripe_c, braking)
		"porsche":
			_paint_porsche(img, body_c, hi_c, sh_c, stripe_c, braking)
		"ferrari":
			_paint_ferrari(img, body_c, hi_c, sh_c, stripe_c, braking)
		"mclaren":
			_paint_mclaren(img, body_c, hi_c, sh_c, stripe_c, braking)
		"aventador_svj":
			_paint_aventador_svj(img, body_c, hi_c, sh_c, stripe_c, braking)
		_:
			_paint_lamborghini(img, body_c, hi_c, sh_c, stripe_c, braking)

	# Carve dark wheel arch recesses at rear (x=15) & front (x=51) so wheels tuck crisply!
	for wx in [15, 51]:
		_fill_disc(img, wx, 23, 6, Color(0, 0, 0, 0))
		_fill_disc(img, wx, 22, 6, OUTLINE)
		_fill_disc(img, wx, 23, 5, Color(0, 0, 0, 0))

	# Crisp 1px 8-bit dark outline pass around every opaque pixel!
	_apply_outline(img)

	var tex := ImageTexture.create_from_image(img)
	_body_cache[key] = tex
	return tex


static func _get_wheel_tex(rim_style: String, rim_c: Color, caliper_c: Color) -> ImageTexture:
	if _wheel_cache.has(rim_style):
		return _wheel_cache[rim_style]
	var img: Image = Image.create(WHEEL_SZ, WHEEL_SZ, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var cx: float = 5.5
	var cy: float = 5.5
	for y in range(WHEEL_SZ):
		for x in range(WHEEL_SZ):
			var d: float = Vector2(float(x) - cx, float(y) - cy).length()
			if d <= 5.6 and d > 4.6:
				img.set_pixel(x, y, OUTLINE)
			elif d <= 4.6 and d > 3.2:
				img.set_pixel(x, y, TIRE_HI if (x + y < 10) else TIRE)
			elif d <= 3.2 and d > 1.2:
				img.set_pixel(x, y, rim_c)
			elif d <= 1.2:
				img.set_pixel(x, y, caliper_c)
	# Crisp pixel spoke cutouts so wheel spin reads unmistakably!
	for sp in [[5, 3], [6, 3], [5, 8], [6, 8], [3, 5], [3, 6], [8, 5], [8, 6]]:
		img.set_pixel(sp[0], sp[1], CARBON)
	var tex := ImageTexture.create_from_image(img)
	_wheel_cache[rim_style] = tex
	return tex


static func _ensure_flames() -> void:
	if not _flame_frames.is_empty():
		return
	var shapes: Array = [
		[18, 22, 16],
		[22, 26, 18],
		[15, 20, 24],
	]
	for frame in range(3):
		var img: Image = Image.create(28, 12, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))
		var len_mid: int = int(shapes[frame][1])
		var len_top: int = int(shapes[frame][0])
		var len_bot: int = int(shapes[frame][2])
		for y in range(12):
			var dy: int = absi(y - 5)
			var row_len: int = len_mid - dy * 3
			if y < 4:
				row_len = len_top - dy * 3
			elif y > 7:
				row_len = len_bot - dy * 3
			for x in range(28):
				var dist_from_right: int = 27 - x
				if dist_from_right < row_len:
					var frac: float = float(dist_from_right) / float(max(row_len, 1))
					var c: Color = Color(1.0, 0.98, 0.72, 1.0) # white-hot core
					if dy >= 4 or frac > 0.76:
						c = Color(0.88, 0.16, 0.14, 1.0) # crimson outer tip
					elif dy >= 2 or frac > 0.44:
						c = Color(1.0, 0.48, 0.08, 1.0) # fiery orange
					elif frac > 0.22:
						c = Color(1.0, 0.84, 0.18, 1.0) # bright gold
					img.set_pixel(x, y, c)
		_flame_frames.append(ImageTexture.create_from_image(img))


static func draw_supercar(
	ci: CanvasItem,
	model: Dictionary,
	wheel_spin: float,
	susp_y: float,
	braking: bool,
	boost_active: bool,
	gas_on: bool,
	scale_f: float = 1.0,
	grounded: bool = true,
	origin: Vector2 = Vector2.ZERO
) -> void:
	var model_id: String = str(model["id"])
	var body_c: Color = model["body_color"]
	var hi_c: Color = model["hi_color"]
	var sh_c: Color = model["sh_color"]
	var stripe_c: Color = model["stripe_color"]
	var rim_c: Color = model["rim_color"]
	var cal_c: Color = model["accent_color"]

	# Grounded contact shadow pill.
	if grounded:
		ci.draw_rect(Rect2(origin.x - 31.0 * scale_f, origin.y + 11.0 * scale_f, 62.0 * scale_f, 4.0 * scale_f), Color(0.05, 0.06, 0.10, 0.42), true)

	# Big vibrant multi-frame 8-bit flame jet whenever boosted (from flip OR boost strip)!
	if boost_active or gas_on:
		_ensure_flames()
		@warning_ignore("integer_division")
		var f_idx: int = int(Time.get_ticks_msec() / 55) % 3
		var f_tex: ImageTexture = _flame_frames[f_idx]
		var fw: float = (30.0 if boost_active else 9.0) * scale_f
		var fh: float = (14.0 if boost_active else 6.0) * scale_f
		var fy: float = (1.5 if (model_id == "mclaren" or model_id == "aventador_svj") else 4.0) * scale_f
		ci.draw_texture_rect(f_tex, Rect2(origin.x - 31.0 * scale_f - fw, origin.y + fy - fh * 0.5, fw, fh), false)

	# Crisp pixel-art supercar body sprite.
	var body_tex: ImageTexture = _get_body_tex(model_id, body_c, hi_c, sh_c, stripe_c, braking)
	var rect := Rect2(origin.x - 34.0 * scale_f, origin.y - 15.0 * scale_f + susp_y * scale_f, float(SPRITE_W) * scale_f, float(SPRITE_H) * scale_f)
	ci.draw_texture_rect(body_tex, rect, false)

	# Independent bouncing & spinning pixel wheels locked cleanly inside wheel arches!
	var w_tex: ImageTexture = _get_wheel_tex(model_id, rim_c, cal_c)
	var w_sz: float = float(WHEEL_SZ) * scale_f
	for wx in [-18.5, 17.5]:
		var wc := origin + Vector2(wx * scale_f, 8.0 * scale_f + susp_y * 0.35 * scale_f)
		ci.draw_set_transform(wc, wheel_spin, Vector2.ONE)
		ci.draw_texture_rect(w_tex, Rect2(-w_sz * 0.5, -w_sz * 0.5, w_sz, w_sz), false)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# ---------------------------------------------------------------------------
# Procedural Pixel-Grid Helpers
# ---------------------------------------------------------------------------

static func _px_poly(img: Image, pts: Array, col: Color) -> void:
	var min_y: int = SPRITE_H - 1
	var max_y: int = 0
	for p in pts:
		min_y = mini(min_y, int(p.y))
		max_y = maxi(max_y, int(p.y))
	min_y = clampi(min_y, 0, SPRITE_H - 1)
	max_y = clampi(max_y, 0, SPRITE_H - 1)
	var n: int = pts.size()
	for y in range(min_y, max_y + 1):
		var xs: Array[float] = []
		var fy: float = float(y) + 0.5
		for i in range(n):
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[(i + 1) % n]
			if (a.y <= fy and b.y > fy) or (b.y <= fy and a.y > fy):
				var t: float = (fy - a.y) / (b.y - a.y)
				xs.append(a.x + t * (b.x - a.x))
		xs.sort()
		var k: int = 0
		while k + 1 < xs.size():
			var x0: int = clampi(int(ceil(xs[k])), 0, SPRITE_W - 1)
			var x1: int = clampi(int(floor(xs[k + 1])), 0, SPRITE_W - 1)
			for x in range(x0, x1 + 1):
				img.set_pixel(x, y, col)
			k += 2


static func _px_rect(img: Image, x: int, y: int, w: int, h: int, col: Color) -> void:
	for py in range(maxi(0, y), mini(SPRITE_H, y + h)):
		for px in range(maxi(0, x), mini(SPRITE_W, x + w)):
			img.set_pixel(px, py, col)


static func _fill_disc(img: Image, cx: int, cy: int, r: int, col: Color) -> void:
	for py in range(maxi(0, cy - r), mini(SPRITE_H, cy + r + 1)):
		for px in range(maxi(0, cx - r), mini(SPRITE_W, cx + r + 1)):
			if (px - cx) * (px - cx) + (py - cy) * (py - cy) <= r * r:
				img.set_pixel(px, py, col)


static func _apply_shade(img: Image, hi_c: Color, sh_c: Color, top_row: int, bot_row: int) -> void:
	for x in range(SPRITE_W):
		var first_y: int = -1
		for y in range(SPRITE_H):
			if img.get_pixel(x, y).a > 0.5:
				first_y = y
				break
		if first_y >= 0 and first_y >= top_row:
			var cur: Color = img.get_pixel(x, first_y)
			if cur != CARBON and cur != GLASS_DARK and cur != GLASS_MID:
				img.set_pixel(x, first_y, hi_c)
				if first_y + 1 < SPRITE_H and img.get_pixel(x, first_y + 1).a > 0.5:
					var cur2: Color = img.get_pixel(x, first_y + 1)
					if cur2 != CARBON and cur2 != GLASS_DARK:
						img.set_pixel(x, first_y + 1, hi_c)
		for y in range(bot_row, SPRITE_H):
			if img.get_pixel(x, y).a > 0.5:
				var c: Color = img.get_pixel(x, y)
				if c != CARBON:
					img.set_pixel(x, y, sh_c)


static func _apply_outline(img: Image) -> void:
	var to_mark: Array[Vector2i] = []
	for y in range(SPRITE_H):
		for x in range(SPRITE_W):
			if img.get_pixel(x, y).a > 0.1:
				continue
			var adj: bool = false
			for off in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
				var nx: int = x + off.x
				var ny: int = y + off.y
				if nx >= 0 and nx < SPRITE_W and ny >= 0 and ny < SPRITE_H:
					if img.get_pixel(nx, ny).a > 0.5:
						adj = true
						break
			if adj:
				to_mark.append(Vector2i(x, y))
	for p in to_mark:
		img.set_pixel(p.x, p.y, OUTLINE)


static func _paint_glass_glint(img: Image, pts: Array) -> void:
	_px_poly(img, pts, GLASS_DARK)
	var min_x: int = SPRITE_W
	var max_x: int = 0
	var min_y: int = SPRITE_H
	var max_y: int = 0
	for p in pts:
		min_x = mini(min_x, int(p.x))
		max_x = maxi(max_x, int(p.x))
		min_y = mini(min_y, int(p.y))
		max_y = maxi(max_y, int(p.y))
	for y in range(min_y + 1, max_y):
		for x in range(min_x + 1, max_x):
			if img.get_pixel(x, y) == GLASS_DARK:
				var diag: int = (x - min_x) + (y - min_y)
				if diag == 8 or diag == 9:
					img.set_pixel(x, y, GLASS_HI)
				elif y <= min_y + 2:
					img.set_pixel(x, y, GLASS_MID)


# ---------------------------------------------------------------------------
# 5 Iconic Supercar Pixel Silhouettes (68x28)
# ---------------------------------------------------------------------------

# 1. Lamborghini (extreme low angular wedge, stealth louvers, sharp GT wing)
static func _paint_lamborghini(img: Image, body_c: Color, hi_c: Color, sh_c: Color, stripe_c: Color, braking: bool) -> void:
	_px_poly(img, [
		Vector2(5, 19), Vector2(5, 14), Vector2(9, 12), Vector2(21, 12),
		Vector2(29, 7), Vector2(39, 7), Vector2(50, 13), Vector2(63, 16),
		Vector2(65, 19), Vector2(62, 23), Vector2(7, 23),
	], body_c)
	_apply_shade(img, hi_c, sh_c, 7, 20)
	_paint_glass_glint(img, [Vector2(25, 12), Vector2(30, 8), Vector2(38, 8), Vector2(46, 13), Vector2(27, 13)])
	# Black angular side Y-intake & rear engine slats.
	_px_poly(img, [Vector2(22, 14), Vector2(30, 14), Vector2(30, 20), Vector2(24, 19)], CARBON)
	for lx in [12, 15, 18]:
		_px_rect(img, lx, 12, 2, 2, CARBON)
	# Carbon splitter & side skirt.
	_px_rect(img, 58, 22, 6, 2, CARBON)
	_px_rect(img, 20, 22, 26, 2, stripe_c)
	# Razor SV wing.
	_px_rect(img, 7, 6, 3, 7, CARBON)
	_px_rect(img, 2, 5, 13, 3, CARBON_HI)
	# Lights.
	_px_rect(img, 58, 16, 6, 2, Color(1.0, 0.98, 0.78))
	_px_rect(img, 5, 14, 3, 3, Color(1.0, 0.16, 0.16) if braking else Color(0.84, 0.10, 0.14))


# 2. Koenigsegg (white hyper-aero body, orange racing stripe, wrap-around visor, tall wing)
static func _paint_koenigsegg(img: Image, body_c: Color, hi_c: Color, sh_c: Color, stripe_c: Color, braking: bool) -> void:
	_px_poly(img, [
		Vector2(6, 19), Vector2(6, 14), Vector2(10, 11), Vector2(19, 10),
		Vector2(28, 6), Vector2(38, 6), Vector2(46, 12), Vector2(58, 14),
		Vector2(64, 17), Vector2(63, 23), Vector2(8, 23),
	], body_c)
	_apply_shade(img, hi_c, sh_c, 6, 20)
	_paint_glass_glint(img, [Vector2(23, 12), Vector2(29, 7), Vector2(37, 7), Vector2(44, 12), Vector2(24, 13)])
	# Signature orange speed stripe & side blade.
	_px_rect(img, 18, 16, 34, 2, stripe_c)
	_px_rect(img, 54, 21, 9, 2, stripe_c)
	_px_rect(img, 23, 18, 7, 3, CARBON)
	# Iconic towering Jesko dual-blade rear wing!
	_px_rect(img, 10, 3, 3, 8, CARBON)
	_px_rect(img, 6, 4, 2, 8, CARBON)
	_px_rect(img, 2, 2, 16, 3, stripe_c)
	_px_rect(img, 59, 15, 4, 4, Color(1.0, 0.98, 0.85))
	_px_rect(img, 6, 14, 3, 4, Color(1.0, 0.14, 0.18) if braking else Color(0.84, 0.12, 0.16))


# 3. Porsche 911 GT3 RS (rounded fastback arc, frog-eye headlight dome, tall swan-neck wing)
static func _paint_porsche(img: Image, body_c: Color, hi_c: Color, sh_c: Color, stripe_c: Color, braking: bool) -> void:
	_px_poly(img, [
		Vector2(7, 19), Vector2(7, 14), Vector2(11, 11), Vector2(20, 10),
		Vector2(29, 5), Vector2(38, 5), Vector2(45, 11), Vector2(56, 13),
		Vector2(62, 16), Vector2(62, 23), Vector2(9, 23),
	], body_c)
	_apply_shade(img, hi_c, sh_c, 5, 20)
	_paint_glass_glint(img, [Vector2(22, 12), Vector2(29, 6), Vector2(37, 6), Vector2(43, 11), Vector2(23, 13)])
	# Crisp GT3 RS racing side stripe & fender louvers.
	_px_rect(img, 17, 17, 29, 2, stripe_c)
	for gx in [47, 50, 53]:
		_px_rect(img, gx, 13, 1, 3, CARBON)
	# Tall GT3 RS swan-neck wing!
	_px_rect(img, 10, 2, 2, 9, CARBON)
	_px_rect(img, 4, 2, 14, 3, CARBON_HI)
	_px_rect(img, 3, 2, 2, 4, stripe_c)
	# Upright rounded Porsche frog-eye headlight + full rear LED strip.
	_fill_disc(img, 58, 16, 2, Color(1.0, 0.98, 0.80))
	_px_rect(img, 7, 14, 5, 2, Color(1.0, 0.14, 0.14) if braking else Color(0.88, 0.10, 0.12))


# 4. Ferrari F8 (Rosso Corsa curves, sweeping dark side scoop, ducktail flip, twin round lights)
static func _paint_ferrari(img: Image, body_c: Color, hi_c: Color, sh_c: Color, stripe_c: Color, braking: bool) -> void:
	_px_poly(img, [
		Vector2(6, 19), Vector2(6, 14), Vector2(9, 12), Vector2(21, 12),
		Vector2(29, 7), Vector2(39, 7), Vector2(48, 12), Vector2(60, 14),
		Vector2(64, 18), Vector2(62, 23), Vector2(8, 23),
	], body_c)
	_apply_shade(img, hi_c, sh_c, 7, 20)
	_paint_glass_glint(img, [Vector2(24, 13), Vector2(30, 8), Vector2(38, 8), Vector2(46, 13), Vector2(26, 13)])
	# Sweeping mid-engine black side scoop & classic yellow Scuderia fender shield!
	_px_poly(img, [Vector2(23, 15), Vector2(32, 15), Vector2(31, 20), Vector2(21, 19)], CARBON)
	_px_rect(img, 46, 15, 3, 3, stripe_c) # Scuderia yellow shield badge!
	# Sleek integrated ducktail lip (no tall wing).
	_px_rect(img, 6, 11, 5, 2, hi_c)
	# Swept blade headlight & iconic twin round red taillights!
	_px_rect(img, 56, 15, 7, 2, Color(1.0, 0.98, 0.82))
	var tc: Color = Color(1.0, 0.12, 0.10) if braking else Color(0.75, 0.08, 0.10)
	_fill_disc(img, 7, 15, 1, tc)
	_fill_disc(img, 11, 15, 1, tc)


# 5. McLaren P1 (Papaya Spark orange, teardrop black canopy, deep boomerang door channel)
static func _paint_mclaren(img: Image, body_c: Color, hi_c: Color, sh_c: Color, stripe_c: Color, braking: bool) -> void:
	_px_poly(img, [
		Vector2(6, 19), Vector2(6, 14), Vector2(10, 12), Vector2(21, 12),
		Vector2(28, 6), Vector2(39, 6), Vector2(47, 12), Vector2(60, 15),
		Vector2(64, 18), Vector2(62, 23), Vector2(8, 23),
	], body_c)
	_apply_shade(img, hi_c, sh_c, 6, 20)
	# Iconic full carbon teardrop dome!
	_px_poly(img, [Vector2(22, 12), Vector2(29, 6), Vector2(39, 6), Vector2(46, 12)], CARBON)
	_paint_glass_glint(img, [Vector2(24, 12), Vector2(30, 7), Vector2(38, 7), Vector2(44, 12), Vector2(26, 12)])
	# Signature deep boomerang carbon door undercut!
	_px_poly(img, [Vector2(24, 15), Vector2(39, 15), Vector2(35, 21), Vector2(22, 19)], CARBON)
	_px_rect(img, 45, 21, 18, 2, stripe_c)
	# Cantilevered forward-swept rear wing!
	_px_rect(img, 12, 6, 2, 7, CARBON)
	_px_rect(img, 5, 5, 13, 3, CARBON_HI)
	# Headlight crescent & thin rear LED strip.
	_px_rect(img, 58, 16, 5, 2, Color(1.0, 0.98, 0.85))
	_px_rect(img, 6, 14, 2, 5, Color(1.0, 0.14, 0.18) if braking else Color(0.86, 0.10, 0.16))


# 6. Lamborghini Aventador SVJ (Verde Mantis, exposed carbon hood/roof, ALA 2.0
#    front canards, twin hood nostrils, massive high-mount wing, red pinstripe!)
static func _paint_aventador_svj(img: Image, body_c: Color, hi_c: Color, sh_c: Color, stripe_c: Color, braking: bool) -> void:
	# Ultra-low slammed wedge body with aggressive rear diffuser step & front lip.
	_px_poly(img, [
		Vector2(4, 19), Vector2(4, 13), Vector2(9, 11), Vector2(21, 11),
		Vector2(29, 6), Vector2(39, 6), Vector2(49, 12), Vector2(62, 15),
		Vector2(66, 18), Vector2(66, 22), Vector2(62, 23), Vector2(7, 23),
	], body_c)
	_apply_shade(img, hi_c, sh_c, 6, 20)
	# Signature exposed dark carbon roof panel & rear engine deck cover!
	_px_rect(img, 29, 6, 10, 2, CARBON)
	_px_poly(img, [Vector2(10, 11), Vector2(21, 11), Vector2(20, 13), Vector2(9, 13)], CARBON)
	# Steep stealth canopy glass with bright specular slash.
	_paint_glass_glint(img, [Vector2(24, 11), Vector2(30, 7), Vector2(38, 7), Vector2(46, 12), Vector2(26, 12)])
	# Twin iconic SVJ hood nostril vents!
	_px_rect(img, 54, 13, 3, 2, CARBON)
	_px_rect(img, 59, 15, 2, 2, CARBON)
	# Massive sculpted side air intake with red ALA aero vane!
	_px_poly(img, [Vector2(20, 13), Vector2(33, 14), Vector2(31, 20), Vector2(22, 19)], CARBON)
	_px_rect(img, 22, 16, 9, 1, stripe_c)
	# Red ALA 2.0 front splitter, side skirt pinstripe & rear diffuser fins!
	_px_rect(img, 58, 22, 8, 2, CARBON)
	_px_rect(img, 58, 21, 8, 1, stripe_c)
	_px_rect(img, 20, 22, 26, 1, stripe_c)
	_px_rect(img, 4, 20, 7, 3, CARBON)
	# Signature high-mounted twin exhaust tip peek (upper rear deck).
	_px_rect(img, 5, 13, 3, 2, Color(0.76, 0.78, 0.84))
	# Gold fender "SVJ" micro-badge cluster.
	_px_rect(img, 43, 16, 4, 2, Color(0.98, 0.84, 0.22))
	# Massive high-mounted twin-pylon SVJ ALA rear wing with red endplates!
	_px_rect(img, 7, 4, 3, 8, CARBON)
	_px_rect(img, 11, 5, 2, 7, CARBON)
	_px_rect(img, 1, 2, 16, 3, CARBON_HI)
	_px_rect(img, 1, 2, 2, 5, stripe_c)
	_px_rect(img, 15, 2, 2, 4, stripe_c)
	# Razor Y-slash headlight + SVJ triple-tick taillight!
	_px_rect(img, 59, 16, 6, 2, Color(1.0, 0.98, 0.80))
	var tc: Color = Color(1.0, 0.14, 0.14) if braking else Color(0.84, 0.08, 0.12)
	_px_rect(img, 4, 15, 3, 3, tc)
	_px_rect(img, 8, 15, 1, 2, tc)
