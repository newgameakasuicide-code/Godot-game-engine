class_name RaceCar
extends Node2D
## 8-bit side-profile supercar (Lamborghini, Koenigsegg, Porsche, Ferrari, McLaren)
## with 6-speed manual gearbox (W=Shift Up, S=Shift Down), A/D left/right,
## Space mid-air flip with IMMEDIATE temporary speed boost & blazing pixel flame!

signal boost_triggered(car: RaceCar, tier: int, label: String, color: Color)
signal hard_landing(car: RaceCar, intensity: float)
signal sector_crossed(car: RaceCar, sector_idx: int)
signal finished_race(car: RaceCar)
signal gear_shifted(car: RaceCar, new_gear: int, quality: int)

const CAR_SCALE: float = 0.94 # Hero chunky 64x26 virtual px (~128x52 real px on 1280x720)!
const RIDE_HEIGHT: float = 12.5
const GRAVITY: float = 780.0
const SPEED_DISPLAY_SCALE: float = 0.535 # ~400-436 KM/H across 5 supercars!
const NUM_GEARS: int = 6

var racer_id: String = ""
var racer_name: String = "YOU"
var model: Dictionary = {}
var model_id: String = "lamborghini"
var model_name: String = "VORTEX SV"
var trim_color: Color = Color(0.95, 0.76, 0.10)
var is_player: bool = false
var is_ai: bool = false
var ai_skill: float = 1.0
var depth_lane: float = 0.0

var model_top_speed: float = 775.0
var model_accel_mult: float = 1.06
var model_aero_mult: float = 1.0
var model_flip_speed: float = 7.6
var gear_max_fracs: Array = [0.23, 0.38, 0.54, 0.70, 0.86, 1.00]

var track: TrackData
var track_renderer: TrackRenderer
var vfx: VFXManager
var trails_layer: Node2D

# Kinematics.
var pos: Vector2 = Vector2.ZERO
var vel: Vector2 = Vector2.ZERO
var car_angle: float = 0.0
var ang_vel: float = 0.0
var grounded: bool = true
var wheel_spin: float = 0.0
var susp_offset: float = 0.0
var susp_vel: float = 0.0
var body_pitch_fx: float = 0.0

# Inputs.
var gas_input: float = 0.0
var brake_input: float = 0.0
var flip_input: bool = false
var touch_left: bool = false
var touch_right: bool = false
var touch_flip: bool = false

# 6-Speed Sequential Gearbox state!
var gear: int = 1
var rpm: float = 0.16
var on_limiter: bool = false
var shift_cooldown: float = 0.0
var perfect_shifts: int = 0
var _shift_up_queued: bool = false
var _shift_down_queued: bool = false

# Temporary Boost state (triggered IMMEDIATELY on each flip, boost pads, & perfect shifts!)
var boost_timer: float = 0.0
var boost_bonus: float = 0.0
var boost_pad_cd: float = 0.0
var flicker_timer: float = 0.0
var air_time: float = 0.0
var air_rotation_accum: float = 0.0
var air_flips: int = 0
var total_flips: int = 0
var total_stunt_score: int = 0
var top_speed_kmh: float = 0.0
var current_sector: int = 1
var finished: bool = false
var finish_time: float = -1.0
var race_time: float = 0.0
var race_enabled: bool = false
var show_label: bool = false

var ai_pace_mult: float = 1.0
var _ai_flip_plan: bool = false
var _ai_shift_timer: float = 0.0
var _rng := RandomNumberGenerator.new()

var _exhaust_accum: float = 0.0
var _dust_accum: float = 0.0
var _was_on_pad: bool = false


func setup(profile: Dictionary, new_track: TrackData, new_renderer: TrackRenderer, new_vfx: VFXManager, new_trails: Node2D) -> void:
	racer_id = str(profile["id"])
	racer_name = str(profile["name"])
	model = profile["model"]
	model_id = str(model["id"])
	model_name = str(model["name"])
	model_top_speed = float(model["top_speed"])
	model_accel_mult = float(model["accel_mult"])
	model_aero_mult = float(model["aero_mult"])
	model_flip_speed = float(model["flip_speed"])
	gear_max_fracs = model["gear_max_fracs"]
	trim_color = profile["trim_color"]
	is_player = bool(profile["is_player"])
	is_ai = not is_player
	ai_skill = float(profile["ai_skill"])
	depth_lane = float(profile["depth_lane"])
	track = new_track
	track_renderer = new_renderer
	vfx = new_vfx
	trails_layer = new_trails
	_rng.seed = racer_id.hash() + 2026
	z_index = 6 if is_player else int(5 + depth_lane * 0.1)


