class_name VFXManager
extends Node2D
## Chunky 8-bit pixel particle & popup manager: square sparks, tire dust puffs,
## fiery pixel exhaust embers, pixel shockwave rings, and bold arcade popups.

const MAX_PARTICLES: int = 260
const MAX_RINGS: int = 12
const MAX_POPUPS: int = 10

var _particles: Array[Dictionary] = []
var _rings: Array[Dictionary] = []
var _popups: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	z_index = 8
	_rng.randomize()


func clear() -> void:
	_particles.clear()
	_rings.clear()
	_popups.clear()
	queue_redraw()


func spawn_spark_burst(pos: Vector2, dir: Vector2, color: Color, count: int = 8, speed: float = 160.0) -> void:
	var base_ang: float = dir.angle()
	for i in range(count):
		if _particles.size() >= MAX_PARTICLES:
			break
		var ang: float = base_ang + _rng.randf_range(-0.95, 0.95)
		var spd: float = speed * _rng.randf_range(0.4, 1.4)
		_particles.append({
			"kind": 0,
			"pos": pos,
			"vel": Vector2.from_angle(ang) * spd,
			"life": 0.0,
			"max_life": _rng.randf_range(0.18, 0.36),
			"size": _rng.randf_range(2.5, 4.0),
			"color": color,
		})


func spawn_exhaust(pos: Vector2, back_dir: Vector2, color: Color, count: int = 2, speed: float = 180.0) -> void:
	var base_ang: float = back_dir.angle()
	for i in range(count):
		if _particles.size() >= MAX_PARTICLES:
			break
		var ang: float = base_ang + _rng.randf_range(-0.28, 0.28)
		var spd: float = speed * _rng.randf_range(0.55, 1.3)
		_particles.append({
			"kind": 1,
			"pos": pos,
			"vel": Vector2.from_angle(ang) * spd,
			"life": 0.0,
			"max_life": _rng.randf_range(0.12, 0.24),
			"size": _rng.randf_range(3.0, 5.0),
			"color": color,
		})


func spawn_vapor(pos: Vector2, vel: Vector2, color: Color, size: float = 5.0) -> void:
	if _particles.size() >= MAX_PARTICLES:
		return
	_particles.append({
		"kind": 1,
		"pos": pos,
		"vel": vel * 0.25 + Vector2(_rng.randf_range(-16, 16), _rng.randf_range(-20, -6)),
		"life": 0.0,
		"max_life": _rng.randf_range(0.24, 0.45),
		"size": size,
		"color": color,
	})


func spawn_shockwave(pos: Vector2, color: Color, max_radius: float = 42.0, duration: float = 0.28) -> void:
	if _rings.size() >= MAX_RINGS:
		_rings.pop_front()
	_rings.append({
		"pos": pos,
		"life": 0.0,
		"max_life": duration,
		"max_radius": max_radius,
		"color": color,
	})


func spawn_popup(pos: Vector2, text: String, color: Color) -> void:
	if _popups.size() >= MAX_POPUPS:
		_popups.pop_front()
	_popups.append({
		"pos": pos,
		"text": text,
		"life": 0.0,
		"max_life": 0.90,
		"color": color,
	})


func _process(delta: float) -> void:
	var i: int = _particles.size() - 1
	while i >= 0:
		var p: Dictionary = _particles[i]
		p["life"] = float(p["life"]) + delta
		if float(p["life"]) >= float(p["max_life"]):
			_particles.remove_at(i)
		else:
			p["pos"] = p["pos"] + p["vel"] * delta
			if int(p["kind"]) == 0:
				p["vel"] = p["vel"] + Vector2(0.0, 260.0 * delta) # gravity sparks!
			else:
				p["vel"] = p["vel"] * pow(0.25, delta)
		i -= 1

	i = _rings.size() - 1
	while i >= 0:
		var r: Dictionary = _rings[i]
		r["life"] = float(r["life"]) + delta
		if float(r["life"]) >= float(r["max_life"]):
			_rings.remove_at(i)
		i -= 1

	i = _popups.size() - 1
	while i >= 0:
		var pop: Dictionary = _popups[i]
		pop["life"] = float(pop["life"]) + delta
		if float(pop["life"]) >= float(pop["max_life"]):
			_popups.remove_at(i)
		else:
			pop["pos"] = pop["pos"] + Vector2(0.0, -34.0 * delta)
		i -= 1

	queue_redraw()


func _draw() -> void:
	# Chunky pixel squares snapped to 1px grid!
	for p in _particles:
		var t: float = float(p["life"]) / float(p["max_life"])
		var alpha: float = clampf(1.0 - t, 0.0, 1.0)
		var c: Color = p["color"]
		var sz: float = maxf(2.0, roundf(float(p["size"]) * (1.0 - t * 0.4)))
		var pos: Vector2 = p["pos"].round()
		draw_rect(Rect2(pos.x - sz * 0.5, pos.y - sz * 0.5, sz, sz), Color(c.r, c.g, c.b, alpha), true)

	for r in _rings:
		var t: float = float(r["life"]) / float(r["max_life"])
		var rad: float = lerpf(8.0, float(r["max_radius"]), 1.0 - pow(1.0 - t, 2.0))
		var c: Color = r["color"]
		var alpha: float = (1.0 - t) * 0.9
		# Octagonal retro ring using 12 chunky segments!
		draw_arc(r["pos"].round(), rad, 0.0, TAU, 12, Color(c.r, c.g, c.b, alpha), 3.0 * (1.0 - t * 0.5))

	var font: Font = ThemeDB.fallback_font
	for pop in _popups:
		var t: float = float(pop["life"]) / float(pop["max_life"])
		var alpha: float = clampf(1.0 - pow(t, 2.0), 0.0, 1.0)
		var c: Color = pop["color"]
		var text: String = str(pop["text"])
		var fsize: int = 11
		var sz: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, fsize)
		var draw_pos: Vector2 = (pop["pos"] - Vector2(sz.x * 0.5, 0.0)).round()
		draw_string(font, draw_pos + Vector2(1.0, 1.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, Color(0.06, 0.05, 0.08, alpha * 0.95))
		draw_string(font, draw_pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, Color(c.r, c.g, c.b, alpha))
