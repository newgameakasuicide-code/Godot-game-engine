class_name VFXManager
extends Node2D
## High-performance pooled 2D HDR particle & shockwave renderer for sparks,
## tire smoke glow, mini-turbo/nitro shockwaves, and subtle world popups.

const MAX_PARTICLES: int = 520
const MAX_RINGS: int = 24
const MAX_POPUPS: int = 16

var _particles: Array[Dictionary] = []
var _rings: Array[Dictionary] = []
var _popups: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	z_index = 6
	_rng.randomize()


func clear() -> void:
	_particles.clear()
	_rings.clear()
	_popups.clear()
	queue_redraw()


func spawn_spark_burst(pos: Vector2, dir: Vector2, color: Color, count: int = 8, speed: float = 260.0) -> void:
	var base_ang: float = dir.angle()
	for i in range(count):
		if _particles.size() >= MAX_PARTICLES:
			break
		var ang: float = base_ang + _rng.randf_range(-0.95, 0.95)
		var spd: float = speed * _rng.randf_range(0.45, 1.45)
		_particles.append({
			"kind": 0, # spark streak
			"pos": pos,
			"vel": Vector2.from_angle(ang) * spd,
			"life": 0.0,
			"max_life": _rng.randf_range(0.18, 0.42),
			"size": _rng.randf_range(2.2, 4.0),
			"color": color,
		})


func spawn_vapor(pos: Vector2, vel: Vector2, color: Color, size: float = 10.0) -> void:
	if _particles.size() >= MAX_PARTICLES:
		return
	_particles.append({
		"kind": 1, # expanding soft vapor puff
		"pos": pos + Vector2(_rng.randf_range(-4.0, 4.0), _rng.randf_range(-4.0, 4.0)),
		"vel": vel * _rng.randf_range(0.1, 0.35) + Vector2(_rng.randf_range(-20.0, 20.0), _rng.randf_range(-20.0, 20.0)),
		"life": 0.0,
		"max_life": _rng.randf_range(0.32, 0.62),
		"size": size,
		"color": color,
	})


func spawn_exhaust(pos: Vector2, back_dir: Vector2, color: Color, count: int = 3, speed: float = 340.0) -> void:
	var base_ang: float = back_dir.angle()
	for i in range(count):
		if _particles.size() >= MAX_PARTICLES:
			break
		var ang: float = base_ang + _rng.randf_range(-0.32, 0.32)
		var spd: float = speed * _rng.randf_range(0.6, 1.35)
		_particles.append({
			"kind": 0,
			"pos": pos,
			"vel": Vector2.from_angle(ang) * spd,
			"life": 0.0,
			"max_life": _rng.randf_range(0.12, 0.25),
			"size": _rng.randf_range(3.0, 5.2),
			"color": color,
		})


func spawn_shockwave(pos: Vector2, color: Color, max_radius: float = 115.0, duration: float = 0.38) -> void:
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
		"max_life": 0.95,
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
			p["vel"] = p["vel"] * pow(0.18 if int(p["kind"]) == 0 else 0.35, delta)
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
			pop["pos"] = pop["pos"] + Vector2(0.0, -56.0 * delta)
		i -= 1

	queue_redraw()


func _draw() -> void:
	for p in _particles:
		var t: float = float(p["life"]) / float(p["max_life"])
		var alpha: float = (1.0 - t) * (1.0 - t)
		var c: Color = p["color"]
		var pos: Vector2 = p["pos"]
		if int(p["kind"]) == 0:
			var vel: Vector2 = p["vel"]
			var tail: Vector2 = pos - vel * 0.042
			draw_line(tail, pos, Color(c.r * 2.1, c.g * 2.1, c.b * 2.1, alpha), float(p["size"]) * (1.0 - t * 0.5))
		else:
			var rad: float = float(p["size"]) * (0.7 + t * 1.9)
			draw_circle(pos, rad, Color(c.r * 0.9, c.g * 0.9, c.b * 0.9, alpha * 0.34))

	for r in _rings:
		var t: float = float(r["life"]) / float(r["max_life"])
		var ease_t: float = 1.0 - pow(1.0 - t, 3.0)
		var rad: float = lerpf(16.0, float(r["max_radius"]), ease_t)
		var c: Color = r["color"]
		var alpha: float = (1.0 - t) * 0.95
		draw_arc(r["pos"], rad, 0.0, TAU, 36, Color(c.r * 2.0, c.g * 2.0, c.b * 2.0, alpha), 6.0 * (1.0 - t * 0.65))

	var font: Font = ThemeDB.fallback_font
	for pop in _popups:
		var t: float = float(pop["life"]) / float(pop["max_life"])
		var alpha: float = clampf(1.0 - pow(t, 1.8), 0.0, 1.0)
		var c: Color = pop["color"]
		var text: String = str(pop["text"])
		var fsize: int = 20
		var sz: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, fsize)
		var draw_pos: Vector2 = pop["pos"] - Vector2(sz.x * 0.5, 0.0)
		draw_string(font, draw_pos + Vector2(1.5, 1.5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, Color(0.0, 0.0, 0.0, alpha * 0.8))
		draw_string(font, draw_pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, Color(c.r, c.g, c.b, alpha))