func reset_to_start(start_x: float) -> void:
	var gy: float = track.get_height_at(start_x)
	pos = Vector2(start_x, gy - RIDE_HEIGHT)
	vel = Vector2.ZERO
	car_angle = track.get_angle_at(start_x)
	ang_vel = 0.0
	grounded = true
	wheel_spin = 0.0
	susp_offset = 0.0
	susp_vel = 0.0
	body_pitch_fx = 0.0

	gas_input = 0.0
	brake_input = 0.0
	flip_input = false

	gear = 1
	rpm = 0.16
	on_limiter = false
	shift_cooldown = 0.0
	perfect_shifts = 0
	_shift_up_queued = false
	_shift_down_queued = false

	boost_timer = 0.0
	boost_bonus = 0.0
	boost_pad_cd = 0.0
	flicker_timer = 0.0
	modulate.a = 1.0
	air_time = 0.0
	air_rotation_accum = 0.0
	air_flips = 0
	total_flips = 0
	total_stunt_score = 0
	top_speed_kmh = 0.0
	current_sector = 1
	finished = false
	finish_time = -1.0
	race_time = 0.0
	_ai_flip_plan = false
	_ai_shift_timer = 0.0
	_was_on_pad = false

	global_position = pos + Vector2(0.0, depth_lane)
	rotation = car_angle
	queue_redraw()


func queue_shift_up() -> void:
	_shift_up_queued = true


func queue_shift_down() -> void:
	_shift_down_queued = true


func get_gear_max_speed(g: int) -> float:
	var idx: int = clampi(g - 1, 0, NUM_GEARS - 1)
	var base: float = model_top_speed * float(gear_max_fracs[idx])
	return base * (ai_skill * ai_pace_mult if is_ai else 1.0)


func get_gear_min_speed(g: int) -> float:
	if g <= 1:
		return 0.0
	return get_gear_max_speed(g - 1) * 0.56


func get_speed() -> float:
	return vel.length()


func get_speed_kmh() -> float:
	return maxf(0.0, vel.x) * SPEED_DISPLAY_SCALE if grounded else vel.length() * SPEED_DISPLAY_SCALE


func get_progress() -> float:
	return track.get_progress(pos.x) if track else 0.0


func wants_shift_up() -> bool:
	return gear < NUM_GEARS and rpm >= 0.82


func wants_shift_down() -> bool:
	return gear > 1 and rpm < 0.28 and vel.x > 30.0


func step_car(delta: float) -> void:
	if track == null:
		return
	var dt: float = minf(delta, 0.045)
	boost_pad_cd = maxf(0.0, boost_pad_cd - dt)
	shift_cooldown = maxf(0.0, shift_cooldown - dt)
	if flicker_timer > 0.0:
		flicker_timer = maxf(0.0, flicker_timer - dt)
		# Crisp 8-bit respawn penalty flicker!
		modulate.a = 0.22 if (int(flicker_timer * 18.0) % 2 == 0) else 1.0
		if flicker_timer <= 0.0:
			modulate.a = 1.0
	else:
		modulate.a = 1.0

	if race_enabled:
		race_time += dt
		if is_ai or finished:
			_compute_ai_input(dt)
		else:
			_read_player_input()
		_process_shifts()
		_integrate_physics(dt)
		_check_features()
	else:
		gas_input = 0.0
		brake_input = 0.0
		flip_input = false
		_shift_up_queued = false
		_shift_down_queued = false
		var rev_hold: float = maxf(Input.get_action_strength("steer_right"), 1.0 if touch_right else 0.0) if (is_player and not is_ai) else 0.0
		rpm = lerpf(rpm, 0.16 + rev_hold * 0.58, clampf(dt * 8.0, 0.0, 1.0))

	# Spring-damper suspension bounce.
	var susp_force: float = -185.0 * susp_offset - 16.0 * susp_vel
	susp_vel += susp_force * dt
	susp_offset = clampf(susp_offset + susp_vel * dt, -6.0, 7.0)

	var target_pitch: float = 0.0
	if grounded:
		target_pitch = -0.055 * gas_input * (1.0 if not on_limiter else 0.2) + 0.065 * brake_input
	body_pitch_fx = lerpf(body_pitch_fx, target_pitch, clampf(dt * 9.5, 0.0, 1.0))

	wheel_spin += (vel.x / 10.0) * dt
	top_speed_kmh = maxf(top_speed_kmh, get_speed_kmh())

	# All cars ride flush on the exact road surface (z_index keeps player visually in front).
	global_position = (pos + Vector2(0.0, susp_offset * 0.45)).round()
	rotation = car_angle + body_pitch_fx

	_update_fx(dt)
	queue_redraw()


