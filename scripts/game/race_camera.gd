class_name RaceCamera
extends Camera2D
## Dynamic side-scrolling camera that zooms IN tightly at low speed to showcase
## the supercar silhouettes, and pulls smoothly OUT wide as velocity climbs!

var target: RaceCar
var is_menu_view: bool = true

var _shake_mag: float = 0.0
var _current_zoom: float = 1.05


func _ready() -> void:
	ignore_rotation = true
	enabled = true
	position_smoothing_enabled = false


func snap_to_target() -> void:
	if target == null:
		return
	global_position = target.pos + Vector2(175.0, -48.0)
	_current_zoom = 0.95 if is_menu_view else 1.20
	zoom = Vector2(_current_zoom, _current_zoom)


func add_shake(amount: float) -> void:
	_shake_mag = clampf(_shake_mag + amount, 0.0, 22.0)


func _process(delta: float) -> void:
	if target == null:
		return
	var dt: float = minf(delta, 0.05)
	var spd: float = target.get_speed()
	# Normalized 0..1 across full 6-gear speed range (~0 -> 1520 px/s).
	var spd_ratio: float = clampf(spd / 1480.0, 0.0, 1.15)

	# Lead ahead grows dynamically with velocity so high-speed hills stay easy to read!
	var lead_x: float = lerpf(155.0, 390.0, clampf(spd_ratio, 0.0, 1.0))
	var ground_y: float = target.track.get_height_at(target.pos.x) if target.track else target.pos.y
	var air_height: float = maxf(0.0, ground_y - target.pos.y - RaceCar.RIDE_HEIGHT)
	var focus_y: float = lerpf(target.pos.y - 54.0, ground_y - 135.0, clampf(air_height / 360.0, 0.0, 0.56))

	var desired_pos := Vector2(target.pos.x + lead_x, focus_y)
	global_position = global_position.lerp(desired_pos, clampf(dt * 8.0, 0.0, 1.0))

	# Expressive velocity-driven zoom:
	# - Hero tight close-up at standstill / Gear 1 (1.22x!)
	# - Sweeps wide smoothly as gears climb toward 400+ KM/H (0.58x!)
	# - Pulls slightly wider on big jumps and boost surges!
	var z_slow: float = 1.06 if is_menu_view else 1.22
	var z_fast: float = 0.66 if is_menu_view else 0.58
	var desired_zoom: float = lerpf(z_slow, z_fast, pow(clampf(spd_ratio, 0.0, 1.0), 0.78))
	desired_zoom -= clampf(air_height / 760.0, 0.0, 0.14)
	if target.boost_timer > 0.0:
		desired_zoom -= 0.035
	desired_zoom += AudioManager.beat_pulse * 0.007

	_current_zoom = lerpf(_current_zoom, clampf(desired_zoom, 0.48, 1.26), clampf(dt * 3.8, 0.0, 1.0))
	zoom = Vector2(_current_zoom, _current_zoom)

	if _shake_mag > 0.05:
		offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _shake_mag
		_shake_mag = maxf(0.0, _shake_mag - dt * 42.0)
	else:
		offset = Vector2.ZERO