func _read_player_input() -> void:
	# D / Right (or touch >) moves right, A / Left (or touch <) moves left, Space (or touch O) flips!
	gas_input = maxf(Input.get_action_strength("steer_right"), 1.0 if touch_right else 0.0)
	brake_input = maxf(Input.get_action_strength("steer_left"), 1.0 if touch_left else 0.0)
	flip_input = Input.is_action_pressed("drift") or touch_flip or (not grounded and brake_input > 0.25)


func _compute_ai_input(dt: float) -> void:
	gas_input = 1.0
	brake_input = 0.0

	_ai_shift_timer -= dt
	if _ai_shift_timer <= 0.0:
		if gear < NUM_GEARS and rpm >= _rng.randf_range(0.85, 0.94):
			_shift_up_queued = true
			_ai_shift_timer = 0.22
		elif gear > 1 and rpm < 0.30 and grounded:
			_shift_down_queued = true
			_ai_shift_timer = 0.24

	if not grounded and air_time > 0.12:
		var ground_y: float = track.get_height_at(pos.x)
		var clearance: float = ground_y - pos.y
		if clearance > 62.0 and air_flips == 0 and vel.y < 110.0 and _rng.randf() < 0.85:
			_ai_flip_plan = true
		if _ai_flip_plan and clearance > 38.0:
			flip_input = true
		else:
			flip_input = false
			_ai_flip_plan = false
	else:
		flip_input = false
		_ai_flip_plan = false


func _process_shifts() -> void:
	if _shift_up_queued and shift_cooldown <= 0.0:
		_shift_up_queued = false
		if gear < NUM_GEARS:
			var prev_rpm: float = rpm
			gear += 1
			shift_cooldown = 0.10
			var quality: int = 0
			if prev_rpm >= 0.80 and prev_rpm <= 0.985 and vel.x > 60.0:
				quality = 1
				perfect_shifts += 1
				total_stunt_score += 75
				grant_boost(88.0, 0.55)
				if vfx:
					var back_p: Vector2 = global_position + Vector2.from_angle(rotation + PI) * 28.0
					vfx.spawn_spark_burst(back_p, Vector2.from_angle(rotation + PI), Color(1.0, 0.78, 0.14), 7, 150.0)
					if is_player and not is_ai:
						vfx.spawn_popup(global_position + Vector2(0.0, -34.0), "PERFECT SHIFT!", Color(1.0, 0.90, 0.20))
			susp_vel -= 18.0 if quality == 1 else 10.0
			if is_player and not is_ai:
				AudioManager.play_sfx("shift_perfect" if quality == 1 else "shift_up", -3.0, 1.0 + float(gear) * 0.04)
			gear_shifted.emit(self, gear, quality)
	else:
		_shift_up_queued = false

	if _shift_down_queued and shift_cooldown <= 0.0:
		_shift_down_queued = false
		if gear > 1:
			gear -= 1
			shift_cooldown = 0.10
			susp_vel += 10.0
			if is_player and not is_ai:
				AudioManager.play_sfx("shift_down", -4.0, 1.0)
			gear_shifted.emit(self, gear, -1)
	else:
		_shift_down_queued = false


func _integrate_physics(dt: float) -> void:
	if boost_timer > 0.0:
		boost_timer = maxf(0.0, boost_timer - dt)
		if boost_timer <= 0.0:
			boost_bonus = 0.0

	var g_max: float = get_gear_max_speed(gear)
	var g_min: float = get_gear_min_speed(gear)
	var hard_cap: float = g_max + (boost_bonus if boost_timer > 0.0 else 0.0)

	var gear_torque_factors := [1.60, 1.26, 1.04, 0.86, 0.74, 0.64]
	var base_torque: float = 470.0 * model_accel_mult * float(gear_torque_factors[gear - 1])

	if grounded:
		var slope_ang: float = track.get_angle_at(pos.x)
		var tangent := Vector2.from_angle(slope_ang)
		var spd: float = vel.dot(tangent)

		var raw_rpm: float = 0.14
		if spd >= 0.0:
			raw_rpm = 0.15 + clampf((spd - g_min * 0.45) / maxf(g_max - g_min * 0.45, 50.0), 0.0, 0.90)
		rpm = lerpf(rpm, raw_rpm, clampf(dt * 14.0, 0.0, 1.0))

		var eff: float = 1.0
		if rpm < 0.28 and gear >= 3:
			eff = 0.50
		elif rpm < 0.40 and gear >= 2:
			eff = 0.76
		elif rpm >= 0.72 and rpm <= 0.94:
			eff = 1.12

		on_limiter = (spd >= hard_cap - 8.0 and gas_input > 0.1)

		if gas_input > 0.0:
			if not on_limiter:
				var boost_a: float = 1.48 if boost_timer > 0.0 else 1.0
				spd += gas_input * base_torque * eff * boost_a * dt
			else:
				spd = minf(spd, hard_cap)
				rpm = 0.985 + sin(Time.get_ticks_msec() * 0.09) * 0.03
		if brake_input > 0.0:
			spd -= brake_input * 680.0 * dt

		spd += sin(slope_ang) * GRAVITY * 0.52 * dt

		var drag: float = (0.14 / model_aero_mult) if gas_input > 0.05 else 0.78
		spd *= maxf(0.0, 1.0 - drag * dt)
		if spd > hard_cap + 70.0:
			spd = lerpf(spd, hard_cap + 70.0, clampf(dt * 3.5, 0.0, 1.0))
		spd = clampf(spd, -140.0, hard_cap + 125.0)

		var next_x: float = pos.x + tangent.x * spd * dt
		var next_slope: float = track.get_angle_at(next_x)
		var crest_drop: float = next_slope - slope_ang
		var launch_vel := tangent * spd

		var required_vy_drop: float = crest_drop * maxf(spd, 0.0)
		if spd > 245.0 and crest_drop > 0.015 and required_vy_drop > 6.2:
			grounded = false
			vel = launch_vel
			vel.y -= minf(crest_drop * spd * 1.22, 188.0)
			air_time = 0.0
			air_rotation_accum = 0.0
			air_flips = 0
		else:
			vel = launch_vel
			pos.x = clampf(next_x, 60.0, track.finish_x + 1400.0)
			pos.y = track.get_height_at(pos.x) - RIDE_HEIGHT
			car_angle = lerp_angle(car_angle, slope_ang, clampf(dt * 16.0, 0.0, 1.0))
			ang_vel = 0.0
	else:
		# AIRBORNE PHYSICS!
		air_time += dt
		vel.y += GRAVITY * dt
		on_limiter = false
		rpm = lerpf(rpm, 0.90 if gas_input > 0.2 else 0.35, clampf(dt * 4.5, 0.0, 1.0))

		if flip_input:
			ang_vel = lerpf(ang_vel, -model_flip_speed, clampf(dt * 12.0, 0.0, 1.0))
		else:
			var land_ang: float = track.get_angle_at(pos.x + vel.x * 0.12)
			var ang_err: float = wrapf(land_ang - car_angle, -PI, PI)
			ang_vel = lerpf(ang_vel, clampf(ang_err * 11.0, -7.0, 7.0), clampf(dt * 10.0, 0.0, 1.0))

		var d_ang: float = ang_vel * dt
		car_angle += d_ang
		if d_ang < 0.0:
			air_rotation_accum += -d_ang
		var flips_now: int = int(floor((air_rotation_accum + 0.55) / TAU))
		if flips_now > air_flips:
			air_flips = flips_now
			total_flips += 1
			total_stunt_score += 200
			# IMMEDIATE temporary speed boost + blazing flame jet EVERY time a flip completes!
			grant_boost(165.0 + float(air_flips) * 32.0, 1.85)
			if vfx:
				vfx.spawn_shockwave(global_position, Color(1.0, 0.62, 0.10), 46.0, 0.28)
				vfx.spawn_spark_burst(global_position, Vector2.from_angle(rotation + PI), Color(1.0, 0.78, 0.16), 12, 180.0)
				if is_player and not is_ai:
					vfx.spawn_popup(global_position + Vector2(0.0, -34.0), "FLIP BOOST x%d!" % air_flips, Color(1.0, 0.88, 0.18))
					AudioManager.play_sfx("flip_boost", -2.5, 0.96 + float(air_flips) * 0.08)
			boost_triggered.emit(self, 2, "FLIP BOOST!", Color(1.0, 0.72, 0.12))

		pos += vel * dt
		pos.x = clampf(pos.x, 60.0, track.finish_x + 1400.0)
		var ground_y: float = track.get_height_at(pos.x)
		if pos.y >= ground_y - RIDE_HEIGHT:
			_handle_landing(ground_y)


func _handle_landing(ground_y: float) -> void:
	pos.y = ground_y - RIDE_HEIGHT
	var slope_ang: float = track.get_angle_at(pos.x)
	var tangent := Vector2.from_angle(slope_ang)
	var impact_vy: float = maxf(0.0, vel.y)
	var ang_err: float = absf(wrapf(car_angle - slope_ang, -PI, PI))

	var along_spd: float = maxf(vel.dot(tangent), vel.x * 0.86)
	grounded = true
	susp_vel = clampf(impact_vy * 0.16, 22.0, 95.0)

	var did_clean_land: bool = (ang_err < 0.72)
	var intensity: float = clampf(impact_vy / 420.0, 0.2, 1.0)

	# Failed-flip crash! Car hit the ground upside-down / severely rotated before
	# completing its rotation -> respawn upright at the SAME spot, flicker, & slow down!
	if ang_err > 1.32:
		_trigger_crash_respawn(ground_y, slope_ang, along_spd)
		return

	if air_flips > 0 and did_clean_land:
		total_stunt_score += air_flips * 100
		# Refresh/extend the blazing boost flame slightly on a crisp landing!
		grant_boost(175.0 + float(air_flips) * 28.0, maxf(boost_timer, 1.5))
		if track_renderer:
			track_renderer.trigger_road_flash(pos.x, Color(1.0, 0.78, 0.16))
		if vfx:
			vfx.spawn_spark_burst(Vector2(pos.x, ground_y), Vector2(0.0, -1.0), Color(1.0, 0.80, 0.16), 10, 160.0)
			if is_player and not is_ai:
				vfx.spawn_popup(global_position + Vector2(0.0, -34.0), "CLEAN LAND!", Color(1.0, 0.90, 0.20))
				AudioManager.play_sfx("mini_turbo_3", -3.0, 1.05)
	elif air_time > 0.30:
		if vfx:
			vfx.spawn_vapor(Vector2(pos.x, ground_y), Vector2(-40.0, -20.0), Color(0.86, 0.86, 0.84), 6.0)

	vel = tangent * along_spd
	car_angle = slope_ang
	ang_vel = 0.0
	if air_time > 0.22:
		hard_landing.emit(self, intensity)
	air_time = 0.0
	air_rotation_accum = 0.0
	air_flips = 0


func _trigger_crash_respawn(ground_y: float, slope_ang: float, along_spd: float) -> void:
	# Respawn upright at the exact same horizontal position with speed penalty!
	var tangent := Vector2.from_angle(slope_ang)
	pos.y = ground_y - RIDE_HEIGHT
	car_angle = slope_ang
	ang_vel = 0.0
	grounded = true
	boost_timer = 0.0
	boost_bonus = 0.0
	susp_vel = 75.0

	# Significant slowdown penalty (35% retained speed, floored at gentle roll).
	var penalty_spd: float = maxf(along_spd * 0.35, 95.0)
	vel = tangent * penalty_spd

	# Automatically step down gear to match the penalized speed cleanly.
	while gear > 1 and penalty_spd < get_gear_max_speed(gear - 1) * 0.92:
		gear -= 1

	# Flickering respawn animation + sparks/smoke/sound!
	flicker_timer = 1.45
	air_time = 0.0
	air_rotation_accum = 0.0
	air_flips = 0

	if track_renderer:
		track_renderer.trigger_road_flash(pos.x, Color(1.0, 0.24, 0.16))
	if vfx:
		vfx.spawn_spark_burst(Vector2(pos.x, ground_y), Vector2(0.0, -1.0), Color(1.0, 0.36, 0.12), 16, 175.0)
		vfx.spawn_vapor(Vector2(pos.x, ground_y), Vector2(-30.0, -28.0), Color(0.92, 0.90, 0.88), 7.0)
		if is_player and not is_ai:
			vfx.spawn_popup(Vector2(pos.x, ground_y - 36.0), "CRASH! SLOWDOWN", Color(1.0, 0.28, 0.22))
			AudioManager.play_sfx("wall_hit", -2.5, 0.72)
	hard_landing.emit(self, 1.0)


func grant_boost(bonus: float, duration: float) -> void:
	boost_bonus = maxf(boost_bonus, bonus)
	boost_timer = maxf(boost_timer, duration)
	var boost_dir := Vector2.from_angle(car_angle)
	vel += boost_dir * 65.0


func _check_features() -> void:
	var on_pad: bool = grounded and track.is_on_boost_pad(pos.x)
	if on_pad and not _was_on_pad and boost_pad_cd <= 0.0:
		boost_pad_cd = 0.45
		grant_boost(195.0, 1.45)
		if track_renderer:
			track_renderer.trigger_road_flash(pos.x, Color(1.0, 0.80, 0.12))
		if vfx:
			vfx.spawn_shockwave(global_position, Color(1.0, 0.80, 0.14), 48.0, 0.28)
			if is_player and not is_ai:
				vfx.spawn_popup(global_position + Vector2(0.0, -34.0), "TURBO STRIP!", Color(1.0, 0.90, 0.20))
				AudioManager.play_sfx("boost_pad", -2.5, 1.0)
		boost_triggered.emit(self, 2, "TURBO STRIP!", Color(1.0, 0.82, 0.14))
	_was_on_pad = on_pad

	var prog: float = get_progress()
	if prog >= 0.333 and current_sector == 1:
		current_sector = 2
		sector_crossed.emit(self, 2)
	elif prog >= 0.666 and current_sector == 2:
		current_sector = 3
		sector_crossed.emit(self, 3)

	if not finished and pos.x >= track.finish_x:
		finished = true
		finish_time = race_time
		finished_race.emit(self)


func _update_fx(dt: float) -> void:
	# Chunky fiery pixel embers whenever boosted (from flip OR boost strip)!
	if vfx and boost_timer > 0.0:
		_exhaust_accum += dt
		if _exhaust_accum >= 0.028:
			_exhaust_accum = 0.0
			var rear_p: Vector2 = global_position + Vector2.from_angle(rotation + PI) * 34.0
			var fire_c: Color = Color(1.0, 0.88, 0.18) if randf() < 0.45 else Color(1.0, 0.40, 0.10)
			vfx.spawn_exhaust(rear_p, Vector2.from_angle(rotation + PI), fire_c, 2, 195.0)
	# Subtle tire smoke puffs on hard acceleration!
	if vfx and grounded and vel.x > 160.0 and gas_input > 0.5:
		_dust_accum += dt
		if _dust_accum >= 0.095:
			_dust_accum = 0.0
			var wp: Vector2 = global_position + Vector2.from_angle(rotation + PI) * 20.0 + Vector2(0.0, 10.0)
			vfx.spawn_vapor(wp, Vector2(-30.0, -14.0), Color(0.86, 0.86, 0.82), 4.0)

	if trails_layer:
		trails_layer.queue_redraw()


func draw_world_trails(_target: CanvasItem) -> void:
	# Clean classic 8-bit style skips neon laser ribbons (flames & tire dust handle FX!).
	pass


func _draw() -> void:
	CarModels.draw_supercar(
		self,
		model,
		wheel_spin,
		susp_offset * 0.42,
		brake_input > 0.1,
		boost_timer > 0.0,
		gas_input > 0.1,
		CAR_SCALE,
		grounded
	)

	if show_label and not is_player:
		draw_set_transform(Vector2.ZERO, -rotation, Vector2.ONE)
		var font: Font = ThemeDB.fallback_font
		var sz: Vector2 = font.get_string_size(racer_name, HORIZONTAL_ALIGNMENT_CENTER, -1, 9)
		var tp := Vector2(-sz.x * 0.5, -24.0).round()
		draw_string(font, tp + Vector2(1, 1), racer_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(0.06, 0.05, 0.08, 0.95))
		draw_string(font, tp, racer_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(0.98, 0.98, 0.96, 1.0))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
